extends "res://scripts/viagemtest.gd"
# --menutest=pasta com JOGO=captest: rede e vara no jogo inteiro, com o dedo. SO=pesca só a pesca.
var ms: Node
var ca: Node
var _dedo_em := false


func _bt() -> Vector2:
	return hud._btn.magic.get_global_rect().get_center()


func _aperta(on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 3
	e.position = get_tree().root.get_screen_transform() * _bt()
	e.pressed = on
	Input.parse_input_event(e)
	_dedo_em = on


func _balao() -> void:
	_aperta(true)
	await get_tree().process_frame
	await get_tree().process_frame
	_aperta(false)


func _pega(esp: String, tira: String) -> bool:
	for tent in 30:
		var n: Array = ca._bichos()
		var P: Vector2 = jin.global_position
		if esp != "grilo":
			var cl: float = ca._relogio(n[0])
			for b in n[0].list:
				if b.species == esp and not b.has("pego") and not b.has("tree") and Vector2(b.homeX, b.homeY).distance_to(P) < 2600.0:
					for a in [Vector2(-70, 24), Vector2(70, 24), Vector2(0, 80), Vector2(0, -60)]:
						var p: Vector2 = Vector2(b.homeX, b.homeY) + a
						if not jin._blocked(p.x, p.y):
							jin.global_position = p
							break
					jin._cam.reset_smoothing()
					break
		for i in 90:
			await get_tree().process_frame
			if not ca._alvo.is_empty() and ca._alvo.esp == esp:
				break
		if ca._alvo.is_empty() or ca._alvo.esp != esp:
			jin.global_position += Vector2(260, 0)
			continue
		_ok(hud.com_quem() == "captura" and hud._nome_btn in ["rede", "talk"], "botão vira a rede (%s, %s)" % [hud.com_quem(), hud._nome_btn])
		await _dorme(0.3)
		if tira != "":
			await _foto(tira + "_a")
		if ca._alvo.is_empty():
			continue
		await _balao()
		if ca.est != "mira":
			continue
		if tira != "":
			await _dorme(0.35)
			await _foto(tira + "_b")
		for i in 200:
			await get_tree().process_frame
			if ca.est != "mira":
				break
			if ca.t - ca._t0 > 0.4 and ca._anel() < 21.0 and ca._anel() > 15.0:
				await _balao()
				break
		if tira != "":
			for k in 4:
				await _foto(tira + "_c%d" % k)
		await _dorme(0.7)
		if tira != "":
			await _foto(tira + "_d")
		await _dorme(2.0)
		return ca.est == "" and ms.colecao.has(esp)
	return false


func _pesca(tira: String) -> bool:
	_aperta(true)
	await _dorme(1.05)
	_ok(ca.est == "forca", "segurando: mede a força")
	if tira != "":
		await _foto(tira + "_a")
	_aperta(false)
	await _dorme(0.25)
	if tira != "":
		await _foto(tira + "_b")
	await _dorme(1.2)
	_ok(ca.est == "espera", "a boia caiu (%s)" % ca.est)
	if tira != "":
		await _foto(tira + "_c")
	while ca.est == "espera" and ca.t < ca._fisga + 0.15:
		await get_tree().process_frame
	if tira != "":
		await _foto(tira + "_d")
	await _balao()
	_ok(ca.est == "luta", "fisgou (%s) %s" % [ca.est, ca._peixe.get("k", "")])
	var n := 0
	while ca.est == "luta" and n < 900:
		n += 1
		var quer: bool = ca._tensao < (0.6 if _dedo_em else 0.35) and ca._puxao <= 0.0
		if quer != _dedo_em:
			_aperta(quer)
		if tira != "" and n == 30:
			await _foto(tira + "_e")
		await get_tree().process_frame
	if _dedo_em:
		_aperta(false)
	print("luta em ", snappedf(n / 15.0, 0.1), " s: ", ca.est, " ", ca._peixe)
	await _dorme(0.5)
	if tira != "":
		await _foto(tira + "_f")
	var ok: bool = ca.est == "mostra" or ca.est == ""
	await _dorme(1.8)
	return ok


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	ca = m.captura
	ms.zera()
	m.solar.set_mode("night" if OS.get_environment("SO") == "noite" else "day")
	m.monsters.list.clear()
	_ok(hud.com_quem() != "captura", "sem ferramenta não aparece nada")
	ms.aceita("bento0")
	ms.aceita("rosa0")
	_ok(ms.tem.has("vara") and ms.tem.has("rede"), "ganhou a rede e a vara")
	if OS.get_environment("SO") != "pesca":
		for e in (["firefly", "grilo"] if OS.get_environment("SO") == "noite" else ["butterfly", "bee", "dragonfly", "grilo"]):
			var r := await _pega(e, "c_" + e)
			_ok(r, "pegou " + e)
			_ok(not jin.special and jin.ferramenta == null, "Jin livre de novo")
	ms.ativas = []
	ms.aceita("bento0")
	ms.feitas = {"bento0": true, "bento1": true, "bento2": true}
	ms.ativas = []
	ms.aceita("bento7")
	if OS.get_environment("SO") == "noite":
		ca.d.bichos.erase("firefly")
	m.insects.list = []
	# pesca: margem em várias direções
	var feitos := {}
	for y in range(500, 4400, 40):
		for x in range(300, 7600, 40):
			if feitos.size() >= 8 or jin._blocked(x, y) or m.river.foot_zone(x, y) <= 3:
				continue
			for k in 8:
				if feitos.has(k):
					continue
				jin.global_position = Vector2(x, y)
				jin.dir = k
				var a = ca._ve_agua()
				if a != null and a.dir == k and a.b - a.a > 90.0:
					feitos[k] = Vector2(x, y)
					break
	print("margens ", feitos)
	for k in feitos:
		jin.global_position = feitos[k]
		jin.dir = k
		m.monsters.list.clear()
		jin._cam.reset_smoothing()
		await _dorme(0.8)
		jin.dir = k
		await _dorme(0.3)
		_ok(hud.com_quem() == "captura" and hud._nome_btn == "vara", "botão vira a vara, vista %d" % k)
		_ok(await _pesca("p%d" % k), "pescou na vista %d" % k)
	_ok(ms.colecao.size() >= 2, "coleção: " + str(ms.colecao))
	ms.abre("diario")
	await _dorme(0.8)
	await _foto("z_diario")
	print("FIM captura erros ", erros)
	get_tree().quit()
