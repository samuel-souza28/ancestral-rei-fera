class_name NestsHives
extends Node
# Ninhos nos galhos (placeTreeNests/drawTreeNests) e colmeias (finalizeFixedInsects/drawHiveItem) da v508.
# As posições são as da v508 (hash fixo), exportadas em data/nests.json.
# Ninho: desenhado logo depois da árvore dele; ovos parados, filhotes abrindo o bico e subindo e descendo.
# Colmeia no chão: bloqueia o Jin (elipse 22 x 11). Pendurada: balança presa num fio.

var ysort: Node2D
var view := Rect2()
var hives: Array = []
var _nests := []               # {x, y, nest, items, phase, holder, sprites}
var _hive_nodes: Array = []
var _nest_tex: Texture2D
var _chick_tex: Texture2D
var _nest_rects := {}
var _chick_rects: Array = []
var _hive_tex := {}
var _by_tree := {}             # "x,y" -> lista de ninhos
var _t0 := Time.get_ticks_msec()


func _init() -> void:
	var f := FileAccess.open("res://data/nests.json", FileAccess.READ)
	var j: Dictionary = JSON.parse_string(f.get_as_text())
	_nest_rects = j.NEST_RECTS
	_chick_rects = j.CHICK_RECTS
	for e in j.nests:
		_by_tree["%d,%d" % [int(e.x), int(e.y)]] = e.n
	hives = j.hives


func _clock() -> float:
	return (Time.get_ticks_msec() - _t0) * 0.001


# chamado por main logo depois de pôr a árvore no YSort, para o ninho ficar na frente dela
func add_tree_nests(t: Dictionary) -> void:
	var key := "%d,%d" % [int(t.x), int(t.y)]
	if not _by_tree.has(key):
		return
	if _nest_tex == null:
		_nest_tex = load("res://assets/nests/nest.png")
		_chick_tex = load("res://assets/nests/chick.png")
	for n in _by_tree[key]:
		var holder := Node2D.new()
		holder.position = Vector2(t.x, float(t.get("sy", t.y)) + 0.5)   # ordena junto com a árvore (logo depois dela)
		ysort.add_child(holder)
		var R: Array = _nest_rects.nest[int(n.nest)]
		var w := 34.0
		var h: float = w * float(R[3]) / float(R[2])
		var x := roundf(float(n.x) - w / 2.0)
		var y := roundf(float(n.y) - h * 0.6)
		var ns := _sprite(_nest_tex, R, x, y, w, h, holder)
		holder.add_child(ns)
		var sprites: Array = []
		var items: Array = n["items"]
		for k in items.size():
			var it: Dictionary = items[k]
			var ox := x + w * 0.5 + (k - (items.size() - 1) / 2.0) * 7.0
			if it.c == "egg":
				var E: Array = _nest_rects.egg[int(it.f)]
				var ew: float = float(E[2]) * 0.206
				var eh: float = float(E[3]) * 0.206
				holder.add_child(_sprite(_nest_tex, E, roundf(ox - ew * 0.5), roundf(y + h * 0.62 - eh), ew, eh, holder))
				sprites.append(null)
			else:
				var cs := Sprite2D.new()
				cs.texture = _chick_tex
				cs.centered = false
				cs.region_enabled = true
				holder.add_child(cs)
				sprites.append(cs)
		_nests.append({"n": n, "x": x, "y": y, "w": w, "h": h, "holder": holder, "chicks": sprites, "key": key, "tree_vis": true})


func set_tree_visible(t: Dictionary, vis: bool) -> void:
	var key := "%d,%d" % [int(t.x), int(t.y)]
	for e in _nests:
		if e.key == key:
			e.tree_vis = vis


