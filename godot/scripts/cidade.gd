class_name Cidade
extends Node
# Reino Nobre a pé: a sala "reino" do Interior. A planta vem de tools/reino_mapa.py (data/reino_cidade.json): muralha, ruas, prédios, plantas e
# colisão. O gramado é o mesmo chão por código do Bosque (GroundBaker), a rua entra por cima com beirada irregular e tudo só existe perto da tela.
# Peças em assets/reino com 2 px por px de mundo (tools/arte_reino_pecas.py).

const CHEGA := Vector2(8000, 11720)
const SAI := 12660.0
const PLACA := Vector2(1290, 1010)             # placa no Bosque: a estrada para o reino
const PLACA_VOLTA := Vector2(1290, 1052)
const PROPS := ["praca", "rua"]
const BLOCO := 512
# chaminés: [x, y] na peça, de 0 a 1
var _pred := {}                               # prédio -> {luz: [recortes], fumo: [[x, altura]], portas: [[x, largura]]} (tools/reino_luz.py)

var it: Interior
var d: Dictionary
var o: Vector2
var t := 0.0
var pronta := false
var _grade := {}                              # Vector2i -> [índices em pecas] (células de 1024)
var _vivas := {}                              # índice -> {nos, som, luz, a, r}
var _carrega := {}                            # caminho -> verdadeiro (pedido)
var _grade_arv := {}
var _mat_pano: ShaderMaterial
var _mat_peca: ShaderMaterial
var _mat_mastro: ShaderMaterial
var _arv := {}                                # índice -> nó
var _solido: PackedByteArray
var _larg := 0
var _baker: GroundBaker
var _chao: Node2D
var _ruas: Node2D
var _blocos := {}
var _usos := {}
var _uso := 0
var _plantas := {}                            # Vector2i -> [índices]
var _nos_plantas := {}
var _capim: TallGrass
var _mat_rua: ShaderMaterial
var _mat_som: ShaderMaterial
var _nos_ruas := {}
var _tem_rua := {}
var _agua: Node2D
var _img: Image                               # mapa das ruas, para o som dos passos
var _placa: Node2D
var _empurra := 0.0
var _luzes := {}
var _fumo: Texture2D
var _lampiao: Texture2D


# as poucas coisas que existem desde o começo; o resto só quando o Jin chega
func monta() -> void:
	o = Interior.SALAS.reino[0]
	_placa = Node2D.new()
	_placa.position = PLACA
	it.ysort.add_child(_placa)
	var s := Sprite2D.new()
	s.texture = load("res://assets/reino/rua_placa.webp")
	s.centered = false
	s.scale = Vector2(0.62, 0.62)
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height() + 10.0)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_placa.add_child(s)


func _prepara() -> void:
	if pronta:
		return
	pronta = true
	d = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_cidade.json"))
	_pred = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_predios.json"))
	for i in d.arvores.size():
		var k := Vector2i(int(d.arvores[i][1]) >> 10, int(d.arvores[i][2]) >> 10)
		if not _grade_arv.has(k):
			_grade_arv[k] = []
		_grade_arv[k].append(i)
	_larg = int(d.w) / 4 / 8
	_solido = FileAccess.get_file_as_bytes("res://data/reino_solido.bin").decompress(_larg * int(d.h) / 4, FileAccess.COMPRESSION_DEFLATE)
	for i in d.pecas.size():
		var k := Vector2i(int(d.pecas[i][1]) >> 10, int(d.pecas[i][2]) >> 10)
		if not _grade.has(k):
			_grade[k] = []
		_grade[k].append(i)
	for i in d.plantas.size():
		var p: Array = d.plantas[i]
		var k := Vector2i(int(floor(p[0] / 500.0)), int(floor(p[1] / 500.0)))
		if not _plantas.has(k):
			_plantas[k] = []
		_plantas[k].append(i)
	for r in d.ruas:
		_tem_rua[Vector2i(int(r[0]), int(r[1]))] = true
	var r: Node2D = it._salas.reino[0]
	_chao = Node2D.new()
	_chao.z_index = -20
	r.add_child(_chao)
	_ruas = Node2D.new()
	_ruas.z_index = -20                          # depois do gramado e por baixo da rocha da colina
	r.add_child(_ruas)
	_mat_rua = ShaderMaterial.new()
	_mat_rua.shader = load("res://scripts/reino_rua.gdshader")
	var tx: Texture2D = load("res://assets/reino/ruas.png")
	_img = tx.get_image()
	_mat_rua.set_shader_parameter("mapa", tx)
	_mat_rua.set_shader_parameter("rua", load("res://assets/reino/rua.webp"))
	_mat_rua.set_shader_parameter("terra", load("res://assets/reino/terra.webp"))
	_mat_rua.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	_mat_rua.set_shader_parameter("origem", o)
	_mat_rua.set_shader_parameter("tam", Vector2(d.w, d.h))
	_mat_peca = ShaderMaterial.new()
	_mat_peca.shader = load("res://scripts/reino_peca.gdshader")
	_mat_pano = ShaderMaterial.new()
	_mat_pano.shader = load("res://scripts/bandeira.gdshader")
	_mat_mastro = _mat_pano.duplicate()
	_mat_mastro.set_shader_parameter("mastro", true)
	_mat_som = ShaderMaterial.new()
	_mat_som.shader = load("res://scripts/reino_sombra.gdshader")
	var arvores := []
	for a in d.arvores:
		arvores.append({"x": o.x + float(a[1]), "y": o.y + float(a[2]), "w": float(a[3]) * 0.9, "h": float(a[3]), "v": int(a[4]), "poly": []})
	_baker = GroundBaker.new()
	add_child(_baker)
	_baker.setup({"trees": arvores})
	_baker.river_chunks = {}
	for m in _baker._field_mats:                  # gramado mais fechado que o do Bosque, com menos terra nua
		m.set_shader_parameter("verde", 0.40)
	_baker.chunk_ready.connect(_bloco_pronto)
	_capim = TallGrass.new()
	_capim.arquivo = "res://data/reino_cidade.json"
	_capim.ysort = it.ysort
	_capim.player = it.player
	add_child(_capim)
	for q in d.toca:
		it._pecas.reino.append({"pos": o + Vector2(q[0], q[1]), "rx": float(q[2]) + 4.0, "ry": float(q[3]) + 3.0, "fala": q[4], "nome": "praça", "e": 1.0, "solta": true})
	_fumo = it.torre._floco
	_lampiao = load("res://assets/reino/luz/praca_poste.webp")


