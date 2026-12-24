class_name Feral
extends Node
# Habilidades do Jin feral (v-hab1 da v508): FSK, feralSkillStart/Begin/Hit/Fx/Update, investida do Olhar
# (dash), mvfxSkillHit (efeitos em folha e golpes em arco nos monstros). A pose do Jin durante a habilidade
# vem das folhas feralSk* (4 linhas: costas, frente, leste, oeste × 4 quadros de 384 px).

const FSK := {
	"garras": {"n": "Garras de Fogo", "im": "feralSkGarras", "dur": 0.8, "cd": 0.9, "seq": [[0, 0.06], [1, 0.16], [2, 0.3], [1, 0.4], [2, 0.56], [3, 0.8]], "hits": [0.22, 0.48]},
	"rugido": {"n": "Rugido Flamejante", "im": "feralSkRugido", "dur": 1.05, "cd": 4.0, "seq": [[0, 0.1], [1, 0.36], [2, 0.85], [3, 1.05]], "hits": [0.38]},
	"olhar": {"n": "Olhar Feral", "im": "feralSkOlhar", "dur": 0.95, "cd": 8.0, "seq": [[0, 0.1], [1, 0.4], [2, 0.75], [3, 0.95]], "hits": [0.42]},
	"punhos": {"n": "Punhos Escaldantes", "im": "feralSkPunhos", "dur": 0.72, "cd": 1.2, "seq": [[0, 0.08], [1, 0.26], [2, 0.52], [3, 0.72]], "hits": [0.3]},
	"pisadas": {"n": "Pisadas Relâmpago", "im": "feralSkPisadas", "dur": 0.72, "cd": 6.0, "seq": [[0, 0.08], [1, 0.3], [2, 0.52], [3, 0.72]], "hits": [0.32]},
}
const ORDER := ["garras", "rugido", "olhar", "punhos", "pisadas"]
const ROW := [0, 2, 2, 2, 1, 3, 3, 3]        # N, NE, L, SE, S, SO, O, NO -> linha da folha
const CELL := 384.0
const ANCHOR := 355.0
const K := 0.87
const DASH_REACH := {"garras": 70.0, "punhos": 80.0, "rugido": 120.0}
const DASH_SPEED := 900.0
const FILE := "user://feral.json"

static var current: Feral = null
var player: Node2D
var fire: FireMagic
var monsters: Monsters
var vitals: Vitals
var feral := false              # FERAL (o sangue feral despertou na cena do Lobo)
var cd := {}                    # FSK_CD
var request := ""               # feralSkillReq
var hit_wolf: Callable          # feralHitWolf(range, halfArc, kind), quando o Lobo existir
var lobo_target: Callable       # olharTarget: o Lobo durante o treino, se não houver monstro
var mark = null                 # MVFX_MARK (alvo do Olhar)
var beam_sel := 0               # "Feixe do Olhar" (0 = automático: variação 8 de frente e de lado)
var _beams: Dictionary = {}
var _beam_node: Node2D
var _back_node: Node2D
var _beam_glow: Node2D          # o feixe também volta a brilhar depois da escuridão da noite
var _back_glow: Node2D
var night_fn: Callable
var _tex := {}
# v510 (FSKV): folhas novas das habilidades, uma por linha (0 costas, 1 frente, 2 leste, 3 oeste) e poder,
# 16 quadros em 4×4 de 384. Carregadas em segundo plano só na direção em uso; sem a folha nova pronta,
# vale a folha antiga (como na v510).
const SKV_MAX := 10                # folhas novas guardadas na memória (duas direções inteiras)
var skv := {}                      # data/fskv.json: n, prep, roar, eyes, backHead
var _skv_tex := {}                 # "linha_poder" -> Texture2D
var _skv_req := {}                 # "linha_poder" -> caminho pedido
var _skv_order: Array = []
var _trail := 0.0


