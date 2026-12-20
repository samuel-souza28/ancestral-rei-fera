class_name Menus
extends CanvasLayer
# Telas da v508 fora do mundo: abertura (#splash), menu inicial (#titleScreen: Continuar, Novo Jogo, Opções,
# Créditos, vaga-lumes e luar), tela de carregamento (#startOverlay, "Preparando o mundo"), Créditos e o painel
# de configurações (engrenagem no jogo e Opções no menu), com as mesmas opções e a mesma arte.

signal start_requested(fresh: bool)
signal back_to_menu_requested
signal settings_changed(key: String)

const GOLD := Color("#f1c777")
const INK := Color("#180b18")
const IW := 1672.0
const IH := 941.0
const ASPECT := 1.77683
const LOAD_TIPS := ["Slimes e caranguejos vivem no bosque: use a MAGIA ou as habilidades ferais.",
	"À noite, no topo da colina, toque em TREINAR para enfrentar o Lobo de Âmbar.",
	"Às 19h, o Lobo de Âmbar Ancestral aparece no topo da colina. Ele é pacífico.",
	"Toque em MAGIA (ou F) para Jin lançar uma pequena chama.",
	"O clima do bosque segue o tempo real da sua região.",
	"Segure CORRER para atravessar a clareira mais depressa.",
	"O botão de engrenagem abre as configurações: fase do dia, campo de visão e tela cheia.",
	"O Bosque de Âmbar é só uma parte do reino de Gaia.",
	"Quando anoitece, os vaga-lumes acendem o bosque.",
	"Quanto mais o céu fecha, mais sombras de nuvem passam pelo chão."]
const CREDITS := "Ancestral: Rei Fera — protótipo do Bosque de Âmbar.\n\nEFEITOS VISUAIS\nPVFX Foundry — Studio Deimos (CC0): VFX from PVFX Foundry by Studio Deimos\nAura de raios das Pisadas: Pixel Art Skill Animations – Lightning — Frostwindz\n\nMONSTROS\nSlimes (vista de cima): Free Slime Mobs — CraftPix.net\nCaranguejo de Obsidiana: Obsidian Crab v1.0 — autor a confirmar\n\nMONSTROS (fungos e Tronco)\nFungal Horde — Mushroom Monster Pack v1.0 (FULL), autor não indicado no pacote\nTronco de Âmbar: sprites criados pelo desenvolvedor do jogo\nBesouro de Âmbar e Pedras Rúnicas: sprites criados pelo desenvolvedor do jogo\n\nPORTAIS E RUNAS\nFree Pixel Portals & Runes v1.1.0 — Mira Forge (miraforge.itch.io)\n\nSONS\nPUNCH90 SFX Library v1.0 — Nancy Sadkov (nancygold.itch.io)\n\nINTERFACE\nBarras de vida e molduras: Pixel UI pack 3 (Basic Pixel Health bar and Scroll bar) — BDragon1727 (bdragon1727.itch.io)\n\nTEXTOS FLUTUANTES\nPixel Floating Text & Damage Numbers — Riclmbr (riclmbr.itch.io), CC0\n\nFONTE\nGaia Âmbar Dourada — criada pelo autor do jogo\n\nANÉIS DE RECARGA\nDesenhados por código para o jogo\n\nMONTANHAS\nLPC Mountains 2 — bluecarrot16, a partir de: Liberated Pixel Cup Base Assets (Lanea Zimmerman/Sharm, CC-BY-SA 3.0 / CC-BY 3.0 / GPL 3.0); [LPC] Basalt Column Caverns (ElizaWy, CC-BY-SA 3.0); ZRPG Tiles (Jetrel, Zabin, Hyptosis, Sharm, Open Pixel Project, CC-BY-SA 3.0+); RPG Tiles: Cobble stone paths & town objects (Zabin, Daneeklu, Jetrel, Hyptosis, Redshrike, Bertram, CC-BY-SA 3.0); 2d Lost Garden Zelda style tiles 32x32 (Daniel Cook, Jetrel, Saphy/TMW, Zabin, Bertram, CC-BY 3.0); 32x32 RPG Tiles Forest (Stephen Challener e Open Surge, CC-BY 3.0); 16x16 Game Assets (George Bailey, CC-BY 4.0); RPG Terrains (Rayane Félix, CC-BY-SA 3.0); Outdoor 32x32 tileset (Buch, CC0); Evol Online ground (Bagzie, IvanMorve, Len, Reid, Crush, CC-BY-SA 3.0); Tileset and Characters - Unfinished (Libz0rzz, CC0); The Mana World: Forest Tileset (Saphy, Leonard Pabin/Len, GPL v2). Fonte: opengameart.org. As peças das montanhas, montadas e recoloridas para o jogo, seguem as mesmas licenças."
const TIME_MODES := [["auto", "Automático"], ["dawn", "Amanhecer"], ["morning", "Manhã"], ["day", "Dia"], ["noon", "Meio-dia"],
	["afternoon", "Tarde"], ["sunset", "Pôr do sol"], ["twilight", "Crepúsculo"], ["night", "Noite"]]
const WEATHER_MODES := ["auto", "calmo", "vento-fraco", "vento-forte", "nublado", "neblina", "chuva-fraca", "chuva-forte", "tempestade"]
const WEATHER_LABELS := {"auto": "Automático", "calmo": "Sem vento", "nublado": "Nublado", "neblina": "Neblina", "vento-fraco": "Vento fraco",
	"vento-forte": "Vento forte", "chuva-fraca": "Chuva fraca", "chuva-forte": "Chuva forte", "tempestade": "Tempestade"}
