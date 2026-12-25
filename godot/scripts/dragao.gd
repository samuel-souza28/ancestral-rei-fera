class_name Dragao
extends Node
# A Prova do Dragão, no alto da colina de Gaia. O Dragão Vermelho vem voando do Reino Nobre, agarra a beirada por fora da
# montanha e testa o Jin: ninguém vence nem perde. Nada fere o dragão até a chama âmbar; aí ele baixa a cabeça e dá as escamas.
# Corpo: vídeos (tools/arte_dragao_filmes.py, scripts/filme.gd). Fogo, onda, vento e escamas são desenhados aqui.
const NOME := "Dragão Vermelho"
const L := 1120.0                        # largura do quadro no mundo
const S := L / 1024.0
const PE := Vector2(464, 526)            # ponto do quadro que fica na beirada
const BEIRA := Vector2(1268, 592)        # na arte da colina
const JUP := Vector2(1490, 962)          # de onde o Júpiter assiste
const ORDEM := ["garra", "sopro", "vento", "chuva", "garra", "alto", "sopro", "rasante", "garra", "sopro", "chuva", "alto"]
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
var vort: Filme = null                   # o redemoinho de fogo (tools/arte_vortice.py)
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
var _fumo: Array = []                    # fumaça {x, y, vx, vy, t, d, r, g, i}
var _bolas: Array = []                   # bolas de fogo no ar {a, b, t, d, h, r}
var _lado := 1.0                         # 1 = varre da esquerda para a direita
var _vq := -1.0
var _gv := -1.0                          # segundos do redemoinho de fogo (-1 = não tem)
var _boca := Vector2.ZERO                # de onde sai o fogo agora
var _mov := Vector2.ZERO                 # o filme inteiro anda, cresce e inclina (vindo do castelo, saindo e voltando na rasante)
var _esc := 1.0
var _giro := 0.0
var _id := 0.0                           # quadro do "idle": respira indo e voltando; os golpes só saem do quadro 0
var _id_v := 0.0
var _id_f := 0.0
var _casa := false                       # voltando para o quadro 0
var _qv := 0                            # o mesmo, na volta da rasante
var _qa := -1                            # quadro anterior do golpe
var _espera := 0.0
var _reza := 0.0
var _dtf := 0.0                          # tempo dos filmes: para quando o próximo quadro ainda não abriu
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
var _brilho: Node2D
var ar := {}                             # {c, e, f, lado}: passando de lado, na rasante
var _pousa := 1.0                        # quanto o filme aparece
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
		_t_chama = load("res://assets/dragao/chama.png")
		_t_escama = load("res://assets/dragao/escama.png")
		_t_quente = NightLights._radial(128, [[0.0, Color(1, 0.72, 0.40, 1)], [0.4, Color(1, 0.48, 0.18, 0.42)], [1.0, Color(1, 0.36, 0.10, 0)]])
		_t_luz = NightLights._radial(64, [[0.0, Color(1, 1, 1, 1)], [0.4, Color(1, 1, 1, 0.45)], [1.0, Color(1, 1, 1, 0)]])
		filme = Filme.new("res://data/dragao.json", "res://data/dragao.bin")
		vort = Filme.new("res://data/vortice.json", "res://data/vortice.bin")
	_z0 = it.player._cam.zoom.x
	jd.lobo.visible = false
	it.main.hud_node.talk.fala_cena(CHAMADA, func(): _vai("chega"))


func _vai(e: String) -> void:
	estado = e
	te = 0.0
	_qa = -1
	_solta = 0.0
	var h = it.main.hud_node
	var pl := it.player
	match e:
		"chega":
			pl.special = true
			pl.dir = 0
			pl._request_idle(0)
			h.visible = false
			_toque_antigo = h.toque_na_cena
			h.toque_na_cena = func() -> bool: return true
			_sobe = 1.0
			_pousa = 0.0
			_som_vento(0.05)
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
			h.talk.fala_cena(ADEUS2 if _ja() else RESPEITO, func(): _vai("levanta" if _ja() else "presente"))
		"presente":
			_escamas = 0.0
			_tom(523, 1047, 0.9, 0.04)
		"adeus":
			h.talk.fala_cena(ADEUS, func(): _vai("levanta"))
		"levanta":
			h.visible = false
		"parte":
			_som_vento(0.07)
		"fim":
			_fim()


# ---------------------------------------------------------------- os filmes
func _q(x: float) -> int:                    # segundos -> quadro (a sobra deixa o passo firme: um quadro a cada dois da tela)
	return int(x * Filme.QPS + 0.25)


func _passou(c: String, m: String, i: int) -> bool:      # cruzou a marca agora
	var k := filme.marca(c, m)
	return _qa < k and i >= k


func _solto() -> void:
	_mov = Vector2.ZERO
	_esc = 1.0
	_giro = 0.0


