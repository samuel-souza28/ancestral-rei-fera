extends Node
# Rainha de Cristal: a chefe do 5o andar, Salões de Cristal (arte e vídeos do Samuel, 1/1; tools/arte_rainha.py). Meio mulher, meio aranha, toda de diamante.
# Espera no teto e desce por um fio quando o Jin entra na sala. 1a fase, só com os braços: lanças que chovem, teia que prende, filhas que pulam.
# Com metade da vida junta cacos de diamante num cajado: bate no chão (cristais em círculos) e dispara um raio que bate nas paredes e volta.
# Com pouca vida some em três reflexos: só a verdadeira faz sombra; tocar num reflexo quebra ele, acertar a verdadeira quebra todos.

# ============================================================ NÚMEROS PARA AJUSTAR
const NOME := "Rainha de Cristal"
const VOLTA := 1800.0                  # segundos até ela voltar depois de vencida
const ACORDA_R := 520.0
const DANO_LANCA := 1120.0
const DANO_BATIDA := 1260.0
const DANO_RAIO := 1180.0
const DANO_GARRA := 1060.0
const PAUSA := [1.35, 0.75]
const RECARGA := {"lancas": [6.4, 6.0], "teia": [7.0, 6.0], "crias": [18.0, 16.0], "batida": [0.0, 4.4], "raio": [0.0, 6.0], "garra": [2.6, 2.2]}
const LANCAS := [9, 13]
const LANCA_R := 52.0
const CRIAS_MAX := 3
const VEL := [92.0, 112.0]
const CANSADA := 2.5
const SENTE := {"cansada": 1.7, "chama": 0.5}
const REFLEXO_T := 9.0
# ============================================================
const SAVE := "user://chefe_rainha.json"
const ANDAR := "gruta5"
const E := 0.69
const PASTA := "res://assets/boss/rainha/"
const DE_DIR := [[4, false], [3, false], [2, false], [1, false], [0, false], [1, true], [2, true], [3, true]]      # N NE L SE S SO O NO
const DIAMANTE := [Vector2(-68, -345), Vector2(75, -345), Vector2(213, -342), Vector2(248, -370), Vector2(47, -380)]   # ponta do cajado apontado, por vista

var gelo: Gelo
var mon: Monsters
var m = null
var luta := false
var t := 0.0
var cam := Vector2.ZERO
var _venceu := 0.0
var _D := {}
var _tx := {}
var _corpo: Node2D
var _vira: Node2D
var _fig: Sprite2D
var _brilha: Sprite2D
var _somb: Sprite2D
var _fio: Node2D
var _cetro: Node2D                     # o cajado solto no ar, e os cacos que o formam
var _tcet: Texture2D
var _alt := 900.0                      # altura em que está pendurada
var _tem_cajado := false
var _junta := 0.0                      # 0 a 1: os cacos viram cajado
var _mostra_cetro := 0.0
var _acao := "anda"
var _q := 0.0
var _passo := 0.0
var _dir := 4
var _flash := 0.0
var _longe := 0.0
var _mostra := 1.0
var _rec := {}
var _z0 := 0.0                         # a câmera se afasta um pouco na luta, para os dois caberem inteiros
var _zk := 0.0
var _nos: Array = []
var _lan: Array = []                   # lanças: {p, t, dura, no, foi}
var _raios: Array = []                 # {pts, t, foi}
var _rfx: Node2D
var _copias: Array = []                # reflexos: {no, fig, p, t}
var _fonte: Font
var _barra: Control


func _ready() -> void:
	mon = gelo.mon
	if FileAccess.file_exists(SAVE):
		var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if j is Dictionary:
			_venceu = float(j.get("t", 0.0))
	_fonte = load("res://assets/menu/gaia.woff2")
	var tela := CanvasLayer.new()
	tela.layer = 10
	add_child(tela)
	_barra = Control.new()
	_barra.set_anchors_preset(Control.PRESET_FULL_RECT)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.visible = false
	_barra.draw.connect(_desenha_barra)
	tela.add_child(_barra)
	for k in RECARGA:
		_rec[k] = 0.0


func _toca(n: String, db := -6.0, tom := 1.0) -> void:
	var au := GameAudio.current
	if au and au.sfx_level > 0.0:
		au._play_stream(load("res://assets/sfx/%s.ogg" % n), db, tom)


func _som(d: float, v: float, f0: float, f1: float, q := 1.0, tipo := "lowpass") -> void:
	if GameAudio.current:
		GameAudio.current.hit(d, v, f0, f1, q, tipo)


func _sino(a: float, b: float, s: float, v: float) -> void:
	if GameAudio.current:
		GameAudio.current.tone(a, b, s, v, "triangle")
		GameAudio.current.tone(a * 1.5, b * 1.5, s * 0.8, v * 0.5, "sine")


func _P() -> Vector2:
	return mon.player.global_position


func _g():
	return mon.main.torre.interior.gruta if mon.main.torre else null


func _aqui() -> bool:
	return gelo.sala == ANDAR and _g() != null and _g().s == ANDAR


func centro() -> Vector2:
	var g = _g()
	if g == null or not g.d.has("chefe"):
		return Vector2(-9e6, -9e6)
	return g.o() + Vector2(g.d.chefe[0], g.d.chefe[1])


func fase() -> int:
	return 1 if m != null and _tem_cajado else 0


func _pronto() -> bool:
	return Time.get_unix_time_from_system() - _venceu > VOLTA


func _tira_no(n) -> void:
	_nos.erase(n)
	if is_instance_valid(n):
		n.queue_free()


func some() -> void:
	m = null
	luta = false
	_longe = 0.0
	_tem_cajado = false
	_junta = 0.0
	_mostra_cetro = 0.0
	_flash = 0.0
	_alt = 900.0
	if _barra:
		_barra.visible = false
	for n in _nos:
		if is_instance_valid(n):
			n.queue_free()
	for l in [_nos, _lan, _raios, _copias]:
		l.clear()
	for n in [_corpo, _rfx]:
		if is_instance_valid(n):
			n.queue_free()
	_corpo = null
	_rfx = null
	_tx.clear()
	_tcet = null


