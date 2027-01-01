extends RefCounted
# A Albi fazendo um item (pedido do Samuel, 1/1: "algo vivo e interativo e bem fluido"). Ela engole os minérios um a um, vira uma bola de gosma,
# mistura tudo na barriga no ritmo dos toques do jogador, incha e cospe o item pronto. Usa o corpo de gosma de albi_mina.gd.
const Min := preload("res://scripts/minerios.gd")
const Craft := preload("res://scripts/craft.gd")
const ALVO := 58.0                            # raio do anel parado (na tela da interface)
const LONGE := 176.0
const BATIDA := [1.30, 1.08, 0.90]
const PERFEITO := 8.0
const BOM := 19.0
var dona
var r = null                                  # a receita
var passo := ""
var pt := 0.0
var pontos := 0
var _fila: Array = []                         # ingredientes que ainda vai engolir
var _dentro: Array = []                       # os que giram lá dentro
var _vez := 0
var _foi := false
var _ecos: Array = []                         # anéis e palavras que sobem: {t, txt, cor, r}
var _tela: Control
var _soma := Color.WHITE
var _n := 0
var _prox := 0.0


func _init(d) -> void:
	dona = d


func ocupada() -> bool:
	return r != null


func pode_agora() -> bool:
	return r == null and dona.tem and dona.visible and not dona.mina.ocupada() and not dona.estado in ["some", "brota", "controla"] and dona._acha(dona.jin.global_position) == null and not dona.jin.special


func comeca(rc: Dictionary) -> bool:
	if not pode_agora() or not Craft.pode(rc):
		return false
	Craft.gasta(rc)
	r = rc
	pontos = 0
	_vez = 0
	_n = 0
	_ecos.clear()
	_fila.clear()
	for k in rc.de:
		for i in mini(4, int(rc.de[k])):
			_fila.append(k)
	_soma = Min.LISTA[_fila[0]][2]
	dona.mina._cria()
	var j: Vector2 = dona.jin.global_position
	var lado := 1.0 if dona.p.x >= j.x else -1.0
	var ate := j + Vector2(74.0 * lado, 20.0)
	if dona.jin._blocked(ate.x, ate.y):
		ate = j + Vector2(-74.0 * lado, 20.0)
	if dona.jin._blocked(ate.x, ate.y):
		ate = dona.p if dona.p.distance_to(j) < 120.0 else j + Vector2(0, 30)
	dona._de = dona.p
	dona._ate = ate
	dona._troca("craft")
	_muda("chega")
	_abre_tela()
	dona.fala("", ["lingua"], 1.0)
	return true


func _abre_tela() -> void:
	_tela = Control.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_STOP
	_tela.z_index = 50
	_tela.draw.connect(_desenha)
	_tela.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			_tela.accept_event()
			toca())
	dona.main.hud_node.add_child(_tela)
	_tela.size = _tela.get_viewport_rect().size


func larga() -> void:                          # algo interrompeu: o item sai mesmo assim, para ninguém perder os minérios
	if r == null:
		return
	if Loot.current:
		Craft.entrega(Loot.current, r, pontos)
	_fim()


func _fim() -> void:
	r = null
	passo = ""
	for q in _dentro:
		if is_instance_valid(q.no):
			q.no.queue_free()
	_dentro.clear()
	if _tela and is_instance_valid(_tela):
		_tela.queue_free()
	_tela = null
	dona.mina._gel.visible = false
	dona._spr.visible = true
	dona._spr.self_modulate.a = 1.0
	dona.z = 0.0
	dona._troca("segue")


func _muda(p: String) -> void:
	passo = p
	pt = 0.0


func _raio() -> float:
	var u := clampf(pt / BATIDA[_vez], 0.0, 1.35)
	return LONGE + (ALVO - LONGE) * u


func toca() -> void:
	if passo != "bate" or _foi or pt < 0.12:
		return
	_foi = true
	var e := absf(_raio() - ALVO)
	var g := 2 if e <= PERFEITO else (1 if e <= BOM else 0)
	pontos += g
	_ecos.append({"t": 0.0, "txt": ["Quase!", "Bom!", "Perfeito!"][g], "cor": [Color("#c9c2ae"), Color("#9fe8a0"), Color("#ffdf70")][g], "r": ALVO, "g": g})
	var x = dona.mina
	x._hv += [-70.0, 190.0, 300.0][g]
	x._av += [60.0, -90.0, -150.0][g]
	x._respingos([2, 7, 13][g])
	if g > 0:
		x._som([0, 620, 784][g] * (1.0 + 0.12 * _vez), [0, 930, 1568][g] * (1.0 + 0.12 * _vez), 0.24, 0.06)
		dona.fala("", [["feliz"], ["estrela", "uau"]][g - 1], 0.8)
	else:
		x._som(240, 150, 0.16, 0.05)
	x._baque(0.10, 0.10, 500.0, 180.0)