func _ready() -> void:
	current = self
	if FileAccess.file_exists(FILE):
		var j = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		feral = j is Dictionary and bool(j.get("feral", false))
	for k in ORDER:
		cd[k] = 0.0
	_beams = JSON.parse_string(FileAccess.get_file_as_string("res://data/beams.json"))
	var sj = JSON.parse_string(FileAccess.get_file_as_string("res://data/fskv.json"))
	if sj is Dictionary:
		skv = sj
	if player:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_beam_node = Node2D.new()
		_beam_node.name = "OlharBeams"
		_beam_node.material = add
		_beam_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_beam_node.z_index = 1
		_beam_node.draw.connect(_draw_beams.bind(_beam_node))
		player.add_child(_beam_node)
		_back_node = Node2D.new()
		_back_node.name = "OlharBack"
		var bm := ShaderMaterial.new()
		bm.shader = load("res://scripts/beam_back.gdshader")
		_back_node.material = bm
		_back_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_back_node.z_index = 1
		_back_node.draw.connect(_draw_back.bind(_back_node))
		player.add_child(_back_node)


# ---------- Olhar Feral: feixes animados (20 variações do autor, 16 quadros) presos aos olhos ----------
# olhos medidos na folha do Olhar, px da célula de 384. Linha: 1 frente, 2 leste, 3 oeste; costas sem olhos.
const OLHAR_EYES := {1: [[[175, 152], [198, 152]], [[166, 152], [196, 152]], [[157, 157], [186, 157]], [[150, 152], [173, 152]]],
	2: [[[229, 151]], [[222, 149]], [[222, 149]], [[226, 148]]], 3: [[[167, 126]], [[156, 135]], [[150, 137]], [[143, 135]]]}
const BEAM_FRONT_K := 1.25
const BEAM_SIDE_K := 0.62
const BEAM_PEAK_T := 0.575
const BEAM_END_T := 0.9
const BACK_HEAD := [[190, 140], [186, 140], [188, 140], [190, 140]]
const BACK_K := 1.2
const BACK_AY := 83.0


# a textura tem de ficar guardada: o desenho só leva o RID, e um load() solto some depois do _draw
func _vtex(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load("res://assets/vfx/%s.png" % n)
	return _tex[n]


func _beam_var(side: bool) -> Dictionary:
	var bv: Array = _beams.beamVar
	var n := beam_sel if beam_sel > 0 else 8
	return bv[clampi(n, 1, bv.size()) - 1]


func _olhar_on() -> bool:
	return feral and player.skill != null and player.skill.k == "olhar"


func _pose_f() -> int:
	var f := 3
	for p in FSK.olhar.seq:
		if player.skill.t < float(p[1]):
			f = int(p[0])
			break
	return f


func _beam_frame(n: int, pk: int, tt: float) -> int:
	var v: float = tt / BEAM_PEAK_T * pk if tt < BEAM_PEAK_T else pk + (tt - BEAM_PEAK_T) / (BEAM_END_T - BEAM_PEAK_T) * (n - pk)
	return clampi(int(floor(v)), 0, n)


func attach_glow(parent: Node, nf: Callable) -> void:
	night_fn = nf
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_beam_glow = Node2D.new()
	_beam_glow.material = add
	_beam_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_beam_glow.draw.connect(_draw_beams.bind(_beam_glow))
	parent.add_child(_beam_glow)
	_back_glow = Node2D.new()
	var bm := ShaderMaterial.new()
	bm.shader = load("res://scripts/beam_back.gdshader")
	_back_glow.material = bm
	_back_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back_glow.draw.connect(_draw_back.bind(_back_glow))
	parent.add_child(_back_glow)


func update_beams() -> void:
	if _beam_node == null:
		return
	var on := _olhar_on()
	var row: int = ROW[player.dir] if on else -1
	_beam_node.visible = on and row != 0
	_back_node.visible = on and row == 0
	if _beam_node.visible:
		_beam_node.queue_redraw()
	if _back_node.visible:
		_back_node.queue_redraw()
	if _beam_glow:
		var night := float(night_fn.call()) if night_fn.is_valid() else 0.0
		_beam_glow.visible = _beam_node.visible and night > 0.02
		_back_glow.visible = _back_node.visible and night > 0.02
		for g in [_beam_glow, _back_glow]:
			if g.visible:
				g.position = player.global_position
				g.modulate.a = 0.85 * night
				g.queue_redraw()


func _draw_beams(c: Node2D) -> void:
	if not _olhar_on():
		return
	var row: int = ROW[player.dir]
	if row == 0 or not OLHAR_EYES.has(row):
		return
	var V := _beam_var(row != 1)
	var im := _vtex("vfx_beams%d" % int(V.sheet))
	var F: Dictionary = V.frames[_beam_frame(15, int(V.get("peak", 8)), player.skill.t)]
	var E: Array = OLHAR_EYES[row][_pose_f()]
	# v510: olhos medidos em cada quadro da folha nova
	if skv_tex("olhar", row) != null and skv.eyes.has(str(row)):
		E = skv.eyes[str(row)][skv_idx(player.skill)]
	var sc: float = player.SCALE * K
	var w := CELL * sc
	var x0 := -w / 2.0
	var y0 := -ANCHOR * sc + float(player._spr.position.y)
	var src := Rect2(F.x, F.y, F.w, F.h)
	if row == 1:
		var mx: float = (E[0][0] + E[1][0]) / 2.0
		var my: float = (E[0][1] + E[1][1]) / 2.0
		var k: float = (E[1][0] - E[0][0]) / float(V.spacing) * BEAM_FRONT_K * sc
		c.draw_texture_rect_region(im, Rect2(roundf(x0) + mx * sc - F.ax * k, roundf(y0) + my * sc - F.ay * k, F.w * k, F.h * k), src)
	else:
		var k := BEAM_SIDE_K * sc
		var ex: float = roundf(x0) + E[0][0] * sc
		var ey: float = roundf(y0) + E[0][1] * sc
		c.draw_set_transform(Vector2(ex, ey), 0, Vector2(-1 if row == 3 else 1, 1))
		c.draw_texture_rect_region(im, Rect2(-F.ax * k, -F.ay * k, F.w * k, F.h * k), src)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)


