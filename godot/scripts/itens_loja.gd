extends RefCounted
# Os 100 itens das lojas (lista do Samuel, docs/ITENS-DAS-LOJAS.md; desenhos de tools/arte_itens_loja.py). Entram em Loot.IT.
# s: espaço do corpo, "uso" (gasta e empilha), "chave" (vale enquanto está na mochila, um só) ou "melhoria" (vale na hora da compra, uma vez).
# atr: atributos; d: defesa; p: efeitos somados por Loot.ef(nome); cura: [vida, mana, segundos]; dur: segundos do efeito;
# comida: só uma por vez; espera: segundos até poder usar outra; leva: quantos vêm por compra; faz: ação de efeitos.gd.
const LOJAS := {
	"emporio": {"dono": "dalia", "n": "EMPÓRIO DA DÁLIA", "diz": ["De tudo um pouco! E um pouco de tudo.", "Se não tem aqui, não existe, querido."]},
	"padaria": {"dono": "otto", "n": "PADARIA DO OTTO", "diz": ["Pão quente toda manhã!", "Cuidado que acabou de sair do forno."]},
	"armas": {"dono": "brena", "n": "CASA DAS ARMAS", "diz": ["Escolha com calma. A pressa amassa elmo.", "Tudo batido e testado. Por mim."]},
	"alquimia": {"dono": "zaira", "n": "ALQUIMISTA", "diz": ["Não cheire a roxa. Confie em mim.", "Cada frasco tem um segredo. E uma rolha."]},
	"joias": {"dono": "serena", "n": "JOALHERIA", "diz": ["As pedras escolhem o dono, sabia?", "Repare no brilho. Repare com calma."]},
	"alfaiate": {"dono": "fausto", "n": "ALFAIATARIA", "diz": ["Sob medida! Ou quase.", "Um bom corte muda até o jeito de andar."]},
	"bar": {"dono": "magno", "n": "BAR DO MAGNO", "diz": ["Puxa um banco! O que vai ser?", "Para você, só coisa sem álcool, rapaz."]},
	"guilda": {"dono": "iris", "n": "LOJA DA GUILDA", "diz": ["Aventureiro prevenido volta inteiro!", "Assina aqui. Brincadeira! Ou não."]},
	"coruja": {"dono": "coruja", "n": "LOJA DA CORUJA", "diz": []},
	"banco": {"dono": "aurelio", "n": "BANCO REAL", "diz": []}}
const DA_CASA := {"lojas_geral_frente": "emporio", "lojas_padaria_frente": "padaria", "equip_armas_frente": "armas", "lojas_alquimia_frente": "alquimia",
	"equip_joias_frente": "joias", "equip_alfaiate_frente": "alfaiate", "guilda_bar_frente": "bar", "guilda_guilda_frente": "guilda", "predios_banco_frente": "banco"}
