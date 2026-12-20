# Sombras do sol projetadas no chão, como o groundShadowPass da v508: cada árvore (máscara arredondada)
# e o Jin (silhueta do quadro atual) são inclinados na direção do sol, desenhados numa camada de meia
# resolução e multiplicados sobre o chão e o rio (por baixo das plantas, árvores e do Jin).
class_name ShadowPass
extends Node2D

const Q := 0.5                  # GSH_Q
const AMBER_V0 := 8
const TMP := [1.75, 1.88, 1.25, 1.58, 1.92, 1.82, 1.66, 1.62, 1.6, 1.6, 1.6]   # TREE_MOTION_PIXELS

var solar: Solar
var player: Node2D
var trees: Array = []           # world.trees
var _info := {}                 # v -> dados da máscara arredondada
var _tex := {}                  # v -> textura
var _vp: SubViewport
var _view_spr: Sprite2D
var _view_mat: ShaderMaterial
var _mask_mat: ShaderMaterial
var _pool: Array[Sprite2D] = []
var _jin: Sprite2D
var _contact: Sprite2D
var view := Rect2()
var river: River
var clock := 0.0                # relógio das copas (o mesmo do tree_sway)
var wind := 0.0                 # windSpeed / 30
var shade := 0.0                # GSH.shade: o quanto o Jin está na sombra (já vezes a opacidade)
var _mask := {}                 # v -> PackedByteArray (alfa da máscara arredondada)
var _items: Array = []
# outras sombras além das árvores comuns (angelim gigante e a placa): cada uma
# {key, tex, W, H, left, top, s, sv, gy, F (fatores de varredura) e sway (Callable ou null)}
var extras: Array = []
var by_tree := {}               # índice da árvore -> item desenhado neste quadro (t._gsh)          # árvores desenhadas neste quadro: [v, left, top, s, sv, gy, rows]
var _alpha := 0.0
var _dx := 0.0
var _dy := 0.3
var _k := 0.55


func _ready() -> void:
	var f := FileAccess.open("res://data/shadow_trees.json", FileAccess.READ)
	var j: Dictionary = JSON.parse_string(f.get_as_text())
	for t in j.trees:
		_info[int(t.v)] = t
		_tex[int(t.v)] = load("res://assets/shadow/tree_%d.png" % int(t.v))
		var mf := FileAccess.open("res://data/shadow_masks/mask_%d.bin" % int(t.v), FileAccess.READ)
		if mf:
			_mask[int(t.v)] = mf.get_buffer(mf.get_length()).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).slice(4)
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.world_2d = World2D.new()
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(_vp)
	_mask_mat = ShaderMaterial.new()
	_mask_mat.shader = load("res://scripts/shadow_mask.gdshader")
	_view_mat = ShaderMaterial.new()
	_view_mat.shader = load("res://scripts/multiply.gdshader")
	_view_spr = Sprite2D.new()
	_view_spr.centered = false
	_view_spr.texture = _vp.get_texture()
	_view_spr.material = _view_mat
	_view_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_view_spr.z_index = -14
	add_child(_view_spr)
	_jin = Sprite2D.new()
	_jin.centered = false
	_jin.region_enabled = true
	_jin.material = _mask_mat
	_vp.add_child(_jin)
	# drawContactShadow: elipse escura sob os pés (gradiente 8,14,16: .92 -> .48 -> 0)
	_contact = Sprite2D.new()
	_contact.z_index = -13
	_contact.texture = _contact_texture(46)
	add_child(_contact)


static func _contact_texture(r: int) -> Texture2D:
	var w := r * 2 + 2
	var h := int(ceil(w * 0.24)) + 2
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var dx := (x + 0.5 - w / 2.0) / r
			var dy := (y + 0.5 - h / 2.0) / (r * float(h) / w)
			var d := sqrt(dx * dx + dy * dy)
			var a := 0.0
			if d < 0.55:
				a = lerpf(0.92, 0.48, d / 0.55)
			elif d < 1.0:
				a = lerpf(0.48, 0.0, (d - 0.55) / 0.45)
			img.set_pixel(x, y, Color(8 / 255.0, 14 / 255.0, 16 / 255.0, a))
	return ImageTexture.create_from_image(img)


func _sprite(i: int) -> Sprite2D:
	while _pool.size() <= i:
		var s := Sprite2D.new()
		s.centered = false
		s.material = _mask_mat
		s.region_enabled = true
		_vp.add_child(s)
		_pool.append(s)
	return _pool[i]


