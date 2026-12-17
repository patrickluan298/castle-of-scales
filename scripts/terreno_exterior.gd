extends RefCounted

const MAPA := preload("res://scripts/mapa_exterior.gd")
const Infra := preload("res://scripts/infraestrutura_mapa.gd")
const Calcamento := preload("res://scripts/calcamento_exterior.gd")
const CALCAMENTO_DA_PROPRIEDADE := preload("res://assets/sprites/environments/mundo/calcamento.png")
const ATLAS := preload("res://assets/sprites/environments/mundo/tiles-vales.png")
const ARVORE := preload("res://assets/sprites/environments/mundo/carvalho.png")
const ARBUSTOS := [
	preload("res://assets/sprites/environments/mundo/arbusto-florido.png"),
	preload("res://assets/sprites/environments/mundo/arbusto-branco.png"),
]
const BOSQUE := preload("res://assets/sprites/environments/mundo/bosque.png")
const ROCHAS := preload("res://assets/sprites/environments/mundo/rochas.png")
const TILE := Infra.TILE
const PAGINA := Infra.PAGINA
const MARGEM_VISUAL := Infra.MARGEM_VISUAL
const PASSO_VEGETACAO := 64
const CANTOS := [Vector2.ZERO, Vector2(TILE, 0), Vector2(TILE, TILE), Vector2(0, TILE)]
const TERRA := 1
const AGUA := 9
const FLORES := 17

var _tiles := TileSet.new()
var _trechos: Array[Dictionary] = []
var _flores: Array[AtlasTexture] = []
var _sombra := GradientTexture2D.new()
var _vegetacao := FastNoiseLite.new()
var _paginas: Dictionary = {}
var _janela := Rect2i()
var _grama: TileMapLayer
var _terra: TileMapLayer
var _pedras: Node2D
var _agua: TileMapLayer
var _plantas_baixas: Node2D
var _plantas_altas: Node2D


func _init() -> void:
	var gradiente := Gradient.new()
	gradiente.set_color(0, Color(0.09, 0.13, 0.07, 0.61))
	gradiente.set_color(1, Color(0.09, 0.13, 0.07, 0.0))
	_sombra.gradient = gradiente
	_sombra.fill = GradientTexture2D.FILL_RADIAL
	_sombra.fill_from = Vector2(0.5, 0.5)
	_sombra.fill_to = Vector2(1, 0.5)
	_sombra.width = 96
	_sombra.height = 56
	_vegetacao.seed = 257
	_vegetacao.frequency = 0.0038
	_vegetacao.fractal_type = FastNoiseLite.FRACTAL_NONE
	_tiles.tile_size = Vector2i(TILE, TILE)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = ATLAS
	atlas.texture_region_size = Vector2i(TILE, TILE)
	atlas.use_texture_padding = true
	for linha in FLORES:
		for coluna in 16:
			atlas.create_tile(Vector2i(coluna, linha))
	_tiles.add_source(atlas, 0)
	for coluna in 16:
		var flor := AtlasTexture.new()
		flor.atlas = ATLAS
		flor.region = Rect2(coluna * TILE, FLORES * TILE, TILE, TILE)
		flor.filter_clip = true
		_flores.append(flor)
	for caminho: Dictionary in MAPA.CAMINHOS:
		var pontos: Array = caminho.pontos
		for i in range(1, pontos.size()):
			var a: Vector2 = pontos[i - 1]
			var b: Vector2 = pontos[i]
			var raio: float = caminho.largura * 0.5
			_trechos.append({
				"a": a, "b": b, "raio": raio,
				"limite": Rect2(a.min(b), (b - a).abs()).grow(raio + 64.0),
				"tipo": caminho.tipo,
			})


func iniciar(pai: Node2D, atores: Node2D) -> void:
	var raiz := _camada(pai, "TerrenoGlobal")
	pai.move_child(raiz, 0)
	_grama = _camada_de_tiles(raiz, "Grama")
	_terra = _camada_de_tiles(raiz, "Terra")
	_pedras = _camada(raiz, "Calcamento")
	var pavimento := Sprite2D.new()
	pavimento.name = "CaminhoDaPropriedade"
	pavimento.texture = CALCAMENTO_DA_PROPRIEDADE
	pavimento.centered = false
	_pedras.add_child(pavimento)
	_agua = _camada_de_tiles(raiz, "Agua")
	_plantas_baixas = _camada(raiz, "VegetacaoRasteira")
	_plantas_altas = _camada(atores, "VegetacaoDoVale")
	_plantas_altas.y_sort_enabled = true


