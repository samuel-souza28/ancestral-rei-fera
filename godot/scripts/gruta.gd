extends Node
# Cavernas do Bosque de Âmbar (1.4.0): cada andar é uma sala do Interior ("gruta1", "gruta2"...), feita por tools/gerar_gruta.py N:
# blocos de rocha de 512 px carregados perto da câmera, chão que se repete, luz multiplicada (1/16), lagoas e peças da folha do andar.
# Sem class_name: o Interior faz preload.

const BOCA := Vector2(5910, -288)             # boca de pedra com cipós, no 2º patamar da cordilheira norte (escolha do Samuel)
const NOMES := {"gruta1": ["Galerias da Entrada", "Cavernas de Âmbar · 1º andar"]}
const LUZES := {"ambarG": [250.0, 0.62, 0], "ambarM": [185.0, 0.56, 0], "ambarP": [120.0, 0.48, 0], "carrinho": [80.0, 0.30, 0], "tocha": [150.0, 0.62, 0], "archote": [165.0, 0.62, 0], "cogu": [105.0, 0.40, 1], "tombado": [62.0, 0.24, 0], "folhao": [78.0, 0.34, 1], "flor": [82.0, 0.36, 2]}     # [raio, força, cor]
const CORPO := {"ambarG": [0.44, 0.17], "ambarM": [0.44, 0.17], "ambarP": [0.42, 0.18], "carrinho": [0.42, 0.20], "musgo": [0.44, 0.18], "pedra": [0.42, 0.17], "cascalho": [0.0, 0.0], "estal": [0.44, 0.13], "cogu": [0.36, 0.10], "tocha": [0.20, 0.05], "barril": [0.45, 0.16],
	"tombado": [0.42, 0.20], "semroda": [0.34, 0.14], "quebrado": [0.36, 0.15], "tabuas": [0.40, 0.14], "raizes": [0.26, 0.11], "tronco": [0.42, 0.17], "rocha": [0.42, 0.17]}      # o que não está aqui não barra
const RASO := ["cascalho", "cipo", "archote", "veio"]           # colados no chão ou na parede
const BL := 512
const VOLTA := 200.0                          # segundos até um monstro derrotado nascer de novo
# quem mora em cada tipo de sala
const BICHOS := {"cristais": ["ambarraiva", "ambarraiva", "morcego"], "lagoa": ["ambarraiva", "morcego", "morcego"], "mina": ["tatu", "morcego", "morcego"], "vazia": ["tatu"], "cogumelos": ["ambarraiva", "morcego", "morcego"], "curva": ["morcego"]}      # escolhidos pelo Samuel: slime de Âmbar raivosa, morcego e tatu

var it: Interior
var t := 0.0
var d: Dictionary                             # andar em que o Jin está
var s := ""
var _raiz: Node2D
var _sol := PackedByteArray()
var _sw := 0
var _tem := {}
var _bl := {}
var _pedidos := {}
var _obj: Array = []                          # {n, p, rx, ry, no, spr, luz, fase}
var _celas := {}                              # colisão das peças por quadrado de 256 px
var _lag: Array = []
var _po: CPUParticles2D
var _ninhos: Array = []
var _fachada: Sprite2D                        # arco, mureta e escada (arte do Samuel)
var _feixe: Sprite2D                          # sol que desce a escada, por baixo do Jin
var _fora: Sprite2D                           # a boca de pedra no Bosque
var _vao: Sprite2D                            # o Bosque visto de dentro, pela boca


static func e_gruta(n: String) -> bool:
	return n.begins_with("gruta")


func o() -> Vector2:
	return Interior.SALAS[s][0]


