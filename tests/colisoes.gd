extends SceneTree

const Mapa := preload("res://scripts/mapa_exterior.gd")
const Margem := preload("res://scripts/margem_leste.gd")
const Relogio := preload("res://scripts/relogio_do_mundo.gd")
const PASSO := 24.0

var jogo: Node2D
var kiro: CharacterBody2D
var forma: CollisionShape2D
var progresso: Node
var falhas := 0
var sondagens := 0
var obstaculos := 0


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	var dados := OS.get_environment("CASTLE_TEST_DATA_HOME")
	if dados.is_empty() or not OS.get_user_data_dir().begins_with(dados + "/"):
		push_error("Use um salvamento temporário para a auditoria de colisões.")
		quit(1)
		return
	progresso = root.get_node("Progresso")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await scene_changed
	await _quadros()
	_atualizar_cena()
	_conferir_solidos(jogo.get_node("Solidos"))
	_conferir_limite(Rect2(123, 132, 756, 385), false, "interior")
	for i in 8:
		var angulo := i * TAU / 8.0
		var direcao := Vector2(roundf(cos(angulo)), roundf(sin(angulo)))
		var inicio := Vector2(523, 390)
		kiro.global_position = inicio
		await _quadros()
		await _pressionar(direcao, 9)
		var caminho := kiro.global_position - inicio
		_verificar(caminho.dot(direcao.normalized()) > 24.0 and absf(caminho.cross(direcao.normalized())) < 1.0,
			"piso livre não aceita a direção %s" % direcao)
	kiro.global_position = Vector2(500, 448)
	await _quadros()
	await _pressionar(Vector2.DOWN, 36)
	_verificar(jogo.scene_file_path.ends_with("casa_de_kiro.tscn"), "andar não deve acionar a porta interna")
	# A entrada e a saída são por interação, com a colisão física mantida.
	kiro.global_position = Vector2(500, 448)
	await _quadros()
	_verificar(jogo._exit_in_range() == Mapa.FORA, "a porta interna deve alcançar Kiro antes do batente")
	_acao(&"interact")
	await scene_changed
	await _quadros()
	_atualizar_cena()

	var mundo: Node = jogo.mundo
	for id: StringName in Mapa.SETORES:
		mundo._montar_imediatamente(id)
	# Mantém os sete setores montados para sondar o terreno com a física real.
	jogo.set_physics_process(false)
	if is_instance_valid(jogo.enemy):
		jogo.enemy.set_physics_process(false)
	await _quadros()
	for id: StringName in Mapa.SETORES:
		var solidos: Node = mundo.obter(id, "Solidos")
		if solidos:
			_conferir_solidos(solidos)
		_conferir_limite(Mapa.SETORES[id].limites, true, str(id))
	_conferir_obstaculos_do_quintal(mundo)
	_conferir_portao(mundo, false, Mapa.PASSAGENS[0])
	_conferir_portao(mundo, false, Mapa.PASSAGENS[3])
	_conferir_portao(mundo, false, Mapa.PASSAGENS[6])
	_conferir_rio(false)
	var portao := Mapa.MARGEM_ORIGEM + Vector2(1065, 280)
	_verificar(_bloqueia(portao, Vector2(0, -64)), "atravessou a folha fechada do portão")
	_verificar(_livre(Vector2(1231, 270)), "a copa do carvalho não é o tronco")
	_verificar(_livre(Vector2(750, 380)), "o telhado não pode bloquear o espaço atrás da casa")

	progresso.registrar_bau(Mapa.FORA, true)
	_verificar(progresso.transferir_item(Mapa.FORA, true, 0) == progresso.Transferencia.OK,
		"não foi possível preparar o inventário para abrir as passagens")
	progresso.equipar_espada()
	progresso.registrar_golpe_no_boneco()
	progresso.concluir_trilha()
	progresso.abrir_portao_margem()
	mundo.atualizar_passagens()
	jogo.margem.atualizar_marcos(true, false)
	await _quadros()
	_verificar(not _bloqueia(portao, Vector2(0, -64)), "a folha aberta do portão ainda bloqueia")
	for passagem: Dictionary in Mapa.PASSAGENS:
		var normal: Vector2 = passagem.eixo
		var origem: Vector2 = passagem.ponto - normal * 54.0
		_verificar(_livre(origem) and not _bloqueia(origem, normal * 108.0),
			"passagem aberta bloqueada: %s" % str(passagem.setores))

	jogo.margem.atualizar_vau(Relogio.Vau.ALAGADO, kiro, null)
	await _quadros()
	_conferir_rio(true)

	# Executa a movimentação normal em 8 direções e a esquiva contra a fachada.
	# A posição inicial é livre mesmo para a aproximação diagonal mais longa.
	for sentido: Vector2 in [Vector2.UP, Vector2(-1, -1), Vector2(1, -1)]:
		kiro.global_position = Vector2(768, 755) - Vector2(sentido.x * 54.0, 0)
		await _quadros()
		await _pressionar(sentido, 34)
		_verificar(kiro.global_position.y >= 683.0, "Kiro entrou no batente externo andando: %s" % sentido)
		kiro.stamina = 100.0
		await _pressionar(sentido, 16, true)
		_verificar(kiro.global_position.y >= 683.0, "Kiro entrou no batente externo em esquiva: %s" % sentido)

	kiro.global_position = Vector2(768, 710)
	await _quadros()
	_verificar(not _bloqueia(Vector2(768, 710), Vector2(0, 81)), "os degraus devem continuar transitáveis")
	kiro.global_position = Vector2(768, 690)
	await _quadros()
	_verificar(jogo._exit_in_range() == 0, "a porta externa deve alcançar Kiro antes do batente")
	_acao(&"interact")
	await scene_changed
	await _quadros()
	_atualizar_cena()
	_verificar(jogo.scene_file_path.ends_with("casa_de_kiro.tscn"), "interagir no alpendre deve abrir a casa")
	_verificar(_livre(kiro.global_position), "o retorno para dentro deve nascer em piso livre")
	print("AUDITORIA: %d obstáculos, %d sondagens, %d falhas" % [obstaculos, sondagens, falhas])
	if not falhas:
		print("PASS colisoes")
	quit(1 if falhas else 0)


