"""Volta do Cachecol do Dragão modelada em 3D (duas voltas de pano fofas, com dobras e veios), desenhada em qualquer direção e inclinação.
A garra e o nó são recortes da arte do Gemini, postos no lugar em 3D."""
import os, sys, cv2, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
ANG = {4: 0, 3: 45, 2: 90, 1: 135, 0: 180, 7: -135, 6: -90, 5: -45}
RAMPA = np.float32([[40, 11, 13], [74, 17, 20], [108, 24, 25], [142, 32, 30], [172, 42, 36], [198, 56, 44], [220, 78, 58], [236, 112, 82]])
EL = lambda k: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k))
def _suave(e0, e1, x): t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)
NT, NA = 2600, 760
TH, AA = np.meshgrid(np.linspace(-np.pi, np.pi, NT, endpoint=False, dtype=np.float32), np.linspace(-np.pi, np.pi, NA, endpoint=False, dtype=np.float32), indexing="ij")
def volta(k):
    """k 0 = volta de baixo (larga), 1 = volta de cima (justa). Devolve pontos (n, 3): x lado, y frente, z cima; e a cava das dobras"""
    fr = np.cos(TH)                                                                          # 1 na frente, -1 na nuca
    if k == 0: rc, zc, rr, rz, am = .95 + .06 * fr, -.13 - .05 * fr, .15 + .03 * fr, .215 + .045 * fr + .03 * np.abs(np.sin(TH)), .042
    else: rc, zc, rr, rz, am = .82 - .02 * fr, .13 + .03 * np.sin(TH + .8), .115 + .015 * np.sin(TH * 2 + 1), .20 - .02 * fr, .034
    rc = rc + .018 * np.sin(TH * 3 + 1.3 + k); zc = zc + .025 * np.sin(TH * 2 + .6 + 2 * k)
    f = 2.0 * AA + 1.15 * np.sin(TH * 1.0 + .5 + k * 2) + .75 * np.sin(TH * 2.0 + 1.9 - k) + .35 * np.sin(TH * 5.0 + k * 3)            # dobras compridas, que correm pela volta e se cruzam
    g = np.abs(np.sin(f)) ** .55; g2 = np.abs(np.sin(1.5 * AA + 1.6 * np.sin(TH * 1.0 - 1.1 + k) - .6 * np.sin(TH * 3.0))) ** .6; d = am * (1.15 * g + .75 * g2 - 1.2)
    ca, sa = np.cos(AA), np.sin(AA); r = rc + (rr + d) * ca; z = zc + (rz + d) * sa
    x, y = r * np.sin(TH) * 1.06, r * np.cos(TH) * .84; z = z - .27 * y - .03 * y * y; return np.stack([x, y, z], -1).astype(np.float32), np.minimum(g, .35 + g2)
