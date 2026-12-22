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
