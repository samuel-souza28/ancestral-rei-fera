extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=missaotest4: capítulo 4 (missões 13 a 16): caça por rastros (caranguejo, fungo, onça), peixe valente,
# pesca na Catarata, seis peixes de três espécies, sem levar golpe, a flor do Jardim Escondido e o bilhete do quadro. SO=noite: de noite.


func _vai_bosque(p: Vector2) -> void:
	if m.torre.ativo:
		it.vai("", p, 0)
		await _dorme(2.5)
	jin.global_position = p
	m.torre.sincroniza()
	await _dorme(1.0)


func _segue(id: String, foto := "") -> void:
	var a = ms.ativa(id)
	for k in 60:
		if a.p.has("tr"):
			break
		await _dorme(0.2)
	_ok(a.p.has("tr"), id + ": a trilha de rastros apareceu")
	if not a.p.has("tr"):
		print("  jin ", jin.global_position, " bosque ", ms.caca._bosque(), " zona ", m.monsters.active_zone(), " special ", jin.special, " colina ", m.hill.level, " torre ", m.torre.ativo)
	if not a.p.has("tr"):
		return
	for i in 3:
		var q := Vector2(a.p.tr[i][0], a.p.tr[i][1])
		jin.global_position = q + Vector2(0, 150)
		await _dorme(0.8)
		if i == 0 and foto != "":
			await _foto(foto + "_rastro")
		jin.global_position = q + Vector2(0, 20)
		await _dorme(0.8)
	_ok(int(a.p.get("lido", 0)) == 3, id + ": leu os três rastros (%d)" % int(a.p.get("lido", 0)))
	var fim := Vector2(a.p.tr[3][0], a.p.tr[3][1])
	jin.global_position = fim + Vector2(0, 260)
	await _dorme(2.0)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	ms.zera()
	var noite := OS.get_environment("SO") == "noite"
	m.torre._vista = {"mirante": true, "trilha": true, "reino": true, "loja_guilda": true, "loja_armas": true, "loja": true}
	m.solar.set_mode("night" if noite else "day")
	ms.tem = {"rede": true, "vara": true}
	for q in ["iris", "brena", "rosa", "bento"]:
		for i in 12:
			ms.feitas[q + str(i)] = true
	_ok(ms.aberta("bento12") and ms.aberta("rosa15") and ms.aberta("brena14") and ms.aberta("iris12"), "capítulo 4 aberto para os quatro")
	_ok(ms.icone("rastro_molhado") != null and ms.icone("flor_setecores") != null and ms.icone("truta") != null, "ícones novos carregam")
	# --- caça do Seu Bento: caranguejo gigante
	await _vai_bosque(Vector2(2400, 2900))
	_ok(ms.aceita("bento14"), "aceita a caça do Seu Bento")
	await _segue("bento14", "c1")
	var f = ms.caca._feras.get("bento14")
	_ok(f != null and f.get("marcada", "") == "bento14" and float(f.get("tam", 1.0)) > 1.4, "o caranguejo gigante apareceu, marcado")
	if f != null:
		f.st = "wander"
		jin.global_position = Vector2(f.x, f.y) + Vector2(-60, 190)
		await _dorme(3.0)
		await _foto("c2_fera_marcada")
		m.monsters.damage(f, 9999.0, 0.0, 1.0, 0.0, "espada")
		await _dorme(1.0)
	_ok(ms.pronta(ms.ativa("bento14")), "derrubou a fera: missão pronta")
	ms.entrega("bento14")
	_ok(ms.feitas.has("bento14"), "caça entregue")
	# --- caça da Brena: a onça marcada foge vencida
	_ok(ms.aceita("brena14"), "aceita a caça da Brena")
	await _segue("brena14")
	f = ms.caca._feras.get("brena14")
	_ok(f != null and f.has("onca") and str(f.get("marca", "")) == "brena14", "a onça marcada apareceu (de dia também)")
	if f != null:
		await _dorme(2.5)
		print("  onça alpha ", f.alpha, " st ", f.st, " em ", Vector2(f.x, f.y), " jin ", jin.global_position)
		jin.global_position = Vector2(f.x, f.y) + Vector2(-90, 190)
		await _dorme(0.4)
		await _foto("c3_onca_marcada")
		m.onca.hurt(f, float(f.hpMax) * 0.8, jin.global_position.x, jin.global_position.y, "jin")
		await _dorme(1.0)
	_ok(ms.pronta(ms.ativa("brena14")), "a onça fugiu ferida: missão pronta")
	ms.entrega("brena14")
	await _dorme(6.5)
	_ok(not m.onca.list.any(func(o): return o.has("marca")), "a onça vencida foi embora")
	# --- caça da Rosa e da Íris (fungo e caranguejo dourado)
	ms.feitas.erase("iris11")                       # a caça da Íris (missão 12) estava faltando: agora existe
	for e in [["rosa14", "fungomawcap"], ["iris11", "crab"]]:
		_ok(ms.aceita(e[0]), "aceita " + e[0])
		await _segue(e[0])
		f = ms.caca._feras.get(e[0])
		_ok(f != null and str(f.t) == e[1], e[0] + ": fera " + e[1])
		if f != null:
			m.monsters.damage(f, 9999.0, 0.0, 1.0, 0.0, "espada")
			await _dorme(0.8)
		_ok(ms.pronta(ms.ativa(e[0])), e[0] + ": pronta")
		ms.entrega(e[0])
	# --- sem levar golpe
	_ok(ms.aceita("brena12"), "aceita Pele de pedra")
	hud.vitals.fighting_train = true                # no teste, só o golpe de propósito conta
	await _mata("fungoironcap", 2)
	_ok(ms.conta(ms.ativa("brena12"))[0] == 2, "dois Fungos de Ferro")
	hud.vitals.fighting_train = false
	hud.vitals.hurt(200.0)
	hud.vitals.fighting_train = true
	await _dorme(0.6)
	_ok(ms.conta(ms.ativa("brena12"))[0] == 0, "levou golpe: recomeça")
	await _mata("fungoironcap", 3)
	hud.vitals.fighting_train = false
	_ok(ms.pronta(ms.ativa("brena12")), "três sem golpe")
	ms.entrega("brena12")
	# --- pesca: valente e espécies
	_ok(ms.aceita("bento13"), "aceita Dourado valente")
	_ok(ms.valente("dourado") == 2 and ms.valente("lambari") == 0, "o dourado puxa três vezes")
	ms.larga("bento13")
	_ok(ms.aceita("iris12"), "aceita Banquete da guilda")
	for k in ["lambari", "lambari", "lambari", "lambari", "tilapia"]:
		ms.pescou(k, 20, true)
	_ok(ms.conta(ms.ativa("iris12"))[0] == 5, "cinco peixes, duas espécies: 5/6")
	ms.pescou("lambari", 12, true)
	_ok(ms.conta(ms.ativa("iris12"))[0] == 5, "seis peixes de duas espécies ainda não vale")
	ms.pescou("carpa", 40, true)
	_ok(ms.pronta(ms.ativa("iris12")), "três espécies: pronta")
	ms.entrega("iris12")
	# --- pesca na Catarata
	_ok(ms.aceita("bento15"), "aceita Água de cristal")
	it.vai("catarata", Interior.mundo("catarata", Vector2(560, 1040)), 0)
	await _espera("catarata")
	await _dorme(2.0)
	var ag = null
	for q in [Vector2(560, 1040), Vector2(600, 1010), Vector2(720, 1095), Vector2(900, 1160), Vector2(1100, 1185)]:
		jin.global_position = Interior.mundo("catarata", q)
		for dd in 8:
			jin.dir = dd
			ag = m.captura._ve_agua()
			if ag != null:
				break
		if ag != null:
			break
	_ok(ag != null, "na beira do lago da Catarata dá para pescar")
	var nomes := {}
	for i in 40:
		nomes[m.captura._sorteia().k] = true
	_ok(nomes.has("truta") and not nomes.has("lambari") and not nomes.has("bagre"), "na Catarata só truta e peixe-cristal: %s" % str(nomes.keys()))
	await _dorme(1.0)
	await _foto("c4_pesca_catarata")
	ms.pescou("truta", 30, true)
	ms.pescou("truta", 32, true)
	_ok(ms.pronta(ms.ativa("bento15")), "duas trutas: pronta")
	ms.entrega("bento15")
	# --- a flor do Jardim Escondido
	_ok(ms.aceita("rosa15"), "aceita Sete cores")
	var fl: Vector2 = ms.lugar(ms._m("rosa15").alvo)
	it.vai("jardim", fl + Vector2(0, 120), 0)
	await _espera("jardim")
	await _dorme(2.0)
	await _foto("c5_flor_jardim")
	jin.global_position = fl + Vector2(0, 20)
	await _dorme(0.8)
	_ok(ms.perto() and ms._perto.get("tipo", "") == "achado", "perto da flor, o balão colhe")
	ms.age()
	await _dorme(0.5)
	_ok(ms.pronta(ms.ativa("rosa15")), "flor colhida: pronta")
	# --- diário do capítulo 4
	ms.abre("diario")
	await _dorme(1.2)
	await _foto("c6_diario")
	await _toca_acao("fecha")
	print("FIM missões4 erros ", erros)
	get_tree().quit()
