class_name MenuVivo
extends Control
# A cena do menu inicial em camadas: céu na mesma hora do jogo (solar.gd), nuvens, serras e vale com a Torre,
# gramado parado com capim ao vento, o Jin e o Lobo de costas, folhas de âmbar, pássaros de dia e vaga-lumes à noite. Arte: tools/arte_menu.py.

# em px da pintura (1344 x 756): árvores que balançam (x, y, raio x, raio y) e janelas da Torre
const COPAS := [[200, 563, 66, 66], [127, 535, 36, 96], [60, 580, 100, 70], [310, 572, 32, 60], [395, 600, 66, 50], [1090, 665, 74, 74], [880, 680, 55, 43], [1290, 610, 72, 63], [1235, 585, 46, 90], [1150, 590, 38, 65],
	[1190, 685, 90, 80], [960, 650, 80, 60], [1270, 705, 90, 70], [820, 650, 38, 55]]
const JANELAS := [[1109, 258, 5], [1121, 257, 6], [1133, 256, 5], [1109, 277, 5], [1121, 276, 6], [1133, 275, 5], [1108, 299, 5], [1121, 298, 9], [1134, 298, 5]]
# hora da pintura (6 = o sol nasce, 18 = o sol se põe), topo, meio, horizonte, luz sobre a pintura, noite. A escuridão acompanha a de solar.gd:
# começa a cair pouco antes do pôr do sol e fecha 55 minutos depois; de manhã, o contrário.
const HORAS := [
	[0.0, "#060a20", "#101a44", "#263a70", Color(0.36, 0.45, 0.76), 1.0],
	[5.1, "#080d28", "#1a2350", "#3a4880", Color(0.38, 0.46, 0.76), 1.0],
	[5.8, "#24306a", "#80608c", "#f2a884", Color(0.72, 0.62, 0.76), 0.45],
	[6.7, "#4a88cc", "#9fc8e0", "#ffe3b8", Color(1.0, 0.93, 0.84), 0.0],
	[9.5, "#2f7dd2", "#79b9ec", "#d6eef8", Color(1.0, 1.0, 1.0), 0.0],
	[15.3, "#3580d0", "#86bfe8", "#e6eee6", Color(1.0, 0.99, 0.95), 0.0],
	[17.2, "#4270b8", "#c4a99c", "#ffc67e", Color(1.05, 0.87, 0.68), 0.0],
	[17.9, "#2b316f", "#a8537c", "#ff8f50", Color(0.90, 0.63, 0.58), 0.28],
	[18.45, "#0e153c", "#2b2a60", "#6a4a86", Color(0.50, 0.48, 0.74), 0.80],
	[19.0, "#070c26", "#121c48", "#2a3d74", Color(0.36, 0.45, 0.76), 1.0],
	[24.0, "#060a20", "#101a44", "#263a70", Color(0.36, 0.45, 0.76), 1.0]]

