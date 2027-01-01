extends Node2D
# Albi (de "albina"), a primeira companheira do Jin: uma filhote de slime de Âmbar albina (arte do Samuel, tools/arte_albi.py).
# O Jin a encontra num beco do 2o andar das cavernas, apanhando de três slimes de Âmbar raivosas. Salva, ela passa a segui-lo por toda parte,
# atira gotas de âmbar nos inimigos e evolui junto com ele: cada nível que o Jin sobe depois do encontro também é dela.
# Nenhum inimigo a ataca e ela não se perde: se ficar para trás, se desfaz no caroço e brota de novo ao lado do Jin.

# ============================================================ números para ajustar
const LUGAR := Vector2(4022, 5400)      # beco dos cristais, no 2o andar (na arte da sala)
const SURRA := 3                        # quantas slimes batem nela
const OUVE := 1500.0                    # de quão longe se ouve o chorinho
const TAMANHO := 0.43
const DANO := 1.4                      # de cada brasa, no nível 1 do Jin; cresce com o nível dele
const DANO_NIVEL := 0.13
const RECARGA := 2.3
const BUSCA := 380.0                    # até onde ela vai buscar moedas e itens (a partir do Jin)
const LONGE := 620.0                    # daqui em diante ela se desfaz e brota perto do Jin
const GOTA_PX := 52.0                   # comprimento da gota com o rastro
const VEL_GOTA := 460.0                 # velocidade dos tiros de âmbar
const RECARGA_TENTACULO := 5.0
const DANO_TENTACULO := 1.9             # vezes o dano de uma gota
# fases: [níveis crescidos desde o encontro, nome, (sem uso), gotas por ataque, alcance dos tiros, tentáculos, vezes que cada um brota]
const FASES := [[0, "Filhote", 0.36, 1, 210.0, 0, 0], [5, "Jovem", 0.44, 2, 300.0, 1, 1], [15, "Crescida", 0.52, 3, 400.0, 2, 1], [30, "Adulta", 0.62, 5, 540.0, 4, 2]]
# habilidade Controle: até duas slimes viram aliadas e atacam os outros
const CONTROLE_NIVEL := 45
const CONTROLE_QUANTAS := 2
const CONTROLE_DURA := 20.0
const CONTROLE_RECARGA := 45.0           # conta a partir da hora em que ela usa
const CONTROLE_ALCANCE := 420.0
const SLIMES := ["slime1", "slime2", "slime3", "slimeambar", "slimecristal", "geleiacristal", "ambarraiva"]
const Habil := preload("res://scripts/albi_habil.gd")
const Tentaculo := preload("res://scripts/albi_tentaculo.gd")
# ============================================================
const SAVE := "user://albi.json"

var main: Node
var jin: Node2D
var mon: Monsters
var tem := false                        # já é companheira
var desde := 1                          # nível do Jin quando se conheceram
var nivel := 1                          # nível dela
var xp := 0.0                           # de 0 a 1: quanto falta para o próximo
var hab = Habil.new(self)               # as habilidades (albi_habil.gd)
var estado := ""                        # "", surra, espera (salva, chama o Jin), segue, pula, ataca, some, brota
var t := 0.0
var at := 0.0
var p := Vector2.ZERO
var z := 0.0
var vista := 0
var esp := false
var _D: Dictionary
var _tx: Texture2D
var _spr: Sprite2D
var _somb: Sprite2D
var _ant: Sprite2D                      # quadro anterior, que se dissolve no novo (passa liso)
var _pose_ant := ""
var _est := 0.0                         # gelatina: quanto está esticada (+) ou amassada (-), com mola
var _estv := 0.0
var _inc := 0.0                         # inclinação do corpo, também com mola
var _incv := 0.0
var _pp := Vector2.ZERO
var _zz := 0.0
var _vel := Vector2.ZERO
var _balao: Node2D
var _papo: Node                         # papos.gd, só para desenhar o balão
var _fala := {}                         # {txt, es, t0, fim}
var _rasto: Array = []
var _cd := 1.0
var _cdc := 3.0                         # recarga do Controle
var _domina: Array = []                 # as slimes escolhidas
var _roda := 0                          # pulos que faltam da volta em torno do Jin
var _ang := 0.0
var _sentido := 1.0
var _no_lugar := 0
var _parado := 0                        # há quantas graças o Jin está parado
var _salto := 1.0                       # altura do próximo pulo
var _busca = null                       # moeda ou item que ela foi buscar
var _tenta := 0
var _cdt := 1.5                         # recarga dos tentáculos
var _alvo = null
var _de := Vector2.ZERO
var _ate := Vector2.ZERO
var _dura := 0.4
var _brasas: Array = []
var _maus: Array = []                   # as três que batem nela
var _apanha := 0.0
var _mimo := 0.0
var _choro := 0.0
var _fez := 0
var _sala := "?"


func _ready() -> void:
	mon = main.monsters
	jin = main.get_node("YSort/Jin")
	_D = JSON.parse_string(FileAccess.get_file_as_string("res://data/albi.json"))
	if FileAccess.file_exists(SAVE):
		var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if j is Dictionary:
			tem = bool(j.get("tem", false))
			desde = int(j.get("desde", 1))
			nivel = int(j.get("nivel", 1))
			hab.carrega(j.get("hab", {}))
			hab.casulo_em = float(j.get("casulo", 0.0))
			xp = clampf(float(j.get("xp", 0.0)), 0.0, 0.999)
	_somb = Sprite2D.new()
	_somb.texture = NightLights._radial(64, [[0.0, Color(0.01, 0.01, 0.05, 0.60)], [0.6, Color(0.01, 0.01, 0.05, 0.36)], [1.0, Color(0.01, 0.01, 0.05, 0)]])
	add_child(_somb)
	_ant = Sprite2D.new()
	_spr = Sprite2D.new()
	for x in [_spr, _ant]:
		x.centered = false
		x.region_enabled = true
		x.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(x)
	_papo = load("res://scripts/papos.gd").new()
	_papo.draw.connect(_desenha_balao)
	_papo.set_process(false)
	add_child(_papo)
	visible = false
	if tem:
		_aparece.call_deferred()


