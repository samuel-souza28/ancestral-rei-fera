extends Control
# Telas das missões (missoes.gd): "oferta" e "pronta" (conversa com o cartão da missão), "diario" e "quadro" (bilhetes pregados ao lado da guilda).
const TINTA := Color("#f6ead0")
const AMBAR := Color("#f2b145")
const PAPEL := Color("#e9d8ae")
const LETRA := Color("#3a2413")

var ms: Node
var modo := ""
var id := ""
var f: Font
var t := 0.0
var _hit: Array = []                 # [Rect2, ação]
var _alvo := ""
var _sai := -1.0
var _fala := ""
var _feito := false                  # a entrega acabou de acontecer: mostra a recompensa
var _arma := ""                      # "largar" pede dois toques
var _moeda: Texture2D
var _u := 1.0                        # escala: a tela pequena encolhe tudo junto


func _ready() -> void:
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	f = load("res://assets/menu/gaia.woff2")
	_moeda = load("res://assets/ui/loja/moeda_leao.png")
	if modo == "quadro":
		ms.leu_quadro()
	elif modo == "oferta":
		_fala = ms._m(id).pede
	elif modo == "pronta":
		_fala = ms._m(id).fim
		ms.entrega(id)
		_feito = true


func _process(dt: float) -> void:
	t += dt
	size = get_viewport_rect().size
	_u = clampf(size.y / 440.0, 0.78, 1.5)
	if _sai >= 0.0:
		_sai += dt
		if _sai > 0.16:
			ms.fechou()
			queue_free()
			return
	queue_redraw()


func fecha() -> void:
	if _sai < 0.0:
		_sai = 0.0


func _gui_input(e: InputEvent) -> void:
	if _sai >= 0.0 or t < 0.2 or not e is InputEventScreenTouch:
		return
	var a := ""
	for h in _hit:
		if (h[0] as Rect2).has_point(e.position):
			a = h[1]
	if e.pressed:
		_alvo = a
	else:
		if a != "" and a == _alvo:
			_faz(a)
		elif a == "" and _alvo == "" and modo in ["oferta", "pronta"]:
			t = maxf(t, 60.0)                    # toque fora: mostra a fala inteira
		_alvo = ""
	accept_event()


func _faz(a: String) -> void:
	if a == "fecha":
		fecha()
	elif a == "nao":
		ms.cala(ms.dono(id))
		fecha()
	elif a == "sim":
		if ms.ativas.size() >= ms.MAX:
			_fala = "Você já está com três missões. Termine uma e volte aqui."
			t = 0.3
			modo = "cheio"
			return
		ms.aceita(id)
		fecha()
	elif a.begins_with("larga:"):
		if _arma == a:
			ms.larga(a.substr(6))
			_arma = ""
		else:
			_arma = a
	elif a.begins_with("entrega:"):
		id = a.substr(8)
		modo = "pronta"
		_fala = ms._m(id).fim
		ms.entrega(id)
		_feito = true
		t = 0.3


# ---------------------------------------------------------------- traços
func _larg(s: String, tam: float) -> float:
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam * _u)).x


func _esc(s: String, p: Vector2, tam: float, cor: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(f, p + Vector2(0, f.get_ascent(int(tam * _u)) * 0.5 - f.get_descent(int(tam * _u)) * 0.25 + tam * _u * 0.12), s, al, w, int(tam * _u), cor)


func _par(s: String, r: Rect2, tam: float, cor: Color, linhas := -1) -> float:
	var z := int(tam * _u)
	draw_multiline_string(f, r.position + Vector2(0, f.get_ascent(z)), s, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, z, linhas, cor)
	return f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, z, linhas).y


func _caixa(r: Rect2, bg: Color, borda: Color, raio: float, larg := 2) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = borda
	s.set_border_width_all(larg)
	s.set_corner_radius_all(int(raio * _u))
	s.shadow_color = Color(0, 0, 0, 0.45 * bg.a)
	s.shadow_size = int(8 * _u)
	s.shadow_offset = Vector2(0, 3)
	s.anti_aliasing_size = 1.0
	draw_style_box(s, r)


