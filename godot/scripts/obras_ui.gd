extends "res://scripts/loja_ui.gd"
# A tela da Fornalha, da Bigorna e do Altar da Transmutação (regras em obras.gd). Desenha na tela da mochila (inv_ui.gd, modo "obra").
# Ao confirmar, ela se fecha, o ferreiro fantasma trabalha à vista (forja.gd) e ela volta com o resultado.
const Obras := preload("res://scripts/obras.gd")
const Nuc := preload("res://scripts/nucleos.gd")
const TITULO := {"fornalha": "FORNALHA", "bigorna": "BIGORNA MÁGICA", "altar": "ALTAR DA TRANSMUTAÇÃO"}
const DICA := {"fornalha": "Marque as peças que viram Essência.", "bigorna": "Fortaleça uma peça até +5.", "altar": "Uma peça +5 sobe de raridade e volta como +2."}
const VERDE := Color("#9fe8a0")
var forja = null
var n := "fornalha"
var qual = null                            # a peça escolhida
var nuc := ""
var marc: Array = []                      # fornalha: as peças marcadas para derreter
var _D: Dictionary
var _P: Dictionary
var _obras: Texture2D
var _gente := {}


func _init(u: InvUi) -> void:
	super(u)
	_D = JSON.parse_string(FileAccess.get_file_as_string("res://data/ferreiro.json"))
	_P = JSON.parse_string(FileAccess.get_file_as_string("res://data/acampamento.json")).pecas
	_obras = load("res://assets/pequebite/obras.webp")


func de(o: String, volta: bool) -> void:
	Obras.le()
	Nuc.le()
	if not volta or o != n:
		qual = null
		rola = 0.0
		aba = "pecas"
		nuc = ""
	n = o
	arma = ""
	if qual != null and not _esta(qual):
		qual = null
	marc = marc.filter(func(x): return _esta(x)) if volta else []
	if not _gente.has(n):
		_gente[n] = load("res://assets/pequebite/ferreiro_%s.webp" % n)
	if forja:
		forja.abre(n)


func _esta(it) -> bool:
	for s in Loot.SLOTS:
		if is_same(loot.eq.get(s), it):
			return true
	return loot.bag.any(func(x): return is_same(x, it))


# o que dá para usar aqui: [peça, espaço ou "", lugar na mochila]
func _lista() -> Array:
	var l: Array = []
	if n != "fornalha":
		for s in Loot.SLOTS:
			if loot.eq.get(s) != null:
				l.append([loot.eq[s], s, -1])
	for i in loot.bag.size():
		if Obras.serve(loot.bag[i]):
			l.append([loot.bag[i], "", i])
	if n == "altar":                                 # as que já podem subir vêm primeiro
		var sim := l.filter(func(x): return Obras.proxima(x[0]) != "" and Obras.m(x[0]) >= Obras.MAX)
		l = sim + l.filter(func(x): return Obras.proxima(x[0]) != "" and Obras.m(x[0]) < Obras.MAX)
	return l


func _gema(c: Vector2, r: float) -> void:            # a Essência: um losango de âmbar facetado
	var p := [c + Vector2(0, -r), c + Vector2(r * 0.68, -r * 0.18), c + Vector2(0, r), c + Vector2(-r * 0.68, -r * 0.18)]
	var rt := ui.root
	rt.draw_colored_polygon(PackedVector2Array([p[0], p[1], p[2], p[3]]), Color("#e08a1c"))
	rt.draw_colored_polygon(PackedVector2Array([p[0], p[1], c + Vector2(0, r * 0.05)]), Color("#ffd873"))
	rt.draw_colored_polygon(PackedVector2Array([p[0], c + Vector2(0, r * 0.05), p[3]]), Color("#fff0b8"))
	rt.draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.05), p[1], p[2]]), Color("#f2a52c"))
	rt.draw_polyline(PackedVector2Array([p[0], p[1], p[2], p[3], p[0]]), Color("#5c3408"), 1.2, true)


