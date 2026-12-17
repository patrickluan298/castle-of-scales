extends Node

signal salvamento_atualizado(mostrar_confirmacao: bool)

enum Etapa { SAIR, EXPLORAR, EQUIPAR, TREINAR, CONCLUIDA }
enum Area { CASA, QUINTAL, TRILHA, MARGEM_LESTE }
enum Ponto { INICIO, ENTRADA, VOLTA_DA_TRILHA, VOLTA_DA_MARGEM }
enum Transferencia { OK, INDISPONIVEL, DESTINO_CHEIO, FALHA_AO_SALVAR }

const Player := preload("res://scripts/protagonista.gd")
const Relogio := preload("res://scripts/relogio_do_mundo.gd")
const Inventario := preload("res://scripts/inventario.gd")

const Mapa := preload("res://scripts/mapa_exterior.gd")
const Infra := preload("res://scripts/infraestrutura_mapa.gd")
const MUNDO := "res://scenes/mundo_exterior.tscn"

const CENAS := {
	Area.CASA: "res://scenes/casa_de_kiro.tscn",
	Area.QUINTAL: MUNDO,
	Area.TRILHA: MUNDO,
	Area.MARGEM_LESTE: MUNDO,
}
const XP_POR_NIVEL := 100
const TREINO := "tutorial.boneco_de_treino"
const XP_TREINO := 40
const XP_GOLPE_NO_BONECO := 5
const MISSAO_TRILHA := "trilha.sentinela"
const XP_TRILHA := 60
const CURA_INFUSAO := 35
const DOSES_DO_ESTOJO := 2
const BRASA_SEGUINDO := -1
const VERSAO := 9
const CAMPOS_V9 := {"estados_do_mundo": {}}
const CAMPOS_V8 := {"posicao_exterior": Vector2.ZERO, "sentinela": {}}
const CAMPOS_V2 := {"vida": Player.MAX_HEALTH, "desvio_descoberto": false}
const CAMPOS_V4 := {
	"estojo_recolhido": false,
	"brasa_recrutado": false,
	"inscricao_iluminada": false,
	"portao_margem_aberto": false,
}
const CAMPOS_V7 := {"brasa_area_espera": BRASA_SEGUINDO, "brasa_posicao_espera": Vector2.ZERO}
const INTERVALO_SALVAR_RELOGIO := 10.0
const ARQUIVO := "user://partida.cfg"
const TEMPORARIO := "user://partida.tmp"
const COPIA := "user://partida.anterior.cfg"
const COPIA_TEMPORARIA := "user://partida.anterior.tmp"

var etapa := Etapa.SAIR
var area := Area.CASA
var ponto := Ponto.INICIO
var posicao_exterior := Vector2.ZERO
var sentinela: Dictionary = {}
var xp_total := 0
var vida := Player.MAX_HEALTH
var infusoes: int:
	get:
		return Inventario.contar(_inventario, Inventario.INFUSAO)
var estojo_recolhido := false
var brasa_recrutado := false
var brasa_area_espera := BRASA_SEGUINDO
var brasa_posicao_espera := Vector2.ZERO
var inscricao_iluminada := false
var portao_margem_aberto := false
var desvio_descoberto := false
var estamina := Player.MAX_STAMINA
var furia := 0.0
var salvamento_pendente := false
var aviso_carregamento := ""
var relogio := Relogio.new()

var _inventario := Inventario.criar(Inventario.ESPACOS_KIRO)
var _bau_casa := Inventario.criar(Inventario.ESPACOS_BAU)
var _bau_quintal := _bau_inicial()
var _espada_equipada := false
var _bau_casa_aberto := false
var _bau_quintal_aberto := false
var _recompensas := PackedStringArray()
var _posicao_salva := Vector2.ZERO
var _sentinela_salva: Dictionary = {}
var _estados_do_mundo: Dictionary = {}
var _estados_salvos: Dictionary = {}
var _hora_salva := Relogio.HORA_INICIAL
var _tempo_desde_salvamento := 0.0
var _app_pausado := false
var _sem_foco := false