# ---------------------------------------------------------------- monta e desmonta (só um andar por vez na memória)
func troca(n: String) -> void:
	if n == s:
		return
	_limpa()
	s = n if e_gruta(n) else ""
	if s == "":
		return
	var i := s.substr(5)
	d = JSON.parse_string(FileAccess.get_file_as_string("res://data/gruta_%s.json" % i))
	_sw = int(d.sw)
	_sol = FileAccess.get_file_as_bytes("res://data/gruta_%s.bin" % i).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	for b in d.blocos:
		_tem[Vector2i(int(b[0]), int(b[1]))] = true
	_raiz = Node2D.new()
	it._salas[s][0].add_child(_raiz)
	_raiz.position = o()
	var tam := Vector2(float(d.w), float(d.h))
	var preto := ColorRect.new()
	preto.color = Color8(5, 5, 8)
	preto.position = -Vector2(1500, 1500)
	preto.size = tam + Vector2(3000, 3000)
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preto.z_index = -21
	_raiz.add_child(preto)
	var ch := Sprite2D.new()
	ch.texture = load("res://assets/cavernas/a%s_chao.webp" % i)
	ch.centered = false
	ch.region_enabled = true
	ch.region_rect = Rect2(Vector2.ZERO, tam)
	ch.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ch.z_index = -20
	_raiz.add_child(ch)
	var bl: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/gruta_lagos_%s.json" % i))
	for cy in range(0, int(d.h), BL):                # pedaço sem arte é rocha maciça: tapa o chão com preto
		for cx in range(0, int(d.w), BL):
			if not _tem.has(Vector2i(cx, cy)):
				var tapa := preto.duplicate() as ColorRect
				tapa.position = Vector2(cx, cy)
				tapa.size = Vector2(BL, BL)
				tapa.z_index = -19
				_raiz.add_child(tapa)
	for k in d.lagoas.size():
		_lagoa(d.lagoas[k], bl[k].agua)
		var be := Sprite2D.new()                # lajes em volta e a paredinha que desce até a água
		be.texture = load("res://assets/cavernas/a%s_lago_%d.webp" % [i, k])
		be.centered = false
		be.scale = Vector2(0.5, 0.5)
		be.position = Vector2(bl[k].p[0], bl[k].p[1])
		be.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		be.z_index = -13
		_raiz.add_child(be)
	var lz := Sprite2D.new()                    # luz e penumbra pintadas por cima do chão e da rocha
	lz.texture = load("res://assets/cavernas/a%s_luz.webp" % i)
	lz.centered = false
	lz.scale = tam / lz.texture.get_size()
	lz.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lz.z_index = -12
	var mu := CanvasItemMaterial.new()
	mu.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	lz.material = mu
	_raiz.add_child(lz)
	_vao = null
	if d.has("vao"):
		_vao = Sprite2D.new()
		_vao.texture = load("res://assets/cavernas/a%s_boca.webp" % i)
		_vao.centered = false
		_vao.position = Vector2(d.vao[0], d.vao[1])
		_vao.scale = Vector2(d.vao[2], d.vao[3]) / _vao.texture.get_size()
		_vao.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_vao.z_index = -11
		_raiz.add_child(_vao)
		for q in [["pilha", -12], ["borda", -10]]:      # pedras embaixo do pé do arco; sombra da mureta sobre as pedras com musgo
			var sq := Sprite2D.new()
			sq.texture = load("res://assets/cavernas/a%s_%s.webp" % [i, q[0]])
			sq.centered = false
			sq.scale = Vector2(0.5, 0.5)
			sq.position = Vector2(d.arco[0], d.arco[1])
			sq.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sq.z_index = q[1]
			_raiz.add_child(sq)
		_fachada = Sprite2D.new()                # por cima da paisagem
		_fachada.texture = load("res://assets/cavernas/a%s_fachada.webp" % i)
		_fachada.centered = false
		_fachada.scale = Vector2(0.5, 0.5)
		_fachada.position = Vector2(d.arco[0], d.arco[1])
		_fachada.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_fachada.z_index = -10
		_raiz.add_child(_fachada)
		var mg := _fachada.duplicate() as Sprite2D      # musgo no pé da escada: esconde a linha entre a pedra e o chão
		mg.texture = load("res://assets/cavernas/a%s_musgo.webp" % i)
		_raiz.add_child(mg)
		_feixe = Sprite2D.new()
		_feixe.texture = load("res://assets/cavernas/a%s_feixe.webp" % i)
		_feixe.centered = false
		_feixe.scale = Vector2(2, 2)
		_feixe.position = Vector2(float(d.porta[0]) - 210.0, float(d.porta[1]) - 24.0)
		_feixe.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_feixe.z_index = -9
		Torre._soma(_feixe)
		_raiz.add_child(_feixe)
	_pecas(i, lz.texture.get_image())
	_po = CPUParticles2D.new()                  # poeira de âmbar no ar, em volta do Jin
	_po.texture = it.torre._floco
	_po.amount = 46
	_po.lifetime = 6.0
	_po.preprocess = 6.0
	_po.local_coords = false
	_po.z_index = 45
	_po.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_po.emission_rect_extents = Vector2(720, 380)
	_po.gravity = Vector2(1.0, -2.0)
	_po.spread = 180.0
	_po.initial_velocity_max = 9.0
	_po.scale_amount_min = 0.07
	_po.scale_amount_max = 0.17
	var z := Color(1, 0.78, 0.40, 0.0)
	_po.color_ramp = Torre._rampa([z, Color(z, 0.60), Color(z, 0.45), z])
	Torre._soma(_po)
	_raiz.add_child(_po)
	_ninhos.clear()
	var k := 0
	for q in d.salas:
		var l: Array = BICHOS.get(q[0], [])
		for j in l.size():
			var a := TAU * (0.13 + float(j) / l.size()) + k
			_ninhos.append({"t": l[j], "p": o() + Vector2(float(q[1]) + cos(a) * float(q[3]) * 0.52, float(q[2]) + 30.0 + sin(a) * float(q[4]) * 0.55), "k": "%s:%d:%d" % [s, k, j], "caiu": -1e9, "m": null})
			if l[j] == "morcego":                # dorme na parede do norte da sala
				var pp = null
				for w in [0.0, 60.0, -60.0, 120.0, -120.0, 180.0, -180.0, 240.0, -240.0]:
					pp = _parede_norte(o() + Vector2(float(q[1]) + (float(j) - 1.0) * float(q[3]) * 0.42 + 22.0 + w, float(q[2])))
					if pp != null and _ninhos.all(func(x): return x.p.distance_to(pp) > 70.0):
						break
					pp = null
				if pp != null:
					_ninhos[-1].p = pp
					_ninhos[-1].parede = true
		k += 1


