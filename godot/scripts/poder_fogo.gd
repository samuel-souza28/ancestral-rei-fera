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
var _vivos := {}                                # nome da peça -> nó com o fogo que se mexe (elem_fogo.gdshader)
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
	_vivo("meteoro", Vector2(0.70, -0.714), Vector2(74, 205), 46.0, 225.0)
	_vivo("lanca", Vector2(-1, 0), Vector2(520, 120), 60.0, 470.0)
	_vivo("erupcao", Vector2(0, -1), Vector2(124, 165), 16.0, 150.0)


func _vivo(n: String, d: Vector2, raiz: Vector2, r0: float, r1: float) -> void:
	var no := Node2D.new()
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/elem_fogo.gdshader")
	mt.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	mt.set_shader_parameter("tam", _t(n).get_size())
	mt.set_shader_parameter("dir", d)
	mt.set_shader_parameter("raiz", raiz)
	mt.set_shader_parameter("r0", r0)
	mt.set_shader_parameter("r1", r1)
	no.material = mt
	no.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	no.draw.connect(_desenha_vivo.bind(n, no))
	add_child(no)
	move_child(no, 0)
	_vivos[n] = no


# a peça com uma folga em volta, para a chama ter para onde ir
func _folga(no: Node2D, tx: Texture2D, canto: Vector2, sem: float, a: float) -> void:
	var z := tx.get_size()
	var f := 0.22
	var q := PackedVector2Array()
	var uv := PackedVector2Array()
	for c: Vector2 in [Vector2(-f, -f), Vector2(1 + f, -f), Vector2(1 + f, 1 + f), Vector2(-f, 1 + f)]:
		q.append(canto + z * c)
		uv.append(c)
	var cor := Color(fposmod(sem, 1.0), 1, 1, a)
	no.draw_primitive(q, PackedColorArray([cor, cor, cor, cor]), uv, tx)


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
				_ob.append({"q": "meteoro", "t": -0.20 * k, "alvo": null, "f": _val(3, nv, 1), "s": randf_range(0.85, 1.15), "r": randf()})
		4:
			var d: Vector2 = lutas.mira(520.0)
			_ob.append({"q": "cobra", "t": 0.0, "max": _val(4, nv), "p": P + d * 24.0, "a": d.angle(), "h": [], "ja": {}, "no": _cobra_no(), "f": 110.0, "boca": 0.0, "morde": -9.0, "lingua": 0.0, "prox": 0.5, "vel": 200.0})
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
	for n in _vivos:
		_vivos[n].material.set_shader_parameter("t", fmod(t, 200.0))
		_vivos[n].queue_redraw()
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