func _ready() -> void:
	get_tree().auto_accept_quit = false
	var dados := _ler_partida(ARQUIVO)
	if dados.is_empty():
		dados = _ler_partida(COPIA)
		if not dados.is_empty():
			aviso_carregamento = "Salvamento anterior recuperado."
		elif FileAccess.file_exists(ARQUIVO) or FileAccess.file_exists(COPIA):
			aviso_carregamento = "Salvamento inválido. Partida nova."
	if not dados.is_empty():
		etapa = dados["etapa"] as Etapa
		area = dados["area"] as Area
		ponto = dados["ponto"] as Ponto
		posicao_exterior = dados["posicao_exterior"]
		sentinela = dados["sentinela"]
		_estados_do_mundo = dados["estados_do_mundo"].duplicate(true)
		_estados_salvos = _estados_do_mundo.duplicate(true)
		_posicao_salva = posicao_exterior
		_sentinela_salva = sentinela.duplicate()
		xp_total = dados["xp_total"]
		_inventario = dados["inventario"]
		_bau_casa = dados["bau_casa"]
		_bau_quintal = dados["bau_quintal"]
		_espada_equipada = dados["espada_equipada"]
		_bau_casa_aberto = dados["bau_casa_aberto"]
		_bau_quintal_aberto = dados["bau_quintal_aberto"]
		_recompensas = dados["recompensas"]
		vida = dados["vida"]
		estojo_recolhido = dados["estojo_recolhido"]
		brasa_recrutado = dados["brasa_recrutado"]
		brasa_area_espera = dados["brasa_area_espera"]
		brasa_posicao_espera = dados["brasa_posicao_espera"]
		inscricao_iluminada = dados["inscricao_iluminada"]
		portao_margem_aberto = dados["portao_margem_aberto"]
		desvio_descoberto = dados["desvio_descoberto"]
		relogio.segundos = dados["segundos_do_dia"]
		_hora_salva = relogio.segundos


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			_salvar_relogio()
			get_tree().quit()
		NOTIFICATION_APPLICATION_PAUSED:
			_app_pausado = true
			_salvar_relogio()
		NOTIFICATION_APPLICATION_RESUMED:
			_app_pausado = false
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_sem_foco = true
			_salvar_relogio()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_sem_foco = false


func avancar_relogio(delta: float) -> void:
	if _app_pausado or _sem_foco:
		return
	relogio.avancar(delta)
	_tempo_desde_salvamento += delta
	if _tempo_desde_salvamento >= INTERVALO_SALVAR_RELOGIO and not salvamento_pendente:
		_salvar_relogio()


func _salvar_relogio() -> void:
	if is_node_ready() and (relogio.segundos != _hora_salva or posicao_exterior != _posicao_salva \
		or sentinela != _sentinela_salva or _estados_do_mundo != _estados_salvos or salvamento_pendente):
		salvar(false)


func entrar_na_area(destino: Area, posicao := Vector2.ZERO, mostrar_confirmacao := true) -> void:
	posicao_exterior = posicao
	if area == destino:
		return
	ponto = Ponto.ENTRADA
	area = destino
	if area == Area.QUINTAL and etapa == Etapa.SAIR:
		etapa = Etapa.EXPLORAR
	salvar()

func bau_aberto(local: Area) -> bool:
	return _bau_casa_aberto if local == Area.CASA else _bau_quintal_aberto


func registrar_bau(local: Area, aberto: bool) -> void:
	match local:
		Area.CASA:
			_bau_casa_aberto = aberto
		Area.QUINTAL:
			_bau_quintal_aberto = aberto
		_:
			return
	salvar(false)


func itens_de_kiro() -> Array[Dictionary]:
	return _inventario.duplicate(true)


func itens_do_bau(local: Area) -> Array[Dictionary]:
	return _espacos_do_bau(local).duplicate(true)


func local_da_espada() -> String:
	return "no baú de dentro da casa" if Inventario.primeiro(_bau_casa, Inventario.ESPADA) >= 0 else "no baú do quintal"


