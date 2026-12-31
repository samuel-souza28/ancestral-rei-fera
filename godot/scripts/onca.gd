class_name Onca
extends Node2D
# Onças de Âmbar da v508 (ONCA, onças v2 de 08/12): duas onças rondam o angelim gigante à noite (a partir das
# 18h30) e com o céu fechado. Correm atrás de coelho (que sempre escapa), lutam com os monstros e os matam,
# perdem vida para monstros e para o Jin, recuperam com o tempo; com pouca vida fogem, somem e voltam
# recuperadas. São pacíficas com o Jin até ele atacar. Ficam mais fortes com o nível do Jin.

const C := 208.0
const AX := 104.0
const AY := 196.0
const RC := 240.0
const RAX := 120.0
const RAY := 214.0
const SPEED := 46.0
const STRIDE := 72.0
const NIGHT_MIN := 1110.0
const RUN := 270.0
const RSTRIDE := 200.0
const AFPS := 12.0
const HITF := 4
const POW := 360.0
const FILES := {"walk": "res://assets/onca/walk.webp", "run": "res://assets/onca/run.webp", "atk": "res://assets/onca/atk.webp"}

var player: Node2D
var monsters: Monsters
var levels: Levels
var floats: FloatText
var solar: Solar
var giant: Node
var critters: Node                 # coelhos (BushesRabbits)
var ysort: Node2D
var list: Array = []
var force = null                   # __oncaForce (testes)
var time := 0.0
var _tex := {}
var _loading := {}
var _shadow: Texture2D


func _ready() -> void:
	_shadow = Insects._radial(64, [[0.0, Color(0, 0, 0, 1)], [0.6, Color(0, 0, 0, 0.6)], [1.0, Color(0, 0, 0, 0)]])


func _ready_tex() -> bool:
	for k in FILES:
		if _tex.has(k):
			continue
		if not _loading.has(k):
			if ResourceLoader.load_threaded_request(FILES[k]) == OK:
				_loading[k] = true
		elif ResourceLoader.load_threaded_get_status(FILES[k]) == ResourceLoader.THREAD_LOAD_LOADED:
			_tex[k] = ResourceLoader.load_threaded_get(FILES[k])
	return _tex.has("walk")


func wanted() -> bool:
	if force != null:
		return bool(force)
	var c: float = monsters.clock_min() if monsters else 720.0
	var sr: float = solar.sunrise if solar else 330.0
	var night := c >= NIGHT_MIN or c < sr
	var wc: int = solar.weather_code if solar else 0
	var cloudy := wc == 3 or wc == 45 or wc == 48 or (solar != null and solar.cloud >= 85.0)
	return night or cloudy


func _gxy() -> Vector2:
	return Vector2(float(giant.G.x), float(giant.G.y)) if giant else Vector2(3000, 2000)


func free_at(x: float, y: float) -> bool:
	return player.creature_free(x, y)


func _ring_point(a: float) -> Variant:
	var G := _gxy()
	for k in 24:
		var ang := a + ((randf() - 0.5) * 2.6 if k > 0 else 0.0)
		var r := 560.0 + randf() * 340.0
		var x := G.x + cos(ang) * r
		var y := G.y - 40.0 + sin(ang) * r * 0.62
		if free_at(x, y):
			return [x, y, ang]
	return null


func _spawn() -> void:
	clear()
	for i in 2:
		var p: Variant = _ring_point(randf() * 6.283 + i * PI)
		if p == null:
			continue
		var o := {"x": p[0], "y": p[1], "a": p[2], "dir": randi() % 8, "st": "idle", "wait": 1.0 + randf() * 3.0, "tx": p[0], "ty": p[1], "dist": 0.0, "alpha": 0.0,
			"onca": true, "dead": false, "lv": _lv(), "cd": 3.0 + randf() * 5.0, "acd": 0.0, "lastHit": -99.0, "angry": 0.0, "hide": false, "at": 0.0,
			"hurtT": 0.0, "z": 0.0, "tgt": null, "tk": "", "hitDone": false, "blk": 0.0, "fleeT": 0.0, "hideT": 0.0, "markZ": 44.0}
		o.hpMax = max_hp(o.lv)
		o.hp = o.hpMax
		_make_node(o)
		list.append(o)