# ---------------------------------------------------------------- por onde se anda
func barra(q: Vector2) -> bool:
	if not pronta:
		return false
	var x := int(q.x / 4.0)
	var y := int(q.y / 4.0)
	if q.x < 0.0 or q.y < 0.0 or q.x >= float(d.w) or q.y >= float(d.h):
		return true
	return (_solido[y * _larg + (x >> 3)] >> (x & 7)) & 1 == 1


func bate_placa(px: float, py: float) -> bool:
	return absf(px - PLACA.x) < 26.0 and absf(py - PLACA.y + 4.0) < 13.0


# o que há sob os pés: "pedra", "terra" ou "grama"
func piso(p: Vector2) -> String:
	if _img == null:
		return "grama"
	var q := (p - o) / 8.0
	var c := _img.get_pixel(clampi(int(q.x), 0, _img.get_width() - 1), clampi(int(q.y), 0, _img.get_height() - 1))
	return "pedra" if c.r > 0.5 else ("terra" if c.g > 0.5 else "grama")


# ---------------------------------------------------------------- no Bosque: a placa leva ao reino
func no_bosque(dt: float) -> void:
	var p := it.player.global_position
	var s: Vector2 = it.main.hud_node.stick_vector
	var perto := absf(p.x - PLACA.x) < 44.0 and p.y > PLACA.y and p.y < PLACA.y + 42.0 and s.y < -0.35
	if not perto or not it._passa.is_empty() or it.player.special:
		_empurra = 0.0
		return
	var antes := _empurra
	_empurra += dt
	if antes < 0.25 and _empurra >= 0.25:
		it.main.hud_node.toast("Estrada para o Reino Nobre.", true)
	if _empurra > 1.1:
		_empurra = 0.0
		it.vai("reino", o + CHEGA, 0, Color(0.03, 0.025, 0.02), 0.6, 0.9)


# ---------------------------------------------------------------- entrar e sair
func liga(sim: bool) -> void:
	if sim:
		_prepara()
		it.main.weather_fx.seco = false             # aqui chove e o céu é o de baixo
		it.main.atmosphere.acima = false
		it.main.sky_fx.visible = true
		return
	if not pronta:
		return
	for i in _vivas.keys():
		_solta(i)
	for i in _arv.keys():
		_arv[i].queue_free()
	_arv.clear()
	for k in _nos_plantas:
		for n in _nos_plantas[k]:
			n.queue_free()
	_nos_plantas.clear()
	_capim.limpa()
	_baker.cancel_all()
	for k in _blocos:
		_blocos[k].queue_free()
		_baker.release(k)
	_blocos.clear()
	_usos.clear()
	for k in _nos_ruas:
		_nos_ruas[k].queue_free()
	_nos_ruas.clear()


func progresso(v: Rect2) -> float:
	if not pronta:
		return 1.0
	var n := 0
	var ok := 0
	for k in _chaves(v, 0.0):
		n += 1
		if _blocos.has(k):
			ok += 1
	for i in _perto(v):
		n += 1
		if _vivas.has(i):
			ok += 1
	return float(ok) / maxf(1.0, n)


# ---------------------------------------------------------------- chão
func _chaves(v: Rect2, m: float) -> Array:
	var r := []
	for y in range(maxi(0, int(floor((v.position.y - m) / BLOCO))), mini(int(d.h) / BLOCO, int(floor((v.end.y + m) / BLOCO))) + 1):
		for x in range(maxi(int(o.x) / BLOCO, int(floor((v.position.x - m) / BLOCO))), mini((int(o.x) + int(d.w)) / BLOCO, int(floor((v.end.x + m) / BLOCO))) + 1):
			r.append(Vector2i(x * BLOCO, y * BLOCO))
	return r


