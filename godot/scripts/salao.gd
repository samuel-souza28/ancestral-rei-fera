extends RefCounted
# Monstros dos Salões de Cristal, 5º andar (arte e vídeos do Samuel, 1/1; folhas em tools/arte_salao_cristal.py).
# Saltadora: pequena e rápida, em grupinho, arma o pulo e cai em cima do Jin. Tecelã: fica longe, ergue as patas e lança a teia que prende.
# Couraçada: lenta; de couraça baixa sente pouco, ergue o corpo (barriga à mostra) e pisa: espinhos correm pelo chão. Golem: soco pesado e pedaços de cristal jogados por cima.
# Slime de Diamante: anda aos pulos; endurecida devolve magia (garra e patada racham); ao cair se parte em duas.
const NOSSOS := ["salta_arma", "salta_voa", "salta_pousa", "morde", "tece", "pisa", "soco", "joga", "pula", "dura"]
const FERIDA := {"garras": 1, "pisadas": 1, "punhos": 1, "rugido": 1, "luta": 1, "leao": 1, "albi": 1}      # o que não é magia

var mon: Node
var _tx_naco: Texture2D
var _nacos: Array = []                        # recortes de cristal da folha de peças
var _voa: Array = []                          # teias e nacos no ar: {no, tipo, de, ate, k, dur, alto, dono, giro, som}
var _preso := 0.0                             # a teia segura o Jin
var _imune := 0.0
var _laco: Node2D                             # a teia em volta dele
var _dedo := Vector2.ZERO


func _init(m: Node) -> void:
	mon = m


static func nosso(t: String) -> bool:
	return t.begins_with("cr_")


func _arte() -> void:
	if _tx_naco:
		return
	_tx_naco = load("res://assets/cavernas/pecas_5e.webp")
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/gruta_pecas_5e.json"))
	for n in ["veio4", "veio7"]:
		var r: Array = j[n]
		_nacos.append(Rect2(r[0], r[1], r[2], r[3]))


# estilhaços lisos de diamante: saltam, giram, quicam no chão e somem. r: espalha; z: de que altura; e: tamanho
func lascas(p: Vector2, n: int, r := 20.0, z := 20.0, e := 1.0) -> void:
	var no := Node2D.new()
	no.position = p
	mon.ysort.add_child(no)
	var l: Array = []
	for k in n:
		var a := randf() * TAU
		var v := randf_range(40.0, 150.0) * sqrt(e)
		var t := randf_range(3.0, 8.5) * e
		l.append({"p": Vector2(cos(a) * randf() * r, sin(a) * randf() * r * 0.4), "v": Vector2(cos(a) * v, sin(a) * v * 0.45), "z": z * randf_range(0.5, 1.4), "vz": randf_range(70.0, 230.0) * sqrt(e), "g": randf() * TAU, "w": randf_range(-11.0, 11.0), "t": t, "c": randf()})
	var est := {"t": 0.0}
	no.draw.connect(func():
		var f: float = 1.0 - smoothstep(0.45, 0.85, est.t)
		for x in l:
			var s: float = x.t
			no.draw_set_transform(x.p, 0.0, Vector2(1, 0.45))
			no.draw_circle(Vector2.ZERO, s * 0.75, Color(0.02, 0.05, 0.12, 0.25 * f), true, -1.0, true)
			no.draw_set_transform(x.p - Vector2(0, x.z), x.g, Vector2(1, 1))
			var b := 0.5 + 0.5 * sin(float(x.g) * 2.0 + float(x.c) * 6.0)
			no.draw_colored_polygon(PackedVector2Array([Vector2(0, -s * 1.5), Vector2(s * 0.55, -s * 0.2), Vector2(0, s * 1.3)]), Color(0.30 + 0.5 * b, 0.60 + 0.35 * b, 0.95, f))
			no.draw_colored_polygon(PackedVector2Array([Vector2(0, -s * 1.5), Vector2(-s * 0.6, 0), Vector2(0, s * 1.3)]), Color(0.78 + 0.2 * b, 0.93, 1.0, f))
			no.draw_polyline(PackedVector2Array([Vector2(0, -s * 1.5), Vector2(s * 0.55, -s * 0.2), Vector2(0, s * 1.3), Vector2(-s * 0.6, 0), Vector2(0, -s * 1.5)]), Color(0.10, 0.24, 0.48, 0.7 * f), 0.9, true))
	var tw := no.create_tween()
	tw.tween_method(func(t: float):
		var dt: float = t - float(est.t)
		est.t = t
		for x in l:
			x.vz -= 620.0 * dt
			x.z += float(x.vz) * dt
			if x.z < 0.0:
				x.z = 0.0
				x.vz = -float(x.vz) * 0.38
				x.v *= 0.5
				x.w *= 0.5
			x.p += x.v * dt
			x.g += float(x.w) * dt
		no.queue_redraw(), 0.0, 0.86, 0.86)
	tw.tween_callback(no.queue_free)


