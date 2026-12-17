extends SceneTree

const CASA := "res://scenes/casa_de_kiro.tscn"
const MUNDO := "res://scenes/mundo_exterior.tscn"
const Mapa := preload("res://scripts/mapa_exterior.gd")
const QUINTAL := Mapa.FORA
const TRILHA := Mapa.VALE
const MARGEM := Mapa.LESTE
const Kiro := preload("res://scripts/protagonista.gd")
const Sentinela := preload("res://scripts/sentinela.gd")
const Relogio := preload("res://scripts/relogio_do_mundo.gd")
const Inventario := preload("res://scripts/inventario.gd")
const PainelBau := preload("res://scripts/painel_do_bau.gd")
const XP_APOS_TREINO := 50 # Dois golpes e a recompensa única do tutorial.
const XP_APOS_TRILHA := 110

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
		"propriedade":
			await _testar_propriedade()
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
			_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TREINO, true, true)
			_conferir_retomada(QUINTAL)
			assert(current_scene.hud._complete)
			assert("50 / 100 XP" in current_scene.hud._progress)
			assert(current_scene.hud._xp_reward == 0)
			assert(_progresso.conceder_xp(_progresso.TREINO, 40) == 0)
			await _mover(Vector2(385, 249))
			await _mover(Vector2(385, 808))
			await _mover(Vector2(768, 808))
			await _mover(Vector2(768, 687))
			_acao(KEY_E, 0)
			await scene_changed
			_conferir_retomada(CASA)
			_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TREINO, true, true)
		"nivel":
			_conferir_retomada(CASA)
			_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TREINO, true, true)
			assert(_progresso.conceder_xp("teste.nivel", 65) == 65)
			assert(_progresso.conceder_xp("teste.nivel", 65) == 0)
			assert(_progresso.nivel() == 2 and _progresso.xp_no_nivel() == 15)
		"backup":
			_conferir_retomada(CASA)
			_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TREINO, true, true)
			assert(current_scene.hud._save_notice == "Salvamento anterior recuperado.")
		"invalido":
			_conferir(_progresso.Etapa.SAIR, 0, false, false)
			assert(current_scene.scene_file_path == CASA)
			assert(current_scene.hud._save_notice == "Salvamento inválido. Partida nova.")
		"mundo_continuo":
			await _testar_mundo_continuo()
		"mundo_retomado":
			_conferir_mundo_retomado()
		"mundo_migrado":
			_conferir_mundo_migrado()
		"trilha":
			await _entrar_na_trilha()
			await _mover(Mapa.TRILHA_ORIGEM + Vector2(465, 627))
			await _mover(Mapa.TRILHA_ORIGEM + Vector2(465, 706))
			_acao(KEY_E, 0)
			assert(_progresso.desvio_descoberto)
			await _mover(Mapa.TRILHA_ORIGEM + Vector2(465, 627))
			await _mover(Mapa.TRILHA_ORIGEM + Vector2(151, 627))
			assert(_progresso.salvar(false))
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
		"brasa_espera":
			await _testar_brasa_espera()
		"brasa_retomado":
			await _testar_brasa_retomado()
		_:
			assert(false, "Fase de teste desconhecida: " + fase)
	print("PASS ", fase)
	quit()


func _simular_save_antigo(versao: int) -> void:
	var arquivo := ConfigFile.new()
	assert(arquivo.load(_progresso.ARQUIVO) == OK)
	assert(arquivo.get_value("partida", "versao") == _progresso.VERSAO)
	arquivo.set_value("partida", "versao", versao)
	if versao < 9:
		for chave: String in _progresso.CAMPOS_V9:
			arquivo.erase_section_key("partida", chave)
	if versao < 8:
		for chave: String in _progresso.CAMPOS_V8:
			arquivo.erase_section_key("partida", chave)
		if versao == 1 and _progresso.area == TRILHA:
			arquivo.set_value("partida", "area", QUINTAL)
			arquivo.set_value("partida", "ponto", 2)
		if _progresso.brasa_area_espera != _progresso.BRASA_SEGUINDO:
			var espera: Vector2 = _progresso.brasa_posicao_espera - Mapa.origem_antiga(_progresso.brasa_area_espera)
			arquivo.set_value("partida", "brasa_posicao_espera", espera)
	if versao < 7:
		for chave: String in _progresso.CAMPOS_V7:
			arquivo.erase_section_key("partida", chave)
	if versao < 6:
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
	assert(jogador.global_position.is_equal_approx(Vector2(768, 696)), str(jogador.global_position))
	assert(jogador._facing_direction().dot(current_scene.door.global_position.direction_to(jogador.global_position)) > 0.99)
	assert(current_scene.door.overlaps_body(jogador))
	await _mover(Vector2(768, 808))
	assert(not current_scene.door.overlaps_body(jogador))
	_acao(KEY_E, 0)
	await _quadros(2)
	assert(current_scene.scene_file_path == MUNDO and current_scene.area == QUINTAL)
	await _mover(Vector2(768, 980))
	assert(jogador.test_move(jogador.global_transform, Vector2.DOWN * 100.0))
	assert(current_scene.mundo.aviso_em(jogador.global_position).contains("treino"))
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
	assert(_progresso.registrar_golpe_no_boneco() == 0)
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
	await _mover(Vector2(current_scene.player.global_position.x, 808))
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
	_conferir(_progresso.Etapa.CONCLUIDA, 45, true, true)
	assert(cena.hud._complete and cena.hud._xp_reward == 45)
	assert("45 / 100 XP" in cena.hud._progress)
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
	_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TREINO, true, true)
	assert(cena.hud._xp_reward == 5 and not _progresso.salvamento_pendente)


