"""Vida do Reino Nobre: lugares de aves, borboletas, abelhas, libélulas, vaga-lumes, arbustos e moitas de capim alto. Saída: data/reino_vida.json (coordenadas do mundo; insetos, aves e arbustos por quadra de 1000 px, para o jogo ler só o que está perto).
Só em grama livre: fora das ruas, dos caminhos, do que é sólido (data/reino_solido.bin), das portas, das placas, dos portais, das rondas e dos pontos do povo. Uso: python3 tools/reino_vida.py"""
import json, random, zlib, math, numpy as np, cv2
random.seed(2712); OX = 90112; W, H = 16000, 12800; c = json.load(open('data/reino_cidade.json'))
r = cv2.imread('assets/reino/ruas.png'); b = np.frombuffer(zlib.decompress(open('data/reino_solido.bin', 'rb').read()), np.uint8); sol = np.unpackbits(b, bitorder='little').reshape(H // 4, W // 4)
sol8 = cv2.resize(sol, (W // 8, H // 8), interpolation=cv2.INTER_AREA) > 0; via = (r[..., 2] > 100) | (r[..., 1] > 100)
casa = r[..., 0] > 60; mau = (sol8 | via).astype(np.uint8)
def zona(x, y, rx, ry): cv2.ellipse(mau, (int(x / 8), int(y / 8)), (int(rx / 8), int(ry / 8)), 0, 0, 360, 1, -1)
zona(99242 - OX, 11480, 210, 150); zona(8000, 11720, 260, 260)
for t in c['toca']: zona(t[0], t[1], 90 + t[2], 80 + t[3])
for q in json.load(open('data/reino_povo.json')).values():
    for p in q.get('pontos', []): zona(p[0], p[1], 60, 44)
def linha(L):
    for a, d in zip(L, L[1:]): cv2.line(mau, (int(a[0] / 8), int(a[1] / 8)), (int(d[0] / 8), int(d[1] / 8)), 1, 9)
def caminha(v):
    if isinstance(v, dict): [caminha(z) for z in v.values()]
    elif isinstance(v, list) and len(v) > 1 and all(isinstance(z, list) and len(z) == 2 and all(isinstance(k, (int, float)) for k in z) for z in v): linha(v)
    elif isinstance(v, list): [caminha(z) for z in v]
caminha(json.load(open('data/reino_rondas.json')))
for a in c['arvores']: zona(a[1], a[2], 46, 26)
mau[:20] = mau[-20:] = 1; mau[:, :20] = mau[:, -20:] = 1
longe = cv2.distanceTransform(1 - mau, cv2.DIST_L2, 5) * 8                       # px do mundo até o que atrapalha
livre = lambda x, y, d: longe[int(y / 8), int(x / 8)] >= d
def sorteia(n, d, sep, dentro=None, tent=60):
    g = {}; o = []
    for _ in range(n * tent):
        if len(o) >= n: break
        x, y = random.uniform(200, W - 200), random.uniform(200, H - 200)
        if not livre(x, y, d): continue
        k = (int(x // sep), int(y // sep))
        if any((x - u) ** 2 + ((y - w) * 1.3) ** 2 < sep * sep for i in (-1, 0, 1) for j in (-1, 0, 1) for u, w in g.get((k[0] + i, k[1] + j), [])): continue
        g.setdefault(k, []).append((x, y)); o.append((x, y))
    return o
# moitas de capim: as do Bosque, carimbadas em outros lugares
MURO = np.int32([(660, 130), (940, 130), (1205, 205), (1410, 345), (1515, 520), (1515, 715), (1410, 895), (1205, 1035), (945, 1110), (655, 1110), (395, 1030), (190, 890), (85, 715), (85, 520), (195, 345), (390, 205)]) * 10      # o mesmo de scripts/vida_reino.gd
dentro = np.zeros_like(mau); cv2.fillPoly(dentro, [MURO // 8], 1); dentro = cv2.dilate(dentro, np.ones((31, 31), np.uint8))
T = np.array([t[:4] for t in json.load(open('data/tallgrass.json'))['tufts']]); gx = ((T[:, 0] - T[:, 0].min()) // 24).astype(int); gy = ((T[:, 1] - T[:, 1].min()) // 24).astype(int); m = np.zeros((gy.max() + 1, gx.max() + 1), np.uint8); m[gy, gx] = 1; _, L = cv2.connectedComponents(cv2.dilate(m, np.ones((3, 3), np.uint8))); lb = L[gy, gx]
moitas = [T[lb == k] for k in np.unique(lb)]; moitas = [q - [*q[:, :2].mean(0), 0, 0] for q in moitas if 14 <= len(q) <= 260]; print('moitas', [len(q) for q in moitas])
capim = []
serra = lambda x, y: ((x - 8030) / 2750) ** 2 + ((y - 4830) / 1330) ** 2 < 1          # morro do castelo: pedra e barranco, sem capim nem arbusto
for x, y in sorteia(360, 44, 420):
    if serra(x, y): continue
    q = random.choice(moitas); s = random.choice((-1, 1)); fol = longe[int(y / 8), int(x / 8)]; e = min(1., .45 + fol / 260)
    for a in q:
        if abs(a[0]) > 260 * e or abs(a[1]) > 170 * e: continue
        u, w = x + s * a[0], y + a[1]
        if 0 < u < W and 0 < w < H and livre(u, w, 12): capim.append([round(u + OX), round(w), int(a[2]), round(float(a[3]), 3)])
flor = [p for p in c['plantas'] if p[2] in (4, 5, 6, 7) and p[3] == 0]; random.shuffle(flor); print('flores', len(flor), 'capim', len(capim))
ins = []
def bicho(sp, n, d, sep, fora=False):                       # fora: só do lado de lá da muralha (pedido do Samuel)
    P = [p for p in sorteia(n, d, sep) if not (fora and dentro[int(p[1] / 8), int(p[0] / 8)])]
    for x, y in P: ins.append(dict(species=sp, homeX=round(x + OX), homeY=round(y), phase=round(random.uniform(0, math.tau), 3), variant=random.randint(0, 1), seed=0))
    print(sp, len(P))
bicho('butterfly', 760, 30, 170); bicho('bee', 420, 20, 200); bicho('firefly', 1000, 16, 150, True)      # libélulas ainda não entram no Reino
n = 0
for p in flor:                                              # borboletas que pousam nas flores
    if n >= 220: break
    x, y = p[0] - OX, p[1]
    if livre(x, y, 14): ins.append(dict(species='butterfly', homeX=round(p[0] + random.uniform(-50, 50)), homeY=round(y + random.uniform(10, 46)), phase=round(random.uniform(0, math.tau), 3), variant=random.randint(0, 1), seed=0, flower=dict(x=p[0], y=p[1], scale=p[4]))); n += 1
# aves: pousam na copa. Medidas tiradas das do Bosque
fl = json.load(open('data/fly.json')); mod = {}
for a in fl['list']: mod.setdefault(a['species'], a)
A = [a for a in c['arvores']]; random.shuffle(A); aves = []
def ave(sp, a, dx, dy, lado):
    x, y, h = a[1] + OX, a[2], a[3]; q = mod[sp]; d = fl['defs'][sp]; px, py = x + dx * h, y - dy * h; pd = random.randrange(8); an = (pd - 2) * math.pi / 4
    aves.append(dict(species=sp, homeX=round(px, 1), homeY=round(py, 1), tree=dict(x=a[1] + OX, y=a[2], sy=a[2] + 2), phase=round(random.uniform(0, 21), 2), perchDir=pd, launchX=round(px + 18 * math.cos(an), 1), launchY=round(py + 18 * math.sin(an), 1), size=round(d['size'] * random.uniform(.9, 1.08), 2), rangeScale=round(random.uniform(.9, 1.3), 2), flapOffset=round(random.uniform(0, 6.28), 2), feetFrac=q['feetFrac']))
cor = ['blueBird', 'greenBird', 'goldBird', 'brownBird']
for i, a in enumerate(A):
    if i < 430:                                             # de dia
        ave(cor[i % 4], a, random.uniform(-.24, .24), random.uniform(.58, .80), 1)
        if i % 3 == 0: ave(cor[(i // 3) % 4], a, random.uniform(-.24, .24), random.uniform(.58, .80), 1)
    if i % 5 == 0: ave('owl', a, random.uniform(-.15, .15), random.uniform(.60, .74), 1)      # de noite
    elif i % 5 < 3: ave('bat', a, random.uniform(-.2, .2), random.uniform(.55, .75), 1)
arb = [[round(x + OX), round(y), random.randrange(16)] for x, y in sorteia(620, 34, 210) if not serra(x, y)]; print('aves', len(aves), 'arbustos', len(arb))
def quadras(L, x, y):
    o = {}
    for i in L: o.setdefault(f'{int(x(i) // 1000)},{int(y(i) // 1000)}', []).append(i)
    return o
json.dump(dict(insetos=quadras(ins, lambda i: i['homeX'], lambda i: i['homeY']), aves=quadras(aves, lambda i: i['homeX'], lambda i: i['homeY']), arbustos=quadras(arb, lambda i: i[0], lambda i: i[1]), tufts=capim), open('data/reino_vida.json', 'w'), separators=(',', ':'))
v = cv2.resize(np.dstack([mau * 60] * 3).astype(np.uint8), (W // 10, H // 10))
for t in capim: cv2.circle(v, (int((t[0] - OX) / 10), int(t[1] / 10)), 1, (60, 200, 60), -1)
for a in arb: cv2.circle(v, (int((a[0] - OX) / 10), int(a[1] / 10)), 4, (0, 255, 160), -1)
for i in ins: cv2.circle(v, (int((i['homeX'] - OX) / 10), int(i['homeY'] / 10)), 2, dict(butterfly=(255, 80, 220), bee=(0, 220, 255), dragonfly=(255, 200, 0), firefly=(120, 120, 120))[i['species']], -1)
for a in aves: cv2.circle(v, (int((a['homeX'] - OX) / 10), int(a['homeY'] / 10)), 4, (80, 80, 255), 1)
cv2.imwrite('/tmp/mz/vida.png', v)
