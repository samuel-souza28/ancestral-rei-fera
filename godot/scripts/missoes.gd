extends Node
# Missões do Reino Nobre: data/missoes.json (quem pede, falas, alvo e prêmio). Capítulos de quatro: o seguinte abre com três prontas. Até três ao mesmo tempo.
# Alvos: mata, tipos, traz, leva, fala, usa, acha, quadro, caca (caca.gd). Materiais só caem quando uma missão ativa pede. Guardado em user://missoes.json. (sem class_name: entra em atualização)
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
var afin := {}                         # afinidade: pessoa -> xp
var _papo := {}                        # pessoa -> dia da última conversa que contou
var diario_aberta := ""                # missão que o diário mostra grande
var _rostos := {}
var ui: Control                        # tela aberta (missoes_ui.gd)
var t := 0.0
var _camada: CanvasLayer
var _mundo: Node2D
var _chao: Array = []                  # materiais caídos
var _calou := {}                       # quem já ouviu "agora não": só oferece de novo quando o Jin se afasta
var _perto := {}                       # o que o balão faz agora
var _tx := {}
var _aviso := {}                       # {ic, txt, t}: progresso ao lado do botão do diário
const Gato := preload("res://scripts/gato_major.gd")
const Caca := preload("res://scripts/caca.gd")
var caca = null                        # trilhas de rastros até a fera marcada
var _golpe := -1e9                     # vida do Jin no quadro anterior: se cair, "semgolpe" recomeça a conta
var _gato: Node2D = null               # o gato da Major no telhado, só com a missão ativa e o Jin no Reino
var olhar := Vector2.ZERO              # perto do telhado do gato a câmera sobe um pouco (cidade.gd usa no cam_extra)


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
			afin = j.get("afin", {})
			_papo = j.get("papo", {})
			if not j.has("afin"):              # jogo salvo antes da afinidade: conta as missões já feitas
				for id in feitas:
					if not _m(str(id)).is_empty():
						afin[dono(str(id))] = int(afin.get(dono(str(id)), 0)) + xp_afin(str(id))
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
	caca = Caca.new()
	caca.ms = self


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
	afin = {}
	_papo = {}
	_chao = []
	grava()


func grava() -> void:
	var f := FileAccess.open(FOLHA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"feitas": feitas, "ativas": ativas, "itens": itens, "tem": tem, "colecao": colecao, "afin": afin, "papo": _papo}))


# rosto do NPC (assets/retratos/<nome>_<expressao>.png); falta a expressão: indiferente; falta tudo: null
func rosto(q: String, ex: String) -> Texture2D:
	var k := q + "_" + ex
	if not _rostos.has(k):
		var tx: Texture2D = null
		for e in [ex, "indiferente"]:
			var ar := "res://assets/retratos/%s_%s.png" % [q, e]
			if ResourceLoader.exists(ar):
				tx = load(ar)
				break
		_rostos[k] = tx
	return _rostos[k]


func expressao(a: Dictionary) -> String:
	var c := conta(a)
	return "alegre" if c[0] >= c[1] else ("pensativo" if c[0] > 0 else "indiferente")


func icone(k: String) -> Texture2D:
	if not _tx.has(k):                  # item sem desenho próprio usa o de outro (data/missoes.json: ic_itens)
		_tx[k] = load("res://assets/missoes/%s.png" % str(d.get("ic_itens", {}).get(k, k)))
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
	if feitas.has(id) or ativa(id) != null or _m(id).get("falta", false):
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
		"variedade":
			return [mini(_variedade().size(), int(v.n)), int(v.n)]
		"caca":
			return [mini(int(a.p.get("lido", 0)), Caca.N) + (1 if a.p.get("ok", false) else 0), Caca.N + 1]
		"mata", "fala", "captura", "pesca":
			if v.has("especies"):                   # tantos peixes, de tantas espécies diferentes
				var n := mini(int(a.p.get("n", 0)), int(v.n))
				if a.p.get("v", []).size() < int(v.especies):
					n = mini(n, int(v.n) - 1)
				return [n, int(v.n)]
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
	if v.has("bebe") and Pocoes.current:                  # a poção da Zaira: o Jin bebe e sai correndo
		Pocoes.current.vigor = Pocoes.VIGOR
		Pocoes.current._faisca(str(v.bebe), true)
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
	if v.tipo == "caca" and caca:
		caca.larga(id)
	grava()
	zanga(dono(id), "Missão largada: %s" % _m(id).t if ui != null else "")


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
	if m.alvo.tipo == "variedade":                     # um de cada material vai para a guilda
		for k in _variedade().slice(0, int(m.alvo.n)):
			itens[k] = maxi(0, int(itens.get(k, 0)) - 1)
	ativas.erase(a)
	feitas[id] = true
	ganha_afin(dono(id), xp_afin(id))
	grava()
	if m.has("presente"):                              # o presente único da 20ª missão
		tem[str(m.presente.k)] = true
		grava()
		main.hud_node.toast("Presente: %s! %s" % [m.presente.nome, m.presente.efeito])
	if loot:
		loot.ganha(int(round(int(m.moedas) * (1.1 if tem.has("insignia") else 1.0) * (1.0 + Loot.ef("missao")))))
		for k in m.get("premio", {}):
			loot.junta(k, int(m.premio[k]))
	if main.levels:
		main.levels.add_xp(maxi(5, int(round(float(m.xp) * (1.0 + Loot.ef("xp_missao")) * main.levels.need(main.levels.lv)))), player.global_position.x, player.global_position.y - 90.0)
	_som([[523.0, 523.0, 0.12], [659.0, 659.0, 0.12], [784.0, 784.0, 0.12], [1046.0, 1046.0, 0.34]])


