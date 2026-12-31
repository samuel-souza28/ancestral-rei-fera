extends Node2D
# Os sete poderes de luta de Terra e Âmbar. As pedras, o punho, a muralha, as raízes e a areia saem dos ícones do Samuel (tools/arte_poder_terra.py).
var lutas
var pod
var player: Node2D
var monsters: Monsters
var brilho: Texture2D
var t := 0.0
var _ob: Array = []
var _po: Array = []                              # poeira
var _pe: Array = []                              # lascas de pedra que voam e quicam
var _luz: Node2D
var _chao: Node2D
var _brasa: Node2D                               # a luz de âmbar que sai do chão
var _bpo: Texture2D
var _tx := {}


func _ready() -> void:
	z_index = 9
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	brilho = NightLights._radial(64, [[0.0, Color(1.0, 0.90, 0.60, 1.0)], [0.35, Color(1.0, 0.64, 0.18, 0.46)], [1.0, Color(0.9, 0.42, 0.05, 0.0)]])
	_bpo = NightLights._radial(48, [[0.0, Color(1, 1, 1, 0.75)], [0.5, Color(1, 1, 1, 0.42)], [1.0, Color(1, 1, 1, 0.0)]])
	_luz = Node2D.new()
	Torre._soma(_luz)
	_luz.draw.connect(_desenha_luz)
	add_child(_luz)
	_chao = Node2D.new()
	_chao.draw.connect(_desenha_chao)
	_brasa = Node2D.new()
	Torre._soma(_brasa)
	_brasa.draw.connect(_desenha_brasa)
	for n: Node2D in [_chao, _brasa]:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		n.z_as_relative = false
		n.z_index = -11
		add_child(n)


func _t(n: String) -> Texture2D:
	if not _tx.has(n):
		_tx[n] = load("res://assets/elem/terra_%s.png" % n)
	return _tx[n]


func _no(tex: String, p: Vector2) -> Sprite2D:                  # peça na fila de profundidade, com o pé no chão
	var s := Sprite2D.new()
	s.texture = _t(tex)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = p
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, s.texture.get_width(), 1)
	Vfx.current.ysort.add_child(s)
	return s


func _brota(s: Sprite2D, k: float, e: float, treme := 0.0) -> void:      # o que ainda está debaixo do chão não aparece
	var W := s.texture.get_width()
	var H := s.texture.get_height()
	var q := clampf(k, 0.0, 1.0)
	s.region_rect = Rect2(0, 0, W, maxf(1.0, H * q))
	s.offset = Vector2(-W / 2.0 + randf_range(-treme, treme), -H * q)
	s.scale = Vector2(e, e * maxf(1.0, k))
	s.visible = q > 0.01


func _val(i: int, nv: int, k := 0) -> float:
	return pod.Regras.valor("terra%d" % i, nv, k)


