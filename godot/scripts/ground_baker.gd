# Pinta os blocos de chão (512 x 512) com a receita da v508, sem travar o jogo:
#  1) os campos da grade de 4 px (bioma, sombra das copas, ruídos, folha, rio) vão para 3 texturas 136 x 136;
#  2) no quadro seguinte o bloco é pintado numa SubViewport própria, que fica como textura do bloco.
# Nada volta da placa de vídeo para o processador (sem espera).
class_name GroundBaker
extends Node

const SIZE := 512
const CW := 136
const MAXT := 24

signal chunk_ready(key: Vector2i, tex: Texture2D)

var trees: Array = []          # {cx, cy, rx, ry, seed, litter}
var river_chunks := {}
var _field_vps: Array[SubViewport] = []
var _field_mats: Array[ShaderMaterial] = []
var _free_slots: Array = []    # {vp, mat}
var reserva := 99               # telas de pintura guardadas para o próximo bloco
var _slots := {}               # Vector2i -> slot
var _queue: Array[Vector2i] = []
var _queued := {}
var _river_cache := {}
var _stage := 0                # 0 livre, 1 campos pedidos, 2 pintura pedida
var _cur := Vector2i.ZERO
var _paint_shader: Shader
var _relevo := {}               # blocos com barranco, elevação e luz do relevo (tools/rio): entram na mesma pintura


func setup(world: Dictionary) -> void:
	for t in world.trees:
		trees.append(shade_params(t))
	var f := FileAccess.open("res://data/river_fields/list.json", FileAccess.READ)
	if f:
		var j: Dictionary = JSON.parse_string(f.get_as_text())
		for c in j.chunks:
			river_chunks[Vector2i(int(c[0]), int(c[1]))] = true
	for c in JSON.parse_string(FileAccess.get_file_as_string("res://data/rio/rio.json")).chao:
		_relevo[Vector2i(int(c[0]), int(c[1]))] = "res://assets/rio/chao_%d_%d.png" % [int(c[0]), int(c[1])]
	var fs: Shader = load("res://scripts/ground_fields.gdshader")
	for i in 3:
		var vp := SubViewport.new()
		vp.size = Vector2i(CW, CW)
		vp.transparent_bg = false
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		add_child(vp)
		var r := ColorRect.new()
		r.size = Vector2(CW, CW)
		var m := ShaderMaterial.new()
		m.shader = fs
		m.set_shader_parameter("which", i)
		r.material = m
		vp.add_child(r)
		_field_vps.append(vp)
		_field_mats.append(m)
	_paint_shader = load("res://scripts/ground_paint.gdshader")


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
	if _queued.has(key) or _slots.has(key):
		return
	_queued[key] = true
	if _relevo.has(key) and not sem_relevo and not _rel_ped.has(key):
		_rel_ped[key] = ResourceLoader.load_threaded_request(_relevo[key]) == OK
	_queue.append(key)


func cancel_all() -> void:
	_queue.clear()
	_queued.clear()


# o bloco saiu do cache: a SubViewport volta para a reserva
func release(key: Vector2i) -> void:
	if _slots.has(key) and not (_stage != 0 and _cur == key):
		_free_slots.append(_slots[key])
		_slots.erase(key)
		while _free_slots.size() > reserva:
			_free_slots.pop_back().vp.queue_free()


# depois de o Android pausar o app, o conteúdo das texturas pode se perder: repinta tudo
func repaint_all() -> Array:
	var keys := _slots.keys()
	for k in keys:
		release(k)
	return keys


func _set_fields(key: Vector2i) -> bool:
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
	var rt := _river_texture(key) if river_chunks.has(key) else null
	for m in _field_mats:
		m.set_shader_parameter("chunk_origin", key)
		m.set_shader_parameter("trees", tv)
		m.set_shader_parameter("tree_seed", ts)
		m.set_shader_parameter("tree_litter", tl)
		m.set_shader_parameter("tree_count", mini(list.size(), MAXT))
		m.set_shader_parameter("has_river", rt != null)
		if rt:
			m.set_shader_parameter("river_field", rt)
	for vp in _field_vps:
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return list.size() > 0


