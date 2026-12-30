extends "res://scripts/salamandratest.gd"
# --menutest=pasta com JOGO=albitest: o resgate da Albi no 2o andar, ela seguindo, lutando, crescendo e mudando de lugar


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	mo = m.monsters
	g = it.gruta
	mo.inv = 1e9
	m.solar.set_mode("day")
	var al = m.albi
	_ok(al != null and not al.tem and not al.visible, "sem Albi no começo")
	m.torre._vista["gruta2_aberta"] = true
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.4)
	g.entra("gruta2")
	await _espera_sala("gruta2")
	await _dorme(0.5)
	var o2: Vector2 = g.o()
	var v := _varre(jin.global_position)
	if OS.get_environment("SO") == "forca":       # pula o encontro
		al.tem = true
		await _vai_para(o2 + Vector2(g.d.salas[26][1], g.d.salas[26][2] + 260), v)
		await _forca(al)
		return
	await _vai_para(o2 + al.LUGAR + Vector2(30, 900), v)
	await _dorme(1.0)
	_ok(al.estado == "surra" and al._maus.size() == 3, "três slimes batem nela (%s)" % al.estado)
	_ok(not g.barra(al.p.x, al.p.y), "ela está em chão livre")
	await _vai_para(al.p + Vector2(20, 200), v)
	await _dorme(0.6)
	for k in 4:
		await _foto("a_surra%d" % k)
		await _dorme(0.35)
	_ok(al._maus.all(func(x): return x.has("surra")), "de longe, continuam batendo")
	jin.global_position = _caminho(v, al.p + Vector2(20, 150))[-1]
	await _dorme(0.4)
	_ok(al._maus.all(func(x): return not x.has("surra")), "quando o Jin chega, largam dela")
	await _dorme(0.8)
	await _foto("b_defende")
	for x in al._maus:
		mo.damage(x, 99999.0, 1, 0, 0, "espada")
	await _dorme(1.0)
	_ok(al.estado in ["espera", "conhece"], "salva (%s)" % al.estado)
	await _foto("c_salva")
	jin.global_position = al.p + Vector2(60, 40)
	await _dorme(1.6)
	await _foto("d_conhece")
	var l := 0.0
	while not al.tem and l < 8.0:
		await _dorme(0.1)
		l += 0.1
	await _dorme(0.8)
	await _foto("e_albi")
	_ok(al.tem and FileAccess.file_exists("user://albi.json"), "virou companheira e ficou salva")
	# segue o Jin
	var ruim := 0
	var longe := 0.0
	var c := _caminho(v, al.p + Vector2(0, 1100))
	c = _caminho(_varre(jin.global_position), o2 + Vector2(g.d.salas[26][1], g.d.salas[26][2] + 260))
	jin.running = true
	for k in mini(60, c.size()):
		hud.stick_vector = (c[k] - jin.global_position).normalized()
		l = 0.0
		while jin.global_position.distance_to(c[k]) > 16.0 and l < 1.2:
			hud.stick_vector = (c[k] - jin.global_position).normalized()
			await _dorme(0.066)
			l += 0.066
			longe = maxf(longe, al.p.distance_to(jin.global_position))
			if g.parede(al.p.x, al.p.y):
				ruim += 1
		if k in [8, 16]:
			await _foto("f_segue%d" % k)
	hud.stick_vector = Vector2.ZERO
	await _dorme(1.5)
	_ok(al.p.distance_to(jin.global_position) < 130.0, "chega junto (%.0f; o mais longe foi %.0f)" % [al.p.distance_to(jin.global_position), longe])
	_ok(ruim == 0, "não atravessa parede (%d)" % ruim)
	# inquieta em volta do Jin
	for x in mo.list.duplicate():
		mo._free_node(x)
		mo.list.erase(x)
	al._mimo = 0.0
	al._roda = 14
	var lados := {}
	var falou := 0
	var ft := 0
	for k in 330:
		await _dorme(0.066)
		var u: Vector2 = al.p - jin.global_position
		lados[int(fposmod(u.angle(), TAU) / (PI / 2.0))] = true
		if not al._fala.is_empty():
			falou += 1
			if ft < 4 and k % 9 == 0:
				ft += 1
				await _foto("f_z_humor%d" % ft)
	_ok(lados.size() == 4, "roda em volta do Jin")
	_ok(falou > 20, "mostra emojis no balão (%d quadros)" % falou)
	await _forca(al)


