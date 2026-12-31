extends "res://scripts/loja_ui.gd"
# A tela da Albi: nível, pontos e os três caminhos de habilidades (regras em albi_habil.gd). Desenha na tela da mochila (inv_ui.gd, modo "albi").
const Habil := preload("res://scripts/albi_habil.gd")
var albi
var qual := "gota2"
var _im := {}
var _rosto: Texture2D
var _brilho := {}                          # habilidade -> hora em que subiu
var _acerta := false                       # espera o segundo toque de "Refazer"
var _acerta_t := 0.0


func _init(u: InvUi) -> void:
	ui = u
	loot = u.loot
	_rosto = load("res://assets/albi/icone.png")
	for k in Habil.LISTA.keys() + ["controle", "ataque", "protecao", "companheira"]:
		_im[k] = load("res://assets/albi/hab/%s.png" % k)


func abre() -> void:
	_acerta = false


func desenha(vs: Vector2) -> void:
	var h = albi.hab
	var W := minf(668.0, vs.x - 16.0)
	var H := 300.0
	var P := Vector2(roundf((vs.x - W) / 2.0), roundf((vs.y - H) / 2.0))
	var pr := Rect2(P, Vector2(W, H))
	ui._hit(pr, "panel")
	ui._panel(pr, "ALBI", 13 * TZ, Color("#f1d58b"), 19.0, 0.10, false)
	var x0 := P.x + 24.0
	var y0 := P.y + 31.0
	var fim := P.y + H - 22.0
	# ---- ela
	var cw := 118.0
	ui.root.draw_texture_rect(_rosto, Rect2(x0 + (cw - 92.0) / 2.0, y0, 92, 92), false)
	_txt("%s · nível %d" % [albi.fase()[1], albi.nivel], x0, y0 + 95.0, 18, 10.5, CLARO, HORIZONTAL_ALIGNMENT_CENTER, cw)
	var b := Rect2(x0 + 4.0, y0 + 116.0, cw - 8.0, 11.0)
	ui.root.draw_rect(b, Color("#604020"))
	ui.root.draw_rect(b.grow(-1), Color("#140d07"))
	var q := Rect2(b.position + Vector2(2, 2), Vector2((b.size.x - 4.0) * (1.0 if albi.nivel >= Levels.MAXLV else float(albi.xp)), b.size.y - 4.0))
	if q.size.x > 0.5:
		ui._vgrad(ui.root, q, [[0, Color("#fff0b8")], [0.5, Color("#f0b840")], [1, Color("#b06a18")]])
	var pts: int = h.pontos()
	var pb := Rect2(x0 + 4.0, y0 + 135.0, cw - 8.0, 24.0)
	ui._box(pb)
	ui._two(pb, "Pontos: ", str(pts), 11)
	var tem_c: bool = albi.nivel >= albi.CONTROLE_NIVEL
	ui.root.draw_texture_rect(_im.controle, Rect2(x0 + 4.0, y0 + 168.0, 40, 40), false, Color.WHITE if tem_c else Color(0.42, 0.42, 0.48, 0.8))
	_txt("Controle", x0 + 50.0, y0 + 170.0, 18, 10, CLARO if tem_c else OURO)
	_txt("%d slimes" % h.quantas() if tem_c else "nível %d" % albi.CONTROLE_NIVEL, x0 + 50.0, y0 + 187.0, 18, 9.5, Color("#9fd8cf") if tem_c else OURO)
	if h.gasto() > 0:
		if _acerta and ui._clock - _acerta_t > 2.6:
			_acerta = false
		var s := "Toque de novo" if _acerta else "Refazer pontos"
		_txt(s, x0, fim - 21.0, 20, 9.5, Color("#ff9d5c") if _acerta else OURO, HORIZONTAL_ALIGNMENT_CENTER, cw)
		ui._hit(Rect2(x0, fim - 28.0, cw, 30), "refaz")
	# ---- os três caminhos
	var x := x0 + cw + 10.0
	ui.root.draw_line(Vector2(x - 5.0, y0), Vector2(x - 5.0, fim), Color(OURO, 0.3), 1.0)
	var co := 86.0
	for c in 3:
		var cor: Color = Habil.CAMINHOS[c][2]
		var cx := x + co * (c + 0.5)
		ui.root.draw_texture_rect(_im[Habil.CAMINHOS[c][0]], Rect2(cx - 11.0, y0 - 3.0, 22, 22), false)
		_txt(Habil.CAMINHOS[c][1], cx - co / 2.0, y0 + 18.0, 14, 9.5, cor, HORIZONTAL_ALIGNMENT_CENTER, co)
		var ks: Array = Habil.LISTA.keys().filter(func(k): return Habil.LISTA[k][1] == c)
		ks.sort_custom(func(a, d): return Habil.LISTA[a][2] < Habil.LISTA[d][2])
		var alt := (fim - y0 - 34.0) / 4.0
		for i in 4:
			var k: String = ks[i]
			var ce := Vector2(cx, y0 + 34.0 + alt * i + 21.0)
			if i < 3:                                 # o fio até a próxima
				var on: bool = h.aberta(ks[i + 1])
				ui.root.draw_line(ce + Vector2(0, 19), ce + Vector2(0, alt - 19.0), Color(cor, 0.85) if on else Color(0.45, 0.38, 0.28, 0.5), 2.0)
			_casa(k, ce, cor, h)
	# ---- a escolhida
	x += co * 3.0 + 8.0
	var w := P.x + W - 24.0 - x
	ui.root.draw_line(Vector2(x - 6.0, y0), Vector2(x - 6.0, fim), Color(OURO, 0.3), 1.0)
	_detalhe(Rect2(x, y0, w, fim - y0), h, pts)


