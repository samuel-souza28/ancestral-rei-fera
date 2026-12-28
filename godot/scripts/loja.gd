class_name Loja
extends Node
# Dentro dos prédios do Reino Nobre: a sala "loja" do Interior. Cinco salões padrão (tools/reino_salas.py) servem a todos os comércios;
# muda o lado (espelhado), a cor e, depois, os produtos, a mobília e o dono. A cidade continua na memória enquanto o Jin está aqui.

# prédio: [salão, espelhado, cor, nome, frase]
const CASAS := {
	"lojas_geral_frente": ["loja-madeira", false, Color(1, 1, 1), "Empório", "De tudo um pouco"],
	"lojas_padaria_frente": ["loja-madeira", true, Color(1.05, 0.99, 0.91), "Padaria", "Pão quente toda manhã"],
	"equip_armas_frente": ["loja-pedra", false, Color(1, 1, 1), "Casa das Armas", "Lâminas e armaduras"],
	"lojas_alquimia_frente": ["loja-pedra", true, Color(0.95, 0.99, 1.06), "Alquimista", "Poções, ervas e segredos"],
	"equip_joias_frente": ["loja-fina", false, Color(1, 1, 1), "Joalheria", "Cristais e pedras raras"],
	"equip_alfaiate_frente": ["loja-fina", true, Color(1.04, 0.97, 0.95), "Alfaiataria", "Roupas sob medida"],
	"guilda_bar_frente": ["salao-madeira", false, Color(1, 1, 1), "Bar do Magno", "Onde a cidade se encontra"],
	"guilda_guilda_frente": ["salao-madeira", true, Color(0.97, 0.99, 1.05), "Guilda dos Aventureiros", "Trabalho para quem tem coragem"],
	"predios_banco_frente": ["salao-nobre", false, Color(1, 1, 1), "Banco Real", "O tesouro do reino"]}
const MOB := {"lojas_geral_frente": "emporio", "lojas_padaria_frente": "padaria", "equip_armas_frente": "armas", "lojas_alquimia_frente": "alquimia", "equip_joias_frente": "joias",
	"equip_alfaiate_frente": "alfaiate", "guilda_bar_frente": "bar", "guilda_guilda_frente": "guilda", "predios_banco_frente": "banco"}
const TOPO := 300.0                             # onde a parede do fundo encosta no chão, dentro da área da sala

var it: Interior
var d: Dictionary
var t := 0.0
var qual := -1                                  # índice da peça da cidade em que ele entrou
var nome := ""
var s: Dictionary                               # o salão
var esp := false
var o: Vector2                                  # canto de cima do chão, no mundo
var _nos: Array = []
var _fogo: Sprite2D
var _vidros: Array = []
var _tx: Texture2D
var _tarde := 0.0
var dono: DonoLoja
var _balcao := {}
var fregueses := {}                             # quem veio para o bar à noite: nome -> Cidadao
var _fechou := false
var _mob := {}                                  # peças, prateleiras, parede e chão deste comércio (tools/reino_mobilia.py)
var _todas := {}
var _forno: Sprite2D
var _velas: Array = []
const Juke := preload("res://scripts/jukebox.gd")
const JUKE_EM := Vector2(706, 60)               # no salão do bar: na parede do fundo, ao lado dos barris, no lugar do barril sozinho (m5)
var juke: Node2D = null
const BARRIS_X := 545.0
var _juke_pc := {}


func monta() -> void:
	d = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_salas.json"))


# posição no mundo de um ponto do salão (px do molde), já espelhado
func em(x: float, y: float) -> Vector2:
	return o + Vector2(float(s.w) - x if esp else x, y)


func escolhe(i: int) -> void:
	qual = i
	nome = it.cidade.d.pecas[i][0]
	if _todas.is_empty():
		_todas = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_mobilia.json"))
	_mob = _todas[MOB[nome]]
	var c: Array = CASAS[nome]
	s = d[c[0]]
	esp = c[1]
	var a: Rect2 = Interior.area("loja")
	o = a.position + Vector2(floorf((a.size.x - float(s.w)) / 2.0), TOPO)


func entrada(i: int) -> Vector2:
	escolhe(i)
	return em(s.porta[0], float(s.d) - 26.0)


