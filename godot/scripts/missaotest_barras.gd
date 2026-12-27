extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=missaotest_barras: as barras novas (shader) no jogo inteiro, com o dedo, gravando um vídeo
# (abrir o Diário, trocar de missão, missão pronta e recompensa com subida de nível). Quadros em pasta/vid/.
var _grava := false
var _q := 0


func _gravador() -> void:
	DirAccess.make_dir_recursive_absolute(out + "/vid")
	while _grava:
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_png(out + "/vid/%04d.png" % _q)
		_q += 1


func _abre_diario() -> void:
	await _toca(hud._dia_btn.get_global_rect().get_center())
	await _dorme(0.2)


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
	jin.global_position = Interior.REINO + Vector2(7480, 8200)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	m.levels.xp = int(m.levels.need(m.levels.lv) * 0.93)
	var lv0: int = m.levels.lv
	ms.aceita("bento2")
	ms.pescou("lambari", 10, true)
	ms.pescou("lambari", 10, true)
	ms.aceita("iris1")
	for q in ["rosa", "caio", "bento", "nico"]:
		ms.conversou(q)
	ms.aceita("brena0")
	await _mata("slime1", 3)
	await _dorme(2.0)
	_grava = true
	_gravador()
	await _dorme(0.4)
	await _abre_diario()                       # enche do zero
	await _dorme(0.25)
	await _foto("b1_enchendo")
	await _dorme(1.6)
	await _foto("b2_cheia")
	_ok(ms.ui != null and ms.ui._barras.has("g_prog") and ms.ui._barras.has("g_xp"), "barras do cartão grande")
	_ok(ms.ui._barras.size() == 4, "quatro barras com três missões (%d)" % ms.ui._barras.size())
	var bp = ms.ui._barras.get("g_prog")
	_ok(bp != null and absf(bp.valor - 0.4) < 0.01, "progresso chegou a 2/5 (%.2f)" % (bp.valor if bp else -1.0))
	await _toca_acao("abre:brena0")            # desliza para o valor da outra
	await _dorme(0.2)
	await _foto("b3_deslizando")
	await _dorme(1.4)
	bp = ms.ui._barras.get("g_prog")
	_ok(bp != null and absf(bp.valor - 0.6) < 0.01, "deslizou para 3/5 (%.2f)" % (bp.valor if bp else -1.0))
	ms.conversou("tomas")                      # a Íris fica pronta
	await _dorme(0.5)
	await _toca_acao("abre:iris1")
	await _dorme(2.2)
	await _foto("b4_pronta")
	bp = ms.ui._barras.get("g_prog")
	_ok(bp != null and bp.pronta > 0.9, "pronta: brilho dourado")
	await _toca_acao("fecha")
	await _dorme(0.6)
	ms.abre("pronta", "iris1")                 # recompensa: a parte listrada vira XP e sobe de nível
	await _dorme(0.5)
	await _foto("b5_recompensa_inicio")
	await _dorme(1.1)
	await _foto("b6_recompensa_clarao")
	await _dorme(2.2)
	await _foto("b7_recompensa_fim")
	_ok(m.levels.lv == lv0 + 1, "subiu de nível com a missão")
	var bx = ms.ui._barras.get("premio_xp") if ms.ui else null
	_ok(bx != null and absf(bx.valor - float(m.levels.xp) / float(m.levels.need(m.levels.lv))) < 0.02, "a barra recomeçou com o que sobrou")
	await _toca_acao("fecha")
	await _dorme(0.8)
	_ok(ms.ui == null, "diário fechado: nenhuma barra fica rodando")
	_grava = false
	await _dorme(0.3)
	print("QUADROS ", _q)
	Rotina.teste = -1.0
	print("FIM barras erros ", erros)
	get_tree().quit()