func _conferir(etapa: int, xp: int, tem_espada: bool, equipada: bool) -> void:
	assert(_progresso.etapa == etapa and _progresso.xp_total == xp,
		"Esperado etapa %s com %s XP, recebido etapa %s com %s XP" % [etapa, xp, _progresso.etapa, _progresso.xp_total])
	assert(_progresso.tem_espada() == tem_espada and _progresso.espada_equipada() == equipada)
	assert(current_scene.hud._has_sword == tem_espada and current_scene.hud._equipped == equipada)


func _conferir_retomada(destino: Variant) -> void:
	if destino is String:
		assert(current_scene.scene_file_path == CASA)
		assert(current_scene.player.global_position.is_equal_approx(current_scene.return_spawn.global_position))
	else:
		assert(current_scene.scene_file_path == MUNDO and current_scene.area == destino)
		assert(current_scene.player.global_position.is_equal_approx(_progresso.posicao_exterior))
	if current_scene.chest and (destino is String or destino == QUINTAL):
		assert(current_scene.chest.opened == _progresso.bau_aberto(current_scene.area))

func _entrar_na_trilha() -> void:
	_conferir_retomada(CASA)
	_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TREINO, true, true)
	assert(current_scene.player.health == 100)
	await _ir_para_trilha()


func _ir_para_trilha() -> void:
	await _mover(Vector2(500, 455))
	_acao(KEY_E, 0)
	await scene_changed
	await _quadros(2)
	await _caminhar_do_quintal_a_trilha()
	_conferir_retomada(TRILHA)


func _caminhar_do_quintal_a_trilha() -> void:
	var exterior := current_scene
	var kiro: Kiro = exterior.player
	var camera: Camera2D = exterior.camera
	var hud := exterior.get_node("Interface")
	await _mover(Vector2(768, 2163))
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(151, 627))
	assert(current_scene == exterior and exterior.player == kiro and exterior.camera == camera)
	assert(exterior.get_node("Interface") == hud and hud is CanvasLayer)
	assert(exterior.area == TRILHA)


func _voltar_da_trilha_ao_quintal() -> void:
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(151, 627))
	await _mover(Vector2(768, 2163))
	await _mover(Vector2(768, 687))
	assert(current_scene.area == QUINTAL)


