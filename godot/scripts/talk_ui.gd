class_name TalkUi
extends Control
# Duas janelas da v508 que faltavam no Godot:
# - a conversa com o Júpiter (jupCtx, JUP_INTRO/JUP_FERAL_INTRO/JUP_OPEN/JUP_TOPIC/JUP_CLOSE, jupBuildScript,
#   #jupBtn "Falar com Júpiter (E)" a 90 px e #jupBox com "Continuar ▸"; fecha a 170 px);
# - a placa de notícias ao lado da Árvore Gigante (SIGN_NEWS/openSignNews): toque na placa a até 320 px do Jin.
# Fonte: a Gaia Âmbar do tema da HUD (hudV438 troca todas as fontes da v508 por ela).

const JUP_INTRO := [
	["J", "Então você é o herdeiro. Eu esperava por você, Jin."],
	["J", "A magia ancestral é a arte de converter palavras simples em magia. Você só precisa saber as palavras certas e ter a intenção correta."],
	["Jin", "Eu não sei nada sobre magia..."],
	["J", "Não se preocupe. Você tem o sangue do primeiro rei. Você só precisa despertar o seu poder."],
	["J", "O livro e a varinha são apenas auxiliares. Com talento e prática, você pode conjurar sem eles."],
	["Jin", "Então como eu aprendo as palavras certas?"],
	["J", "Leia o livro da magia ancestral, memorize os feitiços, pronuncie com clareza e firmeza, e imagine o resultado que deseja."],
	["J", "Vamos tentar um feitiço simples. Diga “ignis”, a palavra para fogo em latim, e aponte para onde quer que o fogo saia."],
	["Jin", "Ignis!"],
	["J", "Mais alto, Jin. Mais alto e mais forte. Você tem que ter confiança e determinação."],
	["J", "A magia é algo simples, porém poderoso. Exige disciplina e muito estudo."],
	["Jin", "Se eu me esforçar, poderei ser tão forte quanto o senhor?"],
	["J", "Se você se esforçar… poderá ser mais forte do que eu, Jin."],
]
# no alto da colina, atrás da porta branca (texto do livro). Quem fala, a fala e a pose ou o acontecimento
const JUP_COLINA := [
	["J", "Você vê o reino de Gaia? Ele é governado por um tirano. Apenas alguém da linhagem real pode tirá-lo de lá, e você é esse alguém!", "gaia"],
	["J", "Por isso te digo: você terá que treinar e se esforçar muito, para ter o poder necessário e estabelecer a verdadeira paz para o reino inteiro, tanto para os nobres quanto para os mais humildes."],
	["", "Júpiter observa o reino ao longe. Seu sorriso desaparece aos poucos, como se carregasse séculos de arrependimentos.", "triste"],
	["J", "Se você se esforçar… poderá ser mais forte do que eu, Jin."],
	["Jin", "Mais forte… do que um mago imortal?"],
	["J", "A imortalidade não é sinônimo de grandeza. Eu vivi dois mil anos… e falhei em proteger este reino.", "triste"],
	["J", "Falhei com David. Falhei com a guarda. Falhei com você.", "triste"],
	["Jin", "Então… por que me salvar? Por que o Mágica me trouxe até aqui?", "triste"],
	["", "O vento sopra mais forte no topo da colina. As flores balançam, como se reagissem à pergunta.", "vento"],
	["J", "Porque o sangue que corre em suas veias não pertence apenas a reis… Ele pertence ao mundo desconhecido.", "ajoelha"],
	["J", "Há quatorze anos, quando o rei Saul fez seu pacto, o destino começou a se mover. No mesmo ano, um bebê com olhos de leão desapareceu… e foi escondido entre os esquecidos.", "ajoelha"],
	["Jin", "Então… eu sou o príncipe perdido?", "ajoelha"],
	["J", "Você é Jin, do vilarejo de Uz, mas também é o herdeiro de David. E será… se sobreviver… o primeiro herói a atravessar o mundo desconhecido e retornar vivo.", "ajoelha"],
	["J", "O dragão vermelho falou a verdade: o fim já começou, e seu treinamento… começa agora.", "aponta"],
	["Jin", "Então me ensine. Não vou fugir do meu destino.", "aponta"],
	["", "O vento uiva. As flores brilham.", "brilha"],
]
const JUP_FERAL_INTRO := [
	["J", "Você se levantou, Jin. Vi tudo: as orelhas, a juba, a cauda e as garras."],
	["Jin", "Então… eu continuo sendo eu?"],
	["J", "Continua. Agora você conhece melhor tudo o que é."],
	["J", "Eu falhei em proteger este reino, e falhei com David. Não quero falhar com você também."],
	["Jin", "O que eu faço agora?"],
	["J", "Treine com o Lobo e aprenda a controlar a fera. Gaia ainda está sob o tirano, e daqui de cima você pode enxergá-lo melhor."],
]
# "ok": lista de condições que precisam valer juntas; "!x" = x falso; [] = sempre
const JUP_OPEN := [
	{"id": "o_feral_hill", "ok": ["feral", "hill"], "j": "Daqui de cima, a colina mostra o bosque inteiro. Com o Sangue Feral, o vento me parece mais calmo.", "jin": "É como se o bosque respirasse comigo."},
	{"id": "o_feral", "ok": ["feral"], "j": "Você não é mais o garoto que chegou à torre. Seu sangue agora fala com a floresta.", "jin": "Ainda não sei se gosto disso."},
	{"id": "o_portal", "ok": ["portalHour"], "j": "Está perto das sete da noite. Os portais vão se abrir, e com eles os fungos.", "jin": "Então eu preciso estar pronto."},
	{"id": "o_dawn", "ok": ["dawn"], "j": "O amanhecer é o melhor momento para estudar. A luz volta e as criaturas da noite se escondem.", "jin": "Dormi pouco, mas estou acordado."},
	{"id": "o_day", "ok": ["day"], "j": "O sol está alto. Repare nas abelhas-íris: quando o dia está bom, voam em linha reta.", "jin": "Elas parecem ter um destino."},
	{"id": "o_dusk", "ok": ["dusk"], "j": "O sol está se pondo. Os insetos já começam a se recolher.", "jin": "Então é hora de voltar?"},
	{"id": "o_night", "ok": ["night"], "j": "A noite é do lobo e da lua. Fique atento, Jin.", "jin": "Sinto que alguma coisa me observa."},
	{"id": "o_storm", "ok": ["storm"], "j": "A tempestade é um aviso da natureza. Procure abrigo sob as árvores de âmbar.", "jin": "Não vou fugir dela."},
	{"id": "o_rain", "ok": ["rain"], "j": "Esta chuva alimenta as raízes. Não se apresse para sair dela.", "jin": "O cheiro de terra molhada é bom."},
	{"id": "o_default", "ok": [], "j": "Você voltou. Gosto de ver alguém que não desiste de aprender.", "jin": "Eu tenho muito a aprender."},
]
const JUP_TOPIC := [
	{"id": "t_fireflies", "ok": ["fireflies"], "j": "Vê essas luzes? São vaga-lumes. Eles seguem as flores, não a pressa de quem passa.", "jin": "Eu ia pisar nelas sem perceber."},
	{"id": "t_bugs", "ok": ["bugs"], "j": "Besouros-diamante estão por perto. Os mestres de poções os procuram. Colha sem pisar.", "jin": "Eles brilham como joias."},
	{"id": "t_water", "ok": ["water"], "j": "A água do rio guarda peixes raros. Quem bebe dela sem respeito costuma se arrepender.", "jin": "Vou tomar cuidado."},
	{"id": "t_fungos", "ok": ["fungos"], "j": "Esses fungos não nasceram do bosque. Eles saem dos portais. Recue quando o chão tremer.", "jin": "Eles são fortes?"},
	{"id": "t_fungos_feral", "ok": ["fungos", "feral"], "j": "Com a fera, você corta mais rápido. Mas não corte sem pensar: o excesso também cansa.", "jin": "Vou tentar medir a força."},
	{"id": "t_slimes", "ok": ["slimes"], "j": "Os slimes são calmos até as 18h30. Depois disso, ficam traiçoeiros.", "jin": "Então tenho horário para caçar."},
	{"id": "t_lobo", "ok": ["lobo"], "j": "O Lobo de Âmbar não ensina com palavras. Observe os movimentos dele.", "jin": "Ele me derrubou tantas vezes…"},
	{"id": "t_portals", "ok": ["portals"], "j": "Os portais estão abertos. Pense antes de atravessar. Um passo errado e você volta ferido.", "jin": "Não atravesso sem saber o que há do outro lado."},
	{"id": "t_hill", "ok": ["hill", "!feral"], "j": "Daqui de cima você enxerga mais do bosque. Gaia está lá, bem longe.", "jin": "Dá para ver até o reino?"},
	{"id": "t_moon", "ok": ["night", "!feral"], "j": "Repare na lua. Ela não é só luz. Ela responde a quem tem o sangue certo.", "jin": "Às vezes sinto que ela me chama."},
	{"id": "t_magic", "ok": [], "j": "Você já conjurou ignis. Foi um desastre para a torre, mas um excelente começo.", "jin": "Ainda sinto vergonha disso."},
	{"id": "t_lore", "ok": [], "j": "Eu vivi dois mil anos e falhei em proteger este reino. Falhei com David, com a guarda, com você.", "jin": "Então por que me ajuda?"},
	{"id": "t_lore2", "ok": ["!feral"], "j": "Não sou imortal por sabedoria. Sou imortal porque ainda não terminei o que comecei.", "jin": "Então eu também tenho algo a terminar."},
	{"id": "t_feral_night", "ok": ["feral", "night"], "j": "À noite a sua fera ouve a lua com mais clareza. Use isso com cuidado.", "jin": "Parece um presente e uma responsabilidade."},
	{"id": "t_feral_day", "ok": ["feral", "!night"], "j": "De dia, a fera dorme, mas os sentidos ficam afiados. Você percebe o vento antes da chuva.", "jin": "É verdade, eu percebo."},
]
const JUP_CLOSE := [
	{"id": "c_feral", "ok": ["feral"], "j": "Vá. Gaia espera, e David já esperou demais."},
	{"id": "c_night", "ok": ["night"], "j": "Descanse quando a lua se for. Você vai precisar de fôlego."},
	{"id": "c_default", "ok": [], "j": "Volte quando quiser. Eu continuo aqui, no mesmo lugar."},
]
const SIGN_NEWS := [
	{"tag": "CORREIO AMAZÔNICO · Edição Especial · Manaus, Amazonas", "title": "Corrida pelas terras raras coloca o Amazonas no centro da disputa global", "paras": [
		"A descoberta de megajazidas de minerais críticos em Apuí e na região de Pitinga transformou o coração da floresta na nova fronteira tecnológica do planeta. Essenciais para a fabricação de turbinas eólicas, carros elétricos e equipamentos de defesa, as terras raras amazônicas já atraem investimentos bilionários de potências estrangeiras.",
		"Enquanto o governo negocia parcerias estratégicas para quebrar o monopólio internacional do setor, cientistas e lideranças locais cobram rigoroso controle ambiental.",
		"\"O subsolo da Amazônia guarda o futuro da transição energética, mas o preço da extração não pode ser a destruição da floresta\", alertam especialistas. Com o prazo das novas restrições internacionais se aproximando, o estado vive a expectativa entre o salto econômico e o risco de um novo ciclo de exploração predatória."]},
	{"tag": "ALERTA VERDE · Boletim Ambiental · Manaus, Amazonas", "title": "Fumaça encobre a floresta: avanço das queimadas ameaça o pulmão do mundo", "paras": [
		"O aumento alarmante dos focos de incêndio na região amazônica acendeu o sinal vermelho entre brigadistas, cientistas e comunidades ribeirinhas. Impulsionadas pelo desmatamento ilegal e pelas secas severas, as chamas já destruíram milhares de hectares de mata nativa, comprometendo a biodiversidade e encobrindo cidades inteiras com uma densa nuvem de fumaça tóxica.",
		"Além da perda irreparável da fauna e da flora, a fumaça agrava doenças respiratórias na população local e altera o regime de chuvas em todo o país.",
		"\"A floresta em pé vale muito mais do que cinzas. Cada hectare queimado é um passo atrás na luta contra as mudanças climáticas\", reforçam os especialistas em conservação. Equipes de combate ao fogo seguem atuando na linha de frente, mas o apelo é pela fiscalização rigorosa e pela conscientização coletiva antes que o dano seja irreversível."]},
]

