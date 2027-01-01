extends "res://scripts/camptest.gd"
# JOGO=salaotest: o 5º andar (Salões de Cristal). SO=andar (descida, alcance, fotos das salas) | luta (os cinco monstros) | TIPO (um só)


func _bicho(t: String, d: Vector2) -> Dictionary:
	var x: Dictionary = mo.gelo._poe(t, jin.global_position + d)
	x.born = 1.0
	x.prov = 9.0
	return x


func _vazio() -> void:
	for y in mo.list.duplicate():
		mo._free_node(y)
		y.gone = true
	mo.list.clear()
	for n in g._ninhos:
		n.m = null
		n.caiu = 1e9


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	mo = m.monsters
	g = it.gruta
	m.solar.set_mode("day")
	for c in [mo.gelo.tatu, mo.gelo.salamandra, mo.gelo.rei]:
		c._venceu = Time.get_unix_time_from_system()
	for v in ["acampamento", "mirante", "cabana", "gruta1", "gruta2", "gruta3", "gruta4", "gruta1_chefe", "gruta2_chefe", "gruta3_chefe"]:
		m.torre._vista[v] = true
	var so := OS.get_environment("SO")
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.5)
	if so == "andar":
		g.entra("gruta4")
		_ok(await _espera_sala("gruta4"), "4º andar")
		await _leva(g.o() + g.DESCIDA["gruta4"] + Vector2(0, -130))
		await _foto("a_escada_do_4")
		jin.global_position = g.o() + g.DESCIDA["gruta4"] + Vector2(0, -20)
	else:
		g.entra("gruta5")
	_ok(await _espera_sala("gruta5"), "5º andar")
	await _dorme(1.2)
	await _foto("b_chegada")
	var salas: Array = g.d.salas
	if so == "andar":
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
		var ruins := 0
		for q in salas:
			var c := Vector2i((Vector2(q[1], q[2]) / 32.0).floor())
			var ok := false
			for x in range(-10, 11):
				for y in range(-10, 11):
					ok = ok or visto.has(c + Vector2i(x, y))
			ruins += 0 if ok else 1
		_ok(ruins == 0, "se chega a todas as %d salas (%d fora)" % [salas.size(), ruins])
		var presos := 0
		for n in g._ninhos:
			presos += 1 if g.barra(n.p.x, n.p.y) or not visto.has(Vector2i(((n.p - g.o()) / 32.0).floor())) else 0
		_ok(presos <= 2, "%d ninhos, %d em lugar ruim" % [g._ninhos.size(), presos])
		_ok(g.minerios.L.any(func(x): return x.k == "gelo"), "tem Cristal de Gelo")
		var vi := {}
		for i in salas.size():
			var q: Array = salas[i]
			vi[q[0]] = int(vi.get(q[0], 0)) + 1
			if int(vi[q[0]]) > (3 if q[0] in ["cristais", "teia"] else 1):
				continue
			await _leva(g.o() + Vector2(q[1], float(q[2]) + (10.0 if q[0] != "lagoa" else float(q[4]) * 0.72)), 1.6)
			_vazio() if i % 2 == 0 else null
			await _foto("s%02d_%s" % [i, q[0]])
		var c2 := Vector2(g.d.chefe[0], g.d.chefe[1])
		await _leva(g.o() + c2 + Vector2(-500, -300), 1.4)
		await _foto("t_rainha")
		jin.global_position = g.o() + Vector2(g.d.porta[0], float(g.d.porta[1]) + 20.0)
		hud.stick_vector = Vector2(0, -1)
		for k in 20:
			hud.stick_vector = Vector2(0, -1)
			await _dorme(0.1)
		hud.stick_vector = Vector2.ZERO
		_ok(await _espera_sala("gruta4"), "volta ao 4º andar")
		_ok(jin.global_position.distance_to(g.o() + g.DESCIDA["gruta4"]) < 320.0, "sai ao lado dos degraus (%s)" % (jin.global_position - g.o() - g.DESCIDA["gruta4"]))
	else:
		if so.begins_with("rainha"):
			mo.gelo.rainha._venceu = 0.0
		var q0 = null
		for q in salas:
			if q[0] == "teia" and q0 == null:
				q0 = q
		await _leva(g.o() + Vector2(q0[1], q0[2]), 1.4)
		_vazio()
		if so.begins_with("rainha"):
			await _rainha()
			_fim()
			return
		for t in ["cr_saltadora", "cr_tecela", "cr_couracada", "cr_golem", "cr_slime"]:
			if so != "luta" and so != t:
				continue
			_vazio()
			jin.global_position = g.o() + Vector2(q0[1], q0[2])
			var b := _bicho(t, Vector2(230, 40))
			var vi := {}
			var ant := ""
			var levou := 0
			var preso := false
			var nq := 0
			for f in 260:
				mo.vitals.v.hp = mo.vitals.mx.hp
				var i0: float = mo.inv
				await get_tree().process_frame
				if mo.inv > i0 + 0.5:
					levou += 1
				preso = preso or mo.salao._preso > 0.0
				if b.st != ant or (b.st in mo.salao.NOSSOS and f % 2 == 0) or (not mo.salao._voa.is_empty() and f % 3 == 0) or (mo.salao._preso > 0.0 and f % 5 == 0):
					ant = b.st
					vi[ant] = int(vi.get(ant, 0)) + 1
					if nq < 46:
						nq += 1
						await _foto("%s_%03d_%s" % [t.substr(3, 5), f, ant])
			print("   ", t, " ", vi, " acertos ", levou, " preso ", preso)
			_ok(levou > 0 or preso, t + " acerta o Jin")
			if t == "cr_tecela":
				_ok(preso, "a teia prendeu")
			if t == "cr_slime":
				mo.salao._vai(b, "dura")
				b.par = 0.5
				b.hit = true
				var v0: float = b.hp
				mo.damage(b, 5.0, 1.0, 0.0, 0.0, "el_fogo")
				_ok(b.hp == v0 and mo.gelo._tiros.size() == 2, "endurecida devolve a magia")
				await _foto("slime_dura")
				mo.damage(b, 1.0, 1.0, 0.0, 30.0, "garras")
				_ok(b.hp < v0, "a garra passa")
				await _foto("slime_dor")
			mo.damage(b, 99999.0, 1.0, 0.0, 60.0, "garras")
			for f in 8:
				await get_tree().process_frame
				await _foto("%s_z%02d_morte" % [t.substr(3, 5), f])
			if t == "cr_slime":
				await _dorme(1.2)
				_ok(mo.list.filter(func(y): return y.t == "cr_slime" and not y.dead and y.get("filha", false)).size() == 2, "partiu em duas")
				await _foto("slime_zz_duas")
				for y in mo.list.duplicate():
					if y.get("filha", false):
						mo.damage(y, 99999.0, 1.0, 0.0, 60.0, "garras")
				await _dorme(1.6)
				_ok(mo.list.filter(func(y): return y.t == "cr_slime" and not y.dead).is_empty(), "as filhas não se partem de novo")
	_fim()


