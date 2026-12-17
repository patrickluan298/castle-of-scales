extends Control

signal interaction_pressed
signal inventory_pressed
signal equip_pressed
signal infusion_pressed
signal attack_pressed
signal dodge_pressed
signal fury_pressed
signal brasa_pressed
signal retry_save_pressed

const SWORD := preload("res://assets/sprites/characters/kiro/128/ataque-espada/espada-base-128.png")
const TEXTURA_POCAO := preload("res://assets/sprites/items/pocao-de-cura.tres")
const Inventario := preload("res://scripts/inventario.gd")
const Player := preload("res://scripts/protagonista.gd")
const PainelDoBau := preload("res://scripts/painel_do_bau.gd")
const PAPER := Color("#f4e5c4")
const MUTED := Color("#c3ccbf")
const GOLD := Color("#f3c67e")
const GREEN := Color("#c0e6a1")
const INK := Color("#182320f0")
const BORDER := Color("#829482")
const WARNING := Color("#ffcb99")
const STICK_RADIUS := 56.0
const BUTTON_RADIUS := 32.0
const TITLE_HEIGHT := 118.0

var move_direction := Vector2.ZERO
var inventory_open := false
var painel_bau := PainelDoBau.new()

var _mobile := OS.has_feature("mobile")
var _touch_enabled := _mobile or "--touch" in OS.get_cmdline_user_args()
var _stick_finger := -1
var _stick_offset := Vector2.ZERO
var _location := ""
var _world_clock := ""
var _raining := false
var _time_offset := ""
var _objective := ""
var _context := ""
var _complete := false
var _action := ""
var _hint_key := ""
var _hint := ""
var _has_sword := false
var _equipped := false
var _infusions := 0
var _progress := ""
var _xp_reward := 0
var _save_pending := false
var _save_notice := ""
var _recent_save := false
var _mission_title := "EXPLORE OS ARREDORES"
var _health := Player.MAX_HEALTH
var _stamina := int(Player.MAX_STAMINA)
var _fury := 0
var _attack_ready := true
var _dodge_ready := true
var _fury_unlocked := false
var _brasa_command := ""
var _brasa_command_enabled := false
var _combat_notice := ""
var _combat_timer := Timer.new()
var _feedback_timer := Timer.new()
var _safe := Rect2()
var _area_segura_fisica := Rect2i()
var _font := ThemeDB.fallback_font
var _bold := FontVariation.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bold.base_font = _font
	_bold.variation_embolden = 0.45
	_feedback_timer.one_shot = true
	_feedback_timer.wait_time = 3.0
	_feedback_timer.timeout.connect(_clear_feedback)
	add_child(_feedback_timer)
	_combat_timer.one_shot = true
	_combat_timer.wait_time = 1.8
	_combat_timer.timeout.connect(_clear_combat_notice)
	add_child(_combat_timer)
	add_child(painel_bau)
	resized.connect(_update_layout)
	_update_layout()
	set_process(_mobile)


func _process(_delta: float) -> void:
	if DisplayServer.get_display_safe_area() != _area_segura_fisica:
		_update_layout()


func set_location(location: String) -> void:
	_location = location
	queue_redraw()


func set_world_clock(hour: String, phase: String, raining: bool, offset := "") -> void:
	var caption := "%s  ·  %s" % [hour, phase]
	if _world_clock == caption and _raining == raining and _time_offset == offset:
		return
	_world_clock = caption
	_raining = raining
	_time_offset = offset
	queue_redraw()


func set_objective(objective: String, context: String, complete := false, title := "EXPLORE OS ARREDORES") -> void:
	_objective = objective
	_context = context
	_complete = complete
	_mission_title = title
	queue_redraw()


func set_context_action(action: String, hint_key: String, hint: String) -> void:
	if _action == action and _hint_key == hint_key and _hint == hint:
		return
	_action = action
	_hint_key = hint_key
	_hint = hint
	queue_redraw()


