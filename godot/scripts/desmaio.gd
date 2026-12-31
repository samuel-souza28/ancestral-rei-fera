class_name Desmaio
extends Node
# A vida do Jin acabou: ele cai (os quadros da cena do despertar, só os do Jin humano), a tela escurece com
# "Você desmaiou" e ele aparece em pé no tapete do Salão da Torre, de olhos fechados; leva a mão à cabeça, abre os olhos
# coçando o cabelo e volta a andar, com pouco mais da metade da vida.
# Quando a Torre tiver o andar dos quartos, é só trocar ACORDA.
const ACORDA := ["salao", Vector2(672, 492)]      # sala e ponto na arte dela
const FOLHA := "res://assets/feral/feral.png"     # 8 direções × 8 quadros: 0-3 cai; os outros não entram aqui
const CAI := 1.9
const APAGA := 1.75             # com a Labareda do Dragão, ele só cai depois que o pano vira cinza
const ESCURO := 3.3
const PARADO := "res://assets/jin/idle_4.webp"      # o parado de frente: 36-83 é ele coçando a cabeça
const QPS := 12.0
const COCA := 36                 # quadro em que a mão começa a subir
const ABRE := 45                 # daqui em diante os olhos já estão abertos
const FIM := 84
const DORME := 2.6               # em pé, de olhos fechados
const VIDA := 0.6

var main: Node
var player: Node2D
var vitals: Vitals
var fase := ""                   # "", apaga (de pé, o cachecol se consome), cai, escuro, dorme, acorda
var t := 0.0
var _folha: Texture2D
var _parado: Texture2D
var _olhos: Sprite2D             # pálpebras fechadas por cima dos quadros 0 a 41 (tools/arte_olhos.py)
var _dados := {}
var _tela: CanvasLayer
var _preto: ColorRect
var _msg: Label


func _process(dt: float) -> void:
	if player == null or vitals == null:
		return
	if fase == "":
		Cachecol.inteiro()
		if vitals.v.hp <= 0.0 and not vitals.fighting_train and not player.special and player.skill == null and player.dash == null and player.jump_z <= 0.0 and player.jump_v <= 0.0:
			var ah = load("res://scripts/albi_habil.gd").atual      # o Casulo da Albi, antes da Lágrima de Fênix
			if not (ah != null and ah.casulo()) and not (Loot.efe != null and Loot.efe.fenix()):
				_cai()
		return
	t += dt
	player.special = true
	vitals.last_hit = vitals.clock           # nada de vida voltando no escuro
	match fase:
		"apaga":
			Cachecol.consome(t)
			if t >= APAGA:
				_vai("cai")
				_som()
		"cai":
			Cachecol.some()
			_preto.color.a = smoothstep(0.9, CAI, t)
			if t >= CAI:
				_vai("escuro")
				_leva()
		"escuro":
			Cachecol.some()
			_preto.color.a = 1.0
			_msg.modulate.a = smoothstep(0.0, 0.7, t) * (1.0 - smoothstep(ESCURO - 0.7, ESCURO - 0.1, t))
			if t >= ESCURO:
				_vai("dorme")
		"dorme":
			_preto.color.a = 1.0 - smoothstep(0.0, 1.3, t)
			if t >= DORME:
				_vai("acorda")
		"acorda":
			Cachecol.renasce(t)
			_preto.color.a = 0.0
			if t >= (FIM - COCA) / QPS:
				_levanta()
	_fecha_olhos()


func _vai(f: String) -> void:
	fase = f
	t = 0.0


func _cai() -> void:
	_vai("apaga" if Loot.current and Loot.current.veste("cachecolfogo") else "cai")
	if _folha == null:
		_folha = load(FOLHA)
	player.special = true
	player.cast = null
	player.torch_hold = 0.0
	player.stagger = 0.0
	player.frio = 0.0
	player.modulate = Color.WHITE
	main.hud_node.visible = false
	_tela = CanvasLayer.new()
	_tela.layer = 15
	add_child(_tela)
	_preto = ColorRect.new()
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.color = Color(0.015, 0.012, 0.02, 0.0)
	_tela.add_child(_preto)
	_msg = Label.new()
	_msg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_msg.text = "Você desmaiou"
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_msg.add_theme_font_override("font", load("res://assets/menu/gaia.woff2"))
	_msg.add_theme_font_size_override("font_size", 40)
	_msg.add_theme_color_override("font_color", Color(0.96, 0.84, 0.58))
	_msg.modulate.a = 0.0
	_tela.add_child(_msg)
	if fase == "cai":
		_som()


func _som() -> void:
	if GameAudio.current:
		GameAudio.current.tone(240, 70, 0.9, 0.06, "sine")
		get_tree().create_timer(0.62).timeout.connect(func():
			if GameAudio.current:
				GameAudio.current.toca_passo("terra_cai", -4.0, 0.72))


# no escuro: os monstros o esquecem e ele aparece no tapete
func _leva() -> void:
	if main.monsters:
		for m in main.monsters.list:
			m.prov = 0.0
	if main.onca:
		for o in main.onca.list:
			o.angry = 0.0
	if main.boss and main.boss.eng:
		main.boss.disengage()
	player.knock = null
	player.dir = 4
	_parado = load(PARADO)
	_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/olhos.json"))
	_olhos = Sprite2D.new()
	_olhos.texture = load("res://assets/jin/olhos_fechados.webp")
	_olhos.centered = false
	_olhos.region_enabled = true
	_olhos.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_olhos.use_parent_material = true
	_olhos.visible = false
	player._spr.add_child(_olhos)
	player._spr.move_child(_olhos, 0)            # as luvas passam na frente
	player.global_position = Interior.mundo(ACORDA[0], ACORDA[1])
	main.torre.sincroniza()
	player._cam.reset_smoothing()
	vitals.v.hp = vitals.mx.hp * (1.0 if Loot.efe != null and Loot.efe.seguro() else VIDA)
	vitals.v.mp = maxf(vitals.v.mp, vitals.mx.mp * VIDA)


func _levanta() -> void:
	fase = ""
	_tela.queue_free()
	_olhos.queue_free()
	_olhos = null
	player.idle_t = FIM / QPS                    # o parado continua de onde a cena parou
	player.special = false
	main.hud_node.visible = true
	main.hud_node.toast("Você acordou no Salão da Torre Ancestral.")


func _quadro() -> int:
	return mini(int(t * QPS), COCA - 1) if fase == "dorme" else mini(COCA + int(t * QPS), FIM - 1)


func _fecha_olhos() -> void:
	if _olhos == null or not (fase in ["dorme", "acorda"]):
		return
	var q = _dados.get(str(_quadro()))
	_olhos.visible = q != null
	if q != null:
		_olhos.region_rect = Rect2(q[0], q[1], q[2], q[3])
		_olhos.offset = Vector2(-128 + q[4], -player.ANCHOR + q[5])


# o quadro que o Jin mostra (player._update_sprite)
func pose():
	if fase == "":
		return null
	if fase in ["dorme", "acorda"]:
		return {"tex": _parado, "cols": 12, "rows": 10, "frame": _quadro(), "k": 1.0, "jin": true}
	var c := 0
	if fase in ["escuro", "cai"]:
		c = 3
	if fase == "cai":
		c = 0 if t < 0.12 else (1 if t < 0.32 else (2 if t < 0.75 else 3))
	return {"tex": _folha, "cols": 8, "rows": 8, "frame": int(player.dir) * 8 + c, "k": 1.0}
