# Jin: mesmas folhas da v508 (andar v504, correr v506, parado coçando a cabeça v503),
# 8 direções, quadro guiado pela distância andada, pés na linha 246 da célula de 256.
extends CharacterBody2D

const WALK_SPEED := 148.0
const RUN_SPEED := 238.0
const VSTRIDE := 70.0       # px do mundo por ciclo de andar (JIN_VSTRIDE)
const SCALE := 0.5          # JIN_SCALE
const ANCHOR := 246.0       # JIN_ANCHOR
const IDLE_FPS := 12.0
const IDLE_FRAMES := 120
const DEAD := 0.16

var hud: Node = null
var river: River = null
var fruit: Node = null         # árvores frutíferas (colisão)
var hives: Node = null        # colmeias no chão (NestsHives)
var giant: Node = null       # angelim gigante e a placa
var runes: Node = null       # pedras rúnicas da clareira
var hill: Node = null        # colina da saída leste (níveis, colisão, escadas)
var mountains: Node = null   # montanha cinza e cordilheiras (níveis por pixel, escadas)
var jupiter: Node = null      # mago Júpiter (raio 14)
var trees: Array = []          # world.trees (polígonos de colisão da v508)
var world_size := Vector2(44835, 4600)
var area = null                 # Rect2 da região atual fora do Bosque (pico da Torre) ou null
var torre: Node = null          # Torre: portas, objetos do pico
var cam_extra := Vector2.ZERO   # desvio da câmera pedido pelo cenário (mirante, chegada na Torre)
const FOOT_W := 14.0           # PLAYER_FOOT_W
const FOOT_H := 6.0            # PLAYER_FOOT_H
const DETOURS := [-20.0, 20.0, -40.0, 40.0, -60.0, 60.0]   # MOVE_DETOURS (graus)
var map_size := Vector2(3000, 2300)
var dir := 4                # 0 norte, 1 nordeste, 2 leste, 3 sudeste, 4 sul, 5 sudoeste, 6 oeste, 7 noroeste
var moving := false
var running := false
var walk_phase := 0.0
var run_phase := 0.0
var idle_t := 0.0

var _walk: Array[Texture2D] = []
var _run: Array[Texture2D] = []
var _idle_first: Texture2D
var _idle_cache := {}       # direção -> textura (no máximo 3 na memória)
var _idle_order: Array[int] = []
var _idle_loading := {}     # direção -> caminho em carregamento
var _spr: Sprite2D
var _halo: Sprite2D               # silHalo: contorno brilhante do Jin durante poder ou magia
var ripples: Node = null        # WaterRipples (ondinhas quando anda dentro d'água)
var _wet_refl: Node2D
var _wet := false
var _wet_ripple := -9.0
const WET_LINE_UP := 17.0
var _cam: Camera2D
# pulo (JUMP_VELOCITY 390, JUMP_GRAVITY 950) e magia (player.cast / torchHold) da v508
const JUMP_VELOCITY := 390.0
const JUMP_GRAVITY := 950.0
var jump_z := 0.0
var voa := 0.0                 # altura das Asas de Vento e do Mergulho do Falcão (poder_vento.gd); não mexe no pulo
var jump_v := 0.0
var jump_cd := 0.0
var jump_elapsed := 0.0
var land_t := 0.0
var jump_requested := false
var cast = null                 # {t, fired, walk, wild} enquanto lança a chama
var cast_cd := 0.0
var torch_hold := 0.0
var conjura = null              # {t, solta, max, cor}: o cajado erguido, conjurando um poder elemental (lutas.gd)
var _jump_tex: Texture2D
var _cast_idle: Texture2D
var _cast_walk: Texture2D
var knock = null                # {vx, vy, t}: empurrão de um golpe (player.knock da v508)
var desmaio: Desmaio = null
var roupa: Roupa = null         # peças que aparecem no corpo (Luvas e Ombreira de Âmbar)
var frio := 0.0                 # atingido por gelo: anda devagar e fica azulado
var _azul := 0.0
var stagger := 0.0              # tonto depois do golpe: sem andar, pular, lançar
var hurt_flash := 0.0
var shake := 0.0                # TRAIN.shake: tremor da câmera (a = shake*10 px)
var ferramenta = null           # {tex, f}: rede ou vara na mão (scripts/captura.gd); células de 448 x 336 com o pé em 224,326
var special := false            # cena especial (despertar/treino): monstros não atacam
var skill = null                # habilidade feral em curso {k, t, hit}
var dash = null                 # investida do Olhar {k, tg, t, max, vx, vy}
var focus_t := 0.0              # Olhar Feral ativo (dano ×1,25, investida)
var quick_t := 0.0              # Pisadas Relâmpago (velocidade ×1,3, recargas menores)
var feral: Node = null          # Feral (pose da habilidade)
var train: Node = null          # LoboTrain (queda e despertar: folha feral.png)
signal jumped
signal landed


