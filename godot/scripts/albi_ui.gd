extends "res://scripts/loja_ui.gd"
# A tela da Albi: nível, pontos e os três caminhos de habilidades (regras em albi_habil.gd). Desenha na tela da mochila (inv_ui.gd, modo "albi").
const Habil := preload("res://scripts/albi_habil.gd")
var albi
var qual := "gota2"
const Nuc := preload("res://scripts/nucleos.gd")
const Craft := preload("res://scripts/craft.gd")
const Min := preload("res://scripts/minerios.gd")
var rec := 0                              # receita escolhida
var pag := "hab"                            # "hab" habilidades, "nuc" Núcleos Viscosos
var nuc := ""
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
	ui.root.draw_texture_rect(_rosto, Rect2(x0 + (cw - 60.0) / 2.0, y0 - 3.0, 60, 60), false)
	_txt("%s · nível %d" % [albi.fase()[1], albi.nivel], x0, y0 + 57.0, 18, 10.5, CLARO, HORIZONTAL_ALIGNMENT_CENTER, cw)
	var b := Rect2(x0 + 4.0, y0 + 77.0, cw - 8.0, 11.0)
	ui.root.draw_rect(b, Color("#604020"))
	ui.root.draw_rect(b.grow(-1), Color("#140d07"))
	var q := Rect2(b.position + Vector2(2, 2), Vector2((b.size.x - 4.0) * (1.0 if albi.nivel >= Levels.MAXLV else float(albi.xp)), b.size.y - 4.0))
	if q.size.x > 0.5:
		ui._vgrad(ui.root, q, [[0, Color("#fff0b8")], [0.5, Color("#f0b840")], [1, Color("#b06a18")]])
	var pts: int = h.pontos()
	var pb := Rect2(x0 + 4.0, y0 + 92.0, cw - 8.0, 22.0)
	ui._box(pb)
	ui._two(pb, "Pontos: ", str(pts), 11)
	var tem_c: bool = albi.nivel >= albi.CONTROLE_NIVEL
	ui.root.draw_texture_rect(_im.controle, Rect2(x0 + 8.0, y0 + 118.0, 30, 30), false, Color.WHITE if tem_c else Color(0.42, 0.42, 0.48, 0.8))
	_txt("Controle", x0 + 50.0, y0 + 116.0, 18, 10, CLARO if tem_c else OURO)
	_txt("%d slimes" % h.quantas() if tem_c else "nível %d" % albi.CONTROLE_NIVEL, x0 + 50.0, y0 + 131.0, 18, 9.5, Color("#9fd8cf") if tem_c else OURO)
	var by := y0 + 153.0
	for bq in [["hab", "Habilidades"], ["nuc", "Núcleos"], ["cria", "Criar itens"]]:
		if bq[0] != pag:
			_botao(Rect2(x0 + 4.0, by, cw - 8.0, 26), bq[1], "pag_" + bq[0])
			by += 31.0
	if pag == "cria":
		_pag_criar(Rect2(x0 + cw + 10.0, y0, P.x + W - 24.0 - (x0 + cw + 10.0), fim - y0))
		return
	if pag == "nuc":
		_pag_nucleos(Rect2(x0 + cw + 10.0, y0, P.x + W - 24.0 - (x0 + cw + 10.0), fim - y0))
		return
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


