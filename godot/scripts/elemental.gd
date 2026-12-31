extends RefCounted
# A Árvore Elemental (regras do Samuel, 30/12): abre quando as 50 passivas estão aprendidas; o Jin escolhe no máximo dois elementos;
# cada elemento tem 10 habilidades e uma Ancestral, todas com 10 níveis. O elemento muda o cachecol (ver ESTILO).
# Aprovados em 30/12: papéis, fraquezas, pontos (1 ponto de passiva por nível) e a troca com o Júpiter (1 passiva = 3 atributos).
# A tela é elemental_ui.gd; o que cada poder faz no jogo está em poderes.gd. Os "sempre ligados" já funcionam; os outros aparecem como "em breve".

static var atual = null
const FILE := "user://elemental.json"
const NIVEIS := 10
const MAXIMO := 2
const TROCA := 3                          # 1 ponto de passiva = 3 de atributo
const BARRA := 4                          # poderes de luta que cabem na tela
const PRONTOS := ["fogo1", "fogo2", "fogo3", "fogo4", "fogo6", "fogo8", "fogo10", "raio1", "raio2", "raio3", "raio4", "raio7", "terra1", "terra2", "terra3", "terra4", "terra5", "terra6", "terra8", "agua1", "agua2", "agua3", "agua4", "agua5", "agua6", "agua8", "vento1", "vento2", "vento3", "vento5", "vento7", "vento8", "agua10", "raio10", "terra10", "vento10"]                       # poderes de luta já programados (os "p" estão todos prontos)
const ORDEM := ["fogo", "agua", "raio", "terra", "vento"]
# água, raio e vento mudam o estilo do cachecol; o fogo fica mais intenso; terra e âmbar só trocam a cor (Samuel, 30/12)
const ESTILO := {"fogo": 0, "agua": 1, "raio": 2, "vento": 3, "terra": 0}
# o papel de cada elemento, e o que cada poder faz (as passivas são sempre reforço): o resto é ataque
const FOCO := {"fogo": "Ataque", "agua": "Enfraquece", "raio": "Ataque", "terra": "Defesa", "vento": "Reforço"}
const REFORCO := ["agua3", "terra2", "vento2", "vento7"]
const ENFRAQUECE := ["agua2", "agua4", "agua5", "agua6", "agua8", "agua10", "terra3", "terra4", "terra5", "vento3"]
# nome, cor, cordão de laco.gdshader, tons do cachecol (sombra, corpo, luz), força da luz
const ELEMENTOS := {
	"fogo": ["Fogo", Color("#ff7a35"), 0, [Color(0.95, 0.10, 0.0), Color(1.0, 0.40, 0.03), Color(1.0, 0.90, 0.46)], 1.55],
	"agua": ["Água e Gelo", Color("#58c8ff"), 2, [Color(0.02, 0.20, 0.72), Color(0.08, 0.62, 0.98), Color(0.80, 1.0, 1.0)], 1.18],
	"raio": ["Raio", Color("#ffe45c"), 3, [Color(0.22, 0.24, 0.98), Color(0.42, 0.72, 1.0), Color(1.0, 0.97, 0.55)], 1.28],
	"terra": ["Terra e Âmbar", Color("#e0a94a"), 1, [Color(0.36, 0.20, 0.05), Color(0.88, 0.56, 0.10), Color(0.80, 1.0, 0.42)], 1.10],
	"vento": ["Vento", Color("#9ff0dc"), 2, [Color(0.08, 0.46, 0.44), Color(0.46, 0.92, 0.84), Color(1.0, 1.0, 1.0)], 1.12]}
