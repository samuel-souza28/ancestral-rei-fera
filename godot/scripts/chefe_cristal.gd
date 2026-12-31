class_name ChefeCristal
extends Node
# O chefe da Caverna dos Cristais: corpo de slime, garras e pernas de caranguejo. À noite a água do poço treme e ele sai.
# É um boneco articulado (peças de tools/arte_chefe_cristal.py); os movimentos seguem os caranguejos do jogo: parado o corpo
# sobe e desce e as garras abrem e fecham; no golpe elas levantam abertas e fecham na frente; ao cair as pernas batem no ar.
# Golpes: pinça, martelo (fileiras de espinhos), leque do núcleo e salto. A cada quarto de vida ele se fecha na casca de cristal
# e, quando abre, o núcleo fica exposto. Com pouca vida fica furioso e o salto solta slimes ciano.
const NOME := "Cristalizador de Gel"
const SAVE := "user://chefe_cristal.json"
const VOLTA := 1800.0           # segundos reais até ele voltar depois de vencido
const E := 0.48                 # px da peça -> mundo
const ACORDA_R := 620.0
const CHEGA := Vector2(1700, 1120)     # onde cai ao sair do poço (arte da caverna)
const DURA := {"pinca": 1.35, "martelo": 1.55, "leque": 1.25, "salto": 1.75, "casca": 3.3, "aberto": 3.8}
const PONTA := Vector2(-75, 118)       # do pulso até a boca da garra
const PONTA_F := Vector2(108, 166)     # do ombro até a boca da garra da frente

var gelo: Gelo
var mon: Monsters
var m = null
var luta := false
var t := 0.0
var _treme := -1.0
var _venceu := 0.0
var _peca: Dictionary
var _raiz: Node2D
var _corta: Control
var _corpo: Node2D
var _gel: Sprite2D
var _nuc: Sprite2D
var _nuc2: Sprite2D
var _aura: Sprite2D
var _somb: Sprite2D
var _lado: Array = []           # {eixo, ombro, braco, palma, dedo, pinca, olho}
var _pernas: Array = []
var _p: Dictionary = {}         # pose atual (suavizada)
var _passo := 0.0
var _barra: Control
var _mostra := 1.0
var _cam := 0.0
var _cam_q := Vector2.ZERO
var _fonte: Font
var _gota: Texture2D


func _ready() -> void:
	mon = gelo.mon
	_peca = JSON.parse_string(FileAccess.get_file_as_string("res://data/chefe_cristal.json"))
	if FileAccess.file_exists(SAVE):
		var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if j is Dictionary:
			_venceu = float(j.get("t", 0.0))
	_fonte = load("res://assets/menu/gaia.woff2")
	var l := CanvasLayer.new()
	l.layer = 10
	add_child(l)
	_barra = Control.new()
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.set_anchors_preset(Control.PRESET_FULL_RECT)
	_barra.draw.connect(_desenha_barra)
	_barra.visible = false
	l.add_child(_barra)


func _au() -> GameAudio:
	return GameAudio.current


func _P() -> Vector2:
	return mon.player.global_position


func _poco() -> Vector2:
	return Interior.mundo("caverna", Catarata.POCO[0]) + Vector2(0, 26)


func some() -> void:
	m = null
	luta = false
	_treme = -1.0
	_barra.visible = false
	if _cam > 0.0 and gelo.sala != "caverna":
		_cam = 0.0
		mon.player.cam_extra = Vector2.ZERO


func furia() -> bool:
	return m != null and m.hp < m.hpMax * 0.35


# ---------- a cada quadro na caverna ----------
func quadro(dt: float, live: bool) -> void:
	t += dt
	if m == null:
		var pode: bool = gelo.sala == "caverna" and live and not gelo.pausa and gelo.bravo() > 1.0 and Time.get_unix_time_from_system() - _venceu > VOLTA
		if _treme < 0.0:
			if pode and _P().distance_to(_poco()) < ACORDA_R:
				_treme = 0.0
				_prepara()
				mon.main.hud_node.toast("A água do poço está tremendo...", true)
				for o in mon.list:                     # as slimes abrem espaço para ele
					if Monsters.MON_T[o.t].has("gelo"):
						o.recua = true
		else:
			var antes := _treme
			_treme += dt
			mon.player.shake = maxf(mon.player.shake, 0.05 + 0.05 * _treme)
			if fmod(antes, 0.22) > fmod(_treme, 0.22):
				gelo.mon.main.torre.interior.catarata.anel(Catarata.POCO[0] + Vector2(randf_range(-150, 150), randf_range(-50, 60)), 0.6 + 0.3 * _treme)
				if _au():
					_au().tone(randf_range(62, 84), 48, 0.3, 0.05, "sine")
					_au().hit(0.2, 0.05, randf_range(500, 900), 240, 1.0)
			if _treme > 2.2:
				_nasce()
	var olha: float = 1.0 if _treme > 0.5 or (m != null and m.st == "nasce") else 0.0
	if olha > 0.0 or _cam > 0.0:                     # a câmera vai até o poço enquanto ele chega
		_cam = move_toward(_cam, olha, dt / 0.9)
		if olha > 0.0:
			_cam_q = (_poco() + Vector2(0, -70) - _P()).limit_length(420.0) * 0.8
		mon.player.cam_extra = _cam_q * smoothstep(0.0, 1.0, _cam)
	if luta:
		_barra.visible = mon.main.hud_node.visible
		_barra.queue_redraw()


# carrega tudo enquanto a água treme, para não travar no meio da luta
var _guarda: Array = []
func _prepara() -> void:
	if _guarda.is_empty():
		for n in _peca:
			_guarda.append(_tex(n))
		_guarda.append(load("res://scripts/chefe_gel.gdshader"))
		_solta_no(_disco(_poco()))


