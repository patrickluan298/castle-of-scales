extends Node2D

const Audio := preload("res://scripts/efeitos_sonoros.gd")
const GOTAS := 86
const COR_NEVOA := Color(0.59, 0.69, 0.72, 0.12)

var intensidade := 0.0
var _fase := 0.0
var _origens := PackedVector2Array()
var _segmentos := PackedVector2Array()
var _tem_audio := false

@onready var _som: AudioStreamPlayer = $Som


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 302
	for i in GOTAS:
		_origens.append(Vector2(random.randf(), random.randf()))
	_segmentos.resize(GOTAS * 2)
	_tem_audio = AudioServer.get_driver_name() != "Dummy"
	visible = false
	set_process(false)


func _exit_tree() -> void:
	_som.stop()
	_som.stream = null


func ajustar(valor: float) -> void:
	if intensidade == valor:
		return
	intensidade = valor
	visible = intensidade > 0.0
	set_process(visible)
	if not visible:
		_som.stop()
		return
	_som.volume_db = linear_to_db(intensidade * 0.55)
	if not _tem_audio:
		return
	if _som.stream == null:
		_som.stream = Audio.chuva()
	if not _som.playing:
		_som.play()


func _process(delta: float) -> void:
	_fase = fposmod(_fase + delta, 20.0)
	queue_redraw()


func _draw() -> void:
	if intensidade <= 0.0:
		return
	var tamanho := get_viewport_rect().size
	var para_local := get_global_transform_with_canvas().affine_inverse()
	var nevoa := COR_NEVOA
	nevoa.a *= intensidade
	draw_rect(Rect2(para_local * Vector2.ZERO, para_local.basis_xform(tamanho)), nevoa)
	for i in GOTAS:
		var velocidade := 0.55 + (i % 8) * 0.10
		var u := fposmod(_origens[i].x - _fase * 0.15, 1.0)
		var v := fposmod(_origens[i].y + _fase * velocidade, 1.0)
		var p := Vector2(u, v) * tamanho
		_segmentos[2 * i] = para_local * p
		_segmentos[2 * i + 1] = para_local * (p + Vector2(-4, 9 + i % 5))
	draw_multiline(_segmentos, Color(0.78, 0.89, 0.92, intensidade * 0.27), 1.0, true)
