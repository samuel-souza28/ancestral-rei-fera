extends Node2D
# As Habilidades Ancestrais: cinco feras fantasmas (vídeos do Samuel, tools/arte_ancestrais.py). Uma por vez; o tempo anda pelos quadros do filme.
# Fênix varre a tela e dá asas ao Jin; Leviatã congela; Tigre salta de inimigo em inimigo; Tartaruga protege e explode em âmbar; Águia leva o Jin e desce.

const FERA := {"fogo": "fenix", "agua": "leviata", "raio": "tigre", "terra": "tartaruga", "vento": "aguia"}
const ESCALA := {"fogo": 0.60, "agua": 0.60, "raio": 0.52, "terra": 0.56, "vento": 0.47}
const PE := {"fogo": Vector2(640, 350), "agua": Vector2(640, 640), "terra": Vector2(640, 640), "vento": Vector2(640, 330)}      # ponto do vídeo que fica no lugar marcado
const QPS := 30.0
const MANA := 40.0
const DESCANSO := 45.0
const COR := {"fogo": Color("#ffb14a"), "agua": Color("#8fe0ff"), "raio": Color("#bfe6ff"), "terra": Color("#ffd070"), "vento": Color("#a8f4e2")}

var pod                                    # poderes.gd
var player: Node2D
var monsters: Monsters
var cd := {}                               # elemento: segundos que faltam
var agora := ""                            # a fera em cena
var f := 0.0                               # quadro do filme
var t := 0.0
var _filme := {}
var _tela: Node2D
var _mat: ShaderMaterial
var _sombra: Node2D
var _esc := 0.0                            # a cena escurece um pouco para a fera brilhar
var _onde := Vector2.ZERO
var _esp := false
var _nv := 1
var _feito := {}
var _bateu := {}
var _espera := 0.0
var _some := 0.0
# tigre
var _de := Vector2.ZERO
var _ate := Vector2.ZERO
var _alvo = null
var _saltos := 0
var _dir := 2
var _virou := false
var _etapa := ""                           # "entra" (ruge), "salta", "sai" (ruge e some no trovão)
var _rastro: Array = []                    # {p, t}: por onde o tigre passou no ar
var _racha: Array = []                     # chão eletrizado: {p, t, max, s}
# depois da fera
var asas := 0.0
var asas_max := 1.0
var casco := 0.0
var casco_max := 1.0
var _gelo: Array = []                      # {m, t, max}
var _ondas: Array = []
var _asa: Node2D
var _asa_tex: Texture2D
var _z0 := 0


func _ready() -> void:
	z_index = 9
	_sombra = Node2D.new()
	_sombra.z_as_relative = false
	_sombra.z_index = 8
	_sombra.draw.connect(_desenha_sombra)
	add_child(_sombra)
	_tela = Node2D.new()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/ancestral.gdshader")
	_tela.material = _mat
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tela.draw.connect(_desenha_fera)
	add_child(_tela)
	_asa = Node2D.new()
	_asa.name = "asas"
	var am := ShaderMaterial.new()
	am.shader = _mat.shader
	am.set_shader_parameter("corpo", 0.62)
	_asa.material = am
	_asa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_asa.visible = false
	_asa.draw.connect(_desenha_asas)
	player.add_child(_asa)


func _exit_tree() -> void:
	for k in _filme:
		_filme[k].fecha()


# os filmes dos elementos escolhidos ficam prontos na memória (3 MB cada)
func _prepara() -> void:
	for e in FERA:
		var quer: bool = pod.nv(e + "10") > 0
		if quer and not _filme.has(e):
			_filme[e] = Filme.new("res://data/anc_%s.json" % FERA[e], "res://data/anc_%s.bin" % FERA[e])
		elif not quer and _filme.has(e) and agora != e:
			_filme[e].fecha()
			_filme.erase(e)


func prontas() -> Array:                   # os elementos que têm a Ancestral aprendida, na ordem escolhida
	return pod.el.escolhidos.filter(func(e): return pod.nv(e + "10") > 0)


