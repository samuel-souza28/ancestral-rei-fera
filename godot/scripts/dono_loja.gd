# Dono de um comércio, atrás do balcão da própria loja. Mesmo jeito dos donos das oficinas (DonoOficina), com ofício, falas e sons próprios.
# Quadros feitos por tools/reino_npc2.py. Quem cria e atualiza é a Loja.
class_name DonoLoja
extends DonoOficina

const DE := {"lojas_geral_frente": "dalia", "lojas_padaria_frente": "otto", "equip_armas_frente": "brena", "lojas_alquimia_frente": "zaira", "equip_joias_frente": "serena",
	"equip_alfaiate_frente": "fausto", "predios_banco_frente": "aurelio", "guilda_bar_frente": "magno", "guilda_guilda_frente": "iris"}
const DIZ := {
	"dalia": ["Dália: Pode olhar à vontade, meu filho. O que faltar, eu mando buscar.", "Dália: Você está tão magrinho... Leve uma maçã, essa é por minha conta."],
	"otto": ["Otto: Sinta esse cheiro! Pão bom acorda antes do sol, igual ao padeiro.", "Otto: Massa é como gente: precisa de calor e de tempo para crescer."],
	"brena": ["Brena: Esta cicatriz? Foi um dia sem elmo. Aqui ninguém sai sem elmo.", "Brena: Uma lâmina bem cuidada volta para casa com o dono."],
	"zaira": ["Zaira: Não encoste no frasco roxo. Nem no verde. Pensando bem, não encoste em nada!", "Zaira: Meu nariz de raposa diz que você andou perto de âmbar..."],
	"serena": ["Serena: Toda pedra guarda uma luz. Eu só ajudo a encontrar.", "Serena: Cristais assim nascem longe daqui, onde o chão ainda canta."],
	"fausto": ["Fausto: Hum... ombros largos, postura de viajante. Já sei exatamente o seu corte!", "Fausto: Um bom casaco abre mais portas do que uma espada."],
	"aurelio": ["Aurélio: Trezentas e doze, trezentas e treze... Agora perdi a conta. Pois não?", "Aurélio: O ouro do reino dorme aqui. E eu durmo pouco."],
	"magno": ["Magno: Senta, viajante. Aqui a caneca é cheia e a conversa é livre.", "Magno: Quem chega com sede sai com história.",
		"Magno: A Lila sentava naquele banco e pedia suco de frutas vermelhas. O Bartolomeu morava aqui nos fundos. Os dois sumiram na mesma noite."],
	"iris": ["Íris: Assina aqui, carimba ali, e boa sorte lá fora. Próximo!", "Íris: Tem trabalho para garras, espadas e até para quem só sabe correr."]}
# passou da hora de fechar e o Jin ainda está dentro
const TARDE := {
	"dalia": ["Dália: Já virei a placa, meu filho. Mas pode terminar de olhar com calma."], "otto": ["Otto: O forno já foi dormir... e eu acordo às quatro!"],
	"brena": ["Brena: Loja fechada. Se sair, só amanhã cedo."], "zaira": ["Zaira: Depois das sete, os frascos começam a cochichar. Melhor não ficar."],
	"serena": ["Serena: Já guardei as pedras no cofre. A luz delas também precisa dormir."], "fausto": ["Fausto: Costurar no escuro? Só se você quiser três mangas."],
	"aurelio": ["Aurélio: O banco fechou às cinco. Às CINCO! Agora perdi a conta de novo."], "iris": ["Íris: Expediente encerrado! Carimbo guardado! Até amanhã!"]}
static var _gente := {}


