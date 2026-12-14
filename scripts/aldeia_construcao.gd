@tool
extends Node2D

enum Kind { HOUSE, STALL, WELL, TREE, LANTERN, VILLAGER }
const INK := Color("#3b3430")
const OAK := Color("#73523e")
const SAND := Color("#cbba8e")
const BRASS := Color("#edbd72")
const LEAF := Color("#57764b")

@export var kind := Kind.HOUSE
@export var color := Color("#9a593d")
@export var sign_text := ""


func _draw() -> void:
	match kind:
		Kind.HOUSE:
			_house()
		Kind.STALL:
			_stall()
		Kind.WELL:
			_well()
		Kind.TREE:
			_tree()
		Kind.LANTERN:
			_lantern()
		Kind.VILLAGER:
			_villager()


func _house() -> void:
	draw_rect(Rect2(-104, -109, 225, 122), Color("#30342944"))
	draw_rect(Rect2(-99, -104, 198, 108), INK)
	draw_rect(Rect2(-94, -100, 188, 100), SAND)
	draw_rect(Rect2(-94, -24, 188, 24), Color("#a09475"))
	for x in [-90, -32, 28, 87]:
		draw_rect(Rect2(x, -95, 7, 73), OAK)
	draw_line(Vector2(-87, -30), Vector2(-32, -81), OAK, 5)
	draw_line(Vector2(31, -81), Vector2(89, -30), OAK, 5)
	draw_rect(Rect2(-95, -81, 190, 7), OAK)
	draw_rect(Rect2(-95, -28, 190, 6), OAK)
	draw_rect(Rect2(-24, -59, 48, 68), INK)
	draw_rect(Rect2(-20, -55, 40, 59), Color("#835d3c"))
	for x in [-12, -4, 4, 12]:
		draw_rect(Rect2(x, -55, 1, 57), Color("#584034"))
	draw_rect(Rect2(-24, 0, 48, 6), Color("#a69573"))
	draw_circle(Vector2(11, -25), 3, BRASS)
	for x in [-64, 63]:
		draw_rect(Rect2(x - 14, -65, 28, 28), OAK)
		draw_rect(Rect2(x - 11, -62, 22, 20), Color("#405756"))
		draw_line(Vector2(x, -62), Vector2(x, -43), Color("#8e9d83"), 2)
		draw_line(Vector2(x - 10, -53), Vector2(x + 10, -53), Color("#8e9d83"), 2)
		draw_rect(Rect2(x - 15, -42, 30, 7), OAK)
		for i in 5:
			draw_circle(Vector2(x - 11 + i * 5, -42 - (i % 2) * 3), 3, Color("#708251"))
	draw_colored_polygon(PackedVector2Array([Vector2(-117, -92), Vector2(-76, -164), Vector2(68, -164), Vector2(116, -92)]), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-112, -96), Vector2(-74, -161), Vector2(66, -161), Vector2(110, -96)]), color)
	for row in 6:
		var y := -155 + row * 10
		var x := -76 - row * 5
		draw_line(Vector2(x, y), Vector2(-x, y), color.darkened(0.27), 2)
		for col in range(x + 10 + (row % 2) * 6, -x - 3, 14):
			draw_line(Vector2(col, y - 6), Vector2(col - 2, y - 1), color.lightened(0.20), 2)
	draw_line(Vector2(-112, -94), Vector2(110, -94), OAK, 5)
	draw_rect(Rect2(61, -177, 25, 34), Color("#a79e89"))
	draw_rect(Rect2(57, -181, 33, 8), Color("#d2c1a1"))
	if not sign_text.is_empty():
		var font := ThemeDB.fallback_font
		var width := font.get_string_size(sign_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_rect(Rect2(-width * 0.5 - 10, -86, width + 20, 21), INK)
		draw_string(font, Vector2(-width * 0.5, -70), sign_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f1d8a3"))


func _stall() -> void:
	draw_rect(Rect2(-65, -38, 138, 48), Color("#30342944"))
	draw_rect(Rect2(-60, -47, 120, 47), INK)
	draw_rect(Rect2(-54, -45, 108, 41), OAK)
	draw_rect(Rect2(-58, -48, 116, 20), Color("#aa7854"))
	for i in 21:
		var p := Vector2(-42 + (i % 7) * 14, -53 + floori(i / 7.0) * 8)
		draw_circle(p + Vector2(0, 2), 5, INK)
		draw_circle(p, 4, [Color("#ac7950"), Color("#a75343"), Color("#779258")][i % 3])
	for x in [-55, 55]:
		draw_line(Vector2(x, -61), Vector2(x, 1), INK, 5)
		draw_line(Vector2(x - 1, -59), Vector2(x - 1, -8), Color("#b58b61"), 2)
	for i in 8:
		var x := -65 + i * 16
		var tint := color if i % 2 == 0 else Color("#ddc28a")
		draw_colored_polygon(PackedVector2Array([Vector2(x + 7, -93), Vector2(x + 22, -93), Vector2(x + 16, -61), Vector2(x, -61)]), tint)
		draw_rect(Rect2(x, -61, 16, 9 + (i % 2) * 2), tint.darkened(0.18))
	draw_line(Vector2(-58, -93), Vector2(63, -93), INK, 2)
	draw_circle(Vector2(49, 1), 9, Color("#523e33"))
	draw_circle(Vector2(49, -4), 8, Color("#b18c57"))
	draw_arc(Vector2(49, -4), 6, 0, TAU, 12, OAK, 1)


func _well() -> void:
	draw_set_transform(Vector2(7, 2), 0, Vector2(1, 0.60))
	draw_circle(Vector2.ZERO, 48, Color("#59473760"))
	draw_set_transform(Vector2(0, -4), 0, Vector2(1, 0.72))
	draw_circle(Vector2.ZERO, 42, INK)
	draw_circle(Vector2(0, -12), 40, Color("#a0977e"))
	draw_circle(Vector2(0, -12), 30, Color("#426361"))
	draw_arc(Vector2(0, -12), 36, PI, TAU, 20, Color("#e2d0a4"), 5)
	for i in 12:
		var direction := Vector2.from_angle(i * TAU / 12.0)
		draw_line(Vector2(0, -12) + direction * 31, Vector2(0, -12) + direction * 40, Color("#6b6558"), 2)
	draw_line(Vector2(-13, -9), Vector2(11, -9), Color("#84aba0"), 2)
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(-25, -19), Vector2(-25, -77), INK, 6)
	draw_line(Vector2(25, -19), Vector2(25, -77), INK, 6)
	draw_line(Vector2(-30, -76), Vector2(29, -76), OAK, 7)
	draw_line(Vector2(2, -74), Vector2(2, -26), Color("#b79b6d"), 2)
	draw_rect(Rect2(-6, -34, 15, 12), OAK)


func _tree() -> void:
	draw_set_transform(Vector2(8, 2), 0, Vector2(1, 0.47))
	draw_circle(Vector2.ZERO, 44, Color("#23372b60"))
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(0, -1), Vector2(-5, -49), INK, 13)
	draw_line(Vector2(-1, -3), Vector2(-6, -47), OAK, 6)
	for i in 10:
		var angle := i * TAU / 10.0
		var point := Vector2(0, -58) + Vector2(cos(angle) * 25, sin(angle) * 22)
		draw_circle(point, 20 + i % 4, Color("#3b573a"))
	for i in 17:
		var point := Vector2(0, -66) + Vector2.from_angle(i * 2.4) * (8 + (i * 7) % 30)
		draw_circle(point, 9 + i % 6, LEAF.lightened((i % 4) * 0.09))
		draw_line(point + Vector2(-2, -5), point + Vector2(5, -5), Color("#a7b16666"), 2)


func _lantern() -> void:
	draw_line(Vector2.ZERO, Vector2(0, -63), INK, 6)
	draw_line(Vector2(2, -60), Vector2(18, -60), INK, 4)
	draw_rect(Rect2(11, -56, 16, 24), INK)
	draw_rect(Rect2(14, -51, 10, 15), BRASS)
	draw_line(Vector2(16, -50), Vector2(16, -37), Color("#fff0b7"), 2)


func _villager() -> void:
	draw_set_transform(Vector2(2, 1), 0, Vector2(1, 0.42))
	draw_circle(Vector2.ZERO, 14, Color("#4f433a73"))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-8, -9, 6, 10), INK)
	draw_rect(Rect2(3, -9, 6, 10), INK)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9, -27), Vector2(9, -27), Vector2(12, -8),
		Vector2(1, -5), Vector2(-11, -8),
	]), color)
	draw_line(Vector2(-8, -16), Vector2(9, -16), OAK, 3)
	draw_circle(Vector2(0, -31), 7, Color("#d4a778"))
	draw_arc(Vector2(0, -32), 7, PI, TAU, 9, INK, 3)
	draw_line(Vector2(-8, -34), Vector2(8, -34), color.darkened(0.35), 3)
