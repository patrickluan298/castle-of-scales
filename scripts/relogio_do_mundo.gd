extends RefCounted

enum Fase { AMANHECER, DIA, ENTARDECER, NOITE }
enum Regiao { VALE, MARGEM_LESTE }
enum Vau { BAIXO, SUBINDO, ALAGADO }

const SEGUNDOS_DIA := 86_400
const HORA_INICIAL := 8 * 3600
const VELOCIDADE := 180.0
const INICIO_CHUVA := 10 * 3600
const FIM_CHUVA := 12 * 3600
const TRANSICAO_CHUVA := 12 * 60
const FUSOS := {Regiao.VALE: 0, Regiao.MARGEM_LESTE: 3600}
const AVISO_CHEIA := 11 * 3600 + 15 * 60
const INICIO_CHEIA := 11 * 3600 + 30 * 60
const FIM_CHEIA := 14 * 3600

const NOMES_FASES := {
	Fase.AMANHECER: "Amanhecer",
	Fase.DIA: "Dia",
	Fase.ENTARDECER: "Entardecer",
	Fase.NOITE: "Noite",
}

var segundos := HORA_INICIAL
var _fracao := 0.0
var _luz := Gradient.new()


func _init() -> void:
	_luz.offsets = PackedFloat32Array([0.0, 5.0 / 24, 6.0 / 24, 7.0 / 24, 17.0 / 24, 18.0 / 24, 19.0 / 24, 1.0])
	_luz.colors = PackedColorArray([
		Color("#71809f"), Color("#71809f"), Color("#d1ad99"), Color.WHITE,
		Color.WHITE, Color("#e1ae8e"), Color("#71809f"), Color("#71809f")
	])


func avancar(delta: float) -> void:
	_fracao += delta * VELOCIDADE
	var inteiros := floori(_fracao)
	segundos = (segundos + inteiros) % SEGUNDOS_DIA
	_fracao -= inteiros


func segundos_locais(regiao: Regiao) -> int:
	return posmod(segundos + int(FUSOS[regiao]), SEGUNDOS_DIA)


func fase(regiao := Regiao.VALE) -> Fase:
	var local := segundos_locais(regiao)
	if local < 5 * 3600 or local >= 19 * 3600:
		return Fase.NOITE
	if local < 7 * 3600:
		return Fase.AMANHECER
	if local < 17 * 3600:
		return Fase.DIA
	return Fase.ENTARDECER


func texto_hora(regiao := Regiao.VALE) -> String:
	var local := segundos_locais(regiao)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [local / 3600, (local / 60) % 60]


func texto_fuso(regiao: Regiao) -> String:
	var deslocamento: int = FUSOS[regiao]
	@warning_ignore("integer_division")
	return "%+d h" % (deslocamento / 3600) if deslocamento != 0 else ""


func cor_da_luz(regiao := Regiao.VALE) -> Color:
	return _luz.sample(float(segundos_locais(regiao)) / SEGUNDOS_DIA)


func intensidade_chuva() -> float:
	var local := segundos_locais(Regiao.VALE)
	var desde_inicio := smoothstep(INICIO_CHUVA, INICIO_CHUVA + TRANSICAO_CHUVA, local)
	var ate_fim := 1.0 - smoothstep(FIM_CHUVA - TRANSICAO_CHUVA, FIM_CHUVA, local)
	return desde_inicio * ate_fim


func estado_do_vau() -> Vau:
	var local := segundos_locais(Regiao.MARGEM_LESTE)
	if local >= INICIO_CHEIA and local < FIM_CHEIA:
		return Vau.ALAGADO
	if local >= AVISO_CHEIA and local < INICIO_CHEIA:
		return Vau.SUBINDO
	return Vau.BAIXO
