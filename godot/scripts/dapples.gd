class_name Dapples
extends Node2D
# drawCanopyDapples da v508: manchas de luz sob as copas, onde a sombra da própria árvore cobre o chão.
# Posições sorteadas com a mesma semente por árvore; balançam e piscam devagar; somadas à cena.

var shadows: ShadowPass
var solar: Solar
var trees: Array = []
var wind := 0.0
var view := Rect2()
var _spr: Texture2D
var _pts: Array = []           # [x, y, w, h, alfa]
var _t0 := Time.get_ticks_msec()


func _ready() -> void:
	z_index = -13
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_spr = _sprite()


static func _sprite() -> Texture2D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x + 0.5 - 16.0, y + 0.5 - 16.0).length() / 16.0
			var c: Color
			if d <= 0.45:
				c = Color8(255, 237, 180, 255).lerp(Color(255 / 255.0, 231 / 255.0, 157 / 255.0, 0.55), d / 0.45)
			elif d <= 1.0:
				c = Color(255 / 255.0, 231 / 255.0, 157 / 255.0, 0.55).lerp(Color(255 / 255.0, 229 / 255.0, 150 / 255.0, 0.0), (d - 0.45) / 0.55)
			else:
				c = Color(1, 0.9, 0.59, 0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func update(v: Rect2) -> void:
	view = v
	_pts.clear()
	var s: Dictionary = solar.state if solar else {}
	var k: float = s.get("sunbeamOpacity", 0.0)
	if shadows == null or k < 0.03 or s.get("daylight", 0.0) <= 0.02:
		queue_redraw()
		return
	var clk := (Time.get_ticks_msec() - _t0) * 0.001
	var ws := clampf(wind, 0.0, 1.0)
	var sd := shadows.sun_dir()
	var gdx := sd.x
	var gdy := sd.y
	var gk := sd.z
	var ang := atan2(float(s.shadowY), float(s.shadowX))
	var ca := cos(ang)
	var sa := sin(ang)
	for t in trees:
		var tw: float = t.w
		var th: float = t.h
		var x: float = t.x
		var y: float = t.y
		if x < view.position.x - tw or x > view.end.x + tw or y < view.position.y - 80.0 or y > view.end.y + th:
			continue
		var it = shadows.by_tree.get(int(t.get("i", -1)))
		if it == null:
			continue
		var L := th * 0.58 * gk
		var cx := x + gdx * L
		var cy := y + gdy * L
		var major := tw * 0.30
		var minor := tw * 0.30 * maxf(0.3, gdy * gk * 1.4)
		var seed: int = (((int(x) * 73856093) & 0xFFFFFFFF) ^ ((int(y) * 19349663) & 0xFFFFFFFF))
		if seed == 0:
			seed = 1
		var r := [seed]
		var n := 9 + int(floor(_rnd(r) * 5.0))
		var got := 0
		var tr := 0
		while tr < 36 and got < n:
			var rr := sqrt(_rnd(r)) * 0.96
			var th2 := _rnd(r) * 6.283
			var ph := _rnd(r) * 6.283
			var sz := 5.0 + _rnd(r) * 8.0
			var w := 0.7 + _rnd(r) * 1.1
			var u0 := cos(th2) * rr * major
			var vv := sin(th2) * rr * minor
			var bx: float
			var by: float
			if tr & 1:
				bx = x + (_rnd(r) - 0.5) * tw * 0.84
				by = y - th * (0.04 + _rnd(r) * 0.30)
			else:
				bx = cx + u0 * ca - vv * sa
				by = cy + u0 * sa + vv * ca
			tr += 1
			if shadows.cover_one(it, bx, by) < 0.5:
				continue
			got += 1
			var wob := (1.2 + 2.2 * ws) * sin(clk * w + ph)
			var fl := 0.55 + 0.45 * sin(clk * w * 1.7 + ph * 2.0)
			_pts.append([bx + wob - sz, by - sz * 0.6, sz * 2.0, sz * 1.2, minf(1.0, k * 0.42 * fl)])
	queue_redraw()


# o mesmo gerador da v508: seed = imul(seed, 1664525) + 1013904223 (sem sinal)
static func _rnd(r: Array) -> float:
	r[0] = (int(r[0]) * 1664525 + 1013904223) & 0xFFFFFFFF
	return float(r[0]) / 4294967296.0


func _draw() -> void:
	for p in _pts:
		draw_texture_rect(_spr, Rect2(p[0], p[1], p[2], p[3]), false, Color(1, 1, 1, p[4]))
