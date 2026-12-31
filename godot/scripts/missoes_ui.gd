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
var _aba := ""                       # diário: "" missões, "amigos" afinidade
const ROSA := Color("#f59ab0")
const Barra := preload("res://scripts/barra_ui.gd")
var _barras := {}                    # chave -> barra (shader); só existem com a tela aberta
var _pedidos := []                   # o _draw pede, o _process põe (não se cria nó no meio do desenho)
var _antes := {}                     # XP antes da entrega: {lv, xp}
const BATE := 0.62                    # na entrega, o Carimbo de Ouro desce e bate no cartão neste instante
var _bateu := false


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
		_entrega(id)


func _entrega(i: String) -> void:
	var lv: Node = ms.main.levels
	if lv:
		_antes = {"lv": int(lv.upadas()), "xp": float(lv.xp) / float(lv.precisa())}
	ms.entrega(i)
	_feito = true


func _poe_barras() -> void:
	for b in _barras.values():
		b.usado = false
	for p in _pedidos:
		var b = _barras.get(p.k)
		if b == null:
			b = Barra.new()
			b.cor(p.cor)
			add_child(b)
			_barras[p.k] = b
			if p.has("recebe"):
				b.recebe(p.recebe[0], p.recebe[1], p.recebe[2], p.recebe[3])
		b.poe(p.r, p.v, p.mais, p.ok)
		b.visible = true
	for k in _barras.keys():
		if not _barras[k].usado:
			_barras[k].queue_free()
			_barras.erase(k)
	_pedidos.clear()


func _barra(k: String, r: Rect2, v: float, mais: float, cor: String, ok := false, extra := {}) -> void:
	var p := {"k": k, "r": r, "v": v, "mais": mais, "cor": cor, "ok": ok}
	p.merge(extra)
	_pedidos.append(p)


func _process(dt: float) -> void:
	_poe_barras()
	t += dt
	if _feito and not _bateu and t >= BATE:
		_bateu = true
		var au := GameAudio.current
		if au:
			au.tone(150.0, 60.0, 0.16, 0.09, "sine")
			au._later(0.02, func(): au.tone(900.0, 500.0, 0.05, 0.02, "triangle"))
		if Input.has_method("vibrate_handheld"):
			Input.vibrate_handheld(45)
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
	elif a.begins_with("abre:"):
		ms.diario_aberta = a.substr(5)
		_arma = ""
	elif a == "aba":
		_aba = "" if _aba == "amigos" else "amigos"
		_arma = ""
	elif a.begins_with("ing:"):
		_poe_ing(a.substr(4))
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
		_entrega(id)
		t = 0.3


# ---------------------------------------------------------------- traços
func _larg(s: String, tam: float) -> float:
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam * _u)).x