func mana() -> float:
	return roundf(MANA * (0.88 if Passivas.tem("m9") else 1.0) * (1.0 - Loot.ef("custo")))


func pode(e: String) -> bool:
	return agora == "" and pod.nv(e + "10") > 0 and float(cd.get(e, 0.0)) <= 0.0 and pod.vitals.v.mp >= mana() and not player.special and pod.vitals.v.hp > 0.0


func chama(e: String) -> bool:
	if not pode(e):
		return false
	_prepara()
	if not pod.lut.livre():
		pod.lut.guarda(e + "10")
		return true
	pod.vitals.v.mp -= mana()
	cd[e] = DESCANSO * pod.recarga() * (0.95 if Passivas.tem("a4") else 1.0) * (1.0 - Loot.ef("cd"))
	pod.lut.conjura(e, 0.72, 1.7, _comeca.bind(e, pod.nv(e + "10")))      # o cajado erguido por mais tempo: a esfera das Ancestrais é maior
	return true


func _comeca(e: String, nivel: int) -> void:
	agora = e
	f = 0.0
	_nv = nivel
	_feito = {}
	_bateu = {}
	_espera = 0.0
	_some = 0.0
	_onde = player.global_position
	_esp = player.dir >= 5
	if e == "agua":
		_onde = _miolo()
		_esp = player.global_position.x < _onde.x
	elif e == "terra":
		casco_max = _v(0) + 2.6                # vale desde a chamada; o nível conta depois da pancada
		casco = casco_max
	elif e == "raio":
		_saltos = int(_v(0))
		_de = player.global_position + Vector2(-70.0 if _esp else 70.0, 6.0)
		_alvo = null
		_etapa = "entra"
		_ate = _de
		_dir = 2
		_trovao(_de, 3)
	if GameAudio.current:
		GameAudio.current.file("anc_" + ("tigre_ruge" if e == "raio" else FERA[e]), 1.7, 1.0)
	player.shake = maxf(player.shake, 0.20)


func _v(i: int) -> float:
	return pod.Regras.valor(agora + "10", _nv, i)


func _forca(parte: float) -> float:
	return pod.forca(_v(0 if agora == "vento" else 1) * parte * 1.5, agora)


# ---------------------------------------------------------------- inimigos
func _vivos(p: Vector2, raio: float) -> Array:
	var l := []
	for m in monsters.list:
		if not m.dead and not m.has("aliada") and Vector2(m.x - p.x, (m.y - p.y) * 1.3).length() < raio + float(Monsters.MON_T[m.t].r):
			l.append(m)
	return l


func _miolo() -> Vector2:                  # onde está o grupo de inimigos mais perto do Jin
	var P := player.global_position
	var l := _vivos(P, 430.0)
	if l.is_empty():
		return P + Vector2(-190.0 if _esp else 190.0, 0.0)
	l.sort_custom(func(a, b): return P.distance_squared_to(Vector2(a.x, a.y)) < P.distance_squared_to(Vector2(b.x, b.y)))
	var c := Vector2(l[0].x, l[0].y)
	var s := Vector2.ZERO
	var n := 0
	for m in l:
		if c.distance_to(Vector2(m.x, m.y)) < 240.0:
			s += Vector2(m.x, m.y)
			n += 1
	return s / n


func _golpeia(m: Dictionary, d: float, de: Vector2, kb: float) -> void:
	if m.dead or m.has("aliada"):
		return
	var u := (Vector2(m.x, m.y) - de).normalized()
	pod._dentro = true
	monsters.damage(m, d, u.x, u.y, kb, "el_" + agora)
	pod._dentro = false


func _uma_vez(k: String, q: float) -> bool:
	if f < q or _feito.has(k):
		return false
	_feito[k] = true
	return true


