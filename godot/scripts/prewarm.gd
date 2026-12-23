# Compila os shaders logo no começo: no Godot (modo Compatibilidade) cada shader é compilado na
# primeira vez em que aparece na tela, e no celular isso dá um engasgo curto (o primeiro pato, o
# primeiro vaga-lume, a primeira árvore de âmbar...). Aqui cada um é desenhado uma vez, num ponto
# de 1 px quase transparente junto ao Jin, durante os 3 primeiros quadros.
class_name Prewarm
extends Node2D

const SHADERS := ["amber_glow", "amber_night", "brisa", "brisa_luz", "bush", "fruitleaf", "giant_sway", "jin_shade", "multiply", "plant",
	"shadow_mask", "tallgrass", "tree_plain", "tree_sway", "tree_solid", "tree_amber_hole", "agua_viva", "amber_depth", "wade", "water_reflect", "wet_row", "pano", "portal", "reino", "castelo"]
const TODOS := ["amber_depth", "amber_glow", "amber_night", "beam_back", "bush", "castelo", "cinza", "coruja", "creature_shade", "cristal_luz", "fruitleaf", "giant_sway", "ground", "jin_mask", "jin_shade", "laco", "moldura", "mon_halo", "multiply", "nicho", "occ_mul", "pano", "pico_fundo", "plant", "portal", "reino", "rio_agua", "shadow_mask", "tallgrass", "tree_amber_hole", "tree_plain", "tree_solid", "tree_sway", "wade", "wet_row"]     # game.gd: um por quadro na tela de carregamento
var target: Node2D
var _frames := 0


func _ready() -> void:
	z_index = 4000
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 1))
	var tex := ImageTexture.create_from_image(img)
	var mats: Array = []
	for n in SHADERS:
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/%s.gdshader" % n)
		mats.append(m)
	for b in [CanvasItemMaterial.BLEND_MODE_MIX, CanvasItemMaterial.BLEND_MODE_ADD, CanvasItemMaterial.BLEND_MODE_SUB,
			CanvasItemMaterial.BLEND_MODE_MUL, CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA]:
		var cm := CanvasItemMaterial.new()
		cm.blend_mode = b
		mats.append(cm)
	for m in mats:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.scale = Vector2(0.5, 0.5)
		s.material = m
		s.modulate = Color(1, 1, 1, 0.01)
		add_child(s)
	# o grupo dos reflexos (CanvasGroup) tem um caminho próprio de desenho
	var g := CanvasGroup.new()
	var gm := ShaderMaterial.new()
	gm.shader = load("res://scripts/water_reflect.gdshader")
	g.material = gm
	var gs := Sprite2D.new()
	gs.texture = tex
	gs.modulate = Color(1, 1, 1, 0.01)
	g.add_child(gs)
	add_child(g)


func _process(_dt: float) -> void:
	if target:
		global_position = target.global_position
	_frames += 1
	if _frames > 3:
		queue_free()
