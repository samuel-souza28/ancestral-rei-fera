class_name Torre
extends Node
# Pico da Torre Ancestral: região própria, longe do Bosque no mesmo espaço (canto em ORIGEM). O chão vem do sistema dos
# paredões (tools/gerar_torre.py); aqui ficam o céu e o mar de nuvens em camadas, a Torre com a porta dupla que abre para
# dentro, os dois círculos de pedra do teleporte (recanto nos paredões do norte do Bosque e pico), o mirante, a neve e a chegada.
# O interior (salão e laboratório) está em interior.gd; a porta branca fica lá dentro e levará ao jardim escondido.

const ORIGEM := Vector2(51200, 0)
const AREA := Rect2(51200, 0, 4096, 4096)
const PE := Vector2(2560, 2090)               # pé dos degraus da Torre, na região
const PORTAL_PICO := Vector2(1840, 3190)      # meio do círculo no pico (na região)
const PORTAL_BOSQUE := Vector2(7480, -724)    # recanto entre os paredões do norte, 2º patamar (escolhido pelo Samuel)
const PORTAL_MORRINHO := Vector2(1284, 790)   # em cima do morrinho do Bosque
const PORTAL_REINO := Vector2(99242, 11480)   # clareira à direita do portão do Reino Nobre
const Escolha := preload("res://scripts/portal_escolha.gd")
# {portal: [lugar, tamanho, nome na escolha, medalhão]}
const PORTAIS := {"pico": [ORIGEM + PORTAL_PICO, 1.0, "Torre Ancestral", "torre"], "morrinho": [PORTAL_MORRINHO, 0.70, "Bosque de Âmbar", "bosque"],
	"bosque": [PORTAL_BOSQUE, 0.76, "Paredões do Norte", "marco"], "reino": [PORTAL_REINO, 0.76, "Reino Nobre", "capital"]}
const CK := 0.60                              # o círculo visto de cima e de frente
const HORIZONTE := 1395.0
const VISTA := 1560.0                         # altura da câmera em que o fundo foi composto (mirante)
const FOLHA := "user://torre.json"
const ESTANDARTES := [Vector2(2352, 2150), Vector2(2768, 2150)]
const BRASEIROS := [Vector2(2425, 2168), Vector2(2695, 2168), Vector2(1335, 1850)]
# camadas do fundo: [textura, y do topo, quanto anda com a câmera em x, em y, escala, deriva px/s, desvio x, cor embaixo]
const CAMADAS := [
	["serras", HORIZONTE - 172.0, 0.94, 0.74, 1.0, 0.0, 300.0, ""],
	["reino", HORIZONTE, 0.90, 0.74, 1.0, 0.0, 78.0, ""],
	["nuvens_leste", 1412.0, 0.84, 0.74, 1.0, 0.0, 0.0, "fixa"],
	["nuvens_0", 1700.0, 0.80, 0.78, 1.0, 2.5, 700.0, "a4b5dc"],
	["nuvens_1", 1850.0, 0.66, 0.84, 1.0, 5.0, 200.0, "a4b5dc"],
	["nuvens_2", 2120.0, 0.50, 0.90, 1.0, 8.0, 1100.0, "a4b5dc"],
	["nuvens_1", 2620.0, 0.34, 0.95, 1.35, 11.0, 900.0, "a4b5dc"],
	["nuvens_2", 3120.0, 0.18, 0.98, 1.3, 15.0, 300.0, "a4b5dc"],
]

var main: Node
var player: Node2D
var ysort: Node2D
var solar: Solar
var ativo := false                  # o Jin está no pico
var arte: Dictionary
var t := 0.0
var _raiz: Node2D
var interior: Interior
var _so_pico: Array = []            # some dentro da Torre
var _desloc := Vector2.ZERO          # a paisagem do pico emprestada para a cúpula do laboratório
var _fundo: Array = []              # [Sprite2D, cor de baixo (Polygon2D ou null), dados]
var _ceu: Sprite2D
var _estrelas: Node2D
var _estr: Array = []
var _dupla: Sprite2D
var _dentro: Sprite2D               # o salão visto pela porta: mexe um pouco com a câmera
var _porta: Dictionary              # data/porta.json (tools/arte_porta.py)
var _t_brilho: Texture2D
var _t_luz: Texture2D
var _pronta := false                # só entra sozinho depois de ter chegado de longe (senão sairia e entraria de novo)
var _entrando := -1.0
var _luz_dupla: Sprite2D
var _k_dupla := 0.0
var _alvo_dupla := false
var _portais: Array = []            # {pos, onde, luz, feixe, po, k, carga, pronto, nos}
var _neve: Node2D
var _flocos: Array = []
var _fiapos: Array = []
var _veu: ColorRect
var _no_mirante := false
var _frase := -1
# o que o Jin diz cada vez que chega ao mirante: tirado do livro (Ancestral: Rei Fera), na cena em que Júpiter mostra Gaia ao Jin
const FRASES := {
	"dia": ["Jin – \"Que vista linda… então aquele é o reino de Gaia, bem ao longe.\"",
		"Jin lembra das palavras de Júpiter: \"Você vê o reino Gaia? Ele é governado por um tirano, apenas alguém da linhagem real pode tirá-lo de lá.\"",
		"Jin – \"As torres douradas do Reino Nobre… lindas daqui. Mas o Reino Inferior ficou no esquecimento.\"",
		"Jin – \"Um dia vai haver a verdadeira paz para o reino inteiro, tanto para os nobres quanto para os mais humildes.\"",
		"Jin – \"Rei David… foi este o reino que o senhor protegeu?\"",
		"Jin – \"Uz fica longe, lá perto da grande muralha. Eu não me esqueci de vocês.\"",
		"Jin – \"Não vou fugir do meu destino.\""],
	"tarde": ["Jin – \"O sol se põe sobre as torres douradas do Reino Nobre… que vista linda.\"",
		"Jin – \"Júpiter viveu dois mil anos vendo o sol se pôr sobre este reino.\"",
		"Jin lembra das palavras de Júpiter: \"Se você se esforçar… poderá ser mais forte do que eu, Jin.\""],
	"noite": ["Jin – \"Quantas luzes no Reino Nobre… e em Uz, será que ainda tem alguma acesa?\"",
		"Jin – \"O reino dorme em silêncio. Eles nem sabem que o fim já começou.\"",
		"Jin – \"O príncipe perdido… é estranho olhar para o castelo e pensar que sou eu.\""],
}
var _tela: CanvasLayer
var _branco: ColorRect
var _titulo: Label
var _sub: Label
var _dica: Label                    # "Toque para pular"
var _viagem := {}                   # {t, fase, destino}
var _cine := -1.0
var _cam := Vector2.ZERO
var _vista := {}
var _rad: Texture2D                 # luz âmbar das janelas, da porta e do fogo
var _clara: Texture2D               # luz do teleporte
var _floco: Texture2D
var _solidos: Array = []            # [centro, rx, ry]
var _chamas: Array = []
# reino nobre no horizonte: castelo (dia e noite), moinhos, luzes das janelas e pássaros, presos à camada da paisagem
var reino: Dictionary
var _reino: Node2D
var _castelo_noite: Sprite2D
var _pas: Array = []
var _luzes: Node2D
var _aves: Node2D
var _mat_reino: ShaderMaterial
var _mat_castelo: ShaderMaterial
var _janelas: Texture2D              # as janelas acesas do castelo, recortadas da versão noturna