# de costas: a luz vem da frente e vaza em volta da cabeça; a parte sobre o Jin some
func _draw_back(c: Node2D) -> void:
	if not _olhar_on():
		return
	var B: Dictionary = _beams.beamBack
	var im := _vtex("vfx_beamBack")
	var jin: Texture2D = tex("olhar")
	var nv := skv_tex("olhar", 0)
	var j := skv_idx(player.skill)
	var n: int = B.frames.size() - 1
	var F: Dictionary = B.frames[_beam_frame(n, int(B.peak), player.skill.t)]
	var f := _pose_f()
	var sc: float = player.SCALE * K
	var w := CELL * sc
	var x0 := roundf(-w / 2.0)
	var y0 := roundf(-ANCHOR * sc + float(player._spr.position.y))
	var H: Array = BACK_HEAD[f]
	var k := BACK_K * sc
	var mat: ShaderMaterial = c.material
	var uv := Vector2(f * CELL, 0.0)
	if nv != null:   # v510: cabeça de costas e recorte da silhueta pelo quadro da folha nova
		H = skv.backHead[j]
		jin = nv
		uv = Vector2((j % 4) * CELL, (j / 4) * CELL)
	var js := jin.get_size()
	mat.set_shader_parameter("jin_tex", jin)
	mat.set_shader_parameter("jin_rect", Vector4(x0, y0, w, w))
	mat.set_shader_parameter("jin_uv", Vector4(uv.x / js.x, uv.y / js.y, CELL / js.x, CELL / js.y))
	c.draw_texture_rect_region(im, Rect2(x0 + H[0] * sc - F.w / 2.0 * k, y0 + H[1] * sc - BACK_AY * k, F.w * k, F.h * k), Rect2(F.x, F.y, F.w, F.h))


func set_feral(v: bool) -> void:
	feral = v
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"feral": v}))
	if v:
		for k in ORDER:
			tex(k)


# ---------- folhas da v510 ----------
func skv_idx(sk) -> int:   # fskvIdx: o quadro segue o tempo da habilidade
	return clampi(int(floor(float(sk.t) / float(FSK[sk.k].dur) * 16.0)), 0, 15)


# ja: espera a folha acabar de carregar (o Jin feral antigo não aparece mais no lugar dela)
func skv_tex(k: String, row := -1, ja := false) -> Texture2D:
	if skv.is_empty():
		return null
	if row < 0:
		row = ROW[player.dir]
	var key := "%d_%s" % [row, k]
	if _skv_tex.has(key):
		return _skv_tex[key]
	_skv_request(key)
	if ja and _skv_req.has(key):
		_skv_tex[key] = ResourceLoader.load_threaded_get(_skv_req[key])
		_skv_order.append(key)
		_skv_req.erase(key)
	_skv_poll()
	return _skv_tex.get(key)


