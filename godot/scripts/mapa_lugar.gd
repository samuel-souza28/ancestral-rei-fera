class_name MapaLugar
extends Control
# Mapa do medalhão: o lugar em que o Jin está, em hexágonos como o Mapa de Gaia, com cara de satélite (tools/mapa_hex.py). Arrasta com um dedo, pinça para
# aproximar; o botão da mira volta ao Jin, a bússola mostra o lugar inteiro, o do tempo abre as informações. O retrato marca o ponto exato.

const FUNDO_LOJA := {"loja_emporio": "#7d8f52", "loja_padaria": "#d9b36a", "loja_armas": "#7c4a45", "loja_alquimia": "#b7a6dc", "loja_joias": "#cfd8e6", "loja_alfaiate": "#d8b9a0", "loja_bar": "#d6b06a", "loja_guilda": "#3d5f94", "loja_banco": "#5c7a4e",
	"loja_ferreiro": "#d08a4a", "loja_oficina": "#6f8f9a", "loja_madeireira": "#a9c08a"}
const LUGARES := {
	"bosque": {"rect": Rect2(0, -960, 9300, 5560), "hex": 90.0, "z": 0.19, "zmax": 0.62, "nome": "Bosque de Âmbar", "marcas": [
		["Portal do Norte", Vector2(7480, -724), "marco"], ["Portal do Morrinho", Vector2(1284, 790), "marco"], ["Estrada do Reino", Vector2(70, 905), "capital"], ["Angelim Gigante", Vector2(5604, 3028), "floresta"], ["Pedras Rúnicas", Vector2(5517, 3590), "pedra_runica"], ["Catarata de Cristal", Vector2(8925, 2960), "catarata"], ["Colina", Vector2(6480, 400), "marco"]]},
	"gruta1": {"rect": Rect2(120320, 0, 10240, 7680), "hex": 110.0, "z": 0.18, "zmax": 0.6, "nome": "Galerias da Entrada", "marcas": [
		["Saída", Vector2(120320, 0) + Vector2(2345, 530), "marco"], ["O chão treme aqui", Vector2(120320, 0) + Vector2(9444, 1066), "mina"]]},
	"gruta2": {"rect": Rect2(133120, 0, 10240, 7680), "hex": 110.0, "z": 0.18, "zmax": 0.6, "nome": "Lagoas Escondidas", "marcas": [
		["Escada", Vector2(133120, 0) + Vector2(2800, 512), "marco"], ["A água se mexe aqui", Vector2(133120, 0) + Vector2(9174, 6700), "catarata"]]},
	"gruta3": {"rect": Rect2(145920, 0, 10240, 7680), "hex": 110.0, "z": 0.18, "zmax": 0.6, "nome": "Bosque de Cogumelos", "marcas": [
		["Escada", Vector2(145920, 0) + Vector2(2602, 528), "marco"], ["Os esporos vêm daqui", Vector2(145920, 0) + Vector2(6134, 3810), "mina"]]},
	"gruta4": {"rect": Rect2(158720, 0, 7168, 6144), "hex": 110.0, "z": 0.2, "zmax": 0.6, "nome": "Salão das Colunas", "marcas": [
		["Escada", Vector2(158720, 0) + Vector2(1560, 530), "marco"], ["Acampamento", Vector2(158720, 0) + Vector2(3560, 3180), "capital"], ["Mirante", Vector2(158720, 0) + Vector2(4560, 900), "marco"], ["Degraus", Vector2(158720, 0) + Vector2(6050, 5080), "mina"]]},
	"gruta5": {"rect": Rect2(171520, 0, 10240, 7680), "hex": 110.0, "z": 0.18, "zmax": 0.6, "nome": "Salões de Cristal", "marcas": [
		["Escada", Vector2(171520, 0) + Vector2(2292, 530), "marco"], ["Fios grossos cobrem tudo", Vector2(171520, 0) + Vector2(9239, 3790), "mina"]]},
	"torre": {"rect": Rect2(51580, 1000, 3500, 2960), "hex": 60.0, "z": 0.32, "zmax": 0.95, "nome": "Torre Ancestral", "marcas": [
		["", Vector2(53760, 1800), "torre"], ["Portal", Vector2(53040, 3190), "marco"]]},
	"catarata": {"rect": Rect2(76000, 0, 2266.88, 1275.12), "hex": 42.24, "z": 0.46, "zmax": 1.4, "nome": "Catarata de Cristal", "marcas": [
		["Caverna dos Cristais", Vector2(76750, 534), "mina"], ["Trilha do Bosque", Vector2(76090, 1168), "bosque"], ["Clareira", Vector2(77880, 980)]]},
	"reino": {"rect": Rect2(90112, 0, 16000, 12800), "hex": 150.0, "z": 0.12, "zmax": 0.5, "nome": "Reino Nobre", "marcas": [
		["Castelo", Vector2(98112, 3900), "capital"], ["Praça da Fonte", Vector2(98112, 7950)], ["Portão", Vector2(98112, 11000), "portao"], ["Portal", Vector2(99242, 11480), "marco"], ["Templo", Vector2(97412, 3200)]]},
	# plantas (tools/mapa_de_dentro.py): "sala" = [cy, ky], a pintura em perspectiva "deitada"; marcas na unidade da arte
	"salao": {"rect": Rect2(-828, -760, 3000, 1500), "hex": 45.0, "z": 0.42, "zmax": 1.1, "nome": "Salão da Torre", "sala": [484.0, 2.27], "marcas": [
		["Jardim Escondido", Vector2(672, 268), "floresta"], ["Escada do Laboratório", Vector2(1030, 370)], ["Saída", Vector2(672, 742)]]},
	"lab": {"rect": Rect2(-1212, -1250, 5000, 2500), "hex": 80.0, "z": 0.24, "zmax": 0.7, "nome": "Laboratório de Júpiter", "sala": [870.0, 2.3], "marcas": [
		["Livro ancestral", Vector2(1288, 866), "pedra_runica"], ["Cristal", Vector2(2170, 920)], ["Caldeirão", Vector2(420, 960)], ["Alçapão", Vector2(1880, 1108)]]},
	"jardim": {"rect": Rect2(-930, -800, 3200, 1650), "hex": 48.0, "z": 0.40, "zmax": 1.1, "nome": "Jardim Escondido", "sala": [332.0, 2.4], "marcas": [
		["Torre Ancestral", Vector2(330, 138), "torre"], ["Lago", Vector2(671, 336)], ["Escada da Colina", Vector2(1100, 190)]]},
	"colina": {"rect": Rect2(-1632, -1150, 5800, 3150), "hex": 95.0, "z": 0.20, "zmax": 0.6, "nome": "A Colina", "sala": [816.0, 3.0], "marcas": [
		["Descida para o Jardim", Vector2(420, 1400)]]},
	"caverna": {"rect": Rect2(-1000, -1080, 4600, 2380), "hex": 70.0, "z": 0.27, "zmax": 0.75, "nome": "Caverna dos Cristais", "sala": [900.0, 2.0], "marcas": [
		["Saída", Vector2(300, 905)], ["Cristal-mãe", Vector2(1285, 735), "marco"], ["Poço", Vector2(1725, 852)]]}}
