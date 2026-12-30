extends "res://scripts/npctest.gd"
# --menutest=pasta com JOGO=grutatest: cavernas do Bosque de Âmbar. Entra pela boca de pedra, confere que toda sala é alcançável a pé,
# anda de verdade até a primeira encruzilhada, fotografa salas de cada tipo, monstros, e sai de novo. SO=noite; SO=longo: caminha até o chefe.


func _anda_ate(alvos: Array, teto := 60.0) -> bool:
	var u := 0.0
	for a in alvos:
		var preso := 0.0
		while jin.global_position.distance_to(a) > 14.0:
			var q: Vector2 = jin.global_position
			hud.stick_vector = (a - q).normalized()
			await _dorme(0.066)
			u += 0.066
			preso = preso + 0.066 if jin.global_position.distance_to(q) < 1.0 else 0.0
			if u > teto or preso > 2.5:
				hud.stick_vector = Vector2.ZERO
				for x in it.gruta._obj:
					if x.p.distance_to(q) < 60.0:
						print("perto: ", x.n, " ", x.p - q, " ", x.rx, " ", x.ry)
				for dy in [-12, -8, -4, 0, 4]:
					print("barra ", dy, " ", [-12, -9, -4, 0, 4, 9, 12].map(func(dx): return it.gruta.barra(q.x + dx, q.y + dy)))
				print("parou em ", jin.global_position - it.gruta.o(), " indo para ", a - it.gruta.o())
				return false
	hud.stick_vector = Vector2.ZERO
	return true


# caminho a pé em quadrados de 40 px: {ponto: anterior}
func _varre(de: Vector2) -> Dictionary:
	var g = it.gruta
	var ini := Vector2i(roundi(de.x / 40.0), roundi(de.y / 40.0))
	var v := {ini: ini}
	var f := [ini]
	var i := 0
	while i < f.size():
		var c: Vector2i = f[i]
		i += 1
		for p in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + p
			if v.has(n):
				continue
			var ok := true
			for k in [Vector2(0, 0), Vector2(-9, 0), Vector2(9, 0), Vector2(0, -7)]:
				for u in [0.125, 0.25, 0.375, 0.5, 0.625, 0.75, 0.875, 1.0]:
					var q: Vector2 = Vector2(c).lerp(Vector2(n), u) * 40.0 + k
					ok = ok and not g.barra(q.x, q.y)
			if ok:
				v[n] = c
				f.append(n)
	return v