func saida() -> Vector2:                        # na calçada, em frente à porta
	return it.cidade.porta_em(qual) + Vector2(0, 26)


func liga(sim: bool) -> void:
	for n in _nos:
		n.queue_free()
	_nos.clear()
	_vidros.clear()
	_fogo = null
	_tx = null
	dono = null
	_forno = null
	_velas.clear()
	juke = null
	it._pecas.loja.clear()
	fregueses.clear()
	if not sim:
		Magno.recomeca()
	if not sim:
		return
	it.main.weather_fx.seco = true               # aqui não chove
	it.main.atmosphere.acima = true
	it.main.sky_fx.visible = false
	if qual < 0:                                 # jogo guardado aqui dentro
		it.cidade._prepara()
		var i := int(it.torre._vista.get("loja_qual", -1))
		if i < 0 or i >= it.cidade.d.pecas.size() or not CASAS.has(it.cidade.d.pecas[i][0]):
			for k in it.cidade.d.pecas.size():
				if CASAS.has(it.cidade.d.pecas[k][0]):
					i = k
					break
		escolhe(i)
	var c: Array = CASAS[nome]
	var raiz: Node2D = it._salas.loja[0]
	var fundo := ColorRect.new()
	fundo.color = Color("#17130f")
	fundo.position = Interior.area("loja").position - Vector2(1200, 1200)
	fundo.size = Interior.area("loja").size + Vector2(2400, 2400)
	fundo.z_index = -20
	raiz.add_child(fundo)
	_nos.append(fundo)
	_tx = load("res://assets/reino/sala_%s.webp" % c[0])
	var e := float(s.esc)
	var b := Sprite2D.new()
	b.texture = _tx
	b.centered = false
	b.flip_h = esp
	b.scale = Vector2.ONE / e
	b.position = o - Vector2(30, 260)
	b.z_index = -14
	b.modulate = c[2]
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	raiz.add_child(b)
	_nos.append(b)
	for j in s.janelas:                          # o vidro escurece com a noite lá fora
		var v := Polygon2D.new()
		v.polygon = _vidro(j)
		v.color = Color(0.09, 0.13, 0.27, 0.0)
		v.z_index = -13
		raiz.add_child(v)
		_nos.append(v)
		_vidros.append(v)
	# o que fica na frente de quem está atrás: balcão, colunas e o muro da entrada
	for q in s.balcao:
		var x: float = q[0]
		var y: float = q[1]
		var topo: float = y - float(q[3]) - float(q[4])
		_frente(PackedVector2Array([Vector2(x - 4, topo - 1), Vector2(x + q[2] + 4, topo - 1), Vector2(x + q[2] + 4, y - float(q[3]) + 2), Vector2(x + q[2] + 1, y - float(q[3]) + 3), Vector2(x + q[2] + 1, y + 1), Vector2(x - 1, y + 1), Vector2(x - 1, y - float(q[3]) + 3), Vector2(x - 4, y - float(q[3]) + 2)]), y - 8.0, c[2])
	for q in s.guiche:
		_frente(PackedVector2Array([Vector2(q[0] - 1, q[1] - q[3]), Vector2(q[0] + q[2] + 1, q[1] - q[3]), Vector2(q[0] + q[2] + 1, q[1] + 2), Vector2(q[0] - 1, q[1] + 2)]), float(s.balcao[0][1]) - 9.0, c[2])
	for q in s.coluna:
		var x: float = q[0]
		var y: float = q[1]
		var r: float = float(q[2]) + 1.0
		var h: float = q[3]
		_frente(PackedVector2Array([Vector2(x - r - 9, y - h - 14), Vector2(x + r + 9, y - h - 14), Vector2(x + r + 9, y - h + 24), Vector2(x + r, y - h + 34), Vector2(x + r, y - 24), Vector2(x + r + 7, y - 14), Vector2(x + r + 7, y + 5), Vector2(x - r - 7, y + 5), Vector2(x - r - 7, y - 14), Vector2(x - r, y - 24), Vector2(x - r, y - h + 34), Vector2(x - r - 9, y - h + 24)]), y - 4.0, c[2])
	var w: float = s.w
	var dd: float = s.d
	var pa := float(s.porta[0]) - float(s.porta[1]) / 2.0
	var pb := float(s.porta[0]) + float(s.porta[1]) / 2.0
	_frente(PackedVector2Array([Vector2(-30, dd - 12), Vector2(pa - 24, dd - 12), Vector2(pa - 24, dd - 34), Vector2(pa, dd - 34), Vector2(pa, dd + 40), Vector2(-30, dd + 40)]), dd + 90.0, c[2])
	_frente(PackedVector2Array([Vector2(pb, dd - 34), Vector2(pb + 24, dd - 34), Vector2(pb + 24, dd - 12), Vector2(w + 30, dd - 12), Vector2(w + 30, dd + 40), Vector2(pb, dd + 40)]), dd + 90.0, c[2])
	var bc: Array = s.balcao[0]                  # o dono, atrás do balcão; empurrar o balcão puxa conversa
	var meio := em(float(bc[0]) + float(bc[2]) / 2.0, float(bc[1]))
	dono = DonoLoja.new()
	dono.atende(nome, meio - Vector2(0, float(bc[4]) + 26.0), it.torre._floco)      # alto o bastante para as mãos aparecerem
	it.ysort.add_child(dono)
	_nos.append(dono)
	_balcao = {"pos": meio - Vector2(0, 34), "rx": 92.0, "ry": 42.0, "fala": DonoLoja.DIZ[dono.quem][0], "falas": DonoLoja.DIZ[dono.quem], "nome": dono.quem, "e": 1.0, "solta": true}
	it._pecas.loja.append(_balcao)
	_fechou = false
	_mobilia(raiz)
	if nome == "guilda_bar_frente":
		_enche_o_bar()
		_poe_juke()
	for l in s.luzes:
		_lampiao(em(l[0], l[1]))
	if not s.lareira.is_empty():
		_lareira()


