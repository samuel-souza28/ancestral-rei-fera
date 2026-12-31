class_name Leao
extends Node2D
# Ressonância do Leão: com 11 peças lendárias vestidas, um leão ancestral de luz surge atrás do Jin nas habilidades de
# ataque e na magia, e o rugido dele fere e atordoa quem está perto. Também a aura do corpo (ressonância e Anel da Proteção).
# Folha: tools/arte_leao.py -> assets/feral/leao.webp (frente, costas, leste, oeste x 6 quadros).
const LINHA := [1, 2, 2, 2, 0, 3, 3, 3]
const CEL := Vector2(448, 400)
const PE := 392.0
const TAM := 0.66
const MEIO := [0.0, 0.0, -10.0, 10.0]              # o centro do corpo em cada vista
const QUADROS := [0.13, 0.27, 0.43, 0.55, 1.12, 1.45]        # fim de cada quadro
const RUGE := 0.55
const DESCANSO := 5.0
const RAIO := 230.0
const ATAQUES := ["garras", "rugido", "punhos", "pisadas"]

var jin: Node2D
var monsters: Monsters
var fire: FireMagic
var t := 0.0
var fase := -1.0                 # tempo desde que surgiu; -1 = recolhido
var cd := 0.0
var _rugiu := false
var _folha: Texture2D
var _corpo: Sprite2D
var _clarao: Sprite2D
var _aura: Sprite2D
var _onda: Sprite2D
var _u := 1.0
var _onde := Vector2.ZERO
var _tras: Node2D
var _frente: Node2D
var _estr: Node2D
var _sk = null
var _cast = null
var _ouro := 0.0
var _cristal := 0.0
var golpe := 0.0
var _luz: Texture2D
var _luz_c: Texture2D


func _ready() -> void:
	_luz = NightLights._radial(64, [[0.0, Color(1, 0.86, 0.52, 1)], [0.4, Color(1, 0.62, 0.22, 0.44)], [1.0, Color(1, 0.45, 0.12, 0)]])
	_luz_c = NightLights._radial(64, [[0.0, Color(0.8, 0.97, 1, 1)], [0.4, Color(0.35, 0.75, 1, 0.42)], [1.0, Color(0.2, 0.5, 1, 0)]])
	for i in 2:
		var s := Sprite2D.new()
		s.centered = false
		s.hframes = 6
		s.vframes = 4
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.scale = Vector2(TAM, TAM)
		s.offset = Vector2(-CEL.x / 2.0, -PE)
		s.visible = false
		var m := ShaderMaterial.new()
		var sh: Shader = load("res://scripts/leao.gdshader")
		if i == 1:
			sh = Shader.new()
			sh.code = (load("res://scripts/leao.gdshader") as Shader).code.replace("shader_type canvas_item;", "shader_type canvas_item;\nrender_mode blend_add;")
		m.shader = sh
		m.set_shader_parameter("luz", i == 1)
		s.material = m
		if i == 0:
			_corpo = s
			add_child(s)
		else:
			_clarao = s                             # o véu passa na frente: o Jin fica dentro do leão
			jin.add_child(s)
	_onda = Sprite2D.new()                          # a onda do rugido no chão
	_onda.texture = ImageTexture.create_from_image(Image.create_empty(8, 8, false, Image.FORMAT_RGBA8))
	_onda.centered = false
	_onda.offset = Vector2(-4, -4)
	_onda.scale = Vector2(RAIO * 2.35, RAIO * 2.35 * 0.62) / 8.0
	_onda.visible = false
	var om := ShaderMaterial.new()
	om.shader = load("res://scripts/onda_leao.gdshader")
	_onda.material = om
	add_child(_onda)
	move_child(_onda, 0)
	_aura = Sprite2D.new()
	_aura.centered = false
	_aura.region_enabled = true
	_aura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var am := ShaderMaterial.new()
	am.shader = load("res://scripts/aura_corpo.gdshader")
	_aura.material = am
	_aura.visible = false
	add_child(_aura)
	_tras = Node2D.new()
	_tras.draw.connect(_lascas.bind(_tras, false))
	add_child(_tras)
	_frente = Node2D.new()
	_frente.draw.connect(_lascas.bind(_frente, true))
	jin.add_child(_frente)
	_estr = Node2D.new()
	_estr.z_index = 6
	_estr.draw.connect(_estrelas)
	jin.get_parent().get_parent().add_child(_estr)


