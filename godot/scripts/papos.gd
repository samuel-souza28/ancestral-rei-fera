# Conversas entre os moradores (1.3.3): quando dois se encontram, param, viram um para o outro e conversam em balõezinhos com emojis e falas curtas
# (data/papos.json; folha de emojis em assets/papos/emojis.png, tools/arte_emojis.py). Quem está perto do Jin às vezes acena para ele.
# Sem class_name: entra por atualização. A Cidade cria e chama (cidade.gd: _papos).
extends Node2D

const Q := 128.0
const COL := 10
const PERTO := 112.0                           # distância em que dois se encontram
const CRIANCA := ["bia", "nico", "teo", "mila", "caio", "livia"]
const NOBRE := ["valdemar", "otaviano", "helena", "aurora", "cassio", "silvano"]
const LONGE := {"dante+guto": 330.0}           # os dois do portão conversam de um lado para o outro
const FALA := 13.0                             # altura da letra no mundo
var c                                          # a Cidade
var d: Dictionary
var em: Dictionary
var folha: Texture2D
var fonte: Font
var t := 0.0
var ativos: Array = []                         # {a, b, s: falas, i, t0, fim}
var _descansa := {}                            # nome -> quando pode de novo
var _dupla := {}                               # "a+b" -> quando pode de novo
var _ultima := {}                              # "a+b" -> última conversa sorteada
var _solo := {}                                # nome -> {e, t0}
var _acenou := {}
var _ve := 0.0


func _init() -> void:
	z_index = 62
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	d = JSON.parse_string(FileAccess.get_file_as_string("res://data/papos.json"))
	em = JSON.parse_string(FileAccess.get_file_as_string("res://data/papos_emojis.json"))
	folha = load("res://assets/papos/emojis.png")
	fonte = load("res://assets/menu/gaia.woff2")


static func grupo(q: String) -> String:
	return "crianca" if q in CRIANCA else "nobre" if q in NOBRE else "guarda" if Cidadao.TROPA.has(q) else "povo"


func limpa() -> void:
	ativos.clear()
	_solo.clear()
	queue_redraw()


func de(q: String):
	for p in ativos:
		if p.a == q or p.b == q:
			return p
	return null


# para onde ele olha: o par, durante a conversa; senão null
func olha(q: String):
	var p = de(q)
	if p == null:
		return null
	var g = c.povo.get(p.b if p.a == q else p.a)
	return g.position if g else null


func descansando(q: String) -> bool:           # acabou de conversar: desvia de quem está na frente em vez de parar
	return float(_descansa.get(q, 0.0)) > t


func _livre(q: String, g: Cidadao) -> bool:
	if g._papo > 0.0 or descansando(q) or de(q) != null or not is_instance_valid(g):
		return false
	if g is Soldado and not g.estado in ["posto", "ronda"]:
		return false
	return q != "cavalo" and not (c._rondas.has(q) and c._rondas[q].treina)


func _escolhe(a: String, b: String) -> Array:       # [a, b, falas], com a e b na ordem das falas
	if a > b:
		var x := a
		a = b
		b = x
	var k := a + "+" + b
	var l: Array = d.pares.get(k, [])
	var troca := false
	var h: float = c.hora
	var x := randf()
	if l.is_empty() or x < 0.35:
		var ga := grupo(a)
		var gb := grupo(b)
		if ga > gb:
			troca = true
		var geral: Array = d.grupos.get(ga + "+" + gb if not troca else gb + "+" + ga, [])
		if ga == gb and randf() < 0.5:
			troca = true
		if l.is_empty() or x < 0.18:
			l = geral
		else:
			troca = false
	if c.it.main.captura and c.it.main.captura.chove() and randf() < 0.45:
		l = d.chuva
	elif (h >= 18.0 or h < 5.5) and randf() < 0.4:
		l = d.noite
	if l.is_empty():
		return []
	var i := randi() % l.size()
	if l.size() > 1 and _ultima.get(k, "") == str(l[i]):      # não repete a mesma em seguida
		i = (i + 1) % l.size()
	_ultima[k] = str(l[i])
	return [b, a, l[i]] if troca else [a, b, l[i]]


