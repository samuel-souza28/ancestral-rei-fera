extends Node
var out := ""
var pos := Vector2(1000, 1250)
var t := 0.0
func _process(dt):
	t += dt
	var jin = get_parent().get_node("YSort/Jin")
	jin.set_physics_process(false)
	jin.global_position = pos
	if t > 3.0:
		get_viewport().get_texture().get_image().save_png(out)
		get_tree().quit()