func _tranco() -> void:
	_tremor = 0.75
	_som("slam", 1.3, 0.8)
	_poeira(ponto(Vector2(318, 540)), 18)
	_poeira(ponto(Vector2(610, 540)), 18)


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
	if vort:
		vort.fecha()
	vort = null
	_gv = -1.0
	_bolas.clear()
	_boca = Vector2.ZERO
	for a in [_anel, _fogo, _brasa, _pedras, _risco, _fumo]:
		a.clear()
	_escamas = -1.0
	golpe = ""
	_sobe = 0.0
	ar = {}
	_pousa = 1.0
	_solto()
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
	var falta := filme != null and filme.falta or vort != null and _gv >= 0.0 and vort.falta
	if falta:                                 # o relógio do filme espera o quadro, até um limite
		_espera += dt
	else:
		_espera = maxf(0.0, _espera - dt * 0.25)
	_dtf = 0.0 if falta and _espera < 0.5 else dt
	te += _dtf
	_reza = _reza + _dtf if estado in ["fala2", "presente", "adeus"] else 0.0
	_imune = maxf(0.0, _imune - dt)
	_clarao = maxf(0.0, _clarao - dt / 0.8)
	_tremor = maxf(0.0, _tremor - dt)
	if _tremor > 0.0:
		it.player.shake = maxf(it.player.shake, _tremor)
	var fecha := estado != "chamada" and not (estado == "parte" and te > 4.7)
	_cam = move_toward(_cam, 1.0 if fecha else 0.0, dt / 1.8)
	_camera()
	var h = it.main.hud_node
	h.top.position.x = -(h.top.get_viewport_rect().size.x / 2.0 - 62.0) * smoothstep(0.0, 1.0, _cam)
	match estado:
		"chega":                                  # o redemoinho de fogo gira na beirada, ele surge de dentro, abre as asas, espalha o fogo e pousa
			_gv = te - GIRA0
			var v := _gv * Filme.QPS
			var i := _q(maxf(0.0, _gv - SURGE / Filme.QPS))
			_pousa = smoothstep(48.0, 60.0, v)
			_esc = exp(lerpf(log(0.42), 0.0, smoothstep(56.0, 80.0, v)))
			_redemoinho(v)
			if v > 86.0:
				jd._forca = lerpf(jd._forca, 3.6, 0.1)
				if te > _solta and i < filme.marca("chega", "agarra") - 10:
					_solta = te + 0.9
					_som_vento(0.16)
			if _passou("chega", "agarra", i):
				_tranco()
			_qa = i
			if i >= filme.total("chega"):
				_solto()
				_gv = -1.0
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
		"levanta":                                # sai da reverência
			if _q(te) >= filme.total("levanta"):
				_vai("parte")
		"parte":
			_gv = te - 0.95                            # decola, o redemoinho o envolve e ele some
			var v := _gv * Filme.QPS
			_pousa = 1.0 - smoothstep(50.0, 64.0, v)
			_esc = exp(lerpf(0.0, log(0.42), smoothstep(42.0, 66.0, v)))
			_redemoinho(v)
			if te > _solta and v < 40.0:
				_solta = te + 0.9
				_som_vento(0.14)
				jd._forca = 3.4
			if te > 6.4:
				_vai("fim")
				_desenha()
				return
	_particulas(dt)
	_mostra = lerpf(_mostra, _barra_k, 0.12)
	_anima(dt)
	_desenha()


const GIRA0 := 0.9                       # a câmera se afasta antes de o fogo nascer
const SURGE := 44.0                      # quadro do redemoinho em que o filme do dragão começa
func _redemoinho(v: float) -> void:          # vento, tremor, fagulhas e som do redemoinho; v = quadro dele
	if v < 0.0 or v > 100.0:
		_vq = -1.0
		return
	var k := smoothstep(0.0, 34.0, v) * (1.0 - smoothstep(70.0, 92.0, v))
	jd._forca = maxf(jd._forca, 1.0 + 4.0 * k)
	_tremor = maxf(_tremor, 0.16 * k)
	if _vq < 0.0:
		_som("rumble", 1.0, 0.8)
		_tom(60, 210, 1.6, 0.08)
	for m in [2.0, 18.0, 34.0, 50.0]:
		if _vq < m and v >= m and GameAudio.current:
			GameAudio.current.hit(1.0, 0.10 + 0.0022 * m, 180.0 + 6.0 * m, 760.0, 0.7, "bandpass")
	if _vq < 70.0 and v >= 70.0:                 # estoura
		_tremor = 0.7
		_som("slam", 1.1, 0.9)
		_som("roar", 0.8, 0.95 if estado == "chega" else 1.2)
		for j in 70:
			var g := randf() * TAU
			_faisca(ponto(Vector2(472 + cos(g) * 180.0, 250 + sin(g) * 150.0)), g, randf_range(220, 640), 0.9, 0.34)
	elif randf() < 0.55 * k:
		var u := randf()
		_faisca(ponto(Vector2(472 + (90.0 + 230.0 * u) * signf(randf() - 0.5), 540.0 - 560.0 * u)), randf_range(-2.6, -0.5), randf_range(120, 340), 0.8, 0.26)
	_vq = v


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
	if filme == null or not estado in ["chega", "rugido", "fala", "luta", "chama", "ferido", "respeito", "fala2", "presente", "adeus", "levanta", "parte"]:
		return
	if vort:                                      # o redemoinho já fica pronto antes da hora
		var v := _q(maxf(0.0, _gv))
		var n := vort.total("vortice")
		if _gv >= 0.0 and v < n or estado == "chega" and _gv < 0.0 or estado == "levanta":
			var dv: Array = []
			for k in range(1, Filme.FRENTE + 1):
				dv.append(["vortice", mini(v + k, n - 1)])
			vort.mostra("vortice", v, dv, dt, false, _espera >= 0.5)
		else:
			vort.falta = false
	var L: Array = _agora(0.0)
	var antes: String = filme.cena
	var solta: bool = (antes == "idle" and filme.indice() > 1 or antes == "respira" and filme.indice() > 2) and L[0] != "idle" and L[0] != antes        # saiu do meio da respiração: a pose muda, passa macio
	if L[0] == "idle":
		if antes != "idle" and filme.img >= 0:
			_id = 0.0
			_id_v = 0.0
			_id_f = 0.0
		_respira(dt)
		L = ["idle", clampi(roundi(_id), 0, 60)]
	var d: Array = []
	var fx := _id_f
	for k in range(1, Filme.FRENTE + 1):
		if L[0] == "idle":
			if _casa:                                # já deixa pronto o começo do próximo golpe
				d.append(["idle", clampi(roundi(_id * (1.0 - k / 14.0)), 0, 60)])
				if _n < ORDEM.size():
					var g: String = {"rasante": "sai"}.get(ORDEM[_n], ORDEM[_n])
					d.append([g, mini(k - 1, filme.total(g) - 1)])
			else:
				fx += TAU / 6.2 / Filme.QPS
				d.append(["idle", clampi(roundi(30.0 - 30.0 * cos(fx)), 0, 60)])
		else:
			var z := _agora(k / Filme.QPS)
			d.append(z if z[0] != "idle" else ["idle", mini(k, 6)])
	filme.mostra(L[0], L[1], d, dt, solta, _espera >= 0.5 or L[0] == "idle")


