extends "res://scripts/salamandratest.gd"
# JOGO=cogutest: 3o andar das cavernas (Bosque de Cogumelos). SO=anda (salas, esporos, descida e volta)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	mo = m.monsters
	g = it.gruta
	m.solar.set_mode("day")
	mo.inv = 1e9
	mo.gelo.salamandra._venceu = Time.get_unix_time_from_system()      # a descida fica na sala dela
	m.torre._vista["gruta2_aberta"] = true
	m.torre._vista["gruta3_aberta"] = true
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.5)
	g.entra("gruta2")
	_ok(await _espera_sala("gruta2"), "chega ao 2o andar")
	await _dorme(1.0)
	jin.global_position = g.o() + g.DESCIDA.gruta2 + Vector2(0, -150)
	jin._cam.reset_smoothing()
	await _dorme(1.5)
	await _foto("a_descida")
	_ok(not g.barra(jin.global_position.x, jin.global_position.y), "ao lado da descida o chão é livre")
	jin.global_position = g.o() + g.DESCIDA.gruta2 + Vector2(0, -30)
	_ok(await _espera_sala("gruta3"), "a descida leva ao 3o andar")
	await _dorme(1.5)
	await _foto("b_entrada")
	await _dorme(1.5)
	var ga := GameAudio.current
	_ok(ga != null and str(ga._seq.cur).begins_with("bosquecogu") and ga._tracks[ga._seq.cur].p.playing, "toca a música do Bosque de Cogumelos (%s)" % (ga._seq.cur if ga else "sem som"))
	var o3: Vector2 = g.o()
	_ok(not g.barra(jin.global_position.x, jin.global_position.y), "aparece em chão livre")
	var v := _varre(jin.global_position)
	var falta: Array = g.d.salas.filter(func(q): return q[0] != "entrada" and _caminho(v, o3 + Vector2(q[1], q[2])).is_empty())
	_ok(falta.is_empty(), "todas as %d salas são alcançáveis %s" % [g.d.salas.size(), str(falta)])
	_ok(not g._esp.is_empty(), "o ar tem esporos")
	var n := 0
	for q in g.d.salas:
		if q[0] == "entrada" or n > 7:
			continue
		if await _vai_para(o3 + Vector2(q[1], q[2]), v):
			await _dorme(0.8)
			await _foto("s%d_%s" % [n, q[0]])
			n += 1
	var c: Dictionary = {}                      # encosta num cogumelo: balança e solta esporos
	for x in g._obj:
		if x.n == "cogu" and x.no.visible:
			c = x
			break
	if not c.is_empty():
		jin.global_position = c.p + Vector2(0, 34)
		for i in 6:
			jin.global_position.x += 6.0
			await _dorme(0.1)
		await _foto("p_sopro")
		_ok(c.has("puf"), "o cogumelo solta esporos quando o Jin encosta")
	jin.global_position = o3 + Vector2(g.d.porta[0], float(g.d.porta[1]) + 20.0)
	hud.stick_vector = Vector2(0, -1)
	_ok(await _espera_sala("gruta2"), "a escada sobe para o 2o andar")
	hud.stick_vector = Vector2.ZERO
	await _dorme(1.0)
	await _foto("z_volta")
	await _dorme(1.0)
	_ok(str(GameAudio.current._seq.cur).begins_with("gruta"), "de volta ao 2o andar, volta a Amber Depths (%s, %s)" % [GameAudio.current._seq.cur, GameAudio.current._mood])
	_ok(g._pocos.size() == 2, "agora há o atalho na entrada do 2o andar")
	print("FIM erros=", erros)
	get_tree().quit()
