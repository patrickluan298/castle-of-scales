@tool
extends Node2D

const BLUE := Color("#78dfff")
const WHITE_BLUE := Color("#d9fbff")
const BREATH_ORIGIN := Vector2(-114, 134)
const IMPACT := Vector2(-6, -5)

var hatch_time := 0.0:
	set(value):
		hatch_time = value
		queue_redraw()


func _draw() -> void:
	var reveal := smoothstep(1.95, 2.62, hatch_time)
	_draw_bell()
	_draw_wall(reveal)
	if hatch_time >= 1.72 and hatch_time < 2.68:
		_draw_flame(hatch_time - 1.72)


func _draw_wall(reveal: float) -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(-55, 10), Vector2(-48, -14), Vector2(-35, -27), Vector2(13, -32),
		Vector2(46, -24), Vector2(61, -9), Vector2(54, 19), Vector2(-17, 22),
	]), Color(0.09, 0.12, 0.15, lerpf(0.76, 0.23, reveal)))
	if reveal <= 0.0:
		return

	draw_set_transform(Vector2(0, -3), 0, Vector2(1.0, 0.50))
	for radius in [81.0, 65.0, 53.0]:
		draw_circle(Vector2.ZERO, radius, Color(BLUE, reveal * 0.072), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	for row in 3:
		var ink := Vector2(-36 + row * 3, -14 + row * 11)
		var letters := 9 if row < 2 else 6
		for i in letters:
			var down := float((i * 3 + row * 5) % 6 + 2)
			var mark := ink + Vector2(i * 8, 0)
			draw_polyline(PackedVector2Array([
				mark, mark + Vector2(0, down), mark + Vector2(4, down - 2), mark + Vector2(5, 0),
			]), Color(BLUE.lerp(WHITE_BLUE, 0.35), reveal), 1.8, true)
	draw_arc(Vector2(0, -45), 6.0, 0, TAU, 4, Color(WHITE_BLUE, reveal), 1.7, true)


func _draw_bell() -> void:
	var ringing := maxf(0.0, hatch_time - 1.15)
	var swing := sin(ringing * 29.0) * exp(-ringing * 5.0) * 0.52
	var hook := Vector2(-114, -25)
	draw_rect(Rect2(hook - Vector2(3, 4), Vector2(7, 5)), Color("#2b292e"))
	draw_set_transform(hook, swing)
	draw_line(Vector2.ZERO, Vector2(0, 10), Color("#b49a74"), 2, true)
	draw_circle(Vector2(0, 15), 7, Color("#b48457"), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-6, 14), Vector2(6, 14), Vector2(10, 23), Vector2(-10, 23),
	]), Color("#b48457"))
	draw_line(Vector2(-10, 23), Vector2(10, 23), Color("#e1b985"), 2.0, true)
	draw_circle(Vector2(0, 25), 2.8, Color("#796357"), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	if ringing > 0 and ringing < 0.48:
		var tint := Color(Color("#ffdda0"), 1.0 - ringing / 0.48)
		var center := hook + Vector2(0, 19)
		draw_arc(center, 19 + ringing * 31, -0.57, 0.57, 12, tint, 2.2, true)
		draw_arc(center, 19 + ringing * 31, PI - 0.57, PI + 0.57, 12, tint, 2.2, true)


func _draw_flame(time: float) -> void:
	var front := clampf(time / 0.29, 0.0, 1.0)
	var tail := clampf((time - 0.43) / 0.35, 0.0, 1.0)
	var fade := 1.0 - smoothstep(0.60, 0.96, time)
	var spine := PackedVector2Array()
	for i in 13:
		var t := lerpf(tail, front, i / 12.0)
		spine.append(_flame_point(t))
	draw_polyline(spine, Color(BLUE, fade * 0.20), 34.0, true)
	draw_polyline(spine, Color(Color("#379be9"), fade * 0.75), 19.0, true)
	draw_polyline(spine, Color(BLUE, fade), 9.0, true)
	draw_polyline(spine, Color(WHITE_BLUE, fade), 3.3, true)
	for i in 21:
		var t := time * 1.8 + i * 0.091
		var progress := fposmod(t, 1.0)
		if progress >= tail and progress <= front:
			var spark := _flame_point(progress)
			spark.x += sin(i * 7.5 + t * 5.0) * 25.0 * progress
			spark.y += cos(i * 6.1 + t * 6.0) * 19.0 * progress
			draw_circle(spark, 1.4 + float(i % 4) * 0.7, Color(BLUE, fade), true, -1.0, true)
	if time >= 0.24:
		var flash := sin(clampf((time - 0.24) / 0.68, 0.0, 1.0) * PI)
		draw_circle(IMPACT, 42.0 * flash, Color(BLUE, flash * 0.42), true, -1.0, true)
		draw_circle(IMPACT, 18.0 * flash, Color(WHITE_BLUE, flash * 0.83), true, -1.0, true)


func _flame_point(t: float) -> Vector2:
	return BREATH_ORIGIN.lerp(IMPACT, t) + Vector2(sin(t * PI) * 29.0, sin(t * PI) * 10.0)
