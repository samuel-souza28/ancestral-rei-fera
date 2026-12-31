class_name Passivas
extends Node
# As 50 passivas do Jin (documento "Árvore de Passivas do Jin", sobre o ANC-GAME-PROGRESSION-001): quatro ramos de dez,
# seis pontes e quatro do Sangue Feral. 1 ponto por nível; a maestria (a décima) custa 3. Aqui ficam a lista, os pontos e os
# efeitos que têm vida própria (fogo no chão, queimadura, sequência de golpes, barreira); os números simples são lidos por
# levels, vitals, monsters, fire_magic, feral e player com Passivas.tem(id).

const FILE := "user://passivas.json"
const RAMOS := {
	"m": ["Magia", Color("#ff9a3c")], "f": ["Força", Color("#ff6a45")], "a": ["Agilidade", Color("#5fe0c0")],
	"k": ["Artes Marciais", Color("#b9d6ff")], "p": ["Ponte", Color("#ffe6b0")], "s": ["Sangue Feral", Color("#ffc940")]}
# id: [nome, efeito, linha e coluna do ícone]
const LISTA := {
	"m1": ["Chama Interior", "Bolas de fogo causam 6% mais dano.", 0, 0],
	"m2": ["Fonte de Mana", "+20 de mana máxima.", 0, 1],
	"m3": ["Respiração Arcana", "A mana volta 20% mais rápido.", 0, 2],
	"m4": ["Palavra Firme", "O tiro sai 15% mais rápido.", 0, 3],
	"m5": ["Brasa Persistente", "O inimigo atingido pela bola de fogo queima por 3 segundos.", 0, 4],
	"m6": ["Esfera Guardiã", "O Ignis aceso queima quem encosta nele.", 0, 5],
	"m7": ["Faísca Dupla", "15% de chance de sair uma segunda bola.", 0, 6],
	"m8": ["Explosão Ampla", "A explosão também fere os inimigos em volta.", 0, 7],
	"m9": ["Economia Arcana", "As habilidades gastam 12% menos mana.", 0, 8],
	"m10": ["Ignis Ancestral", "A cada cinco tiros, um sai gigante, com o triplo da força.", 0, 9],
	"f1": ["Punho de Mana", "Golpes físicos causam 6% mais dano.", 1, 0],
	"f2": ["Sangue Quente", "+25 de vida máxima.", 1, 1],
	"f3": ["Pele de Pedra", "Recebe 6% menos dano.", 1, 2],
	"f4": ["Impacto de Âmbar", "Os golpes empurram 25% mais longe.", 1, 3],
	"f5": ["Quebra-Guarda", "20% mais dano em inimigos com a vida cheia.", 1, 4],
	"f6": ["Fôlego de Gaia", "Depois de um golpe, a vida começa a voltar 2 segundos antes.", 1, 5],
	"f7": ["Fúria Ardente", "Com menos de 35% de vida, causa 15% mais dano.", 1, 6],
	"f8": ["Escudo de Mana", "15% do dano recebido sai da mana, e não da vida.", 1, 7],
	"f9": ["Terremoto Arcano", "Cair de um pulo empurra os inimigos em volta.", 1, 8],
	"f10": ["Coração de Titã", "Com a vida quase no fim, uma barreira protege por 4 segundos. Uma vez por minuto.", 1, 9],
	"a1": ["Passos de Vento", "Anda e corre 4% mais rápido.", 2, 0],
	"a2": ["Reflexo Arcano", "+3% de chance de esquivar.", 2, 1],
	"a3": ["Salto de Mana", "Pula 12% mais alto.", 2, 2],
	"a4": ["Mãos Velozes", "As habilidades recarregam 5% mais rápido.", 2, 3],
	"a5": ["Olho da Coruja", "+4% de chance de acerto crítico.", 2, 4],
	"a6": ["Passo sobre as Águas", "A água rasa quase não atrasa mais.", 2, 5],
	"a7": ["Vento a Favor", "Depois de esquivar, corre 15% mais rápido por 2 segundos.", 2, 6],
	"a8": ["Sombra Leve", "Os monstros só percebem o Jin mais de perto.", 2, 7],
	"a9": ["Rastro de Chamas", "Correr deixa fogo no chão, que fere quem segue.", 2, 8],
	"a10": ["Passo Etéreo", "Do começo ao fim do pulo, nenhum golpe acerta o Jin.", 2, 9],
	"k1": ["Postura do Lobo", "Garras, Punhos e Pisadas causam 5% mais dano.", 3, 0],
	"k2": ["Corrente de Golpes", "Cada acerto seguido soma 3% de dano, até 15%.", 3, 1],
	"k3": ["Palma de Mana", "Cada golpe que acerta devolve 1 de mana.", 3, 2],
	"k4": ["Equilíbrio", "O Jin se recupera 20% mais rápido de um golpe.", 3, 3],
	"k5": ["Contra-Ataque", "Depois de ser atingido, o próximo golpe causa 20% mais dano.", 3, 4],
	"k6": ["Respiração de Combate", "Derrotar um inimigo devolve 4% da vida.", 3, 5],
	"k7": ["Punho em Brasa", "15% de chance de o golpe queimar o inimigo.", 3, 6],
	"k8": ["Meditação", "Parado por 2 segundos, a mana volta em dobro.", 3, 7],
	"k9": ["Golpe Preciso", "O acerto crítico passa de 1,5 para 1,7 vez o dano.", 3, 8],
	"k10": ["Dança do Lobo Ancestral", "O terceiro acerto seguido solta uma onda de luar em volta do Jin.", 3, 9],
	"pmf": ["Martelo de Fogo", "As Pisadas Relâmpago deixam o chão queimando.", 4, 0],
	"pma": ["Vento Flamejante", "As bolas de fogo voam 20% mais rápido.", 4, 1],
	"pmk": ["Aura de Ignis", "Com o Ignis aceso, os golpes causam 10% mais dano.", 4, 2],
	"pfa": ["Avalanche", "Golpe dado logo depois de correr causa 20% mais dano.", 4, 3],
	"pfk": ["Casca de Âmbar", "O Jin não cambaleia enquanto usa uma habilidade.", 4, 4],
	"pak": ["Mil Punhos", "Os Punhos Escaldantes acertam uma vez a mais, com metade da força.", 4, 5],
	"s1": ["Sangue do Primeiro Rei", "As habilidades ferais causam 8% mais dano.", 4, 6],
	"s2": ["Olhos de Leão", "O Olhar Feral recarrega 20% mais rápido.", 4, 7],
	"s3": ["Chamado da Lua", "À noite, a mana volta 30% mais rápido.", 4, 8],
	"s4": ["Rei Fera", "+2 em todos os atributos.", 4, 9]}
