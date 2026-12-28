extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=textest2: Sprite2D com textura grande (>= 1 milhão de pontos) e a sala onde estão.
func _corre() -> void:
	await _dorme(4.0)
	m = get_parent()
	it = m.torre.interior
	var raiz := {}
	for n in it._salas:
		raiz[it._salas[n][0]] = n
		for o in it._salas[n][1]:
			raiz[o] = n
	var tot := {}
	for s in get_tree().root.find_children("*", "Sprite2D", true, false):
		var t: Texture2D = s.texture
		if t == null or t.get_width() * t.get_height() < 1000000:
			continue
		var sala := "fora"
		var p: Node = s
		while p:
			if raiz.has(p):
				sala = raiz[p]
				break
			p = p.get_parent()
		tot[sala] = tot.get(sala, 0) + t.get_width() * t.get_height() * 4
		print("BIG %s %s %s" % [sala, t.resource_path, str(s.get_path()).substr(0, 90)])
	for k in tot:
		print("BIGSALA %s %.1f MB" % [k, tot[k] / 1048576.0])
	get_tree().quit()