# ---------------------------------------------------------------- o tempo
func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if player == null or pod == null or pod.el == null:
		return
	t += dt
	for e in cd:
		cd[e] = maxf(0.0, cd[e] - dt)
	if Engine.get_process_frames() % 30 == 0:
		_prepara()
	asas = maxf(0.0, asas - dt)
	casco = maxf(0.0, casco - dt)
	_asa.visible = asas > 0.0
	if _asa.visible:
		var costas: bool = player.dir in [0, 1, 7]
		_asa.show_behind_parent = not costas
		if not costas and _asa.get_index() > 1:
			player.move_child(_asa, 0)
		elif costas and _asa.get_index() < player.get_child_count() - 1:
			player.move_child(_asa, -1)
		_asa.queue_redraw()
	_esc = move_toward(_esc, 1.0 if agora != "" and _some <= 0.0 else 0.0, dt * 2.6)
	_sombra.visible = _esc > 0.0
	if _sombra.visible:
		_sombra.queue_redraw()
	for l in [_gelo, _ondas, _rastro, _racha]:
		for i in range(l.size() - 1, -1, -1):
			l[i].t += dt
			if l[i].t > float(l[i].get("max", 0.45 if is_same(l, _rastro) else 0.6)) or (l[i].has("m") and l[i].m.dead):
				l.remove_at(i)
	if agora != "" and pod.vitals.v.hp <= 0.0:      # o Jin caiu: a fera se despede
		_fim()
	if agora != "":
		_cena(dt)
	_tela.visible = agora != ""
	_tela.queue_redraw()
	if not _gelo.is_empty() or not _ondas.is_empty() or not _racha.is_empty() or not _rastro.is_empty() or casco > 0.0 or _tinha:
		queue_redraw()


func _cena(dt: float) -> void:
	var fm: Filme = _filme[agora]
	var cena := "a" if agora != "raio" else ("t%d" % _dir if _etapa == "salta" else "ruge")
	var n := fm.total(cena)
	var i := mini(int(f), n - 1)
	var dep := []
	for k in range(1, 13):
		if i + k < n:
			dep.append([cena, i + k])
	if agora == "raio" and i > n - 9:            # já abre o começo do próximo salto
		for k in 5:
			dep.append(["t%d" % _dir if _saltos > 1 or _etapa == "entra" else "ruge", k])
	fm.mostra(cena, i, dep, dt, i in [40, 46, 92, 98, 100] and agora in ["agua", "terra", "vento"], _espera > 0.25)
	if fm.falta:                                  # o celular ainda está abrindo o quadro: espera por ele
		_espera += dt
		if fm.tex == null or _espera < 0.6:
			return
	_espera = 0.0
	match agora:
		"fogo": _fenix()
		"agua": _leviata()
		"terra": _tartaruga()
		"vento": _aguia()
		"raio": _tigre()
	f += dt * QPS * (1.18 if agora == "raio" else 1.0)
	if f >= n:
		if agora == "raio" and _proximo_salto():
			return
		_fim()


func _fim() -> void:
	if agora == "vento":
		player.special = false
		player.jump_z = 0.0
	if agora == "terra":
		player.z_index = _z0
	agora = ""
	_filme.values().map(func(x): x.tex = null; x.img = -1)


# 24 nasce | 52 sai pela frente | 92 volta varrendo | grito e asas
func _fenix() -> void:
	var P := player.global_position
	var s := -1.0 if _esp else 1.0
	if f < 24.0:
		_onde = P + Vector2(0, -95)
	elif f < 52.0:
		var u := (f - 24.0) / 28.0
		_onde = P + Vector2(s * 900.0 * u * u, -95.0 + 55.0 * sin(u * PI))
	elif f < 92.0:
		var u := (f - 52.0) / 40.0
		_onde = P + Vector2(-s * 900.0 * pow(1.0 - u, 1.7), -95.0 + 60.0 * sin(u * PI))
	else:
		_onde = P + Vector2(0, -95.0 - 24.0 * smoothstep(92.0, 112.0, f))
	if f > 26.0 and f < 92.0:
		var ida := "i" if f < 52.0 else "v"
		for m in _vivos(P, 720.0):
			var k := ida + str(m.id)
			if not _bateu.has(k) and absf(m.x - _onde.x) < 120.0 and absf(m.y - P.y) < 330.0:
				_bateu[k] = true
				_golpeia(m, _forca(0.5), Vector2(_onde.x - s * 60.0, m.y), 120.0)
				pod.pas.queima(m, 3.0)
				m["el_q"] = maxf(float(m.get("el_q", 0.0)), 14.0)
		for k in 3:
			pod.fire.parts.append({"x": _onde.x - s * randf_range(0, 130), "y": P.y + randf_range(-30, 40), "z": randf_range(20, 120), "vx": -s * 60.0, "vy": 0.0, "vz": randf_range(-30, 40), "life": 0.6, "age": 0.0, "col": "fire", "r": 1.6 + randf() * 2.2})
	if _uma_vez("asas", 107.0):
		asas_max = _v(0)
		asas = asas_max
		player.shake = maxf(player.shake, 0.25)
		_ondas.append({"p": P, "t": 0.0, "r": 210.0, "c": COR.fogo})


