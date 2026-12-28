extends RefCounted
# Tela da jukebox do Bar do Magno (1.2.7): desenha dentro da tela da mochila (inv_ui.gd, modo "juke"), como a loja da coruja.
# À esquerda o disco girando, o que toca agora e as barrinhas do som; à direita todas as músicas do jogo (GameAudio.JUKE).
# Tocar numa música: toca ela (os dois takes, em laço). Embaixo: a lista do bar, aleatório e desligar. Sem class_name: preload.
const TZ := 1.3
const OURO := Color("#c7973e")
const CLARO := Color("#fff3c4")
const NOTA := [Color("#f2c14e"), Color("#e8923a"), Color("#8cc8f0"), Color("#b9a2e8"), Color("#5cc9a8"), Color("#f4b8c4")]
const MAGNO := ["Escolha a música, que eu cuido do resto.", "Essa aí faz até o Bento dançar.", "Pode trocar quantas vezes quiser. É por conta da casa.",
	"Música boa, cerveja gelada e ninguém brigando. Assim que eu gosto."]

var ui
var rola := 0.0
var rola_max := 0.0
var lista := Rect2()
var _notas: Texture2D
var _fala := 0
var _ang := 0.0
var _ult := 0.0
var _vivas: Array = []          # notinhas que saem do disco: [x, y, idade, tipo, lado]
var _toque := -9.0


func _init(u) -> void:
	ui = u
	_notas = load("res://assets/reino/jukebox/notas.png")


func abre() -> void:
	rola = maxf(0.0, (_atual() - 2) * 33.0)           # a que está tocando aparece sem rolar
	_fala = (_fala + 1) % MAGNO.size()
	_ult = ui._clock


func _ga() -> GameAudio:
	return GameAudio.current


