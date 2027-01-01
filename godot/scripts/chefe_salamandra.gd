extends Node
# Salamandra Cega Gigante: a chefona do 2o andar das Cavernas de Âmbar (cena cenas/salamandra.tscn; arte e vídeos do Samuel, tools/arte_salamandra*.py).
# Ela não enxerga: persegue o ÚLTIMO SOM do Jin. Parado, ele quase some para ela; andar, correr, bater e pisar na água fazem barulho.
# Estados: nasce (entrada), ruge, parada, anda, saliva, bafo, vai (pula até a margem), cauda, desliza, morde, engasga, cansada, morta.

# ============================================================ NÚMEROS PARA AJUSTAR
const NOME := "Salamandra Cega"
const VIDA_MULT := 1.0                 # a vida está em monsters.gd (MON_T.salamandra.hp); aqui é um multiplicador
const VOLTA := 1800.0                  # segundos até ela voltar depois de vencida
const ACORDA_R := 620.0                # distância do centro da sala em que ela acorda

# --- dano de cada golpe (o Tatu Dourado bate de 960 a 1120)
const DANO_SALIVA := 940.0
const DANO_POCA := 420.0
const DANO_BAFO := 760.0
const DANO_FUMACA := 1080.0
const DANO_MORDIDA := 900.0
const DANO_CAUDA := 1100.0             # só para quem está encostado nela na hora da pancada

# --- tempos (segundos)
const AVISO_SALIVA := 0.5
const POCA_DURA := 4.0
const AVISO_BAFO := 0.8
const BAFO_DURA := 2.0                 # quanto tempo a cabeça leva de um lado ao outro
const FUMACA_ESPERA := 1.0
const AVISO_CAUDA := 0.7
const MOLHADO_DURA := 6.0
const AVISO_BOTE := 0.34
const CANSADA_DURA := 2.0
const ENGASGA_DURA := 1.3

# --- recarga: tempo mínimo até usar o mesmo golpe outra vez [1a fase, 2a fase]
const RECARGA := {"saliva": [2.6, 2.0], "bafo": [8.0, 6.5], "cauda": [15.0, 8.5]}
const PAUSA := [0.9, 0.45]             # respiro entre um golpe e outro

# --- velocidades (o Jin anda a uns 150 e corre a uns 250)
const VEL_ANDA := [82.0, 112.0]
const VEL_SALIVA := 520.0
const VEL_BOTE := 900.0

# --- tamanhos
const POCA_R := 66.0
const BAFO_ALCANCE := 430.0
const BAFO_MEIO := 0.23                # metade da abertura do sopro (radianos)
const BAFO_GIRO := 0.80                # quanto a cabeça gira para cada lado
const FUMACA_R := 92.0
const NUVENS := [4, 8]                 # quantas nuvens de fumaça o bafo solta em cada fase
const SALIVAS := [1, 3]                # bolas por cuspida em cada fase
const BOTES := [4, 6]                  # quantos deslizes com mordida em cada fase

# --- o ouvido dela (distância em que ouve cada som)
const OUVE_CORRENDO := 1500.0
const OUVE_ANDANDO := 620.0
const OUVE_PARADO := 150.0             # a respiração, só bem de perto
const OUVE_GOLPE := 2000.0
const ESQUECE := 5.0                   # segundos sem ouvir nada até ela parar e escutar

# --- o que acontece se o Jin acertar ela durante cada estado: multiplicador do dano
const SENTE := {"saliva": 1.0, "bafo": 1.0, "cauda": 1.25, "desliza": 0.5, "morde": 1.3, "cansada": 1.8, "engasga": 1.5}
const GOLPES_ENGASGA := 3              # tantos golpes durante o aviso da saliva ou do bafo e ela engasga
# ============================================================

const SAVE := "user://chefe_salamandra.json"
const ANDAR := "gruta2"
const E := 0.632                       # px da folha -> mundo (340 px de altura = 215)
const BOCA := [Vector2(0, -147), Vector2(73, -141), Vector2(76, -136), Vector2(63, -138), Vector2(0, -146)]      # a boca em cada vista (mundo)
const GARGANTA := [Vector2(0, -176), Vector2(16, -176), Vector2(58, -172), Vector2(40, -190), Vector2(0, -196)]  # px da folha, a partir do pé
const PEITO := [Vector2(0, -140), Vector2(10, -135), Vector2(22, -150), Vector2(0, -160), Vector2(0, -160)]
const PASTA := "res://assets/boss/salamandra/"

var gelo: Gelo
var mon: Monsters
var m = null
var luta := false
var t := 0.0
var cam := Vector2.ZERO
var som := Vector2.ZERO                # onde ela ouviu o último barulho
var som_t := 99.0                      # há quanto tempo
var molhado := 0.0                     # chão molhado: segundos que faltam
var _venceu := 0.0
var _borbulha := -1.0
var _longe := 0.0
var _D: Dictionary
var _F: Dictionary
var _tx: Array = []
var _ef: Texture2D
var _raiz: Node2D
var _spr: Sprite2D
var _somb: Sprite2D
var _mat: ShaderMaterial
var _fonte: Font
var _mostra := 1.0
var _nos: Array = []
var _bolas: Array = []                 # {no, spr, p, z, v, ate}
var _pocas: Array = []                 # {no, p, t, bate}
var _nuvens: Array = []                # {no, spr, p, t}
var _anim: Array = []                  # efeitos de uma vez só: {no, spr, n, t, fps}
var _molhas: Array = []
var _rec := {"saliva": 0.0, "bafo": 0.0, "cauda": 0.0}
var _luzt: Texture2D
@onready var _corpo: Node2D = $Corpo
@onready var _barra: Control = $Tela/Barra


func _ready() -> void:
	mon = gelo.mon
	_D = JSON.parse_string(FileAccess.get_file_as_string("res://data/chefe_salamandra.json"))
	_F = JSON.parse_string(FileAccess.get_file_as_string("res://data/salamandra_efeitos.json"))
	if FileAccess.file_exists(SAVE):
		var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if j is Dictionary:
			_venceu = float(j.get("t", 0.0))
	_fonte = load("res://assets/menu/gaia.woff2")
	_barra.draw.connect(_desenha_barra)


func _toca(n: String, db := -6.0, tom := 1.0) -> void:
	var au := GameAudio.current
	if au and au.sfx_level > 0.0:
		au._play_stream(load("res://assets/sfx/%s.ogg" % n), db, tom)


func _P() -> Vector2:
	return mon.player.global_position


func _g():
	return mon.main.torre.interior.gruta if mon.main.torre else null


func _aqui() -> bool:
	return gelo.sala == ANDAR and _g() != null and _g().s == ANDAR


func centro() -> Vector2:
	var g = _g()
	return g.o() + Vector2(g.d.chefe[0], g.d.chefe[1])


# a lagoa da sala: retângulo em volta dela, no mundo
func lago() -> Rect2:
	var g = _g()
	var c := centro()
	var mel := Rect2(c + Vector2(-300, -420), Vector2(600, 220))
	var d := 1e9
	for l in g._lag:
		var q: Vector2 = g.o() + l.c
		if q.distance_to(c) < d:
			d = q.distance_to(c)
			mel = Rect2(g.o() + l.r.position, l.r.size)
	return mel


func fase() -> int:
	return 1 if m != null and m.hp < m.hpMax * 0.5 else 0


func some() -> void:
	m = null
	luta = false
	_borbulha = -1.0
	_longe = 0.0
	molhado = 0.0
	_barra.visible = false
	for n in _nos:
		if is_instance_valid(n):
			n.queue_free()
	for l in [_nos, _bolas, _pocas, _nuvens, _anim, _molhas]:
		l.clear()
	_tx.clear()                            # a arte só fica na memória durante a luta


