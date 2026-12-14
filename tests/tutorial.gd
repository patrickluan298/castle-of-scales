extends SceneTree

const CASA := "res://scenes/casa_de_kiro.tscn"
const QUINTAL := "res://scenes/arredores_de_kiro.tscn"
const TRILHA := "res://scenes/trilha_do_vale.tscn"
const MARGEM := "res://scenes/margem_leste.tscn"
const Kiro := preload("res://scripts/protagonista.gd")
const Sentinela := preload("res://scripts/sentinela.gd")
const Relogio := preload("res://scripts/relogio_do_mundo.gd")
const Inventario := preload("res://scripts/inventario.gd")
const PainelBau := preload("res://scripts/painel_do_bau.gd")

var _toque := "--touch" in OS.get_cmdline_user_args()
var _progresso: Node


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	var dados_de_teste := OS.get_environment("CASTLE_TEST_DATA_HOME")
	if dados_de_teste.is_empty() or not OS.get_user_data_dir().begins_with(dados_de_teste + "/"):
		push_error("Execute bash tests/tutorial.sh para usar salvamentos temporários.")
		quit(1)
		return
	_progresso = root.get_node("Progresso")
	var argumentos := OS.get_cmdline_user_args()
	var fase := argumentos[0]
	if "--validar-audio" in argumentos:
		assert(AudioServer.get_driver_name() != "Dummy")
		AudioServer.set_bus_mute(0, true)
	if fase == "formato_antigo":
		_simular_save_antigo(int(argumentos[1]))
		print("PASS ", fase)
		quit()
		return
	var erro := change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	assert(erro == OK)
	await scene_changed
	await scene_changed
	await physics_frame
	await physics_frame

	match fase:
		"porta":
			await _testar_portas()
		"baus":
			await _testar_baus()
		"baus_retomados":
			await _testar_baus_retomados()
		"pegar":
			await _pegar_espada()
		"equipar":
			_conferir(_progresso.Etapa.EQUIPAR, 0, true, false)
			_conferir_retomada(QUINTAL)
			assert(Inventario.contar(_progresso.itens_do_bau(_progresso.Area.QUINTAL), Inventario.ESPADA) == 0)
			_equipar_pela_interface()
			_conferir(_progresso.Etapa.TREINAR, 0, true, true)
		"treinar":
			await _treinar()
		"som_espada":
			await _testar_som_da_espada()
		"som_passos":
			await _testar_som_dos_passos()
		"retomar":
			_conferir(_progresso.Etapa.CONCLUIDA, 40, true, true)
			_conferir_retomada(QUINTAL)
			assert(current_scene.hud._complete)
			assert("40 / 100 XP" in current_scene.hud._progress)
			assert(current_scene.hud._xp_reward == 0)
			assert(_progresso.conceder_xp(_progresso.TREINO, 40) == 0)
			await _mover(Vector2(768, 687))
			_acao(KEY_E, 0)
			await scene_changed
			_conferir_retomada(CASA)
			_conferir(_progresso.Etapa.CONCLUIDA, 40, true, true)
		"nivel":
			_conferir_retomada(CASA)
			_conferir(_progresso.Etapa.CONCLUIDA, 40, true, true)
			assert(_progresso.conceder_xp("teste.nivel", 65) == 65)
			assert(_progresso.conceder_xp("teste.nivel", 65) == 0)
			assert(_progresso.nivel() == 2 and _progresso.xp_no_nivel() == 5)
		"backup":
			_conferir_retomada(CASA)
			_conferir(_progresso.Etapa.CONCLUIDA, 40, true, true)
			assert(current_scene.hud._save_notice == "Salvamento anterior recuperado.")
		"invalido":
			_conferir(_progresso.Etapa.SAIR, 0, false, false)
			assert(current_scene.scene_file_path == CASA)
			assert(current_scene.hud._save_notice == "Salvamento inválido. Partida nova.")
		"trilha":
			await _entrar_na_trilha()
			await _mover(Vector2(465, 627))
			await _mover(Vector2(465, 706))
			_acao(KEY_E, 0)
			assert(_progresso.desvio_descoberto)
		"visao":
			await _testar_busca()
		"risco":
			await _testar_risco()
		"vencer":
			await _vencer_trilha()
		"trilha_salva":
			await _conferir_trilha_salva()
		"relogio":
			await _testar_relogio()
		"relogio_retomado":
			_conferir_hora_reaberta(QUINTAL)
		"chuva":
			await _testar_chuva()
		"chuva_retomada":
			_conferir_hora_reaberta(TRILHA)
			assert(current_scene.chuva.intensidade == 1.0 and current_scene.hud._raining)
		"infusoes":
			await _testar_infusoes()
		"infusoes_retomadas":
			_conferir_infusoes_retomadas()
		"margem":
			await _testar_margem()
		"margem_retomada":
			await _testar_margem_retomada()
		"margem_apos_cheia":
			await _testar_margem_apos_cheia()
		_:
			assert(false, "Fase de teste desconhecida: " + fase)
	print("PASS ", fase)
	quit()


func _simular_save_antigo(versao: int) -> void:
	var arquivo := ConfigFile.new()
	assert(arquivo.load(_progresso.ARQUIVO) == OK)
	assert(arquivo.get_value("partida", "versao") == _progresso.VERSAO)
	arquivo.set_value("partida", "versao", versao)
	arquivo.set_value("partida", "tem_espada", _progresso.tem_espada())
	if versao >= 4:
		arquivo.set_value("partida", "infusoes", _progresso.infusoes)
	for chave: String in ["inventario", "bau_casa", "bau_quintal"]:
		arquivo.erase_section_key("partida", chave)
	if versao < 5:
		arquivo.erase_section_key("partida", "bau_casa_aberto")
		arquivo.erase_section_key("partida", "bau_quintal_aberto")
	if versao < 4:
		for chave: String in _progresso.CAMPOS_V4:
			arquivo.erase_section_key("partida", chave)
	if versao < 3:
		arquivo.erase_section_key("partida", "segundos_do_dia")
	if versao < 2:
		for chave: String in _progresso.CAMPOS_V2:
			arquivo.erase_section_key("partida", chave)
	assert(arquivo.save(_progresso.ARQUIVO) == OK)


