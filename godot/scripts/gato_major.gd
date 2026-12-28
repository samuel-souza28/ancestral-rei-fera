extends Node2D
# Gato da Major (missão "O gato da Major"): anda para lá e para cá num telhado do Reino.
# Folha assets/missoes/gato/anda.webp: 5 vistas (frente, frente-direita, direita, costas-direita, costas) x 13 quadros
# (0 = parado, 1..12 = o passo). As vistas para a esquerda são espelho. data/gato.json traz célula, pé e ritmo.
# O nó fica na altura do pé da casa (ordem do YSort) e desenha o gato mais acima, no telhado.

const ESC := 0.7                        # tamanho no mundo
const VEL := 34.0                       # px/s andando
var J: Dictionary
var tx: Texture2D
var rota: Array = []                    # pontos do telhado (mundo)
var p := Vector2.ZERO                   # onde o gato está (mundo)
var alvo := 1
var olha := Vector2.RIGHT
var anda := true
var pausa := 0.0
var fase := 0.0
var viu := false                        # o Jin chegou perto: para e olha para ele
var jin: Node2D


func monta(v: Dictionary, base_y: float) -> void:
	J = JSON.parse_string(FileAccess.get_file_as_string("res://data/gato.json"))
	tx = load("res://assets/missoes/gato/anda.webp")
	for q in v.rota:
		rota.append(Vector2(q[0], q[1]))
	p = rota[0]
	position = Vector2(p.x, base_y)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func passo(dt: float) -> void:
	fase += dt
	if viu:
		anda = false
	elif pausa > 0.0:
		pausa -= dt
		anda = false
	else:
		var d: Vector2 = rota[alvo] - p
		var l := d.length()
		if l < 2.0:
			alvo = (alvo + 1) % rota.size()
			pausa = 1.4 + fmod(fase * 7.31, 2.2)          # para um pouco, sem sorteio (repete igual no teste)
		else:
			olha = d / l
			p += olha * minf(VEL * dt, l)
			anda = true
	position.x = p.x
	queue_redraw()


func vista() -> Array:                  # [linha da folha, espelho]
	var v := olha
	if viu and jin:
		v = (jin.global_position - p).normalized()
	var a := rad_to_deg(atan2(v.y, absf(v.x)))       # +90 = vindo para a tela
	var l := 2
	if a > 67.5:
		l = 0
	elif a > 22.5:
		l = 1
	elif a < -67.5:
		l = 4
	elif a < -22.5:
		l = 3
	return [l, v.x < -0.01 and l in [1, 2, 3]]


const OLHOS := [[Vector2(69, 39), Vector2(85, 39)], [Vector2(103, 40), Vector2(117, 39.6)], [Vector2(129, 41)]]   # célula parada


func olhos() -> Array:                  # onde brilham os olhos no mundo (de noite); de costas, nada
	var vs := vista()
	if int(vs[0]) > 2 or fmod(fase, 4.3) < 0.14:           # pisca de vez em quando
		return []
	var pe := Vector2(J.pe[0], J.pe[1])
	var l := []
	for o in OLHOS[int(vs[0])]:
		var q: Vector2 = (o - pe) * ESC
		if vs[1]:
			q.x = -q.x
		l.append(Vector2(position.x, p.y) + q + Vector2(0, -1.5 if anda and int(fase * float(J.fps)) % 6 < 3 else 0.0))
	return l


func _draw() -> void:
	if tx == null:
		return
	var cw := float(J.cw)
	var ch := float(J.ch)
	var pe := Vector2(J.pe[0], J.pe[1])
	var vs := vista()
	var q := 0
	if anda:
		q = 1 + int(fase * float(J.fps)) % int(J.n)
	var dy := p.y - position.y
	draw_set_transform(Vector2(0, dy), 0.0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.22), true, -1.0, true)
	draw_set_transform(Vector2(0, dy), 0.0, Vector2(-ESC if vs[1] else ESC, ESC))
	draw_texture_rect_region(tx, Rect2(-pe, Vector2(cw, ch)), Rect2(q * cw, int(vs[0]) * ch, cw, ch))
	draw_set_transform_matrix(Transform2D.IDENTITY)
