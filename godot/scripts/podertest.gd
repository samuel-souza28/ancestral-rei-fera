extends "res://scripts/salamandratest.gd"
# --menutest=pasta com JOGO=podertest: pontos, níveis, troca com o Júpiter, elemento dos monstros e cada poder sempre ligado, medido


func _bicho(t: String, d: Vector2, cor := "") -> Dictionary:
	var x: Dictionary = mo.spawn(t, jin.global_position.x + d.x, jin.global_position.y + d.y, cor)
	x.hp = 9999.0
	x.hpMax = 9999.0
	return x


func _limpa() -> void:
	for x in mo.list:
		x.dead = true
		x.deadT = 99.0
		x.node.visible = false
	await _dorme(0.2)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	mo = m.monsters
	mo.inv = 1e9
	m.solar.set_mode("day")
	var P: Passivas = Passivas.current
	var pod = P.el
	var el = pod.el
	var E = load("res://scripts/elemental.gd")
	var PO = load("res://scripts/poderes.gd")
	var L: Levels = m.levels
	L.lv = 89
	L.atr.pts = 10
	for id in Passivas.LISTA:
		P.tidas[id] = true
	_ok(P.pontos() == 29, "nível 89 com as 50: 29 pontos (%d)" % P.pontos())
	el.escolhe("agua")
	el.escolhe("raio")
	_ok(el.falta("raio5") != "", "ordem: " + el.falta("raio5"))
	_ok(el.falta("agua1") != "", "agua1: " + el.falta("agua1"))
	var hp0: float = L.maxes().hp
	for i in 10:
		el.aprende("agua0")
	_ok(el.nivel("agua0") == 10 and P.pontos() == 19 and not el.aprende("agua0"), "Gota da Vida no 10, sobram %d" % P.pontos())
	_ok(L.maxes().hp > hp0 * 1.18 and m.hud_node.vitals.mx.hp == L.maxes().hp, "vida %d -> %d" % [hp0, L.maxes().hp])
	# troca
	_ok(el.troca_pontos(true) and P.pontos() == 18 and int(L.atr.pts) == 13, "1 passiva vira 3 atributos")
	_ok(el.troca_pontos(false) and P.pontos() == 19 and int(L.atr.pts) == 10, "e volta")
	el.escolhe("agua")
	_ok(P.pontos() == 29 and absf(L.maxes().hp - hp0) < 1.0, "deixar o elemento devolve os pontos")
	# fraquezas
	_ok(PO.fraqueza("vento", "fogo") == 1.5 and PO.fraqueza("agua", "fogo") == 1.0 and PO.fraqueza("vento", "garras") == 1.0, "fogo vence vento")
	await _limpa()
	var tipos := {}
	for k in Monsters.MON_T:
		tipos[k] = PO.do_monstro({"t": k, "color": "red"})
	print("   elementos: ", tipos)
	var a := _bicho("slime1", Vector2(140, 0))
	var b := _bicho("morcego", Vector2(-160, 0))
	var h1: float = a.hp
	var h2: float = b.hp
	mo.damage(a, 10.0, 1, 0, 0, "esfera")
	mo.damage(b, 10.0, 1, 0, 0, "esfera")
	_ok(absf((h2 - b.hp) / (h1 - a.hp) - 1.5) < 0.05, "morcego sofre 1,5x do fogo (%.2f)" % ((h2 - b.hp) / (h1 - a.hp)))
	await _dorme(0.3)
	await _foto("a_selos")
	# raio
	el.n = {"raio0": 10, "raio5": 5, "raio6": 5, "raio8": 5, "raio9": 5}
	seed(3)
	h2 = b.hp
	for i in 12:
		mo.damage(a, 1.0, 1, 0, 0, "garras")
		await _dorme(0.07)
		if i in [2, 5, 8]:
			await _foto("b_raio%d" % i)
	_ok(b.hp < h2, "Faísca pulou para o outro (%.1f)" % (h2 - b.hp))
	_ok(a.has("tonto_ate"), "Punho Trovejante atordoou")
	h1 = a.hp
	for i in 8:                                  # o Jin pode esquivar: aí não há choque
		if a.hp < h1 or m.hud_node.vitals.hurt(30.0, a) > 0:
			break
	await _foto("c_choque")
	_ok(a.hp < h1, "Armadura Elétrica devolveu %.2f" % (h1 - a.hp))
	_ok(absf(pod.critico() - 0.06) < 0.001, "crítico +6%")
	# fogo
	await _limpa()
	el.escolhidos = ["fogo", "terra"]
	el.n = {"fogo0": 5, "fogo5": 10, "fogo7": 5, "fogo9": 5}
	a = _bicho("slime1", Vector2(20, 6))
	h1 = a.hp
	await _dorme(1.6)
	await _foto("d_manto")
	_ok(a.hp < h1, "Manto em Chamas queima quem encosta (%.2f)" % (h1 - a.hp))
	_ok(pod.defende() < 0.90 and pod.vida_volta() > 1.4 and pod.dano("fogo") > 1.15, "manto, pena e sol")
	a.x += 200.0
	a["brasa"] = 0.0
	a.erase("el_q")
	await _dorme(0.3)
	h1 = a.hp
	mo.damage(a, 0.01, 1, 0, 0, "garras")
	await _dorme(3.4)
	_ok(h1 - a.hp > 0.5, "Brasa Viva tirou %.2f em 3 s (golpe de 100%% = %.2f)" % [h1 - a.hp, pod.forca(100, "agua")])
	# terra
	el.n = {"terra0": 10, "terra7": 10, "terra9": 1}
	pod.broto = 99.0
	m.hud_node.vitals.v.hp = 50.0
	a.x = jin.global_position.x + 90.0
	var nasceu := false
	for i in 6:
		await _dorme(0.35)
		nasceu = nasceu or not pod._brotos.is_empty()
		await _foto("e_broto%d" % i)
	_ok(nasceu, "nasceu um broto")
	_ok(m.hud_node.vitals.v.hp > 85.0, "o broto curou (%d)" % m.hud_node.vitals.v.hp)
	_ok(pod.defende() < 0.80, "casco: recebe %.2f" % pod.defende())
	# agua: escudo
	el.escolhidos = ["agua", "vento"]
	el.n = {"agua7": 10, "vento0": 10, "vento4": 10, "vento6": 10}
	pod.gelo_em = 0.0
	await _dorme(0.4)
	await _foto("f_escudo")
	var vh: float = m.hud_node.vitals.v.hp
	mo.inv = 0.0
	m.hud_node.vitals.hurt(400.0, a)
	await _dorme(0.12)
	await _foto("g_quebra")
	_ok(m.hud_node.vitals.v.hp >= vh - 0.01 and pod.gelo_em > 15.0, "o gelo segurou o golpe (volta em %.0f s)" % pod.gelo_em)
	for i in 8:
		m.hud_node.vitals.hurt(100.0, null)
	_ok(m.hud_node.vitals.v.hp < vh, "o segundo golpe passa")
	mo.inv = 1e9
	_ok(P.passo() > 1.15 and pod.recarga() < 0.88 and pod.pulo() > 1.14, "vento: passo, recarga e pulo")
	# telas
	el.escolhidos = ["agua", "raio"]
	el.n = {"agua0": 10, "raio0": 3}
	hud.inv.abre_elemental()
	var ui = hud.inv.elemental
	ui._mostra("raio0")
	await _dorme(1.6)
	await _foto("h_nivel")
	ui._mostra("raio1")
	await _dorme(1.0)
	await _foto("i_breve")
	ui.fecha()
	jin.global_position = m.jupiter.global_position + Vector2(60, 40)
	await _dorme(1.0)
	hud.talk.start()
	await _dorme(0.6)
	await _foto("j_fala")
	_ok(hud.talk._troca.visible, "o Júpiter oferece a troca")
	hud.talk._troca.pressed.emit()
	await _dorme(1.5)
	await _foto("k_troca")
	_ok(ui._caixa.visible, "a troca abre")
	var pt := P.pontos()
	ui._c_b[0].pressed.emit()
	_ok(P.pontos() == pt - 1, "o botão troca")
	ui.fecha()
	P.devolve()
	_ok(el.n.is_empty() and P.pontos() == 88 and not E.aberta(), "devolver as passivas fecha a árvore e devolve tudo (%d)" % P.pontos())
	print("FIM erros=", erros)
	get_tree().quit()
