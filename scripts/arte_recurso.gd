extends RefCounted

# Ícones originais geométricos, sem dependência de atlas externo.
static func desenhar(pai: CanvasItem, item: String, centro: Vector2, escala := 1.0) -> void:
	var cores := {"erva": Color("#79a94c"), "cogumelo": Color("#b86a48"), "fruta": Color("#b94b62"), "galho": Color("#96704b"), "pedra": Color("#929a9a")}
	var cor: Color = cores.get(item, Color.WHITE)
	match item:
		"erva":
			pai.draw_line(centro + Vector2(0, 9)*escala, centro + Vector2(0,-10)*escala, Color("#3a6334"), 3*escala)
			for d: Vector2 in [Vector2(-5,-4), Vector2(5,-7), Vector2(5,2)]:
				pai.draw_rect(Rect2(centro + (d-Vector2(4,3))*escala, Vector2(8,6)*escala),cor)
		"cogumelo":
			pai.draw_rect(Rect2(centro + Vector2(-3,-1)*escala, Vector2(6,10)*escala),Color("#e5d2a9"))
			pai.draw_rect(Rect2(centro + Vector2(-9,-8)*escala, Vector2(18,8)*escala),cor)
			pai.draw_rect(Rect2(centro + Vector2(-5,-11)*escala, Vector2(10,3)*escala),cor.lightened(0.2))
		"fruta":
			for d: Vector2 in [Vector2(-5,0),Vector2(4,-3),Vector2(3,6)]:
				pai.draw_rect(Rect2(centro + (d-Vector2(4,4))*escala,Vector2(8,8)*escala),cor)
			pai.draw_line(centro,centro + Vector2(0,-12)*escala,Color("#638f43"),3*escala)
		"galho":
			pai.draw_line(centro + Vector2(-9,8)*escala,centro + Vector2(9,-8)*escala,cor,5*escala)
			pai.draw_line(centro,centro + Vector2(-7,-7)*escala,cor.lightened(0.2),3*escala)
		"pedra":
			var pontos := PackedVector2Array()
			for d: Vector2 in [Vector2(-10,5),Vector2(-7,-6),Vector2(3,-9),Vector2(10,-2),Vector2(7,7)]:
				pontos.append(centro+d*escala)
			pai.draw_colored_polygon(pontos,cor)
