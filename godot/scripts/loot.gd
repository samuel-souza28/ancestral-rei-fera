class_name Loot
extends Node2D
# v471/v499 da v508 (__loot): itens de equipamento que os monstros deixam cair, a mochila (50 espaços)
# e o equipamento do Jin. Toda morte de monstro: 20% de chance de um dos 9 itens (comum). Slime de Âmbar
# morto à noite e Tronco de Âmbar: 40%, versão Ambarina (atributo maior, nome dourado, brilho âmbar).
# Passar por cima coleta para a mochila; o item some em 90 s. Mochila e equipamento ficam no aparelho.

const VAL := {"c": 2, "a": 5, "l": 9}
const DROP_C := 0.2
const DROP_A := 0.4
const LIFE := 90.0
static var N := 50                 # cresce com a Mochila de Lona e a Bolsa Funda (efeitos.gd)
const Itens := preload("res://scripts/itens_loja.gd")
static var efe = null              # efeitos.gd: o que as comidas, poções e peças das lojas fazem
const MOEDA_FILE := "user://moedas.json"
const VALE := {"c": 6, "a": 20, "e": 150, "l": 500}      # quanto a coruja paga por uma peça
const BAG_FILE := "user://mochila.json"
const EQ_FILE := "user://equipamento.json"
static var IT := _junta_itens()
const IT_BASE := {
	"elmo": {"n": "Elmo de Bronze", "na": "Elmo de Bronze Ambarino", "s": "elmo", "at": "VIT",
		"c": "Amassado de tantas quedas, mas ainda segura a cabeça no lugar.",
		"ca": "O âmbar escorreu pelas frestas e endureceu: nenhum golpe passa fácil."},
	"armadura": {"n": "Couraça de Escamas", "na": "Couraça de Escamas Ambarina", "s": "armadura", "at": "FOR",
		"c": "Placas de bronze presas em couro. Pesada, e é esse peso que ensina força.",
		"ca": "Cada escama guarda uma gota de seiva antiga. Quem a veste sente o tronco firme do bosque."},
	"manto": {"n": "Manto do Bosque", "na": "Manto do Bosque Ambarino", "s": "manto", "at": "AGI",
		"c": "Verde como a copa. Some entre as folhas e não prende o passo.",
		"ca": "Tecido que a lua deixou mais leve. O vento parece empurrar quem o usa."},
	"botas": {"n": "Botas de Viajante", "na": "Botas de Viajante Ambarinas", "s": "botas", "at": "AGI",
		"c": "Couro gasto de muitas trilhas. Pisam firme e não reclamam da lama.",
		"ca": "As fivelas brilham de âmbar. Correm mais longe do que as pernas lembram."},
	"amuleto": {"n": "Amuleto do Sol Antigo", "na": "Amuleto do Sol Ambarino", "s": "amuleto", "at": "SOR",
		"c": "Uma pedra quente que nunca esfria. Dizem que traz o dia de volta a quem se perde.",
		"ca": "A pedra pulsa no escuro como um coração pequeno. A sorte parece andar ao lado."},
	"varinha": {"n": "Varinha de Galho Torto", "na": "Varinha de Galho Ambarina", "s": "varinha", "at": "DES",
		"c": "Um galho que cresceu torto procurando luz. Na mão certa, a magia vai reta.",
		"ca": "A ponta de âmbar acende sozinha à noite. Mira onde o olho ainda nem chegou."},
	"grimorio": {"n": "Grimório Entrelaçado", "na": "Grimório Entrelaçado Ambarino", "s": "grimorio", "at": "INT",
		"c": "O nó da capa não tem começo nem fim. As páginas só se abrem para quem tem paciência.",
		"ca": "Entre as folhas, lascas de âmbar marcam feitiços que ninguém escreveu."},
	"anelredemoinho": {"n": "Anel do Redemoinho", "na": "Anel do Redemoinho Ambarino", "s": "anel", "at": "SOR",
		"c": "A pedra gira devagar quando ninguém está olhando.",
		"ca": "O redemoinho dentro da pedra nunca para. Quem o usa raramente erra o caminho."},
	"aneltrancado": {"n": "Anel Trançado", "na": "Anel Trançado Ambarino", "s": "anel", "at": "VIT",
		"c": "Bronze e um fio de ciano trançados à mão. Aperta o dedo como um aviso: aguente mais um pouco.",
		"ca": "O fio ciano brilha quando o coração acelera. O corpo cansa mais devagar."},
	# do Besouro de Âmbar
	"luvaambar": {"cj": "ambar", "n": "Luvas de Âmbar", "na": "Luvas de Âmbar", "ne": "Luvas de Âmbar Épicas", "nl": "Luvas de Âmbar Lendárias", "s": "luvas", "at": "FOR", "v": {"e": 8, "l": 12},
		"c": "", "ce": "Três Punhos no mesmo alvo: pedra por 3 s.",
		"cl": "Três Punhos no mesmo alvo: pedra por 4 s."},
	"ombreiraambar": {"cj": "ambar", "n": "Ombreira de Âmbar", "na": "Ombreira de Âmbar", "ne": "Ombreira de Âmbar Épica", "nl": "Ombreira de Âmbar Lendária", "s": "ombreira", "at": "VIT", "v": {"e": 4, "l": 7}, "def": {"e": 12, "l": 18},
		"c": "", "ce": "Defesa física e defesa mágica +12.",
		"cl": "Defesa física e defesa mágica +18."},
	# do Cristalizador de Gel: só existem lendárias
	"anelforca": {"cj": "cristal", "n": "Anel da Força", "nl": "Anel Cristalizado da Força", "s": "anel", "at": "FOR", "v": {"l": 10},
		"c": "", "cl": "Dano físico +20%."},
	"anelcristal": {"cj": "cristal", "n": "Anel da Proteção", "nl": "Anel Cristalizado da Proteção", "s": "anel", "at": "VIT", "v": {"l": 8}, "def": {"l": 8},
		"c": "", "cl": "Aura de cristal: devolve 20% do dano."},
	"botacristal": {"cj": "cristal", "n": "Botas de Cristal", "nl": "Botas de Cristal", "s": "botas", "at": "AGI", "v": {"l": 10}, "def": {"l": 5},
		"c": "", "cl": "O Jin anda e corre 15% mais rápido."},
	"colarnoite": {"cj": "cristal", "n": "Colar da Noite", "nl": "Colar da Noite", "s": "amuleto", "at": "INT", "v": {"l": 10},
		"c": "", "cl": "À noite: magia até +25% e +3 em tudo."},
	# do Dragão Vermelho: as cinco escamas da Prova (só lendárias)
	"cachecolfogo": {"cj": "dragao", "n": "Labareda do Dragão", "nl": "Labareda do Dragão", "s": "elmo", "at": "AGI", "v": {"l": 9}, "def": {"l": 6},
		"c": "", "cl": "Esquiva +8%. Imune ao frio. Dano de gelo -30%."},
	"peitoralfogo": {"cj": "dragao", "n": "Peitoral do Dragão", "nl": "Peitoral do Dragão", "s": "armadura", "at": "VIT", "v": {"l": 10}, "def": {"l": 16},
		"c": "", "cl": "O Jin sofre 15% menos dano."},
	"mantofogo": {"cj": "dragao", "n": "Manto do Dragão", "nl": "Manto do Dragão", "s": "manto", "at": "DES", "v": {"l": 8}, "def": {"l": 8},
		"c": "", "cl": "A mana volta 40% mais rápido."},
	"varinhafogo": {"cj": "dragao", "n": "Varinha da Brasa", "nl": "Varinha da Brasa", "s": "varinha", "at": "INT", "v": {"l": 10},
		"c": "", "cl": "Magia de fogo +25%."},
	"grimoriofogo": {"cj": "dragao", "n": "Grimório do Dragão", "nl": "Grimório do Dragão", "s": "grimorio", "at": "INT", "v": {"l": 8},
		"c": "", "cl": "Habilidades gastam 20% menos mana."},
	# poções (loja da coruja): ficam juntas num espaço só, com "n" = quantas
	"pvida": {"n": "Poção de Vida", "s": "pocao", "at": "", "c": "Recupera metade da vida."},
	"pmana": {"n": "Poção de Mana", "s": "pocao", "at": "", "c": "Recupera boa parte da mana."},
	"pvigor": {"n": "Poção de Vigor", "s": "pocao", "at": "", "c": "20 s mais rápido e mais forte."},
	"nucleocristal": {"cj": "cristal", "n": "Núcleo de Cristal", "nl": "Núcleo de Cristal", "s": "nucleo", "at": "VIT", "v": {"l": 6},
		"c": "", "cl": "Vida em 50%: a duplicata vem ajudar."},
}
const DO_CRISTALIZADOR := ["anelforca", "anelcristal", "botacristal", "colarnoite", "nucleocristal"]
const DO_DRAGAO := ["cachecolfogo", "peitoralfogo", "mantofogo", "varinhafogo", "grimoriofogo"]
const ANTIGELO := 0.70             # Labareda do Dragão: quanto do dano de gelo ainda passa
const RESSOA := 11                 # peças lendárias para a Ressonância do Leão (são 12 espaços)
const RESSOA_BONUS := 5
static var teste_leao := false     # só para testar: liga a ressonância sem as peças (tocar 5 vezes no retrato do Jin)
# raridades: comum, Ambarina, e as do Besouro: épica e lendária
const COR := {"c": Color("#fff3c4"), "a": Color("#ffcf5c"), "e": Color("#c9a0ff"), "l": Color("#ffa42e")}
const ORDEM := {"l": 0, "e": 1, "a": 2, "c": 3}
const LENDA := 0.25                # chance de cada peça do Besouro vir lendária
const SORTE_FILE := "user://besouro_sorte.json"      # separado do besouro.json, que guarda o chefe vencido (boss.gd)
const KEYS := ["elmo", "armadura", "manto", "botas", "amuleto", "varinha", "grimorio", "anelredemoinho", "aneltrancado"]
const SLOTS := ["luvas", "ombreira", "elmo", "armadura", "manto", "botas", "amuleto", "varinha", "grimorio", "anel", "anel2", "nucleo"]