# passou da hora de fechar, mas o Jin já estava dentro
func fora_de_hora() -> bool:
	return nome != "" and not Rotina.aberta(nome, Rotina.hora(it.solar))


# no bar, das 18h em diante: [x, y no salão, vista]. Quem está atrás da mesa aparece da cintura para cima
const MESAS := {"bento": [160, 366, 0], "damiao": [760, 476, 0], "otaviano": [1060, 506, 0], "kael": [500, 268, 5], "tomas": [420, 440, 7], "celeste": [1030, 330, 6]}
func _enche_o_bar() -> void:
	var h := Rotina.hora(it.solar)
	for q in MESAS:
		if not Rotina.no_bar(q, h):
			continue
		var g := Cidadao.new()
		g.position = em(MESAS[q][0], MESAS[q][1])
		it.ysort.add_child(g)
		g.monta(q, MESAS[q][2], load("res://assets/reino/povo_%s.webp" % q), it.torre._floco)
		_nos.append(g)
		fregueses[q] = g
		var fl: Array = Rotina.COPO[q][1 if fora_de_hora() else 0]
		it._pecas.loja.append({"pos": g.position, "rx": 13.0, "ry": 6.0, "fala": fl[0], "falas": fl, "nome": q, "e": 1.0, "solta": true})


func _chao() -> Array:                            # no bar, o barril sozinho dá lugar à jukebox
	if MOB.get(nome, "") == "bar":
		var l := []
		for q in _mob.chao:
			if q[0] == "m5":
				continue
			if q[0] == "m4":                          # os três barris chegam perto da prateleira, sem encostar (pedido de 28/12)
				q = [q[0], BARRIS_X, q[2]]
			l.append(q)
		return l
	return _mob.chao


func _poe_juke() -> void:
	juke = Juke.new()
	juke.monta(it.torre._floco)
	juke.position = em(JUKE_EM.x, JUKE_EM.y)
	it.ysort.add_child(juke)
	_nos.append(juke)
	juke.tocando = GameAudio.current == null or GameAudio.current.juke != "desligada"
	_juke_pc = {"pos": juke.position + Vector2(0, -10), "rx": 30.0, "ry": 14.0, "fala": "", "falas": ["A jukebox do Magno."], "nome": "jukebox", "e": 1.0, "solta": true}
	it._pecas.loja.append(_juke_pc)