const PREFIXO := {"emporio": "emp_", "padaria": "pad_", "armas": "arm_", "alquimia": "alq_", "joias": "joi_", "alfaiate": "alf_", "bar": "bar_", "guilda": "gui_", "coruja": "cor_", "banco": "ban_"}
const L := {
	# 1. Empório da Dália
	"emp_maca": {"n": "Maçã Vermelha", "$": 5, "q": "c", "s": "uso", "comida": true, "cura": [0.08, 0.0, 4.0], "c": "Recupera 8% da vida em 4 s."},
	"emp_tocha": {"n": "Tocha de Breu", "$": 15, "q": "c", "s": "uso", "dur": 180.0, "p": {"luz": 220.0, "tocha": 1.0}, "c": "Luz em volta por 3 min. Na caverna, os morcegos ficam longe."},
	"emp_isca": {"n": "Isca de Minhoca", "$": 8, "q": "c", "s": "uso", "faz": "sozinho", "c": "Vai uma por lance da vara: o peixe morde 30% mais rápido."},
	"emp_pote": {"n": "Pote de Coleta", "$": 12, "q": "c", "s": "uso", "faz": "sozinho", "c": "O próximo inseto pego vai no pote e vale 18 moedas (90 se for raro)."},
	"emp_corda": {"n": "Corda de Cânhamo", "$": 40, "q": "c", "s": "uso", "faz": "corda", "c": "Na caverna: 3 s parado e o Jin volta à boca de pedra."},
	"emp_mapa1": {"n": "Mapa das Galerias", "$": 80, "q": "c", "s": "chave", "c": "O medalhão mostra os andares das cavernas inteiros."},
	"emp_pa": {"n": "Pá Pequena", "$": 90, "q": "c", "s": "chave", "c": "Faz aparecer montinhos de terra no Bosque. Pare em cima para cavar: 5 a 40 moedas."},
	"emp_bussola": {"n": "Bússola de Latão", "$": 120, "q": "c", "s": "chave", "p": {"seta": 1.0}, "c": "Uma setinha aponta para a missão; na caverna, para a saída."},
	"emp_lanterna": {"n": "Lanterna de Âmbar", "$": 450, "q": "a", "s": "chave", "p": {"luz": 160.0}, "c": "Luz que não apaga, nem na água."},
	"emp_mochila": {"n": "Mochila de Lona", "$": 600, "q": "a", "s": "melhoria", "c": "A mochila ganha 5 espaços. Compra única."},
	# 2. Padaria do Otto
	"pad_pao": {"n": "Pão Quentinho", "$": 10, "q": "c", "s": "uso", "comida": true, "cura": [0.15, 0.0, 6.0], "c": "Recupera 15% da vida em 6 s."},
	"pad_broa": {"n": "Broa de Milho", "$": 18, "q": "c", "s": "uso", "comida": true, "dur": 300.0, "p": {"vida_max": 0.10}, "c": "Vida máxima +10% por 5 min."},
	"pad_centeio": {"n": "Pão Preto de Centeio", "$": 20, "q": "c", "s": "uso", "comida": true, "dur": 180.0, "p": {"menos": 0.05}, "c": "5% menos dano por 3 min."},
	"pad_mel": {"n": "Pão de Mel", "$": 25, "q": "c", "s": "uso", "comida": true, "cura": [0.15, 0.15, 6.0], "c": "Recupera 15% da vida e da mana em 6 s."},
	"pad_rosca": {"n": "Rosca de Canela", "$": 30, "q": "c", "s": "uso", "comida": true, "dur": 180.0, "p": {"mana_volta": 0.30}, "c": "A mana volta 30% mais rápido por 3 min."},
	"pad_empada": {"n": "Empada de Carne", "$": 35, "q": "c", "s": "uso", "comida": true, "dur": 300.0, "atr": {"FOR": 3}, "c": "FOR +3 por 5 min."},
	"pad_torta": {"n": "Torta de Frutas Vermelhas", "$": 45, "q": "c", "s": "uso", "comida": true, "cura": [0.30, 0.0, 8.0], "dur": 300.0, "atr": {"SOR": 2}, "c": "Recupera 30% da vida em 8 s e SOR +2 por 5 min."},
	"pad_merenda": {"n": "Merenda do Aventureiro", "$": 60, "q": "c", "s": "uso", "leva": 5, "cura": [0.10, 0.0, 0.2], "espera": 1.0, "c": "5 fatias. Cada uma recupera 10% da vida na hora."},
	"pad_biscoito": {"n": "Biscoito de Âmbar", "$": 90, "q": "a", "s": "uso", "comida": true, "cura": [0.40, 0.40, 5.0], "espera": 60.0, "c": "Recupera 40% da vida e da mana em 5 s. Um por minuto."},
	"pad_bolo": {"n": "Bolo Real de Três Andares", "$": 400, "q": "e", "s": "uso", "faz": "presente", "amor": 40, "c": "Presente para um morador: +40 de amizade."},
	# 3. Casa das Armas da Brena
	"arm_estrepe": {"n": "Estrepes de Ferro", "$": 30, "q": "c", "s": "uso", "leva": 5, "faz": "estrepe", "c": "Vêm 5. No chão: quem pisa fica 40% mais lento por 4 s."},
	"arm_amolar": {"n": "Pedra de Amolar", "$": 35, "q": "c", "s": "uso", "dur": 180.0, "p": {"garras": 0.15, "punhos": 0.15}, "c": "Garras e Punhos: 15% mais dano por 3 min."},
	"arm_elmo": {"n": "Elmo de Ferro Batido", "$": 140, "q": "c", "s": "elmo", "atr": {"VIT": 3}, "d": 4, "c": "Pesado, simples e honesto."},
	"arm_ombreira": {"n": "Ombreira de Placas", "$": 150, "q": "c", "s": "ombreira", "atr": {"VIT": 2}, "d": 5, "c": "Três placas entre o ombro e o golpe."},
	"arm_luvas": {"n": "Luvas de Garra Reforçada", "$": 160, "q": "c", "s": "luvas", "atr": {"FOR": 3}, "p": {"garras": 0.08}, "c": "Garras: 8% mais dano."},
	"arm_botas": {"n": "Botas Ferradas", "$": 170, "q": "c", "s": "botas", "atr": {"AGI": 2}, "d": 4, "p": {"frio": 0.40}, "c": "Firmes no gelo: a lentidão do frio passa 40% antes."},
	"arm_couraca": {"n": "Couraça de Couro Fervido", "$": 180, "q": "c", "s": "armadura", "atr": {"FOR": 3}, "d": 6, "c": "Dura como tábua, leve como couro."},
	"arm_elmoreal": {"n": "Elmo do Guarda Real", "$": 520, "q": "a", "s": "elmo", "atr": {"VIT": 6}, "d": 8, "c": "O penacho avisa: aqui ninguém passa."},
	"arm_malha": {"n": "Cota de Malha Ambarina", "$": 700, "q": "a", "s": "armadura", "atr": {"FOR": 6}, "d": 12, "c": "Mil anéis, e cada um segura um pouco."},
	"arm_capita": {"n": "Couraça da Capitã", "$": 2800, "q": "e", "s": "armadura", "atr": {"FOR": 8, "VIT": 4}, "d": 18, "p": {"menos": 0.08}, "c": "O Jin sofre 8% menos dano."},
	# 4. Alquimista da Zaira
	"alq_cha": {"n": "Chá de Raiz Amarga", "$": 20, "q": "c", "s": "uso", "faz": "limpa", "dur": 10.0, "p": {"sem_frio": 1.0}, "c": "Tira a lentidão na hora. 10 s sem frio."},
	"alq_noturno": {"n": "Poção do Olhar Noturno", "$": 40, "q": "c", "s": "uso", "dur": 240.0, "p": {"luz": 260.0}, "c": "Por 4 min o Jin enxerga no escuro em volta."},
	"alq_fumaca": {"n": "Frasco de Fumaça Roxa", "$": 45, "q": "c", "s": "uso", "faz": "fumaca", "dur": 5.0, "espera": 12.0, "p": {"sumido": 1.0}, "c": "Os monstros perdem o Jin de vista por 5 s. Chefes não."},
	"alq_calor": {"n": "Elixir do Calor", "$": 50, "q": "c", "s": "uso", "dur": 180.0, "p": {"sem_frio": 1.0, "gelo": 0.30}, "c": "Por 3 min: imune ao frio e 30% menos dano de gelo."},
	"alq_antichama": {"n": "Bálsamo Antichama", "$": 55, "q": "c", "s": "uso", "dur": 180.0, "p": {"fogo_def": 0.30}, "c": "Dano de fogo -30% por 3 min."},
	"alq_gmana": {"n": "Grande Poção de Mana", "$": 75, "q": "a", "s": "uso", "cura": [0.0, 1.0, 2.0], "espera": 30.0, "c": "Enche toda a mana em 2 s."},
	"alq_gvida": {"n": "Grande Poção de Vida", "$": 90, "q": "a", "s": "uso", "cura": [1.0, 0.0, 2.0], "espera": 30.0, "c": "Enche toda a vida em 2 s."},
	"alq_aprendiz": {"n": "Poção do Aprendiz", "$": 150, "q": "a", "s": "uso", "dur": 600.0, "p": {"xp": 0.25}, "c": "+25% de experiência por 10 min."},
	"alq_fera": {"n": "Poção da Fera", "$": 220, "q": "a", "s": "uso", "dur": 120.0, "p": {"custo": 0.25}, "c": "As habilidades gastam 25% menos mana por 2 min."},
	"alq_fenix": {"n": "Lágrima de Fênix", "$": 1200, "q": "e", "s": "uso", "dur": 600.0, "p": {"fenix": 1.0}, "c": "Por 10 min: se o Jin cair, levanta na hora com metade da vida."},
	# 5. Joalheria da Serena
	"joi_quartzo": {"n": "Anel de Quartzo Fumê", "$": 200, "q": "c", "s": "anel", "atr": {"SOR": 3}, "c": "Fumaça presa em pedra."},
	"joi_onix": {"n": "Anel de Ônix", "$": 220, "q": "c", "s": "anel", "atr": {"FOR": 3}, "c": "Escuro como a noite sem lua."},
	"joi_agata": {"n": "Pingente de Ágata Verde", "$": 240, "q": "c", "s": "amuleto", "atr": {"VIT": 3}, "p": {"vida_volta": 0.10}, "c": "A vida volta 10% mais rápido."},
	"joi_po": {"n": "Pó de Diamante", "$": 250, "q": "a", "s": "uso", "faz": "po", "c": "Toque numa peça comum da mochila: ela vira Ambarina."},
	"joi_broche": {"n": "Broche de Âmbar Polido", "$": 600, "q": "a", "s": "amuleto", "atr": {"SOR": 4}, "p": {"material": 0.10}, "c": "Materiais de missão caem 10% mais."},
	"joi_marinha": {"n": "Anel de Água-Marinha", "$": 650, "q": "a", "s": "anel", "atr": {"INT": 5}, "p": {"mana_max": 0.10}, "c": "Mana máxima +10%."},
	"joi_granada": {"n": "Anel de Granada", "$": 680, "q": "a", "s": "anel", "atr": {"FOR": 5}, "p": {"garras": 0.06, "punhos": 0.06}, "c": "Garras e Punhos +6% de dano."},
	"joi_perolas": {"n": "Colar de Pérolas do Rio", "$": 700, "q": "a", "s": "amuleto", "atr": {"DES": 5}, "p": {"peixe": 0.20}, "c": "O peixe morde 20% mais rápido."},
	"joi_citrino": {"n": "Núcleo de Citrino", "$": 900, "q": "a", "s": "nucleo", "atr": {"VIT": 4}, "p": {"escudo": 1.0}, "c": "A cada 30 s, um escudo amarelo segura um golpe."},
	"joi_olho": {"n": "Olho de Cristal Cantante", "$": 3200, "q": "e", "s": "amuleto", "atr": {"INT": 8, "SOR": 4}, "p": {"ver_raros": 1.0}, "c": "À noite, o mapa mostra Slimes de Âmbar e Troncos."},
	# 6. Alfaiataria do Fausto
	"alf_lenco": {"n": "Lenço Bordado", "$": 60, "q": "c", "s": "uso", "faz": "presente", "amor": 20, "c": "Presente para um morador: +20 de amizade."},
	"alf_capuz": {"n": "Capuz de Lã do Viajante", "$": 110, "q": "c", "s": "elmo", "atr": {"AGI": 2}, "p": {"frio": 0.15}, "c": "O frio passa 15% antes."},
	"alf_luvas": {"n": "Luvas de Couro Fino", "$": 120, "q": "c", "s": "luvas", "atr": {"DES": 3}, "c": "Finas o bastante para sentir a magia."},
	"alf_botas": {"n": "Botas de Camurça", "$": 140, "q": "c", "s": "botas", "atr": {"AGI": 3}, "p": {"furtivo": 0.15}, "c": "Passos macios: os monstros só notam o Jin 15% mais perto."},
	"alf_feltro": {"n": "Manto de Feltro Cinza", "$": 150, "q": "c", "s": "manto", "atr": {"AGI": 3}, "c": "Cinza, quente e discreto."},
	"alf_chapeu": {"n": "Chapéu de Abas Largas", "$": 450, "q": "a", "s": "elmo", "atr": {"SOR": 4}, "p": {"vida_volta_dia": 0.15}, "c": "De dia, a vida volta 15% mais rápido."},
	"alf_gibao": {"n": "Gibão Acolchoado", "$": 480, "q": "a", "s": "armadura", "atr": {"AGI": 4, "VIT": 2}, "d": 6, "p": {"sem_frio": 1.0}, "c": "Imune ao frio."},
	"alf_encerado": {"n": "Manto Encerado de Viagem", "$": 520, "q": "a", "s": "manto", "atr": {"AGI": 5}, "p": {"agua": 1.0}, "c": "No rio o Jin anda só 10% mais devagar."},
	"alf_gala": {"n": "Capa de Gala do Baile", "$": 800, "q": "a", "s": "manto", "atr": {"SOR": 3, "INT": 3}, "p": {"papo": 1.0}, "c": "Conversar dá +1 de amizade a mais."},
	"alf_corvo": {"n": "Manto do Corvo Noturno", "$": 2600, "q": "e", "s": "manto", "atr": {"AGI": 8, "DES": 4}, "p": {"esquiva_noite": 0.10}, "c": "À noite, esquiva +10%."},
	# 7. Bar do Magno
	"bar_bolinho": {"n": "Bolinho de Chuva", "$": 8, "q": "c", "s": "uso", "comida": true, "cura": [0.10, 0.0, 3.0], "c": "Recupera 10% da vida em 3 s."},
	"bar_cha": {"n": "Chá Preto da Taverna", "$": 10, "q": "c", "s": "uso", "comida": true, "dur": 300.0, "p": {"xp": 0.05}, "c": "+5% de experiência por 5 min."},
	"bar_leite": {"n": "Leite Quente com Mel", "$": 12, "q": "c", "s": "uso", "comida": true, "cura": [0.0, 0.20, 5.0], "c": "Recupera 20% da mana em 5 s."},
	"bar_suco": {"n": "Suco de Frutas Vermelhas", "$": 15, "q": "c", "s": "uso", "comida": true, "cura": [0.20, 0.0, 5.0], "dur": 300.0, "atr": {"SOR": 1}, "c": "O suco da Lila: 20% da vida em 5 s e SOR +1 por 5 min."},
	"bar_ponche": {"n": "Ponche de Laranja", "$": 18, "q": "c", "s": "uso", "comida": true, "dur": 120.0, "p": {"passo": 0.10}, "c": "O Jin anda e corre 10% mais rápido por 2 min."},
	"bar_espeto": {"n": "Espetinho de Frango", "$": 25, "q": "c", "s": "uso", "comida": true, "dur": 300.0, "p": {"garras": 0.05}, "c": "Garras +5% de dano por 5 min."},
	"bar_caldo": {"n": "Caldo de Feijão", "$": 30, "q": "c", "s": "uso", "comida": true, "cura": [0.35, 0.0, 8.0], "c": "Recupera 35% da vida em 8 s."},
	"bar_guardanapo": {"n": "Mapa no Guardanapo", "$": 60, "q": "c", "s": "uso", "faz": "tesouro", "c": "Um boato do Magno: marca no Bosque um esconderijo com 50 a 150 moedas."},
	"bar_cesta": {"n": "Cesta de Piquenique", "$": 120, "q": "a", "s": "uso", "faz": "piquenique", "comida": true, "cura": [1.0, 1.0, 10.0], "c": "Parado, o Jin come e enche vida e mana em 10 s. Andar ou apanhar interrompe."},
	"bar_rodada": {"n": "Rodada para a Casa", "$": 200, "q": "a", "s": "uso", "faz": "rodada", "c": "No bar: +10 de amizade com todos, e alguém conta uma pista."},
	# 8. Banco Real do Aurélio
	"ban_selo": {"n": "Selo de Cera Real", "$": 40, "q": "c", "s": "uso", "faz": "presente", "amor": 20, "nobre": true, "c": "Presente para um morador nobre: +20 de amizade."},
	"ban_livro": {"n": "Livro-Caixa do Jin", "$": 80, "q": "c", "s": "chave", "faz": "livro", "c": "Use para ver quanto entrou e saiu em cada dia."},
	"ban_lupa": {"n": "Lupa de Avaliador", "$": 150, "q": "c", "s": "chave", "p": {"lupa": 0.25}, "c": "A Coruja paga 25% a mais por tudo."},
	"ban_seguro": {"n": "Seguro do Aventureiro", "$": 250, "q": "a", "s": "uso", "dur": 86400.0, "p": {"seguro": 1.0}, "c": "Por 1 dia: se o Jin desmaiar, acorda com a vida cheia (uma vez)."},
	"ban_passe": {"n": "Passe de Carruagem Real", "$": 400, "q": "a", "s": "uso", "leva": 5, "faz": "passe", "c": "5 viagens entre a porta do Reino e a Torre."},
	"ban_titulo": {"n": "Título de Poupança Real", "$": 500, "q": "c", "s": "melhoria", "c": "Fica no banco: daqui a 3 dias o Aurélio devolve 600."},
	"ban_moeda": {"n": "Moeda da Sorte do Leão", "$": 500, "q": "a", "s": "amuleto", "atr": {"SOR": 5}, "p": {"moedas": 0.20}, "c": "Monstros derrubam 20% mais moedas."},
	"ban_cofre": {"n": "Cofre Pessoal", "$": 1000, "q": "a", "s": "melhoria", "c": "O cofre do banco ganha 20 vagas. Compra única."},
	"ban_bolsa": {"n": "Bolsa Funda do Banco", "$": 1500, "q": "a", "s": "melhoria", "c": "A mochila ganha 10 espaços. Compra única."},
	"ban_anel": {"n": "Anel do Tesoureiro", "$": 2500, "q": "e", "s": "anel", "atr": {"SOR": 6}, "p": {"desconto": 0.10}, "c": "Tudo nas lojas fica 10% mais barato."},
	# 9. Guilda da Íris
	"gui_contrato": {"n": "Contrato de Caça", "$": 20, "q": "c", "s": "uso", "faz": "contrato", "c": "Marca uma fera no Bosque. Vencida, paga 80 moedas. Um por dia."},
	"gui_marco": {"n": "Marco de Âmbar", "$": 25, "q": "c", "s": "uso", "faz": "marco", "c": "Crave no chão. Usado de novo, leva o Jin até ele."},
	"gui_volta": {"n": "Pergaminho de Volta", "$": 45, "q": "c", "s": "uso", "faz": "volta", "c": "Fora de luta, 3 s parado: leva à porta da Guilda."},
	"gui_diario": {"n": "Diário de Campo", "$": 60, "q": "c", "s": "chave", "p": {"pista": 1.0}, "c": "O mapa mostra aonde ir na missão ativa."},
	"gui_kit": {"n": "Kit de Acampamento", "$": 70, "q": "c", "s": "uso", "faz": "fogueira", "c": "Fogueira por 2 min: perto dela vida e mana voltam 3 vezes mais rápido."},
	"gui_guia": {"n": "Guia dos Monstros", "$": 100, "q": "c", "s": "chave", "p": {"ver_vida": 1.0}, "c": "Mostra em números a vida dos monstros."},
	"gui_cartaz": {"n": "Cartaz do Chefe", "$": 150, "q": "a", "s": "uso", "faz": "cartaz", "c": "Cristalizador e Tatu Dourado voltam na hora."},
	"gui_bronze": {"n": "Distintivo de Bronze", "$": 300, "q": "c", "s": "amuleto", "atr": {"FOR": 2, "VIT": 2}, "p": {"missao": 0.10}, "c": "Missões pagam 10% a mais."},
	"gui_prata": {"n": "Distintivo de Prata", "$": 900, "q": "a", "s": "amuleto", "atr": {"FOR": 4, "VIT": 4}, "p": {"missao": 0.20}, "c": "Missões pagam 20% a mais."},
	"gui_brasao": {"n": "Brasão de Ouro da Guilda", "$": 3500, "q": "e", "s": "amuleto", "atr": {"FOR": 3, "AGI": 3, "VIT": 3, "INT": 3, "DES": 3, "SOR": 3}, "p": {"xp_missao": 0.25}, "c": "Missões dão 25% mais experiência."},
	# 10. Coruja de Quatro Asas
	"cor_vela": {"n": "Vela da Vigília", "$": 30, "q": "c", "s": "uso", "dur": 300.0, "p": {"furtivo_noite": 0.30}, "c": "Por 5 min, à noite, os monstros só notam o Jin 30% mais perto."},
	"cor_po": {"n": "Pó de Estrela", "$": 35, "q": "c", "s": "uso", "leva": 3, "faz": "pisca", "espera": 1.0, "c": "3 piscadas: um salto para a frente, por dentro dos monstros."},
	"cor_fogo": {"n": "Pergaminho de Fogo Menor", "$": 40, "q": "c", "s": "uso", "faz": "fogo", "espera": 1.0, "c": "Lança uma bola de fogo com o dobro da força."},
	"cor_olho": {"n": "Olho de Coruja no Frasco", "$": 55, "q": "c", "s": "uso", "dur": 180.0, "p": {"ver_monstros": 1.0}, "c": "Por 3 min o mapa mostra os monstros por perto."},
	"cor_pena": {"n": "Pena de Quatro Asas", "$": 70, "q": "c", "s": "uso", "dur": 120.0, "p": {"pulo": 0.20}, "c": "Por 2 min o pulo vai 20% mais longe e desce devagar."},
	"cor_teixo": {"n": "Varinha de Teixo", "$": 180, "q": "c", "s": "varinha", "atr": {"DES": 3}, "c": "Reta, seca e obediente."},
	"cor_ampulheta": {"n": "Ampulheta de Areia Azul", "$": 300, "q": "a", "s": "uso", "dur": 120.0, "p": {"cd": 0.20}, "c": "As habilidades voltam 20% mais rápido por 2 min."},
	"cor_varinha": {"n": "Varinha de Âmbar Polido", "$": 620, "q": "a", "s": "varinha", "atr": {"DES": 5}, "p": {"guia": 1.0}, "c": "A magia vira um pouco para o alvo mais perto."},
	"cor_grimorio": {"n": "Grimório das Brasas", "$": 750, "q": "a", "s": "grimorio", "atr": {"INT": 5}, "p": {"fogo": 0.08}, "c": "Magia de fogo +8%."},
	"cor_luas": {"n": "Grimório das Quatro Luas", "$": 3000, "q": "e", "s": "grimorio", "atr": {"INT": 8, "DES": 4}, "p": {"custo": 0.15, "fogo_noite": 0.10}, "c": "Habilidades gastam 15% menos mana; à noite, magia +10%."},
}