# aviso de cristal que vai brotar: o piso trinca em luz, liso, e acende até a hora
func aviso(p: Vector2, r: float, espera: float) -> void:
	var no := Node2D.new()
	no.position = p
	no.z_index = -9
	mon.ysort.add_child(no)
	var est := {"k": 0.0}
	var f := randf() * TAU
	no.draw.connect(func():
		var k: float = est.k
		no.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.58))
		no.draw_circle(Vector2.ZERO, r * (0.35 + 0.65 * k), Color(0.45, 0.82, 1.0, 0.08 + 0.20 * k * k), true, -1.0, true)
		for i in 6:
			var a := f + TAU * i / 6.0 + 0.35 * sin(i * 4.1 + f)
			var u := Vector2(cos(a), sin(a))
			var l := r * (0.55 + 0.45 * absf(sin(i * 2.3 + f))) * smoothstep(0.0, 0.6, k)
			var q := u * l * 0.5 + u.orthogonal() * l * 0.13 * sin(i * 7.0 + f)
			no.draw_polyline(PackedVector2Array([Vector2.ZERO, q, u * l]), Color(0.80, 0.96, 1.0, 0.35 + 0.6 * k), 1.2 + 1.3 * k, true)
			no.draw_line(q, q + (u + u.orthogonal() * (0.9 if i % 2 == 0 else -0.9)).normalized() * l * 0.34, Color(0.70, 0.92, 1.0, 0.25 + 0.5 * k), 1.0, true))
	var tw := no.create_tween()
	tw.tween_method(func(x: float):
		est.k = x
		no.queue_redraw(), 0.0, 1.0, maxf(0.05, espera))
	tw.tween_property(no, "modulate:a", 0.0, 0.25)
	tw.tween_callback(no.queue_free)


# ---------------------------------------------------------------- o que cada golpe do Jin faz
func dano(m: Dictionary, d: float, kind: String, nx: float, ny: float) -> float:
	var magia: bool = not FERIDA.has(kind)
	match str(m.t):
		"cr_slime":
			if m.st == "dura" and float(m.par) > 0.22:
				if magia:
					_devolve(m)
					return 0.0
				d *= 1.35                          # a garra racha o diamante
			m.estv = float(m.get("estv", 0.0)) - 7.0
			m.incv = float(m.get("incv", 0.0)) + 3.6 * (nx if absf(nx) > 0.2 else 0.5)
			m.dor = 0.55
		"cr_couracada":
			d *= 1.45 if m.st == "pisa" and float(m.par) > 0.26 and float(m.par) < 0.92 else 0.60
			if GameAudio.current and m.st != "pisa":
				GameAudio.current.tone(1700, 1150, 0.09, 0.04 * mon._vol(m.x, m.y), "triangle")
		"cr_saltadora":
			if m.st == "salta_pousa":
				d *= 1.3
	if Vfx.current:                               # lascas
		lascas(Vector2(m.x + nx * 14.0, m.y + ny * 8.0), 6, 12.0, float(float(m.z) + float(m.markZ) * 0.5), 0.55)
	return d


func morre(m: Dictionary) -> void:
	m.par = 0.0
	var v: float = mon._vol(m.x, m.y)
	mon.gelo._som_quebra(v)
	if Vfx.current:
		for k in 4 if m.t in ["cr_golem", "cr_couracada"] else 2:
			lascas(Vector2(m.x + randf_range(-34, 34), m.y + randf_range(-10, 10)), 6, 12.0, float(float(m.z) + randf_range(0, 30)), randf_range(0.9, 1.4))
	mon.gelo._pisca(Vector2(m.x, m.y), Vector2(0, -float(m.z) - 30.0), 3.2, 0.35, 0.8)
	if m.t == "cr_slime" and not m.get("filha", false) and mon.gelo.sala != "":
		var onde: String = mon.gelo.sala
		mon.get_tree().create_timer(0.38).timeout.connect(func():
			if mon.gelo.sala != onde:
				return
			for s in [-1.0, 1.0]:
				var q := _chao(Vector2(m.x + 44.0 * s, m.y + 6.0))
				var f: Dictionary = mon.gelo._poe("cr_slime", Vector2(m.x, m.y))
				if f.is_empty():
					continue
				f.filha = true
				f.tam = 0.64
				f.hpMax = float(f.get("hpMax", f.hp)) * 0.34
				f.hp = f.hpMax
				f.born = 1.0
				f.prov = 6.0
				f.markZ = 40.0
				_pulo(f, q, 74.0, 0.50))


# ---------------------------------------------------------------- apoio
func _vai(m: Dictionary, st: String) -> void:
	m.st = st
	m.par = 0.0
	m.hit = false
	m.at = 0.0


func _quadro(m: Dictionary, f: int) -> void:          # um quadro exato da folha do golpe
	m.an = "Attack"
	m.at = f / 10.0 + 0.03


func _cabe(p: Vector2) -> bool:
	return mon.mon_free(p.x, p.y) and mon.mon_free(p.x + 16.0, p.y) and mon.mon_free(p.x - 16.0, p.y)


func _chao(p: Vector2) -> Vector2:
	if _cabe(p):
		return p
	for k in 60:
		var q := p + Vector2.from_angle(k * 2.4) * Vector2(1.0, 0.75) * (8.0 + k * 3.2)
		if _cabe(q):
			return q
	return p


func _anda(m: Dictionary, v: Vector2, dt: float, an := "Walk") -> bool:
	var ok: bool = mon.move(m, v.x * dt, v.y * dt)
	if ok:
		m.passo = float(m.get("passo", 0.0)) + v.length() * dt / float(mon.MON_T[m.t].passada)
	mon.set_anim(m, an)
	return ok


