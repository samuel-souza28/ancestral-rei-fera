class_name Dragao
extends Node
# A Prova do Dragão, no alto da colina de Gaia. O Dragão Vermelho vem voando do Reino Nobre, agarra a beirada por fora da
# montanha e testa o Jin: ninguém vence nem perde. Nada fere o dragão até a chama âmbar; aí ele baixa a cabeça e dá as escamas.
# Corpo: vídeos (tools/arte_dragao.py, scripts/filme.gd). Fogo, onda, vento e escamas são desenhados aqui.
const NOME := "Dragão Vermelho"
const L := 1120.0                        # largura do quadro no mundo
const S := L / 1024.0
const PE := Vector2(464, 526)            # ponto do quadro que fica na beirada
const BEIRA := Vector2(1268, 592)        # na arte da colina
const JUP := Vector2(1490, 962)          # de onde o Júpiter assiste
const ORDEM := ["garra", "sopro", "vento", "garra", "sopro", "garra", "vento", "sopro"]
const CHAMADA := [["J", "O que vem agora não cabe no jardim, Jin.", "aponta"]]
const ENCONTRO := [
	["Jin", "Mestre! Um dragão!"],
	["J", "Abaixe a varinha, Jin. O fogo dele é muito mais antigo que o seu."],
	[NOME, "Júpiter, filho de Marte. Você me chamou?"],
	["J", "Quero que você lute com o garoto."],
	["Jin", "O quê?! Mestre, nenhuma magia deste reino o afeta!"],
	["J", "Exatamente. É por isso que ele é o seu teste. Você só perde se desistir."],
	[NOME, "Muito bem, jovem fera. Mostre-me se o sangue de David ainda vive."]]
const DE_NOVO := [[NOME, "De pé outra vez, jovem fera? Muito bem. Mostre-me o que aprendeu."]]
const RESPEITO := [
	[NOME, "Há dois mil anos ninguém me fere."],
	[NOME, "Essa chama não é de Gaia. É a chama do mundo desconhecido, unida ao sangue da fera ancestral."],
	["Jin", "Eu… machuquei um dragão?"],
	["J", "Você fez o que nenhum herói de Gaia conseguiu."],
	[NOME, "Leve cinco das minhas escamas. Elas vão proteger você, como protegem a mim."]]
const ADEUS := [[NOME, "Da próxima vez que nos virmos, jovem fera, talvez você precise lutar ao meu lado."]]
const ADEUS2 := [[NOME, "Você está mais forte. Continue de pé, jovem fera."]]

static var current: Dragao = null
var jd: Jardim
var it: Interior
var estado := ""
var te := 0.0
var t := 0.0
var filme: Filme = null
var golpe := ""
var tg := 0.0
var _n := 0                              # golpes já dados
var _pausa := 0.0
var _y := 0.0                            # alvo do sopro / da garra
var _alvo := Vector2.ZERO
var _cam := 0.0
var _z0 := 0.7
var _sobe := 0.0                         # 0 = escondido atrás da colina, 1 = no lugar
var _tremor := 0.0
var _imune := 0.0
var _clarao := 0.0
var _socorro := 0.0
var _barra_k := 0.0
var _mostra := 0.0
var _anel: Array = []                    # {c, r}
var _fogo: Array = []                    # {x,y,z,vx,vy,vz,t,d,r,g,i}
var _brasa: Array = []                   # chão em chamas {x,y,t}
var _pedras: Array = []
var _risco: Array = []                   # riscos de vento
var _escamas := -1.0
var _solta := 0.0
var _tras: Node2D
var _frente: Node2D
var _longe: Node2D
var _chao: Node2D
var _ar: Node2D
var _onda: Node2D
var _t_quente: Texture2D
var _bar: Control
var _t_lado: Texture2D
var _t_ar: Texture2D
var _t_vira: Texture2D
var _t_costas: Texture2D
var _malha := {}                         # dragão articulado (tools/arte_dragao_voo.py)
var _brilho: Node2D
var ar := {}                             # {c, e, f, a, m}: onde ele está voando; vazio = não está no ar
var _f0 := 0.0
var _pousa := 1.0                        # 1 = o corpo grande agarrado na beirada aparece
var _t_chama: Texture2D
var _t_escama: Texture2D
var _t_luz: Texture2D
var _fonte: Font
var _toque_antigo: Callable
var _musica := false


func _ready() -> void:
	current = self
	it = jd.it
	var r: Node2D = it._salas.colina[0]
	_longe = it._camada(r, _desenha_longe, -27)
	_tras = it._camada(r, _desenha_tras, -27)
	_frente = it._camada(r, _desenha_frente, -17)
	_chao = it._camada(r, _desenha_chao, -16)
	_brilho = it._camada(it.main._glow_layer, _desenha_brilho)
	_onda = it._camada(it.main._glow_layer, _desenha_onda)      # fogo, onda e escamas ficam por cima da escuridão da noite
	_ar = it._camada(it.main._glow_layer, _desenha_ar)
	for n in [_longe, _tras, _frente, _brilho, _ar]:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_fonte = load("res://assets/menu/gaia.woff2")
	var l := CanvasLayer.new()
	l.layer = 10
	add_child(l)
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bar.draw.connect(_desenha_barra)
	_bar.visible = false
	l.add_child(_bar)


func ativo() -> bool:
	return estado != ""


func lutando() -> bool:
	return estado in ["luta", "chama"]


# dá para chamar o dragão: no alto da colina, perto do Júpiter, com o Sangue Feral desperto
func pode() -> bool:
	return estado == "" and it.sala == "colina" and it._passa.is_empty() and not it.player.special and it.main.train.is_feral() and not it.main.train.busy() \
		and it.main.jupiter.near() and not it.main.hud_node.talk.open


func _ja() -> bool:
	return it.torre._vista.has("escamas_dragao")


func chama() -> void:
	if not pode():
		return
	estado = "chamada"
	te = 0.0
	if filme == null:
		_t_lado = load("res://assets/dragao/voo_lado.png")
		_t_ar = load("res://assets/dragao/ar.png")
		_t_vira = load("res://assets/dragao/virada.png")
		_t_costas = load("res://assets/dragao/costas.png")
		_le_malha()
		_t_chama = load("res://assets/dragao/chama.png")
		_t_escama = load("res://assets/dragao/escama.png")
		_t_quente = NightLights._radial(128, [[0.0, Color(1, 0.72, 0.40, 1)], [0.4, Color(1, 0.48, 0.18, 0.42)], [1.0, Color(1, 0.36, 0.10, 0)]])
		_t_luz = NightLights._radial(64, [[0.0, Color(1, 1, 1, 1)], [0.4, Color(1, 1, 1, 0.45)], [1.0, Color(1, 1, 1, 0)]])
		filme = Filme.new("res://data/dragao.json", "res://data/dragao.bin")
	_z0 = it.player._cam.zoom.x
	jd.lobo.visible = false
	it.main.hud_node.talk.fala_cena(CHAMADA, func(): _vai("voo"))