func set_equipment(has_sword: bool, equipped: bool) -> void:
	_has_sword = has_sword
	_equipped = equipped
	queue_redraw()


func set_infusions(amount: int) -> void:
	_infusions = amount
	queue_redraw()


func set_progress(level: int, current_xp: int, next_level_xp: int) -> void:
	_progress = "Nível %d  ·  %d / %d XP" % [level, current_xp, next_level_xp]
	queue_redraw()


func set_combat(health: int, stamina: float, fury: float, attack_cost: int, dodge_cost: int, unlocked: bool) -> void:
	var stamina_units := floori(stamina)
	var fury_units := floori(fury)
	var can_attack := stamina >= attack_cost
	var can_dodge := stamina >= dodge_cost
	if _health == health and _stamina == stamina_units and _fury == fury_units \
		and _attack_ready == can_attack and _dodge_ready == can_dodge and _fury_unlocked == unlocked:
		return
	_health = health
	_stamina = stamina_units
	_fury = fury_units
	_attack_ready = can_attack
	_dodge_ready = can_dodge
	_fury_unlocked = unlocked
	queue_redraw()


func set_brasa_command(label: String, enabled: bool) -> void:
	if label == _brasa_command and enabled == _brasa_command_enabled:
		return
	_brasa_command = label
	_brasa_command_enabled = enabled
	queue_redraw()


func show_combat_notice(message: String) -> void:
	if _combat_notice == message:
		return
	_combat_notice = message
	_combat_timer.start()
	queue_redraw()


func _clear_combat_notice() -> void:
	_combat_notice = ""
	queue_redraw()


func show_xp_reward(amount: int) -> void:
	_xp_reward = amount
	_feedback_timer.start()
	queue_redraw()


func set_save_state(pending: bool, notice: String, attempted := false) -> void:
	_save_pending = pending
	_save_notice = notice
	_recent_save = attempted and not pending
	if _recent_save:
		_feedback_timer.start()
	queue_redraw()


func _clear_feedback() -> void:
	_xp_reward = 0
	_recent_save = false
	queue_redraw()


func set_inventory_open(open: bool) -> void:
	inventory_open = open
	_reset_stick()


func abrir_bau(conteudo: Array[Dictionary], mochila: Array[Dictionary], equipada: bool) -> void:
	painel_bau.abrir(conteudo, mochila, equipada, _touch_enabled)
	_reset_stick()


func fechar_bau() -> void:
	painel_bau.hide()
	_reset_stick()


func _update_layout() -> void:
	_safe = Rect2(Vector2.ZERO, size).grow(-20)
	if _mobile:
		_area_segura_fisica = DisplayServer.get_display_safe_area()
		if _area_segura_fisica.has_area():
			var to_canvas := get_viewport().get_screen_transform().affine_inverse()
			var safe_area := _safe.intersection((to_canvas * Rect2(_area_segura_fisica)).grow(-12))
			if safe_area.has_area():
				_safe = safe_area
	painel_bau.ajustar(_safe)
	_reset_stick()


