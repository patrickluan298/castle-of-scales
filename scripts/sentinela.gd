extends CharacterBody2D

signal defeated
signal perfect_dodge

enum State { PATROL, ALERT, CHASE, WINDUP, RECOVER, SEARCH, RETURN, DEFEATED }

const Player := preload("res://scripts/protagonista.gd")
const Visao := preload("res://scripts/visao.gd")
const MAX_HEALTH := 110
const SIGHT := 290.0
const SIGHT_IN_RAIN := 215.0
const SIGHT_ARC := 0.48
const ATTACK_RANGE := 92.0
const ATTACK_ARC := 0.52
const ATTACK_DAMAGE := 24
const WINDUP_TIME := 0.68

@export var patrol_offset := Vector2(154, 0)

var player: Player
var health := MAX_HEALTH
var state := State.PATROL
var facing := Vector2.LEFT
var last_seen := Vector2.ZERO
var rain := 0.0
var limites_da_guarda := Rect2()

var _home := Vector2.ZERO
var _patrol_goal := Vector2.ZERO
var _time := 0.0
var _search_facing := Vector2.ZERO
var _nav_goal := Vector2.INF

@onready var _navigation: NavigationAgent2D = $NavigationAgent2D


func _ready() -> void:
	_home = global_position
	_patrol_goal = _home + patrol_offset


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	_time = maxf(0.0, _time - delta)
	var player_sight := lerpf(Visao.ALCANCE_KIRO, Visao.ALCANCE_KIRO_CHUVA, rain)
	visible = player.global_position.distance_squared_to(global_position) <= player_sight * player_sight \
		and Visao.entre_pontos(get_world_2d(), player.global_position + Vector2(0, -16), target_point())

	if player.health == 0 or state == State.DEFEATED:
		return

	var sees := _sees_player()
	if sees:
		last_seen = player.global_position

	match state:
		State.PATROL, State.RETURN:
			if sees:
				_start(State.ALERT, 0.35)
			elif state == State.RETURN:
				if _walk_toward(_home, 92.0):
					_start(State.PATROL)
			elif _walk_toward(_patrol_goal, 66.0):
				_patrol_goal = _home if _patrol_goal != _home else _home + patrol_offset
				facing = global_position.direction_to(_patrol_goal)
		State.ALERT:
			if _time == 0.0:
				_pursue_or_search(sees)
		State.CHASE:
			if not sees:
				_start(State.SEARCH, 2.3)
			elif global_position.distance_to(last_seen) <= ATTACK_RANGE - 13.0:
				facing = global_position.direction_to(last_seen)
				_start(State.WINDUP, WINDUP_TIME)
			else:
				_walk_toward(last_seen, 125.0)
		State.WINDUP:
			if _time == 0.0:
				_resolve_attack()
				_start(State.RECOVER, 0.85)
		State.RECOVER:
			if _time == 0.0:
				_pursue_or_search(sees)
		State.SEARCH:
			if sees:
				_start(State.CHASE)
			elif _time == 0.0:
				_start(State.RETURN)
			elif _walk_toward(last_seen, 102.0):
				facing = _search_facing.rotated((2.3 - _time) * 3.0)
	if visible:
		queue_redraw()


func estado_para_salvar() -> Dictionary:
	return {"vida": health, "posicao": global_position}


func restaurar(dados: Dictionary) -> void:
	if dados.is_empty():
		return
	health = dados["vida"]
	global_position = dados["posicao"]
	_start(State.RETURN)


func target_point() -> Vector2:
	return global_position + Vector2(0, -10)


func in_combat() -> bool:
	return state in [State.ALERT, State.CHASE, State.WINDUP, State.RECOVER, State.SEARCH]


func take_damage(amount: int) -> bool:
	if state == State.DEFEATED:
		return false
	health = maxi(health - amount, 0)
	if health == 0:
		_start(State.DEFEATED)
		defeated.emit()
	else:
		if state in [State.PATROL, State.RETURN, State.SEARCH]:
			last_seen = player.global_position
			facing = global_position.direction_to(last_seen)
			_start(State.ALERT, 0.30)
		queue_redraw()
	return true