func _testar_mundo_continuo() -> void:
	await _mover(Vector2(500, 455))
	_acao(KEY_E, 0)
	await scene_changed
	await _quadros(2)
	var cena := current_scene
	var kiro: Kiro = cena.player
	var brasa = cena.brasa
	var setor_quintal: Node = cena.mundo.obter(Mapa.QUINTAL, "Door")
	var conteudo: Array[Dictionary] = _progresso.itens_do_bau(QUINTAL)
	var cercas: StaticBody2D = cena.mundo.obter(Mapa.QUINTAL, "Solidos")
	var cerca_sul := cercas.get_node("CercaSulOeste")
	for corpo: CharacterBody2D in [kiro, brasa]:
		var contato := KinematicCollision2D.new()
		assert(corpo.test_move(Transform2D(0.0, Vector2(619, 900)), Vector2.DOWN * 160.0, contato))
		assert(contato.get_collider() == cercas)
		assert(cercas.shape_owner_get_owner(cercas.shape_find_owner(contato.get_collider_shape_index())) == cerca_sul)
	var pico := [0.0]
	var medir := func() -> void: pico[0] = maxf(pico[0], Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
	physics_frame.connect(medir)
	await _mover(Mapa.CRUZ)
	var grama: TileMapLayer = cena.mundo.get_node("TerrenoGlobal/Grama")
	var acima_da_divisa := Vector2i(23, 31)
	var abaixo_da_divisa := Vector2i(23, 32)
	assert(grama.get_cell_source_id(acima_da_divisa) == grama.get_cell_source_id(abaixo_da_divisa))
	assert(grama.get_cell_atlas_coords(acima_da_divisa).y == 0 and grama.get_cell_atlas_coords(abaixo_da_divisa).y == 0)
	var variacao := grama.get_cell_atlas_coords(abaixo_da_divisa)
	assert(cena.get_node("LuzDoMundo") is CanvasModulate)
	assert(Mapa.PINHAL in cena.mundo.ids_carregados())
	await _mover(Vector2(-422, 1290))
	assert(kiro.test_move(kiro.global_transform, Vector2.LEFT * 125))
	await _mover(Vector2(2235, 1290))
	assert(cena.area == QUINTAL and Mapa.MARGEM in cena.mundo.ids_carregados())
	assert(kiro.test_move(kiro.global_transform, Vector2.RIGHT * 160))
	for corpo: CharacterBody2D in [kiro, brasa]:
		assert(corpo.test_move(Transform2D(0.0, Vector2(2240, 1430)), Vector2.RIGHT * 140.0))
		assert(corpo.test_move(Transform2D(0.0, Vector2(2500, 1600)), Vector2.UP * 140.0))
	await _mover(Mapa.CRUZ)
	await _mover(Vector2(768, 2163))
	await _mover(Vector2(1450, 2163))
	var entrada := kiro.global_position.x
	assert(Mapa.TRILHA in cena.mundo.ids_carregados())
	kiro.look_at_point(kiro.global_position + Vector2.RIGHT)
	_acao(KEY_SPACE, 3)
	await _quadros(17)
	assert(entrada < Mapa.TRILHA_ORIGEM.x and cena.area == TRILHA)
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(564, 627))
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(564, 690))
	_acao(KEY_E, 0)
	assert(brasa == cena.brasa and _progresso.brasa_recrutado)
	# As duas travessias ficam fora das antigas aberturas dos caminhos.
	await _mover(Vector2(1740, 2226))
	await _mover(Vector2(1740, 1995))
	await _mover(Vector2(1428, 1995))
	assert(Mapa.setor_em(kiro.global_position) == Mapa.PINHAL)
	assert(await _esperar(func(): return Mapa.setor_em(brasa.global_position) == Mapa.PINHAL, 240))
	await _mover(Vector2(1100, 1995))
	await _mover(Vector2(1100, 1420))
	assert(Mapa.setor_em(kiro.global_position) == Mapa.CRUZAMENTO)
	assert(await _esperar(func(): return Mapa.setor_em(brasa.global_position) == Mapa.CRUZAMENTO, 240))
	await _mover(Vector2(1100, 1995))
	await _mover(Vector2(1740, 1995))
	await _mover(Vector2(1740, 2163))
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(564, 627))
	_comando_do_brasa()
	var espera: Vector2 = brasa.global_position
	assert(_progresso.brasa_area_espera == TRILHA)
	assert(cena.enemy.take_damage(25))
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(564, 627))
	await _mover(Vector2(768, 2163))
	await _mover(Mapa.CRUZ)
	await _mover(Vector2(-408, 1290))
	assert(Mapa.TRILHA not in cena.mundo.ids_carregados())
	assert(brasa.global_position.is_equal_approx(espera))
	await _mover(Mapa.CRUZ)
	await _mover(Vector2(768, 687))
	assert(not is_instance_valid(setor_quintal) and cena.door != null)
	assert(cena.mundo.get_node("TerrenoGlobal/Grama") == grama)
	assert(grama.get_cell_atlas_coords(abaixo_da_divisa) == variacao)
	assert(_progresso.itens_do_bau(QUINTAL) == conteudo)
	await _caminhar_do_quintal_a_trilha()
	assert(cena.enemy.health == 85 and not _progresso.trilha_concluida())
	assert(cena == current_scene and cena.player == kiro and cena.brasa == brasa)
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(420, 627))
	await _quadros(2)
	assert(_progresso.posicao_exterior.is_equal_approx(kiro.global_position))
	physics_frame.disconnect(medir)
	print("Pico de física durante a exploração: %.2f ms" % (pico[0] * 1000.0))
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)


