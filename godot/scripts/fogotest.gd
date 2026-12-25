extends "res://scripts/leaotest.gd"
# --fogotest=pasta: as cinco peças do Dragão Vermelho (cachecol que balança, bônus, conjunto vermelho)


func _anda(d: int, corre: bool, vel: Vector2, s: float, n: String) -> void:
	jin.set_physics_process(false)
	var P: Vector2 = jin.global_position
	var t := 0.0
	var ft := 0
	while t < s:
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		t += dt
		jin.dir = d
		jin.moving = vel != Vector2.ZERO
		jin.running = corre
		jin.run_phase = fmod(t * 1.5, 1.0)
		jin.walk_phase = fmod(t * 1.1, 1.0)
		jin.global_position += vel * dt
		if t > s * (0.55 + 0.4 * ft / 2.0) and ft < 2:
			await _foto("%s_%d" % [n, ft], 100)
			ft += 1
	jin.moving = false
	jin.running = false
	jin.global_position = P
	jin.set_physics_process(true)


func _ready() -> void:
	await _dorme(2.0)
	while not m_pronto():
		await _dorme(0.2)
	jin = m.get_node("YSort/Jin")
	L = m.loot
	v = m.hud_node.vitals
	m.solar.set_mode("night" if OS.get_environment("LUZ") == "night" else "day")
	await _dorme(1.0)
	L.reset()
	_limpa()
	var c0: float = Vitals.custo("garras")
	var f0: float = L.dano("fogo")
	L.do_dragao(jin.global_position.x, jin.global_position.y)
	_ok(Loot.DO_DRAGAO.all(func(k): return L.tem(k)), "as cinco peças na mochila")
	for i in L.bag.size():
		if L.bag[i] != null and L.bag[i].k in Loot.DO_DRAGAO:
			L.equip(i)
	_ok(Loot.DO_DRAGAO.all(func(k): return L.veste(k)), "as cinco peças vestidas")
	L.do_dragao(jin.global_position.x, jin.global_position.y)
	_ok(L.bag.filter(func(b): return b != null and b.k in Loot.DO_DRAGAO).is_empty(), "não duplica")
	_ok(is_equal_approx(L.dano("fogo"), f0 * 1.25), "varinha: fogo x%.2f" % L.dano("fogo"))
	print("  custo do fogo ", c0, " -> ", Vitals.custo("garras"), "  bônus ", L.bonus())
	_ok(Vitals.custo("garras") <= c0 and (c0 == 0.0 or Vitals.custo("garras") < c0), "grimório: mana")
	Engine.time_scale = 0.3
	await _dorme(1.0)
	for d in 8:
		await _anda(d, false, Vector2.ZERO, 1.2, "parado_%d" % d)
	var V := {0: Vector2(0, -1), 2: Vector2(1, 0), 4: Vector2(0, 1), 6: Vector2(-1, 0), 3: Vector2(0.7, 0.7), 7: Vector2(-0.7, -0.7)}
	for d in V:
		await _anda(d, true, V[d] * 190.0, 0.9, "corre_%d" % d)
	for k in ["garras", "punhos"]:
		pass
	Engine.time_scale = 1.0
	L.teste_leao = true
	_ok(L.tema() == 4, "conjunto do dragão: tema %d" % L.tema())
	for k in ["ombreiraambar", "luvaambar", "botacristal", "colarnoite"]:
		L.equip(L.give(k, "l"))
	await _dorme(2.5)
	for d in [4, 5, 2]:
		jin.dir = d
		await _dorme(0.8)
		await _foto("conjunto_%d" % d, 150)
	var inv: InvUi = m.hud_node.inv
	inv.open_bag()
	for k in ["peitoralfogo", "cachecolfogo"]:
		if k == "peitoralfogo":
			L.reset()
			L.do_dragao(jin.global_position.x, jin.global_position.y)
		for i in L.bag.size():
			if L.bag[i] != null and L.bag[i].k == k:
				inv.sel = i
				inv._show_info(i)
		await _dorme(0.8)
		await _foto("mochila_" + k)
	for i in L.bag.size():
		if L.bag[i] != null and L.bag[i].k in Loot.DO_DRAGAO:
			L.equip(i)
	inv._bag_action("tab_go")
	await _dorme(1.0)
	await _foto("atributos")
	inv.close()
	await _dorme(0.5)
	var v = m.hud_node.vitals
	_ok(Loot.IT.cachecolfogo.n == "Labareda do Dragão", "nome novo")
	var gelado := {"t": "slimecristal", "x": jin.global_position.x + 20.0, "y": jin.global_position.y, "lv": 1}
	v.v.hp = v.mx.hp
	_ok(Loot.aquecido(), "a Labareda aquece o Jin")
	m.monsters.inv = 0.0
	m.monsters.hit_player(gelado)
	_ok(jin.frio == 0.0 and Cachecol.calor > 0.0, "gelo não prende com a Labareda (frio %.1f, calor %.1f)" % [jin.frio, Cachecol.calor])
	var lvl: Levels = m.levels
	var mx := {"slimecristal": 0, "slimeambar": 0}                  # a mesma pancada, de gelo e comum, sem contar as esquivas
	var df: Array = L.defesa()
	for k in mx:
		for i in 80:
			mx[k] = maxi(mx[k], lvl.dmg_in(20000.0, {"t": k, "lv": 1}))
	var espera: float = mx.slimeambar * Loot.ANTIGELO * (100.0 + 1.5 * df[0]) / (100.0 + 1.5 * df[1])
	_ok(absf(mx.slimecristal - espera) < 2.5, "gelo fere 30%% menos (%d, comum %d, esperado %.0f)" % [mx.slimecristal, mx.slimeambar, espera])
	L.reset()
	_ok(not Loot.aquecido(), "sem ela, não aquece")
	m.monsters.inv = 0.0
	m.monsters.hit_player(gelado)
	_ok(jin.frio > 0.0, "sem ela, o gelo deixa lento (%.1f)" % jin.frio)
	print("FIM erros=", erros)
	get_tree().quit()


func m_pronto() -> bool:
	m = get_parent()
	return m.hud_node != null and m.hud_node.visible
