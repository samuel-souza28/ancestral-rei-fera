extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=missaotest5: capítulo 5 (missões 17 a 20) dos quatro, os presentes e os boatos das cavernas. SO=noite: de noite.


func _recado(id: String, q: String) -> void:
	ms._perto = {"tipo": "recado", "id": id, "quem": q}
	ms.age()
	await _dorme(0.6)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	ms.zera()
	m.solar.set_mode("night" if OS.get_environment("SO") == "noite" else "day")
	ms.tem = {"rede": true, "vara": true}
	for q in ["iris", "brena", "rosa", "bento"]:
		for i in 16:
			ms.feitas[q + str(i)] = true
	_ok(ms.aberta("bento16") and ms.aberta("rosa19") and ms.aberta("brena18") and ms.aberta("iris19"), "capítulo 5 aberto para os quatro")
	# --- Seu Bento
	_ok(ms.aceita("bento16"), "aceita Linha de aranha")
	ms.itens["fio"] = 4
	_ok(ms.pronta(ms.ativa("bento16")), "quatro fios: pronta")
	ms.abre("pronta", "bento16")
	await _dorme(0.45)
	await _foto("e0_carimbo_desce")
	await _dorme(0.9)
	await _foto("e0_carimbo_marca")
	_ok(ms.feitas.has("bento16") and ms.ui != null and ms.ui._bateu, "na entrega, o carimbo bate no cartão")
	ms.ui.queue_free()
	ms.fechou()
	_ok(ms.aceita("bento18"), "aceita Todos no bar")
	_ok(ms.assunto("magno").get("tipo", "") == "recado", "o Magno tem recado")
	await _recado("bento18", "magno")
	_ok(ms.pronta(ms.ativa("bento18")), "contou ao Magno: pronta")
	ms.entrega("bento18")
	_ok(ms.aceita("bento19"), "aceita Deste tamanho!")
	var sai := 0
	for i in 300:
		sai += 1 if m.captura._sorteia().k == "pirarucu" else 0
	_ok(sai > 3 and ms.valente("pirarucu") == 3, "com a missão, o pirarucu aparece (%d em 300) e puxa quatro vezes" % sai)
	ms.pescou("pirarucu", 230, true)
	ms.entrega("bento19")
	_ok(ms.tem.has("varadourada"), "presente: a vara do Seu Bento")
	sai = 0
	for i in 300:
		sai += 1 if m.captura._sorteia().k == "pirarucu" else 0
	_ok(sai == 0, "sem a missão, o pirarucu some")
	# --- Rosa
	_ok(ms.aceita("rosa16"), "aceita Rara e brilhante")
	_ok(ms.rara_em("butterfly") == 4 and ms.rara_em("bee") == 30, "com a missão, a borboleta rara fica mais fácil")
	ms.capturou("butterfly", true, false)
	_ok(not ms.pronta(ms.ativa("rosa16")), "borboleta comum não vale")
	ms.capturou("butterfly", true, true)
	_ok(ms.pronta(ms.ativa("rosa16")), "borboleta rara: pronta")
	ms.entrega("rosa16")
	_ok(ms.aceita("rosa17"), "aceita Chá da vovó")
	await _recado("rosa17", "marta")
	_ok(ms.pronta(ms.ativa("rosa17")), "flores com a Dona Marta: pronta")
	ms.entrega("rosa17")
	_ok(ms.aceita("rosa18"), "aceita A colmeia da praça")
	for i in 3:
		ms.capturou("bee", true, false)
	ms.ativa("rosa18").p.dia = "2000-01-01"
	ms.capturou("bee", true, false)
	_ok(ms.conta(ms.ativa("rosa18"))[0] == 1, "virou o dia: recomeça")
	for i in 4:
		ms.capturou("bee", true, false)
	_ok(ms.pronta(ms.ativa("rosa18")), "cinco abelhas no mesmo dia: pronta")
	ms.entrega("rosa18")
	_ok(ms.aceita("rosa19"), "aceita A primavera da Rosa")
	ms.ativa("rosa19").p.ok = true
	ms.ativa("rosa19").p.n = 1
	ms.entrega("rosa19")
	_ok(ms.tem.has("redeseda"), "presente: a rede de seda")
	# --- Brena
	_ok(ms.aceita("brena17"), "aceita Treino com Lorde Cássio")
	await _mata("slime1", 3)
	ms.t += 50.0
	await _mata("slime1", 1)
	_ok(ms.conta(ms.ativa("brena17"))[0] == 0, "três e depois um, fora do tempo: o assalto não conta")
	for r in 3:
		await _mata("slime1", 4)
	_ok(ms.pronta(ms.ativa("brena17")), "três assaltos no tempo: pronta")
	ms.entrega("brena17")
	_ok(ms.aceita("brena16"), "aceita Têmpera de gelo")
	ms.larga("brena16")
	_ok(ms.aceita("brena18"), "aceita O Besouro de Âmbar")
	await _mata("besouro", 1)
	_ok(ms.pronta(ms.ativa("brena18")), "venceu o Besouro: pronta")
	ms.entrega("brena18")
	_ok(ms.aceita("brena19"), "aceita Feita para você")
	_ok(ms.assunto("gilma").get("tipo", "") == "recado", "o Gilma tem a armadura")
	await _recado("brena19", "gilma")
	ms.entrega("brena19")
	_ok(ms.tem.has("peitoral_brena"), "presente: a armadura da Brena")
	hud.vitals.v.hp = 100.0
	var tira: int = hud.vitals.hurt(400.0)
	ms.tem.erase("peitoral_brena")
	hud.vitals.v.hp = 100.0
	var tira0: int = hud.vitals.hurt(400.0)
	ms.tem.peitoral_brena = true
	_ok(tira < tira0, "com a armadura, o golpe tira menos (%d contra %d)" % [tira, tira0])
	# --- Íris
	_ok(ms.aceita("iris16"), "aceita Lista impossível")
	for k in ["gel", "ossinho", "brasa", "seiva", "lasca", "pinca", "casco"]:
		ms.itens[k] = 1
	_ok(ms.conta(ms.ativa("iris16"))[0] == 7, "sete materiais diferentes: 7/8")
	_ok(ms._quer("perola") and not ms._quer("gel"), "o que falta cai; o que já tem, não")
	ms.itens["perola"] = 2
	_ok(ms.pronta(ms.ativa("iris16")), "oito diferentes: pronta")
	ms.entrega("iris16")
	_ok(int(ms.itens.get("perola", 0)) == 1 and int(ms.itens.get("gel", 0)) == 0, "a guilda fica com um de cada")
	_ok(ms.aceita("iris17"), "aceita Treinar o recruta")
	for r in 3:
		await _mata("crab", 3, "red")
	_ok(ms.pronta(ms.ativa("iris17")), "três lutas com o Vito: pronta")
	ms.entrega("iris17")
	_ok(ms.aceita("iris18"), "aceita O dono da caverna")
	await _mata("chefecristal", 1)
	_ok(ms.pronta(ms.ativa("iris18")), "venceu o Cristalizador: pronta")
	ms.entrega("iris18")
	_ok(ms.aceita("iris19"), "aceita Carimbo de Âmbar")
	ms.abre("oferta", "bento19")
	await _dorme(6.0)
	await _foto("e1_presente_bento")
	if ms.ui:
		ms.ui.queue_free()
		ms.fechou()
	await _recado("iris19", "augusto")
	ms.abre("pronta", "iris19")
	await _dorme(1.6)
	await _foto("e3_selo_ouro")
	ms.ui.queue_free()
	ms.fechou()
	_ok(ms.tem.has("insignia"), "presente: a insígnia da guilda")
	var tudo := true
	for q in ["iris", "brena", "rosa", "bento"]:
		tudo = tudo and ms.d.quem[q].m.size() == 20
	_ok(tudo, "os quatro têm 20 missões")
	# --- boatos das cavernas
	var fl: Array = Cidadao.falas("augusto", 12.0)
	_ok(fl.any(func(x): return "anões" in x), "o General fala do reino dos anões")
	_ok(Cidadao.falas("heitor", 22.0).any(func(x): return "caverna" in x), "o Coronel fala das cavernas de noite também")
	ms.abre("diario")
	await _dorme(1.2)
	await _foto("e2_diario")
	await _toca_acao("fecha")
	print("FIM missões5 erros ", erros)
	get_tree().quit()