var main: Node
var hud: Node
# estado do JUP da v508 (não é salvo: começa de novo a cada partida)
var talks := 0
var used := {}
var open := false
var li := 0
var script_lines: Array = []
var evento := ""                 # o que acontece na fala atual (jardim.gd mexe no vento, nas nuvens e nas flores)
var historia := false

var _btn: Button
var _box: PanelContainer
var _name: Label
var _text: Label
var _next: Button
var _troca: Button
var _news: Control
var _card: PanelContainer
var _scroll: ScrollContainer
var _news_body: VBoxContainer
var _news_measure: Array = []     # [Label, tamanho da fonte, espaço depois]
var _tap_index := -1
var _tap_pos := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_jup()


func _font() -> Font:
	return get_theme_default_font()


# altura de linha do CSS (line-height) com a fonte do tema
func _line_gap(px: int, lh: float) -> int:
	var f := _font()
	return maxi(0, roundi(px * lh - f.get_height(px)))


func _sb(bg: Color, border: Color, bw: int, rad: int, ph: int, pv: int, shadow: Color, ssize: int, soff: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = ph
	sb.content_margin_right = ph
	sb.content_margin_top = pv
	sb.content_margin_bottom = pv
	sb.shadow_color = shadow
	sb.shadow_size = ssize
	sb.shadow_offset = Vector2(0, soff)
	return sb


func _style_button(b: Button, sb: StyleBoxFlat, fg: Color, px: int) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", px)
	for k in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, fg)
	for k in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(k, sb)


