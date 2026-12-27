class_name Ducks
extends Node
# Patos da v508 (WATER_DUCKS, duckAnimationPose, drawWaterDuck): nadam no rio seguindo o centro dele,
# de vez em quando saem para a margem, andam, voam um pouco e voltam para a água. Somem à noite.
# Os quadros (recoloridos e meio submersos) foram gerados pela v508 e exportados num atlas.
const MAP_W := 7835.0
const MAP_H := 4600.0
const DIURNAL_REST_NIGHTNESS := 0.18
const WALK := [0, 1, 2, 3]
const STAND := 4
const WALK_RATE := 7.2
const LAND_SPEED := 30.0
const DUCK_LOG_CLEAR := 26.0

var ysort: Node2D
var player: Node2D
var river: River
var solar: Solar
var trees: Array = []
var ripples: WaterRipples
var view := Rect2()
var ducks: Array = []
var spots := PackedVector2Array()   # onde cada pato está agora (v510 starHiddenAt: estrela não aparece em cima de pato)
var _frames := {}             # "pal,act,dir,frame" -> [ax, ay, w, h, anchorX, anchorY, mw, mh]
var _center: Array = []
var _logs: Array = []
var _tex: Texture2D
var _pool: Array = []
var _blob_tex: Texture2D
var _contact_tex: Texture2D
var _t0 := Time.get_ticks_msec()


func _ready() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.open("res://data/ducks.json", FileAccess.READ).get_as_text())
	for m in j.meta:
		_frames["%d,%d,%d,%d" % [m[0], m[1], m[2], m[3]]] = [m[4], m[5], m[6], m[7], m[10], m[11], m[12], m[13], m[8], m[9]]
	ducks = j.ducks
	for d in ducks:
		d.state = "swim"
	_center = j.centerline
	_logs = j.logs
	for g in _logs:
		var a: float = deg_to_rad(float(g.ang))
		g.ux = cos(a)
		g.uy = sin(a)
	_tex = load("res://assets/ducks/ducks.png")
	_blob_tex = Insects._radial(48, [[0.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.9)], [0.6, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.45)], [1.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.0)]])
	_contact_tex = ShadowPass._contact_texture(46)


