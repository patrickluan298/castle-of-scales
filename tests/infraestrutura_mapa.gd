extends SceneTree

const Infra := preload("res://scripts/infraestrutura_mapa.gd")
const Mapa := preload("res://scripts/mapa_exterior.gd")


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	var dados := OS.get_environment("CASTLE_TEST_DATA_HOME")
	if dados.is_empty() or not OS.get_user_data_dir().begins_with(dados + "/"):
		push_error("Use diretório temporário de testes.")
		quit(1)
		return
	assert(Infra.PAGINA / Infra.TILE == 8)
	assert(Infra.celulas_em(Rect2(-256, -256, 512, 512), 256).size() == 4)
	var indice := Infra.new()
	indice.configurar(Mapa.SETORES)
	for y in range(-256, 2600, 97):
		for x in range(-768, 3700, 113):
			var vista := Rect2(x, y, 433, 311)
			var esperado: Array[StringName] = []
			for id: StringName in Mapa.SETORES:
				if Mapa.SETORES[id].limites.intersects(vista):
					esperado.append(id)
			var obtido := indice.consultar(vista)
			esperado.sort()
			obtido.sort()
			assert(obtido == esperado)
	assert(indice.consultar(Rect2(0, 0, 1536, 1024), -1).is_empty())
	for id: StringName in Infra.RESERVAS:
		var reserva: Rect2 = Infra.RESERVAS[id].limites
		for existente: Dictionary in Mapa.SETORES.values():
			assert(not reserva.intersects(existente.limites))
		for outro: StringName in Infra.RESERVAS:
			if outro != id:
				assert(not reserva.intersects(Infra.RESERVAS[outro].limites))
	indice.configurar({&"superficie": {"limites": Rect2(0, 0, 512, 512)}, &"subsolo": {"limites": Rect2(0, 0, 512, 512), "andar": -1}})
	assert(indice.consultar(Rect2(0, 0, 32, 32), 0) == [&"superficie"])
	assert(indice.consultar(Rect2(0, 0, 32, 32), -1) == [&"subsolo"])
	assert(Infra.luz(&"vale", Color.WHITE) == Color.WHITE)
	assert(Infra.luz(&"caverna", Color.WHITE) == Infra.luz(&"caverna", Color.BLACK))
	assert(Infra.perfil(&"caverna").chuva == 0.0)
	var campo: Rect2 = Mapa.CURSOS_DE_AGUA[0]
	assert(Infra.distancia_agua(campo.get_center(), Mapa.CURSOS_DE_AGUA) < 0.0)
	assert(Infra.distancia_agua(Vector2.ZERO, Mapa.CURSOS_DE_AGUA) > 0.0)
	assert(Infra.distancia_agua(Vector2(20, 20), [Rect2(0, 0, 40, 40), campo]) < 0.0)
	var progresso := root.get_node("Progresso")
	assert(progresso.registrar_estado_do_objeto(-1, &"teste", &"bau", {"aberto": true, "itens": [1, 2]}, false))
	assert(progresso.registrar_estado_do_objeto(0, &"teste", &"bau", {"aberto": false}, false))
	assert(not progresso.registrar_estado_do_objeto(0, &"teste", &"invalido", {"vida": INF}, false))
	var copia: Dictionary = progresso.estado_do_objeto(-1, &"teste", &"bau")
	copia.itens.append(3)
	assert(progresso.estado_do_objeto(-1, &"teste", &"bau").itens.size() == 2)
	assert(progresso.salvar(false))
	var arquivo: Dictionary = progresso._ler_partida(progresso.ARQUIVO)
	assert(arquivo["estados_do_mundo"]["-1/teste/bau"].aberto)
	assert(not arquivo["estados_do_mundo"]["0/teste/bau"].aberto)
	var antigo := ConfigFile.new()
	assert(antigo.load(progresso.ARQUIVO) == OK)
	antigo.set_value("partida", "versao", 8)
	antigo.erase_section_key("partida", "estados_do_mundo")
	assert(antigo.save(progresso.ARQUIVO) == OK)
	var migrado: Dictionary = progresso._ler_partida(progresso.ARQUIVO)
	assert(not migrado.is_empty() and migrado["estados_do_mundo"].is_empty())
	var biomas := {&"a": {"limites": Rect2(0, 0, 512, 512), "bioma": &"vale"}, &"b": {"limites": Rect2(512, 0, 512, 512), "bioma": &"floresta"}}
	assert(is_equal_approx(Infra.ambiente_em(Vector2(256, 256), biomas).vegetacao, 1.0))
	assert(is_equal_approx(Infra.ambiente_em(Vector2(512, 256), biomas).vegetacao, 1.3))
	assert(is_equal_approx(Infra.ambiente_em(Vector2(768, 256), biomas).vegetacao, 1.6))
	assert(Infra.ambiente_em(Vector2.ZERO, biomas, -1).chuva == 0.0)
	var Registro := preload("res://scripts/registro_andares.gd")
	var registro := Registro.new()
	registro.configurar({&"a": {"limites": Rect2(0, 0, 256, 256)}, &"b": {"limites": Rect2(0, 0, 256, 256), "andar": -1}}, {&"entrada": {"origem": &"a", "entrada": Vector2(64, 64), "destino": &"b", "chegada": Vector2(96, 96)}})
	assert(registro.destino(&"entrada", &"a", Vector2(200, 200)).is_empty())
	var alvo := registro.destino(&"entrada", &"a", Vector2(64, 64))
	assert(alvo.andar == -1 and registro.confirmar(alvo))
	assert(registro.destino(&"entrada", &"a", Vector2(64, 64)).is_empty())
	var Fonte := preload("res://scripts/fonte_luminosa.gd")
	var fonte := Fonte.new()
	fonte.somente_noite = true
	root.add_child(fonte)
	fonte.atualizar(0.0)
	assert(not fonte.enabled)
	fonte.atualizar(1.0)
	assert(fonte.enabled)
	fonte.atualizar(1.0, Rect2(10000, 10000, 100, 100))
	assert(not fonte.enabled)
	fonte.free()
	assert(Mapa.setor_em(Mapa.ACESSO_FLORESTA - Vector2(0, 1)) == Mapa.PINHAL)
	assert(Mapa.setor_em(Mapa.ACESSO_FLORESTA) == &"")
	assert(Mapa.setor_em(Mapa.CLAREIRA_VALE) == Mapa.PINHAL)
	assert(not Mapa.aviso_do_vale(Vector2(860, 2280)).is_empty())
	assert(Mapa.aviso_do_vale(Vector2(768, 696)).is_empty())
	for passagem: Dictionary in Mapa.PASSAGENS:
		assert(not &"entrada_floresta" in passagem.setores)
	var Inv := preload("res://scripts/inventario.gd")
	var mochila := Inv.criar(10)
	Inv.adicionar(mochila, 0, "erva")
	assert(Inv.destino(mochila, "erva") == 0)
	assert(Inv.valido(mochila, 10))
	for dados: Dictionary in Mapa.RECURSOS_VALE:
		assert(Mapa.setor_em(dados.ponto) == dados.setor)
		assert(Inv.RECURSOS.has(dados.item))
	progresso.area = progresso.Area.QUINTAL
	progresso.ponto = progresso.Ponto.ENTRADA
	assert(progresso.recolher_recurso(Mapa.PINHAL, &"erva_01", "erva") == progresso.Transferencia.OK)
	assert(progresso.recolher_recurso(Mapa.PINHAL, &"erva_01", "erva") == progresso.Transferencia.INDISPONIVEL)
	assert(Inv.contar(progresso.itens_de_kiro(), "erva") == 1)
	print("PASS infraestrutura_mapa")
	quit()
