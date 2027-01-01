class_name Gelo
extends Node
# Monstros da Catarata de Cristal e da caverna: a slime de cristal azul-ciano (atira estilhaços) e a geleia grande
# (leque de estilhaços e onda de espinhos no chão; ao morrer se parte em duas slimes). O corpo das duas solta espinhos
# de perto, e todo golpe de gelo deixa o Jin lento. De dia são dóceis (só reagem se apanharem); à noite atacam e ficam mais fortes.
# [tipo, ponto na arte da sala, só depois da memória do Jin bebê]
const NASCE := {"catarata": [["slimecristal", Vector2(400, 930), false], ["slimecristal", Vector2(1010, 1345), false], ["slimecristal", Vector2(1420, 1330), false],
		["slimecristal", Vector2(2220, 880), true], ["geleiacristal", Vector2(2330, 1120), true]],
	"gruta1": [],
	"gruta2": [],
	"gruta3": [],
	"gruta4": [],
	"gruta5": [],
	"cabana": [],
	"caverna": [["slimecristal", Vector2(860, 760), false], ["slimecristal", Vector2(720, 1180), false], ["slimecristal", Vector2(1960, 1200), false], ["geleiacristal", Vector2(1260, 1130), false]]}
const VOLTA := 150.0            # segundos até um derrotado nascer de novo
const VEL := 270.0              # estilhaço

var mon: Monsters
var chefe: ChefeCristal
var tatu: Node                  # chefe_tatu.gd: 1o andar das Cavernas de Âmbar
var salamandra: Node            # chefe_salamandra.gd: 2o andar
var rei: Node                  # chefe_rei.gd: 3o andar
var rainha: Node               # chefe_rainha.gd: 5o andar
var sala := ""                  # sala com monstros em que o Jin está
var pausa := false              # a memória do Jin bebê esconde todos
var t := 0.0
var _mortos := {}               # "sala:i" -> quando caiu
var _tiros: Array = []          # {no, x, y, vx, vy, v, dono}
var _brota: Array = []          # espinhos marcados: {t, x, y, r, dono}
var _tex: Texture2D
var _esp: Array = []
var _nos: Array = []
var _luz: Texture2D


func _ready() -> void:
	chefe = ChefeCristal.new()
	chefe.gelo = self
	chefe.name = "ChefeCristal"
	add_child(chefe)
	tatu = preload("res://scripts/chefe_tatu.gd").new()
	tatu.gelo = self
	tatu.name = "ChefeTatu"
	add_child(tatu)
	salamandra = load("res://cenas/salamandra.tscn").instantiate()
	salamandra.gelo = self
	add_child(salamandra)
	rei = preload("res://scripts/chefe_rei.gd").new()
	rei.gelo = self
	rei.name = "ChefeRei"
	add_child(rei)
	rainha = preload("res://scripts/chefe_rainha.gd").new()
	rainha.gelo = self
	rainha.name = "ChefeRainha"
	add_child(rainha)


# quem comanda este chefe
func mestre(tipo: String) -> Node:
	return rainha if tipo == "rainhacristal" else rei if tipo == "chefecogumelo" else tatu if tipo == "chefetatu" else (salamandra if tipo == "salamandra" else chefe)


# algum chefe em luta?
func em_luta() -> bool:
	return chefe.luta or tatu.luta or salamandra.luta or rei.luta or rainha.luta


# 1 de dia, 1,4 à noite: dano, resistência, velocidade e pressa de lançar magia
func bravo() -> float:
	return 1.4 if mon.clk_slime_wild(mon.clk) else 1.0


func _it() -> Interior:
	return mon.main.torre.interior if mon.main.torre else null


# o Jin entrou ou saiu de uma sala com monstros?
func vigia(dt: float) -> void:
	t += dt
	var s := ""
	if mon.main.torre and mon.main.torre.ativo:
		s = _it().sala
	if not NASCE.has(s):
		s = ""
	if s == sala:
		return
	for m in mon.list:
		mon._free_node(m)
		m.gone = true
	mon.list.clear()
	_limpa()
	sala = s
	chefe.some()
	tatu.some()
	salamandra.some()
	rei.some()
	rainha.some()
	if s != "":
		var i := 0
		for d in NASCE[s]:
			var k := "%s:%d" % [s, i]
			i += 1
			if (d[2] and not mon.main.torre._vista.has("lembranca")) or t - float(_mortos.get(k, -1e9)) < VOLTA:
				continue
			_poe(d[0], Interior.mundo(s, d[1]), k)


