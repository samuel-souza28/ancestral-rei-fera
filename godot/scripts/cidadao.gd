# Cidadão do Reino Nobre, parado e vivo: respira, pisca, olha em volta e se vira para o Jin quando ele chega perto.
# Arte: tools/reino_povo_parado.py (assets/reino/povo_*.webp, data/reino_povo.json). Lugares: tools/reino_povo_lugares.py. Quem cria e solta é a Cidade.
class_name Cidadao
extends Node2D

# vista na folha: 0 S, 1 SE, 2 L, 3 NE, 4 N; de 5 a 7 são o espelho de 3, 2 e 1
const FALAS := {
	"bia": ["Bia: Oi! Você tem espada de verdade?", "Bia: O Nico disse que corre mais que eu. Mentira dele!"],
	"nico": ["Nico: Shhh! Estou escondido da Bia.", "Nico: Esse curativo? Foi lutando com um dragão! Tá bom... foi o gato."],
	"teo": ["Téo: Seu cabelo é espetado!", "Téo: Quando eu crescer, vou ser cavaleiro!"],
	"mila": ["Mila: Você tem cheiro de floresta. Eu gosto!", "Mila: Minha avó dizia que a gente uiva para não esquecer quem é."],
	"caio": ["Caio: Extra! Extra! Um viajante chegou ao Reino Nobre!", "Caio: Notícia boa eu conto de graça. A ruim, ninguém quer comprar."],
	"livia": ["Lívia: Bom dia, senhor viajante. É assim que se cumprimenta, não é?", "Lívia: Eu queria brincar na praça, mas não posso sujar o vestido."],
	"rosa": ["Rosa: Flor não escolhe quem cheira. Fique à vontade!", "Rosa: As de âmbar só nascem no Bosque. Você já viu alguma?"],
	"damiao": ["Damião: Seja bem-vindo! O portão do reino é logo ali em frente.", "Damião: Terra boa, chuva na hora certa... o resto é acordar cedo."],
	"celeste": ["Celeste: Cuidado com a poça! Acabei de encher o balde.", "Celeste: Pela roupa a gente conhece a casa. E eu conheço todas!"],
	"tomas": ["Tomás: Do portão ao castelo em cinco minutos. É o meu recorde!", "Tomás: Se for mandar uma carta, eu levo. Só não leio. Quase nunca!"],
	"marta": ["Dona Marta: Que menino magrinho... Você tem comido direito?", "Dona Marta: Já vi muitos reis passarem. O pão da esquina continua o mesmo."],
	"bento": ["Seu Bento: O rio ensina uma coisa só, meu filho: paciência.", "Seu Bento: Pesquei um peixe deste tamanho! Ninguém acreditou."],
	"kael": ["Kael: Toda jornada merece uma canção. A sua ainda não tem nome.", "Kael: Um feral em pleno reino... Isso dá pelo menos três versos."],
	"nina": ["Nina: Leite fresquinho! Eu mesma trouxe, antes do sol nascer.", "Nina: As orelhas? São ótimas para ouvir fofoca."],
	"valdemar": ["Barão Valdemar: Não me lembro de ter autorizado visitas.", "Barão Valdemar: Bota suja na minha rua... Os tempos mudaram mesmo."],
	"otaviano": ["Duque Otaviano: Ah, um admirador! Pode olhar, a pluma é legítima.", "Duque Otaviano: Jantei há pouco. Já estou pensando no próximo jantar."],
	"helena": ["Duquesa Helena: Postura, meu jovem. O mundo repara primeiro nos ombros.", "Duquesa Helena: As joias daqui são belas. Mas nenhuma compra um bom nome."],
	"aurora": ["Lady Aurora: Daqui o castelo parece um sonho, não parece?", "Lady Aurora: Dizem que além da muralha há um lobo feito de âmbar. É verdade?"],
	"cassio": ["Lorde Cássio: Belo porte. Se quiser treinar um dia, estou sempre por aqui.", "Lorde Cássio: Uma espada não faz um nobre. Mas ajuda na conversa."],
	"silvano": ["Conselheiro Silvano: Quem escuta muito fala pouco. Por isso ainda tenho o meu cargo.", "Conselheiro Silvano: O castelo está fechado aos visitantes. Tenha paciência."]}
