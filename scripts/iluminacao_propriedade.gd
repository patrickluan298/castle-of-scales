extends Node2D

const Relogio := preload("res://scripts/relogio_do_mundo.gd")

# Posições das lâmpadas na arte existente, em coordenadas da propriedade.
const LANTERNAS := [
	Vector2(102, 74), Vector2(1435, 74),
	Vector2(95, 883), Vector2(676, 913), Vector2(862, 913), Vector2(1441, 883),
	Vector2(703, 565), Vector2(835, 565), Vector2(768, 506),
]

var _luzes: Array[PointLight2D] = []
var _textura: GradientTexture2D


func _ready() -> void:
	var gradiente := Gradient.new()
	gradiente.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradiente.colors = PackedColorArray([Color(1, 0.82, 0.48, 0.85), Color(1, 0.62, 0.22, 0.42), Color(1, 0.48, 0.1, 0)])
	_textura = GradientTexture2D.new()
	_textura.gradient = gradiente
	_textura.width = 160
	_textura.height = 160
	_textura.fill = GradientTexture2D.FILL_RADIAL
	_textura.fill_from = Vector2(0.5, 0.5)
	_textura.fill_to = Vector2(1, 0.5)
	for ponto: Vector2 in LANTERNAS:
		var luz := PointLight2D.new()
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
		luz.enabled = energia > 0.001
		luz.energy = energia * 0.65