func usa(i: int, nv: int) -> void:
	var P := player.global_position
	match i:
		1:
			var d: Vector2 = lutas.mira(480.0)
			_ob.append({"q": "estacas", "t": 0.0, "max": 1.75, "p": P, "d": d, "n": 0, "nos": [], "f": _val(1, nv), "ja": {}})
			lutas.som(0.8, 1.0, 160, 420)
		2:
			var d: Vector2 = lutas.mira(300.0)
			var c := P + d * Vector2(104, 84)
			var o := _ergue_muro(c, d)
			o.merge({"q": "muralha", "t": 0.0, "max": _val(2, nv) + 0.7, "p": c, "d": d, "bateu": false, "a": 1.0})
			_ob.append(o)
			lutas.som(1.1, 1.1, 110, 260)
			lutas.treme(0.22)
		3:
			_ob.append({"q": "tremor", "t": 0.0, "max": 2.1, "p": P, "g": 1.0, "foi": false, "f": 130.0 * (1.0 + 0.08 * (nv - 1)), "s": _val(3, nv)})
			lutas.som(1.5, 1.3, 130, 40)
			lutas.treme(0.55)
		4:
			_rai()
			var l: Array = lutas.vivos(P, 430.0)
			l.sort_custom(func(a, b): return P.distance_squared_to(Vector2(a.x, a.y)) < P.distance_squared_to(Vector2(b.x, b.y)))
			for m in l.slice(0, int(_val(4, nv) + 0.001)):
				_ob.append({"q": "raiz", "t": 0.0, "max": 4.9, "de": P, "m": m, "p": Vector2(m.x, m.y), "nos": [], "s": randi(), "pegou": false, "f": 60.0 * (1.0 + 0.08 * (nv - 1)), "fim": 4.9})
			if l.is_empty():
				_ob.append({"q": "raiz", "t": 0.0, "max": 1.6, "de": P, "m": null, "p": P + lutas.frente() * Vector2(150, 110), "nos": [], "s": randi(), "pegou": false, "f": 0.0, "fim": 2.2})
			lutas.som(0.9, 0.8, 220, 90)
		5:
			var c: Vector2 = lutas.meio(430.0, 150.0)
			var s := ColorRect.new()
			s.size = Vector2(380, 216)
			s.position = c - s.size / 2.0
			s.z_as_relative = false
			s.z_index = -11
			s.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var mt := ShaderMaterial.new()
			mt.shader = load("res://scripts/elem_areia.gdshader")
			mt.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
			mt.set_shader_parameter("areia", _t("areia"))
			mt.set_shader_parameter("k", 0.0)
			s.material = mt
			add_child(s)
			_ob.append({"q": "areia", "t": 0.0, "max": _val(5, nv) + 0.6, "p": c, "nos": [s], "bate": 0.5, "f": 45.0 * (1.0 + 0.08 * (nv - 1))})
			lutas.som(1.6, 0.6, 900, 300, 0.7, "bandpass")
		6:
			var c: Vector2 = lutas.meio(430.0, 150.0)
			var s := _no("punho", c + Vector2(0, 38))
			s.visible = false
			_ob.append({"q": "punho", "t": 0.0, "max": 1.75, "p": c, "nos": [s], "foi": false, "f": _val(6, nv)})
			lutas.som(0.7, 0.6, 1400, 160, 0.7, "bandpass")
		8:
			var d: Vector2 = lutas.mira(460.0)
			var o := {"q": "avalanche", "t": 0.0, "max": 2.3, "d": d, "p": P, "nos": [], "pd": [], "ja": {}, "f": _val(8, nv)}
			for k in 11:
				var g := randf_range(0.40, 0.62) if k % 3 else randf_range(0.70, 0.86)
				var s := _no("pedra%d" % [1, 2, 1, 2, 3, 1, 2, 4, 1, 2, 1][k], P)
				s.region_enabled = false
				s.centered = true
				s.visible = false
				o.nos.append(s)
				o.pd.append({"t": -k * 0.075, "l": (randf() - 0.5) * 190.0, "v": randf_range(400, 500), "g": g, "a": randf() * TAU, "h": randf_range(20, 46), "f": randf() * PI, "r": s.texture.get_width() * 0.42 * g})
			_ob.append(o)
			lutas.som(2.2, 1.2, 180, 60)
			lutas.treme(0.30)


# ---------------------------------------------------------------- poeira e lascas
func _poeira(p: Vector2, n: int, g: float, ab := 40.0) -> void:
	for i in n:
		_po.append({"p": p + Vector2(randf_range(-ab, ab), randf_range(-ab, ab) * 0.4), "v": Vector2(randf_range(-60, 60), randf_range(-46, -10)) * g, "t": 0.0, "m": randf_range(0.5, 1.05), "r": randf_range(16, 34) * g, "c": Color("#b09068").lerp(Color("#6f5a44"), randf())})
	while _po.size() > 90:
		_po.pop_front()


func _lascas(p: Vector2, n: int, v: float) -> void:
	for i in n:
		var a := randf() * TAU
		_pe.append({"p": p, "z": 6.0, "v": Vector2(cos(a), sin(a) * 0.6) * v * randf_range(0.3, 1.0), "vz": randf_range(150, 330), "t": 0.0, "m": randf_range(0.8, 1.3), "a": randf() * TAU, "va": randf_range(-9, 9), "e": randf_range(0.10, 0.24), "x": "pedra%d" % randi_range(2, 4)})


func _rompe(p: Vector2, g: float) -> void:                      # o chão rachado do ícone do Tremor
	_ob.append({"q": "tremor", "t": 0.0, "max": 1.5, "p": p, "g": g, "foi": true, "f": 0.0, "s": 0.0})


