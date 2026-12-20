extends Node
# --skvtest=pasta: as folhas novas da v510 nos 4 lados (S, N, L, O) e nos 5 poderes, com fotos do Jin
var out := ""
var t := 0.0
var q: Array = []     # [dir, poder, fração do tempo]
var cur = null
var wait := 0.0

func _ready() -> void:
	for d in [4, 0, 2, 6]:
		for k in Feral.ORDER:
			for fr in [0.2, 0.55, 0.9]:
				q.append([d, k, fr])

func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	var fe: Feral = m.feral
	if t < 2.0:
		return
	fe.feral = true
	if cur == null:
		if q.is_empty():
			print("fim; folhas na memória: ", fe._skv_order)
			get_tree().quit()
			return
		cur = q.pop_front()
		jin.dir = cur[0]
		wait = 0.0
	wait += dt
	var k: String = cur[1]
	var tv = fe.skv_tex(k)
	jin.skill = {"k": k, "t": float(Feral.FSK[k].dur) * cur[2], "hit": 99}
	if tv == null and wait < 5.0:
		return
	if wait < 0.25:
		return
	var p: Dictionary = fe.pose()
	var img := get_tree().root.get_texture().get_image()
	img.save_png("%s/d%d_%s_%d.png" % [out, cur[0], k, int(cur[2] * 100)])
	print("dir %d %s %.2f nova=%s quadro=%d" % [cur[0], k, cur[2], tv != null, int(p.frame) if p else -1])
	cur = null