func _pinta_chao(v: Rect2) -> void:
	_uso += 1
	var quer := []
	var c := v.get_center()
	var todos := _chaves(v, 400.0)
	for k in todos:
		var g := Vector2i((k.x - int(o.x)) / BLOCO, k.y / BLOCO)
		if _tem_rua.has(g) and not _nos_ruas.has(k):
			var r := ColorRect.new()
			r.position = Vector2(k)
			r.size = Vector2(BLOCO, BLOCO)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.material = _mat_rua
			_ruas.add_child(r)
			_nos_ruas[k] = r
		if _blocos.has(k):
			_usos[k] = _uso
		else:
			quer.append([(Vector2(k) + Vector2(256, 256)).distance_squared_to(c), k])
	quer.sort_custom(func(a, b): return a[0] < b[0])
	_baker.cancel_all()
	for q in quer:
		_baker.request(q[1])
	var lim := maxi(24, todos.size() + 4)
	if _blocos.size() > lim:
		var ks := _blocos.keys()
		ks.sort_custom(func(a, b): return _usos.get(a, 0) < _usos.get(b, 0))
		for k in ks.slice(0, _blocos.size() - lim):
			_blocos[k].queue_free()
			_blocos.erase(k)
			_usos.erase(k)
			_baker.release(k)
	for k in _nos_ruas.keys():
		if not k in todos:
			_nos_ruas[k].queue_free()
			_nos_ruas.erase(k)


func _bloco_pronto(k: Vector2i, tx: Texture2D) -> void:
	if _blocos.has(k) or it.sala != "reino":
		return
	var s := Sprite2D.new()
	s.texture = tx
	s.centered = false
	s.position = Vector2(k)
	_chao.add_child(s)
	_blocos[k] = s
	_usos[k] = _uso


func _poe_plantas(v: Rect2) -> void:
	var x0 := int(floor((v.position.x - 250.0) / 500.0))
	var x1 := int(floor((v.end.x + 250.0) / 500.0))
	var y0 := int(floor((v.position.y - 250.0) / 500.0))
	var y1 := int(floor((v.end.y + 250.0) / 500.0))
	for k in _nos_plantas.keys():
		if k.x < x0 - 1 or k.x > x1 + 1 or k.y < y0 - 1 or k.y > y1 + 1:
			for n in _nos_plantas[k]:
				n.queue_free()
			_nos_plantas.erase(k)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var k := Vector2i(x, y)
			if _nos_plantas.has(k) or not _plantas.has(k):
				continue
			var l := []
			for i in _plantas[k]:
				l.append(it.main._make_plant(d.plantas[i]))
			_nos_plantas[k] = l
			return                                # uma quadra por quadro, para não travar


# ---------------------------------------------------------------- prédios e peças
func _ret(i: int) -> Rect2:                      # o desenho da peça no mundo, com folga
	var p: Array = d.pecas[i]
	var q := o + Vector2(float(p[1]), float(p[2]))
	if p[4] == "t":
		return Rect2(q - Vector2(90, 20), Vector2(180, float(p[5]) + 40.0))
	if p[4] == "k":
		return Rect2(q - Vector2(1100, 1260), Vector2(2200, 1320))
	if p[4] == "a":                              # muro comprido: a caixa certa, inclinação incluída
		var t: Array = d.tam[p[0]]
		var l := float(t[0]) * float(p[6])
		var s := float(p[7]) * float(t[0])
		return Rect2(q.x - (l if int(p[3]) == 1 else 0.0), q.y - float(t[1]) + minf(0.0, s) - (float(p[8]) if p.size() > 8 else 0.0), l, float(t[1]) + absf(s) + 20.0 + (float(p[8]) if p.size() > 8 else 0.0))
	var m := 700.0 if str(p[0]).begins_with("mansoes") else 420.0
	return Rect2(q - Vector2(m, m * 1.9), Vector2(m * 2.0, m * 1.9 + 60.0))


func _perto(v: Rect2) -> Array:
	var r := []
	for y in range(int(floor((v.position.y - o.y) / 1024.0)) - 1, int(floor((v.end.y + 1750.0 - o.y) / 1024.0)) + 1):
		for x in range(int(floor((v.position.x - 1550.0 - o.x) / 1024.0)), int(floor((v.end.x + 1550.0 - o.x) / 1024.0)) + 1):
			for i in _grade.get(Vector2i(x, y), []):
				if _ret(i).intersects(v):
					r.append(i)
	return r