func _botao(r: Rect2, s: String, acao: String, forte := true) -> void:
	var on := _alvo == acao
	_caixa(r, (Color("#f4cf74") if on else Color("#e8c46a")) if forte else Color(0.13, 0.095, 0.065, 0.95), Color("#8a6a3e"), r.size.y * 0.5 / _u, 1)
	_esc(s, Vector2(r.position.x, r.get_center().y), 15, Color("#0b1510") if forte else (AMBAR if on else TINTA), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_hit.append([r.grow(6.0 * _u), acao])


func _ic(k: String, c: Vector2, l: float, cor := Color.WHITE) -> void:
	draw_texture_rect(ms.icone(k), Rect2(c - Vector2(l, l) * 0.5, Vector2(l, l)), false, cor)


func _barra(r: Rect2, k: float, cheia: Color, fundo: Color) -> void:
	_pilula(r, fundo)
	if k > 0.0:
		_pilula(Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * k), r.size.y)), cheia)


func _pilula(r: Rect2, c: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(r.size.y * 0.5))
	draw_style_box(s, r)


# prêmios em linha: moedas, experiência e poções
func _premios(m: Dictionary, p: Vector2, cor: Color) -> void:
	var x := p.x
	draw_texture_rect(_moeda, Rect2(x, p.y - 10 * _u, 20 * _u, 20 * _u), false)
	x += 24 * _u
	_esc(str(int(m.moedas)), Vector2(x, p.y), 15, cor)
	x += _larg(str(int(m.moedas)), 15) + 16 * _u
	_esc("Experiência", Vector2(x, p.y), 14, cor)
	x += _larg("Experiência", 14) + 14 * _u
	for k in m.get("premio", {}):
		draw_texture_rect(load("res://assets/ui/inv/it_%s.png" % k), Rect2(x, p.y - 12 * _u, 24 * _u, 24 * _u), false)
		x += 26 * _u
		_esc("x%d" % int(m.premio[k]), Vector2(x, p.y), 14, cor)
		x += _larg("x0", 14) + 12 * _u


func _draw() -> void:
	_hit.clear()
	var a := smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.0, 0.15, _sai) if _sai >= 0.0 else 1.0)
	modulate.a = a
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.62 if modo in ["diario", "quadro"] else 0.38))
	match modo:
		"diario":
			_diario()
		"quadro":
			_quadro()
		_:
			_conversa()


# ---------------------------------------------------------------- conversa
func _conversa() -> void:
	var q: Dictionary = ms.d.quem[ms.dono(id)]
	var m: Dictionary = ms._m(id)
	var w := minf(size.x * 0.80, 700 * _u)
	var h := (176.0 if modo != "cheio" else 118.0) * _u
	var r := Rect2((size.x - w) * 0.5, size.y - h - 12 * _u, w, h)
	_caixa(r, Color(0.043, 0.082, 0.063, 0.97), Color("#c99a3c"), 14)
	var x := r.position.x + 18 * _u
	var y := r.position.y + 20 * _u
	_esc(q.nome, Vector2(x, y), 17, Color("#e8c46a"))
	_esc(q.onde, Vector2(r.position.x, y), 12, Color(TINTA, 0.55), HORIZONTAL_ALIGNMENT_RIGHT, w - 18 * _u)
	var n := int(maxf(0.0, t - 0.15) * 62.0)          # a fala vai aparecendo
	_par(_fala.substr(0, n), Rect2(x, y + 14 * _u, w - 36 * _u, 0), 15.5, Color("#fff6d9"))
	var by := r.end.y - 43 * _u
	if modo == "cheio":
		_botao(Rect2(r.end.x - 138 * _u, by, 120 * _u, 34 * _u), "Certo", "fecha")
		return
	# cartão da missão
	var c := Rect2(x, y + 58 * _u, w - 36 * _u, 48 * _u)
	_caixa(c, Color(0.12, 0.16, 0.12, 0.9), Color(0.79, 0.60, 0.24, 0.45), 10, 1)
	_ic(m.ic, c.position + Vector2(28, 24) * _u, 41 * _u)
	_esc(m.t, c.position + Vector2(58, 14) * _u, 16, AMBAR)
	_esc(m.alvo.o if not _feito else "Missão cumprida!", c.position + Vector2(58, 34) * _u, 13.5, TINTA if not _feito else Color("#a9e08a"))
	_premios(m, Vector2(x, by + 17 * _u), TINTA)
	if _feito:
		_botao(Rect2(r.end.x - 138 * _u, by, 120 * _u, 34 * _u), "Receber", "fecha")
	else:
		_botao(Rect2(r.end.x - 138 * _u, by, 120 * _u, 34 * _u), "Aceitar", "sim")
		_botao(Rect2(r.end.x - 270 * _u, by, 122 * _u, 34 * _u), "Agora não", "nao", false)


