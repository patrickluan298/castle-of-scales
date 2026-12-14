extends Node2D

var _trilha := PackedVector2Array([
	Vector2(25, 627), Vector2(320, 627), Vector2(581, 628),
	Vector2(725, 549), Vector2(803, 421), Vector2(1042, 398), Vector2(1197, 367)
])
var _desvio := PackedVector2Array([Vector2(322, 627), Vector2(399, 684), Vector2(463, 716)])
var _margem := PackedVector2Array([Vector2(1042, 398), Vector2(1072, 494), Vector2(1162, 579)])


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 800), Color("#405c42"))
	draw_rect(Rect2(12, 46, 1256, 693), Color("#506e48"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(652, 253), Vector2(1067, 209), Vector2(1200, 330), Vector2(1178, 480),
		Vector2(982, 544), Vector2(716, 559)
	]), Color("#617451"))
	_caminho(_trilha, 119.0, Color("#68734e"), Color("#9b9265"))
	_caminho(_desvio, 53.0, Color("#6d7650"), Color("#a0986d"))
	_caminho(_margem, 57.0, Color("#6d7650"), Color("#a0986d"))

	var rng := RandomNumberGenerator.new()
	rng.seed = 247
	for i in range(1300):
		var p := Vector2(rng.randi_range(18, 1252), rng.randi_range(40, 773)).snapped(Vector2(3, 3))
		var on_path := _perto_do_caminho(p, _trilha, 50.0) or _perto_do_caminho(p, _desvio, 21.0) or _perto_do_caminho(p, _margem, 23.0)
		var fleck := Color("#c0af79") if on_path else Color("#698052")
		if i % 3 == 0:
			fleck = Color("#837650") if on_path else Color("#354f3c")
		draw_rect(Rect2(p, Vector2(rng.randi_range(2, 7), rng.randi_range(2, 4))), fleck)

	for i in range(26):
		var x := 13.0 + i * 52.0
		_arvore(Vector2(x, 53 + rng.randi_range(-13, 10)), rng.randf_range(0.75, 1.35))
		_arvore(Vector2(x, 817 + rng.randi_range(-13, 10)), rng.randf_range(0.86, 1.22))
	for p: Vector2 in [Vector2(69, 242), Vector2(130, 326), Vector2(53, 409), Vector2(1216, 238), Vector2(1248, 565), Vector2(82, 781)]:
		_arvore(p, rng.randf_range(0.9, 1.24))

	_marco(Vector2(91, 612), Color("#cbab78"))
	_marco(Vector2(465, 705), Color("#f3cf8b"))
	_marco(Vector2(1133, 348), Color("#cbab78"))
	_marco(Vector2(1162, 563), Color("#a8d3d5"))
	var fonte := ThemeDB.fallback_font
	var info := Vector2(1102, 536)
	draw_string_outline(fonte, info, "Margem Leste", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color("#263e34"))
	draw_string(fonte, info, "Margem Leste", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#e9e3c9"))


func _caminho(pontos: PackedVector2Array, largura: float, margem: Color, terra: Color) -> void:
	draw_polyline(pontos, margem, largura)
	for p in pontos:
		draw_circle(p, largura * 0.5, margem)
	draw_polyline(pontos, terra, largura - 16.0)
	for p in pontos:
		draw_circle(p, (largura - 16.0) * 0.5, terra)


func _perto_do_caminho(p: Vector2, pontos: PackedVector2Array, raio: float) -> bool:
	for i in range(pontos.size() - 1):
		if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, pontos[i], pontos[i + 1])) < raio * raio:
			return true
	return false


func _arvore(base: Vector2, escala: float) -> void:
	draw_set_transform(base, 0.0, Vector2.ONE * escala)
	draw_colored_polygon(PackedVector2Array([Vector2(-22, 0), Vector2(-34, -23), Vector2(-27, -52), Vector2(-11, -73), Vector2(8, -79), Vector2(30, -49), Vector2(33, -18), Vector2(18, -1)]), Color("#233d34"))
	draw_colored_polygon(PackedVector2Array([Vector2(-26, -23), Vector2(-23, -48), Vector2(-7, -70), Vector2(10, -74), Vector2(25, -48), Vector2(27, -28), Vector2(9, -39), Vector2(2, -22)]), Color("#355945"))
	draw_rect(Rect2(-4, -17, 8, 23), Color("#625540"))
	draw_set_transform(Vector2.ZERO)


func _marco(p: Vector2, destaque: Color) -> void:
	draw_rect(Rect2(p + Vector2(-4, -4), Vector2(8, 27)), Color("#574c39"))
	draw_rect(Rect2(p + Vector2(-16, -13), Vector2(32, 19)), Color("#253e34"))
	draw_rect(Rect2(p + Vector2(-12, -9), Vector2(24, 10)), destaque)
