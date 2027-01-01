extends "res://scripts/salamandratest.gd"
# JOGO=reitest: o Rei Cogumelo e os cogumelos. ANDAR=gruta2 usa a sala da Salamandra (para testar sem o 3o andar pronto). SO=mobs | luta | morre
var r


func _acerta(n: String, u := 8.0) -> void:
	r._faz(n)
	var l := 0.0
	while l < u and r.m != null and r.m.st == n:
		await _dorme(0.1)
		l += 0.1


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	mo = m.monsters
	g = it.gruta
	r = mo.gelo.rei
	var so := OS.get_environment("SO")
	var andar := OS.get_environment("ANDAR") if OS.get_environment("ANDAR") != "" else "gruta3"
	r.andar = andar
	r._venceu = 0.0
	mo.gelo.salamandra._venceu = Time.get_unix_time_from_system()
	m.solar.set_mode("day")
	mo.inv = 1e9
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.5)
	g.entra(andar)
	_ok(await _espera_sala(andar), "chega ao andar")
	g._ninhos.clear()
	await _dorme(0.8)
	if so == "mobs":
		var l: Array = ["cg_geleia", "cg_esqueleto", "cg_bruto", "cg_lanterna", "cg_espinhento"]
		jin.global_position = r.centro() + Vector2(0, 300)
		r._venceu = Time.get_unix_time_from_system()
		r.some()
		mo.list.clear()
		await _dorme(1.0)
		for w in l:
			for k in 2:
				var b: Dictionary = mo.gelo._poe(w, jin.global_position + Vector2(-230 + 460 * k, -60 + 40 * k), "t%d" % k)
				_ok(not b.is_empty(), "nasce " + w)
			var viu := {}
			for i in 26:
				await _dorme(0.2)
				for b in mo.list:
					viu[b.st] = true
				if i in [1, 4, 9, 14, 20]:
					await _foto("%s_%02d" % [w, i])
			print(w, " estados ", viu.keys(), " hp ", mo.list.map(func(b): return int(b.hp)))
			for b in mo.list.duplicate():
				mo.damage(b, 1e9, 0, 1, 0, "bastao")
			await _dorme(0.35)
			await _foto("%s_morre" % w)
			await _dorme(1.6)
			_ok(mo.list.is_empty(), "somem depois de cair: " + w)
		print("FIM erros=", erros)
		get_tree().quit()
		return
	jin.global_position = r.centro() + Vector2(330, 420)
	jin._cam.reset_smoothing()
	await _dorme(1.2)
	await _foto("a_dorme")
	jin.global_position = r.lugar() + Vector2(40, 215)
	await _dorme(1.6)
	await _foto("b_acorda")
	_ok(r.m != null, "acorda com o Jin perto")
	for k in 4:
		await _dorme(0.35)
		await _foto("b_acorda%d" % k)
	await _dorme(2.0)
	_ok(r.m != null and r.m.st != "acorda", "começa a lutar")
	if so != "morre":
		jin.global_position = r.lugar() + Vector2(-60, 210)
		for f in 2:
			for n in ["chuva", "raizes", "invoca", "cerca", "onda"]:
				if n == "cerca":
					jin.global_position = r.lugar() + Vector2(150, 90)
				elif n == "onda":
					jin.global_position = r.lugar() + Vector2(-60, 210)
				r._faz(n)
				for k in 6:
					await _dorme(0.42)
					await _foto("f%d_%s_%d" % [f, n, k])
				if n == "invoca":
					_ok(r._crias().size() >= 2, "invocou %d" % r._crias().size())
			for b in r._crias():
				mo.damage(b, 1e9, 0, 1, 0, "bastao")
			if f == 0:
				r.m.hp = r.m.hpMax * 0.45
				r._volta(0.0)
				await _dorme(0.6)
				_ok(int(r.m.fase) == 1, "segunda fase com metade da vida")
				await _dorme(2.5)
		mo.inv = 0.0                            # solto, sem ajuda: escolhe sozinho e machuca
		var u := {}
		for i in 150:
			await _dorme(0.1)
			mo.vitals.v.hp = mo.vitals.mx.hp
			if r.m != null:
				u[r.m.st] = true
		print("sozinho usou ", u.keys())
		_ok(u.size() >= 4, "escolhe golpes sozinho")
	mo.inv = 1e9
	jin.global_position = r.lugar() + Vector2(-60, 230)
	r.m.st = "espera"
	mo.damage(r.m, 1e9, 0, 1, 0, "bastao")
	for k in 7:
		await _dorme(0.65)
		await _foto("z_morre%d" % k)
	await _dorme(1.5)
	_ok(r.m == null and r._corpo == null, "some depois de vencido")
	_ok(not r._pronto(), "só volta depois do descanso")
	print("FIM erros=", erros)
	get_tree().quit()
