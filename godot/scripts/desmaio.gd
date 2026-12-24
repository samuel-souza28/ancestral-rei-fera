class_name Desmaio
extends Node
# A vida do Jin acabou: ele cai (os quadros da cena do despertar, só os do Jin humano), a tela escurece com
# "Você desmaiou" e ele acorda deitado no tapete do Salão da Torre, senta e levanta com pouco mais da metade da vida.
# Quando a Torre tiver o andar dos quartos, é só trocar ACORDA.
const ACORDA := ["salao", Vector2(672, 492)]      # sala e ponto na arte dela
const FOLHA := "res://assets/feral/feral.png"     # 8 direções × 8 quadros: 0-3 cai, 4 sentado; 5-7 são da transformação e não entram aqui
const CAI := 1.9
const ESCURO := 3.3
const DEITADO := 1.7
const SENTADO := 1.5
const VIDA := 0.6

var main: Node
var player: Node2D
var vitals: Vitals
var fase := ""                   # "", cai, escuro, deitado, sentado
var t := 0.0
var _folha: Texture2D
var _tela: CanvasLayer
var _preto: ColorRect
var _msg: Label


func _process(dt: float) -> void:
	if player == null or vitals == null:
		return
	if fase == "":
		if vitals.v.hp <= 0.0 and not vitals.fighting_train and not player.special and player.skill == null and player.dash == null and player.jump_z <= 0.0 and player.jump_v <= 0.0:
			_cai()
		return
	t += dt
	player.special = true
	vitals.last_hit = vitals.clock           # nada de vida voltando no escuro
	match fase:
		"cai":
			_preto.color.a = smoothstep(0.9, CAI, t)
			if t >= CAI:
				_vai("escuro")
				_leva()
		"escuro":
			_preto.color.a = 1.0
			_msg.modulate.a = smoothstep(0.0, 0.7, t) * (1.0 - smoothstep(ESCURO - 0.7, ESCURO - 0.1, t))
			if t >= ESCURO:
				_vai("deitado")
		"deitado":
			_preto.color.a = 1.0 - smoothstep(0.0, 1.3, t)
			if t >= DEITADO:
				_vai("sentado")
		"sentado":
			_preto.color.a = 0.0
			if t >= SENTADO:
				_levanta()


func _vai(f: String) -> void:
	fase = f
	t = 0.0


func _cai() -> void:
	_vai("cai")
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
	player.dir = 2
	player.global_position = Interior.mundo(ACORDA[0], ACORDA[1])
	main.torre.sincroniza()
	player._cam.reset_smoothing()
	vitals.v.hp = vitals.mx.hp * VIDA
	vitals.v.mp = maxf(vitals.v.mp, vitals.mx.mp * VIDA)


func _levanta() -> void:
	fase = ""
	_tela.queue_free()
	player.special = false
	main.hud_node.visible = true
	main.hud_node.toast("Você acordou no Salão da Torre Ancestral.", true)


# o quadro que o Jin mostra (player._update_sprite)
func pose():
	if fase == "":
		return null
	var c := 3
	if fase == "cai":
		c = 0 if t < 0.12 else (1 if t < 0.32 else (2 if t < 0.75 else 3))
	elif fase == "sentado":
		c = 4
	return {"tex": _folha, "cols": 8, "rows": 8, "frame": int(player.dir) * 8 + c, "k": Feral.K if c == 4 else 1.0}
