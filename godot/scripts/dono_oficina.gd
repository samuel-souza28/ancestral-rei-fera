# Dono de uma oficina do Reino Nobre (Gilma, Umber, Lana): trabalha, descansa um pouco, e cumprimenta o Jin quando ele chega.
# Quadros feitos por tools/reino_npc.py. Quem cria e atualiza é a Cidade.
class_name DonoOficina
extends Node2D

const NOMES := {"gilma": "Gilma", "umber": "Umber", "lana": "Lana"}
const FALAS := {
	"gilma": ["Gilma: Ferro bom não tem pressa. Volte quando precisar de uma lâmina de verdade!", "Gilma: Chegue mais, o fogo não morde. Quase nunca!"],
	"umber": ["Umber: Prometi esta roda para hoje. E o que eu prometo, eu entrego.", "Umber: Você também tem sangue feral... Dá para sentir. Seja bem-vindo, irmão."],
	"lana": ["Lana: Dizem que eu devia ser estudiosa. Mas cada tábua me ensina uma coisa nova!", "Lana: Repare no veio desta madeira. Ela conta quantos invernos viveu."]}
static var _dados := {}

var quem := ""
var m: Dictionary
var mat: Material
var cor := 1.0
var _corpo: Sprite2D
var _frente: Sprite2D
var _efeito: CPUParticles2D
var _estado := "trab"
var _t := 0.0
var _q := -1
var _voltas := 0
var _alvo := 7
var _visto := -99.0
var _pisca := 2.0
var _relogio := 0.0
var _saiu := false
var so_trabalha := false                        # nunca larga o serviço nem acena (o banqueiro)
var _luz: Sprite2D


static func de(oficina: String) -> String:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_npcs.json"))
	for k in _dados:
		if _dados[k].oficina == oficina:
			return k
	return ""


# canto: onde fica o canto de cima da arte da oficina, no nó pai
func monta(q: String, canto: Vector2, mt: Material, floco: Texture2D) -> void:
	quem = q
	m = _dados[q]
	mat = mt
	position = canto + Vector2(m.x, m.y) / 2.0
	_relogio = randf() * 5.0
	_t = randf() * 0.8
	_alvo = 5 + randi() % 5
	ResourceLoader.load_threaded_request("res://assets/reino/npc_%s.webp" % quem)
	var s := Sprite2D.new()                       # sombra macia nos pés
	s.texture = floco
	s.scale = Vector2(150, 34) / Vector2(floco.get_size())
	s.modulate = Color(0.05, 0.04, 0.06, 0.55)
	s.position = Vector2(6, -3)
	s.visible = quem != "lana"
	add_child(s)
	_corpo = _peca(null)
	_corpo.region_enabled = true
	_corpo.offset = -Vector2(m.px, m.py)
	if m.has("frente"):
		_frente = _peca(load("res://assets/reino/npc_%s_frente.webp" % quem))
		_frente.position = Vector2(m.frente[0], m.frente[1]) / 2.0 - Vector2(m.x, m.y) / 2.0
	var f := CPUParticles2D.new()
	f.texture = floco
	f.emitting = false
	f.one_shot = quem != "lana"
	f.explosiveness = 0.0 if quem == "lana" else 0.95
	f.gravity = Vector2(0, 230)
	var g := 2.0 / float(floco.get_width())
	var r := Gradient.new()
	match quem:
		"gilma":                                  # faíscas do ferro em brasa
			f.position = Vector2(2, -52)
			f.amount = 16
			f.lifetime = 0.55
			f.direction = Vector2(0, -1)
			f.spread = 78.0
			f.initial_velocity_min = 45.0
			f.initial_velocity_max = 135.0
			f.scale_amount_min = g * 1.1
			f.scale_amount_max = g * 2.2
			r.set_color(0, Color(1.0, 0.95, 0.65))
			r.add_point(0.4, Color(1.0, 0.62, 0.18))
			r.set_color(r.get_point_count() - 1, Color(1.0, 0.25, 0.05, 0.0))
		"umber":                                  # pó e farpas da roda
			f.position = Vector2(0, -50)
			f.amount = 9
			f.lifetime = 0.5
			f.direction = Vector2(0, -1)
			f.spread = 70.0
			f.initial_velocity_min = 24.0
			f.initial_velocity_max = 66.0
			f.scale_amount_min = g * 1.0
			f.scale_amount_max = g * 2.0
			r.set_color(0, Color(0.90, 0.74, 0.50, 0.95))
			r.set_color(1, Color(0.80, 0.62, 0.40, 0.0))
		"lana":                                   # lascas enroladas saindo da plaina
			f.texture = _lasca()
			f.amount = 9
			f.lifetime = 0.9
			f.direction = Vector2(-0.5, -1)
			f.spread = 26.0
			f.gravity = Vector2(0, 150)
			f.initial_velocity_min = 38.0
			f.initial_velocity_max = 72.0
			f.angular_velocity_min = -260.0
			f.angular_velocity_max = 260.0
			f.angle_max = 180.0
			f.scale_amount_min = 0.26
			f.scale_amount_max = 0.44
			r.set_color(0, Color.WHITE)
			r.add_point(0.7, Color.WHITE)
			r.set_color(r.get_point_count() - 1, Color(1, 1, 1, 0))
	f.color_ramp = r
	add_child(f)
	_efeito = f


