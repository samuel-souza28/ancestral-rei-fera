# Para continuar (passagem de trabalho, 21/12/2026, tarde)

Versão atual: **0.9.33** (código 42) em `export_presets.cfg` e `project.godot`.

## Torre Ancestral, 1ª etapa: teleporte e lado de fora (0.9.21, 22/12; falta o Samuel ver no celular)
Lore: "Ancestral-Rei-Fera-Feito-no-Wattpad-Gaia-corrigido.docx" (Drive). A Torre Ancestral É a torre do Júpiter: pedra cinza,
janelas redondas, cúpula de vidro no topo (laboratório), nas montanhas do norte entre as nuvens.
- Região própria no mesmo espaço do mundo: canto em (51200, 0), 4096 x 4096 (`scripts/torre.gd`, `Torre.AREA`). `main.troca_regiao`
  liga e desliga; no pico só roda `_quadro_torre`. `player.poe_area` troca os limites; `player.cam_extra` desvia a câmera.
- Terreno: `tools/gerar_torre.py` (paredões + neve + pé nas nuvens) -> `data/torre_montanha.json`, `mtn_torre.bin`, `torre_blocos.json`.
- Arte: `tools/arte_torre.py` (fontes do Gemini em `tools/torre/`: tira magenta e runas, separa a porta dupla e a porta branca),
  `tools/arte_portal.py` (círculo de pedras), `tools/fundo_torre.py` (nuvens, serras, planície). Dados em `data/torre_arte.json`.
- Mirante a oeste/noroeste (0.9.25): reino nobre do Gemini, `tools/arte_reino.py` (`tools/torre/reino*.jpg`) -> `reino.png`, `castelo*.png`, moinhos,
  `data/reino.json` (luzes). Animações em `torre.gd: _monta_reino/_move_reino` e `reino.gdshader`.
  0.9.26: rio recortado na margem com correnteza (`tools/agua_reino.py`), luzes nas janelas reais (castelo: `castelo_janelas.png`; casas: paredes
  achadas na arte), bandeiras tremulando (`castelo.gdshader`).
- Portal do Bosque em (7480, -724), 2º patamar da cordilheira norte: lugar escolhido pelo Samuel (a colina é do Júpiter e do Lobo). A arte é do Gemini (0.9.23, `tools/torre/portal.jpg`): só a versão apagada (0.9.24); a luz é toda criada: mapa `portal_luz.png` + `portal.gdshader`; `portal_atras.png` = pedras altas recortadas pelo contorno do piso (nunca cortar reto: aparecia uma linha).
- **A porta branca fica DENTRO da Torre e leva ao jardim escondido** (correção do Samuel). `batente.png`, `porta_branca.png` (10
  quadros) e `flores.png` já estão prontos para essa etapa. Falta também refazer o medalhão da Torre no mapa (cúpula, sem olho).
- Névoa densa no pé e nos lados do pico: `gerar_torre.py: bancos_no_pe` (0.9.23).
- Teste: `--torretest=pasta` (vai, sobe, porta dupla, mirante, bordas e volta): 0 erros.

## Mapa do medalhão com o Bosque inteiro (0.9.22)
`--mapafoto=pasta` fotografa o mundo de cima e `python3 tools/montar_mapa_bosque.py pasta` monta `assets/hud/worldmap.png`
(x 0..9300, y -960..4600 = `HudTop.MAPA`). Refazer sempre que o Bosque mudar. `mapa_com_cordilheiras.py` ficou só para consulta.

## Rio, lagoa e relevo novos do Bosque (aprovados na 0.9.29; rio inteiro na 0.9.30)
Quatro passagens rasas: (1512, 1480), (2900, 940), (5300, 1700), (6310, 2050). Prainhas na lagoa e em frente à árvore gigante.
Morrinho com escada em (1482, 930): pedras e degraus marrom acinzentados (`tinge`), grama das bordas com a mesma fórmula de tufos do chão, capim alto na frente (`capim`).
**Próximo passo combinado: criar os próximos morrinhos** (a encosta e a escada estão em `pintar.py`; `Forma` só faz um hoje).
- O rio é feito em 4 janelas (`JANELA=A..D`), sempre a partir de `tools/rio/originais`: `forma.py campos` -> `--groundtest=/x/algo_rio` (pasta termina em "rio") -> `pintar.py /x/algo_rio` -> `juntar.py`.
- A arte do chão (`assets/rio/chao_*`) entra na pintura do bloco (`ground_baker.gd`), sem custo por quadro. Água: `rio_agua.gdshader` + `data/rio/agua_*.bin`.
- Zona 8 = barranco (não passa, não é água). Elevação = `data/outeiro.json` + `mtn_outeiro.bin` (só níveis).
- Testes: `--riotest=pasta` (o Jin anda de verdade), `--trechofoto=pasta`. Mapa do medalhão: `--mapafoto` + `montar_mapa_bosque.py`.

## Pico da Torre: frases, apresentação e fogo (0.9.31)
- `torre.gd`: `FRASES` do mirante, tiradas do livro do Samuel (dia, tarde, noite), a cada visita. Apresentação em toda chegada pelo portal; toque pula (`hud.toque_na_cena`: o mundo roda numa SubViewport que NÃO recebe toques).
- Ignis: `fire.vazio` (bola some ao longe, sem marca), `pico_fundo.gdshader` (devolve a escuridão à paisagem) e `night_lights.pico` + `chao_pico.png` (luz do fogo só na pedra e no Jin). Teste: `--picotest=pasta`.

- Música do pico (0.9.32): `torreA.mp3` e `torreB.mp3` (Luminous Exploration, do Samuel), `SND_TORRE` em `game_audio.gd`. Teste: `--musicatest`.

## Carregamento (0.9.33)
O Samuel relatou a 0.9.32 parada em "Preparando o mundo · 0%". NÃO reproduzido no computador (nem com o motor release, poucas threads ou jogo salvo em 8 lugares): causa não confirmada.
Em 2026-12-22 ele respondeu "Ficou ótimo" à 0.9.33 (abriu). Causa original segue sem confirmação.
Agora `game.gd` carrega por etapas visíveis e anota em `user://carga.txt`; `ground_baker.gd` e `mountains.gd` nunca bloqueiam esperando `load_threaded_get`.

## Arco de habilidades só com inimigo por perto (0.9.27)
`skill_bar.gd`: aparece a 430 px de um monstro, no treino do Lobo ou com a onça atrás do Jin; some 2 s depois. Teste: `--arcotest=pasta`.

## Pronto e testado (APKs 0.9.10 a 0.9.18 já entregues)
- **Mapa de Gaia** (`scripts/mapa_mundo.gd`, dados `data/gaia.json`): aberto pelo ícone de mapa-múndi
  (`assets/hud/icone_mapa_mundi.png`) dentro do mapa do medalhão (`scripts/hud_top.gd`). Camadas, névoa,
  painel da região, medalhões rúnicos animados (`assets/mapa/icones/`), duas rosas dos ventos (norte e a do
  Jin, que aponta para o medalhão da região onde ele está). Teste: `--mundotest=pasta`.
- **Jin atrás dos troncos**: furo da copa só nas folhas (`tree_solid.gdshader`, `tree_amber_hole.gdshader`,
  máscaras `assets/amber/trunk_8..10.png`); ordem por coluna do polígono do tronco
  (`main.gd: _sort_trees_jin`). Teste automático: `--ordemtest=pasta` (0 erros em 213 posições).
- **Luz do âmbar à noite tapada pelas árvores da frente**: mapa de profundidade
  (`night_lights.gd: build_depth`, `amber_depth.gdshader`).

## Pintura em resolução cheia (0.9.20, 21/12 à noite; falta o Samuel ver no Redmi)
O Samuel APROVOU a arte da rocha da 0.9.19 (não mudar formas nem pedras). Reprovou escadas, bordas e cavernas
pequenas, e pediu nada pixelado. `tools/pintar_paredoes.py` repinta as mesmas pedras em 1:1 (como a colina): borda de
blocos com faixa de terra, escadas de lajes tortas com curva, cavernas só em paredes de 208 px ou mais (boca de 158 a 200 px).
- Arte em `assets/mountains/b_<x>_<y>.png` (512 px, canto no mundo), lista em `data/mtn_blocos.json`; `mountains.gd`
  carrega em segundo plano perto da câmera (máx. 32 blocos, 32 MB). Níveis continuam a 1 ponto = 2 px.

## Paredões esculpidos (0.9.19)
Pedido: paredões bem altos, mais patamares, frestas, nada sintético; referências Chrono Trigger, Seiken
Densetsu 3 e Sea of Stars; só pedra cinza. Os ladrilhos LPC saíram: `tools/gerar_paredoes.py` esculpe tudo ponto
a ponto (blocos facetados, gargantas, rasgos, cavernas, abismos, escadas diagonais, matacões, musgo, cipós).
- Peças em `data/mountains.json`: `norte`, `nordeste` e `leste` (uma cordilheira só, cortada em três; 5 patamares,
  paredes de 144 a 300 px), `cinza` e `corredor` (4 patamares, dá para chegar ao cume).
- A cordilheira norte sobe até y = -960 (`Mountains.TOPO`); a câmera libera isso até x 7900 e volta a 0 em 8450.
- Níveis: 1..9 topo, 11..19 parede, 20+i escada (com direção ax, ay).
- Refazer: `python3 tools/gerar_paredoes.py`; `python3 -I tools/limpar_sob_montanhas.py --originais <pasta>`
  (json do commit 037a578); worldmap.png do 037a578 + `python3 tools/mapa_com_cordilheiras.py`; importar.
- `--cordtest=pasta`: sobe e desce todas as 22 escadas, passagem leste, paredes: 0 erros. `--bordatest=pasta`: fotos.
- `tools/gerar_cordilheira.py` e `tools/forma_marrom/` são do sistema antigo (0.9.18), só para consulta.
- Ideias combináveis: cachoeira animada nas gargantas, cavernas em que se entra, Jin nos patamares 4 e 5.

## Testes (rodam com Godot 4.8 em xvfb)
`--mundotest=`, `--arvoretest=`, `--troncotest=`, `--ordemtest=`, `--bordatest=`, `--panoramatest=`, `--cordtest=`, `--mtntest=`
(todos em `scripts/*test.gd`, ligados em `main.gd`).

## APK
Receita no `LEIA-ME.md`. A keystore e a senha estão no Drive do Samuel (pasta do APK 0.9.9) e nos arquivos
do projeto do Claude (pasta `ancestral/godot/assinatura`); nunca colocar no repositório. Sempre a mesma chave,
senão o Samuel precisa desinstalar. Num contêiner novo o Godot 4.8 também pede nas configurações do editor
`export/android/java_sdk_path` (o JDK 21 do sistema serve) e uma keystore de depuração qualquer
(`export/android/debug_keystore`, só para passar na checagem). A 0.9.16, a 0.9.17 e a 0.9.18 têm o mesmo certificado da 0.9.9.

## 0.9.34 (código 43): interior da Torre Ancestral
- `scripts/interior.gd` (classe Interior, filha de `torre.gd`): salão em x=60000 e laboratório em x=64000; `torre.ativo` continua verdadeiro. Posições, colisões e falas nas tabelas `DO_SALAO` e `DO_LAB` (px da arte do Gemini).
- Entra empurrando para cima na porta dupla aberta; sai pela abertura do sul; escada <-> alçapão. Salvar dentro funciona (`Interior.sala_em`).
- Estante do nicho desliza ao ser empurrada (guardado em `user://torre.json`) e mostra a porta branca com rubi. **Falta: a porta leva ao jardim escondido.**
- Coruja de quatro asas (corpo, asas e olhos separados), criatura de musgo que pisca, livros que voam (`livro_voador.png`, 6 poses x 3 cores), lustres, caldeirão, poções, cristal, livro que vira páginas. Estantes vazias prontas para receber livros encontrados.
- Luz: `atmosphere.dentro` (1 salão, 2 laboratório). A paisagem da cúpula é a do pico, deslocada por `torre._desloc`.
- Arte: `tools/arte_interior.py` (originais em `tools/torre/interior`; Gaia no lugar da Terra no globo e no mapa).
- Teste: `--interiortest=pasta`.

## 0.9.35 (código 44): ajustes do laboratório pedidos pelo Samuel
- Alçapão refeito dentro do piso (`tools/arte_interior.py`, `alcapao`): entra pelo lado do meio da sala, borda de fora fechada; as outras três bordas são sólidas.
- Mesa menor (0,56) e centralizada no círculo de pedra.
- `tools/arte_torre_abaixo.py` (rodar DEPOIS de arte_interior.py): terraço com neve, guarda-corpo, laje, apoios, parede em fileiras e janelas de bronze em camadas de profundidade, nas proporções da arte da Torre. Sprite `torre_abaixo.png` embaixo do piso; perto da beirada da frente a câmera desce.
- Guarda-corpo traçado por cima do sprite da Torre: 7 postes na volta inteira, 8 balaústres por vão, corrimão em peça única e o topo do poste por cima dele. Não voltar a desenhar o corrimão em pedaços.

## 0.9.36 (código 45): postes do guarda-corpo encaixados
- `bloco()` em `tools/arte_torre_abaixo.py`: cada poste é um bloco preso ao círculo (raio, ângulo), gira com a curva e abraça o corrimão. Não posicionar poste por desenho plano.

## 0.9.37 (código 46): corrimão entra na face do bloco
- `guarda_corpo()`: desenho de trás para a frente (poste, trecho, neve, poste...). O trecho mais perto da câmera sai por cima da face do bloco, com o perfil do encaixe marcado. Pedido do Samuel com linhas pretas; aprovar antes de mexer.
- Luz e cores medidas no sprite: tabela `LUZ_F`/`LUZ_G` (esquerda quente e clara, direita escura e azulada). Toda peça nova da Torre deve usar `ganho(f)`/`luz(f)`.

## 0.9.38 (código 47): contorno à mão, igual ao sprite, e apoios na curva
- `traco_mao()`: linha escura só na silhueta de cada peça, com grossura variável e borda macia; arestas internas são luz + fio castanho; neve sem contorno.
- `desenha_apoio(f, k)`: apoio construído no cilindro; a base acompanha a curva.

## 0.9.39 (código 48): porta com profundidade, corrente do lustre e escada de pedra na cúpula
- `tools/arte_porta.py` (rodar depois de arte_torre.py e arte_interior.py): `porta_folhas.png` (grossura da parede, soleira e folhas; o vão é transparente), `porta_dentro.png` (o salão real, com paralaxe em `torre.gd`), `porta_brilho.png` e `porta_luz.png` (à noite: somam por cima da escuridão, por trás do Jin). `porta_dupla.png` não é mais usada.
- O Jin entra sozinho quando a porta termina de abrir (`_entrando`, `player.guia`); `_pronta` evita entrar de novo logo depois de sair; puxar o direcional para trás desiste.
- Corrente: elos do próprio lustre (`corrente.png`, `lustre_corpo.png`); na cúpula termina no florão de bronze (`APICE`).
- Alçapão: pedra nas cores medidas na escada do salão (`CIMA`, `ESP`).

## 0.9.40 (código 49): alçapão montado com os degraus do sprite do salão
- `alcapao()` em `tools/arte_interior.py` recorta pisos, espelhos e parede de `salao.jpg` (tabela `DEG`) e encaixa na perspectiva; o traço original vem junto. O degrau vai inteiro até a parede (linha preta do Samuel). `tools/traco.py` guarda o traço à mão.

## 0.9.41 (código 50): o Jin fica por cima da luz do teleporte à noite
- `portal.gdshader`: `cut` recorta a silhueta do Jin (mesmos `jin_cut*` das outras luzes) e `jin_luz` ilumina o corpo dele de baixo para cima; atrás das pedras altas o recorte desliga. O clarão em volta (`night_lights_draw`) também passa por trás dele. Teste: `--portaltest=pasta`.

## 0.9.42 (código 51): luz do Ignis e das bolas de fogo
- `fire_magic.gd`: `fagulha()` (chama na mão, ao segurar ou carregar o tiro), `luzes()` (até 5 clareiras no véu da noite: th3..th7 em `atmosphere.gdshader` e `pico_fundo.gdshader`) e `_draw_brilho()` (o fogo desenhado por cima da escuridão; atrás do Jin é recortado).
- Apagar: segurar recolhe a esfera para a mão (`torch.volta`), ela para de girar, encolhe (`torch.s`) e apaga lá. Soltar antes: volta a girar.
- Teste: `--ignistest=pasta`.

## 0.9.43 (código 52): o jardim escondido e a colina, atrás da porta branca
- `jardim.gd` (salas "jardim" e "colina" do `Interior`; tabela `Interior.SALAS`). Arte do Gemini em `tools/torre/jardim`, peças e plantio em `tools/arte_jardim.py` -> `data/jardim_arte.json`.
- A porta branca abre com a luz imensa (`_nicho`, `vai(..., cor, ida, volta)`). Flores: `brisa.gdshader` (vento e Jin) e `brisa_luz.gdshader` (pétalas acesas à noite). Água: `agua_viva.gdshader`.
- Insetos: as mesmas folhas do Bosque (insectIris, insectDiamond). A colina usa a paisagem do pico deslocada (`torre._desloc`).
- Falta: Júpiter e o Lobo de Âmbar Ancestral na colina (lugar livre no topo, perto de (1400, 760) na arte).
- Teste: `--jardimtest=pasta`.

## 0.9.44 (código 53): pedras do jardim e da colina
- As pedras pintadas no cenário também são peças na ordem do Jin (`j_p_*.png`, `Jardim._pedra`, `PEDRAS` e `PEDRA_COLINA`): ele passa por trás e bate nelas. Contornos em `tools/arte_jardim.py`.

## 0.9.45 (código 54): Júpiter e o Lobo de Âmbar no alto da colina
- Júpiter novo (Gemini, `tools/jupiter`; `tools/arte_jupiter.py` -> `assets/jup/jupiter.png`, 5 x 4 células de 306 px): `jupiter.gd` tem poses de fala, gesto, piscar e `cena` ("triste", "ajoelha", "aponta"). `TAM` = tamanho dele. A esquerda é espelhada. Vale para o Bosque também.
- Lobo: contorno limpo quadro a quadro (`tools/restaura/folhas.py` e depois `patas.py`; o modelo realesr-animevideov3.pth é baixado do GitHub do Real-ESRGAN e fica fora do repositório).
- Colina: `jardim.gd` (`troca`, `Topo`, `_personagens`): o Júpiter do Bosque é levado para lá e volta ao sair; o Lobo de lá é outra instância (`force = true`).
- Conversa do livro: `TalkUi.JUP_COLINA`, uma vez (guardada em `torre._vista.colina_conversa`); depois, as conversas de sempre.

## 0.9.46 (código 55): treino com o Lobo também na colina de Gaia
- Decisão do Samuel: o Sangue Feral pode despertar nas duas colinas. `LoboTrain.com(lobo)` troca o Lobo do treino (chamado em `jardim.gd`); lá o treino só abre à noite (`noite()`).
- Próximo: árvore de 50 passivas (Magia, Força, Agilidade, Artes Marciais, 6 pontes, 4 do Sangue Feral). Lista e prompts no documento "Árvore de Passivas do Jin" (Claude Docs). Ícones do Gemini em esferas, no estilo de `assets/hud/sk_*.png`.

