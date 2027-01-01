extends Node
# 4º andar das Cavernas de Âmbar (Samuel, 31/12): o acampamento dos Pequebites no meio do salão de colunas, lugar seguro; a Lince de Âmbar e os guerreiros
# rondam em volta e atacam os monstros; a cabana da Anciã (por dentro é a sala "cabana" do Interior); o mirante, de onde se vê o reino; coelhos e mariposas.
# Sem class_name: a Gruta faz preload. Artes: tools/arte_vistas.py e tools/arte_acampamento.py.

const RX := 900.0                              # meia largura e meia altura do lugar seguro
const RY := 620.0
const PASTA := "res://assets/pequebite/"
const CABANA := Vector2(-20, -270)             # pé da cabana, a partir do centro do acampamento
const SALA := Vector2(700, 0)                  # sala de dentro: o meio dela
# peça, x, y, espelhada, meia largura e meia altura do que barra (0: não barra), rente ao chão
const PECAS := [["fogueira", 0, 70, 0, 52, 24], ["barraca", -560, -130, 0, 112, 40], ["barraca2", 560, -150, 1, 120, 40], ["barraca", 760, 285, 1, 112, 40], ["barraca2", -600, 220, 0, 120, 40],
	["estandarte", -300, -330, 0, 14, 8], ["estandarte", 270, -330, 1, 14, 8], ["armas", -410, 150, 0, 62, 18], ["mesamapa", -330, 20, 0, 62, 26], ["banco", -150, 150, 0, 70, 18], ["banco", 160, 160, 1, 70, 18],
	["sacos", -430, 330, 0, 58, 20], ["caixotes", 560, 430, 0, 58, 24], ["poste", -230, 330, 0, 10, 7], ["poste", 240, 340, 1, 10, 7], ["poste", -740, 60, 0, 10, 7], ["poste", 760, 40, 1, 10, 7],
	["palicada", -330, 540, 0, 96, 14], ["palicada", 330, 545, 1, 96, 14], ["palicada", -800, -190, 0, 96, 14], ["palicada", 810, -180, 1, 96, 14],
	["lenha", 215, -20, 0, 62, 24], ["cristal", 268, -215, 0, 24, 11], ["cristal", -300, -215, 0, 24, 11], ["cesto", 222, -168, 0, 40, 18], ["cristal", -690, -300, 0, 24, 11], ["cristal", 700, 420, 0, 24, 11]]
# móveis da cabana, a partir do meio da sala (o chão é uma elipse)
const DENTRO := [["tapete", 0, 52, 0, 0, 0], ["cama", -285, 5, 0, 92, 34], ["estante", 232, -66, 0, 56, 22], ["mesa", 176, 108, 0, 66, 28], ["caldeirao", -120, -70, 0, 50, 22], ["balanco", 85, -40, 1, 42, 20], ["banquinho", 96, 122, 0, 28, 13],
	["bau", -218, 112, 0, 54, 24], ["cristal", 306, 42, 0, 24, 11], ["cesto", -122, 146, 0, 42, 18], ["lenha", 130, -108, 0, 62, 20]]          # tudo dentro da curva da mureta
const FALAS := {
	"ancia": ["Anciã Neva: Entre, menino da luz. Faz muito tempo que ninguém de cima pisa aqui.", "Anciã Neva: Lá de cima nos chamam de anões. Nós somos os Pequebites. Pequenos no tamanho, nunca na palavra.", "Anciã Neva: O âmbar lembra de tudo. Ponha a mão nele e escute... Ele já conhece o seu nome.", "Anciã Neva: Do mirante, ao norte, você pode ver a nossa casa. Chegar lá é outra história.", "Anciã Neva: Descanse. Enquanto a fogueira estiver acesa, nenhum monstro passa das colunas."],
	"g0": ["Guerreiro Borin: A marreta não pesa. Ela só aparece quando a gente chama.", "Guerreiro Borin: Eu bato, você termina. É assim que se faz amizade aqui embaixo."],
	"g1": ["Guerreiro Taron: Perdi a conta dos tatus de hoje. Deixe alguns para mim!", "Guerreiro Taron: As colunas seguram o teto. Nós seguramos o resto."],
	"g2": ["Guerreiro Odo: Os degraus de baixo desabaram. Estamos abrindo caminho, volte outro dia!", "Guerreiro Odo: Lá embaixo, os cristais cantam. Não é uma canção boa."],
	"w0": ["Guerreira Runa: Viu a lince? Ela escolheu nos guardar. Ninguém manda nela.", "Guerreira Runa: Os olhos dela brilham em verde quando sente perigo. Fique perto."],
	"w1": ["Guerreira Sigra: Dali se vê o Reino. Eu olho toda noite antes de dormir.", "Guerreira Sigra: Aquela luz no alto? É o Sol de Âmbar. O nosso sol."],
	"w2": ["Guerreira Yrsa: O fogo está bom. Sente um pouco, você parece cansado.", "Guerreira Yrsa: Meu irmão está no Reino. Quando a escada abrir, levo você para conhecer."]}

var g: Node                                    # a Gruta
var it: Interior
var mon: Monsters
var t := 0.0
var cam := Vector2.ZERO
var C := Vector2.ZERO
var ligado := false
var _D: Dictionary
var _V: Dictionary
var _tx := {}
var _nos: Array = []                           # tudo o que precisa sair quando o andar sai
var _gente: Array = []
var _lince: Dictionary = {}
var _coelhos: Array = []
var _mari: Array = []
var _luzes: Array = []                         # {p, r, a, cor, tipo}
var _pegadas: Array = []
var _reino: ShaderMaterial
var _mira := Vector2.INF
var _cab_mt: Node2D
var _dentro_ok := false
var _sala_ob: Array = []
var _cura := 0.0
var _aviso := -99.0
const Forja := preload("res://scripts/forja.gd")
const Nuc := preload("res://scripts/nucleos.gd")
var forja = null                                # fornalha, bigorna e altar


func _tex(n: String) -> Texture2D:
	if not _tx.has(n):
		_tx[n] = load(PASTA + n + ".webp")
	return _tx[n]


func _dados() -> void:
	if _D.is_empty():
		_D = JSON.parse_string(FileAccess.get_file_as_string("res://data/acampamento.json"))
		_V = JSON.parse_string(FileAccess.get_file_as_string("res://data/pequebite.json"))


