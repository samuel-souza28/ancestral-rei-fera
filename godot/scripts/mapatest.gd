extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=mapatest: quanto custa abrir o mapa-múndi (quadros longos), na primeira e na segunda vez.
var _maior := 0.0
var _medindo := false


func _process(_dt: float) -> void:
	pass


func _mede(n: int) -> Array:
	var l := []
	var t0 := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
		var t1 := Time.get_ticks_usec()
		l.append((t1 - t0) / 1000.0)
		t0 = t1
	return l


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	Engine.max_fps = 0
	await _dorme(2.0)
	var top = hud.get("top") if hud.get("top") else null
	var ht: Node = null
	for n in hud.find_children("*", "HudTop", true, false):
		ht = n
	if ht == null:
		ht = m.find_children("*", "HudTop", true, false)[0]
	print("MAPA aquecido=", ht._mundo.aquecido, " pronto=", ht._mundo.pronto, " visivel=", ht._mundo.visible)
	var base := await _mede(30)
	base.sort()
	print("BASE mediana %.1f ms" % base[15])
	for vez in 3:
		RenderingServer.render_loop_enabled = true
		var t := Time.get_ticks_usec()
		ht._mundo.abrir()
		print("ABRIR chamada %d: %.1f ms" % [vez, (Time.get_ticks_usec() - t) / 1000.0])
		var l := await _mede(40)
		var mx := 0.0
		for x in l:
			mx = maxf(mx, x)
		print("ABRIR %d: maior quadro %.1f ms, 5 primeiros %s" % [vez, mx, str(l.slice(0, 5))])
		RenderingServer.render_loop_enabled = true
		await _foto("mapa_%d" % vez)
		ht._mundo.fechar(false)
		await _dorme(1.5)
	print("FIM mapa erros ", erros)
	get_tree().quit()