var t := 0.0
var hora := 20.0
var solar: Solar                               # o relógio do jogo; enquanto o Bosque não carrega, vale o padrão dele
var fixa := false                              # testes: a hora fica onde o teste puser
var cor := {}
var _ceu: Control
var _nuv: Control
var _terra: TextureRect
var _grama: TextureRect
var _jin: TextureRect
var _lobo: TextureRect
var _sombra: Control
var _capim: Array = []                         # faixas de fios: as de trás, depois as da frente dos dois
var _astros: Control
var _agua: Control
var _copas: Control
var _nevoa: ColorRect
var _filas: Array = []
var _estrelas: Array = []
var _tx := {}
var _ar: Control
var _luzes: Control
var _tn: Array = []
var _folha: Texture2D
var _brilho: Texture2D
var _suave: Texture2D
var _cx := Rect2()                             # caixa da paisagem na tela
var _lista_n: Array = []
var _folhas: Array = []
var _vaga: Array = []
var _graos: Array = []
var _bando := {}
var _rg := RandomNumberGenerator.new()
var _raj := 0.0
var _noite := -1.0
var _sol := Vector2.ZERO
var _lua := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_rg.seed = 11
	hora = hora_do_jogo()
	for i in 4:
		_tn.append(_tex("nuvem_%d" % i))
	_folha = _tex("folha")
	_brilho = Menus._radial(64, Color(1, 0.80, 0.34))
	_suave = Menus._soft(64, Color(1, 1, 1, 1))
	for n in ["ruido", "via", "estrela", "lua", "paisagem", "paisagem_m", "capim_0", "capim_1", "capim_2"]:
		_tx[n] = _tex(n)
	_ceu = _camada(_desenha_ceu)
	_astros = _camada(_desenha_astros)
	_astros.material = _soma()
	_nuv = _camada(_desenha_nuvens)
	_terra = _img("paisagem", "menu_paisagem")
	_agua = _camada(func(): _pedaco(_agua, Rect2(480, 452, 460, 216)))
	_agua.material = _mat("menu_paisagem")
	_agua.material.set_shader_parameter("parte", 1)
	_copas = _camada(_desenha_copas)
	_copas.material = _mat("menu_paisagem")
	_copas.material.set_shader_parameter("parte", 2)
	_nevoa = ColorRect.new()
	_nevoa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nevoa.material = _mat("menu_paisagem")
	_nevoa.material.set_shader_parameter("parte", 3)
	add_child(_nevoa)
	for c in [_terra, _agua, _copas, _nevoa]:
		c.material.set_shader_parameter("mapa", _tx.paisagem_m)
		c.material.set_shader_parameter("ruido", _tx.ruido)
	_grama = _img("gramado", "menu_grama")
	_filas = JSON.parse_string(FileAccess.get_file_as_string("res://data/menu_capim.json"))
	for n in 7:                                  # o capim que fica atrás dos dois
		_capim.append(_faixa(n))
	_sombra = _camada(_desenha_sombra)
	_lobo = _img("lobo", "menu_sentado")
	_lobo.material.set_shader_parameter("tipo", 1)
	_jin = _img("jin", "menu_sentado")
	for n in range(7, _filas.size()):            # e o da frente, por cima das mãos e da cauda
		_capim.append(_faixa(n))
	_ar = _camada(_desenha_ar)
	_luzes = _camada(_desenha_luzes)
	_luzes.material = _soma()
	for i in 105:
		_estrelas.append([_rg.randf(), pow(_rg.randf(), 1.25) * 0.50, _rg.randf_range(2.6, 5.2) if i > 14 else _rg.randf_range(9.0, 15.0), _rg.randf() * TAU, _rg.randf_range(0.8, 3.0), Color(0.78, 0.87, 1.0).lerp(Color(1.0, 0.88, 0.70), _rg.randf())])
	for i in 9:
		_lista_n.append({"i": i % 4, "x": _rg.randf(), "y": _rg.randf_range(0.10, 0.47), "v": 0.0, "e": 0.0, "f": i % 3 == 0})
		var n: Dictionary = _lista_n[i]
		var perto: float = 1.0 - inverse_lerp(0.10, 0.47, n.y)
		n.e = lerpf(0.10, 0.33, perto) * _rg.randf_range(0.85, 1.2)
		n.v = lerpf(0.0022, 0.0062, perto)
	_lista_n.sort_custom(func(a, b): return a.y > b.y)
	for i in 15:
		_folhas.append(_nova_folha(true))
	for i in 26:
		_vaga.append([_rg.randf(), _rg.randf_range(0.60, 0.97), _rg.randf_range(0.02, 0.07), _rg.randf_range(0.10, 0.32), _rg.randf() * TAU, _rg.randf_range(1.6, 4.4), _rg.randf_range(9.0, 21.0)])
	for i in 22:
		_graos.append([_rg.randf(), _rg.randf_range(0.35, 1.0), _rg.randf_range(0.006, 0.018), _rg.randf() * TAU, _rg.randf_range(0.7, 1.7)])
	_novo_bando(true)
	resized.connect(_arruma)
	_arruma()
	avanca(0.0)


func _tex(n: String) -> Texture2D:
	return load("res://assets/menu/vivo/%s.png" % n)