const PONTES := {"pmf": ["m", "f"], "pma": ["m", "a"], "pmk": ["m", "k"], "pfa": ["f", "a"], "pfk": ["f", "k"], "pak": ["a", "k"]}
const NA_PONTE := 4
const FISICO := {"garras": 1, "pisadas": 1, "punhos": 1, "rugido": 1}

static var current: Passivas = null

var tidas := {}
var main: Node
var player: Node2D
var levels: Levels
var fire: FireMagic
var monsters: Monsters
var vitals: Vitals
var feral: Feral
var t := 0.0
var seq := 0                      # acertos seguidos
var seq_ate := 0.0
var contra := false
var correu := -9.0
var vento := 0.0
var barreira := 0.0
var el = null                     # poderes.gd: a Árvore Elemental em jogo
var barreira_cd := 0.0
var tiros := 0
var ondas: Array = []             # ondas de luar que se abrem no chão
var fogos: Array = []             # {x, y, t, vida}
var _golpe_f := -1                # quadro do último golpe: vários alvos contam uma vez
var _passo := Vector2.INF
var _onda := false
var _chao: Node2D
var _aura: Node2D


static func tem(id: String) -> bool:
	return current != null and current.tidas.has(id)


func _ready() -> void:
	current = self
	var j = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if j is Dictionary and j.get("tem") is Array:
		for id in j.tem:
			if LISTA.has(id):
				tidas[id] = true
	_chao = Node2D.new()
	_chao.z_index = -11
	Torre._soma(_chao)
	_chao.draw.connect(_desenha_chao)
	add_child(_chao)
	_aura = Node2D.new()
	_aura.z_index = 9
	Torre._soma(_aura)
	_aura.draw.connect(_desenha_aura)
	add_child(_aura)
	if player and player.has_signal("landed"):
		player.landed.connect(_caiu)


