extends Node
var out := ""
var pos := Vector2(1000, 1250)
var t := 0.0
func _process(dt):
	t += dt
	var jin = get_parent().get_node("YSort/Jin")
	jin.set_physics_process(false)
	jin.global_position = pos
	if OS.get_environment("SHOT_MAP") == "1" and t > 1.0 and not get_parent().hud_node.top._map.visible:
		get_parent().hud_node.top._map.visible = true
		get_parent().hud_node.top._place_map()
	if t > float(OS.get_environment("SHOT_T") if OS.get_environment("SHOT_T") != "" else "3.0"):
		get_tree().root.get_texture().get_image().save_png(out)
		var m = get_parent()
		print("SOLAR ", JSON.stringify(m.solar.state), " K ", m.shadows._k, " DX ", m.shadows._dx, " DY ", m.shadows._dy, " A ", m.shadows._alpha, " SHADE ", m.shadows.shade)
		get_tree().quit()
