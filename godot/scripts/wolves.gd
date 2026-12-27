class_name Wolves
extends Node
# Lobos do bosque da v508 (lobo v221/v343): dois lobos pacíficos aparecem à noite (nightness ≥ 0,5) a uma
# boa distância do Jin, andam devagar, sentam, coçam, deitam e dormem; os olhos brilham no escuro com
# um rastro quando andam. Saem de cena 30 s depois de ficarem fora da tela e voltam 150–300 s depois.
const COUNT := 2
const SEP := 300.0
const SC := 1.0
const P := {"STAND": 4, "CROUCH": 5, "SIT": 6, "SIT2": 7, "SITUP": 8, "SCR0": 9, "SCR1": 10, "SCR2": 11, "LIEDOWN": 12, "LIE": 13, "LIE2": 14, "SLEEP": 15}
const HOLD := [4, 6, 13, 15]
const ANDA := 100                  # quadros da caminhada do vídeo: 100 + n (data/lobos_anda.json, 5 vistas; 5, 6 e 7 são espelho)
const VOLTA := 88.0                # chão que o lobo cobre num ciclo de passada
const TEX := "res://assets/wolf/wolves.webp"
const TEX_ANDA := "res://assets/wolf/anda.webp"

var player: Node2D
var solar: Solar
var critters: BushesRabbits
var ysort: Node2D
var night_lights: NightLights
var force = null                   # testes: true = noite para os lobos
var list: Array = []
var clock := 0.0
var view := Rect2()
var vr := 600.0
var fr: Array = []
var eyes: Array = []
var _tex: Texture2D
var _tex_anda: Texture2D
var _anda: Array = []
var _nq := 16
var _loading := false
var _glow: Texture2D
var _night := 0.0


func _ready() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/wolves.json"))
	fr = j.fr
	eyes = j.eyes
	var ja: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lobos_anda.json"))
	_anda = ja.branco
	_nq = int(ja.n)
	_glow = Lobo._grad([[0.0, Color(1, 1, 235 / 255.0, 1)], [0.22, Color(1, 236 / 255.0, 150 / 255.0, 1)], [0.5, Color(1, 200 / 255.0, 70 / 255.0, 0.6)], [1.0, Color(1, 160 / 255.0, 20 / 255.0, 0)]], 48)
	if night_lights:
		night_lights.providers.append(self)


func _ready_tex() -> bool:
	if _tex:
		return true
	if not _loading:
		_loading = ResourceLoader.load_threaded_request(TEX) == OK and ResourceLoader.load_threaded_request(TEX_ANDA) == OK
	elif ResourceLoader.load_threaded_get_status(TEX) == ResourceLoader.THREAD_LOAD_LOADED and ResourceLoader.load_threaded_get_status(TEX_ANDA) == ResourceLoader.THREAD_LOAD_LOADED:
		_tex = ResourceLoader.load_threaded_get(TEX)
		_tex_anda = ResourceLoader.load_threaded_get(TEX_ANDA)
		for w in list:
			w.spr.texture = _tex
	return _tex != null


