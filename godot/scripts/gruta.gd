extends Node
# Cavernas do Bosque de Âmbar (1.4.0): cada andar é uma sala do Interior ("gruta1", "gruta2"...), feita por tools/gerar_gruta.py N:
# blocos de rocha de 512 px carregados perto da câmera, chão que se repete, luz multiplicada (1/16), lagoas e peças da folha do andar.
# Sem class_name: o Interior faz preload.

const BOCA := Vector2(5910, -288)             # boca de pedra com cipós, no 2º patamar da cordilheira norte (escolha do Samuel)
const NOMES := {"gruta1": ["Galerias da Entrada", "Cavernas de Âmbar · 1º andar"], "gruta2": ["Lagoas Escondidas", "Cavernas de Âmbar · 2º andar"], "gruta3": ["Bosque de Cogumelos", "Cavernas de Âmbar · 3º andar"], "gruta4": ["Salão das Colunas", "Cavernas de Âmbar · 4º andar"], "gruta5": ["Salões de Cristal", "Cavernas de Âmbar · 5º andar"]}
const DESCE := Vector2(9790, 1090)            # poço com degraus na sala do Tatu: abre quando ele cai
const ATALHO := Vector2(2640, 1120)           # passagem dos anões na entrada: só depois de conhecer o 2º andar
const BAIXO := {"gruta1": "gruta2", "gruta2": "gruta3", "gruta3": "gruta4", "gruta4": "gruta5"}
const CIMA := {"gruta2": "gruta1", "gruta3": "gruta2", "gruta4": "gruta3", "gruta5": "gruta4"}
const DESCIDA := {"gruta1": DESCE, "gruta2": Vector2(9600, 6965), "gruta3": Vector2(6510, 3850), "gruta4": Vector2(6050, 5080)}       # na sala do chefe: abre quando ele cai
const PASSAGEM := {"gruta1": ATALHO, "gruta2": Vector2(2985, 1130), "gruta3": Vector2(2880, 1130)}      # atalho perto da entrada: só depois de conhecer o andar de baixo
const LUZES := {"ambarG": [250.0, 0.62, 0], "ambarM": [185.0, 0.56, 0], "ambarP": [120.0, 0.48, 0], "carrinho": [80.0, 0.30, 0], "tocha": [150.0, 0.62, 0], "archote": [165.0, 0.62, 0], "cogu": [105.0, 0.40, 1], "tombado": [62.0, 0.24, 0], "folhao": [78.0, 0.34, 1], "flor": [82.0, 0.36, 2]}     # [raio, força, cor]
const CORPO := {"ambarG": [0.44, 0.17], "ambarM": [0.44, 0.17], "ambarP": [0.42, 0.18], "carrinho": [0.42, 0.20], "musgo": [0.44, 0.18], "pedra": [0.42, 0.17], "cascalho": [0.0, 0.0], "estal": [0.44, 0.13], "cogu": [0.36, 0.10], "tocha": [0.20, 0.05], "barril": [0.45, 0.16],
	"tombado": [0.42, 0.20], "semroda": [0.34, 0.14], "quebrado": [0.36, 0.15], "tabuas": [0.40, 0.14], "raizes": [0.26, 0.11], "tronco": [0.42, 0.17], "rocha": [0.42, 0.17], "coluna": [0.30, 0.11]}      # o que não está aqui não barra
const RASO := ["cascalho", "cipo", "archote", "veio", "teia", "teiachao"]           # colados no chão ou na parede
const BL := 512
const VOLTA := 200.0                          # segundos até um monstro derrotado nascer de novo
# quem mora em cada tipo de sala
const BICHOS_SALAO := {"cristais": ["ambarraiva", "ambarraiva", "ambarraiva", "morcego", "bambar", "bambar", "bambar"], "mina": ["tatu", "tatu", "ambarraiva", "morcego", "bambar", "bambar"], "cogumelos": ["cg_esqueleto", "cg_geleia", "cg_espinhento", "ambarraiva"], "lagoa": ["cg_geleia", "ambarraiva", "morcego"], "vazia": ["cg_bruto", "tatu", "bambar", "bambar", "bambar"]}      # 4o andar: para juntar moedas e XP; voltam depressa
const BICHOS_FUNGO := {"cogumelos": ["cg_esqueleto", "cg_lanterna", "cg_bruto", "cg_espinhento"], "lagoa": ["cg_geleia", "cg_geleia", "cg_lanterna"], "vazia": ["cg_bruto", "cg_espinhento"], "curva": ["cg_esqueleto", "cg_espinhento"]}      # 3o andar: os cogumelos do Samuel
const BICHOS_GELO := {"cristais": ["cr_saltadora", "cr_saltadora", "cr_saltadora", "cr_golem", "cr_slime"], "teia": ["cr_tecela", "cr_saltadora", "cr_saltadora", "cr_saltadora", "cr_couracada"], "lagoa": ["cr_slime", "cr_slime", "cr_tecela"], "curva": ["cr_saltadora", "cr_saltadora"]}      # 5o andar: Salões de Cristal (salao.gd)
const BICHOS := {"cristais": ["ambarraiva", "ambarraiva", "morcego", "bambar", "bambar", "bambar"], "lagoa": ["ambarraiva", "morcego", "morcego"], "mina": ["tatu", "morcego", "morcego"], "vazia": ["tatu", "bambar", "bambar"], "cogumelos": ["ambarraiva", "morcego", "morcego"], "curva": ["morcego"]}      # escolhidos pelo Samuel: slime de Âmbar raivosa, morcego, tatu e o besouro de âmbar (1/1)

var it: Interior
var campo: Node                               # acampamento.gd: só existe no 4º andar (e na cabana)
var _ret: Array = []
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
var _rios: Array = []                         # riachos rasos: {mt, p (contorno), r}
var _quedas: Array = []                       # quedas d'água na parede: {mt, no, p, l, voz}
var _pocos: Array = []                        # descidas abertas: {no, p}
var _aneis: Array = []
var _passo_agua := Vector2.INF
var _por_atalho := false


static func e_gruta(n: String) -> bool:
	return n.begins_with("gruta")


const Minerios := preload("res://scripts/minerios.gd")
var minerios = null                       # os minérios que a Albi colhe


func o() -> Vector2:
	return Interior.SALAS[s][0]


# ---------------------------------------------------------------- monta e desmonta (só um andar por vez na memória)
func _ready() -> void:
	campo = preload("res://scripts/acampamento.gd").new()
	campo.name = "Acampamento"
	campo.g = self
	add_child(campo)


