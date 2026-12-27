class_name Lobo
extends Node2D
# Lobo de Âmbar Ancestral da v508 (LOBO, loboUpdate, drawLobo, drawLoboLights): aparece no alto da colina
# das 19h às 5h, surge e parte numa coluna de luar, uiva, senta, coça, deita e dorme; quando o Jin sobe a
# colina ele vem cumprimentar e baixa a cabeça. O domo de luar acalma a chama do Jin. Atlas em 2 páginas
# (LOBO_FR[dir*32+pose] = sx, sy, w, h, âncoraX, âncoraY, cabeçaX, cabeçaY, página).

const HOWL := 16
const DOME := 20
const HOME := Vector2(840, 130)
const START := 19 * 60.0
const END := 5 * 60.0
const K := 240.0 / 112.0           # LOBO_K
const P := {"STAND": 4, "CROUCH": 5, "SIT": 6, "SIT2": 7, "SITUP": 8, "SCR0": 9, "SCR1": 10, "SCR2": 11, "LIEDOWN": 12, "LIE": 13, "LIE2": 14, "SLEEP": 15}
const HOLD := [4, 6, 13, 15]
const ANDA := 100                 # quadros da caminhada do vídeo: 100 + n (data/lobos_anda.json)
const VOLTA := 112.0              # chão que ele cobre num ciclo de passada

var player: Node2D
var hill: Node
var solar: Solar
var night_lights: NightLights
var main: Node
var fr: Array = []
var pages: Array[Texture2D] = []
var state := "absent"
var x := 0.0
var y := 0.0
var z := 0.0
var dir := 4
var shown_dir := 4
var dir_t := 4
var dir_at := 0.0
var alpha := 0.0
var q: Array = []
var q_end := 0.0
var hold := 4
var level := 0
var next := 0.0
var tx := 0.0
var ty := 0.0
var v := 0.0
var travel := 0.0
var seq := 0.0
var mode := "rest"
var start_at := 0.0
var howl_at := 0.0
var howled := false
var greet_at := -1e9
var greeting := false
var near_t := 0.0
var dome_until := 0.0
var pose := 4
var breath := 0.0
var moving := false
var fight_pose = null
var motes: Array = []
var waves: Array = []
var clock := 0.0
var force = null                   # __loboForce (testes)
var on_toast: Callable             # loboToast(key, text, every)
var _toast_at := {}
var _anda: Array = []
var _nq := 16
var _spr: Sprite2D
var _glow: Sprite2D
var _ground: Node2D
var _tex := {}


func _ready() -> void:
	fr = JSON.parse_string(FileAccess.get_file_as_string("res://data/lobo_fr.json"))
	for i in 2:
		pages.append(load("res://assets/lobo/lobo_%d.png" % i))
	pages.append(load("res://assets/lobo/anda.webp"))
	var ja: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lobos_anda.json"))
	_anda = ja.ambar
	_nq = int(ja.n)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_spr = Sprite2D.new()
	_spr.centered = false
	_spr.region_enabled = true
	add_child(_spr)
	_glow = Sprite2D.new()
	_glow.centered = false
	_glow.region_enabled = true
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	add_child(_glow)
	_ground = Node2D.new()
	_ground.z_index = -12
	_ground.z_as_relative = false
	_ground.draw.connect(_draw_ground)
	add_child(_ground)
	visible = false
	_tex.amber = _grad([[0.0, Color(1, 236 / 255.0, 170 / 255.0, 1)], [0.25, Color(1, 196 / 255.0, 90 / 255.0, 0.75)], [0.6, Color(230 / 255.0, 140 / 255.0, 40 / 255.0, 0.22)], [1.0, Color(200 / 255.0, 110 / 255.0, 30 / 255.0, 0)]], 64)
	_tex.moon = _grad([[0.0, Color(240 / 255.0, 246 / 255.0, 1, 1)], [0.3, Color(196 / 255.0, 214 / 255.0, 1, 0.6)], [0.7, Color(150 / 255.0, 170 / 255.0, 1, 0.15)], [1.0, Color(140 / 255.0, 160 / 255.0, 1, 0)]], 64)
	_tex.aura = _grad([[0.0, Color(1, 214 / 255.0, 140 / 255.0, 0.55)], [0.45, Color(220 / 255.0, 200 / 255.0, 1, 0.22)], [1.0, Color(160 / 255.0, 170 / 255.0, 1, 0)]], 128)
	_tex.pillar = _pillar()
	if night_lights:
		night_lights.providers.append(self)