# ---------------------------------------------------------------- o tempo
func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if _ob.is_empty() and _po.is_empty() and _pe.is_empty():
		if visible:
			visible = false
		return
	visible = true
	t += dt
	for i in range(_po.size() - 1, -1, -1):
		var x: Dictionary = _po[i]
		x.t += dt
		x.p += x.v * dt
		x.v *= 1.0 - 1.8 * dt
		if x.t >= x.m:
			_po.remove_at(i)
	for i in range(_pe.size() - 1, -1, -1):
		var x: Dictionary = _pe[i]
		x.t += dt
		x.p += x.v * dt
		x.vz -= 760.0 * dt
		x.z += x.vz * dt
		x.a += x.va * dt
		if x.z < 0.0:
			x.z = 0.0
			x.vz *= -0.38
			x.v *= 0.5
			x.va *= 0.4
		if x.t >= x.m:
			_pe.remove_at(i)
	for o in _ob.duplicate():
		o.t += dt
		match o.q:
			"estacas": _estacas(o)
			"muralha": _muralha(o)
			"tremor": _tremor(o)
			"raiz": _raiz(o, dt)
			"areia": _areia(o, dt)
			"punho": _punho(o)
			"avalanche": _avalanche(o, dt)
		if o.t >= o.max:
			for n in o.get("nos", []):
				n.queue_free()
			_ob.erase(o)
	queue_redraw()
	_luz.queue_redraw()
	_chao.queue_redraw()
	_brasa.queue_redraw()


func _cresce(u: float) -> float:                               # sobe de uma vez, passa um pouco e assenta
	return 1.0 + 1.9 * pow(u - 1.0, 3.0) + 0.9 * pow(u - 1.0, 2.0) if u < 1.0 else 1.0


func _estacas(o: Dictionary) -> void:
	while o.n < 9 and o.t > o.n * 0.06:
		var lado: float = (o.n % 2 * 2 - 1) * 10.0 * minf(1.0, o.n)
		var p: Vector2 = o.p + o.d * Vector2(1.0, 0.86) * (58.0 + o.n * 50.0) + o.d.orthogonal() * lado
		var s := _no("estaca" if o.n % 3 == 1 else "estacas", p + Vector2(0, 12))
		s.flip_h = (o.n % 2 == 1) != (o.d.x < 0.0)
		s.set_meta("t", o.t)
		s.set_meta("e", randf_range(0.40, 0.48) + 0.018 * o.n)
		o.nos.append(s)
		o.n += 1
		_poeira(p, 3, 0.9, 20.0)
		_lascas(p, 2, 120.0)
		lutas.treme(0.13)
		lutas.som(0.18, 0.7, 420, 90)
		for m in lutas.vivos(p, 40.0):
			if not o.ja.has(m.id):
				o.ja[m.id] = true
				lutas.golpeia(m, o.f, "terra", p - o.d * 40.0, 120.0)
	for s in o.nos:
		var v: float = o.t - float(s.get_meta("t"))
		_brota(s, _cresce(v / 0.16) * (1.0 - smoothstep(0.85, 1.12, v)), s.get_meta("e"), 1.5 if v > 0.85 else 0.0)


# as três vistas da folha do Gemini: [arte, centro do pé na arte, meia parede no chão, meia grossura, fatias]
const MUROS := {"deitada": [Vector2(247, 170), Vector2(124, 0), 23.0, 1], "empe": [Vector2(81, 311), Vector2(0, 98), 31.0, 1], "diagonal": [Vector2(215, 276), Vector2(86, 61), 25.0, 10]}
const MURO_E := 0.54