const QUEDA := 0.92                                # tempo no ar: dá para ver o fogo correndo
const VEM := Vector2(390, -436)                    # de onde o meteoro vem: a mesma inclinação do desenho
func _onde(o: Dictionary) -> Vector2:                    # cai cada vez mais depressa
	return o.alvo + VEM * (1.0 - pow(clampf(o.t / QUEDA, 0.0, 1.0), 1.35))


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
	if o.t < QUEDA:
		var q := _onde(o)
		for k in 3:                                       # brasas que ficam para trás
			var w: Vector2 = q + VEM.normalized() * randf_range(10, 130) * o.s + Vector2(randf_range(-16, 16), randf_range(-16, 16))
			var z: float = o.alvo.y - w.y + 6.0
			pod.fire.parts.append({"x": w.x, "y": o.alvo.y + 6.0, "z": z, "vx": randf_range(10, 60), "vy": 0.0, "vz": randf_range(10, 90), "life": randf_range(0.35, 0.7), "age": 0.0, "col": "fire", "r": 1.2 + randf() * 2.0})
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
	var fogo := Node2D.new()                              # chamas vivas ao longo do lombo, atrás do corpo
	fogo.show_behind_parent = true
	fogo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fogo.material = _mc
	fogo.draw.connect(_desenha_crina.bind(n, fogo))
	n.add_child(fogo)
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
	var dist: float = o.p.distance_to(Vector2(m.x, m.y)) if m != null else 1e9
	var mordeu: float = o.t - o.morde
	# a boca só abre com inimigo por perto: entreabre ao sentir, escancara no bote e fecha com força na mordida
	var abre := 0.0
	if dist < 250.0:
		abre = lerpf(1.0, 0.38, smoothstep(70.0, 230.0, dist))
	if mordeu < 0.16:
		abre = 0.0
	if abre > 0.3 and float(o.get("abre", 0.0)) <= 0.3 and mordeu > 0.6:
		lutas.som(0.45, 0.5, 5200, 2600, 0.6, "highpass")      # sibilo
	o["abre"] = abre
	o.boca = move_toward(o.boca, abre, dt * (16.0 if mordeu < 0.16 else 6.5))
	o.prox -= dt                                             # a língua: sai, vibra e volta
	if o.prox <= 0.0:
		o.lingua = 0.0001
		o.prox = randf_range(0.55, 0.9) if dist < 250.0 else randf_range(0.8, 1.5)
	if o.lingua > 0.0:
		o.lingua += dt / 0.46
		if o.lingua >= 1.0:
			o.lingua = 0.0
	o.vel = lerpf(o.vel, (390.0 if dist < 130.0 and mordeu > 0.4 else 280.0) if m != null else 185.0, 1.0 - exp(-dt * 7.0))      # passeia devagar, dá o bote depressa
	o.a = rotate_toward(o.a, quer, dt * 5.4)
	var u := Vector2.from_angle(o.a + (0.80 if dist > 130.0 else 0.35) * sin(o.t * 6.6))
	o.p += u * Vector2(1.0, 0.80) * o.vel * dt
	if o.h.is_empty() or o.h[0].distance_to(o.p) > 3.0:
		o.h.push_front(o.p)
		if o.h.size() > 240:
			o.h.pop_back()
	o.no.position = o.p
	o.no.set_meta("o", o)
	o.no.queue_redraw()
	o.no.get_child(0).queue_redraw()
	for x in lutas.vivos(o.p, 30.0):
		if t - float(o.ja.get(x.id, -9.0)) > 0.55:
			o.ja[x.id] = t
			o.morde = o.t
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
func _desenha_vivo(n: String, no: Node2D) -> void:
	var tx := _t(n)
	for o in _ob:
		if n == "lanca" and o.q == "lanca":
			var k := smoothstep(0.0, 0.16, o.t) * (1.0 - smoothstep(0.80, 0.95, o.t))
			var e := 0.27 * (0.6 + 0.4 * k)
			for j in range(3, -1, -1):
				if j > 0 and o.t < 0.16:
					continue
				no.draw_set_transform(o.p - o.d * j * 20.0, o.d.angle(), Vector2(e * (1.0 + j * 0.12), e * (1.0 - j * 0.14)))
				_folga(no, tx, Vector2(-tx.get_width() * 0.62, -tx.get_height() * 0.55), 0.13 * j, k * [1.0, 0.36, 0.20, 0.10][j])
		elif n == "meteoro" and o.q == "meteoro" and o.t >= 0.0 and o.alvo != null:
			var u: float = clampf(o.t / QUEDA, 0.0, 1.0)
			var a := smoothstep(0.0, 0.14, u)
			var e: float = 0.44 * o.s
			var q := _onde(o)
			var v := VEM.normalized()
			for j in [2, 1, 0]:                                # duas labaredas soltas atrás e o meteoro na frente
				var g: float = e * (1.0 + 0.16 * j)
				no.draw_set_transform(q + v * j * (30.0 + 14.0 * sin(t * 9.0 + j * 2.0)) * o.s, 0.05 * sin(t * 13.0 + o.r * 9.0) + 0.03 * j, Vector2(g, g))
				_folga(no, tx, Vector2(-74, -205), o.r + 0.31 * j, a * [1.0, 0.50, 0.28][j])
		elif n == "erupcao" and o.q == "estouro":
			var u: float = o.t / o.max
			var e: float = (0.38 + 0.42 * (1.0 - pow(1.0 - u, 2.0))) * o.g
			no.draw_set_transform(o.p + Vector2(0, 8), 0.0, Vector2(-e if o.v else e, e))
			_folga(no, tx, Vector2(-tx.get_width() * 0.49, -tx.get_height()), o.g, 1.0 - u * u)
		elif n == "erupcao" and o.q == "vulcao" and float(o.get("k", 0.0)) > 0.9:
			for j in 3:                                     # golfadas que se revezam
				var u := fposmod(t * 1.5 + j / 3.0, 1.0)
				var e := 0.36 + 0.36 * u
				no.draw_set_transform(o.p + Vector2(-2, 24.0 - 128.0 * o.k), 0.05 * sin(t * 6.0 + j), Vector2(e if j % 2 == 0 else -e, e * 1.15))
				_folga(no, tx, Vector2(-tx.get_width() * 0.49, -tx.get_height()), j * 0.3, sin(u * PI))
	no.draw_set_transform(Vector2.ZERO)


