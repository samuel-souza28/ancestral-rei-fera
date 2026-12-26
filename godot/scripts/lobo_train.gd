class_name LoboTrain
extends Node2D
# Treino com o Lobo de Âmbar e o despertar do Sangue Feral (v508: TRAIN, trainCanStart, trainStart,
# trainWolfUpdate, trainSparEnd, trainFinalStart/Update, cutStart/cutUpdate, feralCol, feralHitWolf,
# drawTrainFx, drawTrainScreenFx). À noite, no topo da colina, perto do Lobo: TREINAR. O fôlego do Jin
# cai em 45 s (e 2% por golpe recebido). Sem o Sangue Feral, no fim o Lobo recua, reúne o luar e acerta o
# Jin: queda, olhar para a lua, feixe laranja, a lua responde e o Jin se transforma. Depois disso, o treino
# vira livre (treino com os poderes ferais).

const CUT := {"fall": 0.75, "lie": 1.3, "gaze": 1.1, "up": 1.5, "flare": 0.7, "down": 0.55, "rise": 2.3, "reveal": 2.6}
const EYES := [[193.7, 300.0], [219.3, 321.5], [124.4, 279.7], [140.4, 224.1], [191.9, 251.4], [229.5, 219.6], [254.5, 289.4], [244.9, 293.5]]
const STAND := 4
const HOWL := 16
const FERAL_SHEET := "res://assets/feral/feral.png"
const JUP_LONGE := Vector2(-20000, -20000)   # fora do Bosque: depois do despertar ele fica só na Torre (jardim.gd: troca)

var lobo: Lobo
var player: Node2D
var fire: FireMagic
var feral: Feral
var vitals: Vitals
var jupiter: Node2D
var solar: Solar
var state := "idle"                 # idle, fight, final, cut, done
var t := 0.0
var hits := 0
var blocks := 0
var landed := 0
var spar := false
var phase := "circle"
var wt := 0.0
var tgt = null
var stuck := 0.0
var pv := Vector2.ZERO
var dash_left := 0.0
var did_hit := false
var did_claw := false
var shot := false
var proj: Array = []
var fx: Array = []
var flash := 0.0
var bolt = null
var bolt_hit := false
var ft := 0.0
var fired := false
var howled := false
var back := Vector2.ZERO
var sp := {}                        # player.special da v508: {k, t, dir, kx, ky, tUp...}
var requested := false
var calm_at := -1e9
var clock := 0.0
var target := {"x": 0.0, "y": 0.0, "z": 0.0, "markZ": 120.0, "lobo": true, "dead": true}
var _feral_tex: Texture2D
var _feral_req := false
var _add: Node2D
var _norm: Node2D
var _flash_rect: ColorRect


func _ready() -> void:
	z_index = 8
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var am := CanvasItemMaterial.new()
	am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add = Node2D.new()
	_add.material = am
	_add.draw.connect(_draw_add)
	add_child(_add)
	_norm = Node2D.new()
	_norm.draw.connect(_draw_norm)
	add_child(_norm)
	# brilho da tela (drawTrainScreenFx): soma uma cor clara sobre tudo
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1, 236 / 255.0, 200 / 255.0, 0)
	var fm := CanvasItemMaterial.new()
	fm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_flash_rect.material = fm
	_flash_rect.visible = false
	layer.add_child(_flash_rect)
	if feral and feral.feral:
		_preload()


func _preload() -> void:
	if not _feral_req:
		_feral_req = true
		ResourceLoader.load_threaded_request(FERAL_SHEET)


func is_feral() -> bool:
	return feral != null and feral.feral


func fighting() -> bool:
	return state == "fight" or state == "final"


func stamina() -> float:
	return maxf(0.0, 1.0 - t / 45.0 - 0.02 * hits)


func busy() -> bool:
	return state == "fight" or state == "final" or state == "cut"


# ---------- começar ----------
func can_start() -> bool:
	return (state == "idle" or (is_feral() and state == "done")) and lobo.state == "here" and lobo.alpha > 0.9 and lobo.jin_on_top() \
		and player.global_position.distance_to(Vector2(lobo.x, lobo.y)) < 360.0 and not player.special and noite()


# o treino é com a lua no céu; o Lobo do Bosque só aparece à noite, o da colina de Gaia está sempre lá
func noite() -> bool:
	if lobo == null or lobo.force != true or solar == null:
		return true
	var m := solar.current_minute()
	return m >= Lobo.START or m < Lobo.END or _teste


var _teste := false


