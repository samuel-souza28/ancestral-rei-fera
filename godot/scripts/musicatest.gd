extends Node
# --musicatest: as duas músicas da Torre tocam no pico, se revezam, e o Bosque volta com a dele.
var erros := 0


func _ready() -> void:
	_corre()


func _ok(c: bool, t: String) -> void:
	print(("ok   " if c else "ERRO ") + t)
	erros += 0 if c else 1


func _e(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _corre() -> void:
	await _e(3.0)
	var m = get_parent()
	var a := GameAudio.new()          # nos testes o game.gd não cria o som
	a.main = m
	add_child(a)
	a.on_game_start()
	m.solar.set_mode("day")
	m.get_node("YSort/Jin").global_position = Torre.PORTAL_BOSQUE
	await _e(1.5)
	print("Bosque: ", a._seq.cur)
	_ok(not a._seq.cur.begins_with("torre"), "no Bosque não toca a música da Torre")
	for v in 2:
		m.torre.viaja(true)
		await _e(1.0)
		while not m.torre._viagem.is_empty():
			await _e(0.1)
		await _e(2.5)
		var c1: String = a._seq.cur
		var t: Dictionary = a._tracks[c1]
		_ok(c1 == ["torreA", "torreB"][v], "visita %d começa com %s" % [v + 1, c1])
		_ok(t.p.playing and t.p.get_playback_position() > 0.5 and float(t.v) > 0.55, "tocando no volume certo (%.1f s, %.2f)" % [t.p.get_playback_position(), t.v])
		for k in a._tracks:
			if k != c1:
				_ok(not a._tracks[k].p.playing, "%s parou" % k)
		t.p.seek(t.p.stream.get_length() - 2.0)
		await _e(5.0)
		_ok(a._seq.cur == ["torreB", "torreA"][v] and a._tracks[a._seq.cur].p.playing, "no fim passa para %s" % a._seq.cur)
		m.solar.set_mode("night" if v == 0 else "day")
		await _e(1.5)
		_ok(a._seq.cur.begins_with("torre"), "dia ou noite, continua a da Torre")
		m.solar.set_mode("day")
		m.torre._cine = -1.0
		m.torre.viaja(false)
		await _e(1.0)
		while not m.torre._viagem.is_empty():
			await _e(0.1)
		await _e(2.5)
		_ok(not a._seq.cur.begins_with("torre") and not a._tracks.torreA.p.playing and not a._tracks.torreB.p.playing, "de volta ao Bosque: %s" % a._seq.cur)
	for v in 2:                                          # Catarata de Cristal: takes A e B, sem recomeçar ao entrar na caverna
		a.no_pico = true
		a.dentro = "catarata"
		await _e(4.0)
		var c2: String = a._seq.cur
		_ok(c2 == ["catarataA", "catarataB"][v] and a._tracks[c2].p.playing and float(a._tracks[c2].v) > 0.55, "catarata, visita %d: %s (%.2f)" % [v + 1, c2, a._tracks[c2].v])
		a.dentro = "caverna"
		await _e(2.0)
		_ok(a._seq.cur == c2 and a._tracks[c2].p.get_playback_position() > 4.0, "na caverna a mesma música continua")
		a._tracks[c2].p.seek(a._tracks[c2].p.stream.get_length() - 2.0)
		await _e(5.0)
		_ok(a._seq.cur == ["catarataB", "catarataA"][v] and a._tracks[a._seq.cur].p.playing, "no fim passa para %s" % a._seq.cur)
		a.no_pico = false
		a.dentro = ""
		await _e(4.0)
		_ok(not a._seq.cur.begins_with("catarata"), "de volta ao Bosque: %s" % a._seq.cur)
	print("erros: ", erros)
	get_tree().quit()