# ============================================================ o ouvido
func _escuta(dt: float) -> void:
	som_t += dt
	var pl := mon.player
	var p := _P()
	var d := p.distance_to(Vector2(m.x, m.y))
	var alcance := OUVE_PARADO
	if pl.skill != null or pl.cast != null or pl.dash != null:
		alcance = OUVE_GOLPE
	elif pl.moving:
		alcance = OUVE_CORRENDO if pl.running else OUVE_ANDANDO
		if molhado > 0.0 or _g().raso(p):              # passo na água se ouve de longe
			alcance = OUVE_CORRENDO
	if d < alcance:
		som = p
		som_t = 0.0


# para onde ela ataca: o último som (parado, o Jin pode já estar noutro lugar)
func _alvo() -> Vector2:
	return som


# ============================================================ a cada quadro
func quadro(dt: float, live: bool) -> void:
	t += dt
	if not _aqui():
		cam = Vector2.ZERO
		return
	var quer := Vector2.ZERO
	if _borbulha >= 0.0 or (m != null and m.st == "nasce" and m.at < 2.9):
		quer = (lago().get_center() + Vector2(0, 60) - _P()).limit_length(620.0)
	elif m != null and m.st in ["nasce", "ruge"]:
		quer = (Vector2(m.x, m.y - 90.0) - _P()).limit_length(480.0) * 0.9
	elif m != null and not m.dead:
		quer = ((Vector2(m.x, m.y - 90.0) - _P()) * 0.36).limit_length(150.0)
	cam = cam.lerp(quer, 1.0 - exp(-dt * 3.5))
	_anda_efeitos(dt, live)
	if m == null:
		_acorda(dt, live)
		return
	# o Jin fugiu da sala: ela volta para o fundo do lago, com a vida cheia
	_longe = _longe + dt if _P().distance_to(centro()) > 1500.0 else 0.0
	if _longe > 3.0 and not m.dead:
		mon._free_node(m)
		m.gone = true
		mon.list.erase(m)
		some()
		return
	if not m.dead:
		_escuta(dt)
	if luta:
		_barra.visible = mon.main.hud_node.visible
		_barra.queue_redraw()


func _acorda(dt: float, live: bool) -> void:
	var c := centro()
	var p := _P()
	if _borbulha < 0.0:
		if live and not gelo.pausa and Vector2(p.x - c.x, (p.y - c.y) * 1.2).length() < ACORDA_R and Time.get_unix_time_from_system() - _venceu > VOLTA:
			_borbulha = 0.0
			for k in 9:
				if ResourceLoader.exists(PASTA + "folha_%d.webp" % k):
					ResourceLoader.load_threaded_request(PASTA + "folha_%d.webp" % k)
			for o in mon.list:
				o.recua = true
		return
	var antes := _borbulha
	_borbulha += dt
	if fmod(antes, 0.22) > fmod(_borbulha, 0.22):      # a lagoa borbulha
		var l := lago()
		_anel(l.get_center() + Vector2(randf_range(-0.3, 0.3) * l.size.x, randf_range(-0.2, 0.25) * l.size.y), randf_range(26, 60), 0.9)
		if GameAudio.current:
			GameAudio.current.tone(randf_range(150, 260), randf_range(300, 460), 0.10, 0.05, "sine")
	if _borbulha > 0.9 and _carregou():
		_nasce()


func _carregou() -> bool:
	for k in 9:
		var f := PASTA + "folha_%d.webp" % k
		if ResourceLoader.exists(f) and ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	_tx.clear()
	for k in 9:
		if ResourceLoader.exists(PASTA + "folha_%d.webp" % k):
			_tx.append(load(PASTA + "folha_%d.webp" % k))
	return true


func _nasce() -> void:
	_borbulha = -1.0
	var l := lago()
	m = mon.spawn("salamandra", l.get_center().x, l.end.y - 30.0)
	if m == null or m.is_empty():
		m = null
		return
	m.hpMax = float(m.hpMax) * VIDA_MULT
	m.hp = m.hpMax
	m.born = 1.0
	m.st = "nasce"
	m.at = 0.0
	m.cd = 0.6
	m.fez = 0
	m.vista = 0
	m.esp = false
	m.passo = 0.0
	m.fx = 0.0
	m.fy = 1.0
	m.ult = ""
	m.levou = 0
	m.fase = 0
	som = _P()
	som_t = 0.0
	_mostra = 1.0
	luta = true
	for k in _rec:
		_rec[k] = 0.0
	_rec.cauda = 7.0
	for k in ["spr", "halo", "shadow", "bar", "aura0", "aura1"]:
		if m.has(k):
			m[k].visible = false
	_raiz = _corpo.duplicate()
	_raiz.visible = true
	m.node.add_child(_raiz)
	_somb = _raiz.get_node("Sombra")
	_somb.texture = NightLights._radial(64, [[0.0, Color(0.01, 0.01, 0.04, 0.70)], [0.6, Color(0.01, 0.01, 0.04, 0.46)], [1.0, Color(0.01, 0.01, 0.04, 0)]])
	_spr = _raiz.get_node("Desenho")
	_mat = _spr.material.duplicate()
	_spr.material = _mat


# ============================================================ andar
func _cabe(q: Vector2) -> bool:
	for o in [Vector2(-56, 0), Vector2(56, 0), Vector2(0, -18), Vector2(0, 14)]:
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
	if not _cabe(q):
		var n := (_perto(q) - q).limit_length(maxf(v.length(), 3.0))
		m.x += n.x
		m.y += n.y
		return true
	for c in [v, v.rotated(0.7), v.rotated(-0.7), Vector2(v.x, 0), Vector2(0, v.y), v.rotated(1.4), v.rotated(-1.4)]:      # contorna lagoa e cristal
		if c.length() > 0.01 and _cabe(q + c):
			m.x += c.x
			m.y += c.y
			return true
	return false


func _faz(st: String) -> void:
	m.st = st
	m.at = 0.0
	m.fez = 0
	m.levou = 0
	if _mat:
		_mat.set_shader_parameter("forca", 0.0)
		_mat.set_shader_parameter("tinta", Color(1, 1, 1, 0))


func _vira(v: Vector2) -> void:
	if v.length() < 0.01:
		return
	m.fx = v.x
	m.fy = v.y
	var k := Monsters.dir8(v.x, v.y)                 # 0 N, 1 NE, 2 L, 3 SE, 4 S, 5 SO, 6 O, 7 NO
	m.esp = k >= 5
	m.vista = [4, 3, 2, 1, 0, 1, 2, 3][k]


func boca() -> Vector2:
	var b: Vector2 = BOCA[int(m.vista)]
	return Vector2(-b.x if m.esp else b.x, b.y)


