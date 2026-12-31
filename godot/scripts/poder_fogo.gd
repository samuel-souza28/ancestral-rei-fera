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
var _me: ShaderMaterial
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
	_me = ShaderMaterial.new()
	_me.shader = load("res://scripts/elem_espectro.gdshader")
	_me.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	_vivo("meteoro", Vector2(0.70, -0.714), Vector2(74, 205), 46.0, 225.0)
	_vivo("lanca", Vector2(-1, 0), Vector2(520, 120), 60.0, 470.0)
	_vivo("erupcao", Vector2(0, -1), Vector2(124, 165), 16.0, 150.0)
	_lavas = Node2D.new()                                 # gotas e respingos, com a lava do vídeo
	_lavas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_lavas.draw.connect(_desenha_lavas)
	add_child(_lavas)
	move_child(_lavas, 0)


var _lavas: Node2D
var _lj := {}
func _mat_lava(n: String, passo: Vector2) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/elem_lava.gdshader")
	mt.set_shader_parameter("fluxo", load("res://assets/elem/%s_fluxo.png" % n))
	mt.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	mt.set_shader_parameter("passo", passo)
	return mt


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
		_tx[n] = load("res://assets/elem/serpente_pele.png" if n == "pele" else "res://assets/elem/fogo_%s.png" % n)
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
			var c: Vector2 = lutas.meio(420.0, 150.0) - Vector2(0, 54)      # atrás de quem ele mira
			_ob.append(_novo_vulcao(c, _val(6, nv) + 0.6))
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
	_me.set_shader_parameter("t", fmod(t, 200.0))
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
			"poca": fica = _poca(o)
			_: fica = o.t < o.max
		if not fica:
			for n in o.get("nos", [o.no] if o.has("no") else []):
				n.queue_free()
			_ob.remove_at(_ob.find(o))
	queue_redraw()
	_luz.queue_redraw()
	_lavas.queue_redraw()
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


const SERP := "res://assets/elem/serpente.webp"
func _cobra_no() -> Node2D:
	if not _ser.has("tx"):
		ResourceLoader.load_threaded_request(SERP)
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
	n.material = _me
	var aura := Node2D.new()                              # o contorno que brilha
	Torre._soma(aura)
	aura.draw.connect(_desenha_aura.bind(n, aura))
	n.add_child(aura)
	var fogo2 := Node2D.new()                             # línguas de fogo que lambem o corpo pela frente
	fogo2.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fogo2.material = _mc
	fogo2.draw.connect(_desenha_lambe.bind(n, fogo2))
	n.add_child(fogo2)
	Vfx.current.ysort.add_child(n)
	return n


func _cobra(o: Dictionary, dt: float) -> bool:
	var m = lutas.perto(o.p, 520.0)
	var quer: float = o.a
	if m != null:
		quer = ((Vector2(m.x, m.y) - o.p) / Vector2(1.0, 0.64)).angle()
		if o.ja.has(m.id) and t - float(o.ja[m.id]) < 0.45:       # acabou de morder: passa reto e dá a volta
			quer = o.a + 0.9
	elif o.p.distance_to(player.global_position) > 120.0:
		quer = ((player.global_position - o.p) / Vector2(1.0, 0.64)).angle()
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
	o.p += u * Vector2(1.0, 0.64) * o.vel * dt               # o chão visto de lado: as voltas são achatadas
	if o.h.is_empty() or o.h[0].distance_to(o.p) > 3.0:
		o.h.push_front(o.p)
		if o.h.size() > 240:
			o.h.pop_back()
	o.no.position = o.p
	o.no.set_meta("o", o)
	o.no.queue_redraw()
	for f in o.no.get_children():
		f.queue_redraw()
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


