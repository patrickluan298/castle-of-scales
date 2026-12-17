extends RefCounted

# Coordenadas globais. Um setor novo declara limites, terreno, cena opcional e passagens.
const QUINTAL := &"quintal"
const CRUZAMENTO := &"cruzamento"
const PINHAL := &"pinhal"
const TRILHA := &"trilha"
const MARGEM := &"margem"
const ABRIGO := &"abrigo"
const CAMINHO_DO_ABRIGO := &"caminho_do_abrigo"

# Os IDs de área são os mesmos de Progresso.Area no salvamento.
const FORA := 1
const VALE := 2
const LESTE := 3
const TRILHA_ORIGEM := Vector2(1536, 1536)
const MARGEM_ORIGEM := Vector2(2304, 768)
const MARGEM_TAMANHO := Vector2(1184, 768)
const RIO_DA_MARGEM := Rect2(514, 0, 138, MARGEM_TAMANHO.y)
const CURSOS_DE_AGUA := [Rect2(MARGEM_ORIGEM + RIO_DA_MARGEM.position, RIO_DA_MARGEM.size)]
const VARANDA := Vector2(768, 696)
const CRUZ := Vector2(768, 1290)
const ACESSO_FLORESTA := Vector2(768, 2368)
const MARCOS_VALE := [
	{"ponto": Vector2(890, 1250), "texto": "Norte: casa | Leste: Margem | Sul: pinhal"},
	{"ponto": Vector2(-365, 1350), "texto": "Fim da trilha oeste — expansão futura"},
	{"ponto": Vector2(660, 1860), "texto": "Clareira do Pinhal — local de descanso"},
	{"ponto": Vector2(860, 2280), "texto": "Floresta dos Sussurros — acesso ainda fechado"},
]
const CLAREIRA_VALE := Vector2(570, 1870)
const CLAREIRA_ERVAS := Vector2(1060, 1820)
const RECURSOS_VALE := [
	{"setor": PINHAL, "id": &"erva_01", "item": "erva", "ponto": Vector2(530, 1870)},
	{"setor": PINHAL, "id": &"erva_02", "item": "erva", "ponto": Vector2(1040, 1820)},
	{"setor": PINHAL, "id": &"cogumelo_01", "item": "cogumelo", "ponto": Vector2(615, 1905)},
	{"setor": PINHAL, "id": &"fruta_01", "item": "fruta", "ponto": Vector2(690, 1810)},
	{"setor": PINHAL, "id": &"galho_01", "item": "galho", "ponto": Vector2(880, 2110)},
	{"setor": PINHAL, "id": &"pedra_01", "item": "pedra", "ponto": Vector2(810, 2250)},
	{"setor": CRUZAMENTO, "id": &"pedra_oeste", "item": "pedra", "ponto": Vector2(-310, 1330)},
]

const SETORES := {
	QUINTAL: {"limites": Rect2(0, 0, 1536, 1024), "area": FORA, "cena": "res://scenes/arredores_de_kiro.tscn"},
	CRUZAMENTO: {"limites": Rect2(-512, 1024, 2816, 512), "area": FORA},
	PINHAL: {"limites": Rect2(0, 1536, 1536, 832), "area": FORA},
	TRILHA: {"limites": Rect2(TRILHA_ORIGEM, Vector2(1280, 832)), "area": VALE, "cena": "res://scenes/trilha_do_vale.tscn"},
	MARGEM: {"limites": Rect2(MARGEM_ORIGEM, MARGEM_TAMANHO), "area": LESTE, "cena": "res://scenes/margem_leste.tscn"},
	ABRIGO: {"limites": Rect2(2304, 384, 1184, 384), "area": LESTE},
	CAMINHO_DO_ABRIGO: {"limites": Rect2(1536, 384, 768, 640), "area": FORA},
}

# As conexões de campo aberto usam toda a borda compartilhada. O raio marca
# o portão no caminho ou delimita a abertura quando ela é estreita.
const PASSAGENS := [
	{"setores": [QUINTAL, CRUZAMENTO], "ponto": Vector2(768, 1024), "eixo": Vector2.DOWN, "raio": 60.0, "alcance": 58.0, "regra": &"treino", "campo_aberto": true, "navegacao_pelo_portao": true},
	{"setores": [CRUZAMENTO, PINHAL], "ponto": Vector2(768, 1536), "eixo": Vector2.DOWN, "raio": 106.0, "campo_aberto": true},
	{"setores": [PINHAL, TRILHA], "ponto": Vector2(1536, 2163), "eixo": Vector2.RIGHT, "raio": 104.0, "campo_aberto": true},
	{"setores": [CRUZAMENTO, MARGEM], "ponto": Vector2(2304, 1290), "eixo": Vector2.RIGHT, "raio": 91.0, "regra": &"sentinela", "campo_aberto": true},
	{"setores": [CRUZAMENTO, TRILHA], "ponto": Vector2(2176, 1536), "eixo": Vector2.DOWN, "raio": 78.0, "regra": &"sentinela", "campo_aberto": true},
	{"setores": [MARGEM, TRILHA], "ponto": Vector2(2528, 1536), "eixo": Vector2.DOWN, "raio": 0.0, "alcance": 112.0, "regra": &"sentinela", "campo_aberto": true},
	{"setores": [ABRIGO, MARGEM], "ponto": Vector2(3369, 768), "eixo": Vector2.DOWN, "raio": 64.0, "regra": &"abrigo", "campo_aberto": true},
	{"setores": [CAMINHO_DO_ABRIGO, ABRIGO], "ponto": Vector2(2304, 600), "eixo": Vector2.RIGHT, "raio": 80.0, "campo_aberto": true},
	{"setores": [CAMINHO_DO_ABRIGO, CRUZAMENTO], "ponto": Vector2(2016, 1024), "eixo": Vector2.DOWN, "raio": 79.0, "regra": &"abrigo", "campo_aberto": true},
]

