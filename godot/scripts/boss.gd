class_name Besouro
extends Node2D
# Besouro de Âmbar: chefe da clareira (v508, módulo s27 de 09/12/2026).
# Fases: normal (chifrada + magia de pedra) -> 75%: Couraça de Âmbar (aura, maior, mais forte)
# -> 50% e 25%: Fúria (vai ao centro, imune, magia sem parar; 4 pedras rúnicas ligadas por choques;
# quebrar as 4 deixa o besouro atordoado e mais vulnerável).
# Horário real: de dia aparece a cada hora cheia, à noite a cada meia hora; fica 10 minutos.

const BX := 5517.0
const BY := 3590.0
const ENGAGE_R := 900.0
const FREE_R := 1800.0
const STAY_MIN := 10.0
const FURY_REACH := 340.0
const CAST_MAX := 300.0
const STONE_HP := 8.0
const IN_X0 := BX - 245.0 + 18.0
const IN_X1 := BX + 245.0 - 18.0
const IN_Y0 := BY - 135.0 + 8.0
const IN_Y1 := BY + 135.0 - 8.0
const OUT := 24.0
const SAVE := "user://besouro.json"

static var current: Besouro = null

var monsters: Monsters
var player: Node2D
var runes: RuneStones
var night_lights: NightLights
var main: Node
var onca: Node

var on := false
var eng := false
var m = null                      # o monstro do chefe (Dictionary) ou null
var sc := 1.35
var arc_t := 0.0
var arcs: Array = []
var haz: Array = []
var fury_n := 0
var onca_saved = null
var msg := ""
var msg_t := 0.0
var dmg_t := -9.0
var win_id := ""
var win_end := 0.0
var done_id := ""
var force := 0.0                  # unix (s) até quando o teste força a aparição
var motes: Array = []
var pushing := false
var push_t := -9.0
var draw_info = null              # B.draw: onde o besouro foi desenhado
var _later: Array = []            # setTimeout
var _beaten := ""
var _ground: Node2D
var _top: Node2D
var _lines: Node2D
var _emit_tex := {}               # luz dos veios, uma folha para cada folha do besouro, na metade do tamanho
var _veio: ShaderMaterial
var _tex := {}
var _bar: Control
var _font: Font


func _ready() -> void:
	current = self
	z_index = 9
	_load_beaten()
	for k in [0, 8, 16]:
		_emit_tex["besouro_r%d.png" % k] = load("res://assets/boss/emit_r%d.png" % k)
	_veio = ShaderMaterial.new()
	_veio.shader = load("res://scripts/veios.gdshader")
	_tex.amb = Lobo._grad([[0.0, Color(1, 186 / 255.0, 80 / 255.0, 0.95)], [0.35, Color(235 / 255.0, 140 / 255.0, 40 / 255.0, 0.45)], [0.75, Color(190 / 255.0, 95 / 255.0, 20 / 255.0, 0.1)], [1.0, Color(170 / 255.0, 80 / 255.0, 10 / 255.0, 0)]], 128)
	_tex.hot = Lobo._grad([[0.0, Color(1, 250 / 255.0, 225 / 255.0, 1)], [0.25, Color(1, 214 / 255.0, 130 / 255.0, 0.7)], [1.0, Color(1, 160 / 255.0, 50 / 255.0, 0)]], 64)
	_tex.floor = Lobo._grad([[0.0, Color(1, 196 / 255.0, 90 / 255.0, 1)], [0.6, Color(220 / 255.0, 140 / 255.0, 40 / 255.0, 0.43)], [1.0, Color(200 / 255.0, 120 / 255.0, 30 / 255.0, 0)]], 128)
	_tex.stone = Lobo._grad([[0.0, Color(1, 230 / 255.0, 170 / 255.0, 0.7)], [1.0, Color(1, 170 / 255.0, 60 / 255.0, 0)]], 64)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	_top = self
	_ground = Node2D.new()
	_ground.z_index = -12
	_ground.z_as_relative = false
	_ground.material = add
	_ground.draw.connect(_draw_ground)
	add_child(_ground)
	_lines = Node2D.new()
	_lines.material = add
	_lines.draw.connect(_draw_light_lines)
	if night_lights:
		night_lights.providers.append(self)
		night_lights.get_parent().add_child.call_deferred(_lines)
	_font = load("res://assets/menu/gaia.woff2")
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.draw.connect(_draw_bar)
	_bar.visible = false
	layer.add_child(_bar)


# ---------- relógio, janela e progresso ----------
func now() -> float:
	return Time.get_unix_time_from_system()


func _load_beaten() -> void:
	if FileAccess.file_exists(SAVE):
		var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if j is Dictionary:
			_beaten = str(j.get("id", ""))


func _set_beaten(id: String) -> void:
	_beaten = id
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"id": id}))


func night() -> bool:
	return monsters.clk_night(monsters.clock_min()) if monsters else false


# de dia a cada hora cheia, à noite a cada meia hora; fica 10 minutos
func slot() -> Dictionary:
	var d := Time.get_datetime_dict_from_system()
	var mi: int = d.minute
	var per := 30 if night() else 60
	var st := int(mi / per) * per
	var into: float = mi - st + d.second / 60.0
	return {"open": into < STAY_MIN, "id": "%d-%d-%d-%d-%d" % [d.year, d.month, d.day, d.hour, st], "end": now() + (STAY_MIN - into) * 60.0}


func fury() -> bool:
	return on and m != null and m.st == "fury"


static func alive(s: Dictionary) -> bool:
	return s.hp > 0.0


func ratio(o: Dictionary) -> float:
	return o.hp / maxf(1.0, float(o.get("hp0", o.hp)))


func power() -> float:
	if m == null:
		return 0.0
	if m.st == "fury" or m.st == "furyGo":
		return 1.0
	if m.st == "stun":
		return 0.35
	if m.st == "sleep":
		return 0.25
	return 0.8 if m.armor else 0.55


func pulse(sp := 4.0) -> float:
	return 0.5 + 0.5 * sin(monsters.time * sp)


func shake(v: float) -> void:
	player.shake = maxf(player.shake, v)


func _vol(x: float, y: float) -> float:
	return monsters._vol(x, y)


func fx(k: String, x: float, y: float, o := {}) -> void:
	if k == "bCrackWarn" or k == "bRing":
		o = o.duplicate()
		o.glow = true
		if not o.has("light"):
			o.light = 150.0 if k == "bRing" else 90.0
	if Vfx.current:
		Vfx.current.spawn(k, x, y, 0.0, o)


