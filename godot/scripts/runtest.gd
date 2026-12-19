# Só para testes no computador: godot -- --runtest=<pasta>. Mostra o Jin correndo e andando
# em cada direção, em alguns quadros, e salva recortes da tela em volta dele.
extends Node

var out_dir := ""
var jobs: Array = []
var i := 0
var wait := 0


func _ready() -> void:
	for d in 8:
		for anim in ["run", "walk"]:
			for k in 4:
				jobs.append([d, anim, k / 4.0 + 0.01])


func _process(_dt: float) -> void:
	var jin = get_parent().get_node("YSort/Jin")
	jin.set_physics_process(false)
	if i >= jobs.size():
		get_tree().quit()
		return
	var j = jobs[i]
	jin.dir = j[0]
	jin.moving = true
	jin.running = j[1] == "run"
	jin.run_phase = j[2]
	jin.walk_phase = j[2]
	if wait < 2:
		wait += 1
		return
	wait = 0
	var img := get_viewport().get_texture().get_image()
	var p: Vector2 = get_viewport().get_canvas_transform() * jin.global_position
	var r := Rect2i(int(p.x) - 60, int(p.y) - 110, 120, 130)
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png(out_dir.path_join("%s_d%d_k%d.png" % [j[1], j[0], int(j[2] * 4)]))
	i += 1