func _conferir_mundo_retomado() -> void:
	_conferir_retomada(TRILHA)
	var cena := current_scene
	var arquivo := ConfigFile.new()
	assert(arquivo.load(_progresso.ARQUIVO) == OK)
	assert(cena.player.global_position.is_equal_approx(arquivo.get_value("partida", "posicao_exterior")))
	assert(cena.player.global_position.distance_to(Mapa.TRILHA_ORIGEM + Vector2(420, 627)) < 9.0)
	assert(cena.enemy.health == 85 and _progresso.xp_total == XP_APOS_TREINO)
	assert(cena.brasa.global_position.is_equal_approx(_progresso.brasa_posicao_espera))
	assert(_progresso.espada_equipada() and _progresso.brasa_area_espera == TRILHA)


func _conferir_mundo_migrado() -> void:
	_conferir_retomada(TRILHA)
	assert(current_scene.player.global_position.is_equal_approx(Mapa.posicao_antiga(TRILHA, 1)))
	assert(current_scene.brasa.global_position.is_equal_approx(_progresso.brasa_posicao_espera))
	assert(Mapa.setor_em(current_scene.brasa.global_position) == Mapa.TRILHA)
	assert(current_scene.enemy.health == Sentinela.MAX_HEALTH)
	assert(_progresso.espada_equipada() and _progresso.xp_total == XP_APOS_TREINO)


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

	await _mover(Mapa.TRILHA_ORIGEM + Vector2(478, 627))
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(478, 418))
	assert(await _esperar(func(): return inimigo.global_position.distance_to(jogador.global_position) < 375.0))
	assert(not inimigo.visible and inimigo.state == Sentinela.State.PATROL)
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(478, 620))
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(746, 620))
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(746, 497))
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
	_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TREINO, true, true)
	assert(current_scene.player.health == 100 and _progresso.desvio_descoberto)


func _testar_busca() -> void:
	_conferir_retomada(TRILHA)
	var jogador = current_scene.player
	var inimigo: Sentinela = current_scene.enemy
	jogador.global_position = Mapa.TRILHA_ORIGEM + Vector2(680, 417)
	assert(await _esperar(func(): return inimigo.state == Sentinela.State.CHASE))
	var ultima_posicao := inimigo.last_seen
	jogador.global_position = Mapa.TRILHA_ORIGEM + Vector2(476, 417)
	assert(await _esperar(func(): return inimigo.state == Sentinela.State.SEARCH, 30))
	assert(inimigo.last_seen == ultima_posicao and not inimigo.visible)
	assert(await _esperar(func(): return inimigo.state == Sentinela.State.RETURN, 170))
	assert(await _esperar(func(): return inimigo.state == Sentinela.State.PATROL, 420))
	jogador.global_position = Mapa.TRILHA_ORIGEM + Vector2(151, 627)
	await _quadros(2)
	assert(_progresso.salvar(false))


func _vencer_trilha() -> void:
	await _entrar_na_trilha()
	var jogador = current_scene.player
	var inimigo: Sentinela = current_scene.enemy
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(784, 627))
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(784, 460))
	_progresso.relogio.segundos = Relogio.HORA_INICIAL
	var usou_furia := false
	for tentativa in range(10):
		if inimigo.state == Sentinela.State.DEFEATED:
			break
		assert(await _esperar(func(): return not jogador.is_in_reaction(), 65))
		for ajuste in 12:
			if jogador.global_position.distance_to(inimigo.global_position) <= 57.0:
				break
			var aproximacao: Vector2 = jogador.global_position.direction_to(inimigo.global_position)
			var eixo := Vector2.RIGHT if absf(aproximacao.x) >= absf(aproximacao.y) else Vector2.DOWN
			await _mover(jogador.global_position + eixo * signf(aproximacao.dot(eixo)) * 22.0)
		jogador.look_at_point(inimigo.global_position)
		if jogador.fury == jogador.MAX_FURY:
			_acao(KEY_G, 4)
			assert(jogador.fury == 0.0)
			await _quadros(34)
			usou_furia = true
		else:
			await _atacar()
	_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TRILHA, true, true)
	assert(inimigo.state == Sentinela.State.DEFEATED and usou_furia)
	assert(_progresso.nivel() == 2 and _progresso.trilha_concluida())
	assert(jogador.dodge_cost() == 18 and current_scene.hud._xp_reward == 60)
	assert(_progresso.concluir_trilha() == 0)
	assert(not _progresso.salvamento_pendente)