static var current: Loot = null


static func _junta_itens() -> Dictionary:
	var d := IT_BASE.duplicate()
	for k in Itens.L:
		d[k] = Itens.L[k]
	return d


# soma de um efeito das lojas (0 quando não há)
# ---------- o que aparece no corpo do Jin (aba Visual): só a aparência, os bônus ficam ----------
const VISUAL_FILE := "user://visual.json"
static var _oculto = null
static func mostra(k: String) -> bool:
	if _oculto == null:
		var j = JSON.parse_string(FileAccess.get_file_as_string(VISUAL_FILE)) if FileAccess.file_exists(VISUAL_FILE) else null
		_oculto = {}
		if j is Array:
			for x in j:
				_oculto[str(x)] = true
	return not _oculto.has(k)


static func aparece(k: String) -> bool:            # a peça e o "Mostrar tudo" ligados
	return mostra("tudo") and mostra(k)


static func troca_visual(k: String) -> void:
	if mostra(k):
		_oculto[k] = true
	else:
		_oculto.erase(k)
	var f := FileAccess.open(VISUAL_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_oculto.keys()))


static func ef(n: String) -> float:
	return efe.soma(n) if efe != null else 0.0


# o que a peça dá, para as telas: "+3 VIT · +4 defesa"
static func linha(it: Dictionary) -> String:
	return Itens.numeros(it.k, int(it.get("m", 0))) if Itens.L.has(it.k) else "+%d %s" % [val(it), IT[it.k].at]