const VE := 0.350                                           # tamanho do vulcão no mundo, por pixel do vídeo
const VT := 0.72                                            # a arte da rocha foi guardada a 72%
func _novo_vulcao(c: Vector2, dura: float) -> Dictionary:
	if _lj.is_empty():
		_lj = JSON.parse_string(FileAccess.get_file_as_string("res://data/lava.json"))
	var s := _no(load("res://assets/elem/vulcao_base.png"), c + Vector2(0, 40))
	s.centered = false
	s.region_enabled = true
	s.material = _mat_lava("vulcao", Vector2(0.060, 0.092))
	var fm := Filme.new("res://data/vulcao.json", "res://data/vulcao.bin")      # só o jato: brota, jorra o tempo que precisar e acaba
	var seq := []
	var tem: float = dura - 0.95
	var ini: int = fm.total("ini")
	var sai: int = fm.total("sai")
	for i in ini:
		seq.append(["ini", i])
	for v in maxi(0, floori((tem * 30.0 - ini - sai) / fm.total("meio"))):
		for i in fm.total("meio"):
			seq.append(["meio", i])
	for i in sai:
		seq.append(["sai", i])
	var j := Node2D.new()
	j.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.add_child(j)
	var o := {"q": "vulcao", "t": 0.0, "max": dura, "p": c, "no": s, "cospe": 0.55, "f": 75.0, "fm": fm, "seq": seq, "fps": seq.size() / tem}
	j.draw.connect(func():
		if fm.tex == null or o.t < 0.6 or o.get("fim", false):
			return
		var q: Rect2 = fm.ret
		j.draw_texture_rect(fm.tex, Rect2(q.position * VT + s.offset, q.size * VT), false))
	return o


func _vulcao(o: Dictionary, dt: float) -> bool:
	var s: Sprite2D = o.no
	var W := s.texture.get_width()
	var H := s.texture.get_height()
	var k := smoothstep(0.0, 0.6, o.t) * (1.0 - smoothstep(o.max - 0.55, o.max, o.t))
	s.region_rect = Rect2(0, 0, W, maxf(1.0, H * k))          # brota: o que está abaixo do chão não aparece
	s.scale = Vector2(VE / VT, VE / VT)
	s.offset = Vector2(-W / 2.0 + (randf_range(-3, 3) if k < 0.98 else 0.0), -H * k)
	s.material.set_shader_parameter("t", fmod(t, 200.0))
	s.material.set_shader_parameter("corte", k if k < 0.985 else 9.0)
	o["k"] = k
	var fm: Filme = o.fm
	var i := int((o.t - 0.6) * o.fps)
	o["fim"] = i >= o.seq.size()
	i = clampi(i, 0, o.seq.size() - 1)
	fm.mostra(o.seq[i][0], o.seq[i][1], o.seq.slice(i + 1, i + 13), dt, false, true)
	s.get_child(0).queue_redraw()
	if o.t < 0.6 or o.t > o.max - 0.5:
		lutas.treme(0.16)
		pod.fire.burst(o.p.x + randf_range(-100, 100), o.p.y + randf_range(18, 40), 4, 2, "smoke", 40, 0.7, 20)
	elif randf() < dt * 5.0:                                 # fumaça da cratera
		pod.fire.burst(o.p.x + randf_range(-16, 16), o.p.y - 112.0, 6, 1, "smoke", 34, 1.0, 26)
	o.cospe -= dt
	if o.cospe <= 0.0 and k > 0.95 and o.t > 0.95:
		o.cospe = 0.26
		var l: Array = lutas.vivos(o.p, 330.0)
		var alvo: Vector2 = o.p + Vector2.from_angle(randf() * TAU) * Vector2(1.0, 0.65) * randf_range(125, 215)
		if not l.is_empty():
			var m: Dictionary = l.pick_random()
			alvo = Vector2(m.x, m.y)
		var de: Vector2 = o.p + Vector2(randf_range(-10, 10), -118)
		_ob.append({"q": "lava", "t": 0.0, "max": 0.80, "de": de, "alvo": alvo, "f": o.f, "p": de, "arco": randf_range(95, 135), "g": randf_range(0.46, 0.62), "v": randi() % int(_lj.gotas), "cam": []})
		lutas.som(0.25, 0.5, 260, 90)
	if o.t < o.max:
		return true
	fm.fecha()
	return false