func _leviata() -> void:
	if _uma_vez("onda", 12.0):
		player.shake = maxf(player.shake, 0.22)
		_ondas.append({"p": _onde, "t": 0.0, "r": 230.0, "c": COR.agua})
	if _uma_vez("sopro", 62.0):
		player.shake = maxf(player.shake, 0.40)
		_ondas.append({"p": _onde, "t": 0.0, "r": 330.0, "c": COR.agua})
		for m in _vivos(_onde, 310.0):
			_golpeia(m, _forca(0.6), _onde, 40.0)
			if not m.dead and monsters.atordoa(m, _v(0)):
				_gelo.append({"m": m, "t": 0.0, "max": float(m.tonto)})
	if _uma_vez("queda", 116.0):
		player.shake = maxf(player.shake, 0.30)
		_ondas.append({"p": _onde, "t": 0.0, "r": 300.0, "c": COR.agua})
		for m in _vivos(_onde, 300.0):
			_golpeia(m, _forca(0.4), _onde, 160.0)


func _tartaruga() -> void:
	if _uma_vez("z", 0.0):
		_z0 = player.z_index
		player.z_index = 10                       # o Jin fica à frente da guardiã
	_onde = player.global_position + Vector2(0, -8)
	if _uma_vez("pancada", 82.0):
		player.shake = maxf(player.shake, 0.55)
		for k in 3:
			_ondas.append({"p": _onde, "t": -0.12 * k, "r": 340.0, "c": COR.terra})
		for m in _vivos(_onde, 340.0):
			_golpeia(m, _forca(1.0), _onde, 300.0)
			if not m.dead:
				monsters.atordoa(m, 1.2)


# 46 nasce | 92 sobe com o Jin | 112 cai com ele
func _aguia() -> void:
	var P := player.global_position
	if f >= 44.0 and f < 116.0:
		player.special = true
	var alto := 84.0 * smoothstep(48.0, 90.0, f) * (1.0 - pow(clampf((f - 98.0) / 14.0, 0.0, 1.0), 2.0))
	if f >= 44.0 and f < 112.0:
		player.jump_z = maxf(0.01, alto)
		player.jump_v = 0.0
	if f < 92.0:
		_onde = P + Vector2(0, -140.0 - alto)
	else:
		_onde = P + Vector2(0, lerpf(-224.0, -10.0 - 95.0 * ESCALA.vento, pow(clampf((f - 92.0) / 20.0, 0.0, 1.0), 2.0)))
	if _uma_vez("rajada", 112.0):
		player.jump_z = 0.0
		player.shake = maxf(player.shake, 0.60)
		for k in 2:
			_ondas.append({"p": P, "t": -0.12 * k, "r": 360.0, "c": COR.vento})
		for m in _vivos(P, 350.0):
			_golpeia(m, _forca(1.0), P, 420.0)
	if f >= 116.0 and player.special:
		player.special = false


