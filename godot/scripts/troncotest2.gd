extends Node
var out := ""
var t := 0.0
var step := 0
var pos := Vector2.ZERO
func _shot(nm: String) -> void:
	var img: Image = get_tree().root.get_texture().get_image()
	var vs := img.get_size()
	img.get_region(Rect2i(vs.x / 2 - 150, int(vs.y * 0.58) - 220, 300, 300)).save_png(out + "/" + nm + ".png")
func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	jin.set_physics_process(false)
	var tr: Dictionary = m._trees[0]
	if pos == Vector2.ZERO:
		var poly := PackedVector2Array()
		for q in tr.poly:
			poly.append(Vector2(q[0], q[1]))
		var c: Vector2 = m._poly_col(poly, float(tr.x))
		pos = Vector2(float(tr.x), c.x - 1.0)
	jin.global_position = pos
	jin.modulate = Color(3, 0, 3, 1)
	RenderingServer.global_shader_parameter_set("jin_hole", Vector4.ZERO)
	var n: Node2D = m._tree_nodes[0]
	if step == 0 and t > 3.0:
		_shot("a_normal"); n.modulate = Color(0.3, 1.5, 0.3, 1); step = 1
	elif step == 1 and t > 3.5:
		_shot("b_arvore_verde"); m.set_process(false); var d := 10000.0 - n.position.y; n.position.y += d
		for c in n.get_children():
			c.position.y -= d
		step = 2
	elif step == 2 and t > 4.0:
		_shot("c_arvore_z5")
		jin._spr.self_modulate.a = 0.0
		step = 3
	elif step == 3 and t > 4.5:
		_shot("d_sem_sprite")
		jin._spr.self_modulate.a = 1.0
		n.visible = false
		step = 4
	elif step == 4 and t > 5.0:
		_shot("e_arvore_escondida")
		print("pai árvore ", n.get_parent().get_path(), " pai jin ", jin.get_parent().get_path(), " ysort ", n.get_parent().y_sort_enabled, " z árvore ", n.z_index, " z jin ", jin.z_index, " jin top_level ", jin.top_level, " spr z ", jin._spr.z_index, " spr top ", jin._spr.top_level)
		print("filhos do ysort: ", n.get_parent().get_child_count(), " índice árvore ", n.get_index(), " índice jin ", jin.get_index())
		for c in n.get_children():
			print(c.name, " ", c.get_class(), " pos ", c.position, " vis ", c.visible, " z ", c.z_index, " mat ", (c.material.shader.resource_path if c.material is ShaderMaterial else c.material))
		print("nó ", n.position, " jin ", jin.global_position)
		get_tree().quit()
