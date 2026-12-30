# Sombras do sol projetadas no chão, como o groundShadowPass da v508: cada árvore (máscara arredondada)
# e o Jin (silhueta do quadro atual) são inclinados na direção do sol, desenhados numa camada de meia
# resolução e multiplicados sobre o chão e o rio (por baixo das plantas, árvores e do Jin).
class_name ShadowPass
extends Node2D

const Q := 0.5                  # GSH_Q

var solar: Solar
var player: Node2D
var trees: Array = []           # world.trees
var _info := {}                 # v -> dados da máscara arredondada
var _tex := {}                  # v -> textura
var _vp: SubViewport
var _view_spr: Sprite2D
var _view_mat: ShaderMaterial
var _mask_mat: ShaderMaterial
var _pool: Array[Sprite2D] = []
var _jin: Sprite2D
var _contact: Sprite2D
var view := Rect2()
var river: River
var clock := 0.0                # relógio das copas (o mesmo do tree_sway)
var wind := 0.0                 # windSpeed / 30
var shade := 0.0                # GSH.shade: o quanto o Jin está na sombra (já vezes a opacidade)
var _mask := {}                 # v -> PackedByteArray (alfa da máscara arredondada)
var _items: Array = []
# outras sombras além das árvores comuns (angelim gigante e a placa): cada uma
# {key, tex, W, H, left, top, s, sv, gy, F (fatores de varredura) e sway (Callable ou null)}
var extras: Array = []
var by_tree := {}               # índice da árvore -> item desenhado neste quadro (t._gsh)          # árvores desenhadas neste quadro: [v, left, top, s, sv, gy, rows]
var _alpha := 0.0
# bichos, Júpiter, colmeias, frutíferas (GSH.recLast da v508): quem projeta sombra se registra em providers
# e, a cada quadro, chama add_sprite / add_round / add_owner em gsh_cast(self)
var providers: Array = []
var _casts: Array = []          # [{tex, reg, flip, L, T, w, h, gy, a, F, owner, round}]
var _owners := {}               # id do dono -> {sx, n, gy, nodes, owner}
var _tinted := {}               # nós escurecidos no quadro anterior
var _imgs := {}                 # rid da textura -> Image (para medir a cobertura)
var _rounds := {}               # máscaras arredondadas prontas
var _rounds_made := 0           # GSH_ROUND_MADE: no máximo 2 novas por quadro (como na v508)
var _occ: Node2D                # gshOccAt / gshOcclusion (multiply no chão)
var _occ_list: Array = []       # [x, y, rx, alpha]
var _occ_tex := {}
var enabled := true          # Luz da engrenagem (lightingEnabled)
var jin_lift := 1.0             # lift01 do Jin: no pulo a sombra se afasta e clareia
const GSH_COL := Color(8 / 255.0, 14 / 255.0, 13 / 255.0)
const SWEEP := [1.0, 0.62, 0.38, 0.24, 0.15, 0.09]
var _dx := 0.0
var _dy := 0.3
var _k := 0.55


func _ready() -> void:
	var f := FileAccess.open("res://data/shadow_trees.json", FileAccess.READ)
	var j: Dictionary = JSON.parse_string(f.get_as_text())
	for t in j.trees:
		_info[int(t.v)] = t
		_tex[int(t.v)] = load("res://assets/shadow/tree_%d.png" % int(t.v))
		var mf := FileAccess.open("res://data/shadow_masks/mask_%d.bin" % int(t.v), FileAccess.READ)
		if mf:
			_mask[int(t.v)] = mf.get_buffer(mf.get_length()).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).slice(4)
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.world_2d = World2D.new()
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(_vp)
	_mask_mat = ShaderMaterial.new()
	_mask_mat.shader = load("res://scripts/shadow_mask.gdshader")
	_view_mat = ShaderMaterial.new()
	_view_mat.shader = load("res://scripts/multiply.gdshader")
	_view_spr = Sprite2D.new()
	_view_spr.centered = false
	_view_spr.texture = _vp.get_texture()
	_view_spr.material = _view_mat
	_view_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_view_spr.z_index = -14
	add_child(_view_spr)
	_occ = Node2D.new()
	_occ.name = "Oclusao"
	_occ.z_index = -14
	var om := ShaderMaterial.new()
	om.shader = load("res://scripts/occ_mul.gdshader")
	_occ.material = om
	_occ.draw.connect(_draw_occ)
	add_child(_occ)
	_jin = Sprite2D.new()
	_jin.centered = false
	_jin.region_enabled = true
	_jin.material = _mask_mat
	_vp.add_child(_jin)
	# drawContactShadow: elipse escura sob os pés (gradiente 8,14,16: .92 -> .48 -> 0)
	_contact = Sprite2D.new()
	_contact.z_index = -13
	_contact.texture = _contact_texture(46)
	add_child(_contact)
	# as imagens dos bichos e plantas que fazem sombra são lidas já no carregamento (ler uma folha de
	# coelhos na hora custava ~4 ms e dava um engasgo na primeira vez que o bicho aparecia)
	for path in PRELOAD_IMAGES:
		if ResourceLoader.exists(path):
			_image_of(load(path))
	# as manchas de oclusão (gshOccAt) de raio 3 a 40 são montadas numa thread de trabalho
	_occ_task = WorkerThreadPool.add_task(_occ_build_all.bind(_occ_imgs), false, "oclusao")


