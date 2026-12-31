class_name FireMagic
extends Node
# Magia de fogo do Jin (v508): toque em MAGIA lança uma chama (player.cast: carga 0,30 s, bola, fim em
# 0,62 s); três lançamentos em 2,6 s saem descontrolados (wild); segurar 3 s acende o Ignis (tocha que
# orbita o Jin). Bolas com rastro, explosão, faíscas, fumaça e marca no chão (FIRE.balls/parts/booms/scorch).

const FIRE_DIR := [Vector2(0, -1), Vector2(0.7071, -0.7071), Vector2(1, 0), Vector2(0.7071, 0.7071), Vector2(0, 1), Vector2(-0.7071, 0.7071), Vector2(-1, 0), Vector2(-0.7071, -0.7071)]
const FIRE_TIPS := {"castIdle": [[202, 59], [212, 50], [220, 96], [212, 120], [65, 165], [32, 162], [28, 97], [176, 10]], "castWalk": [[224, 98], [208, 68], [210, 91], [206, 94], [33, 92], [29, 89], [35, 95], [170, 10]]}
const FIRE_TIPS1 := {"castIdle": [[198, 61], [192, 61], [58, 81], [56, 64], [65, 56], [51, 51], [56, 77], [179, 57]], "castWalk": [[196, 89], [191, 82], [175, 99], [173, 92], [72, 81], [50, 78], [63, 80], [174, 54]]}
const TORCH_HOLD := 3.0
const MAG_POSE := 0.25
const STOPS := {
	"glow": [[0, Color(255, 226, 140, 0.95 * 255)], [0.25, Color(255, 150, 40, 0.7 * 255)], [0.6, Color(220, 70, 10, 0.25 * 255)], [1, Color(160, 30, 0, 0)]],
	"core": [[0, Color(255, 255, 236, 255)], [0.35, Color(255, 236, 150, 255)], [0.7, Color(255, 168, 50, 0.85 * 255)], [1, Color(255, 120, 20, 0)]],
	"smoke": [[0, Color(70, 62, 58, 0.55 * 255)], [1, Color(60, 55, 52, 0)]],
	"scorch": [[0, Color(24, 16, 10, 0.55 * 255)], [0.6, Color(30, 20, 12, 0.25 * 255)], [1, Color(30, 20, 12, 0)]],
	"moon": [[0, Color(240, 246, 255, 255)], [0.4, Color(190, 210, 255, 0.55 * 255)], [1, Color(150, 170, 255, 0)]],
	"red": [[0, Color(255, 244, 240, 255)], [0.3, Color(255, 70, 80, 0.9 * 255)], [0.7, Color(220, 20, 40, 0.35 * 255)], [1, Color(180, 0, 20, 0)]]}

var player: Node2D
var hud: Node
var vitals: Vitals
var ysort: Node2D
var clock := 0.0
const BALL_SORT := 44.0
var balls: Array = []
var parts: Array = []
var booms: Array = []
var scorch: Array = []
var vazio: Callable            # pico da Torre: não há chão neste ponto, só a paisagem ao longe
var casts: Array = []
var feral := false
var hit_monster: Callable           # monFireHit(b) -> bool
var hit_lobo: Callable              # bola no Lobo de Âmbar (domo / treino) -> bool
var on_wild: Callable               # chama descontrolada perto do Lobo
var torch := {"on": false, "k": 0.0, "a": 0.0, "x": 0.0, "y": 0.0, "z": 0.0, "tx": 0.0, "ty": 0.0, "tz": 0.0,
	"q": 0.0, "s": 1.0, "volta": 0.0}      # q: caminho da mão até a volta; volta: recolhida para a mão ao apagar; s: tamanho enquanto se apaga
var mag := {"down": false, "h": 0.0, "used": true, "rel": false, "snd": false}
var _spr := {}
var _back: Node2D
var _back_add: Node2D
var _front: Node2D
var _front_add: Node2D
var _ground: Node2D
var _ball_nodes: Array = []


static func _grad(stops: Array, size := 64) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r := size / 2.0
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length() / r
			var c := Color(0, 0, 0, 0)
			if d <= 1.0:
				for i in stops.size() - 1:
					var o0: float = stops[i][0]
					var o1: float = stops[i + 1][0]
					if d <= o1:
						var c0: Color = stops[i][1]
						var c1: Color = stops[i + 1][1]
						var k := (d - o0) / maxf(0.0001, o1 - o0)
						c = Color(c0.r / 255.0, c0.g / 255.0, c0.b / 255.0, c0.a / 255.0).lerp(Color(c1.r / 255.0, c1.g / 255.0, c1.b / 255.0, c1.a / 255.0), k)
						break
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func spr(name: String) -> Texture2D:
	if not _spr.has(name):
		_spr[name] = _grad(STOPS[name])
	return _spr[name]


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_back = Node2D.new()
	_back.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_back.draw.connect(func(): _draw_fx(_back, true, false))
	_back_add = Node2D.new()
	_back_add.material = add
	_back_add.draw.connect(func(): _draw_fx(_back_add, true, true))
	_back.add_child(_back_add)
	_front = Node2D.new()
	_front.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_front.draw.connect(func(): _draw_fx(_front, false, false))
	_front_add = Node2D.new()
	_front_add.material = add
	_front_add.draw.connect(func(): _draw_fx(_front_add, false, true))
	_front.add_child(_front_add)
	ysort.add_child(_back)
	ysort.add_child(_front)
	_ground = Node2D.new()
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_ground.z_index = -13
	_ground.draw.connect(_draw_scorch)
	ysort.get_parent().add_child(_ground)
	for k in STOPS:
		spr(k)
	if hud:
		hud.action_pressed.connect(func(id): if id == "magic": mag_press())
		hud.action_released.connect(func(id): if id == "magic": mag_release())