# pé da parede do norte, subindo a partir de p; null se não achar parede de verdade
func _parede_norte(p: Vector2):
	for k in 170:
		var y := p.y - k * 4.0
		if parede(p.x, y):
			if parede(p.x, y - 40.0) and parede(p.x, y - 90.0) and parede(p.x - 24.0, y - 24.0) and parede(p.x + 24.0, y - 24.0) and not parede(p.x, y + 8.0):
				return Vector2(p.x, y + 8.0)
			return null
	return null


func _limpa() -> void:
	for q in _pedidos:                          # não deixa pedido de imagem pela metade
		if ResourceLoader.load_threaded_get_status(_caminho(q)) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(_caminho(q))
	_pedidos.clear()
	_tem.clear()
	_bl.clear()
	_celas.clear()
	_lag.clear()
	_ninhos.clear()
	for x in _obj:
		x.no.queue_free()
	_obj.clear()
	if _raiz:
		_raiz.queue_free()
		_raiz = null
	_sol = PackedByteArray()


# l: a beirada (por onde não se anda); ag: onde a água aparece, mais para baixo
func _lagoa(l: Array, ag: Array) -> void:
	var p := PackedVector2Array()
	var c := Vector2.ZERO
	for i in range(0, l.size(), 2):
		p.append(Vector2(l[i], l[i + 1]))
		c += p[-1]
	c /= p.size()
	var pa := PackedVector2Array()
	for i in range(0, ag.size(), 2):
		pa.append(Vector2(ag[i], ag[i + 1]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pa.size():
		for q in [[c, 0.0], [pa[i], 1.0], [pa[(i + 1) % pa.size()], 1.0]]:
			st.set_uv(Vector2(q[1], 0))
			st.add_vertex(Vector3(q[0].x, q[0].y, 0))
	var m := MeshInstance2D.new()
	m.mesh = st.commit()
	var mt := ShaderMaterial.new()             # cada lagoa reflete as luzes que tem por perto
	mt.shader = load("res://scripts/gruta_agua.gdshader")
	var fo: Array = []
	for q in d.pecas:
		var n: String = str(q[0]).rstrip("0123456789")
		if LUZES.has(n):
			fo.append([Vector2(float(q[1]), float(q[2])), 0.55 + 0.45 * float(q[3]), int(LUZES[n][2])])
	for q in d.get("veios", []):
		fo.append([Vector2(float(q[0]), float(q[3]) - 20.0), 0.9 * float(q[2]), 0])
	var topo := 1e9
	for q in pa:
		topo = minf(topo, q.y)
	fo = fo.filter(func(q): return absf(q[0].x - c.x) < 420.0 and q[0].y < c.y + 60.0 and q[0].y > topo - 190.0)
	fo.sort_custom(func(a, b): return a[0].distance_to(c) < b[0].distance_to(c))
	var fp := PackedVector3Array()
	var fc := PackedVector3Array()
	for k in 6:
		if k < fo.size():
			fp.append(Vector3(fo[k][0].x, maxf(fo[k][0].y, topo), fo[k][1]))
			fc.append([Vector3(1.0, 0.62, 0.22), Vector3(0.20, 0.85, 0.80), Vector3(0.45, 0.65, 1.0)][fo[k][2]])
		else:
			fp.append(Vector3.ZERO)
			fc.append(Vector3.ZERO)
	mt.set_shader_parameter("foco", fp)
	mt.set_shader_parameter("tinta", fc)
	m.material = mt
	m.z_index = -20
	_raiz.add_child(m)
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	_lag.append({"mt": mt, "p": p, "r": r, "c": c})


func _pecas(i: String, luz: Image) -> void:
	var T := {}                                # folhas do andar: "1", "1b"... (modelos diferentes da mesma peça)
	for l in ["", "b", "c", "d", "e", "f"]:
		var f := "res://data/gruta_pecas_%s%s.json" % [i, l]
		if FileAccess.file_exists(f):
			var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f))
			var tx: Texture2D = load("res://assets/cavernas/pecas_%s%s.webp" % [i, l])
			for n in j:
				if n != "_e":
					T[n] = [j[n], float(j._e), tx]
	var ar: Array = T["tocha"][0].duplicate()     # archote: só o alto da tocha, preso na rocha
	ar[3] = floorf(float(ar[3]) * 0.46)
	T["archote"] = [ar, T["tocha"][1], T["tocha"][2]]
	var ch := it._salas[s][0] as Node2D
	for q in d.pecas:
		var r: Array = T[q[0]][0]
		var n: String = str(q[0]).rstrip("0123456789")
		var co: Array = CORPO.get(n, [0.0, 0.0])
		var e: float = float(q[3]) * float(T[q[0]][1])
		var tam := Vector2(float(r[2]), float(r[3])) * e
		var p := o() + Vector2(float(q[1]), float(q[2]))
		var rx: float = float(co[0]) * tam.x
		var ry: float = float(co[1]) * tam.x
		var no := Node2D.new()
		no.position = p
		var sp := Sprite2D.new()
		sp.texture = T[q[0]][2]
		sp.region_enabled = true
		sp.region_rect = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
		sp.centered = false
		sp.flip_h = int(q[4]) == 1
		sp.scale = Vector2(e, e)
		sp.position = Vector2(-tam.x / 2.0, -tam.y + (ry + 5.0 if rx > 0.0 else (tam.y * 0.5 if n in RASO else tam.x * 0.10)))
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var raso: bool = n in RASO
		var som := Sprite2D.new()
		som.texture = it.torre._floco
		som.modulate = Color8(10, 8, 18, 90)
		som.scale = Vector2(maxf(rx, tam.x * 0.42) * 2.5, maxf(ry, tam.y * 0.14) * 3.0) / 16.0
		som.position = Vector2(4, 3)
		som.z_index = -11
		if not n in ["cipo", "archote", "escora", "veio"]:
			no.add_child(som)
			var con := Sprite2D.new()               # contato: mais curta e escura, bem no pé
			con.texture = it.torre._floco
			con.modulate = Color8(10, 8, 18, 175)               # o miolo da mancha tem 0,85: dá os 0,55 a 0,6 pedidos
			con.scale = Vector2(maxf(rx, tam.x * 0.34) * 2.2, maxf(ry, tam.x * 0.085) * 2.4) / 16.0
			con.position = Vector2(0, ry * 0.35 - 2.0 if rx > 0.0 else tam.x * 0.02)
			con.z_index = -11
			no.add_child(con)
			if n in ["rocha", "musgo", "pedra", "estal"]:      # pedra grande também escurece a parede e o chão em volta
				var pa := Sprite2D.new()
				pa.texture = it.torre._floco
				pa.modulate = Color8(8, 7, 15, 120)
				pa.scale = Vector2(tam.x * 1.30, tam.y * 1.12) / 32.0 * 2.0
				pa.position = Vector2(tam.x * 0.07, -tam.y * 0.30)
				pa.z_index = -11
				no.add_child(pa)
				con.scale *= Vector2(1.22, 1.35)
		else:
			som.free()
		if n == "rocha":
			sp.z_index = -11                      # as pedras da entrada ficam atrás da mureta
		no.add_child(sp)
		no.visible = false
		if raso:
			no.z_index = -10
			ch.add_child(no)
		else:
			it.ysort.add_child(no)
		var cor := Color.WHITE
		# tudo toma a luz pintada do lugar, para casar com a parede; o que brilha, menos
		var k := luz.get_pixel(clampi(int((p.x - o().x) / 16.0), 0, luz.get_width() - 1), clampi(int((p.y - o().y) / 16.0), 0, luz.get_height() - 1))
		cor = Color(minf(1.0, k.r * 1.10 + 0.08), minf(1.0, k.g * 1.10 + 0.08), minf(1.0, k.b * 1.10 + 0.08))
		if n in ["cogu", "tocha", "archote", "veio", "folhao", "flor"]:
			cor = cor.lerp(Color.WHITE, 0.6)
		elif n.begins_with("ambar"):
			cor = cor.lerp(Color(0.95, 0.88, 0.80), 0.25)
		no.modulate = cor
		var x := {"n": n, "p": p, "rx": rx, "ry": ry, "no": no, "spr": sp, "tam": tam, "fase": fposmod(p.x * 0.013 + p.y * 0.007, TAU), "e": float(q[3])}
		_obj.append(x)
		if not raso and rx > 0.0:                  # planta e escora não barram
			for cx in range(int(floor((p.x - rx - 12.0) / 256.0)), int(floor((p.x + rx + 12.0) / 256.0)) + 1):
				for cy in range(int(floor((p.y - ry - 8.0) / 256.0)), int(floor((p.y + ry + 8.0) / 256.0)) + 1):
					var ce := Vector2i(cx, cy)
					if not _celas.has(ce):
						_celas[ce] = []
					_celas[ce].append(x)


