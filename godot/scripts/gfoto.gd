extends "res://scripts/salamandratest.gd"
# JOGO=gfoto SALA=gruta1 PTS="x,y;x,y": fotografa pontos de um andar das cavernas (coordenadas do andar), com o Jin no chão livre mais perto; ZOOM=0.5 afasta a câmera


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	mo = m.monsters
	g = it.gruta
	m.solar.set_mode("night" if OS.get_environment("NOITE") == "1" else "day")
	for c in [mo.gelo.tatu, mo.gelo.salamandra, mo.gelo.rei]:
		c._venceu = Time.get_unix_time_from_system()
	for v in ["acampamento", "mirante", "cabana", "gruta1", "gruta2", "gruta3", "gruta4", "gruta1_chefe", "gruta2_chefe", "gruta3_chefe", "gruta2_aberta", "gruta3_aberta"]:
		m.torre._vista[v] = true
	var sala := OS.get_environment("SALA")
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.5)
	g.entra(sala)
	_ok(await _espera_sala(sala), "chega ao andar")
	mo.inv = 1e9
	await _dorme(4.5)
	if OS.get_environment("SEM") == "1":
		hud.visible = false
	var n := 0
	for s in OS.get_environment("PTS").split(";", false):
		var q := s.split(",")
		var p: Vector2 = g.o() + Vector2(float(q[0]), float(q[1]))
		for k in 400:
			var w := p + Vector2.from_angle(k * 2.4) * k * 2.0
			if not g.barra(w.x, w.y) and not g.barra(w.x + 14.0, w.y) and not g.barra(w.x - 14.0, w.y):
				p = w
				break
		mo.list.map(func(x): mo._free_node(x))
		mo.list.clear()
		jin.global_position = p
		jin._cam.reset_smoothing()
		await _dorme(1.4)
		await _foto("p%02d" % n)
		n += 1
	_fim()
