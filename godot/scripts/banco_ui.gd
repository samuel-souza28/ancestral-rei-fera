extends "res://scripts/loja_ui.gd"
# O balcão do Aurélio no Banco Real: guardar e retirar itens, e deixar moedas rendendo. Desenha na tela da mochila (inv_ui.gd, modo "banco").
const Banco := preload("res://scripts/banco.gd")
const DIZ := ["Trezentas e doze, trezentas e treze... Pois não?", "Guardado aqui, ninguém mexe. Nem eu.", "Moeda parada no bolso não rende, rapaz."]
const PASSOS := [100, 1000, 10000, 0]           # 0 = tudo
var passo := 0
var _rostos := {}
var _rosto := "indiferente"


func _init(u: InvUi) -> void:
	super(u)
	for k in ["indiferente", "satisfeito", "alegre", "pensativo"]:
		_rostos[k] = load("res://assets/retratos/aurelio_%s.png" % k)


func abre() -> void:
	super()
	aba = "guarda"
	_rosto = "indiferente"
	var g: int = Banco.rende()
	if g > 0:
		aba = "rende"
		_fala_dele("Suas moedas renderam %s!" % _n(g), "alegre")
		_plim(4)


func _fala_dele(s: String, r := "satisfeito") -> void:
	_diz(s)
	_rosto = r


static func _n(v: int) -> String:                 # 12345 -> 12.345
	var s := str(v)
	var r := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			r += "."
		r += s[i]
	return r


func desenha(vs: Vector2) -> void:
	var W := minf(640.0, vs.x - 20.0)
	var H := 296.0
	var P := Vector2(roundf((vs.x - W) / 2.0), roundf((vs.y - H) / 2.0))
	var pr := Rect2(P, Vector2(W, H))
	ui._hit(pr, "panel")
	ui._panel(pr, "BANCO REAL", 13 * TZ, Color("#f1d58b"), 19.0, 0.08, false)
	var x0 := P.x + 25.0
	var y0 := P.y + 31.0
	var fim := P.y + H - 23.0
	var cw := 122.0
	var falando := msg != "" and ui._clock - msg_t < 4.0
	var tx: Texture2D = _rostos[_rosto if falando else "indiferente"]
	var k := minf((cw - 10.0) / tx.get_width(), 146.0 / tx.get_height())
	var tm := tx.get_size() * k
	ui.root.draw_texture_rect(tx, Rect2(Vector2(x0 + (cw - 8.0 - tm.x) / 2.0, y0 + 150.0 - tm.y), tm), false)
	_paragrafo(msg if falando else DIZ[_fala % DIZ.size()], Rect2(x0, y0 + 158.0, cw - 8.0, 72), 9, Color("#f1d58b"))
	var x := x0 + cw + 8.0
	var w := P.x + W - 25.0 - x
	ui.root.draw_line(Vector2(x - 7.0, y0), Vector2(x - 7.0, fim), Color(OURO, 0.3), 1.0)
	var ax := x
	for a in [["guarda", "Guardar"], ["retira", "Cofre"], ["rende", "Investir"], ["compra", "Comprar"]]:
		var tw := ui._tw(a[1], 11) + 22.0
		var r := Rect2(ax, y0, tw, 25)
		var on: bool = aba == a[0]
		ui._vgrad(ui.root, r, [[0, Color("#8a5a2a")], [1, Color("#5a3618")]] if on else [[0, Color("#3a2414")], [1, Color("#241408")]])
		ui.root.draw_rect(r, Color("#281810"), false, 1.0)
		if on:
			ui.root.draw_line(r.position + Vector2(1, 1.5), Vector2(r.end.x - 1, r.position.y + 1.5), OURO, 1.0)
		_txt(a[1], ax, y0, 25, 11, CLARO if on else OURO, HORIZONTAL_ALIGNMENT_CENTER, tw)
		ui._hit(r.grow_individual(0, 4, 0, 2), "aba_" + a[0])
		ax += tw + 3.0
	var din := _n(loot.moedas)
	var dw := ui._tw(din, 13)
	_txt(din, x + w - dw - 2.0, y0, 25, 13, Color("#ffdf8a"))
	ui.moeda(Rect2(x + w - dw - 30.0, y0 + 0.5, 24, 24))
	ui.root.draw_line(Vector2(x, y0 + 25.0), Vector2(x + w, y0 + 25.0), Color("#604020"), 1.0)
	var r := Rect2(x, y0 + 31.0, w, fim - y0 - 31.0)
	if aba == "compra":
		_prateleira(r, "banco")
	elif aba == "rende":
		_investe(r)
	else:
		_itens(r, loot.bag if aba == "guarda" else Banco.itens)