const QUALITY := [["auto", "Automático"], ["baixa", "Baixa"], ["media", "Média"], ["alta", "Alta"]]
const QUALITY_PX := [["auto", "Automático"], ["minima", "Mínima (pixel grosso)"], ["baixa", "Baixa"], ["media", "Média"], ["alta", "Alta"]]

var settings: GameSettings
var has_save := false
var font: Font
var _t := 0.0
var _tex := {}
# telas
var splash: Control
var title: Control
var loading: Control
var _scene: TextureRect
var _fx: Control
var _stage: Control
var _logo: TextureRect
var _entries: Array = []
var _sel := 0
var _press: Label
var _info: Control
var _info_title: Label
var _info_text: Label
var _opts: Control
var _sp_bar: ColorRect
var _sp_status: Label
var _sp_logo: TextureRect
var _sp_item: TextureRect
var _ld_label: Label
var _ld_bar: Control
var _ld_tip: Label
var _ld_logo: TextureRect
var _ld_pct := 0.0
var _tip_i := 3
var _tip_t := 0.0
var _gear: TextureButton
var gear_hidden: Callable        # janelas do jogo abertas (mochila, atributos, mapa): a engrenagem some
var _ingame: Control
var in_game := false
var _flies: Array = []
var _glow_fly: Texture2D
var _glow_moon: Texture2D
var _glow_pool: Texture2D
var _orb_tex: Texture2D
var _hl_tex: Texture2D
var _vignette: Texture2D
var _seed := 7


func _ready() -> void:
	layer = 50
	font = load("res://assets/menu/gaia.woff2")
	for k in ["scene", "logo", "leaf_item", "plate", "plate_sel", "leaf", "ic_continue", "ic_new", "ic_options", "ic_credits",
			"panel", "btn", "btn_press", "btn_focus", "range_fill", "range_track", "range_thumb", "select", "toggle_off", "toggle_on", "gear"]:
		_tex[k] = load("res://assets/menu/%s.png" % k)
	_glow_fly = _radial(96, Color(1, 226 / 255.0, 120 / 255.0))
	_glow_moon = _radial(256, Color(226 / 255.0, 242 / 255.0, 1))
	_glow_pool = _radial(128, Color(178 / 255.0, 216 / 255.0, 1))
	_orb_tex = _orb()
	_hl_tex = _soft(32, Color(1, 1, 1, 0.9))
	_vignette = _make_vignette()
	_make_flies()
	_build_splash()
	_build_title()
	_build_loading()
	_build_ingame()
	title.visible = false
	loading.visible = false
	_ingame.visible = false
	get_viewport().size_changed.connect(_layout)
	_layout()


# ---------- texturas geradas (os gradientes do CSS) ----------
static func _radial(size: int, rgb: Color) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r := size / 2.0
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length() / r
			var a := 0.0
			if d < 0.25:
				a = lerpf(1.0, 0.55, d / 0.25)
			elif d < 0.6:
				a = lerpf(0.55, 0.12, (d - 0.25) / 0.35)
			elif d < 1.0:
				a = lerpf(0.12, 0.0, (d - 0.6) / 0.4)
			img.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, a))
	return ImageTexture.create_from_image(img)


# esfera dourada das pontas das placas: #fff3c4 0, #ffcf5c 22%, #b9781f 52%, #4a2a0c 84%, transparente 100%
static func _orb() -> Texture2D:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var stops := [[0.0, Color("#fff3c4")], [0.22, Color("#ffcf5c")], [0.52, Color("#b9781f")], [0.84, Color("#4a2a0c")], [1.0, Color(30 / 255.0, 14 / 255.0, 4 / 255.0, 0)]]
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
			var c := Color(0, 0, 0, 0)
			if d < 1.0:
				for i in stops.size() - 1:
					if d <= stops[i + 1][0]:
						c = (stops[i][1] as Color).lerp(stops[i + 1][1], (d - stops[i][0]) / (stops[i + 1][0] - stops[i][0]))
						break
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func _soft(n: int, c: Color) -> Texture2D:
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * maxf(0.0, 1.0 - d)))
	return ImageTexture.create_from_image(img)


