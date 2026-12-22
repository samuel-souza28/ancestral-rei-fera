extends Node
# --mapafoto=pasta: fotografa o Bosque inteiro de cima (sem bichos, sem interface, luz do dia) para o mapa do medalhão.
# Depois: python3 tools/montar_mapa_bosque.py pasta
var out := ""
const Z := 0.25
const PASSO := Vector2(2400, 1000)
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
	m.set_zoom(Z)
	m.jupiter.visible = false
	var vh: float = m.get_viewport().get_visible_rect().size.y / Z
	var j := 0
	var y := -960.0 + PASSO.y / 2.0
	while y - PASSO.y / 2.0 < 4600.0:
		var i := 0
		var x := PASSO.x / 2.0
		while x - PASSO.x / 2.0 < 9300.0:
			jin.global_position = Vector2(x, y + 0.08 * vh)
			var t0 := Time.get_ticks_msec()
			await get_tree().create_timer(1.0).timeout
			while m.ground_progress() < 1.0 and Time.get_ticks_msec() - t0 < 20000:
				await get_tree().process_frame
			await get_tree().create_timer(0.8).timeout
			await RenderingServer.frame_post_draw
			var v: Rect2 = m._view_rect()
			var img := get_tree().root.get_texture().get_image()
			img.save_png("%s/f_%d_%d.png" % [out, i, j])
			print("foto ", i, " ", j, " ", v.position.x, " ", v.position.y, " ", v.size.x, " ", v.size.y)
			x += PASSO.x
			i += 1
		y += PASSO.y
		j += 1
	get_tree().quit()
