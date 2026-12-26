#!/usr/bin/env python3
"""Escreve os .import das peças do Reino Nobre (compressão com perda leve; sem isso o APK passa do limite de envio). Rodar antes de importar."""
import glob, os
b = open('assets/arvores/carvalho_copa.png.import').read(); par = b[b.index('[params]'):]
for f in glob.glob('assets/reino/**/*.*', recursive=True) + glob.glob('assets/hud/mapas/reino*.webp'):
    if f.endswith('.import') or os.path.exists(f + '.import'): continue
    q = par if f.endswith('ruas.png') else par.replace('compress/mode=0', 'compress/mode=1').replace('compress/lossy_quality=0.7', 'compress/lossy_quality=0.82')
    open(f + '.import', 'w').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://%s"\n\n%s' % (f, q))
