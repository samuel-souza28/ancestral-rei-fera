extends Node2D
# Os poderes de luta da Árvore Elemental: a barra (até 4), mana, recarga e os golpes. Cada elemento tem o seu arquivo de efeitos (poder_<elemento>.gd).
# id: [mana, segundos de recarga]
const CUSTO := {"fogo1": [12, 7.0], "fogo2": [16, 14.0], "fogo3": [22, 16.0], "fogo4": [18, 15.0], "fogo6": [22, 18.0], "fogo8": [16, 15.0],
	"raio1": [14, 8.0], "raio2": [14, 9.0], "raio3": [8, 9.0], "raio4": [22, 17.0], "raio7": [18, 14.0],
	"terra1": [13, 8.0], "terra2": [15, 15.0], "terra3": [16, 13.0], "terra4": [15, 14.0], "terra5": [18, 15.0], "terra6": [20, 12.0], "terra8": [18, 13.0],
	"agua1": [12, 7.0], "agua2": [16, 11.0], "agua3": [14, 18.0], "agua4": [15, 10.0], "agua5": [15, 14.0], "agua6": [17, 14.0], "agua8": [22, 20.0],
	"vento1": [13, 7.0], "vento2": [14, 18.0], "vento3": [20, 15.0], "vento5": [13, 8.0], "vento7": [15, 14.0], "vento8": [17, 11.0]}

var pod
var player: Node2D
var monsters: Monsters
var cd := {}
var cd_max := {}
var _luz: Node2D
var _brilhos := {}
var _espera := ""                            # pedido feito no meio de um golpe ou pulo: sai assim que o Jin puder
var _espera_t := 0.0
var _bola := {}                              # a esfera de luz na ponta do cajado: {e, cor, t, solta, max, faz, g}
var _mod := {}                               # elemento: nó dos efeitos


func _ready() -> void:
	z_index = 9
	_luz = Node2D.new()
	Torre._soma(_luz)
	_luz.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_luz.draw.connect(_desenha_esfera)
	add_child(_luz)
	for e in ["fogo", "agua", "raio", "terra", "vento"]:
		var c := "res://scripts/poder_%s.gd" % e
		if ResourceLoader.exists(c):
			var n = load(c).new()
			n.name = e
			n.lutas = self
			n.pod = pod
			n.player = player
			n.monsters = monsters
			add_child(n)
			_mod[e] = n


func _process(dt: float) -> void:
	for k in cd:
		cd[k] = maxf(0.0, cd[k] - dt)
	if _espera != "":
		_espera_t -= dt
		if _espera_t <= 0.0 or pod.vitals.v.hp <= 0.0:
			_espera = ""
		elif livre():
			var id := _espera
			_espera = ""
			if id.ends_with("10"):
				pod.anc.chama(pod.Regras.elem(id))
			else:
				usa(id)
	_conjurando(minf(dt, 0.1))


# ---------------------------------------------------------------- o cajado erguido
func livre() -> bool:
	return player.conjura == null and not player.special and player.skill == null and player.dash == null and player.cast == null and player.stagger <= 0.0 and player.jump_z <= 0.0 and player.jump_v <= 0.0


func guarda(id: String) -> void:                 # espera o golpe ou o pulo terminar
	_espera = id
	_espera_t = 1.1


# ergue o cajado, a esfera de luz cresce na ponta e, quando fica cheia, o poder sai
func conjura(e: String, tempo: float, g: float, faz: Callable) -> void:
	var a = perto(player.global_position, 520.0) if tempo > 0.2 else null         # o Passo Relâmpago não vira o Jin
	if a != null:
		var d: int = player._direction_index((Vector2(a.x, a.y) - player.global_position).normalized())
		if d != player.dir:
			player.dir = d
			player._request_idle(d)
	_bola = {"e": e, "cor": pod.Regras.ELEMENTOS[e][1], "t": 0.0, "solta": tempo, "max": tempo + 0.30, "faz": faz, "g": g, "foi": false, "p": ponta()}
	player.conjura = {"t": 0.0, "max": tempo + 0.30, "e": e, "cor": pod.Regras.ELEMENTOS[e][1]}
	som(tempo + 0.1, 0.10, 500, 1700, 2.5, "bandpass")
	if GameAudio.current and GameAudio.current.ingame:
		GameAudio.current.tone(330, 880, tempo, 0.03, "sine")


