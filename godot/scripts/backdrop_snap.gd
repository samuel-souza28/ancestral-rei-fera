class_name BackdropSnap
# backdrop-filter da v508 sem custo por quadro: uma foto da tela (o quadro que acabou de ser mostrado,
# sem a janela que vai abrir), reduzida no processador e desfocada por snap_blur.gdshader.
# Sem foto (falha na leitura da tela), volta ao backdrop_blur.gdshader de antes.

static var _snap_shader: Shader
static var _live_shader: Shader


# scale: fração do tamanho da tela (menor = mais desfocado); radius: raio das 9 amostras na foto
static func material(vp: Viewport, scale: float, radius: float, live_radius: float, live_lod: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var tex := grab(vp, scale)
	if tex != null:
		if _snap_shader == null:
			_snap_shader = load("res://scripts/snap_blur.gdshader")
		m.shader = _snap_shader
		m.set_shader_parameter("snap", tex)
		m.set_shader_parameter("radius", radius)
	else:
		if _live_shader == null:
			_live_shader = load("res://scripts/backdrop_blur.gdshader")
		m.shader = _live_shader
		m.set_shader_parameter("radius", live_radius)
		m.set_shader_parameter("lod", live_lod)
	return m


static func grab(vp: Viewport, scale: float) -> Texture2D:
	if vp == null:
		return null
	var vt := vp.get_texture()
	if vt == null:
		return null
	var img := vt.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		return null
	var w := maxi(8, roundi(img.get_width() * scale))
	var h := maxi(8, roundi(img.get_height() * scale))
	# reduz em etapas pela metade (cada etapa já é uma média de 2×2), depois acerta o tamanho final
	while img.get_width() / 2 >= w and img.get_height() / 2 >= h:
		img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(img)