# sombra de contato que segue o contorno de baixo de uma peça (tools/contato.py): entra no chão, atrás dela
const FOLGA := 40.0
static var _mat_contato: ShaderMaterial
static func pe_de(arq: String, spr: Sprite2D, pai: Node = null) -> void:
	if not ResourceLoader.exists(arq):
		return
	if _mat_contato == null:
		_mat_contato = ShaderMaterial.new()
		_mat_contato.shader = load("res://scripts/reino_sombra.gdshader")
		_mat_contato.set_shader_parameter("forca", 0.80)
	var s := Sprite2D.new()
	s.name = "Contato"
	s.texture = load(arq)
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.material = _mat_contato
	s.z_index = -13
	var canto := spr.offset - Vector2(FOLGA, FOLGA)
	if pai == spr:
		s.position = canto
		s.scale = Vector2(2, 2)
	else:
		s.position = spr.position + canto * spr.scale
		s.scale = spr.scale * 2.0
	(pai if pai else spr.get_parent()).add_child(s)


static func _contact_texture(r: int) -> Texture2D:
	var w := r * 2 + 2
	var h := int(ceil(w * 0.24)) + 2
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var dx := (x + 0.5 - w / 2.0) / r
			var dy := (y + 0.5 - h / 2.0) / (r * float(h) / w)
			var d := sqrt(dx * dx + dy * dy)
			var a := 0.0
			if d < 0.55:
				a = lerpf(0.92, 0.48, d / 0.55)
			elif d < 1.0:
				a = lerpf(0.48, 0.0, (d - 0.55) / 0.45)
			img.set_pixel(x, y, Color(8 / 255.0, 14 / 255.0, 16 / 255.0, a))
	return ImageTexture.create_from_image(img)


func _sprite(i: int) -> Sprite2D:
	while _pool.size() <= i:
		var s := Sprite2D.new()
		s.centered = false
		s.material = _mask_mat
		s.region_enabled = true
		_vp.add_child(s)
		_pool.append(s)
	return _pool[i]


var mais: Array = []            # frutíferas: sombra igual à das outras árvores
static var prof := false
const PRELOAD_IMAGES := ["res://assets/fauna/rab_dark.png", "res://assets/fauna/rab_brown.png", "res://assets/fauna/bush.png",
	"res://assets/jup/jupiter.png", "res://assets/nests/hiveBox.png", "res://assets/nests/hiveSkep.png", "res://assets/nests/hiveStump.png",
	"res://assets/small/grilo.png", "res://assets/small/squirrel.png", "res://assets/fruit/flora.png"]
