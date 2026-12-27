extends Node
# --torretest=pasta: vai do Bosque ao pico pela porta branca andando de verdade, sobe as duas escadas, abre a porta
# dupla, vai ao mirante, fotografa de dia e de noite e volta. Confere posição, nível e tempo dos quadros.
var out := ""
var m: Node
var jin: Node2D
var hud: Node
var erros := 0
var tempos: Array[float] = []
var _ult := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	if FileAccess.file_exists(Torre.FOLHA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Torre.FOLHA))
	_corre()


func _process(_dt: float) -> void:
	var u := Time.get_ticks_usec()
	tempos.append((u - _ult) / 1000.0)
	_ult = u


func _foto(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(out + "/" + n + ".png")


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ok(c: bool, txt: String) -> void:
	print(("ok   " if c else "ERRO ") + txt)
	if not c:
		erros += 1


func _quadros(n: String) -> void:
	var s := tempos.duplicate()
	s.sort()
	print("quadro %s: mediana %.1f ms, 95%% %.1f ms, pior %.1f ms" % [n, s[s.size() / 2], s[int(s.size() * 0.95)], s[-1]])


# anda até o ponto (na região), corrigindo o rumo
func _vai(q: Vector2, lim := 12.0, folga := 14.0) -> bool:
	var a := q + Torre.ORIGEM if q.x < 5000 else q
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < lim:
		var d: Vector2 = a - jin.global_position
		if d.length() < folga:
			break
		hud.stick_vector = d.normalized()
		await get_tree().process_frame
	hud.stick_vector = Vector2.ZERO
	return (a - jin.global_position).length() < folga + 6.0


func _corre() -> void:
	await _espera(2.5)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	var to: Torre = m.torre
	to._vista = {}
	m.solar.set_mode("day")
	jin.global_position = Torre.PORTAL_BOSQUE + Vector2(-260, 90)
	m.mountains.level_update()
	await _espera(3.0)
	_ok(m.mountains.level == 2, "recanto no nível 2 (%d)" % m.mountains.level)
	await _foto("01_recanto")
	tempos.clear()
	await _vai(Torre.PORTAL_BOSQUE + Vector2(-20, 80), 6.0)
	_quadros("Bosque")
	await _vai(Torre.PORTAL_BOSQUE + Vector2(0, 72), 3.0)
	await _vai(Torre.PORTAL_BOSQUE, 3.0, 8.0)
	_escolhe("pico")
	await _espera(0.45)
	await _foto("02_carga_a")
	await _espera(0.3)
	await _foto("02_colina_carga")
	await _espera(2.2)
	_ok(to.ativo, "passou para o pico")
	for i in 7:
		await _foto("03_chegada_%d" % i)
		await _espera(1.35)
	await _espera(3.0)
	_ok(not jin.special and to._cine < 0.0, "chegada terminou e o Jin anda")
	_ok(m.mountains.level == 1, "nível 1 na chegada (é %d)" % m.mountains.level)
	await _foto("04_jardim")
	for z in 4:
		await _espera(0.5)
		await _foto("04_luz_%d" % z)
	tempos.clear()
	await _vai(Vector2(1840, 3305))
	await _vai(Vector2(2010, 3290))
	_ok(await _vai(Vector2(2150, 3068)), "pé da escada 1")
	await _vai(Vector2(2324, 2800), 8.0)
	_ok(m.mountains.level == 2, "subiu para o patamar 2 (nível %d, %s)" % [m.mountains.level, jin.global_position - Torre.ORIGEM])
	await _foto("05_patamar2")
	_ok(await _vai(Vector2(2660, 2652)), "pé da escada 2")
	await _vai(Vector2(2808, 2412), 8.0)
	_ok(m.mountains.level == 3, "subiu para o adro (nível %d)" % m.mountains.level)
	await _espera(0.6)
	await _foto("06_adro")
	_ok(await _vai(Vector2(2560, 2130)), "diante da Torre")
	await _espera(0.4)
	await _foto("07_porta_abrindo")
	await _vai(Vector2(2560, 1915), 3.0)
	await _espera(1.6)
	var q: Vector2 = jin.global_position - Torre.ORIGEM
	_ok(q.y < 1935 and q.y > 1870, "parou na soleira (%s)" % q)
	await _foto("08_porta_aberta")
	await _vai(Vector2(2560, 2130))
	await _espera(1.4)
	_ok(to._k_dupla < 0.05, "porta dupla fechou")
	await _vai(Vector2(1900, 2140), 9.0)
	await _vai(Vector2(1300, 1790), 9.0)
	await _vai(Vector2(1120, 1720), 6.0)
	await _espera(3.0)
	var sb: SkillBar = hud.skills
	sb.feral.feral = true
	sb._era_feral = true
	await get_tree().create_timer(1.0).timeout
	print("arco no mirante: ", "ERRO visível" if sb.visible else "escondido, certo")
	await _foto("09_mirante")
	print("mirante ", jin.global_position - Torre.ORIGEM)
	_quadros("pico")
	hud.visible = false
	for z in 4:
		await _espera(0.35)
		await _foto("09_reino_%d" % z)
	hud.visible = true
	for md in ["sunset", "night"]:
		m.solar.set_mode(md)
		await _espera(4.0)
		await _foto("10_mirante_" + md)
	jin.global_position = Torre.ORIGEM + Vector2(2560, 2200)
	await _espera(2.5)
	await _foto("11_torre_noite")
	await _vai(Vector2(2560, 2130))
	await _espera(1.5)
	await _foto("11b_torre_noite_porta")
	jin.cam_extra = Vector2.ZERO
	to.set_process(false)
	to._cine = 0.5
	await _espera(0.6)
	print("estrelas ", m.solar.state.get("starVisibility"), " ", to._estrelas.visible, " ", to._estrelas.position)
	await _foto("11c_cupula_noite")
	to._cine = Torre.CINE
	await _espera(0.5)
	jin.global_position = Torre.ORIGEM + Torre.PORTAL_PICO + Vector2(60, 90)
	m.mountains.level_update()
	await _espera(2.5)
	await _foto("12_jardim_noite")
	var n := 0
	jin.global_position = Torre.ORIGEM + Torre.PORTAL_PICO + Vector2(0, 175)
	m.mountains.level_update()
	m.solar.set_mode("night")
	await _espera(5.0)
	await _foto("16_portal_noite")
	for md in ["night", "day"]:
		m.solar.set_mode(md)
		for q2 in [Vector2(1330, 3130), Vector2(870, 2520), Vector2(3480, 3080)]:
			jin.global_position = Torre.ORIGEM + q2
			m.mountains.level_update()
			await _espera(2.0)
			await _foto("15_nevoa_%d" % n)
			n += 1
	# bordas: não cai do pico
	for c in [[Vector2(1840, 3310), Vector2(0, 1)], [Vector2(3200, 3150), Vector2(1, 0)], [Vector2(1120, 1720), Vector2(-1, -1)], [Vector2(3100, 2020), Vector2(0, -1)]]:
		jin.global_position = Torre.ORIGEM + c[0]
		m.mountains.level_update()
		hud.stick_vector = c[1].normalized()
		await _espera(3.5)
		hud.stick_vector = Vector2.ZERO
		var cd: int = m.mountains.code(jin.global_position.x, jin.global_position.y)
		_ok(cd >= 1 and cd <= 9, "ficou no pico pela borda %s: %s" % [c[1], jin.global_position - Torre.ORIGEM])
	jin.global_position = Torre.ORIGEM + Torre.PORTAL_PICO + Vector2(0, 90)
	m.mountains.level_update()
	await _espera(1.2)
	await _vai(Torre.PORTAL_PICO, 3.0, 8.0)
	_escolhe("bosque")
	await _espera(7.5)
	_ok(not to.ativo and jin.global_position.distance_to(Torre.PORTAL_BOSQUE) < 80.0, "voltou para o recanto (%s)" % jin.global_position)
	_ok(not jin.special, "Jin livre no Bosque")
	await _foto("13_volta")
	_ok(await _vai(Torre.PORTAL_BOSQUE + Vector2(0, 72), 4.0), "saiu do círculo pela frente")
	_ok(await _vai(Torre.PORTAL_BOSQUE + Vector2(-260, 90), 6.0), "seguiu pelo patamar")
	_ok(m.mountains.level == 2, "nível depois da volta (%d)" % m.mountains.level)
	hud.top.open_map()
	await _espera(0.6)
	await _foto("14_mapa")
	print("erros: ", erros)
	get_tree().quit()


func _escolhe(id: String) -> void:             # a roda de destinos do portal
	for i in 60:
		await _espera(0.1)
		if m.torre._escolha:
			await _espera(0.4)
			m.torre._escolha.escolhe(id)
			return
