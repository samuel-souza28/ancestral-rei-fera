class_name Levels
extends Node
# v472 da v508 (__lvl): nível do Jin e monstros que acompanham.
# XP = vida base do monstro × 4 × (1 + 0,1 por nível do monstro acima de 1); Âmbar e Tronco à noite ×1,5.
# Próximo nível: 30·L^1,5 + 20. Subir: +3 pontos de atributo, vida e mana cheias. Monstros nascem no nível
# do Jin (−1/+1 às vezes): vida +18% e dano +12% por nível. Atributos: FOR/INT +6% de dano (físico/fogo) por
# ponto acima de 5; VIT +6 de vida e reduz dano; INT +5 de mana; AGI 1,2% de esquiva (até 40%); SOR 0,3% de
# crítico (×1,5). Cada nível: +5 vida, +3 mana.

const MAXLV := 99
const UPADAS := 270                     # depois do nível máximo a experiência ainda rende pontos: 50 da árvore de passivas + 220 para levar os dois elementos inteiros ao nível 10 (pedido do Samuel, 30/12)
const FILE := "user://nivel.json"
const ATR_FILE := "user://atributos.json"
const PHYS := {"garras": 1, "pisadas": 1, "punhos": 1, "rugido": 1}
const KEYS := ["FOR", "AGI", "VIT", "INT", "DES", "SOR"]
const SKL_FILE := "user://habilidades.json"
const SK := ["garras", "rugido", "olhar", "punhos", "pisadas"]
const MAXS := 10                       # das habilidades do Jin no começo; a cada 30 níveis dele, mais 10 (pedido do Samuel, 30/12)

static var current: Levels = null
var lv := 1
var xp := 0
var extra := 0                         # upadas depois do nível máximo: só dão ponto de passiva
var atr := {"base": {"FOR": 5, "AGI": 5, "VIT": 5, "INT": 5, "DES": 5, "SOR": 5}, "pts": 5}
var skl := {"lv": {}, "pts": -1}     # sklV474: nível de cada habilidade feral e pontos de habilidade
var vitals: Vitals = null
var player: Node2D = null
var floats: FloatText = null
var monsters = null               # Monsters (para o relógio da noite)
var _recalc_t := 0.0


func upadas() -> int:                  # os pontos de passiva ganhos até hoje
	return lv + extra


func precisa() -> int:                 # experiência da próxima upada
	return need(upadas())


static func need(L: int) -> int:
	return int(round(30.0 * pow(L, 1.5) + 20.0))


func _ready() -> void:
	current = self
	var j = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if j is Dictionary and float(j.get("lv", 0)) >= 1 and float(j.get("lv", 0)) <= MAXLV and float(j.get("xp", -1)) >= 0:
		lv = int(j.lv)
		xp = int(j.xp)
		extra = clampi(int(j.get("extra", 0)), 0, UPADAS - MAXLV) if lv >= MAXLV else 0
	var a = JSON.parse_string(FileAccess.get_file_as_string(ATR_FILE)) if FileAccess.file_exists(ATR_FILE) else null
	if a is Dictionary and a.has("base") and a.has("pts"):
		atr = a
	var k = JSON.parse_string(FileAccess.get_file_as_string(SKL_FILE)) if FileAccess.file_exists(SKL_FILE) else null
	if k is Dictionary and k.get("lv") is Dictionary and (k.get("pts") is float or k.get("pts") is int):
		skl = k
	if float(skl.pts) < 0:
		skl.pts = maxi(0, lv - 1)
	_recalc.call_deferred()


func _save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lv": lv, "xp": xp, "extra": extra}))


func save_atr() -> void:
	var f := FileAccess.open(ATR_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(atr))


func bonus() -> Dictionary:
	return Loot.current.bonus() if Loot.current else {"FOR": 0, "AGI": 0, "VIT": 0, "INT": 0, "DES": 0, "SOR": 0}


func totals() -> Dictionary:
	var t := {}
	var B := bonus()
	for k in KEYS:
		t[k] = int(atr.base.get(k, 5)) + int(B[k]) + (2 if Passivas.tem("s4") else 0)
	return t


