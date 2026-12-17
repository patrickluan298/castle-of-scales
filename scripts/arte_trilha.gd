extends Node2D

var sinalizar_cruzamento := false
var sinalizar_pinhal := false


func _draw() -> void:
	if sinalizar_cruzamento:
		var poste := Rect2(881.0, 1172.0, 6.0, 63.0)
		_sombra_do_poste(poste.get_center() + Vector2(0, 32))
		draw_rect(poste, Color("#493825"))
		draw_line(poste.position + Vector2(1, 0), poste.position + Vector2(1, poste.size.y), Color("#866b43"), 1.0)
		_placa(Vector2(881, 1189), "↑ Casa de Kiro")
		_placa(Vector2(898, 1204), "Margem Leste →")
		_placa(Vector2(884, 1219), "↓ Trilha do Vale")
		_placa(Vector2(-365, 1350), "← Fim da trilha")
		return
	if sinalizar_pinhal:
		_placa(Vector2(660, 1860), "Clareira do Pinhal")
		_placa(Vector2(860, 2280), "↓ Floresta dos Sussurros")
		_placa(Vector2(860, 2296), "Acesso fechado")
		return
	_marco(Vector2(465, 705), Color("#f3cf8b"))
	_marco(Vector2(1133, 348), Color("#cbab78"))


func _marco(p: Vector2, destaque: Color) -> void:
	draw_rect(Rect2(p + Vector2(-4, -4), Vector2(8, 27)), Color("#574c39"))
	draw_rect(Rect2(p + Vector2(-16, -13), Vector2(32, 19)), Color("#253e34"))
	draw_rect(Rect2(p + Vector2(-12, -9), Vector2(24, 10)), destaque)


func _sombra_do_poste(posicao: Vector2) -> void:
	draw_set_transform(posicao, 0.0, Vector2(1.0, 0.44))
	draw_circle(Vector2.ZERO, 10.0, Color(0.18, 0.22, 0.12, 0.44))
	draw_set_transform(Vector2.ZERO)


func _placa(posicao: Vector2, texto: String) -> void:
	var fonte := ThemeDB.fallback_font
	var largura := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var caixa := Rect2(posicao - Vector2(largura * 0.5 + 6.0, 12.0), Vector2(largura + 12.0, 14.0))
	draw_rect(caixa, Color("#55422d"))
	draw_line(caixa.position, Vector2(caixa.end.x, caixa.position.y), Color("#b38a5a"), 1.0)
	draw_string(fonte, posicao - Vector2(largura * 0.5, 1.0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#fff0c6"))
