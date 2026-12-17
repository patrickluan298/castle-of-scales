extends Node2D

signal setor_montado(id: StringName)
signal setor_desmontando(id: StringName)

const Mapa := preload("res://scripts/mapa_exterior.gd")
const Infra := preload("res://scripts/infraestrutura_mapa.gd")
const RecursoVale := preload("res://scripts/recurso_vale.gd")
const Terreno := preload("res://scripts/terreno_exterior.gd")
const PROPRIEDADE := preload("res://scenes/arredores_de_kiro.tscn")
const PORTEIRA := preload("res://assets/sprites/environments/mundo/porteira.png")

# Antecipação cobre a margem da câmera e mais de um segundo de esquiva.
const ANTECEDENCIA := 484.0
const MARGEM_DESCARREGAR := 192.0
const ESPESSURA_DIVISA := 22.0
const MARGEM_NAV := 28.0
const ESPACAMENTO_NAV := 120.0
const LIMITE_CENAS_EM_CACHE := 4

var _indice := Infra.new()
var _setores: Dictionary = {}
var _solicitados: Dictionary = {}
var _falhas: Dictionary = {}
var _repetir_em: Dictionary = {}
var _painel: Label
var _tempo_debug := 0.0
var _tempo_estado := 0.0
var _posicao_debug := Vector2.ZERO
var _cenas_em_cache := {Mapa.QUINTAL: PROPRIEDADE}
var _terreno := Terreno.new()
var _atores: Node2D
var _conexoes: Array[Dictionary] = []
var _viewport: Viewport
var _snap_dos_vertices := false
var _snap_das_transformacoes := false


func iniciar(atores: Node2D, posicao: Vector2, camera: Camera2D) -> void:
	_atores = atores
	_indice.configurar(Mapa.SETORES)
	_viewport = get_viewport()
	_snap_dos_vertices = _viewport.snap_2d_vertices_to_pixel
	_snap_das_transformacoes = _viewport.snap_2d_transforms_to_pixel
	# Snap por vértice pode arredondar em sentidos opostos os quadrantes adjacentes.
	_viewport.snap_2d_vertices_to_pixel = false
	_viewport.snap_2d_transforms_to_pixel = true
	_terreno.iniciar(self, atores)
	_criar_debug()
	var limites: Rect2 = Mapa.SETORES[Mapa.QUINTAL].limites
	for setor: Dictionary in Mapa.SETORES.values():
		limites = limites.merge(setor.limites)
	camera.limit_left = floori(limites.position.x)
	camera.limit_top = floori(limites.position.y)
	camera.limit_right = ceili(limites.end.x)
	camera.limit_bottom = ceili(limites.end.y)
	camera.reset_smoothing()
	for passagem: Dictionary in Mapa.PASSAGENS:
		_criar_conexao(passagem)
	camera.force_update_scroll()
	var vista := _retangulo_visivel(camera, posicao).merge(_retangulo_visivel(camera, camera.get_screen_center_position()))
	_terreno.atualizar(vista)
	for id: StringName in _prioridade(vista.grow(ANTECEDENCIA), posicao):
		_montar_imediatamente(id)
	atualizar_passagens()


func preparar_posicao(posicao: Vector2, camera: Camera2D) -> void:
	camera.force_update_scroll()
	var vista := _retangulo_visivel(camera, posicao).merge(_retangulo_visivel(camera, camera.get_screen_center_position()))
	_terreno.atualizar(vista)
	for id: StringName in _prioridade(vista.grow(ANTECEDENCIA), posicao):
		_montar_imediatamente(id)
	atualizar_passagens()