# ---------- tigre ----------
func _mira() -> bool:
	var P := player.global_position
	var l := _vivos(P, 560.0)
	if l.is_empty():
		return false
	var outro = null
	var d0 := 1e9
	for m in l:
		var d := _de.distance_to(Vector2(m.x, m.y))
		if _alvo != null and is_same(m, _alvo) and l.size() > 1:
			continue
		d += 160.0 * int(_bateu.get(m.id, 0))      # prefere quem apanhou menos
		if d < d0:
			d0 = d
			outro = m
	_alvo = outro
	var q := Vector2(_alvo.x, _alvo.y)
	if _de.distance_to(q) < 90.0:                 # em cima dele: atravessa e volta
		var a := randf_range(-0.6, 0.6) + (0.0 if _de.x < q.x else PI)
		_ate = q + Vector2(cos(a), sin(a) * 0.7) * 95.0
	else:
		_ate = q - (q - _de).normalized() * 18.0
	_aponta()
	return true


func _aponta() -> void:
	var antes := [_dir, _esp]
	var d := _ate - _de
	_esp = d.x < 0.0
	var a := rad_to_deg(atan2(-d.y, absf(d.x)))      # 90 = para cima
	_dir = 4 if a > 67.0 else (3 if a > 22.0 else (2 if a > -22.0 else (1 if a > -67.0 else 0)))
	_virou = antes != [_dir, _esp] or _etapa != "salta" or _feito.is_empty()


func _proximo_salto() -> bool:
	if _etapa == "sai":
		return _sai()
	if _etapa == "salta":
		_saltos -= 1
	else:
		_etapa = "salta"
	if _saltos <= 0:
		return _despede()
	_de = _ate
	if not _mira():
		return _despede()
	f = 0.0
	_feito = {}
	return true


func _despede() -> bool:                          # o rugido final
	_etapa = "sai"
	_de = _ate
	f = 0.0
	_feito = {}
	return true


func _sai() -> bool:                              # some num relâmpago
	_trovao(_ate, 3)
	return false


# trovões que caem num ponto, com o chão eletrizado
func _trovao(p: Vector2, n: int) -> void:
	for i in n:
		pod.raio(p + Vector2((i - (n - 1) / 2.0) * 46.0 + randf_range(-14, 14), -360.0), p + Vector2((i - (n - 1) / 2.0) * 16.0, -6.0), 1.5 + 0.5 * n / 3.0)
	_ondas.append({"p": p, "t": 0.0, "r": 90.0 + 45.0 * n, "c": COR.raio})
	_racha.append({"p": p, "t": 0.0, "max": 0.9 + 0.25 * n, "s": randi(), "r": 62.0 + 24.0 * n})
	for i in 10 + 8 * n:
		var a := randf() * TAU
		pod.fire.parts.append({"x": p.x, "y": p.y, "z": 6.0, "vx": cos(a) * randf_range(60, 210), "vy": sin(a) * randf_range(30, 110), "vz": randf_range(40, 170), "life": 0.5 + randf() * 0.3, "age": 0.0, "col": "moon", "r": 1.1 + randf() * 1.3})