# ---------- Júpiter ----------
func _build_jup() -> void:
	# #jupBtn: direita 14 px, 46% da altura; fundo #0b1510ee, borda 2 px #c99a3c, cantos 14, 9×13
	_btn = Button.new()
	_btn.name = "JupBtn"
	_btn.text = "Falar com Júpiter (E)"
	var bold := FontVariation.new()
	bold.base_font = _font()
	bold.variation_embolden = 0.6
	_btn.add_theme_font_override("font", bold)
	_style_button(_btn, _sb(Color("#0b1510ee"), Color("#c99a3c"), 2, 14, 13, 9, Color(0, 0, 0, 0.67), 12, 8.0), Color("#fff6d9"), 14)
	_btn.visible = false
	_btn.pressed.connect(start)
	add_child(_btn)
	# #jupBox: embaixo (12 px dos lados, 14 px do pé), até 560 px; fundo #08120ef2, borda 2 px #c99a3c, cantos 16, 14×16
	_box = PanelContainer.new()
	_box.name = "JupBox"
	_box.add_theme_stylebox_override("panel", _sb(Color("#08120ef2"), Color("#c99a3c"), 2, 16, 16, 14, Color(0, 0, 0, 0.8), 18, 14.0))
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.visible = false
	add_child(_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_box.add_child(v)
	_name = Label.new()
	_name.add_theme_font_override("font", bold)
	_name.add_theme_font_size_override("font_size", 15)
	_name.add_theme_color_override("font_color", Color("#e8c46a"))
	v.add_child(_name)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	v.add_child(gap)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 15)
	_text.add_theme_color_override("font_color", Color("#fff6d9"))
	_text.add_theme_constant_override("line_spacing", _line_gap(15, 1.4))
	v.add_child(_text)
	var gap2 := Control.new()
	gap2.custom_minimum_size.y = 10
	v.add_child(gap2)
	var row := HBoxContainer.new()
	v.add_child(row)
	_next = Button.new()
	_next.text = "Continuar ▸"
	_next.add_theme_font_override("font", bold)
	_style_button(_next, _sb(Color("#e8c46a"), Color("#e8c46a"), 0, 10, 14, 7, Color(0, 0, 0, 0), 0, 0.0), Color("#0b1510"), 14)
	_next.pressed.connect(next_line)
	row.add_child(_next)
	_troca = Button.new()                       # trocar pontos de passiva por atributo (só com a Árvore Elemental aberta)
	_troca.text = "Trocar pontos"
	_troca.add_theme_font_override("font", bold)
	_style_button(_troca, _sb(Color("#2f6a58"), Color("#c7973e"), 1, 10, 14, 7, Color(0, 0, 0, 0), 0, 0.0), Color("#fff3c4"), 14)
	_troca.pressed.connect(func():
		close()
		if hud.ensure_inv():
			hud.inv.abre_elemental(true))
	row.add_child(_troca)
	row.add_theme_constant_override("separation", 10)


