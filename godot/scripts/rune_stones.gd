class_name RuneStones
extends Node
# Pedras rúnicas da clareira do Besouro de Âmbar (v508, módulo do chefe).
# Fora da luta ficam paradas no quadro 0 (stoneFrame = 0 com B.on falso) e bloqueiam os pés.

const BX := 5517.0
const BY := 3590.0
const RS := 1.25
const RC := 128
const RG := 122
const STONES := [
	{"x": BX - 245.0, "y": BY - 135.0, "v": 0, "rx": 30.0},
	{"x": BX + 245.0, "y": BY - 135.0, "v": 2, "rx": 44.0},
	{"x": BX + 245.0, "y": BY + 135.0, "v": 1, "rx": 44.0},
	{"x": BX - 245.0, "y": BY + 135.0, "v": 3, "rx": 44.0},
]

var ysort: Node2D
var _tex: Texture2D
var _nodes: Array = []


class Stone extends Node2D:
	var tex: Texture2D
	var v := 0
	var rx := 30.0
	var frame := 0

	func _draw() -> void:
		# sombra de contato: elipse rgba(8,10,20,.3) em (x, y+1), raios rx*1,15 por 9
		var pts := PackedVector2Array()
		for i in 48:
			var a := TAU * i / 48.0
			pts.append(Vector2(cos(a) * rx * 1.15, 1.0 + sin(a) * 9.0))
		draw_colored_polygon(pts, Color(8 / 255.0, 10 / 255.0, 20 / 255.0, 0.3))
		var w := RC * RS
		draw_texture_rect_region(tex, Rect2(-RC / 2.0 * RS, -RG * RS, w, w), Rect2(frame * RC, v * RC, RC, RC))


func _ready() -> void:
	_tex = load("res://assets/runes/rune.png")
	for s in STONES:
		var n := Stone.new()
		n.name = "Runa%d" % int(s.v)
		n.tex = _tex
		n.v = int(s.v)
		n.rx = float(s.rx)
		n.position = Vector2(s.x, s.y)
		n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ysort.add_child(n)
		_nodes.append(n)


# __runeBlocked (locked) fora da fúria: elipse rx por 14 centrada em y-4
func blocked_at(px: float, py: float) -> bool:
	for s in STONES:
		var ex: float = (px - float(s.x)) / float(s.rx)
		var ey: float = (py - (float(s.y) - 4.0)) / 14.0
		if ex * ex + ey * ey < 1.0:
			return true
	return false


# __runeItems: só entra na fila quem está perto da tela
func update(view: Rect2) -> void:
	for n in _nodes:
		var p: Vector2 = n.position
		n.visible = p.x > view.position.x - 120 and p.x < view.end.x + 120 and p.y > view.position.y - 40 and p.y < view.end.y + 220