## 0.9.47 (código 56): árvore das 50 passivas
- Lista, pontos (1 por nível, maestria 3) e efeitos em `scripts/passivas.gd` (`Passivas.tem(id)`; ids m1..m10, f, a, k, pontes pmf..pak, s1..s4). Salvo em `user://passivas.json`. O Júpiter por perto devolve os pontos.
- Tela em `scripts/arvore_ui.gd`, aberta em Atributos > Habilidades > Árvore de Passivas. Ícones: `tools/arvore` + `tools/arte_arvore.py` -> `assets/hud/passivas.png`.
- Teste: `--passivatest=pasta` mede cada passiva sem e com.

## 0.9.48 (código 57): molduras vivas, aro do Jin e cordões da árvore
- Cinco molduras do Gemini (`tools/arvore/molduras.jpg`) com runas entalhadas por código (`tools/arte_molduras.py` -> `assets/hud/molduras.png` e `molduras_runas.png`, 6 células de 640 px; a sexta é o aro simples do Jin, feito da faixa de ouro da moldura do Rei Fera). Runas: IGNIS, TITA, ETER, LOBO, REI FERA, JIN.
- `scripts/moldura.gdshader` (`tipo` 0 a 5): labaredas, coração de lava, asas e vento, raios da lua, sol e juba, âmbar. `forca`: dormindo 0,34; ao alcance 0,6; tocada ou aprendida 1.
- `scripts/laco.gdshader`: cordões trançados entre as passivas, com a energia do ramo; `_laco` em `arvore_ui.gd`. Ao aprender, a energia corre até a nova.
- `assets/hud/jin_medalhao.png`: retrato do Jin já redondo.
- Teste: `--molduratest=pasta`.

## 0.9.49 (código 58): abertura sem travar
- A folha e o logo não param mais: `game.gd/_boot` carrega as imagens de `data/precarga.json` em segundo plano e o Bosque é montado em partes (`main.etapas`, `main._respira()`; `torre.gd` e `interior.gd` também respiram). Nos testes (`etapas` desligado) tudo sobe de uma vez, como antes.
- Entraram imagens novas no Bosque? Refazer a lista: `godot --path . -- --precarga`.
- `--menutest=pasta` escreve ENGASGO quando um quadro da abertura passa de 50 ms.

## 0.9.50 (código 59): menu vivo
- `scripts/menu_vivo.gd` (`MenuVivo`): camadas do céu (`menu_ceu`), nuvens, paisagem com a Torre (`menu_paisagem`, máscara `paisagem_m.png`: R janelas, G água, B copas), gramado (`menu_grama`), Jin e Lobo de costas (`menu_sentado`), folhas de âmbar, pássaros, vaga-lumes e pólen.
- Arte do Gemini em `tools/menu`, recorte em `tools/arte_menu.py` (argumento: o modelo .pth, fora do repositório) -> `assets/menu/vivo`. Logo, folha e pata sem serrilhado.
- Só o logo e as palavras (`TitleEntry`). Um toque já escolhe; Novo Jogo pergunta antes de apagar o jogo salvo; tocar na paisagem solta folhas (`sopra`).
- `--menutest=pasta` fotografa cinco horas do dia; com MENUFILME=1 grava os quadros do dia passando.
- Opcional: galho de âmbar no canto de cima à esquerda (prompt 2 do Samuel não veio com a árvore).

## Ressonância do Leão, Botas de Cristal, Colar da Noite e novo despertar (0.9.72 e 0.9.73, 24/12; aprovado)
- Drops do Cristalizador (`loot.gd: DO_CRISTALIZADOR`): dois anéis, botas (+15% de passo), colar (magia à noite) e núcleo (duplicata com a vida em 50%). 12 espaços.
- Ressonância com 11 lendárias: `leao.gd` (o Jin fica no CENTRO do leão: corpo atrás, véu na frente), `onda_leao.gdshader`. Teste: 5 toques no retrato do Jin (`Loot.teste_leao`; tirar depois de aprovado).
- Conjunto da mesma cor: 11 peças épicas/lendárias -> `Loot.tema()` (cor do conjunto `cj` com mais peças); `jin_shade.gdshader: pinta_tema`, `roupa.gd: _pinta`.
- Botas: desenhadas pelo Gemini sobre as folhas do Jin (`tools/cristal/gem/`, `folhas.json` diz os quadros). `botas_gem.py` alinha, `botas_monta.py` recorta, leva aos quadros vizinhos,
  encolhe (`TAM`) e grava `cristal_botas.webp`; alfa ÍMPAR no atlas = pixel da bota velha que o material do Jin apaga (`bota_on`). Folhas de 8 quadros saem nítidas; com 16+ não.
- Luvas de âmbar ao coçar a cabeça: `arte_ambar_coca.py` (uma luva por direção que segue o braço); rodar SEMPRE depois de `arte_ambar.py`.
- Colar: por código (`arte_cristal.py: pinta_colar`). Não rodar `arte_cristal.py` sem argumento depois de `botas_monta.py`: ele regrava as botas antigas.
- Desmaio: acorda EM PÉ no tapete, de olhos fechados (`tools/arte_olhos.py`), e abre coçando a cabeça. O quadro sentado saiu.
- Faltam lendárias: elmo, armadura, manto, varinha e grimório. Teste: `--leaotest=pasta` (LUZ=night para a noite).

## 0.9.71 (código 80): Luvas e Ombreira de Âmbar, raridades, cajado e Ignis teleguiado (arte aprovada; aprovado)
- Arte: `tools/ambar_pose.py` (acha mãos, braceletes e ombreira), `ambar_pinta.py` (pinta por cima do desenho do próprio Jin), `arte_ambar.py`
  (~9 min; `pontos` refaz só os pontos de luz) -> `assets/jin/ambar_*.webp` e `data/ambar.json`. No jogo: `scripts/roupa.gd`. Cajado: `tools/arte_cajado.py`.
- Raridades (`loot.gd`: q = c, a, e, l): só as peças do Besouro são épicas ou lendárias; 25% de lendária por peça, certa no 3º Besouro sem sorte
  (`user://besouro.json`). Aura em `aura_ambar.gdshader`; luz da noite e fagulhas em `roupa.gd`.
- 3 Punhos no mesmo alvo petrificam (`monsters.gd: _pedra_*`, `petrifica.gdshader`): 3 s, 4 s lendária; chefes 1,2 / 1,8 s.
- Bola teleguiada: `fire_magic.gd: _guia`. Respiração de Combate agora cura também no nível máximo.
- Teste: `--ambartest=pasta` (RARA=e|l, LUZ=night|day): 0 erros.
- **Pedido do Samuel (24/12): Ressonância do Leão.** Com os 11 espaços (`Loot.SLOTS`) lendários: +5 em cada atributo, aura de luz e um leão ancestral
  fantasma atrás do Jin nas habilidades de ataque, cujo rugido tira vida e atordoa. Só luvas e ombreira têm versão lendária (`nl`): faltam as outras 9 peças
  e de onde caem. A arte do leão vem de prompt para o Gemini.
- Próximo: drops do Cristalizador de Gel; depois o andar dos quartos da Torre.

## 0.9.70 — caminhar e luz dos veios do Besouro de Âmbar (aprovado)
- `tools/arte_besouro.py` recorta as pernas do quadro parado e refaz caminhar (8 quadros), respiração, tonto e queda nas 8 direções: `besouro_r8/r16.png`; e a luz dos veios `assets/boss/emit_r0/r8/r16.png` (metade do tamanho, `veios.gdshader`).
- `boss.gd`: `_anda` (o quadro segue o chão andado, `PASSADA`), `_vira` (vira aos poucos e só troca de direção bem depois do meio), contorna pedras quando fica preso. Teste: `-- --besourotest=pasta` (LUZ=night).
- Nos shaders de canvas, `COLOR` no `fragment()` já vem multiplicado pela textura: usar a cor do `vertex()` (era o que escurecia o gel do chefe da caverna).
- O Jin Feral certo é o de `assets/feral/v510/` (o de `feralSk*.png`, ruivo e magro, é antigo: o Samuel reprovou). `feral.skv_tex(..., ja)` espera a folha certa carregar em vez de mostrar a antiga (entra na próxima versão).
- Próximo: drops do Besouro (Luvas de Âmbar: 3 golpes dos Punhos Escaldantes petrificam e atordoam; Ombreira de Âmbar: defesa física e mágica), as duas visíveis no Jin; arte vem do Gemini. Depois, drops do Cristalizador de Gel.

## 0.9.69 — chefe da Caverna dos Cristais (aprovado)
- `scripts/chefe_cristal.gd` (ChefeCristal, dentro de `Gelo.chefe`): boneco articulado com as peças de `assets/boss/cristal/`, cortadas das duas imagens do Samuel por `tools/arte_chefe_cristal.py` (origem em `tools/chefe/`). Nome dado pelo Samuel: Cristalizador de Gel (`NOME`).
- Só à noite: perto do poço a água treme, ele sai e salta para o chão; as slimes da caverna somem. Vencido, volta depois de 30 minutos (`VOLTA`, `user://chefe_cristal.json`).
- Golpes: pinça, martelo, leque, salto; casca a cada quarto de vida (12% do dano) e depois núcleo exposto (170%); furioso abaixo de 35%.
- Teste: `-- --chefetest=pasta`.

## 0.9.68 (código 77): o Jin desmaia com a vida em zero (aprovado)
- `scripts/desmaio.gd`: usa só as colunas 0 a 4 de `assets/feral/feral.png` (pedido do Samuel: nada da transformação), mostra "Você desmaiou" e acorda no tapete do Salão da Torre com 60% da vida. Trocar `ACORDA` quando existir o andar dos quartos. Teste: `-- --desmaiotest=pasta`.
- Próximo: chefe da caverna, mistura de slime com caranguejo (mais slime); arte no Gemini em peças, com a geleia de referência. Depois, andar dos quartos na Torre.

## 0.9.67 (código 76): fase 3 da Catarata, slimes de cristal e geleia (aprovado)
- `tools/arte_slimes_cristal.py modelo.pth` faz as duas a partir da slime de âmbar (pedido do Samuel: iguais às de âmbar, bem mais fortes) e os efeitos `assets/vfx/gelo_*`.
- `scripts/gelo.gd`: onde nascem (`NASCE`), estilhaços, onda de espinhos, espinhos do corpo, geleia que se parte em duas, lentidão (`player.frio`). `Monsters.MON_T.slimecristal/geleiacristal`: vida, força e nível (`mais`). As da clareira só depois da memória.
- Pedido do Samuel: estacas da geleia só no ataque; dóceis de dia e bravas a partir das 18h30 (`Gelo.bravo()` = 1,4); fortes como as onças (30 de vida +15% por nível, golpe 360; geleia com o dobro de vida) e sempre no nível do Jin; luz no corpo e nos poderes (`Gelo.luz`, `acende`).
- Teste: `SO=3 ... -- --cattest=pasta`. O Jin ainda não morre em nenhum lugar do jogo (vida 0 não faz nada).

## 0.9.66 (código 75): passos gravados de verdade (aprovado)
- Pacote "Character Footsteps (Dirt & Grass) – Pack 1", Nebula Audio (nebula-audio.itch.io/character-footsteps-rock-grass-pack-1): sem texto de licença; o autor respondeu nos comentários que é livre de royalties, vale em jogo comercial e o crédito é opcional. Está nos Créditos. Os WAV originais não vão para o repositório.
- `tools/sons_passos.py` corta e iguala; `GameAudio._pisa/piso/toca_passo` toca no contato do pé da animação, por piso (grama, terra, pedra, madeira, neve, água), sem repetir. Teste: `-- --passostest`.

## 0.9.65 (código 74): fase 2 da Catarata, a memória do Jin bebê na clareira (aprovado)
- `scripts/lembranca.gd` (texto em `FALAS`, lugar em `CESTO`); neve em `tools/arte_lembranca.py`. Roda uma vez, guardada em `torre._vista.lembranca`. Um toque adianta a fala. Teste dentro de `--cattest`.
- Falta: fase 3 (monstros de gelo e cristal) e fase 4 (chefe guardião).

## 0.9.64 (código 73): cristais da trilha fora da borda da montanha, com terra em volta da base (aprovado)
- Posições em `Catarata.TRILHA`; terra em `tools/arte_cristais.py` (`terra()`); `troca_arvores.py` tira as plantas de baixo deles.

## 0.9.63 (código 72): raízes com oclusão e colisão de verdade; nada nasce em cima delas (aprovado)
- `tools/raizes.py` (depois de arte_arvores.py, antes de troca_arvores.py) fatia as raízes por profundidade e marca as partes que barram; `scripts/raizes.gd` monta e confere. O nó da árvore é um contêiner com y_sort; tronco e copa ficam em `get_meta("meio")`.
- `tools/troca_arvores.py` também tira plantas e tufos de cima das raízes (Bosque e Cataratas). Teste: `-- --raiztest`.

