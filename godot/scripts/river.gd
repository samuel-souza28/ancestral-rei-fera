# Rio da v508: blocos de 512 com a margem (areia e terra úmida), 4 quadros de água a 6 por segundo
# e a espuma em 6 quadros que se misturam devagar (período de 3,2 s). As imagens foram tiradas da
# própria v508 (riverBuildChunk). As zonas de profundidade valem para andar: fundo bloqueia, raso deixa lento.
class_name River
extends Node2D

const CHUNK := 512
var water_fps := 6.0            # waterFrameRate(): Qualidade água baixa 3, alta 12, outras 6
const FOAM_PERIOD := 3.2        # RIVER_FOAM_PERIOD
const RIVER_W := 7835
const RIVER_H := 4600
const WALK_FACTOR := [0.42, 0.42, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.0]
const FOOT_W := 14.0
const FOOT_H := 6.0

var night := 0.0                # 0 dia, 1 noite (vem da luz do dia, quando ela existir)
var _meta := {}                 # Vector2i -> dicionário do bloco
var _nodes := {}                # Vector2i -> {root, water, foam_a, foam_b, frames, foam}
var _loading := {}              # caminho -> true
var _zones := PackedByteArray()
var _logs: Array = []
var _bridges: Array = []
var _bridge_ax := 0.5
var _bridge_ay := -0.866
var _clock := 0.0
var anim := true               # Animação da água
# rio novo (amostra, 0.9.28): margem alta, fundo e passagem rasa; feito por tools/rio
var _novo := {}                 # Vector2i -> true (blocos com água nova)
var _novo_nos := {}             # Vector2i -> {no, mat}
var _novo_jan := Rect2i()       # blocos em que o desenho antigo não entra
var _novo_mis := []             # x dos blocos de emenda
var _fundo: Texture2D
var _ruido: Texture2D
var _sh_agua: Shader
var _sh_funde: Shader


func _ready() -> void:
	var f := FileAccess.open("res://data/river_meta.json", FileAccess.READ)
	var m: Dictionary = JSON.parse_string(f.get_as_text())
	for c in m.chunks:
		_meta[Vector2i(int(c.x), int(c.y))] = c
	var zf := FileAccess.open("res://data/river_zones.bin", FileAccess.READ)
	_zones = zf.get_buffer(zf.get_length()).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var wf := FileAccess.open("res://data/river_walk.json", FileAccess.READ)
	var w: Dictionary = JSON.parse_string(wf.get_as_text())
	_logs = w.LOGS
	_bridges = w.BRIDGES
	_bridge_ax = w.BRIDGE_AX
	_bridge_ay = w.BRIDGE_AY
	var nj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rio/rio.json"))
	for c in nj.agua:
		_novo[Vector2i(int(c[0]), int(c[1]))] = true
	_novo_jan = Rect2i(512, 512, 1536, 1536)
	_novo_mis = [0, 2048]
	_fundo = load("res://assets/rio/fundo.png")
	_ruido = load("res://assets/rio/ruido.png")
	_sh_agua = load("res://scripts/rio_agua.gdshader")
	_sh_funde = load("res://scripts/rio_funde.gdshader")
	# troncos caídos sobre a água (drawLogsFx): sombra escura deslocada (multiply 42%) e o tronco por cima
	for g in _logs:
		var tex: Texture2D = load("res://assets/river/log_%s.png" % g.img)
		var pos := Vector2(roundf(g.x - g.ox), roundf(g.y - g.oy))
		var shadow := Sprite2D.new()
		shadow.texture = tex
		shadow.centered = false
		shadow.position = pos + Vector2(7, 10)
		shadow.z_index = -16
		var mm := ShaderMaterial.new()
		mm.shader = load("res://scripts/multiply.gdshader")
		mm.set_shader_parameter("amount", 0.42)
		shadow.material = mm
		add_child(shadow)
		_log_alpha.append({"l": float(g.x) - float(g.ox), "t": float(g.y) - float(g.oy), "img": tex.get_image()})
		var log := Sprite2D.new()
		log.texture = tex
		log.centered = false
		log.position = pos
		log.z_index = -15
		add_child(log)


# ---------- zonas (riverZoneAt, bridgeAt, onLogWalk, riverFootPoints) ----------
func zone_at(x: float, y: float) -> int:
	if x < 0 or y < 0 or x >= RIVER_W or y >= RIVER_H:
		return 7
	return _zones[int(y) * RIVER_W + int(x)]


