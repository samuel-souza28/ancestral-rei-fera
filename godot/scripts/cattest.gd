extends "res://scripts/picotest.gd"
# --cattest=pasta: a trilha no Bosque, a Catarata de Cristal, a caverna e a volta; de dia e de noite.
var to: Torre
var it: Interior


func _p(s: String, x: float, y: float) -> Vector2:
	return Interior.mundo(s, Vector2(x, y))


func _espera(s: String, lim := 14.0) -> bool:
	while lim > 0.0 and not (it.sala == s and it._passa.is_empty() and not jin.special):
		await _dorme(0.1)
		lim -= 0.1
	return it.sala == s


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
	var so := OS.get_environment("SO")
	if OS.get_environment("CINE") != "":
		await _cine()
		return
	m.solar.set_mode("day")
	to._vista = {"mirante": true}
	if so == "":
		jin.global_position = Vector2(7770, 1250)
		jin._cam.reset_smoothing()
		await _dorme(4.0)
		await _foto("01_trilha_lago")
		_ok(to._vista.has("trilha"), "aviso da trilha")
		for q in [Vector2(7770, 1500), Vector2(7812, 1650), Vector2(7812, 1740), Vector2(7780, 1900), Vector2(7780, 2230), Vector2(7826, 2300), Vector2(7826, 2380), Vector2(7750, 2520), Vector2(7745, 2650), Vector2(7900, 2920), Vector2(8250, 2960), Vector2(8600, 2960), Vector2(8880, 2960)]:
			_ok(await _vai(q, 14.0), "trilha %s" % q)
		await _dorme(1.0)
		await _foto("02_vao")
		m.solar.set_mode("night")
		await _dorme(2.0)
		await _foto("03_vao_noite")
		m.solar.set_mode("day")
		await _dorme(1.8)
		hud.stick_vector = Vector2(1, 0)
		var lim := 5.0
		while it._passa.is_empty() and lim > 0.0:
			await _dorme(0.05)
			lim -= 0.05
		hud.stick_vector = Vector2.ZERO
		await _dorme(4.2)
		await _foto("04_apresenta")
		_ok(await _espera("catarata"), "chegou à catarata")
	else:
		to._vista["catarata"] = true
		to._vista["caverna"] = true
		jin.global_position = _p("catarata", 120, 1318)
		to.sincroniza()
		jin._cam.reset_smoothing()
		await _dorme(2.0)
	_ok(it.sala == "catarata" and to.ativo, "sala ligada")
	await _foto("05_chegada")
	if OS.get_environment("SO") == "2":
		await _pedras()
		return
	var rota := [[300, 1270], [430, 1130], [370, 950], [440, 830], [600, 740], [800, 665]]
	for q in rota:
		_ok(await _vai(_p("catarata", q[0], q[1])), "margem %s" % str(q))
	await _dorme(0.6)
	await _foto("06_perto_da_queda")
	hud.stick_vector = Vector2(0.35, -1)
	var l2 := 5.0
	while it._passa.is_empty() and l2 > 0.0:
		await _dorme(0.05)
		l2 -= 0.05
	hud.stick_vector = Vector2.ZERO
	_ok(await _espera("caverna"), "entrou na caverna")
	await _dorme(1.2)
	await _foto("07_caverna")
	for q in [[760, 900], [1100, 760], [1285, 720]]:
		_ok(await _vai(_p("caverna", q[0], q[1])), "caverna %s" % str(q))
	await _dorme(0.6)
	await _foto("08_altar")
	for q in [[1300, 1100], [1950, 1180], [2150, 900]]:
		_ok(await _vai(_p("caverna", q[0], q[1])), "caverna %s" % str(q))
	await _foto("09_poco")
	for q in [[1950, 1180], [1200, 1100], [600, 1000], [400, 910]]:
		_ok(await _vai(_p("caverna", q[0], q[1])), "volta %s" % str(q))
	hud.stick_vector = Vector2(-1, 0)
	l2 = 5.0
	while it._passa.is_empty() and l2 > 0.0:
		await _dorme(0.05)
		l2 -= 0.05
	hud.stick_vector = Vector2.ZERO
	_ok(await _espera("catarata"), "saiu da caverna")
	for q in [[800, 670], [600, 740], [440, 830], [370, 950], [430, 1130], [560, 1290], [900, 1310], [1300, 1330], [1620, 1295], [1780, 1262], [1950, 1236], [2110, 1150], [2300, 1000]]:
		if q[0] == 2300:                         # no caminho ele passa pelo lugar da memória
			await _lembra()
		_ok(await _vai(_p("catarata", q[0], q[1])), "ponte e clareira %s" % str(q))
		if q[0] == 1300:
			await _foto("10_frente_do_lago")
		if q[0] == 1780:
			await _foto("11_ponte")
	await _dorme(0.8)
	await _foto("12_clareira")
	# não anda na água nem sobe o paredão
	for q in [[1300, 950], [900, 900], [1900, 900], [1750, 1150], [300, 500], [1300, 400], [2300, 600]]:
		_ok(it._barra("catarata", _p("catarata", q[0], q[1]).x, _p("catarata", q[0], q[1]).y), "barrado %s" % str(q))
	m.solar.set_mode("night")
	await _dorme(2.2)
	await _foto("13_clareira_noite")
	jin.global_position = _p("catarata", 1010, 1320)
	jin._cam.reset_smoothing()
	await _dorme(1.2)
	await _foto("14_lago_noite")
	jin.global_position = _p("catarata", 600, 740)
	jin._cam.reset_smoothing()
	await _dorme(1.2)
	await _foto("15_queda_noite")
	if OS.get_environment("FILME") != "":
		m.solar.set_mode("day")
		await _dorme(2.0)
		for i in 60:
			await _foto("f_%03d" % i)
	for q in [[440, 830], [370, 950], [430, 1130], [300, 1290], [60, 1318]]:
		_ok(await _vai(_p("catarata", q[0], q[1])), "saída %s" % str(q))
	hud.stick_vector = Vector2(-1, 0)
	l2 = 5.0
	while it._passa.is_empty() and l2 > 0.0:
		await _dorme(0.05)
		l2 -= 0.05
	hud.stick_vector = Vector2.ZERO
	_ok(await _espera("", 16.0) and not to.ativo, "voltou ao Bosque")
	await _dorme(1.5)
	_ok(jin.global_position.distance_to(Catarata.SAIDA) < 60.0 and m.monsters.process_mode != Node.PROCESS_MODE_DISABLED, "Bosque ligado de novo")
	await _foto("16_volta")
	print("FIM catarata, erros: ", erros)
	get_tree().quit(1 if erros else 0)