# ---------------------------------------------------------------- por onde se anda
func parede(px: float, py: float) -> bool:
	var q := Vector2(px, py) - o()
	if q.x < 8.0 or q.y < 8.0 or q.x > float(d.w) - 8.0 or q.y > float(d.h) - 6.0:
		return true
	return (_sol[int(q.y / 4.0) * ((_sw + 7) >> 3) + (int(q.x / 4.0) >> 3)] >> (int(q.x / 4.0) & 7)) & 1 == 1


func barra(px: float, py: float) -> bool:
	var q := Vector2(px, py) - o()
	if q.x < 8.0 or q.y < 8.0 or q.x > float(d.w) - 8.0 or q.y > float(d.h) - 6.0:
		return true
	var x := int(q.x / 4.0)
	var y := int(q.y / 4.0)
	var fila := (_sw + 7) >> 3
	if (_sol[y * fila + (x >> 3)] >> (x & 7)) & 1:
		return true
	for l in _lag:
		if l.r.grow(8.0).has_point(q) and Geometry2D.is_point_in_polygon((q - l.c) * 0.96 + l.c, l.p):
			return true
	for c in _celas.get(Vector2i(int(floor(px / 256.0)), int(floor(py / 256.0))), []):
		if Vector2((px - c.p.x) / (float(c.rx) + 7.0), (py - c.p.y) / (float(c.ry) + 3.0)).length_squared() < 1.0:
			return true
	return false