# entrou na cidade: apaga o Ignis e solta a mão
func guarda() -> void:
	mag.down = false
	mag.rel = false
	mag.h = 0.0
	player.torch_hold = 0.0
	if torch.on:
		torch_toggle()


func mag_press() -> void:
	if hud and hud.balao:                     # perto de alguém o botão é de conversa
		hud.toca_balao()
		return
	mag.down = true
	mag.h = 0.0
	mag.used = false
	mag.rel = false
	mag.snd = false


func mag_release() -> void:
	if not mag.down:
		return
	mag.down = false
	mag.rel = true


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and not e.echo and e.keycode == KEY_F:
		if e.pressed:
			mag_press()
		else:
			mag_release()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE and player:
		player.jump_requested = true


func _blocked_mag() -> bool:
	return player.special or player.conjura != null or player.skill != null or player.dash != null or player.cast != null or player.stagger > 0.0 or player.jump_z > 0.0 or player.jump_v > 0.0


func tip(walk: bool, charge := false) -> Vector3:
	var d: Vector2 = FIRE_DIR[player.dir]
	if feral:
		return Vector3(player.global_position.x + d.x * 26.0, player.global_position.y + d.y * 6.0, 58.0)
	var tips: Dictionary = FIRE_TIPS1 if charge else FIRE_TIPS
	var t: Array = tips["castWalk" if walk else "castIdle"][player.dir]
	return Vector3(player.global_position.x + (t[0] - 128.0) * 0.5, player.global_position.y + d.y * 4.0, (246.0 - t[1]) * 0.5)


func start_cast() -> void:
	if player.special or player.conjura != null or player.skill != null or player.stagger > 0.0 or player.cast != null or player.cast_cd > 0.0 or player.jump_z > 0.0 or player.jump_v > 0.0:
		return
	casts.append(clock)
	while not casts.is_empty() and clock - casts[0] > 2.6:
		casts.pop_front()
	var wild := casts.size() >= 3
	player.cast = {"t": 0.0, "fired": false, "walk": player.moving, "wild": wild}
	if Vfx.current:
		Vfx.current.spawn("fireCast", 0, 0, 0, {"sc": 1.1 * (1.35 if feral else 1.0), "speed": 1.6, "follow": func():
			if player.cast == null:
				return null
			var p := tip(player.cast.walk, player.cast.t < 0.28)
			return {"x": p.x, "y": p.y, "z": p.z}})
	player.cast_cd = (1.7 if wild else 0.62) * (0.85 if Passivas.tem("m4") else 1.0) * (0.6 if player.quick_t > 0.0 else 1.0)
	_noise(0.28, 500, 1600, 2.5, 0.10)


func snd_charge() -> void:   # sfxFireCharge
	_noise(0.28, 500, 1600, 2.5, 0.10)


func snd_boom() -> void:     # sfxFireBoom
	_noise(0.5, 900, 120, 0.9, 0.32, "lowpass")
	if GameAudio.current and GameAudio.current.ingame:
		GameAudio.current.tone(110, 42, 0.3, 0.18)


func _noise(dur: float, f0: float, f1: float, q: float, vol: float, type := "bandpass") -> void:
	if GameAudio.current and GameAudio.current.ingame:
		GameAudio.current.hit(dur, vol, f0, f1, q, type)


func _spawn_ball() -> void:
	var c: Dictionary = player.cast
	var p := tip(c.walk)
	var d: Vector2 = FIRE_DIR[player.dir]
	var sp := (250.0 if c.wild else 310.0) * (1.4 if feral else 1.0)
	balls.append({"x": p.x, "y": p.y, "z": maxf(14.0, p.z), "vx": d.x * sp, "vy": d.y * sp, "life": 1.15 if c.wild else 0.95, "age": 0.0, "wild": c.wild,
		"level": 0 if (player.hill and player.hill.level == 0) else 1, "seed": randf() * 10.0, "guia": c.wild})
	if Passivas.current:
		Passivas.current.bola(balls[-1])
		if Passivas.tem("m7") and randf() < 0.15:
			var b2: Dictionary = balls[-1].duplicate()
			var v2 := Vector2(b2.vx, b2.vy).rotated(0.24 if randf() < 0.5 else -0.24)
			b2.vx = v2.x
			b2.vy = v2.y
			b2.seed = randf() * 10.0
			b2.erase("e")
			b2.erase("dano")
			balls.insert(balls.size() - 1, b2)
	if Loot.ef("guia") > 0.0 and not c.wild:         # Varinha de Âmbar Polido: endireita a mira para o alvo mais perto
		var al = _procura(balls[-1])
		if al != null:
			var va := Vector2(balls[-1].vx, balls[-1].vy)
			var fa := angle_difference(va.angle(), (Vector2(al.x, al.y) - Vector2(balls[-1].x, balls[-1].y)).angle())
			if absf(fa) < 0.5:
				va = va.rotated(fa)
				balls[-1].vx = va.x
				balls[-1].vy = va.y
	if c.wild and on_wild.is_valid():
		on_wild.call(balls[-1])
	_noise(0.6 if c.wild else 0.42, 1800, 420, 1.4, 0.34 if c.wild else 0.24)


