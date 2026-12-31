extends Node2D
# Tentáculo da Albi: um espinho dela que estica, mergulha na terra, persegue o inimigo por baixo do chão (um montinho que corre) e brota embaixo dele.
# A pele, a terra e as pedrinhas saem do ícone "Tentáculos Maiores".

var dona: Node2D                       # albi.gd
var mon: Monsters
var alvo = null
var de := Vector2.ZERO                 # de onde sai do corpo dela
var q := Vector2.ZERO                  # onde está, embaixo da terra
var lado := 1.0
var cerca := 0.0                      # ângulo em volta do inimigo onde este brota: eles fecham o cerco
var passo := 0.0                      # cada um ondula no seu tempo
var dano := 1.0
var vel := 280.0
var folego := 2.2                      # segundos de perseguição
var vezes := 1                         # quantas vezes brota
var alto := 78.0
var est := "mergulha"                  # mergulha, corre, brota, volta
var a := 0.0
var t := 0.0
var _bateu := false
var _morros: Array = []                # rasto de terra remexida: [ponto, idade, tamanho]
var _chao: Node2D


func _ready() -> void:
	_carrega()
	_chao = Node2D.new()
	_chao.z_index = -9
	_chao.top_level = true
	_chao.draw.connect(_desenha_chao)
	add_child(_chao)
	position = de


func _process(dt: float) -> void:
	t += dt
	a += dt
	for m in _morros:
		m[1] += dt
	_morros = _morros.filter(func(m): return m[1] < 0.9)
	match est:
		"mergulha":
			if a > 0.35:
				_vai("corre")
				_poeira(q, 0.7)
		"corre": _corre(dt)
		"brota":
			if not _bateu and a > 0.17:
				_bateu = true
				_fere()
			if a > 0.86:
				_vai("volta")
		"volta":
			if a > 0.36:
				vezes -= 1
				if vezes > 0 and _procura():
					folego = 1.6
					_vai("corre")
				elif _morros.is_empty():
					queue_free()
					return
	_mexe(dt)
	queue_redraw()
	_chao.queue_redraw()


func _vai(e: String) -> void:
	est = e
	a = 0.0
	_bateu = false


func _vale() -> bool:
	return alvo != null and not alvo.dead and not alvo.get("gone", false) and not alvo.has("aliada")


func _procura() -> bool:
	if _vale():
		return true
	alvo = dona._acha(q)
	return alvo != null


func _corre(dt: float) -> void:
	folego -= dt
	if not _procura():
		_vai("volta")
		vezes = 1
		return
	var rr := float(Monsters.MON_T[alvo.t].r) * 0.55 + 20.0
	var v := Vector2(alvo.x, alvo.y) + Vector2(cos(cerca), sin(cerca) * 0.55) * rr - q
	var anda := v.normalized() * minf(vel * dt, v.length())
	q += anda + v.normalized().orthogonal() * sin(t * 13.0 + lado) * 34.0 * dt * minf(1.0, v.length() / 60.0)      # serpenteia
	position = q
	if _morros.is_empty() or _morros[-1][0].distance_to(q) > 13.0:
		_morros.append([q, 0.0, randf_range(0.85, 1.2)])
		if GameAudio.current and GameAudio.current.gate("albiterra", 2, 0.09, 0.2):
			GameAudio.current.hit(0.09, 0.035 * mon._vol(q.x, q.y), 380, 120, 0.9, "lowpass")
	if v.length() < 9.0 or folego <= 0.0:
		lado = 1.0 if alvo.x >= q.x else -1.0          # tomba para cima dele
		_vai("brota")
		_poeira(q, 1.0)
		if GameAudio.current:
			GameAudio.current.hit(0.16, 0.11 * mon._vol(q.x, q.y), 900, 180, 0.9)
			GameAudio.current.tone(300, 900, 0.12, 0.035 * mon._vol(q.x, q.y), "sine")


func _fere() -> void:
	for x in mon.list.duplicate():
		if x.dead or x.has("surra"):
			continue
		var r := float(Monsters.MON_T[x.t].r)
		if Vector2(x.x - q.x, (x.y - q.y) * 1.3).length() < r * 0.7 + 34.0:
			mon.damage(x, dano, signf(x.x - q.x + 0.01), -0.3, 70.0, "albi")
			if not x.dead:
				mon.atordoa(x, 0.55)                 # preso pelo tentáculo um instante