func _exit_tree() -> void:
	for b in _brasas:
		if is_instance_valid(b.no):
			b.no.queue_free()


func _salva() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"tem": tem, "desde": desde, "nivel": nivel, "xp": xp, "hab": hab.g, "casulo": hab.casulo_em}))


func fase() -> Array:
	var r: Array = FASES[0]
	for f in FASES:
		if nivel - 1 >= int(f[0]):
			r = f
	return r


func tamanho() -> float:                # sempre pequena, igual à slime verde do Bosque (46 de altura): quem cresce é a força
	return TAMANHO


func _lv() -> int:
	return mon.levels.lv if mon.levels else 1


func _sala_jin() -> String:
	return main.torre.interior.sala if main.torre and main.torre.ativo else ""


func _gruta():
	return main.torre.interior.gruta


func _troca(e: String) -> void:
	if e == "pula" and _sala_jin() == "cabana":      # sala pequena: não pula para cima da parede, da lareira nem dos móveis
		for k in 11:
			if not jin._blocked(_ate.x, _ate.y):
				break
			_ate = _ate.lerp(jin.global_position, 0.1 * k)
	estado = e
	at = 0.0
	_fez = 0


func fala(txt: String, es: Array, dura := 2.2) -> void:
	_fala = {"txt": txt, "es": es, "t0": t, "fim": t + dura}


func _som(a: float, b: float, d: float, v: float) -> void:
	if GameAudio.current:
		GameAudio.current.tone(a, b, d, v, "sine")


# ============================================================ quadro
func _process(dt: float) -> void:
	if mon == null or not is_instance_valid(jin):
		return
	t += dt
	at += dt
	_anda_brasas(dt)
	hab.anda(dt)
	if not tem:
		_encontro(dt)
	else:
		_companheira(dt)
	if visible:
		_gelatina(dt)
		_desenha()
	_papo.visible = not _fala.is_empty() and visible
	if _papo.visible:
		_papo.t = t
		_papo.queue_redraw()
		if t > float(_fala.fim):
			_fala = {}


# ============================================================ o encontro
func _encontro(dt: float) -> void:
	if _sala_jin() != "gruta2" or _gruta().s != "gruta2" or mon.gelo.sala != "gruta2":
		if estado != "":
			_troca("")
			visible = false
			_maus.clear()
		return
	var onde: Vector2 = _livre_perto(_gruta().o() + LUGAR) if estado == "" else p
	var d := jin.global_position.distance_to(onde)
	if estado == "":
		if d < OUVE:
			_monta(onde)
		return
	if estado == "surra":
		_choro -= dt
		if _choro <= 0.0:                      # o chorinho guia o Jin
			_choro = randf_range(1.5, 2.4)
			var v := clampf(1.0 - d / OUVE, 0.0, 1.0)
			_som(980, 620, 0.22, 0.012 + 0.045 * v)
			if d < 700.0:
				fala("", ["chora"], 1.2)
			if not main.torre._vista.has("albi_choro"):
				main.torre._vista["albi_choro"] = true
				main.torre._grava()
				main.hud_node.toast("Um chorinho fino ecoa por perto... Alguém precisa de ajuda!")
		_apanha = maxf(0.0, _apanha - dt)
		var vivas := _maus.filter(func(m): return not m.dead and not m.get("gone", false))
		if vivas.is_empty():
			_troca("espera")
			_apanha = 0.0
			fala("", ["uau"], 1.6)
		elif d < 175.0 or vivas.any(func(m): return float(m.prov) > 0.0):      # o Jin chegou: largam dela e vão para cima dele
			for m in vivas:
				if m.has("surra"):
					m.erase("surra")
					m.st = "chase"
					m.prov = 6.0
		return
	# salva: olha para o Jin; quando ele chega perto, os dois se conhecem
	_olha(jin.global_position - p)
	if estado == "espera":
		if at > 1.8 and _fala.is_empty() and d > 130.0:
			fala("", ["timido", "chora"], 1.6)
		if d < 130.0 and at > 0.8:
			_troca("conhece")
	elif estado == "conhece":
		if _fez == 0:
			_fez = 1
			main.hud_node.toast("Jin: Calma, pequenina... Já passou. Elas não vão mais te machucar.")
		elif _fez == 1 and at > 2.2:
			_fez = 2
			fala("", ["feliz"], 1.6)
			_som(700, 1240, 0.18, 0.05)
		elif _fez == 2 and at > 3.6:
			_fez = 3
			fala("", ["amor"], 2.4)
			_som(880, 1560, 0.26, 0.06)
			tem = true
			desde = _lv()
			nivel = 1
			xp = 0.0
			_salva()
			main.torre._mostra_nome("Albi", "Filhote albina de slime de Âmbar · agora ela vai com você")
			hab._anel(p, 1.2)
			_rasto.clear()
			_troca("segue")
			_mimo = 9.0


func _livre_perto(q: Vector2) -> Vector2:
	var g = _gruta()
	var bom := func(c: Vector2) -> bool:
		for k in 8:
			var o := c + Vector2.from_angle(k * TAU / 8.0) * Vector2(86, 60)
			if g.barra(o.x, o.y) or g.raso(o):
				return false
		return not g.barra(c.x, c.y)
	for r in [0.0, 60.0, 110.0, 160.0, 220.0, 280.0, 340.0]:
		for k in 16:
			var c: Vector2 = q + Vector2.from_angle(k * TAU / 16.0) * r
			if bom.call(c):
				return c
	return q