const TROPA := {
	"augusto": ["General Augusto: Erga o queixo, rapaz. Um reino se guarda primeiro com postura.", "General Augusto: Trinta anos de armadura. A guerra passou, o peso ficou.", "General Augusto: Coragem é ter medo e não contar para os soldados."],
	"heitor": ["Coronel Heitor: O quartel não dorme. Eu também não, infelizmente.", "Coronel Heitor: Disciplina, viajante! Já viu o estado destas botas? Brilham!"],
	"ivana": ["Major Ivana: Conheço cada telhado desta rua. E cada gato em cima deles.", "Major Ivana: Você anda como quem já lutou. Mantenha a espada na bainha e nos daremos bem."],
	"ramiro": ["Capitão Ramiro: Tudo em ordem. E eu pretendo que continue assim.", "Capitão Ramiro: Se vir algo estranho além da muralha, conte primeiro a mim."],
	"lucio": ["Tenente Lúcio: O banco é seguro. O banqueiro é que não fecha a boca.", "Tenente Lúcio: Penacho novo! Reparou? Ninguém repara..."],
	"bras": ["Sargento Brás: MAIS ALTO, SOLDADO! Ah... é um civil. Bom dia.", "Sargento Brás: Eu não grito. Eu falo com entusiasmo!"],
	"tadeu": ["Cabo Tadeu: Sabe quantas pedras tem esta rua? Eu sei.", "Cabo Tadeu: Se eu coçar o nariz, o elmo cai. É uma vida difícil."],
	"guto": ["Soldado Guto: Bem-vindo ao Reino Nobre! Mantenha a paz e aproveite a padaria.", "Soldado Guto: O Dante acha que o lado dele do portão é melhor. Não é."],
	"dante": ["Soldado Dante: Alto lá! ... Pode passar. Eu só gosto de falar isso.", "Soldado Dante: Este lado do portão pega sol de manhã. O Guto morre de inveja."],
	"cavalo": ["Sir Lourenço: Alto! Digo... bom dia. O cavalo é que manda, eu só acompanho.", "Sir Lourenço: O nome dele é Trovão. Ele tem medo de galinha, mas não espalhe."],
	"vito": ["Recruta Vito: Primeira semana! Já perdi o escudo duas vezes.", "Recruta Vito: Se eu correr com isto tudo, faço barulho de panela!"]}
const TROPA_NOITE := {
	"augusto": ["General Augusto: A noite é quando os fortes ficam de pé."], "heitor": ["Coronel Heitor: Turno da noite. Café. Muito café."],
	"ivana": ["Major Ivana: Silêncio... Ouviu? Era só um gato. De novo."], "ramiro": ["Capitão Ramiro: De noite, o portão só abre para quem eu conheço. Você, agora, eu conheço."],
	"lucio": ["Tenente Lúcio: Dizem que o banqueiro conta moedas dormindo. Eu confirmo. Dá para ouvir."], "bras": ["Sargento Brás: (sussurrando) Mais alto, soldado... mas baixinho, que tem gente dormindo."],
	"cavalo": ["Sir Lourenço: De noite as ferraduras fazem mais barulho. Peço desculpas por ele."],
	"tadeu": ["Cabo Tadeu: Contei as estrelas. Perdi a conta. Vou recomeçar."], "guto": ["Soldado Guto: Frio, não é? Por dentro desta lata é pior."],
	"dante": ["Soldado Dante: Se o Guto dormir em pé, eu vou contar para todo mundo."], "vito": ["Recruta Vito: Não estou com medo do escuro. O elmo é que treme sozinho."]}