func _poe_pecas(v: Rect2) -> void:
	var quer := {}
	for i in _perto(v.grow(330.0)):
		quer[i] = true
	for i in _vivas.keys():
		if not quer.has(i) and not _ret(i).intersects(v.grow(620.0)):
			_solta(i)
	var usadas := {}
	for i in quer:
		var c := "res://assets/reino/%s.webp" % d.pecas[i][0]
		usadas[c] = true
		if _vivas.has(i):
			continue
		if not _carrega.has(c):
			if _carrega.size() < 6 or _ret(i).intersects(v):
				_carrega[c] = null
				ResourceLoader.load_threaded_request(c)
		elif _carrega[c] == null and ResourceLoader.load_threaded_get_status(c) == ResourceLoader.THREAD_LOAD_LOADED:
			_carrega[c] = ResourceLoader.load_threaded_get(c)
			_nasce(i, _carrega[c])
			break                                  # uma textura nova por quadro
		elif _carrega[c] != null:
			_nasce(i, _carrega[c])
	for c in _carrega.keys():
		if not usadas.has(c) and _carrega[c] != null:
			_carrega.erase(c)


func _spr(tx: Texture2D, r: Rect2, esp: bool, pai: Node, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tx
	s.centered = false
	s.region_enabled = true
	s.region_rect = r
	s.flip_h = esp
	s.scale = Vector2(0.5, 0.5)
	s.position = pos
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.material = _mat_peca
	pai.add_child(s)
	return s


# põe o desenho em fatias, cada uma com o próprio pé na fila: o Jin passa pela frente e por trás do que corre na diagonal
# ref: ponto da peça que fica em pe; ex, ey: para onde vai cada px dela; cai: quanto o chão da peça desce por px
func _fatias(nos: Array, tx: Texture2D, pe: Vector2, ref: Vector2, ex: Vector2, ey: Vector2, n: int, cai: float, sobe := 0.0, frente := false) -> void:
	var w := float(tx.get_width())
	var h := float(tx.get_height())
	for k in n:
		var a := w * k / n
		var b := w * (k + 1) / n
		var y := minf(pe.y + cai * (a - ref.x), pe.y + cai * (b - ref.x))
		if frente:                                # a hera fica sempre na frente do muro em que ela sobe
			y = maxf(pe.y + cai * (a - ref.x), pe.y + cai * (b - ref.x)) + 1.0
		var g := Node2D.new()
		g.position = Vector2(pe.x + ex.x * (a - ref.x), y - 4.0)
		it.ysort.add_child(g)
		var s := _spr(tx, Rect2(a, 0, b - a, h), false, g, Vector2.ZERO)
		s.transform = Transform2D(ex, ey, pe + ex * (a - ref.x) - ey * ref.y - g.position - Vector2(0, sobe))
		nos.append(g)


func _nasce(i: int, tx: Texture2D) -> void:
	var p: Array = d.pecas[i]
	var nome: String = p[0]
	var pe := o + Vector2(p[1], p[2])
	var esp := int(p[3]) == 1
	var tipo: String = p[4]
	var w := float(tx.get_width())
	var h := float(tx.get_height())
	var e := float(d.esc.get(nome, 0.5))
	if tipo == "m" or tipo == "a":
		e *= float(p[5]) if float(p[5]) > 0.0 else 1.0
	elif tipo == "t":
		e *= float(p[6])
	elif tipo == "b":
		e *= float(p[5])
	var sg := -1.0 if esp else 1.0
	var nos := []
	var v := {"nos": nos, "a": 1.0, "topo": pe.y - h * e, "x0": pe.x - w * e / 2.0, "x1": pe.x + w * e / 2.0, "pe": pe.y, "tipo": tipo, "nome": nome}
	var raiz: Node2D = it._salas.reino[0]
	var ex := Vector2(sg * e, 0)
	var ref := Vector2(w / 2.0, h)
	match tipo:
		"c":                                      # bueiro: chão
			var s := _spr(tx, Rect2(0, 0, w, h), esp, raiz, pe - Vector2(w, h) * e / 2.0)
			s.z_index = -13
			nos.append(s)
		"g":                                      # terra e sombra no pé dos muros: chão
			var k := float(p[5])
			var s := _spr(tx, Rect2(0, 0, w, h), esp and p.size() > 7, raiz, pe)
			s.transform = Transform2D(Vector2(e * k, e * k * float(p[6])), Vector2(0, e * (k if p.size() > 7 else 1.0)), pe - (Vector2(150, 85) * k if p.size() > 7 else Vector2.ZERO))
			s.z_index = -12
			nos.append(s)
		"a":                                      # muro inclinado por código para fechar a volta
			var diag := nome.begins_with("muralha_diagonal")
			ref.x = 116.0 / 2.0 if diag else 0.0
			ex = Vector2(sg * e * float(p[6]), e * float(p[7]))
			_fatias(nos, tx, pe, ref, ex, Vector2(0, e), 5 if diag else maxi(4, ceili(absf(ex.y) * w / (14.0 if nome.begins_with("hera") else 70.0))), e * (float(p[7]) - (206.0 / 186.0 if diag else 0.0)), float(p[8]) if p.size() > 8 else 0.0, nome.begins_with("hera"))
			var x := pe.x - ex.x * ref.x
			v.x0 = minf(x, x + ex.x * w)
			v.x1 = maxf(x, x + ex.x * w)
			v.pe = maxf(pe.y, pe.y + ex.y * (w - ref.x))
			v.topo = minf(pe.y - h * e, pe.y - h * e + ex.y * (w - ref.x))
			v["r"] = [pe, ex.y / ex.x if not diag else (ex.y - 206.0 / 186.0 * e) / ex.x]
		"d":
			var c: Array = d.pes[nome]
			var l := w / c.size()
			for k in c.size():
				var j: int = c.size() - 1 - k if esp else k
				var n := Node2D.new()
				n.position = Vector2(pe.x - w / 4.0 + k * l / 2.0, pe.y - (h - float(c[j])) / 2.0 - 3.0)
				it.ysort.add_child(n)
				_spr(tx, Rect2(j * l, 0, l, h), esp, n, Vector2(0, pe.y - h / 2.0 - n.position.y))
				nos.append(n)
		"t":                                      # passeio da muralha que corre para o norte, visto de cima
			var n := Node2D.new()
			n.position = pe + Vector2(0, 285.0 * float(p[6]) + (float(p[7]) if p.size() > 7 else 0.0))
			it.ysort.add_child(n)
			var s := _spr(tx, Rect2(0, 10, w, minf(h - 11.0, float(p[5]) / e + 3.0)), esp, n, Vector2(-w * e / 2.0, pe.y - n.position.y))
			s.scale = Vector2(e, e)
			nos.append(n)
			v.topo = pe.y
			v.pe = pe.y + float(p[5])
		"b":                                      # bandeira presa na muralha, no castelo ou na ponta da torre
			var n := Node2D.new()
			n.position = Vector2(pe.x, o.y + float(p[6]))
			it.ysort.add_child(n)
			var mastro := nome == "bandeira_flamula"
			var s := _spr(tx, Rect2(0, 0, w, h), esp, n, Vector2(-w * e / 2.0, pe.y - n.position.y - (h * e if mastro else 0.0)))
			s.scale = Vector2(e, e)
			if nome.begins_with("bandeira"):
				s.material = _mat_mastro if mastro else _mat_pano
			nos.append(n)
			v.pe = o.y + float(p[6])
			v.topo = pe.y - 60.0
		_:
			var n := Node2D.new()
			var par := float(_pred[nome].pe) if tipo == "f" and _pred.has(nome) else -1.0      # pé da parede: escada e caixotes ficam na frente dela
			n.position = pe - Vector2(0, par + 5.0 if par >= 0.0 else (14.0 if tipo == "f" else 3.0))
			if par >= 0.0:
				v.pe = pe.y - par
			if nome == "praca_fonte":
				n.position.y -= 58.0
			it.ysort.add_child(n)
			var s := _spr(tx, Rect2(0, 0, w, h), esp, n, Vector2(-w * e / 2.0, pe.y - h * e - n.position.y))
			s.scale = Vector2(e, e)
			if nome.begins_with("bandeira"):
				s.material = _mat_mastro if nome == "bandeira_mastro" else _mat_pano
			nos.append(n)
			if nome == "praca_fonte":
				_monta_fonte(n, Vector2(0, pe.y - n.position.y))
			if _pred.has(nome):
				for f in _pred[nome].fumo:
					if nome.begins_with("oficinas") or _sorte(i, int(f[0])) > 0.22:      # algumas lareiras estão apagadas
						_monta_fumo(n, Vector2(sg * float(f[0]), pe.y - float(f[1]) - n.position.y), nome.begins_with("oficinas"))
	# sombra deitada para a direita
	if tipo in ["o", "f", "d", "m", "a"] and not nome.begins_with("hera"):
		var s := Sprite2D.new()
		s.texture = tx
		s.centered = false
		s.flip_h = esp and tipo != "a"
		s.material = _mat_som
		s.z_index = -11
		var alt := {"o": 6.0, "f": 14.0, "d": 60.0, "m": 40.0 * e, "a": 6.0}[tipo] as float
		if tipo == "f" and _pred.has(nome):
			alt = float(_pred[nome].pe) + 8.0
		if tipo == "a":
			s.transform = Transform2D(ex, Vector2(-0.48, 0.30) * e, pe - ex * ref.x + Vector2(0.48, -0.30) * e * h - Vector2(0, alt))
		else:
			s.transform = Transform2D(Vector2(e, 0), Vector2(-0.48, 0.30) * e, pe + Vector2(-w * e / 2.0 + 0.48 * h * e, -0.30 * h * e - alt))
		raiz.add_child(s)
		v["som"] = s
	var cl := "res://assets/reino/luz/%s.webp" % nome
	if _pred.has(nome) and ResourceLoader.exists(cl):
		v["luz"] = load(cl)
		v["jan"] = _janelas_de(i, nome, pe, sg)
		v["esp"] = esp
	_vivas[i] = v


func _sorte(i: int, j: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(j) * 78.233) * 43758.5453, 1.0)