# ============================================================ corpo
func _monta() -> void:
	if _D.is_empty():
		_D = JSON.parse_string(FileAccess.get_file_as_string("res://data/chefe_rainha.json"))
	for k in ["anda", "braco", "batida", "giro"]:
		_tx[k] = load(PASTA + k + ".webp")
	_tcet = load(PASTA + "cetro.webp")
	_corpo = Node2D.new()
	_corpo.position = centro()
	_somb = Sprite2D.new()
	_somb.texture = NightLights._radial(64, [[0.0, Color(0.01, 0.02, 0.05, 0.72)], [0.6, Color(0.01, 0.02, 0.05, 0.44)], [1.0, Color(0.01, 0.02, 0.05, 0)]])
	_somb.z_index = -10
	_corpo.add_child(_somb)
	_fio = Node2D.new()
	_fio.draw.connect(func():
		if _alt > 1.0:
			_fio.draw_line(Vector2(0, -_alt - 250.0), Vector2(0, -_alt - 1700.0), Color(0.88, 0.96, 1.0, 0.85), 2.4, true)
			_fio.draw_line(Vector2(3, -_alt - 240.0), Vector2(5, -_alt - 1700.0), Color(0.70, 0.88, 1.0, 0.45), 1.2, true))
	_corpo.add_child(_fio)
	_vira = Node2D.new()
	_corpo.add_child(_vira)
	_fig = _nova_figura(_vira)
	_brilha = _nova_figura(_vira)
	Torre._soma(_brilha)
	_cetro = Node2D.new()
	_cetro.draw.connect(_pinta_cetro)
	_corpo.add_child(_cetro)
	mon.ysort.add_child(_corpo)
	_rfx = Node2D.new()
	_rfx.z_index = 6
	Torre._soma(_rfx)
	_rfx.draw.connect(_pinta_raios)
	mon.ysort.add_child(_rfx)
	_dir = 4
	_acao = "braco"
	_q = 4.0


