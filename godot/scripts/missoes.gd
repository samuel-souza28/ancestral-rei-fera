extends Node
# Missões do Reino Nobre: data/missoes.json (quem pede, falas, alvo e prêmio). Capítulos de quatro: o seguinte abre com três prontas. Até três ao mesmo tempo.
# Alvos: mata, tipos, traz, leva, fala, usa, acha, quadro. Materiais só caem quando uma missão ativa pede. Guardado em user://missoes.json. (sem class_name: entra em atualização)
const Ui := preload("res://scripts/missoes_ui.gd")
const FOLHA := "user://missoes.json"
const MAX := 3
const CAI := 0.65
const PEGA := 74.0
static var atual: Node = null

var main: Node
var player: Node2D
var loot: Loot
var d: Dictionary
var feitas := {}                       # "iris0" -> true
var ativas: Array = []                 # {id, p: {...}}
var itens := {}                        # material -> quantos
var tem := {}                          # ferramentas: rede, vara
var colecao := {}                      # bicho ou peixe -> [quantos, maior]
var ui: Control                        # tela aberta (missoes_ui.gd)
var t := 0.0
var _camada: CanvasLayer
var _mundo: Node2D
var _chao: Array = []                  # materiais caídos
var _calou := {}                       # quem já ouviu "agora não": só oferece de novo quando o Jin se afasta
var _perto := {}                       # o que o balão faz agora
var _tx := {}
var _aviso := {}                       # {ic, txt, t}: progresso ao lado do botão do diário


func _ready() -> void:
	atual = self
	d = JSON.parse_string(FileAccess.get_file_as_string("res://data/missoes.json"))
	if FileAccess.file_exists(FOLHA):
		var j = JSON.parse_string(FileAccess.get_file_as_string(FOLHA))
		if j is Dictionary:
			feitas = j.get("feitas", {})
			itens = j.get("itens", {})
			tem = j.get("tem", {})
			colecao = j.get("colecao", {})
			for a in j.get("ativas", []):
				if a is Dictionary and not _m(str(a.get("id", ""))).is_empty():
					ativas.append(a)
	_mundo = Node2D.new()
	_mundo.name = "MissoesMundo"
	_mundo.z_index = 60
	_mundo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mundo.draw.connect(_desenha)
	(main._glow_layer if main._glow_layer else self).add_child(_mundo)      # acima do escurecer da noite, como a luz dos vaga-lumes
	_camada = CanvasLayer.new()
	_camada.layer = 11


func _exit_tree() -> void:
	if is_instance_valid(_camada):
		_camada.queue_free()
	if atual == self:
		atual = null


func zera() -> void:                   # Novo Jogo
	feitas = {}
	ativas = []
	itens = {}
	tem = {}
	colecao = {}
	_chao = []
	grava()


func grava() -> void:
	var f := FileAccess.open(FOLHA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"feitas": feitas, "ativas": ativas, "itens": itens, "tem": tem, "colecao": colecao}))


func icone(k: String) -> Texture2D:
	if not _tx.has(k):
		_tx[k] = load("res://assets/missoes/%s.png" % k)
	return _tx[k]


# ---------------------------------------------------------------- regras
func dono(id: String) -> String:
	return id.rstrip("0123456789")


func _m(id: String) -> Dictionary:
	var q := dono(id)
	var i := int(id.trim_prefix(q)) if id != q else -1
	if not d.quem.has(q) or i < 0 or i >= d.quem[q].m.size():
		return {}
	return d.quem[q].m[i]


func ativa(id: String):
	for a in ativas:
		if a.id == id:
			return a
	return null


func aberta(id: String) -> bool:
	var q := dono(id)
	var cap := int(id.trim_prefix(q)) / 4
	if feitas.has(id) or ativa(id) != null:
		return false
	if cap == 0:
		return true
	var n := 0
	for i in range((cap - 1) * 4, cap * 4):
		n += 1 if feitas.has(q + str(i)) else 0
	return n >= 3


func abertas(q: String) -> Array:
	var r := []
	if d.quem.has(q):
		for i in d.quem[q].m.size():
			if aberta(q + str(i)):
				r.append(q + str(i))
	return r


