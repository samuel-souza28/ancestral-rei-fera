extends "res://scripts/picotest.gd"
# --portaltest=pasta: a luz do chão do teleporte à noite, com o Jin em cima, na beira, na frente e atrás das pedras.
func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	var to: Torre = m.torre
	to._vista = {"mirante": true}
	for h in ["night", "day"]:
		m.solar.set_mode(h)
		for q in [["pico", Torre.ORIGEM + Torre.PORTAL_PICO, 1.0], ["bosque", Torre.PORTAL_BOSQUE, 0.76]]:
			var i := 0
			for v in [Vector2(0, 8), Vector2(-46, 12), Vector2(10, 62), Vector2(0, 130), Vector2(0, -100)]:
				jin.global_position = q[1] + v * float(q[2])
				to.sincroniza()
				jin._cam.reset_smoothing()
				for b in to._portais:
					b.pronto = false
					b.carga = 0.0
				await _dorme(1.6 if i == 0 else 0.7)
				await _foto("%s_%s_%d" % [h, q[0], i])
				i += 1
	# carregando o teleporte
	m.solar.set_mode("night")
	jin.global_position = Torre.ORIGEM + Torre.PORTAL_PICO + Vector2(0, 100)
	to.sincroniza()
	await _dorme(1.2)
	for b in to._portais:
		b.pronto = true
	jin.global_position = Torre.ORIGEM + Torre.PORTAL_PICO + Vector2(0, 8)
	await _dorme(0.8)
	await _foto("carga")
	print("FIM portal")
	get_tree().quit()