func atende(casa: String, pos: Vector2, floco: Texture2D) -> void:
	if _gente.is_empty():
		_gente = JSON.parse_string(FileAccess.get_file_as_string("res://data/reino_lojistas.json"))
	quem = DE[casa]
	m = _gente[quem]
	scale = Vector2(1.14, 1.14)                 # adulto perto do Jin, que tem 14 anos
	position = pos + Vector2(0, 45.0 * 0.14)     # cresce a partir das mãos, que continuam no balcão
	_relogio = randf() * 5.0
	_t = randf() * 0.8
	_alvo = 2 + randi() % 3
	_saiu = true
	so_trabalha = quem == "aurelio"            # pedido do Samuel: só conta as moedas
	ResourceLoader.load_threaded_request("res://assets/reino/npc_%s.webp" % quem)
	_corpo = _peca(null)
	_corpo.region_enabled = true
	_corpo.offset = -Vector2(m.px, float(m.py) + (116.0 if quem == "aurelio" else 0.0))      # ele senta num banco alto, atrás da grade
	var cores := {"otto": Color(0.98, 0.95, 0.88, 0.5), "zaira": Color(0.66, 0.45, 0.95, 0.5), "serena": Color(0.75, 0.95, 1.0, 0.9)}
	if cores.has(quem):
		var f := CPUParticles2D.new()
		var g := 2.0 / float(floco.get_width())
		var brilho := quem == "serena"
		f.texture = floco
		f.emitting = false
		f.one_shot = true
		f.explosiveness = 0.7
		f.position = {"otto": Vector2(0, -52), "zaira": Vector2(-12, -62), "serena": Vector2(-8, -78)}[quem]
		f.amount = 5 if brilho else 10
		f.lifetime = 0.5 if brilho else 1.1
		f.direction = Vector2(0, -1)
		f.spread = 80.0
		f.gravity = Vector2.ZERO if quem != "zaira" else Vector2(0, -22)
		f.initial_velocity_min = 6.0
		f.initial_velocity_max = 26.0
		f.scale_amount_min = g * (0.8 if brilho else 2.4)
		f.scale_amount_max = g * (1.6 if brilho else 5.0)
		var r := Gradient.new()
		r.set_color(0, cores[quem])
		r.set_color(1, Color(cores[quem], 0.0))
		f.color_ramp = r
		add_child(f)
		_efeito = f


func _golpe(i: int, jin: Vector2) -> void:
	var marca: int = {"dalia": 2, "otto": 10, "brena": 4, "zaira": 4, "serena": 25, "fausto": 15, "aurelio": 30, "magno": 3, "iris": 15}[quem]
	if i >= marca and _q < marca:
		if _efeito:
			_efeito.restart()
		_som(jin)


func _som(jin: Vector2) -> void:
	var v := 1.0 - smoothstep(140.0, 700.0, jin.distance_to(global_position))
	var au := GameAudio.current
	if au == null or v <= 0.02:
		return
	var k := 1.0 + randf_range(-0.04, 0.04)
	match quem:
		"dalia":                                  # a pena no papel
			au.hit(0.30, 0.016 * v, 3600.0, 4600.0, 1.6)
		"otto":                                   # tof, a massa na mesa
			au.hit(0.10, 0.07 * v, 260.0, 130.0, 1.0)
		"brena":                                  # o pano no aço
			au.hit(0.42, 0.018 * v, 2600.0, 4200.0, 1.0)
		"zaira":                                  # blup, blup
			au.tone(300.0 * k, 620.0 * k, 0.10, 0.030 * v)
			au.tone(420.0 * k, 880.0 * k, 0.16, 0.022 * v)
		"serena":                                 # brilho da pedra
			au.tone(2640.0 * k, 2640.0 * k, 0.50, 0.010 * v)
			au.tone(3960.0 * k, 3950.0 * k, 0.35, 0.006 * v)
		"fausto":                                 # a linha correndo no tecido
			au.hit(0.26, 0.018 * v, 1800.0, 3400.0, 1.2)
		"aurelio":                                # moeda na pilha
			au.tone(3100.0 * k, 3070.0 * k, 0.22, 0.014 * v)
			au.tone(4650.0 * k, 4600.0 * k, 0.14, 0.008 * v)
		"magno":                                  # pano na caneca
			au.hit(0.36, 0.016 * v, 900.0, 1500.0, 0.9)
		"iris":                                   # toc do carimbo
			au.hit(0.07, 0.10 * v, 420.0, 180.0, 1.1)
			au.tone(170.0, 110.0, 0.08, 0.04 * v, "triangle")