# ---------------------------------------------------------------- monta e desmonta (com o andar)
func monta() -> void:
	_dados()
	it = g.it
	mon = it.main.monsters
	ligado = true
	C = g.o() + Vector2(g.d.campo[0], g.d.campo[1])
	_mirante()
	_peca("cabana", C + CABANA, false, 0, 0, it.ysort, _nos)
	g.trava(C + CABANA + Vector2(-122, -52), 92.0, 60.0)
	g.trava(C + CABANA + Vector2(122, -52), 92.0, 60.0)
	g.trava(C + CABANA + Vector2(0, -92), 170.0, 62.0)
	_luzes.append({"p": C + CABANA + Vector2(0, -350), "r": 105.0, "a": 0.55, "f": 0.0, "tipo": "ambar"})
	for x in [-111.0, 111.0]:
		_luzes.append({"p": C + CABANA + Vector2(x, -122), "r": 46.0, "a": 0.60, "f": x, "tipo": "janela"})
	_luzes.append({"p": C + CABANA + Vector2(8, -52), "r": 74.0, "a": 0.50, "f": 3.0, "tipo": "janela"})
	_fumaca(C + CABANA + Vector2(118, -322))
	for q in PECAS:
		if _D.pecas.has(q[0]):
			_peca(q[0], C + Vector2(q[1], q[2]), q[3] == 1, q[4], q[5], it.ysort, _nos)
			_luz_da_peca(q[0], C + Vector2(q[1], q[2]))
	forja = Forja.new(self)
	forja.monta()
	var te := Sprite2D.new()                                       # terra batida por cima das pedras do chão
	te.texture = _tex("terra")
	te.scale = Vector2(1.7, 1.7)
	te.position = C + Vector2(0, 30)
	te.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	te.z_index = -14
	(it._salas["gruta4"][0] as Node2D).add_child(te)
	_nos.append(te)
	_fogo(C + Vector2(0, 58), 1.0, _nos, it.ysort)
	var e: Vector2 = g.o() + Vector2(g.d.desce[0], g.d.desce[1])
	var i := 0
	for q in [["guerreiro", "g0", Vector2(-960, 120), true], ["guerreiro", "g1", Vector2(960, 60), true], ["guerreiro", "g2", e - C + Vector2(-150, -70), false], ["guerreira", "w0", Vector2(330, 470), true], ["guerreira", "w1", _mira - C + Vector2(150, 150), true], ["guerreira", "w2", Vector2(-95, 25), false], ["ancia", "ancia", CABANA + Vector2(118, 62), false]]:
		_gente.append(_boneco(q[0], q[1], C + q[2], q[3], i))
		_gente.back()["volta"] = q[1] in ["g0", "g1", "w0"]                # a Sigra luta, mas não larga o mirante
		i += 1
	_lince = _boneco("lince", "lince", C + Vector2(-700, 690), true, 9)
	_lince["olhos"] = []
	for k in 4:                                    # dois olhos: o clarão e o miolo; vão no corpo dela, para ninguém brilhar através de um monstro
		var o := Sprite2D.new()
		o.texture = it.torre._floco
		o.scale = (Vector2(13, 10) if k < 2 else Vector2(4.5, 3.6)) / 16.0
		Torre._soma(o)
		_lince.no.add_child(o)
		_lince.olhos.append(o)
	for k in 6:
		var no := _solto("coelho", 24.0)
		var p := _lugar_livre()
		_coelhos.append({"no": no, "s": no.get_child(1), "p": p, "de": p, "ate": p, "k": -1.0, "v": randi() % 5, "esp": randf() < 0.5, "esp_t": randf() * 3.0})
	for k in 9:
		var no := _solto("mariposa", 16.0)
		var ls: Array = _luzes.filter(func(l): return l.tipo == "ambar")
		var c: Vector2 = ls[(k * 3 + 1) % ls.size()].p + Vector2(0, 40)
		_mari.append({"no": no, "s": no.get_child(1), "c": c, "f": randf() * TAU, "r": randf_range(46, 120), "w": randf_range(0.5, 0.9) * (1 if k % 2 == 0 else -1), "z": randf_range(60, 130)})


func desmonta() -> void:
	if forja:
		forja.desmonta()
		forja = null
	ligado = false
	for n in _nos:
		if is_instance_valid(n):
			n.queue_free()
	_nos.clear()
	_gente.clear()
	_coelhos.clear()
	_mari.clear()
	_luzes.clear()
	_pegadas.clear()
	_lince = {}
	_reino = null
	_mira = Vector2.INF
	cam = Vector2.ZERO
	_tx.clear()


func dentro_do_campo(p: Vector2, folga := 0.0) -> bool:
	return ligado and ((p - C) / Vector2(RX + folga, RY + folga * 0.7)).length_squared() < 1.0


func _peca(n: String, p: Vector2, esp: bool, rx: float, ry: float, pai: Node, lista: Array) -> Node2D:
	var r: Array = _D.pecas[n]
	var e: float = r[5]
	var tam := Vector2(r[3], r[4]) * e
	var no := Node2D.new()
	no.position = p
	var chao: bool = n == "tapete"
	if not chao:
		for k in 3:                              # sombra larga, a de contato e um fio bem escuro no pé
			var so := Sprite2D.new()
			so.texture = it.torre._floco
			so.modulate = Color8(10, 7, 14, [95, 190, 235][k])
			so.scale = Vector2(tam.x * [0.68, 0.56, 0.44][k], maxf(14.0, ry) * [2.3, 1.35, 0.7][k]) / 16.0
			so.position = Vector2([8, 2, 0][k], [2, -1, 0][k])
			so.z_index = -11
			no.add_child(so)
	var s := Sprite2D.new()
	s.texture = _tex(r[0])
	s.region_enabled = true
	s.region_rect = Rect2(r[1], r[2], r[3], r[4])
	s.centered = false
	s.scale = Vector2(e, e)
	s.flip_h = esp
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position = Vector2(-tam.x * 0.5, -tam.y * 0.5 if chao else -tam.y + maxf(4.0, ry * 0.55))
	if chao:
		no.z_index = -11
	no.add_child(s)
	pai.add_child(no)
	lista.append(no)
	if rx > 0.0 and pai == it.ysort and lista == _nos:
		g.trava(p + Vector2(0, -ry * 0.35), rx, ry)
	return no


func _luz_da_peca(n: String, p: Vector2) -> void:
	match n:
		"fogueira": _luzes.append({"p": p + Vector2(0, -16), "r": 200.0, "a": 0.34, "f": 1.0, "tipo": "fogo"})
		"cristal": _luzes.append({"p": p + Vector2(0, -96), "r": 88.0, "a": 0.50, "f": p.x, "tipo": "ambar"})
		"poste": _luzes.append({"p": p + Vector2(8, -96), "r": 96.0, "a": 0.55, "f": p.x, "tipo": "ambar"})


