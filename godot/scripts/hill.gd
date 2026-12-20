class_name Hill
extends Node
# Colina da saída leste (HILL da v508): base de pedra e gramado próprio montados uma vez (exportados da v508),
# dois níveis do Jin (0 = chão em volta, 1 = patamares e escadas; troca só pela escada de baixo),
# colisão por nível, escadas que guiam o passo, blocos de pedra ordenados pela base que cobrem o Jin,
# Jin no chão escondido pixel a pixel pela pedra mais ao sul que os pés (drawPlayerHillOccluded),
# pedra da frente da escada por cima do Jin e a sombra projetada pelo sol.

const FOOT_W := 14.0
const FOOT_H := 6.0

var ysort: Node2D
var player: Node2D
var shadows: ShadowPass
var ox := 0.0
var oy := 0.0
var W := 0
var H := 0
var data: Dictionary
var flags := PackedByteArray()   # 1 M, 2 O, 4 G, 8 R, 16 região de trás, 32 frente (FRONT8)
var rows: Array = []
var stairs := {}                 # patamar -> [PackedVector2Array]
var col_top: Array = []
var col_bot: Array = []
var bottom_stair := 3
var front_margin := 40.0
var level := -1                  # player.hillLevel (-1 = ainda não definido)
var collide_level := 1           # hillCollideLevel
var _ground_grass: Sprite2D
var _ground_base: Sprite2D
var _over_grass: Sprite2D
var _over_base: Sprite2D
var _blocks: Array = []
var _stair_spr: Sprite2D
var _stair_ov := {}
var _occ_tex: Texture2D
var _shadow_spr: Sprite2D
var _shadow_key := ""
var _sil: Image


func _ready() -> void:
	data = JSON.parse_string(FileAccess.open("res://data/hill.json", FileAccess.READ).get_as_text())
	ox = float(data.ox)
	oy = float(data.oy)
	W = int(data.w)
	H = int(data.h)
	rows = data.rows
	col_top = data.colTop
	col_bot = data.colBot
	bottom_stair = int(data.behind.bottomStair)
	front_margin = float(data.behind.frontMargin)
	for t in data.stairs:
		var polys := []
		for poly in data.stairs[t]:
			var pv := PackedVector2Array()
			for q in poly:
				pv.append(Vector2(q[0], q[1]))
			polys.append(pv)
		stairs[int(t)] = polys
	var f := FileAccess.open("res://data/hill_flags.bin", FileAccess.READ)
	flags = f.get_buffer(f.get_length()).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	_occ_tex = load("res://assets/hill/occ.png")
	var grass: Texture2D = load("res://assets/hill/grass.png")
	var base: Texture2D = load("res://assets/hill/base.png")
	# no chão (drawSmartGround) e de novo por cima das sombras (drawAmberRootLayers: a pedra cobre as sombras;
	# o gramado só com o Jin no chão, para a sombra dele aparecer no patamar)
	_ground_grass = _sprite(grass, -19)
	_ground_base = _sprite(base, -19)
	_over_grass = _sprite(grass, -12)
	_over_base = _sprite(base, -12)
	var base_r: Texture2D = load("res://assets/hill/baseR.png")
	for b in data.blocks:
		var s := Sprite2D.new()
		s.texture = base_r
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2(b[0], b[1], b[3], b[4])
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = Vector2(ox + b[0], oy + b[2])      # ordena pela base do trecho
		s.offset = Vector2(0, float(b[1]) - float(b[2]))
		s.visible = false
		ysort.add_child(s)
		_blocks.append({"spr": s, "x": ox + b[0], "y": oy + b[1], "base": oy + b[2], "w": float(b[3]), "h": float(b[4])})
	for t in data.stairOv:
		var o: Array = data.stairOv[t]
		_stair_ov[int(t)] = {"tex": load("res://assets/hill/stair_%s.png" % t), "x": float(o[0]), "y": float(o[1]), "w": float(o[2]), "h": float(o[3])}
	_stair_spr = Sprite2D.new()
	_stair_spr.centered = false
	_stair_spr.region_enabled = true
	_stair_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stair_spr.visible = false
	player.add_child(_stair_spr)
	_sil = (load("res://assets/hill/sil_half.png") as Texture2D).get_image()
	if _sil.is_compressed():
		_sil.decompress()
	_sil.convert(Image.FORMAT_RGBA8)
	if shadows:
		_shadow_spr = Sprite2D.new()
		_shadow_spr.centered = false
		_shadow_spr.z_index = 1           # por cima das máscaras das árvores e dos bichos no quadro das sombras
		_shadow_spr.visible = false
		shadows.add_vp_node(_shadow_spr)