func _conferir_trilha_salva() -> void:
	_conferir_retomada(TRILHA)
	_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TRILHA, true, true)
	assert(current_scene.hud._complete and "Nível 2" in current_scene.hud._progress)
	assert(current_scene.hud._xp_reward == 0 and _progresso.desvio_descoberto)
	assert(not is_instance_valid(current_scene.enemy))
	assert(current_scene.player.dodge_cost() == 18)
	current_scene.player.take_damage(12)
	await _quadros(35)
	var vida: int = current_scene.player.health
	assert(vida < 100)
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(810, 620))
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(151, 620))
	await _voltar_da_trilha_ao_quintal()
	assert(current_scene._exit_in_range() == _progresso.Area.CASA, "Porta a partir de %s, setores %s, câmera %s, porta %s" % [
		current_scene.player.global_position, current_scene.mundo.ids_carregados(),
		current_scene.camera.get_screen_center_position(), current_scene.door
	])
	_acao(KEY_E, 0)
	assert(await _esperar(func(): return current_scene != null and current_scene.scene_file_path == CASA))
	_conferir_retomada(CASA)
	_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TRILHA, true, true)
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
	assert(relogio.segundos >= Relogio.HORA_INICIAL)
	var cena := current_scene
	var jogador = cena.player
	var inimigo: Sentinela = cena.enemy
	inimigo.global_position = Mapa.TRILHA_ORIGEM + Vector2(975, 419)
	jogador.global_position = Mapa.TRILHA_ORIGEM + Vector2(656, 419)
	var meio_da_transicao := Relogio.INICIO_CHUVA + Relogio.TRANSICAO_CHUVA / 2.0

	relogio.segundos = Relogio.INICIO_CHUVA - 600
	await _quadros(2)
	assert(inimigo.visible and not cena.chuva.visible and not cena.hud._raining)
	var luz_seca: Color = cena.luz_do_mundo.color

	relogio.segundos = roundi(meio_da_transicao)
	await _quadros(2)
	assert(cena.chuva.intensidade > 0.45 and cena.chuva.intensidade < 0.55)
	var som_intermedio: float = cena.chuva.get_node("Som").volume_db
	relogio.segundos = Relogio.INICIO_CHUVA + 30 * 60
	await _quadros(2)
	assert(not inimigo.visible and cena.chuva.visible and cena.hud._raining)
	assert(cena.chuva.get_node("Som").volume_db > som_intermedio)
	assert(cena.luz_do_mundo.color.get_luminance() < luz_seca.get_luminance())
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
	jogador.global_position = Mapa.TRILHA_ORIGEM + Vector2(151, 627)
	await _voltar_da_trilha_ao_quintal()
	assert(current_scene == cena and not cena.chuva.visible)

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


func _conferir_hora_reaberta(destino: int) -> void:
	assert(current_scene.scene_file_path == MUNDO and current_scene.area == destino)
	var relogio = _progresso.relogio
	var salvo := _ler_hora_salva()
	assert(relogio.segundos >= salvo and relogio.segundos - salvo <= 12)
	assert(current_scene.hud._world_clock.begins_with(relogio.texto_hora()))


