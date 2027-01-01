#!/usr/bin/env python3
"""Slime de Diamante -> assets/mon/cr_slime_r0.png (colunas: normal, no ar, dor) e _r3.png (estilhaça). As poses vêm de /home/claude/salao_cristal/slime.pkl (slime_monta.py, arte do Samuel); o movimento é de código (salao.gd)."""
import sys, pickle, json; sys.path[:0] = ['tools']; import arte_salao_cristal as S, arte_cogumelos as A
V, DO, AR = pickle.load(open('/home/claude/salao_cristal/slime.pkl', 'rb')); casa = lambda p: A.casa(p, (p.shape[1] / 2, 0, p.shape[0] - 1), 196 / 283.); L = [[casa(V[k]), casa(AR[k]), casa(DO[k])] for k in range(5)]
A.grava('assets/mon/cr_slime_r0.png', L); A.grava('assets/mon/cr_slime_r3.png', [S.quebra(L[k][0], 11 + k) for k in range(5)]); an = lambda row, seq, fps: dict(row=row, n=len(seq), seq=seq, fps=fps); D = json.load(open('data/mon_sheets.json'))
D['cr_slime'] = dict(cell=288, esp=True, ground=258, cx=144, anims=dict(Idle=an(0, [0], 4), Air=an(0, [1], 4), Hurt=an(0, [2], 4), Death=an(3, list(range(7)), 12))); json.dump(D, open('data/mon_sheets.json', 'w'), separators=(',', ':'))