const TINTA := Color("#f6ead0")
const AMBAR := Color("#f2b145")
const LADO := 46.0

var main: Node
var abrir_gaia: Callable
var painel: Control                 # informações do tempo (HudTop)
var lugar := ""
var cam := Vector2.ZERO             # ponto do mundo no meio da tela
var z := 0.2
var t := 0.0
var segue := true
var _area: Control
var _img: TextureRect
var _sobre: Control
var _chip: PanelContainer
var _nome: Label
var _sub: Label
var _fechar: Button
var _bt := {}
var _caminho := ""                  # imagem grande que ainda está chegando
var _tween: Tween
var _toques := {}
var _ini := Vector2.ZERO
var _cam_ini := Vector2.ZERO
var _pinca_d := 0.0
var _pinca_z := 1.0
var _moveu := 0.0
var _ultimo_toque := -9.0
var _fonte: Font
var _rosa := {}
var _retrato: Texture2D
var _pontos: Array = []
var _monstros: Array = []           # Olho de Coruja e Olho de Cristal Cantante
var _pt := 9.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fonte = load("res://assets/menu/gaia.woff2")
	_retrato = load("res://assets/hud/jin_medalhao.png")
	for k in ["mostrador", "agulha_norte", "tampa"]:
		_rosa[k] = load("res://assets/mapa/icones/rosa_%s.png" % k)
	var fundo := ColorRect.new()
	fundo.color = Color("#10140f")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	_area = Control.new()
	_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	_area.clip_contents = true
	_area.gui_input.connect(_entrada)
	add_child(_area)
	_img = TextureRect.new()
	_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img.stretch_mode = TextureRect.STRETCH_SCALE
	_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/mapa_lugar.gdshader")
	m.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	_img.material = m
	_area.add_child(_img)
	_sobre = Control.new()
	_sobre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sobre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sobre.draw.connect(_desenha)
	add_child(_sobre)
	_monta_botoes()