func _atualizar_cena() -> void:
	jogo = current_scene
	kiro = jogo.player
	forma = kiro.get_node("CollisionShape2D")


func _quadros(total := 3) -> void:
	for i in total:
		await physics_frame


func _acao(nome: StringName) -> void:
	var evento := InputEventAction.new()
	evento.action = nome
	evento.pressed = true
	Input.parse_input_event(evento)
	evento = evento.duplicate()
	evento.pressed = false
	Input.parse_input_event(evento)


func _pressionar(direcao: Vector2, quadros: int, esquiva := false) -> void:
	var acoes: Array[StringName] = []
	if direcao.x < 0:
		acoes.append(&"move_left")
	elif direcao.x > 0:
		acoes.append(&"move_right")
	if direcao.y < 0:
		acoes.append(&"move_up")
	elif direcao.y > 0:
		acoes.append(&"move_down")
	for acao: StringName in acoes:
		Input.action_press(acao)
	if esquiva:
		kiro.start_dodge()
	await _quadros(quadros)
	for acao: StringName in acoes:
		Input.action_release(acao)
	await _quadros(2)


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHA ", mensagem)


func _contatos(ponto: Vector2) -> Array[Dictionary]:
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma.shape
	consulta.transform = Transform2D(0, ponto + forma.position)
	consulta.collision_mask = kiro.collision_mask
	return kiro.get_world_2d().direct_space_state.intersect_shape(consulta, 16)


func _livre(ponto: Vector2) -> bool:
	return _contatos(ponto).is_empty()


func _bloqueia(origem: Vector2, delta: Vector2) -> bool:
	sondagens += 1
	return kiro.test_move(Transform2D(0, origem), delta)


