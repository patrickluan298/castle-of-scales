extends Control

signal interaction_pressed
signal attack_pressed

const NOTE := "Se eu não voltar, deixe a válvula fechada. Leve o pequeno até onde o castelo respira."
const PAPER := Color("#ead9bb")
const MUTED := Color("#c2c5c3")
const GOLD := Color("#e6bb82")
const BLUE := Color("#a5e6f7")
const STICK_RADIUS := 58.0
const BUTTON_RADIUS := 39.0

var move_direction := Vector2.ZERO

var _mobile := OS.has_feature("mobile")
var _touch_enabled := _mobile or "--touch" in OS.get_cmdline_user_args()
var _stick_finger := -1
var _stick_offset := Vector2.ZERO
var _objective := ""
var _context := ""
var _action := ""
var _can_interact := false
var _can_attack := true
var _finished := false
var _safe := Rect2()
var _note_text: Label
var _font := ThemeDB.fallback_font
var _bold := FontVariation.new()


func _ready() -> void:
	_bold.base_font = _font
	_bold.variation_embolden = 0.45
	_note_text = Label.new()
	_note_text.text = NOTE
	_note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_text.add_theme_color_override("font_color", Color("#2b292b"))
	_note_text.add_theme_font_size_override("font_size", 27)
	_note_text.add_theme_constant_override("line_spacing", 8)
	_note_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_text.hide()
	add_child(_note_text)
	resized.connect(_update_layout)
	_update_layout()


func set_objective(objective: String, context: String) -> void:
	_objective = objective
	_context = context
	queue_redraw()


func set_action(action: String, available: bool) -> void:
	if _action == action and _can_interact == available:
		return
	_action = action
	_can_interact = available
	queue_redraw()


func set_attack_enabled(available: bool) -> void:
	_can_attack = available
	queue_redraw()


func show_note() -> void:
	_finished = true
	_reset_stick()
	_note_text.show()
	queue_redraw()


func _update_layout() -> void:
	var bounds := Rect2(Vector2.ZERO, size).grow(-20.0)
	_safe = bounds
	if _mobile:
		var physical_area := DisplayServer.get_display_safe_area()
		if physical_area.has_area():
			var viewport_area := get_viewport().get_screen_transform().affine_inverse() * Rect2(physical_area)
			var inset_bounds := bounds.intersection(viewport_area.grow(-12.0))
			if inset_bounds.has_area():
				_safe = inset_bounds
	_note_text.position = size * 0.5 + Vector2(-230, -41)
	_note_text.size = Vector2(460, 0)
	_reset_stick()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not _touch_enabled or _finished:
		return

	if event is InputEventScreenTouch:
		if event.index == _stick_finger and (not event.pressed or event.canceled):
			_reset_stick()
			get_viewport().set_input_as_handled()
		elif event.pressed and not event.canceled:
			if _stick_finger == -1 and event.position.distance_to(_stick_center()) <= STICK_RADIUS + 10.0:
				_stick_finger = event.index
				_aim_stick(event.position)
				get_viewport().set_input_as_handled()
			elif event.position.distance_to(_button_center()) <= BUTTON_RADIUS + 8.0:
				if _can_interact:
					interaction_pressed.emit()
				get_viewport().set_input_as_handled()
			elif event.position.distance_to(_attack_center()) <= BUTTON_RADIUS + 8.0:
				if _can_attack:
					attack_pressed.emit()
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		_aim_stick(event.position)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_reset_stick()


func _aim_stick(point: Vector2) -> void:
	_stick_offset = (point - _stick_center()).limit_length(STICK_RADIUS * 0.69)
	if _stick_offset.length_squared() >= 100.0:
		var sector := TAU / 8.0
		move_direction = Vector2.from_angle(snappedf(_stick_offset.angle(), sector))
	else:
		move_direction = Vector2.ZERO
	queue_redraw()


func _reset_stick() -> void:
	_stick_finger = -1
	_stick_offset = Vector2.ZERO
	move_direction = Vector2.ZERO
	queue_redraw()


func _stick_center() -> Vector2:
	return Vector2(_safe.position.x + 73, _safe.end.y - 70)


func _button_center() -> Vector2:
	return _safe.end - Vector2(58, 67)


func _attack_center() -> Vector2:
	return _button_center() - Vector2(102, 0)


func _draw() -> void:
	if _finished:
		_draw_note()
		return

	var title := _safe.position
	_panel(Rect2(title, Vector2(250, 81)), Color("#151f2aee"), Color("#8e7458"))
	draw_line(title + Vector2(13, 15), title + Vector2(13, 66), GOLD, 2.0)
	_text(title + Vector2(26, 30), "CASTLE OF SCALES", 13, GOLD, true)
	_text(title + Vector2(26, 60), "Casa do guincho", 25, PAPER, true)

	var mission := Vector2(_safe.end.x - 302.0, title.y)
	var accent := BLUE if _objective == "Leia o bilhete de Mara" else GOLD
	_panel(Rect2(mission, Vector2(302, 96)), Color("#151f2aee"), Color("#60717b"))
	draw_arc(mission + Vector2(17, 23), 5, 0, TAU, 4, accent, 1.5, true)
	_text(mission + Vector2(30, 31), _objective, 20, accent, true)
	var baseline := 56.0
	for line in _context.split("\n"):
		_text(mission + Vector2(16, baseline), line, 15, MUTED)
		baseline += 21.0

	if _touch_enabled:
		_draw_touch()
	else:
		_draw_keyboard()


