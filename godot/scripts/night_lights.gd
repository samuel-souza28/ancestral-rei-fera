class_name NightLights
extends Node2D
# Luzes da noite por cima da atmosfera, como na v508 (depois de drawSkyAtmosphere):
#  - estrelas refletidas no rio (drawStarDots): pontinhos e brilhos que piscam devagar;
#  - luz das árvores de âmbar (drawAmberNight): halos das gemas, luz espalhada e emissão da copa.
const AMBER_PAD := 28.0
const SDOT_BIN := 256.0

var solar: Solar
var player: Node2D
var canopy: CanopyFade
var river: River
var visible_trees: Array = []
var giant: GiantTree
var water_low := false    # qualidade da água baixa: v510 não desenha estrelas nem estrela cadente
var water_anim := true    # água animada desligada: estrelas param de piscar e não passa estrela cadente
var ducks: Ducks
var view := Rect2()
var _dots := {}               # bin -> PackedFloat32Array (x, y, kind, base, w, ph, birth)
var _star_tex: Texture2D
var _amber := {}
var _tex := {}
var _light_tex: Texture2D
var _mat_cut: ShaderMaterial
var _mat_nocut: ShaderMaterial
var _pool: Array[Sprite2D] = []
var _used := 0
var _stars: Node2D
var _sky := 0.0
var providers: Array = []     # quem acende luzes por cima da noite (Lobo de Âmbar): night_lights_draw(nl, night, clock)
var _t0 := Time.get_ticks_msec()


var so_chao := false           # luzes largas pedidas agora valem só para o chão (pico da Torre)
var _pico := false


# liga a máscara do chão do pico: o fogo não clareia a paisagem lá embaixo
func pico(sim: bool, area: Rect2) -> void:
	_pico = sim
	for m in [_mat_cut, _mat_nocut]:
		m.set_shader_parameter("chao_on", sim)
		if sim:
			m.set_shader_parameter("chao_tex", load("res://assets/torre/chao_pico.png"))
			m.set_shader_parameter("chao_rect", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))


func _ready() -> void:
	var f := FileAccess.open("res://data/stardots.bin", FileAccess.READ)
	var raw := f.get_buffer(f.get_length()).to_float32_array()
	for i in range(0, raw.size(), 7):
		var key := Vector2i(int(floor(raw[i] / SDOT_BIN)), int(floor(raw[i + 1] / SDOT_BIN)))
		if not _dots.has(key):
			_dots[key] = PackedFloat32Array()
		_dots[key].append_array(raw.slice(i, i + 7))
	_star_tex = load("res://assets/night/starDot.png")
	var j: Dictionary = JSON.parse_string(FileAccess.open("res://data/night.json", FileAccess.READ).get_as_text())
	_amber = j.amber
	for v in ["8", "9", "10"]:
		for k in ["rim", "g0", "g1", "spill"]:
			_tex[k + v] = load("res://assets/night/amber_%s_%s.png" % [k, v])
	_light_tex = _radial(128, [[0.0, Color(1, 184 / 255.0, 84 / 255.0, 1)], [0.4, Color(1, 150 / 255.0, 52 / 255.0, 0.45)], [1.0, Color(1, 130 / 255.0, 40 / 255.0, 0)]])
	var sh: Shader = load("res://scripts/amber_night.gdshader")
	_mat_cut = ShaderMaterial.new()
	_mat_cut.shader = sh
	_mat_cut.set_shader_parameter("cut", 1.0)
	_mat_nocut = ShaderMaterial.new()
	_mat_nocut.shader = sh
	_stars = Node2D.new()
	_stars.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_stars.material = m
	_stars.draw.connect(_draw_stars)
	add_child(_stars)


