class_name Squirrels
extends Node
# Esquilos da v508 (addSquirrelItems/drawSquirrel): 4 esquilos em volta do Jin. Fogem dele correndo para o
# buraco da árvore de âmbar (variante 10) mais próxima, sobem pelas raízes e se escondem; são curiosos
# (chegam a 150 px e ficam olhando) e às vezes sobem para andar no galho.
# (Comer frutos entra junto com os frutos que somem e voltam.)
const SQ_CELL := 64.0
const SQ_W := 30.0
const SQ_COUNT := 4
const SQ_WALK := 40.0
const SQ_RUN := 95.0
const SQ_HOLE_U := 245.5
const SQ_HOLE_V := 317.3
const SQ_TREE_W0 := 474.0
const SQ_TREE_H0 := 466.0
const SQ_CLIMB := 40.0
const SQ_ROOT_UP := [[0.507, 0.846], [0.507, 0.807], [0.509, 0.768], [0.514, 0.727]]
const SQ_BRANCH := [[0.486, 0.617], [0.464, 0.553], [0.507, 0.493], [0.563, 0.457], [0.631, 0.457], [0.685, 0.482]]

var ysort: Node2D
var player: Node2D
var solar: Solar
var critters: BushesRabbits
var fruit: FruitTrees = null
var trees: Array = []
var view := Rect2()
var list: Array = []
var _holes: Array = []
var _tex: Texture2D
var _t0 := Time.get_ticks_msec()


func _ready() -> void:
	_tex = load("res://assets/small/squirrel.png")
	for t in trees:
		if int(t.v) != 10:
			continue
		var sc: float = float(t.w) / SQ_TREE_W0
		_holes.append({"t": t, "x": float(t.x) - float(t.w) / 2.0 + SQ_HOLE_U * sc, "y": float(t.y) - float(t.h) + SQ_HOLE_V * sc, "base": float(t.get("sy", t.y))})


func _spot_ok(x: float, y: float) -> bool:
	if critters == null:
		return true
	return critters._grilo_spot_ok(x, y) and not critters._near_fruit_base(x, y, 34, 14) and not critters._rab_near_bush(x, y, 24)


static func _w(t: Dictionary, fx: float, fy: float) -> Vector2:
	return Vector2(float(t.x) - float(t.w) / 2.0 + fx * float(t.w), float(t.y) - float(t.h) + fy * float(t.h))


static func _ground(t: Dictionary) -> Vector2:
	return _w(t, 0.507, 0.873) + Vector2(0, 6)


static func _hole_path(t: Dictionary) -> Array:
	var pts := [_ground(t)]
	for p in SQ_ROOT_UP:
		pts.append(_w(t, p[0], p[1]))
	pts.append(_w(t, SQ_HOLE_U / SQ_TREE_W0, SQ_HOLE_V / SQ_TREE_H0))
	return pts


static func _branch_path(t: Dictionary) -> Array:
	var up := _hole_path(t).slice(0, -1)
	var b: Array = []
	for p in SQ_BRANCH:
		b.append(_w(t, p[0], p[1]))
	var out := up + b
	for i in range(b.size() - 2, -1, -1):
		out.append(b[i])
	for i in range(up.size() - 1, -1, -1):
		out.append(up[i])
	return out


func _start_trip(r: Dictionary, kind: String) -> void:
	var t: Dictionary = r.hT
	r.path = _hole_path(t) if kind == "hole" else _branch_path(t)
	r.pi = 1
	r.path_end = "hole" if kind == "hole" else "ground"
	r.state = 6
	r.go_hole = false
	r.go_branch = false


func _nearest_hole(x: float, y: float, max_d: float, jx: float, jy: float, clock: float):
	var best = null
	var bd := max_d * max_d
	for h in _holes:
		if float(h.t.get("sq_cool", 0.0)) > clock:
			continue
		var dx: float = h.x - x
		var dy: float = h.y - y
		var d := dx * dx + dy * dy
		if d > bd:
			continue
		if dx * (x - jx) + dy * (y - jy) <= 0:
			continue
		best = h
		bd = d
	return best


# sqPickFood: perto de uma frutífera (até 380 px) com fruto à vista, vai até a base para comer
func _pick_food(r: Dictionary) -> bool:
	if fruit == null:
		return false
	var tries := 0
	for ft in fruit.trees:
		tries += 1
		if tries > 61:
			break
		if Vector2(ft.x - r.x, ft.y - r.y).length() > 380.0:
			continue
		var f = null
		for q in fruit.fruits_of(ft):
			if not q.gone and q.eat_start == 0.0:
				f = q
				break
		if f == null or randf() < 0.5:
			continue
		var tx: float = ft.x + (randf() - 0.5) * 50.0
		var ty: float = ft.y + 12.0
		if not _spot_ok(tx, ty):
			continue
		r.state = 1
		r.go_hole = false
		r.go_branch = false
		r.curious = false
		r.tx = tx
		r.ty = ty
		r.fruit = f
		return true
	return false


