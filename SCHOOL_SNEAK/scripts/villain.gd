class_name Villain
extends CharacterBody2D
## The patrolling teacher: walks a loop, sees in a cone, hears noisy footsteps,
## and chases (with path-finding) once his suspicion meter fills up.

signal caught_player
signal alerted

enum State { PATROL, SUSPICIOUS, CHASE, SEARCH, CATCH }

const PATROL_SPEED := 62.0
const CHASE_SPEED := 112.0
const VIEW_RANGE := 210.0
const VIEW_HALF_ANGLE := 0.63   # about 36 degrees each side
const CHASE_HALF_ANGLE := 1.35  # he looks around more widely while chasing
const CATCH_DISTANCE := 17.0
const RAY_COUNT := 28

var player: Player
var active := false
var state: State = State.PATROL
var facing := Vector2.DOWN
var detection := 0.0  # 0..1 suspicion meter

var _graph: LevelGraph
var _patrol_index := 0
var _path: Array[Vector2] = []
var _wait_time := 0.0
var _search_time := 0.0
var _last_seen := Vector2.ZERO
var _sweep_base := Vector2.DOWN
var _sweep_clock := 0.0
var _cone_points: Array[Vector2] = []

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _cone: Node2D = $VisionIndicator
@onready var _marker: Label = $Marker
@onready var _detection_area: Area2D = $DetectionArea


func _ready() -> void:
	# Body collision, sprite, DetectionArea and Marker are all set up in villain.tscn.
	_cone.draw.connect(_draw_cone)
	_sprite.play("idle")
	_graph = LevelGraph.new()
	_patrol_index = maxi(0, LevelData.PATROL.find(LevelData.VILLAIN_START_NODE))


func _physics_process(delta: float) -> void:
	if not active or state == State.CATCH:
		velocity = Vector2.ZERO
		_update_visuals()
		return

	var to_player := player.global_position - global_position
	var dist := to_player.length()
	# The player must be inside the DetectionArea (resize it in villain.tscn) to be seen or heard.
	var in_zone := _detection_area.overlaps_body(player)
	var sees := in_zone and _can_see_player(to_player, dist)
	var hears := in_zone and _can_hear_player(dist)
	_update_detection(delta, sees, hears, dist)

	match state:
		State.PATROL:
			_do_patrol(delta)
		State.SUSPICIOUS:
			_do_suspicious()
		State.CHASE:
			_do_chase(sees)
		State.SEARCH:
			_do_search(delta)
	_update_visuals()


# ---------------------------------------------------------------- perception

func _view_range() -> float:
	if state == State.CHASE:
		return VIEW_RANGE * 1.15
	if player.sneaking:
		return VIEW_RANGE * 0.55  # sneaking shrinks how far he can spot you
	return VIEW_RANGE


func _half_angle() -> float:
	return CHASE_HALF_ANGLE if state == State.CHASE else VIEW_HALF_ANGLE


func _can_see_player(to_player: Vector2, dist: float) -> bool:
	if dist > _view_range():
		return false
	if dist > 30.0 and absf(facing.angle_to(to_player)) > _half_angle():
		return false
	return _ray_clear(global_position, player.global_position)


func _can_hear_player(dist: float) -> bool:
	var r := player.noise_radius()
	if r <= 0.0 or dist > r:
		return false
	return dist < 50.0 or _ray_clear(global_position, player.global_position)


func _update_detection(delta: float, sees: bool, hears: bool, dist: float) -> void:
	if sees:
		var closeness := clampf(1.0 - dist / VIEW_RANGE, 0.0, 1.0)
		var rate := 0.45 + closeness * 1.5
		if player.sneaking:
			rate *= 0.55
		detection += rate * delta
		_last_seen = player.global_position
	elif hears:
		detection += 0.4 * delta
		_last_seen = player.global_position
	elif state != State.CHASE:
		detection -= (0.15 if state == State.SEARCH else 0.3) * delta
	detection = clampf(detection, 0.0, 1.0)


# ------------------------------------------------------------------- states

func _do_patrol(delta: float) -> void:
	if detection > 0.2:
		state = State.SUSPICIOUS
		_path.clear()
		velocity = Vector2.ZERO
		return
	if _wait_time > 0.0:
		_wait_time -= delta
		velocity = Vector2.ZERO
		_sweep_clock += delta
		facing = _sweep_base.rotated(sin(_sweep_clock * 2.0) * 0.9)
		return
	if _path.is_empty():
		_patrol_index = (_patrol_index + 1) % LevelData.PATROL.size()
		var target: Vector2 = LevelData.NODES[LevelData.PATROL[_patrol_index]]
		_path = _make_path(global_position, target)
	_follow_path(PATROL_SPEED)
	if _path.is_empty():
		var node_name: String = LevelData.PATROL[_patrol_index]
		if node_name in LevelData.PATROL_PAUSE_AT:
			_wait_time = LevelData.PATROL_PAUSE_TIME
			_sweep_base = facing
			_sweep_clock = 0.0


func _do_suspicious() -> void:
	velocity = Vector2.ZERO
	var want := (_last_seen - global_position).normalized()
	if want != Vector2.ZERO:
		facing = facing.lerp(want, 0.2).normalized()
	if detection >= 1.0:
		state = State.CHASE
		_path.clear()
		alerted.emit()
	elif detection <= 0.03:
		state = State.PATROL
		_path.clear()


