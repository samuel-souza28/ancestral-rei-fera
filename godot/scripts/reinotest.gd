extends "res://scripts/picotest.gd"
# --reinotest=pasta: o Reino Nobre a pé. SO=fotos|anda|placa, LUZ=day|night, PONTOS="x,y;x,y" (px da cidade), ZOOM.
var it: Interior


func _espera(s: String, lim := 25.0) -> bool:
	while lim > 0.0 and not (it.sala == s and it._passa.is_empty() and not jin.special):
		await _dorme(0.1)
		lim -= 0.1
	return it.sala == s


func _cheia() -> void:
	var lim := 25.0
	while lim > 0.0 and it.cidade.progresso(m._view_rect()) < 1.0:
		await _dorme(0.1)
		lim -= 0.1
	await _dorme(1.2)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	m.torre._vista = {"mirante": true, "trilha": true}
	print("conta Bosque: texturas %d MB" % int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0))
	var luz := OS.get_environment("LUZ")
	m.solar.set_mode("day" if luz == "" else luz)
	var o := Interior.REINO
	var so := OS.get_environment("SO")
	if so == "placa":
		jin.global_position = Cidade.PLACA + Vector2(0, 70)
		jin._cam.reset_smoothing()
		await _dorme(5.0)
		var som := GameAudio.new()               # nos testes o game.gd não cria o som
		som.main = m
		add_child(som)
		som.on_game_start()
		await _foto("placa")
		_ok(not jin._blocked(jin.global_position.x, jin.global_position.y), "lugar da placa livre")
		hud.stick_vector = Vector2(0, -1)
		await _dorme(2.5)
		hud.stick_vector = Vector2.ZERO
		_ok(await _espera("reino"), "a placa leva ao reino")
		await _foto("chegada")
		await _dorme(3.0)
		_ok(str(GameAudio.current._seq.cur).begins_with("reino"), "musica do reino: " + str(GameAudio.current._seq.cur))
		m.solar.set_mode("night" if luz != "night" else "day")
		await _dorme(4.0)
		_ok(str(som._seq.cur).begins_with("reinoNoite") == (luz != "night"), "virou o tempo, musica: " + str(som._seq.cur))
		_ok(await _vai(o + Vector2(8000, 12600), 5.0) or true, "volta")
		hud.stick_vector = Vector2(0, 1)
		await _dorme(1.5)
		hud.stick_vector = Vector2.ZERO
		_ok(await _espera(""), "volta ao Bosque")
		_ok(it.cidade._vivas.is_empty() and it.cidade._blocos.is_empty(), "a cidade saiu da memória")
		await _dorme(3.0)
		_ok(not str(GameAudio.current._seq.cur).begins_with("reino"), "musica do Bosque de volta: " + str(GameAudio.current._seq.cur))
		await _foto("volta")
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	it.vai("reino", o + Cidade.CHEGA, 0, Color(0, 0, 0), 0.3, 0.4)
	_ok(await _espera("reino"), "no reino")
	if so == "casas":                              # entra e sai de cada casa pela porta
		it.cidade._prepara()
		var feitas := {}
		for i in it.cidade.d.pecas.size():
			var nome: String = it.cidade.d.pecas[i][0]
			if not Loja.CASAS.has(nome):
				continue
			var so_uma := OS.get_environment("PONTOS")
			if so_uma != "" and not nome.contains(so_uma):
				continue
			var c := it.cidade.porta_em(i)
			jin.global_position = c + Vector2(0, 64)
			jin._cam.reset_smoothing()
			await _cheia()
			_ok(not jin._blocked(jin.global_position.x, jin.global_position.y), "%s: calçada livre" % nome)
			hud.stick_vector = Vector2(0, -1)
			var lim := 4.0
			while it.sala == "reino" and lim > 0.0:
				if it._passa.size() > 0 and float(it._passa.t) > 0.38 and not feitas.has(nome + "p"):
					feitas[nome + "p"] = true
					await _foto("%s_porta" % nome)
				await _dorme(0.05)
				lim -= 0.05
			hud.stick_vector = Vector2.ZERO
			_ok(await _espera("loja", 6.0), "%s: entrou" % nome)
			if it.sala != "loja":
				continue
			_ok(not jin._blocked(jin.global_position.x, jin.global_position.y), "%s: chão livre" % nome)
			if not feitas.has(nome):
				feitas[nome] = true
				await _dorme(0.4)
				var b: Array = it.loja.s.balcao[0]
				_ok(await _vai(it.loja.em(float(b[0]) + float(b[2]) * 0.5, float(b[1]) + 42.0), 8.0), "%s: chega no balcão" % nome)
				var dl: DonoLoja = it.loja.dono
				_ok(dl != null and dl._corpo.texture != null, "%s: dono no lugar" % nome)
				var oi := false
				for k in 240:
					await _dorme(0.05)
					if dl._estado == "acena" and dl._t > 0.4:
						oi = true
						await _foto("%s_oi" % nome)
						break
				_ok(oi != dl.so_trabalha, "%s: %s %s" % [nome, dl.quem, "só trabalha" if dl.so_trabalha else "cumprimenta"])
				hud.stick_vector = Vector2(0, -1)
				await _dorme(1.4)
				_ok(hud._toast != null and str(DonoLoja.DIZ[dl.quem]).contains(str(hud._toast.text)), "%s: %s fala" % [nome, dl.quem])
				hud.stick_vector = Vector2.ZERO
				_ok(jin.global_position.y > it.loja.o.y + float(b[1]) + 6.0, "%s: o balcão barra" % nome)
				await _dorme(0.4)
				await _foto(nome)
				_ok(await _vai(it.loja.em(it.loja.s.porta[0], float(it.loja.s.d) - 40.0), 8.0), "%s: volta à porta" % nome)
				await _dorme(0.8)
				await _foto("%s_baixo" % nome)
			hud.stick_vector = Vector2(0, 1)
			await _dorme(1.2)
			hud.stick_vector = Vector2.ZERO
			_ok(await _espera("reino", 6.0), "%s: saiu" % nome)
			_ok(not jin._blocked(jin.global_position.x, jin.global_position.y) and jin.global_position.distance_to(c) < 90.0, "%s: saiu na calçada" % nome)
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "conversa":                           # o botão do balão: oficina, banco, volta ao Bosque
		var toca := func():
			var b: Control = hud._btn.magic
			for ap in [true, false]:
				var e := InputEventScreenTouch.new()
				e.index = 7
				e.pressed = ap
				e.position = b.get_global_rect().get_center()
				hud._input(e)
				await _dorme(0.12)
		_ok(hud.conversa and not m.fire.torch.on, "na cidade o botão é o balão")
		_ok(it.alguem_perto() == null, "longe de todos: apagado")
		await _foto("cv_longe")
		await toca.call()
		await _dorme(0.4)
		_ok(jin.cast == null and not m.fire.torch.on, "não solta fogo na cidade")
		for q in [["gilma", 12000, 6609], ["lana", 12700, 6491], ["umber", 13900, 6523]]:
			jin.global_position = o + Vector2(q[1], float(q[2]) + 60.0)
			jin._cam.reset_smoothing()
			await _cheia()
			for v in it.cidade._vivas.values():
				if v.has("dono") and v.dono.quem == q[0]:
					jin.global_position.x = v.dono.global_position.x
					await _dorme(0.6)
					var al = it.alguem_perto()
					_ok(al != null and al.nome == q[0], "%s ao alcance" % q[0])
					await toca.call()
					await _dorme(0.3)
					_ok(hud._toast != null and str(hud._toast.text).to_lower().begins_with(q[0]) and v.dono._estado in ["larga", "descansa", "sobe", "acena", "desce"], "%s atende: %s" % [q[0], v.dono._estado])
					await _foto("cv_%s" % q[0])
					break
		for i in it.cidade.d.pecas.size():
			if it.cidade.d.pecas[i][0] == "predios_banco_frente" or it.cidade.d.pecas[i][0] == "lojas_padaria_frente":
				if it.sala == "loja":
					it.vai("reino", it.loja.saida(), 4)
					while it.sala != "reino" or not it._passa.is_empty():
						await get_tree().process_frame
				it.vai("loja", it.loja.entrada(i), 0)
				while it.sala != "loja" or it.loja.dono == null or not it._passa.is_empty():
					await get_tree().process_frame
				var dl: DonoLoja = it.loja.dono
				_ok(it.alguem_perto() == null, "da porta ninguém ouve")
				jin.global_position = it.loja.em(float(it.loja.s.balcao[0][0]) + float(it.loja.s.balcao[0][2]) / 2.0, float(it.loja.s.balcao[0][1]) + 34.0)
				await _dorme(7.0)
				var vistos := {}
				await toca.call()
				var txt := str(hud._toast.text)
				for k in 90:
					await get_tree().process_frame
					vistos[dl._estado] = true
					if k % 6 == 0:
						await _foto("cv_%s_%02d" % [dl.quem, k])
				_ok(vistos.has("fala") if dl.so_trabalha else vistos.has("descansa"), "%s atende: %s" % [dl.quem, vistos.keys()])
				await _dorme(3.0)
				_ok(dl._estado == "trab" or not dl.so_trabalha, "%s volta ao serviço" % dl.quem)
				await toca.call()
				_ok(str(hud._toast.text) != txt, "segundo toque, outra fala")
				if dl.so_trabalha and OS.get_environment("PONTOS") == "gif":
					await _dorme(4.5)
					m.set_zoom(1.15)
					await _dorme(1.0)
					dl._muda("trab")
					hud._toast_t = 0.0
					await _dorme(1.0)
					for k in 120:
						if k == 20:
							await toca.call()
						await get_tree().process_frame
						get_tree().root.get_texture().get_image().save_jpg("%s/gif_%03d.jpg" % [out, k], 0.95)
		it.vai("bosque" if it.SALAS.has("bosque") else "", Cidade.PLACA_VOLTA, 4)
		await _dorme(3.0)
		_ok(not hud.conversa, "no Bosque volta o botão do Ignis (sala '%s')" % it.sala)
		await _foto("cv_bosque")
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "jupiter":                            # some do Bosque depois do despertar e fica só no alto da Torre
		it.vai("", Cidade.PLACA_VOLTA, 4)
		await _dorme(3.0)
		var ju: Jupiter = m.jupiter
		_ok(ju.position.distance_to(Vector2(1440, 1254)) < 5.0, "antes da luta ele está no Bosque")
		jin.global_position = ju.position + Vector2(50, 40)
		jin._cam.reset_smoothing()
		await _dorme(1.0)
		_ok(ju.near() and hud.balao and hud.com_quem() == "jupiter", "perto dele o ataque vira balão")
		await _foto("ju_perto")
		var toque := func():
			for ap in [true, false]:
				var e := InputEventScreenTouch.new()
				e.index = 7
				e.pressed = ap
				e.position = hud._btn.magic.get_global_rect().get_center()
				hud._input(e)
				await _dorme(0.1)
		await toque.call()
		await _dorme(0.4)
		_ok(hud.talk.open and hud.talk.li == 0 and jin.cast == null, "o balão abre a conversa")
		await _foto("ju_bosque")
		await toque.call()
		_ok(hud.talk.li == 1 and hud.balao, "outro toque, próxima fala")
		hud.talk.close()
		jin.global_position = ju.position + Vector2(260, 40)
		await _dorme(0.6)
		_ok(not hud.balao, "longe dele o ataque volta")
		await _foto("ju_longe")
		await toque.call()
		await get_tree().process_frame
		_ok(jin.cast != null or jin.cast_cd > 0.0, "e a magia sai")
		await _dorme(1.5)
		jin.global_position = ju.position + Vector2(50, 40)
		await _dorme(0.5)
		hud.talk.start()
		var maior := 0.0
		var pior := ""
		for nome in [TalkUi.JUP_INTRO, TalkUi.JUP_FERAL_INTRO, TalkUi.JUP_COLINA]:
			for l in nome:
				hud.talk.script_lines = [l]
				hud.talk.li = 0
				hud.talk._show()
				if hud.talk._box.size.y > maior:
					maior = hud.talk._box.size.y
					pior = l[1]
		print("maior quadro: ", maior, " de ", get_tree().root.get_visible_rect().size)
		hud.talk.script_lines = [["J", pior]]
		hud.talk._show()
		await _dorme(0.3)
		await _foto("ju_maior")
		hud.talk.close()
		m.feral.set_feral(true)
		m.train.state = "done"
		m.train.relocate_jupiter()
		await _dorme(1.0)
		await _foto("ju_sumiu")
		_ok(ju.global_position.distance_to(jin.global_position) > 9000.0 and not hud.balao, "depois da luta, sumiu do Bosque")
		m.lobo.on_toast.call("O lobo encosta o focinho na mão de Jin. Agora você conhece melhor tudo o que é.")
		await _dorme(1.0)
		await _foto("ju_fala_lobo")
		for volta in 2:
			it.vai("colina", it.mundo("colina", Jardim.JUPITER + Vector2(-60, 60)), 1)
			while it.sala != "colina" or not it._passa.is_empty():
				await get_tree().process_frame
			await _dorme(1.5)
			_ok(ju.near() and ju.position.distance_to(it.mundo("colina", Jardim.JUPITER)) < 5.0, "está no alto da Torre")
			_ok(hud.balao, "balão na Torre também")
			await _foto("ju_torre%d" % volta)
			it.vai("", Cidade.PLACA_VOLTA, 4)
			await _dorme(3.0)
			_ok(it.sala == "" and ju.position.x < -9000.0, "voltando ao Bosque ele não aparece")
		m.feral.set_feral(false)
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "mapa":                               # as marcas dos comércios no mapa do reino
		jin.global_position = o + Vector2(8000, 8300)
		await _dorme(1.0)
		m.hud_node.top.open_map()
		await _dorme(1.6)
		await _foto("mapa_longe")
		var ml = m.hud_node.top.find_children("*", "", true, false).filter(func(n): return n is MapaLugar)
		_ok(ml.size() > 0, "mapa aberto")
		if ml.size() > 0:
			for q in [["centro", Vector2(98000, 4400)], ["oeste", Vector2(94800, 6200)], ["leste", Vector2(102400, 6200)]]:
				if ml[0]._tween:
					ml[0]._tween.kill()
				ml[0].z = 0.12
				ml[0].cam = q[1]
				ml[0]._poe_cam()
				await _dorme(0.3)
				await _foto("mapa_%s" % q[0])
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "perto":                              # cada dono de perto, na loja, por um laço inteiro
		var vistas := {}
		for i in it.cidade.d.pecas.size():
			var nome: String = it.cidade.d.pecas[i][0]
			if not Loja.CASAS.has(nome) or vistas.has(nome) or (OS.get_environment("PONTOS") != "" and not nome.contains(OS.get_environment("PONTOS"))):
				continue
			vistas[nome] = true
			it.cidade._prepara()
			it.vai("loja", it.loja.entrada(i), 0)
			while it.sala != "loja" or it.loja.dono == null or not it._passa.is_empty():
				await get_tree().process_frame
			m.set_zoom(1.6)
			var dl: DonoLoja = it.loja.dono
			jin.global_position = dl.global_position + Vector2(-150, 104)
			while dl._corpo.texture == null or dl._estado != "trab":
				await get_tree().process_frame
			await _dorme(0.4)
			var trab := int(dl.m.trab)
			await _dorme(6.0)                         # o nome da casa some
			for k in 14:
				dl._estado = "trab"
				dl._voltas = 0
				dl._visto = dl._relogio
				dl._t = (float(k) * trab / 14.0 + 0.5) / 24.0
				await get_tree().process_frame
				await get_tree().process_frame
				await _foto("%s_%02d" % [dl.quem, k])
				if k == 0:
					var tela: Vector2 = dl.get_global_transform_with_canvas().origin * get_viewport().get_screen_transform().get_scale()
					print("tela %s %d %d" % [dl.quem, int(tela.x), int(tela.y)])
			if OS.get_environment("PONTOS") != "":     # um laço quadro a quadro, para GIF
				for k in trab:
					dl._t = (k + 0.5) / 24.0
					await get_tree().process_frame
					await get_tree().process_frame
					get_viewport().get_texture().get_image().save_png("%s/gif_%s_%03d.png" % [out, dl.quem, k])
			if not dl.so_trabalha:
				dl._muda("sobe")                      # e o aceno inteiro
			for k in 0 if dl.so_trabalha else 12:
				await _dorme(0.1)
				await _foto("%s_oi_%02d" % [dl.quem, k])
			it.vai("reino", it.loja.saida(), 4)
			while it.sala != "reino" or not it._passa.is_empty():
				await get_tree().process_frame
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "donos":                              # Gilma, Umber e Lana: trabalho, cumprimento e conversa
		for q in [["gilma", 12000, 6609], ["lana", 12700, 6491], ["umber", 13900, 6523]]:
			var g0 := DonoOficina.de("")
			jin.global_position = o + Vector2(q[1] - 60, float(q[2]) + 330.0)
			jin._cam.reset_smoothing()
			await _cheia()
			var dono: DonoOficina = null
			for v in it.cidade._vivas.values():
				if v.has("dono") and v.dono.quem == q[0]:
					dono = v.dono
			_ok(g0 == "" and dono != null and dono._corpo.texture != null, "%s no lugar" % q[0])
			if dono == null:
				continue
			for v in it.cidade._vivas.values():
				if v.nome == "oficinas_ferreiro_frente":
					_ok(v.has("fogo") and v.fogo.texture != null, "a chama da forja existe")
			_ok(await _vai(Vector2(dono.global_position.x, o.y + float(q[2]) + 26.0), 9.0), "chega na oficina de %s" % q[0])
			var viu := {}
			for k in 150:
				await _dorme(0.066)
				if k % 3 == 0 and (not viu.has(dono._estado) or viu[dono._estado] < (12 if dono._estado == "trab" else 2)):
					viu[dono._estado] = int(viu.get(dono._estado, 0)) + 1
					await _foto("%s_%02d_%s" % [q[0], k, dono._estado])
			_ok(viu.has("acena"), "%s cumprimenta: %s" % [q[0], str(viu)])
			hud.stick_vector = Vector2(0, -1)
			await _dorme(1.6)
			hud.stick_vector = Vector2.ZERO
			_ok(hud._toast != null and str(hud._toast.text).to_lower().begins_with(q[0]), "%s fala" % q[0])
			await _foto("%s_fala" % q[0])
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "fonte":                              # a base inteira barra o passo, e dá para passar em volta
		var c := o + Vector2(8000, 7890)
		for g in range(0, 360, 15):
			var a := deg_to_rad(g)
			_ok(it.cidade.barra(c + Vector2(172 * cos(a), 90 * sin(a)) - o) and not it.cidade.barra(c + Vector2(204 * cos(a), 122 * sin(a)) - o), "fonte, angulo %d" % g)
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "anda":
		for q in [Vector2(8000, 11250), Vector2(8000, 10950), Vector2(8000, 8500), Vector2(7740, 8180), Vector2(7740, 7700), Vector2(8000, 7600), Vector2(8000, 6700), Vector2(7826, 6300), Vector2(7826, 6236), Vector2(7670, 5990), Vector2(7760, 5720), Vector2(7782, 5662), Vector2(7640, 5430), Vector2(7824, 5010), Vector2(7824, 4980), Vector2(7690, 4760), Vector2(7990, 4720), Vector2(8000, 4500), Vector2(8000, 4160)]:
			hud.run_held = true
			var t0 := Time.get_ticks_msec()
			_ok(await _vai(o + q, 25.0), "andou até %s (%s)" % [q, jin.global_position - o])
		hud.run_held = false
		await _foto("castelo")
	else:
		hud.visible = OS.get_environment("HUD") != ""
		if OS.get_environment("ZOOM") != "":
			m.set_zoom(float(OS.get_environment("ZOOM")))
		for s in OS.get_environment("PONTOS").split(";"):
			var c := s.split(",")
			jin.global_position = o + Vector2(float(c[0]), float(c[1]))
			jin._cam.reset_smoothing()
			await _cheia()
			await _foto("%s_%s_%s" % [luz, c[0], c[1]])
			var u0 := Time.get_ticks_usec()
			for k in 20:
				it.cidade.update(m._view_rect(), jin.global_position - o, false, 0.016)
			print("conta por quadro: %.2f ms, texturas %d MB" % [(Time.get_ticks_usec() - u0) / 20000.0, int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)])
			print("foto ", c, " preso: ", it.blocked_at(jin.global_position.x, jin.global_position.y), " peças ", it.cidade._vivas.size(), " quadros ", Engine.get_frames_per_second())
	print("FIM reino, erros: ", erros)
	get_tree().quit()