func _ready() -> void:
	set_physics_process(true)       # liga o passo (veja _passos); sem _physics_process o Godot deixaria desligado
	process_priority = -100         # o Jin anda antes de quem o segue no mesmo quadro (sombra, luz, câmera)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(14, 6)  # PLAYER_FOOT_W x PLAYER_FOOT_H
	cs.shape = sh
	add_child(cs)
	for r in 8:
		_walk.append(load("res://assets/jin/walk_%d.webp" % r))
		_run.append(load("res://assets/jin/run_%d.webp" % r))
	_idle_first = load("res://assets/jin/idle_first.webp")
	_jump_tex = load("res://assets/jin/jump.png")
	_cast_idle = load("res://assets/jin/cast_idle.png")
	_cast_walk = load("res://assets/jin/cast_walk.png")
	_spr = Sprite2D.new()
	_spr.centered = false
	_spr.scale = Vector2(SCALE, SCALE)
	_spr.offset = Vector2(-128, -ANCHOR)
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_halo = Sprite2D.new()
	_halo.name = "Halo"
	_halo.centered = false
	_halo.visible = false
	_halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var hm := ShaderMaterial.new()
	hm.shader = load("res://scripts/mon_halo.gdshader")
	_halo.material = hm
	add_child(_halo)   # atrás do Jin, como na v508 (silHalo antes do drawImage)
	add_child(_spr)
	roupa = Roupa.new()
	roupa.jin = _spr
	_spr.add_child(roupa)
	_wet_refl = Node2D.new()
	_wet_refl.name = "WetRefl"
	var wm := ShaderMaterial.new()
	wm.shader = load("res://scripts/wet_row.gdshader")
	_wet_refl.material = wm
	_wet_refl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_wet_refl.visible = false
	_wet_refl.draw.connect(_draw_wet_refl)
	add_child(_wet_refl)
	_cam = Camera2D.new()
	_cam.process_callback = Camera2D.CAMERA2D_PROCESS_IDLE
	_cam.zoom = Vector2(0.7, 0.7)  # zoom 'Médio' da v508
	_cam.limit_left = 0
	_cam.limit_top = 0
	_cam.limit_right = int(map_size.x)
	_cam.limit_bottom = int(map_size.y)
	add_child(_cam)
	_cam.make_current()
	_request_idle(dir)
	_update_sprite()
	_update_halo()


var guia := Vector2.ZERO        # o cenário anda com o Jin (entrar na Torre)
func _input_vector() -> Vector2:
	if guia != Vector2.ZERO:
		return guia
	var v := Vector2.ZERO
	if hud:
		v = hud.stick_vector
	v.x += Input.get_axis("ui_left", "ui_right")
	v.y += Input.get_axis("ui_up", "ui_down")
	var n := v.length()
	if n <= DEAD:
		return Vector2.ZERO
	var mag := minf(1.0, (n - DEAD) / (1.0 - DEAD))
	return v / n * mag


# limites da câmera e do passo: o Bosque ou uma região própria
func poe_area(r) -> void:
	area = r
	_cam.limit_left = 0 if r == null else int(r.position.x) - 100000
	_cam.limit_top = 0 if r == null else -100000
	_cam.limit_right = int(map_size.x) if r == null else int(r.end.x) + 100000
	_cam.limit_bottom = int(map_size.y) if r == null else 100000


func _direction_index(v: Vector2) -> int:
	var angle := atan2(v.x, -v.y)
	var sector := PI / 4.0
	var delta := angle - dir * sector
	delta = atan2(sin(delta), cos(delta))
	if absf(delta) <= sector / 2.0 + 0.14:  # margem para o polegar não alternar direções
		return dir
	return ((int(round(angle / sector)) % 8) + 8) % 8


