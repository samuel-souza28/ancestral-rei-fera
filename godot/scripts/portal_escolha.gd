extends Control
# Escolha do destino nos portais: os medalhões do mapa acendem numa roda por cima da cena; toque leva, "Ficar" desiste. (sem class_name: entra em atualização)
const ANEL := preload("res://assets/mapa/icones/anel.png")
const TINTA := Color("#f6ead0")
const AMBAR := Color("#f2b145")

signal escolheu(id: String)          # "" = ficar

var destinos: Array = []             # [id, nome, ícone]
var fonte: Font
var t := 0.0
var _arte := {}
var _dedo := -1
var _alvo := -9
var _sai := -1.0
var _qual := ""


func _ready() -> void:
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fonte = load("res://assets/menu/gaia.woff2")
	for d in destinos:
		_arte[d[2]] = load("res://assets/mapa/icones/arte_%s.png" % d[2])


func raio() -> float:
	return minf(size.y * 0.135, size.x / (destinos.size() * 3.1))


func lugar(i: int) -> Vector2:
	var passo := minf(raio() * 3.7, size.x * 0.88 / destinos.size())
	return Vector2(size.x * 0.5 + (i - (destinos.size() - 1) * 0.5) * passo, size.y * 0.36)


func ficar() -> Rect2:
	return Rect2(size.x * 0.5 - 52.0, size.y * 0.80, 104, 38)


func _em(p: Vector2) -> int:         # índice do medalhão, -1 = ficar, -9 = nada
	for i in destinos.size():
		if p.distance_to(lugar(i)) < raio() * 1.25 or Rect2(lugar(i) + Vector2(-raio() * 1.6, raio()), Vector2(raio() * 3.2, raio() * 1.0)).has_point(p):
			return i
	return -1 if ficar().grow(10.0).has_point(p) else -9


func _gui_input(e: InputEvent) -> void:
	if _sai >= 0.0 or t < 0.25:
		return
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		if e.pressed:
			_alvo = _em(e.position)
		elif _alvo != -9:
			if _em(e.position) == _alvo:
				escolhe("" if _alvo < 0 else str(destinos[_alvo][0]))
			_alvo = -9
		accept_event()


func escolhe(id: String) -> void:
	if _sai >= 0.0:
		return
	_qual = id
	_sai = 0.0


func _process(dt: float) -> void:
	t += dt
	size = get_viewport_rect().size
	if _sai >= 0.0:
		_sai += dt
		if _sai > 0.22:
			escolheu.emit(_qual)
			queue_free()
			return
	queue_redraw()


func _escreve(s: String, meio: Vector2, tam: int, cor: Color) -> void:
	var w := fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var p := Vector2(meio.x - w * 0.5, meio.y + fonte.get_ascent(tam) * 0.36)
	draw_string_outline(fonte, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 7, Color(0.06, 0.05, 0.08, 0.92 * cor.a))
	draw_string(fonte, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _draw() -> void:
	var a := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.0, 0.2, _sai) if _sai >= 0.0 else 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.09, 0.50 * a))
	var r0 := raio()
	for i in destinos.size():
		var d: Array = destinos[i]
		var k := smoothstep(0.06 * i, 0.06 * i + 0.34, t)
		var toque: bool = _alvo == i or (_sai >= 0.0 and _qual == d[0])
		var r := r0 * (0.6 + 0.4 * k) * (1.09 if toque else 1.0)
		var p := lugar(i) + Vector2(0, sin(t * 1.5 + i * 1.3) * 3.0 + (1.0 - k) * 26.0)
		var al := a * k
		for j in 5:                                    # brilho azul do portal em volta
			draw_circle(p, r * (1.06 + j * 0.09), Color(0.45, 0.76, 1.0, al * (0.13 if toque else 0.075)), true, -1.0, true)
		var fundo: Color = Color(MapaMundo.COR_FUNDO.get(d[2], "#867352"))
		draw_circle(p + Vector2(0, r * 0.12), r * 0.98, Color(0, 0, 0, 0.4 * al), true, -1.0, true)
		draw_circle(p, r * 0.88, Color(fundo.darkened(0.25), al), true, -1.0, true)
		draw_circle(p - Vector2(r, r) * 0.09, r * 0.74, Color(fundo.lightened(0.06), al), true, -1.0, true)
		var q := r * 0.73
		draw_texture_rect(_arte[d[2]], Rect2(p - Vector2(q, q), Vector2(q, q) * 2.0), false, Color(1, 1, 1, al))
		draw_set_transform(p, t * 0.12, Vector2.ONE)
		draw_texture_rect(ANEL, Rect2(-Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, al))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		_escreve(d[1], lugar(i) + Vector2(0, r0 * 1.42), 17, Color(AMBAR if toque else TINTA, al))
	var f := ficar()
	var cx := StyleBoxFlat.new()
	cx.bg_color = Color(0.13, 0.095, 0.065, 0.92 * a)
	cx.border_color = Color(Color("#8a6a3e"), a)
	cx.set_border_width_all(1)
	cx.set_corner_radius_all(19)
	draw_style_box(cx, f)
	_escreve("Ficar", f.get_center(), 15, Color(AMBAR if _alvo == -1 else TINTA, a))
