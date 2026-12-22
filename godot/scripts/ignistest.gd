extends "res://scripts/picotest.gd"
# --ignistest=pasta: fagulha, Ignis aceso, recolhido para a mão, apagado e os tiros; à noite e de dia.
func _dorme(s: float) -> void:              # pelo relógio da magia: aqui a tela roda mais devagar que o tempo real
	var f = m.fire if m else null
	if f == null:
		await get_tree().create_timer(s).timeout
		return
	var ate: float = f.clock + s
	while f.clock < ate:
		await get_tree().process_frame


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	var to: Torre = m.torre
	var f: FireMagic = m.fire
	to._vista = {"mirante": true}
	for c in [["night", "pico", Torre.ORIGEM + Vector2(2560, 2440), 4], ["night", "bosque", Vector2(1500, 1150), 2], ["day", "bosque", Vector2(1500, 1150), 4]]:
		var n := "%s_%s" % [c[0], c[1]]
		m.solar.set_mode(c[0])
		jin.global_position = c[2]
		to.sincroniza()
		jin._cam.reset_smoothing()
		jin.dir = c[3]
		jin._request_idle(c[3])
		await _dorme(2.5)
		await _foto(n + "_0")
		f.mag_press()
		for i in 3:
			await _dorme(0.85)
			await _foto(n + "_1fagulha%d" % i)
		await _dorme(0.75)
		_ok(f.torch.on, n + ": acendeu")
		await _foto(n + "_2acesa")
		f.mag_release()
		await _dorme(1.5)
		await _foto(n + "_3volta")
		var a0: float = f.torch.a
		await _dorme(0.4)
		_ok(absf(f.torch.a - a0) > 0.5, n + ": gira em volta")
		f.mag_press()
		await _dorme(1.0)
		var t: Vector3 = f.tip(false, true)
		print("   na mão: ", Vector2(f.torch.x - t.x, f.torch.y - f.torch.z - t.y + t.z).length(), " volta ", f.torch.volta)
		_ok(Vector2(f.torch.x - t.x, f.torch.y - f.torch.z - t.y + t.z).length() < 1.5, n + ": voltou para a mão")
		await _foto(n + "_4recolhe")
		a0 = f.torch.a
		await _dorme(1.4)
		_ok(absf(f.torch.a - a0) < 0.001 and Vector2(f.torch.x - t.x, f.torch.y - f.torch.z - t.y + t.z).length() < 1.5, n + ": parada na mão")
		await _foto(n + "_5encolhe")
		await _dorme(0.62)
		_ok(not f.torch.on, n + ": apagou")
		await _foto(n + "_6apagou")
		f.mag_release()
		await _dorme(1.0)
		_ok(not f.tem_luz(), n + ": sem luz sobrando")
		# segurar pouco e soltar: a esfera volta a girar
		f.torch_toggle()
		await _dorme(1.0)
		f.mag_press()
		await _dorme(1.2)
		f.mag_release()
		await _dorme(1.2)
		_ok(f.torch.on and f.torch.volta <= 0.0 and f.torch.s > 0.98, n + ": soltou antes e voltou a girar")
		f.torch_toggle()
		await _dorme(0.8)
		# tiros
		jin.dir = 2
		jin._request_idle(2)
		f.mag_press()
		f.mag_release()
		await _dorme(0.24)
		await _foto(n + "_7carga")
		await _dorme(0.35)
		await _foto(n + "_8voo")
		await _dorme(0.75)
		await _foto(n + "_9explode")
		await _dorme(1.5)
	# salão, de dia: penumbra com a fagulha e o tiro
	m.solar.set_mode("day")
	jin.global_position = Interior.mundo("salao", Vector2(560, 560))
	to.sincroniza()
	jin._cam.reset_smoothing()
	jin.dir = 4
	await _dorme(1.5)
	f.mag_press()
	await _dorme(2.6)
	await _foto("salao_fagulha")
	await _dorme(0.6)
	f.mag_release()
	await _dorme(1.0)
	await _foto("salao_acesa")
	f.mag_press()
	await _dorme(3.2)
	f.mag_release()
	await _dorme(0.8)
	jin.dir = 2
	f.mag_press()
	f.mag_release()
	await _dorme(0.6)
	await _foto("salao_tiro")
	print("FIM ignis, erros: ", erros)
	get_tree().quit(1 if erros else 0)
