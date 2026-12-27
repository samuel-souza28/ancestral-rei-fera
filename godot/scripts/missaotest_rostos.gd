extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=missaotest_rostos: rostos dos NPCs no diário e na conversa, com 1, 2 e 3 missões, com o dedo.
# Usa missões de teste (só na memória) para Zaira, Otto e Dália, que já têm rosto. SO=noite fotografa de noite.


func _abre_diario() -> void:
	await _toca(hud._dia_btn.get_global_rect().get_center())
	await _dorme(0.9)


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	ms = m.missoes
	ms.zera()
	m.solar.set_mode("night" if OS.get_environment("SO") == "noite" else "day")
	Rotina.teste = 10.0
	m.levels.xp = int(m.levels.need(m.levels.lv) * 0.42)
	var base: Dictionary = ms.d.quem
	ms.d.quem["vito"] = {"nome": "Vito", "onde": "Quartel", "g": "m", "m": base.brena.m.slice(0, 4).duplicate(true)}   # guarda: sem rosto
	for q in ["iris", "brena", "rosa", "bento"]:
		for e in ["indiferente", "pensativo", "alegre", "satisfeito", "insatisfeito"]:
			_ok(ms.rosto(q, e) != null and ms.rosto(q, e).resource_path.ends_with("%s_%s.png" % [q, e]), "%s: %s" % [q, e])
	_ok(ms.rosto("vito", "alegre") == null, "guarda sem rosto: só o ícone")
	jin.global_position = Interior.REINO + Vector2(7480, 8200)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(2.0)
	# oferta com rosto
	ms.abre("oferta", "rosa0")
	await _dorme(2.5)
	await _foto("r1_oferta")
	_ok(ms.ui != null and ms.ui.modo == "oferta", "oferta da Zaira com rosto")
	await _toca_acao("sim")
	_ok(ms.ativa("rosa0") != null, "aceitou com o dedo")
	# uma missão
	await _abre_diario()
	_ok(ms.ui != null and ms.ui.modo == "diario" and ms.diario_aberta == "rosa0", "diário com uma missão aberta")
	await _foto("r2_uma")
	_ok(ms.expressao(ms.ativa("rosa0")) == "indiferente", "sem progresso: indiferente")
	await _toca_acao("fecha")
	# duas
	ms.aceita("bento2")
	ms.pescou("lambari", 10, true)
	ms.pescou("lambari", 10, true)
	_ok(ms.expressao(ms.ativa("bento2")) == "pensativo", "com progresso: pensativo")
	await _abre_diario()
	await _foto("r3_duas")
	await _toca_acao("abre:bento2")
	_ok(ms.diario_aberta == "bento2", "um toque troca a missão aberta")
	await _dorme(0.6)
	await _foto("r4_duas_trocada")
	await _toca_acao("fecha")
	# três, uma pronta e uma sem rosto
	ms.aceita("iris1")
	for q in ["rosa", "caio", "bento", "nico", "tomas"]:
		ms.conversou(q)
	_ok(ms.expressao(ms.ativa("iris1")) == "alegre", "pronta: alegre")
	ms.larga("rosa0")
	await _dorme(0.4)
	ms.aceita("vito0")
	ms.capturou("butterfly", true, false)
	await _abre_diario()
	await _foto("r5_tres")
	await _toca_acao("abre:vito0")
	await _dorme(0.6)
	await _foto("r6_tres_sem_rosto")
	_ok(ms.diario_aberta == "vito0", "missão sem rosto abre com o ícone")
	# largar com o dedo: confirmação e rosto insatisfeito
	await _toca_acao("abre:bento2")
	await _toca_acao("larga:bento2")
	await _toca_acao("larga:bento2")
	_ok(ms.ativa("bento2") == null, "largou com a confirmação")
	_ok(is_instance_valid(ms._zangado), "o rosto insatisfeito apareceu")
	await _dorme(0.4)
	await _foto("r7_largou")
	await _dorme(2.6)
	_ok(not is_instance_valid(ms._zangado), "e sumiu sozinho")
	await _toca_acao("fecha")
	# entrega com rosto satisfeito
	ms.abre("pronta", "iris1")
	await _dorme(2.5)
	await _foto("r8_entrega")
	_ok(ms.feitas.has("iris1"), "entregou")
	await _toca_acao("fecha")
	# o tempo acaba: rosto insatisfeito com o aviso
	ms.feitas["iris0"] = true
	ms.feitas["iris2"] = true
	ms.aceita("iris3")
	ms.ativa("iris3").p.seg = 239.6
	await _dorme(0.9)
	_ok(ms.ativa("iris3") == null and is_instance_valid(ms._zangado), "tempo acabou: rosto insatisfeito")
	await _foto("r9_tempo")
	Rotina.teste = -1.0
	print("FIM rostos erros ", erros)
	get_tree().quit()
