# HUD do protótipo: analógico de runas e botão de correr da v508, medidor de FPS e troca de qualidade.
extends CanvasLayer

const STICK_SIZE := 140.0
const NUB_SIZE := 58.0
const NUB_RANGE := 42.0
const RUN_SIZE := 66.0

var stick_vector := Vector2.ZERO
var run_held := false

var _root: Control
var _stick: TextureRect
var _nub: TextureRect
var _run: TextureRect
var _run_tex: Texture2D
var _run_press_tex: Texture2D
var _label: Label
var _quality: Button
var _fps_panel: PanelContainer
var debug_on := false
var _stick_id := -1
var _run_id := -1
var _btn := {}                   # id -> TextureRect
var _btn_id := {"magic": -1, "jump": -1}
var jump_requested := false
var magic_held := false
signal action_pressed(id: String)
signal action_released(id: String)
var _sharp := true
var jin: Node2D
var vitals: Vitals
var top: HudTop
var skills: SkillBar
var feral: Feral
var _sk_id := -1
var solar: Solar
var main: Node
var game: Node
var loot: Loot
var levels: Levels
var inv: InvUi
var _bag_btn: TextureButton

var _acc := 0.0
var _frames := 0
var _deltas: Array[float] = []  # últimos 5 s
var _deltas_t := 0.0


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# hudV438 da v508: toda a interface na fonte Gaia Âmbar
	var th := Theme.new()
	th.default_font = load("res://assets/menu/gaia.woff2")
	_root.theme = th
	add_child(_root)
	if vitals == null:
		vitals = Vitals.new()
	vitals.name = "Vitals"
	add_child(vitals)
	skills = SkillBar.new()
	skills.name = "SkillBar"
	skills.feral = feral
	skills.vitals = vitals
	skills.player = jin
	_root.add_child(skills)
	top = HudTop.new()
	top.name = "Top"
	top.on_vitals = func(): if ensure_inv(): inv.open_atr()
	top.vitals = vitals
	top.solar = solar
	top.main = main
	_root.add_child(top)

	_stick = TextureRect.new()
	_stick.texture = load("res://assets/ui/stick.webp")
	_stick.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stick.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stick.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(_stick, Vector2(0, 1), Vector2(18, -STICK_SIZE - 16), Vector2(STICK_SIZE, STICK_SIZE))
	_stick.modulate.a = 0.6
	_root.add_child(_stick)

	_nub = TextureRect.new()
	_nub.texture = load("res://assets/ui/nub.webp")
	_nub.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_nub.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_nub.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_nub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nub.size = Vector2(NUB_SIZE, NUB_SIZE)
	_stick.add_child(_nub)
	_place_nub()

	# botões de ação em arco (hudV437js da v508): MAGIA, PULAR e CORRER, 66 px, mesmas margens do analógico
	for id in ["magic", "jump", "run"]:
		var b := TextureRect.new()
		b.texture = load("res://assets/hud/btn_%s.png" % id)
		b.set_meta("tex", b.texture)
		b.set_meta("tex_press", load("res://assets/hud/btn_%s_press.png" % id))
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.size = Vector2(RUN_SIZE, RUN_SIZE)
		b.pivot_offset = b.size / 2.0
		b.modulate.a = 0.6
		_root.add_child(b)
		_btn[id] = b
	_run = _btn.run
	get_viewport().size_changed.connect(_lay_actions)
	_lay_actions()
	# mochila (v463/v466): espelha a engrenagem, no canto direito
	_bag_btn = TextureButton.new()
	_bag_btn.texture_normal = load("res://assets/ui/inv/bag.png")
	_bag_btn.ignore_texture_size = true
	_bag_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_bag_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bag_btn.focus_mode = Control.FOCUS_NONE
	_anchor(_bag_btn, Vector2(1, 0), Vector2(-71 - 34, 10), Vector2(34, 34))
	_bag_btn.pressed.connect(func(): if ensure_inv(): inv.toggle_bag())
	_root.add_child(_bag_btn)
	ensure_inv()

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.55)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(10, 8)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = debug_on       # só aparece com DBG ligado na engrenagem
	panel.position = Vector2(120, 8)
	_fps_panel = panel
	_root.add_child(panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color(1, 0.95, 0.75))
	_label.text = "FPS --"
	panel.add_child(_label)

	_quality = Button.new()
	_quality.add_theme_font_size_override("font_size", 13)
	_anchor(_quality, Vector2(1, 0), Vector2(-160, 8), Vector2(150, 30))
	_quality.focus_mode = Control.FOCUS_NONE
	_quality.pressed.connect(_toggle_quality)
	_quality.visible = false       # a qualidade agora fica na engrenagem (Qualidade pixels)
	_root.add_child(_quality)
	_update_quality_text()


