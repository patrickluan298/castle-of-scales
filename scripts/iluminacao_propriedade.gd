extends Node2D

const Relogio := preload("res://scripts/relogio_do_mundo.gd")
const Fonte := preload("res://scripts/fonte_luminosa.gd")

# Posições das lâmpadas na arte existente, em coordenadas da propriedade.
const LANTERNAS := [
	Vector2(102, 74), Vector2(1435, 74),
	Vector2(95, 883), Vector2(676, 913), Vector2(862, 913), Vector2(1441, 883),
	Vector2(703, 565), Vector2(835, 565), Vector2(768, 506),
]

var _luzes: Array[PointLight2D] = []
var _textura: GradientTexture2D


func _ready() -> void:
	_textura = Fonte.textura_radial()
	for ponto: Vector2 in LANTERNAS:
		var luz := Fonte.new()
		luz.somente_noite = true
		luz.position = ponto
		luz.texture = _textura
		luz.energy = 0.0
		luz.enabled = false
		add_child(luz)
		_luzes.append(luz)
	atualizar(Progresso.relogio.segundos_locais(Relogio.Regiao.VALE))


static func intensidade(segundos: int) -> float:
	var hora := float(posmod(segundos, Relogio.SEGUNDOS_DIA)) / 3600.0
	return 1.0 - smoothstep(5.0, 7.0, hora) + smoothstep(17.0, 19.0, hora)


func atualizar(segundos: int) -> void:
	var energia := intensidade(segundos)
	for luz: PointLight2D in _luzes:
		luz.atualizar(energia)
