class_name Vfx
extends Node2D
# Efeitos em folha (PVFX Foundry, MVFX_META.vfx da v508): vfxSpawn / vfxUpdate / drawVfx.
# Cada efeito: folha de 8 colunas, quadro de w x h, ms por quadro, âncora (px, py), escala sc.

static var current: Vfx = null
var meta := {}
var list: Array = []          # {k, x, y, z, t, sc, rot, flip, alpha, until, follow, speed, add}
var clock := 0.0
var _tex := {}
var _add_mat: CanvasItemMaterial
var _add_node: Node2D
var _ground: Node2D            # camada 'ground' da v508 (marca do Tronco, pancada no chão): acima do chão, abaixo dos bichos


func _ready() -> void:
	current = self
	z_index = 8
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx.json"))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_add_node = Node2D.new()
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add_node.material = _add_mat
	_add_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_add_node.draw.connect(func(): _draw_list(_add_node, true))
	add_child(_add_node)
	_ground = Node2D.new()
	_ground.z_index = -12
	_ground.z_as_relative = false
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground.draw.connect(func(): _draw_list(_ground, false, true))
	add_child(_ground)


func tex(k: String) -> Texture2D:
	if not _tex.has(k):
		_tex[k] = load("res://assets/vfx/vfx_%s.png" % k)
	return _tex[k]


func spawn(k: String, x: float, y: float, z := 0.0, o := {}) -> Dictionary:
	if not meta.has(k):
		return {}
	tex(k)
	var e := {"k": k, "x": x, "y": y, "z": z, "t": -float(o.get("delay", 0.0)), "sc": float(o.get("sc", 2.0)), "rot": float(o.get("rot", 0.0)),
		"flip": bool(o.get("flip", false)), "alpha": float(o.get("alpha", 1.0)), "until": float(o.get("until", 0.0)),
		"follow": o.get("follow", null), "speed": float(o.get("speed", 1.0)), "add": bool(o.get("add", false)),
		"ground": str(o.get("layer", "top")) == "ground"}
	list.append(e)
	if list.size() > 90:
		list.pop_front()
	return e


func _process(dt: float) -> void:
	clock += dt
	var i := list.size() - 1
	while i >= 0:
		var e: Dictionary = list[i]
		var d: Dictionary = meta[e.k]
		e.t += dt * e.speed
		if e.follow != null:
			var p = (e.follow as Callable).call()
			if p == null:
				list.remove_at(i)
				i -= 1
				continue
			e.x = p.x
			e.y = p.y
			if p.has("z"):
				e.z = p.z
		if d.loop:
			if e.until > 0.0 and clock >= e.until:
				list.remove_at(i)
		elif e.t >= d.n * d.ms / 1000.0:
			list.remove_at(i)
		i -= 1
	queue_redraw()
	_add_node.queue_redraw()
	_ground.queue_redraw()


func _draw() -> void:
	_draw_list(self, false)


func _draw_list(c: CanvasItem, additive: bool, ground := false) -> void:
	for e in list:
		if e.t < 0.0 or bool(e.get("ground", false)) != ground or (not ground and bool(e.add) != additive):
			continue
		var d: Dictionary = meta[e.k]
		var f := int(floor(e.t * 1000.0 / d.ms))
		f = f % int(d.n) if d.loop else mini(int(d.n) - 1, f)
		var src := Rect2((f % 8) * d.w, (f / 8) * d.h, d.w, d.h)
		var sc: float = e.sc
		var xf := Transform2D(e.rot, Vector2(roundf(e.x), roundf(e.y - e.z)))
		if e.flip:
			xf = xf * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)
		c.draw_set_transform_matrix(xf)
		c.draw_texture_rect_region(tex(e.k), Rect2(-d.px * sc, -d.py * sc, d.w * sc, d.h * sc), src, Color(1, 1, 1, e.alpha))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
