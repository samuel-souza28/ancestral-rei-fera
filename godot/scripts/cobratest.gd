extends "res://scripts/lutatest.gd"
# JOGO=cobratest: a Serpente de Fogo sem inimigo (boca fechada, língua) e com inimigo (boca aberta), e os meteoros


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	mo = m.monsters
	mo.inv = 1e9
	hud = m.hud_node
	m.solar.set_mode("night" if OS.get_environment("NOITE") == "1" else "day")
	await _dorme(0.5)
	await _limpa()
	var mod = load("res://scripts/poder_fogo.gd").new()
	mod.lutas = Passivas.current.el.lut
	mod.pod = Passivas.current.el
	mod.player = jin
	mod.monsters = mo
	m.add_child(mod)
	mod.usa(4, 10)
	var o: Dictionary = mod._ob[0]
	o.max = 30.0
	var abriu := 0.0
	var linguas := 0
	for i in 60:
		await _dorme(0.07)
		if lutas_perto(mod, o.p) == null:
			abriu = maxf(abriu, o.boca)
		linguas += int(o.lingua > 0.0)
		if i > 20 and i % 3 == 0:
			print("POS so_%02d " % i, o.no.get_viewport_transform() * o.no.global_position * (1574.0 / o.no.get_viewport_rect().size.x))
			await _foto("so_%02d" % i)
	_ok(abriu < 0.05, "sem inimigo a boca fica fechada (%.2f)" % abriu)
	_ok(linguas > 8, "a língua sai e volta")
	var b: Dictionary = _bicho("crab", Vector2(150, 20))
	b.hp = 9e6
	abriu = 0.0
	for i in 70:
		await _dorme(0.07)
		abriu = maxf(abriu, o.boca)
		if i % 4 == 0:
			print("POS com_%02d " % i, o.no.get_viewport_transform() * o.no.global_position * (1574.0 / o.no.get_viewport_rect().size.x))
			await _foto("com_%02d" % i)
	_ok(abriu > 0.8, "com inimigo ela abre (%.2f)" % abriu)
	o.max = o.t + 0.5
	await _dorme(1.0)
	mod.usa(3, 10)
	for i in 26:
		await _dorme(0.066)
		await _foto("met_%02d" % i)
	await _dorme(2.5)
	_ok(mod._ob.is_empty(), "tudo acabou")
	print("FIM erros=", erros)
	get_tree().quit()


func lutas_perto(mod, p: Vector2):
	return mod.lutas.perto(p, 250.0)