func _empurra(m: Dictionary, dt: float) -> void:
	if absf(m.kvx) + absf(m.kvy) > 4.0:
		mon.move(m, m.kvx * dt, m.kvy * dt)
	m.kvx *= maxf(0.0, 1.0 - dt * 7.0)
	m.kvy *= maxf(0.0, 1.0 - dt * 7.0)


func _conta(m: Dictionary, dt: float) -> void:          # o que o caminho comum faria
	_empurra(m, dt)
	m.cd = maxf(0.0, m.cd - dt)
	m.hurtT = maxf(0.0, m.hurtT - dt)
	m.prov = maxf(0.0, m.prov - dt)


func cai(m: Dictionary, dt: float) -> void:           # tonto ou virado pedra no meio do pulo
	m.z = move_toward(m.z, 0.0, 300.0 * dt)
	if m.st in NOSSOS and m.z <= 0.0:
		var c := _chao(Vector2(m.x, m.y))
		m.x = c.x
		m.y = c.y
		m.st = "chase"
		m.rec = 1.5


func _pulo(m: Dictionary, ate: Vector2, alto: float, dur: float) -> void:
	m.de = Vector2(m.x, m.y)
	m.ate = ate
	m.alto = alto
	m.dur = dur
	m.fx = ate.x - m.x
	m.fy = ate.y - m.y
	_vai(m, "pula" if m.t == "cr_slime" else "salta_voa")


func _no_ar(m: Dictionary) -> bool:                    # true quando tocou o chão
	var k := clampf(float(m.par) / float(m.dur), 0.0, 1.0)
	var q: Vector2 = (m.de as Vector2).lerp(m.ate, k)
	var w := q - Vector2(m.x, m.y)
	m.z = float(m.alto) * 4.0 * k * (1.0 - k)
	var livre: bool = mon.mon_free(q.x + signf(w.x) * 14.0, q.y, true) and mon.mon_free(q.x, q.y + signf(w.y) * 8.0, true)
	if livre:
		m.x = q.x
		m.y = q.y
	else:
		m.de = Vector2(m.x, m.y)
		m.ate = m.de
	if k < 1.0:
		return false
	var c := _chao(Vector2(m.x, m.y))
	m.x = c.x
	m.y = c.y
	m.z = 0.0
	return true


func _mira(m: Dictionary, P: Vector2, adianta: float, longe: float) -> Vector2:
	var a := P
	if mon.player.get("velocity") is Vector2:
		a += (mon.player.velocity as Vector2).limit_length(260.0) * adianta
	return Vector2(m.x, m.y) + (a - Vector2(m.x, m.y)).limit_length(longe)