# a história do livro (1.3.1): a Heroína Lila, a Espada Reluzente, presa por avisar do dragão e fugida com o Bartolomeu, e o rei Saul, estranho há catorze anos
const HISTORIA := {
	"bia": ["Bia: Quando eu crescer, quero ser igual à Lila! Mas a mamãe disse para não falar o nome dela alto."],
	"nico": ["Nico: O Bartolomeu fugiu com a heroína! Eu também ia, mas tinha janta."],
	"teo": ["Téo: A Lila jogou gelo no dragão vermelho! Eu vi! Bom... o Caio viu."],
	"mila": ["Mila: Minha avó diz que o rei de antes ria. Este não ri faz muito tempo."],
	"caio": ["Caio: Extra! A Espada Reluzente fugiu da masmorra do castelo! ...Opa, essa notícia eu não posso gritar."],
	"livia": ["Lívia: Papai diz que a cavaleira Lila é traidora. Mas ela salvou o Bartolomeu de um ladrão, não salvou?"],
	"rosa": ["Rosa: O Bartolomeu vinha buscar flores para a Lila toda semana. Agora a banca fica vazia de manhã."],
	"damiao": ["Damião: Antes a guarda cuidava de todo mundo. Faz catorze anos que o rei mandou proteger só os nobres."],
	"celeste": ["Celeste: Lavo roupa do castelo faz anos. De uns tempos para cá, a roupa do rei volta gelada, mesmo no verão."],
	"tomas": ["Tomás: O Bartolomeu era meu amigo. Ele dormia no bar do Magno. Sumiu na mesma noite em que a Lila fugiu."],
	"marta": ["Dona Marta: A Lila tomava suco de frutas vermelhas e dava bom-dia a todo mundo. Prender aquela menina foi uma vergonha."],
	"bento": ["Seu Bento: Há uns catorze anos o rei mudou. Antes ele vinha ver o rio. Hoje nem abre a janela."],
	"kael": ["Kael: Fiz uma canção da Espada Reluzente: ela avisou do dragão e ganhou correntes. O rei proibiu. Eu canto baixinho."],
	"nina": ["Nina: Dizem que os olhos do rei ficam roxos quando ele se zanga. Eu é que não chego perto para ver."],
	"valdemar": ["Barão Valdemar: Aquela tal de Lila espalhou mentiras sobre dragões. O rei fez bem. A paz custa caro, meu jovem."],
	"otaviano": ["Duque Otaviano: O rei não vai mais aos banquetes. Fica no salão escuro, falando sozinho. Coisa de rei, imagino."],
	"helena": ["Duquesa Helena: Há catorze anos o rei fez um acordo que ninguém leu. Desde então, nenhum nobre perdeu nada. Nem o sono."],
	"aurora": ["Lady Aurora: A Lila disse que o dragão mandou fugir para o norte. Às vezes eu olho para o norte e tenho medo."],
	"cassio": ["Lorde Cássio: Lutei ao lado da Lila. Nunca vi espada mais honesta. Se ela diz que o dragão falou, o dragão falou."],
	"silvano": ["Conselheiro Silvano: O rei tem um conselheiro novo, que ninguém vê de dia. Eu, que sou conselheiro, também não vejo."]}
# os lojistas que andam, na rua depois de fechar (1.3.1)
const PASSEIO := {
	"iris": ["Íris: Achou que eu era mais alta? Na Guilda eu fico em cima de um banco. Ninguém respeita um carimbo baixinho!", "Íris: Expediente encerrado! Agora só carimbo o chão com os pés.", "Íris: Passo o dia sentada atrás do balcão. De noite, as pernas pedem uma volta."],
	"zaira": ["Zaira: Ar fresco! Lá dentro tudo cheira a enxofre.", "Zaira: Procuro musgo-lunar. Ele só aparece depois que o sol vai embora."],
	"brena": ["Brena: Sem avental e sem martelo. Hoje à noite eu sou só a Brena.", "Brena: Uma volta pela praça e o braço para de latejar."]}
