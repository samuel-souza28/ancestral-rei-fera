class_name Vitals
extends Node
# Vida e mana do Jin (vitalV468js da v508): golpe de monstro tira pow/20 (ou o dano do nível); a vida
# volta 3% por segundo 5 s depois do último golpe; a mana volta 5% por segundo; com zero de vida o Jin desmaia (desmaio.gd).
# Habilidades 1–5 custam mana; sem mana a habilidade não sai e a curva azul pisca.

const COST := {"garras": 12, "rugido": 20, "olhar": 15, "punhos": 18, "pisadas": 22}
const HP_REGEN := 3.0
const HP_DELAY := 5.0
const MP_REGEN := 5.0

var mx := {"hp": 100.0, "mp": 100.0}
var v := {"hp": 100.0, "mp": 100.0}
var show := {"hp": 100.0, "mp": 100.0}
var trail := {"hp": 100.0, "mp": 100.0}
var hold := {"hp": 0.0, "mp": 0.0}
var flash := {"hp": 0.0, "mp": 0.0}
var last_hit := -1e9
var clock := 0.0
var fighting_train := false        # treino com o Lobo: não gasta vida nem mana
var dmg_in: Callable              # __lvl.dmgIn(pow, m), quando existir


func _process(dt: float) -> void:
	dt = minf(0.1, dt)
	clock += dt
	if v.hp < mx.hp and clock - last_hit > HP_DELAY - (2.0 if Passivas.tem("f6") else 0.0):
		v.hp = minf(mx.hp, v.hp + HP_REGEN * mx.hp / 100.0 * dt * (1.0 + Loot.ef("vida_volta")) * (Passivas.current.el.vida_volta() if Passivas.current and Passivas.current.el != null else 1.0))
	if v.mp < mx.mp:
		v.mp = minf(mx.mp, v.mp + MP_REGEN * mx.mp / 100.0 * dt * (1.0 + Loot.ef("mana_volta")) * (Passivas.current.mana_volta() if Passivas.current else 1.0) * (1.4 if Loot.current and Loot.current.veste("mantofogo") else 1.0))
	for s in ["hp", "mp"]:
		var target: float = v[s]
		var sh: float = show[s]
		if sh > target:
			sh = maxf(target, sh - (sh - target) * minf(1.0, dt * 14.0) - 0.5)
		elif sh < target:
			sh = target
		show[s] = sh
		if trail[s] > show[s]:
			if hold[s] > 0.0:
				hold[s] -= dt
			else:
				trail[s] = maxf(show[s], trail[s] - 60.0 * dt)
		else:
			trail[s] = show[s]
		if flash[s] > 0.0:
			flash[s] = maxf(0.0, flash[s] - dt)


func hurt(pow: float, m = null) -> int:
	if fighting_train or (Passivas.current and Passivas.current.no_ar()):
		return 0
	if Loot.efe != null and Loot.efe.escudo():
		return 0
	var dmg := int(round((pow if pow > 0 else 220.0) / 20.0))
	if dmg_in.is_valid():
		dmg = int(dmg_in.call(pow, m))
	if Passivas.current and dmg > 0:
		dmg = Passivas.current.recebe(dmg)
	if dmg > 0 and Loot.current and Loot.current.veste("peitoralfogo"):
		dmg = maxi(1, int(round(dmg * 0.85)))
	var ms = load("res://scripts/missoes.gd").atual                 # a armadura da Brena (presente da missão 20)
	if dmg > 0 and ms != null and ms.tem.has("peitoral_brena"):
		dmg = maxi(1, int(round(dmg * 0.9)))
	var ah = load("res://scripts/albi_habil.gd").atual            # Escudo de Geleia da Albi
	if dmg > 0 and ah != null:
		dmg = ah.segura(dmg)
	if dmg <= 0:
		return 0
	v.hp = maxf(0.0, v.hp - dmg)
	hold.hp = 0.45
	last_hit = clock
	if Passivas.current:
		Passivas.current.feriu()
		if Passivas.current.el != null:
			Passivas.current.el.feriu(dmg, m)
	if Loot.current:
		Loot.current.devolve(dmg, m)
	return dmg


static func custo(k: String) -> float:
	return roundf(float(COST.get(k, 0)) * (0.88 if Passivas.tem("m9") else 1.0) * (1.0 - Loot.ef("custo")) * (0.8 if Loot.current and Loot.current.veste("grimoriofogo") else 1.0))


func can_cast(k: String) -> bool:
	if fighting_train:
		return true
	var c: float = custo(k)
	if v.mp >= c:
		return true
	flash.mp = 0.6
	return false


func spend(k: String) -> void:
	if fighting_train:
		return
	var c: float = custo(k)
	if c <= 0:
		return
	v.mp = maxf(0.0, v.mp - c)
	hold.mp = 0.35


func set_max(h: float, m: float) -> void:
	for pair in [["hp", h], ["mp", m]]:
		var s: String = pair[0]
		var val: float = pair[1]
		if not (val > 0) or val == mx[s]:
			continue
		var d: float = val - mx[s]
		mx[s] = val
		if d > 0:
			v[s] += d
		v[s] = minf(val, v[s])
		show[s] = minf(val, show[s] + maxf(d, 0.0))
		trail[s] = show[s]


# __vital.set(hp, mp)
func set_values(hp = null, mp = null) -> void:
	if hp != null:
		if hp < v.hp:
			hold.hp = 0.45
		v.hp = clampf(hp, 0.0, mx.hp)
		last_hit = clock
	if mp != null:
		if mp < v.mp:
			hold.mp = 0.35
		v.mp = clampf(mp, 0.0, mx.mp)