# bola teleguiada: a terceira chama (descontrolada) procura o bicho mais perto; com o Olhar Feral ativo, toda chama
# persegue o alvo marcado até o Olhar acabar
const VIRA := 6.5
func _guia(b: Dictionary, dt: float) -> void:
	var fer = player.feral
	var olhar: bool = fer != null and player.focus_t > 0.0
	var al = null
	if olhar and fer.mark != null and not fer.mark.dead:
		al = fer.mark
	elif olhar or b.get("guia", false):
		al = b.get("mira")
		if al == null or al.dead or al.get("gone", false):
			al = _procura(b)
			if olhar and al != null:
				fer.olhar_mark(al)
	if al == null or al.get("gone", false):
		b.erase("mira")
		b.erase("alvo_z")
		return
	if not b.has("mira"):
		b.life = float(b.life) + 1.1           # tempo para fazer a curva
	b.mira = al
	b.alvo_z = clampf(float(al.get("z", 0.0)) + 24.0, 14.0, 90.0)
	var v := Vector2(b.vx, b.vy)
	var q := Vector2(al.x - b.x, al.y - b.y)
	if q.length() < 2.0:
		return
	var falta := angle_difference(v.angle(), q.angle())
	var vira := (VIRA + (3.5 if olhar else 0.0)) * (1.0 + 90.0 / maxf(40.0, q.length()))
	v = v.rotated(clampf(falta, -vira * dt, vira * dt))
	b.vx = v.x
	b.vy = v.y


func _procura(b: Dictionary):
	var mon = player.feral.monsters if player.feral else null
	if mon == null:
		return null
	var best = null
	var nota := 1e9
	var v := Vector2(b.vx, b.vy).normalized()
	for m in mon.list:
		if m.dead or m.get("recua", false):
			continue
		var q := Vector2(m.x - b.x, (m.y - b.y) * 1.2)
		var d := q.length()
		if d > 480.0:
			continue
		var n := d * (1.0 + 0.55 * (1.0 - v.dot(q / maxf(1.0, d))))      # prefere quem está na frente
		if n < nota:
			nota = n
			best = m
	return best


func burst(x: float, y: float, z: float, n: int, col: String, spd: float, life: float, up := 30.0) -> void:
	for i in n:
		var a := randf() * TAU
		var s := spd * (0.35 + randf() * 0.65)
		parts.append({"x": x, "y": y, "z": z, "vx": cos(a) * s, "vy": sin(a) * s * 0.55, "vz": up + randf() * 60.0, "life": life * (0.6 + randf() * 0.6), "age": 0.0, "col": col, "r": 1.2 + randf() * 1.8})


func explode(b: Dictionary, soft: bool) -> void:
	if Vfx.current:
		if soft:
			Vfx.current.spawn("hitSpark", b.x, b.y, b.z, {"sc": 1.6, "add": true})
		else:
			Vfx.current.spawn("fbImpact", b.x, b.y, b.z, {"sc": 1.7 * (1.35 if feral else 1.0) * (1.2 if b.wild else 1.0), "rot": atan2(b.vy, b.vx), "light": 90, "glow": true})
	booms.append({"x": b.x, "y": b.y, "z": b.z, "age": 0.0, "big": (1.35 if b.wild else 1.0) * (1.25 if Passivas.tem("m8") else 1.0) * (1.4 if b.has("dano") else 1.0), "soft": soft})
	if not soft and Passivas.current:
		Passivas.current.explodiu(b)
	if not soft:
		burst(b.x, b.y, b.z, 26 if b.wild else 18, "fire", 120, 0.55, 40)
		if not _sem_chao(b.x, b.y):
			scorch.append({"x": b.x, "y": b.y, "age": 0.0})
		if scorch.size() > 8:
			scorch.pop_front()
		_noise(0.5, 900, 120, 0.9, 0.32, "lowpass")
		if GameAudio.current and GameAudio.current.ingame:
			GameAudio.current.tone(110, 42, 0.3, 0.18)
	else:
		burst(b.x, b.y, b.z, 16, "moon", 70, 0.8, 25)


# água e vazio não ficam queimados
func _sem_chao(x: float, y: float) -> bool:
	return (vazio.is_valid() and vazio.call(x, y)) or (player.river != null and player.river.zone_at(x, y) <= 3)


func _ball_blocked(b: Dictionary) -> bool:
	if not player._feet_within(b.x, b.y):
		return true
	var hill = player.hill
	var save := 1
	if hill:
		save = hill.collide_level
		hill.collide_level = b.level
	var r: bool = player._blocked(b.x, b.y, true)
	if hill:
		hill.collide_level = save
	return r


func torch_toggle() -> void:
	var p := tip(false, true)
	if not torch.on:
		torch.on = true
		torch.k = 0.6                 # já vem acesa da mão
		torch.q = 0.0
		torch.s = 1.0
		torch.volta = 0.0
		torch.tx = p.x
		torch.ty = p.y
		torch.tz = p.z
		torch.a = atan2((p.y - player.global_position.y) / 0.45, p.x - player.global_position.x)
		burst(p.x, p.y, p.z, 14, "fire", 90, 0.45, 30)
		_noise(0.42, 1800, 420, 1.4, 0.24)
	else:
		torch.on = false
		burst(torch.x, torch.y, torch.z, 18, "smoke", 50, 0.7, 20)
		burst(torch.x, torch.y, torch.z, 10, "fire", 70, 0.35, 25)
		_noise(0.45, 700, 140, 0.8, 0.16, "lowpass")


