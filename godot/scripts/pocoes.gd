class_name Pocoes
extends Node2D
# Poções da loja da coruja: vida, mana e vigor. Ficam juntas num espaço só da mochila e se usam por ela ou pelos botões
# pequenos em cima do analógico (só aparecem com poção na mochila). Vida e mana voltam aos poucos; o vigor é um impulso.
const LISTA := ["pvida", "pmana", "pvigor"]
const PRECO := {"pvida": 30, "pmana": 25, "pvigor": 60}
const ESPERA := {"pvida": 10.0, "pmana": 6.0, "pvigor": 20.0}
const COR := {"pvida": Color(1.0, 0.36, 0.30), "pmana": Color(0.36, 0.66, 1.0), "pvigor": Color(0.42, 1.0, 0.46)}
const VIDA := 0.5
const MANA := 0.6
const BEBE := 1.6                  # segundos em que a vida ou a mana enchem
const VIGOR := 20.0
const V_PASSO := 1.25
const V_DANO := 1.25

static var current: Pocoes = null
var player: Node2D
var vitals: Vitals
var loot: Loot
var cd := {"pvida": 0.0, "pmana": 0.0, "pvigor": 0.0}
var vigor := 0.0
var _cura := {"pvida": 0.0, "pmana": 0.0}
var _f: Array = []
var _conta := 0.0
var _t := 0.0
var _luz := {}


func _ready() -> void:
	current = self
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	for k in LISTA:
		var c: Color = COR[k]
		_luz[k] = NightLights._radial(64, [[0.0, c.lerp(Color.WHITE, 0.6)], [0.35, Color(c, 0.5)], [1.0, Color(c, 0.0)]])


func passo() -> float:
	return V_PASSO if vigor > 0.0 else 1.0


func dano() -> float:
	return V_DANO if vigor > 0.0 else 1.0


# por que não dá para beber agora ("" = pode)
func nao(k: String) -> String:
	if loot.qtd(k) <= 0:
		return "Acabou essa poção."
	if player.special:
		return "Agora não dá."
	if cd[k] > 0.0:
		return "Espere %d s para beber outra." % int(ceil(cd[k]))
	if k == "pvida" and vitals.v.hp >= vitals.mx.hp - 0.5:
		return "A vida já está cheia."
	if k == "pmana" and vitals.v.mp >= vitals.mx.mp - 0.5:
		return "A mana já está cheia."
	return ""


func bebe(k: String) -> bool:
	if nao(k) != "" or vitals.v.hp <= 0.0:
		return false
	loot.gasta(k)
	cd[k] = ESPERA[k]
	if k == "pvigor":
		vigor = VIGOR
	else:
		_cura[k] = BEBE
	for i in 14:
		_faisca(k, true)
	if GameAudio.current:
		var au := GameAudio.current
		for i in 3:                      # gole, gole, gole
			au._later(0.10 * i, func(): au.tone(300.0 + 40.0 * i, 180.0 + 30.0 * i, 0.09, 0.05, "sine"))
		au._later(0.34, func(): au.tone({"pvida": 520.0, "pmana": 660.0, "pvigor": 440.0}[k], {"pvida": 780.0, "pmana": 990.0, "pvigor": 880.0}[k], 0.35, 0.035, "sine"))
	return true


func _faisca(k: String, muitas := false) -> void:
	var a := randf() * TAU
	var r := randf_range(8.0, 24.0)
	_f.append({"k": k, "x": cos(a) * r, "y": sin(a) * r * 0.35 - (randf() * 50.0 if muitas else 0.0), "v": randf_range(34.0, 74.0), "t": 0.0, "d": randf_range(0.6, 1.1), "r": randf_range(1.6, 3.2), "a": randf() * TAU})


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_t += dt
	for k in cd:
		cd[k] = maxf(0.0, cd[k] - dt)
	if vitals.v.hp <= 0.0:                          # desmaiou: o efeito acaba
		vigor = 0.0
		_cura.pvida = 0.0
		_cura.pmana = 0.0
	vigor = maxf(0.0, vigor - dt)
	var ms = load("res://scripts/missoes.gd").atual
	var rec := 1.3 if ms != null and ms.tem.has("receita") else 1.0      # a receita da Zaira (presente da missão 20)
	for p in [["pvida", "hp", VIDA * rec], ["pmana", "mp", MANA * rec]]:
		if _cura[p[0]] > 0.0:
			var q := minf(dt, _cura[p[0]])
			_cura[p[0]] -= q
			vitals.v[p[1]] = minf(vitals.mx[p[1]], vitals.v[p[1]] + vitals.mx[p[1]] * float(p[2]) * q / BEBE)
			_conta += dt * 26.0
			while _conta > 1.0:
				_conta -= 1.0
				_faisca(p[0])
	if vigor > 0.0:
		_conta += dt * (9.0 if player.moving else 6.0) * minf(1.0, vigor / 2.0 + 0.3)
		while _conta > 1.0:
			_conta -= 1.0
			_faisca("pvigor")
	if _f.is_empty() and vigor <= 0.0:
		if visible:
			visible = false
		return
	visible = true
	for f in _f:
		f.t += dt
		f.y -= f.v * dt
		f.x += sin(f.t * 7.0 + f.a) * 10.0 * dt
	_f = _f.filter(func(f): return f.t < f.d)
	queue_redraw()


func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	var o := player.global_position
	if vigor > 0.0:
		nl.add_light(_luz.pvigor, Rect2(o.x - 80, o.y - 105, 160, 130), 0.28 * night * minf(1.0, vigor / 0.6))
	for k in _cura:
		if _cura[k] > 0.0:
			nl.add_light(_luz[k], Rect2(o.x - 75, o.y - 110, 150, 140), 0.36 * night * minf(1.0, _cura[k] / 0.4))


func _draw() -> void:
	if vigor > 0.0:                                # luz verde nos pés; pisca quando está acabando
		var a := minf(1.0, vigor / 0.6) * (0.34 + 0.08 * sin(_t * 5.0)) * (1.0 if vigor > 4.0 else 0.6 + 0.4 * sin(_t * 12.0))
		draw_texture_rect(_luz.pvigor, Rect2(-34, -13, 68, 26), false, Color(1, 1, 1, a))
	for f in _f:
		var u: float = f.t / f.d
		var a := smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.5, 1.0, u))
		for q in [[2.8, 0.45], [1.0, 1.0]]:
			var r: float = f.r * q[0]
			draw_texture_rect(_luz[f.k], Rect2(f.x - r, f.y - r, r * 2, r * 2), false, Color(1, 1, 1, a * q[1]))
