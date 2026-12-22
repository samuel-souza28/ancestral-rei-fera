class_name Jupiter
extends Node2D
# Mago Júpiter da v508 (placeJupiter/drawJupiter/jupUpdate): fica perto do começo do jogo,
# vira para o Jin quando ele chega a 200 px e bloqueia a passagem (raio 14).
# A conversa (jupBuildScript/jupShow) entra junto com a interface.
const CELL := 102.0
# folha nova (tools/arte_jupiter.py): 5 x 4 células de 306 px, 3 px por px do mundo; a esquerda é espelhada
const FOLHA := 306.0
const PARADO := [4, 3, 2, 15, 0, 15, 2, 3]            # N, NE, L, SE, S, SO, O, NO
const FRENTE := {"olho": 7, "fala": [0, 5], "gesto": [6, 16]}
const LADO := {"olho": 10, "fala": [15, 8], "gesto": [9, 17]}
const TAM := 1.26                                     # da altura do Jin, sem contar a ponta do chapéu
const CENAS := {"triste": 14, "aponta": 13}

var player: Node2D
var solar: Solar
var dir := 4
var speaking := false
var cena := ""                 # pose da história: "triste", "ajoelha", "aponta"
var olha := -1                 # direção pedida pela história (-1: olha para o Jin)
var _joelho := 0.0
var _spr: Sprite2D
var _blob: Sprite2D
var _antes := 0.0
var _t0 := Time.get_ticks_msec()


func _ready() -> void:
	position = Vector2(1440, 1254)   # placeJupiter() a partir do começo (1500, 1150)
	_blob = Sprite2D.new()
	_blob.texture = Insects._radial(48, [[0.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.9)], [0.6, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.45)], [1.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.0)]])
	_blob.centered = false
	_blob.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_blob.position = Vector2(-28, 1 - 9)
	_blob.scale = Vector2(56.0 / 48.0, 18.0 / 48.0)
	add_child(_blob)
	_spr = Sprite2D.new()
	_spr.texture = load("res://assets/jup/jupiter.png")
	_spr.centered = false
	_spr.region_enabled = true
	_spr.position = Vector2(-51, -100) * TAM
	_spr.scale = Vector2(CELL, CELL) / FOLHA * TAM
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_spr)


static func dir_to(dx: float, dy: float) -> int:
	var k := posmod(int(round(atan2(dy, dx) / (PI / 4.0))), 8)
	return [2, 3, 4, 5, 6, 7, 0, 1][k]


func blocked_at(px: float, py: float) -> bool:
	return Vector2(px - position.x, py - position.y).length() < 14.0


func near() -> bool:
	return player != null and player.global_position.distance_to(position) < 90.0


func update() -> void:
	var t := (Time.get_ticks_msec() - _t0) * 0.001
	if player:
		var d := player.global_position.distance_to(position)
		if d < 200.0:
			dir = dir_to(player.global_position.x - position.x, player.global_position.y - position.y)
	if olha >= 0:
		dir = olha
	var c := _celula(t)
	_spr.region_rect = Rect2((c % 5) * FOLHA, floorf(c / 5.0) * FOLHA, FOLHA, FOLHA)
	var ar := 1.0 + 0.0045 * sin(t * 1.9)                 # respira, com os pés firmes
	_spr.scale.y = CELL / FOLHA * TAM * ar
	_spr.position.y = -100.0 * TAM * ar
	var night: float = solar.state.get("nightness", 0.0) if solar else 0.0
	_blob.modulate.a = 0.55 * maxf(0.0, 1.0 - night * 0.85)


func _celula(t: float) -> int:
	var dt := t - _antes
	_antes = t
	_joelho = move_toward(_joelho, 1.0 if cena == "ajoelha" else 0.0, dt / 0.5)
	var esq := dir >= 5
	if _joelho > 0.0 or cena == "triste":
		esq = player != null and player.global_position.x < position.x
	_spr.flip_h = esq and cena != "aponta"
	if _joelho > 0.0:
		return 12 if _joelho > 0.7 else 11
	if CENAS.has(cena):
		return CENAS[cena]
	var pisca := fmod(t, 4.1) < 0.13
	var fala := speaking and dir >= 2 and dir <= 6
	if fala or dir == 3 or dir == 5:
		var p: Dictionary = FRENTE if dir == 4 else LADO
		if fala:
			var par: Array = p.gesto if fmod(t, 4.6) > 2.5 else p.fala       # de vez em quando ergue a mão
			return par[[0, 1, 0, 1, 1][int(t * 7.0) % 5]]
		return p.olho if pisca else int(PARADO[dir])
	if dir == 4 and pisca:
		return FRENTE.olho
	return PARADO[dir]


# sombra no chão (GSH): a mancha escura do pé (alfa .55) e o corpo; escurece na sombra das árvores
func gsh_cast(sp: ShadowPass) -> void:
	if not is_visible_in_tree():
		return
	sp.add_sprite(self, _blob, position.y, _blob.modulate.a)
	sp.add_sprite(self, _spr, position.y)
	sp.add_owner(self, position.x, position.y, [_spr])
