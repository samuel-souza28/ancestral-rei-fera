# Protótipo do Rei Fera no Godot: o Bosque de Âmbar (área base 3000 x 2300 da v508),
# com o chão, as árvores e as plantas do jogo, e o Jin andando com o analógico.
extends Node2D

const MAP_W := 3000
const MAP_H := 2300
const SPAWN := Vector2(1500, 1150)
const CHUNK := 512
const AMBER_V0 := 8
const AMBER_SHARE := 0.72
const TREE_FRAME_FPS := 2.6

var _trees: Array = []  # {x, y, v, w, h, rx}


class Lcg:
	# Mesmo gerador da v508 (rngFactory), para as árvores ficarem nos mesmos lugares.
	var s: int
	func _init(seed: int) -> void:
		s = seed & 0xFFFFFFFF
	func next() -> float:
		s = (s * 1664525 + 1013904223) & 0xFFFFFFFF
		return float(s) / 4294967296.0


func _ready() -> void:
	_make_ground()
	_place_trees()
	_make_deco()
	var world := Node2D.new()
	world.name = "YSort"
	world.y_sort_enabled = true
	add_child(world)
	for t in _trees:
		world.add_child(_make_tree(t))
	var player: CharacterBody2D = preload("res://scripts/player.gd").new()
	player.name = "Jin"
	player.position = SPAWN
	player.map_size = Vector2(MAP_W, MAP_H)
	world.add_child(player)
	var hud: CanvasLayer = preload("res://scripts/hud.gd").new()
	hud.name = "HUD"
	add_child(hud)
	player.hud = hud
	_make_borders()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			var at: Node = load("res://scripts/autotest.gd").new()
			at.out_dir = a.substr(11)
			add_child(at)
		elif a.begins_with("--runtest="):
			var rt: Node = load("res://scripts/runtest.gd").new()
			rt.out_dir = a.substr(10)
			add_child(rt)


# ---------- chão: um retângulo só, com os 3 ladrilhos do jogo misturados por um shader ----------
func _make_ground() -> void:
	var g := Node2D.new()
	g.name = "Ground"
	g.z_index = -20
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/ground.gdshader")
	mat.set_shader_parameter("lush", load("res://assets/ground/lush.webp"))
	mat.set_shader_parameter("leaf", load("res://assets/ground/leaf.webp"))
	mat.set_shader_parameter("mixt", load("res://assets/ground/mix.webp"))
	mat.set_shader_parameter("soil", load("res://assets/ground/soil.webp"))
	mat.set_shader_parameter("noise", load("res://assets/ground/noise.png"))
	mat.set_shader_parameter("clearing", SPAWN)
	g.material = mat
	g.draw.connect(func(): g.draw_rect(Rect2(0, 0, MAP_W, MAP_H), Color.WHITE))
	add_child(g)


# ---------- árvores: mesma regra de createForest() da v508 (62 árvores, clareira no centro) ----------
func _place_trees() -> void:
	var r := Lcg.new(71931)
	var size_scales := [0.76, 0.96, 1.15]
	for i in 62:
		var v: int
		if r.next() < AMBER_SHARE:
			v = AMBER_V0 + int(floor(r.next() * 3))
		else:
			v = int(floor(r.next() * AMBER_V0))
		var base: Vector2 = GameData.PINE_SIZE[v] if v < AMBER_V0 else GameData.AMBER_SIZE[v - AMBER_V0]
		var spacing: float = GameData.PINE_SPACING[v] if v < AMBER_V0 else 0.3
		var placed := false
		var t := {}
		for tries in 480:
			var x := roundf(80 + r.next() * (MAP_W - 160))
			var y := roundf(80 + r.next() * (MAP_H - 160))
			var tier := 0 if y < MAP_H * 0.33 else (1 if y < MAP_H * 0.68 else 2)
			var sc: float = size_scales[tier]
			var w := roundf(base.x * sc)
			var h := roundf(base.y * sc)
			var rx := maxf(12.0, w * spacing)
			var in_clearing := (absf(x - 1500) < 430 and absf(y - 1150) < 325) or Vector2(x, y).distance_to(SPAWN) < 500
			if in_clearing:
				continue
			var spaced := true
			for o in _trees:
				var d := Vector2(x, y).distance_to(Vector2(o.x, o.y))
				var need: float
				if v >= AMBER_V0 and o.v >= AMBER_V0:
					need = maxf(300.0, (w + o.w) * 0.375)
				else:
					need = maxf(120.0, rx + o.rx + 25)
				if d <= need:
					spaced = false
					break
			if spaced:
				t = {"x": x, "y": y, "v": v, "w": w, "h": h, "rx": rx, "i": i}
				placed = true
				break
		if placed:
			_trees.append(t)


