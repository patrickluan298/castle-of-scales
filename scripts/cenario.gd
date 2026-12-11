@tool
extends Node2D

const ROOM := Rect2(120, 120, 1120, 655)
const FLOOR := Rect2(140, 234, 1080, 516)
const GROUT := Color("#232d34")
const EDGE := Color("#687070")
const GOLD := Color("#ae8260")

var _amber_halo: GradientTexture2D
var _cold_halo: GradientTexture2D


func _ready() -> void:
	_amber_halo = _make_halo(Color("#df894832"))
	_cold_halo = _make_halo(Color("#6ea6c52f"))
	queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 481
	draw_rect(Rect2(0, 0, 1360, 850), Color("#0c151e"))
	draw_rect(ROOM.grow(12), Color("#101920"))
	draw_rect(ROOM, GROUT)
	_draw_floor(rng)
	_draw_walls(rng)
	_draw_entrance()
	_draw_pipe()
	_draw_lantern(Vector2(246, 220))
	_draw_lantern(Vector2(1138, 219))

	if _amber_halo:
		draw_texture_rect(_amber_halo, Rect2(115, 138, 268, 242), false)
		draw_texture_rect(_amber_halo, Rect2(997, 134, 274, 258), false)
		draw_texture_rect(_cold_halo, Rect2(509, 613, 342, 244), false)
		draw_texture_rect(_amber_halo, Rect2(531, 252, 320, 266), false, Color(1, 1, 1, 0.55))


func _draw_floor(rng: RandomNumberGenerator) -> void:
	draw_rect(FLOOR, Color("#283239"))
	for row in 9:
		for column in 17:
			var stone := Rect2(
				FLOOR.position + Vector2(column * 68 - (row % 2) * 34, row * 58),
				Vector2(65, 55)
			).intersection(FLOOR)
			if not stone.has_area():
				continue
			var tint := Color("#374248").lightened(rng.randf_range(-0.028, 0.025))
			draw_rect(stone, tint)
			draw_line(stone.position, stone.position + Vector2(stone.size.x, 0), tint.lightened(0.055))
			if stone.size.x > 26 and rng.randf() < 0.64:
				var chip := stone.position + Vector2(rng.randf_range(8, stone.size.x - 9), rng.randf_range(7, 37))
				draw_line(chip, chip + Vector2(rng.randf_range(4, 12), 0), Color("#a996711c"))
	draw_rect(Rect2(148, 243, 1064, 498), Color("#63676a"), false, 2.0)
	draw_rect(Rect2(156, 250, 1048, 483), Color("#292f35"), false, 3.0)
	draw_rect(Rect2(157, 252, 1046, 29), Color("#161e2866"))
	for x in [418.0, 1066.0]:
		draw_rect(Rect2(x - 5, 249, 10, 148), Color("#222c33"))
		for y in range(258, 376, 13):
			draw_line(Vector2(x - 3, y), Vector2(x + 3, y), Color("#545053"), 1.0)


func _draw_walls(rng: RandomNumberGenerator) -> void:
	for row in 4:
		for column in 17:
			var stone := Rect2(
				120 + column * 72 - (row % 2) * 36, 120 + row * 29, 70, 27
			).intersection(Rect2(120, 120, 1120, 116))
			if stone.has_area():
				draw_rect(stone, Color("#4b5154").lightened(rng.randf_range(-0.045, 0.04)))
				draw_line(stone.position, stone.position + Vector2(stone.size.x, 0), Color("#abb2ab28"))
	draw_rect(Rect2(120, 119, 1120, 12), Color("#313942"))
	draw_line(Vector2(120, 119), Vector2(1240, 119), EDGE, 2.0)
	draw_rect(Rect2(120, 225, 1120, 13), Color("#626461"))
	draw_rect(Rect2(120, 237, 1120, 7), Color("#1f2931"))

	for x in [120.0, 1218.0]:
		draw_rect(Rect2(x, 124, 22, 635), Color("#363f47"))
		for y in range(246, 748, 33):
			draw_line(Vector2(x, y), Vector2(x + 22, y), GROUT, 2.0)
		draw_line(Vector2(x + 19, 238), Vector2(x + 19, 751), Color("#777570"), 1.0)

	for x in [337.0, 575.0, 1021.0]:
		var arch := Vector2(x, 168)
		draw_circle(arch, 24, Color("#747470"), true, -1.0, true)
		draw_rect(Rect2(x - 24, 168, 48, 41), Color("#747470"))
		draw_circle(arch, 17, Color("#182736"), true, -1.0, true)
		draw_rect(Rect2(x - 17, 168, 34, 33), Color("#182736"))
		draw_line(Vector2(x, 151), Vector2(x, 202), Color("#546873"), 3.0)
		draw_line(Vector2(x - 13, 185), Vector2(x + 13, 185), Color("#546873"), 2.0)
		draw_line(Vector2(x - 11, 162), Vector2(x - 16, 178), Color("#7796a7"), 1.4, true)
		draw_rect(Rect2(x - 25, 204, 50, 5), Color("#927d64"))


func _draw_entrance() -> void:
	draw_rect(Rect2(122, 748, 1116, 26), Color("#222d36"))
	for x in range(124, 1234, 42):
		draw_rect(Rect2(x, 749, 40, 11), Color("#545d60"))
	draw_rect(Rect2(610, 735, 140, 53), Color("#232a35"))
	draw_rect(Rect2(624, 731, 112, 73), Color("#414650"))
	for y in range(736, 803, 13):
		draw_rect(Rect2(628, y, 104, 2), Color("#839292"))
	draw_rect(Rect2(611, 718, 13, 62), Color("#786b5e"))
	draw_rect(Rect2(736, 718, 13, 62), Color("#786b5e"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(638, 738), Vector2(722, 738), Vector2(754, 608), Vector2(604, 608),
	]), Color("#7192b022"))
	for i in 11:
		var start := Vector2(603 + (i * 17) % 151, 777 + (i * 11) % 48)
		draw_line(start, start + Vector2(-3, 11), Color("#819fb070"), 1.0, true)


func _draw_pipe() -> void:
	var pipe := PackedVector2Array([
		Vector2(444, 371), Vector2(444, 198), Vector2(475, 171), Vector2(1045, 171),
		Vector2(1066, 191), Vector2(1066, 327),
	])
	draw_polyline(pipe, Color("#242a2f"), 17.0, true)
	draw_polyline(pipe, Color("#855c48"), 10.0, true)
	draw_polyline(pipe, Color("#b07856"), 2.0, true)
	for x in [518.0, 645.0, 761.0, 953.0, 1012.0]:
		draw_rect(Rect2(x - 4, 162, 8, 18), Color("#493f3d"))
		draw_line(Vector2(x - 4, 163), Vector2(x - 4, 177), GOLD, 1.0)


func _draw_lantern(p: Vector2) -> void:
	draw_rect(Rect2(p - Vector2(11, 16), Vector2(22, 28)), Color("#221e24"))
	draw_rect(Rect2(p - Vector2(7, 10), Vector2(14, 18)), Color("#e3a064"))
	draw_line(p + Vector2(-3, -6), p + Vector2(-3, 5), Color("#fff0a7"), 3.0, true)
	draw_line(p + Vector2(-9, 0), p + Vector2(9, 0), Color("#5f4238"), 2.0)


func _make_halo(color: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([color, Color(color, 0.0)])
	var texture := GradientTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = gradient
	return texture
