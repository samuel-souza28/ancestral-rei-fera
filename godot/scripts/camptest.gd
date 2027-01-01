extends "res://scripts/salamandratest.gd"
# JOGO=camptest: o 4º andar (Salão das Colunas): acampamento seguro, guerreiros e lince lutando, mirante, cabana, escada; SO=tudo|luta


func _leva(p: Vector2, s := 1.2) -> void:
	jin.global_position = p
	jin._cam.reset_smoothing()
	await _dorme(s)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	mo = m.monsters
	g = it.gruta
	m.solar.set_mode("night" if OS.get_environment("NOITE") == "1" else "day")
	for c in [mo.gelo.tatu, mo.gelo.salamandra, mo.gelo.rei]:
		c._venceu = Time.get_unix_time_from_system()
	m.torre._vista["acampamento"] = true
	m.torre._vista["mirante"] = true
	m.torre._vista["cabana"] = true
	m.torre._vista["gruta4"] = true
	m.torre._vista["gruta3_chefe"] = true
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.5)
	g.entra("gruta3")
	_ok(await _espera_sala("gruta3"), "3º andar")
	await _leva(g.o() + g.DESCIDA["gruta3"] + Vector2(0, -140))
	await _foto("a_escada_do_3")
	_ok(g._pocos.size() > 0, "a descida do 3º para o 4º está aberta")
	jin.global_position = g.o() + g.DESCIDA["gruta3"] + Vector2(0, -20)
	_ok(await _espera_sala("gruta4"), "4º andar")
	await _dorme(1.0)
	await _foto("b_chegada")
	var a = g.campo
	_ok(a.ligado and a._gente.size() == 7, "acampamento montado")
	# alcance: de toda sala se chega a toda sala
	var ruins: Array = []
	var visto := {}
	var fila: Array = [Vector2i((Vector2(g.d.entrada[0], g.d.entrada[1]) / 32.0).floor())]
	visto[fila[0]] = true
	while not fila.is_empty():
		var q: Vector2i = fila.pop_back()
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = q + v
			var w: Vector2 = g.o() + Vector2(n) * 32.0 + Vector2(16, 16)
			if not visto.has(n) and not g.barra(w.x, w.y):
				visto[n] = true
				fila.append(n)
	for q in g.d.salas:
		var c := Vector2i((Vector2(q[1], q[2]) / 32.0).floor())
		var ok := false
		for x in range(-8, 9):
			for y in range(-8, 9):
				ok = ok or visto.has(c + Vector2i(x, y))
		if not ok:
			ruins.append(q[0])
	_ok(ruins.is_empty(), "todas as %d salas são alcançáveis %s" % [g.d.salas.size(), ruins])
	for n in g._ninhos:
		if not n.has("parede"):
			_ok(not g.barra(n.p.x, n.p.y) and not a.dentro_do_campo(n.p), "ninho livre %s" % n.t) if g.barra(n.p.x, n.p.y) or a.dentro_do_campo(n.p) else null
	await _leva(a.C + Vector2(0, 170), 2.0)
	await _foto("c_acampamento")
	await _leva(a.C + a.CABANA + Vector2(60, 110), 1.5)
	await _foto("d_cabana")
	await _leva(a.C + Vector2(-560, 300), 1.5)
	await _foto("d_oeste")
	await _leva(a.C + Vector2(560, 300), 1.5)
	await _foto("d_leste")
	await _leva(a._mira + Vector2(0, 150), 3.0)
	await _foto("e_mirante")
	for px in [0.0, -230.0, 250.0]:             # anda contra o muro: para no pé dele, não sobe
		await _leva(a._mira + Vector2(px, 150), 0.3)
		for k in 40:
			hud.stick_vector = Vector2(0, -1)
			await _dorme(0.05)
		hud.stick_vector = Vector2.ZERO
		_ok(jin.global_position.y > a._mira.y + 30.0 and jin.global_position.y < a._mira.y + 120.0, "para no pé do muro (%.0f)" % (jin.global_position.y - a._mira.y))
		await _foto("e_muro%d" % int(px))
	await _leva(a._mira + Vector2(-330, 130), 2.0)
	await _foto("e_mirante2")
	await _leva(a._mira + Vector2(-760, 200), 2.0)
	await _foto("e_mirante3")
	await _leva(a._mira + Vector2(740, 200), 2.0)
	await _foto("e_mirante4")
	await _leva(g.o() + Vector2(g.d.desce[0], g.d.desce[1]) + Vector2(0, -150))
	await _foto("f_escada")
	# seguro: um monstro na beira não entra nem ataca
	mo.list.clear()
	g._ninhos.clear()
	await _leva(a.C + Vector2(0, 560), 0.6)
	var b: Dictionary = mo.gelo._poe("cg_bruto", a.C + Vector2(0, 760), "t")
	var hp: float = hud.vitals.v.hp
	var pior := 99.0
	for k in 25:
		await _dorme(0.2)
		pior = minf(pior, ((Vector2(b.x, b.y) - a.C) / Vector2(a.RX, a.RY)).length())
	_ok(pior >= 0.99, "o monstro não entra (%.2f)" % pior)
	_ok(hud.vitals.v.hp >= hp, "ninguém machuca o Jin no acampamento")
	# luta dos guardas
	for r in a._gente + [a._lince]:
		if not (r.n in ["guerreiro", "guerreira", "lince"]) or r.nome in ["g2", "w2"]:
			continue
		for x in mo.list.duplicate():
			mo._free_node(x)
			x.gone = true
		mo.list.clear()
		var u: Vector2 = (r.p - a.C).normalized()
		var z: Vector2 = r.p + u * 190.0
		for k in 20:
			if not g.barra(z.x, z.y):
				break
			z += Vector2(24, 12)
		var x: Dictionary = mo.gelo._poe("cg_bruto", z, "l")
		x.hp *= 4.0
		x.hpMax *= 4.0
		var h0: float = x.hp
		jin.global_position = (r.p + z) * 0.5 + Vector2(0, 118)
		if g.barra(jin.global_position.x, jin.global_position.y):
			jin.global_position = r.p + Vector2(0, -150)
		mo.inv = 1e9
		jin._cam.reset_smoothing()
		var est := {}
		for k in 46:
			await _dorme(0.12)
			est[r.st] = true
			mo.inv = 1e9
			if k % 4 == 1:
				await _foto("g_%s_%02d" % [r.nome, k])
		_ok(x.hp < h0, "%s acertou (%s)" % [r.nome, est.keys()])
	# conversa e cura da Anciã
	for x in mo.list.duplicate():
		mo._free_node(x)
		x.gone = true
	mo.list.clear()
	var an: Dictionary = a._gente[6]
	hud.vitals.v.hp = hud.vitals.mx.hp * 0.4
	await _leva(an.p + Vector2(-20, 56), 0.8)
	_ok(it.alguem_perto() != null and hud.com_quem() == "gente", "dá para falar com a Anciã")
	hud.toca_balao()
	await _dorme(0.4)
	_ok(hud.vitals.v.hp > hud.vitals.mx.hp * 0.95, "ela cura")
	await _foto("h_ancia")
	# cabana por dentro
	jin.global_position = a.C + a.CABANA + Vector2(0, 18)
	hud.stick_vector = Vector2(0, -1)
	await _dorme(0.3)
	hud.stick_vector = Vector2.ZERO
	_ok(await _espera_sala("cabana"), "entra na cabana")
	await _dorme(1.6)
	await _foto("i_cabana")
	await _leva(it.SALAS["cabana"][0] + a.SALA + Vector2(40, 480), 1.0)
	await _foto("i_cabana2")
	var oc: Vector2 = it.SALAS["cabana"][0] + a.SALA
	for w in [[0, 0, -1], [-200, 0, -1], [170, 0, -1], [40, -1, -1], [0, 1, -1], [0, -1, 0]]:      # anda contra as paredes e a lareira: os pés param no risco
		await _leva(oc + Vector2(w[0], 500), 0.3)
		for k in 60:
			hud.stick_vector = Vector2(w[1], w[2]).normalized()
			await _dorme(0.05)
		hud.stick_vector = Vector2.ZERO
		await _dorme(1.2)
		var pq: Vector2 = jin.global_position - oc
		_ok(pq.y >= a._pe_parede(pq.x), "na cabana os pés param no chão %s (parede em %.0f)" % [str(pq.round()), a._pe_parede(pq.x)])
		await _foto("i_pe%d_%d%d" % [w[0], w[1], w[2]])
	# a Albi em volta dele, perto da lareira
	var al = m.albi if "albi" in m else null
	if al != null:
		al.tem = true
		al.nivel = maxi(al.nivel, 1)
		al.visible = true
		await _leva(oc + Vector2(0, 392), 0.2)
		al.p = oc + Vector2(40, 440)
		al._troca("segue")
		var ruim := 0
		for k in 260:
			await _dorme(0.05)
			if k % 60 == 0:
				al._roda = 7
				al._ang = 0.3
			if al.estado == "segue" and jin._blocked(al.p.x, al.p.y):
				ruim += 1
			if k in [30, 100, 170]:
				await _foto("i_zalbi%d" % k)
		_ok(ruim == 0, "a Albi não para em cima da parede nem da lareira (%d)" % ruim)
	for z in [["sudoeste", Vector2(-1, 1)], ["oeste", Vector2(-1, 0)], ["sul", Vector2(0.62, 1)], ["sudeste", Vector2(1, 1)], ["leste", Vector2(1, 0.25)]]:
		jin.global_position = it.SALAS["cabana"][0] + a.SALA + Vector2(20, 560)
		hud.stick_vector = (z[1] as Vector2).normalized()
		await _dorme(2.6)
		hud.stick_vector = Vector2.ZERO
		await _dorme(0.5)
		await _foto("i_" + z[0])
	jin.global_position = it.SALAS["cabana"][0] + a.SALA + Vector2(0, 830)
	_ok(await _espera_sala("gruta4"), "sai da cabana")
	await _dorme(1.0)
	await _foto("j_volta")
	jin.global_position = g.o() + Vector2(g.d.porta[0], g.d.porta[1] + 10)
	hud.stick_vector = Vector2(0, -1)
	await _dorme(0.3)
	hud.stick_vector = Vector2.ZERO
	_ok(await _espera_sala("gruta3"), "volta ao 3º andar")
	print("FIM erros=", erros)
	get_tree().quit()