func _exit_tree() -> void:
	if current == self:
		current = null


func grava() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"tem": tidas.keys()}))


# ---------------------------------------------------------------- pontos e caminho
static func ramo(id: String) -> String:
	return id.substr(0, 1)


static func custo(id: String) -> int:
	return 3 if id in ["m10", "f10", "a10", "k10", "s4"] else 1


func gastos() -> int:
	var n := 0
	for id in tidas:
		n += custo(id)
	return n


func pontos() -> int:
	return maxi(0, (levels.upadas() if levels else 1) - gastos() - (el.el.gasto() + el.el.troca if el != null and el.el != null else 0))


func no_ramo(r: String) -> int:
	var n := 0
	for id in tidas:
		if ramo(id) == r:
			n += 1
	return n


# o que ainda falta para aprender ("" = caminho aberto; não olha os pontos)
func falta(id: String) -> String:
	if PONTES.has(id):
		var p: Array = PONTES[id]
		if no_ramo(p[0]) < NA_PONTE or no_ramo(p[1]) < NA_PONTE:
			return "Precisa de %d passivas em %s (%d) e em %s (%d)." % [NA_PONTE, RAMOS[p[0]][0], no_ramo(p[0]), RAMOS[p[1]][0], no_ramo(p[1])]
		return ""
	var n := int(id.substr(1))
	if ramo(id) == "s" and not (feral and feral.feral):
		return "Desperte o Sangue Feral no treino com o Lobo de Âmbar."
	if n > 1 and not tidas.has(ramo(id) + str(n - 1)):
		return "Aprenda antes: %s." % LISTA[ramo(id) + str(n - 1)][0]
	return ""


func pode(id: String) -> bool:
	return not tidas.has(id) and falta(id) == "" and pontos() >= custo(id)


func aprende(id: String) -> bool:
	if not pode(id):
		return false
	tidas[id] = true
	grava()
	if levels:
		levels._recalc()
	return true


func devolve() -> void:
	tidas.clear()
	if el != null:                    # sem as 50 passivas a Árvore Elemental fecha: os pontos dela voltam também
		el.el.refaz()
	fogos.clear()
	barreira = 0.0
	grava()
	if levels:
		levels._recalc()


func ha_escolha() -> bool:
	for id in LISTA:
		if pode(id):
			return true
	return false


# ---------------------------------------------------------------- golpes
# multiplicador do golpe do Jin (levels.atk); vida cheia do alvo é vista em monsters
func dano(kind: String) -> float:
	var x: float = el.dano(kind) if el != null else 1.0
	var fis := FISICO.has(kind)
	if kind == "fogo" and tidas.has("m1"):
		x *= 1.06
	if fis:
		if tidas.has("f1"):
			x *= 1.06
		if tidas.has("k1") and kind != "rugido":
			x *= 1.05
		if tidas.has("s1"):
			x *= 1.08
		if tidas.has("pmk") and fire and fire.torch.on:
			x *= 1.10
	if not fis and kind != "fogo":
		return x
	if tidas.has("f7") and vitals and vitals.v.hp < vitals.mx.hp * 0.35:
		x *= 1.15
	if tidas.has("k2") and t < seq_ate:
		x *= 1.0 + 0.03 * mini(5, seq)
	if contra and tidas.has("k5"):
		x *= 1.20
	if tidas.has("pfa") and t - correu < 1.0:
		x *= 1.20
	return x


# um golpe do Jin acertou (chamado por monsters.damage e pela onça)
func acertou(m: Dictionary, kind: String) -> void:
	if el != null:
		el.acertou(m, kind)
	var fis := FISICO.has(kind)
	if not fis and kind != "fogo":
		return
	if kind == "fogo" and tidas.has("m5"):
		queima(m)
	elif fis and tidas.has("k7") and randf() < 0.15:
		queima(m)
	var q := Engine.get_process_frames()
	if q == _golpe_f:
		return
	_golpe_f = q
	seq = seq + 1 if t < seq_ate else 1
	seq_ate = t + 3.0
	set_deferred("contra", false)
	if tidas.has("k3") and vitals:
		vitals.v.mp = minf(vitals.mx.mp, vitals.v.mp + 1.0)
	if tidas.has("k10") and seq % 3 == 0 and not _onda:
		_solta_onda.call_deferred()


