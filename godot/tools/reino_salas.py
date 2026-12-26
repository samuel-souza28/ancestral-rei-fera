# Interiores do Reino Nobre: a arte do Gemini (tools/reino_salas/*.jpg, feita sobre tools/reino_sala_molde.py) vira assets/reino/sala_<nome>.webp e data/reino_salas.json.
# A arte ampliada 4x pelo restaurador fica fora do projeto (/tmp/sala4_*.png, feita por /home/claude/sr); sem ela, amplia por interpolação.
import cv2, json, os, numpy as np
S = json.load(open('tools/reino_salas/salas.json')); PAR, ESP = 236, 30
# janelas: x do meio, topo, largura, altura, arco; luzes: lampiões de parede; piso para o som dos passos
EX = {'loja-madeira': dict(piso='madeira', janelas=[[155, -196, 84, 88, 0]], luzes=[[52, -150], [597, -146]]),
      'loja-pedra': dict(piso='pedra', janelas=[[806, -200, 72, 92, 1]], luzes=[[300, -90], [742, -150]]),
      'loja-fina': dict(piso='madeira', janelas=[[120, -208, 88, 112, 1], [780, -208, 88, 112, 1]], luzes=[[200, -146], [700, -146]]),
      'salao-madeira': dict(piso='madeira', janelas=[[630, -208, 84, 84, 0]], luzes=[[500, -150], [1060, -150]]),
      'salao-nobre': dict(piso='pedra', janelas=[[300, -206, 80, 126, 1], [680, -206, 80, 126, 1]], luzes=[[190, -150], [490, -150], [860, -150]])}
R = {}
for n, s in S.items():
    f = '/tmp/sala4_%s.png' % n; i = cv2.imread(f) if os.path.exists(f) else cv2.resize(cv2.imread('tools/reino_salas/%s.jpg' % n), None, fx=2.4, fy=2.4, interpolation=cv2.INTER_CUBIC)
    k = i.shape[1] / 3840; w, d = s['sala'][0]; e = 2. if w < 1000 else 1.6; W, H = int((w + 2 * ESP) * e), int((PAR + 24 + d + 40) * e)
    # canto (-ESP, -PAR-24) da sala na arte
    a = s['e'] * k / e; M = np.float32([[a, 0, (s['ox'] - ESP * s['e']) * k], [0, a, (s['oy'] - (PAR + 24) * s['e']) * k]]); o = cv2.warpAffine(i, M, (W, H), flags=cv2.INTER_AREA | cv2.WARP_INVERSE_MAP if a < 1 else cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE)
    cv2.imwrite('assets/reino/sala_%s.webp' % n, o, [cv2.IMWRITE_WEBP_QUALITY, 97]); R[n] = dict(esc=e, w=w, d=d, porta=s['porta'][0], balcao=s['balcao'], coluna=s.get('coluna', []), guiche=s.get('guiche', []), lareira=s.get('lareira', []), escada=s.get('escada', []), **EX[n]); print(n, o.shape, round(a, 2))
json.dump(R, open('data/reino_salas.json', 'w'))
