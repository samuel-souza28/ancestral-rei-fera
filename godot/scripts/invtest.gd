extends Node
# --invtest=pasta: mochila com itens, atributos (Equipado, Visual, Habilidades) e itens no chão
var out := ""
var t := 0.0
var step := 0

func _shot(n: String) -> void:
	get_tree().root.get_texture().get_image().save_png(out + "/" + n + ".png")
	print("foto ", n)

func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	var inv: InvUi = m.hud_node.inv
	var L: Loot = m.loot
	if step == 0 and t > 2.0:
		step = 1
		L.reset()
		for k in ["grimorio", "varinha", "grimorio", "amuleto", "aneltrancado", "anelredemoinho", "elmo", "amuleto", "armadura", "anelredemoinho", "botas", "varinha", "armadura"]:
			L.give(k, "c")
		L.give("manto", "a")
		L.bag[2].f = true
		m.levels.add_xp(2000)
		var P: Vector2 = jin.global_position
		for i in 3:
			L.drop({"t": "slime1", "x": P.x + 60 + i * 40, "y": P.y + 30}, L.KEYS[i * 2])
		L.drops[1].q = "a"
		print("nivel ", m.levels.lv, " pts ", m.levels.atr.pts, " skl ", m.levels.skl.pts)
	elif step == 1 and t > 3.0:
		step = 2
		_shot("0_chao")
		inv.open_bag()
	elif step == 2 and t > 3.6:
		step = 3
		inv.sel = 7
		inv._show_info(7)
		_shot("1_mochila")
		inv._set_marking(true)
		inv._tap_slot(1)
		inv._tap_slot(2)
	elif step == 3 and t > 4.2:
		step = 4
		_shot("2_selecionar")
		inv._set_marking(false)
		inv.sel = 6
		inv._bag_action("use")
		inv.sel = 0
		inv._bag_action("use")
		inv.sel = 4
		inv._bag_action("use")
		inv.sel = 13
		inv._bag_action("use")
		inv._bag_action("tab_go")
	elif step == 4 and t > 5.2:
		step = 5
		inv._atr_action("eq_manto")
		_shot("3_atributos")
		inv._atr_action("atab_visual")
	elif step == 5 and t > 5.8:
		step = 6
		_shot("4_visual")
		inv._atr_action("atab_skills")
		inv._atr_action("skl_olhar")
	elif step == 6 and t > 6.4:
		step = 7
		_shot("5_habilidades")
		print("bonus ", L.bonus(), " totais ", m.levels.totals(), " cd olhar ", m.levels.cd_mul("olhar"), " dano ", m.levels.dmg_mul("olhar"))
		inv.close()
		L.reset()
		get_tree().quit()