func _solta_onda() -> void:
	_onda = true
	var P := player.global_position
	ondas.append({"p": P, "t": 0.0})
	fire.burst(P.x, P.y, 24, 30, "moon", 190, 0.6, 24)
	_em_volta(P, 150.0, func(m, d): monsters.damage(m, 1.2, d.x, d.y, 180.0, "luar"))
	if GameAudio.current:
		GameAudio.current.tone(784, 1175, 0.5, 0.05, "sine")
	_onda = false


func _em_volta(P: Vector2, raio: float, f: Callable) -> int:
	var n := 0
	if monsters == null:
		return 0
	for m in monsters.list.duplicate():
		if m.dead:
			continue
		var d := Vector2(m.x - P.x, m.y - P.y)
		if Vector2(d.x, d.y * 1.4).length() < raio + float(Monsters.MON_T[m.t].r):
			f.call(m, d.normalized() if d.length() > 0.1 else Vector2(1, 0))
			n += 1
	return n


# queimadura: três segundos, um pouco de dano por meio segundo, sem travar o monstro
func queima(m: Dictionary, s := 3.0) -> void:
	if m.has("aliada"):               # controlado pela Albi: não queima
		return
	m["brasa"] = maxf(float(m.get("brasa", 0.0)), s)


func _brasas(dt: float) -> void:
	if monsters == null:
		return
	for m in monsters.list.duplicate():
		var b: float = m.get("brasa", 0.0)
		if b <= 0.0 or m.dead:
			m.erase("el_q")
			continue
		m["brasa"] = b - dt
		var tq: float = float(m.get("brasa_t", 0.0)) + dt
		if randf() < dt * 22.0:
			fire.parts.append({"x": m.x + (randf() - 0.5) * 26, "y": m.y + 2.0, "z": float(m.z) + randf() * 34, "vx": 0.0, "vy": 0.0, "vz": 24 + randf() * 30, "life": 0.35, "age": 0.0, "col": "fire", "r": 1.3 + randf() * 1.3})
		if tq >= 0.5:
			tq = 0.0
			_fere(m, 0.10 * (levels.atk("fogo").m if levels else 1.0) * (2.0 if feral and feral.feral else 1.0) * (el.fraqueza(el.do_monstro(m), "brasa") if el != null else 1.0))
			if m.has("el_q") and el != null and not m.dead:                    # Brasa Viva
				_fere(m, el.forca(float(m.el_q), "fogo") * 0.5 * el.fraqueza(el.do_monstro(m), "brasa"))
		m["brasa_t"] = tq


# dano leve de fogo: só o último tira o monstro de combate do jeito normal
func _fere(m: Dictionary, d: float) -> void:
	if Monsters.MON_T[m.t].get("boss", false):
		return
	m.barUntil = monsters.time + 2.0
	if m.hp - d <= 0.0:
		monsters.damage(m, d, 0.0, 0.0, 0.0, "brasa")
	else:
		m.hp -= d


# ---------------------------------------------------------------- defesa
# (vitals.hurt) devolve o dano que chega à vida
func recebe(d: int) -> int:
	if barreira > 0.0:
		return 0
	if el != null:
		d = el.recebe(d)
		if d <= 0:
			return 0
	contra = true
	if tidas.has("f8"):
		var p := mini(int(vitals.v.mp), roundi(d * 0.15))
		vitals.v.mp -= p
		d -= p
	return d


func feriu() -> void:
	if tidas.has("f10") and barreira_cd <= 0.0 and vitals.v.hp < vitals.mx.hp * 0.20:
		barreira = 4.0
		barreira_cd = 60.0
		fire.burst(player.global_position.x, player.global_position.y, 40, 34, "fire", 150, 0.6, 30)
		if levels and levels.floats:
			levels.floats.lvl_float("Coração de Titã", Color("#ffcf5c"), player.global_position.x, player.global_position.y, true)
		if GameAudio.current:
			GameAudio.current.tone(196, 392, 0.6, 0.06, "triangle")