func _conferir_solidos(corpo: Node) -> void:
	for colisor: Node in corpo.get_children():
		var centro: Vector2
		if colisor is CollisionShape2D:
			if colisor.disabled:
				continue
			centro = colisor.global_position
		elif colisor is CollisionPolygon2D:
			if colisor.disabled:
				continue
			var partes := Geometry2D.triangulate_polygon(colisor.polygon)
			if partes.size() < 3:
				_verificar(false, "polígono inválido em %s" % colisor.get_path())
				continue
			centro = colisor.to_global((colisor.polygon[partes[0]] + colisor.polygon[partes[1]] + colisor.polygon[partes[2]]) / 3.0)
		else:
			continue
		obstaculos += 1
		_verificar(_contatos(centro + Vector2(0, 5)).any(func(choque: Dictionary) -> bool:
			return choque.collider == corpo and corpo.shape_owner_get_owner(corpo.shape_find_owner(choque.shape)) == colisor
		), "colisor inativo ou fora da máscara de Kiro: %s" % colisor.get_path())
		for direcao in 8:
			var vetor := Vector2.RIGHT.rotated(direcao * TAU / 8.0)
			for raio: float in [24.0, 48.0, 96.0, 160.0, 280.0]:
				var origem := centro + vetor * raio + Vector2(0, 5)
				if _livre(origem):
					_verificar(_bloqueia(origem, -vetor * raio), "travessia de %s a partir de %s" % [colisor.name, origem])
					break


func _conferir_limite(limite: Rect2, exterior: bool, nome: String) -> void:
	for normal: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		var tangente := normal.orthogonal()
		var meio := limite.get_center() + normal * (limite.size * normal.abs()).length() * 0.5
		var metade := (limite.size * tangente.abs()).length() * 0.5
		for i in range(1, ceili(2.0 * metade / PASSO)):
			var ponto := meio + tangente * (-metade + i * PASSO)
			var de := ponto - normal * 29.0
			var para := ponto + normal * 29.0
			if (exterior and Mapa.setor_em(para) != &"") or not _livre(de):
				continue
			_verificar(_bloqueia(de, para - de), "escape no limite %s, %s, direção %s" % [nome, ponto, normal])


func _conferir_obstaculos_do_quintal(mundo: Node) -> void:
	var bau: Node = mundo.obter(Mapa.QUINTAL, "Actors/Bau")
	var boneco: Node = mundo.obter(Mapa.QUINTAL, "Actors/Boneco")
	for posicao: Vector2 in [bau.global_position, boneco.global_position]:
		_verificar(_bloqueia(posicao + Vector2(0, 40), Vector2(0, -75)), "baú ou boneco sem colisão em %s" % posicao)


func _conferir_portao(mundo: Node, aberto: bool, passagem: Dictionary) -> void:
	var faixa: Vector2 = mundo._faixa_da_passagem(passagem)
	var normal: Vector2 = passagem.eixo
	var tangente := normal.orthogonal().abs()
	var meio: Vector2 = normal * passagem.ponto.dot(normal)
	for p: float in [faixa.x + 35.0, passagem.ponto.dot(tangente), faixa.y - 35.0]:
		var origem := meio + tangente * p - normal * 25.0
		if _livre(origem):
			_verificar(_bloqueia(origem, normal * 55.0) != aberto, "portão %s com estado físico errado em %s" % [passagem.regra, origem])


func _conferir_rio(alagado: bool) -> void:
	for y: float in [48.0, 180.0, 216.0, 250.0, 350.0, 473.0, 516.0, 560.0, 650.0, 735.0, 747.0]:
		var de := Mapa.MARGEM_ORIGEM + Vector2(480, y)
		var direita := Vector2(220, 0)
		var atravessavel := y == 216.0 or (y == 516.0 and not alagado)
		for direcao in [1, -1]:
			var origem := de if direcao > 0 else de + direita
			_verificar(_bloqueia(origem, direita * direcao) != atravessavel, "rio em y=%s, alagado=%s, direção=%s" % [y, alagado, direcao])
