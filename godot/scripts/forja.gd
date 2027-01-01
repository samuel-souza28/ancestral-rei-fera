extends RefCounted
# As três obras vivas do acampamento: fornalha, bigorna mágica e altar da transmutação. Ao ligar, a arte acesa surge por cima da apagada e o
# ferreiro fantasma aparece e trabalha (quadros e sons dos vídeos do Samuel: tools/arte_ferreiro.py). Regras em obras.gd; tela em obras_ui.gd.
const Obras := preload("res://scripts/obras.gd")
#                     lugar (do centro do acampamento), colisão, distância do toque
const ONDE := {"fornalha": [Vector2(455, 38), 112.0, 36.0, Vector2(150, 92)], "bigorna": [Vector2(372, 262), 82.0, 42.0, Vector2(140, 100)], "altar": [Vector2(0, 430), 146.0, 68.0, Vector2(206, 140)]}
# onde o martelo bate (na arte), o quadro da batida e o primeiro quadro do som
const BATE := {"fornalha": [Vector2(115, 318), -1, 0], "bigorna": [Vector2(216, 50), 17, 15], "altar": [Vector2(338, 172), 9, 7]}
const TEMPO := {"fornalha": 2.2, "bigorna": 2.4, "altar": 2.1}
var a                                         # acampamento.gd
var ob := {}                                  # obra -> {p, no, aceso, homem, fole, fogo, k, f, ate, ...}
var D := {}
var obra_agora := ""                          # trabalhando agora (a tela espera)
var _resta := 0.0
var _txt := ""
var _cor := Color.WHITE
var _volta := -1.0
var aberta := ""                              # obra com a tela aberta


func _init(ac) -> void:
	a = ac
	D = JSON.parse_string(FileAccess.get_file_as_string("res://data/ferreiro.json"))


