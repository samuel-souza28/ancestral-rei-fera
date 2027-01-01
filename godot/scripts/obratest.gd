extends "res://scripts/camptest.gd"
# JOGO=obratest: as três obras do acampamento (fornalha, bigorna, altar), o ferreiro fantasma e os Núcleos Viscosos da Albi
const Ob := preload("res://scripts/obras.gd")
const Nu := preload("res://scripts/nucleos.gd")


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	mo = m.monsters
	g = it.gruta
	m.solar.set_mode("night" if OS.get_environment("NOITE") == "1" else "day")
	for v in ["acampamento", "mirante", "cabana", "gruta4", "gruta3_chefe"]:
		m.torre._vista[v] = true
	for c in [mo.gelo.tatu, mo.gelo.salamandra, mo.gelo.rei]:
		c._venceu = Time.get_unix_time_from_system()
	var lo: Loot = Loot.current
	# ---- contas
	lo.reset()
	lo.add_to_bag({"k": "elmo", "q": "c"})
	lo.add_to_bag({"k": "botas", "q": "c"})
	lo.add_to_bag({"k": "armadura", "q": "a"})
	lo.add_to_bag({"k": "anelforca", "q": "l"})
	lo.add_to_bag({"k": "gui_brasao", "q": "e"})
	lo.add_to_bag({"k": "varinha", "q": "a"})
	for i in 6:
		lo.add_to_bag({"k": Loot.KEYS[i], "q": "c"})
	lo.set_fav(1, true)
	lo.moedas = 60000
	Ob.le()
	_ok(Ob.derrete(lo, 1) == 0, "peça marcada com M não derrete")
	_ok(Ob.comuns(lo) == 7, "comuns para derreter: %d" % Ob.comuns(lo))
	_ok(Ob.derrete(lo, 0) == 1 and Ob.ess == 1, "derreter dá essência")
	Ob.ess = 900
	for i in [2, 4]:
		var antes: int = 0
		for r in 5:
			var t := 0
			var z = lo.bag[i]
			for x in (Loot.Itens.atr(z.k, int(z.get("m", 0))).values() if Loot.Itens.L.has(z.k) else [Loot.val(z)]):
				t += int(x)
			_ok(t > antes, "%s dá %s" % [Loot.item_name(z), Loot.linha(z)])
			antes = t
			_ok(Ob.fortalece(lo, z), "fortaleceu para %s" % Loot.item_name(z))
		_ok(not Ob.fortalece(lo, lo.bag[i]), "para no +5: %s" % Loot.linha(lo.bag[i]))
	_ok(Ob.proxima(lo.bag[4]) == "" and not Ob.transmuta(lo, lo.bag[4]), "peça de loja não muda de raridade")
	var v5 := Loot.val(lo.bag[2])
	_ok(Ob.transmuta(lo, lo.bag[2]) and lo.bag[2].q == "l" and int(lo.bag[2].m) == 2 and Loot.val(lo.bag[2]) >= v5, "ambarina +5 (%d) vira lendária +2 (%d)" % [v5, Loot.val(lo.bag[2])])
	var b0: int = lo.bonus().FOR
	lo.equip(2)
	_ok(lo.eq.armadura.m == 2 and lo.bonus().FOR - b0 == Loot.val(lo.eq.armadura), "vestida, soma o reforço (+%d)" % (lo.bonus().FOR - b0))
	lo.unequip("armadura")
	_ok(lo.bag.any(func(x): return x != null and x.k == "armadura" and int(x.get("m", 0)) == 2), "ao tirar, o + continua")
	lo.save()
	var j = JSON.parse_string(FileAccess.get_file_as_string("user://mochila.json"))
	_ok(j.any(func(x): return x != null and x.k == "armadura" and int(x.get("m", 0)) == 2) and j.all(func(x): return x == null or Loot._valid(x)), "salvo no arquivo")
	lo.equip(lo.bag.find(lo.bag.filter(func(x): return x != null and x.k == "armadura")[0]))
	# ---- núcleos
	Nu.le()
	var al = m.albi
	al.tem = true
	al.nivel = 6
	al._aparece()
	_ok(Nu.ganha("tatu") and not Nu.ganha("tatu"), "núcleo novo e repetido")
	Nu.ganha("salamandra")
	Nu.ganha("cogumelo")
	_ok(Nu.encaixa("tatu", 1) and Nu.encaixa("salamandra", 1) and not Nu.encaixa("cogumelo", 1), "no nível 1 só cabem 2")
	_ok(Nu.encaixa("cogumelo", 6), "no nível 6 cabe o terceiro")
	_ok(Ob.funde("tatu") and Nu.g.tatu == 2, "dois iguais viram grau 2")
	_ok(al.hab.segura(100) == 92, "carapaça segura 8%%: %d" % al.hab.segura(100))
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.5)
	g.entra("gruta4")
	_ok(await _espera_sala("gruta4"), "4º andar")
	var a = g.campo
	await _leva(a.C + Vector2(0, 180), 2.0)
	_ok(a.forja != null and a.forja.ob.size() == 3, "as três obras montadas")
	await _foto("a_centro")
	for p in [["b_leste", Vector2(470, 200)], ["c_sul", Vector2(-170, 500)], ["d_oeste", Vector2(-470, 250)]]:
		await _leva(a.C + p[1], 1.2)
		await _foto(p[0])
	# volta a pé em cada obra: nunca entra nela
	for n in a.forja.ob:
		var c: Vector2 = a.forja.ob[n].p
		var q: Array = a.forja.ONDE[n]
		for d in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
			_ok(g.barra(c.x + d.x * q[1] * 0.8, c.y - q[2] * 0.35 + d.y * q[2] * 0.7), "%s barra por %s" % [n, d]) if not g.barra(c.x + d.x * q[1] * 0.8, c.y - q[2] * 0.35 + d.y * q[2] * 0.7) else null
	# ---- cada obra: balão, tela, trabalho, volta
	lo.sort_bag()
	for n in ["fornalha", "bigorna", "altar"]:
		var pe := Vector2({"fornalha": -40, "bigorna": -96, "altar": -40}[n], {"fornalha": 62, "bigorna": 56, "altar": 84}[n])
		await _leva(a.forja.ob[n].p + pe, 0.8)
		var qm = it.alguem_perto()
		_ok(qm != null and qm.get("obra", "") == n, "balão na obra %s" % n)
		hud.toca_balao()
		await _dorme(1.2)
		_ok(hud.inv.mode == "obra" and hud.inv.obra.n == n, "tela da %s" % n)
		var u = hud.inv.obra
		if n == "altar":
			for r in 5:
				if Ob.m(lo.eq.armadura) < 5:
					Ob.fortalece(lo, lo.eq.armadura)
			for x in lo.bag:
				if x != null and x.k == "varinha":
					for r in 5:
						Ob.fortalece(lo, x)
		u.clica("v_0")
		await _dorme(0.3)
		await _foto("e_tela_" + n)
		var e0: int = Ob.ess
		if n == "fornalha":
			var quem = u._lista().filter(func(x): return not x[0].get("f", false))
			u.marc.clear()
			u.clica("v_%d" % u._lista().find(quem[0]))
			u.clica("v_%d" % u._lista().find(quem[1]))
			_ok(u.marc.size() == 2, "duas peças marcadas")
			u.clica("v_%d" % u._lista().find(quem[1]))
			_ok(u.marc.size() == 1, "desmarcou uma")
			u.clica("limpa")
			u.clica("todas_c")
			await _dorme(0.3)
			await _foto("e_tela_marcadas")
			var nb: int = lo.count()
			var nm: int = u.marc.size()
			u.clica("derrete")
			_ok(lo.count() == nb, "pede o segundo toque")
			u.clica("derrete")
			_ok(nm > 1 and lo.count() == nb - nm, "derreteu as %d marcadas e só elas" % nm)
		elif n == "bigorna":
			u.clica("bate")
		else:
			u.clica("aba_nucleos")
			u.clica("nuc_tatu")
			await _dorme(0.3)
			await _foto("e_tela_nucleos")
			u.clica("aba_pecas")
			u.clica("muda")
		_ok(hud.inv.mode == "" and a.forja.obra_agora == n, "%s: a tela se fecha e ele trabalha" % n)
		_ok(Ob.ess != e0, "%s: essência %d -> %d" % [n, e0, Ob.ess])
		for k in 5:
			await _dorme(0.40)
			await _foto("f_%s_%d" % [n, k])
		await _dorme(0.5)
		await _foto("g_%s_fim" % n)
		await _dorme(1.6)
		_ok(hud.inv.mode == "obra", "%s: a tela volta com o resultado" % n)
		await _foto("h_%s_volta" % n)
		hud.inv.close()
		await _dorme(3.2)
		_ok(not a.forja.ob[n].homem.visible and a.forja.ob[n].base.modulate.a > 0.9, "%s: apaga e o fantasma some" % n)
	# ---- a Anciã
	var an = a._gente.filter(func(b): return b.n == "ancia")[0]
	_ok(Nu.neva == 0, "sem pedido ainda")
	Ob.derreteu = 0
	for v in 3:
		await _leva(an.p + Vector2(0, 46), 0.4)
		it.conversa()
		await _dorme(0.3)
		_ok(Nu.neva == [1, 1, 2][v], "Anciã: passo %d" % Nu.neva)
		await _foto("i_ancia_%d" % v)
		if v == 1:
			Ob.derreteu = 3
			Ob.bateu = 4
	_ok(Nu.g.has("martelo"), "Núcleo do Martelo")
	await _dorme(3.4)
	await _foto("j_nucleo_salta")
	await _dorme(3.0)
	# ---- tela da Albi
	hud.ensure_inv()
	hud.inv.open_albi(al)
	await _dorme(0.3)
	await _foto("k_albi_hab")
	hud.inv.albi_ui.clica("pag_nuc")
	hud.inv.albi_ui.clica("nuc_cogumelo")
	await _dorme(0.3)
	await _foto("l_albi_nucleos")
	hud.inv.close()
	hud.inv.open_bag()
	await _dorme(0.3)
	await _foto("m_mochila")
	hud.inv.close()
	hud.inv.open_atr()
	await _dorme(0.3)
	await _foto("n_atributos")
	hud.inv.close()
	# ---- veneno na luta
	var alvo = null
	for n in g._ninhos:
		if alvo == null and not n.has("parede"):
			await _leva(n.p + Vector2(0, 90), 2.5)
			for y in mo.list:
				if not y.dead and Vector2(y.x, y.y).distance_to(jin.global_position) < 420.0:
					alvo = y
					break
	if alvo != null:
		var h0: float = alvo.hp
		al.hab._esporos(alvo, 5.0)
		await _dorme(0.9)
		await _foto("o_esporos")
		_ok(alvo.hp < h0, "esporos ferem: %.0f -> %.0f" % [h0, alvo.hp])
	if mo.vitals:
		mo.vitals.v.hp = mo.vitals.mx.hp * 0.4
		var h1: float = mo.vitals.v.hp
		al.hab._nucleos(3.1, mo.vitals)
		_ok(mo.vitals.v.hp > h1, "salamandra cura")
		await _dorme(0.3)
		await _foto("p_cura")
	_fim()
