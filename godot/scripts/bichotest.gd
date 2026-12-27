# Só para testes: godot -- --bichotest=<pasta>. Passeia pelo Bosque e mede, de cada bicho à vista, se ele olha para onde vai (na tela).
# NOITE=1 mede os da noite; FOTO=1 tira fotos em vez de medir.
extends Node
var out := ""
var m: Node
var jin: Node2D
var _h := {}
var _soma := {}


func _ready() -> void:
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	_vai.call_deferred()


func _mede(lista: Array, nome: Callable) -> void:
	for e in lista:
		if not e.has("tela"):
			continue
		var id := str(nome.call(e), e.get("homeX", 0), e.get("phase", 0))
		var h: Array = _h.get(id, [])
		if h.is_empty() or h[-1][0] != e.tela_t:
			if not h.is_empty() and e.tela_t - h[-1][0] > 0.3:
				h = []
			h.append([e.tela_t, e.tela])
			while h.size() > 2 and h[-1][0] - h[1][0] > 0.22:
				h.pop_front()
			_h[id] = h
			var dt: float = h[-1][0] - h[0][0]
			if dt < 0.15:
				continue
			var v: Vector2 = (h[-1][1] - h[0][1]) / dt
			var n: String = nome.call(e)
			var s: Array = _soma.get(n, [0, 0, 0, {}])
			if v.length() > 9.0:
				var ang: float = e.ang if e.has("ang") else float(e.get("tela_dir", e.get("vdir", 0))) * PI / 4.0
				var d := absf(angle_difference(ang, atan2(v.x, -v.y)))
				s[0] += 1
				if d > deg_to_rad(110):
					s[1] += 1
				elif d > deg_to_rad(65):
					s[2] += 1
				s[3][id] = true
			_soma[n] = s


func _process(_dt: float) -> void:
	_mede(m.insects.list, func(e): return e.species)
	_mede(m.flyers.list, func(e): return "pato" if not e.has("species") else e.species)
	_mede(m.ducks.ducks, func(_e): return "pato")


func _vai() -> void:
	await get_tree().create_timer(1.5).timeout
	if OS.get_environment("NOITE") == "1":
		m.solar.set_process(true)
	var pts: Array = []
	for l in [m.insects.list, m.flyers.list, m.ducks.ducks]:
		for k in 5:
			var e: Dictionary = l[(k * 37 + 11) % l.size()]
			pts.append(Vector2(e.homeX, e.homeY if e.has("homeY") else m.ducks.center_y(e.homeX)))
	if OS.get_environment("FOTO") == "1":                    # quadros seguidos de perto, com as borboletas, libélulas e aves mais próximas
		m.get_node("YSort/Jin").modulate.a = 0.35
		var alvos: Array = []
		for t in ["butterfly", "dragonfly", "bee"]:
			var n := 0
			for e in m.insects.list:
				if e.species == t and n < 2 and e.homeX > 900 and e.homeY > 900 and (t != "butterfly" or e.has("flower")):
					alvos.append([t, e])
					n += 1
		for e in m.flyers.list:
			if e.species in ["blueBird", "goldBird", "heron"]:
				alvos.append([e.species, e])
		var k0 := 0
		for a in alvos:
			k0 += 1
			var e: Dictionary = a[1]
			jin.global_position = Vector2(e.homeX, e.homeY) + Vector2(150, 60)
			await get_tree().create_timer(1.2).timeout
			for k in 8:
				await get_tree().create_timer(0.16).timeout
				await RenderingServer.frame_post_draw
				var im := get_tree().root.get_texture().get_image()
				var f: Vector2 = Vector2(im.get_size()) / get_tree().root.get_visible_rect().size
				var q := 0
				for x in m.insects._pool + m.flyers._pool + m.critters.rabbits:
					var no: Node2D = x.node if x.has("node") else x.spr
					if not no.visible:
						continue
					var d: Node2D = x.asa if x.has("asa") and x.asa.visible else x.spr
					var c: Vector2 = d.get_global_transform_with_canvas() * (x.asa.get_meta("a")[2] as Vector2 if d == x.get("asa") else (d as Sprite2D).get_rect().get_center()) * f
					var r := Rect2i(Vector2i(c) - Vector2i(50, 50), Vector2i(100, 100))
					if Rect2i(Vector2i.ZERO, im.get_size()).encloses(r):
						im.get_region(r).save_png(out.path_join("%s_%02d_%02d_%d.png" % ["ins" if x.has("asa") and x.asa.visible else ("abelha" if x.has("asa") else ("ave" if x.has("legs") else "coelho")), k0, q, k]))
						q += 1
		get_tree().quit()
		return
	for p in pts:
		jin.global_position = p + Vector2(160, 90)
		await get_tree().create_timer(3.0).timeout
		jin.global_position = p + Vector2(20, 20)          # chega perto: eles fogem e voltam
		await get_tree().create_timer(4.6).timeout
	for n in _soma:
		var s: Array = _soma[n]
		print("BICHO %-10s bichos %3d amostras %6d de costas %5.1f%% de lado %5.1f%%" % [n, s[3].size(), s[0], 100.0 * s[1] / maxf(1, s[0]), 100.0 * s[2] / maxf(1, s[0])])
	print("FIM bicho")
	get_tree().quit()