# ============================================================ a máquina de estados
func passo(dt: float, live: bool) -> void:
	var a: float = m.at
	var q := Vector2(m.x, m.y)
	var p := _P()
	var f := fase()
	m.hurtT = maxf(0.0, m.hurtT - dt)
	m.kvx = 0.0
	m.kvy = 0.0
	if m.dead:
		m.deadT += dt
		_morrendo(dt)
		return
	m.barUntil = 0.0
	for k in _rec:
		_rec[k] -= dt
	if f == 1 and int(m.fase) == 0 and m.st in ["anda", "parada", "cansada"]:      # metade da vida: ruge e fica mais brava
		m.fase = 1
		_rec.cauda = 0.0
		_faz("ruge")
		mon.main.hud_node.toast("A Salamandra ficou furiosa!", true)
		return
	match str(m.st):
		"nasce": _entrada(a)
		"ruge":
			if m.fez == 0 and a > 0.25:
				m.fez = 1
				_toca("sal_rugido", -1.0)
			if a > 0.3 and a < 1.7:
				mon.player.shake = maxf(mon.player.shake, 0.16)
			if a > 2.0:
				_faz("anda")
				m.cd = 0.5
		"parada":                                     # perdeu o Jin: para, vira a cabeça e escuta
			if som_t < 0.2:
				_faz("anda")
				m.cd = 0.25
			elif a > 1.6:
				_vira(Vector2(randf_range(-1, 1), randf_range(-0.6, 1)))
				som = _perto(centro() + Vector2(randf_range(-420, 420), randf_range(-60, 240)))      # vai farejar noutro canto
				som_t = ESQUECE - 2.4
				_faz("anda")
				m.cd = 1.2
		"anda": _andando(dt, live, q)
		"saliva": _saliva(a, q)
		"bafo": _bafo(dt, a, q, live)
		"vai": _vai(a)
		"cauda": _cauda(a, q, live)
		"desliza": _desliza(dt, a, q, live)
		"morde": _morde(a, q, p, live)
		"engasga":
			if a > ENGASGA_DURA:
				_volta()
		"cansada":
			if a > CANSADA_DURA:
				_volta()
	_empurra(dt)


func _volta() -> void:
	_faz("anda")
	m.cd = PAUSA[fase()] * randf_range(0.7, 1.2)


func _entrada(a: float) -> void:
	var l := lago()
	var sobe := 2.7                                   # nadando do fundo para cima
	var de := Vector2(l.get_center().x, l.end.y - 24.0)
	var ate := Vector2(l.get_center().x, l.position.y + l.size.y * 0.62)
	var margem := _perto(Vector2(l.get_center().x, l.end.y + 95.0))
	if a < sobe:
		var u := a / sobe
		var q := de.lerp(ate, u) + Vector2(sin(a * 4.2) * 12.0 * u, 0)
		m.x = q.x
		m.y = q.y
		if int(a * 4.0) != int((a - 0.016) * 4.0):
			_anel(q + Vector2(0, -20), 30.0 + 60.0 * u, 0.8)
	elif a < sobe + 0.75:                             # salta para a margem
		var u := (a - sobe) / 0.75
		if m.fez == 0:
			m.fez = 1
			_toca("sal_salto", -2.0)
			for k in 5:
				_solta("coluna", ate + Vector2(-90 + 45 * k, 14.0 * (k % 2)), 1.1 + 0.25 * (2 - absi(k - 2)), 14.0, 0.03 * absi(k - 2))
			mon.player.shake = maxf(mon.player.shake, 0.3)
		var q := ate.lerp(margem, u)
		m.x = q.x
		m.y = q.y
		m.z = 95.0 * sin(PI * u)
	else:
		m.z = 0.0
		if m.fez == 1:
			m.fez = 2
			m.x = margem.x
			m.y = margem.y
			_tomba(margem, 1.0)
			_respingos(margem, 12)
		if a > sobe + 1.9:
			for k in int(_D.nasce):                    # as folhas da entrada saem da memória
				_tx[k] = null
			_faz("ruge")


func _andando(dt: float, live: bool, q: Vector2) -> void:
	m.cd -= dt
	if not live:
		return
	var al := _alvo()
	var v := al - q
	var d := Vector2(v.x, v.y * 1.3).length()
	if som_t > ESQUECE and d < 90.0 or som_t > ESQUECE + 3.0:
		_faz("parada")
		return
	if d > 14.0:
		_vira(v)
	var ve: float = VEL_ANDA[fase()]
	if d > 86.0 and _anda(v.normalized() * ve * dt):
		var ph: float = m.passo
		m.passo += ve * dt / 88.0
		if int(ph * 2.0) != int(m.passo * 2.0):
			mon.player.shake = maxf(mon.player.shake, 0.035)
			_toca("sal_passo", -13.0, randf_range(0.85, 1.0))
			if molhado > 0.0:
				_anel(q, 46.0, 0.5)
	else:
		m.passo = 0.0
	if m.cd <= 0.0 and som_t < 2.2:
		_escolhe(d)


func _escolhe(d: float) -> void:
	var op: Array = []
	if _rec.cauda <= 0.0:
		op.append_array(["cauda", "cauda"] if fase() == 0 else ["cauda", "cauda", "cauda", "cauda"])
	if _rec.bafo <= 0.0 and d < BAFO_ALCANCE:
		op.append_array(["bafo", "bafo"])
	if _rec.saliva <= 0.0 and d > 120.0 and d < 640.0:
		op.append_array(["saliva", "saliva"])
	if d < 130.0:
		op.append_array(["morde", "morde"])
	if op.is_empty():
		return
	var s: String = op.pick_random()
	if s == m.ult and s != "morde":
		s = op.pick_random()
	m.ult = s
	_vira(_alvo() - Vector2(m.x, m.y))
	if _rec.has(s):
		_rec[s] = RECARGA[s][fase()]
	if s == "cauda":
		_faz("vai")
	elif s == "morde":
		m.botes = 0
		_faz("morde")
	else:
		_faz(s)


# ---------- 1. Saliva Ácida ----------
func _saliva(a: float, q: Vector2) -> void:
	var n: int = SALIVAS[fase()]
	if a < AVISO_SALIVA:                              # a cabeça vai para trás e a garganta incha
		_vira(_alvo() - q)
		_incha(GARGANTA, 60.0, 0.52 * smoothstep(0.0, AVISO_SALIVA, a), Color(0.62, 0.92, 0.35, 0.42 * smoothstep(0.1, AVISO_SALIVA, a)))
		return
	_incha(GARGANTA, 62.0, 0.0, Color(1, 1, 1, 0))
	var k: int = m.fez
	if k < n and a > AVISO_SALIVA + 0.26 * k:
		m.fez = k + 1
		if k > 0:
			_vira(_alvo() - q)
		_cospe(_alvo() + Vector2(randf_range(-30, 30), randf_range(-20, 20)) * k)
	if a > AVISO_SALIVA + 0.26 * n + 0.35:
		_volta()


func _cospe(alvo: Vector2) -> void:
	var de := Vector2(m.x, m.y)
	var b := boca()
	var no := Node2D.new()
	var so := Sprite2D.new()
	so.texture = _somb.texture
	so.scale = Vector2(0.75, 0.32)
	no.add_child(so)
	var s := _sprite("saliva", 0)
	s.scale = Vector2(0.86, 0.86)
	no.add_child(s)
	mon.ysort.add_child(no)
	_nos.append(no)
	var p0 := de + Vector2(b.x, 6.0)
	_bolas.append({"no": no, "spr": s, "p0": p0, "ate": alvo, "z0": -b.y, "t": 0.0, "dura": clampf(p0.distance_to(alvo) / VEL_SALIVA, 0.28, 1.1)})
	_toca("sal_bafo", -5.0, 1.45)
	if GameAudio.current:
		GameAudio.current.hit(0.14, 0.12, 900, 260, 1.2)