func _caixa(raio: int, margem := Vector2(14, 7)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.13, 0.095, 0.065, 0.90)
	s.border_color = Color("#8a6a3e")
	s.set_border_width_all(1)
	s.set_corner_radius_all(raio)
	s.content_margin_left = margem.x
	s.content_margin_right = margem.x
	s.content_margin_top = margem.y
	s.content_margin_bottom = margem.y
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	return s


func _monta_botoes() -> void:
	_chip = PanelContainer.new()
	_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip.add_theme_stylebox_override("panel", _caixa(16))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip.add_child(vb)
	_nome = Label.new()
	_nome.add_theme_font_size_override("font_size", 18)
	_nome.add_theme_color_override("font_color", AMBAR)
	_sub = Label.new()
	_sub.add_theme_font_size_override("font_size", 12)
	_sub.add_theme_color_override("font_color", TINTA)
	for l in [_nome, _sub]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(l)
	add_child(_chip)
	_fechar = Button.new()
	_fechar.name = "Close"
	_fechar.text = "Fechar"
	_fechar.focus_mode = Control.FOCUS_NONE
	_fechar.add_theme_font_size_override("font_size", 14)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		_fechar.add_theme_color_override(k, TINTA)
	for k in ["normal", "hover", "pressed", "focus"]:
		_fechar.add_theme_stylebox_override(k, _caixa(20, Vector2(16, 9)))
	_fechar.pressed.connect(fechar)
	add_child(_fechar)
	for k in ["gaia", "tempo", "norte", "mira"]:
		var c := Control.new()
		c.size = Vector2(LADO, LADO)
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.draw.connect(_desenha_botao.bind(c, k))
		c.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
				c.accept_event()
				if not e.pressed and Rect2(Vector2.ZERO, c.size).grow(8.0).has_point(e.position):
					_aperta(k))
		add_child(c)
		_bt[k] = c


func _aperta(k: String) -> void:
	_som(true)
	match k:
		"gaia":
			abrir_gaia.call()
		"tempo":
			painel.visible = not painel.visible
		"norte":
			segue = false
			_voa(_rect().get_center(), 0.0)
		"mira":
			segue = true
			_voa(_alvo(LUGARES[lugar].z), LUGARES[lugar].z)