# parado ele respira: vai e volta macio; antes de um golpe procura o quadro 0, de onde todos os golpes saem emendados
func _respira(dt: float) -> void:
	_casa = estado == "luta" and golpe == "" and _pausa < 1.0
	if _casa:
		_id_v += (-20.0 * _id - 9.0 * _id_v) * dt
		_id = maxf(0.0, _id + _id_v * dt)
		_id_f = acos(clampf(1.0 - _id / 30.0, -1.0, 1.0))
	else:
		_id_f += TAU / 6.2 * dt
		var x := 30.0 - 30.0 * cos(_id_f)
		_id_v = (x - _id) / maxf(dt, 0.001)
		_id = x


# [filme, quadro] daqui a q segundos
func _agora(q: float) -> Array:
	var parado := ["idle", 0]
	var toca := func(c: String, x: float) -> Array:
		var i := _q(x)
		return [c, i] if i < filme.total(c) else parado
	match estado:
		"chega":
			return toca.call("chega", maxf(0.0, te + q - GIRA0 - SURGE / Filme.QPS))
		"rugido":
			return toca.call("rugido", te + q)
		"ferido":
			return ["ferido", mini(_q(te + q), filme.total("ferido") - 1)]
		"levanta":
			var i := _q(te + q)
			return ["levanta", i] if i < filme.total("levanta") else ["parte", mini(i - filme.total("levanta"), 20)]
		"parte":
			return ["parte", mini(_q(te + q), filme.total("parte") - 1)]
		"respeito", "fala2", "presente", "adeus":
			var n := filme.total("respeito")
			if estado == "respeito" and _q(te + q) < n:
				return ["respeito", _q(te + q)]
			return ["respira", roundi(16.0 - 16.0 * cos((_reza + q) * 1.5)) if estado != "respeito" else 0]
	match golpe:
		"garra", "chuva", "sopro", "alto", "vento":
			return toca.call(golpe, tg + q)
		"rasante":
			var x := tg + q
			if x < _r1():
				return ["sai", mini(_q(x), filme.total("sai") - 1)]
			return toca.call("volta", maxf(0.0, x - _r2()) + 1.0)
	return parado


static func _vaivem(i: int, n: int) -> int:
	var m := posmod(i, 2 * n - 2)
	return m if m < n else 2 * n - 2 - m


func _c_alto() -> Vector2:                    # onde ele para no ar, na frente da colina
	return beira() + Vector2(-20, -262)


# o jato do quadro que está na tela: queima, clareia, solta fagulha e fumaça
func _sopro_video(P: Vector2, dt: float) -> void:
	var j = filme.info.jato.get(str(filme.img))
	if j == null:
		return
	_boca = ponto(Vector2(j[0], j[1]))
	var lin: Array = j[2]
	var fim := -1
	for k in lin.size():
		if lin[k] != null:
			fim = k
	if fim < 0:
		return
	var pe := ponto(Vector2(lin[fim][0], lin[fim][2]))        # até onde o fogo já chegou
	_alvo = pe
	_tremor = maxf(_tremor, 0.11)
	if tg > _solta:
		_solta = tg + 0.40
		if GameAudio.current:
			GameAudio.current.hit(0.9, 0.14, 240.0, 680.0, 0.62, "bandpass")
	for k in int(dt * 26.0 + randf()):                      # fagulhas que escapam do jato
		var z := _boca.lerp(pe, randf_range(0.25, 1.0))
		_faisca(z + Vector2(randfn(0, 34), randfn(0, 20)), randf_range(-PI, 0.0), randf_range(60, 230), 0.7, 0.20)
	if fim < 12:
		return
	for k in int(dt * 15.0 + randf()):
		_fumaca(pe + Vector2(randfn(0, 80), randf_range(-40, 14)), randf_range(0.8, 1.35))
	for k in int(dt * 20.0 + randf()):
		_faisca(pe + Vector2(randfn(0, 95), randf_range(-24, 16)), randf_range(-2.4, -0.7), randf_range(90, 280), 0.6, 0.42)
	# na altura do Jin: onde o jato passa e a largura dele ali
	var k := fim
	while k > 0 and (lin[k] == null or ponto(Vector2(0, lin[k][2])).y > P.y - 10.0):
		k -= 1
	if lin[k] == null:
		return
	var x := ponto(Vector2(lin[k][0], 0)).x
	var larg: float = minf(lin[k][1] * S, 125.0)
	if absf(P.x - x) < larg * 0.62 + 12.0:
		_fere(330.0, Vector2(signf(P.x - x + 0.01), 0.35) * 260.0)
	if _brasa.is_empty() or absf(_brasa[-1].x - x) > 32.0:
		_brasa.append({"x": x, "y": P.y + randf_range(-12, 12), "t": 0.0, "s": randf()})