func _esc(s: String, p: Vector2, tam: float, cor: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(f, p + Vector2(0, f.get_ascent(int(tam * _u)) * 0.5 - f.get_descent(int(tam * _u)) * 0.25 + tam * _u * 0.12), s, al, w, int(tam * _u), cor)


func _meio(s: String, p: Vector2, tam: float, cor: Color) -> void:
	_esc(s, p - Vector2(_larg(s, tam) * 0.5, 0), tam, cor)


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


func _coracao(c: Vector2, r: float, cor: Color, cheio := true) -> void:
	var pt := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pt.append(c + Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * r / 17.0)
	if cheio:
		draw_colored_polygon(pt, cor)
	pt.append(pt[0])
	draw_polyline(pt, Color(0.25, 0.08, 0.10, 0.9) if cheio else Color(cor, 0.7), maxf(1.0, 1.4 * _u), true)


func _coracoes(q: String, p: Vector2, r: float) -> float:   # um coração por nível; o do próximo enche aos poucos
	var n: int = ms.nivel(q)
	var tot: int = ms.d.afinidade.niveis.size() - 1
	var x := p.x
	for i in tot:
		var c := Vector2(x + r, p.y)
		if i < n:
			_coracao(c, r, ROSA)
		elif i == n:
			_coracao(c, r, Color(ROSA, 0.25))
			var k: float = ms.fracao(q)
			if k > 0.0:
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				_coracao(c, r * (0.35 + 0.65 * k), Color(ROSA, 0.85))
		else:
			_coracao(c, r, Color(1, 1, 1, 0.35), false)
		x += r * 2.35
	return x - p.x


func _rosto(q: String, c: Vector2, l: float) -> void:     # rosto do personagem; sem rosto, a inicial
	if ms.rosto(q, "indiferente") != null:
		_moldura(Rect2(c - Vector2(l, l) * 0.5, Vector2(l, l)), q, "alegre" if ms.nivel(q) >= 2 else "indiferente")
		return
	draw_circle(c, l * 0.5 + 2 * _u, Color("#c99a3c"), true, -1.0, true)
	draw_circle(c, l * 0.5, Color(0.16, 0.12, 0.08), true, -1.0, true)
	_esc(str(ms.d.quem[q].nome).trim_prefix("Seu ").substr(0, 1), Vector2(c.x - l, c.y), l * 0.5 / _u, AMBAR, HORIZONTAL_ALIGNMENT_CENTER, l * 2.0)


# prêmios em linha: moedas, experiência e poções
func _premios(m: Dictionary, p: Vector2, cor: Color) -> void:
	var x := p.x
	draw_texture_rect(_moeda, Rect2(x, p.y - 10 * _u, 20 * _u, 20 * _u), false)
	x += 24 * _u
	_esc(str(int(m.moedas)), Vector2(x, p.y), 15, cor)
	x += _larg(str(int(m.moedas)), 15) + 16 * _u
	if _feito and not _antes.is_empty():               # na recompensa, a barra de XP mostra o ganho entrando
		var lv: Node = ms.main.levels
		_esc("XP", Vector2(x, p.y), 15, Color("#8fe07a"))
		x += _larg("XP", 15) + 8 * _u
		var bw := (104 if m.has("presente") else 150) * _u      # com presente, a barra encolhe para caber tudo
		var agora := float(lv.xp) / float(lv.precisa())
		_barra("premio_xp", Rect2(x, p.y - 7 * _u, bw, 14 * _u), agora, 0.0, "verde", false, {"recebe": [float(_antes.xp), float(m.xp), int(lv.upadas()) > int(_antes.lv), agora]})
		x += bw + 8 * _u
		_esc("+%d%%" % int(round(float(m.xp) * 100.0)), Vector2(x, p.y), 13.5, Color("#a9f09a"))
		x += _larg("+00%", 13.5) + 14 * _u
	else:
		var xt := "XP" if m.has("presente") else "Experiência"     # com presente, a linha precisa de espaço
		_esc(xt, Vector2(x, p.y), 14, cor)
		x += _larg(xt, 14) + 14 * _u
	for k in m.get("premio", {}):
		draw_texture_rect(load("res://assets/ui/inv/it_%s.png" % k), Rect2(x, p.y - 12 * _u, 24 * _u, 24 * _u), false)
		x += 26 * _u
		_esc("x%d" % int(m.premio[k]), Vector2(x, p.y), 14, cor)
		x += _larg("x0", 14) + 12 * _u
	if m.has("presente"):                                # o presente único, com brilho
		draw_circle(Vector2(x + 14 * _u, p.y), 16 * _u, Color(1.0, 0.82, 0.4, 0.22), true, -1.0, true)
		draw_texture_rect(ms.icone(str(m.presente.k)), Rect2(x, p.y - 14 * _u, 28 * _u, 28 * _u), false)
		x += 36 * _u
	_coracao(Vector2(x + 9 * _u, p.y), 9 * _u, ROSA)
	x += 22 * _u
	_esc("+%d" % ms.xp_afin(id), Vector2(x, p.y), 14, ROSA)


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
		"mistura":
			_mistura()
		_:
			_conversa()


# ---------------------------------------------------------------- conversa
func _conversa() -> void:
	var q: Dictionary = ms.d.quem[ms.dono(id)]
	var m: Dictionary = ms._m(id)
	var qq: String = ms.dono(id)
	var tem_rosto: bool = ms.rosto(qq, "indiferente") != null
	var h := (176.0 if modo != "cheio" else 118.0) * _u
	var P := h - 24 * _u
	var w := minf(size.x * (0.86 if tem_rosto else 0.80), (700.0 * _u + (P + 14 * _u if tem_rosto else 0.0)))
	var r := Rect2((size.x - w) * 0.5, size.y - h - 12 * _u, w, h)
	_caixa(r, Color(0.043, 0.082, 0.063, 0.97), Color("#c99a3c"), 14)
	var x := r.position.x + 18 * _u
	var y := r.position.y + 20 * _u
	if tem_rosto:                                       # o rosto fica dentro da caixa, sem cobrir ninguém na cena
		var ex := "satisfeito" if _feito else "indiferente"
		_moldura(Rect2(r.position.x + 12 * _u, r.position.y + 12 * _u, P, P), qq, ex)
		x += P + 6 * _u
	w = r.end.x - x + 18 * _u
	_esc(q.nome, Vector2(x, y), 17, Color("#e8c46a"))
	var qx := x + _larg(q.nome, 17) + 12 * _u
	var cw := _coracoes(ms.dono(id), Vector2(qx, y), 7 * _u)
	_esc(ms.nome_nivel(ms.dono(id)), Vector2(qx + cw + 6 * _u, y), 12, Color(ROSA, 0.9))
	_esc(q.onde, Vector2(x, y), 12, Color(TINTA, 0.55), HORIZONTAL_ALIGNMENT_RIGHT, r.end.x - 18 * _u - x)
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
		_carimba(c, m.has("presente"))
		_botao(Rect2(r.end.x - 138 * _u, by, 120 * _u, 34 * _u), "Receber", "fecha")
	else:
		_botao(Rect2(r.end.x - 138 * _u, by, 120 * _u, 34 * _u), "Aceitar", "sim")
		_botao(Rect2(r.end.x - 270 * _u, by, 122 * _u, 34 * _u), "Agora não", "nao", false)


# o Carimbo de Ouro desce, bate e sobe; fica a marca de tinta (na 20ª missão, o selo dourado)
func _carimba(c: Rect2, ouro: bool) -> void:
	var p := Vector2(c.end.x - 62 * _u, c.get_center().y)
	var l := 74 * _u
	if t >= BATE:                                           # a marca, com um pulo no instante da batida
		var k := clampf((t - BATE) / 0.18, 0.0, 1.0)
		var e := lerpf(1.25, 1.0, k)
		draw_set_transform(p, deg_to_rad(-11.0), Vector2(e, e))
		if ouro:
			draw_circle(Vector2.ZERO, l * 0.62, Color(1.0, 0.82, 0.4, 0.18 + 0.08 * sin(t * 3.0)), true, -1.0, true)
		draw_texture_rect(ms.icone("selo_ouro" if ouro else "marca_selo"), Rect2(-l * 0.5, -l * 0.5, l, l), false, Color(1, 1, 1, 0.95 if ouro else 0.82))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	var desce := clampf((t - 0.22) / (BATE - 0.22), 0.0, 1.0)
	var sobe := clampf((t - BATE - 0.08) / 0.4, 0.0, 1.0)
	if desce <= 0.0 or sobe >= 1.0:
		return
	var alto := (1.0 - desce * desce) * 120.0 * _u + sobe * sobe * 90.0 * _u
	var a := minf(1.0, desce * 3.0) * (1.0 - sobe)
	var lc := 96 * _u
	draw_texture_rect(ms.icone("carimbo_ouro"), Rect2(p.x - lc * 0.5, p.y - lc * 0.86 - alto, lc, lc), false, Color(1, 1, 1, a))


# ---------------------------------------------------------------- mistura (Zaira 19)
var _ing: Array = []                  # ingredientes na ordem em que aparecem
var _pos: Array = []                  # o que já foi para o caldeirão
var _puf := -9.0                      # errou: fumaça
var _ok_t := -9.0


func _poe_ing(k: String) -> void:
	if _ok_t > 0.0 or k in _pos:
		return
	var ordem: Array = ms._m(id).alvo.ordem
	_pos.append(k)
	var au := GameAudio.current
	if ordem[_pos.size() - 1] != k:
		_pos.clear()
		_puf = t
		if au:
			au.tone(220.0, 110.0, 0.3, 0.08, "sawtooth")
	elif _pos.size() == ordem.size():
		_ok_t = t
		ms.misturou(id)
		if au:
			for i in 4:
				au._later(i * 0.1, au.tone.bind([523.0, 659.0, 784.0, 1046.0][i], [523.0, 659.0, 784.0, 1046.0][i], 0.16, 0.05, "triangle"))
	elif au:
		au.tone(440.0 + 110.0 * _pos.size(), 660.0 + 110.0 * _pos.size(), 0.1, 0.04, "sine")


func _mistura() -> void:
	var m: Dictionary = ms._m(id)
	if _ing.is_empty():
		_ing = (m.alvo.ordem as Array).duplicate()
		seed(hash(id))
		_ing.shuffle()
		randomize()
	var w := minf(size.x * 0.86, 760 * _u)
	var h := minf(size.y * 0.9, 380 * _u)
	var r := Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h)
	_caixa(r, Color(0.10, 0.075, 0.055, 0.97), Color("#8a6a3e"), 18)
	var x := r.position.x + 22 * _u
	_esc(m.t, Vector2(x, r.position.y + 30 * _u), 21, AMBAR)
	_par(m.meio, Rect2(x, r.position.y + 44 * _u, w - 44 * _u, 0), 14, Color(TINTA, 0.85))
	var c := Vector2(r.get_center().x, r.position.y + h * 0.50)       # o caldeirão, que borbulha
	var bolha := 0.5 + 0.5 * sin(t * 5.0)
	var cor := Color(0.62, 0.35, 0.95, 0.35) if _ok_t < 0.0 else Color(1.0, 0.8, 0.3, 0.45)
	draw_circle(c + Vector2(0, -8 * _u), 52 * _u + 4 * _u * bolha, cor, true, -1.0, true)
	_ic("caldeirao", c, 96 * _u)
	if t - _puf < 0.9:                                   # puf! fumaça cinza
		var k := (t - _puf) / 0.9
		for i in 6:
			var g := i * TAU / 6.0
			draw_circle(c + Vector2(cos(g) * 40 * _u * k, -30 * _u - 50 * _u * k + sin(g) * 18 * _u), (18 + 16 * k) * _u, Color(0.6, 0.6, 0.62, 0.6 * (1.0 - k)), true, -1.0, true)
		_meio("Puf! Ordem errada.", c + Vector2(0, -70 * _u), 16, Color("#e8ddc8"))
	for i in _pos.size():                                  # o que já entrou, em fila acima do caldeirão
		_ic(_pos[i], c + Vector2((i - (_pos.size() - 1) * 0.5) * 34 * _u, -62 * _u), 30 * _u)
	var l := 64 * _u
	var passo := l + 14 * _u                               # cada ingrediente tem espaço para o nome embaixo
	for k in _ing:
		passo = maxf(passo, _larg(str(ms.d.itens.get(k, "")), 10.5) + 14 * _u)
	var y := r.end.y - l - 62 * _u
	var x0 := r.get_center().x - ((_ing.size() - 1) * passo) * 0.5 - l * 0.5
	for i in _ing.size():
		var b := Rect2(x0 + i * passo, y, l, l)
		var usado: bool = _ing[i] in _pos
		_caixa(b, Color(0, 0, 0, 0.3), Color(0.79, 0.60, 0.24, 0.25 if usado else 0.7), 10, 1)
		_ic(_ing[i], b.get_center(), l * 0.78, Color(1, 1, 1, 0.3 if usado else 1.0))
		_meio(str(ms.d.itens.get(_ing[i], "")), Vector2(b.get_center().x, b.end.y + 14 * _u), 10.5, Color(TINTA, 0.7))
		if not usado and _ok_t < 0.0:
			_hit.append([b, "ing:" + str(_ing[i])])
	if _ok_t > 0.0:
		_meio("Deu certo! Volte a falar com a Zaira.", Vector2(r.get_center().x, r.end.y - 22 * _u), 15, Color("#a9e08a"))
	_botao(Rect2(r.end.x - 138 * _u, r.position.y + 12 * _u, 120 * _u, 34 * _u), "Fechar", "fecha")