func _testar_portas() -> void:
	assert(current_scene.scene_file_path == CASA)
	assert(not current_scene.door.overlaps_body(current_scene.player))
	_acao(KEY_E, 0)
	await _quadros(2)
	assert(current_scene.scene_file_path == CASA)
	await _mover(Vector2(500, 448))

	var jogador: Kiro = current_scene.player
	var controle: Vector2 = current_scene.hud._stick_center()
	if _toque:
		_evento_toque(controle + Vector2.DOWN * 32, true)
	else:
		_evento_tecla(KEY_S, true)
	await _quadros(30)
	if _toque:
		_evento_toque(controle, false)
	else:
		_evento_tecla(KEY_S, false)
	assert(current_scene.scene_file_path == CASA)
	assert(jogador.global_position.y >= 460.0 and jogador.global_position.y < 474.0)
	assert(current_scene.door.overlaps_body(jogador))

	_acao(KEY_E, 0)
	await scene_changed
	await _quadros(2)
	_conferir_retomada(QUINTAL)
	jogador = current_scene.player
	assert(jogador.global_position.is_equal_approx(Vector2(768, 696)))
	assert(jogador._facing_direction().dot(current_scene.door.global_position.direction_to(jogador.global_position)) > 0.99)
	assert(current_scene.door.overlaps_body(jogador))
	await _mover(Vector2(768, 808))
	assert(not current_scene.door.overlaps_body(jogador))
	_acao(KEY_E, 0)
	await _quadros(2)
	assert(current_scene.scene_file_path == QUINTAL)
	await _mover(Vector2(768, 687))
	assert(current_scene.door.overlaps_body(jogador))
	assert(jogador.test_move(jogador.global_transform, Vector2.UP * 70.0))
	_acao(KEY_E, 0)
	await scene_changed
	_conferir_retomada(CASA)


func _pegar_espada() -> void:
	assert(current_scene.scene_file_path == CASA)
	assert(_progresso.nivel() == 1)
	_conferir(_progresso.Etapa.SAIR, 0, false, false)
	await _mover(Vector2(515, 448))
	_acao(KEY_E, 0)
	await scene_changed
	await physics_frame
	_conferir_retomada(QUINTAL)
	_conferir(_progresso.Etapa.EXPLORAR, 0, false, false)
	var arquivo := ConfigFile.new()
	assert(arquivo.load(_progresso.ARQUIVO) == OK)
	assert(arquivo.get_value("partida", "area") == _progresso.Area.QUINTAL)
	await _mover(Vector2(768, 808))
	await _mover(Vector2(275, 808))
	await _mover(Vector2(275, 670))
	_acao(KEY_E, 0)
	await _conferir_animacao_bau(&"abertura")
	assert(current_scene.hud.painel_bau.visible and not current_scene.player.can_move)
	_conferir(_progresso.Etapa.EXPLORAR, 0, false, false)
	_selecionar_item_no_painel(Inventario.ESPADA, true)
	_conferir(_progresso.Etapa.EXPLORAR, 0, false, false)
	_confirmar_transferencia()
	_conferir(_progresso.Etapa.EQUIPAR, 0, true, false)
	_fechar_painel_bau()
	await _conferir_animacao_bau(&"fechamento")


func _testar_baus() -> void:
	await _mover(Vector2(325, 399))
	_acao(KEY_E, 0)
	assert(_progresso.infusoes == 2)
	await _mover(Vector2(199, 399))
	assert(current_scene.chest.alcance.overlaps_body(current_scene.player))
	assert(not current_scene.chest.opened)
	var quadros: SpriteFrames = current_scene.chest.visual.sprite_frames
	current_scene.chest.visual.sprite_frames = SpriteFrames.new()
	current_scene.chest.restaurar(false)
	_acao(KEY_E, 0)
	assert(not current_scene.chest.opened and not _progresso.tem_espada())
	current_scene.chest.visual.sprite_frames = quadros
	current_scene.chest.restaurar(false)
	_acao(KEY_E, 0)
	assert(current_scene.chest.opened and not _progresso.tem_espada())
	_acao(KEY_E, 0)
	assert(current_scene.chest.opened)
	await _conferir_animacao_bau(&"abertura")
	assert(current_scene.hud.painel_bau.visible)
	_selecionar_item_no_painel(Inventario.INFUSAO, false)
	assert(_progresso.infusoes == 2 and _contar_no_bau(Inventario.INFUSAO) == 0)
	if not _toque:
		assert(DirAccess.make_dir_absolute(_progresso.TEMPORARIO) == OK)
		_confirmar_transferencia()
		assert(_progresso.infusoes == 2 and _contar_no_bau(Inventario.INFUSAO) == 0)
		assert(_progresso.salvamento_pendente)
		assert(DirAccess.remove_absolute(_progresso.TEMPORARIO) == OK)
	_confirmar_transferencia()
	assert(_progresso.infusoes == 1 and _contar_no_bau(Inventario.INFUSAO) == 1)
	_selecionar_item_no_painel(Inventario.INFUSAO, true)
	_confirmar_transferencia()
	assert(_progresso.infusoes == 2 and _contar_no_bau(Inventario.INFUSAO) == 0)
	_selecionar_item_no_painel(Inventario.INFUSAO, false)
	_confirmar_transferencia()
	assert(_progresso.infusoes == 1 and _contar_no_bau(Inventario.INFUSAO) == 1)
	_fechar_painel_bau()
	assert(not current_scene.chest.opened)
	await _conferir_animacao_bau(&"fechamento")
	await _mover(Vector2(515, 399))
	await _pegar_espada()
	_acao(KEY_E, 0)
	await _conferir_animacao_bau(&"abertura")
	assert(_contar_no_bau(Inventario.INFUSAO) == 0)
	_selecionar_item_no_painel(Inventario.INFUSAO, false)
	_confirmar_transferencia()
	assert(_progresso.infusoes == 0 and _contar_no_bau(Inventario.INFUSAO) == 1)
	_fechar_painel_bau()
	await _conferir_animacao_bau(&"fechamento")
	_equipar_pela_interface()
	_conferir(_progresso.Etapa.TREINAR, 0, true, true)
	await _mover(Vector2(275, 808))
	await _mover(Vector2(768, 808))
	await _mover(Vector2(768, 687))
	_acao(KEY_E, 0)
	await scene_changed
	await _quadros(2)
	await _mover(Vector2(500, 399))
	await _mover(Vector2(199, 399))
	_acao(KEY_E, 0)
	await _conferir_animacao_bau(&"abertura")
	_selecionar_item_no_painel(Inventario.ESPADA, false)
	_testar_destino_cheio()
	_confirmar_transferencia()
	_conferir(_progresso.Etapa.TREINAR, 0, false, false)
	assert(_progresso.concluir_treino() == 0)
	assert(_contar_no_bau(Inventario.ESPADA) == 1 and _contar_no_bau(Inventario.INFUSAO) == 1)
	current_scene.chest.som_abertura.stop()
	current_scene.chest.som_fechamento.stop()
	await _quadros(10)


