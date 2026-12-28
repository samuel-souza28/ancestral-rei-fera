# Soldado do Reino Nobre: parado no posto, respirando. Diferente dos cidadãos, não fica encarando ninguém: só se vira para quem fala com ele e depois volta à posição.
# Arte: Free Knight, de SovDigital, recolorida e com penacho (tools/soldados). As imagens não vão para o git.
class_name Soldado
extends Cidadao

# túnica, aço (a = quanto), penacho (cor, tamanho; 0 = sem), altura
const PATENTES := {
	"augusto": [Color8(26, 34, 84), Color(0.84, 0.67, 0.31, 0.80), Color8(250, 250, 244), 1.35, 1.07],
	"heitor": [Color8(30, 46, 108), Color(0.84, 0.67, 0.31, 0.42), Color8(200, 32, 42), 1.25, 1.05],
	"ivana": [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color.WHITE, 0.0, 1.0],      # Major Ivana: arte própria (armadura de mulher, penacho e trança no desenho), data/ivana_anim.json
	"ramiro": [Color8(30, 72, 168), Color(0.77, 0.80, 0.86, 0.30), Color8(206, 38, 46), 1.05, 1.03],
	"lucio": [Color8(36, 84, 186), Color(0.77, 0.80, 0.86, 0.20), Color8(244, 196, 66), 0.95, 1.01],
	"bras": [Color8(38, 92, 190), Color(0.47, 0.44, 0.41, 0.55), Color8(48, 102, 208), 0.80, 1.02],
	"tadeu": [Color8(44, 102, 200), Color(0, 0, 0, 0), Color8(240, 240, 240), 0.60, 1.0],
	"guto": [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color.WHITE, 0.0, 1.0],
	"dante": [Color8(64, 122, 190), Color(0.59, 0.55, 0.50, 0.30), Color.WHITE, 0.0, 0.98],
	"vito": [Color8(120, 158, 200), Color(0.55, 0.50, 0.44, 0.45), Color.WHITE, 0.0, 0.93]}
const ALTO := 0.5 * 0.95                       # Guto fica com 152 px de altura (o Jin tem 118; um homem da cidade, uns 145)
const PASSO := 62.0                            # ronda, em px por segundo
const CORRE := 150.0
const ALCANCE := 78.0                          # do golpe
static var _folha := {}
static var _anim := {}
static var _anim_iv := {}
var _an: Dictionary                            # animações deste soldado (a Ivana tem as dela)
static var _sh_s: Shader
static var _sh_m: Shader
var _pena: Sprite2D
var _mov: Sprite2D                             # corpo em movimento (atlas próprio); o parado é o _corpo
var _mat_m: ShaderMaterial
var _e := 0.5
var _qual := ""                                # animação de agora ("" = parado)
var _aq := -1
# luta
var time_c := "reino"
var raio_c := 24.0
var cidade: Node          # a Cidade (sem o tipo: as duas se citariam em círculo e o Godot às vezes carrega pela metade)
var estado := "posto"                          # posto, ronda, treino, persegue, golpe, dano, caido, volta
var vida := 100.0
var vida_max := 100.0
var alvo_c: Node2D
var parceiro: Soldado                          # treino
var folego := 100.0                            # do treino: quem perde o fôlego para e descansa
var _ta := 0.0
var _espera := 0.0
var _bateu := false
var _clarao := 0.0
var _busca := 0.0
var _sorriso := 0.0
var casa := Vector2.ZERO                       # posto, para onde volta


