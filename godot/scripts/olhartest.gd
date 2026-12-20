# Só para testes: godot -- --olhartest=<pasta>. Olhar Feral nas quatro direções, com foto no pico do feixe.
extends Node
var out := ""
var t := 0.0
var step := 0
var plan := [[0.5, "sk:4"], [1.05, "shot:1_frente"],  [2.0, "sk:2"], [2.55, "shot:2_leste"], [3.5, "sk:6"], [4.05, "shot:3_oeste"], [5.0, "sk:0"], [5.55, "shot:4_costas"], [6.0, "end"]]


func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	while step < plan.size() and t >= plan[step][0]:
		var a: String = plan[step][1]
		step += 1
		if a.begins_with("sk:"):
			m.feral.feral = true
			m.feral.cd.olhar = 0.0
			jin.dir = int(a.substr(3))
			m.feral.request = "olhar"
		elif a == "nomat":
			m.feral._beam_node.material = null
			var tx: Texture2D = load("res://assets/vfx/vfx_beams4.png")
			print("tex ", tx, tx.get_size())
		elif a.begins_with("shot:"):
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_png(out.path_join(a.substr(5) + ".png"))
			print(a, " skill=", jin.skill, " dir=", jin.dir)
		elif a == "end":
			m.feral.feral = false
			get_tree().quit()
