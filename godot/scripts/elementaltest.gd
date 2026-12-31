extends "res://scripts/salamandratest.gd"
# --menutest=pasta com JOGO=elementaltest: a árvore elemental (trava, dois elementos, textos), o cachecol em cada cor e as chaves da aba Visual


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	mo = m.monsters
	mo.inv = 1e9
	m.solar.set_mode("day")
	var E = load("res://scripts/elemental.gd")
	var inv = hud.inv
	var P: Passivas = Passivas.current
	print("passivas na lista: ", Passivas.LISTA.size())
	inv.abre_elemental()
	await _dorme(1.5)
	var ui = inv.elemental
	_ok(not E.aberta() and ui.visible, "sem as passivas: fechada, mas dá para ver")
	_ok(E.atual.escolhe("fogo") != "", "fechada não deixa escolher")
	await _foto("a_fechada")
	for id in Passivas.LISTA:
		P.tidas[id] = true
	_ok(E.aberta() and Cachecol.cores().is_empty(), "completa: abre, e sem elemento o cachecol é o de sempre")
	await _dorme(1.0)
	await _foto("b_aberta")
	for id in ui._pos:
		for n in [1, 5, 10]:
			var s: String = E.texto(id, n)
			if "{" in s:
				_ok(false, "texto incompleto " + s)
		print("   ", E.dados(id)[0], ": ", E.texto(id, 1), " | ", E.texto(id, 10))
	ui._mostra("fogo1")
	await _dorme(0.4)
	ui._b_aprender.pressed.emit()
	await _dorme(0.7)
	await _foto("c_fogo")
	ui._mostra("raio10")
	ui._b_aprender.pressed.emit()
	await _dorme(2.0)
	await _foto("d_dois")
	_ok(E.atual.escolhidos == ["fogo", "raio"], "dois elementos")
	_ok(E.atual.escolhe("agua") != "" and E.atual.escolhidos.size() == 2, "o terceiro não entra")
	ui._mostra("agua3")
	await _dorme(0.3)
	_ok(ui._b_aprender.disabled, "botão do terceiro desligado")
	ui._mostra("vento10")
	await _dorme(2.0)
	_ok(ui.tela(ui._pos.vento10).x < ui._painel.position.x, "o painel não cobre a esfera")
	await _foto("d_vento")
	var guarda = E.atual
	_ok(E.new().escolhidos == ["fogo", "raio"], "ficou salvo")
	E.atual = guarda
	ui.fecha()
	var L: Loot = Loot.current
	for k in ["cachecolfogo", "ombreiraambar", "luvaambar", "botacristal", "colarnoite", "anelcristal"]:
		L.equip(L.give(k, "l"))
	await _dorme(3.0)
	var ro: Roupa = jin.roupa
	m.hud_node.visible = false
	var cam: Camera2D = jin.get_viewport().get_camera_2d()
	var z0 := cam.zoom

	for c in [[], ["fogo"], ["agua"], ["raio"], ["terra"], ["vento"], ["fogo", "raio"], ["agua", "raio"]]:
		E.atual.escolhidos = c
		for w in 14:
			cam.zoom = z0 * 3.0
			await get_tree().process_frame
		await _foto("e_" + "".join(c))
	m.solar.set_mode("night")
	for c in [["fogo"], ["agua"], ["raio"]]:
		E.atual.escolhidos = c
		for w in 14:
			cam.zoom = z0 * 2.0
			await get_tree().process_frame
		await _foto("f_noite_" + c[0])
	m.solar.set_mode("day")
	E.atual.escolhidos = ["fogo", "raio"]
	m.hud_node.visible = true
	inv.open_atr()
	inv.atr_tab = "visual"
	inv.root.queue_redraw()
	await _dorme(1.0)
	await _foto("g_visual")
	var at0 = m.hud_node.vitals.mx.duplicate()
	for k in ["cachecol", "ombreira", "luvas", "botas", "colar"]:
		_ok(ro._no[k].visible, k + " aparece")
		Loot.troca_visual(k)
		await _dorme(0.2)
		_ok(not ro._no[k].visible and L.veste(Roupa.PECAS[k]), k + " some, mas continua equipado")
		if k == "cachecol":
			_ok(not ro._pontas.visible or ro._pontas._p[0].is_empty(), "as pontas somem junto")
		Loot.troca_visual(k)
		await _dorme(0.2)
		_ok(ro._no[k].visible, k + " volta")
	inv._click("ver_tudo", -1)
	await _dorme(2.0)
	_ok(ro.pecas().is_empty() and m.leao._cristal <= 0.0, "tudo desligado: só o Jin")
	await _foto("h_nada")
	Loot._oculto = null
	_ok(not Loot.mostra("tudo"), "a escolha fica salva")
	_ok(m.hud_node.vitals.mx == at0, "vida e mana não mudam")
	inv.atr_tab = "equip"
	Loot.troca_visual("tudo")
	inv.root.queue_redraw()
	await _dorme(1.0)
	await _foto("i_equip")
	inv.atr_tab = "skills"
	inv.root.queue_redraw()
	await _dorme(0.6)
	await _foto("j_skills")
	inv.abre_arvore()
	await _dorme(1.6)
	await _foto("k_passivas")
	print("FIM erros=", erros)
	get_tree().quit()
