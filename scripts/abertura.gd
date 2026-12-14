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

enum AcaoRegional { NENHUMA, CHAMAR_BRASA, ILUMINAR_INSCRICAO, ABRIR_PORTAO }

const STRIKE_REACH := 68.0
const STRIKE_ARC_COSINE := 0.58

@export var area := Progresso.Area.CASA

@onready var player: Player = $Actors/Protagonista
@onready var hud: HUD = $Interface/HUD
@onready var door: Area2D = $Door
@onready var return_spawn: Marker2D = $ReturnSpawn
@onready var chest: Chest = get_node_or_null("Actors/Bau")
@onready var infusion_kit: Area2D = get_node_or_null("InfusionKit")
@onready var dummy: Dummy = get_node_or_null("Actors/Boneco")
@onready var dummy_range: Area2D = get_node_or_null("DummyRange")
@onready var trail_gate: Area2D = get_node_or_null("TrailGate")
@onready var lookout: Area2D = get_node_or_null("Lookout")
@onready var shortcut: Area2D = get_node_or_null("Shortcut")
@onready var east_gate: Area2D = get_node_or_null("EastGate")
@onready var shelter_gate: Area2D = get_node_or_null("ShelterGate")
@onready var brasa_meeting: Area2D = get_node_or_null("BrasaMeeting")
@onready var inscription: Area2D = get_node_or_null("Inscription")
@onready var brasa: Brasa = get_node_or_null("Actors/Brasa")
@onready var enemy: Sentinel = get_node_or_null("Actors/Sentinela")
@onready var _occluders := find_children("Ocultacao*", "Polygon2D")
@onready var _paisagem: CanvasItem = $Arte if area == Progresso.Area.TRILHA else $Cenario
@onready var chuva: Chuva = get_node_or_null("Chuva")
@onready var margem: Margem = _paisagem as Margem

var _changing_scene := false
var _abrindo_bau := false
var _test_animations := "--testar-animacoes" in OS.get_cmdline_user_args()
var _segundo_da_luz := -1
var _luz_do_cenario := Color.WHITE


func _ready() -> void:
	var trilha_bloqueada := area == Progresso.Area.TRILHA and Progresso.etapa != Progresso.Etapa.CONCLUIDA
	var margem_bloqueada := area == Progresso.Area.MARGEM_LESTE and not Progresso.trilha_concluida()
	if trilha_bloqueada or margem_bloqueada:
		_change_area.call_deferred(Progresso.CENAS[Progresso.area])
		return
	hud.interaction_pressed.connect(_interact)
	hud.inventory_pressed.connect(_toggle_inventory)
	hud.equip_pressed.connect(_equip)
	hud.infusion_pressed.connect(_use_infusion)
	hud.attack_pressed.connect(_attack)
	hud.dodge_pressed.connect(_dodge)
	hud.fury_pressed.connect(_fury_attack)
	hud.retry_save_pressed.connect(_retry_save)
	hud.painel_bau.fechar_solicitado.connect(_fechar_bau)
	hud.painel_bau.transferencia_solicitada.connect(_transferir_item_do_bau)
	player.strike.connect(_on_strike)
	player.health_changed.connect(_on_health_changed)
	player.death_animation_finished.connect(_return_home)
	Progresso.salvamento_atualizado.connect(_on_save_attempt)
	hud.set_save_state(Progresso.salvamento_pendente, Progresso.aviso_carregamento)
	Progresso.entrar_na_area(area)
	player.health = Progresso.vida
	player.stamina = Progresso.estamina
	player.fury = Progresso.furia
	if Progresso.ponto != Progresso.Ponto.INICIO:
		var spawn := return_spawn
		match Progresso.ponto:
			Progresso.Ponto.VOLTA_DA_TRILHA:
				spawn = $TrailSpawn
			Progresso.Ponto.VOLTA_DA_MARGEM:
				spawn = $EastSpawn
		player.global_position = spawn.global_position
		var facing_target := player.global_position + Vector2.UP
		if area == Progresso.Area.QUINTAL and spawn == return_spawn:
			facing_target = player.global_position + door.global_position.direction_to(player.global_position)
		player.look_at_point(facing_target)
	match area:
		Progresso.Area.CASA:
			hud.set_location("Casa de Kiro")
			infusion_kit.visible = not Progresso.estojo_recolhido
		Progresso.Area.QUINTAL:
			hud.set_location("Arredores da casa")
		Progresso.Area.TRILHA:
			hud.set_location("Trilha do Vale")
			if Progresso.trilha_concluida():
				enemy.queue_free()
			else:
				enemy.player = player
				enemy.defeated.connect(_finish_trail)
				enemy.perfect_dodge.connect(_on_perfect_dodge)
		Progresso.Area.MARGEM_LESTE:
			hud.set_location("Margem Leste")
			_sincronizar_marcos()
	if chest:
		chest.restaurar(Progresso.bau_aberto(area))
	if brasa and Progresso.brasa_recrutado:
		brasa.seguir(player, true)
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.reset_smoothing()
	_sync_progress()
	_sync_combat()
	_atualizar_ambiente()