func _monta(q: Vector2) -> void:
	p = q
	z = 0.0
	visible = true
	_troca("surra")
	_maus.clear()
	for k in SURRA:
		var a: float = [0.12, PI - 0.12, -PI / 2.0][k % 3]      # dos lados e por trás: na frente fica aberto, para se ver a Albi
		var m := mon.gelo._poe("ambarraiva", q + Vector2(cos(a) * 108.0, sin(a) * 66.0), "albi:%d" % k)
		if not m.is_empty():
			m.surra = {"a": a, "cd": 0.5 + 0.55 * k}
			_maus.append(m)


# uma das slimes batendo nela (monsters.gd chama enquanto o Jin não chega). Devolve true: ela não faz mais nada neste quadro
func surra(m: Dictionary, dt: float) -> bool:
	if tem or estado != "surra" or m.dead:
		m.erase("surra")
		return false
	var s: Dictionary = m.surra
	var T: Dictionary = Monsters.MON_T[m.t]
	var q := p + Vector2(cos(s.a) * 106.0, sin(s.a) * 64.0)
	m.x = lerpf(m.x, q.x, 1.0 - exp(-dt * 4.0))
	m.y = lerpf(m.y, q.y, 1.0 - exp(-dt * 4.0))
	m.fx = p.x - m.x
	m.fy = p.y - m.y
	m.hurtT = 0.0
	s.cd -= dt
	if m.an != T.a.attack:
		if s.cd <= 0.0:
			m.st = "attack"
			mon.set_anim(m, T.a.attack)
			m.at = 0.0
			s.foi = false
		else:
			m.st = "wander"
			mon.set_anim(m, T.a.idle)
	else:
		var al := mon.anim_len(m, T.a.attack)
		if not s.get("foi", false) and m.at > al * float(T.hitAt):
			s.foi = true
			_apanha = 0.42
			_de = Vector2(m.fx, m.fy).normalized() * 9.0
			_som(760, 420, 0.12, 0.03 * mon._vol(p.x, p.y))
			if Vfx.current:
				Vfx.current.spawn("hitSpark", p.x, p.y, 16, {"sc": 0.9, "add": true})
		if m.at >= al:
			s.cd = randf_range(0.8, 1.5)
			m.st = "wander"
			mon.set_anim(m, T.a.idle)
	return true


# ============================================================ companheira
func _aparece() -> void:
	p = jin.global_position + Vector2(46, 10)
	z = 0.0
	_rasto.clear()
	visible = true
	_troca("brota")


var mina = load("res://scripts/albi_mina.gd").new(self)      # colhe minérios (albi_mina.gd)


var craft = load("res://scripts/albi_craft.gd").new(self)    # faz itens com eles (albi_craft.gd)


func _companheira(dt: float) -> void:
	var s := _sala_jin()
	var esconde: bool = not main.get_node("YSort").visible or mon.gelo.pausa or (jin.has_method("is_hidden") and jin.is_hidden()) or not jin.visible
	if esconde or s != _sala or jin.special:
		craft.larga()
	if esconde:
		if mina.ocupada():
			mina.larga()
		visible = false
		return
	var j := jin.global_position
	if s != _sala or j.distance_to(p) > 2200.0:        # mudou de lugar: chega junto
		_sala = s
		if mina.ocupada():
			mina.larga()
		_aparece()
		return
	visible = true
	if _rasto.is_empty() or _rasto[-1].distance_to(j) > 20.0:      # segue por onde o Jin passou: nunca atravessa parede
		_rasto.append(j)
		if _rasto.size() > 60:
			_rasto.pop_front()
	_cd -= dt
	_cdt -= dt
	_cdc -= dt
	if mina.anda(dt) or craft.anda(dt):
		return
	match estado:
		"some":
			if at > 0.5:
				_aparece()
		"brota":
			if at > 0.45:
				_troca("segue")
		"pula":
			var u := clampf(at / _dura, 0.0, 1.0)
			var v := clampf((u - 0.18) / 0.64, 0.0, 1.0)
			p = _de.lerp(_ate, v)
			z = 18.0 * _salto * sin(PI * v)
			if _fez == 0 and v >= 1.0:                  # tocou o chão: amassa e solta uns respingos
				_fez = 1
				_estv -= 5.2
				_respinga(2 if _dura < 0.3 else 3)
			if u >= 1.0:
				z = 0.0
				_salto = 1.0
				_troca("segue")
				_segue(dt, j)                           # emenda um pulo no outro, sem parar no meio
		"ataca":
			_ataca()
		"controla":
			_controla()
		_:
			_segue(dt, j)


