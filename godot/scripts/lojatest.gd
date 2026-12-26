extends "res://scripts/picotest.gd"
# --lojatest=pasta: moedas que caem e vêm ao Jin, poções na luta, a loja da coruja (comprar e vender) e a mochila
func _toca(inv: InvUi, id: String) -> bool:      # toque de verdade no botão desenhado
	for h in inv._hits:
		if str(h[1] if h is Array else h.id) == id:
			var r: Rect2 = h[0] if h is Array else h.r
			inv._click(inv._hit_at(r.get_center()), -1)
			return true
	return false


func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	var L: Loot = m.loot
	var P := Pocoes.current
	var V: Vitals = hud.vitals
	var inv: InvUi = hud.inv
	m.solar.set_mode("night" if OS.get_environment("LUZ") == "night" else "day")
	L.reset()
	# moedas: monstro comum, chefe e coleta
	var J: Vector2 = jin.global_position
	L.derrama(J.x + 130, J.y + 20, 40, 14)
	_ok(L.chao.size() == 14, "chefe deixa um punhado")
	var s := 0
	for c in L.chao:
		s += int(c.v)
	_ok(s == 40, "a soma das moedas bate")
	await _dorme(0.35)
	await _foto("1_moedas_ar")
	await _dorme(1.6)
	await _foto("2_moedas_chao")
	await _vai(J + Vector2(130, 20))
	await _dorme(1.6)
	await _foto("3_moedas_peguei")
	await _vai(J + Vector2(190, 60))
	await _vai(J + Vector2(70, 0))
	await _dorme(1.5)
	_ok(L.moedas == 40, "pegou as 40 (%d)" % L.moedas)
	var g := 0
	for i in 400:
		L.do_monstro({"t": "slime1", "x": J.x + 3000.0, "y": J.y, "lv": 1})
	for c in L.chao:
		g += int(c.v)
	L.chao.clear()
	print("slime nível 1: %.1f moedas em média" % (g / 400.0))
	for i in 400:
		L.do_monstro({"t": "geleiacristal", "x": J.x + 3000.0, "y": J.y, "lv": 10})
	g = 0
	for c in L.chao:
		g += int(c.v)
	L.chao.clear()
	print("geleia nível 10: %.1f moedas em média" % (g / 400.0))
	# poções
	L.junta("pvida", 3)
	L.junta("pmana", 2)
	L.junta("pvigor", 1)
	_ok(L.count() == 3, "cada poção num espaço só")
	_ok(P.nao("pvida") != "", "vida cheia: não gasta")
	_ok(hud.pocoes._centros().size() == 3, "três botões em cima do analógico")
	V.v.hp = 20.0
	V.v.mp = 10.0
	V.last_hit = V.clock + 60.0
	var tq := InputEventScreenTouch.new()
	tq.index = 5
	tq.pressed = true
	tq.position = hud.pocoes._centros().pvida
	hud._input(tq)
	_ok(P.cd.pvida > 0.0 and L.qtd("pvida") == 2, "bebeu a vida pelo botão")
	_ok(not P.bebe("pvida"), "tem de esperar")
	await _dorme(0.7)
	await _foto("4_vida")
	P.bebe("pmana")
	await _dorme(1.8)
	_ok(absf(V.v.hp - 20.0 - V.mx.hp * 0.5) < 1.5, "a vida subiu metade (%.0f)" % V.v.hp)
	var a := L.dano("punhos")
	var b := L.passo()
	P.bebe("pvigor")
	_ok(is_equal_approx(L.dano("punhos") / a, 1.25) and is_equal_approx(L.passo() / b, 1.25), "vigor: mais rápido e mais forte")
	hud.stick_vector = Vector2(1, 0)
	await _dorme(0.9)
	await _foto("5_vigor")
	hud.stick_vector = Vector2.ZERO
	P.vigor = 0.05
	await _dorme(0.4)
	_ok(is_equal_approx(L.dano("punhos"), a), "o vigor passou")
	# a coruja
	var it: Interior = m.torre.interior
	m.torre._vista = {"mirante": true}
	jin.global_position = m.torre.soleira() + Vector2(0, 90)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(1.5)
	hud.stick_vector = Vector2(0, -1)
	await _dorme(1.6)
	hud.stick_vector = Vector2.ZERO
	await _dorme(1.5)
	await _vai(Interior.mundo("salao", Vector2(672, 420)))
	await _vai(Interior.mundo("salao", Vector2(610, 390)))
	await _dorme(1.8)
	_ok(it.perto_coruja() and hud.com_quem() == "coruja" and hud.balao, "o balão da coruja apareceu")
	await _foto("6_coruja")
	for k in ["elmo", "manto", "amuleto", "varinha"]:
		L.give(k, "c")
	L.give("manto", "a")
	L.give("ombreiraambar", "e")
	L.give("nucleocristal", "l")
	L.give("botas", "c")
	L.bag[L.bag.find(L.bag.filter(func(x): return x != null and x.k == "botas")[0])].f = true
	L.ganha(160)
	hud.toca_balao()
	await _dorme(0.4)
	await _foto("7_comprar")
	var d := L.moedas
	_toca(inv, "mais_pvida")
	await _dorme(0.1)
	var q := L.qtd("pvida")
	_ok(_toca(inv, "compra_pvida"), "botão de comprar")
	_ok(L.qtd("pvida") == q + 2 and L.moedas == d - 60, "comprou 2 de vida")
	await _dorme(0.2)
	await _foto("8_comprou")
	inv.loja.quer.pvigor = 20
	await _dorme(0.1)
	_ok(not _toca(inv, "compra_pvigor"), "sem moedas o botão não funciona")
	_toca(inv, "aba_venda")
	await _dorme(0.2)
	await _foto("9_vender")
	var ie := -1
	var iff := -1
	for i in Loot.N:
		if L.bag[i] != null and L.bag[i].q == "e":
			ie = i
		if L.bag[i] != null and L.bag[i].get("f", false):
			iff = i
	_toca(inv, "v_%d" % ie)
	await _dorme(0.1)
	d = L.moedas
	_toca(inv, "vende")
	_ok(L.bag[ie] != null and L.moedas == d, "peça rara pede confirmação")
	await _dorme(0.1)
	await _foto("10_confirma")
	_toca(inv, "vende")
	_ok(L.bag[ie] == null and L.moedas == d + 150, "vendeu a épica")
	_toca(inv, "v_%d" % iff)
	await _dorme(0.1)
	_ok(not _toca(inv, "vende"), "marcado com M não vende")
	_toca(inv, "v_%d" % iff)
	await _dorme(0.1)
	d = L.moedas
	_toca(inv, "comuns")
	await _dorme(0.1)
	_toca(inv, "comuns")
	_ok(L.moedas == d + 24 and L.bag[iff] != null, "vendeu os 4 comuns e guardou o marcado")
	await _dorme(0.2)
	await _foto("11_vendeu")
	inv.close()
	await _dorme(0.2)
	inv.open_bag()
	inv.sel = 0
	inv._show_info(0)
	await _dorme(0.3)
	await _foto("12_mochila")
	V.v.hp = 30.0
	P.cd.pvida = 0.0
	q = L.qtd("pvida")
	inv._bag_action("use")
	_ok(L.qtd("pvida") == q - 1, "usou pela mochila")
	L.sort_bag()
	_ok(L.bag[0].k == "pvida", "organizar põe as poções primeiro")
	inv.close()
	# guarda e lê de volta
	L.save()
	var j = JSON.parse_string(FileAccess.get_file_as_string(Loot.BAG_FILE))
	_ok(JSON.stringify(j).contains("\"n\":"), "a quantidade foi salva")
	var mj = JSON.parse_string(FileAccess.get_file_as_string(Loot.MOEDA_FILE))
	_ok(int(mj.n) == L.moedas, "as moedas foram salvas")
	print("FIM")
	get_tree().quit()