var _occ_task := -1
var _occ_imgs := {}
var _prov_times := []
func update(v: Rect2, dt: float = 0.016) -> void:
	view = v
	dt = minf(0.1, dt)
	# GSH_Q = metade dos pixels de desenho de verdade (não das unidades lógicas da tela)
	var mvp := get_viewport()
	var main_size: Vector2 = Vector2(mvp.size) if mvp is SubViewport else Vector2(DisplayServer.window_get_size())
	var size := Vector2i(maxi(1, int(ceil(main_size.x * Q))), maxi(1, int(ceil(main_size.y * Q))))
	if _vp.size != size:
		_vp.size = size
	_vp.canvas_transform = Transform2D(0.0, Vector2(size) / view.size, 0.0, Vector2.ZERO) * Transform2D(0.0, -view.position)
	_view_spr.position = view.position
	_view_spr.scale = view.size / Vector2(size)
	var s: Dictionary = solar.state if solar else {}
	var day: bool = s.get("daylight", 1.0) > 0.02 and enabled
	_view_spr.visible = day
	_contact.visible = player != null and enabled
	if player:
		_contact.position = player.global_position + Vector2(0, 2)
		_contact.modulate.a = 0.40 * jin_lift
	if not day:
		_items.clear()
		by_tree.clear()
		_casts.clear()
		_owners.clear()
		_untint_all()
		var tinha := not _occ_list.is_empty()      # à noite não há sol, mas a raiz continua pesando no chão
		_occ_list.clear()
		if enabled:
			_occ_arvores(0.62)
		if tinha or not _occ_list.is_empty():
			_occ.queue_redraw()
		shade += (0.0 - shade) * minf(1.0, dt * 6.0)
		for sp in _pool:
			sp.visible = false
		_jin.visible = false
		return
	var dx: float = s.shadowX
	var dy: float = s.shadowY
	var n := Vector2(dx, dy).length()
	if n == 0.0:
		n = 1.0
	dx /= n
	dy /= n
	if dy < 0.3:
		dy = 0.3
	var k := clampf(0.55 * s.get("shadowScale", 1.0), 0.22, 1.25)
	var _pt := Time.get_ticks_usec()
	var _pp := []
	_view_mat.set_shader_parameter("amount", minf(0.6, s.shadowOpacity * 0.72))
	# árvores perto da tela (gshTrees)
	var used := 0
	_items.clear()
	by_tree.clear()
	_alpha = minf(0.6, s.shadowOpacity * 0.72)
	_dx = dx
	_dy = dy
	_k = k
	for t in trees + mais:
		if t.y < view.position.y - 60 or t.y - t.h > view.end.y + 40:
			continue
		if t.x + t.w * 1.4 < view.position.x or t.x - t.w * 1.4 > view.end.x:
			continue
		var inf: Dictionary = _info.get(int(t.v), {})
		if inf.is_empty():
			continue
		var sc: float = t.w / float(inf.W0)
		var sv: float = t.h / float(inf.H0)
		var left: float = t.x - t.w / 2.0 - inf.P * sc
		var top: float = t.y - t.h - inf.P * sv
		var gy: float = float(t.get("sy", t.y)) + 6.0      # a sombra nasce no pé do tronco
		var rows := clampi(int(ceil((gy - top) / sv)), 0, int(inf.H))
		if rows <= 0:
			continue
		var h0 := gy - top
		var sp := _sprite(used)
		used += 1
		sp.visible = true
		sp.flip_h = false
		sp.modulate.a = 1.0
		sp.texture = _tex[int(t.v)]
		sp.region_rect = Rect2(0, 0, inf.W, rows)
		# gshDraw (redonda): a sombra inteira anda junto com o balanço da copa a 35% da altura
		var off := _sway_off(t, inf, rows * 0.35 * sv)
		sp.transform = Transform2D(Vector2(sc, 0), Vector2(-dx * k * sv, -dy * k * sv), Vector2(left + dx * k * h0 + off, gy + dy * k * h0))
		_items.append([int(t.v), left, top, sc, sv, gy, rows])
		by_tree[int(t.get("i", -1))] = _items[-1]
	for c in extras:
		if c.gy < view.position.y - 1600 or c.top > view.end.y + 1500 or c.left > view.end.x + 1600 or c.left + c.W * c.s < view.position.x - 1600:
			continue
		var rows_c := clampi(int(ceil((c.gy - c.top) / c.sv)), 0, int(c.H))
		if rows_c <= 0:
			continue
		var h0c: float = c.gy - c.top
		var off_c: float = c.sway.call(rows_c * 0.35 * c.sv) if c.sway != null else 0.0
		for f in c.F:
			var kf: float = k * f
			var spc := _sprite(used)
			used += 1
			spc.visible = true
			spc.flip_h = false
			spc.modulate.a = 1.0
			spc.texture = c.tex
			spc.region_rect = Rect2(0, 0, c.W, rows_c)
			spc.transform = Transform2D(Vector2(c.s, 0), Vector2(-dx * kf * c.sv, -dy * kf * c.sv), Vector2(c.left + dx * kf * h0c + off_c, c.gy + dy * kf * h0c))
		_items.append([c.key, c.left, c.top, c.s, c.sv, c.gy, rows_c, c.F])
	if prof: _pp.append(Time.get_ticks_usec() - _pt)
	used = _draw_casters(used, dx, dy, k)
	if prof: _pp.append(Time.get_ticks_usec() - _pt)
	for i in range(used, _pool.size()):
		_pool[i].visible = false
	# Jin: silhueta do quadro atual (máscara em meia resolução na v508 = metade da célula aqui)
	var spr: Sprite2D = player.get("_spr") if player else null
	if spr and spr.texture:
		var cols := spr.hframes
		var cell_w := spr.texture.get_width() / cols
		var cell_h := spr.texture.get_height() / spr.vframes
		var fx := spr.frame % cols
		var fy := spr.frame / cols
		var sc2: float = spr.scale.x                 # 0,5: 1 texel da célula = 0,5 px do mundo
		var jz: float = player.get("jump_z") if player.get("jump_z") != null else 0.0
		jin_lift = 1.0 - minf(0.6, jz / 320.0)
		_jin.modulate.a = jin_lift
		var top2: float = player.global_position.y + spr.offset.y * sc2 - jz
		var gy2: float = player.global_position.y + 2.0
		var h02 := gy2 - top2
		var rows2 := clampi(int(ceil(h02 / sc2)), 0, cell_h)
		_jin.visible = true
		_jin.texture = spr.texture
		_jin.region_rect = Rect2(fx * cell_w, fy * cell_h, cell_w, rows2)
		var left2: float = player.global_position.x - cell_w * sc2 / 2.0
		_jin.transform = Transform2D(Vector2(sc2, 0), Vector2(-dx * k * sc2, -dy * k * sc2), Vector2(left2 + dx * k * h02, gy2 + dy * k * h02))
	else:
		_jin.visible = false
	# Jin na sombra: média da cobertura em 3 pontos dos pés, vezes a opacidade, seguida a 7/s
	var cov := 0.0
	if player:
		var fx: float = player.global_position.x
		var fy: float = player.global_position.y
		for pt in [Vector2(fx, fy - 2), Vector2(fx - 7, fy - 1), Vector2(fx + 7, fy - 1)]:
			cov += cover_at(pt.x, pt.y)
		cov /= 3.0
	var target := cov * _alpha * 0.95
	shade += (target - shade) * minf(1.0, dt * 7.0)
	if prof: _pp.append(Time.get_ticks_usec() - _pt)
	_apply_tints()
	if prof: _pp.append(Time.get_ticks_usec() - _pt)
	_build_occ()
	if prof:
		_pp.append(Time.get_ticks_usec() - _pt)
		if _pp[-1] > 4000:
			print("GSHPROF ", _pp, _prov_times, " casts=", _casts.size(), " owners=", _owners.size())


