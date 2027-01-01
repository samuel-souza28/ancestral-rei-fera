extends RefCounted
# Besouro de Âmbar das cavernas (arte do Samuel, 1/1; folhas em tools/arte_besouro_ambar.py): pequeno, do tamanho dos coelhos de âmbar, e anda em grupinhos.
# No chão, de couraça fechada, sente pouco. De perto dá a chifrada; de longe abre as asas, sobe, mira e cai em cima do Jin.
# De asas abertas a barriga fica à mostra; se erra a queda, vira de pernas para o ar: é a hora de bater.
const ST := ["avisa", "chifra", "abre", "mira", "queda", "pousa", "tomba", "virado", "desvira"]
const DEITADO := ["tomba", "virado", "desvira"]
const ALTO := 50.0              # até onde sobe

var mon: Node


func _init(m: Node) -> void:
	mon = m


# quanto do golpe passa
func dano(m: Dictionary, d: float) -> float:
	if m.st in DEITADO:
		return d * 1.8
	if m.st in ["abre", "mira", "queda", "avisa"]:
		return d * 1.3
	if GameAudio.current and not m.dead:
		GameAudio.current.tone(2100, 1400, 0.07, 0.03 * mon._vol(m.x, m.y), "triangle")
	return d * 0.62


# a morte começa de onde ele está: em pé, leva o tranco e tomba; virado, só encolhe as pernas
func morre(m: Dictionary, antes: String) -> void:
	m.par = 0.0
	if antes in DEITADO:
		mon.set_anim(m, "Fall2")


func _zumbe(m: Dictionary, s: float, f: float) -> void:
	var v: float = mon._vol(m.x, m.y)
	if GameAudio.current and v > 0.02:
		GameAudio.current.tone(f, f * 1.16, s, 0.030 * v, "sawtooth")
		GameAudio.current.tone(f * 1.52, f * 1.70, s * 0.9, 0.014 * v, "triangle")


func _vai(m: Dictionary, st: String) -> void:
	m.st = st
	m.at = 0.0
	m.par = 0.0
	m.hit = false


# o chão livre mais perto de p: ele passa voando por cima dos cristais, mas não pousa neles
func _chao(p: Vector2) -> Vector2:
	if _cabe(p):
		return p
	for k in 60:
		var q := p + Vector2.from_angle(k * 2.4) * Vector2(1.0, 0.75) * (8.0 + k * 3.2)
		if _cabe(q):
			return q
	return p


func _cabe(p: Vector2) -> bool:
	return mon.mon_free(p.x, p.y) and mon.mon_free(p.x + 14.0, p.y) and mon.mon_free(p.x - 14.0, p.y)


# desce do voo e nunca para dentro de um cristal
func _desce(m: Dictionary, dt: float) -> void:
	if m.z <= 0.0:
		return
	m.z = move_toward(m.z, 0.0, 260.0 * dt)
	if m.z <= 0.0:
		var ch := _chao(Vector2(m.x, m.y))
		m.x = ch.x
		m.y = ch.y


# virou pedra ou ficou tonto no ar: desce e recomeça do chão
func cai(m: Dictionary, dt: float) -> void:
	_desce(m, dt)
	if m.st in ST and not (m.st in DEITADO):
		m.st = "chase"
		m.par = 0.0
		m.cvoo = maxf(float(m.get("cvoo", 0.0)), 2.0)