# O passo do Jin roda no _process, em passos de no máximo 1/60 s (1.2.5). Antes rodava no _physics_process a 60 por
# segundo; quando o celular fazia 40 a 55 quadros, uns quadros tinham 1 passo e outros 2, e a câmera tremia o tempo todo.
# set_physics_process(false) ainda congela o Jin (os testes usam).
const PASSO_MAX := 1.0 / 60.0


func _passos(dt: float) -> void:
	if not is_physics_processing() or dt <= 0.0:
		return
	var n := mini(8, ceili(dt / PASSO_MAX - 0.001))
	var d := minf(dt, PASSO_MAX * 8) / n
	for i in n:
		_passo(d)


func _passo(dt: float) -> void:
	if stagger > 0.0:
		stagger -= dt * (1.25 if Passivas.tem("k4") else 1.0)
	if hurt_flash > 0.0:
		hurt_flash -= dt
	if frio > 0.0:
		frio = maxf(0.0, frio - dt) if not Loot.aquecido() else 0.0
	if frio > 0.0 or _azul > 0.0:
		_azul = move_toward(_azul, 1.0 if frio > 0.0 else 0.0, dt / 0.25)
		if not special:
			modulate = Color.WHITE.lerp(Color(0.58, 0.84, 1.18), _azul)
	if shake > 0.0:
		shake = maxf(0.0, shake - dt)
	var v := _input_vector()
	# update() da v508: sem andar durante cena especial, tontura ou segurando a tocha
	if special or skill != null or dash != null or stagger > 0.0 or torch_hold > 0.0 or conjura != null:
		v = Vector2.ZERO
	running = (hud != null and hud.run_held) or Input.is_key_pressed(KEY_SHIFT)
	var old := global_position
	if hill:   # update(): nível da colina antes e depois do passo; colisão do chão só no nível 0
		hill.level_update()
		hill.collide_level = 0 if hill.level == 0 else 1
	_depenetrate()
	if v.length() > 0.05:
		var nd := _direction_index(v)
		if nd != dir:
			dir = nd
			_request_idle(dir)  # já carrega o parado da direção em que anda
		# update() da v508: 238 correndo, 148 andando, vezes o fator da margem do rio
		var spd := (RUN_SPEED if running else WALK_SPEED) * _na_agua(river.walk_factor(global_position.x, global_position.y) if river else 1.0) * (1.3 if quick_t > 0.0 else 1.0) * (0.55 if frio > 0.0 else 1.0) * (Passivas.current.passo() if Passivas.current else 1.0) * (Loot.current.passo() if Loot.current else 1.0)
		var sv: Vector2 = hill.stair_steer(v) if hill else v
		if mountains:
			sv = mountains.stair_steer(sv)
		_move(sv.x * spd * dt, sv.y * spd * dt)
	if hill:
		hill.level_update()
		hill.collide_level = 1
	if mountains:
		mountains.level_update()
		if area == null:
			# o desvio de 8% da câmera entra depois do limite: soma aqui, senão sobra uma faixa vazia no topo
			_cam.limit_top = int(Mountains.limite_topo(global_position.x) + 0.08 * get_viewport_rect().size.y / _cam.zoom.y)
	# empurrão do golpe (trainUpdate da v508): anda com a colisão do nível em que está e freia 6/s
	if knock != null:
		knock.t -= dt
		if hill:
			hill.collide_level = 0 if hill.level == 0 else 1
		_move(knock.vx * dt, knock.vy * dt)
		if hill:
			hill.collide_level = 1
		knock.vx *= 1.0 - dt * 6.0
		knock.vy *= 1.0 - dt * 6.0
		if knock.t <= 0.0:
			knock = null
	var moved := global_position.distance_to(old)
	moving = moved > 0.025
	# pulo: um toque em PULAR (ou espaço) com o Jin no chão
	jump_cd = maxf(0.0, jump_cd - dt)
	var req: bool = jump_requested or (hud != null and hud.get("jump_requested") == true)
	jump_requested = false
	if hud:
		hud.jump_requested = false
	if req and not special and conjura == null and skill == null and stagger <= 0.0 and jump_z <= 0.0 and jump_v <= 0.0 and jump_cd <= 0.0:
		jump_v = JUMP_VELOCITY * (1.058 if Passivas.tem("a3") else 1.0) * (Passivas.current.el.pulo() if Passivas.current and Passivas.current.el != null else 1.0)
		jump_elapsed = 0.0
		jump_cd = 0.16
		land_t = 0.0
		jumped.emit()
	if jump_v > 0.0 or jump_z > 0.0:
		jump_elapsed += dt
		jump_v -= JUMP_GRAVITY * (0.62 if jump_v < 0.0 and Loot.ef("pulo") > 0.0 else 1.0) * dt
		jump_z += jump_v * dt
		if jump_z <= 0.0:
			jump_z = 0.0
			jump_v = 0.0
			land_t = 0.13
			landed.emit()
	elif land_t > 0.0:
		land_t = maxf(0.0, land_t - dt)
	if moving:
		idle_t = 0.0
		walk_phase = fmod(walk_phase + moved / VSTRIDE, 1.0)
		if running:
			run_phase = fmod(run_phase + moved / GameData.RUN_ST[dir], 1.0)
	else:
		idle_t += dt
		if v.length() <= 0.05:
			walk_phase = 0.0
			run_phase = 0.0


