extends Node2D
# Tentáculo da Albi: um espinho dela que estica, mergulha na terra, persegue o inimigo por baixo do chão (um montinho que corre) e brota embaixo dele.
# Desenhado por código no traço da slime: corpo claro, sombra azulada, contorno arroxeado.

const CLARO := Color(0.93, 0.95, 0.97)
const MEIO := Color(0.78, 0.84, 0.92)
const SOMBRA := Color(0.62, 0.68, 0.84)
const TRACO := Color(0.30, 0.27, 0.58)

var dona: Node2D                       # albi.gd
var mon: Monsters
var alvo = null
var de := Vector2.ZERO                 # de onde sai do corpo dela
var q := Vector2.ZERO                  # onde está, embaixo da terra
var lado := 1.0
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
			if a > 0.34:
				_vai("corre")
				_poeira(q, 0.7)
		"corre": _corre(dt)
		"brota":
			if not _bateu and a > 0.13:
				_bateu = true
				_fere()
			if a > 0.62:
				_vai("volta")
		"volta":
			if a > 0.2:
				vezes -= 1
				if vezes > 0 and _procura():
					folego = 1.6
					_vai("corre")
				elif _morros.is_empty():
					queue_free()
					return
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
	var v := Vector2(alvo.x, alvo.y) - q
	var anda := v.normalized() * minf(vel * dt, v.length())
	q += anda + v.normalized().orthogonal() * sin(t * 13.0 + lado) * 34.0 * dt * minf(1.0, v.length() / 60.0)      # serpenteia
	position = q
	if _morros.is_empty() or _morros[-1][0].distance_to(q) > 13.0:
		_morros.append([q, 0.0, randf_range(0.85, 1.2)])
		if GameAudio.current and GameAudio.current.gate("albiterra", 2, 0.09, 0.2):
			GameAudio.current.hit(0.09, 0.035 * mon._vol(q.x, q.y), 380, 120, 0.9, "lowpass")
	if v.length() < 16.0 or folego <= 0.0:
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
		if Vector2(x.x - q.x, (x.y - q.y) * 1.3).length() < r * 0.6 + 22.0:
			mon.damage(x, dano, signf(x.x - q.x + 0.01), -0.3, 70.0, "albi")
			if not x.dead:
				mon.atordoa(x, 0.55)                 # preso pelo tentáculo um instante


func _poeira(p: Vector2, f: float) -> void:
	if Vfx.current:
		Vfx.current.spawn("bDust", p.x, p.y, 0, {"sc": 0.8 * f, "layer": "sorted"})


# ---------------------------------------------------------------- desenho
func _tubo(pts: PackedVector2Array, lg: float) -> void:
	var n := pts.size()
	for i in range(1, n):                             # pontos colados demais não se desenham
		if pts[i].distance_to(pts[i - 1]) < 0.35 or not pts[i].is_finite():
			return
	var nor := PackedVector2Array()
	for i in n:
		var g := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized().orthogonal()
		if i > 0 and g.dot(nor[i - 1]) < 0.0:
			g = -g
		nor.append(g)
	var luz := 1.0 if nor[0].x < 0.0 else -1.0        # a claridade vem da esquerda
	for k in 4:                                       # contorno, sombra, corpo e brilho
		var cor: Color = [TRACO, SOMBRA, MEIO.lerp(CLARO, 0.6), Color.WHITE][k]
		var vt := PackedVector2Array()
		var cs := PackedColorArray()
		var ix := PackedInt32Array()
		for i in n:
			var u := float(i) / (n - 1)
			var w := lg * (1.0 - 0.86 * pow(u, 1.25))
			var c := pts[i]
			match k:
				0: w += 1.7
				2:
					w *= 0.74
					c += nor[i] * luz * lg * 0.16 * (1.0 - u)
				3:
					w *= 0.20
					c += nor[i] * luz * lg * 0.38 * (1.0 - u)
			for x in [[-w - 0.8, 0.0], [-w, 1.0], [w, 1.0], [w + 0.8, 0.0]]:      # beirada macia: o último trechinho some
				vt.append(c + nor[i] * float(x[0]))
				cs.append(Color(cor, cor.a * float(x[1])))
			if i > 0:
				var o := (i - 1) * 4
				for j in 3:
					ix.append_array([o + j, o + j + 1, o + j + 5, o + j, o + j + 5, o + j + 4])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ix, vt, cs)
	draw_circle(pts[n - 1], lg * 0.14 + 1.4, TRACO)
	draw_circle(pts[n - 1], lg * 0.14 + 0.2, CLARO)


func _draw() -> void:
	if est == "mergulha":                             # sai do corpo num arco e entra na terra
		var u := clampf(a / 0.16, 0.0, 1.0)
		var some := clampf((a - 0.19) / 0.15, 0.0, 1.0)
		var o := de - position + Vector2(0, -20)
		var f := q - position
		var pts := PackedVector2Array()
		for i in 15:
			var v := lerpf(some, u, i / 14.0)
			pts.append(o.lerp(f, v) + Vector2(0, -46.0 * sin(PI * v)))
		if pts[0].distance_to(pts[-1]) > 4.0:
			_tubo(pts, 7.5)
	elif est in ["brota", "volta"]:
		var h := alto
		if est == "brota":
			var u := clampf(a / 0.15, 0.0, 1.0)
			h *= 1.0 + 2.2 * pow(u - 1.0, 3.0) + 1.2 * pow(u - 1.0, 2.0)
		else:
			h *= 1.0 - smoothstep(0.0, 0.18, a)
		if h > 5.0:
			var bate := smoothstep(0.16, 0.34, a) if est == "brota" else 1.0      # depois de furar, enrola a ponta
			var pts := PackedVector2Array()
			for i in 17:
				var v := i / 16.0
				var x := sin(v * 2.4 + t * 7.0) * 5.0 * v * lado + lado * 26.0 * pow(v, 2.2) * bate
				pts.append(Vector2(x, 3.0 - h * v * (1.0 - 0.20 * bate * v)))
			_tubo(pts, 11.0)
		# a terra aberta em volta da base
		for k in 6:
			var an := k * TAU / 6.0 + 0.4
			var c := Vector2(cos(an) * 14.0, sin(an) * 6.0 + 2.0)
			if c.y > 0.0 or h < 8.0:
				draw_circle(c, 4.6, Color(0.10, 0.09, 0.12))
				draw_circle(c + Vector2(-0.5, -0.8), 3.5, Color(0.42, 0.39, 0.42))


func _desenha_chao() -> void:
	for m in _morros:
		var al := 1.0 - smoothstep(0.35, 0.9, m[1])
		var s: float = m[2] * (0.5 + 0.5 * smoothstep(0.0, 0.08, m[1]))
		_chao.draw_set_transform(m[0], 0.0, Vector2(1.0, 0.5))
		_chao.draw_circle(Vector2(0, 2), 12.0 * s, Color(0.05, 0.04, 0.07, 0.55 * al))
		_chao.draw_circle(Vector2.ZERO, 9.0 * s, Color(0.25, 0.23, 0.26, al))
		_chao.draw_circle(Vector2(-1.5, -3.0), 5.6 * s, Color(0.43, 0.40, 0.43, al))
	if est in ["brota", "volta"] and (est == "brota" or a < 0.2):
		_chao.draw_set_transform(q, 0.0, Vector2(1.0, 0.48))
		_chao.draw_circle(Vector2(0, 4), 19.0, Color(0.03, 0.025, 0.05, 0.85))
	_chao.draw_set_transform_matrix(Transform2D.IDENTITY)