# ---------------------------------------------------------------- blocos de rocha
func _caminho(k: Vector2i) -> String:
	return "res://assets/cavernas/a%s/b_%d_%d.webp" % [s.substr(5), k.x, k.y]


func _blocos(view: Rect2) -> void:
	var v := Rect2(view.position - o(), view.size)
	var longe := v.grow(620.0)
	var novos := 0
	for cy in range(int(floor(longe.position.y / BL)), int(floor(longe.end.y / BL)) + 1):
		for cx in range(int(floor(longe.position.x / BL)), int(floor(longe.end.x / BL)) + 1):
			var k := Vector2i(cx * BL, cy * BL)
			if _bl.has(k) or not _tem.has(k):
				continue
			if not _pedidos.has(k):
				_pedidos[k] = true
				ResourceLoader.load_threaded_request(_caminho(k))
			if ResourceLoader.load_threaded_get_status(_caminho(k)) != ResourceLoader.THREAD_LOAD_LOADED:
				continue
			if novos < 2 or Rect2(Vector2(k), Vector2(BL, BL)).intersects(v):
				novos += 1
				_pedidos.erase(k)
				var b := Sprite2D.new()
				b.texture = ResourceLoader.load_threaded_get(_caminho(k))
				b.centered = false
				b.position = Vector2(k)
				b.z_index = -19
				b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				_raiz.add_child(b)
				_bl[k] = b
	var fica := v.grow(1300.0)
	for k in _bl.keys():
		if not Rect2(Vector2(k), Vector2(BL, BL)).intersects(fica):
			_bl[k].queue_free()
			_bl.erase(k)
	for k in _pedidos.keys():
		if not Rect2(Vector2(k), Vector2(BL, BL)).intersects(fica) and ResourceLoader.load_threaded_get_status(_caminho(k)) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(_caminho(k))
			_pedidos.erase(k)


