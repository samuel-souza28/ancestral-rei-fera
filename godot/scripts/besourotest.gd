extends Node
# --besourotest=pasta: o Besouro de Âmbar anda para as oito direções, briga, entra em fúria, fica atordoado e cai
var dir := ""
var m: Node
var erros := 0


func _dorme(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ok(b: bool, s: String) -> void:
	print("ok    " if b else "ERRO  ", s)
	if not b:
		erros += 1


func _foto(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])


func _ready() -> void:
	await _dorme(2.0)
	var jin: Node2D = m.get_node("YSort/Jin")
	var b: Besouro = m.boss
	var v = m.hud_node.vitals
	m.desmaio.set_process(false)
	m.solar.set_mode(OS.get_environment("LUZ") if OS.get_environment("LUZ") != "" else "day")
	b.test_spawn(20.0)
	await _dorme(4.0)
	while b.m == null or b.m.st != "chase":
		await _dorme(0.1)
	_ok(b.eng, "a luta começou")
	var o = b.m
	# anda atrás do Jin em volta toda
	for k in 8:
		var a := (k - 2) * PI / 4.0
		o.x = Besouro.BX
		o.y = Besouro.BY + 210.0 if k in [4] else Besouro.BY + 20.0
		o.fx = cos(a) * 100.0
		o.fy = sin(a) * 100.0
		o.lado = k
		o.cd = 9.0
		o.mcd = 9.0
		o.st = "chase"
		jin.global_position = Vector2(o.x + cos(a) * 330.0, o.y + sin(a) * 260.0)
		jin._cam.reset_smoothing()
		var x0 := Vector2(o.x, o.y)
		var p0: float = o.passo
		var quadros := {}
		var fps: float = 8.0
		for i in 24:
			await _dorme(0.05)
			v.v.hp = v.mx.hp
			quadros[int(floor(fposmod(float(o.passo), 1.0) * fps))] = true
			if i in [6, 14]:
				await _foto("anda_%d_%d" % [k, i])
		var d := Vector2(o.x, o.y).distance_to(x0)
		_ok(o.an == "Walk" and int(o.lado) == k and d > 25.0 and quadros.size() >= 4, "direção %d: andou %.0f px, %.2f passadas, %d poses, lado %d %s" % [k, d, float(o.passo) - p0, quadros.size(), o.lado, o.an])
	# roda o Jin em volta: conta trocas de lado e de pose
	o.x = Besouro.BX
	o.y = Besouro.BY
	var trocas := 0
	var poses := 0
	var la: int = o.lado
	var an: String = o.an
	for i in 160:
		var a := i * TAU / 80.0
		jin.global_position = Vector2(o.x + cos(a) * 200.0, o.y + sin(a) * 150.0)
		o.cd = 9.0
		o.mcd = 9.0
		await get_tree().process_frame
		await get_tree().process_frame
		v.v.hp = v.mx.hp
		if int(o.lado) != la:
			trocas += 1
			la = o.lado
		if o.an != an:
			poses += 1
			an = o.an
	_ok(trocas <= 20 and poses <= 12, "volta do Jin: %d trocas de lado, %d trocas de pose" % [trocas, poses])
	# luta livre
	o.cd = 0.0
	o.mcd = 0.0
	var viu := {}
	jin.global_position = Vector2(o.x + 60.0, o.y + 110.0)
	for i in 120:
		await _dorme(0.05)
		v.v.hp = v.mx.hp
		viu[o.st] = true
	print("golpes: ", viu.keys())
	await _foto("luta")
	o.x = Besouro.BX
	o.y = Besouro.BY
	jin.global_position = Vector2(Besouro.BX - 30.0, Besouro.BY + 175.0)
	jin._cam.reset_smoothing()
	o.hp = o.hp0 * 0.74
	await _dorme(2.2)
	await _foto("couraca")
	_ok(o.armor, "couraça")
	o.hp = o.hp0 * 0.49
	while o.st != "fury":
		await _dorme(0.1)
		v.v.hp = v.mx.hp
	await _dorme(1.0)
	await _foto("furia")
	for s in m.runes.stones:
		for k in 8:
			b.hit_stone(s, 1.0)
	await _dorme(1.2)
	_ok(o.st == "stun" and o.an == "Stun", "atordoado")
	await _foto("tonto")
	o.furyDone = 2
	o.st = "chase"
	m.monsters.damage(o, 9999.0, 0, 1, 0, "garras")
	for q in [0.2, 0.5, 0.9]:
		while b.m != null and float(o.deadT) < q:
			await _dorme(0.02)
		await _foto("cai_%d" % int(q * 10))
	await _dorme(4.0)
	_ok(not b.on or b.m == null, "acabou")
	print("FIM besouro, erros: ", erros)
	get_tree().quit()
