extends Node2D
## SCHOOL SNEAK: the game manager. Win/lose flow, HUD updates and sounds.
## The level itself (map, walls, player, teacher, students, pages, escape zone, HUD)
## is made of real nodes and scene instances in scenes/main.tscn.

const TOTAL_PAGES := 4

enum Mode { TITLE, PLAYING, WON, LOST }

var mode: Mode = Mode.TITLE
var elapsed := 0.0
var pages_collected := 0

var npcs: Array[NPC] = []
var pages: Array[PageItem] = []

@onready var player: Player = $Actors/Player
@onready var villain: Villain = $Actors/Teacher
@onready var _escape_zone: EscapeZone = $EscapeZone
@onready var _walls: StaticBody2D = $Walls
@onready var _debug_layer: Node2D = $DebugLayer

@onready var _pages_label: Label = $HUD/PagesLabel
@onready var _time_label: Label = $HUD/TimeLabel
@onready var _objective_label: Label = $HUD/ObjectiveLabel
@onready var _bar: ProgressBar = $HUD/SuspicionBar
@onready var _hint_label: Label = $HUD/HintLabel
@onready var _toast_label: Label = $HUD/ToastLabel
@onready var _speech_panel: ColorRect = $HUD/SpeechPanel
@onready var _speech_label: Label = $HUD/SpeechPanel/SpeechLabel
@onready var _overlay: ColorRect = $HUD/Overlay
@onready var _overlay_label: Label = $HUD/Overlay/OverlayLabel
@onready var _chase_tint: ColorRect = $HUD/ChaseTint

var _toast_time := 0.0
var _speech_time := 0.0
var _sfx := {}


func _ready() -> void:
	villain.player = player
	villain.caught_player.connect(_on_caught)
	villain.alerted.connect(func(): _play("alert"))
	for item in get_tree().get_nodes_in_group("pages"):
		pages.append(item)
		item.collected.connect(_on_page_collected)
	for n in get_tree().get_nodes_in_group("npcs"):
		npcs.append(n)
	_debug_layer.draw.connect(_draw_debug)
	_build_audio()
	_show_title()


func _build_audio() -> void:
	var defs := {
		"pickup": Sfx.tones([660.0, 880.0], 0.08),
		"alert": Sfx.tones([440.0, 330.0, 440.0], 0.1, 0.35),
		"win": Sfx.tones([523.0, 659.0, 784.0, 1047.0], 0.12),
		"lose": Sfx.tones([300.0, 240.0, 180.0, 120.0], 0.16),
		"talk": Sfx.tones([500.0], 0.05, 0.2),
	}
	for key in defs.keys():
		var p := AudioStreamPlayer.new()
		p.stream = defs[key]
		add_child(p)
		_sfx[key] = p


func _play(key: String) -> void:
	if _sfx.has(key):
		_sfx[key].play()


# --------------------------------------------------------------- game flow

func _show_title() -> void:
	mode = Mode.TITLE
	player.frozen = true
	villain.active = false
	_overlay.visible = true
	_overlay_label.text = (
		"SCHOOL SNEAK\n\n"
		+ "You left your homework behind! Four pages are scattered around the school,\n"
		+ "and the strict teacher is still on patrol. Collect all %d pages,\n" % TOTAL_PAGES
		+ "then sneak back out through the front door.\n\n"
		+ "WASD / Arrow keys: move      Hold SHIFT: sneak (quiet, harder to spot)\n"
		+ "E: talk to students          F1: show walls & waypoints\n\n"
		+ "The yellow cone is what the teacher can see. Stay out of it!\n\n"
		+ "Press ENTER to start")
	_update_objective()


func _start_game() -> void:
	mode = Mode.PLAYING
	_overlay.visible = false
	player.frozen = false
	villain.active = true


func _win() -> void:
	mode = Mode.WON
	player.set_won()
	villain.active = false
	_play("win")
	_overlay.visible = true
	_overlay_label.text = "YOU MADE IT!\n\nAll homework pages collected in %s.\n\nPress R to play again" % _time_text()


