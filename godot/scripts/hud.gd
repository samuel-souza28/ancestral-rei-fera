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
var _sharp := true
var jin: Node2D
var game: Node

var _acc := 0.0
var _frames := 0
var _deltas: Array[float] = []  # últimos 5 s
var _deltas_t := 0.0


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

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

	_run_tex = load("res://assets/ui/run.webp")
	_run_press_tex = load("res://assets/ui/run_press.webp")
	_run = TextureRect.new()
	_run.texture = _run_tex
	_run.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_run.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_run.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_run.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(_run, Vector2(1, 1), Vector2(-RUN_SIZE - 70, -RUN_SIZE - 40), Vector2(RUN_SIZE, RUN_SIZE))
	_run.modulate.a = 0.6
	_root.add_child(_run)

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
	return _run.get_global_rect().grow(16).has_point(p)


func _stick_move(p: Vector2) -> void:
	var r := _stick.get_global_rect()
	var d := p - r.get_center()
	var m := minf(NUB_RANGE, d.length())
	stick_vector = Vector2.ZERO if d.length() < 0.001 else d.normalized() * m / NUB_RANGE
	_place_nub()


func _input(event: InputEvent) -> void:
	if not visible or (game and game.get("menus") and game.menus.panel_open()):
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
			elif _run_id < 0 and _run_hit(e.position):
				_run_id = e.index
				run_held = true
				_run.texture = _run_press_tex
				_run.modulate.a = 1.0
				get_viewport().set_input_as_handled()
		else:
			_release(e.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_id:
			_stick_move(d.position)
			get_viewport().set_input_as_handled()


func _release(index: int) -> void:
	if index == _stick_id:
		_stick_id = -1
		stick_vector = Vector2.ZERO
		_stick.modulate.a = 0.6
		_place_nub()
	if index == _run_id:
		_run_id = -1
		run_held = false
		_run.texture = _run_tex
		_run.modulate.a = 0.6


func _process(dt: float) -> void:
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
