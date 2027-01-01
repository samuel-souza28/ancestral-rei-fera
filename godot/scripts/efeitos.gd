extends Node2D
# Os efeitos dos itens das lojas (itens_loja.gd): comidas, poções, presentes, ferramentas e melhorias (1.6.0).
# Loot.ef(nome) soma o efeito do que o Jin comeu, veste ou leva na mochila. Guarda em user://efeitos.json.
const I := preload("res://scripts/itens_loja.gd")
const Banco := preload("res://scripts/banco.gd")
const ARQ := "user://efeitos.json"
const NOBRES := ["valdemar", "otaviano", "helena", "aurora", "cassio", "silvano"]
const PISTAS := ["Dizem que o chefe das cavernas risca o chão antes de atacar. Fique dentro dos quadrados!", "O Zé Mão-Leve jura que viu um montinho de terra brilhando no Bosque.",
	"As Slimes de Âmbar ficam furiosas quando escurece. Leve uma poção.", "Com chuva o peixe morde mais rápido. Todo pescador sabe disso.",
	"A Zaira anda atrás de cogumelos. Paga bem, e sempre cheira a fumaça.", "Moeda guardada com o Aurélio cresce sozinha. Ele não deixa ninguém esquecer."]
const LONGE := 260.0             # mais longe que isso, a setinha aparece

var main: Node
var player: Node2D
var loot: Loot
var vitals: Vitals
var ativos := {}                 # item -> segundos que faltam
var cd := {}                     # item -> espera
var g := {"melhorias": {}, "marco": null, "tesouro": null, "contrato": "", "fera": null, "livro": {}}
var ultimo := ""                 # último item de usar: vira botão em cima do analógico
var _p := {}
var _atr := {}
var _cura := {}                  # {k, v, m, t, d, parado, pos}
var _t := 0.0
var _re := 0.0
var _gr := 0.0
var _canal := {}                 # espera de 3 s parado: {t, pos, hp, fn, ic}
var _estrepes: Array = []        # {p, t, no}
var _lerdos := {}                # id do monstro -> {m, t, x, y}
var _fogo := {}                  # fogueira {p, t, no}
var _montes: Array = []          # {p, no, t}
var _px_monte := 3.0
var _marco_no: Sprite2D
var _tes_no: Sprite2D
var _fera = null
var _escudo := 0.0
var _luz_tx: Texture2D
var _brilho: Node2D


static func melhorias() -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string(ARQ)) if FileAccess.file_exists(ARQ) else null
	return j.melhorias if j is Dictionary and j.get("melhorias") is Dictionary else {}


# quantos espaços a mochila tem, já com as melhorias compradas
static func espacos(m: Dictionary) -> int:
	return 50 + (5 if m.has("emp_mochila") else 0) + (10 if m.has("ban_bolsa") else 0)


func _ready() -> void:
	z_index = 2
	var j = JSON.parse_string(FileAccess.get_file_as_string(ARQ)) if FileAccess.file_exists(ARQ) else null
	if j is Dictionary:
		for k in g:
			if j.has(k) and (g[k] == null or typeof(j[k]) == typeof(g[k])):
				g[k] = j[k]
		if j.get("ativos") is Dictionary:
			for k in j.ativos:
				if I.L.has(k):
					ativos[k] = float(j.ativos[k])
		var fora := Time.get_unix_time_from_system() - float(j.get("t", 0.0))      # o seguro conta também com o jogo fechado
		if ativos.has("ban_seguro"):
			ativos.ban_seguro -= maxf(0.0, fora)
	Banco.VAGAS = 80 if g.melhorias.has("ban_cofre") else 60
	_luz_tx = NightLights._radial(128, [[0.0, Color(1, 0.86, 0.60, 0.95)], [0.35, Color(1, 0.74, 0.42, 0.50)], [1.0, Color(1, 0.6, 0.3, 0.0)]])
	_brilho = Node2D.new()
	Torre._soma(_brilho)
	_brilho.draw.connect(_desenha_brilho)
	add_child(_brilho)
	_refaz()


func grava() -> void:
	var f := FileAccess.open(ARQ, FileAccess.WRITE)
	if f:
		var d := g.duplicate()
		d.t = Time.get_unix_time_from_system()
		d.ativos = {}
		for k in ativos:
			if float(I.L[k].get("dur", 0.0)) >= 300.0:
				d.ativos[k] = roundf(ativos[k])
		f.store_string(JSON.stringify(d))


# ---------------------------------------------------------------- somas
func soma(n: String) -> float:
	return _p.get(n, 0.0)