# a parede fica atravessada na frente do Jin: ele olha para o lado, ela fica em pé; olha para cima ou para baixo, ela fica deitada
func _ergue_muro(c: Vector2, d: Vector2) -> Dictionary:
	var g := absf(rad_to_deg(atan2(d.y, absf(d.x))))
	var q := "empe" if g < 22.5 else ("deitada" if g > 67.5 else "diagonal")
	var M: Array = MUROS[q]
	var vira := q == "diagonal" and d.x * d.y > 0.0
	var tx := _t("muro_" + q)
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/elem_muro.gdshader")
	mt.set_shader_parameter("desce", 1.0)
	var nos := []
	var n: int = M[3]
	var L := tx.get_width() / float(n)
	var copas := []                                      # copa que cruza a parede não corta um pedaço dela: a parede toda fica na frente
	for a in monsters.main.canopy.trees:
		var ay: float = float(a.get("sy", a.y))
		if absf(ay - c.y) < 75.0 and absf(float(a.x) - c.x) < float(a.w) * 0.5 + 130.0:
			copas.append(ay + 1.0)
	for k in n:                                          # em fatias: cada pedaço da diagonal entra na sua profundidade
		var xm: float = (k + 0.5) * L - M[0].x
		var pe := 12.0 if q == "deitada" else (94.0 if q == "empe" else clampf(xm * 0.707 * MURO_E, -61.0, 61.0) + 10.0)
		if n > 1:
			for ay in copas:
				if ay < c.y + 71.0:
					pe = maxf(pe, ay - c.y)
		var s := Sprite2D.new()
		s.texture = tx
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.material = mt
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2(k * L, 0, L, tx.get_height())
		s.position = c + Vector2(0, pe)
		s.offset = Vector2(k * L - M[0].x, -M[0].y - pe / MURO_E)
		s.scale = Vector2(-MURO_E if vira else MURO_E, MURO_E)
		Vfx.current.ysort.add_child(s)
		nos.append(s)
	var u: Vector2 = M[1] * (Vector2(-1, 1) if vira else Vector2.ONE)
	return {"nos": nos, "u": u, "esp": M[2], "mt": mt, "H": 128.0 / tx.get_height()}


func _muralha(o: Dictionary) -> void:
	var sobe := _cresce(clampf(o.t / 0.34, 0.0, 1.0)) * (1.0 - smoothstep(o.max - 0.45, o.max - 0.02, o.t))
	var mexe: bool = o.t < 0.32 or o.t > o.max - 0.45
	o.mt.set_shader_parameter("desce", o.H * maxf(0.0, 1.0 - sobe) + (randf_range(0.0, 0.008) if mexe else 0.0))
	o.mt.set_shader_parameter("ambar", 0.45 + 0.35 * sin(o.t * 3.4) + 1.6 * (1.0 - smoothstep(0.1, 1.0, o.t)))
	if mexe:
		for i in 2:
			_poeira(o.p + o.u * randf_range(-1.05, 1.05) + Vector2(0, 10), 1, 1.0, 16.0)
		if randf() < 0.4:
			_lascas(o.p + o.u * randf_range(-1.0, 1.0) + Vector2(0, 8), 1, 110.0)
	var ud: Vector2 = o.u.normalized()
	var n: Vector2 = ud.orthogonal()
	var L: float = o.u.length()
	if n.dot(o.d) < 0.0:
		n = -n
	var j: Vector2 = player.global_position - o.p          # o Jin atravessa: a parede clareia para ele não sumir
	var atras: float = (o.u.y / o.u.x * j.x if absf(o.u.x) > 1.0 else 0.0) - j.y      # quanto ele está atrás da linha da parede
	var dentro: bool = (absf(j.dot(ud)) < L + 20.0 and absf(j.dot(n)) < o.esp + 6.0) or (absf(j.x) < absf(o.u.x) and atras > 0.0 and atras < 58.0)
	o.a = move_toward(o.a, 0.55 if dentro else 1.0, 0.08)
	o.mt.set_shader_parameter("a", o.a * smoothstep(0.0, 0.08, o.t) * (1.0 - smoothstep(o.max - 0.18, o.max, o.t)))
	if o.t > o.max - 0.35:
		return
	for m in lutas.vivos(o.p, 230.0):
		var r: Vector2 = Vector2(m.x, m.y) - o.p
		var raio: float = float(Monsters.MON_T[m.t].r)
		if absf(r.dot(ud)) > L + raio * 0.5:
			continue
		var q: float = r.dot(n)
		if absf(q) < o.esp + raio * 0.7:                 # ninguém passa: a pedra empurra para o lado em que está
			var lado := 1.0 if q > -6.0 else -1.0
			var f: Vector2 = n * (lado * (o.esp + raio * 0.7) - q)
			monsters.move(m, f.x, f.y)
			if not o.bateu:
				lutas.golpeia(m, 90.0, "terra", o.p - n * 30.0 * lado, 80.0)
				_lascas(Vector2(m.x, m.y), 3, 120.0)
	if o.t > 0.12:
		o.bateu = true


