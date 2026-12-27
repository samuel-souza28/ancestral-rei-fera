class_name SmallLife
extends Node
# Grilos (addGriloItems/drawGrilo) e folhas caindo das árvores comuns (addFallingLeaves/drawFallingLeaf) da v508.
const GRILO_CW := 80.0
const GRILO_CH := 55.0
const GRILO_W := 40.0
const GRILO_H := 27.5
const GRILO_FEET := 0.915
const GRILO_COUNT := 8

var ysort: Node2D
var player: Node2D
var solar: Solar
var critters: BushesRabbits     # griloSpotOk = o mesmo teste de lugar dos coelhos
var visible_trees: Array = []
var wind_speed := 0.0
var leaves_on := true   # v510 addFallingLeaves: sem folhas caindo com a animação das árvores desligada
var wind_direction := 0.0
var view := Rect2()
var grilos: Array = []
var _grilo_tex: Texture2D
var _leaf_tex: Texture2D
var _meta := {}
var _leaf_pool: Array[Sprite2D] = []
var _t0 := Time.get_ticks_msec()


func _ready() -> void:
	_grilo_tex = load("res://assets/small/grilo.png")
	_leaf_tex = load("res://assets/small/leaves.png")
	_meta = JSON.parse_string(FileAccess.open("res://data/small.json", FileAccess.READ).get_as_text())


func _spot_ok(x: float, y: float) -> bool:
	return critters._grilo_spot_ok(x, y) if critters else true


func _place(g: Dictionary, min_d: float, max_d: float) -> bool:
	for k in 10:
		var a := randf() * TAU
		var d := min_d + randf() * (max_d - min_d)
		var x: float = player.global_position.x + cos(a) * d
		var y: float = player.global_position.y + sin(a) * d
		if _spot_ok(x, y):
			g.x = x
			g.y = y
			g.state = 0
			g.dir = randi() % 8
			return true
	return false


func _hop(g: Dictionary, clock: float, ang: float, dist: float, dur: float, height: float) -> bool:
	for k in 6:
		var a := ang + ((randf() - 0.5) * k * 0.9 if k > 0 else 0.0)
		var ex: float = g.x + sin(a) * dist
		var ey: float = g.y - cos(a) * dist
		if _spot_ok(ex, ey):
			g.state = 1
			if GameAudio.current and player:
				GameAudio.current.grilo_hop(Vector2(g.x, g.y).distance_to(player.global_position))
			g.t0 = clock
			g.dur = dur
			g.h = height
			g.sx = g.x
			g.sy = g.y
			g.ex = ex
			g.ey = ey
			g.dir = posmod(int(round(a / (PI / 4.0))), 8)
			return true
	return false


func _grilo_node(g: Dictionary) -> Node2D:
	if g.has("node"):
		return g.node
	var node := Node2D.new()
	var sh := Node2D.new()
	sh.draw.connect(func():
		var k: float = sh.get_meta("k", 1.0)
		_ellipse(sh, Vector2.ZERO, GRILO_W * 0.30 * k, GRILO_H * 0.12 * k, Color(8 / 255.0, 14 / 255.0, 6 / 255.0, 0.26 * k)))
	node.add_child(sh)
	var spr := Sprite2D.new()
	spr.texture = _grilo_tex
	spr.centered = false
	spr.region_enabled = true
	spr.scale = Vector2(GRILO_W / GRILO_CW, GRILO_H / GRILO_CH)
	node.add_child(spr)
	ysort.add_child(node)
	g.node = node
	g.sh = sh
	g.spr = spr
	return node


