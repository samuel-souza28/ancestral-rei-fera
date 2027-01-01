extends "res://scripts/grutatest.gd"
# --menutest=pasta com JOGO=salamandratest: 2o andar das cavernas. SO=anda (salas, riachos, quedas, descida e volta), SO=luta (a chefona inteira), SO=desce (Tatu cai e o chão abre)

var g
var mo


func _espera_sala(n: String, teto := 14.0) -> bool:
	var l := 0.0
	while (it.sala != n or not it._passa.is_empty()) and l < teto:
		await _dorme(0.1)
		l += 0.1
	return it.sala == n


func _vai_para(p: Vector2, v: Dictionary) -> bool:
	var c := _caminho(v, p)
	if c.is_empty():
		return false
	jin.global_position = c[-1]
	jin._cam.reset_smoothing()
	await _dorme(1.2)
	return true


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	mo = m.monsters
	g = it.gruta
	var so := OS.get_environment("SO")
	m.solar.set_mode("day")
	mo.inv = 1e9
	if so == "desce":
		await _desce()
		return
	m.torre._vista["gruta2_aberta"] = true
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.5)
	g.entra("gruta2")
	_ok(await _espera_sala("gruta2"), "chega ao 2o andar")
	await _dorme(1.5)
	await _foto("a_entrada")
	var o2: Vector2 = g.o()
	_ok(not g.barra(jin.global_position.x, jin.global_position.y), "aparece em chão livre")
	var v := _varre(jin.global_position)
	var falta: Array = g.d.salas.filter(func(q): return q[0] != "entrada" and _caminho(v, o2 + Vector2(q[1], q[2])).is_empty())
	_ok(falta.is_empty(), "todas as %d salas são alcançáveis %s" % [g.d.salas.size(), str(falta)])
	print("riachos ", g._rios.size(), " quedas ", g._quedas.size(), " lagoas ", g._lag.size(), " ninhos ", g._ninhos.size())
	if so == "linha":
		await _linha(v, o2)
		return
	if so == "agua":
		await _agua(v, o2)
		return
	if so == "luta":
		await _luta(v, o2)
		return
	var k := 0
	for q in g._quedas:
		if k % 3 == 0:
			await _vai_para(o2 + q.p + Vector2(60, 190), v)
			await _foto("b_queda%02d" % k)
		k += 1
	k = 0
	for r in g._rios:
		if r.r.size.length() > 700.0:
			var me: Vector2 = o2 + (r.p[r.p.size() / 4] + r.p[r.p.size() - r.p.size() / 4]) / 2.0
			await _vai_para(me, v)
			await _foto("c_rio%02d" % k)
			if k == 0 or not g.raso(jin.global_position):
				jin.global_position = me
				await _dorme(0.2)
			k += 1
	var r0: Dictionary = g._rios.filter(func(r): return r.r.size.length() > 700.0)[0]
	jin.global_position = o2 + (r0.p[r0.p.size() / 4] + r0.p[r0.p.size() - r0.p.size() / 4]) / 2.0
	jin._cam.reset_smoothing()
	await _dorme(0.4)
	_ok(g.raso(jin.global_position) and GameAudio.current.piso() == "agua", "o Jin pisa na água rasa")
	hud.stick_vector = Vector2(0.7, 0.3)
	await _dorme(0.8)
	await _foto("d_pisa")
	hud.stick_vector = Vector2.ZERO
	var qt := {}
	for n in g._ninhos:
		qt[n.t] = int(qt.get(n.t, 0)) + 1
	print("monstros ", qt)
	_ok(qt.keys().all(func(x): return x in ["ambarraiva", "morcego", "tatu", "bambar"]), "os mesmos monstros do 1o andar")
	await _vai_para(o2 + Vector2(g.d.porta[0], float(g.d.porta[1]) + 120.0), v)
	hud.stick_vector = Vector2(0, -1)
	_ok(await _espera_sala("gruta1"), "a escada sobe para o 1o andar")
	hud.stick_vector = Vector2.ZERO
	await _dorme(1.5)
	await _foto("e_volta")
	_ok(not g.barra(jin.global_position.x, jin.global_position.y), "volta em chão livre")
	_ok(g._pocos.size() == 2, "descida e atalho abertos")
	hud.stick_vector = Vector2(0, 1)
	_ok(await _espera_sala("gruta2", 8.0), "andando para os degraus, desce")
	hud.stick_vector = Vector2.ZERO
	jin.global_position = Interior.SALAS.gruta1[0] + g.ATALHO + Vector2(0, -150)
	it.poe("gruta1")
	jin._cam.reset_smoothing()
	await _dorme(2.0)
	await _foto("f_atalho")
	_ok(not g.barra(jin.global_position.x, jin.global_position.y), "atalho em chão livre")
	_fim()