static func _make_vignette() -> Texture2D:
	var w := 128
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c0 := Color(10 / 255.0, 20 / 255.0, 15 / 255.0, 0x55 / 255.0)
	var c1 := Color(5 / 255.0, 10 / 255.0, 8 / 255.0, 0xe6 / 255.0)
	for y in h:
		for x in w:
			var d := Vector2((x + 0.5) / w - 0.5, (y + 0.5) / h - 0.5).length() / 0.7071
			img.set_pixel(x, y, c0.lerp(c1, clampf(d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


# border-image do CSS: a peça de origem (fatia sx/sy) é desenhada com borda bx/by na tela
func _box(key: String, slice: Vector4, border: Vector4, tile := false) -> StyleBoxTexture:
	var t: Texture2D = _tex[key]
	var img := t.get_image()
	var kx := border.x / slice.x
	var ky := border.y / slice.y
	img.resize(maxi(1, roundi(img.get_width() * kx)), maxi(1, roundi(img.get_height() * ky)), Image.INTERPOLATE_LANCZOS)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.texture_margin_left = border.x
	sb.texture_margin_top = border.y
	sb.texture_margin_right = border.z
	sb.texture_margin_bottom = border.w
	if tile:
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return sb


func _label(text: String, size: int, col := GOLD, outline := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", 3)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _full(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0


func _rect(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	_full(r)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# ---------- abertura ----------
func _build_splash() -> void:
	splash = Control.new()
	_full(splash)
	add_child(splash)
	splash.add_child(_rect(Color("#050a10")))
	_sp_logo = TextureRect.new()
	_sp_logo.texture = _tex.logo
	_sp_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sp_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	splash.add_child(_sp_logo)
	_sp_item = TextureRect.new()
	_sp_item.texture = _tex.leaf_item
	_sp_item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sp_item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	splash.add_child(_sp_item)
	_sp_status = _label("Abrindo o Bosque de Âmbar…", 13, Color("#e9d8a6"), false)
	_sp_status.modulate.a = 0.85
	_sp_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	splash.add_child(_sp_status)
	var bg := ColorRect.new()
	bg.color = Color(1, 1, 1, 0x1a / 255.0)
	bg.name = "SpBar"
	splash.add_child(bg)
	_sp_bar = ColorRect.new()
	_sp_bar.color = Color("#e2bf6a")
	bg.add_child(_sp_bar)
	set_splash(0.04, "Abrindo o Bosque de Âmbar…")


func set_splash(p: float, text: String) -> void:
	_sp_status.text = text
	var bg: Control = splash.get_node("SpBar")
	_sp_bar.size = Vector2(bg.size.x * clampf(p, 0.0, 1.0), bg.size.y)


func hide_splash() -> void:
	var tw := create_tween()
	tw.tween_property(splash, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func(): splash.visible = false)


# ---------- menu inicial ----------
class TitleEntry extends Control:
	var menu
	var act := ""
	var text := ""
	var icon: Texture2D
	var selected := false

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			accept_event()
			menu._entry_tap(self)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var t: float = menu._t
		var sc := 1.025 if selected else 1.0
		draw_set_transform(size / 2.0 * (1.0 - sc), 0.0, Vector2(sc, sc))
		# ondas de choque (3, a cada 0,6 s) atrás da placa
		if selected:
			for k in 3:
				var p := fposmod(t - k * 0.6, 1.8) / 1.8
				var e := 1.0 - pow(1.0 - p, 3.0)
				var s := 1.0 + 0.22 * e
				var a := 0.95 - 0.6 * minf(1.0, p / 0.65) if p < 0.65 else 0.35 * (1.0 - (p - 0.65) / 0.35)
				var r := Rect2(size / 2.0 - size * s / 2.0, size * s)
				var sb := StyleBoxFlat.new()
				sb.draw_center = false
				sb.set_border_width_all(2)
				sb.set_corner_radius_all(18)
				sb.border_color = Color(140 / 255.0, 1, 246 / 255.0, 0.95 * a)
				sb.shadow_color = Color(90 / 255.0, 1, 240 / 255.0, 0.5 * a)
				sb.shadow_size = 4
				draw_style_box(sb, r)
		draw_texture_rect(menu._tex.plate_sel if selected else menu._tex.plate, Rect2(Vector2.ZERO, size), false)
		# ícone: 12% da largura, centrado a 49% da altura, 10% da esquerda
		var iw := w * 0.12
		var isz: Vector2 = icon.get_size()
		var k2 := minf(iw / isz.x, iw / isz.y)
		var ir := Rect2(w * 0.10 + (iw - isz.x * k2) / 2.0, h * 0.49 - isz.y * k2 / 2.0, isz.x * k2, isz.y * k2)
		draw_texture_rect(icon, Rect2(ir.position + Vector2(0, 2), ir.size), false, Color(0, 0, 0, 0.6))
		draw_texture_rect(icon, ir, false)
		# rótulo
		var fs := int(round(w * 0.105))
		var f: Font = menu.font
		var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var box_x := w * 0.19
		var box_w := w * (1.0 - 0.19 - 0.08)
		var base := Vector2(box_x + (box_w - tw) / 2.0, h * 0.49 + (f.get_ascent(fs) - f.get_descent(fs)) / 2.0)
		draw_string(f, base + Vector2(1, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.7))
		draw_string_outline(f, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, INK)
		draw_string(f, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD)
		# esferas nas pontas (piscam com a placa escolhida)
		var oa := 1.0
		if selected:
			oa = 0.625 + 0.375 * cos(t * TAU / 1.1)
		for c in [Vector2(0.04545, 0.4908), Vector2(0.9547, 0.4899)]:
			var rr := Vector2(w * 0.033, h * 0.162)
			draw_texture_rect(menu._orb_tex, Rect2(Vector2(w * c.x, h * c.y) - rr, rr * 2.0), false, Color(1, 1, 1, oa))
			var hr := Vector2(w * 0.011, h * 0.048)
			draw_texture_rect(menu._hl_tex, Rect2(Vector2(w * (c.x - 0.011), h * (c.y - 0.053)) - hr, hr * 2.0), false, Color(1, 1, 1, oa))
		# folha de âmbar na frente da escolhida
		if selected:
			var lw := w * 0.16
			var lt: Texture2D = menu._tex.leaf
			draw_texture_rect(lt, Rect2(-w * 0.19, h * 0.5 - lw / 2.0, lw, lw), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class FxLayer extends Control:
	var menu
	func _draw() -> void:
		menu._draw_fx(self)


func _make_flies() -> void:
	var home := [[17, 301], [315, 444], [648, 503], [785, 550], [857, 551], [1007, 505], [1059, 574], [664, 582], [619, 655], [821, 648], [841, 723], [184, 707], [1423, 763]]
	for p in home:
		_flies.append({"hx": float(p[0]), "hy": float(p[1])})
	while _flies.size() < 30:
		var x := 60 + _rnd() * 1540
		var y := 560 + _rnd() * 330
		if x > 1130 and y < 745:
			continue
		_flies.append({"hx": x, "hy": y})
	for f in _flies:
		f.R = 28 + _rnd() * 95
		f.sp = 0.12 + _rnd() * 0.22
		f.p1 = _rnd() * 6.28
		f.p2 = _rnd() * 6.28
		f.p3 = _rnd() * 6.28
		f.per = 1.4 + _rnd() * 3.2
		f.ph = _rnd() * 6.28
		f.size = 26 + _rnd() * 18


func _rnd() -> float:
	_seed = (_seed * 16807) % 2147483647
	return _seed / 2147483647.0


# luar, poças de luz no caminho e vaga-lumes da tela inicial (somados à arte)
func _draw_fx(c: Control) -> void:
	var K := c.size.x / IW
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(K, K))
	var t := _t
	var moon := Vector2(1320, 95)
	var p := 0.5 + 0.5 * sin(t * TAU / 6.0)
	var flick := 0.04 * sin(t * 9.3) + 0.02 * sin(t * 23.1)
	var big := 300 + p * 40
	c.draw_texture_rect(_glow_moon, Rect2(moon - Vector2(big, big) / 2, Vector2(big, big)), false, Color(1, 1, 1, 0.55 + 0.25 * p + flick))
	c.draw_texture_rect(_glow_moon, Rect2(moon - Vector2(75, 75), Vector2(150, 150)), false, Color(1, 1, 1, 0.75 + 0.2 * p))
	c.draw_texture_rect(_glow_moon, Rect2(moon - Vector2(70, 70), Vector2(140, 140)), false, Color(1, 1, 1, 0.95))
	var pulse := 0.82 + 0.18 * sin(t * 0.9)
	for q in [[930, 760, 360, 0.20], [895, 640, 190, 0.12], [1010, 805, 170, 0.10]]:
		var r: float = q[2]
		c.draw_texture_rect(_glow_pool, Rect2(q[0] - r, q[1] - r * 0.3, r * 2, r * 0.6), false, Color(1, 1, 1, q[3] * pulse))
	for f in _flies:
		var w: float = f.sp
		var x: float = f.hx + f.R * (0.7 * sin(t * w + f.p1) + 0.3 * sin(t * w * 2.3 + f.p2))
		var y: float = f.hy + f.R * 0.45 * sin(t * w * 1.7 + f.p3)
		x = clampf(x, 8, IW - 8)
		y = clampf(y, 8, IH - 8)
		var ph := fmod(t / f.per + f.ph / 6.283, 1.0)
		var b := pow(maxf(0.0, sin(ph * 6.283)), 5) * 0.95 + 0.08
		var s: float = f.size * (0.7 + 0.5 * b)
		c.draw_texture_rect(_glow_fly, Rect2(x - s / 2, y - s / 2, s, s), false, Color(1, 1, 1, minf(1.0, b * 1.1)))
		c.draw_circle(Vector2(x, y), 1.6, Color(1, 250 / 255.0, 215 / 255.0, minf(1.0, 0.4 + b * 0.6)))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _build_title() -> void:
	title = Control.new()
	_full(title)
	title.mouse_filter = Control.MOUSE_FILTER_STOP
	title.gui_input.connect(_title_input)
	add_child(title)
	title.add_child(_rect(Color("#050a10")))
	_scene = TextureRect.new()
	_scene.texture = _tex.scene
	_scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scene.stretch_mode = TextureRect.STRETCH_SCALE
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(_scene)
	_fx = FxLayer.new()
	_fx.menu = self
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fx.material = add
	title.add_child(_fx)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(_stage)
	_logo = TextureRect.new()
	_logo.texture = _tex.logo
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_logo)
	var defs := [["continue", "Continuar", "ic_continue", 69.08, 39.32], ["new", "Novo Jogo", "ic_new", 69.38, 49.10],
		["options", "Opções", "ic_options", 69.38, 58.98], ["credits", "Créditos", "ic_credits", 69.38, 68.87]]
	for d in defs:
		var e := TitleEntry.new()
		e.menu = self
		e.act = d[0]
		e.text = d[1]
		e.icon = _tex[d[2]]
		e.set_meta("pos", Vector2(d[3], d[4]))
		e.mouse_filter = Control.MOUSE_FILTER_STOP
		_stage.add_child(e)
		_entries.append(e)
	_press = _label("◆  Toque para começar  ◆", 16)
	_press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage.add_child(_press)
	_build_info()
	_build_opts()
	_select(0)


func _build_info() -> void:
	_info = Control.new()
	_full(_info)
	_info.visible = false
	_info.mouse_filter = Control.MOUSE_FILTER_STOP
	title.add_child(_info)
	_info.add_child(_rect(Color(5 / 255.0, 10 / 255.0, 16 / 255.0, 0.72)))
	var card := PanelContainer.new()
	card.name = "Card"
	card.add_theme_stylebox_override("panel", _panel_box())
	_info.add_child(card)
	var v := VBoxContainer.new()
	v.name = "VBoxContainer"
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	_info_title = _label("", 22)
	_info_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_info_title)
	var sc := ScrollContainer.new()
	sc.name = "Scroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_info_text = _label("", 14, Color("#fff3d1"), false)
	_info_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_info_text)
	var b := _pick("Voltar", func(): _info.visible = false)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)


func show_info(t: String, text: String) -> void:
	_info_title.text = t
	_info_text.text = text
	_info.visible = true
	_layout()


func _build_opts() -> void:
	_opts = Control.new()
	_full(_opts)
	_opts.visible = false
	_opts.mouse_filter = Control.MOUSE_FILTER_STOP
	title.add_child(_opts)
	_opts.add_child(_rect(Color(5 / 255.0, 10 / 255.0, 16 / 255.0, 0.72)))


func _open_opts() -> void:
	for c in _opts.get_children():
		if c.name == "Card":
			c.queue_free()
	var card := PanelContainer.new()
	card.name = "Card"
	card.add_theme_stylebox_override("panel", _panel_box())
	_opts.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	var h := _label("Opções", 20)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	var sc := ScrollContainer.new()
	sc.name = "Scroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var rows := _settings_rows(true)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(rows)
	var b := _pick("Voltar", func(): _opts.visible = false)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	_opts.visible = true
	_layout()


func _select(i: int) -> void:
	_sel = posmod(i, _entries.size())
	for k in _entries.size():
		_entries[k].selected = k == _sel


func _entry_tap(e) -> void:
	if _info.visible or _opts.visible:
		return
	var i := _entries.find(e)
	if i != _sel:
		_select(i)
		return
	match e.act:
		"options":
			_open_opts()
		"credits":
			show_info("Créditos", CREDITS)
		"new":
			GameSettings.clear_game()
			has_save = false
			_dismiss(true)
		_:
			_dismiss(false)


func _title_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		if _info.visible or _opts.visible or not title.visible:
			return
		_dismiss(false)


func _unhandled_input(e: InputEvent) -> void:
	if not title.visible or _info.visible:
		return
	if _opts.visible:
		if e.is_action_pressed("ui_cancel"):
			_opts.visible = false
		return
	if e.is_action_pressed("ui_down"):
		_select(_sel + 1)
	elif e.is_action_pressed("ui_up"):
		_select(_sel - 1)
	elif e.is_action_pressed("ui_accept"):
		_entry_tap(_entries[_sel])


func show_title() -> void:
	title.visible = true
	title.modulate.a = 1.0
	_info.visible = false
	_opts.visible = false
	_ingame.visible = false
	in_game = false
	_select(0)
	_layout()


func _dismiss(fresh: bool) -> void:
	if not title.visible or title.modulate.a < 1.0:
		return
	var tw := create_tween()
	tw.tween_property(title, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func():
		title.visible = false
		show_loading()
		start_requested.emit(fresh))


# ---------- tela de carregamento ----------
func _build_loading() -> void:
	loading = Control.new()
	_full(loading)
	loading.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(loading)
	loading.add_child(_rect(Color("#06100b")))
	var bg := TextureRect.new()
	var img: Image = (_tex.scene as Texture2D).get_image()
	img.resize(140, 79, Image.INTERPOLATE_BILINEAR)   # filter: blur(7px)
	bg.texture = ImageTexture.create_from_image(img)
	bg.name = "Bg"
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg.modulate = Color(0.38 * 1.04, 0.38 * 1.04, 0.38, 1)   # brightness(.38) saturate(1.08)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(bg)
	loading.add_child(bg)
	var vg := TextureRect.new()
	vg.texture = _vignette
	vg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vg.stretch_mode = TextureRect.STRETCH_SCALE
	vg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(vg)
	loading.add_child(vg)
	var card := PanelContainer.new()
	card.name = "Card"
	card.add_theme_stylebox_override("panel", _panel_box())
	loading.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	_ld_logo = TextureRect.new()
	_ld_logo.texture = _tex.logo
	_ld_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ld_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ld_logo.custom_minimum_size = Vector2(190, 190 * 379.0 / 1300.0)
	_ld_logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_ld_logo)
	_ld_label = _label("Preparando o mundo · 0%", 17, Color("#fff6d9"))
	_ld_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_ld_label)
	_ld_bar = Control.new()
	_ld_bar.custom_minimum_size = Vector2(0, 6)
	_ld_bar.draw.connect(func():
		var w := _ld_bar.size.x
		var r := Rect2(w * 0.14, 0, w * 0.72, 6)
		_ld_bar.draw_rect(r, Color(1, 1, 1, 0x1f / 255.0))
		var fr := Rect2(r.position, Vector2(r.size.x * _ld_pct, 6))
		if fr.size.x > 0:
			_ld_bar.draw_rect(fr, Color("#c99a3c"))
			_ld_bar.draw_rect(Rect2(fr.position + Vector2(fr.size.x * 0.5, 0), Vector2(fr.size.x * 0.5, 6)), Color("#ecc56b")))
	v.add_child(_ld_bar)
	_ld_tip = _label(LOAD_TIPS[3], 13, Color("#e8e7ce"), false)
	_ld_tip.modulate.a = 0.8
	_ld_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ld_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_ld_tip)


