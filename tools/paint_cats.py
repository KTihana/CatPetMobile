"""Coats for the eight cats:  python tools/paint_cats.py adult:std:0 adult:fluff:4   (stage:mesh:cat)"""
import sys; sys.path.insert(0, 'tools/blender')
from paint import *
C = dict(  # base, patch A, patch B, muzzle+chest, socks, inner ear, tail tip, marks
 mindi=dict(base='ea9148', chest='fbe5c4', sock='fdebd0', inner='f2a6a0', tip='fbe5c4', mark='bd5a2c', kind='tabby'),
 mochi=dict(base='f5e2c3', chest='fff8ea', sock='fff8ea', inner='f0a9a0', tip='c4966a', mark='c4966a', kind='points'),
 otto=dict(base='3b3543', chest='f8f2ea', sock='f8f2ea', inner='e59aa4', tip='f8f2ea', mark='55495f', kind='tuxedo'),
 patches=dict(base='fbf3e7', chest='fffaf1', sock='fffaf1', inner='f0a5a0', tip='463a4a', mark='e4863f', b='463a4a', kind='calico'),
 spooks=dict(base='33314c', chest='454466', sock='33314c', inner='9a74a4', tip='454466', mark='4d4c72', kind='shadow'),
 luna=dict(base='c8b4ea', chest='f7f1ff', sock='a8cbef', inner='f3b6d2', tip='ffeaa6', mark='a8cbef', b='ffeaa6', kind='moon'),
 cosmo=dict(base='323d78', chest='5a75bd', sock='28305f', inner='8a6cc0', tip='1f2550', mark='ffd98c', kind='stars'),
 commet=dict(base='d94f3e', chest='f7a34c', sock='6b4798', inner='7d56a8', tip='ffd86a', mark='f59440', kind='flame'))