func _vai(e: String) -> void:
	estado = e
	te = 0.0
	_solta = 0.0
	var h = it.main.hud_node
	var pl := it.player
	match e:
		"voo":
			pl.special = true
			pl.dir = 0
			pl._request_idle(0)
			h.visible = false
			_toque_antigo = h.toque_na_cena
			h.toque_na_cena = _pula
			_som_vento(0.04)
		"vem":
			_voa_para(_castelo() + Vector2(85, -118), _alto(), 0.16, E_AR, 0.0, 0.0)
			ar.m = AR.lerp(Color.WHITE, 0.35)
		"rugido":
			h.toque_na_cena = _toque_antigo
			_ruge()
		"fala":
			h.visible = true
			h.talk.fala_cena(DE_NOVO if _ja() else ENCONTRO, func(): _vai("luta"))
		"luta":
			pl.special = false
			_n = 0
			golpe = ""
			_pausa = 1.4
			_bar.visible = true
			_barra_k = 0.0
		"chama":
			golpe = ""
			_aviso("Júpiter: \"Lembre, Jin! O seu sangue não pertence apenas a reis!\"")
			_tom(330, 880, 1.2, 0.05)
		"ferido":
			pl.special = true
			_clarao = 1.0
			_tremor = 0.6
			_som("roar", 0.7, 1.25)
		"respeito":
			golpe = ""
		"fala2":
			h.talk.fala_cena(ADEUS2 if _ja() else RESPEITO, func(): _vai("parte" if _ja() else "presente"))
		"presente":
			_escamas = 0.0
			_tom(523, 1047, 0.9, 0.04)
		"adeus":
			h.talk.fala_cena(ADEUS, func(): _vai("parte"))
		"parte":
			h.visible = false
			_som_vento(0.07)
		"fim":
			_fim()


# um toque pula o voo da chegada
func _pula() -> bool:
	if estado in ["voo", "vem"] and te > 0.6:
		_vai("sobe")
		return true
	return estado in ["voo", "vem", "sobe"]


# ---------------------------------------------------------------- o voo articulado
const E_POUSO := 2.30                    # tamanho no ar igual ao do corpo agarrado na beirada
const E_AR := 1.45
func _le_malha() -> void:
	if not _malha.is_empty():
		return
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dragao_ar.json"))
	for k in ["asa", "corpo"]:
		var d: Dictionary = j[k]
		var uv := PackedVector2Array()
		for i in range(0, d.uv.size(), 2):
			uv.append(Vector2(d.uv[i], d.uv[i + 1]))
		var fs := []
		for q in d.p:
			var v := PackedVector2Array()
			for i in range(0, q.size(), 2):
				v.append(Vector2(q[i], q[i + 1]))
			fs.append(v)
		_malha[k] = [PackedInt32Array(d.t), uv, fs]


func _articula(no: Node2D, c: Vector2, e: float, f: float, m: Color) -> void:
	var i := posmod(int(f * 48.0), 48)
	var cs := PackedColorArray([m])
	c.y -= 15.0 * e * sin(TAU * (f - 0.12))               # sobe a cada batida
	for q in [["asa", 1.0], ["asa", -1.0], ["corpo", 1.0]]:
		var a: Array = _malha[q[0]]
		no.draw_set_transform(c, 0.0, Vector2(e * float(q[1]), e))
		RenderingServer.canvas_item_add_triangle_array(no.get_canvas_item(), a[0], a[2][i], cs, a[1], PackedInt32Array(), PackedFloat32Array(), _t_ar.get_rid())
	no.draw_set_transform_matrix(Transform2D.IDENTITY)


func _alto() -> Vector2:                    # onde ele para no ar, na frente da colina
	return beira() + Vector2(-20, -318)


func _no_pouso() -> Vector2:                # a cabeça cai no mesmo lugar da do corpo grande
	return ponto(Vector2(470, 118)) + Vector2(0, 107.0 * E_POUSO)


func _voa_para(a: Vector2, b: Vector2, ea: float, eb: float, u: float, f: float) -> void:
	ar = {"c": a.lerp(b, u), "e": exp(lerpf(log(ea), log(eb), u)), "f": f, "a": 1.0, "m": Color.WHITE}


# sai da beirada: x em segundos; devolve true quando já está parado no ar
func _decola(x: float) -> bool:
	_sobe = 1.0
	if x < 0.55:
		ar = {}
		_pousa = 1.0
		return false
	var u := smoothstep(0.0, 1.0, clampf((x - 0.55) / 1.45, 0.0, 1.0))
	_voa_para(_no_pouso(), _alto(), E_POUSO, E_AR, u, (x - 0.55) * 0.95 + 0.02)
	_pousa = 1.0 - smoothstep(0.62, 0.74, x)
	return x > 2.0


# volta para a beirada em 1,35 s e agarra com um tranco
func _pouso(x: float, f0: float) -> bool:
	_sobe = 1.0
	var u := clampf(x / 1.25, 0.0, 1.0)
	var fim := ceilf(f0 + 0.55)                              # termina com as asas no alto
	_voa_para(_alto(), _no_pouso(), E_AR, E_POUSO, u * u * (3.0 - 2.0 * u), lerpf(f0, fim, u))
	_pousa = smoothstep(1.10, 1.21, x)
	ar.a = 1.0 - smoothstep(1.19, 1.31, x)
	if x > 1.15 and _solta < 900.0:
		_solta = 999.0
		_tremor = 0.75
		_som("slam", 1.3, 0.8)
		_poeira(ponto(Vector2(318, 540)), 16)
		_poeira(ponto(Vector2(610, 540)), 16)
	if x > 1.32:
		ar = {}
		_pousa = 1.0
		return true
	return false


func _entrega() -> void:
	it.torre._vista["pecas_dragao"] = true
	var p: Vector2 = it.player.global_position
	it.main.loot.do_dragao(p.x, p.y)
	it.main.hud_node.toast("As cinco escamas viraram peças lendárias. Elas estão na mochila.", true)
	_tom(523, 1047, 0.8, 0.05)