func anda(dt: float) -> bool:
	if r == null:
		return false
	dt = minf(dt, 0.05)
	pt += dt
	var x = dona.mina
	for i in range(_ecos.size() - 1, -1, -1):
		_ecos[i].t += dt
		if _ecos[i].t > 0.9:
			_ecos.remove_at(i)
	if _tela and is_instance_valid(_tela):
		_tela.queue_redraw()
	dona.jin.dir = posmod(int(round(((dona.p - dona.jin.global_position).angle() + PI / 2.0) / (PI / 4.0))), 8)
	match passo:
		"chega":
			var u := clampf(pt / 0.42, 0.0, 1.0)
			dona.p = dona._de.lerp(dona._ate, smoothstep(0.0, 1.0, u))
			dona.z = 34.0 * sin(PI * u)
			if u >= 1.0:
				dona.z = 0.0
				dona._estv -= 5.0
				dona._olha(dona.jin.global_position - dona.p + Vector2(0, 30))
				_prox = 0.12
				x.tinta = 0.0
				_muda("come")
		"come":                                            # um a um: voa do Jin, ela abre, engole e cresce
			_prox -= dt
			if _prox <= 0.0 and not _fila.is_empty():
				_prox = 0.20
				_joga(_fila.pop_front())
			if _fila.is_empty() and pt > 0.3 and _prox < -0.42:
				x._cor = _soma
				x._mt.set_shader_parameter("cor", Vector3(_soma.r, _soma.g, _soma.b))
				x._a = x.CORPO.x * 1.25
				x._h = x.CORPO.y * 1.25
				x._av = 90.0
				x._hv = 40.0
				x._gx = Vector2(0, x._h * 0.42)
				for q in [["cobre", 1.0], ["forma", 1.0], ["denso", 0.95], ["ferve", 0.0], ["tremor", 0.0]]:
					x._mt.set_shader_parameter(q[0], q[1])
				x._gel.visible = true
				x._gel.modulate.a = 0.0
				x._som(300, 900, 0.3, 0.05)
				_muda("vira")
		"vira":
			var u := clampf(pt / 0.5, 0.0, 1.0)
			x._gel.modulate.a = smoothstep(0.0, 0.45, u)
			dona._spr.self_modulate.a = 1.0 - smoothstep(0.35, 0.7, u)
			x._formas(dt, lerpf(26.0, 38.0, u), lerpf(50.0, 64.0, u), 170.0, 9.0)
			x._mt.set_shader_parameter("forma", 1.0 - smoothstep(0.1, 0.9, u))
			x._mt.set_shader_parameter("denso", lerpf(0.95, 0.25, u))
			x._mt.set_shader_parameter("ferve", u)
			if u >= 1.0:
				_foi = false
				_muda("bate")
		"bate":
			var per: float = BATIDA[_vez]
			var u := clampf(pt / per, 0.0, 1.0)
			var cresce := 1.0 + 0.10 * pontos / 2.0
			x._formas(dt, (38.0 + 6.0 * u * u) * cresce, (64.0 - 9.0 * u * u) * cresce, 200.0, 8.5)      # o corpo enche junto com o anel
			x._mt.set_shader_parameter("tremor", 0.22 * u)
			if int(u * 4.0) != int(clampf((pt - dt) / per, 0.0, 1.0) * 4.0):
				x._som(330 + 60 * int(u * 4.0), 330 + 60 * int(u * 4.0), 0.05, 0.025)
			if not _foi and pt > per * 1.28:
				_foi = true
				_ecos.append({"t": 0.0, "txt": "Passou!", "cor": Color("#c9c2ae"), "r": ALVO, "g": 0})
				x._som(240, 150, 0.16, 0.04)
			if _foi and pt > per * 1.28 + 0.16:
				_vez += 1
				_foi = false
				if _vez >= BATIDA.size():
					_vez = BATIDA.size() - 1
					_foi = true
					_muda("incha")
				else:
					_muda("bate")
		"incha":
			var u := clampf(pt / 0.85, 0.0, 1.0)
			x._formas(dt, lerpf(44.0, 60.0, u) + 2.0 * sin(pt * 46.0) * u, lerpf(60.0, 90.0, u) + 2.0 * cos(pt * 41.0) * u, 190.0, 11.0)
			x._mt.set_shader_parameter("tremor", 0.25 + 0.7 * u)
			x._mt.set_shader_parameter("denso", lerpf(0.25, 0.85, u))
			for q in _dentro:
				q.no.modulate.a = 1.0 - u
			if int(pt * 11.0) != int((pt - dt) * 11.0):
				x._som(260 + 520 * u, 300 + 560 * u, 0.07, 0.03)
			if u >= 1.0:
				_cospe()
		"cospe":
			var u := clampf(pt / 0.40, 0.0, 1.0)
			x._formas(dt, x.CORPO.x * 1.25, x.CORPO.y * 1.2, 260.0, 9.0)
			x._mt.set_shader_parameter("forma", smoothstep(0.0, 0.5, u))
			x._mt.set_shader_parameter("denso", 1.0)
			x._mt.set_shader_parameter("ferve", 0.0)
			x._mt.set_shader_parameter("tremor", 0.0)
			x.gordo = 0.9
			if u > 0.30:
				dona._spr.visible = true
				dona._ant.modulate.a = 0.0
				dona._spr.self_modulate.a = smoothstep(0.30, 0.50, u)
				x._gel.modulate.a = 1.0 - smoothstep(0.42, 0.66, u)
			if pt > 1.1:
				_fim()
				return true
	if x._gel.visible:
		x._gel.position = dona.p + Vector2(0, 2)
		x._boia(Vector2(sin(pt * 3.1) * x._a * 0.3, x._h * 0.46), dt)
		x.tinta = move_toward(x.tinta, 0.58, dt * 0.8) if passo != "cospe" else x.tinta
		for q in [["t", dona.t], ["a", x._a], ["h", x._h], ["gema", x._gx], ["tinta", x.tinta], ["onda", clampf(0.9 + absf(x._hv) * 0.012, 0.9, 2.4)]]:
			x._mt.set_shader_parameter(q[0], q[1])
		var giro: float = dona.t * (2.2 + 1.3 * _vez)
		for i in _dentro.size():                            # o redemoinho de ingredientes, encolhendo a cada batida
			var q: Dictionary = _dentro[i]
			var an: float = giro + TAU * i / _dentro.size()
			q.no.visible = passo in ["vira", "bate", "incha"]
			q.no.position = dona.p + Vector2(cos(an) * x._a * 0.52, -x._h * 0.42 + sin(an) * x._h * 0.20)
			q.no.rotation = an * 0.7
			var e: float = (17.0 - 3.6 * _vez) / 128.0 * (0.85 + 0.15 * sin(an))
			q.no.scale = q.no.scale.lerp(Vector2(e, e), 1.0 - exp(-dt * 7.0))
	return true


