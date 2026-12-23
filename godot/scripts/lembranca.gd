class_name Lembranca
extends Node
# A memória do Jin bebê, na clareira da Catarata: o Jin chega perto do lugar onde foi deixado, o frio volta, a neve
# cobre o chão, o cesto aparece, duas trilhas de pegadas chegam com uma lanterna e o calor leva tudo embora.
# Acontece uma vez (torre._vista.lembranca). Um toque adianta a fala.
const CESTO := Vector2(2230, 1050)            # na arte da sala
const NEVE := Vector2(1660, 600)
const PERTO := 118.0
const FALAS := [["O som da água... eu conheço esse som.", 4.6], ["Era frio. E havia uma luz azul, como agora.", 5.2],
	["Depois, passos na neve. Duas vozes. Mãos quentes.", 8.4], ["Foi aqui.", 2.8], ["Foi aqui que me encontraram.", 5.0]]
const PASSOS := 10                     # de cada pessoa

var cat: Catarata
var ativa := false
var fala := -1
var _t := 0.0                    # tempo na fala
var _g := 0.0                    # tempo da cena
var _entra := 0.0                # 0 agora, 1 na memória
var _cesto_a := 0.0
var _calor := 0.0
var _fim := -1.0
var _lugar := Vector2.ZERO
var _neve: Sprite2D
var _cesto: Node2D
var _peg: Node2D
var _flocos: CPUParticles2D
var _tela: CanvasLayer
var _veu: ColorRect
var _luzes: CanvasLayer
var _lz: Node2D
var _quente: Node2D
var _texto: Label
var _barras: Array = []
var _pes: Array = []
var _neves: Array = []
var _ouvidos := {}
var _abafa: AudioEffectLowPassFilter
var _capim: Array = []
var _faiscas: Node2D             # luzinhas que chamam o Jin antes da cena


func monta() -> void:
	_lugar = Interior.mundo("catarata", CESTO)
	_faiscas = Node2D.new()
	_faiscas.position = _lugar
	_faiscas.z_index = 20
	Torre._soma(_faiscas)
	_faiscas.draw.connect(_desenha_faiscas)
	cat.it._salas.catarata[0].add_child(_faiscas)


func vista() -> bool:
	return cat.it.torre._vista.has("lembranca")


# chamado pela Catarata a cada quadro; devolve true enquanto a cena manda
func update(livre: bool, dt: float) -> bool:
	var p := cat.it.player.global_position
	_faiscas.visible = not ativa and not vista()
	if _faiscas.visible:
		_faiscas.queue_redraw()
	if ativa:
		_anda(dt)
		return true
	if livre and not vista() and ((p - _lugar) * Vector2(1.0, 1.35)).length() < PERTO:
		_comeca()
		return true
	return false