func ponto(k: String) -> int:
	return int(_atr.get(k, 0))


func _poe(p: Dictionary) -> void:
	for n in p:
		var v := float(p[n])
		if n == "luz" or n in ["sem_frio", "seta", "pista", "ver_vida"]:      # luz: vale a maior
			_p[n] = maxf(_p.get(n, 0.0), v)
		else:
			_p[n] = _p.get(n, 0.0) + v


func _refaz() -> void:
	_p = {}
	_atr = {}
	for k in ativos:
		_poe(I.L[k].get("p", {}))
		for a in I.L[k].get("atr", {}):
			_atr[a] = int(_atr.get(a, 0)) + int(I.L[k].atr[a])
	for s in Loot.SLOTS:
		var it = loot.eq.get(s)
		if it != null and I.L.has(it.k):
			_poe(I.L[it.k].get("p", {}))
	var viu := {}
	for it in loot.bag:
		if it != null and I.L.has(it.k) and I.L[it.k].s == "chave" and not viu.has(it.k):
			viu[it.k] = true
			_poe(I.L[it.k].get("p", {}))
	var n := loot.noite()
	_p.vida_volta = soma("vida_volta") + soma("vida_volta_dia") * (1.0 - n)
	_p.esquiva = soma("esquiva") + soma("esquiva_noite") * n
	_p.furtivo = soma("furtivo") + soma("furtivo_noite") * n
	_p.fogo = soma("fogo") + soma("fogo_noite") * n
	if perto_do_fogo():
		_p.vida_volta += 2.0
		_p.mana_volta = soma("mana_volta") + 2.0


# ---------------------------------------------------------------- perguntas do jogo
# até onde um monstro nota o Jin (1 = normal)
func visto(t: String) -> float:
	var T: Dictionary = Monsters.MON_T.get(t, {})
	if T.get("boss", false) or T.get("mestre", false):
		return 1.0
	if soma("sumido") > 0.0 or (t == "morcego" and soma("tocha") > 0.0) or (float(T.get("hp", 99)) <= 20.0 and perto_do_fogo()):
		return 0.0
	return maxf(0.4, 1.0 - soma("furtivo"))


# Núcleo de Citrino: um golpe a cada 30 s bate no escudo
func escudo() -> bool:
	if soma("escudo") <= 0.0 or _escudo > 0.0:
		return false
	_escudo = 30.0
	_diz("Escudo!", Color("#ffe07a"))
	_tom(880, 1320, 0.25)
	return true


func fenix() -> bool:
	if not ativos.has("alq_fenix"):
		return false
	ativos.erase("alq_fenix")
	vitals.v.hp = vitals.mx.hp * 0.5
	main.monsters.inv = maxf(main.monsters.inv, 2.5)
	player.shake = maxf(player.shake, 0.3)
	_diz("A Lágrima de Fênix brilhou!", Color("#ff9a4a"))
	if Vfx.current:
		for i in 10:
			Vfx.current.spawn("hitSpark", player.global_position.x + randf_range(-40, 40), player.global_position.y, randf_range(10, 90), {"sc": randf_range(1.0, 1.8), "add": true, "delay": 0.04 * i})
	_tom(440, 1320, 0.7)
	_refaz()
	grava()
	return true


func seguro() -> bool:
	if not ativos.has("ban_seguro"):
		return false
	ativos.erase("ban_seguro")
	_refaz()
	grava()
	return true


func perto_do_fogo() -> bool:
	return not _fogo.is_empty() and player.global_position.distance_to(_fogo.p) < 170.0


# isca e colar de pérolas: quanto da espera do peixe sobra
func espera_do_peixe() -> float:
	var x := 1.0 - soma("peixe")
	if loot.qtd("emp_isca") > 0:
		loot.gasta("emp_isca")
		x *= 0.70
	return x


func pegou_inseto(raro: bool) -> void:
	if loot.qtd("emp_pote") <= 0:
		return
	loot.gasta("emp_pote")
	var n := 90 if raro else 18
	loot.ganha(n)
	_diz("Pote de Coleta: +%d moedas" % n, Color("#ffdf8a"))


# livro-caixa: o que entra e sai em cada dia (sete dias)
func anota(n: int) -> void:
	var h := Time.get_date_string_from_system()
	var x: Array = g.livro.get(h, [0, 0])
	x[0 if n > 0 else 1] = int(x[0 if n > 0 else 1]) + absi(n)
	g.livro[h] = x
	while g.livro.size() > 7:
		var ks: Array = g.livro.keys()
		ks.sort()
		g.livro.erase(ks[0])
	_gr = minf(_gr, 1.0)


