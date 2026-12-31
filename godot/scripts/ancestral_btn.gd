extends Control
# Os botões da Árvore Elemental na luta: até 4 poderes em fila, acima do arco das habilidades, e as Ancestrais (até 2) acima deles. Aparecem e somem com o arco.
const Regras := preload("res://scripts/elemental.gd")
var hud
var anc
var lut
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


func _fila(d: Dictionary, l: Array, longe: float, passo: float, r: float) -> void:
	var u := Vector2.from_angle(deg_to_rad(-49.0))
	var n := Vector2(u.y, -u.x)
	var bh: float = hud.skills.bw * 253.0 / 780.0
	for i in l.size():
		d[l[i]] = [hud.skills.center + hud.skills._des + n * (bh / 2.0 + longe) + u * ((i - (l.size() - 1) / 2.0) * passo), r]


func _botoes() -> Dictionary:                    # id: [centro, raio]
	var d := {}
	if anc == null:
		return d
	var p: Array = anc.pod.el.barra_viva()
	_fila(d, p, 26.0, 62.0, 25.0)
	_fila(d, anc.prontas().map(func(e): return e + "10"), 30.0 if p.is_empty() else 88.0, 74.0, 30.0)
	return d


func _lugares() -> Dictionary:                    # só as Ancestrais, pelo elemento (testes)
	var d := {}
	var b := _botoes()
	for id in b:
		if id.ends_with("10"):
			d[Regras.elem(id)] = b[id][0]
	return d


func toque(p: Vector2) -> String:
	if anc == null or not hud.skills.ativo():
		return ""
	var b := _botoes()
	for id in b:
		if p.distance_to(b[id][0]) < b[id][1] + 5.0:
			return id
	return ""


func aperta(id: String) -> void:
	_aperta = id
	if id != "" and not (anc.chama(Regras.elem(id)) if id.ends_with("10") else lut.usa(id)) and GameAudio.current:
		GameAudio.current.tone(240, 180, 0.10, 0.03, "triangle")


func _process(dt: float) -> void:
	_t += dt
	if anc == null and Passivas.current and Passivas.current.el != null:
		anc = Passivas.current.el.anc
		lut = Passivas.current.el.lut
	visible = anc != null and hud.skills.visible
	if visible:
		modulate.a = hud.skills.modulate.a
		queue_redraw()


func _draw() -> void:
	var b := _botoes()
	for id in b:
		var p: Vector2 = b[id][0]
		var e := Regras.elem(id)
		var a: bool = id.ends_with("10")
		var falta: float = anc.cd.get(e, 0.0) if a else lut.cd.get(id, 0.0)
		var todo: float = anc.DESCANSO if a else lut.cd_max.get(id, 1.0)
		var ok: bool = anc.pode(e) if a else lut.pode(id)
		var usa: bool = a and anc.agora == e
		var r: float = b[id][1] * (0.93 if _aperta == id else 1.0)
		if falta <= 0.0 and float(_antes.get(id, 0.0)) > 0.0:
			_brilho[id] = _t
		_antes[id] = falta
		var cor: Color = Regras.ELEMENTOS[e][1]
		if a and (ok or usa):
			for k in 3:
				draw_circle(p, r + 4.0 + k * 3.5, Color(cor, (0.16 - k * 0.045) * (0.75 + 0.25 * sin(_t * 3.0))), true, -1.0, true)
		draw_texture_rect_region(_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(Regras.num(id) * 192, Regras.ORDEM.find(e) * 192, 192, 192), Color.WHITE if ok or falta > 0.0 or usa else Color(0.5, 0.5, 0.5))
		if falta > 0.0 and not usa:
			var q := clampf(falta / maxf(1.0, todo), 0.0, 1.0)
			var pt := PackedVector2Array([p])
			var n := maxi(2, int(ceil(q * 40.0)))
			for i in n + 1:
				pt.append(p + Vector2.from_angle(-PI / 2.0 - TAU * q * i / n) * (r - 1.0))
			draw_colored_polygon(pt, Color(0.02, 0.03, 0.05, 0.66))
		draw_arc(p, r + 1.0, 0, TAU, 48, Color("#2a1a0e"), 4.6 if a else 3.8, true)
		draw_arc(p, r + 1.0, 0, TAU, 48, Color("#d9a94e") if ok or usa else Color("#8a6a3c"), 2.6 if a else 2.0, true)
		var br := _t - float(_brilho.get(id, -9.0))
		if br < 0.5:
			draw_arc(p, r + 2.0 + 16.0 * br, 0, TAU, 48, Color(cor.lerp(Color.WHITE, 0.4), 1.0 - br * 2.0), 3.0, true)