# ---------------------------------------------------------------- diário
func _diario() -> void:
	var w := minf(size.x * 0.90, 880 * _u)
	var h := minf(size.y * 0.94, 430 * _u)
	var r := Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h)
	_caixa(r, Color(0.10, 0.075, 0.055, 0.97), Color("#8a6a3e"), 18)
	var x := r.position.x + 20 * _u
	_esc("Diário", Vector2(x, r.position.y + 26 * _u), 22, AMBAR)
	var nf: int = ms.feitas.size()
	_esc("%d %s" % [nf, "missão cumprida" if nf == 1 else "missões cumpridas"], Vector2(x + _larg("Diário", 22) + 16 * _u, r.position.y + 28 * _u), 13, Color(TINTA, 0.6))
	_botao(Rect2(r.end.x - 114 * _u, r.position.y + 10 * _u, 98 * _u, 32 * _u), "Fechar", "fecha", false)
	_botao(Rect2(r.end.x - 252 * _u, r.position.y + 10 * _u, 128 * _u, 32 * _u), "Missões" if _aba == "amigos" else "Amizades", "aba", false)
	if _aba == "amigos":
		_amigos(r)
		return
	var lado := w * 0.62
	var y := r.position.y + 52 * _u
	var alto := r.end.y - 14 * _u - y
	var g := 10 * _u
	var hg := alto * 0.60
	var hp := alto - hg - g
	# a missão aberta em cima, as outras embaixo
	var ids: Array = ms.ativas.map(func(a): return str(a.id))
	if not ms.diario_aberta in ids:
		ms.diario_aberta = ids[0] if not ids.is_empty() else ""
	var outras: Array = ids.filter(func(i): return i != ms.diario_aberta)
	var cg := Rect2(x, y, lado - 20 * _u, hg)
	if ms.diario_aberta == "":
		_caixa(cg, Color(1, 1, 1, 0.025), Color(1, 1, 1, 0.08), 14, 1)
		_esc("Procure quem tem a insígnia da guilda sobre a cabeça.", Vector2(cg.position.x, cg.get_center().y), 14, Color(TINTA, 0.45), HORIZONTAL_ALIGNMENT_CENTER, cg.size.x)
	else:
		_cartao_grande(cg, ms.ativa(ms.diario_aberta))
	var pw := (cg.size.x - g) * 0.5
	var vazio := true
	for i in 2:
		var c := Rect2(x + i * (pw + g), y + hg + g, pw, hp)
		if i < outras.size():
			_cartao_pequeno(c, ms.ativa(outras[i]))
		else:
			_caixa(c, Color(1, 1, 1, 0.025), Color(1, 1, 1, 0.08), 12, 1)
			if vazio and ms.diario_aberta != "":
				_par("Procure quem tem a insígnia da guilda sobre a cabeça.", Rect2(c.position + Vector2(16, 0) * _u + Vector2(0, c.size.y * 0.5 - 16 * _u), Vector2(c.size.x - 32 * _u, 0)), 12.5, Color(TINTA, 0.45), 2)
			vazio = false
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
	var tds: Array = ca.bichos.keys() + ca.peixes.keys().filter(func(k): return not ca.peixes[k].get("missao", false))
	var tenho: int = tds.filter(func(k): return ms.colecao.has(k)).size()
	_esc("Coleção", Vector2(mx, y2), 15, AMBAR)
	_esc("%d/%d" % [tenho, tds.size()], Vector2(mx + _larg("Coleção", 15) + 10 * _u, y2 + _u), 12.5, Color(TINTA, 0.6))
	var cc := maxi(5, ceili(tds.size() / 4.0))            # quatro fileiras: com mais bichos e peixes, mais colunas
	var lc := minf((r.end.x - 18 * _u - mx - (cc - 1) * 5 * _u) / cc, (r.end.y - 14 * _u - y2 - 14 * _u) / 4.0 - 5 * _u)
	for i in tds.size():
		var c := Rect2(mx + (i % cc) * (lc + 5 * _u), y2 + 14 * _u + (i / cc) * (lc + 5 * _u), lc, lc)
		var tenho1: bool = ms.colecao.has(tds[i])
		_caixa(c, Color(0, 0, 0, 0.28), Color(0.54, 0.42, 0.24, 0.55 if tenho1 else 0.22), 8, 1)
		_ic(ca.bichos[tds[i]].ic if ca.bichos.has(tds[i]) else tds[i], c.get_center(), lc * 0.84, Color.WHITE if tenho1 else Color(0, 0, 0, 0.42))


