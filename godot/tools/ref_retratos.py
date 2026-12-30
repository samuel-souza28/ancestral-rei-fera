"""Referência dos retratos dos personagens (bustos de frente, tirados da arte aprovada) para o pedido do Gemini. Uso: python3 tools/ref_retratos.py saida.png nome nome nome nome"""
import cv2, numpy as np, os, sys
N = 560; O = []; MAO = {'gilma': ('tools/reino_npc/gilma.jpg', 321, 143, 255), 'jupiter': ('tools/jupiter/parado.jpg', 154, 134, 262)}      # meio, topo e lado do quadro, à mão
for q in sys.argv[2:]:
    if q in MAO: p, cx, y0, k = MAO[q]; O.append(cv2.resize(cv2.copyMakeBorder(cv2.imread(p), 0, 0, 200, 0, cv2.BORDER_CONSTANT, value=(255, 0, 255))[y0:y0 + k, cx + 200 - k // 2:cx + 200 + k // 2], (N, N), interpolation=cv2.INTER_CUBIC)); continue
    p = f'tools/reino_npc/{q}.jpg'; a = cv2.imread(p if os.path.exists(p) else f'tools/reino_povo/vistas/{q}.jpg'); fr = np.median(a[:20, :20].reshape(-1, 3), 0); m = (np.abs(a.astype(np.int32) - fr).sum(2) > 130).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); n, L, st, _ = cv2.connectedComponentsWithStats(m)
    b = sorted((s for s in st[1:] if s[4] > .4 * st[1:, 4].max()), key=lambda s: (s[1] // 150, s[0]))[0]; x, y, w, h = map(int, b[:4]); k = int(h * .47); cx = x + w // 2; y0 = y - int(k * .08); r = a[max(0, y0):y0 + k, max(0, cx - k // 2):cx + k // 2]; r = cv2.copyMakeBorder(r, max(0, -y0), 0, max(0, k // 2 - cx), 0, cv2.BORDER_CONSTANT, value=(255, 0, 255)); O.append(cv2.resize(r, (N, N), interpolation=cv2.INTER_CUBIC))
cv2.imwrite(sys.argv[1], np.hstack(O))
