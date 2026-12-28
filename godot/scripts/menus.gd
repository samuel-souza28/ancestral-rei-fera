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
const CREDITS := "Ancestral: Rei Fera — protótipo do Bosque de Âmbar.\n\nEFEITOS VISUAIS\nPVFX Foundry — Studio Deimos (CC0): VFX from PVFX Foundry by Studio Deimos\nAura de raios das Pisadas: Pixel Art Skill Animations – Lightning — Frostwindz\n\nMONSTROS\nSlimes (vista de cima): Free Slime Mobs — CraftPix.net\nCaranguejo de Obsidiana: Obsidian Crab v1.0 — autor a confirmar\n\nMONSTROS (fungos e Tronco)\nFungal Horde — Mushroom Monster Pack v1.0 (FULL), autor não indicado no pacote\nTronco de Âmbar: sprites criados pelo desenvolvedor do jogo\nBesouro de Âmbar e Pedras Rúnicas: sprites criados pelo desenvolvedor do jogo\n\nPORTAIS E RUNAS\nFree Pixel Portals & Runes v1.1.0 — Mira Forge (miraforge.itch.io)\n\nSONS\nPUNCH90 SFX Library v1.0 — Nancy Sadkov (nancygold.itch.io)\nPassos do Jin: Character Footsteps (Dirt & Grass) – Pack 1 — Nebula Audio (nebula-audio.itch.io), livre de royalties; adaptados para o jogo\n\nINTERFACE\nBarras de vida e molduras: Pixel UI pack 3 (Basic Pixel Health bar and Scroll bar) — BDragon1727 (bdragon1727.itch.io)\n\nTEXTOS FLUTUANTES\nPixel Floating Text & Damage Numbers — Riclmbr (riclmbr.itch.io), CC0\n\nFONTE\nGaia Âmbar Dourada — criada pelo autor do jogo\n\nANÉIS DE RECARGA\nDesenhados por código para o jogo\n\nMONTANHAS\nLPC Mountains 2 — bluecarrot16, a partir de: Liberated Pixel Cup Base Assets (Lanea Zimmerman/Sharm, CC-BY-SA 3.0 / CC-BY 3.0 / GPL 3.0); [LPC] Basalt Column Caverns (ElizaWy, CC-BY-SA 3.0); ZRPG Tiles (Jetrel, Zabin, Hyptosis, Sharm, Open Pixel Project, CC-BY-SA 3.0+); RPG Tiles: Cobble stone paths & town objects (Zabin, Daneeklu, Jetrel, Hyptosis, Redshrike, Bertram, CC-BY-SA 3.0); 2d Lost Garden Zelda style tiles 32x32 (Daniel Cook, Jetrel, Saphy/TMW, Zabin, Bertram, CC-BY 3.0); 32x32 RPG Tiles Forest (Stephen Challener e Open Surge, CC-BY 3.0); 16x16 Game Assets (George Bailey, CC-BY 4.0); RPG Terrains (Rayane Félix, CC-BY-SA 3.0); Outdoor 32x32 tileset (Buch, CC0); Evol Online ground (Bagzie, IvanMorve, Len, Reid, Crush, CC-BY-SA 3.0); Tileset and Characters - Unfinished (Libz0rzz, CC0); The Mana World: Forest Tileset (Saphy, Leonard Pabin/Len, GPL v2). Fonte: opengameart.org. As peças das montanhas, montadas e recoloridas para o jogo, seguem as mesmas licenças."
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
var _stage: Control
var _vivo: MenuVivo
var _vivo_vp: SubViewport
var _vivo_tam := Vector2.ZERO
var _vivo_fora := 0.0              # segundos com o menu escondido; depois de 5 s a paisagem sai da memória (1.2.5)
var _escala := 0.8                    # tamanho da cena do menu; cai sozinho se o aparelho não der conta
var _tempos: Array = []
var _logo: TextureRect
var _entries: Array = []
var _sel := 0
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
var _ld_item: TextureRect
var _ld_pct := 0.0
var _tip_i := 3
var _tip_t := 0.0
var _gear: TextureButton
var gear_hidden: Callable        # janelas do jogo abertas (mochila, atributos, mapa): a engrenagem some
var _ingame: Control
var in_game := false
var _orb_tex: Texture2D
var _hl_tex: Texture2D
var _vignette: Texture2D


