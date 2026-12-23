class_name CanopyFade
extends Node
# canopyFadeLevel da v508: quando o Jin está atrás de uma árvore (pé acima da base dela) e algum dos
# pontos 20%, 45% e 70% do desenho dele cai sobre a silhueta da copa (alfa > 40), a árvore abre um
# furo suave em volta dele; o nível segue o alvo a 5/s. O furo vai para o shader no global jin_hole.
const JIN_W := 128.0           # cell 256 * JIN_SCALE .5
const JIN_TOP := 123.0         # JIN_ANCHOR 246 * JIN_SCALE

var trees: Array = []          # dicionários do world.json
var nodes: Array = []          # nó de cada árvore (mesma ordem)
var player: Node2D
var _sil := {}                 # v -> {w, h, bits}
var _cf := {}                  # índice -> nível atual


func _ready() -> void:
	for v in range(23):
		if not FileAccess.file_exists("res://data/sil/sil_%d.bin" % v):
			continue
		var f := FileAccess.open("res://data/sil/sil_%d.bin" % v, FileAccess.READ)
		if f == null:
			continue
		var b := f.get_buffer(f.get_length()).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		_sil[v] = {"w": b.decode_u16(0), "h": b.decode_u16(2), "bits": b.slice(4)}


# outras árvores altas (frutíferas, pinheiros das Cataratas): mesmo furo; a lista do mundo fica como está
func junta(t: Dictionary, n: Node2D) -> void:
	if not _minhas:
		trees = trees.duplicate()
		nodes = nodes.duplicate()
		_minhas = true
	trees.append(t)
	nodes.append(n)


var _minhas := false
func _alpha_on(v: int, fx: float, fy: float) -> bool:
	if not _sil.has(v):
		return true
	var s: Dictionary = _sil[v]
	var px := int(floor(fx * s.w))
	var py := int(floor(fy * s.h))
	if px < 0 or py < 0 or px >= s.w or py >= s.h:
		return false
	var i: int = py * s.w + px
	return (s.bits[i >> 3] >> (i & 7)) & 1 == 1


func _target(t: Dictionary, px: float, py: float) -> float:
	if py >= float(t.get("sy", t.y)) - 2.0:
		return 0.0
	var w: float = t.w
	var h: float = t.h
	var left: float = float(t.x) - w / 2.0
	var top: float = float(t.y) - h
	if px <= left or px >= left + w:
		return 0.0
	for fy in [0.2, 0.45, 0.7]:
		var y: float = py - JIN_TOP + JIN_W * fy
		if y < top or y > top + h:
			continue
		if _alpha_on(int(t.v), (px - left) / w, (y - top) / h):
			return 1.0
	return 0.0


func update(view: Rect2, dt: float) -> void:
	if player == null:
		return
	var px := roundf(player.global_position.x)
	var py := roundf(player.global_position.y)
	RenderingServer.global_shader_parameter_set("jin_hole", Vector4(px, py - JIN_TOP + JIN_W * 0.48, JIN_W * 0.5, 0.0))
	var k := minf(1.0, minf(0.1, dt) * 5.0)
	var near := Rect2(px - 260.0, py - 40.0, 520.0, 560.0)
	for i in range(trees.size()):
		var t: Dictionary = trees[i]
		var cur: float = _cf.get(i, 0.0)
		var tgt := 0.0
		if near.has_point(Vector2(t.x, t.y)) or cur > 0.0:
			tgt = _target(t, px, py)
		elif cur == 0.0:
			continue
		cur += (tgt - cur) * k
		if tgt == 0.0 and cur < 0.01:
			cur = 0.0
		if cur == 0.0:
			_cf.erase(i)
		else:
			_cf[i] = cur
		(nodes[i] as Node2D).modulate.a = 1.0 - cur * 0.5