# cada janela: [recorte na folha, lugar no mundo, tipo, hora de acender (noite de 0 a 1), centro no chão, largura, altura do vidro, sorte]
func _janelas_de(i: int, nome: String, pe: Vector2, sg: float) -> Array:
	var r := []
	var j := 0
	for l in _pred[nome].luz:
		j += 1
		var tipo := int(l[6])
		if tipo == 0 and not nome.begins_with("castelo") and _sorte(i, j) < 0.20:
			continue                                 # alguém já foi dormir
		var dst := Rect2(pe + Vector2(float(l[4]), float(l[5])), Vector2(l[2], l[3]))
		if sg < 0.0:
			dst.position.x = pe.x - float(l[4]) - float(l[2])
		var c := Vector2(pe.x + sg * float(l[7]), pe.y - float(_pred[nome].pe))
		var alto := float(l[9]) - float(_pred[nome].pe)
		var tapada := false                        # copa de árvore na frente
		for y in [-1, 0, 1]:
			for x in [-1, 0, 1]:
				for a in _grade_arv.get(Vector2i((int(c.x - o.x) >> 10) + x, (int(c.y - o.y) >> 10) + y), []):
					var q: Array = d.arvores[a]
					var h := float(q[3])
					if o.y + float(q[2]) > pe.y and absf(o.x + float(q[1]) - c.x) < h * 0.40 and o.y + float(q[2]) - h * 0.95 < pe.y - alto - 10.0:
						tapada = true
		if not tapada:
			r.append([Rect2(l[0], l[1], l[2], l[3]), dst, tipo, (0.16 + 0.44 * _sorte(i, j + 50)) if tipo == 0 else 0.12, c, float(l[8]), alto, _sorte(j, i)])
	return r