func clear() -> void:
	for o in list.duplicate():
		if o.has("marca"):                  # a onça marcada da caça fica
			continue
		if is_instance_valid(o.node):
			o.node.queue_free()
		list.erase(o)


# missão de caça (scripts/caca.gd): uma onça marcada, mais forte, a qualquer hora; vencida quando foge ferida
func marca(x: float, y: float, id: String, forca: float) -> Dictionary:
	for o in list:
		if str(o.get("marca", "")) == id:
			return o
	if not _ready_tex():
		return {}
	var o := {"x": x, "y": y, "a": 0.0, "dir": randi() % 8, "st": "idle", "wait": 0.6, "tx": x, "ty": y, "dist": 0.0, "alpha": 0.0,
		"onca": true, "dead": false, "lv": _lv(), "cd": 2.0, "acd": 0.0, "lastHit": -99.0, "angry": 6.0, "hide": false, "at": 0.0,
		"hurtT": 0.0, "z": 0.0, "tgt": null, "tk": "", "hitDone": false, "blk": 0.0, "fleeT": 0.0, "hideT": 0.0, "markZ": 44.0, "marca": id}
	o.hpMax = max_hp(o.lv) * forca
	o.hp = o.hpMax
	_make_node(o)
	list.append(o)
	return o


func tira_marca(id: String) -> void:
	for o in list.duplicate():
		if str(o.get("marca", "")) == id:
			if is_instance_valid(o.node):
				o.node.queue_free()
			list.erase(o)


func _lv() -> int:
	return levels.lv if levels else 1


static func max_hp(lv: int) -> float:
	return roundf(30.0 * (1.0 + 0.15 * (lv - 1)) * Levels.forca(lv))


static func bite(o: Dictionary) -> float:
	return 3.0 * (1.0 + 0.1 * (int(o.lv) - 1)) * Levels.forca(int(o.lv))


static func dir_of(vx: float, vy: float) -> int:
	return posmod(int(round(atan2(vy, vx) / (PI / 4.0))), 8)


func _sync_lv(o: Dictionary) -> void:
	var lv := _lv()
	if lv == int(o.lv):
		return
	var f: float = o.hp / o.hpMax
	o.lv = lv
	o.hpMax = max_hp(lv)
	o.hp = maxf(1.0, roundf(o.hpMax * f))


func _move_to(o: Dictionary, tx: float, ty: float, spd: float, dt: float) -> float:
	var dx: float = tx - o.x
	var dy: float = ty - o.y
	var d := Vector2(dx, dy).length()
	if d < 1.0:
		return d
	var vx := dx / d
	var vy := dy / d
	for q in list:
		if is_same(q, o) or q.hide:
			continue
		var sx: float = o.x - q.x
		var sy: float = o.y - q.y
		var sd := Vector2(sx, sy).length()
		if sd > 0 and sd < 90:
			vx += sx / sd * 0.5
			vy += sy / sd * 0.5
	var l := maxf(Vector2(vx, vy).length(), 1e-6)
	vx /= l
	vy /= l
	var st := minf(spd * dt, d)
	if free_at(o.x + vx * st, o.y + vy * st):
		o.x += vx * st
		o.y += vy * st
	elif free_at(o.x + vx * st, o.y):
		o.x += vx * st
	elif free_at(o.x, o.y + vy * st):
		o.y += vy * st
	else:
		o.blk += dt
		return -1.0
	o.blk = 0.0
	o.dist += st
	o.dir = dir_of(vx, vy)
	return d


func _find_mon(o: Dictionary):
	if monsters == null:
		return null
	var best = null
	var bd := 430.0
	for m in monsters.list:
		if m.dead or not (float(m.fade) > 0.0):
			continue
		var d := Vector2(m.x - o.x, (m.y - o.y) * 1.4).length()
		if d < bd:
			bd = d
			best = m
	return best


func _find_rab(o: Dictionary):
	if critters == null:
		return null
	var best = null
	var bd := 400.0
	for r in critters.rabbits:
		if r.state < 0 or r.state == 3:
			continue
		var d := Vector2(r.x - o.x, r.y - o.y).length()
		if d < bd:
			bd = d
			best = r
	return best


