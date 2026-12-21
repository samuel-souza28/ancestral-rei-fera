# Só para testes no computador: godot -- --stuttertest=<arquivo>. Corre o Jin por um trajeto de 70 s
# e grava os quadros lentos com o tempo de cada trecho do _process do mundo.
extends Node

var out := ""
var t := 0.0
var path := [Vector2(1500, 1150), Vector2(3000, 1300), Vector2(4200, 2600), Vector2(5600, 3000), Vector2(6200, 1300), Vector2(7600, 1500), Vector2(9000, 2600), Vector2(11500, 2200), Vector2(12500, 3600), Vector2(9000, 4000), Vector2(4000, 3800), Vector2(1200, 2400)]
var seg := 0
var dist := 0.0
var route := [[0.0, Vector2(1, 0), true], [12.0, Vector2(1, -0.3), true], [24.0, Vector2(0.2, -1), true], [30.0, Vector2(-1, 0.2), true], [42.0, Vector2(0, 1), false], [50.0, Vector2(-0.7, 0.7), true], [62.0, Vector2(1, 0), false], [70.0, Vector2.ZERO, false]]
var lines: Array = []
var frames := 0
var slow := 0
var worst := 0.0
var sum := 0.0
var hist := {}
var ksum := {}             # tempo médio de cada trecho em todos os quadros


func _ready() -> void:
	# --stuttertest=arquivo,norte: trajeto pela borda norte e pela passagem leste (cordilheiras)
	if out.ends_with(",norte"):
		out = out.trim_suffix(",norte")
		path = [Vector2(400, 760), Vector2(2000, 720), Vector2(3600, 760), Vector2(5600, 720), Vector2(7200, 1600), Vector2(7700, 2950), Vector2(9400, 2950), Vector2(7600, 3100), Vector2(7600, 4300), Vector2(5000, 4300)]
	get_parent().prof_on = true
	ShadowPass.prof = true


func _process(dt: float) -> void:
	t += dt
	var jin = get_parent().get_node("YSort/Jin")
	jin.set_physics_process(false)
	# anda pelo trajeto a 238 px/s (corrida), sem colisão
	var step := 238.0 * dt
	while step > 0.0 and seg < path.size() - 1:
		var a: Vector2 = path[seg]
		var b: Vector2 = path[seg + 1]
		var L := a.distance_to(b)
		if dist + step < L:
			dist += step
			step = 0.0
		else:
			step -= L - dist
			dist = 0.0
			seg += 1
	if seg < path.size() - 1:
		jin.global_position = (path[seg] as Vector2).lerp(path[seg + 1], dist / path[seg].distance_to(path[seg + 1]))
	jin.moving = true
	jin.running = true
	if int(t * 2) != int((t - dt) * 2):
		var mm = get_parent().get("monsters")
		print("pos t=%.1f %s mon=%d" % [t, str(get_parent().get_node("YSort/Jin").global_position.round()), mm.list.size() if mm else -1])
	if t < 2.0:
		return
	var m = get_parent()
	var total := 0
	for k in m.prof_frame:
		total += m.prof_frame[k]
	var phys := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var proc := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	frames += 1
	sum += total / 1000.0
	for k in m.prof_frame:
		ksum[k] = ksum.get(k, 0.0) + m.prof_frame[k] / 1000.0
	worst = maxf(worst, total / 1000.0)
	var b := int(total / 2000)
	hist[b] = hist.get(b, 0) + 1
	if total > 6000:
		slow += 1
		var parts := []
		var keys = m.prof_frame.keys()
		keys.sort()
		for k in keys:
			if m.prof_frame[k] > 800:
				parts.append("%d:%.1f" % [k, m.prof_frame[k] / 1000.0])
		var jn = m.get_node("YSort/Jin")
		lines.append("t=%.2f main=%.1fms proc=%.1f phys=%.1f jin=%s %s" % [t, total / 1000.0, proc, phys, str(jn.global_position.round()), " ".join(parts)])
	if seg >= path.size() - 1 or t > 400.0:
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_line("quadros %d  média main %.2f ms  pior %.1f ms  lentos(>6ms) %d" % [frames, sum / frames, worst, slow])
		var med := []
		var kk = ksum.keys()
		kk.sort()
		for k in kk:
			if ksum[k] / frames >= 0.05:
				med.append("%d:%.2f" % [k, ksum[k] / frames])
		f.store_line("média por trecho: " + " ".join(med))
		var hk = hist.keys()
		hk.sort()
		for k in hk:
			f.store_line("  %d-%d ms: %d" % [k * 2, k * 2 + 2, hist[k]])
		for l in lines:
			f.store_line(l)
		get_tree().quit()
