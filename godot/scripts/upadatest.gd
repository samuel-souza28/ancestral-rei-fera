extends "res://scripts/anctest.gd"
# --menutest=pasta com JOGO=upadatest: pontos de passiva depois do nível máximo


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	var l = m.levels
	l.lv = 98
	l.xp = 0
	l.extra = 0
	var p0: int = l.upadas()
	var a0: int = int(l.atr.pts)
	l.add_xp(Levels.need(98))
	_ok(l.lv == 99 and l.extra == 0, "chegou ao 99")
	var a1: int = int(l.atr.pts)
	l.add_xp(l.precisa())
	_ok(l.lv == 99 and l.extra == 1 and l.upadas() == p0 + 2, "ganhou ponto depois do máximo")
	_ok(int(l.atr.pts) == a1 and a1 > a0, "atributo só até o 99")
	_ok(Passivas.current.pontos() == 100 - Passivas.current.gastos() - Passivas.current.el.el.gasto() - Passivas.current.el.el.troca, "pontos: %d" % Passivas.current.pontos())
	await _dorme(0.5)
	await _foto("upada")
	var j = JSON.parse_string(FileAccess.get_file_as_string(Levels.FILE))
	_ok(int(j.extra) == 1, "gravou")
	l._ready()
	_ok(l.extra == 1 and l.lv == 99, "voltou do arquivo")
	l.add_xp(90000000)
	_ok(l.upadas() == 270 and l.lv == 99, "para em 270: %d" % l.upadas())
	l.add_xp(90000)
	_ok(l.upadas() == 270 and l.xp == 0, "não passa de 270")
	m.hud_node.inv.open_atr()
	await _dorme(1.0)
	await _foto("mochila")
	print("FIM erros=", erros)
	get_tree().quit()