static func _grad(stops: Array, size: int) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r := size / 2.0
	for yy in size:
		for xx in size:
			var d := clampf(Vector2(xx + 0.5 - r, yy + 0.5 - r).length() / r, 0.0, 1.0)
			var c: Color = stops[-1][1]
			for i in range(stops.size() - 1):
				if d <= stops[i + 1][0]:
					c = (stops[i][1] as Color).lerp(stops[i + 1][1], (d - stops[i][0]) / (stops[i + 1][0] - stops[i][0]))
					break
			img.set_pixel(xx, yy, c)
	return ImageTexture.create_from_image(img)


static func _pillar() -> Texture2D:
	var W := 48
	var H := 235
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for yy in H:
		var vv := float(yy) / H
		var va := pow(vv, 1.6) * (1.0 - pow(maxf(0.0, vv - 0.97) / 0.03, 2.0))
		for xx in W:
			var u := absf(xx + 0.5 - W / 2.0) / (W / 2.0)
			var ha := pow(maxf(0.0, 1.0 - u * u), 1.8)
			var a := ha * va * 0.85
			img.set_pixel(xx, yy, Color((205 + 50 * vv) / 255.0, (215 + 15 * vv) / 255.0, (255 - 80 * vv * vv) / 255.0, maxf(0.0, a)))
	return ImageTexture.create_from_image(img)


# ---------- regras ----------
func _minute() -> float:
	return solar.current_minute() if solar else 1200.0


func wanted() -> bool:
	if force != null:
		return bool(force)
	var m := _minute()
	return m >= START or m < END


func home() -> Vector2:
	return Vector2(hill.ox + HOME.x, hill.oy + HOME.y)


func spot_ok(px: float, py: float) -> bool:
	if hill == null:
		return false
	var ly: float = py - hill.oy
	if ly < 34 or ly > 258:
		return false
	var save: int = hill.collide_level
	hill.collide_level = 1
	var ok := true
	for d in [[0, 0], [-60, 0], [60, 0], [0, -16], [-36, 6], [36, 6]]:
		var x2: float = px + d[0]
		var y2: float = py + d[1]
		if hill.mask_at(x2, y2) == 0 or hill.blocked_at(x2, y2) or hill.stairs_tier(x2, y2) >= 0:
			ok = false
			break
	hill.collide_level = save
	return ok


func jin_on_top() -> bool:
	return player != null and hill != null and int(hill.level) == 1 and player.global_position.y - hill.oy < 285 and hill.mask_at(player.global_position.x, player.global_position.y - 1) > 0


static func dir_of(dx: float, dy: float) -> int:
	return posmod(int(round(atan2(dx, -dy) / (PI / 4.0))), 8)


func face(dx: float, dy: float) -> void:
	if absf(dx) + absf(dy) < 1.0:
		return
	dir = dir_of(dx, dy)


func push(frames: Array, step: float) -> void:
	var t := maxf(clock, q_end)
	for f in frames:
		t += step
		q.append({"f": f, "until": t})
	q_end = t


func busy() -> bool:
	return q.size() > 0 and float(q[-1].until) > clock


func cur_frame() -> int:
	while q.size() > 0 and float(q[0].until) <= clock:
		q.pop_front()
	return int(q[0].f) if q.size() > 0 else hold