func show_loading() -> void:
	loading.visible = true
	loading.modulate.a = 1.0
	_ld_pct = 0.0
	_tip_t = 0.0
	_ld_label.text = "Preparando o mundo · 0%"
	_layout()


func set_loading(p: float, text := "") -> void:
	_ld_pct = clampf(p, 0.0, 1.0)
	_ld_label.text = text if text != "" else "Preparando o mundo · %d%%" % int(round(_ld_pct * 100.0))
	_ld_bar.queue_redraw()


func hide_loading() -> void:
	var tw := create_tween()
	tw.tween_property(loading, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func():
		loading.visible = false
		in_game = true
		_ingame.visible = true)


# ---------- no jogo: engrenagem e painel ----------
func _build_ingame() -> void:
	_ingame = Control.new()
	_full(_ingame)
	_ingame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ingame)
	_gear = TextureButton.new()
	_gear.texture_normal = _tex.gear
	_gear.ignore_texture_size = true
	_gear.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_gear.position = Vector2(67 + 4, 6 + 4)
	_gear.size = Vector2(34, 34)
	_gear.focus_mode = Control.FOCUS_NONE
	_gear.pressed.connect(_toggle_panel)
	_ingame.add_child(_gear)


func panel_open() -> bool:
	return _ingame.has_node("Back")


