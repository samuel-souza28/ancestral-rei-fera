# HUD do protótipo: analógico de runas e botão de correr da v508, medidor de FPS e troca de qualidade.
extends CanvasLayer

const STICK_SIZE := 122.0
const NUB_SIZE := 52.0
const NUB_RANGE := 37.0
const RUN_SIZE := 66.0
const LADO := {"magic": 66.0, "run": 45.0, "jump": 45.0}     # o ataque grande no canto do polegar; correr e pular pequenos, ao lado e em cima dele
const APAGADO := 0.55

var stick_vector := Vector2.ZERO
var run_held := false

var _root: Control
var _stick: TextureRect
var _nub: TextureRect
var _run: TextureRect
var _run_tex: Texture2D
var _run_press_tex: Texture2D
var _label: Label
var _quality: Button
var _fps_panel: PanelContainer
var debug_on := false
var _stick_id := -1
var _run_id := -1
var _btn := {}                   # id -> TextureRect
var _btn_id := {"magic": -1, "jump": -1}
var jump_requested := false
var magic_held := false
signal action_pressed(id: String)
signal action_released(id: String)
var _sharp := true
var jin: Node2D
var vitals: Vitals
var top: HudTop
var skills: SkillBar
var anc_btn = null             # botões das Ancestrais
var _anc_id := -1
var feral: Feral
var _sk_id := -1
var solar: Solar
var main: Node
var game: Node
var loot: Loot
var levels: Levels
var inv: InvUi
var train: LoboTrain
var _train_btn: Button
var _train_bar: Control
var _bag_btn: TextureButton
var _dia_btn: TextureButton                    # diário das missões
var _albi_btn: TextureButton
var talk: TalkUi
var pocoes: PocaoBar
var _drag_btn: Button