func _casa(k: String, c: Vector2, cor: Color, h) -> void:
	var r: int = int(h.g.get(k, 0))
	var on: bool = h.aberta(k)
	var R := 20.0
	var rt := ui.root
	if k == qual:
		rt.draw_circle(c, R + 4.0, Color(cor, 0.30), true, -1.0, true)
	rt.draw_circle(c, R, Color("#0d1512"), true, -1.0, true)
	rt.draw_circle(c, R - 1.0, Color(cor, 0.20 if r > 0 else 0.05), true, -1.0, true)
	rt.draw_texture_rect(_im[k], Rect2(c - Vector2(16, 16), Vector2(32, 32)), false, Color.WHITE if r > 0 else (Color(0.72, 0.72, 0.76, 0.92) if on else Color(0.32, 0.33, 0.38, 0.75)))
	rt.draw_arc(c, R, 0, TAU, 40, Color(0.36, 0.27, 0.17), 2.6, true)
	for i in Habil.GRAUS:                             # o anel enche em cinco gomos
		var a := -PI / 2.0 + TAU * i / Habil.GRAUS + 0.09
		rt.draw_arc(c, R, a, a + TAU / Habil.GRAUS - 0.18, 10, cor if i < r else Color(0.10, 0.08, 0.06, 0.85), 2.6, true)
	var u: float = ui._clock - float(_brilho.get(k, -9.0))
	if u < 0.6:
		rt.draw_arc(c, R + 26.0 * u, 0, TAU, 40, Color(cor, 1.0 - u / 0.6), 3.0, true)
	ui._hit(Rect2(c - Vector2(25, 25), Vector2(50, 50)), "hab_" + k)


func _detalhe(r: Rect2, h, pts: int) -> void:
	var L: Array = Habil.LISTA[qual]
	var cor: Color = Habil.CAMINHOS[L[1]][2]
	var g: int = int(h.g.get(qual, 0))
	ui.root.draw_texture_rect(_im[qual], Rect2(r.position.x + r.size.x / 2.0 - 33.0, r.position.y - 2.0, 66, 66), false)
	_txt(L[0], r.position.x, r.position.y + 66.0, 20, 11.5, CLARO, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_txt("Grau %d de %d" % [g, Habil.GRAUS], r.position.x, r.position.y + 85.0, 16, 9.5, cor, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var y := r.position.y + 106.0
	_paragrafo(Habil.texto(qual, g), Rect2(r.position.x, y, r.size.x, 50), 9.5, CLARO if g > 0 else Color("#c9c2ae"))
	if g > 0 and g < Habil.GRAUS:
		y += ui.font.get_multiline_string_size(Habil.texto(qual, g), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(round(9.5 * TZ))).y + 5.0
		_paragrafo("Próximo: " + Habil.texto(qual, g + 1), Rect2(r.position.x, y, r.size.x, 50), 9, Color("#9fd8cf"))
	var bt := Rect2(r.position.x + 4.0, r.end.y - 29.0, r.size.x - 8.0, 29)
	if g >= Habil.GRAUS:
		_txt("No máximo!", bt.position.x, bt.position.y, 29, 11, cor, HORIZONTAL_ALIGNMENT_CENTER, bt.size.x)
	elif not h.aberta(qual):
		var falta: int = int(Habil.PEDE[L[2]]) - h.no_caminho(L[1])
		var s := "Faltam %d graus em %s" % [falta, Habil.CAMINHOS[L[1]][1]] if falta > 1 else ("Falta 1 grau em %s" % Habil.CAMINHOS[L[1]][1] if falta == 1 else "Abre no nível %d" % albi.CONTROLE_NIVEL)
		_txt(s, bt.position.x, bt.position.y, 29, 9.5, OURO, HORIZONTAL_ALIGNMENT_CENTER, bt.size.x)
	else:
		var n: int = h.custo(qual)
		_botao(bt, "Aprender · %d ponto%s" % [n, "s" if n > 1 else ""], "aprende", pts >= n)


func clica(id: String) -> void:
	if id.begins_with("hab_"):
		qual = id.substr(4)
		ui._tone(620, 760, 0.05, 0.02)
	elif id == "aprende":
		if albi.hab.aprende(qual):
			_brilho[qual] = ui._clock
			ui._tone(520, 1560, 0.28, 0.05)
			albi.fala("", ["estrela", "feliz"], 1.8)
		else:
			ui._tone(240, 180, 0.12, 0.03)
	elif id == "refaz":
		if _acerta:
			albi.hab.refaz()
			_acerta = false
			ui._tone(700, 350, 0.25, 0.04)
		else:
			_acerta = true
			_acerta_t = ui._clock
	ui.root.queue_redraw()