func _flee(r: Dictionary, clock: float) -> void:
	if r.get("fruit") != null:
		r.fruit.eat_start = 0.0
		r.fruit = null
	r.state = 4
	r.curious = false
	r.go_branch = false
	var px := player.global_position.x
	var py := player.global_position.y
	var h = _nearest_hole(r.x, r.y, 320, px, py, clock)
	if h != null:
		r.go_hole = true
		r.hT = h.t
		var g := _ground(h.t)
		r.tx = g.x
		r.ty = g.y
		return
	r.go_hole = false
	var ang := atan2(r.y - py, r.x - px)
	for k in [0.0, 0.5, -0.5, 1.0, -1.0]:
		var a: float = ang + k
		var tx: float = r.x + cos(a) * 150.0
		var ty: float = r.y + sin(a) * 150.0
		if _spot_ok(tx, ty):
			r.tx = tx
			r.ty = ty
			return
	r.tx = r.x + cos(ang) * 60.0
	r.ty = r.y + sin(ang) * 60.0


func _place(r: Dictionary, min_d: float, max_d: float) -> bool:
	for k in 12:
		var a := randf() * TAU
		var d := min_d + randf() * (max_d - min_d)
		var x: float = player.global_position.x + cos(a) * d
		var y: float = player.global_position.y + sin(a) * d
		if _spot_ok(x, y):
			r.x = x
			r.y = y
			return true
	return false


