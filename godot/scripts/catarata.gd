class_name Catarata
extends Node
# A Catarata de Cristal (livro: o riacho cristalino, perto de onde o Jin foi encontrado) e a caverna atrás da queda. As salas "catarata" e
# "caverna" são do Interior (interior.gd), que cuida da troca, da colisão das peças e das falas. No Bosque, uma trilha de cristais sai da
# beira do lago, desce rente ao paredão e passa pelo vão do leste (no_bosque). Arte: tools/arte_catarata.py.

const CHEGA := Vector2(330, 1262)              # começo da trilha, na arte da catarata
const BOCA := Vector2(848, 612)               # boca da caverna
const DENTRO := Vector2(420, 900)             # onde ele aparece dentro da caverna
const QUEDA := Vector2(1300, 690)             # onde a água bate
const SAIDA := Vector2(8925, 2960)            # volta para o Bosque
# por onde se anda (arte): a margem esquerda com a trilha, a ponte e a clareira
const MARGEM := [Vector2(-60, 800), Vector2(20, 806), Vector2(130, 836), Vector2(250, 800), Vector2(396, 742), Vector2(470, 690), Vector2(560, 694), Vector2(650, 676), Vector2(742, 646), Vector2(790, 612), Vector2(796, 596), Vector2(896, 590), Vector2(916, 616), Vector2(938, 646), Vector2(884, 680), Vector2(800, 712), Vector2(700, 742), Vector2(676, 770), Vector2(660, 800),
	Vector2(570, 850), Vector2(538, 900), Vector2(552, 950), Vector2(600, 1000), Vector2(690, 1030), Vector2(712, 1082), Vector2(752, 1120), Vector2(880, 1152), Vector2(1010, 1178), Vector2(1180, 1192), Vector2(1330, 1178), Vector2(1440, 1172), Vector2(1580, 1200), Vector2(1622, 1246), Vector2(1660, 1326), Vector2(1700, 1390), Vector2(1712, 1420),
	Vector2(1150, 1418), Vector2(700, 1396), Vector2(560, 1376), Vector2(420, 1378), Vector2(230, 1424), Vector2(-60, 1440)]
const PONTE := [Vector2(1580, 1254), Vector2(1926, 1206), Vector2(1986, 1272), Vector2(1640, 1326)]
const CLAREIRA := [Vector2(1900, 1204), Vector2(1840, 1150), Vector2(1828, 1104), Vector2(1850, 1070), Vector2(1960, 1014), Vector2(2060, 950), Vector2(2092, 890), Vector2(2060, 850), Vector2(1960, 796), Vector2(1950, 746), Vector2(1850, 706), Vector2(1880, 686), Vector2(2010, 694), Vector2(2100, 716), Vector2(2130, 780), Vector2(2260, 800), Vector2(2300, 856), Vector2(2440, 850), Vector2(2560, 850), Vector2(2560, 1400),
	Vector2(2160, 1420), Vector2(2080, 1380), Vector2(1984, 1310), Vector2(1960, 1284), Vector2(1930, 1240)]
const CHAO := [Vector2(230, 840), Vector2(330, 822), Vector2(500, 800), Vector2(510, 720), Vector2(560, 640), Vector2(720, 548), Vector2(960, 510), Vector2(1036, 560), Vector2(1050, 640), Vector2(1180, 676), Vector2(1400, 676), Vector2(1530, 640), Vector2(1560, 560), Vector2(1640, 524), Vector2(1880, 530), Vector2(1912, 610), Vector2(2060, 646), Vector2(2150, 650), Vector2(2150, 770), Vector2(2300, 812), Vector2(2360, 880),
	Vector2(2310, 1060), Vector2(2300, 1190), Vector2(2190, 1230), Vector2(2060, 1330), Vector2(1840, 1390), Vector2(760, 1390), Vector2(650, 1300), Vector2(400, 1262), Vector2(350, 1180), Vector2(350, 1046), Vector2(230, 990)]
# peças soltas: [nome, base na arte, px do mundo por px da peça, raios da colisão (mundo; 0 = não bate), balança, espelhada, fala]
const PECAS := {"catarata": [
	["samambaia", Vector2(262, 1010), 0.19, 0.0, 0.0, true, false, ""], ["samambaia", Vector2(1010, 1408), 0.22, 0.0, 0.0, true, true, ""], ["samambaia", Vector2(2210, 846), 0.18, 0.0, 0.0, true, false, ""],
	["moita", Vector2(2478, 1120), 0.24, 42.0, 14.0, true, false, ""], ["moita", Vector2(2160, 1330), 0.20, 36.0, 12.0, true, true, ""], ["moita", Vector2(210, 938), 0.20, 36.0, 12.0, true, false, ""], ["samambaia", Vector2(1546, 1226), 0.19, 0.0, 0.0, true, false, ""],
	["samambaia", Vector2(262, 716), 0.17, 0.0, 0.0, true, true, ""], ["moita", Vector2(428, 688), 0.17, 0.0, 0.0, true, false, ""], ["samambaia", Vector2(556, 652), 0.17, 0.0, 0.0, true, false, ""], ["samambaia", Vector2(752, 640), 0.12, 0.0, 0.0, true, true, ""],
	["samambaia", Vector2(1928, 640), 0.19, 0.0, 0.0, true, false, ""], ["moita", Vector2(2104, 676), 0.18, 0.0, 0.0, true, true, ""], ["samambaia", Vector2(2372, 712), 0.20, 0.0, 0.0, true, true, ""], ["moita", Vector2(2344, 744), 0.15, 0.0, 0.0, true, false, ""],
	["samambaia", Vector2(14, 742), 0.20, 0.0, 0.0, true, false, ""], ["samambaia", Vector2(2566, 772), 0.18, 0.0, 0.0, true, true, ""], ["samambaia", Vector2(1718, 668), 0.13, 0.0, 0.0, true, true, ""]],
	"caverna": [["rocha_c", Vector2(812, 1330), 0.72, 46.0, 15.0, false, false, ""]]}
