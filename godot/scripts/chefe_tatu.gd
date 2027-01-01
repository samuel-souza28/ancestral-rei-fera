extends Node
# O chefe do 1o andar das Cavernas de Âmbar: Tatu Dourado (arte e vídeos do Samuel; folhas de tools/arte_chefe_tatu.py).
# Dorme debaixo do chão da última sala. 6 vezes a vida do Cristalizador, golpe quase 3 vezes mais pesado e muito mais veloz (1.5.0).
# Golpes: patada, esmaga (onda e fendas no chão), bola que persegue e quica.
# DESCONTROLE (a 80%, 60%, 40% e 20% da vida): vira bola, gira cada vez mais rápido e risca a arena inteira em linhas deitadas e em pé,
# como um jogo da velha; o Jin fica dentro dos quadrados. Cada risco muda de lugar e vem mais depressa. No fim ele cai tonto: hora de bater.
const NOME := "Tatu Dourado"
const SAVE := "user://chefe_tatu.json"
const VOLTA := 1800.0
const ACORDA_R := 430.0
const E := 0.622                # px da folha -> mundo (270 px de altura = 168)
const RB := 84.0                # raio da bola no mundo
const FORCA := {"patada": 960.0, "esmaga": 1120.0, "fenda": 960.0, "bola": 1060.0, "risco": 1120.0}      # o Cristalizador bate 360 a 420
const PASSO_X := 236.0          # distância entre as linhas em pé e entre as deitadas
const PASSO_Y := 186.0

# quadros: [nome, quanto dura]
const POSE := {
	"patada": [["g36", 0.10], ["g42", 0.13], ["g90", 0.17], ["g106", 0.14], ["g128", 0.10], ["g134", 0.10]],
	"esmaga": [["g36", 0.06], ["g42", 0.06], ["g46", 0.06], ["g50", 0.06], ["g54", 0.07], ["g60", 0.12], ["g72", 0.14], ["g86", 0.05], ["g90", 0.14], ["g106", 0.28], ["g120", 0.16], ["g128", 0.10], ["g134", 0.10], ["g140", 0.10]],
	"ruge": [["g36", 0.09], ["g42", 0.09], ["g46", 0.09], ["g50", 0.09], ["g54", 0.10], ["g60", 0.16], ["g72", 0.16], ["g60", 0.16], ["g72", 0.16], ["g60", 0.16], ["g72", 0.16], ["g54", 0.09], ["g50", 0.09], ["g46", 0.09], ["g42", 0.09], ["g36", 0.09]],
	"fecha": [["c0", 0.06], ["c1", 0.11], ["c2", 0.11]],
	"abre": [["c2", 0.10], ["c1", 0.10], ["c0", 0.10]]}

var gelo: Gelo
var mon: Monsters
var m = null
var luta := false
var t := 0.0
var _treme := -1.0
var _venceu := 0.0
var _longe := 0.0
var _D: Dictionary
var _tx: Array = []
var _raiz: Node2D
var _spr: Sprite2D
var _somb: Sprite2D
var _rastro: Array = []
var _barra: Control
var _mostra := 1.0
var _fonte: Font
var _nos: Array = []
var _linhas: Array = []         # {a, b, no, fio}
var _fendas: Array = []         # {t, p, r}
var _faixa: Texture2D
var _aro: Texture2D
var _luz: Texture2D
var cam := Vector2.ZERO          # quanto a câmera se aproxima dele (gruta.gd soma)
var _nq: Array = []             # quadros do nascimento


func _ready() -> void:
	mon = gelo.mon
	_D = JSON.parse_string(FileAccess.get_file_as_string("res://data/chefe_tatu.json"))
	if FileAccess.file_exists(SAVE):
		var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if j is Dictionary:
			_venceu = float(j.get("t", 0.0))
	for n in _D.f:
		if str(n).begins_with("n"):
			_nq.append(int(str(n).substr(1)))
	_nq.sort()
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


func _som(n: String, db := -6.0, tom := 1.0) -> void:
	if _au() and _au().sfx_level > 0.0:
		_au()._play_stream(load("res://assets/sfx/%s.ogg" % n), db, tom)


func _P() -> Vector2:
	return mon.player.global_position


func _g():
	return mon.main.torre.interior.gruta if mon.main.torre else null


func _aqui() -> bool:
	return gelo.sala == "gruta1" and _g() != null and _g().s == "gruta1"


func centro() -> Vector2:
	var g = _g()
	return g.o() + Vector2(g.d.chefe[0], g.d.chefe[1])


func some() -> void:
	m = null
	luta = false
	_treme = -1.0
	_longe = 0.0
	_barra.visible = false
	_solta_tudo()
	_tx.clear()                                      # a arte só fica na memória durante a luta


func _solta_tudo() -> void:
	for n in _nos:
		if is_instance_valid(n):
			n.queue_free()
	_nos.clear()
	_linhas.clear()
	_fendas.clear()
	_rastro.clear()


func furia() -> bool:
	return m != null and m.hp < m.hpMax * 0.35


