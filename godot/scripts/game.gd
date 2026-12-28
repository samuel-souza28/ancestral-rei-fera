# Raiz do jogo: o mundo é desenhado numa SubViewport com a resolução da v508 e esticado na tela;
# a interface (HUD) fica por cima, na resolução do aparelho.
# Na v508 o canvas usa dpr = min(1,4; devicePixelRatio) no celular (qualityDpr), ou seja, cerca de
# metade dos pixels da tela num celular Full HD. Desenhar na resolução cheia (2340 x 1080) custava
# 4 vezes mais e derrubava o FPS.
extends Node

enum { LEVE, NORMAL, NITIDA }
const NAMES := ["Leve", "Normal", "Nítida"]

var world_vp: SubViewport
var view: TextureRect
var main: Node2D
var quality := NORMAL
# qualidade automática da v508 (updateAdaptiveQuality): se o quadro passa de 36 ms por 3 checagens
# (de 1 em 1 s), baixa o teto de pixels; se fica abaixo de 21 ms por bastante tempo, sobe de volta
const ADAPT_LEVELS := [0.0, 1.2, 1.0, 0.85, 0.72]
var adapt_lv := 0
var adaptive_low := false
var _adapt_fast := 0
var _adapt_drops := 0
var _slow_checks := 0
var _samples: Array[float] = []
var _check_t := 0.0
var _testing := not OS.has_feature("mobile") and not OS.get_cmdline_user_args().is_empty()   # testes no computador: sem ajuste
var _menutest := ""                  # --menutest=pasta: fotos das telas do menu
var settings := GameSettings.new()
var menus: Menus
var audio: GameAudio
var _loading := false
var _mapa_quente := false
var _load_t := 0.0
var _save_t := 0.0
var _playing := false


func _ready() -> void:
	view = TextureRect.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	world_vp = SubViewport.new()
	world_vp.name = "World"
	world_vp.disable_3d = true
	world_vp.size_2d_override_stretch = true
	world_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_vp.gui_disable_input = true
	add_child(world_vp)
	view.texture = world_vp.get_texture()
	get_tree().root.size_changed.connect(_resize)
	for x in OS.get_cmdline_user_args():
		if x == "--precarga":
			_faz_precarga()
			return
		if x.begins_with("--menutest="):
			_menutest = x.substr(11)
	settings.load_file()
	if _testing and _menutest == "":
		_resize()
		_load_main()
		_playing = true
		return
	_apply_fullscreen()
	_resize()
	audio = GameAudio.new()
	audio.name = "Audio"
	add_child(audio)
	audio.set_sfx(settings.sfx / 100.0)
	audio.set_music(settings.music / 100.0)
	menus = Menus.new()
	menus.name = "Menus"
	menus.settings = settings
	menus.has_save = GameSettings.has_save()
	add_child(menus)
	menus.start_requested.connect(_on_start)
	menus.back_to_menu_requested.connect(_on_back_to_menu)
	menus.settings_changed.connect(_apply)
	menus.gear_hidden = func():
		var h := _hud()
		if h == null:
			return false
		var top = h.get("top")
		var inv = h.get("inv")
		var talk = h.get("talk")
		if main and (main.missoes and main.missoes.ui != null or main.torre and main.torre._escolha != null):
			return true
		return (top != null and top.map_open()) or (inv != null and inv.is_open()) or (talk != null and talk.news_open())
	_boot()


