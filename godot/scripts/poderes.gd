extends Node2D
# Os poderes da Árvore Elemental dentro do jogo. Etapa 1 (30/12): os que ficam sempre ligados, os pontos e o elemento de cada monstro.
# As regras e os textos estão em elemental.gd; aqui é o que eles fazem. As outras partes do jogo chamam pelos ganchos de Passivas (pas.el).

static var atual = null
const Regras := preload("res://scripts/elemental.gd")
const BASE := 1.5                       # força 100% de um poder, antes dos atributos do Jin
# quem vence quem: +50% de dano
const VENCE := {"agua": "fogo", "fogo": "vento", "vento": "terra", "terra": "raio", "raio": "agua"}
const FORTE := 1.5
const GOLPE := {"fogo": "fogo", "brasa": "fogo", "esfera": "fogo", "el_fogo": "fogo", "el_agua": "agua", "el_raio": "raio", "el_terra": "terra", "el_vento": "vento"}
const BICHO := {"slime1": "terra", "slime2": "agua", "slime3": "fogo", "crabred": "fogo", "crabblue": "agua", "crabpurple": "raio", "crabgreen": "terra", "crabgold": "terra",
	"fungolanterncap": "raio", "fungosporeshaman": "raio", "fungoghostcap": "vento", "slimecristal": "agua", "geleiacristal": "agua", "chefecristal": "agua", "salamandra": "agua",
	"morcego": "vento", "cg_lanterna": "raio", "cg_geleia": "agua", "onca": "vento", "dragao": "fogo"}      # os outros são de Terra e Âmbar
const MINI := {"fogo": 0, "agua": 1, "raio": 2, "terra": 3, "vento": 4}
static var _mini: Texture2D

var el                                  # elemental.gd
var pas: Passivas
var player: Node2D
var monsters: Monsters
var levels: Levels
var vitals: Vitals
var fire: FireMagic
var main: Node
var t := 0.0
var seguidos := {}                      # id do monstro: [golpes, até quando]
var gelo_em := 0.0                      # segundos para o Escudo de Gelo voltar
var _manto := 0.0
var broto := 0.0
var _brotos: Array = []
var _raios: Array = []
var _luz: Node2D
var _dentro := false
var _viu := -9.0
var _luta := false
var lut = null                          # lutas.gd: os poderes de luta
var anc = null                          # ancestrais.gd: as cinco feras


func _ready() -> void:
	atual = self
	z_index = 9
	_luz = Node2D.new()
	Torre._soma(_luz)
	_luz.draw.connect(_desenha_luz)
	add_child(_luz)


func _exit_tree() -> void:
	if atual == self:
		atual = null


# ---------------------------------------------------------------- elementos
static func do_monstro(m) -> String:
	if not (m is Dictionary):
		return ""
	var k := str(m.get("t", ""))
	if m.has("onca"):
		k = "onca"
	if k == "crab":
		k = "crab" + str(m.get("color", ""))
	return BICHO.get(k, "terra")


static func fraqueza(alvo: String, kind: String) -> float:
	var e: String = GOLPE.get(kind, "")
	return FORTE if e != "" and VENCE[e] == alvo else 1.0


static func selo(c: CanvasItem, e: String, p: Vector2, r: float, a := 1.0) -> void:
	if e == "":
		return
	if _mini == null:
		_mini = load("res://assets/hud/elem_mini.png")
	c.draw_texture_rect_region(_mini, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(int(MINI[e]) * 64, 0, 64, 64), Color(1, 1, 1, a))


# ---------------------------------------------------------------- quanto vale agora
func nv(id: String) -> int:
	return el.nivel(id) if el != null else 0


func v(id: String, i := 0) -> float:             # o valor do poder, ou 0
	var n := nv(id)
	return Regras.valor(id, n, i) if n > 0 else 0.0


