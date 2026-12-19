# Só para testes no computador: godot -- --autotest=<pasta>. Move o Jin e salva imagens da tela.
extends Node

var out_dir := ""
var t := 0.0
var shots := [[1.5, "parado", Vector2.ZERO, false], [3.5, "andando_leste", Vector2(1, 0), false], [5.5, "andando_nordeste", Vector2(0.7, -0.7), false], [7.5, "correndo_sul", Vector2(0, 1), true], [9.5, "correndo_oeste", Vector2(-1, 0), true], [11.5, "andando_norte", Vector2(0, -1), false], [13.5, "leve_parado", Vector2.ZERO, false]]
var idx := 0


func _process(dt: float) -> void:
	t += dt
	var hud = get_parent().hud_node
	if idx < shots.size():
		var s = shots[idx]
		hud.stick_vector = s[2]
		hud.run_held = s[3]
		if s[1] == "leve_parado" and hud.game and hud.game.quality != 0:
			hud.game.set_quality(0)
		if t >= s[0]:
			var img := get_viewport().get_texture().get_image()
			img.save_png(out_dir.path_join("%d_%s.png" % [idx, s[1]]))
			var jin = get_parent().get_node("YSort/Jin")
			print("shot ", s[1], " jin=", jin.global_position, " dir=", jin.dir)
			idx += 1
	else:
		get_tree().quit()