# ---------------------------------------------------------------- diário
func _diario() -> void:
	var w := minf(size.x * 0.90, 860 * _u)
	var h := minf(size.y * 0.92, 420 * _u)
	var r := Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h)
	_caixa(r, Color(0.10, 0.075, 0.055, 0.97), Color("#8a6a3e"), 18)
	var x := r.position.x + 20 * _u
	_esc("Diário", Vector2(x, r.position.y + 26 * _u), 22, AMBAR)
	var nf: int = ms.feitas.size()
	_esc("%d %s" % [nf, "missão cumprida" if nf == 1 else "missões cumpridas"], Vector2(x + _larg("Diário", 22) + 16 * _u, r.position.y + 28 * _u), 13, Color(TINTA, 0.6))
	_botao(Rect2(r.end.x - 114 * _u, r.position.y + 10 * _u, 98 * _u, 32 * _u), "Fechar", "fecha", false)
	var lado := w * 0.62
	var y := r.position.y + 54 * _u
	var hc := (h - 54 * _u - 18 * _u - 16 * _u) / 3.0
	for i in 3:
		var c := Rect2(x, y + i * (hc + 8 * _u), lado - 20 * _u, hc)
		if i >= ms.ativas.size():
			_caixa(c, Color(1, 1, 1, 0.025), Color(1, 1, 1, 0.08), 12, 1)
			if i == ms.ativas.size():
				_esc("Procure quem tem a insígnia da guilda sobre a cabeça.", Vector2(c.position.x, c.get_center().y), 13, Color(TINTA, 0.45), HORIZONTAL_ALIGNMENT_CENTER, c.size.x)
			continue
		var a: Dictionary = ms.ativas[i]
		var m: Dictionary = ms._m(a.id)
		var cn: Array = ms.conta(a)
		var ok: bool = cn[0] >= cn[1]
		_caixa(c, Color(0.16, 0.125, 0.085, 0.95), Color("#c99a3c") if ok else Color(0.54, 0.42, 0.24, 0.6), 12, 2 if ok else 1)
		_ic(m.ic, Vector2(c.position.x + 38 * _u, c.get_center().y), minf(60 * _u, hc * 0.72))
		var tx := c.position.x + 76 * _u
		_esc(m.t, Vector2(tx, c.position.y + 18 * _u), 16, AMBAR)
		_esc("%s · %s" % [ms.d.quem[ms.dono(a.id)].nome, ms.d.quem[ms.dono(a.id)].onde] if ok else m.alvo.o, Vector2(tx, c.position.y + 38 * _u), 13, TINTA)
		var by := c.end.y - 20 * _u
		if ok:
			_esc("Pronta! Volte ou entregue no quadro.", Vector2(tx, by), 13, Color("#a9e08a"))
		else:
			_barra(Rect2(tx, by - 4 * _u, 150 * _u, 8 * _u), float(cn[0]) / maxf(1.0, float(cn[1])), AMBAR, Color(0, 0, 0, 0.45))
			var rs: float = ms.resta(a)
			_esc("%d/%d" % cn + ("   %d:%02d" % [int(rs) / 60, int(rs) % 60] if rs >= 0.0 else ""), Vector2(tx + 160 * _u, by), 13, TINTA)
		var ac := "larga:" + str(a.id)
		_botao(Rect2(c.end.x - 88 * _u, c.end.y - 34 * _u, 78 * _u, 26 * _u), "Certeza?" if _arma == ac else "Largar", ac, false)
	# materiais
	var mx := x + lado
	_esc("Materiais", Vector2(mx, y + 8 * _u), 15, AMBAR)
	var ks: Array = ms.itens.keys().filter(func(k): return int(ms.itens[k]) > 0)
	var l := 40 * _u
	var cols := maxi(1, int((r.end.x - 16 * _u - mx) / (l + 6 * _u)))
	for i in mini(ks.size(), cols * 2):
		var c := Rect2(mx + (i % cols) * (l + 6 * _u), y + 24 * _u + (i / cols) * (l + 6 * _u), l, l)
		_caixa(c, Color(0, 0, 0, 0.28), Color(0.54, 0.42, 0.24, 0.5), 8, 1)
		_ic(ks[i], c.get_center(), l * 0.8)
		_esc(str(int(ms.itens[ks[i]])), Vector2(c.position.x, c.end.y - 9 * _u), 12, TINTA, HORIZONTAL_ALIGNMENT_RIGHT, l - 5 * _u)
	if ks.is_empty():
		_par("O que os monstros deixarem para as missões aparece aqui.", Rect2(mx, y + 24 * _u, r.end.x - 20 * _u - mx, 0), 12.5, Color(TINTA, 0.45))
	# coleção: o que falta fica em silhueta
	var y2 := y + 122 * _u
	var ca: Dictionary = ms.main.captura.d
	var tds: Array = ca.bichos.keys() + ca.peixes.keys().filter(func(k): return k != "bota")
	var tenho: int = tds.filter(func(k): return ms.colecao.has(k)).size()
	_esc("Coleção", Vector2(mx, y2), 15, AMBAR)
	_esc("%d/%d" % [tenho, tds.size()], Vector2(mx + _larg("Coleção", 15) + 10 * _u, y2 + _u), 12.5, Color(TINTA, 0.6))
	var cc := 5
	var lc := minf((r.end.x - 18 * _u - mx - (cc - 1) * 5 * _u) / cc, (r.end.y - 14 * _u - y2 - 14 * _u) / 4.0 - 5 * _u)
	for i in tds.size():
		var c := Rect2(mx + (i % cc) * (lc + 5 * _u), y2 + 14 * _u + (i / cc) * (lc + 5 * _u), lc, lc)
		var tenho1: bool = ms.colecao.has(tds[i])
		_caixa(c, Color(0, 0, 0, 0.28), Color(0.54, 0.42, 0.24, 0.55 if tenho1 else 0.22), 8, 1)
		_ic(ca.bichos[tds[i]].ic if ca.bichos.has(tds[i]) else tds[i], c.get_center(), lc * 0.84, Color.WHITE if tenho1 else Color(0, 0, 0, 0.42))


