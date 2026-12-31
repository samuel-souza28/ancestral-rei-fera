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
	if OS.get_environment("SO") in ["forca", "hab", "tent", "sobra"]:       # pula o encontro
		al.tem = true
		await _vai_para(o2 + Vector2(g.d.salas[26][1], g.d.salas[26][2] + 260), v)
		if OS.get_environment("SO") == "sobra":
			await _sobra(al)
			return
		if OS.get_environment("SO") == "tent":
			await _filme(al)
			return
		if OS.get_environment("SO") == "hab":
			await _habil(al)
			return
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
	hud._albi_btn.pressed.emit()
	await _dorme(0.2)
	_ok(hud.inv.mode == "", "o ícone abre e fecha a tela dela")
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
	m.levels.lv = 40
	var j0: int = m.levels.lv
	al.nivel = 40
	al.xp = 0.0
	m.levels.xp = 0
	for k in 4:                                      # o Jin sobe 4, ela sobe 2
		m.levels.add_xp(m.levels.need(m.levels.lv))
	_ok(m.levels.lv == j0 + 4 and al.nivel == 42, "lado a lado: Jin subiu %d níveis, Albi subiu %d" % [m.levels.lv - j0, al.nivel - 40])
	m.levels.lv = 1
	m.levels.xp = 0
	al.nivel = 1
	al.xp = 0.0
	for k in 60:
		m.levels.add_xp(m.levels.need(m.levels.lv))
		if k in [12, 32, 59]:
			await _dorme(0.8)
			await _foto("h_nivel%02d" % al.nivel)
	_ok(al.nivel >= 33 and al.fase()[3] == 5, "cresceu até %s, nível %d" % [al.fase()[1], al.nivel])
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
	al.nivel = 44
	al.hab.cd.chuva = 99.0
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


func _limpa_mobs() -> void:
	for x in mo.list.duplicate():
		mo._free_node(x)
		mo.list.erase(x)


func _mob(d: Vector2) -> Dictionary:
	var a: Dictionary = mo.gelo._poe("ambarraiva", jin.global_position + d, "t")
	await _dorme(1.4)
	a.prov = 9.0
	a.hpMax = 1e7
	a.hp = 1e7
	return a


