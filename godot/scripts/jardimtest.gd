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
		_ok(not it.blocked_at(jin.global_position.x, jin.global_position.y), "parou no lugar certo %s" % Interior.na_arte("colina", jin.global_position).round())
	# pedras: por trás e contra cada lado
	var lista := [["colina", Jardim.PEDRA_COLINA[0], 27.0, 70.0]]
	for q in Jardim.PEDRAS:
		if q[3] != "":
			lista.append(["jardim", q[0], q[2], q[1]])
	var i := 0
	for q in lista:
		if it.sala != q[0]:
			it.poe(q[0])
		var e := 90.0 / float(Interior.SALAS[q[0]][1])
		var c: Vector2 = q[1]
		for d in [[Vector2(0, -1), "tras"], [Vector2(0, 1), "frente"], [Vector2(-1, 0), "esq"], [Vector2(1, 0), "dir"]]:
			var ini: Vector2 = c + d[0] * (Vector2(q[3], q[2]) + Vector2(e, e) * 0.45)
			jin.global_position = _p(q[0], ini.x, ini.y)
			if it.blocked_at(jin.global_position.x, jin.global_position.y):
				continue
			jin._cam.reset_smoothing()
			await _empurra(-(d[0] as Vector2), 0.8)
			var r: Vector2 = (Interior.na_arte(q[0], jin.global_position) - c) / Vector2(q[3], q[2])
			_ok(r.length() > 0.98 and r.dot(d[0]) > 0.0, "pedra %d barra: %s" % [i, d[1]])
			if i == 0 or d[1] == "tras":
				await _dorme(0.6)
				await _foto("p%d_%s" % [i, d[1]])
		i += 1
	it.poe("colina")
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
	_ok(it.sala == "salao" and not jin.special, "ficou no salão")
	print("FIM jardim, erros: ", erros)
	get_tree().quit(1 if erros else 0)
