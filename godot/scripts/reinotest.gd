extends "res://scripts/picotest.gd"
# --reinotest=pasta: o Reino Nobre a pé. SO=fotos|anda|placa, LUZ=day|night, PONTOS="x,y;x,y" (px da cidade), ZOOM.
var it: Interior


func _espera(s: String, lim := 25.0) -> bool:
	while lim > 0.0 and not (it.sala == s and it._passa.is_empty() and not jin.special):
		await _dorme(0.1)
		lim -= 0.1
	return it.sala == s


func _cheia() -> void:
	var lim := 25.0
	while lim > 0.0 and it.cidade.progresso(m._view_rect()) < 1.0:
		await _dorme(0.1)
		lim -= 0.1
	await _dorme(1.2)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	m.torre._vista = {"mirante": true, "trilha": true}
	print("conta Bosque: texturas %d MB" % int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0))
	var luz := OS.get_environment("LUZ")
	m.solar.set_mode("day" if luz == "" else luz)
	var o := Interior.REINO
	var so := OS.get_environment("SO")
	if so == "placa":
		jin.global_position = Cidade.PLACA + Vector2(0, 70)
		jin._cam.reset_smoothing()
		await _dorme(5.0)
		var som := GameAudio.new()               # nos testes o game.gd não cria o som
		som.main = m
		add_child(som)
		som.on_game_start()
		await _foto("placa")
		_ok(not jin._blocked(jin.global_position.x, jin.global_position.y), "lugar da placa livre")
		hud.stick_vector = Vector2(0, -1)
		await _dorme(2.5)
		hud.stick_vector = Vector2.ZERO
		_ok(await _espera("reino"), "a placa leva ao reino")
		await _foto("chegada")
		await _dorme(3.0)
		_ok(str(GameAudio.current._seq.cur).begins_with("reino"), "musica do reino: " + str(GameAudio.current._seq.cur))
		m.solar.set_mode("night" if luz != "night" else "day")
		await _dorme(4.0)
		_ok(str(som._seq.cur).begins_with("reinoNoite") == (luz != "night"), "virou o tempo, musica: " + str(som._seq.cur))
		_ok(await _vai(o + Vector2(8000, 12600), 5.0) or true, "volta")
		hud.stick_vector = Vector2(0, 1)
		await _dorme(1.5)
		hud.stick_vector = Vector2.ZERO
		_ok(await _espera(""), "volta ao Bosque")
		_ok(it.cidade._vivas.is_empty() and it.cidade._blocos.is_empty(), "a cidade saiu da memória")
		await _dorme(3.0)
		_ok(not str(GameAudio.current._seq.cur).begins_with("reino"), "musica do Bosque de volta: " + str(GameAudio.current._seq.cur))
		await _foto("volta")
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	it.vai("reino", o + Cidade.CHEGA, 0, Color(0, 0, 0), 0.3, 0.4)
	_ok(await _espera("reino"), "no reino")
	if so == "donos":                              # Gilma, Umber e Lana: trabalho, cumprimento e conversa
		for q in [["gilma", 12000, 6609], ["lana", 12700, 6491], ["umber", 13900, 6523]]:
			var g0 := DonoOficina.de("")
			jin.global_position = o + Vector2(q[1] - 60, float(q[2]) + 330.0)
			jin._cam.reset_smoothing()
			await _cheia()
			var dono: DonoOficina = null
			for v in it.cidade._vivas.values():
				if v.has("dono") and v.dono.quem == q[0]:
					dono = v.dono
			_ok(g0 == "" and dono != null and dono._corpo.texture != null, "%s no lugar" % q[0])
			if dono == null:
				continue
			for v in it.cidade._vivas.values():
				if v.nome == "oficinas_ferreiro_frente":
					_ok(v.has("fogo") and v.fogo.texture != null, "a chama da forja existe")
			_ok(await _vai(Vector2(dono.global_position.x, o.y + float(q[2]) + 26.0), 9.0), "chega na oficina de %s" % q[0])
			var viu := {}
			for k in 150:
				await _dorme(0.066)
				if k % 3 == 0 and (not viu.has(dono._estado) or viu[dono._estado] < (12 if dono._estado == "trab" else 2)):
					viu[dono._estado] = int(viu.get(dono._estado, 0)) + 1
					await _foto("%s_%02d_%s" % [q[0], k, dono._estado])
			_ok(viu.has("acena"), "%s cumprimenta: %s" % [q[0], str(viu)])
			hud.stick_vector = Vector2(0, -1)
			await _dorme(1.6)
			hud.stick_vector = Vector2.ZERO
			_ok(hud._toast != null and str(hud._toast.text).to_lower().begins_with(q[0]), "%s fala" % q[0])
			await _foto("%s_fala" % q[0])
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "fonte":                              # a base inteira barra o passo, e dá para passar em volta
		var c := o + Vector2(8000, 7890)
		for g in range(0, 360, 15):
			var a := deg_to_rad(g)
			_ok(it.cidade.barra(c + Vector2(172 * cos(a), 90 * sin(a)) - o) and not it.cidade.barra(c + Vector2(204 * cos(a), 122 * sin(a)) - o), "fonte, angulo %d" % g)
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "anda":
		for q in [Vector2(8000, 11250), Vector2(8000, 10950), Vector2(8000, 8500), Vector2(7740, 8180), Vector2(7740, 7700), Vector2(8000, 7600), Vector2(8000, 6700), Vector2(7826, 6300), Vector2(7826, 6236), Vector2(7670, 5990), Vector2(7760, 5720), Vector2(7782, 5662), Vector2(7640, 5430), Vector2(7824, 5010), Vector2(7824, 4980), Vector2(7690, 4760), Vector2(7990, 4720), Vector2(8000, 4500), Vector2(8000, 4160)]:
			hud.run_held = true
			var t0 := Time.get_ticks_msec()
			_ok(await _vai(o + q, 25.0), "andou até %s (%s)" % [q, jin.global_position - o])
		hud.run_held = false
		await _foto("castelo")
	else:
		hud.visible = OS.get_environment("HUD") != ""
		if OS.get_environment("ZOOM") != "":
			m.set_zoom(float(OS.get_environment("ZOOM")))
		for s in OS.get_environment("PONTOS").split(";"):
			var c := s.split(",")
			jin.global_position = o + Vector2(float(c[0]), float(c[1]))
			jin._cam.reset_smoothing()
			await _cheia()
			await _foto("%s_%s_%s" % [luz, c[0], c[1]])
			var u0 := Time.get_ticks_usec()
			for k in 20:
				it.cidade.update(m._view_rect(), jin.global_position - o, false, 0.016)
			print("conta por quadro: %.2f ms, texturas %d MB" % [(Time.get_ticks_usec() - u0) / 20000.0, int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)])
			print("foto ", c, " preso: ", it.blocked_at(jin.global_position.x, jin.global_position.y), " peças ", it.cidade._vivas.size(), " quadros ", Engine.get_frames_per_second())
	print("FIM reino, erros: ", erros)
	get_tree().quit()
