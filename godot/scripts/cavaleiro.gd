# Sir Lourenço, a ronda a cavalo do Reino Nobre. Arte: Free Mounted Knight, de SovDigital (tools/soldados/cavalo.py); as imagens não vão para o git.
class_name Cavaleiro
extends Cidadao

const PASSO := 150.0
const E := 0.80 / 1.35                         # 1 px da arte original = 0,80 do mundo: a cabeça dele fica a uns 200 px do chão
static var _anim := {}
var _quad := -1
var _foi := false                              # andou neste quadro
var _casco := 0.0
var cidade: Node          # a Cidade (sem o tipo: as duas se citariam em círculo e o Godot às vezes carrega pela metade)


func monta(q: String, para: int, tx: Texture2D, floco: Texture2D) -> void:
	if _anim.is_empty():
		_anim = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_cavalo.json"))
	quem = q
	m = {"alt": 190.0}
	base = para
	vista = para
	_alvo = para
	_som = Sprite2D.new()
	_som.texture = floco
	_som.scale = Vector2(210, 70) / floco.get_size()
	_som.modulate = Color(0.04, 0.05, 0.05, 0.9)
	_som.position = Vector2(0, -8)
	add_child(_som)
	_corpo = Sprite2D.new()
	_corpo.texture = tx
	_corpo.region_enabled = true
	_corpo.centered = false
	_corpo.scale = Vector2(E, E)
	_corpo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_corpo)
	_poe_quadro(6)


func _poe(_tam: Vector2) -> void:
	_quad = -1


func _poe_quadro(k: int) -> void:
	var i := vista * 7 + k
	if i == _quad:
		return
	_quad = i
	var q: Array = _anim.q[i]
	_corpo.region_rect = Rect2(q[0], q[1], q[2], q[3])
	_corpo.position = Vector2(q[4], q[5]) * E
	_som.scale.x = (210.0 if vista % 4 != 0 else 130.0) / _som.texture.get_width()      # de lado o cavalo é comprido


func marcha(p: Vector2, rumo: Vector2, dt: float) -> void:
	position = p
	_foi = true
	_t += dt
	_alvo = posmod(int(round((PI / 2.0 - Vector2(rumo.x, rumo.y * 1.35).angle()) / (PI / 4.0))), 8)
	if vista != _alvo:
		_gira += dt
		if _gira > 0.12:
			_gira = 0.0
			vista = posmod(vista + (1 if posmod(_alvo - vista, 8) <= 4 else -1), 8)
	_poe_quadro(int(_t * 9.0) % 6)
	_casco -= dt
	if _casco <= 0.0:                            # pocotó
		_casco = 0.33
		var v := 1.0 - smoothstep(120.0, 640.0, cidade.it.player.global_position.distance_to(global_position))
		if v > 0.02 and GameAudio.current:
			GameAudio.current.hit(0.05, 0.05 * v, 900.0, 420.0, 1.6)
			GameAudio.current.hit(0.05, 0.03 * v, 620.0, 300.0, 1.6)


func anda(dt: float, _jin: Vector2) -> void:
	_papo = maxf(0.0, _papo - dt)
	if _foi:
		_foi = false
		return
	_t += dt
	if vista != _alvo:
		_gira += dt
		if _gira > 0.12:
			_gira = 0.0
			vista = posmod(vista + (1 if posmod(_alvo - vista, 8) <= 4 else -1), 8)
	_poe_quadro(6)