# pedaços da pintura na ordem do Jin: raios da colisão (mundo) e fala
const PEDACOS := {"catarata": {"c1": [44.0, 13.0, "O cristal está frio como gelo, mas dentro dele algo pulsa."], "c2": [38.0, 11.0, ""], "c3": [44.0, 13.0, ""]},
	"caverna": {"c1": [58.0, 13.0, ""], "c2": [48.0, 13.0, ""], "c3": [54.0, 13.0, ""]}}
# pinheiros do jogo (main.arvore): [arte, pé na arte, altura no mundo, variante da silhueta]
const PINHEIROS := [["pinheiro_neve", Vector2(42, 1184), 470.0, 0], ["pinheiro_fino_neve", Vector2(318, 1530), 440.0, 2], ["pinheiro_neve", Vector2(2408, 1556), 440.0, 0],
	["pinheiro_fino_neve", Vector2(2566, 1420), 470.0, 2], ["pinheiro_fino_neve", Vector2(498, 742), 300.0, 2], ["pinheiro_neve", Vector2(2540, 940), 360.0, 0], ["pinheiro_fino_neve", Vector2(2420, 896), 330.0, 2]]
const ALTAR := Vector2(1285, 560)
const POCO := [Vector2(1725, 852), 300.0, 140.0]
# a trilha no Bosque: [cristal, lugar, tamanho]
const TRILHA := [["p", Vector2(7900, 1010), 0.20], ["p", Vector2(7858, 1290), 0.24], ["f", Vector2(7744, 1694), 0.26], ["p", Vector2(7862, 2004), 0.28], ["m", Vector2(7756, 2336), 0.26], ["p", Vector2(7806, 2606), 0.30], ["m", Vector2(8060, 2850), 0.32], ["f", Vector2(8330, 3090), 0.36], ["m", Vector2(8600, 2862), 0.36], ["g", Vector2(8890, 3120), 0.40], ["g", Vector2(8984, 2812), 0.44]]

# o tronco é deitado na diagonal: seis fatias, cada uma com o próprio pé, para o Jin passar por trás ou pela frente sem atravessar
const TRONCO := [Vector2(1160, 1416), 0.30, [530, 532, 490, 440, 404, 365]]
# pedras baixas da pintura da caverna: [meio da base, raios]
const BAIXAS := [[Vector2(537, 1232), 27.0, 9.0], [Vector2(1755, 1256), 30.0, 9.0], [Vector2(442, 790), 32.0, 10.0], [Vector2(2054, 1238), 14.0, 6.0]]
const BACIA := [Vector2(230, 850), Vector2(330, 815), Vector2(430, 830), Vector2(480, 872), Vector2(430, 936), Vector2(330, 976), Vector2(230, 985)]

# regato: a água que desce na boca da caverna e escorre até o lago
const REGATO := [Vector2(803, 612), Vector2(798, 622), Vector2(808, 640), Vector2(806, 662), Vector2(812, 680), Vector2(827, 694), Vector2(931, 690), Vector2(937, 670), Vector2(935, 655), Vector2(924, 645), Vector2(911, 632), Vector2(902, 612)]
const CORTINA_Y := 620.0

var _cortina: ShaderMaterial
var _resp: CPUParticles2D                     # respingo de quem atravessa a cortina
var _antes := Vector2.ZERO
var capim: TallGrass
var lembranca: Lembranca
var _ondas: Array = []                        # [ponto na arte, idade, força]
var _onda_p := Vector2.INF
var _gota := 1.5
var it: Interior
var arte: Dictionary
var t := 0.0
var _agua: Array = []                         # materiais da água
var _brisa: ShaderMaterial
var _pocas: Array = []
var _abriu := false
var _tluz := {}                               # guardadas aqui: textura solta some antes de ser desenhada
var _po := {}                                 # partículas de luz de cada sala
var _nevoa: Array = []
var _bruma: Array = []                        # névoa no vão do Bosque
var _pedras: Array = []                       # cristais da trilha
var _lume: Node2D
var _tras: Node2D                             # brilho dos cristais atrás do Jin (recortado por ele)
var _olhar := -1.0
var _aviso := false


func monta() -> void:
	arte = JSON.parse_string(FileAccess.get_file_as_string("res://data/catarata_arte.json"))
	for p in arte.caverna.pocas:
		_pocas.append(PackedVector2Array(p.map(func(c): return Vector2(c[0], c[1]))))
	_brisa = ShaderMaterial.new()
	_brisa.shader = load("res://scripts/brisa.gdshader")
	_brisa.set_shader_parameter("forca", 0.45)
	for s in ["catarata", "caverna"]:
		_monta_sala(s)
		await it.main._respira()
	_monta_capim()
	_monta_ar()
	_monta_trilha()
	lembranca = Lembranca.new()
	lembranca.cat = self
	add_child(lembranca)
	lembranca.monta()