static func _ellipse(c: CanvasItem, center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	c.draw_colored_polygon(pts, col)


func update(v: Rect2) -> void:
	view = v
	if player == null:
		return
	var clock := (Time.get_ticks_msec() - _t0) * 0.001
	var px := player.global_position.x
	var py := player.global_position.y
	var vr := Vector2(view.size.x * 0.5, view.size.y * 0.5).length() + 48.0
	while grilos.size() < GRILO_COUNT:
		grilos.append({"x": 0.0, "y": 0.0, "state": -1, "dir": 4, "t0": 0.0, "dur": 0.5, "h": 0.0, "sx": 0.0, "sy": 0.0, "ex": 0.0, "ey": 0.0, "next": 0.0, "phase": randf() * 9.0})
	var far := (vr + 140.0) * (vr + 140.0)
	var thin := NightThin.on(solar)
	for g in grilos:
		var node := _grilo_node(g)
		node.visible = false
		if g.state < 0 or (g.x - px) * (g.x - px) + (g.y - py) * (g.y - py) > far:
			var first: bool = g.state < 0
			if critters and critters.livre.is_valid() and randf() > 0.12:
				continue
			if not _place(g, 110.0 if first else vr * 0.8, vr * 0.9 if first else vr * 0.98):
				continue
			g.next = clock + 2.0 + randf() * 6.0
		var z := 0.0
		var frame := 0
		if g.get("preso", false):
			pass
		elif g.state == 1:
			var p := minf(1.0, (clock - g.t0) / g.dur)
			if p < 0.18:
				frame = 1
			elif p < 0.82:
				var q := (p - 0.18) / 0.64
				frame = 2 if q < 0.25 else 3
				g.x = g.sx + (g.ex - g.sx) * q
				g.y = g.sy + (g.ey - g.sy) * q
				z = g.h * 4.0 * q * (1.0 - q)
			else:
				frame = 4
				g.x = g.ex
				g.y = g.ey
			if p >= 1.0:
				g.state = 0
				g.next = clock + 2.5 + randf() * 5.0
		else:
			var pd2: float = (g.x - px) * (g.x - px) + (g.y - py) * (g.y - py)
			if pd2 < 6400.0 * Insects.calma * Insects.calma:
				var away := atan2(g.x - px, -(g.y - py))
				if not _hop(g, clock, away + (randf() - 0.5) * 0.8, 55.0 + randf() * 35.0, 0.46, 16.0 + randf() * 8.0):
					g.next = clock + 0.4
			elif clock >= g.next:
				if not _hop(g, clock, randf() * TAU, 22.0 + randf() * 30.0, 0.40, 9.0 + randf() * 6.0):
					g.next = clock + 1.5
			if g.state == 0:
				var c := fmod(clock + g.phase, 3.4)
				frame = 1 if c < 0.16 else 0
		if (g.x - px) * (g.x - px) + (g.y - py) * (g.y - py) > vr * vr:
			continue
		if g.x + GRILO_W < view.position.x or g.x - GRILO_W > view.end.x or g.y < view.position.y - 10 or g.y - GRILO_H - z > view.end.y:
			continue
		if thin and not NightThin.keep(g):
			continue
		node.visible = true
		var x := roundf(g.x)
		var y := roundf(g.y)
		node.position = Vector2(g.x, g.y)
		var k := maxf(0.45, 1.0 - z / 40.0)
		g.sh.position = Vector2(x, y) - node.position
		g.sh.set_meta("k", k)
		g.sh.queue_redraw()
		var row := (12 - int(g.dir)) % 8
		g.spr.region_rect = Rect2(frame * GRILO_CW, row * GRILO_CH, GRILO_CW, GRILO_CH)
		g.spr.position = Vector2(roundf(x - GRILO_W / 2.0), roundf(y - GRILO_H * GRILO_FEET - z)) - node.position
	_update_leaves(clock)


func _update_leaves(clock: float) -> void:
	var used := 0
	if not leaves_on:
		for sp in _leaf_pool:
			sp.visible = false
		return
	var style_of: Array = _meta.TREE_FALL_STYLE
	var counts: Array = _meta.TREE_FALL_COUNTS
	var cycles: Array = _meta.TREE_FALL_CYCLE
	var durs: Array = _meta.TREE_FALL_DURATION
	for t in visible_trees:
		var v := int(t.v)
		if v >= style_of.size():
			continue
		var style := int(style_of[v])
		var count := int(counts[v])
		if style < 0 or count <= 0:
			continue
		var cycle: float = cycles[v]
		var duration: float = durs[v]
		var phase: float = t.get("lp", 0.0)
		var angle := deg_to_rad(wind_direction + 180.0) if wind_speed > 0.0 else 0.20 + sin(clock * 0.065) * 0.24
		var base_speed := clampf(wind_speed * 1.7, 10.0, 27.0) if wind_speed > 0.0 else 12.0 + 2.0 * sin(clock * 0.19 + phase * 6.0)
		var wind_x := cos(angle) * base_speed
		var wind_y := sin(angle) * base_speed
		var tx: float = t.x
		var ty: float = t.y
		var tw: float = t.w
		var th: float = t.h
		for k in count:
			var seed := Insects.hash01(int(tx + k * 37), int(ty - k * 53), 71931 + v * 997)
			var elapsed := fposmod(clock + phase * cycle + k * cycle / count + seed * cycle * 0.17, cycle)
			if elapsed >= duration:
				continue
			var p := elapsed / duration
			var start_x := tx + (seed - 0.5) * tw * 0.48
			var start_y := ty - th * (0.52 + seed * 0.13)
			var fall := th * (0.43 + seed * 0.14)
			var gust := 0.82 + 0.18 * sin(clock * 0.31 + phase * 7.0 + k)
			var flutter := sin(elapsed * (1.35 + seed * 0.55) + phase * 9.0 + k * 2.1) * (4.0 + 10.0 * p)
			var wx := start_x + wind_x * elapsed * gust + flutter
			var wy := start_y + fall * (0.55 * p + 0.45 * p * p) + wind_y * elapsed * 0.36 + sin(elapsed * 1.1 + seed * 8.0) * 3.0 * p
			if wx < view.position.x - 12 or wx > view.end.x + 12 or wy < view.position.y - 12 or wy > view.end.y + 12:
				continue
			var orient := int(floor(fposmod(elapsed * 0.62 + seed * 4.0 + sin(elapsed * 0.8 + phase * 5.0) * 0.16, 4.0)))
			var alpha := clampf(minf(p / 0.11, (1.0 - p) / 0.17), 0.0, 1.0)
			while _leaf_pool.size() <= used:
				var s := Sprite2D.new()
				s.texture = _leaf_tex
				s.centered = false
				s.region_enabled = true
				ysort.add_child(s)
				_leaf_pool.append(s)
			var s := _leaf_pool[used]
			used += 1
			s.visible = true
			s.position = Vector2(wx, wy)
			s.offset = Vector2(roundf(wx) - 4.0 - wx, roundf(wy) - 4.0 - wy)
			s.region_rect = Rect2(orient * 9, style * 9, 9, 9)
			s.modulate.a = alpha
	for i in range(used, _leaf_pool.size()):
		_leaf_pool[i].visible = false


# sombra dos grilos no chão (GSH) e escurecer na sombra das árvores
func gsh_cast(sp: ShadowPass) -> void:
	for g in grilos:
		if not g.has("node") or not g.node.visible:
			continue
		sp.add_sprite(g.spr, g.spr, g.y)
		sp.add_owner(g.spr, g.x, g.y, [g.spr])