func _tremor(o: Dictionary) -> void:
	if o.foi or o.t < 0.10:
		return
	o.foi = true
	_poeira(o.p, 26, 1.3, 170.0)
	_lascas(o.p, 16, 260.0)
	for m in lutas.vivos(o.p, 200.0):
		lutas.golpeia(m, o.f, "terra", o.p, 60.0)
		monsters.atordoa(m, o.s)


# Raízes que Prendem: a arte e o vídeo do Samuel (tools/arte_vulcao_raizes.py). Correm pelo chão uma atrás da outra, brotam em volta do bicho e apertam: uma parte atrás dele, outra na frente
const RAI := "res://assets/elem/raizes.webp"
var _rj := {}
func _rai() -> bool:
	if _rj.is_empty():
		_rj = JSON.parse_string(FileAccess.get_file_as_string("res://data/raizes_prendem.json"))
		ResourceLoader.load_threaded_request(RAI)
	if not _rj.has("tx"):
		if ResourceLoader.load_threaded_get_status(RAI) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		_rj["tx"] = load(RAI)
	return true


func _raiz(o: Dictionary, dt: float) -> void:
	var m = o.m
	var tem := _rai()
	if m != null and not o.pegou and not m.dead:
		o.p = Vector2(m.x, m.y)
	if not o.has("vai"):                                    # quanto demora para chegar lá
		var d: float = o.p.distance_to(o.de)
		o["vai"] = clampf(d / 640.0, 0.18, 0.55)
		o["n"] = clampi(ceili((d - 30.0) / 92.0), 0, 6)
		o["alvo0"] = o.p
		o["ja"] = 0
	while o.ja < o.n and o.t > o.vai * o.ja / float(o.n):    # terra que salta por onde a raiz passa
		var q: Vector2 = (o.de as Vector2).lerp(o.alvo0, (o.ja + 0.6) / float(o.n))
		_poeira(q, 2, 0.7, 18.0)
		_lascas(q, 1, 70.0)
		o.ja += 1
	if o.nos.is_empty() and o.t > o.vai and tem:
		for k in 2:
			var s := Sprite2D.new()
			s.texture = _rj.tx
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			s.centered = false
			s.region_enabled = true
			Vfx.current.ysort.add_child(s)
			o.nos.append(s)
		_poeira(o.p, 7, 0.9, 34.0)
		_lascas(o.p, 4, 120.0)
		lutas.som(0.4, 0.8, 320, 110)
		lutas.treme(0.10)
		if m != null and not m.dead:
			o.pegou = true
			monsters.atordoa(m, 4.0)
			lutas.golpeia(m, o.f, "terra", o.p, 0.0)
			o.fim = o.t + maxf(0.9, float(m.get("tonto", 0.0)))
	if m != null and m.dead:
		o.fim = minf(o.fim, o.t + 0.25)
	if o.pegou and not m.dead:
		o.p = Vector2(m.x, m.y)
	o.max = o.fim + 0.55
	var g := minf(0.27 + (0.0078 * float(Monsters.MON_T[m.t].r) if m != null else 0.2), 1.05)
	var ult: int = int(_rj.n) - 1
	for k in o.nos.size():
		var s: Sprite2D = o.nos[k]
		var cre := clampf((o.t - o.vai - 0.05 * k) / 0.50, 0.0, 1.0)
		cre = 1.0 - pow(1.0 - cre, 1.7)
		var volta := smoothstep(o.fim, o.fim + 0.46, o.t)
		var i := clampi(roundi(minf(cre, 1.0 - volta) * ult), 0, ult)
		var r: Array = _rj["atras" if k == 0 else "frente"][i]
		var y := -7.0 if k == 0 else 16.0                    # lugar na fila de profundidade; o desenho fica onde está
		var fica := cre * (1.0 - volta)
		var aperta := pow(maxf(0.0, sin((o.t - o.vai) * 4.2)), 3.0) * fica      # de tempos em tempos, um aperto
		var e := Vector2(g * (1.0 - 0.055 * aperta + 0.010 * sin(o.t * 5.0 + k)), g * (1.0 + 0.030 * aperta + 0.012 * sin(o.t * 3.7 + k * 2.0)))
		s.position = o.p + Vector2(0, y)
		s.region_rect = Rect2(r[0], r[1], r[2], r[3])
		s.offset = Vector2(r[4], r[5] + (6.0 - y) / e.y)
		s.scale = e
		s.skew = (0.030 * sin(o.t * 2.6 + k * 1.3) + 0.012 * sin(o.t * 7.1)) * fica * (1.0 if k == 0 else -1.0)
		s.modulate.a = smoothstep(0.0, 0.10, o.t - o.vai - 0.05 * k) * (1.0 - smoothstep(o.fim + 0.40, o.fim + 0.55, o.t))