func say(t: String, d := 2.6) -> void:
	msg = t
	msg_t = d


func _later_do(delay: float, f: Callable) -> void:
	_later.append({"at": monsters.time + delay, "f": f})


func _P() -> Vector2:
	return player.global_position


func jin_dist(x: float, y: float) -> float:
	var P := _P()
	return Vector2(P.x - x, (P.y - y) * 1.4).length()


# dano no Jin (mesmas proteções do golpe de monstro comum)
func hit_jin(pw: float, kb: float, sx: float, sy: float, mm = null) -> bool:
	if player.special or monsters.inv > 0.0 or player.jump_z > 22.0 or not monsters.active_zone():
		return false
	monsters.inv = 1.0
	if monsters.vitals:
		monsters.vitals.hurt(pw, mm if mm != null else m)
	var P := _P()
	var d := Vector2(P.x - sx, P.y - sy)
	var l := maxf(1.0, d.length())
	player.knock = {"vx": d.x / l * kb, "vy": d.y / l * kb * 0.7, "t": 0.22}
	player.stagger = 0.32
	player.hurt_flash = 0.3
	shake(0.24)
	if Vfx.current:
		Vfx.current.spawn("hitSpark", P.x, P.y, 48, {"sc": 1.6, "add": true})
	monsters._snd_hit_jin()
	return true


func add_haz(x: float, y: float, r: float, delay: float, dur: float, pw: float, kb: float) -> void:
	var t := monsters.time
	haz.append({"x": x, "y": y, "r": r, "t0": t + delay, "t1": t + delay + dur, "pow": pw, "kb": kb, "done": false})


# ---------- aparição e fim ----------
func can_spawn() -> bool:
	if on or (main and main.game and not main.game.get("_playing")):
		return false
	var tr = main.get("train") if main else null
	if tr and tr.state != "idle" and tr.state != "done":
		return false
	if force > now():
		return true
	var s := slot()
	return s.open and s.id != done_id and s.id != _beaten


func spawn() -> void:
	var s := slot()
	on = true
	eng = false
	var o: Dictionary = monsters.spawn("besouro", BX, BY)
	if o.is_empty():
		on = false
		return
	var forced := force > now()
	win_id = ("teste-%d" % int(now())) if forced else str(s.id)
	win_end = force if forced else float(s.end)
	force = 0.0
	o.hp0 = o.hp
	o.born = 0.0
	o.st = "sleep"
	o.at = 0.0
	o.fx = 0.0
	o.fy = 1.0
	o.cd = 1.0
	o.mcd = 2.5
	o.armor = false
	o.furyDone = 0
	o.boom = false
	o.passo = 0.0
	o.lado = 4
	m = o
	sc = 1.35
	fury_n = 0
	haz.clear()
	for st in runes.stones:
		st.hp = STONE_HP
		st.flash = 0.0


# o Jin chegou perto: começa a luta (só o chefe fica, música de combate, barra)
func engage() -> void:
	eng = true
	var P := _P()
	var i := monsters.list.size() - 1
	while i >= 0:
		var o: Dictionary = monsters.list[i]
		if o.t != "besouro":
			if absf(o.x - P.x) < 1100 and absf(o.y - P.y) < 800:
				fx("deathPoof", o.x, o.y, {"sc": 1.4})
			monsters._free_node(o)
			o.gone = true
			monsters.list.remove_at(i)
		i -= 1
	if onca:
		onca_saved = onca.force
		onca.force = false
	if m.st == "sleep":
		m.st = "intro"
		m.at = 0.0
		m.born = minf(m.born, 0.2)
		fx("bCrackWarn", m.x, m.y, {"sc": 2.6, "layer": "ground", "alpha": 0.95})
		monsters._snd_rumble(_vol(m.x, m.y))
		shake(0.35)
		say("O Besouro de Âmbar desperta!", 3.0)


func disengage() -> void:
	eng = false
	if onca:
		onca.force = onca_saved
	haz.clear()
	arcs = []


func end_fight(won: bool) -> void:
	var o = m
	if eng:
		disengage()
	on = false
	m = null
	haz.clear()
	Monsters.MON_T.besouro.sc = 1.35
	Monsters.MON_T.besouro.shadow = 72
	if o != null:
		var i: int = monsters.list.find(o)
		if i >= 0:
			monsters._free_node(o)
			o.gone = true
			monsters.list.remove_at(i)
	done_id = win_id
	force = 0.0
	if won:
		_set_beaten(win_id)
	for s in runes.stones:
		if s.hp < STONE_HP:
			fx("bDust", s.x, s.y, {"sc": 1.2, "layer": "sorted", "alpha": 0.8})
		s.hp = STONE_HP
		s.flash = 0.0


# ---------- ataques ----------
func start_gore(o: Dictionary) -> void:
	o.fx = _P().x - o.x
	o.fy = _P().y - o.y
	_lado(o)
	o.st = "gore"
	o.hit = false
	monsters.set_anim(o, "Attack")
	o.at = 0.0
	fx("bDust", o.x - o.fx * 30, o.y - o.fy * 18, {"sc": 1.1, "layer": "sorted", "alpha": 0.75})


func start_cast(o: Dictionary) -> void:
	o.st = "cast"
	o.step = 0
	monsters.set_anim(o, "Magic")
	o.at = 0.0


func spike_at(x: float, y: float, big: bool, delay: float) -> void:
	var s := 1.75 if big else 1.3
	fx("bCrackWarn", x, y, {"sc": s * 1.15, "layer": "ground", "alpha": 0.95})
	_later_do(delay, func():
		if not on:
			return
		fx("bEarthSpike", x, y, {"sc": s, "layer": "sorted"})
		fx("bDust", x, y + 6, {"sc": s * 0.9, "layer": "sorted", "alpha": 0.7})
		monsters._snd_slam(_vol(x, y))
		shake(0.12))
	add_haz(x, y, 46 * s, delay + 0.08, 0.42, 440.0 if big else 340.0, 430.0 if big else 340.0)