func _poe(tipo: String, p: Vector2, k := "") -> Dictionary:
	var m := mon.spawn(tipo, p.x, p.y)
	if not m.is_empty():
		m.casa = p
		m.chave = k
		m.mcd = randf_range(1.0, 2.4)
	return m


func _limpa() -> void:
	for b in _tiros:
		b.no.queue_free()
	_tiros.clear()
	_brota.clear()
	if mon.salao:
		mon.salao.limpa()
	for n in _nos:
		if is_instance_valid(n):
			n.queue_free()
	_nos.clear()


func livre(x: float, y: float) -> bool:
	var it := _it()
	for o in [Vector2(0, 0), Vector2(-16, 0), Vector2(16, 0), Vector2(0, -8)]:
		if it._barra(sala, x + o.x, y + o.y):
			return false
	return true


# ---------- as magias ----------
func decide(m: Dictionary, dist: float, dx: float, dy: float, dt: float) -> bool:
	m.mcd = float(m.get("mcd", 1.5)) - dt
	if m.mcd > 0.0 or mon.player.stagger > 0.0:
		return false
	var grande: bool = int(Monsters.MON_T[m.t].gelo) == 2
	if dist < (110.0 if grande else 96.0) or dist > (430.0 if grande else 340.0):
		return false
	m.st = "mag"
	m.at = 0.0
	m.hit = false
	m.fx = dx
	m.fy = dy
	m.magia = "leque" if not grande else ("onda" if not (m.get("magia", "leque") == "onda") else "leque")
	mon.set_anim(m, Monsters.MON_T[m.t].a.attack)
	m.at = 0.0
	if m.magia == "onda":
		_onda(m)
	_som_junta(mon._vol(m.x, m.y))
	return true


func magia(m: Dictionary, _dt: float, aggro: bool) -> void:
	var T: Dictionary = Monsters.MON_T[m.t]
	mon.set_anim(m, T.a.attack)
	var al := mon.anim_len(m, T.a.attack)
	if not m.hit and m.at >= al * 0.40:
		m.hit = true
		if m.magia == "leque":
			_atira(m)
	if m.at >= al:
		m.st = "chase" if aggro else "wander"
		m.cd = 0.5
		m.mcd = (randf_range(2.6, 3.8) if int(T.gelo) == 1 else randf_range(2.2, 3.2)) / bravo()


func _atira(m: Dictionary, n := 5, alt := 44.0) -> void:
	var grande: bool = int(Monsters.MON_T[m.t].gelo) == 2
	var p: Vector2 = mon.player.global_position
	if not grande:
		alt = 18.0
	var a := atan2(p.y - m.y, p.x - m.x)
	for k in (range(-(n / 2), n / 2 + 1) if grande else [0]):
		var an := a + float(k) * 0.24
		if _tex == null:
			_tex = load("res://assets/vfx/gelo_estilhaco.png")
		var no := Node2D.new()
		var g := Sprite2D.new()
		g.texture = _textura_luz()
		g.scale = Vector2(1.9, 1.5) * (1.25 if grande else 1.0)
		Torre._soma(g)
		no.add_child(g)
		var s := Sprite2D.new()
		s.texture = _tex
		s.rotation = an
		s.scale = Vector2.ONE * (0.92 if grande else 0.72)
		no.add_child(s)
		mon.ysort.add_child(no)
		var b := {"no": no, "x": m.x + cos(an) * 26.0, "y": m.y + sin(an) * 18.0, "z": alt, "cai": maxf(26.0, alt * 0.9), "vx": cos(an) * VEL, "vy": sin(an) * VEL, "v": 1.9, "dono": m, "rasto": 0.0, "pow": float(Monsters.MON_T[m.t].pow) * (0.55 if grande else 0.7)}
		_tiros.append(b)
		_leva(b)
	_som_solta(mon._vol(m.x, m.y))


func _textura_luz() -> Texture2D:
	if _luz == null:
		_luz = NightLights._radial(64, [[0.0, Color(0.62, 0.90, 1, 0.85)], [0.35, Color(0.40, 0.76, 1, 0.38)], [1.0, Color(0.25, 0.55, 1, 0)]])
	return _luz