func set_level(lv: int) -> void:
	var s := 0.16
	var guard := 8
	while level != lv and guard > 0:
		guard -= 1
		if level == 0:
			push([P.CROUCH], s)
			level = 1
		elif level == 1 and lv > 1:
			push([P.LIEDOWN], s * 1.4)
			level = 2
		elif level == 1:
			push([P.CROUCH], s)
			level = 0
		elif level == 2 and lv > 2:
			push([P.LIE2], s * 2)
			level = 3
		elif level == 2:
			push([P.LIEDOWN], s * 1.4)
			level = 1
		else:
			push([P.LIE2], s * 2)
			level = 2
	hold = HOLD[level]


func walk_to(px: float, py: float) -> bool:
	for k in 10:
		var x2 := px + ((randf() - 0.5) * k * 16 if k > 0 else 0.0)
		var y2 := py + ((randf() - 0.5) * k * 10 if k > 0 else 0.0)
		if spot_ok(x2, y2):
			tx = x2
			ty = y2
			mode = "walk"
			set_level(0)
			return true
	return false


func toast(key: String, text: String, every := 1e9) -> void:
	if clock - float(_toast_at.get(key, -1e9)) < every:
		return
	_toast_at[key] = clock
	if on_toast.is_valid():
		on_toast.call(text)


func _rest_decide() -> void:
	var r := randf()
	var h := home()
	var R := func(a: float, b: float) -> float: return a + randf() * (b - a)
	if clock - howl_at > R.call(80.0, 140.0) and level <= 1:
		howl()
		return
	if level == 0:
		if r < 0.45:
			var a := randf() * TAU
			var d: float = R.call(40.0, 150.0)
			if walk_to(h.x + cos(a) * d, h.y + sin(a) * d * 0.6):
				start_at = clock + 0.35
				return
		if r < 0.85:
			set_level(1)
			next = clock + R.call(5.0, 9.0)
			return
		next = clock + R.call(2.0, 4.0)
		return
	if level == 1:
		if r < 0.2:
			push([P.SCR0, P.SCR1, P.SCR2, P.SCR1, P.SCR2, P.SCR0], 0.15)
			next = q_end + R.call(2.0, 4.0)
			return
		if r < 0.55:
			set_level(2)
			next = clock + R.call(7.0, 12.0)
			return
		if r < 0.85:
			set_level(0)
			next = clock + R.call(1.5, 3.0)
			return
		push([P.SITUP], 1.6)
		next = q_end + R.call(2.0, 5.0)
		return
	if level == 2:
		if r < 0.3:
			set_level(3)
			next = clock + R.call(10.0, 18.0)
			return
		set_level(1)
		next = clock + R.call(4.0, 7.0)
		return
	set_level(2)
	next = clock + R.call(4.0, 8.0)


func howl() -> void:
	howl_at = clock
	set_level(0)
	q.clear()
	q_end = clock
	push([HOWL, HOWL + 1, HOWL + 2, HOWL + 2, HOWL + 3], 0.55)
	next = q_end + 2.0
	_snd_howl()


# loboCalm: domo de luar (acalma a chama do Jin; desfaz uma bola de fogo que venha nele)
func calm(short: bool) -> bool:
	if state != "here" or alpha < 0.5:
		return false
	if clock < dome_until - 0.3:
		return true
	mode = "rest"
	v = 0.0
	set_level(0)
	q.clear()
	q_end = clock
	if player:
		face(player.global_position.x - x, player.global_position.y - y)
	if short:
		push([DOME + 1, DOME + 2, DOME + 2, DOME + 3], 0.2)
	else:
		push([DOME, DOME + 1, DOME + 2, DOME + 2, DOME + 2, DOME + 2, DOME + 2, DOME + 2, DOME + 3], 0.36)
	dome_until = q_end
	next = q_end + 1.5
	for i in (1 if short else 4):
		waves.append({"t": clock + i * 0.7})
	_snd_chime()
	return true


