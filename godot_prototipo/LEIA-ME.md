# Ancestral: Rei Fera — protótipo no Godot 4.8

Teste de migração do jogo (HTML/Canvas, v508) para o Godot, para medir se o travamento no Redmi 15 some.

## O que tem
- Bosque de Âmbar (área base 3000 × 2300 da v508): chão com os ladrilhos do jogo (grama, folhagem, terra), remendos de terra, ~540 plantas e ~1000 touceiras.
- As 62 árvores com a mesma regra de posição da v508 (`createForest`, semente 71931): pinheiros balançando (8 quadros) e árvores de âmbar; clareira no centro.
- Jin com as folhas da v508: andar (v504), correr (v506) e parado coçando a cabeça (v503), 8 direções, quadro guiado pela distância andada.
- Analógico de runas e botão de correr com a arte do jogo; teclado (setas + Shift) no computador.
- Colisão nos troncos com os polígonos de base da v508 (`TREE_BASE_POLY`, `AMBER_META.poly`).
- Câmera com zoom 0,7 (Médio) e o Jin a 58% da altura da tela, presa às bordas do mapa.
- Medidor no canto: FPS, tempo médio do quadro, pior quadro dos últimos 5 s, resolução de desenho.
- Botão "Qualidade": Nítida (resolução cheia da tela) ou Leve (desenha em 787 × 384 e amplia, como a qualidade Baixa da v508).

Fora do protótipo: luz do dia/noite, sombras do sol, rio, animais, brilho do âmbar, mochila, combate, sons.

## Como gerar o APK (sem Android SDK)
1. Godot 4.8 estável + modelos de exportação (`android_release.apk`).
2. O Godot exige uma pasta de SDK: basta uma pasta com `platform-tools/`, `platforms/android-36/`, `cmdline-tools/latest/` e `build-tools/36.1.0/apksigner`, onde `apksigner` chama `python3 tools/apksign_v2.py "$@"` (assinatura v2 em Python).
3. Apontar `export/android/android_sdk_path` das configurações do editor para essa pasta.
4. `GODOT_ANDROID_KEYSTORE_RELEASE_PATH=... _USER=... _PASSWORD=... godot --headless --path . --export-release Android build/ancestral_rei_fera_godot.apk`

As folhas grandes do Jin são importadas como textura comprimida de GPU (ETC2); o resto fica sem perda.