func spike_line(o: Dictionary, big: bool) -> void:
	var P := _P()
	var dx: float = P.x - o.x
	var dy: float = P.y - o.y
	var l := maxf(1.0, Vector2(dx, dy).length())
	var ux := dx / l
	var uy := dy / l
	var end := l + 60.0
	var k := 0
	var d := 150.0
	while d <= end and k < 9:
		var x: float = o.x + ux * d
		var y: float = o.y + uy * d
		var dl := 0.5 + k * 0.11
		var s := 1.45 if big else 1.15
		fx("bCrackWarn", x, y, {"sc": s * 1.1, "layer": "ground", "alpha": 0.9, "delay": k * 0.11})
		var kk := k
		_later_do(dl, func():
			if not on:
				return
			fx("bEarthSpike", x, y, {"sc": s, "layer": "sorted"})
			fx("bDust", x, y + 6, {"sc": s * 0.8, "layer": "sorted", "alpha": 0.6})
			if kk % 2 == 0:
				monsters._snd_slam(_vol(x, y) * 0.8))
		add_haz(x, y, 40 * s, dl + 0.06, 0.36, 420.0 if big else 330.0, 420.0 if big else 330.0)
		d += 85.0
		k += 1
	shake(0.12)


func cast_targets(o: Dictionary) -> Array:
	var P := _P()
	var T := [[P.x, P.y]]
	if o.armor:
		var a := randf() * 6.283
		for k in 2:
			var b := a + k * PI
			var d := 110.0 + randf() * 50.0
			T.append([P.x + cos(b) * d, P.y + sin(b) * d * 0.7])
	return T


# ---------- caminhar ----------
# vira aos poucos; a direção do desenho só troca quando passa bem do meio, para não piscar entre duas
func _vira(o: Dictionary, dx: float, dy: float, dt: float, vel: float) -> void:
	var a := atan2(o.fy, o.fx)
	a += clampf(angle_difference(a, atan2(dy, dx)), -vel * dt, vel * dt)
	o.fx = cos(a) * 100.0
	o.fy = sin(a) * 100.0
	_lado(o)


func _lado(o: Dictionary) -> void:
	var a := atan2(o.fy, o.fx)
	if not o.has("lado") or absf(angle_difference((int(o.lado) - 2) * PI / 4.0, a)) > PI / 8.0 + 0.16:
		o.lado = Monsters.dir8(o.fx, o.fy)


# uma volta das pernas a cada PASSADA px andados
const PASSADA := 40.0
func _anda(o: Dictionary, x: float, y: float, _dt: float) -> float:
	var p := Vector2(o.x, o.y)
	monsters.move(o, x, y)
	var d := Vector2(o.x, o.y).distance_to(p)
	var reta := absf(x) / maxf(0.001, Vector2(x, y).length())
	o.passo = float(o.passo) + d / (PASSADA * sc / 1.35 * lerpf(0.66, 1.0, reta))
	return d