func _desce() -> void:
	m.torre._vista["gruta1_chefe"] = true
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.5)
	g.entra("gruta1")
	await _espera_sala("gruta1")
	var c = mo.gelo.tatu
	c._venceu = 0.0
	_ok(g._pocos.is_empty(), "sem descida antes do Tatu cair")
	jin.global_position = c._perto(c.centro() + Vector2(0, 150))
	jin._cam.reset_smoothing()
	var l := 0.0
	while (c.m == null or c.m.st in ["nasce"]) and l < 16.0:
		await _dorme(0.05)
		l += 0.05
	while not c.m.st in ["anda", "patada", "esmaga"]:
		await _dorme(0.05)
	mo.damage(c.m, 999999.0, 1, 0, 0, "espada")
	while c.m != null:
		await _dorme(0.05)
	await _dorme(0.8)
	jin.global_position = g.o() + g.DESCE + Vector2(20, -150)
	await _foto("a_abre")
	await _dorme(1.6)
	await _foto("b_aberta")
	_ok(g._pocos.size() == 1, "o chão abriu")
	jin.global_position = g.o() + g.DESCE + Vector2(0, -150)
	hud.stick_vector = Vector2(0, 1)
	_ok(await _espera_sala("gruta2", 10.0), "desce pelos degraus")
	hud.stick_vector = Vector2.ZERO
	_fim()


func _ate(st, teto := 12.0) -> bool:
	var c = mo.gelo.salamandra
	var l := 0.0
	var q: Array = st if st is Array else [st]
	while c.m != null and not c.m.st in q and l < teto:
		await _dorme(0.03)
		l += 0.03
	return c.m != null and c.m.st in q