def veios(k):
    """rachaduras de brasa no pano (em ângulo da volta e ângulo do perfil)"""
    m = np.zeros((NA, NT), np.uint8); rng = np.random.RandomState(11 + k)
    for i in range(17):
        t0 = (i + rng.uniform(.1, .9)) / 17 * NT; a0 = rng.uniform(.10, .72) * NA; p = [(t0, a0)]; dx = rng.choice([-1, 1])
        for j in range(rng.randint(3, 6)): p.append((p[-1][0] + dx * rng.uniform(34, 78), p[-1][1] + rng.uniform(-34, 34)))
        cv2.polylines(m, [np.int32(p)], False, 255, 8, cv2.LINE_AA)
        q = p[len(p) // 2]; r = [q, (q[0] + dx * rng.uniform(20, 50), q[1] + rng.choice([-1, 1]) * rng.uniform(40, 70))]; cv2.polylines(m, [np.int32(r)], False, 220, 5, cv2.LINE_AA)
    return cv2.GaussianBlur(m, (0, 0), 2.2).T.astype(np.float32) / 255
_P = [(*volta(k), veios(k)) for k in (0, 1)]
def desenha(d, inclina=0., eleva=15., T=1024, raio=300., garra=False):
    """RGBA pré-multiplicado TxT; a volta fica no meio; inclina = graus que o tronco cai para a frente"""
    an = np.radians(ANG[d]); ca, sa = np.cos(an), np.sin(an); i_ = np.radians(inclina); ci, si = np.cos(i_), np.sin(i_); e = np.radians(eleva); ce, se = np.cos(e), np.sin(e); luz = np.float32([-.42, .55, .72]); luz /= np.linalg.norm(luz); L = []
    def proj(p):
        y, z = p[..., 1] * ci + p[..., 2] * si, -p[..., 1] * si + p[..., 2] * ci; x = p[..., 0]; X = x * ca + y * sa; Y = -x * sa + y * ca; return np.stack([X, Y, z], -1)
    zb = np.full(T * T, -9e9, np.float32); cor = np.zeros((T * T, 3), np.float32); lay = np.zeros(T * T, np.int8)
    for k, (p, cava, ve) in enumerate(_P):
        q = proj(p); du = np.roll(q, -1, 0) - np.roll(q, 1, 0); dv = np.roll(q, -1, 1) - np.roll(q, 1, 1); n = np.cross(dv, du); n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
        X = (T / 2 + q[..., 0] * raio); Y = (T / 2 - (q[..., 2] * ce - q[..., 1] * se) * raio); dep = q[..., 1] * ce + q[..., 2] * se; vista = n[..., 1] * ce + n[..., 2] * se
        lam = np.clip((n * luz).sum(-1), -1, 1); alt = np.clip((q[..., 2] + .5) / 1.0, 0, 1); dentro = np.clip(-(np.sin(TH) * n0(p, 0) + np.cos(TH) * n0(p, 1)), 0, 1)
        t = .235 + .40 * lam + .08 * alt - .36 * (1 - _suave(.10, .66, cava)) - .30 * dentro; t -= .22 * _suave(.55, .0, np.abs(AA - (-2.2 if k else 2.0)) / 1.2) * (k == 0); t = np.clip(t, 0, 1)
        tt = t * (len(RAMPA) - 1); b = np.floor(tt); fr = tt - b; tt = b + _suave(.32, .68, fr); i0 = np.clip(b.astype(int), 0, len(RAMPA) - 2); w = (tt - i0)[..., None]; c = RAMPA[i0] * (1 - w) + RAMPA[i0 + 1] * w
        v = ve * (1 - .75 * dentro); nuc = _suave(.5, .95, v)[..., None]; hal = _suave(0, .6, v)[..., None]; c = c * (1 - .85 * hal) + np.float32([214, 78, 28]) * .85 * hal; c = c * (1 - nuc) + np.float32([248, 150, 56]) * nuc
        ok = (vista > -.02) & (X > 1) & (X < T - 2) & (Y > 1) & (Y < T - 2); I = (Y[ok].astype(int) * T + X[ok].astype(int)); D = dep[ok]; C = c[ok]; o = np.argsort(D, kind="stable"); I, D, C = I[o], D[o], C[o]; tmp = np.full(T * T, -9e9, np.float32); tc = np.zeros((T * T, 3), np.float32); tmp[I] = D; tc[I] = C; m = tmp > zb; zb[m] = tmp[m]; cor[m] = tc[m]; lay[m] = k + 1
    Z = zb.reshape(T, T); C = cor.reshape(T, T, 3); a = Z > -9e8; f = cv2.morphologyEx(np.uint8(a), cv2.MORPH_CLOSE, EL(5)) > 0; bur = f & ~a                                 # furinhos do desenho por pontos
    if bur.any(): C = cv2.inpaint(np.uint8(np.clip(C, 0, 255)), np.uint8(bur) * 255, 3, cv2.INPAINT_TELEA).astype(np.float32); Zm = np.where(a, Z, 0); w = cv2.blur(np.float32(a), (7, 7)); Z = np.where(bur, cv2.blur(Zm, (7, 7)) / np.maximum(w, .01), Z)
    Zc = np.where(f, Z, -3).astype(np.float32); salto = (cv2.dilate(Zc, EL(9)) - Zc) > .085; linha = cv2.morphologyEx(np.uint8(salto & f), cv2.MORPH_OPEN, EL(3)); linha = cv2.GaussianBlur(np.float32(linha), (0, 0), 1.4)[..., None]; C = C * (1 - .82 * linha) + np.float32([30, 9, 11]) * .82 * linha
    fora = cv2.GaussianBlur(np.float32(cv2.dilate(np.uint8(f), EL(13))), (0, 0), 1.2); al = fora; C = np.where(f[..., None], C, np.float32([26, 8, 10])); o = np.dstack([C * al[..., None], al * 255]).astype(np.float32)
    # onde fica a garra (frente) e o nó (nuca)
    def ponto(p3): q = proj(np.float32(p3)); return np.float32([T / 2 + q[0] * raio, T / 2 - (q[2] * ce - q[1] * se) * raio]), q[1]
    o = pecas(o, d, ponto, raio, garra); return o
def na_tela(p3, d, inclina=0., eleva=15., T=1024, raio=300.):
    an, i_, e = np.radians(ANG[d]), np.radians(inclina), np.radians(eleva); x, y, z = p3; y, z = y * np.cos(i_) + z * np.sin(i_), -y * np.sin(i_) + z * np.cos(i_); X = x * np.cos(an) + y * np.sin(an); Y = -x * np.sin(an) + y * np.cos(an); return np.float32([T / 2 + X * raio, T / 2 - (z * np.cos(e) - Y * np.sin(e)) * raio])
def n0(p, i): g = p[..., i]; r = np.hypot(p[..., 0] / 1.06, p[..., 1] / .9); m = r.mean(1, keepdims=True); s = np.sin(TH) if i == 0 else np.cos(TH); return s * np.clip((r - m) / .16, -1, 1)
_F = None
def _folha():
    global _F
    if _F is None: import arte_cachecol as K; _F = K._F
    return _F
def recorte(qual):
    f = _folha()
    if qual == "garra3": p = f[512 + 188:512 + 246, 512 + 274:512 + 326].copy()
    elif qual == "garra2": p = f[512 + 178:512 + 240, 286:336].copy()
    else: p = f[184:220, 238:278].copy() if qual == "no0" else f[180:214, 512 + 200:512 + 234].copy()
    h = cv2.cvtColor(np.uint8(np.clip(p[..., :3], 0, 255)), cv2.COLOR_RGB2HSV).astype(int); r, g, b = [p[..., k] for k in range(3)]
    if qual[0] == "g":
        m = (h[..., 0] > 12) & (h[..., 0] < 32) & (h[..., 1] < 190) & (h[..., 2] > 60) & (g > r * .58); m = cv2.morphologyEx(np.uint8(m), cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)); n, l, st, _ = cv2.connectedComponentsWithStats(m); m = np.uint8(l == 1 + st[1:, 4].argmax()); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, EL(3)); esc = cv2.dilate(m, EL(5)) > 0; m = (m > 0) | esc & (h[..., 2] < 95)
    else: hh, ww = p.shape[:2]; yy, xx = np.mgrid[0:hh, 0:ww]; m = ((xx - ww / 2) / (ww * .31)) ** 2 + ((yy - hh * .55) / (hh * .40)) ** 2 < 1
    p[..., 3] = np.minimum(p[..., 3], cv2.GaussianBlur(np.float32(m), (0, 0), .7 if qual[0] == "g" else 1.0) * 255); p[..., :3] *= p[..., 3:] / 255; return p
