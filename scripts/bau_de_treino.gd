extends StaticBody2D

const ABERTURA := &"abertura"
const FECHAMENTO := &"fechamento"
const QUADRO_SOM_ABERTURA := 1

var opened := false

@onready var alcance: Area2D = $Alcance
@onready var visual: AnimatedSprite2D = $Visual
@onready var som_abertura: AudioStreamPlayer2D = $SomAbertura
@onready var som_fechamento: AudioStreamPlayer2D = $SomFechamento


func _ready() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		visual.frame_changed.connect(_sincronizar_som)


func restaurar(aberto: bool) -> void:
	opened = aberto
	if not _animacoes_disponiveis():
		push_warning("As animações do baú não carregaram. Reimporte bau-abertura-fechamento.png no Godot.")
		return
	visual.stop()
	visual.animation = ABERTURA
	visual.frame = visual.sprite_frames.get_frame_count(ABERTURA) - 1 if aberto else 0


func alternar() -> bool:
	if visual.is_playing() or not _animacoes_disponiveis():
		return false
	opened = not opened
	visual.play(ABERTURA if opened else FECHAMENTO)
	return true


func _sincronizar_som() -> void:
	if not visual.is_playing():
		return
	if visual.animation == ABERTURA and visual.frame == QUADRO_SOM_ABERTURA:
		som_abertura.play()
	elif visual.animation == FECHAMENTO and visual.frame == visual.sprite_frames.get_frame_count(FECHAMENTO) - 1:
		som_fechamento.play()


func _animacoes_disponiveis() -> bool:
	var quadros := visual.sprite_frames
	return (
		quadros != null
		and quadros.has_animation(ABERTURA) and quadros.get_frame_count(ABERTURA) > 0
		and quadros.has_animation(FECHAMENTO) and quadros.get_frame_count(FECHAMENTO) > 0
	)