# fogo em camadas: labareda, miolo e fagulhas (nada parado)
func _fogo(p: Vector2, e: float, lista: Array, pai: Node) -> void:
	var no := Node2D.new()
	no.position = p + Vector2(0, 14)
	pai.add_child(no)
	lista.append(no)
	var claro := Color(1.0, 0.80, 0.36, 0.55)
	var quente := Color(1.0, 0.42, 0.10, 0.46)
	for k in 3:
		var f := CPUParticles2D.new()
		f.texture = it.torre._floco
		f.amount = [26, 16, 14][k]
		f.lifetime = [0.75, 0.50, 1.9][k]
		f.preprocess = 2.0
		f.position = Vector2(0, -20)
		f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		f.emission_rect_extents = [Vector2(20, 5), Vector2(11, 3), Vector2(18, 6)][k] * e
		f.direction = Vector2(0, -1)
		f.spread = [14.0, 9.0, 26.0][k]
		f.gravity = [Vector2(0, -95), Vector2(0, -70), Vector2(4, -26)][k] * e
		f.initial_velocity_min = [26.0, 18.0, 26.0][k] * e
		f.initial_velocity_max = [54.0, 34.0, 62.0][k] * e
		f.scale_amount_min = [0.9, 0.55, 0.06][k] * e
		f.scale_amount_max = [1.55, 0.95, 0.13][k] * e
		var cu := Curve.new()
		cu.add_point(Vector2(0, 0.75))
		cu.add_point(Vector2(0.25, 1.0))
		cu.add_point(Vector2(1, 0.05 if k < 2 else 0.6))
		f.scale_amount_curve = cu
		f.color_ramp = Torre._rampa([Color(quente if k == 0 else claro, 0.0), quente if k == 0 else claro, Color(1.0, 0.30, 0.06, 0.35 if k < 2 else 0.9), Color(0.8, 0.12, 0.02, 0.0)])
		Torre._soma(f)
		no.add_child(f)


func _fumaca(p: Vector2) -> void:
	var f := CPUParticles2D.new()
	f.texture = it.torre._floco
	f.amount = 14
	f.lifetime = 4.2
	f.preprocess = 4.2
	f.position = p
	f.direction = Vector2(0.25, -1)
	f.spread = 9.0
	f.gravity = Vector2(5, -5)
	f.initial_velocity_min = 13.0
	f.initial_velocity_max = 23.0
	f.scale_amount_min = 0.9
	f.scale_amount_max = 1.7
	var cu := Curve.new()
	cu.add_point(Vector2(0, 0.35))
	cu.add_point(Vector2(1, 1.7))
	cu.max_value = 2.0
	f.scale_amount_curve = cu
	var c := Color(0.62, 0.60, 0.64, 0.0)
	f.color_ramp = Torre._rampa([c, Color(c, 0.24), Color(c, 0.13), c])
	f.z_index = 6
	it.ysort.add_child(f)
	_nos.append(f)


# ---------------------------------------------------------------- mirante
func _mirante() -> void:
	var p: Vector2 = g.o() + Vector2(g.d.mirante[0], g.d.mirante[1])
	_mira = p
	var pai := it._salas["gruta4"][0] as Node2D
	var no := Node2D.new()
	no.position = p + Vector2(0, 32)
	pai.add_child(no)
	_nos.append(no)
	for k in 2:                                   # a mureta pesa no chão: sombra larga e o fio escuro do pé
		var so := Sprite2D.new()
		so.texture = it.torre._floco
		so.modulate = Color8(9, 6, 12, [170, 240][k])
		so.scale = Vector2([560, 500][k], [30, 11][k]) / 16.0
		so.position = Vector2(0, [6, 1][k])
		so.z_index = -11
		no.add_child(so)
	var br := ColorRect.new()                     # atrás de tudo: breu, para o chão não aparecer acima da rocha
	br.color = Color8(2, 2, 4)                   # o mesmo breu dos cantos
	br.position = Vector2(-920, -900)
	br.size = Vector2(1840, 850)
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br.z_index = -11
	no.add_child(br)
	var r: Array = _D.pecas.reino
	var s := Sprite2D.new()                       # a paisagem, atrás da fenda
	s.texture = _tex("reino")
	s.scale = Vector2(r[5], r[5])
	s.position = Vector2(0, -58.0 - r[4] * r[5] * 0.5)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.z_index = -11
	_reino = ShaderMaterial.new()
	_reino.shader = load("res://scripts/reino_longe.gdshader")
	_reino.set_shader_parameter("brilha", load(PASTA + "reino_luz.webp"))
	_reino.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	s.material = _reino
	no.add_child(s)
	r = _D.pecas.fenda
	var f := Sprite2D.new()
	f.texture = _tex("fenda")
	f.scale = Vector2(r[5], r[5])
	f.centered = false
	f.position = Vector2(-r[3] * r[5] * 0.5, -606.0)
	f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	f.z_index = -10
	no.add_child(f)
	# os dois cantos: a rocha da caverna passa na frente da arte, com a fileira de pedras da borda subindo (tools/cantos_mirante.py)
	var cs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/mirante_cantos.json"))
	for k in cs:
		var ca := Sprite2D.new()
		ca.texture = load(PASTA + "canto_%s.webp" % k)
		ca.centered = false
		ca.position = Vector2(cs[k][0], cs[k][1]) + g.o() - no.position
		ca.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ca.z_index = -9
		no.add_child(ca)
	for x in [-1.0, 1.0]:
		_luzes.append({"p": p + Vector2(x * 184.0 - 1.0, -22), "r": 60.0, "a": 0.55, "f": x * 2.0, "tipo": "ambar"})
	_luzes.append({"p": p + Vector2(0, -150), "r": 430.0, "a": 0.13, "f": 0.0, "tipo": "ambar"})
	_luzes.append({"p": p + Vector2(0, 90), "r": 380.0, "a": 0.16, "f": 5.0, "tipo": "ambar"})


# ---------------------------------------------------------------- bonecos de 5 vistas
func _solto(n: String, somb: float) -> Node2D:
	var no := Node2D.new()
	var so := Sprite2D.new()
	so.texture = it.torre._floco
	so.modulate = Color8(8, 6, 12, 150)
	so.scale = Vector2(somb, somb * 0.42) / 16.0
	so.z_index = -11
	no.add_child(so)
	var s := Sprite2D.new()
	s.texture = _tex(n)
	s.region_enabled = true
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	no.add_child(s)
	it.ysort.add_child(no)
	_nos.append(no)
	return no