func _process(dt: float) -> void:
	if player == null:
		return
	dt = minf(dt, 0.1)
	clock += dt
	if player.cast_cd > 0.0:
		player.cast_cd -= dt
	# MAGIA: toque rápido lança; segurar faz a pose e, aos 3 s, acende o Ignis
	if mag.down and not mag.used:
		if _blocked_mag():
			mag.h = 0.0
			player.torch_hold = 0.0
		else:
			mag.h += dt
			if mag.h >= MAG_POSE:
				player.torch_hold = minf(1.0, (mag.h - MAG_POSE) / (TORCH_HOLD - MAG_POSE))
				if not mag.snd:
					mag.snd = true
					if torch.on:
						_noise(0.45, 1500, 420, 2.0, 0.09)
					else:
						_noise(0.28, 500, 1600, 2.5, 0.10)
				if not torch.on and randf() < dt * (18.0 + 40.0 * player.torch_hold):
					var p := tip(false, true)
					parts.append({"x": p.x + (randf() - 0.5) * 4, "y": p.y, "z": p.z + (randf() - 0.5) * 4, "vx": (randf() - 0.5) * 14, "vy": 0.0, "vz": 16 + randf() * 24, "life": 0.35, "age": 0.0, "col": "fire", "r": 1 + randf() * (1 + player.torch_hold)})
			if mag.h >= TORCH_HOLD:
				mag.used = true
				player.torch_hold = 0.0
				torch_toggle()
	if mag.rel:
		mag.rel = false
		player.torch_hold = 0.0
		if not mag.used:
			mag.used = true
			start_cast()
	_torch_update(dt)
	if player.cast != null:
		var c: Dictionary = player.cast
		if player.jump_z > 0.0:
			player.cast = null
		else:
			c.t += dt * (1.18 if Passivas.tem("m4") else 1.0)
			if not c.fired and c.t >= 0.30:
				c.fired = true
				_spawn_ball()
			if c.t >= 0.62:
				player.cast = null
	if player.cast != null and player.cast.t >= 0.10 and player.cast.t < 0.30 and randf() < dt * 40.0:
		var p := tip(player.cast.walk, player.cast.t < 0.28)
		parts.append({"x": p.x + (randf() - 0.5) * 4, "y": p.y, "z": p.z + (randf() - 0.5) * 4, "vx": (randf() - 0.5) * 14, "vy": 0.0, "vz": 18 + randf() * 24, "life": 0.35, "age": 0.0, "col": "fire", "r": 1 + randf()})
	var i := balls.size() - 1
	while i >= 0:
		var b: Dictionary = balls[i]
		b.age += dt
		var steps := maxi(1, int(ceil(Vector2(b.vx, b.vy).length() * dt / 5.0)))
		var done := false
		# passou da beira do pico: segue para longe, diminui e some, sem explodir nem marcar a paisagem
		if b.has("fora") or (vazio.is_valid() and vazio.call(b.x, b.y)):
			b.fora = float(b.get("fora", 0.0)) + dt
			var lg := 1.0 / (1.0 + 2.6 * float(b.fora))
			b.e = lg * (1.0 - smoothstep(0.8, 1.25, float(b.fora)))
			b.x += b.vx * lg * dt
			b.y += b.vy * lg * dt
			b.z = maxf(0.0, b.z - 26.0 * b.fora * dt)
			if b.fora >= 1.25:
				balls.remove_at(i)
			elif randf() < dt * 45.0 * lg:
				parts.append({"x": b.x, "y": b.y, "z": b.z, "vx": (randf() - 0.5) * 8, "vy": 0.0, "vz": 4 + randf() * 8, "life": 0.3, "age": 0.0, "col": "fire", "r": 1.4 * float(b.e)})
			i -= 1
			continue
		_guia(b, dt)
		for s in steps:
			var wob: float = sin(b.age * 22.0 + b.seed) * (28.0 if not b.has("mira") else 9.0) if b.wild else 0.0
			b.x += b.vx * dt / steps + (-b.vy / 300.0) * wob * dt / steps
			b.y += b.vy * dt / steps + (b.vx / 300.0) * wob * dt / steps
			b.z += (float(b.get("alvo_z", 30.0)) - b.z) * minf(1.0, dt / steps * 3.0)
			if hit_monster.is_valid() and hit_monster.call(b):
				explode(b, false)
				done = true
				break
			if hit_lobo.is_valid() and hit_lobo.call(b):
				explode(b, true)
				done = true
				break
			if b.age > 0.06 and _ball_blocked(b):
				explode(b, false)
				done = true
				break
		if not done and b.age >= b.life:
			explode(b, false)
			done = true
		if done:
			balls.remove_at(i)
		elif randf() < dt * (90.0 if b.wild else 60.0):
			parts.append({"x": b.x - b.vx * 0.02, "y": b.y - b.vy * 0.02, "z": b.z + (randf() - 0.5) * 6, "vx": (randf() - 0.5) * 20 - b.vx * 0.08, "vy": (randf() - 0.5) * 10 - b.vy * 0.08, "vz": 10 + randf() * 26, "life": 0.32 + randf() * 0.25, "age": 0.0, "col": "smoke" if randf() < 0.18 else "fire", "r": 1.1 + randf() * 1.6})
		i -= 1
	i = parts.size() - 1
	while i >= 0:
		var p: Dictionary = parts[i]
		p.age += dt
		if p.age >= p.life:
			parts.remove_at(i)
		else:
			p.x += p.vx * dt
			p.y += p.vy * dt
			p.z += p.vz * dt
			p.vx *= 1.0 - dt * 2.2
			p.vy *= 1.0 - dt * 2.2
			p.vz = p.vz * (1.0 - dt * 1.5) + (14.0 if p.col == "smoke" else -6.0) * dt
		i -= 1
	if parts.size() > 420:
		parts = parts.slice(parts.size() - 420)
	i = booms.size() - 1
	while i >= 0:
		booms[i].age += dt
		if booms[i].age > 0.6:
			booms.remove_at(i)
		i -= 1
	i = scorch.size() - 1
	while i >= 0:
		scorch[i].age += dt
		if scorch[i].age > 7.0:
			scorch.remove_at(i)
		i -= 1
	_sync_nodes()


