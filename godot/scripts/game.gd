# Raiz do jogo: o mundo é desenhado numa SubViewport com a resolução da v508 e esticado na tela;
# a interface (HUD) fica por cima, na resolução do aparelho.
# Na v508 o canvas usa dpr = min(1,4; devicePixelRatio) no celular (qualityDpr), ou seja, cerca de
# metade dos pixels da tela num celular Full HD. Desenhar na resolução cheia (2340 x 1080) custava
# 4 vezes mais e derrubava o FPS.
extends Node

enum { LEVE, NORMAL, NITIDA }
const NAMES := ["Leve", "Normal", "Nítida"]

var world_vp: SubViewport
var view: TextureRect
var main: Node2D
var quality := NORMAL
# qualidade automática da v508 (updateAdaptiveQuality): se o quadro passa de 36 ms por 3 checagens
# (de 1 em 1 s), baixa o teto de pixels; se fica abaixo de 21 ms por bastante tempo, sobe de volta
const ADAPT_LEVELS := [0.0, 1.2, 1.0, 0.85, 0.72]
var adapt_lv := 0
var adaptive_low := false
var _adapt_fast := 0
var _adapt_drops := 0
var _slow_checks := 0
var _samples: Array[float] = []
var _check_t := 0.0
var _testing := not OS.get_cmdline_user_args().is_empty()   # testes no computador: sem ajuste


func _ready() -> void:
	view = TextureRect.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	world_vp = SubViewport.new()
	world_vp.name = "World"
	world_vp.disable_3d = true
	world_vp.size_2d_override_stretch = true
	world_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_vp.gui_disable_input = true
	add_child(world_vp)
	view.texture = world_vp.get_texture()
	get_tree().root.size_changed.connect(_resize)
	_resize()
	main = load("res://main.tscn").instantiate()
	main.set("game", self)
	world_vp.add_child(main)


func device_pixel_ratio() -> float:
	var dpi := DisplayServer.screen_get_dpi()
	if OS.has_feature("mobile") and dpi > 0:
		return maxf(1.0, dpi / 160.0)
	return maxf(1.0, DisplayServer.screen_get_scale())


func render_scale() -> float:
	var native := Vector2(DisplayServer.window_get_size())
	var logical := get_tree().root.get_visible_rect().size
	match quality:
		NITIDA:
			return 1.0
		LEVE:
			return clampf(logical.y / maxf(1.0, native.y), 0.2, 1.0)
		_:
			var cap := 1.4 if OS.has_feature("mobile") else 2.0
			var lv: float = ADAPT_LEVELS[adapt_lv]
			if lv > 0.0:
				cap = minf(cap, lv)
			return clampf(minf(cap, device_pixel_ratio()) / device_pixel_ratio(), 0.25, 1.0)


func _resize() -> void:
	var native := Vector2(DisplayServer.window_get_size())
	var logical := get_tree().root.get_visible_rect().size
	var r := render_scale()
	world_vp.size = Vector2i(maxi(1, roundi(native.x * r)), maxi(1, roundi(native.y * r)))
	world_vp.size_2d_override = Vector2i(roundi(logical.x), roundi(logical.y))


func set_quality(q: int) -> void:
	quality = q
	_samples.clear()
	_resize()


func _process(dt: float) -> void:
	if _testing:
		return
	if dt > 0.0:
		_samples.append(dt)
		if _samples.size() > 60:
			_samples.pop_front()
	_check_t += dt
	if _check_t < 1.0:
		return
	_check_t = 0.0
	if _samples.size() < 8:
		return
	var a := _samples.duplicate()
	a.sort()
	var ms: float = a[a.size() >> 1] * 1000.0
	if ms > 36.0:
		_adapt_fast = 0
		_slow_checks += 2 if ms > 60.0 else 1
		if _slow_checks >= 3:
			_slow_checks = 0
			var changed := false
			if not adaptive_low:
				adaptive_low = true
				_adapt_drops += 1
				changed = true
			if quality == NORMAL and adapt_lv < ADAPT_LEVELS.size() - 1:
				adapt_lv += 1
				changed = true
			if changed:
				_samples.clear()
				_resize()
	elif ms < 21.0:
		_slow_checks = 0
		_adapt_fast += 1
		var wait := mini(120, int(12 * pow(2, maxi(0, _adapt_drops - 1))))
		if _adapt_fast >= wait and (adapt_lv > 0 or adaptive_low):
			_adapt_fast = 0
			if adapt_lv > 0:
				adapt_lv -= 1
			else:
				adaptive_low = false
			_samples.clear()
			_resize()
	else:
		_slow_checks = 0
		_adapt_fast = 0


func quality_name() -> String:
	return NAMES[quality]
