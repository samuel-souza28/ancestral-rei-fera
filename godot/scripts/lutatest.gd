extends "res://scripts/anctest.gd"
# --menutest=pasta com JOGO=lutatest: os poderes de luta. SO=fogo (elemento) ou SO=fogo1 (um só); NOITE=1; NV=nível do poder


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	mo = m.monsters
	mo.inv = 1e9
	m.solar.set_mode("night" if OS.get_environment("NOITE") == "1" else "day")
	if m.feral:
		m.feral.set_feral(true)
	var P: Passivas = Passivas.current
	var pod = P.el
	var lut = pod.lut
	var el = pod.el
	m.levels.lv = 89
	m.levels._recalc()
	for id in Passivas.LISTA:
		P.tidas[id] = true
	jin.global_position = Vector2(1480, 1560)
	await _dorme(0.5)
	var so := OS.get_environment("SO")
	var e: String = so.rstrip("0123456789")
	var nv := int(OS.get_environment("NV")) if OS.get_environment("NV") != "" else 5
	var ids: Array = lut.CUSTO.keys().filter(func(k): return k.begins_with(e) and (so == e or so == k))
	el.escolhidos = [e]
	el.barra = []
	el.n = {}
	for k in ids:
		_ok(el.pronto(k), k + " pronto")
		el.n[k] = nv - 1
		if el.n[k] == 0:
			el.n.erase(k)
		var antes: int = el.barra_viva().size()
		el.n[k] = nv
		if antes < 4:
			el.troca_barra(k)
	_ok(el.barra_viva().size() == mini(4, ids.size()), "barra: %s" % [el.barra_viva()])
	if ids.size() > 4:
		_ok(not el.troca_barra(ids[4]), "a quinta não cabe")
	for k in ids:
		await _limpa()
		if not k in el.barra_viva():
			el.troca_barra(el.barra_viva()[0])
			el.troca_barra(k)
		var bs := []
		for d in [Vector2(130, 10), Vector2(215, -45), Vector2(-150, 40), Vector2(60, 95), Vector2(250, 50)]:
			bs.append(_bicho(["slime1", "slime2", "slime3", "crab", "slime1"][bs.size()], d))
		m.hud_node.vitals.v.hp = m.hud_node.vitals.mx.hp
		m.hud_node.vitals.v.mp = 200.0
		lut.cd = {}
		await _dorme(1.3)
		var b: Dictionary = m.hud_node.anc_btn._botoes()
		_ok(m.hud_node.anc_btn.toque(b[k][0]) == k, "o botão de %s responde" % k)
		if k == ids[0]:
			await _foto("botoes")
		var ev := InputEventScreenTouch.new()
		ev.index = 5
		ev.position = b[k][0]
		ev.pressed = true
		var mp0: float = m.hud_node.vitals.v.mp
		m.hud_node._input(ev)
		var ev2 := ev.duplicate()
		ev2.pressed = false
		m.hud_node._input(ev2)
		_ok(float(lut.cd.get(k, 0.0)) > 3.0 and m.hud_node.vitals.v.mp < mp0 - 5.0, "%s: recarga %.0f s" % [k, lut.cd.get(k, 0.0)])
		_ok(jin.conjura != null, "ergueu o cajado")
		var h0: Array = bs.map(func(x): return x.hp)
		var l := 0.0
		var n := 0
		var perseguiu := false
		var voou := 0.0
		var mod = lut._mod[e]
		while (l < 1.0 or not mod._ob.is_empty()) and l < 16.0:
			await get_tree().process_frame
			l += get_process_delta_time()
			if n % 2 == 0:
				_foto_ja("%s_%03d" % [k, n / 2])
			n += 1
			voou = maxf(voou, jin.voa)
			if k == "agua3" and l > 1.6 and l < 3.2:             # três quadros seguidos: um bicho atordoado ou levando golpe guarda o estado antigo sem andar
				for x in bs:
					var cor: int = int(x.get("corre", 0)) + 1 if x.st == "chase" and float(x.get("tonto", 0.0)) <= 0.0 and float(x.hurtT) <= 0.0 and not x.dead else 0
					x["corre"] = cor
					perseguiu = perseguiu or cor >= 3
		var fer := []
		for i in bs.size():
			fer.append(snappedf(h0[i] - bs[i].hp, 0.1))
		_ok(mod._ob.is_empty(), "%s acabou em %.1f s" % [k, l])
		if k == "vento2":
			_ok(voou > 0.0 and mod.asas > 0.0, "asas: voando a %.0f, por mais %.1f s" % [jin.voa, mod.asas])
			_ok(pod.passo() > 1.25, "mais rápido no ar")
			mod.asas = 0.01
		elif k == "agua3":
			_ok(not perseguiu and jin.modulate.a > 0.99, "na névoa ninguém persegue o Jin, e ele volta a aparecer")
		else:
			_ok(fer.any(func(x): return x > 1.0), "%s feriu %s" % [k, fer])
	var sobra := 0
	for x in Vfx.current.ysort.get_children():
		if x is Sprite2D and x.texture != null and "elem/" in x.texture.resource_path:
			sobra += 1
	_ok(sobra == 0, "nenhuma peça ficou no cenário")
	if so == e:
		hud.inv.abre_elemental()
		var ui = hud.inv.elemental
		ui._mostra(ids[2 if ids.size() > 2 else 0])
		await _dorme(1.0)
		_ok(ui._painel.position.y + ui._painel.size.y <= ui.size.y + 1.0, "o painel cabe na tela (%.0f de %.0f)" % [ui._painel.position.y + ui._painel.size.y, ui.size.y])
		await _foto("arvore2")
		ui._mostra(ids[0])
		await _dorme(1.6)
		_ok(ui._b_barra.visible, "botão da barra: " + ui._b_barra.text)
		await _foto("arvore")
		el.barra.pop_back()
		var tinha: bool = ids[0] in el.barra_viva()
		ui._b_barra.pressed.emit()
		_ok((ids[0] in el.barra_viva()) != tinha, "põe e tira da luta")
		ui.fecha()
	print("FIM erros=", erros)
	get_tree().quit()
