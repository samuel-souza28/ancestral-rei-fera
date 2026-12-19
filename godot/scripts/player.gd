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
var _cam: Camera2D


func _ready() -> void:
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
	# sombra simples sob os pés
	var sh_spr := Sprite2D.new()
	var gt := GradientTexture2D.new()
	gt.width = 64
	gt.height = 64
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(0, 0, 0, 0.42))
	gr.set_color(1, Color(0, 0, 0, 0))
	gt.gradient = gr
	sh_spr.texture = gt
	sh_spr.scale = Vector2(0.9, 0.32)
	sh_spr.position = Vector2(0, 1)
	sh_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(sh_spr)
	_spr = Sprite2D.new()
	_spr.centered = false
	_spr.scale = Vector2(SCALE, SCALE)
	_spr.offset = Vector2(-128, -ANCHOR)
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_spr)
	_cam = Camera2D.new()
	_cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_cam.zoom = Vector2(0.7, 0.7)  # zoom 'Médio' da v508
	_cam.limit_left = 0
	_cam.limit_top = 0
	_cam.limit_right = int(map_size.x)
	_cam.limit_bottom = int(map_size.y)
	add_child(_cam)
	_cam.make_current()
	_request_idle(dir)
	_update_sprite()


func _input_vector() -> Vector2:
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


func _direction_index(v: Vector2) -> int:
	var angle := atan2(v.x, -v.y)
	var sector := PI / 4.0
	var delta := angle - dir * sector
	delta = atan2(sin(delta), cos(delta))
	if absf(delta) <= sector / 2.0 + 0.14:  # margem para o polegar não alternar direções
		return dir
	return ((int(round(angle / sector)) % 8) + 8) % 8


func _physics_process(dt: float) -> void:
	var v := _input_vector()
	running = (hud != null and hud.run_held) or Input.is_key_pressed(KEY_SHIFT)
	var old := global_position
	if v.length() > 0.05:
		var nd := _direction_index(v)
		if nd != dir:
			dir = nd
			_request_idle(dir)  # já carrega o parado da direção em que anda
		var spd := RUN_SPEED if running else WALK_SPEED
		if river:
			spd *= maxf(0.05, river.speed_factor(global_position.x, global_position.y))
		velocity = v * spd
		var before := global_position
		move_and_slide()
		# rio da v508: os pés não entram na água funda (zona <= 2); tenta deslizar num eixo só
		if river and river.feet_blocked(global_position.x, global_position.y):
			var d := global_position - before
			global_position = before
			for step in [Vector2(d.x, 0), Vector2(0, d.y)]:
				if step.length() > 0.001 and not river.feet_blocked(before.x + step.x, before.y + step.y):
					global_position = before + step
					break
	else:
		velocity = Vector2.ZERO
	var moved := global_position.distance_to(old)
	moving = moved > 0.025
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


func _process(_dt: float) -> void:
	# câmera: o Jin fica a 58% da altura da tela, como na v508
	var vh := get_viewport_rect().size.y / _cam.zoom.y
	_cam.offset = Vector2(0, -0.08 * vh)
	_poll_idle()
	_update_sprite()


func _update_sprite() -> void:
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