func _desenha_botao(c: Control, k: String) -> void:
	var o := c.size / 2.0
	var r := LADO / 2.0
	if k == "gaia":
		var g := r * (1.12 + 0.05 * sin(t * 2.4))
		c.draw_texture_rect(_icone_gaia(), Rect2(o - Vector2(g, g), Vector2(g, g) * 2.0), false)
		return
	if k == "norte":
		c.draw_circle(o + Vector2(0, 3), r * 0.96, Color(0, 0, 0, 0.4))
		c.draw_texture_rect(_rosa.mostrador, Rect2(o - Vector2(r, r) * 1.08, Vector2(r, r) * 2.16), false)
		c.draw_set_transform(o, sin(t * 0.7) * 0.05, Vector2.ONE)
		c.draw_texture_rect(_rosa.agulha_norte, Rect2(-Vector2(r, r) * 0.84, Vector2(r, r) * 1.68), false)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		c.draw_texture_rect(_rosa.tampa, Rect2(o - Vector2(r, r) * 0.22, Vector2(r, r) * 0.44), false)
		return
	c.draw_circle(o + Vector2(0, 2.5), r, Color(0, 0, 0, 0.35), true, -1.0, true)
	c.draw_circle(o, r, Color(0.13, 0.095, 0.065, 0.92), true, -1.0, true)
	c.draw_arc(o, r - 0.7, 0.0, TAU, 48, Color("#8a6a3e"), 1.4, true)
	if k == "mira":
		var cor := AMBAR if segue else TINTA
		c.draw_arc(o, 9.0, 0.0, TAU, 32, cor, 2.0, true)
		c.draw_circle(o, 4.2, cor, segue, -1.0 if segue else 1.8, true)
		for i in 4:
			var u := Vector2.from_angle(i * PI / 2.0)
			c.draw_line(o + u * 9.0, o + u * 14.0, cor, 2.0, true)
	else:
		var cor := AMBAR if painel and painel.visible else TINTA
		var s := o + Vector2(5, -5)
		c.draw_circle(s, 5.0, AMBAR, true, -1.0, true)
		for i in 8:
			var u := Vector2.from_angle(i * PI / 4.0)
			c.draw_line(s + u * 7.0, s + u * 9.6, AMBAR, 1.6, true)
		for q in [[-6.0, 5.0, 5.4], [1.0, 2.0, 7.0], [7.0, 5.6, 4.8]]:
			c.draw_circle(o + Vector2(q[0], q[1]), q[2], cor, true, -1.0, true)
		c.draw_rect(Rect2(o + Vector2(-6, 5), Vector2(13, 5.4)), cor)


func _icone_gaia() -> Texture2D:
	if not _rosa.has("gaia"):
		_rosa["gaia"] = load("res://assets/hud/icone_mapa_mundi.png")
	return _rosa.gaia


# ---------------------------------------------------------------- abrir e fechar
func _onde() -> Dictionary:
	return main.onde_jin()


# com o cartão do tempo aberto, o Jin fica no meio da parte livre da tela
func _alvo(zz: float) -> Vector2:
	return _onde().ponto - Vector2((painel.position.x + painel.size.x) / 2.0 / zz if painel.visible else 0.0, 0)


# de um ponto do mundo para o ponto do mapa
static func no_mapa(lg: String, p: Vector2) -> Vector2:
	if not LUGARES[lg].has("sala"):
		return p
	return da_arte(lg, Interior.na_arte(lg, p))


static func da_arte(lg: String, q: Vector2) -> Vector2:
	var k: Array = LUGARES[lg].sala
	var m := Vector2(q.x, (q.y - k[0]) * k[1])
	if lg == "salao" and m.y < 0.0:                 # a escada sobe em curva, encostada na parede
		m = Vector2(672, 0) + (m - Vector2(672, 0)).limit_length(500.0)
	return m


func _marca(p: Vector2) -> Vector2:
	return _tela(da_arte(lugar, p) if LUGARES[lugar].has("sala") else p)


func _rect() -> Rect2:
	return LUGARES[lugar].rect


func abrir() -> void:
	visible = true
	size = get_viewport_rect().size
	painel.visible = false
	segue = true
	lugar = ""
	_atualiza()
	_layout()
	_som(false)
	modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.22)
	var z1 := z
	_tween.tween_method(func(v: float):
		z = v
		_poe_cam(), z1 * 0.8, z1, 0.4)


# a imagem sai da memória quando o mapa fecha
func fechar() -> void:
	if not visible:
		return
	visible = false
	_toques.clear()
	if _tween:
		_tween.kill()
	_img.texture = null
	lugar = ""


func _troca(novo: String) -> void:
	lugar = novo
	z = LUGARES[novo].z
	_img.texture = load("res://assets/hud/mapas/%s_p.webp" % novo)
	_caminho = "res://assets/hud/mapas/%s.webp" % novo
	ResourceLoader.load_threaded_request(_caminho)
	(_img.material as ShaderMaterial).set_shader_parameter("fechado", 1.0 if novo in ["salao", "lab", "caverna"] else 0.0)