func _sprite(tex: Texture2D, R: Array, x: float, y: float, w: float, h: float, holder: Node2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(R[0], R[1], R[2], R[3])
	s.scale = Vector2(w / float(R[2]), h / float(R[3]))
	s.position = Vector2(x, y) - holder.position
	return s


func setup_hives() -> void:
	for hv in hives:
		var tex: Texture2D = _hive_tex.get(hv.sheet)
		if tex == null:
			tex = load("res://assets/nests/%s.png" % hv.sheet)
			_hive_tex[hv.sheet] = tex
		var hh: float = hv.hh
		var w: float = hh * float(tex.get_width()) / float(tex.get_height())
		var node := Node2D.new()
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.centered = false
		spr.scale = Vector2(w / tex.get_width(), hh / tex.get_height())
		if hv.kind == "hang":
			node.position = Vector2(hv.x, float(hv.get("sy", hv.y)) + 1.0)
			var pivot := Node2D.new()
			pivot.position = Vector2(0, float(hv.y) - node.position.y)
			node.add_child(pivot)
			var line := Line2D.new()
			line.points = PackedVector2Array([Vector2.ZERO, Vector2(0, float(hv.len))])
			line.width = 1.2
			line.default_color = Color("#4a2e14")
			pivot.add_child(line)
			spr.position = Vector2(-w / 2.0, float(hv.len))
			pivot.add_child(spr)
			_hive_nodes.append({"hv": hv, "node": node, "pivot": pivot})
		else:
			node.position = Vector2(hv.x, hv.y)
			spr.position = Vector2(roundf(float(hv.x) - w / 2.0), roundf(float(hv.y) - hh)) - node.position
			node.add_child(spr)
			ShadowPass.pe_de("res://assets/shadow/pe_%s.png" % hv.sheet, spr)
			_hive_nodes.append({"hv": hv, "node": node, "pivot": null})
		ysort.add_child(node)


func blocked_at(px: float, py: float) -> bool:
	return _hive_at(px, py) or _hive_at(px - 8.0, py) or _hive_at(px + 8.0, py)


func _hive_at(x: float, y: float) -> bool:
	for h in hives:
		if h.kind != "ground":
			continue
		var dx := (x - float(h.x)) / 22.0
		var dy := (y - float(h.y) + 2.0) / 11.0
		if dx * dx + dy * dy < 1.0:
			return true
	return false


func update(v: Rect2) -> void:
	view = v
	var clock := _clock()
	var near := view.grow(400.0)
	for e in _nests:
		var holder: Node2D = e.holder
		var vis: bool = e.tree_vis and near.has_point(holder.position)
		holder.visible = vis
		if not vis:
			continue
		var n: Dictionary = e.n
		var items: Array = n["items"]
		var ph: float = n.phase
		for k in items.size():
			var cs: Sprite2D = e.chicks[k]
			if cs == null:
				continue
			var it: Dictionary = items[k]
			var bob := roundf(sin(clock * 2.2 + ph + k) * 0.6)
			var fr: int = [0, 1, 2, 1][int(floor(clock * 1.4 + ph + k)) % 4]
			var pose: Array = _chick_rects[int(it.color) * 24 + int(it.variant) * 3 + fr]
			var cw := 14.0
			var ch: float = cw * float(pose[3]) / float(pose[2])
			var ox: float = e.x + e.w * 0.5 + (k - (items.size() - 1) / 2.0) * 7.0
			cs.region_rect = Rect2(pose[0], pose[1], pose[2], pose[3])
			cs.scale = Vector2(cw / float(pose[2]), ch / float(pose[3]))
			cs.position = Vector2(roundf(ox - cw / 2.0), roundf(e.y + e.h * 0.62 - ch + bob)) - holder.position
	for e in _hive_nodes:
		var node: Node2D = e.node
		var vis := near.has_point(node.position)
		node.visible = vis
		if vis and e.pivot:
			var hv: Dictionary = e.hv
			var ph: float = hv.phase
			e.pivot.rotation = 0.07 * sin(clock * 1.15 + ph) + 0.025 * sin(clock * 0.47 + ph * 2.0)


# GSH: colmeia no chão = sombra arredondada; a pendurada gira (a v508 não grava desenho girado)
func gsh_cast(sp: ShadowPass) -> void:
	for e in _hive_nodes:
		if e.pivot != null:
			continue
		var node: Node2D = e.node
		if not node.is_visible_in_tree():
			continue
		var spr: Sprite2D = node.get_child(0)
		sp.add_round_sprite(node, spr, float(e.hv.y))
		sp.add_owner(node, float(e.hv.x), float(e.hv.y), [spr])