# a obra viva, com o ferreiro, no lado esquerdo
func _quadro_vivo(c: Vector2, larg: float) -> void:
	var r: Array = _P[n + "2"]
	var e := larg / (float(r[3]) * (1.28 if n == "fornalha" else 1.0))
	var o := c - Vector2(larg / 2.0, r[4] * e)
	var F: Dictionary = _D[n]
	var i: int = int(ui._clock * float(F.fps)) % int(F.homem.size())
	var cam: Array = [["homem", Color(1, 1, 1, 0.86)]]
	if n == "fornalha":
		var b: Array = F.base[0]
		ui.root.draw_texture_rect_region(_gente[n], Rect2(o + Vector2(b[4], b[5]) * e, Vector2(b[2], b[3]) * e), Rect2(b[0], b[1], b[2], b[3]))
		cam = [["fogo", Color.WHITE], ["fole", Color.WHITE]] + cam
	else:
		ui.root.draw_texture_rect_region(_obras, Rect2(o, Vector2(r[3], r[4]) * e), Rect2(r[1], r[2], r[3], r[4]))
	for q in cam:
		var x: Array = F[q[0]][i]
		ui.root.draw_texture_rect_region(_gente[n], Rect2(o + Vector2(x[4], x[5]) * e, Vector2(x[2], x[3]) * e), Rect2(x[0], x[1], x[2], x[3]), q[1])


func desenha(vs: Vector2) -> void:
	if arma != "" and ui._clock - arma_t > 2.6:
		arma = ""
	var W := minf(660.0, vs.x - 20.0)
	var H := 300.0
	var P := Vector2(roundf((vs.x - W) / 2.0), roundf((vs.y - H) / 2.0))
	var pr := Rect2(P, Vector2(W, H))
	ui._hit(pr, "panel")
	ui._panel(pr, TITULO[n], 13 * TZ, Color("#f1d58b"), 19.0, 0.08, false)
	var x0 := P.x + 25.0
	var y0 := P.y + 31.0
	var fim := P.y + H - 23.0
	var cw := 160.0
	_quadro_vivo(Vector2(x0 + cw / 2.0 - 4.0, y0 + 142.0), cw - 8.0)
	_paragrafo(DICA[n], Rect2(x0, y0 + 150.0, cw - 8.0, 44), 9, Color("#f1d58b"))
	var cx := Rect2(x0 + 6.0, fim - 50.0, cw - 20.0, 48.0)
	ui._box(cx)
	_gema(Vector2(cx.position.x + 16.0, cx.position.y + 13.0), 8.5)
	_txt(str(Obras.ess), cx.position.x + 30.0, cx.position.y + 1.0, 24, 12.5, Color("#ffdf8a"))
	ui.root.draw_texture_rect(_moeda, Rect2(cx.position.x + 8.5, cx.position.y + 27.0, 15, 15), false)
	_txt(str(loot.moedas), cx.position.x + 30.0, cx.position.y + 23.0, 24, 11, CLARO)
	var x := x0 + cw + 8.0
	var w := P.x + W - 25.0 - x
	ui.root.draw_line(Vector2(x - 7.0, y0), Vector2(x - 7.0, fim), Color(OURO, 0.3), 1.0)
	var topo := y0
	if n == "altar":
		var ax := x
		for q in [["pecas", "Equipamentos"], ["nucleos", "Núcleos da Albi"]]:
			var tw := ui._tw(q[1], 11) + 22.0
			var r := Rect2(ax, y0, tw, 25)
			var on: bool = aba == q[0]
			ui._vgrad(ui.root, r, [[0, Color("#8a5a2a")], [1, Color("#5a3618")]] if on else [[0, Color("#3a2414")], [1, Color("#241408")]])
			ui.root.draw_rect(r, Color("#281810"), false, 1.0)
			_txt(q[1], ax, y0, 25, 11, CLARO if on else OURO, HORIZONTAL_ALIGNMENT_CENTER, tw)
			ui._hit(r.grow_individual(0, 4, 0, 2), "aba_" + q[0])
			ax += tw + 4.0
		topo += 32.0
	var R := Rect2(x, topo, w, fim - topo)
	if aba == "nucleos" and n == "altar":
		_nucleos(R)
	else:
		_pecas(R)