func _testar_destino_cheio() -> void:
	var painel: PainelBau = current_scene.hud.painel_bau
	var conteudo: Array[Dictionary] = _progresso.itens_do_bau(_progresso.Area.CASA)
	for indice in conteudo.size():
		if conteudo[indice].is_empty():
			Inventario.adicionar(_progresso._bau_casa, indice, Inventario.INFUSAO)
	_confirmar_transferencia()
	assert(painel._mensagem == "Baú cheio")
	_conferir(_progresso.Etapa.TREINAR, 0, true, true)
	assert(_contar_no_bau(Inventario.ESPADA) == 0)
	_progresso._bau_casa.assign(conteudo)


func _testar_baus_retomados() -> void:
	_conferir_retomada(CASA)
	_conferir(_progresso.Etapa.TREINAR, 0, false, false)
	assert(not current_scene.hud.painel_bau.visible and current_scene.player.can_move)
	assert(current_scene.chest.opened and current_scene.chest.visual.frame == 5)
	assert(not current_scene.chest.visual.is_playing())
	assert(not current_scene.chest.som_abertura.playing)
	assert(not current_scene.chest.som_fechamento.playing)
	assert(_contar_no_bau(Inventario.ESPADA) == 1 and _contar_no_bau(Inventario.INFUSAO) == 1)
	var quintal: Array[Dictionary] = _progresso.itens_do_bau(_progresso.Area.QUINTAL)
	assert(Inventario.contar(quintal, Inventario.ESPADA) == 0 and Inventario.contar(quintal, Inventario.INFUSAO) == 1)
	assert(_progresso.infusoes == 0)
	await _mover(Vector2(500, 399))
	await _mover(Vector2(199, 399))
	_acao(KEY_E, 0)
	assert(current_scene.hud.painel_bau.visible and not current_scene.chest.visual.is_playing())
	_selecionar_item_no_painel(Inventario.ESPADA, true)
	_confirmar_transferencia()
	_conferir(_progresso.Etapa.TREINAR, 0, true, false)
	assert(_contar_no_bau(Inventario.ESPADA) == 0 and _contar_no_bau(Inventario.INFUSAO) == 1)
	_fechar_painel_bau()
	await _conferir_animacao_bau(&"fechamento")
	_equipar_pela_interface()
	_conferir(_progresso.Etapa.TREINAR, 0, true, true)
	await _mover(Vector2(515, 399))
	await _mover(Vector2(515, 448))
	_acao(KEY_E, 0)
	await scene_changed
	await _quadros(2)
	_conferir_retomada(QUINTAL)
	assert(_contar_no_bau(Inventario.INFUSAO) == 1)


func _equipar_pela_interface() -> void:
	_acao(KEY_I, 1)
	assert(current_scene.hud.inventory_open)
	_acao(KEY_ENTER, 1, current_scene.hud._equip_button().get_center())
	_acao(KEY_ESCAPE, 1, current_scene.hud._close_button().get_center())


func _contar_no_bau(item: String) -> int:
	return Inventario.contar(_progresso.itens_do_bau(current_scene.area), item)


func _selecionar_item_no_painel(item: String, pegar: bool) -> void:
	var painel: PainelBau = current_scene.hud.painel_bau
	var espacos: Array[Dictionary] = _progresso.itens_do_bau(current_scene.area) if pegar else _progresso.itens_de_kiro()
	var indice := Inventario.primeiro(espacos, item)
	assert(indice >= 0)
	if not pegar:
		indice += Inventario.ESPACOS_BAU
	if _toque:
		_acao(KEY_ENTER, 0, painel._origem + painel._retangulo_do_espaco(indice).get_center() * painel._escala)
	else:
		if painel._foco < 0:
			_acao(KEY_RIGHT, 0)
		@warning_ignore("integer_division")
		var linhas := indice / PainelBau.COLUNAS - painel._foco / PainelBau.COLUNAS
		for passo in absi(linhas):
			_acao(KEY_DOWN if linhas > 0 else KEY_UP, 0)
		var colunas := indice % PainelBau.COLUNAS - painel._foco % PainelBau.COLUNAS
		for passo in absi(colunas):
			_acao(KEY_RIGHT if colunas > 0 else KEY_LEFT, 0)
		if painel._selecao != indice:
			_acao(KEY_ENTER, 0)
	assert(painel._selecao == indice)


func _confirmar_transferencia() -> void:
	var painel: PainelBau = current_scene.hud.painel_bau
	_acao(KEY_ENTER, 0, painel._origem + PainelBau.BOTAO_ACAO.get_center() * painel._escala)


func _fechar_painel_bau() -> void:
	var painel: PainelBau = current_scene.hud.painel_bau
	assert(painel.visible)
	_acao(KEY_ESCAPE, 0, painel._origem + PainelBau.BOTAO_FECHAR.get_center() * painel._escala)
	assert(not painel.visible and not current_scene.chest.opened and current_scene.player.can_move)