# ---------------------------------------------------------------- a cada quadro; true: já cuidei dele
func passo(m: Dictionary, dt: float, live: bool, dist: float, dpx: float, dpy: float, P: Vector2) -> bool:
	var T: Dictionary = mon.MON_T[m.t]
	var v: float = mon._vol(m.x, m.y)
	m.par = float(m.get("par", 0.0)) + dt
	m.rec = float(m.get("rec", randf_range(0.5, 2.4))) - dt
	if m.has("dor"):
		m.dor = float(m.dor) - dt
	if m.st in NOSSOS:
		_conta(m, dt)
	match str(m.st):
		"salta_arma":                            # encolhe e treme: dá tempo de sair
			_quadro(m, 0 if m.par < 0.10 else (1 if m.par < 0.22 else 2))
			m.fx = dpx
			m.fy = dpy
			if m.par >= 0.46:
				var ate := _chao(_mira(m, P, 0.22, 330.0))
				if Vfx.current:
					Vfx.current.spawn("targetMark", ate.x, ate.y, 0, {"sc": 0.60, "layer": "ground", "alpha": 0.85, "dura": 0.46})
				_pulo(m, ate, 82.0, clampf(ate.distance_to(Vector2(m.x, m.y)) / 560.0, 0.34, 0.56))
				_som(m, 620.0, 1250.0, 0.13, 0.05)
			return true
		"salta_voa":
			_quadro(m, 3 if m.par < float(m.dur) * 0.30 else (4 if m.par < float(m.dur) * 0.66 else 5))
			if _no_ar(m):
				if Vfx.current:
					Vfx.current.spawn("bDust", m.x, m.y + 2.0, 2, {"sc": 0.6})
				mon._snd_claw(v * 0.6)
				if live and dist < 56.0 and mon.player.jump_z < 40.0 and not m.get("foge", false):
					mon.hit_player(m, float(T.pow) * 1.10)
				_vai(m, "salta_pousa")
				if m.get("foge", false):
					m.foge = false
					m.fx = dpx
					m.fy = dpy
					m.ja = true
			return true
		"salta_pousa":
			_quadro(m, 6 if m.par < 0.10 else (7 if m.par < 0.26 else 8))
			if m.par >= 0.55:
				m.st = "chase"
				m.cd = 0.3
				m.rec = randf_range(1.3, 2.9) if not m.get("ja", false) else randf_range(0.1, 0.9)
				m.ja = false
			return true
		"morde":                                 # bote curto
			_quadro(m, 1 if m.par < 0.20 else (2 if m.par < 0.26 else (4 if m.par < 0.36 else 7)))
			if m.par >= 0.24 and m.par < 0.36:
				var u := Vector2(m.fx, m.fy).normalized()
				if dist > 30.0:
					mon.move(m, u.x * 340.0 * dt, u.y * 280.0 * dt)
			if not m.hit and m.par >= 0.32:
				m.hit = true
				mon._snd_claw(v * 0.7)
				if live and dist < 62.0:
					mon.hit_player(m)
			if m.par >= 0.58:
				m.st = "chase"
				m.cd = float(T.atkCd)
				if m.t == "cr_saltadora" and live and randf() < 0.75:      # mordeu: salta para trás e já arma o próximo pulo
					var fo := Vector2(-dpx, -dpy).normalized().rotated(randf_range(-0.7, 0.7)) * Vector2(190.0, 140.0)
					_pulo(m, _chao(Vector2(m.x, m.y) + fo), 58.0, 0.40)
					m.foge = true
			return true
		"tece":                                  # ergue as duas patas e atira
			var f: int = [0, 1, 2, 3, 4][mini(4, int(m.par / 0.11))] if m.par < 0.72 else (5 if m.par < 0.80 else mini(8, 6 + int((m.par - 0.80) / 0.12)))
			_quadro(m, f)
			if m.par < 0.68:
				m.fx = dpx
				m.fy = dpy
			if not m.hit and m.par >= 0.78:
				m.hit = true
				_teia(m, P)
			if m.par >= 1.16:
				m.st = "chase"
				m.rec = randf_range(2.6, 4.2)
			return true
		"pisa":
			var g := mini(4, int(m.par / 0.13)) if m.par < 0.86 else mini(8, 5 + int((m.par - 0.86) / 0.07))
			_quadro(m, g)
			if m.par < 0.55:
				m.fx = dpx
				m.fy = dpy
			if not m.hit and m.par >= 0.93:
				m.hit = true
				_pisao(m, live, dist, P)
			if m.par >= 1.42:
				m.st = "chase"
				m.cd = float(T.atkCd)
				m.rec = randf_range(2.4, 3.8)
			return true
		"soco", "joga":                          # mesmo braço: de perto soca o chão, de longe arranca um naco e joga
			var s := mini(4, int(m.par / 0.12)) if m.par < 0.66 else mini(8, 5 + int((m.par - 0.66) / 0.075))
			_quadro(m, s)
			if m.par < 0.52:
				m.fx = dpx
				m.fy = dpy
			if not m.hit and m.par >= (0.76 if m.st == "soco" else 0.72):
				m.hit = true
				if m.st == "joga":
					_naco(m, P)
				else:
					var c := Vector2(m.x, m.y) + Vector2(m.fx, m.fy).normalized() * Vector2(46, 30)
					mon._snd_slam(v * 0.75)
					mon.player.shake = maxf(mon.player.shake, 0.14 * v)
					if Vfx.current:
						Vfx.current.spawn("groundSlam", c.x, c.y, 0, {"sc": 0.85, "layer": "ground", "alpha": 0.9})
						lascas(Vector2(c.x, c.y), 6, 12.0, float(4), 0.9)
					if live and Vector2(P.x - c.x, (P.y - c.y) * 1.4).length() < 68.0 and mon.player.jump_z < 46.0:
						mon.hit_player(m)
			if m.par >= 1.28:
				m.st = "chase"
				m.cd = float(T.atkCd)
				if m.hit:
					m.rec = maxf(m.rec, randf_range(1.8, 3.2))
			return true
		"pula":
			mon.set_anim(m, "Air" if m.par > float(m.dur) * 0.08 and m.par < float(m.dur) * 0.93 else "Idle")
			if _no_ar(m):
				m.estv = float(m.get("estv", 0.0)) - 9.5
				m.incv = float(m.get("incv", 0.0)) + 2.2 * signf(m.fx)
				var gr: float = float(m.get("tam", 1.0))
				if Vfx.current:
					lascas(Vector2(m.x, m.y + 2.0), 6, 12.0, float(0), 0.6 * gr)
				_som(m, 900.0, 480.0, 0.08, 0.04)
				if live and dist < 30.0 + 34.0 * gr and mon.player.jump_z < 40.0:
					mon.hit_player(m, float(T.pow) * (1.0 if gr > 0.9 else 0.6))
				m.st = "chase"
				m.cd = randf_range(0.34, 0.60)
				m.par = 0.0
			return true
		"dura":                                  # vira diamante puro: magia volta
			mon.set_anim(m, "Idle")
			if not m.hit:
				m.hit = true
				_som(m, 1300.0, 2600.0, 0.35, 0.05)
			if m.par >= 2.3:
				m.st = "chase"
				m.rec = randf_range(4.0, 6.5)
			return true
	m.z = move_toward(m.z, 0.0, 300.0 * dt)
	if m.get("fio", false) and m.z > 0.0:
		mon.set_anim(m, "Idle")
		return true
	var ve: bool = live and mon.player.jump_z < 60.0 and (dist < float(T.sense) or m.prov > 0.0)
	if not ve:
		if m.t == "cr_slime" and m.st != "wander":
			m.st = "wander"
		return false
	if mon.player.stagger > 0.0 and _preso <= 0.0:
		return false
	var perto := Vector2(dpx, dpy)
	match str(m.t):
		"cr_saltadora":
			if m.cd <= 0.0 and m.rec <= 0.0 and dist > 78.0 and dist < 330.0:
				_vai(m, "salta_arma")
				return true
			if m.cd <= 0.0 and dist < float(T.atkR):
				_vai(m, "morde")
				m.fx = dpx
				m.fy = dpy
				return true
		"cr_tecela":
			if m.rec <= 0.0 and dist < 430.0 and dist > 90.0 and _preso <= 0.0:
				_vai(m, "tece")
				return true
			if dist < float(T.atkR) and m.cd <= 0.0:
				_vai(m, "morde")
				m.fx = dpx
				m.fy = dpy
				return true
			if _preso > 0.0:                     # o Jin está na teia: vem para cima
				return false
			if dist < 380.0:                     # mantém distância e roda em volta dele
				_conta(m, dt)
				m.st = "chase"
				var u := perto.normalized()
				m.roda = float(m.get("roda", 1.0 if int(m.id) % 2 == 0 else -1.0))
				var gira := u.orthogonal() * float(m.roda)
				var vel := (gira * 0.75 - u * clampf((270.0 - dist) / 90.0, -0.5, 1.0)) * float(T.chase)
				var ok := _anda(m, vel, dt)
				if not ok:
					m.roda = -float(m.roda)      # bateu na parede: roda para o outro lado
				m.fx = vel.x
				m.fy = vel.y
				return true
		"cr_couracada":
			if m.cd <= 0.0 and (dist < float(T.atkR) or (m.rec <= 0.0 and dist < 330.0)):
				_vai(m, "pisa")
				return true
		"cr_golem":
			if m.cd <= 0.0 and dist < float(T.atkR):
				_vai(m, "soco")
				return true
			if m.cd <= 0.0 and m.rec <= 0.0 and dist > 130.0 and dist < 400.0:
				_vai(m, "joga")
				return true
		"cr_slime":
			_conta(m, dt)
			m.st = "chase"
			mon.set_anim(m, "Idle")
			m.fx = dpx
			m.fy = dpy
			if m.rec <= 0.0 and dist < 420.0 and not m.get("filha", false):
				_vai(m, "dura")
				return true
			if m.cd <= 0.0:
				var ate := _chao(_mira(m, P, 0.10, 128.0))
				_pulo(m, ate, 66.0 if dist < 170.0 else 42.0, 0.50)
				_som(m, 420.0, 760.0, 0.09, 0.03)
			return true
	return false