func _fumaca(q: Vector2, r: float) -> void:
	if _fumo.size() < 70:
		_fumo.append({"x": q.x, "y": q.y, "vx": randf_range(-22, 30), "vy": randf_range(-105, -55), "t": 0.0, "d": randf_range(1.3, 2.3), "r": r, "g": randf() * TAU, "i": randi() % 4})


func _dura() -> float:
	if golpe in ["garra", "chuva", "sopro", "alto", "vento"]:
		return filme.total(golpe) / Filme.QPS
	return 3.4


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
		if _pausa <= 0.0 and (_id < 0.8 or _n >= ORDEM.size()):
			if _n >= ORDEM.size():
				_vai("chama")
				return
			golpe = ORDEM[_n]
			tg = 0.0
			_qa = -1
			_solta = 0.0
			_y = P.y
			_alvo = P
			_lado = 1.0 if _n % 4 < 2 else -1.0
			if golpe == "sopro":
				_tom(90, 240, 1.1, 0.07)
			elif golpe == "chuva":
				_tom(70, 320, 1.3, 0.08)
			elif golpe in ["vento", "alto", "rasante"]:
				_som_vento(0.06)
		return
	var ta := tg
	tg += _dtf
	_boca = Vector2.ZERO
	var i := _q(tg)
	match golpe:
		"sopro":
			_sopro_video(P, dt)
			if tg > _dura():
				_acaba()
		"chuva":                                      # cospe para o céu e o fogo cai em volta do Jin
			var o := ponto(Vector2(520, 62))
			if tg > 1.2 and tg < 2.6:
				_boca = o
				_tremor = maxf(_tremor, 0.12)
				for j in int(dt * 90.0 + randf()):
					var g := randfn(-PI / 2.0, 0.16)
					_faisca(o, g, randf_range(620, 900), 0.55, 1.0)
				if tg > _solta:
					_solta = tg + 0.4
					_som("roar", 0.5, 1.2)
			var pas := 0.21 if _n < 8 else 0.16
			if tg > 1.8 and tg < 4.4 and floorf(ta / pas) != floorf(tg / pas):
				var q := P + Vector2(randf_range(-300, 300), randf_range(-90, 110)) if int(tg / pas) % 3 != 0 else P
				q.x = clampf(q.x, beira().x - 520.0, beira().x + 480.0)
				q.y = clampf(q.y, beira().y + 30.0, beira().y + 330.0)
				_bola(q + Vector2(randf_range(-160, 160), -950.0), q, 1.25, 0.0)
			if tg > _dura():
				_acaba()
		"alto":                                       # sopra lá de cima, indo de um lado ao outro
			_sopro_video(P, dt)
			if _passou("alto", "agarra", i):
				_tranco()
			if tg > _dura():
				_acaba()
		"rasante":                                    # sai da tela e passa voando duas vezes, riscando a colina de fogo
			_rasante(P, ta, dt)
		"garra":
			if _passou("garra", "bate", i):
				var c := ponto(Vector2(318, 548))
				_anel.append({"c": c, "r": 20.0, "f": false})
				if _n >= 3:
					_anel.append({"c": c, "r": -150.0, "f": false})
				_tremor = 0.65
				_som("slam", 1.6, 0.75)
				_som("rumble", 1.1)
				_poeira(c, 30)
			if tg > _dura():
				_acaba()
		"vento":                                      # sai da colina, para no ar e sopra com as asas
			var a0 := filme.marca("vento", "ar0")
			if i > a0 and i < filme.marca("vento", "ar1") - 8:
				var f := (tg * Filme.QPS - a0 - 6.0) / 30.0          # as asas descem uma vez a cada 30 quadros
				var g := fposmod(f, 1.0)
				if g < 0.55:                              # cada batida para baixo empurra
					jd._forca = 4.6
					var k := sin(g / 0.55 * PI)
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
			if _passou("vento", "agarra", i):
				_tranco()
			if tg > _dura():
				_acaba()
	_qa = i


# o jato de fogo que varre o chão: queima quem estiver embaixo e deixa brasa
func _jato(P: Vector2, a: Vector2, dt: float, x: float) -> void:
	_sopra(_boca, a, dt)
	_tremor = maxf(_tremor, 0.10)
	if tg > fmod(_solta, 100.0):
		_solta = tg + 0.42 + (100.0 if _solta >= 90.0 else 0.0)
		if GameAudio.current:
			GameAudio.current.hit(0.8, 0.13, 260.0, 700.0, 0.6, "bandpass")
	if x > 0.25 and Vector2(P.x - a.x, (P.y - a.y) * 1.7).length() < 74.0:
		_fere(330.0, (P - a).normalized() * 260.0)
	if x > 0.18 and (_brasa.is_empty() or absf(_brasa[-1].x - a.x) > 34.0):
		_brasa.append({"x": a.x, "y": a.y + randf_range(-10, 10), "t": 0.0, "s": randf()})


const PASSA := [[3.75, 5.35], [6.05, 7.65]]
func _r0() -> float:                          # já está batendo asas no ar
	return filme.marca("sai", "ar0") / Filme.QPS + 0.1


func _r1() -> float:                          # saiu da tela
	return _r0() + 1.25


func _r2() -> float:                          # começa a voltar
	return PASSA[1][1] + 0.2