func _tigre() -> void:
	if _etapa != "salta":
		_onde = _de
		if _uma_vez("ruge", 9.0):
			player.shake = maxf(player.shake, 0.45)
			for k in 3:
				_ondas.append({"p": _de - Vector2(0, 30), "t": -0.09 * k, "r": 260.0, "c": COR.raio})
			if _etapa == "sai" and GameAudio.current:
				GameAudio.current.file("anc_tigre_ruge", 1.6, 1.0)
			var boca := _de + Vector2(-62.0 if _esp else 62.0, -96.0)
			for m in _vivos(_de, 280.0):          # os raios do rugido acham quem está perto
				pod.raio(boca, Vector2(m.x, m.y - 22.0 - float(m.z)), 1.0)
				_golpeia(m, _forca(0.4), _de, 30.0)
				monsters.atordoa(m, 0.7)
		return
	var ultimo := _saltos == 1
	if _alvo != null and not _alvo.dead and f < 9.0 and _de.distance_to(Vector2(_alvo.x, _alvo.y)) >= 90.0:      # o alvo anda: o tigre corrige antes de saltar
		var q := Vector2(_alvo.x, _alvo.y)
		_ate = q - (q - _de).normalized() * 18.0
	var u := smoothstep(5.0, 24.0, f)
	_onde = _de.lerp(_ate, u) - Vector2(0, sin(u * PI) * minf(70.0, 18.0 + _de.distance_to(_ate) * 0.16))
	if f > 6.0 and f < 24.0:
		var q := _onde - Vector2(0, 58)
		for k in 3:                                # pontos bem juntos: o rastro treme como raio mesmo com poucos quadros
			_rastro.append({"p": (_rastro[-1].p as Vector2).lerp(q, (k + 1) / 3.0) if not _rastro.is_empty() and _rastro[-1].t < 0.2 and _rastro[-1].p.distance_to(q) < 160.0 else q, "t": 0.0})
	if _uma_vez("pata", 24.0):
		player.shake = maxf(player.shake, 0.50 if ultimo else 0.24)
		_trovao(_ate, 5 if ultimo else 1)
		if GameAudio.current:
			GameAudio.current.file("anc_tigre", 1.7 if ultimo else 1.3)
		var perto := _vivos(_ate, 170.0 if ultimo else 82.0)
		var pula := 0
		for m in _vivos(_ate, 270.0):             # o trovão salta para os inimigos em volta
			if pula < 3 and not perto.any(func(o): return is_same(o, m)):
				pula += 1
				pod.raio(_ate - Vector2(0, 30), Vector2(m.x, m.y - 24.0 - float(m.z)), 0.9)
				_golpeia(m, _forca(0.35), _ate, 40.0)
		for m in perto:
			_bateu[m.id] = int(_bateu.get(m.id, 0)) + 1
			_golpeia(m, _forca(2.0 if ultimo else 1.0), _de, 260.0 if ultimo else 90.0)
			if not m.dead:
				monsters.atordoa(m, 1.2 if ultimo else 0.5)


# ---------------------------------------------------------------- o que muda no Jin
func protege() -> bool:                           # ninguém fere o Jin
	return casco > 0.0 or (agora == "vento" and f > 40.0)


func passo() -> float:
	return 1.25 if asas > 0.0 else 1.0


func dano(kind: String) -> float:
	return 1.25 if asas > 0.0 and kind in ["fogo", "garras", "rugido", "punhos", "pisadas"] else 1.0


# ---------------------------------------------------------------- desenho
func _vista() -> Rect2:
	var vp := get_viewport()
	var inv := vp.get_canvas_transform().affine_inverse()
	return (inv * Rect2(Vector2.ZERO, vp.get_visible_rect().size)).grow(40.0)


func _desenha_sombra() -> void:
	_sombra.draw_rect(_vista(), Color(0.01, 0.02, 0.05, 0.44 * smoothstep(0.0, 1.0, _esc)))


func _ancora() -> Vector2:
	if agora == "raio":                          # o meio das patas ao sair e ao cair foi medido no filme
		var p: Dictionary = _filme.raio.info.filmes.pe
		if _etapa != "salta":
			return Vector2(p.ruge[0], p.ruge[1])
		var l: Array = p.salto[_dir]
		return Vector2(l[0][0], l[0][1]).lerp(Vector2(l[1][0], l[1][1]), smoothstep(6.0, 24.0, f)).lerp(Vector2(l[2][0], l[2][1]), smoothstep(25.0, 33.0, f))
	return PE[agora]