func _itens(r: Rect2, lista: Array) -> void:
	var cols := int(floor((r.size.x + 6.0) / 46.0))
	var g0 := Vector2(r.position.x + roundf((r.size.x - cols * 46.0 + 6.0) / 2.0), r.position.y)
	grade = Rect2(r.position.x, r.position.y, r.size.x, r.size.y - 38.0)
	ui._hit(grade, "grid")
	rola_max = maxf(0.0, ceilf(lista.size() / float(cols)) * 46.0 - grade.size.y)
	rola = clampf(rola, 0.0, rola_max)
	var cheios := 0
	for i in lista.size():
		var it = lista[i]
		if it != null:
			cheios += 1
		var e := _espaco(i, cols, g0)
		var vis := e.intersection(grade)
		if vis.size.y <= 0.0:
			continue
		ui._blit(ui.tex.slot_sel if i == sel else ui.tex.slot, e, vis)
		if it == null:
			continue
		var ir := Rect2(e.position + Vector2(4, 4), Vector2(32, 32))
		var iv := ir.intersection(vis)
		if iv.size.y > 0.0:
			ui.root.draw_rect(iv, Color("#121f18"))
			ui._blit(loot.icon(it.k), ir, iv, Color.WHITE)
		if it.q != "c":
			ui._ring(vis, e, Loot.COR[it.q], 1.0)
		if it.has("n") and e.end.y <= grade.end.y + 1.0:
			ui.quantos(e, int(it.n))
		ui.mais(e, it, vis)
		if it.get("f", false) and e.position.y >= grade.position.y - 2.0:
			_txt("★", e.end.x - 11.0, e.position.y - 2.0, 12, 10 / TZ, Color("#ffcf5c"))
		ui._hit(vis, "v_%d" % i)
	if rola_max > 0.0:
		var tl := grade.size.y * grade.size.y / (grade.size.y + rola_max)
		ui.root.draw_rect(Rect2(grade.end.x - 1.5, grade.position.y + (grade.size.y - tl) * rola / rola_max, 2.5, tl), Color(OURO, 0.6))
	var y := r.end.y - 31.0
	var it = lista[sel] if sel >= 0 and sel < lista.size() else null
	if it == null:
		sel = -1
		if aba == "guarda":
			_txt("Toque num item" if cheios > 0 else "A mochila está vazia", r.position.x + 4.0, y, 28, 10, OURO)
			if cheios > 0:
				var s := "Guardar equipamentos"
				var bw := ui._tw(s, 11) + 30.0
				_botao(Rect2(r.end.x - bw, y, bw, 28), s, "tudo")
		else:
			_txt("Toque num item" if cheios > 0 else "O cofre está vazio", r.position.x + 4.0, y, 28, 10, OURO)
			var c := "%d de %d" % [cheios, lista.size()]
			_txt(c, r.end.x - ui._tw(c, 10) - 4.0, y, 28, 10, OURO)
		return
	_txt(Loot.item_name(it), r.position.x + 4.0, y, 28, 10.5, Loot.COR[it.q])
	var s := "Guardar" if aba == "guarda" else "Retirar"
	var bw := ui._tw(s, 11) + 40.0
	_botao(Rect2(r.end.x - bw, y, bw, 28), s, "passa")