func _tl(n: String) -> Texture2D:                             # guardada: quem desenha não pode perder a textura
	if not _tx.has(n):
		_tx[n] = load("res://assets/elem/" + n)
	return _tx[n]


func _lava_em(o: Dictionary, u: float) -> Vector2:
	return (o.de as Vector2).lerp(o.alvo, u) - Vector2(0, 4.0 * float(o.arco) * u * (1.0 - u))


func _lava(o: Dictionary) -> bool:
	var u: float = o.t / o.max
	o.p = _lava_em(o, minf(u, 1.0))
	if u < 1.0:
		return true
	_ob.append({"q": "respingo", "t": 0.0, "max": 0.62, "p": o.alvo, "g": randf_range(0.62, 0.76), "v": randf() < 0.5})
	var no := Node2D.new()                                   # a poça que fica, corre e esfria até virar pedra
	no.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	no.material = _mat_lava("lava_poca", Vector2(0.10, 0.12))
	no.z_as_relative = false
	no.z_index = -11
	no.position = o.alvo
	no.scale = Vector2(0.05, 0.05)
	no.modulate.a = 0.0
	var tx: Texture2D = load("res://assets/elem/lava_poca.png")
	no.draw.connect(func(): no.draw_texture(tx, -tx.get_size() / 2.0))
	add_child(no)
	_ob.append({"q": "poca", "t": 0.0, "max": 2.6, "p": o.alvo, "no": no, "g": randf_range(0.36, 0.46) * (1.0 if randf() < 0.5 else -1.0)})
	lutas.som(0.35, 0.6, 700, 120)
	pod.fire.burst(o.alvo.x, o.alvo.y, 6, 5, "fire", 90, 0.5, 40)
	for m in lutas.vivos(o.alvo, 42.0):
		lutas.golpeia(m, o.f, "fogo", o.de, 40.0)
		_queima(m)
	return false


func _poca(o: Dictionary) -> bool:
	var ab := smoothstep(0.0, 0.32, o.t)
	o.no.scale = Vector2(o.g, absf(o.g) * 0.94) * (0.25 + 0.75 * ab)
	o.no.modulate.a = smoothstep(0.0, 0.08, o.t) * (1.0 - smoothstep(o.max - 0.6, o.max, o.t))
	o.no.material.set_shader_parameter("t", fmod(t, 200.0))
	o.no.material.set_shader_parameter("frio", smoothstep(0.7, 2.1, o.t))
	return o.t < o.max