# devolve true quando está num golpe; andando, segue o caminho comum dos monstros
func passo(m: Dictionary, dt: float, live: bool, dist: float, dpx: float, dpy: float, P: Vector2) -> bool:
	var T: Dictionary = mon.MON_T[m.t]
	var pl = mon.player
	var v: float = mon._vol(m.x, m.y)
	m.cvoo = float(m.get("cvoo", randf_range(0.6, 3.4))) - dt
	m.par = float(m.get("par", 0.0)) + dt       # tempo neste golpe
	match str(m.st):
		"avisa":                                 # abre a couraça e zumbe: ainda dá tempo de sair
			mon.set_anim(m, "Warn")
			if not m.hit and m.par > 0.10:
				m.hit = true
				_zumbe(m, 0.50, 196.0)
			if m.par >= mon.anim_len(m, "Warn"):
				m.st = "chase"
				m.cd = 0.1
			return true
		"chifra":
			mon.set_anim(m, "Horn")
			if m.par < 0.20:
				m.fx = dpx
				m.fy = dpy
			elif m.par < 0.34:
				var u := Vector2(m.fx, m.fy).normalized()
				if Vector2(dpx, dpy).length() > 26.0:
					mon.move(m, u.x * 330.0 * dt, u.y * 270.0 * dt)
			if not m.hit and m.par >= 0.30:
				m.hit = true
				var c := Vector2(m.x, m.y) + Vector2(m.fx, m.fy).normalized() * Vector2(22, 16)
				mon._snd_claw(v * 0.7)
				if live and Vector2(P.x - c.x, (P.y - c.y) * 1.4).length() < 46.0:
					mon.hit_player(m, float(T.pow))
			if m.par >= 0.60:
				m.st = "chase"
				m.cd = float(T.atkCd)
			return true
		"abre":
			mon.set_anim(m, "Open")
			if not m.hit:
				m.hit = true
				_zumbe(m, 0.65, 172.0)
			m.fx = dpx
			m.fy = dpy
			m.z = ALTO * smoothstep(0.22, 0.60, m.par)
			if m.par >= 0.60:
				_vai(m, "mira")
			return true
		"mira":                                  # paira, encara e marca o chão onde vai cair
			mon.set_anim(m, "Fly")
			m.z = ALTO + sin(mon.time * 8.0 + m.id) * 3.0
			if not m.hit:
				m.fx = dpx
				m.fy = dpy
				if m.par >= 0.32:
					m.hit = true
					var alvo := P
					if pl.get("velocity") is Vector2:
						alvo += (pl.velocity as Vector2).limit_length(260.0) * 0.20
					m.de = Vector2(m.x, m.y)
					m.ate = _chao(Vector2(m.x, m.y) + (alvo - Vector2(m.x, m.y)).limit_length(480.0))
					m.dur = clampf((m.ate - m.de).length() / 620.0, 0.26, 0.62)
					if Vfx.current:
						Vfx.current.spawn("targetMark", m.ate.x, m.ate.y, 0, {"sc": 0.65, "layer": "ground", "alpha": 0.85, "dura": 0.20 + float(m.dur)})
			elif m.par >= 0.52:
				_vai(m, "queda")
				_zumbe(m, 0.36, 262.0)
			return true
		"queda":
			mon.set_anim(m, "Fly")
			var k := clampf(float(m.par) / float(m.dur), 0.0, 1.0)
			var q: Vector2 = (m.de as Vector2).lerp(m.ate, pow(k, 1.25))
			var w := q - Vector2(m.x, m.y)
			m.fx = m.ate.x - m.de.x
			m.fy = m.ate.y - m.de.y
			m.z = ALTO * (1.0 - pow(k, 2.2)) + 8.0 * sin(k * PI)
			var livre: bool = mon.mon_free(q.x + signf(w.x) * 14.0, q.y, true) and mon.mon_free(q.x, q.y + signf(w.y) * 8.0, true)      # no ar, só a parede segura
			if livre:
				m.x = q.x
				m.y = q.y
			if k >= 1.0 or not livre:
				var ch := _chao(Vector2(m.x, m.y))
				m.x = ch.x
				m.y = ch.y
				m.z = 0.0
				mon._snd_slam(v * 0.45)
				pl.shake = maxf(pl.shake, 0.07 * v)
				if Vfx.current:
					Vfx.current.spawn("groundSlam", m.x, m.y, 0, {"sc": 0.62, "layer": "ground", "alpha": 0.85})
					Vfx.current.spawn("bDust", m.x, m.y + 2.0, 2, {"sc": 0.6})
				var pegou: bool = live and dist < 54.0 and pl.jump_z < 40.0
				if pegou:
					mon.hit_player(m, float(T.pow) * 1.25)
				_vai(m, "pousa" if livre and (pegou or randf() < 0.25) else "tomba")
				m.cvoo = randf_range(3.4, 6.2)
			return true
		"pousa":
			mon.set_anim(m, "Close")
			m.z = 0.0
			if m.par >= mon.anim_len(m, "Close"):
				m.st = "chase"
				m.cd = 0.35
			return true
		"tomba":                                 # errou: rola e cai de costas
			mon.set_anim(m, "Flip")
			m.z = 14.0 * sin(clampf(float(m.par) / 0.23, 0.0, 1.0) * PI)
			if m.par >= 0.23:
				m.z = 0.0
				_vai(m, "virado")
			return true
		"virado":                                # de barriga para cima, sacudindo as pernas
			mon.set_anim(m, "Back")
			if m.par >= 2.1:
				_vai(m, "desvira")
			return true
		"desvira":
			mon.set_anim(m, "Up")
			m.z = 16.0 * sin(clampf(float(m.par) / 0.27, 0.0, 1.0) * PI)
			if m.par >= 0.27:
				m.z = 0.0
				m.st = "chase"
				m.cd = 0.25
			return true
	_desce(m, dt)                                # tirado do voo por outro golpe
	m.par = 0.0
	var pega: bool = live and m.hurtT <= 0.0 and pl.jump_z < 60.0 and not pl.stagger > 0.0 and (dist < float(T.sense) or m.prov > 0.0)
	if not pega:
		return false
	if not m.get("avisou", false):
		m.avisou = true
		_vai(m, "avisa")
		m.fx = dpx
		m.fy = dpy
		return true
	if m.cd <= 0.0 and dist < float(T.atkR):
		_vai(m, "chifra")
		m.fx = dpx
		m.fy = dpy
		return true
	if m.cvoo <= 0.0 and dist > 105.0 and Vector2(dpx, dpy).length() < 470.0:
		_vai(m, "abre")
		return true
	return false