# uma elipse que barra (barraca, rocha do mirante...)
func trava(p: Vector2, rx: float, ry: float) -> void:
	var x := {"p": p, "rx": rx, "ry": ry}
	for cx in range(int(floor((p.x - rx - 12.0) / 256.0)), int(floor((p.x + rx + 12.0) / 256.0)) + 1):
		for cy in range(int(floor((p.y - ry - 8.0) / 256.0)), int(floor((p.y + ry + 8.0) / 256.0)) + 1):
			var ce := Vector2i(cx, cy)
			if not _celas.has(ce):
				_celas[ce] = []
			_celas[ce].append(x)


func troca(n: String) -> void:
	if campo:
		campo.liga_sala(n == "cabana")
	if n == s or (n == "cabana" and s == "gruta4"):      # dentro da cabana o andar continua na memória
		return
	_limpa()
	s = n if e_gruta(n) else ""
	if s == "":
		return
	var i := s.substr(5)
	var ar_ := "1"                              # andar de onde vêm as peças e a fachada
	d = JSON.parse_string(FileAccess.get_file_as_string("res://data/gruta_%s.json" % i))
	_sw = int(d.sw)
	ar_ = str(d.get("arte", i))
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
	var mc := ShaderMaterial.new()              # terra batida e barro por cima das pedras (tools/terra_andares.py)
	mc.shader = load("res://scripts/cristal_chao.gdshader" if d.get("gelo", false) else "res://scripts/gruta_chao.gdshader")
	mc.set_shader_parameter("terra", load("res://assets/cavernas/cristal_chao.webp" if d.get("gelo", false) else "res://assets/cavernas/terra.webp"))
	if d.get("gelo", false):
		mc.set_shader_parameter("luz", load("res://assets/cavernas/a%s_luz.webp" % i))
		mc.set_shader_parameter("fase", load("res://assets/cavernas/cristal_fase.png"))
	_mc_chao = mc if d.get("gelo", false) else null
	mc.set_shader_parameter("onde", load("res://assets/cavernas/a%s_terra.webp" % i))
	mc.set_shader_parameter("tam", tam)
	mc.set_shader_parameter("meio", {"1": 0.318, "2": 0.300, "3": 0.230, "4": 0.314}.get(i, 0.31))
	mc.set_shader_parameter("tom", {"2": Vector3(0.90, 0.93, 1.0), "3": Vector3(0.74, 0.80, 0.86), "5": Vector3(0.86, 0.84, 0.84)}.get(i, Vector3.ONE))
	ch.material = mc
	_raiz.add_child(ch)
	var bl: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/gruta_lagos_%s.json" % i))
	var liso := {}                                # ou é só chão (4º andar)
	for b in d.get("liso", []):
		liso[Vector2i(int(b[0]), int(b[1]))] = true
	for cy in range(0, int(d.h), BL):                # pedaço sem arte é rocha maciça: tapa o chão com preto
		for cx in range(0, int(d.w), BL):
			if not _tem.has(Vector2i(cx, cy)) and not liso.has(Vector2i(cx, cy)):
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
	if d.has("rios"):                               # a linha já estendida até a água de cada lagoa (tools/arte_gruta_lagos.py)
		for r in JSON.parse_string(FileAccess.get_file_as_string("res://data/gruta_rios_%s.json" % i)):
			_rio(r)
	for q in d.get("quedas", []):
		_queda(q)
	var lz := Sprite2D.new()                    # luz e penumbra pintadas por cima do chão e da rocha
	lz.texture = load("res://assets/cavernas/a%s_luz.webp" % i)
	lz.centered = false
	lz.scale = tam / lz.texture.get_size()
	lz.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lz.z_index = -12
	_le_frente(i, lz.texture, tam)
	var mu := CanvasItemMaterial.new()
	mu.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	lz.material = mu
	_raiz.add_child(lz)
	_vao = null
	var af := ar_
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
			sq.texture = load("res://assets/cavernas/a%s_%s.webp" % [af, q[0]])
			sq.centered = false
			sq.scale = Vector2(0.5, 0.5)
			sq.position = Vector2(d.arco[0], d.arco[1])
			sq.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sq.z_index = q[1]
			_raiz.add_child(sq)
		_fachada = Sprite2D.new()                # por cima da paisagem
		_fachada.texture = load("res://assets/cavernas/a%s_fachada.webp" % af)
		_fachada.centered = false
		_fachada.scale = Vector2(0.5, 0.5)
		_fachada.position = Vector2(d.arco[0], d.arco[1])
		_fachada.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_fachada.z_index = -10
		_raiz.add_child(_fachada)
		var mg := _fachada.duplicate() as Sprite2D      # musgo no pé da escada: esconde a linha entre a pedra e o chão
		mg.texture = load("res://assets/cavernas/a%s_musgo.webp" % af)
		_raiz.add_child(mg)
		_feixe = Sprite2D.new()
		_feixe.texture = load("res://assets/cavernas/a%s_feixe.webp" % af)
		_feixe.centered = false
		_feixe.scale = Vector2(2, 2)
		_feixe.position = Vector2(float(d.porta[0]) - 210.0, float(d.porta[1]) - 24.0)
		_feixe.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_feixe.z_index = -9
		Torre._soma(_feixe)
		_raiz.add_child(_feixe)
	_pecas(ar_, lz.texture.get_image())
	if s == "gruta2" and it.main.monsters.gelo.salamandra._venceu > 0.0:      # quem já venceu a Salamandra antes de existir o 3º andar
		it.torre._vista["gruta3_aberta"] = true
	if s == "gruta3" and it.main.monsters.gelo.rei._venceu > 0.0:      # quem já venceu o Rei Cogumelo antes de existir o 4º andar
		it.torre._vista["gruta4_aberta"] = true
	if d.has("desce"):                          # 4º andar: a escada está sempre aberta
		_poco(Vector2(d.desce[0], d.desce[1]))
	if BAIXO.has(s) and PASSAGEM.has(s):
		if it.torre._vista.has(BAIXO[s] + "_aberta"):
			_poco(DESCIDA[s])
		if it.torre._vista.has(BAIXO[s]):
			_poco(PASSAGEM[s])
	if d.get("fungo", false):
		_monta_esporos()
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
	var z := Color(1, 0.78, 0.40, 0.0) if not d.get("gelo", false) else Color(0.70, 0.92, 1.0, 0.0)
	_po.color_ramp = Torre._rampa([z, Color(z, 0.60), Color(z, 0.45), z])
	Torre._soma(_po)
	_raiz.add_child(_po)
	if d.get("fungo", false):                   # aqui o ar é de esporos, não de âmbar
		_po.emitting = false
		_po.visible = false
	_ninhos.clear()
	var k := 0
	for q in d.salas:
		var l: Array = (BICHOS_GELO if d.get("gelo", false) else BICHOS_SALAO if d.has("campo") else BICHOS_FUNGO if d.get("fungo", false) else BICHOS).get(q[0], [])
		for j in l.size():
			var a := TAU * (0.13 + float(j) / l.size()) + k
			_ninhos.append({"t": l[j], "p": o() + Vector2(float(q[1]) + cos(a) * float(q[3]) * 0.52, float(q[2]) + 30.0 + sin(a) * float(q[4]) * 0.55), "k": "%s:%d:%d" % [s, k, j], "caiu": -1e9, "m": null})
			if l[j] in ["bambar", "cr_saltadora"] and j > 0 and l[j - 1] == l[j]:      # os besouros andam em grupinho
				for w in 12:
					var pb: Vector2 = _ninhos[-2].p + Vector2.from_angle(w * 2.4 + k) * Vector2(1.0, 0.7) * (58.0 + w * 4.0)
					if not barra(pb.x, pb.y) and not barra(pb.x + 16.0, pb.y) and not barra(pb.x - 16.0, pb.y):
						_ninhos[-1].p = pb
						break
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
	if d.has("campo"):
		campo.monta()
		for ni in _ninhos:
			if ni.has("parede"):
				continue
			for w in 24:                            # nem em cima de coluna, nem dentro do acampamento
				var lz_: Vector2 = ni.p + Vector2.from_angle(w * 2.4) * w * 16.0
				if not barra(lz_.x, lz_.y) and not barra(lz_.x + 40, lz_.y) and not barra(lz_.x - 40, lz_.y) and not campo.dentro_do_campo(lz_, 90.0):
					ni.p = lz_
					break
	if d.get("gelo", false):
		for ni in _ninhos:                          # ninguém nasce em cima de coluna ou de cristal
			for w in 30:
				var lz_: Vector2 = ni.p + Vector2.from_angle(w * 2.4) * w * 11.0
				if not barra(lz_.x, lz_.y) and not barra(lz_.x + 34, lz_.y) and not barra(lz_.x - 34, lz_.y) and not barra(lz_.x, lz_.y + 20):
					ni.p = lz_
					break
	if minerios == null:
		minerios = Minerios.new(self)
	minerios.monta()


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
	if minerios:
		minerios.limpa()
	if campo and campo.ligado:
		campo.desmonta()
	for q in _pedidos:                          # não deixa pedido de imagem pela metade
		if ResourceLoader.load_threaded_get_status(_caminho(q)) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(_caminho(q))
	_pedidos.clear()
	_tem.clear()
	_bl.clear()
	for k in _fr_no.keys():
		_tira_frente(k)
	_fr.clear()
	_celas.clear()
	_lag.clear()
	_mc_chao = null
	_rios.clear()
	_quedas.clear()
	_pocos.clear()
	_aneis.clear()
	_passo_agua = Vector2.INF
	if GameAudio.current:
		GameAudio.current.na_poca = false
	_ninhos.clear()
	for x in _obj:
		x.no.queue_free()
	_obj.clear()
	if _raiz:
		_raiz.queue_free()
		_raiz = null
	_esp.clear()
	_noite.clear()
	for f in _flut:
		f.no.queue_free()
	_flut.clear()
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