func forca(pct: float, e: String) -> float:
	var h := 1.0 + 0.15 * ((Levels.teto_hab(levels.lv) if levels else 10) - 1)      # acompanha o que as outras habilidades do Jin podem alcançar neste nível
	return BASE * pct / 100.0 * h * float(levels.atk("leao").m if levels else 1.0) * mais(e)


func mais(e: String) -> float:                    # o décimo de cada elemento: tudo dele fica mais forte
	return 1.0 + v(e + "9") / 100.0


func dano(kind: String) -> float:
	return (mais("fogo") if kind == "fogo" else 1.0) * (anc.dano(kind) if anc != null else 1.0)


func passo() -> float:
	return (1.0 + v("vento0") / 100.0) * (anc.passo() if anc != null else 1.0) * (lut._mod["vento"].passo() if lut != null and lut._mod.has("vento") else 1.0)


func pulo() -> float:                             # a altura cresce com o quadrado da velocidade
	return sqrt(1.0 + v("vento4") / 100.0)


func recarga() -> float:
	return 1.0 - v("vento6") / 100.0


func vida() -> float:
	return 1.0 + v("agua0") / 100.0


func vida_volta() -> float:
	return 1.0 + v("fogo7") / 100.0


func critico() -> float:
	return v("raio8") / 100.0


func defende() -> float:                          # multiplica o dano recebido
	return (1.0 - v("fogo5") / 100.0) / (1.0 + v("terra7") / 100.0)


# ---------------------------------------------------------------- golpes do Jin
func acertou(m: Dictionary, kind: String) -> void:
	if _dentro or not (Passivas.FISICO.has(kind) or kind == "fogo"):
		return
	if nv("fogo0") > 0:
		pas.queima(m)
		m["el_q"] = v("fogo0")
	if nv("raio0") > 0 and randf() < v("raio0") / 100.0:
		_pula.call_deferred(m, 1, 60.0)
	if nv("raio5") > 0:
		var s: Array = seguidos.get(m.id, [0, 0.0])
		s = [int(s[0]) + 1 if t < float(s[1]) else 1, t + 3.0]
		if s[0] >= 3:
			s[0] = 0
			if monsters.atordoa(m, v("raio5")):
				raio(Vector2(m.x, m.y - 190.0), Vector2(m.x, m.y - 12.0), 1.3)
				_tom(1400, 160, 0.16)
		seguidos[m.id] = s
		if seguidos.size() > 60:
			seguidos.clear()


# o raio salta do monstro ferido para o mais perto dele
func _pula(m: Dictionary, vezes: int, pct: float) -> void:
	var de := m
	var ja := [m.id]
	for i in vezes:
		var x = null
		var melhor := 230.0
		for o in monsters.list:
			if o.dead or o.id in ja or o.has("aliada"):
				continue
			var d := Vector2(o.x - de.x, (o.y - de.y) * 1.3).length()
			if d < melhor:
				melhor = d
				x = o
		if x == null:
			if i == 0 and not m.dead:              # sozinho: o raio cai nele mesmo
				raio(Vector2(m.x, m.y - 180.0), Vector2(m.x, m.y - 14.0), 1.0)
				_fere(m, forca(pct, "raio"), "el_raio", 40.0)
				_tom(1700, 240, 0.12)
			return
		raio(Vector2(de.x, de.y - 24.0 - float(de.z)), Vector2(x.x, x.y - 24.0 - float(x.z)), 1.0)
		_tom(1700, 240, 0.12)
		_fere(x, forca(pct, "raio"), "el_raio", 60.0)
		ja.append(x.id)
		de = x


func _fere(m: Dictionary, d: float, kind: String, kb := 0.0) -> void:
	if m.dead:
		return
	var u := Vector2(m.x - player.global_position.x, m.y - player.global_position.y).normalized()
	_dentro = true
	monsters.damage(m, d, u.x, u.y, kb, kind)
	_dentro = false


