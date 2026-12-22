# Para continuar (passagem de trabalho, 21/12/2026, tarde)

Versão atual: **0.9.19** (código 28) em `export_presets.cfg` e `project.godot`.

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

## Paredões esculpidos (0.9.19, 21/12 à noite; falta o Samuel ver no Redmi)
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
