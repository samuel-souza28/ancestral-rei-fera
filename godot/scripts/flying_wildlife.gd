class_name FlyingWildlife
extends Node
# Aves e morcegos da v508 (prepareFlyingWildlifePopulation/flyingWildlifePose/drawFlyingWildlife):
# passarinhos e corujas pousam na copa (só aparecem com a árvore), decolam, dão uma volta e pousam;
# garças ficam na água rasa, bicando; morcegos e corujas só de noite. Fogem quando o Jin chega perto.
const PASSARO := ["blueBird", "greenBird", "goldBird", "brownBird"]
const BATE := 32.0                 # passarinho: folha do vídeo, 12 quadros de 160 (0-2 pousado, 3-11 um bater de asas) x 5 vistas; as outras três são espelho
const SHEETS := {"blueBird": "blueSongbirdAtlas", "greenBird": "greenSongbirdAtlas", "goldBird": "goldSongbirdAtlas", "brownBird": "brownSongbirdAtlas", "heron": "heronAtlas", "owl": "forestOwlAtlas", "bat": "batAtlas"}

var ysort: Node2D
var player: Node2D
var solar: Solar
var river: River
var visible_trees: Array = []
var fruit: FruitTrees = null
var view := Rect2()
var list: Array = []
var _defs := {}
var _tex := {}
var _pool: Array = []
var _wade_mat: ShaderMaterial
var _contact_tex: Texture2D
var _blob_tex: Texture2D
var _t0 := Time.get_ticks_msec()


func _ready() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.open("res://data/fly.json", FileAccess.READ).get_as_text())
	list = j.list
	_defs = j.defs
	for k in SHEETS:
		_tex[k] = load("res://assets/fly/%s.png" % SHEETS[k])
	_wade_mat = ShaderMaterial.new()
	_wade_mat.shader = load("res://scripts/wade.gdshader")
	_contact_tex = ShadowPass._contact_texture(46)
	_blob_tex = Insects._radial(48, [[0.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.9)], [0.6, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.45)], [1.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.0)]])


static func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3 - 2 * t)


static func water_dir(vx: float, vy: float) -> int:
	var angle := fposmod(atan2(vy, vx) + TAU, TAU)
	return (int(round(angle / (PI / 4.0))) + 2) % 8


static func _smooth_dir(a: Dictionary, vx: float, vy: float, clock: float) -> int:
	if Vector2(vx, vy).length() < 0.9:
		return a.rdir
	var target := water_dir(vx, vy)
	var current: int = a.rdir
	if target == current:
		a.cand = -1
		return current
	if a.cand < 0:
		a.cand_since = clock - 0.04
	a.cand = target
	if clock - a.cand_since > (0.05 if absi(posmod(target - current + 4, 8) - 4) >= 2 else 0.14):      # meia-volta é rápida
		var delta := posmod(target - current + 4, 8) - 4
		a.rdir = posmod(current + (-1 if delta < 0 else 1), 8)
		a.cand_since = clock
		if a.rdir == target:
			a.cand = -1
	return a.rdir


