class_name MapaMundo
extends Control

signal fechou          # volta para o mapa do medalhão
# Mapa-múndi de Gaia (dados em data/gaia.json, versão 3, gerados por tools/gerar_mundo.py).
# Dois níveis: células hexagonais de terreno agrupadas em regiões de 19 células. O terreno é uma malha só
# (desenhada pela placa de vídeo, nítida em qualquer zoom); rios com brilho correndo, estradas, fronteiras,
# muralha, névoa animada sobre o que ninguém conhece, seleção pulsando, sons e a fonte Gaia em todo texto.
# Camadas: Terreno, Reinos, Mana e Conhecimento. Toque numa região para ver os dados dela.

const FONTE := "res://assets/menu/gaia.woff2"
const DADOS := "res://data/gaia.json"
const COR := {"mar": Color8(31, 74, 115), "lago": Color8(61, 120, 176), "litoral": Color8(205, 179, 129),
	"campos": Color8(201, 165, 74), "planicies": Color8(127, 154, 74), "floresta_temperada": Color8(47, 90, 44),
	"bosque_ambar": Color8(200, 102, 30), "montanhas": Color8(139, 132, 150), "corrompida": Color8(90, 42, 99)}
const REINO := {"Reino Nobre": Color("#d6453a"), "Reino Inferior": Color("#3f9d6a"), "Reino Desconhecido": Color("#9b4fd1")}
const CONHEC := {"UNKNOWN": ["Desconhecida", Color("#20232b")], "SUSPECTED": ["Ouvi falar", Color("#6d6a62")],
	"DISCOVERED": ["Descoberta", Color("#b9a36a")], "MAPPED": ["Mapeada", Color("#c7b46b")],
	"EXPLORED": ["Explorada", Color("#f2b145")], "DOCUMENTED": ["Documentada", Color("#ffe39a")]}
const DIRS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)]
const AMBAR := Color("#f2b145")
const TINTA := Color("#f6ead0")
const MADEIRA := Color(0.165, 0.125, 0.09, 0.94)
const BORDA := Color("#6b5134")
const Z_MIN_FATOR := 0.95
const Z_MAX := 9.0

var top: Node                     # HudTop (para chegar ao jogo: clima, hora)
var M: Dictionary = {}
var R := 11.0
var cel: Array = []               # cada célula: {q, r, regiao, bioma, altitude, umidade, rio, estrada, alem, pos}
var por_qr := {}
var regs := {}                    # id -> região (Dictionary do JSON + "cels" + "borda")
var camada := "terreno"
var com_nevoa := true
var sel: Dictionary = {}
var marcadas := {}
var cam := Vector2.ZERO
var z := 1.0
var t := 0.0
var pronto := false

var _fonte: Font
var _area: Control
var _mundo: Node2D
var _terreno: MeshInstance2D
var _linhas: Node2D
var _estradas: Node2D
var _rios: Node2D
var _nevoa: MeshInstance2D
var _selecao: Node2D
var _sobre: Control
var _luz: ColorRect
var _painel: PanelContainer
var _p_nome: Label
var _p_sub: Label
var _p_dados: GridContainer
var _p_rola: Rolagem
var _b_entrar: Button
var _b_marcar: Button
var _meta: Label
var _camadas := {}
var _b_nevoa: Button
var _tween: Tween
# toque
var _toques := {}
var _arrasto_ini := Vector2.ZERO
var _cam_ini := Vector2.ZERO
var _pinca_d := 0.0
var _pinca_z := 1.0
var _moveu := 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fonte = load(FONTE)
	_carregar_icones()
	theme = Theme.new()
	theme.default_font = _fonte
	theme.default_font_size = 14
	_carregar_marcas()
	_montar_tela()
	if not resized.is_connected(_ao_redimensionar):
		resized.connect(_ao_redimensionar)
	if not get_viewport().size_changed.is_connected(_cobrir_tela):
		get_viewport().size_changed.connect(_cobrir_tela)
	_cobrir_tela()


# ---------------------------------------------------------------- abrir e fechar
func _cobrir_tela() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size


func abrir() -> void:
	_cobrir_tela()
	if not pronto:
		_carregar()
	visible = true
	_descobre()
	cam = _ponto_jin()
	z = _z_cobre() * 2.4
	_marcar_selecao({})
	_atualizar_meta()
	if _tween:
		_tween.kill()
	modulate.a = 0.0
	_mundo.scale = Vector2.ONE * z * 0.9
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.28)
	_tween.tween_method(func(v: float): _aplicar_cam(v), z * 0.9, z, 0.35)
	_som("abrir")
	_sacudir_rosas()


# 1.2.5: monta o mapa e o desenha uma vez, quase transparente, durante a tela de carregamento do jogo.
# Assim a primeira abertura não para o jogo para ler os dados, montar a malha e mandar as imagens para a placa.
var aquecido := false


func aquecer() -> void:
	if aquecido or visible:
		return
	aquecido = true
	if not pronto:
		_carregar()
	modulate.a = 0.05
	visible = true
	_descobre()
	cam = _ponto_jin()
	z = _z_cobre() * 2.4
	_mundo.scale = Vector2.ONE * z
	_aplicar_cam(z)
	for i in 3:
		await RenderingServer.frame_post_draw
	if modulate.a < 0.06:
		visible = false
		modulate.a = 1.0


func fechar(voltar := true) -> void:
	if not visible:
		return
	_som("fechar")
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.18)
	_tween.tween_callback(func():
		visible = false
		if voltar:
			fechou.emit())


func atualizar() -> void:
	_atualizar_meta()


# ---------------------------------------------------------------- dados
func _carregar() -> void:
	var txt := FileAccess.get_file_as_string(DADOS)
	M = JSON.parse_string(txt)
	R = float(M.celula.raio)
	var campos: Array = M.celulas.campos
	var iq := campos.find("q")
	var ir := campos.find("r")
	var ireg := campos.find("regiao")
	var ib := campos.find("bioma")
	var ia := campos.find("altitude")
	var iu := campos.find("umidade")
	var irio := campos.find("rio")
	var iest := campos.find("estrada")
	var ialem := campos.find("alem_da_muralha")
	for d in M.celulas.dados:
		var q := int(d[iq])
		var r := int(d[ir])
		var c := {"q": q, "r": r, "regiao": d[ireg], "bioma": d[ib], "altitude": float(d[ia]), "umidade": float(d[iu]),
			"rio": float(d[irio]), "estrada": int(d[iest]), "alem": int(d[ialem]) == 1, "pos": _ctr(q, r)}
		cel.append(c)
		por_qr[Vector2i(q, r)] = c
	for r in M.regioes:
		r["cels"] = []
		r["borda"] = PackedVector2Array()
		regs[r.id] = r
	for c in cel:
		var rg: Dictionary = regs[c.regiao]
		rg.cels.append(c)
		for i in 6:
			var n = _viz(c, i)
			if n == null or n.regiao != c.regiao:
				rg.borda.append(_vert(c.pos, i))
				rg.borda.append(_vert(c.pos, i + 1))
	_construir_mundo()
	var b := _bosque()
	cam = _vec(b.centro)
	z = _z_cobre() * 1.8
	pronto = true
	_ao_redimensionar()
	_marcar_selecao({})


func _ctr(q: int, r: int) -> Vector2:
	return Vector2(R * sqrt(3.0) * (q + r / 2.0), R * 1.5 * r)