func _input(event: InputEvent) -> void:
	if painel_bau.visible:
		get_viewport().set_input_as_handled()
		painel_bau.processar(event)
		return
	var pressed := false
	if event is InputEventScreenTouch:
		pressed = event.pressed and not event.canceled
	elif event is InputEventMouseButton:
		pressed = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if pressed and _save_pending and _save_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		retry_save_pressed.emit()
		return
	if inventory_open:
		if pressed:
			if _close_button().has_point(event.position):
				get_viewport().set_input_as_handled()
				inventory_pressed.emit()
			elif _has_sword and not _equipped and _equip_button().has_point(event.position):
				get_viewport().set_input_as_handled()
				equip_pressed.emit()
			elif _infusions > 0 and _infusion_button().has_point(event.position):
				get_viewport().set_input_as_handled()
				infusion_pressed.emit()
		return
	if pressed and _brasa_command_enabled and _brasa_button().has_point(event.position):
		get_viewport().set_input_as_handled()
		brasa_pressed.emit()
		return
	if not _touch_enabled:
		return
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		_aim_stick(event.position)
		get_viewport().set_input_as_handled()


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.index == _stick_finger and (not event.pressed or event.canceled):
		_reset_stick()
		get_viewport().set_input_as_handled()
		return
	if not event.pressed or event.canceled:
		return
	var p := event.position
	if _stick_finger == -1 and p.distance_to(_stick_center()) <= STICK_RADIUS + 9:
		_stick_finger = event.index
		_aim_stick(p)
		get_viewport().set_input_as_handled()
	elif p.distance_to(_touch_center(0)) <= BUTTON_RADIUS + 7:
		get_viewport().set_input_as_handled()
		if not _action.is_empty():
			interaction_pressed.emit()
	elif p.distance_to(_touch_center(1)) <= BUTTON_RADIUS + 7:
		get_viewport().set_input_as_handled()
		inventory_pressed.emit()
	elif p.distance_to(_touch_center(2)) <= BUTTON_RADIUS + 7:
		get_viewport().set_input_as_handled()
		if _equipped:
			attack_pressed.emit()
	elif p.distance_to(_touch_center(3)) <= BUTTON_RADIUS + 7:
		get_viewport().set_input_as_handled()
		dodge_pressed.emit()
	elif _fury_unlocked and p.distance_to(_touch_center(4)) <= BUTTON_RADIUS + 7:
		get_viewport().set_input_as_handled()
		fury_pressed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_reset_stick()


func _stick_center() -> Vector2:
	return Vector2(_safe.position.x + 72, _safe.end.y - 68)


func _touch_center(index: int) -> Vector2:
	if index >= 3:
		return _safe.end - Vector2(47 + (index - 3) * 83, 147)
	return _safe.end - Vector2(47 + index * 83, 59)


func _aim_stick(p: Vector2) -> void:
	_stick_offset = (p - _stick_center()).limit_length(STICK_RADIUS * 0.72)
	move_direction = Vector2.ZERO
	if _stick_offset.length_squared() >= 100.0:
		move_direction = Vector2.from_angle(snappedf(_stick_offset.angle(), TAU / 8))
	queue_redraw()


func _reset_stick() -> void:
	_stick_finger = -1
	_stick_offset = Vector2.ZERO
	move_direction = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	if painel_bau.visible:
		return
	if inventory_open:
		_draw_inventory()
		_draw_save_feedback()
		return
	var title := _safe.position
	_panel(Rect2(title, Vector2(280, TITLE_HEIGHT)), INK, Color("#c09b64"))
	draw_line(title + Vector2(14, 17), title + Vector2(14, 102), GOLD, 2)
	_text(title + Vector2(26, 28), "CASTLE OF SCALES", 13, GOLD, true)
	_text(title + Vector2(26, 54), _location, 24, PAPER, true)
	_text(title + Vector2(26, 80), _progress, 16, PAPER, true)
	if _xp_reward > 0:
		_text(title + Vector2(204, 80), "+%d XP" % _xp_reward, 16, GREEN, true)
	_text(title + Vector2(26, 102), _world_clock, 15, PAPER)
	if _raining:
		_text(title + Vector2(202, 102), "Chuva", 15, Color("#bde3e6"), true)
	elif not _time_offset.is_empty():
		_text(title + Vector2(202, 102), _time_offset, 15, MUTED, true)
	_draw_resources()
	_draw_save_feedback()

	var mission := Vector2(_safe.end.x - 318, _safe.position.y)
	var accent := GREEN if _complete else GOLD
	_panel(Rect2(mission, Vector2(318, 126)), INK, BORDER)
	_text(mission + Vector2(17, 24), _mission_title, 13, MUTED, true)
	_text(mission + Vector2(17, 52), _objective, 23, accent, true)
	var baseline := 79.0
	for line in _context.split("\n"):
		_text(mission + Vector2(17, baseline), line, 16, PAPER)
		baseline += 22
	if not _brasa_command.is_empty():
		var botao := _brasa_button()
		var label := _brasa_command
		if _brasa_command_enabled and not _touch_enabled:
			label += " · B"
		_panel(botao, INK, GOLD if _brasa_command_enabled else BORDER)
		_center_text(botao.get_center() + Vector2(0, 5), label, 16, PAPER if _brasa_command_enabled else MUTED, true)

	if _touch_enabled:
		_draw_touch()
	if not _hint.is_empty():
		_draw_hint()
	if not _combat_notice.is_empty():
		var center := Vector2(size.x * 0.5, _safe.end.y - 174)
		_panel(Rect2(center - Vector2(174, 19), Vector2(348, 38)), INK, WARNING)
		_center_text(center + Vector2(0, 5), _combat_notice, 16, PAPER, true)


