"""Cena "varre" do Dragão Vermelho: a cabeça vai da esquerda para a direita cuspindo fogo. O vídeo só tem o lado esquerdo (cena sopro, quadros 0 a 29);
o direito é a mesma cabeça e pescoço espelhados sobre o corpo parado. Acrescenta a cena no fim de data/dragao.bin e a boca de cada quadro em data/dragao.json."""
import os, sys, json, io, cv2, numpy as np
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"; J = json.load(open(R + "data/dragao.json")); C = J["cenas"]; B = open(R + "data/dragao.bin", "rb").read()
OX, OY, W, H, EIXO, M = 200, 100, 1424, 776, 652, 30      # tela com folga; (330, 80) = canto das coordenadas dos polígonos
def le(c, i):
    a, n = C[c]["q"][i][:2]; im = np.array(Image.open(io.BytesIO(B[a:a + n])).convert("RGBA")); x, y, _, _ = map(int, C[c]["r"]); o = np.zeros((H, W, 4), np.float32); o[OY + y:OY + y + im.shape[0], OX + x:OX + x + im.shape[1]] = im; o[..., :3] *= o[..., 3:] / 255; return o
s_ = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
POL = {29: [(96,262),(95,252),(104,244),(108,243),(113,248),(122,238),(126,233),(135,237),(143,227),(147,217),(158,209),(177,205),(190,195),(196,181),(199,190),(194,201),(202,200),(217,200),(237,175),(290,165),(300,185),(320,205),(345,225),(375,260),(400,298),(394,320),(387,345),(384,376),(283,376),(280,360),(277,343),(272,327),(257,313),(240,308),(227,313),(207,325),(190,330),(180,337),(177,353),(172,367),(162,373),(158,384),(153,373),(145,362),(137,348),(140,338),(142,320),(135,300),(128,281),(123,290),(103,292),(98,280),(93,275)],
 20: [(113,252),(115,242),(125,228),(130,235),(140,231),(140,217),(148,219),(160,207),(163,195),(177,187),(195,180),(203,173),(209,157),(215,148),(305,145),(335,195),(350,230),(385,268),(398,300),(394,322),(388,345),(384,376),(284,376),(283,360),(283,340),(277,313),(263,297),(247,290),(230,298),(213,307),(202,313),(195,325),(197,338),(184,350),(177,365),(172,356),(162,347),(153,328),(160,317),(158,300),(147,265),(143,276),(122,276),(116,260)],
 12: [(191,212),(197,202),(202,187),(203,163),(204,120),(235,78),(252,78),(258,112),(340,76),(352,130),(385,165),(392,205),(402,290),(399,310),(392,335),(386,376),(286,376),(290,350),(290,327),(292,300),(297,273),(290,253),(283,247),(275,249),(260,264),(258,278),(255,291),(248,291),(242,307),(237,291),(225,281),(219,273),(226,263),(222,240),(217,227),(200,244),(195,238),(190,223)],
 0: [(262,30),(415,30),(435,150),(430,250),(412,279),(404,293),(398,307),(392,335),(386,376),(286,376),(292,350),(297,323),(299,307),(304,291),(296,280),(262,240)]}
cinza = lambda q: np.uint8(np.clip((q[..., :3] + np.float32([70, 170, 90]) * (1 - q[..., 3:] / 255)) @ np.float32([.45, .4, .15]), 0, 255)); dis = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM); yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
Q = {k: le("sopro", k) for k in range(M)}
for q in Q.values():                                             # resto do rabo que o vídeo deixou no chão; a garra da asa termina em ponta
    v = q[OY + 470, OX + 740:OX + 960, 3]; cx = OX + 740 + (float((np.arange(220) * v).sum() / v.sum()) if v.sum() > 0 else 0); q[OY + 474:] *= (np.clip(7.5 * (1 - (yy[OY + 474:] - OY - 474) / 18) - np.abs(xx[OY + 474:] - cx) + .5, 0, 1) * (yy[OY + 474:] < OY + 492) + 0 * xx[OY + 474:] + (xx[OY + 474:] < OX + 700)).clip(0, 1)[..., None]