# ---------- passo do chefe (chamado por monUpdate) ----------
func step(o: Dictionary, dt: float) -> void:
	var T: Dictionary = Monsters.MON_T.besouro
	sc += ((1.55 if o.armor else 1.35) - sc) * minf(1.0, dt * 3.0)
	T.sc = sc
	T.shadow = 72.0 * sc / 1.35
	o.kvx = 0.0
	o.kvy = 0.0
	if o.hurtT > 0.0:
		o.hurtT -= dt
	var P := _P()
	var dx: float = P.x - o.x
	var dy: float = P.y - o.y
	var dist := Vector2(dx, dy * 1.4).length()
	var face := func():
		if dist > 4.0:
			_vira(o, dx, dy, dt, 5.0)
	if o.dead:
		if o.st != "dying":
			o.st = "dying"
			o.deadT = 0.0
			monsters.set_anim(o, "Death")
			shake(0.45)
			fx("bRing", o.x, o.y, {"sc": 3.0, "layer": "ground"})
			monsters._snd_death(_vol(o.x, o.y))
			say("O Besouro de Âmbar caiu!", 3.5)
			haz.clear()
		o.deadT += dt
		if floor((o.deadT - dt) / 0.22) != floor(o.deadT / 0.22) and o.deadT < 1.8:
			var a := randf() * 6.283
			fx("bShatter", o.x + cos(a) * 50 * sc, o.y + sin(a) * 20, {"sc": 1.6, "layer": "sorted"})
			fx("bDust", o.x + cos(a) * 40, o.y, {"sc": 1.2, "layer": "sorted", "alpha": 0.8})
			shake(0.15)
		if o.deadT > 1.4:
			o.fade = maxf(0.0, 1.0 - (o.deadT - 1.4))
		if o.deadT > 2.5:
			if Loot.current:
				Loot.current.do_besouro(o.x, o.y)
			end_fight(true)
		return
	if o.st == "leave":
		o.fade -= dt * 1.2
		if o.fade <= 0.0:
			end_fight(false)
		return
	if o.st == "sleep":
		monsters.set_anim(o, "Idle")
		return
	# gatilhos de fase
	var r := ratio(o)
	if not o.armor and r <= 0.75 and (o.st == "chase" or o.st == "gore" or o.st == "cast"):
		o.st = "armorUp"
		monsters.set_anim(o, "Magic")
		o.at = 0.0
		haz.clear()
		say("Couraça de Âmbar!", 2.6)
	elif o.st != "armorUp" and o.st != "furyGo" and o.st != "fury" and o.st != "stun" and o.furyDone < 2 and r <= (0.25 if o.furyDone > 0 else 0.5):
		o.st = "furyGo"
		o.at = 0.0
		haz.clear()
		say("Fúria! Quebre as pedras rúnicas!", 3.2)
		for s in runes.stones:
			if s.hp < STONE_HP:
				fx("bDust", s.x, s.y, {"sc": 1.3, "layer": "sorted"})
			s.hp = STONE_HP
			s.flash = 0.2
	if o.st == "intro":
		monsters.set_anim(o, "Magic")
		face.call()
		if o.at >= 0.62 and not o.boom:
			o.boom = true
			fx("bRing", o.x, o.y, {"sc": 2.6, "layer": "ground"})
			fx("bDust", o.x - 60, o.y, {"sc": 1.5, "layer": "sorted"})
			fx("bDust", o.x + 60, o.y, {"sc": 1.5, "layer": "sorted"})
			shake(0.3)
			monsters._snd_slam(_vol(o.x, o.y))
		if o.at >= 1.0:
			o.st = "chase"
			monsters.set_anim(o, "Walk")
		return
	if o.st == "armorUp":
		if o.at < 0.1:
			face.call()
		if o.at >= 0.6 and not o.armor:
			o.armor = true
			fx("bRing", o.x, o.y, {"sc": 3.2, "layer": "ground"})
			fx("bShatter", o.x - 40, o.y, {"sc": 1.5, "layer": "sorted"})
			fx("bShatter", o.x + 40, o.y, {"sc": 1.5, "layer": "sorted"})
			shake(0.35)
			monsters._snd_slam(_vol(o.x, o.y))
			if dist < 220:
				var l := maxf(1.0, dist)
				player.knock = {"vx": dx / l * 420, "vy": dy / l * 300, "t": 0.25}
		if o.at >= 1.0:
			o.st = "chase"
			o.cd = 0.6
			o.mcd = 1.2
			monsters.set_anim(o, "Walk")
		return
	if o.st == "furyGo":
		var gx: float = BX - o.x
		var gy: float = BY - o.y
		var gl := Vector2(gx, gy).length()
		monsters.set_anim(o, "Walk")
		if gl > 450 and o.at < 0.05:
			fx("bDust", o.x, o.y, {"sc": 2.0, "layer": "sorted"})
			fx("bCrackWarn", o.x, o.y, {"sc": 2.2, "layer": "ground"})
			o.x = BX
			o.y = BY
			o.born = 0.0
			fx("bDust", BX, BY, {"sc": 2.0, "layer": "sorted"})
			fx("bRing", BX, BY, {"sc": 2.4, "layer": "ground"})
			shake(0.3)
			gx = 0.0
			gy = 0.0
			gl = 0.0
		if gl > 10:
			_vira(o, gx, gy, dt, 9.0)
			_anda(o, gx / gl * 110 * dt, gy / gl * 110 * dt, dt)
			o.stepT = float(o.get("stepT", 0.0)) - dt
			if o.stepT <= 0.0:
				o.stepT = 0.3
				fx("bDust", o.x, o.y + 4, {"sc": 0.9, "layer": "sorted", "alpha": 0.6})
		if gl <= 10 or o.at > 4.0:
			o.x = BX
			o.y = BY
			o.st = "fury"
			o.ft = 0.6
			o.rt = 0.4
			o.furyDone += 1
			fury_n = o.furyDone
			monsters.set_anim(o, "Magic")
			o.at = 0.0
			shake(0.3)
			fx("bRing", o.x, o.y, {"sc": 3.0, "layer": "ground"})
			monsters._snd_rumble(_vol(o.x, o.y))
		return
	if not eng and (o.st == "fury" or o.st == "stun" or o.st == "cast" or o.st == "gore"):
		if o.st == "cast" or o.st == "gore":
			o.st = "chase"
		monsters.set_anim(o, "Idle")
		return
	if o.st == "fury":
		face.call()
		monsters.set_anim(o, "Magic")
		o.ft -= dt
		o.rt -= dt
		if o.ft <= 0.0:
			o.ft = 1.15 if o.armor else 1.4
			o.fp = int(o.get("fp", 0)) + 1
			if dist <= FURY_REACH:
				if o.fp % 2 == 1:
					spike_line(o, o.armor)
				else:
					spike_at(P.x, P.y, o.armor, 0.62)
		if o.rt <= 0.0:
			o.rt = 0.75
			var a := randf() * 6.283
			var d := 120.0 + randf() * 200.0
			fx("bRockfall", BX + cos(a) * d, BY + sin(a) * d * 0.6, {"sc": 1.2, "layer": "sorted"})
		var any := false
		for s in runes.stones:
			if alive(s):
				any = true
		if not any:
			o.st = "stun"
			o.at = 0.0
			o.stunT = 5.0
			haz.clear()
			monsters.set_anim(o, "Stun")
			shake(0.4)
			fx("bRing", o.x, o.y, {"sc": 2.4, "layer": "ground"})
			say("Atordoado! Ataque agora!", 3.0)
		return
	if o.st == "stun":
		monsters.set_anim(o, "Stun")
		o.stunT -= dt
		if o.stunT <= 0.0:
			o.st = "chase"
			o.cd = 0.4
			o.mcd = 1.5
			monsters.set_anim(o, "Walk")
		return
	if o.cd > 0.0:
		o.cd -= dt
	if o.mcd > 0.0:
		o.mcd -= dt
	if o.st == "gore":
		var L := monsters.anim_len(o, "Attack")
		if o.at > 0.22 and o.at < 0.5:
			var l := maxf(1.0, Vector2(o.fx, o.fy).length())
			var spd := 230.0 if o.armor else 180.0
			monsters.move(o, o.fx / l * spd * dt, o.fy / l * spd * dt * 0.8)
		if not o.hit and o.at >= 0.42:
			o.hit = true
			var l := maxf(1.0, Vector2(o.fx, o.fy).length())
			var reach := 130.0 if o.armor else 110.0
			var hx: float = o.x + o.fx / l * reach * 0.55
			var hy: float = o.y + o.fy / l * reach * 0.35
			fx("bDust", hx, hy, {"sc": 1.2, "layer": "sorted", "alpha": 0.8})
			if Vector2(P.x - hx, (P.y - hy) * 1.4).length() < reach * 0.7:
				hit_jin(460.0 if o.armor else 330.0, 520.0 if o.armor else 400.0, o.x, o.y, o)
		if o.at >= L:
			o.st = "chase"
			o.cd = 0.95 if o.armor else 1.3
			monsters.set_anim(o, "Walk")
		return
	if o.st == "cast":
		var L := monsters.anim_len(o, "Magic")
		if o.step == 0 and o.at >= 0.15:
			o.step = 1
			face.call()
			o.tg = cast_targets(o)
			for p in o.tg:
				fx("bCrackWarn", p[0], p[1], {"sc": 2.0 if o.armor else 1.5, "layer": "ground", "alpha": 0.95})
			monsters._snd_rumble(_vol(o.x, o.y))
		if o.step == 1 and o.at >= 0.62:
			o.step = 2
			shake(0.28)
			var l := maxf(1.0, Vector2(o.fx, o.fy).length())
			fx("groundSlam", o.x + o.fx / l * 50, o.y + o.fy / l * 25, {"sc": 1.4, "layer": "ground", "alpha": 0.9})
			fx("bDust", o.x - 55, o.y, {"sc": 1.3, "layer": "sorted"})
			fx("bDust", o.x + 55, o.y, {"sc": 1.3, "layer": "sorted"})
			monsters._snd_slam(_vol(o.x, o.y))
		if o.step == 2 and o.at >= 0.72:
			o.step = 3
			for p in o.tg:
				var s := 1.75 if o.armor else 1.3
				fx("bEarthSpike", p[0], p[1], {"sc": s, "layer": "sorted"})
				fx("bDust", p[0], p[1] + 6, {"sc": s * 0.9, "layer": "sorted", "alpha": 0.7})
				add_haz(p[0], p[1], 46 * s, 0.08, 0.42, 440.0 if o.armor else 340.0, 430.0 if o.armor else 340.0)
			shake(0.15)
		if o.at >= L:
			o.st = "chase"
			o.mcd = 2.3 if o.armor else 3.2
			monsters.set_anim(o, "Walk")
		return
	# sem luta: fica parado onde está (não volta, não some)
	if not eng:
		o.st = "chase"
		monsters.set_anim(o, "Idle")
		return
	# perseguir
	o.st = "chase"
	face.call()
	var reach: float = float(T.atkR) * (1.15 if o.armor else 1.0)
	if dist < reach and o.cd <= 0.0:
		start_gore(o)
		return
	if o.mcd <= 0.0 and dist > 130 and dist < CAST_MAX:
		start_cast(o)
		return
	# anda para onde está virado; começa e para em distâncias diferentes, para não ficar trocando de pose
	o.andando = dist > reach * (0.72 if o.get("andando", false) else 0.95)
	var falta := absf(angle_difference(atan2(o.fy, o.fx), atan2(dy, dx)))
	if o.andando or falta > 0.7:
		var sp := (60.0 if o.armor else 50.0) * clampf(1.3 - falta, 0.0, 1.0) * (1.0 if o.andando else 0.0)
		var u := Vector2(o.fx, o.fy).normalized()
		o.desvia = maxf(0.0, float(o.get("desvia", 0.0)) - dt)
		if o.desvia > 0.0:                        # bateu numa pedra: contorna
			u = u.rotated(float(o.desvia_l))
		monsters.set_anim(o, "Walk")
		var foi := _anda(o, u.x * sp * dt, u.y * sp * dt, dt)
		if falta > 0.3:                           # vira no lugar mexendo as pernas
			o.passo = float(o.passo) + dt * 0.55
		o.preso = float(o.get("preso", 0.0)) + dt if sp > 20.0 and foi < sp * dt * 0.35 else 0.0
		if o.preso > 0.25:
			o.preso = 0.0
			o.desvia = 0.9
			o.desvia_l = (1.35 if float(o.get("desvia_l", -1.0)) < 0.0 else -1.35)
		o.stepT = float(o.get("stepT", 0.0)) - dt
		if o.stepT <= 0.0:
			o.stepT = 0.5
			fx("bDust", o.x, o.y + 4, {"sc": 0.75, "layer": "sorted", "alpha": 0.55})
	else:
		monsters.set_anim(o, "Idle")


