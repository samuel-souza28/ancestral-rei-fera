extends RefCounted
# As habilidades da Albi (plano aprovado pelo Samuel, 30/12): três caminhos de quatro, 5 graus cada. 1 ponto por nível dela.
# As duas primeiras de cada caminho custam 1 ponto por grau e as duas últimas, 2. O Controle vem sozinho no nível 45.
# A tela é albi_ui.gd; quem luta e pula é albi.gd.

const Nuc := preload("res://scripts/nucleos.gd")
static var atual = null                  # vitals, desmaio e loot perguntam por aqui
const GRAUS := 5
const CUSTO := [1, 1, 2, 2]
const PEDE := [0, 3, 7, 11]              # graus já aprendidos no caminho para abrir a 1a, 2a, 3a e 4a
const CAMINHOS := [["ataque", "Ataque", Color("#ff9d3c")], ["protecao", "Proteção", Color("#9fd8ff")], ["companheira", "Companheira", Color("#ffd257")]]
const LISTA := {
	"gota2": ["Gota Dupla", 0, 0], "explode": ["Gota Explosiva", 0, 1], "tent": ["Tentáculos Maiores", 0, 2], "chuva": ["Chuva de Âmbar", 0, 3],
	"cura": ["Cura", 1, 0], "gosma": ["Gosma Lenta", 1, 1], "escudo": ["Escudo de Geleia", 1, 2], "casulo": ["Casulo", 1, 3],
	"ima": ["Ímã de Itens", 2, 0], "moedas": ["Mais Moedas", 2, 1], "faro": ["Faro de Tesouro", 2, 2], "mais3": ["Controle Maior", 2, 3]}

var dona                                 # albi.gd
var g := {}                              # graus: {"cura": 2}
var cd := {"cura": 0.0, "escudo": 4.0, "chuva": 3.0, "faro": 25.0}
var casulo_em := 0.0                     # hora (unix) em que o casulo volta
var geleia := 0.0                        # quanto o escudo ainda segura
var geleia_t := 0.0
var _bolha: Node2D
var _treme := 0.0
var _gotas: Array = []                   # chuva: {p, t, no}
var _cava := 0.0
var _pocas: Array = []                   # gosma no pé dos inimigos: {m, no}
static var _tx := {}


func _init(d) -> void:
	dona = d
	atual = self


func grau(k: String) -> int:
	return int(g.get(k, 0)) if dona.tem else 0


func gasto() -> int:
	var n := 0
	for k in g:
		n += int(g[k]) * int(CUSTO[LISTA[k][2]])
	return n


func pontos() -> int:
	return maxi(0, dona.nivel - 1 - gasto())


func no_caminho(c: int) -> int:
	var n := 0
	for k in g:
		if LISTA[k][1] == c:
			n += int(g[k])
	return n


func aberta(k: String) -> bool:
	return no_caminho(LISTA[k][1]) >= int(PEDE[LISTA[k][2]]) and (k != "mais3" or dona.nivel >= dona.CONTROLE_NIVEL)


func custo(k: String) -> int:
	return int(CUSTO[LISTA[k][2]])


func aprende(k: String) -> bool:
	if int(g.get(k, 0)) >= GRAUS or not aberta(k) or pontos() < custo(k):
		return false
	g[k] = int(g.get(k, 0)) + 1
	dona._salva()
	return true


func refaz() -> void:
	g = {}
	dona._salva()


func carrega(d) -> void:
	g = {}
	if d is Dictionary:
		for k in d:
			if LISTA.has(k):
				g[k] = clampi(int(d[k]), 0, GRAUS)
	while gasto() > maxi(0, dona.nivel - 1) and not g.is_empty():       # arquivo estranho: não deixa dever pontos
		g.erase(g.keys()[-1])


