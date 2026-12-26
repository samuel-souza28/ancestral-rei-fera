extends Node
# --mundotest=pasta: em cada lugar abre o mapa do medalhão e o Mapa de Gaia, fotografa os dois e confere onde o Jin aparece
var out := ""
var m: Node
var erros := 0

func _foto(nm: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_jpg(out + "/" + nm + ".jpg", 0.92)

func _d(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ok(v: bool, q: String) -> void:
	if not v:
		erros += 1
		print("ERRO ", q)

func _desliza(c: Control) -> void:
	var p := c.get_global_rect().get_center() + Vector2(0, 60)
	var k := get_viewport().get_screen_transform()
	for i in 14:
		var e: InputEvent
		if i == 0 or i == 13:
			e = InputEventScreenTouch.new()
			e.pressed = i == 0
		else:
			e = InputEventScreenDrag.new()
		e.index = 0
		e.position = k * (p - Vector2(0, 10.0 * mini(i, 12)))
		Input.parse_input_event(e)
		await get_tree().process_frame
	await _d(0.8)

func _ready() -> void:
	m = get_parent()
	await _d(3.0)
	var top: HudTop = m.hud_node.top
	var mu: MapaMundo = top._mundo
	var jin = m.shadows.player
	m.solar.set_mode("day")
	m.torre._vista = {"mirante": true, "salao": true, "lab": true, "jardim": true, "colina": true, "colina_conversa": true, "trilha": true, "catarata": true, "caverna": true}
	for q in [["bosque", "", Vector2(5500, 1650), "R088"], ["bosque", "", Vector2(7600, 1500), "R088"], ["torre", "", Torre.ORIGEM + Vector2(2560, 2300), "R054"], ["salao", "salao", Interior.mundo("salao", Vector2(560, 560)), "R054"], ["salao", "salao", Interior.mundo("salao", Vector2(1120, 340)), "R054"], ["lab", "lab", Interior.mundo("lab", Vector2(1500, 1000)), "R054"], ["jardim", "jardim", Interior.mundo("jardim", Vector2(671, 470)), "R054"], ["colina", "colina", Interior.mundo("colina", Vector2(1300, 900)), "R054"],
			["reino", "reino", Interior.REINO + Vector2(8000, 8300), "R128"], ["catarata", "catarata", Interior.mundo("catarata", Vector2(300, 1270)), "R154"], ["catarata", "catarata", Interior.mundo("catarata", Vector2(2060, 1120)), "R154"], ["caverna", "caverna", Interior.mundo("caverna", Vector2(700, 1100)), "R154"], ["bosque", "", Vector2(1200, 900), "R088"]]:
		jin.global_position = q[2]
		m.torre.sincroniza()
		jin._cam.reset_smoothing()
		await _d(1.6)
		var nm := "%d_%s%s" % [Time.get_ticks_msec() / 1000, q[0], q[1]]
		var t0 := Time.get_ticks_usec()
		top.open_map()
		print(nm, " abriu em %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		await _d(1.6)
		var o: Dictionary = m.onde_jin()
		_ok(o.lugar == q[0] and top._map.lugar == q[0], "lugar " + nm)
		_ok(o.regiao == q[3], "região " + nm)
		_ok(top._map._caminho == "" and top._map._img.texture.get_width() > 2000, "imagem grande " + nm)
		_ok(Rect2(Vector2.ZERO, top._map.size).has_point(top._map._tela(o.ponto)), "Jin na tela " + nm)
		await _foto(nm + "_a")
		if q[2].x == 5500:
			top._map._aperta("tempo")
			m.weather.extra = {"elev": 28.0, "temp": 29.0, "code": 2, "wind": 21.0, "hum": 71.0, "tz": "America/Fortaleza", "off": -10800.0, "outlook": [{"t": "13:00", "temp": 30.0, "code": 2}, {"t": "14:00", "temp": 30.0, "code": 61}, {"t": "15:00", "temp": 29.0, "code": 95}, {"t": "16:00", "temp": 28.0, "code": 3}]}
			await _d(0.5)
			await _foto(nm + "_tempo")
			var tela := Rect2(Vector2.ZERO, top._map.size)
			_ok(tela.encloses(top._info.get_global_rect()), "cartão do tempo na tela %s" % top._info.get_global_rect())
			await _desliza(top._info_rola)
			_ok(top._info_rola.scroll_vertical > 10 and top._map.segue, "cartão do tempo rola %d" % top._info_rola.scroll_vertical)
			await _foto(nm + "_tempo2")
			top._map._aperta("tempo")
			top._map._aperta("norte")
			await _d(0.7)
			await _foto(nm + "_inteiro")
			var a: Vector2 = top._map._mundo(Vector2(200, 200))
			top._map._aproxima(2.0, Vector2(200, 200))
			_ok(a.distance_to(top._map._mundo(Vector2(200, 200))) < 60.0, "pinça presa ao dedo")
			top._map._aperta("mira")
			await _d(0.7)
			_ok(top._map.cam.distance_to(o.ponto) < 5.0, "mira volta ao Jin")
			m.solar.set_mode("night")
			await _d(2.0)
			await _foto(nm + "_noite")
			m.solar.set_mode("day")
		top.open_mundi()
		_ok(top._map._img.texture == null, "imagem saiu da memória")
		await _d(0.9)
		_ok(mu._regiao_em(mu._ponto_jin()) == q[3], "ponto em Gaia " + nm)
		mu._tocar_rosa("jin")
		await _d(1.0)
		_ok(mu.sel.id == q[3], "rosa do Jin " + nm)
		_ok(Rect2(Vector2.ZERO, mu.size).encloses(mu._painel.get_global_rect()), "cartão de Gaia na tela %s" % mu._painel.get_global_rect())
		await _foto(nm + "_b")
		if q[1] == "caverna":
			mu._marcar_selecao(mu.regs["R088"])
			mu._voar(mu._vec(mu.regs["R088"].centro), mu._z_cobre() * 2.6)
			await _d(0.8)
			await _foto(nm + "_c_bosque")
		mu.fechar()
		await _d(0.4)
		_ok(top._map.visible, "Voltar abre o mapa do lugar")
		top._map.fechar()
	print("FIM erros=", erros)
	get_tree().quit()
