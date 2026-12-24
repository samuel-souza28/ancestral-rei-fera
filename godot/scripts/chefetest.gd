extends Node
# --chefetest=pasta: o chefe da caverna, da água tremendo até a queda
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
	var it: Interior = m.torre.interior
	var ge: Gelo = m.monsters.gelo
	var c: ChefeCristal = ge.chefe
	var v = m.hud_node.vitals
	c._venceu = 0.0
	m.torre._vista = {"mirante": true, "trilha": true, "catarata": true, "caverna": true, "lembranca": true}
	m.solar.set_mode("day")
	jin.global_position = Interior.mundo("caverna", Vector2(1450, 1130))
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(2.0)
	_ok(c.m == null and c._treme < 0.0, "de dia não aparece")
	m.solar.set_mode("night")
	var l := 8.0
	while c._treme < 1.2 and l > 0.0:
		await _dorme(0.05)
		l -= 0.05
	await _foto("a_treme")
	while c.m == null and l > 0.0:
		await _dorme(0.05)
		l -= 0.05
	_ok(c.m != null, "nasceu")
	for q in [0.5, 0.9, 1.3, 2.1]:
		while c.m.at < q:
			await _dorme(0.02)
		await _foto("b_nasce_%02d" % int(q * 10))
	while c.m.st != "anda":
		await _dorme(0.02)
		if c.m.st == "salto" and c.m.z > 120.0 and not c.has_meta("s"):
			c.set_meta("s", 1)
			await _foto("c_salta")
	_ok(m.monsters.list.size() == 1, "as slimes saíram: %d" % m.monsters.list.size())
	var solto: bool = OS.get_environment("LUTA") != ""
	var casos := [["pinca", Vector2(0, 120), [0.4, 0.76, 0.95]], ["pinca", Vector2(-190, 20), [0.4, 0.76, 0.95]], ["pinca", Vector2(190, -30), [0.76]], ["martelo", Vector2(-240, 60), [0.6, 0.9, 1.2]], ["leque", Vector2(280, 40), [0.55, 0.95]],
		["salto", Vector2(-230, 30), [0.45, 0.8, 1.2]], ["casca", Vector2(150, 90), [1.0, 1.75]], ["aberto", Vector2(150, 90), [1.0]]]
	for k in casos:
		var P := Interior.mundo("caverna", Vector2(1350, 1080))
		c.m.x = P.x
		c.m.y = P.y
		c.m.z = 0.0
		jin.global_position = P + k[1]
		jin._cam.reset_smoothing()
		v.v.hp = v.mx.hp
		jin.frio = 0.0
		m.monsters.inv = 0.0
		if k[0] == "pinca":
			c._mira()
			c.m.combo = 0
		var hp: float = v.v.hp
		c._faz(k[0])
		for q in k[2]:
			while c.m.st == k[0] and c.m.at < q:
				await _dorme(0.01)
			await _foto("d_%s_%d_%03d" % [k[0], casos.find(k), int(q * 100)])
		if k[0] == "pinca":
			_ok(v.v.hp < hp, "pinça acerta %s: %.0f -> %.0f" % [k[1], hp, v.v.hp])
		c.m.cd = 9.0
		ge._limpa()
	c._faz("anda")
	c.m.cd = 2.5
	jin.global_position = Interior.mundo("caverna", Vector2(1050, 1190))
	jin._cam.reset_smoothing()
	for i in 4:
		await _dorme(0.17)
		await _foto("e_anda_%d" % i)
	# furioso: salto solta slimes, leque dobrado e martelo largo
	c.m.hp = c.m.hpMax * 0.3
	c.m.casca = 3
	m.desmaio.set_process(false)
	for k in ["salto", "leque", "martelo"]:
		c._faz(k)
		while c.m.st == k:
			v.v.hp = v.mx.hp
			await _dorme(0.05)
		c.m.cd = 3.0
	_ok(m.monsters.list.filter(func(o): return o.t == "slimecristal").size() >= 1, "furioso, o salto soltou slime")
	await _foto("e_furia")
	c.m.hp = c.m.hpMax
	c.m.casca = 0
	# luta de verdade: bate até ele cair
	var cascas := 0
	var lvl: float = m.levels.atk("garras").m
	var ant := ""
	var viu := {}
	l = 110.0
	m.desmaio.set_process(false)
	while c.m != null and not c.m.dead and l > 0.0:
		await _dorme(0.1)
		l -= 0.1
		v.v.hp = v.mx.hp
		if c.m == null:
			break
		if c.m.st != ant:
			ant = c.m.st
			viu[ant] = true
			cascas += int(ant == "casca")
		if not (c.m.st in ["salto"]):
			_ok2(c)
		var h: float = c.m.hp
		var fechado: bool = c.m.st == "casca"
		m.monsters.damage(c.m, c.m.hpMax / 170.0 / lvl, 1, 0, 90.0, "garras")
		if fechado and h - c.m.hp > c.m.hpMax / 300.0:
			_ok(false, "a casca deixou passar %.1f" % (h - c.m.hp))
	_ok(cascas == 3, "fechou a casca três vezes: %d" % cascas)
	print("golpes vistos: ", viu.keys(), " sobra ", l)
	_ok(c.m != null and c.m.dead, "caiu")
	for q in [0.2, 0.55, 0.95, 1.3, 2.0]:
		while c.m != null and c.m.deadT < q:
			await _dorme(0.02)
		await _foto("f_morre_%02d" % int(q * 10))
	await _dorme(1.6)
	_ok(c.m == null and not c.luta and not c._barra.visible, "acabou")
	await _dorme(3.0)
	_ok(c._treme < 0.0, "não volta logo")
	c._venceu = 0.0
	jin.global_position = Interior.mundo("caverna", Vector2(1450, 1130))
	await _dorme(6.0)
	_ok(c.m != null, "volta depois do prazo")
	it.vai("catarata", Interior.mundo("catarata", Vector2(1010, 1240)), 4)
	await _dorme(3.0)
	_ok(c.m == null and not c.luta, "sair da caverna encerra a luta")
	print("FIM chefe, erros: ", erros)
	get_tree().quit(1 if erros else 0)


func _ok2(c: ChefeCristal) -> void:
	if c.m.st == "anda" and not (c._cabe(Vector2(c.m.x, c.m.y)) or c._cabe(Vector2(c.m.x, c.m.y - 3)) or c._cabe(Vector2(c.m.x - 3, c.m.y)) or c._cabe(Vector2(c.m.x + 3, c.m.y)) or c._cabe(Vector2(c.m.x, c.m.y + 3))):
		_ok(false, "fora do chão em %s" % str(Interior.na_arte("caverna", Vector2(c.m.x, c.m.y))))