# ---------------------------------------------------------------- golpes no Jin
func recebe(d: int) -> int:
	if anc != null and anc.protege():
		return 0
	if d > 0 and nv("agua7") > 0 and gelo_em <= 0.0:
		gelo_em = v("agua7")
		var P := player.global_position
		if Vfx.current:
			Vfx.current.spawn("geloAnel", P.x, P.y, 0, {"sc": 1.2, "layer": "ground", "alpha": 0.9})
			for i in 4:
				Vfx.current.spawn("geloCaco", P.x + (i - 1.5) * 16.0, P.y, 44.0, {"sc": 1.1})
		if levels and levels.floats:
			levels.floats.lvl_float("Escudo de Gelo", Color("#a8e8ff"), P.x, P.y, false)
		_tom(2100, 900, 0.22)
		return 0
	return d


func feriu(dmg: int, m) -> void:                 # Armadura Elétrica: quem bateu leva choque
	if nv("raio6") == 0 or not (m is Dictionary) or not m.has("node") or m.has("onca") or m.get("dead", false):
		return
	raio(player.global_position - Vector2(0, 40), Vector2(m.x, m.y - 24.0), 0.9)
	# o golpe do monstro vem na escala da vida do Jin; vira golpe do Jin pela fatia da vida que tirou
	_fere(m, forca(100.0, "raio") * v("raio6") / 100.0 * clampf(dmg / maxf(1.0, vitals.mx.hp) * 12.0, 0.4, 4.0), "el_raio", 70.0)


func na_luta() -> bool:
	if t - _viu > 0.5:                            # inimigo por perto (olha duas vezes por segundo)
		_viu = t
		_luta = main != null and main.hud_node != null and main.hud_node.skills != null and main.hud_node.skills._perigo(430.0)
	return _luta


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	t += dt
	if player == null or el == null:
		return
	gelo_em = maxf(0.0, gelo_em - dt)
	var P := player.global_position
	if nv("fogo5") > 0 and not player.special:
		if randf() < dt * 13.0:
			var a := randf() * TAU
			fire.parts.append({"x": P.x + cos(a) * 20.0, "y": P.y + sin(a) * 9.0, "z": randf() * 40.0, "vx": 0.0, "vy": 0.0, "vz": 30 + randf() * 34, "life": 0.45, "age": 0.0, "col": "fire", "r": 1.3 + randf() * 1.5})
		_manto -= dt
		if _manto <= 0.0:
			_manto = 0.4
			pas._em_volta(P, 34.0, func(m, _d):
				pas.queima(m, 1.5)
				m["el_q"] = maxf(float(m.get("el_q", 0.0)), 8.0))
	if nv("terra0") > 0:
		if na_luta():
			broto += dt
			if broto >= v("terra0") and vitals.v.hp < vitals.mx.hp and vitals.v.hp > 0.0:
				broto = 0.0
				_brotos.append({"p": P + Vector2(34.0 if randf() < 0.5 else -34.0, 8.0), "t": 0.0, "ok": false})
	for i in range(_brotos.size() - 1, -1, -1):
		var b: Dictionary = _brotos[i]
		b.t += dt
		if b.t > 1.0 and not b.ok:
			b.ok = true
			vitals.v.hp = minf(vitals.mx.hp, vitals.v.hp + vitals.mx.hp * v("terra0", 1) / 100.0 * mais("terra"))
			fire.burst(P.x, P.y, 14, 26, "moon", 60, 0.7, 40)
			_tom(660, 990, 0.35)
		if b.t > 2.6:
			_brotos.remove_at(i)
	for i in range(_raios.size() - 1, -1, -1):
		_raios[i].t += dt
		if _raios[i].t > 0.30:
			_raios.remove_at(i)
	queue_redraw()
	_luz.queue_redraw()


# ---------------------------------------------------------------- desenho
func raio(a: Vector2, b: Vector2, g: float) -> void:
	_raios.append({"a": a, "b": b, "t": 0.0, "g": g})


