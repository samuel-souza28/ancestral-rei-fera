# Só para testes: godot -- --colltest. Anda contra um tronco e contra o rio e mostra onde o Jin parou.
extends Node
var t := 0.0
var stage := 0
func _process(dt):
	t += dt
	var jin = get_parent().get_node("YSort/Jin")
	var hud = get_parent().get_node("HUD")
	if stage == 0:
		jin.global_position = Vector2(2447, 1340)
		hud.stick_vector = Vector2(0, -1)
		stage = 1
		t = 0.0
	elif stage == 1 and t > 2.0:
		print("tronco: parou em ", jin.global_position)
		jin.global_position = Vector2(1500, 1150)
		hud.stick_vector = Vector2(1, 0.3)
		stage = 2
		t = 0.0
	elif stage == 2 and t > 4.0:
		print("rio: parou em ", jin.global_position, " zona ", get_parent().river.zone_at(jin.global_position.x, jin.global_position.y))
		get_tree().quit()
