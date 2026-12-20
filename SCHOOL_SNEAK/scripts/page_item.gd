class_name PageItem
extends Area2D
## A collectible homework page. When the player touches it, it tells Main.

signal collected(item: PageItem)

const SPRITE_Y := -14.5  # resting height of the sprite (same as in page_item.tscn)

var _t := 0.0

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	_t = randf() * 6.0
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	_sprite.position.y = SPRITE_Y + sin(_t * 3.0) * 3.0  # gentle bobbing
	queue_redraw()


func _draw() -> void:
	# soft yellow glow behind the page
	draw_circle(Vector2(0, -10), 17.0 + sin(_t * 4.0) * 2.0, Color(1.0, 0.95, 0.4, 0.22))


func _on_body_entered(body: Node) -> void:
	if body is Player:
		collected.emit(self)
