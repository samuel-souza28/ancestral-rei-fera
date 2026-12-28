extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=jukeboxtest: a jukebox do Bar do Magno (1.2.7). Entra no bar, fotografa a jukebox ao lado do Jin,
# abre a tela, escolhe músicas, aleatório e desligar; confere o som e as notinhas. SO=noite: às 22h.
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


var _grava := false
var _q := 0


func _gravador() -> void:
	DirAccess.make_dir_recursive_absolute(out + "/vid")
	while _grava:
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg(out + "/vid/%04d.jpg" % _q, 0.85)
		_q += 1


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	var ga: GameAudio = GameAudio.current
	Rotina.teste = 22.0 if OS.get_environment("SO") == "noite" else 19.5
	if OS.get_environment("SO") == "noite":
		m.solar.set_mode("night")
	jin.global_position = Interior.REINO + Vector2(7520, 7930)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(3.0)
	var porta := -1
	for i in it.cidade.d.pecas.size():
		if it.cidade.d.pecas[i][0] == "guilda_bar_frente":
			porta = i
	jin.global_position = it.cidade.porta_em(porta) + Vector2(0, 26)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _cheia()
	hud.stick_vector = Vector2(0, -1)
	await _dorme(1.1)
	hud.stick_vector = Vector2.ZERO
	_ok(await _espera("loja"), "entrou no bar")
	var lj: Loja = it.loja
	_ok(lj.juke != null, "a jukebox está no bar")
	if lj.juke == null:
		get_tree().quit()
		return
	await _dorme(2.0)
	_ok(lj.juke.tocando, "a jukebox toca sozinha com a lista do bar")
	jin.global_position = lj.juke.position + Vector2(110, 60)
	jin.dir = 7
	await _dorme(2.5)
	await _foto("jukebox_perto")
	if OS.get_environment("SO") == "foto":
		print("FIM jukebox erros ", erros)
		get_tree().quit()
		return
	_ok(lj.barra(lj.juke.position + Vector2(0, -6)), "a jukebox é sólida")
	jin.global_position = lj.juke.position + Vector2(0, 50)
	jin.dir = 0
	await _dorme(1.0)
	_ok(hud.com_quem() == "jukebox", "perto dela o botão é o da jukebox (%s)" % hud.com_quem())
	await _foto("jukebox_botao")
	_ok(hud.icone_acao == "musica", "o botão mostra a notinha")
	_grava = true
	_gravador()
	await _dorme(1.0)
	hud.toca_balao()
	await _dorme(1.0)
	var inv = hud.inv
	_ok(inv != null and inv.mode == "juke", "o botão abre a tela da jukebox")
	await _foto("tela_bar")
	var toca := func() -> String:
		return ga.juke_tocando()
	for i in [6, 0, 11]:
		inv.juke.clica("s_%d" % i)
		await _dorme(2.5)
		var k: String = toca.call()
		_ok(k == GameAudio.JUKE[i][0], "escolheu %s: toca %s" % [GameAudio.JUKE[i][2], k])
		await _foto("tela_%d" % i)
	inv.juke.rola = 999.0
	await _dorme(0.5)
	await _foto("tela_rolada")
	inv.juke.clica("aleatorio")
	await _dorme(2.5)
	_ok(ga.juke == "aleatorio" and toca.call() != "", "aleatório toca (%s)" % toca.call())
	inv.juke.clica("desliga")
	await _dorme(2.0)
	_ok(toca.call() == "" and not lj.juke.tocando, "desligada: silêncio e a jukebox apaga")
	await _foto("tela_desligada")
	inv.close()
	await _dorme(1.5)
	await _foto("bar_desligada")
	hud.toca_balao()
	await _dorme(0.5)
	inv.juke.clica("bar")
	await _dorme(3.0)
	_ok(ga.juke == "" and toca.call().begins_with("taverna") and lj.juke.tocando, "lista do bar de novo (%s)" % toca.call())
	inv.juke.clica("s_7")
	await _dorme(2.0)
	inv.close()
	jin.global_position = lj.juke.position + Vector2(150, 90)
	await _dorme(2.0)
	await _foto("bar_notinhas")
	await _dorme(2.5)
	_grava = false
	it.vai("reino", lj.saida(), 4)
	_ok(await _espera("reino"), "saiu do bar")
	await _dorme(3.0)
	_ok(ga.juke == "" and toca.call().begins_with("reino"), "na rua: a música do Reino e a escolha volta ao normal (%s)" % toca.call())
	print("FIM jukebox erros ", erros)
	get_tree().quit()