func _vert(p: Vector2, i: int, s := -1.0) -> Vector2:
	var a := deg_to_rad(60.0 * i - 30.0)
	return p + Vector2(cos(a), sin(a)) * (R if s < 0.0 else s)


func _viz(c: Dictionary, i: int):
	return por_qr.get(Vector2i(c.q, c.r) + DIRS[i])


static func _vec(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


static func _hash(q: int, r: int) -> float:
	var n := (q * 374761393 + r * 668265263) & 0xFFFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0


func _bosque() -> Dictionary:
	return regs[M.regiao_inicial]


# ---------------------------------------------------------------- mundo (desenho)
func _construir_mundo() -> void:
	_terreno.mesh = _malha_terreno()
	_nevoa.mesh = _malha_nevoa()
	_construir_rios()
	_linhas.queue_redraw()
	_estradas.queue_redraw()


func _cor_celula(c: Dictionary) -> Color:
	var rg: Dictionary = regs[c.regiao]
	var agua: bool = c.bioma == "mar" or c.bioma == "lago"
	match camada:
		"reinos":
			if agua:
				return Color("#203a55")
			return REINO.get(rg.reino, Color("#5b5546")) if rg.reino != null else Color("#5b5546")
		"mana":
			if c.bioma == "mar":
				return Color("#14283d")
			var k: float = rg.mana.concentracao
			if rg.mana.tipo == "corrompida":
				return Color8(int(140 + k * 100), 40, int(150 + k * 80))
			return Color8(int(60 + k * 190), int(50 + k * 130), int(30 + k * 20))
		"conhecimento":
			if c.bioma == "mar":
				return Color("#14283d")
			return CONHEC[rg.conhecimento][1]
	var base: Color = COR[c.bioma]
	if agua:
		var s := 0.94 + (_hash(c.q, c.r) - 0.5) * 0.06
		return Color(base.r * s, base.g * s, base.b * s)
	# luz do noroeste: mais claro onde o terreno sobe em relação à célula de cima à esquerda
	var nw = por_qr.get(Vector2i(c.q, c.r - 1))
	var luz := 0.0
	if nw != null and nw.bioma != "mar":
		luz = (c.altitude - nw.altitude) * (2.2 if c.bioma == "montanhas" else 1.2)
	var sh := clampf(0.86 + c.altitude * 0.34 + luz, 0.68, 1.3) + (_hash(c.q, c.r) - 0.5) * 0.06
	var cor := Color(base.r * sh, base.g * sh, base.b * sh)
	if c.bioma == "montanhas" and c.altitude > 1.02:
		cor = cor.lerp(Color8(236, 238, 244), 0.65)
	return cor


func _malha_terreno() -> ArrayMesh:
	var v := PackedVector2Array()
	var cores := PackedColorArray()
	var idx := PackedInt32Array()
	for c in cel:
		_hex(v, cores, idx, c.pos, R + 0.6, _cor_celula(c))
	return _malha(v, cores, idx)


func _malha_nevoa() -> ArrayMesh:
	var v := PackedVector2Array()
	var cores := PackedColorArray()
	var idx := PackedInt32Array()
	for c in cel:
		var k: String = regs[c.regiao].conhecimento
		if k != "UNKNOWN" and k != "SUSPECTED":
			continue
		var nuvem := 0.06 * sin(c.pos.x * 0.05 + c.pos.y * 0.03) + 0.05 * (_hash(c.q * 3, c.r * 7) - 0.5)
		var a := (0.72 if k == "UNKNOWN" else 0.38) + nuvem
		_hex(v, cores, idx, c.pos, R + 1.4, Color(0.05, 0.06, 0.09, a))
	return _malha(v, cores, idx)


func _hex(v: PackedVector2Array, cores: PackedColorArray, idx: PackedInt32Array, p: Vector2, s: float, cor: Color) -> void:
	var b := v.size()
	for i in 6:
		v.append(_vert(p, i, s))
		cores.append(cor)
	for k in [0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5]:
		idx.append(b + k)


static func _malha(v: PackedVector2Array, cores: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	if v.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# curva suave pelos centros das células (Catmull-Rom)
func _suave(cels: Array) -> PackedVector2Array:
	var pts: Array = []
	for qr in cels:
		pts.append(_ctr(int(qr[0]), int(qr[1])))
	var out := PackedVector2Array()
	if pts.size() < 3:
		for p in pts:
			out.append(p)
		return out
	for i in pts.size() - 1:
		var p0: Vector2 = pts[maxi(0, i - 1)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(pts.size() - 1, i + 2)]
		for k in 4:
			var s := k / 4.0
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s))
	out.append(pts[-1])
	return out


func _construir_rios() -> void:
	for f in _rios.get_children():
		f.queue_free()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float comprimento = 100.0;
