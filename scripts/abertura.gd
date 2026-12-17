extends Node2D

const Player := preload("res://scripts/protagonista.gd")
const HUD := preload("res://scripts/interface.gd")
const Dummy := preload("res://scripts/boneco_de_treino.gd")
const Chest := preload("res://scripts/bau_de_treino.gd")
const Sentinel := preload("res://scripts/sentinela.gd")
const Vision := preload("res://scripts/visao.gd")
const Chuva := preload("res://scripts/chuva.gd")
const Brasa := preload("res://scripts/brasa.gd")
const Margem := preload("res://scripts/margem_leste.gd")
const Relogio := preload("res://scripts/relogio_do_mundo.gd")
const Mundo := preload("res://scripts/mundo_exterior.gd")
const Mapa := preload("res://scripts/mapa_exterior.gd")
const LuzesPropriedade := preload("res://scripts/iluminacao_propriedade.gd")
const InfraMapa := preload("res://scripts/infraestrutura_mapa.gd")

enum AcaoRegional { NENHUMA, CHAMAR_BRASA, ILUMINAR_INSCRICAO, ABRIR_PORTAO }

const STRIKE_REACH := 68.0
const STRIKE_ARC_COSINE := 0.58
const NOMES_AREAS := {
	Progresso.Area.CASA: "Casa de Kiro",
	Progresso.Area.QUINTAL: "Arredores da casa",
	Progresso.Area.TRILHA: "Trilha do Vale",
	Progresso.Area.MARGEM_LESTE: "Margem Leste",
}

@export var area := Progresso.Area.CASA

@onready var player: Player = $Actors/Protagonista
@onready var hud: HUD = $Interface/HUD
@onready var door: Area2D = get_node_or_null("Door")
@onready var descanso: Area2D = get_node_or_null("Descanso")
@onready var fogo_lareira: AnimatedSprite2D = get_node_or_null("FogoDaLareira")
@onready var luz_lareira: PointLight2D = get_node_or_null("LuzDaLareira")
@onready var return_spawn: Marker2D = get_node_or_null("ReturnSpawn")
@onready var chest: Chest = get_node_or_null("Actors/Bau")
@onready var infusion_kit: Area2D = get_node_or_null("InfusionKit")
@onready var dummy: Dummy = get_node_or_null("Actors/Boneco")
@onready var dummy_range: Area2D = get_node_or_null("DummyRange")
@onready var lookout: Area2D = get_node_or_null("Lookout")
@onready var shelter_gate: Area2D = get_node_or_null("ShelterGate")
@onready var brasa_meeting: Area2D = get_node_or_null("BrasaMeeting")
@onready var inscription: Area2D = get_node_or_null("Inscription")
@onready var brasa: Brasa = get_node_or_null("Actors/Brasa")
@onready var enemy: Sentinel = get_node_or_null("Actors/Sentinela")
@onready var _occluders := find_children("Ocultacao*", "Polygon2D")
@onready var _paisagem: CanvasItem = get_node_or_null("Cenario")
@onready var chuva: Chuva = get_node_or_null("Chuva")
@onready var margem: Margem
@onready var mundo: Mundo = get_node_or_null("Setores")
@onready var camera: Camera2D = player.get_node_or_null("Camera2D")
@onready var luz_do_mundo: CanvasModulate = get_node_or_null("LuzDoMundo")

var _changing_scene := false
var _abrindo_bau := false
var _test_animations := "--testar-animacoes" in OS.get_cmdline_user_args()
var _segundo_da_luz := -1
var _luz_do_cenario := Color.WHITE
var _setor_atual: StringName


func _ready() -> void:
	hud.interaction_pressed.connect(_interact)
	hud.inventory_pressed.connect(_toggle_inventory)
	hud.equip_pressed.connect(_equip)
	hud.infusion_pressed.connect(_use_infusion)
	hud.attack_pressed.connect(_attack)
	hud.dodge_pressed.connect(_dodge)
	hud.fury_pressed.connect(_fury_attack)
	hud.brasa_pressed.connect(_comandar_brasa)
	hud.retry_save_pressed.connect(_retry_save)
	hud.painel_bau.fechar_solicitado.connect(_fechar_bau)
	hud.painel_bau.transferencia_solicitada.connect(_transferir_item_do_bau)
	player.strike.connect(_on_strike)
	player.health_changed.connect(_on_health_changed)
	player.death_animation_finished.connect(_return_home)
	Progresso.salvamento_atualizado.connect(_on_save_attempt)
	hud.set_save_state(Progresso.salvamento_pendente, Progresso.aviso_carregamento)
	player.health = Progresso.vida
	player.stamina = Progresso.estamina
	player.fury = Progresso.furia
	if mundo:
		_iniciar_exterior()
	else:
		Progresso.entrar_na_area(area)
		if Progresso.ponto != Progresso.Ponto.INICIO:
			player.global_position = return_spawn.global_position
			player.look_at_point(player.global_position + Vector2.UP)
		infusion_kit.visible = not Progresso.estojo_recolhido
		chest.restaurar(Progresso.bau_aberto(area))
	hud.set_location(NOMES_AREAS[area])
	_configurar_brasa()
	_sync_progress()
	_sync_combat()
	_atualizar_ambiente()