func _joga(k: String) -> void:
	var s := Sprite2D.new()
	s.texture = Min.icone(k)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.scale = Vector2.ONE * 0.24
	s.z_index = 3
	dona.mon.ysort.add_child(s)
	var de: Vector2 = dona.jin.global_position + Vector2(0, -50)
	var tw := s.create_tween()
	tw.tween_method(func(u: float):
		s.position = de.lerp(dona.p + Vector2(0, -24), u) + Vector2(0, -46.0 * 4.0 * u * (1.0 - u))
		s.rotation = u * 5.0, 0.0, 1.0, 0.36).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(s, "scale", Vector2.ONE * 0.13, 0.36).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if r == null:
			s.queue_free()
			return
		_n += 1
		dona._estv += 4.2 if _n % 2 == 0 else -4.2
		dona.mina.gordo = minf(1.5, dona.mina.gordo + 0.14)
		_soma = _soma.lerp(Min.LISTA[k][2], 1.0 / (_n + 1.0))
		dona.mina._cor = _soma
		dona.mina.tinta = minf(0.42, dona.mina.tinta + 0.05)
		dona.mina._som(300 + 45 * _n, 170 + 30 * _n, 0.09, 0.05)
		s.z_index = 0
		s.visible = false
		if _dentro.size() < 6:
			_dentro.append({"no": s, "k": k})
		else:
			s.queue_free())