var montada := false                      # a montagem respira entre as partes (main._respira)


func _ready() -> void:
	arte = JSON.parse_string(FileAccess.get_file_as_string("res://data/torre_arte.json"))
	if FileAccess.file_exists(FOLHA):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FOLHA))
		if d is Dictionary:
			_vista = d
	_rad = NightLights._radial(128, [[0.0, Color(1, 0.74, 0.36, 1)], [0.35, Color(1, 0.58, 0.22, 0.48)], [1.0, Color(1, 0.48, 0.14, 0)]])
	_clara = NightLights._radial(128, [[0.0, Color(0.74, 0.90, 1, 1)], [0.35, Color(0.42, 0.70, 1, 0.45)], [1.0, Color(0.28, 0.52, 1, 0)]])
	_floco = NightLights._radial(16, [[0.0, Color(1, 1, 1, 1)], [0.45, Color(1, 1, 1, 0.85)], [1.0, Color(1, 1, 1, 0)]])
	_raiz = Node2D.new()
	_raiz.name = "Pico"
	_raiz.visible = false
	add_child(_raiz)
	await main._respira()
	_monta_fundo()
	await main._respira()
	_monta_torre()
	await main._respira()
	for k in PORTAIS:
		_monta_portal(PORTAIS[k][0], k, PORTAIS[k][1])
	await main._respira()
	_monta_objetos()
	_monta_tela()
	await main._respira()
	interior = Interior.new()
	interior.name = "Interior"
	interior.torre = self
	interior.main = main
	interior.player = player
	interior.ysort = ysort
	interior.solar = solar
	add_child(interior)
	while not interior.montado:
		await get_tree().process_frame
	main.hud_node.toque_na_cena = _toque
	montada = true


func _spr(nome: String, pai: Node, pos: Vector2, z := 0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/torre/%s.png" % nome)
	s.centered = false
	s.position = pos
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pai.add_child(s)
	return s


static func _soma(n: CanvasItem) -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	n.material = m


# ---------------------------------------------------------------- céu e mar de nuvens
func _monta_fundo() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.68, 0.885, 1.0])
	g.colors = PackedColorArray([Color("#3f78b8"), Color("#6fa6d8"), Color("#a9cbe8"), Color("#dfe9f2")])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 512
	_ceu = Sprite2D.new()
	_ceu.texture = gt
	_ceu.centered = false
	_ceu.z_index = -30
	_raiz.add_child(_ceu)
	for i in 3:                                       # nuvens finas no céu, atrás da Torre
		var f := _spr("fiapo_%d" % i, _raiz, Vector2.ZERO, -29)
		f.scale = Vector2(1.5, 1.0)
		_fiapos.append([f, Vector2(i * 760.0 + 200.0, 420.0 + 260.0 * i), 7.0 + 3.0 * i, 0.88, 0.8])
	for i in 3:                                       # fiapos baixos sobre a planície
		var f := _spr("fiapo_%d" % i, _raiz, Vector2.ZERO, -27)
		f.modulate.a = 0.85
		f.scale = Vector2(1.1, 0.42)
		_fiapos.append([f, Vector2(i * 1130.0 + 500.0, HORIZONTE + 6.0 + 44.0 * i), 4.0 + 2.0 * i, 0.86, 0.85])
	for c in CAMADAS:
		var s := _spr(c[0], _raiz, Vector2.ZERO, -28)
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.region_enabled = true
		s.scale = Vector2(c[4], c[4])
		if c[0] == "reino":
			_monta_reino(s)
		var p: Polygon2D = null
		if c[7] == "fixa":
			s.region_enabled = false
		elif c[7] != "":
			p = Polygon2D.new()
			p.color = Color(c[7])
			p.z_index = -28
			_raiz.add_child(p)
		_fundo.append([s, p, c])
	_veu = ColorRect.new()                            # tira da paisagem a luz do Ignis
	_veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veu.z_index = -20
	var mv := ShaderMaterial.new()
	mv.shader = load("res://scripts/pico_fundo.gdshader")
	_veu.material = mv
	_raiz.add_child(_veu)
	main.atmosphere.veu_fundo = mv
	for i in 3:                                       # fiapos que passam na frente do pico
		var f := _spr("fiapo_%d" % i, _raiz, Vector2.ZERO, 60)
		f.modulate.a = 0.30
		f.scale = Vector2(1.7, 1.5)
		_so_pico.append(f)
		_fiapos.append([f, Vector2(i * 900.0, 2560.0 + 330.0 * i), 26.0 + 9.0 * i, 0.0, 0.30])
	for i in 4:                                       # névoa que corre por cima dos bancos de nuvem do pé da montanha, atrás do Jin
		var f := _spr("fiapo_%d" % (i % 3), _raiz, Vector2.ZERO, -11)
		f.modulate.a = 0.75
		f.scale = Vector2(2.0, 1.3)
		_fiapos.append([f, Vector2(i * 830.0 + 300.0, 3420.0 + 85.0 * i), 12.0 + 5.0 * i, 0.0, 0.75])
	_estrelas = Node2D.new()
	_estrelas.visible = false
	_soma(_estrelas)
	_estrelas.draw.connect(_desenha_estrelas)
	main._glow_layer.add_child(_estrelas)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 170:
		_estr.append([r.randf(), r.randf_range(0.0, 1.0), r.randf_range(0.8, 2.1), r.randf() * TAU, r.randf_range(0.5, 2.0)])


func _monta_reino(fundo: Sprite2D) -> void:
	reino = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino.json"))
	fundo.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	_mat_reino = ShaderMaterial.new()
	_mat_reino.shader = load("res://scripts/reino.gdshader")
	_mat_reino.set_shader_parameter("agua", load("res://assets/torre/reino_agua.png"))
	fundo.material = _mat_reino
	_reino = Node2D.new()
	_reino.z_index = -28
	_raiz.add_child(_reino)
	var pc := Vector2(reino.castelo[0], reino.castelo[1])
	_mat_castelo = ShaderMaterial.new()
	_mat_castelo.shader = load("res://scripts/castelo.gdshader")
	for nm in ["castelo", "castelo_noite"]:       # 2 pontos por px do mundo
		_castelo_noite = _spr(nm, _reino, pc)
		_castelo_noite.scale = Vector2(0.5, 0.5)
		_castelo_noite.material = _mat_castelo
	_janelas = load("res://assets/torre/castelo_janelas.png")
	for m in reino.moinhos:
		var e: float = float(m[2]) * 0.5
		var canto := Vector2(m[0], m[1]) - Vector2(reino.pe[0], reino.pe[1]) * e
		var b := _spr("moinho", _reino, canto)
		b.scale = Vector2(e, e)
		var eixo := Node2D.new()                  # as pás giram num plano virado um pouco para o lado
		eixo.position = canto + Vector2(reino.eixo[0], reino.eixo[1]) * e
		eixo.scale = Vector2(0.84, 1.0) * e
		_reino.add_child(eixo)
		var p := _spr("pas", eixo, Vector2.ZERO)
		p.centered = true
		_pas.append(p)
	_aves = Node2D.new()
	_aves.draw.connect(_desenha_aves)
	_reino.add_child(_aves)
	_luzes = Node2D.new()                         # por cima da escuridão da noite
	_soma(_luzes)
	_luzes.visible = false
	_luzes.draw.connect(_desenha_luzes)
	main._glow_layer.add_child(_luzes)