func _nova_figura(pai: Node2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.region_enabled = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pai.add_child(s)
	return s


func _quadro_em(s: Sprite2D, acao: String, vista: int, q: int) -> void:
	var l: Array = _D[acao][vista]
	var r: Array = l[clampi(q, 0, l.size() - 1)]
	s.texture = _tx[acao]
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	var k := 1.0 / float(_D.k)
	s.scale = Vector2(k, k)
	s.position = Vector2(r[4], r[5]) * k


func _olha(v: Vector2) -> void:
	_dir = Monsters.dir8(v.x, v.y * 1.2)


# o cajado: cacos que giram, se encaixam de baixo para cima e acendem; depois flutua ao lado dela enquanto ela anda
func _pinta_cetro() -> void:
	if _mostra_cetro <= 0.01 or _tcet == null:
		return
	var w := float(_tcet.get_width())
	var h := float(_tcet.get_height())
	var n := 12
	var b := Vector2(0, 0)
	for i in n:
		var u := float(n - 1 - i) / n                # o pé chega primeiro
		var k := smoothstep(u * 0.72, u * 0.72 + 0.28, _junta)
		var y0 := h * i / n
		var a := i * 2.4 + t * 5.0 * (1.0 - k)
		var solto := Vector2(cos(a) * (130.0 + 24.0 * sin(i * 3.1)), sin(a) * 74.0 - 60.0) * (1.0 - k)
		var p := b + Vector2(0, (y0 + h / n * 0.5 - h) * E) + solto
		_cetro.draw_set_transform(p, (1.0 - k) * (a + i), Vector2(E, E) * (0.6 + 0.4 * k))
		_cetro.draw_texture_rect_region(_tcet, Rect2(-w / 2.0, -h / n * 0.5, w, h / n + 0.6), Rect2(0, y0, w, h / n + 0.6), Color(1, 1, 1, _mostra_cetro * smoothstep(0.0, 0.25, _junta * 3.0 - u)))
	_cetro.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ============================================================ a cada quadro
func quadro(dt: float, live: bool) -> void:
	t += dt
	_afasta(dt)
	if not _aqui():
		cam = Vector2.ZERO
		return
	_anda_efeitos(dt, live)
	var c := centro()
	var p := _P()
	if _corpo == null and _pronto() and p.distance_to(c) < 1500.0:
		_monta()
	if _corpo == null:
		cam = cam.lerp(Vector2.ZERO, 1.0 - exp(-dt * 3.5))
		return
	var quer := Vector2.ZERO
	if m != null:
		var v := Vector2(m.x, m.y) - p                # os dois inteiros na tela: da coroa dela ao pé do Jin
		if m.st in ["desce", "chama"] or m.dead:
			quer = (v + Vector2(0, -105)).limit_length(480.0)
		else:
			quer = Vector2(clampf(v.x * 0.45, -230.0, 230.0), clampf((v.y - 265.0) * 0.5 + 42.0, -235.0, 90.0))
	cam = cam.lerp(quer, 1.0 - exp(-dt * 3.2))
	if m == null:
		if live and not gelo.pausa and Vector2(p.x - c.x, (p.y - c.y) * 1.2).length() < ACORDA_R:
			_nasce(c)
		return
	_longe = _longe + dt if p.distance_to(c) > 1500.0 else 0.0
	if _longe > 3.0 and not m.dead:           # o Jin fugiu: ela sobe de volta, com a vida cheia
		_solta_crias()
		mon._free_node(m)
		m.gone = true
		mon.list.erase(m)
		some()
		return
	if luta:
		_barra.visible = mon.main.hud_node.visible
		_barra.queue_redraw()


func _afasta(dt: float) -> void:
	var quer := 1.0 if luta and m != null and _aqui() and not (m.dead and m.deadT > 3.4) else 0.0
	if quer > 0.0 and _z0 <= 0.0:
		_z0 = mon.player._cam.zoom.x
	if _z0 <= 0.0:
		return
	_zk = move_toward(_zk, quer, dt / 1.3)
	mon.main.set_zoom(lerpf(_z0, _z0 * 0.83, smoothstep(0.0, 1.0, _zk)))
	if _zk <= 0.0:
		_z0 = 0.0


func _nasce(c: Vector2) -> void:
	for o in mon.list:
		o.recua = true
	m = mon.spawn("rainhacristal", c.x, c.y)
	if m == null or m.is_empty():
		m = null
		return
	m.born = 1.0
	m.cd = 1.0
	m.ult = ""
	m.fx = 0.0
	m.fy = 1.0
	m.reflexo = false
	_mostra = 1.0
	_alt = 760.0
	luta = true
	for k in _rec:
		_rec[k] = 0.0
	_rec.crias = 9.0
	_rec.teia = 3.0
	for k in ["spr", "halo", "shadow", "bar", "aura0", "aura1"]:
		if m.has(k):
			m[k].visible = false
	_faz("desce")
	_toca("sal_rugido", -5.0, 1.35)
	_sino(1900.0, 700.0, 1.4, 0.06)


func _faz(st: String) -> void:
	m.st = st
	m.at = 0.0
	m.fez = 0


func _volta(pausa := -1.0) -> void:
	_faz("anda")
	m.cd = (PAUSA[fase()] if pausa < 0.0 else pausa) * randf_range(0.8, 1.25)


func _pose(a: String, q: float) -> void:
	_acao = a
	_q = q


# ============================================================ a máquina de estados
func passo(dt: float, live: bool) -> void:
	var a: float = m.at
	var q := Vector2(m.x, m.y)
	var p := _P()
	var v := p - q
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
	if not m.st in ["desce", "chama"]:
		if not _tem_cajado and m.hp < m.hpMax * 0.5 and m.st in ["anda", "cansada"]:
			_faz("chama")
			return
		if _tem_cajado and not m.reflexo and m.hp < m.hpMax * 0.28 and m.st in ["anda", "cansada"]:
			_faz("some")
			return
	match str(m.st):
		"desce":
			_alt = 760.0 * pow(1.0 - clampf(a / 1.7, 0.0, 1.0), 2.2)
			_pose("braco", 5.0 - 1.0 * smoothstep(1.4, 1.7, a))
			_dir = 4
			if m.fez == 0 and a > 1.66:
				m.fez = 1
				_alt = 0.0
				_toca("tatu_estrondo", -5.0, 1.1)
				mon.player.shake = maxf(mon.player.shake, 0.4)
				_cacos(q, 7, 90.0)
				mon.main.hud_node.toast("Rainha de Cristal: Quem pisa na minha teia... fica nela.", true)
			if a > 1.7:
				_pose("braco", minf(9.0, 6.0 + (a - 1.7) * 7.0))
			if a > 2.7:
				_volta(0.5)
		"anda": _andando(a, q, v, dt, live)
		"garra": _garra(a, q, v, live)
		"lancas": _lancas(a, q, v)
		"teia": _teia(a, q, v)
		"crias": _crias_faz(a, q, v)
		"chama": _chama(a, q)
		"batida": _batida(a, q, v, live)
		"raio": _raio(a, q, v)
		"some": _some_reflexo(a, q)
		"cansada":
			if _tem_cajado:
				_pose("batida", 7.0 + 0.9 * sin(t * 2.4))
			else:
				_pose("braco", 8.0 + 0.9 * sin(t * 2.4))
			if a > CANSADA:
				_volta(0.3)


func _dentro(p: Vector2) -> bool:
	var c := centro()
	return Vector2((p.x - c.x) / 700.0, (p.y - c.y) / 430.0).length() < 1.0 and gelo.livre(p.x, p.y) and gelo.livre(p.x - 50.0, p.y) and gelo.livre(p.x + 50.0, p.y)


func _andando(a: float, q: Vector2, v: Vector2, dt: float, live: bool) -> void:
	var d := Vector2(v.x, v.y * 1.8).length()      # de frente ela chega mais perto: cabe inteira na tela
	_olha(v)
	m.cd -= dt
	var u := v.normalized()
	var lado := u.orthogonal() * (1.0 if fposmod(t * 0.13, 1.0) < 0.5 else -1.0)
	var vai: Vector2 = (u * clampf((d - 225.0) / 90.0, -1.0, 1.0) + lado * 0.55).normalized() * VEL[fase()]
	var w: Vector2 = vai * dt
	var andou := false
	for z in [w, Vector2(w.x, 0), Vector2(0, w.y), (centro() - q).normalized() * w.length()]:
		if _dentro(q + z):
			m.x += z.x
			m.y += z.y
			andou = z != Vector2.ZERO
			break
	if andou:
		_passo += VEL[fase()] * dt / 150.0 * (1.0 if vai.dot(u) > -20.0 else -1.0)
	_pose("anda", fposmod(_passo, 1.0) * 10.0)
	if live and m.cd <= 0.0:
		_escolhe(d)


func _escolhe(d: float) -> void:
	var op: Array = []
	if d < 130.0 and _rec.garra <= 0.0:
		op.append_array(["garra", "garra", "garra"])
	if _rec.lancas <= 0.0:
		op.append_array(["lancas", "lancas"])
	if _rec.teia <= 0.0 and d > 120.0 and mon.salao._imune <= 0.0:
		op.append_array(["teia", "teia"])
	if _rec.crias <= 0.0 and _crias().size() < 2:
		op.append_array(["crias", "crias"])
	if _tem_cajado:
		if _rec.batida <= 0.0:
			op.append_array(["batida", "batida", "batida"])
		if _rec.raio <= 0.0:
			op.append_array(["raio", "raio", "raio"])
	if op.is_empty():
		return
	var s: String = op.pick_random()
	if s == m.ult:
		s = op.pick_random()
	m.ult = s
	_rec[s] = RECARGA[s][fase()]
	_faz(s)


# quadros do golpe dos braços: 0-3 recolhe, 4-5 no alto, 6-7 joga, 8-9 volta
func _bracos(a: float, arma: float, segura: float) -> float:
	if a < arma:
		return 4.0 * a / arma
	if a < arma + segura:
		return 4.0 + 1.4 * sin((a - arma) * 9.0) * 0.5 + 0.5
	return minf(9.0, 6.0 + (a - arma - segura) * 12.0)


# ---------- de perto: abre os braços de uma vez ----------
func _garra(a: float, q: Vector2, v: Vector2, live: bool) -> void:
	_pose("braco", _bracos(a, 0.34, 0.08))
	if m.fez == 0 and a > 0.46:
		m.fez = 1
		mon._snd_claw(0.9)
		_toca("tatu_estrondo", -10.0, 1.5)
		mon.player.shake = maxf(mon.player.shake, 0.22)
		if Vfx.current:
			Vfx.current.spawn("geloAnel", q.x, q.y, 0, {"sc": 2.4, "layer": "ground", "alpha": 0.7})
		if live and Vector2(v.x, v.y * 1.4).length() < 158.0:
			mon.hit_player(m, DANO_GARRA)
	if a > 1.0:
		_volta()


# ---------- 1. Chuva de lanças ----------
func _lancas(a: float, q: Vector2, v: Vector2) -> void:
	_pose("braco" if not _tem_cajado else "braco", _bracos(a, 0.50, 0.75))
	_olha(v)
	if m.fez == 0 and a > 0.36:
		m.fez = 1
		_sino(900.0, 2200.0, 0.8, 0.07)
		var n: int = LANCAS[fase()]
		var p := _P()
		for k in n:
			var w := p
			if k == 0 and mon.player.get("velocity") is Vector2:
				w = p + (mon.player.velocity as Vector2).limit_length(260.0) * 0.5
			elif k > 0:
				var an := TAU * k * 0.381966 + t
				w = p + Vector2(cos(an), sin(an) * 0.72) * (64.0 + 240.0 * sqrt(float(k) / n))
			if _g().parede(w.x, w.y):
				continue
			_lanca(w, 0.85 + 0.075 * k)
	if a > 1.9:
		_faz("cansada") if randf() < 0.45 else _volta()


func _lanca(p: Vector2, espera: float) -> void:
	var no := Node2D.new()
	no.position = p
	mon.ysort.add_child(no)
	_nos.append(no)
	var l := {"p": p, "t": -espera, "e0": espera, "no": no, "foi": false, "f": randf_range(-0.10, 0.10), "h": randf_range(118.0, 150.0)}
	no.draw.connect(_pinta_lanca.bind(l))
	_lan.append(l)


func _pinta_lanca(l: Dictionary) -> void:
	var no: Node2D = l.no
	var a: float = l.t
	var av := 1.0 - clampf(-a / float(l.e0), 0.0, 1.0)
	if a < 0.0:                                   # o lugar da queda acende e se fecha
		no.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.62))
		no.draw_circle(Vector2.ZERO, LANCA_R * (0.3 + 0.7 * minf(1.0, av * 2.2)), Color(0.45, 0.80, 1.0, 0.16 + 0.14 * av), true, -1.0, true)
		no.draw_arc(Vector2.ZERO, LANCA_R, 0, TAU, 40, Color(0.80, 0.95, 1.0, 0.35 + 0.45 * av), 1.8, true)
		no.draw_arc(Vector2.ZERO, LANCA_R * (1.0 - 0.9 * av), 0, TAU, 32, Color(1, 1, 1, 0.5 * av), 1.4, true)
	var z := 0.0
	if a < 0.0:
		if a < -0.20:
			return
		z = 620.0 * (-a / 0.20)
	var fim := 1.0 - smoothstep(0.75, 1.0, a)
	var h: float = l.h
	var tr := (sin(a * 70.0) * 0.05 * exp(-a * 9.0)) if a > 0.0 else 0.0
	no.draw_set_transform(Vector2(0, -z + 8.0), float(l.f) + tr, Vector2(1, 1))
	var w := h * 0.135
	var c := [Vector2(0, 0), Vector2(-w, -h * 0.34), Vector2(-w * 0.72, -h * 0.86), Vector2(0, -h), Vector2(w * 0.78, -h * 0.84), Vector2(w, -h * 0.30), Vector2(-w * 0.12, -h * 0.36), Vector2(w * 0.05, -h * 0.84)]
	no.draw_colored_polygon(PackedVector2Array([c[0], c[1], c[2], c[7], c[6]]), Color(0.62, 0.86, 1.0, fim))
	no.draw_colored_polygon(PackedVector2Array([c[0], c[6], c[7], c[4], c[5]]), Color(0.26, 0.52, 0.86, fim))
	no.draw_colored_polygon(PackedVector2Array([c[2], c[3], c[7]]), Color(0.97, 1.0, 1.0, fim))
	no.draw_colored_polygon(PackedVector2Array([c[7], c[3], c[4]]), Color(0.52, 0.80, 1.0, fim))
	no.draw_polyline(PackedVector2Array([c[0], c[1], c[2], c[3], c[4], c[5], c[0]]), Color(0.10, 0.20, 0.42, 0.9 * fim), 1.6, true)
	no.draw_polyline(PackedVector2Array([c[0], c[6], c[7], c[3]]), Color(1, 1, 1, 0.75 * fim), 1.3, true)
	if z > 0.0:
		no.draw_line(Vector2(0, -h), Vector2(0, -h - 170.0), Color(0.8, 0.95, 1.0, 0.35), 5.0, true)