func _conferir_animacao_bau(nome: StringName) -> void:
	var visual: AnimatedSprite2D = current_scene.chest.visual
	var abertura: AudioStreamPlayer2D = current_scene.chest.som_abertura
	var fechamento: AudioStreamPlayer2D = current_scene.chest.som_fechamento
	var audio_ativo := AudioServer.get_driver_name() != "Dummy"
	assert(abertura.stream is AudioStreamWAV and fechamento.stream is AudioStreamWAV)
	assert(visual.animation == nome and visual.is_playing())
	assert(visual.frame == 0)
	var abertura_anterior := _reproducao_do_som(abertura)
	var fechamento_anterior := _reproducao_do_som(fechamento)
	assert(await _esperar(func(): return visual.frame == 1, 12))
	await _quadros(2)
	assert(visual.frame == 1)
	var reproducao := _reproducao_do_som(abertura)
	if nome == &"abertura" and audio_ativo:
		assert(abertura.playing and reproducao != null and reproducao != abertura_anterior)
	else:
		assert(reproducao == abertura_anterior)
	assert(await _esperar(func(): return visual.frame == 4, 24))
	reproducao = _reproducao_do_som(fechamento)
	assert(reproducao == null or reproducao == fechamento_anterior)
	if nome == &"abertura" and audio_ativo:
		assert(abertura.get_playback_position() > 0.0)
	assert(await _esperar(func(): return visual.frame == 5, 12))
	await _quadros(2)
	assert(visual.frame == 5 and visual.is_playing())
	reproducao = _reproducao_do_som(fechamento)
	if nome == &"fechamento" and audio_ativo:
		assert(fechamento.playing and reproducao != null and reproducao != fechamento_anterior)
	else:
		assert(reproducao == null or reproducao == fechamento_anterior)
	await _quadros(10)
	if nome == &"fechamento" and audio_ativo:
		assert(fechamento.get_playback_position() > 0.0)
	assert(visual.frame == 5 and not visual.is_playing())


func _reproducao_do_som(som: AudioStreamPlayer2D) -> AudioStreamPlayback:
	return som.get_stream_playback() if som.has_stream_playback() else null


func _testar_som_dos_passos() -> void:
	assert(current_scene.scene_file_path == CASA)
	var jogador: Kiro = current_scene.player
	var som: AudioStreamPlayer2D = jogador.get_node("SomPassos")
	var passos := som.stream as AudioStreamRandomizer
	assert(passos != null and passos.streams_count == 2)
	assert(passos.playback_mode == AudioStreamRandomizer.PLAYBACK_SEQUENTIAL)
	for indice in passos.streams_count:
		assert(passos.get_stream(indice) is AudioStreamWAV)
	var mover := func(pressionado: bool):
		if _toque:
			_evento_toque(current_scene.hud._stick_center() + Vector2.LEFT * 32, pressionado)
		else:
			_evento_tecla(KEY_A, pressionado)
	assert(not som.playing)
	mover.call(true)
	var visiveis: Array[int] = []
	var audiveis: Array[int] = []
	var anterior: AudioStreamPlayback = null
	for quadro in 50:
		await physics_frame
		var atual := jogador._walk_frame
		if atual >= 0 and (visiveis.is_empty() or atual != visiveis[-1]):
			assert(jogador._body.region_rect.position.x == atual * Kiro.CELL)
			visiveis.append(atual)
		var reproducao := _reproducao_do_som(som)
		if reproducao != null and reproducao != anterior:
			audiveis.append(atual)
		anterior = reproducao
	assert(visiveis == [0, 1, 2, 3, 0, 1, 2])
	if AudioServer.get_driver_name() != "Dummy":
		assert(audiveis == [0, 2, 0, 2])
	mover.call(false)
	await _quadros(22)
	assert(jogador._walk_frame == -1 and not som.playing)

	_acao(KEY_SPACE, 3)
	assert(jogador.is_dodging())
	await _quadros(8)
	assert(jogador.is_dodging() and jogador._walk_frame == -1 and not som.playing)
	await _quadros(10)
	assert(not jogador.is_dodging() and not som.playing)

	mover.call(true)
	assert(await _esperar(func(): return jogador._walk_frame == 0, 12))
	assert(await _esperar(func(): return jogador._walk_frame == -1, 120))
	await _quadros(22)
	assert(jogador.get_real_velocity().length_squared() <= 16.0 and not som.playing)
	mover.call(false)


func _testar_som_da_espada() -> void:
	_conferir_retomada(QUINTAL)
	_conferir(_progresso.Etapa.TREINAR, 0, true, true)
	var jogador: Kiro = current_scene.player
	var som: AudioStreamPlayer2D = jogador.get_node("SomAtaque")
	assert(som.stream is AudioStreamWAV and som.stream.resource_path == "res://assets/audio/sfx/ataque-espada.wav")
	var golpes: Array[bool] = []
	jogador.strike.connect(func(_direcao: Vector2, reforcado: bool):
		assert(jogador._action_frame == Kiro.STRIKE_FRAME)
		assert(jogador._sword.region_rect.position.x == Kiro.STRIKE_FRAME * Kiro.CELL)
		golpes.append(reforcado)
	)

	jogador.stamina = 0.0
	_acao(KEY_F, 2)
	await _quadros(20)
	assert(golpes.is_empty() and not som.playing)
	jogador.stamina = Kiro.MAX_STAMINA
	_acao(KEY_F, 2)
	assert(await _esperar(func(): return jogador._action_frame == 1, 12))
	assert(golpes.is_empty() and not som.playing)
	_acao(KEY_I, 1)
	await _quadros(20)
	assert(golpes.is_empty() and not som.playing)
	_acao(KEY_I, 1, current_scene.hud._close_button().get_center())

	var audio_ativo := AudioServer.get_driver_name() != "Dummy"
	for reforcado: bool in [false, true]:
		var anterior := _reproducao_do_som(som)
		var quantidade := golpes.size()
		if reforcado:
			jogador.gain_fury(Kiro.MAX_FURY)
			jogador.start_attack(true)
		else:
			_acao(KEY_F, 2)
		assert(await _esperar(func(): return jogador._action_frame == 1, 12))
		assert(golpes.size() == quantidade and _reproducao_do_som(som) == anterior)
		assert(await _esperar(func(): return golpes.size() == quantidade + 1, 16))
		await _quadros(2)
		assert(jogador._action_frame == Kiro.STRIKE_FRAME)
		var reproducao := _reproducao_do_som(som)
		if audio_ativo:
			assert(som.playing and reproducao != null and reproducao != anterior)
		await _quadros(20)
		assert(golpes.size() == quantidade + 1)
		if audio_ativo:
			assert(som.get_playback_position() > 0.0 and _reproducao_do_som(som) == reproducao)
	assert(golpes == [false, true])
	_conferir(_progresso.Etapa.TREINAR, 0, true, true)
	som.stop()
	await _quadros(10)