# o mesmo treino nas duas colinas: troca só o Lobo (jardim.gd)
func com(l: Lobo) -> void:
	if l == lobo or l == null:
		return
	if state == "fight":
		state = "idle"
		lobo.mode = "rest"
		lobo.fight_pose = null
	proj.clear()
	bolt = null
	lobo = l


func _start() -> void:
	state = "fight"
	t = 0.0
	hits = 0
	blocks = 0
	landed = 0
	phase = "circle"
	wt = 0.0
	tgt = null
	proj.clear()
	lobo.q.clear()
	lobo.q_end = lobo.clock
	lobo.mode = "rest"
	lobo.level = 0
	lobo.hold = STAND
	lobo.howl()
	spar = is_feral()
	_preload()
	if spar:
		lobo.toast("trainF", "Treino livre: o Lobo de Âmbar aceita treinar com o Sangue Feral. Use os poderes e aguente até o fôlego acabar.", 1)
	else:
		lobo.toast("train", "Combate de treino: o Lobo de Âmbar vai testar seu equilíbrio. Desvie, pule e use a MAGIA.", 1)


func _hit_jin(from: Vector2, power: float) -> void:
	if player.special or player.stagger > 0.0:
		return
	hits += 1
	var d: Vector2 = player.global_position - from
	var l := maxf(d.length(), 1.0)
	player.knock = {"vx": d.x / l * power, "vy": d.y / l * power * 0.7, "t": 0.22}
	player.stagger = 0.38
	player.hurt_flash = 0.3
	player.shake = maxf(player.shake, 0.25)
	fire._noise(0.22, 700, 180, 1.1, 0.28, "lowpass")


func _wolf_move(tx: float, ty: float, speed: float, dt: float) -> bool:
	var dx := tx - lobo.x
	var dy := ty - lobo.y
	var l := Vector2(dx, dy).length()
	if l < 2.0:
		return false
	var s := minf(l, speed * dt)
	var ux := dx / l * s
	var uy := dy / l * s
	for m in [Vector2(ux, uy), Vector2(ux, 0), Vector2(0, uy)]:
		if absf(m.x) + absf(m.y) < 0.05:
			continue
		if lobo.spot_ok(lobo.x + m.x, lobo.y + m.y):
			lobo.x += m.x
			lobo.y += m.y
			lobo.travel += m.length()
			return true
	return false


func _gait() -> int:
	return Lobo.GAIT[int(floor(lobo.travel / (14.0 * Lobo.K * 0.8))) % 4]


func _head(pose: int) -> Vector2:
	var f: Array = lobo.fr[lobo.shown_dir * 32 + pose]
	return Vector2(lobo.x - float(f[4]) + float(f[6]), lobo.y - float(f[5]) + float(f[7]))