func livro() -> String:
	var ks: Array = g.livro.keys()
	ks.sort()
	ks.reverse()
	var s: Array = []
	for k in ks.slice(0, 3):
		var p: PackedStringArray = str(k).split("-")
		s.append("%s/%s: +%d e -%d" % [p[2], p[1], int(g.livro[k][0]), int(g.livro[k][1])])
	return "\n".join(s) if not s.is_empty() else "Ainda não há contas."


static func preco(k: String) -> int:
	return maxi(1, int(ceil(float(I.L[k]["$"]) * (1.0 - Loot.ef("desconto")))))


# ---------------------------------------------------------------- comprar
# "" se deu certo; senão, por que não
func compra(k: String, n: int) -> String:
	var d: Dictionary = I.L[k]
	var pr := preco(k) * n
	if loot.moedas < pr:
		return "Faltam %d moedas." % (pr - loot.moedas)
	if d.s == "melhoria":
		if k == "ban_titulo":
			if Banco.titulos.size() >= 5:
				return "Já há 5 títulos guardados. Espere um vencer."
			loot.paga(pr)
			Banco.titulos.append(Banco.agora() + 3.0 * 86400.0)
			Banco.grava()
			return ""
		if g.melhorias.has(k):
			return "Isso só se compra uma vez."
		loot.paga(pr)
		g.melhorias[k] = true
		Loot.N = espacos(g.melhorias)
		loot.bag.resize(Loot.N)
		if k == "ban_cofre":
			Banco.VAGAS = 80
			Banco.le()
			Banco.itens.resize(80)
		grava()
		loot.save()
		return ""
	if d.s == "uso":
		if not loot.junta(k, n * int(d.get("leva", 1))):
			return "A mochila está cheia."
	else:
		if d.s == "chave" and loot.tem(k):
			return "Você já tem um desses."
		if loot.add_to_bag({"k": k, "q": d.q}) < 0:
			return "A mochila está cheia."
	loot.paga(pr)
	_refaz()
	return ""


# ---------------------------------------------------------------- usar
func _diz(s: String, c: Color) -> void:
	if loot.floats:
		loot.floats.lvl_float(s, c, player.global_position.x, player.global_position.y - 120.0, false)


func _tom(a: float, b: float, d: float) -> void:
	if GameAudio.current:
		GameAudio.current.tone(a, b, d, 0.045, "sine")


func _sala() -> String:
	return main.torre.interior.sala if main.torre.ativo else ""


func _bosque() -> bool:
	return not main.torre.ativo


func _em_luta() -> bool:
	return vitals.clock - vitals.last_hit < 5.0 or main.monsters.gelo.em_luta()


# por que não dá para usar agora ("" = pode)
func nao(k: String) -> String:
	var d: Dictionary = I.L[k]
	if player.special or vitals.v.hp <= 0.0:
		return "Agora não dá."
	if cd.get(k, 0.0) > 0.0:
		return "Espere %d s para usar outra." % int(ceil(cd[k]))
	if d.has("cura") and not d.has("dur") and (d.cura[0] <= 0.0 or vitals.v.hp >= vitals.mx.hp - 0.5) and (d.cura[1] <= 0.0 or vitals.v.mp >= vitals.mx.mp - 0.5):
		return "Agora não precisa."
	match str(d.get("faz", "")):
		"sozinho":
			return "Vai sozinho: é só pescar com ela na mochila." if k == "emp_isca" else "Vai sozinho: é só pegar um inseto com a rede."
		"presente":
			var pc = main.torre.interior.alguem_perto() if main.torre.ativo else null
			if pc == null or str(pc.nome) in ["jukebox", "praça"]:
				return "Chegue perto de um morador para dar o presente."
			if d.get("nobre", false) and not str(pc.nome) in NOBRES:
				return "Este selo é para um morador nobre."
		"corda":
			if not _sala().begins_with("gruta"):
				return "Só funciona dentro da caverna."
		"volta", "passe":
			if _em_luta():
				return "No meio da luta, não!"
		"marco":
			if not (_bosque() or _sala() == "reino") or _em_luta():
				return "Só no Bosque ou na cidade, fora de luta."
		"tesouro", "contrato":
			if not _bosque() or not main.missoes.caca._bosque():
				return "Use no Bosque."
			if k == "gui_contrato" and g.contrato == Time.get_date_string_from_system():
				return "Só um contrato por dia. Amanhã tem outro."
			if k == "bar_guardanapo" and g.tesouro != null:
				return "Ache primeiro o esconderijo já marcado."
		"rodada":
			if _sala() != "loja" or main.torre.interior.loja.nome != "guilda_bar_frente":
				return "Só no Bar do Magno."
		"fogueira":
			if _sala() in ["loja", "salao", "lab"]:
				return "Aqui dentro, não!"
		"estrepe", "fogo":
			if _sala() == "loja" or _sala() == "reino":
				return "Na cidade, não!"
	return ""