# ---------- a cada quadro ----------
func quadro(dt: float, live: bool) -> void:
	t += dt
	if not _aqui():
		cam = Vector2.ZERO
		return
	var quer := Vector2.ZERO
	if _treme >= 0.0 or (m != null and m.st in ["nasce", "ruge"]):
		quer = (centro() + Vector2(0, -60) - _P()).limit_length(330.0) * 0.85
	elif m != null and m.st == "risco":
		quer = (centro() - _P()).limit_length(300.0) * 0.35
	elif m != null and not m.dead:
		quer = ((Vector2(m.x, m.y - 60.0) - _P()) * 0.28).limit_length(95.0)
	cam = cam.lerp(quer, 1.0 - exp(-dt * 3.5))
	if m == null:
		var perto: bool = Vector2(_P().x - centro().x, (_P().y - centro().y) * 1.3).length() < ACORDA_R
		if _treme < 0.0:
			if live and not gelo.pausa and perto and Time.get_unix_time_from_system() - _venceu > VOLTA:
				_treme = 0.0
				for k in 8:
					if ResourceLoader.exists("res://assets/boss/tatu/folha_%d.webp" % k):
						ResourceLoader.load_threaded_request("res://assets/boss/tatu/folha_%d.webp" % k)
				for o in mon.list:
					o.recua = true
		else:
			var antes := _treme
			_treme += dt
			mon.player.shake = maxf(mon.player.shake, 0.06 + 0.07 * _treme)
			if fmod(antes, 0.16) > fmod(_treme, 0.16):
				var q := centro() + Vector2(randf_range(-110, 110), randf_range(-50, 50))
				if Vfx.current:
					Vfx.current.spawn("bDust", q.x, q.y, 0, {"sc": randf_range(0.8, 1.3), "layer": "sorted"})
				if _au():
					_au().hit(0.25, 0.09, randf_range(120, 260), 60, 1.0, "lowpass")
			if _treme > 0.7 and _carregou():
				_nasce()
		return
	# o Jin fugiu da sala: o chefe volta a dormir, com a vida cheia
	_longe = _longe + dt if Vector2(_P().x - centro().x, _P().y - centro().y).length() > 1500.0 else 0.0
	if _longe > 3.0 and not m.dead:
		mon._free_node(m)
		m.gone = true
		mon.list.erase(m)
		some()
		return
	for i in range(_fendas.size() - 1, -1, -1):
		var f: Dictionary = _fendas[i]
		f.t -= dt
		if f.t <= 0.0:
			_fendas.remove_at(i)
			if Vfx.current:
				Vfx.current.spawn("bEarthSpike", f.p.x, f.p.y, 0, {"sc": 1.25, "layer": "sorted"})
			if live and not m.dead and Vector2(_P().x - f.p.x, (_P().y - f.p.y) * 1.4).length() < f.r:
				mon.hit_player(m, FORCA.fenda)
	if luta:
		_barra.visible = mon.main.hud_node.visible
		_barra.queue_redraw()


func _carregou() -> bool:
	for k in 8:
		var f := "res://assets/boss/tatu/folha_%d.webp" % k
		if ResourceLoader.exists(f) and ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	_tx.clear()
	for k in 8:
		var f := "res://assets/boss/tatu/folha_%d.webp" % k
		if ResourceLoader.exists(f):
			_tx.append(load(f))
	return true


func _nasce() -> void:
	_treme = -1.0
	var q := centro()
	m = mon.spawn("chefetatu", q.x, q.y)
	if m == null or m.is_empty():
		m = null
		return
	m.born = 1.0
	m.st = "nasce"
	m.at = 0.0
	m.cd = 0.4
	m.fez = 0
	m.giro = 0.0
	m.vista = 0
	m.esp = false
	m.crise = 0
	m.ult = ""
	m.passo = 0.0
	m.fx = 0.0
	m.fy = 1.0
	_mostra = 1.0
	luta = true
	for k in ["spr", "halo", "shadow", "bar", "aura0", "aura1"]:
		if m.has(k):
			m[k].visible = false
	_raiz = Node2D.new()
	m.node.add_child(_raiz)
	_somb = Sprite2D.new()
	_somb.texture = NightLights._radial(64, [[0.0, Color(0.01, 0.01, 0.04, 0.66)], [0.6, Color(0.01, 0.01, 0.04, 0.44)], [1.0, Color(0.01, 0.01, 0.04, 0)]])
	_raiz.add_child(_somb)
	_spr = Sprite2D.new()
	_spr.centered = false
	_spr.region_enabled = true
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_raiz.add_child(_spr)
	_som("tatu_nasce", -2.0)


func _estouro(q: Vector2, f: float) -> void:
	mon.player.shake = maxf(mon.player.shake, 0.45 * f)
	mon._snd_slam(1.0)
	if Vfx.current:
		Vfx.current.spawn("groundSlam", q.x, q.y, 0, {"sc": 2.2 * f, "layer": "ground", "alpha": 0.9})
		Vfx.current.spawn("bRing", q.x, q.y, 0, {"sc": 2.0 * f, "layer": "ground", "alpha": 0.8})
		for i in 7:
			Vfx.current.spawn("bDust", q.x + cos(TAU * i / 7.0) * 80.0 * f, q.y + sin(TAU * i / 7.0) * 44.0 * f, 0, {"sc": randf_range(1.0, 1.6), "layer": "sorted", "delay": 0.03 * i})


# ---------- chão livre ----------
# a bola passa por cima dos cristais: só a parede segura
func _corre_em(q: Vector2) -> bool:
	var g = _g()
	return not (g.parede(q.x - 60.0, q.y) or g.parede(q.x + 60.0, q.y) or g.parede(q.x, q.y - 30.0) or g.parede(q.x, q.y + 12.0))