func _skv_request(key: String) -> void:
	if _skv_tex.has(key) or _skv_req.has(key):
		return
	var path := "res://assets/feral/v510/r%s.webp" % key
	if ResourceLoader.load_threaded_request(path) == OK:
		_skv_req[key] = path


func _skv_poll() -> void:
	for key in _skv_req.keys():
		var path: String = _skv_req[key]
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_skv_tex[key] = ResourceLoader.load_threaded_get(path)
			_skv_order.append(key)
			_skv_req.erase(key)
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_skv_req.erase(key)
	# guarda só as mais recentes; a da direção atual nunca sai
	var cur: int = ROW[player.dir] if player else -1
	var i := 0
	while _skv_order.size() > SKV_MAX and i < _skv_order.size():
		var k0: String = _skv_order[i]
		if k0.begins_with("%d_" % cur):
			i += 1
			continue
		_skv_tex.erase(k0)
		_skv_order.remove_at(i)


# as 5 folhas da direção em uso, antes do primeiro golpe (feralPreload da v510): uma de cada vez e só
# depois de o Jin ficar meio segundo na mesma direção, para não subir várias folhas grandes no mesmo quadro
var _skv_row := -1
var _skv_hold := 0.0


func skv_preload(dt := 0.0) -> void:
	if skv.is_empty() or player == null:
		return
	_skv_poll()
	var row: int = ROW[player.dir]
	if row != _skv_row:
		_skv_row = row
		_skv_hold = 0.0
	_skv_hold += dt
	if _skv_hold < 0.5 or not _skv_req.is_empty():
		return
	for k in ORDER:
		var key := "%d_%s" % [row, k]
		if not _skv_tex.has(key):
			_skv_request(key)
			return


func tex(k: String) -> Texture2D:
	if not _tex.has(k):
		_tex[k] = load("res://assets/feral/%s.png" % FSK[k].im)
	return _tex[k]


func cd_frac(k: String) -> float:
	return clampf(float(cd.get(k, 0.0)) / (float(FSK[k].cd) * cd_mul(k)), 0.0, 1.0)


func cd_mul(k: String) -> float:
	return Levels.current.cd_mul(k) if Levels.current else 1.0


func _busy() -> bool:
	return player.special or player.skill != null or player.cast != null or player.stagger > 0.0 or player.jump_z > 0.0 or player.jump_v > 0.0


func chest_z() -> float:
	return (ANCHOR - 230.0) * player.SCALE * K


# ---------- início ----------
func begin(k: String) -> bool:
	var s: Dictionary = FSK.get(k, {})
	if not feral or s.is_empty() or _busy() or float(cd.get(k, 0.0)) > 0.0:
		return false
	player.skill = {"k": k, "t": 0.0, "hit": 0}
	if vitals:
		vitals.spend(k)
	cd[k] = float(s.cd) * (0.7 if player.quick_t > 0.0 else 1.0) * cd_mul(k)
	var au := GameAudio.current
	if au:
		if k == "rugido":
			au.tone(180, 120, 0.3, 0.03, "sawtooth")
		elif k == "olhar":
			au.tone(520, 880, 0.35, 0.025, "sine")
		else:
			fire.snd_charge()
	return true


func _target(max_d: float):
	var best = null
	var bd := max_d
	var P: Vector2 = player.global_position
	if monsters:
		for m in monsters.list:
			if m.dead:
				continue
			var dd := Vector2(m.x - P.x, (m.y - P.y) * 1.4).length()
			if dd < bd:
				bd = dd
				best = m
	if best == null and lobo_target.is_valid():
		best = lobo_target.call(max_d)
	return best


func _face(t) -> void:
	var a := atan2(t.y - player.global_position.y, t.x - player.global_position.x)
	player.dir = posmod(int(round((a + PI / 2.0) / (PI / 4.0))), 8)


func _reach(k: String, t) -> float:
	var r := 30.0
	if t is Dictionary and t.has("t") and Monsters.MON_T.has(t.t):
		r = float(Monsters.MON_T[t.t].r)
	return float(DASH_REACH[k]) + r


