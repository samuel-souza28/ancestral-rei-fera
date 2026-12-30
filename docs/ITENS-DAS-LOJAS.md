# Ancestral: Rei Fera — itens de venda das lojas

Escrito em 30/12/2026, olhando o jogo da 1.4.4 (ramo `claude/godot-main`, commit 4f9fbd1).
São 10 lojas e 10 itens novos em cada uma (100 itens). Nada aqui está programado ainda.

## Quem tem loja

| Loja | Dono | Onde | O que vende hoje |
|---|---|---|---|
| Empório | Dália | Reino Nobre (duas no mapa) | nada (prateleiras vazias) |
| Padaria | Otto | Reino Nobre (duas no mapa) | nada |
| Casa das Armas | Brena | Reino Nobre | nada |
| Alquimista | Zaira | Reino Nobre | nada |
| Joalheria | Serena | Bairro nobre | nada |
| Alfaiataria | Fausto | Reino Nobre | nada |
| Bar do Magno | Magno | Reino Nobre | nada (só a jukebox) |
| Banco Real | Aurélio | Bairro nobre | nada |
| Guilda dos Aventureiros | Íris | Reino Nobre | só missões |
| Loja da Coruja | Coruja de Quatro Asas | Salão da Torre | Poção de Vida (30), Poção de Mana (25), Poção de Vigor (60) |

Ficaram de fora as oficinas (Gilma no ferreiro, Lana na madeireira e Umber no carroceiro), porque não têm loja por dentro, só a frente.

## Como os preços foram pensados

- **Moeda:** a moeda do leão, a mesma da Coruja.
- **Base do jogo hoje:** poções de 25 a 60; missões pagam de 15 a 170 (cerca de 8.800 nas 100); a Coruja paga 6 por peça comum, 20 por ambarina, 150 por épica e 500 por lendária.
- **Faixas usadas:**
  - comida, bebida e coisas de uso: 5 a 150;
  - roupa e armadura comum: 90 a 240;
  - peça ambarina: 450 a 1.500;
  - peça épica: 1.200 a 3.500 (no máximo uma por loja, para ser um objetivo).
- **Lendárias não se vendem.** Continuam só com os chefes (Besouro, Cristalizador, Dragão, Tatu de Pedra).

## Raridade (as mesmas cores da mochila)

- **Comum** (`c`): texto creme.
- **Ambarina** (`a`): texto dourado.
- **Épica** (`e`): texto roxo.

## Regras comuns

- **Comida e bebida:** só uma fazendo efeito por vez; a nova troca a anterior. Ficam juntas num espaço da mochila, como as poções (até 20).
- **Atributos:** FOR, AGI, VIT, INT, DES e SOR, os mesmos de hoje. Peças de vestir usam os espaços que já existem: elmo, armadura, manto, botas, luvas, ombreira, amuleto, anel, varinha, grimório e núcleo.
- **Defesa:** "def" é defesa física e mágica, como na Ombreira de Âmbar.
- **Amizade:** os presentes somam pontos de afinidade (hoje, Colega com 60, Amigo com 160, Próximo com 300).
- **O Jin tem 14 anos:** no bar ele só compra bebidas sem álcool.
- 🔧 marca o item que precisa de um sistema que o jogo ainda não tem.

---

## 1. Empório da Dália — "De tudo um pouco"

| # | Item (chave) | Preço | Raridade | Tipo | O que faz |
|---|---|---|---|---|---|
| 1 | Maçã Vermelha (`emp_maca`) | 5 | Comum | comida | Recupera 8% da vida em 4 s. |
| 2 | Tocha de Breu (`emp_tocha`) | 15 | Comum | uso | Acende luz em volta do Jin por 3 min (raio de 220 px). Na caverna, afasta morcegos. |
| 3 | Isca de Minhoca (`emp_isca`) | 8 | Comum | pesca | Gasta 1 por lance: o peixe morde 30% mais rápido. |
| 4 | Pote de Coleta (`emp_pote`) | 12 | Comum | captura | O próximo inseto pego vai inteiro no pote: a Coruja paga 50% a mais por ele. |
| 5 | Corda de Cânhamo (`emp_corda`) | 40 | Comum | uso 🔧 | Na caverna: depois de 3 s parado, o Jin sobe a corda e volta à boca do andar. |
| 6 | Mapa das Galerias (`emp_mapa1`) | 80 | Comum | mapa 🔧 | Mostra o 1º andar das cavernas inteiro no mapa. |
| 7 | Pá Pequena (`emp_pa`) | 90 | Comum | ferramenta 🔧 | Cava os montinhos de terra que brilham no Bosque e nas cavernas: 5 a 40 moedas ou um material. |
| 8 | Bússola de Latão (`emp_bussola`) | 120 | Comum | ferramenta 🔧 | Uma seta no canto da tela aponta para a missão marcada; na caverna, para a saída. |
| 9 | Lanterna de Âmbar (`emp_lanterna`) | 450 | Ambarina | ferramenta | Luz que não apaga enquanto está na mochila (raio de 160 px). Não apaga na água. |
| 10 | Mochila de Lona (`emp_mochila`) | 600 | Ambarina | melhoria 🔧 | Compra única: a mochila passa de 50 para 55 espaços. |