func _wolf_update(dt: float) -> void:
	var J: Vector2 = player.global_position
	var dj := J.distance_to(Vector2(lobo.x, lobo.y))
	wt += dt
	lobo.mode = "fight"
	lobo.q.clear()
	lobo.q_end = lobo.clock
	var pose := STAND
	var moving := false
	var face := func(): lobo.face(J.x - lobo.x, J.y - lobo.y)
	if phase == "circle":
		if tgt == null or Vector2(tgt.x - lobo.x, tgt.y - lobo.y).length() < 12.0 or stuck > 0.3:
			stuck = 0.0
			tgt = null
			var a0 := atan2(lobo.y - J.y, lobo.x - J.x)
			var sg := -1.0 if randf() < 0.5 else 1.0
			for i in 14:
				var a := a0 + sg * (0.6 + randf() * 1.1) * (-1.0 if i % 2 else 1.0)
				var R := 150.0 + randf() * 80.0
				var p := Vector2(J.x + cos(a) * R, J.y + sin(a) * R * 0.62)
				if lobo.spot_ok(p.x, p.y):
					tgt = p
					break
			if tgt == null:
				tgt = Vector2(J.x + (lobo.x - J.x) * 0.8, J.y + (lobo.y - J.y) * 0.8)
		moving = _wolf_move(tgt.x, tgt.y, 170, dt)
		stuck = 0.0 if moving else stuck + dt
		face.call()
		pose = _gait() if moving else STAND
		if wt > 1.4 + randf() * 1.2:
			wt = 0.0
			var r := randf()
			phase = "claw" if dj < 150.0 else ("tele" if r < 0.55 else "howl")
			face.call()
	elif phase == "tele":
		face.call()
		pose = 24
		if wt > 0.55:
			wt = 0.0
			phase = "pounce"
			var d := J - Vector2(lobo.x, lobo.y)
			var l := maxf(d.length(), 1.0)
			pv = d / l
			dash_left = minf(330.0, l + 70.0)
			did_hit = false
	elif phase == "pounce":
		var s := 520.0 * dt
		var ok := _wolf_move(lobo.x + pv.x * 400, lobo.y + pv.y * 400, 520, dt)
		dash_left -= s
		lobo.face(pv.x, pv.y)
		pose = 25 if wt < 0.18 else 26
		lobo.z = sin(minf(1.0, wt / 0.5) * PI) * 22.0
		if not did_hit and Vector2(J.x - lobo.x, (J.y - lobo.y) * 1.3).length() < 70.0 and player.jump_z < 18.0:
			did_hit = true
			_hit_jin(Vector2(lobo.x, lobo.y), 300)
		if dash_left <= 0.0 or not ok or wt > 0.7:
			wt = 0.0
			phase = "land"
			lobo.z = 0.0
	elif phase == "land":
		pose = 27
		lobo.z = 0.0
		if wt > 0.35:
			wt = 0.0
			phase = "circle"
	elif phase == "claw":
		face.call()
		var f := mini(3, int(floor(wt / 0.16)))
		pose = 28 + f
		if f == 2 and not did_claw:
			did_claw = true
			if dj < 150.0 and player.jump_z < 26.0:
				_hit_jin(Vector2(lobo.x, lobo.y), 240)
			fx.append({"k": "arc", "x": lobo.x + (J.x - lobo.x) * 0.45, "y": lobo.y + (J.y - lobo.y) * 0.45, "t": clock, "dir": atan2(J.y - lobo.y, J.x - lobo.x)})
		if wt > 0.7:
			wt = 0.0
			did_claw = false
			phase = "circle"
	elif phase == "howl":
		face.call()
		pose = HOWL + mini(3, int(floor(wt / 0.18)))
		if wt > 0.5 and not shot:
			shot = true
			var d := J - Vector2(lobo.x, lobo.y)
			var l := maxf(d.length(), 1.0)
			var h := _head(HOWL + 2)
			proj.append({"x": h.x, "y": lobo.y, "z": lobo.y - h.y, "vx": d.x / l * 230.0, "vy": d.y / l * 230.0, "age": 0.0})
			lobo._snd_chime()
		if wt > 0.9:
			wt = 0.0
			shot = false
			phase = "circle"
	lobo.fight_pose = pose
	lobo.moving = moving
	var i := proj.size() - 1
	while i >= 0:
		var q: Dictionary = proj[i]
		q.age += dt
		q.x += q.vx * dt
		q.y += q.vy * dt
		q.z += (40.0 - q.z) * minf(1.0, dt * 2.0)
		if Vector2(q.x - J.x, (q.y - J.y) * 1.3).length() < 34.0 and player.jump_z < 30.0:
			_hit_jin(Vector2(q.x - q.vx * 0.1, q.y - q.vy * 0.1), 220)
			proj.remove_at(i)
		elif q.age > 2.4:
			proj.remove_at(i)
		i -= 1


func _spar_end() -> void:
	state = "done"
	spar = false
	proj.clear()
	bolt = null
	lobo.mode = "rest"
	lobo.fight_pose = null
	lobo.q.clear()
	lobo.q_end = lobo.clock
	lobo.greet_at = -1e9
	lobo.greeting = false
	lobo.next = lobo.clock + 1.0
	player.knock = null
	player.stagger = 0.0
	lobo._snd_howl()
	lobo.toast("sparEnd", "Fim do treino. Golpes que acertaram o lobo: %d · bolas de fogo bloqueadas: %d · golpes recebidos: %d. O lobo baixa a cabeça: pode treinar de novo quando quiser." % [landed, blocks, hits], 1)


# fim do combate: o lobo recua, carrega a magia da Lua Ancestral e acerta Jin
func _final_start() -> void:
	state = "final"
	ft = 0.0
	fired = false
	howled = false
	bolt_hit = false
	bolt = null
	proj.clear()
	player.special = true
	sp = {"k": "brace", "t": 0.0}
	var d := Vector2(lobo.x, lobo.y) - player.global_position
	var l := maxf(d.length(), 1.0)
	back = Vector2(player.global_position.x + d.x / l * 240.0, player.global_position.y + d.y / l * 150.0)
	lobo.toast("final", "O Lobo de Âmbar recua… e reúne o luar. Ele sabe o que vai acontecer.", 1)