func monta(q: String, para: int, tx: Texture2D, floco: Texture2D) -> void:
	if _folha.is_empty():
		_folha = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_soldados.json"))
		_anim = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_soldados_anim.json"))
		_sh_s = load("res://scripts/soldado.gdshader")
		_sh_m = load("res://scripts/soldado_mov.gdshader")
		_anim_iv = JSON.parse_string(FileAccess.get_file_as_string("res://data/ivana_anim.json"))
	quem = q
	_an = _anim_iv if q == "ivana" else _anim
	m = _folha
	base = para
	vista = para
	_alvo = para
	_t = randf() * 20.0
	var p: Array = PATENTES[q]
	_e = ALTO * float(p[4])
	vida_max = 100.0 + 60.0 * float(p[3])
	vida = vida_max
	_som = Sprite2D.new()
	_som.texture = floco
	_som.scale = Vector2(126, 40) * float(p[4]) / floco.get_size()
	_som.modulate = Color(0.04, 0.05, 0.05, 0.9)
	_som.position = Vector2(0, -4)
	add_child(_som)
	_corpo = Sprite2D.new()
	_corpo.texture = tx
	_corpo.region_enabled = true
	_corpo.region_rect = Rect2(0, 0, m.w, m.h)
	_corpo.centered = false
	_corpo.scale = Vector2(_e, _e)
	_corpo.position = -Vector2(m.px, m.py) * _e
	_corpo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat = ShaderMaterial.new()
	_mat.shader = _sh_s
	_mat.set_shader_parameter("folha", tx)
	_mat.set_shader_parameter("masc", load("res://assets/reino/sold_masc.png"))
	_mat.set_shader_parameter("tam", Vector2(m.w, m.h))
	_corpo.material = _mat
	add_child(_corpo)
	_mov = Sprite2D.new()
	_mov.region_enabled = true
	_mov.centered = false
	_mov.visible = false
	_mov.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mov.scale = Vector2.ONE * _e * 2.1 / float(_anim.esc)
	if quem == "ivana":
		_corpo.visible = false
		_mov.visible = true
	_mat_m = ShaderMaterial.new()
	_mat_m.shader = _sh_m
	_mov.material = _mat_m
	add_child(_mov)
	for mt in [_mat, _mat_m]:
		mt.set_shader_parameter("tunica", p[0])
		mt.set_shader_parameter("aco", p[1])
	if float(p[3]) > 0.0:
		_pena = Sprite2D.new()
		_pena.texture = load("res://assets/reino/sold_pena.webp")
		_pena.region_enabled = true
		_pena.centered = false
		_pena.offset = Vector2(-116, -124)
		_pena.modulate = p[2]
		_pena.scale = Vector2.ONE * _e * float(p[3]) / 1.35
		_pena.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(_pena)
	Combate.entra(self)
	if quem == "ivana":
		_anima("")
	_olha_para()


func _exit_tree() -> void:
	Combate.sai(self)


func _olha_para() -> void:
	_mat.set_shader_parameter("vista", float(vista))
	if quem == "ivana" and not _qual in ["anda", "golpe"]:
		_aq = -1
		_quadro(0)
	if _pena:
		_pena.region_rect = Rect2(vista * 232.0, 0, 232, 168)
		move_child(_pena, 1 if vista == 0 or vista == 1 or vista == 7 else get_child_count() - 1)      # de frente o penacho nasce atrás do elmo


func _poe(_tam: Vector2) -> void:
	_olha_para()


# troca de animação; a folha dela só é pedida quando alguém por perto precisa
func _anima(q: String) -> bool:
	if quem == "ivana":
		return _anima_iv(q)
	if q == _qual:
		return true
	if q != "":
		var c := "res://assets/reino/sold_%s" % q
		var tx: Texture2D = cidade.folha_da_tropa(c + ".webp") if cidade else load(c + ".webp")
		var mk: Texture2D = cidade.folha_da_tropa(c + "_m.png") if cidade else load(c + "_m.png")
		if tx == null or mk == null:
			return false
		_mov.texture = tx
		_mat_m.set_shader_parameter("masc", mk)
	_qual = q
	_ta = 0.0
	_aq = -1
	_mov.visible = q != ""
	_corpo.visible = q == ""
	return true


