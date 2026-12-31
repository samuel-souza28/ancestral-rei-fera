extends Node2D
# Os seis poderes de luta de Vento. O ar só se vê pelo que carrega: fios que correm, folhas, poeira e os próprios inimigos.
# Asa, flecha e falcão saem dos ícones do Samuel (tools/arte_poder_vento.py).
var lutas
var pod
var player: Node2D
var monsters: Monsters
var brilho: Texture2D
var t := 0.0
var _ob: Array = []
var _fi: Array = []                              # fios de ar: {p, d, L, amp, v, t, m, w, g, f}
var _fo: Array = []                              # folhas: {p, z, v, vz, a, va, t, m, e, c}
var _po: Array = []                              # poeira
var _luz: Node2D
var _chao: Node2D
var _ar := {}                                    # modo -> nó com o elem_ar
var _asa: Node2D
var asas := 0.0
var asas_max := 1.0
var _tx := {}
var _bpo: Texture2D
var _malha_f: ArrayMesh
const RUIDO := "res://assets/menu/vivo/ruido.png"
const MENTA := Color(0.62, 0.96, 0.90)
const FOLHAS := [Color("#8fc24a"), Color("#d99a3a"), Color("#c8602a"), Color("#6fa33c"), Color("#e6c05a")]


func _ready() -> void:
	z_index = 9
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	brilho = NightLights._radial(64, [[0.0, Color(0.95, 1.0, 0.99, 1.0)], [0.32, Color(0.60, 0.95, 0.88, 0.42)], [1.0, Color(0.30, 0.80, 0.70, 0.0)]])
	_bpo = NightLights._radial(48, [[0.0, Color(1, 1, 1, 0.75)], [0.5, Color(1, 1, 1, 0.40)], [1.0, Color(1, 1, 1, 0.0)]])
	for m in 3:
		var n := Node2D.new()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		n.material = _mat("res://scripts/elem_ar.gdshader")
		n.material.set_shader_parameter("modo", m)
		n.draw.connect(_desenha_ar.bind(m, n))
		add_child(n)
		_ar[m] = n
	_luz = Node2D.new()
	Torre._soma(_luz)
	_luz.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_luz.draw.connect(_desenha_luz)
	add_child(_luz)
	_chao = Node2D.new()
	_chao.z_as_relative = false
	_chao.z_index = -11
	_chao.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_chao.draw.connect(_desenha_chao)
	add_child(_chao)
	_asa = Node2D.new()
	_asa.name = "asas_vento"
	_asa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_asa.visible = false
	_asa.draw.connect(_desenha_asas)
	player.add_child(_asa)


func _exit_tree() -> void:
	player.voa = 0.0
	player.modulate.a = 1.0
	if is_instance_valid(_asa):
		_asa.queue_free()


func _mat(sh: String) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = load(sh)
	mt.set_shader_parameter("ruido", load(RUIDO))
	return mt


func _t(n: String) -> Texture2D:
	if not _tx.has(n):
		_tx[n] = load("res://assets/elem/vento_%s.png" % n)
	return _tx[n]


func _val(i: int, nv: int, k := 0) -> float:
	return pod.Regras.valor("vento%d" % i, nv, k)


func passo() -> float:
	return 1.32 if asas > 0.0 else 1.0


func usa(i: int, nv: int) -> void:
	var P := player.global_position
	match i:
		1:
			var d: Vector2 = lutas.mira(480.0)
			for k in 3:                                          # uma de cada lado e a última reta, mais larga
				_ob.append({"q": "lamina", "t": -0.13 * k, "max": 0.80, "p": P, "d": d.rotated([0.13, -0.13, 0.0][k]), "tomba": [0.62, -0.62, 0.0][k], "g": [0.92, 0.92, 1.25][k], "f": _val(1, nv), "ja": {}, "s": randf(), "saiu": false})
		2:
			asas_max = _val(2, nv)
			asas = asas_max
			_redemoinho(P, 26, 120.0)
			_poeira(P, 14, 1.1, 50.0, 90.0)
			_ob.append({"q": "anel", "t": 0.0, "max": 0.55, "p": P, "r": 170.0})
			lutas.som(1.2, 0.8, 300, 1500, 0.8, "bandpass")
		3:
			for o in _ob:                                       # um tornado por vez
				if o.q == "tornado":
					o.t = maxf(o.t, o.max - 0.5)
			var d: Vector2 = lutas.mira(480.0)
			var nos := []
			var c := P + d * Vector2(95, 78)
			for casca in [1.0, 1.32]:
				var n := MeshInstance2D.new()
				n.mesh = _funil()
				n.material = _mat("res://scripts/elem_tornado.gdshader")
				n.material.set_shader_parameter("casca", casca)
				n.material.set_shader_parameter("k", 0.0)
				RenderingServer.canvas_item_set_custom_rect(n.get_canvas_item(), true, Rect2(-260, -340, 520, 460))
				n.position = c
				Vfx.current.ysort.add_child(n)
				nos.append(n)
			_ob.append({"q": "tornado", "t": 0.0, "max": _val(3, nv) + 0.7, "p": c, "d": d, "nos": nos, "f": 55.0 * (1.0 + 0.08 * (nv - 1)), "bate": 0.4, "no_ar": {}, "sopra": 0.0})
			lutas.som(1.6, 1.2, 120, 420, 0.8, "bandpass")
		5:
			var d: Vector2 = lutas.mira(560.0)
			_ob.append({"q": "flecha", "t": 0.0, "max": 0.86, "p": P + Vector2(0, -48) + d * 18.0, "d": d, "f": _val(5, nv), "ja": {}, "leva": [], "anel": 0.0, "s": randf()})
			lutas.som(0.30, 0.7, 500, 2200, 1.0, "bandpass")
		7:
			for o in _ob:
				if o.q == "bolha":
					o.t = maxf(o.t, o.max - 0.3)
			_ob.append({"q": "bolha", "t": 0.0, "max": _val(7, nv) + 0.4, "p": P, "f": 45.0 * (1.0 + 0.08 * (nv - 1)), "ja": {}, "estoura": false})
			_poeira(P, 16, 1.0, 70.0, 130.0)
			_ob.append({"q": "anel", "t": 0.0, "max": 0.5, "p": P, "r": 190.0})
			lutas.som(0.9, 0.9, 240, 900, 1.2, "bandpass")
		8:
			var m = lutas.perto(P, 460.0)
			var alvo: Vector2 = Vector2(m.x, m.y) if m != null else P + lutas.frente() * Vector2(210, 150)
			_ob.append({"q": "falcao", "t": 0.0, "max": 1.80, "p": P, "de": P, "alvo": alvo, "m": m, "f": _val(8, nv), "caiu": false, "u": (alvo - P).normalized() if alvo.distance_to(P) > 6.0 else lutas.frente(), "alto": 0.0})
			_falcao_arte(_ob[-1])
			monsters.inv = maxf(monsters.inv, 1.55)
			_redemoinho(P, 22, 90.0)
			_poeira(P, 16, 1.2, 40.0, 150.0)
			_ob.append({"q": "anel", "t": 0.0, "max": 0.5, "p": P, "r": 150.0})
			lutas.som(0.5, 1.0, 250, 1700, 0.8, "bandpass")