# um clarão que some
func _pisca(q: Vector2, alto: Vector2, tam: float, dura: float, a: float) -> void:
	var g := Sprite2D.new()
	g.texture = _textura_luz()
	g.position = q
	g.offset = alto / tam
	g.scale = Vector2(tam, tam)
	g.modulate.a = a
	Torre._soma(g)
	mon.ysort.add_child(g)
	_nos.append(g)
	var tw := g.create_tween().set_parallel()
	tw.tween_property(g, "modulate:a", 0.0, dura)
	tw.tween_property(g, "scale", Vector2(tam, tam) * 0.5, dura)
	tw.chain().tween_callback(func():
		_nos.erase(g)
		g.queue_free())


# brilho do corpo, criado com o monstro: poça de luz no chão e aura em volta
func acende(m: Dictionary) -> void:
	var grande: bool = int(Monsters.MON_T[m.t].gelo) == 2
	for k in 2:
		var g := Sprite2D.new()
		g.texture = _textura_luz()
		Torre._soma(g)
		var r := Vector2(4.4, 1.9) if k == 0 else Vector2(3.9, 3.7)
		g.scale = r * (1.0 if grande else 0.52)
		g.position = Vector2(0, 0.0 if k == 0 else (-56.0 if grande else -22.0))
		if k == 0:
			g.z_index = -2
		m.node.add_child(g)
		m.node.move_child(g, k)
		m["aura%d" % k] = g


func _forca(m: Dictionary) -> float:
	var f := 0.80 + 0.20 * sin(t * 2.3 + m.id * 1.7)
	if m.st == "mag" or m.st == "attack":
		f *= 1.0 + 0.9 * smoothstep(0.0, 0.5, float(m.at))
	return f * float(m.fade) * float(m.born) * (1.0 - smoothstep(0.3, 1.2, float(m.deadT)) if m.dead else 1.0) * (1.25 if bravo() > 1.0 else 1.0)


func _leva(b: Dictionary) -> void:
	b.no.position = Vector2(b.x, b.y)
	for c in b.no.get_children():
		c.position = Vector2(0, -float(b.z))


# a geleia bate no chão e uma fila de espinhos corre até onde o Jin estava (passa um pouco dele)
func _onda(m: Dictionary) -> void:
	var p: Vector2 = mon.player.global_position
	var d := Vector2(p.x - m.x, p.y - m.y)
	var n := clampi(int(d.length() / 50.0) + 2, 4, 9)
	d = d.normalized()
	for i in n:
		var q := Vector2(m.x, m.y) + d * (74.0 + 50.0 * i) + Vector2(-d.y, d.x) * (10.0 if i % 2 == 0 else -10.0)
		if not livre(q.x, q.y):
			break
		_marca(q, 0.75 + 0.085 * i, 34.0, m, 0.62 + 0.02 * i)


func _marca(q: Vector2, espera: float, r: float, m: Dictionary, sc: float) -> void:
	mon.salao.aviso(q, r, espera)
	_brota.append({"t": espera, "x": q.x, "y": q.y, "r": r, "dono": m, "sc": sc})


# de perto: o corpo solta cristais para todos os lados
func espinhos_do_corpo(m: Dictionary) -> void:
	var grande: bool = int(Monsters.MON_T[m.t].gelo) == 2
	if Vfx.current:
		Vfx.current.spawn("geloAnel", m.x, m.y, 0, {"sc": 2.2 if grande else 1.1, "layer": "ground", "alpha": 0.55})
	if grande:
		for k in 7:
			var a := TAU * k / 7.0 + 0.3
			var q := Vector2(m.x + cos(a) * 98.0, m.y + sin(a) * 56.0)
			if livre(q.x, q.y):
				_espinho(q, 0.62)
	_som_solta(mon._vol(m.x, m.y))


# uma moita de cristal brota, segura um instante e volta para o chão
func _espinho(q: Vector2, sc: float) -> void:
	if _esp.is_empty():
		for k in 3:
			_esp.append(load("res://assets/vfx/gelo_espinho_%d.png" % k))
	var no := Node2D.new()
	no.position = q
	var s := Sprite2D.new()
	s.texture = _esp[randi() % 3]
	s.offset = Vector2(0, -50)
	s.flip_h = randf() < 0.5
	s.scale = Vector2(sc * 0.9, 0.02)
	no.add_child(s)
	mon.ysort.add_child(no)
	_nos.append(no)
	var g := Sprite2D.new()                   # a moita acende o chão em volta
	g.texture = _textura_luz()
	g.scale = Vector2(2.6, 1.5) * (sc / 0.62)
	g.position = Vector2(0, -16.0 * sc / 0.62)
	Torre._soma(g)
	no.add_child(g)
	var tg := g.create_tween()
	g.modulate.a = 0.55
	tg.tween_property(g, "modulate:a", 0.30, 0.42)
	tg.tween_interval(0.16)
	tg.tween_property(g, "modulate:a", 0.0, 0.2)
	var tw := no.create_tween()
	tw.tween_property(s, "scale", Vector2(sc * 1.04, sc * 1.22), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "scale", Vector2(sc, sc), 0.10)
	tw.tween_interval(0.42)
	tw.tween_property(s, "scale", Vector2(sc * 0.96, 0.02), 0.20).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_nos.erase(no)
		no.queue_free())


