class_name FloatText
extends Node2D
# Textos flutuantes da v508:
# - uiV439 (Pixel Floating Text & Damage Numbers, Riclmbr, CC0): número do dano em fonte de pixel ×3 subindo
#   26 px em .85 s (ease out cúbico, some nos últimos 40%), "Critical" e "KO" animados (17 fps).
# - v472 (__lvlTop): "+N XP", "Nível N!", "Esquiva" em Georgia negrito com contorno escuro, subindo.
# - v472 (__lvlDraw): anel dourado que se abre no chão ao subir de nível (camada do chão).

static var current: FloatText = null
var meta := {}
var _font_tex: Texture2D
var _crit_tex: Texture2D
var _ko_tex: Texture2D
var pops: Array = []            # {k, txt, x, y, z, t0}
var fl: Array = []              # {txt, col, x, y, big, t0}
var ring = null                 # {t0}
var player: Node2D = null
var clock := 0.0
var _serif: SystemFont
var _ring_node: Node2D
const FS := 3


func _ready() -> void:
	current = self
	z_index = 9
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://data/ftxt.json"))
	_font_tex = load("res://assets/ui/ftxt_font.png")
	_crit_tex = load("res://assets/ui/ftxt_Critical.png")
	_ko_tex = load("res://assets/ui/ftxt_KO.png")
	_serif = SystemFont.new()
	_serif.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif", "serif"])
	_serif.font_weight = 700
	_serif.multichannel_signed_distance_field = true
	_ring_node = Node2D.new()
	_ring_node.z_index = -12
	_ring_node.z_as_relative = false
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_ring_node.material = m
	_ring_node.draw.connect(_draw_ring)
	add_child(_ring_node)


func hit(m: Dictionary, T: Dictionary, d: float, crit: bool) -> void:
	var top: float = float(m.get("z", 0.0)) + float(T.get("markZ", 30)) * 1.6 + 22.0
	_push({"k": "num", "txt": str(maxi(1, int(round(d)))), "x": m.x + (randf() - 0.5) * 16.0, "y": m.y, "z": top, "t0": clock})
	if crit:
		_push({"k": "Critical", "x": m.x, "y": m.y, "z": top + 18.0, "t0": clock})


func ko(m: Dictionary, T: Dictionary) -> void:
	_push({"k": "KO", "x": m.x, "y": m.y, "z": float(m.get("z", 0.0)) + float(T.get("markZ", 30)) * 1.25 + 22.0, "t0": clock + 0.12})


func _push(p: Dictionary) -> void:
	pops.append(p)
	if pops.size() > 24:
		pops.pop_front()


func lvl_float(txt: String, col: Color, x: float, y: float, big: bool) -> void:
	fl.append({"txt": txt, "col": col, "x": x, "y": y, "big": big, "t0": clock})
	if fl.size() > 10:
		fl.pop_front()


func level_ring() -> void:
	ring = {"t0": clock}


func _process(dt: float) -> void:
	clock += dt
	var i := pops.size() - 1
	while i >= 0:
		var p: Dictionary = pops[i]
		var t: float = clock - float(p.t0)
		if p.k == "num":
			if t > 0.85:
				pops.remove_at(i)
		else:
			var A: Dictionary = meta[p.k]
			if int(floor(t * float(A.fps))) >= int(A.frames):
				pops.remove_at(i)
		i -= 1
	i = fl.size() - 1
	while i >= 0:
		var f: Dictionary = fl[i]
		if clock - float(f.t0) > (2.4 if f.big else 1.3):
			fl.remove_at(i)
		i -= 1
	if ring != null and clock - float(ring.t0) > 1.2:
		ring = null
	queue_redraw()
	_ring_node.queue_redraw()


func _draw() -> void:
	# __lvlTop
	for f in fl:
		var a: float = clock - float(f.t0)
		var L := 2.4 if f.big else 1.3
		var al := minf(1.0, (L - a) / 0.4)
		var size := 15 if f.big else 9
		var x := roundf(f.x)
		var y := roundf(f.y - (92.0 if f.big else 60.0) - a * (10.0 if f.big else 16.0))
		var w := _serif.get_string_size(f.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var pos := Vector2(x - w / 2.0, y)
		draw_string_outline(_serif, pos, f.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4 if f.big else 3, Color(0x1a / 255.0, 0x0e / 255.0, 0x06 / 255.0, al))
		var c: Color = f.col
		c.a = al
		draw_string(_serif, pos, f.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
	# __ftxtDraw
	for p in pops:
		var t: float = clock - float(p.t0)
		if t < 0.0:
			continue
		var sx: float = p.x
		var sy: float = p.y - p.z
		if p.k == "num":
			var L := 0.85
			var e := 1.0 - pow(1.0 - t / L, 3.0)
			var a := 1.0 - (t - L * 0.6) / (L * 0.4) if t > L * 0.6 else 1.0
			_draw_num(p.txt, sx, sy - e * 26.0, a)
		else:
			var A: Dictionary = meta[p.k]
			var f := int(floor(t * float(A.fps)))
			var tex := _crit_tex if p.k == "Critical" else _ko_tex
			var fw: float = A.frame_w
			var fh: float = A.frame_h
			draw_texture_rect_region(tex, Rect2(roundf(sx - fw / 2.0), roundf(sy - fh), fw, fh), Rect2(f * fw, 0, fw, fh))


func _draw_num(txt: String, cx: float, by: float, a: float) -> void:
	var G: Dictionary = meta.font.g
	var w := 0.0
	for c in txt:
		if G.has(c):
			w += float(G[c][6])
	var x := roundf(cx - w * FS / 2.0)
	var h: float = meta.font.h
	for c in txt:
		if not G.has(c):
			continue
		var g: Array = G[c]
		draw_texture_rect_region(_font_tex, Rect2(x + g[4] * FS, roundf(by - h * FS + g[5] * FS), g[2] * FS, g[3] * FS), Rect2(g[0], g[1], g[2], g[3]), Color(1, 1, 1, a))
		x += float(g[6]) * FS


# __lvlDraw: duas elipses que se abrem em volta dos pés ('lighter')
func _draw_ring() -> void:
	if ring == null or player == null:
		return
	var a: float = clock - float(ring.t0)
	var p := player.global_position
	var R := 10.0 + a * 70.0
	var al := maxf(0.0, 1.0 - a / 1.2)
	_ellipse(p, R, R * 0.38, Color("#ffcf5c", al), 3.0)
	_ellipse(p, R * 0.7, R * 0.27, Color("#fff3c4", al), 1.5)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 49:
		var t := TAU * i / 48.0
		pts.append(c + Vector2(cos(t) * rx, sin(t) * ry))
	_ring_node.draw_polyline(pts, col, w, true)