static func _radial(size: int, stops: Array) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r := size / 2.0
	for y in size:
		for x in size:
			var d := clampf(Vector2(x + 0.5 - r, y + 0.5 - r).length() / r, 0.0, 1.0)
			var c: Color = stops[-1][1]
			for i in range(stops.size() - 1):
				if d <= stops[i + 1][0]:
					c = (stops[i][1] as Color).lerp(stops[i + 1][1], (d - stops[i][0]) / (stops[i + 1][0] - stops[i][0]))
					break
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _spr(tex: Texture2D, rect: Rect2, alpha: float, cut: bool, pe := -1.0) -> void:
	while _pool.size() <= _used:
		var s := Sprite2D.new()
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(s)
		_pool.append(s)
	var s := _pool[_used]
	_used += 1
	s.visible = true
	s.region_enabled = false
	s.texture = tex
	s.position = rect.position
	s.scale = rect.size / Vector2(tex.get_size())
	var e := _enc(pe)
	s.modulate = Color(e.x, e.y, 0.0 if (so_chao and rect.size.x > 72.0) else 1.0, clampf(alpha, 0.0, 1.0))
	s.material = _mat_cut if cut else _mat_nocut


# material das luzes, para quem desenha por conta própria (fogo do Jin); recorta: passa por trás do Jin
func material_luz(recorta: bool) -> ShaderMaterial:
	return _mat_cut if recorta else _mat_nocut


# luz extra: textura inteira (add_light) ou um recorte dela (add_region), na mesma mistura das luzes do âmbar
func add_light(tex: Texture2D, rect: Rect2, alpha: float, back := false) -> void:
	if alpha <= 0.01:
		return
	_spr(tex, rect, alpha, back)    # back: luz que nasce atrás do Jin não clareia o corpo dele (v510 FL_BACK)
	_pool[_used - 1].region_enabled = false


func add_region(tex: Texture2D, src: Rect2, rect: Rect2, alpha: float, back := false) -> void:
	if alpha <= 0.01:
		return
	_spr(tex, rect, alpha, back)
	var s := _pool[_used - 1]
	s.region_enabled = true
	s.region_rect = src
	s.scale = rect.size / src.size


# pé da árvore em dois canais de 8 bits (r alto, g baixo); r = 1 quer dizer "luz que nada tapa"
static func _enc(y: float) -> Vector2:
	if y < 0.0:
		return Vector2(1, 1)
	var d := clampf(y / 8192.0, 0.0, 0.995) * 255.0
	return Vector2(floorf(d) / 255.0, d - floorf(d))


# ---- profundidade: as árvores mais da frente tapam a luz do âmbar que está atrás delas ----
const DEPTH_K := 1.0            # resolução do mapa (um ponto por ponto do mundo)
var _depth_vp: SubViewport
var _depth_root: Node2D
var _depth_mat: ShaderMaterial
var _depth_giant: Node2D


func build_depth(tree_nodes: Array, giant_tree: GiantTree) -> void:
	_depth_vp = SubViewport.new()
	_depth_vp.name = "ProfundidadeAmbar"
	_depth_vp.transparent_bg = true
	_depth_vp.disable_3d = true
	_depth_vp.size = Vector2i(64, 64)
	_depth_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_depth_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_depth_vp)
	_depth_root = Node2D.new()
	_depth_root.y_sort_enabled = true
	_depth_vp.add_child(_depth_root)
	_depth_mat = ShaderMaterial.new()
	_depth_mat.shader = load("res://scripts/amber_depth.gdshader")
	for n in tree_nodes:
		_depth_root.add_child(_copia_silhueta(n))
	if giant_tree and giant_tree.get("_node"):
		_depth_giant = _copia_silhueta(giant_tree._node)
		_depth_root.add_child(_depth_giant)
	RenderingServer.global_shader_parameter_set("amber_depth_tex", _depth_vp.get_texture())


# cópia da árvore só com a silhueta (sem o brilho das gemas), no mesmo lugar e na mesma ordem
func _copia_silhueta(n: Node2D) -> Node2D:
	var d := Node2D.new()
	d.position = n.position
	var e := _enc(n.position.y)
	for c in n.get_children():
		if not (c is Sprite2D):
			continue
		var s: Sprite2D = c
		if s.material is ShaderMaterial and (s.material as ShaderMaterial).shader.resource_path.ends_with("amber_glow.gdshader"):
			continue
		var k := Sprite2D.new()
		k.texture = s.texture
		k.centered = s.centered
		k.offset = s.offset
		k.position = s.position
		k.scale = s.scale
		k.flip_h = s.flip_h
		k.region_enabled = s.region_enabled
		k.region_rect = s.region_rect
		k.material = _depth_mat
		k.self_modulate = Color(e.x, e.y, 0, 1)
		d.add_child(k)
	return d