# overLogOrBridge da v508: o ponto (ou um vizinho a 3 px) cai em cima do desenho de um tronco (alfa > 20)
var _log_alpha: Array = []
func over_log(x: float, y: float) -> bool:
	for e in _log_alpha:
		var img: Image = e.img
		var l: float = e.l
		var t: float = e.t
		var W := img.get_width()
		var H := img.get_height()
		if x < l - 4 or y < t - 4 or x > l + W + 4 or y > t + H + 4:
			continue
		for o in [Vector2(0, 0), Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
			var px := int(floor(x + o.x - l))
			var py := int(floor(y + o.y - t))
			if px >= 0 and py >= 0 and px < W and py < H and img.get_pixel(px, py).a8 > 20:
				return true
	return false


func _bridge_at(x: float, y: float) -> bool:
	for b in _bridges:
		var dx: float = x - b.x
		var dy: float = y - b.y
		var ly := dx * _bridge_ax + dy * _bridge_ay
		var lx := -dx * _bridge_ay + dy * _bridge_ax
		if absf(lx) <= b.hw and absf(ly) <= b.hh:
			return true
	return false


func _on_log(x: float, y: float) -> bool:
	for g in _logs:
		var dx: float = x - g.x
		var dy: float = y - g.y
		var t: float = dx * g.ux + dy * g.uy
		var n: float = -dx * g.uy + dy * g.ux
		if absf(t) <= g.hl and absf(n) <= g.hw:
			return true
	return false


func foot_zone(x: float, y: float) -> int:
	return 5 if (_bridge_at(x, y) or _on_log(x, y)) else zone_at(x, y)


func _foot_points(px: float, py: float) -> Array:
	var l := px - FOOT_W / 2.0
	var r := px + FOOT_W / 2.0
	var t := py - FOOT_H
	return [Vector2(l, t), Vector2(r, t), Vector2(l, py), Vector2(r, py), Vector2(px, (t + py) / 2.0)]


func feet_blocked(px: float, py: float) -> bool:
	for p in _foot_points(px, py):
		var z := foot_zone(p.x, p.y)
		if z <= 2 or z == 8:   # 8 = barranco da margem
			return true
	return false


func speed_factor(px: float, py: float) -> float:
	if feet_blocked(px, py):
		return 0.0
	for p in _foot_points(px, py):
		if foot_zone(p.x, p.y) == 3:
			return 0.6
	return 1.0


func walk_factor(x: float, y: float) -> float:
	if _bridge_at(x, y) or _on_log(x, y):
		return 1.0
	return WALK_FACTOR[zone_at(x, y)]


# ---------- desenho ----------
func _path(key: Vector2i, suffix: String) -> String:
	return "res://assets/river/%d_%d_%s.png" % [key.x, key.y, suffix]


func stream(view: Rect2) -> void:
	var x0 := maxi(0, int(floor((view.position.x - CHUNK) / CHUNK)))
	var x1 := int(floor(minf(RIVER_W - 1, view.end.x + CHUNK) / CHUNK))
	var y0 := maxi(0, int(floor((view.position.y - CHUNK) / CHUNK)))
	var y1 := int(floor(minf(RIVER_H - 1, view.end.y + CHUNK) / CHUNK))
	var keep := {}
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var key := Vector2i(cx * CHUNK, cy * CHUNK)
			if _novo.has(key):
				keep[key] = true
				if not _novo_nos.has(key):
					_poe_novo(key)
			if not _meta.has(key) or _novo_jan.has_point(key):
				continue
			keep[key] = true
			if not _nodes.has(key):
				_start_chunk(key)
	for key in _novo_nos.keys():
		if not keep.has(key):
			_novo_nos[key].no.queue_free()
			_novo_nos.erase(key)
	for key in _nodes.keys():
		if not keep.has(key):
			if is_instance_valid(_nodes[key].root):
				_nodes[key].root.queue_free()
			_nodes.erase(key)


func _poe_novo(key: Vector2i) -> void:
	var b := FileAccess.get_file_as_bytes("res://data/rio/agua_%d_%d.bin" % [key.x, key.y])
	var a := Image.create_from_data(257, 257, false, Image.FORMAT_L8, b.slice(0, 257 * 257))
	var l := Image.create_from_data(65, 65, false, Image.FORMAT_RGBAH, b.slice(257 * 257))
	var m := ShaderMaterial.new()
	m.shader = _sh_agua
	m.set_shader_parameter("contorno", ImageTexture.create_from_image(a))
	m.set_shader_parameter("rio", ImageTexture.create_from_image(l))
	m.set_shader_parameter("fundo", _fundo)
	m.set_shader_parameter("ruido", _ruido)
	m.set_shader_parameter("origem", Vector2(key))
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = Vector2(key)
	r.size = Vector2(CHUNK, CHUNK)
	r.z_index = -18
	r.material = m
	add_child(r)
	_novo_nos[key] = {"no": r, "mat": m}


func _funde(s: Sprite2D, key: Vector2i, agua: bool) -> void:
	if _novo_mis.has(key.x) and key.y >= 512 and key.y < 2048:
		var m := ShaderMaterial.new()
		m.shader = _sh_funde
		m.set_shader_parameter("agua", agua)
		s.material = m


func _start_chunk(key: Vector2i) -> void:
	var m: Dictionary = _meta[key]
	var paths: Array[String] = []
	if m.bank:
		paths.append(_path(key, "bank"))
	for i in int(m.frames):
		paths.append(_path(key, "w%d" % i))
	if m.foam != null:
		for i in int(m.foam.n):
			paths.append(_path(key, "f%d" % i))
	for p in paths:
		if not _loading.has(p) and not ResourceLoader.has_cached(p):
			ResourceLoader.load_threaded_request(p)
			_loading[p] = true
	_nodes[key] = {root = null, paths = paths, ready = false}


func _finish_chunk(key: Vector2i) -> bool:
	var n: Dictionary = _nodes[key]
	for p in n.paths:
		if _loading.has(p):
			var st := ResourceLoader.load_threaded_get_status(p)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			_loading.erase(p)
	var m: Dictionary = _meta[key]
	var root := Node2D.new()
	root.position = Vector2(key)
	add_child(root)
	n.root = root
	if m.bank:
		var b := Sprite2D.new()
		b.texture = _tex(_path(key, "bank"))
		b.centered = false
		b.z_index = -19
		_funde(b, key, false)
		root.add_child(b)
	var frames: Array[Texture2D] = []
	for i in int(m.frames):
		frames.append(_tex(_path(key, "w%d" % i)))
	n.frames = frames
	if frames.size() > 0:
		var wsp := Sprite2D.new()
		wsp.texture = frames[0]
		wsp.centered = false
		wsp.z_index = -18
		_funde(wsp, key, true)
		root.add_child(wsp)
		n.water = wsp
	if m.foam != null:
		var ft: Array[Texture2D] = []
		for i in int(m.foam.n):
			ft.append(_tex(_path(key, "f%d" % i)))
		n.foam = ft
		for nm in ["foam_a", "foam_b"]:
			var s := Sprite2D.new()
			s.centered = false
			s.position = Vector2(m.foam.x, m.foam.y)
			s.z_index = -17
			_funde(s, key, true)
			root.add_child(s)
			n[nm] = s
	n.ready = true
	return true


func _tex(p: String) -> Texture2D:
	if ResourceLoader.has_cached(p):
		return load(p)
	var r = ResourceLoader.load_threaded_get(p)
	return r if r else load(p)


func _process(dt: float) -> void:
	if anim:
		_clock += dt
	for key in _novo_nos:
		_novo_nos[key].mat.set_shader_parameter("relogio", _clock)
		_novo_nos[key].mat.set_shader_parameter("noite", night)
	var frame := int(floor(_clock * water_fps)) % 4
	var u := _clock / FOAM_PERIOD
	for key in _nodes:
		var n: Dictionary = _nodes[key]
		if not n.ready:
			if not _finish_chunk(key):
				continue
		if n.has("water"):
			n.water.texture = n.frames[frame]
			# noite: a v508 multiplica a água por ela mesma (globalAlpha = min(.68, noite * .62))
			var a := minf(0.68, night * 0.62)
			n.water.self_modulate = Color(1, 1, 1, 1).lerp(Color(0.55, 0.55, 0.6, 1), a)
		if n.has("foam"):
			var ft: Array = n.foam
			var k := ft.size()
			var uu: float = u * k
			var i0 := int(floor(uu)) % k
			var a2: float = uu - floor(uu)
			var da := 1.0 - 0.62 * night
			n.foam_a.texture = ft[i0]
			n.foam_a.modulate.a = da * (1.0 - a2)
			n.foam_b.texture = ft[(i0 + 1) % k]
			n.foam_b.modulate.a = da * a2
