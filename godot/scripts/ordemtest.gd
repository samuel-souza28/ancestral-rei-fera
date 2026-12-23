extends Node
# --ordemtest=pasta [--ordem=antiga]: para uma árvore de cada tipo, encosta o Jin (rosa) nas costas do tronco
# em várias colunas e na frente da base. Compara os pixels rosa do quadro normal com o quadro "certo"
# (árvore forçada por cima quando ele está atrás; Jin forçado por cima quando está na frente).
var out := ""
var t := 0.0
var fila: Array = []      # [nome, posição, índice da árvore, esperado: -1 atrás / 1 frente]
var k := 0
var fase := 0
var espera := 0.0
var rosa_a := 0
var _desloc := 0.0
var erros: Array = []
var folha: Image
var nfolha := 0
const CEL := Vector2i(200, 230)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var m = get_parent()
	for a in OS.get_cmdline_user_args():
		if a == "--ordem=antiga":
			m.ordem_por_coluna = false
	var vistos := {}
	for tr in m._trees:
		var v := int(tr.v)
		if vistos.has(v):
			continue
		vistos[v] = true
		var poly := PackedVector2Array()
		for q in tr.poly:
			poly.append(Vector2(q[0], q[1]))
		var xmin := INF
		var xmax := -INF
		for q in poly:
			xmin = minf(xmin, q.x)
			xmax = maxf(xmax, q.x)
		for i in 7:
			var x := lerpf(xmin + 10.0, xmax - 10.0, i / 6.0)
			var c: Vector2 = m._poly_col(poly, x)
			if c.x == INF:
				continue
			fila.append(["v%d atrás %d" % [v, i], Vector2(x, c.x - 1.0), m._tree_nodes[int(tr.i)], -1])
			# descendo rente: 6 px acima da borda de trás também conta como atrás
			fila.append(["v%d atrás-6 %d" % [v, i], Vector2(x, c.x - 7.0), m._tree_nodes[int(tr.i)], -1])
		for i in 3:
			var x := lerpf(xmin + 30.0, xmax - 30.0, i / 2.0)
			var c: Vector2 = m._poly_col(poly, x)
			if c.x != INF:
				fila.append(["v%d frente %d" % [v, i], Vector2(x, c.y + 2.0), m._tree_nodes[int(tr.i)], 1])
	# frutíferas: elipse do tronco (fruitTreeBlockedAt)
	if m.fruit and m.fruit.get("_live"):
		var feitos := 0
		for e in m.fruit._live:
			if feitos >= 2:
				break
			feitos += 1
			var ft: Dictionary = e.ft
			var W: float = m.fruit.W
			for dx in [-0.06, 0.0, 0.06]:
				var x: float = float(ft.x) + W * dx
				var y := float(ft.y) - 60.0
				while y < float(ft.y) + 40.0 and not m.fruit.blocked_at(x, y):
					y += 1.0
				if y < float(ft.y) + 40.0:
					fila.append(["frutífera %d atrás %+.2f" % [feitos, dx], Vector2(x, y - 1.0), e.node, -1])
				var y2 := float(ft.y) + 40.0
				while y2 > float(ft.y) - 60.0 and not m.fruit.blocked_at(x, y2):
					y2 -= 1.0
				if y2 > float(ft.y) - 60.0:
					fila.append(["frutífera %d frente %+.2f" % [feitos, dx], Vector2(x, y2 + 2.0), e.node, 1])
	# angelim gigante: varre cada coluna do tronco
	if m.giant:
		var G: Dictionary = m.giant.G
		for i in 7:
			var x: float = float(G.x) - 300.0 + 100.0 * i
			var y: float = float(G.y) - 420.0
			while y < float(G.y) + 30.0 and not m.giant.blocked_at(x, y):
				y += 2.0
			if y < float(G.y) + 30.0:
				fila.append(["angelim atrás %d" % i, Vector2(x, y - 2.0), m.giant._node, -1])
				var y2: float = float(G.y) + 30.0
				while y2 > y and not m.giant.blocked_at(x, y2):
					y2 -= 2.0
				fila.append(["angelim frente %d" % i, Vector2(x, y2 + 3.0), m.giant._node, 1])
	folha = Image.create(CEL.x * 8, CEL.y * 30, false, Image.FORMAT_RGB8)
	print("posições: ", fila.size())

func _rosa(img: Image, r: Rect2i) -> int:
	var n := 0
	for y in range(r.position.y, r.end.y, 2):
		for x in range(r.position.x, r.end.x, 2):
			var c := img.get_pixel(x, y)
			if c.r > 0.8 and c.g < 0.35 and c.b > 0.8:
				n += 1
	return n

func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	jin.set_physics_process(false)
	jin.modulate = Color(3, 0, 3, 1)
	RenderingServer.global_shader_parameter_set("jin_hole", Vector4.ZERO)
	for n in m._tree_nodes:
		n.modulate.a = 1.0
	if t < 3.0 or k >= fila.size():
		return
	var f: Array = fila[k]
	jin.global_position = f[1]
	espera -= dt
	if espera > 0.0:
		return
	var img: Image = get_tree().root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var vs := img.get_size()
	var r := Rect2i(Vector2i(vs.x / 2 - CEL.x / 2, int(vs.y * 0.58) - CEL.y + 30), CEL).intersection(Rect2i(Vector2i.ZERO, vs))
	var no: Node2D = f[2].get_meta("meio")
	for c in f[2].get_children():
		c.visible = c == no
	if fase == 0:
		fase = 1
		espera = 0.12
		get_tree().paused = true     # nada se mexe entre o quadro normal e o "certo"
		return
	if fase == 1:
		rosa_a = _rosa(img, r)
		if erros.size() < 240:
			folha.blit_rect(img, r, Vector2i((nfolha % 8) * CEL.x, (nfolha / 8) * CEL.y))
		# "certo": só esta árvore vai para o fim da fila (Jin atrás) ou para o começo (Jin na frente)
		_desloc = 10000.0 if f[3] == -1 else -10000.0
		no.position.y += _desloc
		for c in no.get_children():
			c.position.y -= _desloc
		fase = 2
		espera = 0.12
		return
	var rosa_b := _rosa(img, r)
	no.position.y -= _desloc
	for c in no.get_children():
		c.position.y += _desloc
	get_tree().paused = false
	for c in f[2].get_children():
		c.visible = true
	var dif := rosa_a - rosa_b
	var ok := absi(dif) <= 4
	print("%s %s normal=%d certo=%d" % [f[0], "ok" if ok else "ERRO", rosa_a, rosa_b])
	if not ok:
		erros.append(f[0])
	nfolha += 1
	k += 1
	fase = 0
	espera = 0.12
	if k >= fila.size():
		print("ERROS: %d de %d" % [erros.size(), fila.size()], " ", erros)
		folha.save_png(out + "/folha.png")
		get_tree().quit()
