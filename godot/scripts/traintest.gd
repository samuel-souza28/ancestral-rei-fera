extends Node
# --traintest=pasta: treino com o Lobo na colina e a cena do despertar (fotos por fase)
var out := ""
var t := 0.0
var step := 0
var shots := []
var next_shot := 0

func _shot(n: String) -> void:
	get_tree().root.get_texture().get_image().save_png(out + "/" + n + ".png")
	print("foto ", n, " estado=", get_parent().train.state, " fase=", get_parent().train.phase, " folego=%.2f golpes=%d" % [get_parent().train.stamina(), get_parent().train.hits])

func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	var tr: LoboTrain = m.train
	var lobo: Lobo = m.lobo
	if step == 0:
		lobo.force = true
		m.feral.feral = false
		if t > 1.0:
			jin.global_position = Vector2(6760, 300)
			m.hill.level = 1
		if t > 6.0 and lobo.state == "here":
			step = 1
			print("lobo aqui em ", Vector2(lobo.x, lobo.y), " jin ", jin.global_position, " topo ", lobo.jin_on_top(), " pode ", tr.can_start())
			tr.requested = true
	elif step == 1:
		if tr.state != "fight":
			print("não começou: ", tr.state)
			get_tree().quit()
			return
		step = 2
		shots = [[1.5, "1_luta"], [3.0, "2_luta"], [4.5, "3_luta"]]
		next_shot = 0
		t = 0.0
	elif step == 2:
		if next_shot < shots.size() and t > shots[next_shot][0]:
			_shot(shots[next_shot][1])
			next_shot += 1
		if t > 5.0:
			tr.t = 44.9
			step = 3
			t = 0.0
	elif step == 3:
		var marks := [[1.5, "4_final_luar"], [3.3, "5_raio"], [4.2, "6_queda"], [6.0, "7_olhar"], [8.0, "8_feixe"], [9.6, "9_lua_responde"], [11.0, "10_transforma"], [12.8, "11_rugido"], [14.0, "12_revelado"]]
		for mk in marks:
			if t > mk[0] and t - dt <= mk[0]:
				_shot(mk[1])
		if t > 17.5:
			_shot("13_depois")
			print("feral=", m.feral.feral, " estado=", tr.state, " jupiter=", m.jupiter.position)
			m.feral.set_feral(false)
			get_tree().quit()