func _cabe(q: Vector2) -> bool:
	for o in [Vector2(-52, 0), Vector2(52, 0), Vector2(0, -16), Vector2(0, 14)]:
		if not gelo.livre(q.x + o.x, q.y + o.y):
			return false
	return true


func _perto(q: Vector2) -> Vector2:
	if _cabe(q):
		return q
	for r in [30.0, 60.0, 95.0, 135.0, 180.0, 240.0, 320.0]:
		for i in 16:
			var o := q + Vector2(cos(TAU * i / 16.0) * r, sin(TAU * i / 16.0) * r * 0.7)
			if _cabe(o):
				return o
	return centro()


func _anda(v: Vector2) -> bool:
	var q := Vector2(m.x, m.y)
	if not _cabe(q):                                 # saiu de um golpe por cima de um cristal: desliza para o chão livre
		var n := (_perto(q) - q).limit_length(maxf(v.length(), 3.0))
		m.x += n.x
		m.y += n.y
		return true
	for c in [v, Vector2(v.x, 0), Vector2(0, v.y)]:
		if c.length() > 0.01 and _cabe(q + c):
			m.x += c.x
			m.y += c.y
			return true
	return false


# ---------- comportamento ----------
func _faz(st: String) -> void:
	m.st = st
	m.at = 0.0
	m.fez = 0


func _vira(v: Vector2) -> void:
	if v.length() < 0.01:
		return
	m.fx = v.x
	m.fy = v.y
	var k := Monsters.dir8(v.x, v.y)                 # 0 N, 1 NE, 2 L, 3 SE, 4 S, 5 SO, 6 O, 7 NO
	m.esp = k >= 5
	m.vista = [4, 3, 2, 1, 0, 1, 2, 3][k]


func _dura(p: String) -> float:
	var s := 0.0
	for q in POSE[p]:
		s += float(q[1])
	return s


func _em(p: String, a: float) -> String:
	for q in POSE[p]:
		a -= float(q[1])
		if a < 0.0:
			return q[0]
	return POSE[p][-1][0]


func _escolhe(d: float) -> void:
	var op := ["patada", "patada", "esmaga"] if d < 190.0 else (["esmaga", "fecha", "fecha"] if d < 420.0 else ["fecha"])
	var s: String = op.pick_random()
	if s == m.ult and s != "patada" and op.size() > 1:
		s = op.pick_random()
	m.ult = s
	if s == "patada":
		m.combo = 2 if furia() else (1 if randf() < 0.6 else 0)
	if s == "fecha":
		m.depois = "rola"
		m.quica = 4 if furia() else 3
	_vira(_P() - Vector2(m.x, m.y))
	_faz(s)


func passo(dt: float, live: bool) -> void:
	var a: float = m.at
	var p := _P()
	var q := Vector2(m.x, m.y)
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
		"nasce":                                     # o vídeo do Samuel: o chão racha, ele sai da terra, levanta e sacode a poeira
			var v := _tv(a)
			mon.player.shake = maxf(mon.player.shake, 0.10 if v < 52.0 else (0.05 if v < 100.0 else 0.0))
			if m.fez == 0 and v > 52.0:
				m.fez = 1
				_estouro(q, 1.0)
			elif m.fez == 1 and v > 138.0:            # sacode a terra das costas
				m.fez = 2
				mon.player.shake = maxf(mon.player.shake, 0.22)
				for i in 5:
					if Vfx.current:
						Vfx.current.spawn("bDust", q.x + randf_range(-90, 90), q.y + randf_range(-10, 16), 0, {"sc": randf_range(1.0, 1.5), "layer": "sorted", "delay": 0.05 * i})
			if v > 166.0:
				for k in int(_D.nasce):                # as folhas do nascimento saem da memória
					_tx[k] = null
				_faz("ruge")
		"abre":
			if a >= _dura("abre"):
				if str(m.get("depois", "")) == "ruge":
					_faz("ruge")
				elif str(m.get("depois", "")) == "tonto":
					_faz("aberto")
				else:
					_faz("anda")
					m.cd = 0.25 if fu else 0.5
				m.depois = ""
		"ruge":
			if m.fez == 0 and a > 0.42:
				m.fez = 1
				_som("tatu_rugido", -2.0)
				mon.player.shake = maxf(mon.player.shake, 0.4)
			if a >= _dura("ruge"):
				_faz("anda")
				m.cd = 0.1
		"anda":
			m.cd -= dt
			if live:
				_vira(p - q)
				var ve := 240.0 if fu else 190.0
				if d > 120.0 and _anda((p - q).normalized() * ve * dt):
					var ph: float = m.passo
					m.passo += ve * dt / (150.0 if fu else 128.0)
					if int(ph * 2.0) != int(m.passo * 2.0):
						mon.player.shake = maxf(mon.player.shake, 0.05)
						if _au():
							_au().hit(0.12, 0.10 * mon._vol(m.x, m.y), 240, 70, 1.0, "lowpass")
				else:
					m.passo = 0.0
				if m.cd <= 0.0:
					_escolhe(d)
		"patada":
			if a < 0.22:
				_vira(p - q)
				if d > 100.0:
					_anda((p - q).normalized() * 260.0 * dt)
			if m.fez == 0 and a > 0.28:
				m.fez = 1
				var c := q + Vector2(m.fx, m.fy).normalized() * Vector2(74, 58)
				mon._snd_slam(0.7)
				mon.player.shake = maxf(mon.player.shake, 0.16)
				if Vfx.current:
					Vfx.current.spawn("groundSlam", c.x, c.y, 0, {"sc": 1.2, "layer": "ground", "alpha": 0.8})
				if live and Vector2(p.x - c.x, (p.y - c.y) * 1.4).length() < 92.0:
					mon.hit_player(m, FORCA.patada)
			if a > 0.46 and int(m.get("combo", 0)) > 0:
				m.combo = int(m.combo) - 1
				_vira(p - q)
				_faz("patada")
			elif a >= _dura("patada"):
				_acaba(fu)
		"esmaga":
			if a < 0.40:
				_vira(p - q)
			if m.fez == 0:
				m.fez = 1
				_aviso(q, 150.0, 0.64)
			elif m.fez == 1 and a > 0.66:
				m.fez = 2
				_estouro(q, 0.85)
				_som("tatu_estrondo", -3.0)
				if live and d < 150.0:
					mon.hit_player(m, FORCA.esmaga)
				var an := atan2(p.y - m.y, p.x - m.x)
				for r in (range(-3, 5) if fu else range(-2, 3)):
					var u: Vector2 = Vector2(cos(an + r * TAU / 8.0), sin(an + r * TAU / 8.0) * 0.8) if fu else Vector2(cos(an + r * 0.42), sin(an + r * 0.42) * 0.85)
					var ate := q
					for i in 7:
						var f: Vector2 = q + u * (165.0 + 62.0 * i)
						if not gelo.livre(f.x, f.y):
							break
						_fenda(f, 0.42 + 0.07 * i)
						ate = f
					if ate != q:
						_faixa_no(q + u * 130.0, ate + u * 30.0, 0.42, 62.0)
			if a >= _dura("esmaga"):
				_acaba(fu)
		"fecha":
			if a >= _dura("fecha"):
				m.giro = 0.0
				if str(m.get("depois", "")) == "risco":
					_faz("risco")
					_comeca_risco()
				else:
					_faz("rola")
					m.alvo = null
		"rola":
			_rola(dt, live, p, fu)
		"risco":
			_risca(dt, live, p)
		"aberto":                                    # tonto: a hora de bater
			if a > (2.4 if fu else 3.0):
				_faz("ruge" if int(m.crise) >= 2 else "anda")
				m.cd = 0.4
	_empurra(dt)