func _rasante(P: Vector2, ta: float, dt: float) -> void:
	var b := beira()
	ar = {}
	_pousa = 1.0
	if tg < _r1():                                # sobe, inclina e vai embora para o lado
		var x := maxf(0.0, (tg - _r0()) / 1.25)
		_mov = Vector2(1750.0 * _lado * x * x, -230.0 * x * x)
		_giro = 0.34 * _lado * smoothstep(0.0, 0.7, x)
		return
	_pousa = 0.0
	for i in 2:
		var q: Array = PASSA[i]
		if ta < q[0] - 0.55 and tg >= q[0] - 0.55:
			_y = P.y
		if tg >= q[0] and tg < q[1]:
			var d := -_lado if i == 0 else _lado          # para que lado ele vai
			var u: float = (tg - q[0]) / (q[1] - q[0])
			var c := Vector2(b.x + lerpf(-1350.0, 1350.0, u) * d, b.y - 215.0 - 60.0 * cos(u * TAU))
			ar = {"c": c, "e": 1.55, "f": tg * 1.25, "lado": d}
			_boca = c + Vector2(140.0 * d, 8.0) * 1.55
			var a := Vector2(_boca.x + 120.0 * d, _y)
			if absf(a.x - b.x) < 540.0:
				_alvo = a
				_jato(P, a, dt, 1.0)
			if ta < q[0]:
				_som_vento(0.24)
				_som("roar", 0.8, 1.05)
				_solta = 0.0
			return
	if tg > _r2():                                 # volta de frente, freia e pousa
		var x := tg - _r2()
		var u := clampf(x / 1.7, 0.0, 1.0)
		_pousa = 1.0
		_mov = Vector2(1650.0 * _lado, -190.0) * pow(1.0 - u, 2.2)
		_giro = -0.30 * _lado * (1.0 - smoothstep(0.15, 0.85, u))
		var i := _q(x + 1.0)
		var ag := filme.marca("volta", "agarra")
		if _qv < ag and i >= ag:
			_tranco()
		_qv = i
		if i >= filme.total("volta"):
			_acaba()


func _bola(de: Vector2, para: Vector2, d: float, h: float) -> void:
	_bolas.append({"a": de, "b": para, "t": 0.0, "d": d, "h": h, "g": randf() * TAU, "i": randi() % 4})


func _onde(b: Dictionary) -> Vector2:
	var u: float = b.t / b.d
	u = lerpf(u, u * u, 0.35)
	return b.a.lerp(b.b, u) - Vector2(0, sin(u * PI) * b.h)


func _faisca(o: Vector2, g: float, v: float, d: float, r: float) -> void:
	_fogo.append({"x": o.x, "y": o.y, "vx": cos(g) * v, "vy": sin(g) * v, "t": 0.0, "d": d * randf_range(0.8, 1.2), "e": d * 0.7, "r": r * randf_range(0.7, 1.1), "g": randf() * TAU, "i": randi() % 4, "v": randf_range(-4, 4)})


func _estoura(q: Vector2, P: Vector2) -> void:
	for j in 16:
		var g := randf() * TAU
		_fogo.append({"x": q.x, "y": q.y - 6.0, "vx": cos(g) * randf_range(120, 420), "vy": sin(g) * randf_range(60, 210) - 40.0, "t": 0.0, "d": randf_range(0.35, 0.7), "e": 0.0, "r": randf_range(0.7, 1.15), "g": g, "i": randi() % 4, "v": randf_range(-3, 3)})
	_poeira(q, 9)
	for j in 3:
		_fumaca(q + Vector2(randfn(0, 24), -10), 0.8)
	_tremor = maxf(_tremor, 0.24)
	_som("slam", 0.55, randf_range(1.15, 1.4))
	for j in 2:
		_brasa.append({"x": q.x + randf_range(-26, 26), "y": q.y + randf_range(-8, 8), "t": randf_range(0.2, 0.6), "s": randf()})
	if Vector2(P.x - q.x, (P.y - q.y) * 1.6).length() < 66.0:
		_fere(300.0, (P - q).normalized() * 240.0)


func _acaba() -> void:
	golpe = ""
	_boca = Vector2.ZERO
	_solto()
	_pousa = 1.0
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
	if not lutando() or _sobe < 0.9 or _pousa < 0.9 or _no_ar():
		return 0
	var P: Vector2 = it.player.global_position
	for x in [318.0, 610.0]:
		var c := ponto(Vector2(x, 540))
		if Vector2(P.x - c.x, (P.y - c.y) * 1.2).length() < rng + 70.0:
			_toma(c, 24.0)
			return 1
	return 0


func bola(b: Dictionary) -> bool:                # a bola de fogo que passa da beirada bate no peito
	if not lutando() or _sobe < 0.9 or _pousa < 0.9:
		return false
	var d := Vector2(b.x, b.y) - beira()
	if d.y > 6.0 or d.y < -260.0 or absf(d.x + 20.0) > 185.0:
		return false
	_toma(Vector2(b.x, b.y), float(b.get("z", 20.0)))
	return true