func _final_update(dt: float) -> void:
	ft += dt
	lobo.mode = "fight"
	lobo.q.clear()
	lobo.q_end = lobo.clock
	var P: Vector2 = player.global_position
	player.dir = Lobo.dir_of(lobo.x - P.x, lobo.y - P.y)
	if ft < 0.9:
		var m := _wolf_move(back.x, back.y, 260, dt)
		lobo.fight_pose = _gait() if m else STAND
		lobo.face(P.x - lobo.x, P.y - lobo.y)
	elif ft < 3.2:
		lobo.face(P.x - lobo.x, P.y - lobo.y)
		lobo.fight_pose = HOWL + mini(2, int(floor((ft - 0.9) / 0.25))) if ft < 1.6 else HOWL + 2
		if not howled:
			howled = true
			lobo._snd_howl()
	elif not fired:
		fired = true
		lobo.fight_pose = HOWL + 3
		var h := _head(HOWL + 2)
		bolt = {"x0": h.x, "y0": h.y, "t": 0.0}
		fire._noise(0.6, 1800, 420, 1.4, 0.34)
		lobo._snd_chime()
	if bolt != null and not bolt_hit:
		bolt.t += dt
		if bolt.t >= 0.32:
			bolt_hit = true
			flash = 1.0
			player.shake = maxf(player.shake, 0.5)
			fire.snd_boom()
			_cut_start()


# cena: queda, olhar para a lua, feixe laranja, resposta da lua, transformação
func _cut_start() -> void:
	state = "cut"
	lobo.fight_pose = STAND
	lobo.z = 0.0
	var d: Vector2 = player.global_position - Vector2(lobo.x, lobo.y)
	var l := maxf(d.length(), 1.0)
	player.special = true
	sp = {"k": "fall", "t": 0.0, "dir": player.dir, "kx": d.x / l, "ky": d.y / l}
	player.cast = null
	fire.balls.clear()


func _cut_update(dt: float) -> void:
	_preload()
	sp.t += dt
	var T: float = sp.t
	var c := CUT
	if T < c.fall * 0.6:
		var k: float = (1.0 - T / (c.fall * 0.6)) * 150.0 * dt
		var P: Vector2 = player.global_position
		var n := Vector2(P.x + sp.kx * k, P.y + sp.ky * k * 0.7)
		if player._can_place(n.x, n.y):
			player.global_position = n
	var t_up: float = c.fall + c.lie + c.gaze
	var t_flare: float = t_up + c.up
	var t_down: float = t_flare + c.flare
	var t_rise: float = t_down + c.down
	var t_reveal: float = t_rise + c.rise
	var t_end: float = t_reveal + c.reveal
	sp.tUp = t_up
	sp.tFlare = t_flare
	sp.tDown = t_down
	sp.tRise = t_rise
	sp.tReveal = t_reveal
	var P: Vector2 = player.global_position
	if T >= c.fall + c.lie and not sp.has("msg1"):
		sp.msg1 = true
		lobo.toast("gaze", "Caído, Jin olha para a lua… uma luz alaranjada acende em seus olhos.", 1)
	if T >= t_flare and not sp.has("msg2"):
		sp.msg2 = true
		lobo._snd_chime()
	if T >= t_down and not sp.has("msg3"):
		sp.msg3 = true
		flash = 1.0
		player.shake = maxf(player.shake, 0.6)
		fire.snd_boom()
		lobo._snd_howl()
		lobo.toast("moon", "A lua responde ao sangue de Jin.", 1)
	if T >= t_rise and T < t_reveal and randf() < dt * 70.0:
		var a := randf() * TAU
		var r := 10.0 + randf() * 30.0
		fire.parts.append({"x": P.x + cos(a) * r, "y": P.y + sin(a) * r * 0.4, "z": 5 + randf() * 60, "vx": cos(a) * 30, "vy": sin(a) * 12,
			"vz": 40 + randf() * 80, "life": 0.7 + randf() * 0.5, "age": 0.0, "col": "moon" if randf() < 0.3 else "fire", "r": 1.2 + randf() * 1.6})
	if T >= t_reveal and not sp.has("revealed"):
		sp.revealed = true
		feral.set_feral(true)
		flash = 0.8
		player.shake = maxf(player.shake, 0.4)
		for i in 3:
			fx.append({"k": "ring", "x": P.x, "y": P.y, "t": clock + i * 0.18})
		fire.burst(P.x, P.y, 40, 40, "fire", 160, 1, 60)
		lobo.toast("feral", "O Sangue Feral despertou! Jin – \"Então… eu continuo sendo eu?\"", 1)
		lobo._snd_howl()
	if T >= t_end:
		player.special = false
		sp = {}
		state = "done"
		relocate_jupiter()
		lobo.mode = "rest"
		lobo.fight_pose = null
		lobo.greet_at = -1e9
		lobo.greeting = false
		lobo.next = lobo.clock + 1.0
		get_tree().create_timer(2.6).timeout.connect(func(): lobo.toast("after", "O lobo encosta o focinho na mão de Jin. Agora você conhece melhor tudo o que é.", 1))