func _pecas(r: Rect2) -> void:
	var l := _lista()
	var pe := 66.0
	var cols := int(floor((r.size.x + 6.0) / 46.0))
	var g0 := Vector2(r.position.x + roundf((r.size.x - cols * 46.0 + 6.0) / 2.0), r.position.y)
	grade = Rect2(r.position.x, r.position.y, r.size.x, r.size.y - pe - 4.0)
	ui._hit(grade, "grid")
	rola_max = maxf(0.0, ceilf(l.size() / float(cols)) * 46.0 - grade.size.y)
	rola = clampf(rola, 0.0, rola_max)
	for i in maxi(l.size(), cols * 3):
		var e := _espaco(i, cols, g0)
		var vis := e.intersection(grade)
		if vis.size.y <= 0.0:
			continue
		var it = l[i][0] if i < l.size() else null
		var mk: bool = n == "fornalha" and it != null and _marcada(it)
		ui._blit(ui.tex.slot_sel if it != null and (is_same(it, qual) or mk) else ui.tex.slot, e, vis, Color.WHITE if it != null else Color(1, 1, 1, 0.45))
		if it == null:
			continue
		var ir := Rect2(e.position + Vector2(4, 4), Vector2(32, 32))
		var iv := ir.intersection(vis)
		if iv.size.y > 0.0:
			ui.root.draw_rect(iv, Color("#121f18"))
			ui._blit(loot.icon(it.k), ir, iv, Color(1, 1, 1, 0.45 if n == "fornalha" and it.get("f", false) or n == "altar" and Obras.m(it) < Obras.MAX else 1.0))
		if it.q != "c":
			ui._ring(vis, e, Loot.COR[it.q], 1.0)
		ui.mais(e, it, vis)
		if mk:                                              # marcada: aro em brasa e o visto
			ui._ring(vis, e.grow(-1), Color(1.0, 0.55 + 0.12 * sin(ui._clock * 6.0), 0.15), 2.5)
			var vq := e.position + Vector2(9, 9)
			if vq.y > grade.position.y + 4.0 and vq.y < grade.end.y - 4.0:
				ui.root.draw_circle(vq, 7.5, Color("#3a1606"), true, -1.0, true)
				ui.root.draw_circle(vq, 6.2, Color("#ff9a3c"), true, -1.0, true)
				ui.root.draw_polyline(PackedVector2Array([vq + Vector2(-3, 0), vq + Vector2(-0.8, 2.6), vq + Vector2(3.4, -2.6)]), Color("#3a1606"), 2.0, true)
		if l[i][1] != "" and e.position.y >= grade.position.y - 2.0:            # vestida
			ui.root.draw_circle(e.position + Vector2(6, 6), 4.2, Color("#241408"), true, -1.0, true)
			ui.root.draw_circle(e.position + Vector2(6, 6), 3.0, VERDE, true, -1.0, true)
		if it.get("f", false) and e.position.y >= grade.position.y - 2.0:
			_txt("★", e.end.x - 11.0, e.position.y - 2.0, 12, 10 / TZ, Color("#ffcf5c"))
		ui._hit(vis, "v_%d" % i)
	if rola_max > 0.0:
		var tl := grade.size.y * grade.size.y / (grade.size.y + rola_max)
		ui.root.draw_rect(Rect2(grade.end.x - 1.5, grade.position.y + (grade.size.y - tl) * rola / rola_max, 2.5, tl), Color(OURO, 0.6))
	_rodape(Rect2(r.position.x, r.end.y - pe, r.size.x, pe), l.size())


# o preço: gema e moeda, em vermelho quando falta
func _preco(x: float, y: float, e: int, mo: int) -> float:
	_gema(Vector2(x + 7.0, y + 14.0), 7.5)
	var s := str(e)
	_txt(s, x + 18.0, y, 28, 11, Color("#ffdf8a") if Obras.ess >= e else Color("#ff8a70"))
	x += 18.0 + ui._tw(s, 11) + 10.0
	if mo > 0:
		ui.root.draw_texture_rect(_moeda, Rect2(x, y + 7.0, 14, 14), false)
		s = str(mo)
		_txt(s, x + 18.0, y, 28, 11, CLARO if loot.moedas >= mo else Color("#ff8a70"))
		x += 18.0 + ui._tw(s, 11) + 10.0
	return x