# ---------------------------------------------------------------- afinidade
func xp_afin(id: String) -> int:          # cada capítulo vale mais
	var m := _m(id)
	return int(m.get("af", 20 + 5 * (int(id.trim_prefix(dono(id))) / 4)))


func nivel(q: String) -> int:
	var n := 0
	var l: Array = d.afinidade.niveis
	for i in l.size():
		if int(afin.get(q, 0)) >= int(l[i][0]):
			n = i
	return n


func nome_nivel(q: String, n := -1) -> String:
	var k := nivel(q) if n < 0 else n
	var e: Array = d.afinidade.niveis[k]
	return str(e[2]) if d.quem.has(q) and d.quem[q].get("g", "") == "f" else str(e[1])


func fracao(q: String) -> float:          # quanto falta para o próximo nível (0 a 1)
	var l: Array = d.afinidade.niveis
	var n := nivel(q)
	if n >= l.size() - 1:
		return 1.0
	return clampf(float(int(afin.get(q, 0)) - int(l[n][0])) / float(int(l[n + 1][0]) - int(l[n][0])), 0.0, 1.0)


func ganha_afin(q: String, n: int) -> void:
	var antes := nivel(q)
	afin[q] = int(afin.get(q, 0)) + n
	var depois := nivel(q)
	if main.loot and main.loot.floats and n >= 5:
		main.loot.floats.lvl_float("+%d afinidade" % n, Color("#f59ab0"), player.global_position.x, player.global_position.y - 140.0, false)
	if depois > antes and d.quem.has(q):
		var pr: Dictionary = d.afinidade.presentes[depois]
		if loot:
			for k in pr:
				if k == "moedas":
					loot.ganha(int(pr[k]))
				else:
					loot.junta(k, int(pr[k]))
		_subiu = {"q": q, "n": depois, "t": t}
		var fl: Array = d.quem[q].get("af", [])
		main.hud_node.toast("%s agora é %s do Jin!%s" % [d.quem[q].nome, nome_nivel(q).to_lower(), ("  " + str(fl[depois - 1])) if fl.size() >= depois else ""])
		_som([[659.0, 659.0, 0.10], [880.0, 880.0, 0.10], [1175.0, 1175.0, 0.30]])
	grava()


var _subiu := {}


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
func hora() -> float:
	return main.captura.hora() if main.get("captura") and main.captura else Rotina.hora(main.solar)


func na_hora(v: Dictionary) -> bool:      # "h": [de, até], pode passar da meia-noite
	if not v.has("h"):
		return true
	var h := hora()
	var a := float(v.h[0])
	var b := float(v.h[1])
	return h >= a and h < b if a < b else h >= a or h < b


func _noite() -> String:                # a mesma noite vai do escurecer até a manhã seguinte
	return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60 - 43200))


