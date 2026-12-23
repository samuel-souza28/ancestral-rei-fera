extends "res://scripts/picotest.gd"
# --passivatest=pasta: as 50 passivas, cada uma medida sem e com, e a tela da árvore.
var P: Passivas
var L: Levels
var V: Vitals
var F: FireMagic
var MO: Monsters
var feitas := {}
const ARENA := Vector2(1290, 1130)


func _so(ids: Array) -> void:
	P.tidas.clear()
	for i in ids:
		P.tidas[i] = true
	P.seq = 0
	P.seq_ate = 0.0
	P.contra = false
	P.correu = -99.0
	P.vento = 0.0
	P.barreira = 0.0
	P.barreira_cd = 0.0
	P.fogos.clear()
	P._golpe_f = -1
	L._recalc()


func _passa(id: String, c: bool, t := "") -> void:
	feitas[id] = true
	_ok(c, "%s %s %s" % [id, Passivas.LISTA[id][0], t])


# compara o mesmo número sem e com a passiva
func _mede(id: String, f: Callable, fator: float, tol := 0.012) -> void:
	_so([])
	var a: float = f.call()
	_so([id])
	var b: float = f.call()
	_passa(id, absf(b - a * fator) <= maxf(absf(a * fator) * tol, 0.0001), "%.3f -> %.3f (esperado %.3f)" % [a, b, a * fator])


func _limpa() -> void:
	for m2 in MO.list:
		MO._free_node(m2)
	MO.list.clear()


func _bicho(t: String, dx: float, dy: float) -> Dictionary:
	var e: Dictionary = MO.spawn(t, jin.global_position.x + dx, jin.global_position.y + dy, "red")
	e.born = 1.0
	e.hp = 500.0
	e["hpMax"] = 500.0
	return e


