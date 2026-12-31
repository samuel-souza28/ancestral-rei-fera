extends Node2D
# Os seis poderes de luta do Fogo. A arte sai dos ícones do Samuel (tools/arte_poder_fogo.py), lisa, e as labaredas são de elem_chama.gdshader.
var lutas
var pod
var player: Node2D
var monsters: Monsters
var brilho: Texture2D
var t := 0.0
var _ob: Array = []                            # tudo que está em cena
var _luz: Node2D                                # soma de luz, por cima
var _chao: Node2D                               # luz e rachaduras no chão
var _mc: ShaderMaterial
var _tx := {}
const RACHA := Color("#ff8a2a")


func _ready() -> void:
	z_index = 9
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	brilho = NightLights._radial(64, [[0.0, Color(1.0, 0.86, 0.55, 1.0)], [0.35, Color(1.0, 0.50, 0.12, 0.50)], [1.0, Color(1.0, 0.24, 0.02, 0.0)]])
	_luz = Node2D.new()
	Torre._soma(_luz)
	_luz.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_luz.draw.connect(_desenha_luz)
	add_child(_luz)
	_chao = Node2D.new()
	Torre._soma(_chao)
	_chao.z_as_relative = false
	_chao.z_index = -11
	_chao.draw.connect(_desenha_chao)
	add_child(_chao)
	_mc = ShaderMaterial.new()
	_mc.shader = load("res://scripts/elem_chama.gdshader")
	_mc.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))


func _t(n: String) -> Texture2D:
	if not _tx.has(n):
		_tx[n] = load("res://assets/elem/fogo_%s.png" % n)
	return _tx[n]


func _no(tex: Texture2D, p: Vector2) -> Sprite2D:              # peça na fila de profundidade do cenário
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = p
	Vfx.current.ysort.add_child(s)
	return s


func _val(i: int, nv: int, k := 0) -> float:
	return pod.Regras.valor("fogo%d" % i, nv, k)


func usa(i: int, nv: int) -> void:
	var P := player.global_position
	var c0: Vector2 = lutas.ponta()
	pod.fire.burst(c0.x, P.y, P.y - c0.y, 14, "fire", 90, 0.45, 30)
	match i:
		1:
			var d: Vector2 = lutas.mira(520.0)
			_ob.append({"q": "lanca", "t": 0.0, "p": P + Vector2(0, -52) + d * 10.0, "d": d, "f": _val(1, nv), "ja": {}})
			lutas.som(0.35, 0.8, 300, 1400, 0.8, "bandpass")
		2:
			var d: Vector2 = lutas.mira(300.0)
			var c := P + d * Vector2(105, 85)
			var u := d.orthogonal() * Vector2(1.0, 0.72)
			var nos := []
			for k in 9:
				var s := _no(_t("muro"), c + u * (k - 4) * 21.0 + d * 7.0 * cos((k - 4) * 0.5) + Vector2(0, randf_range(-3, 3)))
				s.material = _mc
				s.region_enabled = true
				s.region_rect = Rect2([1, 2, 0, 3][k % 4] * 150, 0, 150, 330)
				s.centered = false
				s.offset = Vector2(-75, -318)
				s.set_meta("e", randf_range(0.34, 0.44) * (1.0 - 0.05 * absf(k - 4)))
				s.flip_h = false
				s.modulate = Color(randf(), 1.0, 1.0, 0.0)
				nos.append(s)
			_ob.append({"q": "muro", "t": 0.0, "max": _val(2, nv), "p": c, "u": u, "nos": nos, "bate": 0.3, "f": 55.0})
			lutas.som(0.9, 0.9, 200, 900)
		3:
			for k in int(_val(3, nv)):
				_ob.append({"q": "meteoro", "t": -0.20 * k, "alvo": null, "f": _val(3, nv, 1), "s": randf_range(0.85, 1.15)})
		4:
			var d: Vector2 = lutas.mira(520.0)
			_ob.append({"q": "cobra", "t": 0.0, "max": _val(4, nv), "p": P + d * 24.0, "a": d.angle(), "h": [], "ja": {}, "no": _cobra_no(), "f": 110.0})
			lutas.som(0.7, 0.8, 900, 240, 0.7, "bandpass")
		6:
			var c: Vector2 = lutas.meio(420.0, 150.0)
			var s := _no(_t("vulcao"), c + Vector2(0, 16))
			s.centered = false
			s.region_enabled = true
			_ob.append({"q": "vulcao", "t": 0.0, "max": _val(6, nv) + 0.6, "p": c, "no": s, "cospe": 0.75, "f": 75.0})
			lutas.som(1.2, 1.1, 90, 220)
			lutas.treme(0.35)
		8:
			var n := 2 if nv >= 6 else 1
			for k in n:
				var s := _no(_t("roda"), P)
				_ob.append({"q": "roda", "t": 0.0, "max": _val(8, nv), "a": TAU * k / n, "no": s, "ja": {}, "f": 65.0, "p": P, "h": []})
			lutas.som(0.5, 0.7, 400, 1100, 0.8, "bandpass")