# rosto do NPC numa moldura dourada; sem rosto, o ícone da missão no lugar
func _moldura(r: Rect2, q: String, ex: String, ic := "") -> void:
	_caixa(r, Color(0.20, 0.15, 0.10), Color("#d9a441"), 12, int(maxf(2.0, 2.5 * _u)))
	var tx: Texture2D = ms.rosto(q, ex)
	var dentro := r.grow(-3.0 * _u)
	if tx == null:
		if ic != "":
			_ic(ic, dentro.get_center(), dentro.size.y * 0.78)
		return
	var fundo := dentro.grow(-1.0)                       # luz suave atrás do rosto
	draw_circle(fundo.get_center() + Vector2(0, -fundo.size.y * 0.08), fundo.size.y * 0.44, Color(1.0, 0.82, 0.5, 0.10), true, -1.0, true)
	var ts := tx.get_size()
	var k := dentro.size.y / ts.y                         # altura cheia, base do busto no pé
	var lw := dentro.size.x / k                           # quanto da largura cabe
	var src := Rect2((ts.x - minf(ts.x, lw)) * 0.5, 0, minf(ts.x, lw), ts.y)
	var dw := src.size.x * k
	draw_texture_rect_region(tx, Rect2(dentro.position.x + (dentro.size.x - dw) * 0.5, dentro.position.y, dw, dentro.size.y), src)


