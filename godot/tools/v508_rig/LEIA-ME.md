# Bancada da v508 (rodar o jogo HTML no Node para exportar dados e tirar fotos)

1. `npm i jsdom @napi-rs/canvas canvas` numa pasta de trabalho e copie `harness.js` para ela.
2. `python3 -I extrair_imagens.py ../../web_v508/index.html /tmp/v508x` e faça `ln -s .../web_v508/assets /tmp/v508x/assets`.
3. `node --max-old-space-size=9000 harness.js /tmp/v508x/index.html SAIDA '{"coarse":true,"warmFrames":60,"post":"export_world.js","shots":[{"name":"x","eval":"player.x=1000;player.y=1250;","frames":90}]}'`

Scripts de exportação (rodam dentro da página, depois do boot): export_world.js (world.json), export_ground.js (campos do rio + blocos de referência do chão), export_river.js (blocos do rio), export_zones.js (zonas e troncos), export_tg.js (capim alto), export_log.js.
Funções disponíveis dentro da página: `__save(nome, canvas)`, `__saveBin(nome, Uint8Array)`, `__writeText(nome, texto)`, `__log(...)`.
