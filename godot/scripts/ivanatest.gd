extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=ivanatest: a Major Ivana com a arte dela (andar, parada nas 8 vistas, golpe e queda) ao lado de um soldado,
# na mesma medida. SO=noite fotografa de noite. Quadros do vídeo em pasta/vid.
var _grava := false
var _q := 0


func _gravador() -> void:
	DirAccess.make_dir_recursive_absolute(out + "/vid")
	while _grava:
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg(out + "/vid/%04d.jpg" % _q, 0.9)
		_q += 1


func _sold(q: String, v: int, p: Vector2, time := "reino") -> Soldado:
	var c: Cidade = it.cidade
	var g := Soldado.new()
	g.cidade = c
	g.time_c = time
	it.ysort.add_child(g)
	g.position = p
	g.casa = p
	g.monta(q, v, load("res://assets/reino/sold_corpo.webp"), c._fumo)
	return g


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	m.solar.set_mode("night" if OS.get_environment("SO") == "noite" else "day")
	Rotina.teste = 22.0 if OS.get_environment("SO") == "noite" else 10.0
	var o := Interior.REINO
	var aqui := o + Vector2(7520, 7930)                 # praça aberta, perto da guilda
	jin.global_position = aqui + Vector2(-330, 40)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(3.0)
	var c: Cidade = it.cidade
	for q in ["ivana", "ramiro"]:                        # os da cidade saem de perto para não confundir
		if c._rondas.has(q):
			c._rondas.erase(q)
		if c.povo.has(q):
			c.povo[q].queue_free()
			c.povo.erase(q)
	# parada, as 8 vistas, ao lado de um soldado
	var iv := _sold("ivana", 0, aqui + Vector2(60, 0))
	var sd := _sold("ramiro", 0, aqui + Vector2(-60, 0))
	_ok(iv._an.has("anda") and iv._an.has("golpe") and iv._an.has("parado"), "Ivana com animações próprias")
	_ok(iv._pena == null and not iv._corpo.visible and iv._mov.visible, "Ivana: sem penacho postiço, só a arte dela")
	for k in 40:                                          # a folha dela chega em segundo plano, como no jogo
		for g in [iv, sd]:
			g.anda(0.05, jin.global_position)
		await _dorme(0.05)
	var alt := []
	for v in 8:
		for g in [iv, sd]:
			g.vista = v
			g._alvo = v
			g.base = v
			g._olha_para()
			g.anda(0.05, jin.global_position)
		await _dorme(0.5)
		await _foto("parada_%d" % v)
		alt.append(iv._mov.get_rect().size.y * iv._mov.scale.y)
	print("ALTURAS ", alt, " soldado ", sd._corpo.region_rect.size.y * sd._corpo.scale.y)
	_ok(alt[0] > 100.0, "Ivana aparece parada (%.0f px)" % alt[0])
	# andando: os dois marcham juntos para os lados
	_grava = true
	_gravador()
	for rumo in [Vector2.RIGHT, Vector2(1, 1).normalized(), Vector2.DOWN, Vector2(-1, 1).normalized(), Vector2.LEFT, Vector2(-1, -1).normalized(), Vector2.UP, Vector2(1, -1).normalized()]:
		for k in 18:
			var dt := 1.0 / 15.0
			for g in [iv, sd]:
				g.marcha(g.position + rumo * Soldado.PASSO * dt, rumo, dt)
			await get_tree().process_frame
	_ok(iv._qual == "anda", "Ivana anda com a arte dela")
	await _foto("andando")
	# golpe: um invasor aparece na frente dela
	for g in [iv, sd]:
		g.position = aqui + Vector2(60 if g == iv else -160, 0)
		g.casa = g.position
	var inv := _sold("dante", 4, aqui + Vector2(60, 110), "invasor")
	inv._mat.set_shader_parameter("tunica", Color(0.55, 0.12, 0.10, 1.0))
	inv._mat_m.set_shader_parameter("tunica", Color(0.55, 0.12, 0.10, 1.0))
	var golpes := 0
	var ant := ""
	for k in 90:
		await _dorme(0.1)
		for g in [iv, sd, inv]:
			if is_instance_valid(g):
				g.anda(0.1, jin.global_position)
		if iv.estado == "golpe" and ant != "golpe":
			golpes += 1
		ant = iv.estado
		if k % 15 == 0:
			await _foto("luta_%02d" % k)
		if not inv.vivo():
			break
	_ok(golpes >= 1, "Ivana golpeia (%d golpes)" % golpes)
	# queda: ela tomba de lado e se levanta depois
	for k in 12:                                          # o escudo às vezes segura: bate até cair
		if iv.vivo():
			iv.leva(9999.0, inv)
	for k in 8:
		await _dorme(0.1)
		iv.anda(0.1, jin.global_position)
	await _foto("caida")
	_ok(not iv.vivo() and absf(iv.rotation) > 1.0, "Ivana caída de lado")
	_grava = false
	inv.queue_free()
	print("FIM ivana erros ", erros)
	get_tree().quit()
