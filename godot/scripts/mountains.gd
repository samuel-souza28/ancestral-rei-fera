class_name Mountains
extends Node
# Paredões esculpidos por tools/gerar_paredoes.py e pintar_paredoes.py: cordilheira (norte, nordeste e leste), montanha cinza e montanha do corredor. Mapa de níveis por ponto (2 px do mundo): 0 chão;
# 1..9 topo do patamar; 11..19 parede (sólida); 20+i escada i (liga a -> b, pode ser diagonal). O Jin só pisa o
# topo do próprio nível e as escadas dele; bichos usam o nível 0 (a montanha inteira é sólida para eles). Com o
# Jin atrás de um pedaço mais alto, a pedra é redesenhada por cima dele.

const TOPO := -960.0             # a cordilheira norte sobe até aqui, acima do antigo limite do mapa
const TOPO_X0 := 7900.0          # a partir daqui a câmera volta aos poucos ao limite antigo (y = 0)
const TOPO_X1 := 8450.0
const FOOT_W := 14.0
const FOOT_H := 6.0

var player: Node2D
var list: Array = []
var level := 0                   # player.mtnLevel
var ent_player := true           # mtnCollideEnt == player (falso para os bichos)
var _ov: Node2D
var _ov_rects: Array = []        # [Rect2 destino (relativo ao Jin), Rect2 origem, textura]


func _ready() -> void:
	var data: Array = JSON.parse_string(FileAccess.open("res://data/mountains.json", FileAccess.READ).get_as_text())
	data.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://data/torre_montanha.json")))   # pico da Torre
	data.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_montanha.json")))   # colina do castelo (tools/gerar_reino_colina.py)
	data.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://data/outeiro.json")))   # elevação perto de onde o Jin nasce: só níveis, a arte vai no chão (tools/rio)
	for d in data:
		var f := FileAccess.open("res://data/mtn_%s.bin" % d.name, FileAccess.READ)
		var m := {"name": d.name, "x": float(d.x), "y": float(d.y), "s": float(d.s), "w": int(d.w), "h": int(d.h),
			"stairs": d.stairs, "segs": d.segs, "lv": f.get_buffer(f.get_length()).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)}
		list.append(m)
	for b in JSON.parse_string(FileAccess.open("res://data/mtn_blocos.json", FileAccess.READ).get_as_text()):
		_arte[Vector2i(int(b[0]), int(b[1]))] = true
	for b in JSON.parse_string(FileAccess.get_file_as_string("res://data/torre_blocos.json")):
		_arte[Vector2i(int(b[0]), int(b[1]))] = true
	for b in JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_blocos.json")):
		_arte[Vector2i(int(b[0]), int(b[1]))] = true
	_ov = Node2D.new()
	_ov.name = "PedraDaMontanha"
	_ov.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ov.draw.connect(_draw_ov)
	player.add_child(_ov)


# ---------- arte em resolução cheia: blocos de 512 px alinhados ao mundo, carregados perto da câmera ----------
const BLOCO := 512
var _arte := {}                  # Vector2i(canto no mundo) -> existe
var _bl := {}                    # Vector2i -> {ground, over, tex}
var _pedidos := {}               # Vector2i -> true (carregando em segundo plano)


static func _caminho(k: Vector2i) -> String:
	return "res://assets/mountains/b_%d_%d.png" % [k.x, k.y]


