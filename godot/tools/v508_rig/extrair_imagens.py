# Tira as imagens (data:image) do index.html da v508 para arquivos PNG e deixa o HTML leve (~1,4 MB),
# para o jsdom conseguir abrir. Áudio vira data vazio. Uso: python3 -I extrair_imagens.py web_v508/index.html saida/
import re, base64, io, hashlib, sys, os
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
os.makedirs(os.path.join(out, 'img'), exist_ok=True)
s = open(src, encoding='utf-8').read()
def conv(m):
    mime, data = m.group(1), m.group(2)
    if mime.startswith('image/'):
        b = base64.b64decode(data); h = hashlib.md5(b).hexdigest()[:12]
        Image.open(io.BytesIO(b)).save(os.path.join(out, 'img', h + '.png'), 'PNG', compress_level=1)
        return 'img/' + h + '.png'
    if mime.startswith('audio/'):
        return 'data:audio/ogg;base64,'
    return m.group(0)
open(os.path.join(out, 'index.html'), 'w', encoding='utf-8').write(re.sub(r'data:([a-z/+\-]+);base64,([A-Za-z0-9+/=]+)', conv, s))