func _boneco(n: String, quem: String, p: Vector2, luta: bool, i: int) -> Dictionary:
	var no := _solto(n, 60.0 if n == "lince" else 40.0)
	no.position = p
	return {"n": n, "nome": quem, "p": p, "casa": p, "no": no, "so": no.get_child(0), "s": no.get_child(1), "V": _V[n], "luta": luta, "st": "para", "t": randf() * 3.0, "at": 0.0, "v": 0, "esp": false, "dir": Vector2(0, 1), "alvo": null, "fez": 0,
		"passo": 0.0, "an": "parado", "k": 0, "cd": 0.0, "ang": (p - C).angle(), "gi": 1.0 if i % 2 == 0 else -1.0, "rx": 20.0, "ry": 10.0, "pos": p, "falas": FALAS.get(quem, []), "ronda": 1.0, "ant": -1, "i": i}


func _olha(b: Dictionary, d: Vector2) -> void:
	if d.length_squared() < 0.01:
		return
	b.dir = d
	var a := posmod(int(round((PI / 2.0 - Vector2(d.x, d.y * 1.25).angle()) / (PI / 4.0))), 8)      # 0 sul, no sentido contrário ao do relógio: 2 leste, 4 norte, 6 oeste
	b.v = a if a <= 4 else 8 - a
	b.esp = a > 4


func _desenha(b: Dictionary) -> void:
	var l: Array = b.V.anims[b.an][b.v]
	var q: Array = l[clampi(b.k, 0, l.size() - 1)]
	var s: Sprite2D = b.s
	var es := 0.5
	s.region_rect = Rect2(q[0], q[1], q[2], q[3])
	s.flip_h = b.esp
	var ry := 1.0 + (0.008 * sin(t * 2.0 + b.i) if b.an == "parado" else 0.0)
	s.scale = Vector2(es, es * ry)
	s.position = Vector2(-(float(q[4]) + float(q[2])) if b.esp else float(q[4]), float(q[5]) * ry) * es
	b.no.position = b.p


func _anda(b: Dictionary, d: Vector2, vel: float, passada: float, dt: float) -> bool:
	if d.length() < 3.0:
		return false
	var u := d.normalized()
	var ok := false
	for r in [0.0, 0.7, -0.7, 1.4, -1.4]:                             # contorna o que estiver na frente
		var w := u.rotated(r * b.gi)
		var q: Vector2 = b.p + w * vel * dt
		if not g.barra(q.x + w.x * 14.0, q.y + w.y * 8.0):
			b.p = q
			_olha(b, w if r != 0.0 else d)
			ok = true
			break
	b.passo = fposmod(b.passo + vel * dt / passada, 1.0)
	b.an = "anda"
	b.k = int(b.passo * b.V.anims.anda[0].size())
	return ok


func _acha(b: Dictionary, raio: float):
	var melhor = null
	var md := raio
	for m in mon.list:
		if m.dead or m.get("gone", false) or m.has("aliada") or float(m.born) < 1.0 or str(m.get("st", "")) == "pendura":
			continue
		var q := Vector2(m.x, m.y)
		if ((q - C) / Vector2(RX, RY)).length() > 1.75 and q.distance_to(b.casa) > 460.0:              # não se afastam do acampamento nem do posto
			continue
		var x: float = q.distance_to(b.p)
		if x < md:
			md = x
			melhor = m
	return melhor


func _golpe(b: Dictionary, parte: float, forca: float) -> void:
	var m = b.alvo
	if m == null or m.dead or m.get("gone", false):
		return
	var v: Vector2 = Vector2(m.x, m.y) - b.p
	if v.length() > 150.0:
		return
	var u := v.normalized()
	mon.damage(m, maxf(20.0, float(m.hpMax) * parte), u.x, u.y, forca, "luta")


func _guerreiro(b: Dictionary, jin: Vector2, dt: float) -> void:
	b.t -= dt
	b.at += dt
	b.cd -= dt
	if b.st in ["saca", "bate", "guarda"]:
		var ela: bool = b.n == "guerreira"                            # o golpe de lado dela tem o giro inteiro da marreta
		var forte: bool = b.i % 2 == b.fez_n % 2
		var seq: Array = {"saca": [0, 1, 2, 3, 4, 5], "bate": [6, 7, 8, 9, 10, 11, 11, 11, 12, 13] if forte else ([5, 14, 18, 19, 20 if b.v < 4 else 19, 15, 15, 21, 16] if ela else [5, 14, 14, 15, 15, 15, 16, 16]), "guarda": [16, 17, 17, 1, 0]}[b.st]
		var pas: float = {"saca": 0.085, "bate": 0.075, "guarda": 0.11}[b.st]
		var f := int(b.at / pas)
		b.an = "marreta"
		b.k = seq[mini(f, seq.size() - 1)]
		if b.st == "bate":
			if b.fez == 0 and f >= (5 if forte else (4 if ela else 3)):
				b.fez = 1
				_golpe(b, 0.16 if forte else 0.10, 190.0 if forte else 260.0)
				if forte:
					var c: Vector2 = b.p + b.dir.normalized() * Vector2(62, 40)
					_pegada(c, 92.0, 0.75)
					if Vfx.current:
						Vfx.current.spawn("groundSlam", c.x, c.y, 0, {"sc": 0.75, "layer": "ground", "alpha": 0.7})
				if GameAudio.current:
					GameAudio.current.hit(0.35, 0.10 * mon._vol(b.p.x, b.p.y), 420.0 if forte else 700.0, 90.0, 0.7, "lowpass")
		if f >= seq.size():
			b.at = 0.0
			b.fez = 0
			if b.st == "guarda":
				b.st = "para"
				b.t = 0.6
			else:
				b.fez_n += 1
				b.alvo = _acha(b, 330.0)
				b.st = "guarda" if b.alvo == null else ("bate" if b.alvo and Vector2(b.alvo.x, b.alvo.y).distance_to(b.p) < 92.0 else "persegue_m")
				if b.alvo:
					_olha(b, Vector2(b.alvo.x, b.alvo.y) - b.p)
		return
	if b.luta and b.st != "persegue_m" and b.st != "persegue" and b.cd <= 0.0:
		b.cd = 0.3
		b.alvo = _acha(b, 360.0)
		if b.alvo != null:
			b.st = "persegue"
	if b.st in ["persegue", "persegue_m"]:
		var m = b.alvo
		if m == null or m.dead or m.get("gone", false) or Vector2(m.x, m.y).distance_to(b.p) > 520.0:
			b.alvo = _acha(b, 330.0)
			if b.alvo == null:
				b.at = 0.0
				b.st = "guarda" if b.st == "persegue_m" else "para"
			return
		var d: Vector2 = Vector2(m.x, m.y) - b.p
		if d.length() < 88.0:
			_olha(b, d)
			b.at = 0.0
			b.fez = 0
			b.st = "bate" if b.st == "persegue_m" else "saca"
			if b.st == "saca" and GameAudio.current:
				GameAudio.current.tone(520, 1240, 0.35, 0.045 * mon._vol(b.p.x, b.p.y), "sine")
		else:
			_anda(b, d, 118.0, 92.0, dt)
		return
	_vive(b, jin, dt, 44.0, 86.0)