func _caminho(v: Dictionary, ate: Vector2) -> Array:
	var b := Vector2i(roundi(ate.x / 40.0), roundi(ate.y / 40.0))
	var mel = null
	for r in 14:
		for dx in range(-r, r + 1):
			for dy in [-r, r]:
				if mel == null and v.has(b + Vector2i(dx, dy)):
					mel = b + Vector2i(dx, dy)
	if mel == null:
		return []
	var l := []
	while v[mel] != mel:
		l.append(Vector2(mel) * 40.0)
		mel = v[mel]
	l.reverse()
	return l


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	var so := OS.get_environment("SO")
	m.solar.set_mode("night" if so == "noite" else "day")
	var g = it.gruta
	jin.global_position = g.BOCA + Vector2(120, 130)
	m.torre.sincroniza()
	m.mountains.level = 2
	jin._cam.reset_smoothing()
	await _dorme(3.0)
	print("nível ", m.mountains.level, " código ", m.mountains.code(jin.global_position.x, jin.global_position.y))
	await _foto("0_boca")
	await _anda_ate([g.BOCA + Vector2(0, 80)], 8.0)
	hud.stick_vector = Vector2(0, -1)
	for k in 60:
		await _dorme(0.1)
		if it.sala == "gruta1":
			break
	hud.stick_vector = Vector2.ZERO
	_ok(it.sala == "gruta1", "entrou pela boca de pedra")
	if it.sala != "gruta1":
		get_tree().quit()
		return
	await _dorme(2.5)
	await _foto("1_entrada")
	var o2: Vector2 = g.o()
	_ok(not g.barra(jin.global_position.x, jin.global_position.y), "aparece em chão livre")
	var v := _varre(jin.global_position)
	var falta := []
	for q in g.d.salas:
		if _caminho(v, o2 + Vector2(q[1], q[2])).is_empty() and q[0] != "entrada":
			falta.append(q)
	_ok(falta.is_empty(), "todas as %d salas são alcançáveis a pé %s" % [g.d.salas.size(), str(falta)])
	print("chão alcançável ", v.size(), " quadrados")
	var ruim := 0
	for n in g._ninhos:
		if g.barra(n.p.x, n.p.y):
			ruim += 1
	print("ninhos em pedra ", ruim, " de ", g._ninhos.size())
	m.monsters.inv = 1e9
	if so == "chefe":                            # a luta inteira com o Tatu de Pedra
		var mo = m.monsters
		var c = mo.gelo.tatu
		c._venceu = 0.0
		var ce: Vector2 = c.centro()
		var cam := _caminho(v, ce + Vector2(0, 200))
		jin.global_position = cam[-1]
		jin._cam.reset_smoothing()
		var l := 0.0
		while c.m == null and l < 12.0:
			await _dorme(0.05)
			l += 0.05
		_ok(c.m != null, "o chão treme e ele nasce (%.1f s)" % l)
		var cm_: Dictionary = c.m
		print("vida ", cm_.hpMax, " Cristalizador ", Monsters.MON_T.chefecristal.hp)
		_ok(absf(float(Monsters.MON_T.chefetatu.hp) - 6.0 * float(Monsters.MON_T.chefecristal.hp)) < 1.0, "6 vezes a vida do Cristalizador")
		var foi := {}
		var dentro := true
		var golpes := 0
		var hpv: float = 100.0
		var quer := {"nasce": 1.15, "ruge": 0.8, "anda": 0.2, "patada": 0.32, "esmaga": 0.72, "fecha": 0.2, "rola": 0.05, "abre": 0.15, "aberto": 0.5}
		mo.inv = 1e9
		for i in 1500:
			await _dorme(0.04)
			if c.m == null:
				break
			var st: String = cm_.st
			if st == "anda" and cm_.passo > 0.0 and not foi.has("w") and jin.global_position.distance_to(Vector2(cm_.x, cm_.y)) < 260.0:
				foi["w"] = true
				_ok(c._spr.is_visible_in_tree() and c._raiz.modulate.a > 0.9, "aparece andando (%s)" % c._pose())
				await _foto("c_passo")
			if quer.has(st) and not foi.has(st) and cm_.at >= quer[st] and (st != "rola" or cm_.alvo != null):
				foi[st] = true
				await _foto("c_" + st)
			if g.parede(cm_.x, cm_.y):
				dentro = false
			if i % 50 == 25:                            # anda em volta para ele correr atrás
				var ds := [Vector2(-260, 120), Vector2(280, 60), Vector2(0, 220), Vector2(-120, -60), Vector2(330, -120), Vector2(-420, 0)]
				jin.global_position = c._perto(ce + ds[(i / 50) % 6]) if i % 100 == 25 else c._perto(Vector2(cm_.x, cm_.y) + Vector2(90, 60))      # ora longe, ora colado nele
			if i in [12, 45, 70, 100]:
				await _foto("n_%03d" % i)
			if foi.has("patada") and foi.has("esmaga") and foi.has("rola") and foi.has("abre"):
				break
		_ok(foi.has("patada") and foi.has("esmaga") and foi.has("rola"), "patada, esmagada e bola %s" % str(foi.keys()))
		_ok(dentro, "não entra na parede")
		for vez in 4:                                 # quatro descontroles
			l = 0.0
			while not cm_.st in ["anda", "aberto"] and l < 14.0:
				await _dorme(0.03)
				l += 0.03
			cm_.hp = cm_.hpMax * (0.8 - 0.2 * vez) + 1.0
			jin.global_position = c._perto(ce + Vector2(40, 60))
			mo.damage(cm_, 6.0, 1, 0, 0, "luta")
			l = 0.0
			while cm_.st != "risco" and l < 3.0:
				await _dorme(0.02)
				l += 0.02
			_ok(cm_.st == "risco", "descontrole %d" % (vez + 1))
			var n0 := 0
			var par := 0
			var fora := 0
			var fx := 0
			mo.inv = 0.0
			mo.vitals.v.hp = 100.0
			l = 0.0
			while cm_.st == "risco" and l < 40.0:
				await _dorme(0.02)
				l += 0.02
				if mo.inv > 5.0:
					mo.inv = 0.0
				if g.parede(cm_.x, cm_.y):
					par += 1
				if cm_.sub == "vai" and cm_.tr > 0.45 and cm_.tr < 0.6 and fx < 1:
					fx = 1
					await _foto("r%d_aviso" % vez)
				if cm_.sub == "corta" and cm_.il >= 3 and fx == 1:
					fx = 2
					await _foto("r%d_corta" % vez)
				if cm_.sub == "vai" and cm_.fez == 1 and c._linhas.size() > 0:      # um jogador atento: vai para o meio do quadrado mais perto
					var pj := jin.global_position
					var al := pj
					for lx in c._linhas:
						if absf(lx.a.x - lx.b.x) < 1.0 and absf(lx.a.x - pj.x) < 1.5:
							al.x = pj.x + (118.0 if pj.x < ce.x else -118.0)
						elif absf(lx.a.y - lx.b.y) < 1.0 and absf(lx.a.y - pj.y) < 1.5:
							al.y = pj.y + (93.0 if pj.y < ce.y else -93.0)
					if cm_.tr > 0.35 and al != pj:
						jin.global_position = al
			print("  durou %.1f s, grades %d, vida do Jin %.0f" % [l, cm_.ng, mo.vitals.v.hp])
			_ok(par == 0, "os riscos ficam dentro da sala")
			_ok(mo.vitals.v.hp >= 99.0, "quem fica no quadrado não apanha")
			l = 0.0
			while cm_.st != "aberto" and l < 3.0:
				await _dorme(0.03)
				l += 0.03
			_ok(cm_.st == "aberto", "cai tonto")
			mo.inv = 1e9
			if vez == 0:
				await _dorme(0.5)
				await _foto("c_tonto")
		mo.inv = 0.0                                 # quem fica parado na linha apanha
		mo.vitals.v.hp = 100.0
		var h0: float = mo.vitals.v.hp
		l = 0.0
		while mo.vitals.v.hp >= h0 and l < 14.0:
			await _dorme(0.03)
			l += 0.03
		_ok(mo.vitals.v.hp < h0, "bate no Jin (%.0f de vida)" % (h0 - mo.vitals.v.hp))
		mo.inv = 1e9
		while not cm_.st in ["anda", "aberto", "patada", "esmaga"]:
			await _dorme(0.03)
		mo.damage(cm_, 99999.0, 1, 0, 0, "espada")
		await _dorme(1.6)
		await _foto("c_morre1")
		await _dorme(0.8)
		await _foto("c_morre2")
		l = 0.0
		while c.m != null and l < 8.0:
			await _dorme(0.05)
			l += 0.05
		_ok(c.m == null and not c.luta and not c._barra.visible, "foi vencido")
		await _foto("c_fim")
	elif so == "slime":                            # a slime de Âmbar raivosa: só ela no andar, forte, pulsa, persegue, bate e dá recompensa
		var mo = m.monsters
		_ok(g._ninhos.all(func(x): return x.t in ["ambarraiva", "morcego", "tatu"]), "só slimes raivosas, morcegos e tatus nos %d ninhos" % g._ninhos.size())
		var sl = g.d.salas.filter(func(q): return q[0] == "cristais")[0]
		var cm := _caminho(v, o2 + Vector2(sl[1], sl[2] + 30))
		jin.global_position = cm[-1]
		jin._cam.reset_smoothing()
		await _dorme(0.5)
		for b in mo.list.duplicate():
			mo._free_node(b)
			mo.list.erase(b)
		var a: Dictionary = mo.gelo._poe("ambarraiva", jin.global_position + Vector2(210, 10), "t")
		var c: Dictionary = mo.gelo._poe("geleiacristal", jin.global_position + Vector2(-2000, 0), "u")
		print("vida ", a.hpMax, " grande de cristal ", c.hpMax, " nível ", a.lv)
		_ok(a.hpMax > c.hpMax * 2.0 and Monsters.MON_T.ambarraiva.pow > Monsters.MON_T.geleiacristal.pow * 1.4, "bem mais forte que a de cristal grande")
		mo._free_node(c)
		mo.list.erase(c)
		var pmin := 9.0
		var pmax := 0.0
		var x0: float = a.x
		for i in 24:
			await _dorme(0.066)
			var pu: float = mo.pulso(a)
			if pu > pmax and pu > 0.7 and pmax < 0.7:
				await _foto("s_forte")
			elif pu < 0.05 and pmin > 0.05:
				await _foto("s_fraco")
			pmin = minf(pmin, pu)
			pmax = maxf(pmax, pu)
		_ok(pmax > 0.7 and pmin < 0.1, "pulsa (%.2f a %.2f)" % [pmin, pmax])
		_ok(a.x != x0 or a.st in ["attack", "slam"], "persegue o Jin (%s)" % a.st)
		mo.inv = 0.0
		var h0: float = m.monsters.vitals.v.hp
		for i in 90:
			await _dorme(0.066)
			if a.st == "attack" and a.at > 0.5 and a.at < 0.62:
				await _foto("s_ataque")
			if m.monsters.vitals.v.hp < h0:
				break
		_ok(m.monsters.vitals.v.hp < h0, "bate no Jin (%.0f de vida)" % (h0 - m.monsters.vitals.v.hp))
		mo.inv = 1e9
		mo.damage(a, 99999.0, 1, 0, 10, "espada")
		await _dorme(0.4)
		_ok(a.dead, "cai")
		await _foto("s_cai")
		await _dorme(2.5)
		var nb: Array = g._ninhos.filter(func(x): return x.has("parede"))
		print("morcegos na parede ", nb.size(), " de ", g._ninhos.filter(func(x): return x.t == "morcego").size())
		var ni: Dictionary = nb[0]
		var ch := _caminho(v, ni.p + Vector2(120, 130))
		jin.global_position = ch[-1]
		jin._cam.reset_smoothing()
		for b in mo.list.duplicate():
			mo._free_node(b)
			mo.list.erase(b)
		var b: Dictionary = mo.gelo._poe("morcego", ni.p, ni.k)
		b.st = "pendura"
		b.lado = 4
		b.alto = 46.0
		await _dorme(1.6)
		await _foto("m_dorme")
		_ok(b.st == "pendura", "dorme pendurado (%s, a %.0f)" % [b.st, jin.global_position.distance_to(ni.p)])
		jin.global_position = _caminho(v, ni.p + Vector2(20, 50))[-1]
		await _dorme(0.5)
		_ok(b.st != "pendura", "acorda quando o Jin chega")
		await _foto("m_solta")
		mo.inv = 0.0
		h0 = m.monsters.vitals.v.hp
		var viu := {}
		for i in 160:
			await _dorme(0.066)
			if b.st == "attack" and not viu.has("m"):
				viu.m = 1
				await _foto("m_morde")
			elif b.st == "chase" and i > 10 and not viu.has("r"):
				viu.r = 1
				await _foto("m_ronda")
			if m.monsters.vitals.v.hp < h0:
				break
		_ok(m.monsters.vitals.v.hp < h0, "morde o Jin (%.0f de vida)" % (h0 - m.monsters.vitals.v.hp))
		mo.inv = 1e9
		for i in 60:
			await _dorme(0.066)
		_ok(not g.parede(b.x, b.y), "voa só dentro da caverna")
		mo.damage(b, 99999.0, 1, 0, 10, "espada")
		await _dorme(0.25)
		await _foto("m_cai")
		_ok(b.dead, "o morcego cai")
		await _dorme(2.0)
		var sm = g.d.salas.filter(func(q): return q[0] == "mina")[0]
		jin.global_position = _caminho(v, o2 + Vector2(sm[1], sm[2] + 40))[-1]
		jin._cam.reset_smoothing()
		for y in mo.list.duplicate():
			mo._free_node(y)
			mo.list.erase(y)
		var tt: Dictionary = mo.gelo._poe("tatu", jin.global_position + Vector2(-230, 20), "w")
		var est := {}
		var pio := 0.0
		var foi := {}
		mo.inv = 0.0
		for i in 420:
			await _dorme(0.066)
			est[tt.st] = int(est.get(tt.st, 0)) + 1
			if m.monsters.vitals.v.hp < 60.0:
				m.monsters.vitals.v.hp = 95.0
			var na: String = tt.st
			var quando := {"ruge": 0.45, "garra": 0.3, "golpe": 0.45, "fecha": 0.3, "rola": 0.5, "tonteia": 0.4, "abre": 0.2}
			if na == "chase" and tt.an == "Run" and not foi.has("anda"):
				await _foto("t_anda")
				foi["anda"] = true
			if quando.has(na) and not foi.has(na) and (tt.at >= quando[na] or (na == "rola" and tt.rt < 1.25)):
				foi[na] = true
				await _foto("t_" + na)
			if g.barra(tt.x, tt.y):
				pio += 1.0
			if foi.size() >= 7:
				break
		print("estados do tatu ", est)
		_ok(foi.has("ruge") and foi.has("rola") and (foi.has("garra") or foi.has("golpe")), "o tatu ruge, bate e rola %s" % str(foi.keys()))
		_ok(pio == 0.0, "a bola não entra na parede")
		var h1: float = tt.hp
		tt.st = "rola"
		tt.rt = 1.0
		mo.damage(tt, 5.0, 1, 0, 0, "luta")
		var h2: float = tt.hp
		tt.st = "tonteia"
		mo.damage(tt, 5.0, 1, 0, 0, "luta")
		_ok(absf(h1 - h2 - 1.0) < 0.01 and absf(h2 - tt.hp - 8.0) < 0.01, "fechado sente pouco (%.1f), tonto sente mais (%.1f)" % [h1 - h2, h2 - tt.hp])
		mo.inv = 1e9
		mo.damage(tt, 99999.0, 1, 0, 0, "espada")
		await _dorme(0.6)
		await _foto("t_cai")
		_ok(tt.dead, "o tatu cai")
		var lg = g.d.salas.filter(func(q): return q[0] == "lagoa")[1]
		jin.global_position = _caminho(v, o2 + Vector2(lg[1] - lg[3] * 0.62, lg[2] + 20))[-1]
		jin._cam.reset_smoothing()
		await _dorme(3.0)
		await _foto("l_lago")
	elif so == "longo":
		var l := _caminho(v, o2 + Vector2(g.d.chefe[0], g.d.chefe[1]))
		print("caminho até o chefe: ", l.size() * 40, " px")
		var t0 := Time.get_ticks_msec()
		_ok(await _anda_ate(l, 500.0), "andou da entrada até o chefe")
		await _foto("9_chefe")
	else:
		var l := _caminho(v, o2 + Vector2(g.d.salas[0][1], g.d.salas[0][2]))
		_ok(await _anda_ate(l.slice(0, 40).filter(func(x): return l.find(x) % 2 == 1), 60.0), "anda pelo túnel")
		await _foto("2_tunel")
		var vis := {}
		for q in g.d.salas:
			if vis.get(q[0], 0) >= (2 if q[0] in ["lagoa", "mina", "cristais"] else 1):
				continue
			vis[q[0]] = int(vis.get(q[0], 0)) + 1
			var c := _caminho(v, o2 + Vector2(q[1], q[2] + (float(q[4]) * 0.72 if q[0] == "lagoa" else 30.0)))
			if c.is_empty():
				continue
			jin.global_position = c[-1]
			jin.dir = 4
			jin._cam.reset_smoothing()
			await _dorme(2.2)
			await _foto("3_%s_%d" % [q[0], vis[q[0]]])
		print("monstros agora ", m.monsters.list.size(), " fps ", Engine.get_frames_per_second())
	jin.global_position = o2 + Vector2(g.d.entrada[0], g.d.entrada[1] + 40)
	jin._cam.reset_smoothing()
	await _dorme(1.0)
	hud.stick_vector = Vector2(0, -1)
	for k in 60:
		await _dorme(0.1)
		if it.sala == "":
			break
	hud.stick_vector = Vector2.ZERO
	await _dorme(2.5)
	_ok(it.sala == "" and jin.global_position.distance_to(g.BOCA) < 160.0, "saiu na boca de pedra")
	print("nível lá fora ", m.mountains.level)
	hud.stick_vector = Vector2(0.2, 1)
	await _dorme(0.6)
	hud.stick_vector = Vector2.ZERO
	for i in 12:                                # a tela tem de clarear
		if it._passa.is_empty():
			break
		print("ainda na passagem ", it._passa, " preto ", it._preto.color.a)
		await _dorme(1.0)
	await _dorme(1.0)
	_ok(it._passa.is_empty() and it._preto.color.a < 0.05, "clareou lá fora")
	await _foto("8_fora")
	print("FIM grutatest erros ", erros)
	get_tree().quit()