func _lz(n: Node2D, p: Vector2, r: float, a: float, y := 1.0) -> void:
	n.draw_texture_rect(brilho, Rect2(p - Vector2(r, r * y), Vector2(r, r * y) * 2.0), false, Color(1, 1, 1, clampf(a, 0.0, 1.0)))


func _desenha_luz() -> void:
	for o in _ob:
		match o.q:
			"lanca": _lz(_luz, o.p + o.d * 26.0, 74.0, 0.55 * smoothstep(0.0, 0.16, o.t) * (1.0 - smoothstep(0.80, 0.95, o.t)))
			"meteoro":
				if o.t >= 0.0 and o.alvo != null:
					_lz(_luz, _onde(o), 62.0 + 6.0 * sin(t * 27.0), 0.42)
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
			"cobra": _lz(_luz, o.p - Vector2(0, 14), 80.0, (0.16 + 0.14 * o.boca) * smoothstep(0.0, 0.3, o.t) * (1.0 - smoothstep(o.max - 0.4, o.max, o.t)))


func _desenha_chao() -> void:
	for o in _ob:
		match o.q:
			"muro":
				var a: float = smoothstep(0.0, 0.35, o.t) * (1.0 - smoothstep(o.max - 0.5, o.max, o.t))
				for k in 5:
					_lz(_chao, o.p + o.u * (k - 2) * 44.0, 78.0, a * (0.40 + 0.07 * sin(t * 9.0 + k * 2.0)), 0.56)
			"meteoro":                                          # o alvo acende no chão antes da queda
				if o.t >= 0.0 and o.alvo != null:
					var u: float = clampf(o.t / QUEDA, 0.0, 1.0)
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
	n.set_meta("pts", pts)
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
		W.append(12.5 * (1.0 - pow(u, 2.2)) * (0.78 + 0.22 * smoothstep(0.0, 0.10, u)) * (1.0 + 0.07 * sin(pts[i][1] * 0.055 - o.t * 11.0)) + 0.6)      # os músculos correm pelo corpo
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
	var g: Vector2 = pts[0][0] - pts[2][0]
	var an: float = g.angle() + 0.07 * sin(o.t * 5.0) * (1.0 - o.boca)      # procura com a cabeça quando não há ninguém
	_cabeca(n, o, alto + Vector2(0, -3), an, g.x >= 0.0, a)


const DOBRA := Vector2(106, 81)                            # onde a mandíbula prende, na tela da cabeça (160x155)
func _cabeca(n: Node2D, o: Dictionary, p: Vector2, an: float, dir: bool, a: float) -> void:
	var e := 0.387                                          # o desenho olha para a esquerda
	n.draw_set_transform(p, an if dir else an - PI, Vector2(-e if dir else e, e))
	var c := Vector2(-112, -66.5)
	var cor := Color(1, 1, 1, a)
	var gira: float = deg_to_rad(40.0) * (1.0 - o.boca)
	var vira := func(q: Vector2) -> Vector2: return c + DOBRA + (q - DOBRA).rotated(gira)
	# fundo da boca: preso em cima no crânio e embaixo na mandíbula
	if o.boca > 0.05:
		var up: Array = [Vector2(44, 91), Vector2(97, 80)]
		var ab: Array = [Vector2(84, 122), Vector2(56, 130)]
		var uv := PackedVector2Array()
		for q in up + ab:
			uv.append(q / Vector2(160, 155))
		n.draw_primitive(PackedVector2Array([c + up[0], c + up[1], vira.call(ab[0]), vira.call(ab[1])]), PackedColorArray([cor, cor, cor, cor]), uv, _t("cobra_goela"))
	# mandíbula
	var z := Vector2(160, 155)
	var qd := PackedVector2Array()
	for q: Vector2 in [Vector2.ZERO, Vector2(z.x, 0), z, Vector2(0, z.y)]:
		qd.append(vira.call(q))
	n.draw_primitive(qd, PackedColorArray([cor, cor, cor, cor]), PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), _t("cobra_queixo"))
	_lingua(n, o, c, a)
	n.draw_texture(_t("cobra_cranio"), c, cor)
	n.draw_set_transform(Vector2.ZERO)