func _nasce() -> void:
	_treme = -1.0
	var q := _poco()
	m = mon.spawn("chefecristal", q.x, q.y)
	if m.is_empty():
		m = null
		return
	m.born = 1.0
	m.st = "nasce"
	m.at = 0.0
	m.cd = 1.0
	m.fez = 0
	m.vel = 0.0
	m.alvo = q
	m.frente = false
	m.casca = 0
	m.lados = 0
	m.ult = ""
	_mostra = 1.0
	luta = true
	_monta()
	_respinga(q, 46, 1.0)
	mon.main.torre.interior.catarata.anel(Catarata.POCO[0], 1.6)
	if _au():
		_au().hit(0.7, 0.20, 900, 200, 0.8)
		_au().tone(90, 46, 0.9, 0.10, "sine")


# ---------- o boneco ----------
func _tex(n: String) -> Texture2D:
	return load("res://assets/boss/cristal/%s.png" % n)


func _spr(n: String, pai: Node, pos := Vector2.ZERO) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(n)
	s.centered = false
	s.offset = -Vector2(_peca[n].p[0], _peca[n].p[1])
	s.position = pos
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pai.add_child(s)
	return s


func _em(n: String) -> Vector2:
	return Vector2(_peca[n].em[0], _peca[n].em[1])


func _monta() -> void:
	for k in ["spr", "halo", "shadow", "bar", "aura0", "aura1"]:
		if m.has(k):
			m[k].visible = false
	_lado.clear()
	_pernas.clear()
	_p = {}
	_somb = Sprite2D.new()
	_somb.texture = NightLights._radial(64, [[0.0, Color(0.01, 0.02, 0.09, 0.62)], [0.6, Color(0.01, 0.02, 0.09, 0.42)], [1.0, Color(0.01, 0.02, 0.09, 0)]])
	m.node.add_child(_somb)
	_aura = Sprite2D.new()
	_aura.texture = gelo._textura_luz()
	Torre._soma(_aura)
	m.node.add_child(_aura)
	_corta = Control.new()                          # corta o que está debaixo da água enquanto ele sobe
	_corta.position = Vector2(-300, -420)
	_corta.size = Vector2(600, 430)
	_corta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.node.add_child(_corta)
	_raiz = Node2D.new()
	_raiz.position = Vector2(300, 420)
	_raiz.scale = Vector2(E, E)
	_corta.add_child(_raiz)
	for k in 3:                                      # de trás para a frente
		for s in [1.0, -1.0]:
			var n := "perna1" if k == 2 else "perna2"
			var e := Node2D.new()
			e.scale.x = s
			_raiz.add_child(e)
			var q := _em(n + "_coxa") + (Vector2(26, -30) if k == 0 else Vector2.ZERO)
			var c := _spr(n + "_coxa", e, q)
			var b := _spr(n + "_baixo", c, _em(n + "_baixo") - _em(n + "_coxa"))
			b.show_behind_parent = false
			if k == 0:
				c.modulate = Color(0.52, 0.55, 0.78)
				c.scale = Vector2(0.9, 0.9)
			_pernas.append({"c": c, "b": b, "q": q, "f": fposmod(k * 0.5 + (0.0 if s > 0.0 else 0.5), 1.0), "s": s, "k": k})
	_corpo = Node2D.new()
	_raiz.add_child(_corpo)
	_gel = _spr("corpo", _corpo)
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/chefe_gel.gdshader")
	_gel.material = mt
	_nuc2 = Sprite2D.new()
	_nuc2.texture = gelo._textura_luz()
	_nuc2.position = _em("nucleo") - _em("corpo")
	Torre._soma(_nuc2)
	_corpo.add_child(_nuc2)
	_nuc = _spr("nucleo", _corpo, _em("nucleo") - _em("corpo"))
	Torre._soma(_nuc)
	for s in [1.0, -1.0]:
		var e := Node2D.new()
		e.scale.x = s
		_corpo.add_child(e)
		var o := _spr("olho", e, _em("olho") - _em("corpo"))
		var om := _em("braco") - _em("corpo")
		var pa := _spr("palma", e)
		var br := _spr("braco", e, om)
		e.move_child(br, pa.get_index())
		var de := _spr("dedo", pa, _em("dedo") - _em("palma"))
		var pi := _spr("pinca", e, om)
		pi.visible = false
		_lado.append({"e": e, "s": s, "o": om, "braco": br, "palma": pa, "dedo": de, "pinca": pi, "olho": o})
	_posa(1.0, 1.0)


# leva uma variável da pose até o alvo; k: rapidez (1/s)
func _vai(n: String, alvo, dt: float, k: float):
	if not _p.has(n):
		_p[n] = alvo
	else:
		_p[n] = lerp(_p[n], alvo, 1.0 - exp(-k * dt))
	return _p[n]


# alvo do golpe em coordenadas da garra (lado esquerdo; o direito é espelhado)
func _local(w: Vector2, l: Dictionary) -> Vector2:
	var q := (w - Vector2(m.x, m.y - float(m.z))) / E - _corpo.position
	q /= _corpo.scale
	return Vector2(q.x * float(l.s), q.y)