func _ok(conds: Array, c: Dictionary) -> bool:
	for k in conds:
		var s: String = k
		if s.begins_with("!"):
			if bool(c.get(s.substr(1), false)):
				return false
		elif not bool(c.get(s, false)):
			return false
	return true


func _first(pool: Array, c: Dictionary) -> Dictionary:
	for x in pool:
		if _ok(x.ok, c) and not used.has(x.id):
			return x
	for x in pool:
		if _ok(x.ok, c):
			return x
	return pool[pool.size() - 1]


func _many(pool: Array, c: Dictionary, n: int) -> Array:
	var cand: Array = []
	for x in pool:
		if _ok(x.ok, c) and not used.has(x.id):
			cand.append(x)
	for i in range(cand.size() - 1, 0, -1):
		var k := randi() % (i + 1)
		var t = cand[i]
		cand[i] = cand[k]
		cand[k] = t
	var out: Array = cand.slice(0, n)
	if out.size() < n:
		for x in pool:
			if out.size() >= n:
				break
			if _ok(x.ok, c) and not out.has(x):
				out.append(x)
	return out


# jupCtx: o momento em que a conversa começa (hora, clima, colina, fera, lobo, insetos, água, monstros)
func context() -> Dictionary:
	var mon = main.get("monsters") if main else null
	var solar = main.get("solar") if main else null
	var player: Node2D = _player()
	var mn: float = mon.clock_min() if mon else 720.0
	var sunrise: float = solar.sunrise if solar else 330.0
	var portal_hour: bool = mon._portal_win(mn) if mon else false
	var night: bool = (mon.clk_night(mn) if mon else (mn >= 1140.0 or mn < sunrise)) and not portal_hour
	var wfx = main.get("weather_fx") if main else null
	var rt: String = wfx.rain_tier() if wfx else ""
	var hill = main.get("hill") if main else null
	var feral = main.get("feral") if main else null
	var lobo = main.get("lobo") if main else null
	var ins = main.get("insects") if main else null
	var c := {"min": mn,
		"dawn": mn >= sunrise and mn < 600.0, "day": mn >= 600.0 and mn < 1020.0,
		"dusk": mn >= 1020.0 and mn < Monsters.PORTAL_OPEN_MIN,
		"portalHour": portal_hour, "night": night,
		"rain": rt != "", "storm": rt == "tempestade",
		"hill": hill != null and int(hill.level) > 0,
		"feral": feral != null and bool(feral.feral),
		"lobo": lobo != null and str(lobo.state) != "absent",
		"fireflies": ins != null and ins.firefly_lights() > 0,
		"bugs": ins != null and int(ins.shown) >= 2,
		"portals": mon != null and mon.portals.size() > 0,
		"water": false, "fungos": false, "slimes": false}
	if _na_colina():                                    # lá em cima: Gaia à vista, os besouros nas flores e o Lobo por perto
		c.hill = not c.feral
		c.bugs = true
		c.lobo = main.torre.interior.jardim.lobo.state != "absent"
		c.fireflies = false
		return c
	var river = main.get("river") if main else null
	if player and river:
		var p := player.global_position
		for d in [Vector2(70, 0), Vector2(-70, 0), Vector2(0, 70), Vector2(0, -70)]:
			if river.zone_at(p.x + d.x, p.y + d.y) < 3:
				c.water = true
	if player and mon:
		var p := player.global_position
		for m in mon.list:
			if m.dead:
				continue
			if Vector2(m.x - p.x, m.y - p.y).length() > 420.0:
				continue
			var T: Dictionary = Monsters.MON_T.get(m.t, {})
			if T.has("fungo"):
				c.fungos = true
			if T.get("slime", false):
				c.slimes = true
	return c


