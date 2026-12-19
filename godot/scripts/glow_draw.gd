extends Node2D
# Desenha as luzes dos vaga-lumes por cima da atmosfera (a v508 desenha depois do véu da noite).
var insects: Insects

func _ready() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func _draw() -> void:
	if insects:
		insects.draw_glows(self)