func atualizar(
	camera: Camera2D, posicao: Vector2, velocidade: Vector2, retidos: Array[Vector2], seguidor: Vector2
) -> void:
	_posicao_debug = posicao
	var vista := _retangulo_visivel(camera, camera.get_screen_center_position())
	_terreno.atualizar(vista)
	var perto_de_kiro := Rect2(posicao - Vector2.ONE * 112.0, Vector2.ONE * 224.0)
	# A lista urgente também protege o primeiro quadro de uma travessia rápida.
	var imediatos := vista.grow(64.0).merge(perto_de_kiro)
	for id: StringName in _prioridade(imediatos, posicao):
		_montar_imediatamente(id)
	var previsao := vista.grow(MARGEM_NAV)
	previsao.position += velocidade.limit_length(435.0)
	var proximos := vista.grow(ANTECEDENCIA).merge(previsao).merge(imediatos)
	if seguidor.is_finite():
		var trajeto := Rect2(posicao.min(seguidor), (posicao - seguidor).abs()).grow(72.0)
		proximos = proximos.merge(trajeto)
	var vizinhanca := proximos.grow(MARGEM_DESCARREGAR)
	var candidatos := _prioridade(proximos, posicao)
	for id: StringName in candidatos:
		if not _setores.has(id) and _preparar(id):
			break
	for id: StringName in _solicitados.keys():
		if id not in candidatos:
			var caminho: String = Mapa.SETORES[id].cena
			match ResourceLoader.load_threaded_get_status(caminho):
				ResourceLoader.THREAD_LOAD_LOADED:
					_guardar_cena(id, ResourceLoader.load_threaded_get(caminho) as PackedScene)
					_solicitados.erase(id)
				ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
					_solicitados.erase(id)
	for id: StringName in _setores.keys():
		var limites: Rect2 = Mapa.SETORES[id].limites
		if limites.intersects(vizinhanca) or retidos.any(func(p: Vector2) -> bool: return limites.has_point(p)):
			continue
		_desmontar(id)


func _exit_tree() -> void:
	if is_instance_valid(_viewport):
		_viewport.snap_2d_vertices_to_pixel = _snap_dos_vertices
		_viewport.snap_2d_transforms_to_pixel = _snap_das_transformacoes
	for id: StringName in _solicitados:
		# O fechamento da cena devolve os pedidos iniciados por este gerenciador.
		ResourceLoader.load_threaded_get(Mapa.SETORES[id].cena)
	_solicitados.clear()


func obter(id: StringName, caminho: NodePath) -> Node:
	if not _setores.has(id):
		return null
	var setor: Dictionary = _setores[id]
	var partes := String(caminho)
	if partes.begins_with("Actors/"):
		return setor.atores.get_node_or_null(partes.trim_prefix("Actors/"))
	return setor.raiz.get_node_or_null(caminho)


func ids_carregados() -> Array:
	return _setores.keys()


func atualizar_passagens() -> void:
	for conexao: Dictionary in _conexoes:
		var aberta := _liberada(conexao.dados.get("regra", &""))
		var extremos: Array = conexao.dados.setores
		var montados := _setores.has(extremos[0]) and _setores.has(extremos[1])
		for ligacao: NavigationLink2D in conexao.ligacoes:
			ligacao.enabled = aberta and montados
		if conexao.get("barreira"):
			conexao.barreira.collision_layer = 0 if aberta and montados else 1
		if conexao.get("marca"):
			conexao.marca.visible = not aberta


func aviso_em(ponto: Vector2) -> String:
	for conexao: Dictionary in _conexoes:
		var regra: StringName = conexao.dados.get("regra", &"")
		if _liberada(regra):
			var extremos: Array = conexao.dados.setores
			if _setores.has(extremos[0]) and _setores.has(extremos[1]):
				continue
		var a: Vector2 = conexao.inicio
		var b: Vector2 = conexao.fim
		var na_divisa := Geometry2D.get_closest_point_to_segment(ponto, a, b)
		if ponto.distance_squared_to(na_divisa) > 88.0 * 88.0:
			continue
		if _liberada(regra):
			return "Aguarde o carregamento da região"
		match regra:
			&"treino":
				return "Conclua o treino para seguir pela trilha"
			&"sentinela":
				return "Derrote a Sentinela para seguir"
			&"abrigo":
				return "Abra o portão do abrigo"
	return ""


