class_name ArvoreUi
extends Control
# A árvore das 50 passivas em tela cheia: arrastar, pinça para aproximar, tocar numa esfera para ver o que faz e aprender.
# O Jin no centro, quatro ramos nos cantos, as pontes entre eles e o Sangue Feral em volta do Jin. Regras: passivas.gd.

const RAIO := 33.0
const AMBAR := Color("#f2b145")
const TINTA := Color("#f6ead0")
const CAMINHO := [Vector2(176, 66), Vector2(232, 136), Vector2(172, 206), Vector2(258, 256), Vector2(344, 206), Vector2(362, 114), Vector2(450, 80), Vector2(526, 138), Vector2(500, 228), Vector2(634, 226)]
const LADO := {"m": Vector2(-1, -1), "a": Vector2(1, -1), "f": Vector2(-1, 1), "k": Vector2(1, 1)}
const MOLDURAS := ["m10", "f10", "a10", "k10", "s4"]   # na ordem das células de molduras.png
const POS := {"s1": Vector2(-94, -22), "s2": Vector2(0, -90), "s3": Vector2(94, -22), "s4": Vector2(0, 134),
	"pmk": Vector2(0, -172), "pfa": Vector2(-64, 240), "pma": Vector2(0, -254), "pfk": Vector2(64, 284), "pmf": Vector2(-292, 0), "pak": Vector2(292, 0)}

var pas: Passivas
var player: Node2D
var t := 0.0
var sel := ""
var cam := Vector2.ZERO
var z := 0.55
var _alvo_cam = null
var _alvo_z := 0.55
var _pos := {}
var _tex: Texture2D
var _rosto: Texture2D
var _branco: Texture2D
var _molduras := {}                         # id da maestria: Sprite2D com moldura.gdshader
var _forca := {}                            # id: quanto a moldura está acordada (0 a 1)
var _pinta: Texture2D
var _fundo: Control
var _lacos: Control
var _cinza: Control
var _vivas: Control
var _barra: Control
var _painel: PanelContainer
var _p_icone: Control
var _p_nome: Label
var _p_ramo: Label
var _p_efeito: Label
var _p_estado: Label
var _b_aprender: Button
var _b_devolver: Button
var _brilhos := {}                            # id: instante em que foi aprendida
var _certeza := 0.0
var _toques := {}
var _ini := Vector2.ZERO
var _cam_ini := Vector2.ZERO
var _moveu := 0.0
var _pinca_d := 0.0
var _pinca_z := 1.0
var _estrelas: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	theme = Theme.new()
	theme.default_font = load("res://assets/menu/gaia.woff2")
	_tex = load("res://assets/hud/passivas.png")
	_rosto = load("res://assets/hud/jin_medalhao.png")
	_pinta = NightLights._radial(64, [[0.0, Color(1, 1, 1, 1)], [0.45, Color(1, 1, 1, 0.35)], [1.0, Color(1, 1, 1, 0)]])
	for id in Passivas.LISTA:
		_pos[id] = POS[id] if POS.has(id) else CAMINHO[int(id.substr(1)) - 1] * LADO[id.substr(0, 1)]
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 130:
		_estrelas.append([Vector2(r.randf_range(-900, 900), r.randf_range(-520, 520)), r.randf_range(0.8, 2.4), r.randf() * TAU, r.randf_range(0.4, 1.4)])
	_fundo = _camada(_desenha_fundo)
	_lacos = _camada(_desenha_lacos)
	var lm := ShaderMaterial.new()
	lm.shader = load("res://scripts/laco.gdshader")
	_lacos.material = lm
	_cinza = _camada(_desenha_fechadas)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/cinza.gdshader")
	_cinza.material = m
	_vivas = _camada(_desenha_abertas)
	for c in [_cinza, _vivas]:
		c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	_branco = ImageTexture.create_from_image(im)
	for i in MOLDURAS.size() + 1:              # a última é o aro do Jin, no centro
		var q := Sprite2D.new()                  # Sprite2D e não Control: um Control anda de pixel em pixel e a moldura tremia em volta do ícone
		q.texture = _branco
		q.centered = false
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/moldura.gdshader")
		sm.set_shader_parameter("arte", load("res://assets/hud/molduras.png"))
		sm.set_shader_parameter("runas", load("res://assets/hud/molduras_runas.png"))
		sm.set_shader_parameter("tipo", i)
		q.material = sm
		add_child(q)
		var id: String = MOLDURAS[i] if i < MOLDURAS.size() else "jin"
		_molduras[id] = q
		_forca[id] = 0.0
	_barra = _camada(_desenha_barra)
	_monta_painel()
	gui_input.connect(_toque)
	get_viewport().size_changed.connect(_cobre)
	_cobre()