# boatos das cavernas do Bosque de Âmbar (1.2.9): mais das patentes altas, que sabem mais e falam com mais peso
const CAVERNAS := {
	"augusto": ["General Augusto: Há cavernas debaixo do Bosque de Âmbar que nem o meu mapa mostra. E eu tenho todos os mapas.",
		"General Augusto: Dizem que no fundo das cavernas existe um reino de anões, que nunca foi encontrado. Mandei três patrulhas. Voltaram duas.",
		"General Augusto: Se um dia achar a entrada das cavernas, fale comigo antes de descer. É uma ordem, não um conselho."],
	"heitor": ["Coronel Heitor: Nas noites quietas, dá para ouvir martelo batendo debaixo da terra. Sempre do lado do Bosque.",
		"Coronel Heitor: Um reino de anões no fundo das cavernas? Lenda de quartel. ...Mas eu também ouvi as marteladas."],
	"ivana": ["Major Ivana: Os gatos fogem de uma fenda no Bosque. Gato sabe das coisas. Ali embaixo tem caverna.",
		"Major Ivana: Os velhos contam que os anões cavaram tão fundo que esqueceram o caminho de volta."],
	"ramiro": ["Capitão Ramiro: Um mercador jurou que comprou um machado de anão no Bosque. O fio não cega nunca.",
		"Capitão Ramiro: Se achar uma caverna no Bosque, não entre sozinho. Quem desceu sozinho não voltou para contar."],
	"lucio": ["Tenente Lúcio: O banqueiro diz que o ouro mais puro vem das cavernas dos anões. Nunca vi anão. Nem ouro puro."],
	"bras": ["Sargento Brás: CAVERNAS! ...Desculpe. Só de pensar nelas eu grito."],
	"cavalo": ["Sir Lourenço: O Trovão não passa perto das pedras do Bosque. Diz que lá embaixo tem gente cavando."],
	"vito": ["Recruta Vito: O Sargento disse que existe um reino de anões debaixo do Bosque. Será que eles são da minha altura?"]}
static var _dados := {}
static var _sh: Shader

var quem := ""
var m: Dictionary
var base := 0                                    # para onde ele fica virado
var vista := 0
var _alvo := 0
var _corpo: Sprite2D
var _som: Sprite2D
var _mat: ShaderMaterial
var _t := 0.0
var _gira := 0.0
var _pisca := 2.0
var _olha := 6.0
var _perto := 0.0                                # ainda presta atenção no Jin até zerar
var _papo := 0.0


static func dados() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_povo.json"))
	return _dados


static func falas(q: String, h: float) -> Array:
	var noite := h >= 18.0 or h < 6.0
	if TROPA.has(q):
		return (TROPA_NOITE[q] + TROPA[q] if noite else TROPA[q]) + CAVERNAS.get(q, [])
	if PASSEIO.has(q):
		return PASSEIO[q] + HISTORIA.get(q, [])
	return (Rotina.NOITE[q] if noite and Rotina.NOITE.has(q) else FALAS[q]) + HISTORIA.get(q, [])


func monta(q: String, para: int, tx: Texture2D, floco: Texture2D) -> void:
	quem = q
	m = dados()[q]
	base = para
	vista = para
	_alvo = para
	_t = randf() * 20.0
	_pisca = 0.6 + randf() * 3.0
	_olha = 4.0 + randf() * 8.0
	_som = Sprite2D.new()                         # sombra macia nos pés
	_som.texture = floco
	_som.scale = Vector2(float(m.alt) * 0.72, float(m.alt) * 0.23) / floco.get_size()
	_som.modulate = Color(0.04, 0.05, 0.05, 0.85)
	_som.position = Vector2(1, -1)
	add_child(_som)
	if _sh == null:
		_sh = load("res://scripts/povo.gdshader")
	_mat = ShaderMaterial.new()
	_mat.shader = _sh
	_mat.set_shader_parameter("folha", tx)
	_mat.set_shader_parameter("tam", Vector2(m.w, m.h))
	_mat.set_shader_parameter("pano", float(m.pano))
	var h := float(m.h)
	var topo := float(m.topo) / h
	var pes := float(m.py[0]) / h
	_mat.set_shader_parameter("corpo", Vector4(topo, lerpf(topo, pes, 0.40 if int(m.c) else 0.30), (float(m.barra) - float(m.y0)) * float(m.f) / h, pes))
	var alto := tx.get_size().y
	_mat.set_shader_parameter("faixa", Vector4(float(m.b0) / h, float(m.bh) / h, (h + 1.0) / alto, float(m.bh) / alto))
	_corpo = Sprite2D.new()
	_corpo.texture = tx                           # o tamanho vem da região; quem desenha é o material
	_corpo.region_enabled = true
	_corpo.region_rect = Rect2(0, 0, m.w, m.h)
	_corpo.centered = false
	_corpo.material = _mat
	_corpo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_corpo)
	_poe(tx.get_size())