# a Ivana: andar e golpe com arte dela; parada, levando golpe ou caída usa o quadro parado (caída, deitada no chão)
func _anima_iv(q: String) -> bool:
	if q == _qual and _mov.texture != null:
		return true
	var k := q if q in ["anda", "golpe"] else "parado"
	var c := "res://assets/reino/ivana_%s.webp" % ("golpe" if k == "golpe" else "anda")
	var tx: Texture2D = cidade.folha_da_tropa(c) if cidade else load(c)
	if tx == null:
		return false
	_mov.texture = tx
	_mat_m.set_shader_parameter("masc", load("res://assets/reino/ivana_m.png"))
	_mov.scale = Vector2.ONE * _e * 2.1 / float(_an[k].esc)
	_qual = q
	_ta = 0.0
	_aq = -1
	_mov.visible = true
	_corpo.visible = false
	rotation = 0.0
	if k == "parado":
		_quadro(0)
	return true


func _quadro(k: int) -> void:
	var nome := _qual
	if quem == "ivana" and not nome in ["anda", "golpe"]:
		nome = "parado"
	if not _an.has(nome):
		return
	var a: Dictionary = _an[nome]
	var i := vista * int(a.n) + clampi(k, 0, int(a.n) - 1)
	if a.has("ini"):                              # a caminhada tem número de quadros próprio em cada direção (tools/soldados/anda_video.py)
		i = int(a.ini[vista]) + k % int(a.nd[vista])
	if i == _aq:
		return
	_aq = i
	var q: Array = a.q[i]
	_mov.region_rect = Rect2(q[0], q[1], q[2], q[3])
	_mov.position = Vector2(q[4], q[5]) * _mov.scale.x
	_mov.flip_h = q.size() > 8 and bool(q[8])          # vistas 5 a 7 da Ivana: espelho de 3 a 1
	if _mov.flip_h:
		_mov.position.x = -(float(q[4]) + float(q[2])) * _mov.scale.x
	if _pena:
		_pena.visible = q.size() > 6 and q[6] != null
		if _pena.visible:
			_pena.position = Vector2(q[6], q[7]) * _mov.scale.x


func vivo() -> bool:
	return estado != "caido"


# ---------------------------------------------------------------- ronda e treino (quem leva é a Cidade)
# passo da ronda: a Cidade diz onde ele está e para que lado vai
func marcha(p: Vector2, rumo: Vector2, dt: float) -> void:
	position = p
	_alvo = _rumo(rumo)
	_vira_aos_poucos(dt)
	if _anima("anda"):
		_passada(PASSO * dt)
	else:
		_respira(dt)


# o quadro segue o chão andado, para o pé apoiado não escorregar: px de mundo por volta (dois passos), na altura do Guto
func _passada(px: float) -> void:
	var n := int(_an.anda.nd[vista])
	_ta = fmod(_ta + px / ((92.0 if n > 6 else 58.0) * _e / ALTO), 1.0)
	_quadro(int(_ta * n))


func _rumo(v: Vector2) -> int:
	return posmod(int(round((PI / 2.0 - Vector2(v.x, v.y * 1.35).angle()) / (PI / 4.0))), 8)


func _vira_aos_poucos(dt: float) -> void:
	if vista != _alvo:
		_gira += dt
		if _gira > 0.09:
			_gira = 0.0
			vista = posmod(vista + (1 if posmod(_alvo - vista, 8) <= 4 else -1), 8)
			_olha_para()


func _respira(dt: float) -> void:
	_anima("")
	_vira_aos_poucos(dt)
	var r := sin(_t * 1.45)
	_mat.set_shader_parameter("resp", r)
	_mat.set_shader_parameter("vento", sin(_t * 1.1) * 0.65 + sin(_t * 2.2 + 1.0) * 0.35)
	if _pena:
		_pena.visible = true
		_pena.position = (Vector2(m.alto[vista][0], m.alto[vista][1]) - Vector2(m.px, m.py + 1.7 * r)) * _e
		_pena.rotation = 0.035 * sin(_t * 1.3) + 0.02 * sin(_t * 2.7 + 0.6)