# imunidade e multiplicadores (chamado por monDamage)
func dmg_hook(o: Dictionary, dmg: float, _kind: String) -> float:
	var st: String = o.st
	if st == "intro" or st == "armorUp" or st == "furyGo" or st == "fury" or st == "leave" or st == "dying":
		if monsters.time - dmg_t > 0.25:
			dmg_t = monsters.time
			if Vfx.current:
				Vfx.current.spawn("hitSpark", o.x, o.y, 50, {"sc": 1.0, "add": true, "alpha": 0.6})
			if st == "fury" or st == "furyGo":
				say("Imune! Quebre as pedras rúnicas!", 1.8)
		return 0.0
	var d := dmg
	if o.armor:
		d *= 0.6
	if st == "stun":
		d *= 1.6
	return d


func halo(o: Dictionary, a: float):
	if o.dead or not on:
		return null
	var p := 0.5 + 0.5 * sin(monsters.time * 6.0)
	if o.st == "fury" or o.st == "furyGo":
		return [Color("#ffd27a"), (0.7 + 0.3 * p) * a, 5.0]
	if o.armor:
		return [Color("#ffb43a"), (0.45 + 0.3 * p) * a, 4.0]
	return null


# veios e olhos do besouro acesos (EMIT por cima, 'lighter')
func emit(o: Dictionary, spr: Sprite2D, es: Sprite2D, a: float) -> void:
	var et: Texture2D = _emit_tex.get(spr.texture.resource_path.get_file()) if spr.texture else null
	var r2 := Rect2(spr.region_rect.position / 2.0, spr.region_rect.size / 2.0)
	draw_info = {"x": o.x, "y": o.y - float(o.z), "sc": spr.scale.y, "rect": r2, "off": spr.offset, "tex": et}
	if not is_same(o, m) or et == null:
		es.visible = false
		return
	var p := power()
	es.visible = true
	es.texture = et
	es.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	es.material = _veio
	es.region_rect = r2
	es.scale = spr.scale * 2.0
	es.offset = spr.offset / 2.0
	es.position = spr.position
	es.modulate.a = a * minf(1.0, 0.42 + 0.45 * p + 0.2 * p * pulse(5.0))
	_veio.set_shader_parameter("t", monsters.time)
	_veio.set_shader_parameter("forca", p)


# enquanto falta uma fúria, a vida não passa do limite dela (a fúria sempre acontece)
func clamp_hp(o: Dictionary) -> void:
	if o.furyDone < 2:
		var f: float = (0.25 if o.furyDone > 0 else 0.5) * o.hp0 - 0.01
		if o.hp < f:
			o.hp = f


