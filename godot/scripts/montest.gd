# Só para testes no computador: godot -- --montest=<pasta>. Faz nascer monstros perto do Jin, lança
# bolas de fogo, deixa os monstros atacarem e tira fotos; imprime vida e estado de cada um.
extends Node
var out := ""
var t := 0.0
var step := 0
var plan := [[0.3, "spawn"], [2.0, "shot:1_monstros"], [2.2, "cast"], [2.75, "shot:2_acerto"], [3.0, "cast"], [3.7, "cast"], [4.4, "cast"],
	[4.75, "shot:3_ko"], [5.2, "shot:4_morte"], [6.5, "shot:5_ataque"], [8.0, "shot:6_luta"], [9.5, "shot:7_fim"], [9.8, "end"]]


func _log(m) -> void:
	var s := ""
	for e in m.monsters.list:
		s += "%s(hp %.1f %s %s) " % [e.t, e.hp, e.st, e.an]
	print("t=%.2f vida=%.0f/%.0f  %s" % [t, m.levels.vitals.v.hp, m.levels.vitals.mx.hp, s])


func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	if t < 0.5:
		jin.dir = 2
	while step < plan.size() and t >= plan[step][0]:
		var a: String = plan[step][1]
		step += 1
		if a == "spawn":
			m.monsters.clock_override = 1150.0
			var P: Vector2 = jin.global_position
			for d in [["slime1", 150, 0], ["slime3", 210, -70], ["crab", -170, 40], ["slimeambar", 30, 150], ["fungomawcap", -220, -110], ["tronco", 230, 130]]:
				var e: Dictionary = m.monsters.spawn(d[0], P.x + d[1], P.y + d[2], "red")
				if not e.is_empty():
					e.born = 1.0
		elif a == "cast":
			jin.dir = 2
			m.fire.mag_press()
			m.fire.mag_release()
		elif a.begins_with("shot:"):
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_png(out.path_join(a.substr(5) + ".png"))
			_log(m)
		elif a == "end":
			get_tree().quit()
	if int(t * 4) != int((t - dt) * 4):
		_log(m)