func _testar_infusoes() -> void:
	_conferir_retomada(CASA)
	_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TRILHA, true, true)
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
	_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TRILHA, true, true)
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
	var cena := current_scene
	var relogio = _progresso.relogio
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(564, 627))
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(564, 690))
	_acao(KEY_E, 0)
	assert(_progresso.brasa_recrutado)
	var brasa = cena.brasa
	var jogador = cena.player
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(490, 627))
	await _mover(Mapa.TRILHA_ORIGEM + Vector2(490, 200))
	await _mover(Vector2(2176, 1736))
	await _mover(Vector2(2176, 1290))
	# A derrota da Sentinela libera a grama fora da porteira, nas duas divisas.
	for corpo: CharacterBody2D in [jogador, brasa]:
		assert(not corpo.test_move(Transform2D(0.0, Vector2(2500, 1600)), Vector2.UP * 140.0))
	await _mover(Vector2(2176, 1430))
	await _mover(Vector2(2400, 1430))
	assert(cena.area == MARGEM)
	assert(await _esperar(func(): return brasa.global_position.x > Mapa.MARGEM_ORIGEM.x, 240))
	await _mover(Vector2(2176, 1430))
	await _mover(Vector2(2176, 1290))
	await _mover(Vector2(2290, 1290))

	# Em 11:20 locais o rio já avisa sobre a cheia, enquanto o Vale marca 10:20.
	relogio.segundos = 10 * 3600 + 20 * 60
	await _quadros(2)
	var hora_global: int = relogio.segundos
	await _mover(Vector2(2340, 1290))
	assert(current_scene == cena and cena.brasa == brasa and cena.player == jogador)
	assert(cena.area == MARGEM and relogio.segundos - hora_global < 75 and cena.hud._time_offset == "+1 h")
	assert(cena.hud._world_clock.begins_with("11:20"))
	assert(cena.margem.estado == Relogio.Vau.SUBINDO and cena.margem.bloqueio.disabled)
	assert(await _esperar(func(): return brasa.global_position.distance_to(jogador.global_position) < 68.0, 300))
	await _mover(Vector2(2228, 1290))
	assert(cena.area == QUINTAL and cena.hud._time_offset != "+1 h")
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(150, 521))
	assert(cena.area == MARGEM)

	# Ambos são afastados se a água subir durante a travessia.
	relogio.segundos = 10 * 3600 + 24 * 60
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(565, 521))
	brasa.reposicionar(Mapa.MARGEM_ORIGEM + Vector2(600, 522))
	relogio.segundos = 10 * 3600 + 30 * 60
	await _quadros(3)
	assert(jogador.global_position.x - Mapa.MARGEM_ORIGEM.x <= 500)
	assert(brasa.global_position.x - Mapa.MARGEM_ORIGEM.x >= 670)
	assert(cena.margem.estado == Relogio.Vau.ALAGADO and not cena.margem.bloqueio.disabled)
	assert(not cena.margem.ligacao.enabled)
	await _atravessar_ponte_alta()
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(813, 270))
	assert(await _esperar(func(): return brasa.global_position.distance_to(jogador.global_position) < 100.0, 420))
	_acao(KEY_E, 0)
	assert(_progresso.inscricao_iluminada and cena.margem.inscricao_acesa)
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(813, 223))
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(1065, 223))
	_acao(KEY_E, 0)
	assert(_progresso.portao_margem_aberto and cena.margem.portao_aberto)
	_conferir_estado_margem()


func _testar_margem_retomada() -> void:
	_conferir_retomada(MARGEM)
	_conferir_estado_margem()
	assert(current_scene.margem.estado == Relogio.Vau.ALAGADO and not current_scene.margem.bloqueio.disabled)
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(383, 220))
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(383, 521))
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(465, 521))
	_evento_tecla(KEY_D, true)
	await _quadros(55)
	_evento_tecla(KEY_D, false)
	assert(current_scene.player.global_position.x - Mapa.MARGEM_ORIGEM.x < 503)
	var brasa = current_scene.brasa
	var jogador = current_scene.player
	var inicio_do_rio: float = Mapa.MARGEM_ORIGEM.x + current_scene.margem.RIO.position.x
	brasa.reposicionar(Mapa.MARGEM_ORIGEM + Vector2(700, 516))
	assert(await _esperar(func(): return brasa.global_position.x < inicio_do_rio and brasa.global_position.distance_to(jogador.global_position) < 70, 540))

	# Um ponto gravado no vau é corrigido ao retomar em horário de cheia.
	_progresso.posicao_exterior = Mapa.MARGEM_ORIGEM + Vector2(551, 521)
	assert(_progresso.salvar(false))


func _testar_margem_apos_cheia() -> void:
	_conferir_retomada(MARGEM)
	_conferir_estado_margem()
	var cena := current_scene
	assert(cena.player.global_position.is_equal_approx(Mapa.MARGEM_ORIGEM + Vector2(479, 521)))
	_progresso.relogio.segundos = 13 * 3600
	await _quadros(3)
	assert(cena.hud._world_clock.begins_with("14:00"))
	assert(cena.margem.estado == Relogio.Vau.BAIXO and cena.margem.bloqueio.disabled and cena.margem.ligacao.enabled)
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(842, 521))
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(842, 219))
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(1065, 219))
	await _mover(Vector2(3369, 646))
	await _mover(Vector2(2016, 646))
	await _mover(Vector2(2016, 1290))
	await _mover(Vector2(768, 1290))
	await _mover(Vector2(768, 687))
	assert(current_scene == cena)
	_acao(KEY_E, 0)
	await scene_changed
	_conferir_retomada(CASA)
	assert(_progresso.portao_margem_aberto and _progresso.infusoes == 1)
	assert(current_scene.brasa.visible and current_scene.brasa._target == current_scene.player)