func _on_caught() -> void:
	if mode != Mode.PLAYING:
		return
	mode = Mode.LOST
	player.set_caught()
	_play("lose")
	_overlay.visible = true
	_overlay_label.text = "BUSTED!\n\nThe teacher caught you with %d of %d pages.\n\nPress R to try again" % [pages_collected, TOTAL_PAGES]


func _time_text() -> String:
	var s := int(elapsed)
	return "%d:%02d" % [s / 60, s % 60]


func _update_objective() -> void:
	if pages_collected >= TOTAL_PAGES:
		_objective_label.text = "Got them all! Run to the ESCAPE zone outside the front door!"
	else:
		_objective_label.text = "Find the homework pages hidden around the school."


func _toast(text: String, secs: float = 2.5) -> void:
	_toast_label.text = text
	_toast_time = secs


func _try_talk() -> void:
	if mode != Mode.PLAYING:
		return
	var best: NPC = null
	var best_d := 70.0
	for n in npcs:
		var d := n.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = n
	if best == null:
		return
	_speech_label.text = "%s: %s" % [best.display_name, best.next_line()]
	_speech_panel.visible = true
	_speech_time = 5.0
	_play("talk")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if mode == Mode.TITLE:
				_start_game()
		KEY_R:
			get_tree().reload_current_scene()
		KEY_E:
			_try_talk()
		KEY_F1:
			_debug_layer.visible = not _debug_layer.visible


func _process(delta: float) -> void:
	if mode == Mode.PLAYING:
		elapsed += delta
		if pages_collected >= TOTAL_PAGES and _escape_zone.contains(player.global_position):
			_win()

	_pages_label.text = "Homework pages: %d / %d" % [pages_collected, TOTAL_PAGES]
	_time_label.text = "Time: " + _time_text()
	_bar.value = villain.detection
	_bar.modulate = Color(1.0, 1.0 - villain.detection * 0.8, 1.0 - villain.detection * 0.8)
	_chase_tint.visible = mode == Mode.PLAYING and villain.state == Villain.State.CHASE

	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast_label.text = ""
	if _speech_time > 0.0:
		_speech_time -= delta
		if _speech_time <= 0.0:
			_speech_panel.visible = false

	_hint_label.text = ""
	if mode == Mode.PLAYING and not _speech_panel.visible:
		for n in npcs:
			if n.global_position.distance_to(player.global_position) < 70.0:
				_hint_label.text = "Press E to talk to %s" % n.display_name
				break


func _on_page_collected(item: PageItem) -> void:
	if mode != Mode.PLAYING or not pages.has(item):
		return
	pages.erase(item)
	item.queue_free()
	pages_collected += 1
	_play("pickup")
	_update_objective()
	if pages_collected >= TOTAL_PAGES:
		_escape_zone.unlocked = true
		_toast("All pages found! Get out through the front door!", 4.0)
	else:
		_toast("Found a homework page! (%d / %d)" % [pages_collected, TOTAL_PAGES])


# ----------------------------------------------------------------- drawing

## F1 debug view: wall shapes come from the CollisionShape2D nodes under Walls.
func _draw_debug() -> void:
	for child in _walls.get_children():
		var cs := child as CollisionShape2D
		var size: Vector2 = (cs.shape as RectangleShape2D).size
		var rect := Rect2(cs.position - size / 2.0, size)
		_debug_layer.draw_rect(rect, Color(1, 0, 0, 0.30))
		_debug_layer.draw_rect(rect, Color(1, 0, 0, 0.9), false, 1.0)
	for e in LevelData.EDGES:
		_debug_layer.draw_line(LevelData.NODES[e[0]], LevelData.NODES[e[1]], Color(0, 1, 1, 0.9), 2.0)
	for node_name in LevelData.NODES.keys():
		_debug_layer.draw_circle(LevelData.NODES[node_name], 4.0, Color(0, 1, 1))
		_debug_layer.draw_string(ThemeDB.fallback_font, LevelData.NODES[node_name] + Vector2(5, -5),
			node_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.8, 1, 1))