# ---------------------------------------------------------------- luta
# devolve true quando a luta manda no corpo dele (a ronda espera)
func luta(dt: float) -> bool:
	if _clarao > 0.0:
		_clarao = maxf(0.0, _clarao - dt * 5.0)
		_mat_m.set_shader_parameter("clarao", _clarao * 0.6)
	_espera = maxf(0.0, _espera - dt)
	match estado:
		"golpe":
			if not _anima("golpe"):
				return true
			_ta += dt
			var k := int(_ta * 11.0)
			_quadro(k)
			if k >= 5 and not _bateu:
				_bateu = true
				_som_c("corta")
				Combate.golpeia(self, alvo_c, 12.0 + 8.0 * float(PATENTES[quem][3]) + randf() * 6.0, ALCANCE)
			if k >= 8:
				estado = "treino" if parceiro else "persegue"
				_espera = 0.5 + randf() * 0.9
			return true
		"dano":
			if not _anima("dano"):
				return true
			_ta += dt
			_quadro(int(_ta * 10.0))
			if _ta > 0.34:
				estado = "treino" if parceiro else "persegue"
			return true
		"caido":
			_ta += dt
			if _anima("cai"):
				_quadro(int(_ta * 8.0))
				if quem == "ivana":                    # sem desenho de queda: ela tomba de lado
					rotation = (-1.0 if vista < 4 else 1.0) * 1.35 * smoothstep(0.0, 0.45, _ta)
			if _ta > 9.0:                      # os companheiros o levam: volta ao posto refeito
				modulate.a = maxf(0.0, 1.0 - (_ta - 9.0) / 1.5)
			return true
		"persegue":
			if alvo_c == null or not is_instance_valid(alvo_c) or not alvo_c.vivo() or position.distance_to(casa) > 900.0:
				alvo_c = Combate.inimigo_de(self, 420.0)
				if alvo_c == null:
					estado = "volta"
					return true
			var v := alvo_c.global_position - global_position
			_alvo = _rumo(v)
			if Vector2(v.x, v.y * 1.35).length() < ALCANCE * 0.86 + float(alvo_c.raio_c):
				_vira_aos_poucos(dt)
				if _espera <= 0.0:
					_golpe()
				else:
					_respira(dt)
			else:
				_corre_para(alvo_c.global_position, CORRE, dt)
			return true
		"volta":
			if position.distance_to(casa) < 6.0:
				estado = "posto"
				_alvo = base
				vida = vida_max
				return false
			_corre_para(cidade.o + (casa - cidade.o) if cidade else casa, PASSO * 1.5, dt)
			_procura(dt)
			return true
	_procura(dt)
	return estado == "persegue"


func _procura(dt: float) -> void:
	_busca -= dt
	if _busca > 0.0 or parceiro:
		return
	_busca = 0.35
	var a := Combate.inimigo_de(self, 340.0)
	if a:
		if estado == "posto" or estado == "ronda":
			casa = position
		alvo_c = a
		estado = "persegue"


func _golpe() -> void:
	estado = "golpe"
	_bateu = false
	_anima("")
	_ta = 0.0


func _corre_para(p: Vector2, v: float, dt: float) -> void:
	var d := (p - position)
	if d.length() < 2.0:
		position = p
		return
	d = d.normalized()
	for a in [0.0, 0.7, -0.7, 1.4, -1.4]:         # contorna o que estiver no caminho
		var q := position + d.rotated(a) * v * dt
		if cidade == null or not cidade.barra(q - cidade.o + d.rotated(a) * 14.0):
			position = q
			_alvo = _rumo(d.rotated(a))
			break
	_vira_aos_poucos(dt)
	if _anima("anda"):
		_passada(v * dt * 0.8)


# recebe um golpe. O escudo segura parte deles, se vierem da frente
func leva(dano: float, de: Node2D) -> void:
	if not vivo():
		return
	var v := de.global_position - global_position
	var frente := absf(angle_difference(_ang(vista), Vector2(v.x, v.y * 1.35).angle())) < 1.2
	_faisca(v)
	if frente and randf() < 0.42:
		_som_c("escudo")
		_clarao = 0.25
		if parceiro:
			folego -= 5.0
		return
	_som_c("aco")
	_clarao = 1.0
	if parceiro:                                  # treino: ninguém se fere
		folego -= 14.0 + randf() * 8.0
	else:
		vida -= dano
		if alvo_c == null or not is_instance_valid(alvo_c):
			if estado == "posto" or estado == "ronda":
				casa = position
			alvo_c = de
		if vida <= 0.0:
			estado = "caido"
			_anima("")
			_ta = 0.0
			_som_c("cai")
			return
	if estado != "golpe" or randf() < 0.5:
		estado = "dano"
		_anima("")