const ABRINDO := "Abrindo o Bosque de Âmbar…"
const PRECARGA := "res://data/precarga.json"   # refeita com --precarga (ver abaixo) quando entrarem imagens novas no Bosque
# abertura (#splash) enquanto o mundo é montado; depois o menu inicial com o mundo parado por trás
func _boot() -> void:
	menus.set_splash(0.04, ABRINDO)
	for i in 3:
		await get_tree().process_frame
	audio.start_menu()             # a música da abertura começa junto com o logo
	# as imagens entram em segundo plano, poucas de cada vez, com a folha girando
	var fila: Array = []
	if FileAccess.file_exists(PRECARGA):
		fila = JSON.parse_string(FileAccess.get_file_as_string(PRECARGA))
	var guarda: Array = []         # seguradas até o mundo ficar pronto
	var indo: Array = []
	var total := maxi(1, fila.size())
	while not fila.is_empty() or not indo.is_empty():
		while indo.size() < 6 and not fila.is_empty():
			var c: String = fila.pop_front()
			if ResourceLoader.exists(c) and ResourceLoader.load_threaded_request(c) == OK:
				indo.append(c)
		for c in indo.duplicate():
			if ResourceLoader.load_threaded_get_status(c) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				guarda.append(ResourceLoader.load_threaded_get(c))
				indo.erase(c)
		menus.set_splash(0.04 + 0.56 * float(guarda.size()) / total, ABRINDO)
		await get_tree().process_frame
	main = load("res://main.tscn").instantiate()
	main.set("game", self)
	main.etapas = true
	main.visible = false
	main.process_mode = Node.PROCESS_MODE_DISABLED
	world_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	world_vp.add_child(main)
	while not main.montado:
		menus.set_splash(0.60 + 0.35 * minf(1.0, float(main.parte) / main.PARTES), ABRINDO)
		await get_tree().process_frame
	main.visible = true
	guarda.clear()
	audio.main = main
	menus._vivo.solar = main.solar
	_apply_all()
	menus.set_splash(0.97, ABRINDO)
	await get_tree().process_frame
	_world_on(false)
	menus.set_splash(1.0, ABRINDO)
	await get_tree().create_timer(0.35).timeout
	menus.show_title()
	menus.hide_splash()
	if _menutest != "":
		_run_menutest()


func _load_main() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("game", self)
	world_vp.add_child(main)


func _aquece_mapa() -> void:
	var h := _hud()
	if h == null:
		return
	for ht in h.find_children("*", "HudTop", true, false):
		var mu = ht.get("_mundo")
		if mu == null:
			continue
		var era: bool = h.visible
		h.visible = true                          # embaixo da tela de carregamento (camada 50); ninguém vê
		await mu.aquecer()
		if _loading:
			h.visible = era
		return


func _hud() -> CanvasLayer:
	return main.get("hud_node") if main else null


func _player() -> Node2D:
	return main.get_node_or_null("YSort/Jin") if main else null


var _paradas: Array = []


func _world_on(on: bool) -> void:
	main.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	world_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	view.visible = on
	# as telas internas do Bosque (sombras, névoa, luzes, medalhão) também param; antes seguiam desenhando por trás do menu
	if on:
		for v in _paradas:
			if is_instance_valid(v):
				v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_paradas.clear()
	else:
		for r in [main, _hud()]:
			if r:
				for v in r.find_children("*", "SubViewport", true, false):
					if v.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
						v.render_target_update_mode = SubViewport.UPDATE_DISABLED
						_paradas.append(v)
	var h := _hud()
	if h:
		h.visible = on and _playing


# Carregamento por etapas: cada uma aparece na tela ANTES de rodar (se o aparelho parar numa delas, o nome fica à vista) e fica
# anotada em user://carga.txt. Se o carregamento anterior não chegou ao fim, o jogo abre no começo do Bosque, um lugar seguro.
const CARGA := "user://carga.txt"
var _etapa_txt := ""
var _iniciando := false


func _etapa(t: String) -> void:
	_etapa_txt = t
	var f := FileAccess.open(CARGA, FileAccess.WRITE)
	if f:
		f.store_string(t)
		f.close()
	menus.set_loading(0.0, "Preparando o mundo · " + t)
	for i in 2:
		await get_tree().process_frame


