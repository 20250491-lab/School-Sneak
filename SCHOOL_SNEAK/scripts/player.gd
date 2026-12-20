class_name Player
extends CharacterBody2D
## The student. WASD / arrow keys to move, hold SHIFT to sneak.

const WALK_SPEED := 125.0
const SNEAK_SPEED := 58.0

var sneaking := false
var moving := false
var frozen := false

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	# Collision layers, shape and sprite are set up in player.tscn (see the Inspector).
	_sprite.play("idle")


func _physics_process(_delta: float) -> void:
	if frozen:
		velocity = Vector2.ZERO
		moving = false
		return
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		dir.y += 1.0
	sneaking = Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_CTRL)

	velocity = dir.normalized() * (SNEAK_SPEED if sneaking else WALK_SPEED)
	move_and_slide()
	moving = dir != Vector2.ZERO

	if dir.x < 0.0:
		_sprite.flip_h = true
	elif dir.x > 0.0:
		_sprite.flip_h = false

	var anim := "idle"
	if moving:
		anim = "sneak" if sneaking else "walk"
	if _sprite.animation != anim:
		_sprite.play(anim)


## How far away the teacher can hear you (0 when standing still).
func noise_radius() -> float:
	if not moving:
		return 0.0
	return 38.0 if sneaking else 100.0


func set_caught() -> void:
	frozen = true
	_sprite.play("caught")


func set_won() -> void:
	frozen = true
	_sprite.flip_h = false
	_sprite.play("win")