func _desenha_luz() -> void:
	for r in _raios:
		var k: float = 1.0 - r.t / 0.30
		var rng := RandomNumberGenerator.new()
		rng.seed = int(r.a.x * 7.0 + r.b.y * 13.0) + int(r.t / 0.05) * 101      # troca de forma a cada instante
		for f in 2:
			var pts := PackedVector2Array()
			var n := maxi(4, int(r.a.distance_to(r.b) / 17.0))
			var u: Vector2 = (r.b - r.a).normalized().orthogonal()
			for i in n + 1:
				var q := i / float(n)
				pts.append(r.a.lerp(r.b, q) + u * rng.randf_range(-11.0, 11.0) * (0.0 if i == 0 or i == n else 1.0) * (1.0 + f * 0.6))
			_luz.draw_polyline(pts, Color(0.30, 0.55, 1.0, 0.30 * k), 9.0 * r.g, true)
			_luz.draw_polyline(pts, Color(0.55, 0.80, 1.0, 0.75 * k * (1.0 - f * 0.5)), 3.4 * r.g, true)
			_luz.draw_polyline(pts, Color(1.0, 0.98, 0.78, k * (1.0 - f * 0.5)), 1.4 * r.g, true)
		_luz.draw_texture_rect(_brilho(), Rect2(r.b - Vector2(38, 38) * r.g, Vector2(76, 76) * r.g), false, Color(0.6, 0.85, 1.0, 0.8 * k))
	for b in _brotos:
		var k := smoothstep(0.0, 0.6, b.t) * (1.0 - smoothstep(2.1, 2.6, b.t))
		_luz.draw_texture_rect(_brilho(), Rect2(b.p - Vector2(34, 44), Vector2(68, 68)), false, Color(0.45, 1.0, 0.40, 0.42 * k))


var _tb: Texture2D
func _brilho() -> Texture2D:
	if _tb == null:
		_tb = NightLights._radial(64, [[0.0, Color(1, 1, 1, 1)], [0.4, Color(1, 1, 1, 0.35)], [1.0, Color(1, 1, 1, 0)]])
	return _tb


func _draw() -> void:
	for b in _brotos:                               # o broto do ícone: caule que cresce e duas folhas que se abrem
		var s := smoothstep(0.0, 0.9, b.t) * (1.0 - smoothstep(2.2, 2.6, b.t))
		var p: Vector2 = b.p
		draw_circle(p, 5.0 * s, Color("#7a4a22"), true, -1.0, true)
		var topo := p + Vector2(3.0 * sin(b.t * 3.0), -24.0 * s)
		draw_polyline(PackedVector2Array([p, p.lerp(topo, 0.5) + Vector2(3, 0) * s, topo]), Color("#4f9e33"), 2.6, true)
		for l: float in [-1.0, 1.0]:
			var u := Vector2(l * 0.92, -0.45).rotated(l * 0.12 * sin(b.t * 4.0))
			var n := u.orthogonal() * 4.6 * s
			var f := PackedVector2Array([topo, topo + u * 6.0 * s + n, topo + u * 17.0 * s, topo + u * 6.0 * s - n])
			draw_colored_polygon(f, Color("#8fe04a"))
			draw_polyline(PackedVector2Array([topo, topo + u * 15.0 * s]), Color("#e4ffb0"), 1.0, true)
	if nv("agua7") > 0 and gelo_em <= 0.0 and player and player.visible and not player.special:      # escudo pronto: três lascas dão a volta no Jin
		var P := player.global_position - Vector2(0, float(player.jump_z))
		for i in 3:
			var a := t * 1.3 + i * TAU / 3.0
			Leao.cristal(self, P + Vector2(cos(a) * 32.0, -24.0 + sin(a) * 11.0), 7.0, 2.8, 0.2 * sin(t + i), 0.45 + 0.35 * sin(a), t + i)


func _tom(a: float, b: float, d: float) -> void:
	if GameAudio.current:
		GameAudio.current.tone(a, b, d, 0.035, "triangle")
