extends "res://scripts/salamandratest.gd"
# JOGO=bambartest: o Besouro de Âmbar das cavernas: as 8 vistas, chifrada, voo com queda, virado, couraça, morte e um minuto de luta solta (SALA=gruta1)


func _novo(p: Vector2) -> Dictionary:
	for x in mo.list.duplicate():
		mo._free_node(x)
		x.gone = true
	mo.list.clear()
	return mo.gelo._poe("bambar", mo.bambar._chao(p), "t")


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
	var sala := OS.get_environment("SALA") if OS.get_environment("SALA") != "" else "gruta1"
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.5)
	g.entra(sala)
	_ok(await _espera_sala(sala), "entra na caverna")
	mo.inv = 1e9
	var maior: Array = []
	for q in g.d.salas:
		if q[0] in ["cristais", "mina", "vazia"] and (maior.is_empty() or float(q[3]) * float(q[4]) > float(maior[3]) * float(maior[4])):
			maior = q
	var c: Vector2 = g.o() + Vector2(maior[1], maior[2]) + Vector2(0, 40)
	jin.global_position = c
	jin._cam.reset_smoothing()
	await _dorme(1.5)
	_ok(g._ninhos.any(func(n): return n.t == "bambar"), "tem ninho de besouro neste andar")
	g._ninhos.clear()
	_novo(c + Vector2(0, -900))
	# as 8 vistas paradas em volta do Jin
	for k in 8:
		var u := Vector2.from_angle(k * PI / 4.0)
		var b: Dictionary = mo.gelo._poe("bambar", mo.bambar._chao(c + u * Vector2(120, 84)), "v%d" % k)
		b.fx = u.x
		b.fy = u.y
		b.born = 1.0
		b.tonto = 30.0
	await _dorme(4.5)
	await _foto("a_vistas")
	# de longe: avisa, sobe, mira e cai no Jin parado
	var b := _novo(c + Vector2(210, -60))
	b.cvoo = 1.1
	var est := {}
	var n := 0
	for k in 90:
		await _dorme(0.066)
		mo.inv = 1e9
		if b.st != est.get("ult", ""):
			print("PASSO ", k, " ", b.st, " par ", b.get("par", 0), " tonto ", b.get("tonto", 0), " hurt ", b.hurtT, " vida ", b.hp)
			est["ult"] = b.st
		est[b.st] = int(est.get(b.st, 0)) + 1
		if b.st in ["avisa", "abre", "mira", "queda", "pousa", "tomba", "virado"] and k % 2 == 0:
			await _foto("b_%02d_%s" % [n, b.st])
			n += 1
	_ok(est.has("avisa") and est.has("abre") and est.has("queda"), "avisa, sobe e cai: %s" % str(est.keys()))
	# erra: o Jin sai da frente
	b = _novo(c + Vector2(-190, 20))
	b.avisou = true
	b.cvoo = 0.0
	var virou := false
	n = 0
	for k in 110:
		await _dorme(0.066)
		mo.inv = 1e9
		if b.st == "queda" and jin.global_position.distance_to(c) < 40.0:
			jin.global_position = c + Vector2(0, 190)
		if b.st in ["tomba", "virado", "desvira"]:
			virou = true
			if n < 8:
				await _foto("c_%02d_%s" % [n, b.st])
				n += 1
		elif b.st == "chase" and not virou and k > 20 and b.cvoo > 1.0:
			b.cvoo = 0.0
			jin.global_position = c
	print("virou nesta queda: ", virou)          # 3 em cada 4
	# atordoado no ar em cima de cada cristal: desce em chão livre
	var presos := 0
	var vezes := 0
	for x in g._obj:
		if x.p.distance_to(c) < 500.0 and g.barra(x.p.x, x.p.y) and not g.parede(x.p.x, x.p.y) and vezes < 8:
			for s_ in [0.05, 1.0]:
				b = _novo(c)
				b.x = x.p.x
				b.y = x.p.y
				b.z = 50.0
				b.st = "mira"
				b.avisou = true
				b.tonto = s_
				vezes += 1
				await _dorme(1.3)
				if g.barra(b.x, b.y) and b.z <= 0.0:
					presos += 1
	_ok(vezes > 0 and presos == 0, "derrubado do ar, nunca fica dentro do cristal (%d de %d)" % [presos, vezes])
	# couraça
	jin.global_position = c
	b = _novo(c + Vector2(0, -500))
	var d := func(st: String) -> float:
		b.hp = 1e6
		b.hpMax = 1e6
		b.st = st
		mo.damage(b, 100.0, 1, 0, 0, "luta")
		return 1e6 - float(b.hp)
	var fe: float = d.call("chase")
	var ab: float = d.call("mira")
	var vi: float = d.call("virado")
	_ok(fe < ab and ab < vi, "couraça fechada %.0f, asas abertas %.0f, virado %.0f" % [fe, ab, vi])
	# chifrada
	for dd in [Vector2(50, 0), Vector2(0, 42), Vector2(-40, -30)]:
		b = _novo(c + dd)
		b.avisou = true
		b.cvoo = 9.0
		b.cd = 0.0
		b.born = 1.0
		n = 0
		for k in 26:
			await _dorme(0.05)
			mo.inv = 1e9
			if b.st == "chifra" and n < 7:
				await _foto("d_%d_%02d" % [int(dd.x), n])
				n += 1
		_ok(n > 3, "chifrada %s" % str(dd))
	# dano: leva golpes sem morrer
	b = _novo(c + Vector2(80, 10))
	b.avisou = true
	b.cvoo = 9.0
	b.cd = 9.0
	b.hp = 1e6
	b.hpMax = 1e6
	await _dorme(0.6)
	for k in 2:
		mo.damage(b, 60.0, 1, 0, 120.0, "luta")
		for w in 4:
			await _foto("dz_%d%d" % [k, w])
			await _dorme(0.066)
	# morte
	b = _novo(c + Vector2(90, 10))
	b.avisou = true
	await _dorme(0.5)
	mo.damage(b, 1e7, 1, 0, 0, "luta")
	for k in 14:
		await _foto("e_%02d" % k)
		await _dorme(0.066)
	# luta solta: o Jin anda em volta, ninguém atravessa parede
	b = _novo(c + Vector2(260, 60))
	b.hp = 1e7
	b.hpMax = 1e7
	var fora := 0
	var soma := {}
	for k in 420:
		var a := k * 0.05
		var p := c + Vector2(cos(a), sin(a)) * Vector2(230, 150)
		if not g.barra(p.x, p.y):
			jin.global_position = p
		await _dorme(0.066)
		mo.inv = 1e9
		soma[b.st] = int(soma.get(b.st, 0)) + 1
		if g.parede(b.x, b.y) if b.z > 0.0 else g.barra(b.x, b.y):      # no ar ele passa por cima dos cristais
			fora += 1
			print("FORA ", b.st, " z ", b.z, " ", Vector2(b.x, b.y) - c, " tonto ", b.get("tonto", 0))
	_ok(fora == 0, "nunca entra na parede (%d)" % fora)
	_ok(soma.has("virado") and soma.has("abre"), "a luta varia: %s" % str(soma))
	_fim()