void fragment() {
	// brilho correndo rio abaixo
	float onda = sin(UV.x * comprimento * 0.35 - TIME * 3.0);
	float b = smoothstep(0.75, 1.0, onda) * smoothstep(0.15, 0.5, UV.y) * smoothstep(0.85, 0.5, UV.y);
	COLOR.rgb = mix(COLOR.rgb, vec3(0.78, 0.9, 1.0), b * 0.55);
}"""
	for rio in M.rios:
		var pts := _suave(rio.celulas)
		var comp := 0.0
		for i in pts.size() - 1:
			comp += pts[i].distance_to(pts[i + 1])
		var margem := Line2D.new()
		margem.points = pts
		margem.width = 4.2
		margem.default_color = Color(0.04, 0.1, 0.18, 0.55)
		var agua := Line2D.new()
		agua.points = pts
		agua.width = 2.6
		agua.default_color = Color("#4f95d8")
		agua.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("comprimento", comp)
		agua.material = mat
		for l in [margem, agua]:
			l.joint_mode = Line2D.LINE_JOINT_ROUND
			l.begin_cap_mode = Line2D.LINE_CAP_ROUND
			l.end_cap_mode = Line2D.LINE_CAP_ROUND
			l.antialiased = true
			_rios.add_child(l)


func _desenhar_estradas() -> void:
	if not pronto:
		return
	for e in M.estradas:
		var pts := _suave(e.celulas)
		_estradas.draw_polyline(pts, Color(0.35, 0.25, 0.14, 0.55), 1.9, true)
		var acc := 0.0
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var l := a.distance_to(b)
			var s := 0.0
			while s < l:
				if fmod(acc + s, 5.5) < 3.0:
					var e2 := minf(l, s + 1.0)
					_estradas.draw_line(a.lerp(b, s / l), a.lerp(b, e2 / l), Color("#e8d7a8"), 1.2, true)
				s += 1.0
			acc += l


func _desenhar_linhas() -> void:
	if not pronto:
		return
	# fronteiras das regiões
	var fina := PackedVector2Array()
	for id in regs:
		fina.append_array(regs[id].borda)
	_linhas.draw_multiline(fina, Color(0.08, 0.05, 0.03, 0.28), 0.7, true)
	# fronteiras dos reinos e a muralha
	for c in cel:
		var rc: Dictionary = regs[c.regiao]
		for i in 6:
			var n = _viz(c, i)
			if rc.reino != null and rc.reino != "Reino Desconhecido":
				var rn = regs[n.regiao] if n != null else null
				if n == null or (rn.reino != rc.reino and n.bioma != "mar"):
					_linhas.draw_line(_vert(c.pos, i, R * 0.92), _vert(c.pos, i + 1, R * 0.92), REINO[rc.reino], 1.6, true)
			if not c.alem and n != null and n.alem and n.bioma != "mar":
				var a := _vert(c.pos, i)
				var b := _vert(c.pos, i + 1)
				_linhas.draw_line(a, b, Color("#1a1418"), 4.4, true)
				_linhas.draw_line(a, b, Color("#a19a96"), 2.6, true)
				_linhas.draw_circle((a + b) / 2.0, 1.0, Color("#8fdcff"))


func _desenhar_selecao() -> void:
	if sel.is_empty():
		return
	var pulso := 0.5 + 0.5 * sin(t * 4.0)
	_selecao.draw_multiline(sel.borda, Color(1.0, 0.69, 0.27, 0.18 + 0.15 * pulso), 7.0 / z + 3.0, true)
	_selecao.draw_multiline(sel.borda, Color("#ffd47a"), 3.2 / z + 1.2, true)


# ---------------------------------------------------------------- medalhões (no tamanho da tela)
# Arte do Gemini em camadas (assets/mapa/icones): fundo colorido, desenho do centro, borda rúnica e o brilho
# das runas, que corre em volta do anel. Cada tipo tem um movimento próprio; tocar numa região faz o
# medalhão dela dar um pulo.
const ICONES := "res://assets/mapa/icones/"
const COR_FUNDO := {"capital": "#a4342d", "cidade": "#b77835", "vila": "#d9c59b", "bosque": "#d58432", "marco": "#24384f",
	"torre": "#866541", "catarata": "#3d7096", "portao": "#896a44", "ruinas": "#907d59", "pedra_runica": "#867352",
	"moinho": "#d6be94", "floresta": "#42744e", "mina": "#57473a", "porto": "#497a99", "corrompido": "#5e3084", "covil": "#412443"}
const RAIO := {"capital": 24.0, "cidade": 21.0, "vila": 18.0, "bosque": 24.0, "marco": 19.0, "torre": 19.0, "catarata": 19.0,
	"portao": 19.0, "corrompido": 21.0}
# luz atrás do medalhão: [cor, força, velocidade do pulso]
const LUZ_TIPO := {"capital": [Color("#ffd36b"), 0.55, 2.0], "bosque": [Color("#ffb347"), 0.85, 1.6],
	"marco": [Color("#8fdcff"), 0.75, 2.3], "torre": [Color("#8fdcff"), 0.45, 1.8], "catarata": [Color("#9fe6ff"), 0.5, 2.6],
	"corrompido": [Color("#c26bff"), 0.8, 2.8], "pedra_runica": [Color("#ffb347"), 0.5, 1.4]}
var _tex := {}
var _anel: Texture2D
var _anel_brilho: Texture2D
var _luz_tex: Texture2D
var _lista: Array = []        # [tipo, ponto na tela, raio, fase, região, nome, sub]
var _sel_t := -10.0
var _sobre_luz: Control


func _carregar_icones() -> void:
	for k in COR_FUNDO:
		_tex[k] = load(ICONES + "arte_%s.png" % k)
	_anel = load(ICONES + "anel.png")
	_anel_brilho = load(ICONES + "anel_brilho.png")
	_luz_tex = load(ICONES + "luz.png")


func _montar_lista() -> void:
	_lista.clear()
	if not pronto:
		return
	var vs := _sobre.size
	var zc := _z_cobre()
	var escala := clampf(0.85 + (z / zc) * 0.08, 0.9, 1.3)
	var aqui: String = _regiao_jin().id
	for id in regs:
		var r: Dictionary = regs[id]
		var conhecido: bool = not com_nevoa or r.conhecimento != "UNKNOWN"
		var itens: Array = []
		for a in r.assentamentos:
			var tipo := {"Capital": "capital", "Cidade": "cidade"}.get(a.tipo, "vila") as String
			itens.append([a.celula, tipo, a.nome, a.tipo + (" (futuro)" if a.get("futuro", false) else "")])
		if r.fixa == "bosque_de_ambar":
			itens.append([r.marcos[0].celula, "bosque", r.nome, "o Jin está aqui" if id == aqui else ""])
		elif r.nome == "Reino Desconhecido":
			itens.append([null, "corrompido", r.nome, ""])
		elif r.nome != null and r.assentamentos.is_empty():
			var tipo_m := "marco"
			for p in r.pontos_de_interesse:
				tipo_m = {"torre": "torre", "cachoeira": "catarata", "portao": "portao"}.get(p.tipo, tipo_m)
			itens.append([r.marcos[0].celula, tipo_m, r.nome, "o Jin está aqui" if id == aqui else ""])
		if z > zc * 2.6 and conhecido:
			for p in r.pontos_de_interesse:
				if p.tipo in ["ruinas", "pedra_runica", "moinho"]:
					itens.append([p.celula, p.tipo, "", ""])
		for it in itens:
			if not conhecido and it[1] != "bosque":
				continue
			var mp: Vector2 = _ctr(int(it[0][0]), int(it[0][1])) if it[0] != null else _vec(r.centro)
			var sp := _tela(mp)
			if sp.x < -60 or sp.y < -60 or sp.x > vs.x + 60 or sp.y > vs.y + 60:
				continue
			var raio: float = RAIO.get(it[1], 15.0) * escala
			_lista.append([it[1], sp, raio, fmod(mp.x * 0.013 + mp.y * 0.007, TAU), id, it[2], it[3]])


func _pulo(id: String) -> float:
	# o medalhão da região tocada cresce e volta, quicando
	if sel.is_empty() or sel.id != id:
		return 1.0
	var d := t - _sel_t
	if d > 0.6:
		return 1.0
	return 1.0 + 0.35 * exp(-d * 7.0) * sin(d * 22.0 + 0.6)


func _desenhar_sobre() -> void:
	if not pronto:
		return
	var fs := int(clampf(9.0 + (z / _z_cobre()) * 1.0, 11.0, 15.0))
	# primeiro as luzes atrás, depois os medalhões, depois os nomes (os nomes nunca ficam por baixo)
	for m in _lista:
		var lz = LUZ_TIPO.get(m[0])
		if lz == null:
			continue
		var pulso := 0.5 + 0.5 * sin(t * float(lz[2]) + float(m[3]))
		var rr: float = m[2] * (2.1 + 0.35 * pulso)
		var c: Color = lz[0]
		c.a = float(lz[1]) * (0.45 + 0.55 * pulso)
		_sobre.draw_texture_rect(_luz_tex, Rect2(m[1] - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, c)
	for m in _lista:
		_medalhao(m[0], m[1], m[2] * _pulo(m[4]), m[3])
	for id in marcadas:
		if regs.has(id) and (not com_nevoa or regs[id].conhecimento != "UNKNOWN" or regs[id].fixa != null):
			_bandeira(_tela(_vec(regs[id].centro)))
	MapaLugar.pino(_sobre, _tela(_ponto_jin()), _retrato_jin, 17.0, t, NAN)
	for m in _lista:
		if m[5] != "":
			var y: float = m[2] + fs + 1.0
			_texto(m[5], m[1] + Vector2(0, y), fs, TINTA)
			if m[6] != "" and z > _z_cobre() * 1.6:
				_texto(m[6], m[1] + Vector2(0, y + fs - 1.0), fs - 3, Color("#e2c98d"))


func _medalhao(tipo: String, p: Vector2, raio: float, fase: float) -> void:
	var cv := _sobre
	# sombra e fundo
	cv.draw_circle(p + Vector2(0, raio * 0.14), raio * 0.98, Color(0, 0, 0, 0.38))
	var fundo := Color(COR_FUNDO.get(tipo, "#867352"))
	cv.draw_circle(p, raio * 0.88, fundo.darkened(0.25))
	cv.draw_circle(p + Vector2(-raio * 0.08, -raio * 0.1), raio * 0.74, fundo.lightened(0.06))
	# desenho do centro, com o movimento de cada tipo
	var tam := raio * 1.46
	var off := Vector2.ZERO
	var rot := 0.0
	var esc := 1.0
	match tipo:
		"capital":
			off.y = sin(t * 2.0 + fase) * raio * 0.05
		"bosque":
			rot = sin(t * 1.3 + fase) * 0.05
		"marco":
			off.y = sin(t * 2.3 + fase) * raio * 0.09
		"catarata", "torre":
			off.y = sin(t * 1.5 + fase) * raio * 0.03
		"corrompido":
			esc = 1.0 + 0.07 * sin(t * 2.8 + fase)
		"moinho":
			rot = sin(t * 0.9 + fase) * 0.03
		_:
			esc = 1.0 + 0.02 * sin(t * 1.2 + fase)
	var art: Texture2D = _tex.get(tipo)
	if art:
		# o balanço da árvore nasce do pé dela
		var pe := Vector2(0, tam * 0.42) if rot != 0.0 else Vector2.ZERO
		cv.draw_set_transform(p + off + pe, rot, Vector2(esc, esc))
		cv.draw_texture_rect(art, Rect2(Vector2(-tam, -tam) / 2.0 - pe, Vector2(tam, tam)), false)
	# borda rúnica girando devagar
	cv.draw_set_transform(p, t * 0.12 + fase, Vector2.ONE)
	cv.draw_texture_rect(_anel, Rect2(-Vector2(raio, raio), Vector2(raio, raio) * 2.0), false)
	cv.draw_set_transform_matrix(Transform2D.IDENTITY)
	if tipo == "bosque":
		var pulso := fmod(t * 0.8, 1.0)
		cv.draw_arc(p, raio + 2.0 + pulso * 14.0, 0, TAU, 48, Color(1.0, 0.82, 0.4, 0.65 * (1.0 - pulso)), 2.0, true)


# luzes por cima (camada que soma luz): o brilho das runas correndo, o olho da Torre, a runa da pedra
func _desenhar_luz() -> void:
	if not pronto:
		return
	var cv := _sobre_luz
	for m in _lista:
		var p: Vector2 = m[1]
		var raio: float = m[2] * _pulo(m[4])
		var vel := 1.6 if m[0] in ["bosque", "capital", "marco"] else 0.9
		cv.draw_set_transform(p, t * vel + float(m[3]) * 3.0, Vector2.ONE)
		cv.draw_texture_rect(_anel_brilho, Rect2(-Vector2(raio, raio), Vector2(raio, raio) * 2.0), false, Color(1, 1, 1, 0.9))
		cv.draw_set_transform_matrix(Transform2D.IDENTITY)
		var pulso := 0.5 + 0.5 * sin(t * 2.2 + float(m[3]))
		match m[0]:
			"torre":
				_ponto_luz(p + Vector2(0, -raio * 0.44), raio * 0.32, Color(0.55, 0.86, 1.0, 0.35 + 0.5 * pulso))
			"pedra_runica":
				_ponto_luz(p + Vector2(0, -raio * 0.05), raio * 0.38, Color(1.0, 0.7, 0.28, 0.25 + 0.55 * pulso))
			"marco":
				_ponto_luz(p + Vector2(0, sin(t * 2.3 + float(m[3])) * raio * 0.09), raio * 0.45, Color(0.55, 0.86, 1.0, 0.2 + 0.35 * pulso))
			"corrompido":
				_ponto_luz(p, raio * 0.5, Color(0.75, 0.4, 1.0, 0.2 + 0.45 * pulso))
			"catarata":
				_ponto_luz(p + Vector2(0, raio * 0.25), raio * 0.4, Color(0.7, 0.92, 1.0, 0.15 + 0.3 * (0.5 + 0.5 * sin(t * 5.0))))


func _ponto_luz(p: Vector2, r: float, c: Color) -> void:
	_sobre_luz.draw_texture_rect(_luz_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)


# marca do jogador: estandarte âmbar com uma runa, balançando ao vento
func _bandeira(p: Vector2) -> void:
	var cv := _sobre
	var base := p + Vector2(0, -2)
	var topo := base + Vector2(0, -24)
	var tinta := Color("#1c120a")
	cv.draw_line(base, topo, tinta, 3.0, true)
	cv.draw_line(base, topo, Color("#c9a46a"), 1.4, true)
	var o := sin(t * 3.0) * 2.0
	var pts := PackedVector2Array([topo, topo + Vector2(14, 3 + o * 0.3), topo + Vector2(11, 8 + o * 0.5), topo + Vector2(14, 13 + o * 0.3), topo + Vector2(0, 12)])
	cv.draw_colored_polygon(pts, AMBAR)
	pts.append(pts[0])
	cv.draw_polyline(pts, tinta, 1.5, true)
	cv.draw_line(topo + Vector2(5, 3), topo + Vector2(5, 10), tinta, 1.4, true)
	cv.draw_line(topo + Vector2(5, 5), topo + Vector2(8, 3.5 + o * 0.2), tinta, 1.2, true)
	cv.draw_circle(base, 2.5, tinta)


func _texto(s: String, p: Vector2, fs: int, cor: Color) -> void:
	var w := _fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var o := p - Vector2(w / 2.0, 0)
	_sobre.draw_string_outline(_fonte, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.06, 0.04, 0.02, 0.92))
	_sobre.draw_string(_fonte, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, cor)


# ---------------------------------------------------------------- rosas dos ventos
# Duas rosas no canto direito: a de baixo aponta para o norte (o mapa não gira, então ela só balança e
# assenta como uma bússola de verdade); a de cima aponta do centro da vista para onde o Jin está e brilha
# quando ele aparece na tela. Tocar na do norte mostra Gaia inteira; tocar na do Jin voa até ele.
const ROSA_D := 58.0
var _rosa_tex := {}
var _retrato_jin: Texture2D = preload("res://assets/hud/jin_medalhao.png")
var _rosa_norte: Control
var _rosa_jin: Control
var _ang := {"norte": 0.0, "jin": 0.0}
var _vel := {"norte": 0.0, "jin": 0.0}
var _jin_na_tela := false
var _rosa_toque := {"norte": -10.0, "jin": -10.0}


func _criar_rosas() -> void:
	for k in ["mostrador", "agulha_norte", "agulha_jin", "tampa", "runas_brilho", "mana_brilho"]:
		_rosa_tex[k] = load(ICONES + "rosa_%s.png" % k)
	_rosa_norte = _nova_rosa("norte")
	_rosa_jin = _nova_rosa("jin")


func _nova_rosa(tipo: String) -> Control:
	var c := Control.new()
	c.name = "Rosa_" + tipo
	c.custom_minimum_size = Vector2(ROSA_D, ROSA_D)
	c.size = Vector2(ROSA_D, ROSA_D)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.draw.connect(func(): _desenhar_rosa(c, tipo))
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			c.accept_event()
			if not e.pressed and (e.position - c.size / 2.0).length() < ROSA_D * 0.55:
				_tocar_rosa(tipo))
	var luz := Control.new()
	luz.set_anchors_preset(Control.PRESET_FULL_RECT)
	luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	luz.material = soma
	luz.draw.connect(func(): _desenhar_rosa_luz(luz, tipo))
	c.add_child(luz)
	add_child(c)
	return c


func _tocar_rosa(tipo: String) -> void:
	_rosa_toque[tipo] = t
	_vel[tipo] += 9.0 if tipo == "norte" else 5.0
	_som("tocar")
	if tipo == "norte":
		_voar(Vector2(float(M.largura), float(M.altura)) / 2.0, 0.01)
	else:
		_voar(_ponto_jin() + Vector2(110.0 / (_z_cobre() * 3.4), 0), _z_cobre() * 3.4)      # um pouco à esquerda, fora do painel
		_marcar_selecao(_regiao_jin())


func _sacudir_rosas() -> void:
	_vel["norte"] = 7.0
	_vel["jin"] = -4.0


# região em que o Jin está agora, perguntada ao jogo na hora (main.onde_jin)
func _regiao_jin() -> Dictionary:
	var main: Node = top.get("main") if top else null
	return regs[main.onde_jin().regiao] if main else _bosque()


# o ponto exato do Jin em Gaia: anda dentro da região junto com ele, sem nunca sair dela
func _ponto_jin() -> Vector2:
	var r := _regiao_jin()
	var c := _vec(r.centro)
	var main: Node = top.get("main") if top else null
	var d: Vector2 = main.onde_jin().no_mundo if main else Vector2.ZERO
	for i in 10:
		var p := c + d * (1.0 - i * 0.1)
		if _regiao_em(p) == r.id:
			return p
	return c


# lugares que o Jin já visitou deixam de ser névoa
func _descobre() -> void:
	var main: Node = top.get("main") if top else null
	if main == null:
		return
	var v: Dictionary = main.torre._vista
	var ir := [main.onde_jin().regiao]
	if v.has("mirante"):
		ir.append("R054")
	if v.has("catarata"):
		ir.append("R154")
	var mudou := false
	for id in ir:
		if regs[id].conhecimento != "EXPLORED":
			regs[id].conhecimento = "EXPLORED"
			mudou = true
	if mudou:
		_nevoa.mesh = _malha_nevoa()
		_terreno.mesh = _malha_terreno()


# quantas regiões separam o Jin desta
func _distancia(id: String) -> int:
	var fila := [_regiao_jin().id]
	var d := {fila[0]: 0}
	while not fila.is_empty():
		var a = fila.pop_front()
		if a == id:
			return d[a]
		for v in regs[a].vizinhas:
			if not d.has(v):
				d[v] = d[a] + 1
				fila.append(v)
	return -1


# o lugar da região no mapa: onde fica o medalhão dela (ou o centro, se ela não tiver medalhão)
func _local_regiao(r: Dictionary) -> Vector2:
	if not r.marcos.is_empty():
		var c = r.marcos[0].celula
		return _ctr(int(c[0]), int(c[1]))
	return _vec(r.centro)


# a agulha sai da própria rosa e aponta para esse lugar na tela, esteja ele visível ou não
func _alvo_jin() -> float:
	var sp := _tela(_ponto_jin())
	_jin_na_tela = Rect2(Vector2.ZERO, _area.size).grow(-20.0).has_point(sp)
	var v := sp - (_rosa_jin.position + _rosa_jin.size / 2.0)
	if v.length() < 4.0:
		return _ang["jin"]
	return atan2(v.x, -v.y)


# agulha com mola: passa um pouco do alvo e volta, como uma agulha de verdade
func _mover_rosas(dt: float) -> void:
	if not pronto or _rosa_norte == null:
		return
	var alvos := {"norte": sin(t * 0.7) * 0.03, "jin": _alvo_jin()}
	for k in alvos:
		var dif := wrapf(float(alvos[k]) - float(_ang[k]), -PI, PI)
		var rig := 26.0 if k == "norte" else 18.0
		var amort := 3.2 if k == "norte" else 5.5
		_vel[k] += (dif * rig - float(_vel[k]) * amort) * dt
		_ang[k] = wrapf(float(_ang[k]) + float(_vel[k]) * dt, -PI, PI)
	_rosa_norte.queue_redraw()
	_rosa_jin.queue_redraw()
	_rosa_norte.get_child(0).queue_redraw()
	_rosa_jin.get_child(0).queue_redraw()


func _desenhar_rosa(c: Control, tipo: String) -> void:
	var s := c.size
	var ctr := s / 2.0
	var pulo := 1.0
	var d := t - float(_rosa_toque[tipo])
	if d < 0.5:
		pulo = 1.0 + 0.12 * exp(-d * 8.0) * sin(d * 24.0 + 0.5)
	var R := ROSA_D / 2.0 * pulo
	c.draw_circle(ctr + Vector2(0, 3), R * 0.96, Color(0, 0, 0, 0.42))
	c.draw_texture_rect(_rosa_tex.mostrador, Rect2(ctr - Vector2(R, R), Vector2(R, R) * 2.0), false)
	var ag: Texture2D = _rosa_tex.agulha_norte if tipo == "norte" else _rosa_tex.agulha_jin
	var L := R * 2.0 * (0.78 if tipo == "norte" else 0.8)
	# sombra da agulha e a agulha
	c.draw_set_transform(ctr + Vector2(1.5, 2.5), float(_ang[tipo]), Vector2.ONE)
	c.draw_texture_rect(ag, Rect2(-Vector2(L, L) / 2.0, Vector2(L, L)), false, Color(0, 0, 0, 0.35))
	c.draw_set_transform(ctr, float(_ang[tipo]), Vector2.ONE)
	c.draw_texture_rect(ag, Rect2(-Vector2(L, L) / 2.0, Vector2(L, L)), false)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	var tp := R * 2.0 * 0.21
	c.draw_texture_rect(_rosa_tex.tampa, Rect2(ctr - Vector2(tp, tp) / 2.0, Vector2(tp, tp)), false)


func _desenhar_rosa_luz(c: Control, tipo: String) -> void:
	var s := c.size
	var ctr := s / 2.0
	var R := ROSA_D / 2.0
	var fase := 0.0 if tipo == "norte" else 2.0
	# runas acendendo em onda e o arco de mana pulsando
	c.draw_set_transform(ctr, t * 1.1 + fase, Vector2.ONE)
	c.draw_texture_rect(_rosa_tex.runas_brilho, Rect2(-Vector2(R, R), Vector2(R, R) * 2.0), false, Color(1, 1, 1, 0.85))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	var pulso := 0.5 + 0.5 * sin(t * 2.0 + fase)
	c.draw_texture_rect(_rosa_tex.mana_brilho, Rect2(ctr - Vector2(R, R), Vector2(R, R) * 2.0), false, Color(1, 1, 1, 0.2 + 0.45 * pulso))
	if tipo == "jin":
		# a ponta da garra brilha; mais forte quando o Jin está na tela
		var k := 1.0 if _jin_na_tela else 0.35
		var ponta := ctr + Vector2(sin(float(_ang.jin)), -cos(float(_ang.jin))) * R * 0.68
		var r := R * (0.32 + 0.08 * pulso)
		c.draw_texture_rect(_luz_tex, Rect2(ponta - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.72, 0.3, (0.35 + 0.4 * pulso) * k))
		if _jin_na_tela:
			c.draw_texture_rect(_luz_tex, Rect2(ctr - Vector2(R, R) * 1.25, Vector2(R, R) * 2.5), false, Color(1.0, 0.6, 0.2, 0.12 + 0.12 * pulso))
	else:
		var ponta := ctr + Vector2(sin(float(_ang.norte)), -cos(float(_ang.norte))) * R * 0.62
		c.draw_texture_rect(_luz_tex, Rect2(ponta - Vector2(R, R) * 0.22, Vector2(R, R) * 0.44), false, Color(1.0, 0.4, 0.3, 0.25 + 0.3 * pulso))


# ---------------------------------------------------------------- câmera
func _tela(p: Vector2) -> Vector2:
	return (p - cam) * z + _area.size / 2.0


func _mapa(sp: Vector2) -> Vector2:
	return (sp - _area.size / 2.0) / z + cam


func _z_cobre() -> float:
	return maxf(_area.size.x / float(M.largura), _area.size.y / float(M.altura))


func _limitar() -> void:
	if not pronto:
		return
	var w := _area.size
	var zmin := _z_cobre()
	z = clampf(z, zmin, Z_MAX)
	var mw := w.x / 2.0 / z
	var mh := w.y / 2.0 / z
	cam.x = clampf(cam.x, mw, float(M.largura) - mw) if float(M.largura) > 2.0 * mw else float(M.largura) / 2.0
	cam.y = clampf(cam.y, mh, float(M.altura) - mh) if float(M.altura) > 2.0 * mh else float(M.altura) / 2.0


func _aplicar_cam(z_anim := -1.0) -> void:
	if _mundo == null or _sobre == null:
		return
	_limitar()
	var zz := z if z_anim < 0.0 else z_anim
	_mundo.scale = Vector2.ONE * zz
	_mundo.position = _area.size / 2.0 - cam * zz
	_selecao.queue_redraw()
	_redesenhar_sobre()


func _redesenhar_sobre() -> void:
	if _sobre_luz == null:
		return
	_montar_lista()
	_sobre.queue_redraw()
	_sobre_luz.queue_redraw()


func _voar(p: Vector2, nz: float) -> void:
	if _tween:
		_tween.kill()
	var c0 := cam
	var z0 := z
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(func(s: float):
		cam = c0.lerp(p, s)
		z = lerpf(z0, nz, s)
		_aplicar_cam(), 0.0, 1.0, 0.45)


func _ao_redimensionar() -> void:
	if _area == null or _sobre == null:
		return
	_aplicar_cam()


# ---------------------------------------------------------------- toque, arrasto e pinça
func _entrada_area(e: InputEvent) -> void:
	if not pronto:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_toques[e.index] = e.position
			_moveu = 0.0
			if _toques.size() == 1:
				_arrasto_ini = e.position
				_cam_ini = cam
			elif _toques.size() == 2:
				var ps: Array = _toques.values()
				_pinca_d = (ps[0] as Vector2).distance_to(ps[1])
				_pinca_z = z
		else:
			var eram := _toques.size()
			_toques.erase(e.index)
			if eram == 1 and _moveu < 8.0:
				_tocar(e.position)
			if _toques.size() == 1:
				_arrasto_ini = _toques.values()[0]
				_cam_ini = cam
		accept_event()
	elif e is InputEventScreenDrag:
		_toques[e.index] = e.position
		if _toques.size() >= 2:
			var ps: Array = _toques.values()
			var d := (ps[0] as Vector2).distance_to(ps[1])
			if _pinca_d > 0.0:
				var antes := _mapa(((ps[0] as Vector2) + ps[1]) / 2.0)
				z = _pinca_z * d / _pinca_d
				_limitar()
				var depois := _mapa(((ps[0] as Vector2) + ps[1]) / 2.0)
				cam += antes - depois
			_moveu = 99.0
		else:
			_moveu = maxf(_moveu, e.position.distance_to(_arrasto_ini))
			cam = _cam_ini - (e.position - _arrasto_ini) / z
		_aplicar_cam()
		accept_event()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		# mouse no computador (o toque emulado como mouse é ignorado)
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var antes := _mapa(e.position)
			z *= 1.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15
			_limitar()
			cam += antes - _mapa(e.position)
			_aplicar_cam()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_arrasto_ini = e.position
				_cam_ini = cam
				_moveu = 0.0
				_toques[-10] = e.position
			else:
				_toques.erase(-10)
				if _moveu < 8.0:
					_tocar(e.position)
		accept_event()
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and _toques.has(-10):
		_moveu = maxf(_moveu, e.position.distance_to(_arrasto_ini))
		cam = _cam_ini - (e.position - _arrasto_ini) / z
		_aplicar_cam()
		accept_event()
	elif e is InputEventMagnifyGesture:
		z *= e.factor
		_aplicar_cam()


func _regiao_em(p: Vector2) -> String:
	var rf := p.y / (R * 1.5)
	var qf := p.x / (R * sqrt(3.0)) - rf / 2.0
	var q := roundi(qf)
	var r := roundi(rf)
	var sf := -qf - rf
	var rs := roundi(sf)
	var dq := absf(q - qf)
	var dr := absf(r - rf)
	var ds := absf(rs - sf)
	if dq > dr and dq > ds:
		q = -r - rs
	elif dr > ds:
		r = -q - rs
	var c = por_qr.get(Vector2i(q, r))
	return c.regiao if c != null else ""


func _tocar(sp: Vector2) -> void:
	var id := _regiao_em(_mapa(sp))
	if id != "":
		_marcar_selecao(regs[id])
		_som("tocar")


# ---------------------------------------------------------------- painel
func _marcar_selecao(r: Dictionary) -> void:
	sel = r
	_sel_t = t
	_selecao.queue_redraw()
	if r.is_empty():
		_mostrar_painel(false)
		return
	var desconhecida: bool = com_nevoa and r.conhecimento == "UNKNOWN"
	_p_nome.text = r.nome if r.nome != null else "Região %d" % int(r.numero)
	var bioma: String = M.biomas.get(r.bioma, r.bioma)
	_p_sub.text = "Terra desconhecida" if desconhecida else bioma + (" · Região %d" % int(r.numero) if r.nome != null else "")
	var linhas: Array = []
	if desconhecida:
		linhas = [["", "Ninguém de Gaia foi até lá ainda."], ["Conhecimento", CONHEC.UNKNOWN[0]]]
	else:
		var agua := "mar aberto" if r.bioma == "mar" else ("rio" if r.rio else "")
		if r.biomas.has("lago"):
			agua += " e lago" if agua != "" else "lago"
		var di := _distancia(r.id)
		var dist := "—" if di < 0 else ("ele está aqui" if di == 0 else ("1 região" if di == 1 else "%d regiões" % di))
		linhas = [
			["Posição", _grau(float(r.latitude), "N", "S") + ", " + _grau(float(r.longitude), "L", "O")],
			["Temperatura", "média %s °C" % _num(float(r.temperatura_media_c))],
			["Umidade", "%d%%" % int(r.umidade_pct)],
			["Altitude", "—" if r.bioma == "mar" else "%s m" % _milhar(int(r.altitude_m))],
			["Água", agua if agua != "" else "—"],
			["Estrada", "sim" if r.estrada else "nenhuma"],
			["Terra de", r.reino if r.reino != null else "sem dono"],
			["Mana", ("corrompida" if r.mana.tipo == "corrompida" else "natural") + ", %d%%" % roundi(float(r.mana.concentracao) * 100.0)],
			["Mapa jogável", "%d × %d px" % [int(r.mapa_px[0]), int(r.mapa_px[1])]],
			["Até o Jin", dist],
			["Conhecimento", CONHEC[r.conhecimento][0]],
		]
	for ch in _p_dados.get_children():
		_p_dados.remove_child(ch)
		ch.queue_free()
	for l in linhas:
		_p_dados.add_child(_rotulo(l[0], 12, Color("#bba98a")))
		var v := _rotulo(l[1], 12, TINTA)
		v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.custom_minimum_size.x = 128
		_p_dados.add_child(v)
	var aqui: bool = r.id == _regiao_jin().id
	_b_entrar.disabled = not (bool(r.visitavel) and aqui)
	_b_entrar.text = "Entrar" if (r.visitavel and aqui) else ({"R154": "Siga os cristais azuis", "R054": "Pelo portal", "R128": "Pelo portal", "R088": "Pela trilha" if _regiao_jin().id == "R154" else "Pelo portal"}.get(r.id, "") if r.visitavel else "Ainda fechada")
	_b_marcar.text = "Desmarcar" if marcadas.has(r.id) else "Marcar"
	_mostrar_painel(true)


# o cartão cabe sempre na tela: o que passa da altura rola com o dedo
func _enquadra_painel() -> void:
	_p_rola.custom_minimum_size.y = 0.0
	var resto := _painel.get_combined_minimum_size().y
	_p_rola.custom_minimum_size.y = minf(_p_dados.get_combined_minimum_size().y, size.y - PAINEL_Y - 12.0 - resto)
	_painel.reset_size()


const PAINEL_Y := 46.0


func _mostrar_painel(sim: bool) -> void:
	if sim:
		_enquadra_painel()
		_p_rola.volta()
	if sim == _painel.visible and sim:
		return
	_painel.visible = true
	var ir: Control = get_node("Ir")
	var alvo_x := size.x - _painel.size.x - ir.size.x - 20.0
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if sim:
		_painel.position = Vector2(size.x + 10.0, PAINEL_Y)
		tw.tween_property(_painel, "position:x", alvo_x, 0.25)
	else:
		tw.tween_property(_painel, "position:x", size.x + 10.0, 0.18)
		tw.tween_callback(func(): _painel.visible = false)


static func _grau(v: float, pos: String, neg: String) -> String:
	return _num(absf(v)) + "° " + (pos if v >= 0.0 else neg)


static func _num(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")


static func _milhar(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if v < 0 else "") + s + out


# ---------------------------------------------------------------- tela (botões, painel, camadas)
func _montar_tela() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color("#0d1520")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	_area = Control.new()
	_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	_area.clip_contents = true
	_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_area.gui_input.connect(_entrada_area)
	_area.resized.connect(_ao_redimensionar)
	add_child(_area)
	_mundo = Node2D.new()
	_area.add_child(_mundo)
	_terreno = MeshInstance2D.new()
	_mundo.add_child(_terreno)
	_estradas = Node2D.new()
	_estradas.draw.connect(_desenhar_estradas)
	_mundo.add_child(_estradas)
	_rios = Node2D.new()
	_mundo.add_child(_rios)
	_linhas = Node2D.new()
	_linhas.draw.connect(_desenhar_linhas)
	_mundo.add_child(_linhas)
	_nevoa = MeshInstance2D.new()
	var nm := ShaderMaterial.new()
	var ns := Shader.new()
	ns.code = """