# ---------- tique por quadro (chamado no início de monUpdate) ----------
func tick(dt: float) -> void:
	for s in runes.stones:
		if s.flash > 0.0:
			s.flash -= dt
	if msg_t > 0.0:
		msg_t -= dt
	var t := monsters.time
	var i := 0
	while i < _later.size():
		if t >= float(_later[i].at):
			var f: Callable = _later[i].f
			_later.remove_at(i)
			f.call()
		else:
			i += 1
	if not on:
		if can_spawn():
			spawn()
		_update_view()
		return
	var o = m
	if o == null:
		on = false
		_update_view()
		return
	# se algo tirar o besouro da lista de monstros, ele volta com a mesma vida (nunca renasce cheio)
	if monsters.list.find(o) < 0 and not o.dead:
		if o.st == "leave":
			end_fight(false)
			_update_view()
			return
		o.erase("gone")
		monsters._make_node(o)
		monsters.list.append(o)
	# 10 minutos depois de aparecer, se não foi derrotado, volta para debaixo da terra
	if o.st != "dying" and o.st != "leave" and now() >= win_end:
		o.st = "leave"
		haz.clear()
		fx("bDust", o.x, o.y, {"sc": 2.0, "layer": "sorted"})
		fx("bCrackWarn", o.x, o.y, {"sc": 2.2, "layer": "ground"})
		if eng:
			say("O Besouro de Âmbar voltou para debaixo da terra.", 3.5)
	# luta começa quando o Jin chega perto do besouro e termina se o Jin for para muito longe
	var P := _P()
	var jd := Vector2(P.x - o.x, P.y - o.y).length()
	if not eng and jd < ENGAGE_R and o.st != "leave" and o.st != "dying" and monsters.active_zone():
		engage()
	elif eng and jd > FREE_R and o.st != "dying":
		disengage()
	if not eng:
		_update_view()
		return
	# fúria: o Jin fica fora do quadrado (empurrado até a borda mais próxima)
	if fury() and ((o.at < 1.2 and inside_p(P.x, P.y)) or inside(P.x, P.y)):
		pushing = true
	if pushing and (not fury() or not inside_p(P.x, P.y)):
		pushing = false
	if pushing:
		monsters.inv = maxf(monsters.inv, 0.3)
		var L := [[P.x - (BX - 245 - OUT), -1, 0], [(BX + 245 + OUT) - P.x, 1, 0], [P.y - (BY - 135 - OUT), 0, -1], [(BY + 135 + OUT) - P.y, 0, 1]]
		L.sort_custom(func(a, b): return a[0] < b[0])
		var st := minf(float(L[0][0]) + 2.0, 700.0 * dt)
		player.global_position = P + Vector2(L[0][1] * st, L[0][2] * st)
		if t - push_t > 0.5:
			push_t = t
			fx("staticBurst", player.global_position.x, player.global_position.y, {"sc": 1.0, "add": true})
	# espinhos e outros perigos no chão
	P = _P()
	for h in haz:
		if h.done or t < h.t0:
			continue
		if t > h.t1:
			h.done = true
			continue
		if Vector2(P.x - h.x, (P.y - h.y) * 1.4).length() < h.r and hit_jin(h.pow, h.kb, h.x, h.y, o):
			h.done = true
	haz = haz.filter(func(h): return not h.done and t <= h.t1 + 0.1)
	# choques entre as pedras (só na fúria)
	var S: Array = runes.stones
	arc_t -= dt
	if arc_t <= 0.0:
		arc_t = 0.055
		arcs = []
		if fury():
			for k in 4:
				var a: Dictionary = S[k]
				var b: Dictionary = S[(k + 1) % 4]
				if alive(a) and alive(b):
					arcs.append(bolt(a.x, a.y - 62, b.x, b.y - 62, 12, 14))
	if fury() and monsters.inv <= 0.0:
		for k in 4:
			var a: Dictionary = S[k]
			var b: Dictionary = S[(k + 1) % 4]
			if not alive(a) or not alive(b):
				continue
			var vx: float = b.x - a.x
			var vy: float = b.y - a.y
			var L2 := vx * vx + vy * vy
			var tt: float = ((P.x - a.x) * vx + (P.y - a.y) * vy) / L2
			if tt < 0.14 or tt > 0.86:
				continue
			var px: float = a.x + vx * tt
			var py: float = a.y + vy * tt
			if Vector2(P.x - px, (P.y - py) * 1.4).length() < 16:
				hit_jin(170, 260, px, py, o)
				fx("staticBurst", P.x, P.y, {"sc": 1.0, "add": true})
				break
	# estalos dos raios entre as pedras (sfxNoise .08 s, 2600 -> 900 Hz)
	if fury() and randf() < dt * 2.0:
		var sk: Dictionary = S[randi() % 4]
		if alive(sk) and GameAudio.current and GameAudio.current.ingame:
			GameAudio.current.hit(0.08, 0.05 * _vol(sk.x, sk.y), 2600.0, 900.0, 1.5, "bandpass")
	var pm := power()
	if not o.dead and o.st != "sleep":
		var n := dt * (16.0 if pm >= 1.0 else (9.0 if o.armor else 3.5))
		while randf() < n:
			n -= 1.0
			var a := randf() * 6.283
			var rr := (40.0 + randf() * 60.0) * sc
			motes.append({"x": o.x + cos(a) * rr, "y": o.y + sin(a) * rr * 0.4, "h": 4.0 + randf() * 20.0, "v": 20.0 + randf() * 30.0, "t": 0.0, "life": 1.0 + randf() * 0.8})
	for q in motes:
		q.t += dt
		q.h += q.v * dt
	motes = motes.filter(func(q): return q.t < q.life)
	_update_view()


func inside(x: float, y: float) -> bool:
	return x > IN_X0 and x < IN_X1 and y > IN_Y0 and y < IN_Y1


func inside_p(x: float, y: float) -> bool:
	return x > BX - 245 - OUT and x < BX + 245 + OUT and y > BY - 135 - OUT and y < BY + 135 + OUT


static func bolt(x0: float, y0: float, x1: float, y1: float, n: int, amp: float) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(x0, y0)])
	var dx := x1 - x0
	var dy := y1 - y0
	var l := maxf(1.0, Vector2(dx, dy).length())
	var nx := -dy / l
	var ny := dx / l
	for i in range(1, n):
		var t := float(i) / n
		var o := (randf() - 0.5) * 2.0 * amp * sin(t * PI)
		p.append(Vector2(x0 + dx * t + nx * o, y0 + dy * t + ny * o))
	p.append(Vector2(x1, y1))
	return p


# ---------- golpes do Jin nas pedras ----------
func hit_stone(s: Dictionary, dmg: float) -> bool:
	if not fury() or not alive(s):
		return false
	s.hp = maxf(0.0, s.hp - maxf(1.0, dmg))
	s.flash = 0.14
	if Vfx.current:
		Vfx.current.spawn("hitSpark", s.x, s.y, 55, {"sc": 1.3, "add": true})
	monsters._snd_hit_mon(_vol(s.x, s.y), false)
	if s.hp <= 0.0:
		fx("bShatter", s.x - 14, s.y, {"sc": 1.7, "layer": "sorted"})
		fx("bShatter", s.x + 14, s.y, {"sc": 1.7, "layer": "sorted"})
		fx("bDust", s.x, s.y, {"sc": 1.6, "layer": "sorted"})
		shake(0.22)
		monsters._snd_slam(_vol(s.x, s.y))
		var left := 0
		for q in runes.stones:
			if alive(q):
				left += 1
		if left > 0:
			say("Falta 1 pedra!" if left == 1 else "Faltam %d pedras!" % left, 1.8)
	return true


