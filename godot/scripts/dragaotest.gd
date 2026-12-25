extends "res://scripts/picotest.gd"
# --dragaotest=pasta: a Prova do Dragão inteira (voo, chegada, golpes, chama âmbar, escamas e despedida). LUZ=night para a noite.
var it: Interior
var D: Dragao


func _fala(n := "") -> void:
	var lim := 40
	while hud.talk.open and lim > 0:
		await _dorme(0.25)
		if n != "" and lim == 40:
			await _foto(n)
		hud.talk.next_line()
		lim -= 1
		await _dorme(0.05)


func _ate(e: String, lim := 40.0) -> bool:
	while lim > 0.0 and D.estado != e:
		await _dorme(0.05)
		lim -= 0.05
	return D.estado == e


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	D = Dragao.current
	m.solar.set_mode("night" if OS.get_environment("LUZ") == "night" else "day")
	m.torre._vista = {"mirante": true, "salao": true, "lab": true, "estante": true, "jardim": true, "colina": true, "colina_conversa": true}
	jin.global_position = Interior.mundo("colina", Vector2(1250, 800))
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	m.train.feral.feral = true
	await _dorme(2.5)
	_ok(it.sala == "colina", "na colina")
	_ok(D.pode() and hud._drag_btn.visible, "botão da prova")
	await _foto("00_botao")
	var z: float = jin._cam.zoom.x
	hud._drag_btn.pressed.emit()
	await _dorme(0.3)
	await _fala()
	_ok(D.estado == "chega", "a chegada começou")
	var ck := 0
	while D.estado == "chega":
		await get_tree().process_frame
		if D.te >= 0.9 + ck * (0.2 if OS.get_environment("PASSO") == "" else float(OS.get_environment("PASSO"))):
			await _foto("03_chega_%02d" % ck)
			ck += 1
	await _ate("rugido")
	await _dorme(1.5)
	await _foto("04_rugido")
	_ok(await _ate("fala"), "conversa")
	await _dorme(0.8)
	await _fala("05_fala")
	_ok(D.estado == "luta" and not jin.special, "a luta começou")
	var v: Vitals = hud.vitals
	v.v.hp = v.mx.hp
	if OS.get_environment("SO") != "":                       # SO=6,8 filma só esses golpes (índices de ORDEM), 15 quadros por segundo
		for n in OS.get_environment("SO").split(","):
			D._n = int(n)
			D.golpe = ""
			D._pausa = 0.05
			var i := 0
			while D._n == int(n):
				await get_tree().process_frame
				_so_vida(v)
				await _foto("f%02d_%03d" % [int(n), i])
				i += 1
		print("FIM erros=%d" % erros)
		get_tree().quit()
		return
	var vistos := {}
	var fps := 0.0
	var pq := 0
	var caiu := false
	while D.estado == "luta":
		await get_tree().process_frame
		fps += get_process_delta_time()
		pq += 1
		_so_vida(v)
		if D.golpe != "":
			var k := "%s%d" % [D.golpe, int(D.tg / 0.55)]
			if not vistos.has(k):
				vistos[k] = true
				print("cam ", k, " jin ", jin.global_position.round(), " extra ", jin.cam_extra.round(), " off ", jin._cam.offset.round(), " centro ", jin._cam.get_screen_center_position().round(), " z ", jin._cam.zoom.y, " _cam ", D._cam)
				await _foto("06_%s" % k)
		if D._n == 1 and not vistos.has("bola") and D.golpe == "":
			vistos["bola"] = true
			var h: float = v.v.hp
			_ok(D.bola({"x": D.beira().x, "y": D.beira().y - 20.0, "z": 30.0}), "a bola de fogo bate no peito")
			_ok(D.estado == "luta", "e o dragão é imune")
			jin.global_position = Interior.mundo("colina", Vector2(1010, 660))
			_ok(m.monsters.hit_arc(90, 1.0, 1.0, "garras", 100.0) > 0, "o golpe de perto alcança a pata")
			await _dorme(0.2)
			await _foto("07_imune")
			jin.global_position = Interior.mundo("colina", Vector2(1250, 830))
		if D._n == 3 and not caiu and D.golpe == "":
			caiu = true
			v.v.hp = 2.0
			m.monsters.inv = 0.0
			D._fere(400.0, Vector2(0, 60))
			_ok(v.v.hp >= 1.0 and D._socorro > 0.0, "o Jin não cai: o Júpiter o levanta")
			await _dorme(0.5)
			await _foto("08_levanta")
	print("quadros por segundo na luta: %.1f" % (pq / maxf(0.01, fps)))
	_ok(D.estado == "chama", "a chama âmbar acendeu")
	await _dorme(1.2)
	await _foto("09_chama")
	D.bola({"x": D.beira().x, "y": D.beira().y - 20.0, "z": 30.0})
	_ok(D.estado == "ferido", "a chama feriu o dragão")
	await _dorme(0.35)
	await _foto("10_ferido")
	await _ate("fala2")
	await _dorme(0.5)
	await _fala("11_respeito")
	_ok(D.estado == "presente", "as escamas")
	await _dorme(1.6)
	await _foto("12_escamas_a")
	await _dorme(1.6)
	await _foto("12_escamas_b")
	await _ate("adeus")
	await _dorme(0.4)
	await _fala()
	await _ate("parte")
	for k in 22:
		await _dorme(0.25)
		await _foto("13_parte_%02d" % k)
	_ok(await _ate(""), "acabou")
	await _dorme(0.6)
	_ok(absf(jin._cam.zoom.x - z) < 0.01 and hud.visible and not jin.special, "a câmera e os botões voltaram")
	_ok(m.torre._vista.has("escamas_dragao"), "as escamas ficaram guardadas")
	_ok(Loot.DO_DRAGAO.all(func(k): return m.loot.tem(k)) and m.torre._vista.has("pecas_dragao"), "as cinco peças lendárias estão com o Jin")
	_ok(m.jupiter.position.distance_to(Interior.mundo("colina", Jardim.JUPITER)) < 2.0, "o Júpiter voltou ao lugar")
	await _foto("14_fim")
	print("FIM erros=%d" % erros)
	get_tree().quit()


func _so_vida(v: Vitals) -> void:
	if v.v.hp < v.mx.hp * 0.3 and D._socorro <= 0.0 and D._n != 3:
		v.v.hp = v.mx.hp
