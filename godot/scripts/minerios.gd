extends RefCounted
# Minérios das cavernas (1/1; arte do Samuel: tools/arte_minerios.py). Nascem em lugares aleatórios, só em chão livre, e cada andar traz os seus
# mais todos os dos andares de cima. Quem colhe é a Albi (albi_mina.gd); o que ela guarda vira item em craft.gd.
const SAVE := "user://minerios.json"
# nome, primeiro andar, cor, quanto aparece, quantos dá, brilha no escuro
const LISTA := {
	"pedra": ["Lasca de Pedra", 1, Color("#a8aab2"), 5.0, [2, 3], 0.0], "carvao": ["Carvão", 1, Color("#6c7080"), 4.0, [2, 3], 0.0],
	"cobre": ["Pepita de Cobre", 1, Color("#e88a50"), 3.5, [1, 3], 0.0], "ferro": ["Pepita de Ferro", 2, Color("#c8a898"), 3.5, [1, 3], 0.0],
	"ambar": ["Gota de Âmbar", 2, Color("#ffb03c"), 3.0, [1, 2], 0.5], "prata": ["Pepita de Prata", 3, Color("#e4ecf8"), 2.6, [1, 2], 0.0],
	"ouro": ["Pepita de Ouro", 4, Color("#ffd24c"), 2.2, [1, 2], 0.0], "gelo": ["Cristal de Gelo", 5, Color("#8fd8ff"), 2.4, [1, 2], 0.6],
	"fogo": ["Pedra de Fogo", 7, Color("#ff7a30"), 2.2, [1, 2], 0.7], "estelar": ["Estrela de Âmbar", 10, Color("#fff0b0"), 0.9, [1, 1], 0.9]}
const QUANTOS := 30                         # por andar, ao mesmo tempo
const VOLTA := 150.0                        # segundos até nascer outro no lugar de um colhido, sempre longe do Jin
const E := 0.33                             # escala da arte no mundo
const PROIBIDAS := ["chefe", "mirante", "campo"]
static var tem := {}
static var _lido := false
static var _ic := {}
var g                                       # gruta.gd
var L: Array = []                           # {k, p, no, spr, tr, vivo, f}
var _nasce: Array = []                      # horas em que nasce mais um
var _D: Dictionary
var _tx: Texture2D
var _sh: Shader
var t := 0.0


static func le() -> void:
	if _lido:
		return
	_lido = true
	var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE)) if FileAccess.file_exists(SAVE) else null
	if j is Dictionary:
		for k in LISTA:
			tem[k] = clampi(int(j.get(k, 0)), 0, 9999)


static func grava() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(tem))


static func soma(k: String, n: int) -> void:
	le()
	tem[k] = clampi(int(tem.get(k, 0)) + n, 0, 9999)
	grava()


static func qtd(k: String) -> int:
	le()
	return int(tem.get(k, 0))


static func icone(k: String) -> Texture2D:
	if not _ic.has(k):
		_ic[k] = load("res://assets/ui/inv/it_mn_%s.png" % k)
	return _ic[k]


func _init(gr) -> void:
	g = gr
	_D = JSON.parse_string(FileAccess.get_file_as_string("res://data/minerios.json"))
	_tx = load("res://assets/minerios/minerios.webp")
	_sh = load("res://scripts/minerio.gdshader")


func andar() -> int:
	return int(g.s.trim_prefix("gruta")) if g.s.begins_with("gruta") else 0


# os do andar e os de cima; os novos do andar aparecem bem mais
func sorteia(n: int) -> String:
	var tot := 0.0
	var ps := {}
	for k in LISTA:
		if int(LISTA[k][1]) <= n:
			ps[k] = float(LISTA[k][3]) * (2.4 if int(LISTA[k][1]) == n else 1.0)
			tot += ps[k]
	var r := randf() * tot
	for k in ps:
		r -= ps[k]
		if r <= 0.0:
			return k
	return ps.keys()[0]


