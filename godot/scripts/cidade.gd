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
var _mat_agua: ShaderMaterial
var _quedas: MeshInstance2D
var _tx_fogo: Texture2D
var _donos := {}
var _abre := {}                               # índice da casa -> quanto a porta está aberta
var _quer := {}                               # portas que devem ficar abertas até quando
var _bate := 0.0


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


# ---------------------------------------------------------------- portas: [esquerda, topo, direita, soleira na arte, arco, dobradiça (-1 esquerda, 1 direita, 0 duas folhas)]
const PORTAS := {
	"lojas_geral_frente": [299, 1166, 426, 1411, 0, -1], "lojas_padaria_frente": [278, 1121, 406, 1382, 1, -1], "equip_armas_frente": [276, 1147, 392, 1402, 1, -1],
	"lojas_alquimia_frente": [286, 1245, 413, 1491, 0, -1], "equip_joias_frente": [262, 1235, 380, 1492, 1, -1], "equip_alfaiate_frente": [262, 1183, 381, 1435, 0, -1],
	"guilda_bar_frente": [1015, 1302, 1176, 1533, 0, 1], "guilda_guilda_frente": [701, 1356, 955, 1562, 0, 0], "predios_banco_frente": [508, 1017, 677, 1289, 1, 0]}


# o meio da soleira, no mundo
func porta_em(i: int) -> Vector2:
	var p: Array = d.pecas[i]
	var a: Array = PORTAS[p[0]]
	var tam: Vector2 = _tam_porta(p[0])
	var e := float(d.esc.get(p[0], 0.5))
	return o + Vector2(float(p[1]) + (-1.0 if int(p[3]) == 1 else 1.0) * ((float(a[0]) + float(a[2])) / 2.0 - tam.x / 2.0) * e, float(p[2]))


var _tams := {}
func _tam_porta(n: String) -> Vector2:
	if not _tams.has(n):
		_tams[n] = (load("res://assets/reino/%s.webp" % n) as Texture2D).get_size()
	return _tams[n]


func _monta_porta(n: Node2D, i: int, tx: Texture2D, sg: float, base: float) -> void:
	var nome: String = d.pecas[i][0]
	var a: Array = PORTAS[nome]
	var c := Node2D.new()
	c.scale = Vector2(sg * 0.5, 0.5)
	c.position = Vector2(0, base)
	n.add_child(c)
	var meio := Vector2(tx.get_width() / 2.0, tx.get_height())
	c.draw.connect(func():
		var k: float = _abre.get(i, 0.0)
		if k < 0.004:
			return
		var x0: float = a[0]
		var x1: float = a[2]
		var y0: float = a[1]
		var y1: float = a[3]
		var forma := PackedVector2Array()              # o vão
		if int(a[4]) == 1:
			var m := (x1 - x0) / 2.0
			for j in 17:
				var g := PI + PI * j / 16.0
				forma.append(Vector2(x0 + m + cos(g) * m, y0 + m + sin(g) * m) - meio)
		else:
			forma.append(Vector2(x0, y0) - meio)
			forma.append(Vector2(x1, y0) - meio)
		forma.append(Vector2(x1, y1) - meio)
		forma.append(Vector2(x0, y1) - meio)
		var cs := PackedColorArray()
		var no := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
		for q in forma:                                # lá dentro: claro perto do chão, escuro em cima
			cs.append(Color(0.13, 0.08, 0.05).lerp(Color(0.55, 0.36, 0.20).lerp(Color(0.95, 0.62, 0.30), no), smoothstep(y0, y1, q.y + meio.y) * 0.8))
		c.draw_polygon(forma, cs)
		var folhas := [[x0, x1, int(a[5])]] if int(a[5]) != 0 else [[x0, (x0 + x1) / 2.0, -1], [(x0 + x1) / 2.0, x1, 1]]
		for f in folhas:                               # a folha gira para dentro: encolhe na direção da dobradiça e a ponta some para o fundo
			var fx := 1.0 - 0.80 * k
			var esq: bool = f[2] < 0
			var gx: float = f[0] if esq else f[1]
			var pt := PackedVector2Array()
			var uv := PackedVector2Array()
			var co := PackedColorArray()
			for j in 13:                               # contorno de cima, seguindo o arco
				var x := lerpf(f[0], f[1], j / 12.0)
				var y := y0
				if int(a[4]) == 1:
					var m := (x1 - x0) / 2.0
					y = y0 + m - sqrt(maxf(0.0, m * m - pow(x - x0 - m, 2.0)))
				_canto(pt, uv, co, x, y, gx, fx, k, (y0 + y1) / 2.0, f, meio, tx)
			for x in [f[1], f[0]]:
				_canto(pt, uv, co, x, y1, gx, fx, k, (y0 + y1) / 2.0, f, meio, tx)
			c.draw_polygon(pt, co, uv, tx))
	_vivas[i]["porta"] = c