func _toggle_panel() -> void:
	if panel_open():
		_close_panel()
		return
	var back := ColorRect.new()
	back.name = "Back"
	back.color = Color(1, 1, 1, 1)
	_full(back)
	# cenário ofuscado atrás das configurações: desfocado e escurecido
	var bm := ShaderMaterial.new()
	bm.shader = load("res://scripts/backdrop_blur.gdshader")
	bm.set_shader_parameter("radius", 3.0)
	bm.set_shader_parameter("lod", 2.0)
	back.material = bm
	var dim := ColorRect.new()
	dim.color = Color(5 / 255.0, 9 / 255.0, 13 / 255.0, 0.42)
	_full(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(dim)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	back.gui_input.connect(func(e):
		if e is InputEventMouseButton and not e.pressed:
			_close_panel())
	_ingame.add_child(back)
	var card := PanelContainer.new()
	card.name = "Panel"
	var sb := _panel_box()
	sb.content_margin_left = 30 + 6
	sb.content_margin_right = 30 + 6
	sb.content_margin_top = 30 + 4
	sb.content_margin_bottom = 30 + 4
	card.add_theme_stylebox_override("panel", sb)
	back.add_child(card)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(sc)
	var rows := _settings_rows(false)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(rows)
	_ingame.move_child(_gear, -1)
	_layout()


func _close_panel() -> void:
	if _ingame.has_node("Back"):
		var b := _ingame.get_node("Back")
		_ingame.remove_child(b)
		b.queue_free()


func _panel_box() -> StyleBoxTexture:
	var sb := _box("panel", Vector4(72, 72, 72, 72), Vector4(30, 30, 30, 30), true)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 30
	sb.content_margin_bottom = 30
	return sb


# ---------- controles do painel (arte da v448/v462) ----------
func _pick(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 14)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, GOLD)
	b.add_theme_color_override("font_outline_color", INK)
	b.add_theme_constant_override("outline_size", 3)
	var n := _box("btn", Vector4(40, 18, 40, 18), Vector4(22, 10, 22, 10))
	var p := _box("btn_press", Vector4(40, 18, 40, 18), Vector4(22, 10, 22, 10))
	for sb in [n, p]:
		sb.content_margin_left = 28
		sb.content_margin_right = 28
		sb.content_margin_top = 0
		sb.content_margin_bottom = 4
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", p)
	b.custom_minimum_size = Vector2(0, 36)
	b.pressed.connect(cb)
	b.draw.connect(func():
		var w := b.size.x
		for x in [9.07, w - 9.04]:
			b.draw_texture_rect(_orb_tex, Rect2(x - 5.5, 17.75 - 5.5, 11, 11), false)
			b.draw_texture_rect(_hl_tex, Rect2(x - 1.8 - 1.8, 15.95 - 1.8, 3.6, 3.6), false))
	return b