func _on_start(fresh: bool) -> void:
	if _iniciando or _loading:
		return
	_iniciando = true
	if fresh and main and main.missoes:
		main.missoes.zera()
	var parou := FileAccess.get_file_as_string(CARGA).strip_edges() if FileAccess.file_exists(CARGA) else ""
	await _etapa("jogo salvo")
	var p := _player()
	if p and not fresh and parou != "":
		p.position = Vector2(1500, 1150)
	elif p and not fresh:
		var d := GameSettings.load_game()   # restoreGameState
		if d.has("x") and d.has("y"):
			p.position = Vector2(float(d.x), float(d.y))
			# jogo salvo antes dos paredões da 0.9.19 num lugar que virou montanha: volta ao começo do Bosque
			if int(d.get("mapa", 0)) < 20 and main.mountains and main.mountains.code(p.position.x, p.position.y) != 0:
				p.position = Vector2(1500, 1150)
			# 0.9.28: barrancos do rio e a elevação perto do começo
			elif int(d.get("mapa", 0)) < 22 and main.mountains:
				var mt = main.mountains.mtn_at(p.position.x, p.position.y)
				if main.river.feet_blocked(p.position.x, p.position.y) or (mt != null and mt.name == "outeiro" and main.mountains.code(p.position.x, p.position.y) != 0):
					p.position = Vector2(1500, 1150)
			if d.has("dir"):
				p.set("dir", int(d.dir))
	# as luzes e águas, uma por quadro, antes de ligar o mundo
	var sh := Prewarm.TODOS
	for i in sh.size():
		if i % 4 == 0:
			await _etapa("luzes %d de %d" % [i + 1, sh.size()])
		var c := ColorRect.new()
		c.size = Vector2(1, 1)
		c.color = Color(1, 1, 1, 0.01)
		var mt := ShaderMaterial.new()
		mt.shader = load("res://scripts/%s.gdshader" % sh[i])
		c.material = mt
		world_vp.add_child(c)
		world_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await get_tree().process_frame
		c.queue_free()
	await _etapa("região")
	if main.torre:
		main.torre.sincroniza()
	_playing = false
	await _etapa("ligando")
	_world_on(true)
	_apply("debug")
	_loading = true
	_iniciando = false
	_load_t = 0.0
	_load_real = Time.get_ticks_msec()
	_parou = parou


var _parou := ""
var _load_real := 0


func _on_back_to_menu() -> void:
	_save_game()
	_playing = false
	_world_on(false)
	if audio:
		audio.on_back_to_menu()
	menus.has_save = true
	menus.show_title()


func _save_game() -> void:
	var p := _player()
	if p and _playing:
		GameSettings.save_game(p.position.x, p.position.y, int(p.get("dir")))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_save_game()


# ---------- configurações (engrenagem / Opções) ----------
func _apply_all() -> void:
	for k in ["time_mode", "zoom", "water_anim", "tree_anim", "plant_anim", "connection", "debug", "q_pixels", "light", "q_water", "feixe"]:
		_apply(k)


func _apply(key: String) -> void:
	if main == null:
		if key == "fullscreen":
			_apply_fullscreen()
		return
	match key:
		"time_mode":
			if main.solar:
				main.solar.set_mode(settings.time_mode)
		"zoom":
			main.set_zoom(settings.zoom)
		"fullscreen":
			_apply_fullscreen()
		"water_anim":
			main.set_water_anim(settings.water_anim)
		"tree_anim":
			main.set_tree_anim(settings.tree_anim)
		"plant_anim":
			main.set_plant_anim(settings.plant_anim)
		"connection":
			if main.weather:
				main.weather.set_connection(settings.connection)
		"weather":
			if main.weather:
				main.weather.set_override(settings.weather)
		"debug":
			var h := _hud()
			if h:
				h.set_debug(settings.debug)
		"q_pixels":
			_samples.clear()
			_resize()
		"light":
			main.set_light(settings.light)
		"feixe":
			if main.feral:
				main.feral.beam_sel = settings.feixe
		"sfx":
			if audio:
				audio.set_sfx(settings.sfx / 100.0)
		"music":
			if audio:
				audio.set_music(settings.music / 100.0)
		"q_water", "q_motion", "q_trees":
			main.set_quality_prefs(settings.q_trees, settings.q_motion, settings.q_water)


func _apply_fullscreen() -> void:
	if _testing:
		return
	var m := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if OS.has_feature("mobile"):
		m = DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_MAXIMIZED
	if DisplayServer.window_get_mode() != m:
		DisplayServer.window_set_mode(m)


func device_pixel_ratio() -> float:
	var dpi := DisplayServer.screen_get_dpi()
	if OS.has_feature("mobile") and dpi > 0:
		return maxf(1.0, dpi / 160.0)
	return maxf(1.0, DisplayServer.screen_get_scale())


func render_scale() -> float:
	var native := Vector2(DisplayServer.window_get_size())
	var logical := get_tree().root.get_visible_rect().size
	var px := settings.q_pixels
	if px != "auto":
		var capx: float = {"minima": 0.5, "baixa": 1.0, "media": 1.5, "alta": 2.0}.get(px, 1.4)
		return clampf(minf(capx, device_pixel_ratio()) / device_pixel_ratio(), 0.2, 1.0)
	match quality:
		NITIDA:
			return 1.0
		LEVE:
			return clampf(logical.y / maxf(1.0, native.y), 0.2, 1.0)
		_:
			var cap := 1.4 if OS.has_feature("mobile") else 2.0
			var lv: float = ADAPT_LEVELS[adapt_lv]
			if lv > 0.0:
				cap = minf(cap, lv)
			return clampf(minf(cap, device_pixel_ratio()) / device_pixel_ratio(), 0.25, 1.0)