# ---------------------------------------------------------------- fogo, brasa, pedras e vento
var _de0 := Vector2.INF
var _pa0 := Vector2.INF
var _t0 := -9.0
func _sopra(de: Vector2, para: Vector2, dt: float) -> void:
	if t - _t0 > 0.2:                            # jato novo
		_de0 = de
		_pa0 = para
	_t0 = t
	var n := int(dt * 120.0 + randf())
	for i in n:
		var d := randf_range(0.42, 0.56)
		var z := randf()                              # a boca anda entre um quadro e outro
		var a := _pa0.lerp(para, z) + Vector2(randfn(0, 20), randfn(0, 9))
		var o := _de0.lerp(de, z) + Vector2(randfn(0, 5), randfn(0, 5))
		_fogo.append({"x": o.x, "y": o.y, "vx": (a.x - o.x) / d, "vy": (a.y - o.y) / d, "t": 0.0, "d": d * 1.30, "e": d, "r": randf_range(0.8, 1.2), "g": randf() * TAU, "i": randi() % 4, "v": randf_range(-3, 3)})
		var f: Dictionary = _fogo[-1]                 # nasceu em algum instante deste quadro: o jato sai contínuo
		var a0 := (z - 1.0) * dt             # o passo deste quadro ainda vem em _particulas
		f.t = a0
		f.x += f.vx * a0
		f.y += f.vy * a0
	_de0 = de
	_pa0 = para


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
	for f in _fumo:
		f.t += dt
		f.x += (f.vx + 14.0 * sin(t * 1.3 + f.g)) * dt
		f.y += f.vy * dt
		f.vy *= 1.0 - 0.35 * dt
	_fumo = _fumo.filter(func(f): return f.t < f.d)
	var P: Vector2 = it.player.global_position
	for b in _brasa:
		b.t += dt
		if randf() < dt * 0.9:
			_fumaca(Vector2(b.x, b.y - 14.0), 0.5)
		if lutando() and b.t > 0.25 and b.t < 1.5 and Vector2(P.x - b.x, (P.y - b.y) * 1.8).length() < 26.0:
			_fere(210.0, Vector2.ZERO)
	_brasa = _brasa.filter(func(b): return b.t < 2.1)
	for b in _bolas:
		b.t += dt
		if b.t >= b.d:
			if lutando():
				_estoura(b.b, P)
		elif randf() < dt * 55.0:                # rastro
			var o := _onde(b)
			_faisca(o, randf() * TAU, 26.0, 0.32, 0.55)
	_bolas = _bolas.filter(func(b): return b.t < b.d)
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


func _corpo(no: Node2D, src: Rect2, tudo := false, forca := 1.0) -> void:
	if filme == null or filme.tex == null or _sobe <= 0.0 or _pousa <= 0.0:
		return
	var o := _canto()
	var m := Color.WHITE.lerp(Color(1.9, 1.5, 1.0), _clarao * 0.8)
	if _gv >= 0.0:                               # saindo do fogo (ou entrando) ele está em brasa
		var v := _gv * Filme.QPS
		m = Color.WHITE.lerp(Color(2.3, 1.35, 0.75), 1.0 - smoothstep(60.0, 88.0, v) if estado == "chega" else smoothstep(34.0, 58.0, v))
	if _mov != Vector2.ZERO or _esc != 1.0 or _giro != 0.0:
		var c := o + filme.ret.get_center() * S
		no.draw_set_transform_matrix(Transform2D(_giro, Vector2(_esc, _esc), 0.0, c + _mov) * Transform2D(0.0, -c))
	for q in [[filme.velha, filme.velha_r, filme.velha_img], [filme.tex, filme.ret, filme.img]]:
		if q[0] == null or (q[0] == filme.velha and filme.troca <= 0.0):
			continue
		var r: Rect2 = q[1] if tudo else src.intersection(q[1])
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		m.a = (1.0 - filme.troca if q[0] == filme.tex and filme.troca > 0.0 else 1.0) * _pousa * forca
		no.draw_texture_rect_region(q[0], Rect2(o + r.position * S, r.size * S), _pedaco(q[2], q[1], r), m)
	no.draw_set_transform_matrix(Transform2D.IDENTITY)


# de um pedaço da cena para o pedaço da imagem (a folha pode trazer o fogo embaixo)
func _pedaco(k: int, todo: Rect2, r: Rect2) -> Rect2:
	var e := Vector2(filme.info.img[k][2], filme.info.img[k][3]) / todo.size
	return Rect2((r.position - todo.position) * e, r.size * e)


# o redemoinho: a folha traz as chamas de trás em cima e as da frente embaixo; o dragão fica no meio
func _desenha_redemoinho(no: Node2D, frente: bool) -> void:
	if vort == null or vort.tex == null or _gv < 0.0 or _gv * Filme.QPS >= vort.total("vortice"):
		return
	var g: Array = vort.info.img[vort.img]
	var r := Rect2(ponto(vort.ret.position), vort.ret.size * S)
	if frente:
		var v := _gv * Filme.QPS
		var k := smoothstep(0.0, 30.0, v) * (1.0 - smoothstep(72.0, 98.0, v))
		var c := ponto(Vector2(472, 540))
		var w := 380.0 + 24.0 * sin(t * 19.0)
		no.draw_texture_rect(_t_luz, Rect2(c.x - w, c.y - w * 0.32, w * 2.0, w * 0.64), false, Color(1.0, 0.42, 0.10, 0.50 * k))
		var h := 560.0 + 20.0 * sin(t * 13.0)
		no.draw_texture_rect(_t_luz, Rect2(c.x - h, c.y - 300.0 - h, h * 2.0, h * 2.0), false, Color(1.0, 0.34, 0.06, 0.20 * k))
	no.draw_texture_rect_region(vort.tex, r, Rect2(0, float(g[3]) + 4.0 if frente else 0.0, g[2], g[3]))


func _desenha_tras() -> void:
	_desenha_redemoinho(_tras, false)
	_corpo(_tras, Rect2(), true)


func _no_ar() -> bool:                          # voando: o corpo passa por trás da colina e as patas não ficam na frente
	if filme == null or filme.cena == "":
		return false
	var a: Array = filme.info.filmes[filme.cena].ar
	return filme.indice() >= int(a[0]) and filme.indice() < int(a[1])


func _desenha_frente() -> void:                  # só as patas, por cima da beirada
	if _sobe < 0.75 or _no_ar():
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


func _desenha_longe() -> void:
	_voo(_longe, Color.WHITE)