func atualizar(vista: Rect2) -> void:
	var alcance := vista.grow(MARGEM_VISUAL)
	var inicio := Vector2i((alcance.position / PAGINA).floor())
	var fim := Vector2i((alcance.end / PAGINA).ceil())
	var janela := Rect2i(inicio, fim - inicio)
	if janela == _janela:
		return
	for y in range(inicio.y, fim.y):
		for x in range(inicio.x, fim.x):
			var id := Vector2i(x, y)
			if not _paginas.has(id):
				_montar_pagina(id)
	for id: Vector2i in _paginas.keys():
		if not janela.has_point(id):
			_desmontar_pagina(id)
	_janela = janela


func _montar_pagina(id: Vector2i) -> void:
	var origem := id * PAGINA
	var limites := Rect2(Vector2(origem), Vector2.ONE * PAGINA)
	var trechos: Array[Dictionary] = []
	var trechos_de_pedra: Array[Dictionary] = []
	for trecho: Dictionary in _trechos:
		if trecho.limite.intersects(limites):
			trechos.append(trecho)
			if trecho.tipo == &"pedra":
				trechos_de_pedra.append(trecho)
	var primeira := origem / TILE
	var quantidade := PAGINA / TILE
	for y in quantidade:
		for x in quantidade:
			_pintar_tile(primeira + Vector2i(x, y), trechos)
	var pedras: Node2D
	if not trechos_de_pedra.is_empty():
		var calcamento := Calcamento.new()
		calcamento.montar(limites, trechos_de_pedra)
		_pedras.add_child(calcamento)
		pedras = calcamento
	var baixas := _camada(_plantas_baixas, "Pagina")
	var altas := _camada(_plantas_altas, "Pagina")
	altas.y_sort_enabled = true
	_espalhar_vegetacao(origem, trechos, baixas, altas)
	_paginas[id] = [pedras, baixas, altas]


func _desmontar_pagina(id: Vector2i) -> void:
	var primeira := id * (PAGINA / TILE)
	for y in PAGINA / TILE:
		for x in PAGINA / TILE:
			var celula := primeira + Vector2i(x, y)
			_grama.erase_cell(celula)
			_terra.erase_cell(celula)
			_agua.erase_cell(celula)
	for camada: Node2D in _paginas[id]:
		if camada:
			camada.get_parent().remove_child(camada)
			camada.queue_free()
	_paginas.erase(id)


func _pintar_tile(celula: Vector2i, trechos: Array[Dictionary]) -> void:
	_grama.set_cell(celula, 0, Vector2i(posmod(hash(celula), 16), 0))
	var ponto := Vector2(celula * TILE)
	var terra := 0
	var agua := 0
	for i in 4:
		# Cada canto tem uma única amostra no espaço do mundo, inclusive nas quinas das páginas.
		var canto: Vector2 = ponto + CANTOS[i]
		var amostra := canto + Vector2(sin(canto.y * 0.026), cos(canto.x * 0.032)) * 4.0
		var rio := _distancia_da_agua(amostra)
		if rio <= 0.0:
			agua |= 1 << i
		if rio <= 10.0:
			terra |= 1 << i
		for trecho: Dictionary in trechos:
			if trecho.tipo == &"terra" and _distancia_do_caminho(amostra, trecho) <= 0.0:
				terra |= 1 << i
				break
	var variante := posmod(celula.x, 4) + posmod(celula.y, 2) * 4
	if terra:
		_terra.set_cell(celula, 0, Vector2i(terra, TERRA + variante))
	if agua:
		_agua.set_cell(celula, 0, Vector2i(agua, AGUA + variante))


func _distancia_da_agua(ponto: Vector2) -> float:
	return Infra.distancia_agua(ponto, MAPA.CURSOS_DE_AGUA)


