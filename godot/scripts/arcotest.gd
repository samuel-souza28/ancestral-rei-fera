extends Node
# --arcotest=pasta: o arco de habilidades aparece só com inimigo por perto.
var out := ""
var m: Node
var sb: SkillBar
var erros := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	_corre()


func _e(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ok(c: bool, t: String) -> void:
	print(("ok   " if c else "ERRO ") + t)
	erros += 0 if c else 1


func _foto(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(out + "/" + n + ".png")


func _corre() -> void:
	await _e(2.5)
	m = get_parent()
	sb = m.hud_node.skills
	var jin = m.get_node("YSort/Jin")
	m.solar.set_mode("day")
	m.monsters.list.clear()
	m.monsters.spawn_t = 9999.0
	m.feral.feral = false
	await _e(0.3)
	m.feral.feral = true
	await _e(1.0)
	_ok(sb.presenca > 0.9, "sangue feral acabou de despertar: mostra o arco")
	sb._segura = 0.0
	await _e(1.2)
	_ok(sb.presenca == 0.0 and not sb.visible, "sem inimigo: escondido")
	_ok(sb.hit(sb._btn_center("olhar")) == "", "escondido não recebe toque")
	var p0: Vector2 = m.hud_node._btn["run"].position
	await _foto("1_sem_inimigo")
	var P: Vector2 = jin.global_position
	var e: Dictionary = m.monsters.spawn("slime1", P.x + 800, P.y)
	e.born = 1.0
	await _e(0.6)
	_ok(sb.presenca == 0.0, "inimigo longe (800): escondido")
	e.x = P.x + 300
	await _e(0.8)
	_ok(sb.presenca > 0.95, "inimigo perto (300): aparece")
	_ok(sb.hit(sb._btn_center("olhar")) == "olhar", "recebe toque")
	_ok(m.hud_node._btn["run"].position == p0, "botões ao lado não saem do lugar")
	await _foto("2_perto")
	e.x = P.x + 480
	e.st = "wander"
	await _e(0.5)
	_ok(sb.presenca > 0.95, "480: ainda à mostra (não pisca na fronteira)")
	e.x = P.x + 900
	await _e(1.0)
	_ok(sb.presenca > 0.95, "saiu agora: espera 2 s")
	await _e(2.2)
	_ok(sb.presenca == 0.0, "passou o perigo: some")
	e.x = P.x + 200
	await _e(0.6)
	e.dead = true
	await _e(3.2)
	_ok(sb.presenca == 0.0, "inimigo morto não segura o arco")
	m.monsters.list.clear()
	var guarda: Array = m.onca.list
	var o := {"tgt": null, "x": jin.global_position.x + 200.0, "y": jin.global_position.y}
	m.onca.list = [o]
	_ok(not sb._perigo(SkillBar.PERTO), "onça pacífica não conta")
	o.tgt = m.onca.player
	_ok(sb._perigo(SkillBar.PERTO), "onça atrás do Jin conta")
	m.onca.list = guarda
	# treino de verdade: Jin na colina, junto do Lobo
	m.monsters.list.clear()
	m.solar.set_mode("night")
	m.lobo.force = true
	for i in 60:
		jin.global_position = Vector2(6760, 300)
		m.hill.level = 1
		await _e(0.25)
		if m.train.can_start():
			break
	_ok(m.train.can_start(), "Lobo na colina, treino pode começar")
	m.train.requested = true
	await _e(1.2)
	_ok(m.train.state == "fight", "treino em andamento")
	_ok(sb.presenca > 0.95, "treino com o Lobo: arco à mostra")
	await _foto("3_treino")
	print("erros: ", erros)
	get_tree().quit()