func build_script(c: Dictionary = {}) -> Array:
	if c.is_empty():
		c = context()
	var S: Array = []
	var pair := func(x: Dictionary) -> Array:
		var r: Array = [["J", x.j]]
		if x.has("jin"):
			r.append(["Jin", x.jin])
		return r
	if talks == 0:
		S.append_array(JUP_FERAL_INTRO if c.feral else JUP_INTRO)
	else:
		var o := _first(JUP_OPEN, c)
		used[o.id] = true
		S.append_array(pair.call(o))
	for t in _many(JUP_TOPIC, c, 1 if talks == 0 else 2):
		used[t.id] = true
		S.append_array(pair.call(t))
	var cl := _first(JUP_CLOSE, c)
	used[cl.id] = true
	S.append(["J", cl.j])
	return S


func _na_colina() -> bool:
	var to = main.get("torre") if main else null
	return to != null and to.ativo and to.interior.sala == "colina"


func _player() -> Node2D:
	var j := _jup()
	return j.player if j else null


func _jup() -> Node:
	return main.get("jupiter") if main else null


func start() -> void:
	if open or _jup() == null:
		return
	historia = _na_colina() and not main.torre._vista.has("colina_conversa")
	script_lines = JUP_COLINA.duplicate() if historia else build_script()
	if historia and not main.train.is_feral():
		script_lines.insert(15, ["J", "O Lobo de Âmbar será o seu mestre. Quando a lua estiver no céu, treine com ele.", "aponta"])
	if not historia:
		talks += 1
	open = true
	li = 0
	_show()