func _retangulo_visivel(camera: Camera2D, centro: Vector2) -> Rect2:
	var tamanho := get_viewport_rect().size / camera.zoom
	return Rect2(centro - tamanho * 0.5, tamanho)


func _prioridade(vista: Rect2, posicao: Vector2) -> Array[StringName]:
	var ids := _indice.consultar(vista)
	var atual := Mapa.setor_em(posicao)
	if atual != &"" and atual not in ids:
		ids.append(atual)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var aa: Rect2 = Mapa.SETORES[a].limites
		var bb: Rect2 = Mapa.SETORES[b].limites
		var da := _distancia_quadrada(aa, posicao)
		var db := _distancia_quadrada(bb, posicao)
		if da == db:
			return Mapa.SETORES.keys().find(a) < Mapa.SETORES.keys().find(b)
		return da < db)
	return ids


func _distancia_quadrada(limites: Rect2, ponto: Vector2) -> float:
	return ponto.distance_squared_to(ponto.clamp(limites.position, limites.end))


func _preparar(id: StringName) -> bool:
	if Time.get_ticks_msec() < int(_repetir_em.get(id, 0)):
		return false
	var caminho: String = Mapa.SETORES[id].get("cena", "")
	if caminho.is_empty() or _cenas_em_cache.has(id) or ResourceLoader.has_cached(caminho):
		_montar_imediatamente(id)
		return _setores.has(id)
	if not _solicitados.has(id):
		if ResourceLoader.load_threaded_request(caminho, "PackedScene") == OK:
			_solicitados[id] = true
		else:
			_registrar_falha(id)
		return false
	match ResourceLoader.load_threaded_get_status(caminho):
		ResourceLoader.THREAD_LOAD_LOADED:
			_solicitados.erase(id)
			var cena := ResourceLoader.load_threaded_get(caminho) as PackedScene
			if cena == null:
				_registrar_falha(id)
				return false
			_montar(id, _guardar_cena(id, cena))
			return _setores.has(id)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_solicitados.erase(id)
			_registrar_falha(id)
	return false


func _montar_imediatamente(id: StringName) -> void:
	if _setores.has(id) or Time.get_ticks_msec() < int(_repetir_em.get(id, 0)):
		return
	var caminho: String = Mapa.SETORES[id].get("cena", "")
	var cena: PackedScene = _cenas_em_cache.get(id)
	if _solicitados.erase(id):
		cena = ResourceLoader.load_threaded_get(caminho) as PackedScene
	elif not cena and not caminho.is_empty():
		cena = load(caminho) as PackedScene
	if cena == null and not caminho.is_empty():
		_registrar_falha(id)
		return
	_montar(id, _guardar_cena(id, cena))


func _guardar_cena(id: StringName, cena: PackedScene) -> PackedScene:
	if not cena:
		return null
	_cenas_em_cache.erase(id)
	_cenas_em_cache[id] = cena
	if _cenas_em_cache.size() > LIMITE_CENAS_EM_CACHE:
		for anterior: StringName in _cenas_em_cache.keys():
			if anterior != Mapa.QUINTAL:
				_cenas_em_cache.erase(anterior)
				break
	return cena