var player: Node2D
var main: Node = null
var monsters                       # Monsters (noite)
var floats: FloatText
var bag: Array = []
var eq := {}
var drops: Array = []
var changed: Callable              # avisa a mochila e os atributos
var _icons := {}
var _spin: Texture2D
var _glow_c: Texture2D
var _glow_a: Texture2D
var _glow_e: Texture2D
var _full_at := -9.0
var clock := 0.0
var moedas := 0
var chao: Array = []               # moedas caídas: {x, y, z, vx, vy, vz, v, t0, ph}
var _mt: Texture2D
var _mn: Texture2D


func _ready() -> void:
	current = self
	z_index = -12
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	N = load("res://scripts/efeitos.gd").espacos(load("res://scripts/efeitos.gd").melhorias())
	bag.resize(N)
	for s in SLOTS:
		eq[s] = null
	var b = JSON.parse_string(FileAccess.get_file_as_string(BAG_FILE)) if FileAccess.file_exists(BAG_FILE) else null
	if b is Array:
		for i in mini(N, b.size()):
			bag[i] = b[i] if _valid(b[i]) else null
			if bag[i] != null and pocao(bag[i]):
				bag[i].n = clampi(int(bag[i].get("n", 1)), 1, 99)
	var q = JSON.parse_string(FileAccess.get_file_as_string(EQ_FILE)) if FileAccess.file_exists(EQ_FILE) else null
	if q is Dictionary:
		for s in SLOTS:
			eq[s] = q.get(s) if _valid(q.get(s)) else null
	var mj = JSON.parse_string(FileAccess.get_file_as_string(MOEDA_FILE)) if FileAccess.file_exists(MOEDA_FILE) else null
	if mj is Dictionary:
		moedas = maxi(0, int(mj.get("n", 0)))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mt = load("res://assets/ui/loja/moeda_giro.png")
	_mn = load("res://assets/ui/loja/moeda_giro_p.png")   # a camada das luzes não usa mipmap: uma folha já pequena
	for k in IT_BASE:
		_icons[k] = load("res://assets/ui/inv/it_%s.png" % k)
	_spin = load("res://assets/ui/inv/spin.png")
	_glow_c = Insects._radial(64, [[0.0, Color(1, 243 / 255.0, 196 / 255.0, 0.6)], [1.0, Color(1, 243 / 255.0, 196 / 255.0, 0.0)]])
	_glow_a = Insects._radial(64, [[0.0, Color(1, 207 / 255.0, 92 / 255.0, 0.75)], [1.0, Color(1, 150 / 255.0, 40 / 255.0, 0.0)]])
	_glow_e = Insects._radial(64, [[0.0, Color(0.76, 0.58, 1, 0.75)], [1.0, Color(0.5, 0.3, 1, 0.0)]])


static func _valid(x) -> bool:
	if x is Dictionary and Itens.L.has(x.get("k", "")):
		return x.get("q") == Itens.L[x.k].q
	return x is Dictionary and IT.has(x.get("k", "")) and (x.get("q") in (["e", "l"] if IT[x.k].has("ne") else (["l"] if IT[x.k].has("nl") else ["c", "a", "l"])))


func icon(k: String) -> Texture2D:
	if not _icons.has(k) and Itens.L.has(k):
		_icons[k] = load("res://assets/ui/inv/it_%s.png" % k)
	return _icons.get(k)


func save() -> void:
	var f := FileAccess.open(BAG_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(bag))
	f = FileAccess.open(EQ_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(eq))
	if changed.is_valid():
		changed.call()


static func item_name(it: Dictionary) -> String:
	return _nome(it) + (" +%d" % int(it.m) if int(it.get("m", 0)) > 0 else "")


static func _nome(it: Dictionary) -> String:
	if Itens.L.has(it.k):
		return IT[it.k].n
	if it.q == "l" and not IT[it.k].has("nl"):      # peça comum que caiu Lendária (Tatu Dourado, Salamandra)
		return IT[it.k].n + {"armadura": " Lendária", "varinha": " Lendária", "botas": " Lendárias"}.get(it.k, " Lendário")
	return IT[it.k][{"c": "n", "a": "na", "e": "ne", "l": "nl"}[it.q]]