func _vidro(j: Array) -> PackedVector2Array:
	var x := float(j[0])
	var y := float(j[1])
	var m := float(j[2]) / 2.0
	var h := float(j[3])
	var p := PackedVector2Array()
	if int(j[4]) == 1:
		for k in 13:
			var a := PI + PI * k / 12.0
			p.append(em(x + cos(a) * m, y + m + sin(a) * m))
	else:
		p.append(em(x - m, y))
		p.append(em(x + m, y))
	p.append(em(x + m, y + h))
	p.append(em(x - m, y + h))
	return p


# um pedaço da própria arte, recortado, que entra na fila do Jin com o pé em "pe"
func _frente(p: PackedVector2Array, pe: float, cor: Color) -> void:
	var n := Node2D.new()
	n.position = Vector2(o.x, o.y + pe)
	it.ysort.add_child(n)
	_nos.append(n)
	var g := Polygon2D.new()
	var q := PackedVector2Array()
	var uv := PackedVector2Array()
	for v in p:
		q.append(em(v.x, v.y) - n.position)
		uv.append((v + Vector2(30, 260)) * float(s.esc))
	g.polygon = q
	g.uv = uv
	g.texture = _tx
	g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	g.color = cor
	n.add_child(g)


const LAMP := Rect2(34, 0, 86, 141)             # a cabeça do lampião da praça
const EL := 0.42
func _lampiao(p: Vector2) -> void:
	var raiz: Node2D = it._salas.loja[0]
	var n := Node2D.new()                        # ferro na parede e a corrente
	n.position = p
	n.z_index = -13
	n.draw.connect(func():
		n.draw_circle(Vector2(5, 7), 12.0, Color(0.05, 0.03, 0.02, 0.16), true, -1.0, true)
		n.draw_line(Vector2(0, -44), Vector2(0, -28), Color(0.10, 0.10, 0.12), 2.6, true)
		n.draw_circle(Vector2(0, -46), 4.2, Color(0.10, 0.10, 0.12), true, -1.0, true)
		n.draw_circle(Vector2(-0.6, -46.8), 1.8, Color(0.42, 0.42, 0.47), true, -1.0, true))
	raiz.add_child(n)
	_nos.append(n)
	var b := Sprite2D.new()
	b.texture = load("res://assets/reino/praca_poste.webp")
	b.region_enabled = true
	b.region_rect = LAMP
	b.scale = Vector2(EL, EL)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.add_child(b)


# lenha em brasa (da forja) e a mesma chama animada
func _lareira() -> void:
	var l: Array = s.lareira[0]
	var c := em(float(l[0]) + float(l[2]) / 2.0, -4.0)
	var raiz: Node2D = it._salas.loja[0]
	var n := Node2D.new()
	n.position = c
	n.z_index = -13
	raiz.add_child(n)
	_nos.append(n)
	var g := Polygon2D.new()
	var u := PackedVector2Array([Vector2(426, 1168), Vector2(430, 1150), Vector2(452, 1146), Vector2(470, 1139), Vector2(480, 1139), Vector2(487, 1156), Vector2(498, 1156), Vector2(502, 1142), Vector2(512, 1141), Vector2(522, 1147), Vector2(530, 1144), Vector2(553, 1149), Vector2(555, 1167), Vector2(500, 1174), Vector2(455, 1174)])
	var q := PackedVector2Array()
	for v in u:
		q.append((v - Vector2(490, 1172)) * 0.66)
	g.polygon = q
	g.uv = u
	g.texture = load("res://assets/reino/oficinas_ferreiro_frente.webp")
	g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.add_child(g)
	_fogo = Sprite2D.new()
	_fogo.texture = load("res://assets/reino/forja_fogo.webp")
	_fogo.centered = false
	_fogo.region_enabled = true
	_fogo.region_rect = Rect2(0, 0, 160, 128)
	_fogo.scale = Vector2(0.62, 0.62)
	_fogo.position = Vector2(-80, -122) * 0.62 + Vector2(0, 2)
	n.add_child(_fogo)