func _iniciar_exterior() -> void:
	area = Progresso.area if Progresso.area != Progresso.Area.CASA else Progresso.Area.QUINTAL
	var salvo := Progresso.posicao_exterior
	var id := Mapa.setor_em(salvo)
	if salvo == Vector2.ZERO or id == &"" or Mapa.SETORES[id].area != area:
		salvo = Mapa.posicao_antiga(area, Progresso.ponto)
	player.global_position = salvo
	var saiu_de_casa := Progresso.area == Progresso.Area.CASA
	player.look_at_point(salvo + (Vector2.DOWN if saiu_de_casa else Vector2.UP))
	camera.reset_smoothing()
	mundo.setor_montado.connect(_ao_montar_setor)
	mundo.setor_desmontando.connect(_ao_desmontar_setor)
	mundo.iniciar($Actors, salvo, camera)
	_validar_posicao_inicial()
	_setor_atual = Mapa.setor_em(player.global_position)
	Progresso.entrar_na_area(area, player.global_position)
	camera.reset_smoothing()


func _validar_posicao_inicial() -> void:
	var salvo := player.global_position
	var local := salvo - Mapa.MARGEM_ORIGEM
	var cheio := Progresso.relogio.estado_do_vau() == Relogio.Vau.ALAGADO
	if area == Progresso.Area.MARGEM_LESTE and cheio and Margem.FAIXA_VAU.has_point(local):
		salvo = Mapa.MARGEM_ORIGEM + Margem.ponto_seco(local)
	if _posicao_livre(salvo):
		player.global_position = salvo
		return
	for raio in [20.0, 36.0, 58.0, 86.0, 126.0]:
		for direcao in 16:
			var ponto := salvo + Vector2.RIGHT.rotated(direcao * TAU / 16.0) * float(raio)
			var setor := Mapa.setor_em(ponto)
			if setor != &"" and Mapa.SETORES[setor].area == area and _posicao_livre(ponto):
				player.global_position = ponto
				return
	player.global_position = Mapa.posicao_antiga(area, Progresso.ponto)
	mundo.preparar_posicao(player.global_position, camera)


func _posicao_livre(ponto: Vector2) -> bool:
	if area == Progresso.Area.MARGEM_LESTE and Progresso.relogio.estado_do_vau() == Relogio.Vau.ALAGADO \
		and Margem.FAIXA_VAU.has_point(ponto - Mapa.MARGEM_ORIGEM):
		return false
	var forma := player.get_node("CollisionShape2D") as CollisionShape2D
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma.shape
	consulta.transform = Transform2D(0.0, ponto + forma.position)
	consulta.collision_mask = player.collision_mask
	return get_world_2d().direct_space_state.intersect_shape(consulta, 1).is_empty()


func _ao_montar_setor(id: StringName) -> void:
	match id:
		Mapa.QUINTAL:
			door = mundo.obter(id, "Door")
			return_spawn = mundo.obter(id, "ReturnSpawn")
			chest = mundo.obter(id, "Actors/Bau")
			chest.restaurar(Progresso.bau_aberto(Progresso.Area.QUINTAL))
			dummy = mundo.obter(id, "Actors/Boneco")
			dummy_range = mundo.obter(id, "DummyRange")
		Mapa.TRILHA:
			lookout = mundo.obter(id, "Lookout")
			brasa_meeting = mundo.obter(id, "BrasaMeeting")
			enemy = mundo.obter(id, "Actors/Sentinela")
			if Progresso.trilha_concluida():
				enemy.queue_free()
				enemy = null
			else:
				enemy.player = player
				enemy.set_physics_process(not hud.inventory_open)
				enemy.limites_da_guarda = Mapa.SETORES[Mapa.TRILHA].limites.grow(96.0)
				enemy.restaurar(Progresso.sentinela)
				enemy.defeated.connect(_finish_trail)
				enemy.perfect_dodge.connect(_on_perfect_dodge)
		Mapa.MARGEM:
			margem = mundo.obter(id, "Cenario")
			shelter_gate = mundo.obter(id, "ShelterGate")
			inscription = mundo.obter(id, "Inscription")
			_sincronizar_marcos()
	_segundo_da_luz = -1