func ensure_inv() -> bool:
	if inv == null and loot != null and is_inside_tree():
		inv = InvUi.new()
		inv.name = "InvUi"
		inv.loot = loot
		inv.levels = levels
		inv.vitals = vitals
		inv.player = jin
		add_child(inv)
	return inv != null


func set_debug(on: bool) -> void:
	debug_on = on
	if _fps_panel:
		_fps_panel.visible = on


func _anchor(c: Control, a: Vector2, off: Vector2, sz: Vector2) -> void:
	# prende o controle a um canto da tela (a = canto, off = deslocamento do canto, sz = tamanho)
	c.anchor_left = a.x
	c.anchor_right = a.x
	c.anchor_top = a.y
	c.anchor_bottom = a.y
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.x + sz.x
	c.offset_bottom = off.y + sz.y


func _toggle_quality() -> void:
	if game:
		game.set_quality((int(game.quality) + 1) % 3)
	else:
		_sharp = not _sharp
		var w := get_tree().root
		w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if _sharp else Window.CONTENT_SCALE_MODE_VIEWPORT
	_update_quality_text()
	_deltas.clear()
	_deltas_t = 0.0


func _update_quality_text() -> void:
	if game:
		_quality.text = "Qualidade: " + game.quality_name()
	else:
		_quality.text = "Qualidade: Nítida" if _sharp else "Qualidade: Leve"


func _place_nub() -> void:
	var c := Vector2(STICK_SIZE, STICK_SIZE) / 2.0
	_nub.position = c - Vector2(NUB_SIZE, NUB_SIZE) / 2.0 + stick_vector * NUB_RANGE


func _stick_hit(p: Vector2) -> bool:
	return _stick.get_global_rect().grow(36).has_point(p)


func _run_hit(p: Vector2) -> bool:
	return _hit("run", p)


func _hit(id: String, p: Vector2) -> bool:
	var b: Control = _btn[id]
	return b.visible and b.get_global_rect().get_center().distance_to(p) <= RUN_SIZE * 0.5 + 6.0


# lay() da v508 (paisagem, barra de habilidades escondida): arco a -49°, passo de 80 px, D = meia altura + 41
func _lay_actions() -> void:
	var vs := get_viewport().get_visible_rect().size
	var th := deg_to_rad(-49.0)
	var c := cos(th)
	var s := sin(th)
	var bw := minf(300.0, 0.74 * vs.y)
	var bh := bw * 253.0 / 780.0
	var D := bh / 2.0 + 8.0 + 33.0
	var LX := {"magic": 0.0, "jump": 80.0, "run": -80.0}
	var mR := -1e9
	var mB := -1e9
	for id in LX:
		mR = maxf(mR, LX[id] * c - D * s + 33.0)
		mB = maxf(mB, LX[id] * s + D * c + 33.0)
	var vis := skills != null and skills.shown()
	if vis:   # barra de habilidades visível: o bloco inclui o arco inteiro
		mR = maxf(mR, absf(bw / 2.0 * c) + absf(bh / 2.0 * s))
		mB = maxf(mB, absf(bw / 2.0 * s) + absf(bh / 2.0 * c))
	var ml := 18.0
	var mb := 16.0
	var cx := vs.x - ml - mR
	var cy := vs.y - mb - mB
	if skills:
		skills.center = Vector2(cx, cy)
		skills.bw = bw
	for id in LX:
		var b: Control = _btn[id]
		b.position = Vector2(cx + LX[id] * c - D * s - 33.0, cy + LX[id] * s + D * c - 33.0)


func _press_btn(id: String, on: bool) -> void:
	var b: TextureRect = _btn[id]
	b.texture = b.get_meta("tex_press") if on else b.get_meta("tex")
	b.modulate.a = 1.0 if on else 0.6
	b.scale = Vector2(0.95, 0.95) if on else Vector2.ONE


func _stick_move(p: Vector2) -> void:
	var r := _stick.get_global_rect()
	var d := p - r.get_center()
	var m := minf(NUB_RANGE, d.length())
	stick_vector = Vector2.ZERO if d.length() < 0.001 else d.normalized() * m / NUB_RANGE
	_place_nub()