func _faisca(v: Vector2) -> void:
	var f := CPUParticles2D.new()
	f.texture = _som.texture
	f.one_shot = true
	f.explosiveness = 1.0
	f.amount = 9
	f.lifetime = 0.34
	f.position = v.normalized() * 24.0 + Vector2(0, -78) * _e / ALTO
	f.direction = Vector2(0, -1)
	f.spread = 90.0
	f.gravity = Vector2(0, 420)
	f.initial_velocity_min = 60.0
	f.initial_velocity_max = 170.0
	var g := 2.0 / float(_som.texture.get_width())
	f.scale_amount_min = g * 1.2
	f.scale_amount_max = g * 2.6
	var r := Gradient.new()
	r.set_color(0, Color(1.0, 0.95, 0.75, 1.0))
	r.set_color(1, Color(1.0, 0.55, 0.15, 0.0))
	f.color_ramp = r
	f.material = CanvasItemMaterial.new()
	(f.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(f)
	f.emitting = true
	get_tree().create_timer(0.8).timeout.connect(f.queue_free)


func _som_c(q: String) -> void:
	var au := GameAudio.current
	if au == null or cidade == null:
		return
	var v := 1.0 - smoothstep(120.0, 760.0, cidade.it.player.global_position.distance_to(global_position))
	if v <= 0.02:
		return
	var k := 1.0 + randf_range(-0.06, 0.06)
	match q:
		"corta":
			au.hit(0.16, 0.05 * v, 900.0, 2600.0, 1.1)
		"aco":
			au.tone(1900.0 * k, 1780.0 * k, 0.30, 0.030 * v)
			au.tone(3150.0 * k, 3000.0 * k, 0.20, 0.018 * v)
			au.hit(0.06, 0.07 * v, 2800.0, 1500.0, 0.9)
		"escudo":
			au.hit(0.10, 0.11 * v, 520.0, 220.0, 1.2)
			au.tone(720.0 * k, 610.0 * k, 0.16, 0.022 * v)
		"cai":
			au.hit(0.30, 0.13 * v, 300.0, 90.0, 0.9)
			au.hit(0.22, 0.05 * v, 2400.0, 1200.0, 0.9)


# treino: os dois se encaram, trocam golpes e, quando um cansa, param para respirar
func treina(dt: float) -> void:
	if _papo > 0.0 or (parceiro and parceiro._papo > 0.0):
		_respira(dt)
		return
	if estado == "golpe" or estado == "dano":
		luta(dt)
		return
	estado = "treino"
	if _clarao > 0.0:
		_clarao = maxf(0.0, _clarao - dt * 5.0)
	_espera = maxf(0.0, _espera - dt)
	alvo_c = parceiro
	_alvo = _rumo(parceiro.global_position - global_position)
	_respira(dt)
	if folego <= 0.0 or parceiro.folego <= 0.0:
		_sorriso += dt
		if _sorriso > 6.5:
			_sorriso = 0.0
			folego = 100.0
			parceiro.folego = 100.0
			parceiro._sorriso = 0.0
			_espera = 0.8
			parceiro._espera = 1.4
		return
	if _espera <= 0.0 and vista == _alvo and parceiro.estado != "golpe":
		_golpe()


func anda(dt: float, _jin: Vector2) -> void:
	_t += dt
	if _papo > 0.0:
		_papo -= dt
		if _papo <= 0.0:
			_alvo = base
	if parceiro and is_instance_valid(parceiro):
		treina(dt)
	elif not luta(dt) and estado != "ronda":
		_respira(dt)
