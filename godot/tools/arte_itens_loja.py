"""Os 100 itens das lojas (folhas 5x2 do Gemini, fundo magenta) -> assets/ui/inv/it_<chave>.png, 128 x 128. Fontes em tools/loja_itens/."""
import cv2, numpy as np
FOLHAS = {
 'emporio': 'emp_maca emp_tocha emp_isca emp_pote emp_corda emp_mapa1 emp_pa emp_bussola emp_lanterna emp_mochila',
 'padaria': 'pad_pao pad_broa pad_centeio pad_mel pad_rosca pad_empada pad_torta pad_merenda pad_biscoito pad_bolo',
 'armas': 'arm_estrepe arm_amolar arm_elmo arm_ombreira arm_luvas arm_botas arm_couraca arm_elmoreal arm_malha arm_capita',
 'alquimia': 'alq_cha alq_noturno alq_fumaca alq_calor alq_antichama alq_gmana alq_gvida alq_aprendiz alq_fera alq_fenix',
 'joias': 'joi_quartzo joi_onix joi_agata joi_po joi_broche joi_marinha joi_granada joi_perolas joi_citrino joi_olho',
 'alfaiate': 'alf_lenco alf_capuz alf_luvas alf_botas alf_feltro alf_chapeu alf_gibao alf_encerado alf_gala alf_corvo',
 'bar': 'bar_bolinho bar_cha bar_leite bar_suco bar_ponche bar_espeto bar_caldo bar_guardanapo bar_cesta bar_rodada',
 'guilda': 'gui_contrato gui_marco gui_volta gui_diario gui_kit gui_guia gui_cartaz gui_bronze gui_prata gui_brasao',
 'coruja': 'cor_vela cor_po cor_fogo cor_olho cor_pena cor_teixo cor_ampulheta cor_varinha cor_grimorio cor_luas',
 'banco': 'ban_selo ban_livro ban_lupa ban_seguro ban_passe ban_titulo ban_moeda ban_cofre ban_bolsa ban_anel'}
def solta(c):                                   # tira o magenta: o de fora e o dos furos vira transparente; fumaça e brilho ficam translúcidos
    f = c.astype(np.float32) / 255; b, g, r = f[..., 0], f[..., 1], f[..., 2]; m = np.clip(np.minimum(r, b) - g, 0, 1); fundo = m > .82
    mole = m > .16; n, lb = cv2.connectedComponents(mole.astype(np.uint8), connectivity=8); toca = np.zeros(n, bool); toca[np.unique(lb[fundo])] = True; toca[0] = False
    furo = cv2.connectedComponentsWithStats(fundo.astype(np.uint8))[2]; s = toca[lb]; s = s | (cv2.dilate(fundo.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0)
    a = np.where(s, 1 - np.clip(m / .96, 0, 1), 1.0); a = np.where(a < .05, 0, a); k = np.maximum(a, .05)[..., None]
    cor = np.where(s[..., None], (f - (1 - a[..., None]) * np.float32([1, 0, 1])) / k, f).clip(0, 1)
    lim = cor[..., 1] + .30 * (a > .9)                # sobra de rosa na beirada
    borda = cv2.dilate(fundo.astype(np.uint8), np.ones((9, 9), np.uint8)) > 0
    for i in (0, 2): cor[..., i] = np.where(borda & (np.minimum(cor[..., 0], cor[..., 2]) > cor[..., 1] + .04), np.minimum(cor[..., i], np.maximum(cor[..., 1], cor[..., i] - (np.minimum(cor[..., 0], cor[..., 2]) - cor[..., 1]) * .9)), cor[..., i])
    return cor, a
def main():
    todos = []
    for n, ks in FOLHAS.items():
        im = cv2.imread(f'tools/loja_itens/{n}.jpg'); H, W = im.shape[:2]
        for i, k in enumerate(ks.split()):
            c = im[(i // 5) * H // 2:(i // 5 + 1) * H // 2, (i % 5) * W // 5:(i % 5 + 1) * W // 5]; cor, a = solta(c)
            nb, lb, st, _ = cv2.connectedComponentsWithStats((a > .30).astype(np.uint8)); ok = [j for j in range(1, nb) if st[j, 4] > 6 and 3 < st[j, 0] + st[j, 2] / 2 < c.shape[1] - 3]
            ys, xs = np.nonzero(np.isin(lb, ok)); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1; g = 3; y0, x0 = max(0, y0 - g), max(0, x0 - g); y1, x1 = min(c.shape[0], y1 + g), min(c.shape[1], x1 + g)
            q = np.dstack([cor * a[..., None], a])[y0:y1, x0:x1]; e = 120 / max(q.shape[:2]); q = cv2.resize(q, (max(1, round(q.shape[1] * e)), max(1, round(q.shape[0] * e))), interpolation=cv2.INTER_AREA)
            o = np.zeros((128, 128, 4), np.float32); y, x = (128 - q.shape[0]) // 2, (128 - q.shape[1]) // 2; o[y:y + q.shape[0], x:x + q.shape[1]] = q
            yy, xx = np.mgrid[:128, :128]; bo = np.minimum(np.minimum(xx, 127 - xx), np.minimum(yy, 127 - yy)) - 3; w = np.where(o[..., 3] < .7, np.clip(bo / 14, 0, 1), 1)[..., None]; o = o * w      # o brilho se apaga antes da beirada
            o[..., :3] = o[..., :3] / np.maximum(o[..., 3:], 1e-3); o = (o.clip(0, 1) * 255).round().astype(np.uint8); cv2.imwrite(f'assets/ui/inv/it_{k}.png', o); todos.append(o)
    F = np.zeros((10 * 132, 10 * 132, 3), np.float32) + np.float32([24, 31, 18])
    for i, o in enumerate(todos):
        y, x = i // 10 * 132 + 2, i % 10 * 132 + 2; al = o[..., 3:] / 255.; F[y:y + 128, x:x + 128] = F[y:y + 128, x:x + 128] * (1 - al) + o[..., :3] * al
    cv2.imwrite('/tmp/itens.png', F.astype(np.uint8))
main()
