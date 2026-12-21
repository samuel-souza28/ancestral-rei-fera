# Só para testes: godot -- --mtntest=/tmp/pasta. Mesmo roteiro do __mtn.go da v508 na montanha cinza (que agora fica 1300 px mais a leste, em x 9600).
extends Node
var t := 0.0
var stage := 0
var out := "/tmp"

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")

func _process(dt):
	t += dt
	var main = get_parent()
	var jin = main.get_node("YSort/Jin")
	var hud = main.hud_node
	var mt = main.mountains
	if stage == 0:
		jin.global_position = Vector2(10752, 2646)
		mt.level = 0
		hud.stick_vector = Vector2(0, -1)
		stage = 1
		t = 0.0
	elif stage == 1 and t > 3.0:
		print("parede: ", jin.global_position.round(), " nivel ", mt.level, " codigo ", mt.code(jin.global_position.x, jin.global_position.y))
		_shot("m_parede")
		hud.stick_vector = Vector2.ZERO
		jin.global_position = Vector2(10753, 1597)
		mt.level = 2
		stage = 2
		t = 0.0
	elif stage == 2 and t > 1.0:
		_shot("m_patamar")
		hud.stick_vector = Vector2(-1, 0.2)
		stage = 3
		t = 0.0
	elif stage == 3 and t > 2.5:
		print("patamar: ", jin.global_position.round(), " nivel ", mt.level, " codigo ", mt.code(jin.global_position.x, jin.global_position.y))
		_shot("m_andou")
		get_tree().quit()