func _posa(dt: float, seco := 0.0) -> void:
	var st: String = m.st
	var a: float = m.at
	var k := 14.0 if seco == 0.0 else 1e4
	var fu := furia()
	var resp := sin(t * (4.4 if fu else 3.0))
	var alto := 5.0 * resp
	var sy := 1.0 + 0.026 * resp
	var gira := 0.0
	var olho := 1.0
	var olho_g := 0.07 * sin(t * 1.7)
	var agacha := 0.0
	var ar := 0.0
	var brilho := 0.55 + 0.20 * sin(t * 2.4)
	var garra := []                                 # por lado: [pulso relativo ao de repouso, giro, abertura, 0..1 na frente, giro da frente, tamanho da frente]
	for i in 2:
		var s := sin(t * 1.9 + i * 1.3)
		garra.append([Vector2(4.0 * s, 9.0 * resp + 5.0 * cos(t * 1.5 + i)), 0.07 * s, -0.16 - 0.20 * maxf(0.0, sin(t * 2.3 + i * 2.1)), 0.0, 0.0, 1.0])
	var anda: float = clampf(float(m.get("vel", 0.0)) / 50.0, 0.0, 1.0)
	if anda > 0.0:
		alto += 9.0 * absf(sin(_passo * TAU)) * anda
		gira += 0.035 * sin(_passo * TAU) * anda
		sy += 0.03 * sin(_passo * TAU * 2.0) * anda
		for i in 2:
			var v := sin(_passo * TAU + i * PI)
			garra[i][0] += Vector2(16.0 * v, -14.0 * maxf(0.0, v)) * anda
			garra[i][1] += 0.16 * v * anda
	match st:
		"nasce":
			var u := smoothstep(0.0, 1.5, a)
			alto -= 330.0 * (1.0 - u)
			olho = smoothstep(0.7, 1.4, a)
			var g := smoothstep(1.5, 1.8, a) * (1.0 - smoothstep(2.5, 2.8, a))
			sy += 0.15 * g + 0.02 * g * sin(t * 40.0)
			agacha = 1.0 - u
			for i in 2:
				garra[i][0] += Vector2(-46, -150) * g
				garra[i][1] += (1.2 + 0.1 * sin(t * 26.0 + i)) * g
				garra[i][2] = lerpf(garra[i][2], -0.62 + 0.4 * maxf(0.0, sin(t * 18.0)), g)
			brilho = 0.6 + 1.2 * g
		"pinca":
			var i: int = m.lados
			var l: Dictionary = _lado[i]
			var sobe := smoothstep(0.0, 0.40, a) * (1.0 - smoothstep(0.60, 0.72, a))
			var bate := smoothstep(0.62, 0.74, a) * (1.0 - smoothstep(1.02, 1.32, a))
			gira += (-0.07 * sobe + 0.10 * bate) * -float(l.s)
			sy += 0.05 * sobe - 0.05 * bate
			garra[i][0] = garra[i][0].lerp(Vector2(-70, -120), sobe)
			garra[i][1] = lerpf(garra[i][1], 1.0, sobe)
			garra[i][2] = -0.75 if a < 0.74 else 0.20
			garra[1 - i][0] += Vector2(12, 12) * bate
			if bate > 0.0:
				var q := _local(m.alvo, l)
				var d: Vector2 = q - l.o
				if m.frente:
					garra[i][3] = 1.0 if a > 0.66 and a < 1.16 else 0.0
					garra[i][4] = clampf(wrapf(d.angle() - PONTA_F.angle(), -PI, PI), -0.75, 0.75) * minf(1.0, bate * 1.2)
					garra[i][5] = lerpf(0.80, clampf(d.length() / PONTA_F.length(), 0.85, 1.35), bate)
				var g: float = wrapf(d.angle() - PONTA.angle(), -PI, PI)
				var w: Vector2 = q - PONTA.rotated(g)
				w = l.o + (w - l.o).limit_length(230.0) - (_em("palma") - _em("corpo"))
				garra[i][0] = garra[i][0].lerp(w, bate)
				garra[i][1] = lerpf(garra[i][1], g, bate)
				k = 34.0
		"martelo":
			var sobe := smoothstep(0.0, 0.55, a) * (1.0 - smoothstep(0.72, 0.82, a))
			var bate := smoothstep(0.74, 0.84, a) * (1.0 - smoothstep(1.15, 1.5, a))
			sy += 0.13 * sobe - 0.19 * bate
			alto += 20.0 * sobe
			agacha = 0.5 * bate
			brilho += 0.8 * sobe
			for i in 2:
				garra[i][0] = garra[i][0].lerp(Vector2(20, -190 + 5.0 * sin(t * 40.0 + i)), sobe).lerp(Vector2(34, 96), bate)
				garra[i][1] = lerpf(lerpf(garra[i][1], 1.7, sobe), -0.25, bate)
				garra[i][2] = lerpf(garra[i][2], 0.18, maxf(sobe, bate))
			k = 30.0 if a > 0.70 else 16.0
		"leque":
			var u := smoothstep(0.0, 0.55, a) * (1.0 - smoothstep(0.60, 0.75, a))
			sy += -0.10 * u + 0.12 * smoothstep(0.58, 0.68, a) * (1.0 - smoothstep(0.7, 1.1, a))
			brilho += 1.8 * u
			for i in 2:
				garra[i][0] += Vector2(-34, -44) * u
				garra[i][1] += 0.5 * u
		"casca":
			var u := smoothstep(0.0, 0.40, a) * (1.0 - smoothstep(DURA.casca - 0.25, DURA.casca, a))
			sy -= 0.15 * u
			olho = 1.0 - 0.75 * u
			agacha = 0.8 * u
			brilho = lerpf(brilho, 0.15, u)
			for i in 2:
				garra[i][0] = garra[i][0].lerp(Vector2(120, 10), u)
				garra[i][3] = 1.0 if u > 0.55 else 0.0
				garra[i][4] = -0.34 + 0.02 * sin(t * 9.0 + i)
				garra[i][5] = 0.98
		"aberto":
			var u := smoothstep(0.0, 0.35, a) * (1.0 - smoothstep(DURA.aberto - 0.5, DURA.aberto, a))
			sy += (-0.10 + 0.03 * sin(t * 6.0)) * u
			gira += 0.05 * sin(t * 2.6) * u
			olho_g += 0.35 * sin(t * 5.0) * u
			olho = 1.0 - 0.18 * u
			brilho = lerpf(brilho, 1.9 + 0.5 * sin(t * 9.0), u)
			agacha = 0.6 * u
			for i in 2:
				garra[i][0] = garra[i][0].lerp(Vector2(-26, 78 + 4.0 * sin(t * 3.0 + i)), u)
				garra[i][1] = lerpf(garra[i][1], 0.45, u)
				garra[i][2] = lerpf(garra[i][2], -0.5, u)
		"salto":
			var cai := smoothstep(1.13, 1.20, a) * (1.0 - smoothstep(1.35, 1.7, a))
			var junta := smoothstep(0.0, 0.42, a) * (1.0 - smoothstep(0.46, 0.56, a))
			ar = smoothstep(0.46, 0.58, a) * (1.0 - smoothstep(1.08, 1.16, a))
			sy += -0.27 * junta + 0.17 * ar - 0.33 * cai
			agacha = maxf(junta, cai)
			k = 26.0
			for i in 2:
				garra[i][0] += Vector2(-24, 40) * junta + Vector2(-40, -120) * ar + Vector2(-46, 60) * cai
				garra[i][1] += 0.9 * ar + 0.3 * cai
				garra[i][2] = lerpf(garra[i][2], -0.6, ar)
		"dead":
			a = m.deadT
			var u := smoothstep(0.0, 0.18, a) * (1.0 - smoothstep(0.25, 0.45, a))
			var c := smoothstep(0.30, 0.85, a)
			var d := smoothstep(1.3, 2.6, a)
			sy += 0.18 * u - 0.42 * c - 0.42 * d + 0.05 * sin(a * 16.0) * c * exp(-a * 1.6)
			gira += 0.05 * sin(a * 9.0) * exp(-a * 1.5)
			olho = 1.0 - 0.7 * c
			brilho = 2.4 * u + 2.6 * smoothstep(0.7, 1.15, a) * (1.0 - smoothstep(1.2, 1.5, a))
			k = 22.0
			for i in 2:
				garra[i][0] = garra[i][0].lerp(Vector2(-40, -110), u).lerp(Vector2(-56, 150), c)
				garra[i][1] = lerpf(garra[i][1], 1.25, maxf(u, c))
				garra[i][2] = lerpf(garra[i][2], 0.1, c)
	if m.hurtT > 0.0:
		gira += 0.03 * sin(t * 60.0)
	# corpo
	var y: float = _vai("alto", alto, dt, k)
	var h: float = maxf(0.08, _vai("sy", sy, dt, k * 1.2))
	_corpo.position = _em("corpo") + Vector2(0, -y + 14.0 * float(_vai("ag", agacha, dt, k)))
	_corpo.scale = Vector2(1.0 / sqrt(h) if h > 0.5 else 1.0 + 0.95 * (1.0 - h) * 0.9, h)
	_corpo.rotation = _vai("gira", gira, dt, k)
	_gel.material.set_shader_parameter("t", t)
	_gel.material.set_shader_parameter("forca", 1.0 + 1.6 * (anda + ar) + (1.5 if st == "dead" else 0.0))
	brilho = _vai("brilho", brilho, dt, 12.0)
	_p.luz = brilho
	_nuc.modulate = Color(1, 1, 1, minf(1.0, brilho * 0.62))
	_nuc2.modulate = Color(1, 1, 1, minf(1.0, brilho * 0.5))
	_nuc2.scale = Vector2(3.1, 3.7) * (0.8 + 0.35 * brilho)
	# garras e olhos
	var ps := _em("palma") - _em("corpo")
	for i in 2:
		var l: Dictionary = _lado[i]
		var g: Array = garra[i]
		var w: Vector2 = ps + _vai("w%d" % i, g[0], dt, k)
		var o: Vector2 = l.o
		var v0 := ps - o
		var v := w - o
		var e := maxf(0.35, v.length() / v0.length())
		var b := Transform2D(v.angle(), Vector2.ZERO) * Transform2D(0.0, Vector2(e, clampf(1.0 / sqrt(e), 0.84, 1.12)), 0.0, Vector2.ZERO) * Transform2D(-v0.angle(), Vector2.ZERO)
		b.origin = o
		l.braco.transform = b
		l.palma.position = w
		l.palma.rotation = _vai("r%d" % i, g[1], dt, k)
		l.dedo.rotation = _vai("d%d" % i, g[2], dt, 30.0 if st == "pinca" else k)
		l.pinca.rotation = _vai("f%d" % i, g[4], dt, 40.0)
		var ta: float = _vai("t%d" % i, g[5], dt, 40.0)
		l.pinca.scale = Vector2(ta, ta)
		var fr: bool = g[3] > 0.5
		l.pinca.visible = fr
		l.palma.visible = not fr
		l.braco.visible = not fr
		var ab: float = _vai("o%d" % i, olho, dt, 16.0)
		l.olho.scale = Vector2(0.55 + 0.45 * ab, ab)
		l.olho.rotation = _vai("og%d" % i, olho_g * (1.0 if i == 0 else 0.7) + clampf((_P().x - m.x) / 500.0, -0.2, 0.2) * float(l.s), dt, 8.0)
	# pernas
	for p in _pernas:
		var f := fposmod(_passo + p.f, 1.0)
		var sobe := maxf(0.0, sin(f * TAU)) * anda
		var vai := cos(f * TAU) * anda * float(p.s)
		var c := 0.30 * sobe + 0.13 * vai + 0.20 * agacha + 0.02 * sin(t * 2.0 + p.k)
		var j := -0.42 * sobe - 0.10 * vai - 0.10 * agacha
		if ar > 0.0:
			c += (-0.35 + 0.12 * sin(t * 16.0 + p.k * 2.0)) * ar
			j += 0.5 * ar
		if st == "dead":
			var q := smoothstep(0.30, 0.62, a) * (1.0 - smoothstep(1.0, 1.5, a))
			c += (1.15 + 0.25 * sin(a * 26.0 + p.k * 1.7)) * q
			j += (-0.8 + 0.4 * sin(a * 22.0 + p.k)) * q
			c += 0.6 * smoothstep(1.0, 1.5, a)
		p.c.rotation = c
		p.b.rotation = j
		p.c.position = p.q + Vector2(0, -y * 0.35 * (1.0 if st != "nasce" else 2.8) + 8.0 * agacha - 6.0 * sobe)
	# cor: clarão ao apanhar, casca clara, some ao derreter
	var cor := Color(1, 1, 1)
	if m.hurtT > 0.0:
		cor = Color(1.55, 1.55, 1.5)
	elif st == "casca":
		cor = Color(0.86, 1.12, 1.25)
	elif fu and not m.dead:
		var q := 0.5 + 0.5 * sin(t * 7.0)
		cor = Color(1.0 + 0.14 * q, 1.0 + 0.10 * q, 1.12 + 0.10 * q)
	cor.a = float(m.fade)
	_raiz.modulate = cor
	_raiz.position = Vector2(300, 420 - float(m.z))
	_corta.clip_contents = st == "nasce" and a < 2.8
	var z := clampf(float(m.z) / 190.0, 0.0, 1.0)
	_somb.position = Vector2(0, 2)
	_somb.scale = Vector2(5.0, 1.55) * (1.0 - 0.35 * z)
	_somb.modulate.a = float(m.fade) * (1.0 - 0.4 * z) * (0.0 if st == "nasce" else 1.0)
	_aura.position = Vector2(0, -60.0 - float(m.z))
	_aura.scale = Vector2(6.6, 5.4)
	_aura.modulate.a = 0.22 * float(m.fade) * (0.7 + 0.4 * minf(1.6, brilho)) * (smoothstep(0.3, 1.4, a) if st == "nasce" else 1.0)