func _habil(al) -> void:
	var h = al.hab
	var L = m.levels
	# experiência: Jin 89, ela no começo
	L.lv = 89
	L.xp = 0
	al.nivel = 4
	al.xp = 0.0
	var tot := 0
	var conta := ""
	while al.nivel < 80 and tot < 4000000:
		var j: int = L.lv
		al.ganha_xp(2000)
		tot += 2000
		if al.nivel in [20, 45, 60, 70, 79] and not conta.contains("%d:" % al.nivel):
			conta += " nível %d: %d monstros;" % [al.nivel, tot / 2000]
	print("ALCANÇA", conta)
	_ok(al.nivel >= 78 and tot < 1500000, "ela alcança o Jin 89 (%d com %d de experiência)" % [al.nivel, tot])
	L._recalc()
	# telas
	al.nivel = 24
	h.g = {}
	_ok(h.pontos() == 23, "um ponto por nível")
	hud._albi_btn.pressed.emit()
	await _dorme(0.5)
	await _foto("a_tela_nova")
	_ok(not h.aprende("chuva"), "a quarta começa trancada")
	hud.inv.albi_ui.clica("hab_gota2")
	for k in 3:
		hud.inv.albi_ui.clica("aprende")
	hud.inv.albi_ui.clica("hab_explode")
	for k in 4:
		hud.inv.albi_ui.clica("aprende")
	hud.inv.albi_ui.clica("hab_tent")
	hud.inv.albi_ui.clica("aprende")
	hud.inv.albi_ui.clica("hab_cura")
	for k in 3:
		hud.inv.albi_ui.clica("aprende")
	hud.inv.albi_ui.clica("aprende")
	await _dorme(0.25)
	await _foto("b_tela_meio")
	_ok(h.grau("gota2") == 3 and h.grau("explode") == 4 and h.grau("tent") == 1 and h.grau("cura") == 4 and h.pontos() == 23 - 13, "gasta certo (sobram %d)" % h.pontos())
	hud.inv.albi_ui.clica("hab_casulo")
	await _dorme(0.8)
	await _foto("c_tela_trancada")
	al.nivel = 91
	for k in h.LISTA:
		h.g[k] = 5
	_ok(h.pontos() == 0, "com 91 níveis dá para tudo")
	hud.inv.albi_ui.clica("hab_mais3")
	await _dorme(0.4)
	await _foto("d_tela_cheia")
	hud.inv.close()
	hud.inv.atr_tab = "skills"
	hud.inv.open_atr()
	L.skl.pts = 43
	for k in 14:
		L.skill_up("garras")
	hud.inv.root.queue_redraw()
	await _dorme(0.4)
	await _foto("e_jin")
	_ok(Levels.teto_hab(1) == 10 and Levels.teto_hab(30) == 20 and Levels.teto_hab(89) == 30 and Levels.teto_hab(90) == 40, "teto das habilidades do Jin: 10, 20, 30, 40")
	for k in 60:
		L.skill_up("garras")
	_ok(L.skill_lv("garras") == 30, "Garras no 30: dano +%d%%, recarga %d%% menor" % [roundi((L.dmg_mul("garras") - 1) * 100), roundi((1 - L.cd_mul("garras")) * 100)])
	hud.inv.close()
	# cada habilidade
	_limpa_mobs()
	var vt = mo.vitals
	vt.v.hp = vt.mx.hp * 0.3
	h.cd.cura = 0.0
	await _dorme(0.2)
	for q in 6:
		await _foto("f_cura%d" % q)
		await _dorme(0.066)
	_ok(vt.v.hp > vt.mx.hp * 0.45, "Cura: %d de %d" % [vt.v.hp, vt.mx.hp])
	vt.v.hp = vt.mx.hp
	var a: Dictionary = await _mob(Vector2(170, 20))
	if h.geleia <= 0.0:
		h.cd.escudo = 0.0
	await _dorme(0.4)
	h.cd.escudo = 99.0
	await _foto("g_escudo")
	_ok(h.geleia > 0.0, "Escudo de Geleia segura %d" % h.geleia)
	var antes: float = vt.v.hp
	vt.hurt(200.0, a)
	await _dorme(0.1)
	await _foto("g_escudo_golpe")
	_ok(h.geleia < 100.0 and vt.v.hp >= antes - 220.0, "o golpe bate no escudo (sobra %d, vida %d)" % [h.geleia, vt.v.hp])
	h.geleia = 0.0
	h.cd.escudo = 99.0
	h.cd.chuva = 0.0
	a.prov = 9.0
	var h0: float = a.hp
	await _dorme(0.35)
	await _foto("h_chuva1")
	await _dorme(0.35)
	await _foto("h_chuva2")
	await _dorme(1.6)
	_ok(a.hp < h0 and h._gotas.is_empty(), "Chuva tira vida (%d)" % (h0 - a.hp))
	var b: Dictionary = await _mob(Vector2(200, 50))
	a.prov = 9.0
	b.prov = 9.0
	var duplas := 0
	var viu_g := false
	var viu_t := {}
	for k in 260:
		await _dorme(0.066)
		a.prov = 9.0
		b.prov = 9.0
		if al.estado == "ataca" and al._fez == 3 and al.at < 0.6:
			duplas += 1
			if duplas == 1:
				await _foto("i_dupla")
		if float(a.get("gosma_ate", -1)) > mo.time or float(b.get("gosma_ate", -1)) > mo.time:
			viu_g = true
		var n: int = al.get_parent().get_children().filter(func(x): return is_instance_valid(x) and x.get_script() == al.Tentaculo).size()
		viu_t[n] = true
		if n >= 6 and not viu_t.has("f") and al.get_parent().get_children().any(func(x): return is_instance_valid(x) and x.get_script() == al.Tentaculo and x.est == "brota" and x.a > 0.2):
			viu_t["f"] = true
			for q in 9:
				await _foto("i_tent%d" % q)
				await _dorme(0.066)
	_ok(duplas > 0, "Gota Dupla saiu %d" % duplas)
	_ok(viu_g, "a gosma gruda")
	_ok(viu_t.has(6), "tentáculos: %s" % str(viu_t.keys()))
	var x0: float = a.x
	a.gosma = 0.5
	a.gosma_ate = mo.time + 5.0
	mo.move(a, 4.0, 0.0)
	_ok(absf(a.x - x0) < 3.0, "lento: andou %.1f de 4" % (a.x - x0))
	# Controle Maior
	_limpa_mobs()
	for k in 5:
		var c: Dictionary = mo.gelo._poe("ambarraiva", jin.global_position + Vector2.from_angle(k * 1.25) * 170.0, "t")
		c.hpMax = 1e6
		c.hp = 1e6
	await _dorme(1.4)
	for x in mo.list:
		x.prov = 9.0
	al._cdc = 0.0
	al._cd = 9.0
	for k in 60:
		await _dorme(0.066)
		if mo.list.filter(func(x): return x.has("aliada")).size() == 3:
			break
	await _dorme(0.4)
	await _foto("j_controle3")
	_ok(mo.list.filter(func(x): return x.has("aliada")).size() == 3, "Controle Maior domina 3 por %d s" % h.dura())
	_limpa_mobs()
	# companheira
	await _dorme(0.6)
	var lo: Loot = Loot.current
	var mo0: int = lo.moedas
	lo.derrama(al.p.x + 150, al.p.y, 60, 5)
	await _dorme(3.5)
	_ok(lo.moedas > mo0, "Ímã e busca: +%d moedas" % (lo.moedas - mo0))
	_ok(is_equal_approx(h.moedas(), 0.25), "Mais Moedas: 25%")
	h.cd.faro = 0.0
	mo0 = lo.moedas
	hud.stick_vector = Vector2(0.5, 0.0)
	for k in 60:
		await _dorme(0.066)
		if k == 25:
			hud.stick_vector = Vector2(-0.5, 0.0)
		if h._cava > 0.0:
			break
	await _dorme(0.3)
	await _foto("k_faro1")
	hud.stick_vector = Vector2.ZERO
	await _dorme(0.9)
	await _foto("k_faro2")
	await _dorme(2.5)
	_ok(lo.moedas > mo0, "Faro: +%d moedas" % (lo.moedas - mo0))
	h.casulo_em = 0.0
	vt.v.hp = 0.0
	await _dorme(0.35)
	for q in 12:
		await _foto("l_casulo%02d" % q)
		await _dorme(0.066)
	_ok(vt.v.hp > vt.mx.hp * 0.4 and not jin.special, "Casulo levanta o Jin com %d" % vt.v.hp)
	h.refaz()
	_ok(h.pontos() == 90, "refazer devolve os pontos")
	_fim()