func morreu(m: Dictionary, kind: String) -> void:
	var tp: String = str(m.t)
	if tp == "ambarraiva":                      # conta como Slime de Âmbar
		tp = "slimeambar"
	if m.has("marcada"):
		caca_venceu(str(m.marcada))
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "mata" and not pronta(a) and (tp in v.mon or "*" in v.mon) and (not v.has("com") or v.com == kind) and na_hora(v) and (not v.get("portal", false) or m.get("portal", false)):
			if v.has("rodada"):                    # [quantos, segundos]: cada rodada vencida no tempo conta uma
				var ts: Array = a.p.get("ts", [])
				ts = ts.filter(func(x): return t - float(x) <= float(v.rodada[1]))
				ts.append(t)
				a.p.ts = ts
				if ts.size() >= int(v.rodada[0]):
					a.p.ts = []
					a.p.n = int(a.p.get("n", 0)) + 1
					if int(a.p.n) < int(v.n):
						main.hud_node.toast("Rodada %d de %d vencida!" % [int(a.p.n), int(v.n)])
					_andou(a)
				else:
					_aviso = {"ic": str(_m(a.id).ic), "txt": "%d/%d" % [ts.size(), int(v.rodada[0])], "t": t, "ok": false}
				continue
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
	if k != "" and _quer(k) and randf() < CAI * (1.0 + Loot.ef("material")):
		_chao.append({"k": k, "x": float(m.x), "y": float(m.y), "t0": t, "ph": randf() * TAU})


func _quer(k: String) -> bool:
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "variedade" and not pronta(a) and int(itens.get(k, 0)) == 0 and not _chao.any(func(c): return c.k == k):
			return true
		if v.tipo == "traz" and v.itens.has(k) and na_hora(v):
			var no_chao := 0
			for c in _chao:
				no_chao += 1 if c.k == k else 0
			if int(itens.get(k, 0)) + no_chao < int(v.itens[k]):
				return true
	return false


func _variedade() -> Array:               # materiais de monstro que o Jin tem (um de cada)
	var l := []
	for k in d.cai.values():
		if int(itens.get(k, 0)) > 0 and not k in l:
			l.append(k)
	return l


# captura.gd: chance da borboleta rara (uma em quantas); com missão pedindo, fica mais fácil
func rara_em(esp: String) -> int:
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "captura" and v.get("raro", false) and esp in v.esp and not pronta(a) and na_hora(v):
			return 4
	return 30


func caca_venceu(id: String) -> void:
	var a = ativa(id)
	if a == null or a.p.get("ok", false):
		return
	a.p.ok = true
	if main.loot and main.loot.floats:
		main.loot.floats.lvl_float("Fera marcada vencida!", Color("#ffcf5c"), player.global_position.x, player.global_position.y - 150.0, false)
	_andou(a)


func _andou_caca(a: Dictionary, n: int) -> void:
	_aviso = {"ic": str(_m(a.id).alvo.get("rastro", _m(a.id).ic)), "txt": "%d/%d" % [n, Caca.N], "t": t, "ok": false}
	if n >= Caca.N:
		main.hud_node.toast(str(_m(a.id).alvo.get("perto", "O último rastro! A fera está por aqui.")))
	grava()


# missão que pede um peixe valente: quantas vezes ele foge de novo antes de cansar (captura.gd)
func valente(k: String) -> int:
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "pesca" and not pronta(a) and k in v.peixes and v.has("valente"):
			return int(v.valente)
	return 0


func conversou(q: String) -> void:
	var hoje := Time.get_date_string_from_system()
	if _papo.get(q, "") != hoje:
		_papo[q] = hoje
		ganha_afin(q, int(d.afinidade.get("papo", 3)) + int(Loot.ef("papo")))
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
		if v.tipo == "captura" and esp in v.esp and not pronta(a) and (calmo or not v.get("calma", false)) and (raro or not v.get("raro", false)) and na_hora(v):
			if v.get("dia", false) and a.p.get("dia", "") != Time.get_date_string_from_system():      # tudo no mesmo dia
				if int(a.p.get("n", 0)) > 0:
					main.hud_node.toast("Virou o dia: a conta de %s recomeça." % _m(a.id).t)
				a.p.n = 0
				a.p.dia = Time.get_date_string_from_system()
			if v.get("difs", false):                # uma de cada espécie
				var l: Array = a.p.get("v", [])
				if esp in l:
					continue
				l.append(esp)
				a.p.v = l
				a.p.n = l.size()
			else:
				a.p.n = int(a.p.get("n", 0)) + 1
			_andou(a)
	grava()


