class_name Interior
extends Node
# Interior da Torre Ancestral: o salão (livros, mapas, instrumentos e criaturas) e o laboratório na cúpula de vidro.
# As salas ficam longe do pico no mesmo espaço; a Torre continua "ativa". Medidas em px da arte do Gemini:
# salão 1344x756 (EH px do mundo por px) e laboratório 2576x1449 (EL). Peças: tools/arte_interior.py.

const SALAO := Vector2(60000, 0)
const LAB := Vector2(64000, 0)
const JARDIM := Vector2(68000, 0)             # atrás da porta branca: jardim.gd
const COLINA := Vector2(72000, 0)
const CATARATA := Vector2(76000, 0)           # Catarata de Cristal e a caverna atrás da queda: catarata.gd
const CAVERNA := Vector2(82000, 0)
const REINO := Vector2(90112, 0)              # Reino Nobre a pé: cidade.gd
const LOJA := Vector2(108000, 0)              # dentro dos prédios do reino: loja.gd
const GRUTA1 := Vector2(120320, 0)            # cavernas do Bosque de Âmbar, 1º andar: gruta.gd
const GRUTA2 := Vector2(133120, 0)            # 2º andar: Lagoas Escondidas
const GRUTA3 := Vector2(145920, 0)            # 3º andar: Bosque de Cogumelos
const GRUTA4 := Vector2(158720, 0)            # 4º andar: Salão das Colunas, com o acampamento dos Pequebites
const GRUTA5 := Vector2(171520, 0)            # 5º andar: Salões de Cristal
const CABANA := Vector2(168000, 0)            # dentro da cabana da Anciã: acampamento.gd
const GrutaS := preload("res://scripts/gruta.gd")
const EH := 1.15
const EQ := 0.88
const EK := 0.72
const EJ := 1.25
const EC := 0.62
const EL := 0.60
const EV := 0.62                              # lustre: px do mundo por px da peça
const APICE := 22.0                          # altura do encontro dos arcos da cúpula, por dentro (mundo)
const TAM_S := Vector2(1344, 756)
const TAM_L := Vector2(2576, 1449)
const TAM_J := Vector2(1344, 756)
const TAM_C := Vector2(2576, 1449)
const SALAS := {"salao": [SALAO, EH, TAM_S], "lab": [LAB, EL, TAM_L], "jardim": [JARDIM, EJ, TAM_J], "colina": [COLINA, EC, TAM_C], "catarata": [CATARATA, EQ, TAM_C], "caverna": [CAVERNA, EK, TAM_C], "reino": [REINO, 1.0, Vector2(16000, 12800)], "loja": [LOJA, 1.0, Vector2(1800, 1100)], "gruta1": [GRUTA1, 1.0, Vector2(10240, 7680)], "gruta2": [GRUTA2, 1.0, Vector2(10240, 7680)], "gruta3": [GRUTA3, 1.0, Vector2(10240, 7680)], "gruta4": [GRUTA4, 1.0, Vector2(7168, 6144)], "gruta5": [GRUTA5, 1.0, Vector2(10240, 7680)], "cabana": [CABANA, 1.0, Vector2(1400, 1000)]}
const ENTRADA := Vector2(672, 668)
const TOPO := Vector2(940, 142)              # onde o Jin reaparece quando desce do laboratório
const ALCAPAO := [Vector2(1672, 1082), Vector2(1872, 1000), Vector2(2095, 1130), Vector2(1893, 1215)]      # esquerda, cima, direita, baixo: entra pelo lado do meio da sala
const VOLTA_LAB := Vector2(1690, 985)
const ESCADA := [Vector2(1160, 440), Vector2(1158, 405), Vector2(926, 104)]
# peça: [textura, base na arte, px do mundo por px da peça, raio x e y da colisão (mundo), espelhada, fala]
const DO_SALAO := [
	["mesa_mapas", Vector2(292, 545), 0.62, 70.0, 34.0, false, "Um mapa de Gaia: o Reino Nobre, Uz, o Bosque de Âmbar e a grande muralha."],
	["globo", Vector2(214, 428), 0.50, 34.0, 16.0, false, "O mundo de Gaia inteiro, do mar do oeste até a grande muralha."],
	["pergaminhos", Vector2(402, 352), 0.32, 28.0, 13.0, false, "Pergaminhos enrolados. Júpiter teve dois mil anos para escrever tudo isso."],
	["livros", Vector2(985, 620), 0.30, 34.0, 13.0, false, "Livros e mais livros. Alguns parecem mais velhos que o próprio reino."],
	["redoma", Vector2(812, 322), 0.40, 33.0, 15.0, false, "Uma criaturinha de musgo olha para o Jin de dentro da redoma, curiosa."],
	["coruja", Vector2(545, 338), 0.52, 24.0, 12.0, false, ""],
	["telescopio", Vector2(1105, 555), 0.56, 42.0, 20.0, false, "Um telescópio de latão, apontado para as estrelas."],
	["estante_cheia", Vector2(916, 402), 0.42, 56.0, 13.0, false, "Uma estante cheia. Magia, ervas, bestas e a história de Gaia."],
	["estante_vazia", Vector2(1032, 450), 0.42, 56.0, 13.0, false, "Uma estante vazia. Há espaço para os livros que Jin encontrar pelo caminho."],
	["livros", Vector2(322, 640), 0.30, 34.0, 13.0, true, "Um deles está aberto na história do Lobo de Âmbar Ancestral."],
]
const DO_LAB := [
	["lab_armario", Vector2(1288, 560), 0.64, 82.0, 26.0, false, "Frascos com insetos, sementes e coisas que Jin prefere não tocar."],
	["baixa_cheia", Vector2(1010, 545), 0.42, 56.0, 13.0, false, "As anotações de Júpiter, em ordem que só ele entende."],
	["baixa_vazia", Vector2(1566, 545), 0.42, 56.0, 13.0, false, "Uma estante baixa, vazia e sem uma única poeira."],
	["lab_bancada_pocoes", Vector2(660, 690), 0.66, 98.0, 34.0, false, "Poções de todas as cores. Uma delas borbulha sozinha."],
	["lab_bancada_ervas", Vector2(1905, 660), 0.66, 98.0, 34.0, false, "Balança, pilão e ervas do Bosque de Âmbar, ainda perfumadas."],
	["lab_caldeirao", Vector2(420, 930), 0.52, 44.0, 20.0, false, "O caldeirão borbulha, mesmo sem fogo embaixo."],
	["lab_cristal", Vector2(2170, 890), 0.52, 34.0, 17.0, false, "Dentro do cristal, luzes se movem como nuvens."],
	["lab_mesa", Vector2(1288.5, 866), 0.56, 72.0, 32.0, false, "O livro de magia ancestral, com que Jin conjurou Ignis pela primeira vez."],
]
const VELAS := [Vector2(15, 164), Vector2(46, 140), Vector2(115, 134), Vector2(183, 140), Vector2(215, 163), Vector2(54, 187), Vector2(115, 197), Vector2(175, 187)]
const LUSTRES := [Vector2(452, 372), Vector2(1008, 330)]          # meio do aro, na arte
const JANELAS := [Vector2(287, 138), Vector2(487, 92), Vector2(857, 92)]

