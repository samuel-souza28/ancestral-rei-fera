class_name BushesRabbits
extends Node
# Arbustos e coelhos da v508 (updateBushes/addBushItems/drawBush, addRabbitItems/drawRabbit):
# 14 arbustos e 6 coelhos sorteados em volta do Jin (placeAround com Math.random); quando o Jin
# chega a 110 px o coelho foge pulando para o arbusto do outro lado e se esconde nele (o arbusto treme).
const BUSH_CW := 316.0
const BUSH_CH := 311.0
const BUSH_W := 79.2
const BUSH_H := 79.2 * 311.0 / 316.0
const BUSH_FEET := 0.93
const BUSH_COUNT := 14
const RAB_CW := 256.0
const RAB_W := 52.0
const RAB_H := 52.0
const RAB_FEET := 0.97
const RAB_COUNT := 6
const MAP_W := 7835.0
const MAP_H := 4600.0
const FRUIT_TREE_W := 170.0

var anim := true    # animação das plantas (plantAnimationEnabled)
var ysort: Node2D
var player: Node2D
var river: River
var solar: Solar
var trees: Array = []           # world.trees
var hill: Node = null           # colina (griloSpotOk recusa perto dela)
var mountains: Node = null      # cordilheiras e montanhas: nada de bicho ou arbusto em cima da pedra
var fruit: FruitTrees
var view := Rect2()
var bushes: Array = []
var livre := Callable()         # em outra região (Reino Nobre): quem diz onde se pode ficar; os arbustos de lá são fixos
var rabbits: Array = []
var onca: Node = null           # onças (o coelho foge delas)
var _hives: Array = []          # colmeias no chão (bloqueiam)
var _roots: Array = []          # rootExtents por variante
var _giant := {}
var _clock := 0.0
var _bush_tex: Texture2D
var _bush_mat: ShaderMaterial
var _rab_tex := {}


func _ready() -> void:
	var f := FileAccess.open("res://data/fauna_static.json", FileAccess.READ)
	var j: Dictionary = JSON.parse_string(f.get_as_text())
	_roots = j.roots
	_giant = j.giant
	for h in j.hives:
		if h.kind == "ground":
			_hives.append(h)
	_bush_tex = load("res://assets/fauna/bush.png")
	_bush_mat = ShaderMaterial.new()
	_bush_mat.shader = load("res://scripts/bush.gdshader")
	for c in ["brown", "dark", "white"]:
		_rab_tex[c] = load("res://assets/fauna/rab_%s.png" % c)


func view_radius() -> float:
	return Vector2(view.size.x * 0.5, view.size.y * 0.5).length() + 48.0   # 'sem-nevoa'


# ---------- onde pode ficar ----------
func _giant_clear(x: float, y: float) -> bool:
	if _giant.is_empty():
		return false
	var dx := (x - float(_giant.x)) / float(_giant.clearRx)
	var dy := (y - (float(_giant.y) - 60.0)) / float(_giant.clearRy)
	return dx * dx + dy * dy < 1.0


func _hive_blocked(x: float, y: float) -> bool:
	for h in _hives:
		var dx := (x - float(h.x)) / 22.0
		var dy := (y - float(h.y) + 2.0) / 11.0
		if dx * dx + dy * dy < 1.0:
			return true
	return false


const ESCADA_LIVRE := Rect2(1410, 960, 150, 150)   # subida do morrinho: nada nasce na frente dos degraus
func _grilo_spot_ok(x: float, y: float) -> bool:
	if livre.is_valid():
		return livre.call(x, y)
	if x < 24 or y < 24 or x > MAP_W - 24 or y > MAP_H - 24:
		return false
	if river and river.zone_at(x, y) != 7:
		return false
	if hill and hill.near(x, y):
		return false
	if ESCADA_LIVRE.has_point(Vector2(x, y)):
		return false
	if mountains and mountains.mtn_at(x, y, 16.0) != null:
		for o in [Vector2(0, 0), Vector2(-14, 0), Vector2(14, 0), Vector2(0, -14), Vector2(0, 8)]:
			if mountains.code(x + o.x, y + o.y) != 0:
				return false
	if _hive_blocked(x, y):
		return false
	for t in trees:
		var tx: float = t.x
		var ty: float = t.y
		if absf(tx - x) > t.w or absf(ty - y) > 400.0:
			continue
		if (tx - x) * (tx - x) + (ty - y) * (ty - y) < 900.0:
			return false
		if t.has("poly") and Geometry2D.is_point_in_polygon(Vector2(x, y), _poly(t)):
			return false
	return true