# atributos derivados (só para mostrar, como na v508)
func derived() -> Array:
	var b := totals()
	var df: Array = Loot.current.defesa() if Loot.current else [0, 0]
	return [["ATQ", str(b.FOR * 2 + b.DES / 5)], ["DEF", str(b.VIT + df[0])], ["ATQM", str(b.INT * 2)], ["DEFM", str(b.INT / 2 + b.VIT / 5 + df[1])],
		["Precisão", str(b.DES + lv)], ["Esquiva", str(b.AGI + lv)], ["Crítico", ("%.1f" % (b.SOR * 0.3)).replace(".", ",") + "%"],
		["Vel. Atq.", ("%.2f" % (1.0 + b.AGI * 0.02)).replace(".", ",")]]


func atr_add(k: String, d: int) -> void:
	if d > 0 and int(atr.pts) > 0:
		atr.base[k] = int(atr.base[k]) + 1
		atr.pts = int(atr.pts) - 1
	elif d < 0 and int(atr.base[k]) > 5:
		atr.base[k] = int(atr.base[k]) - 1
		atr.pts = int(atr.pts) + 1
	else:
		return
	save_atr()
	_recalc()


# ---------- habilidades (sklV474): cada nível dano +15% e recarga menor (4% até o nível 10, depois 0,8%) ----------
static func teto_hab(l: int) -> int:
	return MAXS + 10 * int(l / 30)


func skill_lv(k: String) -> int:
	return clampi(int(skl.lv.get(k, 1)), 1, teto_hab(lv))


func dmg_mul(k: String) -> float:
	return 1.0 + 0.15 * (skill_lv(k) - 1) if k in SK else 1.0


func cd_mul(k: String) -> float:
	return (1.0 - 0.04 * (mini(skill_lv(k), 10) - 1) - 0.008 * maxi(0, skill_lv(k) - 10) if k in SK else 1.0) * (0.95 if Passivas.tem("a4") else 1.0) * (0.8 if k == "olhar" and Passivas.tem("s2") else 1.0) * (1.0 - Loot.ef("cd")) * (Passivas.current.el.recarga() if Passivas.current and Passivas.current.el != null else 1.0)


func skill_up(k: String) -> bool:
	if int(skl.pts) <= 0 or skill_lv(k) >= teto_hab(lv):
		return false
	skl.lv[k] = skill_lv(k) + 1
	skl.pts = int(skl.pts) - 1
	save_skl()
	return true


func save_skl() -> void:
	var f := FileAccess.open(SKL_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(skl))


func _night() -> bool:
	return monsters != null and monsters.is_night()


# a cada 30 níveis todos os chefes e monstros ficam 2 vezes mais fortes, na vida e no golpe (pedido do Samuel): 30 = 2x, 60 = 4x, 90 = 8x
const DEGRAU := 30
const TETO_GOLPE := 0.6                  # um golpe só nunca leva mais que isto da vida cheia


static func forca(l: int) -> float:
	return pow(2.0, floorf(l / float(DEGRAU)))


# vida de quem nasce sempre no nível do Jin (gelo, cavernas)
static func vida_gelo(hp: float, l: int) -> float:
	return hp * (1.0 + 0.15 * (l - 1)) * forca(l)


func scale(m: Dictionary) -> void:
	var T: Dictionary = Monsters.MON_T.get(m.t, {})
	if T.is_empty():
		return
	var r := randf()
	var l := clampi(lv + (-1 if r < 0.2 else (1 if r > 0.8 else 0)), 1, MAXLV)
	if T.has("gelo") or T.has("cav"):    # sempre no nível do Jin, como as onças
		m.lv = lv
		m.hpMax = vida_gelo(float(T.hp), lv)
		m.hp = m.hpMax
		return
	m.lv = l
	m.hpMax = float(T.hp) * (1.0 + 0.18 * (l - 1)) * forca(l)
	m.hp = m.hpMax