# nome, tipo (a = usa na luta, p = sempre ligada, x = Ancestral), texto, [valor no nível 1, quanto muda por nível]...
const LISTA := {
	"fogo": [
		["Brasa Viva", "p", "Os golpes deixam o inimigo queimando por 3 s, com {0}% da força por segundo.", [6, 2]],
		["Lança de Chamas", "a", "Uma lança que atravessa todos no caminho. Força {0}%.", [160, 25]],
		["Muralha de Fogo", "a", "Uma parede de chamas queima quem passa, por {0} s.", [4, 0.4]],
		["Chuva de Meteoros", "a", "{0} meteoros caem sobre os inimigos. Força {1}% cada.", [4, 0.5], [90, 12]],
		["Serpente de Fogo", "a", "Uma serpente persegue os inimigos por {0} s.", [5, 0.5]],
		["Manto em Chamas", "p", "Quem encosta no Jin se queima, e ele recebe {0}% menos dano.", [2, 1]],
		["Vulcão", "a", "Um vulcão brota do chão e cospe lava por {0} s.", [4, 0.4]],
		["Pena de Fênix", "p", "A vida volta {0}% mais rápido.", [15, 9]],
		["Roda de Fogo", "a", "Uma roda de fogo gira em volta do Jin por {0} s.", [5, 0.5]],
		["Coração do Sol", "p", "Todo poder de fogo fica {0}% mais forte.", [5, 3]],
		["Fênix Ancestral", "x", "A fênix varre a tela. Força {1}%. Depois dá asas de fogo ao Jin por {0} s: 25% mais rápido e mais forte.", [8, 1], [400, 60]]],
	"agua": [
		["Gota da Vida", "p", "+{0}% de vida máxima.", [3, 2]],
		["Lâmina d'Água", "a", "Um corte de água que vai e volta. Força {0}%.", [140, 22]],
		["Onda Gigante", "a", "Uma onda empurra todos à frente. Força {0}%.", [130, 20]],
		["Névoa do Lago", "a", "A névoa esconde o Jin por {0} s: os inimigos o perdem de vista.", [3, 0.4]],
		["Espinhos de Gelo", "a", "O gelo sobe em volta do Jin e deixa todos lentos. Força {0}%.", [150, 22]],
		["Prisão de Gelo", "a", "Congela o inimigo mais forte por {0} s.", [2, 0.3]],
		["Redemoinho", "a", "Puxa os inimigos para o meio por {0} s.", [3, 0.3]],
		["Escudo de Gelo", "p", "A cada {0} s, um golpe quebra no gelo e não fere.", [30, -1.5]],
		["Nevasca", "a", "Neve e vento deixam todos {0}% mais lentos por 6 s.", [25, 3]],
		["Pérola do Mar", "p", "Todo poder de água e gelo fica {0}% mais forte.", [5, 3]],
		["Leviatã Ancestral", "x", "O leviatã surge numa onda e congela os inimigos por {0} s. Força {1}%.", [2, 0.3], [400, 60]]],
	"raio": [
		["Faísca", "p", "{0}% de chance de o golpe soltar um raio que pula para outro inimigo.", [10, 3]],
		["Corrente de Raios", "a", "O raio pula entre {0} inimigos. Força {1}%.", [3, 0.4], [120, 18]],
		["Lança do Trovão", "a", "Um raio reto, na mesma hora. Força {0}%.", [180, 28]],
		["Passo Relâmpago", "a", "Some e surge à frente, ferindo no caminho. Volta em {0} s.", [9, -0.5]],
		["Nuvem de Tempestade", "a", "Uma nuvem segue o Jin e solta raios por {0} s.", [6, 0.6]],
		["Punho Trovejante", "p", "O terceiro golpe seguido dá choque e atordoa por {0} s.", [0.4, 0.1]],
		["Armadura Elétrica", "p", "Quem bate no Jin leva choque de {0}% do dano.", [15, 6]],
		["Esfera de Plasma", "a", "Uma esfera lenta dá choque em tudo por onde passa, por {0} s.", [4, 0.4]],
		["Olho da Tempestade", "p", "+{0}% de chance de crítico.", [2, 1]],
		["Tambor do Trovão", "p", "Todo poder de raio fica {0}% mais forte.", [5, 3]],
		["Tigre Ancestral", "x", "O tigre salta de inimigo em inimigo {0} vezes, com trovões. Força {1}%.", [5, 0.6], [180, 25]]],
	"terra": [
		["Semente da Vida", "p", "Na luta, a cada {0} s nasce um broto que devolve {1}% da vida.", [20, -1], [3, 0.5]],
		["Estacas de Pedra", "a", "Estacas correm pelo chão em linha. Força {0}%.", [150, 23]],
		["Muralha de Pedra", "a", "Pedras sobem e seguram os inimigos por {0} s.", [4, 0.5]],
		["Tremor", "a", "O chão racha e derruba quem está em volta por {0} s.", [1, 0.15]],
		["Raízes que Prendem", "a", "Raízes prendem até {0} inimigos por 4 s.", [2, 0.4]],
		["Areia Movediça", "a", "A areia puxa e deixa todos lentos por {0} s.", [4, 0.4]],
		["Punho da Montanha", "a", "Um punho de pedra cai do alto. Força {0}%.", [220, 32]],
		["Casco de Âmbar", "p", "+{0}% de defesa.", [5, 3]],
		["Avalanche", "a", "Pedras rolam e atropelam os inimigos. Força {0}%.", [140, 21]],
		["Coração de Âmbar", "p", "Todo poder de terra fica {0}% mais forte.", [5, 3]],
		["Tartaruga Ancestral", "x", "Ninguém fere o Jin por {0} s, e o chão explode em âmbar. Força {1}%.", [3, 0.4], [350, 55]]],
	"vento": [
		["Brisa Leve", "p", "O Jin anda {0}% mais rápido.", [2, 1]],
		["Lâminas de Vento", "a", "Três lâminas cruzadas. Força {0}% cada.", [60, 9]],
		["Asas de Vento", "a", "O Jin flutua por {0} s: mais rápido e longe dos golpes do chão.", [4, 0.4]],
		["Tornado", "a", "Um tornado persegue e levanta os inimigos por {0} s.", [4, 0.4]],
		["Salto das Nuvens", "p", "Pula {0}% mais alto.", [5, 3]],
		["Flecha de Ar", "a", "Uma flecha que empurra longe. Força {0}%.", [150, 23]],
		["Sino dos Ventos", "p", "As habilidades voltam {0}% mais rápido.", [2, 1.2]],
		["Bolha de Ar", "a", "Uma bolha afasta os inimigos por {0} s.", [3, 0.35]],
		["Mergulho do Falcão", "a", "O Jin sobe e desce em cima do inimigo. Força {0}%.", [190, 28]],
		["Olho do Furacão", "p", "Todo poder de vento fica {0}% mais forte.", [5, 3]],
		["Águia Ancestral", "x", "A águia leva o Jin ao céu e desce numa rajada. Força {0}%.", [420, 65]]]}