var _poly_cache := {}
func _poly(t: Dictionary) -> PackedVector2Array:
	var k: int = t.get("i", -1)
	if _poly_cache.has(k):
		return _poly_cache[k]
	var p := PackedVector2Array()
	for q in t.poly:
		p.append(Vector2(q[0], q[1]))
	_poly_cache[k] = p
	return p


func _rab_near_bush(x: float, y: float, r: float) -> bool:
	for b in bushes:
		if b.ok and (b.x - x) * (b.x - x) + (b.y - y) * (b.y - y) < r * r:
			return true
	return false


func _root_rows_overlap(t: Dictionary, x0: float, x1: float, y0: float, y1: float) -> bool:
	var R = _roots[int(t.v)] if int(t.v) < _roots.size() else null
	var tx: float = t.x
	var ty: float = t.y
	var tw: float = t.w
	var th: float = t.h
	if R == null:
		var cx := clampf(tx, x0, x1)
		var cy := clampf(ty, y0, y1)
		var dx := (cx - tx) / (tw * 0.45)
		var dy := (cy - ty) / (tw * 0.08)
		return dx * dx + dy * dy < 1.0
	var sx := tw / float(R.W)
	var sy := th / float(R.H)
	var left := tx - tw / 2.0
	var top := ty - th
	var rows: Array = R.rows
	var i0 := maxi(0, int(floor((y0 - top) / sy)) - int(R.y0))
	var i1 := mini(rows.size() - 1, int(ceil((y1 - top) / sy)) - int(R.y0))
	for i in range(i0, i1 + 1):
		var e = rows[i]
		if e != null and left + float(e[1]) * sx >= x0 and left + float(e[0]) * sx <= x1:
			return true
	return false


func _rect_on_roots(x0: float, x1: float, y0: float, y1: float) -> bool:
	for t in trees:
		var tx: float = t.x
		var ty: float = t.y
		if x1 < tx - t.w * 0.6 or x0 > tx + t.w * 0.6 or y1 < ty - t.h * 0.35 or y0 > ty + 4.0:
			continue
		if _root_rows_overlap(t, x0, x1, y0, y1):
			return true
	return false


func _near_fruit_base(x: float, y: float, pad_x: float, pad_y: float) -> bool:
	if fruit == null:
		return false
	for ft in fruit.trees:
		var dx := (x - float(ft.x)) / (FRUIT_TREE_W * 0.3 + pad_x)
		var dy := (y - float(ft.y)) / (FRUIT_TREE_W * 0.13 + pad_y)
		if dx * dx + dy * dy < 1.0:
			return true
	return false


func _bush_spot_ok(x: float, y: float) -> bool:
	return not _giant_clear(x, y) and _grilo_spot_ok(x, y) and not _rab_near_bush(x, y, 46) \
		and not _rect_on_roots(x - 30, x + 30, y - 50, y + 4) and not _near_fruit_base(x, y, 34, 14)


func _rab_spot_ok(x: float, y: float) -> bool:
	return _grilo_spot_ok(x, y) and not _rab_near_bush(x, y, 18)


func _place_around(o: Dictionary, min_d: float, max_d: float, ok: Callable) -> bool:
	var px: float = player.global_position.x
	var py: float = player.global_position.y
	for k in 12:
		var a := randf() * TAU
		var d := min_d + randf() * (max_d - min_d)
		var x := px + cos(a) * d
		var y := py + sin(a) * d
		if ok.call(x, y):
			o.x = x
			o.y = y
			return true
	return false