# funil: primeiro a metade de trás, depois a da frente, de baixo para cima
func _funil() -> ArrayMesh:
	if _malha_f != null:
		return _malha_f
	var N := 48
	var M := 22
	var vt := PackedVector2Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for lado in 2:
		for j in M:
			for i in range(N / 2 if lado == 0 else 0, N if lado == 0 else N / 2):
				var b := vt.size()
				for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					uv.append(Vector2((i + c.x) / N, (j + c.y) / M))
					vt.append(uv[-1])
				ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = vt
	ar[Mesh.ARRAY_TEX_UV] = uv
	ar[Mesh.ARRAY_INDEX] = ix
	_malha_f = ArrayMesh.new()
	_malha_f.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	return _malha_f


# ---------------------------------------------------------------- o que o vento carrega
func _sopro(p: Vector2, d: Vector2, L: float, w := 2.2, m := 0.45, amp := 8.0, v := 260.0, curva := 0.0) -> void:
	_fi.append({"p": p, "d": d.normalized(), "L": L, "w": w, "t": 0.0, "m": m * randf_range(0.8, 1.2), "amp": amp * randf_range(0.4, 1.2), "v": v, "f": randf() * TAU, "g": curva, "r": (1.0 if randf() < 0.5 else -1.0) * randf_range(0.7, 1.25) if randf() < 0.45 and curva == 0.0 else 0.0})
	while _fi.size() > 80:
		_fi.pop_front()


func _folhas(p: Vector2, n: int, d: Vector2, v: float, z := 20.0) -> void:
	for i in n:
		_fo.append({"p": p + Vector2(randf_range(-22, 22), randf_range(-12, 12)), "z": z * randf_range(0.2, 1.6), "v": d * v * randf_range(0.4, 1.1) + Vector2.from_angle(randf() * TAU) * v * 0.25, "vz": randf_range(30, 150), "a": randf() * TAU, "va": randf_range(-11, 11), "t": 0.0, "m": randf_range(0.8, 1.7), "i": randi() % 3, "e": randf_range(0.26, 0.46), "c": FOLHAS.pick_random(), "f": randf() * TAU})
	while _fo.size() > 80:
		_fo.pop_front()


func _redemoinho(p: Vector2, n: int, v: float) -> void:             # folhas que saem girando
	for i in n:
		var a := i * TAU / n
		_folhas(p + Vector2(cos(a) * 34.0, sin(a) * 18.0), 1, Vector2(cos(a + 1.1), sin(a + 1.1) * 0.6), v, 14.0)


func _poeira(p: Vector2, n: int, g: float, ab := 40.0, fora := 40.0) -> void:
	for i in n:
		var a := randf() * TAU
		_po.append({"p": p + Vector2(cos(a), sin(a) * 0.5) * ab * randf(), "v": Vector2(cos(a), sin(a) * 0.5) * fora * randf_range(0.4, 1.0) + Vector2(0, -12), "t": 0.0, "m": randf_range(0.4, 0.9), "r": randf_range(13, 28) * g, "c": Color("#c9c3a4").lerp(Color("#8f9a7c"), randf())})
	while _po.size() > 80:
		_po.pop_front()


# ---------------------------------------------------------------- o tempo
func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_voo(dt)
	if _ob.is_empty() and _fi.is_empty() and _fo.is_empty() and _po.is_empty():
		if visible:
			visible = false
		return
	visible = true
	t += dt
	for n in _ar.values():
		n.material.set_shader_parameter("t", fmod(t, 200.0))
		n.queue_redraw()
	for i in range(_fi.size() - 1, -1, -1):
		var x: Dictionary = _fi[i]
		x.t += dt
		x.d = (x.d as Vector2).rotated(x.g * dt)
		x.p += x.d * x.v * dt
		if x.t >= x.m:
			_fi.remove_at(i)
	for i in range(_fo.size() - 1, -1, -1):
		var x: Dictionary = _fo[i]
		x.t += dt
		x.v *= 1.0 - 1.4 * dt
		x.p += x.v * dt + Vector2(sin(x.t * 5.0 + x.f) * 26.0 * dt, 0)      # cai balançando
		x.vz = maxf(-46.0, x.vz - 210.0 * dt)
		x.z = maxf(0.0, x.z + x.vz * dt)
		x.a += x.va * dt * (1.0 if x.z > 0.5 else 0.0)
		if x.t >= x.m:
			_fo.remove_at(i)
	for i in range(_po.size() - 1, -1, -1):
		var x: Dictionary = _po[i]
		x.t += dt
		x.p += x.v * dt
		x.v *= 1.0 - 2.6 * dt
		if x.t >= x.m:
			_po.remove_at(i)
	for o in _ob.duplicate():
		o.t += dt
		match o.q:
			"lamina": _lamina(o, dt)
			"tornado": _tornado(o, dt)
			"flecha": _flecha(o, dt)
			"bolha": _bolha(o, dt)
			"falcao": _falcao(o, dt)
			"queda": _queda(o, dt)
			"leva": _leva(o, dt)
		if o.t >= o.max:
			for n in o.get("nos", []):
				n.queue_free()
			_ob.erase(o)
	queue_redraw()
	_luz.queue_redraw()
	_chao.queue_redraw()