# língua bífida: sai pela frente da boca, chicoteia e volta
func _lingua(n: Node2D, o: Dictionary, c: Vector2, a: float) -> void:
	var fora: float = sin(o.lingua * PI) if o.lingua > 0.0 else 0.0
	fora = maxf(fora, 0.42 * o.boca)
	if fora < 0.04:
		return
	var de: Vector2 = c + Vector2(34, 97).lerp(Vector2(60, 118), o.boca)
	var L: float = lerpf(92.0, 104.0, o.boca) * fora
	var ang := lerpf(0.05, 0.42, o.boca)
	var pt := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		var q := Vector2(-L * u, sin(u * 5.0 - o.t * 34.0) * 9.0 * u * fora + 10.0 * u * u)
		pt.append(de + q.rotated(-ang))
	for passo in 2:
		var cor := Color(0.62, 0.10, 0.02, a) if passo == 0 else Color(1.0, 0.62, 0.16, a)
		for i in 5:
			n.draw_line(pt[i], pt[i + 1], cor, (9.5 if passo == 0 else 5.6) * (1.0 - i * 0.09), true)
		var v: Vector2 = (pt[6] - pt[5]).normalized()
		for l: float in [-1.0, 1.0]:                         # as duas pontas
			var m: Vector2 = pt[5] + v.rotated(l * 0.38) * L * 0.20
			var f: Vector2 = m + v.rotated(l * (0.75 + 0.18 * sin(o.t * 40.0 + l))) * L * 0.20
			n.draw_line(pt[5], m, cor, 6.4 if passo == 0 else 3.4, true)
			n.draw_line(m, f, cor, 4.6 if passo == 0 else 1.9, true)


func _desenha_crina(n: Node2D, fogo: Node2D) -> void:
	if not n.has_meta("pts") or not n.has_meta("o"):
		return
	var o: Dictionary = n.get_meta("o")
	var pts: Array = n.get_meta("pts")
	var a := smoothstep(0.0, 0.4, o.t) * (1.0 - smoothstep(o.max - 0.45, o.max, o.t))
	var tx := _t("muro")
	for i in range(2, pts.size() - 2, 4):
		var u: float = i / float(pts.size())
		var g: float = lerpf(1.0, 0.55, u) * (0.85 + 0.25 * sin(i * 2.7))
		var w := 21.0 * g
		var h := 52.0 * g
		var q: Vector2 = pts[i][0] - o.p + Vector2(0, -8)
		fogo.draw_texture_rect_region(tx, Rect2(q.x - w, q.y - h, w * 2.0, h), Rect2([0, 1, 3, 2][(i / 4) % 4] * 150, 0, 150, 330), Color(fposmod(i * 0.137, 1.0), 1, 1, a * 0.85))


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
					l.append([_onde(o), 120.0, 0.5])
			"cobra": l.append([o.p - Vector2(0, 10), 130.0, 0.55])
			"vulcao": l.append([o.p - Vector2(0, 70), 260.0, 0.75 * float(o.get("k", 0.0))])
			"roda": l.append([o.p - Vector2(0, 34), 120.0, 0.55])
			"estouro": l.append([o.p, 140.0 * o.g, 0.7 * (1.0 - o.t / o.max)])
	return l