# parado olhando em volta; quem é de ronda dá a volta no acampamento; todos olham para o Jin quando ele chega perto
func _vive(b: Dictionary, jin: Vector2, dt: float, vel: float, passada: float) -> void:
	var d := jin - Vector2(b.p)
	if d.length() < 125.0:
		b.an = "parado"
		b.k = 0
		_olha(b, d)
		b.t = maxf(b.t, 1.0)
		return
	if b.st == "vai":
		if not _anda(b, b.alvo_p - b.p, vel, passada, dt) or b.alvo_p.distance_to(b.p) < 14.0 or b.t < -9.0:
			b.st = "para"
			b.t = randf_range(2.0, 5.0)
		return
	b.an = "parado"
	b.k = 0
	if b.t <= 0.0:
		if b.get("volta", b.luta):                 # próximo ponto da ronda, na beira do acampamento
			b.ang += 0.42 * b.gi
			b["alvo_p"] = C + Vector2(cos(b.ang), sin(b.ang)) * Vector2(RX, RY) * 1.05
			if g.barra(b.alvo_p.x, b.alvo_p.y):
				return
			b.st = "vai"
			b.t = 0.0
		elif randf() < 0.45 and b.nome != "g2":
			b["alvo_p"] = b.casa + Vector2(randf_range(-85, 85), randf_range(-26, 46))
			if not g.barra(b.alvo_p.x, b.alvo_p.y):
				b.st = "vai"
				b.t = 0.0
		else:
			_olha(b, Vector2.from_angle(randf_range(0.15, PI - 0.15)))
			b.t = randf_range(2.5, 6.0)


func _anda_lince(b: Dictionary, dt: float) -> void:
	b.at += dt
	b.cd -= dt
	if b.st == "bote":
		var seq := [0, 1, 2, 2, 3, 4, 5, 6, 6, 7, 8, 9]
		var f := int(b.at / 0.062)
		b.an = "bote"
		b.k = seq[mini(f, 11)]
		if f >= 4 and f <= 7 and b.alvo != null:                    # o corpo vai junto no bote
			var d: Vector2 = Vector2(b.alvo.x, b.alvo.y) - b.p
			if d.length() > 62.0:
				var q: Vector2 = b.p + d.normalized() * 330.0 * dt
				if not g.barra(q.x, q.y):
					b.p = q
		if b.fez == 0 and f >= 6:
			b.fez = 1
			_golpe(b, 0.20, 230.0)
			_pegada(b.p + b.dir.normalized() * Vector2(58, 36), 84.0, 0.8)
			if GameAudio.current:
				GameAudio.current.hit(0.22, 0.09 * mon._vol(b.p.x, b.p.y), 2600.0, 700.0, 0.5, "bandpass")
		if f >= 12:
			b.st = "para"
			b.t = 0.35
			b.fez = 0
			b.alvo = null
		return
	if b.alvo == null and b.cd <= 0.0:
		b.cd = 0.25
		b.alvo = _acha(b, 430.0)
	if b.alvo != null:
		var m = b.alvo
		var d: Vector2 = Vector2(m.x, m.y) - b.p
		if m.dead or m.get("gone", false) or d.length() > 620.0:
			b.alvo = null
		elif d.length() < 118.0:
			_olha(b, d)
			b.st = "bote"
			b.at = 0.0
			b.fez = 0
		else:
			_anda(b, d, 205.0, 128.0, dt)
			_patas(b)
		return
	b.t -= dt
	if b.t > 0.0:
		b.an = "parado"
		b.k = int(t * 5.0) % 6
		return
	b.ang += b.gi * dt * 0.11                                         # a volta em torno do acampamento, por fora
	var p := C + Vector2(cos(b.ang), sin(b.ang)) * Vector2(RX, RY) * 1.16
	if g.barra(p.x, p.y):
		b.ang += b.gi * 0.05
	_anda(b, p - b.p, clampf((p - b.p).length() * 1.4, 60.0, 170.0), 112.0, dt)
	_patas(b)
	if randf() < dt * 0.05:
		b.t = randf_range(1.5, 3.5)


# cada pata que toca o chão acende uma luz de âmbar
func _patas(b: Dictionary) -> void:
	var k := int(b.passo * 4.0)
	if k == b.ant:
		return
	b.ant = k
	var u: Vector2 = b.dir.normalized()
	var n := Vector2(-u.y, u.x)
	var fr: float = [34.0, -30.0, 30.0, -34.0][k]
	_pegada(b.p + Vector2(u.x * fr, u.y * fr * 0.55 - 5.0) + n * Vector2(9, 6) * (1.0 if k in [0, 3] else -1.0), 34.0, 1.15)


func _pegada(p: Vector2, r: float, dura: float) -> void:
	_pegadas.append({"p": p, "r": r, "t0": t, "d": dura})
	if _pegadas.size() > 60:
		_pegadas.pop_front()


# ---------------------------------------------------------------- coelhos e mariposas
func _lugar_livre() -> Vector2:
	for k in 30:
		var p := C + Vector2.from_angle(randf() * TAU) * Vector2(RX, RY) * sqrt(randf()) * 1.25
		if not g.barra(p.x, p.y) and not g.barra(p.x + 24, p.y) and not g.barra(p.x - 24, p.y):
			return p
	return C + Vector2(0, 300)


func _quadro(x: Dictionary, n: String, v: int, k: int, esp: bool, z: float) -> void:
	var q: Array = _D[n][v][k]
	var r: Array = _D.pecas[q[0]]
	var s: Sprite2D = x.s
	s.region_rect = Rect2(r[1], r[2], r[3], r[4])
	s.scale = Vector2(r[5], r[5])
	s.flip_h = esp
	s.position = Vector2(-float(r[3]) * float(r[5]) * 0.5, -float(r[4]) * float(r[5]) + 3.0 - z)


