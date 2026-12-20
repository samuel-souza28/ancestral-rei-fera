class_name Jupiter
extends Node2D
# Mago Júpiter da v508 (placeJupiter/drawJupiter/jupUpdate): fica perto do começo do jogo,
# vira para o Jin quando ele chega a 200 px e bloqueia a passagem (raio 14).
# A conversa (jupBuildScript/jupShow) entra junto com a interface.
const CELL := 102.0
const TALK_SEQ := [0, 1, 2, 1]

var player: Node2D
var solar: Solar
var dir := 4
var speaking := false
var _spr: Sprite2D
var _blob: Sprite2D
var _t0 := Time.get_ticks_msec()


func _ready() -> void:
	position = Vector2(1440, 1254)   # placeJupiter() a partir do começo (1500, 1150)
	_blob = Sprite2D.new()
	_blob.texture = Insects._radial(48, [[0.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.9)], [0.6, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.45)], [1.0, Color(8 / 255.0, 20 / 255.0, 10 / 255.0, 0.0)]])
	_blob.centered = false
	_blob.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_blob.position = Vector2(-22, 1 - 7)
	_blob.scale = Vector2(44.0 / 48.0, 14.0 / 48.0)
	add_child(_blob)
	_spr = Sprite2D.new()
	_spr.texture = load("res://assets/jup/jupiter.png")
	_spr.centered = false
	_spr.region_enabled = true
	_spr.position = Vector2(-51, -100)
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
	var col: int = (4 + int(TALK_SEQ[int(floor(t * 5)) % 4])) if speaking else 0
	_spr.region_rect = Rect2(col * CELL, dir * CELL, CELL, CELL)
	var night: float = solar.state.get("nightness", 0.0) if solar else 0.0
	_blob.modulate.a = 0.55 * maxf(0.0, 1.0 - night * 0.85)


# sombra no chão (GSH): a mancha escura do pé (alfa .55) e o corpo; escurece na sombra das árvores
func gsh_cast(sp: ShadowPass) -> void:
	if not is_visible_in_tree():
		return
	sp.add_sprite(self, _blob, position.y, _blob.modulate.a)
	sp.add_sprite(self, _spr, position.y)
	sp.add_owner(self, position.x, position.y, [_spr])