func _resize() -> void:
	var native := Vector2(DisplayServer.window_get_size())
	var logical := get_tree().root.get_visible_rect().size
	var r := render_scale()
	world_vp.size = Vector2i(maxi(1, roundi(native.x * r)), maxi(1, roundi(native.y * r)))
	world_vp.size_2d_override = Vector2i(roundi(logical.x), roundi(logical.y))


func set_quality(q: int) -> void:
	quality = q
	_samples.clear()
	_resize()


var _q_ant := 0


func _process(dt: float) -> void:
	if _menutest != "" and menus and (menus.splash.visible or menus.loading.visible):   # engasgos da abertura
		var q := Time.get_ticks_msec()
		if q - _q_ant > 50:
			print("ENGASGO ", q - _q_ant, " ms, em ", q, " parte ", main.parte if main else -1)
		_q_ant = q
	if _loading:
		_load_t += dt
		if _load_t > 0.3 and not _mapa_quente:      # 1.2.5: o mapa-múndi é montado e desenhado escondido sob a tela de carregamento
			_mapa_quente = true
			_aquece_mapa()
		var gp: float = main.ground_progress()
		var real := (Time.get_ticks_msec() - _load_real) / 1000.0
		menus.set_loading(minf(gp, _load_t / 0.8), "" if real < 6.0 else "Preparando o mundo · chão %d%% (%d s)" % [int(gp * 100.0), int(real)])
		if (gp >= 1.0 and _load_t > 0.9) or _load_t > 15.0 or real > 15.0:
			_loading = false
			_playing = true
			if audio:
				audio.on_game_start()
			menus.set_loading(1.0)
			menus.hide_loading()
			if FileAccess.file_exists(CARGA):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(CARGA))
			var h := _hud()
			if h:
				h.visible = true
				if _parou != "":
					h.toast("O último carregamento parou em \"%s\". Você voltou ao começo do Bosque." % _parou)
					_parou = ""
	if _playing and menus:
		_save_t += dt
		if _save_t >= 4.0:   # setInterval(saveGameState, 4000)
			_save_t = 0.0
			_save_game()
	if _testing or not _playing or settings.q_pixels != "auto":
		return
	if dt > 0.0:
		_samples.append(dt)
		if _samples.size() > 60:
			_samples.pop_front()
	_check_t += dt
	if _check_t < 1.0:
		return
	_check_t = 0.0
	if _samples.size() < 8:
		return
	var a := _samples.duplicate()
	a.sort()
	var ms: float = a[a.size() >> 1] * 1000.0
	if ms > 36.0:
		_adapt_fast = 0
		_slow_checks += 2 if ms > 60.0 else 1
		if _slow_checks >= 3:
			_slow_checks = 0
			var changed := false
			if not adaptive_low:
				adaptive_low = true
				_adapt_drops += 1
				changed = true
			if quality == NORMAL and adapt_lv < ADAPT_LEVELS.size() - 1:
				adapt_lv += 1
				changed = true
			if changed:
				_samples.clear()
				_resize()
	elif ms < 21.0:
		_slow_checks = 0
		_adapt_fast += 1
		var wait := mini(120, int(12 * pow(2, maxi(0, _adapt_drops - 1))))
		if _adapt_fast >= wait and (adapt_lv > 0 or adaptive_low):
			_adapt_fast = 0
			if adapt_lv > 0:
				adapt_lv -= 1
			else:
				adaptive_low = false
			_samples.clear()
			_resize()
	else:
		_slow_checks = 0
		_adapt_fast = 0


func quality_name() -> String:
	return NAMES[quality]


