extends Node
# --bordatest=pasta: visão geral do Bosque com zoom bem afastado e fotos das bordas norte e leste
var out := ""
var t := 0.0
var step := 0
var fila := [["1_bosque", Vector2(1300, 660), 0.7], ["2_patamar1", Vector2(2500, 330), 0.7], ["3_patamar2", Vector2(1500, 60), 0.5], ["4_colina", Vector2(6400, 200), 0.5],
	["5_alto", Vector2(7050, -560), 0.7], ["6_leste", Vector2(7700, 1700), 0.5], ["7_passagem", Vector2(8300, 2960), 0.5], ["8_cinza", Vector2(10760, 2560), 0.35], ["9_corredor", Vector2(13440, 3700), 0.35],
	["a_garganta", Vector2(4662, 560), 0.7], ["b_canto", Vector2(8600, 600), 0.5], ["c_cume", Vector2(13300, 1500), 0.7], ["d_caverna", Vector2(1890, 385), 0.7]]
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