func _draw_resources() -> void:
	var start := _safe.position + Vector2(0, TITLE_HEIGHT + 6.0)
	_panel(Rect2(start, Vector2(280, 90 if _fury_unlocked else 65)), INK, BORDER)
	_draw_meter(start + Vector2(12, 14), "Vida", _health, Player.MAX_HEALTH, Color("#f18d83"))
	_draw_meter(start + Vector2(12, 39), "Estamina", _stamina, Player.MAX_STAMINA, Color("#aad78c"))
	if _fury_unlocked:
		var label := "Fúria"
		if _fury == Player.MAX_FURY:
			label = "Fúria pronta" if _touch_enabled else "Fúria · G"
		_draw_meter(start + Vector2(12, 64), label, _fury, Player.MAX_FURY, GOLD)


func _brasa_button() -> Rect2:
	return Rect2(_safe.end.x - 280, _safe.position.y + 134, 280, 48)


func _draw_meter(start: Vector2, label: String, value: int, maximum: float, color: Color) -> void:
	_text(start + Vector2(0, 12), label, 14, PAPER)
	_text(start + Vector2(234, 12), str(value), 14, PAPER, true)
	draw_rect(Rect2(start + Vector2(91, 4), Vector2(130, 8)), Color("#34483c"))
	draw_rect(Rect2(start + Vector2(91, 4), Vector2(130 * value / maximum, 8)), color)


func _save_rect() -> Rect2:
	var top := _safe.position.y + (0.0 if inventory_open else TITLE_HEIGHT + (104.0 if _fury_unlocked else 79.0))
	return Rect2(_safe.position.x, top, 280, 44)


func _draw_save_feedback() -> void:
	var rect := _save_rect()
	if _save_pending:
		_panel(rect, INK, WARNING)
		_center_text(rect.get_center() + Vector2(0, -3), "Falha ao salvar", 15, WARNING, true)
		var retry := "Tentar novamente" if _touch_enabled else "T · Tentar novamente"
		_center_text(rect.get_center() + Vector2(0, 15), retry, 14, PAPER, true)
	elif not _save_notice.is_empty():
		_panel(rect, INK, WARNING)
		_center_text(rect.get_center() + Vector2(0, 5), _save_notice, 15, WARNING)
	elif _recent_save:
		_panel(rect, INK, BORDER)
		_center_text(rect.get_center() + Vector2(0, 5), "Progresso salvo", 15, GREEN)


