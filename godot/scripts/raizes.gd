class_name Raizes
# Raízes das árvores grandes (tools/raizes.py): cada faixa entra na fila de desenho na altura em que encosta no chão,
# e as partes grossas barram o passo do Jin.
static var _d := {}
static var _bits := {}
static var ligado := true        # testes


static func dados() -> Dictionary:
	if _d.is_empty():
		_d = JSON.parse_string(FileAccess.get_file_as_string("res://data/raizes.json"))
	return _d


# põe as faixas em "dentro" (nó com y_sort_enabled, origem no pé do tronco); e = px do mundo por px da arte
static func monta(nome: String, pe: Vector2, e: float, dentro: Node2D, camada: Callable, brilho: Material, fase := 0.0) -> void:
	var tex: Texture2D = load("res://assets/arvores/%s_raizes.png" % nome)
	var gem: Texture2D = load("res://assets/arvores/%s_gemas_raizes.png" % nome) if brilho else null
	for f in dados()[nome].faixas:
		var no := Node2D.new()
		no.position = Vector2(0, float(f.d) * e)
		var canto := Vector2(float(f.x) - pe.x, float(f.y) - pe.y) * e - no.position
		var reg := Rect2(f.r[0], f.r[1], f.r[2], f.r[3])
		var s: Sprite2D = camada.call(tex, canto.x, canto.y, Vector2(e, e), true)
		s.region_enabled = true
		s.region_rect = reg
		no.add_child(s)
		if gem and f.g:
			var g: Sprite2D = camada.call(gem, canto.x, canto.y, Vector2(e, e))
			g.region_enabled = true
			g.region_rect = reg
			g.material = brilho
			g.self_modulate = Color(fase, 0, 0, 1)
			g.set_meta("brilho", true)
			no.add_child(g)
		dentro.add_child(no)


static func _bit(nome: String, dx: float, dy: float) -> bool:
	# dx, dy na arte, a partir do canto do desenho
	var c: Dictionary = dados()[nome].col
	var x := int(floor(dx / float(c.c)))
	var y := int(floor((dy - float(c.y0)) / float(c.c)))
	if x < 0 or y < 0 or x >= int(c.w) or y >= int(c.h):
		return false
	if not _bits.has(nome):
		_bits[nome] = Marshalls.base64_to_raw(c.b)
	var i := y * int(c.w) + x
	return (_bits[nome][i >> 3] >> (i & 7)) & 1 == 1


# o pé do Jin (um pouco para cada lado) encosta numa raiz?
static func bate(nome: String, foot: Vector2, pe: Vector2, e: float, px: float, py: float) -> bool:
	if not ligado:
		return false
	var dy := (py - foot.y) / e + pe.y
	for o: float in [-7.0, 0.0, 7.0]:
		if _bit(nome, (px + o - foot.x) / e + pe.x, dy):
			return true
	return false


# dicionário de main.arvore
static func bate_em(t: Dictionary, px: float, py: float) -> bool:
	if not t.has("rz") or absf(px - float(t.x)) > float(t.w) * 0.5 or absf(py - float(t.sy)) > float(t.h) * 0.25:
		return false
	var r: Array = t.rz
	return bate(r[0], Vector2(t.x, t.sy), r[1], r[2], px, py)


# os desenhos de uma árvore, de trás para a frente
static func desenhos(arv: Node2D) -> Array:
	var r := []
	var nos := arv.get_children()
	nos.sort_custom(func(a, b): return a.position.y < b.position.y)
	for n in nos:
		if n is Sprite2D:
			r.append(n)
		for c in n.get_children():
			if c is Sprite2D and not c.has_meta("brilho") and not c.has_meta("chao"):
				r.append(c)
	return r