# o capim alto e as plantas do Bosque, nos lugares que tools/arte_catarata_chao.py sorteou
func _monta_capim() -> void:
	capim = TallGrass.new()
	capim.arquivo = "res://data/catarata_capim.json"
	capim.ysort = it.ysort
	capim.player = it.player
	add_child(capim)
	for p in JSON.parse_string(FileAccess.get_file_as_string(capim.arquivo)).plantas:
		var s: Sprite2D = it.main._make_plant(p)
		s.visible = false
		it._salas.catarata[1].append(s)


func _tex(n: String) -> Texture2D:
	return load("res://assets/catarata/%s.png" % n)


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


func _monta_sala(s: String) -> void:
	_tluz[s] = _tex(s + "_luz")
	var r: Node2D = it._salas[s][0]
	var e: float = Interior.SALAS[s][1]
	_spr(s, r, Interior.SALAS[s][0], e / 1.5, -18)
	if s == "catarata":
		var ch := _spr("catarata_chao", r, Interior.SALAS[s][0], 1.0, -15)      # a mesma receita do chão do Bosque
		ch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for n in arte[s].pedras:
			var i: Dictionary = arte[s].pedras[n]
			var b := Interior.mundo(s, Vector2(i.base[0], i.base[1]))
			var ry := float(i.r[1])
			var no := _no(s, b - Vector2(0, ry))
			var sp := _spr("catarata_" + str(n), no, Interior.mundo(s, Vector2(i.x, i.y)) - no.position, e / 1.5)
			_sombra(r, b - Vector2(0, 3), sp.texture.get_width() * e / 1.5 * 1.1)
			if ry > 0.0:
				it._pecas[s].append({"pos": no.position, "rx": float(i.r[0]), "ry": ry, "fala": "", "nome": n, "e": 1.0})
		var tt := _tex("p_tronco")
		var te: float = TRONCO[1]
		var lf := tt.get_width() / 6.0
		var canto: Vector2 = Interior.mundo(s, TRONCO[0]) - Vector2(tt.get_width() / 2.0, tt.get_height() - 12.0) * te
		for k in 6:
			var pe := canto + Vector2((k + 0.5) * lf, float(TRONCO[2][k]) - 200.0) * te
			var no := _no(s, pe - Vector2(0, 12))
			var sp := _spr("p_tronco", no, canto + Vector2(k * lf, 0) * te - no.position, te)
			sp.region_enabled = true
			sp.region_rect = Rect2(k * lf, 0, lf, tt.get_height())
			_sombra(r, pe - Vector2(0, 5), lf * te * 2.2)
			it._pecas[s].append({"pos": no.position, "rx": lf * te * 0.5 + 4.0, "ry": 12.0, "fala": "Um tronco caído, coberto de musgo. A água passou por aqui há muito tempo." if k == 2 else "", "nome": "tronco", "e": 1.0})
	else:
		for b in BAIXAS:
			it._pecas[s].append({"pos": Interior.mundo(s, b[0]), "rx": b[1], "ry": b[2], "fala": "", "nome": "pedra", "e": 1.0})
	var a: Array = arte[s].agua
	var w := _spr(s + "_agua", r, Interior.mundo(s, Vector2(a[0], a[1])), e, -17)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/agua_corrente.gdshader")
	m.set_shader_parameter("fluxo", _tex(s + "_fluxo"))
	m.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	m.set_shader_parameter("tam", Vector2(a[2], a[3]))
	m.set_shader_parameter("pe", (QUEDA if s == "catarata" else Vector2(165, 850)) - Vector2(a[0], a[1]))
	w.material = m
	_agua.append(m)
	if s == "catarata":                          # pedras do fundo e da correnteza, paradas por cima da água; a ponte, por cima da terra
		_spr("catarata_leito", r, Interior.mundo(s, Vector2(arte[s].leito[0], arte[s].leito[1])), e / 1.5, -16)
		_spr("catarata_rochas", r, Interior.mundo(s, Vector2(arte[s].rochas[0], arte[s].rochas[1])), e / 1.5, -14)
		_monta_regato(r, e)
		_spr("catarata_ponte", r, Interior.mundo(s, Vector2(arte[s].ponte[0], arte[s].ponte[1])), e / 1.5, -14)
	for n in arte[s].pedacos:
		var i: Dictionary = arte[s].pedacos[n]
		var b := Vector2(i.base[0], i.base[1])
		var no := _no(s, Interior.mundo(s, b))
		_spr("%s_%s" % [s, n], no, Interior.mundo(s, Vector2(i.x, i.y)) - no.position, e / 1.5)
		var c: Array = PEDACOS[s][n]
		if c[0] > 0.0:
			it._pecas[s].append({"pos": Interior.mundo(s, b), "rx": c[0], "ry": c[1], "fala": c[2], "nome": n, "e": 1.0})
	for d in PECAS[s]:
		var no := _no(s, Interior.mundo(s, d[1]))
		var sp := Sprite2D.new()
		sp.texture = _tex("p_" + str(d[0]))
		sp.centered = false
		sp.flip_h = d[6]
		sp.scale = Vector2(d[2], d[2])
		sp.offset = Vector2(-sp.texture.get_width() / 2.0, -sp.texture.get_height() + 12.0)
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if d[5]:
			sp.material = _brisa
		no.add_child(sp)
		_sombra(r, no.position, sp.texture.get_width() * float(d[2]))
		if d[3] > 0.0:
			it._pecas[s].append({"pos": no.position, "rx": d[3], "ry": d[4], "fala": d[7], "nome": d[0], "e": d[2]})
	if s == "catarata":
		for d in PINHEIROS:
			_pinheiro(d)
	if s == "caverna":
		it._pecas[s].append({"pos": Interior.mundo(s, ALTAR), "rx": 150.0, "ry": 80.0, "fala": "O maior cristal de todos. A luz dele bate devagar, como um coração.", "nome": "altar", "e": 1.0})
		it._pecas[s].append({"pos": Interior.mundo(s, POCO[0]), "rx": POCO[1] * e - 7.0, "ry": POCO[2] * e - 3.0, "fala": "A água é tão clara que dá para ver o fundo, e nada se move nela.", "nome": "poco", "e": 1.0})


