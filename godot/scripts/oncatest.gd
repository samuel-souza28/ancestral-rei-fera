# Só para testes: godot -- --oncatest=<pasta>. Força as onças, leva o Jin para perto, faz nascer um monstro
# ao lado de uma onça, deixa um coelho fugir, ataca a onça com fogo e tira fotos.
extends Node
var out := ""
var t := 0.0
var step := 0
var plan := [[0.3, "force"], [4.0, "near"], [5.5, "shot:1_oncas"], [6.0, "mon"], [8.0, "shot:2_luta"], [10.0, "shot:3_luta"],
	[11.0, "atk"], [11.3, "atk"], [11.6, "atk"], [12.0, "shot:4_brava"], [14.0, "shot:5_ataque"], [15.0, "hurt"], [16.5, "shot:6_foge"],
	[19.0, "shot:7_some"], [19.5, "end"]]


func _log(m) -> void:
	var s := ""
	for o in m.onca.list:
		s += "onça(%s hp %.0f/%.0f a %.2f brava %.1f esc %s pos %.0f,%.0f) " % [o.st, o.hp, o.hpMax, o.alpha, o.angry, o.hide, o.x, o.y]
	var ms := ""
	for e in m.monsters.list:
		ms += "%s(hp %.1f %s) " % [e.t, e.hp, e.st]
	print("t=%.2f jin=%.0f/%.0f  %s %s" % [t, m.levels.vitals.v.hp, m.levels.vitals.mx.hp, s, ms])


func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	while step < plan.size() and t >= plan[step][0]:
		var a: String = plan[step][1]
		step += 1
		if a == "force":
			m.onca.force = true
		elif a == "near":
			if m.onca.list.is_empty():
				print("nenhuma onça")
				get_tree().quit()
				return
			var o: Dictionary = m.onca.list[0]
			jin.global_position = Vector2(o.x - 260, o.y + 40)
			o.st = "idle"
			o.wait = 3.0
		elif a == "mon":
			var o: Dictionary = m.onca.list[0]
			m.monsters.clock_override = 1150.0
			var e: Dictionary = m.monsters.spawn("slime3", o.x + 120, o.y + 10, "red")
			if not e.is_empty():
				e.born = 1.0
		elif a == "atk":
			var o: Dictionary = m.onca.list[0]
			jin.global_position = Vector2(o.x - 70, o.y)
			jin.dir = 2
			print("arco acertou: ", m.onca.jin_arc(90.0, 1.2, 1.0, "test"))
		elif a == "hurt":
			var o: Dictionary = m.onca.list[0]
			m.onca.hurt(o, o.hp * 0.85, jin.global_position.x, jin.global_position.y, "jin")
		elif a.begins_with("shot:"):
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_png(out.path_join(a.substr(5) + ".png"))
			_log(m)
		elif a == "end":
			_log(m)
			get_tree().quit()