func update(v: Rect2, dt: float = 0.016) -> void:
	view = v
	dt = minf(0.1, dt)
	# GSH_Q = metade dos pixels de desenho de verdade (não das unidades lógicas da tela)
	var mvp := get_viewport()
	var main_size: Vector2 = Vector2(mvp.size) if mvp is SubViewport else Vector2(DisplayServer.window_get_size())
	var size := Vector2i(maxi(1, int(ceil(main_size.x * Q))), maxi(1, int(ceil(main_size.y * Q))))
	if _vp.size != size:
		_vp.size = size
	_vp.canvas_transform = Transform2D(0.0, Vector2(size) / view.size, 0.0, Vector2.ZERO) * Transform2D(0.0, -view.position)
	_view_spr.position = view.position
	_view_spr.scale = view.size / Vector2(size)
	var s: Dictionary = solar.state if solar else {}
	var day: bool = s.get("daylight", 1.0) > 0.02
	_view_spr.visible = day
	_contact.visible = player != null
	if player:
		_contact.position = player.global_position + Vector2(0, 2)
		_contact.modulate.a = 0.40
	if not day:
		_items.clear()
		by_tree.clear()
		shade += (0.0 - shade) * minf(1.0, dt * 6.0)
		for sp in _pool:
			sp.visible = false
		_jin.visible = false
		return
	var dx: float = s.shadowX
	var dy: float = s.shadowY
	var n := Vector2(dx, dy).length()
	if n == 0.0:
		n = 1.0
	dx /= n
	dy /= n
	if dy < 0.3:
		dy = 0.3
	var k := clampf(0.55 * s.get("shadowScale", 1.0), 0.22, 1.25)
	_view_mat.set_shader_parameter("amount", minf(0.6, s.shadowOpacity * 0.72))
	# árvores perto da tela (gshTrees)
	var used := 0
	_items.clear()
	by_tree.clear()
	_alpha = minf(0.6, s.shadowOpacity * 0.72)
	_dx = dx
	_dy = dy
	_k = k
	for t in trees:
		if t.y < view.position.y - 60 or t.y - t.h > view.end.y + 40:
			continue
		if t.x + t.w * 1.4 < view.position.x or t.x - t.w * 1.4 > view.end.x:
			continue
		var inf: Dictionary = _info.get(int(t.v), {})
		if inf.is_empty():
			continue
		var sc: float = t.w / float(inf.W0)
		var sv: float = t.h / float(inf.H0)
		var left: float = t.x - t.w / 2.0 - inf.P * sc
		var top: float = t.y - t.h - inf.P * sv
		var gy: float = t.y
		var rows := clampi(int(ceil((gy - top) / sv)), 0, int(inf.H))
		if rows <= 0:
			continue
		var h0 := gy - top
		var sp := _sprite(used)
		used += 1
		sp.visible = true
		sp.texture = _tex[int(t.v)]
		sp.region_rect = Rect2(0, 0, inf.W, rows)
		# gshDraw (redonda): a sombra inteira anda junto com o balanço da copa a 35% da altura
		var off := _sway_off(t, inf, rows * 0.35 * sv)
		sp.transform = Transform2D(Vector2(sc, 0), Vector2(-dx * k * sv, -dy * k * sv), Vector2(left + dx * k * h0 + off, gy + dy * k * h0))
		_items.append([int(t.v), left, top, sc, sv, gy, rows])
		by_tree[int(t.get("i", -1))] = _items[-1]
	for c in extras:
		if c.gy < view.position.y - 1600 or c.top > view.end.y + 1500 or c.left > view.end.x + 1600 or c.left + c.W * c.s < view.position.x - 1600:
			continue
		var rows_c := clampi(int(ceil((c.gy - c.top) / c.sv)), 0, int(c.H))
		if rows_c <= 0:
			continue
		var h0c: float = c.gy - c.top
		var off_c: float = c.sway.call(rows_c * 0.35 * c.sv) if c.sway != null else 0.0
		for f in c.F:
			var kf: float = k * f
			var spc := _sprite(used)
			used += 1
			spc.visible = true
			spc.texture = c.tex
			spc.region_rect = Rect2(0, 0, c.W, rows_c)
			spc.transform = Transform2D(Vector2(c.s, 0), Vector2(-dx * kf * c.sv, -dy * kf * c.sv), Vector2(c.left + dx * kf * h0c + off_c, c.gy + dy * kf * h0c))
		_items.append([c.key, c.left, c.top, c.s, c.sv, c.gy, rows_c, c.F])
	for i in range(used, _pool.size()):
		_pool[i].visible = false
	# Jin: silhueta do quadro atual (máscara em meia resolução na v508 = metade da célula aqui)
	var spr: Sprite2D = player.get("_spr") if player else null
	if spr and spr.texture:
		var cols := spr.hframes
		var cell_w := spr.texture.get_width() / cols
		var cell_h := spr.texture.get_height() / spr.vframes
		var fx := spr.frame % cols
		var fy := spr.frame / cols
		var sc2: float = spr.scale.x                 # 0,5: 1 texel da célula = 0,5 px do mundo
		var top2: float = player.global_position.y - 246.0 * sc2
		var gy2: float = player.global_position.y + 2.0
		var h02 := gy2 - top2
		var rows2 := clampi(int(ceil(h02 / sc2)), 0, cell_h)
		_jin.visible = true
		_jin.texture = spr.texture
		_jin.region_rect = Rect2(fx * cell_w, fy * cell_h, cell_w, rows2)
		var left2: float = player.global_position.x - cell_w * sc2 / 2.0
		_jin.transform = Transform2D(Vector2(sc2, 0), Vector2(-dx * k * sc2, -dy * k * sc2), Vector2(left2 + dx * k * h02, gy2 + dy * k * h02))
	else:
		_jin.visible = false
	# Jin na sombra: média da cobertura em 3 pontos dos pés, vezes a opacidade, seguida a 7/s
	var cov := 0.0
	if player:
		var fx: float = player.global_position.x
		var fy: float = player.global_position.y
		for pt in [Vector2(fx, fy - 2), Vector2(fx - 7, fy - 1), Vector2(fx + 7, fy - 1)]:
			cov += cover_at(pt.x, pt.y)
		cov /= 3.0
	var target := cov * _alpha * 0.95
	shade += (target - shade) * minf(1.0, dt * 7.0)