func _filme(al) -> void:
	var h = al.hab
	al.nivel = 91
	m.levels.lv = 89
	for k in OS.get_environment("QUAIS").split(","):
		if k != "":
			h.g[k] = 5
	_limpa_mobs()
	jin.global_position += Vector2(-110, 60)
	jin._cam.reset_smoothing()
	var a: Dictionary = await _mob(Vector2(-190, -20))
	var c := Vector2(a.x, a.y)
	al._cdc = 999.0
	h.cd.chuva = 99.0 if OS.get_environment("CHUVA") == "" else 0.0
	h.cd.escudo = 99.0
	al._cdt = 0.0
	al._cd = 0.0
	for k in int(OS.get_environment("N")):
		a.x = c.x
		a.y = c.y
		a.prov = 9.0
		await _foto("f%02d" % k)
	_fim()


# nada de efeito esquecido no chão, e a árvore andando sem tremer
func _sobra(al) -> void:
	_limpa_mobs()
	var vf: Vfx = Vfx.current
	await _dorme(3.0)
	var antes := vf.list.size()
	al.hab._anel(al.p, 1.5)
	vf.spawn("lightRing", al.p.x, al.p.y, 0, {"sc": 1.5, "layer": "ground"})
	vf.spawn("targetMark", al.p.x + 60, al.p.y, 0, {"layer": "ground"})
	vf.spawn("powerAura", al.p.x - 60, al.p.y, 0, {"layer": "sorted", "delay": 0.3})
	var a: Dictionary = mo.gelo._poe("ambarraiva", jin.global_position + Vector2(230, 10), "t")
	await _dorme(1.4)
	var marcas := 0
	for k in 160:
		a.prov = 9.0
		a.hp = a.hpMax
		await _dorme(0.05)
		if vf.list.any(func(e): return e.k == "targetMark"):
			marcas += 1
		if marcas == 6:
			await _foto("a_mira")
	_ok(marcas > 0, "a mira aparece no pulo (%d)" % marcas)
	_limpa_mobs()
	await _dorme(2.5)
	_ok(not vf.list.any(func(e): return vf.meta[e.k].loop), "nenhum raio nem mira esquecido (%s)" % str(vf.list.map(func(e): return e.k)))
	await _foto("b_limpo")
	var P = Passivas.current
	m.levels.lv = 99
	for id in Passivas.LISTA:
		P.tidas[id] = true
	hud.inv.open_atr()
	hud.inv._atr_action("arvore")
	var A = hud.inv.arvore
	await _dorme(1.6)
	await _foto("c_arvore")
	A._toca(A.tela(A._pos["f10"]))
	var pior := 0.0
	for k in 30:
		await get_tree().process_frame
		for id in A._molduras:
			var q = A._molduras[id]
			var meio: Vector2 = q.get_global_transform() * (Vector2(2, 2))
			pior = maxf(pior, meio.distance_to(A.tela(A._pos.get(id, Vector2.ZERO))))
	_ok(pior < 0.05, "a moldura anda colada no ícone (erro %.3f)" % pior)
	await _dorme(1.0)
	await _foto("d_arvore_perto")
	var c0: Vector2 = A.cam
	await _dorme(0.5)
	_ok(A.cam == c0, "parada de vez")
	_fim()
