class_name Mountains
extends Node
# Montanhas da v496/v508 (MTN_DATA, pack LPC Mountains 2, peças de 32 px ampliadas x2): pedra cinza, e as
# cordilheiras norte e leste e a montanha do corredor (forma da antiga marrom) feitas com as peças dela
# (tools/gerar_cordilheira.py),
# 3 patamares e uma escada por patamar. Mapa de níveis por pixel nativo: 0 chão; 1..3 topo; 11..13 parede (sólida);
# 20+i escada i (liga a -> b). O Jin só pisa o topo do próprio nível e as escadas dele; bichos usam o nível 0
# (a montanha inteira é sólida para eles). Com o Jin atrás de um pedaço mais alto, a pedra é redesenhada por cima dele.

const FOOT_W := 14.0
const FOOT_H := 6.0

var player: Node2D
var list: Array = []
var level := 0                   # player.mtnLevel
var ent_player := true           # mtnCollideEnt == player (falso para os bichos)
var _ov: Node2D
var _ov_rects: Array = []        # [Rect2 destino (relativo ao Jin), Rect2 origem, textura]


func _ready() -> void:
	var data: Array = JSON.parse_string(FileAccess.open("res://data/mountains.json", FileAccess.READ).get_as_text())
	for d in data:
		var f := FileAccess.open("res://data/mtn_%s.bin" % d.name, FileAccess.READ)
		var m := {"name": d.name, "x": float(d.x), "y": float(d.y), "s": float(d.s), "w": int(d.w), "h": int(d.h),
			"stairs": d.stairs, "segs": d.segs, "lv": f.get_buffer(f.get_length()).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP),
			"tex": load("res://assets/mountains/%s.png" % d.name)}
		# drawSmartGround (no chão) e drawAmberRootLayers (por cima das sombras, só com o Jin no chão)
		m.ground = _sprite(m, -19)
		m.over = _sprite(m, -12)
		list.append(m)
	_ov = Node2D.new()
	_ov.name = "PedraDaMontanha"
	_ov.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ov.draw.connect(_draw_ov)
	player.add_child(_ov)


func _sprite(m: Dictionary, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = m.tex
	s.centered = false
	s.position = Vector2(m.x, m.y)
	s.scale = Vector2(m.s, m.s)
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	return s


func mtn_at(px: float, py: float, mg: float = 0.0):
	for m in list:
		if px >= m.x - mg and px < m.x + m.w * m.s + mg and py >= m.y - mg and py < m.y + m.h * m.s + mg:
			return m
	return null


func code_in(m, px: float, py: float) -> int:
	if m == null:
		return 0
	var x := int(floor((px - m.x) / m.s))
	var y := int(floor((py - m.y) / m.s))
	if x < 0 or y < 0 or x >= m.w or y >= m.h:
		return 0
	return m.lv[y * m.w + x]


func code(px: float, py: float) -> int:
	return code_in(mtn_at(px, py, 0.0), px, py)


static func level_of(c: int, last: int) -> int:
	if c >= 1 and c <= 3:
		return c
	return 0 if c == 0 else last


static func _passable(m: Dictionary, c: int, L: int, cur: int) -> bool:
	if cur >= 20:
		var s: Dictionary = m.stairs[cur - 20]
		if c == cur:
			return true
		if c >= 20:
			return false
		return c == int(s.b) or c == int(s.a)
	if c == 0:
		return L == 0
	if c <= 3:
		return c == L
	if c >= 20:
		var s2: Dictionary = m.stairs[c - 20]
		return L == int(s2.a) or L == int(s2.b)
	return false


# mtnBlockedAt
func blocked_at(px: float, py: float) -> bool:
	var m = mtn_at(px, py, 24.0)
	if m == null:
		return false
	var cur := 0
	var L := 0
	if ent_player:
		var p := player.global_position
		cur = code_in(m, p.x, p.y)
		L = level_of(cur, level)
	var hw := FOOT_W / 2.0
	for o in [Vector2(0, 0), Vector2(-hw, 0), Vector2(hw, 0), Vector2(-hw, -FOOT_H), Vector2(hw, -FOOT_H)]:
		if not _passable(m, code_in(m, px + o.x, py + o.y), L, cur):
			return true
	return false


func level_update() -> void:
	var p := player.global_position
	level = level_of(code(p.x, p.y), level)


# mtnStairSteer
func stair_steer(v: Vector2) -> Vector2:
	var p := player.global_position
	var m = mtn_at(p.x, p.y, 0.0)
	var c := code_in(m, p.x, p.y)
	if c < 20 or absf(v.y) < 0.3:
		return v
	var s: Dictionary = m.stairs[c - 20]
	var mg := v.length()
	var d := 1.0 if v.y < 0 else -1.0
	return Vector2(float(s.ax) * d * mg + v.x * 0.25, float(s.ay) * d * mg)


func update(view: Rect2) -> void:
	for m in list:
		var on := Rect2(m.x, m.y, m.w * m.s, m.h * m.s).intersects(view.grow(20))
		m.ground.visible = on
		m.over.visible = on and level <= 0
	_build_ov()


# mtnOverlay: trechos de pedra de nível acima do Jin cuja base fica ao sul dos pés, só no retângulo do Jin
func _build_ov() -> void:
	_ov_rects.clear()
	var spr: Sprite2D = player.get("_spr")
	if spr == null:
		_ov.queue_redraw()
		return
	var d := ShadowPass.sprite_draw(spr)
	if d.is_empty():
		_ov.queue_redraw()
		return
	var p := player.global_position
	var wx0: float = roundf(d.L)
	var wy0: float = roundf(d.T)
	var wx1: float = wx0 + roundf(d.w)
	var wy1: float = wy0 + roundf(d.w)
	for m in list:
		var s: float = m.s
		if wx1 < m.x or wx0 > m.x + m.w * s or wy1 < m.y or wy0 > m.y + m.h * s:
			continue
		var c := code_in(m, p.x, p.y)
		var L: int = int(m.stairs[c - 20].b) if c >= 20 else level_of(c, level)
		if L >= 3:
			continue
		var fy: float = (p.y - m.y) / s + 1.0
		var c0 := maxi(0, int(floor((wx0 - m.x) / s)))
		var c1 := mini(m.w - 1, int(floor((wx1 - m.x) / s)))
		var t0 := maxi(0, int(floor((wy0 - m.y) / s)))
		var t1 := mini(m.h, int(ceil((wy1 - m.y) / s)))
		var S: Array = m.segs[L]
		for x in range(c0, c1 + 1):
			var sg: Array = S[x]
			var k := 0
			while k < sg.size():
				var top: int = sg[k]
				var bot: int = sg[k + 1]
				k += 2
				if bot <= fy or bot <= t0 or top >= t1:
					continue
				var a := maxi(top, t0)
				var b := mini(bot, t1)
				_ov_rects.append([Rect2(m.x + x * s - p.x, m.y + a * s - p.y, s, (b - a) * s), Rect2(x, a, 1, b - a), m.tex])
	_ov.queue_redraw()


func _draw_ov() -> void:
	for r in _ov_rects:
		_ov.draw_texture_rect_region(r[2], r[0], r[1])