# gshCoverOne / gshCoverAt: quanto da sombra das árvores (0..1) cobre um ponto do chão
func cover_at(x: float, y: float, skip = null) -> float:
	var best := 0.0
	var ex := _dx * _k
	var ey := _dy * _k
	for it in _items:
		# recusa rápida: o ponto fica fora da faixa do chão que a sombra pode cobrir
		var gy: float = it[5]
		if y < gy:
			continue
		var fm := 1.0
		if it.size() > 7:
			for f in it[7]:
				fm = maxf(fm, f)
		var h0: float = (gy - float(it[2])) * fm
		if y > gy + ey * h0 + 1.0:
			continue
		var sx0: float = it[1]
		var shx: float = ex * h0
		if x < sx0 + minf(0.0, shx) - 1.0 or x > sx0 + float(it[3]) * float(_info[it[0]].W) + maxf(0.0, shx) + 1.0:
			continue
		var v := cover_one(it, x, y)
		if v > best:
			best = v
			if best >= 1.0:
				return best
	for c in _casts:
		if skip != null and c.owner == skip:
			continue
		var cgy: float = c.gy
		if y < cgy or int(c.get("rows", 0)) <= 0 or c.get("nocover", false):
			continue
		var cfm := 1.0
		for f in c.F:
			cfm = maxf(cfm, f)
		var ch0: float = (cgy - float(c.T)) * cfm
		if y > cgy + ey * ch0 + 1.0:
			continue
		var cshx: float = ex * ch0
		if x < float(c.L) + minf(0.0, cshx) - 1.0 or x > float(c.L) + float(c.w) + maxf(0.0, cshx) + 1.0:
			continue
		var v := _cover_cast(c, x, y)
		if v > best:
			best = v
			if best >= 1.0:
				return best
	return best