func _torch_update(dt: float) -> void:
	if torch.on:
		torch.k = minf(1.0, torch.k + dt * 2.2)
	else:
		torch.k = maxf(0.0, torch.k - dt * 5.0)
	if torch.k <= 0.0:
		return
	# apagando: segurar o botão recolhe a esfera para a mão, no mesmo lugar onde ela nasceu, e lá ela encolhe até apagar
	var segura: float = player.torch_hold if torch.on else 0.0
	if torch.on:
		torch.volta = move_toward(float(torch.volta), 1.0 if segura > 0.0 else 0.0, dt / 0.55)
		torch.s = lerpf(float(torch.s), 1.0 - 0.72 * smoothstep(0.30, 1.0, segura), 1.0 - exp(-dt * 9.0))
	var fk := 1.25 if feral else 1.0
	var R := 36.0 * fk
	if torch.on and torch.volta <= 0.0:
		torch.a += dt * 2.4
	var pp := player.global_position
	var ox := pp.x + cos(torch.a) * R
	var oy := pp.y + sin(torch.a) * R * 0.45
	var oz: float = (72.0 if feral else 58.0) + sin(clock * 3.1) * 4.0 + player.jump_z
	if torch.on:
		torch.q = minf(1.0, float(torch.q) + dt * 3.0)
		var q := smoothstep(0.0, 1.0, float(torch.q))
		torch.x = torch.tx + (ox - torch.tx) * q
		torch.y = torch.ty + (oy - torch.ty) * q
		torch.z = torch.tz + (oz - torch.tz) * q
		if torch.volta > 0.0:
			var m := tip(false, true)
			var v := smoothstep(0.0, 1.0, float(torch.volta))
			torch.x = lerpf(torch.x, m.x, v)
			torch.y = lerpf(torch.y, m.y, v)
			torch.z = lerpf(torch.z, m.z, v) + sin(v * PI) * 8.0
	if randf() < dt * 26.0 * torch.k * torch.s:
		var anda := 1.0 - float(torch.volta)
		var tx := -sin(torch.a) * anda
		var ty := cos(torch.a) * 0.45 * anda
		parts.append({"x": torch.x - tx * 4, "y": torch.y - ty * 4, "z": torch.z + (randf() - 0.5) * 4, "vx": -tx * 30 + (randf() - 0.5) * 10, "vy": -ty * 30, "vz": 10 + randf() * 16, "life": 0.28 + randf() * 0.15, "age": 0.0, "col": "smoke" if randf() < 0.1 + 0.4 * segura else "fire", "r": (0.9 + randf() * 1.2) * float(torch.s)})


# ---------- luz própria do fogo ----------
func brilho() -> float:                 # Ignis aceso (0..1), já encolhendo quando está apagando
	return float(torch.k) * float(torch.s)


# fagulha que cresce na mão: segurando para acender ou carregando o tiro. {} quando não há
func fagulha() -> Dictionary:
	if player == null:
		return {}
	if player.torch_hold > 0.0 and not torch.on:
		var p := tip(false, true)
		var k: float = player.torch_hold
		return {"p": p, "k": k, "r": 3.0 + k * 8.0}
	if player.cast != null and player.cast.t >= 0.08 and player.cast.t < 0.34:
		var cc: Dictionary = player.cast
		var k := minf(1.0, (cc.t - 0.08) / 0.2)
		return {"p": tip(cc.walk, cc.t < 0.28), "k": k * 0.7, "r": (3.0 + k * 7.0) * (1.4 if cc.wild else 1.0)}
	return {}


func tem_luz() -> bool:
	return brilho() > 0.01 or not balls.is_empty() or not booms.is_empty() or not fagulha().is_empty()


# clareiras na escuridão, além das três do Ignis: [ponto, raio, força]
func luzes() -> Array:
	var o: Array = []
	var fl := 1.0 + 0.05 * sin(clock * 13.0) + 0.035 * sin(clock * 7.3)
	var f := fagulha()
	if not f.is_empty():
		var p: Vector3 = f.p
		var k: float = f.k
		o.append([Vector2(p.x * 0.5 + player.global_position.x * 0.5, p.y - p.z * 0.62), (48.0 + 118.0 * k) * fl, 0.30 + 0.56 * k])
	for i in range(booms.size() - 1, maxi(-1, booms.size() - 2), -1):
		var b: Dictionary = booms[i]
		if not b.soft:
			var t: float = b.age / 0.6
			o.append([Vector2(b.x, b.y - b.z * 0.5), (150.0 + 60.0 * t) * float(b.big), 0.92 * (1.0 - t) * (1.0 - t * 0.4)])
	for i in range(balls.size() - 1, -1, -1):
		if o.size() >= 5:
			break
		var b: Dictionary = balls[i]
		o.append([Vector2(b.x, b.y - b.z * 0.55), (150.0 if b.wild else 122.0) * (1.25 if feral else 1.0) * fl, 0.84 * minf(1.0, float(b.age) / 0.08) * float(b.get("e", 1.0))])
	return o


# o fogo em si por cima da escuridão: na frente do Jin inteiro, atrás dele recortado pela silhueta
var _lum: Array = []
var luz_fixa: Array = []       # cristais da Catarata e da trilha: também abrem a escuridão [ponto, raio, força]
var penumbra := 0.0            # salão da Torre: escuro mesmo de dia (interior.gd)
func liga_brilho(camada: Node, nl: NightLights) -> void:
	for tras in [true, false]:
		var n := Node2D.new()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		n.material = nl.material_luz(tras)
		n.draw.connect(_draw_brilho.bind(n, tras))
		camada.add_child(n)
		_lum.append(n)