var escolhidos: Array = []               # até dois; o primeiro manda na cor perto do pescoço
var n := {}                              # "fogo3": nível
var barra: Array = []                     # os poderes de luta escolhidos para a tela
var troca := 0                            # pontos de passiva que viraram atributo (negativo: atributo que virou passiva)


func _init() -> void:
	atual = self
	var j = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if j is Dictionary:
		for e in j.get("el", []):
			if e in ORDEM and not e in escolhidos and escolhidos.size() < MAXIMO:
				escolhidos.append(e)
		for k in j.get("n", {}):
			n[str(k)] = clampi(int(j.n[k]), 0, NIVEIS)
		troca = int(j.get("troca", 0))
		for k in j.get("barra", []):
			barra.append(str(k))


func grava() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"el": escolhidos, "n": n, "troca": troca, "barra": barra}))


# as 50 passivas aprendidas abrem a árvore
static func aberta() -> bool:
	return Passivas.current != null and Passivas.current.tidas.size() >= Passivas.LISTA.size()


static func faltam() -> int:
	return Passivas.LISTA.size() - (Passivas.current.tidas.size() if Passivas.current else 0)


# "" = deu certo; senão, por que não
func escolhe(e: String) -> String:
	if not aberta():
		return "Complete a Árvore de Passivas."
	if e in escolhidos:
		escolhidos.erase(e)
		for k in n.keys():                                  # os pontos dele voltam
			if elem(k) == e:
				n.erase(k)
	elif escolhidos.size() >= MAXIMO:
		return "Só dois elementos. Deixe um deles antes."
	else:
		escolhidos.append(e)
	grava()
	_refaz_vida()
	return ""


static func pronto(id: String) -> bool:
	return dados(id)[1] == "p" or id in PRONTOS


# ---------- pontos: os mesmos das passivas ----------
func nivel(id: String) -> int:                    # só vale com a árvore aberta e o elemento escolhido
	return int(n.get(id, 0)) if elem(id) in escolhidos and aberta() else 0