# ---------- comportamento ----------
func _cabe(q: Vector2) -> bool:
	for o in [Vector2(-74, 0), Vector2(74, 0), Vector2(0, -16), Vector2(0, 16)]:
		if not gelo.livre(q.x + o.x, q.y + o.y):
			return false
	return true


func _perto(q: Vector2) -> Vector2:
	if _cabe(q):
		return q
	for r in [30.0, 60.0, 95.0, 135.0, 180.0, 240.0]:
		for i in 16:
			var o := q + Vector2(cos(TAU * i / 16.0) * r, sin(TAU * i / 16.0) * r * 0.7)
			if _cabe(o):
				return o
	return Vector2(m.x, m.y) if _cabe(Vector2(m.x, m.y)) else Interior.mundo("caverna", CHEGA)


func _faz(st: String) -> void:
	m.st = st
	m.at = 0.0
	m.fez = 0
	m.vel = 0.0


func _escolhe(d: float) -> void:
	var op := []
	if d < 235.0:
		op = ["pinca", "pinca", "martelo"]
	elif d < 400.0:
		op = ["martelo", "leque", "salto"]
	else:
		op = ["salto", "leque"]
	if furia():
		op.append("salto")
	var s: String = op.pick_random()
	if s == m.ult and s != "pinca":
		s = op[(op.find(s) + 1) % op.size()]
	m.ult = s
	if s == "pinca":
		_mira()
		m.combo = 1 if furia() or randf() < 0.35 else 0
	_faz(s)
	gelo._som_junta(mon._vol(m.x, m.y))