# faixa de água rasa ao longo da linha do meio; as pontas que entram numa lagoa se misturam com ela
func _rio(r: Dictionary) -> void:
	var q := PackedVector2Array()
	for i in range(0, r.p.size(), 2):
		q.append(Vector2(r.p[i], r.p[i + 1]))
	var l: Array = r.l
	var vt := PackedVector2Array()
	var uv := PackedVector2Array()
	var cs := PackedColorArray()
	var la := PackedVector2Array()
	var lb := PackedVector2Array()
	var s_ := 0.0
	for i in q.size():
		if i > 0:
			s_ += q[i].distance_to(q[i - 1])
		var g := (q[mini(i + 1, q.size() - 1)] - q[maxi(i - 1, 0)]).normalized().orthogonal()
		var m: float = float(l[i]) + 3.0
		for x in [1.0, 0.0, -1.0]:
			vt.append(q[i] + g * m * x)
			uv.append(Vector2(m * x, s_))
			cs.append(Color(0.5 + 0.5 * x, 0, 0))
		la.append(q[i] + g * float(l[i]) * 0.86)
		lb.append(q[i] - g * float(l[i]) * 0.86)
	var ix := PackedInt32Array()
	for i in q.size() - 1:
		for j in 2:
			var k := i * 3 + j
			ix.append_array([k, k + 1, k + 4, k, k + 4, k + 3])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = vt
	ar[Mesh.ARRAY_TEX_UV] = uv
	ar[Mesh.ARRAY_COLOR] = cs
	ar[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var no := MeshInstance2D.new()
	no.mesh = me
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/gruta_rio.gdshader")
	mt.set_shader_parameter("fase", fposmod(q[0].x * 0.37, 50.0))
	mt.set_shader_parameter("boca", Vector2(float(r.b[0]), s_ - float(r.b[1]) if float(r.b[1]) >= 0.0 else -1.0))
	mt.set_shader_parameter("quina", float(r.q[1]) - float(r.b[1]) if float(r.b[1]) >= 0.0 else 0.0)
	mt.set_shader_parameter("nasce", 1.0 if d.quedas.any(func(w): return Vector2(w[0], w[1]).distance_to(q[0]) < 70.0) else 0.0)
	no.material = mt
	no.z_index = -20
	_raiz.add_child(no)
	lb.reverse()
	la.append_array(lb)
	var re := Rect2(la[0], Vector2.ZERO)
	for v in la:
		re = re.expand(v)
	_rios.append({"mt": mt, "p": la, "r": re, "no": no})


func _na_lagoa(q: Vector2) -> bool:
	for l in _lag:
		if l.r.has_point(q) and Geometry2D.is_point_in_polygon(q, l.p):
			return true
	return false


# água que brota de uma fenda no alto da parede e cai até o pé
func _queda(q: Array) -> void:
	var l := float(q[2])
	var alto := float(q[3]) if q.size() > 3 else 206.0     # parede baixa: o buraco desce junto
	var bu := Sprite2D.new()                    # o buraco na parede, com borda de pedra e fundo
	bu.texture = load("res://assets/cavernas/buraco.webp")
	bu.scale = Vector2((l * 0.80 + 17.0) / 47.0, 1.0) * 0.5
	bu.position = Vector2(float(q[0]), float(q[1]) - alto + 4.0 + 50.0)
	bu.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bu.z_index = -15
	_raiz.add_child(bu)
	var me := QuadMesh.new()
	var w := l + 26.0
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector2(-w, 0), Vector2(w, 0), Vector2(w, alto + 24.0), Vector2(-w, 0), Vector2(w, alto + 24.0), Vector2(-w, alto + 24.0)]:
		sf.set_uv(v)
		sf.add_vertex(Vector3(v.x, v.y, 0))
	var no := MeshInstance2D.new()
	no.mesh = sf.commit()
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/gruta_queda.gdshader")
	mt.set_shader_parameter("larg", l)
	mt.set_shader_parameter("alto", alto)
	mt.set_shader_parameter("fase", fposmod(float(q[0]) * 0.37, 50.0))
	no.material = mt
	no.position = Vector2(float(q[0]), float(q[1]) - alto + 4.0)
	no.z_index = -14
	_raiz.add_child(no)
	var ne := CPUParticles2D.new()              # névoa no pé
	ne.texture = it.torre._floco
	ne.amount = 7
	ne.lifetime = 1.7
	ne.preprocess = 1.7
	ne.position = Vector2(float(q[0]), float(q[1]) + 2.0)
	ne.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ne.emission_rect_extents = Vector2(l, 5)
	ne.direction = Vector2(0, -1)
	ne.spread = 60.0
	ne.gravity = Vector2(0, -6)
	ne.initial_velocity_min = 8.0
	ne.initial_velocity_max = 24.0
	ne.scale_amount_min = 1.0
	ne.scale_amount_max = 2.3
	ne.z_index = -9
	var z := Color(0.65, 0.90, 1.0, 0.0)
	ne.color_ramp = Torre._rampa([z, Color(z, 0.16), Color(z, 0.10), z])
	ne.visible = false
	ne.emitting = false
	_raiz.add_child(ne)
	_quedas.append({"mt": mt, "no": no, "ne": ne, "p": Vector2(q[0], q[1]), "l": l})