# prateleiras, parede, balcão e chão. A arte nunca é espelhada, só o lugar
func _mobilia(raiz: Node2D) -> void:
	var tx: Texture2D = load("res://assets/reino/mob_%s.webp" % MOB[nome])
	var flo: Texture2D = it.torre._floco
	var pc: Dictionary = _mob.pecas
	var n := Node2D.new()
	n.position = o
	n.z_index = -13
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.draw.connect(func():
		for q in _mob.estante:                   # sombra na tábua e a fileira por cima
			var c := em(q[1], q[2]) - o
			var w: float = pc[q[0]][2] * 0.5 * float(q[3])
			n.draw_texture_rect(flo, Rect2(c + Vector2(-w * 0.56, -5), Vector2(w * 1.12, 11)), false, Color(0.05, 0.02, 0.01, 0.55))
			_risca(n, tx, pc[q[0]], c, 0.5 * float(q[3]), Color(0.93, 0.91, 0.89))
		for q in _mob.parede:                    # aqui o y é o topo da peça
			if MOB[nome] == "bar" and q[0] == "m6":   # o alvo de dardos saiu: a corneta da jukebox fica na frente dele
				continue
			var p: Array = pc[q[0]]
			var c := em(q[1], q[2]) - o + Vector2(0, float(p[5]) * 0.5)
			_risca(n, tx, p, c + Vector2(4, 5), 0.5, Color(0.03, 0.02, 0.02, 0.30))
			_risca(n, tx, p, c, 0.5, Color.WHITE))
	raiz.add_child(n)
	_nos.append(n)
	if not s.balcao.is_empty():                  # em cima do balcão e atrás do vidro
		var y := float(s.balcao[0][1]) - 7.0
		var b := Node2D.new()
		b.position = o + Vector2(0, y)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		b.draw.connect(func():
			for q in _mob.vidro:
				_risca(b, tx, pc[q[0]], em(q[1], float(q[2]) - y) - o, 0.5 * float(q[3]), Color(0.86, 0.90, 0.95, 0.80))
			for q in _mob.balcao:
				var c := em(q[1], float(q[2]) - y) - o
				var w: float = pc[q[0]][2] * 0.5 * float(q[3])
				b.draw_texture_rect(flo, Rect2(c + Vector2(-w * 0.56, -6), Vector2(w * 1.12, 13)), false, Color(0.05, 0.02, 0.01, 0.45))
				_risca(b, tx, pc[q[0]], c, 0.5 * float(q[3]), Color.WHITE))
		it.ysort.add_child(b)
		_nos.append(b)
	for q in _chao():
		var p: Array = pc[q[0]]
		var m := Node2D.new()
		m.position = em(q[1], q[2])
		m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		m.draw.connect(func():
			var w: float = p[2] * 0.5
			m.draw_texture_rect(flo, Rect2(-w * 0.62, -15, w * 1.24, 26), false, Color(0.04, 0.02, 0.02, 0.62))
			_risca(m, tx, p, Vector2.ZERO, 0.5, Color.WHITE))
		it.ysort.add_child(m)
		_nos.append(m)
		var k: String = MOB[nome] + ":" + str(q[0])
		if k == "bar:m0":                         # uma vela no meio de cada mesa
			_velas.append(m.position + Vector2(0, -62))
			var ve := Node2D.new()
			ve.draw.connect(func():
				ve.draw_rect(Rect2(-2.6, -59, 5.2, 11), Color(0.36, 0.27, 0.18))
				ve.draw_rect(Rect2(-2.0, -59, 4.0, 10.4), Color(0.95, 0.90, 0.76))
				ve.draw_rect(Rect2(0.6, -59, 1.4, 10.4), Color(0.80, 0.70, 0.52))
				ve.draw_line(Vector2(0, -59), Vector2(0, -61.5), Color(0.15, 0.10, 0.08), 1.0))
			m.add_child(ve)
		if k == "padaria:m0":                     # o forno aceso
			_forno = Sprite2D.new()
			_forno.texture = load("res://assets/reino/forja_fogo.webp")
			_forno.centered = false
			_forno.region_enabled = true
			_forno.region_rect = Rect2(0, 0, 160, 128)
			_forno.scale = Vector2(0.38, 0.38)
			_forno.position = Vector2(-80, -122) * 0.38 + Vector2(0, -34)
			m.add_child(_forno)
		elif k == "joias:m5" or k == "banco:m5":
			for v in [-22.0, 0.0, 22.0]:
				_velas.append(m.position + Vector2(v, -114.0 - (4.0 if v == 0.0 else 0.0)))
		elif k == "alquimia:m0":                  # o caldeirão borbulha
			var f := CPUParticles2D.new()
			f.texture = flo
			f.position = Vector2(0, -64)
			f.amount = 12
			f.lifetime = 1.5
			f.preprocess = 1.5
			f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			f.emission_rect_extents = Vector2(26, 3)
			f.direction = Vector2(0, -1)
			f.spread = 14.0
			f.gravity = Vector2(0, -14)
			f.initial_velocity_min = 5.0
			f.initial_velocity_max = 16.0
			f.scale_amount_min = 5.0 / float(flo.get_width())
			f.scale_amount_max = 15.0 / float(flo.get_width())
			var r := Gradient.new()
			r.set_color(0, Color(0.70, 1.0, 0.40, 0.65))
			r.set_color(1, Color(0.35, 0.80, 0.35, 0.0))
			f.color_ramp = r
			m.add_child(f)