func _pose(a: Dictionary, clock: float) -> Dictionary:
	var d: Dictionary = _defs[a.species]
	var period: float = d.rest + d.takeoff + d.flight + d.landing
	var phase := fposmod(clock + a.phase, period)
	var x: float = a.homeX
	var y: float = a.homeY
	var lift := 0.0
	var frame := 0
	var dir: int = a.perchDir
	var state := "rest"
	if phase < d.rest:
		frame = posmod(int(floor((clock + a.flapOffset) * 0.7)), 3)
		if a.species == "heron":
			var k := fposmod(clock + a.flapOffset * 3.0, 4.6)
			if k > 3.95:
				frame = 3
				state = "strike"
	elif phase < d.rest + d.takeoff:
		var t: float = (phase - d.rest) / d.takeoff
		var e := _ease(t)
		x = lerpf(a.homeX, a.launchX, e)
		y = lerpf(a.homeY, a.launchY, e)
		lift = d.altitude * e
		frame = 3 + mini(2, int(floor(t * 3)))
		state = "takeoff"
	elif phase < d.rest + d.takeoff + d.flight:
		var t: float = (phase - d.rest - d.takeoff) / d.flight
		var th := t * TAU
		var r: float = d.rangeX * a.rangeScale
		var ry: float = d.rangeY * a.rangeScale
		x = a.launchX + r * sin(th)
		y = a.launchY - ry * (1 - cos(th)) * 0.5
		lift = d.altitude + sin(th * 2 + a.flapOffset) * 5
		frame = 6 + [0, 1, 2, 1][posmod(int(floor((clock + a.flapOffset) * d.fps)), 4)]
		state = "flight"
	else:
		var t: float = (phase - d.rest - d.takeoff - d.flight) / d.landing
		var e := _ease(t)
		x = lerpf(a.launchX, a.homeX, e)
		y = lerpf(a.launchY, a.homeY, e)
		lift = d.altitude * (1 - e)
		frame = 9 + mini(2, int(floor(t * 3)))
		state = "landing"
	if state in ["takeoff", "flight", "landing"] and a.species in PASSARO:
		frame = _asa(a, clock)
	return {"x": x, "y": y, "lift": lift, "frame": frame, "dir": dir, "state": state}


static func _asa(a: Dictionary, clock: float) -> int:
	return 3 + posmod(int(floor((clock + a.flapOffset) * BATE)), 9)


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
		return {"t": -1.0}
	var t: float = clock - e.scare_at
	if t < 0 or t > 4.2:
		return {"t": t, "k": 0.0, "x": 0.0, "y": 0.0, "lift": 0.0}
	var k := Insects._sst(0, 1, t) * (1.0 - Insects._sst(2.2, 4.2, t))
	return {"x": e.sdx * dist * k, "y": e.sdy * dist * k * 0.6, "lift": lift * k, "t": t, "k": k}


func _node(i: int) -> Dictionary:
	while _pool.size() <= i:
		var node := Node2D.new()
		var contact := Sprite2D.new()
		contact.texture = _contact_tex
		node.add_child(contact)
		var blob := Sprite2D.new()
		blob.texture = _blob_tex
		blob.centered = false
		blob.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		node.add_child(blob)
		var legs := Node2D.new()
		node.add_child(legs)
		legs.draw.connect(_draw_legs.bind(legs))
		var spr := Sprite2D.new()
		spr.centered = false
		spr.region_enabled = true
		spr.material = _wade_mat
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		node.add_child(spr)
		ysort.add_child(node)
		_pool.append({"node": node, "spr": spr, "contact": contact, "blob": blob, "legs": legs})
	return _pool[i]