# o que faz no grau r (r = 0 mostra o primeiro)
static func texto(k: String, r: int) -> String:
	r = maxi(1, r)
	match k:
		"gota2": return "%d%% de chance de atirar de novo na mesma hora." % (12 * r)
		"explode": return "Cada gota estoura e fere quem está em volta com %d%% da força." % (15 + 9 * r)
		"tent": return "Tentáculos %d%% mais fortes e maiores%s." % [20 * r, "" if r < 3 else (", com mais 1" if r < 5 else ", com mais 2")]
		"chuva": return "Na luta, %d gotas caem do céu a cada %d s." % [5 + 2 * r, 24 - 2 * r]
		"cura": return "Com o Jin abaixo da metade da vida, devolve %d%% dela. Espera %d s." % [5 + 3 * r, 26 - 2 * r]
		"gosma": return "As gotas grudam: o inimigo fica %d%% mais lento." % (10 + 8 * r)
		"escudo": return "Na luta, envolve o Jin e segura %d%% da vida dele em golpes. Espera %d s." % [6 + 3 * r, 32 - 2 * r]
		"casulo": return "Se o Jin cair, levanta na hora com %d%% da vida. Volta em %d min." % [15 + 7 * r, 11 - r]
		"ima": return "Busca itens %d%% mais longe e puxa as moedas para perto." % (15 * r)
		"moedas": return "Os monstros deixam %d%% mais moedas." % (5 * r)
		"faro": return "Desenterra um tesouro a cada %d s de caminhada." % (85 - 8 * r)
		"mais3": return "O Controle domina 3 slimes e dura %d s." % (20 + 2 * r)
	return ""


# ------------------------------------------------------------ o quadro
func anda(dt: float) -> void:
	for k in cd:
		cd[k] = maxf(0.0, float(cd[k]) - dt)
	_chove(dt)
	_escuda(dt)
	_envenena(dt)
	for i in range(_pocas.size() - 1, -1, -1):        # a gosma acompanha o pé do inimigo
		var c: Dictionary = _pocas[i]
		var m: Dictionary = c.m
		var on: bool = not m.dead and not m.get("gone", false) and float(m.get("gosma_ate", -1.0)) > dona.mon.time
		c.l = move_toward(float(c.l), 1.0 if on else 0.0, dt * 4.0)
		if c.l <= 0.0 and not on:
			c.no.queue_free()
			_pocas.remove_at(i)
			continue
		var w: float = (float(Monsters.MON_T[m.t].r) * 1.5 + 22.0) * float(c.l) * (1.0 + 0.05 * sin(dona.t * 5.0 + i))
		c.no.position = Vector2(m.x, m.y + 3.0)
		c.no.scale = Vector2(w * 0.42, w) / c.no.texture.get_width()
		c.no.modulate = Color(1, 1, 1, 0.72 * float(c.l))
	if not dona.tem or not dona.visible:
		return
	var v = dona.mon.vitals
	var parado: bool = dona.jin.special
	if v == null or parado:
		return
	var r := grau("cura")
	if r > 0 and cd.cura <= 0.0 and float(v.v.hp) > 0.0 and float(v.v.hp) < float(v.mx.hp) * 0.5:
		cd.cura = 26.0 - 2.0 * r
		var q: float = v.mx.hp * (0.05 + 0.03 * r)
		v.v.hp = minf(v.mx.hp, v.v.hp + q)
		dona.fala("", ["amor"], 1.6)
		dona._estv += 3.0
		dona._som(520, 1040, 0.4, 0.05)
		_sobe("+%d" % int(round(q)), Color("#a9f08a"))
		var j: Vector2 = dona.jin.global_position
		_brota("hab/cura", j + Vector2(0, 3), 62.0, 54.0, 0.55, 26.0)
		for i in 4:
			var s := _brota("hab/cura", j + Vector2([-30, 28, -18, 34][i], 2), [24.0, 34.0, 70.0, 66.0][i], [17.0, 20.0, 15.0, 13.0][i], 0.35 + 0.1 * i, 34.0)
			s.modulate.a = 0.9
	r = grau("escudo")
	if r > 0 and cd.escudo <= 0.0 and geleia <= 0.0 and dona._acha(dona.jin.global_position) != null:
		cd.escudo = 32.0 - 2.0 * r
		geleia = v.mx.hp * (0.06 + 0.03 * r)
		geleia_t = 12.0
		dona._estv += 2.4
		dona._som(300, 760, 0.3, 0.05)
	r = grau("chuva")
	if r > 0 and cd.chuva <= 0.0:
		var m = dona._acha(dona.p)
		if m != null:
			cd.chuva = 24.0 - 2.0 * r
			dona._som(1500, 900, 0.5, 0.03)
			for i in 5 + 2 * r:
				var a := randf() * TAU
				_gotas.append({"p": Vector2(m.x, m.y) + Vector2(cos(a), sin(a) * 0.7) * 110.0 * sqrt(randf()) * (0.0 if i == 0 else 1.0), "t": -0.11 * i, "no": null})
	_nucleos(dt, v)
	_ima(dt)
	_faro(dt)