# ---------- 2. Teias em leque ----------
func _teia(a: float, q: Vector2, v: Vector2) -> void:
	_pose("braco", _bracos(a, 0.44, 0.22))
	if a < 0.5:
		_olha(v)
	if m.fez == 0 and a > 0.70:
		m.fez = 1
		m.fx = v.x
		m.fy = v.y
		mon.salao._teia(m, _P())
		if fase() == 1:
			for g in [-0.5, 0.5]:
				mon.salao._teia(m, q + v.rotated(g))
	if a > 1.35:
		_volta(0.25)


# ---------- 3. As filhas descem por fios ----------
func _crias() -> Array:
	return mon.list.filter(func(o): return o.get("cria", false) and not o.dead)


func _solta_crias() -> void:
	for o in mon.list:
		if o.get("cria", false):
			o.recua = true


func _crias_faz(a: float, q: Vector2, v: Vector2) -> void:
	_pose("braco", _bracos(a, 0.5, 0.6))
	_olha(v)
	if m.fez == 0 and a > 0.5:
		m.fez = 1
		_toca("sal_rugido", -8.0, 1.5)
		for k in mini(2 + fase(), CRIAS_MAX - _crias().size()):
			for tenta in 14:
				var an := randf() * TAU
				var w := _P() + Vector2(cos(an) * randf_range(190, 290), sin(an) * randf_range(130, 200))
				if gelo.livre(w.x, w.y) and _dentro(w):
					var o: Dictionary = gelo._poe("cr_saltadora", w)
					if o.is_empty():
						break
					o.cria = true
					o.prov = 60.0
					o.born = 1.0
					o.z = 380.0 + 60.0 * k
					o.rec = 1.4 + 0.5 * k
					o.fio = true
					break
	if a > 1.7:
		_volta()


