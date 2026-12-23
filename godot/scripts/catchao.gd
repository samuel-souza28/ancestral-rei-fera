# Só no computador: godot -- --catchao=<pasta>. Pinta o chão da Catarata com a receita do Bosque (ground_paint.gdshader), usando o bioma tirado
# da pintura (tools/arte_catarata_chao.py molde). Um ponto da imagem = um ponto do mundo.
extends Node

var out_dir := ""
const NX := 5 * 128 + 8


func _vp(tam: int, sh: String) -> Array:
	var v := SubViewport.new()
	v.size = Vector2i(tam, tam)
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(v)
	var r := ColorRect.new()
	r.size = Vector2(tam, tam)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/%s.gdshader" % sh)
	r.material = m
	v.add_child(r)
	return [v, m]


func _ready() -> void:
	var b := FileAccess.get_file_as_bytes(out_dir.path_join("bioma.bin")).to_float32_array()
	var nc := _vp(136, "ground_fields")
	nc[1].set_shader_parameter("which", 1)
	var pi := _vp(512, "ground_paint")
	var zero := Image.create(136, 136, false, Image.FORMAT_RGBA8)
	zero.fill(Color(0, 0, 0, 0))
	pi[1].set_shader_parameter("f_lr", ImageTexture.create_from_image(zero))
	pi[1].set_shader_parameter("f_nc", nc[0].get_texture())
	pi[1].set_shader_parameter("has_trees", false)
	for cy in 3:
		for cx in 5:
			var o := Vector2i(76000 + cx * 512, cy * 512)
			var im := Image.create(136, 136, false, Image.FORMAT_RGBA8)
			for j in 136:
				for i in 136:
					var q := int(floor(b[(cy * 128 + j) * NX + cx * 128 + i] * 65535.0 + 0.5))
					im.set_pixel(i, j, Color8(q >> 8, q & 255, 0, 0))
			nc[1].set_shader_parameter("chunk_origin", o)
			pi[1].set_shader_parameter("chunk_origin", o)
			pi[1].set_shader_parameter("f_bs", ImageTexture.create_from_image(im))
			for k in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			pi[0].get_texture().get_image().save_png(out_dir.path_join("chao_%d_%d.png" % [cx, cy]))
	print("chão da catarata pintado")
	get_tree().quit()