func _risca(n: Node2D, tx: Texture2D, p: Array, c: Vector2, e: float, cor: Color) -> void:
	n.draw_texture_rect_region(tx, Rect2(c - Vector2(p[4], p[5]) * e, Vector2(p[2], p[3]) * e), Rect2(p[0], p[1], p[2], p[3]), cor)


# ---------------------------------------------------------------- por onde se anda (q no salão)
func barra(p: Vector2) -> bool:
	if s.is_empty():
		return false
	var q := p - o
	if esp:
		q.x = float(s.w) - q.x
	var w: float = s.w
	var dd: float = s.d
	if absf(q.x - float(s.porta[0])) < float(s.porta[1]) / 2.0 - 13.0 and q.y > dd - 60.0:
		return q.y > dd + 60.0
	if q.x < 17.0 or q.x > w - 17.0 or q.y < 24.0 or q.y > dd - 13.0:
		return true
	for v in [-1.0, 1.0]:                        # pilares da porta
		if absf(q.x - float(s.porta[0]) - v * (float(s.porta[1]) / 2.0 + 12.0)) < 24.0 and q.y > dd - 24.0:
			return true
	for b in s.balcao:
		if q.x > float(b[0]) - 14.0 and q.x < float(b[0]) + float(b[2]) + 14.0 and q.y > float(b[1]) - 34.0 and q.y < float(b[1]) + 9.0:
			return true
	if juke and absf(p.x - juke.position.x) < 40.0 and p.y > juke.position.y - 22.0 and p.y < juke.position.y + 8.0:
		return true
	for g in fregueses.values():
		if ((p - g.position) / Vector2(22, 13)).length_squared() < 1.0 and (p - g.position).length() <= (it.player.global_position - g.position).length():
			return true
	for m in _chao():
		var a: Array = _mob.pecas[m[0]]
		var mx: float = p.x - em(m[1], 0).x
		if mx > -float(a[4]) * 0.5 - 9.0 and mx < (float(a[2]) - float(a[4])) * 0.5 + 9.0 and q.y > float(m[2]) - 24.0 and q.y < float(m[2]) + 9.0:
			return true
	for l in s.lareira:
		if q.x > float(l[0]) - 14.0 and q.x < float(l[0]) + float(l[2]) + 14.0 and q.y < float(l[1]) + 12.0:
			return true
	for l in s.escada:
		if q.x > float(l[0]) - 18.0 and q.y < float(l[1]) + 12.0:
			return true
	for c in s.coluna:
		if ((q - Vector2(c[0], float(c[1]) - 4.0)) / Vector2(44, 20)).length_squared() < 1.0:
			return true
	return false


func camera() -> void:                           # o salão inteiro cabe; no meio quando é menor que a tela
	var v: Vector2 = it.main._view_rect().size
	var c: Camera2D = it.player._cam
	var r := Rect2(o - Vector2(66, 296), Vector2(float(s.w) + 132.0, float(s.d) + 372.0))
	if r.size.x < v.x:
		r = Rect2(r.get_center().x - v.x / 2.0, r.position.y, v.x, r.size.y)
	if r.size.y < v.y:
		r = Rect2(r.position.x, r.get_center().y - v.y / 2.0, r.size.x, v.y)
	c.limit_left = int(r.position.x)
	c.limit_right = int(ceilf(r.end.x))
	c.limit_top = int(r.position.y)
	# perto do balcão a câmera olha para cima, para as prateleiras; perto da porta, volta para o Jin
	var py: float = it.player.global_position.y - o.y
	var sobe := 135.0 * (1.0 - smoothstep(230.0, float(s.d) - 40.0, py))
	c.limit_bottom = int(ceilf(clampf(o.y + py + v.y / 2.0 - sobe, r.position.y + v.y, r.end.y)))