# ---------- metade da vida: os cacos viram o cajado ----------
func _chama(a: float, q: Vector2) -> void:
	_dir = 4
	_pose("braco", 4.0 * smoothstep(0.0, 0.5, a) if a < 2.0 else 5.0)
	_mostra_cetro = smoothstep(0.1, 0.6, a)
	_junta = smoothstep(0.3, 2.1, a)
	_cetro.position = Vector2(-86, -18.0 * (1.0 - smoothstep(1.9, 2.3, a)) - 6.0)
	if m.fez == 0:
		m.fez = 1
		_solta_crias()
		_sino(500.0, 1800.0, 2.0, 0.07)
	elif m.fez == 1 and a > 2.15:
		m.fez = 2
		_tem_cajado = true
		_flash = 1.0
		_toca("tatu_estrondo", -3.0, 0.9)
		_sino(2600.0, 1300.0, 1.2, 0.09)
		mon.player.shake = maxf(mon.player.shake, 0.5)
		_cacos(q + Vector2(-86, 0), 9, 110.0)
		gelo._pisca(q + Vector2(-86, 2), Vector2(0, -285.0), 9.0, 0.7, 1.0)
		mon.main.hud_node.toast("Rainha de Cristal: Chega de brincar.", true)
	if a > 3.0:
		_rec.batida = 0.0
		_rec.raio = 3.0
		_volta(0.1)


# ---------- 4. Cajado no chão: cristais em círculos, do centro para fora ----------
func _batida(a: float, q: Vector2, v: Vector2, live: bool) -> void:
	var vezes := 2 if m.hp < m.hpMax * 0.28 else 1
	var c := fmod(a, 1.25)
	var n := int(a / 1.25)
	if n >= vezes:
		_pose("batida", 9.0)
		if a > vezes * 1.25 + 0.15:
			_faz("cansada")
		return
	var s := 3.0 * c / 0.42 if c < 0.42 else (3.0 if c < 0.66 else minf(9.0, 4.0 + (c - 0.66) * 11.0))
	_pose("batida", s)
	if c < 0.5:
		_olha(v)
	if m.fez == n and c > 0.84:
		m.fez = n + 1
		_toca("tatu_estrondo", -1.0, 1.0)
		_sino(1500.0, 500.0, 0.7, 0.07)
		mon.player.shake = maxf(mon.player.shake, 0.45)
		if Vfx.current:
			Vfx.current.spawn("groundSlam", q.x, q.y + 4.0, 0, {"sc": 1.7, "layer": "ground", "alpha": 1.0})
		if live and Vector2(v.x, v.y * 1.4).length() < 118.0 and mon.player.jump_z < 46.0:
			mon.hit_player(m, DANO_BATIDA)
		for r in 5:                                 # cada anel tem uma falha por onde passar; pular também serve
			var raio := 150.0 + 84.0 * r
			var k := 7 + 3 * r
			var falha := randf() * TAU
			for i in k:
				var an := TAU * i / k + r * 0.4 + n * 0.3
				if absf(angle_difference(an, falha)) < 0.42:
					continue
				var w := q + Vector2(cos(an) * raio, sin(an) * raio * 0.70)
				if gelo.livre(w.x, w.y):
					gelo._marca(w, 0.34 + 0.27 * r, 33.0, m, 0.62 + 0.03 * r)


# ---------- 5. Raio de diamante: bate nas paredes e volta ----------
func _raio(a: float, q: Vector2, v: Vector2) -> void:
	var g := 11.0
	if a < 0.75:
		g = 9.0 * a / 0.75
	elif a < 2.30:
		g = 9.5
	else:
		g = 10.0 + (a - 2.3) * 5.0
	_pose("giro", minf(12.0, g))
	if a < 0.55:
		_olha(v)
	if m.fez == 0 and a > 0.72:
		m.fez = 1
		_olha(v)
		_sino(700.0, 2900.0, 0.8, 0.06)
		var an := (_P() + Vector2(0, 0) - q).angle()
		for d in ([0.0] if m.hp > m.hpMax * 0.28 else [-0.22, 0.22]):
			_raios.append({"pts": _caminho(q, an + d, 4), "t": -0.80, "foi": false})
	if m.fez == 1 and a > 1.52:
		m.fez = 2
		_flash = 0.45
		_toca("sal_cauda", -3.0, 1.5)
		_sino(3000.0, 1500.0, 0.7, 0.10)
		mon.player.shake = maxf(mon.player.shake, 0.30)
	if a > 2.75:
		_faz("cansada") if randf() < 0.6 else _volta()


func _caminho(q: Vector2, an: float, vezes: int) -> PackedVector2Array:
	var g = _g()
	var u := Vector2.from_angle(an)
	var p := q + u * 62.0
	var pts := PackedVector2Array([p])
	for b in vezes:
		var anda := 0.0
		while anda < 1300.0 and not g.parede(p.x + u.x * 10.0, p.y + u.y * 10.0):
			p += u * 10.0
			anda += 10.0
		pts.append(p)
		if anda >= 1300.0:
			break
		var bx: bool = g.parede(p.x + signf(u.x) * 14.0, p.y)
		var by: bool = g.parede(p.x, p.y + signf(u.y) * 14.0)
		if bx or not by:
			u.x = -u.x
		if by or not bx:
			u.y = -u.y
	return pts