func _forca(al) -> void:
	var l := 0.0
	var ruins := []                                  # toda peça que pode cair tem nome, texto, valor e volta da mochila salva
	for k in Loot.KEYS:
		for q in ["c", "a", "l"]:
			var it := {"k": k, "q": q}
			if Loot.item_name(it) == "" or Loot.txt(it) == "" or Loot.val(it) < 1 or not Loot._valid(it):
				ruins.append(it)
	await _dorme(0.3)
	_ok(hud._albi_btn.visible, "ícone da Albi no alto")
	hud._albi_btn.pressed.emit()
	await _dorme(0.4)
	await _foto("i_a_icone")
	_ok(ruins.is_empty(), "peças Lendárias: %s, %s, %s %s" % [Loot.item_name({"k": "varinha", "q": "l"}), Loot.item_name({"k": "botas", "q": "l"}), Loot.item_name({"k": "elmo", "q": "l"}), str(ruins)])
	# luta
	for x in mo.list.duplicate():
		mo._free_node(x)
		mo.list.erase(x)
	var a: Dictionary = mo.gelo._poe("ambarraiva", jin.global_position + Vector2(170, 20), "t")
	await _dorme(1.6)
	a.prov = 9.0
	var h0: float = a.hp
	for k in 40:
		await _dorme(0.066)
		if al.estado == "ataca" and al.at > 0.16 and al.at < 0.3:
			await _foto("g_ataca1")
		if not al._brasas.is_empty():
			await _foto("g_ataca2")
			break
	await _dorme(1.0)
	_ok(a.hp < h0, "a brasa dela tira vida (%.1f de %.0f)" % [h0 - a.hp, h0])
	# cresce com o Jin
	var j0: int = m.levels.lv
	al.nivel = 1
	al.xp = 0.0
	m.levels.xp = 0
	for k in 4:                                      # o Jin sobe 4, ela sobe 2
		m.levels.add_xp(m.levels.need(m.levels.lv))
	_ok(m.levels.lv == j0 + 4 and al.nivel == 3, "Jin subiu %d níveis, Albi subiu %d" % [m.levels.lv - j0, al.nivel - 1])
	for k in 60:
		m.levels.add_xp(m.levels.need(m.levels.lv))
		if k in [12, 32, 59]:
			await _dorme(0.8)
			await _foto("h_nivel%02d" % al.nivel)
	_ok(al.nivel == 33 and al.fase()[3] == 5, "cresceu até %s, nível %d" % [al.fase()[1], al.nivel])
	a.hp = a.hpMax
	a.prov = 9.0
	h0 = a.hp
	jin.global_position = Vector2(a.x - 150, a.y)
	for k in 60:
		await _dorme(0.066)
		if al._brasas.size() >= 5:
			await _foto("i_cinco")
			break
	a.hp = a.hpMax
	al._cdt = 0.0
	al._cd = 0.0
	a.x = jin.global_position.x + 330.0
	a.y = jin.global_position.y + 20.0
	a.prov = 9.0
	h0 = a.hp
	var viu := {}
	for k in 120:
		await _dorme(0.066)
		for x in al.get_parent().get_children():
			if is_instance_valid(x) and x.get_script() == al.Tentaculo and not viu.has(x.est) and x.a > (0.12 if x.est != "brota" else 0.2):
				viu[x.est] = true
				await _foto("i_tent_" + x.est)
		if viu.has("volta"):
			break
	_ok(viu.has("mergulha") and viu.has("corre") and viu.has("brota"), "tentáculos entram na terra, correm e brotam %s" % str(viu.keys()))
	_ok(a.hp < h0, "e ferem (%.1f de %.0f)" % [h0 - a.hp, h0])
	# Controle, no nível 45
	for x in mo.list.duplicate():
		mo._free_node(x)
		mo.list.erase(x)
	jin.global_position = g._ninhos[0].p if false else jin.global_position
	var bi := []
	for k in 4:
		var y: Dictionary = mo.gelo._poe("tatu" if k > 1 else "ambarraiva", jin.global_position + Vector2(-190 + 125 * k, 110), "c%d" % k)
		bi.append(y)
	await _dorme(1.5)
	al.nivel = 44
	al._cdc = 0.0
	for y in bi:
		y.prov = 9.0
	await _dorme(0.7)
	_ok(bi.all(func(y): return not y.has("aliada")), "antes do nível 45 não controla")
	al.cresce()
	al._cdc = 0.0
	l = 0.0
	while not bi.any(func(y): return y.has("aliada")) and l < 6.0:
		for y in bi:
			if not y.dead:
				y.prov = 9.0
		await _dorme(0.05)
		l += 0.05
		if al.estado == "controla" and al.at > 0.5 and l < 90.0:
			await _foto("i_x_controla")
	await _dorme(1.2)
	await _foto("i_y_aliadas")
	var ali := bi.filter(func(y): return y.has("aliada"))
	_ok(ali.size() == 2 and ali.all(func(y): return y.t == "ambarraiva"), "duas slimes sob controle (%d)" % ali.size())
	if ali.size() > 0:
		_ok(not mo.damage(ali[0], 5.0, 1, 0, 0, "espada"), "o golpe do Jin não fere a aliada")
	al._cd = 99.0
	al._cdt = 99.0
	var hh := 0.0
	for y in bi:
		if y.t == "tatu":
			hh += y.hp
	await _dorme(7.0)
	await _foto("i_y_briga")
	var h2 := 0.0
	for y in bi:
		if y.t == "tatu" and not y.dead:
			h2 += maxf(0.0, y.hp)
	_ok(h2 < hh, "elas batem nos outros (%.0f para %.0f)" % [hh, h2])
	await _dorme(14.0)
	_ok(bi.all(func(y): return not y.has("aliada")), "depois de 20 segundos acaba")
	# recolhe moedas e itens
	for x in mo.list.duplicate():
		mo._free_node(x)
		mo.list.erase(x)
	var lo = Loot.current
	lo.chao.clear()
	lo.drops.clear()
	var c0: int = lo.moedas
	var b0: int = lo.count()
	lo.derrama(jin.global_position.x + 230.0, jin.global_position.y + 20.0, 60, 8)
	lo.drop({"t": "slime1", "x": jin.global_position.x + 250.0, "y": jin.global_position.y + 50.0}, Loot.KEYS[0])
	await _dorme(1.5)
	await _foto("i_z_busca")
	l = 0.0
	while (not lo.chao.is_empty() or not lo.drops.is_empty()) and l < 9.0:
		await _dorme(0.1)
		l += 0.1
	_ok(lo.moedas > c0 and lo.count() > b0, "buscou %d moedas e %d item em %.1f s" % [lo.moedas - c0, lo.count() - b0, l])
	await _dorme(1.5)
	_ok(al.p.distance_to(jin.global_position) < 140.0, "e voltou para o Jin")
	# muda de lugar
	it.vai("reino", Interior.SALAS.reino[0] + Vector2(8000, 9300), 4)
	await _espera_sala("reino", 30.0)
	await _dorme(2.0)
	_ok(al.visible and al.p.distance_to(jin.global_position) < 200.0, "vai junto para o Reino")
	await _foto("j_reino")
	it.vai("bosque", g.BOCA + Vector2(0, 60), 4)
	await _dorme(6.0)
	_ok(al.visible and al.p.distance_to(jin.global_position) < 200.0, "e para o Bosque")
	await _foto("k_bosque")
	jin.global_position += Vector2(1500, 900)
	await _dorme(2.0)
	_ok(al.p.distance_to(jin.global_position) < 200.0, "se fica longe, brota perto")
	_fim()
