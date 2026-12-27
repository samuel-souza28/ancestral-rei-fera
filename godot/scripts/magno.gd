# As histórias (e estórias) do Magno, dono do bar. Cada toque no balão conta a próxima parte; a mesma história só volta quando todas já foram contadas.
class_name Magno
extends RefCounted

const OLA := {
	"dia": ["Magno: Senta, viajante. Aqui a caneca é cheia e a conversa é livre.", "Magno: Cedo assim o bar é só meu e das moscas. E das histórias, claro."],
	"noite": ["Magno: Chegou na hora boa! De noite, até as cadeiras contam história.", "Magno: Casa cheia, caneca cheia. Puxa um banco, que essa você nunca ouviu!"],
	"fim": ["Magno: Última rodada, pessoal! Meia-noite eu fecho, chova ou voe dragão.", "Magno: Falta pouco para fechar... mas uma história curta sempre cabe."],
	"depois": ["Magno: Já passou da meia-noite, rapaz! Mas você já está aqui dentro... então fica.", "Magno: O bar fechou. Você não. Curioso, isso.",
		"Magno: Olha, se sair, não entra mais! Regra da casa. E a casa sou eu.", "Magno: A essa hora eu só sirvo água e verdade. E a verdade está acabando.",
		"Magno: Minha mulher acha que eu estou fechando o caixa. Fecho desde o ano passado."]}

const HISTORIAS := [
	["Magno: Já te contei do dragão que veio pedir fogo emprestado?", "Magno: Era um dragão velho, resfriado. Tossia, tossia... e só saía fumaça!",
		"Magno: Minha avó deu a ele chá de pimenta. Três canecas. Sem açúcar.", "Magno: Ele espirrou uma vez só. É por isso que a colina do castelo não tem mato daquele lado.", "Magno: Se é verdade? A caneca derretida está guardada. Só não lembro onde."],
	["Magno: Dizem que no Bosque há um lobo feito de âmbar, mais antigo que a muralha.", "Magno: Um lenhador jurou que o viu beber água no riacho, numa noite sem vento.", "Magno: E sabe o que mais o assustou? O lobo não fazia reflexo. Quem aparecia na água era ele, menino.",
		"Magno: Ele largou o machado ali mesmo. Hoje planta árvores. Uma por dia.", "Magno: Essa eu não aumento, rapaz. Essa eu conto baixinho."],
	["Magno: Já ouviu falar do ladrão mais azarado do reino? O Zé Mão-Leve.", "Magno: Entrou no banco de madrugada e saiu com um saco enorme nas costas. Pesado!", "Magno: Andou a noite toda. Quando abriu... era o Aurélio, dormindo, contando moeda no sonho!",
		"Magno: Trezentas e doze, trezentas e treze... O ladrão ficou com pena e ajudou a contar.", "Magno: Hoje ele é caixa do banco. O Aurélio diz que nunca viu alguém tão honesto."],
	["Magno: Esta espada na parede? Foi de uma guerreira que nunca perdeu uma luta.", "Magno: Um dia perguntei o segredo. Ela riu: \"Eu escolho bem com quem não brigar.\"", "Magno: Deixou a espada aqui como pagamento e foi abrir uma escola lá no norte.",
		"Magno: Todo ano chega uma carta: \"Não precisei dela ainda.\"", "Magno: É a espada mais afiada do reino. E a melhor parte é que ninguém usa."],
	["Magno: Tem um poço na cidade que responde quando a gente fala com ele.", "Magno: O Damião gritou \"Quem está aí?\". E o poço: \"Quem quer saber?\"", "Magno: Ele correu até a muralha! Largou balde, chapéu e uma bota.",
		"Magno: Era o Tomás, que tinha caído lá dentro procurando uma carta.", "Magno: Os dois até hoje não se falam perto de água."],
	["Magno: Conta a lenda que o primeiro bar do reino era um barco virado.", "Magno: O dono naufragou no rio, virou o casco e disse: \"Pronto. Telhado.\"", "Magno: Servia peixe de manhã, peixe à tarde e, para variar, de noite... espinha.",
		"Magno: Quando a cidade cresceu, a madeira do barco virou este balcão. Passe a mão. Sentiu o balanço?", "Magno: Se não sentiu, é porque ainda não bebeu nada."],
	["Magno: Esta é séria. Havia um menino que não falava. Ninguém sabia de onde ele veio.", "Magno: Sentava naquela mesa, todo dia, e desenhava a mesma porta. Branca, no alto da montanha.", "Magno: Um inverno ele não veio mais. Só ficou o último desenho: a porta, aberta.",
		"Magno: Guardei o papel. Às vezes, quando neva, juro que sai vento dele."],
	["Magno: O Bento já pescou uma nuvem, sabia? Está bem, ele diz que pescou.", "Magno: Jogou a linha no lago de manhãzinha, com neblina, e sentiu um puxão para CIMA.", "Magno: Puxou, puxou... choveu dentro do barco por três dias.",
		"Magno: Eu não acreditava. Aí ele abriu o cesto aqui no balcão e trovejou.", "Magno: O chapéu dele nunca mais secou. Pode apertar para ver!"],
	["Magno: Sabe por que a estátua do Rei Davi olha para a avenida?", "Magno: Dizem que o escultor perguntou: \"Majestade, para onde quer olhar?\"", "Magno: E ele: \"Para a porta. Quero ver quem chega, não quem já está aqui dentro.\"",
		"Magno: Por isso, no Reino Nobre, viajante não paga a primeira caneca. Ordem de rei!", "Magno: Bom... de rei de pedra. Mas ordem é ordem."],
	["Magno: Duas bruxas disputaram, neste balcão, quem fazia a poção mais forte.", "Magno: A primeira pingou uma gota na mesa. A mesa criou folhas.", "Magno: A segunda pingou uma gota na folha. A folha criou opinião!",
		"Magno: Passou a noite reclamando da comida. Tive de plantar a mesa no quintal.", "Magno: Dá maçã no outono. E crítica o ano inteiro."],
	["Magno: Um cavaleiro entrou aqui sem sombra. Num dia de sol, rapaz!", "Magno: Contou que apostou a sombra num jogo de dados e perdeu.", "Magno: \"E faz falta?\", perguntei. Ele olhou o chão: \"Só quando estou sozinho.\"",
		"Magno: Servi uma caneca por conta da casa. Quando ele saiu, já era noite.", "Magno: E de noite, meu amigo, ninguém sabe quem perdeu a sombra."],
	["Magno: A Brena já derrubou um touro com uma panela. Verdade verdadeira!", "Magno: O bicho entrou na loja atraído por um escudo vermelho. Quebrou tudo.", "Magno: Ela não gritou. Só disse: \"Você quebrou, você paga.\"",
		"Magno: O touro puxou a carroça dela por dois anos, até quitar a dívida.", "Magno: Dizem que saiu com carta de recomendação."],
	["Magno: Os antigos diziam que cada pessoa nasce com um bicho dormindo no peito.", "Magno: Nos ferais ele acorda. Nos outros, só ronca.", "Magno: Você tem cara de quem dorme pouco... Entende o que eu digo, não entende?",
		"Magno: Não precisa responder. Dono de bar escuta até o que não falam."],
	["Magno: Já houve um concurso de mentira aqui no bar. Prêmio: um queijo inteiro.", "Magno: O primeiro disse que matou um dragão. O segundo, que casou com um.", "Magno: Aí o Barão Valdemar entrou e falou: \"Eu nunca contei uma mentira.\"",
		"Magno: Levou o queijo por unanimidade!"],
	["Magno: Tem uma coruja que faz comércio no Bosque. Você conhece, não é?", "Magno: Pois ela já teve uma mesa aqui. Aquela, do canto. Vendia de noite e dormia na conta.", "Magno: Um dia quis me cobrar pela minha própria caneca. E eu quase paguei!",
		"Magno: Nunca negocie com quem não pisca, rapaz."],
	["Magno: Lá no alto da montanha tem uma torre que acende sozinha.", "Magno: Meu avô subiu até lá quando moço. Levou sete dias para ir e um para voltar.", "Magno: \"Como assim, vô?\" E ele: \"Na volta, eu vim correndo.\"",
		"Magno: Nunca contou o que viu. Mas dormiu de vela acesa até os noventa."],
	["Magno: Esta é de amor. O Otto padeiro mandava um pão em forma de coração toda manhã.", "Magno: Só que era tímido e não punha nome. A moça achava que era pão torto.", "Magno: Um ano inteiro! Até que ela foi à padaria reclamar.",
		"Magno: Ele ficou tão vermelho que o pão assou na mão. Casaram na primavera.", "Magno: Moral da história: escreva o bilhete, rapaz. Sempre escreva o bilhete."],
	["Magno: A muralha foi erguida em uma noite só. É o que diz a estória.", "Magno: Um gigante cansado sentou em volta da cidade, para se proteger do vento, e dormiu.", "Magno: O musgo cresceu, as pedras pegaram... e puseram um portão entre os joelhos dele.",
		"Magno: Se um dia ela tremer, não corra. É só ele se virando na cama."]]