func _comeca() -> void:
	ativa = true
	fala = -1
	_t = 0.0
	_g = 0.0
	_entra = 0.0
	_cesto_a = 0.0
	_calor = 0.0
	_fim = -1.0
	var it := cat.it
	it.player.special = true
	var d := _lugar - it.player.global_position
	it.player.dir = posmod(int(round(d.angle() / (PI / 4.0))) + 2, 8)
	it.main.hud_node.visible = false
	it.main.monsters.gelo.esconde(true)
	var raiz: Node2D = it._salas.catarata[0]
	_neve = Sprite2D.new()
	_neve.texture = load("res://assets/catarata/lembranca_neve.png")
	_neve.centered = false
	_neve.position = Interior.mundo("catarata", NEVE)
	_neve.scale = Vector2(2, 2)
	_neve.z_index = -3
	_neve.modulate.a = 0.0
	raiz.add_child(_neve)
	_peg = Node2D.new()
	_peg.z_index = -2
	_peg.draw.connect(_desenha_pegadas)
	raiz.add_child(_peg)
	_cesto = Node2D.new()
	_cesto.position = _lugar
	it.ysort.add_child(_cesto)
	var so := Sprite2D.new()
	so.texture = it.torre._floco
	so.modulate = Color(0.10, 0.16, 0.30, 0.55)
	so.scale = Vector2(92.0, 26.0) / 16.0
	so.position = Vector2(2, -4)
	_cesto.add_child(so)
	var c := Sprite2D.new()
	c.texture = load("res://assets/catarata/p_cesto.png")
	c.scale = Vector2(0.18, 0.18)
	c.offset = Vector2(0, -c.texture.get_height() / 2.0 + 14.0)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cesto.add_child(c)
	var mo := Sprite2D.new()                 # neve encostada na beira do cesto
	mo.texture = it.torre._floco
	mo.modulate = Color(0.86, 0.92, 1.0, 0.95)
	mo.scale = Vector2(84.0, 17.0) / 16.0
	mo.position = Vector2(0, 1)
	_cesto.add_child(mo)
	_cesto.modulate.a = 0.0
	_flocos = cat._solta(raiz, _lugar + Vector2(0, -190), Vector2(560, 330), 190, 6.0, false, 40)
	_flocos.gravity = Vector2.ZERO
	_flocos.direction = Vector2(0.25, 1)
	_flocos.spread = 14.0
	_flocos.initial_velocity_min = 26.0
	_flocos.initial_velocity_max = 54.0
	_flocos.scale_amount_min = 0.20
	_flocos.scale_amount_max = 0.52
	_flocos.modulate.a = 0.0
	# por cima do mundo: o véu frio e as luzes; por cima de tudo: barras e texto
	var v := CanvasLayer.new()
	v.layer = 3
	add_child(v)
	_veu = ColorRect.new()
	_veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mm := CanvasItemMaterial.new()
	mm.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_veu.material = mm
	_veu.color = Color.WHITE
	v.add_child(_veu)
	_luzes = CanvasLayer.new()
	_luzes.layer = 4
	_luzes.follow_viewport_enabled = true
	add_child(_luzes)
	_lz = Node2D.new()
	Torre._soma(_lz)
	_lz.draw.connect(_desenha_luzes)
	_quente = Node2D.new()               # por baixo da luz: troca o azul por âmbar (só somar deixaria a chama branca)
	_quente.draw.connect(_desenha_quente)
	_luzes.add_child(_quente)
	_luzes.add_child(_lz)
	_tela = CanvasLayer.new()
	_tela.layer = 14
	add_child(_tela)
	_barras = []
	for k in 2:
		var b := ColorRect.new()
		b.color = Color(0.01, 0.015, 0.03)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tela.add_child(b)
		_barras.append(b)
	_texto = Label.new()
	_texto.add_theme_font_override("font", load("res://assets/menu/gaia.woff2"))
	_texto.add_theme_font_size_override("font_size", 21)
	_texto.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	_texto.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.12, 0.9))
	_texto.add_theme_constant_override("outline_size", 7)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.modulate.a = 0.0
	_tela.add_child(_texto)
	_ouvidos = {}
	_pes = []
	for k in 4:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(p)
		_pes.append(p)
	var mu := AudioServer.get_bus_index("Musica")      # a música fica longe, como num sonho
	if mu >= 0:
		_abafa = AudioEffectLowPassFilter.new()
		_abafa.cutoff_hz = 12000.0
		AudioServer.add_bus_effect(mu, _abafa)
	_capim = []
	for i in cat.capim._live:
		_capim.append(cat.capim._live[i])
	for n in it._salas.catarata[1]:
		if n is Sprite2D and absf(n.position.x - _lugar.x) < 340.0 and absf(n.position.y - _lugar.y) < 300.0:
			_capim.append(n)


func _input(e: InputEvent) -> void:
	if ativa and fala >= 0 and _fim < 0.0 and e is InputEventScreenTouch and e.pressed and _t > 1.4 and _t < float(FALAS[fala][1]) - 0.5:
		_t = float(FALAS[fala][1]) - 0.5


func _anda(dt: float) -> void:
	_g += dt
	_t += dt
	var it := cat.it
	it.player.special = true
	var tam := it.get_viewport().get_visible_rect().size
	if fala < 0 and _t > 2.6:
		fala = 0
		_t = 0.0
	elif fala >= 0 and _fim < 0.0 and _t > float(FALAS[fala][1]):
		_t = 0.0
		if fala + 1 < FALAS.size():
			fala += 1
		else:
			_fim = 0.0
	if _fim >= 0.0:
		_fim += dt
	var sai := smoothstep(0.0, 2.8, _fim) if _fim >= 0.0 else 0.0
	_entra = smoothstep(0.0, 2.6, _g) * (1.0 - sai)
	_cesto_a = move_toward(_cesto_a, (1.0 if fala >= 1 or (fala == 0 and _t > 2.2) else 0.0) * (1.0 if _fim < 0.6 else 0.0), dt / 1.4)
	_calor = move_toward(_calor, 1.0 if fala >= 3 and _fim < 0.0 else 0.0, dt / (1.8 if _fim < 0.0 else 2.4))
	_neve.modulate.a = _entra
	_flocos.modulate = Color(1.5, 1.5, 1.5, _entra)
	_cesto.modulate.a = _cesto_a
	_peg.modulate.a = _entra
	_peg.queue_redraw()
	_lz.queue_redraw()
	_quente.queue_redraw()
	for n in _capim:
		if is_instance_valid(n):
			n.visible = _entra < 0.35
	var nt := float(it.solar.state.get("nightness", 0.0)) if Solar.lighting else 0.0
	var frio := Color(0.36, 0.47, 0.78).lerp(Color(0.78, 0.86, 1.0), nt)
	_veu.color = Color.WHITE.lerp(frio.lerp(Color(0.78, 0.60, 0.44).lerp(Color(1, 0.92, 0.82), nt), _calor * 0.85), _entra)
	it.player.modulate = Color.WHITE.lerp(Color(0.80, 0.90, 1.0, 0.62), _entra)            # quem lembra não está lá
	it.player.cam_extra = (_lugar + Vector2(0, -34) - it.player.global_position) * _entra * 0.8
	for k in 2:
		_barras[k].size = Vector2(tam.x + 4, 40.0 * _entra)
		_barras[k].position = Vector2(-2, 0.0 if k == 0 else tam.y - 40.0 * _entra)
	_texto.size = Vector2(minf(620.0, tam.x * 0.84), 60)
	_texto.position = Vector2((tam.x - _texto.size.x) * 0.5, tam.y - 40.0 - 66.0)
	if fala >= 0 and _fim < 0.0:
		_texto.text = FALAS[fala][0]
		_texto.modulate.a = smoothstep(0.0, 0.9, _t) * (1.0 - smoothstep(float(FALAS[fala][1]) - 0.55, float(FALAS[fala][1]) - 0.05, _t))
	else:
		_texto.modulate.a = 0.0
	if _abafa:
		_abafa.cutoff_hz = lerpf(12000.0, 900.0, pow(_entra, 0.5))
	if fala == 2 and _fim < 0.0:
		for i in PASSOS * 2:
			if _t >= _hora(i) and not _ouvidos.has(i):
				_ouvidos[i] = true
				_som_passo(i)
	if _fim > 3.0:
		_termina()