# depois do despertar o Júpiter deixa o Bosque: só se encontra com ele no alto da Torre Ancestral (pedido do Samuel)
func relocate_jupiter() -> void:
	if jupiter:
		jupiter.position = JUP_LONGE


# ---------- quadro (trainUpdate) ----------
func update(dt: float) -> void:
	dt = minf(dt, 0.1)
	clock += dt
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 2.4)
	var req := requested
	requested = false
	if req and can_start():
		_start()
	if state == "fight":
		t += dt
		if not lobo.jin_on_top() or lobo.state != "here":
			state = "idle"
			lobo.mode = "rest"
			lobo.fight_pose = null
			lobo.toast("stop", "O treino foi interrompido.", 1)
		else:
			_wolf_update(dt)
			if stamina() <= 0.0:
				if spar:
					_spar_end()
				else:
					_final_start()
	elif state == "final":
		_final_update(dt)
	elif state == "cut":
		_cut_update(dt)
	if bolt != null and bolt_hit:
		bolt.t += dt
		if bolt.t > 1.0:
			bolt = null
	var i := fx.size() - 1
	while i >= 0:
		if clock - float(fx[i].t) > 1.4:
			fx.remove_at(i)
		i -= 1
	if sp.has("t") and sp.k == "brace":
		sp.t += dt
	if vitals:
		vitals.fighting_train = fighting()
	if GameAudio.current and not GameAudio.current.fight_check.is_valid():
		GameAudio.current.fight_check = fighting
	# alvo do Olhar: o Lobo, durante o treino
	target.x = lobo.x
	target.y = lobo.y
	target.dead = not (fighting() and lobo.state == "here" and lobo.alpha > 0.5)
	if _feral_req and _feral_tex == null and ResourceLoader.load_threaded_get_status(FERAL_SHEET) == ResourceLoader.THREAD_LOAD_LOADED:
		_feral_tex = ResourceLoader.load_threaded_get(FERAL_SHEET)
	_flash_rect.visible = flash > 0.01
	if _flash_rect.visible:
		_flash_rect.color.a = flash * flash * 0.32
	var on := not proj.is_empty() or not fx.is_empty() or bolt != null or state == "final" or state == "cut"
	visible = on
	if on:
		_add.queue_redraw()
		_norm.queue_redraw()


func lobo_target(max_d: float):
	if target.dead:
		return null
	var P: Vector2 = player.global_position
	if Vector2(lobo.x - P.x, (lobo.y - P.y) * 1.4).length() < max_d:
		return target
	return null


# feralHitWolf: golpe feral no Lobo (domo de luar, faíscas e contagem do treino)
func hit_wolf(rng: float, half: float, kind: String) -> bool:
	if not (lobo.state == "here" and lobo.alpha > 0.5):
		return false
	var P: Vector2 = player.global_position
	var dx := lobo.x - P.x
	var dy := (lobo.y - P.y) * 1.4
	var dist := Vector2(dx, dy).length()
	if dist > rng + 60.0:
		return false
	var d: Vector2 = FireMagic.FIRE_DIR[player.dir]
	var da := absf(atan2(dy, dx) - atan2(d.y * 1.4, d.x))
	if da > PI:
		da = TAU - da
	if dist > 70.0 and da > half:
		return false
	if kind == "punhos" and lobo.clock < lobo.dome_until:
		lobo.dome_until = lobo.clock - 0.4
		fire.burst(lobo.x, lobo.y, 40, 22, "moon", 160, 0.6, 30)
		flash = maxf(flash, 0.35)
	else:
		lobo.dome_until = maxf(lobo.dome_until, lobo.clock + (0.9 if kind == "rugido" else (0.3 if kind == "punhos" else 0.45)))
	fire.burst(lobo.x, lobo.y, 36, 8 if kind == "garras" else 14, "fire", 90, 0.45, 20)
	if state == "fight":
		landed += 1
	return true


# bola de fogo que chega no Lobo: no treino conta como bloqueada; fora dele, o Lobo se acalma
func fire_hit(b: Dictionary) -> bool:
	if not (lobo.state == "here" and lobo.alpha > 0.5):
		return false
	if Vector2(b.x - lobo.x, (b.y - lobo.y) * 1.4).length() >= 110.0:
		return false
	if fighting():
		blocks += 1
		lobo.dome_until = lobo.clock + 0.5
	else:
		lobo.calm(not b.get("calming", false))
	return true