func _desenha_fera() -> void:
	if agora == "" or not _filme.has(agora):
		return
	var fm: Filme = _filme[agora]
	if fm.tex == null:
		return
	var k: float = ESCALA[agora]
	var a := _ancora()
	var al := 1.0
	if agora == "raio":
		al = 1.0
		if _etapa == "entra":
			al = smoothstep(0.0, 4.0, f)
		elif _etapa == "sai":
			al = 1.0 - smoothstep(27.0, 32.0, f)
	var q := fm.lugar(fm.cena, fm.indice())
	_mat.set_shader_parameter("brilho", 1.0 + (0.55 * (1.0 - smoothstep(0.0, 4.0, f)) if agora == "raio" and _virou else 0.0))      # cada pose nova chega num clarão
	_mat.set_shader_parameter("t", fmod(t, 60.0))
	var vira := _esp and agora in ["fogo", "raio", "agua"]
	_tela.draw_set_transform(to_local(_onde), 0.0, Vector2(-k if vira else k, k))
	if fm.velha and fm.troca > 0.0:
		_tela.draw_texture_rect(fm.velha, Rect2(fm.velha_r.position - a, fm.velha_r.size), false, Color(1, 1, 1, fm.troca * al))
		al *= 1.0 - fm.troca * 0.75
	_tela.draw_texture_rect(fm.tex, Rect2(q.position - a, q.size), false, Color(1, 1, 1, al))


var _tinha := false
func _draw() -> void:
	_tinha = not _gelo.is_empty() or not _ondas.is_empty() or not _racha.is_empty() or not _rastro.is_empty() or casco > 0.0
	for c in _racha:                                # rachaduras de luz no chão, que piscam e se apagam
		var u: float = c.t / c.max
		var rn := RandomNumberGenerator.new()
		rn.seed = c.s
		var abre := smoothstep(0.0, 0.12, u)
		var a := (1.0 - u) * (0.72 + 0.28 * sin(t * 46.0))
		for i in 8:
			var b := i * TAU / 8.0 + rn.randf_range(-0.25, 0.25)
			var pt := PackedVector2Array()
			var L: float = c.r * rn.randf_range(0.55, 1.0) * abre
			for j in 6:
				var q := Vector2.from_angle(b + rn.randf_range(-0.22, 0.22)) * L * j / 5.0
				pt.append(to_local(c.p + Vector2(q.x, q.y * 0.56)))
			draw_polyline(pt, Color(0.10, 0.12, 0.20, 0.55 * (1.0 - u)), 4.6, true)
			draw_polyline(pt, Color(0.42, 0.70, 1.0, 0.65 * a), 5.0, true)
			draw_polyline(pt, Color(1.0, 0.97, 0.78, a), 2.0, true)
	if _rastro.size() > 2:                           # o rastro do salto: três fios de raio que tremem
		for k in 3:
			var pt := PackedVector2Array()
			var cs := PackedColorArray()
			for r in _rastro:
				var v: float = 1.0 - r.t / 0.45
				pt.append(to_local(r.p + Vector2(randf_range(-9, 9), (k - 1) * 26.0 + randf_range(-10, 10))))
				cs.append(Color([Color("#6fb4ff"), Color("#fff0a8"), Color("#a8e0ff")][k], v * 0.85))
			draw_polyline_colors(pt, cs, 2.4 - 0.4 * k, true)
			for j in cs.size():
				cs[j].a *= 0.30
			draw_polyline_colors(pt, cs, 9.0, true)
	for o in _ondas:                                # onda de luz que se abre no chão
		if o.t < 0.0:
			continue
		var u: float = o.t / 0.6
		var r: float = o.r * (1.0 - pow(1.0 - u, 2.4))
		var p := to_local(o.p)
		draw_set_transform(p, 0.0, Vector2(1.0, 0.56))
		for w in [[16.0, 0.16], [6.0, 0.40], [2.0, 0.85]]:
			draw_arc(Vector2.ZERO, r, 0, TAU, 72, Color(o.c, w[1] * (1.0 - u)), w[0] * (1.0 - 0.5 * u), true)
		draw_set_transform(Vector2.ZERO)
	for g in _gelo:                                 # preso no gelo: cristais em volta do bicho
		var m: Dictionary = g.m
		var T: Dictionary = Monsters.MON_T[m.t]
		var a := smoothstep(0.0, 0.18, g.t) * (1.0 - smoothstep(g.max - 0.25, g.max, g.t))
		var r := float(T.r) * 0.9 + 8.0
		var p := to_local(Vector2(m.x, m.y + 4.0))
		for i in 7:
			var x := (i / 6.0 - 0.5) * 2.0
			var h := (30.0 + r * 0.55) * (1.0 - 0.45 * absf(x)) * (0.8 + 0.2 * sin(i * 2.7)) * a
			Leao.cristal(self, p + Vector2(x * r, (1.0 - absf(x)) * 8.0 - h * 0.42), h * 0.62, h * 0.20, x * 0.45, 0.62 * a, t + i)
	if casco > 0.0 and (agora != "terra" or f > 82.0):      # o casco de âmbar em volta do Jin: gomos de luz
		var P := to_local(player.global_position - Vector2(0, 50.0 + float(player.jump_z)))
		var a := minf(1.0, casco / 0.5) * (0.75 + 0.25 * sin(t * 4.0)) * (smoothstep(82.0, 100.0, f) if agora == "terra" else 1.0)
		draw_set_transform(P, 0.0, Vector2(0.80, 1.0))
		draw_circle(Vector2.ZERO, 64.0, Color(1.0, 0.72, 0.22, 0.10 * a), true, -1.0, true)
		for w in [[9.0, 0.14], [3.5, 0.40], [1.3, 0.9]]:
			draw_arc(Vector2.ZERO, 64.0, 0, TAU, 60, Color(1.0, 0.82, 0.42, w[1] * a), w[0], true)
		for i in 6:
			var b := i * TAU / 6.0 + t * 0.25
			var c := Vector2(cos(b), sin(b))
			var h := PackedVector2Array()
			for j in 7:
				h.append(c * 36.0 + Vector2.from_angle(j * TAU / 6.0 + b) * 19.0)
			draw_polyline(h, Color(1.0, 0.86, 0.50, 0.34 * a), 1.4, true)
		draw_set_transform(Vector2.ZERO)


