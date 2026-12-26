#!/usr/bin/env python3
"""Alinha a arte da muralha (arte_muro_N.jpg, do Samuel) com o guia N e devolve na folha do guia.  uso: reino_encaixa.py <pasta dos guias>  -> /tmp/enc_N.png"""
import cv2, sys, os, numpy as np
sys.path.insert(0, '/home/claude/sr'); from sr import sessao, x4
G = ['1-norte', '2-diagonal-59', '3-diagonal-34', '4-inclinada-16', '5-castelo', '6-portao']; S = None
def linhas(im):
    g = cv2.cvtColor(im, cv2.COLOR_BGR2GRAY).astype(np.float32); m = ((im[..., 2].astype(int) + im[..., 0]) / 2 - im[..., 1] > 110).astype(np.float32); e = np.clip(cv2.GaussianBlur(g, (0, 0), 6) - g, 0, 60) / 60; return m, e
def alvo(im): m, e = linhas(im); return cv2.GaussianBlur(m * 160 + e * 95, (0, 0), 1.2).astype(np.float32)
if __name__ == '__main__':
    for n, nm in enumerate(G, 1):
        if sys.argv[2:] and str(n) not in sys.argv[2:]: continue
        a = cv2.imread('tools/reino_nobre/arte_muro_%d.jpg' % n); g = cv2.imread('%s/guia-%s.png' % (sys.argv[1], nm)); H, W = g.shape[:2]; k = 1100 / max(H, W); w, h = int(W * k), int(H * k)
        p, q = alvo(cv2.resize(g, (w, h), interpolation=cv2.INTER_AREA)), alvo(cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)); M = np.eye(2, 3, dtype=np.float32)
        for s in (9, 5, 3): c, M = cv2.findTransformECC(p, q, M, cv2.MOTION_AFFINE, (3, 200, 1e-7), None, s)
        # resto: deslocamento suave, medido por blocos
        z = cv2.warpAffine(q, M, (w, h), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE); f = cv2.calcOpticalFlowFarneback(np.uint8(np.clip(p, 0, 255)), np.uint8(np.clip(z, 0, 255)), None, .5, 3, 41, 4, 7, 1.5, cv2.OPTFLOW_FARNEBACK_GAUSSIAN); peso = cv2.GaussianBlur(p * 0 + (np.abs(cv2.Laplacian(p, cv2.CV_32F)) > 6), (0, 0), 14) + 1e-3
        f = np.dstack([cv2.GaussianBlur(f[..., i] * (np.abs(cv2.Laplacian(p, cv2.CV_32F)) > 6), (0, 0), 14) / peso for i in (0, 1)]); f = np.clip(f, -8, 8) * (n < 6);       # na folha 6 a arte tem detalhes próprios no portão: só o alinhamento geral
        m0 = p > 0; r = np.hypot(f[..., 0], f[..., 1])[np.abs(cv2.Laplacian(p, cv2.CV_32F)) > 6]
        print(nm, a.shape, 'cc %.3f' % c, 'M', M.round(4).tolist(), 'resto px da folha: média %.1f p95 %.1f' % (r.mean() / k, np.percentile(r, 95) / k), flush=True)
        o = '/tmp/sr_muro_%d.png' % n
        if not os.path.exists(o): S = S or sessao('/home/claude/sr/realesr-animevideov3.pth'); b = np.clip(np.rint(x4(S, a, t=378)), 0, 255).astype(np.uint8) if max(a.shape) < 2000 else a; cv2.imwrite(o, b)
        b = cv2.imread(o); kb = b.shape[1] / w; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); xs, ys = (xx + .5) * k - .5, (yy + .5) * k - .5; F2 = cv2.resize(f, (W, H), interpolation=cv2.INTER_LINEAR); xs = xs + F2[..., 0]; ys = ys + F2[..., 1]
        u = M[0, 0] * xs + M[0, 1] * ys + M[0, 2]; v = M[1, 0] * xs + M[1, 1] * ys + M[1, 2]; r = W / b.shape[1]; b = cv2.GaussianBlur(b, (0, 0), .4 / r) if r < .8 else b
        cv2.imwrite('/tmp/enc_%d.png' % n, cv2.remap(b, ((u + .5) * kb - .5).astype(np.float32), ((v + .5) * b.shape[0] / h - .5).astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT, borderValue=(255, 0, 255)))