static func smooth(a: float, b: float, val: float) -> float:
	var t := clampf((val - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# ---------- quadro (loboUpdate) ----------
func update(dt: float, view: Rect2) -> void:
	dt = minf(0.1, maxf(0.0, dt))
	clock += dt
	if hill == null or player == null:
		return
	var want := wanted()
	var h := home()
	var on_screen := h.x > view.position.x - 160 and h.x < view.end.x + 160 and h.y > view.position.y - 220 and h.y < view.end.y + 160
	var Pp: Vector2 = player.global_position
	if state == "absent":
		alpha = 0.0
		if want and (on_screen or Pp.distance_to(h) < 700):
			state = "arrive"
			seq = 0.0
			x = h.x
			y = h.y
			dir = 4
			shown_dir = 4
			dir_t = 4
			level = 0
			hold = P.STAND
			q.clear()
			q_end = clock
			mode = "rest"
			next = clock + 6.0
			howl_at = clock
		else:
			visible = false
			return
	if state != "depart" and not want and mode != "fight":
		state = "depart"
		seq = 0.0
	if motes.size() < 16:
		for i in range(motes.size(), 16):
			motes.append({"a": randf() * TAU, "r": (18 + randf() * 46) * K, "h": randf() * 90 * K, "s": 6 + randf() * 12, "amber": randf() < 0.45, "ph": randf() * TAU})
	for m in motes:
		m.h += m.s * dt * (2.4 if state == "arrive" else 1.0)
		m.a += dt * 0.35
		if m.h > 110 * K:
			m.h = 0.0
			m.r = (18 + randf() * 46) * K
			m.a = randf() * TAU
	while waves.size() > 0 and clock - float(waves[0].t) > 2.2:
		waves.pop_front()
	if state == "arrive":
		seq += dt
		alpha = smooth(1.0, 2.3, seq)
		if seq >= 2.3 and not howled:
			howled = true
			howl()
			state = "here"
	elif state == "depart":
		seq += dt
		alpha = 1.0 - smooth(0.3, 1.8, seq)
		if seq > 2.0:
			state = "absent"
			howled = false
			alpha = 0.0
			visible = false
			return
	elif mode == "fight":
		alpha = 1.0
	else:
		alpha = 1.0
		var top := jin_on_top()
		var dj := Pp.distance_to(Vector2(x, y))
		var bz := busy() or clock < dome_until
		if top and dj < 300:
			near_t += dt
			if not bz and mode != "walk":
				if clock - greet_at > 90 and not greeting:
					greeting = true
					var l := maxf(dj, 1.0)
					if not walk_to(Pp.x + (x - Pp.x) / l * 150, Pp.y + (y - Pp.y) / l * 95):
						greeting = false
						greet_at = clock
					else:
						start_at = clock + 0.5
				elif greeting:
					greeting = false
					greet_at = clock
					face(Pp.x - x, Pp.y - y)
					set_level(0)
					push([P.CROUCH, P.CROUCH, P.CROUCH, P.CROUCH], 0.4)
					hold = P.SIT
					level = 1
					next = q_end + 3.0
					toast("greet", "O Lobo de Âmbar Ancestral baixa a cabeça diante de Jin. Ele reconhece a sua linhagem.", 600)
				elif dj > 280:
					var l := maxf(dj, 1.0)
					if walk_to(Pp.x + (x - Pp.x) / l * 170, Pp.y + (y - Pp.y) / l * 105):
						start_at = clock + 0.6
				else:
					face(Pp.x - x, Pp.y - y)
					if clock >= next:
						if level == 0:
							set_level(1)
							next = clock + 6.0
						elif level == 1 and player.idle_t > 14.0:
							set_level(2)
							next = clock + 10.0
						elif level == 2 and player.moving:
							set_level(1)
							next = clock + 4.0
						else:
							next = clock + 2.0
		else:
			near_t = 0.0
			greeting = false
			if mode != "walk" and not bz:
				var dh := Vector2(x, y).distance_to(h)
				if dh > 200:
					if walk_to(h.x, h.y):
						start_at = clock + 0.4
				elif clock >= next:
					_rest_decide()
	if mode == "fight":
		if dir_t != dir:
			dir_t = dir
			dir_at = clock
		elif clock - dir_at >= 0.08:
			shown_dir = dir
		pose = P.STAND if fight_pose == null else int(fight_pose)
		breath = 0.0
		_draw_lobo()
		return
	if mode == "walk" and Vector2(tx - x, ty - y).length() < 3:
		mode = "rest"
		v = 0.0
		next = maxf(next, clock + 0.4)
	var cruise := 62.0 if mode == "walk" and clock >= start_at else 0.0
	v += clampf(cruise - v, -55 * dt, 55 * dt)
	var before := travel
	if v > 0.5 and mode == "walk":
		var dx := tx - x
		var dy := ty - y
		var l := maxf(Vector2(dx, dy).length(), 1.0)
		var s := minf(l, v * dt)
		var nx := x + dx / l * s
		var ny := y + dy / l * s
		if spot_ok(nx, ny):
			x = nx
			y = ny
			travel += s
			face(dx, dy)
		else:
			mode = "rest"
			v = 0.0
			greeting = false
	elif mode == "walk":
		face(tx - x, ty - y)
	if dir_t != dir:
		dir_t = dir
		dir_at = clock
	elif clock - dir_at >= 0.14:
		shown_dir = dir
	moving = travel > before and v > 2
	pose = passo() if moving else cur_frame()
	breath = 0.0 if moving else sin(clock * 2.1) * (0.6 if level >= 2 else 0.9)
	_draw_lobo()


# ---------- desenho (drawLobo) ----------
func passo() -> int:
	return ANDA + Wolves.passo(travel / VOLTA, shown_dir, _nq)


func frame() -> Array:
	return quadro(shown_dir, pose)


# [x, y, largura, altura, âncoraX, âncoraY, cabeçaX, cabeçaY, página]
func quadro(d: int, p: int) -> Array:
	if p < ANDA:
		return fr[d * 32 + p]
	var f := Wolves.quadro_anda(_anda, d, p - ANDA)
	return [f[0], f[1], f[2], f[3], f[4], f[5], float(f[4]) + (-float(f[6]) if d > 4 else float(f[6])), float(f[5]) + float(f[7]), 2]


func espelho() -> bool:
	return pose >= ANDA and shown_dir > 4


func _draw_lobo() -> void:
	visible = alpha > 0.005
	if not visible:
		return
	var f: Array = frame()
	var sq := 1.0 + breath * 0.006
	position = Vector2(x, y)
	var dx := -float(f[4])
	var dy := -z - float(f[5]) * sq
	for s in [_spr, _glow]:
		s.texture = pages[int(f[8])]
		s.region_rect = Rect2(f[0], f[1], f[2], f[3])
		s.flip_h = espelho()
		s.position = Vector2(dx, dy)
		s.scale = Vector2(1, sq)
	_spr.modulate.a = alpha
	var ga := sin(PI * minf(1.0, alpha)) * 0.75 if (state == "arrive" or state == "depart") else 0.0
	_glow.visible = ga > 0.02
	_glow.modulate.a = ga
	queue_redraw()
	_ground.queue_redraw()


func _draw() -> void:
	# sombra de contato
	var f: Array = frame()
	var w: float = f[2]
	var rx := minf(120.0, w * 0.36)
	var ry := 9.0 * K * 0.8
	draw_set_transform(Vector2(0, 1), 0, Vector2(1, ry / rx))
	draw_circle(Vector2.ZERO, rx, Color(10 / 255.0, 12 / 255.0, 22 / 255.0, 0.30 * alpha))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_ground() -> void:
	for wv in waves:
		var t := (clock - float(wv.t)) / 2.2
		if t < 0.0 or t > 1.0:
			continue
		var r := (30 + t * 150) * K * 0.75
		var pts := PackedVector2Array()
		for i in 49:
			var a := TAU * i / 48.0
			pts.append(Vector2(cos(a) * r, -4 + sin(a) * r * 0.42))
		_ground.draw_polyline(pts, Color(214 / 255.0, 226 / 255.0, 1, (1 - t) * 0.55), 2.2 * (1 - t) + 0.6, true)


# luzes por cima da escuridão da noite (drawLoboLights), chamadas por NightLights
func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	if not visible or alpha <= 0.005:
		return
	var f: Array = frame()
	var sq := 1.0 + breath * 0.006
	var dx := x - float(f[4])
	var dy := y - z - float(f[5]) * sq
	var w: float = f[2]
	var h: float = float(f[3]) * sq
	var hx := dx + float(f[6])
	var hy := dy + float(f[7]) * sq
	var pulse := 0.75 + 0.25 * sin(clock * 1.6)
	var body := (0.10 + 0.30 * night) * alpha * (0.85 + 0.15 * sin(clock * 1.3))
	nl.add_region(pages[int(f[8])], Rect2(f[0], f[1], f[2], f[3]), Rect2(dx, dy, w, h), body, false, espelho())
	nl.add_light(_tex.aura, Rect2(x - 95 * K, y - 34 * K, 190 * K, 68 * K), (0.22 + 0.38 * night) * alpha)
	var ha := (0.35 + 0.55 * night) * pulse * alpha
	nl.add_light(_tex.amber, Rect2(hx - 24, hy - 24, 48, 48), ha)
	nl.add_light(_tex.moon, Rect2(hx - 9, hy - 9, 18, 18), ha)
	for m in motes:
		var mx: float = x + cos(m.a) * m.r
		var my: float = y - m.h - 4 + sin(m.a) * m.r * 0.3
		var ff := sin(PI * m.h / (110 * K))
		var a := ff * (0.35 + 0.6 * night) * maxf(alpha, 0.6 if state == "arrive" else 0.0) * (0.6 + 0.4 * sin(clock * 3 + m.ph))
		nl.add_light(_tex.amber if m.amber else _tex.moon, Rect2(mx - 5, my - 5, 10, 10), a)
	var pa := 0.0
	if state == "arrive":
		pa = smooth(0, 0.9, seq) * (1 - smooth(2.2, 3.4, seq))
	elif state == "depart":
		pa = sin(PI * minf(1.0, seq / 1.8)) * 0.7
	if pa > 0.01:
		nl.add_light(_tex.pillar, Rect2(x - 90, y - 640, 180, 650), pa)
		nl.add_light(_tex.moon, Rect2(x - 150, y - 60, 300, 110), pa)
		nl.add_light(_tex.amber, Rect2(x - 60, y - 40, 120, 70), pa)
	if clock < dome_until + 0.4:
		var da := minf(1.0, (dome_until + 0.4 - clock) / 0.6)
		nl.add_light(_tex.moon, Rect2(x - 190, y - 34 * K - 170, 380, 320), da * 0.45)


# ---------- sons ----------
func _snd_howl() -> void:   # sfxLoboHowl: 330 -> 540 -> 400 Hz em 2,6 s com vibrato, harmônicos e eco
	var au := GameAudio.current
	if au == null:
		return
	au.howl()


func _snd_chime() -> void:   # sfxLoboChime: 784, 1175, 1568 Hz
	var au := GameAudio.current
	if au == null:
		return
	au.tone(784, 784, 1.4, 0.07, "sine")
	get_tree().create_timer(0.09).timeout.connect(func(): au.tone(1175, 1175, 1.4, 0.07, "sine"))
	get_tree().create_timer(0.18).timeout.connect(func(): au.tone(1568, 1568, 1.4, 0.07, "sine"))