func _lembra() -> void:
	var le: Lembranca = it.catarata.lembranca
	hud.stick_vector = (Vector2(_p("catarata", 2200, 1080)) - jin.global_position).normalized()
	var l := 6.0
	while not le.ativa and l > 0.0:
		await _dorme(0.05)
		l -= 0.05
	hud.stick_vector = Vector2.ZERO
	_ok(le.ativa, "a memória começou")
	for d in [[0, 3.6], [1, 3.0], [2, 3.4], [2, 7.2], [3, 1.6], [4, 2.4]]:
		var m2 := 30.0
		while (le.fala < d[0] or le._t < d[1]) and m2 > 0.0:
			await _dorme(0.05)
			m2 -= 0.05
		await _foto("lembra_%d_%d" % [d[0], int(d[1])])
	var m3 := 20.0
	while le.ativa and m3 > 0.0:
		await _dorme(0.1)
		m3 -= 0.1
	_ok(not le.ativa and to._vista.has("lembranca") and not jin.special and hud.visible and jin.modulate == Color.WHITE, "a memória acabou e foi guardada")


# CINE=1 com --write-movie: chegada, queda, caverna e a noite, para o vídeo
func _cine() -> void:
	if OS.get_environment("CINE") in ["2", "3"]:          # 1: só o som (--write-movie); 2: os quadros, na resolução da janela
		DirAccess.make_dir_recursive_absolute("/tmp/cine")
		RenderingServer.frame_post_draw.connect(func(): get_viewport().get_texture().get_image().save_jpg("/tmp/cine/q%05d.jpg" % Engine.get_process_frames(), 0.93))
	var som := GameAudio.new()
	som.main = m
	add_child(som)
	som.on_game_start()
	m.solar.set_mode("day")
	to._vista = {"mirante": true, "trilha": true, "caverna": true}
	if OS.get_environment("CINE") == "4":          # os passos: andar e correr no Bosque, ponte e a memória
		for c in [[Vector2(1300, 1000), false], [Vector2(5500, 3330), false], [Vector2(5500, 3330), true]]:
			jin.global_position = c[0]
			jin._cam.reset_smoothing()
			hud.run_held = c[1]
			print("PISO ", som.piso(), " ", Engine.get_process_frames())
			await _empurra(Vector2(1, 0), 2.6)
		hud.run_held = false
		to._vista["catarata"] = true
		jin.global_position = _p("catarata", 1600, 1290)
		to.sincroniza()
		jin._cam.reset_smoothing()
		await _dorme(0.4)
		for q in [[1780, 1262], [1950, 1236], [2200, 1080]]:
			print("PISO ", som.piso(), " ", Engine.get_process_frames())
			await _vai(_p("catarata", q[0], q[1]), 5.0)
		while it.catarata.lembranca.ativa:
			await _dorme(0.2)
		await _dorme(1.0)
		get_tree().quit()
		return
	if OS.get_environment("CINE") == "3":          # só a ponte, de dia
		to._vista["catarata"] = true
		jin.global_position = _p("catarata", 1360, 1290)
		to.sincroniza()
		jin._cam.reset_smoothing()
		await _dorme(1.5)
		print("CORTE ", Engine.get_process_frames())
		for q in [[1500, 1292], [1620, 1295], [1780, 1262]]:
			await _vai(_p("catarata", q[0], q[1]))
		await _dorme(4.0)
		for q in [[1950, 1236], [2110, 1150]]:
			await _vai(_p("catarata", q[0], q[1]))
		await _dorme(1.0)
		get_tree().quit()
		return
	jin.global_position = Catarata.SAIDA
	jin._cam.reset_smoothing()
	await _dorme(0.4)
	await _empurra(Vector2(1, 0), 1.0)
	print("CORTE ", Engine.get_process_frames())
	await _espera("catarata", 20.0)
	await _dorme(0.5)
	for q in [[430, 1130], [370, 950], [440, 830], [600, 740], [800, 665]]:
		await _vai(_p("catarata", q[0], q[1]))
	await _dorme(0.8)
	for q in [[846, 642], [850, 611]]:
		await _vai(_p("catarata", q[0], q[1]), 3.0)
	await _dorme(1.0)
	await _empurra(Vector2(0.1, -1), 0.9)
	await _espera("caverna")
	for q in [[640, 900], [760, 742], [930, 738], [1100, 770], [1285, 720]]:
		await _vai(_p("caverna", q[0], q[1]))
	await _dorme(1.8)
	m.solar.set_mode("night")
	it.vai("catarata", _p("catarata", 851, 609), 2, Color(0, 0, 0), 0.4, 0.4)
	await _espera("catarata")
	await _dorme(0.4)
	for q in [[850, 645], [800, 672], [640, 745]]:
		await _vai(_p("catarata", q[0], q[1]))
	it.vai("catarata", _p("catarata", 1450, 1320), 2, Color(0, 0, 0), 0.4, 0.4)
	await _dorme(1.0)
	for q in [[1620, 1295], [1780, 1262], [1950, 1236], [2110, 1150], [2300, 1000]]:
		await _vai(_p("catarata", q[0], q[1]))
	await _dorme(2.0)
	get_tree().quit()


