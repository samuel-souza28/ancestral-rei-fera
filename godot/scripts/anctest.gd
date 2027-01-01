extends "res://scripts/podertest.gd"
# --menutest=pasta com JOGO=anctest: as cinco Ancestrais. SO=fogo|agua|raio|terra|vento|x (todas); NOITE=1


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	mo = m.monsters
	m.solar.set_mode("night" if OS.get_environment("NOITE") == "1" else "day")
	if m.feral:
		m.feral.set_feral(true)
	var P: Passivas = Passivas.current
	var pod = P.el
	var anc = pod.anc
	m.levels.lv = 89
	m.levels._recalc()
	for id in Passivas.LISTA:
		P.tidas[id] = true
	jin.global_position = Vector2(1500, 1500)
	await _dorme(0.5)
	var so := OS.get_environment("SO")
	for e in (["fogo", "agua", "raio", "terra", "vento"] if so == "x" else [so]):
		pod.el.escolhidos = [e, "terra" if e != "terra" else "vento"]
		pod.el.n = {e + "9": 3, e + "10": 5}
		if e != "terra":
			pod.el.n["terra10"] = 1
		await _limpa()
		mo.inv = 1e9
		var bs := []
		for d in [Vector2(150, 20), Vector2(230, -70), Vector2(-190, 40), Vector2(90, 110), Vector2(-260, -60)]:
			bs.append(_bicho(["slime1", "slime2", "slime3", "crab", "tronco"][bs.size()], d))
		m.hud_node.vitals.v.hp = m.hud_node.vitals.mx.hp
		m.hud_node.vitals.v.mp = 200.0
		await _dorme(1.6)
		_ok(anc.prontas().has(e), e + " pronta")
		var pt: Vector2 = m.hud_node.anc_btn._lugares()[e]
		_ok(m.hud_node.anc_btn.toque(pt) == e + "10", "o botão responde")
		var ds := []
		for r in m.hud_node.anc_btn._lugares().values():
			for id in ["magic", "jump", "run"]:
				ds.append(r.distance_to(m.hud_node._btn[id].get_global_rect().get_center()))
			for k in Feral.ORDER:
				ds.append(r.distance_to(m.hud_node.skills._btn_center(k)))
		_ok(ds.min() > 36.0, "longe dos outros botões (%.0f)" % ds.min())
		print("   HUD visível: ", m.hud_node.visible)
		m.hud_node.visible = true
		await _dorme(0.4)
		await _foto(e + "_botoes")
		var ev := InputEventScreenTouch.new()
		ev.index = 5
		ev.position = pt
		ev.pressed = true
		m.hud_node._input(ev)
		_ok(jin.conjura != null, "ergueu o cajado")
		await _dorme(0.35)
		await _foto(e + "_cajado")
		await _dorme(0.7)
		_ok(anc.agora == e, "chamou " + e)
		var ev2 := ev.duplicate()
		ev2.pressed = false
		m.hud_node._input(ev2)
		var h0: Array = bs.map(func(b): return b.hp)
		var n := 0
		var l := 0.0
		var parou := 0
		var ua := -1.0
		while anc.agora != "" and l < 22.0:
			await get_tree().process_frame
			l += get_process_delta_time()
			parou += int(anc.f == ua)
			ua = anc.f
			if n % (2 if OS.get_environment("FINO") == "1" else 3) == 0:
				_foto_ja("%s_%03d" % [e, n / (2 if OS.get_environment("FINO") == "1" else 3)])
			n += 1
		_ok(anc.agora == "" and not jin.special and jin.jump_z <= 0.0, "%s terminou (%.1f s, %d quadros à espera)" % [e, l, parou])
		var fer := []
		for i in bs.size():
			fer.append(snappedf(h0[i] - bs[i].hp, 0.1))
		_ok(fer.filter(func(x): return x > 1.0).size() >= 3, "feriu %s (vida de um slime no 89: %.0f)" % [fer, _nivelado()])
		_ok(float(anc.cd[e]) > 25.0, "recarga %.0f s" % anc.cd[e])
		await _dorme(0.5)
		m.hud_node.visible = true
		await _dorme(0.2)
		await _foto(e + "_depois")
		if e == "fogo":
			_ok(anc.asas > 3.0 and P.passo() > 1.25, "asas por %.1f s" % anc.asas)
			for d in 8:
				jin.dir = d
				await _dorme(0.15)
				await _foto("asa_%d" % d)
		if e == "terra":
			var v0: float = m.hud_node.vitals.v.hp
			anc.casco = 2.0
			for i in 6:
				m.hud_node.vitals.hurt(400.0, null)
			_ok(m.hud_node.vitals.v.hp >= v0, "ninguém fere no casco")
	print("FIM erros=", erros)
	get_tree().quit()


func _nivelado() -> float:
	var x := {"t": "slime1", "hp": 1.0, "lv": 89}
	mo.levels.scale(x)
	return float(x.get("hpMax", 0.0))


func _foto_ja(n: String) -> void:
	get_viewport().get_texture().get_image().save_jpg(DisplayServer.get_name() + "" if false else _pasta() + "/" + n + ".jpg", 0.86)


func _pasta() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menutest="):
			return a.trim_prefix("--menutest=")
	return "/tmp"
