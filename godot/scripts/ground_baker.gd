# Pinta os blocos de chão (512 x 512) com o shader portado da v508 e guarda cada um como textura.
# Um bloco por quadro, na ordem pedida (o mais perto da câmera primeiro).
class_name GroundBaker
extends Node

const SIZE := 512
const CW := 136
const MAXT := 24
const BANDS := 4
const BAND_H := SIZE / BANDS

signal chunk_ready(key: Vector2i, tex: Texture2D)

var trees: Array = []          # {cx, cy, rx, ry, seed, litter}
var river_chunks := {}         # Vector2i(x0, y0) -> true
var _vp: SubViewport
var _rect: ColorRect
var _mat: ShaderMaterial
var _busy := false
var _queue: Array[Vector2i] = []
var _queued := {}
var _river_cache := {}


func setup(world: Dictionary) -> void:
	for t in world.trees:
		trees.append(shade_params(t))
	var f := FileAccess.open("res://data/river_fields/list.json", FileAccess.READ)
	if f:
		var j: Dictionary = JSON.parse_string(f.get_as_text())
		for c in j.chunks:
			river_chunks[Vector2i(int(c[0]), int(c[1]))] = true
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIZE, BAND_H)
	_vp.transparent_bg = false
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_vp)
	_rect = ColorRect.new()
	_rect.size = Vector2(SIZE, BAND_H)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/ground_paint.gdshader")
	_rect.material = _mat
	_vp.add_child(_rect)


# groundTreeShadeParams() + groundChunkTrees() da v508
static func shade_params(t: Dictionary) -> Dictionary:
	var x0 := INF
	var x1 := -INF
	var y0 := INF
	var y1 := -INF
	var poly: Array = t.poly
	if poly.size() > 2:
		for p in poly:
			x0 = minf(x0, p[0]); x1 = maxf(x1, p[0]); y0 = minf(y0, p[1]); y1 = maxf(y1, p[1])
	else:
		x0 = t.x - t.w * 0.18; x1 = t.x + t.w * 0.18; y1 = t.y; y0 = t.y - t.h * 0.06
	var rx := maxf(26.0, (x1 - x0) * 0.5 + 12.0)
	var ry := maxf(12.0, rx * 0.40)
	var v: int = int(t.v)
	var seed: int = (int(floor(t.x)) * 31 + int(floor(t.y)) * 17)
	seed = ((seed + 0x80000000) & 0xFFFFFFFF) - 0x80000000
	return {cx = (x0 + x1) / 2.0, cy = y1 - ry * 0.55, rx = rx, ry = ry, seed = seed,
		litter = 2 if (v == 0 or v == 2) else (1 if v == 3 else 0)}


func trees_for_chunk(x0: int, y0: int) -> Array:
	var ax := x0 - 12.0
	var ay := y0 - 12.0
	var s := SIZE + 24.0
	var out := []
	for p in trees:
		if p.cx + p.rx * 1.5 < ax or p.cx - p.rx * 1.5 > ax + s or p.cy + p.ry * 1.5 < ay or p.cy - p.ry * 1.5 > ay + s:
			continue
		out.append(p)
	return out


func _river_texture(key: Vector2i) -> Texture2D:
	if _river_cache.has(key):
		return _river_cache[key]
	var f := FileAccess.open("res://data/river_fields/%d_%d.bin" % [key.x, key.y], FileAccess.READ)
	if f == null:
		return null
	var img := Image.create_from_data(CW, CW, false, Image.FORMAT_RF, f.get_buffer(CW * CW * 4))
	var tex := ImageTexture.create_from_image(img)
	_river_cache[key] = tex
	return tex


func request(key: Vector2i) -> void:
	if _queued.has(key):
		return
	_queued[key] = true
	_queue.append(key)


func cancel_all() -> void:
	_queue.clear()
	_queued.clear()


# Pinta um bloco inteiro (as 4 faixas) e devolve a imagem.
func bake_now(key: Vector2i) -> Image:
	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	_prepare(key)
	for b in BANDS:
		await _bake_band(b, out)
	return out


func _bake_band(b: int, out: Image) -> void:
	_mat.set_shader_parameter("band_y", b * BAND_H)
	_mat.set_shader_parameter("band_h", BAND_H)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(0, 0, SIZE, BAND_H), Vector2i(0, b * BAND_H))


func _prepare(key: Vector2i) -> void:
	var list := trees_for_chunk(key.x, key.y)
	var tv := PackedVector4Array()
	var ts := PackedInt32Array()
	var tl := PackedInt32Array()
	for i in MAXT:
		if i < list.size():
			var p = list[i]
			tv.append(Vector4(p.cx, p.cy, p.rx, p.ry)); ts.append(p.seed); tl.append(p.litter)
		else:
			tv.append(Vector4(0, 0, 1, 1)); ts.append(0); tl.append(0)
	if list.size() > MAXT:
		push_warning("bloco %s tem %d árvores (máx %d)" % [key, list.size(), MAXT])
	_mat.set_shader_parameter("chunk_origin", key)
	_mat.set_shader_parameter("trees", tv)
	_mat.set_shader_parameter("tree_seed", ts)
	_mat.set_shader_parameter("tree_litter", tl)
	_mat.set_shader_parameter("tree_count", mini(list.size(), MAXT))
	var rt := _river_texture(key) if river_chunks.has(key) else null
	_mat.set_shader_parameter("has_river", rt != null)
	if rt:
		_mat.set_shader_parameter("river_field", rt)


func _process(_dt: float) -> void:
	if _busy or _queue.is_empty():
		return
	_busy = true
	var key: Vector2i = _queue.pop_front()
	var img: Image = await bake_now(key)
	_queued.erase(key)
	_busy = false
	chunk_ready.emit(key, ImageTexture.create_from_image(img))
