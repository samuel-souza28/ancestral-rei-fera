extends Node2D
# Os cinco poderes de luta do Raio. A lança, a nuvem, o plasma e os raios da nuvem saem dos ícones do Samuel (tools/arte_poder_raio.py); as descargas são vivas, em ouro e azul como nos ícones.
var lutas
var pod
var player: Node2D
var monsters: Monsters
var brilho: Texture2D
var t := 0.0
var _ob: Array = []
var _fa: Array = []                             # faíscas
var _luz: Node2D
var _chao: Node2D
var _sombra: Node2D
var _tx := {}
const OURO := Color(1.0, 0.76, 0.26)
const AZUL := Color(0.30, 0.66, 1.0)
const MIOLO := Color(1.0, 0.98, 0.86)
const PASSO := 215.0


func _ready() -> void:
	z_index = 9
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	brilho = NightLights._radial(64, [[0.0, Color(0.92, 0.97, 1.0, 1.0)], [0.30, Color(0.45, 0.74, 1.0, 0.48)], [1.0, Color(0.20, 0.42, 1.0, 0.0)]])
	_luz = Node2D.new()
	Torre._soma(_luz)
	_luz.z_index = 1
	_luz.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_luz.draw.connect(_desenha_luz)
	add_child(_luz)
	_chao = Node2D.new()
	Torre._soma(_chao)
	_chao.draw.connect(_desenha_chao)
	_sombra = Node2D.new()
	_sombra.draw.connect(_desenha_sombra)
	for n: Node2D in [_sombra, _chao]:
		n.z_as_relative = false
		n.z_index = -11
		add_child(n)


func _t(n: String) -> Texture2D:
	if not _tx.has(n):
		_tx[n] = load("res://assets/elem/raio_%s.png" % n)
	return _tx[n]