func olhar_mark(t) -> void:
	mark = t
	if Vfx.current == null:
		return
	for e in Vfx.current.list:
		if e.k == "targetMark" and e.get("mark", false):
			return
	var e: Dictionary = Vfx.current.spawn("targetMark", t.x, t.y, 0, {"sc": 1.3, "glow": true, "until": Vfx.current.clock + maxf(0.5, player.focus_t), "alpha": 0.9,
		"follow": func():
			var q = mark
			if q == null or q.dead or player.focus_t <= 0.0:
				return null
			return {"x": q.x, "y": q.y, "z": float(q.get("z", 0.0)) + float(q.get("markZ", 30.0))}})
	e.mark = true


# feralSkillStart: com o Olhar ativo, as habilidades de perto avançam até o alvo antes do golpe
func start(k: String) -> bool:
	if player.dash != null:
		return false
	if vitals and not (float(cd.get(k, 0.0)) > 0.0) and not vitals.can_cast(k):
		return false
	if feral and player.focus_t > 0.0 and DASH_REACH.has(k) and not _busy() and not (float(cd.get(k, 0.0)) > 0.0):
		var tg = _target(620.0)
		if tg != null:
			_face(tg)
			olhar_mark(tg)
			var P: Vector2 = player.global_position
			var dx: float = tg.x - P.x
			var dy: float = tg.y - P.y
			var dist := Vector2(dx, dy * 1.4).length()
			var reach := _reach(k, tg)
			if dist > reach:
				var L := maxf(0.0001, Vector2(dx, dy).length())
				var go := L * (1.0 - reach / dist) + 6.0
				player.dash = {"k": k, "tg": tg, "t": 0.0, "max": minf(0.7, go / DASH_SPEED) + 0.03, "vx": dx / L * DASH_SPEED, "vy": dy / L * DASH_SPEED}
				if Vfx.current:
					Vfx.current.spawn("dashDust", P.x, P.y, 0, {"sc": 1.4, "flip": dx < 0, "alpha": 0.85})
				fire._noise(0.25, 1400, 500, 1, 0.14)
				return true
	return begin(k)


func _dash_update(dt: float) -> void:
	var D = player.dash
	if D == null:
		return
	if not feral or player.special:
		player.dash = null
		return
	D.t += dt
	var tg = D.tg
	var arrive := false
	var P: Vector2 = player.global_position
	if tg != null and not tg.dead:
		var dx: float = tg.x - P.x
		var dy: float = tg.y - P.y
		var L := maxf(0.0001, Vector2(dx, dy).length())
		if Vector2(dx, dy * 1.4).length() <= _reach(D.k, tg):
			arrive = true
		else:
			D.vx = dx / L * DASH_SPEED
			D.vy = dy / L * DASH_SPEED
			_face(tg)
	if not arrive and D.t <= D.max:
		var o: Vector2 = player.global_position
		player._move(D.vx * dt, D.vy * dt)
		if player.global_position.distance_to(o) < DASH_SPEED * dt * 0.15:
			arrive = true
		if randf() < dt * 40.0:
			var q: Vector2 = player.global_position
			fire.parts.append({"x": q.x + (randf() - 0.5) * 16, "y": q.y + (randf() - 0.5) * 6, "z": 20 + randf() * 50, "vx": -D.vx * 0.08, "vy": -D.vy * 0.08, "vz": 10.0, "life": 0.25, "age": 0.0, "col": "fire", "r": 1 + randf()})
	if arrive or D.t > D.max:
		player.dash = null
		if tg != null and not tg.dead:
			_face(tg)
		begin(D.k)


# ---------- golpes ----------
func _vfx(k: String, x: float, y: float, z: float, o: Dictionary) -> Dictionary:
	return Vfx.current.spawn(k, x, y, z, o) if Vfx.current else {}