var torre: Torre
var main: Node
var player: Node2D
var ysort: Node2D
var solar: Solar
var sala := ""                               # "", "salao", "lab", "jardim", "colina", "catarata" ou "caverna"
var jardim: Jardim
var catarata: Catarata
var cidade: Cidade
var loja: Loja
var gruta: Node
var arte: Dictionary
var t := 0.0
var _salas := {}                             # nome: [Node2D do chão, nós na ordem do Jin]
var _pecas := {"salao": [], "lab": [], "jardim": [], "colina": [], "catarata": [], "caverna": [], "reino": [], "loja": [], "gruta1": [], "gruta2": [], "gruta3": [], "gruta4": [], "gruta5": [], "cabana": []}       # {no, spr, pos, rx, ry, fala, nome, e}
var _luz: Node2D                             # por cima da escuridão
var _preto: ColorRect
var _passa := {}                             # {t, fase, sala, pos, dir}
var _forca := 0.0
var _ult_fala := {}
var _estante: Sprite2D
var _porta: Sprite2D
var _k_est := 0.0
var _abre := false
var _aviso := -99.0
var _tempo_nicho := 0.0
var _k_pb := 0.0                             # porta branca abrindo
# coruja
var _cor := {}
var _musgo: Node2D
var _lustres: Array = []
var _lustre_lab: Node2D
var _noite_fora: ColorRect
var _nuvem: Sprite2D
var _olha_baixo := 0.0
var _livro: Node2D
var _voam: Array = []                        # livros que passeiam pelo salão
var _tex_livro: Texture2D


var _t_corrente: Texture2D
var _d_corrente: Dictionary
var montado := false


func _ready() -> void:
	_t_corrente = _tex("corrente")
	_d_corrente = JSON.parse_string(FileAccess.get_file_as_string("res://data/corrente.json"))
	arte = JSON.parse_string(FileAccess.get_file_as_string("res://data/interior_arte.json"))
	var aj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/jardim_arte.json"))
	for n in SALAS:
		var r := Node2D.new()
		r.name = n
		r.visible = false
		add_child(r)
		_salas[n] = [r, []]
	_monta_salao()
	await main._respira()
	_monta_lab()
	await main._respira()
	jardim = Jardim.new()
	jardim.name = "Jardim"
	jardim.it = self
	jardim.arte = aj
	add_child(jardim)
	jardim.monta()
	await main._respira()
	catarata = Catarata.new()
	catarata.name = "Catarata"
	catarata.it = self
	add_child(catarata)
	await catarata.monta()
	cidade = Cidade.new()
	cidade.name = "Cidade"
	cidade.it = self
	add_child(cidade)
	cidade.monta()
	loja = Loja.new()
	loja.name = "Loja"
	loja.it = self
	add_child(loja)
	loja.monta()
	gruta = GrutaS.new()
	gruta.name = "Gruta"
	gruta.it = self
	add_child(gruta)
	await main._respira()
	_luz = Node2D.new()
	Torre._soma(_luz)
	_luz.visible = false
	_luz.draw.connect(_desenha_luz)
	main._glow_layer.add_child(_luz)
	_preto = ColorRect.new()
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preto.color = Color(0.03, 0.025, 0.02, 0)
	torre._tela.add_child(_preto)
	torre._tela.move_child(_preto, 0)
	_abre = torre._vista.get("estante", false)
	_k_est = 1.0 if _abre else 0.0
	montado = true
	for n in _salas:
		if n != sala:
			_dorme_sala(n)


# 1.2.5: as artes grandes das salas da Torre e da Catarata (~175 MB na placa de vídeo) só ficam na memória
# enquanto o Jin está na sala; nas outras, o Sprite2D guarda o caminho e larga a imagem. Voltam ao entrar (na transição).
const DORME_EM := ["res://assets/catarata/", "res://assets/torre/interior/"]
var _dormindo := {}          # sala -> [[Sprite2D, caminho], ...]


func _raizes(n: String) -> Array:
	var l: Array = [_salas[n][0]]
	for o in _salas[n][1]:
		if o is Node:
			l.append(o)
	return l


func _dorme_sala(n: String) -> void:
	if _dormindo.has(n) or n == "reino" or n == "loja" or n == "cabana" or GrutaS.e_gruta(n):
		return
	var l := []
	for r in _raizes(n):
		var todos: Array = r.find_children("*", "Sprite2D", true, false)
		if r is Sprite2D:
			todos.append(r)
		for sp in todos:
			var t: Texture2D = sp.texture
			if t == null or t.get_width() * t.get_height() < 1000000:
				continue
			var c := t.resource_path
			if DORME_EM.any(func(x): return c.begins_with(x)):
				l.append([sp, c])
				sp.texture = null
	_dormindo[n] = l


func _acorda_sala(n: String) -> void:
	if not _dormindo.has(n):
		return
	for x in _dormindo[n]:
		if is_instance_valid(x[0]):
			x[0].texture = load(x[1])
	_dormindo.erase(n)


static func area(s: String) -> Rect2:
	return Rect2(SALAS[s][0], SALAS[s][2] * SALAS[s][1])


static func sala_em(p: Vector2) -> String:
	for s in SALAS:
		if area(s).grow(20.0).has_point(p):
			return s
	return ""


static func mundo(s: String, p: Vector2) -> Vector2:
	return SALAS[s][0] + p * SALAS[s][1]


static func na_arte(s: String, p: Vector2) -> Vector2:
	return (p - SALAS[s][0]) / SALAS[s][1]


func _tex(n: String) -> Texture2D:
	return load("res://assets/torre/interior/%s.png" % n)


