extends Node
# --bordatest=pasta: visão geral do Bosque com zoom bem afastado e fotos das bordas norte e leste
var out := ""
var t := 0.0
var step := 0
var fila := [["0_geral", Vector2(3900, 2300), 0.13], ["1_geral_leste", Vector2(9500, 2300), 0.13],
	["2_norte_oeste", Vector2(1500, 150), 0.5], ["3_norte_meio", Vector2(4000, 150), 0.5], ["4_norte_leste", Vector2(6800, 150), 0.5],
	["5_leste_norte", Vector2(7650, 800), 0.5], ["6_leste_meio", Vector2(7650, 2300), 0.5], ["7_leste_sul", Vector2(7650, 3900), 0.5],
	["8_montanha_cinza", Vector2(9400, 2700), 0.35], ["9_montanha_corredor", Vector2(12900, 3000), 0.35]]
var k := -1
var espera := 0.0
func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	jin.set_physics_process(false)
	if t < 3.0:
		return
	if k >= 0:
		jin.global_position = fila[k][1]
	espera -= dt
	if espera > 0.0:
		return
	if k >= 0:
		get_tree().root.get_texture().get_image().save_png(out + "/" + fila[k][0] + ".png")
	k += 1
	if k >= fila.size():
		get_tree().quit()
		return
	jin.global_position = fila[k][1]
	m.set_zoom(fila[k][2])
	espera = 4.0 if fila[k][2] < 0.2 else 2.0
