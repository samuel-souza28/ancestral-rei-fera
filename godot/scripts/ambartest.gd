extends Node
# --ambartest=pasta: Luvas e Ombreira de Âmbar no Jin, petrificar com os Punhos, defesas, queda do Besouro e bola teleguiada
var dir := ""
var m: Node
var erros := 0
var RARA := "l" if OS.get_environment("RARA") == "" else OS.get_environment("RARA")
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
		if q.has("node") and is_instance_valid(q.node):
			q.node.queue_free()
		for k in ["shadow", "bar", "halo"]:
			if q.has(k) and q[k] is Node and is_instance_valid(q[k]):
				q[k].queue_free()
	m.monsters.list.clear()


func _bola(sel: bool, alvo_atras: Dictionary) -> bool:
	# atira para o leste; o alvo está fora da linha de tiro
	var hp: float = alvo_atras.hp
	m.fire.balls.clear()
	m.fire.casts.clear()
	jin.dir = 2
	m.fire.balls.append({"x": jin.global_position.x + 20.0, "y": jin.global_position.y, "z": 30.0, "vx": 330.0, "vy": 0.0, "life": 1.3, "age": 0.0, "level": 1, "wild": sel, "seed": 1.0, "guia": sel})
	for i in 70:
		await _jogo(0.03)
		if i == 14 and sel:
			await _foto("bola_curva")
		if m.fire.balls.is_empty():
			break
	return alvo_atras.hp < hp or alvo_atras.dead