func _anda_bichos(jin: Vector2, dt: float) -> void:
	for x in _coelhos:
		if x.k >= 0.0:                             # um pulo inteiro: 12 quadros
			x.k += dt / 0.52
			if x.k >= 1.0:
				x.k = -1.0
				x.p = x.ate
				x.esp_t = randf_range(0.3, 3.6) if jin.distance_to(x.p) > 130.0 else 0.0
			else:
				x.p = x.de.lerp(x.ate, smoothstep(0.18, 0.80, x.k))
		else:
			x.esp_t -= dt
			var foge: bool = jin.distance_to(x.p) < 105.0
			if x.esp_t <= 0.0 or foge:
				var u: Vector2 = (x.p - jin).normalized().rotated(randf_range(-0.6, 0.6)) if foge else Vector2.from_angle(randf() * TAU)
				var q: Vector2 = x.p + u * Vector2(1, 0.72) * (92.0 if foge else randf_range(40, 70))
				if g.barra(q.x, q.y) or g.barra(q.x + u.x * 16.0, q.y + u.y * 10.0):
					x.esp_t = 0.0 if foge else 0.2
				else:
					x.de = x.p
					x.ate = q
					x.k = 0.0
					var a := posmod(int(round((PI / 2.0 - u.angle()) / (PI / 4.0))), 8)
					x.v = a if a <= 4 else 8 - a
					x.esp = a > 4
		var k := clampi(int(maxf(0.0, x.k) * 12.0), 0, 11)
		_quadro(x, "coelho", x.v, k, x.esp, float(_D.coelho[x.v][k][1]))
		x.no.position = x.p
	for x in _mari:
		var a: float = x.f + t * x.w
		var p: Vector2 = x.c + Vector2(cos(a), sin(a * 1.3) * 0.5) * x.r
		var d: Vector2 = p - x.get("p", p)
		x["p"] = p
		var v := posmod(int(round((PI / 2.0 - d.angle()) / (PI / 4.0))), 8) if d.length() > 0.01 else 0
		_quadro(x, "mariposa", v if v <= 4 else 8 - v, int(t * 16.0 + x.f * 3.0) % 10, v > 4, x.z + 7.0 * sin(t * 2.2 + x.f))
		x.no.position = p + Vector2(0, 60)


# ---------------------------------------------------------------- quadro
func update(view: Rect2, q: Vector2, livre: bool, dt: float) -> void:
	t += dt
	var jin := it.player.global_position
	for b in _gente:
		if not b.has("fez_n"):
			b["fez_n"] = b.i
		if b.n == "guerreiro" or b.n == "guerreira":
			_guerreiro(b, jin, dt)
		else:
			b.t -= dt
			_vive(b, jin, dt, 34.0 if b.n == "ancia" else 44.0, 62.0 if b.n == "ancia" else 86.0)
		_desenha(b)
		b.pos = b.p
	if not _lince.is_empty():
		_anda_lince(_lince, dt)
		_desenha(_lince)
		var pu := (1.0 if _lince.alvo != null else 0.72) * (0.88 + 0.12 * sin(t * 3.0))
		var es: Array = {0: [Vector2(-6.6, -44), Vector2(6.3, -44)], 1: [Vector2(22.5, -48), Vector2(32, -48.5)], 2: [Vector2(43, -55)]}.get(_lince.v, [])
		for k in 4:
			var o: Sprite2D = _lince.olhos[k]
			o.visible = k % 2 < es.size()
			if o.visible:
				var e: Vector2 = es[k % 2]
				o.position = Vector2(-e.x if _lince.esp else e.x, e.y + (6.0 if _lince.st == "bote" else 0.0))
				o.modulate = Color(0.25, 1.0, 0.42, 0.75 * pu) if k < 2 else Color(0.75, 1.0, 0.80, 0.95 * pu)
	_anda_bichos(jin, dt)
	if forja:
		forja.anda(dt, jin)
	var v := view.grow(160.0)
	for n in _nos:
		if n is Node2D and n.get_parent() == it.ysort and not n is CPUParticles2D:
			n.visible = v.has_point(n.position) or v.grow(280.0).has_point(n.position)
	# o mirante: a câmera sobe, e a paisagem anda com o Jin
	var m := jin - _mira
	var k := smoothstep(430.0, 150.0, m.y) * smoothstep(1060.0, 800.0, absf(m.x))
	cam = Vector2(0, -208.0 * k) + (forja.camera(jin, dt) if forja else Vector2.ZERO)
	if _reino:
		_reino.set_shader_parameter("t", fmod(t, 3000.0))
		_reino.set_shader_parameter("anda", clampf(m.x / 520.0, -1.0, 1.0) * 0.035)
		_reino.set_shader_parameter("noite", float(it.solar.state.get("nightness", 0.0)) if it.solar else 0.5)
	if not livre:
		return
	var vis: Dictionary = it.torre._vista
	if k > 0.75 and not vis.has("mirante"):
		vis["mirante"] = true
		it.torre._grava()
		it.torre._mostra_nome("Mirante", "O Reino dos Pequebites, lá longe")
	elif dentro_do_campo(jin) and not vis.has("acampamento"):
		vis["acampamento"] = true
		it.torre._grava()
		it.torre._mostra_nome("Acampamento", "Aqui nenhum monstro entra")
	# descanso: vida e mana voltam devagar
	if dentro_do_campo(jin) and it.main.hud_node and it.main.hud_node.vitals:
		var vt = it.main.hud_node.vitals
		for w in ["hp", "mp"]:
			if vt.v[w] > 0.0 and vt.v[w] < vt.mx[w]:
				vt.v[w] = minf(vt.mx[w], vt.v[w] + vt.mx[w] * 0.018 * dt)
	var pt := C + CABANA
	if absf(jin.x - pt.x) < 34.0 and jin.y < pt.y + 26.0 and jin.y > pt.y - 60.0 and it.main.hud_node.stick_vector.y < -0.35:
		it.vai("cabana", it.SALAS["cabana"][0] + SALA + Vector2(0, 560), 0, Color(0.05, 0.03, 0.02), 0.35, 0.5)


# os degraus do 4º para o 5º ainda não têm fim
func sem_andar() -> void:
	if t - _aviso < 6.0:
		return
	_aviso = t
	it.main.hud_node.toast("Guerreiro Odo: Os degraus de baixo desabaram. Estamos abrindo caminho, volte outro dia!")


func perto(p: Vector2):
	var melhor = null
	var md := 1.0
	for b in _gente:
		if b.falas.is_empty() or b.st in ["saca", "bate", "persegue", "persegue_m"]:
			continue
		var d: float = ((b.p - p) / Vector2(82.0, 88.0)).length_squared()
		if d < md:
			md = d
			melhor = b
	if melhor != null and melhor.n == "ancia":
		_pedido(melhor)
	if melhor == null and forja:
		melhor = forja.perto(p)
	return melhor