func _rainha() -> void:
	var r = mo.gelo.rainha
	var c: Vector2 = r.centro()
	await _leva(c + Vector2(-60, 330), 0.2)
	var nq := 0
	var vi := {}
	var levou := 0
	var ant := ""
	var ini := Time.get_ticks_msec()
	var usa := ["lancas", "teia", "crias", "garra", "", "", "batida", "raio", "lancas", "", "", ""]
	var k := 0
	var f := 0
	if OS.get_environment("SO") == "rainha2":
		usa = ["lancas", "", "", "batida", "raio", "", "", "", ""]
	while Time.get_ticks_msec() - ini < 900000:
		f += 1
		mo.vitals.v.hp = mo.vitals.mx.hp
		var i0: float = mo.inv
		await get_tree().process_frame
		if mo.inv > i0 + 0.5:
			levou += 1
		if r.m == null:
			if vi.size() > 2:
				break
			continue
		var st: String = r.m.st
		if st == "anda" and r.m.at > 0.1 and k < usa.size():
			if usa[k] == "" :
				if usa.size() == 9:
					if k == 1:
						r.m.hp = r.m.hpMax * 0.49
					elif k == 5:
						r.m.hp = r.m.hpMax * 0.27
					elif k == 6 and r._copias.size() > 0:
						await _foto("r%04d_reflexos" % f)
						mo.damage(r.m, 1.0, 1.0, 0.0, 0.0, "garras")
						_ok(r._copias.is_empty(), "acertar a verdadeira quebra os reflexos")
					elif k == 8:
						mo.damage(r.m, 999999.0, 1.0, 0.0, 0.0, "garras")
				elif k == 4:
					r.m.hp = r.m.hpMax * 0.49
				elif k == 9:
					r.m.hp = r.m.hpMax * 0.27
				elif k == 10 and r._copias.size() > 0:
					_ok(r._copias.size() == 2, "dois reflexos")
					await _foto("r%04d_reflexos" % f)
					mo.damage(r.m, 1.0, 1.0, 0.0, 0.0, "garras")
					_ok(r._copias.is_empty(), "acertar a verdadeira quebra os reflexos")
				elif k == 11:
					mo.damage(r.m, 999999.0, 1.0, 0.0, 0.0, "garras")
			else:
				r._faz(usa[k])
			k += 1
			st = r.m.st
		vi[st] = int(vi.get(st, 0)) + 1
		if st != ant or (st != "anda" and f % (7 if OS.get_environment("SO") == "rainha2" else 3) == 0) or (st == "anda" and f % 9 == 0):
			ant = st
			nq += 1
			if nq < 330:
				await _foto("r%04d_%s" % [f, st])
	print("   rainha ", vi, " acertos ", levou)
	_ok(vi.has("desce") and vi.has("chama") and vi.has("batida") and vi.has("raio") and vi.has("some") and vi.has("dead"), "a luta inteira")
	_ok(levou > 0, "acerta o Jin")
	_ok(r.m == null and r._corpo == null and load("res://scripts/nucleos.gd").g.has("aranha"), "caiu e deixou o Núcleo da Aranha")
	await _dorme(1.0)
	await _foto("z_fim")