# coelho foge da onça que corre atrás dele (oncaRabThreat): {d2, x, y} ou null
func rab_threat(r: Dictionary):
	var best = null
	for o in list:
		if o.hide or o.alpha < 0.5:
			continue
		var hunting: bool = is_same(o.tgt, r) and (o.st == "run" or o.st == "atk")
		var R := 190.0 if hunting else 120.0
		var d2: float = (r.x - o.x) * (r.x - o.x) + (r.y - o.y) * (r.y - o.y)
		if d2 > R * R:
			continue
		var s := d2 * (110.0 * 110.0) / (R * R)
		if best == null or s < best.d2:
			best = {"d2": s, "x": o.x, "y": o.y}
	return best


func _tgt_pos(o: Dictionary):
	var t = o.tgt
	if t == null:
		return null
	if o.tk == "jin":
		var P: Vector2 = player.global_position
		return {"x": P.x, "y": P.y, "r": 85.0}
	if o.tk == "mon":
		if t.dead or t.get("gone", false):
			return null
		return {"x": t.x, "y": t.y, "r": float(Monsters.MON_T[t.t].get("r", 24)) + 58.0}
	if o.tk == "rab":
		if t.state < 0 or t.state == 3:
			return null
		return {"x": t.x, "y": t.y, "r": 72.0}
	return null


func _hit_jin(o: Dictionary) -> void:
	if player.special or monsters.inv > 0.0 or player.jump_z > 22.0:
		return
	monsters.inv = 1.1
	if monsters.vitals:
		monsters.vitals.hurt(POW, {"lv": o.lv, "onca": o})
	var P: Vector2 = player.global_position
	var d := Vector2(P.x - o.x, P.y - o.y)
	var l := maxf(d.length(), 1.0)
	player.knock = {"vx": d.x / l * 300.0, "vy": d.y / l * 210.0, "t": 0.22}
	player.stagger = 0.3
	player.hurt_flash = 0.3
	player.shake = maxf(player.shake, 0.22)
	if Vfx.current:
		Vfx.current.spawn("hitSpark", P.x, P.y, 48, {"sc": 1.6, "add": true})
	monsters._snd_hit_jin()


func hurt(o: Dictionary, dmg: float, fx: float, fy: float, src: String) -> void:
	if o.hide or not (dmg > 0.0):
		return
	o.hp = maxf(1.0, o.hp - dmg)
	o.lastHit = time
	o.hurtT = 0.22
	if floats:
		floats.hit(o, {"markZ": 44}, dmg, false)
	if Vfx.current:
		Vfx.current.spawn("hitSpark", o.x, o.y, 40, {"sc": 1.3, "add": true})
	if src == "jin":
		o.angry = 14.0
	if o.hp <= o.hpMax * 0.25 and o.st != "flee":
		_start_flee(o, fx, fy)
		if o.has("marca") and src == "jin":
			var ms = player.get_tree().root.find_child("Missoes", true, false) if player else null
			if ms and ms.has_method("caca_venceu"):
				ms.caca_venceu(str(o.marca))


func _start_flee(o: Dictionary, fx: float, fy: float) -> void:
	o.st = "flee"
	o.tgt = null
	o.tk = ""
	o.angry = 0.0
	o.fleeT = 0.0
	var ba := atan2(o.y - fy, o.x - fx)
	for k in 16:
		var a := ba + ((randf() - 0.5) * 2.2 if k > 0 else 0.0)
		var x: float = o.x + cos(a) * 900.0
		var y: float = o.y + sin(a) * 900.0 * 0.7
		if free_at(x, y):
			o.tx = x
			o.ty = y
			return
	o.tx = o.x + cos(ba) * 600.0
	o.ty = o.y + sin(ba) * 420.0


# golpes do Jin (corpo a corpo) também acertam a onça (oncaJinArc)
func jin_arc(rng: float, half_arc: float, dmg: float, kind: String) -> int:
	var n := 0
	var P: Vector2 = player.global_position
	var d: Vector2 = FireMagic.FIRE_DIR[player.dir]
	var fa := atan2(d.y * 1.4, d.x)
	for o in list:
		if o.hide or o.alpha < 0.5:
			continue
		var dx: float = o.x - P.x
		var dy: float = (o.y - P.y) * 1.4
		var dist := Vector2(dx, dy).length()
		if dist > rng + 40.0:
			continue
		if half_arc < PI:
			var da := absf(atan2(dy, dx) - fa)
			if da > PI:
				da = TAU - da
			if dist > 40.0 and da > half_arc:
				continue
		var mul: float = levels.atk(kind).m if levels else 1.0
		hurt(o, dmg * mul * (1.25 if player.focus_t > 0.0 else 1.0), P.x, P.y, "jin")
		n += 1
	return n