func rune_arc(rng: float, half_arc: float, dmg: float, fa: float) -> int:
	if not fury():
		return 0
	var n := 0
	var P := _P()
	for s in runes.stones:
		if not alive(s):
			continue
		var dx: float = s.x - P.x
		var dy: float = (s.y - 20 - P.y) * 1.4
		var d := Vector2(dx, dy).length()
		if d > rng + 46:
			continue
		if half_arc < PI:
			var da := absf(atan2(dy, dx) - fa)
			if da > PI:
				da = TAU - da
			if d > 50 and da > half_arc:
				continue
		if hit_stone(s, dmg):
			n += 1
	return n


func rune_fire(b: Dictionary) -> bool:
	if not fury():
		return false
	for s in runes.stones:
		if not alive(s):
			continue
		if Vector2(b.x - s.x, (b.y - s.y + 14) * 1.4).length() < 48 and float(b.get("z", 0.0)) < 110:
			var fer = main.get("feral") if main else null
			var f := 2.0 if (fer and fer.feral) else 1.0
			hit_stone(s, f + (1.0 if b.get("wild", false) else 0.0))
			return true
	return false


func rune_blocked(px: float, py: float) -> bool:
	return fury() and inside(px, py)


func stone_frame(s: Dictionary) -> int:
	if not on:
		return 0
	if not fury():
		return 1
	if s.hp <= 0.0:
		return 7
	var r: float = s.hp / STONE_HP
	if r <= 1.0 / 3.0:
		return 6
	if r <= 2.0 / 3.0:
		return 5
	if s.flash > 0.0:
		return 4
	return 2 if sin(monsters.time * 7.0 + float(s.v)) > 0 else 3


# ---------- desenho ----------
func _update_view() -> void:
	runes.refresh(self)
	_ground.queue_redraw()
	queue_redraw()
	_lines.queue_redraw()
	_update_bar()


func _draw_ground() -> void:
	var o = m
	if not on or o == null or o.dead or o.st == "sleep":
		return
	var p := pulse(5.0)
	var big: bool = o.armor or o.st == "fury"
	var R := 95.0 * sc / 1.35 * (1.0 if big else 0.8)
	var k := 1.0 if big else 0.5
	_ground.draw_texture_rect(_tex.floor, Rect2(o.x - R, o.y - 16.0 - R * 0.42, R * 2, R * 0.84), false, Color(1, 1, 1, (0.28 + 0.14 * p) * k))


func _draw() -> void:
	if not on:
		return
	var o = m
	var t := monsters.time
	for q in motes:
		var k: float = q.t / q.life
		var al := sin(PI * k) * 0.9
		var c := Color("#ffe2a0") if k < 0.5 else Color("#ffb43a")
		c.a = al
		draw_rect(Rect2(round(q.x), round(q.y - q.h), 2, 2), c)
	if not arcs.is_empty():
		for wc in [[8.0, Color(1, 170 / 255.0, 60 / 255.0, 0.22)], [3.5, Color(1, 210 / 255.0, 122 / 255.0, 0.75)], [1.4, Color(1, 248 / 255.0, 220 / 255.0, 0.95)]]:
			for p in arcs:
				draw_polyline(p, wc[1], wc[0], true)
		if o != null and fury():
			for s in runes.stones:
				if not alive(s) or randf() < 0.45:
					continue
				draw_polyline(bolt(s.x, s.y - 62, o.x, o.y - 50 * sc, 8, 10), Color(1, 214 / 255.0, 140 / 255.0, 0.55), 1.6, true)
		for s in runes.stones:
			if alive(s):
				draw_texture_rect(_tex.stone, Rect2(s.x - 22, s.y - 62 - 22, 44, 44), false)
	# estrelinhas de atordoado
	if o != null and o.st == "stun":
		var cx: float = o.x
		var cy: float = o.y - 118 * sc / 1.35
		for k in 5:
			var a := t * 3.0 + k * 1.2566
			var x := roundf(cx + cos(a) * 30)
			var y := roundf(cy + sin(a) * 9)
			var c := Color("#ffe9a8") if k % 2 == 1 else Color("#ffc14d")
			draw_rect(Rect2(x - 2, y - 2, 4, 4), c)
			draw_rect(Rect2(x - 1, y - 4, 2, 8), c)
			draw_rect(Rect2(x - 4, y - 1, 8, 2), c)


# raios entre as pedras por cima da noite
func _draw_light_lines() -> void:
	if not on or arcs.is_empty():
		return
	var n := clampf(float(monsters.solar.state.get("nightness", 0.0)) if monsters.solar else 0.0, 0.0, 1.0)
	for wc in [[10.0, Color(1, 170 / 255.0, 60 / 255.0, 0.12 + 0.25 * n)], [2.0, Color(1, 248 / 255.0, 220 / 255.0, 0.3 + 0.6 * n)]]:
		for p in arcs:
			_lines.draw_polyline(p, wc[1], wc[0], true)