func transferir_item(local: Area, pegar: bool, indice: int) -> Transferencia:
	var bau := _espacos_do_bau(local)
	if bau.is_empty() or local != area or not bau_aberto(local):
		return Transferencia.INDISPONIVEL
	var origem := bau if pegar else _inventario
	var destino := _inventario if pegar else bau
	if indice < 0 or indice >= origem.size() or origem[indice].is_empty():
		return Transferencia.INDISPONIVEL
	var unidade := origem[indice]
	var item: String = unidade["item"]
	var livre := Inventario.destino(destino, item)
	if livre < 0:
		return Transferencia.DESTINO_CHEIO
	var espaco_anterior := destino[livre]
	var estava_equipada := _espada_equipada
	var etapa_anterior := etapa
	Inventario.retirar(origem, indice)
	Inventario.adicionar(destino, livre, item)
	if item == Inventario.ESPADA:
		if not pegar:
			_espada_equipada = false
		elif etapa == Etapa.EXPLORAR:
			etapa = Etapa.EQUIPAR
	if salvar(false):
		return Transferencia.OK
	origem[indice] = unidade
	destino[livre] = espaco_anterior
	_espada_equipada = estava_equipada
	etapa = etapa_anterior
	return Transferencia.FALHA_AO_SALVAR


func _espacos_do_bau(local: Area) -> Array[Dictionary]:
	match local:
		Area.CASA:
			return _bau_casa
		Area.QUINTAL:
			return _bau_quintal
	return []


static func _bau_inicial() -> Array[Dictionary]:
	var espacos := Inventario.criar(Inventario.ESPACOS_BAU)
	Inventario.adicionar(espacos, 0, Inventario.ESPADA)
	return espacos


func equipar_espada() -> void:
	if not tem_espada() or _espada_equipada:
		return
	_espada_equipada = true
	if etapa == Etapa.EQUIPAR:
		etapa = Etapa.TREINAR
	salvar()


func registrar_golpe_no_boneco() -> int:
	if not espada_equipada():
		return 0
	var ganho := XP_GOLPE_NO_BONECO
	xp_total += ganho
	var concluiu_treino := etapa == Etapa.TREINAR
	if concluiu_treino:
		etapa = Etapa.CONCLUIDA
		ganho += _registrar_xp(TREINO, XP_TREINO)
	salvar(concluiu_treino)
	return ganho


func tem_espada() -> bool:
	return Inventario.primeiro(_inventario, Inventario.ESPADA) >= 0


func espada_equipada() -> bool:
	return _espada_equipada


func registrar_vida(restante: int) -> void:
	vida = restante
	if vida == 0:
		vida = Player.MAX_HEALTH
		estamina = Player.MAX_STAMINA
		furia = 0.0
		area = Area.CASA
		ponto = Ponto.ENTRADA
		posicao_exterior = Vector2.ZERO
	salvar()


func recolher_infusoes() -> bool:
	if estojo_recolhido:
		return false
	var espaco := Inventario.destino(_inventario, Inventario.INFUSAO)
	if espaco < 0:
		return false
	estojo_recolhido = true
	Inventario.adicionar(_inventario, espaco, Inventario.INFUSAO, DOSES_DO_ESTOJO)
	salvar()
	return true


func usar_infusao() -> int:
	var espaco := Inventario.primeiro(_inventario, Inventario.INFUSAO)
	if espaco < 0 or vida >= Player.MAX_HEALTH:
		return 0
	var cura := mini(CURA_INFUSAO, Player.MAX_HEALTH - vida)
	Inventario.retirar(_inventario, espaco)
	vida += cura
	salvar()
	return cura


func descobrir_desvio() -> void:
	if not desvio_descoberto:
		desvio_descoberto = true
		salvar()


func recrutar_brasa() -> void:
	if not brasa_recrutado:
		brasa_recrutado = true
		salvar()


func mandar_brasa_esperar(posicao: Vector2, local := -1) -> void:
	brasa_area_espera = area if local == -1 else local
	brasa_posicao_espera = posicao
	salvar(false)


func mandar_brasa_seguir() -> void:
	brasa_area_espera = BRASA_SEGUINDO
	brasa_posicao_espera = Vector2.ZERO
	salvar(false)


func iluminar_inscricao() -> void:
	if brasa_recrutado and not inscricao_iluminada:
		inscricao_iluminada = true
		salvar()


func abrir_portao_margem() -> void:
	if not portao_margem_aberto:
		portao_margem_aberto = true
		salvar()


func trilha_concluida() -> bool:
	# O registro também concede o aprimoramento, gravado junto com o XP.
	return MISSAO_TRILHA in _recompensas