func _mat(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/%s.gdshader" % n)
	return m


func _img(n: String, sh: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = _tex(n)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = _mat(sh)
	add_child(r)
	return r


func _soma() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


# uma faixa de capim: fita que segue o relevo, com a cor do chão nos vértices; quem balança é a ponta (menu_grama.gdshader)
func _faixa(n: int) -> Control:
	var c := _camada(func(): pass)
	c.material = _mat("menu_grama")
	c.material.set_shader_parameter("capim", true)
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	c.draw.connect(_desenha_faixa.bind(c, n))
	return c


func _desenha_faixa(c: Control, n: int) -> void:
	var tx: Texture2D = _tx["capim_%d" % (n % 3)]
	var f: Dictionary = _filas[n]
	var g := Rect2(_grama.position, _grama.size)
	var alt: float = f.alt * g.size.x * 1.12
	var larg: float = alt * tx.get_width() / tx.get_height()
	var vs := PackedVector2Array()
	var us := PackedVector2Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	for q in f.cols:
		var p := g.position + Vector2(q[0], q[1]) * g.size
		var u := p.x / larg + n * 0.37
		var cor_v := Color(q[2], q[3], q[4], q[5])
		vs.append(p - Vector2(0, alt))
		vs.append(p)
		us.append(Vector2(u, 0.0))
		us.append(Vector2(u, 1.0))
		cs.append(cor_v)
		cs.append(cor_v)
		if vs.size() > 2:
			var k := vs.size() - 2
			ix.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), ix, vs, cs, us, PackedInt32Array(), PackedFloat32Array(), tx.get_rid())


func _camada(f: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(f)
	add_child(c)
	return c


# ---------------------------------------------------------------- lugares: a cena não anda; só o que o vento toca se mexe
func _arruma() -> void:
	var w := maxf(size.x, size.y * 1.7778) * 1.02
	var h := w / 1.7778
	_cx = Rect2((size.x - w) / 2.0, (size.y - h) * 0.80, w, h)
	_terra.position = _cx.position
	_terra.size = _cx.size
	_nevoa.position = _cx.position + Vector2(0, _cx.size.y * 0.53)
	_nevoa.size = Vector2(_cx.size.x, _cx.size.y * 0.29)
	var k := size.y / 384.0
	var gw := maxf(size.x * 1.24, 975.0 * k)
	_grama.size = Vector2(gw, gw * _grama.texture.get_height() / _grama.texture.get_width())
	_grama.position = Vector2(-22.0 * k, size.y - _grama.size.y + 7.0 * k)
	var hj := 152.0 * k
	_jin.size = Vector2(hj * _jin.texture.get_width() / _jin.texture.get_height(), hj)
	var hl := 222.0 * k
	_lobo.size = Vector2(hl * _lobo.texture.get_width() / _lobo.texture.get_height(), hl)
	var pe := size.y - 17.0 * k
	var x0 := maxf(size.x * 0.018, size.x / 2.0 - 388.0 * k)
	_jin.position = Vector2(x0, pe - _jin.size.y)
	_lobo.position = Vector2(x0 + 126.0 * k, pe + 6.0 * k - _lobo.size.y)
	for c in _capim:
		c.material.set_shader_parameter("k", k)
		c.queue_redraw()
	for c in [_agua, _sombra]:
		c.queue_redraw()


# ponto da pintura -> tela
func _pt(x: float, y: float) -> Vector2:
	return _cx.position + Vector2(x / 1344.0, y / 756.0) * _cx.size


func _pedaco(c: Control, r: Rect2, cor_v := Color.WHITE) -> void:
	var tx: Texture2D = _tx.paisagem
	var e := tx.get_size() / Vector2(1344, 756)
	c.draw_texture_rect_region(tx, Rect2(_pt(r.position.x, r.position.y), r.size / Vector2(1344, 756) * _cx.size), Rect2(r.position * e, r.size * e), cor_v)


func _desenha_copas() -> void:
	for q in COPAS:
		var r := Rect2(q[0] - q[2], q[1] - q[3], q[2] * 2.0, q[3] * 2.0).intersection(Rect2(1, 1, 1342, 754))
		var v: float = (0.35 + 0.65 * _raj) * (sin(t * 1.5 + q[0] * 0.013) * 0.6 + sin(t * 2.7 + q[0] * 0.05) * 0.4)
		_pedaco(_copas, r, Color(0.5 + 0.5 * v, 0.5 + 0.5 * sin(t * 2.1 + q[0]), 0, 1))


# o degradê da hora em faixas, com a cor nos vértices
func _desenha_ceu() -> void:
	var h := _cx.size.y * 0.62
	var n := 14
	var a := Color.BLACK
	for i in n + 1:
		var y := float(i) / n * 0.62 / 0.56
		var c: Color = (cor.topo as Color).lerp(cor.meio, smoothstep(0.0, 0.62, y)).lerp(cor.horiz, smoothstep(0.45, 1.0, y))
		if i > 0:
			var y0 := _cx.position.y + h * (i - 1) / n
			var y1 := _cx.position.y + h * i / n
			_ceu.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0, y1)]), PackedColorArray([a, a, c, c]))
		a = c


