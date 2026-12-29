# O relógio do Reino Nobre: quando cada comércio abre e fecha, quem está na rua, quem já foi para casa e quem foi para o Bar do Magno.
class_name Rotina
extends RefCounted

static var teste := -1.0                         # hora forçada nos testes

# hora do jogo, de 0 a 24. No automático é a do aparelho; com o tempo escolhido à mão, "noite" vale 21h (bar aberto)
static func hora(solar: Node) -> float:
	if teste >= 0.0:
		return teste
	if solar.mode == "night":
		return 21.0
	if solar.mode == "twilight" or solar.mode == "sunset":
		return 18.5
	if solar.mode != "auto":
		return clampf(solar.current_minute() / 60.0, 9.0, 16.5)
	return solar.current_minute() / 60.0


# [abre, fecha]
const HORAS := {"predios_banco_frente": [9.0, 17.0], "guilda_bar_frente": [10.0, 24.0], "lojas_padaria_frente": [6.0, 19.0]}
static func horas(casa: String) -> Array:
	return HORAS.get(casa, [8.0, 19.0])


static func aberta(casa: String, h: float) -> bool:
	var a := horas(casa)
	return h >= a[0] and h < a[1]


static func aviso(casa: String) -> String:
	if casa == "guilda_bar_frente":
		return "O bar já fechou. O Magno volta às 10h."
	var f: String = {"predios_banco_frente": "O banco fechou às 17h.", "lojas_padaria_frente": "A padaria está fechada.", "guilda_guilda_frente": "A guilda está fechada."}.get(casa, "Está fechado.")
	return "%s Abre às %dh." % [f, int(horas(casa)[0])]


const CRIANCAS := ["bia", "nico", "teo", "mila", "caio", "livia"]
const BAR := ["damiao", "bento", "kael", "tomas", "celeste", "otaviano"]          # às 18h largam tudo e vão para o Magno
const CEDO := ["marta", "nina", "helena"]                                         # às 18h vão para casa
const VIGIA := "cassio"                                                            # dorme pouco: anda na rua a noite toda


const PASSEIA := ["iris", "zaira", "brena"]                                      # fecham a loja às 19h e dão uma volta até as 22h (1.3.1)


static func na_rua(q: String, h: float) -> bool:
	if q in PASSEIA:
		return h >= 19.0 and h < 22.0
	if h >= 6.0 and h < 18.0 or Cidadao.TROPA.has(q):          # a guarda não dorme
		return true
	if q == VIGIA:
		return true
	return h >= 18.0 and h < 22.0 and not (q in CRIANCAS or q in BAR or q in CEDO)


static func no_bar(q: String, h: float) -> bool:
	return q in BAR and (h >= 18.0 or h < 6.0)


# falas de quem ainda está na rua à noite
const NOITE := {
	"rosa": ["Rosa: As flores dormem cedo. Eu é que perco a hora.", "Rosa: Sente esse cheiro? É a dama-da-noite. Só ela trabalha neste turno."],
	"aurora": ["Lady Aurora: De noite, as janelas do castelo parecem estrelas baixas.", "Lady Aurora: Se perguntarem, eu já fui dormir. Combinado?"],
	"valdemar": ["Barão Valdemar: Rua escura, gente estranha... e agora você.", "Barão Valdemar: O barulho daquele bar chega até a minha varanda!"],
	"silvano": ["Conselheiro Silvano: A noite é boa conselheira. Melhor do que eu, talvez.", "Conselheiro Silvano: Vá descansar, rapaz. Os problemas do reino esperam até amanhã."],
	"cassio": ["Lorde Cássio: Não consigo dormir sem dar uma volta pela cidade.", "Lorde Cássio: Tudo calmo por aqui. Calmo até demais, se quer saber."]}

# no bar: [antes da meia-noite], [depois dela, com o Jin segurando a porta]
const COPO := {
	"damiao": [["Damião: A enxada está descansando. Agora é a minha vez!", "Damião: Hoje eu plantei trinta mudas. Amanhã as galinhas descobrem.", "Damião: Não acredite em tudo o que o Bento fala. Nem na metade!"],
		["Damião: Acordo às cinco... ou seja, daqui a pouquinho."]],
	"bento": [["Seu Bento: O peixe era DESTE tamanho! Não, espere... deste!", "Seu Bento: Ontem a história tinha um peixe. Hoje já são três. Eles crescem de noite.", "Seu Bento: O Magno só aumenta. Eu, não. Eu arredondo."],
		["Seu Bento: Zzz... puxa a rede... zzz... Hã? Eu não estava dormindo!"]],
	"kael": [["Kael: Estou compondo uma canção sobre você. Falta a letra. E a música.", "Kael: Bar cheio, plateia boa. Só falta alguém afinado... eu, no caso.", "Kael: O Magno conta, eu rimo. Metade das canções do reino nasceu neste balcão."],
		["Kael: As melhores canções nascem depois da meia-noite. As piores também."]],
	"tomas": [["Tomás: Entreguei quarenta cartas hoje. Minhas botas pediram demissão!", "Tomás: Eu sei quem escreve para quem nesta cidade... e não conto. Quase nunca!", "Tomás: Aposto uma caneca que chego ao portão antes de você."],
		["Tomás: Se eu entregar carta trocada amanhã, a culpa é sua."]],
	"celeste": [["Celeste: Pode rir alto. Mas quem derrubar caneca na roupa vai me ouvir!", "Celeste: Eu lavo a toalha deste bar. Tem história ali que nem o Magno conta.", "Celeste: Um dia inteiro no poço. Agora só carrego peso se for de caneca!"],
		["Celeste: Virou a noite? Então me ajude a estender os lençóis às seis."]],
	"otaviano": [["Duque Otaviano: Eu? Aqui? O senhor me confundiu com outro duque.", "Duque Otaviano: No meu salão servem em taças de ouro. Mas a torta daqui... ah, a torta!", "Duque Otaviano: Se vir a Duquesa Helena, eu nunca estive neste lugar."],
		["Duque Otaviano: Já passou da meia-noite? A Duquesa vai me transformar em abóbora."]]}
