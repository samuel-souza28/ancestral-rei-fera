extends Node
# --cordtest=pasta: anda nas cordilheiras norte e leste (escadas, paredão, passagem leste) e confere onde o Jin para.
# Cada caso: posição inicial, nível, direção do analógico, tempo; no fim imprime posição, nível e código e tira foto.
var out := ""
var t := 0.0
var k := -1
var fase := 0
var erros := 0
# [nome, início, nível, analógico, segundos, teste(fim) -> texto de erro ou ""]
var casos: Array = []


func _ready() -> void:
	casos = [
		["n1_sobe_escada", Vector2(960, 760), 0, Vector2(0, -1), 3.5, func(p, L): return "" if L == 1 and p.y < 480 else "não subiu a escada"],
		["n2_paredao", Vector2(1300, 400), 1, Vector2(0, -1), 3.0, func(p, L): return "" if L == 1 and p.y > 250 else "atravessou o paredão do patamar 2"],
		["n3_desce_escada", Vector2(2624, 460), 1, Vector2(0, 1), 3.5, func(p, L): return "" if L == 0 and p.y > 720 else "não desceu a escada"],
		["n4_parede_chao", Vector2(1800, 760), 0, Vector2(0, -1), 3.0, func(p, L): return "" if L == 0 and p.y > 626 else "entrou na parede do patamar 1"],
		["n5_patamar_anda", Vector2(1300, 360), 1, Vector2(1, 0), 4.0, func(p, L): return "" if L == 1 and p.x > 1700 else "não andou no patamar 1"],
		["n6_paredao_lago", Vector2(7400, 420), 0, Vector2(0, -1), 3.0, func(p, L): return "" if L == 0 and p.y > 174 else "atravessou o paredão do lago"],
		["n7_patamar_inteiro", Vector2(300, 330), 1, Vector2(1, 0), 36.0, func(p, L): return "" if L == 1 and p.x > 5200 else "travou no patamar 1 do norte"],
		["l1_passagem", Vector2(7700, 3000), 0, Vector2(1, 0), 9.0, func(p, L): return "" if L == 0 and p.x > 8970 else "não atravessou a passagem leste"],
		["l2_bloqueado", Vector2(7760, 2000), 0, Vector2(1, 0), 3.0, func(p, L): return "" if p.x < 7830 else "atravessou a cordilheira leste fora da passagem"],
		["l3_escada", Vector2(8266, 2900), 0, Vector2(0, -1), 3.0, func(p, L): return "" if L == 1 and p.y < 2600 else "não subiu a escada da passagem"],
		["l4_volta", Vector2(9050, 3000), 0, Vector2(-1, 0), 9.0, func(p, L): return "" if L == 0 and p.x < 7790 else "não voltou pela passagem"],
	]


func _shot(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(out + "/" + nome + ".png")


func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	var hud = m.hud_node
	var mt = m.mountains
	if k < 0:
		if t < 3.0:
			return
		k = 0
		fase = 0
	if k >= casos.size():
		if fase < 10:
			hud.stick_vector = Vector2.ZERO
			jin.global_position = Vector2(1500, 780) if fase != 11 else Vector2(7700, 2000)
			mt.level = 0
			fase = 10 if fase < 10 else fase
			t = 0.0
			return
		if t < 10.0:
			return
		_bichos(m, mt, m)
		if fase == 10:
			fase = 11
			jin.global_position = Vector2(7700, 2000)
			t = 0.0
			return
		print("CORDTEST erros: ", erros)
		get_tree().quit()
		return
	var c: Array = casos[k]
	if fase == 0:
		hud.stick_vector = Vector2.ZERO
		jin.global_position = c[1]
		mt.level = c[2]
		m.set_zoom(0.6)
		fase = 1
		t = 0.0
	elif fase == 1 and t > 0.6:
		print(c[0], " início ", jin.global_position.round(), " nível ", mt.level, " código ", mt.code(jin.global_position.x, jin.global_position.y))
		hud.stick_vector = c[3]
		fase = 2
		t = 0.0
	elif fase == 2 and t > c[4]:
		hud.stick_vector = Vector2.ZERO
		var p: Vector2 = jin.global_position
		var e: String = c[5].call(p, mt.level)
		if e != "":
			erros += 1
		if e != "" and OS.has_environment("CORD_DEBUG"):
			var q: Vector2 = p + (c[3] as Vector2) * 3.0
			for nm in ["runes", "hill", "mountains", "river", "jupiter", "hives", "fruit", "giant"]:
				var o = jin.get(nm)
				if o and o.has_method("blocked_at"):
					print("   ", nm, " bloqueia: ", o.blocked_at(q.x, q.y))
			for o in [Vector2(0, 0), Vector2(-7, 0), Vector2(7, 0), Vector2(-7, -6), Vector2(7, -6)]:
				print("   código em ", (q + o).round(), ": ", mt.code(q.x + o.x, q.y + o.y), " montanha ", mt.mtn_at(q.x + o.x, q.y + o.y, 24.0).name if mt.mtn_at(q.x + o.x, q.y + o.y, 24.0) else "-")
			print("   _blocked: ", jin._blocked(q.x, q.y), " river.feet_blocked ", jin.river.feet_blocked(q.x, q.y) if jin.river else null)
		print(c[0], " fim ", p.round(), " nível ", mt.level, " código ", mt.code(p.x, p.y), "  ", "ok" if e == "" else "ERRO: " + e)
		_shot(c[0])
		fase = 3
		t = 0.0
	elif fase == 3 and t > 0.3:
		k += 1
		fase = 0


# o que ficou em cima da pedra (filhos do YSort): arbustos, bichos, árvores; conta por tipo e mostra 4 de cada
var _vistos := {}
func _bichos(n: Node, mt, m) -> void:
	for ch in n.get_children():
		if ch is Node2D and ch.is_visible_in_tree() and ch.name not in ["Ground", "River", "Montanhas", "Jin"]:
			var p: Vector2 = ch.global_position
			var c: int = mt.code(p.x, p.y)
			var dono: Node = ch
			while dono != m and dono.get_script() == null:
				dono = dono.get_parent()
			var sc: String = dono.get_script().resource_path.get_file() if dono.get_script() else "?"
			if c != 0 and n.name == "YSort":
				var tx := ""
				var spr: Node = ch if ch is Sprite2D else null
				if spr == null:
					for q in ch.get_children():
						if q is Sprite2D or q is AnimatedSprite2D:
							spr = q
							break
				if spr is Sprite2D and spr.texture:
					tx = spr.texture.resource_path.get_base_dir().get_file() + "/" + spr.texture.resource_path.get_file()
				elif spr is AnimatedSprite2D:
					tx = "anim"
				var chave := "%s %s %s" % [sc, ch.get_class(), tx.get_slice("_", 0)]
				_vistos[chave] = _vistos.get(chave, 0) + 1
				if _vistos[chave] <= 4:
					print("SOBRE A MONTANHA: ", chave, " ", ch.name, " ", p.round(), " código ", c)
					if tx == "":
						for q in ch.get_children():
							print("     filho ", q.get_class(), " ", q.name, " ", q.get_script().resource_path if q.get_script() else "")
		if ch.name in ["YSort"] or n.name != "YSort":
			_bichos(ch, mt, m)