shader_type canvas_item;
uniform sampler2D ruido : repeat_enable, filter_linear;
varying vec2 mundo;
void vertex() { mundo = VERTEX; }
void fragment() {
	// nuvens andando devagar por cima do que ninguém conhece
	float a = texture(ruido, mundo / 170.0 + vec2(TIME * 0.010, TIME * 0.004)).r;
	float b = texture(ruido, mundo / 75.0 - vec2(TIME * 0.016, -TIME * 0.006)).r;
	float k = a * 0.6 + b * 0.4;
	COLOR.rgb = mix(COLOR.rgb, vec3(0.30, 0.32, 0.40), k * 0.42);
	COLOR.a *= 0.80 + (k - 0.5) * 0.5;
}"""
	nm.shader = ns
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	nt.noise = fn
	nm.set_shader_parameter("ruido", nt)
	_nevoa.material = nm
	_mundo.add_child(_nevoa)
	_selecao = Node2D.new()
	_selecao.draw.connect(_desenhar_selecao)
	_mundo.add_child(_selecao)
	# luz de âmbar: borda quente e escura em volta, como um mapa à luz de lamparina
	_luz = ColorRect.new()
	_luz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lm := ShaderMaterial.new()
	var ls := Shader.new()
	ls.code = """
shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float v = smoothstep(0.35, 0.85, length(d * vec2(1.0, 1.25)));
	float tremor = 0.03 * sin(TIME * 1.7) + 0.02 * sin(TIME * 3.1);
	COLOR = vec4(0.10, 0.05, 0.0, v * (0.55 + tremor));
	COLOR.rgb += vec3(0.25, 0.12, 0.0) * (1.0 - v) * 0.0;
}"""
	lm.shader = ls
	_luz.material = lm
	add_child(_luz)
	_sobre = Control.new()
	_sobre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sobre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sobre.draw.connect(_desenhar_sobre)
	add_child(_sobre)
	_sobre_luz = Control.new()
	_sobre_luz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sobre_luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sobre_luz.material = soma
	_sobre_luz.draw.connect(_desenhar_luz)
	add_child(_sobre_luz)
	# cabeçalho: título e hora/clima
	var cab := HBoxContainer.new()
	cab.position = Vector2(12, 8)
	cab.add_theme_constant_override("separation", 10)
	cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cab)
	cab.add_child(_rotulo("Mapa de Gaia", 20, AMBAR))
	_meta = _rotulo("", 12, Color("#e2c98d"))
	_meta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cab.add_child(_meta)
	# zoom (esquerda) e atalhos (direita)
	var zoom := VBoxContainer.new()
	zoom.position = Vector2(12, 44)
	zoom.add_theme_constant_override("separation", 6)
	add_child(zoom)
	zoom.add_child(_botao("+", func(): _zoom_botao(1.4), 34))
	zoom.add_child(_botao("−", func(): _zoom_botao(1.0 / 1.4), 34))
	var ir := VBoxContainer.new()
	ir.name = "Ir"
	ir.add_theme_constant_override("separation", 6)
	add_child(ir)
	ir.add_child(_botao("Jin", func():
		_voar(_ponto_jin() + Vector2(110.0 / (_z_cobre() * 3.4), 0), _z_cobre() * 3.4)
		_marcar_selecao(_regiao_jin()), 34))
	ir.add_child(_botao("Casa", func(): _voar(_vec(_bosque().centro), _z_cobre() * 1.8), 34))
	ir.add_child(_botao("Gaia", func(): _voar(Vector2(float(M.largura), float(M.altura)) / 2.0, 0.01), 34))
	var fechar_b := _botao("Voltar", fechar, 34)
	fechar_b.name = "Fechar"
	add_child(fechar_b)
	# camadas (embaixo)
	var barra := HBoxContainer.new()
	barra.name = "Camadas"
	barra.add_theme_constant_override("separation", 6)
	add_child(barra)
	for par in [["terreno", "Terreno"], ["reinos", "Reinos"], ["mana", "Mana"], ["conhecimento", "Conhecimento"]]:
		var b := _botao(par[1], func(): _trocar_camada(par[0]), 32)
		b.toggle_mode = true
		b.button_pressed = par[0] == camada
		_camadas[par[0]] = b
		barra.add_child(b)
	_b_nevoa = _botao("Névoa", func():
		com_nevoa = _b_nevoa.button_pressed
		_nevoa.visible = com_nevoa
		_som("camada")
		if not sel.is_empty():
			_marcar_selecao(sel)
		_redesenhar_sobre(), 32)
	_b_nevoa.toggle_mode = true
	_b_nevoa.button_pressed = true
	barra.add_child(_b_nevoa)
	_criar_rosas()
	# painel da região
	_painel = PanelContainer.new()
	_painel.visible = false
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.118, 0.086, 0.059, 0.96)
	ps.border_color = AMBAR
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(12)
	ps.content_margin_left = 12
	ps.content_margin_right = 12
	ps.content_margin_top = 8
	ps.content_margin_bottom = 10
	ps.shadow_color = Color(0, 0, 0, 0.45)
	ps.shadow_size = 10
	_painel.add_theme_stylebox_override("panel", ps)
	_painel.custom_minimum_size = Vector2(250, 0)
	add_child(_painel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 3)
	_painel.add_child(pv)
	var topo := HBoxContainer.new()
	pv.add_child(topo)
	_p_nome = _rotulo("", 17, AMBAR)
	_p_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_p_nome)
	var x := _botao("×", func(): _marcar_selecao({}), 26)
	x.custom_minimum_size = Vector2(26, 26)
	topo.add_child(x)
	_p_sub = _rotulo("", 12, Color("#bba98a"))
	pv.add_child(_p_sub)
	_p_dados = GridContainer.new()
	_p_dados.columns = 2
	_p_dados.add_theme_constant_override("h_separation", 10)
	_p_dados.add_theme_constant_override("v_separation", 1)
	_p_dados.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_p_dados.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p_rola = Rolagem.new()                      # só os dados rolam: o nome e os botões ficam sempre à vista
	_p_rola.add_child(_p_dados)
	pv.add_child(_p_rola)
	var acoes := HBoxContainer.new()
	acoes.add_theme_constant_override("separation", 6)
	pv.add_child(acoes)
	_b_entrar = _botao("Entrar", _entrar, 30)
	_b_marcar = _botao("Marcar", _marcar, 30)
	for b in [_b_entrar, _b_marcar]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acoes.add_child(b)
	_posicionar_ui()
	if not resized.is_connected(_posicionar_ui):
		resized.connect(_posicionar_ui)


func _posicionar_ui() -> void:
	if not has_node("Camadas"):
		return
	var vs := size
	var fb: Control = get_node("Fechar")
	fb.reset_size()
	fb.position = Vector2(vs.x - fb.size.x - 10.0, 8.0)
	var ir: Control = get_node("Ir")
	ir.reset_size()
	ir.position = Vector2(vs.x - ir.size.x - 10.0, 8.0 + fb.size.y + 8.0)
	if _rosa_norte:
		var cx := ir.position.x + ir.size.x / 2.0
		_rosa_norte.position = Vector2(minf(cx - ROSA_D / 2.0, vs.x - ROSA_D - 8.0), vs.y - ROSA_D - 10.0)
		_rosa_jin.position = _rosa_norte.position - Vector2(0, ROSA_D + 8.0)
	var barra: Control = get_node("Camadas")
	barra.reset_size()
	barra.position = Vector2(12.0, vs.y - barra.size.y - 10.0)
	if _painel.visible:
		_enquadra_painel()
		_painel.position = Vector2(vs.x - _painel.size.x - ir.size.x - 20.0, PAINEL_Y)


func _rotulo(s: String, fs: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02, 0.9))
	l.add_theme_constant_override("outline_size", 3 if fs >= 16 else 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _botao(s: String, acao: Callable, alto: int) -> Button:
	var b := Button.new()
	b.text = s
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(alto, alto)
	b.add_theme_font_size_override("font_size", 14)
	for k in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(k, TINTA)
	b.add_theme_color_override("font_pressed_color", Color("#2a1a08"))
	b.add_theme_color_override("font_hover_pressed_color", Color("#2a1a08"))
	b.add_theme_color_override("font_disabled_color", Color(0.96, 0.92, 0.82, 0.4))
	var normal := StyleBoxFlat.new()
	normal.bg_color = MADEIRA
	normal.border_color = BORDA
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4
	var ativo := normal.duplicate() as StyleBoxFlat
	ativo.bg_color = AMBAR
	ativo.border_color = AMBAR
	for k in ["normal", "hover", "focus", "disabled"]:
		b.add_theme_stylebox_override(k, normal)
	b.add_theme_stylebox_override("pressed", ativo)
	b.add_theme_stylebox_override("hover_pressed", ativo)
	b.pressed.connect(acao)
	return b


func _zoom_botao(f: float) -> void:
	_voar(cam, z * f)


func _trocar_camada(c: String) -> void:
	camada = c
	for k in _camadas:
		_camadas[k].set_pressed_no_signal(k == c)
	_terreno.mesh = _malha_terreno()
	_som("camada")


func _entrar() -> void:
	if sel.is_empty() or not sel.visitavel:
		return
	_som("tocar")
	# só dá para entrar na região em que o Jin já está: volta para o jogo
	fechar(false)


func _marcar() -> void:
	if sel.is_empty():
		return
	if marcadas.has(sel.id):
		marcadas.erase(sel.id)
	else:
		marcadas[sel.id] = true
	_salvar_marcas()
	_b_marcar.text = "Desmarcar" if marcadas.has(sel.id) else "Marcar"
	_som("camada")
	_redesenhar_sobre()


func _carregar_marcas() -> void:
	if FileAccess.file_exists("user://mapa_marcas.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://mapa_marcas.json"))
		if d is Array:
			for id in d:
				marcadas[str(id)] = true


func _salvar_marcas() -> void:
	var f := FileAccess.open("user://mapa_marcas.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(marcadas.keys()))


func _atualizar_meta() -> void:
	var main: Node = top.get("main") if top else null
	var wx = main.get("weather") if main else null
	var partes: Array = []
	if wx:
		partes.append(wx.hour_text())
		var ex = wx.extra
		if ex != null:
			partes.append("%s %d°C" % [Weather.wmo_label(int(ex.code)), roundi(float(ex.temp))])
	if pronto:
		partes.append("%d regiões" % M.regioes.size())
	_meta.text = " · ".join(partes)


# ---------------------------------------------------------------- som
func _som(tipo: String) -> void:
	var au := GameAudio.current
	if au == null:
		return
	match tipo:
		"abrir":
			au.tone(392.0, 587.0, 0.35, 0.05, "sine")
			au.hit(0.22, 0.03, 1800.0, 600.0, 0.8, "bandpass")      # papel do mapa abrindo
		"fechar":
			au.tone(587.0, 392.0, 0.25, 0.04, "sine")
			au.hit(0.15, 0.025, 1500.0, 500.0, 0.8, "bandpass")
		"tocar":
			au.tone(660.0, 880.0, 0.12, 0.04, "triangle")
		"camada":
			au.tone(520.0, 620.0, 0.08, 0.03, "triangle")


func _process(dt: float) -> void:
	if not visible:
		return
	t += dt
	if not sel.is_empty():
		_selecao.queue_redraw()
	_redesenhar_sobre()
	_mover_rosas(minf(dt, 0.05))