func _comeca(a: String, b: String) -> void:
	var e := _escolhe(a, b)
	if e.is_empty():
		return
	ativos.append({"a": e[0], "b": e[1], "s": e[2], "i": -1, "t0": t, "fim": t + 0.45, "k": (a + "+" + b) if a < b else (b + "+" + a)})
	for q in [a, b]:
		_solo.erase(q)
		var g: Cidadao = c.povo[q]
		g._vira(c.povo[b if q == a else a].position)


func _dura(f: Array) -> float:
	return 1.35 + 0.050 * str(f[1]).length() + 0.25 * f[2].size()


func _acaba(p: Dictionary) -> void:
	ativos.erase(p)
	for q in [p.a, p.b]:
		_descansa[q] = t + 13.0 + randf() * 9.0
		var g = c.povo.get(q)
		if g is Soldado:
			g._alvo = g.base
	_dupla[p.k] = t + 45.0 + randf() * 30.0


func update(dt: float) -> void:
	t += dt
	var jin: Vector2 = c.it.player.global_position
	for p in ativos.duplicate():
		var ga = c.povo.get(p.a)
		var gb = c.povo.get(p.b)
		if ga == null or gb == null:
			ativos.erase(p)
			continue
		if ga._papo > 1.0 or gb._papo > 1.0 or (ga is Soldado and not ga.estado in ["posto", "ronda"]) or (gb is Soldado and not gb.estado in ["posto", "ronda"]):      # o Jin falou com um deles, ou começou uma luta
			_acaba(p)
			continue
		for g in [ga, gb]:
			if g is Soldado and g._papo <= 0.0:
				g._vira(gb.position if g == ga else ga.position)
		if t >= p.fim:
			p.i += 1
			if p.i >= p.s.size():
				_acaba(p)
				continue
			p.t0 = t
			p.fim = t + _dura(p.s[p.i])
			_blip(c.povo[p.a if int(p.s[p.i][0]) == 0 else p.b], jin)
		if p.i >= 0:                                 # quem fala mexe a cabeça
			var f = c.povo[p.a if int(p.s[p.i][0]) == 0 else p.b]
			if not (f is Soldado) and t < p.fim - 0.4:
				f._papo = maxf(f._papo, 0.2)
	for q in _solo.keys():
		if t - float(_solo[q].t0) > 1.9 or not c.povo.has(q):
			_solo.erase(q)
	_ve -= dt
	if _ve <= 0.0:
		_ve = 0.22
		_procura(jin)
	queue_redraw()


func _procura(jin: Vector2) -> void:
	var l: Array = c.povo.keys()
	for i in l.size():
		var a: String = l[i]
		var ga: Cidadao = c.povo[a]
		if not _livre(a, ga):
			continue
		var dj := ga.position.distance_to(jin)
		if dj < 150.0 and not _solo.has(a) and float(_acenou.get(a, -99.0)) < t:      # cumprimenta o Jin
			_acenou[a] = t + 60.0 + randf() * 60.0
			if randf() < 0.5:
				var s: Dictionary = d.sozinho
				var e: Array = s.get(a, s[grupo(a)])
				_solo[a] = {"e": e[randi() % e.size()], "t0": t}
				_blip(ga, jin)
		if dj < 105.0:                                 # o Jin está falando com ele: a conversa fica para depois
			continue
		for j in range(i + 1, l.size()):
			var b: String = l[j]
			var gb: Cidadao = c.povo[b]
			var k := a + "+" + b if a < b else b + "+" + a
			var dist := ga.position.distance_to(gb.position)
			if dist > float(LONGE.get(k, PERTO)) or dist < 50.0 or float(_dupla.get(k, 0.0)) > t or not _livre(b, gb) or gb.position.distance_to(jin) < 105.0:
				continue
			_comeca(a, b)
			break


func _blip(g: Node2D, jin: Vector2) -> void:           # um "blip" baixinho, mais agudo nas crianças
	var k := g.position.distance_to(jin)
	if k > 460.0 or GameAudio.current == null:
		return
	var f: float = {"crianca": 760.0, "guarda": 330.0, "nobre": 440.0}.get(grupo(g.quem), 520.0) * (0.94 + randf() * 0.12)
	GameAudio.current.tone(f, f * 1.22, 0.07, 0.016 * (1.0 - k / 520.0), "sine")