# de noite o mesmo voo aparece de leve por cima da escuridão
func _desenha_brilho() -> void:
	var n := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting and it.solar else 0.0
	if n > 0.05 and _giro != 0.0:                 # inclinado, a luz da noite (que não gira) vira esta cópia
		_corpo(_brilho, Rect2(), true, 0.34 * n * smoothstep(0.0, 0.07, absf(_giro)))
	if n > 0.05 and estado != "":
		_voo(_brilho, Color(1, 1, 1, 0.34 * n))


func _voo(no: Node2D, cor: Color) -> void:
	if _t_lado == null:
		return
	if not ar.is_empty():
		_quadro_voo(no, _t_lado, _asa(ar.f), ar.c, ar.e, cor, float(ar.lado) > 0.0)
		return


func _desenha_chao() -> void:
	if _no_ar() and _pousa > 0.0 and filme.tex:   # a sombra dele cobre a colina
		var u := smoothstep(480.0, 1100.0, filme.ret.size.x * _esc) * 0.5 * _pousa * (1.0 - clampf(_mov.length() / 900.0, 0.0, 1.0))
		var c := beira() + Vector2(0, 90)
		_chao.draw_set_transform(c, 0, Vector2(1, 0.42))
		for r in 5:
			_chao.draw_circle(Vector2.ZERO, 420.0 - r * 50.0, Color(0.02, 0.03, 0.08, 0.10 * sin(u * PI)))
		_chao.draw_set_transform_matrix(Transform2D.IDENTITY)
	var av := 0.0                                 # onde o fogo vai varrer
	if golpe == "sopro":
		av = smoothstep(0.1, 0.6, tg) * (1.0 - smoothstep(1.7, 2.1, tg))
	elif golpe == "alto":
		av = smoothstep(-0.1, 0.4, tg - filme.marca("alto", "ar0") / Filme.QPS) * (1.0 - smoothstep(2.0, 2.4, tg - filme.marca("alto", "ar0") / Filme.QPS))
	elif golpe == "rasante":
		for q in PASSA:
			av = maxf(av, smoothstep(q[0] - 0.5, q[0] - 0.2, tg) * (1.0 - smoothstep(q[0] + 0.5, q[0] + 0.9, tg)))
	if av > 0.01:
		var yy := it.player.global_position.y if golpe in ["alto", "sopro"] else _y
		_chao.draw_texture_rect(_t_luz, Rect2(beira().x - 500, yy - 34, 960, 68), false, Color(1.0, 0.34, 0.08, 0.62 * av * (0.75 + 0.25 * sin(tg * 16.0))))
	for b in _brasa:
		var a := smoothstep(0.0, 0.2, b.t) * (1.0 - smoothstep(1.2, 2.1, b.t))
		_chao.draw_texture_rect(_t_luz, Rect2(b.x - 40, b.y - 17, 80, 34), false, Color(0.06, 0.03, 0.02, 0.55 * a))
		_chao.draw_texture_rect(_t_luz, Rect2(b.x - 34, b.y - 13, 68, 26), false, Color(1.0, 0.38, 0.08, 0.7 * a))


func _desenha_onda() -> void:
	for b in _bolas:                              # o círculo no chão fecha até a hora do estouro
		var u: float = b.t / b.d
		var a := smoothstep(0.0, 0.2, u)
		_onda.draw_set_transform(b.b, 0, Vector2(1, 0.58))
		_onda.draw_circle(Vector2.ZERO, 58.0, Color(1.0, 0.28, 0.05, 0.20 * a + 0.16 * a * u))
		_onda.draw_arc(Vector2.ZERO, 58.0, 0.0, TAU, 40, Color(1.0, 0.50, 0.14, 0.75 * a), 4.0, true)
		_onda.draw_arc(Vector2.ZERO, lerpf(104.0, 58.0, u), 0.0, TAU, 40, Color(1.0, 0.84, 0.46, 0.55 * a), 2.6, true)
		_onda.draw_set_transform_matrix(Transform2D.IDENTITY)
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


