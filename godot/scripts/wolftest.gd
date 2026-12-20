# Só para testes: godot -- --wolftest=<pasta>. Força a noite dos lobos, faz um nascer perto do Jin e tira fotos.
extends Node
var out := ""
var t := 0.0
var step := 0
var plan := [[0.3, "force"], [3.0, "place"], [4.0, "shot:1_lobos"], [8.0, "shot:2"], [14.0, "shot:3"], [20.0, "shot:4"], [26.0, "shot:5"], [26.5, "end"]]


func _log(m) -> void:
	var s := ""
	for w in m.wolves.list:
		s += "lobo(%s nível %d quadro %d dir %d pos %.0f,%.0f vis %s olhos %d) " % [w.state, w.level, w.frame, w.row, w.x, w.y, w.node.visible, w.eyes.size()]
	print("t=%.2f %s" % [t, s])


func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	while step < plan.size() and t >= plan[step][0]:
		var a: String = plan[step][1]
		step += 1
		if a == "force":
			m.wolves.force = true
		elif a == "place":
			var P: Vector2 = jin.global_position
			var k := 0
			for w in m.wolves.list:
				w.nextSpawn = 0.0
				w.placed = false
				if not m.wolves._place(w, 120.0 + k * 40.0, 260.0):
					print("não achou lugar")
				k += 1
		elif a.begins_with("shot:"):
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_png(out.path_join(a.substr(5) + ".png"))
			_log(m)
		elif a == "end":
			get_tree().quit()