# com o reforço da bigorna: cada + soma um quinto, e pelo menos 1
static func val(it: Dictionary) -> int:
	var v := int(IT[it.k].get("v", VAL)[it.q])
	var m := int(it.get("m", 0))
	return v + (maxi(m, int(round(v * 0.2 * m))) if m > 0 else 0)


static func txt(it: Dictionary) -> String:
	return IT[it.k].c if Itens.L.has(it.k) else IT[it.k].get("c" if it.q == "c" else "c" + it.q, IT[it.k].get("ca", IT[it.k].c))


func bonus() -> Dictionary:
	var b := {"FOR": 0, "AGI": 0, "VIT": 0, "INT": 0, "DES": 0, "SOR": 0}
	for s in SLOTS:
		var it = eq[s]
		if it != null:
			if Itens.L.has(it.k):
				var ta := Itens.atr(it.k, int(it.get("m", 0)))
				for a in ta:
					b[a] += int(ta[a])
			else:
				b[IT[it.k].at] += val(it)
	var mais := (RESSOA_BONUS if ressonancia() else 0) + (3 if veste("colarnoite") and noite() > 0.5 else 0)
	if efe != null:
		for k in b:
			b[k] += efe.ponto(k)
	if mais > 0:
		for k in b:
			b[k] += mais
	return b


func lendarias() -> int:
	return SLOTS.filter(func(s): return eq[s] != null and eq[s].q == "l").size()


# conjunto da mesma cor: com 11 peças épicas ou lendárias, todas tomam a cor do conjunto com mais peças
# (empate: o que tiver mais lendárias). 0 = cada uma na sua cor; 1 = âmbar; 2 = cristal; 4 = dragão (3 é o tom do Colar da Noite)
const TEMAS := ["", "ambar", "cristal", "noite", "dragao"]
func tema() -> int:
	var tot := 0
	var c := {}
	for s in SLOTS:
		var it = eq[s]
		if it == null or not (it.q in ["e", "l"]):
			continue
		tot += 1
		var cj: String = IT[it.k].get("cj", "")
		if cj != "":
			c[cj] = c.get(cj, 0.0) + 1.0 + (0.01 if it.q == "l" else 0.0)
	if c.is_empty() or not (teste_leao or tot >= RESSOA):
		return 0
	var melhor: String = c.keys()[0]
	for k in c:
		if c[k] > c[melhor]:
			melhor = k
	return maxi(0, TEMAS.find(melhor))


func ressonancia() -> bool:
	return teste_leao or lendarias() >= RESSOA


func noite() -> float:
	return clampf(monsters.night, 0.0, 1.0) if monsters else 0.0


# multiplicador das peças no dano do Jin
func dano(kind: String) -> float:
	var x := 1.0
	if Levels.PHYS.has(kind) and veste("anelforca"):
		x *= 1.20
	if kind == "fogo" and veste("colarnoite"):
		x *= 1.0 + 0.25 * noite()
	if kind == "fogo" and veste("varinhafogo"):
		x *= 1.25
	if kind in ["garras", "punhos", "fogo"]:
		x *= 1.0 + ef(kind)
	if Pocoes.current:
		x *= Pocoes.current.dano()
	return x


func passo() -> float:
	return (1.0 + ef("passo") + (ef("pulo") if player and player.jump_z > 0.0 else 0.0)) * (1.15 if veste("botacristal") else 1.0) * (Pocoes.current.passo() if Pocoes.current else 1.0)


# Anel da Proteção: 20% do dano sofrido volta para quem bateu
func devolve(dmg: int, m) -> void:
	if dmg <= 0 or not (m is Dictionary) or not veste("anelcristal"):
		return
	if main and main.leao:
		main.leao.golpe = 1.0
	var P: Vector2 = player.global_position
	if m.has("onca"):
		main.onca.hurt(m.onca, dmg * 0.2, P.x, P.y, "jin")
	elif m.has("node") and monsters and not m.dead:
		var u := Vector2(m.x - P.x, m.y - P.y).normalized()
		monsters.damage(m, dmg * 0.2, u.x, u.y, 60.0, "reflexo")
	else:
		return
	if Vfx.current:
		for i in 3:
			Vfx.current.spawn("geloCaco", P.x + randf_range(-14, 14), P.y + 3.0, randf_range(20, 70), {"sc": 0.8, "layer": "sorted", "delay": 0.03 * i})
	if monsters and monsters.gelo:
		monsters.gelo._som_quebra(0.7)


# defesa das peças: [física, mágica]
func defesa() -> Array:
	var d := [0, 0]
	for s in SLOTS:
		var it = eq.get(s)
		if it != null:
			var x := int(IT[it.k].get("d", 0)) if Itens.L.has(it.k) else int(IT[it.k].get("def", {}).get(it.q, 0))
			x += int(round(x * 0.2 * int(it.get("m", 0))))
			d[0] += x
			d[1] += x
	return d


func onde(k: String) -> String:
	for s in SLOTS:
		if eq.get(s) != null and eq[s].k == k:
			return s
	return ""


# Labareda do Dragão: aquece o Jin. Nada de lentidão de gelo; geada, congelamento e queimadura de gelo devem perguntar aqui
static func aquecido() -> bool:
	return current != null and current.veste("cachecolfogo")


