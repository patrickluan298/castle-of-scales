extends Node2D

const PEDRAS := preload("res://assets/sprites/environments/mundo/pedras-do-caminho.png")
const MAPA := preload("res://scripts/mapa_exterior.gd")
const ENCAIXE_DA_VARANDA := Rect2(680, 1024, 176, 13)
const QUADRO := Vector2i(48, 36)
const PASSO := Vector2i(34, 21)

var _posicoes := PackedVector2Array()
var _quadros := PackedInt32Array()


func montar(limites: Rect2, trechos: Array[Dictionary]) -> void:
	var propriedade: Rect2 = MAPA.SETORES[MAPA.QUINTAL].limites
	var inicio := Vector2i((limites.position / Vector2(PASSO)).floor())
	var fim := Vector2i((limites.end / Vector2(PASSO)).ceil())
	for linha in range(inicio.y, fim.y + 1):
		for coluna in range(inicio.x - 1, fim.x + 1):
			var sorte := posmod(hash(Vector2i(coluna, linha)), 61_109)
			var desvio := Vector2(sorte % 9 - 4, floori(float(sorte) / 9.0) % 7 - 3)
			var ponto := Vector2(Vector2i(coluna, linha) * PASSO) + desvio
			ponto.x += PASSO.x * 0.5 if posmod(linha, 2) == 1 else 0.0
			if not limites.has_point(ponto) or propriedade.has_point(ponto) or ENCAIXE_DA_VARANDA.has_point(ponto):
				continue
			var margem := _margem_do_caminho(ponto, trechos)
			if margem < -5.0:
				continue
			var pedrisco := margem < 5.0 and sorte % 3 != 0
			_posicoes.append(ponto)
			_quadros.append(28 + sorte % 4 if pedrisco else sorte % 28)


func _margem_do_caminho(ponto: Vector2, trechos: Array[Dictionary]) -> float:
	var margem := -INF
	for trecho: Dictionary in trechos:
		if not trecho.limite.has_point(ponto):
			continue
		var centro := Geometry2D.get_closest_point_to_segment(ponto, trecho.a, trecho.b)
		margem = maxf(margem, float(trecho.raio) - ponto.distance_to(centro))
	return margem


func _draw() -> void:
	for i in _posicoes.size():
		var quadro := _quadros[i]
		var origem_atlas := Vector2(Vector2i(quadro % 8, floori(float(quadro) / 8.0)) * QUADRO)
		var centro := _posicoes[i].round()
		draw_texture_rect_region(
			PEDRAS, Rect2(centro - Vector2(QUADRO) * 0.5, Vector2(QUADRO)),
			Rect2(origem_atlas, Vector2(QUADRO))
		)