func _desenha_lavas() -> void:
	var tg: Texture2D = null
	var tr: Texture2D = null
	for o in _ob:
		if o.q == "lava":
			if tg == null:
				tg = _tl("lava_gotas.png")
			var u: float = o.t / o.max
			for j in [3, 2, 1, 0]:                            # a gota e os pingos que ela vai soltando
				var w: float = u - j * 0.055
				if w <= 0.0:
					continue
				var q := _lava_em(o, w)
				var v := _lava_em(o, w + 0.02) - q
				var e: float = o.g * [1.0, 0.52, 0.38, 0.26][j]
				var cai := Vector2(4.0 * sin(j * 2.4 + o.g * 90.0), 3.0 * j)
				_lavas.draw_set_transform(q + cai, v.angle(), Vector2(e * (1.0 + v.length() * 0.012), e))
				_lavas.draw_texture_rect_region(tg, Rect2(-70, -24, 140, 48), Rect2(0, ((int(o.v) + j) % int(_lj.gotas)) * 48, 140, 48))
		elif o.q == "respingo":
			if tr == null:
				tr = _tl("lava_respingo.webp")
			var i := clampi(int(o.t / o.max * _lj.respingo.size()), 0, _lj.respingo.size() - 1)
			var r: Array = _lj.respingo[i]
			_lavas.draw_set_transform(o.p, 0.0, Vector2(-o.g if o.v else o.g, o.g))
			_lavas.draw_texture_rect_region(tr, Rect2(-_lj.centro[0], -_lj.centro[1], r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]))
	_lavas.draw_set_transform(Vector2.ZERO)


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
				_lz(_luz, o.p, 34.0, 0.42)
			"respingo": _lz(_luz, o.p - Vector2(0, 10), 70.0, 0.15 * (1.0 - o.t / o.max))
			"poca": _lz(_luz, o.p, 58.0, 0.08 * (1.0 - smoothstep(0.7, 2.1, o.t)), 0.55)
			"estouro":
				var u: float = o.t / o.max
				_lz(_luz, o.p - Vector2(0, 14), 88.0 * o.g * (0.6 + 0.5 * u), 0.42 * (1.0 - u))
			"vulcao":
				if float(o.get("k", 0.0)) > 0.9:
					_lz(_luz, o.p + Vector2(0, -122), 100.0, 0.24 + 0.07 * sin(t * 11.0))
			"roda": _lz(_luz, o.p - Vector2(0, 42), 82.0 * o.get("k", 0.0), 0.42)
			"cobra": _lz(_luz, o.p - Vector2(0, 14), 80.0, 0.05 * o.boca * smoothstep(0.0, 0.3, o.t) * (1.0 - smoothstep(o.max - 0.4, o.max, o.t)))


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
	# erguida: a cabeça vem alta e o corpo desce até o chão
	for q in pts:
		q[0] = q[0] - Vector2(0, 9.0 + 15.0 * (1.0 - smoothstep(10.0, 95.0, q[1])))
	# o corpo nasce do corte do pescoço: mesmo centro, mesma direção e mesma largura do desenho da cabeça
	var A: Vector2 = pts[mini(3, pts.size() - 1)][0]
	var tem := _cabeca_dir(o, (pts[0][0] - pts[mini(4, pts.size() - 1)][0]).angle() + 0.08 * sin(o.t * 5.0) * (1.0 - o.boca))
	if tem:
		var tn := Vector2.from_angle(o.tna)
		for i in mini(3, pts.size()):
			pts[i][0] = A + tn * (24.0 - float(pts[i][1]))
		var P2: Vector2 = A                                      # sai reto do pescoço e vai pegando a curva do caminho, sem nunca dobrar
		var velho: Vector2 = A
		for i in range(3, pts.size() - 1):
			var s2: float = pts[i][1] - 24.0
			var prox2: Vector2 = pts[i + 1][0]
			var dc := prox2 - velho
			var ang := lerp_angle((-tn).angle(), dc.angle(), smoothstep(4.0, 60.0, s2))
			P2 += Vector2.from_angle(ang) * dc.length()
			velho = prox2
			var h2 := smoothstep(50.0, 230.0, s2)
			pts[i + 1][0] = P2.lerp(prox2, h2)
			if h2 >= 1.0:
				break
	for r in 5:                                              # curva fechada não vira quina
		var ant: Vector2 = pts[4][0] if pts.size() > 4 else A
		for i in range(5, mini(pts.size() - 1, 44)):
			var ora: Vector2 = pts[i][0]
			pts[i][0] = ora * 0.5 + (ant + (pts[i + 1][0] as Vector2)) * 0.25
			ant = ora
	# é um cilindro: a pele dá a volta nele. De lado, o lombo sobe e a barriga clara aparece embaixo; de frente e de costas, só o lombo
	var vt := PackedVector2Array()
	var uv := PackedVector2Array()
	var co := PackedColorArray()
	var ix := PackedInt32Array()
	var K := COL.size()
	var ini := 2                                             # um pouco para dentro do pescoço
	var linhas := 0
	var n_w := []
	for i in range(pts.size() - 1, ini - 1, -1):           # do rabo para a cabeça: o que está à frente cobre
		var u: float = pts[i][1] / maxf(comp, 1.0)
		var T: Vector2 = (pts[maxi(0, i - 1)][0] - pts[mini(pts.size() - 1, i + 1)][0]).normalized()
		var N := T.orthogonal()
		var c: Vector2 = pts[i][0] - o.p
		var W: float = 13.6 * (1.0 - pow(u, 2.2)) * (1.0 + 0.05 * sin(pts[i][1] * 0.055 - o.t * 11.0)) + 0.5      # os músculos correm pelo corpo
		W *= clampf(1.0 + c.y * 0.0020, 0.80, 1.20)          # mais longe, mais fino
		if tem:
			W = lerpf(o.meia, W, smoothstep(34.0, 96.0, pts[i][1]))
		var some: float = 1.0 - 0.85 * smoothstep(0.45, 1.0, u)      # o rabo se desfaz em fogo
		W *= 1.0 + 0.35 * smoothstep(0.75, 1.0, u)
		n_w.append([c, N, W, some])
		var vira := deg_to_rad(62.0) * N.y * (1.55 - 0.55 * absf(N.y))
		for k in K:
			var x: float = COL[k]
			var xc := clampf(x, -1.0, 1.0)
			vt.append(c + N * (W * xc + (x - xc) * 13.0))
			uv.append(Vector2(pts[i][1] / 54.9, 0.5 + (asin(xc) + vira) / TAU))
			if LINHA[k]:
				co.append(Color(0.62, 0.22, 0.10, a * some * (0.0 if absf(x) > 1.10 else 0.9)))
				continue
			var no3 := N * xc                                    # a normal: a luz vem de cima e da esquerda
			var luz := clampf(0.80 * sqrt(1.0 - xc * xc) - 0.50 * no3.y - 0.22 * no3.x, 0.0, 1.0)
			luz = lerpf(luz, 0.62, 0.62 * smoothstep(1.35, 1.75, absf(asin(xc) + vira)))      # a barriga é clara mesmo na sombra
			co.append(Color(lerpf(0.52, 1.0, luz), lerpf(0.34, 1.0, luz), lerpf(0.34, 1.0, luz), a * some))
		var baixo := c + N * W * signf(N.y)                    # sombra que ela faz no que está embaixo (o chão ou outra volta dela)
		for k in 2:
			vt.append(baixo + Vector2(0, -3.0 if k == 0 else 13.0 * absf(N.y)))
			uv.append(Vector2.ZERO)
			co.append(Color(0, 0, 0, a * absf(N.y) * some * (0.44 if k == 0 else 0.0)))
		if linhas > 0:
			var g0 := (linhas - 1) * (K + 2)
			var g1 := linhas * (K + 2)
			ix.append_array([g0 + K, g0 + K + 1, g1 + K + 1, g0 + K, g1 + K + 1, g1 + K])
			for k in K - 1:
				if COL[k] != COL[k + 1]:
					ix.append_array([g0 + k, g0 + k + 1, g1 + k + 1, g0 + k, g1 + k + 1, g1 + k])
		linhas += 1
	n.set_meta("faixa", n_w)
	RenderingServer.canvas_item_add_triangle_array(n.get_canvas_item(), ix, vt, co, uv, PackedInt32Array(), PackedFloat32Array(), _t("pele").get_rid())
	if tem:
		_cabeca(n, o, A - o.p, a)