func _draw_hint() -> void:
	var center := Vector2(size.x * 0.5, _safe.end.y - (117 if _touch_enabled else 28))
	var caption := "Arraste o controle para mover" if _touch_enabled and _hint == "Mover" else _hint
	var show_key := not _touch_enabled and not _hint_key.is_empty()
	var key_width := maxf(26, _bold.get_string_size(_hint_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14)
	var width := _font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + (key_width + 42.0 if show_key else 28.0)
	var rect := Rect2(center - Vector2(width * 0.5, 20), Vector2(width, 40))
	_panel(rect, INK, GOLD)
	if not show_key:
		_center_text(center + Vector2(0, 6), caption, 17, PAPER)
	else:
		_panel(Rect2(rect.position + Vector2(8, 7), Vector2(key_width, 26)), GOLD, GOLD)
		_center_text(rect.position + Vector2(8 + key_width * 0.5, 26), _hint_key, 15, Color("#362b22"), true)
		_text(rect.position + Vector2(18 + key_width, 26), caption, 17, PAPER)


func _draw_touch() -> void:
	var stick := _stick_center()
	draw_circle(stick, STICK_RADIUS, Color("#192620b8"), true, -1, true)
	draw_circle(stick, STICK_RADIUS, BORDER, false, 2, true)
	for i in 8:
		var heading := Vector2.from_angle(i * TAU / 8)
		draw_line(stick + heading * 43, stick + heading * 48, MUTED, 2, true)
	draw_circle(stick + _stick_offset, 22, Color("#869782"), true, -1, true)
	draw_circle(stick + _stick_offset, 22, PAPER, false, 2, true)

	var interact := _touch_center(0)
	var interact_color := GOLD if not _action.is_empty() else BORDER
	_touch_button(interact, "Interagir", interact_color)
	draw_arc(interact, 11, PI * 0.25, TAU + PI * 0.25, 5, interact_color, 2, true)

	var bag := _touch_center(1)
	_touch_button(bag, "Inventário", GOLD if _has_sword and not _equipped else PAPER)
	draw_rect(Rect2(bag - Vector2(10, 7), Vector2(20, 17)), PAPER, false, 2)
	draw_arc(bag - Vector2(0, 7), 4, PI, TAU, 8, PAPER, 2, true)

	var attack := _touch_center(2)
	var attack_color := PAPER if _equipped and _attack_ready else BORDER
	_touch_button(attack, "Atacar", attack_color)
	draw_line(attack + Vector2(-10, 10), attack + Vector2(10, -10), attack_color, 3, true)
	draw_line(attack + Vector2(-10, 1), attack + Vector2(-1, 10), attack_color, 2, true)

	var dodge := _touch_center(3)
	var dodge_color := PAPER if _dodge_ready else BORDER
	_touch_button(dodge, "Esquivar", dodge_color)
	draw_line(dodge + Vector2(-8, 8), dodge + Vector2(8, 0), dodge_color, 3, true)
	draw_line(dodge + Vector2(8, 0), dodge + Vector2(-8, -8), dodge_color, 3, true)
	if _fury_unlocked:
		var fury_center := _touch_center(4)
		var fury_color := GOLD if _fury == Player.MAX_FURY else BORDER
		_touch_button(fury_center, "Fúria", fury_color)
		draw_line(fury_center + Vector2(4, -11), fury_center + Vector2(-5, 2), fury_color, 3, true)
		draw_line(fury_center + Vector2(-5, 2), fury_center + Vector2(2, 2), fury_color, 3, true)
		draw_line(fury_center + Vector2(2, 2), fury_center + Vector2(-3, 10), fury_color, 3, true)


func _touch_button(center: Vector2, title: String, accent: Color) -> void:
	draw_circle(center, BUTTON_RADIUS, INK, true, -1, true)
	draw_circle(center, BUTTON_RADIUS, accent, false, 2, true)
	draw_string_outline(_bold, center + Vector2(-39, 51), title, HORIZONTAL_ALIGNMENT_CENTER, 78, 14, 4, Color("#1c2b22"))
	draw_string(_bold, center + Vector2(-39, 51), title, HORIZONTAL_ALIGNMENT_CENTER, 78, 14, PAPER)


func _close_button() -> Rect2:
	return Rect2(size * 0.5 + Vector2(119, -145), Vector2(116, 42))


func _equip_button() -> Rect2:
	return Rect2(size * 0.5 + Vector2(78, -51), Vector2(149, 44))


func _infusion_button() -> Rect2:
	return Rect2(size * 0.5 + Vector2(78, 37), Vector2(149, 44))


func _draw_inventory() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#111b19b8"))
	var center := size * 0.5
	_panel(Rect2(center - Vector2(262, 167), Vector2(524, 334)), INK, Color("#cfaa70"), 12)
	_text(center + Vector2(-229, -108), "Inventário", 30, PAPER, true)
	_panel(_close_button(), Color("#2d3c32"), BORDER)
	_center_text(_close_button().get_center() + Vector2(0, 6), "Fechar", 17, PAPER, true)
	draw_line(center + Vector2(-230, -76), center + Vector2(230, -76), BORDER)
	var recursos: Array[String] = []
	for espaco: Dictionary in Progresso.itens_de_kiro():
		if Inventario.RECURSOS.has(espaco.get("item", "")):
			recursos.append("%s ×%d" % [Inventario.nome(espaco.item), espaco.quantidade])
	if not recursos.is_empty():
		for i in recursos.size():
			_text(center + Vector2(-225 + (i % 2) * 230, 105 + (i / 2) * 15), recursos[i], 13, PAPER)
	if not _has_sword and _infusions == 0 and recursos.is_empty():
		_center_text(center + Vector2(0, 19), "Seu inventário está vazio.", 20, MUTED)
	if _has_sword:
		_draw_inventory_sword(center)
	if _infusions > 0:
		_draw_inventory_infusion(center)
	if not _combat_notice.is_empty() and recursos.is_empty():
		_center_text(center + Vector2(0, 137), _combat_notice, 16, PAPER, true)


func _draw_inventory_sword(center: Vector2) -> void:
	_panel(Rect2(center + Vector2(-227, -61), Vector2(64, 64)), Color("#2d3c32"), GOLD)
	draw_texture_rect_region(SWORD, Rect2(center + Vector2(-221, -55), Vector2(52, 52)), Rect2(34, 36, 58, 58))
	_text(center + Vector2(-149, -35), "Espada de treino", 21, PAPER, true)
	_text(center + Vector2(-149, -11), "Arma", 15, MUTED)
	if _equipped:
		_center_text(_equip_button().get_center() + Vector2(0, 6), "Equipada", 17, GREEN, true)
	else:
		_panel(_equip_button(), GOLD, GOLD)
		var label := "Equipar" if _touch_enabled else "Equipar · Enter"
		_center_text(_equip_button().get_center() + Vector2(0, 6), label, 16, Color("#35291f"), true)


func _draw_inventory_infusion(center: Vector2) -> void:
	var icon := center + Vector2(-195, 58)
	_panel(Rect2(icon - Vector2(32, 32), Vector2(64, 64)), Color("#2d3c32"), BORDER)
	draw_texture_rect(TEXTURA_POCAO, Rect2(icon - Vector2(16, 24), Vector2(32, 48)), false)
	_text(center + Vector2(-149, 53), "%s ×%d" % [Inventario.NOME_POCAO, _infusions], 19, PAPER, true)
	_text(center + Vector2(-149, 76), "+%d de vida por poção" % Progresso.CURA_INFUSAO, 15, MUTED)
	var label := "Usar" if _touch_enabled else "Usar · U"
	_panel(_infusion_button(), Color("#354e36"), GREEN)
	_center_text(_infusion_button().get_center() + Vector2(0, 6), label, 17, PAPER, true)


func _panel(rect: Rect2, fill: Color, border: Color, radius := 6) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	draw_style_box(box, rect)


func _text(p: Vector2, value: String, font_size: int, color: Color, bold := false) -> void:
	draw_string(_bold if bold else _font, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _center_text(p: Vector2, value: String, font_size: int, color: Color, bold := false) -> void:
	var font: Font = _bold if bold else _font
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(p - Vector2(width * 0.5, 0), value, font_size, color, bold)