# [feito, total]
func conta(a: Dictionary) -> Array:
	var v: Dictionary = _m(a.id).alvo
	match v.tipo:
		"mata", "fala", "captura", "pesca":
			if v.has("janela"):
				var n := 0
				for x in a.p.get("ts", []):
					n += 1 if t - float(x) <= float(v.janela) else 0
				return [int(v.n) if a.p.get("ok", false) else mini(n, int(v.n)), int(v.n)]
			return [mini(int(a.p.get("n", 0)), int(v.n)), int(v.n)]
		"tipos":
			return [int(v.n) if a.p.get("ok", false) else mini(a.p.get("v", []).size(), int(v.n)), int(v.n)]
		"traz":
			var n := 0
			var s := 0
			for k in v.itens:
				n += mini(int(itens.get(k, 0)), int(v.itens[k]))
				s += int(v.itens[k])
			return [n, s]
		"leva":
			return [a.p.get("v", []).size(), v.para.size()]
		"usa":
			return [1 if loot and loot.eq.get(v.slot) != null else 0, 1]
	return [1 if a.p.get("ok", false) else 0, 1]


func pronta(a: Dictionary) -> bool:
	var c := conta(a)
	return c[0] >= c[1]


func resta(a: Dictionary) -> float:     # segundos de uma entrega com hora marcada
	var v: Dictionary = _m(a.id).alvo
	return maxf(0.0, float(v.tempo) - float(a.p.get("seg", 0.0))) if v.has("tempo") else -1.0


func aceita(id: String) -> bool:
	if ativas.size() >= MAX or not aberta(id):
		return false
	var a := {"id": id, "p": {}}
	ativas.append(a)
	var v: Dictionary = _m(id).alvo
	if _m(id).has("da") and not tem.has(_m(id).da):
		tem[_m(id).da] = true
		main.hud_node.toast("Você ganhou %s!" % ("uma rede de insetos" if _m(id).da == "rede" else "uma vara de pesca"))
	if v.tipo == "leva":
		itens[v.item] = int(itens.get(v.item, 0)) + v.para.size()
	grava()
	_som([[523.0, 784.0, 0.16], [784.0, 1046.0, 0.2]])
	return true


func larga(id: String) -> void:
	var a = ativa(id)
	if a == null:
		return
	var v: Dictionary = _m(id).alvo
	if v.tipo == "leva":
		itens[v.item] = maxi(0, int(itens.get(v.item, 0)) - (v.para.size() - a.p.get("v", []).size()))
	ativas.erase(a)
	grava()


func entrega(id: String) -> void:
	var a = ativa(id)
	if a == null or not pronta(a):
		return
	var m := _m(id)
	if m.alvo.tipo == "traz":
		for k in m.alvo.itens:
			itens[k] = maxi(0, int(itens.get(k, 0)) - int(m.alvo.itens[k]))
	if m.alvo.tipo == "acha":
		itens.erase(m.alvo.item)
	ativas.erase(a)
	feitas[id] = true
	grava()
	if loot:
		loot.ganha(int(m.moedas))
		for k in m.get("premio", {}):
			loot.junta(k, int(m.premio[k]))
	if main.levels:
		main.levels.add_xp(maxi(5, int(round(float(m.xp) * main.levels.need(main.levels.lv)))), player.global_position.x, player.global_position.y - 90.0)
	_som([[523.0, 523.0, 0.12], [659.0, 659.0, 0.12], [784.0, 784.0, 0.12], [1046.0, 1046.0, 0.34]])


func _som(ns: Array) -> void:
	var au := GameAudio.current
	if au == null:
		return
	var q := 0.0
	for n in ns:
		au._later(q, func(): au.tone(n[0], n[1], n[2], 0.04, "triangle"))
		q += float(n[2]) * 0.8


func _andou(a: Dictionary, ic := "") -> void:
	var c := conta(a)
	_aviso = {"ic": ic if ic != "" else str(_m(a.id).ic), "txt": "%d/%d" % c, "t": t, "ok": c[0] >= c[1]}
	if c[0] >= c[1]:
		_som([[784.0, 784.0, 0.12], [1046.0, 1046.0, 0.26]])
		main.hud_node.toast("Missão pronta: %s. Volte a falar com %s ou entregue no quadro da guilda." % [_m(a.id).t, d.quem[dono(a.id)].nome])
	grava()