# o fogo do vídeo, com luz própria, e o clarão dele no chão e na boca
func _desenha_sopro() -> void:
	if filme == null or filme.tex == null or _pousa <= 0.0 or not filme.info.fogo.has(str(filme.img)):
		return
	var f: Array = filme.info.fogo[str(filme.img)]
	var g: Array = filme.info.img[filme.img]
	if _boca != Vector2.ZERO:
		for k in 4:                                 # aura de calor ao longo do jato, tremulando
			var q := _boca.lerp(_alvo, 0.10 + 0.30 * k)
			var z := (95.0 + 62.0 * k) * (1.0 + 0.07 * sin(t * 17.0 + k * 1.9))
			_ar.draw_texture_rect(_t_luz, Rect2(q.x - z, q.y - z, z * 2, z * 2), false, Color(1.0, 0.36, 0.06, 0.20))
		var w := 250.0 + 16.0 * sin(t * 13.0)
		_ar.draw_texture_rect(_t_luz, Rect2(_alvo.x - w, _alvo.y - w * 0.36, w * 2, w * 0.62), false, Color(1.0, 0.44, 0.10, 0.42))
	_ar.draw_texture_rect_region(filme.tex, Rect2(ponto(Vector2(f[0], f[1])), Vector2(f[2], f[3]) * S), Rect2(0, float(g[3]) + 4.0, g[4], g[5]))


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
	for f in _fumo:
		var u: float = f.t / f.d
		var z: float = lerpf(26.0, 92.0, sqrt(u)) * f.r
		var a: float = smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.35, 1.0, u))
		var c := Color(0.62, 0.30, 0.14).lerp(Color(0.20, 0.17, 0.18), smoothstep(0.0, 0.35, u)) * sb      # nasce acesa pelo fogo e escurece
		_ar.draw_set_transform(Vector2(f.x, f.y), f.g + f.t * 0.35)
		_ar.draw_texture_rect(_t_luz, Rect2(-z, -z, z * 2, z * 2), false, Color(c, 0.34 * a))
		_ar.draw_texture_rect_region(_t_chama, Rect2(-z * 0.8, -z * 0.8, z * 1.6, z * 1.6), Rect2(int(f.i) * 128, 0, 128, 128), Color(c, 0.30 * a))
	_ar.draw_set_transform_matrix(Transform2D.IDENTITY)
	_desenha_sopro()
	_desenha_redemoinho(_ar, true)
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
	for b in _bolas:
		var o := _onde(b)
		var r := 34.0 * smoothstep(0.0, 0.15, float(b.t) / float(b.d))
		_ar.draw_texture_rect(_t_luz, Rect2(o.x - r * 2.4, o.y - r * 2.4, r * 4.8, r * 4.8), false, Color(1.0, 0.46, 0.10, 0.75))
		for j in 3:
			_ar.draw_set_transform(o, b.g + t * (5.0 - 3.5 * j) + j)
			var z := r * (1.15 - 0.28 * j)
			_ar.draw_texture_rect_region(_t_chama, Rect2(-z, -z, z * 2, z * 2), Rect2(((int(b.i) + j) % 4) * 128, 0, 128, 128), _cor_fogo(0.5 - 0.22 * j))
		_ar.draw_set_transform_matrix(Transform2D.IDENTITY)
	if _boca != Vector2.ZERO:                     # o clarão na boca
		var z := 46.0 + 7.0 * sin(t * 31.0)
		_ar.draw_texture_rect(_t_luz, Rect2(_boca.x - z, _boca.y - z, z * 2, z * 2), false, Color(1.0, 0.62, 0.20, 0.8))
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
const COLINA := [[-600, 700], [-14, 700], [-4, 609], [26, 589], [77, 566], [117, 556], [198, 543], [236, 526], [686, 526], [745, 541], [806, 560], [887, 592], [927, 612], [968, 652], [1008, 692], [1049, 724], [1700, 760]]      # a silhueta dela no quadro do jogo
func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	if estado == "" or filme == null:
		return
	if vort and vort.tex and _gv >= 0.0 and _gv * Filme.QPS < vort.total("vortice"):      # o fogo de trás também tem luz própria
		var g: Array = vort.info.img[vort.img]
		var q := vort.ret
		var h := minf(526.0 - q.position.y, q.size.y)
		nl.add_region(vort.tex, Rect2(0, 0, g[2], float(g[3]) * h / q.size.y), Rect2(ponto(q.position), Vector2(q.size.x, h) * S), night, true)
		var k := smoothstep(0.0, 30.0, _gv * Filme.QPS) * (1.0 - smoothstep(72.0, 98.0, _gv * Filme.QPS))
		var c := ponto(Vector2(472, 470))
		nl.add_light(_t_quente, Rect2(c.x - 620, c.y - 420, 1240, 840), 0.62 * night * k)
	if filme.tex and _sobe > 0.0 and _pousa > 0.0 and absf(_giro) < 0.07:
		var forca := (0.34 * _pousa + (0.14 if golpe == "sopro" else 0.0)) * (1.0 - smoothstep(0.0, 0.07, absf(_giro)))
		var o := _canto()
		var fim := (beira().y + 1.0 - o.y) / S          # atrás da beirada só aparece até aqui
		var cc := o + filme.ret.get_center() * S
		var tr := filme.troca if filme.velha else 0.0      # na troca de pose as duas têm luz: sem isso a que está saindo vira uma sombra preta
		for z in [[filme.velha, filme.velha_r, tr, filme.velha_img], [filme.tex, filme.ret, 1.0 - tr, filme.img]]:
			if z[0] == null or z[2] <= 0.0:
				continue
			var L: Array = [Rect2(-600, -600, 2300, 600.0 + fim)]
			for k in COLINA.size() - 1:                # dos lados a colina desce: a ponta da asa abaixo da beirada também recebe luz
				var y := minf(COLINA[k][1], COLINA[k + 1][1])
				if y > fim + 1.0:
					L.append(Rect2(COLINA[k][0], fim, COLINA[k + 1][0] - COLINA[k][0], y - fim))
			if not _no_ar():
				L.append_array([Rect2(236, fim, 166, 576.0 - fim), Rect2(533, fim, 153, 576.0 - fim)])
			for q in L:
				var r: Rect2 = q.intersection(z[1])      # as patas, por cima da beirada, também recebem a luz
				if r.size.x > 0.0 and r.size.y > 0.0:
					nl.add_region(z[0], _pedaco(z[3], z[1], r), Rect2(cc + _mov + (o + r.position * S - cc) * _esc, r.size * S * _esc), forca * night * z[2], true)
	for a in _anel:
		if a.r > 0.0 and a.r < 700.0:
			for j in 5:
				var q: Vector2 = a.c + Vector2(cos(PI * (0.1 + 0.2 * j)), sin(PI * (0.1 + 0.2 * j)) * 0.62) * a.r
				nl.add_light(_t_quente, Rect2(q.x - 80, q.y - 60, 160, 120), 0.40 * night)
	for b in _bolas:
		var q := _onde(b)
		nl.add_light(_t_quente, Rect2(q.x - 120, q.y - 120, 240, 240), 0.6 * night)
	if _boca != Vector2.ZERO:
		var m := _boca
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