# as receitas, a bolsa de minérios e a receita escolhida
func _pag_criar(r: Rect2) -> void:
	Min.le()
	var rt := ui.root
	rt.draw_line(Vector2(r.position.x - 5.0, r.position.y), Vector2(r.position.x - 5.0, r.end.y), Color(OURO, 0.3), 1.0)
	var lw := r.size.x - 190.0
	var cols := int(floor((lw + 6.0) / 46.0))
	for i in Craft.LISTA.size():
		var R: Dictionary = Craft.LISTA[i]
		var e := Rect2(r.position.x + (i % cols) * 46.0, r.position.y + 2.0 + 46.0 * (i / cols), 40, 40)
		var on: bool = Craft.pode(R)
		rt.draw_texture_rect(ui.tex.slot_sel if i == rec else ui.tex.slot, e, false)
		rt.draw_rect(e.grow(-4), Color("#121f18"))
		rt.draw_texture_rect(Craft.icone(loot, R), e.grow(-4), false, Color.WHITE if on else Color(0.55, 0.55, 0.60, 0.75))
		if on:
			rt.draw_circle(Vector2(e.end.x - 6.0, e.position.y + 6.0), 3.6, Color("#9fe8a0"), true, -1.0, true)
		ui._hit(e.grow(3), "rec_%d" % i)
	# ---- a bolsa de minérios
	var y := r.end.y - 92.0
	rt.draw_line(Vector2(r.position.x, y), Vector2(r.position.x + lw, y), Color(OURO, 0.25), 1.0)
	var ks: Array = Min.LISTA.keys()
	var ps := lw / 5.0
	for i in ks.size():
		var k: String = ks[i]
		var n: int = Min.qtd(k)
		var c := Vector2(r.position.x + ps * (i % 5), y + 8.0 + 42.0 * (i / 5))
		rt.draw_texture_rect(Min.icone(k), Rect2(c, Vector2(30, 30)), false, Color.WHITE if n > 0 else Color(0.35, 0.35, 0.40, 0.6))
		_txt(str(n), c.x + 32.0, c.y + 8.0, 20, 10.5, CLARO if n > 0 else Color(OURO, 0.6))
	# ---- a escolhida
	var d := Rect2(r.end.x - 176.0, r.position.y, 176.0, r.size.y)
	rt.draw_line(Vector2(d.position.x - 7.0, d.position.y), Vector2(d.position.x - 7.0, d.end.y), Color(OURO, 0.3), 1.0)
	var R: Dictionary = Craft.LISTA[rec]
	rt.draw_texture_rect(Craft.icone(loot, R), Rect2(d.get_center().x - 30.0, d.position.y - 2.0, 60, 60), false)
	_txt(Craft.nome(R), d.position.x, d.position.y + 60.0, 20, 10.5, CLARO, HORIZONTAL_ALIGNMENT_CENTER, d.size.x)
	_paragrafo(Craft.texto(R), Rect2(d.position.x, d.position.y + 82.0, d.size.x, 40), 9, Color("#c9c2ae"))
	var iy := d.position.y + 128.0
	for k in R.de:
		var t: int = Min.qtd(k)
		rt.draw_texture_rect(Min.icone(k), Rect2(d.position.x + 12.0, iy, 26, 26), false)
		_txt("%d de %d" % [t, int(R.de[k])], d.position.x + 46.0, iy + 1.0, 24, 11, Color("#9fe8a0") if t >= int(R.de[k]) else Color("#ff8a70"))
		iy += 32.0
	var b := Rect2(d.position.x + 8.0, d.end.y - 30.0, d.size.x - 16.0, 29)
	var ok: bool = Craft.pode(R)
	var s := "Criar com a Albi" if ok else "Faltam minérios"
	if ok and not Craft.cabe(loot, R):
		s = "Mochila cheia"
	elif ok and not albi.craft.pode_agora():
		s = "Agora não, perigo!"
	_botao(b, s, "cria", s == "Criar com a Albi")


