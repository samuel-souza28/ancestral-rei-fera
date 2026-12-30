"""Folha de emojis dos balõezinhos dos NPCs (scripts/papos.gd): Noto Color Emoji (Google, licença Apache 2.0 / OFL) desenhada no Chrome em 128 px.
Uso: python3 tools/arte_emojis.py -> assets/papos/emojis.png (10 colunas) e data/papos_emojis.json {nome: índice}"""
import json, os
from playwright.sync_api import sync_playwright
E = dict(oi='👋', feliz='😄', riso='😂', pisca='😉', amor='❤️', pensa='🤔', uau='😮', chora='😢', bravo='😠', sono='😴', musica='🎵', peixe='🐟', flor='🌸', pao='🍞', coroa='👑', espada='⚔️', escudo='🛡️', carta='✉️',
         quem='❓', opa='❗', moeda='🪙', caneca='🍺', estrela='⭐', martelo='🔨', pocao='🧪', corre='🏃', lobo='🐺', gato='🐱', dragao='🐉', sol='☀️', chuva='🌧️', lua='🌙', livro='📖', leite='🥛', milho='🌽', olhos='👀', segredo='🤫',
         legal='😎', palmas='👏', acordo='🤝', fantasma='👻', timido='😊', lingua='😜', suor='😅', borboleta='🦋', sopa='🍲', sabao='🫧', torta='🥧', raiva='💢', coelho='🐰')
os.makedirs('assets/papos', exist_ok=True); N = 10; L = (len(E) + N - 1) // N
h = ''.join(f'<div style="position:absolute;left:{i % N * 128}px;top:{i // N * 128}px;width:128px;height:128px;font:98px/128px Noto Color Emoji;text-align:center">{e}</div>' for i, e in enumerate(E.values()))
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome'); g = b.new_page(viewport={'width': N * 128, 'height': L * 128}); g.set_content(f'<meta charset=utf8><body style="margin:0;background:transparent">{h}'); g.wait_for_timeout(500); g.screenshot(path='assets/papos/emojis.png', omit_background=True)
json.dump({k: i for i, k in enumerate(E)}, open('data/papos_emojis.json', 'w'))