func _queima(m: Dictionary, s := 3.0) -> void:
	if not m.dead:
		pod.pas.queima(m, s)


func _estouro(p: Vector2, g: float) -> void:                # labareda que sobe, clarão e rachadura
	_ob.append({"q": "estouro", "t": 0.0, "max": 0.45, "p": p, "g": g, "v": randf() < 0.5})
	_ob.append({"q": "racha", "t": 0.0, "max": 1.4, "p": p, "g": g, "s": randi()})
	pod.fire.burst(p.x, p.y, 8, int(14 * g), "fire", 130, 0.6, 60)


# ---------------------------------------------------------------- o tempo
func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if _ob.is_empty():
		if visible:
			visible = false
		return
	visible = true
	t += dt
	_mc.set_shader_parameter("t", fmod(t, 200.0))
	for i in range(_ob.size() - 1, -1, -1):
		var o: Dictionary = _ob[i]
		o.t += dt
		var fica := true
		match o.q:
			"lanca": fica = _lanca(o, dt)
			"muro": fica = _muro(o, dt)
			"meteoro": fica = _meteoro(o)
			"cobra": fica = _cobra(o, dt)
			"vulcao": fica = _vulcao(o, dt)
			"roda": fica = _roda(o, dt)
			"lava": fica = _lava(o)
			_: fica = o.t < o.max
		if not fica:
			for n in o.get("nos", [o.no] if o.has("no") else []):
				n.queue_free()
			_ob.remove_at(_ob.find(o))
	queue_redraw()
	_luz.queue_redraw()
	_chao.queue_redraw()


func _lanca(o: Dictionary, dt: float) -> bool:
	if o.t < 0.16:                                    # forma-se ao lado do Jin
		o.p = player.global_position + Vector2(0, -52) + o.d * 10.0
		return true
	o.p += o.d * 1050.0 * dt
	var base: Vector2 = o.p + Vector2(0, 40)
	for m in lutas.vivos(base, 120.0):
		var r: Vector2 = Vector2(m.x, m.y) - base
		var ao: float = r.dot(o.d)
		if not o.ja.has(m.id) and ao > -95.0 and ao < 80.0 and absf(r.dot(o.d.orthogonal())) < 34.0 + float(Monsters.MON_T[m.t].r):
			o.ja[m.id] = true
			lutas.golpeia(m, o.f, "fogo", base - o.d * 60.0, 130.0)
			_queima(m)
			_estouro(Vector2(m.x, m.y), 0.6)
			lutas.treme(0.14)
	for k in 3:
		var q: Vector2 = o.p - o.d * randf_range(20, 90)
		pod.fire.parts.append({"x": q.x, "y": q.y + 40.0, "z": 40.0 + randf_range(-9, 9), "vx": -o.d.x * 90.0, "vy": -o.d.y * 90.0, "vz": randf_range(-10, 40), "life": 0.4, "age": 0.0, "col": "fire", "r": 1.4 + randf() * 1.8})
	return o.t < 0.95