func quebra(m: Dictionary, _kind: String) -> void:
	if m.get("chave", "") != "":
		_mortos[m.chave] = t
	if m.t == "chefecristal":
		chefe.morre()
		return
	var grande: bool = int(Monsters.MON_T[m.t].gelo) == 2
	if Vfx.current:
		for k in (5 if grande else 1):
			mon.salao.lascas(Vector2(m.x + randf_range(-46, 46) * (1.0 if grande else 0.0), m.y + randf_range(-10, 10)), 10, 16.0, 18.0, randf_range(0.9, 1.3))
	_som_quebra(mon._vol(m.x, m.y))
	if grande and sala != "":                 # parte-se em duas
		for k in 2:
			var q := Vector2(m.x + (46.0 if k == 0 else -46.0), m.y + 8.0)
			if not livre(q.x, q.y):
				q = Vector2(m.x, m.y)
			get_tree().create_timer(0.55).timeout.connect(func():
				if sala != "" and not m.get("largou%d" % k, false):
					m["largou%d" % k] = true
					var f := _poe("slimecristal", q)
					if not f.is_empty():
						f.st = "chase"
						f.prov = 6.0)


# ---------- quadro ----------
func quadro(dt: float, live: bool) -> void:
	var p: Vector2 = mon.player.global_position
	var nt := clampf(mon.night, 0.0, 1.0)
	chefe.quadro(dt, live)
	tatu.quadro(dt, live)
	salamandra.quadro(dt, live)
	rei.quadro(dt, live)
	if sala == "gruta5":
		mon.salao.quadro(dt, live)
		rainha.quadro(dt, live)
	for m in mon.list:
		var nv: int = mon.levels.lv if mon.levels else 1
		if not m.dead and Monsters.MON_T[m.t].has("gelo") and int(m.get("lv", nv)) != nv:      # o Jin subiu de nível: elas também
			var fr: float = m.hp / maxf(1.0, float(m.hpMax))
			m.lv = nv
			m.hpMax = Levels.vida_gelo(float(Monsters.MON_T[m.t].hp), nv)
			m.hp = maxf(1.0, m.hpMax * fr)
		if m.has("aura0"):
			var f := _forca(m)
			m.aura0.modulate.a = (0.42 - 0.12 * nt) * f
			m.aura1.modulate.a = (0.30 - 0.12 * nt) * f
	for i in range(_tiros.size() - 1, -1, -1):
		var b: Dictionary = _tiros[i]
		b.x += b.vx * dt
		b.y += b.vy * dt
		b.v -= dt
		b.z = maxf(14.0, float(b.z) - float(b.cai) * dt)
		_leva(b)
		b.rasto -= dt
		if b.rasto <= 0.0:                    # rastro de luz
			b.rasto = 0.035
			_pisca(Vector2(b.x, b.y), Vector2(0, -float(b.z)), 0.55, 0.32, 0.7)
		var acabou: bool = b.v <= 0.0 or _it()._barra(sala, b.x, b.y) and not _sobre_agua(b)
		if live and Vector2(p.x - b.x, (p.y - 6.0 - b.y) * 1.3).length() < 21.0 and mon.player.jump_z < 30.0:
			mon.hit_player(b.dono, b.pow)
			acabou = true
		if acabou:
			if Vfx.current:
				mon.salao.lascas(Vector2(b.x, b.y), 6, 6.0, float(b.z) * 0.6, 0.8)
			_som_quebra(mon._vol(b.x, b.y) * 0.5)
			b.no.queue_free()
			_tiros.remove_at(i)
	for i in range(_brota.size() - 1, -1, -1):
		var e: Dictionary = _brota[i]
		e.t -= dt
		if e.t > 0.0:
			continue
		_espinho(Vector2(e.x, e.y), e.sc)
		_som_quebra(mon._vol(e.x, e.y) * 0.45)
		if live and Vector2(p.x - e.x, (p.y - e.y) * 1.5).length() < float(e.r):
			mon.hit_player(e.dono, float(Monsters.MON_T[e.dono.t].pow) * 0.8)
		_brota.remove_at(i)