# ---------------------------------------------------------------- quadro da guilda
func _quadro() -> void:
	var w := minf(size.x * 0.92, 880 * _u)
	var h := minf(size.y * 0.92, 420 * _u)
	var r := Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h)
	_caixa(r, Color("#5b3a22"), Color("#2c1a0e"), 10, int(7 * _u))
	var n := int(h / (34 * _u))                               # tábuas e veios
	for i in range(1, n + 1):
		var yy := r.position.y + i * h / (n + 1)
		draw_line(Vector2(r.position.x + 8 * _u, yy), Vector2(r.end.x - 8 * _u, yy), Color(0.16, 0.09, 0.05, 0.55), 2.0 * _u, true)
		for j in 4:
			var xx := r.position.x + w * fposmod(0.17 * i + 0.27 * j, 0.9) + 14 * _u
			draw_line(Vector2(xx, yy - 13 * _u), Vector2(minf(xx + 70 * _u, r.end.x - 12 * _u), yy - 12 * _u), Color(0.80, 0.58, 0.36, 0.13), 1.5 * _u, true)
	_esc("Quadro da Guilda", Vector2(r.position.x, r.position.y + 26 * _u), 21, Color("#ffe2a4"), HORIZONTAL_ALIGNMENT_CENTER, w)
	_botao(Rect2(r.end.x - 116 * _u, r.position.y + 12 * _u, 98 * _u, 30 * _u), "Fechar", "fecha", false)
	var notas := []                                           # prontas primeiro, depois as em andamento e as abertas
	for a in ms.ativas:
		if ms.pronta(a):
			notas.push_front([a.id, "pronta"])
		else:
			notas.append([a.id, "ativa"])
	for k in 3:                                              # uma de cada pessoa por vez
		for q in ms.d.quem:
			var l: Array = ms.abertas(q)
			if k < l.size():
				notas.append([l[k], "aberta"])
	var cols := 3 if size.x > size.y * 1.2 else 2
	var g := 14 * _u
	var nw := (w - 36 * _u - g * (cols - 1)) / cols
	var nh := (h - 58 * _u - 18 * _u - g) / 2.0
	for i in mini(notas.size(), cols * 2):
		var m: Dictionary = ms._m(notas[i][0])
		var es: String = notas[i][1]
		var q: Dictionary = ms.d.quem[ms.dono(notas[i][0])]
		var p := r.position + Vector2(18 * _u + (i % cols) * (nw + g), 52 * _u + (i / cols) * (nh + g))
		var giro: float = [-0.018, 0.012, 0.022, 0.014, -0.02, 0.01][i % 6]
		draw_set_transform(p + Vector2(nw, nh) * 0.5, giro, Vector2.ONE)
		var c := Rect2(-nw * 0.5, -nh * 0.5, nw, nh)
		draw_rect(Rect2(c.position + Vector2(4, 6) * _u, c.size), Color(0, 0, 0, 0.35))
		draw_rect(c, PAPEL if es != "ativa" else Color("#d3c39c"))
		draw_rect(Rect2(c.position, Vector2(nw, 5 * _u)), Color(1, 1, 1, 0.18))
		draw_rect(Rect2(c.position.x, c.end.y - 6 * _u, nw, 6 * _u), Color(0.42, 0.28, 0.12, 0.16))
		if es == "pronta":
			draw_rect(c.grow(2 * _u), Color(1.0, 0.76, 0.28, 0.75 + 0.25 * sin(t * 4.0)), false, 3.0 * _u)
		draw_circle(Vector2(0, c.position.y + 8 * _u), 6 * _u, Color("#7c1f1a"), true, -1.0, true)
		draw_circle(Vector2(-1.6, c.position.y / _u + 6.2) * _u, 2.2 * _u, Color("#e88a7c"), true, -1.0, true)
		_ic(m.ic, c.position + Vector2(30, 42) * _u, 42 * _u)
		var tw := nw - 64 * _u
		_par(m.t, Rect2(c.position + Vector2(56, 22) * _u, Vector2(tw, 0)), 15.5, LETRA, 2)
		_par(m.alvo.o, Rect2(c.position + Vector2(12, 68) * _u, Vector2(nw - 24 * _u, 0)), 12.5, Color(LETRA, 0.86), 2)
		var by := c.end.y - 19 * _u
		if es == "ativa":
			var cn: Array = ms.conta(ms.ativa(notas[i][0]))
			_esc("Em andamento  %d/%d" % cn, Vector2(c.position.x + 12 * _u, by), 13, Color("#7a4a12"))
		elif es == "aberta":
			_esc("%s · %s" % [q.nome, q.onde], Vector2(c.position.x + 12 * _u, by), 12.5, Color("#7a1f16"))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if es == "pronta":
			_botao(Rect2(p + Vector2(nw * 0.5 - 56 * _u, nh - 38 * _u), Vector2(112, 30) * _u), "Entregar", "entrega:" + str(notas[i][0]))
	if notas.is_empty():
		_esc("Nenhum aviso pregado por enquanto.", Vector2(r.position.x, r.get_center().y), 16, Color("#ffe2a4"), HORIZONTAL_ALIGNMENT_CENTER, w)