func _desenha_astros() -> void:
	var n: float = cor.noite
	var k := size.y / 384.0
	if n > 0.03:
		_astros.draw_texture_rect(_tx.via, Rect2(_cx.position, Vector2(_cx.size.x, _cx.size.y * 0.62)), false, Color(0.12, 0.16, 0.28, n))
		for e in _estrelas:
			var p := _cx.position + Vector2(e[0], e[1]) * _cx.size
			var a: float = (0.55 + 0.45 * sin(t * e[4] + e[3])) * n * smoothstep(0.52, 0.34, e[1])
			var s: float = e[2] * 2.0 * k
			_astros.draw_texture_rect(_tx.estrela, Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), false, Color(e[5], a))
		var cic := floorf(t / 11.0)               # estrela cadente
		var u := fmod(t, 11.0) / 0.9
		if u < 1.0:
			var a := Vector2(size.x * (0.10 + 0.6 * fposmod(cic * 0.618, 1.0)), size.y * (0.05 + 0.14 * fposmod(cic * 0.37, 1.0)))
			var p := a + Vector2(210, 88) * k * u
			_astros.draw_polyline_colors(PackedVector2Array([p - Vector2(64, 27) * k, p - Vector2(20, 8.4) * k, p]), PackedColorArray([Color(0.8, 0.9, 1, 0), Color(0.8, 0.9, 1, 0.35 * n * sin(u * PI)), Color(1, 1, 1, n * sin(u * PI))]), 1.5 * k, true)
	var dia := 1.0 - n
	if dia > 0.02 and _sol.y < 0.62:
		var p := _cx.position + _sol * _cx.size
		var c: Color = (cor.horiz as Color).lerp(Color(1.0, 0.94, 0.78), 0.55)
		for q in [[150.0, 0.34], [58.0, 0.50]]:
			_astros.draw_texture_rect(_suave, Rect2(p - Vector2(q[0], q[0]) * k, Vector2(q[0], q[0]) * 2.0 * k), false, Color(c, q[1] * dia))
		_astros.draw_circle(p, 15.5 * k, Color(1.0, 0.97, 0.84, dia), true, -1.0, true)
	var nl := smoothstep(0.15, 0.6, n)
	if nl > 0.0 and _lua.y < 0.62:
		var p := _cx.position + _lua * _cx.size
		for q in [[118.0, 0.30], [44.0, 0.42]]:
			_astros.draw_texture_rect(_suave, Rect2(p - Vector2(q[0], q[0]) * k, Vector2(q[0], q[0]) * 2.0 * k), false, Color(0.48, 0.62, 0.95, q[1] * n))


func _hora_cor() -> void:
	for i in HORAS.size() - 1:
		var a: Array = HORAS[i]
		var b: Array = HORAS[i + 1]
		if hora <= b[0]:
			var u := smoothstep(0.0, 1.0, (hora - a[0]) / (b[0] - a[0]))
			cor = {"topo": Color(a[1]).lerp(Color(b[1]), u), "meio": Color(a[2]).lerp(Color(b[2]), u), "horiz": Color(a[3]).lerp(Color(b[3]), u),
				"luz": (a[4] as Color).lerp(b[4], u), "noite": lerpf(a[5], b[5], u)}
			return