func _spr(n: String, pai: Node, pos: Vector2, e: float, z := 0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(n)
	s.centered = false
	s.position = pos
	s.scale = Vector2(e, e)
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pai.add_child(s)
	return s


func _camada(pai: Node, f: Callable, z := 0) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	n.draw.connect(f)
	pai.add_child(n)
	return n


func _peca(s: String, d: Array) -> Dictionary:
	var nome: String = d[0]
	var e: float = d[2]
	var pos := mundo(s, d[1])
	var n := Node2D.new()
	n.position = pos
	n.visible = false
	ysort.add_child(n)
	_salas[s][1].append(n)
	var som := Sprite2D.new()                 # sombra macia no chão
	som.texture = NightLights._radial(64, [[0.0, Color(0.05, 0.03, 0.02, 0.62)], [0.6, Color(0.05, 0.03, 0.02, 0.34)], [1.0, Color(0.05, 0.03, 0.02, 0)]])
	som.position = pos + Vector2(4, 2)
	som.scale = Vector2(float(d[3]) * 2.7, float(d[4]) * 3.0) / 64.0
	som.z_index = -11
	_salas[s][0].add_child(som)
	var p := {"no": n, "pos": pos, "rx": float(d[3]), "ry": float(d[4]), "fala": d[6], "nome": nome, "e": e}
	if nome != "coruja":
		var i: Dictionary = arte[nome]
		var sp := _spr(nome, n, Vector2(-float(i.w) * e / 2.0, -float(i.h) * e + float(d[4]) * 0.72), e)
		sp.flip_h = d[5]
		p["spr"] = sp
	_pecas[s].append(p)
	return p


# ---------------------------------------------------------------- salão
func _monta_salao() -> void:
	var r: Node2D = _salas.salao[0]
	var fundo := ColorRect.new()              # em volta da sala, o escuro da pedra
	fundo.color = Color8(28, 24, 20)
	fundo.position = SALAO - Vector2(1500, 1500)
	fundo.size = TAM_S * EH + Vector2(3000, 3000)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.z_index = -19
	r.add_child(fundo)
	_spr("salao", r, SALAO, EH * TAM_S.x / float(arte.salao.w), -18)
	# nicho: a porta branca atrás da estante
	var ch := mundo("salao", Vector2(672.5, 262))
	_porta = Sprite2D.new()
	_porta.texture = load("res://assets/torre/porta_branca.png")
	_porta.region_enabled = true
	_porta.region_rect = Rect2(0, 0, 88, 175)
	_porta.centered = false
	_porta.scale = Vector2(0.96, 0.99)
	_porta.position = ch - Vector2(44 * 0.96, 175 * 0.99 - 1)
	_porta.z_index = -17
	r.add_child(_porta)
	var ie: Dictionary = arte.estante_porta
	var ex := 87.0 / float(ie.w)
	_estante = _spr("estante_porta", r, Vector2(ch.x - 43.5, ch.y - 178.0), ex, -16)
	_estante.scale.y = 180.0 / float(ie.h)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/nicho.gdshader")
	_estante.material = m
	for d in DO_SALAO:
		var p := _peca("salao", d)
		if d[0] == "coruja":
			_monta_coruja(p)
		elif d[0] == "redoma":
			_musgo = _camada(p.no, _desenha_musgo.bind(p))
	for q in LUSTRES:                         # pendem do teto, por cima de tudo
		_lustres.append(_lustre(r, mundo("salao", q), 190.0, false))
	_tex_livro = _tex("livro_voador")
	for i in 3:
		var n := Node2D.new()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		n.z_index = 30
		n.draw.connect(_desenha_voador.bind(i))
		r.add_child(n)
		_voam.append({"no": n, "t": -4.0 - 9.0 * i, "i": i, "a": 0.0})
	_poeira(r, mundo("salao", Vector2(672, 330)), Vector2(520, 170), Color(1, 0.86, 0.58), 34)


# o lustre pende de um ponto (gancho): alto = distância do gancho ao meio do aro. A corrente usa os mesmos elos do lustre
func _lustre(r: Node, meio: Vector2, alto: float, gancho: bool) -> Node2D:
	var n := Node2D.new()
	n.position = meio + Vector2(0, -alto)
	n.z_index = 40
	n.set_meta("alto", alto)
	r.add_child(n)
	var co := _camada(n, func(): pass)
	co.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	co.draw.connect(_corrente.bind(co, alto, gancho))
	_spr("lustre_corpo", n, Vector2(-115, -178) * EV + Vector2(0, alto), EV)
	return n


func _balanca(l: Node2D, i: int, p: Vector2, dt: float) -> void:
	l.rotation = 0.010 * sin(t * 0.8 + i * 1.9)
	var meio := l.position + Vector2(0, float(l.get_meta("alto")))
	var tapa := absf(p.x - meio.x) < 85.0 and p.y > meio.y - 40.0 and p.y < meio.y + 130.0
	l.modulate.a = lerpf(l.modulate.a, 0.45 if tapa else 1.0, 1.0 - exp(-dt * 6.0))


# elo por elo, do lustre para cima. No salão some no escuro do teto; na cúpula termina no gancho de bronze, por dentro do vidro
func _corrente(n: Node2D, alto: float, gancho: bool) -> void:
	var d := _d_corrente
	var tx := _t_corrente
	var p: float = d.passo
	var x := (float(d.x) - 115.0) * EV
	var y := alto + (float(d.corte) - 178.0) * EV
	var fim := 5.0 if gancho else -200.0
	while y > fim:
		var h := minf(p * EV, y - fim)
		var cor := Color(1, 1, 1, 1.0 if gancho else clampf((y - fim) / 230.0, 0.0, 1.0))
		n.draw_texture_rect_region(tx, Rect2(x, y - h, float(d.w) * EV, h), Rect2(0, p - h / EV, d.w, h / EV), cor)
		y -= h
	if gancho:                                # florão de bronze preso no encontro dos arcos, com a argola
		var tin := Color8(48, 32, 20)
		n.draw_arc(Vector2(0, 5.5), 4.2, 0, TAU, 20, tin, 3.6, true)
		n.draw_arc(Vector2(0, 5.5), 4.2, 0, TAU, 20, Color8(92, 78, 84), 1.7, true)
		n.draw_colored_polygon(PackedVector2Array([Vector2(-11, -6), Vector2(11, -6), Vector2(8.5, -0.5), Vector2(4, 2.6), Vector2(-4, 2.6), Vector2(-8.5, -0.5)]), tin)
		n.draw_colored_polygon(PackedVector2Array([Vector2(-9.4, -5), Vector2(9.4, -5), Vector2(7.4, -1.0), Vector2(3.4, 1.4), Vector2(-3.4, 1.4), Vector2(-7.4, -1.0)]), Color8(158, 120, 62))
		n.draw_colored_polygon(PackedVector2Array([Vector2(-8.6, -4.6), Vector2(2, -4.6), Vector2(0, -2.2), Vector2(-6.8, -2.0)]), Color8(214, 178, 104))


func _poeira(pai: Node, pos: Vector2, meio: Vector2, cor: Color, n: int) -> void:
	var f := CPUParticles2D.new()
	f.texture = torre._floco
	f.amount = n
	f.lifetime = 7.0
	f.preprocess = 7.0
	f.position = pos
	f.z_index = 45
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	f.emission_rect_extents = meio
	f.gravity = Vector2(1.5, 1.0)
	f.direction = Vector2(1, -0.4)
	f.spread = 180.0
	f.initial_velocity_max = 8.0
	f.scale_amount_min = 0.08
	f.scale_amount_max = 0.18
	var z := Color(cor, 0.0)
	f.color_ramp = Torre._rampa([z, Color(cor, 0.55), Color(cor, 0.45), z])
	Torre._soma(f)
	pai.add_child(f)


# ---------------------------------------------------------------- coruja de quatro asas
func _monta_coruja(p: Dictionary) -> void:
	var e: float = p.e
	var n: Node2D = p.no
	var dorme := Node2D.new()
	n.add_child(dorme)
	var ps: Array = arte.coruja_dorme.pe
	var sd := _spr("coruja_dorme", dorme, Vector2(-float(ps[0]), -float(ps[1])) * e, e)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/coruja.gdshader")
	sd.material = m
	var acorda := Node2D.new()
	acorda.scale = Vector2(e, e)
	n.add_child(acorda)
	var pe := Vector2(arte.coruja_corpo.pe[0], arte.coruja_corpo.pe[1])
	var asas := {}
	for a in ["e2", "d2", "e1", "d1"]:
		var i: Dictionary = arte["coruja_" + a]
		var o := Node2D.new()
		o.position = Vector2(i.canto[0], i.canto[1]) + Vector2(i.pivo[0], i.pivo[1]) - pe
		acorda.add_child(o)
		_spr("coruja_" + a, o, -Vector2(i.pivo[0], i.pivo[1]), 1.0)
		asas[a] = o
	_spr("coruja_corpo", acorda, Vector2(arte.coruja_corpo.canto[0], arte.coruja_corpo.canto[1]) - pe, 1.0)
	var ol := _camada(acorda, _desenha_olhos.bind(pe))
	_cor = {"p": p, "dorme": dorme, "mat": m, "acorda": acorda, "asas": asas, "olhos": ol, "k": 0.0, "desde": -99.0, "longe": 99.0, "pisca": 3.0, "zzz": 0.0, "bate": 0.0}
	var z := _camada(n, _desenha_sono)
	_cor["z"] = z


func _anda_coruja(dt: float) -> void:
	var c := _cor
	var d := player.global_position.distance_to(c.p.pos)
	c.longe = 0.0 if d < 185.0 else float(c.longe) + dt
	var viva: bool = float(c.longe) < 4.0
	if viva and float(c.k) <= 0.0:
		c.desde = t
		_pio(0.06)
	c.k = move_toward(float(c.k), 1.0 if viva else 0.0, dt / (0.28 if viva else 0.6))
	var k: float = c.k
	c.dorme.visible = k < 0.5
	c.acorda.visible = k >= 0.5
	c.z.visible = k < 0.3
	c.mat.set_shader_parameter("resp", 0.5 + 0.5 * sin(t * 1.7))
	c.dorme.scale = Vector2(1.0 + 0.05 * k, 1.0 - 0.05 * k)
	if c.z.visible:
		c.z.queue_redraw()
	if not c.acorda.visible:
		return
	# acorda batendo as asas; depois, de vez em quando, uma batida de espreguiçar
	var v: float = t - float(c.desde)
	var susto := 1.0 - smoothstep(1.6, 2.8, v)
	var ciclo := fmod(v, 7.0)
	var calma := smoothstep(4.6, 5.0, ciclo) * (1.0 - smoothstep(6.2, 6.8, ciclo)) if v > 3.0 else 0.0
	var forca := maxf(susto, calma * 0.6)
	c.bate = float(c.bate) + dt * (5.0 + 9.0 * susto + 3.0 * calma)
	var b: float = c.bate
	var fecha := (1.0 - smoothstep(0.5, 1.0, k)) * -24.0
	var a1 := deg_to_rad(fecha - 7.0 + sin(b) * (3.0 + 14.0 * forca))
	var a2 := deg_to_rad(fecha - 5.0 + sin(b - 0.9) * (2.0 + 12.0 * forca))
	c.asas.e1.rotation = a1
	c.asas.e2.rotation = a2
	c.asas.d1.rotation = -a1
	c.asas.d2.rotation = -a2
	c.acorda.position.y = -absf(sin(b)) * 1.6 * forca
	c.olhos.queue_redraw()


# acordada e com o Jin por perto: dá para abrir a loja
func perto_coruja() -> bool:
	return sala == "salao" and _passa.is_empty() and not player.special and float(_cor.k) >= 1.0 and player.global_position.distance_to(_cor.p.pos) < 165.0


func _desenha_olhos(pe: Vector2) -> void:
	var n: Node2D = _cor.olhos
	var v := fmod(t, 4.3)
	var fecha := v < 0.14 or (v > 0.3 and v < 0.42)
	var alvo: Vector2 = player.global_position + Vector2(0, -70) - (_cor.p.pos + Vector2(0, -110))
	var o := alvo.limit_length(90.0) / 90.0 * Vector2(2.4, 1.9)
	for q in arte.coruja_corpo.olhos:
		var c := Vector2(q[0], q[1]) - pe
		if fecha:
			n.draw_circle(c, 9.6, Color8(206, 170, 128), true, -1.0, true)
			n.draw_arc(c + Vector2(0, -3), 8.0, 0.35, PI - 0.35, 12, Color8(58, 36, 24), 1.7, true)
		else:
			n.draw_circle(c, 9.4, Color8(42, 26, 16), true, -1.0, true)
			n.draw_circle(c, 7.9, Color8(214, 148, 34), true, -1.0, true)
			n.draw_circle(c + Vector2(0, 1.2), 6.2, Color8(240, 186, 62), true, -1.0, true)
			n.draw_circle(c + o, 4.9, Color8(22, 14, 12), true, -1.0, true)
			n.draw_circle(c + o * 0.6 + Vector2(-1.9, -2.2), 1.6, Color(1, 1, 1, 0.95), true, -1.0, true)


func _desenha_sono() -> void:
	var f: Font = load("res://assets/menu/gaia.woff2")
	for i in 3:
		var v := fmod(t * 0.32 + i / 3.0, 1.0)
		var a := sin(v * PI) * 0.75
		_cor.z.draw_string(f, Vector2(24 + 20 * v + 5 * sin(v * 7 + i), -138 - 40 * v), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(10 + 9 * v), Color(0.95, 0.90, 0.76, a))


func _pio(vol: float) -> void:
	var au := GameAudio.current
	if au == null:
		return
	au.tone(410.0, 350.0, 0.22, vol, "sine")
	au._later(0.34, func(): au.tone(430.0, 320.0, 0.5, vol, "sine"))


# ---------------------------------------------------------------- criatura de musgo: pisca e acompanha o Jin
func _desenha_musgo(p: Dictionary) -> void:
	var s: Sprite2D = p.spr
	var v := fmod(t + 1.7, 3.6)
	if v > 0.16:
		return
	for q in [Vector2(66, 135), Vector2(107, 135)]:
		var c: Vector2 = s.position + q * float(p.e)
		_musgo.draw_circle(c, 5.6, Color8(112, 146, 62), true, -1.0, true)
		_musgo.draw_arc(c + Vector2(0, -1), 4.4, 0.3, PI - 0.3, 10, Color8(44, 62, 28), 1.0, true)


# ---------------------------------------------------------------- livros que voam: saem da estante, passeiam e voltam
func _anda_voador(b: Dictionary, dt: float) -> void:
	b.t = float(b.t) + dt
	var v: float = b.t
	const DURA := 17.0
	if v > DURA:
		b.t = -7.0 - randf() * 9.0
	b.no.visible = v >= 0.0
	if v < 0.0:
		return
	var i: int = b.i
	var casa := mundo("salao", [Vector2(300, 232), Vector2(500, 190), Vector2(832, 190)][i])
	var u := v / DURA
	var ang := u * TAU * 2.0 + i * 2.1
	var volta := mundo("salao", Vector2(672, 300)) + Vector2(cos(ang) * 390.0, sin(ang * 1.0) * 92.0 + sin(v * 1.7) * 14.0)
	var k := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.84, 1.0, u))
	var antes: Vector2 = b.no.position
	b.no.position = casa.lerp(volta, k)
	var vx: float = (b.no.position.x - antes.x) / maxf(dt, 0.001)
	b.a = lerpf(float(b.a), clampf(vx / 240.0, -0.5, 0.5), 1.0 - exp(-dt * 4.0))
	b.no.rotation = float(b.a) * 0.5
	b.no.modulate.a = smoothstep(0.0, 0.03, u) * (1.0 - smoothstep(0.97, 1.0, u))
	b.no.queue_redraw()