# ---------------------------------------------------------------- os golpes
func _som(m: Dictionary, a: float, b: float, s: float, v: float) -> void:
	var w: float = mon._vol(m.x, m.y)
	if GameAudio.current and w > 0.02:
		GameAudio.current.tone(a, b, s, v * w, "triangle")


func _teia(m: Dictionary, P: Vector2) -> void:
	_arte()
	var de := Vector2(m.x, m.y) + Vector2(m.fx, m.fy).normalized() * Vector2(40, 26)
	var ate := _mira(m, P, 0.26, 460.0)
	var no := Node2D.new()
	mon.ysort.add_child(no)
	var b := {"no": no, "tipo": "teia", "de": de, "ate": ate, "k": 0.0, "dur": clampf(de.distance_to(ate) / 520.0, 0.28, 0.85), "alto": 34.0, "dono": m, "giro": randf() * TAU, "fim": 0.0}
	no.draw.connect(_pinta_teia.bind(b))
	_voa.append(b)
	if GameAudio.current:
		GameAudio.current.hit(0.30, 0.09 * mon._vol(m.x, m.y), 2400.0, 700.0, 0.7, "bandpass")


func _pinta_teia(b: Dictionary) -> void:
	var no: Node2D = b.no
	var k: float = b.k
	var z: float = lerpf(44.0, 34.0, k) + float(b.alto) * 4.0 * k * (1.0 - k) * 0.5
	var abre := smoothstep(0.05, 0.9, k)
	if b.fim > 0.0:                              # errou: abre no chão e desmancha
		var f: float = b.fim
		no.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.55))
		_folha(no, 84.0 * (0.85 + 0.15 * minf(1.0, f * 6.0)), b.giro, 0.85 * (1.0 - smoothstep(0.7, 1.6, f)))
		return
	var tras: Vector2 = (b.de - no.position)
	var dono: Dictionary = b.dono
	if not dono.dead:
		tras = Vector2(dono.x, dono.y) - no.position
	for i in 4:                                 # os fios que ainda saem dela, tremendo
		var a: float = float(b.giro) + i * TAU / 4.0
		var p0 := Vector2(cos(a), sin(a) * 0.8) * (8.0 + 30.0 * abre) + Vector2(0, -z)
		var p1 := tras + Vector2(0, -40)
		var mei := (p0 + p1) * 0.5 + Vector2(0, 14.0 + 7.0 * sin(float(b.k) * 30.0 + i * 2.0))
		var l := PackedVector2Array()
		for j in 11:
			var u := j / 10.0
			l.append(p0.lerp(mei, u).lerp(mei.lerp(p1, u), u))
		no.draw_polyline(l, Color(0.88, 0.96, 1.0, 0.55 * (1.0 - k * 0.6)), 1.4, true)
	no.draw_set_transform(Vector2(0, -z), 0.0, Vector2(1, 0.86))
	_folha(no, 14.0 + 48.0 * abre, b.giro + k * 5.0, 0.98)


