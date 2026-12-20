class_name SkillBar
extends Control
# Barra das habilidades ferais da v508 (#skillBar): arco de 780×253 inclinado a −49° acima dos botões de
# ação, 5 ícones em pé; a recarga cobre o ícone com a versão cinza num setor que gira no sentido horário a
# partir do topo (conic-gradient), e o anel de 12 segmentos (drawCdRing, uiV439) acende enquanto carrega.
# O ícone do Olhar e o das Pisadas brilham enquanto o efeito dura (.skb.on); sem mana ficam apagados.

const POS := {"garras": [0.14877, 0.53917, 0.14651], "rugido": [0.31956, 0.38241, 0.14613], "olhar": [0.49809, 0.33213, 0.14651],
	"punhos": [0.67691, 0.38221, 0.14633], "pisadas": [0.84805, 0.53933, 0.14626]}
var feral: Feral
var vitals: Vitals
var player: Node2D
var center := Vector2.ZERO
var bw := 300.0
var _bar: Texture2D
var _ic := {}
var _cd := {}
var _ring := {}                 # k -> {p, tp, on, f0}
var _press := ""
var _clock := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar = load("res://assets/hud/skillbar.png")
	for k in Feral.ORDER:
		_ic[k] = load("res://assets/hud/sk_%s.png" % k)
		_cd[k] = load("res://assets/hud/sk_%s_cd.png" % k)
		_ring[k] = {"p": 1.0, "tp": 1.0, "on": false, "f0": -1.0}


func shown() -> bool:
	return feral != null and feral.feral


func _xf() -> Transform2D:
	return Transform2D(deg_to_rad(-49.0), center)


func _btn_center(k: String) -> Vector2:
	var bh := bw * 253.0 / 780.0
	var p: Array = POS[k]
	return _xf() * Vector2((p[0] - 0.5) * bw, (p[1] - 0.5) * bh)


func _btn_size(k: String) -> float:
	return float(POS[k][2]) * bw


func hit(p: Vector2) -> String:
	if not shown():
		return ""
	for k in Feral.ORDER:
		if _btn_center(k).distance_to(p) <= _btn_size(k) * 0.5 + 4.0:
			return k
	return ""


func press(k: String, on: bool) -> void:
	_press = k if on else ""


func _process(dt: float) -> void:
	_clock += dt
	if not shown():
		visible = false
		return
	visible = true
	for k in Feral.ORDER:
		var q := feral.cd_frac(k)
		var st: Dictionary = _ring[k]
		var on := q > 0.0
		if on:
			st.tp = 1.0 - q
			if not st.on:
				st.on = true
				st.p = st.tp
				st.f0 = -1.0
		elif st.on:
			st.on = false
			st.tp = 1.0
			st.f0 = _clock
		st.p += (st.tp - st.p) * 0.3
		if absf(st.tp - st.p) < 0.002:
			st.p = st.tp
	queue_redraw()


func _draw() -> void:
	if not shown():
		return
	var bh := bw * 253.0 / 780.0
	draw_set_transform_matrix(_xf())
	draw_texture_rect(_bar, Rect2(-bw / 2.0, -bh / 2.0, bw, bh), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for k in Feral.ORDER:
		var c := _btn_center(k)
		var S := _btn_size(k)
		if _press == k:
			S *= 0.93
		var lit: bool = (k == "olhar" and player.focus_t > 0.0) or (k == "pisadas" and player.quick_t > 0.0)
		var nomana: bool = vitals != null and not (feral.cd_frac(k) > 0.0) and vitals.v.mp < float(Vitals.COST.get(k, 0))
		var mod := Color(0.45, 0.45, 0.45) if nomana else Color.WHITE
		if lit and not nomana:   # drop-shadow dourado do .skb.on
			draw_circle(c, S * 0.5, Color(1.0, 0.83, 0.42, 0.35))
		var s84 := S * 0.84
		draw_texture_rect(_ic[k], Rect2(c - Vector2(s84, s84) / 2.0, Vector2(s84, s84)), false, mod)
		var q := feral.cd_frac(k)
		if q > 0.0:   # ::after: ícone cinza no setor da recarga (inset 8%)
			var s2 := S * 0.84
			_draw_sector(_cd[k], c, s2, q, mod)
		_draw_ring(c, S, _ring[k])


# setor do conic-gradient: do topo, no sentido horário, até q·360°
func _draw_sector(tex: Texture2D, c: Vector2, size: float, q: float, mod: Color) -> void:
	var pts := PackedVector2Array([c])
	var uvs := PackedVector2Array([Vector2(0.5, 0.5)])
	var n := maxi(2, int(ceil(q * 48.0)))
	var R := size * 0.75
	for i in n + 1:
		var a := -PI / 2.0 + TAU * q * i / n
		var d := Vector2(cos(a), sin(a)) * R
		var p := c + d
		pts.append(p)
		uvs.append(Vector2(0.5, 0.5) + d / size)
	# recorta no quadrado do ícone: a textura fora de 0..1 é transparente (clamp na borda transparente)
	draw_colored_polygon(pts, mod, uvs, tex)


# drawCdRing: 12 segmentos, acesos em dourado conforme a carga, apagados em marrom, clarão ao terminar
func _draw_ring(c: Vector2, S: float, st: Dictionary) -> void:
	var flash := 0.0
	if float(st.f0) >= 0.0:
		flash = 1.0 - (_clock - float(st.f0)) / 0.45
		if flash <= 0.0:
			st.f0 = -1.0
			flash = 0.0
	if not st.on and flash <= 0.0:
		return
	var p: float = st.p if st.on else 1.0
	var ER := S / 2.0 - maxf(0.5, S * 0.004)
	var LW := maxf(1.0, S * 0.018)
	var R := ER - LW * 0.5
	var r := S / 2.0 * 0.84 + LW * 0.5
	var N := 12
	var GAP := 0.075
	var lit := int(floor(p * N + 1e-6))
	var fr := p * N - lit
	var pulse := 0.5 + 0.5 * sin(_clock * 7.0)
	var mid := (R + r) / 2.0
	var w := R - r
	draw_arc(c, (ER + r - LW * 0.5) / 2.0, 0, TAU, 48, Color(16 / 255.0, 8 / 255.0, 4 / 255.0, 0.55), ER - r + LW * 0.5)
	for k in N:
		var a0 := -PI / 2.0 + k * TAU / N + GAP / 2.0
		var a1 := -PI / 2.0 + (k + 1) * TAU / N - GAP / 2.0
		var col := Color("#f6ad35") if k < lit else Color("#4a2e1c")
		draw_arc(c, mid, a0, a1, 6, col, w)
		if k < lit:
			draw_arc(c, mid, a0, a1, 6, Color(1.0, 0.65, 0.19, 0.25 + 0.15 * pulse), w + LW * 2.0)
	if lit < N and fr > 0.0:
		var a0 := -PI / 2.0 + lit * TAU / N + GAP / 2.0
		var a1 := -PI / 2.0 + (lit + 1) * TAU / N - GAP / 2.0
		draw_arc(c, mid, a0, a0 + (a1 - a0) * fr, 6, Color(0.96, 0.68, 0.21, 0.55 + 0.45 * pulse), w)
	if flash > 0.0:
		draw_arc(c, R - (1.0 - flash) * S * 0.05, 0, TAU, 48, Color(1.0, 0.89, 0.59, flash), LW * 1.6)