var _raizes: Array = []
func _pinheiro(d: Array) -> void:
	var m: Node = it.main
	var i: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/arvores.json"))[d[0]]
	var pe := Interior.mundo("catarata", d[1])
	var e := float(d[2]) / float(i.h)
	var t := {"x": pe.x, "y": pe.y + (float(i.h) - float(i.pe[1])) * e, "w": float(i.w) * e, "h": float(d[2]), "v": d[3], "lwp": fposmod(pe.x * 0.0137, 1.0)}
	var no: Node2D = m.arvore(d[0], t)
	no.visible = false
	it.ysort.add_child(no)
	it._salas.catarata[1].append(no)
	_raizes.append(t)
	if m.canopy:
		m.canopy.junta(t, no)


func _mat_agua(n: String, b: Array) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/agua_corrente.gdshader")
	m.set_shader_parameter("fluxo", _tex(n + "_fluxo"))
	m.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	m.set_shader_parameter("tam", Vector2(b[2], b[3]))
	m.set_shader_parameter("esc", Vector2(b[2] / 1971.0, b[3] / 701.0))
	m.set_shader_parameter("pe", Vector2(-6000, 0))          # sem os anéis do lago
	return m


func _monta_regato(r: Node2D, e: float) -> void:
	var b: Array = arte.catarata.regato
	var w := _spr("regato", r, Interior.mundo("catarata", Vector2(b[0], b[1])), e * 0.5, -13)
	w.material = _mat_agua("regato", b)
	_agua.append(w.material)
	b = arte.catarata.cortina
	var no := _no("catarata", Interior.mundo("catarata", Vector2(852, CORTINA_Y)))      # na ordem do Jin: ele passa por trás da água
	var c := _spr("cortina", no, Interior.mundo("catarata", Vector2(b[0], b[1])) - no.position, e * 0.5)
	_cortina = _mat_agua("cortina", b)
	c.material = _cortina
	_agua.append(_cortina)
	var v := _solta(r, Interior.mundo("catarata", Vector2(852, 620)), Vector2(46, 5) * e, 16, 1.6, false, -9)
	v.direction = Vector2(0, -1)
	v.spread = 60.0
	v.gravity = Vector2(1, -8)
	v.initial_velocity_min = 5.0
	v.initial_velocity_max = 16.0
	v.scale_amount_min = 0.7
	v.scale_amount_max = 1.7
	v.color_ramp = Torre._rampa([Color(0.90, 0.98, 1, 0), Color(0.90, 0.98, 1, 0.20), Color(0.90, 0.98, 1, 0)])
	for i in 2:                                                # gotas da base; e as do Jin, que só saltam quando ele cruza
		var g := _solta(r if i == 0 else no, Interior.mundo("catarata", Vector2(852, 619)) if i == 0 else Vector2.ZERO, (Vector2(46, 4) if i == 0 else Vector2(17, 38)) * e, 22 if i == 0 else 46, 0.6 if i == 0 else 0.75, false, -8 if i == 0 else 2)
		g.direction = Vector2(0, -1)
		g.spread = 55.0 if i == 0 else 100.0
		g.gravity = Vector2(0, 210)
		g.initial_velocity_min = 24.0
		g.initial_velocity_max = 62.0 if i == 0 else 105.0
		g.scale_amount_min = 0.07
		g.scale_amount_max = 0.15 if i == 0 else 0.20
		g.color_ramp = Torre._rampa([Color(1, 1, 1, 0.95), Color(0.85, 0.98, 1, 0.85), Color(0.85, 0.98, 1, 0)])
		if i == 1:
			g.one_shot = true
			g.explosiveness = 0.85
			g.emitting = false
			_resp = g


# o Jin na cortina: a água abre em volta do corpo dele e respinga; dentro do regato cada passo faz ondinha
func _passa_agua(q: Vector2, dt: float) -> void:
	var b: Array = arte.catarata.cortina
	var perto := smoothstep(34.0, 10.0, CORTINA_Y - q.y) * smoothstep(-5.0, 1.0, CORTINA_Y - q.y) if absf(q.x - 852.0) < 66.0 else 0.0
	_cortina.set_shader_parameter("corpo", Vector3(q.x - b[0], q.y - 134.0 - b[1], perto))
	if absf(q.x - 852.0) < 66.0 and _antes.distance_to(q) < 60.0 and (_antes.y - CORTINA_Y) * (q.y - CORTINA_Y) < 0.0:
		_resp.position = it.player.global_position - _resp.get_parent().position - Vector2(0, 52)
		_resp.restart()
		if GameAudio.current:
			GameAudio.current.hit(0.42, 0.16, 2300, 500, 0.8, "bandpass")
			GameAudio.current.hit(0.30, 0.11, 900, 260, 0.9, "bandpass")
	_antes = q
	_anda_ondas(q, dt, Geometry2D.is_point_in_polygon(q, PackedVector2Array(REGATO)), _agua[1], arte.catarata.regato, [])


