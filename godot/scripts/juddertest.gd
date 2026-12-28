extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=juddertest: tremedeira da câmera. O Jin corre em linha reta no Reino e no Bosque;
# a cada quadro mede quanto o mundo andou na tela dividido pelo tempo do quadro. Liso = velocidade constante.
# Imprime a variação (desvio/média) e a fração de quadros com salto (velocidade fora de 25% da média).
func _mede(n: int) -> Array:
	var vs := []
	var ant: Vector2 = -jin.get_viewport().get_canvas_transform().origin
	var t0 := Time.get_ticks_usec()
	for i in n:
		hud.stick_vector = Vector2(0, -1)
		hud.run_held = true
		await get_tree().process_frame
		var t1 := Time.get_ticks_usec()
		var c: Vector2 = -jin.get_viewport().get_canvas_transform().origin
		var dt := (t1 - t0) / 1e6
		if i > 3 and dt > 0.0:
			vs.append((c - ant).length() / dt)
		ant = c
		t0 = t1
	var s := 0.0
	for v in vs:
		s += v
	var med := s / vs.size()
	var q := 0.0
	var saltos := 0
	for v in vs:
		q += (v - med) * (v - med)
		if absf(v - med) > 0.25 * med:
			saltos += 1
	return [snappedf(med, 1), snappedf(sqrt(q / vs.size()) / med, 0.01), snappedf(float(saltos) / vs.size(), 0.01)]


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	if OS.get_environment("INTERP") == "1":
		get_tree().physics_interpolation = true
		get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		jin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	jin.global_position = Interior.REINO + Vector2(8000, 11000)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(3.0)
	if OS.get_environment("SO") == "video":            # com --fixed-fps 45: grava 120 quadros do Jin correndo
		DirAccess.make_dir_recursive_absolute(out + "/vid")
		for i in 120:
			hud.stick_vector = Vector2(0, -1)
			hud.run_held = true
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_jpg(out + "/vid/%04d.jpg" % i, 0.85)
		print("FIM judder video")
		get_tree().quit()
		return
	for fps in [60, 50, 45, 40, 30]:
		Engine.max_fps = fps
		RenderingServer.render_loop_enabled = OS.get_environment("SO") == "desenha"
		hud.run_held = true
		hud.stick_vector = Vector2(0, -1)
		var p0 := jin.global_position
		var r: Array = await _mede(90)
		print("JUDDER andou ", jin.global_position - p0, " special ", jin.special, " stagger ", jin.stagger, " sala ", it.sala, " passa ", it._passa)
		hud.stick_vector = Vector2.ZERO
		hud.run_held = false
		RenderingServer.render_loop_enabled = true
		print("JUDDER teto %d fps: vel %s px/s, variação %s, quadros com salto %s, fps real %d" % [fps, r[0], r[1], r[2], Engine.get_frames_per_second()])
	Engine.max_fps = 60
	print("FIM judder")
	get_tree().quit()
