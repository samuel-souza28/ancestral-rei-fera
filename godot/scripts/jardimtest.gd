extends "res://scripts/picotest.gd"
# --jardimtest=pasta: porta branca, jardim, escada, colina e a volta; de dia e de noite.
var to: Torre
var it: Interior


func _p(s: String, x: float, y: float) -> Vector2:
	return Interior.mundo(s, Vector2(x, y))


func _empurra(v: Vector2, s: float) -> void:
	hud.stick_vector = v
	await _dorme(s)
	hud.stick_vector = Vector2.ZERO


func _espera(s: String, lim := 14.0) -> bool:
	while lim > 0.0 and not (it.sala == s and it._passa.is_empty()):
		await _dorme(0.1)
		lim -= 0.1
	return it.sala == s


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	to = m.torre
	it = to.interior
	m.solar.set_mode("day")
	to._vista = {"mirante": true, "salao": true, "lab": true, "estante": true}
	it._abre = true
	it._k_est = 1.0
	jin.global_position = _p("salao", 672, 330)
	to.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(2.0)
	hud.stick_vector = Vector2(0, -1)
	var lim := 6.0
	while it._passa.is_empty() and lim > 0.0:
		await _dorme(0.05)
		lim -= 0.05
	hud.stick_vector = Vector2.ZERO
	_ok(lim > 0.0, "a porta branca abriu")
	while it._k_pb < 0.5:
		await get_tree().process_frame
	await _foto("1_luz_a")
	while it.sala == "salao" and it._k_pb < 0.95:
		await get_tree().process_frame
	await _foto("1_luz_b")
	_ok(await _espera("jardim"), "chegou ao jardim")
	await _dorme(1.6)
	await _foto("2_chegada")
	_ok(await _vai(_p("jardim", 360, 400)), "desceu o caminho")
	await _foto("3_caminho")
	_ok(await _vai(_p("jardim", 660, 460)), "frente do lago")
	await _dorme(1.5)
	await _foto("4_lago")
	_ok(await _vai(_p("jardim", 620, 520)), "no meio das flores")
	await _foto("5_flores")
	for d in [Vector2(-1, 0.6), Vector2(1, 1), Vector2(1, -0.2), Vector2(-0.4, -1)]:
		await _empurra(d.normalized(), 2.5)
		_ok(not it.blocked_at(jin.global_position.x, jin.global_position.y), "parou no lugar certo %s" % Interior.na_arte("jardim", jin.global_position).round())
	jin.global_position = _p("jardim", 1000, 420)
	_ok(await _vai(_p("jardim", 1088, 300)), "pé da escada")
	await _foto("6_escada")
	await _empurra(Vector2(0.1, -1), 4.0)
	_ok(await _espera("colina"), "subiu para a colina")
	await _dorme(1.5)
	await _foto("7_colina")
	_ok(await _vai(_p("colina", 900, 1260)), "caminho da colina")
	_ok(await _vai(_p("colina", 1298, 1200)), "degraus")
	_ok(await _vai(_p("colina", 1290, 860)), "topo")
	await _dorme(3.0)
	await _foto("8_topo")
	_ok(await _vai(_p("colina", 1290, 700)), "beira do norte")
	await _dorme(2.0)
	await _foto("9_vista")
	for d in [Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(0.5, 1)]:
		await _empurra(d.normalized(), 3.0)
		_ok(not it.blocked_at(jin.global_position.x, jin.global_position.y), "parou no lugar certo %s lobo %s" % [Interior.na_arte("colina", jin.global_position).round(), Interior.na_arte("colina", Vector2(it.jardim.lobo.x, it.jardim.lobo.y)).round()])
	# Júpiter, Lobo e a conversa do livro
	await _dorme(2.0)
	var jp: Jupiter = m.jupiter
	var lb: Lobo = it.jardim.lobo
	_ok(jp.position.distance_to(_p("colina", 1190, 746)) < 2.0, "Júpiter no alto da colina")
	_ok(lb.visible and lb.state != "absent", "Lobo no alto da colina (%s)" % lb.state)
	jin.global_position = _p("colina", 1290, 900)
	jin._cam.reset_smoothing()
	await _dorme(6.0)
	await _foto("20_os_dois")
	_ok(await _vai(_p("colina", 1290, 800)), "chegou perto do Júpiter")
	await _dorme(0.6)
	_ok(jp.near() and hud.com_quem() == "jupiter" and hud.balao, "botão de falar")
	await _foto("21_botao")
	for d in [Vector2(-1, -0.4), Vector2(0, -1)]:
		await _empurra(d, 0.9)
		_ok(jin.global_position.distance_to(jp.position) > 13.0, "não atravessa o Júpiter")
	lb.q.clear()                                      # Lobo parado bem na frente: o Jin empurra e passa
	lb.set_level(0)
	lb.x = _p("colina", 1420, 830).x
	lb.y = _p("colina", 1420, 830).y
	jin.global_position = _p("colina", 1230, 835)
	await _empurra(Vector2(1, 0), 4.0)
	_ok(Interior.na_arte("colina", jin.global_position).x > 1480.0, "o Lobo abriu caminho %s" % Interior.na_arte("colina", jin.global_position).round())
	jin.global_position = _p("colina", 1300, 780)
	hud.talk.start()
	_ok(hud.talk.historia, "conversa do livro")
	lb.x = jin.global_position.x + 40.0
	lb.y = jin.global_position.y - 30.0
	for i in hud.talk.script_lines.size():
		if i == 5:
			_ok(lb.x - jin.global_position.x > 150.0, "o Lobo deu espaço")
		await _dorme(2.4 if i in [0, 8, 9, 13, 16] else 0.8)
		if i in [0, 1, 2, 3, 9, 13, 15, 16]:
			await _foto("22_fala_%02d" % i)
		hud.talk.next_line()
	_ok(not hud.talk.open and to._vista.has("colina_conversa"), "a conversa terminou e foi guardada")
	hud.talk.start()
	_ok(hud.talk.open and not hud.talk.historia, "depois, as conversas de sempre")
	hud.talk.close()
	await _dorme(2.0)
	jin.global_position = Vector2(lb.x - 130, lb.y - 6)
	await _empurra(Vector2(1, 0), 0.32)
	_ok(jin.global_position.x < lb.x - 20.0, "não atravessa o Lobo")
	await _foto("23_lobo")
	it.poe("colina")
	await _treino()
	m.solar.set_mode("night")
	jin.global_position = _p("colina", 1290, 780)
	await _dorme(3.0)
	await _foto("10_vista_noite")
	it.jardim._viu = true
	it.poe("")
	to._liga(false)
	to.sincroniza()
	_ok(it.sala == "colina" and to.ativo, "continua na colina ao carregar")
	jin.global_position = _p("colina", 340, 1380)
	await _empurra(Vector2(-0.3, 1), 2.0)
	_ok(await _espera("jardim"), "voltou para o jardim")
	await _dorme(1.5)
	await _foto("11_noite_escada")
	jin.global_position = _p("jardim", 560, 500)
	await _dorme(2.5)
	await _foto("12_noite_flores")
	jin.global_position = _p("jardim", 332, 330)
	await _empurra(Vector2(0, -1), 3.0)
	_ok(await _espera("salao"), "voltou para o salão")
	await _dorme(1.0)
	await _foto("13_salao")
	_ok(m.jupiter.position.x < 9000.0 and not it.jardim.lobo.visible, "Júpiter de volta ao Bosque")
	_ok(it.sala == "salao" and not jin.special, "ficou no salão")
	print("FIM jardim, erros: ", erros)
	get_tree().quit(1 if erros else 0)