func _acaba(fu: bool) -> void:
	_faz("anda")
	m.cd = randf_range(0.08, 0.25) if fu else randf_range(0.22, 0.5)


# a bola mira, avisa a faixa no chão e dispara; quica várias vezes
func _rola(dt: float, live: bool, p: Vector2, fu: bool) -> void:
	var q := Vector2(m.x, m.y)
	if m.alvo == null:                               # mira e acelera no lugar
		if m.fez == 0:
			m.fez = 1
			var u: Vector2 = (p + mon.player.velocity * 0.18 - q) if mon.player.get("velocity") is Vector2 else (p - q)
			u = u.normalized() if u.length() > 1.0 else Vector2.RIGHT
			var f := q
			while f.distance_to(q) < 1100.0 and _corre_em(f + u * 20.0):
				f += u * 20.0
			if f.distance_to(q) < 60.0:              # encostado na parede: solta para o meio
				f = q.lerp(centro(), 0.7)
			m.fim = f
			_vira(f - q)
			_faixa_no(q, f, 0.28 if fu else 0.38)
			if _au():
				_au().tone(110, 420, 0.4, 0.07, "sawtooth")
		m.giro += dt * 30.0 * (-1.0 if m.esp else 1.0)
		if m.at > (0.28 if fu else 0.38):
			m.alvo = m.fim
			m.pegou = false
		return
	var v := (1180.0 if fu else 1000.0) * dt
	var al: Vector2 = m.alvo
	var n := q.move_toward(al, v)
	m.x = n.x
	m.y = n.y
	m.giro += v / RB * (-1.0 if m.esp else 1.0) * 1.6
	_deixa_rastro(q)
	if live and not m.pegou and Vector2(p.x - n.x, (p.y - n.y) * 1.35).length() < 78.0:
		m.pegou = true
		mon.hit_player(m, FORCA.bola)
	if n.distance_to(al) < 2.0:
		m.quica = int(m.quica) - 1
		mon.player.shake = maxf(mon.player.shake, 0.24)
		mon._snd_slam(0.8)
		if Vfx.current:
			Vfx.current.spawn("bDust", n.x, n.y, 20, {"sc": 1.7, "layer": "sorted"})
			Vfx.current.spawn("bRockfall", n.x, n.y, 0, {"sc": 1.0, "layer": "sorted"})
		m.alvo = null
		if int(m.quica) <= 0:
			m.giro = 0.0
			m.depois = ""
			_vira(p - n)
			_faz("abre")
		else:
			_faz("rola")


# ---------- o descontrole: riscos de jogo da velha ----------
func _comeca_risco() -> void:
	m.crise = int(m.get("crise", 0))
	m.riscos = 3 + int(m.crise)                      # 3, 4, 5 e 6 grades
	m.ng = 0
	m.sub = "vai"
	m.sai = Vector2(m.x, m.y)
	m.tr = 0.0
	mon.main.hud_node.toast("Descontrole! Fique dentro dos quadrados!", true)
	_som("tatu_rugido", -4.0, 1.15)


