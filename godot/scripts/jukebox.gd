extends Node2D
# Jukebox do Bar do Magno (1.2.7). Arte do Gemini cortada por tools/arte_jukebox.py: apagada, quadros tocando em laço (prato,
# manivela e brilho) e seis notinhas, que nascem da corneta e sobem dançando enquanto a música toca.
# O nó fica no ysort com o pé em position; quem toca é o GameAudio (juke). Sem class_name: preload.

var esc := 0.68                 # quadro (300 px de altura) -> mundo: um pouco mais alta que uma pessoa
var tocando := false
var _d: Dictionary
var _apagada: Texture2D
var _folha: Texture2D
var _notas: Texture2D
var _sombra: Texture2D
var _t := 0.0
var _nasce := 0.0
var _vivas: Array = []          # [x, y, idade, vida, tipo, giro, fase, lado, tam]
var _pulo := 0.0                # notinhas em festa quando alguém escolhe uma música


func monta(sombra: Texture2D) -> void:
	_d = JSON.parse_string(FileAccess.get_file_as_string("res://data/jukebox.json"))
	_apagada = load("res://assets/reino/jukebox/apagada.png")
	_folha = load("res://assets/reino/jukebox/anda.webp")
	_notas = load("res://assets/reino/jukebox/notas.png")
	_sombra = sombra
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func festa() -> void:           # um punhado de notinhas de uma vez
	_pulo = 1.0
	for i in 7:
		_nova(randf_range(-0.4, 0.4))


func corneta() -> Vector2:
	var pe: Array = _d.pe
	var c: Array = _d.corneta
	return (Vector2(c[0], c[1]) - Vector2(pe[0], pe[1])) * esc


func _nova(atraso := 0.0) -> void:
	var c := corneta() + Vector2(randf_range(-10, 10), randf_range(-6, 6))
	_vivas.append([c.x, c.y, -atraso, randf_range(2.2, 3.2), randi() % int(_d.notas), randf_range(-1.0, 1.0), randf() * TAU, -1.0 if randf() < 0.5 else 1.0, randf_range(0.85, 1.15)])


func passo(dt: float) -> void:
	_t += dt
	_pulo = maxf(0.0, _pulo - dt * 0.8)
	if tocando:
		_nasce -= dt
		if _nasce <= 0.0:
			_nova()
			_nasce = randf_range(0.28, 0.48) * (0.5 if _pulo > 0.0 else 1.0)
	for n in _vivas:
		n[2] += dt
	_vivas = _vivas.filter(func(n): return n[2] < n[3])
	queue_redraw()


func _draw() -> void:
	var pe: Array = _d.pe
	var cw: float = _d.cw
	var ch: float = _d.ch
	draw_texture_rect(_sombra, Rect2(-cw * esc * 0.5, -14, cw * esc, 26), false, Color(0.04, 0.02, 0.02, 0.62))
	var o := -Vector2(pe[0], pe[1]) * esc
	if tocando:
		var k := int(_t * float(_d.fps)) % int(_d.n)
		var cols := int(_d.cols)
		draw_texture_rect_region(_folha, Rect2(o, Vector2(cw, ch) * esc), Rect2((k % cols) * cw, (k / cols) * ch, cw, ch))
	else:
		draw_texture_rect(_apagada, Rect2(o, Vector2(cw, ch) * esc), false)
	# notinhas: sobem balançando, giram um pouco, pulsam no compasso e somem devagar
	var px: float = _d.nota_px
	for n in _vivas:
		var u: float = n[2]
		if u < 0.0:
			continue
		var f: float = u / float(n[3])
		var a := smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(0.62, 1.0, f))
		var y: float = n[1] - u * 42.0 - u * u * 6.0
		var x: float = n[0] + n[7] * (u * 20.0 + sin(u * 3.1 + n[6]) * 14.0)
		var bate := 1.0 + 0.16 * maxf(0.0, sin(_t * TAU * 2.0 + n[6]))       # "dança" no compasso
		var tam: float = 40.0 * n[8] * bate * (0.7 + 0.3 * smoothstep(0.0, 0.2, f))
		var ang: float = sin(u * 2.6 + n[6]) * 0.42 + n[5] * u * 0.25
		var cor := Color(1, 1, 1, a)
		draw_set_transform(Vector2(x, y), ang, Vector2.ONE)
		draw_texture_rect(_sombra, Rect2(-tam * 0.9, -tam * 0.9, tam * 1.8, tam * 1.8), false, Color(1.0, 0.86, 0.55, 0.28 * a))
		draw_texture_rect_region(_notas, Rect2(-tam / 2.0, -tam / 2.0, tam, tam), Rect2(int(n[4]) * px, 0, px, px), cor)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
