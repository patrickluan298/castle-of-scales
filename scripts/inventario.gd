extends RefCounted

const ESPADA := "espada_treino"
# Identificador gravado nas partidas existentes.
const INFUSAO := "infusao_ervas"
const NOME_POCAO := "Poção de cura"
const RECURSOS := {"erva": "Erva medicinal", "cogumelo": "Cogumelo", "fruta": "Fruta silvestre", "galho": "Galho", "pedra": "Pedra"}
const ESPACOS_KIRO := 10
const ESPACOS_BAU := 30


static func criar(capacidade: int) -> Array[Dictionary]:
	var espacos: Array[Dictionary] = []
	espacos.resize(capacidade)
	return espacos


static func destino(espacos: Array[Dictionary], item: String) -> int:
	var livre := -1
	for indice in espacos.size():
		var espaco := espacos[indice]
		if item != ESPADA and espaco.get("item") == item:
			return indice
		if livre == -1 and espaco.is_empty():
			livre = indice
	return livre


static func adicionar(espacos: Array[Dictionary], indice: int, item: String, unidades := 1) -> void:
	var quantidade: int = espacos[indice].get("quantidade", 0)
	espacos[indice] = {"item": item, "quantidade": quantidade + unidades}


static func retirar(espacos: Array[Dictionary], indice: int) -> void:
	var quantidade: int = espacos[indice]["quantidade"] - 1
	espacos[indice] = {"item": espacos[indice]["item"], "quantidade": quantidade} if quantidade > 0 else {}


static func primeiro(espacos: Array[Dictionary], item: String) -> int:
	for indice in espacos.size():
		if espacos[indice].get("item") == item:
			return indice
	return -1


static func contar(espacos: Array[Dictionary], item: String) -> int:
	var total := 0
	for espaco in espacos:
		if espaco.get("item") == item:
			total += espaco["quantidade"]
	return total


static func valido(espacos: Array, capacidade: int) -> bool:
	if espacos.size() != capacidade:
		return false
	for espaco: Variant in espacos:
		if not espaco is Dictionary:
			return false
		if espaco.is_empty():
			continue
		var item: Variant = espaco.get("item")
		var quantidade: Variant = espaco.get("quantidade")
		if espaco.size() != 2 or not item is String or not quantidade is int or quantidade < 1:
			return false
		if item != INFUSAO and not RECURSOS.has(item) and (item != ESPADA or quantidade != 1):
			return false
	return true


static func nome(item: String) -> String:
	return RECURSOS.get(item, NOME_POCAO if item == INFUSAO else "Espada de treino")