func _ao_desmontar_setor(id: StringName) -> void:
	match id:
		Mapa.QUINTAL:
			door = null
			return_spawn = null
			chest = null
			dummy = null
			dummy_range = null
		Mapa.TRILHA:
			_registrar_sentinela()
			enemy = null
			lookout = null
			brasa_meeting = null
		Mapa.MARGEM:
			margem = null
			shelter_gate = null
			inscription = null


func _atualizar_exterior() -> void:
	var posicao := player.global_position
	var proximo := Mapa.setor_em(posicao)
	if proximo != &"" and proximo != _setor_atual:
		_setor_atual = proximo
		area = Mapa.SETORES[proximo].area as Progresso.Area
		Progresso.entrar_na_area(area, posicao, false)
		_segundo_da_luz = -1
		hud.set_location(NOMES_AREAS[area])
		_sync_progress()
	elif proximo != &"":
		Progresso.posicao_exterior = posicao
	var retidos: Array[Vector2] = []
	var seguidor := Vector2.INF
	if brasa.visible and Progresso.brasa_recrutado and Progresso.brasa_area_espera == Progresso.BRASA_SEGUINDO:
		seguidor = brasa.global_position
	if is_instance_valid(enemy) and (enemy.in_combat() or Mapa.setor_em(enemy.global_position) != Mapa.TRILHA):
		retidos.append(Mapa.TRILHA_ORIGEM + Vector2(808, 417))
		retidos.append(enemy.global_position)
	if _menu_aberto() and chest and chest.global_position.distance_to(posicao) < 145.0:
		retidos.append(chest.global_position)
	mundo.atualizar(camera, posicao, player.get_real_velocity(), retidos, seguidor)
	_sincronizar_comando_do_brasa()


func _registrar_sentinela() -> void:
	if is_instance_valid(enemy) and not Progresso.trilha_concluida():
		Progresso.sentinela = enemy.estado_para_salvar()