func _peca(tx: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tx
	s.centered = false
	s.scale = Vector2(0.5, 0.5)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.material = mat
	add_child(s)
	return s


# uma lasca de madeira: fita clara enrolada, com a beirada escura
static var _tx_lasca: Texture2D
func _lasca() -> Texture2D:
	if _tx_lasca == null:
		var im := Image.create(32, 32, true, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var v := Vector2(x - 15.5, y - 15.5)
				var d := absf(v.length() - 9.0 - v.angle() * 0.9)
				var fim := smoothstep(2.9, 2.5, absf(v.angle()))
				var a := smoothstep(4.6, 3.4, d) * fim
				im.set_pixel(x, y, Color(0.45, 0.28, 0.14, a).lerp(Color(0.98, 0.85, 0.60, a), smoothstep(3.2, 1.8, d)))
		im.generate_mipmaps()
		_tx_lasca = ImageTexture.create_from_image(im)
	return _tx_lasca


func _muda(e: String) -> void:
	_estado = e
	_t = 0.0


# o Jin puxou conversa: larga o serviço e olha para ele; o banqueiro tem animação própria (tools/reino_npc2.py: conversa)
var _papo := -99.0
func conversa() -> void:
	_visto = _relogio
	_papo = _relogio
	_saiu = false
	match _estado:
		"trab":
			if so_trabalha:
				_de = maxi(_q, 0)
				_muda("termina")
			else:
				_muda("larga")
		"pega":
			_muda("descansa")
		"descansa":
			_t = 0.0
		"fala":
			_t = fmod(_t, 2.0)


var _de := 0
# jin: onde ele está
func anda(dt: float, jin: Vector2) -> void:
	if _corpo.texture == null:
		var c := "res://assets/reino/npc_%s.webp" % quem
		if ResourceLoader.load_threaded_get_status(c) != ResourceLoader.THREAD_LOAD_LOADED:
			return
		_corpo.texture = ResourceLoader.load_threaded_get(c)
	_relogio += dt
	_t += dt
	var d := (jin - global_position) / Vector2(1.0, 0.8)
	var perto := d.length() < 215.0 and d.y > -20.0
	if d.length() > 300.0:
		_saiu = true
	var trab := int(m.trab)
	var i := 0
	match _estado:
		"trab":
			i = int(_t * 24.0)
			if i >= trab:
				i -= trab
				_t -= trab / 24.0
				_voltas += 1
				if so_trabalha:
					pass
				elif perto and _saiu and _relogio - _visto > 18.0:
					_visto = _relogio
					_saiu = false
					_muda("larga_oi")
				elif _voltas >= _alvo:
					_muda("larga")
			_golpe(i, jin)
			_q = i
		"termina":                                # acaba o gesto depressa, até a mão ficar livre
			var falta := posmod(int(m.fala_de) - _de, trab)
			i = (_de + mini(int(_t * 72.0), falta)) % trab
			if int(_t * 72.0) >= falta:
				_muda("fala")
		"fala":
			i = trab + 2 + int(_t * 12.0) % int(m.fala_n)
			if _t > 2.0 * float(m.fala_n) / 12.0:
				_muda("trab")
				_t = float(m.fala_de) / 24.0
				_q = int(m.fala_de)
		"larga", "larga_oi":
			i = trab + 2 + int(m.sobe) + int(m.acena) + mini(int(_t * 50.0), 2)
			if _t > 0.05:            # quase um corte: devagar, apareciam quatro braços
				_muda("sobe" if _estado == "larga_oi" else "descansa")
				_alvo = 0
		"sobe":
			i = trab + 2 + mini(int(_t * 15.0), 3)
			if _t > 4 / 15.0:
				_muda("acena")
		"acena":
			i = trab + 2 + int(m.sobe) + int(_t * 15.0) % int(m.acena)
			if _t > 2.0 * float(m.acena) / 15.0:
				_muda("desce")
		"desce":
			i = trab + 2 + 3 - mini(int(_t * 15.0), 3)
			if _t > 4 / 15.0:
				_muda("descansa")
		"descansa":
			_pisca -= dt
			if _pisca < -0.13:
				_pisca = 1.4 + randf() * 2.6
			i = trab + (1 if _pisca < 0.0 else 0)
			if perto and _saiu and _relogio - _visto > 18.0:
				_visto = _relogio
				_saiu = false
				_muda("sobe")
			elif _t > (5.0 if _relogio - _papo < 6.0 else 3.6):
				_muda("pega")
		"pega":
			i = trab + 2 + int(m.sobe) + int(m.acena) + 2 - mini(int(_t * 50.0), 2)
			if _t > 0.05:            # quase um corte: devagar, apareciam quatro braços
				_muda("trab")
				_voltas = 0
				_alvo = 5 + randi() % 6
				_q = -1
	if _estado != "trab" and quem == "lana":
		_efeito.emitting = false
	var w := int(m.w)
	var h := int(m.h)
	_corpo.region_rect = Rect2(i % int(m.col) * w, int(i / float(m.col)) * h, w, h)
	var resp := sin(_relogio * 2.1)                       # respira
	_corpo.scale = Vector2(0.5 * (1.0 - 0.003 * resp), 0.5 * (1.0 + 0.007 * resp))
	_corpo.self_modulate.a = cor
	if _frente:
		_frente.self_modulate.a = cor


# à noite: a oficina inteira acesa por cima da escuridão, com o dono na frente da parede
func acende(it: Interior, rad: Texture2D, jin: Vector2, n: float, i: int) -> void:
	if _corpo.texture == null or n < 0.03:
		if _luz:
			_luz.visible = false
		return
	var k := smoothstep(0.12, 0.5, n) * (0.95 + 0.04 * sin(_relogio * 6.3 + i) + 0.03 * sin(_relogio * 11.7))
	var c := global_position
	if _luz == null:
		_luz = Sprite2D.new()
		_luz.texture = load("res://assets/reino/luz/interior_%s.webp" % quem)
		_luz.centered = false
		_luz.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_luz.position = c + Vector2(float(m.luz[0]) - m.x, float(m.luz[1]) - m.y) / 2.0
		_luz.scale = Vector2(m.luz[2], m.luz[3]) / 2.0 / _luz.texture.get_size()
		var mt := ShaderMaterial.new()
		mt.shader = load("res://scripts/oficina_luz.gdshader")
		mt.set_shader_parameter("dono", _corpo.texture)
		mt.set_shader_parameter("pe", c)
		if _frente:
			mt.set_shader_parameter("frente", _frente.texture)
			var t := _frente.texture.get_size() / 2.0
			mt.set_shader_parameter("caixa_f", Vector4(_frente.position.x, _frente.position.y, t.x, t.y))
		_luz.material = mt
		it._luz.add_child(_luz)
	_luz.visible = true
	var u: ShaderMaterial = _luz.material
	var r := _corpo.region_rect
	var tam := _corpo.texture.get_size()
	u.set_shader_parameter("quadro", Vector4(r.position.x / tam.x, r.position.y / tam.y, r.size.x / tam.x, r.size.y / tam.y))
	u.set_shader_parameter("caixa", Vector4(-float(m.px) * _corpo.scale.x, -float(m.py) * _corpo.scale.y, r.size.x * _corpo.scale.x, r.size.y * _corpo.scale.y))
	u.set_shader_parameter("jin", jin)
	u.set_shader_parameter("na_frente", 1.0 if jin.y > c.y else 0.0)
	u.set_shader_parameter("furo", clampf((1.0 - cor) / 0.6, 0.0, 1.0))
	u.set_shader_parameter("forca", 0.74 * k)
	if quem != "gilma":
		it._brilho(rad, c + Vector2(50, 40), 230, 70, Color(1.0, 0.78, 0.52, 0.34 * k))


func _exit_tree() -> void:
	if is_instance_valid(_luz):
		_luz.queue_free()
	_luz = null


func _golpe(i: int, jin: Vector2) -> void:
	if quem == "lana":
		_efeito.emitting = i >= 3 and i < 14
		_efeito.position = Vector2(lerpf(-24.0, 25.0, smoothstep(0.0, 15.0, float(i))), -45.0)
		if i >= 2 and _q < 2:
			_som(jin)
	elif i >= 9 and _q < 9 and _q >= 0:
		_efeito.restart()
		_som(jin)


func _som(jin: Vector2) -> void:
	var v := 1.0 - smoothstep(120.0, 620.0, jin.distance_to(global_position))
	var au := GameAudio.current
	if au == null or v <= 0.02:
		return
	match quem:
		"gilma":                                  # tim! da bigorna
			var k := 1.0 + randf_range(-0.03, 0.03)
			au.tone(2140.0 * k, 2120.0 * k, 0.45, 0.022 * v)
			au.tone(3370.0 * k, 3350.0 * k, 0.26, 0.013 * v)
			au.hit(0.06, 0.09 * v, 3200.0, 1400.0, 1.2)
		"umber":                                  # toc, madeira com madeira
			au.tone(250.0, 170.0, 0.09, 0.05 * v, "triangle")
			au.hit(0.05, 0.10 * v, 900.0, 420.0, 1.4)
		"lana":                                   # a plaina raspando
			au.hit(0.50, 0.035 * v, 2300.0, 3600.0, 0.8)
