extends Node2D

const Arte := preload("res://scripts/arte_recurso.gd")
const Inventario := preload("res://scripts/inventario.gd")
var setor: StringName
var identificador: StringName
var item: String
var colhido := false

func _ready() -> void:
	restaurar_estado(Progresso.estado_do_objeto(0, setor, identificador))

func id_persistente() -> StringName:
	return identificador

func estado_para_salvar() -> Dictionary:
	return {"colhido": colhido}

func restaurar_estado(dados: Dictionary) -> void:
	colhido = dados.get("colhido", false)
	visible = not colhido

func recolher() -> int:
	if colhido:
		return Progresso.Transferencia.INDISPONIVEL
	var resultado := Progresso.recolher_recurso(setor, identificador, item)
	if resultado == Progresso.Transferencia.OK:
		restaurar_estado({"colhido": true})
	return resultado

func _draw() -> void:
	Arte.desenhar(self, item, Vector2(0,-9), 1.2)
