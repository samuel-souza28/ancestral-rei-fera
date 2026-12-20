class_name HudTop
extends Control
# Medalhão do céu no topo (drawSkyMedallion da v508: discos do céu por fase, estrelas, sol e lua em arco,
# morros, nuvens correndo, floresta e a moldura com as runas), as curvas de vida (esquerda) e mana
# (direita) em volta dele (vitalV468js) e o mapa do mundo que abre ao tocar no medalhão (#worldMap).

const POS := {"disc_dawn": [0, 0, 43, 43], "disc_day": [44, 0, 43, 43], "disc_dusk": [88, 0, 43, 43], "disc_twi": [132, 0, 43, 43], "disc_night": [176, 0, 43, 43], "forest": [0, 44, 64, 27], "forestN": [65, 44, 64, 27], "sun": [130, 44, 20, 19], "moon": [151, 44, 12, 13], "cloudD1": [164, 44, 24, 10], "cloudD2": [189, 44, 24, 10], "cloudN1": [214, 44, 24, 9], "cloudA2": [0, 72, 19, 8], "cloudN2": [20, 72, 25, 8], "cloudA1": [46, 72, 22, 7], "cloudS1": [69, 72, 24, 7], "cloudS2": [94, 72, 18, 7], "star5": [113, 72, 5, 5], "star5b": [119, 72, 5, 5], "star4": [125, 72, 4, 4], "star4w": [130, 72, 4, 4], "star3": [135, 72, 3, 3], "star3b": [139, 72, 3, 3], "mtnD": [0, 80, 43, 43], "mtnN": [0, 124, 43, 43]}
const STARS := [[20, 17, "star5"], [44, 15, "star4"], [35, 21, "star3"], [15, 27, "star4w"], [48, 26, "star3b"], [28, 13, "star5b"]]
const ARC0 := {
	"hp": {"w": 107, "h": 240, "cx": 146.42778500412774, "cy": 112.92269474486602, "ang": [2.235853084738519, 3.873080600106487], "rc": [102.76873022960078, 111.69535275244544]},
	"mp": {"w": 108, "h": 240, "cx": -39.65896791915684, "cy": 112.26071143887472, "ang": [-0.7208152820173782, 0.89539599186534], "rc": [103.85112493821468, 112.72780849568768]}}
const K := 3.0
const MAP_W := 7835.0
const MAP_H := 4600.0

var ARC: Dictionary = ARC0.duplicate(true)
var solar: Solar
var vitals: Vitals
var main: Node
var t := 0.0
var _atlas: Texture2D
var _vp: SubViewport
var _scene: Node2D
var _disc: TextureRect
var _frame: TextureRect
var _arcs := {}          # s -> {frame, core, glow, tcore, tglow, flash: TextureRect}
var _map: Control
var _map_img: TextureRect
var _marker: Control
var _dots: Control
var _map_t := 0.0


class Scene extends Node2D:
	var top: HudTop
	func _draw() -> void:
		top._draw_scene(self)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_atlas = load("res://assets/hud/med2.png")
	_vp = SubViewport.new()
	_vp.size = Vector2i(64, 64)
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_vp)
	_scene = Scene.new()
	_scene.top = self
	_vp.add_child(_scene)
	# arcos ficam atrás do medalhão
	for s in ["hp", "mp"]:
		_arcs[s] = _make_arc(s)
	_disc = TextureRect.new()
	_disc.texture = _vp.get_texture()
	_disc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_disc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_disc.stretch_mode = TextureRect.STRETCH_SCALE
	var clip := ShaderMaterial.new()
	clip.shader = load("res://scripts/medal_clip.gdshader")
	_disc.material = clip
	_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_disc)
	_frame = TextureRect.new()
	_frame.texture = load("res://assets/hud/med_frame_hi.png")
	_frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	_frame.gui_input.connect(_medal_input)
	add_child(_frame)
	_build_map()
	get_viewport().size_changed.connect(_layout)
	_layout()