# devolve "" se usou; senão o aviso
func usa(k: String) -> String:
	var d: Dictionary = I.L[k]
	if d.s == "chave":
		return livro() if k == "ban_livro" else "Vale enquanto está na mochila."
	var n := nao(k)
	if n != "":
		return n
	var gasta := true
	match str(d.get("faz", "")):
		"presente": _presente(int(d.amor))
		"corda", "volta": gasta = false; _parado(k)
		"passe": _viaja()
		"marco": gasta = _marco()
		"tesouro":
			if not _esconde():
				return "Ande um pouco e tente de novo."
		"contrato":
			if not _contrato():
				return "Ande um pouco e tente de novo."
		"rodada": _rodada()
		"fogueira": _acende()
		"estrepe": _joga_estrepe()
		"fumaca": _fumaca()
		"limpa": player.frio = 0.0
		"pisca":
			if not _pisca():
				return "Não há lugar livre à frente."
		"fogo": _bola()
		"cartaz":
			for c in [main.monsters.gelo.tatu, main.monsters.gelo.salamandra, main.monsters.gelo.rei, main.monsters.gelo.rainha, main.monsters.gelo.chefe]:
				if not c.luta:
					c._venceu = 0.0
					if FileAccess.file_exists(c.SAVE):
						DirAccess.remove_absolute(ProjectSettings.globalize_path(c.SAVE))
			_diz("Os chefes estão de volta!", Color("#ff8a5c"))
	if gasta:
		loot.gasta(k)
	if d.get("comida", false):                       # a comida nova troca a anterior
		for o in ativos.keys():
			if I.L[o].get("comida", false):
				ativos.erase(o)
		if not _cura.is_empty() and I.L[_cura.k].get("comida", false):
			_cura = {}
	if d.has("cura"):
		_cura = {"k": k, "v": d.cura[0], "m": d.cura[1], "t": 0.0, "d": float(d.cura[2]), "pos": player.global_position if d.get("faz", "") == "piquenique" else null, "hit": vitals.last_hit}
	if d.has("dur"):
		ativos[k] = float(d.dur)
	if d.has("espera"):
		cd[k] = float(d.espera)
	ultimo = k
	_refaz()
	if d.has("cura") or d.has("dur"):
		for i in 3:
			if GameAudio.current:
				GameAudio.current._later(0.10 * i, func(): GameAudio.current.tone(300.0 + 40.0 * i, 180.0 + 30.0 * i, 0.09, 0.05, "sine"))
	if d.has("dur") and vitals.mx.hp > 0.0:
		_diz(d.n, Loot.COR[d.q])
	grava()
	return ""


func _presente(n: int) -> void:
	var pc = main.torre.interior.alguem_perto()
	var q := str(pc.nome)
	main.missoes.ganha_afin(q, n)
	main.hud_node.toast("%s adorou o presente!" % (main.missoes.d.quem[q].nome if main.missoes.d.quem.has(q) else str(pc.falas[0]).get_slice(":", 0)))
	_tom(660, 990, 0.3)


func _parado(k: String) -> void:
	_canal = {"t": 0.0, "pos": player.global_position, "hit": vitals.last_hit, "k": k}


func _vai(s: String, p: Vector2, dir: int) -> void:
	main.torre.interior.vai(s, p, dir, Color(0.96, 0.80, 0.45), 0.5, 0.8)


func _viaja() -> void:
	if _sala() in ["reino", "loja"]:
		_vai("", main.torre.soleira() + Vector2(0, 46), 4)
	else:
		_vai("reino", Interior.REINO + Cidade.CHEGA, 0)


# crava o marco; na segunda vez volta para ele (e aí o item se gasta)
func _marco() -> bool:
	if g.marco == null:
		g.marco = [_sala() if not _bosque() else "bosque", roundf(player.global_position.x), roundf(player.global_position.y + 4.0)]
		main.hud_node.toast("Marco cravado! Use de novo para voltar até ele.")
		_tom(330, 660, 0.25)
		return false
	_vai(g.marco[0], Vector2(g.marco[1], g.marco[2] + 14.0), 4)
	g.marco = null
	return true


