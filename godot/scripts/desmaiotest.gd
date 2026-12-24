extends "res://scripts/picotest.gd"
# --desmaiotest=pasta: a vida acaba no Bosque e na caverna; o Jin cai, a tela escurece e ele acorda no tapete
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	m = get_parent()
	await _dorme(3.0)
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	var to: Torre = m.torre
	m.solar.set_mode("night")
	for c in [["bosque", Vector2(1290, 1760)], ["caverna", Interior.mundo("caverna", Vector2(1000, 1000))]]:
		jin.global_position = c[1]
		to.sincroniza()
		jin._cam.reset_smoothing()
		jin.dir = 3
		await _dorme(1.2)
		var mo := m.monsters as Monsters
		if c[0] == "bosque":
			mo.spawn("slime1", c[1].x + 60, c[1].y)
		hud.vitals.v.hp = 3.0
		for k in 30:                          # a esquiva pode salvar algumas vezes
			hud.vitals.hurt(900.0, {"lv": 1})
		_ok(hud.vitals.v.hp <= 0.0, "a vida acabou")
		await _dorme(0.5)
		_ok(m.desmaio.fase == "cai" and jin.special, "caiu (%s)" % c[0])
		await _foto(c[0] + "_1_cai")
		await _dorme(0.55)
		await _foto(c[0] + "_2_no_chao")
		await _dorme(2.2)
		await _foto(c[0] + "_3_mensagem")
		var l := 12.0
		while m.desmaio.fase != "deitado" and l > 0.0:
			await _dorme(0.05)
			l -= 0.05
		await _dorme(1.2)
		await _foto(c[0] + "_4_acorda")
		while m.desmaio.fase != "sentado" and l > 0.0:
			await _dorme(0.05)
			l -= 0.05
		await _dorme(0.7)
		await _foto(c[0] + "_5_senta")
		await _dorme(1.4)
		await _foto(c[0] + "_6_de_pe")
		_ok(m.desmaio.fase == "" and not jin.special and hud.visible, "levantou")
		_ok(to.interior.sala == "salao" and jin.global_position.distance_to(Interior.mundo("salao", Desmaio.ACORDA[1])) < 4.0, "está no tapete")
		_ok(hud.vitals.v.hp > hud.vitals.mx.hp * 0.55, "acordou com vida: %.0f" % hud.vitals.v.hp)
		_ok(not to.interior.blocked_at(jin.global_position.x, jin.global_position.y), "o tapete é livre")
		_ok(await _vai(jin.global_position + Vector2(60, 40)), "anda depois de acordar")
	print("FIM desmaio, erros: ", erros)
	get_tree().quit()