func update(p: Vector2, livre: bool, dt: float) -> void:
	t += dt
	camera()
	var n := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
	if dono:
		dono.anda(dt, p)
		var fora := fora_de_hora()
		if dono.quem == "magno":
			var ola: Array = Magno.OLA["depois" if fora else ("noite" if Rotina.hora(it.solar) >= 18.0 else "dia")]
			_balcao.fala = ola[int(t / 9.0) % 2]
		else:
			_balcao.falas = DonoLoja.TARDE[dono.quem] if fora else DonoLoja.DIZ[dono.quem]
			_balcao.fala = _balcao.falas[int(t / 9.0) % _balcao.falas.size()]
		if fora and not _fechou:                    # deu a hora com o Jin aqui dentro
			_fechou = true
			for pc in it._pecas.loja:
				if fregueses.has(pc.nome):
					pc.falas = Rotina.COPO[pc.nome][1]
					pc.fala = pc.falas[0]
	for q in fregueses:
		fregueses[q].anda(dt, p)
	if juke:
		juke.tocando = GameAudio.current == null or GameAudio.current.juke != "desligada"
		juke.passo(dt)
	for v in _vidros:
		v.color.a = 0.80 * n
	if _fogo:
		var k := int(t * 15.0) % 24
		_fogo.region_rect = Rect2((k % 8) * 160, int(k / 8.0) * 128, 160, 128)
	if _forno:
		var k := (int(t * 14.0) + 5) % 24
		_forno.region_rect = Rect2((k % 8) * 160, int(k / 8.0) * 128, 160, 128)
	var f: Array = []                            # lampiões e lareira abrem a escuridão para tudo, o Jin também
	if n > 0.02:
		for i in s.luzes.size():
			f.append([em(s.luzes[i][0], float(s.luzes[i][1]) + 130.0), 370.0 + 5.0 * sin(t * 6.1 + i * 2.0), 0.80 * smoothstep(0.02, 0.5, n)])
		if _fogo:
			f.append([em(910, 80), 400.0 + 9.0 * sin(t * 8.3) + 6.0 * sin(t * 13.1), 0.88 * smoothstep(0.02, 0.5, n)])
		if _forno:
			f.append([_forno.global_position + Vector2(30, 60), 260.0 + 7.0 * sin(t * 8.3), 0.80 * smoothstep(0.02, 0.5, n)])
		if juke and juke.tocando:                     # a jukebox acesa clareia em volta
			f.append([juke.position + Vector2(-8, -70), 210.0 + 10.0 * sin(t * 4.0), 0.62 * smoothstep(0.02, 0.5, n)])
		if nome == "guilda_bar_frente":
			for i in _velas.size():
				f.append([_velas[i] + Vector2(0, 26), 215.0 + 5.0 * sin(t * 6.3 + i * 1.9), 0.74 * smoothstep(0.02, 0.5, n)])
		for i in range(1, _velas.size() if nome != "guilda_bar_frente" else 0, 3):
			f.append([_velas[i] + Vector2(0, 90), 190.0 + 4.0 * sin(t * 7.1 + i), 0.60 * smoothstep(0.02, 0.5, n)])
	it.main.fire.luz_fixa = f
	if livre and p.y > o.y + float(s.d) + 26.0:
		it.cidade._quer[qual] = it.cidade.t + 0.9     # sai com a porta aberta, que se fecha atrás dele
		it.cidade._abre[qual] = 1.0
		it.cidade.som_porta(false)
		it.vai("reino", saida(), 4, Color(0.03, 0.025, 0.02), 0.32, 0.5)


