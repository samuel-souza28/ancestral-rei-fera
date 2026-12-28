extends "res://scripts/missaotest4.gd"
# --menutest=pasta com JOGO=missaotest6: as 20 missões da Zaira e o carimbo da entrega. SO=noite: de noite.


func _entrega(id: String) -> void:
	_ok(ms.pronta(ms.ativa(id)), id + ": pronta")
	ms.entrega(id)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	ms.zera()
	m.solar.set_mode("night" if OS.get_environment("SO") == "noite" else "day")
	m.torre._vista = {"mirante": true, "trilha": true, "reino": true, "loja_guilda": true, "loja_armas": true, "loja": true}
	ms.tem = {"rede": true, "vara": true}
	_ok(ms.d.quem.has("zaira") and ms.d.quem.zaira.m.size() == 20, "a Zaira tem 20 missões")
	var faltam := true
	for z in ms.d.quem.zaira.m:
		faltam = faltam and ms.icone(str(z.ic)) != null
	_ok(faltam, "todos os ícones da Zaira carregam")
	_ok(ms.aberta("zaira0") and not ms.aberta("zaira4"), "começa pelo capítulo 1")
	for i in [0, 2, 4, 5, 6, 8, 11, 13, 16, 17]:
		ms.feitas["zaira" + str(i)] = true
	# poço do oeste
	_ok(ms.aceita("zaira1"), "aceita Água do poço")
	var po: Vector2 = ms.lugar(ms._m("zaira1").alvo)
	it.vai("reino", po + Vector2(0, 140), 0)
	await _espera("reino")
	await _dorme(2.0)
	jin.global_position = po + Vector2(0, 40)
	await _dorme(0.8)
	await _foto("z1_poco")
	_ok(ms.perto() and ms._perto.get("tipo", "") == "achado", "no poço, o balão enche o frasco")
	ms.age()
	await _entrega("zaira1")
	# avental com o Fausto
	_ok(ms.aceita("zaira3"), "aceita Primeira explosão")
	_ok(ms.assunto("fausto").get("tipo", "") == "recado", "o Fausto tem o recado")
	await _recado("zaira3", "fausto")
	await _entrega("zaira3")
	# a poção de corrida
	_ok(ms.aceita("zaira7"), "aceita Cobaia educada")
	await _dorme(0.3)
	_ok(Pocoes.current != null and Pocoes.current.vigor > 0.0, "bebeu a poção: corre mais")
	_ok(ms.resta(ms.ativa("zaira7")) > 0.0, "o tempo corre")
	jin.global_position = ms.lugar(ms._m("zaira7").alvo) + Vector2(0, 30)
	await _dorme(0.8)
	_ok(ms.perto() and ms._perto.get("tipo", "") == "achado", "chegou ao portão a tempo")
	ms.age()
	await _entrega("zaira7")
	# bolsas que estouram
	_ok(ms.aceita("zaira9"), "aceita Nuvem perigosa")
	ms.itens["bolsa"] = 2
	await _dorme(0.3)
	hud.vitals.hurt(200.0)
	await _dorme(0.4)
	_ok(int(ms.itens.get("bolsa", 0)) == 0, "levou golpe: as bolsas estouraram")
	ms.itens["bolsa"] = 3
	await _entrega("zaira9")
	# página do Júpiter
	_ok(ms.aceita("zaira10"), "aceita O livro do mestre")
	_ok(ms.fala_jupiter(), "o Júpiter entrega a página")
	_ok(not ms.fala_jupiter(), "só uma vez")
	await _entrega("zaira10")
	# esporos só de noite
	_ok(ms.aceita("zaira12"), "aceita Lua cheia de sombras")
	Rotina.teste = 10.0
	await _dorme(0.2)
	var dia: bool = ms._quer("esporo")
	Rotina.teste = 22.0
	await _dorme(0.2)
	var noite: bool = ms._quer("esporo")
	Rotina.teste = -1.0
	_ok(not dia and noite, "o esporo só cai de noite")
	ms.itens["esporo"] = 3
	await _entrega("zaira12")
	# caça do xamã
	await _vai_bosque(Vector2(2400, 2900))
	_ok(ms.aceita("zaira14"), "aceita O ladrão de frascos")
	await _segue("zaira14")
	var f = ms.caca._feras.get("zaira14")
	_ok(f != null and str(f.t) == "fungosporeshaman", "o Xamã marcado apareceu")
	if f != null:
		m.monsters.damage(f, 9999.0, 0.0, 1.0, 0.0, "espada")
		await _dorme(0.8)
	await _entrega("zaira14")
	# peixe-cristal
	_ok(ms.aceita("zaira15"), "aceita Peixe que cura")
	ms.pescou("peixecristal", 30, true)
	await _entrega("zaira15")
	# a mistura certa
	_ok(ms.aceita("zaira18"), "aceita A mistura certa")
	_ok(ms.assunto("zaira").get("tipo", "") == "mistura", "falar com a Zaira abre o caldeirão")
	ms.abre("mistura", "zaira18")
	await _dorme(1.0)
	ms.ui._faz("ing:brasa")
	await _dorme(0.3)
	await _foto("z2_mistura_puf")
	_ok(ms.ui._pos.is_empty() and not ms.ativa("zaira18").p.get("ok", false), "ordem errada: puf, recomeça")
	await _dorme(1.0)
	for k in ["lasca", "brasa", "seiva", "veu"]:
		ms.ui._faz("ing:" + k)
		await _dorme(0.25)
	await _foto("z3_mistura_quase")
	ms.ui._faz("ing:amuletoxama")
	await _dorme(0.8)
	await _foto("z4_mistura_certa")
	_ok(ms.ativa("zaira18").p.get("ok", false), "ordem certa: a poção deu certo")
	ms.ui.queue_free()
	ms.fechou()
	await _entrega("zaira18")
	# desta vez não explodiu
	_ok(ms.aceita("zaira19"), "aceita Desta vez não explodiu")
	ms.abre("oferta", "zaira19")
	await _dorme(5.0)
	await _foto("z5_oferta_receita")
	if ms.ui:
		ms.ui.queue_free()
		ms.fechou()
	await _mata("fungomawcap", 4)
	await _mata("fungoghostcap", 3)
	await _mata("slime1", 2)
	await _mata("fungoironcap", 3)
	ms.abre("pronta", "zaira19")
	await _dorme(1.8)
	await _foto("z6_selo_zaira")
	ms.ui.queue_free()
	ms.fechou()
	_ok(ms.tem.has("receita"), "presente: a receita da Zaira")
	print("FIM missões6 erros ", erros)
	get_tree().quit()


func _recado(id: String, q: String) -> void:
	ms._perto = {"tipo": "recado", "id": id, "quem": q}
	ms.age()
	await _dorme(0.6)
