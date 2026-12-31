extends ArvoreUi
# A tela da Árvore Elemental: cinco colunas, uma por elemento, dos primeiros poderes embaixo até a Ancestral no alto. Regras: elemental.gd.
const Regras := preload("res://scripts/elemental.gd")
const LARG := 262.0
var el
var _aviso := ""
var _aviso_t := -9.0
var _b_deixar: Button
var _b_barra: Button                  # põe ou tira o poder da tela de luta
var _caixa: PanelContainer            # a troca com o Júpiter
var _c_pontos: Label
var _c_b: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	theme = Theme.new()
	theme.default_font = load("res://assets/menu/gaia.woff2")
	_tex = load("res://assets/hud/elemental.png")
	_pinta = NightLights._radial(64, [[0.0, Color(1, 1, 1, 1)], [0.45, Color(1, 1, 1, 0.35)], [1.0, Color(1, 1, 1, 0)]])
	for c in 5:
		var x := (c - 2) * LARG
		for i in 10:
			_pos[Regras.ORDEM[c] + str(i)] = Vector2(x + (-50.0 if i % 2 == 0 else 50.0), 242.0 - i * 40.5)
		_pos[Regras.ORDEM[c] + "10"] = Vector2(x, -236.0)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for i in 110:
		_estrelas.append([Vector2(r.randf_range(-900, 900), r.randf_range(-460, 460)), r.randf_range(0.8, 2.4), r.randf() * TAU, r.randf_range(0.4, 1.4)])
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
	_barra = _camada(_desenha_barra)
	_monta_painel()
	_b_devolver.pressed.disconnect(_devolver)
	_b_devolver.pressed.connect(func(): mostra_troca(not _caixa.visible))
	_b_deixar = _botao("", _deixar)
	_b_deixar.add_theme_font_size_override("font_size", 11)
	for e in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = _b_deixar.get_theme_stylebox(e).duplicate()
		sb.bg_color = Color("#3a3024")
		sb.set_content_margin_all(5)
		_b_deixar.add_theme_stylebox_override(e, sb)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		_b_deixar.add_theme_color_override(k, Color("#e0c89a"))
	_b_barra = _botao("", _na_barra)
	_b_aprender.get_parent().add_child(_b_barra)
	_b_aprender.get_parent().add_child(_b_deixar)
	_monta_troca()
	gui_input.connect(_toque)
	get_viewport().size_changed.connect(_cobre)
	_cobre()


func _na_barra() -> void:
	if el.troca_barra(sel):
		_som(523, 784, 0.2)
	else:
		_aviso = "Só cabem %d poderes na tela. Tire um antes." % Regras.BARRA
		_aviso_t = t
		_som(240, 180, 0.12)
	_mostra(sel)


func _monta_troca() -> void:
	_caixa = PanelContainer.new()
	_caixa.add_theme_stylebox_override("panel", _painel.get_theme_stylebox("panel"))
	add_child(_caixa)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	_caixa.add_child(v)
	_c_pontos = _rot(15, Color("#ffe39a"))
	_c_pontos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_c_pontos)
	_c_b = [_botao("1 de passiva  ▸  %d de atributo" % Regras.TROCA, _troca.bind(true)), _botao("%d de atributo  ▸  1 de passiva" % Regras.TROCA, _troca.bind(false)), _botao("Devolver os pontos dos poderes", _devolve_poderes)]
	for b in _c_b:
		v.add_child(b)
	_caixa.visible = false


func mostra_troca(on := true) -> void:
	_caixa.visible = on
	_certeza = 0.0
	if on:
		sel = ""
		_painel.visible = false


func _troca(para: bool) -> void:
	if el.troca_pontos(para):
		_som(523, 1047 if para else 784, 0.3)
	else:
		_som(240, 180, 0.12)


func _devolve_poderes() -> void:
	if _certeza <= 0.0:
		_certeza = 3.0
		return
	_certeza = 0.0
	el.refaz()
	_som(700, 220, 0.7)


# deixar o elemento devolve os pontos dele: com pontos gastos, pede um segundo toque
func _deixar() -> void:
	if sel == "":
		return
	var e := Regras.elem(sel)
	if _certeza <= 0.0 and Regras.ORDEM.has(e) and el.n.keys().any(func(k): return Regras.elem(k) == e):
		_certeza = 3.0
		_b_deixar.text = "Toque de novo: os pontos voltam"
		return
	_certeza = 0.0
	el.escolhe(e)
	_som(700, 300, 0.4)
	_mostra(sel)


func abre() -> void:
	super.abre()
	_caixa.visible = false


func _z_todo() -> float:
	return minf(size.x / 1390.0, (size.y - 34.0) / 640.0)


func _raio(id: String) -> float:
	return 47.0 if Regras.num(id) == 10 else 30.0