# parte da tela que já tem a rocha (a passagem espera por ela)
func progresso(view: Rect2) -> float:
	if s == "":
		return 1.0
	_blocos(view)
	var v := Rect2(view.position - o(), view.size)
	var n := 0
	var ok := 0
	for cy in range(int(floor(v.position.y / BL)), int(floor(v.end.y / BL)) + 1):
		for cx in range(int(floor(v.position.x / BL)), int(floor(v.end.x / BL)) + 1):
			var k := Vector2i(cx * BL, cy * BL)
			if _tem.has(k):
				n += 1
				ok += 1 if _bl.has(k) else 0
	return float(ok) / n if n > 0 else 1.0


# ---------------------------------------------------------------- quadro
func update(view: Rect2, q: Vector2, livre: bool, dt: float) -> void:
	t += dt
	_blocos(view)
	for l in _lag:
		if view.intersects(Rect2(l.r.position + o(), l.r.size)):
			l.mt.set_shader_parameter("t", fmod(t, 600.0))
	var jin := it.player.global_position
	_po.global_position = jin
	var v := view.grow(40.0)
	for x in _obj:
		var r := Rect2(x.p - Vector2(x.tam.x / 2.0, x.tam.y), Vector2(x.tam.x, x.tam.y + 40.0))
		var on := r.intersects(v)
		x.no.visible = on
		if on and x.tam.y > 110.0:                 # atrás de um cristal grande o Jin continua à vista
			var tapa: bool = absf(jin.x - x.p.x) < x.tam.x * 0.40 and jin.y < x.p.y and jin.y > x.p.y - x.tam.y * 0.80
			x.spr.modulate.a = lerpf(x.spr.modulate.a, 0.50 if tapa else 1.0, 1.0 - exp(-dt * 7.0))
	_bichos(jin, view)
	var sobe := smoothstep(620.0, 260.0, Vector2(q.x - float(d.porta[0]), (q.y - float(d.porta[1])) * 0.9).length())      # perto da escada a câmera sobe e mostra a boca
	it.player.cam_extra = Vector2(0, -92.0 * sobe) + it.main.monsters.gelo.tatu.cam
	if not livre:
		return
	if absf(q.x - float(d.porta[0])) < 100.0 and q.y < float(d.porta[1]) + 30.0 and it.main.hud_node.stick_vector.y < -0.3:
		it.vai("bosque", BOCA + Vector2(0, 46), 4)
	var c := Vector2(d.chefe[0], d.chefe[1])
	var vis: Dictionary = it.torre._vista
	if not vis.has(s + "_chefe") and Vector2(q.x - c.x, (q.y - c.y) * 1.4).length() < 560.0:
		vis[s + "_chefe"] = true
		it.torre._grava()
		it.player.shake = maxf(it.player.shake, 0.35)
		it.main.hud_node.toast("O chão treme... Algo enorme dorme debaixo destas pedras.")
		if GameAudio.current:
			GameAudio.current.hit(1.6, 0.20, 160.0, 60.0, 1.1, "lowpass")
			GameAudio.current.tone(58.0, 40.0, 1.8, 0.07, "sine")


