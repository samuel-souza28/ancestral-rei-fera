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
const MAPA := Rect2(0, -960, 9300, 5560)      # o Bosque inteiro, com os paredões do norte e do leste (tools/montar_mapa_bosque.py)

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
var _mundo: MapaMundo            # Mapa de Gaia (mapa-múndi), aberto pelo ícone dentro do mapa do medalhão
var _b_mundi: TextureButton
var on_vitals: Callable          # toque nas curvas de vida e mana abre ATRIBUTOS
var _vhits: Array = []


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
	# áreas de toque sobre as curvas de vida (esquerda) e mana (direita): 17 × 72 px no medalhão de 64
	for i in 2:
		var h := Control.new()
		h.mouse_filter = Control.MOUSE_FILTER_STOP
		h.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
				accept_event()
				if on_vitals.is_valid():
					on_vitals.call())
		add_child(h)
		_vhits.append(h)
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
	for i in _vhits.size():
		var h: Control = _vhits[i]
		h.size = Vector2(17, 72)
		h.position = Vector2(c.x + 33.0 if i == 1 else c.x - 33.0 - 17.0, c.y - 32.0 - 1.0)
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
	if _map.visible and _b_mundi:
		var k := 1.0 + 0.05 * sin(t * 2.4)
		_b_mundi.scale = Vector2(k, k)
	if _map.visible:
		_map_t += dt
		if _map_t >= 0.15:
			_map_t = 0.0
			_place_map()


# ---------- mapa do mundo ----------
func _medal_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		accept_event()
		if _map.visible:
			_map.visible = false
		else:
			open_map()


# a foto desfocada do fundo é tirada antes de a janela aparecer (o quadro atual ainda não tem o mapa)
func open_map() -> void:
	_map_blur.material = BackdropSnap.material(get_viewport(), 0.25, 1.0, 2.0, 1.0)
	_map.visible = true
	_place_map()


var _map_blur: ColorRect


func open_mundi() -> void:
	_map.visible = false
	_mundo.abrir()


func _build_map() -> void:
	# #worldMap: fundo escurecido; .wrap (até 960 px, cantos de 28) com o painel de informações à esquerda
	# (46%, duas colunas) e o mapa à direita (cantos de 24, opacidade .75) com o marcador do Jin e os pontos
	_map = Control.new()
	_map.visible = false
	_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.gui_input.connect(func(e):
		if e is InputEventMouseButton and not e.pressed and not _wrap.get_global_rect().has_point(e.global_position):
			_map.visible = false)
	# camada própria acima de todo o HUD (z-index 60 da v508)
	var layer := CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	layer.add_child(_map)
	_map.theme = Theme.new()
	_map.theme.default_font = load("res://assets/menu/gaia.woff2")
	# backdrop-filter: blur(2px)
	var blur := ColorRect.new()
	blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_blur = blur
	_map.add_child(blur)
	var bg := ColorRect.new()
	bg.color = Color(5 / 255.0, 8 / 255.0, 6 / 255.0, 0.42)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(bg)
	_wrap = Panel.new()
	_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ws := StyleBoxFlat.new()
	ws.bg_color = Color(10 / 255.0, 14 / 255.0, 10 / 255.0, 0.32)
	ws.border_color = Color(1, 220 / 255.0, 140 / 255.0, 0.18)
	ws.set_border_width_all(1)
	ws.set_corner_radius_all(28)
	_wrap.add_theme_stylebox_override("panel", ws)
	_map.add_child(_wrap)
	# painel de informações (#worldMapInfo)
	_info = PanelContainer.new()
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.clip_contents = true
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(20 / 255.0, 14 / 255.0, 8 / 255.0, 0.28)
	isb.set_corner_radius_all(18)
	isb.content_margin_left = 9
	isb.content_margin_right = 9
	isb.content_margin_top = 8
	isb.content_margin_bottom = 8
	_info.add_theme_stylebox_override("panel", isb)
	_wrap.add_child(_info)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(vb)
	_info_grid = GridContainer.new()
	_info_grid.columns = 2
	_info_grid.add_theme_constant_override("h_separation", 8)
	_info_grid.add_theme_constant_override("v_separation", 7)
	_info_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_info_grid)
	_info_wide = VBoxContainer.new()
	_info_wide.add_theme_constant_override("separation", 7)
	_info_wide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_info_wide)
	_map_img = TextureRect.new()
	_map_img.texture = load("res://assets/hud/worldmap.png")
	_map_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_img.stretch_mode = TextureRect.STRETCH_SCALE
	_map_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_map_img.modulate.a = 0.75
	_map_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rm := ShaderMaterial.new()
	rm.shader = load("res://scripts/round_rect.gdshader")
	_map_img.material = rm
	_wrap.add_child(_map_img)
	_dots = Control.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	_wrap.add_child(_dots)
	var close := Button.new()
	close.name = "Close"
	close.text = "Fechar"
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_size_override("font_size", 14)
	close.add_theme_color_override("font_color", Color("#f5e6b8"))
	close.add_theme_color_override("font_pressed_color", Color("#f5e6b8"))
	close.add_theme_color_override("font_hover_color", Color("#f5e6b8"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(20 / 255.0, 14 / 255.0, 8 / 255.0, 0.85)
	sb.border_color = Color(1, 220 / 255.0, 140 / 255.0, 0.5)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	for k in ["normal", "hover", "pressed", "focus"]:
		close.add_theme_stylebox_override(k, sb)
	close.pressed.connect(func(): _map.visible = false)
	_map.add_child(close)
	# ícone do mapa-múndi: abre o Mapa de Gaia
	_b_mundi = TextureButton.new()
	_b_mundi.name = "Mundi"
	_b_mundi.texture_normal = load("res://assets/hud/icone_mapa_mundi.png")
	_b_mundi.ignore_texture_size = true
	_b_mundi.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_b_mundi.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_b_mundi.custom_minimum_size = Vector2(52, 52)
	_b_mundi.size = Vector2(52, 52)
	_b_mundi.pivot_offset = Vector2(26, 26)
	_b_mundi.focus_mode = Control.FOCUS_NONE
	_b_mundi.tooltip_text = "Mapa de Gaia"
	_b_mundi.pressed.connect(open_mundi)
	_map.add_child(_b_mundi)
	var dica := Label.new()
	dica.name = "MundiNome"
	dica.text = "Gaia"
	dica.add_theme_font_size_override("font_size", 12)
	dica.add_theme_color_override("font_color", Color("#f2b145"))
	dica.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02, 0.9))
	dica.add_theme_constant_override("outline_size", 3)
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(dica)
	var camada_mundo := CanvasLayer.new()
	camada_mundo.layer = 13
	add_child(camada_mundo)
	_mundo = MapaMundo.new()
	_mundo.top = self
	_mundo.visible = false
	_mundo.fechou.connect(func():
		_map.visible = true
		_place_map())
	camada_mundo.add_child(_mundo)


