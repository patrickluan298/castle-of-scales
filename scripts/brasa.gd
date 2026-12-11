extends CharacterBody2D

const IDLE := preload("res://assets/sprites/characters/dragao-bebe/dragao-bebe-64.png")
const WALK := preload("res://assets/sprites/characters/dragao-bebe/caminhada/dragao-bebe-caminhada-64.png")
const CELL := 64
const COLUMNS := 4
const FOOT_ROWS := [51, 52, 52, 55, 57, 55, 52, 52]
const WALK_FPS := 10.0
const SPEED := 252.0
const STOP_DISTANCE := 48.0
const FOLLOW_DISTANCE := 64.0
const PATH_INTERVAL := 0.15

var _target: Node2D
var _chasing := false
var _path_time := 0.0
var _walk_time := 0.0
var _facing_row := 1

@onready var _sprite: Sprite2D = $Visual
@onready var _agent: NavigationAgent2D = $NavigationAgent2D


func _ready() -> void:
	set_physics_process(false)


func descend_from_table(launch_point: Vector2, target: Node2D) -> void:
	_target = target
	_face(launch_point.direction_to(global_position))
	_show_idle()
	_sprite.position = to_local(launch_point)
	show()

	var jump := create_tween().set_trans(Tween.TRANS_QUAD)
	jump.tween_property(_sprite, "position", _sprite.position + Vector2(16, -9), 0.13).set_ease(Tween.EASE_OUT)
	jump.tween_property(_sprite, "position", Vector2.ZERO, 0.32).set_ease(Tween.EASE_IN)
	jump.tween_callback(set_physics_process.bind(true))


func _physics_process(delta: float) -> void:
	var offset := _target.global_position - global_position
	var distance := offset.length()
	var follow_radius := STOP_DISTANCE if _chasing else FOLLOW_DISTANCE
	_chasing = distance > follow_radius or test_move(global_transform, offset)
	velocity = Vector2.ZERO
	if _chasing:
		_path_time -= delta
		if _path_time <= 0.0:
			_agent.target_position = _target.global_position
			_path_time = PATH_INTERVAL
		var next_point := _agent.get_next_path_position()
		var speed := clampf((distance - STOP_DISTANCE) * 8.0, 90.0, SPEED)
		velocity = ((next_point - global_position) / delta).limit_length(speed)
	else:
		_path_time = 0.0

	move_and_slide()
	var movement := get_real_velocity()
	if movement.length_squared() <= 16.0:
		_walk_time = 0.0
		_show_idle()
		return

	_face(movement)
	_sprite.texture = WALK
	_sprite.region_rect = Rect2(floori(_walk_time * WALK_FPS) * CELL, _facing_row * CELL, CELL, CELL)
	_walk_time = fposmod(_walk_time + delta, COLUMNS / WALK_FPS)


func _face(direction: Vector2) -> void:
	_facing_row = posmod(2 - roundi(direction.angle() / (TAU / 8.0)), 8)
	_sprite.offset.y = CELL * 0.5 - FOOT_ROWS[_facing_row]


func _show_idle() -> void:
	var row := floori(_facing_row / float(COLUMNS))
	_sprite.texture = IDLE
	_sprite.region_rect = Rect2((_facing_row % COLUMNS) * CELL, row * CELL, CELL, CELL)


func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 15, Color("#10151a99"), true, -1.0, true)
