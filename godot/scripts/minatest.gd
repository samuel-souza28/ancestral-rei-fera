extends "res://scripts/camptest.gd"
# JOGO=minatest: os minérios (lugar livre, andares somados) e a Albi colhendo
const Mi := preload("res://scripts/minerios.gd")


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	mo = m.monsters
	g = it.gruta
	m.solar.set_mode("day")
	for v in ["acampamento", "mirante", "cabana", "gruta1", "gruta2", "gruta3", "gruta4", "gruta5", "gruta1_chefe", "gruta2_chefe", "gruta3_chefe"]:
		m.torre._vista[v] = true
	for c in [mo.gelo.tatu, mo.gelo.salamandra, mo.gelo.rei]:
		c._venceu = Time.get_unix_time_from_system()
	var al = m.albi
	al.tem = true
	al.nivel = 12
	al._aparece()
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.5)
	var so := OS.get_environment("SO")
	for n in [1, 2, 3, 4, 5]:
		if so.is_valid_int() and int(so) != n:
			continue
		g.entra("gruta%d" % n)
		_ok(await _espera_sala("gruta%d" % n), "%dº andar" % n)
		await _dorme(0.8)
		var M = g.minerios
		var ks := {}
		for w in 6:                                        # sorteia seis vezes: todos sempre em chão livre
			if w > 0:
				M.monta()
			var ruins := 0
			for x in M.L:
				ks[x.k] = int(ks.get(x.k, 0)) + 1
				M._trava(x, false)
				var ls: Array = M.L
				M.L = ls.filter(func(y): return not is_same(y, x))
				if not M.livre(x.p):
					ruins += 1
				M.L = ls
				M._trava(x, true)
			_ok(ruins == 0 and M.L.size() >= 18, "andar %d, sorteio %d: %d minérios, %d fora do lugar" % [n, w, M.L.size(), ruins])
		print("   andar %d: %s" % [n, ks])
		for k in Mi.LISTA:
			_ok((int(Mi.LISTA[k][1]) <= n) == ks.has(k), "%s no andar %d" % [k, n]) if (int(Mi.LISTA[k][1]) <= n) != ks.has(k) else null
		for i in 4:
			var x: Dictionary = M.L[i * 4]
			await _leva(x.p + Vector2(0, 74), 1.0)
			await _foto("a%d_%d_%s" % [n, i, x.k])
		# ---- a colheita
		for y in mo.list.duplicate():
			y.hp = 0.0
			y.dead = true
		var feito := 0
		for x in M.L.duplicate():
			if feito >= (2 if n > 1 else 1) or not x.k in ["ambar", "cobre", "prata", "ouro"]:
				continue
			await _leva(x.p + Vector2(-64, 40), 1.4)
			for y in mo.list.duplicate():
				y.dead = true
			await _dorme(0.3)
			var qm = it.alguem_perto()
			_ok(qm != null and qm.has("minerio"), "balão no minério")
			if qm == null or not qm.has("minerio"):
				continue
			x = qm.minerio
			var tinha := Mi.qtd(x.k)
			hud.toca_balao()
			feito += 1
			var f := 0
			var ini := Time.get_ticks_msec()
			while al.mina.ocupada() and Time.get_ticks_msec() - ini < 120000:
				await get_tree().process_frame
				if al.mina.passo != "" and f % 2 == 0:
					await _foto("m%d_%d_%03d_%s" % [n, feito, f, al.mina.passo])
				f += 1
			await _dorme(1.6)
			_ok(Mi.qtd(x.k) > tinha, "%s: %d -> %d" % [x.k, tinha, Mi.qtd(x.k)])
			_ok(not M.L.has(x) and al.estado != "mina" and al._spr.visible and al._spr.self_modulate.a > 0.99, "minério some, Albi volta ao normal")
			await _foto("n%d_%d" % [n, feito])
	# sair no meio
	var x2: Dictionary = g.minerios.L[0]
	await _leva(x2.p + Vector2(-60, 40), 1.0)
	al.mina.vai(g.minerios, x2)
	await _dorme(1.6)
	var para := "gruta2" if g.s == "gruta1" else "gruta1"
	g.entra(para)
	await _espera_sala(para)
	await _dorme(1.5)
	_ok(not al.mina.ocupada() and al.visible, "trocar de andar no meio não trava a Albi")
	_fim()