func _solta(i: int) -> void:
	for n in _vivas[i].nos:
		n.queue_free()
	if _vivas[i].has("som"):
		_vivas[i].som.queue_free()
	_vivas.erase(i)


# atrás de um prédio, da muralha ou de uma árvore: fica translúcido para o Jin aparecer
func _transparece(dt: float) -> void:
	var p := it.player.global_position
	for mt in [_mat_peca, _mat_pano, _mat_mastro]:
		mt.set_shader_parameter("jin", p)
	for i in _vivas:
		var v: Dictionary = _vivas[i]
		if v.tipo == "g" or v.tipo == "c" or v.tipo == "o" or v.tipo == "t":
			continue
		var m: float = -70.0 if v.tipo == "b" else (-170.0 if v.tipo == "a" else (52.0 if v.tipo == "m" else 14.0))
		var tapa: bool = p.x > float(v.x0) + m - 30.0 and p.x < float(v.x1) - m + 30.0 and p.y - (-200.0 if v.tipo == "a" else 100.0) > float(v.topo) and p.y < float(v.pe) - 4.0
		if tapa and v.tipo == "d":                # na diagonal, só quando o pé dele está acima do pé da fatia
			var c: Array = v.nos
			var k := clampi(int((p.x - float(v.x0)) / (float(v.x1) - float(v.x0)) * c.size()), 0, c.size() - 1)
			tapa = p.y < c[k].position.y - 2.0
		elif tapa and v.tipo == "a":
			tapa = p.y < float(v.r[0].y) + float(v.r[1]) * (p.x - float(v.r[0].x)) - 20.0
		var a: float = move_toward(float(v.a), 0.4 if tapa else 1.0, dt * 2.6)
		if a != float(v.a):
			v.a = a
			for n in v.nos:
				(n.get_child(0) as CanvasItem).self_modulate.a = a


# ---------------------------------------------------------------- árvores do Bosque
func _poe_arvores(v: Rect2, dt: float) -> void:
	var g := v.grow(260.0)
	var p := it.player.global_position
	var fez := false
	for i in _arv.keys():
		var a: Array = d.arvores[i]
		var q := o + Vector2(a[1], a[2])
		if q.x < g.position.x or q.x > g.end.x or q.y < g.position.y or q.y > g.end.y + 300.0:
			_arv[i].queue_free()
			_arv.erase(i)
			continue
		var meio: Node2D = _arv[i].get_meta("meio")
		var tapa := absf(p.x - q.x) < float(a[3]) * 0.40 and p.y < q.y - 6.0 and p.y > q.y - float(a[3]) * 0.92
		meio.modulate.a = move_toward(meio.modulate.a, 0.42 if tapa else 1.0, dt * 3.4)
	for y in range(int(floor(g.position.y / 1024.0)), int(floor((g.end.y + 300.0) / 1024.0)) + 1):
		for x in range(int(floor((g.position.x - o.x) / 1024.0)), int(floor((g.end.x - o.x) / 1024.0)) + 1):
			for i in _grade_arv.get(Vector2i(x, y), []):
				if fez or _arv.has(i):
					continue
				var a: Array = d.arvores[i]
				var q := o + Vector2(a[1], a[2])
				if q.x < g.position.x or q.x > g.end.x or q.y < g.position.y or q.y > g.end.y + 300.0:
					continue
				var j: Dictionary = _dados_arv[a[0]]
				var e := float(a[3]) / float(j.h)
				var n: Node2D = it.main.arvore(a[0], {"x": q.x, "y": q.y + (float(j.h) - float(j.pe[1])) * e, "w": float(j.w) * e, "h": float(a[3]), "v": int(a[4]), "lwp": fposmod(q.x * 0.0137, 1.0)})
				it.ysort.add_child(n)
				_arv[i] = n
				fez = true