# sol que entra pela janela de dia; clarão dos lampiões e do fogo à noite
func luz(n: float) -> void:
	if s.is_empty():
		return
	var rad: Texture2D = it.torre._rad
	var flo: Texture2D = it.torre._floco
	var sol := (1.0 - n) * (1.0 - 0.75 * clampf(float(it.solar.state.get("cloud", 0.0)), 0.0, 1.0)) if Solar.lighting else 0.6
	if sol > 0.03:
		for j in s.janelas:
			var m := float(j[2]) / 2.0
			var x := float(j[0])
			var y := float(j[1])
			var cor := Color(1.0, 0.93, 0.74, 0.17 * sol)
			var ap := Color(cor, 0.0)
			var vai := 96.0 if x < float(s.w) / 2.0 else -96.0      # sempre para dentro da sala
			# feixe suave: nasce no vidro e morre no chão, com a borda apagada
			for v in [[-1.0, 0.0], [0.0, 1.0]]:
				var a0 := em(x + v[0] * m, y + 14.0)
				var a1 := em(x + v[1] * m, y + 14.0)
				var b0 := em(x + v[0] * m * 2.3 + vai, 190.0)
				var b1 := em(x + v[1] * m * 2.3 + vai, 190.0)
				it._luz.draw_primitive(PackedVector2Array([a0, a1, b1, b0]), PackedColorArray([cor if v[0] == 0.0 else ap, ap if v[0] == 0.0 else cor, ap, ap]), PackedVector2Array())
			it._brilho(flo, em(x + vai * 0.77, 120.0), 120, 48, Color(1.0, 0.90, 0.66, 0.20 * sol))
			for i in 7:                          # poeira dourada no feixe
				var f := fmod(t * 0.035 + i * 0.143, 1.0)
				var c := em(x + vai * (0.2 + 0.8 * f) + sin(t * 0.4 + i * 2.1) * 26.0, y + 50.0 + 260.0 * f)
				it._brilho(flo, c, 2.4, 2.4, Color(1.0, 0.95, 0.8, 0.55 * sol * sin(f * PI)))
	var k := smoothstep(0.05, 0.4, n)
	if k > 0.0:
		for i in s.luzes.size():
			var c := em(s.luzes[i][0], s.luzes[i][1])
			var f := k * (1.0 + 0.04 * sin(t * 7.0 + i * 2.0) + 0.03 * sin(t * 12.3 + i))
			it._luz.draw_texture_rect_region(it.cidade._lampiao, Rect2(c - LAMP.size * EL / 2.0, LAMP.size * EL), LAMP, Color(1, 1, 1, f))
			it._brilho(flo, c, 46, 46, Color(1.0, 0.74, 0.38, 0.34 * f))
			it._brilho(rad, c + Vector2(0, 20), 190, 150, Color(1, 1, 1, 0.20 * f))
		for i in _velas.size():                   # chama das velas
			var f := k * (0.92 + 0.08 * sin(t * 9.0 + i * 2.3))
			it._brilho(flo, _velas[i], 3.4, 6.5 * f, Color(1.0, 0.86, 0.50, 0.95 * k))
			it._brilho(flo, _velas[i], 24, 24, Color(1.0, 0.70, 0.34, 0.34 * f))
	if _forno:
		var c := _forno.global_position + Vector2(30, 34)
		var f := 0.92 + 0.05 * sin(t * 9.0) + 0.04 * sin(t * 14.3)
		it._luz.draw_texture_rect_region(_forno.texture, Rect2(_forno.global_position, Vector2(160, 128) * 0.38), _forno.region_rect, Color(1, 1, 1, 0.75 * k))
		it._brilho(flo, c, 62, 50, Color(1.0, 0.50, 0.20, (0.12 + 0.16 * k) * f))
		it._brilho(rad, c + Vector2(0, 50), 150, 60, Color(1.0, 0.66, 0.42, (0.16 + 0.28 * k) * f))
	if _fogo:
		var c := em(910, -30)
		var f := 0.92 + 0.05 * sin(t * 9.0) + 0.04 * sin(t * 14.3)
		var q := _fogo.region_rect
		it._luz.draw_texture_rect_region(_fogo.texture, Rect2(_fogo.global_position, Vector2(160, 128) * 0.62), q, Color(1, 1, 1, 0.75 * k))
		it._brilho(flo, c, 110, 90, Color(1.0, 0.50, 0.20, (0.10 + 0.16 * k) * f))
		it._brilho(rad, em(910, 70), 260, 90, Color(1.0, 0.66, 0.42, (0.14 + 0.30 * k) * f))