# minuto do jogo -> hora da pintura: o nascer cai às 6 e o pôr às 18, qualquer que seja o horário real do dia
func hora_do_jogo() -> float:
	var s := solar
	if s == null:
		s = Solar.new()
	var m := s.current_minute()
	var dia := maxf(60.0, s.sunset - s.sunrise)
	var u := fposmod(m - s.sunrise, 1440.0)
	if solar == null:
		s.free()
	return 6.0 + 12.0 * u / dia if u <= dia else fmod(18.0 + 12.0 * (u - dia) / (1440.0 - dia), 24.0)


func avanca(dt: float) -> void:
	t += dt
	if not fixa:                                 # se a hora do bioma mudar nas Opções, o céu vai até ela em poucos segundos
		var falta := fposmod(hora_do_jogo() - hora + 12.0, 24.0) - 12.0
		hora = fposmod(hora + falta * (1.0 - exp(-dt * 1.6)), 24.0)
	_raj = 0.5 + 0.5 * sin(t * 0.31) * sin(t * 0.17 + 1.0)
	_hora_cor()
	if solar and not fixa:                       # a escuridão é a mesma do Bosque
		var n: float = solar.at_minute(solar.current_minute()).nightness
		_noite = n if _noite < 0.0 else lerpf(_noite, n, 1.0 - exp(-dt * 1.6))
		cor.noite = _noite
	var u := (hora - 6.0) / 12.6                  # o sol vai da esquerda para trás da Torre
	var sol := Vector2(lerpf(0.10, 0.90, u), 0.60 - 0.50 * sin(clampf(u, 0.0, 1.0) * PI) + (0.3 * maxf(0.0, maxf(-u, u - 1.0))))
	var v := fposmod(hora - 18.1, 24.0) / 11.6
	# a lua sobe pelo lado do Jin e do Lobo e fica por ali, sem sumir atrás do logo
	var lua := Vector2(lerpf(0.07, 0.265, v), 0.62 - 0.42 * sin(clampf(v * 1.5, 0.0, 1.0) * PI * 0.5))
	if v > 1.1:                                  # ainda não nasceu: espera atrás das serras
		lua = Vector2(0.07, 0.75)
	var noite: float = cor.noite
	var astro := lua if noite > 0.5 else sol
	_sol = sol
	_lua = lua
	var alvo := {_terra: ["luz", "horiz"], _agua: ["luz", "horiz"], _copas: ["luz", "horiz"], _nevoa: ["horiz"], _grama: ["luz"], _jin: ["luz", "horiz"], _lobo: ["luz", "horiz"]}
	for f in _capim:
		alvo[f] = ["luz"]
	for c in alvo:
		var m: ShaderMaterial = c.material
		m.set_shader_parameter("t", t)
		m.set_shader_parameter("noite", noite)
		for n in alvo[c]:
			var q: Color = cor[n]
			m.set_shader_parameter(n, Vector3(q.r, q.g, q.b))
	_agua.material.set_shader_parameter("astro", astro)
	_nevoa.material.set_shader_parameter("nevoa", 0.34 + 0.42 * exp(-pow((hora - 6.2) / 1.7, 2.0)) + 0.16 * noite)
	for c in [_jin, _lobo]:
		var cx: float = (c.position.x + c.size.x / 2.0 - _cx.position.x) / _cx.size.x
		c.material.set_shader_parameter("lado", clampf((astro.x - cx) * 5.0, -1.0, 1.0))
	for f in _folhas:
		_anda_folha(f, dt)
	_bando.x += _bando.v * dt
	if _bando.x > 1.3 or _bando.x < -0.3:
		_bando.espera -= dt
		if _bando.espera < 0.0:
			_novo_bando()
	for c in [_ceu, _astros, _nuv, _copas, _ar, _luzes]:
		c.queue_redraw()