# SO=2: pedras, tronco, capim e poças. Nenhuma pedra pode ser atravessada; o Jin tenta entrar nelas pelos quatro lados
func _pedras() -> void:
	for s in ["catarata", "caverna"]:
		for q in it._pecas[s]:
			_ok(it._barra(s, q.pos.x, q.pos.y), "%s %s bate" % [s, q.nome])
	for q in [["r1", 176, 1200, Vector2(0, -1)], ["r1b", 172, 960, Vector2(0, 1)], ["r8", 2348, 930, Vector2(0, -1)], ["tronco", 1190, 1330, Vector2(0.2, 1)], ["tronco2", 1250, 1405, Vector2(-1, 0)], ["r4", 1479, 1290, Vector2(0, -1)]]:
		jin.global_position = _p("catarata", q[1], q[2])
		jin._cam.reset_smoothing()
		hud.stick_vector = (q[3] as Vector2).normalized()
		await _dorme(1.6)
		hud.stick_vector = Vector2.ZERO
		await _dorme(0.7)
		await _foto("p_" + str(q[0]))
		_ok(not it._barra("catarata", jin.global_position.x, jin.global_position.y), "%s: parou fora (%s)" % [q[0], Interior.na_arte("catarata", jin.global_position)])
	for q in [[2250, 1000, "clareira"], [800, 1260, "beira"], [1960, 760, "pedras_d"], [600, 740, "pedras_e"], [640, 1010, "margem"], [2400, 930, "canto_d"], [120, 900, "canto_e"], [2250, 1300, "baixo_d"], [640, 1230, "caminho"], [300, 860, "alto"]]:
		jin.global_position = _p("catarata", q[0], q[1])
		jin._cam.reset_smoothing()
		await _dorme(1.2)
		await _foto("p_" + str(q[2]))
	jin.global_position = _p("catarata", 800, 668)
	jin._cam.reset_smoothing()
	await _dorme(1.0)
	await _foto("a_antes")
	for q in [[846, 640], [850, 616], [851, 609]]:
		_ok(await _vai(_p("catarata", q[0], q[1]), 2.5), "cortina %s" % str(q))
		await _foto("a_%d" % q[1])
	await _dorme(0.8)
	await _foto("a_dentro")
	for q in [[850, 640], [885, 655]]:
		_ok(await _vai(_p("catarata", q[0], q[1]), 6.0), "regato %s" % str(q))
	await _dorme(0.15)
	await _foto("a_regato")
	m.solar.set_mode("night")
	await _dorme(2.0)
	await _foto("a_noite")
	m.solar.set_mode("day")
	for q in [[1500, 1290, "ponte"], [1790, 1262, "ponte2"]]:
		jin.global_position = _p("catarata", q[0], q[1])
		jin._cam.reset_smoothing()
		await _dorme(1.0)
		await _foto("p_" + str(q[2]))
	for i in 8:
		await _dorme(0.35)
		await _foto("w_%d" % i)
	it.vai("caverna", _p("caverna", 700, 1330), 2, Color(0, 0, 0), 0.3, 0.3)
	_ok(await _espera("caverna"), "caverna")
	hud.stick_vector = Vector2(1, 0.0)
	await _dorme(1.4)
	hud.stick_vector = Vector2.ZERO
	await _dorme(0.4)
	await _foto("p_rocha_c")
	for q in [[760, 1160], [930, 1165]]:
		_ok(await _vai(_p("caverna", q[0], q[1])), "poça %s" % str(q))
	await _foto("p_poca")
	for q in [[1100, 1000], [940, 735], [800, 735]]:
		_ok(await _vai(_p("caverna", q[0], q[1])), "poça %s" % str(q))
	await _foto("p_poca2")
	_ok(await _vai(_p("caverna", 480, 900)), "junto da queda")
	await _dorme(0.5)
	await _foto("p_queda")
	print("FIM pedras, erros: ", erros)
	get_tree().quit()