func _muro(o: Dictionary, dt: float) -> bool:
	var a := smoothstep(0.0, 0.35, o.t) * (1.0 - smoothstep(o.max - 0.5, o.max, o.t))
	for k in o.nos.size():
		var g: float = a * smoothstep(0.0, 0.25, o.t - absf(k - 4) * 0.05)
		var e: float = o.nos[k].get_meta("e")
		o.nos[k].scale = Vector2(e * 1.15, e * (0.25 + 0.75 * g))
		o.nos[k].modulate.a = g
	o.bate -= dt
	if o.bate <= 0.0 and o.t < o.max - 0.3:
		o.bate = 0.4
		var L: float = o.u.length() * 100.0
		var d: Vector2 = o.u.normalized()
		for m in lutas.vivos(o.p, 150.0):
			var r: Vector2 = Vector2(m.x, m.y) - o.p
			if absf(r.dot(d)) < L + 12.0 and absf(r.dot(d.orthogonal())) < 26.0 + float(Monsters.MON_T[m.t].r):
				lutas.golpeia(m, o.f, "fogo", player.global_position, 26.0)
				_queima(m)
	if randf() < dt * 26.0:
		var q: Vector2 = o.p + o.u * randf_range(-95, 95)
		pod.fire.parts.append({"x": q.x, "y": q.y, "z": randf_range(10, 60), "vx": randf_range(-14, 14), "vy": 0.0, "vz": 60 + randf() * 60, "life": 0.7, "age": 0.0, "col": "fire", "r": 1.0 + randf()})
	return o.t < o.max


const VEM := Vector2(300, -335)                    # de onde o meteoro vem: a mesma inclinação do desenho
func _meteoro(o: Dictionary) -> bool:
	if o.t < 0.0:
		return true
	if o.alvo == null:
		var l: Array = lutas.vivos(player.global_position, 430.0)
		if l.is_empty():
			o.alvo = player.global_position + lutas.frente() * 150.0 + Vector2(randf_range(-150, 150), randf_range(-90, 90))
		else:
			var m: Dictionary = l.pick_random()
			o.alvo = Vector2(m.x, m.y) + Vector2(randf_range(-16, 16), randf_range(-10, 10))
	if o.t < 0.62:
		return true
	_estouro(o.alvo, 1.15 * o.s)
	lutas.treme(0.30)
	lutas.som(0.7, 1.0, 700, 80)
	for m in lutas.vivos(o.alvo, 66.0):
		lutas.golpeia(m, o.f, "fogo", o.alvo, 150.0)
		_queima(m)
	return false


func _cobra_no() -> Node2D:
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	n.draw.connect(_desenha_cobra.bind(n))
	Vfx.current.ysort.add_child(n)
	return n


