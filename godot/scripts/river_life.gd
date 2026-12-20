# Leito do rio e peixes da v508:
# - drawRiverBedDecor: algas no fundo (prepareRiverBedDecor; as pedras do leito estão desligadas na
#   v508), cada uma com 16 quadros (algaeRender) e alfa * (1 - 0,45 * noite);
# - drawUnderwaterFish: 36 peixes nadando sob a água (fishNightMotion: à noite mais devagar e mais
#   fundo), com a mancha de sombra embaixo (shadowBlob).
class_name RiverLife
extends Node2D

const ALGAE_FRAMES := 16
const ALGAE_OX := 24
const ALGAE_OY := 30
const ALGAE_W := 48
const ALGAE_H := 36
const ALGAE_CACHE_MAX := 160
const FISH_SEQ := [0, 1, 2, 1]

var player: Node2D
var solar: Solar
var ducks: Ducks
var view := Rect2()
var _bins := {}               # "bx,by" -> [algas]
var _bin := 256.0
var _pal: Array = []
var _cache := {}               # id da alga -> ImageTexture (16 quadros lado a lado)
var _cache_order: Array = []
var _algae_root: Node2D
var _fish_root: Node2D
var _algae_pool: Array[Sprite2D] = []
var _fish: Array = []
var _fish_meta: Array = []
var _fish_tex: Texture2D
var _blob_tex: Texture2D
var _fish_pool: Array = []
var _t0 := Time.get_ticks_msec()


func _ready() -> void:
	z_index = -17
	var j: Dictionary = JSON.parse_string(FileAccess.open("res://data/bed.json", FileAccess.READ).get_as_text())
	_bin = float(j.BIN)
	for p in j.pal:
		var cols: Array = []
		for c in p:
			cols.append(Color(c))
		_pal.append(cols)
	var id := 0
	for it in j.items:
		if it.t != "a":
			continue
		it.id = id
		id += 1
		var key := "%d,%d" % [int(floor(float(it.x) / _bin)), int(floor(float(it.y) / _bin))]
		if not _bins.has(key):
			_bins[key] = []
		_bins[key].append(it)
	var fj: Dictionary = JSON.parse_string(FileAccess.open("res://data/fish.json", FileAccess.READ).get_as_text())
	_fish = fj.fish
	_fish_meta = fj.meta
	_fish_tex = load("res://assets/refl/fish.png")
	_blob_tex = Insects._radial(48, [[0.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.9)], [0.6, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.45)], [1.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.0)]])
	_algae_root = Node2D.new()
	add_child(_algae_root)
	_fish_root = Node2D.new()
	add_child(_fish_root)


var water_anim := true


func _clock() -> float:
	return (Time.get_ticks_msec() - _t0) * 0.001


static func _jround(v: float) -> int:
	return int(floor(v + 0.5))


# algaeRender: os fios da alga, quadro f, desenhados com retângulos de 1-2 px
func _algae_texture(it: Dictionary) -> ImageTexture:
	var img := Image.create(ALGAE_W * ALGAE_FRAMES, ALGAE_H, false, Image.FORMAT_RGBA8)
	var pal: Array = _pal[int(it.p)]
	var lean: float = it.l
	for f in ALGAE_FRAMES:
		var cell := Rect2i(f * ALGAE_W, 0, ALGAE_W, ALGAE_H)
		var th := float(f) / ALGAE_FRAMES * TAU
		for st in it.s:
			var dx: float = st[0]
			var ln: int = int(st[1])
			var ph: float = st[2]
			var amp: float = st[3]
			var thick: bool = int(st[4]) == 1
			var n := maxi(3, ln >> 1)
			for k in range(n + 1):
				var s := float(k) / n
				var ox := lean * ln * s + sin(th + ph - s * 2.3) * amp * pow(s, 1.25)
				var col: Color = pal[mini(3, int(floor(s * 4.0)))]
				var px := _jround(ALGAE_OX + dx + ox)
				var py := _jround(ALGAE_OY - k * 2)
				var r := Rect2i(f * ALGAE_W + px, py, 2 if (thick and s < 0.8) else 1, 2).intersection(cell)
				if r.size.x > 0 and r.size.y > 0:
					img.fill_rect(r, col)
				if k > 1 and k < n and k % 3 == 0:
					var side := 1 if (k / 3) % 2 == 1 else -1
					var r2 := Rect2i(f * ALGAE_W + px + ((2 if thick else 1) if side > 0 else -1), py - 1, 1, 1).intersection(cell)
					if r2.size.x > 0 and r2.size.y > 0:
						img.fill_rect(r2, col)
	return ImageTexture.create_from_image(img)


func _view_radius() -> float:
	return Vector2(view.size.x * 0.5, view.size.y * 0.5).length() + 48.0


func update(v: Rect2) -> void:
	view = v
	var clock := _clock()
	var st: Dictionary = solar.state if solar else {}
	var night: float = st.get("nightness", 0.0)
	var ambient: float = st.get("ambient", 1.0)
	var px: float = player.global_position.x
	var py: float = player.global_position.y
	var vr := _view_radius()
	_update_algae(clock if water_anim else 0.0, night, px, py, vr)   # v510: leito do rio parado com a água sem animação
	_update_fish(clock, night, ambient, px, py, vr)


