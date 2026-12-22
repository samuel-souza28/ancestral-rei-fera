extends "res://scripts/picotest.gd"
# --interiortest=pasta: o Jin entra pela porta dupla, anda pelo salão, abre a estante, sobe ao laboratório, desce e sai.
var to: Torre
var it: Interior


func _p(s: String, x: float, y: float) -> Vector2:
	return Interior.mundo(s, Vector2(x, y))


func _empurra(v: Vector2, s: float) -> void:
	hud.stick_vector = v
	await _dorme(s)
	hud.stick_vector = Vector2.ZERO


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	to = m.torre
	it = to.interior
	m.solar.set_mode("day")
	to._vista = {"mirante": true}
	it._abre = false
	it._k_est = 0.0
	jin.global_position = to.soleira() + Vector2(0, 90)
	to.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(2.0)
	await _foto("1_porta")
	await _empurra(Vector2(0, -1), 1.6)
	await _dorme(0.8)
	_ok(it.sala == "salao" and not jin.special, "entrou no salão")
	await _dorme(1.8)
	await _foto("2_entrada")
	_ok(await _vai(_p("salao", 672, 480)), "andou até o tapete")
	await _dorme(2.5)
	await _foto("3_tapete")
	_ok(await _vai(_p("salao", 672, 300)), "chegou ao nicho")
	await _empurra(Vector2(0, -1), 1.6)
	await _foto("4_estante_abrindo")
	await _dorme(2.0)
	_ok(it._k_est >= 1.0, "a estante abriu")
	await _foto("5_porta_branca")
	_ok(await _vai(_p("salao", 420, 440)), "foi para a esquerda")
	await _vai(_p("salao", 392, 525))
	await _empurra(Vector2(-1, 0.1), 0.9)
	await _foto("6_mapas")
	_ok(await _vai(_p("salao", 672, 400)), "voltou ao meio")
	_ok(await _vai(_p("salao", 900, 480)), "chegou perto da coruja")
	for k in 4:
		await _foto("7_coruja_%d" % k)
		await _dorme(0.12)
	await _dorme(3.0)
	await _foto("7_coruja_calma")
	# colisão: tenta atravessar as peças e a mureta
	for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -0.3), Vector2(1, -0.4)]:
		await _empurra(d.normalized(), 1.6)
		_ok(not it.blocked_at(jin.global_position.x, jin.global_position.y), "parou no lugar certo %s" % Interior.na_arte("salao", jin.global_position).round())
	jin.global_position = _p("salao", 1000, 500)
	_ok(await _vai(_p("salao", 1160, 465)), "chegou ao pé da escada")
	await _foto("8_escada")
	_ok(await _vai(_p("salao", 1158, 405)), "primeiro degrau")
	await _empurra(Vector2(-0.61, -0.79), 1.1)
	await _foto("9_subindo")
	await _empurra(Vector2(-0.61, -0.79), 2.2)
	await _dorme(1.0)
	_ok(it.sala == "lab", "subiu ao laboratório")
	await _dorme(2.0)
	await _foto("10_lab")
	jin.global_position = _p("lab", 1420, 640)
	await _dorme(2.2)
	await _foto("10_corrente")
	jin.global_position = _p("lab", 1500, 1100)
	_ok(await _vai(_p("lab", 1300, 1260)), "beirada da frente")
	await _dorme(2.0)
	await _foto("10_parede")
	_ok(await _vai(_p("lab", 1288, 1010)), "frente da mesa")
	await _empurra(Vector2(0, -1), 0.9)
	await _foto("11_mesa")
	_ok(await _vai(_p("lab", 940, 900)), "lado do caldeirão")
	await _vai(_p("lab", 860, 720))
	await _foto("12_janela")
	m.solar.set_mode("night")
	await _dorme(2.5)
	await _foto("13_noite")
	_ok(await _vai(_p("lab", 1000, 640)), "bancadas")
	await _foto("14_noite_fundo")
	_ok(await _vai(_p("lab", 1700, 760)), "lado do cristal")
	await _vai(_p("lab", 1960, 850))
	await _foto("15_cristal")
	# guardar e continuar aqui dentro
	it.poe("")
	to._liga(false)
	to.sincroniza()
	_ok(it.sala == "lab" and to.ativo, "continua no laboratório ao carregar")
	_ok(await _vai(_p("lab", 1700, 1000)), "soleira do alçapão")
	await _foto("15_soleira")
	jin.global_position = _p("lab", 1740, 1205)
	await _empurra(Vector2(1, -0.45), 1.4)
	_ok(it.sala == "lab", "não cai pela borda de fora")
	jin.global_position = _p("lab", 1300, 1270)
	await _dorme(2.5)
	await _foto("15_parede_noite")
	jin.global_position = _p("lab", 1710, 1000)
	await _dorme(0.3)
	await _empurra(Vector2(0.86, 0.5), 1.6)
	await _dorme(1.0)
	_ok(it.sala == "salao", "desceu pela escada")
	await _foto("16_desceu")
	await _empurra(Vector2(0.61, 0.79), 3.4)
	await _foto("17_noite_salao")
	jin.global_position = _p("salao", 672, 640)
	await _empurra(Vector2(0, 1), 1.2)
	await _dorme(1.6)
	_ok(it.sala == "" and to.ativo and Torre.AREA.has_point(jin.global_position), "saiu para o pico")
	await _foto("18_fora")
	jin.global_position = _p("salao", 640, 420); to.sincroniza(); jin._cam.reset_smoothing()
	await _dorme(3.2)
	await _foto("19_coruja_perto")
	it.vai("", to.soleira() + Vector2(0, 46), 4)
	await _dorme(2.0)
	_ok(await _vai(to.soleira() + Vector2(0, 200)), "anda no pico")
	print("FIM interior, erros: ", erros)
	get_tree().quit(1 if erros else 0)