func _make_arc(s: String) -> Dictionary:
	var d: Dictionary = ARC[s]
	var out := {}
	var rail: Texture2D = load("res://assets/hud/%s_rail.png" % s)
	for layer in ["frame", "core", "glow", "tcore", "tglow", "flash"]:
		var tr := TextureRect.new()
		var src := "frame" if layer == "frame" else ("core" if layer in ["core", "tcore"] else "glow")
		tr.texture = load("res://assets/hud/%s_%s.png" % [s, src])
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if layer != "frame":
			var m := ShaderMaterial.new()
			m.shader = load("res://scripts/vital_arc_add.gdshader" if src == "glow" else "res://scripts/vital_arc.gdshader")
			m.set_shader_parameter("rail", rail)
			m.set_shader_parameter("art_size", Vector2(d.w, d.h))
			m.set_shader_parameter("center", Vector2(d.cx, d.cy))
			m.set_shader_parameter("radius", float(d.rc[1]) + K * 6.0)
			tr.material = m
		add_child(tr)
		out[layer] = tr
	return out


# medalhão: 64 px, no topo (top: 2 px), centrado
func _layout() -> void:
	var vs := get_viewport_rect().size
	var c := Vector2(vs.x / 2.0, 2.0 + 32.0)
	_disc.position = c - Vector2(32, 32)
	_disc.size = Vector2(64, 64)
	_frame.position = _disc.position
	_frame.size = _disc.size
	for s in _arcs:
		var d: Dictionary = ARC[s]
		for layer in _arcs[s]:
			var tr: TextureRect = _arcs[s][layer]
			tr.position = c - Vector2(d.cx, d.cy) / K
			tr.size = Vector2(d.w, d.h) / K
	if _map:
		_layout_map(vs)


func _spr(n: Node2D, k: String, x: float, y: float, a := 1.0) -> void:
	var p: Array = POS[k]
	n.draw_texture_rect_region(_atlas, Rect2(roundf(x), roundf(y), p[2], p[3]), Rect2(p[0], p[1], p[2], p[3]), Color(1, 1, 1, a))


