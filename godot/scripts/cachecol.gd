class_name Cachecol
extends Node2D
# Labareda do Dragão (o antigo cachecol): as pontas longas: duas faixas de fogo e luz (como o leão da Ressonância), com peso de pano. Cada um é uma corda de pontos com peso; o vento empurra
# mais quando pega o pano de lado (é isso que faz a onda correr até a franja), e correr faz o pano ficar para trás sozinho.
# A volta do pescoço é uma peça comum da Roupa (tools/arte_cachecol.py); daqui sai só o que balança.
const N := 15                          # pontos da simulação
const SUB := 3                         # curva suave: trechos desenhados entre dois pontos
const PASSO := 1.0 / 100.0
const PESO := 300.0
const PONTAS := [
	{"comp": 132.0, "larg": 25.0, "fase": 0.0, "v0": 0.0, "leve": 1.0, "peso": 1.0},
	{"comp": 96.0, "larg": 22.0, "fase": 2.6, "v0": 0.24, "leve": 0.72, "peso": 1.25}]
# o cachecol é vivo: se consome em cinzas quando o Jin cai e volta numa labareda quando ele abre os olhos (Desmaio)
static var vida := 1.0                 # as pontas
static var vida_volta := 1.0           # a volta do pescoço
static var renascendo := false
static var labareda := 0.0
static var calor := 0.0                # acende forte quando derrete um golpe de gelo
var roupa: Roupa
var jin: Sprite2D
var tex: Texture2D
var _p := [PackedVector2Array(), PackedVector2Array()]
var _v := [PackedVector2Array(), PackedVector2Array()]
var _t := 0.0
var _sobra := 0.0
var _anc := Vector2.INF
var _lado := 0.0                       # para que lado o vento leva (muda macio quando o Jin vira)
var _uv := [PackedVector2Array(), PackedVector2Array()]
var _idx := PackedInt32Array()
var _mat: ShaderMaterial
var _chama: Node2D
var _fogo: Sprite2D
var _po: Node2D
var _solto := false
var _pe := 0.0                         # chão
var _grao: Array = []                  # brasas e cinzas
var _conta := 0.0
var _lista := PackedInt32Array()


static func inteiro() -> void:
	vida = 1.0
	vida_volta = 1.0
	renascendo = false
	labareda = 0.0


static func some() -> void:
	vida = 0.0
	vida_volta = 0.0
	renascendo = false
	labareda = 0.0


static func consome(t: float) -> void:
	vida = 1.0 - smoothstep(0.0, 1.30, t)
	vida_volta = 1.0 - smoothstep(0.95, 1.60, t)
	renascendo = false


static func renasce(t: float) -> void:
	vida_volta = smoothstep(0.55, 1.35, t)
	vida = smoothstep(0.95, 2.5, t)
	renascendo = true
	labareda = smoothstep(0.35, 0.80, t) * (1.0 - smoothstep(1.15, 2.1, t))


static func pano(ponta: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/cachecol_fogo.gdshader")
	m.set_shader_parameter("volta_tex", load("res://assets/jin/cachecol_fogo_volta.png"))
	m.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	m.set_shader_parameter("ponta", ponta)
	return m


# as cores do elemento escolhido (elemental.gd); só troca quando muda
static var prova = null                # os testes põem aqui uma cor
static func cores() -> Array:
	if prova != null:
		return prova
	var e = load("res://scripts/elemental.gd").atual
	return e.cachecol() if e != null else []


static func tinge(m: ShaderMaterial, c: Array) -> void:
	if m.has_meta("elem") and m.get_meta("elem") == c:
		return
	m.set_meta("elem", c.duplicate())
	m.set_shader_parameter("elem", 0.0 if c.is_empty() else 1.0)
	if not c.is_empty():
		for k in 2:
			var v := PackedVector3Array()
			for x: Color in c[k]:
				v.append(Vector3(x.r, x.g, x.b))
			m.set_shader_parameter(["eA", "eB"][k], v)
		m.set_shader_parameter("eforca", Vector2(c[2], c[3]))
		m.set_shader_parameter("estilo", Vector2i(c[4], c[5]))


# a cor da luz e das brasas que ele solta
static func luz(ponta := false) -> Color:
	var c := cores()
	return Color(0, 0, 0, 0) if c.is_empty() else (c[1 if ponta else 0][1] as Color)


func _ready() -> void:
	_mat = pano(true)
	material = _mat
	_chama = _no("chama", "cachecol_chama")
	_chama.draw.connect(_draw_chama)
	_fogo = Sprite2D.new()
	_fogo.name = "labareda"
	_fogo.texture = load("res://assets/menu/vivo/ruido.png")
	_fogo.material = _shader("cachecol_labareda")
	_fogo.visible = false
	_fogo.show_behind_parent = true                    # por trás dele: o rosto fica limpo
	jin.add_child.call_deferred(_fogo)
	_po = Node2D.new()
	_po.name = "cinzas"
	_po.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_po.draw.connect(_draw_po)
	add_child(_po)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var m := (N - 1) * SUB + 1
	for i in m:
		var u := i / float(m - 1)
		for k in 2:
			var v: float = lerpf(PONTAS[k].v0, 1.0, u)
			_uv[k].append(Vector2(0.0, v))
			_uv[k].append(Vector2(1.0, v))
		if i < m - 1:
			var a := i * 2
			_idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])