func ativa() -> bool:
	return Loot.current != null and Loot.current.ressonancia()


func surge() -> void:
	if fase >= 0.0 or cd > 0.0 or not ativa() or _folha == null:
		return
	fase = 0.0
	_rugiu = false
	cd = DESCANSO
	if GameAudio.current:
		GameAudio.current.tone(140, 260, 0.45, 0.05, "sine")


func _process(dt: float) -> void:
	if jin == null:
		return
	dt = minf(dt, 0.1)
	t = fmod(t + dt, 600.0)
	cd = maxf(0.0, cd - dt)
	golpe = maxf(0.0, golpe - dt * 1.8)
	var on := ativa()
	if on and _folha == null:                      # a folha só carrega com a ressonância
		var p := "res://assets/feral/leao.webp"
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_folha = ResourceLoader.load_threaded_get(p)
			_corpo.texture = _folha
			_clarao.texture = _folha
		elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			ResourceLoader.load_threaded_request(p)
	# um ataque começou agora?
	if jin.skill != null and not is_same(jin.skill, _sk) and jin.skill.k in ATAQUES:
		surge()
	if jin.cast != null and not is_same(jin.cast, _cast):
		surge()
	_sk = jin.skill
	_cast = jin.cast
	_anima(dt)
	if _u < 1.0:
		_u = minf(1.0, _u + dt / 0.85)
		_onda.visible = _u < 1.0
		_onda.position = _onde - jin.global_position      # fica no chão onde ele rugiu
		_onda.material.set_shader_parameter("u", _u)
	_posa_aura(dt, on)
	if monsters and (_estr.visible or monsters.time < _tontos_ate):
		_estr.visible = monsters.time < _tontos_ate
		_estr.queue_redraw()


func _anima(dt: float) -> void:
	if fase < 0.0:
		return
	fase += dt
	if jin.special:
		fase = 99.0
	if fase >= QUADROS[5]:
		fase = -1.0
		_corpo.visible = false
		_clarao.visible = false
		return
	var q := 0
	while q < 5 and fase >= QUADROS[q]:
		q += 1
	if not _rugiu and fase >= RUGE:
		_rugiu = true
		_ruge()
	var li: int = LINHA[jin.dir]
	var sobe := 1.0 - pow(1.0 - clampf(fase / 0.45, 0.0, 1.0), 3.0)
	var some := 1.0 - smoothstep(QUADROS[4], QUADROS[5], fase)
	var pleno := smoothstep(RUGE - 0.10, RUGE + 0.05, fase) * (1.0 - smoothstep(0.90, QUADROS[4] + 0.1, fase))
	# o Jin fica no centro do corpo dele, e as patas pisam um pouco à frente
	var base := Vector2(MEIO[li], 20.0 + 10.0 * (1.0 - sobe))
	if pleno > 0.0:
		base += Vector2(sin(t * 61.0), cos(t * 53.0)) * 1.2 * pleno
	var k := TAM * (0.90 + 0.10 * sobe + 0.06 * pleno)
	for s in [_corpo, _clarao]:
		s.visible = true
		s.frame = li * 6 + q
		s.position = base
		s.scale = Vector2(k, k)
		s.material.set_shader_parameter("t", t)
		s.material.set_shader_parameter("forca", pleno)
	_corpo.modulate.a = minf(1.0, fase / 0.18) * some
	_clarao.modulate.a = (0.20 + 0.02 * pleno) * minf(1.0, fase / 0.18) * some


