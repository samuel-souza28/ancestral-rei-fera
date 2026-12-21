# Para continuar (passagem de trabalho, 21/12/2026, tarde)

Versão atual: **0.9.16** (código 25) em `export_presets.cfg` e `project.godot`.

## Pronto e testado (APKs 0.9.10 a 0.9.16 já entregues)
- **Mapa de Gaia** (`scripts/mapa_mundo.gd`, dados `data/gaia.json`): aberto pelo ícone de mapa-múndi
  (`assets/hud/icone_mapa_mundi.png`) dentro do mapa do medalhão (`scripts/hud_top.gd`). Camadas, névoa,
  painel da região, medalhões rúnicos animados (`assets/mapa/icones/`), duas rosas dos ventos (norte e a do
  Jin, que aponta para o medalhão da região onde ele está). Teste: `--mundotest=pasta`.
- **Jin atrás dos troncos**: furo da copa só nas folhas (`tree_solid.gdshader`, `tree_amber_hole.gdshader`,
  máscaras `assets/amber/trunk_8..10.png`); ordem por coluna do polígono do tronco
  (`main.gd: _sort_trees_jin`). Teste automático: `--ordemtest=pasta` (0 erros em 213 posições).
- **Luz do âmbar à noite tapada pelas árvores da frente**: mapa de profundidade
  (`night_lights.gd: build_depth`, `amber_depth.gdshader`).

## Cordilheiras ao norte e ao leste do Bosque (0.9.16, testadas no jogo, falta o Samuel ver no Redmi)
Decisões do Samuel: usar as peças das montanhas cinza e marrom; "misto" (paredão alto que não se sobe +
patamar de baixo com escadas); manter a saída leste com uma passagem.
- `tools/gerar_cordilheira.py`: aprende os ladrilhos de 32 px das montanhas cinza/marrom e monta cada
  patamar como camada (1, 2, 3 empilhadas). Gera `assets/mountains/norte.png` + `data/mtn_norte.bin`
  (x 0..5888, y 0..640, cinza, 3 escadas para o patamar 1 em x 916, 2580 e 4372) e `leste.png` +
  `mtn_leste.bin` (x 7840..8992, y 0..4600, marrom, passagem livre em y 2764..3136 e 1 escada em x 8244
  para o patamar 1 do lado norte). Reescreve `data/mountains.json` e move a cinza para x 9600 e a marrom
  para x 12300. Rodar: `python3 tools/gerar_cordilheira.py --previa /tmp/previa`
- `tools/limpar_sob_montanhas.py --originais <pasta com os json originais>`: tira árvores, plantas,
  ninhos, colmeias, insetos, pássaros e capim que ficariam em cima das montanhas (já rodado; originais no
  commit 037a578, `git show 037a578:godot/data/...`).
- `tools/mapa_com_cordilheiras.py`: desenha a cordilheira norte no mapa da área (`assets/hud/worldmap.png`);
  a leste fica fora do mapa (x >= 7835). Rodar de novo depois de mudar as cordilheiras.
- Bichos: `bushes_rabbits._grilo_spot_ok` recusa pedra (`mountains.code != 0` no ponto e a 14 px); vale
  para arbustos, coelhos, grilos, esquilos e lobos. Monstros e onças já usavam `creature_free`.
- Teste `--cordtest=pasta` (scripts/cordtest.gd): 9 casos (subir e descer as escadas do norte, paredão do
  patamar 2, parede do patamar 1 pelo chão, andar no patamar, atravessar a passagem leste nos dois sentidos,
  ser bloqueado fora dela, escada da passagem) e no fim lista o que ficou em cima da pedra. 21/12: 0 erros;
  sobram só folhas caindo, um inseto voando na borda e o desenho da árvore de âmbar de x 1401 (o pé
  dela fica no chão, em y 621): normal.
- `--mtntest` atualizado para a cinza em x 9600 (parede 10752,2445; patamar 10388,1670, iguais à v508 + 1300).
- Desempenho (`--stuttertest=arquivo,norte` = trajeto pela borda norte e pela passagem): 4,4 a 4,6 ms
  por quadro com as cordilheiras, 4,2 ms sem elas (máquina daqui); o resto do mundo igual (3,9 ms).
- **Em aberto (perguntar ao Samuel)**: os topos da cordilheira leste são o verde liso das peças marrons
  (igual ao topo da montanha marrom original); de perto parece vazio. Opção: pintar o topo com a grama do
  chão do jogo ou pôr plantas/pedras em cima. Não mexido até ele escolher.

## Testes (rodam com Godot 4.8 em xvfb)
`--mundotest=`, `--arvoretest=`, `--troncotest=`, `--ordemtest=`, `--bordatest=`, `--panoramatest=`, `--cordtest=`, `--mtntest=`
(todos em `scripts/*test.gd`, ligados em `main.gd`).

## APK
Receita no `LEIA-ME.md`. A keystore e a senha estão no Drive do Samuel (pasta do APK 0.9.9) e nos arquivos
do projeto do Claude (pasta `ancestral/godot/assinatura`); nunca colocar no repositório. Sempre a mesma chave,
senão o Samuel precisa desinstalar. Num contêiner novo o Godot 4.8 também pede nas configurações do editor
`export/android/java_sdk_path` (o JDK 21 do sistema serve) e uma keystore de depuração qualquer
(`export/android/debug_keystore`, só para passar na checagem). A 0.9.16 tem o mesmo certificado da 0.9.9.
