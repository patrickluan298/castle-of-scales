extends RefCounted

const CENARIO := 1
const ALCANCE_KIRO := 380.0
const ALCANCE_KIRO_CHUVA := 270.0


static func entre_pontos(mundo: World2D, origem: Vector2, alvo: Vector2) -> bool:
	var raio := PhysicsRayQueryParameters2D.create(origem, alvo, CENARIO)
	return mundo.direct_space_state.intersect_ray(raio).is_empty()


static func dentro_do_arco(origem: Vector2, alvo: Vector2, direcao: Vector2, alcance: float, cosseno: float) -> bool:
	var deslocamento := alvo - origem
	return deslocamento.length_squared() <= alcance * alcance and deslocamento.normalized().dot(direcao) >= cosseno
