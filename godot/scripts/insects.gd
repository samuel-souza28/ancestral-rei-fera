class_name Insects
extends Node
# Insetos da v508 (addInsectItems/drawInsect): abelhas, borboletas, libélulas, vaga-lumes (só à noite),
# besouros de diamante nas raízes das árvores de âmbar e abelhas-íris que cruzam o mapa.
# Lista e posições fixas exportadas da v508 (data/insects.json). Relógio = relógio de parede;
# besouros usam o relógio das copas (foliage_clock), como na v508.
const MAP_W := 7835.0
const MAP_H := 4600.0
const DIURNAL_REST_NIGHTNESS := 0.18
const BUTTERFLY_CRUISE_ALT := 56.0
const Asa := preload("res://scripts/asa.gd")
const SHEETS := {"beetle": "insectDiamond", "bee": "insectBee", "iris": "insectIris", "dragonfly": "insectDragonfly", "firefly": "insectFirefly", "butterfly": "insectButterfly"}

var ysort: Node2D
var player: Node2D
var solar: Solar
var glow_layer: Node2D        # vaga-lumes: luzes por cima da atmosfera
var view := Rect2()
var foliage_clock := 0.0
var list: Array = []
var _defs := {}
var _anchors: Array = []
var _amber: Array = []
var _tex := {}
var _pool: Array = []          # {node, spr, blob}
var _blob_tex: Texture2D
var _glow_tex: Texture2D
var _glows: Array = []
static var calma := 1.0         # com a rede e sem correr, os bichos deixam chegar perto (scripts/captura.gd)
var shown := 0                 # insetos desenhados na tela (sceneQueue kind 5 da v508)
var _t0 := Time.get_ticks_msec()


func _ready() -> void:
	var f := FileAccess.open("res://data/insects.json", FileAccess.READ)
	var j: Dictionary = JSON.parse_string(f.get_as_text())
	list = j.list
	_defs = j.defs
	_anchors = j.anchors
	_amber = j.amber
	for k in SHEETS:
		_tex[k] = load("res://assets/insects/%s.png" % SHEETS[k])
	_blob_tex = _radial(48, [[0.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.9)], [0.6, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.45)], [1.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.0)]])
	_glow_tex = _radial(32, [[0.0, Color(1, 250 / 255.0, 210 / 255.0, 0.62)], [0.2, Color(1, 235 / 255.0, 152 / 255.0, 0.44)], [0.48, Color(1, 214 / 255.0, 104 / 255.0, 0.22)], [0.76, Color(239 / 255.0, 183 / 255.0, 68 / 255.0, 0.08)], [1.0, Color(230 / 255.0, 174 / 255.0, 60 / 255.0, 0.0)]])


static func _radial(size: int, stops: Array) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r := size / 2.0
	for y in size:
		for x in size:
			var d := clampf(Vector2(x + 0.5 - r, y + 0.5 - r).length() / r, 0.0, 1.0)
			var c: Color = stops[-1][1]
			for i in range(stops.size() - 1):
				if d <= stops[i + 1][0]:
					c = (stops[i][1] as Color).lerp(stops[i + 1][1], (d - stops[i][0]) / (stops[i + 1][0] - stops[i][0]))
					break
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func hash01(x: int, y: int, seed: int) -> float:
	# expandedHash01 da v508 (Math.imul com estouro de 32 bits)
	var n := _imul(x + 1, 374761393) ^ _imul(y + 1, 668265263) ^ _imul(seed, 1442695041)
	n = _imul(n ^ (n >> 13), 1274126177)
	return float((n ^ (n >> 16)) & 0xFFFFFFFF) / 4294967295.0


static func _imul(a: int, b: int) -> int:
	return ((a & 0xFFFFFFFF) * (b & 0xFFFFFFFF)) & 0xFFFFFFFF


static func _herm(a: float, b: float, p: float, d: float, va: float, vb: float) -> float:
	var p2 := p * p
	var p3 := p2 * p
	return (2 * p3 - 3 * p2 + 1) * a + (p3 - 2 * p2 + p) * va * d + (-2 * p3 + 3 * p2) * b + (p3 - p2) * vb * d


