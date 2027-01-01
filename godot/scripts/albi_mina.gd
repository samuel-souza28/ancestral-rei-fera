extends RefCounted
# A Albi colhendo um minério (pedido do Samuel, 1/1: "capricha na animação, bem fluido"). Nada de quadros prontos: o corpo vira gosma de verdade
# (albi_gel.gdshader) e cada medida anda por molas. Passos: mira e se agacha; salta; cai em cima e escorre pelos lados; mastiga enquanto o
# minério se desfaz (minerio.gdshader) e ela pega a cor dele; junta-se de novo, gordinha; e cospe os pedaços para o Jin.
const Min := preload("res://scripts/minerios.gd")
const QUAD := Vector2(210.0, 200.0)
const TEMPO := {"mira": 0.46, "salto": 0.44, "escorre": 0.72, "mastiga": 2.10, "junta": 0.62, "cospe": 1.00}
const CORPO := Vector2(19.0, 41.0)            # o corpo dela: meia largura e altura
var dona                                      # albi.gd
var m = null                                  # o minério
var passo := ""
var pt := 0.0
var _gel: Sprite2D
var _mt: ShaderMaterial
var _de := Vector2.ZERO
var _ms = null                                # minerios.gd
# molas: valor e velocidade
var _a := 0.0
var _av := 0.0
var _h := 0.0
var _hv := 0.0
var _gx := Vector2.ZERO
var _gv := Vector2.ZERO
var _cor := Color.WHITE
var _mordida := 0
var _bolha := 0.0
var _saem := 0
var gordo := 0.0                              # depois de comer fica cheinha, e vai murchando
var tinta := 0.0                              # e com a cor do que comeu
var _tenta := 0


func _init(d) -> void:
	dona = d


func ocupada() -> bool:
	return m != null


# o Jin pediu: "come esse!"
func vai(ms, x: Dictionary) -> bool:
	if m != null or not x.vivo or not dona.tem or not dona.visible or dona.estado in ["some", "brota", "controla"]:
		return false
	_ms = ms
	m = x
	x.vivo = false
	_cor = Min.LISTA[x.k][2]
	_tenta = 0
	passo = ""
	dona.fala("", ["olhos", "uau"], 1.0)
	dona._estv += 3.0
	return true


func larga() -> void:                         # mudou de sala ou algo a chamou: o minério fica como estava
	if m != null and is_instance_valid(m.no):
		m.vivo = true
		m.spr.material.set_shader_parameter("k", 0.0)
		m.spr.position = Vector2.ZERO
	m = null
	passo = ""
	if _gel:
		_gel.visible = false
	dona._spr.visible = true


func _muda(p: String) -> void:
	passo = p
	pt = 0.0


func _som(a: float, b: float, d: float, v: float) -> void:
	dona._som(a, b, d, v)


func _baque(d: float, v: float, f0: float, f1: float) -> void:
	if GameAudio.current:
		GameAudio.current.hit(d, v, f0, f1, 1.1, "lowpass")


func _cria() -> void:
	if _gel != null and is_instance_valid(_gel):
		return
	_gel = Sprite2D.new()
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	_gel.texture = ImageTexture.create_from_image(im)
	_gel.scale = QUAD / 4.0
	_gel.offset = Vector2(0, -0.36 * 4.0)               # a origem da conta fica no chão
	_mt = ShaderMaterial.new()
	_mt.shader = load("res://scripts/albi_gel.gdshader")
	_mt.set_shader_parameter("quad", QUAD)
	_gel.material = _mt
	_gel.visible = false
	dona.mon.ysort.add_child(_gel)


func _mola(v: float, vel: float, quer: float, k: float, am: float, dt: float) -> Array:
	for i in 2:
		vel += ((quer - v) * k - vel * am) * dt * 0.5
		v += vel * dt * 0.5
	return [v, vel]


