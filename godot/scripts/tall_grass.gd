# Capim alto interativo da v508 (05/12): 1963 tufos nas mesmas posições (tgBuild, semente 88411),
# ordenados por Y com o Jin, inclinando com o vento, empurrados pelo Jin e voltando por mola;
# correndo, o Jin pisoteia (o tufo abaixa e volta a crescer em 2,6 s).
class_name TallGrass
extends Node

const TW := 30.0
const TH := 50.0
const PAD := 16.0
const MAXB := 14.0
const PUSH_R := 30.0
const BIN := 500

var arquivo := "res://data/tallgrass.json"
var ysort: Node2D
var player: Node2D
var wind_speed := 0.0           # km/h, do clima real (0 sem internet, como na v508)
var wind_direction := 0.0
var _tufts: Array = []          # {x, y, v, ph, bend, vel, flat, node}
var _bins := {}                 # Vector2i -> [índices]
var _live := {}                 # índice -> Sprite2D
var _tex: Array[Texture2D] = []
var _mat: ShaderMaterial
var _clock := 0.0
var anim := true               # Animação das plantas


func _ready() -> void:
	var f := FileAccess.open(arquivo, FileAccess.READ)
	var j: Dictionary = JSON.parse_string(f.get_as_text())
	for i in 7:
		_tex.append(load("res://assets/tallgrass/v%d.png" % i))
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/tallgrass.gdshader")
	for t in j.tufts:
		poe_tufo(t)


func poe_tufo(t: Array) -> void:
	var i := _tufts.size()
	_tufts.append({x = float(t[0]), y = float(t[1]), v = int(t[2]), ph = float(t[3]), bend = 0.0, vel = 0.0, flat = 0.0, e = float(t[4]) if t.size() > 4 else 1.0})
	var key := Vector2i(int(floor(t[0] / BIN)), int(floor(t[1] / BIN)))
	if not _bins.has(key):
		_bins[key] = []
	_bins[key].append(i)


func limpa() -> void:
	for i in _live:
		if is_instance_valid(_live[i]):
			_live[i].queue_free()
	_live.clear()


func _wind_target(t: Dictionary, clk: float) -> float:
	var ws := clampf(wind_speed / 30.0, 0.0, 1.0)
	var d := -sin(wind_direction * PI / 180.0)
	if d == 0.0:
		d = 1.0
	return d * ws * 4.5 + (1.0 + 3.2 * ws) * sin(clk * (1.25 + 1.3 * ws) - t.x * 0.045 + t.y * 0.01 + t.ph * 0.35)


func update(view: Rect2, dt: float) -> void:
	if anim:
		_clock += dt
	dt = minf(0.05, dt)
	var x0 := view.position.x - 40.0
	var x1 := view.end.x + 40.0
	var y0 := view.position.y - 8.0
	var y1 := view.end.y + TH * 1.8 + 8.0
	var want := {}
	for by in range(int(floor(y0 / BIN)), int(floor(y1 / BIN)) + 1):
		for bx in range(int(floor(x0 / BIN)), int(floor(x1 / BIN)) + 1):
			var key := Vector2i(bx, by)
			if not _bins.has(key):
				continue
			for i in _bins[key]:
				var t: Dictionary = _tufts[i]
				if t.y < y0 or t.y > y1 or t.x < x0 or t.x > x1:
					continue
				want[i] = true
	for i in _live.keys():
		if not want.has(i):
			if is_instance_valid(_live[i]):
				_live[i].queue_free()
			_live.erase(i)
	var px: float = player.global_position.x if player else -1e9
	var py: float = player.global_position.y if player else -1e9
	var hill = player.get("hill") if player else null
	if hill != null and hill.level > 0:   # tallGrassQueue: só empurra o capim com o Jin no chão
		px = -1e9
		py = -1e9
	var pmov: bool = player != null and player.moving
	var prun: bool = pmov and player.running
	for i in want:
		var t: Dictionary = _tufts[i]
		var tgt := _wind_target(t, _clock)
		var dx: float = t.x - px
		var dy: float = (t.y - py) * 1.7
		var dd := sqrt(dx * dx + dy * dy)
		if dd < PUSH_R:
			var s := 1.0 if dx > 1.5 else (-1.0 if dx < -1.5 else (1.0 if t.ph > 3.14 else -1.0))
			tgt += s * (1.0 - dd / PUSH_R) * 13.0
			if prun and Vector2(dx, (t.y - py) * 1.2).length() < 16.0 and t.flat < 0.35:
				t.flat = 1.0
		if dt > 0.0:
			t.vel += (70.0 * (tgt - t.bend) - 7.0 * t.vel) * dt
			t.bend += t.vel * dt
			if t.flat > 0.0:
				t.flat = maxf(0.0, t.flat - dt / 2.6)
		t.bend = clampf(t.bend, -MAXB, MAXB)
		var spr: Sprite2D = _live.get(i)
		if spr == null:
			spr = Sprite2D.new()
			spr.texture = _tex[t.v]
			spr.material = _mat
			spr.region_enabled = true
			spr.region_rect = Rect2(0, 0, TW + PAD * 2.0, TH)
			spr.centered = false
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.position = Vector2(t.x, t.y)
			ysort.add_child(spr)
			_live[i] = spr
		# drawTallGrassTuft: altura encolhe quando pisoteado; base 2 px abaixo do ponto
		var sh := 1.0 - 0.55 * (minf(1.0, t.flat * 1.6) if t.flat > 0.0 else 0.0)
		var dh := maxf(6.0, roundf(TH * sh))
		spr.scale = Vector2(1.0, dh / TH) * float(t.e)
		spr.offset = Vector2(roundf(t.x - TW / 2.0 - PAD) - t.x, (roundf(t.y - dh + 2.0) - t.y) / (dh / TH))
		spr.self_modulate = Color((roundf(t.bend) + 16.0) / 32.0, 0, 0, 1)
