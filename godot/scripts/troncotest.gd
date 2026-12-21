extends Node
# --troncotest=pasta: em uma árvore de cada tipo, põe o Jin encostado no tronco por trás (centro e lados),
# descendo rente ao tronco, e na frente; tira um recorte de cada posição e junta tudo numa folha só
var out := ""
var t := 0.0
var fila: Array = []      # [nome, posição do Jin, centro do recorte]
var k := -1
var espera := 0.0
var folha: Image
var cel := Vector2i(260, 300)

func _ready() -> void:
	var m = get_parent()
	var vistos := {}
	for tr in m._trees:
		var v := int(tr.v)
		if vistos.has(v):
			continue
		vistos[v] = true
		var poly := PackedVector2Array()
		for q in tr.poly:
			poly.append(Vector2(q[0], q[1]))
		var x0: float = tr.x
		var pts := []
		for f in [0.0, -0.12, 0.12]:
			var x: float = x0 + float(tr.w) * f
			var c: Vector2 = m._poly_col(poly, x)
			if c.x == INF:
				continue
			pts.append(["v%d atrás %+.2f" % [v, f], Vector2(x, c.x - 1.0)])
			pts.append(["v%d meio %+.2f" % [v, f], Vector2(x, (c.x + c.y) * 0.5 - 4.0)])
		var cf: Vector2 = m._poly_col(poly, x0)
		pts.append(["v%d frente" % v, Vector2(x0, cf.y + 3.0)])
		for p in pts:
			fila.append([p[0], p[1], Vector2(float(tr.x), float(tr.y) - float(tr.h) * 0.25)])
	var cols := 7
	var rows := int(ceil(fila.size() / float(cols)))
	folha = Image.create(cel.x * cols, cel.y * rows, false, Image.FORMAT_RGB8)
	print("posições: ", fila.size())

func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	jin.set_physics_process(false)
	if t < 3.0:
		return
	if k >= 0:
		jin.global_position = fila[k][1]
	jin.modulate = Color(3, 0, 3, 1)
	RenderingServer.global_shader_parameter_set("jin_hole", Vector4.ZERO)
	for n in m._tree_nodes:
		n.modulate.a = 1.0
	espera -= dt
	if espera > 0.0:
		return
	if k >= 0:
		var img: Image = get_tree().root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var vs := img.get_size()
		var c := Vector2i(vs.x / 2, int(vs.y * 0.58) - 60)
		var r := Rect2i(c - cel / 2, cel).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		var cols := 7
		folha.blit_rect(img, r, Vector2i((k % cols) * cel.x, (k / cols) * cel.y))
	if k >= 0 and k < 7:   # DEPURA
		var px: float = fila[k][1].x
		var py: float = fila[k][1].y
		for tr in m._trees:
			if absf(px - float(tr.x)) < float(tr.w) / 2.0 + 40.0 and py > float(tr.y) - float(tr.h) and py < float(tr.y) + 40.0:
				var n: Node2D = m._tree_nodes[int(tr.i)]
				print(k, " árvore ", tr.i, " v", tr.v, " sy ", tr.sy, " nó ", n.position.y, " jin ", py, " lado ", m.jin_tree_side(tr, px, py), " visível ", m.visible_trees.has(tr), " vis ", n.visible)
	k += 1
	if k >= fila.size():
		folha.save_png(out + "/troncos.png")
		for i in fila.size():
			print(i, " ", fila[i][0])
		get_tree().quit()
		return
	jin.global_position = fila[k][1]
	espera = 0.3
