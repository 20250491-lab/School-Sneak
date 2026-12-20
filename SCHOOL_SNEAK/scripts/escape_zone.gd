class_name EscapeZone
extends Area2D
## The exit outside the front door. Its size comes from the CollisionShape2D,
## so you can resize it in the editor. It turns green once all pages are found.

var unlocked := false:
	set(value):
		unlocked = value
		queue_redraw()

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _rect() -> Rect2:
	var size: Vector2 = (_shape.shape as RectangleShape2D).size
	return Rect2(_shape.position - size / 2.0, size)


## True if a point in the world is inside the zone.
func contains(world_point: Vector2) -> bool:
	return _rect().has_point(to_local(world_point))


func _draw() -> void:
	var r := _rect()
	draw_rect(r, Color(0.2, 1.0, 0.4, 0.30) if unlocked else Color(1, 1, 1, 0.10))
	draw_rect(r, Color(1, 1, 1, 0.7 if unlocked else 0.3), false, 2.0)
	draw_string(ThemeDB.fallback_font, r.position + Vector2(0, 28),
		"ESCAPE!" if unlocked else "START", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Color.WHITE)
