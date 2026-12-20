extends Node
var out := ""
var pos := Vector2(1000, 1250)
var t := 0.0
func _process(dt):
	t += dt
	var jin = get_parent().get_node("YSort/Jin")
	jin.set_physics_process(false)
	jin.global_position = pos
	if t > float(OS.get_environment("SHOT_T") if OS.get_environment("SHOT_T") != "" else "3.0"):
		get_tree().root.get_texture().get_image().save_png(out)
		var m = get_parent()
		print("SOLAR ", JSON.stringify(m.solar.state), " K ", m.shadows._k, " DX ", m.shadows._dx, " DY ", m.shadows._dy, " A ", m.shadows._alpha, " SHADE ", m.shadows.shade)
		get_tree().quit()