func _areia(o: Dictionary, dt: float) -> void:
	var k := smoothstep(0.0, 0.45, o.t) * (1.0 - smoothstep(o.max - 0.5, o.max, o.t))
	o["k"] = k
	var mt: ShaderMaterial = o.nos[0].material
	mt.set_shader_parameter("t", o.t * 1.5)
	mt.set_shader_parameter("k", k)
	o.bate -= dt
	var bate: bool = o.bate <= 0.0 and o.t < o.max - 0.4
	if bate:
		o.bate = 0.6
	for m in lutas.vivos(o.p, 168.0):
		var r: Vector2 = o.p - Vector2(m.x, m.y)
		var gira: Vector2 = r.orthogonal().normalized() * 34.0
		if r.length() > 16.0:
			var f: Vector2 = (r.normalized() * 120.0 + gira) * k * dt
			monsters.move(m, f.x, f.y * 0.8)
		m.gosma = maxf(0.65, float(m.get("gosma", 0.0)) if float(m.get("gosma_ate", -1.0)) > monsters.time else 0.0)
		m.gosma_ate = monsters.time + 0.25
		if bate:
			lutas.golpeia(m, o.f, "terra", o.p, 0.0)
	if randf() < dt * 26.0 * k:                          # grãos que giram com a areia
		var a := randf() * TAU
		var q: Vector2 = o.p + Vector2(cos(a) * 150.0, sin(a) * 82.0) * randf_range(0.4, 1.0)
		_po.append({"p": q, "v": Vector2(-sin(a) * 90.0, cos(a) * 50.0 - 14.0), "t": 0.0, "m": 0.7, "r": randf_range(7, 15), "c": Color("#d9b678")})


func _punho(o: Dictionary) -> void:
	var s: Sprite2D = o.nos[0]
	var e := 0.80
	if o.t < 0.42:
		return
	var u := clampf((o.t - 0.42) / 0.20, 0.0, 1.0)
	s.visible = true
	s.region_enabled = false
	var W := s.texture.get_width()
	var H := s.texture.get_height()
	s.scale = Vector2(e, e)
	s.offset = Vector2(-W / 2.0, -H - (1.0 - u * u) * 560.0)
	if u >= 1.0 and not o.foi:
		o.foi = true
		lutas.treme(0.75)
		lutas.som(1.3, 1.5, 260, 36)
		_rompe(o.p, 0.80)
		_poeira(o.p, 22, 1.4, 90.0)
		_lascas(o.p, 18, 300.0)
		for m in lutas.vivos(o.p, 112.0):
			lutas.golpeia(m, o.f, "terra", o.p, 190.0)
	if u >= 1.0:                                          # fica cravado, com um tranco, e afunda
		var v: float = o.t - 0.62
		var some := smoothstep(0.55, 1.05, v)
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, W, maxf(1.0, H * (1.0 - some)))
		s.offset = Vector2(-W / 2.0 + (randf_range(-3, 3) if some > 0.0 or v < 0.14 else 0.0), -H * (1.0 - some))
		s.scale = Vector2(e * (1.0 + 0.10 * exp(-v * 16.0)), e * (1.0 - 0.10 * exp(-v * 16.0)))
		if some > 0.0 and some < 1.0:
			_poeira(o.p + Vector2(0, 14), 1, 1.0, 60.0)