func _acao(r: Rect2, s: String, id: String, on: bool, quente := false) -> void:
	var bw := ui._tw(s, 11) + 44.0
	_botao(Rect2(r.end.x - bw, r.end.y - 30.0, bw, 29), s, id, on, false, quente)


func _rodape(r: Rect2, quantas: int) -> void:
	ui.root.draw_line(r.position, Vector2(r.end.x, r.position.y), Color(OURO, 0.3), 1.0)
	var x := r.position.x + 4.0
	var y1 := r.position.y + 5.0
	var y2 := r.end.y - 30.0
	if n == "fornalha":
		_rodape_derrete(r, quantas)
		return
	if qual == null:
		_txt("Toque numa peça" if quantas > 0 else ("Nenhuma peça na mochila" if n != "altar" else "Nenhuma peça que possa subir"), x, y1, 24, 10.5, OURO)
		return
	var it: Dictionary = qual
	var nome := Loot.item_name(it)
	_txt(nome, x, y1, 24, 11, Loot.COR[it.q])
	var tx := x + ui._tw(nome, 11) + 10.0
	var novo: Dictionary = it.duplicate()
	if n == "bigorna":
		if Obras.m(it) >= Obras.MAX:
			_txt(Loot.linha(it), tx, y1, 24, 10, VERDE)
			_txt("No máximo! " + ("O altar pode subir a raridade dela." if Obras.proxima(it) != "" else ""), x, y2, 28, 10, OURO)
			return
		novo.m = Obras.m(it) + 1
		_de_para(tx, y1, r.end.x, it, novo)
		var c := Obras.custo(it)
		_preco(x, y2, c[0], c[1])
		_acao(r, "Fortalecer", "bate", Obras.ess >= c[0] and loot.moedas >= c[1])
	else:
		var q := Obras.proxima(it)
		if q == "":
			_txt(Loot.linha(it), tx, y1, 24, 10, VERDE)
			_txt("Já está na raridade mais alta!", x, y2, 28, 10, OURO)
			return
		novo.q = q
		novo.m = 2
		_de_para(tx, y1, r.end.x, it, novo)
		if Obras.m(it) < Obras.MAX:
			_txt("Precisa estar +5. Fortaleça na Bigorna.", x, y2, 28, 10, OURO)
			return
		var c: Array = Obras.SOBE[it.q]
		_preco(x, y2, c[1], c[2])
		_acao(r, "Virar " + Obras.NOMES[q], "muda", Obras.ess >= c[1] and loot.moedas >= c[2])


func _marcada(it) -> bool:
	return marc.any(func(x): return is_same(x, it))


func _q_marca(q: String) -> Array:          # as peças soltas dessa raridade, sem reforço e sem M
	return loot.bag.filter(func(x): return Obras.serve(x) and x.q == q and Obras.m(x) == 0 and not x.get("f", false))