func _draw_keyboard() -> void:
	var origin := Vector2(_safe.position.x, _safe.end.y - 38)
	_panel(Rect2(origin, Vector2(376, 38)), Color("#151f2ae8"), Color("#60717b"))
	_text(origin + Vector2(13, 25), "WASD / setas", 14, PAPER, true)
	_text(origin + Vector2(111, 25), "Mover", 14, MUTED)
	draw_line(origin + Vector2(160, 9), origin + Vector2(160, 29), Color("#60717b"))
	_text(origin + Vector2(172, 25), "E / Espaço", 14, PAPER, true)
	_text(origin + Vector2(251, 25), "Usar", 14, MUTED)
	draw_line(origin + Vector2(289, 9), origin + Vector2(289, 29), Color("#60717b"))
	_text(origin + Vector2(301, 25), "F", 14, PAPER if _can_attack else MUTED, true)
	_text(origin + Vector2(319, 25), "Atacar", 14, MUTED)
	if _can_interact:
		var action_pos := Vector2(size.x * 0.5 - 77, _safe.end.y - 66)
		_panel(Rect2(action_pos, Vector2(154, 45)), Color("#1e2a35"), GOLD)
		_panel(Rect2(action_pos + Vector2(10, 9), Vector2(26, 26)), GOLD, GOLD)
		_center_text(action_pos + Vector2(23, 28), "E", 15, Color("#20252c"), true)
		_text(action_pos + Vector2(48, 29), _action, 18, PAPER, true)


func _draw_touch() -> void:
	var stick := _stick_center()
	draw_circle(stick, STICK_RADIUS, Color("#16222dbb"), true, -1.0, true)
	draw_circle(stick, STICK_RADIUS, Color("#a5b2b9a0"), false, 2.0, true)
	for i in 8:
		var direction := Vector2.from_angle(i * TAU / 8.0)
		draw_line(stick + direction * 45.0, stick + direction * 50.0, MUTED, 2.0, true)
	draw_circle(stick + _stick_offset, 23.0, Color("#778e90"), true, -1.0, true)
	draw_circle(stick + _stick_offset, 23.0, PAPER, false, 2.0, true)

	var button := _button_center()
	var accent := GOLD if _can_interact else MUTED
	draw_circle(button, BUTTON_RADIUS, Color("#182430ec"), true, -1.0, true)
	draw_circle(button, BUTTON_RADIUS, accent, false, 2.0, true)
	draw_arc(button, 14.0, 0.0, TAU, 4, accent, 2.0, true)
	draw_circle(button, 4.0, accent, true, -1.0, true)
	var label := _action if _can_interact else "Interagir"
	_center_text(button + Vector2(0, 58), label, 17, accent, true)

	var attack := _attack_center()
	var attack_accent := PAPER if _can_attack else MUTED
	draw_circle(attack, BUTTON_RADIUS, Color("#182430ec"), true, -1.0, true)
	draw_circle(attack, BUTTON_RADIUS, attack_accent, false, 2.0, true)
	draw_line(attack + Vector2(-12, 12), attack + Vector2(12, -12), attack_accent, 3.0, true)
	draw_line(attack + Vector2(-13, 2), attack + Vector2(-2, 13), attack_accent, 2.0, true)
	_center_text(attack + Vector2(0, 58), "Atacar", 17, attack_accent, true)


func _draw_note() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0a131dd6"))
	var middle := size * 0.5
	var card := Rect2(middle - Vector2(274, 173), Vector2(548, 346))
	_panel(card, Color("#dfc8a3"), Color("#917859"), 12)
	_panel(card.grow(-10.0), Color("#ead9bb"), Color("#bca580"), 7)
	var ink := Color("#615040")
	draw_arc(middle - Vector2(0, 124), 9, 0, TAU, 4, ink, 2.0, true)
	_center_text(middle - Vector2(0, 64), "Bilhete de Mara", 35, Color("#332b30"), true)
	draw_line(middle + Vector2(-229, 90), middle + Vector2(229, 90), Color("#b79e7c"))
	_center_text(middle + Vector2(0, 128), "Fim do protótipo", 19, ink, true)


func _panel(rect: Rect2, fill: Color, border: Color, radius: int = 5) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)


func _text(point: Vector2, value: String, font_size: int, color: Color, bold := false) -> void:
	draw_string(_bold if bold else _font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _center_text(point: Vector2, value: String, font_size: int, color: Color, bold := false) -> void:
	var font: Font = _bold if bold else _font
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(point - Vector2(width * 0.5, 0), value, font_size, color, bold)