func _desenha_asas() -> void:
	if _asa_tex == null:
		_asa_tex = load("res://assets/hud/anc_asa.png")
	var a := minf(smoothstep(0.0, 0.35, asas_max - asas), smoothstep(0.0, 0.6, asas))
	var ab := smoothstep(0.0, 0.5, asas_max - asas)
	var bate := sin(t * (9.0 if player.moving else 4.2))
	var lado: bool = player.dir in [2, 6]
	var y: float = -56.0 - float(player.jump_z)
	for l: float in [-1.0, 1.0]:
		var larg := (0.30 if lado else 0.34) * (0.82 + 0.18 * bate) * ab
		if player.dir in [1, 3] and l > 0.0 or player.dir in [5, 7] and l < 0.0 or lado and l == (1.0 if player.dir == 2 else -1.0):
			larg *= 0.55                                # a asa de longe aparece menor
		_asa.draw_set_transform(Vector2(l * 5.0, y), l * (0.10 - 0.16 * bate), Vector2(-l * larg, 0.34 * (0.94 + 0.06 * bate)))
		_asa.draw_texture_rect(_asa_tex, Rect2(-300, -330, 300, 400), false, Color(1, 1, 1, a))
	_asa.draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- luz na noite e nas cavernas
func luzes() -> Array:
	var l := []
	if agora != "" and _esc > 0.0:
		l.append([_onde - Vector2(0, 90.0 if agora in ["agua", "terra"] else 10.0), 300.0 if agora != "raio" else 170.0, 0.75 * _esc])
	elif asas > 0.0 or casco > 0.0:
		l.append([player.global_position - Vector2(0, 45), 130.0, 0.55])
	return l


func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	if agora == "" or not _filme.has(agora) or _filme[agora].tex == null:
		return
	var fm: Filme = _filme[agora]
	var k: float = ESCALA[agora]
	var q := fm.lugar(fm.cena, fm.indice())
	var a := _ancora()
	var vira := _esp and agora in ["fogo", "raio", "agua"]
	var r := Rect2((q.position - a) * k, q.size * k)
	if vira:
		r.position.x = -r.position.x - r.size.x
	r.position += _onde
	nl.add_region(fm.tex, Rect2(Vector2.ZERO, fm.tex.get_size()), r, night * 0.45, false, vira)