func _ready() -> void:
	layer = 50
	font = load("res://assets/menu/gaia.woff2")
	_orb_tex = _orb()
	_hl_tex = _soft(48, Color(1, 1, 1, 0.9))
	for k in [
			"panel", "btn", "btn_press", "btn_focus", "range_fill", "range_track", "range_thumb", "select", "toggle_off", "toggle_on", "gear"]:
		_tex[k] = load("res://assets/menu/%s.png" % k)
	_tex.logo = load("res://assets/menu/vivo/logo.png")
	_tex.leaf_item = load("res://assets/menu/vivo/folha.png")
	_tex.leaf = load("res://assets/menu/vivo/pata.png")
	_vignette = _make_vignette()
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
# só a palavra: a escolhida cresce, acende em ouro e leva a pata de âmbar ao lado
class TitleEntry extends Control:
	var menu
	var act := ""
	var text := ""
	var selected := false
	var certeza := 0.0
	var _k := 0.0

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			accept_event()
			menu._entry_tap(self)

	func passa(dt: float) -> void:
		_k = lerpf(_k, 1.0 if selected else 0.0, 1.0 - exp(-dt * 10.0))
		certeza = maxf(0.0, certeza - dt)
		queue_redraw()

	func _draw() -> void:
		var f: Font = menu.font
		var s: String = "Apagar e recomeçar?" if certeza > 0.0 else text
		var t: float = menu._t
		var fs := int(size.y * 0.66)
		var tw0 := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		fs = int(fs * minf(1.0, size.x * 0.66 / tw0))
		var sc := 0.88 + 0.16 * _k + 0.012 * sin(t * 2.6) * _k
		var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_set_transform(size / 2.0, 0.0, Vector2(sc, sc))
		var o := Vector2(-tw / 2.0, (f.get_ascent(fs) - f.get_descent(fs)) / 2.0)
		var b := 0.5 + 0.5 * sin(t * 2.6)
		if _k > 0.02:
			var g := Vector2(tw * 0.80, size.y * 0.95)
			draw_texture_rect(menu._hl_tex, Rect2(-g, g * 2.0), false, Color(1.0, 0.62, 0.20, (0.20 + 0.10 * b) * _k))
		draw_string_outline(f, o + Vector2(0, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color(0.04, 0.03, 0.05, 0.42))
		draw_string_outline(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color("#1c1016"))
		draw_string(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ff9d6b") if certeza > 0.0 else Color("#f3e8cf").lerp(Color("#ffd166"), _k))
		if _k > 0.02:
			var lw := size.y * 0.62
			var x := tw / 2.0 + lw * (0.75 + 0.10 * b)
			for d in [-1.0, 1.0]:
				draw_texture_rect(menu._tex.leaf, Rect2(d * x - lw / 2.0, -lw / 2.0, lw, lw), false, Color(1, 1, 1, _k))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _build_title() -> void:
	title = Control.new()
	_full(title)
	title.mouse_filter = Control.MOUSE_FILTER_STOP
	title.gui_input.connect(_title_input)
	add_child(title)
	_vivo = MenuVivo.new()
	# a cena é desenhada numa tela própria, um pouco menor que a do aparelho; as palavras e o logo ficam por cima, nítidos
	_vivo_vp = SubViewport.new()
	_vivo_vp.disable_3d = true
	_vivo_vp.gui_disable_input = true
	_vivo_vp.size_2d_override_stretch = true
	_vivo_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	title.add_child(_vivo_vp)
	_vivo_vp.add_child(_vivo)
	var tela := TextureRect.new()
	_full(tela)
	tela.texture = _vivo_vp.get_texture()
	tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tela.stretch_mode = TextureRect.STRETCH_SCALE
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(tela)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(_stage)
	_logo = TextureRect.new()
	_logo.texture = _tex.logo
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_logo)
	var defs := [["continue", "Continuar"], ["new", "Novo Jogo"], ["options", "Opções"], ["credits", "Créditos"]]
	for d in defs:
		var e := TitleEntry.new()
		e.menu = self
		e.act = d[0]
		e.text = d[1]
		e.mouse_filter = Control.MOUSE_FILTER_STOP
		_stage.add_child(e)
		_entries.append(e)
	_versao = _label("Versão " + Atualiza.versao(), 13, Color("#fff3d1"))      # sempre à vista, no canto de baixo à direita
	_versao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_versao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_versao.modulate.a = 0.88
	_stage.add_child(_versao)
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


var _versao: Label
var _fecha: Button
func _atualiza() -> void:
	Atualiza.escolhe(func(t: String, pronto: bool):
		_opts.visible = false
		show_info("Atualização", t)
		if pronto and _fecha == null:
			_fecha = _pick("Fechar o jogo", func(): get_tree().quit())
			_fecha.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_info.get_node("Card/VBoxContainer").add_child(_fecha)
			_layout())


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
	if e.act == "new" and has_save and e.certeza <= 0.0:   # começar de novo apaga o jogo salvo: pergunta antes
		e.certeza = 3.5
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
		if _vivo:
			_vivo.sopra(e.position)      # tocar na paisagem solta folhas; quem começa o jogo é a palavra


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
	Atualiza.abriu_bem()
	if _vivo == null:                 # a paisagem do menu volta (sai da memória durante o jogo)
		_vivo = MenuVivo.new()
		_vivo_vp.add_child(_vivo)
		if _vivo_tam != Vector2.ZERO:
			_vivo.size = _vivo_tam
	_vivo_fora = 0.0
	title.visible = true
	title.modulate.a = 1.0
	_info.visible = false
	_opts.visible = false
	_ingame.visible = false
	in_game = false
	_entries[0].visible = has_save
	_select(0 if has_save else 1)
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
	bg.texture = load("res://assets/menu/vivo/borrado.png")
	bg.name = "Bg"
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg.modulate = Color(0.55, 0.55, 0.55, 1)   # brightness(.38) saturate(1.08)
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
	var fo := CenterContainer.new()        # a folha girando, como na abertura
	fo.custom_minimum_size = Vector2(0, 40)
	_ld_item = TextureRect.new()
	_ld_item.texture = _tex.leaf_item
	_ld_item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ld_item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ld_item.custom_minimum_size = Vector2(34, 34 * 98.0 / 123.0)
	_ld_item.pivot_offset = _ld_item.custom_minimum_size / 2.0
	fo.add_child(_ld_item)
	v.add_child(fo)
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
	back.material = BackdropSnap.material(get_viewport(), 1.0 / 8.0, 1.0, 3.0, 2.0)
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
	if in_title:
		_row(v, "Versão " + Atualiza.versao(), _pick("Atualizar", _atualiza))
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
	_tela_vivo()
	_vivo_tam = vs
	if _vivo:
		_vivo.size = vs
	# menu inicial: o logo no alto e as quatro palavras embaixo dele
	_stage.size = vs
	var gw := minf(vw * 0.44, vh * 0.98)
	_logo.size = Vector2(gw, gw * 379.0 / 1300.0)
	_logo.position = Vector2((vw - gw) / 2.0, vh * 0.035)
	_logo.pivot_offset = Vector2(gw / 2.0, _logo.size.y * 0.6)
	var vis: Array = _entries.filter(func(e): return e.visible)
	var eh := vh * 0.112
	var ey := vh * 0.40 + (4 - vis.size()) * eh * 0.5
	for e in vis:
		e.size = Vector2(minf(vw * 0.36, 300.0), eh)
		e.position = Vector2((vw - e.size.x) / 2.0, ey)
		ey += eh * 1.12
	_versao.size = Vector2(vw * 0.24, 20)
	_versao.position = Vector2(vw * 0.85 - _versao.size.x / 2.0, vh * 0.90 - 10.0)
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


func _tela_vivo() -> void:
	var vs := get_viewport().get_visible_rect().size
	var px := Vector2(DisplayServer.window_get_size()) * _escala
	_vivo_vp.size = Vector2i(maxi(64, int(px.x)), maxi(64, int(px.y)))
	_vivo_vp.size_2d_override = Vector2i(vs)


# mede de segundo em segundo: abaixo de uns 42 quadros, a cena diminui um degrau
func _mede_vivo(dt: float) -> void:
	_tempos.append(dt)
	if _tempos.size() < 45:
		return
	var a := _tempos.duplicate()
	a.sort()
	_tempos.clear()
	if a[22] > 0.024 and _escala > 0.45:
		_escala -= 0.12
		_tela_vivo()


func _process(dt: float) -> void:
	_t += dt
	if _gear:
		_gear.visible = not (gear_hidden.is_valid() and bool(gear_hidden.call()))
	# respiração do logo (logoBreath: 4,6 s, sobe 5 px, gira ±0,7°, escala 1,022) e a folha girando
	var b := 0.5 - 0.5 * cos(_t * TAU / 4.6)
	for l in [_logo, _sp_logo, _ld_logo]:
		l.rotation = deg_to_rad(-0.7 + 1.4 * b)
		l.scale = Vector2.ONE * (1.0 + 0.022 * b)
	_logo.position.y = _stage.size.y * 0.035 - 4.0 * b
	_sp_item.rotation = fmod(_t / 1.6, 1.0) * TAU
	_ld_item.rotation = _sp_item.rotation
	var viva: bool = title.visible and not splash.visible
	_vivo_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if title.visible else SubViewport.UPDATE_DISABLED
	if not title.visible and _vivo != null and not splash.visible:
		_vivo_fora += dt
		if _vivo_fora > 5.0:              # no jogo, a paisagem do menu (~45 MB de imagens) sai da memória
			_vivo.queue_free()
			_vivo = null
	if title.visible and _vivo:
		_vivo_fora = 0.0
		_vivo.avanca(dt)
		if viva:
			_mede_vivo(dt)
		for e in _entries:
			e.passa(dt)
	if loading.visible:
		_tip_t += dt
		if _tip_t > 4.5:
			_tip_t = 0.0
			_ld_tip.text = LOAD_TIPS[_tip_i % LOAD_TIPS.size()]
			_tip_i += 1
