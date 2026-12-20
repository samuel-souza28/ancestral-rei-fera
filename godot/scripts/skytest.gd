extends Node
# --skytest=pasta: noite limpa no Angelim (estrelas não podem cobrir a árvore), depois Luz desligada e animações paradas
var out := ""
var t := 0.0
var step := 0

func _shot(n: String) -> void:
	get_tree().root.get_texture().get_image().save_png(out + "/" + n + ".png")

func _count(m) -> Array:
	var nl: NightLights = m.night_lights
	var shown := 0
	var on_tree := 0
	for key in nl._dots:
		var l: PackedFloat32Array = nl._dots[key]
		for i in range(0, l.size(), 7):
			var x := l[i]
			var y := l[i + 1]
			if not nl.view.has_point(Vector2(x, y)):
				continue
			if nl._star_hidden(x, y):
				continue
			shown += 1
			if m.giant.covers(x, y):
				on_tree += 1
	var cov := 0
	for key in nl._dots:
		var l2: PackedFloat32Array = nl._dots[key]
		for i in range(0, l2.size(), 7):
			if nl.view.has_point(Vector2(l2[i], l2[i + 1])) and m.giant.covers(l2[i], l2[i + 1]):
				cov += 1
	print("na tela: estrelas sob a copa (escondidas agora) = ", cov)
	return [shown, on_tree]

func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var pl: Node2D = m.get_node("YSort/Jin")
	m.solar.cloud = 0.0
	m.solar.precip = 0.0
	if step == 0 and t > 1.5:
		step = 1
		var nl: NightLights = m.night_lights
		var hit := []
		for key in nl._dots:
			var l: PackedFloat32Array = nl._dots[key]
			for i in range(0, l.size(), 7):
				if m.giant.covers(l[i], l[i + 1]):
					hit.append(Vector2(l[i], l[i + 1]))
		print("estrelas do rio dentro do Angelim: ", hit.size())
		if hit.size() > 0:
			pl.global_position = hit[hit.size() / 2] + Vector2(0, 150)
		else:
			pl.global_position = Vector2(float(m.giant.G.x) + 40.0, float(m.giant.G.y) + 60.0)
	elif step == 1 and t > 4.0:
		step = 2
		var c := _count(m)
		print("estrelas visiveis=", c[0], " sobre_angelim=", c[1], " mascara=", m.giant._aw, "x", m.giant._ah)
		_shot("1_angelim_luz")
		m.set_light(false)
	elif step == 2 and t > 5.0:
		step = 3
		print("luz desligada: sky=", m.night_lights._sky, " noite_atm=", m.atmosphere.get("nightness") if m.get("atmosphere") else "?")
		_shot("2_angelim_sem_luz")
		m.set_light(true)
		m.set_water_anim(false)
		m.set_tree_anim(false)
		m.set_plant_anim(false)
	elif step == 3 and t > 6.0:
		step = 4
		_shot("3_animacoes_paradas")
		m.set_water_anim(true)
		m.set_tree_anim(true)
		m.set_plant_anim(true)
	elif step == 4 and t > 7.0:
		get_tree().quit()
