extends Node2D

enum Story { FIND_EGG, HATCHING, FIND_NOTE, COMPLETE }

const Sound := preload("res://scripts/efeitos_sonoros.gd")
const Player := preload("res://scripts/protagonista.gd")
const Prop := preload("res://scripts/objetos.gd")
const Inscription := preload("res://scripts/bilhete.gd")
const HUD := preload("res://scripts/interface.gd")

@onready var player: Player = $Actors/Protagonista
@onready var egg: Prop = $Actors/EggTable
@onready var note: Inscription = $Inscription
@onready var hud: HUD = $Interface/HUD
@onready var egg_range: Area2D = $EggRange
@onready var note_range: Area2D = $NoteRange
@onready var audio: AudioStreamPlayer = $Sound

var _story := Story.FIND_EGG
var _hatch_time := 0.0
var _crack: AudioStreamWAV
var _bell: AudioStreamWAV
var _breath: AudioStreamWAV


func _ready() -> void:
	_crack = Sound.make(Sound.Cue.CRACK)
	_bell = Sound.make(Sound.Cue.BELL)
	_breath = Sound.make(Sound.Cue.BREATH)
	hud.interaction_pressed.connect(_interact)
	hud.set_objective("Examine o ovo", "Mara sumiu. A cheia sobe no vale.\nA ponte continua erguida.")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		_interact()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	player.touch_direction = hud.move_direction
	match _story:
		Story.FIND_EGG:
			hud.set_action("Examinar", egg_range.overlaps_body(player))
		Story.HATCHING:
			_advance_hatch(delta)
		Story.FIND_NOTE:
			hud.set_action("Ler", note_range.overlaps_body(player))


func _interact() -> void:
	match _story:
		Story.FIND_EGG:
			if egg_range.overlaps_body(player):
				_start_hatch()
		Story.FIND_NOTE:
			if note_range.overlaps_body(player):
				_story = Story.COMPLETE
				player.can_move = false
				player.velocity = Vector2.ZERO
				player.look_at_point(note.global_position)
				hud.show_note()


func _start_hatch() -> void:
	_story = Story.HATCHING
	player.can_move = false
	player.velocity = Vector2.ZERO
	player.look_at_point(egg.global_position)
	hud.set_action("", false)
	hud.set_objective("O ovo está rachando", "A casca cede sobre o casaco de Mara.")
	audio.stream = _crack
	audio.play()


func _advance_hatch(delta: float) -> void:
	var previous_time := _hatch_time
	_hatch_time += delta
	egg.hatch_time = _hatch_time
	note.hatch_time = _hatch_time

	if previous_time < 1.15 and _hatch_time >= 1.15:
		hud.set_objective("Brasa", "O sino de alarme assusta o filhote.")
		audio.stream = _bell
		audio.play()
	if previous_time < 1.72 and _hatch_time >= 1.72:
		hud.set_objective("O sopro azul", "A chama de Brasa risca\na fuligem da parede.")
		audio.stream = _breath
		audio.play()
	if _hatch_time >= 2.9:
		_story = Story.FIND_NOTE
		player.can_move = true
		hud.set_objective("Leia o bilhete de Mara", "A letra de Mara apareceu na parede.\nAproxime-se do brilho azul.")