const COL := [-1.13, -1.05, -0.97, -0.97, -0.85, -0.68, -0.45, -0.2, 0.0, 0.2, 0.45, 0.68, 0.85, 0.97, 0.97, 1.05, 1.13]
const LINHA := [true, true, true, false, false, false, false, false, false, false, false, false, false, false, true, true, true]
var _ser := {}
# a cabeça do vídeo do Samuel (tools/arte_serpente_video.py): cinco direções e o espelho; o que falta do ângulo ela gira de leve
func _cabeca_dir(o: Dictionary, an: float) -> bool:
	if _ser.is_empty():
		_ser = JSON.parse_string(FileAccess.get_file_as_string("res://data/serpente.json"))
	if not _ser.has("tx"):
		if ResourceLoader.load_threaded_get_status(SERP) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		_ser["tx"] = load(SERP)
	var esq := cos(an) < 0.0
	var g := rad_to_deg(atan2(sin(an), absf(cos(an))))
	var d := 0
	var melhor := 1e9
	for i in 5:
		var dif: float = absf(g - float(_ser.nat[i])) - (7.0 if int(o.get("dir", -1)) == i else 0.0)
		if dif < melhor:
			melhor = dif
			d = i
	o["dir"] = d
	o["esq"] = esq
	o["gira"] = deg_to_rad(clampf(g - float(_ser.nat[d]), -30.0, 30.0))
	var c: float = deg_to_rad(float(_ser.corte[d])) + o.gira
	if esq:
		c = PI - c
	o["tna"] = c
	o["meia"] = lerpf(o.get("meia", 13.0), float(_ser.meia[d]) * 0.28 - 1.0, 0.8)
	return true


