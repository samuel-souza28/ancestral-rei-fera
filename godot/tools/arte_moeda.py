"""A moeda girando: vídeo do Gemini (tools/loja/moeda_giro.mp4) -> 32 quadros com o mesmo ângulo entre um e outro
assets/ui/loja/moeda_giro.png (8x4, 96 px) e moeda_giro_p.png (48 px, camada das luzes da noite)"""
import os, cv2, numpy as np
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
v = cv2.VideoCapture(R + "tools/loja/moeda_giro.mp4"); Q = []
while True:
    ok, f = v.read()
    if not ok: break
    Q.append(f[..., ::-1])
def corta(i):
    i = i.astype(np.float32); bg = np.median(i[:60].reshape(-1, 3), 0); k = np.minimum(i[..., 0], i[..., 2]) - i[..., 1]; K = min(bg[0], bg[2]) - bg[1]
    a = np.clip((1 - k / K) * 1.12 - .06, 0, 1); a = np.where(k < 40, 1, a); c = np.clip((i - (1 - a[..., None]) * bg) / np.maximum(a[..., None], .25), 0, 255)
    b = cv2.dilate(np.uint8(a < .5), np.ones((9, 9))) > 0; lim = c[..., 1] * 1.25 + 6                      # tira o rosa que respingou na borda: ouro tem azul < verde
    c[..., 2] = np.where(b, np.minimum(c[..., 2], c[..., 1] * .8), np.minimum(c[..., 2], c[..., 1])); c[..., 0] = np.where(b, np.minimum(c[..., 0], lim + 12), c[..., 0]); return np.dstack([c, a * 255])
C = [corta(i) for i in Q]; X = []
for c in C:
    m = c[..., 3] > 128; x = np.where(m.any(0))[0]; y = np.where(m.any(1))[0]; X.append((x[0], x[-1] + 1, y[0], y[-1] + 1))
X = np.array(X); L = (X[:, 1] - X[:, 0]).astype(float); D = L.max(); T = L.min(); L = np.convolve(np.pad(L, 2, "edge"), np.ones(5) / 5, "valid")
print("diâmetro", D, "espessura", T, "altura", (X[:, 3] - X[:, 2]).min(), (X[:, 3] - X[:, 2]).max(), "centro x", ((X[:, 0] + X[:, 1]) / 2).min(), ((X[:, 0] + X[:, 1]) / 2).max())
n = len(L); mins = [i for i in range(8, n - 8) if L[i] == L[i - 8:i + 9].min() and L[i] < D * .3]; m1 = mins[0]; m2 = next(i for i in mins if i > m1 + 20)
f0 = max(i for i in range(m1) if L[i] >= D * .998); v1 = [i for i in range(m1, m2) if L[i] >= D * .995]; v0, v2 = v1[0], v1[-1]; dep = [i for i in range(m2, n) if L[i] >= D * .995]; fim = dep[0] if dep else n - 1
print("marcos", f0, m1, v0, v2, m2, fim, n)
t = np.linspace(0, np.pi / 2, 2000); W = D * np.cos(t) + T * np.sin(t); pk = W.argmax(); inv = lambda w: np.interp(-w, -W[pk:], t[pk:])
A = np.zeros(n)                                                                                              # ângulo de cada quadro, pela largura
for i in range(n):
    q = inv(L[i])
    A[i] = q if i <= m1 else np.pi - q if i < (v0 + v2) / 2 else np.pi + q if i <= m2 else 2 * np.pi - q
A = np.maximum.accumulate(A); N = 32; out = np.zeros((4 * 96, 8 * 96, 4), np.float32); lado = D * 1.06; usados = []
cx = np.median((X[:, 0] + X[:, 1]) / 2); cy = np.median((X[:, 2] + X[:, 3]) / 2)
I = [f0] + [int(np.abs(A - 2 * np.pi * j / N).argmin()) for j in range(1, N)]; I[1] = (I[0] + I[2]) // 2         # de frente a largura quase não muda: reparte por igual
for j in (15, 16, 17): I[j] = round(I[14] + (I[18] - I[14]) * (j - 14) / 4)
for j in range(N):
    i = I[j]; usados.append(i); c = C[i].copy(); c[..., :3] *= c[..., 3:] / 255; x = (X[i, 0] + X[i, 1]) / 2
    M = np.float32([[1, 0, lado / 2 - x], [0, 1, lado / 2 - cy]]); s = int(round(lado)); p = cv2.resize(cv2.warpAffine(c, M, (s, s), flags=cv2.INTER_LINEAR), (96, 96), interpolation=cv2.INTER_AREA); out[j // 8 * 96:j // 8 * 96 + 96, j % 8 * 96:j % 8 * 96 + 96] = p
print("quadros", usados)
def grava(z, n):
    z = z.copy(); z[..., :3] /= np.maximum(z[..., 3:] / 255, .01); z[..., :3] = np.clip(z[..., :3] * [1.12, 1.10, 1.0], 0, 255); Image.fromarray(np.uint8(np.clip(z, 0, 255))).save(R + "assets/ui/loja/" + n)
grava(out, "moeda_giro.png"); grava(cv2.resize(out, (384, 192), interpolation=cv2.INTER_AREA), "moeda_giro_p.png")
e = np.clip(out[..., :3] * [1.12, 1.1, 1.] + np.float32([40, 70, 48]) * (1 - out[..., 3:] / 255), 0, 255); Image.fromarray(np.uint8(e)).resize((1536, 768), Image.LANCZOS).save("/tmp/a.png")
