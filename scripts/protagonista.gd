@tool
extends CharacterBody2D

const IDLE := preload("res://assets/sprites/characters/kiro/kiro-64.png")
const WALK := preload("res://assets/sprites/characters/kiro/caminhada/kiro-caminhada-64.png")
const ATTACK := preload("res://assets/sprites/characters/kiro/ataque-espada/kiro-ataque-corpo-64.png")
const SPEED := 222.0
const CELL := 64
const FRAMES_PER_ROW := 4
const WALK_FPS := 8.0
const DIRECTION_STEP := TAU / 8.0
# Matches duracao_por_coluna_ms in kiro-ataque-poses.json.
const ATTACK_FRAME_TIMES := [0.115, 0.145, 0.085, 0.160]

var touch_direction := Vector2.ZERO
var can_move := true:
	set(enabled):
		can_move = enabled
		if not enabled:
			velocity = Vector2.ZERO
			_attack_frame = -1
			_walk_time = 0.0
			if is_node_ready():
				_show_locomotion(false)

# Atlas order starts at south and turns through southeast, east and northeast.
var _facing_row := 4
var _walk_time := 0.0
var _attack_frame := -1
var _attack_time := 0.0

@onready var _body: Sprite2D = $Visual/Corpo
@onready var _sword: Sprite2D = $Visual/Espada
@onready var _glove: Sprite2D = $Visual/Luva


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if _attack_frame >= 0:
		_advance_attack(delta)
		if _attack_frame >= 0:
			return

	var direction := _movement_direction() if can_move else Vector2.ZERO
	_face(direction)
	velocity = direction * SPEED
	move_and_slide()

	var walking := get_real_velocity().length_squared() > 16.0
	_show_locomotion(walking)
	_walk_time = fposmod(_walk_time + delta, FRAMES_PER_ROW / WALK_FPS) if walking else 0.0


func start_attack() -> void:
	if not can_move or _attack_frame >= 0:
		return

	_face(_movement_direction())
	velocity = Vector2.ZERO
	_walk_time = 0.0
	_attack_time = 0.0
	_attack_frame = 0
	_show_attack_frame()


func look_at_point(point: Vector2) -> void:
	if _attack_frame < 0:
		_face(global_position.direction_to(point))
		_show_locomotion(false)


func _movement_direction() -> Vector2:
	if touch_direction != Vector2.ZERO:
		return touch_direction
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func _face(direction: Vector2) -> void:
	if direction != Vector2.ZERO:
		_facing_row = posmod(2 - roundi(direction.angle() / DIRECTION_STEP), 8)


func _advance_attack(delta: float) -> void:
	_attack_time += delta
	var previous_frame := _attack_frame
	while _attack_time >= ATTACK_FRAME_TIMES[_attack_frame]:
		_attack_time -= ATTACK_FRAME_TIMES[_attack_frame]
		_attack_frame += 1
		if _attack_frame == ATTACK_FRAME_TIMES.size():
			_attack_frame = -1
			return

	if _attack_frame != previous_frame:
		_show_attack_frame()


func _show_locomotion(walking: bool) -> void:
	_sword.hide()
	_glove.hide()
	if walking:
		_body.texture = WALK
		_body.region_rect = _cell_rect(floori(_walk_time * WALK_FPS), _facing_row)
	else:
		_body.texture = IDLE
		var row := floori(_facing_row / float(FRAMES_PER_ROW))
		_body.region_rect = _cell_rect(_facing_row % FRAMES_PER_ROW, row)


func _show_attack_frame() -> void:
	var region := _cell_rect(_attack_frame, _facing_row)
	_body.texture = ATTACK
	_body.region_rect = region
	_sword.region_rect = region
	_glove.region_rect = region
	_sword.show()
	_glove.show()


func _cell_rect(column: int, row: int) -> Rect2:
	return Rect2(column * CELL, row * CELL, CELL, CELL)


func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.44))
	draw_circle(Vector2.ZERO, 22.0, Color("#10151abb"), true, -1.0, true)