func _slot() -> Dictionary:
	if not _free_slots.is_empty():
		return _free_slots.pop_back()
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vp)
	var r := ColorRect.new()
	r.size = Vector2(SIZE, SIZE)
	var m := ShaderMaterial.new()
	m.shader = _paint_shader
	r.material = m
	vp.add_child(r)
	var s := Sprite2D.new()
	s.centered = false
	vp.add_child(s)
	return {vp = vp, mat = m, rel = s, tela = r}


# imagem do relevo do bloco: null enquanto carrega (o bloco espera a vez, o jogo não para)
var _rel_ped := {}              # Vector2i -> pedido feito
func _rel_pronto(key: Vector2i) -> bool:
	return sem_relevo or not _relevo.has(key) or not _rel_ped.get(key, false) or ResourceLoader.load_threaded_get_status(_relevo[key]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


func _rel_pega(key: Vector2i) -> Texture2D:
	if sem_relevo or not _relevo.has(key):
		return null
	var pediu: bool = _rel_ped.get(key, false)
	_rel_ped.erase(key)
	if pediu and ResourceLoader.load_threaded_get_status(_relevo[key]) == ResourceLoader.THREAD_LOAD_LOADED:
		return ResourceLoader.load_threaded_get(_relevo[key])
	return load(_relevo[key])


var _has_trees := false
var vista := Rect2()            # tela de agora: bloco à vista é pintado de uma vez; os outros, em faixas, uma por quadro, para o jogo não engasgar
const FAIXA := SIZE / 4
var _linha := 0
var sem_relevo := false         # groundtest: só o chão, para pintar o relevo por cima


var _dtm := 0.03
func _process(dt: float) -> void:
	_dtm = lerpf(_dtm, dt, 0.1)
	match _stage:
		0:
			if _queue.is_empty():
				return
			_cur = _queue.pop_front()
			_queued.erase(_cur)
			_has_trees = _set_fields(_cur)
			_stage = 1
		1:
			if not _rel_pronto(_cur):
				return
			var s := _slot()
			var m: ShaderMaterial = s.mat
			m.set_shader_parameter("chunk_origin", _cur)
			m.set_shader_parameter("f_bs", _field_vps[0].get_texture())
			m.set_shader_parameter("f_nc", _field_vps[1].get_texture())
			m.set_shader_parameter("f_lr", _field_vps[2].get_texture())
			m.set_shader_parameter("has_trees", _has_trees)
			s.rel.texture = _rel_pega(_cur)
			_slots[_cur] = s
			_linha = 0
			s.vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
			_pinta_faixa(s)
			_stage = 2
		2:
			if _linha < SIZE:
				_slots[_cur].vp.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
				_pinta_faixa(_slots[_cur])
				return
			_stage = 0
			chunk_ready.emit(_cur, _slots[_cur].vp.get_texture())


func _pinta_faixa(s: Dictionary) -> void:
	# pressa: este bloco ou o próximo da fila (o mais perto) já está chegando na tela. Aparelho lento pinta faixas maiores, para o chão não atrasar
	var perto := vista.grow(100.0)
	var tb := Vector2(SIZE, SIZE)
	var pressa := vista.has_area() and (Rect2(Vector2(_cur), tb).intersects(perto) or (not _queue.is_empty() and Rect2(Vector2(_queue[0]), tb).intersects(perto)))
	var alto := SIZE - _linha if pressa else mini(SIZE - _linha, FAIXA * (1 if _dtm < 0.036 else 2))
	s.mat.set_shader_parameter("band_y", _linha)
	s.mat.set_shader_parameter("band_h", alto)
	s.tela.position = Vector2(0, _linha)
	s.tela.size = Vector2(SIZE, alto)
	_linha += alto
	s.rel.visible = _linha >= SIZE                # o relevo entra por cima, com o bloco completo
	s.vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# Pinta um bloco e devolve a imagem (só para os testes no computador).
func bake_now(key: Vector2i) -> Image:
	request(key)
	while _slots.get(key) == null or _stage != 0:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = _slots[key].vp.get_texture().get_image()
	return img