# conversa de uma cena (Prova do Dragão): não depende de estar perto do Júpiter e avisa quando termina
var _depois: Callable
func fala_cena(linhas: Array, depois: Callable) -> void:
	script_lines = linhas.duplicate()
	historia = false
	_depois = depois
	open = true
	li = 0
	_show()


func next_line() -> void:
	if not open:
		return
	li += 1
	if li >= script_lines.size():
		if _depois.is_valid():
			var d := _depois
			_depois = Callable()
			close()
			d.call()
			return
		if historia:
			main.torre._vista["colina_conversa"] = true
			main.torre._grava()
		close()
		return
	_show()


func close() -> void:
	open = false
	_lendo = -1
	_depois = Callable()
	var j := _jup()
	evento = ""
	if j:
		j.speaking = false
		j.cena = ""
		j.olha = -1
	_box.visible = false


func _show() -> void:
	var who: String = script_lines[li][0]
	_name.text = "Júpiter" if who == "J" else who
	_name.visible = who != ""
	evento = script_lines[li][2] if script_lines[li].size() > 2 else ""
	_text.text = script_lines[li][1]
	var j := _jup()
	if j:
		j.speaking = who == "J"
		j.cena = evento if evento in ["triste", "ajoelha", "aponta"] else ""
		j.olha = 7 if evento == "gaia" else -1
	_troca.visible = who == "J" and not _depois.is_valid() and load("res://scripts/elemental.gd").aberta()
	_box.visible = true
	_btn.visible = false
	_lay_box()


func _lay_box() -> void:
	var vs := get_viewport_rect().size
	var fx := Vector2(vs.x / 2.0, minf(560.0, vs.x - 24.0))
	if hud and hud.visible and hud.has_method("faixa"):      # entre o analógico e os botões, como todas as falas
		fx = hud.faixa()
	var w := fx.y
	_box.custom_minimum_size = Vector2(w, 0)
	# a altura do texto com quebra: medida aqui para o quadro não esperar um ciclo de layout
	var f := _font()
	var th := f.get_multiline_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, w - 32.0 - 4.0, 15).y
	var lines := maxi(1, roundi(th / f.get_height(15)))
	_text.custom_minimum_size = Vector2(w - 36.0, lines * f.get_height(15) + (lines - 1) * _line_gap(15, 1.4))
	_box.reset_size()
	_box.size = Vector2(w, _box.get_combined_minimum_size().y)
	_box.position = Vector2(roundf(fx.x - w / 2.0), vs.y - 14.0 - _box.size.y)


func _panels_open() -> bool:
	if hud == null:
		return false
	var g = hud.get("game")
	if g and g.get("menus") and g.menus.panel_open():
		return true
	var top = hud.get("top")
	if top and top.map_open():
		return true
	var inv = hud.get("inv")
	return inv != null and inv.is_open()


# placas do caminho: perto de uma, o balão da HUD acende e o toque lê. [lugar do pé, título, linhas, seta de cada linha em graus (0 = direita, 90 = baixo)]; sem linhas = placa de notícias do angelim
const PLACAS := [
	[Cidade.PLACA, "Placa", "Reino Nobre  ·  oeste\nUz  ·  sul\nReino Inferior  ·  sudoeste", [180, 90, 135]],
	[Vector2(97872, 11434), "Placa", "Portão do Reino Nobre  ·  norte\nPortal  ·  leste\nBosque de Âmbar  ·  sul", [-90, 0, 90]],
	[Vector2(97302, 7745), "Missões e informações", "Nenhum aviso pregado por enquanto.", []],
	[Vector2(6074, 3198), "Notícias", "", []]]
var _lendo := -1
func placa_perto() -> int:
	var p := _player()
	if p == null or open or hud == null or not hud.visible or p.special or news_open() or _panels_open():
		return -1
	for i in PLACAS.size():
		var d: Vector2 = p.global_position - PLACAS[i][0]
		if absf(d.x) < (120.0 if PLACAS[i][2] == "" else 82.0) and d.y > -40.0 and d.y < 84.0:
			return i
	return -1