static func _sm(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _draw_scene(n: Node2D) -> void:
	if solar == null:
		return
	var st: Dictionary = solar.state
	var m: float = st.get("minute", 720.0)
	var cx := 32.0
	var hz := 41.0
	var night: float = clampf(st.get("nightness", 0.0), 0.0, 1.0)
	var sr: float = solar.sunrise
	var ss: float = solar.sunset
	var day_len := maxf(60.0, ss - sr)
	var night_len := maxf(60.0, 1440.0 - day_len)
	var pS := fposmod(m - sr, 1440.0)
	var in_day := pS <= day_len
	var pN := fposmod(m - ss, 1440.0)
	var in_night := pN <= night_len
	var sun_phi := PI * (1.0 - pS / day_len)
	var sun_a := clampf(minf(pS / 12.0, (day_len - pS) / 12.0), 0.0, 1.0) if in_day else 0.0
	var moon_phi := PI * (pN / night_len)
	var moon_a := clampf(minf(pN / 12.0, (night_len - pN) / 12.0), 0.0, 1.0) * maxf(0.35, st.get("moonVisibility", 0.0)) if in_night else 0.0
	var f := pS / day_len
	var w_dawn := _sm(1.0 - f / 0.4) if in_day else 0.0
	var w_dusk := _sm((f - 0.6) / 0.4) if in_day else 1.0
	var w_day := maxf(0.0, 1.0 - w_dawn - w_dusk) if in_day else 0.0
	var nN := night * _sm((night - 0.35) / 0.5)
	var nT := night - nN
	# 1) céu: mistura dos discos
	var acc := 0.0
	for pair in [["disc_dawn", w_dawn * (1 - night)], ["disc_day", w_day * (1 - night)], ["disc_dusk", w_dusk * (1 - night)], ["disc_twi", nT], ["disc_night", nN]]:
		var w: float = pair[1]
		if w <= 0.0:
			continue
		acc += w
		_spr(n, pair[0], 10.5, 10.5, w / acc)
	# 2) estrelas
	if night > 0.05:
		var i := 0
		for s in STARS:
			var p: Array = POS[s[2]]
			_spr(n, s[2], s[0] - p[2] / 2.0, s[1] - p[3] / 2.0, night * (0.45 + 0.55 * (0.5 + 0.5 * sin(t * 2.1 + i * 1.7))))
			i += 1
	# 3) sol e lua
	if sun_a > 0.02:
		var p: Array = POS.sun
		_spr(n, "sun", cx + 15.0 * cos(sun_phi) - p[2] / 2.0, hz - 17.0 * sin(sun_phi) - p[3] / 2.0, sun_a)
	if moon_a > 0.02:
		var p: Array = POS.moon
		_spr(n, "moon", cx + 15.0 * cos(moon_phi) - p[2] / 2.0, hz - 17.0 * sin(moon_phi) - p[3] / 2.0, moon_a)
	# 3b) morros do pôr do sol e da noite por cima do sol e da lua
	for pair in [["mtnD", w_dusk * (1 - night)], ["mtnN", nN]]:
		if pair[1] <= 0.02:
			continue
		_spr(n, pair[0], 10.5, 10.5, minf(1.0, pair[1] * 3.0))
	# 4) nuvens da fase
	var cw := [["D", w_day * (1 - night)], ["A", w_dawn * (1 - night)], ["S", w_dusk * (1 - night)], ["N", night]]
	for cl in [[16.0, 0.0, 1], [25.0, 0.5, 2]]:
		var x := cx + fmod(t * 2.2 + cl[1] * 84.0, 84.0) - 42.0
		for c in cw:
			if c[1] <= 0.02:
				continue
			var k: String = "cloud%s%d" % [c[0], cl[2]]
			var p: Array = POS[k]
			_spr(n, k, x - p[2] / 2.0, cl[0] - p[3] / 2.0, 0.95 * c[1])
	# 5) floresta
	var fy := 64.0 - POS.forest[3]
	_spr(n, "forest", 0, fy)
	if night > 0.0:
		_spr(n, "forestN", 0, fy, night)


func _lvl(d: Dictionary, p: float) -> float:
	var bot: float = d.bot
	var top: float = d.top
	var pad := 0.12 * signf(top - bot)
	return bot + (top - bot) * p + (pad if p >= 0.999 else 0.0)


func _wedge(m: ShaderMaterial, a: float, b: float, alpha: float) -> void:
	m.set_shader_parameter("a0", minf(a, b))
	m.set_shader_parameter("a1", maxf(a, b))
	m.set_shader_parameter("alpha", alpha)


func _update_arcs() -> void:
	if vitals == null:
		return
	for s in ["hp", "mp"]:
		var d: Dictionary = ARC[s]
		var a: Array = d.ang
		d.bot = a[0] if s == "hp" else a[1]
		d.top = a[1] if s == "hp" else a[0]
		var mx: float = vitals.mx[s]
		var p: float = vitals.show[s] / mx
		var tr: float = vitals.trail[s] / mx
		var b0: float = d.bot - 0.12 * signf(d.top - d.bot)
		var L := _lvl(d, p)
		var ga := 0.85
		if s == "hp" and vitals.v.hp > 0 and vitals.v.hp < mx * 0.25:
			ga = 0.45 + 0.4 * (0.5 + 0.5 * sin(t * 7.0))
		var A: Dictionary = _arcs[s]
		_wedge(A.core.material, b0, L, 1.0 if p > 0 else 0.0)
		_wedge(A.glow.material, b0, L, ga if p > 0 else 0.0)
		var has_tr := tr > p + 0.002
		_wedge(A.tcore.material, L, _lvl(d, tr), 0.5 if has_tr else 0.0)
		_wedge(A.tglow.material, L, _lvl(d, tr), 0.35 if has_tr else 0.0)
		var fl: float = vitals.flash[s]
		var fa := minf(1.0, fl * 2.0) * (0.5 + 0.5 * sin(t * 30.0)) * 0.9 if (fl > 0.0 and p < 0.999) else 0.0
		_wedge(A.flash.material, L, _lvl(d, 1.0), fa)


func _process(dt: float) -> void:
	t += dt
	_scene.queue_redraw()
	_update_arcs()
	if _map.visible:
		_map_t += dt
		if _map_t >= 0.15:
			_map_t = 0.0
			_place_map()


# ---------- mapa do mundo ----------
func _medal_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		accept_event()
		_map.visible = not _map.visible
		if _map.visible:
			_place_map()


func _build_map() -> void:
	_map = Control.new()
	_map.visible = false
	_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.gui_input.connect(func(e):
		if e is InputEventMouseButton and not e.pressed:
			_map.visible = false)
	add_child(_map)
	var bg := ColorRect.new()
	bg.color = Color(5 / 255.0, 8 / 255.0, 6 / 255.0, 0.42)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(bg)
	_map_img = TextureRect.new()
	_map_img.texture = load("res://assets/hud/worldmap.png")
	_map_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_img.stretch_mode = TextureRect.STRETCH_SCALE
	_map_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_map_img.modulate.a = 0.75
	_map_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(_map_img)
	_dots = Control.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	_map.add_child(_dots)
	var close := Button.new()
	close.name = "Close"
	close.text = "Fechar"
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_size_override("font_size", 14)
	close.add_theme_color_override("font_color", Color("#f5e6b8"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(20 / 255.0, 14 / 255.0, 8 / 255.0, 0.85)
	sb.border_color = Color(1, 220 / 255.0, 140 / 255.0, 0.5)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	for k in ["normal", "hover", "pressed"]:
		close.add_theme_stylebox_override(k, sb)
	close.pressed.connect(func(): _map.visible = false)
	_map.add_child(close)


func _layout_map(vs: Vector2) -> void:
	# .wrap: largura até 960, padding 12; mapa ocupa o que sobra ao lado do painel de informações (46%)
	var ww := minf(vs.x - 32.0, 960.0)
	var avail_w := (ww - 24.0) * 0.54 - 6.0
	var avail_h := vs.y - 24.0 - 24.0
	var w := avail_w
	var h := w * MAP_H / MAP_W
	if h > avail_h:
		h = avail_h
		w = h * MAP_W / MAP_H
	var x0 := (vs.x - ww) / 2.0 + 12.0
	_map_img.position = Vector2(x0, (vs.y - h) / 2.0)
	_map_img.size = Vector2(w, h)
	_dots.position = _map_img.position
	_dots.size = _map_img.size
	var cb: Control = _map.get_node("Close")
	cb.reset_size()
	cb.position = Vector2(vs.x - cb.size.x - 12.0, 12.0)


var _dot_list: Array = []
func _place_map() -> void:
	_dot_list.clear()
	if main == null:
		return
	var jin: Node2D = main.get_node_or_null("YSort/Jin")
	var groups := [[main.get("jupiter"), "npc"]]
	for pair in groups:
		var o = pair[0]
		if o is Node2D:
			_dot_list.append([o.global_position.x, o.global_position.y, pair[1]])
	if main.small and main.small.get("grilos"):
		for g in main.small.grilos:
			_dot_list.append([g.x, g.y, "ani"])
	if main.critters and main.critters.get("rabbits"):
		for r in main.critters.rabbits:
			_dot_list.append([r.x, r.y, "ani"])
	if jin:
		_dot_list.append([jin.global_position.x, jin.global_position.y, "jin"])
	_dots.queue_redraw()


func _draw_dots() -> void:
	var s := _dots.size
	for d in _dot_list:
		var x: float = d[0]
		var y: float = d[1]
		if x < 0 or y < 0 or x > MAP_W or y > MAP_H:
			continue
		var p := Vector2(x / MAP_W * s.x, y / MAP_H * s.y)
		match d[2]:
			"jin":
				_dots.draw_circle(p, 6.0 + 4.0, Color(1, 59 / 255.0, 48 / 255.0, 0.35))
				_dots.draw_circle(p, 8.0, Color.WHITE)
				_dots.draw_circle(p, 6.0, Color("#ff3b30"))
			"npc":
				_dots.draw_circle(p, 6.0, Color("#0b1d33"))
				_dots.draw_circle(p, 4.0, Color("#6fb6ff"))
			"pred":
				_dots.draw_circle(p, 4.5, Color(0, 0, 0, 0.55))
				_dots.draw_circle(p, 2.5, Color("#ff7a3d"))
			_:
				_dots.draw_circle(p, 4.5, Color(0, 0, 0, 0.55))
				_dots.draw_circle(p, 2.5, Color("#ffd34d"))