## 0.9.62 (código 71): árvores novas no Bosque inteiro e nas Cataratas (aprovado)
- 12 artes do Gemini (tools/arvores/*.jpg) em 3/4. `tools/arte_arvores.py modelo.pth [nomes]` corta copa, tronco, base e gemas em assets/arvores; o salgueiro usa o tronco da "torta" espelhado (o dele veio lustroso).
- `tools/troca_arvores.py` refaz tudo que depende da forma: world.json (tamanho, colisão, pé), silhuetas, sombras, luz do âmbar, ninhos, pássaros, besouros, frutas, angelim. Parte de tools/arvores/antes.json.gz.
- `main.arvore(nome, t)` monta qualquer árvore; `canopy.junta` dá o furo da copa às que não são do world.json (frutíferas, pinheiros com neve das Cataratas em `Catarata.PINHEIROS`).
- Cristais das Cataratas recortados por contorno exato (tools/arte_cristais.py).

## 0.9.61 (código 70): armação da cúpula da Torre e trilhas emendadas no mapa (aprovado)
- `mapa_hex.py: torre` cúpula com 8 nervuras e 3 anéis de latão, ameias e hexágonos por cima; `linhas` junta trilhas que se encontram (todas as bordas, depois todos os miolos).

## 0.9.60 (código 69): relevo em planta no mapa do medalhão (aprovado)
- O Samuel aprovou o estilo do Salão, da Caverna e do Jardim (não mexer). Regra: no mapa nunca aparece face de paredão (3/4); o relevo desce para todos os lados.
- `mapa_hex.py`: `andares` (patamares fechados e encaixados -> altura), `serra` (cristas e vales), `altitude` (cor pela altura), `curvas` (curvas de nível). Bosque, Torre, Catarata e Colina.

## 0.9.59 (código 68): mapa do medalhão em hexágonos + satélite (aprovado)
- Pedido do Samuel: nada de árvore, pedra ou móvel desenhado; mapa de verdade, hexagonal como o Mapa de Gaia, misturado com satélite. Vale para os 8 lugares.
- `tools/mapa_hex.py [nomes]` faz todos os `assets/hud/mapas/*.webp` (usa funções de `mapa_de_cima.py` e `mapa_de_dentro.py`; as imagens daqueles dois ficaram só de base).
- No jogo (`mapa_lugar.gd`): `hex` em LUGARES = raio do hexágono na unidade do mapa (igual ao da ferramenta), hexágono do Jin aceso, medalhões do Mapa de Gaia (3º item da marca).

## 0.9.58 (código 67): mapas literalmente vistos de cima, plantas das salas e cartões que rolam (aprovado)
- Decisão do Samuel: tudo visto de cima (estilo satélite, com a nossa arte), nunca de frente. Fechados = planta baixa (paredes grossas, fundo escuro, luzes quentes).
- `tools/mapa_de_cima.py`: encosta de pedras no lugar da parede de frente, copas irregulares, frutíferas, grutas, degraus, ponte, tronco e samambaia de cima.
- `tools/mapa_de_dentro.py [salao lab jardim colina caverna]`: deita o piso da pintura da sala (cy, ky em `S`, os mesmos de `MapaLugar.LUGARES[..].sala`; mudar nos dois).
- `MapaLugar.no_mapa` leva um ponto do mundo para o mapa; no salão a escada é presa à curva da parede. `main.onde_jin().lugar` agora é a própria sala.
- `scripts/rolagem.gd` (Rolagem): área que rola com o dedo nos cartões do tempo e do Mapa de Gaia; os cartões nunca passam da tela.

## 0.9.57 (código 66): mapa do medalhão visto de cima e posição exata do Jin (aprovado)
- `scripts/mapa_lugar.gd` + `.gdshader`: mapa do lugar em que o Jin está (Bosque, Torre, Catarata), tela cheia, arrastar/pinça/dois toques, mira, bússola, tempo, ícone de Gaia.
  Imagens `assets/hud/mapas/*.webp` (import com perda 0.9 e mipmaps; `_p` = pequena enquanto a grande carrega), feitas por `tools/mapa_de_cima.py bosque|torre|catarata`.
  Antes do Bosque: `godot -- --chaofoto=/tmp/chao`. Refazer quando o cenário mudar. `worldmap.png`, `HudTop.MAPA`, `montar_mapa_bosque.py` e `mapa_com_cordilheiras.py` ficaram só para histórico.
- `main.onde_jin()`: única fonte de onde ele está (lugar, ponto, região, lat/lon), lida na hora pelos dois mapas. Dentro da Torre e da caverna o ponto é o prédio / a boca da caverna.
- Mapa de Gaia: retrato no ponto exato, "o Jin está aqui" só na região real, névoa some no que ele visitou (`torre._vista`), distância contada a partir dele.
- Lugar novo no jogo: entrada em `MapaLugar.LUGARES`, `main.REGIOES` e `onde_jin`. Teste: `--mundotest=pasta`.

## 0.9.56 (código 65): cortina d'água na boca da caverna e regato até o lago
- Riscos do Samuel em `CORTINA` e `REGATO` (`tools/arte_catarata_chao.py`, `regato()`); pintura e movimento da água de dentro da caverna (`agua_corrente.gdshader`, `esc` = tamanho do ruído em pedaços pequenos).
- `scripts/catarata.gd`: `_monta_regato`, `_passa_agua` (o Jin passa por trás da cortina em y < 620; `corpo` abre a água em volta dele; respingo e som ao cruzar; ondinhas no regato). A entrada da caverna agora é em y < 606.
- `boca()`: da pedra para a terra e o capim esfumada (sem pontilhado, pedido do Samuel), com leito de lajes por baixo do regato.
- Queda de dentro da caverna: `caverna_agua.png` só com água.

## 0.9.55 (código 64): nada das plantas pintadas; viga da ponte
- O gramado vai até o pé do paredão (`PE_E`, `PE_D`); rochas e cristais do pé são peça por cima dele (`catarata_rochas.png`, `ROCHAS`). `limpa()` tira folhas, flores e capim da pintura; `seca()` tira o capim de cima de cada pedra e refaz o contorno. No lugar entram samambaias, moitas, tufos e flores nossas.
- Viga da ponte: em `ponte()`, feita com a madeira das próprias tábuas; acaba em diagonal na beira da terra à esquerda (`esq`) e num corte leve onde começa a terra, à direita (`VD`), como o Samuel marcou.
- Rode sempre a sequência inteira: arte_catarata, molde, --catchao, monta.

## 0.9.54 (código 63): ponte de tábuas, água limpa, pedras paradas
- `catarata_agua.png` só tem água (pedras, ponte, margens e samambaia apagadas); as pedras voltam paradas em `catarata_leito.png`. Nada que não seja água pode ficar na textura que corre.
- `catarata_ponte.png`: peça própria (`ponte()` em `tools/arte_catarata_chao.py`), tábuas inteiras nas pontas e pregos. Ordem: água -17, leito -16, chão -15, ponte -14.
- Tufo e planta só nascem com o pé inteiro na terra.

## 0.9.53 (código 62): chão do Bosque na Catarata, pedras sólidas, poças vivas
- Chão: `python3 tools/arte_catarata.py <pth>`, depois `tools/arte_catarata_chao.py molde`, `godot -- --catchao=/tmp/catchao` (mesmo `ground_paint.gdshader` do Bosque, com o bioma tirado da pintura) e `tools/arte_catarata_chao.py monta` -> `catarata_chao.png`, pedras `catarata_r*.png`, `p_rocha_c.png`, `data/catarata_capim.json`. Sempre nessa ordem: `monta` escurece o verde de `catarata.png`.
- Capim alto: segunda `TallGrass` (`arquivo`, tamanho por tufo `e`); plantas por `main._make_plant`.
- Pedras da pintura com colisão e ordem (`PEDRAS` no script de arte, `BAIXAS` na caverna); tronco em seis fatias (`TRONCO`).
- Poças: `agua_corrente.gdshader` com `ondas`; `_poe_ondas` solta um anel por passo e pinga do teto; passo molhado em `game_audio.na_poca`.
- Teste: `SO=2 --cattest=pasta` empurra o Jin contra cada pedra.

## 0.9.52 (código 61): Catarata de Cristal, fase 1 (cenário, caverna, trilha, música)
- Arte do Gemini em `tools/catarata/`; `tools/arte_catarata.py <modelo .pth fora do repositório>` gera `assets/catarata/*` e `data/catarata_arte.json`.
- `scripts/catarata.gd`: trilha de cristais no Bosque (beira do lago, vão a SE, saída em x ~9040), sala `catarata` (margem, ponte, clareira, boca da caverna) e sala `caverna`; panorâmica na primeira visita; polígonos de onde se anda em `MARGEM/PONTE/CLAREIRA/CHAO`.
- Água: `agua_corrente.gdshader` (mapa de fluxo). Brilho: `_brilho_sala`/`_brilho_trilha`; cristais atrás do Jin usam `cristal_luz.gdshader` (recortado pela silhueta). `fire.luz_fixa` = cristais que abrem a escuridão (força negativa = borda macia em `atmosphere.gdshader`).
- Música: `catarataA/B.mp3` (Crystal Falls, do Samuel), alternadas como na Torre; `--musicatest` cobre as duas.
- Teste: `--cattest=pasta` (`SO=1` pula o Bosque; `CINE=1/2` som/quadros do vídeo).
- Próximas fases: 2 memória do Jin bebê na clareira (texto aprovado antes pelo Samuel; `p_cesto.png` já pronto), 3 monstros de gelo e cristal, 4 chefe guardião.

## 0.9.51 (código 60): chão parado, capim ao vento, menu leve e na hora do jogo
- A cena do menu não anda mais. O capim são faixas de fios (`capim_0..2.png` + `data/menu_capim.json`, cor tirada do chão) presas pelo pé; só as pontas dobram, em ondas (`menu_grama.gdshader`, `capim = true`).
- Leve: o menu antigo rodava a uns 8 quadros por segundo no celular do Samuel (ruído calculado ponto a ponto). Agora o céu é por vértices, estrelas e lua são imagens, o ruído vem pronto (`ruido.png`) e água, copas e névoa são pedaços. A cena é desenhada em `_vivo_vp` a 80% e diminui sozinha (`_mede_vivo`).
- Com o menu aberto, as telas internas do Bosque param (`game._world_on`, `_paradas`).
- Hora: `MenuVivo.hora_do_jogo()` lê `main.solar` (nascer, pôr, hora do bioma das Opções). `fixa = true` só nos testes. MENUBENCH=1 no `--menutest` mede o quadro.

## 0.9.74 e 0.9.75 — loja da coruja, moedas e poções (aprovado)
- `scripts/loja_ui.gd` (Comprar/Vender, dentro da tela da mochila, modo "loja"), `scripts/pocoes.gd` (efeitos), `scripts/pocao_bar.gd` (botões em cima do analógico), moedas e venda em `scripts/loot.gd` (`derrama`, `do_monstro`, `ganha`, `paga`, `vende`), salvas em `user://moedas.json`.
- Valores provisórios: vida 30, mana 25, vigor 60; a coruja paga 6 comum, 20 ambarina, 150 épica, 500 lendária e 40% da poção. Besouro 150 + 3/nível, Cristalizador 220 + 4/nível.
- Vigor = 20 s com +25% de velocidade e dano (não há barra de vigor; talvez num modo difícil).
- Ícones: `tools/arte_loja.py`. Teste: `--lojatest=pasta` (LUZ=night para a noite).
- 0.9.75: a moeda gira de verdade: vídeo do Gemini `tools/loja/moeda_giro.mp4` -> `tools/arte_moeda.py` -> `moeda_giro.png` (32 quadros de mesmo ângulo) e `moeda_giro_p.png` (luz da noite); `Loot.giro`, `InvUi.moeda`.

## 0.9.76 — A Prova do Dragão, na colina de Gaia (aguardando aprovação)
- `scripts/dragao.gd` (cena e luta), `scripts/filme.gd` (quadros webp abertos em segundo plano), `tools/arte_dragao.py` (vídeos do Gemini -> `data/dragao.bin/json`, folhas de voo, chama, escama). Arte original em `tools/dragao/`.
- Botão "A Prova do Dragão" perto do Júpiter, com o Sangue Feral desperto. Voo pelo Reino Nobre -> beirada -> conversa -> 8 golpes (garra: pular a onda; sopro: sair da faixa; vento: correr contra) -> chama âmbar -> primeiro golpe fere -> respeito -> 5 escamas -> vai embora. Ninguém vence nem perde: com pouca vida o Júpiter levanta o Jin.
- As escamas ficam em `torre._vista["escamas_dragao"]`. Falta: ícones e efeitos das 5 peças lendárias (elmo, armadura, manto, varinha, grimório) e entregá-las a quem já tem a marca.
- Medalhão vai para o canto durante a prova. Saiu o atalho de teste dos 5 toques no retrato (`Loot.teste_leao` continua só para os testes).
- Teste: `--dragaotest=pasta` (LUZ=night para a noite).
- APK: depois de exportar, rodar `python3 tools/apk_enxuga.py build/X.apk <keystore> <arquivo da senha> reifera` (comprime sem perda as folhas ETC2 do Jin parado, -51 MB; o envio aceita até 400 MB).

## 0.9.77 — O voo do Dragão e as cinco peças lendárias (aguardando aprovação)
- Voo articulado (asas, pescoço e cauda em malha): `tools/arte_dragao_voo.py` -> `assets/dragao/ar.png`, `data/dragao_ar.json`; `dragao.gd: _articula/_decola/_pouso`. Asas completas, garra inteira e patas sem sombra.
- As escamas viram cinco peças só lendárias (`Loot.DO_DRAGAO`, `cj` "dragao", tema 4 = vermelho): cachecol (no lugar do elmo; esquiva +8%), peitoral (−15% dano), manto (mana +40%), varinha (fogo +25%), grimório (−20% de mana).
  Quem já tinha as escamas (0.9.76) recebe as peças ao entrar na colina (`_vista["pecas_dragao"]`).
- Cachecol no Jin: `tools/arte_cachecol.py` (volta do pescoço, atlas + âncoras em `data/dragao_jin.json`) e `scripts/cachecol.gd` (as pontas são pano simulado: vento, corrida, golpe das asas do dragão).
- Falta: o peitoral no corpo do Jin (Gemini pinta por cima das folhas do Jin, como nas botas).
- Teste: `--fogotest=pasta`. Depois de exportar, rodar `tools/apk_enxuga.py` (o envio aceita até 400 MiB).

## 0.9.78 — Peitoral do Dragão no corpo do Jin, por código (aguardando aprovação)
- O Samuel preferiu por código (como luvas e ombreira), não pelo Gemini. `tools/arte_peitoral.py` -> `assets/jin/dragao_peitoral.webp`, `data/dragao_peitoral.json` (~2,5 min): acha o tronco em cada quadro (gola, fivela, braços), dá a volta nele como cilindro e talha escamas, placas, veios, gema e frisos. A túnica azul vira pano vinho.
- Desmaio (`feral.png`): gola e fivela marcadas à mão na tabela `CAI`. Modos: `seg`, `perto`, `todas`.
- Conferência: restos de azul e saltos entre quadros (4 de 1708, todos em cast_idle, sob o cajado). Aura do peitoral a 55% e, no tom 3, só brasa e gema brilham (`aura_ambar.gdshader`).
- **0.9.78 NÃO aprovada** (24/12): o Samuel circulou defeitos do peitoral (decote, cavas, couro escuro do flanco que parece buraco, restos cinza). Novo caminho: manequim de cores feito pelo Gemini sobre as poses do Jin; começar pelo PARADO, depois andar, correr, pulo.
  Folhas enviadas em `tools/manequim/manequim-parado-1.png` (quadro 0) e `-2.png` (quadro 56): 4x2 células de 512 = 256 px da folha em 2x, direções 4 5 6 7 / 0 1 2 3, recorte centrado em (meio do contorno, pé - 116).
- 24/12, 16h19: o Samuel mandou parar o peitoral por código (`tools/peitoral_manequim.py`, encaixe do manequim ~98%) e quer que o GEMINI pinte o peitoral. Enviadas `tools/manequim/jin-parado-1.png` (direções 4 5 / 6 7) e `-2.png` (0 1 / 2 3): 2x2 células de 1024 = 256 px da folha em 4x, recorte centrado em (meio do contorno, pé - 116). Depois: recortar o peitoral com as máscaras do manequim e levar para os 120 quadros com `quadro()`.
- 24/12: o Gemini devolveu o peitoral pintado no Jin em pé (`tools/manequim/peitoral-parado-1.jpg`, `-2.jpg`), ótimo. `tools/peitoral_gemini.py` encaixa (ECC ~0,98), recorta com o manequim e veste. Coçando a cabeça tem partes que o braço escondia: pedidas ao Gemini as folhas `jin-cabeca-1.png` e `-2.png` (quadro 56, mesmo formato 2x2).


## 0.9.79 — Sem sprite de peitoral no corpo do Jin (aguardando aprovação)
- 24/12: o Samuel REPROVOU todas as versões do peitoral vestido (por código, Gemini com emenda e Gemini sem os braços) e mandou RETIRAR o sprite do jogo. O Peitoral do Dragão fica só como ícone e equipamento (`peitoralfogo`: -15% de dano). Não desenhar de novo sem ele pedir.
- Defeito antigo (desde a 0.9.75) corrigido: a sorte do Besouro e o "chefe vencido" (`boss.gd: SAVE`) gravavam no mesmo `besouro.json`. A sorte agora fica em `besouro_sorte.json`, limitada a 0..2. Teste no `--ambartest`.
- `--leaotest` de dia usa a hora real: ao anoitecer o "Colar: magia" acusa valor entre 1.0 e 1.25; não é defeito.
- `Roupa.PECAS` não tem mais "peitoral"; saíram `dragao_peitoral.webp/.json`. O cachecol, as luvas, a ombreira, as botas e o colar continuam aparecendo. Ferramentas e artes guardadas fora do repositório, em `/home/claude/guardado-peitoral`.

## 0.9.80 — Cachecol do Dragão de fogo (substituído pela 0.9.81)
- Volta do pescoço DESENHADA em cima do pescoço, quadro a quadro (`tools/cachecol_pescoco.py`): `LIN` = beirada de cima (anda com o queixo) e de baixo (anda com o tronco), traçadas à mão por direção. Colar uma imagem pronta (Gemini ou 3D, `tools/cachecol3d.py`) foi REPROVADO: ficava estranho de lado e correndo. SEM garra (pedido do Samuel).
- `tools/arte_cachecol.py`: atlas de todas as animações; `beirada()` = contorno escuro contínuo onde a cabeça encosta no pano (ajuste fino marcado por ele); `rosto()`, `topos()`, `base_de()` seguem queixo e tronco; `tools/dragao/pescoco_parado.json` = tronco medido no parado. Jin caído não tem cachecol. A ponta é `cachecol3d.tira()`.
- `scripts/cachecol.gd`: pontas longas com física de pano, chamas baixas (`cachecol_chama.gdshader`), brasas e cinzas. `cachecol_pano.gdshader` = material do Jin + brasa nos veios + consumo (`vida`).
- Desmaio com o cachecol: fase nova "apaga" (1,75 s, o Jin DE PÉ, o pano queima da franja ao pescoço e vira cinza), depois cai; em "acorda" (de pé) volta numa labareda mansa (`cachecol_labareda.gdshader`). Sem o cachecol, nada muda.
- Filmar: `--cachetest=pasta` com `--fixed-fps 24` (CURTO=1 para poucas direções). O ícone da mochila ainda tem a garra.
- `--chefetest` com o cachecol vestido pode acusar "pinça acerta": é a esquiva de +8%.

## Histórico (24/12, noite) — ajustes finos do cachecol, depois da 0.9.80
- O Samuel riscou as folhas 1 a 4 (`/home/claude/marcas/m1..m4.jpg`). Riscos aplicados em `cachecol_pescoco.RISCO` (beirada de cima por direção, uma linha só; a cabeça não corta mais o pano em parado/andar/correr/magia: `livre` em `arte_cachecol.pinta`).
- Esperando os riscos dele nas imagens SEM cachecol: idle_1 (0 e 56), idle_5 (56), pulo (d 5,6,7,1,2,3, quadro d*4+1) e habilidades do Feral. Geometria para ler os riscos: `/home/claude/marcas/geometria.json` (escala s, cordão L no centro x e 52% da altura; imagens individuais têm 100 px de título em cima).
- O atlas do jogo ainda NÃO foi refeito com isso; falta rodar `python3 tools/arte_cachecol.py`, testar e gerar a 0.9.81.

## 0.9.81 (code 90): Labareda do Dragão, a aura em forma de cachecol (APROVADO em 25/12)

- Samuel decidiu: o cachecol é uma AURA transparente de fogo e luz em forma de cachecol, por código e efeitos (não quis a pintura cheia do Gemini; ela está em `/home/claude/marcas/fogo-pintado`).
- `scripts/cachecol_fogo.gdshader`: véu macio, 4 fios de luz que se cruzam e correm, bordas de chama, halo no pescoço. Vale para a volta (`ponta=false`) e para as duas pontas (`ponta=true`). Na duplicata de cristal a chama é gelada (tema 2).
- `tools/cachecol_fogo.py` gera o caminho por direção (`cachecol_fogo_volta.png`: u, altura, halo, força), a partir dos riscos dele (`VOLTA`), um pouco maior que eles. `tools/arte_cachecol.py` gera o recorte por quadro: cabelo, juba, ombreira, mãos e rosto sempre na frente. `data/dragao_jin.json` ganhou "anel" (âncora, direção, escala).
- Não usa mais: pano pintado (`cachecol_pano.gdshader`, `cachecol_ponta.png`).
- Ícone: MEDALHÃO de ouro velho com a escama do dragão esculpida (arte do Samuel, `tools/dragao/medalhao.png`, recorte em `tools/arte_medalhao.py`). Ao equipar, a Labareda acende no pescoço.
- Nome novo: **Labareda do Dragão** (chave no save continua `cachecolfogo`). +9 AGI, esquiva +8%, aquece o Jin.
- Dano dos monstros de gelo -30% (`Loot.ANTIGELO`, em `Levels.dmg_in`).
- `Loot.aquecido()`: hoje tira a lentidão de gelo (`player.frio`) e a aura acende (`Cachecol.calor`). Dias de geada/temperatura baixa e congelamento total AINDA NÃO EXISTEM no jogo: quando forem criados, têm que perguntar `Loot.aquecido()`. O clima real já traz a temperatura (`Weather.extra.temp`) e os códigos de neve.

## Reino Nobre a pé: plano (25/12)
- Pedido do Samuel: casas simples, de ricos, mansões, lojas, ferreiro, oficinas, guilda, peças de estrada e rua de paralelepípedo. **Chão (gramado, terra, bordas) por código**; plantas com os sprites que o jogo já tem. É um kit para reaproveitar nas outras cidades (Uz, Thorium...).
- As imagens vêm do Gemini (fundo magenta), com 13 pedidos numa página publicada (fonte em /home/claude/envio/reino/index.html) e a folha de estilo `tools/reino_nobre/folha_de_estilo.png` (Jin = régua; porta = 1,3 Jin = ~150 px do mundo).
- Mesma cidade vista do mirante: muralha redonda, castelo no morro do centro (só por fora), rio a leste com ponte, portão ao sul. Praça da fonte, lojas a oeste, oficinas e ferreiro a leste, bairro nobre em volta do castelo, casas simples junto da muralha.
- Do livro: torres douradas, bar da cidade (Lila e Bartolomeu), túneis de esgoto que saem no fosso, Guarda Real, rei Saul, Nebu, Cavaleiros de Ébano; rei David meio homem, meio leão (estátua da praça).
- Pedido dele: cada residência e edifício também em outras posições: frente, de lado, diagonal e de costas (4 imagens; o espelho por código dá 6 direções). Os pedidos já estão na página.
- Falta decidir com ele: como o Jin chega lá.

## 0.9.85 (code 94): Redemoinho de fogo na chegada e na despedida (25/12, APROVADA, com ajustes finos do Dragão para depois)
- Pedido do Samuel: o Dragão surge de um redemoinho de fogo que gira (como um spawn) e some do mesmo jeito no final. O voo de longe e o pular a chegada com um toque saíram (era o que fazia ele brotar do nada).
- `tools/arte_vortice.py` -> `data/vortice.bin/json`: partículas em 3D com o fogo de `fogo_real`; folha com chamas de trás (em cima) e da frente (embaixo). Tocado por um segundo `Filme` (`vort`), relógio `_gv`.
- Chegada ("chega") e despedida ("parte") usam só o v6, sem emenda (na despedida, ao contrário). Filme novo "levanta": sai da reverência antes de decolar.
- O golpe das bolas de fogo saiu: ele entortava a cabeça e o pescoço por código (cena "varre"), e o Samuel reprovou. Sopro só com o vídeo (v3). NÃO voltar a deformar o dragão por código.
- Luz da noite: a ponta das asas abaixo da beirada, dos lados da colina, agora também é iluminada (`COLINA`).
- O vídeo do Dragão passando ao fundo não é mais necessário para a chegada; só serviria para a rasante, que ainda usa `voo_lado.png`.

## 0.9.84 (code 93): Dragão só em vídeo, contínuo (25/12, substituída pela 0.9.85)
- O Samuel gostou do conceito da 0.9.83, mas achou travado e com trocas estranhas. Causas: 1 em cada 4 quadros do vídeo era pulado; no ar o corpo alternava entre boneco articulado e vídeo; parado rodava a 11 quadros/s.
- `tools/arte_dragao_filmes.py` monta cada ação como um filme contínuo (lista de imagem + lugar, 30 quadros/s, todos os quadros), com intermediários de fluxo óptico nas emendas. Todo golpe começa e termina na pose A (idle 0). Decolagem = pouso do v6 ao contrário; voo parado = ciclo de asas do v4 (209-239). Entrada antiga: /home/claude/marcas/d983 (variável ANT).
- `tools/confere_filmes.py` mede o salto entre quadros vizinhos: rodar depois de mexer.
- `scripts/filme.gd`: abre ~14 quadros à frente e nunca pula; se atrasar, `falta` para o relógio do golpe (até 0,5 s). Duas texturas por tamanho, escreve na que não está na tela.
- O boneco articulado (ar.png, dragao_ar.json, `_articula`) saiu do jogo.
- Falta: vídeo novo do Dragão passando ao fundo da direita (embaixo) para a esquerda (em cima); imagem inicial e prompt já enviados. Entra no lugar do voo desenhado (`_voo`, estado "voo") e talvez da rasante.

## 0.9.83 (code 92): Dragão com os vídeos do Samuel e fogo de verdade (25/12, substituída)
- 4 vídeos do Gemini em `tools/dragao/v3..v6.mp4`; `tools/arte_dragao_fogo.py` tira o azul e o fogo de desenho e grava as cenas `fogo_c` (sopro na colina), `fogo_v` (sopro voando) e `chega` (vem de longe e agarra a beirada; também usada em todo pouso da luta). `ver` = só a prévia em /tmp/o.png.
- `tools/fogo_real.py`: o fogo é uma simulação de partículas (cores de fogo quente), nasce no mesmo ponto da boca do vídeo e cobre SEMPRE a mesma área do fogo original (`corpo`), para o dragão nunca ter corte ou mordida. A folha tem sobra dos lados e embaixo (OX, OY) para o fogo acabar sozinho.
- O vídeo da colina tem o dragão maior no quadro: escala 0,88 e deslocamento (-64,5, -39), em `_do_video` e em `qc`.
- O forno pesa na memória: os quadros vão poucos por vez (`aos_poucos`). Leva uns 8 min.
- Para caber em 400 MB, 6 cenários grandes (catarata, caverna, salão, jardim, paisagem, torre abaixo) são importados com perda 0,95 (diferença invisível). Jin e animais continuam sem perda.

## 0.9.82 (code 91): Dragão mais vivo e com ataques novos (25/12, substituída)

- Pedido dele (vídeo): voo "meio estático", sombra preta em alguns quadros, cabeça varrendo com o fogo e mais ataques.
- Sombra preta = à noite o corpo articulado perdia a luz perto da beirada, e na troca de pose a imagem antiga (`filme.velha`) ficava sem luz. Agora as duas recebem (`night_lights_draw`).
- Voo: `_dobra` (pescoço, cabeça, cauda e patas) e `_vive` (inclina para onde vai); chegada em curva, sem sair da tela.
- Cena "varre" (59 quadros, `tools/arte_dragao_vira.py`): cabeça da esquerda à direita; o lado direito é o pescoço espelhado sobre o corpo. Rodar de novo se `arte_dragao.py` refizer o bin. A boca de cada quadro está em `cenas.varre.boca`.
- 12 golpes (`ORDEM`): garra, sopro, bolas, vento, chuva, alto (sopro voando), varre (sopro com ida e volta), rasante (duas passadas).
- O botão TREINAR some durante a prova. Teste curto: `SO=1,6 --dragaotest=pasta` filma só esses golpes.

## Próximos passos combinados (25/12)

1. Vídeos do Gemini do dragão soprando fogo (na colina e voando, fundo azul puro; imagens iniciais em `/home/claude/envio/video-*.png`): recortar, colocar no jogo e fazer o jato do vídeo queimar o chão e ferir o Jin.
   Também um vídeo da chegada: vem pequeno de longe e pousa na colina (`video-3-*.png`, começo e fim).
2. Depois: **Reino Nobre** COMPLETO, a pé (pedido do Samuel; ainda não se entra no castelo). A programação ele quer conversar antes.

### Reino Nobre: primeiras folhas (25/12)
- Folhas do Samuel em `tools/reino_nobre/*.jpg`. `tools/arte_reino_pecas.py [folha]` recorta em `assets/reino/<família>_<peça>_<posição>.webp` (2 px por px de mundo, tamanhos em `data/reino_pecas.json`); `tools/arte_reino_chao.py` faz `rua.webp` e `terra.webp` sem emenda. `tools/reino_nobre/cena_teste.py` monta a prova parada (/tmp/cena.jpg): escala da porta com o Jin conferida.
- Já temos: casas (4 posições + frente_b), ricos (4), mansões (frente, lado, diagonal), lojas (4), equip (frente, diagonal). Faltam: mansoes_costas, equip_lado, equip_costas e os conjuntos 8 a 13. Ao chegar família nova, pôr nomes em NOM e escala em ESC (porta = 150 de mundo).
- Achado: prédio ao sul da rua tapa ~675 de mundo para cima; recuar da rua ou deixar translúcido quando o Jin passa atrás. `casas_telha_lado`, `ricos_azul_lado` e `ricos_dourada_lado` vieram com o telhado na mesma direção da frente; servem como parede lateral sem porta.

## 0.9.92 (código 101): prédios novos do Samuel, luz janela por janela e música da noite (APROVADA em 25/12; inclui 0.9.86 a 0.9.91)
- Artes `tools/reino_nobre/predio_07..18.jpg`. Ordem: `reino_predios.py <guias>` -> `reino_predios_arte.py <guias>` (alinha cada prédio, mantém a proporção da arte, `FAT` iguala as portas) -> `reino_luz.py` -> `reino_mapa.py` -> `reino_importa.py`. Só frente e `_lado` (empena para a rua); `arte_reino_luz.py` ficou para trás.
- `data/reino_predios.json`: por prédio, `luz` (recorte de cada janela), `fumo`, `portas` (x e largura, para entrar depois) e `pe` (altura da parede acima da escada: fila de profundidade, sombra e colisão usam). Na cidade: `_janelas_de()`, `luz()`; cada janela acende na sua hora, 20% ficam apagadas, some atrás de copa e enfraquece com o Jin na frente. Lampião com vidro e chama (`luz/praca_poste.webp`). Tochas nas torres da muralha e do castelo.
- Música da cidade à noite: `reinoNoiteA/B.mp3` (Moonlit Medieval Lullaby). `reinotest` SO=placa confere a troca.
- APK: wolves, leao e passivas com perda 0,95.

## 0.9.91 (código 100): portão e muro reto do Samuel em tamanho real (aprovada junto com a 0.9.92; inclui 0.9.86 a 0.9.90)
- `arte_muro_6.jpg` (folha 6) -> `muro_portao`, `muro_reta`, `muro_reta_p`, `muro_torre_lisa`.
- Pedido dele: os EDIFÍCIOS estavam cada um numa câmera; refazer todos em top-down igual à muralha. `tools/reino_3d.py` (modelo, F = 0,42), `tools/reino_predios.py <pasta>` (26 prédios e castelo em desenho, 12 folhas `guia-07` a `guia-18`, encaixe em `tools/reino_nobre/predios.json`, marca de cada prédio em /tmp/marca_pNN.png), `tools/reino_desenho.py <saida>` (planta da cidade com os desenhos, sem mexer no jogo; já troca diagonal por `_lado`, põe templo em 6300 e banco em 9700). Nada de quina nem de costas. Quando as artes chegarem: alinhar como `reino_encaixa.py`, cortar pela marca, 2 px por px de mundo, e levar para `reino_mapa.py` as trocas de `reino_desenho.py`. Refazer também as luzes das janelas (`arte_reino_luz.py`), FUMO e bandeiras presas.

- Na 0.9.91 saíram da cidade todos os prédios de lado, de quina e `_b`, a casa dourada de rico (de vez, também dos desenhos) e o carroceiro (volta com a arte nova). Prédios com folga: `FOLGA`/`DES` em `poe()`; um nunca cobre o outro nem o castelo. Página do kit agora só com os 12 pedidos de prédios (gerada por script; cópia em /home/claude/marcas/kit-reino-predios.html).

## 0.9.90 (código 99): acertos que o Samuel circulou (aprovada junto com a 0.9.92; inclui 0.9.86 a 0.9.89)
- Topo das torres redondas estava cortado (janela de 580 px; agora 628), passeio encosta na torre quadrada, terra do pé acaba em ponta (`pe_e/d/ed`), capim só onde a grama chega na parede, hera em fatias finas (não cobre o Jin).
- Guia 6 (`guia-6-portao`): portão da cidade, muro reto e torre em tamanho real; hoje o portão e o reto vêm da volta do castelo ampliada. Quando a arte chegar: incluir em `reino_encaixa.py` e `reino_corta.py`. A cidade inteira numa imagem só não dá: 14600 px de mundo de largura.

## 0.9.89 (código 98): a muralha do Samuel no jogo, em trechos inteiros (aprovada junto com a 0.9.92; inclui 0.9.86 a 0.9.88)
- Arte dele: `tools/reino_nobre/arte_muro_1..5.jpg` (1 a 4 chegaram com 1344 px ou menos; ampliadas). Ordem: `reino_guias.py <pasta>` (guia e marca de cada torre e muro) -> `reino_encaixa.py <pasta>` (alinha ao guia; sobra média de 1 a 2 px) -> `reino_corta.py` (peças `muro_*` e `castelo_*`, `data/reino_muro.json`) -> `reino_mapa.py` -> `reino_importa.py`. Os lados de 16 graus ganharam torre no meio; portão, reto e torre lisa da cidade saem da volta do castelo.
- Natureza na muralha (pedido dele): `tools/reino_hera.py` pinta a hera (`hera_s*` sobe, `hera_c*` cai da cornija, `hera_t*` nas torres) e a transição do chão (`pe_*` terra com sombra, `pe_s`/`pe_ts` só sombra onde o capim chega na parede; tipo 'g' da cidade). Capim alto e plantas do Bosque no pé dos muros, do castelo e dos prédios: `verde()` em `reino_mapa.py`, moitas por ruído (`MOITA`). Rodar `reino_hera.py` antes de `reino_mapa.py`.
- As peças `muralha_*` e `norte_*` antigas saíram do APK (`tools/reino_nobre/pecas`). A escadaria encostada no muro do norte saiu junto.
- Música do Reino Nobre: `reinoA/B.mp3` (The Noble Town, takes A e B), de dia, de noite e na chuva; combate continua por cima.
- `_ret()` da cidade usa a caixa certa dos muros compridos (`d.tam`).

## 0.9.88 (código 97): encontros da muralha com as torres (falta o Samuel aprovar; inclui a 0.9.87)
- Ele riscou: ameia do passeio encostada na torre, ameias com volume e fiada de pedra no pé da porta (curva na redonda, reta na quadrada). Peças `norte_ponta_r/q`, `muralha_topo_*` (fiada) e `muralha_junta_*_a/b` (parapeito de perto entrando no cilindro; `estica()` repete a conta de `anel()` para as ameias caírem no lugar).
- Guias novos (pedido dele: desenho chapado como na Torre Ancestral, sem sprite): `tools/reino_guias.py <pasta>` desenha um modelo 3D (chão F = 0,42; 2,05 px por px de mundo, castelo 1,40), encaixe em `tools/reino_nobre/guias.json` (escala, origem, folha). As artes que vierem encaixam por ele; `reino_trechos.py` ficou para trás.
- Pedidos 17 a 21: IMAGEM 1 = `guia-N` (desenho); IMAGEM 2 = `referencia-de-arte.png` (o portão dele) para volume, perspectiva e pintura. Teste dele do trecho 1 (sem profundidade): `tools/reino_nobre/trecho_1_teste.jpg`.

## 0.9.87 (código 96): muralha em tamanho real (falta o Samuel aprovar; inclui a 0.9.86)
- Arte dele em cima dos moldes: `tools/reino_nobre/muro_*.jpg` -> `tools/reino_muros.py` (rodar depois de `arte_reino_pecas.py` e antes de `reino_mapa.py`). O molde das diagonais tinha uma ameia dobrada em cada emenda e o Gemini copiou; por isso `muralha_d34` e `muralha_d59` são montadas por código com a pedra do trecho reto novo (ameias com espessura, passeio do lado norte), já desinclinadas: o tipo 'a' da cidade inclina. O reto se repete a cada seis ameias. `muralha_escada` virou só a escadaria, encostada no muro. As diagonais do Gemini não são usadas; a de 34 graus nunca veio.
- Correções que ele riscou: a torre quadrada do lado norte desce até o chão dos dois lados do passeio; as torres ganharam a porta por onde o passeio sai (`muralha_torre_p0/17/38/60`, com `muralha_topo_*` na frente do muro que chega).
- Ideia dele em andamento: planta numerada + moldes de TRECHOS inteiros (torre, muro e encontro), `tools/reino_trechos.py <pasta>`, encaixe em `tools/reino_nobre/trechos.json`; pedidos 17 a 21 da página Kit do Reino Nobre. Quando os trechos chegarem: alinhar pelo molde, fatiar para a fila de profundidade e trocar as peças. Pelo chat as imagens chegaram com 1344 px; pedir pelo Drive no tamanho original.
- Furo atrás do muro vale também no pedaço vizinho. APK de 399 para 383 MB: patos e folhas do lobo com perda leve (0,92).

## 0.9.86 (código 95): Reino Nobre a pé (falta o Samuel aprovar)
- Sala "reino" do Interior (x = 90112, 16000 x 12800): `scripts/cidade.gd`. Entra pela placa no Bosque (`Cidade.PLACA`, empurrar para cima) e volta andando para o sul pela estrada. Nada fica na memória fora dela (`liga(false)`); peças, árvores, plantas e chão entram por perto.
- Ordem para refazer: `arte_reino_pecas.py [folha]` -> `arte_reino_chao.py` -> `arte_reino_luz.py` (janelas; só olha `assets/reino`) -> `gerar_reino_colina.py` (8 min; `--chao` refaz só o calçamento) -> `reino_mapa.py` (planta, colisão, mapa do medalhão; tira do APK as peças sem uso, para `tools/reino_nobre/pecas`) -> `reino_importa.py` -> importar no Godot.
- Colina do castelo: três patamares pelo sistema dos paredões (`reino_montanha.json`, `mtn_reino.bin`, `reino_blocos.json`, em `mountains.gd`), sete escadas. Muralha da cidade em círculo de 16 lados e a do castelo com 12 (`anel()`), com muro inclinado por código, diagonais emendadas e o passeio que corre para o norte.
- Calçamento em perspectiva (pedido do Samuel): fileiras a 45 graus, chão achatado a 0,60 e pedra com espessura; a mesma conta em `reino_rua.gdshader` e `tools/reino_calca.py`.
- Gramado: `GroundBaker` do Bosque com `verde` 0,40. Furo macio quando o Jin passa atrás (`reino_peca.gdshader`). Bandeiras do leão com vento (`bandeira.gdshader`).
- Teste: `--reinotest=pasta` com SO=anda|placa|fotos, PONTOS, LUZ, ZOOM; `--mundotest` inclui o reino.
- Falta: moradores, interiores (lojas, guilda, bar), rio e ponte, música própria da cidade, portinhas da muralha abrindo, chegada pelo dragão.
- Muralha em tamanho real (25/12, à noite): `tools/reino_moldes.py <pasta>` gera 7 moldes (portão, torre, reta, 16, 34 e 59 graus, norte) com as medidas do jogo; encaixe em `tools/reino_nobre/moldes.json` (px por px de mundo e origem na folha). Pedidos 17 a 23 na página Kit do Reino Nobre. Quando chegarem: alinhar com o molde, trocar as peças inclinadas por código e tirar as bandeiras lisas. Antes, enxugar o APK (399,5 MB de 400).

## 0.9.93 (código 102): fonte viva e fogo da forja (APROVADA em 26/12)
- Fonte: `tools/reino_fonte.py` faz `fonte_agua.png` (onde há água, beirada, qual bacia). `scripts/reino_agua.gdshader` = espelho d'água (a pedra torcida por baixo);
  `scripts/reino_queda.gdshader` = quedas, numa malha só montada em `cidade.gd: _monta_fonte/_fita`; respingos em CPUParticles2D. Desenho pedido por ele: brota no topo,
  cai na taça de cima, na do meio e em arcos na piscina. Colisão = base inteira (elipse em (8000, 7890), 178 x 96, em `reino_mapa.py`). Teste: `SO=fonte` (24 ângulos).
- Forja: `tools/reino_forja.py` tira a chama pintada da arte e gera `forja_fogo.webp` (24 quadros, 15 por segundo). Rodar com `--de-novo` depois de `reino_predios_arte.py` e antes de `reino_luz.py`.
- A seguir: NPCs parados atrás dos balcões, animados: Gilma (ferreiro), Umber (oficina), Lana (madeireira).
- Visual pedido por ele: Gilma = homem grande, gordo e trabalhador; Umber = raça feral, linhagem do urso marrom, muito focado no serviço e honesto;
  Lana = 18 anos, loira de cabelo longo, muito inteligente, carpinteira por amor ao ofício.

## 0.9.94 (código 103): Gilma, Umber e Lana nas oficinas (APROVADA em 26/12; faltou só o Gilma, transparente à noite)
- Arte: `tools/reino_npc_molde.py <pasta>` desenha o molde de 8 poses por código; o Gemini pinta por cima (`tools/reino_npc/*.jpg`). Página dos pedidos: artifact "Donos das oficinas".
- `tools/reino_npc.py` recorta e anima osso por osso (os ossos são os do molde): folha `npc_<nome>.webp`, a frente (bigorna, toco), a oficina acesa (`luz/interior_<nome>.webp`) e `data/reino_npcs.json`. Rodar depois de `reino_forja.py`.
- `scripts/dono_oficina.gd`: trabalha, larga, descansa, cumprimenta (quando o Jin chega), pega de novo; faíscas, pó e lascas; som pela distância; luz da noite. A Cidade cria em `_nasce`.
- Conversa: empurrar o balcão (duas falas cada, em `FALAS`). Teste: `SO=donos`, de dia e de noite.
- APK: `tools/ctex_aperta.py` recomprime as texturas sem perder pixel (cache em /home/claude/cache_ctex); `apk_enxuga.py` troca dentro do APK.
- Luzes (0.9.94): `Cidade.luz_atras` substitui o escurecimento da janela inteira quando o Jin passa na frente ou atrás: só o corpo dele (ou o furo da parede) tapa a luz.
- ERRO corrigido: na 0.9.93 o `reino_mapa.py` tirou `forja_fogo.webp` do jogo (o APK foi sem a chama). Agora `npc_`, `forja_` e `fonte_` ficam sempre; o teste `donos` confere a chama. Conferir no APK as artes novas pelo nome.

## 0.9.95 (código 104): Gilma inteiro à noite (APROVADA em 26/12) e moldes dos interiores
- A luz da oficina agora é um desenho só (`scripts/oficina_luz.gdshader`): parede, dono na frente, bigorna ou toco na frente dele. Antes a parede somava por cima do Gilma e ele ficava transparente.
- Interiores (pedido do Samuel): cinco salões padrão reaproveitados. `tools/reino_sala_molde.py <pasta>` desenha os moldes e grava `salas.json` (balcão, prateleiras, porta, em px do mundo). Página: artifact "Salões do Reino Nobre".
  loja-madeira = empório e padaria; loja-pedra = armas e alquimia; loja-fina = joias e alfaiate; salao-madeira = bar e guilda; salao-nobre = banco. Prateleiras vazias: produtos, mobília e gente entram depois.
- Regra dele para os próximos cidadãos: sempre partir do esqueleto desenhado por código (tamanho, idade, corpo).

## 0.9.96 (código 105): dentro dos comércios, com donos e mobília (APROVADA em 26/12)
- Entrar: empurrar para cima na porta (`Cidade.PORTAS`, `_entra_em_casa`); a porta abre, a sala "loja" (x = 108000) é montada por `scripts/loja.gd`: `CASAS` diz salão, espelho, cor, nome e frase. A cidade continua na memória.
- Donos: `tools/reino_npc_molde2.py` (molde) -> `tools/reino_npc/*.jpg` (arte dele) -> `tools/reino_npc2.py [nome]` (`LACOS` = quadro e pose; troca de pose seca no meio, camada do braço por diferença que aceita deslocamento) -> `npc_<nome>.webp` e `data/reino_lojistas.json`. `scripts/dono_loja.gd` estende DonoOficina (falas em `DIZ`, sons). Dália empório, Otto padaria, Brena armas, Zaira alquimia, Serena joias, Fausto alfaiate, Aurélio banco (sentado alto, atrás da grade), Magno bar, Íris guilda.
- Mobília: `tools/reino_mobilia_molde.py` -> `tools/reino_mobilia/*.jpg` -> `tools/reino_mobilia.py` (dicionário `L`: prateleiras, balcão, parede, vidro e chão com colisão) -> `mob_<comércio>.webp` e `data/reino_mobilia.json`. Itens do balcão ficam no MEIO do tampo (risco do Samuel). Forno, caldeirão e velas têm vida.
- Câmera da loja olha para cima perto do balcão. Teste: `SO=casas`, LUZ=day|night.
- A seguir (pedido dele): 20 cidadãos (crianças, adultos comuns, realeza) e 10 soldados (general, tenente, patrulha), com caminhada e parado nas OITO direções: moldes por código já andando, 5 direções desenhadas e 3 espelhadas.

## 0.9.97 (código 106): braços dos donos, trabalho à vista e comércios no mapa (APROVADA em 26/12)
- Braços: `tools/reino_npc_recortes.py` tem os recortes feitos à mão por pose (braço, antebraço `ANT`, ferramenta `FER`, juntas `J`, cor da manga `COR`, laço). `reino_npc2.py` monta corpo inteiro por trás e três peças rígidas (braço, antebraço, mão) que só giram, com encaixe redondo nas juntas. O jeito antigo por diferença saiu.
- Donos mais altos atrás do balcão, para as mãos aparecerem. Gilma, Umber e Lana também subiram (`LUG` em `reino_npc.py`): ferro na bigorna, roda no toco, tábua clara (`tabua()`) na bancada.
- Mapa do reino: `tools/reino_marcas.py` -> `data/reino_marcas.json` e `assets/mapa/icones/arte_loja_*.png`; `mapa_lugar.gd: _comercios()`. De longe, nomes que se atropelam somem.
- Testes novos em `reinotest.gd`: SO=perto (cada dono de perto, um laço inteiro) e SO=mapa.

## 0.9.98 (código 107): aceno dos doze donos (APROVADA em 26/12)
- `acena()` em `reino_npc.py` foi refeita: tudo sai da pose 2; `ACENO`/`ACENO_P` dizem o cotovelo e o contorno da mão, e `torce()` gira em volta do cotovelo com o ângulo crescendo pela distância (não corta nem estica). Antes os dedos ficavam parados no corpo.
- `SO=perto` agora fotografa também o aceno inteiro.

## 0.9.99 (código 108): banqueiro e balão de conversa (APROVADA em 26/12)
- `so_trabalha` em `dono_oficina.gd`: o Aurélio não acena nem larga o serviço. Lateral do colete refeita em `corpo()` de `reino_npc2.py`. GIF de um dono: `SO=perto PONTOS=<casa>` grava `gif_*.png`.
- Aurélio só conta moedas; quando o Jin puxa conversa ele termina o gesto (`termina`), olha para o Jin, fala e gesticula (`fala`, 24 quadros de `conversa()` em `reino_npc2.py`: rosto da pose de frente no corpo do serviço) e volta a contar do mesmo ponto.
- Na cidade e nas casas o botão de magia vira o balão (`tools/btn_conversa.py`, `hud.gd: modo_conversa`, `_ve_conversa`); Ignis e bola de fogo não funcionam ali (`fire_magic.gd: guarda`). O balão acende perto de alguém (`Interior.alguem_perto`, peças com "falas") e cada toque dá a próxima fala. Os próximos cidadãos só precisam entrar em `_pecas` com "falas".
- Teste: `SO=conversa` (PONTOS=gif grava os quadros).
- Falas: `hud.gd: faixa()` dá a faixa livre embaixo, entre o analógico e os botões (ou a barra de habilidades). `toast()` e o quadro do Júpiter (`talk_ui.gd`) usam essa faixa. `toast(x, true)` = aviso de combate no alto (chefe de cristal e dragão), só esses.
- Júpiter: depois do despertar (luta com o Lobo) sai do Bosque (`lobo_train.gd: JUP_LONGE`) e só aparece na colina da Torre. A arte é uma só (`assets/jup/jupiter.png`). Teste: `SO=jupiter`.
- Balão em todo o jogo: `hud.gd: com_quem()` ("gente", "coruja", "jupiter", "fala"); perto de alguém o botão de ataque vira o balão (`balao`), longe volta. Os botões de texto "Falar com Júpiter" e "Loja da Coruja" saíram. Um personagem novo fora da cidade precisa entrar em `com_quem()` e `toca_balao()`.

## Cidadãos do Reino Nobre (em andamento, começou em 26/12)
- 20 bonecos articulados: `tools/reino_povo_molde.py <pasta>` (tabela `POVO`: 6 crianças, 8 do povo, 6 nobres; o Rei Saul saiu a pedido dele, por enquanto não fica na cidade: no lugar, Barão Valdemar). Cinco direções por folha, peças soltas (cabeça, piscando, falando, tronco, braço, antebraço, coxa, perna, objeto); `povo.json` guarda juntas e lugares.
- `tools/reino_povo_anda.py`: `pose()` = andar, correr (crianças, pedido dele) e parado nas oito direções, com o pé de apoio no chão. É a conta que o jogo vai usar: as peças entram soltas no APK (leve) e o movimento é por código.
- Página dos pedidos: artifact "Cidadãos do Reino Nobre". Quando a arte chegar: copiar para `tools/reino_povo/<nome>.jpg`, recortar pelo `povo.json`, fazer o script do cidadão com "falas" (balão).
- Estilo: ele recusou a primeira arte (rosto redondo, olho simples). Moldes refeitos nas proporções da Zaira; no pedido a IMAGEM 1 é a arte-povo.png (prioridade da arte) e a IMAGEM 2 é o molde (só posição).
- Segundo Nico recusado: "cabeça parecendo um ovo". Cabeça refeita tão larga quanto alta (medida na Dália e na Brena) e, no pedido, o contorno da cabeça e do cabelo é livre, no estilo da referência.
- Depois: 10 soldados (general, tenente, patrulhas; Nebu do livro).
- Ideia dele: usar o Jin de referência das posições. `tools/reino_povo_cabecas.py` recorta as cinco cabeças do Jin ampliadas (`tools/reino_povo/cabecas_jin.png`: normal, pisca, fala); `JIN` em reino_povo_molde.py diz quem já usa (nico, rosa). Pedido com três imagens: arte-povo, molde, jin-posicoes. Testando com o Nico antes de passar para todos.
- Bia aprovada ("ficou ótimo"): veio do molde de cabeça redonda com duas imagens (arte-povo + molde), então esse caminho vale para todos; o Nico segue no teste com a base do Jin. `tools/reino_povo_monta.py <nome> <pasta>` recorta `tools/reino_povo/<nome>.jpg` e monta parado, andando e correndo.
- Vídeos (pedido dele, 26/12): um por NPC, 5 s, as cinco vistas juntas andando no lugar. Crianças: 0-1 parada, 1-3 andando, 3-5 correndo; adultos: parado e andando. Imagem de partida: `tools/reino_povo_video.py <nome> <saida.png>` (~3 min). Página "Vídeos dos cidadãos". Quando chegar: recortar as cinco colunas, achar o ciclo e gerar as folhas; se um vídeo falhar, o boneco articulado cobre.
- MÉTODO APROVADO (26/12, "Agora sim, as próximas vamos fazer isso!"): sem molde. O Gemini recebe só a `jin-referencia.png` (Jin nas cinco direções) e o pedido universal, em que só muda a descrição do NPC (textos em `tools/reino_povo/pedidos_npc.py`). Mãos vazias. Bia: `tools/reino_povo/bia_vistas.jpg` + `bia_ne.jpg`. A partir das cinco vistas vem o vídeo de 5 s.
- Limite de vídeos acabou (26/12); ele cancelou a malha automática (`tools/reino_povo_malha.py`, estudo parado) e escolheu SPRITES por pose: 4 de andar para todos e 4 de correr para crianças, cada imagem com as cinco direções. Folhas do Jin: `tools/reino_povo_poses.py` -> jin-andar-1..4, jin-correr-1..4 (A pé direito à frente, B esquerda passando, C pé esquerdo à frente, D direita passando). Pedidos em `tools/reino_povo/pedidos_poses.py`, página "Poses dos cidadãos". Parados originais em `tools/reino_povo/vistas/`. Teste combinado: Nico andando.

## 1.0.0 (código 109): cidadãos, rotina, soldados e desempenho da cidade (aprovada em 27/12)
- **Cidadãos parados:** `cidadao.gd`, `povo.gdshader`; pontos conferidos em `data/reino_povo.json` (`tools/reino_povo_lugares.py`, rodar sempre depois de `reino_povo_parado.py`). Fora da vista, cada um muda de ponto e não repete os três últimos.
- **Rotina:** `rotina.gd` (horários; `Rotina.teste` força a hora), `magno.gd` (18 histórias). Banco fecha às 17h, demais às 19h, bar às 0h (quem está dentro fica). Oficinas de Gilma, Umber e Lana seguem abertas até tarde.
- **Soldados:** `soldado.gd`, `soldado.gdshader`, `tools/soldados/`. Uma folha só, com cor por patente e penacho à parte. Arte do pacote Free Knight (SovDigital): pode ir no jogo, NÃO pode ser repassada. O repositório é público, então `assets/reino/sold_*` está no .gitignore; sem as folhas o jogo roda sem soldados.
- **Desempenho:** o calçamento era refeito na tela inteira a cada quadro; agora cada bloco é assado uma vez a 2 px por ponto (`_assa_ruas`). Folhas transparentes de tela cheia ficam escondidas; busca de prédios só quando a tela anda. No computador o quadro caiu de ~90 para ~53 ms, com ~60 MB a mais de textura. Medir: `SO=peso`.
- `data/dragao.bin` e `data/vortice.bin`: transparência recomprimida sem perda (`tools/webp_alfa.py`).
- A fazer: patrulha dos soldados (o pacote traz a caminhada), vídeos das crianças.

## 1.0.1 (código 110): tamanho dos adultos, soldados sem piscar e mais desempenho (aprovada em 27/12)
- **Tamanho:** o Jin tem 14 anos e fica com 118 px. Homens ~140 a 154, mulheres ~133 a 143, Dona Marta 119, Guto 152 e General 163 mais o penacho. Cidadãos saem maiores das folhas originais (1.21 em `reino_povo_parado.py`); donos das lojas usam escala 1.14 a partir das mãos (`dono_loja.gd`). Gilma, Umber e Lana não mudaram: estão encaixados na arte da oficina.
- **Soldados:** UM desenho por direção (`tools/soldados/folhas.py`); os 12 quadros do pacote têm brilho e manchas azuis diferentes entre si e piscavam. Respiração e túnica no `soldado.gdshader`.
- **Cuidado no Godot:** no fragment de canvas_item, COLOR já vem multiplicado pela textura. Em sombreador que lê outra região da folha, passar o alfa do vértice por varying (era o que cortava pernas e mãos de lado e de costas).
- **Desempenho:** Bosque escondido enquanto o Jin está no reino (`main._bosque_dorme`), sombras dos prédios já borradas e pequenas (`tools/reino_sombras.py`; rodar quando entrar prédio novo), luz do céu a cada 2 ou 3 quadros, chão pintado em faixas (`GroundBaker._pinta_faixa`, `cidade._assa_ruas`) com pressa perto da tela. Medir: `SO=peso`, `PONTOS=ab|solavanco`; de perto: `SO=giro`, `SO=tropa`.

## 1.0.2 (código 111): bandeiras, luzes e sombras da cidade (aprovada em 27/12)
- **Bandeiras:** `tools/reino_bandeiras.py` separa o pano (`assets/reino/pano/`) do poste, da corrente e da pedra; `bandeira.gdshader` só balança o pano. As 46 flâmulas ficam no meio do piso das torres, atrás da ameia da frente (`p[7]` = corte; `p[8..11]` = sombra do piso, lugar e escala). Originais em `tools/reino_nobre/bandeiras/`.
- **Luzes:** eram somadas por cima de tudo. `tools/reino_tapa.py` calcula o que fica na frente de cada janela, lampião e clarão (`data/reino_tapa.json`) e `luz_tapada.gdshader` recorta; pessoas e soldados na frente também tapam (`luz_atras`, `gente`).
- **Sombra de contato** no pé de postes, bancos, barracas, vasos (`data/reino_pes.json`, `_sombra_pe`) e sombra deitada mais firme nas peças pequenas.
- Ordem se o mapa mudar: `reino_mapa.py`, `reino_bandeiras.py`, `reino_tapa.py`, `reino_sombras.py`, `reino_povo_lugares.py`.
- **Próximo:** patrulha dos soldados + pacote Free Medieval Battle Demo (SovDigital, mesma licença: fora do git), depois o campo de treinamento.

## 1.1.0 (código 112): névoa, patrulha, combate da guarda e atualização pequena (aprovada em 27/12)
- **Névoa:** `atmosphere.gd` (`NEVOA`, `nevoa_da_hora`): leve 18h, mais forte 19h, intensa 21h-5h, leve 6h, some 6h30; Bosque, Reino e Catarata. Abre em volta do Jin. Teste `SO=nevoa`.
- **Patrulha:** caminhos em `tools/reino_rondas.py` -> `data/reino_rondas.json`; Brás, Vito, Tadeu, Ivana a pé e Sir Lourenço a cavalo (`cavaleiro.gd`). `cidade.gd: _anda_rondas`. Brás treina o Vito no quartel 9-11h e 15-17h.
- **Combate:** `combate.gd` (lados "reino" e outros), `soldado.gd` (persegue, golpe, bloqueio, dano, queda, volta ao posto). Inimigo = qualquer Combatente com outro `time_c`. Ainda não há inimigos na cidade. Teste `SO=guarda` (PONTOS=nomes só para rondas).
- **Arte:** `tools/soldados/anda_luta.py`, `elmo.py`, `limpa_pano.py` (nesta ordem), `cavalo.py`. `soldado.gd`/`cavaleiro.gd` não citam a classe Cidade (círculo).
- **Atualização pequena:** `inicio.tscn` é a cena principal; `scripts/inicio.gd` aplica `user://atualizacao.pck` se a base (`data/base.json` = código do APK completo) for a mesma; duas aberturas sem chegar ao menu e ela é posta de lado. `scripts/atualiza.gd` instala (Opções > Atualizar), confere assinatura RSA (`data/atualiza_pub.txt`; a privada fica em /home/claude/assinar, nunca no repositório) e sha256.
  - Fazer: gerar o APK novo SEM mudar o código nem `data/base.json`, depois `python3 tools/atualizacao.py BASE.apk NOVO.apk 1.1.1 CHAVE.pem saida.pck`. A BASE é sempre o APK completo que ele tem (1.1.0): cada atualização traz tudo desde ela. **Não criar `class_name` novo** entre APKs completos: usar `preload`. `project.godot` e `inicio.gd` só mudam em APK completo. Em APK completo novo, subir `data/base.json` junto com o código.
- **Medalhão:** céu 46 px centrado no furo da moldura. **Versão** no menu inicial, embaixo à direita.
- **Próximo:** campo de treinamento dos soldados.

## 1.1.1 (atualização pequena sobre a 1.1.0; aprovada em 27/12)
- **Regra dele (27/12): poste de luz ou de bandeira nunca no meio da rua, só na beirada, com distância entre eles.** `tools/reino_ajustes.py` (rodar uma vez depois de `reino_mapa.py`, antes de `reino_tapa.py`; usa `drua` guardado em /tmp/mz/dist.npz para os "beira"). Avenida: luz e bandeira alternadas, cruzamentos livres; mastros do portão a 220 px do poste dos dois lados; varais fora da praça; quadro de missões ao lado da guilda (7190, 7745); carroça e lenha perto da padaria (6880, 8850).
- **Base das atualizações:** /home/claude/envio/ReiFera-1.1.0.apk (o que ele tem). `/tmp/apk.sh` agora grava em build/novo.apk.
- **Caminhada dos soldados:** no pacote, de lado e nas diagonais, a mesma perna fica sempre na frente (só N e S trocam). Ele escolheu pedir vídeos ao Gemini: `envio/soldado-video-1.png` (S, SE, L, NE) e `-2.png` (N, NO, O, SO), fundo verde #00B140. Quando chegarem: recortar as quatro colunas, achar um ciclo por direção e trocar os quadros de "anda" em `reino_soldados_anim.json`/`sold_anda.webp`. Reserva pronta e não usada: `tools/soldados/pernas.py`.

## 1.1.2 (atualização pequena sobre a 1.1.0, já traz a 1.1.1; à espera da aprovação do Samuel)
- **Caminhada dos soldados refeita** com os vídeos do Gemini (guardados em /home/claude/soldados_videos, fora do git; quadros a_ = video1a, c_ = video2). `tools/soldados/anda_video.py`: 12 quadros por direção, máscara tirada da cor, passada sincronizada entre as direções (`PE`). `soldado.gd: _passada`: o quadro segue o chão andado (92 px por volta).
- Substitui a parte "anda" de `anda_luta.py`, `elmo.py` e `limpa_pano.py` (rodar por último). Golpe, dano e queda ainda são do pacote.

## 1.1.3 (atualização pequena sobre a 1.1.0, traz 1.1.1 e 1.1.2; à espera da aprovação do Samuel)
- **Levantamento dos bichos do Bosque.** Teste: `--bichotest=pasta` (sem tela mede quanto tempo cada um anda de costas; FOTO=1 fotografa). Antes: garça 29,8%, passarinhos até 13%, libélula 12%; depois ~0 a 1,4%. O pato dá ~6%, mas é a decolagem e o pouso na vertical.
- **Borboleta e libélula:** `scripts/asa.gd` (sem class_name, por preload): asa, corpo, asa a partir do desenho de cima, batendo em 3D, em qualquer rumo.
- **Rumo pela tela** (conta altura e susto) em insetos, aves e patos. Ave assustada bate as asas; pato em terra corre.
- **Passarinhos:** `tools/arte_passarinhos.py` (originais em `tools/passarinhos/`): os 12 quadros eram o mesmo desenho. Coelho: a folha tem 8 lados de 3 quadros; o código misturava.
- **Lobos (brancos e de Âmbar):** `tools/arte_lobos_patas.py` tira a terceira pata da frente das poses paradas 1.4 e 7.4 (e a lasca de perna atrás da coxa na 7.4 do de Âmbar) e refaz a borda; de costas usam só os quadros 1 e 3 da caminhada.
- **Pedidos ao Gemini (em andamento):** `envio/lobo-branco-video.png`, `lobo-ambar-video.png`, `passarinho-video.png`: cinco vistas (frente, frente-direita, direita, costas-direita, costas), fundo verde #00B140; as outras três são espelho. Recortar como em `tools/soldados/anda_video.py` (colunas de 1/5).

## 1.1.4 e 1.1.5 (atualizações pequenas sobre a 1.1.0; à espera da aprovação do Samuel)
- **Lobos andando:** vídeos do Gemini (guardados em `/home/claude/bichos_videos`: a = Âmbar, b = branco, c = passarinho). `tools/anda_lobos_video.py` -> `assets/{wolf,lobo}/anda.webp` + `data/lobos_anda.json`: 16 quadros x 5 vistas, espelho nas outras. No jogo o quadro da caminhada é `ANDA` (100) + n; `Wolves.passo`/`quadro_anda`; `VOLTA` = chão por ciclo. Teste: `ANDA=1 --wolftest=pasta` (`SO=ambar`).
- **Passarinhos:** `tools/arte_passarinhos.py PASTA`: folha 1920x800 (12 quadros de 160 x 5 vistas; 0-2 pousado, 3-11 um bater de asas); as outras três cores saem da correspondência ponto a ponto com as folhas antigas.
- **Placa e estrada do oeste:** `Cidade.PLACA` (196, 893); andar para oeste em x < 60 leva ao Reino; a estrada do sul do Reino volta para lá.
- **Balão lê placas:** `TalkUi.PLACAS` (lugar, título, linhas, setas). Encostado na placa ela vem antes de quem passa.
- **Portais com escolha:** `Torre.PORTAIS` (pico, morrinho, recanto do norte, reino) e `scripts/portal_escolha.gd` (preload). `Torre.leva(id)`. Para um portal novo: uma linha em `PORTAIS` e a região em `_portal_aqui`.
- **Árvore 23** saiu do morrinho para (1698, 1655).
- **Vida no Reino (1.1.5):** `tools/reino_vida.py` -> `data/reino_vida.json`; `scripts/vida_reino.gd` (preload em `cidade.gd`). Pedido do Samuel: coelhos só fora da muralha, libélulas ainda não, sem abelha-íris nem besouro de diamante. Grilos e vaga-lumes também só fora (escolha minha). No morro do castelo não nasce capim nem arbusto.
- Teste: `--viagemtest=pasta` (sem SO: placas, estrada e os quatro portais; `SO=vida|noite`, `LUZ=night`).
- **1.1.6:** os medalhões dos portais não recebiam toque no celular: a camada nascia dentro do mundo (SubViewport sem toque), porque com `etapas` a HUD só entra na árvore no fim. Agora vai para junto da HUD ao abrir. **Todo teste de interface precisa rodar no jogo inteiro:** `JOGO=viagemtest -- --menutest=pasta` (abertura, menu, Novo Jogo e o teste dentro do mundo, com toque de dedo).


## 1.2.0 (aprovada em 27/12): missões, rede e pesca
- **Missões** (`data/missoes.json`, `scripts/missoes.gd`, `scripts/missoes_ui.gd`): Íris, Brena, Rosa e Seu Bento com 8 cada. Capítulos de quatro, o seguinte abre com três prontas, até três ao mesmo tempo. Diário (insígnia ao lado da mochila), quadro ao lado da guilda (lê, entrega), insígnia sobre quem tem missão. Alvos: mata, tipos, traz, leva, fala, usa, acha (`solta` = soltar), quadro, captura (`calma`, `raro`), pesca (`ate` hora, `seguidos`). `da` dá a ferramenta. Guardado em `user://missoes.json` (Novo Jogo zera).
- **Rede e vara** (`scripts/captura.gd`, `data/captura.json`): o botão do balão vira rede ou vara (`hud.icone_acao`, `btn_rede/btn_vara` de `tools/btn_conversa.py`). `Insects.calma` diminui o susto quando o Jin anda com a rede; `ins.preso` e `ins.pego` seguram e escondem o inseto. Peixes por hora e chuva. Só no rio do Bosque por enquanto (falta a Catarata: truta e peixe-cristal).
- **Arte**: `tools/arte_ferramentas.py` monta `assets/jin/{rede,vara}_V.webp` dos vídeos (`/home/claude/missoes_video`), células 448 x 336, pé em 224,326, 12 quadros; ponta da vara em `data/ferramentas.json`. `player.ferramenta` mostra a pose.
- **Sons**: `tools/sons_pesca.py`, do áudio do vídeo do Samuel.
- **Testes** no jogo inteiro: `JOGO=missaotest` e `JOGO=captest` (`SO=pesca|noite`).
- **Próximo**: missões 9 a 20 dos quatro e os outros personagens; caça com pegadas; vidas da Catarata.


## 1.2.1 (atualização .pck sobre a 1.1.0; aprovada em 27/12): afinidade, rostos, Diário novo e barras
- **Missões 9 a 12** da Íris, Brena, Rosa e Seu Bento em `data/missoes.json`. Campos novos: `h` [de, até] (passa da meia-noite), `chuva`, `portal` (fera saída de portal; `monsters.gd: _portal_emerge` marca `m.portal`), `difs` (espécies diferentes), `semcorrer` em `leva` (quebra se correr > 0,35 s), `falta` (missão escondida até existir a arte ou a mecânica: gato da Major e caça). `ic_itens` dá ícone a itens sem arte própria.
- **Afinidade** (`missoes.gd`: `afin`, `ganha_afin`, `nivel`, `nome_nivel`): XP por missão (`af` ou 20 + 5 x capítulo) e +3 por conversa por dia; níveis e presentes em `afinidade` do json; gênero em `quem.g`. Aba "Amizades" no Diário.
- **Rostos** (`assets/retratos/<nome>_<expressão>.png`, 256 px de altura, 33 personagens x 5): `tools/retratos.py` recorta as folhas magenta do Gemini (`--troca` corrige um rosto alinhando por ORB). Expressões: indiferente, pensativo, alegre, satisfeito, insatisfeito (`missoes.rosto`, falta → indiferente → só o ícone). Os 11 da guarda ficam só com o ícone (pedido dele). `zanga()` mostra o insatisfeito ao largar.
- **Diário novo** (`missoes_ui.gd: _diario`, `_cartao_grande`, `_cartao_pequeno`): missão aberta grande, as outras pequenas; toque troca.
- **Barras**: `scripts/barra_ui.gd` (preload, sem class_name) + `assets/ui/barra.gdshader` (SDF com fwidth). Âmbar = progresso, verde = XP, listrado = o que a missão dá. Abre 0→valor em 0,6 s, desliza ao trocar, pronta pulsa, `recebe()` enche o XP e passa de nível.
- **Testes** no jogo inteiro: `JOGO=missaotest3`, `missaotest_rostos`, `missaotest_barras` (grava quadros), dia e noite: 0 erros. `rt.sh` aceita `RES` e `PONTOS`. `captest noite` (grilo) e `viagemtest` (12 erros) já falhavam igual antes.
- **Gerar o .pck**: o `fakesdk` precisa de `platforms/android-36/android.jar` e `cmdline-tools/latest/bin/sdkmanager` (vazios) e da pasta `godot/build/`; rodar `tools/ctex_aperta.py` antes (sem ele o .pck dá 211 MB; com ele, 58,7 MB). `tools/passagem/t4.gd` confere a instalação.

## 1.2.2 a 1.2.7 (atualizações .pck sobre a 1.1.0; 28/12; aprovadas até a 1.2.5 e a 1.2.7, a 1.2.6 salva a pedido dele)
- **1.2.2 Gato da Major** (missão 10 da Íris, `acha` com `gato`): arte do Gemini em 5 vistas cortada por `tools/arte_gato.py`; andar do vídeo por `tools/anda_gato_video.py` -> `assets/missoes/gato/anda.webp` + `data/gato.json`. `scripts/gato_major.gd` (preload) anda no telhado da taverna, para e olha o Jin; à noite os olhos brilham. `missoes.gd: _cuida_gato` cria o gato só com a missão ativa e sobe a câmera (`olhar` -> `cidade.gd` `cam_extra`). Teste: `JOGO=missaotest_gato`.
- **1.2.2 Carimbo de Ouro** (arte): `assets/missoes/carimbo_ouro.png`, `selo_ouro.png`, `marca_selo.png`; a missão 12 da Íris segue com `falta` (espera a caça).
- **1.2.2 Menu**: The Noble Dawn A/B (`assets/music/journeyA/B.mp3`).
- **1.2.3/1.2.4 Major Ivana**: arte própria no estilo dos NPCs (`tools/ivana_video.py PASTA_ANDAR PASTA_ATAQUE`, `ESC_ANDA`/`ESC_GOLPE`) -> `assets/reino/ivana_anda.webp`, `ivana_golpe.webp`, `data/ivana_anim.json`. `soldado.gd: _anima_iv` (sem pluma; cai tombando). Andar e parada novos (vídeo de 28/12, `ESC_ANDA=2.88`); ataque ainda o antigo. Teste: `JOGO=ivanatest` (`SO=noite`).
- **1.2.5 Desempenho**: (1) `player.gd`: o passo do Jin roda no `_process` em passos de até 1/60 s (`_passos/_passo`), câmera IDLE, `process_priority -100`. Antes ele andava no `_physics_process` a 60 Hz e, a 40–55 fps, 26–100% dos quadros davam tranco; agora 0% (`JOGO=juddertest`; `SO=video` com `--fixed-fps 45` grava). `set_physics_process(false)` ainda congela o Jin. (2) `mapa_mundo.aquecer()` + `game._aquece_mapa()`: o mapa-múndi é montado e desenhado escondido sob a tela de carregamento; 1ª abertura de ~530 para ~160 ms (`JOGO=mapatest`). (3) Memória: `menus.gd` solta a paisagem do menu 5 s depois de escondê-la (volta em `show_title`); `interior.gd: _dorme_sala/_acorda_sala` soltam os Sprite2D grandes de `assets/catarata/` e `assets/torre/interior/` fora da sala. Reino (`SO=peso`): textura de 1371 para ~1160 MB. Outras medidas: `JOGO=cputest`, `textest`, `textest2`.
- **1.2.5/1.2.6 Taverna** (Bar do Magno): `game_audio.gd` `SND_TAVERNA` = A Toast to the Road, The Last Round Before Dawn, The Inn's Best Dance A e B (`assets/music/tavernaA..D.mp3`, média -17,7 dB como as outras); humor `taverna` quando `dentro == "loja"` e `loja.nome == "guilda_bar_frente"`; cada visita começa pela faixa seguinte. Teste: `JOGO=tavernatest`.
- **Bateria de testes**: `/home/claude/scripts/bateria.sh RAIZ SAIDA nome:flag[:SO]` (fora do git; 3 de cada vez, `--fixed-fps 15`). Falhas antigas iguais à 1.2.4: torretest (soleira), `SO=2 cattest` 4, `SO=3 cattest` 1, cordtest 15 (`reino_e*`), viagemtest 12, `reinotest SO=casas` ("magno fala").
- **Ícones das missões 13 a 20 e da Zaira** (folha do Gemini de 28/12, salvos com a 1.2.7): `tools/arte_missoes.py` entrada `novos`, na ordem rastro_molhado (Bento 15), rastro_petalas (Rosa 15), rastro_gotas (Zaira 15), rastro_garra (Brena 15), caneca (Bento 19), flor_setecores (Rosa 16), borboleta_rara (Rosa 17), borboleta_dourada (Rosa 20), flores_secas (Rosa 18), avental (Zaira 4), pocao_zaira (Zaira 8 e 20), pagina (Zaira 11), receita (Zaira 20, presente), espada_treino (Brena 18), caldeirao (Zaira 19), peitoral_brena (Brena 20, presente), bilhete (Íris 14), lista (Íris 17), cesto_peixes (Íris 13), carimbo_ambar (Íris 20). Brena 19 usa `ui/inv/it_ombreiraambar`, Íris 19 `ui/inv/it_nucleocristal`.
- **1.2.7 Jukebox do Bar do Magno** (aprovada em 28/12): arte do Gemini (jukebox apagada e tocando, vídeo do prato girando, 6 notinhas, tudo em magenta; guardada fora do git em `/home/claude/arte_in/jukebox/`). `tools/arte_jukebox.py PASTA` alinha o vídeo à imagem (ORB), escolhe um laço de 60 quadros (12 fps), tira o magenta e o brilho rosa -> `assets/reino/jukebox/{apagada,tocando}.png`, `anda.webp`, `notas.png`, `data/jukebox.json` (pé e boca da corneta). `scripts/jukebox.gd` (preload): no ysort, `esc` 0.68, notinhas sobem dançando da corneta. `loja.gd: _poe_juke` em `JUKE_EM` (706, 60) no lugar do barril sozinho (m5); os três barris (m4) em `BARRIS_X` 545, perto da prateleira sem encostar; o alvo de dardos (m6) saiu; jukebox sólida e com luz à noite. Botão: `hud.com_quem` = "jukebox", ícone `btn_musica` (`tools/btn_musica.py`). Tela: `scripts/jukebox_ui.gd`, modo "juke" do `inv_ui.gd` (disco girando, braço, barrinhas, as 12 músicas de `GameAudio.JUKE`, Lista do bar / Aleatório / Desligar). Som: `game_audio.gd` `juke`, `juke_escolhe`, `juke_tocando`; ao sair do bar volta ao normal. Teste: `JOGO=jukeboxtest` (`SO=noite`, `SO=foto`).


## 1.2.8 (28/12, aprovada): missões 13 a 16 dos quatro e a caça
- 16 missões novas em `data/missoes.json` (índices 12 a 15) e a caça da Íris (índice 11) ligada: 64 jogáveis.
- **Caça** (`scripts/caca.gd`, preload em `missoes.gd`): alvo `caca` {fera, cor, forca, tam, rastro, dicas, achou, perto}. No Bosque, três rastros (ícone `rastro_*`) e o lugar da fera, 340 a 600 px um do outro; evita a clareira do Besouro (1250 px), montanha e rio. Só o próximo rastro pulsa; longe, setinha dourada ao lado do Jin. No último, a fera nasce (`monsters.spawn` com `marcada`, `tam`, vida × forca, contorno dourado em `monsters.gd`); a onça usa `onca.marca/tira_marca` (a qualquer hora, vencida quando foge com 25%). Guarda `a.p.tr` e `a.p.lido`; a fera some da memória e volta quando o Jin chega perto do fim. Pronta: `caca_venceu`.
- **Pesca na Catarata** (`captura.gd`): água = alfa de `assets/catarata/catarata_agua.png` (arte em 552,0), só abaixo de y 760 e acima de 1150. Peixes com `onde: catarata` (truta, peixe-cristal) só lá. `garrafa` é peixe de missão.
- **Peixe valente**: pesca com `valente: n` foge de novo n vezes antes de cansar (`ms.valente`, `_luta_anda`).
- **Pesca com `especies`**: tantos peixes de tantas espécies (conta para em n-1 até ter as espécies).
- **`semgolpe`**: a vida do Jin caiu (não `last_hit`, que sobe de nível também muda) e a conta recomeça.
- **`acha` com `sala` e `arte`**: lugar numa sala do Interior (flor de sete cores no jardim, arte 880,470). `ms.lugar(v)`.
- Diário: coleção com mais colunas quando passa de 20.
- Teste: `JOGO=missaotest4` (SO=noite). `missaotest3` agora espera a caça da Íris aberta.


## 1.2.9 (28/12, aprovada): missões 17 a 20 dos quatro, presentes e boatos das cavernas
- Os quatro com 20 missões cada (80). Tipos e campos novos em `missoes.gd`: `variedade` (n materiais diferentes; `_variedade()`, `_quer` deixa cair o que falta, a entrega tira um de cada), `rodada` [quantos, segundos] no `mata` (cada rodada no tempo conta uma), `dia` na captura (vira o dia, recomeça), `diz` no `leva` (fala própria no lugar de `recado`), `rara_em` (com missão de rara, uma em 4 em vez de 30).
- Presentes (`presente` {k, nome, efeito} na 20ª): guardados em `ms.tem`. `varadourada` (captura: ganho x1,3), `redeseda` (anel x1,3 mais lento), `peitoral_brena` (vitals.hurt x0,9), `insignia` (moedas das missões x1,1). Aparecem na linha de prêmios (com presente, "Experiência" vira "XP").
- Pirarucu (`lenda`: só aparece com a missão pedindo), peso 12. Ícones `besouro` e `chefecristal` copiados de `ui/inv`.
- `cidadao.gd: CAVERNAS`: boatos das cavernas do Bosque e do reino dos anões, mais das patentes altas (General, Coronel, Major, Capitão), somados às falas da tropa.
- Teste: `JOGO=missaotest5` (SO=noite).


## 1.3.0 (28/12, aprovada): as 20 missões da Zaira e o selo do carimbo
- `data/missoes.json: quem.zaira` (porta 5160,7598; rostos em `assets/retratos/zaira_*`). 100 missões no jogo.
- Campos novos: `bebe` no alvo (ao aceitar, `Pocoes.current.vigor`), `tempo` também em `acha` e `traz`, `traz` com `h` (o material só cai na hora) e com `semgolpe` (levou golpe, o que levava estoura), `leva` para o `jupiter` (`ms.fala_jupiter()`, chamado no `hud.gd` antes da conversa), tipo `mistura` (ordem dos ingredientes; `missoes_ui.gd: _mistura`, abre ao falar com a dona; errou, puf e recomeça).
- Presente `receita`: poções de vida e mana curam x1,3 (`pocoes.gd`).
- **Selo**: na entrega, o Carimbo de Ouro desce e bate no cartão (`missoes_ui.gd: _carimba`, `BATE` 0,62 s), fica a marca de tinta (`marca_selo`) ou, na 20ª, o selo dourado (`selo_ouro`).
- Teste: `JOGO=missaotest6` (SO=noite). `missaotest4._vai_bosque` chama `torre.sincroniza()`.


## 1.3.1 e 1.3.2 (29/12, aprovadas): NPCs que andam e as falas da história
- **Falas da história** (`cidadao.gd: HISTORIA`, uma por cidadão, somada às falas de dia e de noite; 3ª fala do Magno em `dono_loja.gd`): a Lila (Espada Reluzente) avisou do dragão, foi presa e fugiu com o Bartolomeu; o rei Saul está estranho há 14 anos. Fonte: livro do Wattpad no Dropbox.
- **Caminhada**: `tools/npc_video.py NOME PASTA` (quadros 001.png... de um vídeo 1280x720 do Gemini, 5 vistas, fundo verde ou magenta) -> `assets/reino/anda_NOME.webp` (metade do tamanho do vídeo) e `data/anda_NOME.json` {alt, anda {n, nd, ini, q}, parado {n, q}}; vistas 5 a 7 espelhadas. A divisa entre as vistas é achada em cada quadro na coluna mais vazia entre os centros (1.3.2: corte fixo de 256 px cortava o braço do Seu Bento); verde sai por distância de cor (roupa verde fica verde).
- `scripts/npc_anda.gd` (sem `class_name`: a Cidade faz `preload` como `NpcAndaS`): QUEM, ALTURA (Íris 118 = Jin), PASSO 50, PASSADA 104; `marcha(p, rumo, dt)` e parado com respiração.
- **Passeios**: `tools/reino_passeios.py` -> `data/reino_passeios.json` (A* como as rondas). Na Cidade entram em `_rondas` com `passeio` e `espera` (parada de 5 a 13 s nas pontas); param com o Jin a menos de 140 px. Rosa, Bento, Bia e Caio de dia; `Rotina.PASSEIA` (Íris, Zaira, Brena) das 19h às 22h, com falas `Cidadao.PASSEIO` (a Íris conta do banco da Guilda). Na Guilda a Íris continua com escala 1,14.
- **Insígnia** (`missoes.gd: _marca`): fase do balanço fixa por nome (com `p.x` tremia), segue a posição do NPC, na altura `alt + 37`; a porta da loja fica sem insígnia enquanto a dona passeia.
- Teste: `JOGO=npctest` (SO=noite): fila com o Jin nas 8 vistas, andando, passeio de cada um, Íris na Guilda, vídeo da Rosa com a insígnia (`vid_rosa`).


## 1.3.3 (29/12, aprovada em 30/12): crianças andando e conversas entre os moradores
- **Crianças**: Nico, Téo, Mila e Lívia com caminhada do vídeo (`tools/npc_video.py`), passeios em `data/reino_passeios.json`; `npc_anda.gd: QUEM, ALTURA` (passada pela altura).
- **Conversas**: `scripts/papos.gd` (sem `class_name`, preload em `cidade.gd`). Dois moradores a menos de 112 px (e mais de 50) param, se olham e trocam falas curtas com emojis; depois passam um pelo lado do outro (`r.lado`). Acaba se o Jin fala com um deles ou se começa uma luta. Sozinhos, às vezes acenam para o Jin.
- **Textos**: `tools/papos_textos.txt` (até 32 letras por fala) -> `python3 tools/papos_textos.py` -> `data/papos.json`. **Emojis**: `tools/arte_emojis.py` (Noto Color Emoji, licença OFL) -> `assets/papos/emojis.png`.
- A insígnia de missão some enquanto o morador fala (`papos.falando`).
- Teste: `JOGO=papotest` (SO=noite, SO=longo), `JOGO=npctest`.


## Cavernas do Bosque de Âmbar (plano, 29/12; decisões do Samuel)
- **Entrada**: a boca de pedra com cipós já pintada na cordilheira norte (42.9930 N, 0.9279 L no medalhão).
- **10 andares**, cada um um labirinto enorme (várias cavernas, becos sem saída, lagoas, minas) e **um chefe por andar** (10). O chefe do 10º é o Golem de Âmbar, que dorme no cristal.
- **Reino dos Anões** no fim: do tamanho do Reino Nobre ou maior, cachoeiras, minas, vegetação; no teto um sol de âmbar **fraco de dia e aceso à noite**. Aprovou a passagem secreta: um beco do 10º andar tem uma fresta por onde a luz vaza só à noite. Imagem de referência dele: castelo no rochedo, pilar com estátua, ponte, forja à direita, vila e rio de lava.
- **Arte**: o interior das cavernas é por código, no sistema dos paredões (`tools/gerar_paredoes.py` + `pintar_paredoes.py`), com a borda parecida com a da colina do Bosque; do Gemini vêm só as peças (uma folha por andar). Protótipo em `/home/claude/cavernas-conceito/` (`cave2d.py`, `amostra.py`, `cena.py`; conceitos 3D em Blender: `lib.py`, `s*.py`).

## 1.4.0 (29/12, aprovada em 30/12): 1º andar das cavernas, "Galerias da Entrada"
- **Código**: `scripts/gruta.gd` (sem `class_name`; `interior.gd: GrutaS`). Cada andar é uma sala do Interior ("gruta1" em x 120320, 10240x7680). Para um andar novo: entrada em `ANDAR` do gerador, sala em `SALAS`/`_pecas` do Interior, `NOMES` na gruta, chave vazia em `Gelo.NASCE`, piso e música em `game_audio.gd`.
- **Entrada**: `gruta.gd: BOCA` (5910, -288) no Bosque; dentro, a boca fica ao norte com escada (desenho escolhido pelo Samuel) e a saída é por ela. `_vao` escurece à noite.
- **Arte**: `tools/gerar_gruta.py 1 [--planta]` (labirinto, trilhos, lagoas, peças, blocos, luz, colisão; ~4 min) e `tools/arte_gruta_pecas.py 1|1b|1c` (folhas do Gemini em `tools/grutas/`; pedras vão para a paleta da parede). Peça com número no fim é outro modelo da mesma. Depois de gerar: importar, pôr `compress/mode=1` e qualidade 0.86 nos blocos e mipmaps nas peças, importar de novo.
- **Monstros** por tipo de sala (`BICHOS`), nascem fora da tela; lá dentro é sempre noite para eles (`monsters.gd`).
- **Falta**: Tatu de Pedra (chefe; a sala só treme e avisa), descida para o 2º andar, carrinho que anda nos trilhos.
- Teste: `JOGO=grutatest` (SO=noite, SO=longo anda da entrada ao chefe).

## 1.4.1 (29/12, aprovada em 30/12): visual novo das cavernas (regras do Samuel)
- **Estilo**: ardósia fria facetada igual aos sprites; paredão é uma massa contínua com fendas verticais (nunca pedras empilhadas), só ao norte; lados e sul têm aro de blocos largos (42 e 57 px). `tools/gruta_rocha.py: Ardosia` (parede e aro), `massa` (rocha lascada atrás da entrada), `bisel` (arco e mureta), `bloco` (pedras com musgo), `chao`, `estaca`. As classes `Parede` e `Macico._janela` são tentativas anteriores.
- **Gerador** (`tools/gerar_gruta.py 1`, ~20 min em 2 processos): `--prova x y w h` monta um pedaço em /tmp/gruta_prova.png; `--paredes` faz o andar só com paredes, transparente. Contorno poligonal (`facetado`) e quinas finas chanfradas (`pontas`).
- **Objetos**: `cabe()` exige 16 px até parede/água e 12 px entre objetos; peça com `rx` 0 (planta, escora) não barra. Sombra de contato e halo em `gruta.gd`.
- **Boca em camadas**: `a1_boca` (paisagem) < `a1_arco` (contraluz, com o topo da mureta na frente do pé) < `a1_arco_luz` (fio dourado, some à noite); feixes nascem na soleira. Sem raízes na entrada.
- **Pedido para depois**: aplicar sombra de contato, luz, profundidade e distância entre objetos no jogo inteiro ("correção geral").

## 1.4.2 (29/12, aprovada em 30/12): arte do Gemini na entrada e nos cristais; pedras no tom do chão
- **Fachadas**: de dentro `a1_fachada` (`gruta.gd: _fachada`) e de fora `boca_fora` (`_fora`, na cordilheira do Bosque). Fontes em `tools/grutas/`.
- **Peças novas**: `pecas_1d` (âmbar de chão), `pecas_1e` (`veio1-8`, âmbar na parede), `pecas_1f` (`rocha1-8`, com musgo).
- **Ordem das artes** (a última não pode rodar duas vezes seguidas sobre a mesma arte): `arte_gruta_pecas.py 1`, `1b`, `1c` e `arte_gruta_sprites.py`, depois `arte_gruta_ardosia.py` (pedra no tom do piso, pé escuro com capim). Depois importar.
- **Pedras da entrada** ficam ao lado da mureta, nunca sobre a escada; rocha lança sombra na parede.
- **Corrigido**: tela preta de uns 9 s ao sair da caverna (`main.gd: ground_progress`).
- **Gerador**: rodar sozinho (~25 min); com outro trabalho pesado junto falta memória.

## 1.4.3 (30/12, aprovada em 30/12): pedra da fachada no andar todo, lagos afundados, slime raivosa, morcego e tatu
- **Entrada**: `tools/arte_gruta_pilha.py` (pedras embaixo do pé do arco e sombra da mureta), `tools/arte_gruta_musgo.py` (musgo no pé da escada). Camadas em `gruta.gd`: pilha -12 < rochas da entrada -11 < borda/fachada/musgo -10 < peças.
- **Pele da fachada**: `tools/gruta_blocos.py` recorta blocos da fachada; `gruta_rocha.py: Ardosia` veste o aro e as colunas com eles (`pele`).
- **Lagos**: `tools/arte_gruta_lagos.py 1` (lajes e paredinha que desce até a água; divisões quase retas) -> `a1_lago_K.webp` e `data/gruta_lagos_1.json`. Rodar depois do gerador.
- **Gerador e memória**: se cair, retomar com `RESTO=<epoch do começo> python3 tools/gerar_gruta.py 1` (1 processo, aproveita os blocos prontos).
- **Monstros da caverna** (`monsters.gd`, marca `cav`: nível do Jin, recompensa maior): `ambarraiva` (`tools/arte_slime_raiva.py`, `pulso()`), `morcego` (`tools/arte_morcego.py`, `_morcego`; dorme na parede do norte, voa por cima das peças), `tatu` (`tools/arte_tatu.py`, `_tatu`; ruge, garrada, golpe duplo, bola que quica, tonto na 2a batida). Quem mora onde: `gruta.gd: BICHOS`. O tatu NÃO é o chefe; o Samuel vai mandar a arte do chefe.
- Corrigido: chão aparecendo onde a rocha é maciça (blocos sem arte agora são tapados de preto).
- Teste: `JOGO=grutatest SO=slime` (slime, morcego, tatu e lago).

## 1.4.4 (30/12, aprovada em 30/12): Tatu de Pedra, chefe do 1º andar das cavernas
- **`scripts/chefe_tatu.gd`** (nó `gelo.tatu`; `gelo.mestre(tipo)` diz quem comanda cada chefe). Monstro `chefetatu` em `monsters.gd`: vida 960 (4x o Cristalizador), golpes 720 a 840 (2x). Acorda com o Jin a 430 do centro da sala; volta 30 min depois de vencido (`user://chefe_tatu.json`); se o Jin foge da sala ele volta a dormir com a vida cheia.
- **Golpes**: patada (até 3 seguidas), esmaga (onda e 5 a 8 fendas), bola (3 a 4 investidas). **Descontrole** a 75/50/25%: 3, 4 e 5 grades de "jogo da velha" cada vez mais rápidas; uma linha deitada e uma em pé passam sempre onde o Jin está; não leva dano; no fim cai tonto (dano 1,8x).
- **Arte**: `tools/arte_chefe_tatu.py`; vídeos em `/home/claude/chefe_tatu_{a,b,i,n}.mp4` (fora do repositório), desenhos em `tools/chefes/`. `i` = caminhada, `w` = corrida da fúria, `g` = golpe e rugido, `n` = nascimento (só de frente), `c` = fecha e bola. Sons `tatu_nasce/rugido/estrondo.ogg` vêm dos vídeos.
- **Tatu comum**: caminhada nova do vídeo (`/home/claude/tatu_anda.mp4`, `tools/arte_tatu.py`). Folhas do tatu e do morcego com 5 linhas (`esp` em `mon_sheets.json`: SO, O e NO são espelho).
- Corrigido: monstros da caverna ganhavam brilho azul das slimes de gelo.
- Teste: `JOGO=grutatest SO=chefe`. Se o teste instalado der "Illegal instruction", apagar `/tmp/up/casa4/.cache/mesa_shader_cache` e reinstalar a atualização.
- Falta: descida para o 2º andar quando ele cai (o 2º andar ainda não existe).

## 1.5.0 (30/12, aprovada em 30/12): Tatu Dourado, força a cada 30 níveis, Banco Real, correção geral, músicas das cavernas
- **Tatu Dourado** (era "Tatu de Pedra"): vida 1440 (6x o Cristalizador), golpes 960 a 1120, mais veloz, quatro descontroles (80/60/40/20%) com 3, 4, 5 e 6 grades; tonto por 3 s (2,4 na fúria).
- **`levels.gd: forca(nível)`** = 2 elevado a (nível/30): dobra vida e golpe de todos os monstros e chefes (30 = 2x, 60 = 4x, 90 = 8x), e também experiência e moedas. `TETO_GOLPE`: um golpe leva no máximo 60% da vida cheia. Monstro novo que não passa por `scale()` deve usar `Levels.forca`.
- **Banco**: `scripts/banco.gd` (cofre de 60 itens, 3% por dia de verdade sobre até 100 mil moedas, `user://banco.json`) e `banco_ui.gd`. Abre pelo balão do Aurélio, das 9h às 17h.
- **Correção geral**: `tools/contato.py` faz a sombra de contato pela silhueta (cidade `sombra/pe_*.png`, Bosque `ShadowPass.pe_de`); oclusão das árvores também à noite; luz do âmbar recortada sem degraus e sem vazar em volta do Jin (`amber_night.gdshader`); 28 frutíferas e 12 colmeias saíram de trás das árvores ou de cima da pedra; `tools/reino_ajustes2.py` separou peças da cidade.
- **Teste de fotos do jogo inteiro**: `JOGO=geraltest SO=bosque|cidade|salas|banco LUZ=day|night ZOOM PONTOS="x,y;x,y"`; `SO=muda` procura lugar para frutíferas escondidas.
- **Música**: `grutaA/B` (Amber Depths, do Samuel) nas cavernas e na jukebox.

## 1.6.0 (30/12, aprovada em 30/12): as 10 lojas com 100 itens, e mais lagos na caverna
- **Dados**: `scripts/itens_loja.gd` (os 100 itens; o cabeçalho explica os campos); entram em `Loot.IT`. Lista original em `docs/ITENS-DAS-LOJAS.md`; ícones por `tools/arte_itens_loja.py` (folhas em `tools/loja_itens/`).
- **Efeitos**: `scripts/efeitos.gd` (`main.efeitos`, `Loot.efe`); o resto do jogo pergunta com `Loot.ef("nome")`. Guarda em `user://efeitos.json` (melhorias, marco, tesouro, contrato, livro-caixa, efeitos longos). `Loot.N` cresce até 65 com as melhorias; `Banco.VAGAS` 60 ou 80.
- **Telas**: botão da moeda perto do dono (`pocao_bar.gd: _dona`) abre `mercado_ui.gd`; a prateleira fica em `loja_ui.gd: _prateleira` e serve também à Coruja (aba Magia) e ao Banco (aba Comprar). O último item usado vira botão em cima do analógico.
- **Mudou em relação à lista**: Pote dá moedas na hora; Pá faz surgir montinhos e cava parado em cima; Vela e Olho de Cristal com efeito parecido; Cofre Pessoal soma 20 vagas ao cofre grátis; Contrato usa caranguejo de dia e fungo ou tronco à noite; Guia mostra a vida em números; Pergaminho de Fogo dá o dobro de dano (a magia já não gasta mana).
- **Lagoas**: 4 -> 13 (`tools/mais_lagos.py`, uma vez só depois de `gerar_gruta.py`; depois `arte_gruta_lagos.py 1` e `mapa_gruta.py`). Nenhuma em sala com trilho.
- **Testes**: `JOGO=geraltest SO=lojas` (entra em todas, compra os 100), `SO=usa` (usa tudo), `SO=gruta PONTOS=...`.

## 1.7.0 (30/12, aprovada em 30/12): 2º andar das cavernas e a Salamandra Cega
- **Andar 2, Lagoas Escondidas** (`gruta2`, sala do Interior em x=133120): `PROC=1 python3 tools/gerar_gruta.py 2` (uns 70 min; 4 GB de memória por processo: não rodar outro trabalho pesado junto; `RESTO=<epoch>` refaz só os blocos que faltam; `--dados` refaz só o json), depois `arte_gruta_lagos.py 2`, `arte_gruta_boca2.py 2`, `mapa_gruta.py 2`. As peças, a fachada e o musgo são do andar 1 (`"arte": "1"` no json).
- **Águas correntes**: `tools/gruta_agua.py` (linha, beirada de lajes pintada nos blocos), json `rios` e `quedas`; no jogo `gruta.gd: _rio, _queda, raso, _aguas`, `gruta_rio.gdshader`, `gruta_queda.gdshader`. O riacho é raso (anda-se dentro; passo de água).
- **Descida**: `assets/cavernas/descida.webp` (`tools/arte_gruta_descida.py`, degraus da fachada). Abre na sala do Tatu quando ele cai (`gruta.abre_descida`, `_vista["gruta2_aberta"]`); depois da primeira visita ao 2º andar aparece o ATALHO na entrada do 1º.
- **Salamandra Cega**: cena `cenas/salamandra.tscn`, script `scripts/chefe_salamandra.gd` (todos os números no topo), vida em `monsters.gd` (`MON_T.salamandra`, 1900). Persegue o último som (`_escuta`). Estados: nasce, ruge, parada, anda, saliva, bafo, vai, cauda, desliza, morde, engasga, cansada.
- **Arte dela**: `tools/arte_salamandra.py w|pcrb|tsnj` + `arte_salamandra_folhas.py` (vídeos fora do repositório). Nas diagonais os pés do vídeo não mexiam: `passo()` dobra o desenho inteiro, sem recorte. Os olhos que o vídeo pôs são trocados pela pálpebra do próprio desenho. Efeitos: `arte_salamandra_efeitos.py`. Sons `assets/sfx/sal_*.ogg` tirados dos vídeos.
- Testes: `JOGO=salamandratest SO=anda|luta|desce`.
- **Albi, a primeira companheira** (tamanho fixo, o da slime verde do Bosque; `scripts/albi.gd`, `albi_tentaculo.gd`, `assets/albi`, `tools/arte_albi.py`): filhote albina de slime de Âmbar. Encontro no beco dos cristais do 2º andar (`LUGAR`): três slimes raivosas batem nela (`m.surra`, gancho em `monsters.gd`); vencidas, ela vira companheira (`user://albi.json`). Segue pelo rasto do Jin, atira gotas de âmbar, sobe de nível junto (`levels._level_up`). Fases em `FASES`: filhote, jovem (5), crescida (15), adulta (30): gotas, alcance, tentáculos que correm por baixo da terra e brotam no inimigo. O ataque usa a folha de 12 passos do Samuel (separada pelo corpo inteiro, sem corte reto). Teste: `JOGO=albitest`.
- **Correção da 1.4.4 à 1.6.0**: o Tatu Dourado soltava uma peça de `KEYS` com raridade "l", que não tinha nome Lendário: dava erro ao pegar e sumia ao reabrir o jogo. Agora `loot.gd` aceita essas peças como Lendárias (`VAL.l` = 9).
- **1.7.1 (30/12, aprovada em 30/12): um só padrão de água nas cavernas**, a pincelada da cachoeira e a espuma dela, em `scripts/gruta_agua_padrao.gdshaderinc` (queda, riacho e lagoa só mudam sentido, pressa e tom). A velocidade nunca pode variar com x (vira chiado com o tempo). Túnel da queda: `tools/arte_gruta_buraco.py` (4 anéis, os mesmos números no shader). `arte_gruta_lagos.py 2` abre a beirada em leque e grava `data/gruta_rios_2.json` (linha até a água, `b` boca, `q` quina; sempre do norte para o sul). `tools/gruta_veu.py PASTA` limpa os blocos já pintados (véu escuro, sombra e fecho da margem). Descida sem as pedras dos cantos e com musgo na linha do 1º degrau. Teste: `JOGO=salamandratest SO=agua`.
- **Experiência da Albi**: recebe a mesma do Jin e cada nível custa o dobro (`CUSTO` em `albi.gd`, `levels.gd: _albi_xp`); continua subindo com o Jin no 99.
- **Albi, comportamento**: Controle no nível 45 dela (`CONTROLE_*` em `albi.gd`: até duas slimes por 20 s, recarga 45 s; `aliada` no dicionário do monstro, `monsters.gd` passa o quadro para `albi.aliada`). Busca moedas e itens (`BUSCA`, `loot.gd: perto_da_albi, pega_albi`). Jin parado: ela roda em volta aos pulos e mostra emojis (`_humor()`). Teste: `JOGO=albitest` (inteiro) ou `SO=forca` (só ataque, tentáculos, Controle, moedas, Reino e Bosque).
- **Albi, próximos passos pedidos pelo Samuel**: sistema de habilidades e de equipamentos dela (ainda não começou).


## 1.8.0 (30/12, aguardando aprovação do Samuel): habilidades da Albi e as do Jin até o nível 40
- **Albi**: `scripts/albi_habil.gd` (12 habilidades, 5 graus, números em `texto()` e nas funções; `CUSTO` 1,1,2,2; `PEDE` 0,3,7,11 graus no caminho), tela `scripts/albi_ui.gd` (modo "albi" da `inv_ui.gd`, aberta pelo ícone do alto), ícones `assets/albi/hab/` (`tools/arte_albi_habil.py`, folha `tools/albi/habilidades.jpg`). Salva em `albi.json` (`hab`, `casulo`). Ganchos: `vitals.hurt` (escudo), `desmaio.gd` (casulo), `monsters.move` (gosma), `loot.do_monstro` (moedas). Use `load(...).atual`, não `preload`: com preload a referência circular dá outra cópia.
- **Experiência da Albi**: a mesma do Jin; o custo do nível dela cai quanto mais atrás ela está (`albi.gd: custo()`): ao lado do Jin custa o dobro, 30 níveis atrás custa 0,35.
- **Jin**: `Levels.teto_hab(lv)` = 10 + 10 a cada 30 níveis (20, 30, 40). Dano +15% por nível; recarga 4% até o 10 e 0,8% depois. Ícones na aba Habilidades, cor do número por faixa, e segurar o + repete.
- **Efeitos com a arte dos ícones** (pedido dele: "pegue sempre a textura das habilidades"): `tools/arte_albi_efeitos.py` tira da folha `assets/albi/ef/` (tentáculo endireitado numa tira, gota, respingo, terra, pedrinhas, baú, bolha). Tentáculo: espinha de 26 ossos com molas (`_mexe`), cercam o inimigo, base redonda e ondulada, nunca reta. Filme: `SO=tent QUAIS=tent N=46`.
- Teste: `JOGO=albitest SO=hab` (telas, as 12 habilidades, teto do Jin).
- **Falta**: equipamentos da Albi.
- **1.8.1**: efeito em folha que repete (`loop` em `data/vfx.json`) sem `until` nem `follow` agora acaba sozinho (`vfx.gd: spawn`, opção `dura`); eram os raios (`lightRing`, da Albi) e as miras (`targetMark`, do pulo dos monstros) esquecidos no chão. Molduras da árvore em Sprite2D (Control anda de pixel em pixel e tremia). Teste: `JOGO=albitest SO=sobra`.

## Próximo (pedido do Samuel, 30/12): Árvore Elemental
- 50 habilidades (Fogo, Água e Gelo, Raio, Terra e Âmbar, Vento; 10 cada) e 5 Ancestrais (fênix, leviatã, tigre, tartaruga, águia). Pedidos do Gemini enviados em 30/12: 10 ícones por folha (5x2, magenta), mais uma folha com as 5 Ancestrais. A ordem dos desenhos é a do pedido.
- **Troca com o Mago Júpiter, só quando esta árvore existir**: trocar pontos de passivas por pontos de atributos e vice-versa (ele já aprendeu as 50 passivas e tem 39 pontos sobrando).

## 1.9.0 (30/12, aprovada)
- Árvore Elemental: `scripts/elemental.gd` (regras, LISTA das 55, ESTILO, FOCO), `scripts/elemental_ui.gd` (tela, herda ArvoreUi), ícones `assets/hud/elemental.png` (`tools/arte_elemental.py`, folhas em `tools/elemental/`), teste `elementaltest`. os poderes prontos ficam em PRONTOS.
- Regras do Samuel: só abre com as 50 passivas; no máximo dois elementos; cada habilidade (e as Ancestrais) tem 10 níveis; água, raio, vento e fogo mudam o ESTILO do cachecol (fogo mais intenso), terra/âmbar só a cor; uns elementos são ataque, outros reforço/enfraquecimento; cada monstro e chefe terá um elemento.
- Cachecol: `Cachecol.cores()/tinge()`, estilos em `cachecol_fogo.gdshader` e `cachecol_chama.gdshader`. Primeiro elemento = pescoço, segundo = ponta.
- Aba Visual: chaves por peça (`Loot.mostra/aparece/troca_visual`, `user://visual.json`); só aparência.
- Aprovado: fraquezas Água > Fogo > Vento > Terra > Raio > Água, elemento de cada monstro, de onde vêm os pontos, troca com o Júpiter (1 passiva = 3 atributos).

## 1.9.1 (30/12, aprovada)
- Samuel aprovou: papéis, fraquezas (+50%), elementos dos monstros, pontos (1 de passiva por nível) e troca com o Júpiter (1 passiva = 3 atributos).
- `scripts/poderes.gd` (nó Poderes, ganchos em `Passivas.el`): elemento de cada monstro, selo ao lado da vida (`assets/hud/elem_mini.png`), os 19 poderes sempre ligados. Teste `podertest`.
- FALTAM os 31 poderes de luta (tipo "a") e as 5 Ancestrais: aparecem como "Em breve"; ao programar, pôr o id em `PRONTOS` (elemental.gd) e criar o botão na barra de luta.
- Ancestrais: ele vai gerar imagem e vídeo no Gemini (fundo preto, fantasmas translúcidos; preto vira transparência). Referências em envio/ref_*.png.
- Depois da 1.9.1 (vai na próxima): fogo do Jin não queima mais o monstro controlado pela Albi (`Passivas.queima`).

## 1.9.2 (30/12, aprovada)
- As 5 Ancestrais prontas com os vídeos do Samuel: `scripts/ancestrais.gd` (cenas), `scripts/ancestral_btn.gd` (botões acima do arco), `scripts/ancestral.gdshader`, `tools/arte_ancestrais.py PASTA [tigre]` (vídeos fora do repositório, em /home/claude/videos_ancestrais: v1 a v5, t1, t2), `data/anc_*.bin/json`, `assets/sfx/anc_*.ogg`, `assets/hud/anc_asa.png`. Teste `anctest` SO=x|fogo|agua|raio|terra|vento, NOITE=1.
- Mana 40, recarga 45 s. Tigre: rugido com raios, saltos, último salto em dobro. Fogo do Jin não queima mais aliado da Albi.
- FALTAM os 31 poderes de luta (tipo "a").

## 1.9.3 (30/12, aprovada pelo Samuel em 30/12)
- Os 6 poderes de luta do Fogo: `scripts/lutas.gd` (mana, recarga, mira, golpes; CUSTO por id), `scripts/poder_fogo.gd` (efeitos), `scripts/elem_chama.gdshader`, `tools/arte_poder_fogo.py` (peças tiradas dos ícones, `assets/elem/fogo_*.png`). Teste `lutatest` SO=fogo|fogo1.., NV, NOITE.
- Barra de luta com 4 lugares (`elemental.gd` barra/troca_barra; botão "Pôr na luta" na árvore); `ancestral_btn.gd` desenha poderes e Ancestrais.
- Para os próximos elementos: criar `scripts/poder_<elemento>.gd` com usa(i, nv), luzes(), brilho e _ob; pôr os ids em CUSTO e em PRONTOS.
- FALTAM 25: Água 7 (1,2,3,4,5,6,8), Raio 5 (1,2,3,4,7), Terra 7 (1,2,3,4,5,6,8), Vento 6 (1,2,3,5,7,8).

## 1.9.4 e 1.9.5 (aprovadas pelo Samuel em 30/12)
- 1.9.4: `lutas.conjura(e, tempo, tamanho, faz)` ergue o cajado (`player.conjura`), a esfera de luz cresce na ponta e o poder só sai quando ela enche; vale para todos os poderes e Ancestrais. Pedido feito no meio de golpe ou pulo espera até 1,1 s. Serpente mais fina e comprida.
- 1.9.5: Raio completo (`scripts/poder_raio.gd`, arte de `tools/arte_poder_raio.py`, `scripts/elem_plasma.gdshader`): Corrente, Lança do Trovão, Passo Relâmpago, Nuvem de Tempestade, Esfera de Plasma.
- Pontos depois do nível 99 (`levels.extra`, `UPADAS` = 270): 50 da árvore de passivas + 220 para dois elementos inteiros no nível 10 (confirmado pelo Samuel). Só dão ponto de passiva; o nível fica em 99. Teste: `JOGO=upadatest`.
- Faltam 20 poderes de luta: Água e Gelo 7, Terra e Âmbar 7, Vento 6.

## 1.9.6 (aprovada pelo Samuel em 31/12)
- Terra e Âmbar completa (`scripts/poder_terra.gd`, arte de `tools/arte_poder_terra.py`, `scripts/elem_areia.gdshader`): Estacas, Muralha (empurra os inimigos, o Jin passa), Tremor (atordoa), Raízes (prende; chefes menos tempo), Areia Movediça (puxa e usa `gosma` para a lentidão), Punho da Montanha, Avalanche (primeira pedra com força cheia, as outras 35%).
- Faltam 13 poderes de luta: Água e Gelo 7, Vento 6.

## 1.9.7 (aprovada pelo Samuel em 31/12)
- Muralha de Pedra com arte própria vista de cima (folha do Gemini de 31/12: deitada, em pé e diagonal; `tools/arte_poder_terra.py FOLHA`). `_ergue_muro` escolhe a vista pela direção do Jin; `scripts/elem_muro.gdshader` faz a parede subir de dentro do próprio rastro. A diagonal vai em 10 fatias, cada uma na sua profundidade; se uma copa cruza a parede, ela fica toda na frente. Teste: `JOGO=murotest` (oito direções).
- Nuvem de Tempestade viva: camadas e 14 rolos que giram (`raio_rolos.png`), relâmpagos por dentro, carga antes do raio, tranco, chuva com pingos no chão; forma-se e se desfaz.

## 1.9.8 (aprovada pelo Samuel em 31/12)
- Fogo pintado que se mexe (`scripts/elem_fogo.gdshader`): meteoros, lança de fogo, erupções do vulcão e estouros. O meteoro cai em 0,92 s (`QUEDA`), acelerando, com brasas e duas labaredas soltas atrás.
- Serpente viva: cabeça em três peças (`fogo_cobra_cranio/queixo/goela.png`), mandíbula gira em `DOBRA`; boca fechada sem inimigo, entreabre a 250 e escancara no bote, fecha na mordida; língua bífida que sai e volta; chamas no lombo; passeia devagar e acelera no bote; sibilo. Teste: `JOGO=cobratest`.

## 1.9.9 (aprovada pelo Samuel em 31/12, menos a Onda Gigante, refeita na 1.9.10)
- Água e Gelo completa (`scripts/poder_agua.gd`, arte de `tools/arte_poder_agua.py`, shaders `elem_agua`, `elem_giro`, `elem_geada`, `elem_neve`): Lâmina d'Água (vai e volta), Onda Gigante (carrega os inimigos; chefes aguentam), Névoa do Lago (`monsters.nevoa`: os bichos perdem o Jin de vista, os chefes não), Espinhos de Gelo (fere e deixa 35% lento por 2,5 s), Prisão de Gelo (congela o de mais vida; estoura e fere), Redemoinho, Nevasca. Teste de perto: `JOGO=aguatest SO=1..8`.
- Faltam 6 poderes de luta: Vento (1,2,3,5,7,8).

## 1.9.10 (aprovada pelo Samuel em 31/12)
- Onda Gigante refeita: não é mais figura, é uma superfície de água (`elem_onda.gdshader` + `_malha/_faz_onda/_onda` em `poder_agua.gd`). O corte da onda passa por três formas no vértice (inchada, enrolada com tubo, quebrada), do meio para as pontas; os quadrados da malha vão ordenados por profundidade (chão y + altura) para cada uma das 16 direções; 8 pedaços na fila de profundidade. Quebra em `QUEBRA` = 1,18 s. 40% da força no contato, 60% na quebra. Espuma no chão: `elem_espuma.gdshader`. Teste: `JOGO=aguatest SO=2 DIR=graus`.

## 2.0.0 (aprovada): Árvore Elemental completa (55 poderes)
- Vento (`scripts/poder_vento.gd`, arte de `tools/arte_poder_vento.py`, shaders `elem_ar` e `elem_tornado`): Lâminas de Vento, Asas de Vento (`player.voa`: 32% mais rápido e fora do alcance de quem está no chão; os chefes alcançam), Tornado (funil em malha; ergue até 6 inimigos com `m.z`, larga e eles caem; chefes não sobem), Flecha de Ar (`leva` empurra longe), Bolha de Ar, Mergulho do Falcão (`player.voa` até 168, invulnerável, cai em cima do alvo).
- O vento é feito de `_sopro` (fios que correm e se enrolam), `_folhas` e `_poeira`.
- `aguatest` agora serve para todos: `EL=vento DIR=graus`.
- Ideias que ficaram: equipamentos da Albi, andares 3 a 10.
- Falcão: a testa e as costas tinham "mordidas" no recorte, corrigidas na 2.0.0. O Samuel vai gerar arte nova (folha em 5 direções e depois vídeo: bate asas, mergulha, abre as garras, fundo magenta); trocar o falcão quando chegar.
- Depois da 2.0.0 (vai na próxima): `cachecol.gd` usa `has_meta` antes de ler "elem" (só sujava o log).

## 2.0.1 (aprovada): falcão animado pelo vídeo do Samuel
- `tools/arte_falcao_video.py falcao.mp4` -> `assets/elem/falcao_0..4.webp` + `data/falcao.json` (0 frente ... 4 costas; esquerda = espelho). Só a direção em uso é carregada, em segundo plano.
- `_falcao_quadro`: bate as asas, fecha, mergulha, abre as garras no golpe e vai embora voando. Alvo acima do Jin: ataque rasante (dir 3 e 4), para não cair de ré.
- Corrigido: depois do golpe o cajado podia ficar erguido (`conjura` era refeito).
- A caminho: cabeça da Serpente de Fogo em 5 direções (folha e vídeo do Gemini, fundo AZUL); o corpo continua por código.

## 2.0.2 (aprovada): Serpente de Fogo com a cabeça do vídeo do Samuel
- `tools/arte_serpente_video.py serpente.mp4` -> `assets/elem/serpente.webp` (cabeça em 5 direções: calma, língua, abre, aberta, morde), `serpente_pele.png` e `data/serpente.json`. De costas a boca não aparece (o vídeo virava o rosto), então usa a pose calma.
- A pele do corpo são as escamas do pescoço da própria arte (quadro de costas, desenrolado e sem sombra); a barriga é por código.
- `_desenha_cobra`: o corpo é um cilindro (uma malha só); `vira` mostra a barriga quando o trecho está de lado. O corpo nasce do corte do pescoço (`corte`, `meia` no json) e alcança o caminho aos poucos, sem dobrar. Cabeça erguida, sombra embaixo, chão achatado (0,64).
- Espírito de fogo (pedido do Samuel): `elem_espectro.gdshader` deixa o corpo meio transparente com véus e veios em brasa; `_desenha_aura` é o contorno que brilha, `_desenha_crina` as chamas atrás e `_desenha_lambe` as da frente; o rabo se desfaz em fogo; quatro luzes ao longo do corpo.

## 2.0.3 (aprovada): Vulcão e Raízes que Prendem com as artes e vídeos do Samuel
- `tools/arte_vulcao_raizes.py PASTA [vulcao|raizes]` (vulcao.jpg, vulcao.mp4, raizes.mp4).
- Vulcão: a rocha é a imagem; a lava dos rios corre por `elem_lava.gdshader` com `vulcao_fluxo.png` (direção da correnteza, achada andando por dentro da lava a partir da cratera); o jato é um `Filme` (data/vulcao.bin) só com a lava, sem a rocha: ini, meio que se repete conforme a duração, sai. Gotas, respingo e poça usam a lava do vídeo; a poça esfria até virar pedra. Nasce atrás do alvo.
- Raízes: `raizes.webp` + `data/raizes_prendem.json` (NÃO usar data/raizes.json: é das árvores). O sumiço do vídeo tocado ao contrário é o brotar. Pedaços correm pelo chão em sequência; a gaiola tem parte de trás e da frente, aperta de tempos em tempos.