func _no(s: String, pos: Vector2) -> Node2D:
	var n := Node2D.new()
	n.position = pos
	n.visible = false
	it.ysort.add_child(n)
	it._salas[s][1].append(n)
	return n


func _sombra(pai: Node, pos: Vector2, larg: float) -> void:
	var so := Sprite2D.new()
	so.texture = NightLights._radial(64, [[0.0, Color(0.03, 0.06, 0.05, 0.55)], [0.6, Color(0.03, 0.06, 0.05, 0.30)], [1.0, Color(0.03, 0.06, 0.05, 0)]])
	so.position = pos + Vector2(3, -1)
	so.scale = Vector2(larg * 0.95, larg * 0.30) / 64.0
	so.z_index = -11
	pai.add_child(so)


# ---------------------------------------------------------------- borrifo, neve fina, poeira de luz
func _solta(pai: Node, pos: Vector2, meio: Vector2, n: int, vida: float, soma: bool, z: int) -> CPUParticles2D:
	var f := CPUParticles2D.new()
	f.texture = it.torre._floco
	f.amount = n
	f.lifetime = vida
	f.preprocess = vida
	f.position = pos
	f.z_index = z
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	f.emission_rect_extents = meio
	if soma:
		Torre._soma(f)
	pai.add_child(f)
	return f