# Passo sobre as Águas: a margem e a água rasa quase não atrasam
static func _na_agua(f: float) -> float:
	if f > 0.0 and f < 1.0 and Loot.ef("agua") > 0.0:
		f = maxf(f, 0.9)
	return lerpf(f, 1.0, 0.8) if f > 0.0 and f < 1.0 and Passivas.tem("a6") else f


# groundCreatureFree da v508: bicho de chão fora da colina e com a colisão do nível do chão
func creature_free(px: float, py: float) -> bool:
	if hill and hill.mask_at(px, py) != 0:
		return false
	var sv := 1
	if hill:
		sv = hill.collide_level
		hill.collide_level = 0
	if mountains:
		mountains.ent_player = false
	var b := _blocked(px, py)
	if hill:
		hill.collide_level = sv
	if mountains:
		mountains.ent_player = true
	return not b


# ---------- depenetratePlayer da v508: com os pés presos em algo, vai para o lugar livre mais perto ----------
var _depen_fail = null

func _can_place(px: float, py: float) -> bool:
	return _feet_within(px, py) and not _blocked(px, py)


func _depenetrate() -> bool:
	var o := global_position
	if not _blocked(o.x, o.y):
		_depen_fail = null
		return false
	var now := float(Time.get_ticks_msec())
	if _depen_fail != null and absf(_depen_fail.x - o.x) < 0.5 and absf(_depen_fail.y - o.y) < 0.5 and now - _depen_fail.z < 500.0:
		return false
	var radius := 0.5
	while radius <= 12.0:
		var best = null
		var bd := INF
		for i in 48:
			var a := i * TAU / 48.0
			var n := o + Vector2(cos(a), sin(a)) * radius
			if _can_place(n.x, n.y):
				var d := n.distance_squared_to(o)
				if d < bd:
					bd = d
					best = n
		if best != null:
			global_position = best
			_depen_fail = null
			return true
		radius += 0.5
	# busca larga (v492)
	var r := 13
	while r <= 240:
		var cnt := 64 if r < 48 else 96
		for i in cnt:
			var a := i * TAU / cnt
			var c := Vector2(cos(a), sin(a))
			var n := o + c * r
			if _can_place(n.x, n.y) and _can_place(n.x + c.x * 6.0, n.y + c.y * 6.0):
				var q := n + c * 2.0
				global_position = q if _can_place(q.x, q.y) else n
				_depen_fail = null
				return true
		r += 1 if r < 48 else 2
	_depen_fail = Vector3(o.x, o.y, now)
	return false


# ---------- movePlayer__ da v508: passos de até 2 px, um eixo de cada vez, desvios de 20/40/60 graus ----------
func _feet_within(px: float, py: float) -> bool:
	if area != null:
		return area.has_point(Vector2(px, py))
	return px - FOOT_W / 2.0 >= 0.0 and px + FOOT_W / 2.0 <= world_size.x and py - FOOT_H >= (Mountains.TOPO if mountains else 0.0) and py <= world_size.y


