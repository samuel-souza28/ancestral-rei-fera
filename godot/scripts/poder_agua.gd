extends Node2D
# Os sete poderes de luta de Água e Gelo. A lâmina, a onda, a névoa, os cristais, o bloco, o redemoinho e as rajadas saem dos ícones do Samuel (tools/arte_poder_agua.py).
var lutas
var pod
var player: Node2D
var monsters: Monsters
var brilho: Texture2D
var t := 0.0
var _ob: Array = []
var _go: Array = []                              # gotas que voam
var _la: Array = []                              # lascas de gelo
var _luz: Node2D
var _agua: Node2D                                # lâmina (água que corre)
var _nev: Node2D                                 # fios de névoa
var _chao: Node2D
var _mats: Array = []                            # materiais que precisam da hora
var _tx := {}
var _oculto := false
const RUIDO := "res://assets/menu/vivo/ruido.png"
const AZUL := Color(0.45, 0.85, 1.0)


func _ready() -> void:
	z_index = 9
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	brilho = NightLights._radial(64, [[0.0, Color(0.92, 1.0, 1.0, 1.0)], [0.32, Color(0.45, 0.85, 1.0, 0.46)], [1.0, Color(0.15, 0.50, 1.0, 0.0)]])
	_nev = _camada("res://scripts/elem_plasma.gdshader", _desenha_nevoa)
	_nev.material.set_shader_parameter("modo", 1)
	_agua = _camada("res://scripts/elem_agua.gdshader", _desenha_lamina)
	_luz = Node2D.new()
	Torre._soma(_luz)
	_luz.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_luz.draw.connect(_desenha_luz)
	add_child(_luz)
	_chao = Node2D.new()
	Torre._soma(_chao)
	_chao.z_as_relative = false
	_chao.z_index = -11
	_chao.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_chao.draw.connect(_desenha_chao)
	add_child(_chao)


func _mat(sh: String) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = load(sh)
	mt.set_shader_parameter("ruido", load(RUIDO))
	return mt


func _camada(sh: String, f: Callable) -> Node2D:
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.material = _mat(sh)
	n.draw.connect(f)
	add_child(n)
	_mats.append(n.material)
	return n


func _t(n: String) -> Texture2D:
	if not _tx.has(n):
		_tx[n] = load("res://assets/elem/agua_%s.png" % n)
	return _tx[n]


func _no(tex: String, p: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _t(tex)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = p
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, s.texture.get_width(), 1)
	Vfx.current.ysort.add_child(s)
	return s


func _brota(s: Sprite2D, k: float, e: float) -> void:
	var W := s.texture.get_width()
	var H := s.texture.get_height()
	var q := clampf(k, 0.0, 1.0)
	s.region_rect = Rect2(0, 0, W, maxf(1.0, H * q))
	s.offset = Vector2(-W / 2.0, -H * q)
	s.scale = Vector2(e, e * maxf(1.0, k))
	s.visible = q > 0.01


# chão tratado por shader (geada ou redemoinho)
func _placa(sh: String, c: Vector2, z: Vector2) -> ColorRect:
	var s := ColorRect.new()
	s.size = z
	s.position = c - z / 2.0
	s.z_as_relative = false
	s.z_index = -11
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.material = _mat(sh)
	s.material.set_shader_parameter("k", 0.0)
	add_child(s)
	return s


func _geada(c: Vector2, r: float) -> ColorRect:
	var s := _placa("res://scripts/elem_geada.gdshader", c, Vector2(r * 2.0, r * 1.18))
	s.material.set_shader_parameter("raz", Vector2(r / 130.0, r * 0.59 / 130.0))
	s.material.set_shader_parameter("seme", Vector2(randf(), randf()) * 9.0)
	return s


func _val(i: int, nv: int, k := 0) -> float:
	return pod.Regras.valor("agua%d" % i, nv, k)


