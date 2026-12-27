"""Faz a atualização pequena (scripts/atualiza.gd): só os arquivos que mudaram entre o APK completo que o jogador tem e o novo.
BASE pode ser o APK completo ou só a lista dele (tools/base-1.1.0.json), que basta para comparar.
uso: python3 tools/atualizacao.py BASE NOVO.apk VERSAO CHAVE_PRIVADA.pem saida.pck
A chave fica fora do repositório. O código da base (data/base.json) tem de ser o mesmo nos dois. Classe nova com class_name não entra por atualização: usar preload."""
import sys, zipfile, json, re, os, subprocess, tempfile, hashlib, struct
base, novo, versao, chave, saida = sys.argv[1:6]; B = zipfile.ZipFile(novo); cls = lambda z: set(re.findall(r'"class": &"(\w+)"', z.read('assets/.godot/global_script_class_cache.cfg').decode()))
if base.endswith('.json'): J = json.load(open(base)); a = {k: tuple(v) for k, v in J['arquivos'].items()}; ca, cod, proj = set(J['classes']), J['codigo'], J['projeto']
else: A = zipfile.ZipFile(base); a = {i.filename: (i.CRC, i.file_size) for i in A.infolist()}; ca, cod, proj = cls(A), json.loads(A.read('assets/data/base.json'))['codigo'], hashlib.sha256(A.read('assets/project.binary')).hexdigest()
FORA = {'assets/project.binary', 'assets/assets.sparsepck', 'assets/.godot/uid_cache.bin', 'assets/.godot/global_script_class_cache.cfg', 'assets/data/base.json', 'assets/_cl_'}
cb = cls(B)
if cb - ca: sys.exit('classes novas não entram por atualização: ' + ', '.join(cb - ca))
assert json.loads(B.read('assets/data/base.json'))['codigo'] == cod, 'base diferente'
if proj != hashlib.sha256(B.read('assets/project.binary')).hexdigest(): print('aviso: project.godot mudou; isso só vale no APK completo')
nat = [n for n in B.namelist() if n.startswith('lib/') and (n not in a or a[n][0] != B.getinfo(n).CRC)]; assert not nat, nat
with tempfile.TemporaryDirectory() as t:
    L = []; tam = 0
    for i in B.infolist():
        n = i.filename
        if not n.startswith('assets/') or n in FORA or n.startswith('assets/dexopt/') or n.endswith('/') or (n in a and a[n] == (i.CRC, i.file_size)): continue
        f = f'{t}/{len(L)}'; open(f, 'wb').write(B.read(n)); L.append(f'{f}\tres://{n[7:]}'); tam += i.file_size; print('  ', n[7:], i.file_size // 1024, 'KB')
    if not L: sys.exit('nada mudou')
    open(t + '/lista', 'w').write('\n'.join(L)); aqui = os.path.dirname(os.path.abspath(__file__))
    subprocess.run([os.environ.get('GODOT', '/home/claude/godot_bin/Godot_v4.8-stable_linux.x86_64'), '--headless', '--script', aqui + '/atualizacao.gd', '--', t + '/lista', t + '/p.pck'], check=True, cwd=t, stdout=subprocess.DEVNULL)
    p = open(t + '/p.pck', 'rb').read(); j = json.dumps(dict(versao=versao, base=cod, tam=len(p), sha256=hashlib.sha256(p).hexdigest())).encode(); open(t + '/j', 'wb').write(j)
    s = subprocess.run(['openssl', 'dgst', '-sha256', '-sign', chave, t + '/j'], check=True, capture_output=True).stdout; assert len(s) == 256
    c = b'RFUP0001' + struct.pack('<I', len(j)) + j + s; assert len(c) <= 4096; open(saida, 'wb').write(c.ljust(4096, b'\0') + p); print(len(L), 'arquivos;', round(os.path.getsize(saida) / 1048576, 2), 'MB em', saida)