# ball: a bola de fogo voa por cima do rio e das montanhas (fireBlocked: mtnSkip e sem RIVER_COLLIDER)
func _blocked(px: float, py: float, ball := false) -> bool:
	if torre and torre.blocked_at(px, py):
		return true
	if runes and runes.blocked_at(px, py):
		return true
	if hill and hill.blocked_at(px, py):
		return true
	if not ball and mountains and mountains.blocked_at(px, py):
		return true
	if not ball and river and river.feet_blocked(px, py):
		return true
	if jupiter and jupiter.blocked_at(px, py):
		return true
	if hives and hives.blocked_at(px, py):
		return true
	if not _preso and fruit and fruit.blocked_at(px, py):
		return true
	if not _preso and giant and giant.blocked_at(px, py):
		return true
	for t in trees:
		if absf(py - t.y) > 190.0 or absf(px - t.x) > t.w / 2.0 + 20.0:
			continue
		var fw := FOOT_W
		var fh := FOOT_H
		if not _preso and Raizes.bate_em(t, px, py):
			return true
		if _foot_hits_poly(t.get("_poly", null) if t.has("_poly") else _poly_of(t), px, py, fw, fh):
			return true
	return false


var _preso := false
func _na_raiz(px: float, py: float) -> bool:
	if fruit and fruit.blocked_at(px, py) or giant and giant.blocked_at(px, py):
		return true
	for t in trees:
		if absf(px - float(t.x)) < 260.0 and absf(py - float(t.y)) < 260.0 and Raizes.bate_em(t, px, py):
			return true
	return false


