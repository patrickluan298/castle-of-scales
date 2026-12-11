extends Node2D

enum Story { FIND_EGG, HATCHING, FIND_NOTE, COMPLETE }

const Sound := preload("res://scripts/efeitos_sonoros.gd")
const Player := preload("res://scripts/protagonista.gd")
const Companion := preload("res://scripts/brasa.gd")
const Room := preload("res://scripts/cenario.gd")
const Inscription := preload("res://scripts/bilhete.gd")
const HUD := preload("res://scripts/interface.gd")
const HATCH := preload("res://assets/sprites/characters/dragao-bebe/eclosao/eclosao-sudeste.png")
const BREATH := preload("res://assets/sprites/characters/dragao-bebe/ataque-fogo-azul/ataque-fogo-azul-nordeste.png")
const CELL := 64
const BELL_TIME := 1.15
const BREATH_TIME := 1.72
const BREATH_END := 2.68
const BREATH_FRAME_TIME := 0.09
const HATCH_FRAME_STARTS := [0.22, 0.62, 0.95, BELL_TIME, 1.42]

@onready var player: Player = $Actors/Protagonista
@onready var hatchling: Sprite2D = $Actors/EggTable/Brasa
@onready var shell: Sprite2D = $Actors/EggTable/Casca
@onready var brasa: Companion = $Actors/Brasa
@onready var navigation: NavigationRegion2D = $NavigationRegion2D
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
	_bake_navigation()
	_crack = Sound.make(Sound.Cue.CRACK)
	_bell = Sound.make(Sound.Cue.BELL)
	_breath = Sound.make(Sound.Cue.BREATH)
	hud.interaction_pressed.connect(_interact)
	hud.attack_pressed.connect(_attack)
	hud.set_objective("Examine o ovo", "Mara sumiu. A cheia sobe no vale.\nA ponte continua erguida.")


func _bake_navigation() -> void:
	var floor_bounds := Room.FLOOR
	var polygon := NavigationPolygon.new()
	polygon.agent_radius = 12.0
	polygon.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	polygon.parsed_collision_mask = 1
	var floor_outline := PackedVector2Array([
		floor_bounds.position,
		Vector2(floor_bounds.end.x, floor_bounds.position.y),
		floor_bounds.end,
		Vector2(floor_bounds.position.x, floor_bounds.end.y),
	])
	var geometry := NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.parse_source_geometry_data(polygon, geometry, self)
	geometry.add_traversable_outline(floor_outline)
	NavigationServer2D.bake_from_source_geometry_data(polygon, geometry)
	navigation.navigation_polygon = polygon


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		_interact()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"attack"):
		_attack()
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
				_set_player_control(false)
				player.look_at_point(note.global_position)
				hud.show_note()


func _attack() -> void:
	player.touch_direction = hud.move_direction
	player.start_attack()


func _set_player_control(enabled: bool) -> void:
	player.can_move = enabled
	hud.set_attack_enabled(enabled)


func _start_hatch() -> void:
	_story = Story.HATCHING
	_set_player_control(false)
	player.look_at_point(hatchling.global_position)
	hud.set_action("", false)
	hud.set_objective("O ovo está rachando", "A casca cede sobre o casaco de Mara.")
	audio.stream = _crack
	audio.play()


func _advance_hatch(delta: float) -> void:
	var previous_time := _hatch_time
	_hatch_time += delta
	if _hatch_time < BREATH_END:
		_update_hatchling()
	elif previous_time < BREATH_END:
		hatchling.hide()
		shell.show()
		brasa.descend_from_table(hatchling.to_global(Vector2(0, 22)), player)
	note.hatch_time = _hatch_time

	if previous_time < BELL_TIME and _hatch_time >= BELL_TIME:
		hud.set_objective("Brasa", "O sino de alarme assusta o filhote.")
		audio.stream = _bell
		audio.play()
	if previous_time < BREATH_TIME and _hatch_time >= BREATH_TIME:
		hud.set_objective("O sopro azul", "A chama de Brasa risca\na fuligem da parede.")
		audio.stream = _breath
		audio.play()
	if _hatch_time >= 2.9:
		_story = Story.FIND_NOTE
		_set_player_control(true)
		hud.set_objective("Leia o bilhete de Mara", "A letra de Mara apareceu na parede.\nAproxime-se do brilho azul.")


func _update_hatchling() -> void:
	# The blue flame appears on the third frame of the breath strip.
	var breath_start := BREATH_TIME - 2.0 * BREATH_FRAME_TIME
	if _hatch_time >= breath_start:
		var frame := mini(floori((_hatch_time - breath_start) / BREATH_FRAME_TIME), 5)
		hatchling.texture = BREATH
		hatchling.region_rect = Rect2(frame * CELL, 0, CELL, CELL)
		return

	var frame := 0
	for start in HATCH_FRAME_STARTS:
		if _hatch_time < start:
			break
		frame += 1
	hatchling.texture = HATCH
	hatchling.region_rect = Rect2(frame * CELL, 0, CELL, CELL)