func concluir_trilha() -> int:
	if etapa != Etapa.CONCLUIDA:
		return 0
	return conceder_xp(MISSAO_TRILHA, XP_TRILHA)


func conceder_xp(fonte: String, quantidade: int) -> int:
	var ganho := _registrar_xp(fonte, quantidade)
	if ganho > 0:
		salvar()
	return ganho


func _registrar_xp(fonte: String, quantidade: int) -> int:
	if fonte.is_empty() or quantidade <= 0 or fonte in _recompensas:
		return 0
	_recompensas.append(fonte)
	xp_total += quantidade
	return quantidade


func nivel() -> int:
	@warning_ignore("integer_division")
	return 1 + xp_total / XP_POR_NIVEL


func xp_no_nivel() -> int:
	return xp_total % XP_POR_NIVEL


func salvar(mostrar_confirmacao := true) -> bool:
	var erro := _gravar_partida()
	salvamento_pendente = erro != OK
	if salvamento_pendente:
		push_warning("Falha ao salvar a partida: %s" % error_string(erro))
	else:
		aviso_carregamento = ""
		_hora_salva = relogio.segundos
		_posicao_salva = posicao_exterior
		_sentinela_salva = sentinela.duplicate()
		_estados_salvos = _estados_do_mundo.duplicate(true)
		_tempo_desde_salvamento = 0.0
	salvamento_atualizado.emit(mostrar_confirmacao)
	return erro == OK


func _dados_da_partida() -> Dictionary:
	return {
		"versao": VERSAO,
		"etapa": etapa,
		"area": area,
		"ponto": ponto,
		"posicao_exterior": posicao_exterior,
		"sentinela": sentinela,
		"estados_do_mundo": _estados_do_mundo,
		"xp_total": xp_total,
		"inventario": _inventario,
		"bau_casa": _bau_casa,
		"bau_quintal": _bau_quintal,
		"espada_equipada": _espada_equipada,
		"bau_casa_aberto": _bau_casa_aberto,
		"bau_quintal_aberto": _bau_quintal_aberto,
		"recompensas": _recompensas,
		"vida": vida,
		"estojo_recolhido": estojo_recolhido,
		"brasa_recrutado": brasa_recrutado,
		"brasa_area_espera": brasa_area_espera,
		"brasa_posicao_espera": brasa_posicao_espera,
		"inscricao_iluminada": inscricao_iluminada,
		"portao_margem_aberto": portao_margem_aberto,
		"desvio_descoberto": desvio_descoberto,
		"segundos_do_dia": relogio.segundos,
	}


