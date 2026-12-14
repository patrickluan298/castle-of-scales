@tool
extends CharacterBody2D

signal strike(direction: Vector2, empowered: bool)
signal health_changed(remaining: int)
signal death_animation_finished

enum Action { NONE, ATTACK, HURT, DEATH }

const IDLE := preload("res://assets/sprites/characters/kiro/128/kiro-128.png")
const WALK := preload("res://assets/sprites/characters/kiro/128/caminhada/kiro-caminhada-128.png")
const ACTION_TEXTURES := {
	Action.ATTACK: preload("res://assets/sprites/characters/kiro/128/ataque-espada/kiro-ataque-corpo-128.png"),
	Action.HURT: preload("res://assets/sprites/characters/kiro/128/dano/kiro-dano-128.png"),
	Action.DEATH: preload("res://assets/sprites/characters/kiro/128/morte/kiro-morte-128.png"),
}
const ACTION_FRAME_TIMES := {
	# Attack timings match kiro-ataque-poses.json. The last death frame holds until reload.
	Action.ATTACK: [0.115, 0.145, 0.085, 0.160],
	Action.HURT: [0.100, 0.160, 0.150, 0.100],
	Action.DEATH: [0.105, 0.125, 0.115, 0.105, 0.140, INF],
}
const SPEED := 222.0
const CELL := 128
const FRAMES_PER_ROW := 4
const WALK_FPS := 8.0
const FOOTSTEP_FRAMES := [0, 2]
const DIRECTION_STEP := TAU / 8.0
const STRIKE_FRAME := 2
const MAX_HEALTH := 100
const MAX_STAMINA := 100.0
const MAX_FURY := 100.0
const ATTACK_COST := 18
const DODGE_COST := 28
const UPGRADED_DODGE_COST := 18
const DODGE_SPEED := 430.0
const DODGE_DURATION := 0.23
const PERFECT_WINDOW := 0.15
const STAMINA_DELAY := 0.6
const STAMINA_RECOVERY := 36.0

var touch_direction := Vector2.ZERO
var health := MAX_HEALTH
var stamina := MAX_STAMINA
var fury := 0.0
var dodge_upgraded := false
var in_combat := false
var can_move := true:
	set(enabled):
		can_move = enabled
		if not enabled:
			velocity = Vector2.ZERO
			_reset_walk_cycle()
			if _action == Action.ATTACK:
				_action = Action.NONE
				_body.modulate = Color.WHITE
			if is_node_ready() and _action == Action.NONE:
				_show_locomotion()

# Atlas order starts at south and turns through southeast, east and northeast.
var _facing_row := 0
var _walk_time := 0.0
var _walk_frame := -1
var _action := Action.NONE
var _action_frame := 0
var _action_time := 0.0
var _empowered := false
var _dodge_remaining := 0.0
var _dodge_direction := Vector2.ZERO
var dodge_origin := Vector2.ZERO
var _perfect_awarded := false
var _stamina_delay := 0.0
var _fury_delay := 0.0

@onready var _body: Sprite2D = $Visual/Corpo
@onready var _sword: Sprite2D = $Visual/Espada
@onready var _glove: Sprite2D = $Visual/Luva
@onready var _som_ataque: AudioStreamPlayer2D = $SomAtaque
@onready var _som_passos: AudioStreamPlayer2D = $SomPassos


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if can_move and health > 0:
		_recover_resources(delta)
		if _dodge_remaining > 0.0:
			velocity = _dodge_direction * DODGE_SPEED
			move_and_slide()
			_dodge_remaining = maxf(_dodge_remaining - delta, 0.0)
			if not is_dodging():
				_body.modulate = Color.WHITE
			return

	if _action != Action.NONE:
		_advance_action(delta)
		if _action != Action.NONE:
			return

	var direction := _movement_direction() if can_move else Vector2.ZERO
	_face(direction)
	velocity = direction * SPEED
	move_and_slide()

	if get_real_velocity().length_squared() > 16.0:
		_advance_walk(delta)
	else:
		_reset_walk_cycle()
		_show_locomotion()


func start_attack(empowered := false) -> void:
	if not can_move or _action != Action.NONE or is_dodging():
		return
	if empowered:
		if fury < MAX_FURY:
			return
		fury = 0.0
	elif not _spend_stamina(ATTACK_COST):
		return
	_empowered = empowered
	_face(_movement_direction())
	_start_action(Action.ATTACK)


func dodge_cost() -> int:
	return UPGRADED_DODGE_COST if dodge_upgraded else DODGE_COST


func start_dodge() -> void:
	if not can_move or _action != Action.NONE or is_dodging():
		return
	if not _spend_stamina(dodge_cost()):
		return
	_dodge_direction = _movement_direction()
	if _dodge_direction == Vector2.ZERO:
		_dodge_direction = _facing_direction()
	_face(_dodge_direction)
	dodge_origin = global_position
	_dodge_remaining = DODGE_DURATION
	_perfect_awarded = false
	_reset_walk_cycle()
	_show_locomotion(0)
	_body.modulate = Color(0.68, 0.88, 1.0, 0.65)