func _treinar() -> void:
	_conferir_retomada(QUINTAL)
	_conferir(_progresso.Etapa.TREINAR, 0, true, true)
	await _mover(Vector2(768, 808))
	await _mover(Vector2(385, 808))
	await _mover(Vector2(385, 290))
	await _mover(Vector2(767, 290))
	var cena := current_scene
	cena.player.look_at_point(cena.dummy.global_position)
	await _atacar()
	_conferir(_progresso.Etapa.TREINAR, 0, true, true)

	await _mover(Vector2(767, 249))
	cena.player.look_at_point(cena.player.global_position + Vector2.DOWN)
	await _atacar()
	_conferir(_progresso.Etapa.TREINAR, 0, true, true)

	var barreira := StaticBody2D.new()
	barreira.position = Vector2(767, 220)
	var colisao := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(40, 8)
	colisao.shape = retangulo
	barreira.add_child(colisao)
	cena.add_child(barreira)
	cena.player.look_at_point(cena.dummy.global_position)
	await physics_frame
	await _atacar()
	_conferir(_progresso.Etapa.TREINAR, 0, true, true)
	barreira.queue_free()
	await physics_frame

	# Bloqueia somente a gravação temporária, mantendo o salvamento de equipamento.
	if not _toque:
		assert(DirAccess.make_dir_absolute(_progresso.TEMPORARIO) == OK)
	await _atacar()
	_conferir(_progresso.Etapa.CONCLUIDA, 40, true, true)
	assert(cena.hud._complete and cena.hud._xp_reward == 40)
	assert("40 / 100 XP" in cena.hud._progress)
	if not _toque:
		assert(_progresso.salvamento_pendente and cena.hud._save_pending)
		var arquivo := ConfigFile.new()
		assert(arquivo.load(_progresso.ARQUIVO) == OK)
		assert(arquivo.get_value("partida", "etapa") == _progresso.Etapa.TREINAR)
		assert(arquivo.get_value("partida", "xp_total") == 0)
		assert(DirAccess.remove_absolute(_progresso.TEMPORARIO) == OK)
		_acao(KEY_T, 0)
	assert(not _progresso.salvamento_pendente and not cena.hud._save_pending)
	await _atacar()
	_conferir(_progresso.Etapa.CONCLUIDA, 40, true, true)


func _conferir(etapa: int, xp: int, tem_espada: bool, equipada: bool) -> void:
	assert(_progresso.etapa == etapa and _progresso.xp_total == xp,
		"Esperado etapa %s com %s XP, recebido etapa %s com %s XP" % [etapa, xp, _progresso.etapa, _progresso.xp_total])
	assert(_progresso.tem_espada() == tem_espada and _progresso.espada_equipada() == equipada)
	assert(current_scene.hud._has_sword == tem_espada and current_scene.hud._equipped == equipada)


func _conferir_retomada(caminho: String) -> void:
	assert(current_scene.scene_file_path == caminho)
	assert(current_scene.player.global_position.is_equal_approx(current_scene.return_spawn.global_position))
	if current_scene.chest:
		assert(current_scene.chest.opened == _progresso.bau_aberto(current_scene.area))


func _entrar_na_trilha() -> void:
	_conferir_retomada(CASA)
	_conferir(_progresso.Etapa.CONCLUIDA, 40, true, true)
	assert(current_scene.player.health == 100)
	await _ir_para_trilha()


func _ir_para_trilha() -> void:
	await _mover(Vector2(500, 455))
	_acao(KEY_E, 0)
	await scene_changed
	await _quadros(2)
	await _mover(Vector2(769, 960))
	_acao(KEY_E, 0)
	await scene_changed
	await _quadros(2)
	_conferir_retomada(TRILHA)


func _testar_risco() -> void:
	_conferir_retomada(TRILHA)
	assert(_progresso.desvio_descoberto)
	var cena := current_scene
	var jogador = cena.player
	var inimigo: Sentinela = cena.enemy
	var origem: Vector2 = jogador.global_position
	jogador.stamina = 15.0
	_acao(KEY_SPACE, 3)
	_acao(KEY_F, 2)
	assert(jogador.stamina == 15.0 and not jogador.is_dodging())
	assert("Estamina insuficiente" in cena.hud._combat_notice)
	await _quadros(150)
	assert(jogador.stamina == 100.0)
	jogador.look_at_point(origem + Vector2.RIGHT)
	_acao(KEY_SPACE, 3)
	assert(jogador.stamina == 72.0)
	await _quadros(15)
	assert(jogador.global_position.x > origem.x + 80.0 and jogador.stamina == 72.0)

	await _mover(Vector2(478, 627))
	await _mover(Vector2(478, 418))
	assert(await _esperar(func(): return inimigo.global_position.distance_to(jogador.global_position) < 375.0))
	assert(not inimigo.visible and inimigo.state == Sentinela.State.PATROL)
	await _mover(Vector2(478, 620))
	await _mover(Vector2(746, 620))
	await _mover(Vector2(746, 497))
	assert(await _esperar(func(): return inimigo.state == Sentinela.State.WINDUP))
	assert(inimigo.visible)
	assert(await _esperar(func(): return inimigo._time <= 0.10, 45))
	var evasao: Vector2 = inimigo.global_position.direction_to(jogador.global_position)
	jogador.look_at_point(jogador.global_position + evasao)
	_acao(KEY_SPACE, 3)
	await _quadros(12)
	assert(jogador.health == 100 and jogador.fury == 40.0)
	assert(await _esperar(func(): return jogador.health < 100, 420))
	assert(jogador.health == 76 and _progresso.vida == 76)
	var arquivo := ConfigFile.new()
	assert(arquivo.load(_progresso.ARQUIVO) == OK)
	assert(arquivo.get_value("partida", "vida") == 76)
	assert(await _esperar(func(): return current_scene.scene_file_path == CASA, 1200))
	_conferir_retomada(CASA)
	_conferir(_progresso.Etapa.CONCLUIDA, 40, true, true)
	assert(current_scene.player.health == 100 and _progresso.desvio_descoberto)