func _fim() -> void:
	estado = ""
	if filme:
		filme.fecha()
	filme = null
	for a in [_anel, _fogo, _brasa, _pedras, _risco]:
		a.clear()
	_escamas = -1.0
	golpe = ""
	_sobe = 0.0
	ar = {}
	_pousa = 1.0
	_bar.visible = false
	it.player.special = false
	it.main.hud_node.visible = true
	it.main.set_zoom(_z0)
	_cam = 0.0
	it.main.hud_node.top.position.x = 0.0
	jd.lobo.visible = it.sala == "colina"


# saiu da colina no meio (menu, jogo carregado): desfaz tudo
func larga() -> void:
	if estado != "":
		it.main.hud_node.talk.close()
		if _toque_antigo.is_valid():
			it.main.hud_node.toque_na_cena = _toque_antigo
		_fim()
		_desenha()


# ---------------------------------------------------------------- sons
func _som(g: String, v: float, r := 0.0) -> void:
	if GameAudio.current:
		GameAudio.current.file(g, v, r)


func _tom(a: float, b: float, d: float, v: float) -> void:
	if GameAudio.current:
		GameAudio.current.tone(a, b, d, v, "sine")


func _som_vento(v: float) -> void:
	if GameAudio.current:
		GameAudio.current.hit(1.6, v, 300.0, 900.0, 0.7, "bandpass")


func _ruge() -> void:
	_som("roar", 1.6, 0.62)
	_som("rumble", 1.2, 0.7)


# ---------------------------------------------------------------- quadro
func beira() -> Vector2:
	return Interior.mundo("colina", BEIRA)


func _canto() -> Vector2:
	return beira() - PE * S + Vector2(0, (1.0 - _sobe) * 640.0)


func ponto(q: Vector2) -> Vector2:              # ponto do quadro -> mundo
	return _canto() + q * S


func update(view: Rect2, dt: float) -> void:
	if estado == "":
		if _ja() and not it.torre._vista.has("pecas_dragao") and it._passa.is_empty() and not it.player.special:      # ganhou as escamas numa versão anterior
			_entrega()
			it.torre._grava()
		return
	dt = minf(dt, 0.1)
	t += dt
	te += dt
	_imune = maxf(0.0, _imune - dt)
	_clarao = maxf(0.0, _clarao - dt / 0.8)
	_tremor = maxf(0.0, _tremor - dt)
	if _tremor > 0.0:
		it.player.shake = maxf(it.player.shake, _tremor)
	var fecha := estado != "chamada" and not (estado == "parte" and te > 6.8)
	_cam = move_toward(_cam, 1.0 if fecha else 0.0, dt / 1.8)
	_camera()
	var h = it.main.hud_node
	h.top.position.x = -(h.top.get_viewport_rect().size.x / 2.0 - 62.0) * smoothstep(0.0, 1.0, _cam)
	match estado:
		"voo":
			if te > 5.4:
				_vai("vem")
		"vem":
			var u := clampf(te / 4.2, 0.0, 1.0)
			jd._forca = lerpf(jd._forca, 1.0 + 3.0 * u, 0.1)
			if te > _solta and u > 0.3:
				_solta = te + 1.05
				_som_vento(0.05 + 0.12 * u)
			var v := u * u * (1.6 - 0.6 * u)                  # vem cada vez mais depressa e freia no fim
			_voa_para(_castelo() + Vector2(85, -118), _alto(), 0.16, E_AR, v, te * 0.95)
			ar.c.y -= 70.0 * sin(v * PI)
			ar.m = AR.lerp(Color.WHITE, clampf(0.35 + u, 0.0, 1.0))
			if te > 4.5:
				_f0 = te * 0.95
				_vai("sobe")
		"sobe":
			if te < 0.1 and ar.is_empty():
				_f0 = 0.3
			if _pouso(te, _f0):
				_vai("rugido")
		"rugido":
			if te > 0.9 and te < 2.4:
				_tremor = 0.35
				jd._forca = 4.0
			if te > 3.1:
				_vai("fala")
		"luta", "chama":
			_luta(dt)
		"ferido":
			if te > 1.1:
				_vai("respeito")
		"respeito":
			if te > 3.0:
				_vai("fala2")
		"presente":
			_escamas += dt
			if _escamas > 5.2:
				_escamas = -1.0
				_entrega()
				it.torre._vista["escamas_dragao"] = true
				it.torre._grava()
				_vai("adeus")
		"parte":
			if te > 0.5 and te > _solta and te < 6.5:
				_solta = te + 1.0
				_som_vento(maxf(0.02, 0.15 - 0.02 * te))
				jd._forca = 3.4
			if te < 2.6:
				_decola(te)
			else:
				_pousa = 0.0
				_sobe = 0.0
				ar = {}
			if te > 8.6:
				_vai("fim")
				_desenha()
				return
	_particulas(dt)
	_mostra = lerpf(_mostra, _barra_k, 0.12)
	_anima(dt)
	_desenha()


static func _sai(u: float) -> float:            # passa um pouco do ponto e volta
	return 1.0 - pow(1.0 - u, 3.0) + 0.05 * sin(u * PI) * u


func _camera() -> void:
	var p := it.player
	var vp: float = p.get_viewport_rect().size.y
	var zf := vp / 850.0
	it.main.set_zoom(lerpf(_z0, zf, smoothstep(0.0, 1.0, _cam)))
	var vh: float = vp / p._cam.zoom.y
	var b := beira()
	var c := Vector2(lerpf(b.x + 40.0, p.global_position.x, 0.30), b.y - 568.0 + 425.0)
	var base: Vector2 = p._cam.get_screen_center_position() - p._cam.offset     # de longe a câmera encosta no limite da colina e não anda com o Jin
	var quer := c - base + Vector2(0, 0.08 * vh)
	p.cam_extra = p.cam_extra.lerp(quer, smoothstep(0.0, 1.0, _cam))