func _cartao_grande(c: Rect2, a: Dictionary) -> void:
	var m: Dictionary = ms._m(a.id)
	var q: String = ms.dono(a.id)
	var qd: Dictionary = ms.d.quem[q]
	var cn: Array = ms.conta(a)
	var ok: bool = cn[0] >= cn[1]
	_caixa(c, Color(0.16, 0.125, 0.085, 0.95), Color("#c99a3c") if ok else Color(0.54, 0.42, 0.24, 0.7), 14, 2 if ok else 1)
	var pad := 12 * _u
	var P := minf(c.size.y * 0.56, 138 * _u)
	var tem_rosto: bool = ms.rosto(q, "indiferente") != null
	_moldura(Rect2(c.position + Vector2(pad, pad), Vector2(P, P)), q, ms.expressao(a), m.ic)
	var tx := c.position.x + pad * 2 + P
	var tw := c.end.x - pad - tx
	_esc(m.t, Vector2(tx, c.position.y + pad + 12 * _u), 19, AMBAR)
	_esc("%s · %s" % [qd.nome, qd.onde], Vector2(tx, c.position.y + pad + 34 * _u), 12.5, Color(TINTA, 0.62))
	_par("“%s”" % str(m.meio), Rect2(tx, c.position.y + pad + 48 * _u, tw, 0), 13.5, Color("#fff3d6"), 3)
	# linha de baixo: ícone, objetivo, barras, moedas e Largar
	var yb := c.position.y + pad + P + 8 * _u
	var I := c.end.y - pad - yb
	var ix := c.position.x + pad
	if tem_rosto:
		var ib := Rect2(ix, yb, I, I)
		_caixa(ib, Color(0.06, 0.045, 0.03, 0.9), Color(0.79, 0.60, 0.24, 0.55), 10, 1)
		_ic(m.ic, ib.get_center(), I * 0.8)
		ix += I + 14 * _u
	var dir := 108 * _u                                    # moedas e botão
	var bx := ix
	var bw := c.end.x - pad - dir - bx - 46 * _u
	var y1 := yb + I * 0.22
	var ob: String = m.alvo.o if not ok else "Pronta! Entregue a %s ou no quadro." % qd.nome
	var fo := clampf(13.5 * (bw + 30 * _u) / maxf(1.0, _larg(ob, 13.5)), 10.5, 13.5)
	_esc(ob, Vector2(bx, y1 - 8 * _u), fo, TINTA if not ok else Color("#a9e08a"))
	var rs: float = ms.resta(a)
	_barra("g_prog", Rect2(bx, y1 + 4 * _u, bw, 14 * _u), float(cn[0]) / maxf(1.0, float(cn[1])), 0.0, "ambar", ok)
	_esc("%d/%d" % cn, Vector2(bx + bw + 8 * _u, y1 + 11 * _u), 14, AMBAR)
	if rs >= 0.0:
		_esc("%d:%02d" % [int(rs) / 60, int(rs) % 60], Vector2(bx + bw + 8 * _u, y1 - 8 * _u), 12, Color(TINTA, 0.8))
	var y2 := yb + I * 0.74
	_esc("XP", Vector2(bx, y2), 15, Color("#8fe07a"))
	var xw := _larg("XP", 15) + 8 * _u
	var lv: Node = ms.main.levels
	var atual := float(lv.xp) / float(lv.precisa()) if lv else 0.0
	_barra("g_xp", Rect2(bx + xw, y2 - 7 * _u, bw - xw, 14 * _u), atual, float(m.xp), "verde")
	_esc("+%d%%" % int(round(float(m.xp) * 100.0)), Vector2(bx + bw + 8 * _u, y2), 13.5, Color("#a9f09a"))
	var rx := c.end.x - pad - dir
	draw_texture_rect(_moeda, Rect2(rx + 26 * _u, y1 - 3 * _u - 11 * _u, 22 * _u, 22 * _u), false)
	_esc(str(int(m.moedas)), Vector2(rx + 54 * _u, y1 - 3 * _u), 16, TINTA)
	var ac := "larga:" + str(a.id)
	_botao(Rect2(rx, y2 - 15 * _u, dir, 30 * _u), "Certeza?" if _arma == ac else "Largar", ac, false)