class Toggle extends Control:
	var on := false
	var off_tex: Texture2D
	var on_tex: Texture2D
	var cb: Callable
	var _a := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(53, 34)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			accept_event()
			on = not on
			cb.call(on)

	func _process(dt: float) -> void:
		_a = move_toward(_a, 1.0 if on else 0.0, dt / 0.15)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, Vector2(53, 34))
		draw_texture_rect(off_tex, r, false)
		if _a > 0.0:
			draw_texture_rect(on_tex, r, false, Color(1, 1, 1, _a))
			var p := 0.75 + 0.25 * cos(Time.get_ticks_msec() * 0.001 * TAU / 2.2)
			var c := Vector2(53 * 0.673, 34 * 0.488)
			draw_circle(c, 10, Color(80 / 255.0, 240 / 255.0, 220 / 255.0, 0.15 * _a * p))
			draw_circle(c, 6, Color(120 / 255.0, 1, 236 / 255.0, 0.35 * _a * p))


func _toggle(on: bool, cb: Callable) -> Toggle:
	var t := Toggle.new()
	t.on = on
	t._a = 1.0 if on else 0.0
	t.off_tex = _tex.toggle_off
	t.on_tex = _tex.toggle_on
	t.cb = cb
	return t


class VolSlider extends Control:
	var value := 100
	var track: Texture2D
	var fill: Texture2D
	var thumb: Texture2D
	var out: Label
	var cb: Callable

	func _init() -> void:
		custom_minimum_size = Vector2(110, 24)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(e: InputEvent) -> void:
		var pos := Vector2.INF
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			pos = e.position
		elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			pos = e.position
		if pos == Vector2.INF:
			return
		accept_event()
		var v := int(round(clampf((pos.x - 12) / maxf(1.0, size.x - 24), 0.0, 1.0) * 20.0)) * 5
		if v != value:
			value = v
			out.text = "%d%%" % value
			cb.call(value)
			queue_redraw()

	func _draw() -> void:
		var p := value / 100.0
		var tr := Rect2(0, 6, size.x, 12)
		draw_texture_rect(track, tr, false)
		if p > 0:
			draw_texture_rect(fill, Rect2(4, 6 + 12 * 0.2, (size.x - 8) * p, 12 * 0.6), false)
		var x := 12 + (size.x - 24) * p
		draw_texture_rect(thumb, Rect2(x - 12, 0, 24, 24), false)