func _canto(pt: PackedVector2Array, uv: PackedVector2Array, co: PackedColorArray, x: float, y: float, gx: float, fx: float, k: float, ym: float, f: Array, meio: Vector2, tx: Texture2D) -> void:
	var longe: float = absf(x - gx) / (float(f[1]) - float(f[0]))
	pt.append(Vector2(gx + (x - gx) * fx, ym + (y - ym) * (1.0 - 0.10 * k * longe)) - meio)
	uv.append(Vector2(x, y) / tx.get_size())
	var s := 1.0 - 0.42 * k * (0.4 + 0.6 * longe)
	co.append(Color(s, s, s))


# empurrar a porta entra na casa
func _entra_em_casa(livre: bool, dt: float) -> void:
	var p := it.player.global_position
	var s: Vector2 = it.main.hud_node.stick_vector
	var qual := -1
	for i in _vivas:
		if not PORTAS.has(d.pecas[i][0]):
			continue
		var c := porta_em(i)
		var a: Array = PORTAS[d.pecas[i][0]]
		if absf(p.x - c.x) < (float(a[2]) - float(a[0])) * 0.25 + 14.0 and p.y > c.y - 70.0 and p.y < c.y + 34.0:
			qual = i
		var alvo := 1.0 if t < float(_quer.get(i, -1.0)) else 0.0
		var k := move_toward(float(_abre.get(i, 0.0)), alvo, dt / (0.34 if alvo > 0.0 else 0.6))
		if k != float(_abre.get(i, 0.0)):
			_abre[i] = k
			if _vivas[i].has("porta"):
				_vivas[i].porta.queue_redraw()
	_bate = _bate + dt if qual >= 0 and livre and s.y < -0.45 and absf(s.x) < 0.75 else 0.0
	if _bate > 0.12:
		_bate = 0.0
		_quer[qual] = t + 1.6
		som_porta(true)
		it.vai("loja", it.loja.entrada(qual), 0, Color(0.03, 0.025, 0.02), 0.85, 0.45)
		it.torre._vista["loja_qual"] = qual
		it.torre._grava()


func som_porta(abrindo: bool) -> void:
	var au := GameAudio.current
	if au == null:
		return
	au.hit(0.07, 0.10, 620.0, 260.0, 1.6)             # o trinco
	au.tone(210.0 if abrindo else 170.0, 262.0 if abrindo else 120.0, 0.30, 0.010, "sawtooth")
	if not abrindo:
		au._later(0.26, func(): au.hit(0.12, 0.16, 240.0, 90.0, 1.0, "lowpass"))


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
		it.main.hud_node.toast("Estrada para o Reino Nobre.")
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
				n.position.y -= 100.0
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
			if nome == "oficinas_ferreiro_frente":
				_monta_forja(n, Vector2(-w / 4.0, pe.y - h / 2.0 - n.position.y), v)
			var dono := DonoOficina.de(nome) if nome.begins_with("oficinas") else ""
			if dono != "":
				var g := DonoOficina.new()
				n.add_child(g)
				g.monta(dono, Vector2(-w / 4.0, pe.y - h / 2.0 - n.position.y), _mat_peca, _fumo)
				v["dono"] = g
				if not _donos.has(dono):                        # empurrar o balcão puxa conversa
					_donos[dono] = {"pos": pe + Vector2(-w / 4.0 + float(g.m.x) / 2.0, -34.0), "rx": 92.0, "ry": 42.0, "fala": DonoOficina.FALAS[dono][0], "falas": DonoOficina.FALAS[dono], "nome": dono, "e": 1.0, "solta": true}
					it._pecas.reino.append(_donos[dono])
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
	if PORTAS.has(nome):
		_monta_porta(nos[0], i, tx, sg, pe.y - (nos[0] as Node2D).position.y)


