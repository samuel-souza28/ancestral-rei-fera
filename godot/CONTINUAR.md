# Para continuar (passagem de trabalho, 21/12/2026)

Versão atual: **0.9.15** (código 24) em `export_presets.cfg` e `project.godot`.

## Pronto e testado (APKs 0.9.10 a 0.9.15 já entregues)
- **Mapa de Gaia** (`scripts/mapa_mundo.gd`, dados `data/gaia.json`): aberto pelo ícone de mapa-múndi
  (`assets/hud/icone_mapa_mundi.png`) dentro do mapa do medalhão (`scripts/hud_top.gd`). Camadas, névoa,
  painel da região, medalhões rúnicos animados (`assets/mapa/icones/`), duas rosas dos ventos (norte e a do
  Jin, que aponta para o medalhão da região onde ele está). Teste: `--mundotest=pasta`.
- **Jin atrás dos troncos**: furo da copa só nas folhas (`tree_solid.gdshader`, `tree_amber_hole.gdshader`,
  máscaras `assets/amber/trunk_8..10.png`); ordem por coluna do polígono do tronco
  (`main.gd: _sort_trees_jin`). Teste automático: `--ordemtest=pasta` (0 erros em 213 posições).
- **Luz do âmbar à noite tapada pelas árvores da frente**: mapa de profundidade
  (`night_lights.gd: build_depth`, `amber_depth.gdshader`).

## Em andamento: montanhas ao norte e ao leste do Bosque (NÃO testado no jogo ainda)
Decisões do Samuel: usar as peças das montanhas cinza e marrom; "misto" (paredão alto que não se sobe +
patamar de baixo com escadas); manter a saída leste com uma passagem.
- `tools/gerar_cordilheira.py`: aprende os ladrilhos de 32 px das montanhas cinza/marrom e monta cada
  patamar como camada (1, 2, 3 empilhadas). Gera `assets/mountains/norte.png` + `data/mtn_norte.bin`
  (x 0..5888, y 0..640, cinza, 3 escadas para o patamar 1) e `leste.png` + `mtn_leste.bin`
  (x 7840..8992, y 0..4600, marrom, passagem em y ~2624..3072 com 1 escada). Reescreve
  `data/mountains.json` e move a cinza para x 9600 e a marrom para x 12300.
  Rodar: `python3 tools/gerar_cordilheira.py --previa /tmp/previa`
- `tools/limpar_sob_montanhas.py --originais <pasta com os json originais>`: tira árvores, plantas,
  ninhos, colmeias, insetos, pássaros e capim que ficariam em cima das montanhas (já rodado: 28 árvores,
  709 plantas etc.). Os originais estão no commit anterior a este (use `git show HEAD~1:godot/data/...`).
- **Falta**: importar no Godot, testar no jogo (fotos das bordas; andar: subir as escadas do norte,
  bater no paredão, atravessar a passagem leste, ser bloqueado fora dela), ajustar e gerar o APK 0.9.16.
  O jogo não precisa de código novo para as montanhas: `scripts/mountains.gd` já lê qualquer entrada
  de `data/mountains.json` (níveis por pixel, escadas e `segs`, a pedra que cobre o Jin).

## Testes (rodam com Godot 4.8 em xvfb)
`--mundotest=`, `--arvoretest=`, `--troncotest=`, `--ordemtest=`, `--bordatest=`, `--panoramatest=`
(todos em `scripts/*test.gd`, ligados em `main.gd`).

## APK
Receita no `LEIA-ME.md`. A keystore e a senha estão no Drive do Samuel (pasta do APK 0.9.9);
nunca colocar no repositório.