func _treino() -> void:
	var tr: LoboTrain = m.train
	var lb: Lobo = it.jardim.lobo
	m.feral.set_feral(false)
	tr.state = "idle"
	jin.global_position = _p("colina", 1330, 830)
	jin._cam.reset_smoothing()
	await _dorme(2.0)
	_ok(tr.lobo == lb, "o treino usa o Lobo da colina")
	m.solar.set_mode("day")
	await _dorme(0.5)
	tr._teste = false
	_ok(not tr.can_start(), "de dia não treina (minuto %d)" % m.solar.current_minute())
	m.solar.set_mode("night")
	await _dorme(1.0)
	tr._teste = true
	_ok(tr.can_start(), "pode treinar")
	tr.requested = true
	await _dorme(1.2)
	_ok(tr.state == "fight", "a luta começou")
	var de := Vector2(lb.x, lb.y)
	for i in 5:
		await _dorme(1.6)
		if i in [1, 3]:
			await _foto("30_luta_%d" % i)
	_ok(de.distance_to(Vector2(lb.x, lb.y)) > 30.0, "o Lobo se movimenta na luta")
	_ok(not it.blocked_at(jin.global_position.x, jin.global_position.y), "o Jin não foi jogado para fora")
	tr.t = 44.9
	var lim := 40.0
	var fotos := {"final": 2.5, "cut": 6.2}
	while tr.state != "done" and lim > 0.0:
		await _dorme(0.2)
		lim -= 0.2
		if fotos.has(tr.state):
			fotos[tr.state] -= 0.2
			if fotos[tr.state] <= 0.0:
				await _foto("31_" + tr.state)
				fotos.erase(tr.state)
				if tr.state == "cut" and not fotos.has("cut2"):
					fotos["cut2"] = 1.0
		if m.feral.feral and not fotos.has("ok"):
			fotos["ok"] = 1.0
			await _dorme(0.8)
			await _foto("32_despertou")
	_ok(m.feral.feral and tr.state == "done", "o Sangue Feral despertou na colina de Gaia")
	await _dorme(3.5)
	_ok(not jin.special and m.jupiter.position.distance_to(_p("colina", 1190, 746)) < 2.0, "Júpiter continua ali")
	await _foto("33_depois")
	_ok(tr.can_start(), "treino livre depois")
	tr._teste = false
	m.feral.set_feral(false)
	tr.state = "idle"