# seis poses do Gemini: fechado, entreaberto, capas para cima, abertas, para baixo e página virando
func _desenha_voador(i: int) -> void:
	var b: Dictionary = _voam[i]
	var v: float = b.t
	var pose := 0
	if v > 0.5 and v < 0.9 or v > 16.0 and v < 16.4:
		pose = 1
	elif v >= 0.9 and v <= 16.0:
		var ciclo := fmod(v, 5.6)
		if ciclo > 4.2:                                  # plana e vira uma página
			pose = 5 if ciclo > 4.5 and ciclo < 5.2 else 3
		else:
			pose = [2, 3, 4, 3][int(v * 9.0 + i) % 4]
	var e := 0.27
	b.no.draw_texture_rect_region(_tex_livro, Rect2(Vector2(-120, -95) * e, Vector2(240, 190) * e), Rect2(pose * 240, i * 190, 240, 190))


# ---------------------------------------------------------------- laboratório
func _monta_lab() -> void:
	var r: Node2D = _salas.lab[0]
	var ab: Dictionary = arte.torre_abaixo    # a Torre continua por baixo do piso
	_spr("torre_abaixo", r, LAB + Vector2(float(ab.x), float(ab.y)) * EL, EL, -19)
	_nuvem = Sprite2D.new()                   # e some nas nuvens
	_nuvem.texture = load("res://assets/torre/nuvens_2.png")
	_nuvem.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_nuvem.region_enabled = true
	_nuvem.centered = false
	_nuvem.position = LAB + Vector2(-900, 1885 * EL)
	_nuvem.z_index = -19
	r.add_child(_nuvem)
	_noite_fora = ColorRect.new()             # lá fora continua noite; as velas só clareiam a sala
	_noite_fora.position = LAB - Vector2(1500, 1500)
	_noite_fora.size = TAM_L * EL + Vector2(3000, 3000)
	_noite_fora.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_noite_fora.z_index = -19
	r.add_child(_noite_fora)
	_spr("laboratorio", r, LAB, EL, -18)
	for d in DO_LAB:
		var p := _peca("lab", d)
		match d[0]:
			"lab_mesa":
				var topo := -float(arte.lab_mesa.h) * float(p.e) + float(p.ry) * 0.72
				var e := 0.20
				_spr("lab_livro", p.no, Vector2(-39, topo - 5), e)
				_spr("lab_varinha", p.no, Vector2(24, topo + 8), 0.15)
				_livro = _camada(p.no, _desenha_pagina)
				_livro.position = Vector2(-39, topo - 5)
				_livro.scale = Vector2(e, e)
				p["livro"] = p.pos + Vector2(-8, topo + 11)
			"lab_caldeirao":
				p["agua"] = _camada(p.no, _desenha_caldo.bind(p))
				p["agua"].position = p.spr.position + Vector2(86, 21) * float(p.e)
				_vapor(p.no, p["agua"].position, Color(0.62, 1.0, 0.72))
			"lab_bancada_pocoes":
				p["bolhas"] = _camada(p.no, _desenha_bolhas.bind(p))
				_vapor(p.no, p.spr.position + Vector2(144, 22) * float(p.e), Color(0.70, 0.82, 1.0), 0.45)
	_lustre_lab = _lustre(r, mundo("lab", Vector2(1288.5, 405)), 405 * EL - APICE, true)
	_poeira(r, mundo("lab", Vector2(1288, 760)), Vector2(560, 200), Color(1, 0.95, 0.78), 26)