func _poca(q: Vector2) -> void:
	var no := Node2D.new()
	no.position = q
	no.z_index = -9
	var s := _sprite("poca", randi() % 3)
	s.scale = Vector2(0.1, 0.1)
	s.flip_h = randf() < 0.5
	no.add_child(s)
	mon.ysort.add_child(no)
	_nos.append(no)
	s.create_tween().tween_property(s, "scale", Vector2(0.82, 0.82), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pocas.append({"no": no, "p": q, "t": 0.0, "bolha": 0.2})
	if GameAudio.current:
		GameAudio.current.hit(0.25, 0.10, 3200, 900, 0.8)


# ---------- 2. Bafo Explosivo ----------
func _bafo(dt: float, a: float, q: Vector2, live: bool) -> void:
	if a < AVISO_BAFO:                                # enche o peito de ar
		_vira(_alvo() - q)
		m.mira = (_alvo() - q).angle()
		m.lado = m.get("lado", 1.0)
		_incha(PEITO, 104.0, 0.34 * smoothstep(0.0, AVISO_BAFO, a), Color(0.75, 0.45, 1.0, 0.30 * smoothstep(0.2, AVISO_BAFO, a)))
		if m.fez == 0:
			m.fez = 1
			m.nuv = 0
			m.sopro = 0.0
			_leque(q, m.mira, AVISO_BAFO + 0.1)
			if GameAudio.current:
				GameAudio.current.tone(140, 330, AVISO_BAFO, 0.05, "sine")
		return
	var u := (a - AVISO_BAFO) / BAFO_DURA
	if u >= 1.0:
		m.lado = -float(m.lado)
		_incha(PEITO, 104.0, 0.0, Color(1, 1, 1, 0))
		_volta()
		return
	_incha(PEITO, 104.0, 0.34 * (1.0 - u), Color(0.75, 0.45, 1.0, 0.30 * (1.0 - u)))
	var an: float = m.mira + float(m.lado) * lerpf(-BAFO_GIRO, BAFO_GIRO, smoothstep(0.0, 1.0, u))      # a cabeça gira devagar
	_vira(Vector2.from_angle(an))
	if m.fez == 1:
		m.fez = 2
		_toca("sal_rugido", -7.0, 0.72)
	var de := q + Vector2(boca().x, 4.0)
	m.sopro += dt
	while m.sopro > 0.022:                            # o sopro: novelos que saem da boca e crescem
		m.sopro -= 0.022
		_novelo(de, -boca().y, an + randf_range(-BAFO_MEIO, BAFO_MEIO) * 0.7)
	var quer: int = NUVENS[fase()]
	if int(m.nuv) < quer and u > (float(m.nuv) + 0.5) / quer * 0.94:
		m.nuv = int(m.nuv) + 1
		var c := de + Vector2.from_angle(an + randf_range(-0.12, 0.12)) * Vector2(1, 0.86) * randf_range(150.0, BAFO_ALCANCE * 0.95)
		if not _g().parede(c.x, c.y):
			_fumaca(c)
	var o := _P() - de
	o.y /= 0.86
	if live and u > 0.04 and o.length() < BAFO_ALCANCE and absf(angle_difference(o.angle(), an)) < BAFO_MEIO + 22.0 / maxf(40.0, o.length()):
		mon.hit_player(m, DANO_BAFO)


func _novelo(de: Vector2, z: float, an: float) -> void:
	var s := _sprite("fumaca", randi() % 6)
	s.position = de + Vector2(0, -z)
	s.scale = Vector2(0.26, 0.24)
	s.modulate = Color(1.0, 0.92, 1.0, 0.66)
	s.rotation = randf() * TAU
	s.z_index = 6
	mon.ysort.add_child(s)
	_nos.append(s)
	var fim := de + Vector2.from_angle(an) * Vector2(1, 0.86) * BAFO_ALCANCE * randf_range(0.86, 1.05)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "position", fim + Vector2(0, -26), 0.52).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(s, "scale", Vector2(0.98, 0.86), 0.52)
	tw.tween_property(s, "rotation", s.rotation + randf_range(-1.4, 1.4), 0.52)
	tw.tween_property(s, "modulate:a", 0.0, 0.52).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(_tira_no.bind(s))


func _fumaca(q: Vector2) -> void:
	var no := Node2D.new()
	no.position = q
	var aro := Sprite2D.new()                         # brilha antes de explodir
	aro.texture = _aro_tex()
	aro.scale = Vector2(FUMACA_R, FUMACA_R / 1.4) * 2.0 / 128.0
	aro.z_index = -9
	Torre._soma(aro)
	no.add_child(aro)
	var s := _sprite("fumaca", 0)
	s.position = Vector2(0, -30)
	s.scale = Vector2(0.2, 0.2)
	no.add_child(s)
	mon.ysort.add_child(no)
	_nos.append(no)
	s.create_tween().tween_property(s, "scale", Vector2(0.80, 0.80), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_nuvens.append({"no": no, "spr": s, "aro": aro, "p": q, "t": 0.0})


# ---------- 3. Investida Aquática ----------
# pula para a beira da lagoa, ergue a cauda e bate na água
func _vai(a: float) -> void:
	var l := lago()
	if m.fez == 0:
		m.fez = 1
		m.de = Vector2(m.x, m.y)
		m.ate = _perto(Vector2(clampf(m.x, l.position.x + 60.0, l.end.x - 60.0), l.end.y + 62.0))
		m.dura = clampf(m.de.distance_to(m.ate) / 620.0, 0.12, 0.8)
		_vira(m.ate - m.de)
	var u := clampf(a / float(m.dura), 0.0, 1.0)
	var q: Vector2 = m.de.lerp(m.ate, u)
	m.x = q.x
	m.y = q.y
	m.z = minf(110.0, m.de.distance_to(m.ate) * 0.32) * sin(PI * u)
	if u >= 1.0:
		m.z = 0.0
		if float(m.dura) > 0.25:
			_tomba(q, 0.55)
		_vira(Vector2(signf(_alvo().x - q.x + 0.01) * 0.3, 1.0))      # de costas para a água
		_faz("cauda")


func _cauda(a: float, q: Vector2, live: bool) -> void:
	if m.fez == 0:
		m.fez = 1
		_aviso(q, 135.0, AVISO_CAUDA)
	if m.fez == 1 and a > AVISO_CAUDA + 0.14:
		m.fez = 2
		_toca("sal_cauda", 0.0)
		_tomba(q, 0.8)
		var l := lago()
		for k in 9:
			_solta("coluna", Vector2(lerpf(l.position.x + 40.0, l.end.x - 40.0, k / 8.0), l.position.y + l.size.y * randf_range(0.45, 0.85)), randf_range(1.0, 1.7), 13.0, 0.05 * absf(k - 4.0))
		if live and Vector2(_P().x - q.x, (_P().y - q.y) * 1.4).length() < 135.0:
			mon.hit_player(m, DANO_CAUDA)
		_molha()
		_respingos(centro(), 46, 640.0, 380.0)
	if a > AVISO_CAUDA + 0.62:
		m.botes = BOTES[fase()]
		_faz("desliza")


# molha o chão da sala inteira
func _molha() -> void:
	molhado = MOLHADO_DURA
	som = _P()                                        # a água cai em cima do Jin e ela escuta onde
	som_t = 0.0
	if not _molhas.is_empty():
		return
	var c := centro()
	var g = _g()
	for k in 60:
		if _molhas.size() >= 26:
			break
		var q := c + Vector2(randf_range(-760, 760), randf_range(-260, 430))
		if g.parede(q.x - 50.0, q.y) or g.parede(q.x + 50.0, q.y) or g.parede(q.x, q.y - 24.0) or g.parede(q.x, q.y + 26.0) or g.barra(q.x, q.y) or _molhas.any(func(n): return n.position.distance_to(q) < 105.0):
			continue
		var s := _sprite("agua", k % 3)
		s.position = q
		s.flip_h = k % 2 == 0
		s.scale = Vector2.ONE * randf_range(0.72, 1.25)
		s.modulate = Color(1, 1, 1, 0)
		s.z_index = -10
		mon.ysort.add_child(s)
		_nos.append(s)
		_molhas.append(s)


# rápida como um peixe: mira pelo som, desliza e morde
func _desliza(dt: float, a: float, q: Vector2, live: bool) -> void:
	if m.fez == 0:
		m.fez = 1
		var u := _alvo() - q
		u = u.normalized() if u.length() > 1.0 else Vector2(m.fx, m.fy).normalized()
		m.vai = u
		m.resta = clampf(q.distance_to(_alvo()) + 40.0, 160.0, 760.0)
		_vira(u)
		_faixa(q, q + u * float(m.resta), AVISO_BOTE)
	if a < AVISO_BOTE:
		return
	if m.fez == 1:
		m.fez = 2
		_toca("sal_salto", -9.0, 1.5)
	var v := VEL_BOTE * dt
	var foi := _cabe(q + m.vai * v) or _cabe(q + m.vai * v * 2.5)
	if foi:
		m.x += m.vai.x * v
		m.y += m.vai.y * v
	m.resta = float(m.resta) - v
	m.passo += dt * 3.2
	if int(a * 22.0) != int((a - dt) * 22.0):
		_rastro()
		_anel(q, 52.0, 0.45)
	var d := Vector2(_P().x - m.x, (_P().y - m.y) * 1.35).length()
	if d < 92.0 or float(m.resta) <= 0.0 or not foi:
		_vira(_alvo() - Vector2(m.x, m.y))
		_faz("morde")


func _morde(a: float, q: Vector2, p: Vector2, live: bool) -> void:
	var av := 0.10 if int(m.botes) > 0 else 0.30       # fora da investida a mordida avisa mais
	if m.fez == 0 and a > av:
		m.fez = 1
		_toca("sal_morde", -4.0, randf_range(0.92, 1.1))
		var c := q + Vector2(m.fx, m.fy).normalized() * Vector2(70, 52)
		if live and Vector2(p.x - c.x, (p.y - c.y) * 1.35).length() < 84.0:
			mon.hit_player(m, DANO_MORDIDA)
	if a > av + 0.28:
		var n := int(m.botes)
		if n > 1:
			m.botes = n - 1
			_faz("desliza")
		elif n == 1:
			m.botes = 0
			_faz("cansada")
		else:
			_volta()


# ============================================================ golpes nela
func dano(d: float) -> float:
	if m == null or m.st == "nasce" or m.z > 60.0:
		return 0.0
	return d * float(SENTE.get(str(m.st), 1.0))


func apanhou() -> void:
	m.hurtT = 0.10
	if m.hp <= 0.0:
		return
	som = _P()                                        # quem bate se entrega
	som_t = 0.0
	m.levou = int(m.get("levou", 0)) + 1
	var avisando: bool = (m.st == "saliva" and float(m.at) < AVISO_SALIVA) or (m.st == "bafo" and float(m.at) < AVISO_BAFO)
	if avisando and int(m.levou) >= GOLPES_ENGASGA:
		if m.st == "saliva":                          # a saliva cai no pé dela
			_poca(Vector2(m.x, m.y + 26.0) + boca() * Vector2(0.5, 0.0))
		_faz("engasga")
		mon.main.hud_node.toast("Ela engasgou! Ataque!")
		if GameAudio.current:
			GameAudio.current.tone(300, 90, 0.4, 0.08, "sawtooth")


func morre() -> void:
	_venceu = Time.get_unix_time_from_system()
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"t": _venceu}))
	m.z = 0.0
	m.fez = 0
	m.deadT = 0.0
	molhado = minf(molhado, 0.5)
	_incha(PEITO, 100.0, 0.0, Color(1, 1, 1, 0))
	for l in [_bolas, _nuvens]:
		for b in l:
			_tira_no(b.no)
		l.clear()
	_toca("sal_rugido", -2.0, 0.78)
	load("res://scripts/nucleos.gd").cai("salamandra", mon, Vector2(m.x, m.y))
	if Loot.current:
		var nv: int = Loot.current._nivel()
		Loot.current.derrama(m.x, m.y, (1900 + 30 * nv) * int(Levels.forca(nv)), 30)
		for i in 8:
			Loot.current.drop({"t": m.t, "x": m.x - 170.0 + 48.0 * i, "y": m.y + 44.0 + 12.0 * (i % 2)}, Loot.KEYS[randi() % Loot.KEYS.size()])
		var g = Loot.current.drop({"t": m.t, "x": m.x, "y": m.y + 84.0}, Loot.KEYS[randi() % Loot.KEYS.size()])
		if g:
			g.q = "l"


