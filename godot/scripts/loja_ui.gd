class_name LojaUi
extends RefCounted
# A loja da coruja de quatro asas (Salão da Torre): comprar poções e vender o que está na mochila.
# Desenha dentro da tela da mochila (inv_ui.gd, modo "loja") e usa a moldura e as letras dela.
const TZ := 1.3
const OURO := Color("#c7973e")
const CLARO := Color("#fff3c4")
const FALAS := ["Uh-huu! Poções fresquinhas, jovem de cabelo bagunçado.", "Quatro asas, dois olhos e nenhum fiado.", "Traga o que não usa. Eu acho um dono."]

var ui: InvUi
var loot: Loot
var aba := "compra"
var quer := {"pvida": 1, "pmana": 1, "pvigor": 1}
var sel := -1
var arma := ""                     # "vende", "tudo" ou "comuns": espera o segundo toque
var arma_t := 0.0
var msg := ""
var msg_t := -9.0
var rola := 0.0
var rola_max := 0.0
var grade := Rect2()
var _fala := 0
var _arte: Dictionary
var _cor := {}
var _moeda: Texture2D
var _monte: Texture2D


func _init(u: InvUi) -> void:
	ui = u
	loot = u.loot
	_moeda = load("res://assets/ui/loja/moeda_leao.png")
	_monte = load("res://assets/ui/loja/moedas.png")
	_arte = JSON.parse_string(FileAccess.get_file_as_string("res://data/interior_arte.json"))
	for k in ["e2", "d2", "e1", "d1", "corpo"]:
		_cor[k] = load("res://assets/torre/interior/coruja_%s.png" % k)


func abre() -> void:
	aba = "compra"
	sel = -1
	arma = ""
	rola = 0.0
	_fala = (_fala + 1) % FALAS.size()
	msg = ""
	for k in quer:
		quer[k] = 1


func _diz(s: String) -> void:
	msg = s
	msg_t = ui._clock