# ---------------------------------------------------------------- que quadro do vídeo mostrar
func _anima(dt: float) -> void:
	if filme == null or not estado in ["vem", "sobe", "rugido", "fala", "luta", "chama", "ferido", "respeito", "fala2", "presente", "adeus", "parte"]:
		return
	var c := "idle"
	var f := func(q: float) -> int: return _vaivem(int((t + q) * 11.0), 31)
	if estado == "rugido":
		c = "rugido"
		f = func(q: float) -> int: return _q_rugido(te + q)
	elif estado == "ferido":
		c = "ferido"
		f = func(q: float) -> int: return mini(26, int((te + q) * 24.0))
	elif estado == "parte" and te < 2.0:
		c = "vento"
		f = func(q: float) -> int: return mini(14, int((te + q) * 25.0))
	elif estado in ["respeito", "fala2", "presente", "adeus", "parte"]:
		c = "respeito"
		f = func(q: float) -> int: return mini(70, int((te + q) * 24.0)) if estado == "respeito" else 70 - _vaivem(int((t + q) * 7.0), 8)
	elif golpe != "":
		c = golpe
		match golpe:
			"rugido":
				f = func(q: float) -> int: return _q_rugido(tg + q)
			"sopro":
				f = func(q: float) -> int: return _q_sopro(tg + q)
			"garra":
				f = func(q: float) -> int: return mini(86, int((tg + q) * 30.0))
			"vento":
				f = func(q: float) -> int: return mini(14, int((tg + q) * 25.0))
				if tg > 2.5:                              # no ar: já deixa pronto o parado para o pouso
					c = "idle"
					f = func(q: float) -> int: return _vaivem(int((t + q) * 11.0), 31)
	var i: int = f.call(0.0)
	var d: Array = []
	for k in range(1, 9):
		var j: int = f.call(k * 0.034)
		if j != i and not d.has(j):
			d.append(j)
	filme.mostra(c, i, d, dt)


static func _vaivem(i: int, n: int) -> int:
	var m := posmod(i, 2 * n - 2)
	return m if m < n else 2 * n - 2 - m


func _q_rugido(x: float) -> int:
	return mini(77, int(x * 24.0))


const SOPRA := [1.15, 3.75]
func _q_sopro(x: float) -> int:
	if x < SOPRA[0]:
		return int(x / SOPRA[0] * 28.0)
	if x < SOPRA[1]:
		return 28 + _vaivem(int((x - SOPRA[0]) * 14.0), 22)
	return mini(73, 50 + int((x - SOPRA[1]) * 24.0))


# ---------------------------------------------------------------- a luta
func _luta(dt: float) -> void:
	var p := it.player
	var P: Vector2 = p.global_position
	_socorro = maxf(0.0, _socorro - dt)
	var v: Vitals = it.main.hud_node.vitals
	if _socorro > 0.0:                          # o Júpiter levanta o Jin: aqui ninguém perde
		v.v.hp = minf(v.mx.hp, v.v.hp + v.mx.hp * 0.45 * dt)
		_pausa = maxf(_pausa, 1.0)
	_barra_k = clampf(float(_n) / ORDEM.size(), 0.0, 1.0)
	if estado == "chama":
		_barra_k = 1.0
		return
	if it.main.hud_node.talk.open:
		return
	if golpe == "":
		_pausa -= dt
		if _pausa <= 0.0:
			if _n >= ORDEM.size():
				_vai("chama")
				return
			golpe = ORDEM[_n]
			tg = 0.0
			_solta = 0.0
			_y = P.y
			_alvo = P
			if golpe == "sopro":
				_tom(90, 240, 1.1, 0.07)
			elif golpe == "vento":
				_som_vento(0.06)
		return
	var ta := tg
	tg += dt
	match golpe:
		"sopro":
			if tg > SOPRA[0] and tg < SOPRA[1]:
				var u: float = (tg - SOPRA[0]) / (SOPRA[1] - SOPRA[0])
				var b := beira()
				var ax: float = lerpf(-470.0, 330.0, smoothstep(0.0, 1.0, u)) * (1.0 if _n % 4 < 2 else -1.0) + (0.0 if _n % 4 < 2 else -110.0)
				var a := Vector2(b.x + ax, _y)
				_alvo = a
				_sopra(ponto(Vector2(272, 284)), a, dt)
				_tremor = maxf(_tremor, 0.10)
				if tg > _solta:
					_solta = tg + 0.42
					if GameAudio.current:
						GameAudio.current.hit(0.8, 0.13, 260.0, 700.0, 0.6, "bandpass")
				if tg - SOPRA[0] > 0.25 and Vector2(P.x - a.x, (P.y - a.y) * 1.7).length() < 74.0:
					_fere(330.0, (P - a).normalized() * 260.0)
				if _brasa.is_empty() or absf(_brasa[-1].x - a.x) > 34.0:
					if u > 0.06:
						_brasa.append({"x": a.x, "y": a.y + randf_range(-10, 10), "t": 0.0, "s": randf()})
			if tg > 4.7:
				_acaba()
		"garra":
			if ta < 2.12 and tg >= 2.12:
				var c := ponto(Vector2(318, 548))
				_anel.append({"c": c, "r": 20.0, "f": false})
				if _n >= 3:
					_anel.append({"c": c, "r": -150.0, "f": false})
				_tremor = 0.65
				_som("slam", 1.6, 0.75)
				_som("rumble", 1.1)
				_poeira(c, 30)
			if tg > 3.4:
				_acaba()
		"vento":                                      # sai da colina, para no ar e sopra com as asas
			if tg < AR0:
				_decola(tg)
			elif tg < AR1:
				_pousa = 0.0
				var f := (AR0 - 0.55) * 0.95 + 0.02 + (tg - AR0) * 1.0
				ar = {"c": _alto() + Vector2(14.0 * sin(tg * 1.3), 0), "e": E_AR, "f": f, "a": 1.0, "m": Color.WHITE}
				_f0 = f
				_solta = 0.0 if ta < AR0 else _solta
				var g := fposmod(f, 1.0)
				if g < 0.45:                              # cada batida para baixo empurra
					jd._forca = 4.6
					var k := sin(g / 0.45 * PI)
					if p.jump_z <= 0.0:
						p._move(clampf((P.x - beira().x) / 400.0, -0.6, 0.6) * 190.0 * k * dt, 330.0 * k * dt)
					if floorf(f) != _solta:
						_solta = floorf(f)
						_som_vento(0.22)
						_tremor = maxf(_tremor, 0.28)
					if randf() < dt * 110.0 * k:
						_risco.append({"x": beira().x + randf_range(-560, 560), "y": beira().y + randf_range(-120, 60), "t": 0.0, "v": randf_range(620, 900), "d": randf_range(0.35, 0.6)})
				var q := Interior.na_arte("colina", P)
				if q.y > 955.0 or Vector2((q.x - 1268.0) / 800.0, (q.y - 806.0) / 196.0).length() > 0.95:
					_fere(240.0, Vector2(0, -170))
			else:
				if ta < AR1:
					_solta = 0.0
				if _pouso(tg - AR1, _f0):
					_acaba()


const AR0 := 2.05
const AR1 := 5.15
func _acaba() -> void:
	golpe = ""
	_n += 1
	_pausa = 1.5 if _n < 4 else 1.1


func _aviso(s: String) -> void:                  # no alto da tela, longe do Jin e do rosto do dragão
	var h = it.main.hud_node
	h.toast(s, true)
	h._toast_y = 6.0