# ---------------------------------------------------------------- desenho
func _desenha_nuvens() -> void:
	var nl := smoothstep(0.15, 0.6, cor.noite)
	if nl > 0.0 and _lua.y < 0.62:               # a lua fica aqui: as nuvens passam na frente dela
		var e := size.y / 384.0 * 19.0
		_nuv.draw_texture_rect(_tx.lua, Rect2(_cx.position + _lua * _cx.size - Vector2(e, e), Vector2(e, e) * 2.0), false, Color(1, 1, 1, nl))
	var c: Color = Color.WHITE.lerp(cor.horiz, 0.42 if cor.noite < 0.2 else 0.62)
	c = c.lerp(Color(0.27, 0.34, 0.56), cor.noite * 0.86)
	for n in _lista_n:
		var tx: Texture2D = _tn[n.i]
		var w: float = _cx.size.x * n.e
		var s := Vector2(w, w * tx.get_height() / tx.get_width())
		var x: float = fposmod(n.x + t * n.v, 1.0) * (_cx.size.x + w) - w
		var r := Rect2(_cx.position + Vector2(x, n.y * _cx.size.y - s.y * 0.5 + sin(t * 0.2 + n.x * 9.0) * 1.5), s)
		if n.f:
			r = Rect2(r.position + Vector2(r.size.x, 0), Vector2(-r.size.x, r.size.y))
		_nuv.draw_texture_rect(tx, r, false, Color(c, lerpf(0.92, 0.60, cor.noite)))


func _desenha_sombra() -> void:
	for q in [[_jin, 0.80], [_lobo, 0.86]]:
		var j: Control = q[0]
		var m := j.position + Vector2(j.size.x * 0.5, j.size.y * 0.955)
		var e := Vector2(j.size.x * q[1], j.size.y * 0.17)
		_sombra.draw_texture_rect(_suave, Rect2(m - e, e * 2.0), false, Color(0.03, 0.06, 0.05, 0.85))


func _nova_folha(ja := false) -> Dictionary:
	var k := _rg.randf()
	return {"x": _rg.randf_range(-0.1, 1.05) if ja else _rg.randf_range(-0.25, 0.75), "y": _rg.randf_range(-0.1, 1.0) if ja else -0.08, "k": k, "s": lerpf(7.0, 17.0, k * k), "a": _rg.randf() * TAU,
		"g": _rg.randf_range(-1.6, 1.6), "f": _rg.randf() * TAU, "w": _rg.randf_range(1.1, 2.3)}


func _anda_folha(f: Dictionary, dt: float) -> void:
	var vx: float = (0.030 + 0.075 * _raj + 0.03 * sin(t * f.w + f.f)) * lerpf(0.7, 1.5, f.k)
	f.x += vx * dt
	f.y += (0.050 + 0.035 * sin(t * f.w * 1.3 + f.f)) * lerpf(0.7, 1.3, f.k) * dt
	f.a += f.g * dt
	if f.y > 1.08 or f.x > 1.12:
		var n := _nova_folha()
		for q in n:
			f[q] = n[q]


# um toque na paisagem solta um punhado de folhas
func sopra(p: Vector2) -> void:
	for i in 7:
		var f := _nova_folha()
		f.x = p.x / size.x + _rg.randf_range(-0.03, 0.03)
		f.y = p.y / size.y + _rg.randf_range(-0.05, 0.05)
		_folhas.append(f)
	while _folhas.size() > 60:
		_folhas.pop_front()


func _novo_bando(ja := false) -> void:
	var d := 1.0 if _rg.randf() < 0.5 else -1.0
	_bando = {"x": 0.3 if ja else (-0.15 if d > 0.0 else 1.15), "y": _rg.randf_range(0.30, 0.44), "v": d * _rg.randf_range(0.022, 0.034), "espera": _rg.randf_range(3.0, 9.0), "a": []}
	for i in _rg.randi_range(5, 8):
		_bando.a.append([Vector2(-d * 13.0 * ((i + 1) >> 1) + _rg.randf_range(-3, 3), (7.0 if i % 2 else -6.0) * ((i + 1) >> 1) * 0.8 + _rg.randf_range(-2, 2)), _rg.randf() * TAU, _rg.randf_range(0.8, 1.15)])