# a Anciã Neva pede que o Jin acorde a Fornalha e a Bigorna; em troca, o Núcleo do Martelo para a Albi
func _pedido(b: Dictionary) -> void:
	Nuc.le()
	Forja.Obras.le()
	var e := "0"
	if Nuc.neva == 1:
		e = "pronto" if Forja.Obras.derreteu > 0 and Forja.Obras.bateu > 0 else ("1b" if Forja.Obras.derreteu > 0 else "1")
	elif Nuc.neva >= 2:
		e = "2"
	if b.get("pedido", "") == e:
		return
	b.pedido = e
	b.vez = -1
	match e:
		"0": b.falas = ["Anciã Neva: O nosso ferreiro partiu para o Reino, mas o espírito dele ficou. Derreta uma peça na Fornalha e fortaleça outra na Bigorna. Depois volte aqui!"]
		"1", "1b": b.falas = ["Anciã Neva: " + ("Falta fortalecer uma peça na Bigorna." if Forja.Obras.derreteu > 0 else "Comece pela Fornalha: derreta uma peça que não usa mais.")] + FALAS.ancia
		"pronto": b.falas = ["Anciã Neva: Ele gostou de você! Leve o Núcleo do Martelo. É para a sua amiguinha de âmbar."]
		_: b.falas = FALAS.ancia


func _som_f(de: float, ate: float, d: float, v: float) -> void:
	if GameAudio.current:
		GameAudio.current.tone(de, ate, d, v)


func conversou(nome: String) -> void:
	if nome == "ancia":
		if Nuc.neva == 0:
			Nuc.neva = 1
			Nuc.grava()
		elif Nuc.neva == 1 and Forja.Obras.derreteu > 0 and Forja.Obras.bateu > 0:
			Nuc.neva = 2
			for b in _gente:
				if b.n == "ancia":
					Nuc.cai("martelo", mon, b.p + Vector2(0, -10), true)
	if nome != "ancia" or it.main.hud_node.vitals == null:
		return
	var vt = it.main.hud_node.vitals                 # a Anciã cura quem para para ouvir
	vt.v.hp = vt.mx.hp
	vt.v.mp = vt.mx.mp
	if Vfx.current:
		Vfx.current.spawn("spawnPop", it.player.global_position.x, it.player.global_position.y, 30, {"sc": 1.4, "add": true})


# ---------------------------------------------------------------- por dentro da cabana
func _monta_dentro() -> void:
	_dados()
	it = g.it
	_dentro_ok = true
	var raiz := it._salas["cabana"][0] as Node2D
	var o: Vector2 = it.SALAS["cabana"][0]
	var preto := ColorRect.new()
	preto.color = Color8(5, 4, 5)
	preto.position = o - Vector2(1200, 1200)
	preto.size = Vector2(3800, 3400)
	preto.z_index = -21
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(preto)
	var r: Array = _D.pecas.dentro
	var s := Sprite2D.new()
	s.texture = load(PASTA + "dentro.webp")
	s.centered = false
	s.scale = Vector2(r[5], r[5])
	s.position = o + SALA + Vector2(-float(r[3]) * float(r[5]) * 0.5 + 2.0, 0)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.z_index = -20
	raiz.add_child(s)
	var meio := o + SALA + Vector2(0, 500)
	for q in DENTRO:
		var no := _peca(q[0], meio + Vector2(q[1], q[2]), q[3] == 1, q[4], q[5], raiz if q[4] == 0 else it.ysort, it._salas["cabana"][1])
		_sala_ob.append({"n": q[0], "p": no.position, "rx": float(q[4]), "ry": float(q[5])})
	# a mureta da frente e das laterais fica por cima de quem está dentro: o Jin some atrás dela
	r = _D.pecas.dentro_frente
	var fr := Node2D.new()
	fr.position = o + SALA + Vector2(0, 860)
	var fs := Sprite2D.new()
	fs.texture = load(PASTA + "dentro_frente.webp")
	fs.centered = false
	fs.scale = s.scale
	fs.position = s.position + Vector2(0, float(r[2]) * float(r[5])) - fr.position
	fs.texture_filter = s.texture_filter
	fr.add_child(fs)
	it.ysort.add_child(fr)
	it._salas["cabana"][1].append(fr)
	_fogo(o + SALA + Vector2(0, 336), 0.72, it._salas["cabana"][1], raiz)
	_fogo(meio + Vector2(-120, -66), 0.42, it._salas["cabana"][1], it.ysort)


func liga_sala(on: bool) -> void:
	if on and not _dentro_ok:
		_monta_dentro()
		for o in it._salas["cabana"][1]:
			o.visible = true


# o pé das paredes e a beira de pedra da lareira: o risco vermelho do Samuel (1/1, 9h38), [x, y] a partir do alto do meio da sala
const PE_PAREDE := [Vector2(-390, 504), Vector2(-362, 467), Vector2(-333, 442), Vector2(-305, 422), Vector2(-276, 405), Vector2(-248, 390), Vector2(-219, 381), Vector2(-191, 373), Vector2(-163, 366), Vector2(-134, 360), Vector2(-106, 358),
	Vector2(-77, 364), Vector2(-49, 373), Vector2(-20, 377), Vector2(8, 378), Vector2(36, 377), Vector2(65, 373), Vector2(93, 364), Vector2(122, 356), Vector2(150, 356), Vector2(179, 360), Vector2(207, 368), Vector2(236, 373), Vector2(264, 382), Vector2(292, 395), Vector2(321, 414), Vector2(349, 440), Vector2(378, 488)]


func _pe_parede(x: float) -> float:
	for k in PE_PAREDE.size() - 1:
		if x <= PE_PAREDE[k + 1].x:
			return lerpf(PE_PAREDE[k].y, PE_PAREDE[k + 1].y, clampf((x - PE_PAREDE[k].x) / (PE_PAREDE[k + 1].x - PE_PAREDE[k].x), 0.0, 1.0))
	return PE_PAREDE[-1].y


func barra_sala(p: Vector2) -> bool:
	var q: Vector2 = p - it.SALAS["cabana"][0] - SALA - Vector2(0, 520)
	if absf(q.x) < 62.0 and q.y > 120.0:                               # a porta
		return q.y > 330.0
	if q.y < 26.0:                                                     # ao norte, o pé da parede e a lareira
		if absf(q.x) > 350.0 or q.y + 520.0 < maxf(_pe_parede(q.x - 9.0), _pe_parede(q.x + 9.0)) + 6.0:
			return true
	elif ((q - Vector2(0, 26)) / Vector2(350.0, 156.0)).length_squared() > 1.0:          # ao sul, só até a mureta cobrir as pernas
		return true
	for x in _sala_ob:
		if x.rx > 0.0 and ((p - x.p + Vector2(0, x.ry * 0.35)) / Vector2(x.rx + 7.0, x.ry + 3.0)).length_squared() < 1.0:
			return true
	return false