func _poe(tam: Vector2) -> void:
	var v := vista if vista <= 4 else 8 - vista
	var w := float(m.w)
	var esp := vista > 4
	_mat.set_shader_parameter("quadro", Vector4(v * w / tam.x, 0.0, w / tam.x, float(m.h) / tam.y))
	_corpo.scale = Vector2(-0.5 if esp else 0.5, 0.5)
	_corpo.position = Vector2((float(m.pe[v]) if esp else -float(m.pe[v])) * 0.5, -float(m.py[v]) * 0.5)


func conversa(jin: Vector2) -> void:
	_papo = 4.0
	_perto = 4.0
	_vira(jin)


func _vira(jin: Vector2) -> void:
	var d := jin - global_position
	d.y *= 1.35                                    # chão visto de cima, inclinado
	_alvo = posmod(int(round((PI / 2.0 - d.angle()) / (PI / 4.0))), 8)


func anda(dt: float, jin: Vector2) -> void:
	_t += dt
	_papo = maxf(0.0, _papo - dt)
	var d := (jin - global_position).length()
	if d < 175.0:
		_perto = 2.6
		if _papo > 0.0 or absf(angle_difference(_ang(_alvo), _ang_de(jin))) > 0.52:      # só gira quando o Jin saiu mesmo do lado
			_vira(jin)
	elif _perto > 0.0:
		_perto -= dt
		if _perto <= 0.0:
			_alvo = base
			_olha = 3.0 + randf() * 5.0
	else:                                          # olha em volta de vez em quando
		_olha -= dt
		if _olha <= 0.0:
			_alvo = base if _alvo != base else posmod(base + (1 if randf() < 0.5 else -1), 8)
			_olha = 2.2 + randf() * 2.0 if _alvo != base else 5.0 + randf() * 9.0
	if vista != _alvo:                             # vira de 45 em 45 graus, pelo lado mais curto
		_gira += dt
		if _gira > 0.075:
			_gira = 0.0
			vista = posmod(vista + (1 if posmod(_alvo - vista, 8) <= 4 else -1), 8)
			_poe(_corpo.texture.get_size())
	_pisca -= dt
	if _pisca < -0.13:
		_pisca = 0.22 if randf() < 0.18 else 1.8 + randf() * 3.4
	var ri := 2.0 if int(m.c) else 1.55
	_mat.set_shader_parameter("fecha", 1.0 if _pisca < 0.0 and (vista <= 2 or vista >= 6) else 0.0)
	_mat.set_shader_parameter("resp", sin(_t * ri))
	_mat.set_shader_parameter("vento", sin(_t * 1.15) * 0.65 + sin(_t * 2.3 + 1.0) * 0.35)
	var f := sin(_t * 0.7) * 0.35
	if _papo > 0.0:                               # falando, a cabeça acompanha
		f += sin(_t * 6.5) * 0.55 * minf(1.0, _papo)
	_mat.set_shader_parameter("cabeca", f)


func _ang(v: int) -> float:
	return PI / 2.0 - v * PI / 4.0


func _ang_de(jin: Vector2) -> float:
	var d := jin - global_position
	d.y *= 1.35
	return d.angle()