# captura.gd: fim de uma pescaria. Devolve se foi recorde
func pescou(k: String, cm: int, ok: bool) -> bool:
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo != "pesca" or pronta(a):
			continue
		if ok and (k in v.peixes or "*" in v.peixes) and (not v.has("ate") or main.captura.hora() < float(v.ate)) and na_hora(v) and (not v.get("chuva", false) or main.captura.chove()) and not (bool(main.captura.d.peixes.get(k, {}).get("missao", false)) and not k in v.peixes):
			a.p.n = int(a.p.get("n", 0)) + 1
			if v.has("especies"):
				var l: Array = a.p.get("v", [])
				if not k in l:
					l.append(k)
				a.p.v = l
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
		if dono(a.id) == q and _m(a.id).alvo.tipo == "mistura" and not a.p.get("ok", false):
			return {"tipo": "mistura", "id": a.id}
	for a in ativas:
		if dono(a.id) == q and pronta(a):
			return {"tipo": "pronta", "id": a.id}
	var l := abertas(q)
	if not l.is_empty() and not _calou.has(q):
		return {"tipo": "oferta", "id": l[0]}
	return {}


func lugar(v: Dictionary) -> Vector2:          # "sala" e "arte": ponto na arte de uma sala do Interior (jardim, catarata...)
	if v.has("sala"):
		return Interior.mundo(str(v.sala), Vector2(v.arte[0], v.arte[1]))
	return Vector2(v.lugar[0], v.lugar[1])


func perto() -> bool:
	return not _perto.is_empty() and ui == null


func _ve_perto() -> void:
	_perto = {}
	if ui != null or player.special or player.ferramenta != null:
		return
	var P := player.global_position
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "acha" and not a.p.get("ok", false) and na_hora(v) and P.distance_to(lugar(v)) < float(v.get("raio", PEGA)):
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
		main.hud_node.toast(str(v.get("diz", d.recado.get(s.quem, ""))))
		main.torre.interior._dono_conversa(s.quem)
		return
	conversou(s.quem)
	main.torre.interior._dono_conversa(s.quem)
	abre(s.tipo, s.id)


# hud.gd: conversa com o Júpiter; entrega o recado de uma missão, se houver (devolve true)
func fala_jupiter() -> bool:
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.tipo == "leva" and "jupiter" in v.para and not "jupiter" in a.p.get("v", []):
			var l: Array = a.p.get("v", [])
			l.append("jupiter")
			a.p.v = l
			itens[v.item] = maxi(0, int(itens.get(v.item, 0)) - 1)
			_andou(a)
			main.hud_node.toast(str(v.get("diz", d.recado.get("jupiter", ""))))
			return true
	return false


# missoes_ui.gd: a mistura certa no caldeirão
func misturou(id: String) -> void:
	var a = ativa(id)
	if a != null and not a.p.get("ok", false):
		a.p.ok = true
		_andou(a)


# ---------------------------------------------------------------- telas
func abre(modo: String, id := "") -> void:
	if ui != null:
		return
	_junto_da_hud()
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


# o rosto insatisfeito aparece por uns dois segundos, junto do aviso
var _zangado: Control = null
func zanga(q: String, txt := "") -> void:
	if rosto(q, "insatisfeito") == null or main.hud_node == null:
		return
	_junto_da_hud()
	if is_instance_valid(_zangado):
		_zangado.queue_free()
	_zangado = Control.new()
	_zangado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zangado.set_meta("q", q)
	_zangado.set_meta("txt", txt)
	_zangado.set_meta("t0", t)
	_zangado.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_zangado.draw.connect(_desenha_zanga.bind(_zangado))
	_camada.add_child(_zangado)


