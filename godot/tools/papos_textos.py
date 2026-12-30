"""tools/papos_textos.txt -> data/papos.json (scripts/papos.gd). Confere o tamanho das falas e os emojis."""
import json, re
em = json.load(open('data/papos_emojis.json')); G = ('crianca', 'povo', 'guarda', 'nobre'); J = {'pares': {}, 'grupos': {}, 'chuva': [], 'noite': []}
for n, l in enumerate(open('tools/papos_textos.txt'), 1):
    l = l.strip()
    if not l or l[0] == '#': continue
    k, s = l.split(' = '); k = k.split(); r = []
    for x in s.split(' | '):
        q, t = x[0], x[1:].strip(); e = re.findall(r':(\w+):', t); t = re.sub(r'\s*:\w+:\s*', ' ', t).strip()
        assert q in 'ab' and all(i in em for i in e) and len(t) <= 32, (n, t, e); r.append([0 if q == 'a' else 1, t, e])
    if len(k) == 1: J[k[0]].append(r); continue
    if k[0] > k[1]: k = k[::-1]; r = [[1 - q, t, e] for q, t, e in r]      # chave em ordem alfabética
    J['grupos' if k[0] in G else 'pares'].setdefault('+'.join(k), []).append(r)
J['sozinho'] = {'crianca': ['oi', 'feliz', 'corre', 'lingua', 'estrela'], 'povo': ['oi', 'feliz', 'timido'], 'guarda': ['escudo', 'olhos', 'oi'], 'nobre': ['coroa', 'olhos', 'oi'], 'bento': ['peixe', 'oi', 'pisca'], 'rosa': ['flor', 'amor', 'oi'], 'kael': ['musica', 'legal'],
    'marta': ['sopa', 'pao', 'amor'], 'tomas': ['carta', 'corre'], 'nina': ['leite', 'coelho', 'oi'], 'mila': ['lobo', 'oi', 'feliz'], 'caio': ['opa', 'oi'], 'celeste': ['sabao', 'oi'], 'damiao': ['milho', 'oi'], 'brena': ['martelo', 'oi'], 'zaira': ['pocao', 'pisca'], 'iris': ['gato', 'oi', 'legal'],
    'tadeu': ['suor', 'olhos'], 'livia': ['timido', 'borboleta'], 'silvano': ['livro', 'pensa'], 'valdemar': ['raiva', 'coroa']}
json.dump(J, open('data/papos.json', 'w'), ensure_ascii=False, indent=0); print(len(J['pares']), 'duplas,', sum(map(len, J['pares'].values())) + sum(map(len, J['grupos'].values())) + len(J['chuva']) + len(J['noite']), 'conversas', {k: len(v) for k, v in J['grupos'].items()})
