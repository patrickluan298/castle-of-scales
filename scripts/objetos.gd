@tool
extends StaticBody2D

enum Kind { WINCH, BOILER, EGG, CRATES }

const DARK := Color("#1b232b")
const IRON := Color("#52585d")
const COPPER := Color("#ab754d")
const BRASS := Color("#d3ac79")
const CLOTH := Color("#734451")

@export var kind := Kind.WINCH:
	set(value):
		kind = value
		queue_redraw()

func _draw() -> void:
	match kind:
		Kind.WINCH:
			_draw_winch()
		Kind.BOILER:
			_draw_boiler()
		Kind.EGG:
			_draw_egg_table()
		Kind.CRATES:
			_draw_crates()


func _draw_winch() -> void:
	draw_rect(Rect2(-112, -34, 224, 44), Color("#1d242bd9"))
	draw_rect(Rect2(-105, -64, 210, 69), DARK)
	draw_rect(Rect2(-101, -53, 202, 53), IRON)
	draw_rect(Rect2(-99, -53, 198, 6), Color("#86817a"))
	for x in [-89.0, 90.0]:
		draw_circle(Vector2(x, -5), 4.0, BRASS, true, -1.0, true)
	var drum := Vector2(-12, -59)
	draw_rect(Rect2(-68, -106, 117, 78), Color("#705345"))
	for x in range(-62, 50, 9):
		draw_line(Vector2(x, -103), Vector2(x, -32), Color("#352f32"), 3.0)
		draw_line(Vector2(x + 2, -103), Vector2(x + 2, -36), COPPER, 1.4)
	draw_circle(Vector2(drum.x - 60, drum.y - 10), 45.0, DARK, true, -1.0, true)
	draw_circle(Vector2(drum.x - 60, drum.y - 10), 39.0, COPPER, true, -1.0, true)
	var wheel := Vector2(52, -71)
	draw_circle(wheel, 51.0, DARK, true, -1.0, true)
	draw_circle(wheel, 44.0, IRON, true, -1.0, true)
	draw_arc(wheel, 42.0, 3.4, 5.8, 22, BRASS, 3.0, true)
	for i in 12:
		var tooth := Vector2.from_angle(TAU * i / 12.0)
		draw_line(wheel + tooth * 28, wheel + tooth * 39, DARK, 6.0, true)
	draw_circle(wheel, 15.0, DARK, true, -1.0, true)
	draw_circle(wheel, 10.0, COPPER, true, -1.0, true)
	draw_line(wheel, wheel + Vector2(33, 21), BRASS, 6.0, true)
	draw_circle(wheel + Vector2(33, 21), 7.0, Color("#724b3f"), true, -1.0, true)
	for i in 11:
		var link := Vector2(-54 - i * 3, -94 - i * 7)
		draw_circle(link, 4.4, Color("#828382"), false, 1.7, true)


func _draw_boiler() -> void:
	draw_rect(Rect2(-71, -31, 142, 40), Color("#1d242bd9"))
	draw_rect(Rect2(-63, -54, 126, 56), DARK)
	draw_rect(Rect2(-55, -110, 110, 98), Color("#664a40"))
	draw_circle(Vector2(0, -108), 55.0, Color("#664a40"), true, -1.0, true)
	draw_circle(Vector2(0, -108), 49.0, Color("#805743"), true, -1.0, true)
	draw_arc(Vector2(0, -108), 46.0, 3.4, 5.35, 22, COPPER, 3.0, true)
	for y in [-92.0, -51.0]:
		draw_rect(Rect2(-59, y, 118, 8), IRON)
		draw_line(Vector2(-57, y), Vector2(56, y), Color("#92908a"), 1.0)
	draw_rect(Rect2(-31, -32, 62, 25), DARK)
	draw_line(Vector2(-23, -24), Vector2(23, -24), Color("#aa693d"), 2.0)
	for x in range(-24, 25, 12):
		draw_line(Vector2(x, -29), Vector2(x, -12), IRON, 3.0)
	var valve := Vector2(32, -72)
	draw_circle(valve, 18, Color("#352931"), true, -1.0, true)
	draw_circle(valve, 14, Color("#cc7558"), false, 4.0, true)
	draw_line(valve - Vector2(14, 0), valve + Vector2(14, 0), Color("#cc7558"), 3.0, true)
	var gauge := Vector2(-24, -103)
	draw_circle(gauge, 14.0, DARK, true, -1.0, true)
	draw_circle(gauge, 10.0, Color("#dac09e"), true, -1.0, true)
	draw_line(gauge, gauge + Vector2(-6, 3), Color("#735a56"), 1.5, true)


func _draw_egg_table() -> void:
	draw_rect(Rect2(-58, -26, 116, 33), Color("#171f29bc"))
	draw_rect(Rect2(-48, -40, 96, 43), DARK)
	draw_rect(Rect2(-45, -31, 90, 29), Color("#66483d"))
	draw_rect(Rect2(-56, -69, 112, 42), Color("#322a2b"))
	draw_rect(Rect2(-53, -66, 106, 30), Color("#896b50"))
	draw_line(Vector2(-51, -65), Vector2(51, -65), BRASS, 2.0)
	draw_line(Vector2(-50, -47), Vector2(50, -47), Color("#574841"), 2.0)
	draw_line(Vector2(-18, -50), Vector2(37, -86), Color("#2b2c31"), 8.0, true)
	draw_circle(Vector2(37, -86), 7.0, COPPER, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-29, -64), Vector2(3, -76), Vector2(28, -65), Vector2(40, -47),
		Vector2(26, -38), Vector2(23, -20), Vector2(-10, -27), Vector2(-34, -51),
	]), CLOTH)
	draw_polyline(PackedVector2Array([
		Vector2(-27, -62), Vector2(5, -71), Vector2(22, -62), Vector2(28, -46),
	]), Color("#ad6b70"), 2.0, true)
	draw_circle(Vector2(25, -34), 2.5, BRASS, true, -1.0, true)


func _draw_crates() -> void:
	for box in [Rect2(-50, -66, 46, 52), Rect2(-8, -60, 57, 61)]:
		draw_rect(box.grow(3.0), DARK)
		draw_rect(box, Color("#66584e"))
		for y in range(int(box.position.y), int(box.end.y), 12):
			draw_line(Vector2(box.position.x, y), Vector2(box.end.x, y), Color("#403a39"), 2.0)
		draw_line(box.position + Vector2(4, 6), box.end - Vector2(5, 5), Color("#9b7957"), 5.0)
		draw_rect(box, Color("#9b7957"), false, 2.0)
