extends Node
# --leaotest=pasta: Ressonância do Leão (bônus, aura, rugido que fere e atordoa) e as peças do Cristalizador
var dir := ""
var m: Node
var erros := 0
var jin: Node2D
var L: Loot
var v


func _dorme(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _jogo(s: float) -> void:                      # segundos do jogo (o computador de teste é lento)
	var t0: float = m.monsters.time
	while m.monsters.time < t0 + s:
		await get_tree().process_frame


func _ok(b: bool, s: String) -> void:
	print("ok    " if b else "ERRO  ", s)
	if not b:
		erros += 1


func _foto(n: String, r := 0) -> void:
	await RenderingServer.frame_post_draw
	var i := (get_viewport() if r > 0 else get_tree().root).get_texture().get_image()
	if r > 0:
		var c := Vector2i(get_viewport().get_screen_transform() * jin.get_global_transform_with_canvas().origin) - Vector2i(0, 78)
		i = i.get_region(Rect2i(c - Vector2i(r, r), Vector2i(r, r) * 2))
	i.save_png("%s/%s.png" % [dir, n])


func _bicho(x: float, y: float, t := "slime1") -> Dictionary:
	m.monsters.spawn(t, x, y)
	return m.monsters.list[-1]


func _limpa() -> void:
	for q in m.monsters.list:
		q.gone = true
		if q.has("node") and is_instance_valid(q.node):
			q.node.queue_free()
		for k in ["shadow", "bar", "halo"]:
			if q.has(k) and q[k] is Node and is_instance_valid(q[k]):
				q[k].queue_free()
	m.monsters.list.clear()


func _tot() -> int:
	var x := 0
	for k in m.levels.totals().values():
		x += int(k)
	return x


func _ready() -> void:
	await _dorme(2.0)
	while not m.hud_node.visible:
		await _dorme(0.2)
	jin = m.get_node("YSort/Jin")
	L = m.loot
	v = m.hud_node.vitals
	var noite: bool = OS.get_environment("LUZ") == "night"
	m.solar.set_mode("night" if noite else "day")
	await _dorme(1.0)
	L.reset()
	_limpa()
	var P: Vector2 = jin.global_position
	# peças
	for k in Loot.DO_CRISTALIZADOR:
		L.equip(L.give(k, "l"))
	_ok(L.eq.anel != null and L.eq.anel2 != null and L.veste("anelforca") and L.veste("anelcristal") and L.eq.nucleo != null, "as cinco peças vestidas (os dois anéis juntos)")
	_ok(is_equal_approx(L.dano("punhos"), 1.2), "Anel da Força: dano físico x%.2f" % L.dano("punhos"))
	_ok(is_equal_approx(L.passo(), 1.15), "Botas: passo x%.2f" % L.passo())
	if noite:
		for _i in 60:
			if L.noite() > 0.98:
				break
			await _dorme(0.5)
	_ok(absf(L.dano("fogo") - (1.25 if noite else 1.0)) < 0.03, "Colar: magia x%.2f" % L.dano("fogo"))
	print("  bônus ", L.bonus())
	m.leao.set_process(true)
	await _dorme(1.5)
	jin.dir = 4
	await _dorme(0.3)
	await _foto("cristal", 130)
	for dd in [5, 6, 0, 2, 3]:
		jin.dir = dd
		await _dorme(0.3)
		await _foto("peca_%d" % dd, 110)
	jin.dir = 4
	# devolve 20%
	var b := _bicho(P.x + 80.0, P.y)
	b.born = 1.0
	b.hp = 500.0
	v.v.hp = v.mx.hp
	var d := 0
	while d == 0:
		d = v.hurt(400.0, b)
	_ok(b.hp < 500.0, "levou %d e devolveu %.1f" % [d, 500.0 - b.hp])
	await _dorme(0.12)
	await _foto("devolve", 130)
	# duplicata
	_ok(not m.duplicata.viva, "vida cheia: sem duplicata")
	v.v.hp = v.mx.hp * 0.5
	v.last_hit = v.clock
	b.x = P.x + 240.0
	b.y = P.y + 40.0
	b.prov = 99.0
	await _dorme(0.35)
	await _foto("dupla_nasce", 170)
	_ok(m.duplicata.viva, "vida em 50%: a duplicata surge")
	b.hp = 500.0
	for i in 60:
		v.v.hp = v.mx.hp * 0.6
		b.prov = 99.0
		await _jogo(0.1)
		if not m.duplicata._tiros.is_empty() and i > 12 and i % 3 == 0:
			await _foto("dupla_%d" % (i / 3), 200)
		if b.hp < 440.0 or b.dead:
			break
	_ok(b.hp < 500.0, "a duplicata tirou %.1f" % (500.0 - b.hp))
	v.v.hp = v.mx.hp * 0.7
	await _jogo(0.3)
	_ok(m.duplicata.viva, "em 70% ela ainda fica")
	for dd in [2, 0, 6]:
		jin.dir = dd
		_limpa()
		v.v.hp = v.mx.hp * 0.6
		await _jogo(1.0)
		await _foto("dupla_segue_%d" % dd, 170)
	v.v.hp = v.mx.hp * 0.76
	await _jogo(0.2)
	_ok(not m.duplicata.viva, "em 75% ela some")
	# ressonância
	var t0 := _tot()
	_ok(not L.ressonancia(), "5 lendárias: sem ressonância")
	for s in Loot.SLOTS:
		if L.eq[s] == null and s != "elmo":
			var k: String = {"luvas": "luvaambar", "ombreira": "ombreiraambar"}.get(s, "")
			L.eq[s] = {"k": k if k != "" else s, "q": "l"}
	_ok(L.lendarias() == 11 and L.ressonancia(), "11 lendárias: ressonância")
	for s in ["armadura", "manto", "varinha", "grimorio"]:      # essas ainda não existem lendárias
		L.eq[s] = null
	Loot.teste_leao = true
	var t1 := _tot()
	print("  atributos ", t0, " -> ", t1, " ", m.levels.totals())
	await _dorme(2.5)
	_ok(L.tema() == 2, "conjunto: 5 de cristal e 2 de âmbar, tudo cor de cristal")
	await _foto("tema_cristal", 130)
	var guarda: Dictionary = L.eq.duplicate()
	for s in ["botas", "nucleo", "anel", "anel2"]:
		L.eq[s] = null
	_ok(L.tema() == 1 or L.tema() == 2, "tema %d" % L.tema())
	L.eq.botas = guarda.botas
	L.eq.amuleto = guarda.amuleto
	Loot.IT.keys()
	m.leao.set_process(true)
	for q in ["anel", "anel2", "nucleo"]:
		L.eq[q] = null
	L.eq.manto = {"k": "luvaambar", "q": "l"}                # só no teste: maioria de âmbar
	_ok(L.tema() == 1, "maioria de âmbar: tudo cor de âmbar")
	for dd in [4, 2]:
		jin.dir = dd
		await _dorme(0.4)
		await _foto("tema_ambar_%d" % dd, 130)
	L.eq = guarda
	jin.dir = 4
	await _dorme(0.4)
	await _foto("aura", 130)
	_limpa()
	for dd in [4, 2, 0, 6, 3]:
		_limpa()
		var bs := [_bicho(P.x + 90.0, P.y + 60.0), _bicho(P.x - 110.0, P.y + 20.0)]
		for q in bs:
			q.born = 1.0
			q.hp = 900.0
		m.leao.cd = 0.0
		jin.global_position = P
		m.feral.feral = false
		while jin.cast != null or jin.cast_cd > 0.0:
			await get_tree().process_frame
		jin.dir = dd
		m.fire.mag_press()
		m.fire.mag_release()
		while m.leao.fase < 0.0:
			await get_tree().process_frame
		var fotos := {"a": 0.2, "b": 0.36, "c": 0.8}
		for k in fotos:
			while m.leao.fase >= 0.0 and m.leao.fase < fotos[k]:
				await get_tree().process_frame
			await _foto("leao_%d%s" % [dd, k], 190)
		_ok(bs.all(func(q): return q.hp < 900.0 and float(q.get("tonto", 0.0)) > 0.0), "direção %d: rugido tirou %.1f e atordoou" % [dd, 900.0 - bs[0].hp])
		await _jogo(0.7)
	await _foto("tela_leao")
	m.leao.cd = 0.0
	m.feral.feral = true
	jin.dir = 4
	await _jogo(1.5)
	m.feral.request = "punhos"
	while m.leao.fase < 0.75:
		await get_tree().process_frame
		if m.leao.fase > 0.0 and jin.skill == null:
			break
	await _foto("leao_feral", 190)
	m.feral.feral = false
	# inventário
	await _dorme(1.5)
	m.hud_node.inv.open_bag()
	m.hud_node.inv._bag_action("tab_go")
	await _dorme(0.5)
	await _foto("inv_ressoa")
	Loot.teste_leao = false
	m.hud_node.inv._atr_action("eq_anel2")
	await _dorme(0.4)
	await _foto("inv_anel")
	m.hud_node.inv.close()
	# sorteio do Cristalizador
	var n := {}
	L.reset()
	var vezes := 0
	while Loot.DO_CRISTALIZADOR.any(func(k): return not L.tem(k)) and vezes < 20:
		vezes += 1
		L.drops.clear()
		L.do_cristalizador(P.x, P.y - 200.0)
		for q in L.drops:
			n[q.k] = n.get(q.k, 0) + 1
			L.add_to_bag(q)
	_ok(vezes <= 5 and n.values().max() == 1, "as cinco peças em %d vitórias, sem repetir" % vezes)
	L.reset()
	print("FIM erros=", erros)
	get_tree().quit()
