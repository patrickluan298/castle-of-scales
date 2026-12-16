extends Node2D

const Relogio := preload("res://scripts/relogio_do_mundo.gd")
const Brasa := preload("res://scripts/brasa.gd")
const Player := preload("res://scripts/protagonista.gd")
const Mapa := preload("res://scripts/mapa_exterior.gd")
const RIO := Mapa.RIO_DA_MARGEM
const PASSAGEM_PONTE := Vector2(190, 246)
const PASSAGEM_VAU := Vector2(486, 548)
const FAIXA_VAU := Rect2(RIO.position.x - 18.0, PASSAGEM_VAU.x - 18.0, RIO.size.x + 36.0, PASSAGEM_VAU.y - PASSAGEM_VAU.x + 36.0)
const SUL := 516.0

var estado := -1
var portao_aberto := false
var inscricao_acesa := false

@onready var bloqueio: CollisionShape2D = $BloqueioVau/Shape
@onready var ligacao: NavigationLink2D = $LigacaoVau
@onready var folha_do_portao: CollisionShape2D = $"../Solidos/FolhaDoPortao"


func _ready() -> void:
	# A água chega às divisas do setor. Somente as duas travessias recortam o rio.
	_configurar_segmento($"../Solidos/RioNorte", RIO.position.y, PASSAGEM_PONTE.x)
	_configurar_segmento($"../Solidos/RioCentro", PASSAGEM_PONTE.y, PASSAGEM_VAU.x)
	_configurar_segmento($"../Solidos/RioSul", PASSAGEM_VAU.y, RIO.end.y)
	_configurar_segmento(bloqueio, PASSAGEM_VAU.x - 1.0, PASSAGEM_VAU.y + 1.0)


func _configurar_segmento(colisor: CollisionShape2D, de: float, ate: float) -> void:
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(RIO.size.x, ate - de)
	colisor.position = Vector2(RIO.get_center().x, (de + ate) * 0.5)
	colisor.shape = retangulo


func atualizar_vau(novo: Relogio.Vau, jogador: Player, companheiro: Brasa) -> bool:
	if estado == novo:
		return false
	estado = novo
	var alagado := estado == Relogio.Vau.ALAGADO
	var afastou_kiro := false
	if alagado:
		if FAIXA_VAU.has_point(to_local(jogador.global_position)):
			jogador.global_position = to_global(ponto_seco(to_local(jogador.global_position)))
			afastou_kiro = true
		if is_instance_valid(companheiro) and FAIXA_VAU.has_point(to_local(companheiro.global_position)):
			companheiro.reposicionar(to_global(ponto_seco(to_local(companheiro.global_position))))
	bloqueio.set_deferred("disabled", not alagado)
	ligacao.enabled = not alagado
	queue_redraw()
	return afastou_kiro


func atualizar_marcos(portao: bool, inscricao: bool) -> void:
	folha_do_portao.set_deferred("disabled", portao)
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


static func ponto_seco(ponto: Vector2) -> Vector2:
	return Vector2(479.0 if ponto.x < RIO.get_center().x else 688.0, ponto.y)


func _draw() -> void:
	_desenhar_ponte()
	_desenhar_vau()
	_desenhar_marcos()


func _desenhar_ponte() -> void:
	draw_rect(Rect2(493, PASSAGEM_PONTE.x, 181, PASSAGEM_PONTE.y - PASSAGEM_PONTE.x), Color("#4d3f31"))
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