def mascara():
    m = {}
    for k, p in POL.items(): z = np.zeros((H, W), np.uint8); cv2.fillPoly(z, [np.int32((np.float32(p) + (330, 80)) * 8)], 255, cv2.LINE_AA, 3); m[k] = z.astype(np.float32) / 255
    o = {}
    for f in range(M):
        a = max(k for k in POL if k <= f); b = min(k for k in POL if k >= f); t = 0 if a == b else (f - a) / (b - a); z = 0
        for k, w in ((a, 1 - t), (b, t)):
            if w <= 0: continue
            q = m[k]                                                # segue o movimento, quadro a quadro, a partir do quadro marcado
            passos = list(range(k, f, 1 if f > k else -1))
            for h in passos: n = h + (1 if f > k else -1); fl = dis.calc(cinza(Q[n]), cinza(Q[h]), None); q = cv2.remap(q, xx + fl[..., 0], yy + fl[..., 1], cv2.INTER_LINEAR)
            z = z + w * q
        z = s_(.35, .65, z); z = np.where(yy < 80 + 180, np.maximum(z, 0), z); n, lb, st, _ = cv2.connectedComponentsWithStats(np.uint8(z * (Q[f][..., 3] > 60) > .5)); g = 1 + np.argmax(st[1:, 4]); o[f] = z * cv2.dilate(np.uint8(lb == g), np.ones((5, 5)))      # só o pedaço grande
    return o
def sobre(b, c): return b * (1 - c[..., 3:] / 255) + c
def monta():
    Z = mascara(); pe = 1 - s_(80 + 346, 80 + 376, yy); q0 = Q[0]; m0 = cv2.dilate(Z[0], np.ones((5, 5))); corpo = q0 * (1 - m0)[..., None]
    # por baixo do pescoço: só a base (ombros e peito); o resto é céu
    q29 = cv2.warpAffine(Q[29], np.float32([[1, 0, 4], [0, 1, -4]]), (W, H)); X, Y = xx - 330, yy - 80; linha = 299 + np.clip(402 - X, 0, 200) * .62 + 5 * np.sin(X * .33)      # o ombro direito vem do quadro em que o pescoço está para o outro lado
    al = s_(-.8, .8, Y - linha); fio = np.exp(-((Y - linha - 1.6) / 1.7) ** 2); omb = q29.copy(); omb[..., :3] = omb[..., :3] * (1 - .8 * fio[..., None]); omb *= (al * (X > 322) * (Y < 392) * (X < 415))[..., None]; corpo = np.where((m0 > .02)[..., None], omb * m0[..., None] + corpo * (1 - omb[..., 3:] / 255 * m0[..., None]), corpo)
    baixo = q0 * s_(80 + 340, 80 + 372, yy)[..., None]; peito = (np.abs(xx - EIXO) < 62) & (yy > 80 + 336) & (yy < 80 + 385); corpo = np.where(peito[..., None], baixo + corpo * (1 - baixo[..., 3:] / 255), corpo)
    def asas(c, i):                                              # as asas respiram e se abrem um pouco, como do outro lado
        u = i / 29.; e = np.clip((np.abs(xx - 655) - 95) / 420, 0, 1.2); dy = (-26 * u * e ** 1.4 + 9 * e ** 1.5 * np.sin(i * .42)); dx = -np.sign(xx - 655) * 30 * u * e ** 1.5; return cv2.remap(c, np.float32(xx + dx), np.float32(yy - dy), cv2.INTER_LINEAR)
    def pescoco(k):
        z = Z[k]; z = np.clip(cv2.GaussianBlur(cv2.erode(z, np.ones((3, 3))), (0, 0), .7), 0, 1) if k > 6 else z; return Q[k] * (z * pe)[..., None]
    def esp(c): return cv2.warpAffine(c, np.float32([[-1, 0, 2 * EIXO], [0, 1, 0]]), (W, H))
    def boca(k):
        q = Q[k]; r, g, b = q[..., 0], q[..., 1], q[..., 2]; m = (Z[k] > .5) & (r > 215) & (g > 120) & (g - b > 45) & (yy < 80 + 345) & (xx < 330 + 300); return (np.float32([xx[m].mean(), yy[m].mean()]) if k >= 8 and m.sum() > 60 else None)
    bs = {k: boca(k) for k in range(M)}; k0 = min(k for k in bs if bs[k] is not None and k >= 9); b0 = np.float32([330 + 318, 80 + 226])
    for k in range(k0): bs[k] = b0 + (bs[k0] - b0) * s_(0, 1, k / k0)
    ks = np.array(range(M)); P = np.array([bs[k] for k in ks]); P = np.stack([np.convolve(np.pad(P[:, i], 2, mode="edge"), np.ones(5) / 5, "valid") for i in (0, 1)], -1); out = []; bc = []
    for i in range(-M + 1, M):
        k = abs(i)
        if i <= -3: o = Q[k]; p = P[k]
        elif i >= 3: o = sobre(asas(corpo, k), esp(pescoco(k))); p = np.float32([2 * EIXO - P[k][0], P[k][1]])
        else:                                                    # de frente: as duas metades se fundem
            t = (i + 3) / 6; inc = np.clip((80 + 350 - yy) / 220, 0, 1); k_ = 1 - .30 * (1 - abs(2 * t - 1)); vira = lambda c, d, cx: cv2.remap(c, np.float32(cx + (xx - d * inc - cx) / (1 - (1 - k_) * inc)), yy, cv2.INTER_LINEAR); n = vira(pescoco(0), -23 * 2 * t, 675 - 46 * t) if t < .5 else vira(esp(pescoco(0)), 23 * 2 * (1 - t), 629 + 46 * (1 - t)); o = sobre(corpo, n); p = P[0] * (1 - t) + np.float32([2 * EIXO - P[0][0], P[0][1]]) * t
        out.append(o); bc.append([round(float(p[0] - OX), 1), round(float(p[1] - OY), 1)])
    return out, bc