func falando(q: String) -> bool:                       # com balão na tela agora: a insígnia de missão espera (missoes.gd)
	if _solo.has(q):
		return true
	var p = de(q)
	return p != null and p.i >= 0 and (p.a if int(p.s[p.i][0]) == 0 else p.b) == q


# ---------------------------------------------------------------- desenho
func _topo(_q: String, g: Node2D) -> Vector2:
	var alto := 150.0
	if g.get("m") is Dictionary and g.m.has("alt") and not (g.m.alt is Array):
		alto = float(g.m.alt)
	return g.position + Vector2(0, -alto - 9.0)


func _desenha_balao(p: Vector2, txt: String, es: Array, idade: float, falta: float) -> void:
	var k := clampf(idade / 0.22, 0.0, 1.0)
	k = 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)          # salta e assenta
	var al := clampf(falta / 0.22, 0.0, 1.0) * clampf(idade / 0.08, 0.0, 1.0)
	if al <= 0.0 or k <= 0.0:
		return
	var so := txt == ""
	var ie := 30.0 if so else 20.0
	var lt := 0.0 if so else fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(FALA * 2.0)).x * 0.5
	var w := lt + es.size() * (ie + 3.0) - (3.0 if so else 0.0) + (0.0 if so or es.is_empty() else 3.0) + (16.0 if so else 20.0)
	var h := ie + 10.0 if so else 28.0
	draw_set_transform(p + Vector2(0, sin(t * 2.6) * 1.2), 0.0, Vector2(k, k))
	var r := Rect2(-w * 0.5, -h - 9.0, w, h)
	for m in 3:                                       # sombra, contorno e papel
		var cor: Color = [Color(0, 0, 0, 0.22 * al), Color(0.24, 0.16, 0.10, al), Color(1.0, 0.975, 0.91, al)][m]
		var g := [0.6, 1.7, 0.0][m] as float
		var o := Vector2(0, 2.5) if m == 0 else Vector2.ZERO
		var s := StyleBoxFlat.new()
		s.bg_color = cor
		s.set_corner_radius_all(int(h * 0.5 + g))
		s.corner_detail = 10
		s.anti_aliasing_size = 0.7
		draw_style_box(s, Rect2(r.position - Vector2(g, g) + o, r.size + Vector2(g, g) * 2.0))
		draw_colored_polygon(PackedVector2Array([Vector2(-6.0 - g, -10.0 - (0.0 if m < 2 else 1.5)) + o, Vector2(6.0 + g, -10.0 - (0.0 if m < 2 else 1.5)) + o, Vector2(0, -1.0 + g * 1.3) + o]), cor)
	var x := r.position.x + (8.0 if so else 10.0)
	if not so:
		draw_set_transform(p + Vector2(0, sin(t * 2.6) * 1.2), 0.0, Vector2(k, k) * 0.5)
		draw_string(fonte, Vector2(x * 2.0, (r.get_center().y + FALA * 0.34) * 2.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(FALA * 2.0), Color(0.20, 0.13, 0.08, al))
		draw_set_transform(p + Vector2(0, sin(t * 2.6) * 1.2), 0.0, Vector2(k, k))
		x += lt + 5.0
	for e in es:
		var i := int(em[e])
		var z := ie * (1.0 + 0.07 * sin(t * 7.0 + i))
		draw_texture_rect_region(folha, Rect2(Vector2(x + ie * 0.5, r.get_center().y) - Vector2(z, z) * 0.5, Vector2(z, z)), Rect2((i % COL) * Q, (i / COL) * Q, Q, Q), Color(1, 1, 1, al))
		x += ie + 3.0
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw() -> void:
	for p in ativos:
		if p.i < 0:
			continue
		var q: String = p.a if int(p.s[p.i][0]) == 0 else p.b
		if c.povo.has(q):
			_desenha_balao(_topo(q, c.povo[q]), p.s[p.i][1], p.s[p.i][2], t - p.t0, p.fim - t)
	for q in _solo:
		if c.povo.has(q):
			_desenha_balao(_topo(q, c.povo[q]), "", [_solo[q].e], t - _solo[q].t0, 1.9 - (t - _solo[q].t0))