func _physics_process(delta: float) -> void:
	if not _changing_scene and player.health > 0:
		if mundo:
			_registrar_sentinela()
			_atualizar_exterior()
		if not _menu_aberto():
			Progresso.avancar_relogio(delta)
	_atualizar_ambiente()
	player.touch_direction = hud.move_direction
	_sync_combat()
	_update_occluders()
	if _changing_scene or _menu_aberto():
		return
	if player.is_in_reaction():
		hud.set_context_action("", "", "")
		return
	var action := ""
	var hint_key := ""
	var hint := ""
	var destination := _exit_in_range()
	var regional := _acao_regional()
	if destination != -1:
		match destination:
			Progresso.Area.CASA:
				action = "Voltar para casa"
			Progresso.Area.QUINTAL:
				action = "Sair da casa"
		hint_key = "E"
		hint = action
	elif _pode_descansar():
		action = "Descansar"
		hint_key = "E"
		hint = "Recuperar vida na cama"
	elif regional != AcaoRegional.NENHUMA:
		match regional:
			AcaoRegional.CHAMAR_BRASA:
				action = "Chamar Brasa"
			AcaoRegional.ILUMINAR_INSCRICAO:
				action = "Iluminar inscrição"
			AcaoRegional.ABRIR_PORTAO:
				action = "Abrir portão do abrigo"
		hint_key = "E"
		hint = action
	elif mundo and not mundo.aviso_em(player.global_position).is_empty():
		hint = mundo.aviso_em(player.global_position)
	elif lookout and lookout.overlaps_body(player) and not Progresso.desvio_descoberto:
		action = "Examinar o marco"
		hint_key = "E"
		hint = action
	elif chest and chest.alcance.overlaps_body(player):
		if not chest.visual.is_playing():
			action = "Ver conteúdo do baú" if chest.opened else "Abrir baú"
			hint_key = "E"
			hint = action
	elif infusion_kit and infusion_kit.overlaps_body(player) and not Progresso.estojo_recolhido:
		action = "Recolher poções de cura"
		hint_key = "E"
		hint = action
	elif mundo and mundo.recurso_proximo(player.global_position):
		var recurso = mundo.recurso_proximo(player.global_position)
		action = "Recolher " + Progresso.Inventario.nome(recurso.item)
		hint_key = "E"
		hint = action
	elif mundo and not Mapa.aviso_do_vale(player.global_position).is_empty():
		hint = Mapa.aviso_do_vale(player.global_position)
	elif Progresso.etapa in [Progresso.Etapa.EQUIPAR, Progresso.Etapa.TREINAR] \
		and Progresso.tem_espada() and not Progresso.espada_equipada():
		hint_key = "I"
		hint = "Abra o inventário"
	elif dummy_range and dummy_range.overlaps_body(player) and Progresso.etapa == Progresso.Etapa.TREINAR:
		hint_key = "F"
		hint = "Vire-se para o boneco e ataque"
	elif Progresso.etapa == Progresso.Etapa.SAIR:
		hint_key = "WASD / setas"
		hint = "Mover"
	hud.set_context_action(action, hint_key, hint)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		_interact()
	elif event.is_action_pressed(&"inventory") or (hud.inventory_open and event.is_action_pressed(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		_toggle_inventory()
	elif event.is_action_pressed(&"attack", false):
		get_viewport().set_input_as_handled()
		_attack()
	elif event.is_action_pressed(&"dodge", false):
		get_viewport().set_input_as_handled()
		_dodge()
	elif event.is_action_pressed(&"fury", false):
		get_viewport().set_input_as_handled()
		_fury_attack()
	elif event.is_action_pressed(&"command_brasa", false):
		get_viewport().set_input_as_handled()
		_comandar_brasa()
	elif Progresso.salvamento_pendente and event.is_action_pressed(&"retry_save", false):
		get_viewport().set_input_as_handled()
		_retry_save()
	elif hud.inventory_open and event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_equip()
	elif hud.inventory_open and event.is_action_pressed(&"use_infusion", false):
		get_viewport().set_input_as_handled()
		_use_infusion()
	elif _test_animations and event is InputEventKey and event.pressed and not event.echo:
		_test_animation_key(event.physical_keycode)


func _test_animation_key(key: Key) -> void:
	if _changing_scene or _menu_aberto() or key not in [KEY_J, KEY_K, KEY_R]:
		return
	get_viewport().set_input_as_handled()
	match key:
		KEY_J:
			player.react_to_hit()
		KEY_K:
			player.die()
		KEY_R:
			_change_area(scene_file_path)


func _interact() -> void:
	if _changing_scene or _menu_aberto() or player.is_in_reaction() or player.is_dodging():
		return
	var destination := _exit_in_range()
	var regional := _acao_regional()
	if destination != -1:
		_change_area(Progresso.CENAS[destination])
	elif _pode_descansar():
		var cura := player.MAX_HEALTH - player.health
		if Progresso.descansar_em_casa():
			player.health = Progresso.vida
			hud.show_combat_notice("Descanso · +%d de vida" % cura)
			_sync_combat()
		else:
			hud.show_combat_notice("Não foi possível salvar o descanso")
	elif regional != AcaoRegional.NENHUMA:
		_interagir_na_regiao(regional)
	elif lookout and lookout.overlaps_body(player) and not Progresso.desvio_descoberto:
		Progresso.descobrir_desvio()
		hud.show_combat_notice("Mirante descoberto")
		_sync_progress()
	elif chest and chest.alcance.overlaps_body(player):
		_abrir_bau()
	elif infusion_kit and infusion_kit.overlaps_body(player) and Progresso.recolher_infusoes():
		infusion_kit.hide()
		hud.show_combat_notice("+%d poções de cura" % Progresso.DOSES_DO_ESTOJO)
		_sync_progress()
	elif mundo:
		var recurso = mundo.recurso_proximo(player.global_position)
		if recurso:
			match recurso.recolher():
				Progresso.Transferencia.OK:
					hud.show_combat_notice("+1 " + Progresso.Inventario.nome(recurso.item))
				Progresso.Transferencia.DESTINO_CHEIO:
					hud.show_combat_notice("Inventário cheio")
				Progresso.Transferencia.FALHA_AO_SALVAR:
					hud.show_combat_notice("Falha ao salvar coleta")


func _pode_descansar() -> bool:
	return not mundo and area == Progresso.Area.CASA and is_instance_valid(descanso) \
		and player.health > 0 and player.health < player.MAX_HEALTH and descanso.overlaps_body(player)


func _menu_aberto() -> bool:
	return _abrindo_bau or hud.inventory_open or hud.painel_bau.visible


func _abrir_bau() -> void:
	if chest.visual.is_playing() or (not chest.opened and not chest.alternar()):
		return
	_abrindo_bau = true
	player.can_move = false
	if chest.visual.is_playing():
		Progresso.registrar_bau(area, true)
		await chest.visual.animation_finished
	hud.abrir_bau(Progresso.itens_do_bau(area), Progresso.itens_de_kiro(), Progresso.espada_equipada())
	_abrindo_bau = false
	if Progresso.salvamento_pendente:
		hud.painel_bau.avisar("Falha ao salvar a abertura do baú")


func _fechar_bau() -> void:
	if not hud.painel_bau.visible:
		return
	hud.fechar_bau()
	player.can_move = true
	if chest.alternar():
		Progresso.registrar_bau(area, false)


func _transferir_item_do_bau(pegar: bool, indice: int) -> void:
	if not hud.painel_bau.visible:
		return
	match Progresso.transferir_item(area, pegar, indice):
		Progresso.Transferencia.OK:
			hud.painel_bau.atualizar_itens(Progresso.itens_do_bau(area), Progresso.itens_de_kiro(), Progresso.espada_equipada())
			hud.painel_bau.avisar("")
			_sync_progress()
		Progresso.Transferencia.DESTINO_CHEIO:
			hud.painel_bau.avisar("Inventário cheio" if pegar else "Baú cheio")
		Progresso.Transferencia.FALHA_AO_SALVAR:
			hud.painel_bau.avisar("Falha ao salvar. Tente a transferência de novo.")


func _exit_in_range() -> int:
	if door and door.overlaps_body(player):
		return Progresso.Area.CASA if mundo else Progresso.Area.QUINTAL
	return -1

func _acao_regional() -> AcaoRegional:
	if brasa_meeting and not Progresso.brasa_recrutado and brasa_meeting.overlaps_body(player):
		return AcaoRegional.CHAMAR_BRASA
	if inscription and not Progresso.inscricao_iluminada and inscription.overlaps_body(player):
		return AcaoRegional.ILUMINAR_INSCRICAO
	if shelter_gate and not Progresso.portao_margem_aberto and shelter_gate.overlaps_body(player):
		return AcaoRegional.ABRIR_PORTAO
	return AcaoRegional.NENHUMA


func _interagir_na_regiao(acao: AcaoRegional) -> void:
	match acao:
		AcaoRegional.CHAMAR_BRASA:
			Progresso.recrutar_brasa()
			brasa.seguir(player)
			_sincronizar_comando_do_brasa()
			hud.show_combat_notice("Brasa agora acompanha Kiro")
		AcaoRegional.ILUMINAR_INSCRICAO:
			if not Progresso.brasa_recrutado:
				hud.show_combat_notice("Brasa pode iluminar a inscrição")
				return
			if not brasa.visible:
				hud.show_combat_notice("Traga Brasa até a inscrição")
				return
			if brasa.global_position.distance_to(inscription.global_position) > 135.0:
				hud.show_combat_notice("Espere Brasa se aproximar")
				return
			brasa.iluminar(inscription.global_position)
			Progresso.iluminar_inscricao()
			hud.show_combat_notice("Inscrição revelada · Ponte dos Vigias")
		AcaoRegional.ABRIR_PORTAO:
			Progresso.abrir_portao_margem()
			hud.show_combat_notice("Atalho para casa liberado")
	_sincronizar_marcos()
	_sync_progress()


func _configurar_brasa() -> void:
	if mundo and not Progresso.brasa_recrutado:
		brasa.reposicionar(Mapa.TRILHA_ORIGEM + Vector2(564, 699))
		brasa.show()
	if brasa and Progresso.brasa_recrutado:
		if Progresso.brasa_area_espera == Progresso.BRASA_SEGUINDO:
			var lado := Vector2(-35, -25) if area == Progresso.Area.CASA else Vector2(-35, 25)
			brasa.chegar_com(player, lado)
		elif Progresso.brasa_area_espera == area or (mundo and Progresso.brasa_area_espera != Progresso.Area.CASA):
			brasa.reposicionar(Progresso.brasa_posicao_espera)
			brasa.esperar()
	_sincronizar_comando_do_brasa()


func _comandar_brasa() -> void:
	if _changing_scene or _menu_aberto() or player.is_in_reaction() or not _brasa_disponivel():
		return
	if Progresso.brasa_area_espera == Progresso.BRASA_SEGUINDO:
		brasa.esperar()
		var setor: StringName = Mapa.setor_em(brasa.global_position) if mundo else &""
		var local: int = Mapa.SETORES[setor].area if setor != &"" else area
		Progresso.mandar_brasa_esperar(brasa.global_position, local)
	else:
		brasa.seguir(player)
		Progresso.mandar_brasa_seguir()
	_sincronizar_comando_do_brasa()


func _brasa_disponivel() -> bool:
	return Progresso.brasa_recrutado and brasa and brasa.visible and (
		Progresso.brasa_area_espera in [Progresso.BRASA_SEGUINDO, area]
		or brasa.global_position.distance_squared_to(player.global_position) < 145.0 * 145.0
	)


func _sincronizar_comando_do_brasa() -> void:
	if not Progresso.brasa_recrutado:
		hud.set_brasa_command("", false)
	elif not _brasa_disponivel():
		hud.set_brasa_command("Brasa espera · %s" % NOMES_AREAS[Progresso.brasa_area_espera], false)
	else:
		var seguindo := Progresso.brasa_area_espera == Progresso.BRASA_SEGUINDO
		hud.set_brasa_command("Brasa · Esperar" if seguindo else "Brasa · Seguir", true)

func _sincronizar_marcos() -> void:
	if mundo:
		mundo.atualizar_passagens()
	if margem:
		margem.atualizar_marcos(Progresso.portao_margem_aberto, Progresso.inscricao_iluminada)


func _change_area(path: String) -> void:
	_changing_scene = true
	if player.health > 0:
		_registrar_sentinela()
		Progresso.estamina = player.stamina
		Progresso.furia = player.fury
	player.can_move = false
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		_changing_scene = false
		player.can_move = true
		push_error("Não foi possível abrir a área vizinha: %s" % error_string(error))


func _toggle_inventory() -> void:
	if _changing_scene or _abrindo_bau or hud.painel_bau.visible or player.is_dodging() \
		or (player.is_in_reaction() and not hud.inventory_open):
		return
	hud.set_inventory_open(not hud.inventory_open)
	player.can_move = not hud.inventory_open
	if is_instance_valid(enemy):
		enemy.set_physics_process(not hud.inventory_open)
	if brasa and brasa.visible:
		brasa.set_physics_process(not hud.inventory_open)


func _equip() -> void:
	if hud.inventory_open:
		Progresso.equipar_espada()
		_sync_progress()


func _use_infusion() -> void:
	if not hud.inventory_open or _changing_scene or player.is_in_reaction():
		return
	var healed := Progresso.usar_infusao()
	if healed == 0:
		hud.show_combat_notice("Vida cheia" if Progresso.infusoes > 0 else "Sem poções de cura")
		return
	player.health = Progresso.vida
	hud.show_combat_notice("+%d de vida" % healed)
	_sync_progress()
	_sync_combat()


func _attack() -> void:
	if not _changing_scene and not _menu_aberto() and Progresso.espada_equipada():
		if player.stamina < player.ATTACK_COST:
			hud.show_combat_notice("Estamina insuficiente para atacar")
			return
		player.touch_direction = hud.move_direction
		player.start_attack()


func _dodge() -> void:
	if _changing_scene or _menu_aberto() or player.is_in_reaction():
		return
	if player.stamina < player.dodge_cost():
		hud.show_combat_notice("Estamina insuficiente para esquivar")
		return
	player.touch_direction = hud.move_direction
	player.start_dodge()


func _fury_attack() -> void:
	if _changing_scene or _menu_aberto() or (area != Progresso.Area.TRILHA and not player.in_combat) \
		or not Progresso.espada_equipada():
		return
	if player.fury < player.MAX_FURY:
		hud.show_combat_notice("Fúria ainda indisponível")
		return
	player.touch_direction = hud.move_direction
	player.start_attack(true)


func _on_strike(direction: Vector2, empowered: bool) -> void:
	var origin := player.global_position + Vector2(0, -5)
	if is_instance_valid(enemy) and enemy.state != Sentinel.State.DEFEATED:
		var reach := 100.0 if empowered else STRIKE_REACH
		if Vision.dentro_do_arco(origin, enemy.target_point(), direction, reach, STRIKE_ARC_COSINE) \
			and Vision.entre_pontos(get_world_2d(), origin, enemy.target_point()):
			if enemy.take_damage(55 if empowered else 25):
				if not empowered:
					player.gain_fury(34.0)
				_registrar_sentinela()
				Progresso.salvar(false)
				return
	if not dummy:
		return
	var target := dummy.global_position + Vector2(0, -8)
	if not Vision.dentro_do_arco(origin, target, direction, STRIKE_REACH, STRIKE_ARC_COSINE):
		return
	var query := PhysicsRayQueryParameters2D.create(origin, target, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.get("collider") != dummy:
		return
	dummy.react_to_hit(direction)
	var gained := Progresso.registrar_golpe_no_boneco()
	if gained > 0:
		_sync_progress()
		hud.show_xp_reward(gained)


func _on_health_changed(remaining: int) -> void:
	var lost := Progresso.vida - remaining
	Progresso.registrar_vida(remaining)
	hud.show_combat_notice("Voltando para casa…" if remaining == 0 else "−%d de vida" % lost)


func _return_home() -> void:
	_change_area(Progresso.CENAS[Progresso.Area.CASA])


func _on_perfect_dodge() -> void:
	hud.show_combat_notice("Esquiva perfeita · +40 de fúria")


func _finish_trail() -> void:
	Progresso.sentinela = {}
	var previous_level := Progresso.nivel()
	var gained := Progresso.concluir_trilha()
	if gained > 0:
		_sync_progress()
		hud.show_xp_reward(gained)
		var reward := "Esquiva aprimorada · menos estamina"
		if Progresso.nivel() > previous_level:
			reward = "Nível %d · Esquiva aprimorada" % Progresso.nivel()
		hud.show_combat_notice(reward)


func _sync_combat() -> void:
	player.in_combat = is_instance_valid(enemy) and enemy.in_combat()
	hud.set_combat(player.health, player.stamina, player.fury, player.ATTACK_COST, player.dodge_cost(), area == Progresso.Area.TRILHA or player.in_combat)


func _update_occluders() -> void:
	for cover: Polygon2D in _occluders:
		var covered := player.global_position.y < cover.global_position.y and (
			Geometry2D.is_point_in_polygon(cover.to_local(player.global_position + Vector2(0, -32)), cover.polygon)
			or Geometry2D.is_point_in_polygon(cover.to_local(player.global_position + Vector2(0, -6)), cover.polygon)
		)
		var luz := _luz_do_cenario
		luz.a = 0.40 if covered else 1.0
		cover.modulate = luz


func _atualizar_ambiente() -> void:
	var relogio := Progresso.relogio
	if _segundo_da_luz == relogio.segundos:
		return
	_segundo_da_luz = relogio.segundos
	var regiao := Relogio.Regiao.MARGEM_LESTE if area == Progresso.Area.MARGEM_LESTE else Relogio.Regiao.VALE
	_luz_do_cenario = relogio.cor_da_luz(regiao)
	var chuva_no_vale := relogio.intensidade_chuva()
	var intensidade := chuva_no_vale * _exposicao_a_chuva() if mundo else 0.0
	if mundo:
		var luzes := mundo.obter(Mapa.QUINTAL, "IluminacaoDaPropriedade") as LuzesPropriedade
		if luzes:
			luzes.atualizar(relogio.segundos_locais(Relogio.Regiao.VALE))
		var ambiente := InfraMapa.ambiente_em(player.global_position, Mapa.SETORES)
		intensidade *= float(ambiente.chuva)
		chuva.ajustar(intensidade)
		var luz_base := relogio.cor_da_luz(Relogio.Regiao.VALE).lerp(Color("#a8bec1"), intensidade * 0.34)
		luz_do_mundo.color = luz_base.lerp(ambiente.luz, ambiente.mistura)
		if is_instance_valid(enemy):
			enemy.rain = chuva_no_vale
		if margem:
			_atualizar_vau(relogio.estado_do_vau())
	else:
		_luz_do_cenario = Color.WHITE.lerp(_luz_do_cenario, 0.43)
		_paisagem.modulate = _luz_do_cenario
		var energia := LuzesPropriedade.intensidade(relogio.segundos_locais(Relogio.Regiao.VALE))
		if fogo_lareira:
			fogo_lareira.visible = energia > 0.001
			if fogo_lareira.visible and not fogo_lareira.is_playing():
				fogo_lareira.play(&"acesa")
			elif not fogo_lareira.visible and fogo_lareira.is_playing():
				fogo_lareira.stop()
		if luz_lareira:
			luz_lareira.enabled = energia > 0.001
			luz_lareira.energy = energia * 0.46
	hud.set_world_clock(
		relogio.texto_hora(regiao), relogio.NOMES_FASES[relogio.fase(regiao)], intensidade > 0.04, relogio.texto_fuso(regiao)
	)


func _exposicao_a_chuva() -> float:
	var limites: Rect2 = Mapa.SETORES[Mapa.TRILHA].limites
	var ponto := player.global_position
	var da_entrada := ponto - limites.position
	var da_saida := limites.end - ponto
	var distancia := minf(minf(da_entrada.x, da_entrada.y), minf(da_saida.x, da_saida.y))
	return smoothstep(0.0, 120.0, distancia)


func _atualizar_vau(estado: Relogio.Vau) -> void:
	var anterior := margem.estado
	if anterior == estado:
		return
	var companheiro := brasa if brasa and brasa.visible else null
	var afastou_kiro := margem.atualizar_vau(estado, player, companheiro)
	if companheiro and Progresso.brasa_area_espera == Progresso.Area.MARGEM_LESTE \
		and companheiro.global_position != Progresso.brasa_posicao_espera:
		Progresso.mandar_brasa_esperar(companheiro.global_position, Progresso.Area.MARGEM_LESTE)
	if afastou_kiro:
		Progresso.posicao_exterior = player.global_position
	if afastou_kiro or (area == Progresso.Area.MARGEM_LESTE and anterior != -1 and estado != Relogio.Vau.BAIXO):
		hud.show_combat_notice(margem.aviso_do_vau())
	_sync_progress()


func _on_save_attempt(mostrar_confirmacao: bool) -> void:
	hud.set_save_state(Progresso.salvamento_pendente, Progresso.aviso_carregamento, mostrar_confirmacao)


func _retry_save() -> void:
	if Progresso.salvamento_pendente:
		Progresso.salvar()


func _sync_progress() -> void:
	hud.set_equipment(Progresso.tem_espada(), Progresso.espada_equipada())
	hud.set_infusions(Progresso.infusoes)
	hud.set_progress(Progresso.nivel(), Progresso.xp_no_nivel(), Progresso.XP_POR_NIVEL)
	player.dodge_upgraded = Progresso.trilha_concluida()
	if mundo:
		mundo.atualizar_passagens()
	if area == Progresso.Area.MARGEM_LESTE and margem:
		var titulo := "Atalho liberado" if Progresso.portao_margem_aberto else "Abra o portão do abrigo"
		var rumo := "Siga pelo caminho do abrigo para voltar à casa." if Progresso.portao_margem_aberto else "Siga até o portão na outra margem."
		hud.set_objective(titulo, rumo + "\n" + margem.aviso_do_vau(), Progresso.portao_margem_aberto, "MARGEM LESTE")
		return
	if area == Progresso.Area.TRILHA:
		if Progresso.trilha_concluida():
			hud.set_objective("Missão concluída", "Pegue o atalho ao norte.\nNo cruzamento, siga a leste.", true, "TRILHA DO VALE")
		else:
			var optional := "Mirante descoberto." if Progresso.desvio_descoberto else "Opcional: encontre o mirante ao sul."
			hud.set_objective("Derrote a sentinela", "Siga a trilha até as ruínas.\n" + optional, false, "TRILHA DO VALE")
		return
	match Progresso.etapa:
		Progresso.Etapa.SAIR:
			hud.set_objective("Saia da casa", "A porta fica ao sul.")
		Progresso.Etapa.EXPLORAR:
			hud.set_objective("Explore o quintal", "Siga o caminho até o baú\njunto à pilha de lenha.")
		Progresso.Etapa.EQUIPAR, Progresso.Etapa.TREINAR:
			if not Progresso.tem_espada():
				hud.set_objective("Recupere a espada", "A espada está\n%s." % Progresso.local_da_espada())
			elif not Progresso.espada_equipada():
				hud.set_objective("Equipe a espada", "Abra o inventário e equipe\na espada de treino.")
			else:
				hud.set_objective("Acerte o boneco", "O alvo está na clareira\natrás da casa.")
		Progresso.Etapa.CONCLUIDA:
			var next := "A trilha começa ao sul do quintal." if not Progresso.trilha_concluida() else "Trilha do Vale concluída."
			hud.set_objective("Missão concluída", "Você acertou o boneco de treino.\n" + next, true)