func _desenha_ar() -> void:
	var k := size.y / 384.0
	var dia: float = 1.0 - cor.noite
	if dia > 0.25:                               # pássaros ao longe
		var cp := Color(0.14, 0.17, 0.24, 0.8 * minf(1.0, (dia - 0.25) * 2.5))
		var o := Vector2(_bando.x * size.x, _bando.y * size.y + 5.0 * sin(t * 0.5))
		for b in _bando.a:
			var p: Vector2 = o + (b[0] as Vector2) * k + Vector2(0, 2.0 * sin(t * 1.1 + b[1]))
			var pl := fmod(t * 0.32 + b[1], 1.0) < 0.30      # plana de vez em quando
			var a: float = 0.35 if pl else sin(t * 8.5 + b[1])
			var e: float = 4.6 * b[2] * k
			_ar.draw_polyline(PackedVector2Array([p + Vector2(-e, -a * e * 0.55), p + Vector2(-e * 0.45, -absf(a) * e * 0.30 - e * 0.10), p, p + Vector2(e * 0.45, -absf(a) * e * 0.30 - e * 0.10), p + Vector2(e, -a * e * 0.55)]), cp, 1.3 * k, true)
	var l: Color = (cor.luz as Color).lerp(Color.WHITE, 0.30 + 0.12 * cor.noite)
	for f in _folhas:
		var p := Vector2(f.x * size.x, f.y * size.y)
		var vira := cos(t * f.w * 1.7 + f.f)
		var s: float = f.s * k
		_ar.draw_set_transform(p, f.a + 0.5 * sin(t * f.w + f.f), Vector2(1.0, 0.22 + 0.78 * absf(vira)))
		var b := 0.86 + 0.26 * vira
		_ar.draw_texture_rect(_folha, Rect2(-s / 2.0, -s * 0.4, s, s * 0.8), false, Color(l.r * b, l.g * b, l.b * b, 0.96))
	_ar.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _desenha_luzes() -> void:
	var k := size.y / 384.0
	var n: float = smoothstep(0.35, 0.95, cor.noite)
	var lz: float = smoothstep(0.12, 0.75, cor.noite)
	if lz > 0.0:                                 # janelas, cúpula e o clarão da Torre
		var e: float = _cx.size.x / 1344.0
		for q in JANELAS + [[1121, 236, 24]]:
			var cup: bool = q[2] > 20
			var s: float = q[2] * (0.9 if cup else 1.25) * e
			_luzes.draw_texture_rect(_suave, Rect2(_pt(q[0], q[1]) - Vector2(s, s * (0.75 if cup else 1.0)), Vector2(s, s * (0.75 if cup else 1.0)) * 2.0), false, Color(1.0, 0.66, 0.26, lz * (0.42 if cup else 1.0) * (0.86 + 0.14 * sin(t * 5.3 + q[1]) * sin(t * 3.1 + q[0]))))
		var g := 92.0 * e
		_luzes.draw_texture_rect(_suave, Rect2(_pt(1121, 275) - Vector2(g, g), Vector2(g, g) * 2.0), false, Color(1.0, 0.55, 0.20, 0.20 * lz))
	if n > 0.0:
		for v in _vaga:
			var x: float = v[0] + v[2] * (0.7 * sin(t * v[3] + v[4]) + 0.3 * sin(t * v[3] * 2.3 + v[4] * 2.0))
			var y: float = v[1] + v[2] * 0.8 * sin(t * v[3] * 1.7 + v[4] * 3.0)
			var b := pow(maxf(0.0, sin(t / v[5] * TAU * 0.5 + v[4])), 4.0)
			var s: float = v[6] * (0.7 + 0.5 * b) * k
			var p := Vector2(x * size.x, y * size.y)
			_luzes.draw_texture_rect(_brilho, Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), false, Color(1, 1, 1, b * n))
			_luzes.draw_circle(p, 0.9 * k, Color(1.0, 0.90, 0.48, b * n * 0.8), true, -1.0, true)
	var g: float = (1.0 - cor.noite) * 0.75
	if g > 0.02:                                 # pólen na luz do dia
		for q in _graos:
			var x: float = fposmod(q[0] + t * q[2], 1.0)
			var y: float = q[1] + 0.03 * sin(t * 0.6 + q[3]) - 0.02 * sin(t * 0.23 + q[3])
			var e: float = q[4] * 2.4 * k
			_luzes.draw_texture_rect(_suave, Rect2(x * size.x - e, y * size.y - e, e * 2.0, e * 2.0), false, Color(1.0, 0.88, 0.55, g * (0.15 + 0.6 * pow(0.5 + 0.5 * sin(t * 1.3 + q[3] * 3.0), 2.0))))