func fire_hit(b: Dictionary) -> bool:
	var P: Vector2 = player.global_position
	for o in list:
		if o.hide or o.alpha < 0.5:
			continue
		if Vector2(b.x - o.x, (b.y - o.y) * 1.4).length() < 46.0 and absf(float(b.get("z", 0.0)) - 20.0) < 90.0:
			var mul: float = (levels.atk("fogo").m if levels else 1.0) * load("res://scripts/poderes.gd").fraqueza("vento", "fogo")
			var feral: bool = player.get("feral") != null and player.feral and player.feral.feral
			hurt(o, ((2.0 if feral else 1.0) * mul + (1.0 if b.get("wild", false) else 0.0)) * float(b.get("dano", 1.0)), P.x, P.y, "jin")
			return true
	return false


# monstros perto da onça lutam com ela (oncaMonRival)
func mon_rival(m: Dictionary) -> void:
	if list.is_empty() or (m.rv != null and not m.rv.get("onca", false)):
		return
	var best = null
	var bd := 230.0
	for o in list:
		if o.hide or o.alpha < 0.5 or o.st == "flee":
			continue
		var d := Vector2(o.x - m.x, (o.y - m.y) * 1.4).length()
		if d < bd:
			bd = d
			best = o
	m.rv = best


func update(dt: float) -> void:
	dt = minf(dt, 0.1)
	time += dt
	var want := wanted()
	if not want and list.is_empty():
		return
	if not _ready_tex():
		return
	if want and list.all(func(o): return o.has("marca")):
		_spawn()
	var G := _gxy()
	var P: Vector2 = player.global_position
	var i := list.size() - 1
	while i >= 0:
		var o: Dictionary = list[i]
		_step(o, dt, want or o.has("marca"), G, P)
		if not want and not o.has("marca") and o.alpha <= 0.0:
			if is_instance_valid(o.node):
				o.node.queue_free()
			list.remove_at(i)
		i -= 1
	for o in list:
		_paint(o)


