extends "res://scripts/salamandratest.gd"
# JOGO=muretatest SO=gruta1|gruta2|gruta3: o Jin encostado nas pedras da borda (sul e diagonais), para conferir a profundidade


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	mo = m.monsters
	g = it.gruta
	m.solar.set_mode("day")
	mo.inv = 1e9
	for c in [mo.gelo.tatu, mo.gelo.salamandra, mo.gelo.rei]:
		c._venceu = Time.get_unix_time_from_system()
	for s in ["gruta2", "gruta3"]:
		m.torre._vista[s] = true
		m.torre._vista[s + "_aberta"] = true
	var so := OS.get_environment("SO")
	jin.global_position = g.BOCA + Vector2(0, 60)
	await _dorme(0.5)
	g.entra(so)
	_ok(await _espera_sala(so), "chega ao andar")
	g._ninhos.clear()
	mo.list.clear()
	await _dorme(1.5)
	var v := _varre(jin.global_position)
	var falta: Array = g.d.salas.filter(func(q): return q[0] != "entrada" and _caminho(v, g.o() + Vector2(q[1], q[2])).is_empty())
	_ok(falta.is_empty(), "todas as %d salas são alcançáveis %s" % [g.d.salas.size(), str(falta)])
	var todas: Array = []
	for k in g._fr:
		for q in g._fr[k]:
			todas.append(q)
	_ok(todas.size() > 300, "%d pedras com altura" % todas.size())
	seed(7)
	todas.shuffle()
	var n := 0
	for q in todas:
		if n >= 14:
			break
		var c := Vector2.ZERO
		for p in q[1]:
			c += p / q[1].size()
		var a: Vector2 = g.o() + Vector2(c.x, q[0])
		var y := a.y
		while y > a.y - 160.0 and g.barra(a.x, y):
			y -= 2.0
		if g.barra(a.x, y) or y < a.y - 150.0:
			continue
		jin.global_position = Vector2(a.x, y)
		jin._cam.reset_smoothing()
		await _dorme(1.0)
		await _foto("%s_%02d" % [so, n])
		n += 1
	_ok(n >= 10, "%d fotos na beirada" % n)
	print("FIM erros=", erros)
	get_tree().quit()
