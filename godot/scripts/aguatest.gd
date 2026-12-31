extends "res://scripts/lutatest.gd"
# JOGO=aguatest (EL=agua|vento|terra|raio|fogo): os poderes de um elemento de perto, no campo aberto (fotos para conferir recortes)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	mo = m.monsters
	mo.inv = 1e9
	hud = m.hud_node
	m.solar.set_mode("night" if OS.get_environment("NOITE") == "1" else "day")
	await _dorme(0.5)
	var mod = load("res://scripts/poder_%s.gd" % (OS.get_environment("EL") if OS.get_environment("EL") != "" else "agua")).new()
	mod.lutas = Passivas.current.el.lut
	mod.pod = Passivas.current.el
	mod.player = jin
	mod.monsters = mo
	m.add_child(mod)
	var c: Vector2 = jin.global_position if OS.get_environment("X") == "" else Vector2(float(OS.get_environment("X")), float(OS.get_environment("Y")))
	var so := OS.get_environment("SO")
	for i in ([1, 2, 3, 5, 7, 8] if OS.get_environment("EL") == "vento" else [1, 2, 3, 4, 5, 6, 8]):
		if so != "" and so != "x" and int(so) != i:
			continue
		await _limpa()
		jin.global_position = c
		var b: Dictionary = _bicho("crab", Vector2(-140, 20) if OS.get_environment("DIR") == "" else Vector2.from_angle(deg_to_rad(float(OS.get_environment("DIR")))) * Vector2(150, 120))
		b.hp = 9e6
		await _dorme(0.4)
		mod.usa(i, 5)
		var n := 0
		var l := 0.0
		while (not mod._ob.is_empty() or (mod.get("asas") != null and mod.asas > 0.0)) and l < 9.0:
			await get_tree().process_frame
			l += get_process_delta_time()
			_foto_ja("a%d_%03d" % [i, n])
			n += 1
		await _dorme(0.8)
	print("FIM erros=", erros)
	get_tree().quit()
