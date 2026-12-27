# Depois de anda_luta.py e elmo.py: tira o azul que vazou para o elmo e o aço, e os retalhos brancos que sobraram no pano (cor vinda dos vizinhos certos). Mexe nos atlas sold_*.webp e nas máscaras.
import cv2, json, numpy as np
J = json.load(open('data/reino_soldados_anim.json'))
for nm in ('anda', 'golpe', 'dano', 'cai'):
    f = f'assets/reino/sold_{nm}'; A = cv2.imread(f + '.webp', -1); M = cv2.imread(f + '_m.png', -1); G = cv2.resize(M, (A.shape[1], A.shape[0]), interpolation=cv2.INTER_LINEAR); G0 = G.copy(); na = nb = 0
    for q in J[nm]['q']:
        x, y, w, h = map(int, q[:4]); a = A[y:y + h, x:x + w]; m = G[y:y + h, x:x + w]; al = a[..., 3]; cor = a[..., :3].copy(); b = cor.astype(int); azul = ((b[..., 0] - b[..., 2]) > 35) & (al > 60)
        if nm == 'golpe' and 40 <= J[nm]['q'].index(q) < 48:      # vista NO: o avesso do escudo é couro, sem azul
            n, L, s, c = cv2.connectedComponentsWithStats((azul | (m[..., 2] > 60)).astype(np.uint8)); k = np.zeros((h, w), np.uint8); xs = np.where(al > 100)[1].min() + 46 * (h > 0)
            for i in range(1, n):
                if s[i][4] > 60 and c[i][0] < xs and s[i][0] + s[i][2] < xs + 16: k |= (L == i).astype(np.uint8)
            if k.any(): k = cv2.dilate(k, np.ones((7, 7), np.uint8)); cor = cv2.inpaint(cor, k, 5, cv2.INPAINT_TELEA); m[k > 0] = 0; azul &= k == 0
        # 1) azul no aço
        n, L, s, c = cv2.connectedComponentsWithStats((azul | (m[..., 2] > 100)).astype(np.uint8)); fora = np.zeros((h, w), np.uint8)
        for i in range(1, n):
            k = (L == i).astype(np.uint8); ar = s[i][4]
            if ar < 12 or ar > 1500: continue
            anel = cv2.dilate(k, np.ones((9, 9), np.uint8)) - k; verde = (m[..., 1][anel > 0] > 110).mean()
            cabeca = q[6] is not None and c[i][1] < q[7] - q[5] + 50 and abs(c[i][0] - (q[6] - q[4])) < 34
            if (cabeca and verde > .25) or (ar < 500 and verde > .5): fora |= k
        if fora.any():
            fora = cv2.dilate(fora, np.ones((5, 5), np.uint8)); cor = cv2.inpaint(cor, fora, 4, cv2.INPAINT_TELEA); m[..., 2][fora > 0] = 0; m[..., 1][fora > 0] = 255; na += 1
        # 2) retalho branco no meio do pano
        b = cor.astype(int); mn = b.min(2); mx = b.max(2); pano = m[..., 2] > 128; br = (mx > 150) & (mx - mn < 75) & (al > 200) & ~pano; per = cv2.dilate(pano.astype(np.uint8), np.ones((9, 9), np.uint8)) > 0
        n, L, s, c = cv2.connectedComponentsWithStats((br | ((mx > 150) & (mx - mn < 50) & pano)).astype(np.uint8)); fora = np.zeros((h, w), np.uint8)
        for i in range(1, n):
            k = (L == i).astype(np.uint8); ar = s[i][4]
            if ar < 3 or ar > 420: continue
            anel = cv2.dilate(k, np.ones((7, 7), np.uint8)) - k
            if (m[..., 2][anel > 0] > 90).mean() > .34 and (m[..., 1][anel > 0] > 140).mean() < .22: fora |= k
        if fora.any():
            fora = cv2.dilate(fora, np.ones((3, 3), np.uint8)); ouro = (b[..., 2] - b[..., 0] > 60); fora[ouro] = 0; cor = cv2.inpaint(cor, fora, 3, cv2.INPAINT_TELEA); m[..., 2][fora > 0] = 255; m[..., 1][fora > 0] = 0; nb += 1
        a[..., :3] = cor
    print(nm, na, nb); cv2.imwrite(f + '.webp', A, [cv2.IMWRITE_WEBP_QUALITY, 100]); cv2.imwrite(f + '_m.png', cv2.resize(G, (M.shape[1], M.shape[0]), interpolation=cv2.INTER_AREA))