func _shader(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/%s.gdshader" % n)
	m.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	return m


func _no(n: String, sh: String) -> Node2D:
	var x := Node2D.new()
	x.name = n
	x.material = _shader(sh)
	add_child(x)
	return x


# q: [x, y] do nó na folha do Jin, lado para trás (-1 a 1), 1 = o Jin está de costas (o pano passa na frente)
func anda(q, dt: float) -> void:
	if _mat == null:
		return
	_solto = q == null and tex != null and vida < 1.0 and vida > 0.004 and _anc != Vector2.INF and not renascendo      # ele caiu: o pano cai solto enquanto queima
	visible = tex != null and (q != null or _solto or not _grao.is_empty())
	_graos(dt)
	_fogo.visible = labareda > 0.01 and q != null
	calor = maxf(0.0, calor - dt * 1.1)
	self_modulate = Color(1.0 + calor * 0.8, 1.0 + calor * 0.8, 1.0 + calor * 0.8)
	if q == null and not _solto:
		_anc = Vector2.INF
		for k in 2:
			_p[k] = PackedVector2Array()
		queue_redraw()
		_chama.queue_redraw()
		return
	if _solto:
		q = [0.0, 0.0, _lado, 1 if show_behind_parent == false else 0]
	var costas := int(q[3]) == 1
	show_behind_parent = not costas
	var a := jin.to_global(jin.offset + Vector2(q[0], q[1])) if not _solto else Vector2(_anc.x, minf(_anc.y + 46.0 * dt, _pe - 6.0))
	var chao: float = _pe if _solto else roupa.global_position.y + 2.0
	var pl := jin.get_parent()
	if pl and pl is Node2D and not _solto:
		chao = (pl as Node2D).global_position.y + 2.0
	if not _solto:
		chao += 44.0 if costas else -3.0                  # de costas, o chão atrás dele fica mais embaixo na tela
	_pe = chao
	if _anc == Vector2.INF or a.distance_to(_anc) > 90.0 or _p[0].is_empty():
		_lado = signf(float(q[2]) + 0.01)
		for k in 2:
			_p[k] = PackedVector2Array()
			var s: float = PONTAS[k].comp / (N - 1)
			for i in N:
				_p[k].append(a + Vector2(_lado * 0.7 * s * i, 0.7 * s * i))
			_v[k] = _p[k].duplicate()
		_anc = a
		_sobra = 0.0
	_lado = lerpf(_lado, signf(float(q[2]) + 0.01) * (0.55 if costas else 1.0), 1.0 - pow(0.02, dt))
	var de := _anc
	_anc = a
	if not costas:                                   # correndo para a câmera, o pano acompanha a altura do Jin e abre para o lado, em vez de subir por trás da cabeça
		var sy := Vector2(0.0, maxf(0.0, a.y - de.y) * 0.72)
		for k in 2:
			for i in N:
				_p[k][i] += sy
				_v[k][i] += sy
	_sobra = minf(_sobra + dt, 0.07)                 # passos iguais e curtos: o pano se move igual no celular lento e no rápido
	var n := int(_sobra / PASSO)
	for w in n:
		_passo(de.lerp(a, (w + 1.0) / n), chao)
	_sobra -= n * PASSO
	for k in 2:                                      # a raiz fica sempre presa no nó
		_p[k][0] = a + _raiz(k)
	var ce := cores()
	for m in [_mat, _chama.material, _fogo.material]:
		tinge(m, ce)
	_mat.set_shader_parameter("tempo", _t)
	_mat.set_shader_parameter("vida", vida)
	_mat.set_shader_parameter("volta", renascendo)
	_chama.material.set_shader_parameter("t", _t)
	if _fogo.visible:
		var g := 1.0 / maxf(0.01, roupa.global_scale.x)
		_fogo.global_position = jin.to_global(jin.offset + Vector2(128, 96)) - Vector2(0, 15)
		_fogo.scale = Vector2(98.0, 104.0) / _fogo.texture.get_size() * g
		_fogo.material.set_shader_parameter("t", _t)
		_fogo.material.set_shader_parameter("forca", labareda * 0.9)
	queue_redraw()
	_chama.queue_redraw()


func _raiz(k: int) -> Vector2:
	return Vector2(float(k) * 2.4 * signf(_lado), 1.2 * k)


func _vento() -> Vector2:
	var raj := 0.62 + 0.26 * sin(_t * 0.61) + 0.16 * sin(_t * 1.37 + 1.0) + 0.10 * sin(_t * 2.9 + 2.0)      # rajadas: enche, solta e volta
	var w := Vector2(_lado * 158.0 * raj, -14.0 * raj)
	if Dragao.current and Dragao.current.ativo():
		var f := clampf((Dragao.current.jd._forca - 1.0) * 90.0, 0.0, 330.0)
		w += Vector2(signf(_lado) * f * 0.9, f * 0.25)
	return w


func _passo(a: Vector2, chao: float) -> void:
	_t += PASSO
	var h := PASSO
	var vento := _vento()
	for k in 2:
		var c: Dictionary = PONTAS[k]
		var p: PackedVector2Array = _p[k]
		var v: PackedVector2Array = _v[k]
		var s: float = c.comp / (N - 1)
		p[0] = a + _raiz(k)
		for i in range(1, N):
			var u := i / float(N - 1)
			var tg := (p[mini(i + 1, N - 1)] - p[i - 1]).normalized()
			var nm := Vector2(-tg.y, tg.x)
			var vel := (p[i] - v[i]) / h
			# redemoinhos que descem pelo pano, mais fortes perto da franja
			var o := sin(_t * 6.3 - u * 7.5 + c.fase) + 0.45 * sin(_t * 10.7 - u * 12.0 + c.fase * 1.7)
			var ar := vento + nm * o * (24.0 + 92.0 * u) * (0.5 + absf(vento.x) / 200.0)
			var rel := ar - vel
			var ac := nm * rel.dot(nm) * 5.2 * float(c.leve) + rel * 1.25 + Vector2(0.0, PESO * float(c.peso))
			var np := p[i] + (p[i] - v[i]) + ac * h * h
			v[i] = p[i]
			p[i] = np
		for i in range(1, N - 1):                        # o pano dobra macio, sem quina
			p[i] += ((p[i - 1] + p[i + 1]) * 0.5 - p[i]) * 0.05
		for r in 6:                                      # e não estica
			for i in range(1, N):
				var d := p[i] - p[i - 1]
				var e: Vector2 = d * (1.0 - s / maxf(0.001, d.length()))
				if i == 1:
					p[i] -= e
				else:
					p[i] -= e * 0.55
					p[i - 1] += e * 0.45
			p[0] = a + _raiz(k)
		for i in range(1, N):
			if p[i].y > chao:                            # encosta no chão e arrasta
				p[i].y = chao
				v[i] = Vector2(lerpf(v[i].x, p[i].x, 0.12), chao)
		_p[k] = p
		_v[k] = v


func _curva(p: PackedVector2Array, i: int, f: float) -> Vector2:
	return p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, N - 1)], f) if i < N - 1 else p[N - 1]