func _draw_brilho(n: Node2D, tras: bool) -> void:
	var a: float = n.get_meta("n", 0.0)
	if a <= 0.02 or player == null:
		return
	var py := player.global_position.y
	var dele := func(y: float) -> bool: return (y < py) == tras
	var g := spr("glow")
	var co := spr("core")
	var bola := func(x: float, y: float, rg: float, rc: float, f: float):
		n.draw_texture_rect(g, Rect2(x - rg, y - rg, rg * 2, rg * 2), false, Color(1, 1, 1, minf(1.0, 0.85 * f * a)))
		n.draw_texture_rect(co, Rect2(x - rc, y - rc, rc * 2, rc * 2), false, Color(1, 1, 1, minf(1.0, f * a)))
	var f := fagulha()
	if not f.is_empty() and dele.call(f.p.y):
		var fl := 0.88 + 0.12 * sin(clock * 47.0) + 0.05 * sin(clock * 29.0)
		var rr: float = f.r * fl
		bola.call(f.p.x, f.p.y - f.p.z, rr * 2.2, rr * 0.82, 1.0)
		for i in 4:                                 # raios curtos que tremem enquanto a chama cresce
			var an := clock * (1.6 + i * 0.35) + i * 1.7
			var d := Vector2(cos(an), sin(an)) * rr * (1.3 + 0.3 * sin(clock * 9.0 + i))
			n.draw_texture_rect(g, Rect2(f.p.x + d.x - rr * 0.5, f.p.y - f.p.z + d.y - rr * 0.5, rr, rr), false, Color(1, 1, 1, 0.45 * a))
	if torch.k > 0.01 and dele.call(torch.y):
		var fl := 0.88 + 0.12 * sin(clock * 31.0) + 0.06 * sin(clock * 57.0)
		var t := _tam_ignis() * fl
		bola.call(torch.x, torch.y - torch.z, 17.0 * t, 6.4 * t, 1.0)
	for p in parts:
		if p.col == "smoke" or not dele.call(p.y):
			continue
		var t: float = p.age / p.life
		var r: float = p.r * (1.6 - t) * 2.0
		var nm: String = "moon" if p.col == "moon" else ("red" if p.col == "red" else ("core" if t < 0.4 else "glow"))
		n.draw_texture_rect(spr(nm), Rect2(p.x - r, p.y - p.z - r, r * 2, r * 2), false, Color(1, 1, 1, (1.0 - t) * a))
	for b in balls:
		if not dele.call(b.y):
			continue
		var e: float = b.get("e", 1.0)
		var sc := (1.45 if b.wild else 1.0) * (1.35 if feral else 1.0) * e
		var fl := 0.88 + 0.12 * sin(b.age * 38.0 + b.seed)
		var d := Vector2(b.vx, b.vy).normalized()
		for kk in range(5, 0, -1):                  # rastro
			var rr := (12.0 - kk * 1.5) * sc * fl
			var q := Vector2(b.x, b.y - b.z) - d * kk * 6.0 * sc
			n.draw_texture_rect(g, Rect2(q.x - rr, q.y - rr, rr * 2, rr * 2), false, Color(1, 1, 1, (0.62 - kk * 0.09) * a))
		bola.call(b.x, b.y - b.z, 21.0 * sc * fl, 7.0 * sc * fl, 1.0)
		if Vfx.current:                             # o próprio desenho da bola, aceso
			var m: Dictionary = Vfx.current.meta.fbFlight
			var fr := int(floor(b.age * 1000.0 / m.ms)) % int(m.n)
			var s := 1.5 * (1.3 if b.wild else 1.0) * (1.35 if feral else 1.0) * e
			n.draw_set_transform(Vector2(b.x, roundf(b.y - b.z)), atan2(b.vy, b.vx))
			n.draw_texture_rect_region(Vfx.current.tex("fbFlight"), Rect2(-m.px * s, -m.py * s, m.w * s, m.h * s), Rect2((fr % 8) * m.w, (fr / 8) * m.h, m.w, m.h), Color(1, 1, 1, a))
			n.draw_set_transform(Vector2.ZERO)
	for b in booms:
		if not dele.call(b.y):
			continue
		var t: float = b.age / 0.6
		var rr: float = ((14.0 + t * 40.0) if b.soft else (10.0 + t * 46.0)) * b.big
		n.draw_texture_rect(spr("moon") if b.soft else g, Rect2(b.x - rr, b.y - b.z - rr, rr * 2, rr * 2), false, Color(1, 1, 1, (1.0 - t) * a))


# recém-acesa sai da mão do tamanho da fagulha e assenta na volta; apagando, encolhe
func _tam_ignis() -> float:
	var t := (1.0 + 0.40 * (1.0 - smoothstep(0.0, 1.0, float(torch.q)))) if torch.on else float(torch.k)
	return t * float(torch.s) * (1.2 if feral else 1.0)