func placa_longe(i: int) -> float:
	return _player().global_position.distance_to(PLACAS[i][0] + Vector2(0, 14))


func _desenha_setas() -> void:
	if _lendo < 0 or PLACAS[_lendo][3].is_empty():
		return
	var n: int = PLACAS[_lendo][3].size()
	for i in n:
		_text.draw_set_transform(Vector2(13, _text.size.y * (i + 0.5) / n), deg_to_rad(PLACAS[_lendo][3][i]), Vector2.ONE)
		_text.draw_colored_polygon(PackedVector2Array([Vector2(-9, -2.6), Vector2(0, -2.6), Vector2(0, -7), Vector2(9.5, 0), Vector2(0, 7), Vector2(0, 2.6), Vector2(-9, 2.6)]), Color("#f2b145"))
	_text.draw_set_transform_matrix(Transform2D.IDENTITY)


func le_placa() -> void:
	var i := placa_perto()
	if i < 0:
		return
	if PLACAS[i][2] == "":
		open_news()
		return
	if i == 2 and main.missoes:                    # o quadro ao lado da guilda
		main.missoes.abre("quadro")
		return
	_lendo = i
	historia = false
	var txt: String = PLACAS[i][2]
	if not PLACAS[i][3].is_empty():               # espaço para as setas, desenhadas ao lado de cada linha
		txt = "         " + txt.replace("\n", "\n         ")
	script_lines = [[PLACAS[i][1], txt]]
	if not _text.draw.is_connected(_desenha_setas):
		_text.draw.connect(_desenha_setas)
	_text.queue_redraw()
	open = true
	li = 0
	_show()


var perto := false
func update() -> void:
	if open and _lendo >= 0 and (_player() == null or _player().global_position.distance_to(PLACAS[_lendo][0]) > 150.0):
		close()
	var j := _jup()
	if j == null or _player() == null:
		return
	var d: float = _player().global_position.distance_to(j.position)
	if open and _lendo < 0 and d > 170.0 and not _depois.is_valid():
		close()
	if open and _box.visible:
		_lay_box()
	var show: bool = j.near() and not (Dragao.current and Dragao.current.ativo()) and not (main.get("train") and main.train.busy()) and not open and not news_open() and not _panels_open() and hud != null and hud.visible
	perto = show                              # quem abre a conversa é o balão da HUD (hud.gd: com_quem)


# a HUD não deve tratar como analógico/botão um toque que caiu na caixa da conversa ou na placa aberta
func takes(p: Vector2) -> bool:
	if news_open():
		return true
	if _box.visible and _box.get_global_rect().has_point(p):
		return true
	return _btn.visible and _btn.get_global_rect().has_point(p)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if news_open():
		if k.keycode == KEY_ESCAPE:
			close_news()
			get_viewport().set_input_as_handled()
		return
	if _jup() == null:
		return
	if open:
		if k.keycode == KEY_E or k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
			next_line()
			get_viewport().set_input_as_handled()
		elif k.keycode == KEY_ESCAPE:
			close()
			get_viewport().set_input_as_handled()
		return
	if k.keycode == KEY_E and _jup().near():
		start()
		get_viewport().set_input_as_handled()


# ---------- placa de notícias ----------
func news_open() -> bool:
	return _news != null and _news.visible


func close_news() -> void:
	if _news:
		_news.visible = false