# a teia, fio por fio: raios e voltas que pendem para o meio
func _folha(no: Node2D, r: float, giro: float, a: float) -> void:
	var c := Color(0.93, 0.98, 1.0, a)
	var n := 11
	var pts: Array = []
	for i in n:
		var an := giro + TAU * i / n + 0.16 * sin(i * 5.3)
		pts.append(Vector2(cos(an), sin(an)) * r * (0.84 + 0.16 * sin(i * 3.7)))
		no.draw_line(Vector2.ZERO, pts[i], c, clampf(r * 0.030, 1.1, 2.0), true)
	var voltas := clampi(int(r / 9.0), 3, 7)
	for v in voltas:
		var u := 0.20 + 0.76 * v / float(voltas - 1)
		var l := PackedVector2Array()
		for i in n + 1:
			var p0: Vector2 = pts[i % n] * u
			var p1: Vector2 = pts[(i + 1) % n] * u
			for k in 4:
				var w := k / 4.0
				l.append(p0.lerp(p1, w) * (1.0 - 0.60 * w * (1.0 - w)))
			if i == n:
				break
		no.draw_polyline(l, Color(c, a * 0.85), clampf(r * 0.022, 0.9, 1.5), true)
	no.draw_circle(Vector2.ZERO, clampf(r * 0.06, 1.5, 4.0), c, true, -1.0, true)


func prende(s: float) -> void:
	if _preso > 0.0 or _imune > 0.0:
		return
	_arte()
	_preso = s
	_imune = s + 4.5
	_dedo = mon.main.hud_node.stick_vector
	_laco = Node2D.new()
	_laco.z_index = 1
	mon.ysort.add_child(_laco)
	_laco.draw.connect(_pinta_laco)
	_laco.set_meta("t", 0.0)
	if GameAudio.current:
		GameAudio.current.hit(0.22, 0.13, 1500.0, 300.0, 0.8, "bandpass")


func _pinta_laco() -> void:
	var t: float = _laco.get_meta("t")
	var ap := 1.0 - pow(1.0 - minf(1.0, t * 7.0), 3.0)
	var so := 1.0 if _preso > 0.0 else maxf(0.0, 1.0 - float(_laco.get_meta("f", 0.0)) * 4.0)
	var tr := sin(t * 34.0) * 1.6 * minf(1.0, _dedo.length() + 0.25)
	for i in 7:                                 # fios esticados até o chão
		var a := PI * (i + 0.5) / 7.0 * 2.0 + 0.3
		var c := Vector2(cos(a) * 58.0, sin(a) * 24.0) * (0.4 + 0.6 * ap)
		_laco.draw_line(Vector2(cos(a) * 15.0 + tr, -46.0 + sin(a) * 16.0), c, Color(0.90, 0.97, 1.0, 0.75 * so), 1.5, true)
	for q in [[-62.0, 42.0, 0.3], [-34.0, 46.0, 1.9]]:
		_laco.draw_set_transform(Vector2(tr, q[0]), 0.0, Vector2(1.0, 0.86))
		_folha(_laco, float(q[1]) * (1.7 - 0.7 * ap) * (1.0 + 0.5 * (1.0 - so)), q[2], 0.90 * so)


func _pisao(m: Dictionary, live: bool, dist: float, P: Vector2) -> void:
	var v: float = mon._vol(m.x, m.y)
	mon._snd_slam(v * 0.9)
	mon.player.shake = maxf(mon.player.shake, 0.20 * v)
	var u := (P - Vector2(m.x, m.y)).normalized()
	var c := Vector2(m.x, m.y) + u * Vector2(52, 34)
	if Vfx.current:
		Vfx.current.spawn("groundSlam", c.x, c.y, 0, {"sc": 1.0, "layer": "ground", "alpha": 0.9})
		Vfx.current.spawn("bDust", c.x, c.y, 0, {"sc": 1.0})
	if live and dist < 92.0 and mon.player.jump_z < 46.0:
		mon.hit_player(m)
	for leque in [-0.34, 0.0, 0.34]:              # três filas de cristal correm pelo chão
		var w := u.rotated(leque)
		for i in (6 if leque == 0.0 else 4):
			var q := Vector2(m.x, m.y) + w * Vector2(1.0, 0.82) * (96.0 + 54.0 * i)
			if not mon.gelo.livre(q.x, q.y):
				break
			mon.gelo._marca(q, 0.30 + 0.10 * i, 30.0, m, 0.56 + 0.03 * i)


func _naco(m: Dictionary, P: Vector2) -> void:
	_arte()
	var de := Vector2(m.x, m.y) + Vector2(m.fx, m.fy).normalized() * Vector2(38, 20)
	var ate := _mira(m, P, 0.34, 440.0)
	var no := Node2D.new()
	mon.ysort.add_child(no)
	var b := {"no": no, "tipo": "naco", "de": de, "ate": ate, "k": 0.0, "dur": clampf(de.distance_to(ate) / 430.0, 0.50, 0.95), "alto": 96.0, "dono": m, "giro": randf() * TAU, "q": randi() % _nacos.size(), "fim": 0.0}
	no.draw.connect(_pinta_naco.bind(b))
	_voa.append(b)
	_som(m, 240.0, 130.0, 0.22, 0.07)
	if Vfx.current:
		Vfx.current.spawn("targetMark", ate.x, ate.y, 0, {"sc": 0.85, "layer": "ground", "alpha": 0.9, "dura": float(b.dur)})


