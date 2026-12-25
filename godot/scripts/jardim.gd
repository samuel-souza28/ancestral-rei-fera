class_name Jardim
extends Node
# O que há atrás da porta branca (livro, capítulo da Torre): a luz imensa, o jardim de flores com as cores do arco-íris, os
# besouros-diamante e as abelhas-íris, e a colina muito alta de onde se vê Gaia bem ao longe. As salas "jardim" e "colina"
# são do Interior (interior.gd), que cuida da troca, da colisão das peças e das falas. Arte: tools/arte_jardim.py.

const PORTA := Vector2(330.5, 246)            # soleira do arco, na arte do jardim
const SOBE := [Vector2(1086, 286), Vector2(1104, 100)]
const PE_COLINA := Vector2(352, 1392)         # começo do caminho, na arte da colina
const LAGO := [Vector2(671, 332), 141.0, 57.0]
# meio da base, raios da colisão (arte) e a peça recortada da pintura, que cobre o Jin quando ele passa por trás
const PEDRAS := [[Vector2(180, 275), 44.0, 15.0, "p_0"], [Vector2(1010, 500), 52.0, 21.0, "p_1"], [Vector2(367, 538), 24.0, 11.0, "p_2"], [Vector2(1088, 488), 21.0, 9.0, "p_3"], [Vector2(467, 262), 19.0, 9.0, "p_4"], [Vector2(1170, 283), 23.0, 11.0, "p_5"], [Vector2(840, 373), 16.0, 7.0, ""]]
const PEDRA_COLINA := [Vector2(986, 787), 70.0, 27.0]
const GRAMA := [Vector2(118, 312), Vector2(205, 268), Vector2(292, 256), Vector2(372, 256), Vector2(470, 246), Vector2(560, 214), Vector2(640, 212), Vector2(720, 222), Vector2(790, 240), Vector2(900, 252), Vector2(980, 270), Vector2(1030, 268), Vector2(1140, 268), Vector2(1240, 306), Vector2(1262, 372), Vector2(1218, 428), Vector2(1140, 476), Vector2(1100, 512), Vector2(1060, 522), Vector2(1003, 520), Vector2(952, 545), Vector2(900, 560), Vector2(800, 580), Vector2(560, 582), Vector2(494, 576), Vector2(484, 556), Vector2(445, 549), Vector2(385, 555), Vector2(345, 566), Vector2(326, 512), Vector2(265, 485), Vector2(180, 472), Vector2(92, 420), Vector2(80, 356)]

const CORES := [Color("#e8483c"), Color("#f38b2c"), Color("#f8cf3c"), Color("#4fd0a8"), Color("#6ab4f2"), Color("#3d66d8"), Color("#8f74e0")]

const JUPITER := Vector2(1190, 746)           # os dois lugares no alto da colina (arte)
const LOBO := Vector2(1600, 800)


# o topo da colina com as mesmas perguntas que o Lobo faz para a colina do Bosque
class Topo extends Node:
	var jd: Jardim
	var ox := 0.0
	var oy := 0.0
	var level := 1
	var collide_level := 1

	func mask_at(px: float, py: float) -> int:
		return 1 if Interior._elipse(Interior.na_arte("colina", Vector2(px, py)), Vector2(1268, 806), 770.0, 180.0) else 0

	func blocked_at(px: float, py: float) -> bool:
		var q := Interior.na_arte("colina", Vector2(px, py))
		if jd.it.main.train.busy():           # na luta ele salta sobre o Jin e usa o topo todo
			return Interior._elipse(q, PEDRA_COLINA[0], 100.0, 44.0) or Interior._elipse(q, JUPITER, 60.0, 34.0)
		if Interior._elipse(q, PEDRA_COLINA[0], 100.0, 44.0) or Interior._elipse(q, JUPITER, 72.0, 40.0):
			return true
		if Interior._elipse(q, Vector2(690, 890), 170.0, 60.0) or Interior._elipse(q, Vector2(1880, 890), 170.0, 60.0):          # canteiros
			return true
		var j: Vector2 = jd.it.player.global_position          # não pisa no Jin, mas pode sair de perto dele
		var d := j.distance_to(Vector2(px, py))
		return d < 62.0 and d < j.distance_to(Vector2(jd.lobo.x, jd.lobo.y)) - 61.0

	func stairs_tier(_x: float, _y: float) -> int:
		return -1