func _desenha_zanga(z: Control) -> void:
	var idade: float = t - float(z.get_meta("t0"))
	if idade > 2.4:
		return
	var al := smoothstep(0.0, 0.18, idade) * (1.0 - smoothstep(2.0, 2.4, idade))
	var vs := z.get_viewport_rect().size
	var u := clampf(vs.y / 440.0, 0.78, 1.5)
	var l := 92.0 * u
	var hud: Node = main.hud_node
	var base: float = hud._toast_y if hud._toast_y > 0.0 and hud._toast != null and hud._toast.visible else vs.y * 0.80
	var txt := str(z.get_meta("txt"))
	var r := Rect2(vs.x * 0.5 - l * 0.5, base - l - 10.0 * u + (1.0 - al) * 10.0, l, l)
	if txt != "":                                     # com uma tela aberta, o aviso vai junto do rosto, no meio
		var f: Font = load("res://assets/menu/gaia.woff2")
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * u)).x + 28.0 * u
		var bx := Rect2(vs.x * 0.5 - (l + tw) * 0.5 + l - 6.0 * u, vs.y * 0.5 - 22.0 * u, tw, 44.0 * u)
		r = Rect2(bx.position.x - l + 6.0 * u, vs.y * 0.5 - l * 0.5 + (1.0 - al) * 10.0, l, l)
		var sbt := StyleBoxFlat.new()
		sbt.bg_color = Color(14 / 255.0, 20 / 255.0, 36 / 255.0, 0.94)
		sbt.border_color = Color(233 / 255.0, 196 / 255.0, 106 / 255.0, 0.7)
		sbt.set_border_width_all(1)
		sbt.set_corner_radius_all(int(14 * u))
		sbt.shadow_color = Color(0, 0, 0, 0.5)
		sbt.shadow_size = int(10 * u)
		z.draw_style_box(sbt, bx)
		z.draw_string(f, Vector2(bx.position.x + 18.0 * u, bx.get_center().y + 5.0 * u), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * u), Color("#f6ecd0"))
	z.modulate.a = al
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.20, 0.15, 0.10)
	sb.border_color = Color("#d9a441")
	sb.set_border_width_all(int(maxf(2.0, 2.5 * u)))
	sb.set_corner_radius_all(int(12 * u))
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = int(8 * u)
	sb.anti_aliasing_size = 1.0
	z.draw_style_box(sb, r)
	var tx := rosto(str(z.get_meta("q")), "insatisfeito")
	var dentro := r.grow(-3.0 * u)
	var ts := tx.get_size()
	var k := dentro.size.y / ts.y
	var src := Rect2((ts.x - minf(ts.x, dentro.size.x / k)) * 0.5, 0, minf(ts.x, dentro.size.x / k), ts.y)
	z.draw_texture_rect_region(tx, Rect2(dentro.position.x + (dentro.size.x - src.size.x * k) * 0.5, dentro.position.y, src.size.x * k, dentro.size.y), src)


func _junto_da_hud() -> void:
	var pai: Node = main.hud_node.get_parent()
	if _camada.get_parent() != pai:         # junto da interface, fora do mundo: lá o toque chega
		if _camada.get_parent():
			_camada.get_parent().remove_child(_camada)
		pai.add_child(_camada)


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
	_ve_corrida(dt)
	_cuida_gato(dt)
	if caca:
		caca.update(dt)
	_ve_golpe()
	if is_instance_valid(_zangado):
		if t - float(_zangado.get_meta("t0")) > 2.4:
			_zangado.queue_free()
			_zangado = null
		else:
			_zangado.queue_redraw()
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
				if (v.tipo == "traz" and v.itens.has(c.k)) or v.tipo == "variedade":
					_andou(a, c.k)
	_mundo.queue_redraw()


func _cuida_gato(dt: float) -> void:
	var v := {}
	var it: Interior = main.torre.interior if main.get("torre") and main.torre else null
	if it != null and it.sala == "reino":
		for a in ativas:
			var al: Dictionary = _m(a.id).alvo
			if al.tipo == "acha" and al.has("gato") and not a.p.get("ok", false):
				v = al
	var quer := Vector2.ZERO
	if not v.is_empty():
		var dist := player.global_position.distance_to(Vector2(v.lugar[0], v.lugar[1]))
		quer = Vector2(0, -215.0 * (1.0 - smoothstep(320.0, 600.0, dist)))
	olhar = olhar.lerp(quer, 1.0 - exp(-dt * 2.5))
	if v.is_empty():
		if is_instance_valid(_gato):
			_gato.queue_free()
		_gato = null
		return
	if not is_instance_valid(_gato):
		_gato = Gato.new()
		_gato.name = "GatoMajor"
		_gato.jin = player
		it.ysort.add_child(_gato)
		_gato.monta(v.gato, float(v.gato.base))
	_gato.viu = player.global_position.distance_to(Vector2(v.lugar[0], v.lugar[1])) < float(v.get("raio", PEGA))
	_gato.passo(dt)


