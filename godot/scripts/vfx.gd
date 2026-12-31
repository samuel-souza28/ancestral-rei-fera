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
var _glow_back: Node2D         # parte de trás do brilho: o Jin tapa (SKG_EM)
var _glow_veil: Node2D         # véu da aura: só sobre o Jin (SKG_VL)
var ysort: Node2D              # camada 'sorted' da v508: efeitos ordenados com o Jin e o cenário
var player: Node2D
const AURA_SPLIT := [50, 50, 50, 50, 46, 35, 31, 22, 50, 50, 50, 50, 50, 50]
const VEIL_A := 0.45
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
		"ground": str(o.get("layer", "top")) == "ground", "glow": bool(o.get("glow", false)), "light": float(o.get("light", 0.0)),
		"layer": str(o.get("layer", "top")), "split": str(o.get("split", "")), "sdy": float(o.get("sdy", 0.0))}
	# efeito que gira sem parar precisa de hora para acabar: sem "until" e sem dono, some sozinho (ficavam raios e miras no chão para sempre)
	e.a0 = e.alpha
	if meta[k].loop and e.until <= 0.0 and e.follow == null:
		e.until = clock + float(o.get("delay", 0.0)) + float(o.get("dura", 0.9))
	if e.layer == "sorted" and ysort:
		_make_parts(e)
	list.append(e)
	if list.size() > 90:
		_drop(list.pop_front())
	return e


# um nó por parte na ordenação do cenário: sem corte (y + sdy) ou trás (y - 0,5), frente (y + 0,5) e véu (y + 0,6)
func _make_parts(e: Dictionary) -> void:
	var parts := []
	if e.split != "":
		parts = [["back", -0.5], ["front", 0.5]]
		if e.split == "aura":
			parts.append(["veil", 0.6])
	else:
		parts = [["", float(e.sdy)]]
	var nodes := []
	for p in parts:
		var n := Node2D.new()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if e.add and p[0] != "veil":
			n.material = _add_mat
		n.visible = false
		n.set_meta("dy", p[1])
		n.draw.connect(_draw_part.bind(n, e, p[0]))
		ysort.add_child(n)
		nodes.append(n)
	e.nodes = nodes


func _drop(e: Dictionary) -> void:
	for n in e.get("nodes", []):
		if is_instance_valid(n):
			n.queue_free()
	e.erase("nodes")


func _frame(e: Dictionary, d: Dictionary) -> int:
	var f := int(floor(e.t * 1000.0 / d.ms))
	return f % int(d.n) if d.loop else mini(int(d.n) - 1, f)


func _split_row(e: Dictionary, d: Dictionary) -> float:
	if e.split == "aura":
		var f := _frame(e, d)
		return float(AURA_SPLIT[f]) if f < AURA_SPLIT.size() else float(d.py)
	if e.split == "mid":
		return float(d.py)
	return float(d.py) + float(e.z) / float(e.sc)


# drawVfxEntry com vfxClipPart: corta o quadro na linha do pé (ou do anel) para ficar atrás/na frente do Jin
func _draw_entry(c: CanvasItem, e: Dictionary, part: String, origin: Vector2, alpha: float) -> void:
	var d: Dictionary = meta[e.k]
	var f := _frame(e, d)
	var sc: float = e.sc
	var y0: float = -d.py * sc
	var y1: float = (d.h - d.py) * sc
	if part == "front" or (part == "back" and e.split != "aura"):
		var ys: float = (_split_row(e, d) - d.py) * sc
		if part == "back":
			y1 = minf(y1, ys)
		else:
			y0 = maxf(y0, ys)
	if y1 <= y0:
		return
	var src := Rect2((f % 8) * float(d.w), (f / 8) * float(d.h) + (y0 + float(d.py) * sc) / sc, float(d.w), (y1 - y0) / sc)
	var xf := Transform2D(e.rot, origin)
	if e.flip:
		xf = xf * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)
	c.draw_set_transform_matrix(xf)
	c.draw_texture_rect_region(tex(e.k), Rect2(-d.px * sc, y0, d.w * sc, y1 - y0), src, Color(1, 1, 1, alpha))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_part(n: Node2D, e: Dictionary, part: String) -> void:
	if e.t < 0.0:
		return
	var o := Vector2(roundf(e.x), roundf(e.y - e.z)) - n.position
	_draw_entry(n, e, part, o, e.alpha * (VEIL_A if part == "veil" else 1.0))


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
				_drop(e)
				list.remove_at(i)
				i -= 1
				continue
			e.x = p.x
			e.y = p.y
			if p.has("z"):
				e.z = p.z
		if d.loop:
			if e.until > 0.0 and e.follow == null:                  # apaga aos poucos no fim
				e.alpha = e.a0 * clampf((e.until - clock) / 0.25, 0.0, 1.0)
			if e.until > 0.0 and clock >= e.until:
				_drop(e)
				list.remove_at(i)
		elif e.t >= d.n * d.ms / 1000.0:
			_drop(e)
			list.remove_at(i)
		i -= 1
	for e in list:
		if e.has("nodes"):
			for n in e.nodes:
				n.visible = e.t >= 0.0
				n.position = Vector2(roundf(e.x), e.y + float(n.get_meta("dy")))
				n.queue_redraw()
	queue_redraw()
	_add_node.queue_redraw()
	_ground.queue_redraw()
	if _glow:
		_jin_mask()
		_glow.queue_redraw()
		_glow_back.queue_redraw()
		_glow_veil.queue_redraw()