func _luta(v: Dictionary, o2: Vector2) -> void:
	var c = mo.gelo.salamandra
	c._venceu = 0.0
	var ce: Vector2 = c.centro()
	_ok(not g.barra(ce.x, ce.y), "o centro da arena é chão livre")
	jin.global_position = c._perto(ce + Vector2(-60, 200))
	jin._cam.reset_smoothing()
	await _dorme(0.5)
	await _foto("a_lago")
	var l := 0.0
	while c.m == null and l < 14.0:
		await _dorme(0.03)
		l += 0.03
	_ok(c.m != null, "ela acorda (%.1f s)" % l)
	if c.m == null:
		_fim()
		return
	var s: Dictionary = c.m
	print("vida ", s.hpMax, " no nível ", mo.levels.lv)
	for x in [[0.7, "b_nada1"], [1.6, "b_nada2"], [2.5, "b_nada3"], [2.95, "b_salta1"], [3.25, "b_salta2"], [3.6, "b_cai"], [4.3, "b_margem"]]:
		while s.st == "nasce" and s.at < x[0]:
			await _dorme(0.03)
		await _foto(x[1])
	await _ate("ruge")
	while s.at < 0.8:
		await _dorme(0.03)
	await _foto("b_ruge")
	_ok(not g.barra(s.x, s.y), "cai em chão livre")
	# caminhada nas oito direções
	await _ate("anda")
	for k in 8:
		var u := Vector2.from_angle(k * TAU / 8.0)
		c._rec = {"saliva": 99.0, "bafo": 99.0, "cauda": 99.0}
		s.x = ce.x
		s.y = ce.y + 60.0
		s.st = "anda"
		s.cd = 99.0
		jin.global_position = ce + Vector2(0, 60) + u * Vector2(260, 200)
		for i in 14:
			c.som = jin.global_position
			c.som_t = 0.0
			s.cd = 99.0
			await _dorme(0.066)
		_ok(s.passo > 0.0, "anda para %d (vista %d%s)" % [k, s.vista, " espelhada" if s.esp else ""])
		if k < 5:
			await _foto("c_anda%d" % k)
	# ela é cega: o Jin parado some; andando, ela acha
	c.som = ce
	c.som_t = 0.0
	s.x = ce.x + 330.0
	s.y = ce.y + 100.0
	jin.global_position = c._perto(ce + Vector2(-420, 240))
	s.st = "anda"
	s.cd = 99.0
	for i in 40:
		s.cd = 99.0
		await _dorme(0.066)
	_ok(c.som_t > 2.0, "o Jin parado não faz barulho (%.1f s sem ouvir)" % c.som_t)
	_ok(await _ate("parada", 9.0), "ela perde o Jin e para para escutar")
	await _foto("d_escuta")
	hud.stick_vector = Vector2(1, 0)
	await _dorme(0.8)
	hud.stick_vector = Vector2.ZERO
	_ok(c.som_t < 0.6, "correndo, ela ouve na hora")
	# cada golpe, na 1a fase
	for gp in ["saliva", "bafo", "vai"]:
		await _golpe(c, s, ce, gp, "1")
	# engasga
	s.x = ce.x
	s.y = ce.y + 40.0
	jin.global_position = ce + Vector2(-240, 160)
	c.som = jin.global_position
	c.som_t = 0.0
	c._faz("bafo")
	await _dorme(0.2)
	for i in 3:
		mo.damage(s, 1.0, 1, 0, 0, "luta")
	_ok(s.st == "engasga", "três golpes no aviso: engasga")
	await _dorme(0.4)
	await _foto("h_engasga")
	# segunda fase
	s.hp = s.hpMax * 0.49
	_ok(await _ate("ruge", 6.0), "na metade da vida fica furiosa")
	await _dorme(0.8)
	await _foto("i_furia")
	for gp in ["saliva", "bafo", "vai"]:
		await _golpe(c, s, ce, gp, "2")
	# bate mesmo no Jin
	for gp in [["saliva", 260.0], ["bafo", 220.0], ["morde", 80.0]]:
		mo.inv = 1e9
		while not s.st in ["anda", "parada"]:
			await _dorme(0.05)
		await _dorme(0.3)
		s.x = ce.x
		s.y = ce.y + 40.0
		jin.global_position = ce + Vector2(gp[1], 60.0)
		c.som = jin.global_position
		c.som_t = 0.0
		mo.inv = 0.0
		mo.vitals.v.hp = 100.0
		s.botes = 0
		c._vira(jin.global_position - Vector2(s.x, s.y))
		c._faz(gp[0])
		var hp0 := 100.0
		for i in 60:
			await _dorme(0.05)
			hp0 = minf(hp0, mo.vitals.v.hp)
			if hp0 < 99.0:
				break
		_ok(hp0 < 99.0, "%s bate no Jin (tirou %.0f de 100)" % [gp[0], 100.0 - hp0])
		mo.vitals.v.hp = 100.0
	mo.inv = 1e9
	mo.vitals.v.hp = 100.0
	c._rec = {"saliva": 0.0, "bafo": 0.0, "cauda": 2.0}
	# luta solta, com o Jin correndo em volta
	var par := 0
	var vi := {}
	for i in 900:
		await _dorme(0.04)
		if c.m == null:
			break
		vi[s.st] = true
		if g.parede(s.x, s.y):
			par += 1
		if i % 30 == 0:
			jin.global_position = c._perto(ce + Vector2(randf_range(-520, 520), randf_range(-60, 330)))
			c.som = jin.global_position
			c.som_t = 0.0
		s.hp = maxf(s.hp, s.hpMax * 0.3)
	_ok(par == 0, "não entra na parede")
	_ok(vi.has("saliva") and vi.has("bafo") and vi.has("cauda") and vi.has("desliza") and vi.has("cansada"), "usa tudo sozinha %s" % str(vi.keys()))
	while not s.st in ["anda", "cansada", "parada"]:
		await _dorme(0.03)
	mo.damage(s, 999999.0, 1, 0, 0, "espada")
	await _dorme(0.7)
	await _foto("z_morre1")
	await _dorme(1.0)
	await _foto("z_morre2")
	await _dorme(0.9)
	await _foto("z_morre3")
	l = 0.0
	while c.m != null and l < 8.0:
		await _dorme(0.05)
		l += 0.05
	_ok(c.m == null and not c.luta and not c._barra.visible and c._nos.is_empty(), "foi vencida e limpou tudo")
	_fim()