ID = list(C)
def edge(x, w=.012): return ss(-w, w, x)
def paint(stage, var, k, size=1024):
    b = Bake(f'build/art/cat_{stage}_{var}.npz', size); d = b.d; c = {q: hx(v) if len(v) == 6 and q != 'kind' else v for q, v in C[ID[k]].items()}; P, N = b.P, b.N; n = len(P); kind = c['kind']
    h = b.at(d['head']); fy, fz, fx = h[:, 0], h[:, 1], h[:, 2]; hm = ss(.45, .6, h[:, 3]); ay = np.abs(fy); part = d['part'][b.V[:, 0]]; tt = b.at(d['tailt']); tail = part == 5; legs = (part > 0) & (part < 5); ear = b.at(d['earz']); inner = b.at(d['inner']); ao = b.at(d['ao'])
    x, y, z = P.T; r = np.random.default_rng(k + 3); wob = .035 * np.sin(x * 23 + 1.3) + .03 * np.sin(y * 31 + z * 17) + .025 * np.sin(z * 41 + x * 11)
    col = np.tile(c['base'], (n, 1)); body = (1 - hm) * ~tail
    def put(m, q): nonlocal col; col = col + (q - col) * np.clip(m, 0, 1)[:, None]
    # chest and tummy, socks, tail tip
    zb = P[:, 2]; chest = edge(-.45 * N[:, 2] + .55 * N[:, 0] * (x > .15) - .30 + wob, .06) * body * ~legs * (N[:, 0] > -.75)
    put(chest, c['chest'])
    if kind not in ('shadow',): put(edge(.150 - zb + wob * .7, .008) * legs, c['sock'])
    if kind == 'tabby':
        s = np.sin(x * 26 + ay * 0 + np.abs(y) * 9 + wob * 9); put(edge(s - .42, .10) * body * (1 - chest) * edge(N[:, 2] + .45, .12), c['mark'])
        put(edge(np.sin(zb * 62 + wob * 6) - .5, .10) * legs * (zb > .165) * (zb < .42) * edge(np.abs(N[:, 1]) - .3, .1), c['mark']); put(edge(np.sin(tt * 42) - .3, .1) * tail * (tt < .8), c['mark'])
        for q in (0, .27, -.27): put(edge(.052 * ss(.40, .62, fz) * ss(1.02, .8, fz) - np.abs(fy - q * (1 + .3 * (fz - .5))), .008) * hm * (fz > .38) * edge(fx + .15, .1), c['mark'])
        put(edge(np.sin(fz * 15 + ay * 2) - .5, .1) * hm * (fx < -.05) * edge(ay * 0 + .7 - np.abs(fz), .1), c['mark']); put(edge(.055 - np.abs(fz + .02 + (ay - .8) * .45), .008) * hm * (ay > .74) * (fx > -.15), c['mark']); put(edge(.050 - np.abs(fz + .24 + (ay - .8) * .45), .008) * hm * (ay > .80) * (fx > -.15), c['mark'])
    if kind == 'points': put(edge(tt - .30 + wob, .10) * tail, c['mark']); put(edge(ear - .35, .15), c['mark']); put(edge(.20 - np.sqrt((x + .42) ** 2 + (y - .16) ** 2 + (z - .66) ** 2) + wob, .02) * body, c['mark'])
    if kind == 'tuxedo': put(hm * (fx > .2) * edge(.10 - ay + np.clip(-fz + .18, 0, 1) * .34 + wob * .6, .012) * edge(.62 - fz, .03), c['chest'])
    if kind == 'calico':
        for p0, R, q in [((-.05, .22, .66), .24, 'mark'), ((-.42, -.12, .70), .26, 'b'), ((.18, -.25, .50), .15, 'mark'), ((-.42, .26, .36), .15, 'b')]: put(edge(R - np.linalg.norm(P - p0, axis=1) + wob * 1.3, .012) * body, c[q])
        put(edge(np.minimum(fy - .13 + wob, fz + .10 + .3 * wob), .012) * hm, c['mark']); put(edge(np.minimum(-fy - .30 + wob, fz - .20 + wob), .012) * hm, c['b']); put(edge(np.sin(tt * 15 + 1) + .1, .06) * tail, c['mark'])
    if kind == 'shadow': put(edge(np.sin(zb * 34 + x * 9 + wob * 14) - .72, .2) * .6, c['mark'])
    if kind == 'moon':
        put(edge(.23 - np.linalg.norm(P - (-.30, .16, .70), axis=1) + wob, .012) * body, c['mark']); put(edge(tt - .35 + wob, .05) * tail, c['mark']); put(edge(ear - .55, .12), c['mark'])
        put(edge(.19 - np.hypot(fy, fz - .58), .008) * edge(np.hypot(fy - .10, fz - .64) - .165, .008) * hm * (fx > 0), c['b'])
    if kind == 'flame': put(edge(np.sin(x * 15 + np.abs(y) * 12 + 3 * np.sin(z * 14)) - .55, .08) * body * (1 - chest) * edge(N[:, 2] + .2, .1), c['mark']); put(edge(tt - .28 + wob * 2, .04) * tail, c['mark']); put(edge(ear - .40, .12), c['mark']); put(hm * (fx > .1) * edge(.10 * (1 - np.abs(fz - .6) * 2.6) - np.abs(ay - .12 * np.sin(fz * 9)), .01), c['mark'])
    if kind != 'shadow': put(edge(tt - (.80 if kind != 'flame' else .62) + wob, .02) * tail, c['tip'])
    # muzzle, inner ear
    put(edge(1 - np.sqrt((fy / .43) ** 2 + ((fz + .44) / .27) ** 2) + wob, .03) * hm * (fx > .25), c['chest']); put(edge(inner - .45, .22), c['inner'])
    # fur flow: back along the body, down the legs, out from the nose on the face
    flow = np.stack([-np.ones(n), .25 * np.sign(y), -.35 * np.ones(n)], 1); flow[legs] = (0, 0, -1); flow[tail] = (-.3, 0, 1); q = hm > .5; flow[q] = np.stack([-.25 * np.ones(q.sum()), fy[q], fz[q] + .25], 1)
    col = b.dabs(col, flow, step=.050, long=2.3, op=.52, hue=4, val=.055, seed=k + 1)
    if kind == 'stars':
        for i in range(120):
            p = P[r.integers(n)]; s = r.uniform(.006, .015); e = np.linalg.norm(P - p, axis=1); put(edge(s - e, .002), c['mark'] if i % 3 else np.ones(3))
        for i in range(9):
            p = P[r.integers(n)]; w = P[np.argsort(np.abs(np.linalg.norm(P - p, axis=1) - .12))[:400]]; pts = [p, w[r.integers(400)], w[r.integers(400)]]
            col = b.ink(col, pts, .0022, .8, i, False, c['mark']); 
            for q in pts: put(edge(.014 - np.linalg.norm(P - q, axis=1), .002), np.array([1, .96, .8]))
    col = warm_ao(col, ao, np.array([.70, .42, .52]), .50)
    # hand-drawn ticks: fur on the back, chest and cheeks, toes, the ear rim
    dark = kind in ('shadow', 'tuxedo', 'stars'); ic = INK if not dark else INK * .5; S = d['proxy'][0]; hs = d['proxy'][1][2] / .93
    def tick(p, dr, ln, w, sd, colour=ic, op=.75):
        i = np.argmin(((P - p) ** 2).sum(1)); q, m = P[i], N[i]; dr = np.array(dr, float); dr -= m * (dr @ m); dr /= np.linalg.norm(dr) + 1e-9; sd_ = np.cross(m, dr); t = np.linspace(0, 1, 7)[:, None]; return b.ink(col, q + dr * ln * t + sd_ * ln * .22 * np.sin(t * 2.4), w, op, sd, True, colour, .0008)
    for s in (1, -1):
        for j, (yy, zz) in enumerate([(.86, -.20), (.88, -.33), (.84, -.46)]): col = tick(S + np.array([.44, s * yy, zz]) * hs, (-.4, s, -.25), .055, .0030, j)
        for j in range(5): col = tick([r.uniform(-.45, .15), s * r.uniform(.12, .3), r.uniform(.42, .72)], (-1, 0, -.45), r.uniform(.035, .06), .0026, j + 9, op=.55)
        for j in range(3): col = tick([.52, s * (.03 + .05 * j), .44 - .05 * j], (.1, s * .3, -1), .045, .0028, j + 20, op=.6)
    paws = [np.array(x) for x in zip(d['names'].tolist(), d['bh'].tolist())] if 0 else [np.array(p) for nme, p in zip(d['names'].tolist(), d['bh'].tolist()) if 'Paw' in nme]
    for i, p in enumerate(paws):
        for t in (-1, 1): col = b.ink(col, [p + (.165, t * .036, -.028), p + (.160, t * .039, .012), p + (.128, t * .040, .034)], .0042, .92, i)
        f = P - p; under = N[:, 2] < -.75                                                              # pink beans underneath
        for bx, by, R in [(.02, 0, .040), (.092, -.042, .020), (.108, 0, .021), (.092, .042, .020)]: put(edge(R - np.hypot(f[:, 0] - bx, (f[:, 1] - by) * .85), .003) * under * (P[:, 2] < .05), hx('f09aa6') if not dark else hx('a7798f'))
    b.save(col, f'assets/models/coat_{stage}_{var}_{ID[k]}.png')
if __name__ == '__main__':
    for a in sys.argv[1:]: s, v, k = a.split(':'); paint(s, v, int(k))
