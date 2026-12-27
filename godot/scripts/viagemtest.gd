extends "res://scripts/reinotest.gd"
# --viagemtest=pasta: SO=olha fotografa os lugares da placa e dos portais e mede onde se pode pisar.
func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	m.torre._vista = {"mirante": true, "trilha": true, "reino": true}
	m.solar.set_mode("day" if OS.get_environment("LUZ") == "" else OS.get_environment("LUZ"))
	if OS.get_environment("SO") == "olha":
		for q in [["oeste", Vector2(110, 905), Vector2(20, 640)], ["morrinho", Vector2(1262, 797), Vector2(960, 560)], ["reino", Vector2(99242, 11496), Vector2(98940, 11260)]]:
			jin.global_position = q[1]
			m.torre.sincroniza()
			jin._cam.reset_smoothing()
			await _dorme(3.0)
			if q[0] == "reino":
				await _cheia()
			await _foto(q[0])
			print(q[0], " jin ", jin.global_position, " area ", jin.get("area"), " view ", m._view_rect(), " nivel ", m.mountains.level)
			for y in 40:
				var l := ""
				for x in 50:
					var p: Vector2 = q[2] + Vector2(x, y) * 12
					l += "#" if jin._blocked(p.x, p.y) else "."
				print("%5d %s" % [int(q[2].y) + y * 12, l])
		get_tree().quit()
		return
	if OS.get_environment("SO") == "arvore":           # lugares livres para a árvore que saiu do morrinho
		var L := []
		for y in range(700, 2300, 30):
			for x in range(200, 3000, 30):
				var ok := true
				for q in [[0, 0], [70, 0], [-70, 0], [0, 30], [0, -40], [50, 24], [-50, 24], [50, -30], [-50, -30], [110, 10], [-110, 10], [0, 60]]:
					if jin._blocked(x + q[0], y + q[1]) or m.river.zone_at(x + q[0], y + q[1]) <= 5 or m.mountains.code(x + q[0], y + q[1]) != m.mountains.code(300, 960):
						ok = false
						break
				if not ok:
					continue
				var md := 9999.0
				for t in m.world.trees:
					md = minf(md, Vector2((t.x - x), (t.y - y) * 1.35).length())
				for t in m.fruit.get("list") if m.fruit.get("list") else []:
					md = minf(md, Vector2((t.x - x), (t.y - y) * 1.35).length())
				for c in [Torre.PORTAL_MORRINHO, Cidade.PLACA, Vector2(1470, 930), Vector2(60, 905)]:
					if Vector2(x, y).distance_to(c) < 330.0:
						md = 0.0
				if md > 260.0 and Vector2(x, y).distance_to(Torre.PORTAL_MORRINHO) > 760.0:
					L.append([int(Vector2(x, y).distance_to(Vector2(1185, 739))), x, y, int(md), m.river.zone_at(x, y)])
		L.sort()
		print("LUGARES ", L.size(), " ", L.slice(0, 60), " codigo ", m.mountains.code(300, 960), " frutas ", m.fruit.get("list") != null)
		get_tree().quit()
		return
	var to: Torre = m.torre
	# a placa e a estrada do oeste
	jin.global_position = Vector2(330, 960)
	to.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(3.0)
	await _foto("1_placa")
	if OS.get_environment("SO") == "vida":
		for q in [["portal", Vector2(9130, 11560)], ["campo", Vector2(3000, 11200)], ["quintal", Vector2(6250, 9150)], ["castelo", Vector2(7300, 5300)], ["mata", Vector2(1200, 2200)], ["praca", Vector2(8000, 8300)]]:
			jin.global_position = Interior.REINO + q[1]
			to.sincroniza()
			jin._cam.reset_smoothing()
			await _dorme(1.5)
			await _cheia()
			await _dorme(3.0)
			var vi = it.cidade.vida
			var c := {}
			for l in vi.insetos.list:
				c[l.species] = c.get(l.species, 0) + 1
			var t0 := Time.get_ticks_usec()
			for z in 20:
				vi.update(m._view_rect(), 0.0, [])
			var ms := (Time.get_ticks_usec() - t0) / 20000.0
			var cd := 0
			var gr := 0
			for r in vi.mato.rabbits:
				if r.state >= 0:
					cd += 1
					if Geometry2D.is_point_in_polygon(Vector2(r.x, r.y), vi._muro):
						_ok(false, "coelho dentro da muralha")
			for g in vi.grilos.grilos:
				gr += 1 if g.state >= 0 else 0
			print("vida %s: %s aves %d arbustos %d coelhos %d grilos %d capim %d/%d  %.2f ms" % [q[0], c, vi.aves.list.size(), vi.mato.bushes.size(), cd, gr, vi._i, vi.d.tufts.size(), ms])
			await _dorme(0.3)
			await _foto("vida_" + q[0])
			var tt := {}
			for a in vi.aves.list:
				if a.has("tela_t") and (Time.get_ticks_msec() - vi.aves._t0) * 0.001 - float(a.tela_t) < 0.5:
					tt[a.species] = tt.get(a.species, 0) + 1
			print("   aves na tela ", tt)
		jin.global_position = Vector2(700, 960)
		to.sincroniza()
		await _dorme(1.0)
		_ok(it.cidade.vida.mato.bushes.is_empty() and not it.cidade.vida._brilho.visible, "saiu: a vida do Reino some")
		print("FIM vida erros ", erros)
		get_tree().quit()
		return
	if OS.get_environment("SO") == "noite":
		for q in [["arvore", Vector2(m.world.trees[23].x, m.world.trees[23].y + 70)], ["a1", Vector2(2045, 1200)], ["a2", Vector2(980, 1690)], ["a3", Vector2(530, 1080)], ["morrinho", Torre.PORTAL_MORRINHO + Vector2(0, 78)], ["reino", Torre.PORTAL_REINO + Vector2(0, 80)]]:
			jin.global_position = q[1]
			to.sincroniza()
			jin._cam.reset_smoothing()
			await _dorme(2.0)
			if q[0] == "reino":
				await _cheia()
			await _foto("n_" + q[0])
		get_tree().quit()
		return
	for i in m.hud_node.talk.PLACAS.size():
		var pl: Array = m.hud_node.talk.PLACAS[i]
		jin.global_position = pl[0] + Vector2(6, 44)
		to.sincroniza()
		jin._cam.reset_smoothing()
		await _dorme(1.0)
		if it.sala == "reino":
			await _cheia()
		await _dorme(1.0)
		_ok(hud.com_quem() == "placa" and hud.balao, "placa %d: o balão acende (%s)" % [i, hud.com_quem()])
		await _foto("0_placa_%d_antes" % i)
		await _toca(hud._btn.magic.get_global_rect().get_center())      # o dedo no botão
		await _dorme(0.6)
		_ok(hud.talk.open or hud.talk.news_open(), "placa %d: lê" % i)
		await _foto("0_placa_%d" % i)
		if hud.talk.news_open():
			hud.talk.close_news()
		else:
			hud.toca_balao()
			await _dorme(0.3)
			_ok(not hud.talk.open, "placa %d: outro toque fecha" % i)
	jin.global_position = Vector2(700, 960)
	to.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(1.5)
	_ok(not hud.balao, "longe da placa volta o botão de ataque")
	jin.global_position = Vector2(1165, 1230)
	jin._cam.reset_smoothing()
	await _dorme(2.0)
	await _foto("0_arvore")
	jin.global_position = Vector2(110, 915)
	await _dorme(0.5)
	await _foto("1_placa_perto")
	hud.stick_vector = Vector2(-1, 0)
	await _dorme(1.6)
	hud.stick_vector = Vector2.ZERO
	print("x mínimo ", jin.global_position)
	_ok(await _espera("reino"), "andar para oeste leva ao Reino Nobre")
	hud.stick_vector = Vector2(0, 1)
	await _dorme(9.0)
	hud.stick_vector = Vector2.ZERO
	_ok(await _espera(""), "a estrada do sul volta ao Bosque (%s)" % jin.global_position)
	await _dorme(1.0)
	_ok(it._passa.is_empty() and it.sala == "", "não volta sozinho para o reino")
	# todos os portais: morrinho -> reino -> pico -> norte -> morrinho
	var rota := ["morrinho", "reino", "pico", "bosque", "morrinho"]
	jin.global_position = Torre.PORTAL_MORRINHO + Vector2(0, 78)
	m.mountains.level = 0
	m.mountains.level_update()
	jin._cam.reset_smoothing()
	await _dorme(2.5)
	for i in 4:
		var de: Vector2 = Torre.PORTAIS[rota[i]][0]
		await _foto("2_%s_frente" % rota[i])
		_ok(not jin._blocked(jin.global_position.x, jin.global_position.y), rota[i] + ": lugar livre")
		_ok(await _vai(de, 5.0), rota[i] + ": entra no círculo (%s)" % (jin.global_position - de))
		var lim := 4.0
		while to._escolha == null and lim > 0.0:
			await _dorme(0.1)
			lim -= 0.1
		_ok(to._escolha != null, rota[i] + ": abre a escolha")
		if to._escolha == null:
			continue
		await _dorme(0.8)
		await _foto("3_%s_escolha" % rota[i])
		if i == 0:                                 # desistir, sair e voltar
			await _toca(to._escolha.ficar().get_center())
			await _dorme(0.8)
			_ok(to._escolha == null and not jin.special and hud.visible, "Ficar: fecha e o Jin anda")
			await _dorme(1.5)
			_ok(to._escolha == null, "não abre de novo sem sair do círculo")
			await _vai(de + Vector2(0, 74), 4.0)
			await _vai(de, 4.0)
			await _dorme(1.8)
			_ok(to._escolha != null, "saiu e voltou: abre")
		var n := 0
		for d in to._escolha.destinos:
			if d[0] == rota[i + 1]:
				break
			n += 1
		await _toca(to._escolha.lugar(n))
		await _dorme(1.0)
		lim = 25.0
		while lim > 0.0 and (not to._viagem.is_empty() or to._cine >= 0.0):
			if to._cine > 2.0:
				to._toque()
			await _dorme(0.1)
			lim -= 0.1
		await _dorme(0.8)
		var pa: Vector2 = Torre.PORTAIS[rota[i + 1]][0]
		_ok(jin.global_position.distance_to(pa) < 30.0 and to._portal_aqui(rota[i + 1]) and not jin.special and hud.visible, "chegou: %s (%s) sala '%s'" % [rota[i + 1], jin.global_position - pa, it.sala])
		await _foto("4_%s_chegou" % rota[i + 1])
		await _vai(pa + Vector2(0, 78), 4.0)
		await _dorme(1.0)
	print("FIM viagem erros ", erros)
	get_tree().quit()


func _toca(p: Vector2) -> void:
	for a in [true, false]:
		var e := InputEventScreenTouch.new()
		e.pressed = a
		e.position = get_tree().root.get_screen_transform() * p
		Input.parse_input_event(e)
		await _dorme(0.15)
