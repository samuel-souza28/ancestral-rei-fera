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
var _glow: Node2D              # drawSkillGlow: brilho dos poderes depois da escuridão da noite
var night_fn: Callable         # devolve a noite (0..1), ou 0 com a Luz desligada
var _halo := {}                # skgHalo: halo na cor dominante do efeito
var _halo_task := {}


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
		"ground": str(o.get("layer", "top")) == "ground", "glow": bool(o.get("glow", false)), "light": float(o.get("light", 0.0))}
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
	if _glow:
		_glow.queue_redraw()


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


# ---------- drawSkillGlow (v430): os poderes marcados com glow voltam a brilhar depois da escuridão ----------
func attach_glow(parent: Node) -> void:
	_glow = Node2D.new()
	_glow.name = "VfxGlow"
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glow.draw.connect(_draw_glow)
	parent.add_child(_glow)


# cor dominante (faixa de matiz com mais peso), não a média
static func _dominant(img: Image) -> Color:
	var w := 64
	var h := maxi(8, int(round(64.0 * img.get_height() / img.get_width())))
	var im := img.duplicate() as Image
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var B := []
	for i in 12:
		B.append([0.0, 0.0, 0.0, 0.0])
	for yy in h:
		for xx in w:
			var c := im.get_pixel(xx, yy)
			var mx := maxf(c.r, maxf(c.g, c.b))
			var mn := minf(c.r, minf(c.g, c.b))
			var sat := (mx - mn) / mx if mx > 0.0 else 0.0
			if sat < 0.25 or mx < 60.0 / 255.0:
				continue
			var l := (c.r + c.g + c.b) / 3.0
			var ww := c.a * l * l * sat
			var hh := 0.0
			if mx == c.r:
				hh = fmod((c.g - c.b) / (mx - mn) + 6.0, 6.0)
			elif mx == c.g:
				hh = (c.b - c.r) / (mx - mn) + 2.0
			else:
				hh = (c.r - c.g) / (mx - mn) + 4.0
			var k := mini(11, int(floor(hh * 2.0)))
			B[k][0] += c.r * ww
			B[k][1] += c.g * ww
			B[k][2] += c.b * ww
			B[k][3] += ww
	var best: Array = B[0]
	for q in B:
		if q[3] > best[3]:
			best = q
	if best[3] <= 0.0:
		return Color(1, 211 / 255.0, 106 / 255.0)
	var r: float = best[0] / best[3]
	var g: float = best[1] / best[3]
	var b: float = best[2] / best[3]
	var m := maxf(r, maxf(g, maxf(b, 0.004)))
	return Color(r / m, g / m, b / m)


func _halo_tex(k: String) -> Texture2D:
	if _halo.has(k):
		return _halo[k]
	if not _halo_task.has(k):
		var img := tex(k).get_image()
		_halo_task[k] = true
		var c := _dominant(img)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(c.r, c.g, c.b, 0.85), Color(c.r, c.g, c.b, 0.45), Color(c.r, c.g, c.b, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_halo[k] = gt
	return _halo.get(k)


func _draw_glow() -> void:
	var night := float(night_fn.call()) if night_fn.is_valid() else 0.0
	for e in list:
		if not e.get("glow", false) or e.t < 0.0:
			continue
		var d: Dictionary = meta[e.k]
		var dur: float = d.n * d.ms / 1000.0
		var fade: float = (0.85 + 0.15 * sin(clock * 6.0 + e.x * 0.01)) if d.loop else minf(1.0, e.t / 0.06) * sqrt(maxf(0.0, 1.0 - e.t / dur))
		if fade <= 0.01:
			continue
		var x: float = e.x
		var y: float = e.y - e.z
		var hs := _halo_tex(e.k)
		if hs:
			var R: float = clampf(e.light if e.light > 0.0 else maxf(d.w, d.h) * e.sc * 0.45, 40.0, 170.0)
			var ha: float = minf(1.0, e.alpha * fade * (0.2 + 0.7 * night) * (0.45 if d.loop else 1.0))
			_glow.draw_texture_rect(hs, Rect2(x - R, y - R * 0.8, R * 2, R * 1.6), false, Color(1, 1, 1, ha))
		if night > 0.02:
			var f := int(floor(e.t * 1000.0 / d.ms))
			f = f % int(d.n) if d.loop else mini(int(d.n) - 1, f)
			var src := Rect2((f % 8) * d.w, (f / 8) * d.h, d.w, d.h)
			var sc: float = e.sc
			var xf := Transform2D(e.rot, Vector2(roundf(x), roundf(y)))
			if e.flip:
				xf = xf * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)
			_glow.draw_set_transform_matrix(xf)
			_glow.draw_texture_rect_region(tex(e.k), Rect2(-d.px * sc, -d.py * sc, d.w * sc, d.h * sc), src, Color(1, 1, 1, minf(1.0, e.alpha * 0.85 * night)))
			_glow.draw_set_transform_matrix(Transform2D.IDENTITY)
