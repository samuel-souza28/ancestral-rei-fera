extends Node
# --mundotest=pasta: abre o mapa do medalhão, toca no ícone do mapa-múndi e fotografa o Mapa de Gaia
var out := ""
var t := 0.0
var step := 0

func _shot(nm: String) -> void:
	get_tree().root.get_texture().get_image().save_png(out + "/" + nm + ".png")

func _process(dt: float) -> void:
	t += dt
	var top = get_parent().hud_node.top
	var mu = top._mundo
	if step == 0 and t > 3.0:
		top.open_map(); step = 1
	elif step == 1 and t > 4.0:
		_shot("1_medalhao"); top.open_mundi(); step = 2
	elif step == 2 and t > 5.5:
		var t0 := Time.get_ticks_usec()
		_shot("2_gaia_bosque"); step = 3
		print("mundo pronto: ", mu.pronto, " regiões: ", mu.regs.size())
	elif step == 3 and t > 6.0:
		mu._tocar(mu._tela(mu._vec(mu.regs["R128"].centro))); step = 4
	elif step == 4 and t > 6.8:
		_shot("3_reino_nobre"); mu._voar(Vector2(768, 512), 0.01); step = 5
	elif step == 5 and t > 7.6:
		_shot("4_gaia_inteira"); mu._trocar_camada("reinos"); step = 6
	elif step == 6 and t > 8.0:
		_shot("5_reinos"); mu._trocar_camada("mana"); step = 7
	elif step == 7 and t > 8.4:
		_shot("6_mana"); mu._trocar_camada("conhecimento"); step = 8
	elif step == 8 and t > 8.8:
		_shot("7_conhecimento"); mu._trocar_camada("terreno"); mu._tocar(mu._tela(mu._vec(mu.regs["R242"].centro))); step = 9
	elif step == 9 and t > 9.6:
		_shot("8_portao"); mu._voar(mu._vec(mu.regs["R128"].centro), mu._z_cobre() * 3.4); step = 10
	elif step == 10 and t > 10.4:
		_shot("9_perto"); mu._marcar(); step = 11
	elif step == 11 and t > 10.9:
		_shot("10_marcado"); mu._marcar(); mu.fechar(); step = 12
	elif step == 12 and t > 11.6:
		_shot("11_voltou"); get_tree().quit()