func _fere(pw: float, empurra: Vector2) -> void:
	var p := it.player
	var mon: Monsters = it.main.monsters
	if p.special or mon.inv > 0.0 or p.jump_z > 22.0 or _socorro > 0.0 or (Passivas.current and Passivas.current.no_ar()):
		return
	mon.inv = 1.1
	var v: Vitals = it.main.hud_node.vitals
	v.hurt(pw, {"lv": it.main.levels.lv, "t": "dragao", "x": beira().x, "y": beira().y, "st": "cast"})
	p.knock = {"vx": empurra.x, "vy": empurra.y * 0.7, "t": 0.2}
	p.stagger = 0.28
	p.hurt_flash = 0.3
	_tremor = maxf(_tremor, 0.2)
	mon._snd_hit_jin()
	if v.v.hp <= v.mx.hp * 0.04:                # aqui o Jin não cai: ele se levanta e continua
		v.v.hp = maxf(1.0, v.v.hp)
		_socorro = 1.6
		p.stagger = 1.0
		_aviso("Júpiter: \"Levante, Jin! Você só perde se desistir.\"")
		_tom(440, 880, 0.8, 0.04)


# ---------------------------------------------------------------- golpes do Jin
func _toma(q: Vector2, z: float) -> void:
	if estado == "chama":
		_vai("ferido")
		if Vfx.current:
			var f := ponto(Vector2(440, 210))
			Vfx.current.spawn("critHit", f.x, f.y + 1.0, 0, {"sc": 3.4, "add": true})
		return
	if Vfx.current:
		Vfx.current.spawn("hitSpark", q.x, q.y, z, {"sc": 1.4, "add": true})
	if _imune <= 0.0:
		_imune = 0.9
		it.main.floats.lvl_float("Imune", Color(0.86, 0.84, 0.80), q.x, q.y - z * 0.5, false)
		_tom(1500, 1100, 0.10, 0.03)


func arco(rng: float) -> int:                    # golpe de perto: só alcança as patas na beirada
	if not lutando() or _sobe < 0.9 or _pousa < 0.9:
		return 0
	var P: Vector2 = it.player.global_position
	for x in [318.0, 610.0]:
		var c := ponto(Vector2(x, 540))
		if Vector2(P.x - c.x, (P.y - c.y) * 1.2).length() < rng + 70.0:
			_toma(c, 24.0)
			return 1
	return 0


func bola(b: Dictionary) -> bool:                # a bola de fogo que passa da beirada bate no peito
	if not lutando() or _sobe < 0.9:
		return false
	var d := Vector2(b.x, b.y) - beira()
	if d.y > 6.0 or d.y < -260.0 or absf(d.x + 20.0) > 185.0:
		return false
	_toma(Vector2(b.x, b.y), float(b.get("z", 20.0)))
	return true


# ---------------------------------------------------------------- fogo, brasa, pedras e vento
func _sopra(de: Vector2, para: Vector2, dt: float) -> void:
	var n := int(dt * 120.0 + randf())
	for i in n:
		var d := randf_range(0.42, 0.56)
		var a := para + Vector2(randfn(0, 20), randfn(0, 9))
		var o := de + Vector2(randfn(0, 5), randfn(0, 5))
		_fogo.append({"x": o.x, "y": o.y, "vx": (a.x - o.x) / d, "vy": (a.y - o.y) / d, "t": 0.0, "d": d * 1.30, "e": d, "r": randf_range(0.8, 1.2), "g": randf() * TAU, "i": randi() % 4, "v": randf_range(-3, 3)})
		var f: Dictionary = _fogo[-1]                 # nasceu em algum instante deste quadro: o jato sai contínuo
		var a0 := (randf() - 1.0) * dt             # o passo deste quadro ainda vem em _particulas
		f.t = a0
		f.x += f.vx * a0
		f.y += f.vy * a0