func _investe(r: Rect2) -> void:
	var c := Rect2(r.position.x, r.position.y + 2.0, r.size.x, 100.0)
	ui._vgrad(ui.root, c, [[0, Color("#1a2a20")], [1, Color("#101a14")]])
	ui.root.draw_rect(c, Color(OURO, 0.45), false, 1.0)
	var mt := _monte.get_size()
	var k := minf(96.0 / mt.x, 74.0 / mt.y) * (1.0 + 0.012 * sin(ui._clock * 2.0))
	ui.root.draw_circle(Vector2(c.position.x + 62.0, c.get_center().y), 40.0, Color(1.0, 0.8, 0.35, 0.07), true, -1.0, true)
	ui.root.draw_texture_rect(_monte, Rect2(Vector2(c.position.x + 62.0, c.get_center().y) - mt * k / 2.0, mt * k), false)
	var x := c.position.x + 126.0
	_txt("No banco", x, c.position.y + 9.0, 16, 10, OURO)
	_txt(_n(Banco.saldo), x, c.position.y + 25.0, 30, 21, Color("#ffdf8a"))
	_txt("Rende %s por dia (3%%)" % _n(int(Banco.juros_dia())) if Banco.saldo > 0 else "Rende 3% por dia", x, c.position.y + 64.0, 20, 11, Color("#9fe8a0"))
	var y := c.end.y + 11.0
	var g := 6.0
	var w := (r.size.x - g * 3.0) / 4.0
	for i in PASSOS.size():
		var b := Rect2(r.position.x + i * (w + g), y, w, 32)
		var on := i == passo
		ui._vgrad(ui.root, b, [[0, Color("#8a5a2a")], [1, Color("#5a3618")]] if on else [[0, Color("#3a2414")], [1, Color("#241408")]])
		ui.root.draw_rect(b, Color(OURO, 0.95 if on else 0.4), false, 1.0)
		_txt("Tudo" if PASSOS[i] == 0 else _n(PASSOS[i]), b.position.x, y, 32, 12, CLARO if on else OURO, HORIZONTAL_ALIGNMENT_CENTER, w)
		ui._hit(b.grow(3), "p_%d" % i)
	var bw := (r.size.x - g) / 2.0
	var by := r.end.y - 38.0
	_botao(Rect2(r.position.x, by, bw, 34), "Depositar", "poe", loot.moedas > 0, true)
	_botao(Rect2(r.position.x + bw + g, by, bw, 34), "Retirar", "tira", Banco.saldo > 0, true)


func _comprou(k: String, _n: int) -> void:
	_fala_dele("Assinado! Daqui a 3 dias são 600." if k == "ban_titulo" else "Anotado, selado e entregue!", "alegre")


func clica(id: String) -> void:
	if _clica_prateleira(id):
		return
	if id.begins_with("aba_"):
		aba = id.substr(4)
		sel = -1
		rola = 0.0
	elif id.begins_with("p_"):
		passo = int(id.substr(2))
	elif id.begins_with("v_"):
		var i := int(id.substr(2))
		sel = i if i != sel else -1
	elif id == "passa" and sel >= 0:
		var ok: bool = Banco.guarda(loot, sel) if aba == "guarda" else Banco.devolve(loot, sel)
		if ok:
			_fala_dele("Guardado e anotado." if aba == "guarda" else "Aqui está. Confira!")
			_plim(1)
		else:
			_fala_dele("O cofre está cheio." if aba == "guarda" else "Sua mochila está cheia.", "pensativo")
		sel = -1
	elif id == "tudo":
		var n: int = Banco.guarda_tudo(loot)
		_fala_dele("Guardei %d. Contei duas vezes!" % n if n > 0 else "Não há equipamento sem marca para guardar.", "satisfeito" if n > 0 else "pensativo")
		if n > 0:
			_plim(3)
	elif id == "poe" or id == "tira":
		var q: int = PASSOS[passo] if PASSOS[passo] > 0 else 99999999
		var n: int = Banco.deposita(loot, q) if id == "poe" else Banco.retira(loot, q)
		if n > 0:
			_fala_dele(("Recebi %s. Agora elas trabalham!" if id == "poe" else "Tome suas %s moedas.") % _n(n), "alegre" if id == "poe" else "satisfeito")
			_plim(3)