# chão livre de verdade: longe de parede, lago, rio, buraco, rocha, planta, entulho, ninho, passagem e de outro minério
func livre(p: Vector2) -> bool:
	for r in [0.0, 0.55, 1.0]:
		for i in 12:
			var q: Vector2 = p + Vector2(cos(TAU * i / 12.0) * 58.0, sin(TAU * i / 12.0) * 34.0) * r
			if g.barra(q.x, q.y) or g.raso(q):
				return false
	for dy in [44.0, 72.0, 104.0]:                      # a parede da frente não pode tapar
		for dx in [-36.0, 0.0, 36.0]:
			if g.parede(p.x + dx, p.y + dy):
				return false
	var o: Vector2 = g.o()
	var q: Vector2 = p - o
	for pc in g.d.pecas:
		var dx: float = absf(float(pc[1]) - q.x)
		if dx > 190.0:
			continue
		var dy: float = float(pc[2]) - q.y              # positivo: a peça está na frente e pode cobrir
		var n: String = pc[0]
		var larga: float = 150.0 if n.begins_with("rocha") or n.begins_with("coluna") else (128.0 if n in ["carrinho", "carrinho2", "quebrado", "tombado", "semroda", "ambarG", "ambarG2", "ambarG3", "ambarG4", "ambarG5", "escora", "tronco", "raizes"] else (168.0 if n.begins_with("samambaia") or n in ["moita", "folhao", "cipo"] else 116.0))
		if dx < larga and dy > -92.0 and dy < (230.0 if n.begins_with("coluna") else 150.0):
			return false
	for x in g.d.get("colunas", []):
		if x is Array and x.size() >= 3 and (x[0] is float or x[0] is int) and Vector2((float(x[0]) - q.x) / 150.0, (float(x[1]) - q.y) / 130.0).length() < 1.0:
			return false
	for n in ["entrada", "porta", "chefe", "desce", "mirante"]:
		if g.d.has(n) and Vector2(g.d[n][0], g.d[n][1]).distance_to(q) < 280.0:
			return false
	if g.DESCIDA.has(g.s) and (g.DESCIDA[g.s] as Vector2).distance_to(q) < 260.0:
		return false
	if g.PASSAGEM.has(g.s) and (g.PASSAGEM[g.s] as Vector2).distance_to(q) < 260.0:
		return false
	if g.campo.ligado and g.campo.dentro_do_campo(p, 110.0):
		return false
	for n in g._ninhos:
		if n.p.distance_to(p) < 120.0:
			return false
	if g.s == "gruta2" and q.distance_to(Vector2(4022, 5400)) < 240.0:
		return false
	return L.all(func(x): return x.p.distance_to(p) > 260.0)


func _lugar(longe_de = null):
	var ss: Array = g.d.salas.filter(func(x): return not x[0] in PROIBIDAS)
	for i in 160:
		var x: Array = ss[randi() % ss.size()]
		var a := randf() * TAU
		var r := sqrt(randf()) * 0.90
		var p: Vector2 = g.o() + Vector2(float(x[1]) + cos(a) * r * float(x[3]), float(x[2]) + sin(a) * r * float(x[4]))
		if longe_de != null and p.distance_to(longe_de) < 900.0:
			continue
		if livre(p):
			return p
	return null