func _voo(dt: float) -> void:                                 # Asas de Vento
	if asas <= 0.0:
		if _asa.visible:
			_asa.visible = false
			player.voa = 0.0
		return
	asas = maxf(0.0, asas - dt)
	var a := smoothstep(0.0, 0.45, asas_max - asas) * smoothstep(0.0, 0.40, asas)
	var mergulha := _ob.any(func(o): return o.q == "falcao" and not o.caiu)
	if not mergulha:
		player.voa = a * (34.0 + 5.0 * sin(asas * 3.4))
	_asa.visible = true
	_asa.set_meta("a", a)
	_asa.set_meta("t", asas_max - asas)
	var costas: bool = int(player.dir) in [0, 1, 7]
	_asa.show_behind_parent = not costas
	if not costas and _asa.get_index() > 1:
		player.move_child(_asa, 0)
	elif costas and _asa.get_index() < player.get_child_count() - 1:
		player.move_child(_asa, -1)
	_asa.position = Vector2(0, -player.voa - 62.0)
	_asa.queue_redraw()
	var P := player.global_position
	if randf() < dt * 20.0:                                   # o ar que o sustenta
		var ang := randf() * TAU
		_sopro(P + Vector2(cos(ang) * 40.0, sin(ang) * 18.0 - 4.0), Vector2(-sin(ang), cos(ang) * 0.5), 70.0, 2.4, 0.5, 4.0, 150.0, 2.6)
	if player.moving and randf() < dt * 22.0:
		_sopro(P - Vector2(randf_range(-26, 26), player.voa + randf_range(10, 96)), -lutas.frente(), randf_range(50, 90), 1.8, 0.35, 5.0, 60.0)
	if randf() < dt * 5.0:
		_folhas(P, 1, Vector2.from_angle(randf() * TAU), 70.0, 8.0)


func _lamina(o: Dictionary, dt: float) -> void:
	if o.t < 0.0:
		return
	if not o.saiu:
		o.saiu = true
		o.p = player.global_position + Vector2(0, -46) + o.d * 26.0
		lutas.som(0.22, 0.8, 1300, 4200, 1.4, "bandpass")
	var v: float = 760.0 * (1.0 - 0.45 * o.t / o.max)
	o.p += o.d * Vector2(1.0, 0.86) * v * dt
	var base: Vector2 = o.p + Vector2(0, 42)
	if randf() < dt * 85.0:
		_sopro(o.p + (o.d as Vector2).orthogonal() * randf_range(-52, 52) * o.g - o.d * 26.0, o.d, randf_range(70, 170), 2.4, 0.50, 7.0, v * 0.32)
	if randf() < dt * 24.0:
		_folhas(base + (o.d as Vector2).orthogonal() * randf_range(-40, 40), 1, o.d, 190.0, 12.0)
	for m in lutas.vivos(base, 58.0 * o.g):
		if not o.ja.has(m.id):
			o.ja[m.id] = true
			lutas.golpeia(m, o.f, "vento", base - o.d * 50.0, 70.0)
			var M := Vector2(m.x, m.y - 26)
			for k in 7:
				var a := k * TAU / 7.0 + randf_range(-0.3, 0.3)
				_sopro(M + Vector2.from_angle(a) * 12.0, Vector2.from_angle(a), 38.0, 2.2, 0.26, 2.0, 240.0)
			_folhas(M + Vector2(0, 26), 4, o.d, 170.0, 26.0)
			lutas.treme(0.10)


func _tornado(o: Dictionary, dt: float) -> void:
	var k := smoothstep(0.0, 0.55, o.t) * (1.0 - smoothstep(o.max - 0.6, o.max, o.t))
	o["k"] = k
	var m = null
	var d0 := 1e9
	for x in lutas.vivos(o.p, 460.0):                          # persegue quem ainda está no chão
		var dd: float = o.p.distance_to(Vector2(x.x, x.y))
		if not o.no_ar.has(x.id) and dd < d0:
			d0 = dd
			m = x
	if m != null:
		o.d = (o.d as Vector2).lerp((Vector2(m.x, m.y) - o.p).normalized(), 1.0 - exp(-dt * 3.2)).normalized()
	o.p += (o.d * Vector2(1.0, 0.82) * 128.0 + Vector2(cos(o.t * 2.3), sin(o.t * 3.1)) * 26.0) * dt * k
	for n in o.nos:
		n.position = o.p
		n.material.set_shader_parameter("t", o.t * 1.15)
		n.material.set_shader_parameter("k", k)
	o.sopra -= dt
	if o.sopra <= 0.0 and k > 0.4:
		o.sopra = 0.85
		lutas.som(1.3, 0.9, randf_range(150, 260), randf_range(260, 480), 1.0, "bandpass")
		lutas.treme(0.12)
	# poeira e folhas arrancadas do chão, que entram na roda
	if randf() < dt * 34.0 * k:
		_poeira(o.p, 1, 1.25, 34.0, 70.0)
	if randf() < dt * 34.0 * k:
		var a := randf() * TAU
		var h := randf()
		var rr := 74.0 + 70.0 * h * h
		_sopro(o.p + Vector2(cos(a) * rr, sin(a) * rr * 0.42 - h * 190.0), Vector2(-sin(a), cos(a) * 0.42), 95.0, 2.6, 0.5, 4.0, 330.0, 3.6)
	o.bate -= dt
	var bate: bool = o.bate <= 0.0 and o.t < o.max - 0.4
	if bate:
		o.bate = 0.45
	for x in lutas.vivos(o.p, 150.0):
		var T: Dictionary = Monsters.MON_T[x.t]
		var chefe: bool = T.get("boss", false) or T.get("mestre", false)
		var r: Vector2 = o.p - Vector2(x.x, x.y)
		if not chefe and r.length() > 26.0 and not o.no_ar.has(x.id):       # suga
			var f: Vector2 = (r.normalized() * 150.0 + r.orthogonal().normalized() * 130.0) * k * dt
			monsters.move(x, f.x, f.y * 0.8)
		if bate and (o.no_ar.has(x.id) or r.length() < 74.0):
			lutas.golpeia(x, o.f, "vento", o.p, 0.0)
		if not chefe and r.length() < 48.0 and not o.no_ar.has(x.id) and k > 0.6 and o.no_ar.size() < 6 and not T.has("fly"):
			o.no_ar[x.id] = {"m": x, "a": r.angle() + PI, "z": 0.0, "f": randf_range(0.7, 1.2), "h": randf_range(58, 128)}
	for id in o.no_ar.keys():                                 # quem foi erguido gira com o vento
		var g: Dictionary = o.no_ar[id]
		var x: Dictionary = g.m
		if x.dead:
			o.no_ar.erase(id)
			_ob.append({"q": "queda", "t": 0.0, "max": 3.0, "m": x, "vz": 40.0})
			continue
		g.a += dt * 6.2 * g.f
		g.z = move_toward(g.z, g.h + 12.0 * sin(o.t * 4.0 + g.f * 9.0), 150.0 * dt)
		var alvo: Vector2 = o.p + Vector2(cos(g.a) * (24.0 + g.z * 0.34), sin(g.a) * (10.0 + g.z * 0.13) + 2.0)
		if monsters.mon_free(alvo.x, alvo.y, false):
			x.x = alvo.x
			x.y = alvo.y
		x.z = g.z
		x.tonto = maxf(float(x.get("tonto", 0.0)), 0.15)
		if o.t > o.max - 0.55:                                  # o vento morre e larga todo mundo
			o.no_ar.erase(id)
			_ob.append({"q": "queda", "t": 0.0, "max": 3.0, "m": x, "vz": 60.0, "v": Vector2(cos(g.a), sin(g.a) * 0.6) * 130.0})