func _distancia_do_caminho(ponto: Vector2, trecho: Dictionary) -> float:
	if not trecho.limite.has_point(ponto):
		return INF
	var centro := Geometry2D.get_closest_point_to_segment(ponto, trecho.a, trecho.b)
	return ponto.distance_to(centro) - trecho.raio


func _espalhar_vegetacao(origem: Vector2i, trechos: Array[Dictionary], baixas: Node2D, altas: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	var propriedade: Rect2 = MAPA.SETORES[MAPA.QUINTAL].limites
	for y in range(0, PAGINA, PASSO_VEGETACAO):
		for x in range(0, PAGINA, PASSO_VEGETACAO):
			var celula := origem + Vector2i(x, y)
			rng.seed = hash(celula)
			var ponto := Vector2(celula + Vector2i(rng.randi_range(5, 58), rng.randi_range(5, 58)))
			if propriedade.has_point(ponto) or _distancia_da_agua(ponto) < 23.0:
				continue
			var clareira := 0.0
			for trecho: Dictionary in trechos:
				var distancia := _distancia_do_caminho(ponto, trecho)
				clareira = maxf(clareira, 1.0 - smoothstep(9.0, 70.0, distancia))
			# Clareira artesanal: reduz arbustos sem alterar a semente global.
			var distancia_clareira := ponto.distance_to(MAPA.CLAREIRA_VALE)
			clareira = maxf(clareira, 1.0 - smoothstep(65.0, 125.0, distancia_clareira))
			clareira = maxf(clareira, 1.0 - smoothstep(65.0, 125.0, ponto.distance_to(MAPA.CLAREIRA_ERVAS)))
			for recurso: Dictionary in MAPA.RECURSOS_VALE:
				if ponto.distance_to(recurso.ponto) < 48.0:
					clareira = 1.0
			var bosque := _vegetacao.get_noise_2dv(ponto)
			var fora_da_trilha := MAPA.setor_em(ponto) == &""
			var distancia_da_cerca := ponto.distance_to(ponto.clamp(propriedade.position, propriedade.end))
			var oeste := ponto.distance_to(Vector2(-502, 1355)) < 182.0
			var denso := smoothstep(-0.48, 0.70, bosque)
			if rng.randf() < 0.28 * (1.0 - clareira):
				_sprite(baixas, _flores[rng.randi_range(0, 15)], ponto, 1.0, 0.0)
			if clareira > 0.6 or distancia_da_cerca < 24.0:
				continue
			var densidade := 0.16 + denso * 0.55 if fora_da_trilha else denso * 0.28
			var ambiente := Infra.ambiente_em(ponto, MAPA.SETORES)
			densidade = clampf(densidade * float(ambiente.vegetacao), 0.0, 1.0)
			if rng.randf() > (0.75 if oeste and fora_da_trilha else densidade):
				continue
			var textura: Texture2D = ARBUSTOS[rng.randi_range(0, ARBUSTOS.size() - 1)]
			if fora_da_trilha:
				if oeste or rng.randf() < 0.10:
					textura = ROCHAS
				elif rng.randf() < 0.32:
					textura = ARVORE
				else:
					textura = BOSQUE
			var escala := rng.randf_range(0.28, 0.40) if textura == ARVORE else rng.randf_range(0.49, 0.78)
			_sprite(baixas, _sombra, ponto + Vector2(7, 3), escala, 0.0)
			var planta := _sprite(altas, textura, ponto, escala, -0.32)
			planta.flip_h = rng.randf() < 0.5


func _sprite(pai: Node2D, textura: Texture2D, ponto: Vector2, escala: float, altura: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = textura
	sprite.position = ponto
	sprite.offset.y = textura.get_height() * altura
	sprite.scale = Vector2.ONE * escala
	pai.add_child(sprite)
	return sprite


func _camada(pai: Node2D, nome: String) -> Node2D:
	var camada := Node2D.new()
	camada.name = nome
	pai.add_child(camada)
	return camada


func _camada_de_tiles(pai: Node2D, nome: String) -> TileMapLayer:
	var camada := TileMapLayer.new()
	camada.name = nome
	camada.tile_set = _tiles
	pai.add_child(camada)
	return camada


func diagnostico() -> Dictionary:
	return {"paginas": _paginas.size(), "janela": _janela, "tile": TILE, "pagina": PAGINA}