func _poe(k: String, p: Vector2) -> Dictionary:
	var r: Array = _D[k]
	var no := Node2D.new()
	no.position = p
	var larg: float = r[2] * E
	for i in 2:                                         # encosta no chão
		var so := Sprite2D.new()
		so.texture = g.it.torre._floco
		so.modulate = Color8(9, 7, 13, [120, 215][i])
		so.scale = Vector2(larg * [1.16, 0.90][i], [25.0, 13.0][i]) / 16.0
		so.position = Vector2([4, 1][i], [-4, -5][i])
		so.z_index = -11
		no.add_child(so)
	var s := Sprite2D.new()
	s.texture = _tx
	s.region_enabled = true
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.scale = Vector2(E * (1.0 if randf() < 0.5 else -1.0), E)
	s.offset = Vector2(0, -r[3] * 0.5 + 14.0)
	var mt := ShaderMaterial.new()
	mt.shader = _sh
	var c: Color = LISTA[k][2]
	mt.set_shader_parameter("cor", Vector3(c.r, c.g, c.b))
	s.material = mt
	no.add_child(s)
	g.it.ysort.add_child(no)
	var x := {"k": k, "p": p, "no": no, "spr": s, "vivo": true, "alto": r[3] * E, "larg": larg, "f": randf() * TAU, "tr": {"p": p + Vector2(0, -8), "rx": larg * 0.36, "ry": 13.0}}
	_trava(x, true)
	L.append(x)
	return x


func _trava(x: Dictionary, on: bool) -> void:
	var tr: Dictionary = x.tr
	for cx in range(int(floor((tr.p.x - tr.rx - 12.0) / 256.0)), int(floor((tr.p.x + tr.rx + 12.0) / 256.0)) + 1):
		for cy in range(int(floor((tr.p.y - tr.ry - 8.0) / 256.0)), int(floor((tr.p.y + tr.ry + 8.0) / 256.0)) + 1):
			var ce := Vector2i(cx, cy)
			if on:
				if not g._celas.has(ce):
					g._celas[ce] = []
				g._celas[ce].append(tr)
			elif g._celas.has(ce):
				g._celas[ce].erase(tr)


func monta() -> void:
	limpa()
	var n := andar()
	for i in QUANTOS:
		var p = _lugar()
		if p != null:
			_poe(sorteia(n), p)


func limpa() -> void:
	for x in L:
		_trava(x, false)
		if is_instance_valid(x.no):
			x.no.queue_free()
	L.clear()
	_nasce.clear()


# a Albi terminou com ele
func some(x: Dictionary) -> void:
	_trava(x, false)
	L.erase(x)
	x.no.queue_free()
	_nasce.append(t + VOLTA * randf_range(0.8, 1.3))


func anda(view: Rect2, jin: Vector2, dt: float) -> void:
	t += dt
	if not _nasce.is_empty() and t > float(_nasce[0]):
		_nasce.pop_front()
		var p = _lugar(jin)
		if p != null:
			_poe(sorteia(andar()), p)
	var v := view.grow(120.0)
	for x in L:
		x.no.visible = v.has_point(x.p)
		if x.no.visible and x.vivo:                     # um lampejo passa por ele de vez em quando
			var u := fmod(t * 0.45 + float(x.f), 3.2)
			x.spr.material.set_shader_parameter("brilho", 0.9 * sin(u / 0.5 * PI) if u < 0.5 else 0.0)


func perto(p: Vector2):
	var m = null
	var md := 1.0
	for x in L:
		if x.vivo:
			var d: float = ((x.p + Vector2(0, -8) - p) / Vector2(104.0, 84.0)).length_squared()
			if d < md:
				md = d
				m = x
	return m


func luz(focos: Array, v: Rect2) -> void:
	var it = g.it
	if not g._noite.is_empty():                         # no Bosque de Cogumelos só os cogumelos iluminam
		return
	for x in L:
		if not v.grow(90.0).has_point(x.p):
			continue
		var b: float = LISTA[x.k][5]
		var c: Color = LISTA[x.k][2]
		focos.append([x.p + Vector2(0, -20), 74.0 + 90.0 * b, 0.34 + 0.42 * b])
		if b > 0.0 and x.vivo:
			var f := 0.86 + 0.14 * sin(t * 1.9 + float(x.f))
			it._brilho(it.torre._floco, x.p + Vector2(0, -24), 62.0, 54.0, Color(c, 0.20 * b * f))