# marcar por raridade, quanto rende e o botão
func _rodape_derrete(r: Rect2, quantas: int) -> void:
	var x := r.position.x + 4.0
	var y1 := r.position.y + 6.0
	if quantas == 0:
		_txt("Nenhuma peça na mochila", x, y1, 24, 10.5, OURO)
		return
	_txt("Marcar:", x, y1, 22, 10, OURO)
	x += ui._tw("Marcar:", 10) + 8.0
	for q in [["c", "Comuns"], ["a", "Ambarinas"]]:
		var l := _q_marca(q[0])
		if l.is_empty():
			continue
		var todas: bool = l.all(func(z): return _marcada(z))
		var s := "%s (%d)" % [q[1], l.size()]
		var w := ui._tw(s, 9.5) + 16.0
		var b := Rect2(x, y1, w, 22)
		ui._vgrad(ui.root, b, [[0, Color("#8a5a2a")], [1, Color("#5a3618")]] if todas else [[0, Color("#3a2414")], [1, Color("#241408")]])
		ui.root.draw_rect(b, Color(Loot.COR[q[0]], 0.8 if todas else 0.4), false, 1.0)
		_txt(s, b.position.x, y1, 22, 9.5, Loot.COR[q[0]], HORIZONTAL_ALIGNMENT_CENTER, w)
		ui._hit(b.grow(4), "todas_" + q[0])
		x += w + 6.0
	if not marc.is_empty():
		var s := "Limpar"
		var w := ui._tw(s, 9.5) + 14.0
		_txt(s, x, y1, 22, 9.5, OURO, HORIZONTAL_ALIGNMENT_CENTER, w)
		ui._hit(Rect2(x, y1 - 3.0, w, 28), "limpa")
	x = r.position.x + 4.0
	var y2 := r.end.y - 30.0
	if marc.is_empty():
		_txt(Loot.item_name(qual) + ": marcada com M, não derrete" if qual != null else "Toque nas peças que quer derreter", x, y2, 28, 10, OURO)
		return
	var tot := 0
	for it in marc:
		tot += Obras.rende(it)
	_gema(Vector2(x + 7.0, y2 + 14.0), 7.5)
	_txt("+%d" % tot, x + 18.0, y2, 28, 12, Color("#ffdf8a"))
	var nome: String = Loot.item_name(marc[0]) if marc.size() == 1 else "%d peças" % marc.size()
	_txt(nome, x + 26.0 + ui._tw("+%d" % tot, 12), y2, 28, 10, Loot.COR[marc[0].q] if marc.size() == 1 else CLARO)
	_acao(r, ("Derreter" if marc.size() == 1 else "Derreter %d" % marc.size()) if arma != "derrete" else ("Tem rara! De novo" if _rara() else "Toque de novo"), "derrete", true, arma == "derrete")


func _rara() -> bool:
	return marc.any(func(x): return x.q in ["e", "l"] or Obras.m(x) > 0)


func _de_para(x: float, y: float, fim: float, a: Dictionary, b: Dictionary) -> void:
	var s := Loot.linha(a)
	var d := Loot.linha(b)
	var tam := 10.0
	while tam > 7.5 and x + ui._tw(s, tam) + ui._tw(d, tam) + 24.0 > fim:
		tam -= 0.5
	_txt(s, x, y, 24, tam, CLARO)
	x += ui._tw(s, tam) + 5.0
	var c := Vector2(x + 5.0, y + 13.0)
	ui.root.draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -4), c + Vector2(4, 0), c + Vector2(-4, 4)]), OURO)
	_txt(d, x + 14.0, y, 24, tam, VERDE)


func _nucleos(r: Rect2) -> void:
	var ks: Array = Nuc.LISTA.keys()
	var lw := r.size.x / 5.0
	for i in ks.size():
		var k: String = ks[i]
		var c := Vector2(r.position.x + lw * (i % 5 + 0.5), r.position.y + 26.0 + 58.0 * (i / 5))
		var tem: bool = Nuc.g.has(k)
		if k == nuc:
			ui.root.draw_circle(c, 27.0, Color(Nuc.LISTA[k][2], 0.30), true, -1.0, true)
		ui.root.draw_texture_rect(Nuc.arte(k), Rect2(c - Vector2(22, 22), Vector2(44, 44)), false, Color.WHITE if tem else Color(0.20, 0.20, 0.25, 0.85))
		if tem:
			var s := "%d/%d" % [int(Nuc.r.get(k, 0)), Nuc.repetidos(k)] if int(Nuc.g[k]) < Nuc.GRAUS else "máx."
			_txt(s, c.x + 10.0, c.y + 9.0, 14, 9, VERDE if int(Nuc.r.get(k, 0)) >= Nuc.repetidos(k) else CLARO)
			ui._hit(Rect2(c - Vector2(lw / 2.0, 28), Vector2(lw, 57)), "nuc_" + k)
	var p := Rect2(r.position.x, r.end.y - 92.0, r.size.x, 92.0)
	ui.root.draw_line(p.position, Vector2(p.end.x, p.position.y), Color(OURO, 0.3), 1.0)
	if nuc == "":
		_txt("Núcleos repetidos fortalecem o que a Albi já tem", p.position.x + 4.0, p.position.y + 6.0, 24, 10, OURO)
		return
	var g: int = Nuc.g[nuc]
	_txt("%s · grau %d" % [Nuc.LISTA[nuc][0], g], p.position.x + 4.0, p.position.y + 5.0, 22, 11, Nuc.LISTA[nuc][2])
	_paragrafo(Nuc.texto(nuc, mini(g + 1, Nuc.GRAUS)), Rect2(p.position.x + 4.0, p.position.y + 28.0, p.size.x - 8.0, 32), 9, VERDE if g < Nuc.GRAUS else CLARO, HORIZONTAL_ALIGNMENT_LEFT)
	if g >= Nuc.GRAUS:
		_txt("No máximo!", p.position.x + 4.0, p.end.y - 30.0, 28, 11, OURO)
		return
	var x := _preco(p.position.x + 4.0, p.end.y - 30.0, Nuc.essencia(nuc), 0)
	var t: int = int(Nuc.r.get(nuc, 0))
	ui.root.draw_texture_rect(Nuc.arte(nuc), Rect2(x, p.end.y - 26.0, 20, 20), false)
	_txt("%d de %d" % [t, Nuc.repetidos(nuc)], x + 24.0, p.end.y - 30.0, 28, 11, CLARO if t >= Nuc.repetidos(nuc) else Color("#ff8a70"))
	_acao(p, "Fundir", "funde", t >= Nuc.repetidos(nuc) and Obras.ess >= Nuc.essencia(nuc))