# --menutest=pasta: fotos da abertura, do menu, das Opções, dos Créditos, do carregamento e da engrenagem
func _run_menutest() -> void:
	var shot := func(n: String):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_menutest + "/" + n + ".png")
	await get_tree().create_timer(1.0).timeout
	menus.has_save = true
	menus.show_title()
	if OS.get_environment("MENUBENCH") == "1":     # custo de um quadro do menu (com o desenho por software, serve para comparar versões)
		Engine.max_fps = 0
		menus._vivo.fixa = true
		for h in [12.0, 22.0]:
			menus._vivo.hora = h
			for i in 5:
				await get_tree().process_frame
			var ini := Time.get_ticks_usec()
			for i in 40:
				await RenderingServer.frame_post_draw
			print("QUADRO %d h: %.1f ms" % [int(h), (Time.get_ticks_usec() - ini) / 40000.0])
		if OS.get_environment("MENUCAM") == "1":
			var v = menus._vivo
			for c in v.get_children():
				c.visible = false
				for i in 3:
					await get_tree().process_frame
				var i2 := Time.get_ticks_usec()
				for i in 12:
					await RenderingServer.frame_post_draw
				print("QUADRO sem %s: %.1f ms" % [(c.material.shader.resource_path.get_file() + " " + str(v._capim.find(c))) if c.get("material") is ShaderMaterial else str(c), (Time.get_ticks_usec() - i2) / 12000.0])
		get_tree().quit()
		return
	menus._vivo.fixa = true
	for h in [12.0, 17.3, 18.0, 22.0, 6.0]:
		menus._vivo.hora = h
		await get_tree().create_timer(0.4).timeout
		await shot.call("1_titulo_%02d" % int(h))
	if OS.get_environment("MENUFILME") == "1":    # o dia inteiro correndo, 12 quadros por segundo
		menus.set_process(false)
		for i in 180:
			var q := i / 180.0
			menus._t += 1.0 / 12.0
			menus._vivo.hora = 13.0 + q * 0.5 if i < 90 else 17.0 + (q - 0.5) * 8.0
			menus._process(1.0 / 12.0)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [_menutest, i], 0.93)
		get_tree().quit()
		return
	menus._entry_tap(menus._entries[1])
	await get_tree().create_timer(0.4).timeout
	await shot.call("2_novo_jogo")
	menus._open_opts()
	await get_tree().create_timer(0.3).timeout
	await shot.call("3_opcoes")
	menus._opts.visible = false
	menus.show_info("Créditos", Menus.CREDITS)
	await get_tree().create_timer(0.3).timeout
	await shot.call("4_creditos")
	menus._info.visible = false
	menus._select(0)
	menus._dismiss(false)
	await get_tree().create_timer(0.75).timeout
	await shot.call("5_carregando")
	while _loading or _iniciando:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	await shot.call("6_jogo")
	if OS.get_environment("JOGO") != "":          # um teste do mundo rodando dentro do jogo inteiro, com a interface por fora como no celular
		var tj: Node = load("res://scripts/%s.gd" % OS.get_environment("JOGO")).new()
		tj.out = _menutest
		main.add_child(tj)
		return
	menus._toggle_panel()
	await get_tree().create_timer(0.3).timeout
	await shot.call("7_engrenagem")
	settings.time_mode = "day"
	_apply("time_mode")
	menus._close_panel()
	await get_tree().create_timer(3.0).timeout
	await shot.call("8_dia")
	get_tree().quit()


# --precarga: monta o mundo e anota em data/precarga.json tudo o que ele deixou carregado, do maior para o menor
func _faz_precarga() -> void:
	_load_main()
	for i in 3:                    # a interface entra um quadro depois
		await get_tree().process_frame
	var achados: Array = []
	var pastas := ["res://assets", "res://scripts"]
	while not pastas.is_empty():
		var p: String = pastas.pop_back()
		for d in DirAccess.get_directories_at(p):
			pastas.append(p + "/" + d)
		for f in DirAccess.get_files_at(p):
			var c := p + "/" + f
			if f.get_extension() in ["png", "webp", "jpg", "woff2", "ogg", "wav", "mp3", "gdshader"] and ResourceLoader.has_cached(c) and not p.ends_with("/menu"):
				achados.append([FileAccess.get_file_as_bytes(c).size(), c])
	achados.sort_custom(func(a, b): return a[0] > b[0])
	var o := FileAccess.open(PRECARGA, FileAccess.WRITE)
	o.store_string(JSON.stringify(["res://main.tscn"] + achados.map(func(a): return a[1]), " "))
	print("precarga: ", achados.size())
	get_tree().quit()
