extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=tavernatest: músicas do Bar do Magno (A Toast to the Road / The Last Round Before Dawn).
# Entra às 19h30 e às 22h, confere a faixa da taverna, sai e volta a do Reino.
func _cheia() -> void:
	var lim := 25.0
	while lim > 0.0 and it.cidade.progresso(m._view_rect()) < 1.0:
		await _dorme(0.1)
		lim -= 0.1
	await _dorme(1.2)


func _espera(s: String, lim := 25.0) -> bool:
	while lim > 0.0 and not (it.sala == s and it._passa.is_empty() and not jin.special):
		await _dorme(0.1)
		lim -= 0.1
	return it.sala == s


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	jin.global_position = Interior.REINO + Vector2(7520, 7930)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(3.0)
	var ga: GameAudio = GameAudio.current
	var de2 := {}
	for i in it.cidade.d.pecas.size():
		if it.cidade.d.pecas[i][0] == "guilda_bar_frente":
			de2 = {"i": i}
	var toca := func() -> String:
		for k in ga._tracks:
			if ga._tracks[k].p.playing and float(ga._tracks[k].v) > 0.3:
				return k
		return ""
	for hora in [19.5, 22.0, 20.5, 23.0]:
		Rotina.teste = hora
		jin.global_position = it.cidade.porta_em(de2.i) + Vector2(0, 26)
		jin._cam.reset_smoothing()
		await _cheia()
		await _dorme(3.0)
		var fora: String = toca.call()
		_ok(fora.begins_with("reino"), "%dh na rua toca a do Reino (%s)" % [hora, fora])
		hud.stick_vector = Vector2(0, -1)
		await _dorme(1.1)
		hud.stick_vector = Vector2.ZERO
		_ok(await _espera("loja"), "entrou no bar")
		await _dorme(3.5)
		var dentro: String = toca.call()
		_ok(ga._mood == "taverna" and dentro.begins_with("taverna"), "no bar toca a da taverna (%s, %s)" % [ga._mood, dentro])
		print("TAVERNA ", hora, "h: rua ", fora, " -> bar ", dentro, " volume ", ga._tracks[dentro].p.volume_db if dentro != "" else 0.0)
		await _foto("bar_%d" % hora)
		it.vai("reino", it.loja.saida(), 4)
		_ok(await _espera("reino"), "saiu do bar")
		await _dorme(3.5)
		var volta: String = toca.call()
		_ok(volta.begins_with("reino"), "na rua volta a do Reino (%s)" % volta)
	var vis := {}
	for k in ga._tracks:
		vis[k] = true
	_ok(["tavernaA", "tavernaB", "tavernaC", "tavernaD"].all(func(k): return vis.has(k)), "as quatro faixas da taverna tocaram (uma em cada visita)")
	print("FIM taverna erros ", erros)
	get_tree().quit()
	return