func _testar_brasa_espera() -> void:
	_conferir_retomada(CASA)
	assert(_progresso.brasa_recrutado and _progresso.brasa_area_espera == _progresso.BRASA_SEGUINDO)
	assert(current_scene.brasa.visible and current_scene.hud._brasa_command_enabled)
	assert(current_scene.brasa.global_position.distance_to(current_scene.player.global_position) < 65.0)
	await _conferir_caminho_do_brasa(Vector2(432, 252), Vector2(644, 251))
	_comando_do_brasa()
	var posicao: Vector2 = current_scene.brasa.global_position
	assert(_progresso.brasa_area_espera == _progresso.Area.CASA)
	assert(current_scene.hud._brasa_command == "Brasa · Seguir")
	await _mover(Vector2(644, 410))
	await _mover(Vector2(500, 410))
	await _mover(Vector2(500, 454))
	assert(current_scene.brasa.global_position.is_equal_approx(posicao))
	_acao(KEY_E, 0)
	await scene_changed
	await _quadros(2)
	_conferir_retomada(QUINTAL)
	assert(not current_scene.brasa.visible and not current_scene.hud._brasa_command_enabled)
	assert(_progresso.brasa_posicao_espera.is_equal_approx(posicao))


func _testar_brasa_retomado() -> void:
	_conferir_retomada(QUINTAL)
	assert(not current_scene.brasa.visible and not current_scene.hud._brasa_command_enabled)
	assert(_progresso.brasa_area_espera == _progresso.Area.CASA)
	var posicao: Vector2 = _progresso.brasa_posicao_espera
	_comando_do_brasa()
	assert(_progresso.brasa_area_espera == _progresso.Area.CASA)
	await _mover(Vector2(768, 687))
	assert(current_scene._exit_in_range() == _progresso.Area.CASA)
	_acao(KEY_E, 0)
	await scene_changed
	await _quadros(2)
	_conferir_retomada(CASA)
	var brasa = current_scene.brasa
	assert(brasa.visible and brasa.global_position.is_equal_approx(posicao))
	_comando_do_brasa()
	assert(brasa._target == current_scene.player and _progresso.brasa_area_espera == _progresso.BRASA_SEGUINDO)
	assert(current_scene.hud._brasa_command == "Brasa · Esperar")
	await _mover(Vector2(500, 455))
	assert(current_scene._exit_in_range() == _progresso.Area.QUINTAL)
	_acao(KEY_E, 0)
	await scene_changed
	await _quadros(2)
	_conferir_retomada(QUINTAL)
	assert(current_scene.brasa.visible)
	assert(current_scene.brasa.global_position.distance_to(current_scene.player.global_position) < 65.0)
	await _conferir_caminho_do_brasa(Vector2(400, 515), Vector2(500, 733))
	await _conferir_colisao_da_lenha()
	_conferir_obstaculo_do_brasa(current_scene.mundo.obter(Mapa.QUINTAL, "Solidos/RochaSouth"), Vector2(419, 740), Vector2(550, 740))
	await _conferir_caminho_do_brasa(Vector2(419, 740), Vector2(550, 740))
	_conferir_obstaculo_do_brasa(current_scene.mundo.obter(Mapa.QUINTAL, "Solidos/BarrilEsquerdo"), Vector2(1238, 620), Vector2(1238, 655))
	_conferir_obstaculo_do_brasa(current_scene.mundo.obter(Mapa.QUINTAL, "Solidos/BarrilDireito"), Vector2(1291, 780), Vector2(1291, 756))
	await _conferir_caminho_do_brasa(Vector2(1227, 623), Vector2(1280, 772))


func _comando_do_brasa() -> void:
	_acao(KEY_B, 0, current_scene.hud._brasa_button().get_center())


func _conferir_colisao_da_lenha() -> void:
	var solidos := current_scene.mundo.obter(Mapa.QUINTAL, "Solidos") as StaticBody2D
	var lenha := solidos.get_node("Lenha")
	var origem := Vector2(300, 451)
	var ate_a_borda := Vector2(0, 37)
	for personagem: CharacterBody2D in [current_scene.player, current_scene.brasa]:
		var batida := KinematicCollision2D.new()
		assert(personagem.test_move(Transform2D(0, origem), ate_a_borda, batida))
		assert(batida.get_collider() == solidos)
		assert(solidos.shape_owner_get_owner(solidos.shape_find_owner(batida.get_collider_shape_index())) == lenha)
	await _conferir_caminho_do_brasa(origem, Vector2(275, 677))