func _avalanche(o: Dictionary, dt: float) -> void:
	for i in o.nos.size():
		var x: Dictionary = o.pd[i]
		var s: Sprite2D = o.nos[i]
		x.t += dt
		if x.t < 0.0:
			continue
		var some := smoothstep(1.15, 1.42, x.t)
		s.visible = some < 1.0
		if some >= 1.0:
			continue
		var anda: float = -90.0 + x.v * x.t
		var p: Vector2 = o.p + o.d * Vector2(1.0, 0.84) * anda + o.d.orthogonal() * Vector2(1.0, 0.75) * (x.l + 10.0 * sin(x.t * 5.0 + x.f))
		var z: float = absf(sin(x.t * 6.2 + x.f)) * x.h * (1.0 - 0.45 * x.t)
		x.a += dt * x.v / maxf(8.0, x.r) * 0.55 * (1.0 if o.d.x >= 0.0 else -1.0)
		s.position = p
		s.rotation = x.a
		s.scale = Vector2(x.g, x.g) * smoothstep(0.0, 0.10, x.t)
		s.offset = (Vector2(0, -(z + x.r * 0.85)) / x.g).rotated(-x.a)
		s.modulate.a = 1.0 - some
		x["p"] = p
		x["z"] = z
		if randf() < dt * 13.0:
			_poeira(p, 1, 0.9, 10.0)
		if z < 5.0 and randf() < dt * 20.0:
			_lascas(p, 1, 90.0)
			lutas.treme(0.10)
		for m in lutas.vivos(p, x.r * 0.9):
			var l: float = o.ja.get(m.id, -9.0)
			if t - l > 0.28:
				lutas.golpeia(m, o.f * (1.0 if l < 0.0 else 0.35), "terra", p - o.d * 40.0, 130.0)
				o.ja[m.id] = t
				_poeira(Vector2(m.x, m.y - 14), 3, 0.8, 12.0)
				lutas.som(0.2, 0.8, 300, 70)


# ---------------------------------------------------------------- desenho
func _draw() -> void:
	for x in _po:
		var u: float = x.t / x.m
		var r: float = x.r * (0.6 + 0.9 * u)
		draw_texture_rect(_bpo, Rect2(x.p - Vector2(r, r * 0.8), Vector2(r * 2.0, r * 1.6)), false, Color(x.c, 0.55 * sin(minf(1.0, u * 1.0 + 0.12) * PI)))
	for x in _pe:
		var tx := _t(x.x)
		draw_set_transform(x.p - Vector2(0, x.z), x.a, Vector2(x.e, x.e))
		draw_texture(tx, -tx.get_size() / 2.0, Color(1, 1, 1, 1.0 - smoothstep(x.m - 0.25, x.m, x.t)))
	draw_set_transform(Vector2.ZERO)


func _lz(n: Node2D, p: Vector2, r: float, a: float, y := 1.0) -> void:
	n.draw_texture_rect(brilho, Rect2(p - Vector2(r, r * y), Vector2(r, r * y) * 2.0), false, Color(1, 1, 1, clampf(a, 0.0, 1.0)))


func _alfa(o: Dictionary) -> float:
	return smoothstep(0.0, 0.12, o.t) * (1.0 - smoothstep(o.max - 0.7, o.max, o.t))


func _desenha_luz() -> void:
	for o in _ob:
		if o.q == "tremor":                               # fachos de âmbar que saem das rachaduras
			var a := (1.0 - smoothstep(0.15, 1.1, o.t)) * smoothstep(0.0, 0.10, o.t)
			_lz(_luz, o.p - Vector2(0, 22) * o.g, 120.0 * o.g, 0.34 * a, 0.9)
			for i in 6:
				var x: float = (i - 2.5) * 40.0 * o.g
				var h: float = (90.0 + 50.0 * sin(i * 2.4 + t * 8.0)) * o.g * a
				var b: Vector2 = o.p + Vector2(x, 6 + (i % 2) * 14)
				_luz.draw_texture_rect(brilho, Rect2(b - Vector2(13.0 * o.g, h), Vector2(26.0 * o.g, h * 1.5)), false, Color(1, 1, 1, 0.62 * a))
		elif o.q == "punho" and o.t > 0.42 and o.t < 1.2:
			_lz(_luz, o.p - Vector2(0, 90 + 560.0 * (1.0 - pow(clampf((o.t - 0.42) / 0.20, 0.0, 1.0), 2.0))), 100.0, 0.12)