# nascem fora da tela quando o Jin se aproxima e somem quando ele se afasta
func _bichos(jin: Vector2, view: Rect2) -> void:
	var mon: Monsters = it.main.monsters
	if mon == null or mon.gelo.sala != s:
		return
	for n in _ninhos:
		var m = n.m
		if m != null:
			if m.dead:
				n.caiu = t
				n.m = null
			elif m.get("gone", false):
				n.m = null
			elif Vector2(m.x, m.y).distance_to(jin) > 2100.0:
				mon._free_node(m)
				m.gone = true
				mon.list.erase(m)
				n.m = null
			continue
		var l: float = n.p.distance_to(jin)
		if l < 1500.0 and t - float(n.caiu) > VOLTA and not view.grow(90.0).has_point(n.p) and not barra(n.p.x, n.p.y):
			var b := mon.gelo._poe(Monsters.FUNGO_KEYS.pick_random() if n.t == "fungo" else n.t, n.p, n.k)
			if not b.is_empty():
				n.m = b
				if n.has("parede"):
					b.st = "pendura"
					b.lado = [4, 4, 3, 5].pick_random()
					b.alto = 46.0
					b.an = "Hang"
					b.at = randf() * 4.0


# ---------------------------------------------------------------- luz (soma, por cima da escuridão)
func luz() -> void:
	var focos: Array = []
	var v: Rect2 = it.main._view_rect().grow(220.0)
	for x in _obj:
		if not LUZES.has(x.n) or not v.has_point(x.p):
			continue
		var l: Array = LUZES[x.n]
		var tocha: bool = x.n in ["tocha", "archote"]
		var f: float = 0.90 + 0.10 * sin(t * 1.25 + x.fase) if not tocha else 0.88 + 0.08 * sin(t * 11.0 + x.fase) + 0.06 * sin(t * 17.3 + x.fase * 2.0)
		var r: float = float(l[0]) * float(x.e)
		var c: Vector2 = x.p - Vector2(0, x.tam.y * (0.86 if x.n == "tocha" else (0.22 if tocha else 0.42)))
		var tx: Texture2D = it.torre._rad if int(l[2]) == 0 else it.torre._clara
		var cor: Color = [Color(1, 1, 1), Color(0.55, 1.0, 0.72), Color(0.80, 0.95, 1.0)][int(l[2])]
		it._brilho(tx, c, r, r * 0.92, Color(cor, float(l[1]) * 0.42 * f))
		it._brilho(tx, x.p + Vector2(0, 130 if x.n == "archote" else 6), r * 1.6, r * 0.72, Color(cor, float(l[1]) * (0.40 if int(l[2]) == 0 else 0.62) * f))
		if not tocha:                               # e na parede logo atrás
			it._brilho(tx, x.p - Vector2(0, x.tam.y * 0.95), r * 0.95, r * 0.75, Color(cor, float(l[1]) * 0.22 * f))
		if tocha:
			it._brilho(it.torre._rad, c, 34, 40, Color(1, 1, 1, 0.65 * f))
		elif x.n.begins_with("ambar"):              # uma centelha de vez em quando
			var g := pow(maxf(0.0, sin(t * 0.8 + x.fase * 3.0)), 26.0)
			if g > 0.03:
				var w: Vector2 = c + Vector2(x.tam.x * 0.06, -x.tam.y * 0.30)
				it._luz.draw_line(w - Vector2(12 * g, 0), w + Vector2(12 * g, 0), Color(1, 0.95, 0.75, 0.9 * g), 1.3, true)
				it._luz.draw_line(w - Vector2(0, 12 * g), w + Vector2(0, 12 * g), Color(1, 0.95, 0.75, 0.9 * g), 1.3, true)
		focos.append([c + Vector2(0, x.tam.y * 0.25), r * 1.15, 0.80 * f])
	for q in d.get("veios", []):                # âmbar que brota da parede
		var c := o() + Vector2(float(q[0]), float(q[1]) - 20.0)
		if v.has_point(c):
			var f := 0.88 + 0.12 * sin(t * 1.1 + float(q[0]))
			it._brilho(it.torre._rad, c, 118.0 * float(q[2]), 108.0 * float(q[2]), Color(1, 1, 1, 0.24 * f))
			focos.append([c + Vector2(0, 40), 165.0, 0.66 * f])
	for m in it.main.monsters.list if it.main.get("monsters") else []:      # a raivosa acende o chão em volta a cada batida
		if m.t == "ambarraiva" and not m.dead and v.has_point(Vector2(m.x, m.y)):
			var pu: float = it.main.monsters.pulso(m)
			it._brilho(it.torre._rad, Vector2(m.x, m.y - 26.0), 150.0 + 40.0 * pu, 118.0 + 30.0 * pu, Color(1.0, 0.95, 0.55, (0.16 + 0.44 * pu) * float(m.fade)))
			focos.append([Vector2(m.x, m.y - 10.0), 170.0, 0.55 + 0.25 * pu])
	for l in _lag:
		var c: Vector2 = o() + l.c
		if v.has_point(c):
			it._brilho(it.torre._clara, c, l.r.size.x * 0.62, l.r.size.y * 0.66, Color(0.40, 0.85, 0.95, 0.07 + 0.015 * sin(t * 0.9)))
			focos.append([c, l.r.size.x * 0.55, 0.62])
	if _vao:                                    # a claridade do Bosque entra pela boca e desce a escada
		var pt := o() + Vector2(d.porta[0], d.porta[1])
		var n := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
		var dia := 1.0 - n
		_vao.modulate = Color(0.10, 0.15, 0.30).lerp(Color(1, 1, 1), dia)
		if v.grow(260.0).has_point(pt):
			var cor := Color(0.55, 0.70, 1.0).lerp(Color(1.0, 1.0, 0.86), dia)
			var fo := 0.22 + 0.78 * dia
			_fachada.modulate = Color(0.80, 0.82, 0.90).lerp(Color(1, 1, 1), dia)
			_feixe.modulate = Color(cor, (0.40 + 0.05 * sin(t * 0.7) + 0.03 * sin(t * 1.9)) * fo)
			it._brilho(it.torre._floco, pt - Vector2(0, 100), 76, 92, Color(cor, 0.10 * fo))          # clarão dentro da abertura, sem tocar nas pedras
			focos.append([pt + Vector2(0, 70), 330.0, 0.85 * fo])
	it.catarata._abre_noite(focos)