func _cartao_pequeno(c: Rect2, a: Dictionary) -> void:
	var m: Dictionary = ms._m(a.id)
	var q: String = ms.dono(a.id)
	var cn: Array = ms.conta(a)
	var ok: bool = cn[0] >= cn[1]
	var on: bool = _alvo == "abre:" + str(a.id)
	_caixa(c, Color(0.19, 0.15, 0.10, 0.95) if on else Color(0.16, 0.125, 0.085, 0.95), Color("#c99a3c") if ok else Color(0.54, 0.42, 0.24, 0.6), 12, 2 if ok else 1)
	var pad := 10 * _u
	var P := minf(c.size.y - pad * 2, 86 * _u)
	var pr := Rect2(c.position + Vector2(pad, (c.size.y - P) * 0.5), Vector2(P, P))
	_moldura(pr, q, ms.expressao(a), m.ic)
	if ms.rosto(q, "indiferente") != null:               # o ícone da missão no canto do rosto
		var b := P * 0.46
		var ib := Rect2(pr.end - Vector2(b * 0.62, b * 0.62), Vector2(b, b))
		_caixa(ib, Color(0.06, 0.045, 0.03, 0.95), Color(0.79, 0.60, 0.24, 0.7), 8, 1)
		_ic(m.ic, ib.get_center(), b * 0.8)
	var tx := pr.end.x + 20 * _u
	var tw := c.end.x - pad - tx
	var th := _par(m.t, Rect2(tx, c.position.y + pad, tw, 0), 14, AMBAR, 2)
	var st := "Pronta para entregar!" if ok else "%d/%d" % cn
	var fs := clampf(13.0 * tw / maxf(1.0, _larg(st, 13)), 10.0, 13.0)
	_esc(st, Vector2(tx, minf(c.position.y + pad + th + 12 * _u, c.end.y - pad - 30 * _u)), fs, Color("#a9e08a") if ok else TINTA)
	_barra("p_" + str(a.id), Rect2(tx, c.end.y - pad - 13 * _u, tw, 11 * _u), float(cn[0]) / maxf(1.0, float(cn[1])), 0.0, "ambar", ok)
	_hit.append([c, "abre:" + str(a.id)])