## 2. Padaria do Otto — "Pão quente toda manhã"

| # | Item (chave) | Preço | Raridade | Tipo | O que faz |
|---|---|---|---|---|---|
| 1 | Pão Quentinho (`pad_pao`) | 10 | Comum | comida | Recupera 15% da vida em 6 s. |
| 2 | Broa de Milho (`pad_broa`) | 18 | Comum | comida | Vida máxima +10% por 5 min. |
| 3 | Pão Preto de Centeio (`pad_centeio`) | 20 | Comum | comida | O Jin sofre 5% menos dano por 3 min. |
| 4 | Pão de Mel (`pad_mel`) | 25 | Comum | comida | Recupera 15% da vida e 15% da mana em 6 s. |
| 5 | Rosca de Canela (`pad_rosca`) | 30 | Comum | comida | A mana volta 30% mais rápido por 3 min. |
| 6 | Empada de Carne (`pad_empada`) | 35 | Comum | comida | FOR +3 por 5 min. |
| 7 | Torta de Frutas Vermelhas (`pad_torta`) | 45 | Comum | comida | Recupera 30% da vida em 8 s e SOR +2 por 5 min. |
| 8 | Merenda do Aventureiro (`pad_merenda`) | 60 | Comum | comida | 5 fatias. Cada uma recupera 10% da vida na hora, sem esperar a outra comida acabar. |
| 9 | Biscoito de Âmbar (`pad_biscoito`) | 90 | Ambarina | comida | Recupera 40% da vida e 40% da mana em 5 s. Um a cada 60 s. |
| 10 | Bolo Real de Três Andares (`pad_bolo`) | 400 | Épica | presente | Dado a qualquer morador: +40 de amizade com ele. |

## 3. Casa das Armas da Brena — "Lâminas e armaduras"

| # | Item (chave) | Preço | Raridade | Tipo | O que faz |
|---|---|---|---|---|---|
| 1 | Estrepes de Ferro (`arm_estrepe`) | 30 | Comum | uso | Pacote com 5. Jogado no chão: monstro que pisa fica 40% mais lento por 4 s. |
| 2 | Pedra de Amolar (`arm_amolar`) | 35 | Comum | uso | Garras e Punhos fazem 15% mais dano por 3 min. |
| 3 | Elmo de Ferro Batido (`arm_elmo`) | 140 | Comum | elmo | VIT +3, def +4. |
| 4 | Ombreira de Placas (`arm_ombreira`) | 150 | Comum | ombreira | VIT +2, def +5. |
| 5 | Luvas de Garra Reforçada (`arm_luvas`) | 160 | Comum | luvas | FOR +3. Garras fazem 8% mais dano. |
| 6 | Botas Ferradas (`arm_botas`) | 170 | Comum | botas | AGI +2, def +4. Não escorrega no gelo das slimes. |
| 7 | Couraça de Couro Fervido (`arm_couraca`) | 180 | Comum | armadura | FOR +3, def +6. |
| 8 | Elmo do Guarda Real (`arm_elmoreal`) | 520 | Ambarina | elmo | VIT +6, def +8. |
| 9 | Cota de Malha Ambarina (`arm_malha`) | 700 | Ambarina | armadura | FOR +6, def +12. |
| 10 | Couraça da Capitã (`arm_capita`) | 2.800 | Épica | armadura | FOR +8, VIT +4, def +18. O Jin sofre 8% menos dano. |

## 4. Alquimista da Zaira — "Poções, ervas e segredos"