# as linhas da grade: uma deitada e uma em pé passam sempre por onde o Jin está
func _grade() -> void:
	for n in _linhas:
		_apaga(n)
	_linhas.clear()
	var c := centro()
	var p := _P()
	var lin: Array = []
	for eixo in 2:                                   # 0 deitadas, 1 em pé
		var passo_ := PASSO_Y if eixo == 0 else PASSO_X
		var base := p.y if eixo == 0 else p.x
		var meio := c.y if eixo == 0 else c.x
		var alc := 430.0 if eixo == 0 else 640.0
		var k0 := int(ceil((meio - alc - base) / passo_))
		var k1 := int(floor((meio + alc - base) / passo_))
		var vai := randf() < 0.5
		for k in range(k0, k1 + 1):
			var s := base + k * passo_
			var ab := _alcance(eixo, s, c)
			if ab.is_empty() or ab[0].distance_to(ab[1]) < 260.0:
				continue
			lin.append([ab[0], ab[1]] if vai else [ab[1], ab[0]])
			vai = not vai                            # vai e volta, como quem risca sem levantar o lápis
	var ap: float = _aviso_t()
	for ab in lin:
		_linhas.append({"a": ab[0], "b": ab[1], "no": _linha_no(ab[0], ab[1], ap)})
	if _au():
		_au().tone(180, 720, ap, 0.06, "sawtooth")


func _aviso_t() -> float:
	return maxf(0.56, 1.05 - 0.11 * int(m.ng) - 0.11 * int(m.crise))


# de ponta a ponta da sala, sem entrar na parede nem nos túneis
func _alcance(eixo: int, s: float, c: Vector2) -> Array:
	var u := Vector2.RIGHT if eixo == 0 else Vector2.DOWN
	var m0 := Vector2(c.x, s) if eixo == 0 else Vector2(s, c.y)
	var lim := 660.0 if eixo == 0 else 470.0
	if not _corre_em(m0):
		return []
	var r: Array = []
	for g in [-1.0, 1.0]:
		var q := m0
		while q.distance_to(m0) < lim and _corre_em(q + u * g * 16.0):
			q += u * g * 16.0
		r.append(q)
	return r


func _risca(dt: float, live: bool, p: Vector2) -> void:
	var q := Vector2(m.x, m.y)
	m.tr = float(m.tr) + dt
	m.giro += dt * (34.0 + 10.0 * int(m.ng))
	match str(m.sub):
		"vai":                                       # corre para a borda, girando, enquanto a grade aparece no chão
			if m.fez == 0:
				m.fez = 1
				_grade()
				m.il = 0
				if _linhas.is_empty():
					_fim_risco(p)
					return
			var al: Vector2 = _linhas[0].a
			var n := q.lerp(al, 1.0 - exp(-dt * 9.0))
			m.x = n.x
			m.y = n.y
			m.z = 26.0 * absf(sin(t * 22.0))
			if m.tr >= _aviso_t():
				m.z = 0.0
				m.sub = "corta"
				m.tr = 0.0
				m.pegou = false
		"corta":                                     # rápido demais para seguir com os olhos
			var falta := (3600.0 + 500.0 * int(m.ng) + 400.0 * int(m.crise)) * dt
			while falta > 0.0 and int(m.il) < _linhas.size():
				var l: Dictionary = _linhas[int(m.il)]
				var a := Vector2(m.x, m.y)
				var alvo: Vector2 = l.b
				if not l.get("foi", false):          # pula de uma linha para a outra
					l.foi = true
					a = l.a
					m.pegou = false
					_vira(l.b - l.a)
					if _au():
						_au().hit(0.10, 0.10, 2600, 700, 1.2)
					mon.player.shake = maxf(mon.player.shake, 0.14)
				var n := a.move_toward(alvo, falta)
				falta -= maxf(1.0, a.distance_to(n))
				m.x = n.x
				m.y = n.y
				_deixa_rastro(n)
				var h: Vector2 = Geometry2D.get_closest_point_to_segment(p, a, n)
				var o := p - h
				if live and not m.pegou and absf(o.x) < 46.0 and absf(o.y) < 36.0:
					m.pegou = true
					mon.hit_player(m, FORCA.risco)
				if n.distance_to(alvo) < 1.0:
					_corte(l)
					m.il = int(m.il) + 1
			if int(m.il) >= _linhas.size():
				_linhas.clear()
				m.ng = int(m.ng) + 1
				m.tr = 0.0
				if int(m.ng) >= int(m.riscos):
					_fim_risco(p)
				else:
					m.sub = "vai"
					m.fez = 0


func _fim_risco(p: Vector2) -> void:
	for l in _linhas:
		_apaga(l)
	_linhas.clear()
	m.crise = int(m.crise) + 1
	m.giro = 0.0
	m.z = 0.0
	var q := _perto(centro())
	m.x = q.x
	m.y = q.y
	_estouro(q, 0.8)
	_som("tatu_estrondo", -4.0)
	_vira(p - q)
	m.depois = "tonto"
	_faz("abre")


# ---------- riscos e avisos no chão ----------
func _guarda(n: Node) -> void:
	_nos.append(n)


func _some_no(n: Node) -> void:
	_nos.erase(n)
	if is_instance_valid(n):
		n.queue_free()