static func da_loja(l: String) -> Array:
	var p: String = PREFIXO[l]
	return L.keys().filter(func(k): return str(k).begins_with(p))


# "FOR +3 · def +6"
# os atributos da peça com o reforço da bigorna (+1 a +5: no +5 ela vale o dobro), repartido entre eles
static func atr(k: String, m := 0) -> Dictionary:
	var a: Dictionary = L[k].get("atr", {}).duplicate()
	if m <= 0 or a.is_empty():
		return a
	var t := 0
	for i in a:
		t += int(a[i])
	var mais := maxi(m, int(round(t * 0.2 * m)))
	var ks := a.keys()
	for i in mais:
		a[ks[i % ks.size()]] = int(a[ks[i % ks.size()]]) + 1
	return a


static func numeros(k: String, m := 0) -> String:
	var s: Array = []
	var a := atr(k, m)
	if L[k].s != "uso":
		if a.size() == 6:
			s.append("+%d em tudo" % int(a.FOR) if int(a.FOR) == int(a.values().min()) else "+%d a +%d em tudo" % [int(a.values().min()), int(a.values().max())])
		else:
			for i in a:
				s.append("+%d %s" % [int(a[i]), i])
	if L[k].has("d"):
		s.append("+%d defesa" % (int(L[k].d) + int(round(int(L[k].d) * 0.2 * m))))
	return " · ".join(s)