# ---------------------------------------------------------------- o que acontece no mundo
func _noite() -> String:                # a mesma noite vai do escurecer até a manhã seguinte
	return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60 - 43200))


func morreu(m: Dictionary, kind: String) -> void:
	var tp: String = str(m.t)
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "mata" and not pronta(a) and (tp in v.mon or "*" in v.mon) and (not v.has("com") or v.com == kind):
			if v.has("janela"):
				var ts: Array = a.p.get("ts", [])
				ts = ts.filter(func(x): return t - float(x) <= float(v.janela))
				ts.append(t)
				a.p.ts = ts
				if ts.size() >= int(v.n):
					a.p.ok = true
			else:
				a.p.n = int(a.p.get("n", 0)) + 1
			_andou(a)
		elif v.tipo == "tipos" and tp.begins_with(v.grupo) and not pronta(a):
			if a.p.get("noite", "") != _noite():
				a.p.noite = _noite()
				a.p.v = []
			if not tp in a.p.v:
				a.p.v.append(tp)
				if a.p.v.size() >= int(v.n):
					a.p.ok = true
				_andou(a)
	var k: String = d.cai.get("crab" + str(m.get("color", "")) if tp == "crab" else tp, "")
	if k != "" and _quer(k) and randf() < CAI:
		_chao.append({"k": k, "x": float(m.x), "y": float(m.y), "t0": t, "ph": randf() * TAU})


func _quer(k: String) -> bool:
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "traz" and v.itens.has(k):
			var no_chao := 0
			for c in _chao:
				no_chao += 1 if c.k == k else 0
			if int(itens.get(k, 0)) + no_chao < int(v.itens[k]):
				return true
	return false


func conversou(q: String) -> void:
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "fala" and q != dono(a.id) and not pronta(a):
			var l: Array = a.p.get("v", [])
			if not q in l:
				l.append(q)
				a.p.v = l
				a.p.n = l.size()
				_andou(a)


# captura.gd: pegou um inseto (esp vazio: fugiu)
func capturou(esp: String, calmo: bool, raro: bool) -> void:
	if esp == "":
		return
	_junta_col(esp, 0)
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "captura" and esp in v.esp and not pronta(a) and (calmo or not v.get("calma", false)) and (raro or not v.get("raro", false)):
			a.p.n = int(a.p.get("n", 0)) + 1
			_andou(a)
	grava()


# captura.gd: fim de uma pescaria. Devolve se foi recorde
func pescou(k: String, cm: int, ok: bool) -> bool:
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo != "pesca" or pronta(a):
			continue
		if ok and (k in v.peixes or "*" in v.peixes) and (not v.has("ate") or main.captura.hora() < float(v.ate)) and not (k == "bota" and not "bota" in v.peixes):
			a.p.n = int(a.p.get("n", 0)) + 1
			_andou(a)
		elif not ok and v.get("seguidos", false) and int(a.p.get("n", 0)) > 0:
			a.p.n = 0
			main.hud_node.toast("Escapou... a conta recomeça.")
			grava()
	return ok and _junta_col(k, cm)


func quer_bicho(esp: String) -> bool:
	return ativas.any(func(a): return _m(a.id).alvo.tipo == "captura" and esp in _m(a.id).alvo.esp and not pronta(a))


func quer_peixe() -> bool:
	return ativas.any(func(a): return _m(a.id).alvo.tipo == "pesca" and not pronta(a))


func pede_peixe(k: String) -> bool:
	return ativas.any(func(a): return _m(a.id).alvo.tipo == "pesca" and k in _m(a.id).alvo.peixes and not pronta(a))


func _junta_col(k: String, cm: int) -> bool:
	var c: Array = colecao.get(k, [0, 0])
	var rec: bool = int(c[0]) > 0 and cm > int(c[1])
	colecao[k] = [int(c[0]) + 1, maxi(int(c[1]), cm)]
	grava()
	return rec


func leu_quadro() -> void:
	for a in ativas:
		if _m(a.id).alvo.tipo == "quadro" and not a.p.get("ok", false):
			a.p.ok = true
			_andou(a)


# ---------------------------------------------------------------- o balão
func _pessoa() -> Dictionary:
	var it: Interior = main.torre.interior if main.get("torre") and main.torre else null
	if it == null:
		return {}
	var pc = it.alguem_perto()
	return pc if pc != null else {}