static func _herm_v(a: float, b: float, p: float, d: float, va: float, vb: float) -> float:
	var p2 := p * p
	return ((6 * p2 - 6 * p) * a + (-6 * p2 + 6 * p) * b) / d + (3 * p2 - 4 * p + 1) * va + (3 * p2 - 2 * p) * vb


static func _facing(ins: Dictionary, heading: float, deadband: float) -> int:
	var target := ((int(round(heading / (PI / 4.0))) % 8) + 8) % 8
	if not ins.has("vdir"):
		ins.vdir = target
		return target
	var center: float = ins.vdir * PI / 4.0
	var diff := atan2(sin(heading - center), cos(heading - center))
	if absf(diff) > PI / 8.0 + deadband:
		ins.vdir = target
	return ins.vdir


static func _orbit(ins: Dictionary, t: float) -> Dictionary:
	var omega := TAU / 10.0
	var phase: float = ins.phase
	var angle := omega * t + phase
	var v: int = ins.variant
	var rx := 48.0 + (7.0 if v else 0.0)
	var ry := 22.0 + (4.0 if v else 0.0)
	var rot := phase * 0.22
	var x := rx * (cos(angle) - cos(phase))
	var y := ry * (sin(angle) - sin(phase))
	var vx := -rx * omega * sin(angle)
	var vy := ry * omega * cos(angle)
	var cr := cos(rot)
	var sr := sin(rot)
	return {"x": ins.homeX + x * cr - y * sr, "y": ins.homeY + x * sr + y * cr, "vx": vx * cr - vy * sr, "vy": vx * sr + vy * cr}


func _scare(e: Dictionary, clock: float, x: float, y: float, R: float, dist: float, lift: float, cool: float) -> Dictionary:
	var dx := x - player.global_position.x
	var dy := y - player.global_position.y
	if not e.has("scare_at") or clock - e.scare_at > cool:
		if dx * dx + dy * dy < R * R:
			var L := maxf(0.000001, Vector2(dx, dy).length())
			e.sdx = dx / L
			e.sdy = dy / L
			e.scare_at = clock
	if not e.has("scare_at"):
		return {"x": 0.0, "y": 0.0, "lift": 0.0, "t": -1.0, "k": 0.0}
	var t: float = clock - e.scare_at
	if t < 0 or t > 4.2:
		return {"x": 0.0, "y": 0.0, "lift": 0.0, "t": t, "k": 0.0}
	var k := _sst(0, 1, t) * (1.0 - _sst(2.2, 4.2, t))
	return {"x": e.sdx * dist * k, "y": e.sdy * dist * k * 0.6, "lift": lift * k, "t": t, "k": k}


static func _sst(a: float, b: float, v: float) -> float:
	var q := clampf((v - a) / (b - a), 0.0, 1.0)
	return q * q * (3 - 2 * q)