# o Jin (ou outro) está com o pé na água rasa?
func raso(p: Vector2) -> bool:
	var q := p - o()
	for r in _rios:
		if r.r.has_point(q) and Geometry2D.is_point_in_polygon(q, r.p):
			return true
	return false


# descida com degraus; entra-se por cima (pelo norte)
func _poco(p: Vector2) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load("res://assets/cavernas/descida.webp")
	sp.scale = Vector2(0.5, 0.5)
	sp.position = p
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.z_index = -13
	_raiz.add_child(sp)
	_pocos.append({"no": sp, "p": p})
	return sp


# o chefe do andar caiu: o chão da sala dele afunda e mostra os degraus
func abre_descida(de := "gruta1") -> void:
	if it.torre._vista.has(BAIXO[de] + "_aberta"):
		return
	it.torre._vista[BAIXO[de] + "_aberta"] = true
	it.torre._grava()
	if s != de:
		return
	var sp := _poco(DESCIDA[de])
	sp.modulate.a = 0.0
	var c: Vector2 = o() + DESCIDA[de]
	it.player.shake = maxf(it.player.shake, 0.5)
	if it.player.global_position.distance_to(c) < 150.0:      # ninguém cai no buraco
		it.player.global_position = c + Vector2(0, -130)
	if GameAudio.current:
		GameAudio.current.hit(1.8, 0.24, 200.0, 50.0, 1.1, "lowpass")
	if Vfx.current:
		for k in 14:
			Vfx.current.spawn("bDust", c.x + randf_range(-110, 110), c.y + randf_range(-70, 80), 0, {"sc": randf_range(1.0, 1.9), "layer": "sorted", "delay": 0.07 * k})
			if k % 4 == 0:
				Vfx.current.spawn("bRockfall", c.x + randf_range(-70, 70), c.y + randf_range(-40, 40), 0, {"sc": 1.0, "layer": "sorted", "delay": 0.1 * k})
	sp.create_tween().tween_property(sp, "modulate:a", 1.0, 1.1).set_delay(0.35)
	it.main.hud_node.toast("O chão afundou! Há degraus para o %sº andar..." % BAIXO[de].substr(5), true)