func _ler_partida(caminho: String) -> Dictionary:
	var arquivo := ConfigFile.new()
	if not FileAccess.file_exists(caminho) or arquivo.load(caminho) != OK:
		return {}
	var versao: Variant = arquivo.get_value("partida", "versao", 0)
	if not versao is int or versao < 1 or versao > VERSAO:
		return {}
	var dados := _dados_da_partida()
	for chave: String in dados:
		if versao < 9 and chave in CAMPOS_V9:
			dados[chave] = {}
			continue
		if versao < 8 and chave in CAMPOS_V8:
			dados[chave] = CAMPOS_V8[chave]
			continue
		if versao < 7 and chave in CAMPOS_V7:
			dados[chave] = CAMPOS_V7[chave]
			continue
		if versao < 6 and chave in ["inventario", "bau_casa", "bau_quintal"]:
			continue
		if versao < 2 and chave in CAMPOS_V2:
			dados[chave] = CAMPOS_V2[chave]
			continue
		if versao < 3 and chave == "segundos_do_dia":
			dados[chave] = Relogio.HORA_INICIAL
			continue
		if versao < 4 and chave in CAMPOS_V4:
			dados[chave] = CAMPOS_V4[chave]
			continue
		if versao < 5 and chave in ["bau_casa_aberto", "bau_quintal_aberto"]:
			dados[chave] = false
			continue
		if not arquivo.has_section_key("partida", chave):
			return {}
		var valor: Variant = arquivo.get_value("partida", chave)
		if typeof(valor) != typeof(dados[chave]):
			return {}
		dados[chave] = valor
	if versao < 6 and not _migrar_inventario(dados, arquivo, versao):
		return {}
	if not Inventario.valido(dados["inventario"], Inventario.ESPACOS_KIRO) \
		or not Inventario.valido(dados["bau_casa"], Inventario.ESPACOS_BAU) \
		or not Inventario.valido(dados["bau_quintal"], Inventario.ESPACOS_BAU):
		return {}
	var inventario_lido: Array[Dictionary] = []
	var casa_lida: Array[Dictionary] = []
	var quintal_lido: Array[Dictionary] = []
	inventario_lido.assign(dados["inventario"])
	casa_lida.assign(dados["bau_casa"])
	quintal_lido.assign(dados["bau_quintal"])
	dados["inventario"] = inventario_lido
	dados["bau_casa"] = casa_lida
	dados["bau_quintal"] = quintal_lido
	if dados["etapa"] not in Etapa.values() or dados["xp_total"] < 0:
		return {}
	if dados["area"] not in Area.values() or dados["ponto"] not in Ponto.values():
		return {}
	if dados["ponto"] == Ponto.INICIO and dados["area"] != Area.CASA:
		return {}
	if dados["ponto"] == Ponto.VOLTA_DA_TRILHA and dados["area"] != Area.QUINTAL:
		return {}
	if dados["ponto"] == Ponto.VOLTA_DA_MARGEM and (versao < 4 or dados["area"] != Area.TRILHA):
		return {}
	if dados["area"] == Area.TRILHA and (versao == 1 or dados["etapa"] != Etapa.CONCLUIDA):
		return {}
	if dados["area"] == Area.MARGEM_LESTE and (versao < 4 or MISSAO_TRILHA not in dados["recompensas"]):
		return {}
	var espadas_com_kiro := Inventario.contar(inventario_lido, Inventario.ESPADA)
	if dados["espada_equipada"] and espadas_com_kiro == 0:
		return {}
	if espadas_com_kiro + Inventario.contar(casa_lida, Inventario.ESPADA) \
		+ Inventario.contar(quintal_lido, Inventario.ESPADA) != 1:
		return {}
	if dados["etapa"] == Etapa.CONCLUIDA and TREINO not in dados["recompensas"]:
		return {}
	if dados["vida"] < 1 or dados["vida"] > Player.MAX_HEALTH:
		return {}
	if not dados["estojo_recolhido"] and (Inventario.contar(inventario_lido, Inventario.INFUSAO) > 0 \
		or Inventario.contar(casa_lida, Inventario.INFUSAO) > 0 or Inventario.contar(quintal_lido, Inventario.INFUSAO) > 0):
		return {}
	if dados["inscricao_iluminada"] and not dados["brasa_recrutado"]:
		return {}
	if dados["brasa_area_espera"] != BRASA_SEGUINDO:
		if not dados["brasa_recrutado"] or dados["brasa_area_espera"] not in Area.values() \
			or not dados["brasa_posicao_espera"].is_finite():
			return {}
	if versao < 8:
		dados["posicao_exterior"] = Mapa.posicao_antiga(dados["area"], dados["ponto"])
		if dados["brasa_area_espera"] != BRASA_SEGUINDO:
			dados["brasa_posicao_espera"] += Mapa.origem_antiga(dados["brasa_area_espera"])
	if not Infra.estado_valido(dados["estados_do_mundo"]):
		return {}
	if not dados["posicao_exterior"].is_finite():
		return {}
	var estado_da_sentinela: Dictionary = dados["sentinela"]
	if not estado_da_sentinela.is_empty():
		var vida_salva: Variant = estado_da_sentinela.get("vida")
		var lugar: Variant = estado_da_sentinela.get("posicao")
		if not vida_salva is int or vida_salva < 1 or vida_salva > 110 \
			or not lugar is Vector2 or not lugar.is_finite():
			return {}
	if dados["segundos_do_dia"] < 0 or dados["segundos_do_dia"] >= Relogio.SEGUNDOS_DIA:
		return {}
	return dados


