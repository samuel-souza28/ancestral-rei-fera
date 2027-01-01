class_name InvUi
extends CanvasLayer
# Mochila (v466/v471/v499) e tela ATRIBUTOS (v469/v471/v472) com a aba Habilidades (sklV474) da v508.
# Tudo desenhado à mão com a arte da v508 (moldura em 9 partes, espaços, botões de runa), nas mesmas
# medidas em px da versão HTML. A mochila abre no botão do canto direito; os atributos, nas curvas de vida e
# mana em volta do medalhão ou na terceira aba da mochila.

const TZ := 1.3                       # zoom de texto do WebView do Redmi (as fotos da v508 mostram o texto ~1,3×)
const HOLD := 0.28
const SLOP := 9.0
const ATR_K := ["FOR", "AGI", "VIT", "INT", "DES", "SOR"]
const ATR_NOME := {"FOR": "Força", "AGI": "Agilidade", "VIT": "Vitalidade", "INT": "Inteligência", "DES": "Destreza", "SOR": "Sorte"}
const HEX := {"w": 360.0, "h": 408.0, "c": [0.4998107677719452, 0.49733119873136467], "v": [[0.5019333799208013, 0.0601440785957989], [0.9281049127640036, 0.27886231972127695], [0.9282353631350464, 0.7177775017081806], [0.5019578664799254, 0.9363234264293953], [0.06933973240255963, 0.7174263422646545], [0.0692933519293352, 0.27345352366888176]]}
const SK_NM := {"garras": "Garras de Fogo", "rugido": "Rugido Flamejante", "olhar": "Olhar Feral", "punhos": "Punhos Escaldantes", "pisadas": "Pisadas Relâmpago"}
const EQ_L := [["elmo", "Elmo"], ["ombreira", "Ombreira"], ["armadura", "Armadura"], ["luvas", "Luvas"], ["botas", "Botas"], ["nucleo", "Núcleo"]]
const EQ_R := [["manto", "Manto"], ["amuleto", "Amuleto"], ["varinha", "Varinha"], ["grimorio", "Grimório"], ["anel", "Anel"], ["anel2", "Anel"]]

var loot: Loot
var levels: Levels
var vitals: Vitals
var player: Node2D
var mode := ""                        # "", "bag", "atr"
var font: Font
var bold: FontVariation
var tex := {}
var root: Control
var _hits: Array = []                 # [Rect2, id]
var _press = null                     # {id, pos, t, i}
var _clock := 0.0

# mochila
var bag_tab := "itens"
var sel := -1
var marking := false
var marks := {}
var trash_arm := 0.0
var scroll := 0.0
var _scroll_max := 0.0
var _drag = null                      # {i, pos, tgt, hot}
var _grid := Rect2()
var _cols := 10
var _info_rt: RichTextLabel
var _giro: Texture2D = load("res://assets/ui/loja/moeda_giro.png")
var _info_box := Rect2()
var _sort_on := 0.0
var _scroll_drag = null

# atributos
var atr_tab := "equip"
var eq_sel := ""
var _jin_tex: Texture2D
var _jin_req := false


func _ready() -> void:
	layer = 11
	font = load("res://assets/menu/gaia.woff2")
	bold = FontVariation.new()
	bold.base_font = font
	bold.variation_embolden = 0.6
	for k in ["frame", "close", "tab", "tab_on", "wrench", "bag", "tab_go", "slot", "slot_hover", "slot_sel", "track", "thumb", "coin", "sep",
			"use", "use_press", "fav", "fav_on", "trash", "select", "select_on", "sort", "sort_on", "mark", "mark_on", "niche", "hex", "spin"]:
		tex[k] = load("res://assets/ui/inv/%s.png" % k)
	for s in ["luvas", "ombreira", "elmo", "armadura", "manto", "botas", "amuleto", "varinha", "grimorio", "anel", "anel2", "nucleo"]:
		tex["eq_" + s] = load("res://assets/ui/inv/eq_%s.png" % s)
	for k in ATR_K:
		tex["rune_" + k] = load("res://assets/ui/inv/rune_%s.png" % k)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.visible = false
	root.draw.connect(_draw_root)
	root.gui_input.connect(_input_root)
	add_child(root)
	_info_rt = RichTextLabel.new()
	_info_rt.bbcode_enabled = true
	_info_rt.scroll_active = false
	_info_rt.fit_content = false
	_info_rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_rt.add_theme_font_override("normal_font", font)
	_info_rt.add_theme_font_override("bold_font", font)
	_info_rt.add_theme_font_override("italics_font", font)
	_info_rt.add_theme_font_size_override("normal_font_size", int(11 * TZ))
	_info_rt.add_theme_font_size_override("bold_font_size", int(11 * TZ))
	_info_rt.add_theme_color_override("default_color", Color("#c7973e"))
	_info_rt.add_theme_constant_override("line_separation", -2)
	root.add_child(_info_rt)
	if loot:
		loot.changed = func(): if root.visible: root.queue_redraw()


func is_open() -> bool:
	return mode != "" or (arvore != null and arvore.visible) or (elemental != null and elemental.visible)


# a árvore das passivas (arvore_ui.gd), em tela cheia por cima da mochila
var arvore: ArvoreUi
var elemental = null               # a Árvore Elemental (elemental_ui.gd)
var loja: LojaUi
var juke = null                    # a jukebox do Bar do Magno (jukebox_ui.gd)
const JukeUi := preload("res://scripts/jukebox_ui.gd")
var banco = null                   # o balcão do Banco Real (banco_ui.gd)
const BancoUi := preload("res://scripts/banco_ui.gd")
var mercado = null                 # as lojas do Reino (mercado_ui.gd)
const MercadoUi := preload("res://scripts/mercado_ui.gd")
var albi_ui = null                 # a companheira e as habilidades dela (albi_ui.gd)
const AlbiUi := preload("res://scripts/albi_ui.gd")


# a loja da coruja usa esta mesma tela
func open_loja() -> void:
	if loja == null:
		loja = LojaUi.new(self)
	loja.abre()
	mode = "loja"
	root.visible = true
	_info_rt.visible = false
	root.queue_redraw()


func open_mercado(l: String) -> void:
	if l == "banco":
		open_banco()
		banco.aba = "compra"
		return
	if mercado == null:
		mercado = MercadoUi.new(self)
	mercado.de(l)
	mode = "mercado"
	root.visible = true
	_info_rt.visible = false
	root.queue_redraw()


func open_banco() -> void:
	if banco == null:
		banco = BancoUi.new(self)
	banco.abre()
	mode = "banco"
	root.visible = true
	_info_rt.visible = false
	root.queue_redraw()


var obra = null                        # as obras do acampamento (obras_ui.gd)
func open_obra(n: String, forja, volta := false) -> void:
	if obra == null:
		obra = load("res://scripts/obras_ui.gd").new(self)
	obra.forja = forja
	obra.de(n, volta)
	mode = "obra"
	root.visible = true
	_info_rt.visible = false
	root.queue_redraw()


func open_albi(a) -> void:
	if mode == "albi":
		close()
		return
	if albi_ui == null:
		albi_ui = AlbiUi.new(self)
	albi_ui.albi = a
	albi_ui.abre()
	mode = "albi"
	root.visible = true
	_info_rt.visible = false
	root.queue_redraw()


func open_juke() -> void:
	if juke == null:
		juke = JukeUi.new(self)
	juke.abre()
	mode = "juke"
	root.visible = true
	_info_rt.visible = false
	root.queue_redraw()


# a moeda do leão: descansa de frente e, de tempos em tempos, dá uma volta inteira
func moeda(r: Rect2) -> void:
	var u := fmod(_clock, 5.0) / 2.2
	root.draw_texture_rect_region(_giro, r, Loot.giro(smoothstep(0.0, 1.0, u) if u < 1.0 else 0.0, 96.0))


# quantidade no canto do espaço
# o + da bigorna, no canto de baixo
func mais(r: Rect2, it: Dictionary, vis: Rect2) -> void:
	var m := int(it.get("m", 0))
	if m > 0 and vis.end.y >= r.end.y - 1.0 and vis.position.y < r.end.y - 14.0:
		var s := "+%d" % m
		var tm := 9.0 if r.size.x > 34.0 else 6.5
		var al := 13.0 if r.size.x > 34.0 else 9.5
		var w := _tw(s, tm) + (5.0 if r.size.x > 34.0 else 2.0)
		root.draw_rect(Rect2(r.end.x - w - 2.0, r.end.y - al - 2.0, w, al), Color(0.05, 0.04, 0.03, 0.80))
		_text(root, s, Vector2(r.end.x - w - 2.0, _base(r.end.y - al - 2.0, al, tm)), tm, Color("#ffe08a") if m < 5 else Color("#ffb040"), HORIZONTAL_ALIGNMENT_CENTER, w)


func quantos(r: Rect2, n: int) -> void:
	var s := str(n)
	var fs := int(9.5 * TZ)
	var p := Vector2(r.end.x - 4.0 - font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, r.end.y - 4.5)
	root.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.03, 0.05, 0.04, 0.95))
	root.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#fff3c4"))


func abre_arvore() -> void:
	if Passivas.current == null:
		return
	if arvore == null:
		var c := CanvasLayer.new()
		c.layer = 13
		add_child(c)
		arvore = ArvoreUi.new()
		arvore.pas = Passivas.current
		arvore.player = player
		c.add_child(arvore)
	close()
	arvore.abre()


