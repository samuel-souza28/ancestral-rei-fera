# Árvores frutíferas da v508 (placeFruitTrees / drawFruitTree): 63 no mundo, nas mesmas posições,
# com a terra e a mancha de sombra na base, a madeira fixa, frutos pendurados por pedúnculo,
# e as flores na frente. Colisão: elipse pequena no tronco.
class_name FruitTrees
extends Node

var ysort: Node2D
var data: Dictionary
var trees: Array = []
var _flora: Texture2D
var _live: Array = []   # {ft, node, fruits:[{spr, line, f}], flowers:[{spr, f}]}
var W := 170.0


func _ready() -> void:
	var f := FileAccess.open("res://data/fruit.json", FileAccess.READ)
	data = JSON.parse_string(f.get_as_text())
	W = data.W
	_flora = load("res://assets/fruit/flora.png")
	trees = []
	for ft in data.trees:   # placeFruitTrees: nenhuma frutífera na clareira do angelim
		if not GiantTree.clear_at(float(ft.x), float(ft.y)):
			trees.append(ft)
	for ft in trees:
		_build(ft)


func _rect(kind: String, i: int) -> Rect2:
	var r: Array = data.RECTS[kind][i]
	return Rect2(r[0], r[1], r[2], r[3])


func _region(rect: Rect2, w: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _flora
	s.region_enabled = true
	s.region_rect = rect
	s.centered = false
	s.scale = Vector2(w / rect.size.x, w / rect.size.x)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return s


func _build(ft: Dictionary) -> void:
	# a árvore vem de main.arvore (terra, tronco, copa que balança); aqui entram mudas, frutos e flores
	var N: Dictionary = data.novas[int(ft.kind)]
	var e_ := float(N.esc)
	var ph := fmod(ft.x * 0.013 + ft.y * 0.007, 6.28)
	var t := {"x": float(ft.x), "y": float(ft.y) + float(N.h) - float(N.pe[1]) * e_, "w": float(N.w), "h": float(N.h),
		"v": 20 + int(ft.kind), "lwp": ph / 6.28, "i": 10000 + _live.size()}
	var root: Node2D = get_parent().arvore(N.nome, t)
	ysort.add_child(root)
	var sap_src := Rect2()
	var sap_dst := Rect2()
	var sap_nodes := []
	for s in ft.saplings:
		var sr := _rect("sapling", int(s[0]))
		var sw := 22.0
		var shh := sw * sr.size.y / sr.size.x
		var sp := _region(sr, sw)
		sp.position = Vector2(s[1] - sw / 2.0, -shh + s[2])
		root.add_child(sp)
		var dr := Rect2(sp.position, Vector2(sw, shh))
		sap_src = sr if sap_nodes.is_empty() else sap_src.merge(sr)
		sap_dst = dr if sap_nodes.is_empty() else sap_dst.merge(dr)
		sap_nodes.append(sp)
	var fl := []
	for f in ft.flowers:
		var u := _rect("flower", int(f[2]))
		var spr := _region(u, 9.0)
		root.add_child(spr)
		fl.append({spr = spr, f = f, fh = 9.0 * u.size.y / u.size.x})
	var fr := []
	for f in ft.fruits:
		var line := Line2D.new()
		line.width = 1.2
		line.default_color = Color("#4a3018")
		line.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
		root.add_child(line)
		var u := _rect("fruit", int(f[4]))
		var spr := _region(u, 12.0)
		root.add_child(spr)
		fr.append({line = line, f = f, gone = false, eat_start = 0.0, ft = ft, spr = spr, fh = 12.0 * u.size.y / u.size.x})
	var e := {ft = ft, node = root, fruits = fr, flowers = fl, t = t, esc = e_, pe = float(N.pe[1]), far_since = 0.0}
	if not sap_nodes.is_empty():
		e.sap = {src = sap_src, dst = sap_dst, nodes = sap_nodes}
	ft["_e"] = e
	_live.append(e)


# o mesmo balanço de tree_sway.gdshader na altura y (0 = pé do tronco)
func _sway(e: Dictionary, y: float) -> float:
	var bs := floorf((y / e.esc + e.pe) / 6.0) * 6.0
	var wind: float = get_parent().vento_folha
	var wp: float = e.t.lwp
	var tt: float = get_parent().foliage_clock * (1.05 + 0.5 * wind) + wp * 6.283
	var ph := wp * 9.0
	return 1.5 * (1.0 + wind) * e.esc * (sin(tt + bs * 0.034 + ph) * 0.68 + sin(tt * 1.83 + bs * 0.097 + ph * 2.1) * 0.32)


# frutos comidos (updateFruitTrees da v508): o fruto some FRUIT_EAT_MS depois de começarem a comê-lo
# e volta quando o Jin fica mais de FRUIT_REGROW_MS longe (mais de 420 px) da árvore
const FRUIT_EAT_MS := 2600.0
const FRUIT_REGROW_MS := 4000.0
const FRUIT_VIEW_R := 420.0
const FRUIT_PECK_R := 46.0
var player: Node2D


static func now_ms() -> float:
	return float(Time.get_ticks_msec())


func fruits_of(ft: Dictionary) -> Array:
	return ft["_e"].fruits if ft.has("_e") else []


func _update_fruits() -> void:
	if player == null:
		return
	var now := now_ms()
	var p := player.global_position
	for e in _live:
		var ft: Dictionary = e.ft
		var near := Vector2(ft.x - p.x, ft.y - p.y).length() < FRUIT_VIEW_R
		if near:
			e.far_since = 0.0
		elif e.far_since == 0.0:
			e.far_since = now
		for q in e.fruits:
			if not q.gone and q.eat_start > 0.0 and now - q.eat_start > FRUIT_EAT_MS:
				q.gone = true
				q.eat_start = 0.0
			if q.gone and not near and e.far_since > 0.0 and now - e.far_since > FRUIT_REGROW_MS:
				q.gone = false
			q.spr.visible = not q.gone
			q.line.visible = not q.gone


# noteFlyerAtFruit: pássaro ou morcego passando pela copa de uma frutífera pode começar a comer um fruto
func note_flyer(fx: float, fy: float) -> void:
	for ft in trees:
		if absf(ft.x - fx) > W * 0.6 or absf(ft.y - fy) > W * 1.4:
			continue
		if randf() > 0.02:
			return
		var best = null
		var bd := FRUIT_PECK_R * FRUIT_PECK_R
		for q in fruits_of(ft):
			if q.gone or q.eat_start > 0.0:
				continue
			var dx: float = ft.x + float(q.f[2]) - fx
			var dy: float = ft.y + float(q.f[3]) - fy
			var d := dx * dx + dy * dy
			if d < bd:
				bd = d
				best = q
		if best != null:
			best.eat_start = now_ms()
		return


func update(view: Rect2) -> void:
	_update_fruits()
	var big := view.grow(300)
	for e in _live:
		var root: Node2D = e.node
		var vis: bool = big.has_point(root.position)
		root.visible = vis
		if not vis:
			continue
		for q in e.fruits:
			var f: Array = q.f
			var ox1 := _sway(e, f[1])
			var ox2 := _sway(e, f[3])
			q.line.points = PackedVector2Array([Vector2(f[0] + ox1, f[1]), Vector2(f[2] + ox2, f[3] - q.fh * 0.4)])
			q.spr.position = Vector2(f[2] + ox2 - 6.0, f[3] - q.fh / 2.0)
		for q in e.flowers:
			var f: Array = q.f
			q.spr.position = Vector2(f[0] + _sway(e, f[1]) - 4.5, f[1] - q.fh / 2.0)


# fruitTreeBlockedAt
func blocked_at(x: float, y: float) -> bool:
	for ft in trees:
		var N: Dictionary = data.novas[int(ft.kind)]
		var dx: float = (x - ft.x) / float(N.rx)
		var dy: float = (y - (ft.y - 2.0)) / float(N.ry)
		if dx * dx + dy * dy < 1.0:
			return true
	return false


# sombra: a árvore entra na lista das outras (ShadowPass.mais); aqui só as mudas. Frutos e flores escurecem junto.
func gsh_cast(sp: ShadowPass) -> void:
	if sp.mais.is_empty():
		sp.mais = _live.map(func(e): return e.t)
	var vw: Rect2 = sp.view.grow(520.0)
	for e in _live:
		var root: Node2D = e.node
		if not root.visible:
			continue
		var ft: Dictionary = e.ft
		if not vw.has_point(Vector2(float(ft.x), float(ft.y))):
			continue   # longe da tela: a sombra seria descartada adiante (gshTrees corta a 400 px)
		var gy := float(ft.y)
		var tint: Array = []
		if e.has("sap"):
			var s: Dictionary = e.sap
			var L: float = root.position.x + s.dst.position.x
			var T: float = root.position.y + s.dst.position.y
			sp.add_round(root, _flora, s.src, false, L, T, s.dst.size.x, s.dst.size.y, gy)
			tint.append_array(s.nodes)
		for q in e.fruits:
			if not q.gone:
				tint.append(q.spr)
		for q in e.flowers:
			tint.append(q.spr)
		sp.add_owner(root, float(ft.x), gy, tint)