# chama descontrolada perto do Lobo: ele fica ao lado do Jin, calmo
func wild_cast(b: Dictionary) -> void:
	if not (state == "idle" or state == "done"):
		return
	var near: bool = lobo.state == "here" and player.global_position.distance_to(Vector2(lobo.x, lobo.y)) < 520.0
	if near and clock - calm_at > 4.0:
		calm_at = clock
		b.calming = true
		lobo.calm(false)
		lobo.toast("calm", "A chama cresceu demais… O Lobo de Âmbar fica ao lado de Jin, calmo, até ele recuperar o controle.", 45)


# ---------- pose do Jin na cena (feralCol / feralRoarPose) ----------
func feral_col() -> int:
	if sp.get("k", "") != "fall":
		return 7
	var T: float = sp.t
	if T < 0.12:
		return 0
	if T < 0.32:
		return 1
	if T < CUT.fall:
		return 2
	if T < float(sp.get("tRise", 1e9)):
		return 3
	var r := (T - float(sp.tRise)) / CUT.rise
	return 4 if r < 0.28 else (5 if r < 0.55 else (6 if r < 0.82 else 7))


func pose():
	if sp.get("k", "") != "fall":
		return null
	if sp.has("tRise") and float(sp.t) - float(sp.tRise) >= CUT.rise * 0.82:
		var tv: Texture2D = feral.skv_tex("rugido", -1, true)   # v510: quadro do rugido na folha nova (FSKV.roar)
		if tv:
			return {"tex": tv, "cols": 4, "rows": 4, "frame": int(feral.skv.get("roar", 8)), "k": Feral.K}
		return {"tex": feral.tex("rugido"), "cols": 4, "rows": 4, "frame": Feral.ROW[player.dir] * 4 + 2, "k": Feral.K}
	if _feral_tex == null:
		_feral_tex = load(FERAL_SHEET)
	var col := feral_col()
	return {"tex": _feral_tex, "cols": 8, "rows": 8, "frame": int(sp.dir) * 8 + col, "k": Feral.K if col >= 4 else 1.0}


# ---------- desenho (drawTrainFx) ----------
func _moon_spr() -> Texture2D:
	return fire.spr("moon")


func _view() -> Rect2:
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var a: Vector2 = inv * Vector2.ZERO
	var b: Vector2 = inv * get_viewport().get_visible_rect().size
	return Rect2(a, b - a)


func _moon_pos() -> Vector2:
	var v := _view()
	var P: Vector2 = player.global_position
	return Vector2(P.x + 70.0, maxf(v.position.y + 30.0, P.y - v.size.y * 0.55))


func _eye_pos() -> Vector2:
	var P: Vector2 = player.global_position
	var e: Array = EYES[int(sp.get("dir", 4))]
	return Vector2(P.x + (float(e[0]) - 192.0) * player.SCALE, P.y + (float(e[1]) - Feral.ANCHOR) * player.SCALE)