var _wrap: Panel
var _info: PanelContainer
var _info_grid: GridContainer
var _info_wide: VBoxContainer
var _info_items: Array = []      # [k: Label, v: Label]
var _info_wide_items: Array = []


func _info_item(parent: Control) -> Array:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var k := Label.new()
	k.add_theme_font_size_override("font_size", 12)
	k.add_theme_color_override("font_color", Color("#ffe7a6"))
	k.uppercase = true
	var v := Label.new()
	v.add_theme_font_size_override("font_size", 14)
	v.add_theme_color_override("font_color", Color("#f5e6b8"))
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.custom_minimum_size.x = 40
	for l in [k, v]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)
	parent.add_child(box)
	return [k, v, box]


# updateInfo: hora, posição real, posição do Jin no mundo e o clima do Open-Meteo
func _update_info() -> void:
	var wx: Weather = main.get("weather") if main else null
	var parts: Array = []
	var wide: Array = []
	var ex = wx.extra if wx else null
	var tz: String = str(ex.tz) if ex != null else ""
	parts.append(["Hora", (wx.hour_text() if wx else "--:--") + ("\n" + tz.get_slice("/", tz.get_slice_count("/") - 1).replace("_", " ") if tz != "" else "")])
	if wx and wx.connection == "online" and wx.has_pos:
		parts.append(["Latitude real", _coord(wx.lat, "N", "S", 4)])
		parts.append(["Longitude real", _coord(wx.lon, "L", "O", 4)])
	if ex != null and ex.elev != null:
		parts.append(["Altitude real", "%d m" % roundi(float(ex.elev))])
	var jin: Node2D = main.get_node_or_null("YSort/Jin") if main else null
	if jin:
		# canto noroeste do mapa = -5,8° / -35,2°; 1 px = 0,027 m
		var x := jin.global_position.x
		var y := jin.global_position.y
		var la := -5.8 - y * 0.027 / 111320.0
		var lo := -35.2 + x * 0.027 / (111320.0 * cos(deg_to_rad(-5.8)))
		parts.append(["Latitude do Jin", _coord(la, "N", "S", 6)])
		parts.append(["Longitude do Jin", _coord(lo, "L", "O", 6)])
		parts.append(["Altitude do Jin", "0 m"])
	if ex != null:
		parts.append(["Clima", Weather.wmo_label(int(ex.code)) + "\n%d°C" % roundi(float(ex.temp))])
		parts.append(["Vento", "%d km/h" % roundi(float(ex.wind))])
		parts.append(["Umidade", "%d%%" % roundi(float(ex.hum))])
		if ex.outlook.size() > 0:
			var ls: Array = []
			for o in ex.outlook:
				ls.append("%s · %s · %d°" % [o.t, Weather.wmo_label(int(o.code)), roundi(float(o.temp))])
			wide.append(["Próximas horas", "\n".join(ls)])
	else:
		# o motivo de estar offline (sem permissão, sem GPS, sem internet…) ajuda a achar o problema no aparelho
		var st: String = (wx.state_text + ("\n" + wx.reason if wx.reason != "" else "")) if wx else "carregando…"
		parts.append(["Clima", st])
	_fill(_info_grid, _info_items, parts)
	_fill(_info_wide, _info_wide_items, wide)