func _sees_player() -> bool:
	if limites_da_guarda.has_area() and not limites_da_guarda.has_point(player.global_position):
		return false
	var alvo := player.global_position + Vector2(0, -10)
	var alcance := lerpf(SIGHT, SIGHT_IN_RAIN, rain)
	return Visao.dentro_do_arco(target_point(), alvo, facing, alcance, SIGHT_ARC) \
		and Visao.entre_pontos(get_world_2d(), target_point(), alvo)


func _walk_toward(goal: Vector2, speed: float) -> bool:
	if global_position.distance_squared_to(goal) <= 81.0:
		return true
	if NavigationServer2D.map_get_iteration_id(_navigation.get_navigation_map()) == 0:
		return false
	if _nav_goal.distance_squared_to(goal) > 64.0:
		_nav_goal = goal
		_navigation.target_position = goal
	var step := _navigation.get_next_path_position()
	if step.is_equal_approx(global_position):
		return false
	facing = global_position.direction_to(step)
	velocity = facing * speed
	move_and_slide()
	return false


func _pursue_or_search(sees: bool) -> void:
	if sees:
		_start(State.CHASE)
	else:
		_start(State.SEARCH, 2.3)


func _start(next: State, seconds := 0.0) -> void:
	state = next
	_time = seconds
	velocity = Vector2.ZERO
	if next == State.SEARCH:
		_search_facing = facing
	if next == State.DEFEATED:
		$CollisionShape2D.set_deferred("disabled", true)
	queue_redraw()


func _covers(point: Vector2) -> bool:
	return Visao.dentro_do_arco(global_position, point, facing, ATTACK_RANGE, ATTACK_ARC) \
		and Visao.entre_pontos(get_world_2d(), target_point(), point + Vector2(0, -10))


func _resolve_attack() -> void:
	if player.is_dodging():
		if (_covers(player.dodge_origin) or _covers(player.global_position)) and player.perfect_dodge():
			perfect_dodge.emit()
	elif _covers(player.global_position):
		player.take_damage(ATTACK_DAMAGE)


func _draw() -> void:
	if state == State.WINDUP:
		var area_ataque := PackedVector2Array([Vector2.ZERO])
		var angle := acos(ATTACK_ARC)
		for i in range(15):
			area_ataque.append(facing.rotated(lerpf(-angle, angle, float(i) / 14.0)) * ATTACK_RANGE)
		draw_colored_polygon(area_ataque, Color(0.84, 0.25, 0.13, 0.27 + (1.0 - _time / WINDUP_TIME) * 0.32))
		draw_polyline(area_ataque, Color("#ffbc84"), 2.0, true)
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.44))
	draw_circle(Vector2.ZERO, 29, Color("#111c18b0"))
	draw_set_transform(Vector2.ZERO)
	if state == State.DEFEATED:
		draw_colored_polygon(PackedVector2Array([Vector2(-24, 2), Vector2(-18, -10), Vector2(3, -8), Vector2(25, -2), Vector2(19, 7)]), Color("#54645b"))
		return

	var stone := Color("#7e9889") if state == State.RECOVER else Color("#536e65")
	draw_colored_polygon(PackedVector2Array([Vector2(-22, 4), Vector2(-27, -20), Vector2(-18, -40), Vector2(-7, -47), Vector2(15, -45), Vector2(25, -27), Vector2(21, 3)]), Color("#203c35"))
	draw_colored_polygon(PackedVector2Array([Vector2(-19, -9), Vector2(-20, -27), Vector2(-9, -43), Vector2(13, -41), Vector2(21, -24), Vector2(13, -6)]), stone)
	draw_polyline(PackedVector2Array([Vector2(-20, -27), Vector2(-8, -21), Vector2(3, -33), Vector2(14, -30)]), Color("#2c5145"), 3.0)
	draw_circle(Vector2(facing.x * 10, -31 + facing.y * 5), 3.8, Color("#ffe18e"))
	draw_rect(Rect2(-22, -55, 44, 4), Color("#13231e"))
	draw_rect(Rect2(-22, -55, 44.0 * health / MAX_HEALTH, 4), Color("#ea876c"))
	match state:
		State.ALERT, State.WINDUP:
			_marcar("!", Color("#ffcf82"))
		State.SEARCH:
			_marcar("?", Color("#f8eed3"))
		State.RECOVER:
			_marcar("Aberto", Color("#c4eaca"))


func _marcar(value: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var x := -font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5
	draw_string_outline(font, Vector2(x, -60), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color("#19251f"))
	draw_string(font, Vector2(x, -60), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