func _segue(dt: float, j: Vector2) -> void:
	if mina.ocupada() or craft.ocupada():
		return
	var d := p.distance_to(j)
	if d > LONGE:
		_troca("some")
		return
	if _cdc <= 0.0 and nivel >= CONTROLE_NIVEL and jin.special == false:
		_cdc = 0.5
		_domina = _escolhe_slimes()
		if not _domina.is_empty():
			_cdc = CONTROLE_RECARGA
			_troca("controla")
			return
	if _cd <= 0.0 and jin.special == false:
		_alvo = _acha(p)
		if _alvo != null:
			_cd = RECARGA * (0.9 if nivel > 15 else 1.0)
			_troca("ataca")
			return
		_cd = 0.25
	if _vai_buscar():
		return
	var perto := 68.0
	if d > perto:
		# próximo ponto do rasto do Jin, um pulo de cada vez
		var melhor := 0
		for i in _rasto.size():
			if p.distance_to(_rasto[i]) < p.distance_to(_rasto[melhor]):
				melhor = i
		var passo := clampf(d * 0.42, 44.0, 150.0)
		var i := melhor
		while i < _rasto.size() - 1 and p.distance_to(_rasto[i]) < passo:
			i += 1
		for k in melhor + 1 if melhor > 0 else 0:
			_rasto.pop_front()
			i -= 1
		var al: Vector2 = _rasto[maxi(0, i)] if not _rasto.is_empty() else j
		if al.distance_to(j) < perto * 0.8:
			al = j + (p - j).normalized() * perto * 0.82
		var v := (al - p).limit_length(passo)
		_de = p
		_ate = p + v
		_dura = clampf(0.46 - d * 0.0006, 0.24, 0.42)
		_olha(v)
		_troca("pula")
		_roda = 0
		_no_lugar = 0
		_parado = 0
		_mimo = 2.6
		if GameAudio.current and GameAudio.current.gate("albipulo", 1, 0.25, 0.2):
			_som(420, 640, 0.07, 0.012)
		return
	if _roda == 0 and _no_lugar == 0:
		_olha(j - p)
	_mimo -= dt                                       # o Jin parou: ela fica inquieta
	if jin.moving:
		_roda = 0
		_mimo = maxf(_mimo, 2.2)
	elif _roda > 0:                                   # roda aos pulinhos em volta dele
		_roda -= 1
		_ang += _sentido * TAU / 7.0
		var q := j + Vector2(cos(_ang) * 60.0, sin(_ang) * 40.0)
		if jin._blocked(q.x, q.y):                    # tem parede: volta para o outro lado
			_sentido = -_sentido
			_ang += _sentido * TAU / 7.0
			return
		_de = p
		_ate = q
		_dura = 0.34
		_salto = 1.25
		_olha(_ate - p)
		_troca("pula")
		if _roda == 3 and _fala.is_empty():
			fala("", _humor(), 1.9)
	elif _mimo <= 0.0:
		_parado += 1
		match randi() % 4:
			0, 1:                                      # dá uma ou duas voltas
				_roda = 7 if randf() < 0.6 else 14
				_ang = ((p - j) / Vector2(60, 40)).angle()
				_sentido = 1.0 if randf() < 0.5 else -1.0
				_mimo = randf_range(4.0, 8.0)
			2:                                         # pulinhos no lugar, cada vez mais altos
				_no_lugar = 3
				_mimo = randf_range(4.0, 7.5)
				fala("", _humor(), 1.9)
			_:                                         # só conversa
				_estv += 2.6
				_mimo = randf_range(3.5, 7.0)
				fala("", _humor(), 2.1)
	elif _no_lugar > 0:
		_no_lugar -= 1
		_de = p
		_ate = p
		_dura = 0.36
		_salto = 1.9 - 0.4 * _no_lugar
		_troca("pula")


# o que ela está sentindo agora, em emojis
func _humor() -> Array:
	var s := _sala_jin()
	var op: Array = [["feliz"], ["riso"], ["amor"], ["musica"], ["pisca"], ["lingua"], ["feliz", "estrela"], ["oi"]]
	if mon.vitals and float(mon.vitals.v.hp) < 35.0:      # o Jin está machucado
		return [["opa", "pocao"], ["chora", "amor"], ["pocao"]].pick_random()
	if mon.list.any(func(m): return not m.dead and not m.has("aliada") and Vector2(m.x, m.y).distance_to(p) < 420.0):
		op = [["bravo"], ["raiva", "espada"], ["olhos"], ["bravo", "escudo"]]
	elif s.begins_with("gruta"):
		op.append_array([["olhos"], ["segredo"], ["fantasma"], ["uau"], ["pensa"]])
		if _gruta().s == s and (_gruta().raso(p + Vector2(60, 0)) or _gruta().raso(p - Vector2(60, 0))):
			op.append_array([["peixe"], ["peixe", "uau"]])
	elif s == "reino" or s == "loja":
		op.append_array([["pao"], ["torta"], ["oi", "gato"], ["coroa"], ["musica", "musica"], ["leite"]])
	elif s == "":
		op.append_array([["flor"], ["borboleta"], ["coelho"], ["sol" if mon.night < 0.5 else "lua"]])
	if mon.night > 0.7 and not s.begins_with("gruta"):
		op.append_array([["sono"], ["sono", "lua"]])
	if _parado > 4:                                   # cansou de esperar
		op.append_array([["corre"], ["corre", "riso"], ["sono"], ["suor"]])
	return op.pick_random()


# moedas e itens no chão: vai aos pulos, engole e volta. Devolve true se está ocupada com isso
func _vai_buscar() -> bool:
	var lo: Loot = Loot.current
	if lo == null or jin.special or mon.gelo.em_luta():
		return false
	var r: Array = lo.pega_albi(p, 24.0 + 6.0 * hab.grau("ima"))
	if int(r[0]) > 0 or int(r[1]) > 0:
		_tenta = 0
		if _fala.is_empty():
			fala("", ["moeda" if int(r[1]) == 0 else "legal"], 1.0)
	var c = lo.perto_da_albi(p, hab.alcance_busca())
	if c == null:
		_busca = null
		return false
	if not is_same(c, _busca):
		_busca = c
		_tenta = 0
	_tenta += 1
	var q := Vector2(c.x, c.y)
	var v := q - p
	var livre: bool = _tenta < 14
	for k in range(1, int(v.length() / 16.0) + 1):      # nada de atravessar parede ou lagoa
		var o := p + v.normalized() * 16.0 * k
		if o.distance_to(q) > 14.0 and jin._blocked(o.x, o.y):
			livre = false
	if not livre:
		c.nao = true                                  # essa ela não alcança: fica para o Jin
		return false
	_de = p
	_ate = p + v.limit_length(96.0)
	_dura = 0.24
	_olha(v)
	_troca("pula")
	_mimo = 6.0
	return true