func _draw_add() -> void:
	var c := _add
	var moon := _moon_spr()
	for q in proj:
		var x: float = q.x
		var y: float = q.y - q.z
		var r: float = 16.0 + 3.0 * sin(q.age * 20.0)
		c.draw_texture_rect(moon, Rect2(x - r * 1.6, y - r * 1.6, r * 3.2, r * 3.2), false, Color(1, 1, 1, 0.9))
		var a := atan2(q.vy, q.vx)
		c.draw_arc(Vector2(x, y), r * 0.75, a - 1.2, a + 1.2, 12, Color(1, 240 / 255.0, 200 / 255.0, 0.95), 3.0, true)
	for f in fx:
		var tt: float = clock - f.t
		if tt < 0:
			continue
		if f.k == "arc" and tt < 0.35:
			var k := tt / 0.35
			c.draw_arc(Vector2(f.x, f.y - 30), 40 + k * 20, f.dir - 1.1, f.dir + 1.1, 16, Color(1, 246 / 255.0, 220 / 255.0, 1 - k), 5 * (1 - k) + 1, true)
		elif f.k == "ring" and tt < 1.4:
			var k := tt / 1.4
			var R := 20.0 + k * 220.0
			var pts := PackedVector2Array()
			for i in 41:
				var a := TAU * i / 40.0
				pts.append(Vector2(f.x + cos(a) * R, f.y - 4 + sin(a) * R * 0.42))
			c.draw_polyline(pts, Color(1, 180 / 255.0, 80 / 255.0, (1 - k) * 0.9), 4 * (1 - k) + 1, true)
	if bolt != null:
		var k := minf(1.0, bolt.t / 0.32)
		var p0 := Vector2(bolt.x0, bolt.y0)
		var P: Vector2 = player.global_position + Vector2(0, -50)
		var p := p0.lerp(P, k)
		var fade := maxf(0.0, 1.0 - (bolt.t - 0.32) / 0.6) if bolt.t > 0.32 else 1.0
		c.draw_line(p0, p, Color(210 / 255.0, 225 / 255.0, 1, 0.8 * fade), 18.0, true)
		c.draw_circle(p0, 9.0, Color(210 / 255.0, 225 / 255.0, 1, 0.8 * fade))
		c.draw_circle(p, 9.0, Color(210 / 255.0, 225 / 255.0, 1, 0.8 * fade))
		c.draw_line(p0, p, Color(1, 1, 1, 0.8 * fade), 6.0, true)
		var r := 30.0 * fade + 12.0
		c.draw_texture_rect(moon, Rect2(p.x - r, p.y - r, r * 2, r * 2), false, Color(1, 1, 1, fade * 0.8))
	if state == "final" and ft > 1.1 and ft < 3.4:
		var h := _head(HOWL + 2)
		var k := minf(1.0, (ft - 1.1) / 2.0)
		var r := 12.0 + k * 70.0 + 6.0 * sin(clock * 20.0)
		c.draw_texture_rect(moon, Rect2(h.x - r, h.y - r, r * 2, r * 2), false, Color(1, 1, 1, 0.85))
		for i in 6:
			var a := clock * 3.0 + i * 1.05
			var rr := r * 1.6 * (1.0 - fmod(clock * 1.4 + i / 6.0, 1.0))
			c.draw_texture_rect(moon, Rect2(h.x + cos(a) * rr - 4, h.y + sin(a) * rr * 0.7 - 4, 8, 8), false, Color(1, 1, 1, 0.7))
	# cena da lua: brilho nos olhos, feixe laranja até a lua, a lua e a coluna de luar
	if sp.get("k", "") == "fall" and sp.has("tUp"):
		var T: float = sp.t
		var E := _eye_pos()
		var M := _moon_pos()
		var g0: float = CUT.fall + CUT.lie
		if T >= g0 and T < float(sp.tRise) + 0.3:
			var k := minf(1.0, (T - g0) / CUT.gaze)
			var r := 5.0 + 4.0 * sin(clock * 14.0)
			c.draw_texture_rect(fire.spr("core"), Rect2(E.x - r, E.y - r, r * 2, r * 2), false, Color(1, 1, 1, k))
			c.draw_texture_rect(fire.spr("glow"), Rect2(E.x - r * 3, E.y - r * 3, r * 6, r * 6), false, Color(1, 1, 1, 0.7 * k))
		if T >= float(sp.tUp) and T < float(sp.tDown) + 0.3:
			var k := minf(1.0, (T - float(sp.tUp)) / 0.8)
			var f := maxf(0.0, 1.0 - (T - float(sp.tDown)) / 0.3) if T > float(sp.tDown) else 1.0
			var Y := E.lerp(M, k)
			c.draw_line(E, Y, Color(1, 130 / 255.0, 30 / 255.0, f), 9.0, true)
			c.draw_line(E, Y, Color(1, 230 / 255.0, 160 / 255.0, f), 2.5, true)
			c.draw_texture_rect(fire.spr("glow"), Rect2(Y.x - 18, Y.y - 18, 36, 36), false, Color(1, 1, 1, f))
		var ma := _moon_alpha(T)
		if ma > 0.0:
			var R := _moon_r(T)
			c.draw_texture_rect(moon, Rect2(M.x - R * 3, M.y - R * 3, R * 6, R * 6), false, Color(1, 1, 1, ma))
		if T >= float(sp.tDown) and T < float(sp.tReveal) + 0.6:
			var k := (T - float(sp.tDown)) / 0.25 if T < float(sp.tDown) + 0.25 else (maxf(0.0, 1.0 - (T - float(sp.tReveal)) / 0.6) if T > float(sp.tReveal) else 1.0)
			var w := 38.0 + 10.0 * sin(clock * 30.0)
			var B: Vector2 = player.global_position
			var top := Color(220 / 255.0, 230 / 255.0, 1, 0.45 * k)
			var mid := Color(1, 214 / 255.0, 150 / 255.0, 0.42 * k)
			var bot := Color(1, 214 / 255.0, 150 / 255.0, 0.2 * k)
			var my := M.y + (B.y - M.y) * 0.85
			var mw := lerpf(w * 0.25, w * 0.6, 0.85)
			var mx := M.x + (B.x - M.x) * 0.85
			c.draw_polygon(PackedVector2Array([Vector2(M.x - w * 0.25, M.y), Vector2(M.x + w * 0.25, M.y), Vector2(mx + mw, my), Vector2(mx - mw, my)]),
				PackedColorArray([top, top, mid, mid]))
			c.draw_polygon(PackedVector2Array([Vector2(mx - mw, my), Vector2(mx + mw, my), Vector2(B.x + w * 0.6, B.y), Vector2(B.x - w * 0.6, B.y)]),
				PackedColorArray([mid, mid, bot, bot]))
			c.draw_texture_rect(moon, Rect2(B.x - 60, B.y - 20, 120, 40), false, Color(1, 1, 1, k * 0.55))