func _monta_ar() -> void:
	var r: Node2D = it._salas.catarata[0]
	var e: float = Interior.SALAS.catarata[1]
	var v := _solta(r, Interior.mundo("catarata", Vector2(1300, 716)), Vector2(345, 16) * e, 46, 3.4, false, -9)      # a nuvem de borrifo
	v.direction = Vector2(0, -1)
	v.spread = 50.0
	v.gravity = Vector2(2, -9)
	v.initial_velocity_min = 10.0
	v.initial_velocity_max = 34.0
	v.scale_amount_min = 1.6
	v.scale_amount_max = 4.6
	v.color_ramp = Torre._rampa([Color(0.90, 0.97, 1, 0), Color(0.90, 0.97, 1, 0.20), Color(0.90, 0.97, 1, 0.12), Color(0.90, 0.97, 1, 0)])
	var g := _solta(r, Interior.mundo("catarata", Vector2(1300, 716)), Vector2(330, 10) * e, 70, 0.95, false, -8)       # gotas que saltam
	g.direction = Vector2(0, -1)
	g.spread = 48.0
	g.gravity = Vector2(0, 190)
	g.initial_velocity_min = 40.0
	g.initial_velocity_max = 105.0
	g.scale_amount_min = 0.07
	g.scale_amount_max = 0.17
	g.color_ramp = Torre._rampa([Color(1, 1, 1, 0.9), Color(0.85, 0.97, 1, 0.8), Color(0.85, 0.97, 1, 0)])
	var a := Interior.area("catarata")
	var nv := _solta(r, a.get_center() - Vector2(0, a.size.y * 0.30), Vector2(a.size.x * 0.5, a.size.y * 0.24), 44, 9.0, false, 46)      # neve fina que o vento traz do alto
	nv.direction = Vector2(1, 0.8)
	nv.spread = 22.0
	nv.gravity = Vector2(1.5, 3.0)
	nv.initial_velocity_min = 12.0
	nv.initial_velocity_max = 34.0
	nv.scale_amount_min = 0.05
	nv.scale_amount_max = 0.13
	nv.color_ramp = Torre._rampa([Color(1, 1, 1, 0), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	for s in ["catarata", "caverna"]:              # centelhas de mana que sobem dos cristais e da água
		var b := Interior.area(s)
		var c := _solta(it.main._glow_layer, b.get_center() + Vector2(0, b.size.y * 0.08), b.size * Vector2(0.46, 0.34), 48, 5.0, true, 0)
		c.direction = Vector2(0.2, -1)
		c.spread = 35.0
		c.gravity = Vector2(1, -3)
		c.initial_velocity_min = 4.0
		c.initial_velocity_max = 14.0
		c.scale_amount_min = 0.08
		c.scale_amount_max = 0.22
		c.color_ramp = Torre._rampa([Color(0.45, 0.75, 1, 0), Color(0.55, 0.85, 1, 0.95), Color(0.45, 0.65, 1, 0.8), Color(0.45, 0.65, 1, 0)])
		c.visible = false
		_po[s] = c
	for i in 4:
		var f := Sprite2D.new()
		f.texture = load("res://assets/torre/fiapo_%d.png" % (i % 3))
		f.centered = false
		f.z_index = -7
		f.scale = Vector2(1.25, 0.85)
		f.modulate = Color(0.93, 0.98, 1.0, 0.34)
		r.add_child(f)
		_nevoa.append(f)


# ---------------------------------------------------------------- a trilha de cristais no Bosque
func _monta_trilha() -> void:
	_lume = Node2D.new()
	Torre._soma(_lume)
	_lume.draw.connect(_desenha_trilha)
	it.main._glow_layer.add_child(_lume)
	_tras = Node2D.new()
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/cristal_luz.gdshader")
	_tras.material = mt
	_tras.draw.connect(_desenha_tras)
	it.main._glow_layer.add_child(_tras)
	for d in TRILHA:
		var n := Node2D.new()
		n.position = d[1]
		it.ysort.add_child(n)
		var sp := Sprite2D.new()
		sp.texture = _tex("p_cristal_" + str(d[0]))
		sp.scale = Vector2(d[2], d[2])
		sp.offset = Vector2(0, -sp.texture.get_height() / 2.0 + 24.0)
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		n.add_child(sp)
		var te := Sprite2D.new()                  # terra remexida em volta: a pedra sai do chão
		te.texture = _tex("p_cristal_terra")
		te.scale = Vector2.ONE * sp.texture.get_width() * float(d[2]) * 1.5 / te.texture.get_width()
		te.position = Vector2(0, -5)
		te.z_index = -4
		n.add_child(te)
		var so := Sprite2D.new()
		so.texture = it.torre._floco
		so.modulate = Color(0.02, 0.04, 0.03, 0.5)
		so.scale = Vector2(sp.texture.get_width() * float(d[2]) * 1.1, 26.0) / 16.0
		so.show_behind_parent = true
		n.add_child(so)
		n.move_child(so, 0)
		_pedras.append([d[1], float(d[2]), sp.texture.get_width() * float(d[2]) * 0.44, sp.texture.get_height() * float(d[2])])
	for i in 5:                                  # a névoa fria que vem da catarata
		var f := Sprite2D.new()
		f.texture = load("res://assets/torre/fiapo_%d.png" % (i % 3))
		f.centered = false
		f.z_index = 60
		f.scale = Vector2(1.2, 1.5)
		f.modulate = Color(0.90, 0.96, 1.0, 0.0)
		it.ysort.get_parent().add_child(f)
		_bruma.append(f)


func bate_trilha(px: float, py: float) -> bool:
	if px < 7700.0 or px > 9100.0:
		return false
	for q in _pedras:
		var d := (Vector2(px, py) - (q[0] as Vector2) + Vector2(0, 4)) / Vector2(float(q[2]) + 6.0, float(q[2]) * 0.34 + 4.0)
		if d.length_squared() < 1.0:
			return true
	return false


func no_bosque(view: Rect2, dt: float) -> void:
	t += dt
	var p := it.player.global_position
	var perto: bool = view.end.x > 7600.0 and view.position.x < 9600.0 and view.end.y > 700.0
	_lume.visible = perto
	_tras.visible = perto
	for f in _bruma:
		f.visible = perto
	if not perto:
		if _abriu:
			_abriu = false
			it.main.fire.luz_fixa = []
		return
	_abriu = true
	var focos: Array = []
	for i in _pedras.size():
		focos.append([_pedras[i][0] - Vector2(0, float(_pedras[i][3]) * 0.3), float(_pedras[i][3]) * 2.0, 0.62 + 0.06 * sin(t * 1.5 - i * 0.7)])
	_abre_noite(focos)
	_lume.queue_redraw()
	_tras.queue_redraw()
	for i in _bruma.size():
		var f: Sprite2D = _bruma[i]
		f.position = Vector2(8960.0 + 90.0 * sin(t * 0.10 + i * 1.9), 2560.0 + i * 120.0 + 18.0 * sin(t * 0.17 + i))
		f.modulate.a = 0.62 + 0.14 * sin(t * 0.4 + i)
	var livre: bool = it._passa.is_empty() and not it.player.special
	if livre and not _aviso and p.x > 7560.0 and p.distance_to(_pedras[0][0]) < 330.0 and not it.torre._vista.has("trilha"):
		_aviso = true
		it.torre._vista["trilha"] = true
		it.torre._grava()
		it.main.hud_node.toast("Cristais azuis nascem na beira da água e seguem rente ao paredão, para o sul...", true)
	if livre and p.x > 9040.0 and p.x < 9700.0 and p.y > 2200.0:
		it.vai("catarata", Interior.mundo("catarata", CHEGA), 2, Color(0.86, 0.94, 1.0), 0.7, 1.1)


# os cinco cristais mais perto do Jin abrem a escuridão (o resto fica só com o próprio brilho)
func _abre_noite(focos: Array) -> void:
	var p := it.player.global_position
	focos.sort_custom(func(a, b): return p.distance_squared_to(a[0]) < p.distance_squared_to(b[0]))
	var o: Array = []
	for f in focos.slice(0, 5):
		var k := 1.0 - smoothstep(560.0, 760.0, p.distance_to(f[0]))
		if k > 0.01:
			o.append([f[0], f[1] * 1.45, -f[2] * k])
	it.main.fire.luz_fixa = o


func _desenha_tras() -> void:
	if it.sala == "":
		_brilho_trilha(_tras, true)
	elif it.sala == "catarata" or it.sala == "caverna":
		_brilho_sala(_tras, true)


func _bola(no: Node2D, c: Vector2, rx: float, ry: float, cor: Color) -> void:
	no.draw_texture_rect(it.torre._clara, Rect2(c - Vector2(rx, ry), Vector2(rx, ry) * 2.0), false, cor)


func _desenha_trilha() -> void:
	_brilho_trilha(_lume, false)


func _brilho_trilha(no: Node2D, tras: bool) -> void:
	var n := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
	var cla: Texture2D = it.torre._clara
	for i in _pedras.size():
		var q: Array = _pedras[i]
		if (q[0].y < it.player.global_position.y) != tras:
			continue
		var c: Vector2 = q[0] - Vector2(0, float(q[3]) * 0.50)
		var f := 0.80 + 0.20 * sin(t * 1.5 - i * 0.7)           # a luz corre de um para o outro, mostrando o caminho
		var r := float(q[3])
		no.draw_texture_rect(cla, Rect2(c - Vector2(r, r) * 1.05, Vector2(r, r) * 2.1), false, Color(0.75, 0.9, 1, (0.10 + 0.55 * n) * f))
		no.draw_texture_rect(cla, Rect2(q[0] - Vector2(r * 1.3, r * 0.5), Vector2(r * 2.6, r)), false, Color(0.6, 0.8, 1, 0.40 * n * f))
		_faisca(no, c - Vector2(0, r * 0.28), i, 9.0)


func _faisca(no: Node2D, c: Vector2, i: int, tam: float) -> void:
	var f := pow(maxf(0.0, sin(t * 0.9 + i * 2.3)), 24.0)
	if f < 0.03:
		return
	var r := tam * f
	no.draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(0.88, 0.97, 1, 0.9 * f), 1.2, true)
	no.draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(0.88, 0.97, 1, 0.9 * f), 1.2, true)