func _cabeca(n: Node2D, o: Dictionary, p: Vector2, a: float) -> void:
	var esq: bool = o.esq
	var gira: float = o.gira
	var d: int = o.dir
	var f := 0
	var ps: Dictionary = _ser.pose
	if o.boca > 0.97:
		f = int(ps.aberta[0]) + int(o.t * 13.0) % int(ps.aberta[1])
	elif o.boca > 0.06:
		if float(o.get("abre", 0.0)) >= o.boca:
			f = int(ps.abre[0]) + int(o.boca * 5.99)
		else:
			f = int(ps.morde[0]) + clampi(int((1.0 - o.boca) * 3.0), 0, 2)
	elif o.lingua > 0.0:
		f = int(ps.lingua[0]) + clampi(int(o.lingua * 13.0), 0, 12)
	else:
		f = int(ps.calma[0]) + int(o.t * 9.0) % 8
	var q: Array = _ser.q[d][f]
	var e := 0.28 / float(_ser.e)
	n.draw_set_transform(p, -gira if esq else gira, Vector2(-e if esq else e, e))
	for r in 2:                                              # duas camadas: o rosto é a parte mais firme do espírito
		n.draw_texture_rect_region(_ser.tx, Rect2(q[4], q[5], q[2], q[3]), Rect2(q[0], q[1], q[2], q[3]), Color(1, 1, 1, a * [1.0, 0.72][r]))
	n.draw_set_transform(Vector2.ZERO)


func _desenha_crina(n: Node2D, fogo: Node2D) -> void:
	if not n.has_meta("pts") or not n.has_meta("o"):
		return
	var o: Dictionary = n.get_meta("o")
	var pts: Array = n.get_meta("pts")
	var a := smoothstep(0.0, 0.4, o.t) * (1.0 - smoothstep(o.max - 0.45, o.max, o.t))
	var tx := _t("muro")
	for i in range(3, pts.size() - 1, 3):
		var u: float = i / float(pts.size())
		var g: float = lerpf(1.0, 0.62, u) * (0.92 + 0.28 * sin(i * 2.7))
		var w := 24.0 * g
		var h := 66.0 * g
		var q: Vector2 = pts[i][0] - o.p + Vector2(0, 2)
		fogo.draw_texture_rect_region(tx, Rect2(q.x - w, q.y - h, w * 2.0, h), Rect2([0, 1, 3, 2][(i / 4) % 4] * 150, 0, 150, 330), Color(fposmod(i * 0.137, 1.0), 1, 1, a * 0.78))


