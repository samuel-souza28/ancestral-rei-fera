# Angelim-vermelho gigante da v508 (GIANT, em 5604, 3088) e a placa de notícias ao lado:
# - drawGiantTree: a árvore parada e, por cima, só as folhas balançando em faixas de 8 px até swayY,
#   com amplitude 1,6 + 0,09 * vento e ritmo 1,05 + 0,018 * vento (vento em km/h, até 40);
# - giantSortY: quando o Jin está na frente do tronco (mapa de colisão GIANT_COL), a árvore passa para trás dele;
# - giantFootBlocked / signFootBlocked: colisão do tronco (células de 8 px) e dos dois pés da placa.
class_name GiantTree
extends Node

var ysort: Node2D
var player: Node2D
var solar: Solar
var G := {}
var S := {}
var COL := {}
var _node: Node2D
var _base: Sprite2D
var _leaf: Sprite2D
var _mat: ShaderMaterial
var _sign: Sprite2D
var _soil: Sprite2D
var _t0 := Time.get_ticks_msec()
var _img: Image   # v510 solidAlphaAt(GIANT): alfa do Angelim (tronco + copa), para esconder as estrelas
var _aw := 0
var _ah := 0


func _ready() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.open("res://data/giant.json", FileAccess.READ).get_as_text())
	G = j.G
	S = j.S
	COL = j.COL
	_node = Node2D.new()
	_node.name = "Angelim"
	_node.position = Vector2(G.x, G.y)
	var tl := Vector2(roundf(G.x - G.cx), roundf(G.y - G.h)) - _node.position
	_base = Sprite2D.new()
	_base.texture = load("res://assets/giant/base.png")
	_base.centered = false
	_base.position = tl
	_base.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_node.add_child(_base)
	_leaf = Sprite2D.new()
	_leaf.texture = load("res://assets/giant/leaf.png")
	_leaf.centered = false
	_leaf.position = tl
	_leaf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/giant_sway.gdshader")
	_mat.set_shader_parameter("size", Vector2(G.cvw, G.cvh))
	_mat.set_shader_parameter("sway_y", float(G.swayY))
	_leaf.material = _mat
	_node.add_child(_leaf)
	ysort.add_child(_node)
	_build_mask()
	_sign = Sprite2D.new()
	_sign.name = "PlacaNoticias"
	_sign.texture = load("res://assets/giant/sign.png")
	_sign.centered = false
	_sign.position = Vector2(S.x, S.y)
	_sign.offset = Vector2(roundf(S.x - S.cx) - S.x, roundf(S.y - S.h) - S.y)
	_sign.scale = Vector2(float(S.w) / float(S.cvw), float(S.h) / float(S.cvh))
	_sign.offset /= _sign.scale
	_sign.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ysort.add_child(_sign)
	# terra nua sob o angelim (drawGiantSoil, desenhada antes da cena, junto das raízes do âmbar)
	_soil = Sprite2D.new()
	_soil.name = "SoloAngelim"
	_soil.texture = load("res://assets/giant/soil.png")
	_soil.centered = false
	_soil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_soil.position = Vector2(roundf(G.x - _soil.texture.get_width() / 2.0), roundf(G.y - 70 - _soil.texture.get_height() / 2.0))
	_soil.z_index = -15
	add_child(_soil)


# sombras no chão (gshPushRound do angelim, com o balanço das folhas; gshPush da placa, varrida)
func register_shadows(sh: ShadowPass) -> void:
	var gj: Dictionary = JSON.parse_string(FileAccess.open("res://data/giant_gsh.json", FileAccess.READ).get_as_text())
	var s := float(G.w) / float(gj.W0)
	var sv := float(G.h) / float(gj.H0)
	sh.add_extra({"key": "giant", "tex": load("res://assets/giant/shadow_round.png"), "W": int(gj.W), "H": int(gj.H),
		"left": float(G.x) - float(G.cx) - float(gj.P) * s, "top": float(G.y) - float(G.h) - float(gj.P) * sv,
		"s": s, "sv": sv, "gy": float(G.y) - float(G.h) + 1120.0, "F": [1.0], "sway": _shadow_sway})
	var stex: Texture2D = load("res://assets/giant/sign_mask.png")
	sh.add_extra({"key": "sign", "tex": stex, "W": stex.get_width(), "H": stex.get_height(),
		"left": float(S.x) - float(S.cx), "top": float(S.y) - float(S.h), "s": float(S.w) / stex.get_width(),
		"sv": float(S.h) / stex.get_height(), "gy": float(S.y), "F": [1.0, 0.62, 0.38, 0.24, 0.15, 0.09], "sway": null})