func _draw() -> void:
	if tex == null or _p[0].size() < N or vida <= 0.004:
		return
	var m := (N - 1) * SUB + 1
	for k in [1, 0]:
		var c: Dictionary = PONTAS[k]
		var p: PackedVector2Array = _p[k]
		var q := PackedVector2Array()
		for i in m:
			q.append(_curva(p, i / SUB, float(i % SUB) / SUB))
		var pts := PackedVector2Array()
		var cs := PackedColorArray()
		for i in m:
			var d := (q[mini(i + 1, m - 1)] - q[maxi(i - 1, 0)]).normalized()
			var u := i / float(m - 1)
			var fs: float = _t * 5.2 - u * 8.0 + c.fase
			var tor := sin(fs) * smoothstep(0.08, 0.5, u)                        # o pano torce: estreita de um lado da onda e abre do outro
			var w: float = c.larg * 0.5 * lerpf(0.30, 1.0, smoothstep(0.0, 0.26, u)) * (0.90 + 0.10 * tor)
			var o := Vector2(-d.y, d.x) * w
			pts.append(to_local(q[i] + o))
			pts.append(to_local(q[i] - o))
			var l := 1.06 + 0.13 * sin(fs + 1.1) * smoothstep(0.05, 0.4, u) - (0.15 if k == 1 else 0.0) - 0.22 * (1.0 - smoothstep(0.0, 0.10, u))
			var b := 0.07 * cos(fs) * smoothstep(0.05, 0.4, u)                    # um lado pega mais luz que o outro
			cs.append(Color(l + b, l + b, l + b))
			cs.append(Color(l - b, l - b, l - b))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, pts, cs, _uv[k], PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