# ---------------------------------------------------------------- amizades
func _amigos(r: Rect2) -> void:
	var qs: Array = ms.d.quem.keys()
	var x0 := r.position.x + 20 * _u
	var y0 := r.position.y + 54 * _u
	var cols := 2
	var g := 10 * _u
	var cw := (r.size.x - 40 * _u - g) / cols
	var lin := maxi(1, int(ceil(qs.size() / float(cols))))
	var ch := minf(96 * _u, (r.end.y - 16 * _u - y0 - g * (lin - 1)) / lin)
	for i in qs.size():
		var q: String = qs[i]
		var c := Rect2(x0 + (i % cols) * (cw + g), y0 + (i / cols) * (ch + g), cw, ch)
		var sobe: bool = ms._subiu.get("q", "") == q and ms.t - float(ms._subiu.get("t", -99.0)) < 8.0
		_caixa(c, Color(0.16, 0.125, 0.085, 0.95), Color(ROSA, 0.6 + 0.4 * sin(t * 4.0)) if sobe else Color(0.54, 0.42, 0.24, 0.55), 12, 2 if sobe else 1)
		var l := minf(ch - 18 * _u, 64 * _u)
		_rosto(q, Vector2(c.position.x + 12 * _u + l * 0.5, c.get_center().y), l)
		var tx := c.position.x + 24 * _u + l
		var qd: Dictionary = ms.d.quem[q]
		_esc(qd.nome, Vector2(tx, c.position.y + 17 * _u), 16, AMBAR)
		_esc(ms.nome_nivel(q), Vector2(tx + _larg(qd.nome, 16) + 10 * _u, c.position.y + 18 * _u), 13, ROSA)
		_coracoes(q, Vector2(tx, c.get_center().y + 2 * _u), 8 * _u)
		var n: int = ms.nivel(q)
		var nv: Array = ms.d.afinidade.niveis
		var feitas := 0
		for k in ms.feitas:
			feitas += 1 if ms.dono(str(k)) == q else 0
		var pe := "%d/%d missões" % [feitas, qd.m.filter(func(m): return not m.get("falta", false)).size()]
		if n < nv.size() - 1:
			_esc("%s · próximo presente em %d" % [pe, int(nv[n + 1][0]) - int(ms.afin.get(q, 0))], Vector2(tx, c.end.y - 16 * _u), 12, Color(TINTA, 0.7))
			var pr: Dictionary = ms.d.afinidade.presentes[n + 1]
			var px := c.end.x - 12 * _u
			for k in pr:
				px -= 26 * _u
				if k == "moedas":
					draw_texture_rect(_moeda, Rect2(px, c.position.y + 8 * _u, 20 * _u, 20 * _u), false)
				else:
					draw_texture_rect(load("res://assets/ui/inv/it_%s.png" % k), Rect2(px - 2 * _u, c.position.y + 6 * _u, 24 * _u, 24 * _u), false)
		else:
			_esc("%s · amizade completa" % pe, Vector2(tx, c.end.y - 16 * _u), 12, Color(ROSA, 0.9))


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
