extends "res://scripts/npctest.gd"
# --menutest=pasta com JOGO=papotest: conversas entre os moradores (SO=noite; SO=longo: 4 minutos de cidade sem ninguém arranjar encontro)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	var so := OS.get_environment("SO")
	m.solar.set_mode("night" if so == "noite" else "day")
	Rotina.teste = 20.0 if so == "noite" else 10.0
	var o := Interior.REINO
	jin.global_position = o + Vector2(7780, 8060)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(4.0)
	var c: Cidade = it.cidade
	_ok(c.papos != null, "a cidade tem conversas")
	if so == "longo":
		var tot := 0
		var antes := {}
		for k in 2400:
			await _dorme(0.1)
			for p in c.papos.ativos:
				if not antes.has(p.k + str(p.s)):
					antes[p.k + str(p.s)] = true
					tot += 1
					print("PAPO ", snappedf(k * 0.1, 0.1), " s ", p.a, " com ", p.b, ": ", p.s)
					await _dorme(1.6)
					await _foto("l_%02d" % tot)
		_ok(tot >= 3, "conversas em 4 minutos na praça: %d" % tot)
		print("FIM papotest erros ", erros)
		get_tree().quit()
		return
	var lista: Array = [["iris", "zaira"], ["brena", "iris"], ["rosa", "tadeu"]] if so == "noite" else [["bento", "rosa"], ["nico", "teo"], ["bia", "nico"], ["livia", "mila"], ["bia", "tadeu"], ["bia", "livia"]]
	var n := 0
	for par in lista:
		var aqui := o + Vector2(7780, 8040)
		for q in c._rondas:                                    # tira os outros do lugar
			c._rondas[q].espera = 999.0
		c.papos.ativos.clear()
		c.papos._descansa.clear()
		c.papos._dupla.clear()
		for q in par:
			if c.povo.has(q):
				c.povo[q].queue_free()
				c.povo.erase(q)
			c._povo_tx.erase(q)
			var r: Dictionary = c._rondas[q]
			var x: float = -170.0 if q == par[0] else 170.0       # um vem de cada lado, pela mesma rua
			r.p = PackedVector2Array([aqui + Vector2(x, 0), aqui + Vector2(-x, 0)])
			r.ate = PackedFloat32Array([0.0, 340.0])
			r.s = 0.0
			r.ida = true
			r.espera = 0.0
			r.treina = false
			c._lugar[q].pos = r.p[0]
		for q in c._lugar:
			if not q in par and c._lugar[q].pos.distance_to(aqui) < 420.0:
				c._lugar[q].pos = o + Vector2(300, 300)
				if c.povo.has(q):
					c.povo[q].queue_free()
					c.povo.erase(q)
		jin.global_position = aqui + Vector2(-345, 60)
		jin._cam.reset_smoothing()
		if n == 0:
			_grava = true
			_gravador("vid")
		var p = null
		for k in 120:
			await _dorme(0.1)
			p = c.papos.de(par[0])
			if p != null:
				break
		_ok(p != null and c.papos.de(par[1]) == p, "%s e %s param para conversar" % par)
		if p == null:
			continue
		var nf: int = p.s.size()
		for f in nf:
			while p.i < f and c.papos.ativos.has(p):
				await get_tree().process_frame
			await _dorme(0.7)
			if f < 3:
				await _foto("p%d_%s_%d" % [n, par[0], f])
		var ga: Node2D = c.povo[par[0]]
		var gb: Node2D = c.povo[par[1]]
		var va: int = ga.vista
		_ok(absf(angle_difference(ga._ang(va), (gb.position - ga.position).angle())) < 0.9, "%s olha para %s" % par)
		while c.papos.ativos.has(p):
			await get_tree().process_frame
		var d0: float = ga.position.x - gb.position.x
		await _dorme(5.0)
		_ok(signf(ga.position.x - gb.position.x) != signf(d0), "e depois passam um pelo outro sem travar")
		_grava = false
		n += 1
	# o Jin falando com alguém interrompe a conversa
	print("FIM papotest erros ", erros)
	get_tree().quit()
