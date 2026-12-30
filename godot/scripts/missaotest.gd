extends "res://scripts/viagemtest.gd"
# --menutest=pasta com JOGO=missaotest: as missões da Íris e da Brena no jogo inteiro, com o dedo.
var ms: Node


func _toca_acao(a: String) -> void:
	await _dorme(0.4)
	for h in ms.ui._hit:
		if h[1] == a:
			await _toca(h[0].get_center())
			await _dorme(0.7)
			return
	_ok(false, "não achei o botão " + a)


func _balao() -> void:
	await _dorme(0.5)
	await _toca(hud._btn.magic.get_global_rect().get_center())
	await _dorme(0.9)


func _na_loja(peca: String) -> void:
	var c: Cidade = it.cidade
	for i in c.d.pecas.size():
		if c.d.pecas[i][0] == peca:
			it.loja.qual = i
			it.vai("loja", it.loja.entrada(i), 0)
			break
	await _espera("loja")
	await _dorme(0.8)
	jin.global_position = it.loja._balcao.pos + Vector2(0, 74)
	await _dorme(1.0)


func _mata(tp: String, n: int, cor := "", kind := "garras") -> void:
	for i in n:
		ms.morreu({"t": tp, "color": cor, "x": jin.global_position.x + 20.0, "y": jin.global_position.y + 6.0}, kind)
	await _dorme(1.2)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	ms.zera()
	if OS.get_environment("SO") == "lugar":
		var lugares := [[Vector2(5517, 3590), ""], [Interior.REINO + Vector2(10350, 11480), "reino"]]
		if OS.get_environment("PONTOS") != "":          # PONTOS="x,y,nome;x,y,nome" (no Reino: x e y da cidade)
			lugares = []
			for e in OS.get_environment("PONTOS").split(";"):
				var c := e.split(",")
				lugares.append([(Interior.REINO if c.size() > 2 and c[2].begins_with("r") else Vector2.ZERO) + Vector2(float(c[0]), float(c[1])), c[2] if c.size() > 2 else ""])
		for q in lugares:
			jin.global_position = q[0]
			m.torre.sincroniza()
			await _dorme(3.0)
			var l := []
			for y in range(-260, 261, 20):
				for x in range(-420, 421, 20):
					var p: Vector2 = q[0] + Vector2(x, y)
					var ok := true
					for e in [Vector2.ZERO, Vector2(40, 0), Vector2(-40, 0), Vector2(0, 34), Vector2(0, -30), Vector2(80, 20), Vector2(-80, 20), Vector2(0, 70), Vector2(50, 50), Vector2(-50, 50)]:
						if jin._blocked(p.x + e.x, p.y + e.y):
							ok = false
							break
					for z in m.world.trees:
						if absf(z.x - p.x) < 170.0 and z.y > p.y - 20.0 and z.y - 330.0 < p.y:
							ok = false
					if ok:
						l.append([int(p.x), int(p.y)])
			print("LUGAR ", q[1], " ", l.size(), " meio ", l[l.size() / 2])
			jin.global_position = Vector2(l[l.size() / 2][0], l[l.size() / 2][1]) if not l.is_empty() else q[0]
			jin._cam.reset_smoothing()
			await _dorme(2.0)
			await _foto("lugar_" + q[1])
		get_tree().quit()
		return
	m.torre._vista = {"mirante": true, "trilha": true, "reino": true, "loja_guilda": true, "loja_armas": true, "loja": true}
	m.solar.set_mode("night" if OS.get_environment("SO") == "noite" else "day")
	jin.global_position = Interior.REINO + Vector2(6900, 7830)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(2.0)
	await _cheia()
	await _foto("m1_rua")
	await _na_loja("guilda_guilda_frente")
	await _foto("m2_guilda")
	_ok(hud.com_quem() == "missao", "Íris: o balão é missão (%s)" % hud.com_quem())
	await _balao()
	_ok(ms.ui != null and ms.ui.modo == "oferta", "abre a oferta")
	await _dorme(1.5)
	await _foto("m3_oferta")
	await _toca_acao("nao")
	_ok(ms.ui == null and hud.visible and not jin.special and ms.ativas.is_empty(), "agora não: fecha")
	_ok(hud.com_quem() == "gente", "e ela volta a conversar normalmente")
	ms._calou = {}
	await _balao()
	await _toca_acao("sim")
	_ok(ms.ativa("iris0") != null, "aceitou a primeira")
	ms.aceita("iris1")
	ms.aceita("iris2")
	await _balao()
	_ok(ms.ui != null, "quarta oferta")
	if ms.ui:
		await _toca_acao("sim")
		_ok(ms.ativas.size() == 3 and ms.ui and ms.ui.modo == "cheio", "só cabem três")
		await _toca_acao("fecha")
	# quadro
	it.vai("reino", Interior.REINO + Vector2(7190, 7790), 0)
	await _espera("reino")
	await _dorme(1.0)
	jin.global_position = Interior.REINO + Vector2(7190, 7782)
	await _dorme(1.0)
	await _balao()
	_ok(ms.ui != null and ms.ui.modo == "quadro", "o quadro abre")
	_ok(ms.pronta(ms.ativa("iris0")), "ler o quadro cumpre a primeira")
	await _dorme(0.6)
	await _foto("m4_quadro")
	var mo: int = m.loot.moedas
	await _toca_acao("entrega:iris0")
	await _dorme(1.6)
	await _foto("m5_recompensa")
	_ok(ms.feitas.has("iris0") and m.loot.moedas == mo + 15, "entregou no quadro e recebeu as moedas")
	await _toca_acao("fecha")
	for q in ["rosa", "caio", "bento", "nico", "rosa", "otto"]:
		ms.conversou(q)
	_ok(ms.pronta(ms.ativa("iris1")), "cinco pessoas diferentes")
	await _mata("slime2", 3)
	await _foto("m6_progresso")
	ms.abre("diario")
	await _dorme(0.8)
	await _foto("m7_diario")
	await _toca_acao("fecha")
	await _mata("slimeambar", 2)
	ms.entrega("iris1")
	ms.entrega("iris2")
	_ok(ms.aberta("iris3") and ms.aberta("iris4"), "três prontas abrem o segundo capítulo")
	# cartas
	ms.aceita("iris3")
	await _na_loja("lojas_padaria_frente")
	_ok(hud.com_quem() == "missao", "Otto espera a carta")
	await _balao()
	_ok(ms.conta(ms.ativa("iris3"))[0] == 1, "entregou uma carta")
	ms.ativa("iris3").p.seg = 239.5
	await _dorme(1.5)
	_ok(ms.ativa("iris3") == null and int(ms.itens.get("carta", 0)) == 0, "o tempo acabou: devolve as cartas")
	# Rosa e Seu Bento na praça
	it.vai("reino", Interior.REINO + Vector2(7480, 8200), 0)
	await _espera("reino")
	await _dorme(1.5)
	await _cheia()
	if OS.get_environment("SO") != "noite":
		for q in ["rosa", "bento"]:
			for pc in it._pecas.reino:
				if pc.nome == q:
					jin.global_position = pc.pos + Vector2(30, 60)
					for ou in it._pecas.reino:          # podem estar batendo papo (1.3.3): chega pelo lado de fora
						if ou.nome != q and ou.nome in ["rosa", "bento"] and ou.pos.distance_to(pc.pos) < 200.0:
							jin.global_position = pc.pos + (pc.pos - ou.pos).normalized() * 50.0
			await _dorme(1.2)
			_ok(hud.com_quem() == "missao" and ms._perto.get("quem", "") == q, q + ": oferta na praça (%s)" % str(ms._perto))
			await _balao()
			await _dorme(2.0)
			await _foto("m10_" + q)
			await _toca_acao("sim")
			_ok(ms.ativa(q + "0") != null and ms.tem.has({"rosa": "rede", "bento": "vara"}[q]), q + " deu a ferramenta")
			await _foto("m10b_" + q)
			ms.larga(q + "0")
	# materiais
	it.vai("reino", Interior.REINO + Vector2(7190, 7900), 0)
	await _espera("reino")
	ms.aceita("iris5")
	for c in ["red", "purple", "gold", "blue", "green"]:
		for z in 12:
			if ms._quer({"red": "pinca", "purple": "casco", "gold": "placadourada", "blue": "perola", "green": "musgo"}[c]):
				ms.morreu({"t": "crab", "color": c, "x": jin.global_position.x + 90.0 + 20 * ms._chao.size(), "y": jin.global_position.y + 30.0}, "garras")
	await _dorme(0.8)
	await _foto("m8_materiais")
	_ok(ms._chao.size() == 5, "caiu um de cada cor (%d)" % ms._chao.size())
	for c in ms._chao:
		c.x = jin.global_position.x
		c.y = jin.global_position.y
	await _dorme(1.0)
	_ok(ms.pronta(ms.ativa("iris5")), "recolheu os cinco")
	ms.entrega("iris5")
	_ok(int(ms.itens.get("pinca", 0)) == 0, "os materiais foram entregues")
	# Brena
	ms.aceita("brena1")
	_ok(not ms.pronta(ms.ativa("brena1")), "sem elmo não vale")
	m.loot.eq.elmo = {"k": "elmo", "q": "c"}
	_ok(ms.pronta(ms.ativa("brena1")), "com elmo vale")
	ms.entrega("brena1")
	for i in [0, 2]:
		ms.feitas["brena%d" % i] = true
	ms.aceita("brena4")
	await _mata("slime3", 3, "", "garras")
	_ok(ms.conta(ms.ativa("brena4"))[0] == 0, "garra não conta")
	await _mata("slime3", 5, "", "fogo")
	_ok(ms.pronta(ms.ativa("brena4")), "com o Ignis conta")
	ms.entrega("brena4")
	ms.aceita("brena7")
	await _mata("crab", 5, "red")
	_ok(ms.pronta(ms.ativa("brena7")), "cinco em um minuto")
	ms.entrega("brena7")
	ms.aceita("iris7")
	await _mata("fungomawcap", 2)
	await _mata("fungoironcap", 1)
	await _mata("fungoghostcap", 1)
	_ok(ms.pronta(ms.ativa("iris7")), "três fungos na mesma noite")
	# achados
	for q in [["brena6", "reino"], ["iris6", ""], ["rosa3", "reino"], ["rosa4", ""]]:
		if ms.ativas.size() >= 3:
			ms.larga(ms.ativas[0].id)
		for z in 3:
			ms.feitas["rosa%d" % z] = true
		ms.aceita(q[0])
		var l: Array = ms._m(q[0]).alvo.lugar
		jin.global_position = Vector2(l[0], l[1]) + Vector2(46, 30)
		m.torre.sincroniza()
		jin._cam.reset_smoothing()
		await _dorme(2.0)
		if q[1] == "reino":
			await _cheia()
		_ok(not jin._blocked(l[0], l[1] + 20.0), q[0] + ": dá para chegar no achado")
		await _foto("m9_" + q[0])
		_ok(hud.com_quem() == "missao", q[0] + ": o balão pega")
		await _balao()
		_ok(ms.pronta(ms.ativa(q[0])), q[0] + ": pegou")
	var antes: Dictionary = ms.feitas.duplicate()
	ms.ativas = []
	ms._ready()
	_ok(ms.feitas.size() == antes.size() and ms.ativas.size() == 3, "tudo guardado e lido de volta (%d)" % ms.ativas.size())
	print("FIM missões erros ", erros)
	get_tree().quit()