func _ready() -> void:
	await _dorme(2.0)
	while not m.hud_node.visible:
		await _dorme(0.2)
	jin = m.get_node("YSort/Jin")
	L = m.loot
	v = m.hud_node.vitals
	m.solar.set_mode(OS.get_environment("LUZ") if OS.get_environment("LUZ") != "" else "day")
	L.reset()
	var i1: int = L.give("luvaambar", RARA)
	var d0: Array = m.levels.derived().map(func(x): return x[1])
	L.equip(i1)
	L.equip(L.give("ombreiraambar", RARA))
	var d1: Array = m.levels.derived().map(func(x): return x[1])
	_ok(L.veste("luvaambar") and L.veste("ombreiraambar"), "as duas peças equipadas: %s, %s" % [Loot.item_name(L.eq.luvas), Loot.item_name(L.eq.ombreira)])
	_ok(int(d1[1]) >= int(d0[1]) + 12 and int(d1[3]) >= int(d0[3]) + 12, "defesas %s -> %s" % [str(d0), str(d1)])
	await _dorme(2.0)
	for d in 8:
		jin.dir = d
		await _dorme(0.35)
		await _foto("parado_%d" % d, 95)
	_ok(jin.roupa.pecas().size() == 2, "luvas e ombreira visíveis no Jin")
	for d: int in [2, 4, 6, 7]:
		var a := (d - 2) * PI / 4.0
		var acts := []
		if cos(a) > 0.3: acts.append("ui_right")
		if cos(a) < -0.3: acts.append("ui_left")
		if sin(a) > 0.3: acts.append("ui_down")
		if sin(a) < -0.3: acts.append("ui_up")
		for x in acts: Input.action_press(x)
		await _dorme(0.7)
		await _foto("corre_%d" % d, 95)
		for x in acts: Input.action_release(x)
	m.fire.mag_press()
	m.fire.mag_release()
	await _dorme(0.35)
	await _foto("magia", 95)
	await _dorme(1.2)
	# inventário
	m.hud_node.inv.open_bag()
	m.hud_node.inv._bag_action("tab_go")
	await _dorme(0.6)
	await _foto("inv_equipado")
	m.hud_node.inv._atr_action("eq_luvas")
	await _dorme(0.3)
	await _foto("inv_luvas")
	m.hud_node.inv._atr_action("atab_visual")
	await _dorme(0.4)
	await _foto("inv_visual")
	m.hud_node.inv.close()
	await _dorme(0.3)
	# petrificar: três golpes dos Punhos
	_limpa()
	var P: Vector2 = jin.global_position
	var b := _bicho(P.x + 70.0, P.y)
	b.hp = 9999.0
	b.born = 1.0
	await _dorme(0.2)
	for k in 2:
		m.monsters.damage(b, 1.0, 1, 0, 0, "punhos")
	_ok(float(b.get("pedra", 0.0)) <= 0.0, "dois golpes ainda não petrificam")
	m.monsters.damage(b, 1.0, 1, 0, 0, "garras")
	_ok(float(b.get("pedra", 0.0)) <= 0.0, "outra habilidade não conta")
	m.monsters.damage(b, 1.0, 1, 0, 0, "punhos")
	_ok(float(b.get("pedra", 0.0)) > 2.5, "o terceiro petrifica")
	var x0: float = b.x
	await _jogo(1.0)
	await _foto("pedra")
	_ok(absf(b.x - x0) < 0.1 and b.has("pedra_spr"), "de pedra não anda")
	await _jogo(2.3 if RARA == "e" else 3.3)
	_ok(float(b.pedra) <= 0.0 and not b.has("pedra_spr"), "a pedra quebra depois de 3 s")
	# de verdade: usa a habilidade
	L.unequip("luvas")
	m.monsters.damage(b, 1.0, 1, 0, 0, "punhos")
	_ok(int(b.get("punhos", 0)) == 0, "sem as luvas não conta")
	for i in L.bag.size():
		if L.bag[i] != null and L.bag[i].k == "luvaambar":
			L.equip(i)
			break
	m.feral.feral = true
	jin.dir = 2
	await _jogo(2.0)
	for k in ["punhos", "garras", "rugido", "pisadas"]:
		jin.global_position = P
		b.x = P.x + 70.0
		b.y = P.y
		m.feral.cd[k] = 0.0
		while m.feral.skv_tex(k) == null:
			await get_tree().process_frame
		v.v.mp = v.mx.mp
		v.v.hp = v.mx.hp
		m.feral.request = k
		while jin.skill == null and m.feral.request != "":
			await get_tree().process_frame
		await _jogo(0.42)
		print("  ", k, " skill ", jin.skill)
		await _foto("feral_" + k, 110)
		await _jogo(1.0)
	_ok(int(b.get("punhos", 0)) > 0 or float(b.get("pedra", 0.0)) > 0.0, "a habilidade Punhos conta os golpes (%d)" % int(b.get("punhos", 0)))
	for k in ["punhos", "garras", "pisadas", "rugido"]:
		for dd in [0, 2, 4, 6]:
			jin.dir = dd
			while m.feral.skv_tex(k) == null:
				await get_tree().process_frame
			for i in 6:
				jin.skill = {"k": k, "t": float(Feral.FSK[k].dur) * 0.5, "hit": 99}
				await get_tree().process_frame
			await _foto("feral_%s_%d" % [k, dd], 110)
	jin.skill = null
	m.feral.feral = false
	await _dorme(1.0)
	# bola teleguiada
	for caso in [[false, false], [true, false], [false, true]]:
		_limpa()
		jin.global_position = P
		await _dorme(0.15)
		var al := _bicho(P.x + 150.0, P.y - 190.0)
		al.born = 1.0
		al.hp = 9999.0
		jin.focus_t = 6.0 if caso[1] else 0.0
		m.feral.mark = al if caso[1] else null
		var r: bool = await _bola(caso[0], al)
		_ok(r == (caso[0] or caso[1]), "bola %s%s: %s" % ["Ignis" if caso[0] else "comum", " com Olhar" if caso[1] else "", "acertou" if r else "passou reto"])
	jin.focus_t = 0.0
	# três toques de verdade
	m.fire.balls.clear()
	var guias := []
	var vistos := {}
	for k in 3:
		m.fire.mag_press()
		m.fire.mag_release()
		for i in 12:
			await get_tree().process_frame
			for q in m.fire.balls:
				if not vistos.has(q.seed):
					vistos[q.seed] = q.guia
	for i in 40:
		await get_tree().process_frame
		await _dorme(0.02)
		for q in m.fire.balls:
			if not vistos.has(q.seed):
				vistos[q.seed] = q.guia
	guias = vistos.values()
	_ok(guias == [false, false, true], "três toques: teleguiada só a terceira %s" % str(guias))
	# queda do Besouro
	_limpa()
	L.reset()
	L.drops.clear()
	var bs: Besouro = m.boss
	bs.test_spawn(20.0)
	await _dorme(4.0)
	while bs.m == null or bs.m.st != "chase":
		await _dorme(0.1)
	jin.global_position = Vector2(bs.m.x + 40.0, bs.m.y + 170.0)
	L.equip(L.give("luvaambar", RARA))
	L.equip(L.give("ombreiraambar", RARA))
	bs.m.cd = 9.0
	bs.m.mcd = 9.0
	for k in 3:
		m.monsters.damage(bs.m, 1.0, 1, 0, 0, "punhos")
	_ok(float(bs.m.get("pedra", 0.0)) > 0.0 and float(bs.m.pedra) < 1.9, "o Besouro só trava por pouco tempo (%.1f s)" % float(bs.m.get("pedra", 0.0)))
	await _dorme(0.4)
	await _foto("besouro_pedra")
	await _dorme(1.2)
	L.reset()
	L.drops.clear()
	var om = bs.m
	om.furyDone = 2
	om.st = "chase"
	for i in 400:
		if bs.m == null or bs.m.dead:
			break
		v.v.hp = v.mx.hp
		m.monsters.damage(bs.m, 9999.0, 0, 0, 0, "garras")
		await _dorme(0.05)
	jin.global_position = Vector2(om.x + 20.0, om.y + 420.0)
	var ks := []
	for i in 200:
		v.v.hp = v.mx.hp
		await _dorme(0.1)
		ks = L.drops.map(func(q): return q.k)
		if ks.has("ombreiraambar"):
			break
	_ok(ks.has("luvaambar") and ks.has("ombreiraambar"), "o Besouro deixou %s" % str(ks))
	jin.global_position = Vector2(om.x + 10.0, om.y + 150.0)
	jin._cam.reset_smoothing()
	await _dorme(0.4)
	await _foto("queda")
	print("raridades: ", L.drops.map(func(q): return q.q))
	# sorte do Besouro: na terceira vez sem lendária ela vem
	var n := {"e": 0, "l": 0}
	var pior := 0
	var sem := 0
	for i in 1500:
		L.reset()
		L.do_besouro(0, 0)
		var tem_l := false
		for d in L.drops:
			n[d.q] += 1
			tem_l = tem_l or d.q == "l"
		sem = 0 if tem_l else sem + 1
		if sem > 2:
			print("  ", i, " sem ", sem, " arquivo ", FileAccess.get_file_as_string(Loot.SORTE_FILE), " ", L.drops.map(func(q): return q.q))
		pior = maxi(pior, sem)
	_ok(pior <= 2 and n.e > n.l, "1500 Besouros: %d épicas, %d lendárias, no máximo %d seguidos sem lendária" % [n.e, n.l, pior])
	DirAccess.remove_absolute(Loot.SORTE_FILE)
	# a sorte não apaga a marca do chefe vencido, e arquivo estragado não tira a garantia
	var antes := FileAccess.get_file_as_string(Besouro.SAVE) if FileAccess.file_exists(Besouro.SAVE) else ""
	Besouro.current._set_beaten("teste")
	var fs := FileAccess.open(Loot.SORTE_FILE, FileAccess.WRITE)
	fs.store_string("-1798148965")
	fs.close()
	var pior2 := 0
	sem = 0
	for i in 60:
		L.reset()
		L.do_besouro(0, 0)
		sem = 0 if L.drops.any(func(q): return q.q == "l") else sem + 1
		pior2 = maxi(pior2, sem)
	var jb = JSON.parse_string(FileAccess.get_file_as_string(Besouro.SAVE))
	_ok(jb is Dictionary and jb.get("id") == "teste" and pior2 <= 2, "chefe vencido continua marcado; garantia com arquivo estragado: %d" % pior2)
	DirAccess.remove_absolute(Loot.SORTE_FILE)
	Besouro.current._set_beaten("")
	if antes != "":
		var fb := FileAccess.open(Besouro.SAVE, FileAccess.WRITE)
		fb.store_string(antes)
	L.reset()
	print("FIM erros=", erros)
	get_tree().quit()