func _desenha_chao() -> void:
	for o in _ob:
		match o.q:
			"tremor":
				var tx := _t("chao")
				var e: float = 0.80 * o.g * (0.35 + 0.65 * smoothstep(0.0, 0.22, o.t))
				_chao.draw_set_transform(o.p + Vector2(0, 6), 0.0, Vector2(e, e * 0.70))
				_chao.draw_texture(tx, -tx.get_size() * Vector2(0.5, 0.52), Color(1, 1, 1, _alfa(o)))
			"punho":                                         # a sombra cresce antes da queda
				if o.t < 0.62:
					for i in 4:
						_chao.draw_set_transform(o.p + Vector2(0, 8), 0.0, Vector2(1.0, 0.45))
						_chao.draw_circle(Vector2.ZERO, (30.0 + 85.0 * o.t / 0.62) * (1.0 - i * 0.16), Color(0.03, 0.02, 0.0, 0.16), true, -1.0, true)
			"avalanche":
				for x in o.pd:
					if x.has("p") and x.t < 1.4:
						_chao.draw_set_transform(x.p, 0.0, Vector2(1.0, 0.42))
						_chao.draw_circle(Vector2.ZERO, x.r * (1.0 - 0.005 * x.z), Color(0, 0, 0, 0.30 * (1.0 - smoothstep(1.15, 1.4, x.t))), true, -1.0, true)
			"muralha":                                      # sombra curta em volta do pé
				for i in 9:
					_chao.draw_set_transform(o.p + o.u * (i / 4.0 - 1.0) + Vector2(5, 6), 0.0, Vector2(1.0, 0.55))
					_chao.draw_circle(Vector2.ZERO, o.esp + 16.0, Color(0, 0, 0, 0.09 * _alfa(o)), true, -1.0, true)
			"raiz": _rasteja(o)
	_chao.draw_set_transform(Vector2.ZERO)


func _rasteja(o: Dictionary) -> void:                       # as raízes correm pelo chão, do Jin até o alvo: cada uma nasce da ponta da anterior
	if int(o.get("n", 0)) == 0 or not _rj.has("tx"):
		return
	var v: Vector2 = o.alvo0 - o.de
	var ult: int = int(_rj.n) - 1
	var u := v.normalized()
	var some := smoothstep(o.fim, o.fim + 0.40, o.t)
	for i in int(o.n):
		var cre := clampf((o.t - o.vai * i / float(o.n)) / 0.42, 0.0, 1.0)
		if cre <= 0.0:
			break
		cre = 1.0 - pow(1.0 - cre, 1.6)
		var lado := 1.0 if (i + int(o.s)) % 2 == 0 else -1.0
		var k := clampi(roundi(minf(cre, 1.0 - some) * ult), 0, ult)
		var r: Array = _rj.chao[k]
		var q: Vector2 = o.de + v * (i / float(o.n)) + u.orthogonal() * lado * 7.0
		var e := 0.42 + 0.05 * sin(i * 2.3 + float(int(o.s) % 10))
		_chao.draw_set_transform(q, u.angle() + lado * 0.10 + 0.012 * sin(o.t * 3.0 + i), Vector2(e, e * lado))
		_chao.draw_texture_rect_region(_rj.tx, Rect2(r[4] + 3.0, r[5] + 7.0, r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]), Color(0, 0, 0, 0.30 * (1.0 - some)))      # sombra
		_chao.draw_texture_rect_region(_rj.tx, Rect2(r[4], r[5], r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]), Color(1, 1, 1, 1.0 - smoothstep(0.8, 1.0, some)))
	_chao.draw_set_transform(Vector2.ZERO)

func _desenha_brasa() -> void:
	for o in _ob:
		match o.q:
			"tremor": _lz(_brasa, o.p, 210.0 * o.g, _alfa(o) * (0.42 + 0.10 * sin(t * 13.0)), 0.55)
			"estacas":
				for s in o.nos:
					var v: float = o.t - float(s.get_meta("t"))
					_lz(_brasa, s.position, 62.0, 0.75 * (1.0 - smoothstep(0.1, 0.9, v)), 0.5)


func luzes() -> Array:
	var l := []
	for o in _ob:
		match o.q:
			"tremor": l.append([o.p - Vector2(0, 20), 230.0 * o.g, 0.7 * _alfa(o)])
			"estacas":
				if not o.nos.is_empty():
					l.append([o.nos[-1].position - Vector2(0, 30), 150.0, 0.55 * (1.0 - smoothstep(0.6, 1.2, o.t))])
			"punho": l.append([o.p - Vector2(0, 60), 190.0, 0.45 * _alfa(o)])
			"areia": l.append([o.p, 180.0, 0.22 * float(o.get("k", 0.0))])
			"raiz": l.append([o.p - Vector2(0, 24), 90.0, 0.25 * _alfa(o)])
	return l.slice(0, 8)