# lugar, nomes, pontos vivos e o ponto do Jin
func _atualiza() -> void:
	var o := _onde()
	if o.lugar != lugar:
		_troca(o.lugar)
		cam = o.ponto
	_nome.text = LUGARES[lugar].nome
	_sub.text = o.dentro if not LUGARES[lugar].has("sala") else o.regiao_nome
	_sub.visible = _sub.text != ""
	_chip.reset_size()
	if segue and _toques.is_empty() and not (_tween and _tween.is_running()):
		cam = cam.lerp(_alvo(z), 0.25)
	_poe_cam()


func _junta_pontos() -> void:
	_pontos.clear()
	var r := _rect()
	var l: Array = []
	if lugar == "bosque":
		if main.small and main.small.get("grilos"):
			for g in main.small.grilos:
				l.append(Vector2(g.x, g.y))
		if main.critters and main.critters.get("rabbits"):
			for b in main.critters.rabbits:
				l.append(Vector2(b.x, b.y))
		if main.squirrels and main.squirrels.get("list"):
			for q in main.squirrels.list:
				if int(q.get("state", -1)) >= 0:
					l.append(Vector2(q.x, q.y))
	for p in l:
		if r.has_point(p):
			_pontos.append(p)
	_monstros.clear()
	if main.monsters and (Loot.ef("ver_monstros") > 0.0 or Loot.ef("ver_raros") > 0.0):
		for m in main.monsters.list:
			if not m.dead and r.has_point(Vector2(m.x, m.y)) and (Loot.ef("ver_monstros") > 0.0 or (m.t in ["slimeambar", "tronco"] and main.monsters.night > 0.4)):
				_monstros.append(Vector2(m.x, m.y))


func _process(dt: float) -> void:
	if not visible:
		return
	t += dt
	if _caminho != "":
		var st := ResourceLoader.load_threaded_get_status(_caminho)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_img.texture = ResourceLoader.load_threaded_get(_caminho)
			_caminho = ""
		elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_caminho = ""
	_pt += dt
	if _pt > 0.15:
		_pt = 0.0
		_junta_pontos()
		var n := float(main.solar.state.get("nightness", 0.0)) if main.get("solar") and Solar.lighting else 0.0
		(_img.material as ShaderMaterial).set_shader_parameter("noite", n)
	_atualiza()
	_sobre.queue_redraw()
	for k in _bt:
		_bt[k].queue_redraw()


func _layout() -> void:
	var vs := get_viewport_rect().size
	size = vs
	_chip.position = Vector2(12, 10)
	_chip.reset_size()
	_bt.tempo.position = Vector2(12, 66)
	_fechar.reset_size()
	_fechar.position = Vector2(vs.x - _fechar.size.x - 12.0, 12.0)
	_bt.gaia.position = Vector2(_fechar.position.x - LADO - 14.0, 9.0)
	_bt.mira.position = Vector2(vs.x - LADO - 14.0, vs.y - LADO - 14.0)
	_bt.norte.position = _bt.mira.position - Vector2(0, LADO + 12.0)
	painel.position = Vector2(66, 66)
	if lugar != "":
		_poe_cam()


# ---------------------------------------------------------------- câmera
func _tela(p: Vector2) -> Vector2:
	return (p - cam) * z + size / 2.0


func _mundo(s: Vector2) -> Vector2:
	return (s - size / 2.0) / z + cam


func _z_cobre() -> float:
	return maxf(size.x / _rect().size.x, size.y / _rect().size.y)


func _limita() -> void:
	var r := _rect()
	z = clampf(z, _z_cobre(), LUGARES[lugar].zmax)
	var m := size / 2.0 / z
	cam.x = clampf(cam.x, r.position.x + m.x, maxf(r.end.x - m.x, r.position.x + m.x))
	cam.y = clampf(cam.y, r.position.y + m.y, maxf(r.end.y - m.y, r.position.y + m.y))