# ---------- arbustos ----------
func _update_bushes(vr: float) -> void:
	while bushes.size() < BUSH_COUNT:
		var spr := Sprite2D.new()
		spr.texture = _bush_tex
		spr.centered = false
		spr.region_enabled = true
		spr.material = _bush_mat
		spr.self_modulate = Color(0, 1, 0, 1)   # b = 0: sem escurecer até a sombra calcular
		spr.visible = false
		ysort.add_child(spr)
		bushes.append({"x": 0.0, "y": 0.0, "cell": 0, "ok": false, "next": 0.0, "placed": false, "shake": 0.0, "spr": spr})
	var px: float = player.global_position.x
	var py: float = player.global_position.y
	var far := (vr + 160.0) * (vr + 160.0)
	for b in bushes:
		if b.ok and not _giant_clear(b.x, b.y) and (b.x - px) * (b.x - px) + (b.y - py) * (b.y - py) <= far:
			continue
		b.ok = false
		if _clock < b.next:
			continue
		var first: bool = not b.placed
		if _place_around(b, 110.0 if first else vr * 0.8, vr * 0.9 if first else vr * 0.98, _bush_spot_ok):
			b.ok = true
			b.placed = true
			b.cell = randi() % 16
		else:
			b.next = _clock + 0.5


func _draw_bushes(vr: float) -> void:
	var px: float = player.global_position.x
	var py: float = player.global_position.y
	for b in bushes:
		var spr: Sprite2D = b.spr
		var vis: bool = b.ok and (b.x - px) * (b.x - px) + (b.y - py) * (b.y - py) <= vr * vr \
			and not (b.x + BUSH_W < view.position.x or b.x - BUSH_W > view.end.x or b.y < view.position.y - 10 or b.y - BUSH_H > view.end.y)
		spr.visible = vis
		if not vis:
			continue
		var x := roundf(b.x)
		var y := roundf(b.y)
		var dx0 := roundf(x - BUSH_W / 2.0)
		var dy0 := roundf(y - BUSH_H * BUSH_FEET)
		var sort_y: float = b.y - 24.0
		spr.position = Vector2(b.x, sort_y)
		spr.scale = Vector2(BUSH_W / BUSH_CW, BUSH_H / BUSH_CH)
		spr.offset = Vector2((dx0 - b.x) / spr.scale.x, (dy0 - sort_y) / spr.scale.y)
		var c: int = b.cell
		spr.region_rect = Rect2((c % 4) * BUSH_CW, (c / 4) * BUSH_CH, BUSH_CW, BUSH_CH)
		var shake_left: float = b.shake - _clock
		if shake_left > 0.0:
			var fade := minf(1.0, shake_left)
			var ox := roundf(1.5 * fade * sin(_clock * 9.0 + b.x * 0.1))
			spr.offset.x += ox / spr.scale.x
			spr.self_modulate = Color(0, 0, spr.self_modulate.b, 1)
		elif not anim:
			spr.self_modulate = Color(0, 0, spr.self_modulate.b, 1)   # v510: plantas paradas, arbusto sem balançar
		else:
			var ph: float = (b.x * 0.37 + b.y * 0.21) * 0.2 - (b.x + b.y) * 0.012
			spr.self_modulate = Color(fposmod(ph, TAU) / TAU, 1, spr.self_modulate.b, 1)


# ---------- coelhos ----------
func _rab_jump(r: Dictionary, ex: float, ey: float, dur: float, h: float, flee: bool) -> void:
	r.state = 1
	if GameAudio.current and player:
		GameAudio.current.grilo_hop(Vector2(r.x, r.y).distance_to(player.global_position))
	r.t0 = _clock
	r.dur = dur
	r.h = h
	r.sx = r.x
	r.sy = r.y
	r.ex = ex
	r.ey = ey
	r.fleeing = flee
	r.vx = ex - r.x
	r.vy = ey - r.y


