# Só para testes: godot -- --hilltest=/tmp/pasta. Sobe a escada de baixo da colina, anda no patamar,
# bate na parede pelo chão e para atrás da colina, salvando fotos.
extends Node
var t := 0.0
var stage := 0
var out := "/tmp"
var _log_t := 0.0

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")

func _process(dt):
	t += dt
	var main = get_parent()
	var jin = main.get_node("YSort/Jin")
	var hud = main.hud_node
	var hill = main.hill
	_log_t += dt
	if _log_t > 0.5 and stage > 0:
		_log_t = 0.0
		print("st ", stage, " pos ", jin.global_position.round(), " nivel ", hill.level, " degrau ", hill.stairs_tier(jin.global_position.x, jin.global_position.y))
	if stage == 0:
		jin.global_position = Vector2(6850, 1150)
		hill.level = -1
		hud.stick_vector = Vector2(0, -1)
		stage = 1
		t = 0.0
	elif stage == 1 and t > 1.2:
		_shot("1_escada")
		stage = 2
	elif stage == 2 and t > 4.5:
		_shot("2_topo")
		hud.stick_vector = Vector2(-1, 0)
		stage = 3
		t = 0.0
	elif stage == 3 and t > 2.5:
		_shot("3_patamar")
		hud.stick_vector = Vector2.ZERO
		jin.global_position = Vector2(6450, 1250)
		hill.level = -1
		hud.stick_vector = Vector2(0, -1)
		stage = 4
		t = 0.0
	elif stage == 4 and t > 2.5:
		_shot("4_parede")
		hud.stick_vector = Vector2.ZERO
		jin.global_position = Vector2(5902 + 150, 50 + 905)
		hill.level = -1
		stage = 5
		t = 0.0
	elif stage == 5 and t > 1.0:
		_shot("5_atras")
		hud.stick_vector = Vector2(1, -0.4)
		stage = 6
		t = 0.0
	elif stage == 6 and t > 2.0:
		_shot("6_atras_andando")
		get_tree().quit()