func _move_reino(view: Rect2) -> void:
	var vis := Rect2(_reino.position, Vector2(reino.w, 420)).intersects(view)
	_reino.visible = vis
	var noite := float(solar.state.get("nightness", 0.0))
	_luzes.visible = vis and Solar.lighting and noite > 0.05
	if not vis:
		return
	_mat_reino.set_shader_parameter("sol", 1.0 - 0.75 * noite)
	_mat_castelo.set_shader_parameter("vento", clampf(solar.wind_speed / 30.0, 0.15, 1.0))
	_castelo_noite.modulate.a = 0.30 * smoothstep(0.1, 0.7, noite)      # a escuridão da noite já cobre a cena
	var i := 0
	for p in _pas:
		p.rotation = -t * (0.55 + 0.012 * solar.wind_speed) - i * 0.7
		i += 1
	_aves.visible = noite < 0.5
	if _aves.visible:
		_aves.queue_redraw()
	if _luzes.visible:
		_luzes.position = _reino.position + _desloc
		_luzes.set_meta("v", view)
		_luzes.set_meta("n", noite)
		_luzes.queue_redraw()


# bandos pequenos ao longe, batendo as asas
func _desenha_aves() -> void:
	for g in 3:
		var x := fposmod(t * (9.0 + 3.0 * g) + g * 620.0, 1700.0) - 120.0
		var y := 40.0 + 52.0 * g + 10.0 * sin(t * 0.23 + g * 2.0)
		for i in 5 + g:
			var lado := (1 if i % 2 else -1) * float((i + 1) / 2)
			var p := Vector2(x - absf(lado) * 9.0, y + lado * 5.0 + 1.5 * sin(t * 1.1 + i))
			var asa := 2.0 + 1.6 * sin(t * 8.0 + i * 1.3 + g)
			var tam := 3.0 + 0.7 * g
			_aves.draw_polyline(PackedVector2Array([p + Vector2(-tam, -asa), p, p + Vector2(tam, -asa)]), Color(0.18, 0.22, 0.32, 0.75), 1.1, true)


# a luz só aparece onde nada da frente a tapa: a Torre e as pedras do pico
func _livre(w: Vector2, v: Rect2) -> bool:
	if not v.has_point(w):
		return false
	if interior.sala != "":
		return not _tapa_lab(w + _desloc)
	var q := w - ORIGEM
	if absf(q.x - PE.x) < (262.0 if q.y < 1500.0 else (300.0 if q.y < 1720.0 else 440.0)) and q.y > 280.0:
		return false
	return main.mountains.code(w.x, w.y) == 0


# cada janela acende na sua hora ao anoitecer e tremula de leve, como vela
func _acesa(i: int, n: float) -> float:
	return smoothstep(0.1, 0.5, n * 1.3 - fmod(i * 0.618, 1.0) * 0.55) * (0.88 + 0.12 * sin(t * (0.8 + fmod(i * 0.37, 1.0) * 1.8) + i))


func _desenha_luzes() -> void:
	var v: Rect2 = _luzes.get_meta("v")
	var n: float = _luzes.get_meta("n")
	var o := _reino.position
	var i := 0
	var pc := Vector2(reino.castelo[0], reino.castelo[1])
	var kc: float = reino.kc
	var kf: float = reino.folha
	for j in reino.janelas:                       # castelo: cada janela com a forma dela
		i += 1
		var r := Rect2(j[0], j[1], j[2], j[3])
		var p := pc + r.get_center() * kc
		if not _livre(o + p, v):
			continue
		var b := _acesa(i, n)
		var s := maxf(r.size.x, r.size.y) * kc * 2.6 + 3.0
		_luzes.draw_texture_rect(_rad, Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(1, 1, 1, 0.26 * b))
		_luzes.draw_texture_rect_region(_janelas, Rect2(pc + r.position * kc, r.size * kc), Rect2(r.position * kf, r.size * kf), Color(1, 1, 1, b))
	for l in reino.luzes:                         # casas: um retângulo pequeno na janela de cada fachada
		i += 1
		var p := Vector2(l[0], l[1])
		if p.y > 335.0 or not _livre(o + p, v):   # abaixo disso as casas ficam debaixo das nuvens
			continue
		var b := _acesa(i, n)
		var s: float = l[2]
		_luzes.draw_texture_rect(_rad, Rect2(p - Vector2(s, s) * 3.0, Vector2(s, s) * 6.0), false, Color(1, 1, 1, 0.22 * b))
		var q := fmod(i * 0.754, 1.0)
		_luzes.draw_rect(Rect2(p - Vector2(s * 0.5, s * 0.7), Vector2(s, s * 1.4)), Color(1.0, 0.56 + 0.14 * q, 0.18 + 0.14 * q, b * 0.92))
	# clarão do castelo e da cidade no ar da noite
	var c := o + Vector2(500, 190) - ORIGEM
	if absf(c.x - PE.x) > 560.0:
		_luzes.draw_texture_rect(_rad, Rect2(250, 95, 500, 215), false, Color(1, 0.9, 0.8, 0.13 * n))
		_luzes.draw_texture_rect(_rad, Rect2(410, 45, 190, 170), false, Color(1, 0.9, 0.8, 0.15 * n))


func _move_fundo(view: Rect2) -> void:
	var c := view.get_center()
	var cy := c.y - ORIGEM.y
	var dx := c.x - ORIGEM.x - 1200.0
	var hz := HORIZONTE + (cy - VISTA) * 0.74 + ORIGEM.y
	_ceu.position = Vector2(view.position.x - 20.0, hz - 2600.0)
	_ceu.scale = Vector2((view.size.x + 40.0) / 4.0, 2620.0 / 512.0)
	_ceu.visible = hz > view.position.y
	_veu.position = view.position - Vector2(8, 8)
	_veu.size = view.size + Vector2(16, 16)
	_veu.visible = main.fire != null and main.fire.tem_luz() and Solar.lighting and float(solar.state.get("nightness", 0.0)) > 0.02
	for f in _fundo:
		var s: Sprite2D = f[0]
		var d: Array = f[2]
		var k: float = d[4]
		var y: float = float(d[1]) + (cy - VISTA) * float(d[3]) + ORIGEM.y
		# quanto mais longe, mais a camada acompanha a câmera (só o resto aparece como movimento)
		var fora: float = dx * (1.0 - float(d[2])) + float(d[6]) - t * float(d[5])
		var h := s.texture.get_height()
		var on := y < view.end.y and (f[1] != null or y + h * k > view.position.y)
		s.visible = on and y + h * k > view.position.y
		if s.visible:
			s.position = Vector2(view.position.x - 8.0, y)
			if d[7] == "fixa":                            # nuvens só do lado leste: abrem a vista do reino a oeste
				s.position.x = c.x + 40.0 - fora
				continue
			if d[0] == "reino":                           # espelhada nas pontas; as peças acompanham
				var lg := float(s.texture.get_width())
				s.region_rect = Rect2(fposmod(fora, lg * 2.0), 0, view.size.x + 16.0, 476)          # daí para baixo as nuvens cobrem
				_reino.position = Vector2(view.position.x - 8.0 - fora, y)
				continue
			s.region_rect = Rect2(fposmod(fora, s.texture.get_width() * k) / k, 2, (view.size.x + 16.0) / k, h - 3)
		if f[1]:
			var p: Polygon2D = f[1]
			p.visible = on
			if on:
				var a := maxf(view.position.y - 4.0, y + h * k - 3.0)
				p.polygon = PackedVector2Array([Vector2(view.position.x - 8, a), Vector2(view.end.x + 8, a), Vector2(view.end.x + 8, maxf(a, view.end.y + 8)), Vector2(view.position.x - 8, maxf(a, view.end.y + 8))])
	var larg := 3400.0
	for f in _fiapos:
		var s: Sprite2D = f[0]
		var par: float = f[3]
		var base: Vector2 = f[1]
		var x := fposmod(base.x + t * float(f[2]) - (c.x - ORIGEM.x) * (1.0 - par), larg) - 1100.0
		if par > 0.0:
			s.position = Vector2(view.position.x + x, base.y + (cy - VISTA) * 0.74 + ORIGEM.y)
		else:
			s.position = Vector2(view.position.x + x, base.y + ORIGEM.y)
	_move_reino(view)
	_estrelas.visible = Solar.lighting and float(solar.state.get("starVisibility", 0.0)) > 0.02 and hz > view.position.y
	if _estrelas.visible:
		_estrelas.position = view.position + _desloc
		_estrelas.set_meta("hz", hz)
		_estrelas.set_meta("v", view)
		_estrelas.queue_redraw()


