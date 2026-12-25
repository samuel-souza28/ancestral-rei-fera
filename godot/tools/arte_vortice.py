"""Redemoinho de fogo por onde o Dragão Vermelho surge e some -> data/vortice.bin/json (formato de scripts/filme.gd, 30 quadros/s).
Partículas em 3D girando em volta de um eixo (funil: estreito no chão, largo no alto), pintadas com o mesmo fogo do sopro (fogo_real.pinta).
Cada imagem é uma folha: em cima as chamas de TRÁS (o dragão passa na frente delas), embaixo as da FRENTE.
0-36 o fogo sobe girando; 36-70 cheio; 70 estoura e se espalha; 104 acabou.  uso: arte_vortice.py [ver]"""
import sys, io, json, cv2, numpy as np
from PIL import Image
import fogo_real as FR
from arte_dragao_fogo import cru, R
s_ = FR.s_; CX, CHAO, TOPO, N, CHEIO, ESTOURA = 472., 548., -150., 104, 36, 70; MX, MY = 285., 130.; Q = .80       # quadro do jogo -> trabalho: soma MX, MY
def raio(y, f): u = np.clip((CHAO - y) / (CHAO - TOPO), 0, 1); return (78 + 262 * u ** .8 + 26 * np.sin(u * 7 - f * .22)) * (.34 + .66 * s_(2, 40, f))
def filme():
    r = np.random.RandomState(11); T1, T2 = FR.Turb(256, 9, 5), FR.Turb(256, 4, 2); P = np.zeros((0, 10), np.float32); sub = 3; dt = 1 / 30 / sub; t = 0.      # ang, y, raio, vy, vr, idade, vida, calor, tam, fio
    for f in range(N):
        for k in range(sub):
            t += dt; g = f + k / sub; alto = CHAO - (CHAO - TOPO) * s_(0, 30, g) ** .8; e = s_(0, 9, g) * (1 - s_(ESTOURA - 3, ESTOURA + 5, g))
            n = int(10500 / sub * e * (.5 + .5 * s_(0, 28, g)) * (.9 + .2 * r.rand()))
            if n:
                u = r.rand(n) ** 1.25; y = CHAO - u * (CHAO - alto); fio = r.randint(0, 4, n); solto = r.rand(n) < .22; an = fio * np.pi / 2 + (CHAO - y) * .0115 + t * 9.4 + r.randn(n) * .20; an[solto] = r.rand(solto.sum()) * 6.283
                P = np.vstack([P, np.column_stack([an, y, raio(y, g) * (1 + r.randn(n) * .07), -r.normal(300, 90, n), np.zeros(n), np.zeros(n), r.gamma(5, .075, n) + .12, 1.0 + .10 * r.randn(n) - .20 * u - .12 * solto, np.full(n, 1.0), fio]).astype(np.float32)])
            if f == ESTOURA and k == 0:                                         # as asas abrem: o redemoinho vira uma onda de labaredas para fora
                m = 26000; u = r.rand(m); y = CHAO - 40 - u * 560; Z = np.column_stack([r.rand(m) * 6.283, y, raio(y, f) * (.75 + .35 * r.rand(m)), r.normal(-90, 170, m), 900 + 700 * r.rand(m), np.zeros(m), r.gamma(6, .075, m) + .16, 1.05 + .12 * r.randn(m), np.full(m, 1.), np.zeros(m)]).astype(np.float32); P[:, 6] += .16; P = np.vstack([P, Z])
            if not len(P): continue
            est = s_(ESTOURA, ESTOURA + 4, g); a, y, ra = P[:, 0], P[:, 1], P[:, 2]; x = CX + ra * np.cos(a); f1, f2 = T1(x, y, 2.6, t), T2(x, y, 1.6, t * 1.5)
            w = 8.6 * (190 / np.maximum(ra, 60)) ** .42; P[:, 0] += w * dt * (1 - .45 * est); alvo = raio(y, g); P[:, 4] += ((alvo - ra) * 60 * (1 - est) + (f1[0] * 1500 + f2[0] * 1300) + est * (6200 * np.exp(-(g - ESTOURA) / 6))) * dt; P[:, 4] *= np.exp(-(6 - 3.4 * est) * dt)
            P[:, 3] += (f1[1] * 1500 + f2[1] * 1400 - 260) * dt; P[:, 3] *= np.exp(-1.3 * dt); P[:, 2] = np.maximum(ra + P[:, 4] * dt, 8); P[:, 1] = np.minimum(y + P[:, 3] * dt, CHAO + 26); P[:, 5] += dt * (1 + .25 * est); P = P[P[:, 5] < P[:, 6]]
        if len(P): a, ra = P[:, 0], P[:, 2]; w = 8.6 * (190 / np.maximum(ra, 60)) ** .42; s = np.sin(a); x = CX + ra * np.cos(a); y = P[:, 1] + ra * s * .20; vx = -ra * w * s + P[:, 4] * np.cos(a); vy = P[:, 3] + ra * w * np.cos(a) * .20
        F = []
        for lado in (-1, 1):
            if not len(P): F.append(np.zeros((FR.H, FR.W, 4), np.uint8)); continue
            Z = []
            for j in range(7):                                                   # rastro em arco: o fogo corre girando, sem pontilhar
                aj = a - w * j * .0075; sj = np.sin(aj); xj = CX + (ra - P[:, 4] * j * .006) * np.cos(aj); yj = P[:, 1] - P[:, 3] * j * .0075 + ra * sj * .20; ok = sj * lado > 0; Z.append(np.column_stack([xj + MX, yj + MY, vx, vy, P[:, 5], P[:, 6], P[:, 7] * (.93 if lado < 0 else 1.02), P[:, 8] * (.95 + .25 * sj * lado) * (1 - j * .09) / 4.2])[ok])
            F.append(np.uint8(np.clip(FR.pinta(np.vstack(Z), t, .0032, None), 0, 255)))
        yield F