func ponta() -> Vector2:                          # a pedra de âmbar do cajado, com o braço erguido
	var a: Array = FireMagic.FIRE_TIPS1["castIdle"][player.dir]
	return player.global_position + Vector2((a[0] - 128.0) * 0.5, -(246.0 - a[1]) * 0.5)


func _conjurando(dt: float) -> void:
	if _bola.is_empty():
		return
	_bola.t += dt
	if pod.vitals.v.hp <= 0.0 or (player.special and not _bola.foi):
		player.conjura = null
		_bola = {}
		_luz.queue_redraw()
		return
	if player.conjura != null:
		player.conjura.t = _bola.t
		_bola.p = ponta()
	if not _bola.foi:
		if randf() < dt * 46.0:                    # luz que vem de longe e entra na esfera
			_bola.get_or_add("vem", []).append({"a": randf() * TAU, "r": randf_range(46, 84) * _bola.g, "t": 0.0})
		if _bola.t >= _bola.solta:
			_bola.foi = true
			treme(0.10 * _bola.g)
			(_bola.faz as Callable).call()
	for x in _bola.get("vem", []):
		x.t += dt
	if _bola.t >= _bola.max:
		player.conjura = null
		_bola = {}
	_luz.queue_redraw()


func _luzinha(c: Color) -> Texture2D:
	if not _brilhos.has(c):
		_brilhos[c] = NightLights._radial(64, [[0.0, Color(c.lerp(Color.WHITE, 0.75), 1.0)], [0.25, Color(c.lerp(Color.WHITE, 0.25), 0.62)], [1.0, Color(c, 0.0)]])
	return _brilhos[c]


func _desenha_esfera() -> void:
	if _bola.is_empty():
		return
	var p: Vector2 = _bola.p
	var c: Color = _bola.cor
	var tx := _luzinha(c)
	var k := smoothstep(0.05, _bola.solta, _bola.t)
	var g: float = _bola.g
	var pulsa := 1.0 + 0.06 * sin(_bola.t * 41.0)
	if not _bola.foi:
		for x in _bola.get("vem", []):
			var u: float = clampf(x.t / 0.30, 0.0, 1.0)
			if u >= 1.0:
				continue
			var a: float = x.a + u * 1.4
			var q: Vector2 = p + Vector2(cos(a), sin(a)) * x.r * (1.0 - u * u)
			var w: Vector2 = p + Vector2(cos(a - 0.22), sin(a - 0.22)) * x.r * (1.0 - u * u) * 1.12
			_luz.draw_line(w, q, Color(c.lerp(Color.WHITE, 0.4), 0.75 * u), 1.8, true)
		var r := (6.0 + 15.0 * k) * g * pulsa
		_luz.draw_texture_rect(tx, Rect2(p - Vector2(r, r) * 2.6, Vector2(r, r) * 5.2), false, Color(1, 1, 1, 0.75 * k + 0.15))
		_luz.draw_circle(p, r * 0.52, Color(c, 0.55), true, -1.0, true)
		_luz.draw_circle(p, r * 0.32, Color(c.lerp(Color.WHITE, 0.80), 0.95), true, -1.0, true)
		for i in 3:                                  # anéis finos que giram em volta, como no Ignis
			_luz.draw_set_transform(p, _bola.t * (2.6 + i) + i * 1.05, Vector2(1.0, 0.36 + 0.10 * i))
			_luz.draw_arc(Vector2.ZERO, r * (0.95 + 0.20 * i), 0.0, TAU * 0.72, 28, Color(c.lerp(Color.WHITE, 0.12), 0.8 * k), 1.3, true)
		_luz.draw_set_transform(Vector2.ZERO)
	else:                                            # solta: a esfera se abre num clarão
		var u: float = clampf((_bola.t - _bola.solta) / 0.30, 0.0, 1.0)
		var r := (21.0 + 46.0 * u) * g
		_luz.draw_texture_rect(tx, Rect2(p - Vector2(r, r) * 1.6, Vector2(r, r) * 3.2), false, Color(1, 1, 1, 0.9 * (1.0 - u)))
		_luz.draw_arc(p, r * 0.9, 0, TAU, 48, Color(c.lerp(Color.WHITE, 0.15), 0.85 * (1.0 - u)), 3.0 * (1.0 - u) + 0.6, true)


func mana(id: String) -> float:
	return roundf(float(CUSTO[id][0]) * (0.88 if Passivas.tem("m9") else 1.0) * (1.0 - Loot.ef("custo")))