# a chama da forja: 24 quadros (tools/reino_forja.py) sobre as brasas e fagulhas que sobem
const FORJA := Vector2(416, 1044)              # canto do quadro na arte
func _monta_forja(n: Node2D, canto: Vector2, v: Dictionary) -> void:
	_tx_fogo = load("res://assets/reino/forja_fogo.webp")
	var s := Sprite2D.new()
	s.texture = _tx_fogo
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, 160, 128)
	s.scale = Vector2(0.5, 0.5)
	s.position = canto + FORJA / 2.0
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.add_child(s)
	v["fogo"] = s
	v["fogo_em"] = n.position + s.position
	var f := CPUParticles2D.new()
	f.texture = _fumo
	f.position = s.position + Vector2(40, 50)
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	f.emission_rect_extents = Vector2(16, 2)
	f.amount = 7
	f.lifetime = 0.9
	f.direction = Vector2(0, -1)
	f.spread = 24.0
	f.gravity = Vector2(0, -12)
	f.initial_velocity_min = 16.0
	f.initial_velocity_max = 38.0
	var g := 1.0 / float(_fumo.get_width())
	f.scale_amount_min = g * 1.6
	f.scale_amount_max = g * 2.8
	var r := Gradient.new()
	r.set_color(0, Color(1.0, 0.86, 0.45, 1.0))
	r.set_color(1, Color(1.0, 0.35, 0.08, 0.0))
	f.color_ramp = r
	n.add_child(f)