func _testar_busca() -> void:
	_conferir_retomada(TRILHA)
	var jogador = current_scene.player
	var inimigo: Sentinela = current_scene.enemy
	jogador.global_position = Vector2(680, 417)
	assert(await _esperar(func(): return inimigo.state == Sentinela.State.CHASE))
	var ultima_posicao := inimigo.last_seen
	jogador.global_position = Vector2(476, 417)
	assert(await _esperar(func(): return inimigo.state == Sentinela.State.SEARCH, 30))
	assert(inimigo.last_seen == ultima_posicao and not inimigo.visible)
	assert(await _esperar(func(): return inimigo.state == Sentinela.State.RETURN, 170))
	assert(await _esperar(func(): return inimigo.state == Sentinela.State.PATROL, 420))


func _vencer_trilha() -> void:
	await _entrar_na_trilha()
	var jogador = current_scene.player
	var inimigo: Sentinela = current_scene.enemy
	await _mover(Vector2(784, 627))
	await _mover(Vector2(784, 460))
	var usou_furia := false
	for tentativa in range(7):
		if inimigo.state == Sentinela.State.DEFEATED:
			break
		assert(await _esperar(func(): return not jogador.is_in_reaction(), 65))
		var aproximacao: Vector2 = jogador.global_position.direction_to(inimigo.global_position)
		if jogador.global_position.distance_to(inimigo.global_position) > 61.0:
			var eixo := Vector2.RIGHT if absf(aproximacao.x) >= absf(aproximacao.y) else Vector2.DOWN
			await _mover(jogador.global_position + eixo * signf(aproximacao.dot(eixo)) * 28.0)
		jogador.look_at_point(inimigo.global_position)
		if jogador.fury == jogador.MAX_FURY:
			_acao(KEY_G, 4)
			assert(jogador.fury == 0.0)
			await _quadros(34)
			usou_furia = true
		else:
			await _atacar()
	_conferir(_progresso.Etapa.CONCLUIDA, 100, true, true)
	assert(inimigo.state == Sentinela.State.DEFEATED and usou_furia)
	assert(_progresso.nivel() == 2 and _progresso.trilha_concluida())
	assert(jogador.dodge_cost() == 18 and current_scene.hud._xp_reward == 60)
	assert(_progresso.concluir_trilha() == 0)
	assert(not _progresso.salvamento_pendente)


func _conferir_trilha_salva() -> void:
	_conferir_retomada(TRILHA)
	_conferir(_progresso.Etapa.CONCLUIDA, 100, true, true)
	assert(current_scene.hud._complete and "Nível 2" in current_scene.hud._progress)
	assert(current_scene.hud._xp_reward == 0 and _progresso.desvio_descoberto)
	assert(not is_instance_valid(current_scene.enemy))
	assert(current_scene.player.dodge_cost() == 18)
	current_scene.player.take_damage(12)
	await _quadros(35)
	var vida: int = current_scene.player.health
	assert(vida < 100)
	await _mover(Vector2(1133, 627))
	await _mover(Vector2(1133, 367))
	_acao(KEY_E, 0)
	await scene_changed
	_conferir_retomada(CASA)
	_conferir(_progresso.Etapa.CONCLUIDA, 100, true, true)
	assert(current_scene.player.health == vida)


func _testar_relogio() -> void:
	var relogio := Relogio.new()
	var fases := [Relogio.Fase.NOITE, Relogio.Fase.AMANHECER, Relogio.Fase.DIA, Relogio.Fase.ENTARDECER]
	var horas := [1, 6, 12, 18]
	var cores: Array[Color] = []
	for i in horas.size():
		relogio.segundos = horas[i] * 3600
		assert(relogio.fase() == fases[i])
		assert(relogio.cor_da_luz() not in cores)
		cores.append(relogio.cor_da_luz())
	relogio.segundos = Relogio.SEGUNDOS_DIA - 1
	relogio.avancar(1.0 / 60.0)
	assert(relogio.segundos == 2 and relogio.texto_hora() == "00:00")
	relogio.segundos = 23 * 3600 + 30 * 60
	assert(relogio.texto_hora() == "23:30")
	assert(relogio.texto_hora(Relogio.Regiao.MARGEM_LESTE) == "00:30")
	relogio.segundos = 16 * 3600 + 30 * 60
	assert(relogio.fase() == Relogio.Fase.DIA)
	assert(relogio.fase(Relogio.Regiao.MARGEM_LESTE) == Relogio.Fase.ENTARDECER)

	relogio = _progresso.relogio
	var antes := relogio.segundos
	await _quadros(60)
	assert(relogio.segundos - antes == 180)
	_acao(KEY_I, 1)
	var pausado := relogio.segundos
	await _quadros(60)
	assert(relogio.segundos == pausado)
	_acao(KEY_I, 1, current_scene.hud._close_button().get_center())
	await _quadros(5)
	assert(relogio.segundos > pausado)

	root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	pausado = relogio.segundos
	assert(_ler_hora_salva() == pausado)
	await _quadros(60)
	assert(relogio.segundos == pausado)
	root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
	await _mover(Vector2(515, 448))
	antes = relogio.segundos
	_acao(KEY_E, 0)
	await scene_changed
	assert(relogio.segundos == antes and _ler_hora_salva() == antes)
	await _quadros(630)
	var checkpoint := _ler_hora_salva()
	assert(checkpoint > antes and checkpoint < relogio.segundos)
	antes = relogio.segundos
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert(_ler_hora_salva() == antes)