var lobo: Lobo
var dragao: Dragao
var _casa = null                              # onde o Júpiter estava no Bosque
var _forca := 1.0
var _aceso := 0.0
var _fala := 0.0
var _fim := false
var it: Interior
var arte: Dictionary
var t := 0.0
var _mat: ShaderMaterial
var _mat_luz: ShaderMaterial
var _lume := {}                               # flores acesas, por cima da escuridão: {sala: Node2D}
var _porta: Sprite2D
var _k_porta := 0.0
var _flores := {"jardim": [], "colina": []}   # pontos de pouso (mundo, altura)
var _abelhas: Array = []
var _besouros: Array = []
var _petalas := {}
var _vaga := {}                               # pontos de luz que sobem das flores à noite
var _escuras: Array = []
var _brumas: Array = []
var _olha := 0.0
var _viu := false


func monta() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/brisa.gdshader")
	_mat_luz = ShaderMaterial.new()
	_mat_luz.shader = load("res://scripts/brisa_luz.gdshader")
	_monta_jardim()
	_monta_colina()
	_monta_lobo()
	dragao = Dragao.new()
	dragao.name = "Dragao"
	dragao.jd = self
	add_child(dragao)
	it.main.night_lights.providers.append(dragao)


func _planta(s: String, lista: Array) -> void:
	var lume := Node2D.new()
	lume.visible = false
	it.main._glow_layer.add_child(lume)
	_lume[s] = lume
	var chao := Node2D.new()                  # a cor das flores no chão em volta
	Torre._soma(chao)
	lume.add_child(chao)
	chao.draw.connect(_desenha_chao.bind(chao, s, lista))
	for f in lista:
		var nome: String = "j_" + str(f[0])
		var i: Dictionary = arte[nome]
		var e: float = f[3]
		var pos := Interior.mundo(s, Vector2(f[1], f[2]))
		var n := Node2D.new()
		n.position = pos
		n.visible = false
		it.ysort.add_child(n)
		it._salas[s][1].append(n)
		for luz in [false, true]:
			var sp := Sprite2D.new()
			sp.texture = it._tex(nome)
			sp.centered = false
			sp.flip_h = int(f[4]) == 1
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sp.scale = Vector2(e, e)
			# a origem do nó fica no pé da planta: é ela que o balanço usa como fase
			sp.offset = Vector2(-float(i.w) / 2.0, -float(i.h) + 5.0)
			sp.material = _mat_luz if luz else _mat
			if luz:
				sp.position = pos
				lume.add_child(sp)
			else:
				n.add_child(sp)
		if str(f[0]).begins_with("f"):
			_flores[s].append([pos, float(i.h) * e * 0.72])


func _desenha_chao(n: Node2D, s: String, lista: Array) -> void:
	for f in lista:
		var nome: String = f[0]
		var c := Interior.mundo(s, Vector2(f[1], f[2]))
		if nome.begins_with("f"):
			n.draw_texture_rect(it.torre._floco, Rect2(c - Vector2(62, 40), Vector2(124, 62)), false, Color(CORES[int(nome.substr(1))], 0.30))
		else:
			n.draw_texture_rect(it.torre._floco, Rect2(c - Vector2(130, 74), Vector2(260, 110)), false, Color(0.62, 0.72, 1.0, 0.20))