func veste(k: String) -> bool:
	return onde(k) != ""


func raridade(k: String) -> String:
	var s := onde(k)
	return eq[s].q if s != "" else ""


func tem_lenda(k: String) -> bool:
	return raridade(k) == "l" or bag.any(func(it): return it != null and it.k == k and it.q == "l")


func tem(k: String) -> bool:
	if veste(k):
		return true
	for it in bag:
		if it != null and it.k == k:
			return true
	return false


# as escamas do Dragão viram cinco peças; com a mochila cheia, o resto fica no chão
func do_dragao(x: float, y: float) -> void:
	var i := 0
	for k in DO_DRAGAO:
		if not tem(k) and add_to_bag({"k": k, "q": "l"}) < 0:
			var d = drop({"t": "besouro", "x": x - 60.0 + 30.0 * i, "y": y + 22.0}, k)
			d.q = "l"
		i += 1


# o Besouro caiu: o que o Jin ainda não tem vem com certeza; repetido, às vezes
func do_besouro(x: float, y: float) -> void:
	derrama(x, y + 10.0, 150 + 3 * _nivel(), 14)
	var sem := clampi(int(FileAccess.get_file_as_string(SORTE_FILE)), 0, 2) if FileAccess.file_exists(SORTE_FILE) else 0      # arquivo estragado não tira a garantia
	var veio := false
	var i := 0
	for k in ["luvaambar", "ombreiraambar"]:
		var lenda := randf() < LENDA or (sem >= 2 and not veio and not tem_lenda(k))      # na terceira vez sem sorte ela vem
		if not tem(k) or (lenda and not tem_lenda(k)) or randf() < 0.35:
			var d = drop({"t": "besouro", "x": x - 46.0 + 92.0 * i, "y": y + 22.0}, k)
			d.q = "l" if lenda else "e"
			veio = veio or lenda
		i += 1
	var f := FileAccess.open(SORTE_FILE, FileAccess.WRITE)
	if f:
		f.store_string(str(0 if veio else sem + 1))


# o Cristalizador caiu: uma peça lendária que o Jin ainda não tem (depois, qualquer uma) e, às vezes, outra
func do_cristalizador(x: float, y: float) -> void:
	derrama(x, y - 30.0, 220 + 4 * _nivel(), 16)
	var falta: Array = DO_CRISTALIZADOR.filter(func(k): return not tem(k))
	falta.shuffle()
	var quais := []
	if falta.is_empty():
		if randf() < 0.5:
			quais = [DO_CRISTALIZADOR.pick_random()]
	else:
		quais = falta.slice(0, 2 if randf() < 0.35 else 1)
	for i in quais.size():
		var d = drop({"t": "chefecristal", "x": x - 34.0 * (quais.size() - 1) + 68.0 * i, "y": y}, quais[i])
		d.q = "l"


func count() -> int:
	var n := 0
	for it in bag:
		if it != null:
			n += 1
	return n


# ---------- chão ----------
func _night() -> bool:
	return monsters != null and monsters.is_night()


func drop(m: Dictionary, force = null):
	if m == null:
		return null
	var amb: bool = ((m.t == "slimeambar" or m.t == "tronco") and _night()) or Monsters.MON_T.get(m.t, {}).has("gelo") or Monsters.MON_T.get(m.t, {}).has("cav")
	if force == null and randf() >= (DROP_A if amb else DROP_C):
		return null
	var k: String = force if force is String else KEYS[randi() % KEYS.size()]
	var d := {"k": k, "q": "a" if amb else "c", "x": float(m.x), "y": float(m.y), "t0": clock, "ph": randf() * 6.28}
	drops.append(d)
	if drops.size() > 24:
		drops.pop_front()
	return d


# a peça sem o que é do chão ou do espaço, mas com o + da bigorna e a marca M
static func _peca(it: Dictionary) -> Dictionary:
	var d := {"k": it.k, "q": it.q}
	if int(it.get("m", 0)) > 0:
		d.m = int(it.m)
	if it.get("f", false):
		d.f = true
	return d


func add_to_bag(it: Dictionary) -> int:
	var i := bag.find(null)
	if i < 0:
		return -1
	bag[i] = _peca(it)
	save()
	return i


# ---------- moedas ----------
func _nivel() -> int:
	return int(main.levels.lv) if main and main.levels else 1


# o que um monstro comum deixa: cresce com a vida e o nível dele
func do_monstro(m: Dictionary) -> void:
	if randf() > 0.75:
		return
	var T: Dictionary = Monsters.MON_T.get(m.t, {})
	if T.get("boss", false) or T.get("mestre", false):
		return
	var x := float(T.get("hp", 5)) * (2.5 if T.has("gelo") or T.has("cav") else 4.0) * (1.0 + 0.1 * (int(m.get("lv", 1)) - 1))
	derrama(m.x, m.y, maxi(1, int(round((1.0 + ef("moedas") + (load("res://scripts/albi_habil.gd").atual.moedas() if load("res://scripts/albi_habil.gd").atual != null else 0.0)) * sqrt(x) * Levels.forca(int(m.get("lv", 1))) * randf_range(0.7, 1.3)))), 5)


