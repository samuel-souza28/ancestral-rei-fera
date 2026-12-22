"""Traço à mão, como o do sprite da Torre: engrossa, afina, treme um pouco e tem a borda macia."""
import cairocffi as cairo
import numpy as np


def traco_mao(k, w, cor, var=.34, macio=.30):
    """passa o traço no caminho atual do contexto k como no sprite: engrossa, afina, treme um pouco e tem a borda macia"""
    cam = k.copy_path_flat(); k.new_path(); subs = []; pts = []
    for t, q in cam:
        if t == cairo.PATH_MOVE_TO:
            if len(pts) > 1: subs.append(pts)
            pts = [q]
        elif t == cairo.PATH_LINE_TO: pts.append(q)
        elif t == cairo.PATH_CLOSE_PATH and pts: pts.append(pts[0]); subs.append(pts); pts = []
    if len(pts) > 1: subs.append(pts)
    cor = tuple(cor) + ((1.,) if len(cor) == 3 else ()); k.set_line_cap(cairo.LINE_CAP_ROUND)
    for ps in subs:
        ps = np.float64(ps); d = np.hypot(*np.diff(ps, axis=0).T); keep = np.r_[True, d > 1e-6]; ps = ps[keep]; d = d[d > 1e-6]
        if not len(d): continue
        L = np.r_[0, d.cumsum()]; n = max(2, int(L[-1] / (w * 1.1)) + 1); u = np.linspace(0, L[-1], n); X, Y = np.interp(u, L, ps[:, 0]), np.interp(u, L, ps[:, 1])
        r = np.random.default_rng(int(abs(ps[0].sum() * 13 + L[-1] * 7)) % 99991); a = r.uniform(0, 7, 6); z = u / w; fecha_ = np.hypot(*(ps[0] - ps[-1])) < 1e-6
        o = (np.sin(z * .23 + a[0]) + .7 * np.sin(z * .51 + a[1]) + .45 * np.sin(z * 1.1 + a[2])) / 1.6; e = w * (1 + var * o); m = w * .13 * (np.sin(z * .31 + a[3]) + .6 * np.sin(z * .83 + a[4]))
        if fecha_: j = np.clip(np.minimum(u, L[-1] - u) / (w * 5), 0, 1); e = w + (e - w) * j; m = m * j
        X += m; Y += m * np.cos(a[5])
        for g, al in (((1.75, macio), (1., 1.)) if macio else ((1., 1.),)):
            if al < 1: k.push_group()
            k.set_source_rgba(*cor[:3], 1 if al < 1 else cor[3])
            for i in range(n - 1): k.set_line_width(float((e[i] + e[i + 1]) / 2 * g)); k.move_to(X[i], Y[i]); k.line_to(X[i + 1], Y[i + 1]); k.stroke()
            if al < 1: k.pop_group_to_source(); k.paint_with_alpha(al * cor[3])