func cover_one(it: Array, x: float, y: float) -> float:
	var a: PackedByteArray = _mask.get(it[0], PackedByteArray())
	if a.is_empty():
		return 0.0
	var mw := int(_info[it[0]].W)
	var F: Array = it[7] if it.size() > 7 else [1.0]
	var best := 0.0
	for f in F:
		var kk: float = _k * f
		var z: float = (y - it[5]) / (_dy * kk)
		if z < 0.0:
			continue
		var my := int(floor((it[5] - it[2] - z) / it[4]))
		var mx := int(floor((x - it[1] - _dx * kk * z) / it[3]))
		if mx < 0 or mx >= mw or my < 0 or my >= int(it[6]):
			continue
		best = maxf(best, a[my * mw + mx] / 255.0)
		if best >= 1.0:
			break
	return best


# registra uma sombra extra (a máscara vem do alfa da própria textura)
func add_extra(c: Dictionary) -> void:
	var img: Image = c.tex.get_image()
	var m := PackedByteArray()
	m.resize(img.get_width() * img.get_height())
	for yy in img.get_height():
		for xx in img.get_width():
			m[yy * img.get_width() + xx] = img.get_pixel(xx, yy).a8
	_mask[c.key] = m
	_info[c.key] = {"W": img.get_width()}
	extras.append(c)


func add_vp_node(n: Node) -> void:
	_vp.add_child(n)


func sun_dir() -> Vector3:
	return Vector3(_dx, _dy, _k)


# gshTreeSway: deslocamento da copa na altura sy (px da tela a partir do topo da arte)
func _sway_off(t: Dictionary, inf: Dictionary, sy: float) -> float:
	var sc: float = t.w / float(inf.artW)
	var ph0: float = t.get("lwp", 0.0)
	var tt := clock * (1.05 + 0.5 * wind) + ph0 * 6.283
	var ph := ph0 * 9.0
	var ay := sy / sc
	var amp := (1.5 + 1.5 * wind) * sc
	return amp * (sin(tt + ay * 0.034 + ph) * 0.68 + sin(tt * 1.83 + ay * 0.097 + ph * 2.1) * 0.32)


# ================= bichos, Júpiter, colmeias e frutíferas =================

# o que o Sprite2D desenha: textura, recorte, espelhado e o retângulo no mundo
static func sprite_draw(spr: Sprite2D) -> Dictionary:
	var tex := spr.texture
	if tex == null:
		return {}
	var reg: Rect2
	if spr.region_enabled:
		reg = spr.region_rect
	else:
		var cw := tex.get_width() / float(spr.hframes)
		var ch := tex.get_height() / float(spr.vframes)
		reg = Rect2((spr.frame % spr.hframes) * cw, (spr.frame / spr.hframes) * ch, cw, ch)
	var r := Rect2(spr.offset - (reg.size / 2.0 if spr.centered else Vector2.ZERO), reg.size)
	var xf := spr.global_transform
	var p0 := xf * r.position
	var p1 := xf * r.end
	return {"tex": tex, "reg": reg, "flip": spr.flip_h != (xf.x.x < 0.0),
		"L": minf(p0.x, p1.x), "T": minf(p0.y, p1.y), "w": absf(p1.x - p0.x), "h": absf(p1.y - p0.y)}


# gshRecord + gshMerge: um desenho com alfa acima de .35 e área de 300 px ou mais vira sombra inclinada
func add_sprite(owner: Object, spr: Sprite2D, gy: float, a: float = 1.0, sweep := false, nocover := false) -> void:
	if not spr.is_visible_in_tree() or a <= 0.35:
		return
	var d := sprite_draw(spr)
	if d.is_empty() or d.w < 3.0 or d.h < 3.0 or d.w * d.h < 300.0:
		return
	d.gy = gy
	d.a = a
	d.F = SWEEP if sweep else [1.0]
	d.owner = owner
	d.round = null
	d.nocover = nocover   # monstros: a sombra aparece, mas não escurece outros bichos (sem ler a folha no CPU)
	_casts.append(d)


# gshRoundMask + gshPushRound: sombra arredondada (arbustos e colmeias com até 2 desenhos, frutíferas com até 4)
func add_round(owner: Object, tex: Texture2D, reg: Rect2, flip: bool, L: float, T: float, w: float, h: float, gy: float, a: float = 1.0) -> void:
	if a <= 0.35 or w < 3.0 or h < 3.0 or w * h < 300.0:
		return
	var e := round_mask(tex, reg, flip)
	if e.is_empty():
		return
	var s: float = w / float(e.W0)
	var sv: float = h / float(e.H0)
	_casts.append({"tex": e.tex, "reg": Rect2(0, 0, e.W, e.H), "flip": false, "L": L - e.P * s, "T": T - e.P * sv,
		"w": e.W * s, "h": e.H * sv, "gy": gy, "a": a, "F": [1.0], "owner": owner, "round": e})