func _conferir_obstaculo_do_brasa(obstaculo: Node2D, origem: Vector2, destino: Vector2) -> void:
	var brasa = current_scene.brasa
	var jogador = current_scene.player
	var solidos := obstaculo.get_parent() as StaticBody2D
	var deslocamento := destino - origem
	var inicio := Transform2D(0.0, origem)
	var contato_kiro := KinematicCollision2D.new()
	var contato_brasa := KinematicCollision2D.new()
	assert(jogador.test_move(inicio, deslocamento, contato_kiro))
	assert(brasa.test_move(inicio, deslocamento, contato_brasa))
	assert(contato_kiro.get_collider() == solidos and contato_brasa.get_collider() == solidos)
	assert(solidos.shape_owner_get_owner(solidos.shape_find_owner(contato_kiro.get_collider_shape_index())) == obstaculo)
	assert(contato_brasa.get_travel().is_equal_approx(contato_kiro.get_travel()))
	jogador.global_position = origem
	brasa.chegar_com(jogador, deslocamento)
	assert(brasa.global_position.is_equal_approx(origem + contato_kiro.get_travel()))


func _conferir_caminho_do_brasa(origem: Vector2, destino: Vector2) -> void:
	var brasa = current_scene.brasa
	var jogador = current_scene.player
	brasa.reposicionar(origem)
	jogador.global_position = destino
	assert(brasa.test_move(brasa.global_transform, destino - origem))
	assert(await _esperar(func(): return brasa.global_position.distance_to(jogador.global_position) < 70.0, 360))


func _atravessar_ponte_alta() -> void:
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(383, 521))
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(383, 218))
	await _mover(Mapa.MARGEM_ORIGEM + Vector2(813, 218))


func _conferir_estado_margem() -> void:
	_conferir(_progresso.Etapa.CONCLUIDA, XP_APOS_TRILHA, true, true)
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
	for quadro in maxi(300, ceili(deslocamento.length() / (Kiro.SPEED / 60.0)) + 90):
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


func _testar_propriedade() -> void:
	assert(current_scene.scene_file_path == CASA)
	var relogio = _progresso.relogio
	relogio.segundos = 12 * 3600
	await _quadros(2)
	assert(not current_scene.get_node("FogoDaLareira").visible)
	assert(not current_scene.get_node("LuzDaLareira").enabled)
	relogio.segundos = 22 * 3600
	await _quadros(2)
	assert(current_scene.get_node("FogoDaLareira").visible)
	assert(current_scene.get_node("LuzDaLareira").enabled)
	var xp: int = _progresso.xp_total
	var itens: Array = _progresso.itens_de_kiro().duplicate(true)
	_progresso.registrar_vida(40)
	current_scene.player.health = 40
	current_scene.player.global_position = Vector2(347, 335)
	await _quadros(2)
	assert(current_scene._pode_descansar())
	_acao(KEY_E, 0)
	await _quadros(2)
	assert(current_scene.player.health == Kiro.MAX_HEALTH)
	assert(_progresso.vida == Kiro.MAX_HEALTH)
	assert(_progresso.xp_total == xp and _progresso.itens_de_kiro() == itens)
	assert(not current_scene._pode_descansar())
	current_scene.player.global_position = Vector2(500, 448)
	await _quadros(2)
	_acao(KEY_E, 0)
	await scene_changed
	await _quadros(2)
	assert(current_scene.scene_file_path == MUNDO)
	var luzes: Node = current_scene.mundo.obter(Mapa.QUINTAL, "IluminacaoDaPropriedade")
	assert(is_instance_valid(luzes))
	assert(luzes.get_child_count() == 9)
	for luz: PointLight2D in luzes.get_children():
		assert(luz.enabled)
	relogio.segundos = 12 * 3600
	await _quadros(2)
	for luz: PointLight2D in luzes.get_children():
		assert(not luz.enabled)
	assert(current_scene.mundo.obter(Mapa.QUINTAL, "Actors/OcultacaoCasa") != null)
	assert(current_scene.mundo.obter(Mapa.QUINTAL, "Actors/Bau") != null)
	assert(current_scene.mundo.obter(Mapa.QUINTAL, "Actors/Boneco") != null)