func _desenha_estrelas() -> void:
	var v: Rect2 = _estrelas.get_meta("v")
	var hz: float = _estrelas.get_meta("hz")
	var a := float(solar.state.get("starVisibility", 0.0))
	for e in _estr:
		var p := Vector2(float(e[0]) * v.size.x, hz - 1250.0 + float(e[1]) * 1050.0 - v.position.y)
		if p.y < 0.0 or p.y > v.size.y:
			continue
		var w := p + v.position - ORIGEM
		if interior.sala != "":
			if _tapa_lab(w + ORIGEM + _desloc):
				continue
		elif absf(w.x - PE.x) < 440.0 and w.y > 280.0:      # atrás da Torre
			continue
		var some := clampf((hz - 200.0 - (p.y + v.position.y)) / 200.0, 0.0, 1.0)
		var b := a * some * (0.55 + 0.45 * sin(t * float(e[4]) + float(e[3])))
		var s: float = float(e[2]) * 2.4
		_estrelas.draw_texture_rect(_floco, Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), false, Color(0.86, 0.92, 1.0, b))


# ---------------------------------------------------------------- Torre e porta dupla
func _canto() -> Vector2:
	return (ORIGEM + PE - Vector2(float(arte.cx), float(arte.base))).round()


func _folha(nome: String, pai: Node, pos: Vector2, dados: Array, quadros: int, z := 0) -> Sprite2D:
	var s := _spr(nome, pai, pos, z)
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, dados[2], dados[3])
	s.set_meta("w", float(dados[2]))
	s.set_meta("h", float(dados[3]))
	s.set_meta("n", quadros)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return s


static func _quadro(s: Sprite2D, k: float) -> void:
	var w: float = s.get_meta("w")
	var q := roundi(k * (int(s.get_meta("n")) - 1))
	s.region_rect = Rect2(q * w, 0, w, s.get_meta("h"))


func _monta_torre() -> void:
	var c := _canto()
	_porta = JSON.parse_string(FileAccess.get_file_as_string("res://data/porta.json"))
	_t_brilho = load("res://assets/torre/porta_brilho.png")
	_t_luz = load("res://assets/torre/porta_luz.png")
	var pp := c + Vector2(_porta.porta[0], _porta.porta[1])
	_dentro = _spr("porta_dentro", _raiz, pp - Vector2(_porta.sobra[0], _porta.sobra[1]), -18)
	_dentro.scale = Vector2(float(_porta.dentro[0]), float(_porta.dentro[1])) / _dentro.texture.get_size()
	_dupla = _spr("porta_folhas", _raiz, pp, -18)
	_dupla.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_dupla.region_enabled = true
	_dupla.scale = Vector2(float(_porta.porta[2]) / float(_porta.folha[0]), float(_porta.porta[3]) / float(_porta.folha[1]))
	_so_pico.append(_dentro)
	_so_pico.append(_dupla)
	_so_pico.append(_spr("torre", _raiz, c, -18))
	_luz_dupla = Sprite2D.new()
	_luz_dupla.texture = _t_luz
	_luz_dupla.centered = false
	_luz_dupla.position = c + Vector2(_porta.luz[0], _porta.luz[1])
	_luz_dupla.z_index = -11
	_luz_dupla.modulate.a = 0.0
	_soma(_luz_dupla)
	_raiz.add_child(_luz_dupla)
	_so_pico.append(_luz_dupla)


# ---------------------------------------------------------------- círculo do teleporte
const MEIO := Vector2(134.6, 143.2)           # meio do piso, em px do mundo (a arte tem 2 pontos por px)
func _monta_portal(pos: Vector2, onde: String, e: float) -> void:
	var chao := _spr("portal", self, pos - MEIO * e, -11)
	chao.scale = Vector2(e, e) * 0.5
	var luz := _luz_portal(self, pos - MEIO * e, 0.0)
	luz.z_index = -10
	luz.scale = Vector2(e, e) * 0.5
	var atras := Node2D.new()                  # as pedras altas do fundo tapam o Jin quando ele passa por trás
	atras.position = pos + Vector2(0, -50 * e)
	atras.scale = Vector2(e, e)
	ysort.add_child(atras)
	var ped := _spr("portal_atras", atras, -MEIO + Vector2(0, 50))
	ped.scale = Vector2(0.5, 0.5)
	var luz2 := _luz_portal(atras, -MEIO + Vector2(0, 50), 1.0)
	luz2.scale = Vector2(0.5, 0.5)
	var noite := _luz_portal(main._glow_layer, pos - MEIO * e, 0.0)     # por cima da escuridão da noite, senão a luz some
	noite.scale = Vector2(e, e) * 0.5
	noite.visible = false
	var frente := Node2D.new()                 # coluna de luz e centelhas, por cima do Jin
	frente.position = pos + Vector2(0, 46 * e)
	frente.scale = Vector2(e, e)
	ysort.add_child(frente)
	var feixe := Sprite2D.new()
	feixe.texture = _feixe()
	feixe.centered = false
	feixe.position = Vector2(-99, -46 - 330)
	feixe.scale = Vector2(3.1, 1.45)
	feixe.modulate.a = 0.0
	_soma(feixe)
	frente.add_child(feixe)
	var po := CPUParticles2D.new()
	po.texture = _floco
	po.amount = 26
	po.lifetime = 2.2
	po.preprocess = 2.0
	po.position = Vector2(0, -46)
	po.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	po.emission_rect_extents = Vector2(72, 38)
	po.gravity = Vector2(0, -26)
	po.initial_velocity_max = 8.0
	po.scale_amount_min = 0.18
	po.scale_amount_max = 0.42
	po.color_ramp = _rampa([Color(0.6, 0.85, 1, 0), Color(0.7, 0.9, 1, 0.95), Color(1, 0.94, 0.75, 0.6), Color(1, 0.94, 0.75, 0)])
	_soma(po)
	frente.add_child(po)
	_portais.append({"pos": pos, "onde": onde, "e": e, "luz": [luz.material, luz2.material], "noite": noite, "feixe": feixe, "po": po, "k": 0.3, "carga": 0.0, "pronto": false, "perto": false, "nos": [chao, atras, luz, frente]})