# ---------------------------------------------------------------- por onde se anda
func barra(s: String, q: Vector2) -> bool:
	if s == "catarata":
		var no_mundo := Interior.mundo(s, q)
		for t in _raizes:
			if Raizes.bate_em(t, no_mundo.x, no_mundo.y):
				return true
	if s == "caverna":
		return not Geometry2D.is_point_in_polygon(q, PackedVector2Array(CHAO))
	for p in [MARGEM, PONTE, CLAREIRA]:
		if Geometry2D.is_point_in_polygon(q, PackedVector2Array(p)):
			return false
	return true


# ondinhas: cada passo do Jin dentro da água solta um anel; de vez em quando pinga uma gota do teto
func _poe_ondas(q: Vector2, dt: float) -> void:
	var molha := Geometry2D.is_point_in_polygon(q, PackedVector2Array(BACIA))
	for p in _pocas:
		molha = molha or Geometry2D.is_point_in_polygon(q, p)
	_anda_ondas(q, dt, molha, _agua[3], arte.caverna.agua, [Vector2(850, 735), Vector2(850, 1155), Vector2(1640, 1181), Vector2(1725, 852)])


# anel na água (arte da sala)
func anel(q: Vector2, f: float) -> void:
	_ondas.append([q, 0.0, f])


func _anda_ondas(q: Vector2, dt: float, molha: bool, m: ShaderMaterial, a: Array, gotas: Array) -> void:
	if GameAudio.current:
		GameAudio.current.na_poca = molha
	if molha and (_onda_p == Vector2.INF or q.distance_to(_onda_p) > (40.0 if it.player.running else 30.0)):
		_ondas.append([q, 0.0, 1.0 if it.player.running else 0.75])
		_onda_p = q
	elif not molha:
		_onda_p = Vector2.INF
	_gota -= dt
	if _gota < 0.0 and not gotas.is_empty():
		_gota = randf_range(0.9, 2.6)
		var g: Vector2 = gotas.pick_random()
		_ondas.append([g + Vector2(randf_range(-90, 90) if g.x != 1640.0 else 0.0, randf_range(-14, 14)), 0.0, 0.42])
	var v := PackedVector4Array()
	for o in _ondas:
		o[1] += dt
	_ondas = _ondas.filter(func(o): return o[1] < 1.7).slice(-10)
	for o in _ondas:
		v.append(Vector4(o[0].x - a[0], o[0].y - a[1], o[1], o[2]))
	m.set_shader_parameter("n_ondas", maxi(1, v.size()))
	v.resize(10)
	m.set_shader_parameter("ondas", v)


# a primeira chegada: a câmera vai até a queda e volta
func apresenta() -> void:
	_olhar = 0.0
	it.player.special = true


# ---------------------------------------------------------------- quadro
func update(_view: Rect2, q: Vector2, livre: bool, dt: float) -> void:
	t += dt
	var s := it.sala
	var n := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
	for m in _agua:
		m.set_shader_parameter("t", t)
	_brisa.set_shader_parameter("jin", it.player.global_position)
	for k in _po:
		_po[k].visible = k == s and (k == "caverna" or n > 0.04)
		_po[k].modulate.a = 0.8 if k == "caverna" else n
	var stick: Vector2 = it.main.hud_node.stick_vector
	if s == "caverna":
		_poe_ondas(q, dt)
	if s == "catarata":
		_passa_agua(q, dt)
		capim.wind_speed = maxf(9.0, it.main.tall_grass.wind_speed)      # aqui sempre venta um pouco, por causa da queda
		capim.wind_direction = it.main.tall_grass.wind_direction
		capim.anim = it.main.tall_grass.anim
		capim.update(_view, dt)
		for i in _nevoa.size():
			var f: Sprite2D = _nevoa[i]
			f.position = Interior.mundo("catarata", Vector2(720 + 270 * i, 585 + 22 * (i % 2))) + Vector2(46.0 * sin(t * 0.13 + i * 1.7), 7.0 * sin(t * 0.31 + i))
			f.modulate.a = 0.30 + 0.08 * sin(t * 0.5 + i * 2.0)
		if _olhar >= 0.0:
			_olhar += dt
			var k := smoothstep(0.5, 2.4, _olhar) * (1.0 - smoothstep(4.6, 6.4, _olhar))
			it.player.cam_extra = (Interior.mundo("catarata", Vector2(1180, 560)) - it.player.global_position) * k
			if _olhar > 6.4:
				_olhar = -1.0
				it.player.cam_extra = Vector2.ZERO
				it.player.special = false
			return
		if lembranca.update(livre, dt):
			return
		if livre and q.x < 22.0:
			it.vai("bosque", SAIDA, 6, Color(0.86, 0.94, 1.0), 0.7, 1.0)
		elif livre and absf(q.x - BOCA.x) < 52.0 and q.y < 606.0 and stick.y < -0.35:
			it.vai("caverna", Interior.mundo("caverna", DENTRO), 2)
	elif livre and q.x < 312.0 and stick.x < -0.3:
		it.vai("catarata", Interior.mundo("catarata", BOCA + Vector2(4, -3)), 4)      # reaparece atrás da cortina d'água


