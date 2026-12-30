extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=npctest: os NPCs que andam (1.3.1): Íris, Brena, Zaira, Rosa, Seu Bento, Bia e Caio com a arte nova, parados nas 8 vistas
# ao lado do Jin, andando, e no passeio de verdade pela cidade (Rosa, Bento, Bia e Caio de dia; Íris, Brena e Zaira das 19h às 22h). A Íris tem a altura do Jin na rua
# (na Guilda fica em cima de um banco). SO=noite: tudo de noite. Quadros do vídeo em pasta/vid.
const NpcAndaS := preload("res://scripts/npc_anda.gd")
var _grava := false
var _q := 0


func _gravador(pasta := "vid") -> void:
	DirAccess.make_dir_recursive_absolute(out + "/" + pasta)
	_q = 0
	while _grava:
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg(out + "/%s/%04d.jpg" % [pasta, _q], 0.9)
		_q += 1


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	var noite := OS.get_environment("SO") == "noite"
	m.solar.set_mode("night" if noite else "day")
	Rotina.teste = 10.0
	var o := Interior.REINO
	var aqui := o + Vector2(7520, 7930)
	jin.global_position = aqui + Vector2(-330, 40)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(3.0)
	var c: Cidade = it.cidade
	_ok(c._rondas.has("rosa") and c._rondas.has("bento") and c._rondas.has("iris") and c._rondas.has("zaira") and c._rondas.has("brena") and c._rondas.has("bia") and c._rondas.has("caio") and c._rondas.has("nico") and c._rondas.has("teo") and c._rondas.has("mila") and c._rondas.has("livia"), "os 11 têm passeio")
	for q in NpcAndaS.QUEM:                                 # os da cidade saem para a fila da foto
		if c.povo.has(q):
			c.povo[q].queue_free()
			c.povo.erase(q)
	var tem := {}
	var onde := {}
	for q in NpcAndaS.QUEM:
		tem[q] = c._rondas[q]
		c._rondas.erase(q)
		onde[q] = c._lugar[q].pos
		c._lugar[q].pos = o + Vector2(300, 300)                 # longe: só a fila aparece na foto
	# parados nas 8 vistas, em fila com o Jin
	var fila: Array = []
	var i := 0
	for q in NpcAndaS.QUEM:
		var g := NpcAndaS.new()
		it.ysort.add_child(g)
		g.position = aqui + Vector2(-320 + i * 62, 0)
		g.monta(q, 0, load("res://assets/reino/anda_%s.webp" % q), c._fumo)
		fila.append(g)
		i += 1
	jin.global_position = aqui + Vector2(-390, 0)
	jin._cam.reset_smoothing()
	for v in 8:
		for g in fila:
			g.vista = v
			g._alvo = v
			g.base = v
			g._olhando_longe()
		await _dorme(0.4)
		await _foto("parado_%d" % v)
	var alt := {}
	for g in fila:
		alt[g.quem] = roundf(g._mov.region_rect.size.y * g._mov.scale.y)
	print("ALTURAS ", alt)
	_ok(absf(alt.iris - 118.0) < 6.0, "Íris na rua com a altura do Jin (%.0f px)" % alt.iris)
	# andando nas 8 direções
	_grava = true
	_gravador()
	for rumo in [Vector2.RIGHT, Vector2(1, 1).normalized(), Vector2.DOWN, Vector2(-1, 1).normalized(), Vector2.LEFT, Vector2(-1, -1).normalized(), Vector2.UP, Vector2(1, -1).normalized()]:
		for k in 22:
			var dt := 1.0 / 15.0
			for g in fila:
				g.marcha(g.position + rumo * NpcAndaS.PASSO * dt, rumo, dt)
				g.anda(dt, jin.global_position)
			await get_tree().process_frame
	_grava = false
	await _foto("andando")
	_ok(fila[0]._aq < 100000, "anda com os quadros da caminhada")
	for g in fila:
		g.anda(0.3, jin.global_position)
		g.anda(0.3, jin.global_position)
	_ok(fila[0]._aq >= 100000, "e para com o quadro parado")
	for g in fila:
		g.queue_free()
	for q in tem:
		c._rondas[q] = tem[q]
		c._lugar[q].pos = onde[q]
	# passeio de verdade: de dia a Rosa e o Seu Bento andam pela rua
	m.solar.set_mode("night" if noite else "day")
	for par in [["rosa", 10.0], ["bento", 10.0], ["bia", 10.0], ["caio", 10.0], ["nico", 10.0], ["teo", 10.0], ["mila", 10.0], ["livia", 10.0], ["iris", 20.0], ["zaira", 20.0], ["brena", 20.0]]:
		var q: String = par[0]
		Rotina.teste = par[1]
		if par[1] > 18.0:
			m.solar.set_mode("night")
		var r: Dictionary = c._rondas[q]
		r.espera = 0.0
		jin.global_position = c._na_ronda(r)[0] + Vector2(-220, 60)
		jin._cam.reset_smoothing()
		if q == "rosa":
			print("ROSA assunto ", ms.assunto("rosa"))
		var p0: Vector2 = c._lugar[q].pos
		var visto := false
		if q == "rosa":                                    # vídeo da Rosa andando com a insígnia da missão em cima, sem tremer
			_grava = true
			_gravador("vid_rosa")
		for k in 60:
			await _dorme(0.1)
			jin.global_position = c._lugar[q].pos + Vector2(-220, 60)
			if c.povo.has(q) and c.povo[q] is NpcAndaS:
				visto = true
		_grava = false
		_ok(visto, "%s aparece na rua às %dh com a arte nova" % [q, int(par[1])])
		_ok(c._lugar[q].pos.distance_to(p0) > 60.0 or float(r.espera) > 0.0, "%s anda pelo passeio" % q)
		await _foto("passeio_%s" % q)
	Rotina.teste = 12.0
	_ok(not Rotina.na_rua("iris", 12.0) and Rotina.na_rua("iris", 20.0) and not Rotina.na_rua("iris", 23.0), "Íris só passeia depois de fechar, até as 22h")
	_ok(Cidadao.falas("brena", 20.0)[0].begins_with("Brena:"), "falas da rua dos lojistas")
	# a Íris na Guilda, do tamanho do Jin
	m.solar.set_mode("night" if noite else "day")
	Rotina.teste = 10.0
	jin.global_position = aqui
	jin._cam.reset_smoothing()
	await _dorme(1.0)
	await _na_loja("guilda_guilda_frente")
	jin.global_position = it.loja._balcao.pos + Vector2(40, 60)
	await _dorme(1.2)
	await _foto("guilda_iris")
	var d: Node2D = it.loja.dono
	_ok(d != null and absf(d.scale.x - 1.14) < 0.01, "Íris na Guilda do tamanho de antes, em cima do banco (escala %s)" % (d.scale.x if d else -1.0))
	_ok(Cidadao.falas("iris", 20.0)[0].contains("banco"), "na rua ela conta do banco")
	print("FIM npctest erros ", erros)
	get_tree().quit()