func abre_elemental(troca := false) -> void:
	var E = load("res://scripts/elemental.gd")
	if elemental == null:
		var c := CanvasLayer.new()
		c.layer = 13
		add_child(c)
		elemental = load("res://scripts/elemental_ui.gd").new()
		elemental.el = E.atual if E.atual != null else E.new()
		elemental.player = player
		elemental.pas = Passivas.current
		c.add_child(elemental)
	close()
	elemental.abre()
	if troca:
		elemental.mostra_troca()


# ---------- abrir e fechar ----------
func open_bag() -> void:
	mode = "bag"
	bag_tab = "itens"
	sel = -1
	_set_marking(false)
	_idle_info()
	root.visible = true
	root.queue_redraw()


func open_atr() -> void:
	mode = "atr"
	eq_sel = ""
	root.visible = true
	_info_rt.visible = false
	if not _jin_req and _jin_tex == null:
		_jin_req = true
		ResourceLoader.load_threaded_request("res://assets/jin/idle_4.webp")
	root.queue_redraw()


func close() -> void:
	if _drag != null:
		_drag = null
	_press = null
	mode = ""
	root.visible = false
	_info_rt.visible = false


func toggle_bag() -> void:
	if mode == "bag":
		close()
	else:
		open_bag()


func _process(dt: float) -> void:
	_clock += dt
	if mode == "":
		return
	if trash_arm > 0.0 and _clock - trash_arm > 2.6:
		trash_arm = 0.0
		if mode == "bag":
			if marking:
				_mark_info()
			elif sel >= 0:
				_show_info(sel)
	# segurar o + de uma habilidade ou atributo repete
	if _press != null and mode == "atr" and (String(_press.id).begins_with("skl_") or String(_press.id).begins_with("plus_") or String(_press.id).begins_with("minus_")) and _clock - float(_press.t) > 0.4 and _clock - float(_press.get("rep", 0.0)) > 0.09:
		_press.rep = _clock
		if _hit_at(_press.pos) == _press.id:
			_press.moved = true                       # ao soltar, não conta mais um
			_atr_action(_press.id)
			root.queue_redraw()
	# segurar 0,28 s num item começa o arrasto
	if _press != null and _press.get("i", -1) >= 0 and _drag == null and _clock - float(_press.t) >= HOLD and mode == "bag":
		_start_drag(_press.i, _press.pos)
		_press = null
	if _drag != null:
		_drag_scroll(dt)
	if _jin_req and _jin_tex == null:
		if ResourceLoader.load_threaded_get_status("res://assets/jin/idle_4.webp") == ResourceLoader.THREAD_LOAD_LOADED:
			_jin_tex = ResourceLoader.load_threaded_get("res://assets/jin/idle_4.webp")
	root.queue_redraw()


# ---------- desenho: utilidades ----------
func _nine(c: CanvasItem, t: Texture2D, r: Rect2, sm: Array, dm: Array, fill := true, mod := Color.WHITE) -> void:
	# border-image: sm = recortes na imagem (cima, direita, baixo, esquerda), dm = larguras na tela
	var tw := float(t.get_width())
	var th := float(t.get_height())
	var sx := [0.0, float(sm[3]), tw - float(sm[1]), tw]
	var sy := [0.0, float(sm[0]), th - float(sm[2]), th]
	var dx := [r.position.x, r.position.x + float(dm[3]), r.end.x - float(dm[1]), r.end.x]
	var dy := [r.position.y, r.position.y + float(dm[0]), r.end.y - float(dm[2]), r.end.y]
	for j in 3:
		for i in 3:
			if i == 1 and j == 1 and not fill:
				continue
			var s := Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j])
			var d := Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j])
			if s.size.x > 0.01 and s.size.y > 0.01 and d.size.x > 0.01 and d.size.y > 0.01:
				c.draw_texture_rect_region(t, d, s, mod)