func _poe_cam() -> void:
	if lugar == "":
		return
	_limita()
	_img.position = _tela(_rect().position)
	_img.size = _rect().size * z


func _voa(p: Vector2, nz: float) -> void:
	if _tween:
		_tween.kill()
	modulate.a = 1.0
	nz = clampf(nz, _z_cobre(), LUGARES[lugar].zmax)
	var c0 := cam
	var z0 := z
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(func(s: float):
		cam = c0.lerp(p, s)
		z = lerpf(z0, nz, s)
		_poe_cam(), 0.0, 1.0, 0.4)


func _aproxima(f: float, em: Vector2) -> void:
	var a := _mundo(em)
	z *= f
	z = clampf(z, _z_cobre(), LUGARES[lugar].zmax)
	cam += a - _mundo(em)
	_poe_cam()


func _pega(p: Vector2) -> void:
	if _tween:
		_tween.kill()
	modulate.a = 1.0
	_ini = p
	_cam_ini = cam


func _solta() -> void:
	if _moveu >= 8.0:
		return
	if t - _ultimo_toque < 0.32:              # dois toques: aproxima
		segue = false
		_voa(_mundo(_ini), z * 1.8)
		_ultimo_toque = -9.0
	else:
		_ultimo_toque = t


func _entrada(e: InputEvent) -> void:
	if lugar == "":
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_toques[e.index] = e.position
			if _toques.size() == 1:
				_moveu = 0.0
				_pega(e.position)
			elif _toques.size() == 2:
				var ps: Array = _toques.values()
				_pinca_d = (ps[0] as Vector2).distance_to(ps[1])
				_pinca_z = z
				_moveu = 99.0
		else:
			var eram := _toques.size()
			_toques.erase(e.index)
			if eram == 1:
				_solta()
			elif _toques.size() == 1:
				_pega(_toques.values()[0])
		_area.accept_event()
	elif e is InputEventScreenDrag:
		_toques[e.index] = e.position
		if _toques.size() >= 2:
			var ps: Array = _toques.values()
			if _pinca_d > 0.0:
				_aproxima(_pinca_z * (ps[0] as Vector2).distance_to(ps[1]) / _pinca_d / z, ((ps[0] as Vector2) + ps[1]) / 2.0)
		else:
			_arrasta(e.position)
		_area.accept_event()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_aproxima(1.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_toques[-10] = e.position
				_moveu = 0.0
				_pega(e.position)
			else:
				_toques.erase(-10)
				_solta()
		_area.accept_event()
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and _toques.has(-10):
		_arrasta(e.position)
		_area.accept_event()


func _arrasta(p: Vector2) -> void:
	_moveu = maxf(_moveu, p.distance_to(_ini))
	if _moveu < 8.0:
		return
	segue = false
	cam = _cam_ini - (p - _ini) / z
	_poe_cam()


# ---------------------------------------------------------------- por cima do mapa
func _texto(s: String, p: Vector2, fs: int, cor: Color) -> void:
	var o := p - Vector2(_fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0, 0)
	_sobre.draw_string_outline(_fonte, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.06, 0.04, 0.02, 0.9))
	_sobre.draw_string(_fonte, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, cor)