func add_round_sprite(owner: Object, spr: Sprite2D, gy: float, a: float = 1.0) -> void:
	if not spr.is_visible_in_tree():
		return
	var d := sprite_draw(spr)
	if d.is_empty():
		return
	add_round(owner, d.tex, d.reg, d.flip, d.L, d.T, d.w, d.h, gy, a)


# gshRecEnd: o bicho dentro da sombra de uma árvore escurece como o chão (centro = média dos desenhos)
func add_owner(owner: Object, cx: float, gy: float, nodes: Array) -> void:
	_owners[owner.get_instance_id()] = {"owner": owner, "cx": cx, "gy": gy, "nodes": nodes}


func _image_of(tex: Texture2D) -> Image:
	var id := tex.get_rid().get_id()
	if _imgs.has(id):
		return _imgs[id]
	var img := tex.get_image()
	if img and img.is_compressed():
		img.decompress()
	if img and img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	_imgs[id] = img
	return img


# máscara arredondada (gshRoundMask): o desfoque roda numa thread de trabalho para não travar o quadro;
# enquanto não fica pronta, o dono usa a máscara comum (como na v508 quando passa de 2 por quadro)
var _round_jobs := {}            # key -> [task id, dados]
func round_mask(tex: Texture2D, reg: Rect2, flip: bool) -> Dictionary:
	var key := "%d:%d:%d:%d:%d:%d" % [tex.get_rid().get_id(), int(reg.position.x), int(reg.position.y), int(reg.size.x), int(reg.size.y), int(flip)]
	if _rounds.has(key):
		return _rounds[key]
	if _round_jobs.has(key):
		var job: Array = _round_jobs[key]
		if not WorkerThreadPool.is_task_completed(job[0]):
			return {}
		WorkerThreadPool.wait_for_task_completion(job[0])
		_round_jobs.erase(key)
		var d: Dictionary = job[1]
		var e := {}
		if d.has("img"):
			e = {"tex": ImageTexture.create_from_image(d.img), "a": d.a, "W": d.W, "H": d.H, "P": d.P, "W0": d.W0, "H0": d.H0}
		_rounds[key] = e
		return e
	if _rounds_made >= 2:
		return {}
	_rounds_made += 1
	var src := _image_of(tex)
	if src == null:
		_rounds[key] = {}
		return {}
	var W0 := maxi(1, int(ceil(reg.size.x * 0.25)))
	var H0 := maxi(1, int(ceil(reg.size.y * 0.25)))
	var data := {"src": src, "reg": Rect2i(reg), "flip": flip, "W0": W0, "H0": H0}
	var id := WorkerThreadPool.add_task(_round_work.bind(data), false, "mascara redonda")
	_round_jobs[key] = [id, data]
	return {}


static func _round_work(d: Dictionary) -> void:
	var W0: int = d.W0
	var H0: int = d.H0
	var sub: Image = (d.src as Image).get_region(d.reg)
	if d.flip:
		sub.flip_x()
	sub.resize(W0, H0, Image.INTERPOLATE_BILINEAR)
	var R := maxi(2, int(round(W0 * 0.075)))
	var P := R * 2
	var W := W0 + 2 * P
	var H := H0 + 2 * P
	var m := PackedFloat32Array()
	m.resize(W * H)
	var raw := sub.get_data()
	var fmt := sub.get_format()
	var bpp := 4 if fmt == Image.FORMAT_RGBA8 else 0
	for y in H0:
		for x in W0:
			var a8: int = raw[(y * W0 + x) * 4 + 3] if bpp == 4 else sub.get_pixel(x, y).a8
			if a8 > 40:
				m[(y + P) * W + x + P] = 1.0
	var t := PackedFloat32Array()
	t.resize(W * H)
	var inv := 1.0 / (2 * R + 1)
	for _p in 3:
		for y in H:
			var o := y * W
			var acc := 0.0
			for x in range(0, R + 1):
				if x < W:
					acc += m[o + x]
			for x in W:
				t[o + x] = acc * inv
				var xo := x - R
				var xi := x + R + 1
				if xo >= 0:
					acc -= m[o + xo]
				if xi < W:
					acc += m[o + xi]
		for x in W:
			var acc := 0.0
			for y in range(0, R + 1):
				if y < H:
					acc += t[y * W + x]
			for y in H:
				m[y * W + x] = acc * inv
				var yo := y - R
				var yi := y + R + 1
				if yo >= 0:
					acc -= t[yo * W + x]
				if yi < H:
					acc += t[yi * W + x]
	var a := PackedByteArray()
	a.resize(W * H)
	var px := PackedByteArray()
	px.resize(W * H * 4)
	for i in W * H:
		if m[i] >= 0.46:
			a[i] = 255
			px[i * 4] = 24
			px[i * 4 + 1] = 38
			px[i * 4 + 2] = 40
			px[i * 4 + 3] = 255
	d.img = Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, px)
	d.a = a
	d.W = W
	d.H = H
	d.P = P