# nós na fila de profundidade: atrás do Jin (y menor), na frente e uma bola por nó
func _sync_nodes() -> void:
	var py := player.global_position.y
	_back.position = Vector2(0, py - 0.5)
	_front.position = Vector2(0, py + 0.5)
	_back.queue_redraw()
	_back_add.queue_redraw()
	_front.queue_redraw()
	_front_add.queue_redraw()
	_ground.queue_redraw()
	while _ball_nodes.size() < balls.size():
		var n := Node2D.new()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var a := Node2D.new()
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		a.material = add
		n.add_child(a)
		var sp := Node2D.new()
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		n.add_child(sp)
		var idx := _ball_nodes.size()
		n.draw.connect(func(): _draw_ball_shadow(n, idx))
		a.draw.connect(func(): _draw_ball(a, idx))
		sp.draw.connect(func(): _draw_ball_sprite(sp, idx))
		ysort.add_child(n)
		_ball_nodes.append(n)
	for k in _ball_nodes.size():
		var n: Node2D = _ball_nodes[k]
		n.visible = k < balls.size()
		if n.visible:
			# a bola voa a z=30: ordena um pouco mais à frente para passar por cima de arbustos e do capim
			n.position = Vector2(balls[k].x, balls[k].y + BALL_SORT)
			n.get_child(0).position = Vector2(0, -BALL_SORT)
			n.get_child(1).position = Vector2(0, -BALL_SORT)
			n.queue_redraw()
			n.get_child(0).queue_redraw()
			n.get_child(1).queue_redraw()


func _draw_ball_shadow(n: Node2D, k: int) -> void:
	if k >= balls.size():
		return
	var b: Dictionary = balls[k]
	if b.has("fora"):
		return
	var sc := (1.45 if b.wild else 1.0) * (1.35 if feral else 1.0)
	n.draw_texture_rect(spr("scorch"), Rect2(-10 * sc, -4 * sc - BALL_SORT, 20 * sc, 8 * sc), false, Color(1, 1, 1, 0.22))


func _draw_ball(a: Node2D, k: int) -> void:
	if k >= balls.size():
		return
	var b: Dictionary = balls[k]
	var t: float = b.age
	var sc := (1.45 if b.wild else 1.0) * (1.35 if feral else 1.0) * float(b.get("e", 1.0))
	var fl := 0.85 + 0.15 * sin(t * 38.0 + b.seed) + 0.08 * sin(t * 71.0)
	var sy: float = -b.z
	var v := maxf(0.001, Vector2(b.vx, b.vy).length())
	var ux: float = b.vx / v
	var uy: float = b.vy / v
	var glow := spr("glow")
	for kk in range(5, 0, -1):
		var d := kk * 5.0 * sc
		var r := (9.0 - kk * 1.2) * sc * fl
		a.draw_texture_rect(glow, Rect2(-ux * d - r, sy - uy * d * 0.8 - r, r * 2, r * 2), false, Color(1, 1, 1, 0.55 - kk * 0.08))
	var R := 16.0 * sc * fl
	a.draw_texture_rect(glow, Rect2(-R, sy - R, R * 2, R * 2), false, Color(1, 1, 1, 0.9))
	var c := 6.5 * sc * fl
	a.draw_texture_rect(spr("core"), Rect2(-c, sy - c, c * 2, c * 2), false)


func _draw_ball_sprite(n: Node2D, k: int) -> void:
	if k >= balls.size() or Vfx.current == null:
		return
	var b: Dictionary = balls[k]
	var d: Dictionary = Vfx.current.meta.fbFlight
	var f := int(floor(b.age * 1000.0 / d.ms)) % int(d.n)
	var s := 1.5 * (1.3 if b.wild else 1.0) * (1.35 if feral else 1.0) * float(b.get("e", 1.0))
	n.draw_set_transform(Vector2(0, roundf(-b.z)), atan2(b.vy, b.vx))
	n.draw_texture_rect_region(Vfx.current.tex("fbFlight"), Rect2(-d.px * s, -d.py * s, d.w * s, d.h * s), Rect2((f % 8) * d.w, (f / 8) * d.h, d.w, d.h))
	n.draw_set_transform(Vector2.ZERO)