func _testar_chuva() -> void:
	_conferir_retomada(TRILHA)
	var relogio = _progresso.relogio
	assert(relogio.segundos - Relogio.HORA_INICIAL < 60)
	var cena := current_scene
	var jogador = cena.player
	var inimigo: Sentinela = cena.enemy
	inimigo.global_position = Vector2(975, 419)
	jogador.global_position = Vector2(656, 419)
	var meio_da_transicao := Relogio.INICIO_CHUVA + Relogio.TRANSICAO_CHUVA / 2.0

	relogio.segundos = Relogio.INICIO_CHUVA - 600
	await _quadros(2)
	assert(inimigo.visible and not cena.chuva.visible and not cena.hud._raining)
	var luz_seca: Color = cena._paisagem.modulate

	relogio.segundos = roundi(meio_da_transicao)
	await _quadros(2)
	assert(cena.chuva.intensidade > 0.45 and cena.chuva.intensidade < 0.55)
	var som_intermedio: float = cena.chuva.get_node("Som").volume_db
	relogio.segundos = Relogio.INICIO_CHUVA + 30 * 60
	await _quadros(2)
	assert(not inimigo.visible and cena.chuva.visible and cena.hud._raining)
	assert(cena.chuva.get_node("Som").volume_db > som_intermedio)
	assert(cena._paisagem.modulate.get_luminance() < luz_seca.get_luminance())
	assert(cena.chuva.get_index() < cena.get_node("Actors").get_index())
	assert(cena.get_node("Interface").layer > 0)

	jogador.global_position = inimigo.global_position + Vector2.LEFT * 250
	inimigo.facing = Vector2.LEFT
	assert(not inimigo._sees_player())
	relogio.segundos = Relogio.FIM_CHUVA
	await _quadros(2)
	inimigo.facing = Vector2.LEFT
	assert(inimigo._sees_player() and not cena.chuva.visible and not cena.chuva.get_node("Som").playing)

	relogio.segundos = Relogio.INICIO_CHUVA + 30 * 60
	jogador.global_position = inimigo.global_position + Vector2.LEFT * 68
	inimigo.facing = Vector2.LEFT
	assert(await _esperar(func(): return inimigo.state == Sentinela.State.WINDUP))
	assert(inimigo.visible and cena.chuva.visible and inimigo.rain == 1.0)
	assert(await _esperar(func(): return inimigo._time <= 0.10, 45))
	jogador.look_at_point(jogador.global_position + Vector2.LEFT)
	_acao(KEY_SPACE, 3)
	await _quadros(12)
	assert(jogador.health == 100 and jogador.fury == 40.0)

	# Atravessa as áreas de abrigo durante o mesmo evento de chuva.
	jogador.global_position = cena.door.global_position
	await _quadros(6)
	_acao(KEY_E, 0)
	await scene_changed
	assert(current_scene.scene_file_path == QUINTAL and current_scene.chuva == null)
	await _mover(Vector2(768, 687))
	_acao(KEY_E, 0)
	await scene_changed
	assert(current_scene.scene_file_path == CASA and current_scene.chuva == null)
	assert(not current_scene.hud._raining and relogio.intensidade_chuva() == 1.0)
	await _entrar_na_trilha()
	assert(current_scene.chuva.intensidade == 1.0 and current_scene.hud._raining)
	var antes: int = relogio.segundos
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert(_ler_hora_salva() == antes)


func _ler_hora_salva() -> int:
	var arquivo := ConfigFile.new()
	assert(arquivo.load(_progresso.ARQUIVO) == OK)
	return arquivo.get_value("partida", "segundos_do_dia")


func _conferir_hora_reaberta(caminho: String) -> void:
	assert(current_scene.scene_file_path == caminho)
	var relogio = _progresso.relogio
	var salvo := _ler_hora_salva()
	assert(relogio.segundos >= salvo and relogio.segundos - salvo <= 12)
	assert(current_scene.hud._world_clock.begins_with(relogio.texto_hora()))


func _testar_infusoes() -> void:
	_conferir_retomada(CASA)
	_conferir(_progresso.Etapa.CONCLUIDA, 100, true, true)
	assert(_progresso.infusoes == 0 and current_scene.infusion_kit.visible)
	var vida_antes := 48 if _toque else 88
	current_scene.player.health = vida_antes
	_progresso.registrar_vida(vida_antes)
	await _mover(Vector2(325, 449))
	await _mover(Vector2(325, 370))
	_acao(KEY_E, 0)
	assert(_progresso.infusoes == 2 and not current_scene.infusion_kit.visible)
	_acao(KEY_I, 1)
	var botao: Vector2 = current_scene.hud._infusion_button().get_center()
	_acao(KEY_U, 0, botao)
	var esperada := mini(100, vida_antes + 35)
	assert(_progresso.infusoes == 1 and current_scene.player.health == esperada)
	if esperada == 100:
		_acao(KEY_U, 0, botao)
		assert(_progresso.infusoes == 1 and current_scene.hud._combat_notice == "Vida cheia")
	_acao(KEY_I, 1, current_scene.hud._close_button().get_center())
	_acao(KEY_E, 0)
	assert(_progresso.infusoes == 1)
	_verificar_inventario_no_arquivo(esperada)


func _conferir_infusoes_retomadas() -> void:
	_conferir_retomada(CASA)
	_conferir(_progresso.Etapa.CONCLUIDA, 100, true, true)
	var esperada := 83 if _toque else 100
	assert(_progresso.estojo_recolhido and not current_scene.infusion_kit.visible)
	assert(_progresso.infusoes == 1 and current_scene.hud._infusions == 1)
	assert(current_scene.player.health == esperada)
	_verificar_inventario_no_arquivo(esperada)


func _verificar_inventario_no_arquivo(esperada: int) -> void:
	var arquivo := ConfigFile.new()
	assert(arquivo.load(_progresso.ARQUIVO) == OK)
	assert(Inventario.contar(arquivo.get_value("partida", "inventario"), Inventario.INFUSAO) == 1)
	assert(arquivo.get_value("partida", "vida") == esperada)