func usa(i: int, nv: int) -> void:
	var P := player.global_position
	_gotas(lutas.ponta(), 8, 130.0, 0.0)
	match i:
		1:
			var d: Vector2 = lutas.mira(420.0)
			_ob.append({"q": "lamina", "t": 0.0, "max": 1.20, "d": d, "de": P, "p": P, "f": _val(1, nv), "ja": {}, "h": [], "g": 0.0})
			lutas.som(1.1, 0.6, 700, 2400, 1.2, "bandpass")
		2:
			var d: Vector2 = lutas.mira(420.0)
			_ob.append(_faz_onda(P, d, _val(2, nv)))
			lutas.som(1.5, 0.9, 120, 520, 0.7, "bandpass")
		3:
			for o in _ob:
				if o.q == "nevoa":
					o.t = maxf(o.t, o.max - 0.3)
			var fios := []
			for k in 20:
				fios.append({"n": 1 + k % 3, "f": k * TAU / 20.0, "v": randf_range(0.22, 0.60) * (1.0 if k % 4 else -1.0), "r": randf_range(0.25, 1.0), "z": randf_range(-10, 96) if k % 3 == 0 else randf_range(-8, 40), "s": randf(), "g": randf_range(0.55, 0.95)})
			_ob.append({"q": "nevoa", "t": 0.0, "max": _val(3, nv) + 0.6, "p": P, "fios": fios})
			lutas.som(1.6, 0.6, 1500, 420, 0.6, "lowpass")
		4:
			var nos := []
			for anel in 2:
				var n := 6 if anel == 0 else 10
				for k in n:
					var a := (k + 0.5 * anel) * TAU / n + randf_range(-0.10, 0.10)
					var r := 74.0 if anel == 0 else 132.0
					var s := _no("cristais", P + Vector2(cos(a) * r, sin(a) * r * 0.66) + Vector2(0, 8))
					s.flip_h = randf() < 0.5
					s.set_meta("e", [0.36, 0.25, 0.30][k % 3] * randf_range(0.94, 1.06) + 0.05 * anel)
					s.set_meta("t", 0.10 * anel + randf_range(0.0, 0.05))
					nos.append(s)
			var ge := _geada(P, 190.0)
			_ob.append({"q": "espinhos", "t": 0.0, "max": 1.75, "p": P, "nos": nos, "placa": ge, "f": _val(4, nv), "foi": 0})
			lutas.som(0.5, 1.0, 5200, 1500, 0.8, "highpass")
			lutas.treme(0.32)
		5:
			var l: Array = lutas.vivos(P, 440.0)
			var m = null
			for x in l:                                      # o mais forte: o que tem mais vida
				if m == null or float(x.hp) > float(m.hp):
					m = x
			var c: Vector2 = Vector2(m.x, m.y) if m != null else P + lutas.frente() * Vector2(130, 100)
			var s := _no("bloco", c + Vector2(0, 12))
			s.visible = false
			var dura := _val(5, nv)
			if m != null:
				monsters.atordoa(m, dura)
				dura = clampf(float(m.get("tonto", 0.0)), 0.7, dura)
				lutas.golpeia(m, 60.0, "agua", P, 0.0)
			_ob.append({"q": "prisao", "t": 0.0, "max": dura + 0.06, "p": c, "m": m, "nos": [s], "placa": _geada(c, 96.0), "f": 110.0 * (1.0 + 0.08 * (nv - 1)), "estala": 0.0})
			lutas.som(0.45, 1.0, 6500, 2200, 0.9, "highpass")
			lutas.treme(0.18)
		6:
			var c: Vector2 = lutas.meio(430.0, 160.0)
			var s := _placa("res://scripts/elem_giro.gdshader", c, Vector2(410, 240))
			s.material.set_shader_parameter("giro", _t("giro"))
			_ob.append({"q": "giro", "t": 0.0, "max": _val(6, nv) + 0.7, "p": c, "placa": s, "bate": 0.4, "f": 50.0 * (1.0 + 0.08 * (nv - 1))})
			lutas.som(2.6, 1.0, 380, 760, 0.8, "bandpass")
		8:
			for o in _ob:
				if o.q == "nevasca":
					o.t = maxf(o.t, o.max - 0.5)
			var s := ColorRect.new()
			s.size = Vector2(1340, 720)
			s.mouse_filter = Control.MOUSE_FILTER_IGNORE
			s.material = _mat("res://scripts/elem_neve.gdshader")
			s.material.set_shader_parameter("tam", s.size)
			s.material.set_shader_parameter("a", 0.0)
			add_child(s)
			var raj := []
			for k in 5:
				raj.append({"n": 1 + k % 2, "f": k / 5.0, "y": randf_range(-190, 190), "g": randf_range(0.7, 1.25), "v": randf_range(0.55, 0.85)})
			_ob.append({"q": "nevasca", "t": 0.0, "max": 6.6, "p": P, "nos": [s], "placa": _geada(P, 330.0), "lento": _val(8, nv) / 100.0, "raj": raj, "bate": 0.6, "f": 30.0 * (1.0 + 0.08 * (nv - 1)), "sopra": 0.0})


# ---------------------------------------------------------------- gotas e lascas
func _gotas(p: Vector2, n: int, v: float, z := 20.0) -> void:
	for i in n:
		var a := randf() * TAU
		_go.append({"p": p, "z": z, "v": Vector2(cos(a), sin(a) * 0.6) * v * randf_range(0.2, 1.0), "vz": randf_range(60, 230), "t": 0.0, "m": randf_range(0.35, 0.8), "r": randf_range(1.4, 3.4)})
	while _go.size() > 130:
		_go.pop_front()


func _lascas(p: Vector2, n: int, v: float, z := 24.0) -> void:
	for i in n:
		var a := randf() * TAU
		_la.append({"p": p, "z": z * randf_range(0.2, 1.6), "v": Vector2(cos(a), sin(a) * 0.6) * v * randf_range(0.3, 1.0), "vz": randf_range(80, 290), "t": 0.0, "m": randf_range(0.55, 1.0), "a": randf() * TAU, "va": randf_range(-12, 12), "e": randf_range(0.25, 0.70)})
	while _la.size() > 90:
		_la.pop_front()