func pode(id: String) -> bool:
	return CUSTO.has(id) and pod.nv(id) > 0 and float(cd.get(id, 0.0)) <= 0.0 and pod.vitals.v.mp >= mana(id) and not player.special and pod.vitals.v.hp > 0.0


func usa(id: String) -> bool:
	if not pode(id):
		return false
	if not livre():
		guarda(id)
		return true
	pod.vitals.v.mp -= mana(id)
	cd[id] = float(CUSTO[id][1]) * pod.recarga() * (0.95 if Passivas.tem("a4") else 1.0) * (1.0 - Loot.ef("cd"))
	cd_max[id] = cd[id]
	var nv: int = pod.nv(id)
	if id == "raio3":                              # quem espera é a recarga, que cai com o nível
		cd[id] *= pod.Regras.valor(id, nv, 0) / float(CUSTO[id][1])
		cd_max[id] = cd[id]
	conjura(pod.Regras.elem(id), 0.15 if id == "raio3" else 0.36, 1.0, func(): _mod[pod.Regras.elem(id)].usa(pod.Regras.num(id), nv))
	return true


# ---------------------------------------------------------------- ajuda para os efeitos
func vivos(p: Vector2, raio: float) -> Array:
	var l := []
	for m in monsters.list:
		if not m.dead and not m.has("aliada") and Vector2(m.x - p.x, (m.y - p.y) * 1.3).length() < raio + float(Monsters.MON_T[m.t].r):
			l.append(m)
	return l


func perto(p: Vector2, raio: float):
	var x = null
	var d0 := 1e9
	for m in vivos(p, raio):
		var d := p.distance_squared_to(Vector2(m.x, m.y))
		if d < d0:
			d0 = d
			x = m
	return x


func frente() -> Vector2:                    # para onde o Jin olha (0 = costas, girando para a direita)
	return Vector2.UP.rotated(int(player.dir) * TAU / 8.0)


func mira(alcance: float) -> Vector2:
	var m = perto(player.global_position, alcance)
	return (Vector2(m.x, m.y) - player.global_position).normalized() if m != null else frente()


func meio(alcance: float, longe: float) -> Vector2:      # o centro do grupo mais perto
	var P := player.global_position
	var a = perto(P, alcance)
	if a == null:
		return P + frente() * Vector2(1.0, 0.7) * longe
	var s := Vector2.ZERO
	var g := vivos(Vector2(a.x, a.y), 170.0)
	for m in g:
		s += Vector2(m.x, m.y)
	return s / maxi(1, g.size()) if not g.is_empty() else Vector2(a.x, a.y)


func golpeia(m: Dictionary, pct: float, e: String, de: Vector2, kb := 60.0) -> void:
	if m.dead or m.has("aliada"):
		return
	var u := (Vector2(m.x, m.y) - de).normalized()
	pod._dentro = true
	monsters.damage(m, pod.forca(pct, e), u.x, u.y, kb, "el_" + e)
	pod._dentro = false


func treme(f: float) -> void:
	player.shake = maxf(player.shake, f)


func som(dur: float, vol: float, f0: float, f1: float, q := 0.8, tipo := "lowpass") -> void:
	if GameAudio.current and GameAudio.current.ingame:
		GameAudio.current.hit(dur, vol, f0, f1, q, tipo)


func luzes() -> Array:
	var l := []
	if not _bola.is_empty():
		l.append([_bola.p, 120.0 * _bola.g, 0.65 * smoothstep(0.0, _bola.solta, _bola.t) * (1.0 - smoothstep(_bola.solta, _bola.max, _bola.t))])
	for e in _mod:
		l.append_array(_mod[e].luzes())
	return l


func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	if not _bola.is_empty():
		var x: Array = [_bola.p, 105.0 * _bola.g, 0.8 * smoothstep(0.0, _bola.solta, _bola.t) * (1.0 - smoothstep(_bola.solta, _bola.max, _bola.t))]
		nl.add_light(_luzinha(_bola.cor), Rect2(x[0] - Vector2(x[1], x[1]), Vector2(x[1], x[1]) * 2.0), night * float(x[2]))
	for e in _mod:
		for x in _mod[e].luzes():
			var r: float = x[1] * 0.9
			nl.add_light(_mod[e].brilho, Rect2(x[0] - Vector2(r, r), Vector2(r, r) * 2.0), night * float(x[2]))
