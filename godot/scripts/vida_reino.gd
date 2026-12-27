extends Node
# Bichos e mato do Reino Nobre: os mesmos do Bosque (Insects, FlyingWildlife, BushesRabbits, SmallLife), com lugares de data/reino_vida.json (tools/reino_vida.py).
# Só o que está nas quadras em volta do Jin entra nas listas. Sem abelha-íris, besouro de diamante e libélula. Coelhos, grilos e vaga-lumes só fora da muralha. (sem class_name: entra em atualização)
const MURO := [Vector2(6600, 1300), Vector2(9400, 1300), Vector2(12050, 2050), Vector2(14100, 3450), Vector2(15150, 5200), Vector2(15150, 7150), Vector2(14100, 8950), Vector2(12050, 10350),
	Vector2(9450, 11100), Vector2(6550, 11100), Vector2(3950, 10300), Vector2(1900, 8900), Vector2(850, 7150), Vector2(850, 5200), Vector2(1950, 3450), Vector2(3900, 2050)]
const LADO := 1000.0

var cidade: Node
var main: Node
var o: Vector2
var d: Dictionary
var insetos: Insects
var aves: FlyingWildlife
var mato: BushesRabbits
var grilos: SmallLife
var capim: TallGrass
var _muro := PackedVector2Array()
var _quadra := Vector2i(-9999, 0)
var _i := 0                            # capim que ainda falta plantar
var _brilho: Node2D


func monta() -> void:
	o = cidade.o
	d = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_vida.json"))
	for p in MURO:
		_muro.append(p + o)
	var ys: Node2D = cidade.it.ysort
	var jin: Node2D = cidade.it.player
	insetos = Insects.new()
	aves = FlyingWildlife.new()
	mato = BushesRabbits.new()
	grilos = SmallLife.new()
	for n in [insetos, aves, mato, grilos]:
		n.ysort = ys
		n.player = jin
		n.solar = main.solar
		add_child(n)
	insetos.list = []
	aves.list = []
	mato.livre = _campo
	grilos.critters = mato
	grilos.leaves_on = false
	_brilho = Node2D.new()
	_brilho.material = main._firefly_glow.material
	_brilho.draw.connect(func(): insetos.draw_glows(_brilho))
	main._firefly_glow.get_parent().add_child(_brilho)
	insetos.glow_layer = _brilho


# grama livre do lado de fora da muralha
func _campo(x: float, y: float) -> bool:
	var p := Vector2(x, y)
	if Geometry2D.is_point_in_polygon(p, _muro):
		return false
	for e in [Vector2.ZERO, Vector2(-18, 0), Vector2(18, 0), Vector2(0, -12)]:
		if cidade.piso(p + e) != "grama" or cidade.barra(p + e - o):
			return false
	return not Torre.no_circulo(p)


func _perto(l: Dictionary, k: Vector2i) -> Array:
	var r := []
	for y in range(-1, 2):
		for x in range(-1, 2):
			r.append_array(l.get("%d,%d" % [k.x + x, k.y + y], []))
	return r


func update(v: Rect2, dt: float, arvores: Array) -> void:
	for n in 900:                          # o capim novo entra aos poucos, sem travar a chegada
		if _i >= d.tufts.size():
			break
		capim.poe_tufo(d.tufts[_i])
		_i += 1
	var p: Vector2 = cidade.it.player.global_position
	var k := Vector2i((p / LADO).floor())
	if k != _quadra:
		_quadra = k
		insetos.list = _perto(d.insetos, k)
		aves.list = _perto(d.aves, k)
		_arbustos(_perto(d.arbustos, k))
	mato.anim = main.critters.anim
	mato.update(v, dt)
	insetos.foliage_clock = main.foliage_clock
	insetos.update(v)
	aves.visible_trees = arvores
	aves.update(v)
	grilos.update(v)
	_brilho.visible = main.light


func _arbustos(l: Array) -> void:
	var tem := {}
	for a in l:
		tem[Vector2i(int(a[0]), int(a[1]))] = a
	var fica := []
	for b in mato.bushes:
		var c := Vector2i(int(b.x), int(b.y))
		if tem.has(c):
			fica.append(b)
			tem.erase(c)
		else:
			b.ok = false
			b.spr.queue_free()
	for c in tem:
		var spr := Sprite2D.new()
		spr.texture = mato._bush_tex
		spr.centered = false
		spr.region_enabled = true
		spr.material = mato._bush_mat
		spr.self_modulate = Color(0, 1, 0, 1)      # canal azul em zero: sem escurecer
		spr.visible = false
		mato.ysort.add_child(spr)
		fica.append({"x": float(c.x), "y": float(c.y), "cell": int(tem[c][2]), "ok": true, "next": 0.0, "placed": true, "shake": 0.0, "spr": spr})
	mato.bushes = fica


# o Jin saiu da cidade: nada fica na tela nem na conta
func some() -> void:
	_quadra = Vector2i(-9999, 0)
	insetos.list = []
	aves.list = []
	_arbustos([])
	for l in [insetos._pool, aves._pool]:
		for e in l:
			e.node.visible = false
	for r in mato.rabbits:
		r.spr.visible = false
		r.state = -1
		r.bush = null
	for g in grilos.grilos:
		g.state = -1
		if g.has("node"):
			g.node.visible = false
	insetos._glows.clear()
	_brilho.visible = false
