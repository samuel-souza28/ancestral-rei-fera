extends Node
# --riotest=pasta: o Jin anda de verdade pela trilha, atravessa a passagem rasa, sobe a elevação e tenta furar os barrancos.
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


func _empurra(de: Vector2, v: Vector2, s := 2.0) -> Vector2:
	jin.global_position = de
	m.mountains.level = 0
	m.mountains.level_update()
	await get_tree().process_frame
	var t := 0.0
	while t < s:
		hud.stick_vector = v
		await get_tree().process_frame
		t += get_process_delta_time()
	hud.stick_vector = Vector2.ZERO
	return jin.global_position


func _corre() -> void:
	await get_tree().create_timer(4.0).timeout
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	m.solar.set_mode("day")
	m.monsters.list.clear()
	m.monsters.spawn_t = 9999.0
	jin.global_position = Vector2(1500, 1150)
	m.jupiter.position = Vector2(1700, 1150)
	await get_tree().create_timer(2.0).timeout
	await _foto("01_nasce")
	_ok(await _vai(Vector2(1486, 1385)), "trilha até a margem")
	await _foto("02_margem")
	_ok(await _vai(Vector2(1512, 1470)), "entra na passagem rasa")
	_ok(m.river.foot_zone(jin.global_position.x, jin.global_position.y) == 3, "pé na água")
	hud.stick_vector = Vector2(0.4, 1)
	await get_tree().create_timer(0.3).timeout
	await _foto("03_na_agua")
	_ok(await _vai(Vector2(1556, 1580)), "sai do outro lado")
	_ok(await _vai(Vector2(1580, 1660)), "segue a trilha ao sul")
	await _foto("04_outro_lado")
	for e in [[Vector2(1250, 1230), Vector2(0, 1), "barranco norte a oeste"], [Vector2(1330, 1300), Vector2(0, 1), "barranco norte perto da passagem"], [Vector2(1660, 1140), Vector2(1, 1), "barranco norte a leste"], [Vector2(1900, 1160), Vector2(0, -1), "margem sul a leste"], [Vector2(1330, 1650), Vector2(0, -1), "margem sul a oeste"]]:
		var q: Vector2 = await _empurra(e[0], e[1].normalized())
		var z: int = m.river.zone_at(q.x, q.y)
		_ok(z >= 4 and z <= 7, "%s segura o Jin (%s, zona %d)" % [e[2], q.round(), z])
		if e[2].ends_with("oeste") or e[2].ends_with("leste"):
			await get_tree().create_timer(1.0).timeout
			await _foto("05_" + e[2].replace(" ", "_"))
	var n := 2
	for f in [[Vector2(2888, 790), Vector2(2900, 940), Vector2(2925, 1095)], [Vector2(5165, 1772), Vector2(5300, 1700), Vector2(5440, 1630)], [Vector2(6220, 1930), Vector2(6310, 2050), Vector2(6400, 2170)]]:
		jin.global_position = f[0]
		await get_tree().create_timer(1.5).timeout
		_ok(await _vai(f[1]), "passagem %d: meio" % n)
		_ok(m.river.foot_zone(jin.global_position.x, jin.global_position.y) == 3, "passagem %d: pé na água" % n)
		await _foto("12_passagem_%d" % n)
		_ok(await _vai(f[2]), "passagem %d: atravessou" % n)
		_ok(await _vai(f[0], 14.0), "passagem %d: voltou" % n)
		n += 1
	for e in [[Vector2(3440, 740), Vector2(0, 1), "barranco B"], [Vector2(4700, 1030), Vector2(0, 1), "barranco C"], [Vector2(6960, 1200), Vector2(1, .4), "lagoa oeste"], [Vector2(3850, 1330), Vector2(-.3, 1), "barranco B2"], [Vector2(7780, 1000), Vector2(-1, 0), "lagoa leste"]]:
		var q: Vector2 = await _empurra(e[0], e[1].normalized(), 3.0)
		var z: int = m.river.zone_at(q.x, q.y)
		_ok(z >= 4 and z <= 7, "%s segura o Jin (%s, zona %d)" % [e[2], q.round(), z])
	jin.global_position = Vector2(7800, 640)
	await get_tree().create_timer(1.5).timeout
	_ok(await _vai(Vector2(7775, 640)), "prainha da lagoa: entra no raso")
	await _foto("13_prainha")
	hud.stick_vector = Vector2(-1, 0)
	await get_tree().create_timer(4.0).timeout
	hud.stick_vector = Vector2.ZERO
	_ok(jin.global_position.x > 7600, "o fundo da lagoa segura (%s)" % jin.global_position.round())
	jin.global_position = Vector2(5800, 2720)
	await get_tree().create_timer(1.5).timeout
	await _foto("14_arvore_gigante")
	jin.global_position = Vector2(1486, 1040)
	m.mountains.level = 0
	_ok(await _vai(Vector2(1484, 935)), "sobe a rampa")
	await _foto("06_rampa")
	_ok(await _vai(Vector2(1470, 850)), "chega no alto")
	_ok(m.mountains.level == 1, "nível 1")
	_ok(await _vai(Vector2(1290, 830)), "anda no alto")
	await get_tree().create_timer(0.6).timeout
	await _foto("07_alto")
	for v in [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]:
		jin.global_position = Vector2(1330, 830)
		m.mountains.level = 1
		var t := 0.0
		while t < 3.0:
			hud.stick_vector = v
			await get_tree().process_frame
			t += get_process_delta_time()
		hud.stick_vector = Vector2.ZERO
		_ok(m.mountains.code(jin.global_position.x, jin.global_position.y) == 1, "não cai do alto indo para %s (%s)" % [v, jin.global_position.round()])
	jin.global_position = Vector2(1470, 850)
	_ok(await _vai(Vector2(1482, 885)) and await _vai(Vector2(1488, 1050)), "desce a rampa")
	_ok(m.mountains.level == 0, "de volta ao nível 0")
	for e in [[Vector2(1250, 1010), Vector2(0, -1)], [Vector2(1300, 620), Vector2(0, 1)], [Vector2(990, 800), Vector2(1, 0)], [Vector2(1640, 790), Vector2(-1, 0)]]:
		var q: Vector2 = await _empurra(e[0], e[1], 2.5)
		_ok(m.mountains.level == 0 and m.mountains.code(q.x, q.y) == 0, "do chão não atravessa a elevação %s (%s)" % [e[1], q.round()])
	jin.global_position = Vector2(1250, 1000)
	await get_tree().create_timer(1.2).timeout
	await _foto("08_pe_do_barranco")
	jin.global_position = Vector2(1300, 640)
	await get_tree().create_timer(1.2).timeout
	await _foto("09_atras")
	for x in [420, 2200]:
		jin.global_position = Vector2(x, 1080 if x < 1000 else 760)
		await get_tree().create_timer(2.0).timeout
		await _foto("10_emenda_%d" % x)
	for md in ["sunset", "night"]:
		m.solar.set_mode(md)
		jin.global_position = Vector2(1500, 1420)
		await get_tree().create_timer(2.5).timeout
		await _foto("11_" + md)
	print("erros: ", erros)
	get_tree().quit()