# os 10 espaços dos Núcleos Viscosos, os guardados e o escolhido
func _pag_nucleos(r: Rect2) -> void:
	Nuc.le()
	var rt := ui.root
	rt.draw_line(Vector2(r.position.x - 5.0, r.position.y), Vector2(r.position.x - 5.0, r.end.y), Color(OURO, 0.3), 1.0)
	var lw := r.size.x - 182.0
	var ab := Nuc.abertos(albi.nivel)
	var ps := lw / 5.0
	_txt("Espaços  %d de 10" % ab, r.position.x + 4.0, r.position.y - 3.0, 18, 10, OURO)
	for i in 10:
		var c := Vector2(r.position.x + ps * (i % 5 + 0.5), r.position.y + 45.0 + 56.0 * (i / 5))
		var on := i < ab
		rt.draw_circle(c, 24.0, Color("#0d1512") if on else Color(0.05, 0.05, 0.05, 0.55), true, -1.0, true)
		rt.draw_arc(c, 24.0, 0, TAU, 48, Color("#c7973e") if on else Color(0.36, 0.30, 0.22, 0.7), 2.0, true)
		var k: String = Nuc.us[i]
		if k != "" and on:
			var m := 1.0 + 0.035 * sin(ui._clock * 3.0 + i)      # respira como geleia
			if k == nuc:
				rt.draw_circle(c, 27.0, Color(Nuc.LISTA[k][2], 0.35), true, -1.0, true)
			rt.draw_texture_rect(Nuc.arte(k), Rect2(c - Vector2(22.0 * m, 22.0 / m), Vector2(44.0 * m, 44.0 / m)), false)
			ui._hit(Rect2(c - Vector2(ps / 2.0, 27), Vector2(ps, 54)), "nuc_" + k)
		elif not on:
			_txt("nv. %d" % Nuc.ABRE[i], c.x - 24.0, c.y - 9.0, 18, 9, OURO, HORIZONTAL_ALIGNMENT_CENTER, 48.0)
	var y := r.position.y + 136.0
	rt.draw_line(Vector2(r.position.x, y), Vector2(r.position.x + lw, y), Color(OURO, 0.25), 1.0)
	_txt("Coleção", r.position.x + 4.0, y + 2.0, 18, 10, OURO)
	var ks: Array = Nuc.LISTA.keys()
	for i in 10:
		var k: String = ks[i]
		var c := Vector2(r.position.x + ps * (i % 5 + 0.5), y + 39.0 + 42.0 * (i / 5))
		var tem: bool = Nuc.g.has(k)
		if k == nuc:
			rt.draw_circle(c, 20.0, Color(Nuc.LISTA[k][2], 0.35), true, -1.0, true)
		rt.draw_texture_rect(Nuc.arte(k), Rect2(c - Vector2(17, 17), Vector2(34, 34)), false, (Color(1, 1, 1, 0.45) if Nuc.us.has(k) else Color.WHITE) if tem else Color(0.20, 0.20, 0.25, 0.85))
		ui._hit(Rect2(c - Vector2(ps / 2.0, 20), Vector2(ps, 41)), "nuc_" + k)
	# ---- o escolhido
	var d := Rect2(r.end.x - 170.0, r.position.y, 170.0, r.size.y)
	rt.draw_line(Vector2(d.position.x - 7.0, d.position.y), Vector2(d.position.x - 7.0, d.end.y), Color(OURO, 0.3), 1.0)
	if nuc == "":
		_paragrafo("Os chefes das cavernas guardam Núcleos Viscosos. Encaixe aqui os que você achar.", Rect2(d.position.x, d.position.y + 78.0, d.size.x, 80), 9.5, CLARO)
		return
	var tem: bool = Nuc.g.has(nuc)
	var L: Array = Nuc.LISTA[nuc]
	rt.draw_texture_rect(Nuc.arte(nuc), Rect2(d.get_center().x - 36.0, d.position.y - 2.0, 72, 72), false, Color.WHITE if tem else Color(0.20, 0.20, 0.25, 0.9))
	_txt(L[0] if tem else "Ainda não achado", d.position.x, d.position.y + 72.0, 20, 11, CLARO, HORIZONTAL_ALIGNMENT_CENTER, d.size.x)
	if not tem:
		_paragrafo(("Com " + L[3] if nuc == "martelo" else ("Chefe do %dº andar: %s" % [L[1], L[3]] if L[3] != "" else "Mais fundo, no %dº andar." % L[1])), Rect2(d.position.x, d.position.y + 98.0, d.size.x, 50), 9.5, OURO)
		return
	_txt("Grau %d de %d" % [int(Nuc.g[nuc]), Nuc.GRAUS], d.position.x, d.position.y + 91.0, 16, 9.5, L[2], HORIZONTAL_ALIGNMENT_CENTER, d.size.x)
	_paragrafo(Nuc.texto(nuc, int(Nuc.g[nuc])), Rect2(d.position.x, d.position.y + 112.0, d.size.x, 60), 9.5, CLARO)
	var rp: int = int(Nuc.r.get(nuc, 0))
	if rp > 0:
		_txt("%d repetido%s para o altar" % [rp, "s" if rp > 1 else ""], d.position.x, d.end.y - 52.0, 16, 9, Color("#9fd8cf"), HORIZONTAL_ALIGNMENT_CENTER, d.size.x)
	var usa: bool = Nuc.us.has(nuc)
	var vaga := Nuc.us.slice(0, ab).has("")
	_botao(Rect2(d.position.x + 8.0, d.end.y - 30.0, d.size.x - 16.0, 29), "Tirar" if usa else ("Encaixar" if vaga else "Sem espaço livre"), "encaixa", usa or vaga)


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
	elif id.begins_with("rec_"):
		rec = int(id.substr(4))
		ui._tone(620, 760, 0.05, 0.02)
	elif id == "cria":
		var R: Dictionary = Craft.LISTA[rec]
		if Craft.pode(R) and Craft.cabe(loot, R) and albi.craft.pode_agora():
			ui.close()
			albi.craft.comeca(R)
			return
		ui._tone(240, 180, 0.12, 0.03)
	elif id.begins_with("pag_"):
		pag = id.substr(4)
		ui._tone(620, 760, 0.05, 0.02)
	elif id.begins_with("nuc_"):
		nuc = id.substr(4)
		ui._tone(620, 760, 0.05, 0.02)
	elif id == "encaixa" and nuc != "":
		if Nuc.us.has(nuc):
			Nuc.tira(nuc)
			ui._tone(700, 350, 0.18, 0.04)
		elif Nuc.encaixa(nuc, albi.nivel):
			ui._tone(520, 1560, 0.28, 0.05)
			albi.fala("", ["estrela", "amor"], 1.8)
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
