extends RefCounted
# Caça das missões (missoes.gd): no Bosque, uma trilha de rastros (pegadas, pétalas, gotas, garras) leva até uma fera marcada,
# maior e mais forte, com contorno dourado. Só o próximo rastro brilha; longe dele, uma setinha ao lado do Jin aponta o caminho.
# alvo: {tipo: "caca", fera, cor, forca, tam, rastro (ícone em assets/missoes), dicas: [uma por rastro], o}
# Guardado em a.p: tr (pontos da trilha), lido (rastros já vistos), ok. A fera vive só na memória: se sumir, volta quando o Jin chega no último rastro.
const N := 3
const LE := 78.0                 # chega perto e lê o rastro
const SETA := 300.0              # mais longe que isso, a setinha aparece

var ms: Node
var _feras := {}                 # id -> monstro (Dictionary) ou onça
var _venceu := {}


func _bosque() -> bool:
	var m: Node = ms.main
	if m.get("torre") and m.torre and m.torre.ativo:
		return false
	return m.monsters != null and m.monsters.active_zone()


const BESOURO := Vector2(5517, 3590)   # a clareira do chefe (boss.gd): lá a fera não nasce
func _livre(x: float, y: float) -> bool:
	var W: Vector2 = ms.player.world_size
	if x < 120.0 or y < 140.0 or x > W.x - 120.0 or y > W.y - 140.0 or Vector2(x, y).distance_to(BESOURO) < 1250.0:
		return false
	var mt = ms.main.get("mountains")
	if mt and mt.code(x, y) > 0:
		return false
	var rv = ms.main.get("river")
	if rv and x < rv.RIVER_W and y < rv.RIVER_H and rv.foot_zone(x, y) <= 3:
		return false
	return ms.player.creature_free(x, y)


func _ponto(de: Vector2, ang: float, r0: float, r1: float):
	for k in 40:
		var a := ang + (randf() - 0.5) * (1.2 if k < 20 else TAU)
		var r := lerpf(r0, r1, randf())
		var p := de + Vector2(cos(a) * r, sin(a) * r * 0.72)
		if _livre(p.x, p.y):
			return p
	return null


func _trilha(a: Dictionary) -> bool:
	var P: Vector2 = ms.player.global_position
	var ang := randf() * TAU
	var l := []
	var de := P
	for i in N + 1:                                  # três rastros e o lugar da fera
		var p = _ponto(de, ang, 340.0 if i == 0 else 380.0, 520.0 if i == 0 else 600.0)
		if p == null:
			return false
		ang = (p - de).angle()
		l.append([roundf(p.x), roundf(p.y)])
		de = p
	a.p.tr = l
	a.p.lido = 0
	ms.grava()
	return true


func update(dt: float) -> void:
	var dentro := _bosque()
	var P: Vector2 = ms.player.global_position
	for a in ms.ativas:
		var v: Dictionary = ms._m(a.id).alvo
		if v.tipo != "caca":
			continue
		if a.p.get("ok", false):
			continue
		if not dentro:
			continue
		if not a.p.has("tr") and not _trilha(a):
			continue
		var tr: Array = a.p.tr
		var lido := int(a.p.get("lido", 0))
		if lido < N:
			var q := Vector2(tr[lido][0], tr[lido][1])
			if Vector2(P.x - q.x, (P.y - q.y) * 1.3).length() < LE:
				a.p.lido = lido + 1
				var dicas: Array = v.get("dicas", [])
				var fl = ms.main.loot.floats if ms.main.loot else null
				if fl:
					fl.lvl_float(str(dicas[lido]) if lido < dicas.size() else "Um rastro! Segue adiante.", Color("#ffcf5c"), q.x, q.y - 60.0, false)
				ms._som([[440.0, 660.0, 0.10], [660.0, 880.0, 0.14]] if lido < N - 1 else [[392.0, 392.0, 0.14], [311.0, 311.0, 0.3]])
				ms._andou_caca(a, int(a.p.lido))
		else:
			var f = _feras.get(a.id)
			var vivo: bool = f != null and not f.get("dead", false) and not f.get("gone", false) and (not f.has("onca") or ms.main.onca.list.has(f))
			var fim := Vector2(tr[N][0], tr[N][1])
			if not vivo and P.distance_to(fim) < 900.0:
				_solta(a, v, fim)


	for id in _feras.keys():                          # missão pronta, entregue ou largada: a fera vai embora
		var a = ms.ativa(id)
		if a == null or a.p.get("ok", false):
			_some(id, P)