func _cospe() -> void:
	var x = dona.mina
	var lo: Loot = Loot.current
	var tx := Craft.icone(lo, r)
	var q := Craft.entrega(lo, r, pontos)
	for d in _dentro:
		d.no.queue_free()
	_dentro.clear()
	x._som(200, 80, 0.30, 0.09)
	x._som(520, 1900, 0.45, 0.05)
	x._baque(0.22, 0.16, 520.0, 110.0)
	x._respingos(16)
	x._hv = -260.0
	x._av = 240.0
	dona.fala("", ["estrela", "amor"] if pontos >= 5 else (["feliz"] if pontos >= 3 else ["riso"]), 1.8)
	var luz := Sprite2D.new()
	luz.texture = NightLights._radial(64, [[0.0, Color(q[1], 0.9)], [0.5, Color(q[1], 0.30)], [1.0, Color(q[1], 0.0)]])
	Torre._soma(luz)
	var s := Sprite2D.new()
	s.texture = tx
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var no := Node2D.new()
	no.z_index = 4
	no.add_child(luz)
	no.add_child(s)
	dona.mon.ysort.add_child(no)
	var e := 38.0 / tx.get_width()
	s.scale = Vector2.ONE * e * 0.2
	luz.scale = Vector2.ONE * 0.3
	var de: Vector2 = dona.p + Vector2(0, -46)
	var alto: Vector2 = de.lerp(dona.jin.global_position + Vector2(0, -60), 0.45) + Vector2(0, -74)
	var jin = dona.jin
	var tw := no.create_tween()
	tw.tween_property(no, "position", alto, 0.42).from(de).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "scale", Vector2.ONE * e, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(luz, "scale", Vector2.ONE * 2.3, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "rotation", 0.14, 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "rotation", -0.10, 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "rotation", 0.0, 0.12)
	tw.tween_method(func(u: float):
		if is_instance_valid(jin):
			no.position = alto.lerp(jin.global_position + Vector2(0, -50), u * u)
			no.scale = Vector2.ONE * (1.0 - 0.6 * u), 0.0, 1.0, 0.30)
	tw.tween_callback(func():
		if lo.floats and is_instance_valid(jin):
			lo.floats.lvl_float(q[0], q[1], jin.global_position.x, jin.global_position.y, true)
		dona._som(880, 1760, 0.25, 0.05)
		no.queue_free())
	_muda("cospe")


# ------------------------------------------------------------ o anel, por cima de tudo
func _desenha() -> void:
	if r == null:
		return
	var c: Vector2 = _tela.get_global_transform_with_canvas().affine_inverse() * (dona.get_global_transform_with_canvas().origin)
	var esc: float = dona.get_global_transform_with_canvas().get_scale().x / _tela.get_global_transform_with_canvas().get_scale().x
	c += Vector2(0, -30.0 * esc)
	if passo == "bate":
		var R := _raio()
		var e := absf(R - ALVO)
		var cor := Color("#ffdf70") if e <= PERFEITO else (Color("#9fe8a0") if e <= BOM else Color(0.92, 0.95, 1.0))
		_tela.draw_arc(c, ALVO, 0, TAU, 72, Color(0.05, 0.05, 0.10, 0.34), BOM * 1.1, true)
		_tela.draw_arc(c, ALVO, 0, TAU, 72, Color("#f1d58b") if not _foi else Color("#8a7a58"), 3.0, true)
		if not _foi:
			_tela.draw_arc(c, R, 0, TAU, 96, Color(cor, 0.25), 11.0, true)
			_tela.draw_arc(c, R, 0, TAU, 96, cor, 4.0, true)
		for i in BATIDA.size():
			var q := c + Vector2((i - 1) * 18.0, ALVO + 24.0)
			_tela.draw_circle(q, 5.0, Color(0.05, 0.05, 0.10, 0.7), true, -1.0, true)
			_tela.draw_circle(q, 3.4, Color("#ffdf70") if i < _vez or (i == _vez and _foi) else (Color(1, 1, 1, 0.85) if i == _vez else Color(1, 1, 1, 0.3)), true, -1.0, true)
	var f: Font = dona.main.hud_node.inv.font if dona.main.hud_node.inv else ThemeDB.fallback_font
	for x in _ecos:
		var u: float = x.t / 0.9
		if x.g > 0:
			_tela.draw_arc(c, ALVO + 74.0 * (1.0 - pow(1.0 - u, 2.0)), 0, TAU, 72, Color(x.cor, 0.8 * (1.0 - u)), 5.0 * (1.0 - u) + 0.5, true)
		var tam := 20
		var w := f.get_string_size(x.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p := c + Vector2(-w / 2.0, -ALVO - 18.0 - 26.0 * u)
		_tela.draw_string_outline(f, p, x.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.06, 0.05, 0.08, 0.9 * (1.0 - u * u)))
		_tela.draw_string(f, p, x.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(x.cor, 1.0 - u * u))