func _queda(o: Dictionary, dt: float) -> void:
	var x: Dictionary = o.m
	o.vz -= 620.0 * dt
	x.z = maxf(0.0, float(x.z) + o.vz * dt)
	x.tonto = maxf(float(x.get("tonto", 0.0)), 0.12)
	if o.has("v") and not x.dead:
		monsters.move(x, o.v.x * dt, o.v.y * dt)
	if x.z <= 0.0:
		o.t = o.max
		_poeira(Vector2(x.x, x.y), 8, 1.0, 18.0, 90.0)
		lutas.som(0.18, 0.8, 260, 60)
		if not x.dead:
			lutas.golpeia(x, 60.0, "vento", Vector2(x.x, x.y - 1), 0.0)


func _flecha(o: Dictionary, dt: float) -> void:
	if o.t < 0.20:                                           # puxa o ar para si antes de sair
		o.p = player.global_position + Vector2(0, -48) + o.d * (18.0 - 16.0 * smoothstep(0.0, 0.20, o.t))
		var a := randf() * TAU
		var q: Vector2 = o.p + Vector2.from_angle(a) * randf_range(46, 80)
		_sopro(q, o.p - q, 34.0, 1.8, 0.18, 2.0, 300.0)
		return
	if not o.has("foi"):
		o["foi"] = true
		lutas.som(0.45, 1.1, 3800, 600, 0.8, "bandpass")
		lutas.treme(0.18)
		_poeira(player.global_position, 10, 1.0, 20.0, 130.0)
	o.p += o.d * Vector2(1.0, 0.90) * 960.0 * dt
	var base: Vector2 = o.p + Vector2(0, 42)
	o.anel -= dt
	if o.anel <= 0.0:                                        # anéis de ar que ficam para trás e se abrem
		o.anel = 0.055
		_ob.append({"q": "aro", "t": 0.0, "max": 0.55, "p": o.p - o.d * 30.0, "d": o.d})
	for i in 2:
		_sopro(o.p - o.d * randf_range(20, 90) + (o.d as Vector2).orthogonal() * randf_range(-24, 24), o.d, randf_range(60, 140), 1.8, 0.35, 5.0, 330.0)
	if randf() < dt * 40.0:
		_folhas(base, 1, o.d.rotated(randf_range(-0.6, 0.6)), 260.0, 14.0)
	for m in lutas.vivos(base, 34.0):
		if not o.ja.has(m.id):
			o.ja[m.id] = true
			lutas.golpeia(m, o.f, "vento", base - o.d * 60.0, 260.0)
			var T: Dictionary = Monsters.MON_T[m.t]
			if not T.get("boss", false) and not T.get("mestre", false):
				_ob.append({"q": "leva", "t": 0.0, "max": 0.42, "m": m, "d": o.d})
			_ob.append({"q": "anel", "t": 0.0, "max": 0.35, "p": Vector2(m.x, m.y), "r": 90.0})
			_folhas(Vector2(m.x, m.y), 6, o.d, 240.0, 26.0)
			lutas.treme(0.24)


func _leva(x: Dictionary, dt: float) -> void:
	if not x.m.dead:
		var v: float = 520.0 * pow(1.0 - clampf(x.t / x.max, 0.0, 1.0), 1.3)
		monsters.move(x.m, x.d.x * v * dt, x.d.y * v * 0.86 * dt)
		if randf() < dt * 40.0:
			_poeira(Vector2(x.m.x, x.m.y), 1, 0.9, 12.0, 30.0)


