extends "res://scripts/picotest.gd"
func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	var to: Torre = m.torre
	to._vista = {"mirante": true, "salao": true, "lab": true}
	for h in ["day", "night"]:
		m.solar.set_mode(h)
		to.interior.poe("")
		jin.global_position = to.soleira() + Vector2(0, 420)
		to.sincroniza()
		jin._cam.reset_smoothing()
		await _dorme(2.0)
		await _foto("%s_0" % h)
		jin.global_position = to.soleira() + Vector2(0, 125)
		for i in 5:
			await _dorme(0.42)
			await _foto("%s_%d" % [h, i + 1])
		await _dorme(1.5)
		print("sala: ", to.interior.sala, " erros 0")
		await _foto("%s_9" % h)
	# a ponta da corrente, lá no alto
	m.solar.set_mode("day")
	jin.global_position = Interior.mundo("lab", Vector2(1420, 545))
	to.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(2.0)
	await _foto("topo")
	# desistir: puxa para trás enquanto o Jin anda sozinho
	to.interior.poe("")
	jin.global_position = to.soleira() + Vector2(0, 400)
	to.sincroniza()
	await _dorme(1.5)
	jin.global_position = to.soleira() + Vector2(0, 140)
	var lim := 0.0
	while to._entrando < 0.0 and lim < 4.0:
		await get_tree().process_frame
		lim += get_process_delta_time()
	_ok(lim < 4.0 and lim > 0.7, "começou a entrar sozinho em %.2f s" % lim)
	hud.stick_vector = Vector2(0, 1)
	await _dorme(1.6)
	hud.stick_vector = Vector2.ZERO
	await _dorme(1.0)
	_ok(to.interior.sala == "" and jin.guia == Vector2.ZERO, "puxou para trás e não entrou")
	# volta de longe: entra; sai: fica do lado de fora
	jin.global_position = to.soleira() + Vector2(0, 400)
	await _dorme(1.6)
	jin.global_position = to.soleira() + Vector2(0, 120)
	await _dorme(4.0)
	_ok(to.interior.sala == "salao", "voltou e entrou")
	to.interior.vai("", to.soleira() + Vector2(0, 46), 4)
	await _dorme(4.0)
	_ok(to.interior.sala == "", "saiu e ficou fora")
	await _empurra(Vector2(0, 1), 1.6)
	await _dorme(1.5)
	await _empurra(Vector2(0, -1), 1.3)
	await _dorme(3.0)
	_ok(to.interior.sala == "salao", "afastou, voltou e entrou de novo")
	print("FIM porta, erros: ", erros)
	get_tree().quit()


func _empurra(v: Vector2, s: float) -> void:
	hud.stick_vector = v
	await _dorme(s)
	hud.stick_vector = Vector2.ZERO