func _cor(id: String) -> Color:
	return Regras.ELEMENTOS[Regras.elem(id)][1]


func _icone(c: Control, id: String, p: Vector2, r: float) -> void:
	c.draw_texture_rect_region(_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(Regras.num(id) * 192, Regras.ORDEM.find(Regras.elem(id)) * 192, 192, 192))


# 2 = escolhido; 1 = dá para escolher; 0 = apagado (já há dois, ou a árvore está fechada)
func _estado(e: String) -> int:
	if not Regras.aberta():
		return 0
	return 2 if e in el.escolhidos else (1 if el.escolhidos.size() < Regras.MAXIMO else 0)


# a esfera: 2 = aprendida; 1 = dá para ver; 0 = apagada
func _est(id: String) -> int:
	var s := _estado(Regras.elem(id))
	return s if s < 2 else (2 if el.nivel(id) > 0 else 1)


func _desenha_fundo() -> void:
	var c := _fundo
	c.draw_rect(Rect2(Vector2.ZERO, size), Color("#0a1211"))
	var f: Font = theme.default_font
	for k in 5:
		var e: String = Regras.ORDEM[k]
		var E: Array = Regras.ELEMENTOS[e]
		var s := _estado(e)
		var m := tela(Vector2((k - 2) * LARG, 0))
		var a: float = [0.05, 0.13, 0.30][s] * (1.0 + 0.08 * sin(t * 1.3 + k))
		c.draw_texture_rect(_pinta, Rect2(m - Vector2(190, 400) * z, Vector2(380, 800) * z), false, Color(E[1], a))
		c.draw_texture_rect(_pinta, Rect2(tela(_pos[e + "10"]) - Vector2(150, 150) * z, Vector2(300, 300) * z), false, Color(E[1], a * 1.3))
		var fs := int(clampf(23.0 * z, 11.0, 27.0))
		var w := f.get_string_size(E[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := tela(Vector2((k - 2) * LARG, 291)) + Vector2(-w / 2.0, fs * 0.2)
		c.draw_string_outline(f, p, E[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.03, 0.06, 0.06, 0.9))
		c.draw_string(f, p, E[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(E[1]).lerp(TINTA, 0.25) if s > 0 else Color("#6d6a60"))
		var fo: String = Regras.FOCO[e]
		var f2 := int(fs * 0.68)
		c.draw_string(f, Vector2(tela(Vector2((k - 2) * LARG, 0)).x - f.get_string_size(fo, HORIZONTAL_ALIGNMENT_LEFT, -1, f2).x / 2.0, p.y + f2 * 1.25), fo, HORIZONTAL_ALIGNMENT_LEFT, -1, f2, Color("#c9b48a") if s > 0 else Color("#6d6a60"))
	for e in _estrelas:
		c.draw_circle(tela(e[0]), e[1] * maxf(0.6, z), Color(1.0, 0.86, 0.6, 0.10 + 0.22 * (0.5 + 0.5 * sin(t * e[3] + e[2]))), true, -1.0, true)


func _desenha_lacos() -> void:
	_lacos.material.set_shader_parameter("t", fmod(t, 600.0))
	for e in Regras.ORDEM:
		var E: Array = Regras.ELEMENTOS[e]
		var s := _estado(e)
		for i in 10:
			var corre := 9.0
			if _brilhos.has(e):
				corre = (t - _brilhos[e]) / 1.4 * 1.4 - i * 0.12
			var acesa: bool = s == 2 and el.nivel(e + str(i)) > 0
			_fita(_pos[e + str(i)], _pos[e + str(i + 1)], 1.0 if acesa else [0.0, 0.5, 0.5][s], acesa, corre, E[2], E[1], 0.14 * (1.0 if i % 2 == 0 else -1.0), i * 0.7, 0.74)


func _desenha_fechadas() -> void:
	for id in _pos:
		if _estado(Regras.elem(id)) == 0:
			_icone(_cinza, id, tela(_pos[id]), _raio(id) * z)


func _desenha_abertas() -> void:
	var c := _vivas
	for id in _pos:
		var p := tela(_pos[id])
		var r := _raio(id) * z
		var s := _est(id)
		var cor := _cor(id)
		var anc: bool = Regras.num(id) == 10
		if s > 0:
			if s == 2:
				c.draw_texture_rect(_pinta, Rect2(p - Vector2(r, r) * 1.75, Vector2(r, r) * 3.5), false, Color(cor, 0.44 + 0.08 * sin(t * 1.9 + _pos[id].x + _pos[id].y)))
			_icone(c, id, p, r)
			if s == 1:
				c.draw_circle(p, r, Color(0.03, 0.06, 0.06, 0.30 if Regras.pronto(id) or _estado(Regras.elem(id)) < 2 else 0.62), true, -1.0, true)
		var ouro := [Color("#3a3f3a"), Color("#9a7a48"), Color("#d9a94e")]
		c.draw_arc(p, r + 1.6 * z, 0, TAU, 56, Color("#2a1a0e"), 5.0 * z, true)
		c.draw_arc(p, r + 1.6 * z, 0, TAU, 56, ouro[s], 3.0 * z, true)
		if s == 2:
			c.draw_arc(p, r + 1.6 * z, PI * 1.05, PI * 1.75, 24, Color("#fff0c0"), 1.5 * z, true)
		if anc:                                       # a Ancestral: aro duplo, com quatro garras e luzes que dão a volta
			var R := r + 11.0 * z
			c.draw_arc(p, R, 0, TAU, 64, Color("#2a1a0e"), 5.4 * z, true)
			c.draw_arc(p, R, 0, TAU, 64, ouro[s], 3.2 * z, true)
			for k in 8:
				var a := k * TAU / 8.0
				var u := Vector2(cos(a), sin(a))
				var v := Vector2(-u.y, u.x)
				var g := (13.0 if k % 2 == 0 else 7.0) * z
				var tri := PackedVector2Array([p + u * (R + g), p + u * R + v * 6.0 * z, p + u * (R - 4.0 * z), p + u * R - v * 6.0 * z])
				c.draw_colored_polygon(tri, ouro[s])
				tri.append(tri[0])
				c.draw_polyline(tri, Color("#2a1a0e"), 1.3 * z, true)
			if s == 2:
				for k in 3:
					var a := t * 0.9 + k * TAU / 3.0
					c.draw_arc(p, R, a, a + 0.7, 14, Color(cor.lerp(Color.WHITE, 0.45), 0.9), 3.2 * z, true)
		if s == 2 and id in el.barra:                  # está na tela de luta: aro claro
			c.draw_arc(p, r + 5.0 * z, 0, TAU, 56, Color(cor.lerp(Color.WHITE, 0.55), 0.9), 1.8 * z, true)
		if s == 2:                                    # o nível, numa plaquinha embaixo da esfera
			var tx := str(el.nivel(id))
			var fs := int(maxf(10.0, 15.0 * z))
			var q := p + Vector2(0.78, 0.68) * r
			var cheio: bool = el.nivel(id) >= Regras.NIVEIS
			c.draw_circle(q, fs * 0.80, Color("#1c130a"), true, -1.0, true)
			c.draw_arc(q, fs * 0.80, 0, TAU, 28, Color("#fff0c0") if cheio else ouro[2], 1.4, true)
			c.draw_string(theme.default_font, q + Vector2(-theme.default_font.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0, fs * 0.35), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ffe39a") if cheio else TINTA)
		if sel == id:
			for k in 4:
				var a := t * 0.7 + k * PI / 2.0
				c.draw_arc(p, r * (1.24 if not anc else 1.62), a, a + 0.9, 12, Color("#fff3c4"), 2.6 * z, true)
	for e in _brilhos.keys():
		if t - _brilhos[e] > 3.0:
			_brilhos.erase(e)


func _desenha_barra() -> void:
	var f: Font = theme.default_font
	var c := _barra
	c.draw_rect(Rect2(0, 0, size.x, 34), Color(0.055, 0.045, 0.035, 0.94))
	c.draw_line(Vector2(0, 34), Vector2(size.x, 34), Color("#8a6532"), 1.5, true)
	c.draw_string(f, Vector2(18, 23), "Árvore Elemental", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#f1d58b"))
	var s := ""
	var cor := Color("#ffe39a")
	if t - _aviso_t < 2.6:
		s = _aviso
		cor = Color("#ff9d5c")
	elif not Regras.aberta():
		s = "Faltam %d passivas para abrir" % Regras.faltam()
	elif el.escolhidos.is_empty():
		s = "Escolha até dois elementos"
	else:
		s = " + ".join(el.escolhidos.map(func(e): return Regras.ELEMENTOS[e][0])) + "   ·   Pontos: %d" % Passivas.current.pontos()
	c.draw_string(f, Vector2(size.x / 2.0 - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x / 2.0, 23), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, cor)
	var x := _x()
	c.draw_circle(x, 12.0, Color("#241a10"), true, -1.0, true)
	c.draw_arc(x, 12.0, 0, TAU, 32, Color("#c7973e"), 1.6, true)
	for d in [Vector2(1, 1), Vector2(1, -1)]:
		c.draw_line(x - d * 4.6, x + d * 4.6, Color("#fff3c4"), 2.0, true)


func _mostra(id: String) -> void:
	sel = id
	var e := Regras.elem(id)
	var d: Array = Regras.dados(id)
	_p_nome.text = d[0]
	_p_ramo.text = "%s · %s" % [Regras.ELEMENTOS[e][0], Regras.tipo(id)]
	if d[1] != "p":
		var lu = Passivas.current.el.lut
		var cu: Array = [40, 45.0] if d[1] == "x" else (lu.CUSTO.get(id, []) if lu != null else [])
		if not cu.is_empty():
			_p_ramo.text += ("\n%d de mana" % int(cu[0]) if id == "raio3" else "\n%d de mana · volta em %d s" % [int(cu[0]), int(cu[1])])
	_p_ramo.add_theme_color_override("font_color", _cor(id))
	var s := _estado(e)
	var nv: int = el.nivel(id)
	_p_efeito.text = Regras.texto(id, maxi(1, nv))
	_p_estado.text = ("Nível %d de %d" % [nv, Regras.NIVEIS]) if nv >= Regras.NIVEIS else ("No nível %d: %s" % [nv + 1 if nv > 0 else Regras.NIVEIS, Regras.texto(id, nv + 1 if nv > 0 else Regras.NIVEIS)])
	_b_deixar.visible = s == 2
	_b_barra.visible = nv > 0 and d[1] == "a"
	_b_barra.text = "Tirar da luta" if id in el.barra_viva() else "Pôr na luta"
	_b_deixar.text = "Deixar " + Regras.ELEMENTOS[e][0]
	if s == 2:
		var f: String = el.falta(id)
		_b_aprender.disabled = f != ""
		_b_aprender.text = "Nível máximo" if nv >= Regras.NIVEIS else ("Em breve" if not Regras.pronto(id) else ("Aprender · 1 ponto" if nv == 0 else "Nível %d · 1 ponto" % (nv + 1)))
		if f != "" and nv < Regras.NIVEIS and Regras.pronto(id):
			_p_estado.text = f
	else:
		_b_aprender.text = "Escolher " + Regras.ELEMENTOS[e][0]
		_b_aprender.disabled = s == 0
	_p_icone.custom_minimum_size.y = 44.0 if _b_barra.visible else (62.0 if s == 2 else 84.0)
	_caixa.visible = false
	_painel.visible = true
	_p_icone.queue_redraw()
	_poe_painel.call_deferred()
	var livre := size.x - 228.0 - 14.0 - 90.0 * z                # o painel nunca cobre a esfera tocada
	var passa := tela(_pos[id]).x - livre
	if passa > 0.0:
		_alvo_cam = cam + Vector2(passa / z, 0)
		_alvo_z = z


func _aprender() -> void:
	if sel == "":
		return
	var e := Regras.elem(sel)
	if _estado(e) == 2:
		if el.aprende(sel):
			_som(523, 1047, 0.4)
			_brilhos[e] = t - Regras.num(sel) * 0.12
		_mostra(sel)
		return
	var r: String = el.escolhe(e)
	if r != "":
		_aviso = r
		_aviso_t = t
		_som(240, 180, 0.12)
	elif e in el.escolhidos:
		_brilhos[e] = t
		_som(392, 1175, 0.7)
	else:
		_som(700, 300, 0.4)
	_mostra(sel)


func _process(dt: float) -> void:
	if not visible:
		return
	t += dt
	_certeza = maxf(0.0, _certeza - dt)
	if _certeza <= 0.0 and sel != "" and _b_deixar.text.begins_with("Toque"):
		_b_deixar.text = "Deixar " + Regras.ELEMENTOS[Regras.elem(sel)][0]
	var mago := _perto_do_mago()
	_b_devolver.visible = Regras.aberta()
	_b_devolver.disabled = not mago
	_b_devolver.text = "Trocar com o Júpiter" if mago else "O Júpiter troca os pontos"
	_b_devolver.reset_size()
	_b_devolver.position = Vector2(size.x - 56.0 - _b_devolver.size.x, 17.0 - _b_devolver.size.y / 2.0)
	if _caixa.visible:
		_caixa.visible = mago and _painel.visible == false
		var at: int = int(Passivas.current.levels.atr.pts)
		_c_pontos.text = "Passiva: %d      Atributo: %d" % [Passivas.current.pontos(), at]
		_c_b[0].disabled = Passivas.current.pontos() < 1
		_c_b[1].disabled = at < Regras.TROCA
		_c_b[2].disabled = el.gasto() == 0
		_c_b[2].text = "Toque de novo para confirmar" if _certeza > 0.0 else "Devolver os pontos dos poderes"
		_caixa.reset_size()
		_caixa.position = ((size - _caixa.size) / 2.0).round()
	if _alvo_cam != null:
		var k := 1.0 - exp(-dt * 7.0)
		cam = cam.lerp(_alvo_cam, k)
		z = lerpf(z, _alvo_z, k)
		if cam.distance_to(_alvo_cam) < 0.15 and absf(z - _alvo_z) < 0.0008:
			cam = _alvo_cam
			z = _alvo_z
			_alvo_cam = null
	for c in [_fundo, _lacos, _cinza, _vivas, _barra]:
		c.queue_redraw()