const PIADA := ["Magno: O que o esqueleto pediu aqui no bar? Uma caneca... e um pano de chão!", "Magno: Um fantasma quis entrar ontem. Barrei: aqui não servimos bebidas espirituosas!", "Magno: Por que a galinha atravessou a praça? Porque o Damião vinha atrás!",
	"Magno: Fiado, só amanhã. Volte amanhã e eu repito, com o mesmo carinho."]

static var _fila: Array = []
static var _h := -1
static var _parte := 0
static var _antes := ""
static var _voltas := 0


# a próxima fala dele
static func diz(h: float, depois: bool) -> String:
	var quando := "depois" if depois else ("fim" if h >= 23.0 else ("noite" if h >= 18.0 else "dia"))
	if quando != _antes:                          # mudou a hora: comenta antes de continuar a história
		_antes = quando
		_voltas = 0
		if _h < 0 or quando == "depois":
			return OLA[quando][0]
	if _h >= 0:                                    # no meio de uma história
		var e: Array = HISTORIAS[_h]
		var f: String = e[_parte]
		_parte += 1
		if _parte >= e.size():
			_h = -1
			_voltas += 1
		return f
	if _voltas > 0 and _voltas % 2 == 0 or quando == "depois" and _voltas == 0:      # respiro entre histórias
		_voltas += 1
		var l: Array = PIADA if randf() < 0.5 and quando != "depois" else OLA[quando]
		return l[1 + randi() % (l.size() - 1)]
	if _fila.is_empty():
		_fila = range(HISTORIAS.size())
		_fila.shuffle()
	_h = _fila.pop_back()
	_parte = 1
	return HISTORIAS[_h][0]


static func recomeca() -> void:                    # saiu do bar: a história pela metade fica para depois
	if _h >= 0:
		_fila.push_front(_h)
	_h = -1
	_parte = 0
	_antes = ""
	_voltas = 0