func _sprite(tex: Texture2D, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = Vector2(ox, oy)
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	return s


func _flag(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= W or y >= H:
		return 0
	return flags[y * W + x]


# hillMaskAt: 0 fora, 1 colina, 2 colina na faixa/caminho por trás
func mask_at(px: float, py: float) -> int:
	var f := _flag(int(floor(px - ox)), int(floor(py - oy)))
	if not (f & 1):
		return 0
	return 2 if f & 2 else 1


func _ground_blocked(px: float, py: float) -> bool:
	var fl := px - ox - FOOT_W / 2.0
	var fr := px - ox + FOOT_W / 2.0
	var ft := py - oy - FOOT_H
	var fb := py - oy
	if fr <= 0 or fl >= W or fb <= 0 or ft >= H:
		return false
	for y in range(maxi(0, int(floor(ft))), mini(H, int(ceil(fb)))):
		var o := y * W
		for x in range(maxi(0, int(floor(fl))), mini(W, int(ceil(fr)))):
			if flags[o + x] & 4:
				return true
	return false


func _rows_blocked(px: float, py: float) -> bool:
	var fl := px - ox - FOOT_W / 2.0
	var fr := px - ox + FOOT_W / 2.0
	var ft := py - oy - FOOT_H
	var fb := py - oy
	if fr <= 0 or fl >= W or fb <= 0 or ft >= H:
		return false
	for yy in range(maxi(0, int(floor(ft))), mini(H, int(ceil(fb)))):
		var runs = rows[yy]
		if runs == null:
			continue
		for r in runs:
			if r[0] < fr and r[1] > fl:
				return true
	return false


# hillBlockedAt (pelo hillCollideLevel)
func blocked_at(px: float, py: float) -> bool:
	if collide_level == 0:
		return _ground_blocked(px, py)
	return _rows_blocked(px, py)


# groundCreatureFree: bicho de chão não fica em cima da colina
func creature_free(px: float, py: float) -> bool:
	return mask_at(px, py) == 0 and not _ground_blocked(px, py)


func stairs_tier(px: float, py: float) -> int:
	var lx := px - ox
	var ly := py - oy
	if lx < 0 or ly < 0 or lx > W or ly > H:
		return -1
	for t in stairs:
		for poly in stairs[t]:
			if Geometry2D.is_point_in_polygon(Vector2(lx, ly), poly):
				return t
	return -1


# hillLevelUpdate
func level_update() -> void:
	var p := player.global_position
	var m := mask_at(p.x, p.y - 1.0)
	if level < 0:
		level = 1 if m == 1 else (1 if m == 2 and not _rows_blocked(p.x, p.y) else 0)
		return
	if level == 0:
		if stairs_tier(p.x, p.y) == bottom_stair:
			level = 1
	elif m == 0:
		level = 0


# hillStairSteer: na escada, para cima/baixo segue a inclinação dos degraus
func stair_steer(v: Vector2) -> Vector2:
	var p := player.global_position
	var t := stairs_tier(p.x, p.y)
	if t < 0 or absf(v.y) < 0.3 or level == 0:
		return v
	var poly: PackedVector2Array = stairs[t][0]
	var a := poly[3] - poly[0]
	var d := 1.0 if v.y > 0 else -1.0
	return a.normalized() * v.length() * d


# hillFootAt / hillNear (contorno por coluna de 2 px)
func foot_at(x: float, y: float) -> bool:
	var c := int(floor((x - ox) / 2.0))
	if c < 0 or c >= col_top.size():
		return false
	var t: float = col_top[c]
	if t < 0:
		return false
	var ly := y - oy
	return ly >= t and ly <= float(col_bot[c])


func near(x: float, y: float) -> bool:
	return foot_at(x, y) or foot_at(x - 40, y) or foot_at(x + 40, y) or foot_at(x, y - 40) or foot_at(x - 30, y - 34) \
		or foot_at(x + 30, y - 34) or foot_at(x - 40, y + 8) or foot_at(x + 40, y + 8) or foot_at(x, y + 8)


func footprint_hit(x: float, y: float, m: float = 0.0) -> bool:
	return x >= ox - m and x <= ox + W + m and y >= oy - m and y <= oy + H + m


func update(view: Rect2) -> void:
	var on := Rect2(ox, oy, W, H).intersects(view.grow(40))
	_ground_grass.visible = on
	_ground_base.visible = on
	_over_base.visible = on
	_over_grass.visible = on and level == 0
	var p := player.global_position
	var g0 := level == 0
	var st := stairs_tier(p.x, p.y) if level == 1 else -1
	var sx0 := 0.0
	var sx1 := -1.0
	var sy0 := 0.0
	var sy1 := -1.0
	if st > 0:
		var poly: PackedVector2Array = stairs[st][0]
		var r := Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			r = r.expand(q)
		sx0 = ox + r.position.x - 100
		sx1 = ox + r.end.x + 100
		sy0 = oy + r.position.y - 12
		sy1 = oy + r.end.y + 12
	var jx0 := p.x - 90
	var jx1 := p.x + 90
	var jy0 := p.y - 230
	var jy1 := p.y + 30
	for b in _blocks:
		var s: Sprite2D = b.spr
		var vis: bool = on and not (b.x > view.end.x or b.x + b.w < view.position.x or b.y > view.end.y or b.y + b.h < view.position.y)
		if vis and g0 and b.x < jx1 and b.x + b.w > jx0 and b.y < jy1 and b.y + b.h > jy0:
			vis = false
		if vis and st > 0 and b.x < sx1 and b.x + b.w > sx0 and b.base > sy0 and b.y < sy1:
			vis = false
		s.visible = vis
	_update_jin(on, st)
	_update_shadow(on)


# drawPlayerHillOccluded (no shader do Jin) e drawStairFrontRock
func _update_jin(on: bool, st: int) -> void:
	var spr: Sprite2D = player.get("_spr")
	if spr == null:
		return
	var m := spr.material as ShaderMaterial
	var d := ShadowPass.sprite_draw(spr)
	var near_hill := on and not d.is_empty() and Rect2(d.L, d.T, d.w, d.h).intersects(Rect2(ox, oy, W, H))
	if m:
		var occ := near_hill and level == 0
		m.set_shader_parameter("hill_on", occ)
		if occ:
			var p := player.global_position
			var F := roundf(p.y - oy)
			var fx := int(roundf(p.x - ox))
			var fr := false
			if F >= 1 and F <= H and fx >= 0 and fx < W:
				fr = (_flag(fx, int(F) - 1) & (16 | 2)) != 0
			m.set_shader_parameter("hill_tex", _occ_tex)
			m.set_shader_parameter("hill_origin", Vector2(ox, oy))
			m.set_shader_parameter("hill_size", Vector2(W, H))
			m.set_shader_parameter("hill_feet", F)
			m.set_shader_parameter("hill_front", fr)
	_stair_spr.visible = false
	if near_hill and level == 1 and st > 0 and _stair_ov.has(st):
		var o: Dictionary = _stair_ov[st]
		var jr := Rect2(roundf(d.L) - 2, roundf(d.T) - 2, roundf(d.w) + 4, roundf(d.w) + 4)
		var orr := Rect2(ox + o.x, oy + o.y, o.w, o.h)
		var i := jr.intersection(orr)
		if i.has_area():
			_stair_spr.texture = o.tex
			_stair_spr.region_rect = Rect2(i.position - orr.position, i.size)
			_stair_spr.position = i.position - player.global_position
			_stair_spr.visible = true


# sombra da colina pelo sol (hillCastShadowCanvas), em meia resolução, desenhada no quadro das sombras
func _update_shadow(on: bool) -> void:
	if _shadow_spr == null:
		return
	var day := shadows._alpha > 0.0 and shadows._view_spr.visible
	if not (on and day):
		_shadow_spr.visible = false
		return
	var L := 172.0 * shadows._k
	var dx := shadows._dx * L
	var dy := shadows._dy * L
	var key := "%d,%d" % [int(round(dx / 3.0)), int(round(dy / 3.0))]
	if key != _shadow_key:
		_shadow_key = key
		var pad := int(ceil(maxf(absf(dx), absf(dy)))) + 4
		var hw := _sil.get_width()
		var hh := _sil.get_height()
		var hp := int(ceil(pad * 0.5))
		var img := Image.create(hw + hp * 2, hh + hp * 2, false, Image.FORMAT_RGBA8)
		for i in 25:
			var t := i / 24.0
			img.blend_rect(_sil, Rect2i(0, 0, hw, hh), Vector2i(int(round((pad + dx * t) * 0.5)) - (pad - hp), int(round((pad + dy * t) * 0.5)) - (pad - hp)))
		_shadow_spr.texture = ImageTexture.create_from_image(img)
		_shadow_spr.position = Vector2(ox - hp * 2, oy - hp * 2)
		_shadow_spr.scale = Vector2(2, 2)
	_shadow_spr.visible = true