func _poeira(c: Vector2, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		var f := randf_range(40, 190)
		_pedras.append({"x": c.x, "y": c.y, "z": 4.0, "vx": cos(a) * f, "vy": sin(a) * f * 0.5, "vz": randf_range(90, 300), "t": 0.0, "d": randf_range(0.5, 1.0), "r": randf_range(2.0, 6.0), "p": randf() < 0.55, "g": randf() * TAU})


func _particulas(dt: float) -> void:
	for f in _fogo:
		f.t += dt
		if f.t > f.e:                            # bateu no chão: espalha e sobe
			f.vx *= 0.80
			f.vy = lerpf(f.vy, -70.0, 0.25)
		f.x += f.vx * dt
		f.y += f.vy * dt
		f.g += f.v * dt
	_fogo = _fogo.filter(func(f): return f.t < f.d)
	var P: Vector2 = it.player.global_position
	for b in _brasa:
		b.t += dt
		if lutando() and b.t > 0.25 and b.t < 1.5 and Vector2(P.x - b.x, (P.y - b.y) * 1.8).length() < 26.0:
			_fere(210.0, Vector2.ZERO)
	_brasa = _brasa.filter(func(b): return b.t < 2.1)
	for q in _pedras:
		q.t += dt
		q.x += q.vx * dt
		q.y += q.vy * dt
		q.vz -= 620.0 * dt
		q.z = maxf(0.0, q.z + q.vz * dt)
	_pedras = _pedras.filter(func(q): return q.t < q.d)
	for r in _risco:
		r.t += dt
		r.y += r.v * dt
	_risco = _risco.filter(func(r): return r.t < r.d)
	for a in _anel:
		var antes: float = a.r
		a.r += 330.0 * dt
		if a.r > 0.0 and a.r < 720.0:
			for j in int(dt * 110.0 + randf()):
				var g := randf() * PI
				_pedras.append({"x": a.c.x + cos(g) * a.r, "y": a.c.y + sin(g) * a.r * 0.62, "z": 3.0, "vx": cos(g) * 60.0, "vy": sin(g) * 30.0, "vz": randf_range(70, 190), "t": 0.0, "d": randf_range(0.35, 0.7), "r": randf_range(2.0, 4.5), "p": randf() < 0.45, "g": randf() * TAU})
		if a.r > 0.0 and not a.f and lutando():
			var d := Vector2(P.x - a.c.x, (P.y - a.c.y) / 0.62).length()
			if d >= antes - 16.0 and d <= a.r + 10.0:
				if it.player.jump_z > 10.0:
					a.f = true                       # pulou a onda
				elif it.main.monsters.inv <= 0.0:
					a.f = true
					_fere(360.0, (P - a.c).normalized() * 330.0)
	_anel = _anel.filter(func(a): return a.r < 980.0)


# ---------------------------------------------------------------- desenho
func _desenha() -> void:
	for n in [_longe, _tras, _frente, _chao, _brilho, _onda, _ar]:
		n.queue_redraw()
	_bar.queue_redraw()


func _corpo(no: Node2D, src: Rect2, tudo := false) -> void:
	if filme == null or filme.tex == null or _sobe <= 0.0 or _pousa <= 0.0:
		return
	var o := _canto()
	var m := Color.WHITE.lerp(Color(1.9, 1.5, 1.0), _clarao * 0.8)
	for q in [[filme.velha, filme.velha_r], [filme.tex, filme.ret]]:
		if q[0] == null or (q[0] == filme.velha and filme.troca <= 0.0):
			continue
		var r: Rect2 = q[1] if tudo else src.intersection(q[1])
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		m.a = (1.0 - filme.troca if q[0] == filme.tex and filme.troca > 0.0 else 1.0) * _pousa
		no.draw_texture_rect_region(q[0], Rect2(o + r.position * S, r.size * S), Rect2(r.position - q[1].position, r.size), m)


func _desenha_tras() -> void:
	_corpo(_tras, Rect2(), true)


func _desenha_frente() -> void:                  # só as patas, por cima da beirada
	if _sobe < 0.75:
		return
	_corpo(_frente, Rect2(236, 440, 166, 136))
	_corpo(_frente, Rect2(556, 440, 130, 82))
	_corpo(_frente, Rect2(533, 522, 153, 54))     # a garra de dentro fica mais para a esquerda que o braço


# ritmo da batida: desce com força, sobe mais devagar; f em batidas (1 = uma batida inteira)
const BATE := [0.0, 0.10, 0.20, 0.30, 0.44, 0.58, 0.74, 0.88, 1.0]
static func _asa(f: float) -> float:
	var u := fposmod(f, 1.0)
	for k in 8:
		if u < BATE[k + 1]:
			return k + (u - BATE[k]) / (BATE[k + 1] - BATE[k])
	return 0.0


func _quadro_voo(no: Node2D, tx: Texture2D, f: float, c: Vector2, e: float, m: Color, vira := false) -> void:
	var i := int(f) % 8
	c.y -= 26.0 * e * sin(TAU * f / 8.0 - 0.5)            # o corpo sobe quando as asas descem
	var s := Rect2((i % 4) * 340, (i >> 2) * 380, 340, 380)
	no.draw_set_transform(c, 0.0, Vector2(-e if vira else e, e))
	no.draw_texture_rect_region(tx, Rect2(-170, -190, 340, 380), s, m)
	var j := (i + 1) % 8                          # passagem macia para o quadro seguinte
	no.draw_texture_rect_region(tx, Rect2(-170, -190, 340, 380), Rect2((j % 4) * 340, (j >> 2) * 380, 340, 380), Color(m, m.a * smoothstep(0.35, 1.0, f - floorf(f))))
	no.draw_set_transform_matrix(Transform2D.IDENTITY)


func _castelo() -> Vector2:
	return it.torre._reino.global_position + Vector2(486, 92)


const AR := Color(0.70, 0.80, 0.96)
func _desenha_longe() -> void:
	_voo(_longe, Color.WHITE)


# de noite o mesmo voo aparece de leve por cima da escuridão
func _desenha_brilho() -> void:
	var n := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting and it.solar else 0.0
	if n > 0.05 and estado != "":
		_voo(_brilho, Color(1, 1, 1, 0.34 * n * (1.0 - smoothstep(1.7, 2.1, float(ar.get("e", 0.0))))))


func _folha(no: Node2D, tx: Texture2D, cols: int, i: int, c: Vector2, e: float, m: Color) -> void:
	var w := tx.get_width() / float(cols)
	var h := tx.get_height() / 2.0
	no.draw_texture_rect_region(tx, Rect2(c - Vector2(w, h) * e / 2.0, Vector2(w, h) * e), Rect2((i % cols) * w, (i / cols) * h, w - 2.0, h - 2.0), m)


# de uma pose da virada para a outra: x = pose (0 de frente ... 3 três quartos de costas)
func _vira(no: Node2D, x: float, c: Vector2, e: float, m: Color) -> void:
	var i := clampi(int(floorf(x)), 0, 3)
	var k := smoothstep(0.55, 1.0, x - i) if i < 3 else 0.0
	_folha(no, _t_vira, 2, i, c, e / 2.2, m if k < 0.5 else Color(m, m.a * (1.0 - smoothstep(0.5, 1.0, k))))
	if k > 0.0:
		_folha(no, _t_vira, 2, i + 1, c, e / 2.2, Color(m, m.a * minf(1.0, k * 2.0)))


func _voo(no: Node2D, cor: Color) -> void:
	if _t_lado == null:
		return
	if not ar.is_empty():
		var m: Color = ar.m * cor
		m.a *= float(ar.a)
		_articula(no, ar.c, ar.e, ar.f, m)
		return
	var k := _castelo()
	if estado == "voo":
		var u := te / 5.4
		var bruma: Color = AR.lerp(Color.WHITE, 0.35 + 0.3 * u) * cor
		if u < 0.70:                              # cruza o reino por cima do castelo, de lado
			var q := u / 0.70
			var c := k + Vector2(lerpf(620, -210, q), -62 - 46 * sin(q * PI))
			var e := lerpf(0.13, 0.20, q)
			if no == _longe:
				no.draw_set_transform(Vector2(c.x + 10, k.y + 34), 0, Vector2(1, 0.25))      # a sombra corre pelos campos
				no.draw_circle(Vector2.ZERO, 150 * e, Color(0.05, 0.10, 0.16, 0.16))
				no.draw_set_transform_matrix(Transform2D.IDENTITY)
			_quadro_voo(no, _t_lado, _asa(te * 0.95), c, e, bruma)
		else:                                     # faz a curva até ficar de frente
			var q := (u - 0.70) / 0.30
			var c := k + Vector2(-210 - 70 * sin(q * PI * 0.6) + 340 * q * q, -62 - 56 * q)
			_vira(no, 2.0 - 2.0 * smoothstep(0.1, 0.9, q), c, lerpf(0.13, 0.16, q), bruma)
	elif estado == "parte" and te >= 2.6:
		var u := clampf((te - 2.6) / 5.6, 0.0, 1.0)
		var e := E_AR * exp(-3.6 * u) * (1.0 - 0.3 * u)
		var c := _alto() + Vector2(560.0 * smoothstep(0.0, 0.8, u), -210.0 * smoothstep(0.05, 0.9, u) - 12.0 * e * sin(te * 5.0))
		var m: Color = Color.WHITE.lerp(AR, u) * cor
		m.a *= 1.0 - smoothstep(0.90, 1.0, u)
		var x := (te - 2.6) / 0.42                 # vira no ar...
		if x < 4.0:
			_vira(no, x, c, e, m if x < 3.6 else Color(m, m.a * (4.0 - x) / 0.4))
		if x > 3.5:                                # ... e vai embora de costas
			var f := _asa(te * 1.05)
			var i := int(f) % 8
			var a := clampf((x - 3.5) / 0.4, 0.0, 1.0)
			_folha(no, _t_costas, 4, i, c, e * 1.05, Color(m, m.a * a))
			_folha(no, _t_costas, 4, (i + 1) % 8, c, e * 1.05, Color(m, m.a * a * smoothstep(0.35, 1.0, f - floorf(f))))


func _desenha_chao() -> void:
	if not ar.is_empty() and float(ar.e) > 0.7:   # a sombra dele cobre a colina
		var u := smoothstep(0.7, 1.4, float(ar.e)) * 0.5 * float(ar.a)
		var c := beira() + Vector2(0, 90)
		_chao.draw_set_transform(c, 0, Vector2(1, 0.42))
		for r in 5:
			_chao.draw_circle(Vector2.ZERO, 420.0 - r * 50.0, Color(0.02, 0.03, 0.08, 0.10 * sin(u * PI)))
		_chao.draw_set_transform_matrix(Transform2D.IDENTITY)
	if golpe == "sopro" and tg < SOPRA[0] + 0.3:  # onde o fogo vai varrer
		var a := smoothstep(0.1, 0.7, tg) * (1.0 - smoothstep(SOPRA[0], SOPRA[0] + 0.3, tg)) * (0.75 + 0.25 * sin(tg * 16.0))
		var b := beira()
		var x := b.x + (-470.0 if _n % 4 < 2 else -440.0)
		_chao.draw_texture_rect(_t_luz, Rect2(x - 40, _y - 34, 880, 68), false, Color(1.0, 0.34, 0.08, 0.62 * a))
	for b in _brasa:
		var a := smoothstep(0.0, 0.2, b.t) * (1.0 - smoothstep(1.2, 2.1, b.t))
		_chao.draw_texture_rect(_t_luz, Rect2(b.x - 40, b.y - 17, 80, 34), false, Color(0.06, 0.03, 0.02, 0.55 * a))
		_chao.draw_texture_rect(_t_luz, Rect2(b.x - 34, b.y - 13, 68, 26), false, Color(1.0, 0.38, 0.08, 0.7 * a))


func _desenha_onda() -> void:
	for a in _anel:
		if a.r <= 0.0:
			continue
		var k: float = 1.0 - smoothstep(560.0, 980.0, a.r)
		_onda.draw_set_transform(a.c, 0, Vector2(1, 0.62))
		_onda.draw_arc(Vector2.ZERO, a.r - 26.0, 0.0, PI, 64, Color(0.12, 0.06, 0.03, 0.34 * k), 50.0, true)
		_onda.draw_arc(Vector2.ZERO, a.r, 0.0, PI, 64, Color(1.0, 0.42, 0.10, 0.72 * k), 26.0, true)
		_onda.draw_arc(Vector2.ZERO, a.r + 3.0, 0.0, PI, 64, Color(1.0, 0.90, 0.60, 0.95 * k), 9.0, true)
		_onda.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _cor_fogo(u: float) -> Color:
	if u < 0.22:
		return Color(1.0, 0.97, 0.72).lerp(Color(1.0, 0.76, 0.24), u / 0.22)
	if u < 0.6:
		return Color(1.0, 0.76, 0.24).lerp(Color(0.96, 0.32, 0.06), (u - 0.22) / 0.38)
	return Color(0.96, 0.32, 0.06).lerp(Color(0.30, 0.07, 0.04), (u - 0.6) / 0.4)


func _desenha_ar() -> void:
	if _t_chama == null:
		return
	var n := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
	var sb := Color.WHITE.lerp(Color(0.42, 0.44, 0.62), n)      # pedra, poeira e vento não têm luz própria
	for b in _brasa:                              # línguas de fogo no chão
		var a := smoothstep(0.05, 0.3, b.t) * (1.0 - smoothstep(1.1, 2.0, b.t))
		for j in 3:
			var v := fmod(t * 1.7 + b.s * 5.0 + j / 3.0, 1.0)
			var r := (22.0 - 11.0 * v) * a
			_ar.draw_texture_rect_region(_t_chama, Rect2(b.x + sin(j * 2.4 + b.s * 9.0) * 13.0 - r, b.y - 8.0 - 46.0 * v - r * 1.4, r * 2, r * 2.8), Rect2(((j + int(b.s * 4.0)) % 4) * 128, 0, 128, 128), Color(_cor_fogo(0.12 + v * 0.75), a * (1.0 - v * 0.8)))
	for f in _fogo:
		var u: float = f.t / f.d
		var r: float = lerpf(15.0, 64.0, pow(u, 0.8)) * f.r
		_ar.draw_set_transform(Vector2(f.x, f.y), f.g)
		var s := Rect2(int(f.i) * 128, 0, 128, 128)
		_ar.draw_texture_rect_region(_t_chama, Rect2(-r, -r, r * 2, r * 2), s, Color(_cor_fogo(u), 0.95 * (1.0 - smoothstep(0.62, 1.0, u))))
		if u < 0.8:                               # miolo mais quente
			var r2 := r * 0.58
			_ar.draw_texture_rect_region(_t_chama, Rect2(-r2, -r2, r2 * 2, r2 * 2), s, Color(_cor_fogo(u * 0.42), 0.85 * (1.0 - u / 0.8)))
	_ar.draw_set_transform_matrix(Transform2D.IDENTITY)
	for q in _pedras:
		var u: float = q.t / q.d
		var o := Vector2(q.x, q.y - q.z)
		if q.p:
			_ar.draw_set_transform(o, q.g + q.t * 6.0)
			_ar.draw_colored_polygon(PackedVector2Array([Vector2(-1, -0.7) * q.r, Vector2(0.5, -1) * q.r, Vector2(1, 0.4) * q.r, Vector2(-0.4, 0.9) * q.r]), Color(0.36, 0.33, 0.31, 1.0 - smoothstep(0.7, 1.0, u)) * sb)
			_ar.draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			var r: float = q.r * (2.5 + 6.0 * u)
			_ar.draw_texture_rect(_t_luz, Rect2(o.x - r, o.y - r, r * 2, r * 2), false, Color(0.62, 0.52, 0.40, 0.42 * (1.0 - u)) * sb)
	for r in _risco:
		var a := sin(clampf(r.t / r.d, 0.0, 1.0) * PI)
		var dx: float = (r.x - beira().x) * 0.10
		_ar.draw_line(Vector2(r.x, r.y), Vector2(r.x - dx * 0.5, r.y - 95.0), Color(1, 1, 1, 0.34 * a) * sb, 2.2, true)
	var P: Vector2 = it.player.global_position
	if estado == "chama":                         # a chama âmbar acende no Jin
		var a := smoothstep(0.0, 1.0, te)
		_ar.draw_texture_rect(_t_luz, Rect2(P.x - 62, P.y - 122, 124, 150), false, Color(1.0, 0.66, 0.16, (0.40 + 0.10 * sin(t * 6.0)) * a))
		for j in 7:
			var v := fmod(t * 0.9 + j / 7.0, 1.0)
			var r := 13.0 * (1.0 - v)
			_ar.draw_texture_rect_region(_t_chama, Rect2(P.x + sin(j * 2.1 + t) * 26.0 - r, P.y - 10.0 - 92.0 * v - r, r * 2, r * 2), Rect2((j % 4) * 128, 0, 128, 128), Color(1.0, 0.72 - 0.3 * v, 0.14, a * (1.0 - v)))
	if _escamas >= 0.0:                           # cinco escamas descem do dragão até o Jin
		var de := ponto(Vector2(610, 330))
		for j in 5:
			var v := clampf((_escamas - 0.28 * j) / 2.0, 0.0, 1.0)
			if v <= 0.0:
				continue
			var g := _escamas * 1.5 + j * TAU / 5.0
			var roda := P + Vector2(cos(g) * 82.0, -64.0 + sin(g) * 24.0)
			var some := smoothstep(4.0, 5.0, _escamas)
			roda = roda.lerp(P + Vector2(0, -50), some)
			var o := de.lerp(roda, smoothstep(0.0, 1.0, v)) + Vector2(0, -130.0 * sin(v * PI))
			var e := lerpf(0.50, 0.66, v) * (1.0 - 0.8 * some)
			_ar.draw_texture_rect(_t_luz, Rect2(o.x - 40, o.y - 40, 80, 80), false, Color(1.0, 0.45, 0.10, 0.62 * (1.0 - some)))
			_ar.draw_set_transform(o, sin(_escamas * 2.0 + j) * 0.5, Vector2(e, e))
			_ar.draw_texture(_t_escama, Vector2(-48, -48), Color(1.15, 1.1, 1.05, 1.0 - smoothstep(0.7, 1.0, some)))
			_ar.draw_set_transform_matrix(Transform2D.IDENTITY)


# de noite: o dragão, o fogo e as escamas têm luz própria
func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	if estado == "" or filme == null:
		return
	if filme.tex and _sobe > 0.0 and _pousa > 0.0:
		var k := 0.34 * _pousa + (0.14 if golpe == "sopro" else 0.0)
		var o := _canto()
		var fim := (beira().y + 1.0 - o.y) / S          # atrás da beirada só aparece até aqui
		for q in [Rect2(-400, -300, 1900, 300.0 + fim), Rect2(236, fim, 166, 576.0 - fim), Rect2(533, fim, 153, 576.0 - fim)]:
			var r: Rect2 = q.intersection(filme.ret)      # as patas, por cima da beirada, também recebem a luz
			if r.size.x > 0.0 and r.size.y > 0.0:
				nl.add_region(filme.tex, Rect2(r.position - filme.ret.position, r.size), Rect2(o + r.position * S, r.size * S), k * night, true)
	for a in _anel:
		if a.r > 0.0 and a.r < 700.0:
			for j in 5:
				var q: Vector2 = a.c + Vector2(cos(PI * (0.1 + 0.2 * j)), sin(PI * (0.1 + 0.2 * j)) * 0.62) * a.r
				nl.add_light(_t_quente, Rect2(q.x - 80, q.y - 60, 160, 120), 0.40 * night)
	if golpe == "sopro" and tg > SOPRA[0] and tg < SOPRA[1]:
		var m := ponto(Vector2(272, 284))
		for j in 4:
			var q := m.lerp(_alvo, j / 3.0)
			var r := 70.0 + 45.0 * j
			nl.add_light(_t_quente, Rect2(q.x - r, q.y - r, r * 2, r * 2), 0.55 * night)
	for i in range(0, _brasa.size(), 2):
		var b: Dictionary = _brasa[i]
		nl.add_light(_t_quente, Rect2(b.x - 60, b.y - 60, 120, 100), 0.55 * night * (1.0 - smoothstep(1.2, 2.1, b.t)))
	if estado == "chama" or _escamas >= 0.0:
		var P: Vector2 = it.player.global_position
		nl.add_light(_t_quente, Rect2(P.x - 130, P.y - 170, 260, 240), 0.6 * night)


func _desenha_barra() -> void:
	if not lutando():
		return
	var av = it.main.hud_node._toast            # um aviso no alto: a barra dá lugar a ele
	_bar.modulate.a = 1.0 - (av.modulate.a if av and av.visible else 0.0)
	var vs := _bar.size
	var w := minf(vs.x * 0.21, 230.0)            # ao lado do medalhão: embaixo taparia o Jin
	var fs := int(clampf(vs.x * 0.018, 13.0, 18.0))
	var bh := clampf(vs.x * 0.009, 7.0, 10.0)
	var x0 := 124.0
	var by := 40.0
	var p := Vector2(x0, by - 10.0)
	_bar.draw_string_outline(_fonte, p, NOME, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.16, 0.03, 0.02, 0.9))
	_bar.draw_string(_fonte, p, NOME, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ffd9a0"))
	_bar.draw_rect(Rect2(x0 - 4, by - 4, w + 8, bh + 8), Color(0.16, 0.05, 0.03))
	_bar.draw_rect(Rect2(x0 - 2, by - 2, w + 4, bh + 4), Color(0.80, 0.56, 0.24))
	_bar.draw_rect(Rect2(x0, by, w, bh), Color(0.12, 0.05, 0.03))
	var fw := w * _mostra                          # a prova: enche de âmbar enquanto o Jin continua de pé
	if fw > 0.5:
		var k := 1.0 + (0.18 * sin(t * 7.0) if estado == "chama" else 0.0)
		var c0 := Color(1.0 * k, 0.90 * k, 0.52 * k)
		var c1 := Color(0.95 * k, 0.56 * k, 0.12 * k)
		_bar.draw_polygon(PackedVector2Array([Vector2(x0, by), Vector2(x0 + fw, by), Vector2(x0 + fw, by + bh), Vector2(x0, by + bh)]), PackedColorArray([c0, c0, c1, c1]))