func _update_depth(on: bool) -> void:
	if _depth_vp == null:
		return
	if not on:
		_depth_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		RenderingServer.global_shader_parameter_set("amber_depth_view", Vector4.ZERO)
		return
	var sz := Vector2i(maxi(16, int(ceil(view.size.x * DEPTH_K))), maxi(16, int(ceil(view.size.y * DEPTH_K))))
	if _depth_vp.size != sz:
		_depth_vp.size = sz
	var k := Vector2(sz) / view.size
	_depth_vp.canvas_transform = Transform2D(0.0, k, 0.0, -view.position * k)
	if _depth_giant and giant and giant.get("_node"):
		var gy: float = giant._node.position.y
		if _depth_giant.position.y != gy:
			_depth_giant.position.y = gy
			var e := _enc(gy)
			for c in _depth_giant.get_children():
				(c as Sprite2D).position = (giant._node.get_child(c.get_index()) as Sprite2D).position
				(c as Sprite2D).self_modulate = Color(e.x, e.y, 0, 1)
	_depth_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	RenderingServer.global_shader_parameter_set("amber_depth_view", Vector4(view.position.x, view.position.y, view.size.x, view.size.y))


func update(v: Rect2) -> void:
	view = v
	_used = 0
	var s: Dictionary = solar.state if solar else {}
	var night := clampf(float(s.get("nightness", 0.0)), 0.0, 1.0)
	# waterStarSky: até 25% de nuvens todas as estrelas; de 25% a 90% menos; 90% ou mais, ou chuva, nenhuma
	var c := clampf(solar.cloud / 100.0, 0.0, 1.0) if solar else 0.0
	var clear := 1.0 if c <= 0.25 else (0.0 if c >= 0.9 else 1.0 - (c - 0.25) / 0.65)
	_sky = 0.0 if (solar and solar.precip > 0.05) else clampf(float(s.get("starVisibility", 0.0)), 0.0, 1.0) * clear
	if not Solar.lighting or water_low:
		_sky = 0.0
	var clock := (Time.get_ticks_msec() - _t0) * 0.001
	_meteor(clock)
	_update_depth(night >= 0.03 and Solar.lighting)
	if night >= 0.03 and Solar.lighting:     # v510 drawAmberNight: nada com a Luz desligada
		_amber_night(night, clock)
	if night < 0.03 or not Solar.lighting:
		_set_jin_cut()
	for pv in providers:
		if is_instance_valid(pv):
			so_chao = _pico and not (pv is Torre)
			pv.night_lights_draw(self, night, clock)
			so_chao = false
	for i in range(_used, _pool.size()):
		_pool[i].visible = false
	_stars.queue_redraw()


func _amber_night(night: float, clock: float) -> void:
	var py: float = player.global_position.y if player else 1e9
	_set_jin_cut()
	for t in visible_trees:
		var v := int(t.v)
		if v < 8:
			continue
		var A: Dictionary = _amber[str(v)]
		var w: float = t.w
		var h: float = t.h
		var sc: float = w / (float(A.FW) - 2.0 * AMBER_PAD)
		var L := roundf(float(t.x) - w / 2.0)
		var T := roundf(float(t.y) - h)
		var ox := L - AMBER_PAD * sc
		var oy := T - AMBER_PAD * sc
		var pw := ceilf(float(A.FW) * sc)
		var ph := ceilf(float(A.FH) * sc)
		var nb: Array = A.nb
		var kx := maxf(sc, pw / float(A.FW))
		var ky := maxf(sc, ph / float(A.FH))
		var box := Rect2(ox + nb[0] * kx - 3, oy + nb[1] * ky - 3, (nb[2] - nb[0]) * kx + 6, (nb[3] - nb[1]) * ky + 6)
		if not box.intersects(view):
			continue
		var lp: float = t.get("lp", 0.0)
		var pulse := 0.5 + 0.5 * sin(clock * (1.25 + lp * 0.4) + lp * 6.283)
		var slow := 0.5 + 0.5 * sin(clock * 0.6 + lp * 4.0)
		var cut: bool = py > float(t.y)
		var pe: float = float(t.get("sy", t.y))
		# halos das gemas (amberPaintHalos)
		var i := 0
		for li in A.lights:
			var pi := 0.5 + 0.5 * sin(clock * 1.9 + i * 2.3 + lp * 6.283)
			var x := L + float(li[0]) * w
			var y := T + float(li[1]) * h
			var R := (64.0 + 64.0 * float(li[2])) * sc * (1.0 + 0.12 * pi)
			_spr(_light_tex, Rect2(x - R, y - R, R * 2, R * 2), night * float(li[2]) * (0.12 + 0.12 * pi), cut, pe)
			i += 1
		_crop("spill", v, A, ox, oy, ceilf(float(A.spillWH[0]) * sc), ceilf(float(A.spillWH[1]) * sc), night * (0.42 + 0.40 * pulse), cut, pe)
		# emissão (amberDrawEmission com night*1,3)
		var n2 := night * 1.3
		_crop("rim", v, A, ox, oy, pw, ph, n2 * (0.62 + 0.28 * pulse), cut, pe)
		if pulse < 0.999:
			_crop("g0", v, A, ox, oy, pw, ph, night * (1.0 - pulse), cut, pe)
		if pulse > 0.001:
			_crop("g1", v, A, ox, oy, pw, ph, night * pulse, cut, pe)


