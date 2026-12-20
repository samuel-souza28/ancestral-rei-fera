class_name RuneStones
extends Node
# Pedras rúnicas da clareira do Besouro de Âmbar (v508, módulo do chefe).
# Fora da luta ficam paradas no quadro 0 (stoneFrame = 0 com B.on falso) e bloqueiam os pés.
# Com o chefe acordado: quadro 1; na fúria pulsam (2-3), piscam ao levar golpe (4), racham (5-6) e quebram (7).

const BX := 5517.0
const BY := 3590.0
const RS := 1.25
const RC := 128
const RG := 122
const STONE_HP := 8.0

var ysort: Node2D
var boss: Node = null
var stones: Array = [
	{"x": BX - 245.0, "y": BY - 135.0, "v": 0, "rx": 30.0, "hp": STONE_HP, "flash": 0.0},
	{"x": BX + 245.0, "y": BY - 135.0, "v": 2, "rx": 44.0, "hp": STONE_HP, "flash": 0.0},
	{"x": BX + 245.0, "y": BY + 135.0, "v": 1, "rx": 44.0, "hp": STONE_HP, "flash": 0.0},
	{"x": BX - 245.0, "y": BY + 135.0, "v": 3, "rx": 44.0, "hp": STONE_HP, "flash": 0.0},
]
var _tex: Texture2D
var _pemit: Texture2D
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


# brilho das runas (PEMIT) e lampejo do golpe, somados por cima ('lighter')
class Glow extends Node2D:
	var pemit: Texture2D
	var tex: Texture2D
	var v := 0
	var frame := 0
	var pa := 0.0
	var fa := 0.0

	func _draw() -> void:
		var w := RC * RS
		var r := Rect2(-RC / 2.0 * RS, -RG * RS, w, w)
		var src := Rect2(frame * RC, v * RC, RC, RC)
		if pa > 0.0:
			draw_texture_rect_region(pemit, r, src, Color(1, 1, 1, pa))
		if fa > 0.0:
			draw_texture_rect_region(tex, r, src, Color(1, 1, 1, fa))


func _ready() -> void:
	_tex = load("res://assets/runes/rune.png")
	_pemit = load("res://assets/runes/pemit.png")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for s in stones:
		var n := Stone.new()
		n.name = "Runa%d" % int(s.v)
		n.tex = _tex
		n.v = int(s.v)
		n.rx = float(s.rx)
		n.position = Vector2(s.x, s.y)
		n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var g := Glow.new()
		g.pemit = _pemit
		g.tex = _tex
		g.v = int(s.v)
		g.material = add
		g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		g.visible = false
		n.add_child(g)
		ysort.add_child(n)
		_nodes.append(n)


# __runeBlocked: elipse rx por 14 centrada em y-4 (rx*0,8 quebrada); na fúria, o quadrado inteiro
func blocked_at(px: float, py: float) -> bool:
	if boss and boss.rune_blocked(px, py):
		return true
	for s in stones:
		var ex: float = (px - float(s.x)) / (float(s.rx) * (1.0 if s.hp > 0.0 else 0.8))
		var ey: float = (py - (float(s.y) - 4.0)) / 14.0
		if ex * ex + ey * ey < 1.0:
			return true
	return false


# __runeItems: só entra na fila quem está perto da tela
func update(view: Rect2) -> void:
	for n in _nodes:
		var p: Vector2 = n.position
		n.visible = p.x > view.position.x - 120 and p.x < view.end.x + 120 and p.y > view.position.y - 40 and p.y < view.end.y + 220


# quadro e brilho de cada pedra a partir do estado do chefe (stoneFrame / __runeDraw)
func refresh(b: Node) -> void:
	for i in stones.size():
		var s: Dictionary = stones[i]
		var n: Stone = _nodes[i]
		var g: Glow = n.get_child(0)
		var f: int = b.stone_frame(s)
		var pa := 0.0
		if f >= 1 and f <= 6:
			pa = 0.35 if f == 1 else 0.55 + 0.35 * b.pulse(7.0)
		var fa := minf(1.0, s.flash * 5.0) * 0.6 if (s.flash > 0.0 and f > 4) else 0.0
		if n.frame != f:
			n.frame = f
			n.queue_redraw()
		g.visible = pa > 0.0 or fa > 0.0
		if g.visible:
			g.frame = f
			g.pa = pa
			g.fa = fa
			g.queue_redraw()


# PEMIT por cima da noite (__bossLights)
func light_region(nl: NightLights, s: Dictionary, f: int, a: float) -> void:
	var w := RC * RS
	nl.add_region(_pemit, Rect2(f * RC, int(s.v) * RC, RC, RC), Rect2(float(s.x) - RC / 2.0 * RS, float(s.y) - RG * RS, w, w), a)