# gshCoverOne / gshCoverAt: quanto da sombra das árvores (0..1) cobre um ponto do chão
func cover_at(x: float, y: float) -> float:
	var best := 0.0
	for it in _items:
		var v := cover_one(it, x, y)
		if v > best:
			best = v
			if best >= 1.0:
				break
	return best


func cover_one(it: Array, x: float, y: float) -> float:
	var a: PackedByteArray = _mask.get(it[0], PackedByteArray())
	if a.is_empty():
		return 0.0
	var mw := int(_info[it[0]].W)
	var F: Array = it[7] if it.size() > 7 else [1.0]
	var best := 0.0
	for f in F:
		var kk: float = _k * f
		var z: float = (y - it[5]) / (_dy * kk)
		if z < 0.0:
			continue
		var my := int(floor((it[5] - it[2] - z) / it[4]))
		var mx := int(floor((x - it[1] - _dx * kk * z) / it[3]))
		if mx < 0 or mx >= mw or my < 0 or my >= int(it[6]):
			continue
		best = maxf(best, a[my * mw + mx] / 255.0)
		if best >= 1.0:
			break
	return best


# registra uma sombra extra (a máscara vem do alfa da própria textura)
func add_extra(c: Dictionary) -> void:
	var img: Image = c.tex.get_image()
	var m := PackedByteArray()
	m.resize(img.get_width() * img.get_height())
	for yy in img.get_height():
		for xx in img.get_width():
			m[yy * img.get_width() + xx] = img.get_pixel(xx, yy).a8
	_mask[c.key] = m
	_info[c.key] = {"W": img.get_width()}
	extras.append(c)


func sun_dir() -> Vector3:
	return Vector3(_dx, _dy, _k)


# gshTreeSway: deslocamento da copa na altura sy (px da tela a partir do topo da arte)
func _sway_off(t: Dictionary, inf: Dictionary, sy: float) -> float:
	var sc: float = t.w / float(inf.artW)
	var ph0: float = t.get("lwp", 0.0)
	var tt := clock * (1.05 + 0.5 * wind) + ph0 * 6.283
	var ph := ph0 * 9.0
	var ay := sy / sc
	var amp := 0.0
	if int(t.v) >= AMBER_V0:
		if inf.cut == null or ay >= float(inf.cut):
			return 0.0
		amp = (1.2 + 1.2 * wind) * sc
	else:
		if ay < float(inf.fy0) or ay > float(inf.fy1):
			return 0.0
		amp = (1.5 + 1.5 * wind) * sc * (float(TMP[int(t.v)]) / 1.7)
	return amp * (sin(tt + ay * 0.034 + ph) * 0.68 + sin(tt * 1.83 + ay * 0.097 + ph * 2.1) * 0.32)