# chamas: duas fitas por ponta, uma de cada lado do pano, sempre puxando para cima
func _draw_chama() -> void:
	if tex == null or _p[0].size() < N or vida <= 0.004:
		return
	var m := (N - 1) * 2 + 1
	if _lista.is_empty():
		for i in m - 1:
			var a := i * 2
			_lista.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	for k in 2:
		var c: Dictionary = PONTAS[k]
		var p: PackedVector2Array = _p[k]
		for lado: float in [1.0, -1.0]:
			var pts := PackedVector2Array()
			var cs := PackedColorArray()
			var uv := PackedVector2Array()
			for i in m:
				var u := i / float(m - 1)
				var o := _curva(p, i / 2, float(i % 2) / 2.0)
				var d := (p[mini(i / 2 + 1, N - 1)] - p[maxi(i / 2 - 1, 0)]).normalized()
				var n := Vector2(-d.y, d.x) * lado
				var h := lerpf(4.0, 19.0, smoothstep(0.10, 1.0, u)) * (0.86 + 0.14 * sin(_t * 5.0 - u * 9.0 + c.fase))
				var f := smoothstep(0.03, 0.30, u) * (0.55 + 0.45 * u) * (1.0 - smoothstep(0.80, 1.0, u))
				if vida < 1.0:                                                     # o fogo se junta onde o pano está sendo consumido (ou renascendo)
					var b := clampf(vida * 1.45 - 0.22, 0.0, 1.0)
					f = lerpf(f, 1.0, exp(-pow((u - b) * 7.0, 2.0))) * smoothstep(b + 0.10, b - 0.02, u) * smoothstep(0.0, 0.08, vida)
				pts.append(to_local(o + n * (c.larg * 0.17)))
				pts.append(to_local(o + n * (c.larg * 0.17 + h * 0.52) + Vector2(0.0, -h * 0.80) - d * h * -0.25))
				uv.append(Vector2(u, 0.0))
				uv.append(Vector2(u, 1.0))
				for j in 2:
					cs.append(Color(k * 0.5 + 0.25 * (lado + 1.0) * 0.5, 0.0, 0.0, f * (0.85 if k == 0 else 0.7)))
			RenderingServer.canvas_item_add_triangle_array(_chama.get_canvas_item(), _lista, pts, cs, uv)