func _testar_margem() -> void:
	await _ir_para_trilha()
	var relogio = _progresso.relogio
	await _mover(Vector2(563, 627))
	await _mover(Vector2(563, 690))
	_acao(KEY_E, 0)
	assert(_progresso.brasa_recrutado)
	await _mover(Vector2(1162, 690))
	await _mover(Vector2(1162, 579))
	var jogador = current_scene.player
	var brasa = current_scene.brasa
	assert(await _esperar(func(): return brasa.global_position.distance_to(jogador.global_position) < 68.0, 180))
	# Em 11:20 locais o rio já avisa sobre a cheia, enquanto o Vale marca 10:20.
	relogio.segundos = 10 * 3600 + 20 * 60
	await _quadros(2)
	var hora_global: int = relogio.segundos
	_acao(KEY_E, 0)
	await scene_changed
	_conferir_retomada(MARGEM)
	assert(relogio.segundos == hora_global and current_scene.hud._time_offset == "+1 h")
	assert(current_scene.hud._world_clock.begins_with("11:20"))
	assert(current_scene.margem.estado == Relogio.Vau.SUBINDO and current_scene.margem.bloqueio.disabled)
	assert(current_scene.brasa.visible)
	assert(current_scene.brasa.global_position.distance_to(current_scene.player.global_position) < 65.0)
	await _mover(Vector2(103, 521))
	_acao(KEY_E, 0)
	await scene_changed
	assert(current_scene.scene_file_path == TRILHA)
	assert(current_scene.player.global_position.is_equal_approx(current_scene.get_node("EastSpawn").global_position))
	assert(current_scene.brasa.global_position.distance_to(current_scene.player.global_position) < 65.0)
	await _mover(Vector2(1162, 579))
	_acao(KEY_E, 0)
	await scene_changed
	_conferir_retomada(MARGEM)

	# Kiro é retirado da passagem sem ficar preso se estiver no vau na subida da água.
	await _mover(Vector2(565, 521))
	relogio.segundos = 10 * 3600 + 30 * 60
	await _quadros(3)
	assert(current_scene.player.global_position.x <= 500)
	assert(current_scene.margem.estado == Relogio.Vau.ALAGADO and not current_scene.margem.bloqueio.disabled)
	assert(not current_scene.margem.ligacao.enabled)
	await _atravessar_ponte_alta()
	await _mover(Vector2(813, 270))
	jogador = current_scene.player
	brasa = current_scene.brasa
	assert(await _esperar(func(): return brasa.global_position.x > 682 and brasa.global_position.distance_to(jogador.global_position) < 100.0, 420))
	_acao(KEY_E, 0)
	assert(_progresso.inscricao_iluminada and current_scene.margem.inscricao_acesa)
	await _mover(Vector2(813, 223))
	await _mover(Vector2(1065, 223))
	_acao(KEY_E, 0)
	assert(_progresso.portao_margem_aberto and current_scene.margem.portao_aberto)
	_conferir_estado_margem()


func _testar_margem_retomada() -> void:
	_conferir_retomada(MARGEM)
	_conferir_estado_margem()
	assert(current_scene.margem.estado == Relogio.Vau.ALAGADO and not current_scene.margem.bloqueio.disabled)
	await _mover(Vector2(465, 521))
	_evento_tecla(KEY_D, true)
	await _quadros(55)
	_evento_tecla(KEY_D, false)
	assert(current_scene.player.global_position.x < 503)
	var brasa = current_scene.brasa
	var jogador = current_scene.player
	var inicio_do_rio: float = current_scene.margem.RIO.position.x
	brasa.reposicionar(Vector2(700, 516))
	assert(await _esperar(func(): return brasa.global_position.x < inicio_do_rio and brasa.global_position.distance_to(jogador.global_position) < 70, 540))

	_progresso.relogio.segundos = 13 * 3600
	await _quadros(3)
	assert(current_scene.hud._world_clock.begins_with("14:00"))
	assert(current_scene.margem.estado == Relogio.Vau.BAIXO and current_scene.margem.bloqueio.disabled)
	assert(current_scene.margem.ligacao.enabled)
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)


func _testar_margem_apos_cheia() -> void:
	_conferir_retomada(MARGEM)
	_conferir_estado_margem()
	assert(current_scene.margem.estado == Relogio.Vau.BAIXO and current_scene.margem.bloqueio.disabled)
	await _mover(Vector2(842, 521))
	assert(current_scene.player.global_position.x > 800)
	await _mover(Vector2(842, 219))
	await _mover(Vector2(1065, 219))
	_acao(KEY_E, 0)
	await scene_changed
	_conferir_retomada(CASA)
	assert(_progresso.portao_margem_aberto and _progresso.infusoes == 1)


func _atravessar_ponte_alta() -> void:
	await _mover(Vector2(383, 521))
	await _mover(Vector2(383, 218))
	await _mover(Vector2(813, 218))


func _conferir_estado_margem() -> void:
	_conferir(_progresso.Etapa.CONCLUIDA, 100, true, true)
	assert(_progresso.infusoes == 1 and current_scene.hud._infusions == 1)
	assert(_progresso.brasa_recrutado and current_scene.brasa.visible)
	assert(_progresso.portao_margem_aberto and current_scene.margem.portao_aberto)
	assert(_progresso.inscricao_iluminada and current_scene.margem.inscricao_acesa)
	assert(not _progresso.salvamento_pendente)


func _esperar(condicao: Callable, limite := 600) -> bool:
	for quadro in range(limite):
		if condicao.call():
			return true
		await physics_frame
	return false


func _quadros(quantidade: int) -> void:
	for quadro in range(quantidade):
		await physics_frame


func _atacar() -> void:
	_acao(KEY_F, 2)
	await _quadros(36)


func _mover(destino: Vector2) -> void:
	var jogador: CharacterBody2D = current_scene.player
	var deslocamento := destino - jogador.global_position
	var horizontal := absf(deslocamento.x) >= absf(deslocamento.y)
	var eixo := Vector2.RIGHT if horizontal else Vector2.DOWN
	var direcao := eixo * signf(deslocamento.dot(eixo))
	var tecla := KEY_D if direcao.x > 0 else KEY_A if direcao.x < 0 else KEY_S if direcao.y > 0 else KEY_W
	var controle: Vector2 = current_scene.hud._stick_center()
	if _toque:
		_evento_toque(controle + direcao * 32, true)
	else:
		_evento_tecla(tecla, true)
	var chegou := false
	for quadro in 300:
		await physics_frame
		if (destino - jogador.global_position).dot(direcao) <= 4.0:
			chegou = true
			break
	if _toque:
		_evento_toque(controle, false)
	else:
		_evento_tecla(tecla, false)
	assert(chegou, "Caminho bloqueado de %s até %s, posição %s" % [deslocamento, destino, jogador.global_position])
	await physics_frame
	await physics_frame


func _acao(tecla: Key, botao: int, posicao := Vector2.ZERO) -> void:
	if _toque:
		var ponto: Vector2 = current_scene.hud._touch_center(botao) if posicao == Vector2.ZERO else posicao
		_evento_toque(ponto, true)
		_evento_toque(ponto, false)
	else:
		_evento_tecla(tecla, true)
		_evento_tecla(tecla, false)


func _evento_tecla(tecla: Key, pressionada: bool) -> void:
	var evento := InputEventKey.new()
	evento.keycode = tecla
	evento.physical_keycode = tecla
	evento.pressed = pressionada
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


func _evento_toque(posicao: Vector2, pressionado: bool) -> void:
	var evento := InputEventScreenTouch.new()
	evento.position = posicao
	evento.pressed = pressionado
	root.push_input(evento, true)