func _ve_golpe() -> void:                # "semgolpe": a vida do Jin caiu, a conta recomeça (subir de nível ou poção não contam)
	var vi = main.hud_node.get("vitals") if main.hud_node else null
	if vi == null:
		return
	var hp := float(vi.v.hp)
	var caiu := _golpe > -1e8 and hp < _golpe - 0.5
	_golpe = hp
	if not caiu:
		return
	for a in ativas:
		var v: Dictionary = _m(a.id).alvo
		if v.get("semgolpe", false) and v.tipo == "traz" and not pronta(a):      # as bolsas estouram na mochila
			var tinha := false
			for k in v.itens:
				tinha = tinha or int(itens.get(k, 0)) > 0
				itens[k] = 0
			if tinha:
				_som([[392.0, 262.0, 0.22]])
				main.hud_node.toast("Levou um golpe e o que levava estourou! %s recomeça." % _m(a.id).t)
				grava()
			continue
		if v.get("semgolpe", false) and not pronta(a) and int(a.p.get("n", 0)) > 0:
			a.p.n = 0
			_som([[392.0, 262.0, 0.22]])
			main.hud_node.toast("Levou um golpe! A conta de %s recomeça." % _m(a.id).t)
			grava()


var _correu := 0.0
func _ve_corrida(dt: float) -> void:     # entrega frágil: correndo, quebra
	_correu = _correu + dt if player.moving and player.running and not player.special else 0.0
	if _correu < 0.35:
		return
	for i in range(ativas.size() - 1, -1, -1):
		var a: Dictionary = ativas[i]
		var v: Dictionary = _m(a.id).alvo
		if v.get("semcorrer", false) and not pronta(a):
			larga(a.id)
			_som([[392.0, 262.0, 0.22]])
			main.hud_node.toast(str(v.get("quebra", "Correu e quebrou! Fale com %s para tentar de novo.")).replace("%s", d.quem[dono(a.id)].nome))
	_correu = 0.0



func _marca(p: Vector2, tipo: String, fase := -1.0) -> void:       # insígnia sobre quem tem algo a dizer: dourada para oferta, com brilho quando está pronta
	var y := sin(t * 2.4 + (p.x if fase < 0.0 else fase)) * 3.0          # quem anda leva a fase dele: com p.x a insígnia tremia (1.3.2)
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
		if al.tipo != "acha" or a.p.get("ok", false) or not na_hora(al) or al.has("gato"):
			continue
		var p := lugar(al)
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
	if caca:
		caca.desenha(_mundo, v, t)
	if is_instance_valid(_gato) and main.solar and Solar.lighting:      # de noite, os olhos do gato brilham no telhado
		var n := float(main.solar.state.get("nightness", 0.0))
		if n > 0.25:
			for o in _gato.olhos():
				_mundo.draw_circle(o, 5.0, Color(0.80, 1.0, 0.45, 0.22 * n), true, -1.0, true)
				_mundo.draw_circle(o, 1.9, Color(0.90, 1.0, 0.60, 0.95 * n), true, -1.0, true)
	var it: Interior = main.torre.interior if main.get("torre") and main.torre else null
	if it == null or not it.sala in ["reino", "loja"]:
		return
	for pc in it._pecas[it.sala]:
		if pc.has("falas") and it._presente(pc) and v.has_point(pc.pos):
			var s := assunto(str(pc.nome))
			if not s.is_empty():
				var g: Node2D = it.cidade.povo.get(pc.nome) if it.sala == "reino" and it.cidade else null      # vai junto com quem anda, na altura da cabeça
				var alto := 172.0
				if g and g.get("m") is Dictionary and g.m.has("alt"):
					alto = float(g.m.alt) + 37.0
				if it.sala == "reino" and it.cidade and it.cidade.papos and it.cidade.papos.falando(str(pc.nome)):
					continue
				_marca((g.position if g else pc.pos) - Vector2(0, alto), s.tipo, float(hash(str(pc.nome)) % 628) / 100.0)
	if it.sala == "reino":                               # na rua, a marca fica sobre a porta de quem está lá dentro
		var portas := {"dalia": Vector2(5840, 7615), "otto": Vector2(7300, 8776)}
		for q in d.quem:
			if d.quem[q].has("porta"):
				portas[q] = Vector2(d.quem[q].porta[0], d.quem[q].porta[1])
		var h := Rotina.hora(main.solar)
		for q in portas:
			if q in Rotina.PASSEIA and Rotina.na_rua(q, h) and it.cidade and it.cidade.povo.has(q):      # saiu para passear: a insígnia vai com ela, não fica na porta
				continue
			var p: Vector2 = Interior.REINO + portas[q]
			if v.has_point(p):
				var s := assunto(q)
				if not s.is_empty():
					_marca(p + Vector2(0, -98), s.tipo)
