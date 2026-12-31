extends Control
# Os botões das Ancestrais (até dois), acima do arco das habilidades: aparecem e somem junto com ele. O ícone é o mesmo da Árvore Elemental.
const Regras := preload("res://scripts/elemental.gd")
var hud
var anc
var _tex: Texture2D
var _aperta := ""
var _brilho := {}
var _antes := {}
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tex = load("res://assets/hud/elemental.png")


func _lugares() -> Dictionary:
	var d := {}
	var l: Array = anc.prontas()
	var u := Vector2.from_angle(deg_to_rad(-49.0))
	var n := Vector2(u.y, -u.x)
	var bh: float = hud.skills.bw * 253.0 / 780.0
	for i in l.size():
		d[l[i]] = hud.skills.center + hud.skills._des + n * (bh / 2.0 + 30.0) + u * ((i - (l.size() - 1) / 2.0) * 74.0)
	return d


func toque(p: Vector2) -> String:
	if anc == null or not hud.skills.ativo():
		return ""
	var l := _lugares()
	for e in l:
		if p.distance_to(l[e]) < 36.0:
			return e
	return ""


func aperta(e: String) -> void:
	_aperta = e
	if e != "" and not anc.chama(e) and GameAudio.current:
		GameAudio.current.tone(240, 180, 0.10, 0.03, "triangle")


func _process(dt: float) -> void:
	_t += dt
	if anc == null and Passivas.current and Passivas.current.el != null:
		anc = Passivas.current.el.anc
	visible = anc != null and hud.skills.visible and not anc.prontas().is_empty()
	if visible:
		modulate.a = hud.skills.modulate.a
		queue_redraw()


func _draw() -> void:
	if anc == null:
		return
	var l := _lugares()
	for e in l:
		var p: Vector2 = l[e]
		var falta: float = anc.cd.get(e, 0.0)
		var ok: bool = anc.pode(e)
		var r := 30.0 * (0.93 if _aperta == e else 1.0)
		if falta <= 0.0 and float(_antes.get(e, 0.0)) > 0.0:
			_brilho[e] = _t
		_antes[e] = falta
		var cor: Color = Regras.ELEMENTOS[e][1]
		if ok or anc.agora == e:
			for k in 3:
				draw_circle(p, r + 4.0 + k * 3.5, Color(cor, (0.16 - k * 0.045) * (0.75 + 0.25 * sin(_t * 3.0))), true, -1.0, true)
		draw_texture_rect_region(_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(1920, Regras.ORDEM.find(e) * 192, 192, 192), Color.WHITE if ok or falta > 0.0 or anc.agora == e else Color(0.5, 0.5, 0.5))
		if falta > 0.0 and anc.agora != e:
			var q := clampf(falta / maxf(1.0, float(anc.DESCANSO)), 0.0, 1.0)
			var pt := PackedVector2Array([p])
			var n := maxi(2, int(ceil(q * 40.0)))
			for i in n + 1:
				pt.append(p + Vector2.from_angle(-PI / 2.0 - TAU * q * i / n) * (r - 1.0))
			draw_colored_polygon(pt, Color(0.02, 0.03, 0.05, 0.66))
		draw_arc(p, r + 1.0, 0, TAU, 48, Color("#2a1a0e"), 4.6, true)
		draw_arc(p, r + 1.0, 0, TAU, 48, Color("#d9a94e") if ok or anc.agora == e else Color("#8a6a3c"), 2.6, true)
		var b := _t - float(_brilho.get(e, -9.0))
		if b < 0.5:
			draw_arc(p, r + 2.0 + 16.0 * b, 0, TAU, 48, Color(cor.lerp(Color.WHITE, 0.4), 1.0 - b * 2.0), 3.0, true)