func derrama(x: float, y: float, total: int, discos: int) -> void:
	var n := clampi(int(ceil(total / 3.0)), 1, discos)
	for i in n:
		var a := randf() * TAU
		var f := randf_range(26.0, 66.0) * (1.0 + n * 0.05)
		chao.append({"x": x, "y": y, "z": 14.0, "vx": cos(a) * f, "vy": sin(a) * f * 0.6, "vz": randf_range(110.0, 190.0), "v": total / n + (1 if i < total % n else 0), "t0": clock, "ph": randf() * TAU, "som": randf() * 0.4})


func ganha(n: int) -> void:
	moedas = mini(moedas + n, 9999999)
	if efe != null and n > 0:
		efe.anota(n)
	_guarda_moedas()


func paga(n: int) -> bool:
	if moedas < n:
		return false
	moedas -= n
	if efe != null and n > 0:
		efe.anota(-n)
	_guarda_moedas()
	return true


func _guarda_moedas() -> void:
	var f := FileAccess.open(MOEDA_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"n": moedas}))
	if changed.is_valid():
		changed.call()


func _anda_moedas(dt: float) -> void:
	var P: Vector2 = player.global_position
	var g := 0
	for i in range(chao.size() - 1, -1, -1):
		var c: Dictionary = chao[i]
		var age: float = clock - c.t0
		if c.z > 0.0 or c.vz > 0.0:
			c.vz -= 520.0 * dt
			c.z += c.vz * dt
			if c.z <= 0.0:                            # quica uma ou duas vezes
				c.z = 0.0
				c.vz = -c.vz * 0.42 if c.vz < -60.0 else 0.0
				c.vx *= 0.5
				c.vy *= 0.5
			c.x += c.vx * dt
			c.y += c.vy * dt
		var d := Vector2(P.x - c.x, P.y - c.y)
		var ima := 78.0 + 60.0 * clampf(age - 2.0, 0.0, 3.0)   # perto do Jin ela vem sozinha; depois de um tempo, de mais longe (moeda no rio)
		if age > 0.7 and d.length() < ima:
			var u := d.normalized() * minf(d.length(), (150.0 + 420.0 * (1.0 - d.length() / ima)) * dt)
			c.x += u.x
			c.y += u.y
			c.z = lerpf(c.z, 22.0, minf(1.0, dt * 8.0))
			c.vz = 0.0
			if d.length() < 13.0:
				g += int(c.v)
				chao.remove_at(i)
				continue
		if age > LIFE:
			chao.remove_at(i)
	if g > 0:
		ganha(g)
		if clock - _soma_t > 0.7:
			_soma = 0
		_soma += g
		_soma_t = clock
		if GameAudio.current:
			GameAudio.current.tone(1350, 1900, 0.13, 0.022, "sine")
	if _soma > 0 and clock - _soma_t > 0.35:          # um número só para o punhado inteiro
		if floats:
			floats.lvl_float("+%d %s" % [_soma, "moedas" if _soma > 1 else "moeda"], Color("#ffd86a"), P.x, P.y, false)
		_soma = 0


var _soma := 0
var _soma_t := -9.0


# de noite as moedas e os itens do chão têm um fiozinho de luz: dá para achar no escuro
var _luzinha: Texture2D
func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	if chao.is_empty() and drops.is_empty():
		return
	if _luzinha == null:
		_luzinha = NightLights._radial(64, [[0.0, Color(1, 0.88, 0.55, 1)], [0.45, Color(1, 0.76, 0.36, 0.55)], [1.0, Color(1, 0.7, 0.3, 0)]])
	var P: Vector2 = player.global_position
	for l in [chao, drops]:
		for c in l:
			if absf(c.x - P.x) > 900.0 or absf(c.y - P.y) > 520.0:
				continue
			var a := minf(1.0, (LIFE - (clock - float(c.t0))) / 5.0)
			var tras: bool = c.y < P.y
			if c.has("v"):
				var o := _centro(c)
				nl.add_light(_luzinha, Rect2(o.x - 17, o.y - 17, 34, 34), 0.22 * night * a, tras)
				nl.add_region(_mn, giro(_volta(c), 48.0), Rect2(o - Vector2(10.5, 10.5), Vector2(21, 21)), 0.62 * night * a, tras)
			else:
				nl.add_light(_luzinha, Rect2(c.x - 24, c.y - 36, 48, 48), 0.20 * night * a, tras)


# ---------- poções e venda ----------
func qtd(k: String) -> int:
	var n := 0
	for it in bag:
		if it != null and it.k == k:
			n += int(it.get("n", 1))
	return n


func junta(k: String, n: int) -> bool:
	for it in bag:
		if it != null and it.k == k and int(it.get("n", 1)) + n <= 99 and it.k == k:
			it.n = int(it.get("n", 1)) + n
			save()
			return true
	var i := bag.find(null)
	if i < 0:
		return false
	bag[i] = {"k": k, "q": Itens.L[k].q if Itens.L.has(k) else "c", "n": n}
	save()
	return true


func gasta(k: String) -> void:
	for i in N:
		if bag[i] != null and bag[i].k == k:
			bag[i].n = int(bag[i].get("n", 1)) - 1
			if bag[i].n <= 0:
				bag[i] = null
			save()
			return


static func pocao(it) -> bool:
	return it != null and IT[it.k].s in ["pocao", "uso"]