func _step(o: Dictionary, dt: float, want: bool, G: Vector2, P: Vector2) -> void:
	_sync_lv(o)
	# duas onças não ficam uma em cima da outra
	if not o.hide:
		for q in list:
			if is_same(q, o) or q.hide:
				continue
			var sx: float = o.x - q.x
			var sy: float = o.y - q.y
			var sd := Vector2(sx, sy).length()
			if sd > 0 and sd < 95:
				var nx: float = o.x + sx / sd * 70.0 * dt
				var ny: float = o.y + sy / sd * 70.0 * dt
				if free_at(nx, ny):
					o.x = nx
					o.y = ny
	o.alpha = clampf(o.alpha + (0.6 if (want and not o.hide) else -0.6) * dt, 0.0, 1.0)
	if not want and o.alpha <= 0.0:
		return
	if o.hurtT > 0.0:
		o.hurtT -= dt
	if o.acd > 0.0:
		o.acd -= dt
	if o.cd > 0.0:
		o.cd -= dt
	if o.angry > 0.0:
		o.angry -= dt * (3.0 if P.distance_to(Vector2(o.x, o.y)) > 700.0 else 1.0)
	# recupera a vida com o tempo (sem levar golpe há 5 s)
	if time - o.lastHit > 5.0:
		o.hp = minf(o.hpMax, o.hp + o.hpMax * 0.02 * dt)
	# escondida, se recuperando; volta inteira num ponto do anel do angelim
	if o.hide:
		o.hideT -= dt
		o.hp = minf(o.hpMax, o.hp + o.hpMax * 0.03 * dt)
		if o.hideT <= 0.0 and o.hp >= o.hpMax * 0.98 and o.alpha <= 0.0:
			var p: Variant = _ring_point(randf() * 6.283)
			if p != null:
				o.x = p[0]
				o.y = p[1]
				o.a = p[2]
				o.hide = false
				o.st = "idle"
				o.wait = 2.0
				o.dist = 0.0
		return
	if o.st == "flee":
		o.fleeT += dt
		var d := _move_to(o, o.tx, o.ty, RUN * 1.05, dt)
		if d < 8.0 or o.fleeT > 4.5 or (d < 0.0 and o.blk > 0.5):
			o.hide = true
			o.hideT = 40.0
		return
	if o.st == "atk":
		o.at += dt
		var f := int(floor(o.at * AFPS))
		var p = _tgt_pos(o)
		if p != null:
			o.dir = dir_of(p.x - o.x, p.y - o.y)
			if f >= 2 and f <= 4:
				var dd := Vector2(p.x - o.x, p.y - o.y).length()
				if dd > float(p.r) * 0.55:
					_move_to(o, p.x, p.y, 170.0, dt)
		if not o.hitDone and f >= HITF:
			o.hitDone = true
			var t = o.tgt
			if o.tk == "mon" and p != null and Vector2(p.x - o.x, (p.y - o.y) * 1.4).length() < float(p.r) + 30.0:
				var l := maxf(Vector2(t.x - o.x, t.y - o.y).length(), 1.0)
				monsters.damage(t, bite(o), (t.x - o.x) / l, (t.y - o.y) / l, 190.0, "luta")
			elif o.tk == "rab" and t != null and t.state != 3:
				t.thx = o.x
				t.thy = o.y
				if t.state != 1 and critters:
					critters._rab_flee(t)
				o.cd = 10.0 + randf() * 12.0
			elif o.tk == "jin" and Vector2(P.x - o.x, (P.y - o.y) * 1.4).length() < 110.0:
				_hit_jin(o)
		if o.at >= 8.0 / AFPS:
			o.acd = 0.7
			o.st = "idle" if o.tk == "rab" else "run"
			if o.tk == "rab":
				o.tgt = null
				o.tk = ""
				o.wait = 1.5
		return
	# escolhe o alvo: Jin (se atacou), monstro perto, coelho (com intervalo)
	var far := Vector2(o.x - G.x, o.y - G.y).length() > 1600.0
	if o.angry > 0.0 and not player.special:
		o.tgt = player
		o.tk = "jin"
	else:
		if o.tk == "jin":
			o.tgt = null
			o.tk = ""
		if not far:
			var m = _find_mon(o)
			if m != null:
				o.tgt = m
				o.tk = "mon"
			elif o.tk == "mon":
				o.tgt = null
				o.tk = ""
			if o.tgt == null and o.cd <= 0.0:
				var r = _find_rab(o)
				if r != null:
					o.tgt = r
					o.tk = "rab"
		else:
			o.tgt = null
			o.tk = ""
	var p = _tgt_pos(o)
	if p != null:
		var d := Vector2(p.x - o.x, (p.y - o.y) * 1.4).length()
		if d <= float(p.r):
			o.dir = dir_of(p.x - o.x, p.y - o.y)
			if o.acd <= 0.0:
				o.st = "atk"
				o.at = 0.0
				o.hitDone = false
			else:
				o.st = "idle"
			return
		o.st = "run"
		var r := _move_to(o, p.x, p.y, RUN, dt)
		if r < 0.0 and o.blk > 1.2:
			o.tgt = null
			o.tk = ""
			o.st = "idle"
			o.wait = 1.0
			o.cd = maxf(o.cd, 4.0)
		return
	if o.tk == "rab" and o.st == "run":
		o.cd = maxf(o.cd, 6.0)
	o.tgt = null
	o.tk = ""
	if o.st == "run":
		o.st = "idle"
		o.wait = 0.8
	# passeio calmo: perto do Jin para e olha para ele
	var pd := Vector2(P.x - o.x, P.y - o.y)
	if pd.length() < 110.0:
		o.st = "idle"
		o.wait = maxf(o.wait, 1.2)
		o.dir = dir_of(pd.x, pd.y)
		return
	if o.st == "idle":
		o.wait -= dt
		if o.wait <= 0.0:
			var q: Variant = _ring_point(o.a + (-1.0 if randf() < 0.5 else 1.0) * (0.5 + randf() * 0.9))
			if q != null:
				o.tx = q[0]
				o.ty = q[1]
				o.a = q[2]
				o.st = "walk"
			else:
				o.wait = 1.0
		return
	var r2 := _move_to(o, o.tx, o.ty, SPEED, dt)
	if r2 >= 0.0 and r2 < 6.0:
		o.st = "idle"
		o.wait = 2.0 + randf() * 4.0
	elif r2 < 0.0:
		o.st = "idle"
		o.wait = 0.6 + randf()