func _golpe(c, s: Dictionary, ce: Vector2, gp: String, fa: String) -> void:
	mo.inv = 1e9
	while not s.st in ["anda", "parada", "cansada"]:
		await _dorme(0.05)
	s.x = ce.x + 40.0
	s.y = ce.y + 60.0
	jin.global_position = c._perto(ce + Vector2(-270, 190))
	c.som = jin.global_position
	c.som_t = 0.0
	c._vira(jin.global_position - Vector2(s.x, s.y))
	c._rec = {"saliva": 99.0, "bafo": 99.0, "cauda": 99.0}
	c._faz(gp)
	var fo := {"saliva": [["saliva", 0.42], ["saliva", 0.7], ["anda", 0.5]], "bafo": [["bafo", 0.72], ["bafo", 1.3], ["bafo", 2.0], ["bafo", 2.6]], "vai": [["cauda", 0.6], ["cauda", 1.0], ["cauda", 1.25], ["desliza", 0.2], ["desliza", 0.4], ["cansada", 0.8]]}
	var k := 0
	for f in fo[gp]:
		var l := 0.0
		while (s.st != f[0] or s.at < f[1]) and l < 9.0:
			await _dorme(0.03)
			l += 0.03
			if s.st == "morde" and s.at > 0.1:            # o Jin foge para o outro lado
				jin.global_position = c._perto(ce + Vector2(-300 if s.x > ce.x else 330, 170))
			if s.st in ["desliza", "morde"]:
				c.som = jin.global_position
				c.som_t = 0.0
		await _foto("g%s_%s%d" % [fa, gp, k])
		if l >= 9.0:
			_ok(false, "%s não chegou a %s" % [gp, str(f)])
		k += 1
	_ok(true, "golpe %s na fase %s: poças %d, nuvens %d" % [gp, fa, c._pocas.size(), c._nuvens.size()])


func _fim() -> void:
	print("FIM erros ", erros)
	get_tree().quit()


# a água depois de muito tempo de jogo: quedas, encontros com as lagoas, e a escada
func _agua(v: Dictionary, o2: Vector2) -> void:
	g.t = 560.0
	for k in [0, 2, 9]:
		await _vai_para(o2 + g._quedas[k].p + Vector2(130, 20), v)
		await _foto("a_queda%02d" % k)
	var rs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/gruta_rios_2.json"))
	for k in [0, 6, 20, 22, 25]:
		var r: Dictionary = rs[k]
		var e: float = float(r.b[1])
		var i: int = r.p.size() / 2 - 1 - int(e / 7.0)
		await _vai_para(o2 + Vector2(r.p[i * 2], r.p[i * 2 + 1]) + Vector2(70, 40), v)
		await _foto("b_encontro%02d" % k)
	for k in [1, 9, 12, 24, 26]:
		var r: Dictionary = rs[k]
		var i: int = r.p.size() / 2 - 8
		await _vai_para(o2 + Vector2(r.p[i * 2], r.p[i * 2 + 1]) + Vector2(150, 90), v)
		await _foto("c_curva%02d" % k)
	await _vai_para(o2 + g._lag[3].c + Vector2(0, 260), v)
	await _foto("c_lagoa")
	jin.global_position = Interior.SALAS.gruta1[0] + g.ATALHO + Vector2(-140, 20)
	it.poe("gruta1")
	jin._cam.reset_smoothing()
	await _dorme(2.0)
	g.t = 560.0
	await _foto("d_escada")
	jin.global_position = g.o() + g._lag[2].c + Vector2(0, 230)
	jin._cam.reset_smoothing()
	await _dorme(1.5)
	await _foto("e_lagoa1")
	_fim()


func _linha(v: Dictionary, o2: Vector2) -> void:
	var rs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/gruta_rios_2.json"))
	var r: Dictionary = rs[6]
	var i: int = r.p.size() / 2 - 8
	await _vai_para(o2 + Vector2(r.p[i * 2], r.p[i * 2 + 1]) + Vector2(110, 40), v)
	await _dorme(3.0)
	await _foto("a0")
	var zs := {}
	for c in g._raiz.get_children():
		if c is CanvasItem and c.visible:
			zs[c.z_index] = true
	for z in zs:
		var l: Array = g._raiz.get_children().filter(func(c): return c is CanvasItem and c.visible and c.z_index == z)
		for c in l:
			c.visible = false
		await _foto("z%d" % z)
		for c in l:
			c.visible = true
	_fim()
