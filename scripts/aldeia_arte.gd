@tool
extends Node2D

const STONE_SHADOW := Color("#534f4a")
const STONE := Color("#aa9c80")
const STONE_LIGHT := Color("#d4c4a0")
const GRASS := Color("#526a48")


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 547
	draw_rect(Rect2(0, 0, 1400, 1000), GRASS)
	for i in 1750:
		var point := Vector2(rng.randf_range(0, 1400), rng.randf_range(0, 1000))
		var tint := GRASS.lightened(rng.randf_range(-0.15, 0.15))
		draw_line(point, point + Vector2(rng.randi_range(2, 8), -3), tint, 2)
	var roads := Rect2(148, 358, 1104, 568)
	var lane := Rect2(606, 115, 188, 340)
	var plaza := Rect2(357, 390, 686, 370)
	draw_rect(roads.grow(9), Color("#796e54"))
	draw_rect(roads, Color("#9a8b68"))
	draw_rect(lane, Color("#847961"))
	draw_rect(plaza, Color("#b1a07b"))
	for y in range(115, 925, 17):
		for column in 70:
			var x := 109 + column * 18 + (floori(y / 17.0) % 2) * 9
			var point := Vector2(x + rng.randi_range(-2, 2), y + rng.randi_range(-2, 2))
			if not (roads.has_point(point) or lane.has_point(point)):
				continue
			var color := Color("#c2b38a") if plaza.has_point(point) else Color("#b2a283")
			color = color.lightened(rng.randf_range(-0.10, 0.07))
			draw_rect(Rect2(point, Vector2(rng.randi_range(13, 17), rng.randi_range(10, 15))), color)
			if rng.randf() < 0.4:
				draw_line(point + Vector2(1, 0), point + Vector2(10, 0), Color("#e6d5ae65"))
	draw_rect(plaza.grow(5), Color("#77674f"), false, 4)
	draw_rect(plaza, Color("#ddcaa2"), false, 2)
	_draw_keep(rng)
	_wall(Rect2(198, 208, 407, 142), rng)
	_wall(Rect2(795, 208, 407, 142), rng)
	_wall(Rect2(132, 168, 138, 199), rng)
	_wall(Rect2(1130, 168, 138, 199), rng)
	_gate(rng)
	_banner(Vector2(408, 248), Color("#984e46"))
	_banner(Vector2(992, 248), Color("#56738a"))


func _draw_keep(rng: RandomNumberGenerator) -> void:
	_wall(Rect2(296, 142, 188, 96), rng)
	_wall(Rect2(393, 94, 134, 148), rng)
	draw_rect(Rect2(425, 110, 12, 37), STONE_SHADOW)
	draw_rect(Rect2(484, 106, 12, 35), STONE_SHADOW)
	_banner(Vector2(461, 135), Color("#9b5741"))
	draw_line(Vector2(412, 74), Vector2(412, 25), STONE_SHADOW, 3)
	draw_colored_polygon(PackedVector2Array([
		Vector2(414, 27), Vector2(434, 29), Vector2(451, 24),
		Vector2(445, 37), Vector2(453, 44), Vector2(434, 43), Vector2(414, 46),
	]), Color("#ad5f46"))
	draw_circle(Vector2(425, 36), 3, Color("#e0bd77"))


func _wall(rect: Rect2, rng: RandomNumberGenerator) -> void:
	draw_rect(rect.grow(3), STONE_SHADOW)
	draw_rect(rect, STONE_SHADOW)
	for row in ceili(rect.size.y / 14.0):
		for col in (ceili(rect.size.x / 31.0) + 1):
			var stone := Rect2(rect.position + Vector2(col * 31 - (row % 2) * 15, row * 14), Vector2(29, 12)).intersection(rect)
			if stone.has_area():
				draw_rect(stone, STONE.lightened(rng.randf_range(-0.14, 0.13)))
				draw_line(stone.position, stone.position + Vector2(stone.size.x, 0), Color("#ecdbb173"))
	draw_rect(Rect2(rect.position - Vector2(0, 5), Vector2(rect.size.x, 13)), STONE_LIGHT)
	draw_line(Vector2(rect.position.x, rect.position.y + 8), Vector2(rect.end.x, rect.position.y + 8), STONE_SHADOW, 3)
	for x in range(int(rect.position.x), int(rect.end.x) - 19, 31):
		draw_rect(Rect2(x, rect.position.y - 25, 20, 23), STONE_SHADOW)
		draw_rect(Rect2(x + 2, rect.position.y - 24, 16, 17), STONE_LIGHT)
		draw_line(Vector2(x + 3, rect.position.y - 23), Vector2(x + 17, rect.position.y - 23), Color("#eee0b9"))
	draw_rect(Rect2(rect.position.x, rect.end.y - 12, rect.size.x, 12), Color("#3b362f55"))


func _gate(rng: RandomNumberGenerator) -> void:
	_wall(Rect2(565, 171, 73, 201), rng)
	_wall(Rect2(762, 171, 73, 201), rng)
	_wall(Rect2(624, 188, 152, 91), rng)
	var opening := PackedVector2Array([Vector2(632, 346), Vector2(632, 295), Vector2(643, 265), Vector2(669, 243), Vector2(731, 243), Vector2(757, 265), Vector2(768, 295), Vector2(768, 346)])
	draw_colored_polygon(opening, Color("#594c43"))
	draw_polyline(opening, STONE_SHADOW, 21)
	draw_polyline(opening, STONE_LIGHT, 14)
	draw_colored_polygon(PackedVector2Array([Vector2(647, 347), Vector2(647, 303), Vector2(661, 280), Vector2(739, 280), Vector2(753, 303), Vector2(753, 347)]), Color("#87745b"))
	for x in range(653, 751, 13):
		draw_rect(Rect2(x, 273, 4, 26), Color("#403733"))
		draw_colored_polygon(PackedVector2Array([Vector2(x, 299), Vector2(x + 4, 299), Vector2(x + 2, 304)]), Color("#403733"))
	for y in range(316, 351, 12):
		draw_line(Vector2(645, y), Vector2(755, y), Color("#a38e70"), 2)
	_banner(Vector2(599, 234), Color("#924538"))
	_banner(Vector2(801, 234), Color("#924538"))
	draw_rect(Rect2(682, 207, 36, 15), STONE_SHADOW)


func _banner(p: Vector2, tint: Color) -> void:
	draw_line(p - Vector2(18, 0), p + Vector2(18, 0), STONE_SHADOW, 5)
	draw_colored_polygon(PackedVector2Array([p - Vector2(15, 0), p + Vector2(15, 0), p + Vector2(15, 60), p + Vector2(0, 53), p + Vector2(-15, 60)]), Color("#bd9864"))
	draw_colored_polygon(PackedVector2Array([p - Vector2(12, -3), p + Vector2(12, 3), p + Vector2(12, 54), p + Vector2(0, 48), p + Vector2(-12, 54)]), tint)
	draw_circle(p + Vector2(0, 24), 6, Color("#e0bd77"))
	draw_line(p + Vector2(-8, 32), p + Vector2(8, 32), Color("#e0bd77"), 2)