# ---------------------------------------------------------------- o tempo
func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if _ob.is_empty() and _go.is_empty() and _la.is_empty():
		if visible:
			visible = false
		return
	visible = true
	t += dt
	for mt in _mats:
		mt.set_shader_parameter("t", fmod(t, 200.0))
	for lista: Array in [_go, _la]:
		for i in range(lista.size() - 1, -1, -1):
			var x: Dictionary = lista[i]
			x.t += dt
			x.p += x.v * dt
			x.vz -= 700.0 * dt
			x.z += x.vz * dt
			if x.has("a"):
				x.a += x.va * dt
			if x.z < 0.0:
				x.z = 0.0
				if x.has("a"):
					x.vz *= -0.35
					x.v *= 0.5
					x.va *= 0.4
				else:
					x.t = x.m
			if x.t >= x.m:
				lista.remove_at(i)
	for o in _ob.duplicate():
		o.t += dt
		match o.q:
			"lamina": _lamina(o, dt)
			"onda": _onda(o, dt)
			"nevoa": _nevoa(o, dt)
			"espinhos": _espinhos(o)
			"prisao": _prisao(o, dt)
			"giro": _giro(o, dt)
			"nevasca": _nevasca(o, dt)
		if o.t >= o.max:
			for n in o.get("nos", []) + ([o.placa] if o.has("placa") else []):
				n.queue_free()
			_ob.erase(o)
			if o.q == "nevoa":
				_some_jin(false)
	queue_redraw()
	for n in [_luz, _agua, _nev, _chao]:
		n.queue_redraw()


func _exit_tree() -> void:
	_some_jin(false)


func _some_jin(sim: bool) -> void:
	if _oculto and not sim:
		player.modulate.a = 1.0
		monsters.nevoa = 0.0
	_oculto = sim


func _lamina(o: Dictionary, dt: float) -> void:
	var u: float = o.t / o.max
	var fim: Vector2 = player.global_position                      # volta para onde o Jin estiver
	var base: Vector2 = (o.de as Vector2).lerp(fim, smoothstep(0.4, 1.0, u))
	var ida := sin(u * PI)
	o.p = base + o.d * Vector2(1.0, 0.86) * 350.0 * ida + o.d.orthogonal() * Vector2(1.0, 0.7) * 78.0 * sin(u * TAU)
	o.g += dt * 21.0
	o.h.push_front(o.p)
	if o.h.size() > 9:
		o.h.pop_back()
	var volta: int = 0 if u < 0.5 else 1
	for m in lutas.vivos(o.p, 58.0):
		var ch := "%s_%d" % [m.id, volta]
		if not o.ja.has(ch):
			o.ja[ch] = true
			lutas.golpeia(m, o.f, "agua", o.p - o.d * 40.0 * (1.0 if volta == 0 else -1.0), 60.0)
			_gotas(Vector2(m.x, m.y), 16, 190.0, 26.0)
			lutas.som(0.16, 0.8, 1600, 500, 0.8, "bandpass")
			lutas.treme(0.12)
	if randf() < dt * 60.0:
		_gotas(o.p + Vector2.from_angle(randf() * TAU) * 40.0, 1, 90.0, 42.0)


