class_name Rolagem
extends ScrollContainer
# Área que rola com o dedo nos cartões dos mapas: barra fina âmbar e um esfumado na beira quando ainda há o que ver.

var _d := {}                      # dedo -> último y
var _vel := 0.0
var _pos := 0.0


func _init() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_SHOW_NEVER
	mouse_filter = MOUSE_FILTER_STOP


func _ready() -> void:
	var b := Control.new()
	b.name = "Barra"
	b.mouse_filter = MOUSE_FILTER_IGNORE
	b.top_level = true
	b.draw.connect(_barra.bind(b))
	add_child(b, false, INTERNAL_MODE_BACK)


func volta() -> void:
	_pos = 0.0
	_vel = 0.0
	scroll_vertical = 0


func _maximo() -> float:
	return maxf(0.0, (get_child(0) as Control).get_combined_minimum_size().y - size.y) if get_child_count() > 0 else 0.0


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var idx := -1
	var y := 0.0
	var tipo := 0                 # 1 encosta, 2 arrasta, 3 solta
	if e is InputEventScreenTouch:
		idx = e.index
		y = e.position.y
		tipo = 1 if e.pressed else 3
	elif e is InputEventScreenDrag:
		idx = e.index
		y = e.position.y
		tipo = 2
	else:
		return
	if tipo == 1:
		if get_global_rect().has_point(e.position):
			_d = {idx: y}
			_pos = scroll_vertical
			_vel = 0.0
	elif _d.has(idx):
		if tipo == 2:
			var dy: float = _d[idx] - y
			_d[idx] = y
			_pos = clampf(_pos + dy, 0.0, _maximo())
			_vel = lerpf(_vel, dy * 60.0, 0.4)
			scroll_vertical = roundi(_pos)
		else:
			_d.clear()


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	if _d.is_empty() and absf(_vel) > 4.0:
		_pos = clampf(_pos + _vel * dt, 0.0, _maximo())
		_vel *= exp(-dt * 5.0)
		scroll_vertical = roundi(_pos)
	var b: Control = get_node_or_null("Barra")
	for c in get_children(true):
		if c.name == "Barra":
			b = c
	if b:
		b.global_position = global_position
		b.size = size
		b.modulate.a = 1.0
		b.queue_redraw()


func _barra(b: Control) -> void:
	var m := _maximo()
	if m < 1.0:
		return
	var h := size.y * size.y / (size.y + m)
	var y := (size.y - h) * clampf(scroll_vertical / m, 0.0, 1.0)
	b.draw_line(Vector2(size.x + 3.0, 0), Vector2(size.x + 3.0, size.y), Color(1, 1, 1, 0.08), 3.0)
	b.draw_line(Vector2(size.x + 3.0, y), Vector2(size.x + 3.0, y + h), Color("#f2b145"), 3.0)
	for q in [[scroll_vertical > 1, 0.0, 14.0], [scroll_vertical < m - 1.0, size.y, -14.0]]:
		if q[0]:
			var e := Color(0.118, 0.086, 0.059, 0.95)
			var t := Color(e, 0.0)
			b.draw_polygon(PackedVector2Array([Vector2(0, q[1]), Vector2(size.x, q[1]), Vector2(size.x, q[1] + q[2]), Vector2(0, q[1] + q[2])]), PackedColorArray([e, e, t, t]))
