extends RefCounted

# Configuração compartilhada: não confundir páginas visuais com setores lógicos.
const TILE := 32
const PAGINA := 256
const MARGEM_VISUAL := 256.0
const BLOCO_INDICE := 512
const SUPERFICIE := 0

# Reservas aprovadas. Não são setores ativos e não alteram limites da câmera.
const RESERVAS := {
	&"entrada_floresta": {"limites": Rect2(0, 2368, 1536, 704), "bioma": &"bosque"},
	&"bosque_exterior": {"limites": Rect2(0, 3072, 1536, 1024), "bioma": &"bosque"},
	&"coracao_floresta": {"limites": Rect2(0, 4096, 1536, 1024), "bioma": &"floresta"},
	&"ruinas": {"limites": Rect2(-1024, 4096, 1024, 1024), "bioma": &"floresta"},
	&"arvore_ancestral": {"limites": Rect2(1536, 4096, 1024, 1024), "bioma": &"floresta"},
	&"floresta_profunda": {"limites": Rect2(0, 5120, 1536, 1024), "bioma": &"profunda"},
	&"pantano": {"limites": Rect2(-1024, 5120, 1024, 1024), "bioma": &"pantano"},
	&"montanhas": {"limites": Rect2(0, 6144, 1536, 1024), "bioma": &"montanha"},
}
const PERFIS := {
	&"vale": {"luz": Color.WHITE, "mistura": 0.0, "chuva": 1.0, "vegetacao": 1.0},
	&"bosque": {"luz": Color("#e2ebcc"), "mistura": 0.12, "chuva": 0.8, "vegetacao": 1.3},
	&"floresta": {"luz": Color("#a8c9ad"), "mistura": 0.25, "chuva": 0.5, "vegetacao": 1.6},
	&"profunda": {"luz": Color("#718f85"), "mistura": 0.45, "chuva": 0.3, "vegetacao": 1.8},
	&"pantano": {"luz": Color("#8caaa0"), "mistura": 0.35, "chuva": 0.8, "vegetacao": 1.2},
	&"montanha": {"luz": Color("#c6cad4"), "mistura": 0.12, "chuva": 1.0, "vegetacao": 0.4},
	&"caverna": {"luz": Color("#303a50"), "mistura": 1.0, "chuva": 0.0, "vegetacao": 0.0},
}

# Índice por andar: coordenadas negativas usam floor, não truncamento.
var _setores: Dictionary = {}
var _celulas: Dictionary = {}


func configurar(setores: Dictionary) -> void:
	_setores = setores
	_celulas.clear()
	for id: StringName in setores:
		var dados: Dictionary = setores[id]
		var andar: int = dados.get("andar", SUPERFICIE)
		var limites: Rect2 = dados.limites
		for celula: Vector2i in celulas_em(limites, BLOCO_INDICE):
			var chave := Vector3i(celula.x, celula.y, andar)
			if not _celulas.has(chave):
				_celulas[chave] = []
			_celulas[chave].append(id)


static func celulas_em(retangulo: Rect2, passo: int) -> Array[Vector2i]:
	var resultado: Array[Vector2i] = []
	if not retangulo.has_area() or passo <= 0:
		return resultado
	var inicio := Vector2i((retangulo.position / passo).floor())
	var fim := Vector2i((retangulo.end / passo).ceil())
	for y in range(inicio.y, fim.y):
		for x in range(inicio.x, fim.x):
			resultado.append(Vector2i(x, y))
	return resultado


func consultar(vista: Rect2, andar := SUPERFICIE) -> Array[StringName]:
	var encontrados: Dictionary = {}
	for celula: Vector2i in celulas_em(vista, BLOCO_INDICE):
		for id: StringName in _celulas.get(Vector3i(celula.x, celula.y, andar), []):
			var limites: Rect2 = _setores[id].limites
			if limites.intersects(vista):
				encontrados[id] = true
	var resultado: Array[StringName] = []
	resultado.assign(encontrados.keys())
	return resultado


static func perfil(bioma: StringName) -> Dictionary:
	var dados: Dictionary = PERFIS.get(bioma, PERFIS[&"vale"])
	return dados.duplicate()


static func luz(bioma: StringName, luz_externa: Color) -> Color:
	var dados := perfil(bioma)
	return luz_externa.lerp(dados.luz, dados.mistura)


# A margem original continua idêntica; novas águas podem declarar outros retângulos.
static func distancia_agua(ponto: Vector2, cursos: Array) -> float:
	var distancia := INF
	for campo: Rect2 in cursos:
		var curva := sin(ponto.y * 0.021) * 5.0 + sin(ponto.y * 0.043) * 3.0
		var lateral := absf(ponto.x - campo.get_center().x - curva) - campo.size.x * 0.5
		var comprimento := absf(ponto.y - campo.get_center().y) - campo.size.y * 0.5
		distancia = minf(distancia, maxf(lateral, comprimento))
	return distancia


# IDs estáveis: andar/setor/objeto, sem depender de NodePath ou posição.
static func id_estado(andar: int, setor: StringName, objeto: StringName) -> String:
	if setor.is_empty() or objeto.is_empty() or "/" in String(setor) or "/" in String(objeto):
		return ""
	return "%d/%s/%s" % [andar, setor, objeto]


static func estado_valido(dados: Dictionary) -> bool:
	for chave: Variant in dados:
		if not chave is String:
			return false
		var partes: PackedStringArray = chave.split("/")
		if partes.size() != 3 or not partes[0].is_valid_int() or partes[1].is_empty() or partes[2].is_empty():
			return false
		if not dados[chave] is Dictionary or not _valor_valido(dados[chave], 0):
			return false
	return true


static func _valor_valido(valor: Variant, profundidade: int) -> bool:
	if profundidade > 12:
		return false
	match typeof(valor):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return true
		TYPE_FLOAT:
			return is_finite(valor)
		TYPE_VECTOR2:
			return valor.is_finite()
		TYPE_ARRAY:
			for item: Variant in valor:
				if not _valor_valido(item, profundidade + 1):
					return false
			return true
		TYPE_DICTIONARY:
			for chave: Variant in valor:
				if not chave is String or not _valor_valido(valor[chave], profundidade + 1):
					return false
			return true
	return false


# Mistura espacial contínua; somente setores efetivamente ativos participam.
static func ambiente_em(ponto: Vector2, setores: Dictionary, andar := 0) -> Dictionary:
	var base := perfil(&"caverna" if andar < 0 else &"vale")
	var total := 0.0
	var soma_luz := Color(0, 0, 0, 0)
	var mistura := 0.0
	var chuva := 0.0
	var vegetacao := 0.0
	for dados: Dictionary in setores.values():
		if int(dados.get("andar", 0)) != andar:
			continue
		var limites: Rect2 = dados.limites
		var distancia := ponto.distance_to(ponto.clamp(limites.position, limites.end))
		var peso := 1.0 - smoothstep(0.0, 160.0, distancia)
		if peso <= 0.0:
			continue
		var atual := perfil(dados.get("bioma", &"caverna" if andar < 0 else &"vale"))
		soma_luz += atual.luz * peso
		mistura += atual.mistura * peso
		chuva += atual.chuva * peso
		vegetacao += atual.vegetacao * peso
		total += peso
	if total <= 0.0:
		return base
	return {"luz": soma_luz / total, "mistura": mistura / total, "chuva": chuva / total, "vegetacao": vegetacao / total}