func _txt(s: String, x: float, y: float, h: float, tam: float, cor: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	ui._text(ui.root, s, Vector2(x, ui._base(y, h, tam)), tam, cor, al, w, null, 0.0, Color(0, 0, 0, 0.7))


func _paragrafo(s: String, r: Rect2, tam: float, cor: Color) -> void:
	var fs := int(round(tam * TZ))
	ui.root.draw_multiline_string(ui.font, r.position + Vector2(0, ui.font.get_ascent(fs)), s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, -1, cor)


func _botao(r: Rect2, s: String, id: String, aceso := false) -> void:
	var t: Texture2D = ui.tex.use
	var c := t.get_width() * 0.3
	var d := c * r.size.y / t.get_height()
	ui._nine(ui.root, t, r, [0, c, 0, c], [0, d, 0, d], true, Color(1.35, 1.15, 0.95) if aceso else Color.WHITE)
	_txt(s, r.position.x, r.position.y, r.size.y, 10.5, CLARO, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	ui._hit(r.grow(3), id)


# qual música (índice em JUKE) está tocando agora, ou -1
func _atual() -> int:
	var ga := _ga()
	if ga == null:
		return -1
	var k := ga.juke_tocando()
	if k == "":
		return -1
	if ga.juke != "" and ga.juke != "aleatorio" and ga.juke != "desligada":       # a escolhida vem primeiro
		for i in GameAudio.JUKE.size():
			if GameAudio.JUKE[i][0] == ga.juke and (k == GameAudio.JUKE[i][0] or k == GameAudio.JUKE[i][1]):
				return i
	for i in GameAudio.JUKE.size():
		if GameAudio.JUKE[i][0] == k:
			return i
	for i in GameAudio.JUKE.size():
		if GameAudio.JUKE[i][1] == k:
			return i
	return -1


func desenha(vs: Vector2) -> void:
	var dt := clampf(ui._clock - _ult, 0.0, 0.1)
	_ult = ui._clock
	var ga := _ga()
	var liga := ga != null and ga.juke != "desligada"
	var at := _atual()
	var W := minf(660.0, vs.x - 20.0)
	var H := minf(310.0, vs.y - 16.0)
	var P := Vector2(roundf((vs.x - W) / 2.0), roundf((vs.y - H) / 2.0))
	var pr := Rect2(P, Vector2(W, H))
	ui._hit(pr, "panel")
	ui._panel(pr, "JUKEBOX DO MAGNO", 13 * TZ, Color("#f1d58b"), 19.0, 0.08, false)
	var x0 := P.x + 25.0
	var y0 := P.y + 31.0
	var fim := P.y + H - 23.0
	# ---- o disco
	var cw := 168.0
	var c := Vector2(x0 + cw / 2.0, y0 + 66.0)
	var cor: Color = NOTA[at % NOTA.size()] if at >= 0 else Color("#7a6a50")
	_ang += dt * (3.6 if liga and at >= 0 else 0.0)
	_disco(c, 58.0, cor, liga and at >= 0)
	_braco(c, 58.0, liga and at >= 0)
	_solta_notas(c, dt, liga and at >= 0)
	var y := y0 + 132.0
	if not liga:
		_txt("Desligada", x0, y, 18, 11.5, Color(CLARO, 0.6), HORIZONTAL_ALIGNMENT_CENTER, cw)
	elif at >= 0:
		var m: Array = GameAudio.JUKE[at]
		_txt("TOCANDO AGORA", x0, y, 14, 8, OURO, HORIZONTAL_ALIGNMENT_CENTER, cw)
		_paragrafo(m[2], Rect2(x0, y + 15.0, cw, 34), 11, CLARO)
		_txt(m[3], x0, y + 47.0, 14, 8.5, Color(0.80, 0.74, 0.60), HORIZONTAL_ALIGNMENT_CENTER, cw)
		_barras(Rect2(x0 + 26.0, y + 66.0, cw - 52.0, 22.0), cor)
	else:
		_txt("Trocando o disco...", x0, y, 18, 10.5, Color(CLARO, 0.7), HORIZONTAL_ALIGNMENT_CENTER, cw)
	_paragrafo("Magno: " + MAGNO[_fala], Rect2(x0, fim - 30.0, cw, 30), 8, Color("#f1d58b"))
	# ---- a lista
	var x := x0 + cw + 12.0
	var w := P.x + W - 25.0 - x
	ui.root.draw_line(Vector2(x - 7.0, y0), Vector2(x - 7.0, fim), Color(OURO, 0.3), 1.0)
	_txt("Escolha qualquer música do jogo", x, y0, 18, 10, OURO)
	var lh := 33.0
	lista = Rect2(x, y0 + 22.0, w, floorf((fim - y0 - 22.0 - 38.0) / lh) * lh)     # linhas inteiras: nada cortado pela metade
	ui._hit(lista, "grid")
	rola_max = maxf(0.0, GameAudio.JUKE.size() * lh - lista.size.y)
	if ui._press == null:                                                  # solta o dedo: encaixa numa linha
		rola = move_toward(rola, roundf(rola / lh) * lh, dt * 500.0)
	rola = clampf(rola, 0.0, rola_max)
	for i in GameAudio.JUKE.size():
		var r := Rect2(x, lista.position.y + i * lh - rola, w - 6.0, lh - 3.0)
		var vis := r.intersection(lista)
		if vis.size.y < r.size.y - 0.5:                                  # só as linhas inteiras (durante o arrasto as de borda somem)
			continue
		var m: Array = GameAudio.JUKE[i]
		var on := i == at and liga
		ui._vgrad(ui.root, vis, [[0, Color("#3a2a18")], [1, Color("#24170c")]] if on else [[0, Color("#1a2a20")], [1, Color("#101a14")]])
		ui.root.draw_rect(vis, Color(OURO, 0.75 if on else 0.25), false, 1.0)
		if true:
			var nc := i % 6
			var s := 22.0 + (2.0 * sin(ui._clock * 6.0) if on else 0.0)
			ui.root.draw_texture_rect_region(_notas, Rect2(r.position.x + 6.0 + (22.0 - s) / 2.0, r.get_center().y - s / 2.0, s, s), Rect2(nc * 160, 0, 160, 160))
			_txt(m[2], r.position.x + 34.0, r.position.y + 1.0, 17, 10.5, CLARO if on else Color(CLARO, 0.9))
			_txt(m[3], r.position.x + 34.0, r.position.y + 15.0, 13, 8, OURO if on else Color(0.72, 0.66, 0.52))
			if on:
				_barras(Rect2(r.end.x - 40.0, r.position.y + 7.0, 30.0, r.size.y - 14.0), NOTA[nc])
		ui._hit(vis, "s_%d" % i)
	if rola_max > 0.0:
		var tl := lista.size.y * lista.size.y / (lista.size.y + rola_max)
		ui.root.draw_rect(Rect2(lista.end.x - 1.5, lista.position.y + (lista.size.y - tl) * rola / rola_max, 2.5, tl), Color(OURO, 0.6))
	# ---- embaixo
	var by := fim - 30.0
	var bw := (w - 12.0) / 3.0
	_botao(Rect2(x, by, bw, 28), "Lista do bar", "bar", ga != null and ga.juke == "")
	_botao(Rect2(x + bw + 6.0, by, bw, 28), "Aleatório", "aleatorio", ga != null and ga.juke == "aleatorio")
	_botao(Rect2(x + 2.0 * (bw + 6.0), by, bw, 28), "Ligar" if not liga else "Desligar", "desliga" if liga else "bar", false)


func _disco(c: Vector2, r: float, cor: Color, gira: bool) -> void:
	var root: CanvasItem = ui.root
	root.draw_circle(c + Vector2(3, 4), r + 3.0, Color(0, 0, 0, 0.45), true, -1.0, true)
	root.draw_circle(c, r + 3.0, Color("#6e4a22"), true, -1.0, true)                 # prato de latão
	root.draw_arc(c, r + 3.0, 0.0, TAU, 64, Color("#d9a54a"), 1.4, true)
	root.draw_circle(c, r, Color("#121010"), true, -1.0, true)                        # o disco
	for k in 9:
		root.draw_arc(c, r * (0.40 + 0.065 * k), 0.0, TAU, 56, Color(1, 1, 1, 0.045 + 0.02 * (k % 2)), 1.0, true)
	for s in [0.0, PI]:                                                              # o reflexo que gira
		root.draw_arc(c, r * 0.70, _ang + s, _ang + s + 0.45, 18, Color(1, 0.95, 0.85, 0.07), r * 0.42, true)
		root.draw_arc(c, r * 0.70, _ang + s + 0.12, _ang + s + 0.30, 10, Color(1, 0.97, 0.9, 0.07), r * 0.30, true)
	root.draw_circle(c, r * 0.34, cor.darkened(0.15), true, -1.0, true)               # o rótulo
	root.draw_circle(c, r * 0.30, cor, true, -1.0, true)
	root.draw_set_transform(c, _ang, Vector2.ONE)
	root.draw_texture_rect_region(_notas, Rect2(-r * 0.22, -r * 0.22, r * 0.44, r * 0.44), Rect2(0, 0, 160, 160), Color(0.2, 0.12, 0.05, 0.55))
	root.draw_line(Vector2(r * 0.12, 0), Vector2(r * 0.27, 0), Color(1, 1, 1, 0.35), 1.2, true)
	root.draw_set_transform_matrix(Transform2D.IDENTITY)
	root.draw_circle(c, 3.2, Color("#d9a54a"), true, -1.0, true)


func _braco(c: Vector2, r: float, toca: bool) -> void:
	var root: CanvasItem = ui.root
	var base := c + Vector2(r + 14.0, -r + 6.0)
	var a := 2.35 + (0.32 if toca else 0.0) + (0.012 * sin(ui._clock * 9.0) if toca else 0.0)
	var ponta := base + Vector2(cos(a), sin(a)) * (r * 1.05)
	root.draw_circle(base, 7.0, Color("#3a2a18"), true, -1.0, true)
	root.draw_circle(base, 5.0, Color("#d9a54a"), true, -1.0, true)
	root.draw_line(base, ponta, Color("#b98a3a"), 3.0, true)
	root.draw_line(base, ponta, Color("#f0cf7a"), 1.0, true)
	root.draw_rect(Rect2(ponta - Vector2(4, 3), Vector2(8, 6)), Color("#2a1e14"))


func _barras(r: Rect2, cor: Color) -> void:
	var n := 7
	var g := 2.0
	var bw := (r.size.x - g * (n - 1)) / n
	for k in n:
		var t: float = ui._clock
		var h := r.size.y * (0.25 + 0.75 * absf(sin(t * (3.1 + k * 0.7) + k * 1.3) * sin(t * 1.7 + k)))
		ui.root.draw_rect(Rect2(r.position.x + k * (bw + g), r.end.y - h, bw, h), Color(cor, 0.85))


func _solta_notas(c: Vector2, dt: float, toca: bool) -> void:
	if toca and randf() < dt * 2.2:
		_vivas.append([c.x + randf_range(-30, 30), c.y - 40.0, 0.0, randi() % 6, -1.0 if randf() < 0.5 else 1.0])
	if ui._clock - _toque < 0.5 and randf() < 0.5:
		_vivas.append([c.x + randf_range(-50, 50), c.y + randf_range(-20, 20), 0.0, randi() % 6, -1.0 if randf() < 0.5 else 1.0])
	for n in _vivas:
		n[2] += dt
	_vivas = _vivas.filter(func(n): return n[2] < 2.0)
	for n in _vivas:
		var u: float = n[2]
		var a := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(1.3, 2.0, u))
		var p := Vector2(n[0] + n[4] * (u * 10.0 + sin(u * 4.0) * 7.0), n[1] - u * 26.0)
		var s := 15.0 * (1.0 + 0.15 * maxf(0.0, sin(ui._clock * TAU * 2.0 + n[0])))
		ui.root.draw_set_transform(p, sin(u * 3.0 + n[0]) * 0.4, Vector2.ONE)
		ui.root.draw_texture_rect_region(_notas, Rect2(-s / 2.0, -s / 2.0, s, s), Rect2(int(n[3]) * 160, 0, 160, 160), Color(1, 1, 1, a))
	ui.root.draw_set_transform_matrix(Transform2D.IDENTITY)


func _som() -> void:                # um "tlim" de caixinha de música
	var au := _ga()
	if au:
		for i in 3:
			au._later(0.06 * i, func(): au.tone(880.0 * pow(1.26, i), 1320.0 * pow(1.26, i), 0.18, 0.025, "sine"))


func clica(id: String) -> void:
	var ga := _ga()
	if ga == null:
		return
	_toque = ui._clock
	if id.begins_with("s_"):
		var i := int(id.substr(2))
		ga.juke_escolhe(GameAudio.JUKE[i][0])
	elif id == "bar":
		ga.juke = ""
		ga._mood = ""                         # volta a lista do bar como numa visita nova
	elif id == "aleatorio":
		ga.juke_escolhe("aleatorio")
	elif id == "desliga":
		ga.juke_escolhe("desligada")
	else:
		return
	_fala = (_fala + 1) % MAGNO.size()
	_som()
	var lj = ga.main.torre.interior.loja if ga.main and ga.main.get("torre") else null
	if lj and lj.juke and id != "desliga":
		lj.juke.festa()