func _tex_faixa() -> Texture2D:
	if _faixa == null:                               # vermelho nas beiradas, quase vazio no meio
		var im := Image.create(4, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			var u := absf(y - 31.5) / 31.5
			var al := 0.17 + 0.66 * smoothstep(0.62, 0.86, u)
			al *= 1.0 - smoothstep(0.92, 1.0, u)
			for x in 4:
				im.set_pixel(x, y, Color(1.0, 0.36 + 0.24 * smoothstep(0.62, 0.86, u), 0.16, al))
		_faixa = ImageTexture.create_from_image(im)
	return _faixa


func _tira(a: Vector2, b: Vector2, larg: float) -> Line2D:
	var l := Line2D.new()
	l.points = PackedVector2Array([a, b])
	l.width = larg
	l.texture = _tex_faixa()
	l.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	l.z_index = -8
	Torre._soma(l)
	mon.ysort.add_child(l)
	_guarda(l)
	return l


func _linha_no(a: Vector2, b: Vector2, dura: float) -> Line2D:
	var l := _tira(a, b, 72.0 if absf(a.y - b.y) < 1.0 else 92.0)
	l.modulate.a = 0.0
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 0.85, dura * 0.3)
	tw.tween_property(l, "modulate:a", 0.45, dura * 0.3)
	tw.tween_property(l, "modulate:a", 1.0, dura * 0.4)
	return l


# a linha riscada: clarão dourado que se apaga
func _corte(l: Dictionary) -> void:
	_apaga(l)
	var f := Line2D.new()
	f.points = PackedVector2Array([l.a, l.b])
	f.width = 60.0
	f.default_color = Color(1.0, 0.82, 0.35, 0.85)
	f.z_index = -7
	f.begin_cap_mode = Line2D.LINE_CAP_ROUND
	f.end_cap_mode = Line2D.LINE_CAP_ROUND
	Torre._soma(f)
	mon.ysort.add_child(f)
	_guarda(f)
	var tw := f.create_tween().set_parallel()
	tw.tween_property(f, "width", 4.0, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(f, "modulate:a", 0.0, 0.38)
	tw.chain().tween_callback(_some_no.bind(f))
	if Vfx.current:
		Vfx.current.spawn("bDust", l.b.x, l.b.y, 10, {"sc": 1.2, "layer": "sorted"})


func _apaga(l: Dictionary) -> void:
	if l.no != null and is_instance_valid(l.no):
		_some_no(l.no)
	l.no = null


func _faixa_no(a: Vector2, b: Vector2, dura: float, larg := 104.0) -> void:
	var l := _tira(a, b, larg)
	l.modulate.a = 0.0
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 0.9, dura * 0.5)
	tw.tween_interval(dura * 0.5 + 0.1)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(_some_no.bind(l))


func _fenda(q: Vector2, espera: float) -> void:
	if Vfx.current:
		Vfx.current.spawn("bCrackWarn", q.x, q.y, 0, {"sc": 0.9, "layer": "ground"})
	_fendas.append({"t": espera, "p": q, "r": 40.0})


func _aviso(q: Vector2, r: float, dura: float) -> void:
	if _aro == null:
		_aro = NightLights._radial(128, [[0.0, Color(1, 0.35, 0.12, 0.14)], [0.72, Color(1, 0.35, 0.12, 0.20)], [0.88, Color(1, 0.5, 0.2, 0.45)], [0.94, Color(1, 0.75, 0.4, 0.95)], [1.0, Color(1, 0.5, 0.2, 0)]])
	var s := Sprite2D.new()
	s.texture = _aro
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = q
	s.scale = Vector2(r, r / 1.4) * 2.0 / 128.0
	s.modulate.a = 0.0
	s.z_index = -8
	Torre._soma(s)
	mon.ysort.add_child(s)
	_guarda(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.95, dura)
	tw.tween_property(s, "modulate:a", 0.0, 0.18)
	tw.tween_callback(_some_no.bind(s))


func _clarao(q: Vector2, r: float, dura: float) -> void:
	if _luz == null:
		_luz = NightLights._radial(128, [[0.0, Color(1, 0.95, 0.75, 1)], [0.35, Color(1, 0.78, 0.35, 0.55)], [1.0, Color(1, 0.55, 0.15, 0)]])
	var s := Sprite2D.new()
	s.texture = _luz
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = q
	s.scale = Vector2.ONE * r * 2.0 / 128.0
	s.z_index = 5
	Torre._soma(s)
	mon.ysort.add_child(s)
	_guarda(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, dura)
	tw.tween_callback(_some_no.bind(s))


# sombras douradas da bola, que se apagam
func _deixa_rastro(q: Vector2) -> void:
	if not _rastro.is_empty() and _rastro[-1].distance_to(q) < 58.0:
		return
	_rastro.append(q)
	if _rastro.size() > 6:
		_rastro.pop_front()
	var s := Sprite2D.new()
	s.texture = _spr.texture
	s.region_enabled = true
	s.region_rect = _spr.region_rect
	s.centered = false
	s.offset = _spr.offset
	s.scale = _spr.scale
	s.rotation = _spr.rotation
	s.position = q + _spr.position
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.modulate = Color(1.0, 0.82, 0.45, 0.42)
	s.z_index = -6
	mon.ysort.add_child(s)
	_guarda(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, 0.22)
	tw.tween_callback(_some_no.bind(s))


# o Jin não atravessa o corpo dele
func _empurra(dt: float) -> void:
	if m == null or m.z > 20.0 or m.st in ["nasce", "rola", "risco"] or mon.player.jump_z > 22.0 or mon.player.special:
		return
	var p := _P()
	var o := Vector2((p.x - m.x) / 62.0, (p.y - m.y) / 26.0)
	if o.length() >= 1.0:
		return
	var u := (Vector2(o.x, o.y * 1.6) if o.length() > 0.05 else Vector2(0, 1)).normalized() * 260.0 * dt
	for c in [u, Vector2(signf(u.x + 0.01) * u.length(), 0), Vector2(0, u.length())]:
		if gelo.livre(p.x + c.x, p.y + c.y):
			mon.player.global_position = p + c
			return