# quando cada pegada aparece: duas pessoas, cada uma no seu passo, nunca juntas como máquina
func _hora(i: int) -> float:
	var k := i / 2
	if i % 2 == 0:
		return 0.5 + k * 0.64 + 0.045 * sin(k * 2.7)
	return 0.86 + k * 0.67 + 0.05 * sin(k * 1.9 + 1.0)


func _tem(i: int) -> bool:
	if fala < 2:
		return false
	return fala > 2 or _fim >= 0.0 or _t >= _hora(i)


func _som_passo(i: int) -> void:         # vem de longe e chega perto; a segunda pessoa pisa mais leve
	var k := float(i / 2) / float(PASSOS - 1)
	if _neves.is_empty():
		for f in JSON.parse_string(FileAccess.get_file_as_string("res://data/passos.json")).neve:
			_neves.append(load("res://assets/sfx/passos/" + f))
		_neves.shuffle()
	var p: AudioStreamPlayer = _pes[i % _pes.size()]
	p.stream = _neves[i % _neves.size()]
	p.pitch_scale = (0.94 if i % 2 == 0 else 1.10) * randf_range(0.96, 1.04)
	p.volume_db = lerpf(-17.0, -5.0, k) - (0.0 if i % 2 == 0 else 3.0) + randf_range(-1.0, 1.0)
	p.play()


func _pegada(i: int) -> Vector2:
	var quem := i % 2
	var k := float(i / 2) / float(PASSOS - 1)
	var lado := (1.0 if (i / 2) % 2 == 0 else -1.0) * 6.0
	var de := Vector2(-66, 262) if quem == 0 else Vector2(-14, 280)
	var ate := Vector2(-26, 30) if quem == 0 else Vector2(24, 32)
	return _lugar + de.lerp(ate, k) + Vector2(lado + 9.0 * sin(k * 3.0 + quem), 0)


func _desenha_pegadas() -> void:
	for i in PASSOS * 2:
		if not _tem(i):
			continue
		var p := _pegada(i)
		_peg.draw_set_transform(p, 0.10, Vector2(1, 1))
		_peg.draw_circle(Vector2(0, 1.5), 5.4, Color(1, 1, 1, 0.55))
		_peg.draw_set_transform(p, 0.10, Vector2(0.66, 1.0))
		_peg.draw_circle(Vector2.ZERO, 6.2, Color(0.42, 0.54, 0.78, 0.85))
		_peg.draw_circle(Vector2(0, 7.0), 4.2, Color(0.42, 0.54, 0.78, 0.85))
	_peg.draw_set_transform(Vector2.ZERO)


func _bola(c: Vector2, rx: float, ry: float, cor: Color) -> void:
	_lz.draw_texture_rect(cat.it.torre._clara, Rect2(c - Vector2(rx, ry), Vector2(rx, ry) * 2.0), false, cor)


func _lanterna() -> Vector2:
	var k := clampf((_t - 0.5) / (PASSOS * 0.67), 0.0, 1.0) if fala == 2 else 1.0
	return _lugar + Vector2(-40, 290).lerp(Vector2(4, 4), k) + Vector2(5.0 * sin(_g * 3.4), -58 + 2.5 * sin(_g * 6.8))