func _esconde() -> bool:
	var p = main.missoes.caca._ponto(player.global_position, randf() * TAU, 700.0, 1500.0)
	if p == null:
		return false
	g.tesouro = [p.x, p.y, randi_range(50, 150)]
	main.hud_node.toast("O Magno riscou um X no Bosque. Siga a setinha!")
	return true


func _contrato() -> bool:
	var p = main.missoes.caca._ponto(player.global_position, randf() * TAU, 500.0, 900.0)
	if p == null:
		return false
	g.contrato = Time.get_date_string_from_system()
	g.fera = ["", p.x, p.y]
	main.hud_node.toast("Fera marcada! Siga a setinha.")
	return true


func _rodada() -> void:
	var lj: Loja = main.torre.interior.loja
	for q in lj.fregueses.keys() + ["magno"]:
		main.missoes.afin[q] = int(main.missoes.afin.get(q, 0)) + 10
	main.missoes.grava()
	_diz("+10 de amizade com todos!", Color("#f59ab0"))
	main.hud_node.toast(PISTAS.pick_random())


func _acende() -> void:
	_apaga_fogo()
	var p := player.global_position + Vector2(0, 34)
	var s := _no("res://assets/ui/inv/it_gui_kit.png", p, 58.0)
	_fogo = {"p": p, "t": 120.0, "no": s}


func _apaga_fogo() -> void:
	if not _fogo.is_empty() and is_instance_valid(_fogo.no):
		_fogo.no.queue_free()
	_fogo = {}


func _joga_estrepe() -> void:
	var u := Vector2.UP.rotated(int(player.dir) * PI / 4.0)
	var p := player.global_position + Vector2(u.x * 54.0, u.y * 40.0)
	_estrepes.append({"p": p, "t": 20.0, "no": _no("res://assets/ui/inv/it_arm_estrepe.png", p, 44.0)})


func _fumaca() -> void:
	for m in main.monsters.list:
		if visto(m.t) < 1.0 or not (Monsters.MON_T[m.t].get("mestre", false) or Monsters.MON_T[m.t].get("boss", false)):
			m.prov = 0.0
			if m.st in ["chase", "attack"]:
				m.st = "wander"
	if Vfx.current:
		for i in 14:
			Vfx.current.spawn("bDust", player.global_position.x + randf_range(-60, 60), player.global_position.y + randf_range(-20, 20), randf_range(0, 60), {"sc": randf_range(1.2, 2.2), "layer": "sorted", "delay": 0.02 * i})
	_tom(300, 90, 0.4)


func _pisca() -> bool:
	var u := Vector2.UP.rotated(int(player.dir) * PI / 4.0)
	var o := player.global_position
	for r in [160.0, 140.0, 120.0, 100.0, 80.0]:
		var p: Vector2 = o + u * r
		if player._blocked(p.x, p.y):
			continue
		var parede := false                          # nunca por dentro de um paredão
		for i in range(1, int(r / 10.0)):
			var q := o + u * i * 10.0
			if (_sala().begins_with("gruta") and main.torre.interior.gruta.parede(q.x, q.y)) or (_bosque() and main.mountains.blocked_at(q.x, q.y)):
				parede = true
		if parede:
			continue
		if Vfx.current:
			for i in 6:
				var q: Vector2 = o.lerp(p, i / 5.0)
				Vfx.current.spawn("hitSpark", q.x, q.y, 40.0, {"sc": 0.9, "add": true, "delay": 0.02 * i})
		player.global_position = p
		main.monsters.inv = maxf(main.monsters.inv, 0.35)
		_tom(990, 1760, 0.18)
		return true
	return false


func _bola() -> void:
	var f: FireMagic = main.fire
	var c = player.cast
	player.cast = {"t": 0.3, "fired": true, "walk": player.moving, "wild": false}
	f._spawn_ball()
	player.cast = c
	f.balls[-1].dano = float(f.balls[-1].get("dano", 1.0)) * 2.0


# Pó de Diamante: a peça comum do espaço i vira Ambarina
func lapida(i: int) -> String:
	var it = loot.bag[i]
	if it == null or it.q != "c" or not Loot.IT[it.k].has("na"):
		return "Só serve numa peça comum achada nos monstros."
	it.q = "a"
	loot.gasta("joi_po")
	loot.save()
	_tom(880, 1760, 0.4)
	return ""


# ---------------------------------------------------------------- para onde aponta a setinha
func alvo():
	if g.tesouro != null and _bosque():
		return Vector2(g.tesouro[0], g.tesouro[1])
	if g.fera != null and _bosque():
		return Vector2(_fera.x, _fera.y) if _fera != null else Vector2(g.fera[1], g.fera[2])
	return missao() if soma("seta") > 0.0 else null