func _luz_portal(pai: Node, p: Vector2, atras: float) -> Sprite2D:
	var s := _spr("portal_luz", pai, p)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/portal.gdshader")
	m.set_shader_parameter("atras", atras)
	s.material = m
	return s


static func _feixe() -> Texture2D:
	var img := Image.create(64, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		var v := y / 255.0
		var fv := smoothstep(0.0, 0.75, v) * (1.0 - 0.75 * smoothstep(0.90, 1.0, v))
		for x in 64:
			var u := absf(x + 0.5 - 32.0) / 32.0
			var borda := exp(-pow((u - 0.80) / 0.10, 2.0)) * 0.55 + (1.0 - smoothstep(0.55, 0.98, u)) * 0.42
			img.set_pixel(x, y, Color(0.60 + 0.25 * (1.0 - u), 0.84, 1.0, borda * fv))
	return ImageTexture.create_from_image(img)


func _monta_objetos() -> void:
	var i := 0
	for p in ESTANDARTES:
		var n := _objeto("estandarte", ORIGEM + p, 8.0)
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/pano.gdshader")
		m.set_shader_parameter("fase", i * 1.7)
		n.get_child(0).material = m
		_solidos.append([ORIGEM + p + Vector2(0, -8), 20.0, 9.0])
		i += 1
	for p in BRASEIROS:
		var n := _objeto("braseiro", ORIGEM + p, 14.0)
		_solidos.append([ORIGEM + p + Vector2(0, -14), 32.0, 16.0])
		var f := CPUParticles2D.new()
		f.texture = _rad
		f.amount = 16
		f.lifetime = 0.75
		f.preprocess = 0.7
		f.position = Vector2(0, -88)
		f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		f.emission_rect_extents = Vector2(17, 4)
		f.direction = Vector2(0, -1)
		f.spread = 14.0
		f.gravity = Vector2(0, -60)
		f.initial_velocity_min = 22.0
		f.initial_velocity_max = 52.0
		f.scale_amount_min = 0.20
		f.scale_amount_max = 0.36
		f.scale_amount_curve = _curva()
		f.color_ramp = _rampa([Color(1, 0.86, 0.5, 0.0), Color(1, 0.72, 0.34, 0.95), Color(1, 0.4, 0.14, 0.7), Color(0.7, 0.16, 0.06, 0)])
		_soma(f)
		n.add_child(f)
		_chamas.append(ORIGEM + p + Vector2(0, -96))


static func _curva() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0.7))
	c.add_point(Vector2(0.25, 1.0))
	c.add_point(Vector2(1, 0.12))
	return c


static func _rampa(cs: Array) -> Gradient:
	var g := Gradient.new()
	var o := PackedFloat32Array()
	for i in cs.size():
		o.append(float(i) / (cs.size() - 1))
	g.offsets = o
	g.colors = PackedColorArray(cs)
	return g


# objeto do cenário na ordem de desenho do Jin; fundo: quanto a base entra para trás
func _objeto(nome: String, pos: Vector2, _fundo_px: float) -> Node2D:
	var n := Node2D.new()
	n.position = pos + Vector2(0, -minf(_fundo_px, 30.0))
	ysort.add_child(n)
	var s := _spr(nome, n, Vector2.ZERO)
	s.position = Vector2(-s.texture.get_width() / 2.0, -float(s.texture.get_height()) + minf(_fundo_px, 30.0))
	var som := Sprite2D.new()
	som.texture = NightLights._radial(64, [[0.0, Color(0.03, 0.05, 0.08, 0.55)], [0.6, Color(0.03, 0.05, 0.08, 0.3)], [1.0, Color(0.03, 0.05, 0.08, 0)]])
	var l := float(s.texture.get_width())
	som.position = pos + Vector2(6, -8)
	som.scale = Vector2(l * (0.7 if nome == "estandarte" else 1.25) / 64.0, l * (0.22 if nome == "estandarte" else 0.42) / 64.0)
	som.z_index = -11
	_raiz.add_child(som)
	_so_pico.append(som)
	n.visible = false
	_objs.append(n)
	return n


var _objs: Array = []


# ---------------------------------------------------------------- tela: neve, clarão da passagem e o nome do lugar
func _monta_tela() -> void:
	var cn := CanvasLayer.new()
	cn.layer = 3
	add_child(cn)
	_neve = Node2D.new()
	_neve.visible = false
	_neve.draw.connect(_desenha_neve)
	cn.add_child(_neve)
	for i in 110:
		_flocos.append([randf(), randf(), randf_range(0.5, 1.0), randf() * TAU, randf_range(0.7, 1.3)])
	_tela = CanvasLayer.new()
	_tela.layer = 8
	add_child(_tela)
	_camada = CanvasLayer.new()               # a escolha do portal, na resolução do aparelho, junto da interface
	_camada.layer = 11
	_branco = ColorRect.new()
	_branco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_branco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_branco.color = Color(1, 0.99, 0.95, 0)
	_tela.add_child(_branco)
	var fonte: Font = load("res://assets/menu/gaia.woff2")
	_titulo = _rotulo(fonte, 40, 0.27)
	_titulo.text = "Torre Ancestral"
	_sub = _rotulo(fonte, 15, 0.42)
	_sub.text = "3.401 metros acima do mar de Gaia"
	_dica = _rotulo(fonte, 13, 0.89)
	_dica.text = "Toque na tela para pular"


var _camada: CanvasLayer
# no jogo inteiro a interface só entra na árvore no fim da montagem, fora do mundo (que não recebe toque): a camada vai para junto dela na hora de abrir
func _poe_camada() -> void:
	var pai: Node = main.hud_node.get_parent()
	if _camada.get_parent() == pai:
		return
	if _camada.get_parent():
		_camada.get_parent().remove_child(_camada)
	pai.add_child(_camada)


func _exit_tree() -> void:
	if is_instance_valid(_camada):
		_camada.queue_free()