func _snd_skill(k: String) -> void:
	var au := GameAudio.current
	if au == null or not au.gate("skill", 2, 0.25, 0.5):
		return
	if au.file({"garras": "claw", "rugido": "roar", "olhar": "gaze", "punhos": "punch", "pisadas": "stomp"}.get(k, "gaze"), 1.0):
		return
	match k:
		"garras":
			au.hit(0.18, 0.2, 2600, 700, 2)
			au.tone(900, 300, 0.16, 0.045, "sawtooth")
		"rugido":
			au.tone(160, 70, 0.9, 0.22, "sawtooth")
			au.hit(0.9, 0.16, 400, 140, 1, "lowpass")
		"olhar":
			au.tone(420, 1240, 0.45, 0.07, "sine")
			au.tone(1240, 1560, 0.2, 0.04, "sine")
		"punhos":
			au.hit(0.2, 0.32, 500, 90, 0.7, "lowpass")
			au.tone(110, 40, 0.22, 0.28, "sine")
		"pisadas":
			au.tone(90, 40, 0.25, 0.32, "sine")
			au.hit(0.25, 0.22, 600, 120, 0.8, "lowpass")
			au.tone(240, 80, 0.3, 0.1, "triangle")


# mvfxSkillHit
func _mvfx_hit(k: String, i: int) -> void:
	var d: Vector2 = FireMagic.FIRE_DIR[player.dir]
	var z := chest_z()
	var west := d.x < -0.1
	var P: Vector2 = player.global_position
	_snd_skill(k)
	if k == "garras":
		_vfx("clawFire", P.x + d.x * 42, P.y + d.y * 24, z, {"sc": 2.2, "light": 60, "glow": true, "flip": (i % 2 == 1) != west, "layer": "sorted", "sdy": -1.0 if d.y < -0.1 else 1.0})
		if monsters:
			monsters.hit_arc(110, 1.0, 1, "garras", 120)
	elif k == "rugido":
		_vfx("fireNova", P.x, P.y, 0, {"sc": 2.4, "light": 150, "glow": true, "layer": "sorted", "split": "foot"})
		_vfx("shockEmber", P.x, P.y, 0, {"sc": 2.3, "glow": true, "delay": 0.12, "alpha": 0.9, "layer": "sorted", "split": "foot"})
		if monsters:
			monsters.hit_arc(200, PI, 2, "rugido", 320)
	elif k == "olhar":
		var until := (Vfx.current.clock if Vfx.current else 0.0) + 8.0
		_vfx("powerAura", P.x, P.y, 0, {"sc": 2.2, "glow": true, "until": until, "alpha": 0.85, "layer": "sorted", "split": "aura",
			"follow": func(): return {"x": player.global_position.x, "y": player.global_position.y, "z": 0.0} if player.focus_t > 0.0 else null})
		var tg = _target(520.0)
		if tg != null:
			mark = tg
			var e := _vfx("targetMark", tg.x, tg.y, 0, {"sc": 1.3, "glow": true, "until": until, "alpha": 0.9,
				"follow": func():
					var t = mark
					if t == null or t.dead or player.focus_t <= 0.0:
						return null
					return {"x": t.x, "y": t.y, "z": float(t.get("z", 0.0)) + float(t.get("markZ", 30.0))}})
			if not e.is_empty():
				e.mark = true
	elif k == "punhos":
		var px := P.x + d.x * 44
		var py := P.y + d.y * 24
		_vfx("critHit", px, py, z, {"sc": 1.6, "light": 110, "glow": true, "rot": atan2(d.y, d.x), "add": true, "layer": "sorted", "sdy": -1.0 if d.y < -0.1 else 1.0})
		_vfx("punchHit", px, py, z, {"sc": 2.0, "glow": true, "flip": west, "layer": "sorted", "sdy": -1.0 if d.y < -0.1 else 1.0})
		if monsters:
			monsters.hit_arc(130, 0.65, 3.0 if i == 0 else 1.5, "punhos", 260)
	elif k == "pisadas":
		_vfx("staticBurst", P.x, P.y, 4, {"sc": 1.6, "light": 70, "glow": true, "add": true, "moon": true, "layer": "sorted", "split": "foot"})
		_vfx("groundSlam", P.x, P.y, 0, {"sc": 1.5, "layer": "sorted", "split": "foot", "alpha": 0.85})
		var until := (Vfx.current.clock if Vfx.current else 0.0) + 6.0
		var aura := func(): return {"x": player.global_position.x, "y": player.global_position.y, "z": 52.0 + player.jump_z} if player.quick_t > 0.0 else null
		_vfx("lightRing", P.x, P.y, 52, {"sc": 1.15, "glow": true, "until": until, "add": true, "alpha": 0.95, "follow": aura, "layer": "sorted", "split": "mid"})
		_vfx("lightSparks", P.x, P.y, 52, {"sc": 1.1, "glow": true, "until": until, "add": true, "alpha": 0.9, "follow": aura, "layer": "sorted", "split": "mid"})
		if monsters:
			monsters.hit_arc(115, PI, 1, "pisadas", 200)
		if Passivas.tem("pmf"):
			Passivas.current.chao_em_brasa(P)