# {tipo, id}: "pronta", "oferta", "recado" (entregar algo a esta pessoa)
func assunto(q: String) -> Dictionary:
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "leva" and q in v.para and not q in a.p.get("v", []):
			return {"tipo": "recado", "id": a.id}
	for a in ativas:
		if dono(a.id) == q and pronta(a):
			return {"tipo": "pronta", "id": a.id}
	var l := abertas(q)
	if not l.is_empty() and not _calou.has(q):
		return {"tipo": "oferta", "id": l[0]}
	return {}


func perto() -> bool:
	return not _perto.is_empty() and ui == null


func _ve_perto() -> void:
	_perto = {}
	if ui != null or player.special or player.ferramenta != null:
		return
	var P := player.global_position
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "acha" and not a.p.get("ok", false) and P.distance_to(Vector2(v.lugar[0], v.lugar[1])) < PEGA:
			_perto = {"tipo": "achado", "id": a.id}
			return
	var pc := _pessoa()
	if pc.is_empty():
		_calou = {}
		return
	var s := assunto(str(pc.nome))
	if not s.is_empty():
		s.quem = str(pc.nome)
		_perto = s


func age() -> void:
	var s := _perto
	if s.is_empty():
		return
	var a = ativa(s.id)
	if s.tipo == "achado":
		var v: Dictionary = _m(s.id).alvo
		a.p.ok = true
		itens[v.item] = 1
		if main.loot and main.loot.floats:
			main.loot.floats.lvl_float(str(v.solta) if v.has("solta") else "+ " + str(d.itens[v.item]), Color("#ffcf5c"), player.global_position.x, player.global_position.y - 60.0, false)
		_andou(a)
		return
	if s.tipo == "recado":
		var v: Dictionary = _m(s.id).alvo
		var l: Array = a.p.get("v", [])
		l.append(s.quem)
		a.p.v = l
		itens[v.item] = maxi(0, int(itens.get(v.item, 0)) - 1)
		conversou(s.quem)
		_andou(a)
		main.hud_node.toast(d.recado[s.quem])
		main.torre.interior._dono_conversa(s.quem)
		return
	conversou(s.quem)
	main.torre.interior._dono_conversa(s.quem)
	abre(s.tipo, s.id)


# ---------------------------------------------------------------- telas
func abre(modo: String, id := "") -> void:
	if ui != null:
		return
	var pai: Node = main.hud_node.get_parent()
	if _camada.get_parent() != pai:         # junto da interface, fora do mundo: lá o toque chega
		if _camada.get_parent():
			_camada.get_parent().remove_child(_camada)
		pai.add_child(_camada)
	ui = Ui.new()
	ui.ms = self
	ui.modo = modo
	ui.id = id
	player.special = true
	main.hud_node.visible = false
	_camada.add_child(ui)


func fechou() -> void:
	ui = null
	player.special = false
	main.hud_node.visible = true


func cala(q: String) -> void:
	_calou[q] = true


# ---------------------------------------------------------------- quadro
func update(dt: float) -> void:
	t += dt
	_ve_perto()
	for i in range(ativas.size() - 1, -1, -1):
		var a: Dictionary = ativas[i]
		var v: Dictionary = _m(a.id).alvo
		if v.has("tempo") and not pronta(a) and ui == null:
			a.p.seg = float(a.p.get("seg", 0.0)) + dt
			if float(a.p.seg) >= float(v.tempo):
				larga(a.id)
				main.hud_node.toast("O tempo acabou! Fale com %s para tentar de novo." % d.quem[dono(a.id)].nome)
	var P := player.global_position
	for i in range(_chao.size() - 1, -1, -1):
		var c: Dictionary = _chao[i]
		var idade: float = t - float(c.t0)
		if idade > 120.0:
			_chao.remove_at(i)
		elif idade > 0.5 and player.jump_z < 12.0 and Vector2(P.x - c.x, (P.y - c.y) * 1.4).length() < 36.0:
			_chao.remove_at(i)
			itens[c.k] = int(itens.get(c.k, 0)) + 1
			if main.loot and main.loot.floats:
				main.loot.floats.lvl_float("+ " + str(d.itens[c.k]), Color("#ffcf5c"), c.x, c.y, false)
			if GameAudio.current:
				GameAudio.current.tone(660, 990, 0.12, 0.03, "sine")
			for a in ativas:
				var v: Dictionary = _m(a.id).alvo
				if v.tipo == "traz" and v.itens.has(c.k):
					_andou(a, c.k)
	_mundo.queue_redraw()


