extends Control

signal fechar_solicitado
signal transferencia_solicitada(pegar: bool, indice: int)

const Inventario := preload("res://scripts/inventario.gd")
const ESPADA := preload("res://assets/sprites/characters/kiro/128/ataque-espada/espada-base-128.png")
const ArteRecurso := preload("res://scripts/arte_recurso.gd")
const TEXTURA_POCAO := preload("res://assets/sprites/items/pocao-de-cura.tres")
const ANIMACAO_BAU := preload("res://assets/sprites/items/bau/bau-animacoes.tres")
const COLUNAS := 10
const TAMANHO := Vector2(860, 532)
const CELULA := 72.0
const PASSO := 78.0
const OURO := Color("#e7a739")
const LUZ := Color("#ffdc89")
const TEXTO := Color("#f8e5c4")
const ESCURO := Color("#251711")
const AVISO := Color("#ffccaa")
const BOTAO_FECHAR := Rect2(780, 7, 66, 64)
const BOTAO_ACAO := Rect2(647, 453, 171, 64)

var _itens: Array[Dictionary] = []
var _equipada := false
var _selecao := -1
var _foco := -1
var _mensagem := ""
var _toque := false
var _origem := Vector2.ZERO
var _escala := 1.0
var _fonte := ThemeDB.fallback_font
var _titulo := ThemeDB.fallback_font
var _icone_bau: Texture2D = ANIMACAO_BAU.get_frame_texture(&"abertura", 0)
var _estilos: Dictionary = {}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var serifada := SystemFont.new()
	serifada.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
	serifada.font_weight = 700
	if serifada.get_ascent(30) > 0:
		_titulo = serifada
	hide()


func abrir(itens_bau: Array[Dictionary], itens_kiro: Array[Dictionary], equipada: bool, toque: bool) -> void:
	_selecao = -1
	_foco = -1
	_mensagem = ""
	_toque = toque
	atualizar_itens(itens_bau, itens_kiro, equipada)
	show()


func atualizar_itens(itens_bau: Array[Dictionary], itens_kiro: Array[Dictionary], equipada: bool) -> void:
	_itens = itens_bau + itens_kiro
	_equipada = equipada
	if _selecao >= 0 and _itens[_selecao].is_empty():
		_selecao = -1
	queue_redraw()


func avisar(mensagem: String) -> void:
	_mensagem = mensagem
	queue_redraw()


func ajustar(area_segura: Rect2) -> void:
	_escala = maxf(0.01, minf(1.25, minf(area_segura.size.x / TAMANHO.x, area_segura.size.y / TAMANHO.y)))
	_origem = area_segura.get_center() - TAMANHO * _escala * 0.5
	queue_redraw()