func dentro(p: Vector2, livre: bool, dt: float) -> void:
	t += dt
	var q: Vector2 = p - it.SALAS["cabana"][0] - SALA
	it.player.cam_extra = Vector2(0, 430.0 - q.y) * 0.55
	if livre and q.y > 800.0:
		it.vai("gruta4", it.SALAS["gruta4"][0] + Vector2(_campo()) + CABANA + Vector2(0, 46), 4, Color(0.05, 0.03, 0.02), 0.35, 0.6)


func _campo() -> Vector2:
	var d: Dictionary = g.d if g.s == "gruta4" else JSON.parse_string(FileAccess.get_file_as_string("res://data/gruta_4.json"))
	return Vector2(d.campo[0], d.campo[1])


func luz_sala() -> void:
	var o: Vector2 = it.SALAS["cabana"][0] + SALA
	var rad: Texture2D = it.torre._rad
	var focos: Array = []
	var f := 0.86 + 0.09 * sin(t * 9.0) + 0.05 * sin(t * 14.7 + 1.0)
	it._brilho(rad, o + Vector2(0, 318), 150, 112, Color(1, 1, 1, 0.46 * f))
	it._brilho(rad, o + Vector2(0, 430), 330, 150, Color(1, 1, 1, 0.13 * f))          # fraca: passa por cima do Jin e não pode apagar as cores dele
	focos.append([o + Vector2(0, 380), 420.0, 0.9 * f])
	for j in [Vector2(-237, 228), Vector2(230, 228)]:                # as janelas dão para a caverna: só a claridade do acampamento
		it._brilho(rad, o + j, 74, 78, Color(1, 1, 1, 0.16 + 0.03 * sin(t * 1.3 + j.x)))
	for j in [Vector2(-315, 290), Vector2(122, 224), Vector2(390, 362)]:
		var u := 0.85 + 0.15 * sin(t * 1.2 + j.x)
		it._brilho(rad, o + j, 52, 58, Color(1, 1, 1, 0.55 * u))
		focos.append([o + j, 140.0, 0.6])
	for x in _sala_ob:
		if x.n == "cristal":
			var u := 0.85 + 0.15 * sin(t * 1.4)
			it._brilho(rad, x.p + Vector2(0, -98), 110, 104, Color(1, 1, 1, 0.55 * u))
			it._brilho(rad, x.p, 130, 54, Color(1, 1, 1, 0.32 * u))
			focos.append([x.p + Vector2(0, -60), 230.0, 0.8])
		elif x.n == "caldeirao":                                       # a poção ferve
			var c: Vector2 = x.p + Vector2(0, -48)
			it._brilho(it.torre._floco, c, 40, 17, Color(0.45, 1.0, 0.55, 0.40 + 0.10 * sin(t * 3.0)))
			for k in 7:
				var v := fmod(t * 0.55 + k * 0.143, 1.0)
				it._brilho(it.torre._floco, c + Vector2(sin(k * 2.4) * 17.0 + sin(t * 2.0 + k) * 3.0, -v * 46.0), 4.0 + 3.0 * v, 4.0 + 3.0 * v, Color(0.60, 1.0, 0.65, 0.55 * sin(v * PI)))
			focos.append([c, 120.0, 0.5])
	focos.append([o + Vector2(0, 520), 560.0, 0.62])
	it.catarata._abre_noite(focos)


# ---------------------------------------------------------------- luzes do andar
func luz(focos: Array, v: Rect2) -> void:
	var rad: Texture2D = it.torre._rad
	if forja:
		forja.luz(focos, v)
	for l in _luzes:
		if not v.grow(200.0).has_point(l.p):
			continue
		var f := 1.0
		if l.tipo == "fogo":
			f = 0.84 + 0.10 * sin(t * 9.3) + 0.06 * sin(t * 15.1 + 2.0)
			it._brilho(rad, l.p + Vector2(0, 30), 380.0, 190.0, Color(1, 1, 1, 0.40 * f))
			it._brilho(rad, l.p + Vector2(0, -20), 64.0, 74.0, Color(1, 1, 1, 0.22 * f))
			focos.append([l.p, 640.0, 0.95 * f])
		else:
			f = 0.88 + 0.12 * sin(t * (1.3 if l.tipo == "ambar" else 6.0) + l.f) if l.tipo == "ambar" else 0.92 + 0.06 * sin(t * 7.0 + l.f)
			focos.append([l.p, l.r * 1.9, 0.7 * f])
		it._brilho(rad, l.p, l.r, l.r * 0.94, Color(1, 1, 1, l.a * f))
	for i in range(_pegadas.size() - 1, -1, -1):
		var x: Dictionary = _pegadas[i]
		var u: float = (t - x.t0) / x.d
		if u >= 1.0:
			_pegadas.remove_at(i)
			continue
		var a := sin(minf(1.0, u * 5.0) * PI * 0.5) * (1.0 - u)
		var r: float = x.r * (0.55 + 0.75 * u)
		it._brilho(rad, x.p, r, r * 0.46, Color(1, 1, 1, 0.95 * a))
		it._brilho(rad, x.p, r * 0.45, r * 0.22, Color(1, 1, 1, 0.9 * a))
		focos.append([x.p, r * 2.0, 0.5 * a])
	if not _lince.is_empty():
		var b := _lince
		focos.append([b.p - Vector2(0, 40), 170.0, 0.55])
	for b in _gente:
		focos.append([b.p - Vector2(0, 50), 150.0, 0.5])
		if b.n == "ancia" and b.v != 3:
			var c: Vector2 = b.p + Vector2([33.0, 34.0, 35.0, 30.0, -34.0][b.v] * (-1.0 if b.esp else 1.0), -78)
			it._brilho(rad, c, 40, 40, Color(1, 1, 1, 0.55 + 0.12 * sin(t * 1.7)))
		elif b.an == "marreta" and b.k in [1, 2, 3, 4, 17]:           # a marreta se formando na mão
			it._brilho(rad, b.p + Vector2(0, -62), 105, 92, Color(1, 1, 1, 0.60))
	for x in _mari:
		it._brilho(rad, x.no.position + Vector2(0, -x.z - 14.0), 30, 26, Color(1, 1, 1, 0.30 + 0.10 * sin(t * 3.0 + x.f)))
	for x in _coelhos:
		it._brilho(rad, x.p + Vector2(0, -16), 38, 32, Color(1, 1, 1, 0.24))
