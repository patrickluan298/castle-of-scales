extends PointLight2D

enum Tipo { LANTERNA, TOCHA, CRISTAL, FUNGO, FOGO_AZUL }
@export var tipo: Tipo = Tipo.LANTERNA
@export var alcance := 160.0
@export var potencia := 0.65
@export var somente_noite := false
@export var margem_visivel := 160.0

static func textura_radial() -> GradientTexture2D:
	var gradiente := Gradient.new()
	gradiente.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradiente.colors = PackedColorArray([Color(1, 0.82, 0.48, 0.85), Color(1, 0.62, 0.22, 0.42), Color(1, 0.48, 0.1, 0)])
	var resultado := GradientTexture2D.new()
	resultado.gradient = gradiente
	resultado.width = 160
	resultado.height = 160
	resultado.fill = GradientTexture2D.FILL_RADIAL
	resultado.fill_from = Vector2(0.5, 0.5)
	resultado.fill_to = Vector2(1, 0.5)
	return resultado


func _ready() -> void:
	if not texture:
		texture = textura_radial()
		if tipo in [Tipo.CRISTAL, Tipo.FUNGO, Tipo.FOGO_AZUL]:
			var gradiente := Gradient.new()
			gradiente.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
			(texture as GradientTexture2D).gradient = gradiente
	texture_scale = alcance / float(texture.get_width())
	match tipo:
		Tipo.CRISTAL: color = Color("#78c8ff")
		Tipo.FUNGO: color = Color("#8ee7b5")
		Tipo.FOGO_AZUL: color = Color("#559aff")
		_: color = Color.WHITE
	atualizar(1.0)


func atualizar(fator_noite: float, vista := Rect2()) -> void:
	var fator := clampf(fator_noite, 0.0, 1.0) if somente_noite else 1.0
	var perto := not vista.has_area() or vista.grow(margem_visivel + alcance * 0.5).has_point(global_position)
	energy = potencia * fator
	enabled = perto and energy > 0.001
