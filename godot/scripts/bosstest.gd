# Só para testes: godot -- --bosstest=<pasta>. Faz o Besouro de Âmbar aparecer, passa pelas fases
# (couraça, fúria com as pedras, atordoado, segunda fúria, queda) e tira fotos de cada uma.
extends Node
var out := ""
var t := 0.0
var step := 0
var plan := [[0.5, "spawn"], [3.0, "shot:1_desperta"], [6.0, "shot:2_luta"], [7.0, "hp:0.74"], [8.0, "shot:3_couraca"], [10.0, "shot:4_couraca2"],
	[10.5, "hp:0.49"], [13.0, "shot:5_furia"], [14.5, "shot:6_furia2"], [15.0, "stones"], [15.6, "shot:7_atordoado"], [17.0, "hit"], [17.2, "hit"],
	[18.5, "shot:8_volta"], [19.0, "hp:0.24"], [23.0, "shot:9_furia3"], [23.5, "stones"], [24.0, "kill"], [24.5, "kill"], [25.2, "shot:10_queda"],
	[28.5, "shot:11_fim"], [29.0, "end"]]


func _log(m) -> void:
	var b: Besouro = m.boss
	var s := "on=%s eng=%s " % [b.on, b.eng]
	if b.m != null:
		s += "st=%s an=%s hp=%.1f/%.1f armor=%s fury=%d sc=%.2f " % [b.m.st, b.m.an, b.m.hp, b.m.hp0, b.m.armor, b.fury_n, b.sc]
	var hp := []
	for st in m.runes.stones:
		hp.append(st.hp)
	print("t=%.2f %s pedras=%s jin=%s vida=%.0f msg='%s' mons=%d" % [t, s, str(hp), str(b.player.global_position.round()), m.levels.vitals.v.hp, b.status_text(), m.monsters.list.size()])


func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var b: Besouro = m.boss
	while step < plan.size() and t >= plan[step][0]:
		var a: String = plan[step][1]
		step += 1
		if a == "spawn":
			b.test_spawn(10.0)
		elif a.begins_with("hp:"):
			if b.m != null:
				b.m.hp = b.m.hp0 * float(a.substr(3))
		elif a == "stones":
			for s in m.runes.stones:
				for k in 8:
					b.hit_stone(s, 1.0)
		elif a == "hit":
			if b.m != null:
				b.player.global_position = Vector2(b.m.x, b.m.y + 80)
				print("golpe: ", m.monsters.damage(b.m, 5.0, 0, 1, 0, "garras"), " hp=", b.m.hp)
		elif a == "kill":
			if b.m != null:
				print("golpe final: ", m.monsters.damage(b.m, 200.0, 0, 1, 0, "garras"), " hp=", b.m.hp, " st=", b.m.st)
		elif a.begins_with("shot:"):
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_png(out.path_join(a.substr(5) + ".png"))
			_log(m)
		elif a == "end":
			_log(m)
			print("derrotado salvo: ", b._beaten)
			get_tree().quit()