func _mira() -> void:
	var p := _P()
	m.frente = absf(p.x - m.x) < 105.0 and p.y > m.y - 20.0
	m.lados = 0 if p.x < m.x else 1
	if m.frente:                                     # pela frente vem a garra do outro lado, cruzando o corpo
		m.lados = 1 - int(m.lados)
	m.alvo = p


func passo(dt: float, live: bool) -> void:
	var a: float = m.at
	var p := _P()
	m.hurtT = maxf(0.0, m.hurtT - dt)
	m.kvx = 0.0
	m.kvy = 0.0
	if m.dead:
		m.deadT += dt
		_morrendo(dt)
		return
	m.barUntil = 0.0
	var fu := furia()
	var d := Vector2(p.x - m.x, (p.y - m.y) * 1.4).length()
	match str(m.st):
		"nasce":
			if a < 1.5 and randf() < dt * 14.0:
				gelo.mon.main.torre.interior.catarata.anel(Catarata.POCO[0] + Vector2(randf_range(-120, 120), randf_range(10, 60)), 0.9)
			if m.fez == 0 and a > 1.55:
				m.fez = 1
				_ruge()
			if a > 2.8:
				m.alvo = _perto(Interior.mundo("caverna", CHEGA))
				_faz("salto")
				m.fixo = true
		"anda":
			m.cd -= dt
			var v := Vector2(p.x - m.x, p.y - m.y)
			var u := v.normalized()
			var lat := Vector2(-u.y, u.x) * sin(t * 0.55) * 0.9        # anda meio de lado, como caranguejo
			var quer := (u if d > 165.0 else Vector2.ZERO) + lat * (1.0 if d < 420.0 else 0.35)
			var vel := (92.0 if fu else 62.0) * minf(1.0, quer.length())
			var antes := Vector2(m.x, m.y)
			if quer.length() > 0.05 and live:
				var n := quer.normalized() * vel * dt
				var q := Vector2(m.x, m.y)
				var preso := not _cabe(q)
				if preso:                              # encostou na beira: volta para o chão livre
					n = (_perto(q) - q).limit_length(vel * dt)
				for c in [n, Vector2(n.x, 0), Vector2(0, n.y)]:
					if preso or _cabe(q + c):
						m.x += c.x
						m.y += c.y
						break
			m.vel = Vector2(m.x, m.y).distance_to(antes) / maxf(dt, 0.001)
			var ph := _passo
			_passo += m.vel * dt / 74.0
			if int(ph * 2.0) != int(_passo * 2.0) and _au():
				_au().hit(0.05, 0.05 * mon._vol(m.x, m.y), 2600, 900, 1.2)
			if m.cd <= 0.0 and live and p.distance_to(Vector2(m.x, m.y)) < 900.0:
				_escolhe(d)
		"pinca":
			if m.fez == 0:
				if a < 0.46:
					m.alvo = p
				else:
					m.fez = 1
					var o := Vector2(m.alvo.x - m.x, (m.alvo.y - m.y) * 1.4)
					m.alvo = Vector2(m.x, m.y) + o.limit_length(255.0) / Vector2(1, 1.4)
					_aviso(m.alvo, 66.0, 0.30)
			elif m.fez == 1 and a > 0.75:
				m.fez = 2
				mon.player.shake = maxf(mon.player.shake, 0.12)
				gelo._som_quebra(mon._vol(m.x, m.y))
				if _au():
					_au().hit(0.07, 0.22 * mon._vol(m.x, m.y), 3400, 1200, 1.6)
				gelo._pisca(m.alvo, Vector2(0, -30), 2.0, 0.3, 0.9)
				if live and Vector2(p.x - m.alvo.x, (p.y - m.alvo.y) * 1.4).length() < 66.0:
					mon.hit_player(m, 360.0)
			if m.fez == 2 and a > 1.05 and int(m.get("combo", 0)) > 0:
				m.combo = 0
				_mira()
				_faz("pinca")
				m.at = 0.12
			_acaba(a, fu)
		"martelo":
			if m.fez == 0 and a > 0.84:
				m.fez = 1
				_impacto(0.32)
				var an := atan2(p.y - m.y, p.x - m.x)
				for r in (range(-2, 3) if fu else range(-1, 2)):
					for i in 7:
						var q := Vector2(m.x, m.y) + Vector2(cos(an + r * 0.36), sin(an + r * 0.36) * 0.85) * (112.0 + 54.0 * i)
						if not gelo.livre(q.x, q.y):
							break
						gelo._marca(q, 0.42 + 0.075 * i, 32.0, m, 0.62 + 0.02 * i)
				if live and d < 128.0:
					mon.hit_player(m, 400.0)
			_acaba(a, fu)
		"leque":
			if (m.fez == 0 and a > 0.60) or (m.fez == 1 and fu and a > 0.92):
				m.fez += 1
				gelo._atira(m, 9 if fu else 7, 108.0)
			_acaba(a, fu)
		"salto":
			if m.fez == 0:
				m.fez = 1
				m.de = Vector2(m.x, m.y)
				m.fixo = m.get("fixo", false)
			if m.fez == 1 and a > 0.50:
				m.fez = 2
				if not m.fixo:
					m.alvo = _perto(p)
				m.de = Vector2(m.x, m.y)
				_aviso(m.alvo, 132.0, 0.65)
				if _au():
					_au().tone(120, 330, 0.35, 0.07, "sine")
			if m.fez == 2:
				var u := clampf((a - 0.50) / 0.65, 0.0, 1.0)
				var q: Vector2 = m.de.lerp(m.alvo, u)
				m.x = q.x
				m.y = q.y
				m.z = 4.0 * 185.0 * u * (1.0 - u)
				if u >= 1.0:
					m.fez = 3
					m.z = 0.0
					_impacto(0.42)
					if live and Vector2(p.x - m.x, (p.y - m.y) * 1.4).length() < 132.0:
						mon.hit_player(m, 420.0)
					_roda(178.0, 0.45, 12)
					if fu and not m.fixo and mon.list.filter(func(o): return o.t == "slimecristal" and not o.dead).size() < 2:
						var s := _perto(Vector2(m.x + (120.0 if randf() < 0.5 else -120.0), m.y + 30.0))
						var f := gelo._poe("slimecristal", s)
						if not f.is_empty():
							f.st = "chase"
							f.prov = 8.0
					m.fixo = false
			_acaba(a, fu)
		"casca":
			if m.fez == 0 and a > 0.8:
				m.fez = 1
				_roda(150.0, 0.6, 11)
			elif m.fez == 1 and a > 1.9:
				m.fez = 2
				_roda(225.0, 0.6, 15)
			if a > DURA.casca:
				_faz("aberto")
				gelo._som_quebra(1.0)
				if _au():
					_au().tone(740, 220, 0.8, 0.04, "triangle")
				for i in 6:
					if Vfx.current:
						Vfx.current.spawn("geloCaco", m.x + randf_range(-90, 90), m.y + randf_range(-4, 14), randf_range(20, 110), {"sc": randf_range(1.0, 1.6), "layer": "sorted", "delay": 0.04 * i})
		"aberto":
			_acaba(a, fu)
	_empurra(dt)