func _cobra(o: Dictionary, dt: float) -> bool:
	var m = lutas.perto(o.p, 520.0)
	var quer: float = o.a
	if m != null:
		quer = (Vector2(m.x, m.y) - o.p).angle()
		if o.ja.has(m.id) and t - float(o.ja[m.id]) < 0.45:       # acabou de morder: passa reto e dá a volta
			quer = o.a + 0.9
	elif o.p.distance_to(player.global_position) > 120.0:
		quer = (player.global_position - o.p).angle()
	else:
		quer = o.a + 0.8
	o.a = rotate_toward(o.a, quer, dt * 5.4)
	var u := Vector2.from_angle(o.a + 0.80 * sin(o.t * 6.6))
	o.p += u * Vector2(1.0, 0.80) * 265.0 * dt
	if o.h.is_empty() or o.h[0].distance_to(o.p) > 3.0:
		o.h.push_front(o.p)
		if o.h.size() > 240:
			o.h.pop_back()
	o.no.position = o.p
	o.no.set_meta("o", o)
	o.no.queue_redraw()
	for x in lutas.vivos(o.p, 30.0):
		if t - float(o.ja.get(x.id, -9.0)) > 0.55:
			o.ja[x.id] = t
			lutas.golpeia(x, o.f, "fogo", o.p - u * 30.0, 70.0)
			_queima(x)
			_estouro(Vector2(x.x, x.y), 0.45)
	if randf() < dt * 40.0 and o.h.size() > 8:
		var q: Vector2 = o.h[randi() % mini(o.h.size(), 55)]
		pod.fire.parts.append({"x": q.x, "y": q.y, "z": 10.0 + randf() * 10.0, "vx": 0.0, "vy": 0.0, "vz": 34 + randf() * 40, "life": 0.5, "age": 0.0, "col": "fire", "r": 1.2 + randf() * 1.4})
	return o.t < o.max


func _vulcao(o: Dictionary, dt: float) -> bool:
	var tx := _t("vulcao")
	var W := tx.get_width()
	var H := tx.get_height()
	var k := smoothstep(0.0, 0.6, o.t) * (1.0 - smoothstep(o.max - 0.55, o.max, o.t))
	var e := 0.52
	o.no.region_rect = Rect2(0, 0, W, maxf(1.0, H * k))          # brota: o que está abaixo do chão não aparece
	o.no.scale = Vector2(e, e)
	o.no.offset = Vector2(-W / 2.0 + (randf_range(-3, 3) if k < 0.98 else 0.0), -H * k)
	o["k"] = k
	if o.t < 0.6 or o.t > o.max - 0.5:
		lutas.treme(0.16)
		pod.fire.burst(o.p.x + randf_range(-60, 60), o.p.y + 8.0, 4, 1, "smoke", 40, 0.7, 20)
	o.cospe -= dt
	if o.cospe <= 0.0 and k > 0.95:
		o.cospe = 0.26
		var l: Array = lutas.vivos(o.p, 330.0)
		var alvo: Vector2 = o.p + Vector2.from_angle(randf() * TAU) * Vector2(1.0, 0.65) * randf_range(80, 190)
		if not l.is_empty():
			var m: Dictionary = l.pick_random()
			alvo = Vector2(m.x, m.y)
		_ob.append({"q": "lava", "t": 0.0, "max": 0.62, "de": o.p + Vector2(4, -104), "alvo": alvo, "f": o.f, "p": o.p})
		lutas.som(0.25, 0.5, 260, 90)
	return o.t < o.max


func _lava(o: Dictionary) -> bool:
	var u: float = o.t / o.max
	o.p = (o.de as Vector2).lerp(o.alvo, u) - Vector2(0, 4.0 * 78.0 * u * (1.0 - u))
	pod.fire.parts.append({"x": o.p.x, "y": o.p.y + 20.0, "z": 20.0, "vx": 0.0, "vy": 0.0, "vz": 4.0, "life": 0.32, "age": 0.0, "col": "fire", "r": 1.8})
	if u < 1.0:
		return true
	_estouro(o.alvo, 0.6)
	for m in lutas.vivos(o.alvo, 42.0):
		lutas.golpeia(m, o.f, "fogo", o.de, 40.0)
		_queima(m)
	return false