func _draw_fx(c: Node2D, back: bool, additive: bool) -> void:
	var py := player.global_position.y
	var o := Vector2(0, py - 0.5) if back else Vector2(0, py + 0.5)
	var sel := func(y: float) -> bool: return (y < py) if back else (y >= py)
	# chama na ponta do graveto (carga e pose de tocha)
	if additive:
		if player.torch_hold > 0.0 and not torch.on:
			var p := tip(false, true)
			if sel.call(p.y):
				var k: float = player.torch_hold
				var fl := 0.8 + 0.2 * sin(clock * 60.0)
				var r := (3.0 + k * 8.0) * fl
				_glow(c, p.x - o.x, p.y - o.y - p.z, r, 0.85)
		if player.cast != null and player.cast.t >= 0.08 and player.cast.t < 0.34:
			var cc: Dictionary = player.cast
			var p := tip(cc.walk, cc.t < 0.28)
			if sel.call(p.y):
				var k := minf(1.0, (cc.t - 0.08) / 0.2)
				var fl := 0.8 + 0.2 * sin(cc.t * 60.0)
				var r := (3.0 + k * 7.0) * (1.4 if cc.wild else 1.0) * fl
				_glow(c, p.x - o.x, p.y - o.y - p.z, r, 0.85)
		if torch.k > 0.01 and sel.call(torch.y):
			var k := _tam_ignis()
			var fl := 0.86 + 0.14 * sin(clock * 31.0) + 0.06 * sin(clock * 57.0)
			var fk := 1.0
			var x: float = torch.x - o.x
			var sy: float = torch.y - o.y - torch.z
			var R := 15.0 * k * fl * fk
			c.draw_texture_rect(spr("glow"), Rect2(x - R, sy - R, R * 2, R * 2), false, Color(1, 1, 1, 0.85))
			var cr := 5.5 * k * fl * fk
			c.draw_texture_rect(spr("core"), Rect2(x - cr, sy - cr, cr * 2, cr * 2), false)
	for p in parts:
		if not sel.call(p.y):
			continue
		var t: float = p.age / p.life
		var x: float = p.x - o.x
		var y: float = p.y - o.y - p.z
		if p.col == "smoke":
			if additive:
				continue
			var r := 3.0 + t * 7.0
			c.draw_texture_rect(spr("smoke"), Rect2(x - r, y - r, r * 2, r * 2), false, Color(1, 1, 1, (1.0 - t) * 0.5))
		else:
			if not additive:
				continue
			var r: float = p.r * (1.6 - t)
			var nm: String = "moon" if p.col == "moon" else ("red" if p.col == "red" else ("core" if t < 0.4 else "glow"))
			c.draw_texture_rect(spr(nm), Rect2(x - r * 2, y - r * 2, r * 4, r * 4), false, Color(1, 1, 1, 1.0 - t))
	for b in booms:
		if not sel.call(b.y):
			continue
		var t: float = b.age / 0.6
		var x: float = b.x - o.x
		var y: float = b.y - o.y
		var sy: float = y - b.z
		if b.soft:
			if additive:
				var r: float = (14.0 + t * 40.0) * b.big
				c.draw_texture_rect(spr("moon"), Rect2(x - r, sy - r, r * 2, r * 2), false, Color(1, 1, 1, (1.0 - t) * 0.8))
		else:
			if additive:
				var r: float = (10.0 + t * 46.0) * b.big
				c.draw_texture_rect(spr("glow"), Rect2(x - r, sy - r, r * 2, r * 2), false, Color(1, 1, 1, 1.0 - t))
				if t < 0.35:
					var cr: float = (1.0 - t / 0.35) * 16.0 * b.big
					c.draw_texture_rect(spr("core"), Rect2(x - cr, sy - cr, cr * 2, cr * 2), false, Color(1, 1, 1, 1.0 - t))
			else:
				# anel no chão (ellipse 8+44t por 3+18t)
				var rx: float = (8.0 + t * 44.0) * b.big
				var ry: float = (3.0 + t * 18.0) * b.big
				var pts := PackedVector2Array()
				for i in 33:
					var a := TAU * i / 32.0
					pts.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
				c.draw_polyline(pts, Color(1, 190 / 255.0, 90 / 255.0, (1.0 - t) * 0.6), 2.0 * (1.0 - t) + 0.5, true)


func _glow(c: Node2D, x: float, y: float, r: float, a: float) -> void:
	c.draw_texture_rect(spr("glow"), Rect2(x - r * 2, y - r * 2, r * 4, r * 4), false, Color(1, 1, 1, a))
	c.draw_texture_rect(spr("core"), Rect2(x - r * 0.7, y - r * 0.7, r * 1.4, r * 1.4), false, Color(1, 1, 1, a))


func _draw_scorch() -> void:
	for s in scorch:
		var a := minf(1.0, s.age / 0.2) * (1.0 - maxf(0.0, (s.age - 4.0) / 3.0))
		_ground.draw_texture_rect(spr("scorch"), Rect2(s.x - 18, s.y - 8, 36, 16), false, Color(1, 1, 1, a * 0.85))


# ---------- luz do fogo (drawFireLights) e o Ignis depois da escuridão (drawIgnisGlow) ----------
func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	var esc := maxf(night, penumbra) if Solar.lighting else 0.0
	for n in _lum:
		n.set_meta("n", esc)
		n.queue_redraw()
	if not tem_luz():
		return
	var g := spr("glow")
	var mo := spr("moon")
	var py := player.global_position.y
	var L := func(im: Texture2D, x: float, y: float, r: float, a: float, ig: bool, ground: bool, back := false):
		var aa := minf(1.0, a * ((0.45 + 0.55 * night) if ig else (0.25 + 0.75 * night)))
		var lh := 0.45 if ground else 0.8
		nl.add_light(im, Rect2(x - r, y - r * lh, r * 2, r * 2 * lh), aa, back)
	for b in balls:
		var fl := 0.85 + 0.15 * sin(b.age * 38.0 + b.seed)
		var sy: float = b.y - b.z
		var bk: bool = b.y < py
		L.call(g, b.x, sy, (120.0 if b.wild else 85.0) * fl, 0.9, true, false, bk)
		L.call(g, b.x, b.y, (96.0 if b.wild else 74.0) * fl, 0.8, true, true, bk)
	for b in booms:
		var t: float = b.age / 0.6
		L.call(mo if b.soft else g, b.x, b.y - b.z, (90.0 if b.soft else 150.0) * (1.0 - t * 0.6) * b.big, (1.0 - t) * (0.6 if b.soft else 1.0), false, false)
	var k := brilho()
	if k > 0.01:
		var fl := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.001 * 38.0)
		var sy: float = torch.y - torch.z
		var tb: bool = torch.y < py    # tocha na metade de trás da volta: a luz dela fica atrás do Jin
		L.call(g, torch.x, sy, 90.0 * k * fl, 0.75, true, false, tb)
		L.call(g, torch.x, torch.y, 70.0 * k * fl, 0.55, true, true, tb)
	var fg := fagulha()
	if not fg.is_empty():                       # a chama na mão clareia o Jin e o chão, cada vez mais
		var kk: float = fg.k
		var fl := 0.88 + 0.12 * sin(clock * 38.0)
		var fb: bool = fg.p.y < py
		L.call(g, fg.p.x, fg.p.y - fg.p.z, (26.0 + 70.0 * kk) * fl, 0.45 + 0.35 * kk, true, false, fb)
		L.call(g, (fg.p.x + player.global_position.x) * 0.5, py - 6.0, (62.0 + 104.0 * kk) * fl, 0.10 + 0.34 * kk, true, true, true)