func update(v: Rect2) -> void:
	view = v
	if player == null:
		return
	var clock := (Time.get_ticks_msec() - _t0) * 0.001
	var s: Dictionary = solar.state if solar else {}
	var nightness := clampf(float(s.get("nightness", 0.0)), 0.0, 1.0)
	var daylight: float = s.get("daylight", 1.0)
	var moon_vis: float = s.get("moonVisibility", 0.0)
	var shadow_op := 0.0
	var moon := false
	if not Solar.lighting:
		pass
	elif daylight > 0.02:
		shadow_op = s.get("shadowOpacity", 0.0)
	elif moon_vis > 0.02:
		shadow_op = 0.30 * moon_vis
		moon = true
	var px := player.global_position.x
	var py := player.global_position.y
	var vr := Vector2(view.size.x * 0.5, view.size.y * 0.5).length() + 48.0
	var vis_keys := {}
	for t in visible_trees:
		vis_keys["%d,%d" % [int(t.x), int(t.y)]] = true
	var used := 0
	var thin := NightThin.on(solar)
	for a in list:
		if not a.has("rdir"):
			a.rdir = int(a.perchDir)
			a.cand = -1
			a.cand_since = 0.0
		var d: Dictionary = _defs[a.species]
		var is_night: bool = d.night
		if not a.has("on"):
			a.on = nightness > 0.5 if is_night else nightness < 0.5
		if is_night:
			if nightness > 0.6:
				a.on = true
			elif nightness < 0.4:
				a.on = false
		else:
			if nightness < 0.4:
				a.on = true
			elif nightness > 0.6:
				a.on = false
		if not a.on:
			continue
		if a.tree != null and not vis_keys.has("%d,%d" % [int(a.tree.x), int(a.tree.y)]):
			continue
		var pose := _pose(a, clock)
		var size: float = a.size
		var sc := _scare(a, clock, pose.x, pose.y, 80.0 if a.species == "bat" else 100.0, 40.0 if a.species == "bat" else 80.0, 26.0, 4.5)
		if sc.t >= 0 and sc.has("k"):
			pose.x += sc.x
			pose.y += sc.y
			pose.lift += sc.lift
		var draw_y: float = pose.y - pose.lift
		# a cabeça vai na frente: o lado sai do que se vê na tela, contando subida, descida e a volta depois do susto
		var an := _pose(a, clock - 0.05)
		var su := Vector2(sc.x, sc.y - sc.lift) if sc.t >= 0.0 else Vector2.ZERO
		var ve := (Vector2(pose.x, draw_y) - su - Vector2(an.x, an.y - an.lift)) / 0.05
		var ds: float = clock - float(a.get("su_t", -9.0))
		var novo: bool = ds > 0.3 or not a.has("su")
		if not novo and ds > 0.0001:
			ve += (su - (a.su as Vector2)) / ds
		a.su = su
		a.su_t = clock
		if ve.length() > 7.0:
			if novo:
				a.rdir = water_dir(ve.x, ve.y)
			pose.dir = _smooth_dir(a, ve.x, ve.y, clock)
		elif pose.state == "rest":                     # pousou: vira para o lado de descanso, sem pulo
			if clock - float(a.cand_since) > 0.2 and int(a.rdir) != int(a.perchDir):
				a.rdir = posmod(int(a.rdir) + (-1 if posmod(int(a.perchDir) - int(a.rdir) + 4, 8) - 4 < 0 else 1), 8)
				a.cand_since = clock
			pose.dir = a.rdir
		else:
			pose.dir = a.rdir
		if pose.state in ["rest", "strike"] and su.length() > 2.0:      # assustou: sai batendo as asas, não desliza de asas fechadas
			pose.state = "flight"
			pose.frame = _asa(a, clock) if a.species in PASSARO else 6 + [0, 1, 2, 1][posmod(int(floor((clock + a.flapOffset) * d.fps)), 4)]
		if (pose.x - px) * (pose.x - px) + (pose.y - py) * (pose.y - py) > vr * vr:
			continue
		if pose.x + size < view.position.x or pose.x - size > view.end.x or draw_y + size * 0.2 < view.position.y or draw_y - size > view.end.y:
			continue
		a.tela = Vector2(pose.x, draw_y)
		a.tela_t = clock
		a.tela_dir = pose.dir
		var wading: bool = a.tree == null and pose.lift < 2 and river != null and river.zone_at(pose.x, pose.y) <= 3
		var sort_y: float = (float(a.tree.get("sy", a.tree.y)) + 1.0) if a.tree != null else pose.y + 1.0
		if fruit and a.species != "heron":
			fruit.note_flyer(pose.x, draw_y)
		if thin and not NightThin.keep(a):
			continue
		var e := _node(used)
		used += 1
		var node: Node2D = e.node
		node.visible = true
		node.position = Vector2(pose.x, sort_y)
		var feet: float = a.feetFrac
		var sink := roundf(size * 0.035) if wading else 0.0
		var x := roundf(pose.x - size / 2.0)
		var y := roundf(draw_y - size * feet) + sink
		var frame: int = _heron_frame(a, pose, clock) if a.species == "heron" else int(pose.frame)
		var spr: Sprite2D = e.spr
		spr.texture = _tex[a.species]
		var passaro: bool = a.species in PASSARO
		var cel := 160 if passaro else 128
		var lin := int(pose.dir)
		spr.flip_h = passaro and lin > 4
		if spr.flip_h:
			lin = 8 - lin
		spr.region_rect = Rect2(frame * cel, lin * cel, cel, cel)
		spr.scale = Vector2(size / 128.0, size / 128.0)
		spr.position = Vector2(x, y) - node.position - (Vector2(16, 16) * size / 128.0 if passaro else Vector2.ZERO)
		spr.self_modulate = Color(feet - 0.09, 1.0 if wading else 0.0, 0, 1)
		# sombras no chão das aves que não estão na copa (garça)
		var contact: Sprite2D = e.contact
		var blob: Sprite2D = e.blob
		var show_sh := a.tree == null and shadow_op > 0.0
		contact.visible = show_sh and not (pose.lift > 0)
		blob.visible = show_sh
		if show_sh:
			var gx: float = pose.x
			var gy: float = pose.y
			var cw := size * 0.30
			contact.scale = Vector2(cw * 0.5 / 46.0, cw * 0.5 / 46.0)
			contact.position = Vector2(roundf(gx), roundf(gy)) - node.position
			contact.modulate.a = 0.34 * (0.5 if moon else 1.0) * (0.6 if wading else 1.0)
			var rx := size * 0.22
			var ry := size * 0.07
			var by := gy + size * (1.0 - feet)
			blob.position = Vector2(roundf(gx - rx), roundf(by - ry)) - node.position
			blob.scale = Vector2(roundf(rx * 2) / 48.0, maxf(1.0, roundf(ry * 2)) / 48.0)
			blob.modulate.a = minf(1.0, shadow_op * (0.36 if wading else 0.72))
		# patas (drawWalkLegs): só passarinhos e corujas/morcegos pousados
		var legs: Node2D = e.legs
		var show_legs: bool = pose.lift <= 3 and a.species != "heron" and not passaro      # o passarinho do vídeo já tem patas
		legs.visible = show_legs
		if show_legs:
			var now := clock
			var dtl: float = maxf(0.001, now - float(a.get("leg_t", now)))
			var sp := Vector2(pose.x - float(a.get("leg_x", pose.x)), draw_y - float(a.get("leg_y", draw_y))).length() / dtl
			a.leg_t = now
			a.leg_x = pose.x
			a.leg_y = draw_y
			var rate := (3.0 + minf(sp, 60.0) * 0.14) if sp > 2 else 2.2
			a.leg_ph = float(a.get("leg_ph", 0.0)) + rate * minf(dtl, 0.1)
			legs.set_meta("p", [x - node.position.x, y - node.position.y, size, feet, float(a.leg_ph)])
			legs.queue_redraw()
	for i in range(used, _pool.size()):
		_pool[i].node.visible = false


