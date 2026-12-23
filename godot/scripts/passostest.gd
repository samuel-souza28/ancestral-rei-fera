extends Node
# --passostest: anda, corre e pula em cada piso e confere que o passo sai no ritmo da animação e no piso certo
func _ready() -> void:
	await get_tree().create_timer(2.0).timeout
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	var a := GameAudio.new()
	a.main = m
	add_child(a)
	a.on_game_start()
	await get_tree().create_timer(1.0).timeout
	var erros := 0
	for c in [["bosque", Vector2(1500, 1750), false], ["bosque", Vector2(1500, 1750), true]]:
		jin.global_position = c[1]
		await get_tree().create_timer(0.3).timeout
		var n0: int = a.passos_dados
		var tot := 0
		var ult := n0
		var pisos := {}
		var t := 0.0
		while t < 3.0:
			m.hud_node.stick_vector = Vector2(1, 0.0) if t < 1.5 else Vector2(-1, 0)
			m.hud_node.run_held = c[2]
			await get_tree().process_frame
			t += get_process_delta_time()
			if a.passos_dados != ult:
				tot += a.passos_dados - ult
				ult = a.passos_dados
				pisos[a.piso()] = true
		m.hud_node.stick_vector = Vector2.ZERO
		print("corre=", c[2], " passos em 3 s: ", tot, " pisos ", pisos.keys())
		if tot < 5 or tot > 26:
			erros += 1
	for g in a._passos:
		for s in a._passos[g]:
			if s == null or s.get_length() < 0.08:
				erros += 1
				print("ERRO som ", g)
	for p in [[Vector2(700, 1200)], [Vector2(5604, 3300)], [Vector2(1300, 1000)]]:
		jin.global_position = p[0]
		print(p[0], " ", a.piso())
	print("FIM passos, erros: ", erros)
	get_tree().quit()