func _roda(o: Dictionary, dt: float) -> bool:
	o.a += dt * 3.7
	var k := smoothstep(0.0, 0.35, o.t) * (1.0 - smoothstep(o.max - 0.35, o.max, o.t))
	o.p = player.global_position + Vector2(cos(o.a) * 88.0, sin(o.a) * 54.0) * k
	o.no.position = o.p
	o.no.offset = Vector2.ZERO
	o.no.scale = Vector2(0.27, 0.27) * k
	o.no.offset = Vector2(0, -42.0 / maxf(0.02, 0.27 * k)).rotated(-o.no.rotation)
	o.no.rotation = fposmod(o.no.rotation + dt * 11.0, TAU)
	o.no.offset = Vector2(0, -42.0 / maxf(0.02, 0.27 * k)).rotated(-o.no.rotation)
	o["k"] = k
	for m in lutas.vivos(o.p, 34.0):
		if t - float(o.ja.get(m.id, -9.0)) > 0.5:
			o.ja[m.id] = t
			lutas.golpeia(m, o.f, "fogo", player.global_position, 90.0)
			_queima(m)
	for x in 2:
		var b := randf() * TAU
		pod.fire.parts.append({"x": o.p.x + cos(b) * 44.0 * k, "y": o.p.y, "z": 42.0 + sin(b) * 44.0 * k, "vx": -sin(b) * 60.0, "vy": 0.0, "vz": cos(b) * 60.0, "life": 0.3, "age": 0.0, "col": "fire", "r": 1.2 + randf() * 1.3})
	return o.t < o.max


# ---------------------------------------------------------------- desenho
func _draw() -> void:
	for o in _ob:
		if o.q == "lanca":
			var k := smoothstep(0.0, 0.16, o.t) * (1.0 - smoothstep(0.80, 0.95, o.t))
			var e := 0.27 * (0.6 + 0.4 * k)
			var tx := _t("lanca")
			for j in range(3, -1, -1):
				if j > 0 and o.t < 0.16:
					continue
				draw_set_transform(o.p - o.d * j * 20.0, o.d.angle(), Vector2(e * (1.0 + j * 0.12), e * (1.0 - j * 0.14)))
				draw_texture(tx, Vector2(-tx.get_width() * 0.62, -tx.get_height() * 0.55), Color(1, 1, 1, k * [1.0, 0.36, 0.20, 0.10][j]))
		elif o.q == "meteoro" and o.t >= 0.0 and o.alvo != null:
			var u: float = clampf(o.t / 0.62, 0.0, 1.0)
			var tx := _t("meteoro")
			var e: float = 0.44 * o.s
			draw_set_transform(o.alvo + VEM * pow(1.0 - u, 0.92), 0.0, Vector2(e, e))
			draw_texture(tx, Vector2(-74, -205), Color(1, 1, 1, smoothstep(0.0, 0.18, u)))
		elif o.q == "estouro":
			var u: float = o.t / o.max
			var e: float = (0.38 + 0.42 * (1.0 - pow(1.0 - u, 2.0))) * o.g
			var tx := _t("erupcao")
			draw_set_transform(o.p + Vector2(0, 8), 0.0, Vector2(-e if o.v else e, e))
			draw_texture(tx, Vector2(-tx.get_width() * 0.49, -tx.get_height()), Color(1, 1, 1, 1.0 - u * u))
		elif o.q == "vulcao" and float(o.get("k", 0.0)) > 0.9:
			var tx := _t("erupcao")
			for j in 3:                                     # golfadas que se revezam
				var u := fposmod(t * 1.5 + j / 3.0, 1.0)
				var e := 0.36 + 0.36 * u
				draw_set_transform(o.p + Vector2(-2, 24.0 - 128.0 * o.k), 0.05 * sin(t * 6.0 + j), Vector2(e if j % 2 == 0 else -e, e * 1.15))
				draw_texture(tx, Vector2(-tx.get_width() * 0.49, -tx.get_height()), Color(1, 1, 1, sin(u * PI)))
	draw_set_transform(Vector2.ZERO)


func _lz(n: Node2D, p: Vector2, r: float, a: float, y := 1.0) -> void:
	n.draw_texture_rect(brilho, Rect2(p - Vector2(r, r * y), Vector2(r, r * y) * 2.0), false, Color(1, 1, 1, clampf(a, 0.0, 1.0)))