func _night_k() -> float:
	if force != null:
		return 1.0 if force else 0.0
	var n := float(solar.state.get("nightness", 0.0)) if solar else 0.0
	var t := clampf((n - 0.35) / 0.25, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _new_wolf() -> Dictionary:
	var node := Node2D.new()
	node.visible = false
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var spr := Sprite2D.new()
	spr.centered = false
	spr.region_enabled = true
	spr.texture = _tex
	node.add_child(spr)
	var w := {"x": 0.0, "y": 0.0, "state": "rest", "dir": 4, "level": 0, "hold": 4, "q": [], "qEnd": 0.0, "tx": 0.0, "ty": 0.0, "next": 0.0,
		"placed": false, "hidAt": null, "nextSpawn": clock + 20.0 + randf() * 40.0, "v": 0.0, "startAt": 0.0, "travel": 0.0,
		"phase": randf() * 6.28, "shownDir": null, "dirT": 4, "dirAt": 0.0, "bobS": null, "swS": 0.0, "sqS": 1.0, "trail": [],
		"row": 4, "frame": 4, "bob": 0.0, "sway": 0.0, "squash": 1.0, "pulse": 0.0, "eyes": [], "trailK": 0.0, "moving": false,
		"node": node, "spr": spr}
	node.draw.connect(_draw_shadow.bind(w))
	ysort.add_child(node)
	return w


# ---------- fila de poses (wolfPush / wolfSetLevel / wolfRestDecide) ----------
func _push(w: Dictionary, frames: Array, step: float) -> void:
	var t := maxf(clock, float(w.qEnd))
	for f in frames:
		t += step
		w.q.append({"f": f, "until": t})
	w.qEnd = t


func _busy(w: Dictionary) -> bool:
	return not w.q.is_empty() and float(w.q[-1].until) > clock


func _cur_frame(w: Dictionary) -> int:
	while not w.q.is_empty() and float(w.q[0].until) <= clock:
		w.q.pop_front()
	return int(w.q[0].f) if not w.q.is_empty() else int(w.hold)


func _set_level(w: Dictionary, lv: int) -> void:
	var s := 0.16
	var guard := 8
	while w.level != lv and guard > 0:
		guard -= 1
		if w.level == 0:
			_push(w, [P.CROUCH], s)
			w.level = 1
		elif w.level == 1 and lv > 1:
			_push(w, [P.LIEDOWN], s * 1.4)
			w.level = 2
		elif w.level == 1:
			_push(w, [P.CROUCH], s)
			w.level = 0
		elif w.level == 2 and lv > 2:
			_push(w, [P.LIE2], s * 2)
			w.level = 3
		elif w.level == 2:
			_push(w, [P.LIEDOWN], s * 1.4)
			w.level = 1
		else:
			_push(w, [P.LIE2], s * 2)
			w.level = 2
	w.hold = HOLD[w.level]


func _R(a: float, b: float) -> float:
	return a + randf() * (b - a)


func _rest_decide(w: Dictionary) -> void:
	var r := randf()
	if w.level == 0:
		if r < 0.62 and _pick_target(w):
			w.state = "walk"
			w.startAt = clock + 0.35
			return
		if r < 0.9:
			_set_level(w, 1)
			w.next = clock + _R(4, 8)
			return
		w.next = clock + _R(1.5, 3)
		return
	if w.level == 1:
		if r < 0.25:
			_push(w, [P.SCR0, P.SCR1, P.SCR2, P.SCR1, P.SCR2, P.SCR1, P.SCR2, P.SCR0], 0.13)
			w.next = w.qEnd + _R(2, 4)
			return
		if r < 0.5:
			_set_level(w, 2)
			w.next = clock + _R(6, 11)
			return
		if r < 0.9:
			_set_level(w, 0)
			w.next = clock + _R(1, 2.5)
			return
		_push(w, [P.SITUP], 1.6)
		w.next = w.qEnd + _R(2, 5)
		return
	if w.level == 2:
		if r < 0.3:
			_set_level(w, 3)
			w.next = clock + _R(10, 18)
			return
		if r < 0.55:
			_push(w, [P.LIE2], 2.2)
			w.next = w.qEnd + _R(3, 6)
			return
		_set_level(w, 1)
		w.next = clock + _R(3, 6)
		return
	_set_level(w, 2)
	w.next = clock + _R(4, 8)


# ---------- lugar e passo ----------
func _spot_ok(x: float, y: float) -> bool:
	return critters._grilo_spot_ok(x, y) if critters else true


func _clear(w: Dictionary, x: float, y: float) -> bool:
	for o in list:
		if is_same(o, w) or not o.placed:
			continue
		if (o.x - x) * (o.x - x) + (o.y - y) * (o.y - y) < SEP * SEP:
			return false
	return true


func _place(w: Dictionary, min_d: float, max_d: float) -> bool:
	var Pp: Vector2 = player.global_position
	for k in 30:
		var a := randf() * TAU
		var d := min_d + randf() * (max_d - min_d)
		var x := Pp.x + cos(a) * d
		var y := Pp.y + sin(a) * d
		if _spot_ok(x, y) and _clear(w, x, y):
			w.x = x
			w.y = y
			w.state = "rest"
			w.next = 0.0
			w.placed = true
			w.level = 0
			w.hold = P.STAND
			w.q = []
			w.qEnd = 0.0
			w.dir = randi() % 8
			w.shownDir = w.dir
			return true
	return false


static func dir_of(dx: float, dy: float) -> int:
	var a := atan2(dx, -dy)
	return (int(round(a / (PI / 4))) % 8 + 8) % 8


func _step(w: Dictionary, dist: float, dt: float) -> bool:
	var dx: float = w.tx - w.x
	var dy: float = w.ty - w.y
	var l := Vector2(dx, dy).length()
	if l < 2.0:
		return false
	var s := minf(l, dist * dt)
	var nx: float = w.x + dx / l * s
	var ny: float = w.y + dy / l * s
	if not _spot_ok(nx, ny) or not _clear(w, nx, ny):
		return false
	w.x = nx
	w.y = ny
	w.dir = dir_of(dx, dy)
	w.travel += s
	return true


func _pick_target(w: Dictionary) -> bool:
	var a := randf() * TAU
	for k in 6:
		var d := 70.0 + randf() * 130.0
		var ang := a + ((randf() - 0.5) * k * 0.9 if k > 0 else 0.0)
		var x: float = w.x + cos(ang) * d
		var y: float = w.y + sin(ang) * d
		if _spot_ok(x, y):
			w.tx = x
			w.ty = y
			return true
	return false


# ---------- quadro a quadro (addWolfItems) ----------
func update(v: Rect2, dt: float) -> void:
	view = v
	vr = Vector2(v.size.x * 0.5, v.size.y * 0.5).length() + 48.0
	clock += minf(dt, 0.1)
	if player == null or ysort == null:
		return
	_night = _night_k()
	if _night < 0.5 and list.is_empty():
		return
	if not _ready_tex():
		return
	while list.size() < COUNT:
		list.append(_new_wolf())
	for w in list:
		_update_wolf(w)


func _hide(w: Dictionary) -> void:
	w.node.visible = false
	w.moving = false
	w.eyes = []
	w.trail = []


func _update_wolf(w: Dictionary) -> void:
	if _night < 0.5:
		w.placed = false
		w.v = 0.0
		w.hidAt = null
		_hide(w)
		return
	if not w.placed:
		if clock < float(w.nextSpawn) or not _place(w, vr * 0.7, vr * 1.05):
			_hide(w)
			return
		w.hidAt = null
		w.lastT = null
	var on: bool = w.x > view.position.x - 120 and w.x < view.end.x + 120 and w.y > view.position.y - 120 and w.y < view.end.y + 120
	if on:
		w.hidAt = null
	else:
		if w.hidAt == null:
			w.hidAt = clock
		if clock - float(w.hidAt) > 30.0:
			w.placed = false
			w.hidAt = null
			w.v = 0.0
			w.nextSpawn = clock + 150.0 + randf() * 150.0
			_hide(w)
			return
	var dt := 0.0 if w.get("lastT") == null else minf(0.1, clock - float(w.lastT))
	w.lastT = clock
	if w.state == "walk":
		if Vector2(w.tx - w.x, w.ty - w.y).length() < 2.0:
			w.state = "rest"
			w.level = 0
			w.hold = P.STAND
			w.next = clock + 2.0 + randf() * 3.0
	elif clock >= float(w.next) and not _busy(w):
		_rest_decide(w)
	var turning: bool = w.state == "walk" and clock < float(w.startAt)
	var cruise := 50.0 if (w.state == "walk" and not turning) else 0.0
	var rate := 70.0 if cruise > w.v else 60.0
	w.v += clampf(cruise - w.v, -rate * dt, rate * dt)
	var before: float = w.travel
	var moved := false
	if w.v > 0.4 and dt > 0.0:
		moved = _step(w, w.v, dt)
		if not moved and w.state == "walk":
			w.v = minf(w.v, 8.0)
			if _pick_target(w):
				w.startAt = clock + 0.2
			else:
				w.state = "rest"
				w.level = 0
				w.hold = P.STAND
				w.next = clock + 2.0
	var moving: bool = moved and w.travel > before and w.v > 2.5
	if w.shownDir == null:
		w.shownDir = w.dir
		w.dirT = w.dir
		w.dirAt = clock
	elif w.dirT != w.dir:
		w.dirT = w.dir
		w.dirAt = clock
	elif clock - float(w.dirAt) >= 0.12:
		w.shownDir = w.dir
	w.row = int(w.shownDir)
	var bob := 0.0
	var sway := 0.0
	var squash := 1.0
	if moving:
		w.frame = ANDA + passo(w.travel / VOLTA, w.row, _nq)      # o balanço do corpo já vem no desenho
	else:
		var f: int = P.STAND if w.state == "walk" else _cur_frame(w)
		if w.state != "walk" and w.q.is_empty() and w.level == 1 and int(floor((clock + w.phase * 3.0) / 2.7)) % 5 == 4:
			f = P.SIT2
		w.frame = f
		var br := 0.35 if w.level >= 2 else 0.6
		var spd := 1.2 if w.level >= 3 else 2.1
		bob = -br * (1.0 + sin(clock * spd + w.phase)) * 0.5
	if w.bobS == null:
		w.bobS = bob
		w.swS = sway
		w.sqS = squash
	var kk := minf(1.0, dt * 12.0)
	w.bobS += (bob - w.bobS) * kk
	w.swS += (sway - w.swS) * kk
	w.sqS += (squash - w.sqS) * kk
	w.bob = w.bobS
	w.sway = w.swS
	w.squash = w.sqS
	w.pulse = (0.8 + 0.2 * sin(clock * 1.7 + w.phase)) * _night
	var eye_l: Array = [] if w.frame == P.SLEEP else (_olhos(w) if w.frame >= ANDA else eyes[w.row * 16 + w.frame])
	var pts: Array = []
	for e in eye_l:
		pts.append(Vector2(w.x + float(e[0]) * SC + w.sway, w.y + float(e[1]) * SC + w.bob))
	w.eyes = pts
	if moving and not pts.is_empty():
		w.trail.append({"t": clock, "pts": pts})
	while not w.trail.is_empty() and clock - float(w.trail[0].t) > 0.34:
		w.trail.pop_front()
	if w.trail.size() > 12:
		w.trail.pop_front()
	w.moving = moving
	w.trailK = minf(1.0, w.v / 40.0) * _night
	_paint(w)


# quadro da passada: o 0 é a pata direita da frente pousando; na vista espelhada a pata é a outra, meia volta depois
static func passo(volta: float, vista: int, n: int) -> int:
	return posmod(int(floor(volta * n)) + (n / 2 if vista > 4 else 0), n)


# caminhada, no mesmo formato dos outros quadros; no espelho a âncora vem da outra ponta
static func quadro_anda(L: Array, vista: int, n: int) -> Array:
	var f: Array = L[8 - vista if vista > 4 else vista][n]
	if vista <= 4:
		return f
	var g := f.duplicate()
	g[4] = float(f[2]) - float(f[4])
	return g


func _quadro(w: Dictionary) -> Array:
	return quadro_anda(_anda, w.row, w.frame - ANDA) if w.frame >= ANDA else fr[w.row * 16 + w.frame]


func _olhos(w: Dictionary) -> Array:
	var f: Array = _anda[8 - w.row if w.row > 4 else w.row][w.frame - ANDA]
	var r: Array = []
	for i in range(6, f.size(), 2):
		r.append([-f[i] if w.row > 4 else f[i], f[i + 1]])
	return r


func _paint(w: Dictionary) -> void:
	var f: Array = _quadro(w)
	var node: Node2D = w.node
	node.visible = true
	node.position = Vector2(round(w.x), round(w.y))
	var spr: Sprite2D = w.spr
	spr.texture = _tex_anda if w.frame >= ANDA else _tex
	spr.flip_h = w.frame >= ANDA and w.row > 4
	spr.region_rect = Rect2(f[0], f[1], f[2], f[3])
	spr.scale = Vector2(SC, SC)
	spr.position = Vector2(round(-float(f[4]) * SC + w.sway), round(-float(f[5]) * SC + w.bob))
	node.queue_redraw()


func _draw_shadow(w: Dictionary) -> void:
	var node: Node2D = w.node
	var f: Array = _quadro(w)
	var fw: float = f[2]
	var ax: float = f[4]
	var rx: float = fw * SC * 0.30 * w.squash
	var ry := 12.0 * SC
	node.draw_set_transform(Vector2((fw / 2.0 - ax) * SC * 0.6, 1), 0, Vector2(1, ry / rx))
	node.draw_circle(Vector2.ZERO, rx, Color(8 / 255.0, 10 / 255.0, 20 / 255.0, 0.30))
	node.draw_set_transform_matrix(Transform2D.IDENTITY)


# luzes dos olhos e do rastro por cima da noite (drawWolfEyeLights)
func night_lights_draw(nl: NightLights, _n: float, _clk: float) -> void:
	for w in list:
		if not w.node.visible:
			continue
		if w.moving and w.trailK > 0.02:
			for i in range(w.trail.size() - 1):
				var sn: Dictionary = w.trail[i]
				var a: float = (1.0 - (clock - float(sn.t)) / 0.34) * 0.45 * w.trailK
				if a <= 0.01:
					continue
				var R := 6.0 * SC + 2.0
				for p in sn.pts:
					nl.add_light(_glow, Rect2(p.x - R, p.y - R, R * 2, R * 2), a)
		if w.pulse > 0.02 and Solar.lighting:   # v510 drawWolfEyeLights: só com a Luz ligada
			for p in w.eyes:
				var R1 := 8.0 * SC + 3.0
				var R2 := 4.0 * SC + 1.5
				nl.add_light(_glow, Rect2(p.x - R1, p.y - R1, R1 * 2, R1 * 2), minf(1.0, w.pulse))
				nl.add_light(_glow, Rect2(p.x - R2, p.y - R2, R2 * 2, R2 * 2), minf(1.0, w.pulse * 0.9))