| # | Item (chave) | Preço | Raridade | Tipo | O que faz |
|---|---|---|---|---|---|
| 1 | Chá de Raiz Amarga (`alq_cha`) | 20 | Comum | poção | Tira na hora a lentidão e o tonto. |
| 2 | Poção do Olhar Noturno (`alq_noturno`) | 40 | Comum | poção | Por 4 min o Jin enxerga no escuro em volta (raio de 260 px), à noite e na caverna. |
| 3 | Frasco de Fumaça Roxa (`alq_fumaca`) | 45 | Comum | uso | Jogado no chão: os monstros perdem o Jin de vista por 5 s. |
| 4 | Elixir do Calor (`alq_calor`) | 50 | Comum | poção | Imune ao frio e dano de gelo -30% por 3 min. |
| 5 | Bálsamo Antichama (`alq_antichama`) | 55 | Comum | poção | Dano de fogo -30% por 3 min. |
| 6 | Grande Poção de Mana (`alq_gmana`) | 75 | Ambarina | poção | Enche toda a mana em 2 s. Espera de 30 s. |
| 7 | Grande Poção de Vida (`alq_gvida`) | 90 | Ambarina | poção | Enche toda a vida em 2 s. Espera de 30 s. |
| 8 | Poção do Aprendiz (`alq_aprendiz`) | 150 | Ambarina | poção | +25% de experiência por 10 min. |
| 9 | Poção da Fera (`alq_fera`) | 220 | Ambarina | poção | Garras, Rugido, Olhar, Punhos e Pisadas gastam 25% menos mana por 2 min. |
| 10 | Lágrima de Fênix (`alq_fenix`) | 1.200 | Épica | poção 🔧 | Se o Jin desmaiar nos próximos 10 min, ele levanta na hora com metade da vida, no mesmo lugar (uma vez). |

## 5. Joalheria da Serena — "Cristais e pedras raras"

| # | Item (chave) | Preço | Raridade | Tipo | O que faz |
|---|---|---|---|---|---|
| 1 | Anel de Quartzo Fumê (`joi_quartzo`) | 200 | Comum | anel | SOR +3. |
| 2 | Anel de Ônix (`joi_onix`) | 220 | Comum | anel | FOR +3. |
| 3 | Pingente de Ágata Verde (`joi_agata`) | 240 | Comum | amuleto | VIT +3. A vida volta 10% mais rápido. |
| 4 | Pó de Diamante (`joi_po`) | 250 | Ambarina | melhoria 🔧 | Usado numa peça Comum da mochila: ela vira Ambarina. |
| 5 | Broche de Âmbar Polido (`joi_broche`) | 600 | Ambarina | amuleto | SOR +4. Pedras e cristais caem 10% mais dos monstros. |
| 6 | Anel de Água-Marinha (`joi_marinha`) | 650 | Ambarina | anel | INT +5. Mana máxima +10%. |
| 7 | Anel de Granada (`joi_granada`) | 680 | Ambarina | anel | FOR +5. Garras e Punhos +6% de dano. |
| 8 | Colar de Pérolas do Rio (`joi_perolas`) | 700 | Ambarina | amuleto | DES +5. O peixe morde 20% mais rápido. |
| 9 | Núcleo de Citrino (`joi_citrino`) | 900 | Ambarina | núcleo | VIT +4. A cada 30 s, um escudo amarelo segura um golpe. |
| 10 | Olho de Cristal Cantante (`joi_olho`) | 3.200 | Épica | amuleto | INT +8, SOR +4. À noite, os monstros raros aparecem no mapa. |

## 6. Alfaiataria do Fausto — "Roupas sob medida"

| # | Item (chave) | Preço | Raridade | Tipo | O que faz |
|---|---|---|---|---|---|
| 1 | Lenço Bordado (`alf_lenco`) | 60 | Comum | presente | Dado a qualquer morador: +20 de amizade com ele. |
| 2 | Capuz de Lã do Viajante (`alf_capuz`) | 110 | Comum | elmo | AGI +2. Frio -15%. |
| 3 | Luvas de Couro Fino (`alf_luvas`) | 120 | Comum | luvas | DES +3. |
| 4 | Botas de Camurça (`alf_botas`) | 140 | Comum | botas | AGI +3. Passos macios: os monstros só notam o Jin 15% mais perto. |
| 5 | Manto de Feltro Cinza (`alf_feltro`) | 150 | Comum | manto | AGI +3. |
| 6 | Chapéu de Abas Largas (`alf_chapeu`) | 450 | Ambarina | elmo | SOR +4. De dia, a vida volta 15% mais rápido. |
| 7 | Gibão Acolchoado (`alf_gibao`) | 480 | Ambarina | armadura | AGI +4, VIT +2, def +6. Imune ao frio. |
| 8 | Manto Encerado de Viagem (`alf_encerado`) | 520 | Ambarina | manto | AGI +5. Na água do rio o Jin anda só 10% mais devagar. |
| 9 | Capa de Gala do Baile (`alf_gala`) | 800 | Ambarina | manto | SOR +3, INT +3. Cada conversa com os moradores dá +1 de amizade a mais. |
| 10 | Manto do Corvo Noturno (`alf_corvo`) | 2.600 | Épica | manto | AGI +8, DES +4. À noite, esquiva +10%. |

