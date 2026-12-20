# Só para testes no computador: godot -- --skilltest=<pasta>. Liga o sangue feral, faz nascer monstros e usa
# as cinco habilidades (com o Olhar, as de perto avançam até o alvo), com fotos e registro.
extends Node
var out := ""
var t := 0.0
var step := 0
var plan := [[0.3, "spawn"], [1.8, "sk:garras"], [2.05, "shot:1_garras"], [2.9, "sk:rugido"], [3.3, "shot:2_rugido"], [4.5, "sk:olhar"], [4.9, "shot:3_olhar"],
	[5.8, "sk:punhos"], [5.95, "shot:4_investida"], [6.35, "shot:5_punhos"], [7.4, "sk:pisadas"], [7.75, "shot:6_pisadas"], [8.6, "walk"], [9.2, "shot:7_rapido"], [9.6, "end"]]


func _log(m) -> void:
	var s := ""
	for e in m.monsters.list:
		s += "%s(hp %.1f %s) " % [e.t, e.hp, e.st]
	var jn = m.get_node("YSort/Jin")
	var sk = jn.skill
	print("t=%.2f mana=%.0f skill=%s dash=%s foco=%.1f rapido=%.1f cd=%s  %s" % [t, m.levels.vitals.v.mp, sk.k if sk else "-", "sim" if jn.dash else "-", jn.focus_t, jn.quick_t, str(m.feral.cd), s])


func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var jin = m.get_node("YSort/Jin")
	if t < 0.5:
		jin.dir = 2
	if t >= 8.6 and t < 9.4:
		m.hud_node.stick_vector = Vector2(1, 0)
	while step < plan.size() and t >= plan[step][0]:
		var a: String = plan[step][1]
		step += 1
		if a == "spawn":
			m.feral.feral = true
			m.monsters.clock_override = 1150.0
			var P: Vector2 = jin.global_position
			for d in [["slime1", 90, 0], ["slime2", 120, 40], ["crab", -150, 40], ["slimeambar", 260, -20], ["fungomawcap", 330, -60]]:
				var e: Dictionary = m.monsters.spawn(d[0], P.x + d[1], P.y + d[2], "red")
				if not e.is_empty():
					e.born = 1.0
		elif a.begins_with("sk:"):
			jin.dir = 2
			m.feral.request = a.substr(3)
		elif a.begins_with("shot:"):
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_png(out.path_join(a.substr(5) + ".png"))
			_log(m)
		elif a == "end":
			get_tree().quit()
	if int(t * 4) != int((t - dt) * 4):
		_log(m)
