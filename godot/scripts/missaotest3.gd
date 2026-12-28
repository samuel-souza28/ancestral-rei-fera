extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=missaotest3: capítulo 3 (missões 9 a 12) e afinidade, no jogo inteiro, com o dedo. SO=noite fotografa de noite.


func _pessoa_pos(q: String) -> Vector2:
	for pc in it._pecas.reino:
		if pc.nome == q:
			return pc.pos
	return Vector2.ZERO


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
	Rotina.teste = 10.0
	for q in ["iris", "brena", "rosa", "bento"]:
		for i in 8:
			ms.feitas[q + str(i)] = true
	ms.ganha_afin("rosa", 180)
	_ok(ms.nivel("rosa") == 2 and ms.nome_nivel("rosa") == "Amiga", "afinidade: 180 = Amiga (%s)" % ms.nome_nivel("rosa"))
	_ok(ms.nome_nivel("bento", 2) == "Amigo", "Seu Bento é Amigo, no masculino")
	_ok(ms.aberta("iris8") and ms.aberta("iris9") and ms.aberta("iris10") and not ms.aberta("iris11"), "Íris: abre a 9, a 10 (gato) e a 11; a caça espera")
	for q in ["brena", "rosa", "bento"]:
		_ok(ms.abertas(q).size() == 4, q + ": capítulo 3 aberto (%d)" % ms.abertas(q).size())
	# Coleção da guilda: quatro espécies diferentes
	ms.aceita("iris8")
	ms.capturou("butterfly", true, false)
	ms.capturou("butterfly", true, false)
	_ok(ms.conta(ms.ativa("iris8"))[0] == 1, "a mesma espécie conta uma vez")
	for e in ["bee", "firefly", "grilo"]:
		ms.capturou(e, true, false)
	_ok(ms.pronta(ms.ativa("iris8")), "quatro espécies")
	var a0: int = int(ms.afin.get("iris", 0))
	ms.entrega("iris8")
	_ok(int(ms.afin.get("iris", 0)) == a0 + 30, "a missão do capítulo 3 dá 30 de afinidade (%d)" % (int(ms.afin.get("iris", 0)) - a0))
	# Portal das 19h
	ms.aceita("iris10")
	await _mata("fungomawcap", 3)
	_ok(ms.conta(ms.ativa("iris10"))[0] == 0, "fungo comum não conta")
	for i in 5:
		ms.morreu({"t": "fungoironcap", "portal": true, "x": jin.global_position.x, "y": jin.global_position.y}, "garras")
	_ok(ms.pronta(ms.ativa("iris10")), "cinco do portal")
	ms.entrega("iris10")
	# Turno da noite
	ms.aceita("brena9")
	Rotina.teste = 14.0
	await _mata("fungodeathcap", 3)
	_ok(ms.conta(ms.ativa("brena9"))[0] == 0, "de dia não conta")
	Rotina.teste = 21.5
	await _mata("fungodeathcap", 5)
	Rotina.teste = 2.0
	await _mata("fungothorncap", 3)
	_ok(ms.pronta(ms.ativa("brena9")), "depois das 20h e de madrugada conta")
	ms.entrega("brena9")
	# Bagre da noite e chuva
	ms.aceita("bento8")
	Rotina.teste = 14.0
	ms.pescou("bagre", 40, true)
	_ok(ms.conta(ms.ativa("bento8"))[0] == 0, "bagre de dia não conta")
	Rotina.teste = 22.0
	ms.pescou("bagre", 40, true)
	ms.pescou("bagre", 44, true)
	_ok(ms.pronta(ms.ativa("bento8")), "dois bagres de noite")
	ms.entrega("bento8")
	ms.aceita("bento11")
	m.solar.precip = 0.0
	m.solar.weather_code = 0
	ms.pescou("lambari", 9, true)
	_ok(ms.conta(ms.ativa("bento11"))[0] == 0, "sem chuva não conta")
	m.solar.precip = 1.2
	for i in 3:
		ms.pescou("lambari", 9, true)
	_ok(ms.pronta(ms.ativa("bento11")), "três na chuva")
	m.solar.precip = 0.0
	ms.entrega("bento11")
	# Dama-da-noite: só aparece depois das 20h
	ms.aceita("rosa8")
	var l: Array = ms._m("rosa8").alvo.lugar
	jin.global_position = Vector2(l[0], l[1]) + Vector2(46, 30)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	Rotina.teste = 14.0
	await _dorme(2.0)
	_ok(hud.com_quem() != "missao", "de dia a flor está fechada")
	Rotina.teste = 21.0
	await _dorme(1.0)
	await _foto("d1_dama_da_noite")
	_ok(hud.com_quem() == "missao", "de noite o balão pega a flor")
	await _balao()
	_ok(ms.pronta(ms.ativa("rosa8")), "achou a dama-da-noite")
	ms.entrega("rosa8")
	Rotina.teste = 10.0
	# Vasos da Duquesa: correndo quebra
	ms.aceita("rosa11")
	it.vai("reino", Interior.REINO + Vector2(7480, 8200), 0)
	await _espera("reino")
	await _dorme(1.5)
	hud.run_held = true
	hud.stick_vector = Vector2(0.9, 0.0)
	await _dorme(1.2)
	hud.stick_vector = Vector2.ZERO
	hud.run_held = false
	_ok(ms.ativa("rosa11") == null and int(ms.itens.get("vasos", 0)) == 0, "correu: os vasos quebraram")
	await _dorme(0.5)
	ms.aceita("rosa11")
	hud.stick_vector = Vector2(0.5, 0.0)
	await _dorme(1.0)
	hud.stick_vector = Vector2.ZERO
	_ok(ms.ativa("rosa11") != null, "andando, os vasos aguentam")
	for e in [["rosa11", "helena"], ["brena11", "augusto"]]:
		if e[0] == "brena11":
			ms.aceita("brena11")
		var p := _pessoa_pos(e[1])
		_ok(p != Vector2.ZERO, e[1] + " está na cidade")
		jin.global_position = p + Vector2(30, 60)
		jin._cam.reset_smoothing()
		await _dorme(1.5)
		await _cheia()
		_ok(hud.com_quem() == "missao" and ms._perto.get("tipo", "") == "recado", e[1] + ": recebe a entrega (%s)" % str(ms._perto))
		await _foto("d2_" + e[1])
		await _balao()
		_ok(ms.pronta(ms.ativa(e[0])), e[0] + ": entregue")
	# afinidade sobe de nível com presente
	var av: int = int(ms.afin.get("rosa", 0))
	ms.entrega("rosa11")
	_ok(int(ms.afin.get("rosa", 0)) > av, "entregar dá afinidade à Rosa")
	ms.ganha_afin("rosa", 300 - int(ms.afin.get("rosa", 0)))
	_ok(ms.nivel("rosa") == 3, "Rosa ficou Próxima")
	ms.entrega("brena11")
	# telas
	ms.abre("diario")
	await _dorme(0.6)
	await _toca_acao("aba")
	await _dorme(0.8)
	await _foto("d3_amizades")
	_ok(ms.ui != null and ms.ui._aba == "amigos", "a aba Amizades abre com o dedo")
	await _toca_acao("aba")
	await _dorme(0.5)
	await _foto("d4_diario")
	await _toca_acao("fecha")
	await _dorme(0.5)
	ms.abre("oferta", "bento9")
	await _dorme(2.5)
	await _foto("d5_oferta_coracoes")
	_ok(ms.ui != null and ms.ui.modo == "oferta", "oferta do Seu Bento com os corações")
	if ms.ui:
		await _toca_acao("nao")
	# guarda e lê de volta
	var af: Dictionary = ms.afin.duplicate()
	ms.afin = {}
	ms._ready()
	var igual: bool = ms.afin.size() == af.size()
	for k in af:
		igual = igual and int(ms.afin.get(k, -1)) == int(af[k])
	_ok(igual, "afinidade guardada e lida de volta")
	Rotina.teste = -1.0
	print("FIM missões3 erros ", erros)
	get_tree().quit()
