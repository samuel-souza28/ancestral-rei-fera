extends Node
# --raiztest: solta o Jin em volta das árvores e anda em todas as direções; confere que ele não entra em raiz,
# não entala e que dá para sair de qualquer ponto livre perto das raízes.
func _ready() -> void:
	await get_tree().create_timer(2.0).timeout
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	jin.set_physics_process(false)
	var erros := 0
	var pontos := 0
	var alvos := [["angelim", m.giant._pe, 700.0, 260.0]]
	var vistos := {}
	for t in m._trees:
		if not vistos.has(int(t.v)):
			vistos[int(t.v)] = true
			alvos.append(["v%d" % int(t.v), Vector2(t.x, t.sy), 220.0, 110.0])
	for e in m.fruit._live.slice(0, 6):
		alvos.append(["fruta", Vector2(e.t.x, e.t.sy), 100.0, 60.0])
	seed(7)
	for a in alvos:
		var presos := 0
		for n in 60:
			var p: Vector2 = a[1] + Vector2(randf_range(-a[2], a[2]), randf_range(-a[3], a[3]))
			if jin._blocked(p.x, p.y):
				continue
			pontos += 1
			var saiu := false
			for g in 8:
				jin.global_position = p
				for k in 45:
					jin._move(cos(g * TAU / 8.0) * 6.0, sin(g * TAU / 8.0) * 6.0)
					if jin._na_raiz(jin.global_position.x, jin.global_position.y):
						erros += 1
						print("ERRO entrou na raiz ", a[0], jin.global_position)
						break
				if (jin.global_position - p).length() > 110.0:
					saiu = true
					break
			if not saiu:
				Raizes.ligado = false        # sem as raízes ele sairia? se não, é rio, paredão ou lagoa
				var sairia := 0.0
				for g in 8:
					jin.global_position = p
					for k in 45:
						jin._move(cos(g * TAU / 8.0) * 6.0, sin(g * TAU / 8.0) * 6.0)
					sairia = maxf(sairia, (jin.global_position - p).length())
				Raizes.ligado = true
				if sairia > 110.0:
					presos += 1
				print("preso ", a[0], " ", p, " sem raizes: ", sairia)
		erros += presos
	print("FIM raizes pontos=", pontos, " erros: ", erros)
	get_tree().quit()