func _do_chase(sees: bool) -> void:
	if sees:
		_path.clear()
		var dir := (player.global_position - global_position).normalized()
		facing = dir
		velocity = dir * CHASE_SPEED
		move_and_slide()
		if global_position.distance_to(player.global_position) <= CATCH_DISTANCE:
			state = State.CATCH
			velocity = Vector2.ZERO
			caught_player.emit()
		return
	# Lost sight: run to where he last saw you, then search.
	if _path.is_empty():
		if global_position.distance_to(_last_seen) > 12.0:
			_path = _make_path(global_position, _last_seen)
		else:
			state = State.SEARCH
			_search_time = 3.5
			_sweep_base = facing
			_sweep_clock = 0.0
			return
	_follow_path(CHASE_SPEED)
	if _path.is_empty() and global_position.distance_to(_last_seen) <= 12.0:
		state = State.SEARCH
		_search_time = 3.5
		_sweep_base = facing
		_sweep_clock = 0.0


func _do_search(delta: float) -> void:
	velocity = Vector2.ZERO
	_search_time -= delta
	_sweep_clock += delta
	facing = _sweep_base.rotated(sin(_sweep_clock * 2.2) * 1.1)
	if detection > 0.3:
		state = State.SUSPICIOUS
		return
	if _search_time <= 0.0:
		state = State.PATROL
		var target: Vector2 = LevelData.NODES[LevelData.PATROL[_patrol_index]]
		_path = _make_path(global_position, target)


# -------------------------------------------------------------- navigation

func _follow_path(speed: float) -> void:
	if _path.is_empty():
		velocity = Vector2.ZERO
		return
	var to := _path[0] - global_position
	if to.length() < 4.0:
		_path.remove_at(0)
		velocity = Vector2.ZERO
		return
	facing = to.normalized()
	velocity = facing * speed
	move_and_slide()


func _make_path(from: Vector2, to: Vector2) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	if _clear_line(from, to):
		pts.append(to)
		return pts
	var a := _nearest_visible_node(from)
	var b := _nearest_visible_node(to)
	for id in _graph.astar.get_id_path(a, b):
		pts.append(_graph.astar.get_point_position(id))
	pts.append(to)
	return pts


func _nearest_visible_node(pos: Vector2) -> int:
	var best := -1
	var best_d := INF
	var fallback := -1
	var fallback_d := INF
	for id in _graph.astar.get_point_ids():
		var p := _graph.astar.get_point_position(id)
		var d := pos.distance_to(p)
		if d < fallback_d:
			fallback_d = d
			fallback = id
		if d < best_d and _clear_line(pos, p):
			best_d = d
			best = id
	return best if best != -1 else fallback


func _ray_clear(a: Vector2, b: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	return space.intersect_ray(q).is_empty()


## A wider check (three parallel rays) so paths don't scrape wall corners.
func _clear_line(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	if d.length() < 0.01:
		return true
	var perp := d.orthogonal().normalized() * 6.0
	return _ray_clear(a, b) and _ray_clear(a + perp, b + perp) and _ray_clear(a - perp, b - perp)


# ----------------------------------------------------------------- visuals

func _update_visuals() -> void:
	var moving := velocity.length() > 8.0
	var anim := "idle"
	if state == State.CATCH:
		anim = "grab"
	elif state == State.CHASE and moving:
		anim = "run" if (facing.y > 0.0 and absf(facing.y) >= absf(facing.x)) else _dir_anim()
	elif moving:
		anim = _dir_anim()
	elif state == State.SUSPICIOUS:
		anim = "scold"
	_sprite.speed_scale = 1.5 if state == State.CHASE else 1.0
	if _sprite.animation != anim:
		_sprite.play(anim)

	match state:
		State.CHASE, State.CATCH:
			_marker.text = "!"
			_marker.add_theme_color_override("font_color", Color(1.0, 0.2, 0.15))
		State.SUSPICIOUS, State.SEARCH:
			_marker.text = "?"
			_marker.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		_:
			_marker.text = ""

	_update_cone()
	_cone.queue_redraw()


func _dir_anim() -> String:
	if absf(facing.x) > absf(facing.y):
		return "walk_right" if facing.x > 0.0 else "walk_left"
	return "walk_down" if facing.y > 0.0 else "walk_up"


func _update_cone() -> void:
	_cone_points.clear()
	if not active or state == State.CATCH:
		return
	var space := get_world_2d().direct_space_state
	var half := _half_angle()
	var base := facing.angle()
	for i in range(RAY_COUNT + 1):
		var ang := base + lerpf(-half, half, float(i) / RAY_COUNT)
		var tip := global_position + Vector2.RIGHT.rotated(ang) * VIEW_RANGE
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, tip, 1))
		var p: Vector2 = tip if hit.is_empty() else hit["position"]
		_cone_points.append(to_local(p))


func _draw_cone() -> void:
	if _cone_points.size() < 2:
		return
	var color := Color(1.0, 0.9, 0.2, 0.20)
	if state == State.SUSPICIOUS or state == State.SEARCH:
		color = Color(1.0, 0.6, 0.1, 0.26)
	elif state == State.CHASE:
		color = Color(1.0, 0.15, 0.1, 0.28)
	for i in range(_cone_points.size() - 1):
		var a := _cone_points[i]
		var b := _cone_points[i + 1]
		if absf(a.cross(b)) > 1.0:
			_cone.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, a, b]), color)