func _fill(parent: Control, pool: Array, rows: Array) -> void:
	while pool.size() < rows.size():
		pool.append(_info_item(parent))
	for i in pool.size():
		var it: Array = pool[i]
		it[2].visible = i < rows.size()
		if i < rows.size():
			if it[0].text != rows[i][0]:
				it[0].text = rows[i][0]
			if it[1].text != rows[i][1]:
				it[1].text = rows[i][1]


static func _coord(v: float, pos: String, neg: String, n: int) -> String:
	return (("%." + str(n) + "f") % absf(v)).replace(".", ".") + "° " + (pos if v >= 0 else neg)


func map_open() -> bool:
	return (_map != null and _map.visible) or (_mundo != null and _mundo.visible)


func _layout_map(vs: Vector2) -> void:
	# padding 16; .wrap: largura min(100%, 960), padding 12, espaço 12; info 46%, o mapa ocupa o resto
	var ww := minf(vs.x - 32.0, 960.0)
	var inner := ww - 24.0
	var iw := inner * 0.46
	var mw := inner - iw - 12.0
	var max_h := vs.y - 24.0
	var mh := mw * MAPA.size.y / MAPA.size.x
	if mh > max_h - 24.0:
		mh = max_h - 24.0
		mw = mh * MAPA.size.x / MAPA.size.y
	_info.custom_minimum_size = Vector2(iw, 0)
	_info.size = Vector2(iw, 0)
	_info.reset_size()
	var ih := minf(_info.get_combined_minimum_size().y, max_h - 24.0)
	var wh := maxf(mh, ih) + 24.0
	_wrap.size = Vector2(ww, wh)
	_wrap.position = Vector2((vs.x - ww) / 2.0, (vs.y - wh) / 2.0)
	_info.position = Vector2(12, 12)
	_info.size = Vector2(iw, wh - 24.0)
	_map_img.position = Vector2(12 + iw + 12, (wh - mh) / 2.0)
	_map_img.size = Vector2(mw, mh)
	(_map_img.material as ShaderMaterial).set_shader_parameter("size_px", Vector2(mw, mh))
	(_map_img.material as ShaderMaterial).set_shader_parameter("radius", 24.0)
	_dots.position = _map_img.position
	_dots.size = _map_img.size
	var cb: Control = _map.get_node("Close")
	cb.reset_size()
	cb.position = Vector2(vs.x - cb.size.x - 12.0, 12.0)
	_b_mundi.position = Vector2(cb.position.x - 52.0 - 10.0, 6.0)
	var dn: Label = _map.get_node("MundiNome")
	dn.reset_size()
	dn.position = Vector2(_b_mundi.position.x + 26.0 - dn.size.x / 2.0, _b_mundi.position.y + 50.0)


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
	if main.squirrels and main.squirrels.get("list"):
		for q in main.squirrels.list:
			if int(q.get("state", -1)) >= 0:
				_dot_list.append([q.x, q.y, "ani"])
	if main.get("torre") and not main.torre.ativo:
		_dot_list.append([Torre.PORTAL_BOSQUE.x, Torre.PORTAL_BOSQUE.y, "portal"])
	if jin:
		_dot_list.append([jin.global_position.x, jin.global_position.y, "jin"])
	_dots.queue_redraw()
	_update_info()
	_layout_map(get_viewport_rect().size)


func _draw_dots() -> void:
	var s := _dots.size
	var bsb := StyleBoxFlat.new()
	bsb.draw_center = false
	bsb.border_color = Color(1, 220 / 255.0, 140 / 255.0, 0.25)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(24)
	bsb.anti_aliasing = true
	_dots.draw_style_box(bsb, Rect2(Vector2.ZERO, s))
	for d in _dot_list:
		var x: float = d[0]
		var y: float = d[1]
		if not MAPA.has_point(Vector2(x, y)):
			continue
		var p := (Vector2(x, y) - MAPA.position) / MAPA.size * s
		match d[2]:
			"jin":
				_dots.draw_circle(p, 6.0 + 4.0, Color(1, 59 / 255.0, 48 / 255.0, 0.35))
				_dots.draw_circle(p, 8.0, Color.WHITE)
				_dots.draw_circle(p, 6.0, Color("#ff3b30"))
			"portal":
				_dots.draw_circle(p, 6.5, Color("#0b1d33"))
				_dots.draw_arc(p, 4.6, 0.0, TAU, 24, Color("#9fe0ff"), 1.8, true)
				_dots.draw_circle(p, 1.7, Color("#fff3cf"))
			"npc":
				_dots.draw_circle(p, 6.0, Color("#0b1d33"))
				_dots.draw_circle(p, 4.0, Color("#6fb6ff"))
			"pred":
				_dots.draw_circle(p, 4.5, Color(0, 0, 0, 0.55))
				_dots.draw_circle(p, 2.5, Color("#ff7a3d"))
			_:
				_dots.draw_circle(p, 4.5, Color(0, 0, 0, 0.55))
				_dots.draw_circle(p, 2.5, Color("#ffd34d"))
