# Sombras das nuvens e raios de luar da v508:
# - updateCloudDrift/drawCloudShadows: grade de 1100 x 860 presa às nuvens que anda com o vento; em cada
#   célula, por sorteio fixo (cloudShadowHash), uma das 3 manchas, com alfa 0,5 * (1 - 0,75 * noite) *
#   (0,6 + 0,4 * cobertura) e densidade 0,12 + 0,88 * cobertura;
# - drawMoonbeams: faixas de luar inclinadas pela lua, em 'screen', por cima da cena.
class_name SkyFx
extends Node2D

const CW := 1100.0
const CH := 860.0

var solar: Solar
var view := Rect2()
var wind_speed := 0.0          # windSpeed (km/h) do clima
var wind_direction := 0.0      # windDirection (graus, de onde sopra)
var drift := Vector2.ZERO      # CLOUD_DRIFT_X/Y
var _vel := Vector2.ZERO
var _first := true
var cover_shown := -1.0        # SKY_COVER_SHOWN
var _imgs: Array[Texture2D] = []
var _pool: Array[Sprite2D] = []
var moon_layer: CanvasLayer
var _moon: Node2D
var cam_zoom := 0.7


func _ready() -> void:
	z_index = -15
	for i in 3:
		_imgs.append(load("res://assets/clouds/cs_%d.png" % i))
	moon_layer = CanvasLayer.new()
	moon_layer.layer = 1
	_moon = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_moon.material = m
	_moon.draw.connect(_draw_moon)
	moon_layer.add_child(_moon)


static func hash3(a: int, b: int, c: int) -> float:
	var h := (Insects._imul(a, 374761393) + Insects._imul(b, 668265263) + Insects._imul(c, 2246822519)) & 0xFFFFFFFF
	h = Insects._imul(h ^ (h >> 13), 1274126177)
	return float((h ^ (h >> 16)) & 0xFFFFFFFF) / 4294967295.0


func update(v: Rect2, dt: float) -> void:
	view = v
	var st: Dictionary = solar.state if solar else {}
	# deriva (updateCloudDrift)
	var th := deg_to_rad(wind_direction + 180.0)
	var wv := Vector2(sin(th), -cos(th))
	var sp := minf(70.0, 6.0 + wind_speed * 1.1)
	var d := 0.0 if _first else minf(0.25, dt)
	var k := 1.0 if _first else 1.0 - exp(-d / 3.0)
	_vel += (wv * sp - _vel) * k
	drift += _vel * d
	var target: float = clampf(float(st.get("cloud", 0.0)), 0.0, 1.0)
	if cover_shown < 0.0:
		cover_shown = target
	cover_shown += (target - cover_shown) * (1.0 - exp(-d / 1.5))
	_first = false
	_draw_clouds(st)
	_moon.queue_redraw()


func _draw_clouds(st: Dictionary) -> void:
	var night: float = st.get("nightness", 0.0)
	var cover := cover_shown
	var base := 0.5 * (1.0 - 0.75 * night) * (0.6 + 0.4 * cover)
	var used := 0
	if base > 0.01:
		var density := 0.12 + 0.88 * cover
		var cx := view.position.x
		var cy := view.position.y
		var fx := cx - drift.x
		var fy := cy - drift.y
		var gx0 := int(floor((fx - CW) / CW))
		var gx1 := int(floor((fx + view.size.x + CW) / CW))
		var gy0 := int(floor((fy - CH) / CH))
		var gy1 := int(floor((fy + view.size.y + CH) / CH))
		for gy in range(gy0, gy1 + 1):
			for gx in range(gx0, gx1 + 1):
				var r5 := hash3(gx, gy, 5)
				var vis := clampf((density - r5) / 0.12, 0.0, 1.0)
				if vis <= 0.01:
					continue
				var r1 := hash3(gx, gy, 1)
				var r2 := hash3(gx, gy, 2)
				var r3 := hash3(gx, gy, 3)
				var r4 := hash3(gx, gy, 4)
				var tex := _imgs[int(floor(r2 * _imgs.size()))]
				var sc := 0.75 + r3 * 0.5
				var w := tex.get_width() * sc
				var h := tex.get_height() * sc
				var x := gx * CW + CW * (0.15 + 0.7 * r1) + drift.x
				var y := gy * CH + CH * (0.1 + 0.7 * r4) + drift.y
				if x + w / 2 < cx or x - w / 2 > cx + view.size.x or y + h / 2 < cy or y - h / 2 > cy + view.size.y:
					continue
				while _pool.size() <= used:
					var s := Sprite2D.new()
					s.centered = false
					s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
					add_child(s)
					_pool.append(s)
				var spr := _pool[used]
				used += 1
				spr.visible = true
				spr.texture = tex
				# drawImage(img, round(x - camX - w/2), round(y - camY - h/2), w, h)
				spr.position = Vector2(roundf(x - cx - w / 2) + cx, roundf(y - cy - h / 2) + cy)
				spr.scale = Vector2(sc, sc)
				spr.modulate.a = base * vis
	for i in range(used, _pool.size()):
		_pool[i].visible = false


# drawMoonbeams: em pontos da tela do mundo (vw x vh), aqui multiplicados pelo zoom
func _draw_moon() -> void:
	if solar == null:
		return
	var st: Dictionary = solar.state
	var mv: float = st.get("moonVisibility", 0.0)
	if mv < 0.03:
		return
	var op := minf(1.0, 0.5 * mv * (1.0 - float(st.get("cloud", 0.0)) * 0.5))
	if op <= 0.0:
		return
	var lean := clampf(float(st.get("moonShadowX", 0.0)) * 0.3, -0.3, 0.3)
	var vw := view.size.x
	var vh := view.size.y
	var z := cam_zoom
	var beams := maxi(6, int(floor(vw / 90.0 + 0.5)))
	var c0 := Color8(196, 212, 240)
	var c1 := Color8(180, 198, 228)
	var lum0 := (c0.r + c0.g + c0.b) / 3.0
	var lum1 := (c1.r + c1.g + c1.b) / 3.0
	for i in beams:
		var bx := vw * fmod(i * 0.618034 + 0.07, 1.0)
		var top := -20.0
		var ln := vh * (0.55 + (i % 4) * 0.1)
		var w_top := 24.0 + (i % 3) * 14.0
		var w_bot := w_top * (3.2 + (i % 2) * 0.8)
		var dx := lean * ln + ((i % 3) - 1) * 12.0
		var a0 := op * 0.45
		var a1 := op * 0.15
		# trapézio cortado em 60% para seguir as paradas do degradê
		var pts := []
		for t in [0.0, 0.6, 1.0]:
			var cxx: float = bx + dx * t
			var hw: float = lerpf(w_top, w_bot, t) / 2.0
			pts.append([Vector2(cxx - hw, top + ln * t) * z, Vector2(cxx + hw, top + ln * t) * z])
		var cols := [Color(c0.r * a0, c0.g * a0, c0.b * a0, a0 * lum0), Color(c1.r * a1, c1.g * a1, c1.b * a1, a1 * lum1), Color(0, 0, 0, 0)]
		for s in 2:
			var p := PackedVector2Array([pts[s][0], pts[s][1], pts[s + 1][1], pts[s + 1][0]])
			var c := PackedColorArray([cols[s], cols[s], cols[s + 1], cols[s + 1]])
			_moon.draw_polygon(p, c)