func _quadro_fogo() -> Rect2:
	var k := int(t * 15.0) % 24
	return Rect2((k % 8) * 160, int(k / 8.0) * 128, 160, 128)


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
# a fonte: espelhos d'água com a pedra por baixo (reino_agua), as quedas numa malha só (reino_queda) e os respingos. Medidas na arte, 727 x 636
func _monta_fonte(n: Node2D, pe: Vector2) -> void:
	_agua = Node2D.new()
	_agua.position = pe + Vector2(-727.0, -1272.0) / 4.0
	_agua.scale = Vector2(0.5, 0.5)
	n.add_child(_agua)
	var ru: Texture2D = load("res://assets/ground/noise.png")
	var s := Sprite2D.new()
	s.texture = load("res://assets/reino/praca_fonte.webp")
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat_agua = ShaderMaterial.new()
	_mat_agua.shader = load("res://scripts/reino_agua.gdshader")
	_mat_agua.set_shader_parameter("mapa", load("res://assets/reino/fonte_agua.png"))
	_mat_agua.set_shader_parameter("ruido", ru)
	s.material = _mat_agua
	_agua.add_child(s)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var cor := PackedColorArray()
	var ix := PackedInt32Array()
	var bate := PackedVector2Array()
	# do topo: brota, sobe um pouco e abre em volta da taça de cima (os de trás primeiro)
	for g in [-90, -140, -40, 180, 0, 148, 32, 118, 62, 90]:
		var a := deg_to_rad(g)
		_fita(v, uv, cor, ix, Vector2(364, 8), Vector2(364 + 60 * cos(a), 74 + 21 * sin(a)), 30.0, 7.0, 12.0, 0.8 if g >= 0 else 0.45)
	# da taça de cima para a do meio, pela beirada e pelo bico da frente
	for g in [180, 0, 152, 28, 122, 58, 90]:
		var a := deg_to_rad(g)
		var b := Vector2(364 + 92 * cos(a), 184 + 30 * sin(a))
		_fita(v, uv, cor, ix, Vector2(364 + 66 * cos(a), 76 + 25 * sin(a)), b, 5.0, 9.0 if g != 90 else 13.0, 13.0, 0.9)
		if g in [152, 28, 90]:
			bate.append(b)
	# da taça do meio para a piscina: cinco bicos fortes e fios mais finos entre eles
	for g in [180, 0, 158, 22, 135, 45, 112, 68, 90]:
		var a := deg_to_rad(g)
		var forte: bool = g % 45 == 0
		var b := Vector2(364 + (178 if forte else 162) * cos(a), 351 + (102 if forte else 92) * sin(a))
		_fita(v, uv, cor, ix, Vector2(364 + 122 * cos(a), 185 + 53 * sin(a)), b, 11.0, 15.0 if forte else 7.0, 27.0 if forte else 13.0, 1.0 if forte else 0.75)
		bate.append(b)
		if forte:
			bate.append(b)
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_TEX_UV] = uv
	ar[Mesh.ARRAY_COLOR] = cor
	ar[Mesh.ARRAY_INDEX] = ix
	var ma := ArrayMesh.new()
	ma.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var q := MeshInstance2D.new()
	q.mesh = ma
	var mq := ShaderMaterial.new()
	mq.shader = load("res://scripts/reino_queda.gdshader")
	mq.set_shader_parameter("ruido", ru)
	q.material = mq
	_agua.add_child(q)
	_quedas = q
	# respingos: gotas que saltam e uma névoa rala onde a água bate
	for nevoa in [true, false]:
		var f := CPUParticles2D.new()
		f.texture = _fumo
		f.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
		f.emission_points = bate
		f.amount = 26 if nevoa else 54
		f.lifetime = 1.1 if nevoa else 0.55
		f.preprocess = 1.0
		f.direction = Vector2(0, -1)
		f.spread = 70.0 if nevoa else 30.0
		f.gravity = Vector2(0, 0 if nevoa else 520)
		f.initial_velocity_min = 6.0 if nevoa else 60.0
		f.initial_velocity_max = 18.0 if nevoa else 125.0
		var g0 := 2.0 / float(_fumo.get_width())
		f.scale_amount_min = g0 * (11.0 if nevoa else 2.2)
		f.scale_amount_max = g0 * (20.0 if nevoa else 4.2)
		var rampa := Gradient.new()
		rampa.set_color(0, Color(0.92, 0.98, 1.0, 0.0 if nevoa else 0.95))
		rampa.add_point(0.25, Color(0.92, 0.98, 1.0, 0.30 if nevoa else 0.95))
		rampa.set_color(rampa.get_point_count() - 1, Color(0.80, 0.94, 1.0, 0.0))
		f.color_ramp = rampa
		_agua.add_child(f)


