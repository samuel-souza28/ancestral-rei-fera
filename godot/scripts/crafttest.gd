extends "res://scripts/minatest.gd"
# JOGO=crafttest: a tela Criar e a Albi fazendo item no ritmo (perfeito, sem tocar, e interrompida)
const Cr := preload("res://scripts/craft.gd")


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	mo = m.monsters
	g = it.gruta
	m.solar.set_mode("day")
	var al = m.albi
	al.tem = true
	al.nivel = 12
	al._aparece()
	var lo: Loot = Loot.current
	lo.reset()
	for k in ["pedra", "carvao", "cobre", "ferro", "ambar", "prata", "ouro"]:
		Mi.soma(k, 30)
	for y in mo.list.duplicate():
		y.dead = true
	await _dorme(1.5)
	hud.ensure_inv()
	hud.inv.open_albi(al)
	await _dorme(0.3)
	await _foto("a_hab")
	hud.inv.albi_ui.clica("pag_nuc")
	await _dorme(0.3)
	await _foto("a_nuc")
	hud.inv.albi_ui.clica("pag_cria")
	hud.inv.albi_ui.clica("rec_6")
	await _dorme(0.3)
	await _foto("a_cria")
	for R in Cr.LISTA:
		_ok(Loot.IT.has(R.k) or R.k == "essencia", "receita %s" % Cr.nome(R))
		_ok(Cr.icone(lo, R) != null, "ícone %s" % R.k) if Cr.icone(lo, R) == null else null
	var tinha := Mi.qtd("cobre")
	hud.inv.albi_ui.clica("cria")
	_ok(al.craft.ocupada() and hud.inv.mode == "", "começou e a tela fechou")
	_ok(Mi.qtd("cobre") == tinha - 6, "gastou os minérios")
	var f := 0
	var ini := Time.get_ticks_msec()
	while al.craft.ocupada() and Time.get_ticks_msec() - ini < 200000:
		await get_tree().process_frame
		if al.craft.passo == "bate" and not al.craft._foi and al.craft._raio() <= al.craft.ALVO + 4.0:
			al.craft.toca()
		if f % 3 == 0:
			await _foto("b_%03d_%s" % [f, al.craft.passo])
		f += 1
	print("   pontos ", al.craft.pontos)
	_ok(al.craft.pontos >= 5, "toques no tempo certo dão pontos")
	_ok(lo.bag.any(func(x): return x != null and x.k == "elmo" and x.q != "c"), "elmo bom na mochila: %s" % [lo.bag.filter(func(x): return x != null)])
	await _dorme(0.6)
	_ok(al._spr.visible and al._spr.self_modulate.a > 0.99 and al.estado != "craft", "Albi volta ao normal")
	# sem tocar nenhuma vez: sai o comum, e não trava
	_ok(al.craft.comeca(Cr.LISTA[7]), "segunda receita")
	ini = Time.get_ticks_msec()
	while al.craft.ocupada() and Time.get_ticks_msec() - ini < 200000:
		await get_tree().process_frame
	_ok(lo.bag.any(func(x): return x != null and x.k == "botas" and x.q == "c"), "sem ritmo sai a comum")
	# interrompida: o item sai do mesmo jeito
	_ok(al.craft.comeca(Cr.LISTA[4]), "terceira")
	await _dorme(1.2)
	var Ob = load("res://scripts/obras.gd")
	Ob.le()
	var e0: int = Ob.ess
	al.craft.larga()
	_ok(Ob.ess == e0 + 6 and not al.craft.ocupada(), "interrompida entrega o item")
	await _dorme(0.5)
	_fim()
