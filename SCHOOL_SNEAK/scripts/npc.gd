class_name NPC
extends StaticBody2D
## A friendly student. Press E nearby to hear a hint.
## npc.tscn is NPC1 (Kenji); npc2.tscn inherits it and swaps the sprite, name and lines.

@export var display_name := "Student"
@export var lines: PackedStringArray = PackedStringArray()

var _line_index := 0

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	_sprite.play("idle")
	_sprite.speed_scale = randf_range(0.8, 1.2)
	_sprite.frame = randi() % 4


func next_line() -> String:
	if lines.is_empty():
		return "..."
	var line: String = lines[_line_index % lines.size()]
	_line_index += 1
	return line
