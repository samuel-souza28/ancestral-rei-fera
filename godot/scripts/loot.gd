class_name Loot
extends Node2D
# v471/v499 da v508 (__loot): itens de equipamento que os monstros deixam cair, a mochila (50 espaços)
# e o equipamento do Jin. Toda morte de monstro: 20% de chance de um dos 9 itens (comum). Slime de Âmbar
# morto à noite e Tronco de Âmbar: 40%, versão Ambarina (atributo maior, nome dourado, brilho âmbar).
# Passar por cima coleta para a mochila; o item some em 90 s. Mochila e equipamento ficam no aparelho.

const VAL := {"c": 2, "a": 5}
const DROP_C := 0.2
const DROP_A := 0.4
const LIFE := 90.0
const N := 50
const BAG_FILE := "user://mochila.json"
const EQ_FILE := "user://equipamento.json"
const IT := {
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
}
const KEYS := ["elmo", "armadura", "manto", "botas", "amuleto", "varinha", "grimorio", "anelredemoinho", "aneltrancado"]
const SLOTS := ["elmo", "armadura", "manto", "botas", "amuleto", "varinha", "grimorio", "anel", "anel2"]

static var current: Loot = null
var player: Node2D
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
var _full_at := -9.0
var clock := 0.0


func _ready() -> void:
	current = self
	z_index = -12
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bag.resize(N)
	for s in SLOTS:
		eq[s] = null
	var b = JSON.parse_string(FileAccess.get_file_as_string(BAG_FILE)) if FileAccess.file_exists(BAG_FILE) else null
	if b is Array:
		for i in mini(N, b.size()):
			bag[i] = b[i] if _valid(b[i]) else null
	var q = JSON.parse_string(FileAccess.get_file_as_string(EQ_FILE)) if FileAccess.file_exists(EQ_FILE) else null
	if q is Dictionary:
		for s in SLOTS:
			eq[s] = q.get(s) if _valid(q.get(s)) else null
	for k in KEYS:
		_icons[k] = load("res://assets/ui/inv/it_%s.png" % k)
	_spin = load("res://assets/ui/inv/spin.png")
	_glow_c = Insects._radial(64, [[0.0, Color(1, 243 / 255.0, 196 / 255.0, 0.6)], [1.0, Color(1, 243 / 255.0, 196 / 255.0, 0.0)]])
	_glow_a = Insects._radial(64, [[0.0, Color(1, 207 / 255.0, 92 / 255.0, 0.75)], [1.0, Color(1, 150 / 255.0, 40 / 255.0, 0.0)]])


static func _valid(x) -> bool:
	return x is Dictionary and IT.has(x.get("k", "")) and (x.get("q") == "c" or x.get("q") == "a")


func icon(k: String) -> Texture2D:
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
	return IT[it.k].na if it.q == "a" else IT[it.k].n


static func val(it: Dictionary) -> int:
	return VAL[it.q]


static func txt(it: Dictionary) -> String:
	return IT[it.k].ca if it.q == "a" else IT[it.k].c


func bonus() -> Dictionary:
	var b := {"FOR": 0, "AGI": 0, "VIT": 0, "INT": 0, "DES": 0, "SOR": 0}
	for s in SLOTS:
		var it = eq[s]
		if it != null:
			b[IT[it.k].at] += val(it)
	return b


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
	var amb: bool = ((m.t == "slimeambar" or m.t == "tronco") and _night()) or Monsters.MON_T.get(m.t, {}).has("gelo")
	if force == null and randf() >= (DROP_A if amb else DROP_C):
		return null
	var k: String = force if force is String else KEYS[randi() % KEYS.size()]
	var d := {"k": k, "q": "a" if amb else "c", "x": float(m.x), "y": float(m.y), "t0": clock, "ph": randf() * 6.28}
	drops.append(d)
	if drops.size() > 24:
		drops.pop_front()
	return d


func add_to_bag(it: Dictionary) -> int:
	var i := bag.find(null)
	if i < 0:
		return -1
	bag[i] = {"k": it.k, "q": it.q}
	save()
	return i


func update(dt: float) -> void:
	clock += dt
	if drops.is_empty():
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
					floats.lvl_float("+ " + item_name(d), Color("#ffcf5c") if d.q == "a" else Color("#fff3c4"), d.x, d.y, false)
				if GameAudio.current:
					GameAudio.current.tone(660, 990, 0.12, 0.025, "sine")
			elif clock - _full_at > 4.0:
				_full_at = clock
				if floats:
					floats.lvl_float("Mochila cheia", Color("#ff7a55"), P.x, P.y, false)
		i -= 1
	queue_redraw()


func _draw() -> void:
	var t := clock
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
		var R := 28.0 if d.q == "a" else 19.0
		var ga := fade * (0.65 + 0.35 * sin(t * 4.0 + d.ph))
		draw_texture_rect(_glow_a if d.q == "a" else _glow_c, Rect2(sx - R, sy - z - R, R * 2, R * 2), false, Color(1, 1, 1, ga))
		if d.k == "varinha":
			var f := int(floor(t * 8.0 + d.ph)) % 8
			draw_texture_rect_region(_spin, Rect2(sx - 18, sy - z - 18, 36, 36), Rect2((f & 3) * 64, (f >> 2) * 64, 64, 64), Color(1, 1, 1, fade))
		else:
			draw_texture_rect(_icons[d.k], Rect2(sx - 15, sy - z - 15, 30, 30), false, Color(1, 1, 1, fade))
		if d.q == "a" and sin(t * 3.0 + d.ph) > 0.96:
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
	if it == null:
		return ""
	var s := slot_for(it)
	var old = eq[s]
	eq[s] = {"k": it.k, "q": it.q}
	bag[i] = {"k": old.k, "q": old.q} if old != null else null
	save()
	return s


func unequip(s: String) -> bool:
	var it = eq[s]
	if it == null:
		return false
	var i := bag.find(null)
	if i < 0:
		return false
	bag[i] = {"k": it.k, "q": it.q}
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
	its.sort_custom(func(a, b):
		var ka := KEYS.find(a.k)
		var kb := KEYS.find(b.k)
		if ka != kb:
			return ka < kb
		return (0 if a.q == "a" else 1) < (0 if b.q == "a" else 1))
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
	save()
