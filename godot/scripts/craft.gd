extends RefCounted
# As receitas que a Albi sabe fazer com os minérios (1/1). Quanto melhor o ritmo do jogador (albi_craft.gd), melhor sai: 0 a 6 pontos.
const Min := preload("res://scripts/minerios.gd")
const LISTA := [
	{"k": "emp_tocha", "n": 2, "de": {"carvao": 3, "pedra": 1}}, {"k": "arm_amolar", "n": 1, "de": {"pedra": 5}},
	{"k": "arm_estrepe", "n": 5, "de": {"ferro": 2, "pedra": 2}}, {"k": "cor_fogo", "n": 2, "de": {"carvao": 4, "ambar": 1}},
	{"k": "essencia", "n": 6, "de": {"ambar": 3}}, {"k": "joi_po", "n": 1, "de": {"prata": 3, "ouro": 2}},
	{"k": "elmo", "de": {"cobre": 6, "carvao": 3}}, {"k": "botas", "de": {"ferro": 4, "pedra": 6}}, {"k": "armadura", "de": {"ferro": 8, "carvao": 4}},
	{"k": "varinha", "de": {"ambar": 4, "cobre": 4}}, {"k": "amuleto", "de": {"prata": 4, "ambar": 3}},
	{"k": "anelredemoinho", "de": {"prata": 5, "ouro": 1}}, {"k": "aneltrancado", "de": {"ouro": 4, "prata": 2}}]


static func nome(r: Dictionary) -> String:
	return "Essência de Âmbar" if r.k == "essencia" else Loot.IT[r.k].n


static func icone(loot: Loot, r: Dictionary) -> Texture2D:
	return Min.icone("ambar") if r.k == "essencia" else loot.icon(r.k)


static func pode(r: Dictionary) -> bool:
	for k in r.de:
		if Min.qtd(k) < int(r.de[k]):
			return false
	return true


static func cabe(loot: Loot, r: Dictionary) -> bool:
	if r.k == "essencia" or loot.bag.has(null):
		return true
	return r.has("n") and loot.bag.any(func(x): return x != null and x.k == r.k and int(x.get("n", 1)) + int(r.n) * 2 <= 99)


static func gasta(r: Dictionary) -> void:
	for k in r.de:
		Min.soma(k, -int(r.de[k]))


# entrega o item e devolve [nome para mostrar, cor]
static func entrega(loot: Loot, r: Dictionary, pontos: int) -> Array:
	if r.has("n"):
		var n: int = int(r.n) + (int(ceil(r.n * 0.5)) if pontos >= 3 else 0) + (int(ceil(r.n * 0.5)) if pontos >= 6 else 0)
		if r.k == "essencia":
			var ob = load("res://scripts/obras.gd")
			ob.le()
			ob.ess += n
			ob.grava()
		else:
			loot.junta(r.k, n)
		return ["+%d %s" % [n, nome(r)], Color("#ffcf5c")]
	var it := {"k": r.k, "q": "c"}
	if pontos >= 3:
		it.q = "a"
	if pontos >= 5:
		it.m = pontos - 4
	if pontos >= 6 and randf() < 0.15:
		it.q = "l"
	loot.add_to_bag(it)
	return [Loot.item_name(it) + "!", Loot.COR[it.q]]


static func texto(r: Dictionary) -> String:
	if r.has("n"):
		return "Faz %d. No ritmo certo, até %d." % [r.n, int(r.n) + 2 * int(ceil(r.n * 0.5))]
	return "No ritmo certo sai Ambarina, e até com +2."