def cola(o, p, c, esc, vira=False, larg=1.):
    if vira: p = p[:, ::-1]
    h, w = p.shape[:2]; M = np.float32([[esc * larg, 0, c[0] - esc * larg * w / 2], [0, esc, c[1] - esc * h / 2]]); q = cv2.warpAffine(p, M, (o.shape[1], o.shape[0]), flags=cv2.INTER_CUBIC); q = np.clip(q, 0, 255); q[..., :3] = np.minimum(q[..., :3], q[..., 3:]); return q + o * (1 - q[..., 3:] / 255)
def pecas(o, d, ponto, raio, garra):
    k = raio / 82.
    if garra and d in (2, 3, 4, 5, 6):
        an = {4: .16, 3: .10, 5: -.10, 2: -.22, 6: .22}[d]; c, _ = ponto([np.sin(an) * 1.10, np.cos(an) * 1.0, -.38]); v = d in (5, 6); o = cola(o, recorte("garra2" if d in (2, 6) else "garra3"), c, k * 1.12, v)
    if d in (0, 1, 7): c, _ = ponto([0, -.95, .10]); o = cola(o, recorte("no0" if d == 0 else "no1"), c, k * 1.25, d == 7)
    return o
def tira(W=96, H=752):
    """a ponta solta, no mesmo pano da volta: mesma paleta, dobras compridas e veios; a barra dourada e a franja vêm da arte do Gemini"""
    K = 3; w, h = W * K, H * K; y, x = np.mgrid[0:h, 0:w].astype(np.float32); u = x / w * 2 - 1; v = y / h
    f = 5.2 * u + 1.5 * np.sin(v * 9 + .6) + .8 * np.sin(v * 21 + 2.) + .5 * u * np.sin(v * 13); g = np.abs(np.sin(f)) ** .55; g2 = np.abs(np.sin(2.7 * u - 1.4 * np.sin(v * 12 + 1.) + .5)) ** .6
    lam = np.cos(f) * np.sign(np.sin(f)); t = np.clip(.47 + .15 * lam - .34 * (1 - _suave(.06, .55, g)) - .14 * (1 - _suave(.05, .5, g2)) + .06 * np.sin(v * 17 + u * 2), 0, 1); tt = t * (len(RAMPA) - 1); b = np.floor(tt); tt = b + _suave(.32, .68, tt - b); i0 = np.clip(b.astype(int), 0, len(RAMPA) - 2); q = (tt - i0)[..., None]; c = RAMPA[i0] * (1 - q) + RAMPA[i0 + 1] * q
    m = np.zeros((h, w), np.uint8); rng = np.random.RandomState(7); lado = 1
    for i in range(15):
        p = [(w * (.5 + lado * rng.uniform(.02, .16)), h * (i + .3) / 15.6)]; dx = -lado
        for j in range(rng.randint(3, 6)): p.append((np.clip(p[-1][0] + dx * rng.uniform(.03, .13) * w, .17 * w, .83 * w), p[-1][1] + rng.uniform(26, 48)))
        cv2.polylines(m, [np.int32(p)], False, 255, 5, cv2.LINE_AA); q0 = p[len(p) // 2]; cv2.polylines(m, [np.int32([q0, (np.clip(q0[0] - dx * rng.uniform(.10, .2) * w, .17 * w, .83 * w), q0[1] + rng.uniform(20, 46))])], False, 225, 4, cv2.LINE_AA); lado = -lado
    ve = cv2.GaussianBlur(m, (0, 0), 2.0).astype(np.float32) / 255; nuc = _suave(.5, .95, ve)[..., None]; hal = _suave(0, .6, ve)[..., None]; c = c * (1 - .85 * hal) + np.float32([214, 78, 28]) * .85 * hal; c = c * (1 - nuc) + np.float32([248, 150, 56]) * nuc
    c = cv2.resize(c, (W, H), interpolation=cv2.INTER_AREA); import arte_cachecol as A_; o = A_.ponta(); o = cv2.resize(o, (W, H), interpolation=cv2.INTER_AREA); r, gr, bl = [o[..., k] for k in range(3)]; ouro = (gr > r * .52) & (r > 60) & (o[..., 3] > 60); borda = np.zeros((H, W), bool)
    borda[:, :19] = True; borda[:, W - 19:] = True; borda[int(H * .925):] = True; pano = (o[..., 3] > 200) & ~(borda & ouro); xx = np.mgrid[0:H, 0:W][1]; pano &= (xx > 16) & (xx < W - 17); pano[int(H * .945):] = False; k = cv2.GaussianBlur(np.float32(pano), (0, 0), .8)[..., None] * (o[..., 3:] > 200); o[..., :3] = o[..., :3] * (1 - k) + c * k
    s_ = _suave(0, .5, np.minimum(xx - 16, W - 17 - xx) / 9.)[..., None]; o[..., :3] = np.where(pano[..., None], o[..., :3] * (.72 + .28 * s_), o[..., :3]); d = pano | ~borda; o[..., :3] = np.where((borda & ouro)[..., None], np.clip(o[..., :3] * np.float32([1.06, 1.02, .95]), 0, 255), o[..., :3]); return o
if __name__ == "__main__":
    L = []; f = _folha(); bg = np.float32([60, 84, 66])
    def v(p): return np.uint8(np.clip(p[..., :3] + bg * (1 - p[..., 3:] / 255), 0, 255))
    pre = f.copy(); pre[..., :3] *= pre[..., 3:] / 255; M = {0: (257, 180), 1: (771, 178), 2: (257, 708), 3: (765, 710)}
    for d in (0, 1, 2, 3): x, y = M[d]; L.append(cv2.resize(v(pre[y - 70:y + 70, x - 105:x + 105]), (630, 420), interpolation=cv2.INTER_CUBIC))
    for d in (0, 1, 2, 3, 4, 5, 6, 7): L.append(cv2.resize(v(desenha(d))[512 - 290:512 + 290, 512 - 435:512 + 435], (630, 420), interpolation=cv2.INTER_AREA))
    for d in (6, 5, 4, 2): L.append(cv2.resize(v(desenha(d, 18))[512 - 290:512 + 290, 512 - 435:512 + 435], (630, 420), interpolation=cv2.INTER_AREA))
    Image.fromarray(np.vstack([np.hstack(L[k:k + 4]) for k in range(0, 16, 4)])).save("/tmp/a.png"); t = tira(); u = t.copy(); u[..., :3] *= u[..., 3:] / 255; z = v(u); Image.fromarray(np.hstack([cv2.resize(z[a:a + 376], None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC) for a in (0, 376)] + [cv2.resize(v(desenha(4)), (752, 752), interpolation=cv2.INTER_AREA)])).save("/tmp/t.png")