# ---------- golpes no chefe ----------
func dano(d: float) -> float:
	if m == null or m.st == "nasce" or m.z > 60.0 or m.st == "risco":
		return 0.0
	if m.st in ["rola", "fecha"]:                    # fechado, a couraça tine
		if _au():
			_au().tone(1700, 1100, 0.14, 0.06, "triangle")
		return d * 0.15
	return d * (1.8 if m.st == "aberto" else 1.0)


func apanhou() -> void:
	m.hurtT = 0.10
	if m.hp <= 0.0:
		return
	var q := int(floor((1.0 - m.hp / m.hpMax) * 5.0))
	if q > int(m.crise) and not m.st in ["fecha", "rola", "risco", "abre", "nasce"]:
		m.crise = q - 1                              # quem tira muita vida de uma vez vai direto para a grade mais difícil
		m.depois = "risco"
		_faz("fecha")


func morre() -> void:
	_venceu = Time.get_unix_time_from_system()
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"t": _venceu}))
	m.z = 0.0
	m.fez = 0
	m.deadT = 0.0
	_fendas.clear()
	for l in _linhas:
		_apaga(l)
	_linhas.clear()
	_som("tatu_rugido", -3.0, 0.78)
	load("res://scripts/nucleos.gd").cai("tatu", mon, Vector2(m.x, m.y))
	if Loot.current:
		Loot.current.derrama(m.x, m.y, (1400 + 24 * Loot.current._nivel()) * int(Levels.forca(Loot.current._nivel())), 26)
		for i in 7:
			Loot.current.drop({"t": m.t, "x": m.x - 150.0 + 50.0 * i, "y": m.y + 40.0 + 12.0 * (i % 2)}, Loot.KEYS[randi() % Loot.KEYS.size()])
		var g = Loot.current.drop({"t": m.t, "x": m.x, "y": m.y + 78.0}, Loot.KEYS[randi() % Loot.KEYS.size()])
		if g:
			g.q = "l"


# fecha-se em bola, treme, racha de luz e estoura
func _morrendo(dt: float) -> void:
	var a: float = m.deadT
	if a > 0.9 and a < 2.2:
		m.giro = sin(a * 60.0) * 0.05 * (a - 0.9)
		mon.player.shake = maxf(mon.player.shake, 0.08 * (a - 0.6))
		if randf() < dt * 16.0:
			_clarao(Vector2(m.x + randf_range(-50, 50), m.y + randf_range(-130, -30)), 110.0, 0.25)
	if m.fez == 0 and a > 2.2:
		m.fez = 1
		_estouro(Vector2(m.x, m.y), 1.15)
		_som("tatu_estrondo", -1.0, 0.85)
		_clarao(Vector2(m.x, m.y - 80.0), 520.0, 0.9)
		if Vfx.current:
			for i in 12:
				Vfx.current.spawn("bShatter", m.x + randf_range(-90, 90), m.y + randf_range(-20, 16), randf_range(10, 130), {"sc": randf_range(1.1, 1.9), "layer": "sorted", "delay": 0.04 * i})
	m.fade = 1.0 if a < 2.2 else maxf(0.01, 1.0 - smoothstep(2.2, 2.4, a))      # só chega a zero no fim: com zero os monstros já o tiram da lista
	if a > 3.0:
		m.fade = 0.0
		mon.main.hud_node.toast("%s foi vencido!" % NOME, true)
		if _g() != null:
			_g().abre_descida()
		some()


# ---------- desenho ----------
# quadro do vídeo do nascimento (24 por segundo, 1,25 vez mais rápido)
func _tv(a: float) -> float:
	return 24.0 + a * 30.0


func _pose() -> String:
	var a: float = m.at
	if m.dead:
		return _em("fecha", maxf(0.0, m.deadT - 0.45) * 0.7) if m.deadT < 0.9 else "c3"
	match str(m.st):
		"rola", "risco":
			return "c3"
		"nasce":
			var v := _tv(a)
			for i in range(_nq.size() - 1, -1, -1):
				if v >= float(_nq[i]):
					return "n%d" % _nq[i]
			return "n%d" % _nq[0]
		"anda":
			if float(m.passo) > 0.0 and not furia():
				return "i%d" % (44 + 4 * (int(fposmod(float(m.passo), 1.0) * 9.0) % 9))
			if float(m.passo) > 0.0:
				return "w%d" % [82, 84, 87, 89, 92, 94, 97, 99][int(fposmod(float(m.passo), 1.0) * 8.0) % 8]
			return "p%d" % [180, 186, 192, 198, 204, 210][int(t * 5.0) % 6]
		"aberto":
			return ["g106", "g120", "g128", "g120"][int(t * 3.2) % 4]
	return _em(str(m.st), a)