# Os caminhos usam a mesma geometria dos dois lados de cada divisa.
const CAMINHOS := [
	{"pontos": [Vector2(768, 1024), Vector2(768, 1054), Vector2(774, 1137), Vector2(766, 1212), CRUZ], "largura": 111.0, "tipo": &"pedra"},
	{"pontos": [Vector2(-410, 1352), Vector2(-280, 1290), Vector2(245, 1248), Vector2(534, 1266), CRUZ, Vector2(1040, 1280), Vector2(1350, 1340), Vector2(1650, 1325), Vector2(1936, 1290), Vector2(2140, 1313), Vector2(2304, 1290), Vector2(2401, 1290)], "largura": 97.0, "tipo": &"pedra"},
	{"pontos": [CRUZ, Vector2(768, 1780), Vector2(834, 2020), Vector2(1056, 2163), Vector2(1550, 2163)], "largura": 126.0, "tipo": &"terra"},
	{"pontos": [Vector2(834, 2020), Vector2(792, 2140), Vector2(768, 2250), ACESSO_FLORESTA], "largura": 88.0, "tipo": &"terra"},
	{"pontos": [Vector2(768, 1780), Vector2(660, 1810), CLAREIRA_VALE, Vector2(640, 1950), Vector2(834, 2020)], "largura": 54.0, "tipo": &"terra"},
	{"pontos": [Vector2(1936, 1290), Vector2(2150, 1408), Vector2(2176, 1536), Vector2(2190, 1690), Vector2(2450, 1727), TRILHA_ORIGEM + Vector2(1133, 367)], "largura": 72.0, "tipo": &"terra"},
	{"pontos": [Vector2(2016, 1290), Vector2(2016, 900), Vector2(2110, 600), Vector2(2710, 600), Vector2(3120, 600), Vector2(3306, 621), Vector2(3369, 768), MARGEM_ORIGEM + Vector2(1065, 220)], "largura": 76.0, "tipo": &"terra"},
	{"pontos": [Vector2(2304, 1290), MARGEM_ORIGEM + Vector2(312, 521), MARGEM_ORIGEM + Vector2(383, 460), MARGEM_ORIGEM + Vector2(383, 216), MARGEM_ORIGEM + Vector2(520, 216)], "largura": 70.0, "tipo": &"terra"},
	{"pontos": [MARGEM_ORIGEM + Vector2(650, 216), MARGEM_ORIGEM + Vector2(1065, 216)], "largura": 70.0, "tipo": &"terra"},
	{"pontos": [MARGEM_ORIGEM + Vector2(312, 521), MARGEM_ORIGEM + Vector2(518, 516)], "largura": 52.0, "tipo": &"terra"},
	{"pontos": [MARGEM_ORIGEM + Vector2(650, 516), MARGEM_ORIGEM + Vector2(842, 516), MARGEM_ORIGEM + Vector2(906, 412), MARGEM_ORIGEM + Vector2(906, 216)], "largura": 52.0, "tipo": &"terra"},
	{"pontos": [TRILHA_ORIGEM + Vector2(0, 627), TRILHA_ORIGEM + Vector2(581, 628), TRILHA_ORIGEM + Vector2(725, 549), TRILHA_ORIGEM + Vector2(803, 421), TRILHA_ORIGEM + Vector2(1042, 398), TRILHA_ORIGEM + Vector2(1197, 367)], "largura": 116.0, "tipo": &"terra"},
	{"pontos": [TRILHA_ORIGEM + Vector2(322, 627), TRILHA_ORIGEM + Vector2(399, 684), TRILHA_ORIGEM + Vector2(463, 716)], "largura": 55.0, "tipo": &"terra"},
	{"pontos": [TRILHA_ORIGEM + Vector2(1042, 398), TRILHA_ORIGEM + Vector2(1072, 494), TRILHA_ORIGEM + Vector2(1162, 579)], "largura": 59.0, "tipo": &"terra"},
]


static func setor_em(ponto: Vector2) -> StringName:
	for id: StringName in SETORES:
		if SETORES[id].limites.has_point(ponto):
			return id
	return &""


static func posicao_antiga(area: int, marcador: int) -> Vector2:
	match area:
		FORA:
			return Vector2(769, 882) if marcador == 2 else VARANDA
		VALE:
			return TRILHA_ORIGEM + (Vector2(1092, 579) if marcador == 3 else Vector2(151, 627))
		LESTE:
			return MARGEM_ORIGEM + Vector2(149, 521)
	return Vector2.ZERO


static func origem_antiga(area: int) -> Vector2:
	match area:
		VALE:
			return TRILHA_ORIGEM
		LESTE:
			return MARGEM_ORIGEM
	return Vector2.ZERO


static func aviso_do_vale(ponto: Vector2) -> String:
	for marco: Dictionary in MARCOS_VALE:
		if ponto.distance_to(marco.ponto) <= 72.0:
			return marco.texto
	return ""