func _acaba(a: float, fu: bool) -> void:
	if a >= DURA[m.st]:
		_faz("anda")
		m.cd = randf_range(0.35, 0.8) if fu else randf_range(0.8, 1.5)


# o Jin não atravessa o corpo dele
func _empurra(dt: float) -> void:
	if m.z > 20.0 or m.st == "nasce" or mon.player.jump_z > 22.0 or mon.player.special:
		return
	var p := _P()
	var o := Vector2((p.x - m.x) / 98.0, (p.y - m.y) / 34.0)
	if o.length() >= 1.0:
		return
	var u := (Vector2(o.x, o.y * 1.6) if o.length() > 0.05 else Vector2(0, 1)).normalized() * 250.0 * dt
	for c in [u, Vector2(signf(u.x + 0.01) * u.length(), 0), Vector2(0, u.length())]:
		if gelo.livre(p.x + c.x, p.y + c.y):
			mon.player.global_position = p + c
			return


func _roda(r: float, espera: float, n: int) -> void:
	for i in n:
		var q := Vector2(m.x + cos(TAU * i / n + 0.2) * r, m.y + sin(TAU * i / n + 0.2) * r * 0.62)
		if gelo.livre(q.x, q.y):
			gelo._marca(q, espera + 0.02 * (i % 3), 32.0, m, 0.62)


