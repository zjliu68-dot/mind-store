class_name StorePlayer
extends CharacterBody2D

signal interact_pressed

@export var speed := 300.0
@export var acceleration := 1800.0
@export var friction := 2200.0
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
var _facing_row := 0
var _walk_time := 0.0

const WALK_MIN := Vector2(165.0, 225.0)
const WALK_MAX := Vector2(795.0, 555.0)

func _ready() -> void:
	add_to_group("Player")
	if GameManager.is_assessment_mode() and GameManager.assessment_origin.is_finite():
		global_position = GameManager.assessment_origin
	GameManager.assessment_origin = Vector2.INF
	queue_redraw()
	_update_depth()

func _physics_process(delta: float) -> void:
	if GameManager.is_input_locked:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	var input_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_vector != Vector2.ZERO:
		velocity = velocity.move_toward(input_vector * speed, acceleration * delta)
		_facing_row = 2 if input_vector.x < 0 else 3 if input_vector.x > 0 else 1 if input_vector.y < 0 else 0
		_walk_time += delta
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		_walk_time = 0.0
	if sprite:
		sprite.frame = _facing_row * 4 + (int(_walk_time * 8.0) % 4 if input_vector != Vector2.ZERO else 0)
	move_and_slide()
	global_position.x = clampf(global_position.x, WALK_MIN.x, WALK_MAX.x)
	global_position.y = clampf(global_position.y, WALK_MIN.y, WALK_MAX.y)
	_update_depth()
	if Input.is_action_just_pressed("interact"):
		interact_pressed.emit()
	if sprite == null:
		queue_redraw()

func _update_depth() -> void:
	z_index = int(global_position.y)

func _draw() -> void:
	if sprite:
		return
	draw_circle(Vector2.ZERO, 16.0, Color("#79b9d5"))
	draw_circle(Vector2.ZERO, 12.0, Color("#d8f2f4"))
	draw_line(Vector2(-7, -2), Vector2(7, -2), Color("#264653"), 2.0)