func _desenha_luz() -> void:
	for o in _ob:
		match o.q:
			"lanca": _lz(_luz, o.p + o.d * 26.0, 74.0, 0.55 * smoothstep(0.0, 0.16, o.t) * (1.0 - smoothstep(0.80, 0.95, o.t)))
			"meteoro":
				if o.t >= 0.0 and o.alvo != null:
					_lz(_luz, o.alvo + VEM * pow(1.0 - clampf(o.t / 0.62, 0.0, 1.0), 0.92), 62.0, 0.5)
			"lava":
				_lz(_luz, o.p, 30.0, 0.9)
				_luz.draw_circle(o.p, 6.5, Color(1.0, 0.72, 0.25), true, -1.0, true)
				_luz.draw_circle(o.p, 3.6, Color(1.0, 0.95, 0.70), true, -1.0, true)
			"estouro":
				var u: float = o.t / o.max
				_lz(_luz, o.p - Vector2(0, 14), 88.0 * o.g * (0.6 + 0.5 * u), 0.42 * (1.0 - u))
			"vulcao":
				if float(o.get("k", 0.0)) > 0.9:
					_lz(_luz, o.p + Vector2(-3, -108), 86.0, 0.34 + 0.12 * sin(t * 13.0))
			"roda": _lz(_luz, o.p - Vector2(0, 42), 82.0 * o.get("k", 0.0), 0.42)
			"cobra": _lz(_luz, o.p - Vector2(0, 14), 80.0, 0.22 * smoothstep(0.0, 0.3, o.t) * (1.0 - smoothstep(o.max - 0.4, o.max, o.t)))


func _desenha_chao() -> void:
	for o in _ob:
		match o.q:
			"muro":
				var a: float = smoothstep(0.0, 0.35, o.t) * (1.0 - smoothstep(o.max - 0.5, o.max, o.t))
				for k in 5:
					_lz(_chao, o.p + o.u * (k - 2) * 44.0, 78.0, a * (0.40 + 0.07 * sin(t * 9.0 + k * 2.0)), 0.56)
			"meteoro":                                          # o alvo acende no chão antes da queda
				if o.t >= 0.0 and o.alvo != null:
					var u: float = clampf(o.t / 0.62, 0.0, 1.0)
					_lz(_chao, o.alvo, 40.0 + 40.0 * u, 0.25 + 0.55 * u, 0.56)
			"vulcao": _lz(_chao, o.p + Vector2(-20, 14), 170.0, 0.62 * float(o.get("k", 0.0)), 0.50)
			"cobra":
				for j in range(0, mini(o.h.size(), 120), 14):
					_lz(_chao, o.h[j], 34.0, 0.34, 0.56)
			"roda": _lz(_chao, o.p, 56.0 * o.get("k", 0.0), 0.45, 0.50)
			"racha":
				var u: float = o.t / o.max
				var rn := RandomNumberGenerator.new()
				rn.seed = o.s
				_lz(_chao, o.p, 60.0 * o.g, 0.6 * (1.0 - u), 0.56)
				for i in 7:
					var b := i * TAU / 7.0 + rn.randf_range(-0.3, 0.3)
					var L: float = 46.0 * o.g * rn.randf_range(0.6, 1.0) * smoothstep(0.0, 0.10, u)
					var pt := PackedVector2Array()
					for j in 5:
						var q := Vector2.from_angle(b + rn.randf_range(-0.25, 0.25)) * L * j / 4.0
						pt.append(o.p + Vector2(q.x, q.y * 0.56))
					_chao.draw_polyline(pt, Color(RACHA, 0.55 * (1.0 - u)), 3.6, true)
					_chao.draw_polyline(pt, Color(1.0, 0.90, 0.55, 0.9 * (1.0 - u)), 1.4, true)


