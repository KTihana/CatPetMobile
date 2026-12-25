"""The shopkeepers' aprons, made like the other clothes:  python tools/blender/garment_town.py apron_bruno:adult:fluff ...  (add paint)"""
from garment import *
def bib(w, top=.12, waist=.42):
    """Keeps a bib on the chest, a loop round the neck and a tie round the middle."""
    def e(p, d, f):
        I = f.info; r = I['S']['r']; k = r / .285; ch, hip, nb = I['ch'], I['hip'], I['nb']; ax = I['nt'] - nb; L = np.linalg.norm(ax); up = (p - v(*nb)) @ v(*(ax / L)); y = np.abs(p[..., 1]); xw = hip[0] + (ch[0] - hip[0]) * waist
        b = np.maximum(np.maximum(y - w * k, p[..., 2] - ch[2] - top * k), xw - p[..., 0]); loop = np.maximum(.42 * L - up - .055 * k, ch[0] - r * .9 - p[..., 0]); tie = np.abs(p[..., 0] - xw) - .035 * k
        return smax(d, np.minimum(np.minimum(b, loop), tie).astype(F), .010)
    return e
def tools_(B):
    k = B.k; a, b, c = B.front(np.array([.10, .10, .10]) * k, np.array([-.075, -.01, .06]) * k, .050 * k); up = np.array([-.25, 0, 1.]); up /= np.linalg.norm(up)
    return [('pen', lambda p: capsule(p, tuple(a - up * .03 * k), tuple(a + up * .11 * k), .014 * k), 'f2b84b', lambda P, N, q: mixc(q, hx('e8705a'), 1. * ((P - a) @ up > .085 * k)), .2, .003), ('rul', lambda p: capsule(p, tuple(b - up * .03 * k), tuple(b + up * .13 * k), .016 * k), 'f6e7bf', lambda P, N, q: mixc(q, INK, .9 * (np.mod(((P - b) @ up) / (.022 * k), 1) < .22)), .2, .003), ('scr', lambda p: capsule(p, tuple(c - up * .02 * k), tuple(c + up * .10 * k), .019 * k), 'c9503a', None, .5, .003)]
@garment
def apron_bruno():
    def fn(d, c):
        u, w_ = d['chest'].T; c = canv(d, c); s_ = d['onchest'] * 1.; pk = np.maximum(np.abs(u) - .115, np.abs(w_ + .075) - .055); c = mixc(c, hx('a9683c'), s_ * ss(.003, -.003, pk)); c = mixc(c, INK, .85 * s_ * ln(pk, .004)); c = mixc(c, hx('f3dcae'), .9 * s_ * ln(pk + .012, .003) * (np.mod((u + w_) / .022, 1) < .6)); e = np.abs(np.abs(u) - .148); return mixc(c, hx('f3dcae'), .9 * s_ * ln(e, .003) * (np.mod(w_ / .024, 1) < .6))
    return Garment('apron_bruno', '7d4a2e', thick=.036, hem=.10, sleeve=0, neck=.42, cuff=.004, res=.022, fn=fn, extra=bib(.17), adds=tools_)
@garment
def apron_pepper():
    def fn(d, c):
        u, w_ = d['chest'].T; s_ = d['onchest'] * 1.; g = .5 * (np.mod(u / .05, 1) < .5) + .5 * (np.mod(w_ / .05, 1) < .5); c = mixc(c, hx('57a395'), g * .85); e = np.abs(u) > .135 - .010 * np.abs(np.sin(w_ * 70)); c = mixc(c, hx('fffaf0'), s_ * e); c = mixc(c, INK, .6 * s_ * ln(np.abs(u) - .135 + .010 * np.abs(np.sin(w_ * 70)), .003)); h = hrt(u, w_ + .07, .055); c = mixc(c, INK, s_ * hrt(u, w_ + .07, .063)); return mixc(c, hx('e8705a'), s_ * h)
    return Garment('apron_pepper', 'eef8f2', thick=.034, hem=.10, sleeve=0, neck=.42, cuff=.010, res=.022, fn=fn, extra=bib(.165))
if __name__ == '__main__':
    a = sys.argv[1:]; do = 'paint' if 'paint' in a else 'build'
    for q in [x for x in a if ':' in x]: i, s_, w = q.split(':'); getattr(G_[i], do)(s_, w)