func _vapor(pai: Node, pos: Vector2, cor: Color, k := 1.0) -> void:
	var f := CPUParticles2D.new()
	f.texture = torre._floco
	f.amount = int(14 * k) + 4
	f.lifetime = 2.6
	f.preprocess = 2.6
	f.position = pos
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	f.emission_rect_extents = Vector2(24, 3) * k
	f.direction = Vector2(0, -1)
	f.spread = 16.0
	f.gravity = Vector2(3, -10)
	f.initial_velocity_min = 8.0 * k
	f.initial_velocity_max = 20.0 * k
	f.scale_amount_min = 0.9 * k
	f.scale_amount_max = 2.0 * k
	f.color_ramp = Torre._rampa([Color(cor, 0.0), Color(cor, 0.16), Color(cor, 0.09), Color(cor, 0.0)])
	pai.add_child(f)


func _desenha_caldo(p: Dictionary) -> void:
	var n: Node2D = p.agua
	var e := Vector2(66, 14) * float(p.e)
	var pts := PackedVector2Array()
	for i in 28:
		var a := i * TAU / 28.0
		pts.append(Vector2(cos(a) * e.x, sin(a) * e.y + 2.0))
	n.draw_colored_polygon(pts, Color8(42, 116, 78))
	for i in 28:
		pts[i] = pts[i] * 0.72 + Vector2(sin(t * 0.7) * 3.0, 0.5)
	n.draw_colored_polygon(pts, Color8(74, 168, 104, 190))
	for i in 7:
		var v := fmod(t * (0.6 + 0.09 * i) + i * 0.37, 1.0)
		var c := Vector2(sin(i * 2.4 + floorf(t * (0.6 + 0.09 * i) + i * 0.37) * 1.7) * e.x * 0.68, cos(i * 1.9) * e.y * 0.5 + 1.0)
		if v < 0.8:
			var r := 1.2 + 3.4 * v
			n.draw_circle(c - Vector2(0, r * 0.4), r, Color8(142, 224, 150, 210), true, -1.0, true)
			n.draw_circle(c - Vector2(r * 0.3, r * 0.9), r * 0.28, Color(1, 1, 1, 0.8), true, -1.0, true)
		else:
			n.draw_arc(c, 4.5 + (v - 0.8) * 16.0, 0, TAU, 12, Color(0.75, 1, 0.75, (1.0 - v) * 3.0), 0.9, true)


func _desenha_bolhas(p: Dictionary) -> void:
	var n: Node2D = p.bolhas
	var o: Vector2 = p.spr.position
	var i := 0
	for q in [[Vector2(91, 104), Color(0.75, 1, 0.7)], [Vector2(123, 92), Color(0.7, 0.85, 1)], [Vector2(144, 68), Color(0.78, 0.8, 1)]]:
		for j in 3:
			var v := fmod(t * 0.7 + j * 0.33 + i * 0.2, 1.0)
			n.draw_circle(o + (q[0] + Vector2(sin(v * 9 + j * 2 + i) * 5, -v * 14)) * float(p.e), 0.9 + 0.5 * j * 0.6, Color(q[1], 0.85 * sin(v * PI)), true, -1.0, true)
		i += 1


# uma folha do livro ancestral vira sozinha
func _desenha_pagina() -> void:
	var v := fmod(t, 5.2) / 1.3
	if v >= 1.0:
		return
	v = smoothstep(0.0, 1.0, v)
	var s0 := Vector2(207, 30)
	var s1 := Vector2(120, 137)
	var r0 := Vector2(288, 44)
	var r1 := Vector2(206, 160)
	var l0 := Vector2(88, 8)
	var l1 := Vector2(8, 104)
	var sobe := Vector2(0, -92) * sin(v * PI)
	var o0 := r0.lerp(l0, v) + sobe
	var o1 := r1.lerp(l1, v) + sobe
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in 9:
		var f := i / 8.0
		var barriga := Vector2(0, -26.0 * sin(f * PI) * (1.0 - 0.5 * sin(v * PI))) + Vector2((0.5 - v) * 40.0 * sin(f * PI) * sin(v * PI), 0)
		a.append(s0.lerp(o0, f) + barriga)
		b.append(s1.lerp(o1, f) + barriga)
	var cor := Color8(240, 226, 190).lerp(Color8(206, 184, 142), 0.5 * sin(v * PI))
	for i in 8:
		for tri in [[a[i], a[i + 1], b[i + 1]], [a[i], b[i + 1], b[i]]]:
			if absf((tri[1] - tri[0]).cross(tri[2] - tri[0])) > 2.0:
				_livro.draw_primitive(PackedVector2Array(tri), PackedColorArray([cor, cor, cor]), PackedVector2Array())
	var pol := a.duplicate()
	for i in 9:
		pol.append(b[8 - i])
	pol.append(pol[0])
	_livro.draw_polyline(pol, Color8(92, 66, 44), 3.0, true)
	for l in 6:
		var y := 0.14 + l * 0.12
		var ln := PackedVector2Array()
		for i in range(1, 8):
			ln.append(a[i].lerp(b[i], y))
		_livro.draw_polyline(ln, Color8(150, 118, 78, 170), 2.0, true)


# ---------------------------------------------------------------- colisão
static func _elipse(q: Vector2, c: Vector2, rx: float, ry: float) -> bool:
	var d := (q - c) / Vector2(rx, ry)
	return d.length_squared() <= 1.0


static func _seg(q: Vector2, a: Vector2, b: Vector2) -> float:
	return q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b))


static func na_escada(q: Vector2) -> bool:
	return q.y < 432.0 and (_seg(q, ESCADA[1], ESCADA[2]) < 34.0 or _seg(q, ESCADA[0], ESCADA[1]) < 42.0)


func blocked_at(px: float, py: float) -> bool:
	return sala != "" and not _livre_em(sala, Vector2(px, py))


func _livre_em(s: String, p: Vector2) -> bool:
	return not _barra(s, p.x, p.y)


func _barra(sala: String, px: float, py: float) -> bool:
	var q := na_arte(sala, Vector2(px, py))
	if sala == "jardim" or sala == "colina":
		if jardim.barra(sala, q) or (sala == "colina" and jardim.corpo(px, py)):
			return true
	elif sala == "catarata" or sala == "caverna":
		if catarata.barra(sala, q):
			return true
	elif sala == "reino":
		return cidade.barra(q) or cidade.gente(Vector2(px, py))
	elif sala == "loja":
		if loja.barra(Vector2(px, py)):
			return true
	elif GrutaS.e_gruta(sala):
		return gruta.s == sala and gruta.barra(px, py)
	elif sala == "cabana":
		return gruta.campo.barra_sala(Vector2(px, py))
	elif sala == "salao":
		if na_escada(q) or (absf(q.x - 1160.0) < 44.0 and q.y > 400.0 and q.y < 470.0):
			return false
		if absf(q.x - 672.0) < 46.0 and q.y > 640.0 and q.y < 752.0:
			return false
		if absf(q.x - 672.0) < 26.0 and q.y > 266.0 and q.y < 300.0:       # chega até o nicho
			return false
		if not _elipse(q, Vector2(672, 480), 548.0, 193.0):
			return true
		if q.x > 856.0 and q.x < 1232.0:                                    # corpo da escada
			var beira := 352.0 + (q.x - 868.0) * 0.40 if q.x < 1100.0 else 446.0
			if q.y < beira:
				return true
	else:
		if not _elipse(q, Vector2(1288, 868), 1022.0, 432.0):
			return true
		for i in [[0, 3], [3, 2], [2, 1]]:                                  # moldura do alçapão: só se entra pela soleira
			if _seg(q, ALCAPAO[i[0]], ALCAPAO[i[1]]) < 17.0:
				return true
	for p in _pecas[sala]:
		var d: Vector2 = (Vector2(px, py) - p.pos) / Vector2(p.rx + 7.0, p.ry + 3.0)
		if d.length_squared() < 1.0:
			return true
	return false