func _montar(id: StringName, cena: PackedScene) -> void:
	var limites: Rect2 = Mapa.SETORES[id].limites
	var raiz := Node2D.new() if cena == null else cena.instantiate() as Node2D
	if raiz == null:
		_registrar_falha(id)
		return
	_repetir_em.erase(id)
	raiz.name = id
	raiz.position = limites.position
	raiz.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var atores := raiz.get_node_or_null("Actors") as Node2D
	if atores:
		atores.owner = null
		for objeto: Node in atores.find_children("*", "", true, false):
			if objeto.owner == raiz:
				objeto.owner = null
		raiz.remove_child(atores)
	else:
		atores = Node2D.new()
	atores.name = id
	atores.y_sort_enabled = true
	atores.position = limites.position
	for dados: Dictionary in Mapa.RECURSOS_VALE:
		if dados.setor != id:
			continue
		var recurso := RecursoVale.new()
		recurso.setor = id
		recurso.identificador = dados.id
		recurso.item = dados.item
		recurso.position = dados.ponto - limites.position
		atores.add_child(recurso)
	var divisas := _divisas(id, limites)
	if id == Mapa.CRUZAMENTO or id == Mapa.PINHAL:
		var trajetos := preload("res://scripts/arte_trilha.gd").new()
		trajetos.name = "Sinalizacao"
		trajetos.sinalizar_cruzamento = id == Mapa.CRUZAMENTO
		trajetos.sinalizar_pinhal = id == Mapa.PINHAL
		trajetos.position = -limites.position
		raiz.add_child(trajetos)
	var colisao := StaticBody2D.new()
	colisao.name = "Divisas"
	colisao.collision_mask = 0
	raiz.add_child(colisao)
	for divisa: Rect2 in divisas:
		_adicionar_forma(colisao, divisa.position - limites.position, divisa.size)
	if not raiz.has_node("Navegacao"):
		_adicionar_navegacao(raiz, limites.size)
	_setores[id] = {"raiz": raiz, "atores": atores}
	add_child(raiz)
	_atores.add_child(atores)
	_persistir_setor(id, true)
	atualizar_passagens()
	setor_montado.emit(id)


func _desmontar(id: StringName) -> void:
	_persistir_setor(id, false)
	setor_desmontando.emit(id)
	var setor: Dictionary = _setores[id]
	_setores.erase(id)
	atualizar_passagens()
	_atores.remove_child(setor.atores)
	remove_child(setor.raiz)
	setor.atores.queue_free()
	setor.raiz.queue_free()


func _divisas(id: StringName, limites: Rect2) -> Array[Rect2]:
	var divisas: Array[Rect2] = []
	for lado in 4:
		var horizontal := lado < 2
		var eixo := Vector2.RIGHT if horizontal else Vector2.DOWN
		var normal := Vector2.DOWN if horizontal else Vector2.RIGHT
		var inicio := limites.position
		if lado % 2:
			inicio += normal * limites.size.dot(normal)
		var comprimento := limites.size.dot(eixo)
		var aberturas: Array[Vector2] = []
		for passagem: Dictionary in Mapa.PASSAGENS:
			var ponto: Vector2 = passagem.ponto
			if id in passagem.setores and is_equal_approx((ponto - inicio).dot(normal), 0.0):
				var faixa := _faixa_da_passagem(passagem)
				aberturas.append((faixa - Vector2.ONE * inicio.dot(eixo)).clamp(Vector2.ZERO, Vector2.ONE * comprimento))
		aberturas.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		aberturas.append(Vector2(comprimento, comprimento))
		var cursor := 0.0
		for abertura: Vector2 in aberturas:
			if abertura.x > cursor:
				divisas.append(Rect2(
					inicio + eixo * cursor - normal * (ESPESSURA_DIVISA * 0.5),
					eixo * (abertura.x - cursor) + normal * ESPESSURA_DIVISA
				))
			cursor = maxf(cursor, abertura.y)
	return divisas


func _adicionar_navegacao(raiz: Node2D, tamanho: Vector2) -> void:
	var regiao := NavigationRegion2D.new()
	regiao.name = "Navegacao"
	var poligono := NavigationPolygon.new()
	var canto := Vector2.ONE * MARGEM_NAV
	poligono.vertices = PackedVector2Array([
		canto, Vector2(tamanho.x - canto.x, canto.y),
		tamanho - canto, Vector2(canto.x, tamanho.y - canto.y),
	])
	poligono.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	regiao.navigation_polygon = poligono
	raiz.add_child(regiao)