# luz depois da escuridão da noite, como o lobo e os vaga-lumes (__bossLights)
func night_lights_draw(nl: NightLights, n: float, _clk: float) -> void:
	if not on:
		return
	if not Solar.lighting:
		n = 0.0   # v510 __bossLights: noite 0 com a Luz desligada
	var t := monsters.time
	var o = m
	var p := power()
	var L := func(tex: Texture2D, x: float, y: float, r: float, a: float, sy := 1.0):
		if a > 0.01:
			nl.add_light(tex, Rect2(x - r, y - r * sy, r * 2, r * 2 * sy), minf(1.0, a))
	if o != null and draw_info != null:
		var d: Dictionary = draw_info
		var fade: float = maxf(0.0, 1.0 - float(o.get("deadT", 0.0)) / 2.5) if o.dead else 1.0
		var cx: float = d.x
		var cy: float = d.y - 50 * d.sc
		var R: float = (80 + 45 * p) * d.sc
		L.call(_tex.amb, cx, cy, R, (0.04 + 0.22 * n) * (0.45 + 0.55 * p) * (0.8 + 0.2 * pulse(3.0)) * fade, 0.7)
		L.call(_tex.amb, d.x, d.y, R * 1.15, (0.04 + 0.24 * n) * (0.5 + 0.5 * p) * fade, 0.32)
		if n > 0.02 and d.tex != null:
			var rr: Rect2 = d.rect
			var off: Vector2 = d.off
			nl.add_region(d.tex, rr, Rect2(d.x + off.x * d.sc, d.y + off.y * d.sc, rr.size.x * 2.0 * d.sc, rr.size.y * 2.0 * d.sc), minf(1.0, n * (0.55 + 0.45 * p) * fade * (0.8 + 0.2 * pulse(5.0))))
	for q in motes:
		var k: float = q.t / q.life
		L.call(_tex.hot, q.x, q.y - q.h, 7, (0.1 + 0.5 * n) * sin(PI * k))
	if eng:
		var fu := fury()
		for s in runes.stones:
			if not alive(s):
				continue
			L.call(_tex.amb, s.x, s.y - 58, 62.0 if fu else 42.0, ((0.08 + 0.32 * n) if fu else (0.04 + 0.18 * n)) * ((0.7 + 0.3 * pulse(7.0)) if fu else 1.0))
			if n > 0.02:
				var f := stone_frame(s)
				if f >= 1 and f <= 6:
					runes.light_region(nl, s, f, minf(1.0, n * (0.9 if fu else 0.5)))
	for pts in arcs:
		var i := 2
		while i < pts.size() - 1:
			L.call(_tex.amb, pts[i].x, pts[i].y, 34, 0.04 + 0.16 * n)
			i += 5
	for h in haz:
		if t < h.t0 - 0.15 or t > h.t1:
			continue
		var k := clampf((t - h.t0 + 0.15) / (h.t1 - h.t0 + 0.15), 0.0, 1.0)
		L.call(_tex.amb, h.x, h.y - 12, h.r * 1.3, (0.06 + 0.34 * n) * sin(PI * k), 0.6)
	if o != null and o.st == "stun" and draw_info != null:
		L.call(_tex.hot, draw_info.x, draw_info.y - 118 * draw_info.sc / 1.35, 34, 0.15 + 0.45 * n)


# ---------- barra do chefe ----------
func _update_bar() -> void:
	var show: bool = on and eng and m != null
	_bar.visible = show
	if show:
		_bar.queue_redraw()


func status_text() -> String:
	if msg_t > 0.0:
		return msg
	if m == null:
		return ""
	if m.st == "fury":
		var n := 0
		for s in runes.stones:
			if alive(s):
				n += 1
		return "Pedras rúnicas: %d de 4" % n
	if m.st == "stun":
		return "Atordoado!"
	if m.armor:
		return "Couraça de Âmbar"
	return ""


var _shown := 1.0


func _draw_bar() -> void:
	if m == null:
		return
	var vs := _bar.size
	var portrait := vs.y > vs.x
	var w := vs.x * 0.72 if portrait else minf(vs.x * 0.34, 360.0)
	var fs_n := clampf(vs.x * 0.018, 12.0, 17.0)
	var fs_s := clampf(vs.x * 0.015, 11.0, 14.0)
	var bh := clampf(vs.x * 0.014, 9.0, 13.0)
	var total := fs_n + 3 + bh + 4 + 3 + fs_s * 1.2
	var x0 := (vs.x - w) / 2.0
	var y0 := (102.0 if portrait else vs.y - 10.0 - total)
	var gold := Color("#f4d98a")
	var sh := Color(0, 0, 0, 0.9)
	_text_c("Besouro de Âmbar", Vector2(vs.x / 2.0, y0 + fs_n), fs_n, gold, sh)
	Monsters.Poderes.selo(_bar, "terra", Vector2(vs.x / 2.0 - _font.get_string_size("Besouro de Âmbar", HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs_n)).x / 2.0 - fs_n, y0 + fs_n * 0.66), fs_n * 0.72)
	var by := y0 + fs_n + 3 + 2
	var fury_on: bool = m.st == "fury" or m.st == "furyGo"
	if m.armor:
		_bar.draw_rect(Rect2(x0 - 6, by - 6, w + 12, bh + 12), Color(1, 180 / 255.0, 58 / 255.0, 0.25))
	_bar.draw_rect(Rect2(x0 - 4, by - 4, w + 8, bh + 8), Color("#211416"))
	_bar.draw_rect(Rect2(x0 - 2, by - 2, w + 4, bh + 4), Color("#c79c61"))
	_bar.draw_rect(Rect2(x0, by, w, bh), Color("#1d130d"))
	var r := clampf(ratio(m), 0.0, 1.0)
	_shown += (r - _shown) * 0.25
	var fw := w * _shown
	if fw > 0.5:
		var c0 := Color("#fff0c0") if fury_on else Color("#ecc77c")
		var c1 := Color("#ffb43a") if fury_on else Color("#c78a2e")
		var c2 := Color("#c06a14") if fury_on else Color("#8a5a1e")
		var cols := PackedColorArray([c0, c0, c1, c2, c2, c1])
		var pts := PackedVector2Array([Vector2(x0, by), Vector2(x0 + fw, by), Vector2(x0 + fw, by + bh * 0.55), Vector2(x0 + fw, by + bh), Vector2(x0, by + bh), Vector2(x0, by + bh * 0.55)])
		_bar.draw_polygon(pts, cols)
	for f in [0.75, 0.5, 0.25]:
		_bar.draw_rect(Rect2(x0 + w * f, by, 2, bh), Color(33 / 255.0, 20 / 255.0, 22 / 255.0, 0.67))
	var st := status_text()
	if st != "":
		_text_c(st, Vector2(vs.x / 2.0, by + bh + 2 + 3 + fs_s), fs_s, Color("#ffe2a0"), sh)


func _text_c(t: String, p: Vector2, fs: float, c: Color, sh: Color) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
	var pos := Vector2(p.x - w / 2.0, p.y)
	for o in [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]:
		_bar.draw_string(_font, pos + o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), sh)
	_bar.draw_string(_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), c)


# ---------- testes ----------
func test_spawn(minutes := 10.0) -> void:
	_beaten = ""
	done_id = ""
	if on:
		win_end = now() + minutes * 60.0
	else:
		force = now() + minutes * 60.0
	player.global_position = Vector2(BX, BY + 190)