func _input(event: InputEvent) -> void:
	if not visible or (game and game.get("menus") and game.menus.panel_open()) or (top and top.map_open()) or (inv and inv.is_open()):
		if event is InputEventScreenTouch and not event.pressed:
			_release(event.index)
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			if _stick_id < 0 and _stick_hit(e.position):
				_stick_id = e.index
				_stick.modulate.a = 1.0
				_stick_move(e.position)
				get_viewport().set_input_as_handled()
			elif _sk_id < 0 and skills and skills.hit(e.position) != "":
				_sk_id = e.index
				var k := skills.hit(e.position)
				skills.press(k, true)
				if feral:
					feral.request = k
				get_viewport().set_input_as_handled()
			elif _run_id < 0 and _run_hit(e.position):
				_run_id = e.index
				run_held = true
				_press_btn("run", true)
				get_viewport().set_input_as_handled()
			else:
				for id in ["magic", "jump"]:
					if _btn_id[id] < 0 and _hit(id, e.position):
						_btn_id[id] = e.index
						_press_btn(id, true)
						if id == "jump":
							jump_requested = true
						else:
							magic_held = true
						action_pressed.emit(id)
						get_viewport().set_input_as_handled()
						break
		else:
			_release(e.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_id:
			_stick_move(d.position)
			get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and feral and feral.feral:
		var i := k.keycode - KEY_1
		if i >= 0 and i < 5:
			feral.request = Feral.ORDER[i]


func _release(index: int) -> void:
	if index == _sk_id:
		_sk_id = -1
		if skills:
			skills.press("", false)
	if index == _stick_id:
		_stick_id = -1
		stick_vector = Vector2.ZERO
		_stick.modulate.a = 0.6
		_place_nub()
	if index == _run_id:
		_run_id = -1
		run_held = false
		_press_btn("run", false)
	for id in ["magic", "jump"]:
		if index == _btn_id[id]:
			_btn_id[id] = -1
			_press_btn(id, false)
			if id == "magic":
				magic_held = false
			action_released.emit(id)


# loboToast: aviso no alto da tela por 5,2 s
var _toast: Label
var _toast_t := 0.0
func toast(text: String) -> void:
	if _toast == null:
		_toast = Label.new()
		_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_toast.add_theme_font_size_override("font_size", 13)
		_toast.add_theme_color_override("font_color", Color("#fff1cf"))
		_toast.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.01))
		_toast.add_theme_constant_override("outline_size", 4)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.05, 0.03, 0.78)
		sb.border_color = Color(1.0, 0.75, 0.4, 0.6)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		_toast.add_theme_stylebox_override("normal", sb)
		_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_toast)
	var vs := get_viewport().get_visible_rect().size
	_toast.text = text
	_toast.size = Vector2(minf(520.0, vs.x - 40.0), 0)
	_toast.position = Vector2((vs.x - _toast.size.x) / 2.0, 84)
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_t = 5.2


var _sk_shown := false
func _process(dt: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= dt
		_toast.modulate.a = clampf(_toast_t / 0.4, 0.0, 1.0)
		if _toast_t <= 0.0:
			_toast.visible = false
	if skills and skills.shown() != _sk_shown:
		_sk_shown = skills.shown()
		_lay_actions()
	_deltas.append(dt)
	_deltas_t += dt
	while _deltas_t > 5.0 and _deltas.size() > 1:
		_deltas_t -= _deltas.pop_front()
	_acc += dt
	_frames += 1
	if _acc >= 0.5:
		var avg_ms := _acc / _frames * 1000.0
		var worst := 0.0
		for x in _deltas:
			worst = maxf(worst, x)
		var state := "parado"
		if jin and jin.moving:
			state = "correndo" if jin.running else "andando"
		var win := DisplayServer.window_get_size()
		var draw_size: Vector2i = win if _sharp else Vector2i(get_viewport().get_visible_rect().size)
		if game:
			draw_size = game.world_vp.size
		_label.text = "FPS %d  ·  %.1f ms  ·  pior quadro %.0f ms (5 s)\nJin %s  ·  desenho %d×%d  ·  Rei Fera Godot %s" % [
			Engine.get_frames_per_second(), avg_ms, worst * 1000.0, state,
			draw_size.x, draw_size.y, ProjectSettings.get_setting("application/config/version")]
		_acc = 0.0
		_frames = 0