func _bolha(o: Dictionary, dt: float) -> void:
	o.p = player.global_position
	var a := smoothstep(0.0, 0.28, o.t)
	o["a"] = a
	if randf() < dt * 24.0:
		var b := randf() * TAU
		_sopro(o.p + Vector2(cos(b) * 92.0, sin(b) * 46.0), Vector2(-sin(b), cos(b) * 0.55), 58.0, 1.9, 0.5, 3.0, 210.0, 2.5)
	if randf() < dt * 12.0:
		var b := randf() * TAU
		_folhas(o.p + Vector2(cos(b) * 90.0, sin(b) * 48.0), 1, Vector2(-sin(b), cos(b) * 0.6), 170.0, 10.0)
	for m in lutas.vivos(o.p, 96.0):
		var r: Vector2 = Vector2(m.x, m.y) - o.p
		var raio: float = 96.0 + float(Monsters.MON_T[m.t].r) * 0.5
		var L := Vector2(r.x, r.y * 1.35).length()
		var T: Dictionary = Monsters.MON_T[m.t]
		if L < raio:
			var d := r.normalized() if r.length() > 1.0 else Vector2.RIGHT
			if not T.get("boss", false) and not T.get("mestre", false):
				var f: float = minf(raio - L + 2.0, 420.0 * dt)
				monsters.move(m, d.x * f, d.y * f * 0.8)
			if t - float(o.ja.get(m.id, -9.0)) > 0.8:
				o.ja[m.id] = t
				lutas.golpeia(m, o.f, "vento", o.p, 210.0)
				_ob.append({"q": "toque", "t": 0.0, "max": 0.4, "a": Vector2(r.x, r.y * 1.2 - 30.0).angle()})
				lutas.som(0.25, 0.7, 420, 1100, 2.0, "bandpass")
	if o.t > o.max - 0.22 and not o.estoura:                  # estoura e varre o que estiver em volta
		o.estoura = true
		_ob.append({"q": "anel", "t": 0.0, "max": 0.55, "p": o.p, "r": 230.0})
		_poeira(o.p, 16, 1.1, 60.0, 210.0)
		_redemoinho(o.p, 16, 200.0)
		lutas.som(0.35, 1.0, 1800, 260, 0.8, "bandpass")
		lutas.treme(0.22)
		for m in lutas.vivos(o.p, 170.0):
			lutas.golpeia(m, o.f * 1.6, "vento", o.p, 300.0)


const SOBE := 0.34
const PAIRA := 0.76
const DESCE := 0.97
var _fal := {}                                                # {d, tx}: os quadros do vídeo, só da direção em uso (tools/arte_falcao_video.py)
var _fal_q: Dictionary = {}
func _falcao_arte(o: Dictionary) -> void:                     # 0 de frente ... 4 de costas; a esquerda é espelho
	if _fal_q.is_empty():
		_fal_q = JSON.parse_string(FileAccess.get_file_as_string("res://data/falcao.json"))
	o["dir"] = clampi(roundi((90.0 - rad_to_deg(atan2(o.u.y, absf(o.u.x)))) / 45.0), 0, 4)
	if _fal.get("d", -1) != o.dir:
		_fal = {"d": o.dir, "tx": null}
		ResourceLoader.load_threaded_request("res://assets/elem/falcao_%d.webp" % o.dir)


func _falcao_quadro(o: Dictionary) -> int:                    # bate as asas, fecha, cai, abre as garras e vai embora batendo as asas
	var t: float = o.t
	if t < PAIRA - 0.10:
		return int((t - 0.2) * 27.0) % 12
	if t < PAIRA + 0.03:
		return 12 + clampi(int((t - PAIRA + 0.10) / 0.13 * 4.0), 0, 3)
	if t < DESCE - 0.07:
		return 16 + int(t * 22.0) % 2
	var k: float = t - DESCE + 0.07
	if k < 0.13:
		return 18 + clampi(int(k / 0.13 * 4.0), 0, 3)
	if k < 0.36:
		return 22 + [0, 1, 2, 1][int((k - 0.13) * 16.0) % 4]
	if k < 0.60:
		return 25 + clampi(int((k - 0.36) / 0.24 * 5.0), 0, 4)
	return int((k - 0.60) * 27.0) % 12


func _falcao(o: Dictionary, dt: float) -> void:
	if player.conjura == null and not o.caiu:
		player.conjura = {"t": 0.2, "max": 9.0, "e": "vento", "cor": pod.Regras.ELEMENTOS["vento"][1]}
	if o.m != null and not o.m.dead and o.t < PAIRA:
		o.alvo = Vector2(o.m.x, o.m.y)
	var P := player.global_position
	var alto := 0.0
	var H: float = [168.0, 168.0, 168.0, 112.0, 84.0][o.dir]      # alvo para cima: ataque rasante, senão ele cairia de ré
	if o.t < SOBE:
		alto = H * (1.0 - pow(1.0 - o.t / SOBE, 2.2))
	elif o.t < PAIRA:
		alto = H + 12.0 * sin((o.t - SOBE) / (PAIRA - SOBE) * PI)
	elif o.t < DESCE:
		alto = H * (1.0 - pow((o.t - PAIRA) / (DESCE - PAIRA), 1.7))
	if not o.caiu:
		player.voa = alto
	if o.t < DESCE and o.t > SOBE * 0.6:                      # no ar ele se põe em cima do alvo
		var fim: Vector2 = o.alvo - o.u * 30.0
		if o.t < PAIRA:
			fim = o.alvo - o.u * Vector2(120, 70 if o.dir < 3 else 165) + Vector2(0, -10)
		var resta: Vector2 = fim - P
		var tempo: float = maxf(0.03, (PAIRA if o.t < PAIRA else DESCE) - o.t)
		var pas: Vector2 = resta * minf(1.0, dt / tempo)
		var n := maxi(1, int(pas.length() / 8.0))
		for i in n:
			player._move(pas.x / n, pas.y / n)
	o["alto"] = alto
	var c: Vector2 = player.global_position - Vector2(0, alto + 50.0)
	if o.t < SOBE:
		for i in 2:
			var a: float = o.t * 26.0 + i * PI
			_sopro(o.de + Vector2(cos(a) * 34.0, sin(a) * 15.0 - alto * 0.8), Vector2(-sin(a), cos(a) * 0.4 - 0.9), 60.0, 2.2, 0.35, 4.0, 200.0, 2.0)
	elif o.t > PAIRA and o.t < DESCE:
		for i in 3:
			_sopro(c + Vector2(randf_range(-46, 46), randf_range(-40, 20)), (Vector2(-o.u.x * 0.55, -1.0) if o.dir < 3 else -o.u), randf_range(90, 170), 2.4, 0.30, 3.0, 60.0)
	if not o.caiu and o.t >= DESCE:
		o.caiu = true
		player.voa = 0.0
		player.modulate.a = 1.0
		player.conjura = null
		var q: Vector2 = o.alvo if player.global_position.distance_to(o.alvo) < 130.0 else player.global_position
		o["q0"] = q
		lutas.som(0.9, 1.4, 1500, 70)
		lutas.treme(0.60)
		_ob.append({"q": "anel", "t": 0.0, "max": 0.6, "p": q, "r": 230.0})
		_ob.append({"q": "anel", "t": -0.10, "max": 0.6, "p": q, "r": 150.0})
		_poeira(q, 26, 1.4, 40.0, 260.0)
		_redemoinho(q, 24, 260.0)
		for i in 14:
			var a := i * TAU / 14.0
			_sopro(q + Vector2(cos(a) * 26.0, sin(a) * 14.0), Vector2(cos(a), sin(a) * 0.58), 110.0, 3.2, 0.50, 6.0, 330.0)
		for m in lutas.vivos(q, 112.0):
			lutas.golpeia(m, o.f, "vento", q - o.u * 10.0, 240.0)