func maxes() -> Dictionary:
	var T := totals()
	return {"hp": round((Passivas.current.el.vida() if Passivas.current and Passivas.current.el != null else 1.0) * ((1.0 + Loot.ef("vida_max")) * 100.0 + (T.VIT - 5) * 6 + (lv - 1) * 5)) + (25 if Passivas.tem("f2") else 0), "mp": round((1.0 + Loot.ef("mana_max")) * 100.0 + (T.INT - 5) * 5 + (lv - 1) * 3) + (20 if Passivas.tem("m2") else 0)}


func _recalc() -> Dictionary:
	var M := maxes()
	if vitals:
		vitals.set_max(M.hp, M.mp)
	return M


func _process(dt: float) -> void:
	_recalc_t += dt
	if _recalc_t >= 0.5:   # setInterval(recalc, 500)
		_recalc_t = 0.0
		_recalc()


func _level_up() -> void:
	skl.pts = int(skl.pts) + 1
	save_skl()
	atr.pts = int(atr.pts) + 3
	save_atr()
	var M := _recalc()
	if vitals:
		vitals.set_values(M.hp, M.mp)
	if floats and player:
		floats.lvl_float("Nível %d!" % lv, Color("#ffcf5c"), player.global_position.x, player.global_position.y, true)
		floats.level_ring()
		if lv % 30 == 0:
			get_tree().create_timer(2.7).timeout.connect(func(): floats.lvl_float("Habilidades até o nível %d!" % teto_hab(lv), Color("#7fe6da"), player.global_position.x, player.global_position.y, true))
		if lv % DEGRAU == 0:
			get_tree().create_timer(1.8).timeout.connect(func(): floats.lvl_float("Os monstros ficaram 2x mais fortes!", Color("#ff8a5c"), player.global_position.x, player.global_position.y, true))
		if Passivas.current:
			get_tree().create_timer(0.9).timeout.connect(func(): floats.lvl_float("+1 ponto de passiva", Color("#7fe6da"), player.global_position.x, player.global_position.y, false))
	var au := GameAudio.current
	if au:
		au.tone(523, 1047, 0.35, 0.04, "triangle")
		get_tree().create_timer(0.14).timeout.connect(func(): au.tone(784, 1568, 0.3, 0.03, "triangle"))


# no nível máximo: o número do nível não muda, mas vem mais um ponto de passiva
func _upada_extra() -> void:
	if floats and player:
		floats.lvl_float("+1 ponto de passiva", Color("#ffcf5c"), player.global_position.x, player.global_position.y, true)
		floats.level_ring()
		get_tree().create_timer(0.9).timeout.connect(func(): floats.lvl_float("Elemental: %d de %d" % [upadas() - 50, UPADAS - 50], Color("#7fe6da"), player.global_position.x, player.global_position.y, false))
	var au := GameAudio.current
	if au:
		au.tone(523, 1047, 0.35, 0.04, "triangle")


func kill(m: Dictionary) -> int:
	var T: Dictionary = Monsters.MON_T.get(m.t, {})
	if T.is_empty():
		return 0
	if Passivas.tem("k6") and vitals:               # vale também no nível máximo, quando não há mais experiência a ganhar
		vitals.v.hp = minf(vitals.mx.hp, vitals.v.hp + vitals.mx.hp * 0.04)
	var x := float(T.hp) * (2.5 if T.has("gelo") or T.has("cav") else 4.0) * (1.0 + 0.1 * (int(m.get("lv", 1)) - 1)) * forca(int(m.get("lv", 1)))
	if (m.t == "slimeambar" or m.t == "tronco") and _night():
		x *= 1.5
	var gain := maxi(1, int(round(x)))
	if upadas() >= UPADAS:         # o Jin já está no máximo, mas a Albi continua aprendendo
		_albi_xp(gain)
		return 0
	add_xp(gain, m.x, m.y)
	return gain


func add_xp(gain: int, fx := INF, fy := INF) -> void:
	gain = int(round(gain * (1.0 + Loot.ef("xp"))))
	xp += gain
	if floats and fx != INF:
		floats.lvl_float("+%d XP" % gain, Color("#7fe6da"), fx, fy, false)
	while lv < MAXLV and xp >= need(lv):
		xp -= need(lv)
		lv += 1
		_level_up()
	while lv >= MAXLV and extra < UPADAS - MAXLV and xp >= precisa():
		xp -= precisa()
		extra += 1
		_upada_extra()
	if upadas() >= UPADAS:
		xp = 0
	_save()
	_albi_xp(gain)


