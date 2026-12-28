extends "res://scripts/missaotest.gd"
var _grava := false
var _q := 0


func _gravador() -> void:
	DirAccess.make_dir_recursive_absolute(out + "/vid")
	while _grava:
		await RenderingServer.frame_post_draw
		if _q % 2 == 0:
			get_tree().root.get_texture().get_image().save_jpg(out + "/vid/%04d.jpg" % (_q / 2), 0.9)
		_q += 1
# --menutest=pasta com JOGO=missaotest_gato: o gato da Major andando no telhado; SO=mapa fotografa o Reino de longe; SO=noite de noite.


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	ms.zera()
	m.solar.set_mode("night" if OS.get_environment("SO") == "noite" else "day")
	Rotina.teste = 22.0 if OS.get_environment("SO") == "noite" else 10.0
	if OS.get_environment("SO") == "mapa":
		for q in OS.get_environment("PONTOS").split(";"):
			var c := q.split(",")
			jin.global_position = Interior.REINO + Vector2(float(c[0]), float(c[1]))
			m.torre.sincroniza()
			jin._cam.zoom = Vector2(float(c[2]), float(c[2])) if c.size() > 2 else Vector2(0.5, 0.5)
			jin._cam.reset_smoothing()
			await _dorme(3.0)
			await _foto("mapa_%s_%s" % [c[0], c[1]])
		get_tree().quit()
		return
	var ga = GameAudio.current
	_ok(ga != null and ga._tracks.has("journeyA"), "o menu tocou a música dele")
	if ga and ga._tracks.has("journeyA"):
		var dur: float = ga._tracks["journeyA"].p.stream.get_length()
		_ok(absf(dur - 209.2) < 1.0, "menu: The Noble Dawn, take A (%.1f s)" % dur)
	var sb = load("res://assets/music/journeyB.mp3")
	_ok(sb != null and absf(sb.get_length() - 204.0) < 1.0, "menu: The Noble Dawn, take B (%.1f s)" % (sb.get_length() if sb else 0.0))
	var id := "iris9"
	var v: Dictionary = ms._m(id).alvo
	_ok(ms._m(id).t == "O gato da Major" and not ms._m(id).has("falta"), "missão do gato liberada")
	_ok(ms.icone("gato") != null and ms.icone("gato").resource_path.ends_with("gato.png"), "ícone do gato")
	var lugar := Vector2(v.lugar[0], v.lugar[1])
	jin.global_position = lugar + Vector2(-700, 160)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(2.0)
	_ok(ms._gato == null, "sem a missão, nada de gato")
	ms.ativas.append({"id": id, "p": {}})
	await _dorme(1.0)
	_ok(is_instance_valid(ms._gato) and ms._gato.get_parent() == it.ysort, "com a missão, o gato aparece no Reino")
	# o Jin passeia pela rua olhando o telhado; o gato anda
	jin.global_position = lugar + Vector2(-250, 30)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(0.5)
	_grava = true
	_gravador()
	var x0: float = ms._gato.p.x if is_instance_valid(ms._gato) else 0.0
	var xmin := x0
	var xmax := x0
	var quadros := {}
	var vistas := {}
	for i in 60:
		await _dorme(0.2)
		if is_instance_valid(ms._gato):
			quadros[int(ms._gato.fase * float(ms._gato.J.fps)) % 12] = true
			vistas[str(ms._gato.vista())] = true
			xmin = minf(xmin, ms._gato.p.x)
			xmax = maxf(xmax, ms._gato.p.x)
	print("JIN ", jin.global_position, " CAM ", jin._cam.get_screen_center_position(), " zoom ", jin._cam.zoom, " GATO ", ms._gato.global_position if is_instance_valid(ms._gato) else Vector2.ZERO)
	await _foto("g1_telhado")
	_ok(xmax - xmin > 150.0, "o gato anda pelo telhado (%.0f px)" % (xmax - xmin))
	_ok(quadros.size() >= 8, "passo animado (%d quadros)" % quadros.size())
	_ok(vistas.size() >= 2, "vira para os dois lados (%s)" % str(vistas.keys()))
	_ok(ms._perto.is_empty() or ms._perto.tipo != "achado", "longe: ainda não achou")
	# chega perto: o gato para e olha para o Jin
	jin.global_position = lugar + Vector2(40, 10)
	await _dorme(2.5)
	_ok(ms._gato.viu and not ms._gato.anda, "perto: o gato para")
	_ok(int(ms._gato.vista()[0]) <= 1, "e olha para o Jin (vista %s)" % str(ms._gato.vista()))
	_ok(not ms._perto.is_empty() and ms._perto.tipo == "achado", "o balão vira achado")
	await _foto("g2_perto")
	await _balao()
	await _dorme(1.0)
	_grava = false
	_ok(ms.ativa(id).p.get("ok", false), "achou o gato com o dedo")
	await _dorme(0.5)
	_ok(ms._gato == null, "o gato sai do telhado depois de achado")
	_ok(ms.pronta(ms.ativa(id)), "missão pronta para entregar à Íris")
	await _foto("g3_achou")
	print("FIM missões erros ", erros)
	get_tree().quit()