# ---------------------------------------------------------------- luz (soma, por cima da escuridão)
func _brilho_sala(no: Node2D, tras: bool) -> void:
	var n := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
	var s := it.sala
	var e: float = Interior.SALAS[s][1]
	var tx: Texture2D = _tluz[s]
	var py := it.player.global_position.y
	var base := 0.62 if s == "caverna" else 0.08 + 0.44 * n
	var i := 0
	for c in arte[s].cristais:
		var m := Vector2(c[0], c[1])
		var r := Vector2(float(c[2]) + 34.0, float(c[3]) + 34.0)
		var f := 0.80 + 0.20 * sin(t * 1.35 + i * 1.9)
		i += 1
		if (Interior.mundo(s, m + Vector2(0, float(c[3]))).y < py) != tras:
			continue
		no.draw_texture_rect_region(tx, Rect2(Interior.mundo(s, m - r), r * 2.0 * e), Rect2((m - r) * 0.5, r), Color(1, 1, 1, base * f))
		var g := r.y * e
		var k := base * f * (0.55 if s == "caverna" else 0.62)
		_bola(no, Interior.mundo(s, m), g * 1.5, g * 1.4, Color(0.75, 0.9, 1, k * 0.55))
		_bola(no, Interior.mundo(s, m + Vector2(0, float(c[3]) + 34.0)), g * 1.7, g * 0.62, Color(0.6, 0.8, 1, k * 0.8))
		_faisca(no, Interior.mundo(s, m - Vector2(float(c[2]) * 0.12, float(c[3]) * 0.55)), i, 13.0)


func luz(n: float) -> void:
	var s := it.sala
	var gelados: Array = it.main.monsters.gelo.luz(it, n)
	var cla: Texture2D = it.torre._clara
	_brilho_sala(it._luz, false)
	var focos: Array = []
	for c in arte[s].cristais:
		var g: float = (float(c[3]) + 34.0) * Interior.SALAS[s][1]
		focos.append([Interior.mundo(s, Vector2(c[0], c[1] + float(c[3]) * 0.55)), 95.0 + g * 1.55, 0.74 + 0.05 * sin(t * 1.35 + focos.size() * 1.9)])
	focos.append_array(gelados)
	_abre_noite(focos)
	if s == "catarata":
		if n > 0.05:                                # a queda e o lago guardam um pouco da luz dos cristais
			it._brilho(cla, Interior.mundo(s, Vector2(1300, 420)), 400, 330, Color(0.55, 0.8, 1, 0.30 * n))
			var fc := 0.9 + 0.1 * sin(t * 1.35)          # os cristais de dentro da caverna acendem a cortina d'água
			it._brilho(cla, Interior.mundo(s, Vector2(856, 535)), 72, 125, Color(0.45, 0.85, 1, 0.55 * n * fc))
			it._brilho(cla, Interior.mundo(s, Vector2(862, 640)), 92, 48, Color(0.45, 0.85, 1, 0.38 * n * fc))
			it._brilho(cla, Interior.mundo(s, Vector2(1300, 900)), 620, 190, Color(0.5, 0.78, 1, 0.30 * n * (0.9 + 0.1 * sin(t * 0.8))))
		var dia: float = (1.0 - n) * (1.0 - 0.7 * float(it.solar.state.get("cloud", 0.0)))
		if dia > 0.05:                              # arco-íris no borrifo
			var c := Interior.mundo(s, Vector2(1470, 846))
			for j in 7:
				var pts := PackedVector2Array()
				var cs := PackedColorArray()
				var cor := Color.from_hsv(0.0 + j * 0.125, 0.75, 1.0)
				for a in 25:
					var u := a / 24.0
					var an := lerpf(PI * 1.04, PI * 1.72, u)
					pts.append(c + Vector2(cos(an) * 1.12, sin(an)) * (268.0 - j * 7.0))
					cs.append(Color(cor, 0.17 * dia * sin(u * PI) * (0.85 + 0.15 * sin(t * 0.6))))
				it._luz.draw_polyline_colors(pts, cs, 8.0, true)
	else:
		it._brilho(cla, Interior.mundo(s, Vector2(170, 760)), 210, 260, Color(0.85, 0.97, 1, 0.42))         # a claridade de fora atravessa a água
		it._brilho(cla, Interior.mundo(s, Vector2(440, 900)), 300, 110, Color(0.8, 0.95, 1, 0.30))
		it._brilho(cla, Interior.mundo(s, POCO[0]), 270, 120, Color(0.5, 0.9, 0.95, 0.34 * (0.9 + 0.1 * sin(t * 0.9))))
