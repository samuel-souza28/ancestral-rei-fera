# Reflexos na água da v508:
# - drawWaterReflections: riscos de brilho na água (WATER_REFLECTION_POINTS, 'screen'), mais fortes
#   do lado do sol e pulsando devagar;
# - drawWaterReflectionsFx: árvores, plantas, Jin, patos, aves, grilos, arbustos, coelhos, colmeias e o
#   Júpiter perto da água são redesenhados espelhados abaixo da base, recortados pela máscara da água
#   (células de 8 px, ampliadas com suavização), em meia resolução, ondulando em faixas e com alfa
#   min(0,75; (0,55 + 0,20 * (1 - noite)) * max(0,6; luz ambiente)).
class_name WaterReflections
extends Node2D

const REFL_S := 0.5            # buffer em meia resolução (qualityPrefs.water 'auto')
const KIND_TREE := 0

var water_low := false          # Qualidade água = Baixa: sem reflexos (drawWaterReflections)
var main: Node2D
var river: River
var solar: Solar
var player: Node2D
var game: Node = null
var view := Rect2()
var glints: Node2D
var _points: Array = []
var _group: CanvasGroup
var _mat: ShaderMaterial
var _pool: Array[Sprite2D] = []
var _t0 := Time.get_ticks_msec()
var _items: Array = []


func _ready() -> void:
	var f := FileAccess.open("res://data/refl.json", FileAccess.READ)
	_points = JSON.parse_string(f.get_as_text()).points
	glints = Node2D.new()
	glints.name = "Glints"
	glints.z_index = -16
	var gm := CanvasItemMaterial.new()
	gm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	glints.material = gm
	glints.draw.connect(_draw_glints)
	add_child(glints)
	_group = CanvasGroup.new()
	_group.name = "Mirror"
	_group.z_index = -14
	_group.fit_margin = 0.0
	_group.clear_margin = 4.0
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/water_reflect.gdshader")
	_mat.set_shader_parameter("mask", load("res://assets/refl/water_mask.png"))
	_group.material = _mat
	_group.visible = false
	add_child(_group)


var anim := true    # Animação da água: v510 para a onda dos reflexos e o pulso dos brilhos


func _clock() -> float:
	return (Time.get_ticks_msec() - _t0) * 0.001 if anim else 0.0


# roda depois de tudo (process_priority alto), para copiar o quadro e a posição atuais do Jin
func _process(_dt: float) -> void:
	if main == null:
		return
	view = main._view_rect()
	glints.queue_redraw()
	_update_mirror()


# ---------- riscos de brilho (drawWaterReflections) ----------
func _draw_glints() -> void:
	if solar == null or _points.is_empty():
		return
	var st: Dictionary = solar.state
	var ambient: float = st.get("ambient", 1.0)
	if ambient < 0.06:
		return
	var progress: float = st.get("progress", 0.5)
	var clock := _clock()
	var vw := view.size.x
	var focus_x := view.position.x + vw * (1.0 - progress)
	var span := maxf(220.0, vw * 0.52)
	var dawn := minf(1.0, absf(progress - 0.5) * 2.0)
	var col := Color8(255, 223, 172) if dawn > 0.0 else Color8(191, 239, 228)
	var lum := (col.r + col.g + col.b) / 3.0
	for g in _points:
		var gx: float = g[0]
		var gy: float = g[1]
		var sx := gx - view.position.x
		var sy := gy - view.position.y
		if sx < -24 or sx > vw + 24 or sy < -20 or sy > view.size.y + 20:
			continue
		var focus := exp(-absf(gx - focus_x) / span)
		var pulse := 0.64 + 0.36 * sin(clock * 1.7 + float(g[4]))
		var a: float = (0.20 + 0.32 * focus) * ambient * float(g[5]) * pulse
		if a < 0.018:
			continue
		a *= 0.9
		var half: float = float(g[3]) * 0.5
		var ang: float = g[2]
		var d := Vector2(cos(ang), sin(ang)) * half
		var c := Vector2(roundf(gx), roundf(gy))
		# 'screen' com a cor c e alfa a: dst + a*c*(1 - dst) ~ a*c + dst*(1 - a*lum)
		glints.draw_line(c - d, c + d, Color(col.r * a, col.g * a, col.b * a, a * lum), 0.75 + focus * 0.65, true)


# ---------- seres espelhados (drawWaterReflectionsFx) ----------
func _near_water(x: float, y: float) -> bool:
	return river.zone_at(x, y + 14) <= 3 or river.zone_at(x, y + 34) <= 3 or river.zone_at(x, y + 54) <= 3


func _cand(x: float, y: float) -> bool:
	return x - view.position.x >= -80 and x - view.position.x <= view.size.x + 80 \
		and y - view.position.y >= -80 and y - view.position.y <= view.size.y + 80 and _near_water(x, y)


func _add(x: float, y: float, sprites: Array, w: float = 120.0, h: float = 150.0, chain: bool = true) -> void:
	_items.append([y, x, sprites, w, h, chain])