func _trabalha(s: String, cor: Color) -> void:
	if forja:
		ui.close()
		forja.trabalha(n, s, cor)


func clica(id: String) -> void:
	if id.begins_with("aba_"):
		aba = id.substr(4)
		rola = 0.0
		ui._tone(620, 760, 0.05, 0.02)
	elif id.begins_with("nuc_"):
		nuc = id.substr(4)
		ui._tone(620, 760, 0.05, 0.02)
	elif id.begins_with("v_"):
		var l := _lista()
		var i := int(id.substr(2))
		if n == "fornalha":                           # marca e desmarca quantas quiser
			arma = ""
			qual = null
			if i < l.size():
				var it: Dictionary = l[i][0]
				if it.get("f", false):
					qual = it
					ui._tone(240, 180, 0.12, 0.03)
					return
				var ja := _marcada(it)
				marc = marc.filter(func(z): return not is_same(z, it))
				if not ja:
					marc.append(it)
				ui._tone(760 if not ja else 520, 980 if not ja else 400, 0.06, 0.03)
			return
		qual = l[i][0] if i < l.size() and not is_same(l[i][0], qual) else null
		arma = ""
		ui._tone(620, 760, 0.05, 0.02)
	elif id.begins_with("todas_"):
		var l := _q_marca(id.substr(6))
		var todas: bool = l.all(func(z): return _marcada(z))
		marc = marc.filter(func(z): return not l.any(func(y): return is_same(y, z)))
		if not todas:
			marc.append_array(l)
		arma = ""
		ui._tone(620, 900, 0.07, 0.03)
	elif id == "limpa":
		marc.clear()
		arma = ""
		ui._tone(520, 400, 0.06, 0.03)
	elif id == "derrete" and not marc.is_empty():
		if (marc.size() > 1 or _rara()) and arma != "derrete":      # várias, rara ou reforçada: pede o segundo toque
			arma = "derrete"
			arma_t = ui._clock
			return
		var onde: Array = []
		for k in loot.bag.size():
			if loot.bag[k] != null and _marcada(loot.bag[k]):
				onde.append(k)
		marc.clear()
		arma = ""
		var g := Obras.derrete_varias(loot, onde)
		if g > 0:
			_trabalha("+%d Essência" % g, Color("#ffcf5c"))
	elif id == "bate" and qual != null:
		if Obras.fortalece(loot, qual):
			_trabalha(Loot.item_name(qual) + "!", Loot.COR[qual.q])
	elif id == "muda" and qual != null:
		if Obras.transmuta(loot, qual):
			_trabalha(Loot.item_name(qual) + "!", Loot.COR[qual.q])
	elif id == "funde" and nuc != "":
		if Obras.funde(nuc):
			_trabalha("%s grau %d!" % [Nuc.LISTA[nuc][0], int(Nuc.g[nuc])], Nuc.LISTA[nuc][2])
	ui.root.queue_redraw()