# ---------------------------------------------------------------- entrar, sair e subir
# cor, ida e volta: a porta branca usa uma luz imensa, mais demorada
func vai(s: String, pos: Vector2, dir: int, cor := Color(0.03, 0.025, 0.02), ida := 0.32, volta := 0.55) -> void:
	if not _passa.is_empty():
		return
	player.special = true
	_passa = {"t": 0.0, "fase": 0, "sala": s, "pos": pos, "dir": dir, "ida": ida, "volta": volta}
	_preto.color = Color(cor, 0.0)


func passa_para(s: String) -> void:           # entre o jardim e a colina
	var c := jardim.chega(s, sala)
	vai(s, mundo(s, c[0]), c[1])


func entra() -> void:
	vai("salao", mundo("salao", ENTRADA), 0)


func _anda_passagem(dt: float) -> void:
	_passa.t += dt
	var v: float = _passa.t
	if int(_passa.fase) == 0:
		var ida: float = _passa.ida
		_preto.color.a = smoothstep(0.0 if ida < 0.8 else ida * 0.38, ida, v)
		if v >= ida + 0.04:
			player.global_position = _passa.pos
			player.dir = _passa.dir
			player._request_idle(_passa.dir)
			player.knock = null
			if _passa.sala == "bosque" or not torre.ativo:      # entre o Bosque e uma sala: troca a região inteira
				torre.sincroniza()
			else:
				poe(_passa.sala)
			player._cam.reset_smoothing()
			_passa.fase = 1
			_passa.t = 0.0
	else:
		var falta: bool = (sala == "" and main.ground_progress() < 1.0 and v < 4.0) or (sala == "reino" and cidade.progresso(main._view_rect()) < 1.0 and v < 12.0) or (GrutaS.e_gruta(sala) and gruta.progresso(main._view_rect()) < 1.0 and v < 6.0)
		if falta:
			_passa["espera"] = float(_passa.get("espera", 0.0)) + dt
			if float(_passa.espera) < 9.0:            # nunca fica preso no escuro
				_passa.t = minf(v, 0.1)
				return
		var volta: float = _passa.volta
		_preto.color.a = 1.0 - smoothstep(volta * 0.22, volta, v)
		if v >= volta:
			_preto.color.a = 0.0
			_passa = {}
			player.special = false
			_apresenta()


func _apresenta() -> void:
	if sala == "loja":                       # o nome da casa, uma vez para cada
		if not torre._vista.has(loja.nome):
			torre._vista[loja.nome] = true
			torre._grava()
			torre._mostra_nome(Loja.CASAS[loja.nome][3], Loja.CASAS[loja.nome][4])
		return
	if sala == "" or torre._vista.has(sala):
		return
	torre._vista[sala] = true
	torre._grava()
	if sala == "salao":
		torre._mostra_nome("Salão da Torre", "Livros, mapas, instrumentos e criaturas estranhas")
	elif sala == "jardim":
		torre._mostra_nome("Jardim Escondido", "Flores com todas as cores do arco-íris")
	elif sala == "colina":
		torre._mostra_nome("A Colina", "De onde se vê Gaia, bem ao longe")
	elif sala == "catarata":
		torre._mostra_nome("Catarata de Cristal", "Onde o riacho encontra a montanha")
		catarata.apresenta()
	elif sala == "reino":
		torre._mostra_nome("Reino Nobre", "A capital de Gaia")
	elif GrutaS.e_gruta(sala):
		torre._mostra_nome(gruta.NOMES[sala][0], gruta.NOMES[sala][1])
	elif sala == "cabana":
		torre._mostra_nome("Cabana da Anciã", "Ervas, âmbar e histórias antigas")
	elif sala == "caverna":
		torre._mostra_nome("Caverna dos Cristais", "Atrás da queda, a mana brilha sozinha")
	else:
		torre._mostra_nome("Laboratório de Júpiter", "No alto da Torre, sob a cúpula de vidro")


# liga a sala (ou volta para o pico); também usado ao continuar um jogo salvo aqui dentro
func poe(s: String) -> void:
	if sala == s:
		return
	sala = s
	_acorda_sala(s)
	for n in _salas:
		if n != s:
			_dorme_sala(n)
		_salas[n][0].visible = n == s
		for o in _salas[n][1]:
			o.visible = n == s
	jardim.troca(s)
	gruta.troca(s)
	if s != "loja":
		cidade.liga(s == "reino")               # dentro de uma casa a cidade fica na memória
	loja.liga(s == "loja")
	if main.hud_node:                         # na cidade não se usa o Ignis: o botão vira o balão de conversa
		main.hud_node.modo_conversa(s == "reino" or s == "loja")
	_luz.visible = s != ""
	catarata._tras.visible = s == "catarata" or s == "caverna"
	if s != "catarata":
		catarata.capim.limpa()
	catarata._ondas.clear()
	if GameAudio.current:
		GameAudio.current.na_poca = false
	for n in jardim._lume:
		jardim._lume[n].visible = false
	torre._cena(s)
	if main.sky_fx and main.sky_fx.moon_layer:
		main.sky_fx.moon_layer.visible = s != "salao" and s != "caverna" and s != "loja" and s != "cabana" and not GrutaS.e_gruta(s)
	if main.fire:
		main.fire.luz_fixa = []
		main.fire.penumbra = 0.55 if s == "salao" or s == "caverna" or s == "cabana" or GrutaS.e_gruta(s) else 0.0
	main.atmosphere.dentro = 1 if s == "salao" else (2 if s == "lab" else (3 if s == "caverna" else (4 if s == "catarata" or s == "reino" else (5 if s == "loja" or s == "cabana" else (7 if s == "gruta3" else (6 if GrutaS.e_gruta(s) else 0))))))
	for k in catarata._po:
		catarata._po[k].visible = false
	if GameAudio.current:
		GameAudio.current.dentro = s
	if s == "":
		return
	var a := area(s)
	player.poe_area(a)
	var cam: Camera2D = player._cam
	var sobe := 44.0                          # a câmera olha um pouco acima do Jin
	var fo := Rect2(a.position + Vector2(-30, -60), a.size + Vector2(60, 90)) if s == "salao" else Rect2(a.position + Vector2(-90, -150), a.size + Vector2(180, 480))
	if s == "jardim":
		fo = Rect2(a.position + Vector2(0, -sobe), a.size)
	elif s == "catarata" or s == "caverna" or s == "reino" or GrutaS.e_gruta(s):
		fo = Rect2(a.position + Vector2(0, -sobe), a.size)
	elif s == "colina":
		fo = Rect2(a.position + Vector2(0, -600.0 - sobe), a.size + Vector2(0, 600))
	cam.limit_left = int(fo.position.x)
	cam.limit_right = int(fo.end.x)
	cam.limit_top = int(fo.position.y + sobe)
	cam.limit_bottom = int(fo.end.y + sobe)
	player.cam_extra = Vector2.ZERO
	if s == "loja":
		loja.camera()