func _desenha_lambe(n: Node2D, fogo: Node2D) -> void:
	if not n.has_meta("pts") or not n.has_meta("o"):
		return
	var o: Dictionary = n.get_meta("o")
	var pts: Array = n.get_meta("pts")
	var a := smoothstep(0.0, 0.4, o.t) * (1.0 - smoothstep(o.max - 0.45, o.max, o.t))
	var tx := _t("muro")
	for i in range(9, pts.size() - 1, 5):
		var u: float = i / float(pts.size())
		var g: float = (0.55 + 0.25 * sin(i * 1.9 + 1.0)) * lerpf(1.0, 0.85, u)
		var q: Vector2 = pts[i][0] - o.p + Vector2(5.0 * sin(i * 3.3), 8)
		fogo.draw_texture_rect_region(tx, Rect2(q.x - 17.0 * g, q.y - 46.0 * g, 34.0 * g, 46.0 * g), Rect2([2, 0, 3, 1][(i / 5) % 4] * 150, 0, 150, 330), Color(fposmod(i * 0.211, 1.0), 1, 1, a * lerpf(0.26, 0.80, u)))


const AURA := [[-1.9, 0.0], [-1.25, 0.24], [-1.0, 0.50], [-0.80, 0.05], [0.0, 0.0], [0.80, 0.05], [1.0, 0.50], [1.25, 0.24], [1.9, 0.0]]
func _desenha_aura(n: Node2D, aura: Node2D) -> void:
	if not n.has_meta("faixa") or not n.has_meta("o"):
		return
	var o: Dictionary = n.get_meta("o")
	var fx: Array = n.get_meta("faixa")
	if fx.size() < 3:
		return
	var a := smoothstep(0.0, 0.3, o.t) * (1.0 - smoothstep(o.max - 0.45, o.max, o.t))
	var vt := PackedVector2Array()
	var co := PackedColorArray()
	var ix := PackedInt32Array()
	var K := AURA.size()
	for i in fx.size():
		var f: Array = fx[i]
		var s := i / float(fx.size())                         # 0 no rabo, 1 no pescoço
		var pulsa: float = 0.78 + 0.22 * sin(o.t * 5.0 + i * 0.33)
		for c in AURA:
			vt.append(f[0] + f[1] * (float(f[2]) + 1.5) * c[0])
			co.append(Color(1.0, 0.50, 0.14, a * c[1] * pulsa * lerpf(0.5, 1.0, f[3]) * (1.0 - smoothstep(0.95, 1.0, s))))
		if i > 0:
			for k in K - 1:
				var g0 := (i - 1) * K + k
				ix.append_array([g0, g0 + 1, g0 + K + 1, g0, g0 + K + 1, g0 + K])
	RenderingServer.canvas_item_add_triangle_array(aura.get_canvas_item(), ix, vt, co)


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
			"cobra":
				var a: float = smoothstep(0.0, 0.3, o.t) * (1.0 - smoothstep(o.max - 0.45, o.max, o.t))
				var pts: Array = o.no.get_meta("pts", []) if is_instance_valid(o.no) else []
				for k: float in [0.0, 0.22, 0.45, 0.70]:          # o corpo inteiro ilumina
					var q: Vector2 = pts[int(k * (pts.size() - 1))][0] if pts.size() > 3 else o.p
					l.append([q, lerpf(150.0, 105.0, k), (0.27 - 0.10 * k) * a * (0.92 + 0.08 * sin(o.t * 9.0 + k * 7.0))])
			"vulcao": l.append([o.p - Vector2(0, 70), 260.0, 0.75 * float(o.get("k", 0.0))])
			"roda": l.append([o.p - Vector2(0, 34), 120.0, 0.55])
			"estouro": l.append([o.p, 140.0 * o.g, 0.7 * (1.0 - o.t / o.max)])
	return l