func _rotulo(fonte: Font, tam: int, y: float) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", fonte)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color("#fbeecb"))
	l.add_theme_color_override("font_outline_color", Color(0.09, 0.08, 0.13, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_right = 1.0
	l.anchor_top = y
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.modulate.a = 0.0
	_tela.add_child(l)
	return l


func _desenha_neve() -> void:
	var v: Rect2 = main._view_rect()
	var z: float = main.atmosphere.cam_zoom
	var py := player.global_position.y - ORIGEM.y
	var forca := clampf(1.0 - (py - 2400.0) / 900.0, 0.22, 1.0)       # neva forte perto da Torre, quase nada no jardim
	var noite := float(solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
	var cor := Color(1, 1, 1).lerp(Color(0.52, 0.60, 0.80), noite * 0.8)
	var vento := 40.0 + solar.wind_speed * 1.6
	var n := int(_flocos.size() * forca * (0.5 if (main.game and main.game.adaptive_low) else 1.0))
	for i in n:
		var f: Array = _flocos[i]
		var pr: float = f[2]
		var x := fposmod(float(f[0]) * (v.size.x + 60.0) + t * vento * pr + sin(t * 1.3 * float(f[4]) + float(f[3])) * 16.0 - v.position.x * pr, v.size.x + 60.0) - 30.0
		var y := fposmod(float(f[1]) * (v.size.y + 60.0) + t * 62.0 * pr * float(f[4]) - v.position.y * pr, v.size.y + 60.0) - 30.0
		var s := (3.0 + 5.0 * pr) * z
		_neve.draw_texture_rect(_floco, Rect2(Vector2(x, y) * z - Vector2(s, s) / 2.0, Vector2(s, s)), false, Color(cor.r, cor.g, cor.b, 0.35 + 0.5 * pr))


# plantas e capim não nascem dentro do círculo de nenhum portal
static func no_circulo(p: Vector2) -> bool:
	for k in PORTAIS:
		var d: Vector2 = (p - PORTAIS[k][0]) / (Vector2(168, 103) * float(PORTAIS[k][1]))
		if d.length_squared() < 1.0:
			return true
	return false


# ---------------------------------------------------------------- colisão
func blocked_at(px: float, py: float) -> bool:
	for b in _portais:
		var d: Vector2 = (Vector2(px, py) - b.pos) / float(b.e)
		if absf(d.x) > 135.0 or absf(d.y) > 84.0:
			continue
		var q := Vector2(d.x, d.y / CK).length()
		if q > 87.0 and q < 130.0 and not (d.y > 0.0 and absf(d.x + 4.0) < 32.0):     # anel de pedras, com a entrada na frente
			return true
	if px < ORIGEM.x:
		return interior.catarata.bate_trilha(px, py) or interior.cidade.bate_placa(px, py)
	if interior.sala != "":
		return interior.blocked_at(px, py)
	for s in _solidos:
		var q := (Vector2(px, py) - (s[0] as Vector2)) / Vector2(float(s[1]) + 7.0, float(s[2]) + 3.0)
		if q.length_squared() < 1.0:
			return true
	return false


# ---------------------------------------------------------------- passagem
func viaja(para_o_pico: bool) -> void:
	leva("pico" if para_o_pico else "bosque")


func leva(destino: String) -> void:
	if not _viagem.is_empty():
		return
	player.special = true
	_viagem = {"t": 0.0, "fase": 0, "destino": destino, "pico": destino == "pico"}
	_arquivo("portalOpen", 0.9)


# dentro do círculo, carregado: os outros portais aparecem para escolher
var _escolha: Control
func _abre_escolha(b: Dictionary) -> void:
	player.special = true
	main.hud_node.visible = false
	var c: Control = Escolha.new()
	for k in PORTAIS:
		if k != b.onde:
			c.destinos.append([k, PORTAIS[k][2], PORTAIS[k][3]])
	c.escolheu.connect(func(id: String):
		_escolha = null
		main.hud_node.visible = true
		b.pronto = false                      # para abrir de novo é preciso sair do círculo e voltar
		if id == "":
			player.special = false
			_arquivo("portalClose", 0.5)
		else:
			leva(id))
	_escolha = c
	_poe_camada()
	_camada.add_child(c)
	_tom(440.0, 660.0, 0.8, 0.04)


# em que região fica o portal: só o da região do Jin existe na tela
func _portal_aqui(onde: String) -> bool:
	if onde == "pico":
		return ativo and interior.sala == ""
	return interior.sala == "reino" if onde == "reino" else not ativo


func sincroniza() -> void:
	var s := Interior.sala_em(player.global_position)
	_liga(s != "" or AREA.has_point(player.global_position))
	interior.poe(s)
	_pronta = false


# o que se vê do pico: tudo lá fora, só a paisagem na cúpula do laboratório, nada no salão
func _cena(s: String) -> void:
	_raiz.visible = ativo and not s in ["salao", "jardim", "catarata", "caverna", "reino", "loja", "cabana"] and not s.begins_with("gruta")
	for n in _so_pico:
		n.visible = s == ""
	for n in _objs:
		n.visible = ativo and s == ""
	_neve.visible = ativo and s == ""
	_estrelas.visible = false
	_luzes.visible = false
	_desloc = Interior.LAB - (ORIGEM + Vector2(427, 1570)) if s == "lab" else (Interior.COLINA - (ORIGEM + Vector2(402, 1010)) if s == "colina" else Vector2.ZERO)
	_raiz.position = _desloc
	main.night_lights.pico(ativo and s == "", AREA)
	_no_mirante = false
	_cam = Vector2.ZERO
	if s == "" and ativo:
		player.poe_area(AREA)
		main.mountains.level = 0
		main.mountains.level_update()


# dentro da cúpula: a mureta, o piso e o Jin tapam as luzes e estrelas lá de fora
func _tapa_lab(w: Vector2) -> bool:
	var j := w - player.global_position
	if absf(j.x) < 26.0 and j.y < 4.0 and j.y > -108.0:
		return true
	if interior.sala == "colina":
		var c := Interior.na_arte("colina", w)
		return c.y > interior.jardim.contorno(c.x) - 6.0
	var q := Interior.na_arte("lab", w)
	var g := (q.x - 1288.5) / 1295.0             # terraço e guarda-corpo em volta
	if absf(g) < 1.0 and q.y > 846.0 - 611.0 * sqrt(1.0 - g * g):
		return true
	var x := (q.x - 1288.0) / 1089.0
	if absf(x) >= 1.0:
		return false
	var r := sqrt(1.0 - x * x)
	return q.y > 850.0 - 567.0 * r


# altura do horizonte da paisagem na tela (mundo), com ela emprestada para a colina
func horizonte(view: Rect2) -> float:
	return HORIZONTE + (view.get_center().y - _desloc.y - ORIGEM.y - VISTA) * 0.74 + ORIGEM.y + _desloc.y


func soleira() -> Vector2:
	var c := _canto()
	return Vector2(c.x + float(arte.cx), c.y + float(arte.soleira))


func _liga(sim: bool) -> void:
	if ativo == sim and _raiz.visible == sim:
		return
	ativo = sim
	if not sim:
		interior.poe("")
	_raiz.visible = sim
	for n in _objs:
		n.visible = sim
	_neve.visible = sim
	_estrelas.visible = false
	main.troca_regiao(sim)
	main.night_lights.pico(sim, AREA)
	_no_mirante = false
	_cam = Vector2.ZERO
	player.cam_extra = Vector2.ZERO


func _poe_jin(p: Vector2) -> void:
	player.global_position = p
	player.dir = 4
	player._request_idle(4)
	player.knock = null
	player._cam.reset_smoothing()


func _anda_viagem(dt: float) -> void:
	_viagem.t += dt
	var v: float = _viagem.t
	match int(_viagem.fase):
		0:
			_branco.color.a = smoothstep(0.0, 0.5, v)
			if v >= 0.56:
				var pico: bool = _viagem.pico
				_poe_jin(PORTAIS[_viagem.destino][0])
				sincroniza()
				if not ativo:
					main.mountains.level = 0           # o morrinho e o recanto ficam em patamares diferentes
					main.mountains.level_update()
				player._cam.reset_smoothing()
				_viagem.fase = 1
				_viagem.t = 0.0
				for b in _portais:
					b.pronto = false                      # só volta a funcionar depois que o Jin sair do círculo
					b.carga = 0.0
				if pico:                                  # a apresentação passa em toda chegada; um toque pula
					_cine = 0.0
					_pulo = -1.0
					_pedido = false
					main.hud_node.visible = false
					player.cam_extra = _cam_cine(0.0)
		1:
			_branco.color.a = 1.0
			var veio: bool = (interior.cidade.progresso(main._view_rect()) >= 1.0 or v > 12.0) if _viagem.destino == "reino" else (main.ground_progress() >= 1.0 or v > 4.0)
			if v > 0.25 and veio:
				_viagem.fase = 2
				_viagem.t = 0.0
				_arquivo("portalClose", 0.7)
		2:
			_branco.color.a = 1.0 - smoothstep(0.0, 0.8, v)
			if v >= 0.8:
				_branco.color.a = 0.0
				var chegou: String = _viagem.destino
				_viagem = {}
				if _cine < 0.0:
					player.special = false
				if chegou == "reino":
					interior._apresenta()


func _grava() -> void:
	var f := FileAccess.open(FOLHA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_vista))


var _tw: Tween
func _mostra_nome(a := "Torre Ancestral", b := "3.401 metros acima do mar de Gaia") -> void:
	_titulo.text = a
	_sub.text = b
	if _tw:
		_tw.kill()
	var tw := create_tween()
	_tw = tw
	tw.tween_interval(0.8)
	tw.tween_property(_titulo, "modulate:a", 1.0, 0.9)
	tw.parallel().tween_property(_sub, "modulate:a", 1.0, 1.4)
	tw.tween_interval(2.0)
	tw.tween_property(_titulo, "modulate:a", 0.0, 1.0)
	tw.parallel().tween_property(_sub, "modulate:a", 0.0, 1.0)


# chegada: a câmera começa na cúpula e desce a Torre inteira até o Jin; um toque pula
const CINE := 9.0
func _cam_cine(v: float) -> Vector2:
	var k := smoothstep(1.6, CINE - 0.6, v)
	var alvo := ORIGEM + Vector2(PE.x, 620.0)
	return (alvo - player.global_position) * Vector2(1.0 - smoothstep(4.2, CINE - 0.6, v), 1.0 - k)


# o mundo roda numa SubViewport que não recebe toques: quem avisa é a interface (hud.toque_na_cena)
func _toque() -> bool:
	if _cine < 0.0 or not _viagem.is_empty():
		return false
	_pedido = true
	return true


# o toque leva a câmera direto ao Jin, num deslize curto, e apaga o título
const PULO := 0.55
var _pedido := false
var _pulo := -1.0
var _pulo_de := Vector2.ZERO
func _pula() -> void:
	_pulo = 0.0
	_pulo_de = player.cam_extra
	if _tw:
		_tw.kill()
	_tw = create_tween()
	for l in [_titulo, _sub, _dica]:
		_tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35)


# ---------------------------------------------------------------- quadro
func update(view: Rect2, dt: float) -> void:
	t += dt
	var p := player.global_position
	for b in _portais:
		var aqui := _portal_aqui(b.onde)
		for n in b.nos:
			n.visible = aqui
		var esc := float(solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
		b.noite.visible = aqui and esc > 0.03
		if not aqui:
			continue
		var d: Vector2 = (p - b.pos) / float(b.e)
		var q := Vector2(d.x, d.y / CK).length()
		if q > 64.0:
			b.pronto = true
		var perto := q < 210.0
		if perto and not b.perto and _viagem.is_empty():
			_tom(392.0, 523.0, 0.9, 0.035)
		b.perto = perto
		var dentro: bool = q < 40.0 and b.pronto and _viagem.is_empty() and _escolha == null and not player.special and player.jump_z <= 0.0
		if dentro and float(b.carga) == 0.0:
			_tom(330.0, 990.0, 1.0, 0.06)
			_tom(495.0, 1485.0, 1.0, 0.03)
		b.carga = minf(1.0, float(b.carga) + dt / 1.05) if (dentro or _escolha != null or not _viagem.is_empty()) else maxf(0.0, float(b.carga) - dt / 0.5)
		var alvo := 1.0 if float(b.carga) > 0.0 else (0.72 if perto else 0.38)
		b.k = lerpf(float(b.k), alvo, 1.0 - exp(-dt * 3.0))
		for mt in b.luz:
			mt.set_shader_parameter("k", b.k)
			mt.set_shader_parameter("carga", smoothstep(0.0, 1.0, b.carga))
		var c: float = smoothstep(0.0, 1.0, b.carga)
		b.noite.material.set_shader_parameter("cut", 1.0 if d.y > -50.0 else 0.0)      # atrás das pedras altas, quem tapa são elas
		b.noite.material.set_shader_parameter("jin_luz", (1.0 - smoothstep(70.0, 175.0, q)) * (1.25 + 0.45 * c))
		b.noite.material.set_shader_parameter("k", float(b.k) * esc * 0.85)
		b.noite.material.set_shader_parameter("carga", c)
		b.feixe.modulate.a = 0.80 * c
		b.po.speed_scale = 0.6 + 1.6 * c
		b.po.modulate.a = float(b.k)
		if dentro and float(b.carga) >= 1.0:
			_abre_escolha(b)
	if not _viagem.is_empty():
		_anda_viagem(dt)
	if not ativo:
		interior.catarata.no_bosque(view, dt)
		interior.cidade.no_bosque(dt)
		interior.gruta.no_bosque()
		if not interior._passa.is_empty():
			interior._anda_passagem(dt)
		return
	interior.update(view, dt)
	p = player.global_position                # pode ter acabado de sair da Torre
	if interior.sala != "":
		if interior.sala == "lab" or interior.sala == "colina":
			_move_fundo(Rect2(view.position - _desloc, view.size))
		return
	if _cine >= 0.0:
		var antes := _cine
		_cine += dt
		player.cam_extra = _cam_cine(_cine)
		if antes < 1.0 and _cine >= 1.0 and not _pedido:
			_mostra_nome()
		if _pedido and _pulo < 0.0 and _viagem.is_empty():
			_pula()
		if _pulo >= 0.0:
			_pulo += dt
			player.cam_extra = _pulo_de * (1.0 - smoothstep(0.0, PULO, _pulo))
			if _pulo >= PULO:
				_cine = CINE
		else:
			_dica.modulate.a = smoothstep(1.4, 2.2, _cine) * (1.0 - smoothstep(CINE - 1.6, CINE - 0.8, _cine)) * (0.62 + 0.14 * sin(t * 2.6))
		if _cine >= CINE:
			_dica.modulate.a = 0.0
			_pulo = -1.0
			_cine = -1.0
			_cam = Vector2.ZERO
			player.cam_extra = Vector2.ZERO
			player.special = false
			main.hud_node.visible = true
	else:
		_camera(p - ORIGEM, dt)
	_porta_dupla(p, dt)
	_move_fundo(view)
	_neve.queue_redraw()


# no mirante a câmera olha para o oeste e o noroeste; junto da Torre ela sobe para mostrar a altura
func _camera(q: Vector2, dt: float) -> void:
	var alvo := Vector2.ZERO
	if main.mountains.level == 3:
		var w := 1.0 - smoothstep(1180.0, 1720.0, q.x)
		alvo += Vector2(-250, -195) * w
		alvo += Vector2(0, -105) * (1.0 - smoothstep(300.0, 620.0, absf(q.x - PE.x)))
		if w > 0.65 and not _no_mirante:
			_no_mirante = true
			_fala_mirante()
		elif w < 0.3:
			_no_mirante = false
	else:
		_no_mirante = false
	_cam = _cam.lerp(alvo, 1.0 - exp(-dt * 1.7))
	player.cam_extra = _cam


# na primeira vez, a apresentação do reino; depois, uma frase do Jin conforme a hora, sem repetir a anterior
func _fala_mirante() -> void:
	if not _vista.has("mirante"):
		_vista["mirante"] = true
		_grava()
		main.hud_node.toast("Lá embaixo, entre as nuvens, está o reino nobre de Gaia.")
		return
	var hora := "dia"
	if float(solar.state.get("nightness", 0.0)) > 0.55:
		hora = "noite"
	elif float(solar.state.get("warmOpacity", 0.0)) > 0.04 and float(solar.state.get("progress", 0.0)) > 0.5:
		hora = "tarde"
	var l: Array = FRASES[hora]
	var i := randi() % l.size()
	if hash(l[i]) == _frase:
		i = (i + 1) % l.size()
	_frase = hash(l[i])
	main.hud_node.toast(l[i])


# não há chão aqui: só a paisagem, muito abaixo
func vazio(x: float, y: float) -> bool:
	return ativo and interior.sala == "" and main.mountains.code(x, y) == 0


func _solta_guia() -> void:
	_entrando = -1.0
	_pronta = false
	player.guia = Vector2.ZERO


# quadro da porta na folha (várias colunas)
func _recorte(tam: Array) -> Rect2:
	var q := roundi(smoothstep(0.0, 1.0, _k_dupla) * (int(_porta.quadros) - 1))
	var col := int(_porta.colunas)
	return Rect2((q % col) * float(tam[0]), (q / col) * float(tam[1]), tam[0], tam[1])


func _tremor() -> float:
	return sin(t * 8.0) * sin(t * 5.3)


func _porta_dupla(p: Vector2, dt: float) -> void:
	var c := _canto()
	var sol := Vector2(c.x + float(arte.cx), c.y + float(arte.soleira))
	var d := p - sol
	var perto := absf(d.x) < 130.0 and d.y > -10.0 and d.y < 175.0
	if perto != _alvo_dupla:
		_alvo_dupla = perto
		_range(perto)
	_k_dupla = move_toward(_k_dupla, 1.0 if perto else 0.0, dt / 0.95)
	var noite := float(solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
	_dupla.region_rect = _recorte(_porta.folha)
	var pp := c + Vector2(_porta.porta[0], _porta.porta[1]) - Vector2(_porta.sobra[0], _porta.sobra[1])
	_dentro.position = pp + Vector2(clampf(d.x * 0.06, -9.0, 9.0), clampf((d.y - 60.0) * 0.035, -5.0, 5.0)) * (1.0 - noite)
	_luz_dupla.modulate.a = smoothstep(0.0, 1.0, _k_dupla) * (0.16 + 0.02 * _tremor()) * (1.0 - noite)
	if not perto:
		_pronta = true
	# aberta por inteiro, o Jin entra andando sozinho; basta puxar o direcional para trás para desistir
	if _entrando >= 0.0:
		_entrando += dt
		var fim: bool = d.y < 6.0 or _entrando > 1.5 or (_entrando > 0.25 and not player.moving)
		player.guia = Vector2.ZERO if fim else Vector2(clampf(-d.x / 40.0, -0.6, 0.6), -1.0).normalized() * 0.8
		if main.hud_node.stick_vector.y > 0.35:
			_solta_guia()
		elif fim:
			_solta_guia()
			interior.entra()
	elif _pronta and _k_dupla >= 1.0 and absf(d.x) < 78.0 and d.y < 150.0 and not player.special and player.jump_z <= 0.0 and main.hud_node.stick_vector.y < 0.35:
		_entrando = 0.0
	if _k_dupla > 0.95 and (d.y < 14.0 or (d.y < 75.0 and not player.moving)) and absf(d.x) < 60.0 and main.hud_node.stick_vector.y < -0.4 and not player.special:
		interior.entra()


# ---------------------------------------------------------------- luz da noite (NightLights.providers)
func night_lights_draw(nl: NightLights, night: float, clock: float) -> void:
	if night < 0.03 or not Solar.lighting:
		return
	for b in _portais:
		if (b.onde == "pico") == ativo:
			var o: Vector2 = b.pos + Vector2(0, -20)
			var R := 170.0 + 90.0 * float(b.carga)
			nl.add_light(_clara, Rect2(o.x - R, o.y - R * 0.75, R * 2, R * 1.5), night * (0.42 * float(b.k) + 0.35 * float(b.carga)), player.global_position.y > float(b.pos.y) - 50.0 * float(b.e))
	if not ativo or interior.sala != "":
		return
	var c := _canto()
	var i := 0
	for j in arte.janelas:
		var r: float = float(j[2]) * 2.5
		var a := 0.62 + 0.07 * sin(clock * 1.7 + i * 2.1) + 0.04 * sin(clock * 5.3 + i)
		nl.add_light(_rad, Rect2(c.x + float(j[0]) - r, c.y + float(j[1]) - r, r * 2, r * 2), night * a, true)
		var r2: float = float(j[2]) * 0.95
		nl.add_light(_rad, Rect2(c.x + float(j[0]) - r2, c.y + float(j[1]) - r2, r2 * 2, r2 * 2), night * 0.8, true)
		i += 1
	var cu: Array = arte.cupula
	nl.add_light(_rad, Rect2(c.x + float(cu[0]) - 250, c.y + float(cu[1]) - 215, 500, 430), night * 0.42, true)
	nl.so_chao = true
	for f in _chamas:
		var fl := 1.0 + 0.06 * sin(clock * 11.0 + f.x) + 0.05 * sin(clock * 7.1)
		nl.add_light(_rad, Rect2(f.x - 170 * fl, f.y - 110 * fl, 340 * fl, 300 * fl), night * 0.62)
		nl.add_light(_rad, Rect2(f.x - 34, f.y - 44, 68, 78), night * 0.75)
	nl.so_chao = false
	if _k_dupla > 0.0:                        # o salão aceso: aparece no vão e clareia a pedra e os degraus, por trás do Jin
		var k := smoothstep(0.0, 1.0, _k_dupla)
		var f := 0.94 + 0.05 * _tremor()
		nl.add_region(_t_brilho, _recorte(_porta.brilho), Rect2(c.x + float(_porta.porta[0]), c.y + float(_porta.porta[1]), _porta.porta[2], _porta.porta[3]), night * f, true)
		nl.add_light(_t_luz, Rect2(c.x + float(_porta.luz[0]), c.y + float(_porta.luz[1]), _porta.luz[2], _porta.luz[3]), night * k * f * 0.95, true)
		var j := player.global_position
		var pj := 1.0 - smoothstep(20.0, 190.0, j.distance_to(soleira()))
		nl.add_light(_rad, Rect2(j.x - 46, j.y - 104, 92, 118), night * k * pj * 0.42)


# ---------------------------------------------------------------- som
func _arquivo(g: String, v: float) -> void:
	if GameAudio.current:
		GameAudio.current.file(g, v, 1.0)


func _tom(a: float, b: float, dur: float, vol: float) -> void:
	if GameAudio.current:
		GameAudio.current.tone(a, b, dur, vol, "sine")


# madeira pesada: rangido grave da dobradiça e a batida no fim
func _range(abre: bool) -> void:
	var au := GameAudio.current
	if au == null:
		return
	au.tone(92.0 if abre else 120.0, 138.0 if abre else 84.0, 0.75, 0.05, "sawtooth")
	au.hit(0.8, 0.09, 420.0, 190.0, 3.0, "bandpass")
	au._later(0.85, func(): au.hit(0.28, 0.20 if abre else 0.32, 190.0, 55.0, 1.0, "lowpass"))