# gshGiantSway
func _shadow_sway(y: float) -> float:
	var YC := float(G.swayY)
	if y >= YC:
		return 0.0
	var ws := clampf(solar.wind_speed if solar else 0.0, 0.0, 40.0)
	var A := 1.6 + ws * 0.09
	var w := 1.05 + ws * 0.018
	var t := (Time.get_ticks_msec() - _t0) * 0.001
	var y0 := floorf(y / 8.0) * 8.0
	var k := 0.3 + 0.7 * pow(1.0 - (y0 + 4.0) / YC, 1.35)
	return roundf(A * k * (sin(t * w + y0 * 0.0055) + 0.35 * sin(t * w * 2.3 + 1.7 + y0 * 0.009)))


static func clear_at(x: float, y: float) -> bool:
	# giantTreeClearAt (frutíferas)
	var dx := (x - 5604.0) / 1100.0
	var dy := (y - (3088.0 - 60.0)) / 1000.0
	return dx * dx + dy * dy < 1.0


func _bit(i: int) -> bool:
	var b: Array = COL.bits
	return ((int(b[i >> 3]) >> (7 - (i & 7))) & 1) == 1


func in_front(x: float, y: float) -> bool:
	if y >= float(G.y):
		return false
	var ly := y - (float(G.y) - float(G.h)) - float(COL.y0)
	if ly < 0:
		return false
	var c := int(floor((x - (float(G.x) - float(G.cx))) / float(COL.c)))
	if c < 0 or c >= int(COL.cols) or int(COL.front[c]) < 0:
		return false
	return ly >= (int(COL.front[c]) + 1) * float(COL.c) - 1.0


func blocked_at(px: float, py: float) -> bool:
	var lx := px - (float(G.x) - float(G.cx))
	var ly := py - (float(G.y) - float(G.h)) - float(COL.y0)
	if lx >= 0 and ly >= 0:
		var c := int(floor(lx / float(COL.c)))
		var r := int(floor(ly / float(COL.c)))
		if c < int(COL.cols) and r < int(COL.rows) and _bit(r * int(COL.cols) + c):
			return true
	for ox: float in [-57.0, 58.0]:
		var dx := (px - (float(S.x) + ox)) / 10.0
		var dy := (py - (float(S.y) - 3.0)) / 5.0
		if dx * dx + dy * dy < 1.0:
			return true
	return false


func update(view: Rect2) -> void:
	var L := float(G.x) - float(G.cx) - 12.0
	var vis := L + float(G.w) + 24.0 > view.position.x - 40 and L < view.end.x + 40 and float(G.y) > view.position.y - 40 and float(G.y) - float(G.h) < view.end.y + 40
	_node.visible = vis
	_sign.visible = vis
	var sr := Rect2(_soil.position, _soil.texture.get_size())
	_soil.visible = sr.intersects(view.grow(20))
	if not vis:
		return
	# ordem: o Jin na frente do tronco desenha por cima
	var sy := float(G.y)
	if player and in_front(player.global_position.x, player.global_position.y):
		sy = minf(sy, player.global_position.y - 0.5)
	var tl := Vector2(roundf(G.x - G.cx), roundf(G.y - G.h))
	_node.position = Vector2(G.x, sy)
	_base.position = tl - _node.position
	_leaf.position = tl - _node.position
	var ws := clampf(solar.wind_speed if solar else 0.0, 0.0, 40.0)
	_mat.set_shader_parameter("amp", 1.6 + ws * 0.09)
	_mat.set_shader_parameter("rate", 1.05 + ws * 0.018)
	_mat.set_shader_parameter("t", (Time.get_ticks_msec() - _t0) * 0.001)


func _build_mask() -> void:
	# base + folhas numa imagem só (blend_rect é nativo e rápido; nada de laço por pixel na carga)
	var a: Image = _base.texture.get_image()
	if a == null:
		return
	if a.is_compressed():
		a.decompress()
	a.convert(Image.FORMAT_RGBA8)
	var b: Image = _leaf.texture.get_image()
	if b:
		if b.is_compressed():
			b.decompress()
		b.convert(Image.FORMAT_RGBA8)
		a.blend_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i.ZERO)
	_img = a
	_aw = a.get_width()
	_ah = a.get_height()


# v510 treeCanopyCoversPoint (parte do GIANT): ponto coberto pelo Angelim, olhando o pixel e 4 vizinhos a 3 px
func covers(wx: float, wy: float) -> bool:
	if _aw == 0:
		return false
	var l: float = roundf(float(G.x) - float(G.cx))
	var t: float = roundf(float(G.y) - float(G.h))
	if wx < l - 4 or wy < t - 4 or wx > l + float(G.w) + 4 or wy > t + float(G.h) + 4:
		return false
	for o in [Vector2(0, 0), Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
		var px := int(floor(wx + o.x - l))
		var py := int(floor(wy + o.y - t))
		if px < 0 or py < 0 or px >= _aw or py >= _ah:
			continue
		if _img.get_pixel(px, py).a8 > 20:
			return true
	return false