func _update_algae(clock: float, night: float, px: float, py: float, vr: float) -> void:
	var dim := 1.0 - 0.45 * night
	var r2 := (vr + 40.0) * (vr + 40.0)
	var cx := view.position.x
	var cy := view.position.y
	var bx0 := int(floor((cx - 40.0) / _bin))
	var bx1 := int(floor((cx + view.size.x + 40.0) / _bin))
	var by0 := int(floor((cy - 40.0) / _bin))
	var by1 := int(floor((cy + view.size.y + 60.0) / _bin))
	var t_start := Time.get_ticks_usec()
	var used := 0
	for by in range(by0, by1 + 1):
		for bx in range(bx0, bx1 + 1):
			var list = _bins.get("%d,%d" % [bx, by])
			if list == null:
				continue
			for it in list:
				var x: float = it.x
				var y: float = it.y
				var sx := x - cx
				var sy := y - cy
				if sx < -40 or sx > view.size.x + 40 or sy < -10 or sy > view.size.y + 40 or (x - px) * (x - px) + (y - py) * (y - py) > r2:
					continue
				var tex: ImageTexture = _cache.get(it.id)
				if tex == null:
					# no máximo ~2 ms por quadro gerando algas novas, para não engasgar
					if Time.get_ticks_usec() - t_start > 2000:
						continue
					tex = _algae_texture(it)
					_cache[it.id] = tex
					_cache_order.append(it.id)
					if _cache_order.size() > ALGAE_CACHE_MAX:
						_cache.erase(_cache_order.pop_front())
				var th := fposmod(clock * float(it.r), TAU)
				var f := _jround(th / TAU * ALGAE_FRAMES) % ALGAE_FRAMES
				while _algae_pool.size() <= used:
					var s := Sprite2D.new()
					s.centered = false
					s.region_enabled = true
					s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					_algae_root.add_child(s)
					_algae_pool.append(s)
				var spr := _algae_pool[used]
				used += 1
				spr.visible = true
				spr.texture = tex
				spr.region_rect = Rect2(f * ALGAE_W, 0, ALGAE_W, ALGAE_H)
				spr.position = Vector2(_jround(x) - ALGAE_OX, _jround(y) - ALGAE_OY)
				spr.modulate.a = float(it.a) * dim
	for i in range(used, _algae_pool.size()):
		_algae_pool[i].visible = false


func _fish_motion(fish: Dictionary, clock: float, night: float) -> Dictionary:
	var deep := clampf((night - 0.18) / 0.72, 0.0, 1.0)
	deep = deep * deep * (3.0 - 2.0 * deep)
	var rate: float = float(fish.motionRate) * (1.0 - 0.62 * deep)
	var rng: float = float(fish.range) * (1.0 - 0.38 * deep)
	var vertical: float = float(fish.vertical) * (1.0 - 0.68 * deep)
	var lateral: float = float(fish.lateral) * (1.0 - 0.86 * deep)
	var ph: float = fish.phase
	var angle := ph + clock * rate
	var x: float = float(fish.homeX) + sin(angle) * rng
	var y := ducks.center_y(x) + lateral + sin(angle * 0.7 + ph) * vertical
	var vx := cos(angle) * rng * rate
	var vy := (ducks.center_y(x + 2) - ducks.center_y(x - 2)) * 0.25 * vx + cos(angle * 0.7 + ph) * 0.7 * rate * vertical
	return {"x": x, "y": y, "vx": vx, "vy": vy, "deep": deep}


func _update_fish(clock: float, night: float, ambient: float, px: float, py: float, vr: float) -> void:
	var used := 0
	for fish in _fish:
		if absf(float(fish.homeX) - px) > vr + float(fish.range):
			continue
		var p := _fish_motion(fish, clock, night)
		if (p.x - px) * (p.x - px) + (p.y - py) * (p.y - py) > vr * vr:
			continue
		var dir: int = ducks._facing(fish, p.vx, p.vy, clock)
		var frame: int = FISH_SEQ[int(floor((clock + float(fish.phase)) * 7.2 * (1.0 - 0.62 * p.deep))) % 4]
		var m = _fish_meta[int(fish.species)][dir][frame]
		if m == null:
			continue
		var sc: float = fish.scale
		var w: float = float(m[4]) * sc
		var h: float = float(m[5]) * sc
		var sx: float = p.x
		var sy: float = p.y + float(fish.depthOffset) + p.deep * 22.0
		if sx + w / 2 < view.position.x or sx - w / 2 > view.end.x or sy + h / 2 < view.position.y or sy - h / 2 > view.end.y:
			continue
		while _fish_pool.size() <= used:
			var sh := Sprite2D.new()
			sh.centered = false
			sh.texture = _blob_tex
			sh.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			_fish_root.add_child(sh)
			var spr := Sprite2D.new()
			spr.centered = false
			spr.region_enabled = true
			spr.texture = _fish_tex
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_fish_root.add_child(spr)
			_fish_pool.append([sh, spr])
		var e: Array = _fish_pool[used]
		used += 1
		var shs: Sprite2D = e[0]
		var rx := w * 0.34
		var ry := w * 0.1
		var cxs: float = sx + float(m[6]) * sc
		var cys := sy + h * 0.52
		shs.visible = Solar.lighting
		shs.position = Vector2(_jround(cxs - rx), _jround(cys - ry))
		shs.scale = Vector2(maxf(1.0, _jround(rx * 2)) / 48.0, maxf(1.0, _jround(ry * 2)) / 48.0)
		shs.modulate.a = minf(1.0, 0.2 * (0.66 + 0.34 * ambient))
		var spr: Sprite2D = e[1]
		spr.visible = true
		spr.region_rect = Rect2(m[0], m[1], m[2], m[3])
		spr.position = Vector2(_jround(sx + float(m[6]) * sc - w / 2), _jround(sy + float(m[7]) * sc - h / 2))
		spr.scale = Vector2(maxf(1.0, _jround(w)) / float(m[2]), maxf(1.0, _jround(h)) / float(m[3]))
	for i in range(used, _fish_pool.size()):
		_fish_pool[i][0].visible = false
		_fish_pool[i][1].visible = false