# uma fita de a até b: alto é quanto ela sobe antes de cair; l0 e l1, a largura na saída e na chegada
func _fita(v: PackedVector3Array, uv: PackedVector2Array, cor: PackedColorArray, ix: PackedInt32Array, a: Vector2, b: Vector2, alto: float, l0: float, l1: float, forte: float) -> void:
	var n := 14
	var base := v.size()
	var pt := func(u: float) -> Vector2: return Vector2(lerpf(a.x, b.x, u), a.y + (b.y - a.y) * u * u - alto * 4.0 * u * (1.0 - u))
	var tinta := Color(_sorte(base, 7), clampf(a.distance_to(b) / 190.0, 0.2, 1.0), forte)
	for i in n + 1:
		var u := i / float(n)
		var p: Vector2 = pt.call(u)
		var t2: Vector2 = pt.call(minf(1.0, u + 0.02)) - pt.call(maxf(0.0, u - 0.02))
		var nr := Vector2(-t2.y, t2.x).normalized() * lerpf(l0, l1, u) * 0.5
		if nr.x > 0.0:
			nr = -nr
		for g in 2:
			var q := p + nr * (1.0 if g == 0 else -1.0)
			v.append(Vector3(q.x, q.y, 0))
			uv.append(Vector2(g, u))
			cor.append(tinta)
		if i < n:
			var k := base + i * 2
			ix.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))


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
	for i in _vivas:
		if _vivas[i].has("dono"):
			_vivas[i].dono.cor = _vivas[i].a
			_vivas[i].dono.anda(dt, it.player.global_position)
			_donos[_vivas[i].dono.quem].fala = DonoOficina.FALAS[_vivas[i].dono.quem][int(t / 14.0) % 2]
		if _vivas[i].has("fogo"):
			_vivas[i].fogo.region_rect = _quadro_fogo()
			_vivas[i].fogo.self_modulate.a = _vivas[i].a
	var n := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
	_mat_som.set_shader_parameter("forca", 0.42 * (1.0 - 0.75 * n))
	if is_instance_valid(_agua) and _agua.is_inside_tree():
		_mat_agua.set_shader_parameter("noite", n)
	it.player.cam_extra = Vector2.ZERO
	_entra_em_casa(livre, dt)
	if livre and q.y > SAI:
		it.vai("bosque", PLACA_VOLTA, 4, Color(0.03, 0.025, 0.02), 0.5, 0.8)