func _text(c: CanvasItem, s: String, pos: Vector2, size: float, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, f: Font = null, spacing := 0.0, shadow := Color(0, 0, 0, 0)) -> void:
	var fo: Font = f if f else font
	var fs := int(round(size * TZ))
	if spacing != 0.0:
		var total := _tw(s, size, fo, spacing)
		var x := pos.x
		if align == HORIZONTAL_ALIGNMENT_CENTER:
			x = pos.x + (w - total) / 2.0
		elif align == HORIZONTAL_ALIGNMENT_RIGHT:
			x = pos.x + w - total
		for ch in s:
			if shadow.a > 0:
				c.draw_string(fo, Vector2(x, pos.y + 1), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, shadow)
			c.draw_string(fo, Vector2(x, pos.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
			x += fo.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + spacing * size
		return
	if shadow.a > 0:
		c.draw_string(fo, pos + Vector2(0, 1), s, align, w, fs, shadow)
	c.draw_string(fo, pos, s, align, w, fs, col)


func _tw(s: String, size: float, f: Font = null, spacing := 0.0) -> float:
	var fo: Font = f if f else font
	var fs := int(round(size * TZ))
	if spacing == 0.0:
		return fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := 0.0
	for ch in s:
		x += fo.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + spacing * size
	return x - spacing * size


# baseline para centrar o texto numa caixa
func _base(y: float, h: float, size: float, f: Font = null) -> float:
	var fo: Font = f if f else font
	var fs := int(round(size * TZ))
	return y + (h - fo.get_height(fs)) / 2.0 + fo.get_ascent(fs)


func _vgrad(c: CanvasItem, r: Rect2, stops: Array) -> void:
	# fundo em gradiente vertical: stops = [[0..1, Color], ...]
	for i in stops.size() - 1:
		var y0: float = r.position.y + r.size.y * float(stops[i][0])
		var y1: float = r.position.y + r.size.y * float(stops[i + 1][0])
		if y1 - y0 < 0.01:
			continue
		var c0: Color = stops[i][1]
		var c1: Color = stops[i + 1][1]
		c.draw_polygon(PackedVector2Array([Vector2(r.position.x, y0), Vector2(r.end.x, y0), Vector2(r.end.x, y1), Vector2(r.position.x, y1)]),
			PackedColorArray([c0, c0, c1, c1]))


func _hit(r: Rect2, id: String) -> void:
	_hits.append([r, id])


func _hit_at(p: Vector2) -> String:
	for i in range(_hits.size() - 1, -1, -1):
		if (_hits[i][0] as Rect2).has_point(p):
			return _hits[i][1]
	return ""


func _draw_root() -> void:
	_hits.clear()
	var vs := root.size
	root.draw_rect(Rect2(Vector2.ZERO, vs), Color(4 / 255.0, 10 / 255.0, 7 / 255.0, 0.45))
	if mode == "bag":
		_draw_bag(vs)
	elif mode == "atr":
		_draw_atr(vs)
	elif mode == "loja":
		loja.desenha(vs)
	elif mode == "juke":
		juke.desenha(vs)
	elif mode == "banco":
		banco.desenha(vs)
	elif mode == "mercado":
		mercado.desenha(vs)
	elif mode == "albi":
		albi_ui.desenha(vs)
	elif mode == "obra":
		obra.desenha(vs)


func _panel(r: Rect2, title: String, title_size: float, title_col: Color, title_h: float, spacing: float, bold_title: bool) -> void:
	_nine(root, tex.frame, r, [70, 58, 58, 58], [23, 19, 19, 19])
	# título no alto da moldura e X de fechar (top -24 px, right 10,5 px da caixa interna)
	var ty := r.position.y + 23.0 - title_h
	_text(root, title, Vector2(r.position.x, _base(ty, title_h, title_size / TZ * TZ / TZ, bold if bold_title else font)), title_size / TZ, title_col,
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, bold if bold_title else font, spacing, Color(0, 0, 0, 0.8))
	var cr := Rect2(r.end.x - 19.0 - 10.5 - 27.0, r.position.y + 23.0 - 24.0, 27, 26)
	root.draw_texture_rect(tex.close, cr, false)
	_hit(cr.grow(6), "close")


# ==================== MOCHILA ====================
func _bag_layout(vs: Vector2) -> Dictionary:
	var W := minf(620.0, vs.x - 20.0)
	var side_w := maxf(32.0, _tw("Moedas", 10, font, 0.04) / TZ)   # a largura da coluna segue o texto sem zoom
	var cx := 19.0 + 6.0
	var cw := W - 50.0
	var main_w := cw - 36.0 - 8.0 - 8.0 - side_w
	var grid_w := main_w - 6.0 - 14.0
	_cols = maxi(1, int(floor((grid_w + 6.0) / 46.0)))
	var acts_h := 31.0
	var H := 23.0 + 8.0 + 180.0 + 6.0 + 10.0 + 4.0 + acts_h + 2.0 + 19.0
	var P := Vector2(roundf((vs.x - W) / 2.0), roundf((vs.y - H) / 2.0))
	return {"W": W, "H": H, "P": P, "cx": cx, "cw": cw, "main_w": main_w, "grid_w": grid_w, "side_w": side_w}


func _draw_bag(vs: Vector2) -> void:
	var L := _bag_layout(vs)
	var P: Vector2 = L.P
	var pr := Rect2(P, Vector2(L.W, L.H))
	_hit(pr, "panel")
	_panel(pr, "MOCHILA", 13 * TZ, Color("#f1d58b"), 19.0, 0.08, false)
	var x0: float = P.x + L.cx
	var y0: float = P.y + 23.0 + 8.0
	# abas: Itens (mochila), Ferramentas (chave) e Habilidades/atributos (livro da lua)
	var tabs := [["itens", tex.bag, Vector2(24, 24)], ["ferramentas", tex.wrench, Vector2(28, 14)], ["go", tex.tab_go, Vector2(24, 24)]]
	for i in tabs.size():
		var r := Rect2(x0, y0 + i * 52.0, 36, 46)
		var on: bool = bag_tab == tabs[i][0]
		root.draw_texture_rect(tex.tab_on if on else tex.tab, r, false)
		var isz: Vector2 = tabs[i][2]
		var it: Texture2D = tabs[i][1]
		var fit := minf(isz.x / it.get_width(), isz.y / it.get_height())
		var ds := Vector2(it.get_width(), it.get_height()) * fit
		root.draw_texture_rect(it, Rect2(r.get_center() - ds / 2.0, ds), false, Color(1, 1, 1, 1.0 if on else 0.72))
		_hit(r, "tab_" + tabs[i][0])
	# grade
	var gx: float = x0 + 36.0 + 8.0
	var gw: float = L.grid_w
	var content_w := _cols * 46.0 - 6.0
	var g0 := Vector2(gx + roundf((gw - content_w) / 2.0), y0)
	_grid = Rect2(gx, y0, gw, 180)
	var sx: float = gx + gw + 6.0
	if bag_tab == "itens":
		var rows := int(ceil(Loot.N / float(_cols)))
		var ch := rows * 46.0 - 6.0 + 4.0
		_scroll_max = maxf(0.0, ch - 180.0)
		scroll = clampf(scroll, 0.0, _scroll_max)
		_draw_grid(g0)
		_hit(_grid, "grid")
		# barra de rolagem (inv-scroll / inv-thumb)
		if _scroll_max > 0.0:
			var tr := Rect2(sx, y0, 14, 180)
			_nine(root, tex.track, tr, [24, 0, 24, 0], [6, 0, 6, 0])
			var tl := maxf(28.0, roundf(180.0 * 180.0 / ch))
			var ty := roundf((180.0 - tl) * scroll / _scroll_max)
			_nine(root, tex.thumb, Rect2(sx, y0 + ty, 14, tl), [34, 0, 34, 0], [9, 0, 9, 0])
			_hit(tr, "track")
	else:
		_text(root, "Nenhuma ferramenta ainda", Vector2(gx, _base(y0, 180, 12)), 12, Color(199 / 255.0, 151 / 255.0, 62 / 255.0, 0.9), HORIZONTAL_ALIGNMENT_CENTER, L.main_w)
	# moedas
	var sdx: float = sx + 14.0 + 8.0
	var sw: float = L.side_w
	_text(root, "Moedas", Vector2(sdx, _base(y0, 12, 10)), 10, Color("#c7973e"), HORIZONTAL_ALIGNMENT_CENTER, sw, font, 0.04)
	moeda(Rect2(sdx + (sw - 38.0) / 2.0, y0 + 17.0, 38, 38))
	_text(root, str(loot.moedas), Vector2(sdx - 6.0, _base(y0 + 56.0, 16, 11)), 11 if loot.moedas < 100000 else 8, Color("#ffdf8a"), HORIZONTAL_ALIGNMENT_CENTER, sw + 12.0)
	# separador
	var sy := y0 + 180.0 + 6.0
	_nine(root, tex.sep, Rect2(x0 + 2.0, sy, L.cw - 4.0, 10), [0, 34, 0, 34], [0, 11, 0, 11])
	# ações: Usar, M (favorito), lixeira, Selecionar, Organizar, texto à direita
	var ay := sy + 10.0 + 4.0
	var ax := x0 + 2.0
	var it_sel = loot.bag[sel] if sel >= 0 else null
	var use_on := not marking and it_sel != null and bag_tab == "itens"
	var nm := marks.size()
	var favs := 0
	for i in marks:
		if loot.bag[i] != null and loot.bag[i].get("f", false):
			favs += 1
	var fav_on := (marking and nm > 0) or (not marking and it_sel != null)
	var trash_on := (marking and nm > 0 and favs < nm) or (not marking and it_sel != null)
	var hot := ""
	if _drag != null:
		hot = _drag.get("hot", "")
	_btn(Rect2(ax, ay + 1.5, 73, 28), tex.use_press if hot == "use" else tex.use, use_on, "use", "Usar", hot == "use")
	ax += 73.0 + 8.0
	var fav_lit: bool = (marking and nm > 0 and favs == nm) or (not marking and it_sel != null and it_sel.get("f", false))
	_btn(Rect2(ax, ay + 0.5, 31, 30), tex.fav_on if (fav_lit or hot == "fav") else tex.fav, fav_on, "fav", "", hot == "fav")
	ax += 31.0 + 8.0
	_btn(Rect2(ax, ay + 0.5, 31, 30), tex.trash, trash_on, "trash", "", hot == "trash" or trash_arm > 0.0, trash_arm > 0.0)
	ax += 31.0 + 8.0
	var tools_on := bag_tab == "itens"
	_btn(Rect2(ax, ay, 31, 31), tex.select_on if marking else tex.select, tools_on, "select")
	ax += 31.0 + 8.0
	_btn(Rect2(ax, ay, 31, 31), tex.sort_on if _clock - _sort_on < 0.35 else tex.sort, tools_on, "sort")
	ax += 31.0 + 8.0
	# texto (inv-info): à direita, até 62% da largura e 38 px de altura
	var iw := minf((L.cw - 4.0) * 0.62, P.x + L.cx + L.cw - 2.0 - ax)
	var ih := 38.0 * TZ * 0.86
	_info_box = Rect2(P.x + L.cx + L.cw - 2.0 - iw, ay + 15.5 - ih / 2.0, iw, ih)
	_info_rt.position = _info_box.position
	_info_rt.size = _info_box.size
	_info_rt.visible = true
	# fantasma do item arrastado
	if _drag != null:
		var it = loot.bag[_drag.i]
		if it != null:
			var gp: Vector2 = _drag.pos + Vector2(0, -30)
			var s := 40.0 * 1.15
			var gr := Rect2(gp - Vector2(s, s) / 2.0, Vector2(s, s))
			root.draw_rect(gr.grow(2), Color(0, 0, 0, 0.35))
			root.draw_rect(gr, Color("#121f18"))
			if it.q != "c":
				root.draw_rect(gr.grow(1), Loot.COR[it.q], false, 1.0)
			root.draw_texture_rect(loot.icon(it.k), gr, false, Color(1, 1, 1, 0.92))


func _btn(r: Rect2, t: Texture2D, enabled: bool, id: String, label := "", hot := false, arm := false) -> void:
	var m := Color(1, 1, 1, 1.0 if enabled else 0.5)
	if not enabled:
		m = Color(0.8, 0.78, 0.74, 0.5)
	if hot:
		m = Color(1.35, 1.35, 1.3, 1.0)
	if arm:
		root.draw_texture_rect(t, r.grow(3), false, Color(1, 0.48, 0.33, 0.35))
		m = Color(1.15, 1.1, 1.05, 1)
	root.draw_texture_rect(t, r, false, m)
	if label != "":
		_text(root, label, Vector2(r.position.x, _base(r.position.y, r.size.y, 12)), 12, Color("#fff3c4"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, font, 0.06, Color(0, 0, 0, 0.9))
	if enabled:
		_hit(r, id)


func _slot_rect(g0: Vector2, i: int) -> Rect2:
	return Rect2(g0.x + (i % _cols) * 46.0, g0.y + 2.0 + floor(i / float(_cols)) * 46.0 - scroll, 40, 40)


func _draw_grid(g0: Vector2) -> void:
	var clip_top := _grid.position.y
	var clip_bot := _grid.end.y
	for i in Loot.N:
		var r := _slot_rect(g0, i)
		if r.end.y < clip_top or r.position.y > clip_bot:
			continue
		# recorte vertical no topo e no fim da grade
		var vis := Rect2(r.position.x, maxf(r.position.y, clip_top), r.size.x, minf(r.end.y, clip_bot) - maxf(r.position.y, clip_top))
		if vis.size.y <= 0:
			continue
		var it = loot.bag[i]
		var drop_to: bool = _drag != null and _drag.get("tgt", -1) == i and i != _drag.i
		var bg: Texture2D = tex.slot_sel if (i == sel and not marking) else tex.slot
		_blit(bg, r, vis)
		if it != null:
			var ir := Rect2(r.position + Vector2(4, 4), Vector2(32, 32))
			var ivis := ir.intersection(vis)
			if ivis.size.y > 0:
				root.draw_rect(ivis, Color("#121f18"))
				var a := 0.25 if (_drag != null and _drag.i == i) else 1.0
				_blit(loot.icon(it.k), ir, ivis, Color(1, 1, 1, a))
			if it.q != "c":
				var cq: Color = Loot.COR[it.q]
				_ring(vis, r, cq, 1.0)
				_ring(vis, r.grow(2), Color(cq, 0.35 if it.q != "l" else 0.55), 2.0)
			if it.has("n") and r.end.y <= clip_bot + 1:
				quantos(r, int(it.n))
			mais(r, it, vis)
			if it.get("f", false) and r.position.y >= clip_top - 2:
				_text(root, "★", Vector2(r.end.x - 11, r.position.y + 9), 10 / TZ, Color("#ffcf5c"), HORIZONTAL_ALIGNMENT_LEFT, -1, null, 0.0, Color(0, 0, 0, 0.9))
			if marking and r.position.y >= clip_top - 1:
				root.draw_texture_rect(tex.mark_on if marks.has(i) else tex.mark, Rect2(r.position + Vector2(1, 1), Vector2(13, 13)), false)
			if marks.has(i):
				_ring(vis, r.grow(-1), Color(79 / 255.0, 214 / 255.0, 208 / 255.0, 0.67), 2.0)
		if drop_to:
			_ring(vis, r.grow(-1), Color("#ffcf5c") if it != null else Color("#fff3c4"), 2.0)


func _blit(t: Texture2D, r: Rect2, vis: Rect2, m := Color.WHITE) -> void:
	# desenha só a parte visível de r (recorte da grade que rola)
	var k := Vector2(t.get_width() / r.size.x, t.get_height() / r.size.y)
	var src := Rect2((vis.position - r.position) * k, vis.size * k)
	root.draw_texture_rect_region(t, vis, src, m)


func _ring(vis: Rect2, r: Rect2, c: Color, w: float) -> void:
	var rr := r.intersection(vis.grow(w + 2))
	if rr.size.y > 0:
		root.draw_rect(rr, c, false, w)


# ---------- texto da mochila ----------
func _set_info(bb: String) -> void:
	_info_rt.text = "[right]" + bb + "[/right]"


func _small(s: String) -> String:
	return "[font_size=%d][color=#c7973e]%s[/color][/font_size]" % [int(9.5 * TZ), s]


func _b(s: String, amb := false) -> String:
	return "[color=%s]%s[/color]" % ["#ffcf5c" if amb else "#fff3c4", s]


func _idle_info() -> void:
	var n := loot.count()
	if bag_tab != "itens":
		_set_info("Ferramentas")
	elif n > 0:
		_set_info("%d %s na mochila\n%s" % [n, "itens" if n > 1 else "item", _small("Segure e arraste um item para mudar de lugar")])
	else:
		_set_info("Mochila vazia")


func _show_info(i: int) -> void:
	var it = loot.bag[i]
	trash_arm = 0.0
	if it == null:
		_set_info("Espaço %d · vazio" % (i + 1))
		return
	if Loot.pocao(it):
		_set_info("[color=#%s]%s[/color] · %d\n%s" % [Loot.COR[it.q].to_html(false), Loot.item_name(it), int(it.get("n", 1)), _small(Loot.txt(it))])
		return
	var li := Loot.linha(it)
	_set_info("%s%s\n%s" % ["[color=#%s]%s[/color]" % [Loot.COR[it.q].to_html(false), Loot.item_name(it)], (" · " + li) if li != "" else "", _small(Loot.txt(it))])


func _mark_info() -> void:
	for i in marks.keys():
		if loot.bag[i] == null:
			marks.erase(i)
	var n := marks.size()
	var fav := 0
	for i in marks:
		if loot.bag[i].get("f", false):
			fav += 1
	if trash_arm > 0.0:
		_set_info("%s para descartar %d %s." % [_b("Toque de novo na lixeira"), n - fav, "itens" if n - fav > 1 else "item"])
		return
	if n > 0:
		var s := _b("%d %s" % [n, "itens selecionados" if n > 1 else "item selecionado"])
		if fav > 0:
			s += "\n" + _small(("%d itens com M ficam" % fav) if fav > 1 else "O item com M fica") + _small(" fora da lixeira")
		_set_info(s)
	else:
		_set_info("Toque nos itens para selecionar\n" + _small("Toque no X de novo para sair"))


func _set_marking(on: bool) -> void:
	marking = on
	marks.clear()
	trash_arm = 0.0
	sel = -1
	if on:
		_mark_info()
	else:
		_idle_info()


# ---------- ações da mochila ----------
func _bag_action(id: String) -> void:
	match id:
		"use":
			if sel >= 0 and loot.bag[sel] != null:
				var nm := Loot.item_name(loot.bag[sel])
				var lk: String = loot.bag[sel].k
				if Loot.Itens.L.has(lk) and Loot.efe != null and Loot.IT[lk].s in ["uso", "chave"]:
					if lk == "joi_po":
						lapida = true
						_set_info("[color=#ffcf5c]Pó de Diamante[/color]\n" + _small("Toque na peça comum que vai virar Ambarina"))
						return
					var av: String = Loot.efe.usa(lk)
					if av != "":
						_set_info(av)
					elif Loot.IT[lk].get("faz", "") in ["corda", "volta", "passe", "marco", "pisca", "fogo", "fogueira", "estrepe", "piquenique", "tesouro", "contrato", "rodada", "presente"]:
						close()                                  # o efeito acontece no mundo
					elif loot.bag[sel] == null:
						sel = -1
						_idle_info()
					else:
						_show_info(sel)
					return
				if Loot.pocao(loot.bag[sel]):
					var pk: String = loot.bag[sel].k
					var nao := Pocoes.current.nao(pk)
					if nao == "":
						Pocoes.current.bebe(pk)
						if loot.bag[sel] == null:
							_idle_info()
							sel = -1
						else:
							_show_info(sel)
					else:
						_set_info(nao)
					return
				var s := loot.equip(sel)
				if s != "":
					if loot.bag[sel] == null:
						_set_info(_b(nm) + " equipado.")
					else:
						_show_info(sel)
					_tone(520, 780, 0.08, 0.02)
		"fav":
			if marking:
				if marks.is_empty():
					return
				var all := true
				for i in marks:
					if not loot.bag[i].get("f", false):
						all = false
				for i in marks:
					loot.set_fav(i, not all)
				trash_arm = 0.0
				_mark_info()
			elif sel >= 0 and loot.bag[sel] != null:
				loot.set_fav(sel, not loot.bag[sel].get("f", false))
				_show_info(sel)
		"trash":
			if marking:
				if marks.is_empty():
					return
				if trash_arm > 0.0 and _clock - trash_arm < 2.5:
					var n := loot.discard(marks.keys())
					trash_arm = 0.0
					_mark_info()
					if n > 0:
						_set_info(_b("%d %s." % [n, "itens descartados" if n > 1 else "item descartado"]) + ("\n" + _small("Os itens com M continuam selecionados") if marks.size() > 0 else ""))
					return
				trash_arm = _clock
				_mark_info()
			elif sel >= 0 and loot.bag[sel] != null:
				if trash_arm > 0.0 and _clock - trash_arm < 2.5:
					var nm := Loot.item_name(loot.bag[sel])
					loot.bag[sel] = null
					loot.save()
					_set_info(nm + " descartado.")
					trash_arm = 0.0
					return
				trash_arm = _clock
				_set_info(_b("Toque de novo na lixeira") + " para descartar.")
		"select":
			_set_marking(not marking)
		"sort":
			marks.clear()
			trash_arm = 0.0
			sel = -1
			var n := loot.sort_bag()
			_sort_on = _clock
			_set_info((_b("Mochila organizada") + "\n" + _small("%d %s por tipo, Ambarino primeiro" % [n, "itens" if n > 1 else "item"])) if n > 0 else "Mochila vazia")
			_tone(440, 660, 0.08, 0.02)
		"tab_itens":
			bag_tab = "itens"
			sel = -1
			_set_marking(false)
		"tab_ferramentas":
			bag_tab = "ferramentas"
			sel = -1
			marking = false
			marks.clear()
			_set_info("Ferramentas")
		"tab_go":
			open_atr()


func _tone(a: float, b: float, d: float, v: float) -> void:
	if GameAudio.current:
		GameAudio.current.tone(a, b, d, v, "sine")


func _slot_at(p: Vector2) -> int:
	if not _grid.has_point(p):
		return -1
	var L := _bag_layout(root.size)
	var content_w := _cols * 46.0 - 6.0
	var gx: float = _grid.position.x + roundf((L.grid_w - content_w) / 2.0)
	var lx := p.x - gx
	var ly := p.y - _grid.position.y - 2.0 + scroll
	if lx < 0 or ly < 0:
		return -1
	var c := int(lx / 46.0)
	var r := int(ly / 46.0)
	if c >= _cols or fmod(lx, 46.0) > 40.0 or fmod(ly, 46.0) > 40.0:
		return -1
	var i := r * _cols + c
	return i if i < Loot.N else -1


var lapida := false                # Pó de Diamante: o próximo toque escolhe a peça
func _tap_slot(i: int) -> void:
	if lapida:
		lapida = false
		var av: String = Loot.efe.lapida(i)
		sel = i if av == "" else -1
		_set_info(av if av != "" else "%s\n%s" % ["[color=#ffcf5c]%s[/color]" % Loot.item_name(loot.bag[i]), _small("Brilhou! Agora é Ambarina.")])
		return
	if marking:
		if loot.bag[i] == null:
			return
		if marks.has(i):
			marks.erase(i)
		else:
			marks[i] = true
		trash_arm = 0.0
		_mark_info()
		return
	sel = i
	_show_info(i)


func _start_drag(i: int, pos: Vector2) -> void:
	if loot.bag[i] == null:
		return
	_drag = {"i": i, "pos": pos, "tgt": -1, "hot": ""}
	trash_arm = 0.0
	if not marking:
		sel = i
		_show_info(i)
	Input.vibrate_handheld(12)


func _drag_move(pos: Vector2) -> void:
	_drag.pos = pos
	var g: Vector2 = pos + Vector2(0, -30)
	var ok := func(h: String) -> bool: return h in ["use", "fav", "trash"] and not (h == "use" and marking)
	# o dedo (ou o item) em cima de Usar, M ou lixeira vale mais que o espaço da grade logo acima:
	# assim soltar na lixeira não move o item para um espaço
	var hf := _hit_at(pos)
	var hg := _hit_at(g)
	if ok.call(hg):
		_drag.hot = hg
	elif ok.call(hf):
		_drag.hot = hf
	else:
		_drag.hot = ""
	_drag.tgt = -1 if _drag.hot != "" else _slot_at(g)


func _drag_scroll(dt: float) -> void:
	if _drag.hot != "" or _drag.pos.y > _grid.end.y:
		return   # em cima dos botões a grade não rola
	var g: Vector2 = _drag.pos + Vector2(0, -30)
	var r := _grid
	var E := 26.0
	var v := 0.0
	if g.x > r.position.x - 20 and g.x < r.end.x + 20:
		if g.y < r.position.y + E and g.y > r.position.y - 50:
			v = -(r.position.y + E - g.y) / 4.0
		elif g.y > r.end.y - E and g.y < r.end.y + 50:
			v = (g.y - (r.end.y - E)) / 4.0
	if v != 0.0:
		scroll = clampf(scroll + clampf(v, -12, 12) * dt * 60.0, 0.0, _scroll_max)
		_drag_move(_drag.pos)


func _drag_end(ok: bool) -> void:
	var d = _drag
	_drag = null
	if not ok or d == null:
		return
	var j: int = d.tgt
	if j >= 0 and j != d.i:
		if loot.move(d.i, j):
			var a := marks.has(d.i)
			var b := marks.has(j)
			marks.erase(d.i)
			marks.erase(j)
			if a:
				marks[j] = true
			if b:
				marks[d.i] = true
			if marking:
				_mark_info()
			else:
				sel = j
				_show_info(j)
			_tone(520, 700, 0.06, 0.02)
	elif d.hot != "" and loot.bag[d.i] != null:
		if marking:
			marks[d.i] = true
			_mark_info()
		else:
			sel = d.i
		_bag_action(d.hot)


# ==================== ATRIBUTOS ====================
const ATR_HEAD := 23.0 * TZ * 0.86


func _draw_atr(vs: Vector2) -> void:
	var W := minf(790.0, vs.x - 20.0)
	var H := minf(vs.y - 16.0, 23.0 + 4.0 + 360.0 + 2.0 + 19.0)
	var P := Vector2(roundf((vs.x - W) / 2.0), roundf((vs.y - H) / 2.0))
	var pr := Rect2(P, Vector2(W, H))
	_hit(pr, "panel")
	_panel(pr, "ATRIBUTOS", 14 * TZ, Color("#ffe08a"), 23.0, 0.2, true)
	var x0 := P.x + 25.0
	var cw := W - 50.0
	var y := P.y + 23.0 + 4.0
	var gold := Color("#c7973e")
	var white := Color("#fffbe1")
	# ---- cabeçalho: nome, classe, nível, experiência; vida e mana à direita ----
	var hh := 9.0 * TZ + 14.0 * TZ
	var hx := x0 + 4.0
	var st: Dictionary = levels.state() if levels else {"lv": 1, "xp": 0, "need": 50}
	for kv in [["NOME", "Jin"], ["CLASSE", "Herdeiro Feral"], ["NÍVEL", str(st.lv) + (" +%d" % st.extra if int(st.get("extra", 0)) > 0 else "")]]:
		var kw := _tw(kv[0], 7.5, font, 0.14)
		var vw := _tw(kv[1], 12)
		_text(root, kv[0], Vector2(hx, y + 7.5 * TZ), 7.5, gold, HORIZONTAL_ALIGNMENT_LEFT, -1, font, 0.14)
		_text(root, kv[1], Vector2(hx, y + 9.0 * TZ + 12.0 * TZ), 12, white)
		hx += maxf(kw, vw) + 14.0
	_text(root, "EXPERIÊNCIA", Vector2(hx, y + 7.5 * TZ), 7.5, gold, HORIZONTAL_ALIGNMENT_LEFT, -1, font, 0.14)
	_bar(Rect2(hx, y + 9.0 * TZ + 2.0, 96, 11 * 1.15), float(st.xp), float(st.need), "xp")
	var bx := x0 + cw - 4.0
	var vv: Dictionary = vitals.v if vitals else {"hp": 100, "mp": 100}
	var vm: Dictionary = vitals.mx if vitals else {"hp": 100, "mp": 100}
	for b in [["Mana", "mp"], ["Vida", "hp"]]:
		bx -= 96.0
		var br := Rect2(bx, y + (hh - 11 * 1.15) / 2.0, 96, 11 * 1.15)
		_bar(br, float(vv[b[1]]), float(vm[b[1]]), b[1])
		var lw := _tw(b[0], 10.5)
		bx -= 5.0 + lw
		_text(root, b[0], Vector2(bx, _base(br.position.y, br.size.y, 10.5)), 10.5, Color("#f1d58b"))
		bx -= 12.0
	y += hh + 5.0
	root.draw_line(Vector2(x0, y), Vector2(x0 + cw, y), Color(199 / 255.0, 151 / 255.0, 62 / 255.0, 0.33), 1.0)
	y += 1.0 + 5.0
	# ---- coluna do equipamento ----
	var tabs := [["equip", "Equipado"], ["visual", "Visual"], ["skills", "Habilidades"]]
	var tx := x0
	var tab_h := 20.0 * 1.15
	var col_w := 0.0
	for t in tabs:
		col_w += _tw(t[1], 11) + 20.0 + 2.0
	col_w += 6.0
	col_w = maxf(col_w, 214.0)
	for t in tabs:
		var w := _tw(t[1], 11) + 20.0 + 2.0
		var r := Rect2(tx, y, w, tab_h)
		var on: bool = atr_tab == t[0]
		_vgrad(root, r, [[0, Color("#8a5a2a")], [1, Color("#5a3618")]] if on else [[0, Color("#3a2414")], [1, Color("#241408")]])
		root.draw_rect(r, Color("#281810"), false, 1.0)
		if on:
			root.draw_line(r.position + Vector2(1, 1.5), Vector2(r.end.x - 1, r.position.y + 1.5), gold, 1.0)
		_text(root, t[1], Vector2(r.position.x, _base(r.position.y, r.size.y, 11)), 11, Color("#fff3c4") if on else gold, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		_hit(r, "atab_" + t[0])
		tx += w + 3.0
	root.draw_line(Vector2(x0, y + tab_h), Vector2(x0 + col_w, y + tab_h), Color("#604020"), 1.0)
	var ey := y + tab_h + 5.0
	var info_y := ey
	if atr_tab != "skills":
		info_y = _draw_eq(x0, ey, col_w)
	var ih := _draw_atr_info(x0, info_y, col_w)
	if atr_tab == "skills":
		_draw_skills(x0, info_y + ih + 5.0, col_w, P.y + H - 21.0)
	var sep_x := x0 + col_w + 8.0
	root.draw_line(Vector2(sep_x, y), Vector2(sep_x, P.y + H - 22.0), Color(199 / 255.0, 151 / 255.0, 62 / 255.0, 0.25), 1.0)
	# ---- atributos básicos, derivados, hexágono e pontos ----
	var sx := sep_x + 9.0
	_draw_stats(sx, y, x0 + cw - sx, P.y + H - 21.0 - y)


func _bar(r: Rect2, v: float, mx: float, kind: String) -> void:
	root.draw_rect(r.grow(1), Color("#784820"))
	root.draw_rect(r, Color("#281810"))
	var ir := r.grow(-1)
	root.draw_rect(ir, Color("#120a06"))
	var p := clampf(v / maxf(1.0, mx), 0.0, 1.0)
	var fr := Rect2(ir.position, Vector2(ir.size.x * p, ir.size.y))
	var g: Array = {"xp": [Color("#fff3c4"), Color("#ffcf5c"), Color("#a8701e")], "hp": [Color("#ffb08a"), Color("#ff5241"), Color("#c51710")], "mp": [Color("#c0eefd"), Color("#56d9ff"), Color("#0c5eb0")]}[kind]
	if fr.size.x > 0.5:
		_vgrad(root, fr, [[0, g[0]], [0.45, g[1]], [1, g[2]]])
	var s := "%d/%d" % [int(floor(v)), int(mx)]
	_text(root, s, Vector2(r.position.x, _base(r.position.y, r.size.y, 8)), 8, white_c(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, font, 0.0, Color(0, 0, 0, 1))


func white_c() -> Color:
	return Color("#fffbe1")


const VISUAIS := [["tudo", "Mostrar tudo"], ["cachecol", "Cachecol"], ["ombreira", "Ombreira"], ["luvas", "Luvas"], ["botas", "Botas"], ["colar", "Colar"], ["cristais", "Cristais"], ["ouro", "Aura do Leão"]]


func _draw_eq(x0: float, y: float, col_w: float) -> float:
	var lado := 24.0
	var lbl_h := 8.4 * TZ
	var blk := lado + lbl_h
	var lw := 0.0
	for e in EQ_L + EQ_R:
		lw = maxf(lw, _tw(e[1], 8))
	lw = maxf(32.0, lw)
	var niche_h := 184.0
	var niche_w := niche_h * 300.0 / 637.0
	var row_h := maxf(niche_h, 6 * blk + 5 * 1.0)
	var total_w := lw + 6.0 + niche_w + 6.0 + lw
	var ex := x0 + (col_w - total_w) / 2.0
	var visual := atr_tab == "visual"
	# nicho com o Jin parado (folha do parado de frente, 12 quadros/s)
	var nr := Rect2(ex + lw + 6.0, y + (row_h - niche_h) / 2.0, niche_w, niche_h)
	root.draw_texture_rect(tex.niche, nr, false)
	_hit(nr, "retrato")
	if _jin_tex:
		var cv := Rect2(nr.position.x + nr.size.x * 0.14, nr.position.y + nr.size.y * 0.2, nr.size.x * 0.72, nr.size.y * 0.62)
		var vf := int(floor(_clock * 12.0)) % 120
		var sz := cv.size.y * 1.02
		var s := sz / 256.0
		var dst := Rect2(roundf(cv.position.x + (cv.size.x - sz) / 2.0), roundf(cv.end.y - 2.0 - 246.0 * s), roundf(sz), roundf(sz))
		root.draw_texture_rect(_retrato(vf), dst, false)
		if player and player.roupa:
			player.roupa.luz_em(root, "idle_4", vf, dst.position, s)
	if not visual:
		for side in 2:
			var list: Array = EQ_L if side == 0 else EQ_R
			var cx := ex + lw / 2.0 if side == 0 else ex + lw + 6.0 + niche_w + 6.0 + lw / 2.0
			var ch := list.size() * blk + (list.size() - 1) * 1.0
			var cy := y + (row_h - ch) / 2.0
			for e in list:
				var r := Rect2(cx - lado / 2.0, cy, lado, lado)
				_eq_slot(r, e[0])
				_text(root, e[1], Vector2(cx - 40.0, cy + lado + 7.0 * TZ), 7, Color("#c7973e"), HORIZONTAL_ALIGNMENT_CENTER, 80)
				cy += blk + 1.0
	else:
		var tudo: bool = Loot.mostra("tudo")
		for side in 2:
			var ls: Array = VISUAIS.slice(0, 4) if side == 0 else VISUAIS.slice(4, 8)
			for i in ls.size():
				var k: String = ls[i][0]
				var on: bool = Loot.mostra(k) and (tudo or k == "tudo")
				var vw := minf(74.0, (col_w - niche_w - 8.0) / 2.0)
				var q := Rect2(nr.position.x - 4.0 - vw if side == 0 else nr.end.x + 4.0, y + 4.0 + i * (row_h - 4.0) / 4.0, vw, (row_h - 4.0) / 4.0 - 6.0)
				var cz := Color(1, 1, 1, 1.0 if (tudo or k == "tudo") else 0.45)
				_text(root, ls[i][1], Vector2(q.position.x, q.position.y + 8.5 * TZ), 8.5, Color("#f1d58b") * cz, HORIZONTAL_ALIGNMENT_CENTER, vw)
				var ch := Rect2(q.position.x + (vw - 38.0) / 2.0, q.position.y + 14.0, 38, 18)      # a chave: verde ligada, marrom desligada
				var sb := StyleBoxFlat.new()
				sb.set_corner_radius_all(9)
				sb.set_border_width_all(1)
				sb.border_color = Color("#c7973e") * cz
				sb.bg_color = (Color("#2f7a5c") if on else Color("#2a1a10")) * cz
				root.draw_style_box(sb, ch)
				root.draw_circle(Vector2(ch.end.x - 9.0 if on else ch.position.x + 9.0, ch.get_center().y), 6.5, (Color("#fff3c4") if on else Color("#8a765a")) * cz, true, -1.0, true)
				_hit(q.grow(3), "ver_" + k)
		_text(root, "Só muda a aparência: os bônus continuam", Vector2(x0, y + row_h + 3.0), 8.5, Color("#9fd8cf"), HORIZONTAL_ALIGNMENT_CENTER, col_w)
	return y + row_h + 5.0


func _eq_slot(r: Rect2, s: String) -> void:
	var it = loot.eq.get(s)
	if eq_sel == s:
		root.draw_rect(r.grow(5), Color(1, 207 / 255.0, 92 / 255.0, 0.25))
		root.draw_rect(r.grow(2), Color("#f1d58b"))
	elif it != null and it.q != "c":
		root.draw_rect(r.grow(4), Color(Loot.COR[it.q], 0.3))
		root.draw_rect(r.grow(1), Loot.COR[it.q])
	root.draw_texture_rect(tex["eq_" + s], r, false)
	if it != null:
		var ir := r.grow(-4)
		root.draw_rect(ir, Color("#121f18"))
		root.draw_texture_rect(loot.icon(it.k), ir, false)
		mais(r, it, r)
	_hit(r.grow(3), "eq_" + s)


func _draw_atr_info(x0: float, y: float, col_w: float) -> float:
	# devolve a altura usada (o texto quebra em até 236 px, como .atr-info)
	var w := minf(236.0 * 1.12, col_w)
	var lh := 12.0 * TZ * 0.95
	var one := func(s: String, c: Color) -> float:
		var sz := font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, int(10 * TZ), 3)
		root.draw_multiline_string(font, Vector2(x0, y + 10 * TZ), s, HORIZONTAL_ALIGNMENT_LEFT, w, int(10 * TZ), 3, c)
		return maxf(24.0, sz.y)
	if atr_tab == "skills":                            # o teto das habilidades sobe com o nível do Jin
		var tt := Levels.teto_hab(levels.lv)
		return one.call("No nível %d do Jin, as habilidades vão até %d" % [tt * 3, tt + 10] if tt * 3 < Levels.MAXLV else "As habilidades já vão até o nível 40!", Color("#7fe6da"))
	if eq_sel == "":
		if loot.ressonancia():
			return one.call("Ressonância do Leão: +%d em todos os atributos" % Loot.RESSOA_BONUS, Loot.COR.l)
		if loot.lendarias() > 0:
			return one.call("Lendárias: %d de %d para a Ressonância do Leão" % [loot.lendarias(), Loot.RESSOA], white_c())
		return one.call("Toque num espaço para ver o item", white_c())
	if eq_sel == "_msg":
		return one.call(_eq_msg, Color("#fff3c4"))
	var it = loot.eq.get(eq_sel)
	var lbl := "Anel"
	for e in EQ_L + EQ_R:
		if e[0] == eq_sel:
			lbl = e[1]
	if it == null:
		return one.call(lbl + " · vazio", Color("#fff3c4"))
	var nm := Loot.item_name(it)
	var line := " · " + Loot.linha(it)
	var bx := x0
	var by := y + 10 * TZ
	_text(root, nm, Vector2(bx, by), 10, Loot.COR[it.q])
	bx += _tw(nm, 10)
	_text(root, line, Vector2(bx, by), 10, white_c())
	bx += _tw(line, 10) + 6.0
	var bw := _tw("Retirar", 10) + 12.0
	var bh := 15.0 * 1.1
	if bx + bw > x0 + w:
		bx = x0
		by += lh
	var rb := Rect2(bx, by - 10 * TZ + 1.0, bw, bh)
	_vgrad(root, rb, [[0, Color("#c7973e")], [1, Color("#784820")]])
	root.draw_rect(rb, Color("#281810"), false, 1.0)
	_text(root, "Retirar", Vector2(rb.position.x, _base(rb.position.y, rb.size.y, 10)), 10, Color("#1a0e06"), HORIZONTAL_ALIGNMENT_CENTER, rb.size.x)
	_hit(rb.grow(3), "unequip")
	var dy := maxf(rb.end.y, by) + 0.5
	var sz := font.get_multiline_string_size(Loot.txt(it), HORIZONTAL_ALIGNMENT_LEFT, w, int(9 * TZ), 3)
	root.draw_multiline_string(font, Vector2(x0, dy + 9.0 * TZ * 0.9), Loot.txt(it), HORIZONTAL_ALIGNMENT_LEFT, w, int(9 * TZ), 3, Color("#c7973e"))
	return dy + sz.y - y


var _eq_msg := ""


const GRAU_COR := [Color("#d08a4a"), Color("#cfd8e4"), Color("#ffd257"), Color("#ff9a3c")]      # até 10, 20, 30 e 40
var _sk_ic := {}


func _draw_skills(x0: float, y: float, col_w: float, bottom: float) -> void:
	var w := 214.0 * 1.12
	var pr := Rect2(x0, y, w, 20.0 * 1.15)
	_box(pr)
	var pts := int(levels.skl.pts) if levels else 0
	_two(pr, "Pontos de Habilidade: ", str(pts), 11)
	_botao_arvore(Rect2(x0, pr.end.y + 4.0, w, 21.0 * 1.15))
	var ry := pr.end.y + 4.0 + 21.0 * 1.15 + 3.0
	var hint_h := 2.0 * 9.0 * TZ + 6.0
	var nat := 3.0 + 11.0 * TZ + 2.0 + 12.0 * TZ * 0.95 + 3.0 + 1.0
	var fit := (bottom - ry) / 5.0
	var show_hint := fit * 5.0 >= nat * 5.0 + hint_h
	var sq := clampf(fit / nat, 0.8, 1.0)
	for k in Levels.SK:
		var L := levels.skill_lv(k) if levels else 1
		var dm := roundi((levels.dmg_mul(k) - 1.0) * 100.0) if levels else 0
		var cm := roundi((1.0 - levels.cd_mul(k)) * 100.0) if levels else 0
		var h1 := (11.0 * TZ + 2.0) * sq
		var h2 := 12.0 * TZ * 0.95 * sq
		var mx := Levels.teto_hab(levels.lv) if levels else 10
		var cor: Color = GRAU_COR[clampi((L - 1) / 10, 0, 3)]
		var tx := x0 + 33.0
		if not _sk_ic.has(k):
			_sk_ic[k] = load("res://assets/hud/sk_%s.png" % k)
		var ih := minf(29.0, 3.0 + h1 + h2)
		root.draw_texture_rect(_sk_ic[k], Rect2(x0, ry + (6.0 + h1 + h2 - ih) / 2.0, ih, ih), false)
		_text(root, SK_NM[k], Vector2(tx, ry + 3.0 + 11.0 * TZ * 0.95), 11, white_c())
		_text(root, "Nv %d/%d" % [L, mx], Vector2(x0, ry + 3.0 + 11.0 * TZ * 0.95), 10, cor, HORIZONTAL_ALIGNMENT_RIGHT, w - 19.0 - 6.0)
		_text(root, "dano +%d%% · recarga %d%% menor" % [dm, cm], Vector2(tx, ry + 3.0 + h1 + 9.5 * TZ * 0.9), 9.5, Color("#9fd8cf"))
		var rh := 3.0 + h1 + h2 + 3.0
		var can := pts > 0 and L < mx
		_plus(Rect2(x0 + w - 19.0, ry + (rh - 19.0) / 2.0, 19, 19), "+", can, "skl_" + k)
		ry += rh
		root.draw_line(Vector2(x0, ry), Vector2(x0 + w, ry), Color(199 / 255.0, 151 / 255.0, 62 / 255.0, 0.2), 1.0)
		ry += 1.0
	if show_hint:
		root.draw_multiline_string(font, Vector2(x0, ry + 5.0 + 9.0 * TZ), "Cada nível: dano +15% e recarga menor. A cada 30 níveis do Jin, mais 10.", HORIZONTAL_ALIGNMENT_LEFT, w, int(9 * TZ), 2, Color("#c7973e"))


func _botao_arvore(r: Rect2) -> void:                  # as duas árvores, lado a lado
	var n: int = Passivas.current.pontos() if Passivas.current else 0
	var E = load("res://scripts/elemental.gd")
	var m := (r.size.x - 4.0) / 2.0
	for k in 2:
		var q := Rect2(r.position.x + k * (m + 4.0), r.position.y, m, r.size.y)
		var on: bool = k == 0 or E.aberta()
		_vgrad(root, q, [[0, Color("#2f6a58")], [1, Color("#173a30")]] if k == 0 else ([[0, Color("#7a4a86")], [0.5, Color("#3a4a86")], [1, Color("#1c3a56")]] if on else [[0, Color("#3a3a38")], [1, Color("#242422")]]))
		root.draw_rect(q, Color("#c7973e") if on else Color("#6a5a3c"), false, 1.0)
		var tx := ("Passivas" + (" · %d" % n if n else "")) if k == 0 else ("Elemental" if on else "Elemental · faltam %d" % E.faltam())
		_text(root, tx, Vector2(q.position.x, _base(q.position.y, q.size.y, 10)), 10 if on else 8.5, Color("#fff3c4") if on else Color("#a89878"), HORIZONTAL_ALIGNMENT_CENTER, q.size.x)
		_hit(q.grow(2), ["arvore", "elemental"][k])


func _box(r: Rect2) -> void:
	root.draw_rect(r, Color("#604020"))
	root.draw_rect(r.grow(-1), Color("#281810"))
	root.draw_rect(r.grow(-2), Color("#1d140c"))


func _two(r: Rect2, a: String, b: String, size: float) -> void:
	var wa := _tw(a, size)
	var wb := _tw(b, size)
	var x := r.position.x + (r.size.x - wa - wb) / 2.0
	var by := _base(r.position.y, r.size.y, size)
	_text(root, a, Vector2(x, by), size, Color("#f1d58b"))
	_text(root, b, Vector2(x + wa, by), size, white_c())


func _plus(r: Rect2, s: String, enabled: bool, id: String) -> void:
	root.draw_rect(r, Color("#281810"))
	var ir := r.grow(-1)
	if enabled:
		_vgrad(root, ir, [[0, Color("#f1d58b")], [0.4, Color("#c7973e")], [1, Color("#784820")]])
		root.draw_line(ir.position + Vector2(0, 0.5), Vector2(ir.end.x, ir.position.y + 0.5), Color("#fff3c4"), 1.0)
	else:
		_vgrad(root, ir, [[0, Color("#5a4a3a")], [1, Color("#3a2e24")]])
	_text(root, s, Vector2(r.position.x, _base(r.position.y, r.size.y, 14 / TZ, bold) - 1.0), 14 / TZ, Color("#281810") if enabled else Color("#20160e"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, bold)
	if enabled:
		_hit(r.grow(4), id)


func _draw_stats(x: float, y: float, w: float, h: float) -> void:
	var gold := Color("#f1d58b")
	var B: Dictionary = levels.bonus() if levels else {}
	var base: Dictionary = levels.atr.base if levels else {}
	var pts := int(levels.atr.pts) if levels else 0
	var row_h := 25.0 * 1.12
	# coluna 1: atributos básicos
	var c1w := 21.0 + 5.0 + 34.0 + 5.0 + 19.0 + 5.0 + 46.0 + 5.0 + 19.0
	var sec_h := 11.0 * TZ + 6.0
	_text(root, "Atributos básicos", Vector2(x, y + 11.0 * TZ * 0.95), 11, gold)
	root.draw_line(Vector2(x, y + sec_h - 2.0), Vector2(x + c1w, y + sec_h - 2.0), Color(199 / 255.0, 151 / 255.0, 62 / 255.0, 0.4), 1.0)
	var ry := y + sec_h + 1.0
	for k in ATR_K:
		var cy := ry + row_h / 2.0
		var rr := Rect2(x, cy - 10.5, 21, 21)
		root.draw_rect(rr, Color("#281810"))
		root.draw_rect(rr.grow(-1), Color("#784820"))
		root.draw_rect(rr.grow(-2), Color("#14241b"))
		var rt: Texture2D = tex["rune_" + k]
		var rh := 13.0
		var rw := rh * rt.get_width() / rt.get_height()
		root.draw_texture_rect(rt, Rect2(rr.get_center() - Vector2(rw, rh) / 2.0, Vector2(rw, rh)), false)
		var xx := x + 21.0 + 5.0
		_text(root, k, Vector2(xx, _base(cy - 8, 16, 11)), 11, white_c(), HORIZONTAL_ALIGNMENT_LEFT, -1, font, 0.04)
		xx += 34.0 + 5.0
		_plus(Rect2(xx, cy - 9.5, 19, 19), "−", int(base.get(k, 5)) > 5, "minus_" + k)
		xx += 19.0 + 5.0
		var vr := Rect2(xx, cy - 9.5, 46, 19)
		root.draw_rect(vr, Color("#604020"))
		root.draw_rect(vr.grow(-1), Color("#281810"))
		root.draw_rect(vr.grow(-2), Color("#0d160f"))
		var vs := str(int(base.get(k, 5)))
		var bs := ("+%d" % int(B.get(k, 0))) if int(B.get(k, 0)) > 0 else ""
		var tw := _tw(vs, 11) + (_tw(bs, 9.5) + 1.0 if bs != "" else 0.0)
		var tx := vr.position.x + (vr.size.x - tw) / 2.0
		_text(root, vs, Vector2(tx, _base(vr.position.y, vr.size.y, 11)), 11, white_c())
		if bs != "":
			_text(root, bs, Vector2(tx + _tw(vs, 11) + 1.0, _base(vr.position.y, vr.size.y, 11) + 1.0), 9.5, Color("#7fe6da"))
		xx += 46.0 + 5.0
		_plus(Rect2(xx, cy - 9.5, 19, 19), "+", pts > 0, "plus_" + k)
		ry += row_h
	# coluna 2: derivados
	var x2 := x + c1w + 12.0
	var der: Array = levels.derived() if levels else []
	var nw := 0.0
	for d in der:
		nw = maxf(nw, _tw(d[0], 10.5))
	var c2w := nw + 10.0 + 30.0 * 1.1
	_text(root, "Atributos derivados", Vector2(x2, y + 11.0 * TZ * 0.95), 11, gold)
	c2w = maxf(c2w, _tw("Atributos derivados", 11))
	root.draw_line(Vector2(x2, y + sec_h - 2.0), Vector2(x2 + c2w, y + sec_h - 2.0), Color(199 / 255.0, 151 / 255.0, 62 / 255.0, 0.4), 1.0)
	var dy := y + sec_h + 4.0
	var dl := 13.0 * TZ * 0.98 + 5.0
	for d in der:
		_text(root, d[0], Vector2(x2, dy + 10.5 * TZ * 0.95), 10.5, Color("#c7973e"))
		_text(root, d[1], Vector2(x2, dy + 10.5 * TZ * 0.95), 10.5, white_c(), HORIZONTAL_ALIGNMENT_RIGHT, c2w)
		dy += dl
	# pontos de atributo (abaixo das duas colunas)
	var py := maxf(ry, dy) + 4.0
	var pr := Rect2(x, py, x2 + c2w - x, 20.0 * 1.15)
	_box(pr)
	_two(pr, "Pontos de Atributo: ", str(pts), 11)
	# coluna 3: hexágono
	var x3 := x2 + c2w + 12.0
	var rw := x + w - x3
	if rw > 60.0:
		_radar(Rect2(x3, y, rw, minf(h, maxf(210.0, pr.end.y - y))))


func _radar(r: Rect2) -> void:
	var T: Dictionary = levels.totals() if levels else {}
	var LH := 11.0 * TZ
	var GAP := 2.0
	var lw := []
	for k in ATR_K:
		lw.append(_tw(k, 10, bold))
	var W := r.size.x
	var H := r.size.y
	var lab := func(hw: float) -> Array:
		var hh := hw * HEX.h / HEX.w
		var x0 := (W - hw) / 2.0
		var y0 := (H - hh) / 2.0
		var cx := x0 + float(HEX.c[0]) * hw
		var cy := y0 + float(HEX.c[1]) * hh
		var md := hh * 0.073
		var out := []
		for i in 6:
			var v: Array = HEX.v[i]
			var vx := x0 + float(v[0]) * hw
			var vy := y0 + float(v[1]) * hh
			var d := Vector2(vx - cx, vy - cy)
			var u := d.normalized() if d.length() > 0 else Vector2.ZERO
			var rr := md * 1.5 + GAP
			var p := Vector2(vx + u.x * (rr + float(lw[i]) / 2.0), vy + u.y * (rr + LH / 2.0))
			out.append(p)
		return out
	var fits := func(hw: float) -> bool:
		var L: Array = lab.call(hw)
		for i in 6:
			var p: Vector2 = L[i]
			if p.x - float(lw[i]) / 2.0 < 1 or p.x + float(lw[i]) / 2.0 > W - 1 or p.y - LH / 2.0 < 1 or p.y + LH / 2.0 > H - 1:
				return false
		return true
	var hw := minf(W, H * HEX.w / HEX.h)
	while hw > 40.0 and not fits.call(hw):
		hw -= 1.0
	var hh := hw * HEX.h / HEX.w
	var x0 := r.position.x + (W - hw) / 2.0
	var y0 := r.position.y + (H - hh) / 2.0
	root.draw_texture_rect(tex.hex, Rect2(x0, y0, hw, hh), false)
	var C := Vector2(x0 + float(HEX.c[0]) * hw, y0 + float(HEX.c[1]) * hh)
	var mx := 10.0
	for k in ATR_K:
		mx = maxf(mx, float(T.get(k, 5)))
	mx = maxf(10.0, ceilf(mx / 5.0) * 5.0)
	var pts := PackedVector2Array()
	for i in 6:
		var v: Array = HEX.v[i]
		var V := Vector2(x0 + float(v[0]) * hw, y0 + float(v[1]) * hh)
		var f := 0.78 * minf(1.0, float(T.get(ATR_K[i], 5)) / mx)
		pts.append(C + (V - C) * f)
	root.draw_colored_polygon(pts, Color(96 / 255.0, 222 / 255.0, 210 / 255.0, 0.42))
	var ln := pts.duplicate()
	ln.append(pts[0])
	root.draw_polyline(ln, Color("#9ff5ec"), 1.2, true)
	var md := hh * 0.073
	var L: Array = lab.call(hw)
	for i in 6:
		var v: Array = HEX.v[i]
		var V := Vector2(x0 + float(v[0]) * hw, y0 + float(v[1]) * hh)
		var rt: Texture2D = tex["rune_" + ATR_K[i]]
		var rh := md * 1.15
		var rw := rh * rt.get_width() / rt.get_height()
		root.draw_texture_rect(rt, Rect2(V - Vector2(rw, rh) / 2.0, Vector2(rw, rh)), false)
		var p: Vector2 = L[i] + r.position
		_text(root, ATR_K[i], Vector2(p.x - float(lw[i]) / 2.0, _base(p.y - LH / 2.0, LH, 10, bold)), 10, Color("#f1d58b"), HORIZONTAL_ALIGNMENT_LEFT, -1, bold)


func _atr_action(id: String) -> void:
	if id == "arvore":
		abre_arvore()
		return
	if id == "elemental":
		abre_elemental()
		return
	if id.begins_with("ver_"):                          # aba Visual: mostra ou esconde a peça no corpo do Jin
		Loot.troca_visual(id.substr(4))
		_tone(620, 880 if Loot.mostra(id.substr(4)) else 440, 0.08, 0.03)
		return
	if id.begins_with("atab_"):
		atr_tab = id.substr(5)
		return
	if id.begins_with("plus_"):
		levels.atr_add(id.substr(5), 1)
	elif id.begins_with("minus_"):
		levels.atr_add(id.substr(6), -1)
	elif id.begins_with("skl_"):
		levels.skill_up(id.substr(4))
	elif id.begins_with("eq_"):
		eq_sel = id.substr(3)
	elif id == "unequip":
		var it = loot.eq.get(eq_sel)
		if it != null:
			if loot.unequip(eq_sel):
				_eq_msg = Loot.item_name(it) + " voltou para a mochila."
			else:
				_eq_msg = "Mochila cheia: não há espaço para retirar."
			eq_sel = "_msg"


# ---------- toque ----------
func _input_root(e: InputEvent) -> void:
	if mode == "":
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		root.accept_event()
		var p: Vector2 = e.position
		if e.pressed:
			var id := _hit_at(p)
			var i := _slot_at(p) if (mode == "bag" and id == "grid") else -1
			_press = {"id": id, "pos": p, "t": _clock, "i": i if (i >= 0 and loot.bag[i] != null) else -1, "slot": i, "sc": scroll, "moved": false}
			if id == "track":
				_scroll_drag = {"y": p.y, "s": scroll}
				_scroll_to_track(p)
		else:
			if _drag != null:
				_drag_move(p)
				_drag_end(true)
				_press = null
				return
			_scroll_drag = null
			if _press == null:
				return
			var pr: Dictionary = _press
			_press = null
			if pr.moved:
				return
			var id := _hit_at(p)
			if id != pr.id:
				return
			_click(id, pr.get("slot", -1))
	elif e is InputEventMouseMotion:
		root.accept_event()
		var p: Vector2 = e.position
		if _drag != null:
			_drag_move(p)
			return
		if _scroll_drag != null:
			_scroll_to_track(p)
			return
		if _press != null:
			var pr: Dictionary = _press
			var d := p.distance_to(pr.pos)
			var lj = loja if mode == "loja" else (juke if mode == "juke" else (banco if mode == "banco" else (obra if mode == "obra" else null)))
			if lj != null and (pr.id == "grid" or pr.id.begins_with("v_") or pr.id.begins_with("s_")) and (d > SLOP or pr.moved):
				if not pr.moved:
					pr.sc = lj.rola
					pr.pos = p
				pr.moved = true
				lj.rola = clampf(float(pr.sc) - (p.y - pr.pos.y), 0.0, lj.rola_max)
			elif pr.id == "grid" and d > SLOP:
				pr.moved = true
				pr.i = -1
				scroll = clampf(float(pr.sc) - (p.y - pr.pos.y), 0.0, _scroll_max)
			elif d > SLOP:
				pr.moved = true


func _scroll_to_track(p: Vector2) -> void:
	var f := clampf((p.y - _grid.position.y) / _grid.size.y, 0.0, 1.0)
	scroll = f * _scroll_max


func _click(id: String, slot: int) -> void:
	if id == "" :
		close()       # fora do painel fecha
		return
	if id == "close":
		if mode == "bag" and marking:
			_set_marking(false)
			return
		close()
		return
	if id == "panel":
		return
	if mode == "bag":
		if id == "grid":
			if slot >= 0:
				_tap_slot(slot)
			return
		_bag_action(id)
	elif mode == "atr":
		_atr_action(id)
	elif mode == "loja":
		loja.clica(id)
	elif mode == "juke":
		juke.clica(id)
	elif mode == "banco":
		banco.clica(id)
	elif mode == "mercado":
		mercado.clica(id)
	elif mode == "albi":
		albi_ui.clica(id)
	elif mode == "obra":
		obra.clica(id)


# o Jin do nicho, montado à parte com o mesmo material do jogo (botas, conjunto da mesma cor)
var _rv: SubViewport
var _rj: Sprite2D
var _rr: Roupa
func _retrato(vf: int) -> Texture2D:
	if _rv == null:
		_rv = SubViewport.new()
		_rv.size = Vector2i(256, 256)
		_rv.transparent_bg = true
		_rv.disable_3d = true
		_rj = Sprite2D.new()
		_rj.centered = false
		_rj.texture = _jin_tex
		_rj.hframes = 12
		_rj.vframes = 10
		_rj.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/jin_shade.gdshader")
		_rj.material = m
		_rr = Roupa.new()
		_rr.jin = _rj
		_rr.simples = true
		_rj.add_child(_rr)
		_rv.add_child(_rj)
		root.add_child(_rv)
	_rj.frame = vf
	_rr.atualiza()
	_rv.render_target_update_mode = SubViewport.UPDATE_ONCE
	return _rv.get_texture()