var _dados_arv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/arvores.json"))


# ---------------------------------------------------------------- água da fonte e fumaça
func _monta_fonte(n: Node2D, pe: Vector2) -> void:
	_agua = Node2D.new()
	_agua.position = pe
	_agua.draw.connect(_desenha_agua.bind(_agua))
	n.add_child(_agua)


func _arco(n: Node2D, a: Vector2, b: Vector2, alto: float, fase: float, larg: float) -> void:
	var ps := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		ps.append(a.lerp(b, u) + Vector2(sin(t * 7.0 + u * 5.0 + fase) * 0.8 * u, -alto * 4.0 * u * (1.0 - u) * 0.5))
	n.draw_polyline(ps, Color(0.62, 0.84, 0.95, 0.55), larg, true)
	n.draw_polyline(ps, Color(1, 1, 1, 0.55), larg * 0.35, true)
	var g := fposmod(t * 1.7 + fase, 1.0)
	n.draw_circle(a.lerp(b, g) + Vector2(0, -alto * 2.0 * g * (1.0 - g)), 1.4, Color(1, 1, 1, 0.8), true, -1.0, true)


# coordenadas em px de mundo a partir do pé da fonte (a peça tem 361 x 316)
func _desenha_agua(n: Node2D) -> void:
	var c := Vector2(0, -100)
	var fora := PackedVector2Array()
	for i in 40:
		var a := i * TAU / 40.0
		var q := Vector2(cos(a) * 146.0, sin(a) * 63.0)
		fora.append(c + q)
	# a bacia em volta do pedestal: dois meios anéis, para não pintar por cima dele
	for lado in [-1.0, 1.0]:
		var pol := PackedVector2Array()
		for i in 21:
			var a := PI * (0.5 - i / 20.0) if lado > 0.0 else PI * (0.5 + i / 20.0)
			pol.append(c + Vector2(cos(a) * 146.0, sin(a) * 63.0))
		for i in 21:
			var a := PI * (-0.5 + i / 20.0) if lado > 0.0 else PI * (1.5 - i / 20.0)
			pol.append(c + Vector2(cos(a) * 47.0, 2.0 + sin(a) * 22.0))
		n.draw_colored_polygon(pol, Color(0.20, 0.50, 0.64, 0.70))
	for i in 5:                                   # ondas que se abrem
		var u := fposmod(t * 0.33 + i * 0.2, 1.0)
		var q := PackedVector2Array()
		for k in 41:
			var a := k * TAU / 40.0
			q.append(c + Vector2(cos(a) * lerpf(56.0, 143.0, u), 2.0 + sin(a) * lerpf(25.0, 61.0, u)))
		n.draw_polyline(q, Color(0.86, 0.97, 1.0, 0.34 * sin(u * PI)), 1.5, true)
	for i in 9:                                   # brilhos do sol na água
		var a := i * 2.4 + 0.4
		var f := pow(maxf(0.0, sin(t * 1.4 + i * 1.9)), 6.0)
		var q := c + Vector2(cos(a) * (88.0 + 40.0 * sin(i * 3.1)), 4.0 + sin(a) * (40.0 + 14.0 * sin(i * 3.1)))
		n.draw_line(q - Vector2(5, 0), q + Vector2(5, 0), Color(1, 1, 1, 0.75 * f), 1.6, true)
	for i in 6:                                   # da taça de cima para a do meio
		var x := -30.0 + 12.0 * i
		_arco(n, Vector2(x, -274 + absf(x) * -0.05), Vector2(x * 1.45, -222), 7.0, i * 0.17, 2.4)
	for i in 8:                                   # da taça do meio para a bacia
		var x := -61.0 + 17.4 * i
		_arco(n, Vector2(x, -203 + (61.0 - absf(x)) * 0.16), Vector2(x * 1.42, -92 + (61.0 - absf(x)) * 0.46), 9.0, i * 0.13, 3.0)


func _monta_fumo(n: Node2D, pos: Vector2, forja: bool) -> void:
	var f := CPUParticles2D.new()
	f.texture = _fumo
	f.position = pos
	f.amount = 12 if forja else 8
	f.lifetime = 5.2
	f.preprocess = 5.0
	f.direction = Vector2(0.25, -1)
	f.spread = 9.0
	f.gravity = Vector2(5, -3)
	f.initial_velocity_min = 13.0
	f.initial_velocity_max = 22.0
	f.scale_amount_min = 0.35
	f.scale_amount_max = 0.62
	var cv := Curve.new()
	cv.max_value = 3.0
	cv.add_point(Vector2(0, 0.45))
	cv.add_point(Vector2(1, 2.4))
	f.scale_amount_curve = cv
	var c := Color(0.42, 0.40, 0.40) if forja else Color(0.80, 0.80, 0.82)
	f.color_ramp = Torre._rampa([Color(c, 0.0), Color(c, 0.40), Color(c, 0.20), Color(c, 0.0)])
	n.add_child(f)


