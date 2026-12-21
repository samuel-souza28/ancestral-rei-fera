# Para continuar (passagem de trabalho, 21/12/2026, tarde)

Versão atual: **0.9.18** (código 27) em `export_presets.cfg` e `project.godot`.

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

## Cordilheiras ao norte e ao leste do Bosque (0.9.18, testadas no jogo, falta o Samuel ver no Redmi)
Decisões do Samuel: "misto" no norte (paredão alto que não se sobe + patamar de baixo com escadas); manter a
saída leste com uma passagem; **só pedra cinza** (nada de montanha marrom/bege de topo verde liso).
Histórico de 21/12: a 0.9.16 tinha a leste marrom; a 0.9.17 refez tudo (paredões mais altos, faixa leste de
cristas empilhadas, norte até o canto) e ele **não gostou**: pediu voltar à 0.9.16, **mesmas formas e
tamanhos, sem aumentar a montanha**, trocando só a marrom pela cinza. A 0.9.18 é exatamente isso.
- `tools/gerar_cordilheira.py` (só a amostra cinza; ladrilhos de 32 px escolhidos pela vizinhança 3x3, paredes
  de 2 ladrilhos, patamares empilhados em camadas):
  - `norte` (x 0..5888, y 0..640): idêntica à 0.9.16 (mesmos pixels). Escadas em x 916, 2580 e 4372.
  - `leste` (x 7840..8992, y 0..4600): a forma da 0.9.16 com peças cinza. Passagem livre em y 2764..3136,
    escada em x 8244 para o patamar 1 do lado norte.
  - `corredor` (x 12300, y 1700): a antiga montanha marrom da v508, mesma forma e escadas, com peças cinza.
    A marrom original (png, níveis e dados) fica só como forma em `tools/forma_marrom/` (com .gdignore, fora
    do APK); `forma_de()` tira dela os patamares e as escadas.
  - A cinza original da v508 fica em x 9600.
  - Rodar: `python3 tools/gerar_cordilheira.py --previa /tmp/previa`. A norte sai com os mesmos pixels da
    0.9.16 mas o PNG comprime diferente: se não mudar a norte, volte os arquivos dela do git.
- Depois de gerar: `python3 tools/limpar_sob_montanhas.py --originais <pasta>` (originais do commit 037a578,
  `git show 037a578:godot/data/<arquivo>.json`) e `git show 037a578:godot/assets/hud/worldmap.png >
  assets/hud/worldmap.png` + `python3 tools/mapa_com_cordilheiras.py` (mapa da área; só a norte cabe nele).
  Na 0.9.18 os dados e o mapa ficaram iguais aos da 0.9.16.
- Bichos: `bushes_rabbits._grilo_spot_ok` recusa pedra (arbustos, coelhos, grilos, esquilos e lobos).
- Teste `--cordtest=pasta`: 11 casos (escadas do norte, paredão, parede pelo chão, patamar, passagem leste nos
  dois sentidos, bloqueio fora dela, escada da passagem, escada e parede da montanha do corredor) e lista o
  que ficou em cima da pedra. 21/12 (0.9.18): 0 erros. `CORD_DEBUG=1` mostra o que bloqueou um caso.
  `--bordatest` tira fotos das bordas e da montanha do corredor.
- Desempenho medido na 0.9.16 (mesmos tamanhos): igual com e sem as cordilheiras.
- O gerador de paredões altos da 0.9.17 (altura por patamar, miolo da parede) está no commit d2f8052, se um
  dia for útil.

## Testes (rodam com Godot 4.8 em xvfb)
`--mundotest=`, `--arvoretest=`, `--troncotest=`, `--ordemtest=`, `--bordatest=`, `--panoramatest=`, `--cordtest=`, `--mtntest=`
(todos em `scripts/*test.gd`, ligados em `main.gd`).

## APK
Receita no `LEIA-ME.md`. A keystore e a senha estão no Drive do Samuel (pasta do APK 0.9.9) e nos arquivos
do projeto do Claude (pasta `ancestral/godot/assinatura`); nunca colocar no repositório. Sempre a mesma chave,
senão o Samuel precisa desinstalar. Num contêiner novo o Godot 4.8 também pede nas configurações do editor
`export/android/java_sdk_path` (o JDK 21 do sistema serve) e uma keystore de depuração qualquer
(`export/android/debug_keystore`, só para passar na checagem). A 0.9.16, a 0.9.17 e a 0.9.18 têm o mesmo certificado da 0.9.9.