# uma luz e o Jin: na frente dela, só o corpo dele tapa; atrás do prédio, ela abre o mesmo furo macio da parede (a_peca). O resto continua aceso. r com largura negativa = espelhada
static func luz_atras(onde: Interior, tx: Texture2D, r: Rect2, reg: Rect2, cor: Color, jin: Vector2, na_frente: bool, a_peca := 1.0) -> void:
	var a := Rect2(r.position, r.size.abs())
	var furo := clampf((1.0 - a_peca) / 0.6, 0.0, 1.0)
	if not (na_frente and a.intersects(Rect2(jin + Vector2(-40, -136), Vector2(80, 144)))) and not (furo > 0.0 and a.intersects(Rect2(jin + Vector2(-118, -184), Vector2(236, 264)))):
		onde._luz.draw_texture_rect_region(tx, r, reg, cor)
		return
	var nx := clampi(int(a.size.x / 9.0), 4, 40)
	var ny := clampi(int(a.size.y / 9.0), 4, 28)
	var pt := PackedVector2Array()
	var uv := PackedVector2Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	var tam := tx.get_size()
	for y in ny + 1:
		for x in nx + 1:
			var f := Vector2(x / float(nx), y / float(ny))
			var q := a.position + a.size * f
			pt.append(q)
			uv.append((reg.position + reg.size * Vector2(1.0 - f.x if r.size.x < 0.0 else f.x, f.y)) / tam)
			var cabeca := ((q - jin - Vector2(0, -90)) / Vector2(29, 29)).length()
			var corpo := ((q - jin - Vector2(0, -38)) / Vector2(27, 46)).length()
			var m := smoothstep(0.82, 1.22, minf(cabeca, corpo)) if na_frente else 1.0
			if furo > 0.0:
				m *= 1.0 - 0.86 * furo * (1.0 - smoothstep(0.55, 1.0, ((q - jin + Vector2(0, 52)) / Vector2(118, 132)).length()))
			cs.append(Color(cor, cor.a * m))
			if x < nx and y < ny:
				var i := y * (nx + 1) + x
				ix.append_array(PackedInt32Array([i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1]))
	RenderingServer.canvas_item_add_triangle_array(onde._luz.get_canvas_item(), ix, pt, cs, uv, PackedInt32Array(), PackedFloat32Array(), tx.get_rid())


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
				var k := smoothstep(float(w[3]), float(w[3]) + 0.10, n)
				if k <= 0.0:
					continue
				var u: float = w[7]
				if int(w[2]) == 2:                       # tocha e fornalha
					k *= 0.90 + 0.07 * sin(t * 9.0 + u * 30.0) + 0.05 * sin(t * 15.7 + u * 11.0)
				else:                                  # vela e lamparina, quase paradas
					k *= 0.965 + 0.035 * sin(t * (1.6 + u * 2.4) + u * 40.0)
				var c: Vector2 = w[4]
				var r: Rect2 = w[1]
				if v.esp:
					r = Rect2(r.position, Vector2(-r.size.x, r.size.y))      # largura negativa: espelha no lugar
				luz_atras(it, v.luz, r, w[0], Color(1, 1, 1, k), p, p.y > float(v.pe) - 4.0, float(v.a))
				if float(w[6]) < 175.0 and v.tipo == "f":                  # clarão no chão, debaixo das janelas de baixo
					var forte := 0.36 if int(w[2]) == 0 else 0.62
					it._brilho(rad, c + Vector2(0, 30), float(w[5]) * 0.75 + 62.0, 46.0, Color(1.0, 0.86, 0.66, forte * k))
		if v.has("porta") and float(_abre.get(i, 0.0)) > 0.0:      # a luz de dentro sai pela porta aberta
			var a: Array = PORTAS[v.nome]
			var c := porta_em(i)
			var k: float = _abre[i] * n
			var m := Vector2(float(a[2]) - float(a[0]), float(a[3]) - float(a[1])) * 0.25
			var y := c.y - (_tam_porta(v.nome).y - float(a[3])) * 0.5
			it._brilho(flo, Vector2(c.x, y - m.y * 0.8), m.x * 1.1, m.y * 1.5, Color(1.0, 0.66, 0.32, 0.60 * k))
			it._brilho(rad, Vector2(c.x, y + 34.0), 120, 60, Color(1.0, 0.80, 0.55, 0.60 * k))
		if v.has("dono"):                              # lamparina dentro da oficina: o dono trabalha até tarde
			v.dono.acende(it, rad, p, n, i)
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
			it._luz.draw_set_transform(fl)                 # perto do zero: longe assim a conta do triângulo falha
			it._luz.draw_colored_polygon(PackedVector2Array([Vector2(-2.6, -1.6), Vector2(-2.0, -5.6), Vector2(vx, -alt), Vector2(2.0, -5.6), Vector2(2.6, -1.6), Vector2(0, 0.6)]), Color(1.0, 0.72, 0.30, 0.9 * ac))
			it._luz.draw_set_transform(Vector2.ZERO)
			it._luz.draw_circle(fl + Vector2(0, -3.0), 1.7, Color(1, 0.96, 0.8, 0.9 * ac), true, -1.0, true)
			it._brilho(flo, c + Vector2(0, -202), 40 * f, 40 * f, Color(1.0, 0.76, 0.42, 0.26 * ac))
			it._brilho(rad, c + Vector2(0, -205), 170 * f, 170 * f, Color(1, 1, 1, 0.32 * ac))
			it._brilho(rad, c + Vector2(0, 4), 290 * f, 130 * f, Color(1, 1, 1, 0.52 * ac))
		elif v.nome == "oficinas_ferreiro_frente":
			luz_atras(it, _tx_fogo, Rect2(v.fogo_em, Vector2(80, 64)), _quadro_fogo(), Color(1, 1, 1, 0.95 * n), p, p.y > float(v.pe) - 4.0, float(v.a))
			var c := Vector2(lerpf(float(v.x0), float(v.x1), 0.5), float(v.pe) + 10.0)
			it._brilho(rad, c, 250, 90, Color(1.0, 0.62, 0.36, (0.50 + 0.10 * sin(t * 9.0)) * n))
		elif v.nome == "praca_fonte":                 # a lua na água e o brilho das quedas
			var c := Vector2((float(v.x0) + float(v.x1)) / 2.0, float(v.pe) - 132.0)
			var br := 1.0 + 0.06 * sin(t * 1.7)
			it._brilho(flo, c, 215, 104, Color(0.20, 0.42, 0.62, 0.34 * n * br))
			it._brilho(flo, c + Vector2(0, -78), 74, 130, Color(0.34, 0.50, 0.66, 0.24 * n * br))