static func valor(it: Dictionary) -> int:
	var v := float(Pocoes.PRECO[it.k] * 0.4) if Pocoes.PRECO.has(it.k) else (maxf(1.0, float(Itens.L[it.k]["$"]) / float(Itens.L[it.k].get("leva", 1)) * 0.25) if Itens.L.has(it.k) else float(VALE[it.q]))
	return int(v * (1.0 + ef("lupa")) * (1.0 + 0.3 * int(it.get("m", 0))))


func vende(i: int, tudo := false) -> int:
	var it = bag[i]
	if it == null:
		return 0
	var n := int(it.get("n", 1)) if tudo else 1
	if pocao(it) and int(it.get("n", 1)) > n:
		it.n = int(it.n) - n
	else:
		bag[i] = null
	save()
	var g := valor(it) * n
	ganha(g)
	return g


# equipamento comum sem M: [quantos, quanto vale]
func comuns() -> Array:
	var n := 0
	for it in bag:
		if _comum(it):
			n += 1
	return [n, _vale_comuns()]


func _vale_comuns() -> int:
	var v := 0
	for it in bag:
		if _comum(it):
			v += valor(it)
	return v


static func _comum(it) -> bool:           # ferramenta da mochila não é "equipamento comum"
	return it != null and it.q == "c" and not pocao(it) and not it.get("f", false) and IT[it.k].s != "chave"


func vende_comuns() -> int:
	var g: int = comuns()[1]
	for i in N:
		if _comum(bag[i]):
			bag[i] = null
	save()
	ganha(g)
	return g


# ---------- a Albi também recolhe (albi.gd) ----------
# o que há de mais perto para ela buscar, sem se afastar do Jin; null se não houver
func perto_da_albi(p: Vector2, raio: float):
	var mel = null
	var dm := raio
	var cheia: bool = bag.find(null) < 0
	for l in [chao, [] if cheia else drops]:
		for c in l:
			var q := Vector2(c.x, c.y)
			if clock - float(c.t0) < 0.9 or q.distance_to(player.global_position) > raio or c.get("nao", false):
				continue
			var d := q.distance_to(p)
			if d < dm:
				dm = d
				mel = c
	return mel


# engole tudo o que está ao alcance dela; devolve [moedas, itens]
func pega_albi(p: Vector2, r: float) -> Array:
	var g := 0
	var n := 0
	for i in range(chao.size() - 1, -1, -1):
		if clock - float(chao[i].t0) > 0.7 and Vector2(chao[i].x, chao[i].y).distance_to(p) < r:
			g += int(chao[i].v)
			chao.remove_at(i)
	for i in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[i]
		if clock - float(d.t0) > 0.5 and Vector2(d.x, d.y).distance_to(p) < r and add_to_bag(d) >= 0:
			drops.remove_at(i)
			n += 1
			if floats:
				floats.lvl_float("+ " + item_name(d), COR[d.q], d.x, d.y, false)
	if g > 0:
		ganha(g)
		if floats:
			floats.lvl_float("+%d %s" % [g, "moedas" if g > 1 else "moeda"], Color("#ffd86a"), p.x, p.y, false)
	if (g > 0 or n > 0) and GameAudio.current:
		GameAudio.current.tone(990 if n == 0 else 660, 1700, 0.13, 0.028, "sine")
	return [g, n]


func update(dt: float) -> void:
	clock += dt
	if not chao.is_empty() or _soma > 0:
		_anda_moedas(dt)
	if drops.is_empty() and chao.is_empty():
		if visible:
			visible = false
		return
	visible = true
	var P: Vector2 = player.global_position
	var i := drops.size() - 1
	while i >= 0:
		var d: Dictionary = drops[i]
		var age: float = clock - d.t0
		if age > LIFE:
			drops.remove_at(i)
		elif age > 0.5 and not (player.jump_z > 12.0) and Vector2(P.x - d.x, (P.y - d.y) * 1.4).length() < 32.0:
			if add_to_bag(d) >= 0:
				drops.remove_at(i)
				if floats:
					floats.lvl_float("+ " + item_name(d), COR[d.q], d.x, d.y, false)
				if GameAudio.current:
					GameAudio.current.tone(660, 990, 0.12, 0.025, "sine")
			elif clock - _full_at > 4.0:
				_full_at = clock
				if floats:
					floats.lvl_float("Mochila cheia", Color("#ff7a55"), P.x, P.y, false)
		i -= 1
	queue_redraw()


func _centro(c: Dictionary) -> Vector2:
	return Vector2(c.x, c.y - 10.5 - c.z - 1.5 * sin(clock * 2.4 + c.ph))


# a moeda girando (vídeo do Gemini, 32 quadros numa volta, tools/arte_moeda.py): recorte na folha de lado "l" por quadro
static func giro(volta: float, l: float) -> Rect2:
	var i := posmod(int(floor(volta * 32.0)), 32)
	return Rect2((i % 8) * l, (i >> 3) * l, l, l)


func _volta(c: Dictionary) -> float:
	var age: float = clock - float(c.t0)
	return float(c.ph) / TAU + age * 0.55 + (1.0 - exp(-age * 2.2)) * 0.9     # cai girando depressa e vai acalmando


