@tool
extends StaticBody2D

const SPRITE := preload("res://assets/sprites/environments/boneco-de-treino.png")
const SPRITE_SCALE := 0.085
const SPRITE_ANCHOR := Vector2(658, 1020)

var _hit_time := 0.0
var _hit_direction := Vector2.ZERO


func react_to_hit(direction: Vector2) -> void:
	_hit_time = 0.58
	_hit_direction = direction
	queue_redraw()


func _process(delta: float) -> void:
	if _hit_time > 0:
		_hit_time = maxf(_hit_time - delta, 0)
		queue_redraw()


func _draw() -> void:
	var t := _hit_time / 0.58
	var wobble := _hit_direction * t * sin(_hit_time * 22) * 4.0
	var sprite_rect := Rect2(-SPRITE_ANCHOR * SPRITE_SCALE, SPRITE.get_size() * SPRITE_SCALE)
	var tint := Color.WHITE.lerp(Color(1.28, 1.21, 1.04), t)
	draw_set_transform(wobble)
	draw_texture_rect(SPRITE, sprite_rect, false, tint)
	draw_set_transform(Vector2.ZERO)
	if t <= 0:
		return
	var burst := Vector2(0, -49) + _hit_direction * 11
	for i in 7:
		var ray := Vector2.from_angle(i * TAU / 7.0 + 0.2)
		var p := burst + ray * lerpf(43, 8, t)
		draw_line(p, p + ray * (4 + t * 10), Color(1.0, 0.86, 0.39, t), 3.0, true)
	var label := Vector2(-32, -95 - (1 - t) * 27)
	draw_string_outline(ThemeDB.fallback_font, label, "ACERTO!", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(0.14, 0.15, 0.11, t))
	draw_string(ThemeDB.fallback_font, label, "ACERTO!", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.94, 0.66, minf(t * 2.0, 1.0)))