func processar(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch and evento.pressed and not evento.canceled:
		_selecionar_por_posicao(evento.position)
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		_selecionar_por_posicao(evento.position)
	elif evento.is_action_pressed(&"ui_cancel", false):
		fechar_solicitado.emit()
	elif evento.is_action_pressed(&"ui_accept", false):
		_foco = maxi(_foco, 0)
		if _selecao == _foco:
			_transferir()
		else:
			_selecionar(_foco)
	elif evento.is_action_pressed(&"ui_left"):
		_mover_foco(Vector2i.LEFT)
	elif evento.is_action_pressed(&"ui_right"):
		_mover_foco(Vector2i.RIGHT)
	elif evento.is_action_pressed(&"ui_up"):
		_mover_foco(Vector2i.UP)
	elif evento.is_action_pressed(&"ui_down"):
		_mover_foco(Vector2i.DOWN)


func _mover_foco(direcao: Vector2i) -> void:
	if _foco < 0:
		_foco = 0
	else:
		@warning_ignore("integer_division")
		var linha := clampi(_foco / COLUNAS + direcao.y, 0, 3)
		var coluna := clampi(_foco % COLUNAS + direcao.x, 0, COLUNAS - 1)
		_foco = linha * COLUNAS + coluna
	if _selecao != _foco:
		_selecao = -1
	_mensagem = ""
	queue_redraw()


func _selecionar_por_posicao(posicao: Vector2) -> void:
	var ponto := (posicao - _origem) / _escala
	if BOTAO_FECHAR.has_point(ponto):
		fechar_solicitado.emit()
		return
	if BOTAO_ACAO.has_point(ponto):
		_transferir()
		return
	for indice in _itens.size():
		if _retangulo_do_espaco(indice).has_point(ponto):
			_selecionar(indice)
			return


func _selecionar(indice: int) -> void:
	_foco = indice
	_selecao = -1 if _itens[indice].is_empty() else indice
	_mensagem = ""
	queue_redraw()


func _transferir() -> void:
	if _selecao >= 0:
		var pegar := _selecao < Inventario.ESPACOS_BAU
		var indice := _selecao if pegar else _selecao - Inventario.ESPACOS_BAU
		transferencia_solicitada.emit(pegar, indice)


func _retangulo_do_espaco(indice: int) -> Rect2:
	@warning_ignore("integer_division")
	var linha := indice / COLUNAS
	var altura := 86.0 + linha * PASSO if linha < 3 else 372.0
	return Rect2(Vector2(43.0 + (indice % COLUNAS) * PASSO, altura), Vector2(CELULA, CELULA))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0a1312a6"))
	draw_set_transform(_origem, 0.0, Vector2.ONE * _escala)
	_desenhar_moldura()
	for indice in _itens.size():
		_desenhar_espaco(indice)
	_desenhar_rodape()


func _desenhar_moldura() -> void:
	_caixa(Rect2(4, 17, 852, 512), Color("#150d09e5"), ESCURO, 20, 3)
	_caixa(Rect2(10, 22, 840, 501), Color("#7d3d1d"), Color("#25170e"), 14, 5)
	_caixa(Rect2(22, 35, 816, 479), Color("#4e2a18"), Color("#be7844"), 9, 3)
	draw_line(Vector2(43, 38), Vector2(795, 38), Color("#e99d55"), 2)
	draw_line(Vector2(43, 44), Vector2(782, 44), Color("#a95d2c"), 2)
	draw_line(Vector2(43, 510), Vector2(639, 510), Color("#a95d2c"), 2)
	_caixa(Rect2(30, 74, 800, 248), Color("#261811"), OURO, 13, 3)
	_caixa(Rect2(30, 361, 800, 90), Color("#261811"), OURO, 12, 3)
	_caixa(Rect2(34, 78, 792, 240), Color("#261811"), Color("#9c5e27"), 10, 1)
	_caixa(Rect2(34, 365, 792, 82), Color("#261811"), Color("#9c5e27"), 9, 1)
	_caixa(Rect2(255, 7, 350, 54), Color("#50301d"), OURO, 16, 3)
	draw_texture_rect(_icone_bau, Rect2(272, -2, 66, 66), false)
	_centralizar(_titulo, Vector2(446, 46), "Baú", 34, TEXTO)
	_caixa(Rect2(296, 325, 268, 32), Color("#633819"), Color("#bd783b"), 10, 2)
	_centralizar(_titulo, Vector2(430, 349), "Inventário", 25, TEXTO)
	for canto: Vector2 in [Vector2(23, 38), Vector2(836, 38), Vector2(23, 507), Vector2(836, 507)]:
		draw_circle(canto, 10, Color("#4b4140"), true, -1.0, true)
		draw_circle(canto, 6, Color("#beaca1"), true, -1.0, true)
		draw_circle(canto - Vector2(2, 2), 2, TEXTO, true, -1.0, true)
	_caixa(BOTAO_FECHAR, Color("#851f1b"), Color("#e2a37f"), 8, 3)
	var centro := BOTAO_FECHAR.get_center()
	draw_line(centro - Vector2(8, 8), centro + Vector2(8, 8), TEXTO, 4, true)
	draw_line(centro + Vector2(-8, 8), centro + Vector2(8, -8), TEXTO, 4, true)


func _desenhar_espaco(indice: int) -> void:
	var rect := _retangulo_do_espaco(indice)
	var item := _itens[indice]
	var realce := indice == _foco
	var selecionado := indice == _selecao
	var borda := LUZ if realce else Color("#995b32")
	var fundo := Color("#623b23") if selecionado else Color("#34231b")
	_caixa(rect, fundo, borda, 9, 3 if realce else 2)
	if item.is_empty():
		return
	var centro := rect.get_center()
	if item["item"] == Inventario.ESPADA:
		var escala := Vector2.ONE * _escala
		draw_set_transform(_origem + centro * _escala, -PI / 4.0, escala)
		draw_texture_rect_region(ESPADA, Rect2(-29, -6, 58, 12), Rect2(40, 59, 47, 10))
		draw_set_transform(_origem, 0.0, escala)
		if indice >= Inventario.ESPACOS_BAU and _equipada:
			draw_circle(rect.position + Vector2(12, 12), 4, Color("#c8e69d"), true, -1.0, true)
	else:
		if item["item"] == Inventario.INFUSAO:
			draw_texture_rect(TEXTURA_POCAO, Rect2(centro - Vector2(16, 26), Vector2(32, 48)), false)
		else:
			ArteRecurso.desenhar(self, item["item"], centro, 1.6)
		var quantidade := "×%d" % item["quantidade"]
		var ponto := rect.end - Vector2(8 + _fonte.get_string_size(quantidade, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 7)
		draw_string_outline(_fonte, ponto, quantidade, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, ESCURO)
		draw_string(_fonte, ponto, quantidade, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXTO)


func _desenhar_rodape() -> void:
	var texto := "Selecione um item" if _toque else "Setas · Navegar    Enter · Selecionar"
	if _selecao >= 0:
		var esta_no_bau := _selecao < Inventario.ESPACOS_BAU
		var item := _itens[_selecao]
		if item["item"] == Inventario.ESPADA:
			texto = "Espada de treino"
			if not esta_no_bau and _equipada:
				texto += " · Equipada"
		else:
			texto = "%s ×%d" % [Inventario.nome(item["item"]), item["quantidade"]]
		var acao := "Pegar" if esta_no_bau else "Guardar"
		if not _toque:
			acao += " · Enter"
		_caixa(BOTAO_ACAO, OURO, LUZ, 6, 2)
		_centralizar(_fonte, BOTAO_ACAO.get_center() + Vector2(0, 6), acao, 19, ESCURO)
	if not _mensagem.is_empty():
		texto = _mensagem
	draw_string(_fonte, Vector2(43, 492), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, TEXTO if _mensagem.is_empty() else AVISO)


func _caixa(rect: Rect2, cor: Color, borda: Color, raio: int, largura: int) -> void:
	var chave := [cor, borda, raio, largura]
	if not _estilos.has(chave):
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = cor
		estilo.border_color = borda
		estilo.set_corner_radius_all(raio)
		estilo.set_border_width_all(largura)
		_estilos[chave] = estilo
	draw_style_box(_estilos[chave], rect)


func _centralizar(fonte: Font, ponto: Vector2, texto: String, altura: int, cor: Color) -> void:
	var largura := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, altura).x
	draw_string(fonte, ponto - Vector2(largura * 0.5, 0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, altura, cor)