func _anel(q: Vector2) -> void:
	var sp := Sprite2D.new()
	sp.texture = it.main.monsters.gelo.salamandra._anel_tex()
	sp.position = q
	sp.scale = Vector2(0.16, 0.08)
	sp.modulate = Color(0.75, 0.95, 1.0, 0.6)
	sp.z_index = -10
	_raiz.add_child(sp)
	var tw := sp.create_tween().set_parallel()
	tw.tween_property(sp, "scale", Vector2(0.62, 0.30), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(sp, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(sp.queue_free)


func _aguas(view: Rect2, q: Vector2) -> void:
	var tt := fmod(t, 600.0)
	for r in _rios:
		var on: bool = view.intersects(Rect2(r.r.position + o(), r.r.size).grow(60.0))
		r.no.visible = on
		if on:
			r.mt.set_shader_parameter("t", tt)
	var perto := 1e9
	for r in _quedas:
		var on: bool = view.grow(60.0).intersects(Rect2(r.p + o() + Vector2(-80, -240), Vector2(160, 300)))
		r.no.visible = on
		if r.ne.visible != on:
			r.ne.visible = on
			r.ne.emitting = on
		if on:
			r.mt.set_shader_parameter("t", tt)
		perto = minf(perto, q.distance_to(r.p))
	var au := GameAudio.current
	if au and perto < 520.0 and au.gate("quedagruta", 1, 0.42, 0.5):      # o chiado da queda, mais alto de perto
		au.hit(0.9, snappedf(0.045 * pow(1.0 - perto / 520.0, 1.4), 0.006) + 0.001, 1500.0, 900.0, 0.6, "lowpass")
	var molha: bool = raso(it.player.global_position) and it.player.jump_z < 6.0
	if au:
		au.na_poca = molha
	if molha and (_passo_agua == Vector2.INF or q.distance_to(_passo_agua) > (42.0 if it.player.running else 32.0)):
		_passo_agua = q
		_anel(q + Vector2(0, 2))
	elif not molha:
		_passo_agua = Vector2.INF


func _pecas(i: String, luz: Image) -> void:
	var T := {}                                # folhas do andar: "1", "1b"... (modelos diferentes da mesma peça)
	for l in ["", "b", "c", "d", "e", "f", "g", "h"]:
		if l == "g" and not d.has("campo") and not d.get("gelo", false):          # as colunas só existem no 4º andar
			continue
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
		if BAIXO.has(s) and PASSAGEM.has(s) and str(q[0]).begins_with("cascalho") and [DESCIDA[s], PASSAGEM[s]].any(func(w): return Rect2(w - Vector2(150, 135), Vector2(300, 270)).has_point(Vector2(q[1], q[2]))):
			continue                              # pedrinha solta não boia em cima dos degraus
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
		if not n in ["cipo", "archote", "escora", "veio", "teia", "teiachao"]:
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
		if d.get("gelo", false) and (n.begins_with("ambar") or n in ["coluna", "estal", "cogu", "pedra"]):
			no.add_child(_reflexo(T[q[0]][2], r, e, int(q[4]) == 1, ry))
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
		if n in ["cogu", "tocha", "archote", "veio", "folhao", "flor", "teia"]:
			cor = cor.lerp(Color.WHITE, 0.6)
		elif n.begins_with("ambar"):
			cor = cor.lerp(Color(0.95, 0.88, 0.80), 0.25) if not d.get("gelo", false) else cor.lerp(Color(0.80, 0.88, 0.96), 0.35)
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


# o piso polido devolve a peça de cabeça para baixo, apagando com a distância
func _reflexo(tx: Texture2D, r: Array, e: float, vira: bool, ry: float) -> Polygon2D:
	var w := float(r[2])
	var alto := minf(float(r[3]), 190.0 / e)
	var base := float(r[1]) + float(r[3])
	var po := Polygon2D.new()
	po.texture = tx
	po.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var x := w * e / 2.0
	var y0 := ry + 2.0 - ry * 0.9
	var h := alto * e * 0.62
	po.polygon = PackedVector2Array([Vector2(-x, y0), Vector2(x, y0), Vector2(x * 0.97, y0 + h), Vector2(-x * 0.97, y0 + h)])
	var u0 := float(r[0]) + (w if vira else 0.0)
	var u1 := float(r[0]) + (0.0 if vira else w)
	po.uv = PackedVector2Array([Vector2(u0, base - 4.0), Vector2(u1, base - 4.0), Vector2(u1, base - alto), Vector2(u0, base - alto)])
	var c := Color(0.62, 0.86, 1.0)
	po.vertex_colors = PackedColorArray([Color(c, 0.34), Color(c, 0.34), Color(c, 0.0), Color(c, 0.0)])
	po.z_index = -12
	return po


# ---------------------------------------------------------------- Bosque de Cogumelos: esporos e pó no andar inteiro
var _esp := {}                                # {veu, mt, finos, grossos, puf}
var _quem := Vector2.INF
func _floco_novo(n: int, vida: float, e0: float, e1: float, cor: Color, vel: float, soma: bool) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = it.torre._floco
	p.amount = n
	p.lifetime = vida
	p.preprocess = vida
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(780, 430)
	p.gravity = Vector2(0.6, 1.4)
	p.spread = 180.0
	p.initial_velocity_min = vel * 0.3
	p.initial_velocity_max = vel
	p.tangential_accel_min = -5.0
	p.tangential_accel_max = 5.0
	p.scale_amount_min = e0
	p.scale_amount_max = e1
	var z := Color(cor, 0.0)
	p.color_ramp = Torre._rampa([z, cor, Color(cor, cor.a * 0.35), Color(cor, cor.a * 0.9), z])      # acende e apaga enquanto desce
	if soma:
		Torre._soma(p)
	_raiz.add_child(p)
	return p


func _monta_esporos() -> void:
	var veu := ColorRect.new()                  # o pó que paira
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/elem_esporo.gdshader")
	mt.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	veu.material = mt
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veu.z_index = 42                            # debaixo da escuridão: o pó só aparece onde há luz
	_raiz.add_child(veu)
	_esp = {"veu": veu, "mt": mt,
		"finos": _floco_novo(90, 9.0, 0.05, 0.13, Color(0.62, 1.0, 0.80, 0.75), 11.0, true),
		"grossos": _floco_novo(26, 12.0, 0.16, 0.34, Color(0.40, 0.85, 0.66, 0.30), 7.0, true)}
	_monta_noite()
	_monta_flutua()
	_esp.finos.z_index = 45
	_esp.grossos.z_index = 46


# mini cogumelos que flutuam como águas-vivas pelo andar (arte do Samuel): vagam, pulsam, iluminam e, se o Jin encosta, estufam e soltam esporos
var _flut: Array = []
func _monta_flutua() -> void:
	var tx: Texture2D = load("res://assets/boss/rei/flutua.webp")
	for k in 10:
		var no := Node2D.new()
		var so := Sprite2D.new()
		so.texture = it.torre._floco
		so.modulate = Color8(4, 8, 10, 110)
		so.scale = Vector2(34, 13) / 16.0
		so.z_index = -11
		no.add_child(so)
		var s := Sprite2D.new()
		s.texture = tx
		s.region_enabled = true
		s.region_rect = Rect2((k % 5) * 200, 0, 200, 140)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		no.add_child(s)
		no.modulate.a = 0.0
		it.ysort.add_child(no)
		_flut.append({"no": no, "s": s, "so": so, "k": k % 5, "f": randf() * TAU, "e": randf_range(0.30, 0.46), "z": randf_range(70, 130), "v": Vector2.from_angle(randf() * TAU) * randf_range(9, 20), "a": 0.0, "est": 0.0, "some": -1.0})


func _flutua(view: Rect2, jin: Vector2, dt: float) -> void:
	var r := view.grow(170.0)
	for f in _flut:
		var no: Node2D = f.no
		if f.some >= 0.0:                          # estourou: volta noutro canto daqui a pouco
			f.some -= dt
			if f.some < 0.0:
				no.position = Vector2.ZERO
			continue
		if not r.has_point(no.position):
			var q := Vector2.INF
			for z in 8:                             # nasce na beira da tela, sobre chão de verdade
				q = r.position + Vector2(randf() * r.size.x, randf() * r.size.y)
				if (no.position != Vector2.ZERO and view.grow(20.0).has_point(q)) or parede(q.x, q.y):
					q = Vector2.INF
					continue
				break
			if q == Vector2.INF:
				f.a = 0.0
				no.modulate.a = 0.0
				continue
			no.position = q
			f.a = 0.0
			f.est = 0.0
			f.s.region_rect = Rect2(f.k * 200, 0, 200, 140)
		var pul := sin(t * 2.4 + f.f)                 # contrai o chapéu, sobe um pouco, abre e desce
		var imp := maxf(0.0, cos(t * 2.4 + f.f))
		f.v = f.v.rotated(sin(t * 0.31 + f.f) * 0.35 * dt)
		var p: Vector2 = no.position + f.v * dt * (0.5 + 1.1 * imp)
		if parede(p.x, p.y) and not parede(no.position.x, no.position.y):
			f.v = -f.v
		else:
			no.position = p
		var s: Sprite2D = f.s
		if f.est > 0.0:
			f.est += dt
			var k := 7 if f.est < 0.16 else (8 if f.est < 0.62 else 9)
			s.region_rect = Rect2((k - 5) * 200, 140, 200, 140)
			var u := minf(1.0, f.est / 0.62)
			s.scale = Vector2.ONE * f.e * (1.0 + 0.40 * u + 0.05 * sin(f.est * 40.0) * u)
			if f.est > 0.62 and not f.has("sop"):
				f["sop"] = true
				_sopro({"tam": Vector2(70, 50), "p": no.position - Vector2(0, f.z - 30.0)}, 26)
				if GameAudio.current:
					GameAudio.current.hit(0.4, 0.07, 1100.0, 300.0, 0.6, "bandpass")
			f.a = 1.0 if f.est < 0.62 else maxf(0.0, 1.0 - (f.est - 0.62) / 0.5)
			if f.est > 1.15:
				f.some = randf_range(5.0, 11.0)
				f.erase("sop")
				f.a = 0.0
		else:
			f.a = move_toward(f.a, 0.0 if parede(no.position.x, no.position.y) else 1.0, dt * 0.8)
			s.scale = Vector2(1.0 - 0.09 * pul, 1.0 + 0.08 * pul) * f.e
			if f.a > 0.8 and absf(jin.x - no.position.x) < 46.0 and absf(jin.y - no.position.y) < 30.0:
				f.est = 0.001
		s.position = Vector2(0, -f.z - 9.0 * sin(t * 1.2 + f.f))
		s.rotation = 0.16 * sin(t * 0.9 + f.f * 2.0) + clampf(f.v.x * 0.006, -0.12, 0.12)
		no.modulate.a = f.a


# escuridão de verdade no andar inteiro: um mapa de luz pequeno (1/6 da tela), multiplicado por cima de tudo. Só o que brilha abre o escuro
var _mc_chao: ShaderMaterial = null           # o piso polido do 5º andar: o brilho acompanha o Jin
var _noite := {}                              # {vp, fundo, no, sp, l}
const ESCURO := Color(0.105, 0.140, 0.185)
func _monta_noite() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(220, 110)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	var fu := ColorRect.new()
	fu.color = ESCURO
	fu.size = Vector2(400, 400)
	vp.add_child(fu)
	var no := Node2D.new()
	Torre._soma(no)
	vp.add_child(no)
	_raiz.add_child(vp)
	var sp := Sprite2D.new()
	sp.texture = vp.get_texture()
	sp.centered = false
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sp.z_index = 43
	var mt := CanvasItemMaterial.new()
	mt.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	sp.material = mt
	_raiz.add_child(sp)
	_noite = {"vp": vp, "no": no, "sp": sp, "l": [], "v": Rect2()}
	no.draw.connect(func():
		if _noite.is_empty():
			return
		var r: Rect2 = _noite.v
		var e := 1.0 / 6.0
		for f in _noite.l:
			var ra: float = f[1] * 1.55
			if not r.grow(ra).has_point(f[0]):
				continue
			var c: Vector2 = (f[0] - r.position) * e
			var cor: Color = f[3] if f.size() > 3 else Color(0.62, 1.0, 0.90)
			no.draw_texture_rect(it.torre._clara, Rect2(c - Vector2(ra, ra * 0.86) * e, Vector2(ra, ra * 0.86) * 2.0 * e), false, Color(cor, minf(1.0, f[2] * 0.92))))


func _escurece(v: Rect2, focos: Array) -> void:
	var l := focos.duplicate()
	var j := it.player.global_position
	l.append([j - Vector2(0, 40), 165.0, 0.44, Color(0.78, 0.88, 1.0)])      # um fiapo de claridade, para o Jin nunca sumir
	for m in it.main.monsters.list:
		if not m.dead and str(m.t).begins_with("cg_") and v.has_point(Vector2(m.x, m.y)):
			var la: bool = m.t == "cg_lanterna"
			var pu := 0.88 + 0.12 * sin(t * 2.3 + m.id)
			l.append([Vector2(m.x, m.y - (105.0 if la else 74.0)), 210.0 if la else 105.0, (0.85 if la else 0.55) * pu * float(m.fade)])
			if la:
				it._brilho(it.torre._clara, Vector2(m.x, m.y - 104.0), 120, 90, Color(0.40, 1.0, 0.95, 0.30 * pu * float(m.fade)))
	if Loot.current:                            # itens e moedas no chão guardam uma faísca própria, para ninguém perder o que caiu
		for q in Loot.current.drops:
			if v.has_point(Vector2(q.x, q.y)):
				l.append([Vector2(q.x, q.y - 8.0), 84.0, 0.92, Color(1.0, 0.86, 0.60)])
		for k in range(0, Loot.current.chao.size(), 3):
			var q: Dictionary = Loot.current.chao[k]
			if v.has_point(Vector2(q.x, q.y)):
				l.append([Vector2(q.x, q.y - 6.0), 62.0, 0.75, Color(1.0, 0.82, 0.50)])
	for f in _flut:
		if f.a > 0.02:
			var pu := 0.85 + 0.15 * sin(t * 2.1 + f.f)
			l.append([f.no.position + f.s.position, 118.0 + (70.0 if f.est > 0.0 else 0.0), 0.52 * f.a * pu])
			it._brilho(it.torre._clara, f.no.position + f.s.position, 52, 46, Color(0.40, 1.0, 0.92, 0.22 * f.a * pu))
	var w := v.grow(-220.0).grow(12.0)
	var ta := Vector2i(ceili(w.size.x / 6.0), ceili(w.size.y / 6.0))
	if _noite.vp.size != ta:
		_noite.vp.size = ta
	_noite.v = w
	_noite.l = l
	_noite.sp.global_position = w.position
	_noite.sp.scale = Vector2(6, 6)
	_noite.no.queue_redraw()


# solta um sopro de esporos do chapéu de um cogumelo
func _sopro(x: Dictionary, n: int) -> void:
	var p := _floco_novo(n, 2.6, 0.06, 0.17, Color(0.66, 1.0, 0.78, 0.85), 34.0, true)
	p.preprocess = 0.0
	p.one_shot = true
	p.explosiveness = 0.86
	p.damping_min = 9.0
	p.damping_max = 16.0
	p.gravity = Vector2(0, 5.0)
	p.emission_rect_extents = Vector2(x.tam.x * 0.30, x.tam.y * 0.12)
	p.global_position = x.p - Vector2(0, x.tam.y * 0.62)
	p.z_index = 45
	p.emitting = true
	p.finished.connect(p.queue_free)


func _esporos(view: Rect2, jin: Vector2, dt: float) -> void:
	var r := view.grow(60.0)
	_esp.veu.global_position = r.position
	_esp.veu.size = r.size
	_esp.mt.set_shader_parameter("t", fmod(t, 3000.0))
	_esp.mt.set_shader_parameter("canto", r.position - o())
	_esp.mt.set_shader_parameter("tam", r.size)
	_esp.mt.set_shader_parameter("jin", jin - o())
	_esp.finos.global_position = jin
	_esp.grossos.global_position = jin
	_flutua(view, jin, dt)
	var anda: bool = _quem.distance_to(jin) > 30.0 * dt
	_quem = jin
	for x in _obj:
		if not x.no.visible or x.n != "cogu":
			continue
		var d2: Vector2 = jin - x.p
		var perto: bool = absf(d2.x) < x.tam.x * 0.62 and absf(d2.y) < 44.0
		var k: float = x.get("k", 0.0)
		if perto and anda and t > float(x.get("puf", -9.0)):      # encostou: balança e solta esporos
			x["puf"] = t + 3.4
			x["k"] = 1.0
			k = 1.0
			_sopro(x, 16)
			if GameAudio.current:
				GameAudio.current.hit(0.35, 0.05, 900.0, 260.0, 0.6, "bandpass")
		elif k > 0.0:
			x["k"] = maxf(0.0, k - dt * 0.9)
		var resp := sin(t * 1.15 + x.fase)       # respiram devagar
		x.no.scale = Vector2(1.0 - 0.012 * resp, 1.0 + 0.018 * resp + 0.05 * k * sin(t * 15.0))
		x.no.rotation = 0.055 * k * sin(t * 11.0)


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
	for c in _pocos:                            # em volta do poço; pelo norte se entra
		var v: Vector2 = q - c.p
		if absf(v.x) < 112.0 and v.y > -84.0 and v.y < 90.0 and not (absf(v.x) < 76.0 and v.y < -16.0):
			return true
	for c in _celas.get(Vector2i(int(floor(px / 256.0)), int(floor(py / 256.0))), []):
		if Vector2((px - c.p.x) / (float(c.rx) + 7.0), (py - c.p.y) / (float(c.ry) + 3.0)).length_squared() < 1.0:
			return true
	return false


# ---------------------------------------------------------------- blocos de rocha
func _caminho(k: Vector2i) -> String:
	return "res://assets/cavernas/a%s/b_%d_%d.webp" % [s.substr(5), k.x, k.y]


# as pedras da borda têm altura (Samuel, 31/12): sul e diagonais entram na ordem de profundidade e tapam os pés de quem está atrás
var _fr := {}                                 # bloco -> [[y, pontos]]
var _fr_no := {}                              # bloco -> nós na tela
var _fr_mt: ShaderMaterial
func _le_frente(i: String, luz: Texture2D, tam: Vector2) -> void:
	_fr.clear()
	for q in JSON.parse_string(FileAccess.get_file_as_string("res://data/gruta_frente_%s.json" % i)):
		var k := Vector2i(int(q[1]), int(q[2]))
		var p := PackedVector2Array()
		for j in range(3, q.size(), 2):
			p.append(Vector2(q[j], q[j + 1]))
		if not _fr.has(k):
			_fr[k] = []
		_fr[k].append([float(q[0]), p])
	_fr_mt = ShaderMaterial.new()
	_fr_mt.shader = load("res://scripts/gruta_frente.gdshader")
	_fr_mt.set_shader_parameter("luz", luz)
	_fr_mt.set_shader_parameter("origem", o())
	_fr_mt.set_shader_parameter("tam", tam)


func _poe_frente(k: Vector2i, tx: Texture2D) -> void:
	var l: Array = []
	for q in _fr.get(k, []):
		var no := Polygon2D.new()
		var pt := PackedVector2Array()
		var uv := PackedVector2Array()
		var base := Vector2(k.x, q[0])
		for v in q[1]:
			pt.append(v - base)
			uv.append(v - Vector2(k))
		no.polygon = pt
		no.uv = uv
		no.texture = tx
		no.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		no.material = _fr_mt
		no.position = o() + base
		it.ysort.add_child(no)
		l.append(no)
	_fr_no[k] = l


func _tira_frente(k: Vector2i) -> void:
	for n in _fr_no.get(k, []):
		n.queue_free()
	_fr_no.erase(k)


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
				_poe_frente(k, b.texture)
	var fica := v.grow(1300.0)
	for k in _bl.keys():
		if not Rect2(Vector2(k), Vector2(BL, BL)).intersects(fica):
			_bl[k].queue_free()
			_bl.erase(k)
			_tira_frente(k)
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
	_aguas(view, q)
	var jin := it.player.global_position
	_po.global_position = jin
	if _mc_chao:
		_mc_chao.set_shader_parameter("olho", jin - o())
	if not _esp.is_empty():
		_esporos(view, jin, dt)
	var v := view.grow(40.0)
	for x in _obj:
		var r := Rect2(x.p - Vector2(x.tam.x / 2.0, x.tam.y), Vector2(x.tam.x, x.tam.y + 40.0))
		var on := r.intersects(v)
		x.no.visible = on
		if on and x.tam.y > 110.0:                 # atrás de um cristal grande o Jin continua à vista
			var tapa: bool = absf(jin.x - x.p.x) < x.tam.x * 0.40 and jin.y < x.p.y and jin.y > x.p.y - x.tam.y * 0.80
			x.spr.modulate.a = lerpf(x.spr.modulate.a, 0.50 if tapa else 1.0, 1.0 - exp(-dt * 7.0))
	_bichos(jin, view)
	if campo.ligado:
		campo.update(view, q, livre, dt)
	if minerios:
		minerios.anda(view, jin, dt)
	var sobe := smoothstep(620.0, 260.0, Vector2(q.x - float(d.porta[0]), (q.y - float(d.porta[1])) * 0.9).length())      # perto da escada a câmera sobe e mostra a boca
	it.player.cam_extra = Vector2(0, -92.0 * sobe) + it.main.monsters.gelo.tatu.cam + it.main.monsters.gelo.salamandra.cam + it.main.monsters.gelo.rei.cam + it.main.monsters.gelo.rainha.cam + campo.cam
	if not livre:
		return
	if absf(q.x - float(d.porta[0])) < 100.0 and q.y < float(d.porta[1]) + 30.0 and it.main.hud_node.stick_vector.y < -0.3:
		if CIMA.has(s):                         # sobe para o andar de cima, por onde veio
			var ac: String = CIMA[s]
			it.vai(ac, Interior.SALAS[ac][0] + (PASSAGEM[ac] if _por_atalho and PASSAGEM.has(ac) else DESCIDA[ac]) + Vector2(0, -122), 0, Color(0.02, 0.015, 0.03), 0.45, 0.8)
			return
		it.vai("bosque", BOCA + Vector2(0, 46), 4)
	for c in _pocos:
		if absf(q.x - c.p.x) < 84.0 and q.y > c.p.y - 66.0 and q.y < c.p.y + 20.0 and c.no.modulate.a > 0.9:
			if not BAIXO.has(s):
				campo.sem_andar()
				return
			_por_atalho = PASSAGEM.has(s) and c.p == PASSAGEM[s]
			entra(BAIXO[s])
			return
	if d.has("campo"):                          # sem chefe
		return
	var c := Vector2(d.chefe[0], d.chefe[1])
	var vis: Dictionary = it.torre._vista
	if not vis.has(s + "_chefe") and Vector2(q.x - c.x, (q.y - c.y) * 1.4).length() < (560.0 if s == "gruta1" else 1000.0):
		vis[s + "_chefe"] = true
		it.torre._grava()
		it.player.shake = maxf(it.player.shake, 0.35)
		it.main.hud_node.toast({"gruta1": "O chão treme... Algo enorme dorme debaixo destas pedras.", "gruta2": "A água se mexe sozinha... Ela escuta cada passo seu.", "gruta5": "Fios grossos descem do teto... Alguém muito grande tece lá em cima."}.get(s, "O chão respira... Os esporos caem como neve."))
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
		if s == "gruta2" and it.main.albi and not it.main.albi.tem and n.p.distance_to(o() + it.main.albi.LUGAR) < 640.0:
			continue                            # antes do resgate, ali só estão as três que batem na Albi
		var l: float = n.p.distance_to(jin)
		if l < 1500.0 and t - float(n.caiu) > (75.0 if d.has("campo") else VOLTA) and not view.grow(90.0).has_point(n.p) and not barra(n.p.x, n.p.y):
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
	var ge: bool = d.get("gelo", false)
	for x in _obj:
		if not LUZES.has(x.n) or not v.has_point(x.p) or (not _noite.is_empty() and x.n != "cogu"):      # no Bosque de Cogumelos só os cogumelos iluminam
			continue
		var l: Array = LUZES[x.n]
		var tocha: bool = x.n in ["tocha", "archote"]
		var f: float = 0.90 + 0.10 * sin(t * 1.25 + x.fase) if not tocha else 0.88 + 0.08 * sin(t * 11.0 + x.fase) + 0.06 * sin(t * 17.3 + x.fase * 2.0)
		var r: float = float(l[0]) * float(x.e)
		var c: Vector2 = x.p - Vector2(0, x.tam.y * (0.86 if x.n == "tocha" else (0.22 if tocha else 0.42)))
		if ge and x.n.begins_with("ambar"):
			l = [l[0], float(l[1]) * 0.50, 2]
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
				it._luz.draw_line(w - Vector2(12 * g, 0), w + Vector2(12 * g, 0), Color(1, 0.95, 0.75 if not ge else 1.0, 0.9 * g), 1.3, true)
				it._luz.draw_line(w - Vector2(0, 12 * g), w + Vector2(0, 12 * g), Color(1, 0.95, 0.75 if not ge else 1.0, 0.9 * g), 1.3, true)
		focos.append([c + Vector2(0, x.tam.y * 0.25), r * 1.15, 0.80 * f])
	for q in d.get("veios", []):                # âmbar que brota da parede
		var c := o() + Vector2(float(q[0]), float(q[1]) - 20.0)
		if v.has_point(c):
			var f := 0.88 + 0.12 * sin(t * 1.1 + float(q[0]))
			it._brilho(it.torre._clara if ge else it.torre._rad, c, 118.0 * float(q[2]), 108.0 * float(q[2]), Color(0.70, 0.92, 1, 0.17 * f) if ge else Color(1, 1, 1, 0.24 * f))
			focos.append([c + Vector2(0, 40), 165.0, 0.66 * f])
	for m in it.main.monsters.list if it.main.get("monsters") else []:      # a raivosa acende o chão em volta a cada batida
		if m.t == "ambarraiva" and not m.dead and v.has_point(Vector2(m.x, m.y)):
			var pu: float = it.main.monsters.pulso(m)
			it._brilho(it.torre._rad, Vector2(m.x, m.y - 26.0), 150.0 + 40.0 * pu, 118.0 + 30.0 * pu, Color(1.0, 0.95, 0.55, (0.16 + 0.44 * pu) * float(m.fade)))
			focos.append([Vector2(m.x, m.y - 10.0), 170.0, 0.55 + 0.25 * pu])
		elif m.t == "bambar" and not m.dead and v.has_point(Vector2(m.x, m.y)):      # os cristais da couraça guardam uma brasa
			var pb := (0.80 + 0.20 * sin(t * 2.0 + m.id)) * float(m.fade) * (1.5 if m.st in ["avisa", "abre", "mira", "queda"] else 1.0)
			it._brilho(it.torre._rad, Vector2(m.x, m.y - 18.0 - m.z), 44.0, 38.0, Color(1.0, 0.95, 0.75, 0.16 * pb))
			focos.append([Vector2(m.x, m.y - 14.0 - m.z), 74.0, 0.44 * pb])
	for l in _lag:
		var c: Vector2 = o() + l.c
		if v.has_point(c):
			it._brilho(it.torre._clara, c, l.r.size.x * 0.62, l.r.size.y * 0.66, Color(0.40, 0.85, 0.95, 0.07 + 0.015 * sin(t * 0.9)))
			focos.append([c, l.r.size.x * 0.55, 0.62])
	if campo.ligado:
		campo.luz(focos, v)
	if minerios:
		minerios.luz(focos, v)
	for r in _quedas:
		var c: Vector2 = o() + r.p
		if v.has_point(c):
			it._brilho(it.torre._clara, c - Vector2(0, 96), float(r.l) + 62.0, 150, Color(0.45, 0.85, 1.0, 0.13 + 0.02 * sin(t * 2.1 + c.x)))
			it._brilho(it.torre._clara, c + Vector2(0, 16), 130, 66, Color(0.45, 0.85, 1.0, 0.13))
			focos.append([c - Vector2(0, 40), 200.0, 0.62])
	for r in _rios:                             # a água guarda um pouco de claridade
		var ce: Vector2 = o() + r.r.get_center()
		if v.has_point(ce):
			focos.append([ce, 150.0, 0.34])
	for c in _pocos:
		if v.has_point(o() + c.p):
			focos.append([o() + c.p - Vector2(0, 30), 170.0, 0.5 * c.no.modulate.a])
	if _vao and s != "gruta1":                  # o vão da escada que sobe: um restinho de luz quente
		_vao.modulate = Color(1, 1, 1)
		_fachada.modulate = Color(0.86, 0.90, 1.0)
		_feixe.modulate = Color(1.0, 0.86, 0.62, 0.13 + 0.02 * sin(t * 0.8))
		focos.append([o() + Vector2(d.porta[0], float(d.porta[1]) + 70.0), 300.0, 0.66])
	elif _vao:                                  # a claridade do Bosque entra pela boca e desce a escada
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
	if it.main.albi:
		it.main.albi.luz(it, focos)
	if Loot.efe != null:                      # tocha, lanterna, olhar noturno, fogueira
		focos.append_array(Loot.efe.focos())
	if ge:
		it.main.monsters.salao.luz(it, focos, v)
		it.main.monsters.gelo.rainha.luz(it, focos)
	if s == "gruta3":
		it.main.monsters.gelo.rei.luz(it, focos)
	if not _noite.is_empty():
		_escurece(v, focos)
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
