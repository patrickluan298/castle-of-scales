extends RefCounted

# Registro de destinos explícitos. Não autoriza entrada em setores reservados.
var _setores: Dictionary = {}
var _portais: Dictionary = {}
var andar_ativo := 0


func configurar(setores: Dictionary, portais: Dictionary) -> void:
	_setores = setores.duplicate(true)
	_portais = portais.duplicate(true)
	andar_ativo = 0


func destino(portal: StringName, origem: StringName, posicao: Vector2) -> Dictionary:
	var dados: Dictionary = _portais.get(portal, {})
	if dados.is_empty() or dados.get("origem") != origem or not _setores.has(origem):
		return {}
	var setor: Dictionary = _setores[origem]
	if int(setor.get("andar", 0)) != andar_ativo:
		return {}
	var limites: Rect2 = setor.limites
	var entrada: Vector2 = dados.get("entrada", Vector2.INF)
	if not posicao.is_finite() or not entrada.is_finite() or not limites.has_point(posicao) or posicao.distance_to(entrada) > 48.0:
		return {}
	var id: StringName = dados.get("destino", &"")
	if not _setores.has(id):
		return {}
	var alvo: Dictionary = _setores[id]
	var chegada: Vector2 = dados.get("chegada", Vector2.INF)
	var area: Rect2 = alvo.limites
	if not chegada.is_finite() or not area.has_point(chegada):
		return {}
	return {"andar": int(alvo.get("andar", 0)), "setor": id, "posicao": chegada}


# Chamado somente após montagem e validação física pelo futuro controlador.
func confirmar(alvo: Dictionary) -> bool:
	var id: StringName = alvo.get("setor", &"")
	if not _setores.has(id):
		return false
	var setor: Dictionary = _setores[id]
	var limites: Rect2 = setor.limites
	var posicao: Vector2 = alvo.get("posicao", Vector2.INF)
	if int(setor.get("andar", 0)) != alvo.get("andar") or not posicao.is_finite() or not limites.has_point(posicao):
		return false
	andar_ativo = alvo.andar
	return true