func _corre() -> void:
	await _dorme(4.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	P = m.passivas
	L = m.levels
	V = hud.vitals
	F = m.fire
	MO = m.monsters
	var guarda := P.tidas.duplicate()
	var lv0 := L.lv
	var atr0: Dictionary = L.atr.duplicate(true)
	m.solar.set_mode("day")
	L.atr.base = {"FOR": 5, "AGI": 5, "VIT": 5, "INT": 5, "DES": 5, "SOR": 0}
	m.feral.set_feral(true)
	jin.global_position = ARENA
	jin._cam.reset_smoothing()
	await _dorme(1.0)
	MO.set_process(false)
	# ---- regras
	L.lv = 3
	_so([])
	_ok(P.pontos() == 3 and P.pode("m1") and not P.pode("m2"), "3 pontos no nível 3; só o começo do ramo abre")
	_ok(P.aprende("m1") and P.aprende("m2") and P.aprende("f1") and not P.aprende("f2") and P.pontos() == 0, "aprende em ordem até acabar os pontos")
	L.lv = 99
	for r in ["m", "f"]:
		for i in 4:
			P.aprende(r + str(i + 1))
	_ok(P.pode("pmf") and not P.pode("pma"), "a ponte abre com 4 em cada ramo")
	m.feral.feral = false
	_ok(not P.pode("s1"), "o Sangue Feral espera o despertar")
	m.feral.feral = true
	_ok(P.pode("s1"), "e abre depois dele")
	P.grava()
	var P2 := Passivas.new()
	P2._ready()
	_ok(P2.tidas.size() == P.tidas.size(), "guardado e lido de volta")
	Passivas.current = P
	P2.free()
	P.devolve()
	_ok(P.pontos() == 99, "devolver os pontos")
	# ---- números
	var atk := func(k): return func(): return L.atk(k).m
	_mede("m1", atk.call("fogo"), 1.06)
	_mede("f1", atk.call("garras"), 1.06)
	_mede("k1", atk.call("punhos"), 1.05)
	_mede("s1", atk.call("rugido"), 1.08)
	F.torch.on = true
	_mede("pmk", atk.call("garras"), 1.10)
	F.torch.on = false
	_mede("m2", func(): return L.maxes().mp, (L.maxes().mp + 20.0) / L.maxes().mp)
	_mede("f2", func(): return L.maxes().hp, (L.maxes().hp + 25.0) / L.maxes().hp)
	_mede("a4", func(): return L.cd_mul("garras"), 0.95)
	_mede("s2", func(): return L.cd_mul("olhar"), 0.80)
	_mede("m9", func(): return Vitals.custo("pisadas"), 19.0 / 22.0)
	_mede("m3", P.mana_volta, 1.2)
	_mede("a1", P.passo, 1.04)
	_mede("s4", func(): return float(L.totals().FOR), 7.0 / 5.0)
	jin.idle_t = 5.0
	_mede("k8", P.mana_volta, 2.0)
	jin.idle_t = 0.0
	m.solar.set_mode("night")
	MO.clock_override = 1300.0
	MO.clk = 1300.0
	_mede("s3", P.mana_volta, 1.3)
	m.solar.set_mode("day")
	MO.clock_override = 700.0
	MO.clk = 700.0
	V.v.hp = V.mx.hp * 0.2
	_mede("f7", atk.call("garras"), 1.15)
	V.v.hp = V.mx.hp
	_so(["pfa"])
	P.correu = P.t
	_passa("pfa", absf(L.atk("garras").m - 1.2) < 0.01)
	_so(["k5"])
	P.recebe(5)
	var x1: float = L.atk("garras").m
	P.acertou({}, "garras")
	await _dorme(0.1)
	_passa("k5", absf(x1 - 1.2) < 0.01 and absf(L.atk("garras").m - 1.0) < 0.01, "só no primeiro golpe")
	_so(["k2"])
	var serie := []
	for i in 7:
		serie.append(snappedf(L.atk("garras").m, 0.01))
		P._golpe_f = -1
		P.acertou({}, "garras")
	_passa("k2", str(serie) == "[1.0, 1.03, 1.06, 1.09, 1.12, 1.15, 1.15]", str(serie))
	var cr := func(n):
		var c := 0
		for i in n:
			c += 1 if L.atk("garras").c else 0
		return c / float(n)
	_so(["a5"])
	_passa("a5", absf(cr.call(20000) - 0.04) < 0.008)
	_so(["a5", "k9"])
	var mx := 0.0
	for i in 2000:
		mx = maxf(mx, L.atk("garras").m)
	_passa("k9", absf(mx - 1.7) < 0.01)
	var esq := func():
		var n := 0
		for i in 20000:
			n += 1 if L.dmg_in(220.0) == 0 else 0
		return n / 20000.0
	_so(["a2"])
	_passa("a2", absf(esq.call() - 0.03) < 0.008)
	_so(["a2", "a7"])
	for i in 400:
		L.dmg_in(220.0)
	_passa("a7", absf(P.passo() - 1.15) < 0.001)
	_so([])
	var d0 := L.dmg_in(2000.0)
	_so(["f3"])
	_passa("f3", L.dmg_in(2000.0) == roundi(d0 * 0.94), "%d -> %d" % [d0, L.dmg_in(2000.0)])
	_so(["f8"])
	V.v.hp = V.mx.hp
	V.v.mp = 50.0
	V.dmg_in = func(_a, _b): return 40
	V.hurt(100.0)
	_passa("f8", absf(V.v.mp - 44.0) < 0.5 and absf(V.mx.hp - V.v.hp - 34.0) < 0.5)
	_so(["f10"])
	V.v.hp = V.mx.hp * 0.2 + 10.0
	V.hurt(100.0)
	var hp1: float = V.v.hp
	V.hurt(100.0)
	_passa("f10", V.v.hp == hp1 and P.barreira > 3.5 and P.barreira_cd > 55.0)
	await _dorme(0.4)
	await _foto("5_barreira")
	V.dmg_in = L.dmg_in
	V.v.hp = V.mx.hp - 50.0
	_so(["f6"])
	V.last_hit = V.clock - 3.4
	var h2: float = V.v.hp
	await _dorme(0.4)
	_passa("f6", V.v.hp > h2)
	V.v.hp = V.mx.hp
	V.v.mp = V.mx.mp
	# ---- movimento
	var corre := func() -> float:
		jin.global_position = ARENA
		var a: Vector2 = jin.global_position
		hud.stick_vector = Vector2(0, -1)
		await _dorme(0.7)
		hud.stick_vector = Vector2.ZERO
		return a.distance_to(jin.global_position)
	_so([])
	_passa("a6", jin._na_agua(0.6) == 0.6)
	_so(["a6"])
	_passa("a6", absf(jin._na_agua(0.6) - 0.92) < 0.001 and jin._na_agua(0.0) == 0.0)
	var pulo := func() -> float:
		var h := 0.0
		jin.jump_requested = true
		for i in 90:
			await get_tree().physics_frame
			h = maxf(h, jin.jump_z)
		return h
	_so([])
	var p0: float = await pulo.call()
	_so(["a3"])
	var p1: float = await pulo.call()
	_passa("a3", absf(p1 / p0 - 1.12) < 0.04, "%.1f -> %.1f" % [p0, p1])
	var gasto := [0.0, 0.0]                        # quanto do atordoamento passa em 12 quadros iguais, sem e com a passiva
	for v in 2:
		_so(["k4"] if v == 1 else [])
		jin.set_process(false)
		jin.set_physics_process(false)
		jin.stagger = 0.4
		for i in 12:
			if jin.has_method("_physics_process"):
				jin._physics_process(1.0 / 60.0)
			else:
				jin._process(1.0 / 60.0)
		gasto[v] = 0.4 - jin.stagger
		jin.set_process(true)
		jin.set_physics_process(true)
	jin.stagger = 0.0
	_so(["k4"])
	_passa("k4", absf(gasto[1] / maxf(gasto[0], 0.001) - 1.25) < 0.02, "%.3f -> %.3f" % gasto)
	_so(["a10"])
	jin.jump_z = 1.0
	_passa("a10", V.hurt(100.0) == 0 and P.no_ar())
	jin.jump_z = 0.0
	# ---- monstros
	MO.set_process(true)
	_limpa()
	var e := _bicho("slime3", 60, 0)
	var bate := func(k, d := 1.0) -> float:
		var h: float = e.hp
		MO.damage(e, d, 1, 0, 100.0, k)
		return h - e.hp
	_so(["f5"])
	_passa("f5", absf(bate.call("garras") - 1.2) < 0.01 and absf(bate.call("garras") - 1.0) < 0.01)
	_so([])
	bate.call("garras")
	var kb0: float = e.kvx
	_so(["f4"])
	bate.call("garras")
	_passa("f4", absf(e.kvx / kb0 - 1.25) < 0.01)
	_so(["k3"])
	V.v.mp = 10.0
	bate.call("garras")
	_passa("k3", V.v.mp >= 11.0)
	V.v.mp = V.mx.mp
	for par in [["m5", "fogo"], ["k7", "garras"]]:
		_so([par[0]])
		e["brasa"] = 0.0
		for i in 60:
			P._golpe_f = -1
			P.acertou(e, par[1])
		var hb: float = e.hp
		_ok(float(e.brasa) > 2.9, "queimadura acesa")
		await _dorme(1.6)
		_passa(par[0], e.hp < hb, "vida %.2f -> %.2f" % [hb, e.hp])
	_so(["k6"])
	V.v.hp = 50.0
	V.last_hit = V.clock
	var fraco := _bicho("slime1", 90, 30)
	fraco.hp = 0.5
	MO.damage(fraco, 1.0, 1, 0, 0, "garras")
	_passa("k6", V.v.hp >= 50.0 + V.mx.hp * 0.04 - 0.5)
	V.v.hp = V.mx.hp
	_so(["k10"])
	_limpa()
	var e2 := _bicho("slime3", 80, 20)
	e = _bicho("slime3", -70, 0)
	for i in 3:
		P._golpe_f = -1
		P.acertou(e, "garras")
	await _dorme(0.25)
	await _foto("6_onda")
	_passa("k10", e2.hp < 500.0)
	_so(["f9"])
	_limpa()
	e = _bicho("slime3", 60, 0)
	jin.landed.emit()
	_passa("f9", e.kvx > 100.0)
	_so(["m6"])
	_limpa()
	F.torch.on = true
	F.torch.k = 1.0
	e = _bicho("slime3", 30, 4)
	for i in 30:
		e.x = F.torch.x
		e.y = F.torch.y
		await get_tree().process_frame
	_passa("m6", e.hp < 500.0 and float(e.get("brasa", 0.0)) > 0.0)
	F.torch.on = false
	# ---- fogo
	_limpa()
	jin.dir = 2
	jin.stagger = 0.0
	jin.knock = null
	var solta := func(n := 1) -> Array:
		var r := []
		for i in n:
			F.balls.clear()
			jin.cast = {"t": 0.0, "fired": true, "walk": false, "wild": false}
			F._spawn_ball()
			r.append(F.balls.duplicate(true))
		jin.cast = null
		F.balls.clear()
		return r
	_so([])
	var v0: float = solta.call()[0][0].vx
	_so(["pma"])
	_passa("pma", absf(solta.call()[0][0].vx / v0 - 1.2) < 0.01)
	_so(["m7"])
	var dup := 0
	for r in solta.call(3000):
		dup += 1 if r.size() == 2 else 0
	_passa("m7", absf(dup / 3000.0 - 0.15) < 0.03, "%.3f" % (dup / 3000.0))
	_so(["m10"])
	P.tiros = 0
	var gig := []
	for r in solta.call(10):
		gig.append(1 if r[-1].has("dano") else 0)
	_passa("m10", gig == [0, 0, 0, 0, 1, 0, 0, 0, 0, 1], str(gig))
	_so(["m8"])
	e = _bicho("slime3", 100, 0)
	e2 = _bicho("slime3", 150, 10)
	F.explode({"x": e.x, "y": e.y, "z": 20.0, "vx": 300.0, "vy": 0.0, "wild": false, "alvo": e}, false)
	_passa("m8", e.hp == 500.0 and e2.hp < 500.0)
	F.set_process(false)
	var saiu := []
	for par in [[], ["m4"]]:
		_so(par)
		F.balls.clear()
		F.casts.clear()
		jin.cast_cd = 0.0
		jin.cast = null
		jin.jump_z = 0.0
		jin.jump_v = 0.0
		jin.stagger = 0.0
		F.start_cast()
		var n0: int = P.tiros
		var c0: float = F.clock
		while P.tiros == n0 and F.clock - c0 < 1.0:
			F._process(0.002)
		saiu.append(F.clock - c0)
	F.set_process(true)
	F.balls.clear()
	jin.cast = null
	_passa("m4", absf(saiu[1] / saiu[0] - 0.85) < 0.02, "%.3f s -> %.3f s" % saiu)
	_so(["pmf"])
	_limpa()
	e = _bicho("slime3", 74, 0)
	P.chao_em_brasa(jin.global_position)
	var he: float = e.hp
	await _dorme(0.3)
	await _foto("7_chao")
	e.x = jin.global_position.x + 74.0
	e.y = jin.global_position.y
	await _dorme(1.2)
	_passa("pmf", P.fogos.size() > 8 and e.hp < he)
	_so(["a9"])
	_limpa()
	hud.run_held = true
	hud.stick_vector = Vector2(0, 1)
	await _dorme(1.2)
	hud.stick_vector = Vector2.ZERO
	hud.run_held = false
	await _foto("8_rastro")
	_passa("a9", P.fogos.size() >= 4, "%d chamas" % P.fogos.size())
	# percepção
	for par in [[[], true], [["a8"], false]]:
		_so(par[0])
		_limpa()
		jin.global_position = ARENA
		e = _bicho("crab", 205, 0)
		e.st = "wander"
		e.prov = 0.0
		for i in 6:
			e.x = jin.global_position.x + 205.0
			e.y = jin.global_position.y
			await get_tree().process_frame
		if par[0].size():
			_passa("a8", (e.st == "chase") == par[1])
		else:
			_ok((e.st == "chase") == par[1], "sem a Sombra Leve o caranguejo percebe a 205")
	# golpes ferais
	for par in [[[], 1], [["pak"], 2]]:
		_so(par[0])
		_limpa()
		e = _bicho("slime3", 60, 0)
		jin.dir = 2
		jin.stagger = 0.0
		m.feral.cd.clear()
		V.v.mp = V.mx.mp
		_ok(m.feral.begin("punhos"), "Punhos Escaldantes")
		var tot := 0
		var hh: float = e.hp
		while jin.skill != null:
			e.x = jin.global_position.x + 60.0
			e.y = jin.global_position.y
			await get_tree().process_frame
			if e.hp < hh - 0.5:
				tot += 1
				hh = e.hp
		if par[0].size():
			_passa("pak", tot == par[1], "%d acertos" % tot)
		else:
			_ok(tot == par[1], "sem Mil Punhos: %d acerto" % tot)
	for par in [[[], true], [["pfk"], false]]:
		_so(par[0])
		_limpa()
		e = _bicho("slime3", 200, 0)
		MO.inv = 0.0
		jin.stagger = 0.0
		jin.skill = {"k": "garras", "t": 0.0, "hit": 0}
		MO.hit_player(e)
		var ca: bool = jin.stagger > 0.0
		if par[0].size():
			_passa("pfk", not ca)
		else:
			_ok(ca, "sem a Casca de Âmbar ele cambaleia")
		jin.skill = null
		jin.stagger = 0.0
		jin.knock = null
	_limpa()
	V.v.hp = V.mx.hp
	var sem := []
	for id in Passivas.LISTA:
		if not feitas.has(id):
			sem.append(id)
	_ok(sem.is_empty(), "todas as 50 medidas, faltam: %s" % str(sem))
	# ---- tela
	_so([])
	L.lv = 14
	var inv: InvUi = hud.inv
	inv.open_atr()
	inv._atr_action("atab_skills")
	await _dorme(0.6)
	await _foto("0_atributos")
	inv._atr_action("arvore")
	_ok(inv.arvore.visible and inv.is_open(), "a árvore abre pelos atributos")
	await _dorme(1.6)
	await _foto("1_nova")
	var A: ArvoreUi = inv.arvore
	A._toca(A.tela(A._pos.m1))
	await _dorme(1.0)
	A._b_aprender.pressed.emit()
	await _dorme(0.3)
	await _foto("2_aprendeu")
	_ok(P.tidas.has("m1"), "aprendeu pelo botão")
	A._aperta(0, Vector2(300, 200), true)
	A._arrasta(0, Vector2(380, 230))
	A._aperta(0, Vector2(380, 230), false)
	A._aperta(0, Vector2(300, 200), true)
	A._aperta(1, Vector2(360, 200), true)
	A._arrasta(1, Vector2(480, 200))
	A._aperta(1, Vector2(480, 200), false)
	A._aperta(0, Vector2(300, 200), false)
	_ok(A.z > 1.2 and A.visible, "arrastar e aproximar com dois dedos (%.2f)" % A.z)
	L.lv = 60
	for r in ["m", "k", "a", "f"]:
		for i in {"m": 10, "k": 6, "a": 4, "f": 3}[r]:
			P.aprende(r + str(i + 1))
	for id in ["pmk", "pma", "s1", "s2"]:
		P.aprende(id)
	A.abre()
	await _dorme(1.6)
	await _foto("3_andamento")
	A._toca(A.tela(A._pos.pfk))
	await _dorme(1.2)
	await _foto("4_ponte")
	A._toca(Vector2(A.size.x - 30.0, 17.0))
	_ok(not A.visible and not inv.is_open(), "fechou no X")
	# devolve tudo como estava
	L.lv = lv0
	L.atr = atr0
	_so(guarda.keys())
	P.grava()
	m.feral.set_feral(false)
	print("FIM passivas, erros: ", erros)
	get_tree().quit(1 if erros else 0)