# quem está brigando com o Jin, do mais perto ao mais longe
func _acha(de: Vector2):
	var mel = null
	var dm := float(fase()[4])
	for m in mon.list:
		if m.dead or m.get("gone", false) or m.has("surra") or m.has("aliada") or m.get("recua", false):
			continue
		var T: Dictionary = Monsters.MON_T[m.t]
		var briga: bool = float(m.prov) > 0.0 or m.st in ["chase", "attack", "slam", "mag", "garra", "golpe", "ruge", "rola"]
		if T.get("mestre", false) or T.get("boss", false):
			briga = not m.st in ["nasce", "intro", "ruge"]
		if not briga:
			continue
		var d := de.distance_to(Vector2(m.x, m.y))
		if d < dm and Vector2(m.x, m.y).distance_to(jin.global_position) < 620.0:
			dm = d
			mel = m
	return mel


func _ataca() -> void:
	if _alvo == null or _alvo.get("gone", false):
		_troca("segue")
		return
	var q := Vector2(_alvo.x, _alvo.y)
	if at < 0.3:
		_olha(q - p)
	if _fez == 0 and at > 0.20 and hab.mais_tentaculos(int(fase()[5])) > 0 and _cdt <= 0.0:      # os espinhos crescem e mergulham na terra
		_cdt = RECARGA_TENTACULO
		_tentaculos(q)
	if _fez == 0 and at > 0.34:
		_fez = 1
		var n: int = fase()[3]
		var a := (q - p).angle()
		for k in n:
			_brasa(a + (k - (n - 1) / 2.0) * 0.24)
		_som(1250, 520, 0.12, 0.035)
		if randf() < 0.12 * hab.grau("gota2"):       # Gota Dupla: outra leva na mesma hora
			_fez = 2
	if _fez == 2 and at > 0.52:
		_fez = 3
		_estv += 2.0
		for k in int(fase()[3]):
			_brasa((q - p).angle() + (k - (int(fase()[3]) - 1) / 2.0) * 0.24)
		_som(1400, 620, 0.12, 0.035)
	if at > 0.68:
		_alvo = null
		_troca("segue")


# ============================================================ Controle
# só vale a pena se sobrar alguém para elas atacarem
func _escolhe_slimes() -> Array:
	var sl: Array = []
	var outros := 0
	for m in mon.list:
		if m.dead or m.get("gone", false) or m.has("surra") or m.has("aliada") or m.get("recua", false) or float(m.born) < 1.0:
			continue
		var d := p.distance_to(Vector2(m.x, m.y))
		if d > CONTROLE_ALCANCE * 1.3:
			continue
		if m.t in SLIMES and d < CONTROLE_ALCANCE:
			sl.append(m)
		else:
			outros += 1
	if sl.size() + outros < 2 or _acha(p) == null:      # precisa haver briga
		return []
	sl.sort_custom(func(a, b): return a.hpMax > b.hpMax)      # as mais fortes primeiro
	return sl.slice(0, hab.quantas() if outros > 0 or sl.size() > hab.quantas() else sl.size() - 1)


func _controla() -> void:
	if _fez == 0 and at > 0.32:
		_fez = 1
		_estv += 4.0
		_som(520, 1560, 0.5, 0.05)
		hab._anel(p, 1.5)
		hab._brota("hab/controle", p + Vector2(0, 1), 24.0, 84.0, 0.35, 0.0)
		main.hud_node.toast("Albi usou Controle!", true)
		for m in _domina:                             # um caroço de luz voa até cada uma
			var c := Sprite2D.new()
			var r: Array = _D.f.m4[0]
			c.texture = _folha()
			c.region_enabled = true
			c.region_rect = Rect2(r[0], r[1], r[2], r[3])
			c.scale = Vector2.ONE * 0.5
			c.modulate = Color(1.3, 1.25, 1.4)
			mon.ysort.add_child(c)
			var de := p + Vector2(0, -26)
			var tw := c.create_tween()
			tw.tween_method(func(u: float):
				c.position = de.lerp(Vector2(m.x, m.y - float(m.markZ) * 0.5), u) + Vector2(0, -46.0 * sin(PI * u)), 0.0, 1.0, 0.42)
			tw.tween_callback(func():
				c.queue_free()
				_toma(m))
	if at > 0.75:
		_domina = []
		_troca("segue")


func _toma(m: Dictionary) -> void:
	if m.dead or m.get("gone", false) or not m.has("node") or not is_instance_valid(m.node):
		return
	var s := Node2D.new()                             # argola com o tempo que falta e o carocinho da Albi por cima
	s.z_index = 3
	s.draw.connect(func():
		if not m.has("aliada"):
			return
		var f := clampf(float(m.aliada.t) / hab.dura(), 0.0, 1.0)
		var o := Vector2(0, -float(m.markZ) - 24.0 + 2.5 * sin(t * 4.0))
		s.draw_circle(o, 9.5, Color(0.20, 0.17, 0.42, 0.9))
		s.draw_arc(o, 8.0, -PI / 2.0, -PI / 2.0 + TAU * f, 28, Color(0.80, 0.76, 1.0), 2.4, true)
		s.draw_texture_rect(Habil.arte("hab/controle"), Rect2(o - Vector2(7.5, 7.5), Vector2(15, 15)), false))
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.node.add_child(s)
	m.aliada = {"t": hab.dura(), "no": s, "alvo": null, "cd": 0.2, "foi": false}
	m.st = "wander"
	m.prov = 0.0
	if Vfx.current:
		Vfx.current.spawn("spawnPop", m.x, m.y, 10, {"sc": 1.2, "add": true})


