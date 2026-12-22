# Chuva e tempestade da v508, por cima da cena (depois da luz das árvores de âmbar):
# - stormTick/drawStorm: com chuva forte ou tempestade, de tempos em tempos um clarão; na tempestade,
#   metade das vezes um raio cai num ponto da tela (luz fria no chão, halo e o traço);
# - drawWeatherFx: gotas (folha de 18 variações x 3 direções) caindo na intensidade do clima;
# - drawStormFlash: o céu pisca duas vezes.
# Tudo em pontos da tela do mundo (vw x vh), aqui multiplicados pelo zoom da câmera.
class_name WeatherFx
extends CanvasLayer

const RAIN_CELL := 24.0
const RAIN_COLS := 18
const TIERS := {"fraca": {"n": 70, "speed": 300.0, "alpha": 0.6, "sc": 0.8},
	"forte": {"n": 190, "speed": 430.0, "alpha": 0.76, "sc": 0.92},
	"tempestade": {"n": 340, "speed": 570.0, "alpha": 0.9, "sc": 1.05}}
const STORM_CODES := [95, 96, 97, 98, 99]
const RAIN_CODES := [51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82]
const RAIO_CELL := 80.0
const RAIO_AX := 40.0
const RAIO_AY := 69.0
const RAIO_SC := 4.0
const RAIO_MS := [60, 70, 70, 80, 90, 110]

var solar: Solar
var player: Node2D
var game: Node = null
var view := Rect2()
var cam_zoom := 0.7
var _rain_tex: Texture2D
var _raio: Texture2D
var _moon: Texture2D
var _drops: Array = []
var seco := false               # acima das nuvens (pico da Torre): não chove
var _tier := ""
var _t0 := Time.get_ticks_msec()
var _light: Node2D
var _halo: Node2D
var _bolt: Node2D
var _bolt_add: Node2D
var _rain: Node2D
var _flash: Node2D
var storm := {"next": -1.0, "tier": "", "ev": null}


func _ready() -> void:
	layer = 3
	_rain_tex = load("res://assets/clouds/rain.png")
	_raio = load("res://assets/clouds/raio.png")
	_moon = load("res://assets/clouds/moonlight.png")
	_light = _layer(CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA, _draw_light)
	_halo = _layer(CanvasItemMaterial.BLEND_MODE_ADD, _draw_halo)
	_bolt = _layer(CanvasItemMaterial.BLEND_MODE_MIX, _draw_bolt)
	_bolt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bolt_add = _layer(CanvasItemMaterial.BLEND_MODE_ADD, _draw_bolt_add)
	_bolt_add.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rain = _layer(CanvasItemMaterial.BLEND_MODE_MIX, _draw_rain)
	_flash = _layer(CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA, _draw_flash)


func _layer(blend: int, fn: Callable) -> Node2D:
	var n := Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = blend
	n.material = m
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.draw.connect(fn)
	add_child(n)
	return n


func clock() -> float:
	return (Time.get_ticks_msec() - _t0) * 0.001


# weatherRainTier
func rain_tier() -> String:
	if solar == null or seco:
		return ""
	var code := solar.weather_code
	if code in STORM_CODES:
		return "tempestade"
	if solar.precip >= 2.5 or code in [65, 67, 75, 82, 86]:
		return "forte"
	if code in RAIN_CODES or solar.precip > 0.0:
		return "fraca"
	return ""


func update(v: Rect2) -> void:
	view = v
	_storm_tick()
	for n in [_light, _halo, _bolt, _bolt_add, _rain, _flash]:
		n.queue_redraw()


func _storm_tick() -> void:
	var t := clock()
	if storm.ev != null and t - float(storm.ev.t0) > 1.2:
		storm.ev = null
	var tier := rain_tier()
	if tier != "tempestade" and tier != "forte":
		storm.tier = ""
		storm.next = -1.0
		return
	if storm.tier != tier:
		storm.tier = tier
		_schedule(tier)
	if storm.ev == null and t >= storm.next:
		_storm_start(tier)
		_schedule(tier)


func _schedule(tier: String) -> void:
	storm.next = clock() + (10.0 + randf() * 14.0 if tier == "tempestade" else 30.0 + randf() * 30.0)


func _storm_start(tier: String) -> void:
	var bolt := tier == "tempestade" and randf() < 0.5
	var ev := {"t0": clock(), "bolt": false, "sheet": 0 if randf() < 0.5 else 1, "x": 0.0, "y": 0.0, "peak": 0.75 + randf() * 0.25}
	if bolt:
		for i in 16:
			var x := view.position.x + view.size.x * (0.12 + randf() * 0.76)
			var y := view.position.y + view.size.y * (0.5 + randf() * 0.38)
			if player == null or absf(x - player.global_position.x) >= 160.0:
				ev.x = x
				ev.y = y
				ev.bolt = true
				break
	if not ev.bolt:
		ev.peak = 0.45 + randf() * 0.3
	storm.ev = ev


func _raio_frame(age: float) -> int:
	var acc := 0.0
	for f in RAIO_MS.size():
		acc += RAIO_MS[f] / 1000.0
		if age < acc:
			return f
	return -1


func _night() -> float:
	return float(solar.state.get("nightness", 0.0)) if solar else 0.0