func _camada(f: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(f)
	add_child(c)
	return c


func _cobre() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	_limita()
	_poe_painel()


# ---------------------------------------------------------------- abrir e fechar
func abre() -> void:
	_cobre()
	visible = true
	sel = ""
	_certeza = 0.0
	_painel.visible = false
	z = _z_todo() * 0.86
	cam = Vector2.ZERO
	_alvo_cam = Vector2.ZERO
	_alvo_z = _z_todo()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	_som(330, 495, 0.3)


func fecha() -> void:
	visible = false
	_toques.clear()
	_som(420, 300, 0.2)


func _som(a: float, b: float, d: float) -> void:
	if GameAudio.current:
		GameAudio.current.tone(a, b, d, 0.04, "sine")


func _z_todo() -> float:
	return minf(size.x / 1450.0, (size.y - 34.0) / 640.0)


func _centro() -> Vector2:
	return Vector2(size.x / 2.0, 34.0 + (size.y - 34.0) / 2.0)


func tela(p: Vector2) -> Vector2:
	return _centro() + (p - cam) * z


func _mundo(s: Vector2) -> Vector2:
	return (s - _centro()) / z + cam


func _limita() -> void:
	z = clampf(z, _z_todo() * 0.86, 1.7)
	cam = cam.clamp(Vector2(-620, -300), Vector2(620, 300))


func _raio(id: String) -> float:
	return RAIO * (1.28 if Passivas.custo(id) == 3 else 1.0)


# ---------------------------------------------------------------- desenho
func _cor(id: String) -> Color:
	return Passivas.RAMOS[Passivas.ramo(id)][1]


func _desenha_fundo() -> void:
	var c := _fundo
	c.draw_rect(Rect2(Vector2.ZERO, size), Color("#0a1413"))
	var m := tela(Vector2.ZERO)
	c.draw_texture_rect(_pinta, Rect2(m - Vector2(760, 420) * z, Vector2(1520, 840) * z), false, Color(0.20, 0.36, 0.33, 0.55))
	for r in LADO:                            # cada canto com a luz do seu ramo
		var p := tela(Vector2(370, 190) * LADO[r])
		c.draw_texture_rect(_pinta, Rect2(p - Vector2(330, 230) * z, Vector2(660, 460) * z), false, Color(Passivas.RAMOS[r][1], 0.13 + 0.02 * minf(10.0, pas.no_ramo(r))))
	for e in _estrelas:
		c.draw_circle(tela(e[0] * 1.0), e[1] * maxf(0.6, z), Color(1.0, 0.86, 0.6, 0.10 + 0.22 * (0.5 + 0.5 * sin(t * e[3] + e[2]))), true, -1.0, true)
	# nomes dos ramos
	var f: Font = theme.default_font
	for r in LADO:
		var s := "%s  %d/10" % [Passivas.RAMOS[r][0], pas.no_ramo(r)]
		var p := tela(Vector2(500, 23) * LADO[r])
		var fs := int(clampf(24.0 * z, 11.0, 26.0))
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		c.draw_string_outline(f, p + Vector2(-w / 2.0, fs * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.03, 0.06, 0.06, 0.9))
		c.draw_string(f, p + Vector2(-w / 2.0, fs * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Passivas.RAMOS[r][1]).lerp(TINTA, 0.35))


# ---- os cordões (laco.gdshader): as pontes por baixo, depois os ramos
const RAMO_N := {"m": 0, "f": 1, "a": 2, "k": 3, "s": 4}


func _desenha_lacos() -> void:
	_lacos.material.set_shader_parameter("t", fmod(t, 600.0))
	for id in Passivas.PONTES:
		for r in Passivas.PONTES[id]:
			_laco(_pos[r + "4"], _pos[id], id, r, 0.10, 0.0, 0.62)
	for r in LADO:
		var antes := Vector2.ZERO
		for i in 10:
			var id: String = r + str(i + 1)
			_laco(antes, _pos[id], id, r, 0.16 * sin(i * 0.7 + float(r.unicode_at(0))), i * 0.7, 1.0 - 0.025 * i)
			antes = _pos[id]
	for i in 4:
		var id := "s" + str(i + 1)
		_laco(Vector2.ZERO if i == 0 else _pos["s" + str(i)], _pos[id], id, "s", 0.16 * sin(i * 1.3), i * 1.3, 0.9)


func _laco(a: Vector2, b: Vector2, id: String, r: String, curva: float, fase: float, grossa: float) -> void:
	var tem: bool = pas.tidas.has(id)
	var est := 0.5 if pas.falta(id) == "" or (sel == id and not tem) else 0.0
	var corre := 9.0                          # recém-aprendida: a energia sai da anterior e chega na nova
	if _brilhos.has(id):
		corre = (t - _brilhos[id]) / 0.9 * 1.4
	_fita(a, b, est, tem, corre, RAMO_N[r], Passivas.RAMOS[r][1], curva, fase, grossa)


# est: 0 fechada, 0,5 ao alcance, 1 acesa; corre: até onde a energia já chegou (0 a 1 ao longo do cordão)
func _fita(a: Vector2, b: Vector2, est: float, tem: bool, corre: float, ramo: int, cor: Color, curva: float, fase: float, grossa: float) -> void:
	var n := 14 + int(a.distance_to(b) / 9.0)
	var reta := (b - a).orthogonal()
	var fino := reta.normalized() * (2.4 if grossa > 0.7 else 0.0)
	var meia := 26.0 * grossa * z
	var pts := PackedVector2Array()
	for i in n + 1:
		var u := float(i) / n
		pts.append(tela(a.lerp(b, u) + reta * curva * sin(u * PI) + fino * sin(u * TAU * 1.5 + fase) * sin(u * PI)))
	var vs := PackedVector2Array()
	var us := PackedVector2Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	var x := fase * 40.0
	var base: float = 2.0 * ramo
	for i in n + 1:
		var d := (pts[mini(i + 1, n)] - pts[maxi(i - 1, 0)]).normalized()
		var lado := Vector2(-d.y, d.x) * meia
		if i > 0:
			x += pts[i].distance_to(pts[i - 1]) / maxf(0.01, z * grossa)
		vs.append(pts[i] - lado)
		vs.append(pts[i] + lado)
		us.append(Vector2(x, base))
		us.append(Vector2(x, base + 1.0))
		var e := est if not tem else lerpf(0.5, 1.0, smoothstep(0.0, 0.3, corre - float(i) / n))
		cs.append(Color(cor, e))
		cs.append(Color(cor, e))
		if i > 0:
			var k := i * 2
			ix.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(_lacos.get_canvas_item(), ix, vs, cs, us)


func _icone(c: Control, id: String, p: Vector2, r: float) -> void:
	var l: Array = Passivas.LISTA[id]
	c.draw_texture_rect_region(_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(int(l[3]) * 192, int(l[2]) * 192, 192, 192))


func _desenha_fechadas() -> void:
	for id in _pos:
		if not pas.tidas.has(id) and pas.falta(id) != "":
			_icone(_cinza, id, tela(_pos[id]), _raio(id) * z)


func _desenha_abertas() -> void:
	var c := _vivas
	var m := tela(Vector2.ZERO)
	var R := 40.0 * z
	c.draw_texture_rect(_pinta, Rect2(m - Vector2(R, R) * 2.2, Vector2(R, R) * 4.4), false, Color(1.0, 0.72, 0.30, 0.30 + 0.06 * sin(t * 1.7)))
	c.draw_texture_rect(_rosto, Rect2(m - Vector2(R, R) * 0.97, Vector2(R, R) * 1.94), false)
	for id in _pos:
		var p := tela(_pos[id])
		var r := _raio(id) * z
		var tem: bool = pas.tidas.has(id)
		var aberta: bool = pas.falta(id) == ""
		var cor := _cor(id)
		if tem:
			c.draw_texture_rect(_pinta, Rect2(p - Vector2(r, r) * 1.75, Vector2(r, r) * 3.5), false, Color(cor, 0.42 + 0.08 * sin(t * 1.9 + _pos[id].x)))
			_icone(c, id, p, r)
			c.draw_arc(p, r + 1.6 * z, 0, TAU, 48, Color("#3a2414"), 5.0 * z, true)
			c.draw_arc(p, r + 1.6 * z, 0, TAU, 48, Color("#d9a94e"), 3.0 * z, true)
			c.draw_arc(p, r + 1.6 * z, PI * 1.05, PI * 1.75, 24, Color("#fff0c0"), 1.5 * z, true)
		elif aberta:
			var paga: bool = pas.pontos() >= Passivas.custo(id)
			_icone(c, id, p, r)
			if paga:
				var b := 0.5 + 0.5 * sin(t * 3.2)
				c.draw_arc(p, r + (2.0 + 3.0 * b) * z, 0, TAU, 48, Color(cor.lerp(Color.WHITE, 0.4), 0.85 - 0.4 * b), 2.2 * z, true)
			else:
				c.draw_circle(p, r, Color(0.03, 0.06, 0.06, 0.38), true, -1.0, true)
				c.draw_arc(p, r + 1.0 * z, 0, TAU, 48, Color("#7a6a50"), 1.8 * z, true)
		else:
			c.draw_arc(p, r + 0.6 * z, 0, TAU, 40, Color("#2c3432"), 1.8 * z, true)
		if sel == id and not _molduras.has(id):
			for k in 4:
				var a := t * 0.7 + k * PI / 2.0
				c.draw_arc(p, r * 1.24, a, a + 0.9, 12, Color("#fff3c4"), 2.6 * z, true)
		if _brilhos.has(id):                   # acabou de aprender
			var v: float = (t - _brilhos[id]) / 0.9
			if v < 1.0:
				c.draw_arc(p, r * (1.0 + 2.2 * v), 0, TAU, 56, Color(cor.lerp(Color.WHITE, 0.4), 1.0 - v), 4.0 * z * (1.0 - v) + 0.5, true)
				c.draw_texture_rect(_pinta, Rect2(p - Vector2(r, r) * 3.0, Vector2(r, r) * 6.0), false, Color(1, 0.95, 0.8, (1.0 - v) * 0.8))
				for k in 14:
					var a := k * TAU / 14.0 + 0.3
					c.draw_circle(p + Vector2(cos(a), sin(a)) * r * (1.0 + 2.6 * v), 2.4 * (1.0 - v) + 0.3, Color(cor.lerp(Color.WHITE, 0.3), 1.0 - v), true, -1.0, true)
			else:
				_brilhos.erase(id)


func _desenha_barra() -> void:
	var f: Font = theme.default_font
	var c := _barra
	c.draw_rect(Rect2(0, 0, size.x, 34), Color(0.055, 0.045, 0.035, 0.94))
	c.draw_line(Vector2(0, 34), Vector2(size.x, 34), Color("#8a6532"), 1.5, true)
	c.draw_string(f, Vector2(18, 23), "Árvore de Passivas", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#f1d58b"))
	var n: int = pas.pontos()
	var s := "Pontos: %d" % n
	c.draw_string(f, Vector2(size.x / 2.0 - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x / 2.0, 23), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ffe39a") if n > 0 else Color("#a08a66"))
	var x := _x()
	c.draw_circle(x, 12.0, Color("#241a10"), true, -1.0, true)
	c.draw_arc(x, 12.0, 0, TAU, 32, Color("#c7973e"), 1.6, true)
	for d in [Vector2(1, 1), Vector2(1, -1)]:
		c.draw_line(x - d * 4.6, x + d * 4.6, Color("#fff3c4"), 2.0, true)


func _x() -> Vector2:
	return Vector2(size.x - 30.0, 17.0)


# ---------------------------------------------------------------- painel da passiva
func _rot(fs: int, cor: Color, quebra := false) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", cor)
	if quebra:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 200.0
	return l


func _botao(s: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	for e in [["normal", "#e8c46a"], ["hover", "#e8c46a"], ["pressed", "#c79a45"], ["disabled", "#3b352c"]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(e[1])
		sb.set_corner_radius_all(9)
		sb.set_content_margin_all(8)
		b.add_theme_stylebox_override(e[0], sb)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, Color("#1a120a"))
	b.add_theme_color_override("font_disabled_color", Color("#988a70"))
	b.pressed.connect(f)
	return b


func _monta_painel() -> void:
	_painel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.075, 0.068, 0.96)
	sb.border_color = Color("#8a6532")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(12)
	_painel.add_theme_stylebox_override("panel", sb)
	add_child(_painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_painel.add_child(v)
	_p_icone = Control.new()
	_p_icone.custom_minimum_size = Vector2(0, 84)
	_p_icone.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_p_icone.draw.connect(func():
		if sel != "":
			var p := _p_icone.size / 2.0
			_p_icone.draw_texture_rect(_pinta, Rect2(p - Vector2(1.6, 1.6) * p.y, Vector2(3.2, 3.2) * p.y), false, Color(_cor(sel), 0.35))
			var r := _p_icone.size.y / 2.0 - 2.0
			_icone(_p_icone, sel, p, r)
			_p_icone.draw_arc(p, r + 1.0, 0, TAU, 56, Color("#c7973e"), 2.2, true))
	v.add_child(_p_icone)
	_p_nome = _rot(17, Color("#ffe9b8"), true)
	_p_ramo = _rot(12, AMBAR)
	_p_efeito = _rot(14, TINTA, true)
	_p_estado = _rot(12, Color("#c9b48a"), true)
	for l in [_p_nome, _p_ramo]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for l in [_p_nome, _p_ramo, _p_efeito, _p_estado]:
		v.add_child(l)
	_b_aprender = _botao("Aprender", _aprender)
	v.add_child(_b_aprender)
	_b_devolver = _botao("Devolver todos os pontos", _devolver)
	add_child(_b_devolver)
	_b_devolver.add_theme_font_size_override("font_size", 11)
	for e in ["normal", "hover", "pressed", "disabled"]:
		var b2: StyleBoxFlat = _b_devolver.get_theme_stylebox(e).duplicate()
		b2.content_margin_top = 3
		b2.content_margin_bottom = 3
		_b_devolver.add_theme_stylebox_override(e, b2)
	_painel.visible = false


func _poe_painel() -> void:
	if _painel == null:
		return
	for l in [_p_nome, _p_efeito, _p_estado]:   # a altura do texto quebrado em 200 px, sem esperar outro quadro
		var fs: int = l.get_theme_font_size("font_size")
		l.custom_minimum_size.y = theme.default_font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, 200.0, fs).y + 4.0
	_painel.custom_minimum_size = Vector2(228, 0)
	_painel.reset_size()
	_painel.size = Vector2(228, _painel.get_combined_minimum_size().y)
	_painel.position = Vector2(size.x - 228.0 - 14.0, 34.0 + maxf(6.0, (size.y - 34.0 - _painel.size.y) / 2.0))


func _perto_do_mago() -> bool:
	var j = pas.main.get("jupiter")
	return j != null and player != null and player.global_position.distance_to(j.position) < 260.0


func _mostra(id: String) -> void:
	sel = id
	_certeza = 0.0
	var l: Array = Passivas.LISTA[id]
	var r := Passivas.ramo(id)
	_p_nome.text = l[0]
	_p_ramo.text = ("%s e %s" % [Passivas.RAMOS[Passivas.PONTES[id][0]][0], Passivas.RAMOS[Passivas.PONTES[id][1]][0]]) if r == "p" else (Passivas.RAMOS[r][0] + (" · Maestria" if Passivas.custo(id) == 3 else ""))
	_p_ramo.add_theme_color_override("font_color", _cor(id))
	_p_efeito.text = l[1]
	var c := Passivas.custo(id)
	var preco := "1 ponto" if c == 1 else "%d pontos" % c
	var f := pas.falta(id)
	if pas.tidas.has(id):
		_p_estado.text = "Já faz parte do Jin."
		_b_aprender.visible = false
	else:
		_b_aprender.visible = true
		_b_aprender.text = "Aprender · " + preco
		_b_aprender.disabled = not pas.pode(id)
		_p_estado.text = f if f != "" else ("" if pas.pode(id) else "Faltam pontos. O Jin ganha 1 a cada nível.")
	_p_estado.visible = _p_estado.text != ""
	_painel.visible = true
	_p_icone.queue_redraw()
	_poe_painel.call_deferred()


func _aprender() -> void:
	if sel == "" or not pas.aprende(sel):
		return
	_brilhos[sel] = t
	var g := 1.5 if Passivas.custo(sel) == 3 else 1.0
	_som(523, 1047, 0.4 * g)
	if GameAudio.current:
		GameAudio.current._later(0.12, func(): GameAudio.current.tone(784, 1568, 0.5 * g, 0.035, "sine"))
	_mostra(sel)


func _devolver() -> void:
	if _certeza <= 0.0:
		_certeza = 3.0
		return
	_certeza = 0.0
	pas.devolve()
	_som(700, 220, 0.7)
	if sel != "":
		_mostra(sel)


func _process(dt: float) -> void:
	if not visible:
		return
	t += dt
	if _alvo_cam != null:
		var k := 1.0 - exp(-dt * 7.0)
		cam = cam.lerp(_alvo_cam, k)
		z = lerpf(z, _alvo_z, k)
		if cam.distance_to(_alvo_cam) < 0.15 and absf(z - _alvo_z) < 0.0008:      # chega de vez, sem ficar rastejando
			cam = _alvo_cam
			z = _alvo_z
			_alvo_cam = null
	_anima_molduras(dt)
	_certeza = maxf(0.0, _certeza - dt)
	_b_devolver.visible = not pas.tidas.is_empty()
	var mago := _perto_do_mago()
	_b_devolver.disabled = not mago
	_b_devolver.text = "Toque de novo para confirmar" if _certeza > 0.0 else ("Devolver todos os pontos" if mago else "O Júpiter devolve os pontos")
	_b_devolver.reset_size()
	_b_devolver.position = Vector2(size.x - 56.0 - _b_devolver.size.x, 17.0 - _b_devolver.size.y / 2.0)
	for c in [_fundo, _lacos, _cinza, _vivas, _barra]:
		c.queue_redraw()


# As molduras das maestrias: cada uma com a sua animação. Fechada, dorme (fraca e sem cor); tocada, mostra como fica; aprendida, acorda de vez.
func _anima_molduras(dt: float) -> void:
	for id in _molduras:
		var tem: bool = id == "jin" or pas.tidas.has(id)
		var alvo := 1.0 if tem or sel == id else (0.6 if pas.falta(id) == "" else 0.34)
		_forca[id] = lerpf(_forca[id], alvo, 1.0 - exp(-dt * 4.0))
		var h := (37.0 if id == "jin" else _raio(id)) * z * 1.98 * 1.5     # meia largura do quadro: a célula e metade a mais para chamas e raios
		var q: Sprite2D = _molduras[id]
		q.position = tela(_pos.get(id, Vector2.ZERO)) - Vector2(h, h)
		q.scale = Vector2(h, h) * 2.0 / 4.0
		q.visible = Rect2(Vector2.ZERO, size).intersects(Rect2(q.position, Vector2(h, h) * 2.0))
		q.material.set_shader_parameter("t", fmod(t, 600.0))
		q.material.set_shader_parameter("forca", _forca[id])


# ---------------------------------------------------------------- toque
func _toque(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		_aperta(e.index, e.position, e.pressed)
		accept_event()
	elif e is InputEventScreenDrag:
		_arrasta(e.index, e.position)
		accept_event()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_aperta(-10, e.position, e.pressed)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var a := _mundo(e.position)
			_alvo_cam = null
			z *= 1.12 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12
			_limita()
			cam += a - _mundo(e.position)
		accept_event()
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and _toques.has(-10):
		_arrasta(-10, e.position)
		accept_event()
	elif e is InputEventMouse:
		accept_event()


func _aperta(i: int, p: Vector2, desce: bool) -> void:
	if desce:
		_toques[i] = p
		if _toques.size() == 1:
			_ini = p
			_cam_ini = cam
			_moveu = 0.0
		elif _toques.size() == 2:
			var ps: Array = _toques.values()
			_pinca_d = (ps[0] as Vector2).distance_to(ps[1])
			_pinca_z = z
			_moveu = 99.0
		return
	var eram := _toques.size()
	_toques.erase(i)
	if eram == 1 and _moveu < 9.0:
		_toca(p)
	elif _toques.size() == 1:
		_ini = _toques.values()[0]
		_cam_ini = cam


func _arrasta(i: int, p: Vector2) -> void:
	if not _toques.has(i):
		return
	_toques[i] = p
	if _toques.size() >= 2:
		var ps: Array = _toques.values()
		var meio: Vector2 = ((ps[0] as Vector2) + ps[1]) / 2.0
		var d := (ps[0] as Vector2).distance_to(ps[1])
		if _pinca_d > 1.0:
			_alvo_cam = null
			var a := _mundo(meio)
			z = _pinca_z * d / _pinca_d
			_limita()
			cam += a - _mundo(meio)
			_limita()
		return
	_moveu = maxf(_moveu, p.distance_to(_ini))
	if _moveu >= 9.0:
		_alvo_cam = null
		cam = _cam_ini - (p - _ini) / z
		_limita()


func _toca(p: Vector2) -> void:
	if p.y < 40.0 and p.x > size.x - 64.0:
		fecha()
		return
	if p.y < 34.0:
		return
	var melhor := ""
	var bd := 1.0e9
	for id in _pos:
		var d := tela(_pos[id]).distance_to(p)
		if d < maxf(_raio(id) * z + 5.0, 21.0) and d < bd:
			bd = d
			melhor = id
	if melhor == "":
		sel = ""
		_painel.visible = false
		_alvo_z = _z_todo()
		_alvo_cam = Vector2.ZERO if z < _z_todo() * 1.15 else null
		return
	_som(660, 740, 0.09)
	_mostra(melhor)
	# aproxima e deixa a esfera à esquerda do painel
	_alvo_z = maxf(z, 0.86)
	_alvo_cam = (_pos[melhor] as Vector2) + Vector2(121.0 / _alvo_z, 0)