func _pinta_raios() -> void:
	for r in _raios:
		var pts: PackedVector2Array = r.pts
		var l := PackedVector2Array()
		var tip := _ponta()
		var u := (pts[1] - pts[0]).normalized()       # sai do diamante e mergulha em curva até o chão
		var ini: Vector2 = pts[0] + u * minf(90.0, pts[0].distance_to(pts[1]) * 0.5) + Vector2(0, -42)
		var mei := Vector2(tip.x + u.x * 90.0, lerpf(tip.y, ini.y, 0.25))
		for k in 9:
			var w := k / 9.0
			l.append(tip.lerp(mei, w).lerp(mei.lerp(ini, w), w))
		l.append(ini)
		for p in pts.slice(1):
			l.append(p + Vector2(0, -42))
		if r.t < 0.0:
			var k: float = 1.0 + r.t / 0.8
			_rfx.draw_polyline(l, Color(0.45, 0.80, 1.0, 0.20 + 0.45 * k), 1.5 + 1.5 * k, true)
			for i in range(10, l.size()):
				_estrela(l[i], 9.0 + 8.0 * k, 0.5 * k)
		else:
			var f: float = smoothstep(0.0, 0.05, r.t) * (1.0 - smoothstep(0.62, 0.80, r.t))
			var tr := 1.0 + 0.16 * sin(t * 71.0)
			for z in [[46.0, Color(0.16, 0.42, 1.0, 0.16)], [26.0, Color(0.30, 0.66, 1.0, 0.34)], [13.0, Color(0.66, 0.92, 1.0, 0.75)], [5.0, Color(1, 1, 1, 1)]]:
				_rfx.draw_polyline(l, Color(z[1], z[1].a * f), z[0] * tr * (0.3 + 0.7 * f), true)
			for i in l.size():
				if i == 0 or i > 9:
					_estrela(l[i], (46.0 if i > 0 else 64.0) * tr, f)
			for i in range(1, l.size()):                # brilhos que correm pelo raio
				var d: float = l[i - 1].distance_to(l[i])
				var s := fmod(t * 900.0, 130.0)
				while s < d:
					_estrela(l[i - 1].lerp(l[i], s / d) + Vector2(0, sin(s * 0.3 + t * 30.0) * 7.0), 11.0, 0.8 * f)
					s += 130.0


func _estrela(p: Vector2, r: float, a: float) -> void:
	for v in [Vector2(r, 0), Vector2(0, r), Vector2(r, r) * 0.42, Vector2(r, -r) * 0.42]:
		_rfx.draw_line(p - v, p + v, Color(0.85, 0.96, 1.0, a), 2.0, true)


func _ponta() -> Vector2:
	var q: Array = DE_DIR[_dir]
	var d: Vector2 = DIAMANTE[q[0]] * E
	return _corpo.position + Vector2(-d.x if q[1] else d.x, d.y)


# ---------- 6. Três reflexos ----------
func _some_reflexo(a: float, q: Vector2) -> void:
	_pose("giro", minf(8.0, a * 12.0))
	if m.fez == 0 and a > 0.7:
		m.fez = 1
		m.reflexo = true
		_flash = 1.0
		_sino(3200.0, 900.0, 1.2, 0.09)
		_cacos(q, 9, 120.0)
		var c := centro()
		var lug: Array = []
		var g0 := randf() * TAU
		for k in 3:
			for w in 12:
				var an := g0 + TAU * k / 3.0 + w * 0.3
				var z := c + Vector2(cos(an) * 330.0, sin(an) * 190.0) * (1.0 - 0.04 * w)
				if _dentro(z) and z.distance_to(_P()) > 120.0:
					lug.append(z)
					break
		if lug.size() > 0:
			var eu: int = randi() % lug.size()
			for k in lug.size():
				_cacos(lug[k], 4, 60.0)
				if k == eu:
					m.x = lug[k].x
					m.y = lug[k].y
				else:
					_copia(lug[k])
			mon.main.hud_node.toast("Três rainhas... Mas só uma faz sombra no chão.", true)
	if a > 1.1:
		_volta(0.5)


func _copia(p: Vector2) -> void:
	var no := Node2D.new()
	no.position = p
	var vi := Node2D.new()
	no.add_child(vi)
	var f := _nova_figura(vi)
	mon.ysort.add_child(no)
	_nos.append(no)
	_copias.append({"no": no, "vi": vi, "f": f, "p": p, "t": 0.0})


func _quebra_copia(c: Dictionary) -> void:
	_cacos(c.p, 7, 80.0)
	gelo._som_quebra(0.9)
	gelo._pisca(c.p, Vector2(0, -120), 6.0, 0.5, 0.9)
	_tira_no(c.no)
	_copias.erase(c)


func _cacos(p: Vector2, n: int, r: float) -> void:
	mon.salao.lascas(p, n * 4, r, 60.0, 1.5)
	gelo._som_quebra(0.8)


# ============================================================ golpes nela
func dano(d: float) -> float:
	if m == null or m.st == "desce":
		return 0.0
	return d * float(SENTE.get(str(m.st), 1.0))


func apanhou() -> void:
	m.hurtT = 0.10
	_flash = maxf(_flash, 0.35)
	for c in _copias.duplicate():
		_quebra_copia(c)
	if Vfx.current:
		mon.salao.lascas(Vector2(m.x + randf_range(-30, 30), m.y), 6, 12.0, float(randf_range(60, 150)), 0.7)