func _moon_alpha(T: float) -> float:
	var g0: float = CUT.fall + CUT.lie
	if T < g0 - 0.2:
		return 0.0
	return minf(1.0, (T - g0 + 0.2) / 1.2) * (maxf(0.0, 1.0 - (T - float(sp.tReveal)) / 1.5) if T > float(sp.tReveal) else 1.0)


func _moon_r(T: float) -> float:
	var flare := sin(PI * minf(1.0, (T - float(sp.tFlare)) / (CUT.flare + 0.6))) if (T >= float(sp.tFlare) and T < float(sp.tDown) + 0.6) else 0.0
	return 26.0 + flare * 20.0


func _draw_norm() -> void:
	# o disco da lua por cima do brilho (source-over na v508)
	if sp.get("k", "") != "fall" or not sp.has("tUp"):
		return
	var T: float = sp.t
	var a := _moon_alpha(T)
	if a <= 0.0:
		return
	var M := _moon_pos()
	var R := _moon_r(T)
	_norm.draw_circle(M, R * 0.62, Color(246 / 255.0, 248 / 255.0, 1, 0.95 * a), true, -1.0, true)
	_norm.draw_circle(M + Vector2(-R * 0.18, -R * 0.1), R * 0.16, Color(205 / 255.0, 214 / 255.0, 240 / 255.0, 0.5 * a), true, -1.0, true)
	_norm.draw_circle(M + Vector2(R * 0.2, R * 0.15), R * 0.1, Color(205 / 255.0, 214 / 255.0, 240 / 255.0, 0.5 * a), true, -1.0, true)


# luzes na escuridão da noite (FIRE.lights com moon: true)
func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	if not visible:
		return
	var moon := _moon_spr()
	var glow := fire.spr("glow")
	var add := func(p: Vector2, r: float, a: float, is_moon: bool):
		nl.add_light(moon if is_moon else glow, Rect2(p.x - r, p.y - r * 0.8, r * 2, r * 1.6), minf(1.0, a * (0.25 + 0.75 * night)))
	for q in proj:
		add.call(Vector2(q.x, q.y - q.z), 70.0, 0.7, true)
	if bolt != null:
		var k := minf(1.0, bolt.t / 0.32)
		var p := Vector2(bolt.x0, bolt.y0).lerp(player.global_position + Vector2(0, -50), k)
		var fade := maxf(0.0, 1.0 - (bolt.t - 0.32) / 0.6) if bolt.t > 0.32 else 1.0
		add.call(p, 130.0, fade * 0.7, true)
	if state == "final" and ft > 1.1 and ft < 3.4:
		var k := minf(1.0, (ft - 1.1) / 2.0)
		add.call(_head(HOWL + 2), 100.0 + k * 160.0, 0.9, true)
	if sp.get("k", "") == "fall" and sp.has("tUp"):
		var P: Vector2 = player.global_position
		add.call(P + Vector2(0, -40), 95.0, 0.55, true)
		var T: float = sp.t
		var g0: float = CUT.fall + CUT.lie
		if T >= g0 and T < float(sp.tRise) + 0.3:
			var k := minf(1.0, (T - g0) / CUT.gaze)
			add.call(_eye_pos(), 40.0 + 30.0 * k, 0.9 * k, false)
		if T >= float(sp.tDown) and T < float(sp.tReveal) + 0.6:
			var k := (T - float(sp.tDown)) / 0.25 if T < float(sp.tDown) + 0.25 else (maxf(0.0, 1.0 - (T - float(sp.tReveal)) / 0.6) if T > float(sp.tReveal) else 1.0)
			add.call(P + Vector2(0, -40), 130.0, k * 0.55, true)