var _acc := 0.0
var _frames := 0
var _deltas: Array[float] = []  # últimos 5 s
var _deltas_t := 0.0


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# hudV438 da v508: toda a interface na fonte Gaia Âmbar
	var th := Theme.new()
	th.default_font = load("res://assets/menu/gaia.woff2")
	_root.theme = th
	add_child(_root)
	if vitals == null:
		vitals = Vitals.new()
	vitals.name = "Vitals"
	add_child(vitals)
	skills = SkillBar.new()
	skills.name = "SkillBar"
	skills.feral = feral
	skills.vitals = vitals
	skills.player = jin
	_root.add_child(skills)
	anc_btn = load("res://scripts/ancestral_btn.gd").new()
	anc_btn.name = "AncestralBtn"
	anc_btn.hud = self
	_root.add_child(anc_btn)
	top = HudTop.new()
	top.name = "Top"
	top.on_vitals = func(): if ensure_inv(): inv.open_atr()
	top.vitals = vitals
	top.solar = solar
	top.main = main
	_root.add_child(top)

	_stick = TextureRect.new()
	_stick.texture = load("res://assets/ui/stick.webp")
	_stick.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stick.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stick.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(_stick, Vector2(0, 1), Vector2(18, -STICK_SIZE - 16), Vector2(STICK_SIZE, STICK_SIZE))
	_stick.modulate.a = APAGADO
	_root.add_child(_stick)

	_nub = TextureRect.new()
	_nub.texture = load("res://assets/ui/nub.webp")
	_nub.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_nub.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_nub.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_nub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nub.size = Vector2(NUB_SIZE, NUB_SIZE)
	_stick.add_child(_nub)
	_place_nub()

	# botões de ação em arco (hudV437js da v508): MAGIA, PULAR e CORRER, 66 px, mesmas margens do analógico
	for id in ["magic", "jump", "run"]:
		var b := TextureRect.new()
		b.texture = load("res://assets/hud/btn_%s.png" % id)
		b.set_meta("tex", b.texture)
		b.set_meta("tex_press", load("res://assets/hud/btn_%s_press.png" % id))
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.size = Vector2(LADO[id], LADO[id])
		b.pivot_offset = b.size / 2.0
		b.modulate.a = APAGADO
		_root.add_child(b)
		_btn[id] = b
	_run = _btn.run
	get_viewport().size_changed.connect(_lay_actions)
	_lay_actions()
	# mochila (v463/v466): espelha a engrenagem, no canto direito
	_bag_btn = TextureButton.new()
	_bag_btn.texture_normal = load("res://assets/ui/inv/bag.png")
	_bag_btn.ignore_texture_size = true
	_bag_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_bag_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bag_btn.focus_mode = Control.FOCUS_NONE
	_alinha(_bag_btn, 0, 0.927, Vector2(0, -0.005))
	_bag_btn.pressed.connect(func(): if ensure_inv(): inv.toggle_bag())
	_root.add_child(_bag_btn)
	_dia_btn = TextureButton.new()
	_dia_btn.texture_normal = load("res://assets/missoes/insignia.png")
	_dia_btn.ignore_texture_size = true
	_dia_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_dia_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_dia_btn.focus_mode = Control.FOCUS_NONE
	_alinha(_dia_btn, 1, 0.944, Vector2(-0.003, 0.003))
	_dia_btn.pressed.connect(func(): if main and main.missoes: main.missoes.abre("diario"))
	_dia_btn.draw.connect(_desenha_diario)
	_root.add_child(_dia_btn)
	_albi_btn = TextureButton.new()                    # a companheira; só aparece depois do resgate
	_albi_btn.texture_normal = load("res://assets/albi/icone.png")
	_albi_btn.ignore_texture_size = true
	_albi_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_albi_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_albi_btn.focus_mode = Control.FOCUS_NONE
	_albi_btn.visible = false
	_alinha(_albi_btn, 2, 1.0, Vector2.ZERO)
	_albi_btn.pressed.connect(func(): if main and main.albi and ensure_inv(): inv.open_albi(main.albi))
	_albi_btn.draw.connect(func():                     # bolinha: há ponto para gastar
		if main and main.albi and main.albi.hab.pontos() > 0:
			_albi_btn.draw_circle(Vector2(31, 3), 5.5, Color("#2a1608"), true, -1.0, true)
			_albi_btn.draw_circle(Vector2(31, 3), 4.0, Color("#ffcf5c"), true, -1.0, true))
	_root.add_child(_albi_btn)
	ensure_inv()
	_build_train()
	pocoes = PocaoBar.new()
	pocoes.name = "Pocoes"
	pocoes.loot = loot
	_root.add_child(pocoes)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.55)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(10, 8)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = debug_on       # só aparece com DBG ligado na engrenagem
	panel.position = Vector2(120, 8)
	_fps_panel = panel
	_root.add_child(panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color(1, 0.95, 0.75))
	_label.text = "FPS --"
	panel.add_child(_label)

	_quality = Button.new()
	_quality.add_theme_font_size_override("font_size", 13)
	_anchor(_quality, Vector2(1, 0), Vector2(-160, 8), Vector2(150, 30))
	_quality.focus_mode = Control.FOCUS_NONE
	_quality.pressed.connect(_toggle_quality)
	_quality.visible = false       # a qualidade agora fica na engrenagem (Qualidade pixels)
	_root.add_child(_quality)
	_update_quality_text()
	talk = TalkUi.new()
	talk.name = "TalkUi"
	talk.main = main
	talk.hud = self
	_root.add_child(talk)
	_drag_btn = talk._btn.duplicate(0)
	_drag_btn.name = "DragaoBtn"
	_drag_btn.text = "A Prova do Dragão"
	_drag_btn.visible = false
	_drag_btn.pressed.connect(func(): Dragao.current.chama())
	_root.add_child(_drag_btn)


# trainUI da v508: botão TREINAR com o Lobo (direita, 34% da altura) e a barra de fôlego (topo, 92 px)
func _build_train() -> void:
	_train_btn = Button.new()
	_train_btn.text = "TREINAR com o Lobo"
	_train_btn.focus_mode = Control.FOCUS_NONE
	_train_btn.add_theme_font_size_override("font_size", 14)
	_train_btn.add_theme_color_override("font_color", Color("#fff6d9"))
	_train_btn.add_theme_color_override("font_pressed_color", Color("#fff6d9"))
	_train_btn.add_theme_color_override("font_hover_color", Color("#fff6d9"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(42 / 255.0, 26 / 255.0, 10 / 255.0, 0.93)
	sb.border_color = Color("#e9b54a")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.67)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 8)
	for k in ["normal", "hover", "pressed", "focus"]:
		_train_btn.add_theme_stylebox_override(k, sb)
	_train_btn.visible = false
	_train_btn.pressed.connect(func(): if train: train.requested = true)
	_root.add_child(_train_btn)
	_train_bar = Control.new()
	_train_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_train_bar.visible = false
	_train_bar.draw.connect(_draw_train_bar)
	_root.add_child(_train_bar)


