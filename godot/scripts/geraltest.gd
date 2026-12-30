extends "res://scripts/picotest.gd"
# JOGO=geraltest: passeio fotográfico pelo jogo inteiro. SO=bosque|cidade|salas|lojas, LUZ=day|night, ZOOM, PONTOS="x,y;x,y"
var it: Interior


func _livre(p: Vector2) -> Vector2:
	for r in range(0, 900, 30):
		for a in (1 if r == 0 else 12):
			var q := p + Vector2.from_angle(a * TAU / 12.0) * r
			if not jin._blocked(q.x, q.y):
				return q
	return p


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	var luz := OS.get_environment("LUZ")
	luz = "day" if luz == "" else luz
	Rotina.teste = 12.0 if luz == "day" else 20.0
	m.solar.set_mode(luz)
	m.torre._vista = {"mirante": true, "salao": true, "lab": true, "jardim": true, "colina": true, "colina_conversa": true, "trilha": true, "catarata": true, "caverna": true, "nome": true}
	var so := OS.get_environment("SO")
	if so == "lojas" or so == "usa":
		if so == "lojas":
			await _lojas()
		else:
			await _usa()
		print("FIM geraltest erros ", erros)
		get_tree().quit()
		return
	if so == "banco":
		await _banco()
		print("FIM geraltest erros ", erros)
		get_tree().quit()
		return
	if so == "muda":
		_muda()
		get_tree().quit()
		return
	var z := OS.get_environment("ZOOM")
	if z != "":
		m.set_zoom(float(z))
	jin.set_process_input(false)
	var pts: Array = []
	if OS.get_environment("PONTOS") != "":
		for s in OS.get_environment("PONTOS").split(";"):
			var c := s.split(",")
			pts.append([("reino" if so == "cidade" else ("gruta1" if so == "gruta" else "")), Vector2(float(c[0]), float(c[1]))])
	elif so == "bosque":
		for y in [900, 2000, 3100, 4100]:
			for x in range(600, 12000, 1300):
				pts.append(["", Vector2(x, y)])
	elif so == "salas":
		for s in ["salao", "lab", "jardim", "colina", "catarata", "caverna"]:
			var t: Vector2 = Interior.SALAS[s][2]
			for f in [Vector2(0.25, 0.7), Vector2(0.5, 0.55), Vector2(0.75, 0.7)]:
				pts.append([s, t * f])
	for i in pts.size():
		var s: String = pts[i][0]
		var p: Vector2 = pts[i][1]
		if s == "reino":
			p += Interior.REINO
		elif s != "":
			p = Interior.mundo(s, p)
		p = _livre(p)
		jin.global_position = p
		m.torre.sincroniza()
		jin._cam.reset_smoothing()
		await _dorme(2.0)
		if s == "reino":
			var lim := 14.0
			while lim > 0.0 and it.cidade.progresso(m._view_rect()) < 1.0:
				await _dorme(0.2)
				lim -= 0.2
			await _dorme(0.6)
		await _foto("%02d_%s%d_%d" % [i, s, int(pts[i][1].x), int(pts[i][1].y)])
	print("FIM geraltest erros ", erros)
	get_tree().quit()


# procura lugar novo para as frutíferas e colmeias escondidas atrás das árvores ou coladas na pedra (sai em out/muda.json)
func _cobre(a: Array, b: Array) -> float:          # [x, pé, largura, altura]: quanto do menor o outro tapa
	var x: float = minf(a[0] + a[2] / 2.0, b[0] + b[2] / 2.0) - maxf(a[0] - a[2] / 2.0, b[0] - b[2] / 2.0)
	var y: float = minf(a[1], b[1]) - maxf(a[1] - a[3], b[1] - b[3])
	return 0.0 if x <= 0.0 or y <= 0.0 else x * y / minf(a[2] * a[3], b[2] * b[3])


func _solto(x: float, y: float, rx: float, ry: float) -> bool:
	for k in [0.0, 0.5, 1.0]:
		for i in 12:
			var q: Vector2 = Vector2(x, y) + Vector2.from_angle(i * TAU / 12.0) * Vector2(rx, ry) * k
			if m.hill.blocked_at(q.x, q.y) or m.mountains.blocked_at(q.x, q.y) or m.river.feet_blocked(q.x, q.y) or m.runes.blocked_at(q.x, q.y) or m.giant.blocked_at(q.x, q.y) or m.torre.blocked_at(q.x, q.y):
				return false
	return true