func _txt(s: String, x: float, y: float, h: float, tam: float, cor: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	ui._text(ui.root, s, Vector2(x, ui._base(y, h, tam)), tam, cor, al, w, null, 0.0, Color(0, 0, 0, 0.7))


func _paragrafo(s: String, r: Rect2, tam: float, cor: Color, al := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var fs := int(round(tam * TZ))
	ui.root.draw_multiline_string(ui.font, r.position + Vector2(0, ui.font.get_ascent(fs)), s, al, r.size.x, fs, -1, cor)


# botão: a moldura de "Usar" esticada só no meio
func _botao(r: Rect2, s: String, id: String, on := true, moeda := false, quente := false) -> void:
	var t: Texture2D = ui.tex.use
	var m := Color.WHITE if on else Color(0.7, 0.68, 0.64, 0.6)
	if quente:
		m = Color(1.35, 1.15, 0.95)
	var c := t.get_width() * 0.3
	var d := c * r.size.y / t.get_height()
	ui._nine(ui.root, t, r, [0, c, 0, c], [0, d, 0, d], true, m)
	var w := ui._tw(s, 11) + (17.0 if moeda else 0.0)
	var x := r.get_center().x - w / 2.0
	if moeda:
		ui.root.draw_texture_rect(_moeda, Rect2(x, r.get_center().y - 7.0, 14, 14), false, Color(1, 1, 1, m.a))
		x += 17.0
	_txt(s, x, r.position.y, r.size.y, 11, CLARO if on else Color(CLARO, 0.55))
	if on:
		ui._hit(r.grow(3), id)


func _coruja(base: Vector2, alto: float) -> void:
	var t := ui._clock
	var e := alto / 300.0
	var pe := Vector2(_arte.coruja_corpo.pe[0], _arte.coruja_corpo.pe[1])
	for a in ["e2", "d2", "e1", "d1"]:
		var i: Dictionary = _arte["coruja_" + a]
		var pv := Vector2(i.pivo[0], i.pivo[1])
		var g: float = (0.07 * sin(t * 1.6 + (0.9 if a[1] == "2" else 0.0)) - 0.10) * (1.0 if a[0] == "e" else -1.0)
		ui.root.draw_set_transform(base + (Vector2(i.canto[0], i.canto[1]) + pv - pe) * e, g, Vector2(e, e))
		ui.root.draw_texture(_cor[a], -pv)
	ui.root.draw_set_transform(base, 0.0, Vector2(e, e))
	ui.root.draw_texture(_cor.corpo, Vector2(_arte.coruja_corpo.canto[0], _arte.coruja_corpo.canto[1]) - pe)
	var fecha := fmod(t, 4.3) < 0.14
	for q in _arte.coruja_corpo.olhos:
		var c := Vector2(q[0], q[1]) - pe
		if fecha:
			ui.root.draw_circle(c, 9.6, Color8(206, 170, 128), true, -1.0, true)
			ui.root.draw_arc(c + Vector2(0, -3), 8.0, 0.35, PI - 0.35, 12, Color8(58, 36, 24), 1.7, true)
		else:
			ui.root.draw_circle(c, 9.4, Color8(42, 26, 16), true, -1.0, true)
			ui.root.draw_circle(c, 7.9, Color8(228, 168, 48), true, -1.0, true)
			ui.root.draw_circle(c + Vector2(2.0, 1.4), 4.9, Color8(22, 14, 12), true, -1.0, true)
			ui.root.draw_circle(c + Vector2(-0.8, -1.4), 1.7, Color(1, 1, 1, 0.95), true, -1.0, true)
	ui.root.draw_set_transform_matrix(Transform2D.IDENTITY)


func desenha(vs: Vector2) -> void:
	if arma != "" and ui._clock - arma_t > 2.6:
		arma = ""
	var W := minf(640.0, vs.x - 20.0)
	var H := 296.0
	var P := Vector2(roundf((vs.x - W) / 2.0), roundf((vs.y - H) / 2.0))
	var pr := Rect2(P, Vector2(W, H))
	ui._hit(pr, "panel")
	ui._panel(pr, "LOJA DA CORUJA", 13 * TZ, Color("#f1d58b"), 19.0, 0.08, false)
	var x0 := P.x + 25.0
	var y0 := P.y + 31.0
	var fim := P.y + H - 23.0
	# a vendedora
	var cw := 122.0
	_coruja(Vector2(x0 + cw / 2.0 - 4.0, y0 + 152.0), 146.0)
	var fala: String = msg if msg != "" and ui._clock - msg_t < 4.0 else FALAS[_fala]
	_paragrafo(fala, Rect2(x0, y0 + 160.0, cw - 8.0, 70), 9, Color("#f1d58b"))
	var x := x0 + cw + 8.0
	var w := P.x + W - 25.0 - x
	ui.root.draw_line(Vector2(x - 7.0, y0), Vector2(x - 7.0, fim), Color(OURO, 0.3), 1.0)
	# abas e o dinheiro do Jin
	var tx := x
	for a in [["compra", "Poções"], ["magia", "Magia"], ["venda", "Vender"]]:
		var tw := ui._tw(a[1], 11) + 26.0
		var r := Rect2(tx, y0, tw, 25)
		var on: bool = aba == a[0]
		ui._vgrad(ui.root, r, [[0, Color("#8a5a2a")], [1, Color("#5a3618")]] if on else [[0, Color("#3a2414")], [1, Color("#241408")]])
		ui.root.draw_rect(r, Color("#281810"), false, 1.0)
		if on:
			ui.root.draw_line(r.position + Vector2(1, 1.5), Vector2(r.end.x - 1, r.position.y + 1.5), OURO, 1.0)
		_txt(a[1], tx, y0, 25, 11, CLARO if on else OURO, HORIZONTAL_ALIGNMENT_CENTER, tw)
		ui._hit(r.grow_individual(0, 4, 0, 2), "aba_" + a[0])
		tx += tw + 3.0
	var din: String = BancoN.n(loot.moedas)
	var dw := ui._tw(din, 13)
	_txt(din, x + w - dw - 2.0, y0, 25, 13, Color("#ffdf8a"))
	ui.moeda(Rect2(x + w - dw - 30.0, y0 + 0.5, 24, 24))
	ui.root.draw_line(Vector2(x, y0 + 25.0), Vector2(x + w, y0 + 25.0), Color("#604020"), 1.0)
	if aba == "magia":
		_prateleira(Rect2(x, y0 + 32.0, w, fim - y0 - 32.0), "coruja")
	elif aba == "compra":
		_compra(Rect2(x, y0 + 32.0, w, fim - y0 - 32.0))
	else:
		_venda(Rect2(x, y0 + 31.0, w, fim - y0 - 31.0))


# ---------------------------------------------------------------- prateleira: os 10 itens de uma loja (itens_loja.gd)
const Itens := preload("res://scripts/itens_loja.gd")
var item := ""
var quantos := 1
var certeza := false
func _prateleira(r: Rect2, l: String) -> void:
	var ks: Array = Itens.da_loja(l)
	var g := 5.0
	var cw := (r.size.x - g * 4.0) / 5.0
	var ch := 62.0
	for i in ks.size():
		var k: String = ks[i]
		var d: Dictionary = Itens.L[k]
		var c := Rect2(r.position.x + (i % 5) * (cw + g), r.position.y + (i / 5) * (ch + g), cw, ch)
		var on := k == item
		var tem: bool = _ja_tem(k)
		ui._vgrad(ui.root, c, [[0, Color("#2c4434")], [1, Color("#1a2a20")]] if on else [[0, Color("#1a2a20")], [1, Color("#101a14")]])
		ui.root.draw_rect(c, Loot.COR[d.q] if on or d.q != "c" else Color(OURO, 0.45), false, 2.0 if on else 1.0)
		var s := 42.0 + (1.5 * sin(ui._clock * 3.0) if on else 0.0)
		ui.root.draw_texture_rect(loot.icon(k), Rect2(Vector2(c.get_center().x - s / 2.0, c.position.y + 23.0 - s / 2.0), Vector2(s, s)), false, Color(1, 1, 1, 0.4 if tem else 1.0))
		var ps := "tem" if tem else BancoN.n(Efe.preco(k))
		var pw := ui._tw(ps, 9.5)
		var px := c.get_center().x - (pw + (0.0 if tem else 14.0)) / 2.0
		if not tem:
			ui.root.draw_texture_rect(_moeda, Rect2(px, c.end.y - 16.5, 12, 12), false)
			px += 14.0
		_txt(ps, px, c.end.y - 18.0, 15, 9.5, OURO if tem else (Color("#ffdf8a") if loot.moedas >= Efe.preco(k) else Color("#e08a6a")))
		var na := loot.qtd(k)
		if na > 0:
			_txt("x%d" % na, c.position.x + 4.0, c.position.y + 1.0, 12, 8, CLARO)
		ui._hit(c.grow(2), "it_" + k)
	var y := r.position.y + ch * 2.0 + g * 2.0 + 1.0
	if item == "" or not Itens.L.has(item) or not (item in ks):
		_txt("Toque num item para ver o que ele faz", r.position.x + 3.0, y + 14.0, 28, 10, OURO)
		return
	var d: Dictionary = Itens.L[item]
	var bw := 146.0
	var tw := r.size.x - bw - 12.0
	_txt(d.n, r.position.x + 3.0, y, 16, 11, Loot.COR[d.q])
	var nm: String = Itens.numeros(item)
	if nm != "" and ui._tw(d.n + "  " + nm, 9.5) + 12.0 < tw:
		_txt(nm, r.position.x + 12.0 + ui._tw(d.n, 11), y, 16, 9, Color("#9fe8a0"))
		nm = ""
	_paragrafo((nm + ". " if nm != "" else "") + d.c, Rect2(r.position.x + 3.0, y + 19.0, tw, 44), 9, Color(0.86, 0.81, 0.68), HORIZONTAL_ALIGNMENT_LEFT)
	var bx := r.end.x - bw
	if _ja_tem(item):
		_txt("Você já tem", bx, y + 18.0, 28, 11, OURO, HORIZONTAL_ALIGNMENT_CENTER, bw)
		return
	var varios: bool = d.s == "uso"
	if varios:
		for b in [["qmenos", "-", bx], ["qmais", "+", r.end.x - 28.0]]:
			var br := Rect2(b[2], y, 28, 24)
			var on: bool = quantos > 1 if b[0] == "qmenos" else quantos < 20
			ui._vgrad(ui.root, br, [[0, Color("#6a4420")], [1, Color("#3a2414")]])
			ui.root.draw_rect(br, Color(OURO, 0.8 if on else 0.3), false, 1.0)
			_txt(b[1], br.position.x, y, 24, 13, Color(CLARO, 1.0 if on else 0.35), HORIZONTAL_ALIGNMENT_CENTER, 28)
			ui._hit(br.grow(4), b[0])
		_txt(str(quantos), bx, y, 24, 14, CLARO, HORIZONTAL_ALIGNMENT_CENTER, bw)
	var pr: int = Efe.preco(item) * (quantos if varios else 1)
	_botao(Rect2(bx, y + 29.0, bw, 30), ("Toque de novo" if certeza else "Comprar  " + BancoN.n(pr)), "leva", loot.moedas >= pr, not certeza, certeza)


const Efe := preload("res://scripts/efeitos.gd")
const BancoN := preload("res://scripts/numero.gd")
func _ja_tem(k: String) -> bool:
	var s: String = Itens.L[k].s
	return (s == "chave" and loot.tem(k)) or (s == "melhoria" and k != "ban_titulo" and Loot.efe != null and Loot.efe.g.melhorias.has(k))


# devolve se o toque era da prateleira
func _clica_prateleira(id: String) -> bool:
	if id.begins_with("it_"):
		item = id.substr(3) if id.substr(3) != item else ""
		quantos = 1
		certeza = false
	elif id == "qmenos":
		quantos = maxi(1, quantos - 1)
	elif id == "qmais":
		quantos = mini(20, quantos + 1)
	elif id == "leva":
		if item == "" or Loot.efe == null:
			return true
		var n := quantos if Itens.L[item].s == "uso" else 1
		if Efe.preco(item) * n >= 1000 and not certeza:      # compra cara pede o segundo toque
			certeza = true
			return true
		certeza = false
		var av: String = Loot.efe.compra(item, n)
		if av == "":
			_comprou(item, n)
			_plim(3 if Efe.preco(item) >= 300 else 2)
			quantos = 1
		else:
			_diz(av)
	else:
		return false
	return true


func _comprou(_k: String, _n: int) -> void:
	_diz("Boa escolha!")


func _compra(r: Rect2) -> void:
	var g := 7.0
	var cw := (r.size.x - g * 2.0) / 3.0
	var i := 0
	for k in Pocoes.LISTA:
		var c := Rect2(r.position.x + i * (cw + g), r.position.y, cw, r.size.y)
		i += 1
		ui._vgrad(ui.root, c, [[0, Color("#1a2a20")], [1, Color("#101a14")]])
		ui.root.draw_rect(c, Color(OURO, 0.45), false, 1.0)
		var tem: int = loot.qtd(k)
		var s := 66.0 + 1.5 * sin(ui._clock * 2.0 + i)
		var o := Vector2(c.get_center().x, c.position.y + 38.0)
		var luz: Color = Pocoes.COR[k]
		ui.root.draw_circle(o, 31.0, Color(luz, 0.10), true, -1.0, true)
		ui.root.draw_texture_rect(loot.icon(k), Rect2(o - Vector2(s, s) / 2.0, Vector2(s, s)), false)
		if tem > 0:
			var tt := "tem %d" % tem
			_txt(tt, c.end.x - ui._tw(tt, 8) - 5.0, c.position.y + 3.0, 12, 8, OURO)
		_txt(Loot.IT[k].n, c.position.x, c.position.y + 72.0, 16, 11, CLARO, HORIZONTAL_ALIGNMENT_CENTER, cw)
		_paragrafo(Loot.IT[k].c, Rect2(c.position + Vector2(5, 90), Vector2(cw - 10, 40)), 8.5, Color(0.78, 0.74, 0.62))
		# quantos
		var y := c.end.y - 66.0
		for b in [["menos", "-", c.position.x + 12.0], ["mais", "+", c.end.x - 12.0 - 28.0]]:
			var br := Rect2(b[2], y, 28, 24)
			var on: bool = quer[k] > 1 if b[0] == "menos" else quer[k] < 20
			ui._vgrad(ui.root, br, [[0, Color("#6a4420")], [1, Color("#3a2414")]])
			ui.root.draw_rect(br, Color(OURO, 0.8 if on else 0.3), false, 1.0)
			_txt(b[1], br.position.x, br.position.y, 24, 13, Color(CLARO, 1.0 if on else 0.35), HORIZONTAL_ALIGNMENT_CENTER, 28)
			ui._hit(br.grow(4), b[0] + "_" + k)
		_txt(str(quer[k]), c.position.x, y, 24, 14, CLARO, HORIZONTAL_ALIGNMENT_CENTER, cw)
		var preco: int = _pp(k) * quer[k]
		_botao(Rect2(c.position.x + 10.0, c.end.y - 35.0, cw - 20.0, 28), str(preco), "compra_" + k, loot.moedas >= preco, true)


func _espaco(i: int, cols: int, g0: Vector2) -> Rect2:
	return Rect2(g0.x + (i % cols) * 46.0, g0.y + 2.0 + floorf(i / float(cols)) * 46.0 - rola, 40, 40)


func _venda(r: Rect2) -> void:
	var cols := int(floor((r.size.x + 6.0) / 46.0))
	var g0 := Vector2(r.position.x + roundf((r.size.x - cols * 46.0 + 6.0) / 2.0), r.position.y)
	grade = Rect2(r.position.x, r.position.y, r.size.x, r.size.y - 38.0)
	ui._hit(grade, "grid")
	rola_max = maxf(0.0, ceilf(Loot.N / float(cols)) * 46.0 - grade.size.y)
	rola = clampf(rola, 0.0, rola_max)
	for i in Loot.N:
		var e := _espaco(i, cols, g0)
		var vis := e.intersection(grade)
		if vis.size.y <= 0.0:
			continue
		var it = loot.bag[i]
		ui._blit(ui.tex.slot_sel if i == sel else ui.tex.slot, e, vis)
		if it == null:
			continue
		var ir := Rect2(e.position + Vector2(4, 4), Vector2(32, 32))
		var iv := ir.intersection(vis)
		if iv.size.y > 0.0:
			ui.root.draw_rect(iv, Color("#121f18"))
			ui._blit(loot.icon(it.k), ir, iv, Color(1, 1, 1, 0.45 if it.get("f", false) else 1.0))
		if it.q != "c":
			ui._ring(vis, e, Loot.COR[it.q], 1.0)
		if it.has("n") and e.end.y <= grade.end.y + 1.0:
			ui.quantos(e, int(it.n))
		ui.mais(e, it, vis)
		if it.get("f", false) and e.position.y >= grade.position.y - 2.0:
			_txt("★", e.end.x - 11.0, e.position.y - 2.0, 12, 10 / TZ, Color("#ffcf5c"))
		ui._hit(vis, "v_%d" % i)
	if rola_max > 0.0:                                # fio da rolagem
		var tl := grade.size.y * grade.size.y / (grade.size.y + rola_max)
		ui.root.draw_rect(Rect2(grade.end.x - 1.5, grade.position.y + (grade.size.y - tl) * rola / rola_max, 2.5, tl), Color(OURO, 0.6))
	var y := r.end.y - 31.0
	var it = loot.bag[sel] if sel >= 0 else null
	if it == null:
		sel = -1
		var c := loot.comuns()
		if c[0] > 0:
			_txt("Toque num item", r.position.x + 4.0, y, 28, 10, OURO)
			var s := ("Vender os %d comuns  " % c[0] if c[0] > 1 else "Vender o comum  ") + str(c[1]) if arma != "comuns" else "Toque de novo  " + str(c[1])
			var bw := ui._tw(s, 11) + 44.0
			_botao(Rect2(r.end.x - bw, y, bw, 28), s, "comuns", true, true, arma == "comuns")
		else:
			_txt("Toque num item para ver quanto vale" if loot.count() > 0 else "A mochila está vazia", r.position.x + 4.0, y, 28, 10, OURO)
		return
	var v := Loot.valor(it)
	_txt(Loot.item_name(it), r.position.x + 4.0, y, 28, 10.5, Loot.COR[it.q])
	if it.get("f", false):
		var av := "Marcado com M: não vende"
		_txt(av, r.end.x - ui._tw(av, 10) - 4.0, y, 28, 10, OURO)
		return
	var bx := r.end.x
	var n := int(it.get("n", 1))
	if n > 1:
		var s := "Todas  %d" % (v * n)
		var bw := ui._tw(s, 11) + 44.0
		bx -= bw
		_botao(Rect2(bx, y, bw, 28), s, "tudo", true, true)
		bx -= 6.0
	var s := ("Vender  %d" if arma != "vende" else "Toque de novo  %d") % v
	var bw := ui._tw(s, 11) + 44.0
	_botao(Rect2(bx - bw, y, bw, 28), s, "vende", true, true, arma == "vende")


func _pp(k: String) -> int:              # preço da poção, com o desconto do Anel do Tesoureiro
	return int(ceil(Pocoes.PRECO[k] * (1.0 - Loot.ef("desconto"))))


func _plim(n: int) -> void:
	if GameAudio.current:
		var au := GameAudio.current
		for i in mini(n, 4):
			au._later(0.07 * i, func(): au.tone(1250.0 + 160.0 * i, 1700.0 + 160.0 * i, 0.14, 0.03, "sine"))


func clica(id: String) -> void:
	if _clica_prateleira(id):
		return
	if id.begins_with("aba_"):
		aba = id.substr(4)
		sel = -1
		arma = ""
	elif id.begins_with("menos_"):
		quer[id.substr(6)] = maxi(1, quer[id.substr(6)] - 1)
	elif id.begins_with("mais_"):
		quer[id.substr(5)] = mini(20, quer[id.substr(5)] + 1)
	elif id.begins_with("compra_"):
		var k := id.substr(7)
		var n: int = quer[k]
		if loot.moedas < _pp(k) * n:
			return
		if not loot.junta(k, n):
			_diz("Sua mochila está cheia, uh-huu.")
			return
		loot.paga(_pp(k) * n)
		quer[k] = 1
		_diz("Boa escolha! Beba sem fazer careta.")
		_plim(2)
	elif id.begins_with("v_"):
		var i := int(id.substr(2))
		sel = i if i != sel and loot.bag[i] != null else -1
		arma = ""
	elif id == "vende" or id == "tudo":
		var it = loot.bag[sel] if sel >= 0 else null
		if it == null or it.get("f", false):
			return
		if it.q in ["e", "l"] and arma != "vende":       # peça rara: pede o segundo toque
			arma = "vende"
			arma_t = ui._clock
			_diz("É uma peça rara. Tem certeza?")
			return
		var g := loot.vende(sel, id == "tudo")
		arma = ""
		if loot.bag[sel] == null:
			sel = -1
		_diz("Negócio fechado! +%d" % g)
		_plim(3)
	elif id == "comuns":
		if arma != "comuns":
			arma = "comuns"
			arma_t = ui._clock
			return
		arma = ""
		_diz("Levo tudo! +%d" % loot.vende_comuns())
		_plim(4)