func _impacto(v: float) -> void:
	mon.player.shake = maxf(mon.player.shake, v)
	mon._snd_slam(mon._vol(m.x, m.y))
	_onda_chao(Vector2(m.x, m.y + 4.0), 190.0)
	gelo._pisca(Vector2(m.x, m.y), Vector2(0, -10), 6.0, 0.35, 0.8)


# marca no chão onde o golpe vai cair: um círculo de luz que se fecha
var _aro: Texture2D
func _disco(q: Vector2) -> Sprite2D:
	if _aro == null:
		_aro = NightLights._radial(128, [[0.0, Color(0.35, 0.75, 1, 0.16)], [0.72, Color(0.35, 0.75, 1, 0.20)], [0.88, Color(0.55, 0.90, 1, 0.45)], [0.94, Color(0.85, 0.99, 1, 0.95)], [1.0, Color(0.5, 0.85, 1, 0)]])
	var s := Sprite2D.new()
	s.texture = _aro
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = q
	s.z_index = -2
	Torre._soma(s)
	mon.ysort.add_child(s)
	gelo._nos.append(s)
	return s


func _solta_no(s: Node) -> void:
	gelo._nos.erase(s)
	s.queue_free()


func _aviso(q: Vector2, r: float, dura: float) -> void:
	var esc := Vector2(r, r / 1.4) * 2.0 / 128.0
	for k in 2:                                     # o aro parado e outro que fecha até ele
		var s := _disco(q)
		s.scale = esc * (1.0 if k == 0 else 1.55)
		s.modulate.a = 0.0
		var tw := s.create_tween()
		tw.tween_property(s, "modulate:a", 0.95 if k == 0 else 0.6, dura * 0.35)
		if k == 1:
			tw.parallel().tween_property(s, "scale", esc, dura)
		else:
			tw.tween_interval(dura * 0.65)
		tw.tween_property(s, "modulate:a", 0.0, 0.18)
		tw.tween_callback(_solta_no.bind(s))


func _onda_chao(q: Vector2, r: float) -> void:
	var s := _disco(q)
	var esc := Vector2(r, r / 1.6) * 2.0 / 128.0
	s.scale = esc * 0.45
	var tw := s.create_tween()
	tw.tween_property(s, "scale", esc, 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.45)
	tw.tween_callback(_solta_no.bind(s))


func _ruge() -> void:
	mon.player.shake = maxf(mon.player.shake, 0.35)
	if _au():
		_au().tone(150, 58, 1.0, 0.13, "sawtooth")
		_au().tone(98, 44, 1.1, 0.12, "sine")
		_au().hit(0.8, 0.10, 1400, 300, 0.7)
		for f in [1320.0, 1980.0, 2640.0]:
			_au().tone(f, f * 0.7, 0.9, 0.012, "sine")
	gelo._pisca(Vector2(m.x, m.y), Vector2(0, -90), 9.0, 0.8, 0.9)


# quanto do golpe passa; devolve 0 quando ele não pode ser acertado
func dano(d: float) -> float:
	if m == null or m.st == "nasce" or m.z > 60.0:
		return 0.0
	if m.st == "casca":
		gelo._som_quebra(0.8)
		return d * 0.12
	return d * (1.7 if m.st == "aberto" else 1.0)


# depois do golpe: a cada quarto de vida perdido ele se fecha
func apanhou() -> void:
	m.hurtT = 0.10
	if m.hp <= 0.0 or m.st in ["casca", "aberto"] or m.z > 0.0:
		return
	var q := int(floor((1.0 - m.hp / m.hpMax) * 4.0))
	if q > int(m.casca):
		m.casca = q
		_faz("casca")
		gelo._som_junta(1.0)
		if q >= 3:
			mon.main.hud_node.toast("O %s está furioso!" % NOME, true)


func morre() -> void:
	_venceu = Time.get_unix_time_from_system()
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"t": _venceu}))
	m.z = 0.0
	m.fez = 0
	m.deadT = 0.0
	gelo._brota.clear()
	_ruge()
	for o in mon.list:
		if o.t == "slimecristal" and not o.dead:
			o.recua = true
	if Loot.current:
		for i in 4:
			Loot.current.drop({"t": m.t, "x": m.x - 90.0 + 60.0 * i, "y": m.y + 34.0 + 10.0 * (i % 2)}, Loot.KEYS[randi() % Loot.KEYS.size()])
		Loot.current.do_cristalizador(m.x, m.y + 74.0)


func _morrendo(_dt: float) -> void:
	var a: float = m.deadT
	if m.fez == 0 and a > 0.5:
		m.fez = 1
		_impacto(0.3)
	if m.fez == 1 and a > 1.2:                       # o núcleo estoura
		m.fez = 2
		gelo._som_quebra(1.0)
		gelo._pisca(Vector2(m.x, m.y), Vector2(0, -50), 11.0, 0.9, 1.0)
		_respinga(Vector2(m.x, m.y - 30.0), 40, 0.8)
		for i in 9:
			if Vfx.current:
				Vfx.current.spawn("geloCaco", m.x + randf_range(-100, 100), m.y + randf_range(-10, 14), randf_range(5, 80), {"sc": randf_range(1.0, 1.8), "layer": "sorted", "delay": 0.05 * i})
	m.fade = 1.0 - smoothstep(1.8, 2.8, a)
	if a > 2.8:
		mon.main.hud_node.toast("%s foi vencido!" % NOME, true)
		some()


func desenha(dt: float) -> void:
	if m != null and is_instance_valid(_raiz):
		m.node.position = Vector2(m.x, m.y)
		if float(m.get("pedra", 0.0)) > 0.0:               # petrificado pelas Luvas de Âmbar
			_raiz.modulate = Color(0.78, 0.70, 0.52, m.fade)
			return
		_posa(dt)


