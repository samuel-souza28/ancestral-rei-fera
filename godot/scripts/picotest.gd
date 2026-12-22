extends Node
# --picotest=pasta: frases do mirante, bola de fogo no vazio (sem marca) e luz do Ignis só na pedra.
var out := ""
var m: Node
var jin: Node2D
var hud
var erros := 0
var pior := 0.0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	_corre()


func _ok(c: bool, t: String) -> void:
	print(("ok   " if c else "ERRO ") + t)
	erros += 0 if c else 1


func _foto(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_jpg(out + "/" + n + ".jpg", 0.92)


func _vai(a: Vector2, lim := 9.0) -> bool:
	var t := 0.0
	while t < lim and jin.global_position.distance_to(a) > 10.0:
		hud.stick_vector = (a - jin.global_position).normalized()
		await get_tree().process_frame
		t += get_process_delta_time()
	hud.stick_vector = Vector2.ZERO
	return jin.global_position.distance_to(a) <= 14.0


func _dorme(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	var to: Torre = m.torre
	var fg: FireMagic = m.fire
	var o := Torre.ORIGEM
	m.solar.set_mode("day")
	to._vista = {"nome": true}
	# apresentação em toda chegada: a 1ª inteira, a 2ª pulada com um toque, a 3ª de novo inteira
	jin.global_position = Torre.PORTAL_BOSQUE
	await _dorme(1.0)
	for k in 3:
		to.viaja(true)
		await _dorme(1.0)
		while not to._viagem.is_empty():
			await _dorme(0.1)
		_ok(to._cine >= 0.0 and not hud.visible and jin.special, "chegada %d: a apresentação começa" % (k + 1))
		await _dorme(1.6)
		await _foto("0_chegada_%d" % (k + 1))
		if k == 1:
			var e := InputEventScreenTouch.new()
			e.pressed = true
			e.position = Vector2(400, 200)
			Input.parse_input_event(e)
			await _dorme(0.25)
			await _foto("0_pulando")
			await _dorme(0.9)
			var s := InputEventScreenTouch.new()
			s.position = e.position
			Input.parse_input_event(s)
			_ok(to._cine < 0.0 and hud.visible and not jin.special, "toque pulou a apresentação")
			_ok(to._titulo.modulate.a < 0.05 and to._dica.modulate.a < 0.05, "título e dica sumiram")
			await _foto("0_pulou")
		else:
			_ok(to._cine >= 0.0, "sem toque, continua")
			await _dorme(8.0)
			_ok(to._cine < 0.0 and hud.visible and not jin.special, "terminou sozinha")
		to.viaja(false)
		await _dorme(1.0)
		while not to._viagem.is_empty():
			await _dorme(0.2)
		_ok(not to.ativo, "voltou ao Bosque")
	jin.global_position = o + Vector2(1900, 2140)
	to.sincroniza()
	m.mountains.level = 3
	to._cine = -1.0
	jin.special = false
	hud.visible = true
	await _dorme(2.0)
	_ok(to.ativo and m.mountains.level == 3, "no pico, patamar da Torre")
	var ditas := []
	for k in 4:
		await _vai(o + Vector2(1420, 1730), 6.0)
		await _vai(o + Vector2(1180, 1740), 9.0)
		await _dorme(1.2)
		ditas.append(hud._toast.text if hud._toast else "")
		_ok(hud._toast != null and hud._toast.visible, "subiu %d: %s" % [k + 1, ditas[-1]])
		await _foto("1_frase_%d" % k)
		var antes: String = ditas[-1]
		await _dorme(0.4)
		_ok(hud._toast.text == antes, "não repete enquanto está no mirante")
		await _vai(o + Vector2(1900, 2140), 9.0)
	for k in 3:
		_ok(ditas[k] != ditas[k + 1], "frase diferente da anterior")
	jin.global_position = o + Vector2(1120, 1720)
	m.mountains.level = 3
	hud._toast_t = 0.0
	await _dorme(3.0)
	# bola de fogo para o vazio, nas quatro direções de fundo
	for d in [6, 7, 0]:
		fg.scorch.clear()
		jin.dir = d
		jin.cast_cd = 0.0
		fg.start_cast()
		await _dorme(0.75)
		await _foto("2_bola_%d" % d)
		await _dorme(0.35)
		await _foto("2_bola_%d_b" % d)
		await _dorme(1.6)
		_ok(fg.scorch.is_empty(), "direção %d: sem queimado na paisagem" % d)
		_ok(fg.balls.is_empty(), "direção %d: a bola sumiu" % d)
		await _foto("2_depois_%d" % d)
	# na pedra continua marcando
	jin.global_position = o + Vector2(1700, 2100)
	m.mountains.level = 3
	jin.dir = 2
	jin.cast_cd = 0.0
	fg.start_cast()
	await _dorme(1.9)
	_ok(not fg.scorch.is_empty(), "na pedra a marca continua")
	# Ignis aceso à noite no mirante: com e sem
	m.solar.set_mode("night")
	jin.global_position = o + Vector2(1120, 1720)
	m.mountains.level = 3
	jin.dir = 7
	await _dorme(3.5)
	hud._toast_t = 0.0
	to.t = 10.0
	await _dorme(1.5)
	await _foto("3_noite_sem")
	fg.torch_toggle()
	await _dorme(1.5)
	await _foto("3_noite_com")
	jin.global_position = o + Vector2(1500, 1980)
	m.mountains.level = 3
	await _dorme(2.5)
	await _foto("3_noite_pedra")
	fg.torch_toggle()
	print("erros: ", erros)
	get_tree().quit()