func _draw() -> void:
	_draw_list(self, false)


func _draw_list(c: CanvasItem, additive: bool, ground := false) -> void:
	for e in list:
		if e.t < 0.0 or bool(e.get("ground", false)) != ground or (not ground and bool(e.add) != additive) or e.has("nodes"):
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
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var sh: Shader = load("res://scripts/jin_mask.gdshader")
	for k in ["front", "back", "veil"]:
		var n := Node2D.new()
		n.name = "VfxGlow_" + k
		n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if k == "front":
			n.material = m
			_glow = n
		else:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("keep", 1.0 if k == "veil" else 0.0)
			n.material = sm
			if k == "back":
				_glow_back = n
			else:
				_glow_veil = n
		n.draw.connect(_draw_glow.bind(n, k))
		parent.add_child(n)


# silhueta do Jin (quadro atual) para recortar o brilho de trás e o véu
func _jin_mask() -> void:
	if player == null or _glow_back == null:
		return
	var spr: Sprite2D = player.get("_spr")
	if spr == null or spr.texture == null:
		return
	var vp := get_viewport()
	var vs := vp.get_visible_rect().size
	var r := spr.get_rect()
	var gx := vp.get_canvas_transform() * spr.get_global_transform()
	var a := gx * r.position
	var b := gx * r.end
	var rect := Vector4(minf(a.x, b.x) / vs.x, minf(a.y, b.y) / vs.y, absf(b.x - a.x) / vs.x, absf(b.y - a.y) / vs.y)
	var ts := spr.texture.get_size()
	var uv: Vector4
	if spr.region_enabled:
		uv = Vector4(spr.region_rect.position.x / ts.x, spr.region_rect.position.y / ts.y, spr.region_rect.size.x / ts.x, spr.region_rect.size.y / ts.y)
	else:
		var fc := spr.frame_coords
		uv = Vector4(float(fc.x) / spr.hframes, float(fc.y) / spr.vframes, 1.0 / spr.hframes, 1.0 / spr.vframes)
	for n in [_glow_back, _glow_veil]:
		var sm: ShaderMaterial = n.material
		sm.set_shader_parameter("jin_tex", spr.texture)
		sm.set_shader_parameter("jin_rect", rect)
		sm.set_shader_parameter("jin_uv", uv)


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


func _depth(e: Dictionary) -> String:
	if e.layer == "sorted":
		if e.split != "":
			return "split"
		var py: float = player.global_position.y if player else 0.0
		return "back" if float(e.y) + float(e.sdy) < py else "front"
	return "back" if e.layer == "ground" else "front"


func _draw_glow(c: Node2D, target: String) -> void:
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
		var dep := _depth(e)
		var hs := _halo_tex(e.k)
		if hs and e.split != "mid":
			var ht := "back" if dep == "back" else "front"
			if ht == target:
				var R: float = clampf(e.light if e.light > 0.0 else maxf(d.w, d.h) * e.sc * 0.45, 40.0, 170.0)
				var ha: float = minf(1.0, e.alpha * fade * (0.2 + 0.7 * night) * (0.45 if d.loop else 1.0)) * (0.6 if ht == "back" else 1.0)
				c.draw_texture_rect(hs, Rect2(x - R, y - R * 0.8, R * 2, R * 1.6), false, Color(1, 1, 1, ha))
		if night > 0.02:
			var a: float = minf(1.0, e.alpha * 0.85 * night)
			var parts: Array = []
			if dep == "split":
				parts = ["back", "front", "veil"] if e.split == "aura" else ["back", "front"]
			else:
				parts = [dep]
			for pt in parts:
				if pt != target:
					continue
				var part: String = pt if dep == "split" else ""
				_draw_entry(c, e, part, Vector2(roundf(x), roundf(y)), a * (VEIL_A if pt == "veil" else 1.0))