func _muda() -> void:
	var fixas: Array = []
	for t in m.world.trees:
		fixas.append([float(t.x), float(t.y), float(t.w) * 0.84, float(t.h)])
	var soltas: Array = []
	for i in m.fruit.trees.size():
		var f: Dictionary = m.fruit.trees[i]
		soltas.append({"q": "f", "x": float(f.x), "y": float(f.y), "w": 150.0, "h": 200.0, "rx": 74.0, "ry": 40.0})
	for h in m.nests.hives:
		if h.kind == "ground":
			soltas.append({"q": "h", "x": float(h.x), "y": float(h.y), "w": 50.0, "h": 58.0, "rx": 44.0, "ry": 26.0})
	var res: Array = []
	for i in soltas.size():
		var a: Dictionary = soltas[i]
		var nota := func(x: float, y: float) -> float:
			var eu := [x, y, a.w, a.h]
			var n := 0.0
			for b in fixas:
				if absf(float(b[0]) - x) < 420.0 and absf(float(b[1]) - y) < 520.0:
					n = maxf(n, _cobre(eu, b))
					var dq := Vector2((float(b[0]) - x) / (float(a.rx) + 90.0), (float(b[1]) - y) / (float(a.ry) + 46.0))      # raízes não se misturam
					if dq.length() < 1.0:
						n = maxf(n, 0.9)
			for j in soltas.size():
				if j != i:
					n = maxf(n, _cobre(eu, [soltas[j].x, soltas[j].y, soltas[j].w, soltas[j].h]))
			return n
		var agora: float = nota.call(a.x, a.y)
		var pedra := not _solto(a.x, a.y, a.rx * 0.8, a.ry * 0.8)
		if agora < 0.42 and not pedra:
			continue
		var melhor: Array = []
		for r in range(40, 700, 24):
			for k in 20:
				var q: Vector2 = Vector2(float(a.x), float(a.y)) + Vector2.from_angle(k * TAU / 20.0 + r) * r
				if q.x < 90.0 or q.y < 230.0 or q.x > 7700.0 or q.y > 4500.0 or GiantTree.clear_at(q.x, q.y) or not _solto(q.x, q.y, a.rx, a.ry):
					continue
				var n: float = nota.call(q.x, q.y)
				var custo := n + r / 1600.0
				if n < 0.22 and (melhor.is_empty() or custo < melhor[2]):
					melhor = [q.x, q.y, custo, n]
			if not melhor.is_empty() and r > 300:
				break
		print("muda %s %d,%d nota %.2f pedra %s -> %s" % [a.q, a.x, a.y, agora, pedra, melhor])
		if not melhor.is_empty():
			res.append([a.q, a.x, a.y, roundf(melhor[0]), roundf(melhor[1])])
			a.x = roundf(melhor[0])
			a.y = roundf(melhor[1])
	var f := FileAccess.open(out + "/muda.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(res))


func _toca(inv, id: String) -> void:
	inv._click(id, -1)
	await _dorme(0.35)


func _banco() -> void:
	var Banco = load("res://scripts/banco.gd")
	jin.global_position = Interior.REINO + Vector2(8000, 9000)
	m.torre.sincroniza()
	await _dorme(2.0)
	var i := -1
	for k in it.cidade.d.pecas.size():
		if it.cidade.d.pecas[k][0] == "predios_banco_frente":
			i = k
	jin.global_position = it.cidade.porta_em(i) + Vector2(0, 64)
	jin._cam.reset_smoothing()
	await _dorme(3.0)
	hud.stick_vector = Vector2(0, -1)
	var l := 0.0
	while it.sala != "loja" and l < 8.0:
		await _dorme(0.05)
		l += 0.05
	hud.stick_vector = Vector2.ZERO
	await _dorme(1.5)
	_ok(it.sala == "loja", "entrou no banco")
	var au = null
	for pc in it._pecas.loja:
		if str(pc.nome) == "aurelio":
			au = pc
	_ok(au != null, "Aurélio está no balcão")
	await _vai(au.pos + Vector2(0, float(au.ry) + 34.0), 6.0)
	await _dorme(0.6)
	await _foto("b0_balcao")
	_ok(hud.com_quem() == "gente", "balão aparece perto dele: " + hud.com_quem())
	var lo: Loot = Loot.current
	lo.reset()
	lo.ganha(12500)
	for k in 9:
		lo.add_to_bag({"k": Loot.KEYS[k], "q": "l" if Loot.IT[Loot.KEYS[k]].has("nl") else ("e" if Loot.IT[Loot.KEYS[k]].has("ne") else ("a" if k % 2 else "c"))})
	lo.junta("pvida", 12)
	lo.set_fav(2, true)
	var cheia := lo.count()
	hud.toca_balao()
	await _dorme(0.5)
	var inv = hud.inv
	_ok(inv.mode == "banco", "o balão abre o banco")
	await _foto("b1_guardar")
	await _toca(inv, "v_0")
	await _foto("b2_item")
	await _toca(inv, "passa")
	_ok(lo.count() == cheia - 1 and Banco.quantos() == 1, "guardou um item")
	await _toca(inv, "tudo")
	_ok(lo.qtd("pvida") == 12 and Banco.quantos() == cheia - 2, "guardou os equipamentos e deixou a poção e o marcado (%d no cofre, %d na mochila)" % [Banco.quantos(), lo.count()])
	await _toca(inv, "aba_retira")
	await _foto("b3_cofre")
	await _toca(inv, "v_0")
	await _toca(inv, "passa")
	_ok(Banco.quantos() == cheia - 3, "retirou um item")
	await _toca(inv, "aba_rende")
	await _toca(inv, "p_2")
	await _toca(inv, "poe")
	_ok(Banco.saldo == 10000 and lo.moedas == 2500, "depositou 10.000 (%d, %d)" % [Banco.saldo, lo.moedas])
	await _foto("b4_investir")
	Banco.t -= 86400.0 * 2.0                      # dois dias depois
	inv.close()
	inv.open_banco()
	await _dorme(0.5)
	_ok(Banco.saldo == 10600, "dois dias renderam 600 (%d)" % Banco.saldo)
	await _foto("b5_rendeu")
	Banco.t += 86400.0 * 5.0                      # relógio atrasado não rende nem tira
	_ok(Banco.rende() == 0 and Banco.saldo == 10600, "relógio para trás não muda nada")
	await _toca(inv, "p_3")
	await _toca(inv, "tira")
	_ok(Banco.saldo == 0 and lo.moedas == 13100, "retirou tudo (%d)" % lo.moedas)
	await _toca(inv, "p_1")
	await _toca(inv, "poe")
	Banco._lido = false                           # fecha e abre o jogo
	Banco.saldo = 0
	Banco.le()
	_ok(Banco.saldo == 1000 and Banco.quantos() == cheia - 3, "continua guardado depois de fechar o jogo")
	inv.close()
	# a força a cada 30 níveis
	for nv in [1, 29, 30, 59, 60, 90]:
		m.levels.lv = nv
		var mm := {"t": "tatu"}
		m.levels.scale(mm)
		print("nível %d: força %d, tatu %d de vida e golpe %d; chefe golpe %d; vida do Jin %d" % [nv, Levels.forca(nv), mm.hpMax, m.levels.dmg_in(600.0, mm), m.levels.dmg_in(1120.0, mm), m.levels.maxes().hp])
	_ok(Levels.forca(29) == 1.0 and Levels.forca(30) == 2.0 and Levels.forca(60) == 4.0 and Levels.forca(90) == 8.0, "2 vezes mais fortes a cada 30 níveis")


func _toque(p: Vector2) -> void:
	for ap in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 3
		e.pressed = ap
		e.position = get_viewport().get_screen_transform() * p
		Input.parse_input_event(e)
		await _dorme(0.15)


func _na_loja(casa: String) -> bool:
	if it.sala != "reino":
		jin.global_position = Interior.REINO + Vector2(8000, 9000)
		m.torre.sincroniza()
		await _dorme(1.5)
	var i := -1
	for k in it.cidade.d.pecas.size():
		if it.cidade.d.pecas[k][0] == casa:
			i = k
			break
	jin.global_position = it.cidade.porta_em(i) + Vector2(0, 64)
	jin._cam.reset_smoothing()
	await _dorme(2.5)
	hud.stick_vector = Vector2(0, -1)
	var l := 0.0
	while it.sala != "loja" and l < 8.0:
		await _dorme(0.05)
		l += 0.05
	hud.stick_vector = Vector2.ZERO
	await _dorme(1.6)
	var b: Dictionary = it.loja._balcao
	await _vai(b.pos + Vector2(0, float(b.ry) + 34.0), 7.0)
	await _dorme(0.5)
	return it.sala == "loja"


func _lojas() -> void:
	var lo: Loot = Loot.current
	var It = Loot.Itens
	lo.reset()
	lo.ganha(90000)
	for casa in It.DA_CASA:
		var l: String = It.DA_CASA[casa]
		lo.bag.fill(null)
		_ok(await _na_loja(casa), "%s: entrou" % l)
		var c: Dictionary = hud.pocoes._centros()
		_ok(c.has("_loja"), "%s: o botão da loja aparece" % l)
		if not c.has("_loja"):
			continue
		await _foto("l_%s_0" % l)
		await _toque(c["_loja"])
		await _dorme(0.4)
		var inv = hud.inv
		_ok(inv != null and inv.mode == ("banco" if l == "banco" else "mercado"), "%s: o toque abre a loja" % l)
		var ks: Array = It.da_loja(l)
		await _toca(inv, "it_" + ks[9])
		await _foto("l_%s_1" % l)
		for k in ks:
			var antes := lo.moedas
			inv._click("it_" + k, -1)
			await get_tree().process_frame
			inv._click("leva", -1)
			if Loot.efe.preco(k) >= 1000:
				inv._click("leva", -1)
			await get_tree().process_frame
			var tem: bool = lo.tem(k) or It.L[k].s == "melhoria"
			_ok(tem and lo.moedas == antes - Loot.efe.preco(k), "%s comprado por %d (%d -> %d)" % [k, Loot.efe.preco(k), antes, lo.moedas])
			if It.L[k].s in Loot.SLOTS:
				var i := -1
				for q in Loot.N:
					if lo.bag[q] != null and lo.bag[q].k == k:
						i = q
				var a0: Dictionary = m.levels.totals()
				lo.equip(i)
				Loot.efe._refaz()
				var a1: Dictionary = m.levels.totals()
				_ok(lo.onde(k) != "" and a1 != a0, "%s vestido muda os atributos" % k)
				lo.unequip(lo.onde(k))
				Loot.efe._refaz()
		inv.close()
		hud.stick_vector = Vector2(0, 1)
		await _espera_sala("reino")
		hud.stick_vector = Vector2.ZERO
	_ok(Loot.N == 65, "a mochila tem 65 espaços (%d)" % Loot.N)
	jin.global_position = Interior.mundo("salao", Vector2(672, 500))
	m.torre.sincroniza()
	await _dorme(1.5)
	hud.ensure_inv()
	var inv = hud.inv
	inv.open_loja()
	await _toca(inv, "aba_magia")
	await _toca(inv, "it_cor_luas")
	await _foto("l_coruja_1")
	lo.bag.fill(null)
	for k in It.da_loja("coruja"):
		inv._click("it_" + k, -1)
		inv._click("leva", -1)
		if Loot.efe.preco(k) >= 1000:
			inv._click("leva", -1)
		_ok(lo.tem(k), k + " comprado")
	await _toca(inv, "aba_venda")
	await _foto("l_coruja_2")
	inv.close()
	inv.open_bag()
	await _toca(inv, "sort")
	await _foto("l_mochila")
	inv.close()
	lo.save()
	var j = JSON.parse_string(FileAccess.get_file_as_string(Loot.BAG_FILE))
	_ok(j.filter(func(x): return x != null and not Loot._valid(x)).is_empty(), "tudo o que está na mochila volta depois de fechar o jogo")


func _espera_sala(s: String) -> void:
	var l := 0.0
	while it.sala != s and l < 9.0:
		await _dorme(0.05)
		l += 0.05


func _da(k: String, n := 1) -> void:
	Loot.current.junta(k, n)


func _usa() -> void:
	var lo: Loot = Loot.current
	var ef = Loot.efe
	var v: Vitals = hud.vitals
	var It = Loot.Itens
	lo.reset()
	ef.ativos.clear()
	m.solar.set_mode("night" if OS.get_environment("LUZ") == "night" else "day")
	jin.global_position = _livre(Vector2(4500, 900))
	jin._cam.reset_smoothing()
	await _dorme(1.5)
	# comidas, poções e tudo o que tem duração ou cura
	for k in It.L:
		var d: Dictionary = It.L[k]
		if d.s != "uso" or d.has("faz") or not (d.has("cura") or d.has("dur")):
			continue
		ef.ativos.clear()
		ef.cd.clear()
		ef._cura = {}
		ef._refaz()
		_da(k)
		v.v.hp = v.mx.hp * 0.3
		v.v.mp = v.mx.mp * 0.1
		v.last_hit = v.clock
		var h0: float = v.v.hp / v.mx.hp
		var m0: float = v.v.mp / v.mx.mp
		var av: String = ef.usa(k)
		_ok(av == "" and lo.qtd(k) == 0, "%s: usou %s" % [k, av])
		if d.has("dur"):
			_ok(ef.ativos.has(k), "%s: efeito ligado" % k)
		if d.has("cura"):
			await _dorme(minf(1.0, float(d.cura[2])) + 0.1)
			_ok((d.cura[0] <= 0.0 or v.v.hp / v.mx.hp > h0) and (d.cura[1] <= 0.0 or v.v.mp / v.mx.mp > m0), "%s: recupera" % k)
	ef.ativos.clear()
	ef._cura = {}
	ef.cd.clear()
	# uma comida troca a outra
	_da("pad_empada")
	_da("bar_ponche")
	var b0: int = lo.bonus().FOR
	ef.usa("pad_empada")
	_ok(lo.bonus().FOR == b0 + 3, "empada: FOR +3")
	ef.usa("bar_ponche")
	_ok(lo.bonus().FOR == b0 and lo.passo() > 1.09, "o ponche tira a empada e dá passo")
	await _dorme(0.3)
	await _foto("u_efeitos")
	# fênix e seguro
	_da("alq_fenix")
	ef.usa("alq_fenix")
	v.v.hp = 0.0
	await _dorme(0.4)
	_ok(v.v.hp > 0.0 and m.desmaio.fase == "", "fênix levanta o Jin")
	# luz
	_da("emp_tocha")
	ef.usa("emp_tocha")
	await _dorme(1.2)
	await _foto("u_tocha")
	# estrepes, fumaça, piscada, fogo, fogueira
	var cr: Dictionary = m.monsters.spawn("crab", jin.global_position.x + 60, jin.global_position.y)
	jin.dir = 2
	_da("arm_estrepe", 5)
	_ok(ef.usa("arm_estrepe") == "", "estrepes no chão")
	cr.x = ef._estrepes[0].p.x
	cr.y = ef._estrepes[0].p.y
	await _dorme(0.2)
	_ok(ef._lerdos.has(cr.id), "o caranguejo pisou e ficou lento")
	await _foto("u_estrepe")
	_da("alq_fumaca")
	_ok(ef.usa("alq_fumaca") == "" and ef.visto("crab") == 0.0, "fumaça: ninguém vê o Jin")
	_da("cor_po", 3)
	var p0: Vector2 = jin.global_position
	_ok(ef.usa("cor_po") == "" and jin.global_position.distance_to(p0) > 70.0, "pó de estrela: saltou %d" % int(jin.global_position.distance_to(p0)))
	_da("cor_fogo")
	_ok(ef.usa("cor_fogo") == "" and m.fire.balls.size() > 0 and m.fire.balls[-1].dano >= 2.0, "bola de fogo em dobro")
	await _dorme(0.2)
	await _foto("u_fogo")
	_da("gui_kit")
	_ok(ef.usa("gui_kit") == "" and ef.perto_do_fogo(), "fogueira acesa")
	await _dorme(1.0)
	_ok(Loot.ef("vida_volta") >= 2.0, "perto do fogo a vida volta 3 vezes mais rápido")
	await _foto("u_fogueira")
	# marco
	_da("gui_marco")
	v.last_hit = -99.0
	_ok(ef.usa("gui_marco") == "" and lo.qtd("gui_marco") == 1, "marco cravado")
	p0 = jin.global_position
	await _dorme(0.6)
	await _foto("u_marco")
	jin.global_position = _livre(Vector2(2500, 3200))
	await _dorme(0.4)
	_ok(ef.usa("gui_marco") == "", "marco: chamou")
	await _dorme(2.5)
	_ok(jin.global_position.distance_to(p0) < 60.0 and lo.qtd("gui_marco") == 0, "marco: voltou")
	# tesouro, contrato, pá
	_da("bar_guardanapo")
	_ok(ef.usa("bar_guardanapo") == "" and ef.alvo() != null, "esconderijo marcado")
	await _dorme(0.5)
	await _foto("u_seta")
	hud.top.open_map()
	await _dorme(1.6)
	await _foto("u_mapa")
	hud.top._map.fechar()
	jin.global_position = Vector2(ef.g.tesouro[0], ef.g.tesouro[1])
	await _dorme(0.4)
	_ok(ef.g.tesouro == null and lo.chao.size() > 0, "achou as moedas (%d discos)" % lo.chao.size())
	await _foto("u_achou")
	_da("gui_contrato")
	_ok(ef.usa("gui_contrato") == "", "contrato")
	jin.global_position = _livre(Vector2(ef.g.fera[1], ef.g.fera[2]) + Vector2(0, 160))
	await _dorme(0.8)
	_ok(ef._fera != null, "a fera apareceu")
	var mo0 := lo.moedas
	if ef._fera != null:
		await _foto("u_fera")
		m.monsters.damage(ef._fera, 1e7, 1, 0, 0, "luta")
	await _dorme(1.0)
	_ok(lo.moedas >= mo0 + 80 and ef.g.fera == null, "contrato pago")
	_ok(ef.nao("gui_contrato") != "", "só um por dia")
	lo.add_to_bag({"k": "emp_pa", "q": "c"})
	ef._px_monte = 0.0
	await _dorme(0.4)
	_ok(ef._montes.size() == 1, "montinho apareceu")
	if ef._montes.size() > 0:
		jin.global_position = ef._montes[0].p
		await _dorme(1.6)
		_ok(ef._montes.size() == 0, "cavou")
	# pó de diamante
	lo.add_to_bag({"k": "elmo", "q": "c"})
	_da("joi_po")
	var ie := -1
	for q in Loot.N:
		if lo.bag[q] != null and lo.bag[q].k == "elmo":
			ie = q
	_ok(ef.lapida(ie) == "" and lo.bag[ie].q == "a", "pó de diamante")
	# passe e cidade: presentes
	_da("ban_passe", 5)
	v.last_hit = -99.0
	_ok(ef.usa("ban_passe") == "", "carruagem")
	await _espera_sala("reino")
	await _dorme(1.5)
	_ok(it.sala == "reino", "carruagem: chegou ao Reino")
	_da("alf_lenco")
	_ok(await _na_loja("lojas_padaria_frente"), "na padaria")
	var a0 := int(m.missoes.afin.get("otto", 0))
	_ok(ef.usa("alf_lenco") == "" and int(m.missoes.afin.get("otto", 0)) == a0 + 20, "presente para o Otto")
	await _dorme(0.4)
	await _foto("u_presente")
	_da("gui_volta")
	_ok(ef.usa("gui_volta") == "", "pergaminho de volta")
	await _dorme(1.5)
	await _foto("u_aro")
	await _dorme(4.0)
	_ok(it.sala == "reino" and jin.global_position.distance_to(Interior.REINO + Vector2(6640, 7717)) < 120.0, "na porta da Guilda")
	# caverna: mapa, bússola, corda, morcego
	it.vai("bosque", it.gruta.BOCA + Vector2(0, 60), 4)
	await _espera_sala("")
	await _dorme(2.0)
	it.gruta.entra("gruta1")
	await _espera_sala("gruta1")
	await _dorme(2.5)
	await _foto("u_gruta_tocha")
	lo.add_to_bag({"k": "emp_mapa1", "q": "c"})
	lo.add_to_bag({"k": "emp_bussola", "q": "c"})
	await _dorme(0.5)
	hud.top.open_map()
	await _dorme(2.0)
	_ok(hud.top._map.lugar == "gruta1", "mapa das galerias")
	await _foto("u_mapa_gruta")
	hud.top._map.fechar()
	_ok(ef.alvo() != null, "bússola aponta a saída")
	_da("emp_corda")
	_ok(ef.usa("emp_corda") == "", "corda")
	await _dorme(6.0)
	_ok(it.sala == "", "corda: saiu da caverna (%s)" % it.sala)
	# salva e lê
	_da("ban_seguro")
	ef.usa("ban_seguro")
	ef.grava()
	var j = JSON.parse_string(FileAccess.get_file_as_string(ef.ARQ))
	_ok(j is Dictionary and j.ativos.has("ban_seguro"), "o seguro fica guardado")
	print(ef.livro())