func _pinta_naco(b: Dictionary) -> void:
	var no: Node2D = b.no
	var k: float = b.k
	var z := lerpf(96.0, 8.0, k) + float(b.alto) * 4.0 * k * (1.0 - k)
	no.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.42))
	no.draw_circle(Vector2.ZERO, 30.0 - z * 0.06, Color(0.03, 0.04, 0.08, 0.42), true, -1.0, true)
	var r: Rect2 = _nacos[b.q]
	var e := 74.0 / r.size.y
	no.draw_set_transform(Vector2(0, -z), b.giro + k * 9.0, Vector2(e, e))
	no.draw_texture_rect_region(_tx_naco, Rect2(-r.size / 2.0, r.size), r)


func _devolve(m: Dictionary) -> void:                 # a magia bate nas facetas e volta como estilhaço
	var g: Node = mon.gelo
	m.brilho = 1.0
	_som(m, 2500.0, 1500.0, 0.16, 0.08)
	if mon.time < float(m.get("dev", 0.0)):
		return
	m.dev = mon.time + 0.35
	var P: Vector2 = mon.player.global_position
	var a := (P - Vector2(m.x, m.y)).angle()
	if g._tex == null:
		g._tex = load("res://assets/vfx/gelo_estilhaco.png")
	for k in [-0.16, 0.16]:
		var no := Node2D.new()
		var l := Sprite2D.new()
		l.texture = g._textura_luz()
		l.scale = Vector2(2.2, 1.7)
		Torre._soma(l)
		no.add_child(l)
		var s := Sprite2D.new()
		s.texture = g._tex
		s.rotation = a + k
		s.scale = Vector2.ONE * 0.85
		no.add_child(s)
		mon.ysort.add_child(no)
		var b := {"no": no, "x": m.x + cos(a + k) * 34.0, "y": m.y + sin(a + k) * 22.0, "z": 40.0, "cai": 34.0, "vx": cos(a + k) * 330.0, "vy": sin(a + k) * 330.0, "v": 1.6, "dono": m, "rasto": 0.0, "pow": float(mon.MON_T[m.t].pow) * 0.55}
		g._tiros.append(b)
		g._leva(b)


# ---------------------------------------------------------------- o que voa e o que prende
func quadro(dt: float, live: bool) -> void:
	var P: Vector2 = mon.player.global_position
	_imune = maxf(0.0, _imune - dt)
	for i in range(_voa.size() - 1, -1, -1):
		var b: Dictionary = _voa[i]
		if b.fim > 0.0:
			b.fim += dt
			if b.fim > 1.6:
				b.no.queue_free()
				_voa.remove_at(i)
				continue
			if b.tipo == "teia" and b.fim < 1.0 and live and mon.player.jump_z < 8.0 and Vector2(P.x - b.ate.x, (P.y - b.ate.y) * 1.7).length() < 46.0:
				prende(0.9)                       # pisou na teia ainda grudenta
				b.fim = 1.0
			b.no.queue_redraw()
			continue
		b.k = minf(1.0, float(b.k) + dt / float(b.dur))
		b.no.position = (b.de as Vector2).lerp(b.ate, b.k)
		b.no.queue_redraw()
		var d := Vector2(P.x - b.no.position.x, (P.y - b.no.position.y) * 1.4).length()
		if b.tipo == "teia" and b.k > 0.15 and d < 40.0 and live and mon.player.jump_z < 46.0 and mon.player.dash == null and not mon.player.special and mon.inv <= 0.0:
			prende(1.7)
			b.no.queue_free()
			_voa.remove_at(i)
			continue
		if b.k >= 1.0:
			if b.tipo == "teia":
				b.fim = 0.001
				b.no.z_index = -9
				continue
			var q: Vector2 = b.ate
			mon._snd_slam(mon._vol(q.x, q.y) * 0.6)
			mon.gelo._som_quebra(mon._vol(q.x, q.y) * 0.7)
			mon.player.shake = maxf(mon.player.shake, 0.12 * mon._vol(q.x, q.y))
			if Vfx.current:
				Vfx.current.spawn("groundSlam", q.x, q.y, 0, {"sc": 0.9, "layer": "ground", "alpha": 0.9})
				for k in 3:
					lascas(Vector2(q.x + randf_range(-22, 22), q.y + randf_range(-8, 8)), 6, 12.0, float(0), randf_range(0.9, 1.3))
			if live and Vector2(P.x - q.x, (P.y - q.y) * 1.4).length() < 64.0 and mon.player.jump_z < 46.0:
				mon.hit_player(b.dono, float(mon.MON_T[b.dono.t].pow) * 0.85)
			b.no.queue_free()
			_voa.remove_at(i)
	if _laco:
		_laco.position = P + Vector2(0, 1)
		_laco.set_meta("t", float(_laco.get_meta("t")) + dt)
		if _preso > 0.0:
			var s: Vector2 = mon.main.hud_node.stick_vector
			_preso -= dt + minf(0.10, s.distance_to(_dedo) * 0.11)      # sacudir o direcional rasga a teia mais depressa
			_dedo = s
			mon.player.stagger = maxf(mon.player.stagger, 0.07)
			if _preso <= 0.0 or not live:
				_preso = 0.0
				if GameAudio.current:
					GameAudio.current.hit(0.20, 0.10, 2600.0, 900.0, 0.5, "bandpass")
		else:
			_laco.set_meta("f", float(_laco.get_meta("f", 0.0)) + dt)
			if float(_laco.get_meta("f")) > 0.28:
				_laco.queue_free()
				_laco = null
				return
		_laco.queue_redraw()


func limpa() -> void:
	for b in _voa:
		b.no.queue_free()
	_voa.clear()
	_preso = 0.0
	if _laco:
		_laco.queue_free()
		_laco = null