func is_dodging() -> bool:
	return _dodge_remaining > 0.0


func perfect_dodge() -> bool:
	if _dodge_remaining <= DODGE_DURATION - PERFECT_WINDOW or _perfect_awarded:
		return false
	_perfect_awarded = true
	gain_fury(40.0)
	return true


func gain_fury(amount: float) -> void:
	fury = minf(fury + amount, MAX_FURY)
	_fury_delay = 2.0


func take_damage(amount: int) -> void:
	if health <= 0 or _action == Action.DEATH or is_dodging():
		return
	health = maxi(health - amount, 0)
	if health == 0:
		die()
	else:
		react_to_hit()
	health_changed.emit(health)


func _spend_stamina(cost: int) -> bool:
	if stamina < cost:
		return false
	stamina -= cost
	_stamina_delay = STAMINA_DELAY
	return true


func _recover_resources(delta: float) -> void:
	_stamina_delay = maxf(_stamina_delay - delta, 0.0)
	if _stamina_delay == 0.0:
		stamina = minf(stamina + STAMINA_RECOVERY * delta, MAX_STAMINA)
	_fury_delay = maxf(_fury_delay - delta, 0.0)
	if not in_combat and _fury_delay == 0.0:
		fury = maxf(fury - 10.0 * delta, 0.0)


func react_to_hit() -> void:
	if _action != Action.DEATH:
		_start_action(Action.HURT)


func die() -> void:
	if _action != Action.DEATH:
		_start_action(Action.DEATH)


func is_in_reaction() -> bool:
	return _action == Action.HURT or _action == Action.DEATH


func look_at_point(point: Vector2) -> void:
	if _action == Action.NONE:
		_face(global_position.direction_to(point))
		_show_locomotion()


func _movement_direction() -> Vector2:
	if touch_direction != Vector2.ZERO:
		return touch_direction
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func _face(direction: Vector2) -> void:
	if direction != Vector2.ZERO:
		_facing_row = posmod(2 - roundi(direction.angle() / DIRECTION_STEP), 8)


func _facing_direction() -> Vector2:
	return Vector2.from_angle((2 - _facing_row) * DIRECTION_STEP)


func _start_action(action: Action) -> void:
	velocity = Vector2.ZERO
	_reset_walk_cycle()
	_action = action
	_dodge_remaining = 0.0
	_body.modulate = Color("#ffc171") if action == Action.ATTACK and _empowered else Color.WHITE
	_action_time = 0.0
	_action_frame = 0
	_show_action_frame()


func _advance_action(delta: float) -> void:
	var frame_times: Array = ACTION_FRAME_TIMES[_action]
	_action_time += delta
	while _action_time >= frame_times[_action_frame]:
		_action_time -= frame_times[_action_frame]
		_action_frame += 1
		if _action_frame == frame_times.size():
			_action = Action.NONE
			_body.modulate = Color.WHITE
			return
		_show_action_frame()
		if _action == Action.DEATH and health == 0 and _action_frame == frame_times.size() - 1:
			death_animation_finished.emit()
		if _action == Action.ATTACK and _action_frame == STRIKE_FRAME:
			if AudioServer.get_driver_name() != "Dummy":
				_som_ataque.play()
			strike.emit(_facing_direction(), _empowered)
			if _action != Action.ATTACK:
				return


func _advance_walk(delta: float) -> void:
	var frame := floori(_walk_time * WALK_FPS)
	_show_locomotion(frame)
	if frame != _walk_frame and frame in FOOTSTEP_FRAMES and AudioServer.get_driver_name() != "Dummy":
		_som_passos.play()
	_walk_frame = frame
	_walk_time = fposmod(_walk_time + delta, FRAMES_PER_ROW / WALK_FPS)


func _reset_walk_cycle() -> void:
	_walk_time = 0.0
	_walk_frame = -1


func _show_locomotion(walk_frame := -1) -> void:
	_sword.hide()
	_glove.hide()
	if walk_frame >= 0:
		_body.texture = WALK
		_body.region_rect = _cell_rect(walk_frame, _facing_row)
	else:
		_body.texture = IDLE
		var row := floori(_facing_row / float(FRAMES_PER_ROW))
		_body.region_rect = _cell_rect(_facing_row % FRAMES_PER_ROW, row)


func _show_action_frame() -> void:
	var region := _cell_rect(_action_frame, _facing_row)
	_body.texture = ACTION_TEXTURES[_action]
	_body.region_rect = region
	var armed := _action == Action.ATTACK
	if armed:
		_sword.region_rect = region
		_glove.region_rect = region
	_sword.visible = armed
	_glove.visible = armed


func _cell_rect(column: int, row: int) -> Rect2:
	return Rect2(column * CELL, row * CELL, CELL, CELL)


func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.44))
	draw_circle(Vector2.ZERO, 22.0, Color("#10151abb"), true, -1.0, true)