# devolve verdadeiro enquanto ela está ocupada com o minério
func anda(dt: float) -> bool:
	gordo = move_toward(gordo, 0.0, dt * 0.16) if m == null else gordo
	tinta = move_toward(tinta, 0.0, dt * 0.22) if m == null else tinta
	if m == null:
		return false
	if not passo in ["junta", "cospe"] and (not is_instance_valid(m.no) or not _ms.L.has(m)):
		larga()
		return false
	dt = minf(dt, 0.05)
	pt += dt
	if passo == "":                                          # chega perto aos pulinhos
		var v: Vector2 = m.p - dona.p
		if v.length() > 190.0 and _tenta < 14:
			if dona.estado != "pula":
				_tenta += 1
				dona._de = dona.p
				dona._ate = dona.p + v.limit_length(104.0)
				dona._dura = 0.26
				dona._olha(v)
				dona._troca("pula")
			return false                                    # quem mexe o pulo é a própria Albi
		if dona.estado == "pula":
			return false
		_cria()
		dona._troca("mina")
		_muda("mira")
		_som(420, 760, 0.16, 0.04)
	var tp: float = TEMPO[passo]
	var u := clampf(pt / tp, 0.0, 1.0)
	match passo:
		"mira":                                              # encolhe como mola, tremendo de vontade
			dona._olha(m.p - dona.p)
			dona._est = lerpf(dona._est, -0.30 * smoothstep(0.0, 0.75, u) + 0.018 * sin(pt * 52.0) * u, 1.0 - exp(-dt * 22.0))
			if u >= 1.0:
				_de = dona.p
				dona._estv = 9.0
				_som(380, 1250, 0.26, 0.06)
				_muda("salto")
		"salto":
			var e := u * u * (3.0 - 2.0 * u)
			dona.p = _de.lerp(m.p + Vector2(0, 2), e)
			var alto: float = m.alto
			dona.z = alto * 0.72 * smoothstep(0.25, 1.0, u) + (58.0 + alto * 0.5) * sin(PI * minf(1.0, u * 1.02))
			dona._est = lerpf(dona._est, 0.26 if u < 0.72 else -0.10, 1.0 - exp(-dt * 16.0))
			if u >= 1.0:
				_comeca()
		"escorre":
			_formas(dt, float(m.larg) * 0.60, float(m.alto) + 13.0, 150.0, 11.0)
			var c := 0.16 + 0.84 * (1.0 - pow(1.0 - u, 1.9))
			_mt.set_shader_parameter("cobre", c)
			_mt.set_shader_parameter("denso", 0.55 * (1.0 - smoothstep(0.15, 0.8, u)))
			_boia(Vector2(0, float(m.alto) * (0.95 - 0.42 * u)), dt)
			if _mordida == 0 and u > 0.62:                  # a beirada bate no chão
				_mordida = 1
				_hv -= 95.0
				_av += 70.0
				_respingos(9)
				_baque(0.16, 0.10, 320.0, 110.0)
				_som(300, 120, 0.16, 0.05)
			if u >= 1.0:
				_mordida = 0
				_muda("mastiga")
		"mastiga":
			var k := fmod(pt, 0.50) / 0.50                     # morde, solta, morde...
			var ap := sin(PI * smoothstep(0.0, 0.62, k)) if k < 0.62 else 0.0
			var some := smoothstep(0.08, 0.96, u)
			var la: float = lerpf(float(m.larg) * 0.60, CORPO.x * 1.75, some * some)
			var al: float = lerpf(float(m.alto) + 13.0, CORPO.y * 1.28, some)
			_formas(dt, la * (1.0 + 0.13 * ap), al * (1.0 - 0.17 * ap), 230.0, 10.0)
			_mt.set_shader_parameter("tremor", 0.30 * ap)
			_mt.set_shader_parameter("ferve", smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.88, 1.0, u)))
			_mt.set_shader_parameter("denso", 0.72 * smoothstep(0.45, 1.0, u))
			tinta = 0.62 * smoothstep(0.10, 0.85, u)
			m.spr.material.set_shader_parameter("k", smoothstep(0.02, 0.92, u))
			m.spr.position = Vector2(1.6 * sin(pt * 21.0) * ap, 2.0 * ap - 5.0 * some)      # sacode lá dentro
			_boia(Vector2(sin(pt * 2.6) * la * 0.42, al * (0.50 + 0.10 * sin(pt * 3.7))), dt)
			var n := int(pt / 0.50)
			if n != _mordida and u < 0.97:
				_mordida = n
				_baque(0.11, 0.13, 900.0 - 110.0 * n, 260.0)              # croc
				_som(210 + 30 * n, 130, 0.10, 0.05)
				_respingos(3)
			_bolha -= dt
			if _bolha <= 0.0:
				_bolha = randf_range(0.09, 0.22)
				_som(randf_range(700, 1300), randf_range(1400, 2100), 0.05, 0.014)
			if u >= 1.0:
				_ms.some(m)
				_som(900, 380, 0.22, 0.04)
				_muda("junta")
		"junta":                                             # o que estava espalhado sobe e vira gota outra vez
			var e := smoothstep(0.0, 1.0, u)
			_formas(dt, lerpf(CORPO.x * 1.75, CORPO.x * 1.14, e), lerpf(CORPO.y * 1.28, CORPO.y * 1.12, e), 210.0, 9.0)
			_mt.set_shader_parameter("forma", smoothstep(0.0, 0.55, u))
			_mt.set_shader_parameter("denso", 0.72 + 0.28 * e)
			_mt.set_shader_parameter("ferve", 0.0)
			_mt.set_shader_parameter("tremor", 0.0)
			_boia(Vector2(0, CORPO.y * 0.42), dt)
			gordo = 0.55 * e
			if u > 0.56:                                     # troca macia da gosma para o desenho dela
				var x := (u - 0.56) / 0.44
				dona._spr.visible = true
				dona._ant.modulate.a = 0.0
				dona._spr.self_modulate.a = smoothstep(0.0, 0.55, x)
				_gel.modulate.a = 1.0 - smoothstep(0.30, 0.80, x)
			if u >= 1.0:
				_gel.visible = false
				dona._spr.self_modulate.a = 1.0
				_saem = randi_range(Min.LISTA[m.k][4][0], Min.LISTA[m.k][4][1])
				_mordida = 0
				_muda("cospe")
		"cospe":
			if u < 0.34:                                      # enche as bochechas
				dona._est = lerpf(dona._est, -0.24 + 0.02 * sin(pt * 48.0), 1.0 - exp(-dt * 16.0))
				gordo = lerpf(gordo, 1.25, 1.0 - exp(-dt * 9.0))
			elif _mordida == 0:
				_mordida = 1
				dona._estv = 11.0
				gordo = 0.85
				_som(190, 70, 0.34, 0.09)                     # o arroto
				_baque(0.20, 0.07, 240.0, 90.0)
				dona.fala("", [["lingua"], ["feliz", "estrela"], ["amor"], ["riso"]].pick_random(), 1.6)
				_respingos(6)
				for i in _saem:
					_pedaco(m.k, i, i == _saem - 1)
			if u >= 1.0:
				m = null
				passo = ""
				dona.z = 0.0
				dona._troca("segue")
				return true
	if _gel.visible:
		_gel.position = m.p + Vector2(0, 3)
		_mt.set_shader_parameter("t", dona.t)
		_mt.set_shader_parameter("a", _a)
		_mt.set_shader_parameter("h", _h)
		_mt.set_shader_parameter("gema", _gx)
		_mt.set_shader_parameter("tinta", tinta)
		_mt.set_shader_parameter("onda", clampf(0.7 + absf(_hv) * 0.012, 0.7, 2.2))
	return true