func _sprite(tex: Texture2D, k: Vector2i, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = Vector2(k)
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	return s


func _poe_bloco(k: Vector2i, tex: Texture2D) -> void:
	# drawSmartGround (no chão) e drawAmberRootLayers (por cima das sombras, só com o Jin no chão)
	_bl[k] = {"tex": tex, "ground": _sprite(tex, k, -19), "over": _sprite(tex, k, -12)}


func _blocos(view: Rect2) -> void:
	var longe := view.grow(700.0)
	var x0 := int(floor(longe.position.x / BLOCO))
	var x1 := int(floor(longe.end.x / BLOCO))
	var y0 := int(floor(longe.position.y / BLOCO))
	var y1 := int(floor(longe.end.y / BLOCO))
	var novos := 0
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var k := Vector2i(cx * BLOCO, cy * BLOCO)
			if _bl.has(k) or not _arte.has(k):
				continue
			var visivel := Rect2(Vector2(k), Vector2(BLOCO, BLOCO)).intersects(view)
			if not _pedidos.has(k):
				_pedidos[k] = true
				ResourceLoader.load_threaded_request(_caminho(k))
			var st := ResourceLoader.load_threaded_get_status(_caminho(k))
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:      # nunca espera parado: entra quando chegar
				continue
			if visivel or novos < 1:
				novos += 1
				_pedidos.erase(k)
				_poe_bloco(k, ResourceLoader.load_threaded_get(_caminho(k)) if st == ResourceLoader.THREAD_LOAD_LOADED else load(_caminho(k)))
	var fica := view.grow(1500.0)
	for k in _pedidos.keys():
		if not fica.has_point(Vector2(k) + Vector2(BLOCO, BLOCO) / 2.0) and ResourceLoader.load_threaded_get_status(_caminho(k)) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(_caminho(k))
			_pedidos.erase(k)
	for k in _bl.keys():
		var r := Rect2(Vector2(k), Vector2(BLOCO, BLOCO))
		if not r.intersects(fica):
			_bl[k].ground.queue_free()
			_bl[k].over.queue_free()
			_bl.erase(k)
			continue
		var on := r.intersects(view.grow(20.0))
		_bl[k].ground.visible = on
		_bl[k].over.visible = on and level <= 0


# parte dos paredões visíveis que já entrou (para a tela de carregamento e a passagem da Torre)
func progresso(view: Rect2) -> float:
	var n := 0
	var ok := 0
	for cy in range(int(floor(view.position.y / BLOCO)), int(floor(view.end.y / BLOCO)) + 1):
		for cx in range(int(floor(view.position.x / BLOCO)), int(floor(view.end.x / BLOCO)) + 1):
			var k := Vector2i(cx * BLOCO, cy * BLOCO)
			if _arte.has(k):
				n += 1
				ok += 1 if _bl.has(k) else 0
	return float(ok) / n if n > 0 else 1.0


func mtn_at(px: float, py: float, mg: float = 0.0):
	for m in list:
		if px >= m.x - mg and px < m.x + m.w * m.s + mg and py >= m.y - mg and py < m.y + m.h * m.s + mg:
			return m
	return null


func code_in(m, px: float, py: float) -> int:
	if m == null:
		return 0
	var x := int(floor((px - m.x) / m.s))
	var y := int(floor((py - m.y) / m.s))
	if x < 0 or y < 0 or x >= m.w or y >= m.h:
		# emenda entre as imagens da cordilheira: o ponto pode cair na peça vizinha
		for o in list:
			if o != m and px >= o.x and px < o.x + o.w * o.s and py >= o.y and py < o.y + o.h * o.s:
				var c: int = o.lv[int((py - o.y) / o.s) * o.w + int((px - o.x) / o.s)]
				return c if c < 20 else 19
		return 0
	return m.lv[y * m.w + x]


func code(px: float, py: float) -> int:
	return code_in(mtn_at(px, py, 0.0), px, py)


static func level_of(c: int, last: int) -> int:
	if c >= 1 and c <= 9:
		return c
	return 0 if c == 0 else last


static func _passable(m: Dictionary, c: int, L: int, cur: int) -> bool:
	if cur >= 20:
		var s: Dictionary = m.stairs[cur - 20]
		if c == cur:
			return true
		if c >= 20:
			return false
		return c == int(s.b) or c == int(s.a)
	if c == 0:
		return L == 0
	if c <= 9:
		return c == L
	if c >= 20:
		var s2: Dictionary = m.stairs[c - 20]
		return L == int(s2.a) or L == int(s2.b)
	return false


# mtnBlockedAt
func blocked_at(px: float, py: float) -> bool:
	var m = mtn_at(px, py, 24.0)
	if m == null:
		return false
	var cur := 0
	var L := 0
	if ent_player:
		var p := player.global_position
		cur = code_in(m, p.x, p.y)
		L = level_of(cur, level)
	var hw := FOOT_W / 2.0
	for o in [Vector2(0, 0), Vector2(-hw, 0), Vector2(hw, 0), Vector2(-hw, -FOOT_H), Vector2(hw, -FOOT_H)]:
		if not _passable(m, code_in(m, px + o.x, py + o.y), L, cur):
			return true
	return false


static func limite_topo(x: float) -> float:
	return TOPO * (1.0 - smoothstep(TOPO_X0, TOPO_X1, x))


func level_update() -> void:
	var p := player.global_position
	level = level_of(code(p.x, p.y), level)


# mtnStairSteer
func stair_steer(v: Vector2) -> Vector2:
	var p := player.global_position
	var m = mtn_at(p.x, p.y, 0.0)
	var c := code_in(m, p.x, p.y)
	if c < 20 or absf(v.y) < 0.3:
		return v
	var s: Dictionary = m.stairs[c - 20]
	var mg := v.length()
	var d := 1.0 if v.y < 0 else -1.0
	return Vector2(float(s.ax) * d * mg + v.x * 0.25, float(s.ay) * d * mg)


func update(view: Rect2) -> void:
	_blocos(view)
	_build_ov()


# mtnOverlay: trechos de pedra de nível acima do Jin cuja base fica ao sul dos pés, só no retângulo do Jin
func _build_ov() -> void:
	_ov_rects.clear()
	var spr: Sprite2D = player.get("_spr")
	if spr == null:
		_ov.queue_redraw()
		return
	var d := ShadowPass.sprite_draw(spr)
	if d.is_empty():
		_ov.queue_redraw()
		return
	var p := player.global_position
	var wx0: float = roundf(d.L)
	var wy0: float = roundf(d.T)
	var wx1: float = wx0 + roundf(d.w)
	var wy1: float = wy0 + roundf(d.w)
	for m in list:
		var s: float = m.s
		if wx1 < m.x or wx0 > m.x + m.w * s or wy1 < m.y or wy0 > m.y + m.h * s:
			continue
		var c := code_in(m, p.x, p.y)
		var L: int = int(m.stairs[c - 20].b) if c >= 20 else level_of(c, level)
		if L >= m.segs.size():
			continue
		var fy: float = (p.y - m.y) / s + 1.0
		var c0 := maxi(0, int(floor((wx0 - m.x) / s)))
		var c1 := mini(m.w - 1, int(floor((wx1 - m.x) / s)))
		var t0 := maxi(0, int(floor((wy0 - m.y) / s)))
		var t1 := mini(m.h, int(ceil((wy1 - m.y) / s)))
		var S: Array = m.segs[L]
		for x in range(c0, c1 + 1):
			var sg: Array = S[x]
			var k := 0
			while k < sg.size():
				var top: int = sg[k]
				var bot: int = sg[k + 1]
				k += 2
				if bot <= fy or bot <= t0 or top >= t1:
					continue
				var a := maxi(top, t0)
				var b := mini(bot, t1)
				# trecho da coluna em pixels do mundo, cortado nos blocos de arte
				var wx: float = m.x + x * s
				var ya: float = m.y + a * s
				var yb: float = m.y + b * s
				while ya < yb:
					var k2 := Vector2i(int(floor(wx / BLOCO)) * BLOCO, int(floor(ya / BLOCO)) * BLOCO)
					var yf := minf(yb, k2.y + BLOCO)
					if _bl.has(k2):
						_ov_rects.append([Rect2(wx - p.x, ya - p.y, s, yf - ya), Rect2(wx - k2.x, ya - k2.y, s, yf - ya), _bl[k2].tex])
					ya = yf
	_ov.queue_redraw()


func _draw_ov() -> void:
	for r in _ov_rects:
		_ov.draw_texture_rect_region(r[2], r[0], r[1])