func _desenha_quente() -> void:
	var tx: Texture2D = cat.it.torre._clara
	var res := 0.5 + 0.5 * sin(_g * 2.1)
	var bs := [[_lugar + Vector2(2, -34), 40.0, 24.0, (0.40 + 0.2 * res) * _cesto_a * _entra]]
	if fala >= 2:
		var f := _entra * smoothstep(0.0, 1.2, _t if fala == 2 else 9.0) * (1.0 - _calor)
		bs.append([_lanterna() + Vector2(0, 46), 200.0, 108.0, 0.75 * f])
		bs.append([_lanterna(), 46.0, 46.0, 0.80 * f])
	for b in bs:
		var q := Vector2(b[1], b[2])
		_quente.draw_texture_rect(tx, Rect2(b[0] - q, q * 2.0), false, Color(0.66, 0.27, 0.06, b[3]))


func _desenha_luzes() -> void:
	var a := _entra
	if a <= 0.01:
		return
	# a luz azul dos cristais no cesto
	var pul := 0.86 + 0.14 * sin(_g * 1.35)
	_bola(_lugar + Vector2(0, -20), 210, 120, Color(0.35, 0.62, 1.0, 0.34 * a * pul * (1.0 - _calor)))
	# alguém respira debaixo da manta
	var res := 0.5 + 0.5 * sin(_g * 2.1)
	_bola(_lugar + Vector2(2, -34), 34 + 3 * res, 20 + 2 * res, Color(1.0, 0.56, 0.16, (0.30 + 0.20 * res) * _cesto_a * a))
	# a lanterna de quem chega
	if fala >= 2:
		var lan := _lanterna()
		var f := a * smoothstep(0.0, 1.2, _t if fala == 2 else 9.0) * (0.92 + 0.08 * sin(_g * 9.0))
		_bola(lan + Vector2(0, 50), 190, 96, Color(1.0, 0.42, 0.08, 0.45 * f))
		_bola(lan, 60, 60, Color(1.0, 0.42, 0.06, 0.70 * f))
		_bola(lan, 15, 15, Color(1.0, 0.74, 0.42, 1.0 * f))
	if _calor > 0.01:
		_bola(_lugar + Vector2(0, -26), 420.0 * _calor, 260.0 * _calor, Color(1.0, 0.60, 0.26, 0.42 * _calor * a))
		_bola(_lugar + Vector2(0, -30), 130, 90, Color(1.0, 0.80, 0.50, 0.30 * _calor * a))
		for j in 26:                      # o calor sobe em luzinhas
			var ph := fposmod(_g * (0.16 + 0.05 * (j % 4)) + j * 0.377, 1.0)
			var q := _lugar + Vector2(sin(j * 2.4 + _g * 0.7) * (24.0 + 7.0 * j), -12.0 - ph * 190.0)
			_bola(q, 5.5, 5.5, Color(1.0, 0.86, 0.5, sin(ph * PI) * 0.9 * _calor * a))


func _desenha_faiscas() -> void:
	var tm := cat.t
	var tx: Texture2D = cat.it.torre._clara
	for j in 9:
		var ph := fposmod(tm * (0.13 + 0.03 * (j % 3)) + j * 0.61, 1.0)
		var q := Vector2(sin(j * 2.1 + tm * 0.5) * (12.0 + 5.0 * j), -4.0 - ph * 62.0)
		var r := 3.6 + 1.4 * sin(j * 1.7)
		_faiscas.draw_texture_rect(tx, Rect2(q - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.72, 0.90, 1.0, sin(ph * PI) * 0.85))
	var s := 0.20 + 0.08 * sin(tm * 1.6)
	_faiscas.draw_texture_rect(tx, Rect2(-54, -22, 108, 44), false, Color(0.55, 0.82, 1.0, s))


func _termina() -> void:
	ativa = false
	var it := cat.it
	for n in [_neve, _peg, _cesto, _flocos, _veu.get_parent(), _luzes, _tela] + _pes:
		n.queue_free()
	for n in _capim:
		if is_instance_valid(n):
			n.visible = true
	_capim = []
	_solta_musica()
	it.player.modulate = Color.WHITE
	it.player.cam_extra = Vector2.ZERO
	it.player.special = false
	it.main.hud_node.visible = true
	it.main.monsters.gelo.esconde(false)
	it.torre._vista["lembranca"] = true
	it.torre._grava()


func _solta_musica() -> void:
	var mu := AudioServer.get_bus_index("Musica")
	if mu >= 0 and _abafa:
		for k in range(AudioServer.get_bus_effect_count(mu) - 1, -1, -1):
			if AudioServer.get_bus_effect(mu, k) == _abafa:
				AudioServer.remove_bus_effect(mu, k)
	_abafa = null


func _exit_tree() -> void:          # saiu do jogo no meio da cena: a música volta ao normal
	_solta_musica()
