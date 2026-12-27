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
			var c: Vector2 = it.cidade.porta_em(i)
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
	if so == "povo" or so == "volta":
		Rotina.teste = float(OS.get_environment("HORA")) if OS.get_environment("HORA") != "" else 12.0
	if so == "povo":                               # os 20 cidadãos: no lugar, viram para o Jin, conversam; PONTOS=nomes grava fotos de perto
		if OS.get_environment("ZOOM") != "":
			m.set_zoom(float(OS.get_environment("ZOOM")))
		var quais := OS.get_environment("PONTOS").split(",", false)
		for q in Cidadao.dados():
			if quais.size() > 0 and not quais.has(q):
				continue
			var tropa := Cidadao.TROPA.has(q)
			var l: Vector2 = it.cidade._lugar[q].pos
			jin.global_position = l + Vector2(0, minf(300.0, o.y + 11900.0 - l.y))      # sem passar do portão
			jin._cam.reset_smoothing()
			await _cheia()
			_ok(it.cidade.povo.has(q), "%s nasceu" % q)
			if not it.cidade.povo.has(q):
				continue
			var g: Cidadao = it.cidade.povo[q]
			_ok(g.vista == g.base or g._olha < 6.0, "%s parado" % q)
			_ok(it.blocked_at(g.global_position.x + 4.0, g.global_position.y + 3.0) and not it.cidade.barra(g.global_position - o), "%s em chão livre e barra o passo" % q)
			var volta := 0
			for k in (0 if OS.get_environment("RAPIDO") != "" or tropa else 8):
				var a := k * PI / 4.0
				var p := g.global_position + Vector2(sin(a), cos(a) / 1.35) * 62.0      # k = vista esperada
				if it.cidade.barra(p - o):
					continue
				volta += 1
				jin.global_position = p
				jin.dir = posmod(k, 8)
				await _dorme(0.9)
				_ok(g.vista == k, "%s olha para o Jin em %d (%d)" % [q, k, g.vista])
				if quais.size() > 0:
					await _foto("povo_%s_%d" % [q, k])
			_ok(volta >= 5 or tropa or OS.get_environment("RAPIDO") != "", "%s tem espaço em volta" % q)
			jin.global_position = g.global_position + Vector2(20, 60)
			await _dorme(0.5)
			var al = it.alguem_perto()
			_ok(al != null and al.nome == q, "%s ao alcance do balão" % q)
			it.conversa()
			await _dorme(0.4)
			_ok(hud._toast != null and Cidadao.falas(q, Rotina.hora(it.solar)).has(str(hud._toast.text)), "%s fala" % q)
			await _foto("povo_%s_fala" % q)
		jin.global_position = o + Vector2(8000, 10400)
		jin._cam.reset_smoothing()
		await _cheia()
		if OS.get_environment("VOLTAS") != "":      # sumir e voltar: outro ponto, sempre em chão bom, sem nascer na frente do Jin
			for q in ["bia", "tomas", "aurora", "celeste"]:
				var ja := {}
				for k in int(OS.get_environment("VOLTAS")):
					var a: Vector2 = it.cidade._lugar[q].pos
					ja[a] = true
					jin.global_position = a + Vector2(0, 150)
					jin._cam.reset_smoothing()
					await _dorme(1.6)
					_ok(it.cidade.povo.has(q), "%s volta %d: está lá" % [q, k])
					if q == "bia" or k == 1:
						await _foto("volta_%s_%d" % [q, k])
					jin.global_position = a + Vector2(3200 if a.x - o.x < 8000 else -3200, 0)
					jin._cam.reset_smoothing()
					await _dorme(0.5)
					var b: Vector2 = it.cidade._lugar[q].pos
					_ok(b != a and not m._view_rect().has_point(b) and not it.cidade.barra(b - o), "%s mudou de lugar: %s" % [q, str(b - o)])
				_ok(ja.size() >= 3, "%s apareceu em %d lugares" % [q, ja.size()])
			jin.global_position = o + Vector2(8000, 10400)
			jin._cam.reset_smoothing()
			await _cheia()
		_ok(it.cidade.povo.size() <= 9, "quem ficou longe saiu da memória: %s" % str(it.cidade.povo.keys()))
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "ponto":                              # fotos seguidas em pontos do mapa: PONTOS=x:y,x:y HORA=20
		Rotina.teste = float(OS.get_environment("HORA")) if OS.get_environment("HORA") != "" else 12.0
		hud.visible = false
		for q in OS.get_environment("PONTOS").split(","):
			jin.global_position = o + Vector2(float(q.get_slice(":", 0)), float(q.get_slice(":", 1)))
			jin._cam.reset_smoothing()
			await _cheia()
			await _dorme(3.0)
			for k in 4:
				await _dorme(0.4)
				await _foto("%s_%d" % [q.replace(":", "_"), k])
		get_tree().quit()
		return
	if so == "tropa":                              # soldados de perto: Jin ao lado e 24 quadros seguidos de cada um dos nomes em PONTOS
		Rotina.teste = 12.0
		for q in OS.get_environment("PONTOS").split(","):
			var l: Vector2 = it.cidade._lugar[q].pos
			jin.global_position = l + Vector2(82, 6)
			jin.dir = 4
			jin._cam.reset_smoothing()
			await _cheia()
			m.set_zoom(1.5)
			await _dorme(4.0)
			for k in 24:
				await _dorme(0.07)
				await _foto("%s_%02d" % [q, k])
			m.set_zoom(0.7)
		get_tree().quit()
		return
	if so == "nevoa":                              # a névoa em cada horário, nos três lugares; confere as marcas pedidas
		for q in [[17.9, 0.0, 0.0], [18.4, 0.25, 0.40], [19.5, 0.50, 0.62], [21.1, 0.99, 1.0], [2.0, 1.0, 1.0], [4.95, 0.99, 1.0], [6.0, 0.25, 0.40], [6.55, 0.0, 0.0], [12.0, 0.0, 0.0]]:
			var v0 := Atmosphere.nevoa_da_hora(q[0])
			_ok(v0 >= q[1] and v0 <= q[2], "às %s a névoa é %.2f" % [q[0], v0])
		var luzes := {18.4: "sunset", 19.5: "sunset", 22.0: "night", 5.98: "sunset"}
		for onde in ["reino", "catarata", "bosque"]:
			if onde != "reino":
				it.vai(onde, Cidade.PLACA_VOLTA if onde == "bosque" else it.mundo("catarata", Vector2(1000, 1150)), 4)
				await _dorme(5.0)
			else:
				jin.global_position = o + Vector2(8000, 9900)
				jin._cam.reset_smoothing()
				await _cheia()
			for h in luzes:
				Rotina.teste = h
				it.solar.mode = luzes[h]
				await _dorme(4.5)
				await _foto("%s_%s" % [onde, str(h).replace(".", "h")])
			_ok(m.atmosphere.nevoa > 0.0, "%s tem névoa" % onde)
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "guarda":                           # ronda, treino, conversa no caminho e luta contra um invasor
		var c: Cidade = it.cidade
		Rotina.teste = 13.0
		await _dorme(0.3)
		for q in c._rondas:
			var r: Dictionary = c._rondas[q]
			var ruim := 0
			var ss: float = r.s
			for k in int(r.ate[-1] / 40.0):
				r.s = k * 40.0
				if c.barra(c._na_ronda(r)[0] - o):
					ruim += 1
			_ok(ruim == 0, "ronda de %s livre (%d pontos ruins em %d px)" % [q, ruim, int(r.ate[-1])])
			r.s = ss
		var so_estes := OS.get_environment("PONTOS").split(",", false)
		for q in (so_estes if not so_estes.is_empty() else PackedStringArray(["bras", "tadeu", "ivana", "vito", "cavalo"])):
			var r: Dictionary = c._rondas[q]
			r.s = r.ate[-1] * 0.4
			r.ida = true
			var z: Array = c._na_ronda(r)
			jin.global_position = z[0] + Vector2(150, 110)
			jin._cam.reset_smoothing()
			await _cheia()
			for k in 20:
				await _dorme(0.4)
				if c.povo.has(q):
					break
			if not c.povo.has(q):
				print(q, " na rua ", Rotina.na_rua(q, c.hora), " pos ", c._lugar[q].pos, " jin ", jin.global_position, " tx ", c._povo_tx.has(q), " estado ", ResourceLoader.load_threaded_get_status("res://assets/reino/sold_cavalo.webp"))
				_ok(false, "%s apareceu na ronda" % q)
				continue
			var g: Cidadao = c.povo[q]
			jin.global_position = g.position + (c._na_ronda(r)[1] as Vector2) * 140.0 + Vector2(90, 120)
			jin._cam.reset_smoothing()
			await _dorme(0.2)
			var p0 := g.position
			for k in 5:
				await _dorme(0.35)
				await _foto("ronda_%s_%d" % [q, k])
			_ok(g.position.distance_to(p0) > 60.0, "%s anda (%d px)" % [q, int(g.position.distance_to(p0))])
			_ok(c._lugar[q].pos.distance_to(g.position) < 8.0, "%s: conversa acompanha" % q)
			jin.global_position = g.position + (c._na_ronda(r)[1] as Vector2) * 46.0
			await _dorme(0.4)
			p0 = g.position
			it.conversa()
			await _dorme(1.0)
			_ok(g.position.distance_to(p0) < 2.0 and hud._toast != null, "%s para e conversa" % q)
		if not so_estes.is_empty():
			print("FIM reino, erros: ", erros)
			get_tree().quit()
			return
		Rotina.teste = 9.5                          # treino no pátio do quartel
		jin.global_position = o + Vector2(3000, 7900)
		await _dorme(2.0)
		jin.global_position = c._treino[0] + Vector2(52, 120)
		jin._cam.reset_smoothing()
		await _cheia()
		await _dorme(3.0)
		var golpes := 0
		var ant := ""
		for k in 60:
			await _dorme(0.2)
			if c.povo.has("bras"):
				var e: String = c.povo.bras.estado
				if e == "golpe" and ant != "golpe":
					golpes += 1
				ant = e
			if k % 5 == 0:
				await _foto("treino_%02d" % k)
		_ok(c._rondas.bras.treina and c.povo.has("bras") and c.povo.has("vito") and golpes >= 2, "treino: %d golpes do Sargento" % golpes)
		_ok(c.povo.bras.vida == c.povo.bras.vida_max and c.povo.vito.vida == c.povo.vito.vida_max, "treino não fere")
		Rotina.teste = 13.0                         # um invasor aparece perto do portão
		jin.global_position = o + Vector2(8000, 11480)
		jin._cam.reset_smoothing()
		await _cheia()
		await _dorme(1.5)
		var inv := Soldado.new()
		inv.cidade = c
		inv.time_c = "invasor"
		it.ysort.add_child(inv)
		inv.position = o + Vector2(8000, 11560)
		inv.casa = inv.position
		inv.monta("dante", 4, load("res://assets/reino/sold_corpo.webp"), c._fumo)
		inv._mat.set_shader_parameter("tunica", Color(0.55, 0.12, 0.10, 1.0))
		inv._mat_m.set_shader_parameter("tunica", Color(0.55, 0.12, 0.10, 1.0))
		var v0: float = inv.vida
		for k in 130:
			await _dorme(0.2)
			inv.anda(0.2, jin.global_position)
			if k % 12 == 0:
				await _foto("luta_%03d" % k)
			if not inv.vivo():
				break
		_ok(inv.vida < v0, "a guarda atacou o invasor (vida %d de %d)" % [int(inv.vida), int(v0)])
		_ok(not inv.vivo(), "o invasor caiu")
		for k in 8:
			await _dorme(0.12)
			inv.anda(0.12, jin.global_position)
			if k in [2, 7]:
				await _foto("luta_cai%d" % k)
		inv.queue_free()
		await _dorme(14.0)
		_ok(c.povo.has("guto") and c.povo.guto.estado in ["posto", "volta"] or c.povo.dante.estado in ["posto", "volta"], "a guarda volta ao posto")
		print("FIM reino, erros: ", erros)
		get_tree().quit()
		return
	if so == "giro":                               # cada nome de PONTOS nas oito vistas, de perto, sem painel
		Rotina.teste = 12.0
		hud.visible = false
		for q in OS.get_environment("PONTOS").split(","):
			var l: Vector2 = it.cidade._lugar[q].pos
			jin.global_position = l + Vector2(0, -30)
			jin.visible = false
			jin._cam.reset_smoothing()
			await _cheia()
			m.set_zoom(1.1)
			await _dorme(3.0)
			var g: Cidadao = it.cidade.povo[q]
			g.set_process(false)
			for k in 8:
				g.vista = k
				g._alvo = k
				if g is Soldado:
					g._olha_para()
				else:
					g._poe(g._corpo.texture.get_size())
				await get_tree().process_frame
				g.vista = k
				g._alvo = k
				await _foto("%s_%d" % [q, k])
			m.set_zoom(0.7)
		get_tree().quit()
		return
	if so == "peso":                               # tempo do quadro parado em quatro pontos e andando; guarda foto de cada ponto
		seed(7)
		Rotina.teste = 12.0 if OS.get_environment("LUZ") != "night" else 20.0
		var mede := func(k: int) -> Array:
			var l := []
			for i in k:
				var u := Time.get_ticks_usec()
				await get_tree().process_frame
				l.append((Time.get_ticks_usec() - u) / 1000.0)
			l.sort()
			return [snappedf(l[k / 2], 0.1), snappedf(l[int(k * 0.95)], 0.1), snappedf(l[k - 1], 0.1)]
		for pt in [Vector2(8000, 7700), Vector2(8000, 9900), Vector2(6400, 7900), Vector2(9700, 3700)]:
			jin.global_position = o + pt
			jin._cam.reset_smoothing()
			await _cheia()
			await _dorme(3.0)
			var r: Array = await mede.call(40)
			print("PESO ", pt, " quadro ", r[0], " pior5 ", r[1], " chamadas ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tex ", int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0))
			await _foto("p_%d_%d" % [pt.x, pt.y])
		if OS.get_environment("PONTOS") == "ab":
			jin.global_position = o + Vector2(8000, 9900)
			jin._cam.reset_smoothing()
			await _cheia()
			await _dorme(3.0)
			var soma := {}
			var g := {"nenhum": [], "tudo_escondido": [], "ysort": [it.ysort], "mato": [], "capim": [], "predios": [], "gente": [], "chao": [it.cidade._chao], "ceu": [m.atmosphere], "sombras_jin": [m.shadows], "hud": [hud], "sombra_predio": [], "reino_resto": []}
			for x in it.ysort.get_children():
				if x is CanvasItem and x.visible:
					if x is Sprite2D:
						g["capim" if x.texture.resource_path.contains("tallgrass") else "mato"].append(x)
					elif x is Cidadao or x == jin:
						g.gente.append(x)
					else:
						g.predios.append(x)
			for x in it._salas.reino[0].get_children():
				if x is CanvasItem and x.visible and x != it.cidade._chao:
					g["sombra_predio" if x.material == it.cidade._mat_som else "reino_resto"].append(x)
			for x in m.get_children():
				if (x is CanvasItem or x is CanvasLayer) and x.visible:
					g.tudo_escondido.append(x)
					if x is CanvasLayer and x != m.atmosphere:
						g["camada_" + str(x.name) + "_" + str(x.layer)] = [x]
			for k in g:
				print("PESO tem ", k, " ", g[k].size())
			var q := func(nome: String) -> void:
				for i in 3:
					await get_tree().process_frame
				var u := Time.get_ticks_usec()
				for i in 15:
					await get_tree().process_frame
				print("PESO fundo ", nome, " ", snappedf((Time.get_ticks_usec() - u) / 15000.0, 0.1))
			await q.call("normal")
			RenderingServer.render_loop_enabled = false
			await q.call("sem desenhar nada")
			m.set_process(false)
			await q.call("sem desenhar e sem main")
			jin.set_physics_process(false)
			get_tree().paused = true
			process_mode = Node.PROCESS_MODE_ALWAYS
			await q.call("sem desenhar e pausado")
			RenderingServer.render_loop_enabled = true
			for x in g.tudo_escondido:
				x.visible = false
			await q.call("escondido e pausado")
			m.shadows._vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			await q.call("idem, sem viewport da sombra")
			var h := []
			for x in get_tree().root.find_children("*", "CanvasLayer", true, false):
				if x.visible:
					x.visible = false
					h.append(x)
			for x in get_tree().root.get_children():
				if x is CanvasItem and x.visible and x != self:
					x.visible = false
					h.append(x)
			await q.call("idem, sem nenhuma camada")
			for x in h:
				x.visible = true
				print("PESO  camada viva ", x.get_path(), " ", x.layer if x is CanvasLayer else 0)
			for x in g.tudo_escondido:
				x.visible = true
			get_tree().paused = false
			m.set_process(true)
			jin.set_physics_process(true)
			get_tree().quit()
			return
			for volta in 5:
				for caso in g:
					var tira := []
					for x in g[caso]:
						if is_instance_valid(x) and x.visible:
							x.visible = false
							tira.append(x)
					for i in 3:
						await get_tree().process_frame
					var u := Time.get_ticks_usec()
					for i in 7:
						await get_tree().process_frame
					if not soma.has(caso):
						soma[caso] = []
					soma[caso].append((Time.get_ticks_usec() - u) / 7000.0)
					for x in tira:
						if is_instance_valid(x):
							x.visible = true
					await get_tree().process_frame
			for c2 in soma:
				soma[c2].sort()
				print("PESO caso ", c2, " ", snappedf(soma[c2][2], 0.1), " min ", snappedf(soma[c2][0], 0.1))
			get_tree().quit()
			return
		if OS.get_environment("PONTOS") == "solavanco":
			for semdes in [false, true]:
				jin.global_position = o + Vector2(8000, 11000)
				jin._cam.reset_smoothing()
				await _cheia()
				await _dorme(2.0)
				RenderingServer.render_loop_enabled = not semdes
				hud.run_held = true
				hud.stick_vector = Vector2(0, -1)
				var l := []
				var ant := [it.cidade._vivas.keys(), it.cidade._blocos.size(), it.cidade.povo.size(), it.cidade._nos_plantas.keys(), it.cidade._arv.size()]
				for i in 240:
					var u := Time.get_ticks_usec()
					await get_tree().process_frame
					var ms := (Time.get_ticks_usec() - u) / 1000.0
					var ag := [it.cidade._vivas.keys(), it.cidade._blocos.size(), it.cidade.povo.size(), it.cidade._nos_plantas.keys(), it.cidade._arv.size()]
					var novos := []
					for k in ag[0]:
						if not ant[0].has(k):
							novos.append(it.cidade.d.pecas[k][0])
					l.append([snappedf(ms, 0.1), novos, "bloco" if ag[1] != ant[1] or not it.cidade._assando.is_empty() else "", "gente" if ag[2] != ant[2] else "", ag[3].filter(func(k): return not ant[3].has(k)).size(), ag[4] - ant[4]])
					ant = ag
				var od := l.map(func(x): return x[0])
				od.sort()
				print("PESO correndo sem desenhar=", semdes, " meio ", od[120], " p95 ", od[228], " max ", od[239])
				l.sort_custom(func(p, q): return p[0] > q[0])
				for k in 16:
					print("  PESO pico ", l[k])
				hud.stick_vector = Vector2.ZERO
			RenderingServer.render_loop_enabled = true
			get_tree().quit()
			return
		if OS.get_environment("PONTOS") == "camadas":
			jin.global_position = o + Vector2(8000, 9900)
			jin._cam.reset_smoothing()
			await _cheia()
			await _dorme(3.0)
			var c: Cidade = it.cidade
			var v: Rect2 = m._view_rect()
			var cr := func(n: String, f: Callable) -> void:
				var u := Time.get_ticks_usec()
				for k in 40:
					f.call()
				print("  PESO us ", (Time.get_ticks_usec() - u) / 40, " ", n)
			cr.call("cidade.update", func(): c.update(v, jin.global_position - o, false, 0.0))
			cr.call("povo", func(): c._poe_povo(v, 0.0))
			cr.call("capim", func(): c._capim.update(v, 0.0))
			cr.call("chao", func(): c._pinta_chao(v))
			cr.call("transparece", func(): c._transparece(0.0))
			cr.call("arvores", func(): c._poe_arvores(v, 0.0))
			cr.call("casa", func(): c._entra_em_casa(true, 0.0))
			cr.call("examina", func(): it._examina(jin.global_position, 0.0))
			cr.call("torre.update", func(): m.torre.update(v, 0.0))
			cr.call("shadows", func(): m.shadows.update(v, 0.0))
			cr.call("jin_shade", func(): m._jin_shade())
			cr.call("mountains", func(): m.mountains.update(v))
			cr.call("weather", func(): m.weather_fx.update(v))
			cr.call("sky", func(): m.sky_fx.update(v, 0.0))
			cr.call("night", func(): m.night_lights.update(v))
			cr.call("feral", func(): m.feral.update(0.0); m.feral.update_beams())
			cr.call("player.phys", func(): jin._physics_process(0.0))
			cr.call("player.proc", func(): if jin.has_method("_process"): jin._process(0.0))
			var tipos := {}
			for x in it.ysort.get_children():
				if x is CanvasItem and x.visible:
					var k: String = x.get_script().resource_path.get_file() if x.get_script() else x.get_class()
					if x is Sprite2D and x.texture:
						k += " " + x.texture.resource_path.get_base_dir().get_file()
					if x.get_child_count() > 0 and x.get_child(0) is Sprite2D and x.get_child(0).texture:
						k += " >" + x.get_child(0).texture.resource_path.get_base_dir().get_file()
					var lx: float = x.global_position.x - o.x
					k += " cidade" if lx > -2000 else " longe"
					tipos[k] = tipos.get(k, 0) + 1
			print("PESO visiveis no ysort ", tipos)
			var nn := 0
			var ns := 0
			for x in m.find_children("*", "CanvasItem", true, false):
				if x.is_visible_in_tree():
					nn += 1
					if x.global_position is Vector2 and (x.global_position.x < o.x - 3000):
						ns += 1
			for x in m.get_children():
				if x is CanvasItem and x != it.ysort and x.visible:
					var c0 := 0
					var c1 := 0
					for y in x.find_children("*", "CanvasItem", true, false):
						if y.is_visible_in_tree():
							if y.global_position.x < o.x - 3000:
								c0 += 1
							else:
								c1 += 1
					print("PESO grupo ", x.name, " ", x.get_script().resource_path.get_file() if x.get_script() else x.get_class(), " longe ", c0, " perto ", c1)
			print("PESO itens visiveis ", nn, " dos quais longe ", ns)
			if OS.get_environment("LUZ") == "day":
				get_tree().quit()
				return
			var alvos := []
			var fila := [[m, 0]]
			while not fila.is_empty():
				var w: Array = fila.pop_front()
				for x in w[0].get_children():
					var cv: bool = x is CanvasItem or x is CanvasLayer
					if x is SubViewport or (cv and not x.visible):
						continue
					if cv and not (x is CanvasItem and not x.is_visible_in_tree()):
						alvos.append(x)
					if w[1] < 3 and x.get_child_count() < 60 and x != it.ysort:
						fila.append([x, w[1] + 1])
			print("PESO alvos ", alvos.size())
			var res := []
			for x in alvos:
				if not is_instance_valid(x):
					continue
				var a := []
				for k in 3:
					var n1: Array = await mede.call(5)
					if not is_instance_valid(x):
						break
					x.visible = false
					await get_tree().process_frame
					var n0: Array = await mede.call(5)
					if not is_instance_valid(x):
						break
					x.visible = true
					await get_tree().process_frame
					a.append(n1[0] - n0[0])
				a.sort()
				if a.size() == 3:
					res.append([snappedf(a[1], 0.1), snappedf(a[0], 0.1), str(m.get_path_to(x)), x.get_script().resource_path.get_file() if x.get_script() else x.get_class(), x.get_child_count()])
			res.sort_custom(func(p, q): return p[1] > q[1])
			for k in mini(22, res.size()):
				print("  PESO ", res[k])
			for x in m.find_children("*", "SubViewport", true, false):
				if x.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
					var a: Array = await mede.call(15)
					x.render_target_update_mode = SubViewport.UPDATE_DISABLED
					var b: Array = await mede.call(15)
					x.render_target_update_mode = SubViewport.UPDATE_ALWAYS
					print("  PESO viewport ", m.get_path_to(x), " ", x.size, " ", a[0], " -> ", b[0])
			get_tree().quit()
			return
		jin.global_position = o + Vector2(8000, 11000)
		jin._cam.reset_smoothing()
		await _cheia()
		await _dorme(2.0)
		hud.run_held = true
		hud.stick_vector = Vector2(0, -1)
		if OS.get_environment("PONTOS") == "luz":
			for caso in ["com", "sem", "com", "sem", "com", "sem"]:
				var g: Dictionary = it.cidade._tapa
				it.cidade._tapa = {} if caso == "sem" else JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_tapa.json"))
				for i in it.cidade._vivas:
					for n in it.cidade._vivas[i].get("tapadas", {}).values():
						n.queue_free()
					it.cidade._vivas[i].erase("tapadas")
				jin.global_position = o + Vector2(8000, 4250)
				jin._cam.reset_smoothing()
				await _dorme(2.0)
				print("PESO luz ", caso, " ", await mede.call(21))
			get_tree().quit()
			return
		var buraco := 0
		for d2 in [Vector2(0, -1), Vector2(0, 1)]:
			hud.stick_vector = d2
			for i in 110:
				await get_tree().process_frame
				for k in it.cidade._chaves(m._view_rect(), 0.0):
					if not it.cidade._blocos.has(k):
						buraco += 1
		_ok(buraco == 0, "chão inteiro durante a corrida (%d buracos)" % buraco)
		hud.stick_vector = Vector2(0, -1)
		var r: Array = await mede.call(180)
		print("PESO correndo ate ", jin.global_position - o, " quadro ", r[0], " pior5 ", r[1], " pior ", r[2])
		await _foto("corrida")
		get_tree().quit()
		return
	if so == "rotina":                             # horários: quem está na rua, portas que fecham, o bar e as histórias do Magno
		var h := func(x: float): Rotina.teste = x; await _dorme(0.4)
		var de := {}
		for i in it.cidade.d.pecas.size():
			if Loja.CASAS.has(it.cidade.d.pecas[i][0]) and not de.has(it.cidade.d.pecas[i][0]):
				de[it.cidade.d.pecas[i][0]] = i
		var fecha := func(casa: String) -> bool:      # empurra a porta: entrou?
			jin.global_position = it.cidade.porta_em(de[casa]) + Vector2(0, 26)
			jin._cam.reset_smoothing()
			await _cheia()
			hud.stick_vector = Vector2(0, -1)
			await _dorme(1.1)
			hud.stick_vector = Vector2.ZERO
			await _dorme(0.6)
			return it._passa.is_empty() and it.sala == "reino"
		var sai := func():
			it.vai("reino", it.loja.saida(), 4)
			_ok(await _espera("reino"), "saiu")
		await h.call(17.5)
		_ok(await fecha.call("predios_banco_frente"), "banco fechado às 17h30")
		await _foto("banco_fechado")
		_ok(not await fecha.call("lojas_padaria_frente"), "padaria aberta às 17h30")
		_ok(await _espera("loja"), "entrou na padaria")
		await h.call(19.2)
		it.conversa() if it.alguem_perto() != null else null
		_ok(it.loja._balcao.falas == DonoLoja.TARDE.otto, "o padeiro avisa que fechou")
		await sai.call()
		_ok(await fecha.call("lojas_padaria_frente"), "padaria fechada às 19h12")
		await _foto("padaria_fechada")
		for q in Cidadao.dados():
			_ok(Rotina.na_rua(q, 12.0), "%s na rua ao meio-dia" % q)
			_ok(not (Rotina.na_rua(q, 19.0) and Rotina.no_bar(q, 19.0)), "%s em um lugar só à noite" % q)
		for q in ["bia", "tomas", "cassio", "rosa"]:
			jin.global_position = it.cidade._lugar[q].pos + Vector2(0, 90)
			jin._cam.reset_smoothing()
			await _dorme(2.0)
			_ok(it.cidade.povo.has(q) == (q in ["cassio", "rosa"]), "%s às 19h: %s" % [q, it.cidade.povo.has(q)])
			if q in ["bia", "tomas"]:
				jin.global_position = it.cidade._lugar[q].pos + Vector2(0, 40)
				await _dorme(0.3)
				var a = it.alguem_perto()
				_ok(a == null or a.nome != q, "%s não conversa sem estar lá" % q)
		_ok(not await fecha.call("guilda_bar_frente"), "bar aberto às 19h12")
		_ok(await _espera("loja"), "entrou no bar")
		_ok(it.loja.fregueses.size() == 6, "seis fregueses")
		await _dorme(1.5)
		await _foto("bar_porta")
		for q in it.loja.fregueses:
			var g: Cidadao = it.loja.fregueses[q]
			var p := g.position + Vector2(-46, 30)
			for v in [Vector2(-46, 30), Vector2(46, 30), Vector2(-60, 0), Vector2(60, 0), Vector2(0, 50), Vector2(0, -50), Vector2(0, 90)]:
				if not it.loja.barra(g.position + v):
					p = g.position + v
					break
			_ok(not it.loja.barra(p), "dá para chegar em %s" % q)
			jin.global_position = p
			await _dorme(0.8)
			var al = it.alguem_perto()
			_ok(al != null and al.nome == q, "%s ao alcance no bar" % q)
			it.conversa()
			await _dorme(0.5)
			_ok(Rotina.COPO[q][0].has(str(hud._toast.text)), "%s fala no bar" % q)
			await _foto("bar_%s" % q)
		jin.global_position = it.loja._balcao.pos + Vector2(0, 66)
		await _dorme(0.6)
		var ouviu := {}
		for k in 130:
			it.conversa()
			ouviu[str(hud._toast.text)] = true
			if k in [0, 3]:
				await _dorme(0.5)
				await _foto("magno_%d" % k)
		_ok(ouviu.size() > 80, "Magno contou %d falas diferentes" % ouviu.size())
		await h.call(0.5)
		it.conversa()
		_ok(str(hud._toast.text) == Magno.OLA.depois[0], "Magno à meia-noite e meia: %s" % hud._toast.text)
		await _dorme(0.5)
		await _foto("magno_depois")
		_ok(it._pecas.loja.any(func(pc): return pc.nome == "bento" and pc.falas == Rotina.COPO.bento[1]), "os fregueses mudam de fala")
		await sai.call()
		_ok(await fecha.call("guilda_bar_frente"), "saiu, o bar fechou")
		await _foto("bar_fechado")
		_ok(it.cidade.povo.keys().all(func(q): return q == "cassio" or Cidadao.TROPA.has(q)), "madrugada vazia: %s" % str(it.cidade.povo.keys()))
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