static func _poly_of(t: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in t.poly:
		pts.append(Vector2(p[0], p[1]))
	t["_poly"] = pts
	return pts


static func _foot_hits_poly(poly: PackedVector2Array, px: float, py: float, fw: float, fh: float) -> bool:
	var l := px - fw / 2.0
	var r := px + fw / 2.0
	var t := py - fh
	var b := py
	for q in [Vector2(l, t), Vector2(r, t), Vector2(l, b), Vector2(r, b), Vector2(px, (t + b) / 2.0)]:
		if Geometry2D.is_point_in_polygon(q, poly):
			return true
	var rect := [Vector2(l, t), Vector2(r, t), Vector2(r, b), Vector2(l, b)]
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var c := poly[(i + 1) % n]
		if a.x >= l and a.x <= r and a.y >= t and a.y <= b:
			return true
		for j in 4:
			if Geometry2D.segment_intersects_segment(a, c, rect[j], rect[(j + 1) % 4]) != null:
				return true
	return false


func _move(dx: float, dy: float) -> bool:
	var dist := sqrt(dx * dx + dy * dy)
	if dist < 1e-8:
		return false
	var steps := maxi(1, int(ceil(dist / 2.0)))
	var sx := dx / steps
	var sy := dy / steps
	var slen := sqrt(sx * sx + sy * sy)
	var ang := atan2(dy, dx)
	var moved_any := false
	var p := global_position
	_preso = false
	_preso = _na_raiz(p.x, p.y)       # se já começou dentro de uma raiz (jogo salvo antigo), deixa sair
	for i in steps:
		var moved_step := false
		var f := _na_agua(river.speed_factor(p.x, p.y) if river else 1.0)
		var nx := p.x + sx * f
		if _feet_within(nx, p.y) and not _blocked(nx, p.y):
			p.x = nx
			moved_step = true
		var ny := p.y + sy * f
		if _feet_within(p.x, ny) and not _blocked(p.x, ny):
			p.y = ny
			moved_step = true
		if not moved_step:
			for turn in DETOURS:
				var a := ang + deg_to_rad(turn)
				var tx := p.x + cos(a) * slen
				var ty := p.y + sin(a) * slen
				if _feet_within(tx, ty) and not _blocked(tx, ty):
					p = Vector2(tx, ty)
					moved_step = true
					break
		if moved_step:
			moved_any = true
	global_position = p
	return not moved_any


func _process(_dt: float) -> void:
	_passos(_dt)
	# câmera: o Jin fica a 58% da altura da tela, como na v508
	var vh := get_viewport_rect().size.y / _cam.zoom.y
	_cam.offset = Vector2(0, -0.08 * vh) + cam_extra
	if shake > 0.0:   # trainShakeOffset
		var a := shake * 10.0
		_cam.offset += Vector2((randf() - 0.5) * a, (randf() - 0.5) * a)
	_poll_idle()
	_update_sprite()
	_update_halo()
	_update_wet()


# drawPlayer da v508 com o pé na zona 3 (água rasa): parte de baixo tingida de azul, 8 linhas do pé
# espelhadas logo abaixo (ondulando) e ondinhas enquanto anda
func _update_wet() -> void:
	var p := global_position
	_wet = river != null and river.foot_zone(p.x, p.y) == 3
	var m := _spr.material as ShaderMaterial
	if m:
		m.set_shader_parameter("wet_y", ((roundf(p.y) - WET_LINE_UP) - p.y) / SCALE if _wet else 1e9)
	_wet_refl.visible = _wet
	if _wet:
		_wet_refl.queue_redraw()
		var now := Time.get_ticks_msec() * 0.001
		if moving and ripples and now - _wet_ripple > (0.30 if running else 0.46):
			_wet_ripple = now
			ripples.push(p.x, p.y + 1.0, 256.0 * SCALE * 0.22, 0.85, 1.5)


func _draw_wet_refl() -> void:
	var tex := _spr.texture
	if tex == null:
		return
	var cw := float(tex.get_width()) / _spr.hframes
	var ch := float(tex.get_height()) / _spr.vframes
	var fx := (_spr.frame % _spr.hframes) * cw
	var fyy := (_spr.frame / _spr.hframes) * ch
	var y := global_position.y
	var fy := roundf(y)
	var now := Time.get_ticks_msec() * 0.001
	for k in 8:
		var row_y := fy - 1.0 - k
		var ty := (row_y - y) / SCALE + ANCHOR
		if ty < 0.0:
			break
		var wob := sin(now * 3.1 + k * 0.7) * (1.0 + k * 0.1)
		var dst := Rect2(-128.0 * SCALE + roundf(wob), fy - y + k, cw * SCALE, 1.0)
		_wet_refl.draw_texture_rect_region(tex, dst, Rect2(fx, fyy + ty, cw, 1.0 / SCALE), Color(1, 1, 1, 0.42 * (1.0 - k / 8.0)))


func airborne() -> bool:
	return jump_z > 0.0 or jump_v > 0.0 or land_t > 0.0


func _jump_frame() -> int:
	if land_t > 0.0:
		return 3
	if jump_elapsed < 0.11:
		return 0
	if jump_v < 0.0 and jump_z < 26.0:
		return 2
	return 1


static func _cast_frame(t: float) -> int:
	return 0 if t < 0.10 else (1 if t < 0.28 else (2 if t < 0.46 else 3))


# JIN_HALO da v508: cor do contorno por poder ('magia' para a chama); alfa .9, raio 3 px na tela
const JIN_HALO := {"garras": Color("#ffb14a"), "rugido": Color("#ff7a2a"), "olhar": Color("#ffd36a"), "punhos": Color("#ffa95c"), "pisadas": Color("#9fd8ff"), "magia": Color("#ffa040")}


func _update_halo() -> void:
	if roupa:
		roupa.atualiza()
	var on := (skill != null or cast != null or conjura != null) and _spr.texture != null
	if _halo.visible != on:
		_halo.visible = on
	if not on:
		return
	var tex := _spr.texture
	if _halo.texture != tex or _halo.hframes != _spr.hframes or _halo.vframes != _spr.vframes:
		_halo.frame = 0
		_halo.texture = tex
		_halo.hframes = _spr.hframes
		_halo.vframes = _spr.vframes
	_halo.frame = _spr.frame
	_halo.scale = _spr.scale
	_halo.offset = _spr.offset
	_halo.position = _spr.position
	var mat: ShaderMaterial = _halo.material
	var k: String = str(skill.k) if skill != null else "magia"
	mat.set_shader_parameter("col", conjura.cor if conjura != null else JIN_HALO.get(k, Color("#ffa040")))
	mat.set_shader_parameter("amp", 0.9)
	mat.set_shader_parameter("rad", 3.0 / maxf(0.01, _spr.scale.x))
	var cw := 1.0 / _spr.hframes
	var ch := 1.0 / _spr.vframes
	mat.set_shader_parameter("region", Vector4((_spr.frame % _spr.hframes) * cw, (_spr.frame / _spr.hframes) * ch, cw, ch))


func _update_sprite() -> void:
	_spr.position.y = -roundf(jump_z + voa)
	if ferramenta != null:
		var tf: Texture2D = ferramenta.tex
		_set_frame(tf, 4, int(tf.get_height() / 336.0), ferramenta.f)
		_spr.scale = Vector2(SCALE, SCALE)
		_spr.offset = Vector2(-224, -326)
		return
	var tp = train.pose() if train and special else null
	if tp == null and desmaio:
		tp = desmaio.pose()
	if tp != null:   # cena do despertar (feralCol / feralRoarPose)
		_set_frame(tp.tex, tp.cols, tp.rows, tp.frame)
		if tp.get("jin", false):                   # quadro de 256 do próprio Jin (acordando em pé)
			_spr.scale = Vector2(SCALE, SCALE)
			_spr.offset = Vector2(-128, -ANCHOR)
			return
		_spr.scale = Vector2(SCALE * tp.k, SCALE * tp.k)
		_spr.offset = Vector2(-Feral.CELL / 2.0, -Feral.ANCHOR)
		return
	var fp = feral.pose() if feral and (skill != null or dash != null) else null
	if fp != null:   # feralSkillPose: folha da habilidade, célula de 384 na escala do Jin feral
		_set_frame(fp.tex, 4, 4, fp.frame)
		_spr.scale = Vector2(SCALE * Feral.K, SCALE * Feral.K)
		_spr.offset = Vector2(-Feral.CELL / 2.0, -Feral.ANCHOR)
		return
	if _spr.offset.y != -ANCHOR:
		_spr.scale = Vector2(SCALE, SCALE)
		_spr.offset = Vector2(-128, -ANCHOR)
	var air := airborne()
	if cast != null and not air:
		_set_frame(_cast_walk if moving else _cast_idle, 4, 8, dir * 4 + _cast_frame(cast.t))
		return
	if conjura != null and not air:                # ergue o cajado e segura, como quem acende o Ignis
		_set_frame(_cast_idle, 4, 8, dir * 4 + (0 if conjura.t < 0.07 else (1 if conjura.t < conjura.max - 0.08 else 3)))
		return
	if torch_hold > 0.0 and not air:
		_set_frame(_cast_idle, 4, 8, dir * 4 + 1)
		return
	if air:
		_set_frame(_jump_tex, 4, 8, dir * 4 + _jump_frame())
		return
	if moving and running:
		var n: int = GameData.RUN_N[dir]
		var f := int(floor(run_phase * n)) % n
		# v508: células de 256 em 4 colunas; as folhas de 20 quadros têm 5 linhas e as de 24 têm 6
		_set_frame(_run[dir], 4, int(ceil(n / 4.0)), f)
	elif moving:
		var n: int = GameData.WALK_N[dir]
		var f := int(floor(walk_phase * n)) % n
		_set_frame(_walk[dir], 4, int(ceil(n / 4.0)), f)
	else:
		var tex: Texture2D = _idle_cache.get(dir)
		if tex:
			_set_frame(tex, 12, 10, int(floor(idle_t * IDLE_FPS)) % IDLE_FRAMES)
		else:
			_set_frame(_idle_first, 8, 1, dir)  # 1º quadro enquanto a folha carrega


func _set_frame(tex: Texture2D, cols: int, rows: int, f: int) -> void:
	if _spr.texture != tex or _spr.hframes != cols or _spr.vframes != rows:
		_spr.frame = 0
		_spr.texture = tex
		_spr.hframes = cols
		_spr.vframes = rows
	_spr.frame = f


# ---------- folhas do parado (3072 x 2560 cada): carregadas em segundo plano, só a direção em uso ----------
func _request_idle(r: int) -> void:
	if _idle_cache.has(r) or _idle_loading.has(r):
		return
	var path := "res://assets/jin/idle_%d.webp" % r
	if ResourceLoader.load_threaded_request(path) == OK:
		_idle_loading[r] = path


func _poll_idle() -> void:
	for r in _idle_loading.keys():
		var path: String = _idle_loading[r]
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_idle_cache[r] = ResourceLoader.load_threaded_get(path)
			_idle_order.append(r)
			_idle_loading.erase(r)
			while _idle_order.size() > 3:
				var old: int = _idle_order.pop_front()
				if old != dir:
					_idle_cache.erase(old)
				else:
					_idle_order.append(old)
					break
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_idle_loading.erase(r)