func missao():
	var s := _sala()
	if s.begins_with("gruta"):
		var gr: Node = main.torre.interior.gruta
		return gr.o() + Vector2(gr.d.porta[0], gr.d.porta[1])
	var ms: Node = main.missoes
	if ms.ativas.is_empty():
		return null
	var a = ms.ativa(ms.diario_aberta)
	if a == null:
		a = ms.ativas[0]
	var v: Dictionary = ms._m(a.id).alvo
	var q := ""
	if ms.pronta(a):
		q = ms.dono(a.id)
	elif v.has("para"):
		q = str(v.para)
	if q != "":
		if s != "reino":
			return Cidade.PLACA if _bosque() else null
		var c: Cidade = main.torre.interior.cidade
		if c._lugar.has(q):
			return c._lugar[q].pos
		return Interior.REINO + Vector2(ms.d.quem[q].porta[0], ms.d.quem[q].porta[1]) if ms.d.quem.has(q) else null
	if v.has("lugar") and _bosque():
		return ms.lugar(v)
	return null


# ---------------------------------------------------------------- quadro
func _no(arq: String, p: Vector2, larg: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(arq)
	s.centered = false
	var e := larg / s.texture.get_width()
	s.scale = Vector2(e, e)
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height() * 0.88)
	s.position = p
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	main._ysort.add_child(s)
	var c := Sprite2D.new()
	c.texture = main.torre._floco
	c.modulate = Color(0.03, 0.04, 0.05, 0.55)
	c.scale = Vector2(larg * 1.0, larg * 0.30) / 16.0 / e
	c.z_index = -11
	c.show_behind_parent = true
	s.add_child(c)
	return s


func _tira(s) -> void:
	if s != null and is_instance_valid(s):
		s.queue_free()


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_t += dt
	_escudo = maxf(0.0, _escudo - dt)
	for k in cd:
		cd[k] = maxf(0.0, cd[k] - dt)
	var mudou := false
	for k in ativos.keys():
		ativos[k] -= dt
		if ativos[k] <= 0.0:
			ativos.erase(k)
			mudou = true
	if vitals.v.hp <= 0.0:                           # desmaiou: comida e poção acabam; seguro e fênix, não
		_cura = {}
		_canal = {}
		for k in ativos.keys():
			if not k in ["ban_seguro", "alq_fenix"]:
				ativos.erase(k)
				mudou = true
	_re -= dt
	if mudou or _re <= 0.0:
		_re = 0.3
		_refaz()
	_gr += dt
	if _gr > 12.0:
		_gr = 0.0
		if not ativos.is_empty() or not g.livro.is_empty():
			grava()
	_anda_cura(dt)
	_anda_canal(dt)
	_anda_chao(dt)
	queue_redraw()
	_brilho.queue_redraw()


func _anda_cura(dt: float) -> void:
	if _cura.is_empty():
		return
	if _cura.pos != null and (player.global_position.distance_to(_cura.pos) > 6.0 or vitals.last_hit > float(_cura.hit)):
		_diz("O piquenique acabou.", Color("#e8ddc8"))
		_cura = {}
		return
	var q := minf(dt, float(_cura.d) - float(_cura.t))
	_cura.t += dt
	for p in [["hp", "v"], ["mp", "m"]]:
		vitals.v[p[0]] = minf(vitals.mx[p[0]], vitals.v[p[0]] + vitals.mx[p[0]] * float(_cura[p[1]]) * q / float(_cura.d))
	if Pocoes.current and randf() < dt * 22.0:
		Pocoes.current._faisca("pvida" if _cura.v > 0.0 else "pmana")
	if _cura.t >= _cura.d:
		_cura = {}


func _anda_canal(dt: float) -> void:
	if _canal.is_empty():
		return
	if player.global_position.distance_to(_canal.pos) > 6.0 or vitals.last_hit > float(_canal.hit) or player.special:
		_canal = {}
		_diz("Interrompido", Color("#e8ddc8"))
		return
	_canal.t += dt
	if _canal.t < 3.0:
		return
	var k: String = _canal.k
	_canal = {}
	loot.gasta(k)
	if k == "emp_corda":
		_vai("bosque", main.torre.interior.gruta.BOCA + Vector2(0, 46), 4)
	else:
		_vai("reino", Interior.REINO + Vector2(6640, 7653 + 64), 4)