func _draw_train_bar() -> void:
	var c := _train_bar
	var r := Rect2(Vector2.ZERO, c.size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(14 / 255.0, 20 / 255.0, 36 / 255.0, 0.82)
	sb.border_color = Color(233 / 255.0, 196 / 255.0, 106 / 255.0, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	c.draw_style_box(sb, r)
	var f: Font = _root.get_theme_default_font()
	var lbl := "Treino livre com o Lobo de Âmbar · fôlego de Jin" if train.spar else "Treino com o Lobo de Âmbar · fôlego de Jin"
	c.draw_string(f, Vector2(10, 6 + 11), lbl, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 20, 11, Color("#f6ecd0"))
	var tr := Rect2(10, 6 + 14 + 4, r.size.x - 20, 8)
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color(1, 1, 1, 0.13)
	tb.set_corner_radius_all(6)
	c.draw_style_box(tb, tr)
	var w := tr.size.x * train.stamina()
	if w > 1.0:
		var n := 16
		for i in n:
			var x0 := tr.position.x + w * i / n
			var x1 := tr.position.x + w * (i + 1) / n
			var col := Color("#d9542b").lerp(Color("#ffc46b"), (i + 0.5) / n)
			c.draw_rect(Rect2(x0, tr.position.y + (1 if i == 0 or i == n - 1 else 0), x1 - x0 + 0.5, tr.size.y - (2 if i == 0 or i == n - 1 else 0)), col)


func _update_train() -> void:
	if train == null or _train_btn == null:
		return
	var vs := get_viewport().get_visible_rect().size
	var can: bool = train.can_start() and not (Dragao.current and Dragao.current.ativo()) and not (inv and inv.is_open()) and not (talk and (talk.open or talk.news_open()))
	if _train_btn.visible != can:
		_train_btn.visible = can
	if can:
		_train_btn.reset_size()
		_train_btn.position = Vector2(vs.x - 14.0 - _train_btn.size.x, roundf(vs.y * 0.34))
	var show := train.state == "fight" or train.state == "final"
	_train_bar.visible = show
	if show:
		var w := minf(360.0, vs.x * 0.7)
		_train_bar.size = Vector2(w, 6 + 14 + 4 + 8 + 6)
		_train_bar.position = Vector2((vs.x - w) / 2.0, 92)
		_train_bar.queue_redraw()


func ensure_inv() -> bool:
	if inv == null and loot != null and is_inside_tree():
		inv = InvUi.new()
		inv.name = "InvUi"
		inv.loot = loot
		inv.levels = levels
		inv.vitals = vitals
		inv.player = jin
		add_child(inv)
	return inv != null


func set_debug(on: bool) -> void:
	debug_on = on
	if _fps_panel:
		_fps_panel.visible = on


func _anchor(c: Control, a: Vector2, off: Vector2, sz: Vector2) -> void:
	# prende o controle a um canto da tela (a = canto, off = deslocamento do canto, sz = tamanho)
	c.anchor_left = a.x
	c.anchor_right = a.x
	c.anchor_top = a.y
	c.anchor_bottom = a.y
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.x + sz.x
	c.offset_bottom = off.y + sz.y


func _toggle_quality() -> void:
	if game:
		game.set_quality((int(game.quality) + 1) % 3)
	else:
		_sharp = not _sharp
		var w := get_tree().root
		w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if _sharp else Window.CONTENT_SCALE_MODE_VIEWPORT
	_update_quality_text()
	_deltas.clear()
	_deltas_t = 0.0


func _update_quality_text() -> void:
	if game:
		_quality.text = "Qualidade: " + game.quality_name()
	else:
		_quality.text = "Qualidade: Nítida" if _sharp else "Qualidade: Leve"


func _place_nub() -> void:
	var c := Vector2(STICK_SIZE, STICK_SIZE) / 2.0
	_nub.position = c - Vector2(NUB_SIZE, NUB_SIZE) / 2.0 + stick_vector * NUB_RANGE


func _stick_hit(p: Vector2) -> bool:
	return _stick.get_global_rect().grow(36).has_point(p)


func _run_hit(p: Vector2) -> bool:
	return _hit("run", p)


func _hit(id: String, p: Vector2) -> bool:
	var b: Control = _btn[id]
	return b.visible and b.get_global_rect().get_center().distance_to(p) <= b.size.x * 0.5 + 5.0


# leque no canto do polegar (2.1.2): o ataque no canto, correr e pular encostados nele e os poderes em volta, em anéis (skill_bar.gd e ancestral_btn.gd)
func _lay_actions() -> void:
	var vs := get_viewport().get_visible_rect().size
	var c := vs - Vector2(18.0 + 33.0, 12.0 + 33.0)
	if skills:
		skills.center = c
	var lug := {"magic": c, "run": c + Vector2(-58.0, 7.0), "jump": c + Vector2(5.0, -58.0)}
	for id in lug:
		_btn[id].position = lug[id] - _btn[id].size / 2.0


func _press_btn(id: String, on: bool) -> void:
	var b: TextureRect = _btn[id]
	b.texture = b.get_meta("tex_press") if on else b.get_meta("tex")
	b.modulate.a = 1.0 if on else APAGADO
	b.scale = Vector2(0.95, 0.95) if on else Vector2.ONE


# o botão de ataque vira o balão de conversa: sempre na cidade, e em qualquer lugar quando há alguém por perto
var conversa := false                          # estou na cidade
var icone_acao := ""                           # "rede" ou "vara": o que o balão vira perto de um inseto ou da água
var _nome_btn := "magic"
var balao := false                             # o que o botão mostra agora
func modo_conversa(on: bool) -> void:
	conversa = on
	if on and main and main.get("fire"):
		main.fire.guarda()
	_troca_balao(on)


func _troca_balao(on: bool) -> void:
	var nome := (icone_acao if icone_acao != "" else "talk") if on else "magic"
	if balao == on and nome == _nome_btn:
		return
	balao = on
	_nome_btn = nome
	var b: TextureRect = _btn.magic
	b.set_meta("tex", load("res://assets/hud/btn_%s.png" % nome))
	b.set_meta("tex_press", load("res://assets/hud/btn_%s_press.png" % nome))
	_btn_id.magic = -1
	magic_held = false
	_press_btn("magic", false)


# com quem dá para falar agora: "" ninguém, "fala" conversa aberta, "gente" cidade e lojas, "coruja", "jupiter"
func com_quem() -> String:
	if talk and talk.open:
		return "fala"
	if main and main.get("captura") and main.captura.ocupado():
		return "captura"
	if not (main and main.get("torre") and main.torre and main.torre.interior):
		return ""
	if main.missoes and main.missoes.perto() and (talk == null or talk.placa_perto() < 0 or talk.placa_longe(talk.placa_perto()) > 62.0):
		return "missao"
	var pc = main.torre.interior.alguem_perto()
	var pl: int = talk.placa_perto() if talk else -1
	if pl >= 0 and (pc == null or talk.placa_longe(pl) < 62.0):      # encostado na placa, ela vem antes de quem passa
		return "placa"
	if pc != null:
		return "jukebox" if str(pc.nome) == "jukebox" else "gente"
	if main.torre.interior.perto_coruja() and visible and not talk._panels_open():
		return "coruja"
	if talk and talk.perto:
		return "jupiter"
	return "captura" if main.get("captura") and main.captura.perto() else ""


func toca_balao() -> void:
	match com_quem():
		"fala":
			talk.next_line()
		"gente":
			var qm = main.torre.interior.alguem_perto()
			if qm != null and qm.has("minerio"):                   # "Albi, come esse!"
				main.albi.mina.vai(main.torre.interior.gruta.minerios, qm.minerio)
				return
			if qm != null and qm.has("obra"):                      # fornalha, bigorna e altar
				if ensure_inv():
					inv.open_obra(qm.obra, main.torre.interior.gruta.campo.forja)
				return
			main.torre.interior.conversa()
			if qm != null and str(qm.nome) == "aurelio" and main.torre.interior.sala == "loja" and ensure_inv():      # o banqueiro abre o balcão
				if _toast:
					_toast.visible = false
				inv.open_banco()
		"coruja":
			if ensure_inv():
				inv.open_loja()
		"jukebox":
			if ensure_inv():
				inv.open_juke()
		"placa":
			talk.le_placa()
		"missao":
			main.missoes.age()
		"captura":
			main.captura.toque()
		"jupiter":
			if main.missoes and main.missoes.fala_jupiter():
				return
			talk.start()


# com alguém por perto o balão acende e respira; quem está carregando a magia só troca depois de soltar
func _ve_conversa() -> void:
	if _btn_id.magic >= 0:
		return
	var cq := com_quem()
	var tem := cq != ""
	icone_acao = main.captura.icone() if cq == "captura" else ("musica" if cq == "jukebox" else "")
	_troca_balao(conversa or tem)
	if not balao:
		return
	var b: TextureRect = _btn.magic
	b.texture = b.get_meta("tex_press") if tem else b.get_meta("tex")
	b.modulate.a = move_toward(b.modulate.a, 1.0 if tem else APAGADO, 0.06)
	b.scale = Vector2.ONE * (1.0 + (0.035 * sin(Time.get_ticks_msec() * 0.005) + 0.03 if tem else 0.0))


func _stick_move(p: Vector2) -> void:
	var r := _stick.get_global_rect()
	var d := p - r.get_center()
	var m := minf(NUB_RANGE, d.length())
	stick_vector = Vector2.ZERO if d.length() < 0.001 else d.normalized() * m / NUB_RANGE
	_place_nub()


var toque_na_cena: Callable    # cenas sem interface (chegada à Torre): um toque em qualquer lugar pula
func _input(event: InputEvent) -> void:
	if not visible and toque_na_cena.is_valid() and event is InputEventScreenTouch and event.pressed and not (game and game.get("menus") and game.menus.panel_open()):
		if toque_na_cena.call():
			get_viewport().set_input_as_handled()
			return
	if not visible or (game and game.get("menus") and game.menus.panel_open()) or (top and top.map_open()) or (inv and inv.is_open()):
		if event is InputEventScreenTouch and not event.pressed:
			_release(event.index)
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed and talk and talk.takes(e.position):
			return
		if e.pressed and _drag_btn and _drag_btn.visible and _drag_btn.get_global_rect().has_point(e.position):
			return
		if e.pressed and pocoes and pocoes.acerta(e.position) != "":
			pocoes.aperta(pocoes.acerta(e.position), self)
			get_viewport().set_input_as_handled()
			return
		if e.pressed:
			if _stick_id < 0 and _stick_hit(e.position):
				_stick_id = e.index
				_stick.modulate.a = 1.0
				_stick_move(e.position)
				get_viewport().set_input_as_handled()
			elif _anc_id < 0 and anc_btn and anc_btn.toque(e.position) != "":
				_anc_id = e.index
				anc_btn.aperta(anc_btn.toque(e.position))
				get_viewport().set_input_as_handled()
			elif _sk_id < 0 and skills and skills.hit(e.position) != "":
				_sk_id = e.index
				var k := skills.hit(e.position)
				skills.press(k, true)
				if feral:
					feral.request = k
				get_viewport().set_input_as_handled()
			elif _run_id < 0 and _run_hit(e.position):
				_run_id = e.index
				run_held = true
				_press_btn("run", true)
				get_viewport().set_input_as_handled()
			else:
				for id in ["magic", "jump"]:
					if _btn_id[id] < 0 and _hit(id, e.position):
						_btn_id[id] = e.index
						_press_btn(id, true)
						if id == "jump":
							jump_requested = true
						elif not balao:
							magic_held = true
						if id == "magic" and balao:
							toca_balao()
						else:
							action_pressed.emit(id)
						get_viewport().set_input_as_handled()
						break
		else:
			_release(e.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_id:
			_stick_move(d.position)
			get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.keycode == KEY_T and train:
		train.requested = true
	if k and k.pressed and not k.echo and feral and feral.feral:
		var i := k.keycode - KEY_1
		if i >= 0 and i < 5:
			feral.request = Feral.ORDER[i]


func _release(index: int) -> void:
	if index == _anc_id:
		_anc_id = -1
		anc_btn.aperta("")
	if index == _sk_id:
		_sk_id = -1
		if skills:
			skills.press("", false)
	if index == _stick_id:
		_stick_id = -1
		stick_vector = Vector2.ZERO
		_stick.modulate.a = APAGADO
		_place_nub()
	if index == _run_id:
		_run_id = -1
		run_held = false
		_press_btn("run", false)
	for id in ["magic", "jump"]:
		if index == _btn_id[id]:
			_btn_id[id] = -1
			_press_btn(id, false)
			if id == "magic":
				magic_held = false
			action_released.emit(id)


# loboToast: aviso no alto da tela por 5,2 s
func _ve_prova() -> void:
	var dr: bool = Dragao.current != null and visible and Dragao.current.pode() and not talk._panels_open()
	if _drag_btn.visible != dr:
		_drag_btn.visible = dr
	if dr:
		_drag_btn.reset_size()
		var v2 := get_viewport().get_visible_rect().size
		_drag_btn.position = Vector2(v2.x - 14.0 - _drag_btn.size.x, roundf(v2.y * (0.22 if _train_btn.visible else 0.34)))


var _toast: Label
var _toast_t := 0.0
# faixa livre embaixo, entre o analógico e os botões (ou a barra de habilidades): lugar de todas as falas. x = meio, y = largura
func faixa() -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	var a := _stick.get_global_rect().end.x + 10.0
	var b: float = _btn.run.position.x - 10.0
	if skills and skills.shown():
		b = minf(b, skills.center.x - 178.0)
	if b - a < 250.0:                          # tela em pé
		return Vector2(vs.x / 2.0, minf(560.0, vs.x * 0.86))
	return Vector2((a + b) / 2.0, minf(560.0, b - a))


func toast(text: String, alto := false) -> void:   # alto: aviso de combate, logo abaixo do medalhão; o resto fica embaixo
	# #loboToast da v508: embaixo (bottom 22%), até min(560, 86vw), fundo azul-noite e borda dourada, 14 px
	if _toast == null:
		_toast = Label.new()
		_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_toast.add_theme_font_size_override("font_size", 14)
		_toast.add_theme_color_override("font_color", Color("#f6ecd0"))
		_toast.add_theme_constant_override("line_spacing", 1)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(14 / 255.0, 20 / 255.0, 36 / 255.0, 0.85)
		sb.border_color = Color(233 / 255.0, 196 / 255.0, 106 / 255.0, 0.55)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		sb.shadow_color = Color(0, 0, 0, 0.53)
		sb.shadow_size = 12
		sb.shadow_offset = Vector2(0, 6)
		_toast.add_theme_stylebox_override("normal", sb)
		_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_toast)
	var vs := get_viewport().get_visible_rect().size
	_toast.text = text
	var f: Font = _root.get_theme_default_font()
	var fx := Vector2(vs.x / 2.0, minf(560.0, vs.x * 0.86)) if alto else faixa()
	var maxw := fx.y
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 32.0 + 2.0
	var w := minf(maxw, tw)
	var th := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, w - 32.0, 14).y + 20.0 + 2.0
	_toast.custom_minimum_size = Vector2(w, th)
	_toast.size = Vector2(w, th)
	_toast_wh = Vector2(w, th)
	_toast_y = vs.y * 0.225 if alto else vs.y * 0.965 - th
	_toast.position = Vector2(roundf(fx.x - w / 2.0), _toast_y + 8.0)
	_toast.visible = true
	_toast.modulate.a = 0.0
	_toast_t = 5.2


var _toast_y := 0.0
var _toast_wh := Vector2.ZERO


# ícones do alto, à direita: todos com 33 de altura visível, na mesma linha da engrenagem e a 48 um do outro.
# cheio = quanto da imagem o desenho ocupa na altura; fora = quanto o meio do desenho foge do meio da imagem
func _alinha(b: TextureButton, k: int, cheio: float, fora: Vector2) -> void:
	var l := 33.0 / cheio
	_anchor(b, Vector2(1, 0), Vector2(-88.0 - 48.0 * k, 27.0) - Vector2(l, l) * (Vector2(0.5, 0.5) + fora), Vector2(l, l))


# na luta, o que não serve para lutar fica quase transparente e devolve a visão; volta inteiro quando o perigo passa
var _calma := 1.0
func _recolhe(dt: float) -> void:
	var a := 0.38 if skills and skills.ativo() else 1.0
	_calma = move_toward(_calma, a, dt * 2.5)
	for b in [_bag_btn, _dia_btn, _albi_btn]:
		if b:
			b.modulate.a = _calma
	if game and game.get("menus") and game.menus.get("_gear"):
		game.menus._gear.modulate.a = _calma
	if top:
		top.ceu(_calma)


var _sk_shown := false
# o progresso aparece ao lado da insígnia por três segundos; o ponto dourado avisa que há missão pronta
func _desenha_diario() -> void:
	var ms: Node = main.missoes if main else null
	if ms == null:
		return
	for a in ms.ativas:
		if ms.pronta(a):
			_dia_btn.draw_circle(Vector2(31, 5), 5.5, Color("#2a1608"), true, -1.0, true)
			_dia_btn.draw_circle(Vector2(31, 5), 4.0, Color("#ffcf5c"), true, -1.0, true)
			break
	var av: Dictionary = ms._aviso
	if av.is_empty() or ms.t - float(av.t) > 3.0:
		return
	var q: float = ms.t - float(av.t)
	var al := smoothstep(0.0, 0.2, q) * (1.0 - smoothstep(2.5, 3.0, q))
	var f: Font = _root.get_theme_default_font()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.075, 0.055, 0.88 * al)
	sb.border_color = Color(Color("#c99a3c"), 0.7 * al)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	_dia_btn.draw_style_box(sb, Rect2(-22, 40, 78, 30))
	_dia_btn.draw_texture_rect(ms.icone(av.ic), Rect2(-17, 42, 26, 26), false, Color(1, 1, 1, al))
	_dia_btn.draw_string(f, Vector2(14, 60), av.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Color("#a9e08a") if av.ok else Color("#fff6d9"), al))


