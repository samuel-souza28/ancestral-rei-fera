extends "res://scripts/anctest.gd"
# JOGO=uitest: a tela na luta com TODOS os poderes; cada botão responde ao próprio toque e nenhum encosta no outro


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	mo = m.monsters
	m.solar.set_mode("day")
	m.feral.set_feral(true)
	var P: Passivas = Passivas.current
	m.levels.lv = 89
	m.levels._recalc()
	for id in Passivas.LISTA:
		P.tidas[id] = true
	P.el.el.escolhidos = ["agua", "terra"]
	P.el.el.n = {"agua10": 3, "terra10": 2}
	for k in ["agua1", "agua3", "agua5", "agua7"]:
		P.el.el.n[k] = 3
	for k in P.el.lut.CUSTO.keys():
		if P.el.el.barra_viva().size() < 4 and (k.begins_with("agua") or k.begins_with("terra")):
			P.el.el.n[k] = 3
			P.el.el.troca_barra(k)
	jin.global_position = Vector2(1500, 1500)
	await _limpa()
	mo.inv = 1e9
	hud.visible = true
	await _dorme(3.5)
	await _foto("1_calma")
	for d in [Vector2(150, 20), Vector2(230, -70), Vector2(-190, 40), Vector2(90, 110), Vector2(-260, -60)]:
		_bicho("slime2", d)
	hud.vitals.v.mp = 200.0
	await _dorme(1.6)
	await _foto("2_luta")
	var cs := []
	for k in Feral.ORDER:
		var c: Vector2 = hud.skills._btn_center(k)
		_ok(hud.anc_btn.toque(c) == "" and hud.skills.hit(c) == k, k)
		cs.append([k, c, hud.skills._btn_size(k) / 2.0])
	var b: Dictionary = hud.anc_btn._botoes()
	_ok(b.size() == 6, "6 poderes no anel de fora (%d)" % b.size())
	for k in b:
		_ok(hud.anc_btn.toque(b[k][0]) == k and hud.skills.hit(b[k][0]) == "", k)
		cs.append([k, b[k][0], b[k][1]])
	for k in hud._btn:
		var r: Rect2 = hud._btn[k].get_global_rect()
		_ok(hud._hit(k, r.get_center()) and hud.skills.hit(r.get_center()) == "", k)
		cs.append([k, r.get_center(), r.size.x / 2.0])
	var vs: Vector2 = hud.get_viewport().get_visible_rect().size
	var pior := 99.0
	var quem := ""
	for i in cs.size():
		_ok(Rect2(Vector2.ZERO, vs).grow(-cs[i][2]).has_point(cs[i][1]), "%s dentro da tela" % cs[i][0])
		for j in i:
			var f: float = cs[i][1].distance_to(cs[j][1]) - cs[i][2] - cs[j][2]
			if f < pior:
				pior = f
				quem = "%s-%s" % [cs[i][0], cs[j][0]]
	_ok(pior > 1.5, "folga mínima %.1f (%s)" % [pior, quem])
	hud.toast("Um chorinho fino ecoa por perto... Alguém precisa de ajuda!")
	await _dorme(1.5)
	await _foto("3_aviso")
	print("FIM erros=", erros)
	get_tree().quit()
