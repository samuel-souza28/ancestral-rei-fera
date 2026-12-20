# Só para testes no computador: godot -- --firetest=<pasta>. Lança a magia, pula e segura a tocha, com fotos.
extends Node
var out := ""
var t := 0.0
var step := 0
var plan := [[1.0, "cast"], [1.2, "shot:1_carga"], [1.45, "shot:2_bola"], [1.75, "shot:3_voo"], [2.3, "shot:4_explosao"], [3.0, "jump"], [3.25, "shot:5_pulo"], [3.55, "shot:6_pulo_alto"], [4.0, "hold"], [4.8, "shot:7_segurando"], [7.4, "shot:8_tocha"], [7.5, "release"], [8.3, "shot:9_tocha_orbita"], [8.65, "shot:9b_orbita"], [9.0, "shot:9c_orbita"], [9.35, "shot:9d_orbita"], [9.7, "shot:9e_orbita"], [10.05, "shot:9f_orbita"], [10.4, "shot:9g_orbita"], [10.6, "end"]]


func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	if t < 0.5:
		jin.dir = 2
	while step < plan.size() and t >= plan[step][0]:
		var a: String = plan[step][1]
		step += 1
		if a == "cast":
			m.fire.mag_press()
			m.fire.mag_release()
		elif a == "jump":
			jin.jump_requested = true
		elif a == "hold":
			m.fire.mag_press()
		elif a == "release":
			m.fire.mag_release()
		elif a.begins_with("shot:"):
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_png(out.path_join(a.substr(5) + ".png"))
			print("foto ", a, " bolas=", m.fire.balls.size(), " parts=", m.fire.parts.size(), " z=", jin.jump_z, " tocha_atras=", m.fire.torch.y < jin.global_position.y, " dy=", m.fire.torch.y - jin.global_position.y)
		elif a == "end":
			get_tree().quit()