func _desenha() -> void:
	if lugar == "":
		return
	var cv := _sobre
	for p in _pontos:
		var q := _tela(p)
		cv.draw_circle(q, 4.0, Color(0, 0, 0, 0.5), true, -1.0, true)
		cv.draw_circle(q, 2.4, Color("#ffd34d"), true, -1.0, true)
	for p in _monstros:
		var q := _tela(p)
		cv.draw_circle(q, 5.0, Color(0, 0, 0, 0.55), true, -1.0, true)
		cv.draw_circle(q, 3.4, Color("#ff5a3c"), true, -1.0, true)
	if Loot.efe != null and not LUGARES[lugar].has("sala"):          # tesouro, fera e pista da missão
		var al = Loot.efe.alvo()
		if al == null and Loot.ef("pista") > 0.0:
			al = Loot.efe.missao()
		if al != null and _rect().has_point(al):
			var q := _tela(al)
			cv.draw_arc(q, 13.0 + 3.0 * sin(t * 4.0), 0, TAU, 32, Color("#ffcf5c"), 2.5, true)
			cv.draw_circle(q, 5.0, Color("#ffcf5c"), true, -1.0, true)
	var jp := _tela(_onde().ponto)
	_hexagono()
	var marcas: Array = LUGARES[lugar].marcas
	if lugar == "reino":
		marcas = marcas + _comercios()
	for m in marcas:
		if m.size() > 2:
			_medalhao(m[2], _marca(m[1]), 15.0)
	var escritos: Array = []
	for m in marcas:                 # o nome desvia do retrato do Jin e não sai cortado na beira
		var q := _marca(m[1])
		if not Rect2(Vector2.ZERO, size).grow(30.0).has_point(q):
			continue
		if m.size() > 2:
			q.y += 29.0
		var w := _fonte.get_string_size(m[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x / 2.0
		q.x = clampf(q.x, w + 10.0, size.x - w - 10.0)
		if absf(q.x - jp.x) < w + 26.0 and q.y > jp.y - 56.0 and q.y < jp.y + 36.0:
			q.y = jp.y + 38.0
		if lugar == "reino":                       # de longe, nome por cima de nome não: aparece quando aproxima
			var cx := Rect2(q.x - w - 3.0, q.y - 13.0, w * 2.0 + 6.0, 17.0)
			if escritos.any(func(e): return e.intersects(cx)) or marcas.any(func(n): return n.size() > 2 and n != m and cx.grow(-2.0).intersects(Rect2(_marca(n[1]) - Vector2(13, 13), Vector2(26, 26)))):
				continue
			escritos.append(cx)
		_texto(m[0], q, 13, TINTA)
	var ju = main.get("jupiter")
	if ju is Node2D and ju.is_visible_in_tree() and _ju_aqui(ju.global_position):
		var q := _tela(no_mapa(lugar, ju.global_position))
		cv.draw_circle(q, 6.5, Color("#0b1d33"), true, -1.0, true)
		cv.draw_circle(q, 4.4, Color("#7fc0ff"), true, -1.0, true)
		_texto("Júpiter", q + Vector2(0, 20), 12, Color("#bfe0ff"))
	pino(cv, _tela(_onde().ponto), _retrato, 19.0, t, _onde().dir)


# lojas, oficinas, guilda, bar e banco: a porta de cada um (tools/reino_marcas.py)
var _com: Array = []
func _comercios() -> Array:
	if _com.is_empty():
		for q in JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_marcas.json")):
			_com.append([q[0], Vector2(LUGARES.reino.rect.position) + Vector2(q[1], q[2]), q[3]])
	return _com


func _ju_aqui(p: Vector2) -> bool:
	return Interior.area(lugar).has_point(p) if LUGARES[lugar].has("sala") else _rect().has_point(p)


# o hexágono em que o Jin pisa, aceso (a mesma malha de favos() em tools/mapa_hex.py)
func _hexagono() -> void:
	var r: float = LUGARES[lugar].hex
	var p: Vector2 = _onde().ponto - _rect().position
	var rf := p.y / (r * 1.5)
	var qf := p.x / (r * sqrt(3.0)) - rf / 2.0
	var sf := -qf - rf
	var q := roundf(qf)
	var s := roundf(sf)
	var l := roundf(rf)
	if absf(q - qf) > absf(l - rf) and absf(q - qf) > absf(s - sf):
		q = -l - s
	elif absf(l - rf) > absf(s - sf):
		l = -q - s
	var c := _tela(_rect().position + Vector2(r * sqrt(3.0) * (q + l / 2.0), r * 1.5 * l))
	var pts := PackedVector2Array()
	for i in 7:
		pts.append(c + Vector2.from_angle(PI / 6.0 + i * PI / 3.0) * r * z)
	var k := 0.5 + 0.5 * sin(t * 2.6)
	_sobre.draw_colored_polygon(pts.slice(0, 6), Color(1.0, 0.72, 0.28, 0.20 + 0.10 * k))
	_sobre.draw_polyline(pts, Color(1.0, 0.69, 0.27, 0.22 + 0.14 * k), 7.0, true)
	_sobre.draw_polyline(pts, Color("#ffd98a"), 2.2, true)


# o mesmo medalhão do Mapa de Gaia
func _medalhao(tipo: String, p: Vector2, r: float) -> void:
	if not Rect2(Vector2.ZERO, size).grow(30.0).has_point(p):
		return
	for k in ["arte_" + tipo, "anel"]:
		if not _rosa.has(k):
			_rosa[k] = load("res://assets/mapa/icones/%s.png" % k)
	var fundo := Color(FUNDO_LOJA.get(tipo, MapaMundo.COR_FUNDO.get(tipo, "#867352")))
	_sobre.draw_circle(p + Vector2(0, r * 0.14), r * 0.98, Color(0, 0, 0, 0.4), true, -1.0, true)
	_sobre.draw_circle(p, r * 0.88, fundo.darkened(0.25), true, -1.0, true)
	_sobre.draw_circle(p - Vector2(r, r) * 0.09, r * 0.74, fundo.lightened(0.06))
	var a := r * 0.73
	_sobre.draw_texture_rect(_rosa["arte_" + tipo], Rect2(p - Vector2(a, a) + Vector2(0, sin(t * 1.7 + p.x) * r * 0.03), Vector2(a, a) * 2.0), false)
	_sobre.draw_set_transform(p, t * 0.12, Vector2.ONE)
	_sobre.draw_texture_rect(_rosa.anel, Rect2(-Vector2(r, r), Vector2(r, r) * 2.0), false)
	_sobre.draw_set_transform_matrix(Transform2D.IDENTITY)


# o Jin: a ponta do alfinete fica no ponto exato, com ondas no chão e a direção para onde ele olha
static func pino(cv: CanvasItem, p: Vector2, retrato: Texture2D, r: float, tt: float, dir: float) -> void:
	for i in 2:
		var f := fmod(tt * 0.55 + i * 0.5, 1.0)
		cv.draw_set_transform(p, 0.0, Vector2(1.0, 0.8))
		cv.draw_arc(Vector2.ZERO, r * (0.25 + f * 1.1), 0.0, TAU, 40, Color(1.0, 0.76, 0.33, 0.85 * (1.0 - f)), 2.0, true)
	cv.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not is_nan(dir):
		var u := Vector2.from_angle(dir)
		var v := u.orthogonal()
		cv.draw_colored_polygon(PackedVector2Array([p + u * r * 0.98, p + u * r * 0.46 + v * r * 0.34, p + u * r * 0.46 - v * r * 0.34]), Color(1.0, 0.82, 0.42, 0.95))
	var c := p - Vector2(0, r * 1.62)
	cv.draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
	cv.draw_circle(Vector2.ZERO, r * 0.36, Color(0, 0, 0, 0.45), true, -1.0, true)
	cv.draw_set_transform_matrix(Transform2D.IDENTITY)
	for k in [[1.0, Color("#3a2410")], [0.90, Color("#f2b145")]]:
		var rr: float = r * 1.12 * k[0]
		var pts := PackedVector2Array()
		var a0 := PI / 2.0 + 0.62
		for i in 33:
			pts.append(c + Vector2.from_angle(a0 + (TAU - 1.24) * i / 32.0) * rr)
		pts.append(p - Vector2(0, (1.0 - k[0]) * r * 1.3))
		cv.draw_colored_polygon(pts, k[1])
		pts.append(pts[0])
		cv.draw_polyline(pts, k[1], 1.0, true)
	cv.draw_circle(c, r * 0.86, Color("#24160b"), true, -1.0, true)
	cv.draw_texture_rect(retrato, Rect2(c - Vector2(r, r) * 0.84, Vector2(r, r) * 1.68), false)


func _som(toque: bool) -> void:
	var au := GameAudio.current
	if au == null:
		return
	if toque:
		au.tone(660.0, 880.0, 0.12, 0.04, "triangle")
	else:
		au.hit(0.22, 0.03, 1800.0, 600.0, 0.8, "bandpass")