func no_ar() -> bool:
	return tidas.has("a10") and (player.jump_z > 0.0 or player.jump_v > 0.0)


func esquivou() -> void:
	if tidas.has("a7"):
		vento = 2.0


func passo() -> float:
	return (el.passo() if el != null else 1.0) * (1.04 if tidas.has("a1") else 1.0) * (1.15 if vento > 0.0 else 1.0)


func mana_volta() -> float:
	var x := 1.2 if tidas.has("m3") else 1.0
	if tidas.has("s3") and levels and levels._night():
		x *= 1.3
	if tidas.has("k8") and player.idle_t > 2.0 and player.skill == null and player.cast == null:
		x *= 2.0
	return x


func _caiu() -> void:
	if not tidas.has("f9") or player.special:
		return
	var P := player.global_position
	var n := _em_volta(P, 105.0, func(m, d):
		monsters.damage(m, 0.2, d.x, d.y, 260.0, "terremoto"))
	if Vfx.current:
		Vfx.current.spawn("groundSlam", P.x, P.y, 0, {"sc": 1.1, "layer": "ground", "alpha": 0.8 if n else 0.45})
	player.shake = maxf(player.shake, 0.18 if n else 0.08)


# ---------------------------------------------------------------- fogo
func bola(b: Dictionary) -> void:            # acabou de sair da mão
	if tidas.has("pma"):
		b.vx *= 1.2
		b.vy *= 1.2
		b.life /= 1.08
	tiros += 1
	if tidas.has("m10") and tiros % 5 == 0:
		b["e"] = 1.85
		b["dano"] = 3.0


func explodiu(b: Dictionary) -> void:
	if not tidas.has("m8"):
		return
	_em_volta(Vector2(b.x, b.y), 78.0, func(m, d):
		if not is_same(m, b.get("alvo")):
			monsters.damage(m, 0.5 * float(b.get("dano", 1.0)) * (2.0 if feral and feral.feral else 1.0), d.x, d.y, 110.0, "fogo"))


func acende(p: Vector2, vida := 1.8) -> void:
	if main.torre and main.torre.ativo or (player.river and player.river.zone_at(p.x, p.y) <= 3):
		return
	fogos.append({"p": p, "t": 0.0, "vida": vida, "s": randf() * 9.0})
	if fogos.size() > 40:
		fogos.pop_front()


func chao_em_brasa(P: Vector2) -> void:       # Martelo de Fogo
	for i in 10:
		var a := TAU * i / 10.0
		acende(P + Vector2(cos(a) * 74.0, sin(a) * 42.0), 3.2)
	acende(P, 3.2)


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	t += dt
	if player == null:
		return
	vento = maxf(0.0, vento - dt)
	barreira = maxf(0.0, barreira - dt)
	barreira_cd = maxf(0.0, barreira_cd - dt)
	if player.moving and player.running:
		correu = t
		var P := player.global_position
		if tidas.has("a9") and player.jump_z <= 0.0 and (_passo == Vector2.INF or P.distance_to(_passo) > 34.0):
			_passo = P
			acende(P)
	_brasas(dt)
	for i in range(fogos.size() - 1, -1, -1):
		var f: Dictionary = fogos[i]
		f.t += dt
		if f.t >= f.vida:
			fogos.remove_at(i)
			continue
		if randf() < dt * 16.0:
			fire.parts.append({"x": f.p.x + (randf() - 0.5) * 18, "y": f.p.y + (randf() - 0.5) * 6, "z": 1.0, "vx": 0.0, "vy": 0.0, "vz": 26 + randf() * 34, "life": 0.4, "age": 0.0, "col": "fire", "r": 1.4 + randf() * 1.6})
	if not fogos.is_empty() and monsters:
		for m in monsters.list:
			if m.dead or float(m.z) > 14.0:
				continue
			for f in fogos:
				if absf(m.x - f.p.x) < 24.0 and absf(m.y - f.p.y) < 15.0:
					queima(m, 1.2)
					break
	if tidas.has("m6") and fire.torch.on and fire.torch.k > 0.6 and monsters:
		_em_volta(Vector2(fire.torch.x, fire.torch.y), 26.0, func(m, d):
			if t - float(m.get("esfera", -9.0)) > 1.0:
				m["esfera"] = t
				monsters.damage(m, 0.35, d.x, d.y, 90.0, "esfera")
				queima(m, 1.5))
	for i in range(ondas.size() - 1, -1, -1):
		ondas[i].t += dt
		if ondas[i].t > 0.75:
			ondas.remove_at(i)
	_chao.visible = not fogos.is_empty() or not ondas.is_empty()
	if _chao.visible:
		_chao.queue_redraw()
	_aura.visible = barreira > 0.0
	if _aura.visible:
		_aura.queue_redraw()


