# Borboleta e libélula desenhadas em três partes (asa, corpo, asa) a partir do desenho visto de cima: as asas batem de verdade em volta do corpo
# e o bicho aponta para qualquer lado, com a cabeça sempre na frente do voo. Usar por preload (sem class_name, para poder ir em atualização pequena).
extends RefCounted

# c = centro do corpo na célula; asa = contorno da asa direita (a esquerda é o espelho); corpo; pende = inclinação do corpo (cabeça mais alta)
const TIPOS := {
	"butterfly": {"cel": Vector2(320, 230), "col": 3, "c": Vector2(160, 118), "pende": 0.42,
		"asa": [Vector2(169, 101), Vector2(179, 86), Vector2(202, 62), Vector2(238, 38), Vector2(262, 32), Vector2(308, 34), Vector2(308, 82), Vector2(286, 142), Vector2(262, 152), Vector2(262, 186), Vector2(234, 214), Vector2(203, 214), Vector2(178, 150), Vector2(169, 128)],
		"corpo": [Vector2(118, 14), Vector2(202, 14), Vector2(202, 34), Vector2(174, 60), Vector2(178, 88), Vector2(171, 102), Vector2(171, 182), Vector2(160, 189), Vector2(149, 182), Vector2(149, 102), Vector2(142, 88), Vector2(146, 60), Vector2(118, 34)]},
	"dragonfly": {"cel": Vector2(190, 140), "col": 2, "c": Vector2(94, 58), "pende": 0.16,
		"asa": [Vector2(103, 47), Vector2(140, 30), Vector2(178, 31), Vector2(178, 64), Vector2(166, 95), Vector2(140, 95), Vector2(112, 76), Vector2(102, 66)],
		"corpo": [Vector2(74, 14), Vector2(114, 14), Vector2(114, 47), Vector2(104, 51), Vector2(104, 124), Vector2(84, 124), Vector2(84, 51), Vector2(74, 47)]}}
static var _idx := {}


static func _tri(k: String, p: PackedVector2Array) -> PackedInt32Array:
	if not _idx.has(k):
		_idx[k] = Geometry2D.triangulate_polygon(p)
	return _idx[k]


# velocidade na tela, amaciada; zera quando o bicho ficou um tempo fora de cena
static func rumo(e: Dictionary, x: float, y: float, t: float, k := 7.0) -> Vector2:
	var p := Vector2(x, y)
	var dt: float = t - float(e.get("ru_t", -9.0))
	if dt > 0.3 or dt < 0.0:
		e.ru_v = Vector2.ZERO
	elif dt > 0.0001:
		e.ru_v = (e.ru_v as Vector2).lerp((p - e.ru_p) / dt, 1.0 - exp(-dt * k))
	else:
		return e.ru_v
	e.ru_p = p
	e.ru_t = t
	return e.ru_v


# ang: rumo na tela (0 = para cima, horário); fi: asa (0 = aberta, PI/2 = em pé); e = px de mundo por ponto da arte
static func desenha(c: CanvasItem, tipo: String, tx: Texture2D, linha: int, em: Vector2, ang: float, fi: float, e: float) -> void:
	var T: Dictionary = TIPOS[tipo]
	var cel: Vector2 = T.cel
	var h := Vector2(sin(ang), -cos(ang) / 0.78).normalized()      # rumo no chão (a câmera olha de cima, inclinada)
	var r := Vector2(-h.y, h.x)
	var cp := cos(float(T.pende))
	var sp := sin(float(T.pende))
	var ex := Vector2(h.x * cp, h.y * cp * 0.78 - sp * 0.70)          # para a cabeça
	var tam := tx.get_size()
	var o := Vector2(float(T.col) * cel.x, linha * cel.y)
	var lados := [1.0, -1.0] if r.y < 0.0 else [-1.0, 1.0]            # a asa de trás primeiro
	for k in 3:
		var q: Array = T.corpo if k == 1 else T.asa
		var lado: float = 0.0 if k == 1 else lados[0 if k == 0 else 1]
		var pt := PackedVector2Array()
		var uv := PackedVector2Array()
		var ey := Vector2(r.x, r.y * 0.78)
		var luz := 1.0
		if k != 1:
			ey = Vector2(r.x * cos(fi) * lado, (r.y * cos(fi) * lado) * 0.78 - sin(fi) * 0.70)
			luz = 0.80 + 0.20 * absf(cos(fi)) if lado == lados[0] else 0.90 + 0.10 * absf(cos(fi))
		elif ey.length() < 0.8:
			ey = ey.normalized() * 0.8
		for p: Vector2 in q:
			var d: Vector2 = p - T.c
			pt.append(em + (ex * -d.y + ey * d.x) * e)
			uv.append((o + (Vector2(T.c.x * 2.0 - p.x, p.y) if lado < 0.0 else p)) / tam)
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _tri(tipo + ("c" if k == 1 else "a"), PackedVector2Array(q)), pt, PackedColorArray([Color(luz, luz, luz)]), uv, PackedInt32Array(), PackedFloat32Array(), tx.get_rid())
