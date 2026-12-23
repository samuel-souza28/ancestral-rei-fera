# Só no computador: godot -- --chaofoto=<pasta>. Pinta o chão inteiro do Bosque (sem árvores nem paredões), para o mapa visto de cima.
extends Node

var out_dir := ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var b := GroundBaker.new()
	add_child(b)
	b.setup(world)
	await get_tree().process_frame
	var im := Image.create(19 * 256, 11 * 256, false, Image.FORMAT_RGB8)
	for cy in 11:
		for cx in 19:
			var k := Vector2i(cx * 512, -1024 + cy * 512)
			var q: Image = await b.bake_now(k)
			q.convert(Image.FORMAT_RGB8)
			q.resize(256, 256, Image.INTERPOLATE_LANCZOS)
			im.blit_rect(q, Rect2i(0, 0, 256, 256), Vector2i(cx * 256, cy * 256))
			b.release(k)
	im.save_png(out_dir.path_join("chao.png"))
	print("chao pronto")
	get_tree().quit()