func _sobe(s: String, c: Color) -> void:
	if dona.mon.floats:
		var j: Vector2 = dona.jin.global_position
		dona.mon.floats.lvl_float(s, c, j.x, j.y - 30.0, false)


func _anel(q: Vector2, sc: float) -> void:           # onda perolada que se abre no chão (a bolha do ícone, deitada)
	var s := _pinta("bolha", q, 0.0, 30.0 * sc, true)
	var e := s.scale * Vector2(1.0, 0.5)
	s.scale = e * 0.4
	var tw := s.create_tween()
	tw.tween_property(s, "scale", e * 4.2, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.40).set_delay(0.15)
	tw.tween_callback(s.queue_free)


# ------------------------------------------------------------ a arte dos ícones em movimento
static func arte(n: String) -> Texture2D:           # "gota", "bolha"... (assets/albi/ef) ou "hab/cura" (o ícone inteiro)
	if not _tx.has(n):
		_tx[n] = load("res://assets/albi/%s.png" % (n if n.contains("/") else "ef/" + n))
	return _tx[n]


func _pinta(n: String, q: Vector2, alt: float, px: float, chao := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = arte(n)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position = q
	s.offset = Vector2(0, -alt) / (px / s.texture.get_width())
	s.scale = Vector2.ONE * px / s.texture.get_width()
	if chao:
		s.z_index = -9
	dona.mon.ysort.add_child(s)
	return s


# nasce com um pulinho de geleia, fica e some
func _brota(n: String, q: Vector2, alt: float, px: float, fica: float, sobe := 0.0) -> Sprite2D:
	var s := _pinta(n, q, alt, px)
	if sobe > 0.0:
		s.z_index = 2                                 # sobe na frente de quem está ali
	var e := s.scale
	s.scale = e * 0.2
	var tw := s.create_tween()
	tw.tween_property(s, "scale", e, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "position", q - Vector2(0, sobe), 0.42 + fica).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(s, "scale", e * 1.18, 0.25)
	tw.tween_callback(s.queue_free)
	return s


# ------------------------------------------------------------ ataque
func forca_gota() -> float:
	return dona.DANO * (1.0 + dona.DANO_NIVEL * (dona._lv() - 1))


# ------------------------------------------------------------ núcleos viscosos (nucleos.gd)
var _ven: Array = []                     # esporos: {m, t, bate, f, no}
var _sal := 0.0
var _salt := 0.0
var _casca := -9.0


func _nucleos(dt: float, v) -> void:
	var f := Nuc.forca("salamandra")                 # a vida volta aos poucos
	if f > 0.0 and float(v.v.hp) > 0.0 and float(v.v.hp) < float(v.mx.hp):
		var q: float = minf(v.mx.hp - v.v.hp, v.mx.hp * 0.008 / 3.0 * f * dt)
		v.v.hp += q
		_sal += q
		_salt += dt
		if _salt > 3.0 and _sal >= 1.0:
			_sobe("+%d" % int(round(_sal)), Color("#8fd8ff"))
			var j: Vector2 = dona.jin.global_position
			for i in 3:
				var s := _brota("nuc/salamandra", j + Vector2([-22, 24, 4][i], 2), [26.0, 44.0, 76.0][i], [13.0, 11.0, 15.0][i], 0.30 + 0.12 * i, 30.0)
				s.modulate.a = 0.85
			_sal = 0.0
			_salt = 0.0


# Rei Cogumelo: a gota deixa esporos no corpo do inimigo
func _envenena(dt: float) -> void:
	for i in range(_ven.size() - 1, -1, -1):
		var x: Dictionary = _ven[i]
		x.t -= dt
		x.bate -= dt
		var m: Dictionary = x.m
		if m.dead or m.get("gone", false) or x.t <= 0.0:
			if is_instance_valid(x.no):
				x.no.emitting = false
				x.no.get_tree().create_timer(1.3).timeout.connect(x.no.queue_free)
			_ven.remove_at(i)
			continue
		x.no.position = Vector2(m.x, m.y + 1.0)
		if x.bate <= 0.0:
			x.bate = 0.5
			dona.mon.damage(m, x.f, 0.0, 0.0, 0.0, "albi")


func _esporos(x: Dictionary, f: float) -> void:
	for y in _ven:
		if is_same(y.m, x):
			y.t = 4.0
			y.f = f
			return
	if _ven.size() > 11:
		return
	var r: float = Monsters.MON_T[x.t].r
	var no := CPUParticles2D.new()
	no.texture = NightLights._radial(32, [[0.0, Color(0.85, 1, 0.95, 1)], [0.4, Color(0.37, 0.95, 0.80, 0.75)], [1.0, Color(0.20, 0.8, 0.65, 0.0)]])
	no.amount = 14
	no.lifetime = 1.2
	no.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	no.emission_rect_extents = Vector2(r * 0.8, r * 0.5)
	no.direction = Vector2(0, -1)
	no.spread = 40.0
	no.gravity = Vector2(0, -16)
	no.initial_velocity_min = 8.0
	no.initial_velocity_max = 26.0
	no.scale_amount_min = 0.18
	no.scale_amount_max = 0.42
	no.color_ramp = Torre._rampa([Color(1, 1, 1, 0), Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	no.position = Vector2(x.x, x.y + 1.0)
	no.draw_order = CPUParticles2D.DRAW_ORDER_LIFETIME
	dona.mon.ysort.add_child(no)
	_ven.append({"m": x, "t": 4.0, "bate": 0.5, "f": f, "no": no})


# a teia da Rainha abre em volta do inimigo, aperta e se desfaz
func _enreda(x: Dictionary, s: float) -> void:
	dona.mon.salao._arte()
	var no := Node2D.new()
	no.position = Vector2(x.x, x.y + 1.0)
	dona.mon.ysort.add_child(no)
	var ra: float = float(Monsters.MON_T[x.t].r) * float(x.get("tam", 1.0))
	no.draw.connect(func():
		dona.mon.salao._folha(no, ra * 1.25, 0.3, 0.95)
		for i in 6:
			var a := TAU * (i + 0.5) / 6.0
			no.draw_line(Vector2(cos(a) * ra * 0.5, -ra * 0.5), Vector2(cos(a) * ra * 1.5, sin(a) * ra * 0.5 + ra * 0.6), Color(0.9, 0.97, 1.0, 0.7), 1.3, true))
	no.scale = Vector2(1.9, 1.9)
	no.modulate.a = 0.0
	var tw := no.create_tween()
	tw.tween_property(no, "scale", Vector2.ONE, 0.16).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(no, "modulate:a", 1.0, 0.10)
	tw.tween_interval(maxf(0.1, s - 0.3))
	tw.tween_property(no, "modulate:a", 0.0, 0.25)
	tw.tween_callback(no.queue_free)


# a gota acertou x em q
func acertou(x: Dictionary, q: Vector2) -> void:
	var fv := Nuc.forca("cogumelo")
	if fv > 0.0 and not x.dead:
		_esporos(x, forca_gota() * 0.5 * fv / 8.0)
	var fa := Nuc.forca("aranha")                   # Rainha de Cristal: a gota vira teia e segura
	if fa > 0.0 and not x.dead and dona.mon.atordoa(x, 0.8 + 0.3 * fa):
		x.tonto_ate = float(x.tonto_ate) + 3.5
		_enreda(x, 0.8 + 0.3 * fa)
	var r := grau("gosma")
	if r > 0 and not x.dead:
		x.gosma = 0.10 + 0.08 * r
		x.gosma_ate = dona.mon.time + 2.6
		if not _pocas.any(func(c): return is_same(c.m, x)):
			var no := _pinta("hab/casulo", Vector2(x.x, x.y), 0.0, 10.0, true)
			no.rotation = PI / 2.0                     # o casulo derretido, achatado no chão
			_pocas.append({"m": x, "no": no, "l": 0.0})
	r = grau("explode")
	if r > 0:
		if Vfx.current:
			Vfx.current.spawn("bShatter", q.x, q.y, 14, {"sc": 0.6 + 0.06 * r, "layer": "sorted"})
		var s := _pinta("hab/explode", q + Vector2(0, 2), 16.0, 78.0 + 9.0 * r)
		var e := s.scale
		s.scale = e * 0.25
		s.rotation = randf_range(-0.5, 0.5)
		s.offset = Vector2.ZERO
		s.position.y -= 16.0
		var tw := s.create_tween()
		tw.tween_property(s, "scale", e, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "rotation", s.rotation + 0.35, 0.40)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 0.22).set_delay(0.16)
		tw.parallel().tween_property(s, "scale", e * 1.25, 0.24).set_delay(0.16)
		tw.tween_callback(s.queue_free)
		_fere(q, 54.0 + 6.0 * r, forca_gota() * (0.15 + 0.09 * r), x)


func _fere(q: Vector2, raio: float, d: float, menos = null) -> void:
	for y in dona.mon.list.duplicate():
		if y.dead or y.has("surra") or y.has("aliada") or (menos != null and is_same(y, menos)):
			continue
		var v := Vector2(y.x - q.x, (y.y - q.y) * 1.3)
		if v.length() < raio + float(Monsters.MON_T[y.t].r) * 0.4:
			var u := v.normalized()
			dona.mon.damage(y, d, u.x, u.y, 30.0, "albi")


func mais_tentaculos(da_fase: int) -> int:
	var r := grau("tent")
	return (maxi(1, da_fase) if r > 0 else da_fase) + (1 if r >= 3 else 0) + (1 if r >= 5 else 0)


func _chove(dt: float) -> void:
	for i in range(_gotas.size() - 1, -1, -1):
		var b: Dictionary = _gotas[i]
		b.t += dt
		if b.t < 0.0:
			continue
		if b.no == null:
			b.no = _pinta("gota", b.p, 0.0, 74.0)
			b.no.rotation = PI / 2.0 + 0.32           # caindo de lado, como no ícone
			b.sm = _pinta("respingo", b.p, 0.0, 30.0, true)
			b.sm.modulate = Color(0.1, 0.06, 0.04, 0.0)
		var u := minf(1.0, float(b.t) / 0.42)
		var k := u * u
		b.no.position = b.p + Vector2(0.32, -1.0) * 300.0 * (1.0 - k)
		b.no.offset = Vector2(-b.no.texture.get_width() * 0.36, 0)      # a cabeça da gota é que bate no chão
		b.no.scale = Vector2(1.0 + 0.35 * k, 1.0 - 0.18 * k) * 74.0 / b.no.texture.get_width()
		b.no.modulate.a = minf(1.0, u * 4.0)
		b.sm.modulate.a = 0.35 * k
		if u >= 1.0:
			b.sm.queue_free()
			var s := _pinta("respingo", b.p + Vector2(0, 3), 4.0, 66.0)
			var e := s.scale
			s.scale = e * Vector2(0.4, 0.9)
			var tw := s.create_tween()
			tw.tween_property(s, "scale", e * Vector2(1.15, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(s, "scale", e * Vector2(1.45, 0.45), 0.26)
			tw.parallel().tween_property(s, "modulate:a", 0.0, 0.26)
			tw.tween_callback(s.queue_free)
			if Vfx.current:
				Vfx.current.spawn("hitSpark", b.p.x, b.p.y, 6, {"sc": 0.6, "add": true})
			_fere(b.p, 40.0, forca_gota() * 0.9)
			if dona.mon.ysort and GameAudio.current and GameAudio.current.gate("albichuva", 1, 0.09, 0.05):
				dona._som(900, 380, 0.08, 0.02)
			b.no.queue_free()
			_gotas.remove_at(i)


# ------------------------------------------------------------ proteção
# vitals.hurt: o escudo segura o que puder
func segura(d: int) -> int:
	var nt := Nuc.forca("tatu") if dona.tem else 0.0
	if nt > 0.0 and d > 0:                             # a carapaça dourada aparece e segura parte do golpe
		d = maxi(1, int(round(d * (1.0 - minf(0.40, 0.04 * nt)))))
		if dona.t - _casca > 0.7:
			_casca = dona.t
			var c := _brota("nuc/tatu", dona.jin.global_position + Vector2(0, 3), 62.0, 92.0, 0.05)
			c.modulate.a = 0.55
			c.z_index = 2
	if geleia <= 0.0 or d <= 0:
		return d
	var q := minf(geleia, float(d))
	geleia -= q
	_treme = 1.0
	dona._som(420, 240, 0.12, 0.05)
	if geleia <= 0.5:
		geleia = 0.0
		if Vfx.current:
			var j: Vector2 = dona.jin.global_position
			Vfx.current.spawn("spawnPop", j.x, j.y, 34, {"sc": 1.5, "add": true})
	return int(ceil(float(d) - q - 0.01))


func _escuda(dt: float) -> void:
	geleia_t = maxf(0.0, geleia_t - dt)
	if geleia_t <= 0.0 or dona._sala_jin() != dona._sala:
		geleia = 0.0
	_treme = maxf(0.0, _treme - dt * 3.0)
	if _bolha == null:
		_bolha = Node2D.new()
		_bolha.modulate.a = 0.0
		_bolha.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_bolha.draw.connect(_desenha_bolha)
		dona.mon.ysort.add_child(_bolha)
	_bolha.modulate.a = move_toward(_bolha.modulate.a, 1.0 if geleia > 0.0 else 0.0, dt * 6.0)
	_bolha.visible = _bolha.modulate.a > 0.01
	_infla += dt if geleia > 0.0 else -_infla
	if _bolha.visible:
		_bolha.global_position = dona.jin.global_position + Vector2(0, 2)
		_bolha.queue_redraw()


var _infla := 0.0
func _desenha_bolha() -> void:                       # a bolha do ícone em volta do Jin, mole como a Albi
	var t: float = dona.t
	var c := Vector2(0, -52.0 - float(dona.jin.jump_z))
	var ab := 1.0 - exp(-_infla * 7.0) * cos(_infla * 15.0) if geleia > 0.0 else 1.1      # infla com um balanço
	var vt := PackedVector2Array([c])
	var uv := PackedVector2Array([Vector2(0.5, 0.5)])
	var ix := PackedInt32Array()
	for i in 49:
		var a := TAU * i / 48.0
		var k := ab * (1.0 + 0.030 * sin(a * 2.0 + t * 2.6) + 0.022 * sin(a * 3.0 - t * 3.7) + 0.085 * _treme * sin(a * 4.0 + t * 24.0))
		vt.append(c + Vector2(cos(a) * 48.0, sin(a) * 66.0) * k)
		uv.append(Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * 0.5)
		if i > 0:
			ix.append_array([0, i, i + 1])
	var cs := PackedColorArray()
	cs.resize(vt.size())
	cs.fill(Color(1, 1, 1, 0.80 + 0.20 * _treme))
	RenderingServer.canvas_item_add_triangle_array(_bolha.get_canvas_item(), ix, vt, cs, uv, PackedInt32Array(), PackedFloat32Array(), arte("bolha").get_rid())


# desmaio.gd: o Jin ia cair
func casulo() -> bool:
	var r := grau("casulo")
	var agora := Time.get_unix_time_from_system()
	if r <= 0 or agora < casulo_em or not dona.visible:
		return false
	casulo_em = agora + 60.0 * (11 - r)
	dona._salva()
	var v = dona.mon.vitals
	v.v.hp = v.mx.hp * (0.15 + 0.07 * r)
	dona.mon.inv = maxf(dona.mon.inv, 3.0)
	geleia = v.mx.hp * 0.05
	geleia_t = 3.0
	_treme = 1.0
	dona.fala("", ["bravo", "amor"], 2.2)
	dona._som(360, 1440, 0.7, 0.08)
	dona.main.hud_node.toast("Albi salvou o Jin!", true)
	var s := _pinta("hab/casulo", dona.jin.global_position + Vector2(0, 4), 53.0, 134.0)      # o casulo fecha em volta dele, pulsa e estoura
	var e := s.scale
	s.scale = e * Vector2(0.3, 0.3)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", e, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 2:
		tw.tween_property(s, "scale", e * Vector2(1.06, 0.95), 0.16).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "scale", e * Vector2(0.96, 1.05), 0.16).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "scale", e * 1.5, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.22)
	tw.tween_callback(func():
		s.queue_free()
		_anel(dona.jin.global_position, 1.8))
	return true


# ------------------------------------------------------------ companheira
func alcance_busca() -> float:
	return dona.BUSCA * (1.0 + 0.15 * grau("ima"))


func _ima(dt: float) -> void:
	var r := grau("ima")
	var lo: Loot = Loot.current
	if r <= 0 or lo == null:
		return
	for c in lo.chao:
		if lo.clock - float(c.t0) < 0.9:
			continue
		var v: Vector2 = dona.p - Vector2(c.x, c.y)
		if v.length() < 60.0 + 26.0 * r and v.length() > 6.0:
			var u := v.normalized() * minf(v.length(), 240.0 * dt)
			c.x += u.x
			c.y += u.y


func _faro(dt: float) -> void:
	var r := grau("faro")
	if r <= 0 or Loot.current == null:
		return
	if _cava > 0.0:                                   # cavando: poeira, e aí o achado
		_cava -= dt
		if randf() < dt * 14.0 and Vfx.current:
			Vfx.current.spawn("bDust", dona.p.x + randf_range(-16, 16), dona.p.y, 0, {"sc": 0.5, "layer": "sorted"})
		if _cava <= 0.0:
			var lo: Loot = Loot.current
			var nv: int = lo._nivel()
			lo.derrama(dona.p.x, dona.p.y, int((14 + nv) * sqrt(Levels.forca(nv)) * (1.0 + 0.25 * r)), 8)
			if randf() < 0.07 * r:
				lo.drop({"t": "ambarraiva", "x": dona.p.x, "y": dona.p.y + 16.0}, Loot.KEYS[randi() % Loot.KEYS.size()])
			_brota("bau", dona.p + Vector2(26, 6), 12.0, 36.0, 1.1, 5.0)
			_brota("terra", dona.p + Vector2(26, 7), 4.0, 46.0, 1.1)
			dona.fala("", ["moeda", "feliz"], 1.8)
			dona._som(660, 1980, 0.35, 0.05)
		return
	var s: String = dona._sala_jin()
	if not dona.jin.moving or not (s == "" or s.begins_with("gruta")):      # só conta andando, no Bosque e nas cavernas
		cd.faro = float(cd.faro) + dt
		return
	if cd.faro <= 0.0 and dona.estado == "segue" and dona._acha(dona.p) == null and not dona.jin._blocked(dona.p.x, dona.p.y):
		cd.faro = 85.0 - 8.0 * r
		_cava = 0.9
		dona.fala("", ["olhos"], 0.9)


func moedas() -> float:
	return 0.05 * grau("moedas")


func quantas() -> int:
	return dona.CONTROLE_QUANTAS + (1 if grau("mais3") > 0 else 0)


func dura() -> float:
	return dona.CONTROLE_DURA + 2.0 * grau("mais3")