# ---------------------------------------------------------------- quadro
func update(view: Rect2, dt: float) -> void:
	t += dt
	if not _passa.is_empty():
		_anda_passagem(dt)
	if sala == "":
		return
	var p := player.global_position
	var q := na_arte(sala, p)
	var livre: bool = _passa.is_empty() and not player.special
	if sala == "salao":
		_anda_coruja(dt)
		_musgo.queue_redraw()
		for b in _voam:
			_anda_voador(b, dt)
		for i in _lustres.size():
			_balanca(_lustres[i], i, p, dt)
		_nicho(q, dt)
		if livre and q.y > 730.0:
			vai("", torre.soleira() + Vector2(0, 46), 4)
		elif livre and q.y < 124.0 and na_escada(q):
			vai("lab", mundo("lab", VOLTA_LAB), 7)
	elif sala == "jardim" or sala == "colina":
		jardim.update(view, q, livre, dt)
	elif sala == "catarata" or sala == "caverna":
		catarata.update(view, q, livre, dt)
	elif sala == "reino":
		cidade.update(view, q, livre, dt)
	elif sala == "loja":
		loja.update(p, livre, dt)
	elif GrutaS.e_gruta(sala):
		gruta.update(view, q, livre, dt)
	elif sala == "cabana":
		gruta.campo.dentro(p, livre, dt)
	else:
		_livro.queue_redraw()
		_nuvem.region_rect = Rect2(t * 7.0, 2, 3400, 500)
		# perto da beirada da frente a câmera desce e mostra a parede e as janelas da Torre
		_olha_baixo = lerpf(_olha_baixo, smoothstep(1040.0, 1240.0, q.y), 1.0 - exp(-dt * 2.0))
		player.cam_extra = Vector2(0, 98.0 * _olha_baixo)
		var n := float(solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
		_noite_fora.color = Color(5 / 255.0, 12 / 255.0, 29 / 255.0, 1.0 - (1.0 - 0.80 * n) / (1.0 - 0.80 * minf(n, 0.60)))
		_balanca(_lustre_lab, 5, p, dt)
		for pc in _pecas.lab:
			for k in ["agua", "bolhas"]:
				if pc.has(k):
					pc[k].queue_redraw()
		if livre and Geometry2D.is_point_in_polygon(q, PackedVector2Array(ALCAPAO)) and _seg(q, ALCAPAO[0], ALCAPAO[1]) > 34.0:
			vai("salao", mundo("salao", TOPO), 3)
	if livre:
		_examina(p, dt)
	_luz.queue_redraw()
	catarata._tras.queue_redraw()


# empurrar uma peça por meio segundo faz o Jin olhar para ela
func _examina(p: Vector2, dt: float) -> void:
	var s: Vector2 = main.hud_node.stick_vector
	var alvo = null
	if s.length() > 0.4:
		for pc in _pecas[sala]:
			var d: Vector2 = pc.pos - p
			var q := d / Vector2(pc.rx + 16.0, pc.ry + 13.0)
			if q.length_squared() < 1.0 and _presente(pc) and d.normalized().dot(s.normalized()) > 0.45:
				alvo = pc
	if alvo == null:
		_forca = 0.0
		return
	_forca += dt
	if alvo.fala != "" and _forca > 0.45 and t - float(_ult_fala.get(alvo.fala, -99.0)) > 9.0:
		_ult_fala[alvo.fala] = t
		main.hud_node.toast(alvo.fala)
		if alvo.has("falas"):
			_dono_conversa(alvo.nome)


# botão do balão, só na cidade e dentro das casas: quem está perto o bastante para conversar
func alguem_perto():
	var melhor = null
	var md := 1.0
	if sala == "gruta4" and _passa.is_empty():
		var qg = gruta.campo.perto(player.global_position)
		if qg != null:
			return qg
	if sala.begins_with("gruta") and _passa.is_empty() and gruta.minerios != null:      # um minério ao alcance, a Albi livre e nenhuma briga
		var al = main.albi
		if al == null or not al.tem or not al.visible or al.mina.ocupada() or al.craft.ocupada() or al._acha(player.global_position) != null:
			return null
		var mi = gruta.minerios.perto(player.global_position)
		return {"nome": "minerio", "minerio": mi, "falas": [""], "pos": mi.p} if mi != null else null
	if (sala == "reino" or sala == "loja") and _passa.is_empty():
		for pc in _pecas[sala]:
			if pc.has("falas") and _presente(pc):
				var d: float = ((pc.pos - player.global_position) / Vector2(pc.rx + 60.0, pc.ry + 78.0)).length_squared()
				if d < md:
					md = d
					melhor = pc
	return melhor


# um cidadão só conversa se estiver mesmo ali (à noite muitos foram embora)
func _presente(pc: Dictionary) -> bool:
	return sala != "reino" or not cidade._lugar.has(pc.nome) or cidade.povo.has(pc.nome)


func conversa() -> void:
	var pc = alguem_perto()
	if pc == null:
		return
	pc.vez = int(pc.get("vez", -1)) + 1            # cada toque, a próxima fala
	if main.missoes:
		main.missoes.conversou(str(pc.nome))
	var f: String = pc.falas[int(pc.vez) % pc.falas.size()]
	if pc.nome == "magno":
		f = Magno.diz(Rotina.hora(solar), loja.fora_de_hora())
	for g in pc.falas:
		_ult_fala[g] = t                             # empurrar o balcão não repete logo em seguida
	main.hud_node.toast(f)            # embaixo, para não tapar o rosto do dono
	if not player.moving:
		player.dir = 0
		if cidade.povo.has(pc.nome) or sala == "loja" and loja.fregueses.has(pc.nome):                 # o Jin olha para o cidadão (dir: 0 norte, no sentido do relógio)
			var d: Vector2 = pc.pos - player.global_position
			player.dir = posmod(int(round((d.angle() + PI / 2.0) / (PI / 4.0))), 8)
	_dono_conversa(pc.nome)


func _dono_conversa(q: String) -> void:
	if sala == "gruta4":
		gruta.campo.conversou(q)
		return
	if cidade.povo.has(q) and sala == "reino":
		cidade.povo[q].conversa(player.global_position)
		return
	if sala == "loja":
		if loja.fregueses.has(q):
			loja.fregueses[q].conversa(player.global_position)
		else:
			loja.dono.conversa()
		return
	for v in cidade._vivas.values():
		if v.has("dono") and v.dono.quem == q:
			v.dono.conversa()


func _nicho(q: Vector2, dt: float) -> void:
	var s: Vector2 = main.hud_node.stick_vector
	var la: bool = absf(q.x - 672.0) < 30.0 and q.y < 292.0 and s.y < -0.4 and _passa.is_empty()
	_tempo_nicho = _tempo_nicho + dt if la else 0.0
	if not _abre and _tempo_nicho > 0.5:
		_abre = true
		torre._vista["estante"] = true
		torre._grava()
		main.hud_node.toast("A estante se move! Há uma porta branca escondida atrás dela.")
		_aviso = t
		var au := GameAudio.current
		if au:
			au.hit(1.9, 0.16, 210.0, 120.0, 1.2, "lowpass")
			au.tone(70.0, 58.0, 1.9, 0.05, "sawtooth")
			au._later(1.9, func(): au.hit(0.25, 0.26, 180.0, 60.0, 1.0, "lowpass"))
	_k_est = move_toward(_k_est, 1.0 if _abre else 0.0, dt / 2.1)
	_estante.visible = _k_est < 1.0
	_porta.visible = _k_est > 0.0
	_estante.material.set_shader_parameter("k", smoothstep(0.0, 1.0, _k_est))
	# a porta branca: abre e uma luz imensa toma conta do lugar
	if _k_est >= 1.0 and _tempo_nicho > 0.3 and _passa.is_empty() and not player.special:
		_tempo_nicho = 0.0
		vai("jardim", mundo("jardim", jardim.chega("jardim", "salao")[0]), 4, Color(1, 0.99, 0.95), 2.0, 2.6)
		var au := GameAudio.current
		if au:
			au.tone(330.0, 660.0, 1.9, 0.04, "sine")
			au._later(0.25, func(): au.tone(495.0, 990.0, 1.8, 0.035, "sine"))
			au._later(0.55, func(): au.tone(660.0, 1320.0, 1.7, 0.028, "sine"))
	var saindo: bool = not _passa.is_empty() and _passa.sala == "jardim"
	_k_pb = move_toward(_k_pb, 1.0 if saindo else 0.0, dt / (1.15 if saindo else 0.8))
	_porta.region_rect.position.x = 88.0 * roundi(smoothstep(0.0, 1.0, _k_pb) * 9.0)


# ---------------------------------------------------------------- luz própria das salas (soma, por cima da escuridão)
func _brilho(tx: Texture2D, c: Vector2, rx: float, ry: float, cor: Color) -> void:
	_luz.draw_texture_rect(tx, Rect2(c - Vector2(rx, ry), Vector2(rx, ry) * 2.0), false, cor)


# chama de cada vela e o clarão no chão; f: 0 apagado, 1 aceso; larg: alcance
func _velas(l: Node2D, n: int, f: float, larg: float) -> void:
	var rad: Texture2D = torre._rad
	var k := (1.0 + 0.04 * sin(t * 9.0 + n) + 0.03 * sin(t * 14.7 + n * 2.0)) * larg
	var meio := l.position + Vector2(0, float(l.get_meta("alto")))
	_brilho(rad, meio + Vector2(0, 150 * larg), 330 * k, 150 * k, Color(1, 1, 1, 0.36 * f))
	_brilho(rad, meio, 150 * k, 110 * k, Color(1, 1, 1, 0.30 * l.modulate.a * f))
	var m := 0
	for v in VELAS:
		var c: Vector2 = l.position + ((v - Vector2(115, 178)) * EV + Vector2(0, float(l.get_meta("alto")))).rotated(l.rotation)
		var tr := sin(t * 11.0 + m * 1.7 + n) * 0.6 + sin(t * 6.3 + m) * 0.5
		var a := l.modulate.a * smoothstep(0.0, 0.3, f * 1.6 - fmod(m * 0.618, 1.0) * 0.6)      # acendem uma a uma
		m += 1
		if a < 0.01:
			continue
		_brilho(rad, c + Vector2(0, -4), 15, 15, Color(1, 1, 1, 0.55 * a))
		_luz.draw_set_transform(c)
		_luz.draw_colored_polygon(PackedVector2Array([Vector2(-2.3, -2), Vector2(-1.6, -5), Vector2(tr, -11.5 - tr * 0.5), Vector2(1.6, -5), Vector2(2.3, -2), Vector2(0, 0.5)]), Color(1.0, 0.66, 0.24, 0.95 * a))
		_luz.draw_set_transform(Vector2.ZERO)
		_luz.draw_circle(c + Vector2(0, -3.4), 1.5, Color(1, 0.95, 0.75, 0.9 * a), true, -1.0, true)


func _desenha_luz() -> void:
	var rad: Texture2D = torre._rad
	var cla: Texture2D = torre._clara
	var flo: Texture2D = torre._floco
	if sala == "salao":
		var i := 0
		for j in JANELAS:
			var a := 0.50 + 0.05 * sin(t * 1.3 + i * 2.0)
			var c := mundo("salao", j)
			_brilho(rad, c, 88, 88, Color(1, 1, 1, a))
			_brilho(rad, c + Vector2((672 - j.x) * 0.12, 190), 130, 60, Color(1, 1, 1, a * 0.34))
			i += 1
		for n in _lustres.size():
			_velas(_lustres[n], n, 1.0, 1.0)
		var ch := mundo("salao", Vector2(672.5, 262))
		if _k_est < 1.0 and not _abre:              # um fio de luz denuncia a passagem
			var f := 0.5 + 0.5 * sin(t * 1.1)
			_brilho(flo, ch + Vector2(-41, -70), 3, 66, Color(1, 0.96, 0.88, 0.20 + 0.28 * f))
			_brilho(flo, ch + Vector2(0, 2), 40, 4, Color(1, 0.96, 0.88, 0.14 + 0.22 * f))
		elif _k_est > 0.0:
			var f := 0.75 + 0.25 * sin(t * 1.8)
			_brilho(flo, ch + Vector2(0, -80), 90, 130, Color(1, 0.93, 0.80, 0.16 * f * _k_est))
			_brilho(flo, ch + Vector2(0, 26), 80, 30, Color(1, 0.93, 0.80, 0.24 * f * _k_est))
			if _k_pb > 0.0:
				var g := _k_pb * _k_pb
				_brilho(flo, ch + Vector2(0, -80), 150 + 420 * g, 170 + 330 * g, Color(1, 0.97, 0.88, 0.75 * _k_pb))
				_brilho(flo, ch + Vector2(0, 60), 120 + 300 * g, 60 + 160 * g, Color(1, 0.96, 0.86, 0.42 * _k_pb))
	elif sala == "jardim" or sala == "colina":
		jardim.luz(float(solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0)
	elif sala == "catarata" or sala == "caverna":
		catarata.luz(float(solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0)
	elif sala == "reino":
		cidade.luz(float(solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0)
	elif GrutaS.e_gruta(sala):
		gruta.luz()
	elif sala == "cabana":
		gruta.campo.luz_sala()
	elif sala == "loja":
		loja.luz(float(solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0)
	else:
		var noite := float(solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
		var base := 0.35 + 0.65 * noite
		if noite > 0.05:                         # as janelas da Torre, embaixo da cúpula, acesas
			for j in arte.torre_abaixo.janelas:
				var c := mundo("lab", Vector2(j[0], j[1]))
				_brilho(rad, c, 135.0 * float(j[2]), 135, Color(1, 1, 1, 0.55 * noite))
				_brilho(rad, c, 60.0 * float(j[2]), 60, Color(1, 1, 1, 0.75 * noite))
		if noite > 0.05:
			_velas(_lustre_lab, 5, noite, 1.45)
		for p in _pecas.lab:
			var o: Vector2 = p.pos + p.spr.position
			var e: float = p.e
			match p.nome:
				"lab_cristal":
					var c := o + Vector2(60, 52) * e
					var f := 0.8 + 0.2 * sin(t * 1.6)
					_brilho(cla, c, 100, 100, Color(1, 1, 1, 0.55 * f * base))
					_brilho(cla, c + Vector2(0, 74), 110, 46, Color(1, 1, 1, 0.42 * f * base))
					for i in 5:
						var a := t * (0.5 + 0.13 * i) + i * 1.3
						_brilho(cla, c + Vector2(cos(a) * 15, sin(a * 1.3) * 13), 7, 5, Color(1, 1, 1, 0.55))
				"lab_caldeirao":
					var c := o + Vector2(86, 20) * e
					_brilho(flo, c, 62, 40, Color(0.35, 1, 0.55, 0.28 * base))
					_brilho(flo, c + Vector2(0, -20), 90, 70, Color(0.35, 1, 0.55, 0.13 * base))
				"lab_bancada_pocoes":
					for q in [[Vector2(91, 104), Color(0.4, 1, 0.45)], [Vector2(123, 92), Color(0.4, 0.6, 1)], [Vector2(144, 68), Color(0.45, 0.5, 1)], [Vector2(213, 24), Color(1, 0.4, 0.3)], [Vector2(256, 58), Color(1, 0.6, 0.25)]]:
						_brilho(flo, o + (q[0] as Vector2) * e, 24, 24, Color(q[1], 0.34 * base * (0.85 + 0.15 * sin(t * 2.0 + q[0].x))))
				"lab_mesa":
					var c: Vector2 = p.livro
					var f := 0.8 + 0.2 * sin(t * 1.2)
					_brilho(rad, c, 120, 74, Color(1, 1, 1, (0.16 + 0.42 * noite) * f))
					for i in 9:                          # centelhas que sobem do livro
						var v := fmod(t * 0.28 + i * 0.111, 1.0)
						var x := (fmod(i * 0.618, 1.0) - 0.5) * 74.0 + sin(v * 5.0 + i) * 7.0
						_brilho(rad, c + Vector2(x, -v * 78.0), 4, 4, Color(1, 1, 1, sin(v * PI) * 0.9))