# brasas que se soltam da franja; quando ele se consome, cinzas que sobem devagar
func _graos(dt: float) -> void:
	dt = minf(dt, 0.05)
	if _p[0].size() == N and vida > 0.004:
		var mudando := vida < 0.999
		_conta += dt * ((85.0 if not renascendo else 34.0) if mudando else 7.0)
		while _conta > 1.0:
			_conta -= 1.0
			if _grao.size() > 90:
				break
			var k := randi() % 2
			var u := randf_range(0.55, 1.0)
			if mudando:
				u = clampf(vida * 1.45 - 0.22 + randf_range(-0.10, 0.06), 0.0, 1.0)
			var i := clampi(int(u * (N - 1)), 0, N - 2)
			var cinza := mudando and not renascendo and randf() < 0.62
			_grao.append({"p": _p[k][i].lerp(_p[k][i + 1], randf()) + Vector2(randf_range(-4, 4), randf_range(-3, 3)), "v": Vector2(_lado * randf_range(2, 16), randf_range(-34, -14) * (0.8 if cinza else 1.0)),
				"t": 0.0, "d": randf_range(1.7, 3.0) if cinza else randf_range(0.5, 1.1), "r": randf_range(1.0, 2.3) if cinza else randf_range(0.9, 1.9), "f": randf() * TAU, "c": cinza})
	if _grao.is_empty():
		return
	var ce := cores()
	var agua: bool = not ce.is_empty() and ce[5] == 1 and vida > 0.999
	for g: Dictionary in _grao:
		g.t += dt
		if agua:
			g.v.y += 190.0 * dt                                # gota cai; brasa sobe
		g.p += (g.v + Vector2(sin(g.t * 3.2 + g.f) * 11.0, 0.0)) * dt
	_grao = _grao.filter(func(g): return g.t < g.d)
	_po.queue_redraw()


func _draw_po() -> void:
	var e := 1.0 / maxf(0.01, global_scale.x)
	var ce := cores()
	for g: Dictionary in _grao:
		var u: float = g.t / g.d
		var a := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.45, 1.0, u))
		var p: Vector2 = _po.to_local(g.p)
		if g.c:                                          # cinza: floco escuro que gira e clareia, com um resto de brasa no começo
			var w: float = g.r * e
			var gi: float = g.f + g.t * 2.4
			var x := Vector2(cos(gi), sin(gi)) * w
			var y := Vector2(-x.y, x.x) * (0.35 + 0.35 * absf(sin(g.t * 3.0 + g.f)))
			var co := Color(0.95, 0.42, 0.12).lerp(Color(0.36, 0.33, 0.33), smoothstep(0.05, 0.35, u))
			co.a = a * 0.9
			_po.draw_colored_polygon(PackedVector2Array([p - x - y, p + x - y * 0.6, p + x * 0.8 + y, p - x * 0.7 + y]), co)
		else:
			var es: Array = [] if ce.is_empty() else [ce[5], (ce[1][2] as Color)]
			if not es.is_empty() and es[0] == 2:               # raio: faísca em risco quebrado
				var d: Vector2 = Vector2(cos(g.f), sin(g.f)) * g.r * 2.6 * e
				_po.draw_polyline(PackedVector2Array([p - d, p + Vector2(-d.y, d.x) * 0.45, p - Vector2(-d.y, d.x) * 0.35, p + d]), Color(es[1], a * (0.4 + 0.6 * float(int(g.t * 22.0) % 2))), 0.9 * e, true)
				continue
			if not es.is_empty() and es[0] == 1:               # água: gota
				_po.draw_circle(p, g.r * 0.9 * e, Color(ce[1][1], a * 0.75), true, -1.0, true)
				_po.draw_circle(p - Vector2(0.3, 0.3) * g.r * e, g.r * 0.38 * e, Color(1, 1, 1, a * 0.9), true, -1.0, true)
				continue
			if not es.is_empty() and es[0] == 3:               # vento: um cacho de ar
				_po.draw_arc(p, g.r * 1.9 * e, g.f + g.t * 3.0, g.f + g.t * 3.0 + 3.6, 10, Color(es[1], a * 0.55), 0.7 * e, true)
				continue
			for q in [[g.r * 2.4, 0.42], [g.r, 0.95]]:
				var r: float = q[0] * e
				_po.draw_texture_rect(roupa._cor("cachecol"), Rect2(p.x - r, p.y - r, r * 2, r * 2), false, Color(1.0, 0.86, 0.66, a * q[1]))
