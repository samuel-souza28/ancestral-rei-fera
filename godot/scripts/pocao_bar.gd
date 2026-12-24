class_name PocaoBar
extends Control
# Botões das poções em cima do analógico: só os que o Jin tem na mochila, com a quantidade e a espera
const LADO := 40.0
const PASSO := 46.0
var loot: Loot
var _apertou := ""
var _solta := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _centros() -> Dictionary:
	var o := {}
	var i := 0
	for k in Pocoes.LISTA:
		if loot and (loot.qtd(k) > 0 or (k == "pvigor" and Pocoes.current and Pocoes.current.vigor > 0.0)):
			o[k] = Vector2(18.0 + 24.0 + i * PASSO, size.y - 16.0 - 140.0 - 26.0)
			i += 1
	return o


func acerta(p: Vector2) -> String:
	var c := _centros()
	for k in c:
		if p.distance_to(c[k]) <= LADO * 0.5 + 3.0:
			return k
	return ""


func aperta(k: String, hud: Node) -> void:
	_apertou = k
	_solta = 0.18
	var P := Pocoes.current
	if P == null:
		return
	var n := P.nao(k)
	if n != "":
		hud.toast(n)
	else:
		P.bebe(k)


func _process(dt: float) -> void:
	if loot == null:
		loot = Loot.current
	_solta = maxf(0.0, _solta - dt)
	queue_redraw()


func _draw() -> void:
	var P := Pocoes.current
	if P == null or loot == null:
		return
	var f: Font = get_theme_default_font()
	var c := _centros()
	for k in c:
		var o: Vector2 = c[k]
		var r := LADO * 0.5 * (0.94 if (_apertou == k and _solta > 0.0) else 1.0)
		var q: int = loot.qtd(k)
		draw_circle(o, r, Color(0.05, 0.09, 0.07, 0.62), true, -1.0, true)
		var t := loot.icon(k)
		draw_texture_rect(t, Rect2(o - Vector2(r, r) * 0.88, Vector2(r, r) * 1.76), false, Color(1, 1, 1, 0.95 if q > 0 else 0.35))
		var e: float = P.cd[k] / Pocoes.ESPERA[k]
		if e > 0.0:                                # a sombra vai saindo enquanto espera
			var pt := PackedVector2Array([o])
			var n := maxi(3, int(40 * e))
			for i in n + 1:
				pt.append(o + Vector2.from_angle(-PI / 2.0 - TAU * e * i / n) * (r - 1.0))
			draw_colored_polygon(pt, Color(0.02, 0.05, 0.04, 0.62))
		draw_arc(o, r, 0, TAU, 40, Color(0.78, 0.59, 0.24, 0.85), 1.6, true)
		if k == "pvigor" and P.vigor > 0.0:
			draw_arc(o, r + 0.4, -PI / 2.0, -PI / 2.0 + TAU * P.vigor / Pocoes.VIGOR, 40, Pocoes.COR.pvigor, 2.6, true)
		if q > 0:
			var s := str(q)
			var p := o + Vector2(r * 0.42, r * 0.92)
			draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0.03, 0.05, 0.04, 0.95))
			draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#fff3c4"))