func _poeira(p: Vector2, f: float) -> void:            # poeira macia, sem quadradinhos
	for k in 5:
		var s := Sprite2D.new()
		s.texture = dona.main.torre._floco
		s.modulate = Color(0.55, 0.42, 0.32, 0.42)
		s.position = p + Vector2(randf_range(-16, 16), randf_range(-2, 6))
		s.scale = Vector2.ONE * 0.8 * f
		mon.ysort.add_child(s)
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "position", s.position + Vector2(randf_range(-20, 20), randf_range(-26, -8)), 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(s, "scale", s.scale * 2.4, 0.55)
		tw.tween_property(s, "modulate:a", 0.0, 0.55)
		tw.chain().tween_callback(s.queue_free)


# ---------------------------------------------------------------- desenho
# a pele é a arte do Samuel endireitada numa tira (tools/arte_albi_efeitos.py); aqui ela dobra em volta de uma espinha de 26 ossos
const N := 26
static var _pele: Texture2D
static var _terra: Texture2D
static var _pedras: Array = []
static var _larg: Array = []
var _comp := 0.0                       # quanto do comprimento já saiu (mola)
var _compv := 0.0
var _enrola := 5.0                     # quanto está enrolado, em radianos (mola)
var _enrolav := 0.0
var _tomba := 0.0                      # inclinação para o lado do alvo (mola)
var _tombav := 0.0


func _carrega() -> void:
	if _pele == null:
		_pele = load("res://assets/albi/ef/tentaculo.png")
		_terra = load("res://assets/albi/ef/terra.png")
		_pedras = [load("res://assets/albi/ef/pedra1.png"), load("res://assets/albi/ef/pedra2.png")]
		_larg = JSON.parse_string(FileAccess.get_file_as_string("res://data/albi_tentaculo.json")).l
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _mola(x: float, v: float, alvo_: float, k: float, c: float, dt: float) -> Vector2:
	for _i in 2:
		v += ((alvo_ - x) * k - v * c) * dt * 0.5
		x += v * dt * 0.5
	return Vector2(x, v)


# sai enrolado, chicoteia por cima do alvo, abraça e volta para a terra se enrolando
func _mexe(dt: float) -> void:
	dt = minf(dt, 0.04)
	var c := 1.0
	var e := 0.0
	var tb := 0.0
	match est:
		"brota":
			if a < 0.10:
				e = 4.6
			elif a < 0.24:                            # o chicote
				e = -1.1
				tb = 0.30
			else:                                     # abraça
				e = 2.7
				tb = 0.12
		"volta":
			c = -0.12
			e = 4.4
		_:
			_comp = 0.0
			_compv = 0.0
			_enrola = 5.0
			_enrolav = 0.0
			_tomba = 0.0
			_tombav = 0.0
			return
	var r := _mola(_comp, _compv, c, 210.0 if est == "brota" else 95.0, 17.0, dt)
	_comp = maxf(0.0, r.x)
	_compv = r.y
	r = _mola(_enrola, _enrolav, e, 150.0, 13.0, dt)
	_enrola = r.x
	_enrolav = r.y
	r = _mola(_tomba, _tombav, tb, 120.0, 11.0, dt)
	_tomba = r.x
	_tombav = r.y


# pts: da base à ponta; u0..u1 = pedaço da pele que aparece
func _tira(pts: PackedVector2Array, lg: float, u0 := 0.0, u1 := 1.0, raiz := false) -> void:
	var n := pts.size()
	for i in range(1, n):
		if pts[i].distance_to(pts[i - 1]) < 0.2 or not pts[i].is_finite():
			return
	var vt := PackedVector2Array()
	var uv := PackedVector2Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	for i in n:
		var g := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized().orthogonal() * lado
		var u := lerpf(u0, u1, float(i) / (n - 1))
		var f := u * (_larg.size() - 1)
		var j := mini(int(f), _larg.size() - 2)
		var w := lg * lerpf(float(_larg[j]), float(_larg[j + 1]), f - j) * 1.16 * (1.12 - 0.52 * u)
		var pe := (1.0 - smoothstep(0.0, 0.16, u)) if raiz else 0.0      # o pé: abre um pouco e termina redondo e ondulado, nunca reto
		var fora := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized() * -1.0
		w *= 1.0 + 0.20 * pe * pe
		for k in 9:
			var x := 1.0 - k / 4.0
			var desce := (0.62 * sqrt(maxf(0.0, 1.0 - x * x)) + 0.07 * sin(x * 8.0 + passo * 2.0) + 0.05 * sin(x * 15.0 - passo)) * w * pe * pe
			vt.append(pts[i] + g * w * x + fora * desce)
			uv.append(Vector2(u, 0.5 - 0.5 * x))
			cs.append(Color(1.0 - 0.38 * pe * pe, 1.0 - 0.42 * pe * pe, 1.0 - 0.44 * pe * pe))      # escurece onde some na terra
		if i > 0:
			var o := (i - 1) * 9
			for k in 8:
				ix.append_array([o + k, o + k + 1, o + k + 10, o + k, o + k + 10, o + k + 9])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ix, vt, cs, uv, PackedInt32Array(), PackedFloat32Array(), _pele.get_rid())