func center_y(x: float) -> float:
	# busca binária do trecho (a linha central tem centenas de pontos em x crescente)
	var lo := 0
	var hi := _center.size() - 2
	while lo < hi:
		var mid := (lo + hi) >> 1
		if float(_center[mid + 1][0]) < x:
			lo = mid + 1
		else:
			hi = mid
	var i := lo
	var a: Array = _center[i]
	var b: Array = _center[i + 1]
	var t := clampf((x - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	return float(a[1]) + (float(b[1]) - float(a[1])) * t


func _zone(x: float, y: float) -> int:
	return river.zone_at(x, y) if river else 7


# ---------- troncos no rio ----------
func _log_blocks(x: float, y: float) -> bool:
	for g in _logs:
		var dx: float = x - float(g.x)
		var dy: float = y - float(g.y)
		var t: float = dx * g.ux + dy * g.uy
		var n: float = -dx * g.uy + dy * g.ux
		if absf(t) <= float(g.hl) + DUCK_LOG_CLEAR and absf(n) <= float(g.hw) + DUCK_LOG_CLEAR:
			return true
	return false


func _log_segment(x0: float, y0: float, x1: float, y1: float) -> bool:
	for k in 13:
		var p := k / 12.0
		if _log_blocks(x0 + (x1 - x0) * p, y0 + (y1 - y0) * p):
			return true
	return false


func _log_intervals(d: Dictionary) -> Array:
	for attempt in 3:
		var key := "%s|%.2f|%.1f" % [str(d.homeX), float(d.lateral), float(d.range)]
		if d.get("log_key", "") == key:
			return d.log_iv
		var iv: Array = []
		var open = null
		var x0: float = d.homeX - d.range - 60.0
		var x1: float = d.homeX + d.range + 60.0
		var x := x0
		while x <= x1:
			var bl := _log_blocks(x, center_y(x) + float(d.lateral))
			if bl and open == null:
				open = x
			if not bl and open != null:
				iv.append([open - 3.0, x + 3.0])
				open = null
			x += 2.0
		if open != null:
			iv.append([open - 3.0, x1])
		var inside = null
		for ab in iv:
			if d.homeX > ab[0] and d.homeX < ab[1]:
				inside = ab
				break
		if inside == null:
			d.log_key = key
			d.log_iv = iv
			return iv
		d.homeX = (inside[0] - 10.0) if (d.homeX - inside[0] < inside[1] - d.homeX) else (inside[1] + 10.0)
		if attempt == 2:
			# depois da 3ª tentativa guarda o resultado (refazer as 3 varreduras a cada quadro travava o jogo)
			d.log_key = "%s|%.2f|%.1f" % [str(d.homeX), float(d.lateral), float(d.range)]
			d.log_iv = iv
	return d.get("log_iv", [])


func _log_reflect(d: Dictionary, x: float) -> float:
	for ab in _log_intervals(d):
		if x > ab[0] and x < ab[1]:
			if d.homeX <= ab[0]:
				return 2.0 * ab[0] - x
			if d.homeX >= ab[1]:
				return 2.0 * ab[1] - x
			return x
	return x


# ---------- movimento ----------
func _water_motion(d: Dictionary, clock: float) -> Dictionary:
	var angle: float = d.phase + clock * d.motionRate
	var x: float = d.homeX + sin(angle) * d.range
	var vx: float = cos(angle) * d.range * d.motionRate
	var rx := _log_reflect(d, x)
	if rx != x:
		x = rx
		vx = -vx
	var y: float = center_y(x) + float(d.lateral) + sin(clock * 2.15 + d.phase) * 0.55
	var vy: float = (center_y(x + 2) - center_y(x - 2)) * 0.25 * vx + cos(clock * 2.15 + d.phase) * 0.18
	return {"x": x, "y": y, "vx": vx, "vy": vy}


func _facing(d: Dictionary, vx: float, vy: float, clock: float) -> int:
	vx += float(d.get("evx", 0.0))                # empurrado pelo susto: vira para onde vai
	vy += float(d.get("evy", 0.0))
	var speed := Vector2(vx, vy).length()
	if not d.has("rdir"):
		d.rdir = FlyingWildlife.water_dir(vx, vy)
	if speed < 1.6:
		d.erase("cand")
		return d.rdir
	var target := FlyingWildlife.water_dir(vx, vy)
	var current: int = d.rdir
	if target == current:
		d.erase("cand")
		return current
	if not d.has("cand"):
		d.cand_since = clock - 0.04
	d.cand = target
	if clock - float(d.get("cand_since", clock)) >= (0.06 if absi(posmod(target - current + 4, 8) - 4) >= 2 else 0.14):      # meia-volta é rápida
		var delta := posmod(target - current + 4, 8) - 4
		d.rdir = posmod(current + (-1 if delta < 0 else 1), 8)
		d.cand_since = clock
		if d.rdir == target:
			d.erase("cand")
	return d.rdir


func _surface_action(p: Dictionary) -> int:
	var z := _zone(p.x, p.y)
	return 0 if z <= 2 else (5 if z == 3 else 4)


var _next_search := 0.0
var _tree_sub = null            # árvores perto da busca da margem (a busca olha só um raio de ~310 px)


func _land_clear(x: float, y: float) -> bool:
	for oy in [-8, 0, 8]:
		for ox in [-10, 0, 10]:
			if _zone(roundf(x + ox), roundf(y + oy)) < 5:
				return false
	for t in (_tree_sub if _tree_sub != null else trees):
		if absf(float(t.x) - x) < maxf(16.0, minf(28.0, float(t.w) * 0.09)) and absf(float(t.y) - y) < maxf(12.0, minf(24.0, float(t.h) * 0.06)):
			return false
	return true


func _land_walk_target(ws: Dictionary, shore: Dictionary):
	var dx: float = shore.x - ws.x
	var dy: float = shore.y - ws.y
	var L := maxf(1.0, Vector2(dx, dy).length())
	var ux := dx / L
	var uy := dy / L
	for distance in [86.0, 106.0, 126.0]:
		var tg := {"x": clampf(roundf(shore.x + ux * distance), 12, MAP_W - 12), "y": clampf(roundf(shore.y + uy * distance), 12, MAP_H - 12)}
		var clear := true
		for k in 9:
			var p := k / 8.0
			if not _land_clear(lerpf(shore.x, tg.x, p), lerpf(shore.y, tg.y, p)):
				clear = false
				break
		if clear:
			return tg
	return null


var _shore_cache := {}          # busca de margem guardada numa grade de 16 px (árvores e troncos não se movem)


func _find_shore(x: float, y: float):
	var ck := Vector2i(int(floor(x / 16.0)), int(floor(y / 16.0)))
	if _shore_cache.has(ck):
		return _shore_cache[ck]
	var r = _find_shore_raw(x, y)
	if _shore_cache.size() > 4000:
		_shore_cache.clear()
	_shore_cache[ck] = r
	return r


func _find_shore_raw(x: float, y: float):
	_tree_sub = []
	for t in trees:
		if absf(float(t.x) - x) < 360.0 and absf(float(t.y) - y) < 360.0:
			_tree_sub.append(t)
	var r = _find_shore_in(x, y)
	_tree_sub = null
	return r


func _find_shore_in(x: float, y: float):
	var cands: Array = []
	var radius := 18
	while radius <= 180:
		for dx in [-36, 0, 36]:
			if absi(dx) > radius:
				continue
			for sgn in [-1, 1]:
				var xx := clampf(roundf(x + dx), 12, MAP_W - 12)
				var yy := clampf(roundf(y + sgn * sqrt(maxf(0.0, radius * radius - dx * dx))), 12, MAP_H - 12)
				if _zone(xx, yy) < 5 or not _land_clear(xx, yy) or _log_segment(x, y, xx, yy):
					continue
				cands.append({"x": xx, "y": yy, "score": (xx - x) * (xx - x) + (yy - y) * (yy - y)})
		radius += 18
	cands.sort_custom(func(a, b): return a.score < b.score)
	for shore in cands:
		var we = _land_walk_target({"x": x, "y": y}, shore)
		if we != null:
			return {"shore": shore, "walkEnd": we}
	return null


static func _cycle(clock: float, start: float, rate: float, seq: Array) -> int:
	return seq[posmod(int(floor((clock - start) * rate)), seq.size())]


func _pose(d: Dictionary, clock: float, allow_shore: bool) -> Dictionary:
	var p := _water_motion(d, clock)
	var action := 0
	var frame := _cycle(clock, -d.phase, 2.8, [0, 1, 0, 0])
	var altitude := 0.0
	var state: String = d.state
	var dir: int = d.rdir if d.has("rdir") else FlyingWildlife.water_dir(p.vx, p.vy)
	var searched := false
	if state == "swim" and not d.has("nextActionAt"):
		d.nextActionAt = clock + (float(d.shoreActionDelay) if float(d.shoreActionDelay) > 0 else 13.0)
	if state == "swim" and clock >= d.nextActionAt:
		if not allow_shore:
			d.nextActionAt = clock + 1.0 / 60.0
		else:
			searched = true
			var route = _find_shore(p.x, p.y)
			if route != null:
				d.waterStart = {"x": p.x, "y": p.y}
				d.shore = route.shore
				d.walkEnd = route.walkEnd
				d.landDirection = FlyingWildlife.water_dir(route.shore.x - p.x, route.shore.y - p.y)
				d.state = "exit"
				d.stateStart = clock
				d.exitDuration = clampf(Vector2(route.shore.x - p.x, route.shore.y - p.y).length() / 48.0, 1.6, 3.2)
				state = "exit"
			else:
				d.nextActionAt = clock + 7.0
	var res := {"action": action, "frame": frame}
	if state == "exit":
		var t := minf(1.0, (clock - d.stateStart) / d.exitDuration)
		p = {"x": lerpf(d.waterStart.x, d.shore.x, t), "y": lerpf(d.waterStart.y, d.shore.y, t), "vx": (d.shore.x - d.waterStart.x) / d.exitDuration, "vy": (d.shore.y - d.waterStart.y) / d.exitDuration}
		dir = _facing(d, p.vx, p.vy, clock)
		_surface(d, p, clock, d.stateStart, res)
		if t >= 1.0:
			d.state = "stand"
			d.stateStart = clock
			state = "stand"
	if state == "stand":
		p = {"x": d.shore.x, "y": d.shore.y, "vx": 0.0, "vy": 0.0}
		dir = d.get("rdir", d.landDirection)
		res.action = 4
		res.frame = STAND
		if clock - d.stateStart >= 0.42:
			d.state = "landWalk"
			d.stateStart = clock
			d.landWalkDuration = clampf(Vector2(d.walkEnd.x - d.shore.x, d.walkEnd.y - d.shore.y).length() / LAND_SPEED, 2.4, 4.2)
			state = "landWalk"
	if state == "landWalk":
		var t := minf(1.0, (clock - d.stateStart) / d.landWalkDuration)
		var dx: float = d.walkEnd.x - d.shore.x
		var dy: float = d.walkEnd.y - d.shore.y
		p = {"x": lerpf(d.shore.x, d.walkEnd.x, t), "y": lerpf(d.shore.y, d.walkEnd.y, t), "vx": dx / d.landWalkDuration, "vy": dy / d.landWalkDuration}
		dir = _facing(d, p.vx, p.vy, clock)
		d.landDirection = dir
		res.action = 4
		res.frame = _cycle(clock, d.stateStart, WALK_RATE, WALK)
		if t >= 1.0:
			d.state = "shorePause"
			d.stateStart = clock
			state = "shorePause"
	if state == "shorePause":
		p = {"x": d.walkEnd.x, "y": d.walkEnd.y, "vx": 0.0, "vy": 0.0}
		if clock - d.stateStart > 0.45:
			var back := FlyingWildlife.water_dir(d.shore.x - d.walkEnd.x, d.shore.y - d.walkEnd.y)
			var cur: int = d.get("rdir", back)
			if cur != back and clock - float(d.get("turnAt", 0.0)) >= 0.14:
				var delta := posmod(back - cur + 4, 8) - 4
				d.rdir = posmod(cur + (-1 if delta < 0 else 1), 8)
				d.turnAt = clock
		dir = d.get("rdir", d.landDirection)
		res.action = 4
		res.frame = _cycle(clock, d.turnAt, WALK_RATE, WALK) if (clock - d.stateStart > 0.45 and clock - float(d.get("turnAt", -9.0)) < 0.14) else STAND
		if clock - d.stateStart >= 1.65:
			var dx: float = d.walkEnd.x - d.shore.x
			var dy: float = d.walkEnd.y - d.shore.y
			var L := maxf(1.0, Vector2(dx, dy).length())
			var back2 := minf(36.0, L * 0.45)
			d.flightStart = {"x": d.walkEnd.x, "y": d.walkEnd.y}
			d.flightEnd = {"x": d.shore.x + dx / L * back2, "y": d.shore.y + dy / L * back2}
			d.flightHeading = FlyingWildlife.water_dir(d.flightEnd.x - d.flightStart.x, d.flightEnd.y - d.flightStart.y)
			d.takeoffDuration = 0.62
			d.flightDuration = 1.75 + fmod(float(d.phase), 0.45)
			d.state = "takeoff"
			d.stateStart = clock
			state = "takeoff"
	if state == "takeoff":
		var t := minf(1.0, (clock - d.stateStart) / d.takeoffDuration)
		p = {"x": d.flightStart.x, "y": d.flightStart.y, "vx": 0.0, "vy": 0.0}
		dir = d.get("rdir", d.flightHeading)
		res.action = 2
		res.frame = mini(2, int(floor(t * 3)))
		altitude = 18.0 * FlyingWildlife._ease(t)
		if t >= 1.0:
			d.state = "flight"
			d.stateStart = clock
			state = "flight"
	if state == "flight":
		var t := minf(1.0, (clock - d.stateStart) / d.flightDuration)
		var e := FlyingWildlife._ease(t)
		var dx: float = d.flightEnd.x - d.flightStart.x
		var dy: float = d.flightEnd.y - d.flightStart.y
		p = {"x": lerpf(d.flightStart.x, d.flightEnd.x, e), "y": lerpf(d.flightStart.y, d.flightEnd.y, e), "vx": dx / d.flightDuration, "vy": dy / d.flightDuration}
		dir = _facing(d, p.vx, p.vy, clock)
		res.action = 3
		res.frame = _cycle(clock, d.stateStart, 7.2, [0, 1, 2, 1])
		altitude = 18.0 + 7.0 * sin(PI * t)
		if t >= 1.0:
			d.walkEnd = {"x": d.flightEnd.x, "y": d.flightEnd.y}
			d.landWalkDuration = clampf(Vector2(d.shore.x - d.walkEnd.x, d.shore.y - d.walkEnd.y).length() / LAND_SPEED, 1.1, 2.4)
			d.state = "landFlight"
			d.stateStart = clock
			state = "landFlight"
	if state == "landFlight":
		var t := minf(1.0, (clock - d.stateStart) / 0.58)
		p = {"x": d.flightEnd.x, "y": d.flightEnd.y, "vx": 0.0, "vy": 0.0}
		dir = d.get("rdir", d.flightHeading)
		res.action = 2
		res.frame = 2 - mini(2, int(floor(t * 3)))
		altitude = 18.0 * (1.0 - FlyingWildlife._ease(t))
		if t >= 1.0:
			d.state = "landSettle"
			d.stateStart = clock
			state = "landSettle"
	if state == "landSettle":
		p = {"x": d.flightEnd.x, "y": d.flightEnd.y, "vx": 0.0, "vy": 0.0}
		dir = d.get("rdir", d.landDirection)
		res.action = 4
		res.frame = STAND
		if clock - d.stateStart >= 0.28:
			d.state = "landReturn"
			d.stateStart = clock
			state = "landReturn"
	if state == "landReturn":
		var t := minf(1.0, (clock - d.stateStart) / d.landWalkDuration)
		var dx: float = d.shore.x - d.walkEnd.x
		var dy: float = d.shore.y - d.walkEnd.y
		p = {"x": lerpf(d.walkEnd.x, d.shore.x, t), "y": lerpf(d.walkEnd.y, d.shore.y, t), "vx": dx / d.landWalkDuration, "vy": dy / d.landWalkDuration}
		dir = _facing(d, p.vx, p.vy, clock)
		d.landDirection = dir
		res.action = 4
		res.frame = _cycle(clock, d.stateStart, WALK_RATE, WALK)
		if t >= 1.0:
			d.state = "enter"
			d.stateStart = clock
			d.enterDuration = clampf(Vector2(d.shore.x - d.waterStart.x, d.shore.y - d.waterStart.y).length() / 48.0, 1.6, 3.2)
			state = "enter"
	if state == "enter":
		var t := minf(1.0, (clock - d.stateStart) / d.enterDuration)
		var dx: float = d.waterStart.x - d.shore.x
		var dy: float = d.waterStart.y - d.shore.y
		p = {"x": lerpf(d.shore.x, d.waterStart.x, t), "y": lerpf(d.shore.y, d.waterStart.y, t), "vx": dx / d.enterDuration, "vy": dy / d.enterDuration}
		dir = _facing(d, p.vx, p.vy, clock)
		_surface(d, p, clock, d.stateStart, res)
		if t >= 1.0:
			d.homeX = clampf(d.waterStart.x, 12, MAP_W - 12)
			d.lateral = d.waterStart.y - center_y(d.homeX)
			d.phase = float(d.phase) + 1.1
			d.state = "swim"
			d.nextActionAt = clock + 12.0 + fmod(float(d.phase), 9.0)
			state = "swim"
	if state == "swim":
		d.surf = 0
		p = _water_motion(d, clock)
		dir = _facing(d, p.vx, p.vy, clock)
		res.action = 0
		altitude = 0.0
		res.frame = _cycle(clock, -d.phase, 3.2, [0, 1, 2, 1])
	var sdir := dir
	if res.action == 2 or res.action == 3:
		if dir == 2:
			sdir = 1 if p.vy < -1 else 3
		elif dir == 6:
			sdir = 7 if p.vy < -1 else 5
	var a: int = res.action
	return {"p": p, "action": a, "frame": res.frame, "altitude": altitude, "dir": dir, "sdir": sdir, "state": state,
		"searched": searched, "in_water": a == 0 or a == 5 or a == 6}


func _surface(d: Dictionary, p: Dictionary, clock: float, start: float, res: Dictionary) -> void:
	var target := _surface_action(p)
	if d.get("surf", -1) != target:
		d.surf_prev = d.get("surf", -1)
		d.surf = target
		d.surf_since = clock
	var dt: float = clock - float(d.get("surf_since", clock))
	if target == 5 and d.get("surf_prev", -1) == 0 and dt < 0.5:
		res.action = 6
		res.frame = 0 if dt < 0.25 else 1
	elif target == 0 and d.get("surf_prev", -1) == 5 and dt < 0.5:
		res.action = 6
		res.frame = 1 if dt < 0.25 else 0
	else:
		res.action = target
		res.frame = _cycle(clock, -d.phase, 2.8, [0, 1, 0, 0]) if target == 0 else _cycle(clock, start, WALK_RATE, WALK)


func _node(i: int) -> Dictionary:
	while _pool.size() <= i:
		var node := Node2D.new()
		var sh := Sprite2D.new()
		sh.centered = false
		sh.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		node.add_child(sh)
		var back := Node2D.new()
		node.add_child(back)
		var spr := Sprite2D.new()
		spr.centered = false
		spr.region_enabled = true
		spr.texture = _tex
		node.add_child(spr)
		var front := Node2D.new()
		node.add_child(front)
		back.draw.connect(_draw_ripples.bind(back, false))
		front.draw.connect(_draw_ripples.bind(front, true))
		ysort.add_child(node)
		_pool.append({"node": node, "spr": spr, "sh": sh, "back": back, "front": front})
	return _pool[i]


func update(v: Rect2) -> void:
	view = v
	if player == null:
		return
	var clock := (Time.get_ticks_msec() - _t0) * 0.001
	var s: Dictionary = solar.state if solar else {}
	var nightness: float = s.get("nightness", 0.0)
	var used := 0
	spots.clear()
	if nightness >= DIURNAL_REST_NIGHTNESS:
		for d in ducks:
			d.night_hidden = true
	else:
		var px := player.global_position.x
		var py := player.global_position.y
		var vr := Vector2(view.size.x * 0.5, view.size.y * 0.5).length() + 48.0
		var searches := 0
		for d in ducks:
			if d.get("night_hidden", false):
				d.night_hidden = false
				d.state = "swim"
				d.nextActionAt = clock + 12.0 + fmod(float(d.phase), 7.0)
			if absf(float(d.homeX) - px) > vr + float(d.range) + (0.0 if d.state == "swim" else 380.0):
				continue
			var _tp := Time.get_ticks_usec()
			var pose := _pose(d, clock, searches < 1 and clock >= _next_search)
			if ShadowPass.prof and Time.get_ticks_usec() - _tp > 1500:
				print("DUCKPROF ", Time.get_ticks_usec() - _tp, " st=", d.state, " searched=", pose.searched, " cache=", _shore_cache.size())
			if pose.searched:
				searches += 1
				_next_search = clock + 0.2   # no máximo uma busca de margem a cada 0,2 s (a busca é pesada no celular)
			var p0: Dictionary = pose.p
			var p := p0
			if pose.altitude >= 1.0:
				d.evx = 0.0
				d.evy = 0.0
			if pose.altitude < 1.0:
				var sc := _scare(d, clock, p0.x, p0.y, 90, 64, 0, 4.5)
				var de: float = clock - float(d.get("su_t", -9.0))
				if de > 0.0001:
					var su := Vector2(sc.x, sc.y)
					d.evx = (su.x - (d.su as Vector2).x) / de if de < 0.3 else 0.0
					d.evy = (su.y - (d.su as Vector2).y) / de if de < 0.3 else 0.0
					d.su = su
					d.su_t = clock
				if pose.action == 4 and pose.frame == STAND and Vector2(d.evx, d.evy).length() > 6.0:      # parado em terra: corre, não desliza
					pose.frame = _cycle(clock, 0.0, WALK_RATE * 1.4, WALK)
					pose.dir = _facing(d, 0.0, 0.0, clock)
					pose.sdir = pose.dir
				p = {"x": p0.x + sc.x, "y": p0.y + sc.y, "vx": p0.vx, "vy": p0.vy}
				if sc.t >= 0 and sc.t < 0.4 and not d.get("splashed", false) and pose.in_water:
					d.splashed = true
					if ripples:
						ripples.push(p0.x, p0.y + 1, 40, 1.0, 2.2)
				if sc.k < 0.05:
					d.splashed = false
			var key := "%d,%d,%d,%d" % [int(d.palette), pose.action, pose.sdir, pose.frame]
			if not _frames.has(key):
				continue
			if (p.x - px) * (p.x - px) + (p.y - py) * (p.y - py) > vr * vr:
				continue
			var f: Array = _frames[key]
			var k: float = d.scale
			var w: float = float(f[8]) * k
			var h: float = float(f[9]) * k
			var bob: float = sin(clock * 1.55 + d.phase) * 0.95 if pose.action == 0 else 0.0
			var left: float = p.x - float(f[4]) * k
			var top: float = p.y - pose.altitude - float(f[5]) * k + bob
			if left + w < view.position.x or left > view.end.x or top + h < view.position.y or top > view.end.y:
				continue
			d.tela = Vector2(p.x, p.y - pose.altitude)
			d.tela_t = clock
			d.tela_dir = pose.sdir
			spots.append(Vector2(p.x, p.y))
			var e := _node(used)
			used += 1
			var node: Node2D = e.node
			node.visible = true
			node.position = Vector2(p.x, p.y + 2.0)
			var spr: Sprite2D = e.spr
			spr.region_rect = Rect2(f[0], f[1], f[2], f[3])
			spr.position = Vector2(roundf(left), roundf(top)) - node.position
			spr.scale = Vector2(maxf(1.0, roundf(w)) / float(f[2]), maxf(1.0, roundf(h)) / float(f[3]))
			var mw: float = (float(f[6]) if float(f[6]) > 0 else float(f[8])) * k
			var gx: float = p.x
			var gy: float = p.y
			# sombra: na água, mancha fraca; em terra, sombra de contato
			var sh: Sprite2D = e.sh
			var daylight: float = s.get("daylight", 1.0)
			sh.visible = daylight > 0.02 and Solar.lighting
			if sh.visible:
				if pose.in_water:
					sh.texture = _blob_tex
					var rx := w * 0.34
					var ry := w * 0.1
					sh.position = Vector2(roundf(gx - rx), roundf(gy + 1 - ry)) - node.position
					sh.scale = Vector2(roundf(rx * 2) / 48.0, maxf(1.0, roundf(ry * 2)) / 48.0)
					sh.modulate.a = 0.22 * float(s.get("ambient", 0.0))
				else:
					sh.texture = _contact_tex
					var cw := w * 0.62
					var cs := cw * 0.5 / 46.0
					sh.scale = Vector2(cs, cs)
					sh.position = Vector2(roundf(gx), roundf(gy + 1)) - node.position - _contact_tex.get_size() * cs / 2.0
					sh.modulate.a = 0.36 * (0.0 if pose.altitude > 0 else 1.0)
			var rp := [gx - node.position.x, gy - node.position.y, mw, fmod(clock * 1.5 + d.phase, TAU)]
			for side in ["back", "front"]:
				var n2: Node2D = e[side]
				n2.visible = pose.in_water
				n2.set_meta("r", rp)
				n2.queue_redraw()
			if pose.in_water and pose.altitude < 1.0 and ripples:
				var sp := Vector2(p.vx, p.vy).length()
				var gap := 0.36 if sp > 3 else 1.2
				if clock - float(d.get("last_ripple", -9.0)) >= gap:
					d.last_ripple = clock
					ripples.push(p.x, p.y + 1, mw * 0.42, 0.95 if sp > 3 else 0.8, 1.8 if sp > 3 else 2.4)
	for i in range(used, _pool.size()):
		_pool[i].node.visible = false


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
		return {"x": 0.0, "y": 0.0, "t": -1.0, "k": 0.0}
	var t: float = clock - e.scare_at
	if t < 0 or t > 4.2:
		return {"x": 0.0, "y": 0.0, "t": t, "k": 0.0}
	var k := Insects._sst(0, 1, t) * (1.0 - Insects._sst(2.2, 4.2, t))
	return {"x": e.sdx * dist * k, "y": e.sdy * dist * k * 0.6, "t": t, "k": k}


# drawWaterRipples: meia elipse clara atrás do pato e meia na frente (com uma sombra azul-escura)
func _draw_ripples(c: Node2D, front: bool) -> void:
	if not c.has_meta("r"):
		return
	var r: Array = c.get_meta("r")
	var rx: float = float(r[2]) * 0.5
	var pulse: float = 1.0 + 0.06 * sin(float(r[3]) * 2.0)
	var rr := rx * 0.66 * pulse
	var cx := roundf(r[0])
	var cy := roundf(r[1]) + 1.0
	if not front:
		WaterRipples.arc(c, Vector2(cx, cy), rr, rr * 0.32, PI, TAU, Color(228 / 255.0, 248 / 255.0, 242 / 255.0, 0.30))
	else:
		WaterRipples.arc(c, Vector2(cx, cy), rr, rr * 0.32, 0.0, PI, Color(228 / 255.0, 248 / 255.0, 242 / 255.0, 0.50))
		WaterRipples.arc(c, Vector2(cx, cy + 1), rr, rr * 0.32, 0.0, PI, Color(13 / 255.0, 64 / 255.0, 88 / 255.0, 0.22))