func _gather() -> void:
	_items.clear()
	# árvores (só a árvore: sem ninhos, sem transparência perto do Jin, sem o brilho das gemas)
	for t in main.visible_trees:
		var tx: float = t.x
		var ty: float = t.y
		if not _cand(tx, ty):
			continue
		var node: Node2D = main._tree_nodes[int(t.i)]
		var list: Array = []
		for c in node.get_children():
			if c is Sprite2D and c.visible and not (c.material is ShaderMaterial and c.material.shader.resource_path.ends_with("amber_glow.gdshader")):
				list.append(c)
		_add(tx, ty, list, float(t.w), float(t.h), false)
	# plantas baixas
	for key in main._plant_nodes:
		for s in main._plant_nodes[key]:
			if not is_instance_valid(s) or not s.get_meta("nw", false):
				continue
			var p: Vector2 = s.position
			if _cand(p.x, p.y):
				_add(p.x, p.y, [s])
	# Jin
	if player:
		var pp: Vector2 = player.global_position
		if _cand(pp.x, pp.y):
			_add(pp.x, pp.y, [player._spr])
	# patos
	if main.ducks:
		for e in main.ducks._pool:
			if e.node.visible and _cand(e.node.position.x, e.node.position.y):
				_add(e.node.position.x, e.node.position.y, [e.spr])
	# aves (espelhadas pelo chão abaixo delas)
	if main.flyers:
		for e in main.flyers._pool:
			if e.node.visible and _cand(e.node.position.x, e.node.position.y):
				_add(e.node.position.x, e.node.position.y, [e.spr])
	# grilos
	if main.small:
		for g in main.small.grilos:
			if g.has("node") and g.node.visible and _cand(g.x, g.y):
				_add(g.x, g.y, [g.spr])
	# arbustos (pela base de ordenação, b.y - 24) e coelhos
	if main.critters:
		for b in main.critters.bushes:
			if b.spr.visible and _cand(b.x, b.y - 24.0):
				_add(b.x, b.y - 24.0, [b.spr])
		for r in main.critters.rabbits:
			if r.spr.visible and _cand(r.x, r.y):
				_add(r.x, r.y, [r.spr])
	# colmeias
	if main.nests:
		for hn in main.nests._hive_nodes:
			var n: Node2D = hn.node
			if n.visible and _cand(n.position.x, n.position.y):
				var l: Array = []
				_sprites_in(n, l)
				_add(n.position.x, n.position.y, l)
	# Júpiter
	if main.jupiter and main.jupiter.visible:
		var jp: Vector2 = main.jupiter.position
		if _cand(jp.x, jp.y):
			_add(jp.x, jp.y, [main.jupiter._spr])
	_items.sort_custom(func(a, b): return a[0] < b[0])


func _sprites_in(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Sprite2D and c.visible:
			out.append(c)
		elif c is Node2D and c.visible:
			_sprites_in(c, out)


func _chain_modulate(s: CanvasItem) -> Color:
	var m := s.modulate
	var p := s.get_parent()
	while p != null and p != main and p is CanvasItem:
		m *= (p as CanvasItem).modulate
		p = p.get_parent()
	return m


func _copy(dst: Sprite2D, src: Sprite2D, fy: float, chain: bool) -> void:
	dst.texture = src.texture
	dst.region_enabled = src.region_enabled
	dst.region_rect = src.region_rect
	dst.centered = src.centered
	dst.offset = src.offset
	dst.flip_h = src.flip_h
	dst.flip_v = src.flip_v
	dst.hframes = src.hframes
	dst.vframes = src.vframes
	dst.frame = src.frame
	dst.material = src.material
	dst.texture_filter = src.texture_filter
	dst.self_modulate = src.self_modulate
	dst.modulate = _chain_modulate(src) if chain else Color(1, 1, 1, src.modulate.a)
	dst.transform = Transform2D(Vector2(1, 0), Vector2(0, -1), Vector2(0, 2.0 * fy)) * src.global_transform


func _update_mirror() -> void:
	var off: bool = solar == null or water_low or (game != null and (game.quality == 0 or game.adaptive_low))
	if not off:
		_gather()
	if off or _items.is_empty():
		_group.visible = false
		return
	var used := 0
	var bx0 := INF
	var bx1 := -INF
	var by0 := INF
	var by1 := -INF
	for it in _items:
		var fy: float = it[0]
		var x: float = it[1]
		var ww: float = it[3]
		var hh: float = it[4]
		bx0 = minf(bx0, x - ww / 2.0)
		bx1 = maxf(bx1, x + ww / 2.0)
		by0 = minf(by0, fy - 4.0)
		by1 = maxf(by1, fy + hh)
		for src in it[2]:
			if not is_instance_valid(src) or src.texture == null:
				continue
			if used >= _pool.size():
				var s := Sprite2D.new()
				_group.add_child(s)
				_pool.append(s)
			var d := _pool[used]
			used += 1
			d.visible = true
			_copy(d, src, fy, it[5])
	for i in range(used, _pool.size()):
		_pool[i].visible = false
	if used == 0:
		_group.visible = false
		return
	_group.visible = true
	var st: Dictionary = solar.state
	var night: float = st.get("nightness", 0.0)
	var ambient: float = st.get("ambient", 1.0)
	var alpha := minf(0.75, (0.55 + 0.20 * (1.0 - night)) * maxf(0.6, ambient))
	# escala da tela: pixels da imagem do mundo por pixel do mundo (dpr * zoom da v508)
	var k := 1.0
	var vp := get_viewport()
	if vp and view.size.x > 0:
		k = float(vp.size.x) / view.size.x
	var bx0s := maxf(view.position.x, floorf(bx0 - 8.0))
	var bx1s := minf(view.end.x, ceilf(bx1 + 8.0))
	var by0s := maxf(view.position.y, by0)
	var by1s := minf(view.end.y, by1)
	var band := maxf(roundf(4.0 * k), ceilf((by1s - by0s) * k / 18.0))
	_mat.set_shader_parameter("alpha", alpha)
	_mat.set_shader_parameter("box", Vector4(bx0s, by0s, bx1s, by1s))
	_mat.set_shader_parameter("clock", _clock())
	_mat.set_shader_parameter("dpr", k)
	_mat.set_shader_parameter("band_b", maxf(1.0, roundf(band * REFL_S)))
	_mat.set_shader_parameter("box_top_dev", (by0s - view.position.y) * k)