func gasto() -> int:
	var s := 0
	for k in n:
		s += int(n[k])
	return s


func falta(id: String) -> String:
	if not elem(id) in escolhidos:
		return "Escolha este elemento primeiro."
	if not pronto(id):
		return "Este poder chega em breve."
	if nivel(id) >= NIVEIS:
		return "Nível máximo."
	for i in range(num(id) - 1 if nivel(id) == 0 else -1, -1, -1):               # o anterior que já dá para usar
		var a := elem(id) + str(i)
		if pronto(a):
			if nivel(a) == 0:
				return "Aprenda antes: %s." % dados(a)[0]
			break
	if Passivas.current.pontos() < 1:
		return "Faltam pontos. O Jin ganha 1 a cada nível."
	return ""


func aprende(id: String) -> bool:
	if falta(id) != "":
		return false
	n[id] = int(n.get(id, 0)) + 1
	if dados(id)[1] == "a" and n[id] == 1 and not id in barra and barra_viva().size() < BARRA:      # o recém-aprendido já vai para a tela
		barra = barra_viva() + [id]
	grava()
	_refaz_vida()
	return true


func barra_viva() -> Array:
	return barra.filter(func(k): return nivel(k) > 0)


func troca_barra(id: String) -> bool:             # põe ou tira da tela; false = não há lugar
	barra = barra_viva()
	if id in barra:
		barra.erase(id)
	elif barra.size() >= BARRA:
		return false
	else:
		barra.append(id)
	grava()
	return true


func refaz() -> void:                             # o Júpiter devolve os pontos dos poderes
	n.clear()
	grava()
	_refaz_vida()


func _refaz_vida() -> void:
	if Passivas.current and Passivas.current.levels:
		Passivas.current.levels._recalc()


# Júpiter: passiva vira atributo, ou o contrário
func troca_pontos(para_atributo: bool) -> bool:
	var L: Levels = Passivas.current.levels
	if para_atributo:
		if Passivas.current.pontos() < 1:
			return false
		troca += 1
		L.atr.pts = int(L.atr.pts) + TROCA
	else:
		if int(L.atr.pts) < TROCA:
			return false
		troca -= 1
		L.atr.pts = int(L.atr.pts) - TROCA
	L.save_atr()
	grava()
	return true


static func valor(id: String, nivel: int, i := 0) -> float:
	var d: Array = dados(id)[3 + i]
	return float(d[0]) + float(d[1]) * (maxi(1, nivel) - 1)


static func dados(id: String) -> Array:           # "fogo3" (0 a 10; 10 = Ancestral)
	return LISTA[elem(id)][num(id)]


static func tipo(id: String) -> String:
	var a := "Reforço" if dados(id)[1] == "p" or id in REFORCO else ("Enfraquece" if id in ENFRAQUECE else "Ataque")
	return a + (" · Ancestral" if num(id) == 10 else (" · sempre ligada" if dados(id)[1] == "p" else ""))


static func elem(id: String) -> String:
	return id.rstrip("0123456789")


static func num(id: String) -> int:
	return int(id.substr(elem(id).length()))


static func texto(id: String, nivel: int) -> String:
	var d := dados(id)
	var s: String = d[2]
	for i in range(3, d.size()):
		var v: float = float(d[i][0]) + float(d[i][1]) * (maxi(1, nivel) - 1)
		var inteiro := "{%d} meteoros" % (i - 3) in s or "{%d} inimigos" % (i - 3) in s or "{%d} vezes" % (i - 3) in s or absf(v - roundf(v)) < 0.04
		s = s.replace("{%d}" % (i - 3), str(int(floor(v + 0.001))) if inteiro and "inimigos" in s else (str(roundi(v)) if inteiro else ("%.1f" % v).replace(".", ",")))
	return s.replace(" s.", "\u00a0s.")


# o cachecol: [tons do pescoço, tons da ponta, força], ou [] sem elemento
func cachecol() -> Array:
	if not aberta() or escolhidos.is_empty():
		return []
	var a: Array = ELEMENTOS[escolhidos[0]]
	var b: Array = ELEMENTOS[escolhidos[-1]]
	return [a[3], b[3], a[4], b[4], ESTILO[escolhidos[0]], ESTILO[escolhidos[-1]]]