# ---------------------------------------------------------------- quadro
func update(v: Rect2, q: Vector2, livre: bool, dt: float) -> void:
	t += dt
	_pinta_chao(v)
	_poe_plantas(v)
	_poe_pecas(v)
	_poe_arvores(v, dt)
	_transparece(dt)
	_capim.update(v, dt)
	var n := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
	_mat_som.set_shader_parameter("forca", 0.42 * (1.0 - 0.75 * n))
	if is_instance_valid(_agua) and _agua.is_inside_tree():
		_agua.queue_redraw()
	it.player.cam_extra = Vector2.ZERO
	if livre and q.y > SAI:
		it.vai("bosque", PLACA_VOLTA, 4, Color(0.03, 0.025, 0.02), 0.5, 0.8)


# janelas, lampiões e a forja, por cima da escuridão
func luz(n: float) -> void:
	if n < 0.03:
		return
	var flo: Texture2D = it.torre._floco
	var rad: Texture2D = it.torre._rad
	var p := it.player.global_position
	for i in _vivas:
		var v: Dictionary = _vivas[i]
		if v.has("luz"):
			for w in v.jan:
				var k := smoothstep(float(w[3]), float(w[3]) + 0.10, n) * float(v.a)
				if k <= 0.0:
					continue
				var u: float = w[7]
				if int(w[2]) == 2:                       # tocha e fornalha
					k *= 0.90 + 0.07 * sin(t * 9.0 + u * 30.0) + 0.05 * sin(t * 15.7 + u * 11.0)
				else:                                  # vela e lamparina, quase paradas
					k *= 0.965 + 0.035 * sin(t * (1.6 + u * 2.4) + u * 40.0)
				var c: Vector2 = w[4]
				# o Jin na frente da janela não fica com o vidro por cima dele
				if p.y > c.y - 8.0 and p.y - 122.0 < c.y - float(w[6]) and p.y < c.y + 150.0:
					k *= lerpf(0.30, 1.0, smoothstep(0.0, 34.0, absf(p.x - c.x) - float(w[5]) * 0.5 - 14.0))
				var r: Rect2 = w[1]
				if v.esp:
					r = Rect2(r.position, Vector2(-r.size.x, r.size.y))      # largura negativa: espelha no lugar
				it._luz.draw_texture_rect_region(v.luz, r, w[0], Color(1, 1, 1, k))
				if float(w[6]) < 175.0 and v.tipo == "f":                  # clarão no chão, debaixo das janelas de baixo
					var forte := 0.36 if int(w[2]) == 0 else 0.62
					it._brilho(rad, c + Vector2(0, 30), float(w[5]) * 0.75 + 62.0, 46.0, Color(1.0, 0.86, 0.66, forte * k))
		if v.nome == "praca_poste":
			var c := Vector2((float(v.x0) + float(v.x1)) / 2.0, float(v.pe))
			var f := 1.0 + 0.04 * sin(t * 8.0 + i * 2.0)
			var u := _sorte(i, 3)
			var ac := smoothstep(0.10 + 0.12 * u, 0.20 + 0.12 * u, n)      # o acendedor passa de poste em poste
			if ac <= 0.0:
				continue
			it._luz.draw_texture_rect(_lampiao, Rect2(c + Vector2(-38.25, -250.5 + 3.0), Vector2(76.5, 135)), false, Color(1, 1, 1, ac))
			var fl := c + Vector2(0.4, -196.5)            # a chama dentro do vidro
			var alt := 12.0 + 1.6 * sin(t * 7.0 + u * 30.0) + 0.9 * sin(t * 12.3 + u * 50.0)
			var vx := 0.9 * sin(t * 5.1 + u * 20.0)
			it._luz.draw_colored_polygon(PackedVector2Array([fl + Vector2(-2.6, -1.6), fl + Vector2(-2.0, -5.6), fl + Vector2(vx, -alt), fl + Vector2(2.0, -5.6), fl + Vector2(2.6, -1.6), fl + Vector2(0, 0.6)]), Color(1.0, 0.72, 0.30, 0.9 * ac))
			it._luz.draw_circle(fl + Vector2(0, -3.0), 1.7, Color(1, 0.96, 0.8, 0.9 * ac), true, -1.0, true)
			it._brilho(flo, c + Vector2(0, -202), 40 * f, 40 * f, Color(1.0, 0.76, 0.42, 0.26 * ac))
			it._brilho(rad, c + Vector2(0, -205), 170 * f, 170 * f, Color(1, 1, 1, 0.32 * ac))
			it._brilho(rad, c + Vector2(0, 4), 290 * f, 130 * f, Color(1, 1, 1, 0.52 * ac))
		elif v.nome == "oficinas_ferreiro_frente":
			var c := Vector2(lerpf(float(v.x0), float(v.x1), 0.5), float(v.pe) + 10.0)
			it._brilho(rad, c, 250, 90, Color(1.0, 0.62, 0.36, (0.50 + 0.10 * sin(t * 9.0)) * n))