func _make_tree(t: Dictionary) -> Node2D:
	# O nó fica no ponto de ordenação (pé do tronco); o desenho e a colisão são deslocados a partir dele.
	var v: int = t.v
	var w: float = t.w
	var h: float = t.h
	var sort_frac: float = 0.93 if v < AMBER_V0 else GameData.AMBER_CUT[v - AMBER_V0] + 0.02
	var top_left := Vector2(t.x - w / 2.0, t.y - h)
	var origin := Vector2(t.x, t.y - h * (1.0 - sort_frac))
	var node := StaticBody2D.new()
	node.position = origin
	var scale_f: float = w / (GameData.PINE_SIZE[v].x if v < AMBER_V0 else GameData.AMBER_SIZE[v - AMBER_V0].x)
	if v < AMBER_V0:
		var spr := AnimatedSprite2D.new()
		var frames := SpriteFrames.new()
		frames.set_animation_speed("default", TREE_FRAME_FPS * (0.96 + fmod(t.i * 0.61803398875, 1.0) * 0.08))
		var strip: Texture2D = load("res://assets/trees/pine%d.png" % v)
		var fw: float = GameData.PINE_SIZE[v].x
		var fh: float = GameData.PINE_SIZE[v].y
		for f in 8:
			var at := AtlasTexture.new()
			at.atlas = strip
			at.region = Rect2(f * fw, 0, fw, fh)
			frames.add_frame("default", at)
		spr.sprite_frames = frames
		spr.centered = false
		spr.scale = Vector2(scale_f, scale_f)
		spr.position = top_left - origin
		spr.frame = int(t.i) % 8
		spr.play("default")
		node.add_child(spr)
	else:
		var spr := Sprite2D.new()
		spr.texture = load("res://assets/trees/amber%d.png" % (v - AMBER_V0))
		spr.centered = false
		spr.scale = Vector2(scale_f, scale_f)
		spr.position = top_left - origin
		node.add_child(spr)
	var poly: Array = GameData.PINE_POLY[v] if v < AMBER_V0 else GameData.AMBER_POLY[v - AMBER_V0]
	var pts := PackedVector2Array()
	for p in poly:
		pts.append(top_left + Vector2(p.x * w, p.y * h) - origin)
	var col := CollisionPolygon2D.new()
	col.polygon = pts
	node.add_child(col)
	return node


# ---------- remendos de terra e plantinhas, desenhados em blocos de 512 px ----------
func _make_deco() -> void:
	var patches_tex: Texture2D = load("res://assets/deco/patches.webp")
	var flora_tex: Texture2D = load("res://assets/deco/flora.webp")
	var cover_tex: Texture2D = load("res://assets/deco/cover.webp")
	var chunks := {}
	var add_item := func(tex: Texture2D, pos: Vector2, src: Rect2) -> void:
		var key := Vector2i(int(pos.x) / CHUNK, int(pos.y) / CHUNK)
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append([tex, pos, src])
	var r := Lcg.new(727361)
	# remendos de terra: alguns na clareira, o resto espalhado
	for i in 26:
		var p := GameData.PATCHES[int(r.next() * 8) % 8] as Rect2
		var pos: Vector2
		if i < 6:
			pos = SPAWN + Vector2((r.next() - 0.5) * 760, (r.next() - 0.5) * 520)
		else:
			pos = Vector2(100 + r.next() * (MAP_W - 500), 100 + r.next() * (MAP_H - 250))
		add_item.call(patches_tex, pos - p.size / 2.0, p)
	# plantas (4 x 3 de 48 x 32) e touceiras (8 x 23 de 48 x 24), longe dos troncos
	var placed_main := 0
	var placed_cover := 0
	var guard := 0
	while (placed_main < 540 or placed_cover < 1020) and guard < 20000:
		guard += 1
		var cover := placed_cover < 1020 and (placed_main >= 540 or r.next() < 0.65)
		var x := 40 + r.next() * (MAP_W - 80)
		var y := 40 + r.next() * (MAP_H - 80)
		var near_trunk := false
		for t in _trees:
			if absf(t.x - x) < t.w * 0.3 and y > t.y - t.h * 0.22 and y < t.y + 10:
				near_trunk = true
				break
		if near_trunk:
			continue
		if cover:
			var n := 3 + int(r.next() * 5)  # touceira: um grupinho
			for k in n:
				var c := int(r.next() * 178)
				var src := Rect2((c % 8) * 48, (c / 8) * 24, 48, 24)
				add_item.call(cover_tex, Vector2(x + (r.next() - 0.5) * 70, y + (r.next() - 0.5) * 40), src)
			placed_cover += n
		else:
			var c := int(r.next() * 12)
			var src := Rect2((c % 4) * 48, (c / 4) * 32, 48, 32)
			add_item.call(flora_tex, Vector2(x, y), src)
			placed_main += 1
	for key in chunks:
		var items: Array = chunks[key]
		# remendos primeiro, depois plantas por altura
		items.sort_custom(func(a, b): return (a[0] == patches_tex and b[0] != patches_tex) or (a[0] == b[0] and a[1].y < b[1].y) or (a[0] != patches_tex and b[0] != patches_tex and a[1].y < b[1].y))
		var node := Node2D.new()
		node.z_index = -10
		node.draw.connect(func():
			for it in items:
				node.draw_texture_rect_region(it[0], Rect2(it[1], it[2].size), it[2]))
		add_child(node)


# ---------- bordas do mapa ----------
func _make_borders() -> void:
	var body := StaticBody2D.new()
	for rect in [Rect2(-100, -100, MAP_W + 200, 120), Rect2(-100, MAP_H - 20, MAP_W + 200, 120), Rect2(-100, -100, 120, MAP_H + 200), Rect2(MAP_W - 20, -100, 120, MAP_H + 200)]:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = rect.size
		cs.shape = sh
		cs.position = rect.position + rect.size / 2.0
		body.add_child(cs)
	add_child(body)