func _ruge() -> void:
	var P := jin.global_position
	var d: Vector2 = FireMagic.FIRE_DIR[jin.dir]
	jin.shake = maxf(jin.shake, 0.42)
	var au := GameAudio.current
	if au:
		if not au.file("roar", 1.0):
			au.tone(120, 52, 1.0, 0.26, "sawtooth")
		au.tone(84, 40, 0.9, 0.16, "sine")
	_u = 0.0
	_onde = P
	_onda.visible = true
	for i in 34:
		var a := randf() * TAU
		fire.parts.append({"x": P.x - d.x * 20.0, "y": P.y, "z": 60.0 + randf() * 70.0, "vx": cos(a) * 190.0, "vy": sin(a) * 110.0, "vz": randf() * 40.0, "life": 0.55 + randf() * 0.3, "age": 0.0, "col": "fire", "r": 1.3 + randf() * 1.4})
	if monsters == null:
		return
	for m in monsters.list.duplicate():
		if m.dead:
			continue
		var q := Vector2(m.x - P.x, (m.y - P.y) * 1.25)
		if q.length() > RAIO + float(Monsters.MON_T[m.t].r):
			continue
		var u := q.normalized() if q.length() > 1.0 else d
		monsters.damage(m, 2.4, u.x, u.y, 210.0, "leao")
		if not m.dead and monsters.atordoa(m, 2.0):
			_tontos_ate = maxf(_tontos_ate, monsters.time + 2.2)


# ---------- tontos: estrelinhas girando sobre a cabeça ----------
var _tontos_ate := -1.0
func _estrelas() -> void:
	if monsters == null:
		return
	for m in monsters.list:
		var r := float(m.get("tonto", 0.0))
		if r <= 0.0 or m.dead:
			continue
		var c := Vector2(m.x, m.y - float(m.z) - float(m.markZ) * 1.35 - 6.0)
		var rx := 15.0 + float(m.markZ) * 0.10
		for i in 4:
			var a := t * 5.2 + i * TAU / 4.0
			var p := c + Vector2(cos(a) * rx, sin(a) * rx * 0.32)
			var f := (0.75 + 0.25 * sin(a)) * minf(1.0, r / 0.3)
			_estr.draw_texture_rect(_luz, Rect2(p - Vector2(7, 7), Vector2(14, 14)), false, Color(1, 1, 1, 0.8 * f))
			var pt := PackedVector2Array()
			for j in 8:
				var b := j * PI / 4.0 + t * 2.0
				pt.append(p + Vector2(cos(b), sin(b)) * (4.2 if j % 2 == 0 else 1.5) * f)
			_estr.draw_colored_polygon(pt, Color(1, 0.95, 0.70, f))


# ---------- aura do corpo ----------
func _posa_aura(dt: float, on: bool) -> void:
	on = on and Loot.aparece("ouro")
	_ouro = move_toward(_ouro, 1.0 if on else 0.0, dt * 1.5)
	var pr: bool = Loot.current != null and Loot.current.veste("anelcristal") and Loot.aparece("cristais")
	_cristal = move_toward(_cristal, 1.0 if pr else 0.0, dt * 1.5)
	var ver := (_ouro > 0.0 or _cristal > 0.0) and jin._spr.texture != null
	_aura.visible = ver
	for n in [_tras, _frente]:
		if n.visible != (_cristal > 0.0):
			n.visible = _cristal > 0.0
		if n.visible:
			n.queue_redraw()
	if not ver:
		return
	var s: Sprite2D = jin._spr
	var ts := s.texture.get_size()
	var c := Vector2(ts.x / s.hframes, ts.y / s.vframes)
	var r := Rect2(Vector2((s.frame % s.hframes) * c.x, (s.frame / s.hframes) * c.y), c)
	_aura.texture = s.texture
	_aura.region_rect = r.grow(24.0)
	_aura.scale = s.scale
	_aura.position = s.position
	_aura.offset = s.offset - Vector2(24, 24)
	var m: ShaderMaterial = _aura.material
	m.set_shader_parameter("reg", Vector4(r.position.x / ts.x, r.position.y / ts.y, r.end.x / ts.x, r.end.y / ts.y))
	m.set_shader_parameter("ouro", _ouro)
	m.set_shader_parameter("cristal", _cristal)
	m.set_shader_parameter("golpe", golpe)
	m.set_shader_parameter("t", t)


