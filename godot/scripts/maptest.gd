extends Node
# --maptest=pasta: abre o mapa (foto desfocada do fundo) e as configurações; mede o tempo de quadro
var out := ""
var t := 0.0
var step := 0
var acc := 0.0
var n := 0

func _shot(nm: String) -> void:
	get_tree().root.get_texture().get_image().save_png(out + "/" + nm + ".png")

func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var top = m.hud_node.top
	if step == 0 and t > 3.0:
		step = 1
		acc = 0.0
		n = 0
	elif step == 1:
		acc += dt
		n += 1
		if t > 6.0:
			print("fechado: %.2f ms" % (acc / n * 1000.0))
			step = 2
			var t0 := Time.get_ticks_usec()
			top.open_map()
			print("abrir o mapa levou %.1f ms, shader %s" % [(Time.get_ticks_usec() - t0) / 1000.0, top._map_blur.material.shader.resource_path])
			acc = 0.0
			n = 0
	elif step == 2:
		acc += dt
		n += 1
		if t > 9.0:
			print("mapa aberto: %.2f ms" % (acc / n * 1000.0))
			print("clima: ", m.weather.state_text, " | ", m.weather.reason)
			_shot("1_mapa")
			top._map.visible = false
			step = 3
	elif step == 3 and t > 9.5:
		step = 4
		var g = m.game
		if g and g.menus:
			g.menus._toggle_panel()
		_shot("2_sem")
	elif step == 4 and t > 10.5:
		_shot("3_config")
		get_tree().quit()