# feralSkillHit
func _hit(k: String, i: int) -> void:
	_mvfx_hit(k, i)
	var d: Vector2 = FireMagic.FIRE_DIR[player.dir]
	var base := atan2(d.y, d.x)
	var z := chest_z()
	var focus := 1.25 if player.focus_t > 0.0 else 1.0
	var P: Vector2 = player.global_position
	if k == "garras":
		var r := 58.0 * focus
		var sg := 1.0 if i % 2 == 1 else -1.0
		for j in 16:
			var u := j / 15.0
			var a := base + sg * (-0.95 + 1.9 * u)
			fire.parts.append({"x": P.x + cos(a) * r, "y": P.y + sin(a) * r * 0.55, "z": z + (u - 0.5) * -26.0 * sg, "vx": -sin(a) * sg * 70 + d.x * 30, "vy": cos(a) * sg * 40 + d.y * 20, "vz": 8.0, "life": 0.28 + u * 0.08, "age": 0.0, "col": "fire", "r": 1.6 + randf()})
		_wolf(r + 50, 1.0, "garras")
		fire._noise(0.12, 2600, 900, 1.2, 0.14)
	elif k == "rugido":
		player.skill.wave = 0
		player.shake = maxf(player.shake, 0.35)
		fire.booms.append({"x": P.x + d.x * 30, "y": P.y + d.y * 18, "z": z + 16, "age": 0.0, "big": 1.2, "soft": false})
		_wolf(190 * focus, 0.75, "rugido")
		fire._noise(0.65, 320, 90, 0.9, 0.38, "lowpass")
		if GameAudio.current:
			GameAudio.current.tone(150, 70, 0.5, 0.05, "sawtooth")
	elif k == "olhar":
		player.focus_t = 8.0
		if GameAudio.current:
			GameAudio.current.tone(880, 1320, 0.25, 0.02, "triangle")
	elif k == "punhos":
		var px := P.x + d.x * 44
		var py := P.y + d.y * 24
		fire.booms.append({"x": px, "y": py, "z": z, "age": 0.0, "big": 1.1, "soft": false})
		fire.burst(px, py, z, 22, "fire", 140, 0.5, 40)
		player.shake = maxf(player.shake, 0.3)
		_wolf(80 * focus + 40, 0.6, "punhos")
		fire.snd_boom()
	elif k == "pisadas":
		player.quick_t = 6.0
		player.shake = maxf(player.shake, 0.15)
		for j in 26:
			var a := j / 26.0 * TAU
			fire.parts.append({"x": P.x, "y": P.y, "z": 2.0, "vx": cos(a) * 170, "vy": sin(a) * 95, "vz": 16 + randf() * 20, "life": 0.35, "age": 0.0, "col": "moon", "r": 1.2 + randf()})
		fire._noise(0.16, 520, 120, 1, 0.26, "lowpass")
		if GameAudio.current:
			GameAudio.current.tone(1200, 600, 0.18, 0.02, "square")


func _wolf(rng: float, half: float, kind: String) -> void:
	if hit_wolf.is_valid():
		hit_wolf.call(rng, half, kind)