# o quadro de uma slime aliada (monsters.gd chama). Devolve true: a cabeça dela é a Albi
func aliada(m: Dictionary, dt: float) -> bool:
	var s: Dictionary = m.aliada
	var T: Dictionary = Monsters.MON_T[m.t]
	s.t = float(s.t) - dt
	if is_instance_valid(s.no):
		s.no.queue_redraw()
	if s.t <= 0.0:                                    # acabou: volta a ser ela mesma, meio tonta
		if is_instance_valid(s.no):
			s.no.queue_free()
		m.erase("aliada")
		m.st = "wander"
		mon.atordoa(m, 0.8)
		return false
	m.hurtT = 0.0
	s.cd = float(s.cd) - dt
	var q := Vector2(m.x, m.y)
	var a = s.alvo
	if a == null or a.dead or a.get("gone", false) or a.has("aliada") or q.distance_to(Vector2(a.x, a.y)) > 560.0:
		a = null
		var dm := 480.0
		for x in mon.list:
			if x.dead or x.get("gone", false) or x.has("aliada") or x.has("surra") or x.get("recua", false):
				continue
			var d := q.distance_to(Vector2(x.x, x.y))
			if d < dm:
				dm = d
				a = x
		s.alvo = a
	var fim: Vector2 = Vector2(a.x, a.y) if a != null else jin.global_position
	var v := fim - q
	var r: float = (float(T.r) + float(Monsters.MON_T[a.t].r)) * 0.62 + 14.0 if a != null else 120.0
	if m.an == T.a.attack:
		var al := mon.anim_len(m, T.a.attack)
		if not s.foi and m.at > al * float(T.hitAt):
			s.foi = true
			if a != null and v.length() < r + 34.0:
				var u := v.normalized()
				mon.damage(a, maxf(DANO * 2.4 * (1.0 + DANO_NIVEL * (_lv() - 1)), float(m.hpMax) * 0.12), u.x, u.y, 90.0, "albi")
		if m.at >= al:
			s.cd = float(T.atkCd) * 0.6
			mon.set_anim(m, T.a.idle)
		return true
	m.fx = v.x
	m.fy = v.y
	if v.length() > r:
		mon.set_anim(m, T.a.chase)
		var g := v.normalized() * float(T.chase) * 1.45 * dt
		mon.move(m, g.x, g.y)
	elif a != null and s.cd <= 0.0:
		s.foi = false
		m.at = 0.0
		mon.set_anim(m, T.a.attack)
		m.at = 0.0
	else:
		mon.set_anim(m, T.a.idle)
	return true


func _tentaculos(alvo: Vector2) -> void:
	var n: int = hab.mais_tentaculos(int(fase()[5]))
	var gt: int = hab.grau("tent")
	var a := (alvo - p).angle()
	for k in n:
		var x := Tentaculo.new()
		var b := a + (k - (n - 1) / 2.0) * 0.75
		x.dona = self
		x.mon = mon
		x.alvo = _alvo
		x.de = p
		x.q = p + Vector2.from_angle(b) * Vector2(1, 0.7) * 54.0
		x.lado = 1.0 if k % 2 == 0 else -1.0
		x.cerca = TAU * (k + 0.25) / n + randf_range(-0.25, 0.25)
		x.passo = k * 1.9
		x.dano = DANO * DANO_TENTACULO * (1.0 + 0.2 * gt) * (1.0 + 0.15 * Habil.Nuc.forca("martelo")) * (1.0 + DANO_NIVEL * (_lv() - 1))
		x.vel = 250.0 + 40.0 * k * 0.5 + float(fase()[4]) * 0.12
		x.folego = 1.4 + float(fase()[4]) / 300.0
		x.vezes = maxi(1, int(fase()[6]))
		x.alto = (80.0 + 4.0 * float(fase()[5])) * (1.0 + 0.09 * gt + 0.06 * Habil.Nuc.forca("martelo")) * randf_range(0.88, 1.08)
		mon.ysort.add_child(x)
	_som(240, 120, 0.2, 0.05)


# gota de âmbar: sai do corpo como um tiro
func _brasa(a: float) -> void:
	var no := Sprite2D.new()                          # a gota do ícone, com o rastro dela
	no.texture = Habil.arte("gota")
	no.offset = Vector2(-no.texture.get_width() * 0.18, 0)
	no.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	no.scale = Vector2.ONE * 0.1
	no.rotation = a
	mon.ysort.add_child(no)
	_brasas.append({"no": no, "p": p + Vector2.from_angle(a) * 16.0, "z": 20.0, "a": a, "v": float(fase()[4]) * 1.12 / VEL_GOTA, "alvo": _alvo, "r": 0.0})