func morre() -> void:
	_venceu = Time.get_unix_time_from_system()
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"t": _venceu}))
	m.fez = 0
	m.deadT = 0.0
	_solta_crias()
	for l in _lan:
		_tira_no(l.no)
	_lan.clear()
	_raios.clear()
	for c in _copias.duplicate():
		_quebra_copia(c)
	_toca("sal_rugido", -2.0, 1.2)
	load("res://scripts/nucleos.gd").cai("aranha", mon, Vector2(m.x, m.y))
	if Loot.current:
		var nv: int = Loot.current._nivel()
		Loot.current.derrama(m.x, m.y + 60.0, (3200 + 44 * nv) * int(Levels.forca(nv)), 34)
		for i in 10:
			Loot.current.drop({"t": m.t, "x": m.x - 210.0 + 46.0 * i, "y": m.y + 84.0 + 12.0 * (i % 2)}, Loot.KEYS[randi() % Loot.KEYS.size()])
		var g = Loot.current.drop({"t": m.t, "x": m.x, "y": m.y + 124.0}, Loot.KEYS[randi() % Loot.KEYS.size()])
		if g:
			g.q = "l"


# as facetas racham em luz, uma a uma; ela ergue os braços e estoura em mil diamantes
func _morrendo(dt: float) -> void:
	var a: float = m.deadT
	_dir = 4
	_pose("braco", minf(5.0, a * 2.4))
	_mostra_cetro = maxf(0.0, _mostra_cetro - dt * 1.4)
	_flash = 0.25 + 0.75 * smoothstep(0.6, 2.4, a) * (0.7 + 0.3 * sin(a * 31.0)) if a < 2.5 else maxf(0.0, _flash - dt * 2.0)
	if a < 2.4 and randf() < dt * (5.0 + 12.0 * a):
		if Vfx.current:
			mon.salao.lascas(Vector2(m.x + randf_range(-90, 90), m.y + randf_range(-6, 10)), 6, 12.0, float(randf_range(20, 230)), randf_range(0.7, 1.2))
		gelo._som_quebra(0.35)
	if m.fez == 0 and a > 2.45:
		m.fez = 1
		_toca("tatu_estrondo", 0.0, 0.8)
		_sino(3400.0, 500.0, 2.2, 0.11)
		mon.player.shake = maxf(mon.player.shake, 0.7)
		_cacos(Vector2(m.x, m.y), 22, 130.0)
		gelo._pisca(Vector2(m.x, m.y), Vector2(0, -130.0), 16.0, 1.1, 1.0)
		_corpo.visible = false
	if a > 4.4:
		m.fade = 0.0
		mon.main.hud_node.toast("%s foi vencida!" % NOME, true)
		some()
	else:
		m.fade = 1.0


# ============================================================ desenho
func desenha(dt: float) -> void:
	if not is_instance_valid(_corpo):
		return
	_flash = maxf(0.0, _flash - dt * 2.6)
	var p := _P()
	if m != null:
		_corpo.position = Vector2(m.x, m.y)
		m.node.position = _corpo.position
		_alt = _alt if m.st == "desce" else 0.0
	var q: Array = DE_DIR[_dir]
	var resp := 1.0 + 0.010 * sin(t * 2.2)
	_vira.scale = Vector2(-E if q[1] else E, E * resp)
	_vira.position = Vector2(0, -_alt)
	_quadro_em(_fig, _acao, q[0], int(_q))
	_quadro_em(_brilha, _acao, q[0], int(_q))
	_brilha.modulate = Color(0.75, 0.92, 1.0, clampf(0.05 + 0.04 * sin(t * 1.7) + _flash, 0.0, 1.0))
	_vira.visible = m != null
	_fio.queue_redraw()
	var sk := 1.0 - 0.6 * clampf(_alt / 700.0, 0.0, 1.0)
	_somb.scale = Vector2(270, 98) / 64.0 * sk
	_somb.modulate.a = (1.0 - smoothstep(2.3, 2.6, float(m.deadT)) if m.dead else 1.0) * (0.4 + 0.6 * sk) if m != null else 0.0
	if m != null and not m.dead and m.st != "chama":      # andando ou usando os braços, o cajado flutua ao lado; nos golpes dele, está na mão
		var mao: bool = _acao in ["batida", "giro"]
		_mostra_cetro = move_toward(_mostra_cetro, 1.0 if _tem_cajado and not mao else 0.0, dt * (9.0 if mao else 5.0))
		_junta = 1.0 if _tem_cajado else 0.0
		var lado := -1.0 if p.x > m.x else 1.0
		var al := Vector2(92.0 * lado, -14.0 + 7.0 * sin(t * 2.0))
		_cetro.position = _cetro.position.lerp(al, 1.0 - exp(-dt * 7.0))
		_cetro.rotation = 0.05 * sin(t * 1.6)
	_cetro.queue_redraw()
	_rfx.queue_redraw()
	if m != null:
		var tapa: bool = p.y < m.y and absf(p.x - m.x) < 120.0 and p.y > m.y - 220.0
		_fig.self_modulate.a = lerpf(_fig.self_modulate.a, 0.55 if tapa and not m.dead else 1.0, 1.0 - exp(-dt * 8.0))
	for c in _copias:
		var v: Vector2 = p - c.p
		var w: Array = DE_DIR[Monsters.dir8(v.x, v.y * 1.2)]
		c.vi.scale = Vector2(-E if w[1] else E, E * resp)
		_quadro_em(c.f, _acao, w[0], int(_q))
		c.no.modulate = Color(0.86, 0.96, 1.0, 0.80 * smoothstep(0.0, 0.4, c.t) + 0.06 * sin(t * 9.0 + c.p.x))