func _heron_frame(a: Dictionary, pose: Dictionary, clock: float) -> int:
	if pose.state != "rest":
		return pose.frame
	var now := clock
	var dt: float = maxf(0.001, now - float(a.get("hw_t", now)))
	var sp := Vector2(pose.x - float(a.get("hw_x", pose.x)), pose.y - float(a.get("hw_y", pose.y))).length() / dt
	a.hw_t = now
	a.hw_x = pose.x
	a.hw_y = pose.y
	if sp <= 2:
		return 0
	a.hw_ph = float(a.get("hw_ph", 0.0)) + (2.2 + minf(sp, 60.0) * 0.05) * minf(dt, 0.1)
	return int(floor(a.hw_ph)) % 2


func _draw_legs(c: Node2D) -> void:
	if not c.has_meta("p"):
		return
	var p: Array = c.get_meta("p")
	var x: float = p[0]
	var y: float = p[1]
	var size: float = p[2]
	var feet: float = p[3]
	var ph0: float = p[4]
	var cx := x + size * 0.5
	var feet_y := y + size * feet
	var leg_len := size * 0.13
	var hx := size * 0.06
	var stride := size * 0.05
	var lift := leg_len * 0.35
	var col := Color("#d69a2d")
	col.a = 0.95
	for sd in [-1.0, 1.0]:
		var ph: float = ph0 + (PI if sd > 0 else 0.0)
		var hip := Vector2(cx + sd * hx, feet_y - leg_len)
		var f := Vector2(hip.x + sin(ph) * stride, feet_y - maxf(0.0, cos(ph)) * lift)
		c.draw_line(hip, f, col, 1.3, true)
		c.draw_line(f, f + Vector2(size * 0.035, 0.6), col, 1.3, true)