func _slider(v: int, cb: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	var s := VolSlider.new()
	s.value = v
	s.track = _tex.range_track
	s.fill = _tex.range_fill
	s.thumb = _tex.range_thumb
	s.cb = cb
	var o := _label("%d%%" % v, 13)
	o.custom_minimum_size = Vector2(42, 0)
	o.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.out = o
	h.add_child(s)
	h.add_child(o)
	return h


func _select_box(opts: Array, cur: String, cb: Callable) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.fit_to_longest_item = false
	o.add_theme_font_override("font", font)
	o.add_theme_font_size_override("font_size", 13)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		o.add_theme_color_override(k, GOLD)
	var sb := _box("select", Vector4(12, 10, 36, 10), Vector4(11, 9, 32, 9))
	sb.content_margin_left = 13
	sb.content_margin_right = 34
	o.add_theme_stylebox_override("normal", sb)
	o.add_theme_stylebox_override("hover", sb)
	o.add_theme_stylebox_override("pressed", sb)
	o.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	o.add_theme_constant_override("arrow_margin", 4)
	o.add_theme_icon_override("arrow", ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8)))
	o.custom_minimum_size = Vector2(140, 36)
	var pm := o.get_popup()
	pm.add_theme_font_override("font", font)
	pm.add_theme_font_size_override("font_size", 15)
	pm.add_theme_color_override("font_color", Color("#fffbe1"))
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color("#16201b")
	psb.border_color = Color("#c99a3c")
	psb.set_border_width_all(1)
	psb.set_content_margin_all(6)
	pm.add_theme_stylebox_override("panel", psb)
	var sel := 0
	for i in opts.size():
		o.add_item(opts[i][1], i)
		if opts[i][0] == cur:
			sel = i
	o.select(sel)
	o.item_selected.connect(func(i): cb.call(opts[i][0]))
	return o


func _row(v: VBoxContainer, text: String, ctl: Control) -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(0, 43)
	h.add_theme_constant_override("separation", 10)
	var l := _label(text, 13)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	ctl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ctl)
	v.add_child(h)
	var line := ColorRect.new()
	line.color = Color(213 / 255.0, 213 / 255.0, 154 / 255.0, 0x35 / 255.0)
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(line)


func _set_opt(key: String, value) -> void:
	settings.set(key, value)
	settings.save_file()
	settings_changed.emit(key)


func _settings_rows(in_title: bool) -> VBoxContainer:
	var s := settings
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_row(v, "Hora do bioma", _select_box(TIME_MODES, s.time_mode, func(x): _set_opt("time_mode", x)))
	_row(v, "Zoom da câmera", _select_box([["0.8", "Perto"], ["0.7", "Médio"], ["0.6", "Longe"]], "%.1f" % s.zoom, func(x): _set_opt("zoom", float(x))))
	_row(v, "Tela cheia imersiva", _toggle(s.fullscreen, func(x): _set_opt("fullscreen", x)))
	_row(v, "Animação da água", _toggle(s.water_anim, func(x): _set_opt("water_anim", x)))
	_row(v, "Animação das árvores", _toggle(s.tree_anim, func(x): _set_opt("tree_anim", x)))
	_row(v, "Animação das plantas", _toggle(s.plant_anim, func(x): _set_opt("plant_anim", x)))
	_row(v, "Conexão", _select_box([["online", "Online"], ["offline", "Offline"]], s.connection, func(x): _set_opt("connection", x)))
	# o lambda guarda a variável pelo valor de quando nasce: o botão vai num dicionário (referência)
	var hold := {}
	var wb := _pick(WEATHER_LABELS[s.weather], func():
		var i := WEATHER_MODES.find(settings.weather)
		var nx: String = WEATHER_MODES[(i + 1) % WEATHER_MODES.size()]
		settings.weather = nx
		if hold.has("b") and is_instance_valid(hold.b):
			hold.b.text = WEATHER_LABELS[nx]
		settings.save_file()
		settings_changed.emit("weather"))
	hold.b = wb
	_row(v, "Clima", wb)
	_row(v, "DBG", _toggle(s.debug, func(x): _set_opt("debug", x)))
	_row(v, "Qualidade árvores", _select_box(QUALITY, s.q_trees, func(x): _set_opt("q_trees", x)))
	_row(v, "Qualidade movimento", _select_box(QUALITY, s.q_motion, func(x): _set_opt("q_motion", x)))
	_row(v, "Qualidade água", _select_box(QUALITY, s.q_water, func(x): _set_opt("q_water", x)))
	_row(v, "Qualidade pixels", _select_box(QUALITY_PX, s.q_pixels, func(x): _set_opt("q_pixels", x)))
	_row(v, "Luz", _toggle(s.light, func(x): _set_opt("light", x)))
	var fx := [["0", "Automático (8)"]]
	for i in range(1, 21):
		fx.append([str(i), str(i)])
	_row(v, "Feixe do Olhar", _select_box(fx, str(s.feixe), func(x): _set_opt("feixe", int(x))))
	_row(v, "Sons do jogo", _slider(s.sfx, func(x): _set_opt("sfx", x)))
	_row(v, "Música", _slider(s.music, func(x): _set_opt("music", x)))
	if not in_title:
		_row(v, "Menu", _pick("Voltar ao menu", func():
			_close_panel()
			back_to_menu_requested.emit()))
	_row(v, "Sair", _pick("Sair", func(): get_tree().quit()))
	v.remove_child(v.get_child(v.get_child_count() - 1))   # sem linha depois da última
	return v