func _anda_brasas(dt: float) -> void:
	for i in range(_brasas.size() - 1, -1, -1):
		var b: Dictionary = _brasas[i]
		b.v -= dt
		var m = b.alvo
		if m != null and not m.dead and not m.get("gone", false):      # curva um pouco para o alvo
			b.a = rotate_toward(b.a, (Vector2(m.x, m.y) - b.p).angle(), dt * 3.4)
		b.p += Vector2.from_angle(b.a) * VEL_GOTA * dt
		b.no.position = b.p + Vector2(0, -b.z)
		b.no.rotation = b.a
		b.r += dt
		var ch := minf(1.0, b.r / 0.12)                # nasce pequena e se estica no voo, tremendo como geleia
		b.no.scale = Vector2(1.0 + 0.10 * sin(b.r * 26.0), 1.0 - 0.10 * sin(b.r * 26.0)) * GOTA_PX / b.no.texture.get_width() * (0.35 + 0.65 * ch) * Vector2(0.55 + 0.45 * ch, 1.0)
		var foi: bool = b.v <= 0.0
		for x in mon.list:
			if foi or x.dead or x.has("surra") or x.has("aliada"):
				continue
			var T: Dictionary = Monsters.MON_T[x.t]
			if Vector2(x.x - b.p.x, (x.y - b.p.y) * 1.3).length() < float(T.r) * 0.62 + 10.0:
				var u := Vector2.from_angle(b.a)
				mon.damage(x, DANO * (1.0 + DANO_NIVEL * (_lv() - 1)), u.x, u.y, 40.0, "albi")
				hab.acertou(x, b.p)
				foi = true
		if foi:
			if Vfx.current:
				Vfx.current.spawn("hitSpark", b.p.x, b.p.y, b.z, {"sc": 0.6, "add": true})
			b.no.queue_free()
			_brasas.remove_at(i)


# ela ganha a mesma experiência que o Jin. Perto do nível dele, cada nível dela custa o dobro (ele sobe 4, ela sobe 2);
# quanto mais atrás ela está, mais barato fica, para alcançar o Jin e acompanhar.
func custo() -> float:
	var atras := _lv() - nivel
	var k := 2.0 if atras <= 2 else (remap(atras, 2, 10, 2.0, 1.0) if atras < 10 else maxf(0.35, remap(atras, 10, 30, 1.0, 0.35)))
	return k * Levels.need(nivel)


func ganha_xp(g: float) -> void:
	if not tem or nivel >= Levels.MAXLV:
		return
	var era := nivel
	var antes: String = fase()[1]
	while g > 0.0 and nivel < Levels.MAXLV:
		var falta := custo() * (1.0 - xp)
		if g < falta - 0.01:
			xp += g / custo()
			break
		g -= falta
		xp = 0.0
		nivel += 1
	if nivel > era:
		_cresceu(era, antes)
	_salva()


func cresce() -> void:                              # um nível de presente (testes)
	var antes: String = fase()[1]
	nivel += 1
	_cresceu(nivel - 1, antes)
	_salva()


func _cresceu(era: int, antes: String) -> void:
	fala("", ["estrela"], 1.8)
	_estv += 3.0
	if mon.floats:
		mon.floats.lvl_float("Albi · nível %d" % nivel, Color("#fff3cf"), p.x, p.y - 60.0, false)
	if era < CONTROLE_NIVEL and nivel >= CONTROLE_NIVEL:
		main.hud_node.toast("Albi aprendeu Controle! Ela domina até duas slimes por 20 segundos.", true)
		_cdc = 1.0
		_som(520, 2080, 0.7, 0.08)
	elif fase()[1] != antes:                          # mudou de fase
		main.hud_node.toast("Albi evoluiu para %s!" % fase()[1], true)
		_som(660, 1760, 0.5, 0.07)
		hab._anel(p, 1.6)


# ============================================================ desenho
func _folha() -> Texture2D:
	if _tx == null:
		_tx = load("res://assets/albi/albi.webp")
	return _tx


func _olha(v: Vector2) -> void:
	if v.length() < 1.0:
		return
	var k := Monsters.dir8(v.x, v.y)
	var antes := vista * 2 + int(esp)
	esp = k >= 5
	vista = [4, 3, 2, 1, 0, 1, 2, 3][k]
	if antes != vista * 2 + int(esp) and estado != "pula":      # virou: dá uma balançadinha
		_estv += 1.1


func _pose() -> String:
	match estado:
		"mina":
			match mina.passo:
				"mira": return "p1"
				"salto": return "p3" if mina.pt < 0.36 else "p4"
				"cospe": return "a1" if mina.pt < 0.20 else ("a2" if mina.pt < 0.34 else ("a4" if mina.pt < 0.52 else ("a7" if mina.pt < 0.66 else "p0")))
			return "p0"
		"craft":
			return "p3" if craft.passo == "chega" and craft.pt < 0.36 else ("p4" if craft.passo == "chega" else ("a2" if craft.passo == "come" and fmod(t, 0.20) < 0.09 else ("a7" if craft.passo == "cospe" and craft.pt < 0.45 else "p0")))
		"some": return "m%d" % clampi(int(at / 0.5 * 6.0), 0, 5)
		"brota": return "m%d" % clampi(5 - int(at / 0.45 * 6.0), 0, 5)
		"pula":
			var u := at / _dura
			return "p1" if u < 0.09 else ("p2" if u < 0.18 else ("p3" if u < 0.82 else "p4"))
		"ataca":                                      # agacha, os espinhos nascem, brilha, cospe, recolhe
			var v := 0.0
			for q in [[0.06, "a1"], [0.08, "a2"], [0.05, "a3"], [0.13, "a4"], [0.12, "a5"], [0.09, "a6"], [0.08, "a7"]]:
				v += q[0]
				if at < v:
					return q[1]
			return "a8"
		"controla": return "a1" if at < 0.12 else ("a2" if at < 0.30 else ("p3" if at < 0.5 else "a8"))
		"surra":
			if _apanha > 0.0:
				return "m3" if _apanha > 0.24 else "m2"
			return "m2" if int(t * 5.0) % 4 == 0 else "m1"      # encolhida
	return "p0"


