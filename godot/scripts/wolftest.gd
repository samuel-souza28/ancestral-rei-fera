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


# ANDA=1: os dois lobos andam nas oito direções; recortes l_<dir>_<k>.png (branco) e a_<dir>_<k>.png (Âmbar)
func _anda(m) -> void:
	var jin = m.get_node("YSort/Jin")
	await get_tree().create_timer(1.0).timeout
	m.wolves.force = true
	m.lobo.force = true
	await get_tree().create_timer(5.0).timeout
	var P: Vector2 = jin.global_position
	var casa := Vector2.ZERO
	for d in 8:
		jin.global_position = P
		await get_tree().create_timer(0.6).timeout
		var u := Vector2(0, -1).rotated(d * PI / 4)
		for q in ([1] if OS.get_environment("SO") == "ambar" else [0, 1]):
			for k in 6:
				var w = m.wolves.list[0]
				if q == 0:
					if k == 0:
						w.placed = true
						w.x = P.x - 150 - u.x * 40
						w.y = P.y + 10 - u.y * 40
						w.tx = w.x + u.x * 400
						w.ty = w.y + u.y * 400
						w.state = "walk"
						w.level = 0
						w.startAt = 0.0
						w.v = 50.0
						w.hidAt = null
				elif k == 0:
					if casa == Vector2.ZERO:
						casa = m.lobo.home()
						jin.global_position = casa + Vector2(120, 30)
						m.hill.level = 1
						await get_tree().create_timer(6.0).timeout
						print("lugar do Âmbar ", casa, " ", m.lobo.state)
					m.hill.level = 1
					jin.global_position = casa + Vector2(150, 60)
					m.lobo.x = casa.x - u.x * 50
					m.lobo.y = casa.y - u.y * 50
					m.lobo.state = "here"
					m.lobo.alpha = 1.0
					m.lobo.tx = m.lobo.x + u.x * 400
					m.lobo.ty = m.lobo.y + u.y * 400
					m.lobo.mode = "walk"
					m.lobo.start_at = 0.0
					m.lobo.v = 62.0
				await get_tree().create_timer(0.3).timeout
				await RenderingServer.frame_post_draw
				var im := get_tree().root.get_texture().get_image()
				var o := Vector2(w.x, w.y) if q == 0 else Vector2(m.lobo.x, m.lobo.y)
				var c: Vector2 = get_viewport().get_canvas_transform() * o
				c *= Vector2(im.get_size()) / get_viewport().get_visible_rect().size
				var R := 200
				im.get_region(Rect2i(int(c.x) - R, int(c.y) - 320, R * 2, 360)).save_png(out.path_join("%s_%d_%d.png" % ["l" if q == 0 else "a", d, k]))
				if k == 3:
					print("dir ", d, " ", "branco " + str([w.row, w.frame, w.moving]) if q == 0 else "ambar " + str([m.lobo.shown_dir, m.lobo.pose, m.lobo.moving, m.lobo.state]))
	get_tree().quit()


func _ready() -> void:
	if OS.get_environment("ANDA") == "1":
		plan = []
		_anda.call_deferred(get_parent())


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