# a companheira recebe a mesma experiência
func _albi_xp(q: float) -> void:
	var a = player.get_node_or_null("../Albi") if player else null
	if a:
		a.ganha_xp(q)


# atk(kind): multiplicador de dano e crítico
func atk(kind: String) -> Dictionary:
	var T := totals()
	var phys := PHYS.has(kind)
	var mag := kind == "fogo"
	var mul := 1.0
	if phys:
		mul = maxf(0.7, 1.0 + (T.FOR - 5) * 0.06)
	elif mag:
		mul = maxf(0.7, 1.0 + (T.INT - 5) * 0.06)
	var c: bool = (phys or mag) and randf() < T.SOR * 0.003 + (0.04 if Passivas.tem("a5") else 0.0) + (Passivas.current.el.critico() if Passivas.current and Passivas.current.el != null else 0.0)
	if c:
		mul *= 1.7 if Passivas.tem("k9") else 1.5
	if kind == "leao" or kind == "cristal":         # o leão e a duplicata usam o que o Jin tem de mais forte
		mul = maxf(0.7, 1.0 + (maxi(T.FOR, T.INT) - 5) * 0.06)
	mul *= dmg_mul(kind)
	if Loot.current:
		mul *= Loot.current.dano(kind)
	if Passivas.current:
		mul *= Passivas.current.dano(kind)
	return {"m": mul, "c": c}


# dmgIn(pow, m): dano que o Jin recebe (esquiva pela AGI, redução pela VIT)
func dmg_in(pw: float, m = null) -> int:
	var T := totals()
	var dodge := minf(0.4, maxf(0.0, (T.AGI - 5) * 0.012)) + (0.03 if Passivas.tem("a2") else 0.0) + (0.08 if Loot.current and Loot.current.veste("cachecolfogo") else 0.0)
	dodge += Loot.ef("esquiva")
	if randf() < dodge:
		if Passivas.current:
			Passivas.current.esquivou()
		if floats and player:
			floats.lvl_float("Esquiva", Color("#9fe8a0"), player.global_position.x, player.global_position.y, false)
		return 0
	var mlv: int = int(m.get("lv", 1)) if m is Dictionary else 1
	var fo := forca(mlv)
	var base := (pw if pw > 0 else 220.0) / 20.0 * (1.0 + 0.12 * (mlv - 1)) * fo
	var red := 100.0 / (100.0 + maxf(0.0, T.VIT - 5) * 4.0) * (0.94 if Passivas.tem("f3") else 1.0)
	if Loot.current:                                  # gelo e magia de pedra batem na defesa mágica; o resto, na física
		var magico: bool = m is Dictionary and (Monsters.MON_T.get(m.get("t", ""), {}).has("gelo") or m.get("st", "") in ["cast", "fury", "mag"])
		red *= 100.0 / (100.0 + 1.5 * float(Loot.current.defesa()[1 if magico else 0]))
		if m is Dictionary and Loot.aquecido() and Monsters.MON_T.get(m.get("t", ""), {}).has("gelo"):
			red *= Loot.ANTIGELO                      # Labareda do Dragão: proteção contra queimadura de gelo
	red *= 1.0 - Loot.ef("menos")
	red *= (Passivas.current.el.defende() if Passivas.current and Passivas.current.el != null else 1.0)
	if m is Dictionary and Monsters.MON_T.get(m.get("t", ""), {}).has("gelo"):
		red *= 1.0 - Loot.ef("gelo")
	if m is Dictionary and str(m.get("t", "")) == "dragao":
		red *= 1.0 - Loot.ef("fogo_def")
	var d := base * red
	d = minf(d, float(maxes().hp) * TETO_GOLPE)
	return maxi(1, int(round(d)))


func state() -> Dictionary:
	return {"lv": lv, "xp": xp if upadas() < UPADAS else 1, "need": precisa() if upadas() < UPADAS else 1, "extra": extra}