# lascas de cristal girando em volta do Jin (Anel da Proteção)
func _lascas(n: Node2D, frente: bool) -> void:
	var y0: float = jin._spr.position.y
	for i in 6:
		var a := t * 0.9 + i * TAU / 6.0
		if (sin(a) > 0.0) != frente:
			continue
		var ab := 1.0 + 0.35 * golpe
		var p := Vector2(cos(a) * 40.0 * ab, y0 - 48.0 + sin(a) * 13.0 + sin(t * 1.7 + i * 2.1) * 9.0)
		var k := (0.80 + 0.20 * sin(a)) * _cristal
		cristal(n, p, 9.0 * k, 3.6 * k, 0.25 * sin(t * 1.3 + i), _cristal * (0.82 + 0.18 * sin(a)), t + i)
	if golpe > 0.0 and frente:
		var g := _luz_c
		n.draw_texture_rect(g, Rect2(-70, y0 - 118, 140, 140), false, Color(1, 1, 1, 0.45 * golpe))


# um cristal de duas pontas, com faces claras e escuras
static func cristal(n: CanvasItem, p: Vector2, alto: float, largo: float, ang: float, a: float, brilho: float) -> void:
	var u := Vector2(sin(ang), -cos(ang))
	var v := Vector2(cos(ang), sin(ang))
	var top := p + u * alto
	var bai := p - u * alto * 0.85
	var esq := p - v * largo + u * alto * 0.15
	var dir_ := p + v * largo + u * alto * 0.15
	var meio := p + v * largo * 0.18 + u * alto * 0.10
	n.draw_colored_polygon(PackedVector2Array([top, meio, esq]), Color(0.86, 0.98, 1, a))
	n.draw_colored_polygon(PackedVector2Array([top, dir_, meio]), Color(0.42, 0.80, 0.96, a))
	n.draw_colored_polygon(PackedVector2Array([esq, meio, bai]), Color(0.50, 0.86, 1, a))
	n.draw_colored_polygon(PackedVector2Array([meio, dir_, bai]), Color(0.16, 0.48, 0.78, a))
	n.draw_polyline(PackedVector2Array([top, dir_, bai, esq, top]), Color(0.80, 0.97, 1, a * 0.75), 0.8, true)
	var l := pow(0.5 + 0.5 * sin(brilho * 2.6), 8.0)
	if l > 0.05:
		n.draw_circle(top.lerp(esq, 0.4), 1.4, Color(1, 1, 1, a * l), true, -1.0, true)


# ---------- luz ----------
func luzes() -> Array:
	var P := global_position
	if fase >= 0.0:
		var v: float = _corpo.modulate.a
		return [[P - Vector2(0, 70), 190.0, 0.78 * v]]
	if _ouro > 0.0:
		return [[P - Vector2(0, 45), 135.0 + 4.0 * sin(t * 2.2), 0.62 * _ouro]]
	return [[P - Vector2(0, 45), 100.0, 0.42 * _cristal]] if _cristal > 0.0 else []


func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	var P := global_position
	var poe := func(tx: Texture2D, r: float, y: float, a: float, tras: bool):
		nl.add_light(tx, Rect2(P.x - r, P.y - y - r, r * 2, r * 2), a * night, tras)
	if _ouro > 0.0:
		poe.call(_luz, 96.0, 48.0, 0.24 * _ouro, true)
	if _cristal > 0.0:
		poe.call(_luz_c, 74.0, 48.0, (0.20 + 0.4 * golpe) * _cristal * (1.0 - 0.6 * _ouro), true)
	if fase >= 0.0:
		poe.call(_luz, 170.0, 90.0, 0.26 * _corpo.modulate.a, true)
