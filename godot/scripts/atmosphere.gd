# Desenha as camadas de luz da v508 numa camada de tela entre o mundo e os botões.
class_name Atmosphere
extends CanvasLayer

var solar: Solar
var player: Node2D
var cam_zoom := 0.7
var _rect: ColorRect
var _mat: ShaderMaterial


var _vp: SubViewport
var _view: TextureRect
const RES := 0.25            # a v508 desenha estas camadas em meia resolução; gradientes suaves aguentam 1/4


func _ready() -> void:
	layer = 1
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/atmosphere.gdshader")
	_rect.material = _mat
	_vp.add_child(_rect)
	_view = TextureRect.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.texture = _vp.get_texture()
	_view.stretch_mode = TextureRect.STRETCH_SCALE
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_view.material = cm
	add_child(_view)


func _process(_dt: float) -> void:
	if solar == null:
		return
	var s: Dictionary = solar.state
	var vp := get_viewport()
	var screen := vp.get_visible_rect().size
	var small := Vector2i(maxi(8, int(screen.x * RES)), maxi(8, int(screen.y * RES)))
	if _vp.size != small:
		_vp.size = small
		_rect.size = Vector2(small)
	var vs := screen / cam_zoom
	_mat.set_shader_parameter("view_size", vs)
	if player:
		var sp: Vector2 = vp.get_canvas_transform() * player.global_position
		_mat.set_shader_parameter("player_pos", sp / cam_zoom)
	_mat.set_shader_parameter("nightness", s.nightness)
	_mat.set_shader_parameter("warm", s.warmOpacity)
	_mat.set_shader_parameter("ambient", s.ambient)
	_mat.set_shader_parameter("progress", s.progress)
	_mat.set_shader_parameter("elevation", s.elevation)
	_mat.set_shader_parameter("moon_vis", s.moonVisibility)
	_mat.set_shader_parameter("night_progress", s.nightProgress)
	_mat.set_shader_parameter("cloud", s.cloud)
	# drawSunbeams: opacidade min(1, raios * (.42 + .58 * ambiente)); inclinação acompanha o sol
	_mat.set_shader_parameter("beam_op", minf(1.0, s.sunbeamOpacity * (0.42 + 0.58 * s.ambient)))
	_mat.set_shader_parameter("beam_phase", -0.30 + s.progress * 0.60)