func _vivo(tex: String, modo: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _t(tex)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/elem_plasma.gdshader")
	mt.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	mt.set_shader_parameter("modo", modo)
	s.material = mt
	s.modulate.a = 0.0
	return s


func _val(i: int, nv: int, k := 0) -> float:
	return pod.Regras.valor("raio%d" % i, nv, k)


func usa(i: int, nv: int) -> void:
	var P := player.global_position
	var c: Vector2 = lutas.ponta()
	_faisca(c, 10, 150.0)
	match i:
		1:
			_ob.append({"q": "corrente", "t": 0.0, "max": 9.0, "vezes": int(_val(1, nv)), "f": _val(1, nv, 1), "elos": [], "ult": null, "ja": {}, "prox": 0.0, "de": c, "fim": -1.0, "s": randi()})
		2:
			var d: Vector2 = lutas.mira(560.0)
			var a := P + Vector2(0, -50) + d * 26.0
			_ob.append({"q": "lanca", "t": 0.0, "max": 0.75, "p": a, "d": d, "L": 600.0, "s": randi()})
			var ch := P + d * 26.0
			for m in lutas.vivos(P + d * 300.0, 420.0):
				var r: Vector2 = Vector2(m.x, m.y) - ch
				if r.dot(d) > -20.0 and r.dot(d) < 600.0 and absf(r.dot(d.orthogonal())) < 32.0 + float(Monsters.MON_T[m.t].r):
					lutas.golpeia(m, _val(2, nv), "raio", P, 150.0)
					_choque(Vector2(m.x, m.y), 1.0)
			_trovao(1.0)
			lutas.treme(0.28)
		3:
			var d: Vector2 = player._input_vector()
			d = d.normalized() if d.length() > 0.3 else lutas.frente()
			player.dir = player._direction_index(d)
			player._request_idle(player.dir)
			monsters.inv = maxf(monsters.inv, 0.55)
			_ob.append({"q": "passo", "t": 0.0, "max": 0.75, "d": d, "falta": PASSO, "cam": [P], "fan": [], "f": 150.0 * (1.0 + 0.06 * (nv - 1)), "ja": {}, "s": randi(), "dentro": true})
			_fantasma(_ob[-1])
			_choque(P, 0.8)
			player.modulate.a = 0.0
			_trovao(0.7)
		4:
			for o in _ob:                              # uma nuvem por vez: a nova toma o lugar
				if o.q == "nuvem":
					o.t = maxf(o.t, o.max - 0.4)
			var s := _vivo("nuvem", 1)
			add_child(s)
			_ob.append({"q": "nuvem", "t": 0.0, "max": _val(4, nv) + 0.8, "p": P, "no": s, "cai": 0.75, "f": 95.0, "cl": 0.0})
			lutas.som(1.4, 0.8, 90, 50)
		7:
			var s := _vivo("plasma", 0)
			Vfx.current.ysort.add_child(s)
			var d: Vector2 = lutas.mira(520.0)
			_ob.append({"q": "plasma", "t": 0.0, "max": _val(7, nv), "p": P + d * 46.0, "d": d, "no": s, "bate": 0.3, "f": 62.0, "arcos": [], "cl": 0.0})
			lutas.som(0.8, 0.5, 140, 520, 3.0, "bandpass")


func _trovao(g: float) -> void:                 # o estalo e o trovão que rola depois
	lutas.som(0.12, 0.9 * g, 5200, 900, 0.6, "highpass")
	lutas.som(0.75, 1.1 * g, 520, 55)


func _faisca(p: Vector2, n: int, v: float) -> void:
	for i in n:
		var d := Vector2.from_angle(randf() * TAU)
		_fa.append({"p": p, "v": d * v * randf_range(0.35, 1.0) + Vector2(0, -40), "t": 0.0, "m": randf_range(0.18, 0.42), "az": randf() < 0.45})


func _choque(p: Vector2, g: float) -> void:      # onde o raio pega: clarão, fios que correm no chão e faíscas
	_ob.append({"q": "choque", "t": 0.0, "max": 0.50, "p": p, "g": g, "s": randi()})
	_faisca(p - Vector2(0, 14), int(9 * g), 210.0)


func _fantasma(o: Dictionary) -> void:           # o vulto azul do Jin que fica para trás
	var o_s: Sprite2D = player._spr
	var s := Sprite2D.new()
	s.texture = o_s.texture
	s.hframes = o_s.hframes
	s.vframes = o_s.vframes
	s.frame = o_s.frame
	s.centered = false
	s.offset = o_s.offset
	s.scale = o_s.scale
	s.flip_h = o_s.flip_h
	s.position = player.global_position + o_s.position
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	Torre._soma(s)
	Vfx.current.ysort.add_child(s)
	o.fan.append([s, o.t])


func _exit_tree() -> void:
	player.modulate.a = 1.0


# ---------------------------------------------------------------- o tempo
func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if _ob.is_empty() and _fa.is_empty():
		if visible:
			visible = false
		return
	visible = true
	t += dt
	for i in range(_fa.size() - 1, -1, -1):
		var f: Dictionary = _fa[i]
		f.t += dt
		f.v = f.v * (1.0 - 3.0 * dt) + Vector2(0, 330.0 * dt)
		f.p += f.v * dt
		if f.t >= f.m:
			_fa.remove_at(i)
	for o in _ob.duplicate():
		o.t += dt
		var fica := true
		match o.q:
			"corrente": fica = _corrente(o, dt)
			"passo": fica = _passo(o, dt)
			"nuvem": fica = _nuvem(o, dt)
			"plasma": fica = _plasma(o, dt)
			_: fica = o.t < o.max
		if not fica:
			if o.has("no"):
				o.no.queue_free()
			_ob.erase(o)
	queue_redraw()
	_luz.queue_redraw()
	_chao.queue_redraw()
	_sombra.queue_redraw()


func _corrente(o: Dictionary, dt: float) -> bool:
	if o.fim >= 0.0:
		return o.t < o.fim
	o.prox -= dt
	if o.prox > 0.0:
		return true
	o.prox = 0.10
	var de: Vector2 = player.global_position if o.ult == null else Vector2(o.ult.x, o.ult.y)
	var m = null
	var d0 := 1e9
	for volta in 2:                                  # primeiro quem ainda não levou; depois ele volta
		for x in lutas.vivos(de, 440.0 if o.ult == null else 270.0):
			if (o.ult != null and x.id == o.ult.id) or (volta == 0 and o.ja.has(x.id)):
				continue
			var d := de.distance_to(Vector2(x.x, x.y)) + (400.0 * int(o.ja.get(x.id, 0)))
			if d < d0:
				d0 = d
				m = x
		if m != null:
			break
	if m == null and o.ult == null:                    # ninguém por perto: o raio salta à frente e se apaga
		var q: Vector2 = player.global_position + lutas.frente() * Vector2(1, 0.75) * 190.0
		o.elos.append({"a": o.de, "m": null, "b": q - Vector2(0, 20), "t": o.t})
		_choque(q, 0.8)
		o.vezes = 0
	elif m == null:
		o.vezes = 0
	else:
		var a = o.de if o.ult == null else null
		o.elos.append({"a": a, "ma": o.ult, "m": m, "b": Vector2(m.x, m.y - 24.0 - float(m.z)), "t": o.t})
		o.ja[m.id] = int(o.ja.get(m.id, 0)) + 1
		o.ult = m
		o.vezes -= 1
		lutas.golpeia(m, o.f, "raio", de, 45.0)
		_choque(Vector2(m.x, m.y), 0.7)
		lutas.treme(0.10)
		lutas.som(0.16, 0.8, 4200, 700, 0.7, "bandpass")
	if o.vezes <= 0:
		o.fim = o.t + 0.55
		_trovao(0.5)
	return true


func _passo(o: Dictionary, dt: float) -> bool:
	if o.dentro:
		var q0: Vector2 = player.global_position
		var anda: float = minf(o.falta, 1650.0 * dt)
		player._move(o.d.x * anda, o.d.y * anda * 0.86)
		var q1: Vector2 = player.global_position
		o.falta -= anda
		if o.cam[-1].distance_to(q1) > 52.0 and o.falta > 30.0:
			o.cam.append(q1)
			_fantasma(o)
		for m in lutas.vivos((q0 + q1) * 0.5, 46.0 + q0.distance_to(q1) * 0.5):
			if not o.ja.has(m.id):
				o.ja[m.id] = true
				lutas.golpeia(m, o.f, "raio", q0, 90.0)
				_choque(Vector2(m.x, m.y), 0.7)
		if o.falta <= 0.5 or q0.distance_to(q1) < anda * 0.15 or player.special:
			o.dentro = false
			o.cam.append(q1)
			player.modulate.a = 1.0
			player.conjura = null
			_choque(q1, 1.15)
			lutas.treme(0.16)
			o.t = 0.0
	for f in o.fan:
		var k := 1.0 - clampf((o.t if not o.dentro else 0.0) / 0.6, 0.0, 1.0)
		(f[0] as Sprite2D).modulate = Color(0.30, 0.66, 1.0, 0.75 * k * k)
	if o.t < o.max:
		return true
	for f in o.fan:
		f[0].queue_free()
	return false


func _nuvem(o: Dictionary, dt: float) -> bool:
	var a := smoothstep(0.0, 0.6, o.t) * (1.0 - smoothstep(o.max - 0.5, o.max, o.t))
	o["a"] = a
	o.p = o.p.lerp(player.global_position, 1.0 - exp(-dt * 5.0))
	o.cl = maxf(0.0, o.cl - dt * 3.2)
	var s: Sprite2D = o.no
	s.position = o.p + Vector2(0, -186.0 + 4.0 * sin(o.t * 1.7) - 26.0 * (1.0 - a))
	s.scale = Vector2(0.50, 0.48) * (0.55 + 0.45 * a) * (1.0 + 0.012 * sin(o.t * 2.3))
	s.modulate.a = a * 0.95
	s.material.set_shader_parameter("t", o.t)
	s.material.set_shader_parameter("clarao", clampf(o.cl + 0.10 * maxf(0.0, sin(o.t * 9.0) * sin(o.t * 3.7)), 0.0, 1.2))
	o.cai -= dt
	if o.cai <= 0.0 and o.t < o.max - 0.6:
		var l: Array = lutas.vivos(o.p, 270.0)
		o.cai = 0.50 if not l.is_empty() else 0.9
		var alvo: Vector2 = o.p + Vector2.from_angle(randf() * TAU) * Vector2(1.0, 0.6) * randf_range(60, 130)
		if not l.is_empty():
			var m: Dictionary = l.pick_random()
			alvo = Vector2(m.x, m.y)
		o.cl = 1.0
		_ob.append({"q": "queda", "t": 0.0, "max": 0.34, "a": s.position + Vector2(clampf(alvo.x - o.p.x, -56.0, 56.0), 34.0), "p": alvo, "s": randi()})
		_choque(alvo, 0.9)
		_trovao(0.55)
		lutas.treme(0.12)
		for m in lutas.vivos(alvo, 34.0):
			lutas.golpeia(m, o.f, "raio", alvo - Vector2(0, 20), 50.0)
	return o.t < o.max


func _plasma(o: Dictionary, dt: float) -> bool:
	var a := smoothstep(0.0, 0.35, o.t) * (1.0 - smoothstep(o.max - 0.3, o.max, o.t))
	o["a"] = a
	var m = lutas.perto(o.p, 420.0)
	if m != null:
		var d: Vector2 = Vector2(m.x, m.y) - o.p
		if d.length() > 12.0:
			o.d = (o.d as Vector2).lerp(d.normalized(), 1.0 - exp(-dt * 2.4)).normalized()
	o.p += o.d * Vector2(1.0, 0.8) * 84.0 * dt
	o.cl = maxf(0.0, o.cl - dt * 3.0)
	var s: Sprite2D = o.no
	s.position = o.p + Vector2(0, 14)
	var e: float = 0.44 * a * (1.0 + 0.03 * sin(o.t * 11.0))
	s.scale = Vector2(maxf(e, 0.01), maxf(e, 0.01))
	s.offset = Vector2(0, (-72.0 + 5.0 * sin(o.t * 2.6)) / maxf(e, 0.05))
	s.modulate.a = a
	s.material.set_shader_parameter("t", o.t)
	s.material.set_shader_parameter("clarao", o.cl * 0.18)
	o.bate -= dt
	if o.bate <= 0.0 and o.t < o.max - 0.15:
		o.bate = 0.42
		o.arcos.clear()
		for x in lutas.vivos(o.p, 104.0):
			o.arcos.append([x, o.t])
			lutas.golpeia(x, o.f, "raio", o.p, 14.0)
			_choque(Vector2(x.x, x.y), 0.55)
			o.cl = 1.0
		if o.cl == 1.0:
			lutas.som(0.20, 0.6, 3600, 500, 0.8, "bandpass")
	return o.t < o.max


# ---------------------------------------------------------------- desenho
func _pontos(a: Vector2, b: Vector2, rn: RandomNumberGenerator, solto: float) -> PackedVector2Array:   # quebra ao meio, várias vezes: o zigue-zague de um raio
	var l := [a, b]
	var des := a.distance_to(b) * 0.13 * solto
	while l[0].distance_to(l[1]) > 15.0 and l.size() < 70:
		var n := [l[0]]
		for i in l.size() - 1:
			var u: Vector2 = (l[i + 1] - l[i]).normalized().orthogonal()
			n.append(l[i].lerp(l[i + 1], rn.randf_range(0.38, 0.62)) + u * rn.randf_range(-des, des))
			n.append(l[i + 1])
		l = n
		des *= 0.56
	return PackedVector2Array(l)


func _risca(n: Node2D, p: PackedVector2Array, c: Color, g: float, k: float) -> void:
	n.draw_polyline(p, Color(c, 0.13 * k), 15.0 * g, true)
	n.draw_polyline(p, Color(c, 0.30 * k), 7.0 * g, true)
	n.draw_polyline(p, Color(c.lerp(MIOLO, 0.35), 0.85 * k), 3.0 * g, true)
	n.draw_polyline(p, Color(MIOLO, k), 1.4 * g, true)


# descarga completa: tronco de ouro, fio azul em volta e galhos que afinam
func _arco(n: Node2D, a: Vector2, b: Vector2, g: float, k: float, s: int, galhos := 3, solto := 1.0) -> void:
	if a.distance_to(b) < 4.0 or k <= 0.01:
		return
	var rn := RandomNumberGenerator.new()
	rn.seed = s + int(t / 0.055) * 977                   # muda de forma a cada instante
	var pt := _pontos(a, b, rn, solto)
	_risca(n, _pontos(a, b, rn, solto * 1.6), AZUL, g * 0.55, k * 0.8)
	_risca(n, pt, OURO, g, k)
	for i in galhos:
		var j := rn.randi_range(1, maxi(1, pt.size() - 2))
		var d := (b - a).normalized().rotated(rn.randf_range(0.5, 1.1) * (1.0 if rn.randf() < 0.5 else -1.0))
		_risca(n, _pontos(pt[j], pt[j] + d * rn.randf_range(22, 62) * g, rn, 1.5), AZUL if i % 2 == 0 else OURO, g * 0.42, k * 0.85)


func _lz(n: Node2D, p: Vector2, r: float, a: float, y := 1.0) -> void:
	n.draw_texture_rect(brilho, Rect2(p - Vector2(r, r * y), Vector2(r, r * y) * 2.0), false, Color(1, 1, 1, clampf(a, 0.0, 1.0)))


func _alvo_vivo(m, b: Vector2) -> Vector2:
	return Vector2(m.x, m.y - 24.0 - float(m.z)) if m != null and not m.dead else b


func _draw() -> void:
	for o in _ob:
		if o.q == "lanca":
			var tx := _t("lanca")
			var u: float = clampf(o.t / 0.26, 0.0, 1.0)
			var k: float = 1.0 - smoothstep(0.20, 0.34, o.t)
			var e := 0.50
			draw_set_transform(o.p + o.d * lerpf(60.0, o.L - 90.0, u), o.d.angle(), Vector2(e * 1.15, e))
			draw_texture(tx, Vector2(-tx.get_width() * 0.6, -tx.get_height() * 0.5), Color(1, 1, 1, k))
	draw_set_transform(Vector2.ZERO)


func _desenha_luz() -> void:
	for f in _fa:
		var k: float = 1.0 - f.t / f.m
		_luz.draw_line(f.p, f.p - f.v * 0.030, Color((AZUL if f.az else OURO).lerp(MIOLO, 0.5), k), 2.0 * k + 0.5, true)
	for o in _ob:
		match o.q:
			"corrente":
				var some: float = 1.0 if o.fim < 0.0 else clampf((o.fim - o.t) / 0.45, 0.0, 1.0)
				for i in o.elos.size():
					var x: Dictionary = o.elos[i]
					x.b = _alvo_vivo(x.m, x.b)
					var a: Vector2 = lutas.ponta() if i == 0 and player.conjura != null else (o.de if i == 0 else o.elos[i - 1].b)
					var novo: float = 1.0 - clampf((o.t - x.t) / 0.18, 0.0, 1.0)
					_arco(_luz, a, x.b, 0.85 + 0.75 * novo, some * (0.75 + 0.25 * novo), o.s + i * 31, 3)
				for x in o.elos:                        # a esfera do ícone em volta de cada um
					var r: float = 34.0 * (1.0 + 0.5 * (1.0 - clampf((o.t - x.t) / 0.16, 0.0, 1.0))) * (1.0 + 0.05 * sin(t * 23.0))
					_luz.draw_set_transform(x.b, t * 2.2, Vector2.ONE)
					_luz.draw_texture_rect(_t("plasma"), Rect2(Vector2(-r, -r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, 0.55 * some))
					_luz.draw_set_transform(Vector2.ZERO)
			"lanca":
				var k: float = 1.0 - smoothstep(0.24, o.max, o.t)
				var ponta: Vector2 = o.p + o.d * lerpf(60.0, o.L, clampf(o.t / 0.24, 0.0, 1.0))
				for i in 9:
					_lz(_luz, o.p.lerp(ponta, i / 8.0), 34.0, 0.34 * k)
				_arco(_luz, o.p, ponta, 1.25 * (0.5 + 0.5 * k), k, o.s, 7, 0.36)
				_arco(_luz, o.p, ponta, 0.7, k * 0.8, o.s + 5, 4, 0.75)
				_lz(_luz, ponta, 90.0, 0.7 * k)
				_lz(_luz, o.p, 60.0, 0.8 * k)
			"passo":
				var k: float = 1.0 if o.dentro else 1.0 - smoothstep(0.05, 0.55, o.t)
				var c: Array = o.cam + ([player.global_position] if o.dentro else [])
				for i in c.size() - 1:
					_arco(_luz, c[i] - Vector2(0, 9), c[i + 1] - Vector2(0, 9), 1.0, k, o.s + i * 17, 2)
					_arco(_luz, c[i] - Vector2(0, 52), c[i + 1] - Vector2(0, 52), 0.6, k * 0.8, o.s + i * 29, 1)
				if o.dentro:
					_lz(_luz, player.global_position - Vector2(0, 46), 74.0, 0.95)
			"queda":                                    # o raio pintado no ícone da nuvem, com a descarga viva por cima
				var k: float = 1.0 - smoothstep(0.10, o.max, o.t)
				var tx := _t(["cai1", "cai1", "cai2", "cai3"][o.s % 4])
				var v: Vector2 = o.p - o.a
				var esc := Vector2(minf(0.8, v.length() / tx.get_height()), v.length() / tx.get_height())
				_luz.draw_set_transform(o.a, v.angle() - PI / 2.0, esc)
				_luz.draw_texture(tx, Vector2(-tx.get_width() * [0.48, 0.48, 0.80, 0.18][o.s % 4], 0), Color(1, 1, 1, k))
				_luz.draw_set_transform(Vector2.ZERO)
				_arco(_luz, o.a, o.p, 1.15, k, o.s, 4)
				_lz(_luz, o.a, 46.0, 0.8 * k)
			"plasma":
				var a: float = o.get("a", 0.0)
				var c: Vector2 = o.p + Vector2(0, -58)
				_lz(_luz, c, 104.0 * a, 0.20 + 0.06 * sin(t * 19.0))
				for i in 3:                               # fios soltos que lambem o chão
					var b := fposmod(o.t * 0.9 + i * 2.1, TAU)
					if fposmod(o.t * 2.3 + i * 0.37, 1.0) < 0.55:
						_arco(_luz, c + Vector2(cos(b) * 50.0, 30.0) * a, o.p + Vector2(cos(b) * 86.0, 16.0 + sin(b) * 26.0), 0.42, 0.8 * a, i * 71, 1)
				for x in o.arcos:
					var k: float = a * (1.0 - clampf((o.t - x[1]) / 0.38, 0.0, 1.0))
					if not x[0].dead:
						_arco(_luz, c, _alvo_vivo(x[0], c), 0.9, k, int(x[0].x) * 3, 2)
			"choque":
				var u: float = o.t / o.max
				_lz(_luz, o.p - Vector2(0, 18), 74.0 * o.g * (0.7 + 0.5 * u), 0.80 * pow(1.0 - u, 1.6))
				if u < 0.75:
					var rn := RandomNumberGenerator.new()
					rn.seed = o.s + int(o.t / 0.07) * 13
					for i in 4:
						var d: Vector2 = Vector2.from_angle(rn.randf() * TAU) * rn.randf_range(24, 46) * o.g
						_risca(_luz, _pontos(o.p - Vector2(0, 20), o.p - Vector2(0, 20) + d, rn, 1.6), AZUL if i % 2 else OURO, 0.5, 1.0 - u)


func _desenha_chao() -> void:
	for o in _ob:
		match o.q:
			"choque":                                   # fios que se espalham pelo chão
				var u: float = o.t / o.max
				_lz(_chao, o.p, 84.0 * o.g, 0.60 * (1.0 - u), 0.55)
				var rn := RandomNumberGenerator.new()
				rn.seed = o.s + int(o.t / 0.09) * 7
				for i in 6:
					var d: Vector2 = Vector2.from_angle(i * TAU / 6.0 + rn.randf_range(-0.4, 0.4)) * Vector2(1.0, 0.55) * 62.0 * o.g * rn.randf_range(0.6, 1.0) * smoothstep(0.0, 0.25, u)
					if d.length() > 6.0:
						_risca(_chao, _pontos(o.p, o.p + d, rn, 1.5), AZUL if i % 2 else OURO, 0.50, 0.9 * (1.0 - u))
			"lanca":
				var k: float = 1.0 - smoothstep(0.12, o.max, o.t)
				for i in 6:
					_lz(_chao, o.p + Vector2(0, 50) + o.d * (40.0 + i * 100.0), 78.0, 0.40 * k, 0.5)
			"plasma": _lz(_chao, o.p, 128.0 * float(o.get("a", 0.0)), 0.55 + 0.08 * sin(t * 15.0), 0.52)
			"nuvem": _lz(_chao, o.p, 150.0, 0.45 * o.cl * float(o.get("a", 0.0)), 0.52)


func _desenha_sombra() -> void:
	for o in _ob:
		if o.q == "nuvem":
			var a: float = o.get("a", 0.0)
			for i in 4:
				_sombra.draw_set_transform(o.p + Vector2(0, 4), 0.0, Vector2(1.0, 0.42))
				_sombra.draw_circle(Vector2.ZERO, 104.0 - i * 15.0, Color(0.02, 0.04, 0.12, 0.085 * a), true, -1.0, true)
	_sombra.draw_set_transform(Vector2.ZERO)


func luzes() -> Array:
	var l := []
	for o in _ob:
		match o.q:
			"lanca": l.append([o.p + o.d * 250.0, 330.0, 0.8 * (1.0 - o.t / o.max)])
			"nuvem": l.append([o.p - Vector2(0, 120), 210.0, (0.22 + 0.5 * minf(1.0, o.cl)) * float(o.get("a", 0.0))])
			"plasma": l.append([o.p - Vector2(0, 44), 210.0, 0.75 * float(o.get("a", 0.0))])
			"choque": l.append([o.p - Vector2(0, 12), 120.0 * o.g, 0.7 * (1.0 - o.t / o.max)])
			"passo":
				if o.dentro:
					l.append([player.global_position - Vector2(0, 40), 150.0, 0.8])
	return l.slice(0, 8)