# feralSkillFx
func _fx(sk: Dictionary, dt: float) -> void:
	var d: Vector2 = FireMagic.FIRE_DIR[player.dir]
	var base := atan2(d.y, d.x)
	var z := chest_z()
	var P: Vector2 = player.global_position
	if sk.k == "rugido" and sk.has("wave") and sk.t < 0.85:
		var rr: float = 40.0 + (sk.t - 0.38) * 420.0
		for j in 7:
			var a := base + (randf() - 0.5) * 1.4
			fire.parts.append({"x": P.x + cos(a) * rr, "y": P.y + sin(a) * rr * 0.6, "z": z * 0.6 + (randf() - 0.5) * 20, "vx": cos(a) * 60, "vy": sin(a) * 35, "vz": 10.0, "life": 0.3, "age": 0.0, "col": "smoke" if randf() < 0.2 else "fire", "r": 1.5 + randf() * 1.5})
	if (sk.k == "garras" or sk.k == "punhos") and sk.t < float(FSK[sk.k].hits[0]) and randf() < dt * 50.0:
		var sd: Array = [[0, 1], [1, 0], [1, 0], [1, 0], [0, 1], [-1, 0], [-1, 0], [-1, 0]][player.dir]
		var s := (-1.0 if randf() < 0.5 else 1.0) * 14.0
		fire.parts.append({"x": P.x + sd[1] * s + d.x * 16, "y": P.y + d.y * 6, "z": z - 6 + randf() * 10, "vx": (randf() - 0.5) * 12, "vy": 0.0, "vz": 14 + randf() * 16, "life": 0.3, "age": 0.0, "col": "fire", "r": 1 + randf()})


# feralSkillUpdate
func update(dt: float) -> void:
	if player == null:
		return
	for k in cd:
		if cd[k] > 0.0:
			cd[k] = maxf(0.0, cd[k] - dt)
	if player.focus_t > 0.0:
		player.focus_t = maxf(0.0, player.focus_t - dt)
	if player.quick_t > 0.0:
		player.quick_t = maxf(0.0, player.quick_t - dt)
	if feral and not skv.is_empty():
		skv_preload(dt)
	_dash_update(dt)
	var req := request
	request = ""
	if req != "":
		start(req)
	var sk = player.skill
	if sk != null:
		if not feral or player.special:
			player.skill = null
		else:
			var s: Dictionary = FSK[sk.k]
			sk.t += dt
			var golpes: Array = s.hits
			if sk.k == "punhos" and Passivas.tem("pak"):
				golpes = [0.3, 0.5]
			while sk.hit < golpes.size() and sk.t >= float(golpes[sk.hit]):
				_hit(sk.k, sk.hit)
				sk.hit += 1
			if player.skill != null:
				_fx(sk, dt)
				if sk.t >= float(s.dur):
					player.skill = null
	var P: Vector2 = player.global_position
	if player.quick_t > 0.0 and player.moving and randf() < dt * 30.0:
		fire.parts.append({"x": P.x + (randf() - 0.5) * 14, "y": P.y + (randf() - 0.5) * 4, "z": 2.0, "vx": 0.0, "vy": 0.0, "vz": 20 + randf() * 30, "life": 0.3, "age": 0.0, "col": "moon", "r": 1 + randf()})
	# Pisadas: rastro de raio e poeira enquanto o bônus de velocidade dura e o Jin anda (vfxUpdate)
	if player.quick_t > 0.0 and player.moving and not player.special:
		_trail -= dt
		if _trail <= 0.0:
			_trail = 0.2
			var a: float = FireMagic.FIRE_DIR[player.dir].angle()
			_vfx("lightDash", P.x - cos(a) * 20, P.y - sin(a) * 10, 6, {"sc": 1.2, "rot": a, "add": true, "alpha": 0.85, "glow": true})
			if randf() < 0.5:
				_vfx("dashDust", P.x, P.y, 0, {"sc": 1.4, "flip": cos(a) < 0, "alpha": 0.8})
	else:
		_trail = 0.0


# feralSkillPose / feralDashPose: quadro da folha da habilidade
func pose():
	# v510: folha nova da direção (preparação do avanço = FSKV.prep; golpe = quadro pelo tempo)
	if player.dash != null and FSK.has(player.dash.k):
		var tv: Texture2D = skv_tex(player.dash.k, -1, true)
		if tv:
			return {"tex": tv, "frame": int(skv.prep.get(player.dash.k, 2))}
	elif player.skill != null and FSK.has(player.skill.k):
		var tv: Texture2D = skv_tex(player.skill.k, -1, true)
		if tv:
			return {"tex": tv, "frame": skv_idx(player.skill)}
	var k := ""
	var f := 3
	if player.dash != null:
		k = player.dash.k
		f = 1
	elif player.skill != null:
		k = player.skill.k
		for p in FSK[k].seq:
			if player.skill.t < float(p[1]):
				f = int(p[0])
				break
	if k == "":
		return null
	return {"tex": tex(k), "frame": ROW[player.dir] * 4 + f}