## 7. Bar do Magno — "Onde a cidade se encontra"

| # | Item (chave) | Preço | Raridade | Tipo | O que faz |
|---|---|---|---|---|---|
| 1 | Bolinho de Chuva (`bar_bolinho`) | 8 | Comum | comida | Recupera 10% da vida em 3 s. |
| 2 | Chá Preto da Taverna (`bar_cha`) | 10 | Comum | bebida | +5% de experiência por 5 min. |
| 3 | Leite Quente com Mel (`bar_leite`) | 12 | Comum | bebida | Recupera 20% da mana em 5 s. |
| 4 | Suco de Frutas Vermelhas (`bar_suco`) | 15 | Comum | bebida | O suco da Lila. Recupera 20% da vida em 5 s e SOR +1 por 5 min. |
| 5 | Ponche de Laranja (`bar_ponche`) | 18 | Comum | bebida | O Jin anda e corre 10% mais rápido por 2 min. |
| 6 | Espetinho de Frango (`bar_espeto`) | 25 | Comum | comida | Garras +5% de dano por 5 min. |
| 7 | Caldo de Feijão (`bar_caldo`) | 30 | Comum | comida | Recupera 35% da vida em 8 s. |
| 8 | Mapa no Guardanapo (`bar_guardanapo`) | 60 | Comum | uso 🔧 | O Magno rabisca um boato: marca no mapa um esconderijo com 50 a 150 moedas. |
| 9 | Cesta de Piquenique (`bar_cesta`) | 120 | Ambarina | comida 🔧 | O Jin senta e come: enche toda a vida e a mana em 10 s. Para se levar um golpe. |
| 10 | Rodada para a Casa (`bar_rodada`) | 200 | Ambarina | presente 🔧 | Todos no bar ganham +10 de amizade com o Jin, e um deles conta uma pista de missão ou da caverna. |

## 8. Banco Real do Aurélio — "O tesouro do reino"

| # | Item (chave) | Preço | Raridade | Tipo | O que faz |
|---|---|---|---|---|---|
| 1 | Selo de Cera Real (`ban_selo`) | 40 | Comum | presente | Dado a um morador nobre: +20 de amizade com ele. |
| 2 | Livro-Caixa do Jin (`ban_livro`) | 80 | Comum | ferramenta 🔧 | Mostra quanto o Jin ganhou e gastou em cada dia. |
| 3 | Lupa de Avaliador (`ban_lupa`) | 150 | Comum | ferramenta | Enquanto está na mochila, a Coruja paga 25% a mais pelas peças. |
| 4 | Seguro do Aventureiro (`ban_seguro`) | 250 | Ambarina | uso 🔧 | Por 1 dia do jogo, se o Jin desmaiar, ele acorda na Torre com a vida cheia. |
| 5 | Passe de Carruagem Real (`ban_passe`) | 400 | Ambarina | uso 🔧 | 5 viagens rápidas entre a porta do Reino e a Torre. |
| 6 | Título de Poupança Real (`ban_titulo`) | 500 | Comum | poupança 🔧 | Guardado no banco: depois de 3 dias do jogo, o Aurélio devolve 600. |
| 7 | Moeda da Sorte do Leão (`ban_moeda`) | 500 | Ambarina | amuleto | SOR +5. Monstros derrubam 20% mais moedas. |
| 8 | Cofre Pessoal (`ban_cofre`) | 1.000 | Ambarina | melhoria 🔧 | Compra única: um cofre no banco que guarda até 20 itens. |
| 9 | Bolsa Funda do Banco (`ban_bolsa`) | 1.500 | Ambarina | melhoria 🔧 | Compra única: +10 espaços na mochila (soma com a Mochila de Lona). |
| 10 | Anel do Tesoureiro (`ban_anel`) | 2.500 | Épica | anel | SOR +6. Tudo nas lojas fica 10% mais barato. |

## 9. Guilda dos Aventureiros da Íris — "Trabalho para quem tem coragem"