func _particulas(pai: Node, s: String, soma: bool, n: int) -> CPUParticles2D:
	var f := CPUParticles2D.new()
	var a := Interior.area(s)
	f.amount = n
	f.position = a.get_center() + Vector2(0, a.size.y * (0.04 if s == "jardim" else 0.18))
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	f.emission_rect_extents = Vector2(a.size.x * 0.46, a.size.y * 0.24)
	f.z_index = 45
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.17, 0.34, 0.5, 0.67, 0.84, 1.0])
	g.colors = PackedColorArray([Color("#e8483c"), Color("#f38b2c"), Color("#f8cf3c"), Color("#4fd0a8"), Color("#6ab4f2"), Color("#3d66d8"), Color("#8f74e0")])
	f.color_initial_ramp = g
	if soma:
		f.texture = it.torre._floco
		f.lifetime = 5.0
		f.preprocess = 5.0
		f.gravity = Vector2(1.0, -2.5)
		f.direction = Vector2(0.3, -1)
		f.spread = 40.0
		f.initial_velocity_min = 5.0
		f.initial_velocity_max = 13.0
		f.scale_amount_min = 0.10
		f.scale_amount_max = 0.24
		Torre._soma(f)
	else:
		f.texture = _petala()
		f.lifetime = 9.0
		f.preprocess = 9.0
		f.gravity = Vector2(1.2, 1.6)
		f.direction = Vector2(1, -0.25)
		f.spread = 28.0
		f.initial_velocity_min = 16.0
		f.initial_velocity_max = 40.0
		f.angular_velocity_min = -80.0
		f.angular_velocity_max = 110.0
		f.angle_max = 360.0
		f.scale_amount_min = 0.55
		f.scale_amount_max = 0.95
	var z := Color(1, 1, 1, 0)
	f.color_ramp = Torre._rampa([z, Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.95), z])
	pai.add_child(f)
	return f