func _faixa_da_passagem(passagem: Dictionary) -> Vector2:
	var eixo: Vector2 = passagem.eixo
	var tangente := eixo.orthogonal().abs()
	if passagem.get("campo_aberto", false):
		var primeiro: Rect2 = Mapa.SETORES[passagem.setores[0]].limites
		var segundo: Rect2 = Mapa.SETORES[passagem.setores[1]].limites
		return Vector2(
			maxf(primeiro.position.dot(tangente), segundo.position.dot(tangente)),
			minf(primeiro.end.dot(tangente), segundo.end.dot(tangente))
		)
	var ponto: Vector2 = passagem.ponto
	var centro := ponto.dot(tangente)
	return Vector2(centro - passagem.raio, centro + passagem.raio)


func _criar_conexao(passagem: Dictionary) -> void:
	var ponto: Vector2 = passagem.ponto
	var eixo: Vector2 = passagem.eixo
	var tangente := eixo.orthogonal().abs()
	var faixa := _faixa_da_passagem(passagem)
	var origem := eixo * ponto.dot(eixo)
	var ligacoes: Array[NavigationLink2D] = []
	var alcance: float = passagem.get("alcance", 57.0)
	ligacoes.append(_adicionar_ligacao(ponto, eixo, alcance))
	if passagem.get("campo_aberto", false) and not passagem.get("navegacao_pelo_portao", false):
		var quantidade := ceili((faixa.y - faixa.x) / ESPACAMENTO_NAV)
		for i in quantidade:
			var centro := lerpf(faixa.x, faixa.y, (i + 0.5) / quantidade)
			if absf(centro - ponto.dot(tangente)) > ESPACAMENTO_NAV * 0.25:
				ligacoes.append(_adicionar_ligacao(origem + tangente * centro, eixo, alcance))
	var conexao := {
		"dados": passagem,
		"ligacoes": ligacoes,
		"inicio": origem + tangente * faixa.x,
		"fim": origem + tangente * faixa.y,
	}
	# Toda passagem tem barreira física enquanto um extremo não está montado.
	if true:
		var barreira := StaticBody2D.new()
		barreira.collision_mask = 0
		barreira.position = origem + tangente * ((faixa.x + faixa.y) * 0.5)
		add_child(barreira)
		var tamanho := tangente * (faixa.y - faixa.x + 4.0) + eixo * 26.0
		_adicionar_forma(barreira, -tamanho * 0.5, tamanho)
		conexao.barreira = barreira
		if passagem.has("regra") and passagem.raio > 0.0:
			var marca := Sprite2D.new()
			marca.position = ponto
			marca.texture = PORTEIRA
			marca.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			marca.z_index = 2
			marca.scale.x = (float(passagem.raio) * 2.0 + 4.0) / PORTEIRA.get_width()
			marca.rotation = tangente.angle()
			add_child(marca)
			conexao.marca = marca
	_conexoes.append(conexao)


func _adicionar_ligacao(ponto: Vector2, eixo: Vector2, alcance: float) -> NavigationLink2D:
	var ligacao := NavigationLink2D.new()
	ligacao.enabled = false
	ligacao.start_position = ponto - eixo * alcance
	ligacao.end_position = ponto + eixo * alcance
	add_child(ligacao)
	return ligacao

func _adicionar_forma(corpo: StaticBody2D, inicio: Vector2, tamanho: Vector2) -> void:
	if tamanho.x <= 0.0 or tamanho.y <= 0.0:
		return
	var colisao := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = tamanho
	colisao.shape = retangulo
	colisao.position = inicio + tamanho * 0.5
	corpo.add_child(colisao)