func _crop(k: String, v: int, A: Dictionary, ox: float, oy: float, pw: float, ph: float, alpha: float, cut: bool, pe := -1.0) -> void:
	var e: Dictionary = A[k]
	if float(e.w) <= 0.0:
		return
	var kx: float = pw / float(e.W)
	var ky: float = ph / float(e.H)
	_spr(_tex[k + str(v)], Rect2(ox + e.x * kx, oy + e.y * ky, e.w * kx, e.h * ky), alpha, cut, pe)


func _set_jin_cut() -> void:
	var spr: Sprite2D = player.get("_spr") if player else null
	if spr == null or spr.texture == null:
		RenderingServer.global_shader_parameter_set("jin_cut", Vector4.ZERO)
		return
	var tex := spr.texture
	var cols := spr.hframes
	var rows := spr.vframes
	var cw := float(tex.get_width()) / cols
	var ch := float(tex.get_height()) / rows
	var fx := spr.frame % cols
	var fy := spr.frame / cols
	var r := Rect2(spr.global_position + spr.offset * spr.scale, Vector2(cw, ch) * spr.scale)
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	var u0 := fx * cw / tw
	var u1 := (fx + 1) * cw / tw
	if spr.flip_h:
		var tmp := u0
		u0 = u1
		u1 = tmp
	RenderingServer.global_shader_parameter_set("jin_cut", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	RenderingServer.global_shader_parameter_set("jin_cut_uv", Vector4(u0, fy * ch / th, u1, (fy + 1) * ch / th))
	RenderingServer.global_shader_parameter_set("jin_cut_tex", tex)


# drawMeteor: estrela cadente refletida na água (folha de 52 quadros de 45 x 40, 24 qps), a cada 12 a 40 s
const MET_W := 45
const MET_H := 40
const MET_N := 52
const MET_FPS := 24.0
var _met = null
var _met_next := 0.0
var _met_spr: Sprite2D


func _met_ok(wx: float, wy: float) -> bool:
	return wx > view.position.x + 20 and wx < view.end.x - 20 and wy > view.position.y + 20 and wy < view.end.y - 20 \
		and river.zone_at(roundf(wx), roundf(wy)) <= 2 and Vector2(wx, wy).distance_to(player.global_position) > 70.0 and not _star_hidden(wx, wy)


func _meteor(clock: float) -> void:
	if _met_spr == null:
		_met_spr = Sprite2D.new()
		_met_spr.texture = load("res://assets/night/meteor.png")
		_met_spr.centered = false
		_met_spr.region_enabled = true
		_met_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_met_spr.material = m
		add_child(_met_spr)
	_met_spr.visible = false
	if _sky <= 0.02 or river == null or player == null:
		return
	if _met == null:
		if _sky < 0.55 or not water_anim:
			_met_next = maxf(_met_next, clock + 5.0)
			return
		if _met_next == 0.0:
			_met_next = clock + 8.0 + randf() * 12.0
		if clock < _met_next:
			return
		var dx := -0.717
		var dy := 0.697
		for k in 40:
			var L := 150.0 + randf() * 100.0 if k < 30 else 100.0 + randf() * 50.0
			var sx := view.position.x + 40.0 + randf() * (view.size.x - 80.0)
			var sy := view.position.y + 20.0 + randf() * (view.size.y - 40.0)
			var ex := sx + dx * L
			var ey := sy + dy * L
			if _met_ok(sx, sy) and _met_ok(ex, ey) and _met_ok((sx + ex) / 2, (sy + ey) / 2) and _met_ok(sx + dx * L * 0.25, sy + dy * L * 0.25) and _met_ok(sx + dx * L * 0.75, sy + dy * L * 0.75):
				_met = [sx, sy, ex, ey, clock]
				break
		_met_next = clock + 12.0 + randf() * 28.0
		if _met == null:
			return
	var f := int(floor((clock - float(_met[4])) * MET_FPS))
	if f < 0 or f >= MET_N:
		_met = null
		return
	var q := minf(1.0, f / 18.0)
	var e := 1.0 - (1.0 - q) * (1.0 - q)
	var tail := (f - 18.0) / (MET_N - 18.0) * 10.0 if f > 18 else 0.0
	var px: float = _met[0] + (_met[2] - _met[0]) * e - 0.717 * tail
	var py: float = _met[1] + (_met[3] - _met[1]) * e + 0.697 * tail
	if _star_hidden(px, py):
		return
	_met_spr.visible = true
	_met_spr.region_rect = Rect2(f * MET_W, 0, MET_W, MET_H)
	_met_spr.position = Vector2(roundf(px - view.position.x - 14) + view.position.x, roundf(py - view.position.y - 30) + view.position.y)
	_met_spr.modulate.a = minf(1.0, _sky * 1.2)


func _star_hidden(x: float, y: float) -> bool:
	if player and absf(x - player.global_position.x) < 30.0 and y > player.global_position.y - 100.0 and y < player.global_position.y + 14.0:
		return true
	if river and river.over_log(x, y):
		return true
	if ducks:
		for q in ducks.spots:
			if absf(q.x - x) < 28.0 and absf(q.y - y) < 22.0:
				return true
	if giant and giant.covers(x, y):
		return true
	if canopy:
		for t in visible_trees:
			var u: float = (x - (float(t.x) - float(t.w) / 2.0)) / float(t.w)
			var vv: float = (y - (float(t.y) - float(t.h))) / float(t.h)
			if u < 0.0 or u >= 1.0 or vv < 0.0 or vv >= 1.0:
				continue
			if canopy._alpha_on(int(t.v), u, vv):
				return true
	return false


func _draw_stars() -> void:
	if _sky <= 0.02:
		return
	var t := (Time.get_ticks_msec() - _t0) * 0.001 if water_anim else 0.0
	var bx0 := int(floor(view.position.x / SDOT_BIN))
	var bx1 := int(floor(view.end.x / SDOT_BIN))
	var by0 := int(floor(view.position.y / SDOT_BIN))
	var by1 := int(floor(view.end.y / SDOT_BIN))
	for by in range(by0, by1 + 1):
		for bx in range(bx0, bx1 + 1):
			var l: PackedFloat32Array = _dots.get(Vector2i(bx, by), PackedFloat32Array())
			for i in range(0, l.size(), 7):
				var birth := l[i + 6]
				if birth >= _sky:
					continue
				var x := l[i]
				var y := l[i + 1]
				if x < view.position.x - 7 or x > view.end.x + 7 or y < view.position.y - 7 or y > view.end.y + 7:
					continue
				var a := l[i + 3] * (0.55 + 0.45 * sin(t * l[i + 4] + l[i + 5])) * minf(1.0, (_sky - birth) / 0.12)
				if a < 0.05:
					continue
				if _star_hidden(x, y):
					continue
				var kind := int(l[i + 2])
				var c := Color(1, 1, 1, minf(1.0, a))
				if kind == 0:
					_stars.draw_rect(Rect2(roundf(x), roundf(y), 1, 1), Color(92 / 255.0, 128 / 255.0, 142 / 255.0, minf(1.0, a)))
				else:
					_stars.draw_texture_rect_region(_star_tex, Rect2(roundf(x) - 6, roundf(y) - 6, 13, 13), Rect2(kind * 13, 0, 13, 13), c)