# cambaleia, tomba e se desfaz em água
func _morrendo(dt: float) -> void:
	var a: float = m.deadT
	if a > 1.0 and a < 2.4 and randf() < dt * 14.0:
		_anel(Vector2(m.x + randf_range(-90, 90), m.y + randf_range(-14, 20)), randf_range(30, 60), 0.7)
	if m.fez == 0 and a > 0.9:
		m.fez = 1
		_tomba(Vector2(m.x, m.y), 1.0)
	elif m.fez == 1 and a > 2.3:
		m.fez = 2
		_toca("sal_salto", -2.0, 0.8)
		for k in 7:
			_solta("coluna", Vector2(m.x - 105 + 35 * k, m.y + 10.0 * (k % 2) - 6.0), 1.0 + 0.2 * (3 - absi(k - 3)), 12.0, 0.04 * absi(k - 3))
		_respingos(Vector2(m.x, m.y), 22)
	m.fade = 1.0 if a < 2.3 else maxf(0.01, 1.0 - smoothstep(2.3, 2.8, a))
	if a > 3.6:
		m.fade = 0.0
		mon.main.hud_node.toast("%s foi vencida!" % NOME, true)
		if _g() != null:
			_g().abre_descida("gruta2")
		some()


# ============================================================ efeitos
func _sprite(n: String, k: int) -> Sprite2D:
	if _ef == null:
		_ef = load(PASTA + "efeitos.webp")
	var s := Sprite2D.new()
	s.texture = _ef
	s.region_enabled = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_quadro_ef(s, n, k)
	return s


func _quadro_ef(s: Sprite2D, n: String, k: int) -> void:
	var f: Array = _F[n]
	var por := int(f[4])
	s.region_rect = Rect2(float(f[0]) + (k % por) * (float(f[2]) + 2.0), float(f[1]) + (k / por) * (float(f[3]) + 2.0), f[2], f[3])


# um efeito que toca uma vez, com o pé no ponto
func _solta(n: String, q: Vector2, sc: float, fps: float, espera := 0.0) -> void:
	var no := Node2D.new()
	no.position = q
	var s := _sprite(n, 0)
	s.scale = Vector2(sc, sc)
	s.position.y = -(float(_F[n][3]) * (0.37 if n == "coluna" else 0.12)) * sc
	s.visible = false
	no.add_child(s)
	mon.ysort.add_child(no)
	_nos.append(no)
	_anim.append({"no": no, "spr": s, "n": n, "t": -espera, "fps": fps})


func _tira_no(n: Node) -> void:
	_nos.erase(n)
	if is_instance_valid(n):
		n.queue_free()


