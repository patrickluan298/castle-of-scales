extends CharacterBody2D

const IDLE := preload("res://assets/sprites/characters/dragao-bebe/128/dragao-bebe-128.png")
const WALK := preload("res://assets/sprites/characters/dragao-bebe/128/caminhada/dragao-bebe-caminhada-128.png")
const FIRE := preload("res://assets/sprites/characters/dragao-bebe/128/ataque-fogo-azul/dragao-bebe-ataque-fogo-azul-128.png")
const CELL := 128
const COLUMNS := 4
const FOOT_ROWS := [102, 104, 104, 110, 114, 110, 104, 104]
const WALK_FPS := 10.0
const SPEED := 252.0
const STOP_DISTANCE := 48.0
const FOLLOW_DISTANCE := 64.0
const PATH_INTERVAL := 0.15
const FIRE_FRAMES := 6
const FIRE_FRAME_TIME := 0.10

var _target: Node2D
var _chasing := false
var _path_time := 0.0
var _walk_time := 0.0
var _facing_row := 1
var _fire_time := 0.0

@onready var _sprite: Sprite2D = $Visual
@onready var _agent: NavigationAgent2D = $NavigationAgent2D


func _ready() -> void:
	set_physics_process(false)
	_show_idle()


func seguir(target: Node2D) -> void:
	_target = target
	_ativar()


func chegar_com(target: Node2D, deslocamento: Vector2) -> void:
	var origem := global_transform
	origem.origin = target.global_position
	var colisao := KinematicCollision2D.new()
	if test_move(origem, deslocamento, colisao):
		deslocamento = colisao.get_travel()
	reposicionar(origem.origin + deslocamento)
	seguir(target)


func esperar() -> void:
	_target = null
	reposicionar(global_position)
	_ativar()


func _ativar() -> void:
	if _fire_time <= 0.0:
		_show_idle()
	show()
	set_physics_process(true)


func reposicionar(ponto: Vector2) -> void:
	global_position = ponto
	velocity = Vector2.ZERO
	_path_time = 0.0
	_chasing = false
	_walk_time = 0.0


func iluminar(ponto: Vector2) -> void:
	_face(global_position.direction_to(ponto))
	_fire_time = FIRE_FRAMES * FIRE_FRAME_TIME
	_sprite.texture = FIRE
	_sprite.region_rect = Rect2(0, _facing_row * CELL, CELL, CELL)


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
	if _fire_time > 0.0:
		_fire_time = maxf(_fire_time - delta, 0.0)
		if _fire_time > 0.0:
			var frame := FIRE_FRAMES - ceili(_fire_time / FIRE_FRAME_TIME)
			_sprite.region_rect = Rect2(clampi(frame, 0, FIRE_FRAMES - 1) * CELL, _facing_row * CELL, CELL, CELL)
			return
		_show_idle()
	if not is_instance_valid(_target):
		return
	var offset := _target.global_position - global_position
	var distance := offset.length()
	var follow_radius := STOP_DISTANCE if _chasing else FOLLOW_DISTANCE
	var blocked := test_move(global_transform, offset)
	_chasing = distance > follow_radius or blocked
	velocity = Vector2.ZERO
	if _chasing:
		var next_point := _target.global_position
		if blocked:
			if NavigationServer2D.map_get_iteration_id(_agent.get_navigation_map()) == 0:
				return
			_path_time -= delta
			if _path_time <= 0.0:
				_agent.target_position = _target.global_position
				_path_time = PATH_INTERVAL
			next_point = _agent.get_next_path_position()
		else:
			_path_time = 0.0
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
	if direction.is_zero_approx():
		return
	_facing_row = posmod(2 - roundi(direction.angle() / (TAU / 8.0)), 8)
	_sprite.offset.y = -FOOT_ROWS[_facing_row]


func _show_idle() -> void:
	var row := floori(_facing_row / float(COLUMNS))
	_sprite.texture = IDLE
	_sprite.region_rect = Rect2((_facing_row % COLUMNS) * CELL, row * CELL, CELL, CELL)


func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 15, Color("#10151a99"), true, -1.0, true)
