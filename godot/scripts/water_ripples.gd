class_name WaterRipples
extends Node2D
# Ondinhas na água (pushWaterRipple/drawWaterRippleField da v508): dois anéis que se abrem e somem.
var ripples: Array = []
var view := Rect2()
var _t0 := Time.get_ticks_msec()


func _ready() -> void:
	z_index = -15


func clock() -> float:
	return (Time.get_ticks_msec() - _t0) * 0.001


func push(x: float, y: float, r: float, strength := 1.0, life := 1.9) -> void:
	if ripples.size() > 260:
		ripples.pop_front()
	ripples.append([x, y, r, clock(), strength, life])


func update(v: Rect2) -> void:
	view = v
	queue_redraw()


static func arc(c: CanvasItem, center: Vector2, rx: float, ry: float, a0: float, a1: float, col: Color) -> void:
	var n := maxi(8, int(rx))
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	c.draw_polyline(pts, col, 1.0, true)


func _draw() -> void:
	var now := clock()
	var keep: Array = []
	for q in ripples:
		var age: float = (now - q[3]) / q[5]
		if age >= 1.0 or age < -0.5:
			continue
		keep.append(q)
		if age <= 0.0:
			continue
		var sx := roundf(q[0])
		var sy := roundf(q[1])
		if sx < view.position.x - 80 or sx > view.end.x + 80 or sy < view.position.y - 40 or sy > view.end.y + 40:
			continue
		for k in 2:
			var a: float = age - k * 0.24
			if a <= 0.0:
				continue
			var r: float = q[2] * (0.6 + 1.7 * a)
			var fade: float = pow(1.0 - minf(1.0, a), 1.6) * q[4]
			arc(self, Vector2(sx, sy + 1), r, r * 0.36, 0.0, TAU, Color(13 / 255.0, 64 / 255.0, 88 / 255.0, 0.20 * fade))
			arc(self, Vector2(sx, sy), r, r * 0.36, 0.0, TAU, Color(228 / 255.0, 248 / 255.0, 242 / 255.0, 0.46 * fade))
	ripples = keep