func _liberada(regra: StringName) -> bool:
	match regra:
		&"treino":
			return Progresso.etapa == Progresso.Etapa.CONCLUIDA
		&"sentinela":
			return Progresso.trilha_concluida()
		&"abrigo":
			return Progresso.portao_margem_aberto
	return true


# Interface de diagnóstico sem alterar HUD ou cenas existentes.
func diagnostico() -> Dictionary:
	return {
		"setores": _setores.keys(),
		"solicitados": _solicitados.keys(),
		"cache": _cenas_em_cache.keys(),
		"terreno": _terreno.diagnostico(),
		"falhas": _falhas.duplicate(),
		"fps": Engine.get_frames_per_second(),
		"memoria_estatica": Performance.get_monitor(Performance.MEMORY_STATIC),
	}


func _registrar_falha(id: StringName) -> void:
	var tentativas := int(_falhas.get(id, 0)) + 1
	_falhas[id] = tentativas
	_repetir_em[id] = Time.get_ticks_msec() + mini(8000, 250 * (1 << mini(tentativas, 5)))
	push_warning("Falha no setor %s; tentativa %d" % [id, tentativas])
	atualizar_passagens()


# Entidades novas optam pelo contrato, sem duplicar os saves legados.
func _persistir_setor(id: StringName, restaurar: bool) -> void:
	var setor: Dictionary = _setores[id]
	var vistos: Dictionary = {}
	for raiz: Node in [setor.raiz, setor.atores]:
		for objeto: Node in raiz.find_children("*", "", true, false):
			if not objeto.has_method("id_persistente"):
				continue
			var chave := StringName(objeto.call("id_persistente"))
			if chave.is_empty():
				continue
			if vistos.has(chave):
				continue
			vistos[chave] = true
			if restaurar and objeto.has_method("restaurar_estado"):
				var estado: Dictionary = Progresso.estado_do_objeto(0, id, chave)
				if not estado.is_empty():
					objeto.call("restaurar_estado", estado)
			elif not restaurar and objeto.has_method("estado_para_salvar"):
				var estado: Variant = objeto.call("estado_para_salvar")
				if estado is Dictionary:
					Progresso.registrar_estado_do_objeto(0, id, chave, estado, false)


func _criar_debug() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 90
	add_child(camada)
	_painel = Label.new()
	_painel.position = Vector2(12, 180)
	_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.add_theme_color_override("font_color", Color.WHITE)
	_painel.add_theme_color_override("font_shadow_color", Color.BLACK)
	_painel.add_theme_constant_override("shadow_offset_x", 2)
	_painel.add_theme_constant_override("shadow_offset_y", 2)
	_painel.hide()
	camada.add_child(_painel)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3 and is_instance_valid(_painel):
		_painel.visible = not _painel.visible
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_tempo_estado += delta
	if _tempo_estado >= 1.0:
		_tempo_estado = 0.0
		for id: StringName in _setores.keys():
			_persistir_setor(id, false)
	if not is_instance_valid(_painel) or not _painel.visible:
		return
	_tempo_debug += delta
	if _tempo_debug < 0.25:
		return
	_tempo_debug = 0.0
	var d := diagnostico()
	_painel.text = "WORLD DEBUG | FPS %d\nPosição: %s | andar 0\nSetores: %s\nPedidos: %s\nCache: %d | páginas: %d\nMemória: %.1f MiB\nFalhas: %s" % [
		d.fps, str(_posicao_debug.round()), str(d.setores), str(d.solicitados), d.cache.size(), d.terreno.paginas,
		float(d.memoria_estatica) / 1048576.0, str(d.falhas)]

func recurso_proximo(ponto: Vector2) -> Node2D:
	var melhor: Node2D
	var distancia := 48.0
	for setor: Dictionary in _setores.values():
		for objeto: Node in setor.atores.get_children():
			if objeto is RecursoVale and not objeto.colhido:
				var d: float = ponto.distance_to(objeto.global_position)
				if d < distancia:
					distancia = d
					melhor = objeto
	return melhor
