extends "res://scripts/fogotest.gd"
# --cachetest=pasta (rodar com --fixed-fps 24): filma o Jin com o cachecol, parado e correndo, para conferir o balanço


func _grava(n: String, i: int, lado: int) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var c: Vector2 = get_viewport().get_screen_transform() * jin.get_global_transform_with_canvas().origin - Vector2(0, 80)
	var r := Rect2i(int(c.x) - lado, int(c.y) - lado, lado * 2, lado * 2).intersection(Rect2i(Vector2i.ZERO, im.get_size()))
	im.get_region(r).save_jpg("%s/%s_%03d.jpg" % [dir, n, i], 0.92)


func _ready() -> void:
	await _dorme(2.0)
	while not m_pronto():
		await _dorme(0.2)
	jin = m.get_node("YSort/Jin")
	L = m.loot
	v = m.hud_node.vitals
	m.solar.set_mode("night" if OS.get_environment("LUZ") == "night" else "day")
	await _dorme(1.0)
	L.reset()
	_limpa()
	L.equip(L.give("cachecolfogo", "l"))
	await _dorme(2.0)
	jin.set_physics_process(false)
	var P: Vector2 = jin.global_position
	var V := {0: Vector2(0, -1), 2: Vector2(1, 0), 4: Vector2(0, 1), 6: Vector2(-1, 0), 3: Vector2(0.7, 0.7), 7: Vector2(-0.7, -0.7), 1: Vector2(0.7, -0.7), 5: Vector2(-0.7, 0.7)}
	var tempo := {"parado": 48, "corre": 36}
	for modo in ["parado", "corre"]:
		for d in ([4, 5, 6, 7, 0, 1, 2, 3] if OS.get_environment("CURTO") == "" else [4, 0, 6]):
			jin.global_position = P
			for i in tempo[modo] + 24:
				await get_tree().process_frame
				var dt := get_process_delta_time()
				jin.dir = d
				jin.moving = modo == "corre"
				jin.running = modo == "corre"
				if modo == "corre":
					jin.run_phase = fmod(i * dt * 1.5, 1.0)
					jin.global_position = P + V[d] * 190.0 * dt * i
				if i >= 24:
					await _grava("%s_%d" % [modo, d], i - 24, 190)
	jin.global_position = P
	jin.moving = false
	jin.running = false
	jin.dir = 5
	jin.set_physics_process(true)
	for i in 30:
		await get_tree().process_frame
	v.v.hp = 0.0                                  # se consome na queda e renasce quando ele abre os olhos
	var n := {"apaga": 0, "cai": 0, "acorda": 0}
	for i in 420:
		await get_tree().process_frame
		var f: String = m.desmaio.fase
		if n.has(f) and n[f] < 84:
			await _grava(f + "_0", n[f], 150)
			n[f] += 1
		elif f == "" and n.acorda > 0 and n.acorda < 100:
			await _grava("acorda_0", n.acorda, 150)
			n.acorda += 1
		elif n.acorda >= 100:
			break
	print("queda e volta: ", n)
	print("FIM")
	get_tree().quit()