# estilhaço passa por cima do lago e do poço; só o paredão quebra
func _sobre_agua(b: Dictionary) -> bool:
	var q := Interior.na_arte(sala, Vector2(b.x, b.y))
	return q.y > (560.0 if sala == "catarata" else 520.0)


func esconde(sim: bool) -> void:
	pausa = sim
	for m in mon.list:
		if m.has("node"):
			m.node.visible = not sim
	if sim:
		_limpa()


# por cima da escuridão da noite e da caverna: o corpo, os estilhaços e os espinhos brilham; devolve os focos que abrem o escuro
func luz(it: Interior, n: float) -> Array:
	var focos := []
	if pausa:
		return focos
	var esc := maxf(n, 0.45 if sala == "caverna" else 0.0)
	var cla: Texture2D = it.torre._clara
	chefe.luz(it, focos)
	tatu.luz(it, focos)
	salamandra.luz(it, focos)
	for m in mon.list:
		if m.t == "chefecristal" or not Monsters.MON_T[m.t].has("gelo"):      # só as de gelo brilham azul
			continue
		var g: bool = m.t == "geleiacristal"
		var f := _forca(m)
		if f <= 0.02:
			continue
		var c := Vector2(m.x, m.y - (52.0 if g else 20.0))
		it._brilho(cla, Vector2(m.x, m.y - 4.0), 190.0 if g else 92.0, 84.0 if g else 42.0, Color(0.26, 0.52, 1, (0.10 + 0.36 * esc) * f) if g else Color(0.32, 0.72, 1, (0.10 + 0.36 * esc) * f))
		it._brilho(cla, c, 120.0 if g else 58.0, 112.0 if g else 54.0, Color(0.30, 0.50, 1, (0.06 + 0.16 * esc) * f))
		var s: Sprite2D = m.spr
		if s.visible and s.texture:               # o próprio cristal aceso
			it._luz.draw_texture_rect_region(s.texture, Rect2(Vector2(m.x, m.y) + s.position + s.offset * s.scale, s.region_rect.size * s.scale), s.region_rect, Color(0.50, 0.66, 1, (0.08 + 0.34 * esc) * minf(f, 1.15)) if g else Color(0.5, 0.86, 1, (0.08 + 0.32 * esc) * minf(f, 1.15)))
		focos.append([c, (250.0 if g else 135.0), 0.62])
	for b in _tiros:
		var q := Vector2(b.x, b.y - float(b.z))
		it._brilho(cla, q, 62, 48, Color(0.45, 0.85, 1, 0.20 + 0.55 * esc))
		it._brilho(cla, q, 20, 20, Color(0.85, 0.97, 1, 0.25 + 0.5 * esc))
	for no in _nos:
		if is_instance_valid(no) and no is Node2D and not (no is Sprite2D):
			it._brilho(cla, no.position + Vector2(0, -18), 64, 46, Color(0.30, 0.62, 1, 0.10 + 0.17 * esc))
	for e in _brota:                               # onde vai brotar o chão acende antes
		if e.t < 0.8:
			it._brilho(cla, Vector2(e.x, e.y), 40, 20, Color(0.5, 0.88, 1, (1.0 - e.t / 0.8) * 0.75))
	return focos


# ---------- sons de vidro e gelo ----------
func _som_junta(v: float) -> void:
	var au := GameAudio.current
	if au and v > 0.0 and au.gate("gelo1", 2, 0.2, 0.4):
		au.tone(620, 1480, 0.34, 0.030 * v, "sine")
		au.tone(930, 2220, 0.34, 0.016 * v, "sine")


func _som_solta(v: float) -> void:
	var au := GameAudio.current
	if au and v > 0.0 and au.gate("gelo2", 3, 0.08, 0.3):
		au.hit(0.16, 0.10 * v, 5200, 1900, 1.4)
		au.tone(2100, 1200, 0.12, 0.026 * v, "triangle")


func _som_quebra(v: float) -> void:
	var au := GameAudio.current
	if au and v > 0.0 and au.gate("gelo3", 3, 0.06, 0.3):
		au.hit(0.10, 0.12 * v, 6400, 3000, 1.0)
		for f in [2640.0, 3520.0, 4180.0]:
			au.tone(f * randf_range(0.96, 1.04), f * 0.92, 0.16, 0.014 * v, "sine")