func _desenha_cobra(n: Node2D) -> void:
	if not n.has_meta("o"):
		return
	var o: Dictionary = n.get_meta("o")
	var h: Array = o.h
	if h.size() < 6:
		return
	var a := smoothstep(0.0, 0.3, o.t) * (1.0 - smoothstep(o.max - 0.45, o.max, o.t))
	var comp := 520.0 * smoothstep(0.0, 0.7, o.t)
	var pts: Array = []                                    # pontos a cada 8 unidades, ao longo do caminho
	var s := 0.0
	var prox := 0.0
	for i in range(1, h.size()):
		var d: float = h[i - 1].distance_to(h[i])
		while prox <= s + d and prox <= comp:
			pts.append([h[i - 1].lerp(h[i], (prox - s) / maxf(d, 0.01)), prox])
			prox += 8.0
		s += d
		if prox > comp:
			break
	if pts.size() < 4:
		return
	var tx := _t("cobra_corpo")
	var alto := Vector2(0, -10)
	var W := []
	var N := []
	for i in pts.size():
		var u: float = pts[i][1] / maxf(comp, 1.0)
		var tg: Vector2 = pts[maxi(0, i - 1)][0] - pts[mini(pts.size() - 1, i + 1)][0]
		N.append(tg.normalized().orthogonal())
		W.append(12.5 * (1.0 - pow(u, 2.2)) * (0.78 + 0.22 * smoothstep(0.0, 0.10, u)) + 0.6)
	for i in range(pts.size() - 2, -1, -1):              # do rabo para a cabeça: o que está à frente cobre
		var p0: Vector2 = pts[i][0] - o.p + alto
		var p1: Vector2 = pts[i + 1][0] - o.p + alto
		var u0: float = pts[i][1] / 118.0
		var u1: float = pts[i + 1][1] / 118.0
		for l: float in [-1.0, 1.0]:                      # vista de cima: lombo no meio, barriga clara nas beiradas
			var q := PackedVector2Array([p0, p1, p1 + N[i + 1] * W[i + 1] * l, p0 + N[i] * W[i] * l])
			if absf((q[1] - q[0]).cross(q[3] - q[0])) + absf((q[2] - q[1]).cross(q[3] - q[2])) < 1.0:
				continue
			n.draw_primitive(q, PackedColorArray([Color(1, 1, 1, a), Color(1, 1, 1, a), Color(0.80, 0.62, 0.55, a), Color(0.80, 0.62, 0.55, a)]), PackedVector2Array([Vector2(u0, 0.12), Vector2(u1, 0.12), Vector2(u1, 0.86), Vector2(u0, 0.86)]), tx)
	var c := _t("cobra_cabeca")
	var g: Vector2 = pts[0][0] - pts[2][0]
	var an := g.angle()
	var dir := g.x >= 0.0                                 # o desenho olha para a esquerda
	n.draw_set_transform(alto + Vector2(0, -3), an if dir else an - PI, Vector2(-0.46 if dir else 0.46, 0.46))
	n.draw_texture(c, Vector2(-108, -52), Color(1, 1, 1, a))
	n.draw_set_transform(Vector2.ZERO)


func luzes() -> Array:
	var l := []
	for o in _ob:
		match o.q:
			"lanca": l.append([o.p, 130.0, 0.6])
			"muro":
				var a: float = smoothstep(0.0, 0.35, o.t) * (1.0 - smoothstep(o.max - 0.5, o.max, o.t))
				l.append([o.p - Vector2(0, 30), 210.0, 0.7 * a])
			"meteoro":
				if o.t >= 0.0 and o.alvo != null:
					l.append([o.alvo + VEM * (1.0 - clampf(o.t / 0.62, 0.0, 1.0)), 120.0, 0.5])
			"cobra": l.append([o.p - Vector2(0, 10), 130.0, 0.55])
			"vulcao": l.append([o.p - Vector2(0, 70), 260.0, 0.75 * float(o.get("k", 0.0))])
			"roda": l.append([o.p - Vector2(0, 34), 120.0, 0.55])
			"estouro": l.append([o.p, 140.0 * o.g, 0.7 * (1.0 - o.t / o.max)])
	return l