func _draw() -> void:
	var t := clock
	for c in chao:
		var age: float = t - c.t0
		var fade := minf(1.0, (LIFE - age) / 5.0)
		draw_set_transform(Vector2(c.x, c.y), 0, Vector2(1, 0.36))
		draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.30 * fade / (1.0 + c.z * 0.03)))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		var o := _centro(c)
		draw_texture_rect(_glow_a, Rect2(o - Vector2(15, 15), Vector2(30, 30)), false, Color(1, 1, 1, (0.40 + 0.14 * sin(t * 3.0 + c.ph)) * fade))
		draw_texture_rect_region(_mt, Rect2(o - Vector2(10.5, 10.5), Vector2(21, 21)), giro(_volta(c), 96.0), Color(1.12, 1.10, 1.04, fade))
	for d in drops:
		var age: float = t - d.t0
		var fade := minf(1.0, (LIFE - age) / 5.0)
		var pop := sin(age / 0.45 * PI) * 16.0 if age < 0.45 else 0.0
		var bob := 0.0 if age < 0.45 else 2.0 + sin(t * 2.6 + d.ph) * 2.0
		var z := pop + bob + 4.0
		var sx := roundf(d.x)
		var sy := roundf(d.y)
		draw_set_transform(Vector2(sx, sy), 0, Vector2(1, 4.0 / 12.0))
		draw_circle(Vector2.ZERO, 12.0, Color(0, 0, 0, 0.32 * fade))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		var R: float = {"c": 19.0, "a": 28.0, "e": 32.0, "l": 42.0}[d.q]
		var ga := fade * (0.65 + 0.35 * sin(t * 4.0 + d.ph))
		if d.q == "l":                                # coluna de luz: dá para ver de longe
			var lw := 13.0 + 2.0 * sin(t * 2.2)
			draw_texture_rect(_glow_a, Rect2(sx - lw, sy - 112, lw * 2, 128), false, Color(1, 0.9, 0.7, 0.55 * fade))
		draw_texture_rect({"c": _glow_c, "a": _glow_a, "e": _glow_e, "l": _glow_a}[d.q], Rect2(sx - R, sy - z - R, R * 2, R * 2), false, Color(1, 1, 1, ga))
		if d.k == "varinha":
			var f := int(floor(t * 8.0 + d.ph)) % 8
			draw_texture_rect_region(_spin, Rect2(sx - 18, sy - z - 18, 36, 36), Rect2((f & 3) * 64, (f >> 2) * 64, 64, 64), Color(1, 1, 1, fade))
		else:
			draw_texture_rect(_icons[d.k], Rect2(sx - 15, sy - z - 15, 30, 30), false, Color(1, 1, 1, fade))
		if d.q != "c" and sin(t * 3.0 + d.ph) > 0.96:
			draw_rect(Rect2(sx + 8, sy - z - 12, 2, 2), Color("#fff3c4"))


# ---------- mochila e equipamento ----------
func slot_for(it: Dictionary) -> String:
	var s: String = IT[it.k].s
	if s != "anel":
		return s
	if eq.anel == null:
		return "anel"
	if eq.anel2 == null:
		return "anel2"
	return "anel"


func equip(i: int) -> String:
	var it = bag[i]
	if it == null or not (IT[it.k].s in SLOTS):
		return ""
	var s := slot_for(it)
	var old = eq[s]
	eq[s] = _peca(it)
	bag[i] = _peca(old) if old != null else null
	save()
	return s


func unequip(s: String) -> bool:
	var it = eq[s]
	if it == null:
		return false
	var i := bag.find(null)
	if i < 0:
		return false
	bag[i] = _peca(it)
	eq[s] = null
	save()
	return true


func move(i: int, j: int) -> bool:
	if i == j or i < 0 or i >= N or j < 0 or j >= N or bag[i] == null:
		return false
	var t = bag[j]
	bag[j] = bag[i]
	bag[i] = t
	save()
	return true


func set_fav(i: int, v: bool) -> void:
	if bag[i] == null:
		return
	bag[i].f = v
	save()


func discard(list: Array) -> int:
	var n := 0
	for i in list:
		if bag[i] != null and not bag[i].get("f", false):
			bag[i] = null
			n += 1
	if n > 0:
		save()
	return n


# Organizar: junta no começo, por tipo, Ambarino antes do comum
func sort_bag() -> int:
	var its: Array = []
	for it in bag:
		if it != null:
			its.append(it)
	var ordem: Array = IT.keys()
	its.sort_custom(func(a, b):
		var ka: int = ordem.find(a.k) if not pocao(a) else -300 + ordem.find(a.k)
		var kb: int = ordem.find(b.k) if not pocao(b) else -300 + ordem.find(b.k)
		if ka != kb:
			return ka < kb
		if a.q == b.q:
			return int(a.get("m", 0)) > int(b.get("m", 0))
		return ORDEM[a.q] < ORDEM[b.q])
	for i in N:
		bag[i] = its[i] if i < its.size() else null
	save()
	return its.size()


func give(k := "", q := "c") -> int:
	return add_to_bag({"k": k if k != "" else KEYS[0], "q": q})


func reset() -> void:
	bag.fill(null)
	for s in SLOTS:
		eq[s] = null
	drops.clear()
	chao.clear()
	moedas = 0
	_guarda_moedas()
	save()