func _anda_efeitos(dt: float, live: bool) -> void:
	var p := _P()
	for i in range(_anim.size() - 1, -1, -1):
		var e: Dictionary = _anim[i]
		e.t += dt
		var k := int(e.t * e.fps)
		e.spr.visible = e.t >= 0.0
		if k >= int(_F[e.n][5]):
			_tira_no(e.no)
			_anim.remove_at(i)
		elif e.t >= 0.0:
			_quadro_ef(e.spr, e.n, k)
	for i in range(_bolas.size() - 1, -1, -1):        # saliva no ar
		var b: Dictionary = _bolas[i]
		b.t += dt
		var u := clampf(b.t / b.dura, 0.0, 1.0)
		var q: Vector2 = b.p0.lerp(b.ate, u)
		var z: float = lerpf(b.z0, 0.0, u * u) + 34.0 * sin(PI * u)
		var ant: Vector2 = b.no.position + b.spr.position
		b.no.position = q
		b.spr.position = Vector2(0, -z)
		var v: Vector2 = q + b.spr.position - ant
		if v.length() > 0.5 and b.t > dt * 1.5:
			b.spr.rotation = v.angle()
		_quadro_ef(b.spr, "saliva", int(t * 14.0) % 6)
		var pegou: bool = live and m != null and z < 70.0 and Vector2(p.x - q.x, (p.y - q.y) * 1.3).length() < 34.0
		if pegou:
			mon.hit_player(m, DANO_SALIVA)
		if u >= 1.0 or pegou or _g().parede(q.x, q.y):
			if not _g().parede(q.x, q.y):
				_poca(q)
			_tira_no(b.no)
			_bolas.remove_at(i)
	for i in range(_pocas.size() - 1, -1, -1):        # poças ácidas
		var c: Dictionary = _pocas[i]
		c.t += dt
		c.bolha -= dt
		if c.bolha <= 0.0 and c.t < POCA_DURA - 0.4:
			c.bolha = randf_range(0.10, 0.28)
			var a := randf() * TAU
			_solta("bolha", c.p + Vector2(cos(a) * 52.0, sin(a) * 26.0) * sqrt(randf()), randf_range(0.7, 1.2), 9.0)
		c.no.modulate.a = 1.0 - smoothstep(POCA_DURA - 0.5, POCA_DURA, c.t)
		if live and m != null and not m.dead and c.t > 0.2 and c.t < POCA_DURA - 0.3 and Vector2(p.x - c.p.x, (p.y - c.p.y) * 1.7).length() < POCA_R:
			mon.hit_player(m, DANO_POCA)
		if c.t >= POCA_DURA:
			_tira_no(c.no)
			_pocas.remove_at(i)
	for i in range(_nuvens.size() - 1, -1, -1):       # fumaça que vai explodir
		var n: Dictionary = _nuvens[i]
		n.t += dt
		var u: float = n.t / FUMACA_ESPERA
		_quadro_ef(n.spr, "fumaca", int(t * 8.0 + i) % 6)
		var pisca := 0.5 + 0.5 * sin(n.t * (10.0 + 26.0 * u))
		n.spr.modulate = Color(1, 1, 1).lerp(Color(1.7, 1.25, 1.7), pisca * u)
		n.aro.modulate.a = 0.25 + 0.75 * u * (0.55 + 0.45 * pisca)
		if u > 0.7:
			n.spr.scale = Vector2.ONE * (0.80 + 0.35 * (u - 0.7) / 0.3)
		if u >= 1.0:
			_solta("estoura", n.p + Vector2(0, 26), 1.05, 18.0)
			mon.player.shake = maxf(mon.player.shake, 0.18)
			if GameAudio.current and GameAudio.current.gate("salfum", 3, 0.05, 0.3):
				GameAudio.current.hit(0.34, 0.22, 420, 60, 1.0, "lowpass")
			if live and m != null and not m.dead and Vector2(p.x - n.p.x, (p.y - n.p.y) * 1.4).length() < FUMACA_R:
				mon.hit_player(m, DANO_FUMACA)
			_tira_no(n.no)
			_nuvens.remove_at(i)
	if molhado > 0.0 or not _molhas.is_empty():       # o chão molhado seca
		molhado -= dt
		for s in _molhas:
			var quer := clampf(molhado / 1.4, 0.0, 1.0) * 0.62
			s.modulate.a = move_toward(s.modulate.a, quer, dt * 1.8)
		if mon.player.moving and molhado > 0.0 and int(t * 5.0) != int((t - dt) * 5.0):
			_anel(p, 30.0, 0.5)
		if molhado <= -0.2:
			for s in _molhas:
				_tira_no(s)
			_molhas.clear()


# anel que se abre na água ou no chão molhado
func _anel(q: Vector2, r: float, dura: float) -> void:
	var s := Sprite2D.new()
	s.texture = _anel_tex()
	s.position = q
	s.scale = Vector2(r, r * 0.5) * 0.5 / 64.0
	s.modulate = Color(0.75, 0.95, 1.0, 0.75)
	s.z_index = -10
	mon.ysort.add_child(s)
	_nos.append(s)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "scale", Vector2(r, r * 0.5) * 2.0 / 64.0, dura).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(s, "modulate:a", 0.0, dura)
	tw.chain().tween_callback(_tira_no.bind(s))


var _ax: Texture2D
func _anel_tex() -> Texture2D:
	if _ax == null:
		_ax = NightLights._radial(128, [[0.0, Color(1, 1, 1, 0)], [0.74, Color(1, 1, 1, 0)], [0.86, Color(1, 1, 1, 0.9)], [0.94, Color(1, 1, 1, 0.55)], [1.0, Color(1, 1, 1, 0)]])
	return _ax


var _arx: Texture2D
func _aro_tex() -> Texture2D:
	if _arx == null:
		_arx = NightLights._radial(128, [[0.0, Color(0.85, 0.35, 1, 0.20)], [0.72, Color(0.85, 0.35, 1, 0.24)], [0.88, Color(0.95, 0.5, 1, 0.5)], [0.94, Color(1, 0.8, 1, 0.95)], [1.0, Color(0.9, 0.5, 1, 0)]])
	return _arx


func _respingos(c: Vector2, n: int, rx := 170.0, ry := 90.0) -> void:
	for k in n:
		var q := c + Vector2(randf_range(-rx, rx), randf_range(-ry, ry))
		var s := _sprite("gota", 0)
		s.position = q + Vector2(randf_range(-20, 20), randf_range(-420, -240))
		s.scale = Vector2.ONE * randf_range(0.8, 1.5)
		s.z_index = 7
		mon.ysort.add_child(s)
		_nos.append(s)
		var d := randf_range(0.32, 0.75)
		var tw := s.create_tween()
		tw.tween_property(s, "position", q, d).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func():
			if is_instance_valid(s):
				_anel(q, randf_range(16, 30), 0.4)
				_tira_no(s))


func _tomba(q: Vector2, f: float) -> void:
	mon.player.shake = maxf(mon.player.shake, 0.42 * f)
	mon._snd_slam(f)
	if Vfx.current:
		Vfx.current.spawn("groundSlam", q.x, q.y, 0, {"sc": 2.0 * f, "layer": "ground", "alpha": 0.85})
		for i in 6:
			Vfx.current.spawn("bDust", q.x + cos(TAU * i / 6.0) * 84.0 * f, q.y + sin(TAU * i / 6.0) * 42.0 * f, 0, {"sc": randf_range(0.9, 1.4), "layer": "sorted", "delay": 0.03 * i})


func _aviso(q: Vector2, r: float, dura: float) -> void:
	var s := Sprite2D.new()
	s.texture = _aro_tex()
	s.position = q
	s.scale = Vector2(r, r / 1.4) * 2.0 / 128.0
	s.modulate = Color(0.55, 1.0, 1.0, 0.0)
	s.z_index = -9
	Torre._soma(s)
	mon.ysort.add_child(s)
	_nos.append(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.95, dura)
	tw.tween_property(s, "modulate:a", 0.0, 0.18)
	tw.tween_callback(_tira_no.bind(s))