func _flight_arc(ins: Dictionary, clock: float, base: Dictionary, px: float, py: float) -> Dictionary:
	var state = ins.get("evade")
	var point: Dictionary = _eval_arc(state, clock) if state else {"x": base.x, "y": base.y, "vx": base.vx, "vy": base.vy, "altitude": 34.0, "progress": 0.0}
	var distance := Vector2(point.x - px, point.y - py).length()
	var threat := distance < 154.0 * calma
	var near := distance < 196.0 * calma
	if state and near:
		state.lastThreat = clock
	if state and state.mode == "return" and threat:
		state = _make_away(ins, point, clock, px, py)
		ins.evade = state
		point = _eval_arc(state, clock)
	elif not state and threat:
		state = _make_away(ins, point, clock, px, py)
		ins.evade = state
		point = _eval_arc(state, clock)
	elif state and state.mode == "away" and point.progress >= 1.0:
		state.mode = "hover"
		state.x0 = state.x1
		state.y0 = state.y1
		state.vx0 = 0.0; state.vy0 = 0.0; state.vx1 = 0.0; state.vy1 = 0.0
		state.alt0 = 94.0; state.alt1 = 94.0
		state.start = clock
		state.duration = 0.0
		state.lastThreat = clock if near else state.lastThreat
		point = {"x": state.x1, "y": state.y1, "vx": 0.0, "vy": 0.0, "altitude": 94.0, "progress": 1.0}
	elif state and state.mode == "hover":
		if threat and clock - state.start > 1.05:
			state = _make_away(ins, point, clock, px, py)
			ins.evade = state
			point = _eval_arc(state, clock)
		elif not near and clock - state.lastThreat > 0.48:
			var dur := 1.15
			state = {"mode": "return", "start": clock, "duration": dur, "x0": point.x, "y0": point.y,
				"x1": base.x + base.vx * dur, "y1": base.y + base.vy * dur, "vx0": point.vx, "vy0": point.vy,
				"vx1": base.vx, "vy1": base.vy, "alt0": point.altitude, "alt1": 34.0, "lastThreat": clock}
			ins.evade = state
			point = _eval_arc(state, clock)
	if state and state.mode == "return" and point.progress >= 1.0:
		ins.erase("evade")
		point = {"x": base.x, "y": base.y, "vx": base.vx, "vy": base.vy, "altitude": 34.0, "progress": 1.0}
	return point


static func _eval_arc(s: Dictionary, clock: float) -> Dictionary:
	var d := maxf(0.001, float(s.duration))
	var p := clampf((clock - s.start) / d, 0.0, 1.0)
	return {"x": _herm(s.x0, s.x1, p, d, s.vx0, s.vx1), "y": _herm(s.y0, s.y1, p, d, s.vy0, s.vy1),
		"vx": _herm_v(s.x0, s.x1, p, d, s.vx0, s.vx1), "vy": _herm_v(s.y0, s.y1, p, d, s.vy0, s.vy1),
		"altitude": _herm(s.alt0, s.alt1, p, d, 0, 0), "progress": p}


static func _make_away(ins: Dictionary, from: Dictionary, now: float, px: float, py: float) -> Dictionary:
	var dx: float = from.x - px
	var dy: float = from.y - py
	var distance := maxf(1.0, Vector2(dx, dy).length())
	var ax := dx / distance
	var ay := dy / distance
	var side := 1.0 if sin(float(ins.phase)) >= 0.0 else -1.0
	var lx := -ay * side
	var ly := ax * side
	return {"mode": "away", "start": now, "duration": 1.05, "x0": from.x, "y0": from.y,
		"x1": from.x + ax * 82 + lx * 30, "y1": from.y + ay * 48 + ly * 18, "vx0": from.vx, "vy0": from.vy,
		"vx1": ax * 23 + lx * 8, "vy1": ay * 18 + ly * 7, "alt0": from.altitude, "alt1": 94.0, "lastThreat": now}


func _iris_route(ins: Dictionary, k: int) -> Dictionary:
	var sd: int = int(ins.seed) if int(ins.seed) != 0 else 1
	var h := hash01(k * 7 + 3, int(ins.variant), sd)
	var h2 := hash01(k * 13 + 5, int(ins.variant), sd + 11)
	if posmod(k, 3) == 2 and not _amber.is_empty():
		var t: Dictionary = _amber[int(floor(h * _amber.size())) % _amber.size()]
		return {"x": t.x + (h2 - 0.5) * t.w * 0.5, "y": t.y - t.h * 0.62, "nectar": true}
	return {"x": 200 + h * (MAP_W - 400), "y": 200 + h2 * (MAP_H - 400), "nectar": false}


func _iris_pos(ins: Dictionary, tt: float, clock: float) -> Vector2:
	var kk := int(floor(tt))
	var ff := tt - kk
	var a := _iris_route(ins, kk)
	var b := _iris_route(ins, kk + 1)
	var e := ff * ff * (3 - 2 * ff)
	var x: float = a.x + (b.x - a.x) * e
	var y: float = a.y + (b.y - a.y) * e
	if b.nectar:
		var hov := clampf((ff - 0.6) / 0.4, 0.0, 1.0)
		var ang: float = clock * 2.2 + ins.phase
		x += cos(ang) * 14 * hov
		y += sin(ang) * 8 * hov
	return Vector2(x, y)