func update(v: Rect2) -> void:
	view = v
	if player == null:
		return
	var clock := (Time.get_ticks_msec() - _t0) * 0.001
	var px := player.global_position.x
	var py := player.global_position.y
	var vr := Vector2(view.size.x * 0.5, view.size.y * 0.5).length() + 48.0
	while list.size() < SQ_COUNT:
		var spr := Sprite2D.new()
		spr.texture = _tex
		spr.centered = false
		spr.region_enabled = true
		spr.scale = Vector2(SQ_W / SQ_CELL, SQ_W / SQ_CELL)
		spr.visible = false
		ysort.add_child(spr)
		list.append({"x": 0.0, "y": 0.0, "state": -1, "tx": 0.0, "ty": 0.0, "vx": 1.0, "vy": 0.0, "lastT": clock, "next": 0.0,
			"hide_until": 0.0, "go_hole": false, "go_branch": false, "hT": null, "watch_until": 0.0, "curious": false, "fruit": null, "eat_until": 0.0,
			"path": null, "pi": 0, "path_end": "", "spr": spr})
	var far := (vr + 140.0) * (vr + 140.0)
	var flee_r2 := 120.0 * 120.0
	var cur_r2 := 230.0 * 230.0
	for r in list:
		var spr: Sprite2D = r.spr
		spr.visible = false
		var dt := minf(0.1, maxf(0.0, clock - r.lastT))
		r.lastT = clock
		var dj2: float = (r.x - px) * (r.x - px) + (r.y - py) * (r.y - py)
		if r.state < 0 or (r.state != 3 and r.state != 6 and dj2 > far):
			var first: bool = r.state < 0
			if not _place(r, 120.0 if first else vr * 0.8, vr * 0.9 if first else vr * 0.98):
				continue
			r.state = 0
			r.next = clock + 2.0 + randf() * 3.0
			r.curious = false
		if r.state == 3:
			if clock < r.hide_until:
				continue
			if dj2 < 170.0 * 170.0 and clock < r.hide_until + 12.0:
				continue
			var path := _hole_path(r.hT)
			path.reverse()
			r.path = path
			r.pi = 1
			r.path_end = "ground"
			r.x = path[0].x
			r.y = path[0].y
			r.state = 6
			r.hT.sq_cool = clock + 15.0
		if r.state != 3 and r.state != 4 and r.state != 6 and dj2 < flee_r2:
			_flee(r, clock)
		if r.state == 4 and not r.go_hole and dj2 > 260.0 * 260.0:
			r.state = 0
		if r.state == 4 or r.state == 1:
			var sp := SQ_RUN if r.state == 4 else SQ_WALK
			var dx: float = r.tx - r.x
			var dy: float = r.ty - r.y
			var d := maxf(0.000001, Vector2(dx, dy).length())
			if d <= sp * dt + 1.0:
				r.x = r.tx
				r.y = r.ty
				if r.go_hole and r.state == 4:
					_start_trip(r, "hole")
				elif r.go_branch and r.state == 1:
					_start_trip(r, "branch")
				elif r.state == 4:
					r.state = 0
					r.next = clock + 1.2
				elif r.curious:
					r.state = 5
					r.curious = false
					r.watch_until = clock + 2.0 + randf() * 2.0
				elif r.get("fruit") != null:
					r.state = 2
					r.eat_until = clock + FruitTrees.FRUIT_EAT_MS / 1000.0
					r.fruit.eat_start = FruitTrees.now_ms()
				else:
					r.state = 0
					r.next = clock + 1.0 + randf() * 2.0
			else:
				var nx: float = r.x + dx / d * sp * dt
				var ny: float = r.y + dy / d * sp * dt
				r.vx = dx / d
				r.vy = dy / d
				if r.go_hole or r.go_branch or (player.creature_free(nx, ny) and player._feet_within(nx, ny)):
					r.x = nx
					r.y = ny
				else:
					r.state = 0
					r.next = clock + 0.4
		elif r.state == 6:
			var step := SQ_CLIMB * dt
			var path: Array = r.path
			while step > 0 and r.pi < path.size():
				var p: Vector2 = path[r.pi]
				var ddx: float = p.x - r.x
				var ddy: float = p.y - r.y
				var dd := maxf(0.000001, Vector2(ddx, ddy).length())
				if dd <= step:
					r.x = p.x
					r.y = p.y
					step -= dd
					r.pi += 1
				else:
					r.x += ddx / dd * step
					r.y += ddy / dd * step
					r.vx = ddx / dd
					r.vy = ddy / dd
					step = 0
			if r.pi >= path.size():
				if r.path_end == "hole":
					r.state = 3
					r.hide_until = clock + 5.0 + randf() * 5.0
					r.hT.sq_cool = clock + 60.0
					r.path = null
				else:
					r.state = 0
					r.next = clock + 1.2
					r.path = null
		elif r.state == 2:
			if r.get("fruit") == null or r.fruit.gone or clock >= r.eat_until:
				if r.get("fruit") != null:
					r.fruit.eat_start = 0.0
				r.fruit = null
				r.state = 0
				r.next = clock + 1.0 + randf() * 2.0
		elif r.state == 5:
			if dj2 < flee_r2:
				r.state = 0
			else:
				var jx: float = px - r.x
				var jd := maxf(1.0, Vector2(jx, py - r.y).length())
				r.vx = jx / jd
				r.vy = 0.0
				if clock >= r.watch_until:
					r.state = 0
		elif r.state == 0:
			if clock >= r.next:
				if dj2 < cur_r2 and randf() < 0.35:
					var dx: float = px - r.x
					var dy: float = py - r.y
					var d := maxf(1.0, Vector2(dx, dy).length())
					if d <= 150.0:
						r.state = 5
						r.watch_until = clock + 2.0 + randf() * 2.0
					else:
						r.state = 1
						r.curious = true
						var k := (d - 150.0) / d
						r.tx = r.x + dx * k
						r.ty = r.y + dy * k
				else:
					var bt = null
					var bd := 300.0 * 300.0
					for h in _holes:
						var d2: float = (h.x - r.x) * (h.x - r.x) + (h.y - r.y) * (h.y - r.y)
						if d2 < bd and float(h.t.get("sq_cool", 0.0)) <= clock:
							bd = d2
							bt = h.t
					if bt != null and randf() < 0.3:
						var g := _ground(bt)
						r.hT = bt
						r.go_branch = true
						r.state = 1
						r.tx = g.x
						r.ty = g.y
						r.curious = false
					elif not _pick_food(r):
						var a := randf() * TAU
						var dd := 40.0 + randf() * 50.0
						var tx: float = r.x + cos(a) * dd
						var ty: float = r.y + sin(a) * dd
						if _spot_ok(tx, ty):
							r.state = 1
							r.tx = tx
							r.ty = ty
							r.curious = false
						else:
							r.next = clock + 0.5
		if r.state == 3:
			continue
		if r.x + SQ_W < view.position.x or r.x - SQ_W > view.end.x or r.y < view.position.y - 20 or r.y - SQ_W > view.end.y:
			continue
		var moving: bool = r.state == 4 or r.state == 1 or r.state == 6
		var frame := (1 + int(floor(clock * 11)) % 5) if moving else (int(floor(clock * 2.5)) % 2 if r.state == 2 else 0)
		var row := 1 if absf(r.vx) >= absf(r.vy) else (0 if r.vy > 0 else 2)
		var mirror: bool = row == 1 and r.vx < 0
		var sort_y: float = r.y
		if r.state == 6 and r.hT != null:
			sort_y = float(r.hT.get("sy", r.hT.y)) + 1.0
		else:
			for h in _holes:
				if Vector2(h.x - r.x, h.y - r.y).length() < 60.0:
					sort_y = maxf(r.y, float(h.base) + 1.0)
					break
		if NightThin.on(solar) and not NightThin.keep(r):
			continue
		spr.visible = true
		spr.region_rect = Rect2(frame * SQ_CELL, row * SQ_CELL, SQ_CELL, SQ_CELL)
		spr.flip_h = mirror
		spr.position = Vector2(r.x, sort_y)
		var x := roundf(r.x)
		var y := roundf(r.y)
		var k2 := SQ_W / SQ_CELL
		spr.offset = Vector2((x - roundf(SQ_W / 2.0) - r.x) / k2, (roundf(y - SQ_W * 0.92) - sort_y) / k2)


# sombra dos esquilos no chão (GSH) e escurecer na sombra das árvores
func gsh_cast(sp: ShadowPass) -> void:
	for r in list:
		var spr: Sprite2D = r.spr
		if not spr.visible:
			continue
		sp.add_sprite(spr, spr, spr.position.y)
		sp.add_owner(spr, r.x, spr.position.y, [spr])