# por onde ela vai deslizar
func _faixa(a: Vector2, b: Vector2, dura: float) -> void:
	var l := Line2D.new()
	l.points = PackedVector2Array([a, b])
	l.width = 96.0
	l.default_color = Color(0.35, 0.85, 1.0, 0.30)
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	l.z_index = -9
	l.modulate.a = 0.0
	Torre._soma(l)
	mon.ysort.add_child(l)
	_nos.append(l)
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, dura * 0.6)
	tw.tween_interval(dura * 0.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(_tira_no.bind(l))


# o leque do sopro, enquanto ela enche o peito
func _leque(q: Vector2, an: float, dura: float) -> void:
	var g := Polygon2D.new()
	var pt := PackedVector2Array([Vector2.ZERO])
	for k in 21:
		var u := Vector2.from_angle(an + lerpf(-BAFO_GIRO - BAFO_MEIO, BAFO_GIRO + BAFO_MEIO, k / 20.0))
		pt.append(Vector2(u.x, u.y * 0.86) * BAFO_ALCANCE)
	g.polygon = pt
	var cs := PackedColorArray([Color(0.80, 0.40, 1.0, 0.42)])
	for k in 21:
		cs.append(Color(0.80, 0.40, 1.0, 0.10))
	g.vertex_colors = cs
	g.position = q
	g.modulate.a = 0.0
	g.z_index = -9
	Torre._soma(g)
	mon.ysort.add_child(g)
	_nos.append(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 1.0, dura * 0.8)
	tw.tween_property(g, "modulate:a", 0.0, 0.35)
	tw.tween_callback(_tira_no.bind(g))


# sombras de água que ficam para trás no deslize
func _rastro() -> void:
	var s := _spr.duplicate() as Sprite2D
	s.material = null
	s.position = Vector2(m.x, m.y) + _spr.position
	s.modulate = Color(0.45, 0.85, 1.0, 0.42)
	s.z_index = -8
	mon.ysort.add_child(s)
	_nos.append(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, 0.24)
	tw.tween_callback(_tira_no.bind(s))


func _incha(onde: Array, raio: float, forca: float, cor: Color) -> void:
	if _mat == null or _spr == null:
		return
	var c: Vector2 = onde[int(m.vista)]
	m.incha = [c, raio, forca, cor]


# o Jin não atravessa o corpo dela
func _empurra(dt: float) -> void:
	if m == null or m.z > 20.0 or m.st in ["nasce", "desliza", "vai"] or mon.player.jump_z > 22.0 or mon.player.special:
		return
	var p := _P()
	var o := Vector2((p.x - m.x) / 66.0, (p.y - m.y) / 28.0)
	if o.length() >= 1.0:
		return
	var u := (Vector2(o.x, o.y * 1.6) if o.length() > 0.05 else Vector2(0, 1)).normalized() * 260.0 * dt
	for c in [u, Vector2(signf(u.x + 0.01) * u.length(), 0), Vector2(0, u.length())]:
		if gelo.livre(p.x + c.x, p.y + c.y):
			mon.player.global_position = p + c
			return


# ============================================================ desenho
func _pose() -> String:
	var a: float = m.at
	if m.dead:
		return "s3" if m.deadT < 0.35 else ("c5" if m.deadT < 0.9 else "t0")
	match str(m.st):
		"nasce":
			if a < 2.7:
				return "n%d" % (int(a * 11.0) % 8)
			var v := a - 2.7
			for q in [[0.10, "j0"], [0.20, "j1"], [0.32, "j2"], [0.62, "j3"], [0.75, "j4"], [0.98, "j5"], [1.16, "j6"], [1.34, "j7"]]:
				if v < q[0]:
					return q[1]
			return "j8"
		"ruge":
			return "s0" if a < 0.12 else ("s1" if a < 0.2 else ("s2" if a < 0.28 or a > 1.75 else ("s3" if int(a * 9.0) % 3 != 0 else "s2")))
		"anda":
			if float(m.passo) > 0.0:
				return "w%d" % (int(fposmod(float(m.passo), 1.0) * 8.0) % 8)
			return "p%d" % [0, 1, 2, 1][int(t * 4.0) % 4]
		"parada":
			return "p%d" % [0, 1, 2, 1][int(t * 3.0) % 4]
		"saliva":
			return "s0" if a < AVISO_SALIVA else ("s3" if fposmod(a - AVISO_SALIVA, 0.26) < 0.17 and a < AVISO_SALIVA + 0.26 * int(SALIVAS[fase()]) else "s1")
		"bafo":
			return ("s0" if a < AVISO_BAFO * 0.7 else "s1") if a < AVISO_BAFO else ("s2" if int(m.vista) == 1 else "s3")
		"vai":
			return "r%d" % (int(a * 12.0) % 4)
		"cauda":
			for q in [[0.14, "c0"], [0.28, "c1"], [0.46, "c2"], [AVISO_CAUDA, "c3"], [AVISO_CAUDA + 0.10, "c4"]]:
				if a < q[0]:
					return q[1]
			return "c5"
		"desliza":
			return "r0" if a < AVISO_BOTE else "r%d" % (int(a * 14.0) % 4)
		"morde":
			var av := 0.10 if int(m.botes) > 0 else 0.30
			return "b0" if a < av * 0.6 else ("b1" if a < av else ("b2" if a < av + 0.14 else "b3"))
		"cansada", "engasga":
			return "t%d" % [0, 1, 2, 1][int(t * 4.5) % 4]
	return "p0"


func desenha(_dt: float) -> void:
	if m == null or not is_instance_valid(_raiz) or _tx.is_empty():
		return
	m.node.position = Vector2(m.x, m.y)
	if float(m.get("pedra", 0.0)) > 0.0:
		_raiz.modulate = Color(0.78, 0.70, 0.52, m.fade)
		return
	var n := _pose()
	var soF: bool = n[0] in ["n", "j"]                  # a entrada só existe de frente
	var r = _D.f[n][0 if soF else int(m.vista)]
	if _tx[int(r[0])] == null:
		return
	var es := -1.0 if m.esp and not soF else 1.0
	var z := float(m.z)
	_spr.texture = _tx[int(r[0])]
	_spr.region_rect = Rect2(r[1], r[2], r[3], r[4])
	_spr.offset = -Vector2(r[5], r[6])
	_spr.position = Vector2(0, -z)
	_spr.rotation = 0.0
	var ex := 1.0
	var ey := 1.0
	var fundo := 0.0
	var alfa := float(m.fade)
	m.node.z_index = 0
	match str(m.st):
		"nasce":
			var a: float = m.at
			if a < 2.7:                                # do fundo para a superfície: cresce e clareia
				var u := a / 2.7
				ex = lerpf(0.30, 1.55, u * u * 0.6 + u * 0.4)
				ey = ex
				fundo = lerpf(0.66, 0.10, u)
				alfa = lerpf(0.42, 1.0, smoothstep(0.0, 0.5, u))
				m.node.z_index = -15                    # entre a água e a beirada de pedra
				_spr.position.y += 150.0 * E * ex
			elif a < 3.02:
				var u := (a - 2.7) / 0.32
				ex = lerpf(1.55, 1.7, u)
				ey = ex
				fundo = lerpf(0.10, 0.0, u)
				_spr.position.y += lerpf(150.0 * E * 1.55, 60.0, u)
			else:
				_spr.position.y += 60.0 * (1.0 - clampf((a - 3.02) / 0.3, 0.0, 1.0))
				ex = lerpf(1.10, 1.0, clampf((a - 3.02) / 0.4, 0.0, 1.0))
				ey = ex
		"anda":                                        # ondula em S
			if float(m.passo) > 0.0:
				_spr.rotation = 0.022 * sin(float(m.passo) * TAU)
				_spr.position.x = 3.5 * sin(float(m.passo) * TAU + 0.8)
		"saliva":
			var u: float = clampf(float(m.at) / AVISO_SALIVA, 0.0, 1.0)
			var tr := smoothstep(0.0, 1.0, u) if float(m.at) < AVISO_SALIVA else -0.7 * exp(-(float(m.at) - AVISO_SALIVA) * 9.0)
			_spr.rotation = -0.09 * tr * es * (0.0 if int(m.vista) in [0, 4] else 1.0)
			ey = 1.0 + 0.045 * tr
		"bafo":
			if float(m.at) < AVISO_BAFO:
				var u := smoothstep(0.0, AVISO_BAFO, float(m.at))
				ex = 1.0 + 0.05 * u
				ey = 1.0 + 0.06 * u
			else:
				_spr.position.x = 1.6 * sin(t * 60.0)
		"cansada", "engasga":
			ey = 1.0 + 0.025 * sin(t * 9.0)
			_spr.position.x = (3.0 * sin(t * 38.0) if m.st == "engasga" else 0.0)
	if m.dead and m.deadT > 0.9:
		var u := smoothstep(0.9, 2.6, float(m.deadT))
		ey = 1.0 - 0.45 * u
		ex = 1.0 + 0.10 * u
		fundo = 0.75 * u
	_spr.scale = Vector2(E * es * ex, E * ey)
	var inc: Array = m.get("incha", [Vector2.ZERO, 60.0, 0.0, Color(1, 1, 1, 0)])
	if not m.st in ["saliva", "bafo"]:
		inc = [Vector2.ZERO, 60.0, 0.0, Color(1, 1, 1, 0)]
	_mat.set_shader_parameter("centro", Vector2(float(r[1]) + float(r[5]), float(r[2]) + float(r[6])) + inc[0])
	_mat.set_shader_parameter("raio", inc[1])
	_mat.set_shader_parameter("forca", inc[2])
	_mat.set_shader_parameter("tinta", inc[3])
	_mat.set_shader_parameter("fundo", fundo)
	var raio := 172.0 * (1.0 - 0.45 * clampf(z / 210.0, 0.0, 1.0))
	_somb.visible = m.st != "nasce" or float(m.at) > 2.95
	_somb.scale = Vector2(raio, raio * 0.40) * 1.5 / 64.0
	var c := Color.WHITE
	if m.hurtT > 0.0:
		c = Color(1.5, 1.25, 1.2)
	elif int(m.get("fase", 0)) == 1 and not m.dead:
		c = Color(1.08 + 0.08 * sin(t * 7.0), 0.94, 0.94)
	c.a = alfa
	_raiz.modulate = c


# por cima do escuro da caverna
func luz(it: Interior, focos: Array) -> void:
	var cla: Texture2D = it.torre._clara
	if m != null and is_instance_valid(_raiz):
		var c := Vector2(m.x, m.y - 80.0 - float(m.z))
		it._brilho(cla, Vector2(m.x, m.y), 250, 110, Color(0.85, 0.80, 0.95, 0.10 * float(m.fade)))
		focos.append([c, 380.0, 0.88 * float(m.fade)])
	if _aqui() and (_borbulha >= 0.0 or luta):          # a lagoa e a arena ficam mais claras na luta
		var l := lago()
		it._brilho(cla, l.get_center(), l.size.x * 0.75, l.size.y * 0.95, Color(0.35, 0.85, 1.0, 0.16))
		focos.append([l.get_center(), l.size.x * 0.66, 0.90])
		focos.append([centro(), 620.0, 0.5])
	for b in _bolas:
		var q: Vector2 = b.no.position + b.spr.position
		it._brilho(cla, q, 90, 80, Color(0.60, 1.0, 0.25, 0.45))
		focos.append([q, 120.0, 0.6])
	for c in _pocas:
		it._brilho(cla, c.p, 120, 66, Color(0.55, 1.0, 0.25, 0.26 * c.no.modulate.a))
		focos.append([c.p, 140.0, 0.6 * c.no.modulate.a])
	for n in _nuvens:
		it._brilho(cla, n.p + Vector2(0, -26), 130, 100, Color(0.80, 0.40, 1.0, 0.16 + 0.40 * n.t / FUMACA_ESPERA))
		focos.append([n.p, 170.0, 0.7])
	for e in _anim:
		if e.n == "estoura" and e.t >= 0.0:
			it._brilho(cla, e.no.position + Vector2(0, -40), 240, 190, Color(1.0, 0.70, 1.0, 0.6 * maxf(0.0, 1.0 - e.t * 3.0)))
			focos.append([e.no.position, 230.0, 0.8 * maxf(0.0, 1.0 - e.t * 2.4)])


# ============================================================ barra de vida
func _desenha_barra() -> void:
	if m == null:
		return
	var vs := _barra.size
	var w := minf(vs.x * 0.36, 390.0)
	var fs := int(clampf(vs.x * 0.018, 13.0, 18.0))
	var bh := clampf(vs.x * 0.011, 8.0, 12.0)
	var x0 := (vs.x - w) / 2.0
	var by := vs.y - 34.0 - bh
	var al := float(m.fade) * (smoothstep(2.9, 3.8, float(m.at)) if m.st == "nasce" else 1.0)
	_texto(NOME, Vector2(vs.x / 2.0, by - 8.0), fs, Color(1, 0.90, 0.90, al))
	Monsters.Poderes.selo(_barra, "agua", Vector2(vs.x / 2.0 - _fonte.get_string_size(NOME, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0 - fs, by - 8.0 - fs * 0.34), fs * 0.72, al)
	_mostra += (clampf(m.hp / m.hpMax, 0.0, 1.0) - _mostra) * 0.2
	var hora: bool = m.st in ["cansada", "engasga"]
	if hora:
		_barra.draw_rect(Rect2(x0 - 7, by - 7, w + 14, bh + 14), Color(1, 0.85, 0.4, (0.22 + 0.12 * sin(t * 12.0)) * al))
	_barra.draw_rect(Rect2(x0 - 4, by - 4, w + 8, bh + 8), Color(0.10, 0.05, 0.08, al))
	_barra.draw_rect(Rect2(x0 - 2, by - 2, w + 4, bh + 4), Color(0.72, 0.50, 0.52, al))
	_barra.draw_rect(Rect2(x0, by, w, bh), Color(0.11, 0.05, 0.08, al))
	var fw := w * _mostra
	if fw > 0.5:
		var f := fase() == 1
		var c0 := Color(1, 0.55, 0.50, al) if f else Color(1, 0.86, 0.84, al)
		var c1 := Color(0.88, 0.16, 0.24, al) if f else Color(0.93, 0.50, 0.54, al)
		var c2 := Color(0.46, 0.04, 0.14, al) if f else Color(0.60, 0.20, 0.30, al)
		_barra.draw_polygon(PackedVector2Array([Vector2(x0, by), Vector2(x0 + fw, by), Vector2(x0 + fw, by + bh * 0.55), Vector2(x0 + fw, by + bh), Vector2(x0, by + bh), Vector2(x0, by + bh * 0.55)]), PackedColorArray([c0, c0, c1, c2, c2, c1]))
	_barra.draw_rect(Rect2(x0 + w * 0.5, by, 2, bh), Color(0.12, 0.05, 0.08, 0.85 * al))
	if hora:
		_texto("Cansada! Ataque!" if m.st == "cansada" else "Engasgou! Ataque!", Vector2(vs.x / 2.0, by + bh + 20.0), fs - 2, Color(1, 0.95, 0.6, al))
	elif m.st == "parada" or (m.st == "anda" and som_t > 1.5):
		_texto("Ela perdeu você... não faça barulho", Vector2(vs.x / 2.0, by + bh + 20.0), fs - 2, Color(0.75, 0.92, 1.0, al))


func _texto(s: String, p: Vector2, fs: int, c: Color) -> void:
	var q := Vector2(p.x - _fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0, p.y)
	_barra.draw_string_outline(_fonte, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.08, 0.03, 0.05, 0.85 * c.a))
	_barra.draw_string(_fonte, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