func _rab_flee(r: Dictionary) -> bool:
	# foge do Jin ou da onça que ameaça (r.thx/thy, oncaRabThreat)
	var fx: float = r.thx if r.get("thx") != null else player.global_position.x
	var fy: float = r.thy if r.get("thy") != null else player.global_position.y
	var jx: float = r.x - fx
	var jy: float = r.y - fy
	var best = null
	var bd := 280.0 * 280.0
	for b in bushes:
		if not b.ok:
			continue
		var vx: float = b.x - r.x
		var vy: float = b.y - r.y
		var d := vx * vx + vy * vy
		if d > bd:
			continue
		if vx * jx + vy * jy <= 0.0:
			continue
		best = b
		bd = d
	if best != null:
		var d := sqrt(bd)
		if d <= 58.0:
			r.bush = best
			_rab_jump(r, best.x, best.y, 0.34, 12, true)
			return true
		var ex: float = r.x + (best.x - r.x) / d * 58.0
		var ey: float = r.y + (best.y - r.y) / d * 58.0
		if _rab_spot_ok(ex, ey):
			r.bush = best
			_rab_jump(r, ex, ey, 0.34, 12, true)
			return true
	r.bush = null
	for k in 4:
		var ang := atan2(jx, jy) + ((randf() - 0.5) * k * 0.7 if k > 0 else 0.0)
		var ex: float = r.x + sin(ang) * 56.0
		var ey: float = r.y + cos(ang) * 56.0
		if _rab_spot_ok(ex, ey):
			_rab_jump(r, ex, ey, 0.36, 11, true)
			return true
	return false


func _rab_wander(r: Dictionary) -> bool:
	for k in 6:
		var a := randf() * TAU
		var d := 22.0 + randf() * 30.0
		var ex: float = r.x + cos(a) * d
		var ey: float = r.y + sin(a) * d
		if _rab_spot_ok(ex, ey):
			_rab_jump(r, ex, ey, 0.42, 8.0 + randf() * 5.0, false)
			return true
	return false


func _rab_hide(r: Dictionary, b: Dictionary) -> void:
	r.state = 3
	r.x = b.x
	r.y = b.y
	r.bush = null
	r.fleeing = false
	r.hide_until = _clock + 3.5 + randf() * 3.0
	b.shake = r.hide_until