# ---------------------------------------------------------------- lá fora, na boca de pedra
func no_bosque() -> void:
	var p := it.player.global_position
	if _fora == null and p.distance_to(BOCA) < 2600.0:
		_fora = Sprite2D.new()                  # a rocha pintada do paredão fica por baixo
		_fora.texture = load("res://assets/cavernas/boca_fora.webp")
		_fora.centered = false
		_fora.position = Vector2(5740, -562)
		_fora.scale = Vector2(320.0, 320.0) / 1010.0
		_fora.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_fora.z_index = -11
		it.main.mountains.add_child(_fora)
	if absf(p.x - BOCA.x) > 420.0 or absf(p.y - BOCA.y) > 330.0 or not it._passa.is_empty() or it.player.special:
		return
	if not it.torre._vista.has("gruta_aviso") and p.distance_to(BOCA) < 260.0:
		it.torre._vista["gruta_aviso"] = true
		it.torre._grava()
		it.main.hud_node.toast("Um ar morno, com cheiro de resina, sai de dentro da caverna...")
	if absf(p.x - BOCA.x) < 62.0 and p.y < BOCA.y + 24.0 and it.main.hud_node.stick_vector.y < -0.35:
		entra("gruta1")


func entra(n: String) -> void:
	var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/gruta_%s.json" % n.substr(5)))
	it.vai(n, Interior.SALAS[n][0] + Vector2(a.entrada[0], a.entrada[1]), 4, Color(0.02, 0.015, 0.03), 0.45, 0.8)