func _anda_chao(dt: float) -> void:
	var P := player.global_position
	# estrepes: quem pisa anda 40% mais devagar por 4 s
	for e in _estrepes.duplicate():
		e.t -= dt
		for m in main.monsters.list:
			var T: Dictionary = Monsters.MON_T[m.t]
			if m.dead or T.has("fly") or T.get("mestre", false) or T.get("boss", false) or _lerdos.has(m.id):
				continue
			if Vector2(m.x - e.p.x, (m.y - e.p.y) * 1.4).length() < 42.0:
				_lerdos[m.id] = {"m": m, "t": 4.0, "x": m.x, "y": m.y}
				e.t = minf(e.t, 0.4)
				if loot.floats:
					loot.floats.lvl_float("Lento!", Color("#cfd8e6"), m.x, m.y - 70.0, false)
		if e.t <= 0.0:
			_tira(e.no)
			_estrepes.erase(e)
	for i in _lerdos.keys():
		var l: Dictionary = _lerdos[i]
		l.t -= dt
		if l.t <= 0.0 or l.m.dead:
			_lerdos.erase(i)
			continue
		l.m.x = lerpf(l.x, l.m.x, 0.6)
		l.m.y = lerpf(l.y, l.m.y, 0.6)
		l.x = l.m.x
		l.y = l.m.y
	if not _fogo.is_empty():
		_fogo.t -= dt
		if _fogo.t <= 0.0 or _fogo.p.distance_to(P) > 2500.0:
			_apaga_fogo()
	# marco de âmbar
	if (g.marco != null) != (_marco_no != null):
		if g.marco != null:
			_marco_no = _no("res://assets/ui/inv/it_gui_marco.png", Vector2(g.marco[1], g.marco[2]), 46.0)
			_marco_no.rotation = -PI * 0.25 + PI
			_marco_no.offset = -_marco_no.texture.get_size() / 2.0
			_marco_no.position.y -= 18.0
		else:
			_tira(_marco_no)
			_marco_no = null
	var bosque: bool = _bosque() and main.missoes.caca._bosque()
	# o esconderijo do Magno e os montinhos da pá
	if (g.tesouro != null) != (_tes_no != null):
		if g.tesouro != null:
			_tes_no = _no("res://assets/ui/loja/monte.png", Vector2(g.tesouro[0], g.tesouro[1]), 78.0)
		else:
			_tira(_tes_no)
			_tes_no = null
	if g.tesouro != null and bosque and P.distance_to(Vector2(g.tesouro[0], g.tesouro[1])) < 46.0:
		var n := int(g.tesouro[2])
		g.tesouro = null
		_cavou(P, n)
	if bosque and loot.tem("emp_pa"):
		_px_monte -= dt
		if _px_monte <= 0.0 and _montes.size() < 3:
			_px_monte = randf_range(25.0, 50.0)
			var p = main.missoes.caca._ponto(P, randf() * TAU, 320.0, 620.0)
			if p != null:
				_montes.append({"p": p, "no": _no("res://assets/ui/loja/monte.png", p, 60.0), "t": 0.0})
	for m in _montes.duplicate():
		if m.p.distance_to(P) > 1800.0 or not bosque:
			_tira(m.no)
			_montes.erase(m)
		elif m.p.distance_to(P) < 44.0 and not player.moving:
			m.t += dt
			if m.t > 0.8:
				_tira(m.no)
				_montes.erase(m)
				_cavou(P, randi_range(5, 40))
		else:
			m.t = 0.0
	# a fera do contrato
	if g.fera != null and bosque:
		var onde := Vector2(g.fera[1], g.fera[2])
		if _fera != null and _fera.dead:
			g.fera = null
			_fera = null
			loot.ganha(80)
			main.hud_node.toast("Contrato cumprido! +80 moedas.")
			_tom(523, 1046, 0.4)
			grava()
		elif _fera != null and not main.monsters.list.has(_fera):
			_fera = null
		elif _fera == null and P.distance_to(onde) < 700.0:
			var f: Dictionary = main.monsters.spawn(["fungoironcap", "fungothorncap", "tronco"].pick_random() if main.monsters.is_night() else "crab", onde.x, onde.y)      # os fungos só andam à noite
			if not f.is_empty():
				f.tam = 1.4
				f.hpMax = float(f.get("hpMax", f.hp)) * 3.0
				f.hp = f.hpMax
				f.st = "chase"
				f.prov = 30.0
				_fera = f