func _bolt_info() -> Dictionary:
	var ev = storm.ev
	if ev == null or not ev.bolt:
		return {}
	var f := _raio_frame(clock() - float(ev.t0))
	if f < 0:
		return {}
	var x: float = (ev.x - view.position.x) * cam_zoom
	var y: float = (ev.y - view.position.y) * cam_zoom
	var D := RAIO_CELL * RAIO_SC * cam_zoom
	var dst := Rect2(roundf((ev.x - view.position.x) - RAIO_AX * RAIO_SC) * cam_zoom, roundf((ev.y - view.position.y) - RAIO_AY * RAIO_SC) * cam_zoom, D, D)
	return {"f": f, "x": x, "y": y, "dst": dst, "row": int(ev.sheet) * 2, "peak": float(ev.peak), "strong": 1.0 if (f >= 1 and f <= 3) else 0.5}


func _draw_light() -> void:
	var b := _bolt_info()
	if b.is_empty():
		return
	var night := _night()
	var lr := (150.0 + 70.0 * night) * (0.4 if b.f == 0 else 1.0) * cam_zoom
	var a := minf(1.0, (0.3 + 0.55 * night) * b.strong * b.peak)
	# 'screen' aproximado em pré-multiplicado
	_light.draw_texture_rect(_moon, Rect2(b.x - lr, b.y - lr * 0.42, lr * 2.0, lr * 0.84), false, Color(a, a, a, a * 0.85))


func _draw_halo() -> void:
	var b := _bolt_info()
	if b.is_empty():
		return
	var a := minf(1.0, (0.55 + 0.4 * _night()) * b.peak)
	_halo.draw_texture_rect_region(_raio, b.dst, Rect2(b.f * RAIO_CELL, (b.row + 1) * RAIO_CELL, RAIO_CELL, RAIO_CELL), Color(1, 1, 1, a))


func _draw_bolt() -> void:
	var b := _bolt_info()
	if b.is_empty():
		return
	_bolt.draw_texture_rect_region(_raio, b.dst, Rect2(b.f * RAIO_CELL, b.row * RAIO_CELL, RAIO_CELL, RAIO_CELL))


func _draw_bolt_add() -> void:
	var b := _bolt_info()
	var night := _night()
	if b.is_empty() or night <= 0.05:
		return
	_bolt_add.draw_texture_rect_region(_raio, b.dst, Rect2(b.f * RAIO_CELL, b.row * RAIO_CELL, RAIO_CELL, RAIO_CELL), Color(1, 1, 1, 0.5 * night))


func _draw_rain() -> void:
	var tier := rain_tier()
	if tier == "":
		_drops.clear()
		_tier = ""
		return
	var cfg: Dictionary = TIERS[tier]
	if _tier != tier:
		_tier = tier
		_drops.clear()
		for i in int(cfg.n):
			_drops.append([randf(), randf(), 0.75 + randf() * 0.5, randi() % RAIN_COLS, randf()])
	var ws := solar.wind_speed if solar else 0.0
	var wind := clampf(ws / 40.0, 0.0, 1.0)
	var th := deg_to_rad((solar.wind_direction if solar else 0.0) + 180.0)
	var dir := 1.0 if sin(th) >= 0.0 else -1.0
	var slant := wind * 0.5
	var diagonal := wind >= 0.12
	var row := (1 if dir > 0 else 0) if diagonal else 2
	var stride := 2 if (game != null and game.adaptive_low) else 1
	var vw := view.size.x
	var vh := view.size.y
	var t := clock()
	var col := Color(1, 1, 1, float(cfg.alpha))
	var di := 0
	while di < _drops.size():
		var d: Array = _drops[di]
		di += stride
		var sp: float = float(cfg.speed) * d[2]
		var travel := t * sp
		var s: float = float(cfg.sc) * (0.85 + d[4] * 0.3)
		var size := RAIN_CELL * s
		var y := fposmod(d[1] * vh + travel, vh + 40.0) - 20.0
		var x := fposmod(d[0] * vw + (dir * travel * slant if diagonal else 0.0), vw + 40.0) - 20.0
		var dst := Rect2(roundf(x - size / 2) * cam_zoom, roundf(y - size / 2) * cam_zoom, roundf(size) * cam_zoom, roundf(size) * cam_zoom)
		_rain.draw_texture_rect_region(_rain_tex, dst, Rect2(d[3] * RAIN_CELL, row * RAIN_CELL, RAIN_CELL, RAIN_CELL), col)


func _draw_flash() -> void:
	var ev = storm.ev
	if ev == null:
		return
	var a := clock() - float(ev.t0)
	var k := 0.0
	if a < 0.07:
		k = 1.0
	elif a < 0.13:
		k = 0.2
	elif a < 0.55:
		k = 0.8 * (1.0 - (a - 0.13) / 0.42)
	if k <= 0.0:
		return
	var amax: float = float(ev.peak) * (1.0 if ev.bolt else 0.7) * (0.12 + 0.18 * _night())
	var al := minf(0.3, amax * k)
	var c := Color8(200, 222, 255)
	var lum := (c.r + c.g + c.b) / 3.0
	_flash.draw_rect(Rect2(Vector2.ZERO, view.size * cam_zoom), Color(c.r * al, c.g * al, c.b * al, al * lum))