func _process(dt: float) -> void:
	if _dia_btn:
		_dia_btn.queue_redraw()
	if _albi_btn:
		_albi_btn.visible = main != null and main.albi != null and main.albi.tem
		_albi_btn.queue_redraw()
	_update_train()
	_ve_conversa()
	_recolhe(dt)
	if talk:
		talk.update()
	_ve_prova()
	if _toast_t > 0.0 or (_toast and _toast.visible):
		_toast_t -= dt
		# entra e sai em 0,8 s (opacidade e 8 px para cima)
		var on := _toast_t > 0.0
		var a := clampf(_toast.modulate.a + (dt / 0.8 if on else -dt / 0.8), 0.0, 1.0)
		_toast.modulate.a = a
		if _toast.size != _toast_wh:   # o Label com quebra de linha só acerta a altura depois do 1º quadro
			_toast.size = _toast_wh
		_toast.position.y = _toast_y + 8.0 * (1.0 - a)
		if not on and a <= 0.0:
			_toast.visible = false
	if skills and skills.shown() != _sk_shown:
		_sk_shown = skills.shown()
		_lay_actions()
	_deltas.append(dt)
	_deltas_t += dt
	while _deltas_t > 5.0 and _deltas.size() > 1:
		_deltas_t -= _deltas.pop_front()
	_acc += dt
	_frames += 1
	if _acc >= 0.5:
		var avg_ms := _acc / _frames * 1000.0
		var worst := 0.0
		for x in _deltas:
			worst = maxf(worst, x)
		var state := "parado"
		if jin and jin.moving:
			state = "correndo" if jin.running else "andando"
		var win := DisplayServer.window_get_size()
		var draw_size: Vector2i = win if _sharp else Vector2i(get_viewport().get_visible_rect().size)
		if game:
			draw_size = game.world_vp.size
		_label.text = "FPS %d  ·  %.1f ms  ·  pior quadro %.0f ms (5 s)\nJin %s  ·  desenho %d×%d  ·  Rei Fera Godot %s" % [
			Engine.get_frames_per_second(), avg_ms, worst * 1000.0, state,
			draw_size.x, draw_size.y, Atualiza.versao()]
		_acc = 0.0
		_frames = 0