# mola do corpo: responde à velocidade e aos trancos e volta balançando
func _gelatina(dt: float) -> void:
	var d := minf(dt, 0.033)
	var v := (p - _pp) / maxf(dt, 0.001)
	var vz := (z - _zz) / maxf(dt, 0.001)
	if p.distance_to(_pp) > 300.0:                    # mudou de lugar de uma vez
		v = Vector2.ZERO
		vz = 0.0
	_pp = p
	_zz = z
	_vel = _vel.lerp(v, 1.0 - exp(-d * 14.0))
	var quer := clampf(absf(vz) * 0.0016 + (0.05 if z > 2.0 else 0.0), 0.0, 0.24)      # no ar estica
	if estado == "pula" and at < _dura * 0.18:
		quer = -0.20                                  # agacha antes de pular
	elif estado == "ataca":
		quer = -0.16 if at < 0.16 else (0.14 if at < 0.44 else 0.0)
	for k in 2:
		_estv += ((quer - _est) * 260.0 - _estv * 13.0) * d * 0.5
		_est += _estv * d * 0.5
		_incv += ((clampf(_vel.x * 0.0011, -0.24, 0.24) - _inc) * 190.0 - _incv * 11.0) * d * 0.5
		_inc += _incv * d * 0.5
	_est = clampf(_est, -0.38, 0.38)
	_inc = clampf(_inc, -0.36, 0.36)


# gotinhas claras que saltam do corpo
func _respinga(n: int) -> void:
	for k in n:
		var g := Sprite2D.new()
		g.texture = _somb.texture
		g.modulate = Color(6.0, 6.2, 7.0, 0.85)       # a mesma bolinha macia, clareada
		g.scale = Vector2.ONE * randf_range(0.05, 0.09)
		g.position = p + Vector2(randf_range(-8, 8), -3)
		mon.ysort.add_child(g)
		var a := Vector2(randf_range(-17, 17), randf_range(-3, 5))
		var tw := g.create_tween()
		tw.tween_method(func(u: float):
			g.position = g.get_meta("o") + a * u + Vector2(0, -14.0 * sin(PI * u)), 0.0, 1.0, 0.26)
		g.set_meta("o", g.position)
		tw.tween_callback(g.queue_free)


func _desenha() -> void:
	global_position = p
	var e := tamanho() * 1.0
	var n := _pose()
	var chave := "%s%d%s" % [n, vista, esp]
	if chave != _pose_ant:                            # guarda o quadro que sai, para dissolver
		_ant.texture = _spr.texture
		_ant.region_rect = _spr.region_rect
		_ant.offset = _spr.offset
		_ant.modulate.a = 0.85
		_ant.set_meta("lado", signf(_spr.scale.x))
		_pose_ant = chave
	var r: Array = _D.f[n][vista]
	var es := -1.0 if esp else 1.0
	var ex := 1.0
	var ey := 1.0
	if estado in ["segue", "espera", "conhece"]:      # respira e balança a pontinha
		ey = 1.0 + 0.040 * sin(t * 3.6)
		ex = 1.0 - 0.028 * sin(t * 3.6)
	ey *= 1.0 + _est
	ex *= 1.0 / sqrt(1.0 + _est)                      # o volume não muda
	_spr.texture = _folha()
	_spr.region_rect = Rect2(r[0], r[1], r[2], r[3])
	_spr.offset = -Vector2(r[4], r[5])
	e *= 1.0 + 0.30 * mina.gordo                      # cheinha depois de comer
	_spr.scale = Vector2(e * es * ex, e * ey)
	_spr.position = Vector2(0, -z)
	_spr.modulate = Color(0.80, 0.79, 0.78) if _sala_jin() == "cabana" else Color.WHITE      # perto do fogo ela estourava no branco
	if mina.tinta > 0.0:                              # com a cor do que comeu
		_spr.modulate *= Color.WHITE.lerp(mina._cor, mina.tinta)
	_spr.skew = -(_inc + (0.035 * sin(t * 2.3) if estado in ["segue", "espera", "conhece"] else 0.0)) * es
	if estado == "surra":
		if _apanha > 0.0:
			_spr.position += _de * (_apanha / 0.42) + Vector2(sin(t * 70.0) * 1.8, 0)
			_spr.modulate = Color(1.35, 1.0, 0.95)
		else:
			_spr.position.x += sin(t * 34.0) * 0.7        # treme de medo
	_ant.modulate.a = maxf(0.0, _ant.modulate.a - get_process_delta_time() * 11.0)
	_ant.visible = _ant.modulate.a > 0.01 and _ant.texture != null
	_ant.scale = Vector2(absf(_spr.scale.x) * float(_ant.get_meta("lado", 1.0)), _spr.scale.y)
	_ant.position = _spr.position
	_ant.skew = _spr.skew
	var ra := 90.0 * e * (1.0 - 0.012 * z) * (1.0 - 0.5 * _est)
	_somb.scale = Vector2(ra, ra * 0.42) / 64.0 * (0.35 if estado in ["some", "brota"] and at > 0.3 else 1.0)
	_somb.position = Vector2(0, 1)


func _desenha_balao() -> void:
	if _fala.is_empty():
		return
	_papo._desenha_balao(Vector2(0, -z - 52.0), _fala.txt, _fala.es, t - float(_fala.t0), float(_fala.fim) - t)


# ela é clarinha: acende um pouco o chão da caverna
func luz(it: Interior, focos: Array) -> void:
	if not visible:
		return
	var c := p + Vector2(0, -20.0 - z)
	it._brilho(it.torre._clara, c, 84, 68, Color(1.0, 0.97, 0.86, 0.06))
	focos.append([c, 165.0, 0.55])
	for b in _brasas:
		it._brilho(it.torre._rad, b.no.position, 44, 40, Color(1, 1, 1, 0.5))
		focos.append([b.no.position, 90.0, 0.5])
