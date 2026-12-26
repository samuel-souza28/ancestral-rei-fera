extends Node
# --talktest=pasta: conversa com o Júpiter (botão, Continuar, afastar fecha) e placa de notícias (toque, fechar)
var out := ""
var t := 0.0
var step := 0
var q: Array = []

func _shot(n: String) -> void:
	get_tree().root.get_texture().get_image().save_png(out + "/" + n + ".png")

func _touch(p: Vector2, down: bool) -> InputEvent:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = down
	return e

func _tap(at: float, p: Vector2) -> void:
	q.append([at, _touch(p, true)])
	q.append([at + 0.08, _touch(p, false)])

func _screen_of(m, w: Vector2) -> Vector2:
	var vr: Rect2 = m._view_rect()
	var vs: Vector2 = m.hud_node.get_viewport().get_visible_rect().size
	return (w - vr.position) / vr.size * vs

func _process(dt: float) -> void:
	t += dt
	var m = get_parent()
	var talk: TalkUi = m.hud_node.talk
	var pl: Node2D = m.jupiter.player
	if step == 0 and t > 2.0:
		step = 1
		pl.global_position = m.jupiter.position + Vector2(50, 40)
	elif step == 1 and t > 3.0:
		step = 2
		print("contexto ", talk.context())
		print("botão visível ", m.hud_node.balao, " ", m.hud_node._btn.magic.get_global_rect())
		_shot("0_botao")
		var c: Vector2 = m.hud_node._btn.magic.get_global_rect().get_center()
		_tap(t + 0.1, c)
		q.append([t + 0.6, "shot:1_fala1"])
		q.append([t + 0.7, "next"])
		q.append([t + 1.1, "shot:2_fala2"])
		q.append([t + 1.2, "next"])
		q.append([t + 1.5, "shot:3_fala3"])
		q.append([t + 1.6, "walk"])
		q.append([t + 2.2, "shot:4_longe"])
		q.append([t + 2.4, "back"])
		q.append([t + 3.0, "again"])
		q.append([t + 3.4, "shot:5_segunda"])
		q.append([t + 3.5, "finish"])
		q.append([t + 4.0, "sign"])
	q.sort_custom(func(a, b): return a[0] < b[0])
	while not q.is_empty() and t >= q[0][0]:
		var a = q.pop_front()[1]
		if a is InputEvent:
			Input.parse_input_event(a)
		elif a.begins_with("shot:"):
			_shot(a.substr(5))
			print(a, " aberta ", talk.open, " linha ", talk.li, "/", talk.script_lines.size(), " fala ", talk._jup().speaking, " texto ", talk._text.text.left(40), " notícias ", talk.news_open())
		elif a == "next":
			_tap(t, talk._next.get_global_rect().get_center())
		elif a == "walk":
			pl.global_position = m.jupiter.position + Vector2(260, 0)
		elif a == "back":
			pl.global_position = m.jupiter.position + Vector2(50, 40)
		elif a == "again":
			talk.start()
			print("segunda conversa: ", talk.script_lines)
		elif a == "finish":
			while talk.open:
				talk.next_line()
			print("fechou ", not talk.open, " conversas ", talk.talks, " usados ", talk.used.keys())
		elif a == "sign":
			var S: Dictionary = m.giant.S
			pl.global_position = Vector2(S.x, S.y + 70)
			q.append([t + 1.0, "tapsign"])
		elif a == "tapsign":
			var S: Dictionary = m.giant.S
			var p := _screen_of(m, Vector2(S.x, S.y - S.h * 0.5))
			print("placa na tela ", p)
			_tap(t, p)
			q.append([t + 0.5, "shot:6_noticias"])
			q.append([t + 0.6, "scroll"])
			q.append([t + 1.0, "shot:7_rolada"])
			q.append([t + 1.1, "outside"])
			q.append([t + 1.5, "shot:8_fechada"])
			q.append([t + 1.6, "reopen"])
			q.append([t + 3.2, "end"])
		elif a == "scroll":
			talk._scroll.scroll_vertical = 400
		elif a == "outside":
			_tap(t, Vector2(talk.get_viewport_rect().size.x - 20, 200))
		elif a == "reopen":
			var S: Dictionary = m.giant.S
			_tap(t, _screen_of(m, Vector2(S.x, S.y - S.h * 0.5)))
			q.append([t + 0.5, "shot:9_de_novo"])
			q.append([t + 0.6, "close_btn"])
			q.append([t + 0.9, "shot:10_fechar"])
		elif a == "close_btn":
			var bt: Button = talk._news_body.get_child(talk._news_body.get_child_count() - 1).get_child(0)
			talk._scroll.scroll_vertical = 100000
			await get_tree().process_frame
			_tap(t, bt.get_global_rect().get_center())
		elif a == "end":
			get_tree().quit()