# ---------- posições (CSS da v508) ----------
func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	var vw := vs.x
	var vh := vs.y
	# abertura
	var lw := minf(vw * 0.62, 420.0)
	var lh := lw * 379.0 / 1300.0
	var iw := minf(vw * 0.05, 34.0)
	var ih := iw * 98.0 / 123.0
	var bw := minf(vw * 0.52, 320.0)
	var gap := vh * 0.05
	var total := lh + gap + ih + gap + 18 + gap - vh * 0.03 + 4
	var y := (vh - total) / 2.0
	_sp_logo.position = Vector2((vw - lw) / 2.0, y)
	_sp_logo.size = Vector2(lw, lh)
	_sp_logo.pivot_offset = Vector2(lw / 2.0, lh * 0.6)
	y += lh + gap
	_sp_item.position = Vector2((vw - iw) / 2.0, y)
	_sp_item.size = Vector2(iw, ih)
	_sp_item.pivot_offset = Vector2(iw, ih) / 2.0
	y += ih + gap
	_sp_status.position = Vector2(0, y)
	_sp_status.size = Vector2(vw, 18)
	y += 18 + gap - vh * 0.03
	var bar: Control = splash.get_node("SpBar")
	bar.position = Vector2((vw - bw) / 2.0, y)
	bar.size = Vector2(bw, 4)
	# menu inicial: arte cobrindo a tela; palco 1672x941 contido
	var cw := maxf(vw, vh * ASPECT)
	var ch := cw / ASPECT
	_scene.position = Vector2((vw - cw) / 2.0, (vh - ch) / 2.0)
	_scene.size = Vector2(cw, ch)
	_fx.position = _scene.position
	_fx.size = _scene.size
	var sw := minf(vw, vh * ASPECT)
	var shh := sw / ASPECT
	_stage.position = Vector2((vw - sw) / 2.0, (vh - shh) / 2.0)
	_stage.size = Vector2(sw, shh)
	var gw := sw * 0.496
	_logo.size = Vector2(gw, gw * 379.0 / 1300.0)
	_logo.position = Vector2((sw - gw) / 2.0, shh * 0.012)
	_logo.pivot_offset = Vector2(gw / 2.0, _logo.size.y * 0.6)
	for e in _entries:
		var p: Vector2 = e.get_meta("pos")
		var ew := sw * 0.235
		e.position = Vector2(sw * p.x / 100.0, shh * p.y / 100.0)
		e.size = Vector2(ew, ew * 148.0 / 720.0)
		e.pivot_offset = e.size / 2.0
	var fs := int(clampf(vw * 0.021, 12.0, 21.0))
	_press.add_theme_font_size_override("font_size", fs)
	_press.position = Vector2(0, shh * 0.902)
	_press.size = Vector2(sw, fs + 6)
	# Créditos e Opções do menu
	var ic: Control = _info.get_node("Card")
	var icw := minf(520.0, vw * 0.8)
	ic.custom_minimum_size = Vector2(icw, 0)
	var isc: ScrollContainer = ic.get_node("VBoxContainer/Scroll") if ic.has_node("VBoxContainer/Scroll") else null
	_info_text.custom_minimum_size = Vector2(icw - 76, 0)
	if isc:
		isc.custom_minimum_size = Vector2(icw - 60, minf(vh * 0.5, 230.0))
	ic.reset_size()
	ic.position = (vs - ic.size) / 2.0
	if _opts.has_node("Card"):
		var oc: Control = _opts.get_node("Card")
		var ow := minf(380.0, vw * 0.92)
		oc.custom_minimum_size = Vector2(ow, minf(vh * 0.92, 560.0))
		oc.size = oc.custom_minimum_size
		oc.position = (vs - oc.size) / 2.0
	# carregamento
	var lc: Control = loading.get_node("Card")
	var lcw := minf(430.0, vw * 0.9)
	lc.custom_minimum_size = Vector2(lcw, 0)
	_ld_tip.custom_minimum_size = Vector2(lcw - 60, 0)
	lc.reset_size()
	lc.position = (vs - lc.size) / 2.0
	_ld_logo.pivot_offset = _ld_logo.custom_minimum_size * Vector2(0.5, 0.6)
	# painel da engrenagem
	if _ingame.has_node("Back/Panel"):
		var pc: Control = _ingame.get_node("Back/Panel")
		pc.custom_minimum_size = Vector2(minf(340.0, vw * 0.88), minf(vh * 0.84, 540.0))
		pc.size = pc.custom_minimum_size
		pc.position = (vs - pc.size) / 2.0


func _process(dt: float) -> void:
	_t += dt
	if _gear:
		_gear.visible = not (gear_hidden.is_valid() and bool(gear_hidden.call()))
	# respiração do logo (logoBreath: 4,6 s, sobe 5 px, gira ±0,7°, escala 1,022) e a folha girando
	var b := 0.5 - 0.5 * cos(_t * TAU / 4.6)
	for l in [_logo, _sp_logo, _ld_logo]:
		l.rotation = deg_to_rad(-0.7 + 1.4 * b)
		l.scale = Vector2.ONE * (1.0 + 0.022 * b)
	_logo.position.y = _stage.size.y * 0.012 - 5.0 * b
	_sp_item.rotation = fmod(_t / 1.6, 1.0) * TAU
	if title.visible:
		_press.modulate.a = 0.78 + 0.22 * (0.5 - 0.5 * cos(_t * TAU / 2.6))
		_fx.queue_redraw()
		for e in _entries:
			e.queue_redraw()
	if loading.visible:
		_tip_t += dt
		if _tip_t > 4.5:
			_tip_t = 0.0
			_ld_tip.text = LOAD_TIPS[_tip_i % LOAD_TIPS.size()]
			_tip_i += 1
