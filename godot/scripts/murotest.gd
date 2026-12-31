extends "res://scripts/lutatest.gd"
# JOGO=murotest: a Muralha de Pedra nas oito direções, com um bicho de cada lado


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	mo = m.monsters
	mo.inv = 1e9
	hud = m.hud_node
	m.solar.set_mode("day")
	await _dorme(0.5)
	var lut = Passivas.current.el.lut
	var mod = load("res://scripts/poder_terra.gd").new()
	mod.lutas = lut
	mod.pod = Passivas.current.el
	mod.player = jin
	mod.monsters = mo
	m.add_child(mod)
	var c: Vector2 = Vector2(float(OS.get_environment("X")), float(OS.get_environment("Y"))) if OS.get_environment("X") != "" else jin.global_position
	for i in 8:
		await _limpa()
		jin.global_position = c
		var d := Vector2.from_angle(i * TAU / 8.0)
		var a: Dictionary = _bicho("crab", d * Vector2(205, 165))
		await _dorme(0.4)
		mod.usa(2, 5)
		await _dorme(0.16)
		await _foto("muro%d_a" % i)
		await _dorme(1.0)
		await _foto("muro%d_b" % i)
		var o: Dictionary = mod._ob[0]
		var r: Vector2 = Vector2(a.x, a.y) - o.p
		_ok(r.dot(o.d) > 0.0, "o bicho ficou do lado de lá (%d)" % i)
		o.max = o.t + 0.3
		await _dorme(1.6)
	print("FIM erros=", erros)
	get_tree().quit()