func _physics_process(delta: float) -> void:
	if not _changing_scene and not _menu_aberto():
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
				action = "Sair da casa" if area == Progresso.Area.CASA else "Voltar ao quintal"
			Progresso.Area.TRILHA:
				action = "Voltar à trilha" if area == Progresso.Area.MARGEM_LESTE else "Entrar na trilha"
			Progresso.Area.MARGEM_LESTE:
				action = "Seguir à Margem Leste"
		hint_key = "E"
		hint = action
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
	elif east_gate and east_gate.overlaps_body(player):
		hint = "Derrote a sentinela para seguir a leste"
	elif trail_gate and trail_gate.overlaps_body(player):
		hint = "Conclua o treino para seguir pela trilha"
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
	if door.overlaps_body(player):
		match area:
			Progresso.Area.QUINTAL:
				return Progresso.Area.CASA
			Progresso.Area.MARGEM_LESTE:
				return Progresso.Area.TRILHA
			_:
				return Progresso.Area.QUINTAL
	if trail_gate and trail_gate.overlaps_body(player) and Progresso.etapa == Progresso.Etapa.CONCLUIDA:
		return Progresso.Area.TRILHA
	if shortcut and shortcut.overlaps_body(player) and Progresso.trilha_concluida():
		return Progresso.Area.CASA
	if east_gate and east_gate.overlaps_body(player) and Progresso.trilha_concluida():
		return Progresso.Area.MARGEM_LESTE
	if shelter_gate and shelter_gate.overlaps_body(player) and Progresso.portao_margem_aberto:
		return Progresso.Area.CASA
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
			hud.show_combat_notice("Brasa agora acompanha Kiro")
		AcaoRegional.ILUMINAR_INSCRICAO:
			if not Progresso.brasa_recrutado:
				hud.show_combat_notice("Brasa pode iluminar a inscrição")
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


func _sincronizar_marcos() -> void:
	if margem:
		margem.atualizar_marcos(Progresso.portao_margem_aberto, Progresso.inscricao_iluminada)


func _change_area(path: String) -> void:
	_changing_scene = true
	if player.health > 0:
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
	if brasa and Progresso.brasa_recrutado:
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
	if _changing_scene or _menu_aberto() or area != Progresso.Area.TRILHA or not Progresso.espada_equipada():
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
			if enemy.take_damage(55 if empowered else 25) and not empowered:
				player.gain_fury(34.0)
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
	var gained := Progresso.concluir_treino()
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
	hud.set_combat(player.health, player.stamina, player.fury, player.ATTACK_COST, player.dodge_cost(), area == Progresso.Area.TRILHA)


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
	var regiao := Relogio.Regiao.MARGEM_LESTE if margem else Relogio.Regiao.VALE
	_luz_do_cenario = relogio.cor_da_luz(regiao)
	var intensidade := 0.0
	if chuva:
		intensidade = relogio.intensidade_chuva()
		chuva.ajustar(intensidade)
		_luz_do_cenario = _luz_do_cenario.lerp(Color("#a8bec1"), intensidade * 0.34)
		if is_instance_valid(enemy):
			enemy.rain = intensidade
	elif area == Progresso.Area.CASA:
		_luz_do_cenario = Color.WHITE.lerp(_luz_do_cenario, 0.43)
	if margem:
		_atualizar_vau(relogio.estado_do_vau())
	_paisagem.modulate = _luz_do_cenario
	hud.set_world_clock(
		relogio.texto_hora(regiao), relogio.NOMES_FASES[relogio.fase(regiao)], intensidade > 0.04, relogio.texto_fuso(regiao)
	)


func _atualizar_vau(estado: Relogio.Vau) -> void:
	var anterior := margem.estado
	if anterior == estado:
		return
	var afastou_kiro := margem.atualizar_vau(estado, player, brasa)
	if afastou_kiro or (anterior != -1 and estado != Relogio.Vau.BAIXO):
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
	if margem:
		var titulo := "Atalho liberado" if Progresso.portao_margem_aberto else "Abra o portão do abrigo"
		var rumo := "Use o portão para voltar à casa." if Progresso.portao_margem_aberto else "Siga até o portão na outra margem."
		hud.set_objective(titulo, rumo + "\n" + margem.aviso_do_vau(), Progresso.portao_margem_aberto, "MARGEM LESTE")
		return
	if area == Progresso.Area.TRILHA:
		if Progresso.trilha_concluida():
			hud.set_objective("Missão concluída", "Siga a leste para a Margem Leste.\nO atalho ao norte volta à casa.", true, "TRILHA DO VALE")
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