func _anda_efeitos(dt: float, live: bool) -> void:
	var p := _P()
	var vivo: bool = m != null and not m.dead
	for i in range(_lan.size() - 1, -1, -1):
		var l: Dictionary = _lan[i]
		l.t += dt
		l.no.z_index = 0 if l.t > -0.2 else -9
		l.no.queue_redraw()
		if l.t >= 0.0 and not l.foi:
			l.foi = true
			if GameAudio.current and GameAudio.current.gate("rainhalanca", 3, 0.05, 0.3):
				_som(0.25, 0.14, 1900.0, 300.0)
				gelo._som_quebra(0.35)
			mon.player.shake = maxf(mon.player.shake, 0.10)
			if Vfx.current:
				mon.salao.lascas(Vector2(l.p.x, l.p.y), 6, 12.0, float(0), 0.9)
			if live and vivo and Vector2(p.x - l.p.x, (p.y - l.p.y) * 1.6).length() < LANCA_R:
				mon.hit_player(m, DANO_LANCA)
		if l.t > 1.0:
			if Vfx.current:
				mon.salao.lascas(Vector2(l.p.x, l.p.y), 6, 12.0, float(20), 0.7)
			_tira_no(l.no)
			_lan.remove_at(i)
	for i in range(_raios.size() - 1, -1, -1):
		var r: Dictionary = _raios[i]
		r.t += dt
		if r.t > 0.80 or not vivo or m.st != "raio":
			_raios.remove_at(i)
			continue
		if live and r.t > 0.04 and r.t < 0.62 and mon.player.jump_z < 40.0:
			for k in range(1, r.pts.size()):
				var c := Geometry2D.get_closest_point_to_segment(p, r.pts[k - 1], r.pts[k])
				if Vector2(p.x - c.x, (p.y - c.y) * 1.3).length() < 25.0:
					mon.hit_player(m, DANO_RAIO)
					break
	for c in _copias.duplicate():
		c.t += dt
		if c.t > REFLEXO_T or (c.t > 0.6 and Vector2(p.x - c.p.x, (p.y - c.p.y) * 1.4).length() < 78.0):
			_quebra_copia(c)
	for o in mon.list:                                # as filhas chegam penduradas num fio
		if o.get("fio", false) and float(o.z) <= 0.0:
			o.erase("fio")


# ============================================================ luz
func luz(it: Interior, focos: Array) -> void:
	if not is_instance_valid(_corpo) or m == null:
		return
	var cla: Texture2D = it.torre._clara
	var ap: float = 1.0 - smoothstep(2.6, 3.6, float(m.deadT)) if m.dead else 1.0
	var c := Vector2(m.x, m.y - _alt)
	var cor := Color(0.55, 0.85, 1.0)
	it._brilho(cla, c + Vector2(0, -170), 230, 210, Color(cor, (0.15 + 0.35 * _flash) * ap))
	it._brilho(cla, Vector2(m.x, m.y + 6), 270, 110, Color(cor, 0.16 * ap))
	focos.append([c + Vector2(0, -120), 420.0, 0.85 * ap])
	if _tem_cajado or _mostra_cetro > 0.1:
		var d := _ponta() if _acao == "giro" else _corpo.position + _cetro.position + Vector2(0, -float(_tcet.get_height()) * E * 0.92)
		if _acao != "batida":
			it._brilho(cla, d, 92, 92, Color(0.75, 0.95, 1.0, 0.42 * _junta * ap * (0.85 + 0.15 * sin(t * 3.0))))
	for r in _raios:
		if r.t > 0.0:
			for p in r.pts:
				it._brilho(cla, p + Vector2(0, -30), 150, 120, Color(0.55, 0.85, 1.0, 0.45 * (1.0 - smoothstep(0.6, 0.8, r.t))))
				focos.append([p, 220.0, 0.8])
	for l in _lan:
		it._brilho(cla, l.p - Vector2(0, 26 if l.t > 0.0 else 0), 78, 66, Color(0.5, 0.85, 1.0, 0.20))
	for k in _copias:
		it._brilho(cla, k.p + Vector2(0, -150), 200, 190, Color(cor, 0.16))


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
	var al := smoothstep(1.4, 2.2, float(m.at)) if m.st == "desce" else (1.0 - smoothstep(2.6, 3.6, float(m.deadT)) if m.dead else 1.0)
	_texto(NOME, Vector2(vs.x / 2.0, by - 8.0), fs, Color(0.90, 0.97, 1.0, al))
	Monsters.Poderes.selo(_barra, "agua", Vector2(vs.x / 2.0 - _fonte.get_string_size(NOME, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0 - fs, by - 8.0 - fs * 0.34), fs * 0.72, al)
	_mostra += (clampf(m.hp / m.hpMax, 0.0, 1.0) - _mostra) * 0.2
	var hora: bool = m.st == "cansada"
	if hora:
		_barra.draw_rect(Rect2(x0 - 7, by - 7, w + 14, bh + 14), Color(1, 0.85, 0.4, (0.22 + 0.12 * sin(t * 12.0)) * al))
	_barra.draw_rect(Rect2(x0 - 4, by - 4, w + 8, bh + 8), Color(0.04, 0.06, 0.11, al))
	_barra.draw_rect(Rect2(x0 - 2, by - 2, w + 4, bh + 4), Color(0.50, 0.66, 0.84, al))
	_barra.draw_rect(Rect2(x0, by, w, bh), Color(0.05, 0.08, 0.15, al))
	var fw := w * _mostra
	if fw > 0.5:
		var c0 := Color(0.94, 0.99, 1.0, al)
		var c1 := Color(0.48, 0.80, 1.0, al)
		var c2 := Color(0.13, 0.34, 0.72, al)
		_barra.draw_polygon(PackedVector2Array([Vector2(x0, by), Vector2(x0 + fw, by), Vector2(x0 + fw, by + bh * 0.55), Vector2(x0 + fw, by + bh), Vector2(x0, by + bh), Vector2(x0, by + bh * 0.55)]), PackedColorArray([c0, c0, c1, c2, c2, c1]))
	_barra.draw_rect(Rect2(x0 + w * 0.5, by, 2, bh), Color(0.03, 0.05, 0.10, 0.85 * al))
	if hora:
		_texto("Ofegante! Ataque!", Vector2(vs.x / 2.0, by + bh + 20.0), fs - 2, Color(1, 0.95, 0.6, al))


func _texto(s: String, p: Vector2, fs: int, c: Color) -> void:
	var q := Vector2(p.x - _fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0, p.y)
	_barra.draw_string_outline(_fonte, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.03, 0.05, 0.09, 0.85 * c.a))
	_barra.draw_string(_fonte, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