func _draw_casters(used: int, dx: float, dy: float, k: float) -> int:
	_casts.clear()
	_owners.clear()
	_rounds_made = 0
	var _pv := []
	for p in providers:
		if is_instance_valid(p):
			var _t0 := Time.get_ticks_usec()
			p.gsh_cast(self)
			if prof: _pv.append("%s:%d" % [p.name, Time.get_ticks_usec() - _t0])
	if prof: _prov_times = _pv
	for c in _casts:
		if c.T > view.end.y + 300 or c.gy < view.position.y - 300 or c.L > view.end.x + 400 or c.L + c.w < view.position.x - 400:
			c.rows = 0
			continue
		var reg: Rect2 = c.reg
		var s: float = c.w / reg.size.x
		var sv: float = c.h / reg.size.y
		var rows := clampi(int(ceil((c.gy - c.T) / sv)), 0, int(reg.size.y))
		c.rows = rows
		c.s = s
		c.sv = sv
		if rows <= 0:
			continue
		var h0: float = c.gy - c.T
		for f in c.F:
			var kf: float = k * f
			var sp := _sprite(used)
			used += 1
			sp.visible = true
			sp.texture = c.tex
			sp.flip_h = c.flip
			sp.modulate.a = c.a
			# espelhado: o Sprite2D vira a região inteira; corta-se pelas linhas de cima do mesmo jeito
			sp.region_rect = Rect2(reg.position.x, reg.position.y, reg.size.x, rows)
			sp.transform = Transform2D(Vector2(s, 0), Vector2(-dx * kf * sv, -dy * kf * sv), Vector2(c.L + dx * kf * h0, c.gy + dy * kf * h0))
	return used


# gshCoverOne para os bichos: alfa da máscara no ponto (alfa > 40 cheio, abaixo vezes 4)
func _cover_cast(c: Dictionary, x: float, y: float) -> float:
	if int(c.get("rows", 0)) <= 0:
		return 0.0
	var best := 0.0
	var reg: Rect2 = c.reg
	var img: Image = null
	if c.round == null:
		img = _image_of(c.tex)
		if img == null:
			return 0.0
	for f in c.F:
		var kf: float = _k * f
		var z: float = (y - c.gy) / (_dy * kf)
		if z < 0.0:
			continue
		var my := int(floor((c.gy - c.T - z) / c.sv))
		var mx := int(floor((x - c.L - _dx * kf * z) / c.s))
		if mx < 0 or mx >= int(reg.size.x) or my < 0 or my >= int(c.rows):
			continue
		var v := 0.0
		if c.round != null:
			v = c.round.a[my * int(c.round.W) + mx] / 255.0
		else:
			var sx := int(reg.size.x) - 1 - mx if c.flip else mx
			var al := img.get_pixel(int(reg.position.x) + sx, int(reg.position.y) + my).a8
			v = 1.0 if al > 40 else al * 4.0 / 255.0
		if v > best:
			best = v
			if best >= 1.0:
				break
	return best * c.a


func _apply_tints() -> void:
	var now := {}
	for id in _owners:
		var o: Dictionary = _owners[id]
		var a := cover_at(o.cx, o.gy - 2.0, o.owner) * _alpha * 0.95
		if a < 0.02:
			a = 0.0
		for n in o.nodes:
			if not is_instance_valid(n):
				continue
			set_tint(n, a)
			if a > 0.0:
				now[n.get_instance_id()] = n
	for id in _tinted:
		if not now.has(id) and is_instance_valid(_tinted[id]):
			set_tint(_tinted[id], 0.0)
	_tinted = now