func _solta(a: Dictionary, v: Dictionary, p: Vector2) -> void:
	var f := {}
	if str(v.fera) == "onca":
		if ms.main.get("onca") and ms.main.onca:
			f = ms.main.onca.marca(p.x, p.y, a.id, float(v.get("forca", 2.0)))
	else:
		f = ms.main.monsters.spawn(str(v.fera), p.x, p.y, str(v.get("cor", "")))
		if not f.is_empty():
			f.marcada = a.id
			f.tam = float(v.get("tam", 1.4))
			f.hpMax = float(f.get("hpMax", f.hp)) * float(v.get("forca", 3.0))
			f.hp = f.hpMax
			f.st = "chase"
			f.prov = 30.0
	if not f.is_empty():
		_feras[a.id] = f
		if not a.p.get("viu", false):
			a.p.viu = true
			ms.main.hud_node.toast(str(v.get("achou", "Achou a fera marcada! Derrube ela.")))


func _some(id: String, P: Vector2) -> void:          # a onça vencida foge e some
	var f = _feras.get(id)
	if f == null or not f.has("onca"):
		if f != null and not f.get("dead", false):
			f.erase("marcada")
		_feras.erase(id)
	else:
		if not f.has("vai"):
			f.vai = ms.t
		if Vector2(f.x, f.y).distance_to(P) > 700.0 or ms.t - float(f.vai) > 4.0:
			ms.main.onca.tira_marca(id)
			_feras.erase(id)


func larga(id: String) -> void:
	var f = _feras.get(id)
	if f != null:
		if f.has("onca"):
			ms.main.onca.tira_marca(id)
		elif not f.get("dead", false):
			f.erase("marcada")
			f.tam = 1.0
	_feras.erase(id)


func desenha(no: Node2D, v: Rect2, t: float) -> void:
	if not _bosque():
		return
	var P: Vector2 = ms.player.global_position
	for a in ms.ativas:
		var al: Dictionary = ms._m(a.id).alvo
		if al.tipo != "caca" or a.p.get("ok", false) or not a.p.has("tr"):
			continue
		var tr: Array = a.p.tr
		var lido := int(a.p.get("lido", 0))
		var tx: Texture2D = ms.icone(str(al.get("rastro", "rastro_garra")))
		for i in mini(lido + 1, N):
			var q := Vector2(tr[i][0], tr[i][1])
			if not v.has_point(q):
				continue
			var vez := i == lido
			if vez:                                      # o próximo rastro pulsa no chão
				var k := 0.5 + 0.5 * sin(t * 3.2)
				no.draw_set_transform(q, 0.0, Vector2(1, 0.42))
				no.draw_arc(Vector2.ZERO, 30.0 + 8.0 * k, 0, TAU, 32, Color(1.0, 0.82, 0.38, 0.55 - 0.3 * k), 2.5, true)
				no.draw_circle(Vector2.ZERO, 26.0, Color(1.0, 0.85, 0.45, 0.13 + 0.08 * k), true, -1.0, true)
				no.draw_set_transform_matrix(Transform2D.IDENTITY)
			no.draw_texture_rect(tx, Rect2(q - Vector2(28, 40), Vector2(56, 56)), false, Color(1, 1, 1, 0.95 if vez else 0.45))
		var alvo := Vector2(tr[mini(lido, N)][0], tr[mini(lido, N)][1])
		var f = _feras.get(a.id)
		if f != null and not f.get("dead", false) and v.has_point(Vector2(f.x, f.y)):     # anel dourado no chão da fera marcada
			var k2 := 0.5 + 0.5 * sin(t * 4.0)
			var r := 46.0 * (1.6 if f.has("onca") else float(f.get("tam", 1.0)))
			no.draw_set_transform(Vector2(f.x, f.y), 0.0, Vector2(1, 0.38))
			no.draw_arc(Vector2.ZERO, r + 6.0 * k2, 0, TAU, 40, Color(1.0, 0.80, 0.32, (0.75 - 0.3 * k2) * float(f.get("alpha", 1.0))), 3.0, true)
			no.draw_set_transform_matrix(Transform2D.IDENTITY)
		if lido >= N and f != null and not f.get("dead", false):
			alvo = Vector2(f.x, f.y)
		var dd := alvo - P
		if dd.length() > SETA:                           # setinha dourada ao lado do Jin
			var u := dd.normalized()
			var c := P + Vector2(u.x * 74.0, u.y * 52.0 - 40.0)
			var w := Vector2(-u.y, u.x)
			var al2 := 0.55 + 0.35 * sin(t * 4.0)
			no.draw_colored_polygon(PackedVector2Array([c + u * 13.0, c - u * 7.0 + w * 9.0, c - u * 2.0, c - u * 7.0 - w * 9.0]), Color(1.0, 0.82, 0.36, al2))