func _marca(p: Vector2, tipo: String) -> void:       # insígnia sobre quem tem algo a dizer: dourada para oferta, com brilho quando está pronta
	var y := sin(t * 2.4 + p.x) * 3.0
	var c := p + Vector2(0, y)
	if tipo != "oferta":
		for i in 3:
			_mundo.draw_circle(c, 23.0 + i * 5.0 + 2.0 * sin(t * 4.0), Color(1.0, 0.80, 0.34, 0.13), true, -1.0, true)
	var tx := icone("carta" if tipo == "recado" else "insignia")
	_mundo.draw_texture_rect(tx, Rect2(c - Vector2(19, 19), Vector2(38, 38)), false, Color(1, 1, 1, 0.96))


func _desenha() -> void:
	var v: Rect2 = main._view_rect().grow(120.0)
	for c in _chao:
		if not v.has_point(Vector2(c.x, c.y)):
			continue
		var idade: float = t - float(c.t0)
		var z := (sin(idade / 0.45 * PI) * 18.0 if idade < 0.45 else 2.0 + sin(t * 2.6 + c.ph) * 2.0) + 6.0
		_mundo.draw_set_transform(Vector2(c.x, c.y), 0.0, Vector2(1, 0.34))
		_mundo.draw_circle(Vector2.ZERO, 12.0, Color(0, 0, 0, 0.30))
		_mundo.draw_set_transform_matrix(Transform2D.IDENTITY)
		_mundo.draw_circle(Vector2(c.x, c.y - z - 8.0), 19.0 + sin(t * 4.0 + c.ph), Color(1.0, 0.85, 0.45, 0.16), true, -1.0, true)
		_mundo.draw_texture_rect(icone(c.k), Rect2(c.x - 15.0, c.y - z - 23.0, 30, 30), false)
	for a in ativas:
		var al: Dictionary = _m(a.id).alvo
		if al.tipo != "acha" or a.p.get("ok", false):
			continue
		var p := Vector2(al.lugar[0], al.lugar[1])
		if v.has_point(p):                                # o achado faísca no chão
			var k := 0.5 + 0.5 * sin(t * 3.0)
			_mundo.draw_circle(p + Vector2(0, -12), 20.0 + 5.0 * k, Color(1.0, 0.85, 0.45, 0.14 + 0.10 * k), true, -1.0, true)
			_mundo.draw_texture_rect(icone(al.item), Rect2(p + Vector2(-17, -31), Vector2(34, 34)), false)
			for i in 4:
				var g := t * 1.6 + i * TAU / 4.0
				var q := p + Vector2(cos(g) * 22.0, -14.0 + sin(g) * 13.0)
				var r := 2.0 + 1.4 * sin(t * 6.0 + i * 2.0)
				_mundo.draw_line(q - Vector2(r, 0), q + Vector2(r, 0), Color(1, 0.96, 0.75, 0.9), 1.2, true)
				_mundo.draw_line(q - Vector2(0, r), q + Vector2(0, r), Color(1, 0.96, 0.75, 0.9), 1.2, true)
	var it: Interior = main.torre.interior if main.get("torre") and main.torre else null
	if it == null or not it.sala in ["reino", "loja"]:
		return
	for pc in it._pecas[it.sala]:
		if pc.has("falas") and it._presente(pc) and v.has_point(pc.pos):
			var s := assunto(str(pc.nome))
			if not s.is_empty():
				_marca(pc.pos + Vector2(0, -172), s.tipo)
	if it.sala == "reino":                               # na rua, a marca fica sobre a porta de quem está lá dentro
		var portas := {"dalia": Vector2(5840, 7615), "otto": Vector2(7300, 8776)}
		for q in d.quem:
			if d.quem[q].has("porta"):
				portas[q] = Vector2(d.quem[q].porta[0], d.quem[q].porta[1])
		for q in portas:
			var p: Vector2 = Interior.REINO + portas[q]
			if v.has_point(p):
				var s := assunto(q)
				if not s.is_empty():
					_marca(p + Vector2(0, -98), s.tipo)
