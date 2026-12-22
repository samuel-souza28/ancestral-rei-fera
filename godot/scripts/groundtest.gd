# Só para testes no computador: godot -- --groundtest=<pasta>. Pinta blocos de chão e salva PNG.
extends Node

var out_dir := ""


func _ready() -> void:
	var f := FileAccess.open("res://data/world.json", FileAccess.READ)
	var world: Dictionary = JSON.parse_string(f.get_as_text())
	var b := GroundBaker.new()
	add_child(b)
	b.setup(world)
	b.sem_relevo = out_dir.ends_with("rio")
	await get_tree().process_frame
	var ks: Array = [Vector2i(1024, 1024), Vector2i(1536, 1024), Vector2i(0, 0), Vector2i(2560, 1536), Vector2i(1024, 2048), Vector2i(5120, 3072), Vector2i(3072, 512)]
	if out_dir.ends_with("rio"):   # chão da janela do rio novo (tools/rio/forma.py)
		ks = []
		for y in [512, 1024, 1536]:
			for x in [0, 512, 1024, 1536, 2048]:
				ks.append(Vector2i(x, y))
	for k in ks:
		var t0 := Time.get_ticks_msec()
		var img: Image = await b.bake_now(k)
		print("bloco ", k, " ", Time.get_ticks_msec() - t0, " ms")
		img.save_png(out_dir.path_join("ground_%d_%d.png" % [k.x, k.y]))
	get_tree().quit()
