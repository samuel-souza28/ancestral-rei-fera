extends Node
# --panoramatest=pasta: fotos em grade (zoom 0,5) para montar a vista de cima do Bosque e do começo do corredor leste
var out := ""
var t := 0.0
var fila: Array = []
var k := -1
var espera := 0.0
const VW := 2248.0
const VH := 1096.0
func _ready() -> void:
	var gy := 0
	for cy in [548.0, 1644.0, 2740.0, 3836.0, 4600.0 - 548.0]:
		var gx := 0
		var x := 1124.0
		while x < 16000.0:
			fila.append(["p_%d_%d" % [gx, gy], Vector2(x, cy)])
			x += VW
			gx += 1
		gy += 1
func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	jin.set_physics_process(false)
	jin.visible = false
	if t < 3.0:
		return
	if k >= 0:
		jin.global_position = fila[k][1] + Vector2(0, 0.08 * VH)
	espera -= dt
	if espera > 0.0:
		return
	if k >= 0:
		get_tree().root.get_texture().get_image().save_png(out + "/" + fila[k][0] + ".png")
	k += 1
	if k >= fila.size():
		get_tree().quit()
		return
	jin.global_position = fila[k][1] + Vector2(0, 0.08 * VH)
	m.set_zoom(0.5)
	espera = 1.6