func _update_rabbits(vr: float) -> void:
	while rabbits.size() < RAB_COUNT:
		var spr := Sprite2D.new()
		spr.centered = false
		spr.region_enabled = true
		spr.visible = false
		ysort.add_child(spr)
		rabbits.append({"x": 0.0, "y": 0.0, "state": -1, "t0": 0.0, "dur": 0.4, "h": 0.0, "sx": 0.0, "sy": 0.0,
			"ex": 0.0, "ey": 0.0, "vx": 1.0, "vy": 0.0, "next": 0.0, "hide_until": 0.0, "bush": null,
			"fleeing": false, "phase": randf() * 4.0, "color": "brown" if randf() < 0.5 else "dark", "z": 0.0, "spr": spr})
	var px: float = player.global_position.x
	var py: float = player.global_position.y
	var far := (vr + 140.0) * (vr + 140.0)
	var night: bool = solar != null and float(solar.state.get("nightness", 0.0)) > 0.5
	for r in rabbits:
		var spr: Sprite2D = r.spr
		spr.visible = false
		if r.state < 0 or (r.x - px) * (r.x - px) + (r.y - py) * (r.y - py) > far:
			var first: bool = r.state < 0
			if livre.is_valid() and randf() > 0.12:      # onde quase não há grama, não procura a cada quadro
				continue
			if not _place_around(r, 110.0 if first else vr * 0.8, vr * 0.9 if first else vr * 0.98, _rab_spot_ok):
				continue
			r.state = 0
			r.next = _clock + 2.0 + randf() * 4.0
			r.bush = null
		var jd2: float = (r.x - px) * (r.x - px) + (r.y - py) * (r.y - py)
		r.thx = null
		r.thy = null
		if onca and not onca.list.is_empty():
			var th = onca.rab_threat(r)
			if th != null and th.d2 < jd2:
				jd2 = th.d2
				r.thx = th.x
				r.thy = th.y
		if r.state == 3:
			if _clock < r.hide_until:
				continue
			r.state = 0
			r.next = _clock + 0.6
		if r.state == 1:
			var p := minf(1.0, (_clock - r.t0) / r.dur)
			r.x = r.sx + (r.ex - r.sx) * p
			r.y = r.sy + (r.ey - r.sy) * p
			r.z = r.h * 4.0 * p * (1.0 - p)
			if p >= 1.0:
				r.x = r.ex
				r.y = r.ey
				r.z = 0.0
				r.state = 0
				if r.bush != null:
					var b: Dictionary = r.bush
					if (b.x - r.x) * (b.x - r.x) + (b.y - r.y) * (b.y - r.y) <= 196.0:
						_rab_hide(r, b)
						continue
					if not _rab_flee(r):
						r.next = _clock + 0.5
				elif jd2 < 110.0 * 110.0:
					if not _rab_flee(r):
						r.next = _clock + 0.5
				else:
					r.next = _clock + 1.5 + randf() * 4.0
		elif r.state == 0:
			if jd2 < 110.0 * 110.0:
				if not _rab_flee(r):
					r.next = _clock + 0.5
			elif _clock >= r.next:
				if not _rab_wander(r):
					r.next = _clock + 1.5
		var frame := 0
		var row := 0
		var z := 0.0
		var mirror := false
		if r.state == 1:
			var p := minf(1.0, (_clock - r.t0) / r.dur)
			frame = 2 if p < 0.14 or p > 0.86 else 1      # agacha, salta esticado, pousa
			r.lado = posmod(int(round(atan2(r.vx, r.vy) / (PI / 4.0))), 8)      # 0 = para baixo, 2 = direita, 4 = para cima, 6 = esquerda
			z = r.z
		else:
			var c := fmod(_clock + r.phase, 3.6)
			frame = 2 if c < 0.18 else 0
		# a folha tem oito lados: cada linha traz dois, com três quadros (sentado, salto, pouso)
		var lado: int = r.get("lado", 0)
		row = lado / 2
		frame += 3 * (lado % 2)
		if r.x + RAB_W < view.position.x or r.x - RAB_W > view.end.x or r.y < view.position.y - 10 or r.y - RAB_H - z > view.end.y:
			continue
		if NightThin.on(solar) and not NightThin.keep(r):
			continue
		spr.visible = true
		spr.texture = _rab_tex["white" if night else r.color]
		spr.region_rect = Rect2(frame * RAB_CW, row * RAB_CW, RAB_CW, RAB_CW)
		spr.flip_h = mirror
		var k := RAB_W / RAB_CW
		spr.scale = Vector2(k, k)
		spr.position = Vector2(r.x, r.y)
		var dx: float = roundf(r.x) - r.x
		var dy: float = roundf(r.y - z) - r.y
		spr.offset = Vector2((dx - roundf(RAB_W / 2.0)) / k, (dy + roundf(-RAB_H * RAB_FEET)) / k)


func update(v: Rect2, dt: float) -> void:
	view = v
	if player == null or ysort == null:
		return
	_clock += minf(dt, 0.1)
	var vr := view_radius()
	if not livre.is_valid():
		_update_bushes(vr)
	_update_rabbits(vr)
	_draw_bushes(vr)


# GSH: coelhos projetam sombra; o arbusto balançando é desenhado em faixas pequenas demais para virar
# sombra na v508 (só escurece), mas tremendo com o coelho escondido é um desenho só (sombra arredondada)
func gsh_cast(sp: ShadowPass) -> void:
	for r in rabbits:
		var spr: Sprite2D = r.spr
		if not spr.visible:
			continue
		sp.add_sprite(spr, spr, r.y)
		sp.add_owner(spr, r.x, r.y, [spr])
	for b in bushes:
		var spr: Sprite2D = b.spr
		if not spr.visible:
			continue
		if b.shake - _clock > 0.0:
			sp.add_round_sprite(spr, spr, b.y - 24.0)
		sp.add_owner(spr, b.x, b.y - 24.0, [spr])