# pétala pequena, clara na ponta e com contorno macio
static func _petala() -> Texture2D:
	var img := Image.create(12, 8, false, Image.FORMAT_RGBA8)
	for y in 8:
		for x in 12:
			var d := Vector2((x + 0.5 - 6.0) / 5.6, (y + 0.5 - 4.0) / (3.4 * (0.62 + 0.38 * (x / 11.0)))).length()
			var c := lerpf(0.80, 1.0, x / 11.0) * (0.72 if d > 0.78 else 1.0)
			img.set_pixel(x, y, Color(c, c, c, clampf((1.06 - d) * 5.0, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


# a pedra no mesmo lugar da pintura, na ordem de desenho do Jin
func _pedra(s: String, nome: String, base: Vector2) -> void:
	var i: Dictionary = arte["j_" + nome]
	var n := Node2D.new()
	n.position = Interior.mundo(s, base)
	n.visible = false
	it.ysort.add_child(n)
	it._salas[s][1].append(n)
	it._spr("j_" + nome, n, Interior.mundo(s, Vector2(i.x, i.y)) - n.position, float(Interior.SALAS[s][1]) / float(i.k))


# ---------------------------------------------------------------- jardim
func _monta_jardim() -> void:
	var r: Node2D = it._salas.jardim[0]
	it._spr("j_jardim", r, Interior.JARDIM, Interior.EJ * Interior.TAM_J.x / float(arte.j_jardim.w), -18)
	var ag := it._spr("j_agua", r, Interior.mundo("jardim", Vector2(arte.j_agua.x, arte.j_agua.y)), Interior.EJ / 1.8, -17)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/agua_viva.gdshader")
	ag.material = m
	_porta = Sprite2D.new()
	_porta.texture = load("res://assets/torre/porta_branca.png")
	_porta.region_enabled = true
	_porta.region_rect = Rect2(0, 0, 88, 175)
	_porta.centered = false
	_porta.scale = Vector2(0.88, 0.99)
	_porta.position = Interior.mundo("jardim", PORTA) - Vector2(44 * 0.88, 175 * 0.99)
	_porta.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_porta.z_index = -17
	r.add_child(_porta)
	_planta("jardim", arte.flores_jardim)
	_petalas["jardim"] = _particulas(r, "jardim", false, 26)
	_vaga["jardim"] = _particulas(_lume.jardim, "jardim", true, 54)
	for i in 5:                               # as nuvens passam devagar na beira: um lugar escondido
		var f := Sprite2D.new()
		f.texture = load("res://assets/torre/fiapo_%d.png" % (i % 3))
		f.centered = false
		f.z_index = 50 if i > 1 else -10
		f.modulate.a = 0.80 if i > 1 else 0.40
		f.scale = Vector2(1.5, 1.35)
		r.add_child(f)
		_brumas.append([f, i * 610.0, [150.0, 60.0, 800.0, 850.0, 885.0][i], [7.0, 5.0, 11.0, 15.0, 9.0][i]])
	for i in 7:
		_abelhas.append(_bicho("jardim", "insectIris", i))
	for i in 5:
		_besouros.append(_bicho("jardim", "insectDiamond", i))
	it._pecas.jardim.append({"pos": Interior.mundo("jardim", LAGO[0]), "rx": LAGO[1] * Interior.EJ - 7.0, "ry": LAGO[2] * Interior.EJ - 3.0, "fala": "A água é tão limpa que parece um pedaço do céu.", "nome": "lago", "e": 1.0})
	for p in PEDRAS:
		if p[3] != "":
			_pedra("jardim", p[3], p[0])
		it._pecas.jardim.append({"pos": Interior.mundo("jardim", p[0]), "rx": p[1] * Interior.EJ - 7.0, "ry": p[2] * Interior.EJ - 3.0, "fala": "", "nome": "pedra", "e": 1.0})


# ---------------------------------------------------------------- colina
func _monta_colina() -> void:
	var r: Node2D = it._salas.colina[0]
	it._spr("j_colina", r, Interior.COLINA, Interior.EC, -18)
	for i in 4:                               # as nuvens escuras que começam a se formar no norte
		var f := Sprite2D.new()
		f.texture = load("res://assets/torre/fiapo_%d.png" % (i % 3))
		f.centered = false
		f.z_index = -29
		f.modulate = Color(0.30, 0.31, 0.42, 0.62)
		f.scale = Vector2(2.1, 1.7)
		r.add_child(f)
		_escuras.append(f)
	_planta("colina", arte.flores_colina)
	_petalas["colina"] = _particulas(r, "colina", false, 30)
	_vaga["colina"] = _particulas(_lume.colina, "colina", true, 54)
	for i in 4:
		_abelhas.append(_bicho("colina", "insectIris", i + 20))
	for i in 2:
		_besouros.append(_bicho("colina", "insectDiamond", i + 20))
	_pedra("colina", "p_colina", PEDRA_COLINA[0])
	it._pecas.colina.append({"pos": Interior.mundo("colina", PEDRA_COLINA[0]), "rx": PEDRA_COLINA[1] * Interior.EC - 7.0, "ry": PEDRA_COLINA[2] * Interior.EC - 3.0, "fala": "Uma pedra antiga, lisa de tanto servir de encosto. Alguém passou muito tempo aqui, olhando para o reino.", "nome": "pedra", "e": 1.0})


func _monta_lobo() -> void:
	var tp := Topo.new()
	tp.jd = self
	var h := Interior.mundo("colina", LOBO) - Lobo.HOME
	tp.ox = h.x
	tp.oy = h.y
	add_child(tp)
	lobo = Lobo.new()
	lobo.name = "LoboDaColina"
	lobo.player = it.player
	lobo.hill = tp
	lobo.solar = it.solar
	lobo.night_lights = it.main.night_lights
	lobo.main = it.main
	lobo.force = true                         # aqui ele está sempre
	lobo.on_toast = func(x): it.main.hud_node.toast(x, true)
	it.ysort.add_child(lobo)


# entrou ou saiu de uma sala: o Júpiter vai para o alto da colina e volta para o Bosque depois
func troca(s: String) -> void:
	var j: Jupiter = it.main.jupiter
	if dragao:
		dragao.larga()
	if lobo:
		lobo.visible = false
	if j == null:
		return
	if it.main.train:
		it.main.train.com(lobo if s == "colina" else it.main.lobo)
	if s == "colina":
		if _casa == null:
			_casa = j.position
		j.position = Interior.mundo("colina", JUPITER)
	elif _casa != null:
		j.position = _casa
		_casa = null


# o Jin não atravessa o Júpiter nem o Lobo (mas nunca fica preso se o Lobo parar em cima dele)
func corpo(px: float, py: float) -> bool:
	var p := it.player.global_position
	if lobo and lobo.visible and lobo.alpha > 0.6 and not it.main.train.busy():
		var c := Vector2(lobo.x, lobo.y - 8.0)
		var r := Vector2(50.0, 20.0) if lobo.shown_dir % 4 == 0 else Vector2(98.0, 22.0)
		var d := ((Vector2(px, py) - c) / r).length()
		if d < 1.0 and d < ((p - c) / r).length():
			return true
	return false


func _personagens(q: Vector2, dt: float, view: Rect2) -> void:
	var j: Jupiter = it.main.jupiter
	var alvo := Interior.mundo("colina", Dragao.JUP if dragao.ativo() and dragao.estado != "chamada" else JUPITER)
	if j and j.position != alvo:              # um jogo salvo aqui pode ter recolocado o Júpiter no Bosque
		if j.position.distance_to(Interior.COLINA) > 3000.0:
			_casa = j.position
		j.position = alvo
	if j:
		j.update()
	if dragao.ativo():
		_mat.set_shader_parameter("forca", _forca)
		_mat_luz.set_shader_parameter("forca", _forca)
		_petalas.colina.speed_scale = _forca
		_forca = lerpf(_forca, 1.0, 1.0 - exp(-dt * 0.9))
		return
	if lobo.state != "absent" or q.y < 1010.0:
		lobo.update(dt, view)
	it.main.train.com(lobo)
	it.main.train.update(dt)
	_licenca(dt)
	var despertou: bool = it.main.train.state == "done" and it.main.train.is_feral()
	if despertou and not _despertou and not it.torre._vista.has("colina_conversa"):
		it.torre._vista["colina_conversa"] = true          # despertou antes de ouvir: a revelação não se repete fora de hora
		it.torre._grava()
	_despertou = despertou
	var talk = it.main.hud_node.talk
	var ev: String = talk.evento if talk and talk.open and talk.historia else ""
	var li: int = talk.li if talk and talk.open and talk.historia else -1
	var ventania := li >= 8
	if li >= 0 and li != _li:                 # o Jin olha para quem fala (ou para onde o mago aponta)
		var pj := it.player.global_position
		if not it.player.moving:
			it.player.dir = 7 if ev == "gaia" else (0 if ev == "aponta" else Jupiter.dir_to(alvo.x - pj.x, alvo.y - pj.y))
			it.player._request_idle(it.player.dir)
		if li == 0:                           # o Lobo dá espaço aos dois
			lobo.greeting = false
			lobo.greet_at = lobo.clock
			lobo.walk_to(lobo.home().x + 20.0, lobo.home().y)
	_li = li
	_forca = lerpf(_forca, 2.3 if ventania else 1.0, 1.0 - exp(-dt * 1.2))
	_mat.set_shader_parameter("forca", _forca)
	_mat_luz.set_shader_parameter("forca", _forca)
	_petalas.colina.speed_scale = _forca
	_aceso = move_toward(_aceso, 1.0 if ev == "brilha" else 0.0, dt / (1.0 if ev == "brilha" else 3.0))
	for f in _escuras:                        # as nuvens do norte escurecem
		f.modulate.a = lerpf(f.modulate.a, 0.95 if li >= 13 else 0.62, 1.0 - exp(-dt * 0.9))
	if ventania and GameAudio.current and t > _sopro:
		_sopro = t + 2.2
		GameAudio.current.hit(2.4, 0.05, 420.0, 900.0, 0.8, "bandpass")
	if ev == "brilha" and not _fim:
		_fim = true
		lobo.howl()
	elif ev != "brilha":
		_fim = false


var _sopro := 0.0
var _li := -1
var _despertou := false
var _empurrao := 0.0


# o Jin empurra o Lobo: ele se levanta e abre caminho para o lado
func _licenca(dt: float) -> void:
	var s: Vector2 = it.main.hud_node.stick_vector
	var p := it.player.global_position
	var d := Vector2(lobo.x, lobo.y) - p
	var frente := s.length() > 0.4 and absf(d.x) < 135.0 and absf(d.y) < 46.0 and d.normalized().dot(s.normalized()) > 0.25
	_empurrao = _empurrao + dt if frente and lobo.alpha > 0.9 and not it.main.train.busy() else 0.0
	if _empurrao < 0.35 or lobo.mode == "walk":
		return
	_empurrao = 0.0
	var lado := s.normalized().orthogonal()
	if lado.dot(d) < 0.0:
		lado = -lado
	for k in [1.0, -1.0]:
		for r in [190.0, 130.0]:
			var a: Vector2 = Vector2(lobo.x, lobo.y) + lado * float(k) * float(r) * Vector2(1.0, 0.55) + s.normalized() * 40.0
			if lobo.spot_ok(a.x, a.y):
				lobo.greeting = false
				lobo.greet_at = lobo.clock
				lobo.walk_to(a.x, a.y)
				lobo.start_at = lobo.clock
				lobo.v = 60.0
				return


func contorno(x: float) -> float:
	var c: Array = arte.j_colina.contorno
	return float(c[clampi(int(x / 16.0), 0, c.size() - 1)])


# ---------------------------------------------------------------- insetos do Bosque (mesmas folhas: 8 direções x 4 quadros)
func _bicho(s: String, folha: String, i: int) -> Dictionary:
	var n := Node2D.new()
	n.visible = false
	it.ysort.add_child(n)
	it._salas[s][1].append(n)
	var so := Sprite2D.new()
	so.texture = it.torre._floco
	so.modulate = Color(0.04, 0.08, 0.03, 0.42)
	n.add_child(so)
	var sp := Sprite2D.new()
	sp.texture = load("res://assets/insects/%s.png" % folha)
	sp.region_enabled = true
	sp.region_rect = Rect2(0, 0, 222, 222)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.scale = Vector2(28, 28) / 222.0
	n.add_child(sp)
	var fl: Array = _flores[s]
	var a := (i * 11 + 5) % fl.size()
	return {"sala": s, "no": n, "spr": sp, "som": so, "i": i, "a": fl[a][0], "ha": fl[a][1], "b": fl[a][0], "hb": fl[a][1], "t": 0.0, "dur": 1.0, "para": randf() * 3.0, "pos": fl[a][0], "h": fl[a][1], "dir": 0}


# próxima flor: perto da atual e longe do Jin
func _proxima(b: Dictionary, p: Vector2, foge: bool) -> void:
	var fl: Array = _flores[b.sala]
	var melhor := 1.0e9
	var qual: Array = fl[0]
	for k in 9:
		var f: Array = fl[randi() % fl.size()]
		var d: float = (f[0] as Vector2).distance_to(b.pos)
		if d < 30.0:
			continue
		var c := absf(d - (260.0 if foge else 150.0)) + (900.0 if (f[0] as Vector2).distance_to(p) < 120.0 else 0.0) + randf() * 60.0
		if c < melhor:
			melhor = c
			qual = f
	b.a = b.pos
	b.ha = b.h
	b.b = qual[0]
	b.hb = qual[1]
	b.t = 0.0


func _vira(b: Dictionary, v: Vector2, quadro: int) -> void:
	if v.length() > 0.02:
		b.dir = posmod(int(round(atan2(v.x, -v.y) / (PI / 4.0))), 8)
	b.spr.region_rect = Rect2(quadro * 222, int(b.dir) * 222, 222, 222)


func _anda_abelha(b: Dictionary, p: Vector2, dt: float) -> void:
	var antes: Vector2 = b.pos - Vector2(0, b.h)
	var i: int = b.i
	if b.para > 0.0:                          # colhe o néctar, rodeando a flor
		b.para -= dt
		var c := t * 2.2 + i * 1.7
		var alvo: Vector2 = b.b + Vector2(cos(c) * 13.0, sin(c) * 4.0)
		b.pos = (b.pos as Vector2).lerp(alvo, 1.0 - exp(-dt * 4.0))
		b.h = lerpf(b.h, float(b.hb) + 9.0 + sin(t * 3.0 + i) * 5.0, 1.0 - exp(-dt * 3.0))
		if b.para <= 0.0 or (b.pos as Vector2).distance_to(p) < 52.0:
			b.para = 0.0
			_proxima(b, p, (b.pos as Vector2).distance_to(p) < 70.0)
			b.dur = clampf((b.a as Vector2).distance_to(b.b) / 95.0, 0.9, 4.0)
	else:
		b.t += dt / float(b.dur)
		var u := minf(1.0, b.t)
		var k := u * u * (3.0 - 2.0 * u)
		var lado: Vector2 = ((b.b as Vector2) - b.a).orthogonal() * 0.18 * sin(u * PI) * (1.0 if i % 2 else -1.0)
		b.pos = (b.a as Vector2).lerp(b.b, k) + lado
		b.h = lerpf(b.ha, float(b.hb) + 9.0, k) + sin(u * PI) * 26.0 + sin(t * 7.0 + i) * 1.6
		if u >= 1.0:
			b.para = randf_range(2.0, 5.0)
	b.no.position = b.pos + Vector2(0, 5)
	b.spr.position = Vector2(0, -5.0 - float(b.h))
	b.som.position = Vector2(0, -4)
	b.som.scale = Vector2(20, 7) / 64.0
	_vira(b, (b.pos - Vector2(0, b.h)) - antes, int(t * 13.0 + i) % 4)


func _anda_besouro(b: Dictionary, p: Vector2, dt: float) -> void:
	var antes: Vector2 = b.pos
	var i: int = b.i
	var foge := (b.pos as Vector2).distance_to(p) < 46.0
	if b.para > 0.0 and not foge:
		b.para -= dt
		if b.para <= 0.0:
			_proxima(b, p, false)
	elif foge and b.para > 0.0:
		b.para = 0.0
		_proxima(b, p, true)
	else:
		var d: Vector2 = (b.b as Vector2) - b.pos
		var v := 46.0 if foge else 13.0
		if d.length() < 3.0:
			b.para = randf_range(2.0, 6.0)
		else:
			var passo := d.normalized().rotated(0.5 * sin(t * 0.9 + i)) * v * dt
			var q: Vector2 = b.pos + passo
			if it._livre_em(b.sala, q):
				b.pos = q
			else:
				b.para = 0.6
				b.b = b.pos
	b.no.position = b.pos
	b.spr.position = Vector2(0, -7)
	b.som.position = Vector2(0, 0)
	b.som.scale = Vector2(26, 10) / 64.0
	_vira(b, (b.pos as Vector2) - antes, int(t * 7.0) % 4 if (b.pos as Vector2) != antes else 0)


# ---------------------------------------------------------------- por onde se anda (arte)
func barra(s: String, q: Vector2) -> bool:
	if s == "jardim":
		if absf(q.x - PORTA.x) < 17.0 and q.y > 238.0 and q.y < 262.0:
			return false
		if Interior._seg(q, SOBE[0], SOBE[1]) < 34.0:
			return false
		return not Geometry2D.is_point_in_polygon(q, PackedVector2Array(GRAMA))
	if dragao and dragao.lutando() and q.y > 1000.0:   # a prova é lá no alto
		return true
	if q.y > 1428.0:
		return not (q.x > 170.0 and q.x < 470.0)
	if absf(q.x - 1298.0) < 74.0 and q.y > 985.0 and q.y < 1190.0:                    # degraus
		return false
	if Interior._elipse(q, Vector2(1268, 806), 800.0, 196.0):
		return false
	var x := (q.x - 1268.0) / 880.0
	var muro := 830.0 + 345.0 * sqrt(maxf(0.0, 1.0 - x * x))
	return not (q.y > maxf(muro, 960.0) and q.x > 120.0 and q.x < 2420.0 and q.y > contorno(q.x) + 170.0)


func chega(s: String, de: String) -> Array:       # [ponto na arte, direção]
	if s == "jardim":
		return [Vector2(1088, 292), 4] if de == "colina" else [PORTA + Vector2(0, 26), 4]
	return [PE_COLINA, 1]


# ---------------------------------------------------------------- quadro
func update(view: Rect2, q: Vector2, livre: bool, dt: float) -> void:
	t += dt
	var s := it.sala
	var p := it.player.global_position
	var n := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
	if s == "colina":
		_personagens(q, dt, view)
		n = maxf(n, _aceso * 0.8)
	_mat.set_shader_parameter("jin", p)
	_mat_luz.set_shader_parameter("jin", p)
	_mat_luz.set_shader_parameter("noite", n)
	_lume[s].visible = n > 0.04
	(_lume[s].get_child(0) as Node2D).modulate.a = n
	_vaga[s].modulate.a = n
	for b in _abelhas:
		if b.sala == s:
			_anda_abelha(b, p, dt)
	for b in _besouros:
		if b.sala == s:
			_anda_besouro(b, p, dt)
	var stick: Vector2 = it.main.hud_node.stick_vector
	if s == "jardim":
		for b in _brumas:
			var f: Sprite2D = b[0]
			var larg := f.texture.get_width() * f.scale.x
			f.position = Interior.JARDIM + Vector2(fposmod(float(b[1]) + t * float(b[3]), 1680.0 + larg) - larg, float(b[2]))
		var d := p - Interior.mundo("jardim", PORTA)
		var perto := absf(d.x) < 70.0 and d.y < 74.0
		var antes := _k_porta
		_k_porta = move_toward(_k_porta, 1.0 if perto else 0.0, dt / 0.9)
		if antes == 0.0 and _k_porta > 0.0 and GameAudio.current:
			GameAudio.current.tone(520.0, 780.0, 0.9, 0.025, "sine")
		_porta.region_rect.position.x = 88.0 * roundi(smoothstep(0.0, 1.0, _k_porta) * 9.0)
		it.player.cam_extra = it.player.cam_extra.lerp(Vector2.ZERO, 1.0 - exp(-dt * 3.0))
		if livre and _k_porta > 0.9 and d.y < 16.0 and absf(d.x) < 26.0 and stick.y < -0.4:
			it.vai("salao", Interior.mundo("salao", Vector2(672, 306)), 4, Color(1, 0.98, 0.93), 0.7, 1.1)
		elif livre and q.y < 116.0:
			it.passa_para("colina")
	else:
		# lá no alto a câmera sobe e mostra Gaia
		_olha = lerpf(_olha, 1.0 - smoothstep(1000.0, 1130.0, q.y), 1.0 - exp(-dt * 1.6))
		var talk = it.main.hud_node.talk         # na conversa a câmera desce: os dois aparecem acima da caixa de texto
		_fala = lerpf(_fala, 1.0 if talk and talk.open else 0.0, 1.0 - exp(-dt * 2.4))
		it.player.cam_extra = Vector2(0, lerpf(-128.0 * _olha, 2.0, _fala))
		dragao.update(view, dt)
		for i in _escuras.size():
			var f: Sprite2D = _escuras[i]
			var larg := f.texture.get_width() * f.scale.x
			f.position = Vector2(view.position.x + fposmod(i * 430.0 + t * 5.0, view.size.x + larg) - larg, it.torre.horizonte(view) - 215.0 - 26.0 * (i % 2))
		if livre and q.y < 1000.0 and not _viu:
			_viu = true
			it.main.hud_node.toast("Lá está o reino de Gaia, bem ao longe. As flores balançam, como se escutassem.", true)
		elif q.y > 1200.0:
			_viu = false
		if livre and q.y > 1424.0:
			it.passa_para("jardim")


# brilho dos insetos e da porta (camada de luz do Interior)
func luz(n: float) -> void:
	var cla: Texture2D = it.torre._clara
	var flo: Texture2D = it.torre._floco
	for b in _abelhas:
		if b.sala == it.sala and n > 0.05:
			var c: Vector2 = b.pos - Vector2(0, b.h)
			it._brilho(flo, c, 15, 15, Color(Color.from_hsv(fmod(t * 0.13 + int(b.i) * 0.21, 1.0), 0.55, 1.0), 0.62 * n))
	for b in _besouros:
		if b.sala == it.sala:
			var c: Vector2 = b.pos + Vector2(0, -7)
			var f := pow(maxf(0.0, sin(t * 1.3 + int(b.i) * 2.1)), 22.0)            # o casco lapidado faísca
			it._brilho(cla, c, 24, 18, Color(1, 1, 1, 0.42 * n))
			if f > 0.03:
				var r := 9.0 * f
				it._luz.draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(0.86, 0.96, 1, 0.9 * f), 1.3, true)
				it._luz.draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(0.86, 0.96, 1, 0.9 * f), 1.3, true)
	if it.sala == "jardim":
		if _k_porta > 0.02:
			var c := Interior.mundo("jardim", PORTA)
			it._brilho(flo, c + Vector2(0, -80), 100, 125, Color(1, 0.94, 0.82, 0.30 * _k_porta))
			it._brilho(flo, c + Vector2(0, 26), 90, 34, Color(1, 0.94, 0.82, 0.32 * _k_porta))
		if n > 0.05:
			it._brilho(cla, Interior.mundo("jardim", LAGO[0]), 190, 78, Color(1, 1, 1, 0.42 * n * (0.86 + 0.14 * sin(t * 0.9))))