# ---------- desenho (drawOnca) ----------
func _make_node(o: Dictionary) -> void:
	var n := Node2D.new()
	var sh := Sprite2D.new()
	sh.texture = _shadow
	n.add_child(sh)
	var spr := Sprite2D.new()
	spr.centered = false
	spr.region_enabled = true
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.add_child(spr)
	var fl := Sprite2D.new()     # golpe recebido: pisca claro
	fl.centered = false
	fl.region_enabled = true
	fl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var am := CanvasItemMaterial.new()
	am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fl.material = am
	n.add_child(fl)
	var bar := Node2D.new()
	bar.draw.connect(_draw_bar.bind(o, bar))
	n.add_child(bar)
	o.node = n
	o.spr = spr
	o.flash = fl
	o.sh = sh
	o.bar = bar
	ysort.add_child(n)


func _paint(o: Dictionary) -> void:
	var n: Node2D = o.node
	n.visible = o.alpha > 0.01 and not (o.hide and o.alpha <= 0.0)
	if not n.visible:
		return
	var row: int = o.dir
	var side := row == 0 or row == 4
	var diag := row % 2 == 1
	var tex: Texture2D = _tex.walk
	var cs := C
	var ax := AX
	var ay := AY
	var col := 8
	if o.st == "atk" and _tex.has("atk"):
		tex = _tex.atk
		cs = RC
		ax = RAX
		ay = RAY
		col = mini(7, int(floor(o.at * AFPS)))
	elif (o.st == "run" or o.st == "flee") and _tex.has("run"):
		tex = _tex.run
		cs = RC
		ax = RAX
		ay = RAY
		col = int(floor(o.dist / RSTRIDE * 8.0)) % 8
	elif o.st == "walk" or o.st == "run" or o.st == "flee":
		col = int(floor(o.dist / STRIDE * 8.0)) % 8
	n.position = Vector2(roundf(o.x), roundf(o.y))
	var spr: Sprite2D = o.spr
	spr.texture = tex
	spr.region_rect = Rect2(col * cs, row * cs, cs, cs)
	spr.position = Vector2(-ax, -ay)
	spr.modulate.a = o.alpha
	# drawContactShadow: elipse larga de lado, estreita de frente
	var sw := 120.0 if side else (96.0 if diag else 52.0)
	var sh: Sprite2D = o.sh
	sh.scale = Vector2(sw / 64.0, sw * 0.3 / 64.0)
	sh.position = Vector2(0, 1)
	sh.modulate.a = 0.38 * o.alpha
	var fl: Sprite2D = o.flash
	fl.visible = o.hurtT > 0.0
	if fl.visible:
		fl.texture = tex
		fl.region_rect = spr.region_rect
		fl.position = spr.position
		fl.modulate.a = o.alpha * minf(1.0, o.hurtT / 0.22) * 0.55
	o.bar.queue_redraw()


func _draw_bar(o: Dictionary, c: Node2D) -> void:
	# barra de vida discreta depois de levar golpe
	if not (o.hpMax > 0 and o.lastHit > 0 and time - o.lastHit < 4.0 and not o.hide):
		return
	var w := 44.0
	var x := -w / 2.0
	var y := roundf(-AY * 0.62)
	var f := clampf(o.hp / o.hpMax, 0.0, 1.0)
	var a: float = o.alpha * minf(1.0, (4.0 - (time - o.lastHit)) / 0.6)
	c.draw_rect(Rect2(x - 1, y - 1, w + 2, 6), Color(8 / 255.0, 14 / 255.0, 13 / 255.0, 0.8 * a))
	var col := Color("#7fe6da") if f > 0.5 else (Color("#ffcf5c") if f > 0.25 else Color("#ff7a55"))
	col.a = a
	c.draw_rect(Rect2(x, y, roundf(w * f), 4), col)


func gsh_cast(sp: ShadowPass) -> void:
	for o in list:
		var spr: Sprite2D = o.spr
		if not o.node.visible:
			continue
		sp.add_sprite(o.node, spr, o.y, spr.modulate.a, false, true)
		sp.add_owner(o.node, o.x, o.y, [spr])