const ONDA_COL := 48
const ONDA_COR := 40
const ONDA_PEDS := 8
var _malhas := {}
# a malha é uma grade; quem dá a forma é o elem_onda.gdshader. Vai em pedaços, cada um na sua profundidade, e com os quadrados na ordem de trás para a frente
func _malha(d: Vector2, ped: int) -> ArrayMesh:
	var oito := int(roundf(d.angle() / (TAU / 16.0)))
	var ch := "%d_%d" % [oito, ped]
	if _malhas.has(ch):
		return _malhas[ch]
	var u := d.orthogonal()
	var pts := [Vector2(0, 1.0), Vector2(34, 1.09), Vector2(72, 0.95), Vector2(94, 0.60), Vector2(70, 0.68), Vector2(34, 0.76), Vector2(8, 0.52), Vector2(12, 0.22), Vector2(50, 0.05), Vector2(98, 0.0)]
	var prof := []                                          # profundidade de cada fatia do corte, com a onda enrolada
	for j in ONDA_COR:
		var v := (j + 0.5) / ONDA_COR
		var x := -112.0 * (1.0 - v / 0.40)
		var z := smoothstep(0.0, 1.0, v / 0.40)
		if v >= 0.40:
			var f := clampf((v - 0.40) / 0.60 * 9.0, 0.0, 8.999)
			var q: Vector2 = pts[int(f)].lerp(pts[int(f) + 1], f - int(f))
			x = q.x
			z = q.y
		prof.append(Vector2(x * d.y * 0.72, z * 128.0))
	var n := ONDA_COL / ONDA_PEDS
	var qs := []
	for i in range(ped * n, (ped + 1) * n):
		var m := absf((i + 0.5) / ONDA_COL - 0.5) * 2.0
		var env := pow(1.0 - m * m * m, 0.75)
		for j in ONDA_COR:
			qs.append([((i + 0.5) / ONDA_COL - 0.5) * 316.0 * u.y * 0.72 + prof[j].x + prof[j].y * env, i, j])
	qs.sort_custom(func(a, b): return a[0] < b[0])
	var vt := PackedVector2Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for q in qs:
		var b := vt.size()
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			uv.append(Vector2((q[1] + c.x) / ONDA_COL, (q[2] + c.y) / ONDA_COR))
			vt.append(uv[-1])
		ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = vt
	ar[Mesh.ARRAY_TEX_UV] = uv
	ar[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	_malhas[ch] = me
	return me


func _faz_onda(P: Vector2, d: Vector2, f: float) -> Dictionary:
	var ds := d * Vector2(1.0, 0.72)
	var u := d.orthogonal() * Vector2(1.0, 0.72)
	var o := {"q": "onda", "t": 0.0, "max": 2.75, "d": d, "ds": ds, "u": u, "p": P + ds * 50.0, "nos": [], "f": f, "ja": {}, "caiu": false, "z": 0.0}
	for k in ONDA_PEDS:
		var no := MeshInstance2D.new()
		no.mesh = _malha(d, k)
		no.material = _mat("res://scripts/elem_onda.gdshader")
		no.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var pe: float = ((k + 0.5) / ONDA_PEDS - 0.5) * 316.0 * u.y + (ds.y * 40.0)
		no.set_meta("pe", pe)
		var mt: ShaderMaterial = no.material
		mt.set_shader_parameter("giro", _t("giro"))
		mt.set_shader_parameter("dir", ds)
		mt.set_shader_parameter("lado", u)
		mt.set_shader_parameter("pe", pe)
		RenderingServer.canvas_item_set_custom_rect(no.get_canvas_item(), true, Rect2(-420, -420, 840, 840))
		Vfx.current.ysort.add_child(no)
		o.nos.append(no)
	var chao := Node2D.new()                                 # o lençol de espuma, deitado no sentido da onda
	chao.transform = Transform2D(ds, u, o.p)
	chao.z_as_relative = false
	chao.z_index = -11
	var r := ColorRect.new()
	r.size = Vector2(640, 400)
	r.position = Vector2(-130, -200)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = _mat("res://scripts/elem_espuma.gdshader")
	chao.add_child(r)
	add_child(chao)
	o["placa"] = chao
	o["p0"] = o.p
	return o


const QUEBRA := 1.18                                         # quando o beiço bate no chão
func _onda(o: Dictionary, dt: float) -> void:
	var v: float = lerpf(35.0, 165.0, smoothstep(0.10, 0.70, o.t))
	if o.t > QUEBRA:
		v = 165.0 * exp(-(o.t - QUEBRA) * 2.6)                  # quebrou: a água espalha, freia e para
	var passo: Vector2 = o.ds * v * dt
	o.p += passo
	var sobe: float = smoothstep(0.0, 0.62, o.t) * (1.0 + 0.10 * sin(minf(o.t, 0.9) * 3.4))
	sobe *= 1.0 - 0.80 * smoothstep(QUEBRA, QUEBRA + 0.75, o.t)
	var enrola: float = 1.42 * smoothstep(0.42, 0.98, o.t)
	var quebra: float = 1.42 * pow(clampf((o.t - 0.92) / 0.40, 0.0, 1.0), 1.7)      # cai cada vez mais depressa
	var some := smoothstep(QUEBRA + 0.35, QUEBRA + 1.05, o.t)
	for no in o.nos:
		no.position = o.p + Vector2(0, float(no.get_meta("pe")))
		var mt: ShaderMaterial = no.material
		mt.set_shader_parameter("t", o.t)
		mt.set_shader_parameter("sobe", sobe)
		mt.set_shader_parameter("enrola", enrola)
		mt.set_shader_parameter("quebra", quebra)
		mt.set_shader_parameter("some", some * 1.1)
	# espuma no chão: segue o pé da onda; depois avança com a água e seca
	var andou: float = (o.p - o.p0).length() / maxf(0.01, (o.ds as Vector2).length())
	var mt2: ShaderMaterial = o.placa.get_child(0).material
	mt2.set_shader_parameter("t", o.t)
	mt2.set_shader_parameter("de", clampf((andou - 90.0 + 130.0) / 640.0 * smoothstep(0.2, 0.8, o.t), 0.0, 0.62) if o.t < QUEBRA else 0.34)
	mt2.set_shader_parameter("ate", (130.0 + andou + 70.0 * smoothstep(0.1, 0.8, o.t) + 88.0 * smoothstep(QUEBRA - 0.12, QUEBRA + 0.7, o.t) - 34.0 * smoothstep(QUEBRA + 0.8, o.max, o.t)) / 640.0)
	mt2.set_shader_parameter("seca", smoothstep(QUEBRA + 0.35, o.max, o.t))
	mt2.set_shader_parameter("k", smoothstep(0.05, 0.4, o.t))
	# borrifo da crista enquanto corre
	if o.t > 0.45 and o.t < QUEBRA:
		for k in 2:
			_gotas(o.p + o.u * randf_range(-120, 120) + o.ds * randf_range(30, 80), 1, 90.0, 105.0 * sobe)
	if not o.caiu and o.t >= QUEBRA:                         # o estouro da quebra
		o.caiu = true
		lutas.som(1.9, 1.7, 900, 150, 0.6, "lowpass")
		lutas.som(1.1, 0.8, 5200, 1400, 0.6, "highpass")
		lutas.treme(0.55)
		for k in 15:
			var q: Vector2 = o.p + o.u * ((k / 14.0 - 0.5) * 270.0) + o.ds * (112.0 - 40.0 * pow(absf(k / 7.0 - 1.0), 2.0))
			_gotas(q, 7, 190.0, 8.0)
			_ob.append({"q": "jato", "t": -0.012 * absi(k - 7), "max": 0.62, "p": q, "g": randf_range(0.7, 1.15) * (1.1 - 0.35 * absf(k / 7.0 - 1.0)), "s": randf()})
	var bate_agora: bool = o.caiu and not o.has("bateu")
	if bate_agora:
		o["bateu"] = true
	for m in lutas.vivos(o.p + o.ds * 40.0, 210.0):
		var r: Vector2 = Vector2(m.x, m.y) - o.p
		var ao: float = r.dot(o.d)
		if ao < -40.0 or ao > (165.0 if o.caiu else 105.0) or absf(r.dot(o.d.orthogonal())) > 140.0:
			continue
		if not o.ja.has(m.id) and o.t > 0.25:                  # o corpo da onda pega e leva
			o.ja[m.id] = true
			lutas.golpeia(m, o.f * 0.4, "agua", o.p - o.d * 60.0, 40.0)
			_gotas(Vector2(m.x, m.y), 12, 170.0, 30.0)
		if bate_agora:                                        # e desaba em cima
			lutas.golpeia(m, o.f * 0.6, "agua", o.p - o.d * 60.0, 130.0)
			_gotas(Vector2(m.x, m.y), 14, 220.0, 20.0)
		var T: Dictionary = Monsters.MON_T[m.t]
		if not T.get("boss", false) and not T.get("mestre", false) and o.t < QUEBRA + 0.6:
			monsters.move(m, passo.x, passo.y)


func _nevoa(o: Dictionary, dt: float) -> void:
	o.p = o.p.lerp(player.global_position, 1.0 - exp(-dt * 4.5))
	var a := smoothstep(0.0, 0.5, o.t) * (1.0 - smoothstep(o.max - 0.6, o.max, o.t))
	o["a"] = a
	_oculto = true
	player.modulate.a = lerpf(1.0, 0.62, a)
	monsters.nevoa = 0.25 if o.t < o.max - 0.5 else 0.0
	for x in o.fios:
		x.f += dt * x.v


func _espinhos(o: Dictionary) -> void:
	var fim: float = o.max - 0.5
	for s in o.nos:
		var v: float = o.t - float(s.get_meta("t"))
		var u := clampf(v / 0.13, 0.0, 1.0)
		var k := 1.0 + 1.9 * pow(u - 1.0, 3.0) + 0.9 * pow(u - 1.0, 2.0) if u < 1.0 else 1.0
		_brota(s, k, s.get_meta("e"))
		if v > 0.0 and not s.has_meta("ok"):
			s.set_meta("ok", true)
			_lascas(s.position, 2, 90.0, 10.0)
		s.modulate = Color(1, 1, 1).lerp(Color(1.7, 1.7, 1.6), exp(-maxf(v, 0.0) * 9.0))
		if o.t > fim:                                       # estilhaça
			if not s.has_meta("fim"):
				s.set_meta("fim", true)
				_lascas(s.position, 4, 150.0, 34.0)
			s.modulate.a = 1.0 - smoothstep(0.0, 0.12, o.t - fim)
	if o.t > fim and o.foi < 3:
		o.foi = 3
		lutas.som(0.5, 0.9, 7000, 2600, 0.7, "highpass")
	for anel in 2:                                          # o de dentro fere primeiro
		if o.foi == anel and o.t > 0.08 + 0.10 * anel:
			o.foi = anel + 1
			for m in lutas.vivos(o.p, 98.0 if anel == 0 else 168.0):
				if anel == 1 and Vector2(m.x - o.p.x, (m.y - o.p.y) * 1.3).length() <= 98.0 + float(Monsters.MON_T[m.t].r):
					continue
				lutas.golpeia(m, o.f, "agua", o.p, 110.0)
				_lento(m, 0.35, 2.5)
	o.placa.material.set_shader_parameter("k", 1.25 * smoothstep(0.0, 0.30, o.t))
	o.placa.material.set_shader_parameter("a", 1.0 - smoothstep(o.max - 0.55, o.max, o.t))
	o.placa.material.set_shader_parameter("t", t)


func _lento(m: Dictionary, g: float, s: float) -> void:
	var tem: float = float(m.get("gosma", 0.0)) if float(m.get("gosma_ate", -1.0)) > monsters.time else 0.0
	m.gosma = maxf(g, tem)
	m.gosma_ate = maxf(float(m.get("gosma_ate", -1.0)), monsters.time + s)


func _prisao(o: Dictionary, dt: float) -> void:
	var m = o.m
	var s: Sprite2D = o.nos[0]
	if m != null and not m.dead:
		o.p = Vector2(m.x, m.y)
	elif m != null and o.t < o.max - 0.05 and o.t > 0.1:
		o.t = o.max - 0.05                                  # caiu dentro do gelo: quebra na hora
	var g := 0.56 if m == null else clampf((float(Monsters.MON_T[m.t].r) * 2.0 + 56.0) / 226.0, 0.46, 1.0)
	var u := clampf(o.t / 0.24, 0.0, 1.0)
	var k := 1.0 + 1.9 * pow(u - 1.0, 3.0) + 0.9 * pow(u - 1.0, 2.0) if u < 1.0 else 1.0
	s.position = o.p + Vector2(0, 14)
	_brota(s, k, g)
	var racha := smoothstep(o.max - 0.55, o.max - 0.05, o.t)      # treme antes de estourar
	if racha > 0.0:
		s.position.x += randf_range(-2.4, 2.4) * racha
		if randf() < dt * 16.0:
			_lascas(o.p + Vector2(randf_range(-30, 30), 0), 1, 70.0, 60.0)
	s.modulate = Color(1, 1, 1).lerp(Color(1.8, 1.8, 1.7), maxf(exp(-o.t * 7.0), racha * (0.35 + 0.35 * sin(t * 50.0))))
	o["g"] = g
	o.placa.position = o.p - o.placa.size / 2.0
	o.placa.material.set_shader_parameter("k", 1.25 * smoothstep(0.0, 0.3, o.t))
	o.placa.material.set_shader_parameter("t", t)
	if o.t >= o.max:
		_lascas(o.p, 26, 230.0, 60.0)
		_ob.append({"q": "clarao", "t": 0.0, "max": 0.35, "p": o.p - Vector2(0, 40), "g": g})
		lutas.som(0.6, 1.2, 7500, 1800, 0.7, "highpass")
		lutas.treme(0.28)
		if m != null and not m.dead:
			lutas.golpeia(m, o.f, "agua", player.global_position, 60.0)


func _giro(o: Dictionary, dt: float) -> void:
	var k := smoothstep(0.0, 0.45, o.t) * (1.0 - smoothstep(o.max - 0.5, o.max, o.t))
	o["k"] = k
	var mt: ShaderMaterial = o.placa.material
	mt.set_shader_parameter("t", o.t * 1.7)
	mt.set_shader_parameter("k", k)
	var z := Vector2(410, 240) * (0.45 + 0.55 * k)
	o.placa.size = z
	o.placa.position = o.p - z / 2.0
	o.bate -= dt
	var bate: bool = o.bate <= 0.0 and o.t < o.max - 0.4
	if bate:
		o.bate = 0.5
	for m in lutas.vivos(o.p, 182.0):
		var r: Vector2 = o.p - Vector2(m.x, m.y)
		if r.length() > 14.0:
			var f: Vector2 = (r.normalized() * 135.0 + r.orthogonal().normalized() * 120.0 * smoothstep(20.0, 90.0, r.length())) * k * dt
			monsters.move(m, f.x, f.y * 0.8)
		if bate:
			lutas.golpeia(m, o.f, "agua", o.p, 0.0)
			_gotas(Vector2(m.x, m.y), 7, 120.0, 14.0)
	if randf() < dt * 40.0 * k:
		var a := randf() * TAU
		_gotas(o.p + Vector2(cos(a) * 180.0, sin(a) * 102.0), 1, 70.0, 4.0)


func _nevasca(o: Dictionary, dt: float) -> void:
	var a := smoothstep(0.0, 0.7, o.t) * (1.0 - smoothstep(o.max - 0.8, o.max, o.t))
	o["a"] = a
	o.p = player.global_position
	var s: ColorRect = o.nos[0]
	s.position = (o.p - s.size / 2.0).round()
	s.material.set_shader_parameter("origem", s.position)
	s.material.set_shader_parameter("t", o.t)
	s.material.set_shader_parameter("a", a)
	o.placa.material.set_shader_parameter("k", 1.2 * smoothstep(0.0, 2.2, o.t))
	o.placa.material.set_shader_parameter("a", 0.85 * (1.0 - smoothstep(o.max - 0.9, o.max, o.t)))
	o.placa.material.set_shader_parameter("t", t)
	o.sopra -= dt
	if o.sopra <= 0.0 and a > 0.3:
		o.sopra = 1.15
		lutas.som(1.6, 0.5, randf_range(500, 800), randf_range(900, 1500), 1.6, "bandpass")
	o.bate -= dt
	var bate: bool = o.bate <= 0.0 and o.t < o.max - 0.4
	if bate:
		o.bate = 1.0
	o["frios"] = lutas.vivos(o.p, 640.0)
	for m in o.frios:
		_lento(m, o.lento, 0.3)
		if bate:
			lutas.golpeia(m, o.f, "agua", o.p, 0.0)


# ---------------------------------------------------------------- desenho
func _draw() -> void:
	for o in _ob:
		if o.q == "jato" and o.t > 0.0:
			var u: float = o.t / o.max
			for i in 7:
				var a: float = (i / 6.0 - 0.5) * 1.5 + (o.s - 0.5) * 0.3
				var h: float = (92.0 - 30.0 * absf(i - 3.0) / 3.0) * o.g
				var q: Vector2 = o.p + Vector2(sin(a) * 58.0 * o.g * u, 4.0) - Vector2(0, 4.0 * h * u * (1.0 - u))
				var r: float = (15.0 - 6.0 * u) * o.g * (0.7 + 0.3 * sin(i * 2.3 + o.s * 9.0))
				draw_texture_rect(_branco(), Rect2(q - Vector2(r, r * 1.25), Vector2(r * 2.0, r * 2.5)), false, Color(0.90, 0.98, 1.0, 0.85 * (1.0 - u * u)))
	for x in _go:
		var q: Vector2 = x.p - Vector2(0, x.z)
		var rr: Vector2 = Vector2(x.v.x, x.v.y - x.vz) * 0.022
		draw_line(q, q - rr, Color(0.55, 0.88, 1.0, 0.70), x.r * 1.3, true)
		draw_circle(q, x.r, Color(0.86, 0.98, 1.0, 0.92), true, -1.0, true)
	var tx := _t("lasca")
	for x in _la:
		draw_set_transform(x.p - Vector2(0, x.z), x.a, Vector2(x.e, x.e))
		draw_texture(tx, -tx.get_size() / 2.0, Color(1.15, 1.15, 1.15, 1.0 - smoothstep(x.m - 0.25, x.m, x.t)))
	draw_set_transform(Vector2.ZERO)


func _desenha_lamina() -> void:
	var tx := _t("lamina")
	for o in _ob:
		if o.q == "lamina":
			var a := smoothstep(0.0, 0.10, o.t) * (1.0 - smoothstep(o.max - 0.10, o.max, o.t))
			for i in 2:                                          # o corte: duas meias-luas de água que giram com a lâmina
				_meia_lua(o.h[0] - Vector2(0, 44), o.g + i * PI, 74.0, 24.0, a)
			for j in [3, 2, 1, 0]:                             # rastro de água da própria lâmina
				if j * 2 >= o.h.size():
					continue
				var e: float = 0.36 * (1.0 - 0.05 * j)
				_agua.draw_set_transform(o.h[j * 2] - Vector2(0, 44), o.g - j * 0.55, Vector2(e, e))
				_agua.draw_texture(tx, -tx.get_size() * Vector2(0.5, 0.5), Color(0.2 * j, 1, 1, a * [1.0, 0.42, 0.24, 0.12][j]))
	_agua.draw_set_transform(Vector2.ZERO)


func _meia_lua(c: Vector2, g: float, r: float, larg: float, a: float) -> void:
	_agua.draw_set_transform(Vector2.ZERO)
	var n := 16
	var tx := _t("giro")                                      # a própria água do redemoinho, esticada no arco
	for i in n:
		var s0 := i / float(n)
		var s1 := (i + 1) / float(n)
		var q := PackedVector2Array()
		var uv := PackedVector2Array()
		var cor := PackedColorArray()
		for x: Array in [[s0, 0.0], [s1, 0.0], [s1, 1.0], [s0, 1.0]]:
			var f: float = x[0]
			var w: float = larg * pow(sin(clampf(1.0 - f, 0.0, 1.0) * PI * 0.94 + 0.10), 0.8) * (1.0 - 0.35 * f)
			var d := Vector2.from_angle(g - f * 2.3)
			q.append(c + d * Vector2(1.0, 0.92) * (r + 5.0 * sin(f * 9.0 + t * 20.0) * f - w * (x[1] as float)))
			uv.append(Vector2(f * 0.55 + 0.1, 0.98 - 0.55 * (x[1] as float)))
			cor.append(Color(0.3, 1, 1, a * 0.88 * smoothstep(0.0, 0.18, f) * (1.0 - f) * (1.0 if x[1] == 0.0 else 0.55)))
		if absf((q[1] - q[0]).cross(q[3] - q[0])) + absf((q[2] - q[1]).cross(q[3] - q[2])) > 1.0:
			_agua.draw_primitive(q, cor, uv, tx)


# cor: r = fase, g = claridade, b = quanto se revolve (elem_plasma.gdshader, modo nuvem)
func _desenha_nevoa() -> void:
	for o in _ob:
		if o.q != "nevoa":
			continue
		var a: float = o.get("a", 0.0)
		for i in 7:                                          # banco baixo e largo
			var f: float = i * TAU / 7.0 + o.t * 0.25
			var q: Vector2 = o.p + Vector2(cos(f) * 105.0, sin(f) * 52.0 - 8.0)
			_nev.draw_texture_rect(_t("nevoa3"), Rect2(q - Vector2(150, 58), Vector2(300, 100)), false, Color(i * 0.14, 1.0, 1.0, 0.55 * a))
		for x in o.fios:
			var tx := _t("nevoa%d" % x.n)
			var z: Vector2 = tx.get_size() * x.g * (0.62 + 0.06 * sin(o.t * 1.7 + x.s * 9.0))
			var q: Vector2 = o.p + Vector2(cos(x.f) * 128.0 * x.r, sin(x.f) * 66.0 * x.r - x.z)
			_nev.draw_set_transform(q, 0.12 * sin(o.t + x.s * 7.0), Vector2(1.0 if x.v > 0.0 else -1.0, 1.0))
			_nev.draw_texture_rect(tx, Rect2(-z / 2.0, z), false, Color(x.s, 1.06, 1.0, a * (0.50 + 0.25 * sin(o.t * 1.3 + x.s * 11.0))))
		_nev.draw_set_transform(Vector2.ZERO)


var _bra: Texture2D
func _branco() -> Texture2D:
	if _bra == null:
		_bra = NightLights._radial(48, [[0.0, Color(1, 1, 1, 0.95)], [0.45, Color(1, 1, 1, 0.55)], [1.0, Color(1, 1, 1, 0.0)]])
	return _bra


func _lz(n: Node2D, p: Vector2, r: float, a: float, y := 1.0) -> void:
	n.draw_texture_rect(brilho, Rect2(p - Vector2(r, r * y), Vector2(r, r * y) * 2.0), false, Color(1, 1, 1, clampf(a, 0.0, 1.0)))


func _estrela(p: Vector2, r: float, a: float) -> void:            # brilho em cruz que pisca no gelo
	_luz.draw_line(p - Vector2(r, 0), p + Vector2(r, 0), Color(0.9, 1.0, 1.0, a), 1.3, true)
	_luz.draw_line(p - Vector2(0, r * 1.3), p + Vector2(0, r * 1.3), Color(0.9, 1.0, 1.0, a), 1.3, true)
	_lz(_luz, p, r * 0.8, a)


func _desenha_luz() -> void:
	for o in _ob:
		match o.q:
			"lamina":
				var a := smoothstep(0.0, 0.10, o.t) * (1.0 - smoothstep(o.max - 0.10, o.max, o.t))
				var c: Vector2 = o.p - Vector2(0, 44)
				for i in 2:                                     # fio claro na borda de fora do corte
					var pt := PackedVector2Array()
					var c1 := PackedColorArray()
					var c2 := PackedColorArray()
					for j in 25:                                 # some nas duas pontas: nada de corte seco
						var f := j / 24.0
						var x: float = smoothstep(0.0, 0.22, f) * pow(1.0 - f, 1.1)
						pt.append(c + Vector2.from_angle(o.g + i * PI - f * 2.3) * Vector2(1.0, 0.92) * (73.0 + 5.0 * sin(f * 9.0 + t * 20.0) * f))
						c1.append(Color(0.35, 0.80, 1.0, 0.36 * a * x))
						c2.append(Color(0.85, 1.0, 1.0, 0.95 * a * x))
					_luz.draw_polyline_colors(pt, c1, 9.0, true)
					_luz.draw_polyline_colors(pt, c2, 2.4, true)
				_lz(_luz, c, 78.0, 0.26 * a)
			"onda":
				_lz(_luz, o.p - Vector2(0, 50), 120.0, 0.16 * (1.0 - smoothstep(o.max - 0.4, o.max, o.t)))
			"clarao":
				var u: float = o.t / o.max
				_lz(_luz, o.p, 130.0 * o.g * (0.7 + 0.8 * u), 0.85 * (1.0 - u))
				_luz.draw_arc(o.p, 110.0 * o.g * (0.4 + u), 0, TAU, 40, Color(0.8, 1.0, 1.0, 0.8 * (1.0 - u)), 3.0, true)
			"prisao":
				var g: float = o.get("g", 0.5)
				_lz(_luz, o.p - Vector2(0, 110.0 * g), 120.0 * g, 0.16 + 0.5 * exp(-o.t * 6.0))
				for i in 4:
					var f := fposmod(t * 0.9 + i * 0.27, 1.0)
					_estrela(o.p + Vector2([-62, 40, 78, -20][i], [-150, -205, -90, -60][i]) * g, 9.0 * sin(f * PI), 0.8 * pow(sin(f * PI), 3.0))
			"espinhos":
				var a := (1.0 - smoothstep(0.9, 1.3, o.t))
				_lz(_luz, o.p, 190.0, 0.30 * exp(-o.t * 3.0), 0.66)
				for i in 7:
					var f := fposmod(t * 0.8 + i * 0.19, 1.0)
					var s: Sprite2D = o.nos[(i * 5) % o.nos.size()]
					_estrela(s.position - Vector2(4, 48), 8.0 * sin(f * PI), a * pow(sin(f * PI), 3.0))
			"nevasca":                                          # rajadas do ícone cruzando a tela
				var a: float = o.get("a", 0.0)
				for x in o.raj:
					var u := fposmod(x.f + o.t * x.v, 1.0)
					var tx := _t("rajada%d" % x.n)
					var q: Vector2 = o.p + Vector2(lerpf(620, -620, u), x.y + 60.0 * sin(u * 5.0 + x.f * 9.0) + lerpf(-70, 70, u))
					_luz.draw_set_transform(q, -0.16 + 0.25 * sin(o.t * 2.0 + x.f * 8.0), Vector2(-x.g, x.g) * (0.8 + 0.4 * u))
					_luz.draw_texture(tx, -tx.get_size() / 2.0, Color(0.75, 0.90, 1.0, 0.42 * a * sin(u * PI)))
				_luz.draw_set_transform(Vector2.ZERO)


func _desenha_chao() -> void:
	for o in _ob:
		match o.q:
			"lamina": _lz(_chao, o.p, 62.0, 0.30, 0.5)
			"prisao": _lz(_chao, o.p, 110.0, 0.35, 0.55)
			"giro": _lz(_chao, o.p, 215.0, 0.18 * float(o.get("k", 0.0)), 0.55)
			"nevasca":                                          # pés no gelo
				for m in o.get("frios", []):
					if not m.dead:
						_lz(_chao, Vector2(m.x, m.y + 4), 46.0, 0.42 * float(o.get("a", 0.0)), 0.5)


func luzes() -> Array:
	var l := []
	for o in _ob:
		match o.q:
			"lamina": l.append([o.p - Vector2(0, 44), 130.0, 0.55])
			"onda": l.append([o.p - Vector2(0, 44), 210.0, 0.45 * (1.0 - smoothstep(o.max - 0.4, o.max, o.t))])
			"espinhos": l.append([o.p, 230.0, 0.55 * (1.0 - smoothstep(0.9, 1.6, o.t))])
			"prisao": l.append([o.p - Vector2(0, 50), 150.0, 0.55])
			"giro": l.append([o.p, 220.0, 0.35 * float(o.get("k", 0.0))])
			"nevasca": l.append([o.p, 420.0, 0.22 * float(o.get("a", 0.0))])
			"nevoa": l.append([o.p, 190.0, 0.20 * float(o.get("a", 0.0))])
	return l
