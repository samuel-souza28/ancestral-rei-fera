extends Node
# --trechofoto=pasta: fotos de perto (zoom 0,7 e 0,45) do trecho do rio onde o Jin nasce, sem interface. Pontos em PTS.
var out := ""
const PTS := [Vector2(700, 1200), Vector2(1400, 1400), Vector2(1900, 1050)]
var m: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	m = get_parent()
	for n in ["critters", "insects", "flyers", "ducks", "small", "squirrels", "onca", "lobo", "wolves", "monsters", "river_life", "dapples", "weather_fx", "sky_fx"]:
		m.set(n, null)
	_corre()


func _corre() -> void:
	await get_tree().create_timer(2.0).timeout
	var jin = m.get_node("YSort/Jin")
	jin.set_physics_process(false)
	jin.visible = false
	jin._cam.limit_left = -100000
	jin._cam.limit_top = -100000
	jin._cam.limit_right = 100000
	jin._cam.limit_bottom = 100000
	m.hud_node.visible = false
	m.solar.set_mode("day")
	m.set_light(false)
	m.atmosphere.visible = false
	m.jupiter.visible = false
	for p in PTS:
		for z in [0.4, 0.7]:
			m.set_zoom(z)
			jin.global_position = Vector2(p.x, p.y)
			var t0 := Time.get_ticks_msec()
			await get_tree().create_timer(1.0).timeout
			while m.ground_progress() < 1.0 and Time.get_ticks_msec() - t0 < 20000:
				await get_tree().process_frame
			await get_tree().create_timer(0.8).timeout
			await RenderingServer.frame_post_draw
			var v: Rect2 = m._view_rect()
			get_tree().root.get_texture().get_image().save_jpg("%s/t_%d_%d_%d.jpg" % [out, int(p.x), int(p.y), int(z * 100)], 0.92)
			print("foto ", p, " ", z, " ", v)
	get_tree().quit()