def main():
    L = []; B = []; q = []; img = []; n = 0; todos = list(filme()); m = np.max([np.maximum(a[..., 3], b[..., 3]) for a, b in todos], 0) > 8; ys, xs = np.nonzero(m); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; print((x0, y0, x1, y1), len(todos))
    if "ver" in sys.argv:
        import arte_dragao_filmes as M; J = json.load(open(R + "data/dragao.json")); D = open(R + "data/dragao.bin", "rb").read()
        for f in (6, 14, 24, 36, 48, 54, 60, 68, 73, 78, 86, 95):
            a, b = [np.float32(z) for z in todos[f]]; o = np.zeros((*a.shape[:2], 3), np.float32); o[:] = (52, 62, 92) if f % 4 else (150, 185, 215); o = o * (1 - a[..., 3:] / 255) + a[..., :3]
            ee = float(np.exp(np.log(.42) * (1 - s_(56, 80, f))))
            i, x, y, w, h = J["filmes"]["chega"]["q"][min(max(f - 44, 0), len(J["filmes"]["chega"]["q"]) - 1)]; p, k, dw, dh = J["img"][i][:4]; z = np.array(Image.open(io.BytesIO(D[p:p + k])).convert("RGBA"))[:dh, :dw].astype(np.float32); z[..., :3] *= z[..., 3:] / 255; c0, c1 = x + w / 2, y + h / 2; x, y, w = c0 - w / 2 * ee, c1 - h / 2 * ee, w * ee; e = w / dw * FR.EF; z = cv2.warpAffine(z, np.float32([[e, 0, (x + MX) * FR.EF], [0, e, (y + MY) * FR.EF]]), (a.shape[1], a.shape[0])) * float(s_(48, 60, f)); o = o * (1 - z[..., 3:] / 255) + z[..., :3]
            o = o * (1 - b[..., 3:] / 255) + b[..., :3]; L.append(cv2.resize(np.uint8(np.clip(o, 0, 255)), None, fx=.75, fy=.75, interpolation=cv2.INTER_AREA))
        cv2.imwrite("/tmp/o.png", np.vstack([np.hstack(L[k:k + 4]) for k in (0, 4, 8)])[..., ::-1]); return
    for a, b in todos:
        S = [cv2.resize(cv2.GaussianBlur(np.float32(z), (0, 0), .7)[y0:y1, x0:x1], None, fx=Q, fy=Q, interpolation=cv2.INTER_AREA) for z in (a, b)]; h, w = S[0].shape[:2]; o = np.zeros((2 * h + 4, w, 4), np.float32); o[:h] = S[0]; o[h + 4:] = S[1]
        s = io.BytesIO(); Image.fromarray(cru(o)).save(s, "WEBP", quality=68, alpha_quality=72, method=5); s = s.getvalue(); img.append([n, len(s), w, h, w, h]); B.append(s); n += len(s); q.append([len(q), round(float(x0 / FR.EF - MX), 1), round(float(y0 / FR.EF - MY), 1), round(float((x1 - x0) / FR.EF), 1), round(float((y1 - y0) / FR.EF), 1)])
    open(R + "data/vortice.bin", "wb").write(b"".join(B)); json.dump({"img": img, "fogo": {}, "jato": {}, "filmes": {"vortice": {"q": q, "ar": [0, 0], "cheio": CHEIO, "estoura": ESTOURA}}}, open(R + "data/vortice.json", "w"), separators=(",", ":")); print(n / 1e6, "MB", img[0])
if __name__ == "__main__": main()