func _sp(t: Texture2D, pos: Vector2, pai: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = t
	s.region_enabled = true
	s.centered = false
	s.scale = Vector2(0.5, 0.5)
	s.position = pos
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pai.add_child(s)
	return s


func _quadro(s: Sprite2D, r: Array, pe: Vector2) -> void:
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.position = pe + Vector2(r[4], r[5]) * 0.5


func monta() -> void:
	obra_agora = ""
	aberta = ""
	var sh: Shader = load("res://scripts/fantasma.gdshader")
	for n in ONDE:
		var q: Array = ONDE[n]
		var p: Vector2 = a.C + q[0]
		var no: Node2D = a._peca(n, p, false, q[1], q[2], a.it.ysort, a._nos)
		var base: Sprite2D = no.get_child(no.get_child_count() - 1)
		var pe := base.position
		var t: Texture2D = load("res://assets/pequebite/ferreiro_%s.webp" % n)
		var x := {"p": p, "no": no, "pe": pe, "base": base, "k": 0.0, "g": 0.0, "f": 0.0, "ult": -1, "som": 0, "ate": -1.0}
		x.aceso = _sp(a._tex("obras"), pe, no)
		var r: Array = a._D.pecas[n + "2"]
		x.aceso.region_rect = Rect2(r[1], r[2], r[3], r[4])
		x.aceso.modulate.a = 0.0
		if n == "fornalha":
			x.cheia = Rect2(r[1], r[2], r[3], r[4])
			x.nua = _sp(t, pe, no)                       # a mesma fornalha acesa, sem o fole parado
			_quadro(x.nua, D.fornalha.base[0], pe)
			x.nua.visible = false
			x.fogo = _sp(t, pe, no)
			x.fole = _sp(t, pe, no)
			for s in [x.fogo, x.fole]:
				s.visible = false
			x.fuma = _vapor(pe + Vector2(104, 12), Color(0.62, 0.58, 0.62, 0.30), 12, 3.4, 22.0)
			no.add_child(x.fuma)
			x.fuma.emitting = false
		x.nevoa = _vapor(Vector2.ZERO, Color(0.45, 0.85, 1.0, 0.30), 12, 1.5, 20.0)      # a névoa azul fica atrás dele
		Torre._soma(x.nevoa)
		x.nevoa.emitting = false
		no.add_child(x.nevoa)
		x.homem = _sp(t, pe, no)
		x.homem.visible = false
		var mt := ShaderMaterial.new()
		mt.shader = sh
		x.homem.material = mt
		if n != "fornalha":                                      # a magia sobe das runas
			x.runas = _vapor(Vector2(0, -60 if n == "altar" else -34), Color(1.0, 0.76, 0.30, 0.9), 22 if n == "altar" else 14, 2.0, 24.0)
			x.runas.emission_rect_extents = Vector2(112, 40) if n == "altar" else Vector2(62, 22)
			x.runas.scale_amount_min = 0.10
			x.runas.scale_amount_max = 0.26
			Torre._soma(x.runas)
			x.runas.emitting = false
			no.add_child(x.runas)
		ob[n] = x


func _vapor(p: Vector2, c: Color, n: int, vida: float, vel: float) -> CPUParticles2D:
	var f := CPUParticles2D.new()
	f.texture = a.it.torre._floco
	f.amount = n
	f.lifetime = vida
	f.position = p
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	f.emission_rect_extents = Vector2(16, 6)
	f.direction = Vector2(0.1, -1)
	f.spread = 14.0
	f.gravity = Vector2(3, -8)
	f.initial_velocity_min = vel * 0.5
	f.initial_velocity_max = vel
	f.scale_amount_min = 0.7
	f.scale_amount_max = 1.5
	f.color_ramp = Torre._rampa([Color(c, 0.0), c, Color(c, c.a * 0.5), Color(c, 0.0)])
	return f


func desmonta() -> void:
	ob.clear()
	obra_agora = ""
	_volta = -1.0


# qual obra está ao alcance
func perto(p: Vector2):
	if obra_agora != "" or _volta > 0.0:
		return null
	var melhor = null
	var md := 1.0
	for n in ob:
		var q: Array = ONDE[n]
		var d: float = ((ob[n].p + Vector2(0, -q[2] * 0.35) - p) / q[3]).length_squared()
		if d < md:
			md = d
			melhor = {"nome": n, "obra": n, "falas": [""], "pos": ob[n].p}
	return melhor


func abre(n: String) -> void:
	aberta = n
	_ult_obra = n
	liga(n, 1.5)


func liga(n: String, t: float) -> void:
	if ob.has(n):
		ob[n].ate = maxf(float(ob[n].ate), a.t + t)


# a tela já fez a conta e se fechou: o ferreiro trabalha à vista e, no fim, o resultado sobe e a tela volta
func trabalha(n: String, txt: String, cor: Color) -> void:
	obra_agora = n
	_resta = TEMPO[n]
	_txt = txt
	_cor = cor
	liga(n, _resta + 1.6)
	if ob.has(n):
		ob[n].f = 0.0
		ob[n].ult = -1


func _toca(n: String, db: float, tom := 1.0) -> void:
	var au := GameAudio.current
	if au and au.sfx_level > 0.0:
		au._play_stream(load("res://assets/sfx/%s.ogg" % n), db, tom)


func _faiscas(x: Dictionary, q: Vector2, n: int, c: Color, forca := 1.0) -> void:
	var f := CPUParticles2D.new()
	f.texture = a.it.torre._floco
	f.one_shot = true
	f.explosiveness = 0.95
	f.amount = n
	f.lifetime = 0.65
	f.position = q
	f.direction = Vector2(0, -1)
	f.spread = 72.0
	f.gravity = Vector2(0, 340)
	f.initial_velocity_min = 60.0 * forca
	f.initial_velocity_max = 190.0 * forca
	f.scale_amount_min = 0.07
	f.scale_amount_max = 0.20
	f.color_ramp = Torre._rampa([Color(1, 1, 0.9, 1), c, Color(c.r, c.g * 0.6, c.b * 0.4, 0.8), Color(c, 0.0)])
	Torre._soma(f)
	x.no.add_child(f)
	f.emitting = true
	f.finished.connect(f.queue_free)


func anda(dt: float, jin: Vector2) -> void:
	var hud = a.it.main.hud_node
	var tela: bool = hud.inv != null and hud.inv.mode == "obra"
	if not tela:
		aberta = ""
	for n in ob:
		var x: Dictionary = ob[n]
		if aberta == n:
			x.ate = maxf(float(x.ate), a.t + 1.2)
		var on: bool = float(x.ate) > a.t
		x.k = move_toward(float(x.k), 1.0 if on else 0.0, dt * (2.6 if on else 0.9))
		x.g = move_toward(float(x.g), 1.0 if on else 0.0, dt * 2.2)
		if not x.no.visible and not on:
			continue
		var pul: float = 0.90 + 0.10 * sin(a.t * 2.6 + x.p.x)
		x.aceso.modulate.a = float(x.k) * (pul if n != "fornalha" else 1.0)
		var vivo: bool = float(x.g) > 0.0
		if x.has("runas"):
			x.runas.emitting = on
		if x.has("fuma"):
			x.fuma.emitting = on
		if x.homem.visible != vivo:
			x.homem.visible = vivo
			x.ult = -1
			if vivo:
				x.f = 0.0
				a._som_f(420.0, 980.0, 0.7, 0.035)
		x.nevoa.emitting = on
		if not vivo:
			if n == "fornalha":
				x.aceso.region_rect = x.cheia
				x.aceso.visible = true
				for s in [x.nua, x.fogo, x.fole]:
					s.visible = false
			continue
		var L: Array = D[n].homem
		x.f = float(x.f) + dt * float(D[n].fps)
		var i := int(x.f) % L.size()
		_quadro(x.homem, L[i], x.pe)
		x.homem.material.set_shader_parameter("k", smoothstep(0.0, 1.0, float(x.g)))
		var c := Vector2(L[i][4] + L[i][2] * 0.5, L[i][5] + L[i][3] * 0.72) * 0.5
		x.nevoa.position = x.pe + c
		if n == "fornalha":
			x.nua.visible = true
			x.aceso.visible = false
			x.nua.modulate.a = 1.0
			x.base.modulate.a = 0.0                            # o fole parado some: entra o animado, no mesmo lugar
			for s in [[x.fogo, "fogo"], [x.fole, "fole"]]:
				s[0].visible = true
				_quadro(s[0], D.fornalha[s[1]][i], x.pe)
		if i != int(x.ult):
			var de := int(x.ult)
			x.ult = i
			var longe := jin.distance_to(x.p)
			var db := -3.0 - clampf((longe - 160.0) / 30.0, 0.0, 30.0) - (9.0 if tela else 0.0)
			if i == int(BATE[n][2]) or (de > i and int(BATE[n][2]) == 0) and i == 0:
				x.som = (int(x.som) + 1) % 3
				if longe < 900.0:
					_toca("peq_fole" if n == "fornalha" else "peq_%s%d" % [n, int(x.som) + 1], db)
			if i == int(BATE[n][1]):
				var q: Vector2 = x.pe + BATE[n][0] * 0.5
				_faiscas(x, q, 26, Color(1.0, 0.72, 0.25) if n == "bigorna" else Color(1.0, 0.82, 0.40))
				x.raio = 1.0
		x.raio = maxf(0.0, float(x.get("raio", 0.0)) - dt * 3.5)
	for n in ob:
		if n == "fornalha" and not ob[n].homem.visible:
			ob[n].base.modulate.a = 1.0
	if obra_agora != "":
		_resta -= dt
		if _resta <= 0.0:
			var n := obra_agora
			obra_agora = ""
			_volta = 0.9
			if ob.has(n):
				var x: Dictionary = ob[n]
				var q: Vector2 = x.pe + BATE[n][0] * 0.5
				_faiscas(x, q, 44, _cor, 1.25)
				x.raio = 1.6
				if Loot.current and Loot.current.floats:
					Loot.current.floats.lvl_float(_txt, _cor, x.p.x + q.x, x.p.y + q.y - 6.0, true)
				a._som_f(660.0, 1760.0, 0.5, 0.05)
			aberta = n
	elif _volta > 0.0:
		_volta -= dt
		if _volta <= 0.0:
			_volta = -1.0
			var n := aberta if aberta != "" else _ult_obra
			if ob.has(n) and ((ob[n].p - jin) / ONDE[n][3]).length() < 1.35 and hud.inv and hud.inv.mode == "":
				hud.inv.open_obra(n, self, true)
	if aberta != "":
		_ult_obra = aberta


var _ult_obra := ""


# enquadra a obra e o ferreiro no meio da tela enquanto ele trabalha
var _cam := Vector2.ZERO
func camera(jin: Vector2, dt: float) -> Vector2:
	var alvo := Vector2.ZERO
	var n := obra_agora if obra_agora != "" else (_ult_obra if _volta > 0.0 or aberta != "" else "")
	if ob.has(n):
		alvo = ob[n].p + {"fornalha": Vector2(48, -74), "bigorna": Vector2(-6, -92), "altar": Vector2(0, -96)}[n] - (jin + Vector2(0, -40))
	_cam = _cam.lerp(alvo, 1.0 - exp(-4.2 * dt))
	return _cam if _cam.length() > 0.4 else Vector2.ZERO


func luz(focos: Array, v: Rect2) -> void:
	var it = a.it
	var rad: Texture2D = it.torre._rad
	for n in ob:
		var x: Dictionary = ob[n]
		if not v.grow(260.0).has_point(x.p):
			continue
		var k: float = float(x.k)
		var ra: float = float(x.get("raio", 0.0))
		var q: Vector2 = x.p + x.pe + BATE[n][0] * 0.5
		focos.append([x.p + Vector2(0, -50), 210.0 + 190.0 * k, 0.45 + 0.45 * k])
		if k <= 0.01:
			continue
		if n == "fornalha":
			var f := 0.86 + 0.09 * sin(a.t * 9.7) + 0.05 * sin(a.t * 15.3)
			it._brilho(rad, q, 96.0, 76.0, Color(1, 1, 1, 0.26 * k * f))
			it._brilho(rad, q + Vector2(-4, 40), 150.0, 60.0, Color(1, 1, 1, 0.34 * k * f))
		elif n == "altar":
			var f := 0.88 + 0.12 * sin(a.t * 2.6 + x.p.x)
			it._brilho(rad, x.p + Vector2(0, -52), 215.0, 104.0, Color(1, 1, 1, 0.08 * k * f))
			for c in [Vector2(-88, -152), Vector2(88, -152), Vector2(-88, -58), Vector2(88, -58)]:
				it._brilho(rad, x.p + c, 40.0, 46.0, Color(1, 1, 1, 0.24 * k * f))
		else:
			var f := 0.88 + 0.12 * sin(a.t * 2.6 + x.p.x)
			it._brilho(rad, x.p + Vector2(0, -36), 135.0, 70.0, Color(1, 1, 1, 0.13 * k * f))
			it._brilho(rad, x.p + Vector2(10, -66), 34.0, 38.0, Color(1, 1, 1, 0.24 * k * f))
		if ra > 0.0:
			it._brilho(rad, q, 90.0 + 40.0 * ra, 76.0 + 30.0 * ra, Color(1, 1, 1, 0.34 * minf(1.0, ra)))
		if x.homem.visible:                                       # o clarão azul do fantasma
			it._brilho(it.torre._floco, x.p + x.nevoa.position + Vector2(0, -12), 84.0, 92.0, Color(0.20, 0.55, 1.0, 0.10 * float(x.g)))