func _iris_pose(ins: Dictionary, clock: float) -> Dictionary:
	var t: float = clock / 9.0 + ins.phase * 3.0
	var p := _iris_pos(ins, t, clock)
	var p2 := _iris_pos(ins, t + 0.01, clock)
	var p1 := _iris_pos(ins, t - 0.01, clock)
	return {"x": p.x, "y": p.y, "vx": p2.x - p1.x, "vy": p2.y - p1.y}


static func _beetle_pose(ins: Dictionary, clock: float):
	var paths: Array = ins.get("paths", [])
	if paths.is_empty():
		return null
	var ph: float = ins.phase / TAU
	var P: Dictionary = paths[int(floor(ph * paths.size())) % paths.size()]
	var s := fmod(clock * 0.09 + ph, 2.0)
	var tri := s if s < 1.0 else 2.0 - s
	var dir := 1.0 if s < 1.0 else -1.0
	var p := 0.5 - 0.5 * cos(PI * tri)
	var at := func(t: float) -> Vector2:
		return Vector2((1 - t) * (1 - t) * P.a[0] + 2 * (1 - t) * t * P.c[0] + t * t * P.b[0], (1 - t) * (1 - t) * P.a[1] + 2 * (1 - t) * t * P.c[1] + t * t * P.b[1])
	var q: Vector2 = at.call(p)
	var q2: Vector2 = at.call(minf(1.0, p + 0.01))
	var q1: Vector2 = at.call(maxf(0.0, p - 0.01))
	var vx := (q2.x - q1.x) * dir
	var vy := (q2.y - q1.y) * dir
	return {"x": q.x, "y": q.y, "vx": vx, "vy": vy, "walking": Vector2(vx, vy).length() > 0.02}


func _node(i: int) -> Dictionary:
	while _pool.size() <= i:
		var node := Node2D.new()
		var blob := Sprite2D.new()
		blob.texture = _blob_tex
		blob.centered = false
		blob.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		node.add_child(blob)
		var spr := Sprite2D.new()
		spr.region_enabled = true
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		node.add_child(spr)
		var asa := Node2D.new()                    # borboleta e libélula (scripts/asa.gd)
		asa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		asa.draw.connect(_draw_asa.bind(asa))
		node.add_child(asa)
		ysort.add_child(node)
		_pool.append({"node": node, "spr": spr, "blob": blob, "asa": asa})
	return _pool[i]


func _draw_asa(c: Node2D) -> void:
	if c.has_meta("a"):
		var a: Array = c.get_meta("a")
		Asa.desenha(c, a[0], _tex[a[0]], a[1], a[2], a[3], a[4], a[5])