# ---------------------------------------------------------------- desenho
func _draw() -> void:
	for x in _po:
		var u: float = x.t / x.m
		var r: float = x.r * (0.6 + 1.0 * u)
		draw_texture_rect(_bpo, Rect2(x.p - Vector2(r, r * 0.75), Vector2(r * 2.0, r * 1.5)), false, Color(x.c, 0.40 * sin(minf(1.0, u + 0.12) * PI)))
	var fo := _t("folhas")
	var cel := Vector2(60, 40)
	for x in _fo:
		var vira: float = cos(x.t * 9.0 + x.f)                   # a folha roda sobre si mesma
		draw_set_transform(x.p - Vector2(0, x.z), x.a, Vector2(x.e, x.e * (0.22 + 0.78 * absf(vira))))
		draw_texture_rect_region(fo, Rect2(-cel / 2.0, cel), Rect2(x.i * 60, 0, 60, 40), Color(x.c.lightened(0.15 if vira > 0.0 else 0.0), 1.0 - smoothstep(x.m - 0.3, x.m, x.t)))
	draw_set_transform(Vector2.ZERO)
	for o in _ob:
		if o.q == "tornado":                                    # folhas e gravetos presos na roda do tornado
			var k: float = o.get("k", 0.0)
			for i in 16:
				var h: float = fposmod(i * 0.137 + o.t * 0.13 * (1.0 + 0.3 * (i % 3)), 1.0)
				var a: float = i * 2.4 + o.t * (9.5 - 4.5 * h)
				var r: float = (14.0 + 44.0 * h + 72.0 * pow(h, 2.2)) * (0.9 + 0.25 * sin(i * 3.1))
				var fr := sin(a)
				var q: Vector2 = o.p + Vector2(cos(a) * r + sin(h * 3.6 - o.t * 3.5) * 17.0 * h, fr * r * 0.36 - h * 210.0 * k)
				var e := 0.30 + 0.07 * (i % 3)
				draw_set_transform(q, a * 1.7 + i, Vector2(e, e * (0.25 + 0.75 * absf(cos(o.t * 8.0 + i)))))
				draw_texture_rect_region(fo, Rect2(-cel / 2.0, cel), Rect2((i % 3) * 60, 0, 60, 40), Color((FOLHAS[i % 5] as Color).darkened(0.25 if fr < 0.0 else 0.0), k * (0.95 if fr > 0.0 else 0.40)))
			draw_set_transform(Vector2.ZERO)
		elif o.q == "flecha":
			var a: float = smoothstep(0.0, 0.16, o.t) * (1.0 - smoothstep(o.max - 0.10, o.max, o.t))
			var tx := _t("flecha")
			var estica := 1.0 if o.t < 0.20 else 1.12
			for j in ([2, 1, 0] if o.t > 0.20 else [0]):
				draw_set_transform(o.p - o.d * j * 24.0, o.d.angle(), Vector2(0.34 * estica, 0.34))
				draw_texture(tx, Vector2(-tx.get_width() * 0.62, -tx.get_height() * 0.5), Color(1, 1, 1, a * [1.0, 0.30, 0.14][j]))
			draw_set_transform(Vector2.ZERO)
		elif o.q == "falcao" and o.t > SOBE * 0.6:
			_desenha_falcao(o)


func _desenha_falcao(o: Dictionary) -> void:
	if _fal.get("d", -1) != o.dir:
		return
	if _fal.tx == null:
		_fal.tx = ResourceLoader.load_threaded_get("res://assets/elem/falcao_%d.webp" % o.dir)
	var a: float = smoothstep(SOBE * 0.6, SOBE + 0.06, o.t) * (1.0 - smoothstep(o.max - 0.38, o.max, o.t))
	var cai: float = smoothstep(PAIRA - 0.08, PAIRA + 0.06, o.t) * (1.0 - smoothstep(DESCE - 0.10, DESCE, o.t))
	var c: Vector2 = player.global_position - Vector2(0, float(o.alto) + 60.0)
	if o.caiu:                                                # passado o golpe, ganha altura e segue adiante
		var k: float = maxf(0.0, o.t - DESCE - 0.22)
		c = (o.q0 as Vector2) - Vector2(0, 96.0 + 330.0 * pow(k, 1.6)) + (o.u as Vector2) * Vector2(1.0, 0.6) * 330.0 * pow(k, 1.3)
	elif o.t < PAIRA:
		c.y += 5.0 * sin(o.t * 14.0)
	var f: Array = _fal_q.q[o.dir][_falcao_quadro(o)]
	var esq: bool = o.u.x < 0.0
	var e := 0.66
	var vel := Vector2(absf(o.u.x) * 90.0, o.u.y * 40.0 + 168.0)          # por onde ele cai na tela
	var lim: float = [0.30, 0.55, 0.70, 0.0, 0.0][o.dir]
	var gira: float = clampf(vel.angle() - deg_to_rad(90.0 - 45.0 * o.dir), -lim, lim) * cai
	var volta := Vector2(-o.u.x * 0.5, -1.0).normalized() if o.dir < 3 else -(o.u as Vector2)
	for j in ([3, 2, 1, 0] if cai > 0.4 else [0]):
		draw_set_transform(c + volta * j * 30.0, -gira if esq else gira, Vector2(-e if esq else e, e * (1.0 + 0.10 * cai)))
		draw_texture_rect_region(_fal.tx, Rect2(f[4], f[5], f[2], f[3]), Rect2(f[0], f[1], f[2], f[3]), Color(1.0, 1.0, 1.0, a * [0.97, 0.30, 0.17, 0.08][j]))
	draw_set_transform(Vector2.ZERO)