# ---------------------------------------------------------------- corpo
func desenha(m: Dictionary, spr: Sprite2D, _sc: float, dt: float) -> void:
	spr.rotation = 0.0
	spr.skew = 0.0
	var p := float(m.get("par", 0.0))
	if m.t == "cr_slime" and not m.dead:
		var q := 0.018 * sin(mon.time * 3.0 + m.id)
		var ci := 0.0
		match str(m.st):
			"pula":
				var u := clampf(p / float(m.dur), 0.0, 1.0)
				q = 0.26 * pow(1.0 - u, 1.5) - 0.02
				ci = 0.20 * clampf(m.fx / 90.0, -1.0, 1.0) * sin(PI * u)
			"chase":
				if m.cd < 0.26:                   # encolhe antes de saltar
					q = -0.28
			"dura":
				q = 0.05
			_:
				var w := fposmod(float(m.get("passo", 0.0)) * TAU, TAU)
				if m.an == "Idle" and float(m.get("passo", 0.0)) > 0.0:
					q = 0.13 * sin(w)
					ci = 0.07 * signf(m.fx) * cos(w)
		var e := float(m.get("est", 0.0))
		var ev := float(m.get("estv", 0.0))
		var i := float(m.get("inc", 0.0))
		var iv := float(m.get("incv", 0.0))
		var h := minf(dt, 0.05) / 4.0
		for _k in 4:
			ev += ((q - e) * 210.0 - ev * 10.5) * h
			e += ev * h
			iv += ((ci - i) * 170.0 - iv * 9.0) * h
			i += iv * h
		m.est = clampf(e, -0.46, 0.42)
		m.estv = ev
		m.inc = clampf(i, -0.4, 0.4)
		m.incv = iv
		spr.scale *= Vector2(1.0 / sqrt(1.0 + m.est), 1.0 + m.est)
		spr.skew = m.inc
		m.brilho = maxf(0.0, float(m.get("brilho", 0.0)) - dt * 3.0)
		var du := (0.5 + 0.5 * sin(p * 9.0)) * smoothstep(0.0, 0.2, p) * (1.0 - smoothstep(2.1, 2.3, p)) if m.st == "dura" else 0.0
		var cl := 1.0 + 0.32 * du + 0.9 * float(m.brilho)
		spr.modulate = Color(cl, cl, cl * 1.03, spr.modulate.a)
		if float(m.get("dor", 0.0)) > 0.0 and m.st != "pula":
			mon.set_anim(m, "Hurt")
		return
	if m.dead:
		return
	match str(m.st):
		"salta_arma":
			spr.scale.y *= 1.0 - 0.13 * smoothstep(0.0, 0.3, p)
			spr.position.x += sin(p * 75.0) * 1.3 * smoothstep(0.16, 0.4, p)
		"salta_voa":
			var k := clampf(p / float(m.dur), 0.0, 1.0)
			spr.scale *= Vector2(1.0 - 0.06 * sin(PI * k), 1.0 + 0.09 * sin(PI * k))
		"salta_pousa":
			spr.scale *= Vector2(1.0 + 0.10 * exp(-p * 9.0), 1.0 - 0.18 * exp(-p * 9.0) * cos(p * 22.0))
		"pisa":
			if p > 0.55 and p < 0.90:
				spr.position.x += sin(p * 80.0) * 1.2
			elif p >= 0.93:
				spr.scale.y *= 1.0 - 0.10 * exp(-(p - 0.93) * 10.0)
		"soco", "joga":
			if p > 0.40 and p < 0.66:
				spr.position.x += sin(p * 70.0) * 1.0
		_:
			if m.an == "Idle":
				spr.scale.y *= 1.0 + 0.014 * sin(mon.time * 2.4 + m.id)


# brilho de cada um, por cima da penumbra
func luz(it: Interior, focos: Array, v: Rect2) -> void:
	for m in mon.list:
		if not nosso(str(m.t)) or not v.has_point(Vector2(m.x, m.y)):
			continue
		var f: float = float(m.fade) * (0.85 + 0.15 * sin(mon.time * 2.1 + m.id)) * (1.0 - smoothstep(0.1, 0.6, float(m.deadT)) if m.dead else 1.0)
		var r := 92.0 if m.t in ["cr_golem", "cr_couracada"] else 66.0
		var c := Vector2(m.x, m.y - float(m.z) - float(m.markZ) * 0.55)
		var g := 0.08
		if m.st == "dura":
			g = 0.34 + 0.10 * sin(float(m.par) * 9.0)
			var q := pow(maxf(0.0, sin(float(m.par) * 5.0)), 8.0)      # uma estrela corre pelas facetas
			var e := c + Vector2(sin(float(m.par) * 2.6) * 22.0, -16.0)
			for w in [Vector2(20, 0), Vector2(0, 20)]:
				it._luz.draw_line(e - w * q, e + w * q, Color(1, 1, 1, 0.95 * q), 1.5, true)
		it._brilho(it.torre._clara, c, r, r * 0.86, Color(0.55, 0.86, 1.0, g * f))
		focos.append([c, r * 1.3, 0.50 * f])
	for b in _voa:
		if b.fim <= 0.0:
			it._brilho(it.torre._clara, b.no.position - Vector2(0, 50), 58, 52, Color(0.60, 0.88, 1.0, 0.22))