func update(v: Rect2) -> void:
	view = v
	if player == null:
		return
	var clock := (Time.get_ticks_msec() - _t0) * 0.001
	var s: Dictionary = solar.state if solar else {}
	var nightness: float = s.get("nightness", 0.0)
	var daylight: float = s.get("daylight", 1.0)
	var night := nightness >= DIURNAL_REST_NIGHTNESS
	var px := player.global_position.x
	var py := player.global_position.y
	var vr := Vector2(view.size.x * 0.5, view.size.y * 0.5).length() + 48.0
	var vr2 := vr * vr
	var used := 0
	var thin := NightThin.on(solar)
	_glows.clear()
	for ins in list:
		var sp: String = ins.species
		if ins.has("pego"):                          # capturado: volta a nascer minutos depois
			if clock < ins.pego:
				continue
			ins.erase("pego")
		if sp == "iris":
			var q0 := _iris_pose(ins, clock)
			ins.homeX = q0.x
			ins.homeY = q0.y
		var ax: float = ins.tree.x if ins.has("tree") else ins.homeX
		var ay: float = ins.tree.y if ins.has("tree") else ins.homeY
		var margin := 260.0 if sp == "butterfly" else (120.0 if ins.has("tree") else 32.0)
		if (ax - px) * (ax - px) + (ay - py) * (ay - py) > (vr + margin) * (vr + margin):
			continue
		var def: Dictionary = _defs[sp]
		var flight: bool = def.flight
		if sp == "firefly" and nightness < 0.13:
			continue
		if night and (sp == "butterfly" or sp == "dragonfly" or sp == "bee"):
			continue
		if not night and (sp == "beetle" or sp == "iris"):
			continue
		var x := 0.0
		var y := 0.0
		var sort_y := 0.0
		var ground_y := 0.0
		var render_y := 0.0
		var direction := 0
		var frame := 0
		if sp == "beetle" and ins.has("tree"):
			var bp = _beetle_pose(ins, foliage_clock)
			if bp == null:
				continue
			x = bp.x
			y = bp.y
			direction = _facing(ins, atan2(bp.vx, -bp.vy), 0.20)
			sort_y = float(ins.tree.get("sy", ins.tree.y)) + 1.0
			ground_y = y + def.h * 0.5
			render_y = y
			frame = (int(floor((foliage_clock + ins.phase / TAU) * 3.2)) % int(def.frames)) if bp.walking else 0
		elif sp == "iris":
			var q := _iris_pose(ins, clock)
			x = q.x
			y = q.y
			direction = _facing(ins, atan2(q.vx, -q.vy), 0.2)
			sort_y = y + 6
			ground_y = y + def.h * 0.5
			render_y = y
			frame = int(floor(clock * def.fps + ins.phase)) % int(def.frames)
		elif sp == "butterfly":
			var cycle := fposmod(clock + ins.phase / TAU * 20.0, 20.0)
			var point := _orbit(ins, cycle)
			var altitude := BUTTERFLY_CRUISE_ALT
			var perched := false
			var vdir: int = ins.get("vdir", 0)
			if ins.has("flower"):
				var tg: Dictionary = ins.flower
				var lx: float = tg.x
				var ly: float = tg.y - 24.0 * float(tg.get("scale", 1.0))
				if cycle >= 10 and cycle < 13:
					var p := (cycle - 10) / 3.0
					var st := _orbit(ins, 10)
					x = _herm(st.x, lx, p, 3, st.vx, 0)
					y = _herm(st.y, ly, p, 3, st.vy, 0)
					var vx := _herm_v(st.x, lx, p, 3, st.vx, 0)
					var vy := _herm_v(st.y, ly, p, 3, st.vy, 0)
					direction = _facing(ins, atan2(vx, -vy), 0.34) if Vector2(vx, vy).length() > 0.08 else vdir
					altitude = BUTTERFLY_CRUISE_ALT * (1.0 - _sst(0, 1, p))
				elif cycle >= 13 and cycle < 17:
					x = lx
					y = ly
					altitude = 0.0
					perched = true
					direction = vdir
				elif cycle >= 17 and cycle < 20:
					var p := (cycle - 17) / 3.0
					var en := _orbit(ins, 20)
					x = _herm(lx, en.x, p, 3, 0, en.vx)
					y = _herm(ly, en.y, p, 3, 0, en.vy)
					var vx := _herm_v(lx, en.x, p, 3, 0, en.vx)
					var vy := _herm_v(ly, en.y, p, 3, 0, en.vy)
					direction = _facing(ins, atan2(vx, -vy), 0.34) if Vector2(vx, vy).length() > 0.08 else vdir
					altitude = BUTTERFLY_CRUISE_ALT * _sst(0, 1, p)
				else:
					x = point.x
					y = point.y
					direction = _facing(ins, atan2(point.vx, -point.vy), 0.34) if Vector2(point.vx, point.vy).length() > 0.08 else vdir
			else:
				x = point.x
				y = point.y
				direction = _facing(ins, atan2(point.vx, -point.vy), 0.34) if Vector2(point.vx, point.vy).length() > 0.08 else vdir
			var sc := _scare(ins, clock, x, y, 80.0 * calma, 46, 14, 4.5)
			if sc.t >= 0:
				x += sc.x
				y += sc.y
				altitude += sc.lift
				if sc.k > 0.12:
					perched = false
					var hx: float = sc.x if sc.x != 0.0 else ins.sdx
					var hy: float = sc.y if sc.y != 0.0 else ins.sdy
					direction = _facing(ins, atan2(hx, -hy), 0.34)
			render_y = y - altitude
			ground_y = y + def.h * 0.5
			sort_y = y
			ins.perched = perched
		else:
			var drift: float = clock * 0.38 + ins.phase
			var amplitude := 3.0 if sp == "beetle" else 18.0
			var vph: float = (clock * 0.71 + ins.phase * 1.7) if flight else (clock * 0.73 + ins.phase)
			x = ins.homeX + sin(drift) * amplitude
			y = ins.homeY + sin(vph) * (3.0 if flight else 1.2)
			var vx := cos(drift) * amplitude * 0.38
			var vy := cos(vph) * ((3.0 * 0.71) if flight else (1.2 * 0.73))
			sort_y = ins.homeY
			ground_y = ins.homeY + def.h * 0.5
			render_y = y - (32.0 if flight else 0.0)
			if sp == "dragonfly" or sp == "firefly":
				var fl := _flight_arc(ins, clock, {"x": x, "y": y, "vx": vx, "vy": vy}, px, py)
				x = fl.x
				y = fl.y
				vx = fl.vx
				vy = fl.vy
				direction = _facing(ins, atan2(vx, -vy), 0.28)
				render_y = y - fl.altitude
			else:
				direction = _facing(ins, atan2(vx, -vy), 0.18)
			frame = int(floor((clock + ins.phase / TAU) * def.fps)) % int(def.frames)
		if ins.has("preso"):                         # na mira da rede: paira quase parado; solto, volta ao voo aos poucos
			var pr: Dictionary = ins.preso
			var pk: float = pr.k * pr.k * (3.0 - 2.0 * pr.k)
			var ff := Vector2(sin(clock * 2.3 + ins.phase), sin(clock * 3.1 + ins.phase * 2.0)) * 5.0
			var alt := y - render_y
			x = lerpf(x, pr.x + ff.x, pk)
			y = lerpf(y, pr.y + ff.y * 0.4, pk)
			render_y = y - lerpf(alt, pr.alt, pk) + ff.y * 0.6 * pk
			sort_y = y
			if ins.has("perched") and pr.alt > 8.0:
				ins.perched = false
		# a cabeça vai na frente: o lado sai do que se vê na tela (conta também a subida, a descida e a volta depois do susto)
		if sp != "beetle":
			var ve: Vector2 = Asa.rumo(ins, x, render_y, clock)
			if ve.length() > 4.0:
				direction = _facing(ins, atan2(ve.x, -ve.y), 0.2)
				var alvo := atan2(ve.x, -ve.y)
				ins.ang = lerp_angle(float(ins.get("ang", alvo)), alvo, 1.0 - exp(-minf(0.1, clock - float(ins.get("ang_t", clock - 0.1))) * 9.0))
			elif ins.has("ang"):
				direction = int(ins.get("vdir", direction))
			else:
				ins.ang = direction * PI / 4.0
			ins.ang_t = clock
		if (x - px) * (x - px) + (y - py) * (y - py) > vr2:
			continue
		ins.tela = Vector2(x, render_y)              # onde aparece na tela (bichotest.gd)
		ins.tela_t = clock
		ins.chao = y
		var dw: float = def.w
		var dh: float = def.h
		if x + dw < view.position.x - 8 or x - dw > view.end.x + 8 or render_y + dh < view.position.y - 8 or render_y - dh > view.end.y + 8:
			continue
		var row: int = int(ins.variant) if sp == "butterfly" else direction
		var flip_y := (sp == "firefly" or sp == "bee") and direction == 4      # descendo: visto de cima, com a cabeça para baixo
		if flip_y:
			row = 0
		if thin and not NightThin.keep(ins):
			continue
		var e := _node(used)
		used += 1
		var node: Node2D = e.node
		node.visible = true
		node.position = Vector2(x, sort_y)
		var spr: Sprite2D = e.spr
		spr.texture = _tex[sp]
		var cw: float = def.cw
		var ch: float = def.ch
		var sx: float = frame * cw
		var fx := false
		var fy := flip_y
		var asa: Node2D = e.asa
		asa.visible = Asa.TIPOS.has(sp)
		spr.visible = not asa.visible
		if asa.visible:
			var tb: float = clock + ins.phase / TAU * 7.0
			var fi := 0.0
			var sobe := 0.0
			var rumo_a: float = ins.ang
			if sp == "dragonfly":
				fi = 0.10 + 0.42 * sin(tb * TAU * 9.0)
			elif ins.perched:                          # pousada: de perfil, abre e fecha as asas devagar
				var lado := PI / 2.0 if sin(rumo_a) >= 0.0 else -PI / 2.0
				ins.ang = lerp_angle(rumo_a, lado, 0.06)
				rumo_a = ins.ang
				fi = 1.02 + 0.36 * sin(tb * 1.7)
			else:                                      # voo de borboleta: batidas e um breve planar
				var plana := smoothstep(0.55, 0.95, sin(tb * 1.1)) * 0.75
				var bat := sin(tb * TAU * 3.6)
				fi = lerpf(0.42 + 0.86 * bat, 0.30, plana)
				sobe = -1.7 * cos(tb * TAU * 3.6) * (1.0 - plana)
			asa.set_meta("a", [sp, int(ins.variant) if sp == "butterfly" else 0, Vector2(x, render_y + sobe) - node.position, rumo_a, fi, dw * 1.08 / cw])
			asa.queue_redraw()
		spr.region_rect = Rect2(sx, row * ch, cw, ch)
		spr.centered = false
		spr.flip_h = fx
		spr.flip_v = fy
		spr.scale = Vector2(dw / cw, dh / ch)
		var left := roundf(x - dw / 2.0)
		var top := roundf(render_y - dh / 2.0)
		spr.position = Vector2(left, top) - node.position
		# sombra redonda no chão de dia (shadowBlob)
		var blob: Sprite2D = e.blob
		var sa: float = float(s.get("shadowOpacity", 0.0)) * (0.5 if flight else 0.45)
		blob.visible = daylight > 0.02 and sa > 0.01 and Solar.lighting
		if blob.visible:
			var rx := dw * 0.35
			var ry := dw * 0.1
			var gy := roundf(ground_y)
			blob.position = Vector2(roundf(x - rx), roundf(gy - ry)) - node.position
			blob.scale = Vector2(roundf(rx * 2) / 48.0, maxf(1.0, roundf(ry * 2)) / 48.0)
			blob.modulate.a = minf(1.0, sa)
		if sp == "firefly" and nightness > 0.10:
			var fr2 := posmod(frame, 3)
			var rw := posmod(row, 8)
			var an: Array = _anchors[rw][fr2]
			var ay0: float = an[1]
			var ayy: float = ch - ay0 if flip_y else ay0
			var pulse := 0.5 + 0.5 * (0.5 + 0.5 * sin(clock * 2.1 + ins.phase))
			_glows.append([left + (float(an[0]) / cw) * dw, top + (ayy / ch) * dh, pulse, nightness])
	shown = used
	for i in range(used, _pool.size()):
		_pool[i].node.visible = false
	if glow_layer:
		glow_layer.set_meta("glows", _glows)
		glow_layer.queue_redraw()


func firefly_lights() -> int:
	return _glows.size()


func draw_glows(c: CanvasItem) -> void:
	# drawFireflyLightGlows: brilho redondo (tela) sobre o bulbo de cada vaga-lume
	for g in _glows:
		var size: float = 15.0 + 5.0 * g[2]
		c.draw_texture_rect(_glow_tex, Rect2(g[0] - size / 2.0, g[1] - size / 2.0, size, size), false, Color(1, 1, 1, (0.28 + 0.22 * g[2]) * g[3]))
