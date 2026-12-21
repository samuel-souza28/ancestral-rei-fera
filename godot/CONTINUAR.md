# Para continuar (passagem de trabalho, 21/12/2026, tarde)

Versão atual: **0.9.17** (código 26) em `export_presets.cfg` e `project.godot`.

## Pronto e testado (APKs 0.9.10 a 0.9.17 já entregues)
- **Mapa de Gaia** (`scripts/mapa_mundo.gd`, dados `data/gaia.json`): aberto pelo ícone de mapa-múndi
  (`assets/hud/icone_mapa_mundi.png`) dentro do mapa do medalhão (`scripts/hud_top.gd`). Camadas, névoa,
  painel da região, medalhões rúnicos animados (`assets/mapa/icones/`), duas rosas dos ventos (norte e a do
  Jin, que aponta para o medalhão da região onde ele está). Teste: `--mundotest=pasta`.
- **Jin atrás dos troncos**: furo da copa só nas folhas (`tree_solid.gdshader`, `tree_amber_hole.gdshader`,
  máscaras `assets/amber/trunk_8..10.png`); ordem por coluna do polígono do tronco
  (`main.gd: _sort_trees_jin`). Teste automático: `--ordemtest=pasta` (0 erros em 213 posições).
- **Luz do âmbar à noite tapada pelas árvores da frente**: mapa de profundidade
  (`night_lights.gd: build_depth`, `amber_depth.gdshader`).

## Cordilheiras ao norte e ao leste do Bosque (0.9.17, testadas no jogo, falta o Samuel ver no Redmi)
Decisões do Samuel: "misto" no norte (paredão alto que não se sobe + patamar de baixo com escadas); manter a
saída leste com uma passagem. 21/12 à tarde, vendo a 0.9.16: **só a montanha cinza** (a marrom/bege de topo
verde liso saiu do jogo, inclusive a original da v508 que ficava em x 12300); a faixa leste toda de pedra
cinza; **paredões mais altos**; a borda de cima também de montanha até o canto leste (por cima da colina e
do lago). Ele marcou as bordas com linhas pretas em 3 fotos.
- `tools/gerar_cordilheira.py` (amostra: só a cinza): monta cada patamar como camada (1, 2, 3 empilhadas)
  com os ladrilhos de 32 px da cinza escolhidos pela vizinhança 3x3. Paredes com altura por patamar
  (`ALT`: patamar 1 = 3 ladrilhos, 192 px, com escadas de 3; paredões 2 e 3 = 4 ladrilhos, 256 px). Numa
  parede alta, a 1ª e a última fileira vêm da amostra como numa parede de 2 e as do meio são o miolo
  (32 linhas com deslocamento 8 a 20) de outro par de parede reta da amostra, para não repetir.
  - `norte` (x 0..7808, y -256..704, 4 fileiras acima do mundo): até x 5888 paredão (topo fora da tela) +
    patamar 1 com pelo menos 192 px para andar + parede de 192 px; escadas em x 916, 2580 e 4308. Depois,
    só o paredão por cima da colina e do lago, com o pé subindo onde a colina chega perto do topo (lê
    `hill_flags.bin` e `river_zones.bin`). O patamar 1 fica a 32 px do rio.
  - `leste` (x 7808..8960, y 0..4608): patamar 1 na faixa inteira (menos a passagem livre em y 2828..3200)
    com cristas do patamar 2 empilhadas a cada 5 fileiras (1 de topo + paredão de 4, pé ondulado); escada em
    x 8212 da passagem até uma beirada de 320 px ao norte; no canto de cima encosta na norte.
  - Rodar: `python3 tools/gerar_cordilheira.py --previa /tmp/previa` (grava também a foto com fundo verde).
- Depois de gerar, sempre: `python3 tools/limpar_sob_montanhas.py --originais <pasta>` (originais do commit
  037a578: `git show 037a578:godot/data/<arquivo>.json`; na 0.9.17 tirou 38 árvores, 990 plantas etc.) e
  `git show 037a578:godot/assets/hud/worldmap.png > assets/hud/worldmap.png` +
  `python3 tools/mapa_com_cordilheiras.py` (mapa da área).
- Bichos: `bushes_rabbits._grilo_spot_ok` recusa pedra (vale para arbustos, coelhos, grilos, esquilos e lobos).
- Teste `--cordtest=pasta`: 11 casos (escadas do norte, paredão, parede pelo chão, patamar curto e de ponta a
  ponta, paredão do lago, passagem leste nos dois sentidos, bloqueio fora dela, escada da passagem) e lista o
  que ficou em cima da pedra. 21/12: 0 erros. `CORD_DEBUG=1` mostra o que bloqueou um caso que falhou.
- Desempenho (`--stuttertest=arquivo,norte`): igual com e sem as cordilheiras, medido na mesma hora
  (6,5 a 6,8 ms x 6,5 ms nesta máquina, que estava mais lenta que de manhã).

## Testes (rodam com Godot 4.8 em xvfb)
`--mundotest=`, `--arvoretest=`, `--troncotest=`, `--ordemtest=`, `--bordatest=`, `--panoramatest=`, `--cordtest=`, `--mtntest=`
(todos em `scripts/*test.gd`, ligados em `main.gd`).

## APK
Receita no `LEIA-ME.md`. A keystore e a senha estão no Drive do Samuel (pasta do APK 0.9.9) e nos arquivos
do projeto do Claude (pasta `ancestral/godot/assinatura`); nunca colocar no repositório. Sempre a mesma chave,
senão o Samuel precisa desinstalar. Num contêiner novo o Godot 4.8 também pede nas configurações do editor
`export/android/java_sdk_path` (o JDK 21 do sistema serve) e uma keystore de depuração qualquer
(`export/android/debug_keystore`, só para passar na checagem). A 0.9.16 e a 0.9.17 têm o mesmo certificado da 0.9.9.