func _build_news() -> void:
	# z-index 60 da v508: por cima da HUD, do mapa e da mochila (a engrenagem some enquanto está aberta)
	var layer := CanvasLayer.new()
	layer.layer = 13
	add_child(layer)
	_news = Control.new()
	_news.name = "SignNews"
	_news.set_anchors_preset(Control.PRESET_FULL_RECT)
	_news.mouse_filter = Control.MOUSE_FILTER_STOP
	var th := Theme.new()
	th.default_font = _font()
	_news.theme = th
	layer.add_child(_news)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(4 / 255.0, 10 / 255.0, 7 / 255.0, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	# toque fora do cartão fecha
	dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			close_news())
	_news.add_child(dim)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", _sb(Color("#17251d"), Color("#c7973e"), 2, 12, 18, 16, Color(0, 0, 0, 0.67), 14, 6.0))
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_news.add_child(_card)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_card.add_child(_scroll)
	_news_body = VBoxContainer.new()
	_news_body.add_theme_constant_override("separation", 0)
	_news_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_news_body)
	var f := _font()
	var tagf := FontVariation.new()
	tagf.base_font = f
	tagf.spacing_glyph = 1   # letter-spacing .12em de 11 px
	var h2f := FontVariation.new()
	h2f.base_font = f
	h2f.variation_embolden = 0.6
	var add_label := func(text: String, px: int, col: Color, font: Font, lh: float, before: float, after: float):
		if before > 0.0:
			var g := Control.new()
			g.custom_minimum_size.y = before
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_news_body.add_child(g)
		var l := Label.new()
		l.text = text
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", px)
		l.add_theme_color_override("font_color", col)
		l.add_theme_font_override("font", font)
		l.add_theme_constant_override("line_spacing", _line_gap(px, lh))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_news_body.add_child(l)
		_news_measure.append([l, px, lh])
		if after > 0.0:
			var g2 := Control.new()
			g2.custom_minimum_size.y = after
			g2.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_news_body.add_child(g2)
	for n in SIGN_NEWS:
		add_label.call(n.tag, 11, Color("#c7973e"), tagf, 1.25, 6.0, 0.0)
		add_label.call(n.title, 18, Color("#f4d98a"), h2f, 1.3, 4.0, 10.0)
		for t in n.paras:
			add_label.call(t, 14, Color("#fffbe1"), f, 1.55, 0.0, 10.0)
	var row := CenterContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g3 := Control.new()
	g3.custom_minimum_size.y = 6
	g3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_news_body.add_child(g3)
	_news_body.add_child(row)
	var bt := Button.new()
	bt.text = "Fechar"
	bt.add_theme_font_override("font", h2f)
	_style_button(bt, _sb(Color("#c7973e"), Color("#c7973e"), 0, 999, 26, 10, Color(0, 0, 0, 0), 0, 0.0), Color("#241b0b"), 15)
	bt.pressed.connect(close_news)
	row.add_child(bt)


func _lay_news() -> void:
	var vs := get_viewport_rect().size
	var w := minf(560.0, vs.x - 24.0)
	var inner := w - 36.0 - 4.0
	var total := 0.0
	for e in _news_measure:
		var l: Label = e[0]
		var px: int = e[1]
		var gap := _line_gap(px, e[2])
		var fv: Font = l.get_theme_font("font")
		var th := fv.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, inner, px).y
		var lines := maxi(1, roundi(th / fv.get_height(px)))
		var h := lines * fv.get_height(px) + (lines - 1) * gap
		l.custom_minimum_size = Vector2(inner, h)
		total += h
	for ch in _news_body.get_children():
		if not (ch is Label):
			total += ch.get_combined_minimum_size().y
	var maxh := vs.y * 0.84
	var h := minf(maxh, total + 32.0 + 4.0)
	_scroll.custom_minimum_size = Vector2(inner, h - 36.0)
	_card.size = Vector2(w, h)
	_card.position = ((vs - _card.size) / 2.0).round()


func open_news() -> void:
	if _news == null:
		_build_news()
	if open:
		close()
	_news.visible = true
	_lay_news()
	_scroll.scroll_vertical = 0


# toque curto (até 10 px) na placa do gigante, com o Jin a até 320 px
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch):
		return
	var e := event as InputEventScreenTouch
	if e.pressed:
		if _tap_index < 0:
			_tap_index = e.index
			_tap_pos = e.position
		return
	if e.index != _tap_index:
		return
	_tap_index = -1
	if e.position.distance_to(_tap_pos) > 10.0 or news_open() or _panels_open() or hud == null or not hud.visible:
		return
	if try_sign_tap(e.position):
		get_viewport().set_input_as_handled()


func try_sign_tap(p: Vector2) -> bool:
	var giant = main.get("giant") if main else null
	var player: Node2D = _player()
	if giant == null or player == null or giant.S.is_empty():
		return false
	var vr: Rect2 = main._view_rect()
	var vs := get_viewport_rect().size
	var w: Vector2 = vr.position + p / vs * vr.size
	var S: Dictionary = giant.S
	if w.x < S.x - S.w / 2.0 or w.x > S.x + S.w / 2.0 or w.y < S.y - S.h or w.y > S.y:
		return false
	if player.global_position.distance_to(Vector2(S.x, S.y)) > 320.0:
		return false
	open_news()
	return true