if __name__ == "__main__":
    out, bc = monta(); m = np.max([o[..., 3] for o in out], 0) > 6; ys, xs = np.nonzero(m); x0, x1, y0, y1 = xs.min() // 4 * 4, xs.max() + 1, ys.min() // 4 * 4, ys.max() + 1; x1 += -(x1 - x0) % 4; y1 += -(y1 - y0) % 4
    if "ver" in sys.argv:
        L = [np.uint8(np.clip(o[..., :3] + np.float32([90, 120, 150]) * (1 - o[..., 3:] / 255), 0, 255))[70:700, 180:1250] for o in (out[i] for i in (22, 26, 27, 28, 29, 30, 31, 33, 37, 43, 50, 58))]; Image.fromarray(np.vstack([np.hstack(L[i:i + 3]) for i in (0, 3, 6, 9)])).resize((2400, 1885)).save("/tmp/o.png"); print(bc[::6]); sys.exit()
    fim = min(q[0] for q in C["varre"]["q"]) if "varre" in C else len(B); dados = B[:fim]; q = []
    for o in out: z = o[y0:y1, x0:x1].copy(); z[..., :3] = z[..., :3] * 255 / np.maximum(z[..., 3:], 1); s = io.BytesIO(); Image.fromarray(np.uint8(np.clip(z, 0, 255))).save(s, "WEBP", quality=82, alpha_quality=90, method=4); q.append([len(dados), len(s.getvalue())]); dados += s.getvalue()
    C["varre"] = {"r": [int(x0 - OX), int(y0 - OY), int(x1 - x0), int(y1 - y0)], "q": q, "boca": bc}; open(R + "data/dragao.bin", "wb").write(dados); json.dump(J, open(R + "data/dragao.json", "w"), separators=(",", ":")); print("varre", len(q), C["varre"]["r"], round((len(dados) - fim) / 1e6, 1), "MB")