func _respinga(q: Vector2, n: int, f: float) -> void:
	var g := CPUParticles2D.new()
	g.position = q
	g.amount = n
	g.one_shot = true
	g.explosiveness = 0.9
	g.lifetime = 0.9
	g.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	g.emission_rect_extents = Vector2(90, 14)
	g.direction = Vector2(0, -1)
	g.spread = 50.0
	g.gravity = Vector2(0, 560)
	g.initial_velocity_min = 150.0 * f
	g.initial_velocity_max = 380.0 * f
	if _gota == null:
		_gota = NightLights._radial(16, [[0.0, Color(1, 1, 1, 0.95)], [0.5, Color(0.7, 0.92, 1, 0.8)], [1.0, Color(0.5, 0.8, 1, 0)]])
	g.texture = _gota
	g.scale_amount_min = 0.3
	g.scale_amount_max = 0.9
	mon.ysort.add_child(g)
	g.emitting = true
	get_tree().create_timer(1.6).timeout.connect(g.queue_free)


# por cima do escuro da caverna
func luz(it: Interior, focos: Array) -> void:
	var cla: Texture2D = it.torre._clara
	if _treme >= 0.0:
		var u := minf(1.0, _treme / 2.0)
		it._brilho(cla, _poco() - Vector2(0, 26), 230, 105, Color(0.30, 0.75, 1, 0.55 * u * (0.8 + 0.2 * sin(t * 20.0))))
		focos.append([_poco(), 260.0 * u, 0.6])
	if m == null or not is_instance_valid(_raiz):
		return
	var b := minf(2.2, float(_p.get("luz", 0.6))) * float(m.fade) * (smoothstep(0.4, 1.5, float(m.at)) if m.st == "nasce" else 1.0)
	var c := _nuc.global_position
	it._brilho(cla, Vector2(m.x, m.y), 250, 105, Color(0.26, 0.55, 1, 0.28 + 0.16 * b))
	it._brilho(cla, c, 120, 125, Color(0.30, 0.72, 1, 0.20 * b))
	it._brilho(cla, c, 30, 42, Color(0.75, 0.98, 1, 0.36 * b))
	for l in _lado:
		var o: Vector2 = l.olho.to_global(Vector2(-20, -44))
		it._brilho(cla, o, 13, 15, Color(0.45, 1, 1, 0.8 * float(m.fade) * float(_p.get("o0", 1.0)) * (1.0 if m.st != "nasce" else smoothstep(0.7, 1.4, float(m.at)))))
	focos.append([Vector2(m.x, m.y - 70.0 - float(m.z)), 330.0, 0.80 * float(m.fade)])


# ---------- barra de vida ----------
func _desenha_barra() -> void:
	if m == null:
		return
	var vs := _barra.size
	var w := minf(vs.x * 0.36, 390.0)
	var fs := int(clampf(vs.x * 0.018, 13.0, 18.0))
	var bh := clampf(vs.x * 0.011, 8.0, 12.0)
	var x0 := (vs.x - w) / 2.0
	var by := vs.y - 34.0 - bh
	var al := float(m.fade) * (smoothstep(1.4, 2.2, float(m.at)) if m.st == "nasce" else 1.0)
	_texto(NOME, Vector2(vs.x / 2.0, by - 8.0), fs, Color(0.86, 0.96, 1, al))
	Monsters.Poderes.selo(_barra, "agua", Vector2(vs.x / 2.0 - _fonte.get_string_size(NOME, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0 - fs, by - 8.0 - fs * 0.34), fs * 0.72, al)
	_mostra += (clampf(m.hp / m.hpMax, 0.0, 1.0) - _mostra) * 0.2
	var casca: bool = m.st == "casca"
	if casca or m.st == "aberto":
		_barra.draw_rect(Rect2(x0 - 7, by - 7, w + 14, bh + 14), Color(0.5, 0.9, 1, (0.28 if casca else 0.14 + 0.12 * sin(t * 9.0)) * al))
	_barra.draw_rect(Rect2(x0 - 4, by - 4, w + 8, bh + 8), Color(0.05, 0.08, 0.20, al))
	_barra.draw_rect(Rect2(x0 - 2, by - 2, w + 4, bh + 4), Color(0.56, 0.76, 0.95, al))
	_barra.draw_rect(Rect2(x0, by, w, bh), Color(0.04, 0.07, 0.17, al))
	var fw := w * _mostra
	if fw > 0.5:
		var f := furia()
		var c0 := Color(0.93, 1, 1, al) if f else Color(0.68, 0.94, 1, al)
		var c1 := Color(0.45, 0.90, 1, al) if f else Color(0.30, 0.64, 0.98, al)
		var c2 := Color(0.32, 0.42, 0.98, al) if f else Color(0.16, 0.34, 0.80, al)
		_barra.draw_polygon(PackedVector2Array([Vector2(x0, by), Vector2(x0 + fw, by), Vector2(x0 + fw, by + bh * 0.55), Vector2(x0 + fw, by + bh), Vector2(x0, by + bh), Vector2(x0, by + bh * 0.55)]), PackedColorArray([c0, c0, c1, c2, c2, c1]))
	for q in [0.75, 0.5, 0.25]:
		_barra.draw_rect(Rect2(x0 + w * q, by, 2, bh), Color(0.05, 0.08, 0.20, 0.7 * al))
	if casca:
		_texto("Casca de cristal", Vector2(vs.x / 2.0, by + bh + 20.0), fs - 2, Color(0.72, 0.92, 1, al))
	elif m.st == "aberto":
		_texto("Núcleo exposto!", Vector2(vs.x / 2.0, by + bh + 20.0), fs - 2, Color(0.55, 1, 0.98, al))


func _texto(s: String, p: Vector2, fs: int, c: Color) -> void:
	var q := Vector2(p.x - _fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0, p.y)
	_barra.draw_string_outline(_fonte, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.02, 0.04, 0.12, 0.85 * c.a))
	_barra.draw_string(_fonte, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