func _migrar_inventario(dados: Dictionary, arquivo: ConfigFile, versao: int) -> bool:
	if not arquivo.has_section_key("partida", "tem_espada"):
		return false
	var possui_espada: Variant = arquivo.get_value("partida", "tem_espada")
	var doses: Variant = 0 if versao < 4 else arquivo.get_value("partida", "infusoes", -1)
	if not possui_espada is bool or not doses is int or doses < 0:
		return false
	var mochila := Inventario.criar(Inventario.ESPACOS_KIRO)
	var quintal := _bau_inicial()
	if possui_espada:
		Inventario.retirar(quintal, 0)
		Inventario.adicionar(mochila, 0, Inventario.ESPADA)
	if doses > 0:
		Inventario.adicionar(mochila, Inventario.destino(mochila, Inventario.INFUSAO), Inventario.INFUSAO, doses)
	dados["inventario"] = mochila
	dados["bau_casa"] = Inventario.criar(Inventario.ESPACOS_BAU)
	dados["bau_quintal"] = quintal
	if versao < 5:
		dados["bau_quintal_aberto"] = possui_espada
	return true


func _gravar_partida() -> Error:
	var dados := _dados_da_partida()
	var arquivo := ConfigFile.new()
	for chave: String in dados:
		arquivo.set_value("partida", chave, dados[chave])
	var erro := arquivo.save(TEMPORARIO)
	if erro != OK:
		return erro
	if _ler_partida(TEMPORARIO) != dados:
		return ERR_FILE_CANT_WRITE

	# O arquivo atual permanece disponível até a substituição do temporário.
	if not _ler_partida(ARQUIVO).is_empty():
		erro = DirAccess.copy_absolute(ARQUIVO, COPIA_TEMPORARIA)
		if erro != OK:
			return erro
		erro = DirAccess.rename_absolute(COPIA_TEMPORARIA, COPIA)
		if erro != OK:
			return erro
	return DirAccess.rename_absolute(TEMPORARIO, ARQUIVO)


# API para futuros baús, recursos e inimigos; estados antigos continuam separados.
func estado_do_objeto(andar: int, setor: StringName, objeto: StringName) -> Dictionary:
	var chave := Infra.id_estado(andar, setor, objeto)
	var estado: Dictionary = _estados_do_mundo.get(chave, {})
	return estado.duplicate(true)


func registrar_estado_do_objeto(andar: int, setor: StringName, objeto: StringName, estado: Dictionary, persistir := true) -> bool:
	var chave := Infra.id_estado(andar, setor, objeto)
	if chave.is_empty() or not Infra.estado_valido({chave: estado}):
		return false
	_estados_do_mundo[chave] = estado.duplicate(true)
	if persistir:
		return salvar(false)
	return true


# Descanso voluntário, sem consumir itens e sem avançar o relógio.
# A etapa inicial permanece intacta: descansar não concede XP nem completa missões.
func descansar_em_casa() -> bool:
	if area != Area.CASA or vida >= Player.MAX_HEALTH:
		return false
	var anterior := vida
	vida = Player.MAX_HEALTH
	if not salvar(false):
		vida = anterior
		return false
	return true

# Uma transação grava inventário e marca de coleta juntos. Sem duplicação após reload.
func recolher_recurso(setor: StringName, id: StringName, item: String) -> Transferencia:
	if not Inventario.RECURSOS.has(item) or not Mapa.SETORES.has(setor) or Mapa.SETORES[setor].area != area:
		return Transferencia.INDISPONIVEL
	var chave := Infra.id_estado(0, setor, id)
	if chave.is_empty():
		return Transferencia.INDISPONIVEL
	var anterior: Dictionary = _estados_do_mundo.get(chave, {})
	# O relógio atual é circular: sem contador de dias, não há respawn temporal seguro.
	if anterior.get("colhido", false):
		return Transferencia.INDISPONIVEL
	var livre := Inventario.destino(_inventario, item)
	if livre < 0:
		return Transferencia.DESTINO_CHEIO
	var espaco := _inventario[livre].duplicate(true)
	Inventario.adicionar(_inventario, livre, item)
	_estados_do_mundo[chave] = {"colhido": true}
	if salvar(false):
		return Transferencia.OK
	_inventario[livre] = espaco
	if anterior.is_empty():
		_estados_do_mundo.erase(chave)
	else:
		_estados_do_mundo[chave] = anterior
	return Transferencia.FALHA_AO_SALVAR