func _cavou(p: Vector2, n: int) -> void:
	loot.derrama(p.x, p.y + 8.0, n, 10)
	if Vfx.current:
		for i in 6:
			Vfx.current.spawn("bDust", p.x + randf_range(-26, 26), p.y + randf_range(-6, 10), 0, {"sc": randf_range(0.8, 1.3), "layer": "sorted", "delay": 0.03 * i})
	if GameAudio.current:
		GameAudio.current.hit(0.25, 0.16, 700.0, 200.0, 1.0, "lowpass")
	grava()


# ---------------------------------------------------------------- desenho
func _draw() -> void:
	if not _canal.is_empty():                         # o aro que se fecha nos 3 segundos
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.42))
		draw_arc(Vector2.ZERO, 40.0, 0, TAU, 40, Color(0, 0, 0, 0.35), 5.0, true)
		draw_arc(Vector2.ZERO, 40.0, -PI / 2.0, -PI / 2.0 + TAU * float(_canal.t) / 3.0, 40, Color(1.0, 0.82, 0.38, 0.95), 4.0, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	var a = alvo()
	if a != null and not player.special:
		var dd: Vector2 = a - player.global_position
		if dd.length() > LONGE:
			var u := dd.normalized()
			var c := Vector2(u.x * 74.0, u.y * 52.0 - 40.0)
			var w := Vector2(-u.y, u.x)
			draw_colored_polygon(PackedVector2Array([c + u * 13.0, c - u * 7.0 + w * 9.0, c - u * 2.0, c - u * 7.0 - w * 9.0]), Color(1.0, 0.82, 0.36, 0.55 + 0.35 * sin(_t * 4.0)))


func _desenha_brilho() -> void:
	var fl: Texture2D = main.torre._floco
	var P := player.global_position
	for m in _montes + ([{"p": Vector2(g.tesouro[0], g.tesouro[1])}] if g.tesouro != null and _tes_no != null else []):
		var q: Vector2 = m.p - P
		if q.length() > 1200.0:
			continue
		for i in 3:
			var u := fmod(_t * 0.5 + i / 3.0, 1.0)
			_brilho.draw_texture_rect(fl, Rect2(q + Vector2(sin(i * 2.4 + _t) * 16.0 - 4.0, -14.0 - u * 26.0), Vector2(8, 8)), false, Color(1.0, 0.8, 0.35, sin(u * PI) * 0.9))
	if not _fogo.is_empty():
		var q: Vector2 = _fogo.p - P + Vector2(-8, -30)
		var vai := minf(1.0, float(_fogo.t) / 3.0)
		for i in 9:
			var u := fmod(_t * (1.1 + 0.13 * i) + i * 0.37, 1.0)
			var r := lerpf(20.0, 6.0, u) * (0.9 + 0.2 * sin(_t * 9.0 + i))
			_brilho.draw_texture_rect(fl, Rect2(q + Vector2(sin(i * 1.9 + _t * 3.0) * 8.0 * (1.0 - u) - r, -u * 40.0 - r), Vector2(r, r) * 2.0), false, Color(1.0, lerpf(0.75, 0.25, u), 0.18, (1.0 - u) * 0.75 * vai))
	if soma("escudo") > 0.0 and _escudo <= 0.0:
		_brilho.draw_set_transform(Vector2(0, -34), 0.0, Vector2(1, 1.25))
		_brilho.draw_arc(Vector2.ZERO, 34.0, 0, TAU, 40, Color(1.0, 0.85, 0.35, 0.16 + 0.06 * sin(_t * 3.0)), 3.0, true)
		_brilho.draw_set_transform_matrix(Transform2D.IDENTITY)


# luz da tocha, da lanterna, do olhar noturno e da fogueira
func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	var o := player.global_position
	var r := soma("luz")
	var f := 0.95 + 0.05 * sin(_t * 7.0)
	if r > 0.0 and night > 0.03 and not _sala() in ["loja", "salao", "lab"]:
		nl.add_light(_luz_tx, Rect2(o.x - r * 1.25, o.y - 30.0 - r, r * 2.5, r * 2.0), 0.40 * night * f)
	if not _fogo.is_empty() and night > 0.03:
		nl.add_light(_luz_tx, Rect2(_fogo.p.x - 240.0, _fogo.p.y - 210.0, 480.0, 380.0), 0.55 * night * f * minf(1.0, float(_fogo.t) / 3.0))


# para o escuro das cavernas (gruta.gd: luz): [ponto, raio, força]
func focos() -> Array:
	var l: Array = []
	if soma("luz") > 0.0:
		l.append([player.global_position + Vector2(0, -20), soma("luz") * 1.5, 0.85])
	if not _fogo.is_empty():
		l.append([_fogo.p, 340.0, 0.9])
	return l