func _draw() -> void:
	if est == "mergulha":                             # sai do corpo num arco e entra na terra, a ponta na frente
		var u := ease(clampf(a / 0.20, 0.0, 1.0), 0.6)
		var some := ease(clampf((a - 0.15) / 0.19, 0.0, 1.0), 1.7)
		var o := de - position + Vector2(0, -20)
		var f := q - position
		var pts := PackedVector2Array()
		var nn := (f - o).orthogonal().normalized()
		for i in N:
			var v := lerpf(some, u, i / float(N - 1))
			pts.append(o.lerp(f, v) + Vector2(0, -50.0 * sin(PI * v)) + nn * 4.0 * sin(v * 9.0 - t * 22.0) * sin(PI * v))
		if u - some > 0.06:
			_tira(pts, 8.5, some, 1.0 if u < 1.0 else 1.0)
	elif est in ["brota", "volta"] and _comp > 0.03:
		var pts := PackedVector2Array()
		var p := Vector2(0, 5)
		var seg := alto * 1.55 * _comp / (N - 1)
		var ang := -PI / 2.0
		for i in N:
			pts.append(p)
			var v := i / float(N - 1)
			ang = -PI / 2.0 + lado * (_tomba * minf(1.0, v * 3.0) + _enrola * pow(v, 2.1) + (0.10 + 0.34 * v) * sin(v * 5.0 - t * 7.5 - passo))      # uma onda sobe pelo corpo
			p += Vector2.from_angle(ang) * seg
		var lg := alto * 0.128 * minf(1.0, 0.55 + 0.45 * _comp)
		_tira(pts, lg, 0.0, 1.0, true)
		var ab := minf(1.0, _comp * 2.5)                # a terra aberta: cascas atrás e, na frente, pedras de tamanhos diferentes mordendo o pé
		for k in 9:
			var u := k / 8.0
			var an := lerpf(PI * 1.02, -PI * 0.02, u)
			var c := Vector2(cos(an) * lg * 1.52, 3.0 + sin(an) * lg * 0.80 + 1.6 * sin(k * 2.7 + passo * 3.0))
			var tx: Texture2D = _pedras[(k + int(passo)) % 2]
			var e: float = lg / 15.0 * (0.62 + 0.34 * absf(sin(k * 1.9 + passo))) * ab
			draw_set_transform(c, k * 1.3 + passo, Vector2(e, e))
			draw_texture(tx, -tx.get_size() / 2.0)
		draw_set_transform_matrix(Transform2D.IDENTITY)


func _desenha_chao() -> void:
	if _pedras.is_empty():
		return
	for i in _morros.size():
		var m: Array = _morros[i]
		var al := 1.0 - smoothstep(0.35, 0.9, m[1])
		var s: float = m[2] * (0.4 + 0.6 * smoothstep(0.0, 0.10, m[1]))
		var pula := 9.0 * sin(PI * clampf(m[1] / 0.24, 0.0, 1.0))      # a pedrinha salta quando ele passa por baixo
		_chao.draw_set_transform(m[0], 0.0, Vector2(1.0, 0.5))
		_chao.draw_circle(Vector2(0, 2), 12.0 * s, Color(0.05, 0.04, 0.07, 0.5 * al))
		for k in 3:
			var d := Vector2([-7.0, 6.0, 0.0][k], [1.0, 3.0, -7.0][k]) * s
			var tx: Texture2D = _pedras[(i + k) % 2]
			_chao.draw_set_transform(m[0] + Vector2(d.x, d.y * 0.5 - pula * [1.0, 0.7, 1.3][k]), (i * 1.7 + k * 2.1) + m[1] * [3.0, -2.0, 1.0][k] * (1.0 if m[1] < 0.24 else 0.0), Vector2.ONE * s * 0.72)
			_chao.draw_texture(tx, -tx.get_size() / 2.0, Color(1, 1, 1, al))
	if est in ["brota", "volta"] and _comp > 0.02:
		var tz := _terra.get_size() * alto / 330.0 * minf(1.0, _comp * 2.5)
		_chao.draw_set_transform(Vector2.ZERO)
		_chao.draw_texture_rect(_terra, Rect2(q.x - tz.x / 2.0, q.y + 6.0 - tz.y * 0.42, tz.x, tz.y), false)
		_chao.draw_set_transform(q, 0.0, Vector2(1.0, 0.48))
		_chao.draw_circle(Vector2(0, 7), alto * 0.20 * minf(1.0, _comp * 2.0), Color(0.03, 0.025, 0.05, 0.85))
	_chao.draw_set_transform_matrix(Transform2D.IDENTITY)