func desenha(_dt: float) -> void:
	if m == null or not is_instance_valid(_raiz) or _tx.is_empty():
		return
	m.node.position = Vector2(m.x, m.y)
	if float(m.get("pedra", 0.0)) > 0.0:
		_raiz.modulate = Color(0.78, 0.70, 0.52, m.fade)
		return
	var n := _pose()
	var r: Array = _D.f[n][0 if m.st == "nasce" else int(m.vista)]
	var z := float(m.z)
	_spr.texture = _tx[int(r[0])]
	_spr.region_rect = Rect2(r[1], r[2], r[3], r[4])
	var es := -1.0 if m.esp else 1.0
	_spr.scale = Vector2(E * es, E)
	_spr.rotation = 0.0
	if n == "c3":                                    # gira em volta do meio da bola
		var mc := Vector2(float(r[3]) / 2.0, float(r[4]) / 2.0)
		_spr.offset = -mc
		_spr.position = Vector2(0, -z - (float(r[6]) - mc.y) * E)
		_spr.rotation = float(m.giro)
	else:
		_spr.offset = -Vector2(r[5], r[6])
		_spr.position = Vector2(0, -z)
		if m.st == "aberto":
			_spr.rotation = 0.03 * sin(t * 5.0)
	var raio := 150.0 * (1.0 - 0.45 * clampf(z / 210.0, 0.0, 1.0))
	_somb.scale = Vector2(raio, raio * 0.40) * 1.5 / 64.0
	var c := Color.WHITE
	if m.hurtT > 0.0:
		c = Color(1.6, 1.35, 1.2)
	elif m.st == "risco" or (m.st == "fecha" and str(m.get("depois", "")) == "risco"):
		var pu := 0.5 + 0.5 * sin(t * 26.0)
		c = Color(1.25 + 0.25 * pu, 0.95, 0.70)
	elif furia() and not m.dead:
		c = Color(1.08 + 0.10 * sin(t * 8.0), 0.96, 0.88)
	if m.dead and m.deadT > 0.9:
		var u := clampf((m.deadT - 0.9) / 1.3, 0.0, 1.0)
		c = Color(1.0 + 0.9 * u, 1.0 + 0.8 * u, 1.0 + 0.5 * u)
	c.a = float(m.fade)
	_raiz.modulate = c


# por cima do escuro da caverna
func luz(it: Interior, focos: Array) -> void:
	if m == null or not is_instance_valid(_raiz):
		return
	var cla: Texture2D = it.torre._clara
	var c := Vector2(m.x, m.y - 70.0 - float(m.z))
	var q := 1.0 if m.st == "risco" else (0.7 if furia() else 0.35)
	it._brilho(cla, Vector2(m.x, m.y), 260, 110, Color(1.0, 0.66, 0.24, 0.20 * q * float(m.fade)))
	it._brilho(cla, c, 130, 130, Color(1.0, 0.72, 0.30, 0.16 * q * float(m.fade)))
	focos.append([c, 360.0, 0.85 * float(m.fade)])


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
	var al := float(m.fade) * (smoothstep(3.4, 4.2, float(m.at)) if m.st == "nasce" else 1.0)
	_texto(NOME, Vector2(vs.x / 2.0, by - 8.0), fs, Color(1, 0.93, 0.78, al))
	Monsters.Poderes.selo(_barra, "terra", Vector2(vs.x / 2.0 - _fonte.get_string_size(NOME, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0 - fs, by - 8.0 - fs * 0.34), fs * 0.72, al)
	_mostra += (clampf(m.hp / m.hpMax, 0.0, 1.0) - _mostra) * 0.2
	var ris: bool = m.st == "risco"
	if ris or m.st == "aberto":
		_barra.draw_rect(Rect2(x0 - 7, by - 7, w + 14, bh + 14), Color(1, 0.35 if ris else 0.85, 0.2, (0.22 + 0.12 * sin(t * 12.0)) * al))
	_barra.draw_rect(Rect2(x0 - 4, by - 4, w + 8, bh + 8), Color(0.14, 0.08, 0.04, al))
	_barra.draw_rect(Rect2(x0 - 2, by - 2, w + 4, bh + 4), Color(0.80, 0.60, 0.28, al))
	_barra.draw_rect(Rect2(x0, by, w, bh), Color(0.12, 0.06, 0.04, al))
	var fw := w * _mostra
	if fw > 0.5:
		var f := furia()
		var c0 := Color(1, 0.62, 0.40, al) if f else Color(1, 0.90, 0.55, al)
		var c1 := Color(0.92, 0.26, 0.14, al) if f else Color(0.93, 0.66, 0.16, al)
		var c2 := Color(0.55, 0.10, 0.08, al) if f else Color(0.62, 0.36, 0.08, al)
		_barra.draw_polygon(PackedVector2Array([Vector2(x0, by), Vector2(x0 + fw, by), Vector2(x0 + fw, by + bh * 0.55), Vector2(x0 + fw, by + bh), Vector2(x0, by + bh), Vector2(x0, by + bh * 0.55)]), PackedColorArray([c0, c0, c1, c2, c2, c1]))
	for q in [0.8, 0.6, 0.4, 0.2]:
		_barra.draw_rect(Rect2(x0 + w * q, by, 2, bh), Color(0.14, 0.08, 0.04, 0.8 * al))
	if ris:
		_texto("Descontrole!", Vector2(vs.x / 2.0, by + bh + 20.0), fs - 2, Color(1, 0.55, 0.35, al))
	elif m.st == "aberto":
		_texto("Tonto! Ataque!", Vector2(vs.x / 2.0, by + bh + 20.0), fs - 2, Color(1, 0.95, 0.6, al))


func _texto(s: String, p: Vector2, fs: int, c: Color) -> void:
	var q := Vector2(p.x - _fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0, p.y)
	_barra.draw_string_outline(_fonte, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.10, 0.04, 0.02, 0.85 * c.a))
	_barra.draw_string(_fonte, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