| # | Item (chave) | Preço | Raridade | Tipo | O que faz |
|---|---|---|---|---|---|
| 1 | Contrato de Caça (`gui_contrato`) | 20 | Comum | missão 🔧 | Marca uma fera no Bosque (como a caça da Íris). Vencida, paga 80 moedas. Um por dia. |
| 2 | Marco de Âmbar (`gui_marco`) | 25 | Comum | uso 🔧 | Cravado no chão, aparece no mapa. Usado de novo, leva o Jin até ele (uma vez). |
| 3 | Pergaminho de Volta (`gui_volta`) | 45 | Comum | uso 🔧 | Fora de luta, depois de 3 s, leva o Jin para a porta da Guilda. |
| 4 | Diário de Campo (`gui_diario`) | 60 | Comum | ferramenta 🔧 | O Diário passa a mostrar no mapa a próxima pista de cada missão ativa. |
| 5 | Kit de Acampamento (`gui_kit`) | 70 | Comum | uso 🔧 | Arma uma fogueira por 2 min: perto dela vida e mana voltam 3 vezes mais rápido; à noite afasta os monstros fracos. |
| 6 | Guia dos Monstros (`gui_guia`) | 100 | Comum | ferramenta 🔧 | Com o Olhar num monstro, mostra a vida dele, a fraqueza e o que ele derruba. |
| 7 | Cartaz do Chefe (`gui_cartaz`) | 150 | Ambarina | uso | O chefe já vencido volta na hora, sem esperar os 30 min. |
| 8 | Distintivo de Bronze (`gui_bronze`) | 300 | Comum | amuleto | FOR +2, VIT +2. Missões pagam 10% a mais. |
| 9 | Distintivo de Prata (`gui_prata`) | 900 | Ambarina | amuleto | FOR +4, VIT +4. Missões pagam 20% a mais. |
| 10 | Brasão de Ouro da Guilda (`gui_brasao`) | 3.500 | Épica | amuleto | +3 em todos os atributos. Missões dão 25% mais experiência. |

## 10. Loja da Coruja de Quatro Asas — Salão da Torre

Continua com as três poções de hoje (Vida, Mana e Vigor). Os 10 itens novos são de magia:

| # | Item (chave) | Preço | Raridade | Tipo | O que faz |
|---|---|---|---|---|---|
| 1 | Vela da Vigília (`cor_vela`) | 30 | Comum | uso | Por 5 min, à noite, os monstros nascem 30% mais longe do Jin. |
| 2 | Pó de Estrela (`cor_po`) | 35 | Comum | uso | 3 piscadas: o Jin salta 160 px para a frente, atravessando monstros. |
| 3 | Pergaminho de Fogo Menor (`cor_fogo`) | 40 | Comum | uso | Lança uma bola de fogo sem gastar mana. |
| 4 | Olho de Coruja no Frasco (`cor_olho`) | 55 | Comum | uso | Por 3 min, o mapa mostra os monstros por perto. |
| 5 | Pena de Quatro Asas (`cor_pena`) | 70 | Comum | uso | Por 2 min, o pulo vai 20% mais longe e o Jin desce devagar. |
| 6 | Varinha de Teixo (`cor_teixo`) | 180 | Comum | varinha | DES +3. |
| 7 | Ampulheta de Areia Azul (`cor_ampulheta`) | 300 | Ambarina | uso | As habilidades voltam 20% mais rápido por 2 min. |
| 8 | Varinha de Âmbar Polido (`cor_varinha`) | 620 | Ambarina | varinha | DES +5. A magia puxa um pouco para o alvo mais perto (+15% de acerto). |
| 9 | Grimório das Brasas (`cor_grimorio`) | 750 | Ambarina | grimório | INT +5. Magia de fogo +8%. |
| 10 | Grimório das Quatro Luas (`cor_luas`) | 3.000 | Épica | grimório | INT +8, DES +4. Habilidades gastam 15% menos mana; à noite a magia faz +10%. |

---

## Para programar depois

- **Já cabe no jogo de hoje** (só dados e efeitos parecidos com os que existem): roupas, armaduras, anéis, amuletos, varinhas, grimórios, comidas, bebidas, poções e presentes.
- **Precisa de sistema novo** (marcados com 🔧): corda e mapa da caverna, pá e montinhos, bússola, mochila maior e cofre, poupança, seguro, passe de carruagem, marco e pergaminho de volta, contrato de caça, diário com pistas, guia dos monstros, fogueira, piquenique, rodada no bar, Lágrima de Fênix, Pó de Diamante e livro-caixa.
- **Tela de loja:** hoje só a Coruja tem (`scripts/loja_ui.gd`, aba Comprar e Vender). Os donos do Reino podem usar a mesma tela, cada um com a sua lista.
- **Ícones:** 128 x 128 px em `assets/ui/inv/it_<chave>.png`, como os de hoje. Os pedidos para o Gemini estão em `prompts-gemini-itens.md`.