# fio de ar: uma curva que ondula, afina nas pontas e corre
func _fio(n: Node2D, pt: PackedVector2Array, w: float, a: float, c := MENTA) -> void:
	var N := pt.size()
	var c1 := PackedColorArray()
	var c2 := PackedColorArray()
	for i in N:
		var u := i / float(N - 1)
		var x := pow(sin(u * PI), 1.2) * (0.35 + 0.65 * u)
		c1.append(Color(c, 0.40 * a * x))
		c2.append(Color(c.lerp(Color.WHITE, 0.75), 1.0 * a * x))
	n.draw_polyline_colors(pt, c1, w * 4.2, true)
	n.draw_polyline_colors(pt, c2, w * 1.15, true)


func _desenha_luz() -> void:
	for x in _fi:
		var u: float = x.t / x.m
		var pt := PackedVector2Array()
		var q: Vector2 = x.p
		var d: Vector2 = x.d
		var rolo: float = x.r * smoothstep(0.15, 0.9, u)             # a frente do fio se enrola antes de sumir
		var pf: Vector2 = q
		var df: Vector2 = d
		var frente := PackedVector2Array()
		if absf(rolo) > 0.05:
			for i in 9:
				df = df.rotated(rolo * (0.22 + 0.055 * i))
				pf += df * x.L * 0.085 * (1.0 - i * 0.06)
				frente.append(pf)
			frente.reverse()
			pt.append_array(frente)
		for i in 13:
			pt.append(q + d.orthogonal() * sin(i * 0.52 + x.f + x.t * 9.0) * x.amp * (i / 12.0))
			q -= d * x.L / 12.0
			d = d.rotated(-x.g * 0.030 * x.L / 46.0)
		pt.reverse()
		_fio(_luz, pt, x.w, sin(clampf(u * 1.1 + 0.08, 0.0, 1.0) * PI))
	for o in _ob:
		match o.q:
			"anel":                                             # sopro que se abre rente ao chão
				if o.t > 0.0:
					var u: float = o.t / o.max
					var r: float = o.r * (1.0 - pow(1.0 - u, 2.4))
					for k in 4:
						var pt := PackedVector2Array()
						for i in 13:
							var a: float = k * TAU / 4.0 + i / 12.0 * 1.75 + u * 1.5
							var rr: float = r * (1.0 - 0.07 * k) + 5.0 * sin(i * 1.3 + k)
							pt.append(o.p + Vector2(cos(a) * rr, sin(a) * rr * 0.56))
						_fio(_luz, pt, 3.4 * (1.0 - u) + 1.0, 1.0 - u)
			"aro":                                              # anel de ar em volta da haste da flecha
				var u: float = o.t / o.max
				var pt := PackedVector2Array()
				var R := 13.0 + 30.0 * u
				for i in 25:
					var a := i / 24.0 * TAU * 0.92 + u * 5.0
					pt.append(o.p + o.d * cos(a) * R * 0.34 + (o.d as Vector2).orthogonal() * sin(a) * R)
				_fio(_luz, pt, 2.6 * (1.0 - u) + 0.6, 0.9 * (1.0 - u))
			"bolha":
				var a: float = float(o.get("a", 0.0)) * (1.0 - smoothstep(o.max - 0.22, o.max, o.t))
				var c: Vector2 = o.p - Vector2(0, 54)
				for k in 3:                                       # faixas de vento que dão a volta nela
					var pt := PackedVector2Array()
					var g: float = o.t * (3.4 + 0.5 * k) + k * 2.1
					var inc: float = [0.32, -0.42, 0.10][k]
					for i in 17:
						var b := g - i / 16.0 * 2.5
						pt.append(c + Vector2(cos(b) * 104.0, sin(b) * 30.0 + [-24.0, 8.0, 40.0][k]).rotated(inc))
					pt.reverse()
					_fio(_luz, pt, 3.0, a * (0.55 + 0.45 * sin(g - 0.9)))
				_lz(_luz, c, 118.0, 0.10 * a)
			"flecha":
				_lz(_luz, o.p, 60.0, 0.30 * smoothstep(0.0, 0.2, o.t) * (1.0 - smoothstep(o.max - 0.1, o.max, o.t)))
			"falcao":
				if o.t > SOBE and o.t < DESCE + 0.05:
					_lz(_luz, player.global_position - Vector2(0, float(o.alto) + 56.0), 130.0, 0.09)
				elif o.caiu and o.has("q0"):
					_lz(_luz, o.q0 - Vector2(0, 16), 150.0, 0.42 * (1.0 - smoothstep(DESCE, DESCE + 0.25, o.t)), 0.7)


