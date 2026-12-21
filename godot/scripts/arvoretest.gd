extends Node
# --arvoretest=pasta: Jin atrás do tronco de um âmbar (dia e noite) e uma árvore na frente de um âmbar à noite
var out := ""
var t := 0.0
var step := 0
var pos := Vector2(1945, 1345)

func _shot(nm: String) -> void:
	get_tree().root.get_texture().get_image().save_png(out + "/" + nm + ".png")

func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	jin.set_physics_process(false)
	jin.global_position = pos
	if step == 0 and t > 3.0:
		m.solar.mode = "day"; step = 1
	elif step == 1 and t > 5.0:
		_shot("1_dia_atras_tronco"); pos = Vector2(1945, 1395); step = 2
	elif step == 2 and t > 6.5:
		_shot("2_dia_frente_tronco"); pos = Vector2(1945, 1345); m.solar.mode = "night"; step = 3
	elif step == 3 and t > 9.0:
		_shot("3_noite_atras_tronco"); pos = Vector2(2440, 1590); step = 4
	elif step == 4 and t > 11.0:
		_shot("4_noite_arvore_na_frente"); get_tree().quit()