# a chifrada e o balanço são do corpo inteiro: a arte não é cortada
func desenha(m: Dictionary, spr: Sprite2D, sc: float) -> void:
	var u := Vector2(m.fx, m.fy).normalized()
	var lado := signf(u.x) if absf(u.x) > 0.38 else 0.0
	var r := 0.0
	var ex := 1.0
	var ey := 1.0
	var d := Vector2.ZERO
	var q := float(m.get("par", 0.0))
	if m.dead:
		d.y = -9.0 * sin(clampf((float(m.deadT) - 0.08) / 0.24, 0.0, 1.0) * PI) if m.an == "Fall" else 0.0
	elif m.st == "chifra":
		var a := smoothstep(0.0, 0.17, q) * (1.0 - smoothstep(0.20, 0.30, q))      # abaixa o chifre
		var b := smoothstep(0.24, 0.34, q) * (1.0 - smoothstep(0.38, 0.60, q))      # e joga para cima
		r = lado * (0.20 * a - 0.36 * b)
		ey = 1.0 - 0.12 * a + (0.06 if lado != 0.0 else 0.16) * b
		ex = 1.0 + 0.06 * a - 0.02 * b
		d = u * Vector2(1, 0.7) * (6.0 * b - 4.0 * a)
	elif m.st == "virado":
		r = 0.10 * sin(q * 12.0)
	elif m.st == "queda":
		r = lado * 0.22 * smoothstep(0.0, 0.5, q / maxf(0.1, float(m.get("dur", 0.4))))
	elif m.st == "avisa":
		d.x = sin(q * 70.0) * 0.6
	elif m.an == "Idle":
		ey = 1.0 + 0.02 * sin(mon.time * 2.4 + m.id)
	spr.rotation = r
	spr.scale = Vector2(spr.scale.x * ex, sc * ey)
	spr.position += d