func _desenha_chao() -> void:
	for f in fogos:
		var a := smoothstep(0.0, 0.15, f.t) * (1.0 - smoothstep(f.vida * 0.6, f.vida, f.t))
		var r := 17.0 + 2.0 * sin(t * 9.0 + f.s)
		_chao.draw_set_transform(f.p + Vector2(0, 3), 0.0, Vector2(1.0, 0.5))
		_chao.draw_circle(Vector2.ZERO, r * 1.7, Color(1.0, 0.42, 0.08, 0.10 * a), true, -1.0, true)
		_chao.draw_circle(Vector2.ZERO, r, Color(1.0, 0.50, 0.10, 0.24 * a), true, -1.0, true)
		_chao.draw_set_transform_matrix(Transform2D.IDENTITY)
		for k in 5:                               # línguas de fogo
			var x: float = (k - 2) * 6.2
			var h: float = (25.0 - absf(k - 2) * 5.5) * (0.78 + 0.22 * sin(t * 12.0 + f.s + k * 2.1)) * a
			_lingua(f.p + Vector2(x, 3.0 - absf(k - 2) * 1.2), 5.6, h, sin(t * 8.0 + k * 1.7 + f.s) * 3.4, Color(1.0, 0.36, 0.06, 0.62 * a))
			_lingua(f.p + Vector2(x, 3.0 - absf(k - 2) * 1.2), 3.3, h * 0.62, sin(t * 8.0 + k * 1.7 + f.s) * 1.8, Color(1.0, 0.74, 0.24, 0.80 * a))
	for o in ondas:
		var v: float = o.t / 0.75
		var R := 24.0 + 150.0 * (1.0 - pow(1.0 - v, 2.2))
		_chao.draw_set_transform(o.p, 0.0, Vector2(1.0, 0.56))
		for k in 4:
			var q := R - k * 11.0 * (1.0 - v * 0.4)
			if q > 4.0:
				_chao.draw_arc(Vector2.ZERO, q, 0, TAU, 72, Color(0.74, 0.86, 1.0, (0.85 - 0.2 * k) * (1.0 - v)), (7.0 - 1.4 * k) * (1.0 - v * 0.6), true)
		_chao.draw_circle(Vector2.ZERO, R, Color(0.55, 0.70, 1.0, 0.16 * (1.0 - v)), true, -1.0, true)
	_chao.draw_set_transform_matrix(Transform2D.IDENTITY)


func _lingua(b: Vector2, l: float, h: float, vento_x: float, cor: Color) -> void:
	if h < 2.0:
		return
	_chao.draw_colored_polygon(PackedVector2Array([b + Vector2(-l * 0.55, 0), b + Vector2(-l, -h * 0.26), b + Vector2(-l * 0.62 + vento_x * 0.4, -h * 0.60), b + Vector2(vento_x, -h),
		b + Vector2(l * 0.62 + vento_x * 0.4, -h * 0.55), b + Vector2(l, -h * 0.22), b + Vector2(l * 0.55, 0)]), cor)


func _desenha_aura() -> void:
	var a := minf(1.0, barreira / 0.5) * minf(1.0, (4.0 - barreira) / 0.2)
	var c := player.global_position + Vector2(0, -50.0 - player.jump_z)
	for i in 3:
		_aura.draw_arc(c, 62.0 - i * 5.0, 0, TAU, 48, Color(1.0, 0.72, 0.28, (0.55 - 0.15 * i) * a * (0.8 + 0.2 * sin(t * 6.0 + i))), 2.4 - 0.6 * i, true)
	_aura.draw_circle(c, 60.0, Color(1.0, 0.66, 0.22, 0.12 * a), true, -1.0, true)
