extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=cputest: tempo de CPU por quadro (sem desenhar e sem teto de FPS) no Reino e no Bosque,
# parado e correndo; e quem mais gasta no _process (main por trecho, cidade, povo, soldados).
func _cpu(n: int) -> Array:
	var l := []
	var pr := []
	for i in n:
		var u := Time.get_ticks_usec()
		await get_tree().process_frame
		l.append((Time.get_ticks_usec() - u) / 1000.0)
		pr.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	l.sort()
	pr.sort()
	return [snappedf(l[n / 2], 0.01), snappedf(l[int(n * 0.95)], 0.01), snappedf(l[n - 1], 0.01), snappedf(pr[n / 2], 0.01), snappedf(pr[n - 1], 0.01)]


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	var o := Interior.REINO
	Rotina.teste = 12.0
	for lugar in ["reino_praca", "reino_sul", "reino_casas"]:
		var pt: Vector2 = {"reino_praca": Vector2(7520, 7930), "reino_sul": Vector2(8000, 9900), "reino_casas": Vector2(6400, 7900)}[lugar]
		jin.global_position = o + pt
		m.torre.sincroniza()
		jin._cam.reset_smoothing()
		await _dorme(5.0)
		Engine.max_fps = 0
		RenderingServer.render_loop_enabled = false
		print("CPU ", lugar, " parado meio/p95/max ms, process meio/max: ", await _cpu(120), " nós ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		hud.run_held = true
		hud.stick_vector = Vector2(0, 1) if lugar == "reino_praca" else Vector2(1, 0)
		print("CPU ", lugar, " correndo: ", await _cpu(120))
		hud.stick_vector = Vector2.ZERO
		hud.run_held = false
		RenderingServer.render_loop_enabled = true
		Engine.max_fps = 60
	# quem gasta: liga o perfil por trecho do main e mede alguns update de fora
	jin.global_position = o + Vector2(7520, 7930)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(4.0)
	Engine.max_fps = 0
	RenderingServer.render_loop_enabled = false
	var gasto := {}
	var nomes := {}
	for n in get_tree().root.find_children("*", "", true, false):
		if n.is_processing() or n.is_physics_processing():
			var k: String = n.get_script().resource_path.get_file() if n.get_script() else n.get_class()
			nomes[k] = nomes.get(k, 0) + 1
	var ks := nomes.keys()
	ks.sort_custom(func(a, b): return nomes[a] > nomes[b])
	for k in ks.slice(0, 30):
		print("CPU processando ", nomes[k], " x ", k)
	# desliga grupos e vê quanto cai
	var grupos := {}
	for n in get_tree().root.find_children("*", "", true, false):
		if (n.is_processing() or n.is_physics_processing()) and n != self:
			var k: String = n.get_script().resource_path.get_file() if n.get_script() else n.get_class()
			if not grupos.has(k):
				grupos[k] = []
			grupos[k].append(n)
	var base: Array = await _cpu(90)
	print("CPU base ", base)
	for k in ks:
		if nomes[k] < 1 or k in ["cputest.gd", "game.gd"]:
			continue
		for n in grupos[k]:
			n.set_process(false)
			n.set_physics_process(false)
		var r: Array = await _cpu(60)
		print("CPU sem ", k, ": ", r, " ganho ", snappedf(base[0] - r[0], 0.01))
		for n in grupos[k]:
			n.set_process(true)
			n.set_physics_process(true)
	RenderingServer.render_loop_enabled = true
	print("FIM cpu erros ", erros)
	get_tree().quit()
