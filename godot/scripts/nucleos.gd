extends RefCounted
# Núcleos Viscosos: os equipamentos da Albi (1/1). Cada chefe das cavernas deixa o seu; repetidos fortalecem no Altar da Transmutação.
# São 10 espaços, que se abrem com o nível dela. Quem usa a força: albi_habil.gd e albi.gd. Telas: albi_ui.gd e obras_ui.gd.
const SAVE := "user://nucleos.json"
const GRAUS := 5
const ABRE := [1, 1, 5, 10, 20, 30, 40, 50, 60, 70]          # nível da Albi que abre cada espaço
const LISTA := {
	"tatu": ["Núcleo do Tatu", 1, Color("#ffd257"), "Tatu Dourado"],
	"salamandra": ["Núcleo da Salamandra", 2, Color("#7cc8ff"), "Salamandra Cega"],
	"cogumelo": ["Núcleo do Rei Cogumelo", 3, Color("#5fe8c8"), "Rei Cogumelo"],
	"martelo": ["Núcleo do Martelo", 4, Color("#f0a040"), "Anciã Neva"],
	"aranha": ["Núcleo da Aranha", 5, Color("#bfe6ff"), "Rainha de Cristal"], "morcego": ["Núcleo do Morcego", 6, Color("#7d92d8"), ""],
	"serpente": ["Núcleo da Serpente", 7, Color("#ff7a3c"), ""], "elmo": ["Núcleo do Elmo", 8, Color("#cfd6dc"), ""],
	"punho": ["Núcleo do Punho", 9, Color("#ff8a3c"), ""], "coracao": ["Coração de Âmbar", 10, Color("#ffe27a"), ""]}
const DE_NOVO := 0.45                   # chance de vir de novo depois do primeiro
static var g := {}                       # {"tatu": 2}: graus
static var r := {}                       # repetidos guardados
static var us: Array = []                # o que está em cada espaço ("" vazio)
static var neva := 0                     # pedido da Anciã: 0 nada, 1 pediu, 2 entregou
static var _lido := false
static var _tx := {}


static func le() -> void:
	if _lido:
		return
	_lido = true
	us = ["", "", "", "", "", "", "", "", "", ""]
	var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE)) if FileAccess.file_exists(SAVE) else null
	if not j is Dictionary:
		return
	for k in LISTA:
		if int(j.get("g", {}).get(k, 0)) > 0:
			g[k] = clampi(int(j.g[k]), 1, GRAUS)
			r[k] = clampi(int(j.get("r", {}).get(k, 0)), 0, 99)
	var u = j.get("us", [])
	for i in mini(10, u.size()):
		if g.has(str(u[i])) and not us.has(str(u[i])):
			us[i] = str(u[i])
	neva = int(j.get("neva", 0))


static func grava() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"g": g, "r": r, "us": us, "neva": neva}))


static func arte(k: String) -> Texture2D:
	if not _tx.has(k):
		_tx[k] = load("res://assets/albi/nuc/%s.png" % k)
	return _tx[k]


static func abertos(nivel: int) -> int:
	return ABRE.filter(func(n): return nivel >= n).size()


static func ganha(k: String) -> bool:            # verdadeiro na primeira vez
	le()
	var novo := not g.has(k)
	if novo:
		g[k] = 1
		r[k] = 0
	else:
		r[k] = mini(99, int(r.get(k, 0)) + 1)
	grava()
	return novo


static func encaixa(k: String, nivel: int) -> bool:
	le()
	if not g.has(k) or us.has(k):
		return false
	for i in abertos(nivel):
		if us[i] == "":
			us[i] = k
			grava()
			return true
	return false


static func tira(k: String) -> void:
	le()
	var i := us.find(k)
	if i >= 0:
		us[i] = ""
		grava()


# quanto vale agora: 0 se não está encaixado; o Coração fortalece os outros
static func forca(k: String) -> float:
	le()
	if not us.has(k):
		return 0.0
	return float(g[k]) * (1.0 + (0.06 * int(g["coracao"]) if us.has("coracao") and k != "coracao" else 0.0))


static func repetidos(k: String) -> int:         # quantos pede para o próximo grau
	return int(g.get(k, 1))


static func essencia(k: String) -> int:
	return 10 * int(g.get(k, 1))


static func texto(k: String, n: int) -> String:
	n = maxi(1, n)
	match k:
		"tatu": return "A carapaça protege o Jin: %d%% menos dano." % (4 * n)
		"salamandra": return "O Jin recupera %s%% da vida a cada 3 s." % str(snappedf(0.8 * n, 0.1)).replace(".", ",").trim_suffix(",0")
		"cogumelo": return "As gotas envenenam: esporos ferem por 4 s, com %d%% da força da gota." % (50 * n)
		"martelo": return "Os tentáculos batem %d%% mais forte e ficam mais grossos." % (15 * n)
		"aranha": return "As gotas enredam: a teia prende o inimigo por %s s." % str(snappedf(0.8 + 0.3 * n, 0.1)).replace(".", ",")
	return "Cai do chefe do %dº andar." % LISTA[k][1]


# o chefe caiu: o núcleo salta dele, brilha e vai até o Jin. Já fica guardado na hora, para não se perder
static func cai(k: String, mon, p: Vector2, certo := false) -> bool:
	le()
	if g.has(k) and not certo and randf() > DE_NOVO:
		return false
	var novo := ganha(k)
	var no := Node2D.new()
	no.position = p
	no.z_index = 5
	var luz := Sprite2D.new()
	luz.texture = NightLights._radial(64, [[0.0, Color(LISTA[k][2], 0.85)], [0.5, Color(LISTA[k][2], 0.30)], [1.0, Color(LISTA[k][2], 0.0)]])
	luz.scale = Vector2(2.6, 2.6)
	var mt := CanvasItemMaterial.new()
	mt.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	luz.material = mt
	no.add_child(luz)
	var s := Sprite2D.new()
	s.texture = arte(k)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.scale = Vector2.ONE * 0.05
	no.add_child(s)
	mon.ysort.add_child(no)
	var e := 46.0 / s.texture.get_width()
	var q := p + Vector2(0, 74)
	var voa := func(u: float):
		if is_instance_valid(no) and is_instance_valid(mon.player):
			no.position = (q + Vector2(0, -46)).lerp(mon.player.global_position + Vector2(0, -56), u) + Vector2(0, -60.0 * sin(u * PI))
	var tw := no.create_tween()
	tw.tween_interval(2.6)                                       # espera o chefe se desfazer
	tw.tween_method(func(u: float): no.position = p.lerp(q, u) + Vector2(0, -46.0 - 120.0 * sin(u * PI)), 0.0, 1.0, 0.75)
	tw.parallel().tween_property(s, "scale", Vector2(e, e), 0.75).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for i in 3:                                                  # pulsa como geleia
		tw.tween_property(s, "scale", Vector2(e * 1.14, e * 0.88), 0.16).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "scale", Vector2(e * 0.92, e * 1.10), 0.16).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "scale", Vector2(e, e), 0.14)
	tw.tween_method(voa, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if GameAudio.current:
			GameAudio.current.tone(620.0, 1480.0, 0.4, 0.06)
		if mon.main and mon.main.hud_node:
			mon.main.hud_node.toast(("%s! Toque na Albi para encaixar." if novo else "Mais um %s! O altar fortalece os repetidos.") % LISTA[k][0])
		no.queue_free())
	return true