func _comeca() -> void:
	dona.p = m.p + Vector2(0, 2)
	dona.z = 0.0
	dona._pp = dona.p
	dona._spr.visible = false
	dona._ant.visible = false
	_a = CORPO.x * 1.55
	_av = 150.0
	_h = float(m.alto) + CORPO.y * 0.75
	_hv = -190.0
	_gx = Vector2(0, _h * 0.80)
	_gv = Vector2(0, -60)
	_mordida = 0
	tinta = 0.0
	for q in [["cobre", 0.16], ["forma", 0.0], ["denso", 0.55], ["ferve", 0.0], ["tremor", 0.0], ["tinta", 0.0]]:
		_mt.set_shader_parameter(q[0], q[1])
	_mt.set_shader_parameter("cor", Vector3(_cor.r, _cor.g, _cor.b))
	_gel.modulate.a = 1.0
	_gel.visible = true
	m.spr.material.set_shader_parameter("brilho", 0.0)
	_baque(0.14, 0.13, 420.0, 130.0)
	_som(520, 210, 0.18, 0.06)
	_respingos(5)
	_muda("escorre")


func _formas(dt: float, a: float, h: float, k: float, am: float) -> void:
	var r := _mola(_a, _av, a, k, am, dt)
	_a = r[0]
	_av = r[1]
	r = _mola(_h, _hv, h, k, am, dt)
	_h = r[0]
	_hv = r[1]


