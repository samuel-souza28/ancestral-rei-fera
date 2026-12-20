# Árvores frutíferas da v508 (placeFruitTrees / drawFruitTree): 63 no mundo, nas mesmas posições,
# com a terra e a mancha de sombra na base, a madeira fixa, frutos pendurados por pedúnculo,
# a folhagem balançando em 20 faixas e as flores na frente. Colisão: elipse pequena no tronco.
class_name FruitTrees
extends Node

var ysort: Node2D
var data: Dictionary
var trees: Array = []
var _flora: Texture2D
var _leaf: Array[Texture2D] = []
var _wood: Array[Texture2D] = []
var _soil: Texture2D
var _blob: Texture2D
var _leaf_mat: ShaderMaterial
var _live: Array = []   # {ft, node, fruits:[{spr, line, f}], flowers:[{spr, f}]}
var W := 170.0


func _ready() -> void:
	var f := FileAccess.open("res://data/fruit.json", FileAccess.READ)
	data = JSON.parse_string(f.get_as_text())
	W = data.W
	_flora = load("res://assets/fruit/flora.png")
	for k in 3:
		_leaf.append(load("res://assets/fruit/leaf_%d.png" % k))
		_wood.append(load("res://assets/fruit/wood_%d.png" % k))
	_soil = load("res://assets/fruit/soil.png")
	_blob = _make_blob()
	_leaf_mat = ShaderMaterial.new()
	_leaf_mat.shader = load("res://scripts/fruitleaf.gdshader")
	_leaf_mat.set_shader_parameter("strips", float(data.STRIPS))
	_leaf_mat.set_shader_parameter("amp", W * 0.022)
	_leaf_mat.set_shader_parameter("width", W)
	trees = []
	for ft in data.trees:   # placeFruitTrees: nenhuma frutífera na clareira do angelim
		if not GiantTree.clear_at(float(ft.x), float(ft.y)):
			trees.append(ft)
	for ft in trees:
		_build(ft)


static func _make_blob() -> Texture2D:
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var d := Vector2(x + 0.5 - 24, y + 0.5 - 24).length() / 24.0
			var a := lerpf(0.9, 0.45, d / 0.6) if d < 0.6 else (lerpf(0.45, 0.0, (d - 0.6) / 0.4) if d < 1.0 else 0.0)
			img.set_pixel(x, y, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, a))
	return ImageTexture.create_from_image(img)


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
	var kind: int = int(ft.kind)
	var tr := _rect("tree", kind)
	var H := W * tr.size.y / tr.size.x
	var root := Node2D.new()
	root.position = Vector2(ft.x, ft.y)
	ysort.add_child(root)
	var ph := fmod(ft.x * 0.013 + ft.y * 0.007, 6.28)
	var soil := Sprite2D.new()
	soil.texture = _soil
	soil.centered = false
	soil.position = Vector2(-data.soil.hw, 2 - data.soil.hh)
	root.add_child(soil)
	var blob := Sprite2D.new()   # shadowBlob(bx, by-2, W*.34, 6, .32)
	blob.texture = _blob
	blob.centered = false
	blob.position = Vector2(roundf(-W * 0.34), roundf(-2 - 6))
	blob.scale = Vector2(roundf(W * 0.68) / 48.0, 12.0 / 48.0)
	blob.modulate.a = 0.32
	blob.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.add_child(blob)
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
	var wood := Sprite2D.new()
	wood.texture = _wood[kind]
	wood.centered = false
	wood.position = Vector2(roundf(-W / 2.0), roundf(-H))
	wood.scale = Vector2(W / tr.size.x, H / tr.size.y)
	wood.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.add_child(wood)
	var fr := []
	for f in ft.fruits:
		var line := Line2D.new()
		line.width = 1.0
		line.default_color = Color("#6b4226")
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
		root.add_child(line)
		fr.append({line = line, f = f, gone = false, eat_start = 0.0, ft = ft})
	for e in fr:
		var u := _rect("fruit", int(e.f[4]))
		var spr := _region(u, 11.0)
		root.add_child(spr)
		e.spr = spr
		e.fh = 11.0 * u.size.y / u.size.x
	var leaf := Sprite2D.new()
	leaf.texture = _leaf[kind]
	leaf.centered = false
	leaf.position = Vector2(-W / 2.0, -H)
	leaf.scale = Vector2(W / tr.size.x, H / tr.size.y)
	leaf.material = _leaf_mat
	leaf.self_modulate = Color(ph / 6.28, 0, 0, 1)
	leaf.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.add_child(leaf)
	var fl := []
	for f in ft.flowers:
		var u := _rect("flower", int(f[2]))
		var spr := _region(u, 9.0)
		root.add_child(spr)
		fl.append({spr = spr, f = f, fh = 9.0 * u.size.y / u.size.x})
	var e := {ft = ft, node = root, fruits = fr, flowers = fl, ph = ph, H = H, far_since = 0.0, gsh = [soil, wood, leaf]}
	if not sap_nodes.is_empty():
		e.sap = {src = sap_src, dst = sap_dst, nodes = sap_nodes}
	ft["_e"] = e
	_live.append(e)


func _sway(ph: float, yrel: float, t: float) -> float:
	var k := clampf(1.0 - yrel, 0.0, 1.0)
	return W * 0.022 * k * (sin(t * 0.9 + ph) + 0.25 * sin(t * 1.6 + ph * 1.3))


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
		if absf(ft.x - fx) > W * 0.6 or absf(ft.y - fy) > W:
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
	var t := Time.get_ticks_msec() * 0.001
	var big := view.grow(300)
	for e in _live:
		var root: Node2D = e.node
		var vis: bool = big.has_point(root.position)
		root.visible = vis
		if not vis:
			continue
		var H: float = e.H
		for q in e.fruits:
			var f: Array = q.f
			var ox1 := _sway(e.ph, (f[1] + H) / H, t)
			var ox2 := _sway(e.ph, (f[3] + H) / H, t)
			q.line.points = PackedVector2Array([Vector2(f[0] + ox1, f[1]), Vector2(f[2] + ox2, f[3] - q.fh * 0.5)])
			q.spr.position = Vector2(f[2] + ox2 - 5.5, f[3] - q.fh / 2.0)
		for q in e.flowers:
			var f: Array = q.f
			var ox := _sway(e.ph, (f[1] + H) / H, t)
			q.spr.position = Vector2(f[0] + ox - 4.5, f[1] - q.fh / 2.0)


# fruitTreeBlockedAt
func blocked_at(x: float, y: float) -> bool:
	for ft in trees:
		var dx: float = (x - ft.x) / (W * 0.085)
		var dy: float = (y - (ft.y - 2.0)) / (W * 0.045)
		if dx * dx + dy * dy < 1.0:
			return true
	return false


# GSH (até 4 desenhos = sombras arredondadas): a terra, as mudas (juntas num retângulo só, como o
# gshMerge faz com desenhos da mesma imagem), a madeira e a folhagem. Frutos e flores são pequenos
# demais para virar sombra, mas escurecem junto na sombra das árvores.
func gsh_cast(sp: ShadowPass) -> void:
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
		for n in e.gsh:
			sp.add_round_sprite(root, n, gy)
			tint.append(n)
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
