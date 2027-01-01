extends RefCounted
# As três obras do acampamento (1/1). Fornalha: derrete peças em Essência de Âmbar. Bigorna: gasta essência e moedas para subir de +1 a +5.
# Altar: uma peça +5 sobe de raridade e volta como +2. O "+" mora na própria peça (campo "m"). Tela: obras_ui.gd; no mapa: forja.gd.
const Nuc := preload("res://scripts/nucleos.gd")
const SAVE := "user://obras.json"
const MAX := 5
const RENDE := {"c": 1, "a": 3, "e": 12, "l": 30}
const CUSTO := {"c": [2, 40], "a": [4, 120], "e": [8, 400], "l": [14, 900]}          # [essência, moedas] vezes o próximo "+"
const SOBE := {"c": ["a", 20, 500], "a": ["l", 60, 3000], "e": ["l", 60, 3000]}
const NOMES := {"c": "Comum", "a": "Ambarina", "e": "Épica", "l": "Lendária"}
static var ess := 0
static var derreteu := 0
static var bateu := 0
static var _lido := false


static func le() -> void:
	if _lido:
		return
	_lido = true
	var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE)) if FileAccess.file_exists(SAVE) else null
	if j is Dictionary:
		ess = maxi(0, int(j.get("ess", 0)))
		derreteu = int(j.get("derreteu", 0))
		bateu = int(j.get("bateu", 0))


static func grava() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"ess": ess, "derreteu": derreteu, "bateu": bateu}))


static func serve(it) -> bool:
	return it != null and Loot.IT[it.k].s.trim_suffix("2") in Loot.SLOTS


static func m(it: Dictionary) -> int:
	return int(it.get("m", 0))


# o que a fornalha devolve: a raridade e metade da essência já gasta nela
static func rende(it: Dictionary) -> int:
	return int(RENDE[it.q]) + int(CUSTO[it.q][0]) * m(it) * (m(it) + 1) / 4


static func custo(it: Dictionary) -> Array:
	var n := m(it) + 1
	return [int(CUSTO[it.q][0]) * n, int(CUSTO[it.q][1]) * n]


# para onde ela sobe no altar ("" se já está no alto ou se é peça de loja, que nasce na raridade dela)
static func proxima(it: Dictionary) -> String:
	if Loot.Itens.L.has(it.k) or not SOBE.has(it.q):
		return ""
	return SOBE[it.q][0]


static func derrete(loot: Loot, i: int) -> int:
	le()
	var it = loot.bag[i]
	if not serve(it) or it.get("f", false):
		return 0
	var n := rende(it)
	loot.bag[i] = null
	ess += n
	derreteu += 1
	grava()
	loot.save()
	return n


static func _simples(it) -> bool:
	return serve(it) and it.q == "c" and m(it) == 0 and not it.get("f", false)


static func comuns(loot: Loot) -> int:
	return loot.bag.filter(func(it): return _simples(it)).size()


# várias de uma vez: [lugares na mochila]
static func derrete_varias(loot: Loot, l: Array) -> int:
	le()
	var n := 0
	for i in l:
		var it = loot.bag[i]
		if serve(it) and not it.get("f", false):
			n += rende(it)
			loot.bag[i] = null
			derreteu += 1
	ess += n
	grava()
	loot.save()
	return n


static func derrete_comuns(loot: Loot) -> int:
	le()
	var n := 0
	for i in loot.bag.size():
		if _simples(loot.bag[i]):
			n += rende(loot.bag[i])
			loot.bag[i] = null
			derreteu += 1
	ess += n
	grava()
	loot.save()
	return n


static func fortalece(loot: Loot, it: Dictionary) -> bool:
	le()
	var c := custo(it)
	if m(it) >= MAX or ess < c[0] or loot.moedas < c[1]:
		return false
	ess -= c[0]
	loot.paga(c[1])
	it.m = m(it) + 1
	bateu += 1
	grava()
	loot.save()
	return true


static func transmuta(loot: Loot, it: Dictionary) -> bool:
	le()
	var q := proxima(it)
	if q == "" or m(it) < MAX or ess < SOBE[it.q][1] or loot.moedas < SOBE[it.q][2]:
		return false
	ess -= int(SOBE[it.q][1])
	loot.paga(int(SOBE[it.q][2]))
	it.q = q
	it.m = 2
	grava()
	loot.save()
	return true


static func funde(k: String) -> bool:
	le()
	Nuc.le()
	if not Nuc.g.has(k) or int(Nuc.g[k]) >= Nuc.GRAUS or int(Nuc.r.get(k, 0)) < Nuc.repetidos(k) or ess < Nuc.essencia(k):
		return false
	ess -= Nuc.essencia(k)
	Nuc.r[k] = int(Nuc.r[k]) - Nuc.repetidos(k)
	Nuc.g[k] = int(Nuc.g[k]) + 1
	grava()
	Nuc.grava()
	return true