func _untint_all() -> void:
	for id in _tinted:
		if is_instance_valid(_tinted[id]):
			set_tint(_tinted[id], 0.0)
	_tinted.clear()


static var _shade_shader: Shader


# escurecimento pela cor GSH_COL: nos sprites comuns vai em 1 - self_modulate.b (creature_shade.gdshader);
# nos que já têm shader próprio (arbusto, folhagem da frutífera) vai em self_modulate.b
static func set_tint(n: CanvasItem, a: float) -> void:
	if n.material == null:
		if a <= 0.0:
			return
		if _shade_shader == null:
			_shade_shader = load("res://scripts/creature_shade.gdshader")
		var m := ShaderMaterial.new()
		m.shader = _shade_shader
		n.material = m
		n.set_meta("gsh_plain", true)
	var c := n.self_modulate
	if n.has_meta("gsh_plain"):
		c.b = 1.0 - a
	else:
		c.b = a
	n.self_modulate = c


func _occ_arvores(forca: float) -> void:
	for t in trees:
		if t.x < view.position.x - t.w or t.x > view.end.x + t.w or t.y < view.position.y - 20 or t.y > view.end.y + t.h:
			continue
		_occ_list.append([t.x, float(t.get("sy", t.y)) + 8.0, minf(40.0, t.w * 0.24), forca])


# gshOccAt nas bases das árvores e gshOcclusion em tudo o que projeta sombra (menos árvores e a placa)
func _build_occ() -> void:
	_occ_list.clear()
	_occ_arvores(0.9)
	for c in extras:
		if c.key == "sign" or not _items_has(c.key):
			continue
		var W: float = c.W * c.s
		_occ_list.append([c.left + W / 2.0, c.gy, minf(W * 0.3, 26.0), 0.9])
	for c in _casts:
		if int(c.get("rows", 0)) <= 0:
			continue
		_occ_list.append([c.L + c.w / 2.0, c.gy, minf(c.w * 0.3, 26.0), 0.9 * c.a])
	if player and _jin.visible:
		var W2: float = _jin.region_rect.size.x * _jin.transform.x.x
		_occ_list.append([player.global_position.x, player.global_position.y + 2.0, minf(W2 * 0.3, 26.0), 0.9 * jin_lift])
	_occ.queue_redraw()


func _items_has(key) -> bool:
	for it in _items:
		if it[0] is String and it[0] == key:
			return true
	return false


func _occ_texture(key: int) -> Texture2D:
	if _occ_tex.has(key):
		return _occ_tex[key]
	var img: Image = null
	if _occ_task >= 0 and WorkerThreadPool.is_task_completed(_occ_task):
		WorkerThreadPool.wait_for_task_completion(_occ_task)
		_occ_task = -2
	if _occ_task == -2 and _occ_imgs.has(key):
		img = _occ_imgs[key]
	else:
		img = _occ_image(key)
	var t := ImageTexture.create_from_image(img)
	_occ_tex[key] = t
	return t


static func _occ_build_all(out: Dictionary) -> void:
	for k in range(3, 41):
		out[k] = _occ_image(k)


static func _occ_image(key: int) -> Image:
	var W := key * 2 + 2
	var H := int(ceil(W * 0.22)) + 2
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var c0 := Color8(12, 22, 24)
	var c1 := Color8(70, 96, 98)
	var c2 := Color8(255, 255, 255)
	for y in H:
		for x in W:
			# 4 x 4 amostras por pixel para a borda suave do arco
			var cov := 0
			var col := Color(0, 0, 0)
			for sy in 4:
				for sx in 4:
					var px := x + (sx + 0.5) / 4.0 - W / 2.0
					var py := (y + (sy + 0.5) / 4.0 - H / 2.0) * float(W) / float(H)
					var d := sqrt(px * px + py * py) / key
					if d <= 1.0:
						cov += 1
						col += c0.lerp(c1, d / 0.5) if d < 0.5 else c1.lerp(c2, (d - 0.5) / 0.5)
			if cov > 0:
				col /= cov
				col.a = cov / 16.0
				img.set_pixel(x, y, col)
	return img


func _draw_occ() -> void:
	for o in _occ_list:
		if not (o[3] > 0.0) or not (o[2] > 0.0):
			continue
		var key := maxi(3, int(round(o[2])))
		var t := _occ_texture(key)
		_occ.draw_texture(t, Vector2(roundf(o[0] - t.get_width() / 2.0), roundf(o[1] - t.get_height() / 2.0)), Color(1, 1, 1, o[3]))
