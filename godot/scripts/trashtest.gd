extends Node
# --trashtest=pasta: arrasta um item para a lixeira e toca de novo (eventos de toque de verdade)
var out := ""
var t := 0.0
var step := 0
var q: Array = []   # [tempo, evento]

func _shot(n: String) -> void:
	get_tree().root.get_texture().get_image().save_png(out + "/" + n + ".png")

func _ev_btn(p: Vector2, down: bool) -> InputEvent:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = down
	return e

func _ev_move(p: Vector2, rel: Vector2) -> InputEvent:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = p
	e.relative = rel
	return e

func _rect(inv, id: String) -> Rect2:
	for h in inv._hits:
		if h[1] == id:
			return h[0]
	return Rect2()

func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var inv: InvUi = m.hud_node.inv if m.hud_node.inv else null
	var L: Loot = m.loot
	if step == 0 and t > 2.0:
		step = 1
		L.reset()
		for k in ["grimorio", "varinha", "amuleto", "elmo"]:
			L.give(k, "c")
		m.hud_node.ensure_inv()
		m.hud_node.inv.open_bag()
	elif step == 1 and t > 3.0:
		step = 15
		inv.sel = 1
		inv._show_info(1)
		_shot("0_aberta")
	elif step == 15 and t > 3.3:
		step = 2
		inv.sel = -1
		var g: Rect2 = inv._grid
		var s0 := Vector2.ZERO
		for yy in range(int(g.position.y), int(g.end.y), 2):
			for xx in range(int(g.position.x), int(g.end.x), 2):
				if inv._slot_at(Vector2(xx, yy)) == 1:
					s0 = Vector2(xx + 18, yy + 18)
					break
			if s0 != Vector2.ZERO:
				break
		var tr := _rect(inv, "trash")
		print("slot1 ", s0, " lixeira ", tr, " itens ", L.count())
		var tc := tr.get_center() + Vector2(0, 30)   # o item fica 30 px acima do dedo
		var t0 := t
		q.append([t0 + 0.0, _ev_btn(s0, true)])
		q.append([t0 + 0.5, _ev_move(s0 + Vector2(10, 0), Vector2(10, 0))])
		var n := 12
		for k in n:
			var p := s0.lerp(tc, float(k + 1) / n)
			q.append([t0 + 0.6 + k * 0.04, _ev_move(p, Vector2(1, 1))])
		q.append([t0 + 1.3, "shot:1_arrastando"])
		q.append([t0 + 1.4, _ev_btn(tc, false)])
		q.append([t0 + 1.6, "shot:2_solto"])
		q.append([t0 + 1.9, _ev_btn(tr.get_center(), true)])
		q.append([t0 + 2.0, _ev_btn(tr.get_center(), false)])
		q.append([t0 + 2.3, "shot:3_descartado"])
		q.append([t0 + 2.5, "end"])
	while not q.is_empty() and t >= q[0][0]:
		var a = q.pop_front()[1]
		if a is InputEvent:
			Input.parse_input_event(a)
		elif a.begins_with("shot:"):
			_shot(a.substr(5))
			print(L.bag.slice(0, 5), " scroll ", inv.scroll, " tab ", inv.bag_tab)
			print(a, " itens ", L.count(), " arma ", inv.trash_arm, " drag ", inv._drag, " sel ", inv.sel)
		elif a == "end":
			get_tree().quit()
