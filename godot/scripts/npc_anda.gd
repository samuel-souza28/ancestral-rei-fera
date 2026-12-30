# NPC do Reino que anda (1.3.1): arte nova do Gemini, 5 vistas (as outras 3 são espelho), parado e 12 quadros de caminhada
# (tools/npc_video.py -> assets/reino/anda_NOME.webp, data/anda_NOME.json). Quem leva pelo passeio é a Cidade (data/reino_passeios.json).
extends Cidadao                               # sem class_name: classe nova não entra por atualização (.pck); quem usa faz preload

const QUEM := ["rosa", "bento", "iris", "zaira", "brena", "bia", "caio", "nico", "teo", "mila", "livia"]
const ALTURA := {"rosa": 136.0, "bento": 136.0, "iris": 118.0, "zaira": 134.0, "brena": 134.0, "bia": 94.0, "caio": 110.0, "nico": 98.0, "teo": 77.0, "mila": 110.0, "livia": 96.0}      # px no jogo, como os cidadãos; a Íris tem a altura do Jin (118)
const PASSO := 50.0                            # px por segundo
const PASSADA := 104.0                         # chão andado em um ciclo (dois passos)
static var _an := {}
var _a: Dictionary
var _e := 0.5
var _mov: Sprite2D
var _andou := 0.0                              # > 0: está andando (a Cidade chamou marcha agora há pouco)
var _ta := 0.0
var _aq := -1


static func tem(q: String) -> bool:
	return q in QUEM and ResourceLoader.exists("res://assets/reino/anda_%s.webp" % q)


func monta(q: String, para: int, tx: Texture2D, floco: Texture2D) -> void:
	quem = q
	if not _an.has(q):
		_an[q] = JSON.parse_string(FileAccess.get_file_as_string("res://data/anda_%s.json" % q))
	_a = _an[q]
	m = {"alt": ALTURA.get(q, 134.0)}
	_e = float(m.alt) / float(_a.alt)
	base = para
	vista = para
	_alvo = para
	_t = randf() * 20.0
	_olha = 4.0 + randf() * 8.0
	_som = Sprite2D.new()
	_som.texture = floco
	_som.scale = Vector2(float(m.alt) * 0.62, float(m.alt) * 0.2) / floco.get_size()
	_som.modulate = Color(0.04, 0.05, 0.05, 0.85)
	_som.position = Vector2(1, -1)
	add_child(_som)
	_mov = Sprite2D.new()
	_mov.texture = tx
	_mov.region_enabled = true
	_mov.centered = false
	_mov.scale = Vector2.ONE * _e
	_mov.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_mov)
	_corpo = _mov
	_quadro("parado", 0)


func _quadro(nome: String, k: int) -> void:
	var a: Dictionary = _a[nome]
	var i := vista * int(a.n) + clampi(k, 0, int(a.n) - 1)
	if a.has("ini"):
		i = int(a.ini[vista]) + k % int(a.nd[vista])
	i += 100000 if nome == "parado" else 0
	if i == _aq:
		return
	_aq = i
	var q: Array = a.q[i % 100000]
	_mov.region_rect = Rect2(q[0], q[1], q[2], q[3])
	_mov.flip_h = bool(q[8])
	_mov.position = Vector2(-(float(q[4]) + float(q[2])) if _mov.flip_h else float(q[4]), float(q[5])) * _e


func _poe(_tam: Vector2) -> void:
	_quadro("parado", 0)


func _olhando_longe() -> void:              # teste: vira já, sem esperar
	_aq = -1
	_quadro("parado", 0)


# um passo do passeio: a Cidade diz onde está e para que lado vai
func marcha(p: Vector2, rumo: Vector2, dt: float) -> void:
	position = p
	_andou = 0.25
	_alvo = posmod(int(round((PI / 2.0 - Vector2(rumo.x, rumo.y * 1.35).angle()) / (PI / 4.0))), 8)
	if vista != _alvo:
		_gira += dt
		if _gira > 0.09:
			_gira = 0.0
			vista = posmod(vista + (1 if posmod(_alvo - vista, 8) <= 4 else -1), 8)
	_ta = fmod(_ta + PASSO * dt / (PASSADA * clampf(float(m.alt) / 124.0, 0.62, 1.0)), 1.0)      # perna curta, passo curto
	_quadro("anda", int(_ta * 12.0))


func anda(dt: float, jin: Vector2) -> void:
	if _andou > 0.0:
		_andou -= dt
		_papo = maxf(0.0, _papo - dt)
		if _papo <= 0.0:
			return
	_t += dt
	_papo = maxf(0.0, _papo - dt)
	var d := (jin - global_position).length()
	if d < 175.0:
		_perto = 2.6
		if _papo > 0.0 or absf(angle_difference(_ang(_alvo), _ang_de(jin))) > 0.52:
			_vira(jin)
	elif _perto > 0.0:
		_perto -= dt
		if _perto <= 0.0:
			_alvo = base
			_olha = 3.0 + randf() * 5.0
	else:
		_olha -= dt
		if _olha <= 0.0:
			_alvo = base if _alvo != base else posmod(base + (1 if randf() < 0.5 else -1), 8)
			_olha = 2.2 + randf() * 2.0 if _alvo != base else 5.0 + randf() * 9.0
	if vista != _alvo:
		_gira += dt
		if _gira > 0.075:
			_gira = 0.0
			vista = posmod(vista + (1 if posmod(_alvo - vista, 8) <= 4 else -1), 8)
	_quadro("parado", 0)
	_mov.scale.y = _e * (1.0 + 0.007 * sin(_t * 1.6))          # respira
	_mov.position.y = float(_a.parado.q[vista][5]) * _mov.scale.y
