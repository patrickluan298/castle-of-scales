extends Node2D

const Relogio := preload("res://scripts/relogio_do_mundo.gd")
const Brasa := preload("res://scripts/brasa.gd")
const Player := preload("res://scripts/protagonista.gd")
const FAIXA_VAU := Rect2(500, 450, 166, 133)
const RIO := Rect2(514, 0, 138, 720)
const NORTE := 216.0
const SUL := 516.0
const CAMINHO_OESTE := [Vector2(91, 521), Vector2(312, 521), Vector2(383, 460), Vector2(383, NORTE), Vector2(520, NORTE)]
const CAMINHO_LESTE := [Vector2(642, NORTE), Vector2(837, NORTE), Vector2(1066, NORTE)]
const CAMINHO_VAU := [Vector2(312, 521), Vector2(504, SUL)]
const CAMINHO_VAU_LESTE := [Vector2(650, SUL), Vector2(842, SUL), Vector2(906, 412), Vector2(906, NORTE)]

var estado := -1
var portao_aberto := false
var inscricao_acesa := false

@onready var bloqueio: CollisionShape2D = $BloqueioVau/Shape
@onready var ligacao: NavigationLink2D = $LigacaoVau


func atualizar_vau(novo: Relogio.Vau, jogador: Player, companheiro: Brasa) -> bool:
	if estado == novo:
		return false
	estado = novo
	var alagado := estado == Relogio.Vau.ALAGADO
	var afastou_kiro := false
	if alagado:
		if FAIXA_VAU.has_point(jogador.global_position):
			jogador.global_position = _ponto_na_margem(jogador.global_position)
			afastou_kiro = true
		if is_instance_valid(companheiro) and FAIXA_VAU.has_point(companheiro.global_position):
			companheiro.reposicionar(_ponto_na_margem(companheiro.global_position))
	bloqueio.set_deferred("disabled", not alagado)
	ligacao.enabled = not alagado
	queue_redraw()
	return afastou_kiro


func atualizar_marcos(portao: bool, inscricao: bool) -> void:
	portao_aberto = portao
	inscricao_acesa = inscricao
	queue_redraw()


func aviso_do_vau() -> String:
	match estado:
		Relogio.Vau.SUBINDO:
			return "Rio subindo · Ponte alta ao norte"
		Relogio.Vau.ALAGADO:
			return "Vau alagado · Ponte alta ao norte"
	return "Vau aberto · Ponte alta ao norte"


func _ponto_na_margem(ponto: Vector2) -> Vector2:
	return Vector2(479.0 if ponto.x < RIO.get_center().x else 688.0, ponto.y)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1180, 720), Color("#4b694d"))
	draw_rect(Rect2(0, 0, 1180, 39), Color("#314d3f"))
	draw_rect(Rect2(0, 688, 1180, 32), Color("#314d3f"))
	draw_rect(RIO.grow_individual(9, 0, 9, 0), Color("#3b584b"))
	draw_rect(RIO, Color("#365e6a"))
	var random := RandomNumberGenerator.new()
	random.seed = 1830
	for i in 460:
		var p := Vector2(random.randi_range(30, 1150), random.randi_range(40, 680))
		if RIO.has_point(p):
			draw_rect(Rect2(p, Vector2(3, random.randi_range(7, 20))), Color("#507989"))
		else:
			draw_rect(Rect2(p, Vector2(5, 3)), Color("#5b7754") if i % 2 == 0 else Color("#3e5c45"))
	_caminho(PackedVector2Array(CAMINHO_OESTE), 68.0)
	_caminho(PackedVector2Array(CAMINHO_LESTE), 68.0)
	_caminho(PackedVector2Array(CAMINHO_VAU), 52.0)
	_caminho(PackedVector2Array(CAMINHO_VAU_LESTE), 52.0)
	_desenhar_ponte()
	_desenhar_vau()
	_desenhar_marcos()


func _caminho(pontos: PackedVector2Array, espessura: float) -> void:
	draw_polyline(pontos, Color("#746e52"), espessura)
	for ponto in pontos:
		draw_circle(ponto, espessura / 2, Color("#746e52"))
	draw_polyline(pontos, Color("#a09368"), espessura - 9)
	for ponto in pontos:
		draw_circle(ponto, (espessura - 9) / 2, Color("#a09368"))


func _desenhar_ponte() -> void:
	draw_rect(Rect2(493, 190, 181, 56), Color("#4d3f31"))
	for x in range(496, 675, 12):
		draw_rect(Rect2(x, 192, 10, 49), Color("#ab825a") if x % 5 else Color("#997450"))
	draw_line(Vector2(491, 191), Vector2(676, 191), Color("#d3aa76"), 5)
	draw_line(Vector2(491, 242), Vector2(676, 242), Color("#d3aa76"), 5)
	_placa(Vector2(425, 176), "Ponte alta", Color("#f4dfaa"))


func _desenhar_vau() -> void:
	var cheio := estado == Relogio.Vau.ALAGADO
	var subindo := estado == Relogio.Vau.SUBINDO
	for x in range(518, 652, 19):
		var pedra := Color("#496f77") if cheio else Color("#759398") if subindo else Color("#92a09a")
		draw_rect(Rect2(x, SUL - 10 + x % 9, 16, 21), pedra)
	if cheio:
		for y in range(487, 552, 13):
			draw_line(Vector2(510, y), Vector2(655, y + 7), Color("#76a2af"), 2)
		var madeira := Color("#6e4934")
		for x: float in [507.0, 656.0]:
			draw_line(Vector2(x, 486), Vector2(x, 549), madeira, 5)
			draw_rect(Rect2(x - 6, 507, 12, 15), Color("#e2b477"))
	var rotulo := "Vau alagado" if cheio else "Rio subindo" if subindo else "Vau"
	var cor := Color("#ffd19c") if cheio or subindo else Color("#e5dfba")
	_placa(Vector2(448, 430), rotulo, cor)
	_placa(Vector2(720, 430), rotulo, cor)


func _desenhar_marcos() -> void:
	var centro := Vector2(813, 280)
	if inscricao_acesa:
		draw_circle(centro, 29, Color(0.29, 0.74, 0.95, 0.18))
		draw_circle(centro, 21, Color(0.36, 0.83, 0.98, 0.32))
	draw_rect(Rect2(centro - Vector2(13, 18), Vector2(26, 35)), Color("#4d605b"))
	draw_line(centro + Vector2(-6, 7), centro + Vector2(7, -10), Color("#a3edff") if inscricao_acesa else Color("#71847e"), 3)
	if inscricao_acesa:
		_placa(centro + Vector2(0, 32), "Ponte dos Vigias", Color("#a3edff"))

	draw_rect(Rect2(1030, 186, 13, 66), Color("#544936"))
	draw_rect(Rect2(1087, 186, 13, 66), Color("#544936"))
	if not portao_aberto:
		draw_rect(Rect2(1043, 197, 44, 42), Color("#7b6847"))
		draw_line(Vector2(1044, 236), Vector2(1087, 198), Color("#ad885d"), 5)
	_placa(Vector2(1065, 163), "Atalho para casa" if portao_aberto else "Portão do abrigo", Color("#ead8a8"))


func _placa(centro: Vector2, texto: String, cor: Color) -> void:
	var fonte := ThemeDB.fallback_font
	var pos := centro - Vector2(fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5, 0)
	draw_string_outline(fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color("#24372e"))
	draw_string(fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, cor)