func _desenha_ar(m: int, n: Node2D) -> void:
	for o in _ob:
		if m == 0 and o.q == "lamina" and o.saiu:
			var u: float = o.t / o.max
			var a := smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.72, 1.0, u))
			var g: float = 74.0 * o.g * (0.55 + 0.55 * smoothstep(0.0, 0.35, u))
			for j in [2, 1, 0]:
				n.draw_set_transform(o.p - o.d * j * 22.0, o.d.angle() + o.tomba * 0.55, Vector2(1.0, 1.0 - 0.28 * absf(o.tomba)))
				n.draw_texture_rect(_bpo, Rect2(-g, -g, g * 2.0, g * 2.0), false, Color(fposmod(o.s + j * 0.2, 1.0), 1, 1, a * [1.0, 0.34, 0.15][j]))
		elif m == 1 and o.q == "flecha" and o.t > 0.20:
			var a: float = smoothstep(0.20, 0.30, o.t) * (1.0 - smoothstep(o.max - 0.12, o.max, o.t))
			n.draw_set_transform(o.p, o.d.angle(), Vector2.ONE)
			n.draw_texture_rect(_bpo, Rect2(-235, -52, 285, 104), false, Color(o.s, 1, 1, a))
		elif m == 1 and o.q == "falcao" and o.t > PAIRA and o.t < DESCE + 0.08:
			var a: float = smoothstep(PAIRA, PAIRA + 0.06, o.t) * (1.0 - smoothstep(DESCE, DESCE + 0.08, o.t))
			n.draw_set_transform(player.global_position - Vector2(0, float(o.alto) + 40.0), (Vector2(o.u.x * 0.45, 1.0) if o.dir < 3 else o.u).angle(), Vector2.ONE)
			n.draw_texture_rect(_bpo, Rect2(-290, -95, 340, 190), false, Color(0.4, 1, 1, a))
		elif m == 2 and o.q == "bolha":
			var a: float = float(o.get("a", 0.0))
			var sai := smoothstep(o.max - 0.22, o.max, o.t)
			var g: float = 98.0 * (0.35 + 0.65 * a) * (1.0 + 0.09 * exp(-o.t * 5.0) * sin(o.t * 24.0) + 0.45 * sai)
			n.draw_set_transform(o.p - Vector2(0, 54), 0.0, Vector2(1.0 + 0.018 * sin(o.t * 3.3), 1.0 - 0.018 * sin(o.t * 3.3)))
			n.draw_texture_rect(_bpo, Rect2(-g, -g, g * 2.0, g * 2.0), false, Color(0.2, 1, 1, a * (1.0 - sai)))
	n.draw_set_transform(Vector2.ZERO)


func _lz(n: Node2D, p: Vector2, r: float, a: float, y := 1.0) -> void:
	n.draw_texture_rect(brilho, Rect2(p - Vector2(r, r * y), Vector2(r, r * y) * 2.0), false, Color(1, 1, 1, clampf(a, 0.0, 1.0)))


func _desenha_chao() -> void:
	for o in _ob:
		match o.q:
			"tornado":                                          # sombra e capim deitado em roda
				var k: float = o.get("k", 0.0)
				for i in 4:
					_chao.draw_set_transform(o.p, 0.0, Vector2(1.0, 0.46))
					_chao.draw_circle(Vector2.ZERO, 78.0 - i * 15.0, Color(0.02, 0.05, 0.03, 0.12 * k), true, -1.0, true)
				_chao.draw_set_transform(Vector2.ZERO)
				for i in 9:
					var pt := PackedVector2Array()
					for j in 9:
						var b: float = i * TAU / 9.0 + o.t * 5.5 + j * 0.10
						var r: float = 104.0 - j * 7.0 + 8.0 * sin(i * 2.0)
						pt.append(o.p + Vector2(cos(b) * r, sin(b) * r * 0.48))
					_fio(_chao, pt, 2.0, 0.50 * k, Color(0.80, 0.92, 0.70))
			"bolha":
				var a: float = float(o.get("a", 0.0)) * (1.0 - smoothstep(o.max - 0.22, o.max, o.t))
				_lz(_chao, o.p, 112.0, 0.16 * a, 0.5)
			"falcao":
				if o.t > PAIRA - 0.15 and not o.caiu:            # o alvo no chão
					var u := smoothstep(PAIRA - 0.15, DESCE, o.t)
					_chao.draw_set_transform(o.alvo, 0.0, Vector2(1.0, 0.5))
					_chao.draw_circle(Vector2.ZERO, 26.0 + 44.0 * u, Color(0.0, 0.03, 0.03, 0.30 * u), true, -1.0, true)
					_chao.draw_set_transform(Vector2.ZERO)


# asas presas às costas: batem, abrem no susto e se inclinam com o lado
func _desenha_asas() -> void:
	var a: float = _asa.get_meta("a", 0.0)
	var tt: float = _asa.get_meta("t", 0.0)
	var tx := _t("asa")
	var d := int(player.dir)
	var lado: float = [0.0, 0.6, 1.0, 0.6, 0.0, -0.6, -1.0, -0.6][d]
	var bate := sin(tt * 8.5)
	for s: float in [-1.0, 1.0]:
		var longe: float = clampf(1.0 - 0.72 * maxf(0.0, s * lado), 0.2, 1.0)       # a asa do lado para onde ele olha fica curta
		var e := 0.47 * (0.35 + 0.65 * a) * (0.92 + 0.16 * absf(minf(0.0, s * lado)))
		for j in [1, 0]:
			_asa.draw_set_transform(Vector2(s * 5.0 - lado * 9.0, 4.0), s * (-0.10 + 0.30 * sin(tt * 8.5 - j * 0.35)), Vector2(s * e * longe * (1.0 - 0.16 * bate), e * (1.0 + 0.06 * bate)))
			_asa.draw_texture(tx, Vector2(-8, -tx.get_height() * 0.80), Color(1, 1, 1, a * (0.95 if j == 0 else 0.28)))
	_asa.draw_set_transform(Vector2.ZERO)


func luzes() -> Array:
	var l := []
	if asas > 0.0:
		l.append([player.global_position - Vector2(0, 60), 130.0, 0.35])
	for o in _ob:
		match o.q:
			"lamina":
				if o.saiu:
					l.append([o.p, 110.0, 0.40 * (1.0 - o.t / o.max)])
			"tornado": l.append([o.p - Vector2(0, 90), 210.0, 0.32 * float(o.get("k", 0.0))])
			"flecha": l.append([o.p, 130.0, 0.5])
			"bolha": l.append([o.p - Vector2(0, 50), 170.0, 0.42 * float(o.get("a", 0.0))])
			"falcao": l.append([player.global_position - Vector2(0, float(o.alto) * 0.6), 190.0, 0.45 * (1.0 - smoothstep(DESCE + 0.1, o.max, o.t))])
	return l.slice(0, 8)