func _boia(q: Vector2, dt: float) -> void:            # a gema vai atrás, com atraso
	_gv += ((q - _gx) * 46.0 - _gv * 7.0) * dt
	_gx += _gv * dt


func _respingos(n: int) -> void:
	for k in n:
		var s := Sprite2D.new()
		s.texture = dona._somb.texture
		var c := Color(6.0, 6.2, 7.0).lerp(Color(_cor.r * 7.0, _cor.g * 7.0, _cor.b * 7.0), tinta)
		s.modulate = Color(c, 0.9)
		s.scale = Vector2.ONE * randf_range(0.05, 0.13)
		var a := randf_range(-1.0, 1.0)
		var de: Vector2 = dona.p + Vector2(a * maxf(_a, 18.0) * 0.9, randf_range(-3, 7))
		var ate: Vector2 = de + Vector2(a * randf_range(12, 34), randf_range(-2, 9))
		var alto := randf_range(10.0, 30.0)
		s.position = de
		dona.mon.ysort.add_child(s)
		var tw := s.create_tween()
		tw.tween_method(func(u: float): s.position = de.lerp(ate, u) + Vector2(0, -alto * 4.0 * u * (1.0 - u)), 0.0, 1.0, randf_range(0.28, 0.46))
		tw.tween_property(s, "scale", s.scale * Vector2(1.7, 0.4), 0.10)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 0.16)
		tw.tween_callback(s.queue_free)


# o pedaço sai dela num arco, quica uma vez e voa para o Jin
func _pedaco(k: String, i: int, ultimo: bool) -> void:
	var s := Sprite2D.new()
	s.texture = Min.icone(k)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var e := 24.0 / s.texture.get_width()
	s.scale = Vector2.ONE * e * 0.3
	s.z_index = 3
	dona.mon.ysort.add_child(s)
	var de: Vector2 = dona.p
	var lado := (float(i) - (_saem - 1) / 2.0) * 34.0 + randf_range(-6, 6)
	var ate: Vector2 = de + Vector2(lado, randf_range(10, 26))
	var jin = dona.jin
	var n := _saem
	var tw := s.create_tween()
	tw.tween_interval(0.05 * i)
	tw.tween_method(func(u: float):
		s.position = de.lerp(ate, u) + Vector2(0, -26.0 * (1.0 - u) - 62.0 * 4.0 * u * (1.0 - u))
		s.rotation = lado * 0.05 * u, 0.0, 1.0, 0.46)
	tw.parallel().tween_property(s, "scale", Vector2.ONE * e, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(u: float): s.position = ate + Vector2(lado * 0.2 * u, -14.0 * 4.0 * u * (1.0 - u)), 0.0, 1.0, 0.22)
	tw.tween_interval(0.10 + 0.07 * i)
	var ult := [Vector2.ZERO]
	tw.tween_callback(func(): ult[0] = s.position)
	tw.tween_method(func(u: float):
		if is_instance_valid(jin):
			s.position = (ult[0] as Vector2).lerp(jin.global_position + Vector2(0, -52), u * u) + Vector2(0, -24.0 * sin(u * PI))
			s.scale = Vector2.ONE * e * (1.0 - 0.45 * u), 0.0, 1.0, 0.32)
	tw.tween_callback(func():
		Min.soma(k, 1)
		dona._som(980 + 130 * i, 1560 + 130 * i, 0.10, 0.035)
		if ultimo and Loot.current and Loot.current.floats and is_instance_valid(jin):
			Loot.current.floats.lvl_float("+%d %s" % [n, Min.LISTA[k][0]], (Min.LISTA[k][2] as Color).lightened(0.25), jin.global_position.x, jin.global_position.y, false)
		s.queue_free())
