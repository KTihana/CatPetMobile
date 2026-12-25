"""More for the home: curtains, wall lights, music corners and trinkets. Same units and rules as props_home."""
from props_home import *
from props_home import _band
P_ = {}
def prop(f): P_[f.__name__] = f; return f
WT, WB = WH / 2 + .30, -WH / 2 - .44                              # curtain top and bottom
# ------------------------------------------------------------------ curtains
@prop
def cur_navy():
    def fn(P, N, c, k, t):
        u, v_ = np.mod(k * 7 + .5 * np.floor(np.mod(t * 13, 2)), 1) - .5, np.mod(t * 13, 1) - .5; j = np.floor(t * 13); c = mixc(c, hx('dfe6ff'), star2(u * .10, -v_ * .16, .040, 4, .24) * (np.mod(j, 2) < 1)); return mixc(c, hx('9fb4ff'), star2(u * .10, -v_ * .16, .020, 4, .3) * (np.mod(j, 2) >= 1))
    return curtain('cur_navy', '2f3d78', 'b9c4e8', '9fb4ff', fn)
@prop
def cur_plum():
    def fn(P, N, c, k, t): c = c * (1 + .10 * np.sin(k * 60))[:, None]; return mixc(c, hx('c79a4c'), ss(.004, .002, np.abs(t - .925)) + ss(.10, .07, np.hypot(np.mod(k * 9, 1) - .5, (t - .940) * 20)))
    return curtain('cur_plum', '6a2342', '2b1c2c', 'c79a4c', fn)
@prop
def cur_plaid():
    def fn(P, N, c, k, t):
        for f, w, col, a in ((3.0, .17, '25222c', .75), (3.0, .05, 'f0c04a', .0)):
            c = mixc(c, hx(col), a * (np.abs(np.mod(k * f + .25, 1) - .5) < w)); c = mixc(c, hx(col), a * .8 * (np.abs(np.mod(t * 6.6 + .1, 1) - .5) < w))
        for d in (0, .33): c = mixc(c, hx('f3e3c4'), .9 * (np.abs(np.mod(k * 3 + .75 + d * .0 + .25 * 0, 1) - .5) < .030)); c = mixc(c, hx('f3e3c4'), .9 * (np.abs(np.mod(t * 6.6 + .6, 1) - .5) < .030))
        return c
    return curtain('cur_plaid', 'c8503f', '25222c', 'f3e3c4', fn)
def satin_bow(s, c, r, col, dark, z=1, tails=.9, tag='bow'):
    """A tied satin bow: two loops, a knot, two tails."""
    c = np.array(c, float)
    for x in (1, -1):
        m, n = 13, 9; G = np.zeros((m, n, 3))
        for i in range(m):
            a = i / (m - 1) * 2 * math.pi
            for j in range(n): q = j / (n - 1) * 2 - 1; L = .5 - .5 * math.cos(a); w = .10 + .42 * L ** .8; G[i, j] = c + r * np.array([x * (1.0 * L + .04), .22 * L + q * w * (1 if True else 0), z * (.12 + .26 * math.sin(a) * (1 - .3 * q * q))])
        s.sheet(G if x > 0 else G[:, ::-1], .008 * max(1, r / .12), col, tag + 'l%d' % x, gloss=.3, fn=lambda P, N, c_, st: mixc(c_, hx(dark), .55 * ss(.16, .02, np.minimum(st[:, 0], 1 - st[:, 0])) * (np.abs(np.sin(st[:, 1] * 14)) > .55)))
        T = np.zeros((5, 9, 3))
        for j in range(9):
            t = j / 8
            for i in range(5): q = i / 4 * 2 - 1; T[i, j] = c + r * np.array([x * (.10 + .42 * t) + q * (.07 + .15 * t), -.05 - tails * t - (.13 * (1 - abs(q)) * (t > .99) * -1), z * (.08 + .07 * math.sin(t * 5))])
        s.sheet(T if x > 0 else T[::-1], .008 * max(1, r / .12), col, tag + 't%d' % x, gloss=.3)
    t = np.linspace(0, 2 * math.pi, 15); s.sheet(tube([c + r * np.array([0, yy, z * .16]) for yy in np.linspace(-.17, .17, 7)], r * np.array([.02, .13, .16, .165, .16, .13, .02]), 12), .006, col, tag + 'k', wrap=True, gloss=.3)
@prop
def cur_lace():
    def fn(P, N, c, k, t):
        c = mixc(c, hx('f3b9c4'), .9 * heart2(np.mod(k * 8 + .5 * np.floor(np.mod(t * 14, 2)), 1) * .1 - .05, -(np.mod(t * 14, 1) - .5) * .12, .022) * (t < .84)); u = np.mod(k * 11, 1) - .5
        lace = t > .86; c = mixc(c, hx('ffffff'), 1. * lace); c = mixc(c, hx('e9a3b2'), lace * (ss(.24, .19, np.hypot(u, (t - .905) * 17)) * ss(.10, .14, np.hypot(u, (t - .905) * 17)) + ss(.07, .05, np.hypot(np.abs(u) - .5, (t - .885) * 17)) + ss(.05, .03, np.hypot(u, (t - .905) * 17)))); return mixc(c, hx('d98a9b'), ss(.0035, .002, np.abs(t - .86)))
    s = curtain('cur_lace', 'fbe6e4', 'ffffff', 'e9a3b2', fn); w = WW / 2; ty = WT + (WB - WT) * .60; s.parts = [q for q in s.parts if not q['name'].startswith('tie')]
    for x in (1, -1): tx = x * (w + .45 - .74 * .34 / 2 - .02); s.part('tie%d' % x, lambda p, tx=tx, x=x: smax(np.abs(ellipsoid(p, (tx, ty, .240), (.158, .20, .085))) - .012, np.abs(p[..., 1] - ty) - .020, .01), 'e8798a', hard=False); satin_bow(s, (tx, ty, .300), .155, 'ee8fa0', 'b84f66', tails=1.25)
    m, n = 81, 6; G = np.zeros((m, n, 3))                          # ruffled valance
    for i in range(m):
        k = i / (m - 1); 
        for j in range(n): t = j / (n - 1); G[i, j] = ((k * 2 - 1) * (w + .46), WT + .055 - (.20 + .035 * abs(math.sin(k * math.pi * 11))) * t, .285 + .030 * math.sin(k * math.pi * 22) * (.3 + t))
    s.sheet(G, .010, 'fff6f2', 'val', fn=lambda P, N, c, st: mixc(mixc(c, hx('e9a3b2'), ss(.02, .012, np.abs(st[:, 1] - .80)) + ss(.10, .06, np.hypot(np.mod(st[:, 0] * 22, 1) - .5, (st[:, 1] - .90) * 4))), hx('d5b9c6'), .5 * (np.sin(st[:, 0] * np.pi * 22) < -.55))); return s
class Strips(Prop):
    """A prop made only of tubes, unrolled into straight strips so long thin things keep sharp paint."""
    def build(s, out='build/art'):
        super().build(out); f = f'{out}/{s.id}.npz'; d = dict(np.load(f)); Q, sh, st = d['Q'], d['sheet'], d['st']; n = len(s.sheets); L = []
        for q in Q:
            k = q if q[2] != q[3] else q[:3]; a = st[k, 0].copy(); m = s.sheets[int(sh[k[0]])]['G'].shape[0]; a = a * (m - 1) / m
            if a.max() - a.min() > .5: a[a < .5] += 1
            L.append(np.stack([.004 + .992 * st[k, 1], (int(sh[k[0]]) + .06 + .88 * a) / n], 1))
        d['uv'] = np.concatenate(L); np.savez_compressed(f, **d)
@prop
def cur_bead():
    s = Strips('cur_bead', .034, 1024, .7, .04, .7); w = WW / 2; s.sheet(tube([(-w - .50, WT + .03, .21), (w + .50, WT + .03, .21)], [.026, .026], 12), .006, 'c9ced8', 'rod', wrap=True, gloss=.9)
    for x in (1, -1): t = np.linspace(0, 1, 9); s.sheet(tube([(x * (w + .49 + .11 * k), WT + .03, .21) for k in t], .056 * np.sin(np.pi * np.clip(t * .92 + .05, 0, 1)) ** .6, 14)[::x], .004, 'b9a4ff', 'fin', wrap=True, gloss=.9); s.sheet(tube([(x * (w + .40), WT + .02, .21), (x * (w + .40), WT - .01, .02)], [.017, .017], 9), .004, 'c9ced8', 'brk', wrap=True, gloss=.9)
    cols = ['c9b6ff', 'a8e2f5', 'ffc0e4', 'e6ebf5', 'b7f0dc']; r_ = np.random.default_rng(9)
    for x in (1, -1):
        for i in range(9):
            k = i / 8; X = x * (w + .44 - k * .62); L = (WT - WB) * (.98 - .30 * k ** 1.6); pts, rr = [], []; y = WT + .01; big = 0
            while y > WT - L:
                b = .037 if big % 5 == 4 else .024
                for q in np.linspace(0, 1, 5)[:4]: pts.append((X + .010 * math.sin(y * 4 + i), y - q * b * 2, .21 + .012 * math.sin(i * 1.7))); rr.append(.004 + b * math.sin(math.pi * min(.97, q + .04)) ** .7)
                y -= b * 2 + .004; big += 1
            M = len(rr); idx = np.arange(M)
            def fn(P, N, c, st, i=i, M=M):
                n = np.floor(st[:, 1] * (M - 1) / 4 + 1e-6).astype(int); o = np.array([hx(q) for q in cols])[(n // 5 + i) % 5]; o = np.where((n % 5 == 4)[:, None], hx('eef1f8'), o); f = st[:, 1] * (M - 1) / 4 - n; return mixc(o, hx('ffffff'), .9 * ss(.20, .12, np.hypot((st[:, 0] - .28) * 3, f - .35)))
            s.sheet(tube(pts, rr, 6), .003, 'e6ebf5', 'str', wrap=True, gloss=.5, fn=fn, ink=.45)
    return s
# ------------------------------------------------------------------ lights: hung from y = 0 on the wall
@prop
def light_violet(): return lights('light_violet', '2a2333', drop(['b07cff', '8a63f0', 'e08cff']), '1f1a28')
@prop
def light_cage():
    s = Prop('light_cage', .020, 1024, .8, .04, .7); ir = '35323c'; s.sheet(tube([(-2.2, .0, .10), (-2.19, .0, .10), (2.19, .0, .10), (2.2, .0, .10)], [.004, .026, .026, .004], 10), .008, ir, 'pipe', wrap=True, gloss=.4)
    for x in (-2.0, -.75, .75, 2.0): s.sheet(tube([(x, 0, .001), (x, 0, .012), (x, 0, .013), (x, 0, .10)], [.05, .05, .020, .020], 12), .008, ir, 'fl', wrap=True, gloss=.4)
    for x, L in ((-1.35, .20), (0.05, .30), (1.4, .16)):
        s.sheet(tube(curve([(x, 0, .10), (x + .01, -L * .5, .11), (x, -L, .11)], 8), .008, 6), .004, '1f1c26', 'cord', wrap=True); y = -L; z = .11; prof = lambda pts: (np.array([(x, y - a, z) for a, _ in pts]), [b for _, b in pts])
        P, R = prof([(0, .012), (.005, .030), (.05, .036), (.055, .050), (.075, .052), (.080, .004)]); s.sheet(tube(P, R, 12), .008, 'd9a43a', 'sock', wrap=True, gloss=.7)
        t = np.linspace(0, 1, 9); s.sheet(tube([(x, y - .082 - .15 * k, z) for k in t], .064 * np.sin(np.pi * np.clip(t * .80 + .17, 0, 1)) ** .8 + .002, 14), .006, 'ffc04d', 'bulb', wrap=True, glow=1, fn=lambda P, N, c, st: mixc(mixc(c, hx('fff3c0'), ss(.8, .2, np.abs(st[:, 1] - .5) * 2)), hx('e2683c'), ss(.05, .03, np.abs(np.abs(np.mod(st[:, 0] * 2, 1) - .5) - .16)) * (st[:, 1] < .75) * (st[:, 1] > .15)))
        for a in range(6): b = a * math.pi / 3; q = np.array([math.cos(b), 0, math.sin(b)]); s.sheet(tube(curve([np.array([x, y - .07, z]) + q * .050, np.array([x, y - .14, z]) + q * .105, np.array([x, y - .24, z]) + q * .098, np.array([x, y - .305, z]) + q * .02], 10), .0062, 6), .003, ir, 'cg', wrap=True, ink=.5)
        for yy, rr in ((.14, .106), (.225, .103)): c = circ(rr, 25)[:-1]; c = np.concatenate([c, c[:1]]); s.sheet(tube([(x + a, y - yy, z + b) for a, b in c], .0062, 6), .003, ir, 'rg', wrap=True, ink=.5)
    return s
def neon(s, pts, col, r=.017, closed=False):
    P = np.array(pts, float); s.sheet(tube(P, r, 8), .005, col, 'neon', wrap=True, glow=1, ink=.55, fn=lambda Q, N, c, st: mixc(c, hx('ffffff'), .85 * ss(.0, .75, N[:, 2])))
@prop
def light_neon():
    s = Prop('light_neon', .020, 1024, .8, .04, .7); z = .07
    X = np.linspace(-2.3, .20, 60); neon(s, [(x, -.18 + .055 * math.sin(x * 6), z) for x in X], 'ff5fb8'); X = np.linspace(1.42, 2.3, 24); neon(s, [(x, -.18 + .055 * math.sin(x * 6), z) for x in X], 'ff5fb8')
    def st(cx, cy, R, col, k=.40, n=5, rr=.017):
        o = star(n, R, R * k); o = o + o[:1]; P = []
        for a, b in zip(o[:-1], o[1:]): P += [(cx + a[0] + (b[0] - a[0]) * q / 6, cy + a[1] + (b[1] - a[1]) * q / 6, z) for q in range(6)]
        P.append((cx + o[-1][0], cy + o[-1][1], z)); neon(s, P, col, rr)
    st(.82, -.22, .40, '5fe3ff', .45); st(.82, -.22, .22, 'ffd86b', .45); st(-1.75, -.02, .10, 'ffd86b', .3, 4, .012); st(-.55, -.40, .09, '5fe3ff', .3, 4, .012); st(1.95, .02, .10, '5fe3ff', .3, 4, .012)
    for x, y in ((-2.1, -.15), (-1.0, -.17), (.0, -.18), (.82, .17), (1.2, -.33), (.44, -.33), (1.8, -.2), (2.25, -.13)): s.sheet(tube([(x, y, .001), (x, y, z - .012)], [.018, .010], 8), .004, '4a4658', 'pin', wrap=True, ink=.5)
    s.sheet(tube(curve([(.60, -.42, .06), (.50, -.60, .03), (.62, -.80, .02), (.55, -.98, .02)], 14), .008, 6), .004, '35323c', 'wire', wrap=True, ink=.5); s.part('box', lambda p: box(p, (.55, -1.02, .025), (.045, .06, .025), .010), '4a4658', hard=False); return s
@prop
def light_ribbon():
    s = Prop('light_ribbon', .020, 1024, .8, .05, .7); nails = [-2.35, -1.18, 0, 1.18, 2.35]; w1 = lambda P, N, c, st: mixc(c, hx('fff3ee'), 1. * (np.abs(np.abs(st[:, 1] - .5) - .36) < .05))
    for a, b in zip(nails[:-1], nails[1:]):
        for kk, (dr, wd, col, zz) in enumerate(((.42, .060, 'f7c3cc', .055), (.26, .045, 'ee8fa0', .085))):
            G = np.zeros((25, 5, 3))
            for i in range(25):
                k = i / 24; tw = .9 * math.sin(k * math.pi * 3 + kk)
                for j in range(5): q = j / 4 * 2 - 1; G[i, j] = (a + (b - a) * k, -.02 - dr * (1 - (2 * k - 1) ** 2) - q * wd * math.cos(tw), zz + q * wd * math.sin(tw) * .6)
            s.sheet(G, .007, col, 'rib', fn=w1, gloss=.2)
        for i in range(1, 6): k = i / 6; p = np.array([a + (b - a) * k, -.02 - .42 * (1 - (2 * k - 1) ** 2) - .055, .085]); r = .058 * np.sin(np.pi * np.clip(np.linspace(.03, .97, 8), 0, 1)) ** .7; s.sheet(tube([p + [0, -.105 * t, 0] for t in np.linspace(0, 1, 8)], r * .72, 10), .005, ['fff0c4', 'ffd6dc'][i % 2], 'b', wrap=True, glow=1, fn=lambda P, N, c, st: mixc(c, hx('ffffff'), .8 * ss(.7, .2, np.abs(st[:, 1] - .45) * 2)), ink=.6)
    for i, x in enumerate(nails): satin_bow(s, (x if abs(x) < 2 else x * .97, .0, .09), .17, 'ee8fa0' if i % 2 else 'f6b3bf', 'b84f66', tails=1.5, tag='n%d' % i)
    return s
# ------------------------------------------------------------------ crates, cans, records
def crate(s, c, w, h, d, col, tag, face=1, R=np.eye(3)):
    """A milk crate open to the front (face=1) or to the top."""
    c = np.array(c, F); o = lambda p: (p - c) @ R.astype(F)
    def f(p):
        q = o(p); a = box(q, (0, 0, 0), (w, h, d), .012); t = .018; b = box(q, (0, 0, t * 2) if face else (0, t * 2, 0), (w - t, h - t, d) if face else (w - t, h, d - t), .008); g = np.maximum(a, -b)
        cell_ = .072; hole = lambda u, v_, W, H: np.maximum(np.maximum(np.abs(np.mod(u / cell_ + .5, 1) - .5) * cell_ - .022, np.abs(np.mod(v_ / cell_ + .5, 1) - .5) * cell_ - .022), np.maximum(np.abs(u) - W + .05, np.abs(v_) - H + .05))
        g = np.maximum(g, -np.maximum(hole(q[..., 2], q[..., 1], d, h), .03 - np.abs(q[..., 0]))); 
        if not face: g = np.maximum(g, -np.maximum(hole(q[..., 0], q[..., 1], w, h), .03 - np.abs(q[..., 2])))
        else: g = np.maximum(g, -np.maximum(hole(q[..., 0], q[..., 2], w, d), .03 - np.abs(q[..., 1])))
        return g
    s.part(tag, f, col, fine=.017, hard=False, gloss=.25)
def spray(s, c, col, h=.17, r=.032, tag='can'):
    x, y, z = c; P = [(x, y + a, z) for a in (0, .004, h * .74, h * .80, h * .82, h * .83, h * .98, h)]; s.sheet(tube(P[::-1], [r * k for k in (.96, 1, 1, .70, .62, .80, .80, .05)][::-1], 18), .005, col, tag, wrap=True, gloss=.4, fn=lambda Q, N, c_, st: mixc(mixc(mixc(c_, hx('cfd3dc'), 1. * (np.abs(Q[:, 1] - y - h * .79) < h * .045)), hx('fbf5e6'), 1. * (np.abs(Q[:, 1] - y - h * .40) < h * .13)), INK, .9 * (np.abs(Q[:, 1] - y - h * .40 - .012 * np.sin(np.arctan2(Q[:, 0] - x, Q[:, 2] - z) * 6)) < .006)))
def lps(s, x0, x1, y, z, h, d, seed, axis=0, tag='lp', lean=-.10):
    r = np.random.default_rng(seed); x = x0; i = 0
    while x < x1:
        w = r.uniform(.006, .010); c = SP[r.integers(8)]; s.loft(rrect(d, h, .003, 1), bev(w, .002), c, (x, y + h, z) , ry(math.pi / 2) @ rx(0) if axis == 0 else rx(lean), f'{tag}{i}', fn=lambda P, N, q, i=i: mixc(mixc(q, hx('f6e3bd'), 1. * (np.hypot(P[:, 0], P[:, 1]) < h * .42) * (np.abs(N[:, 2]) > .7)), INK, 1. * (np.hypot(P[:, 0], P[:, 1]) < h * .10) * (np.abs(N[:, 2]) > .7) + .7 * (np.abs(np.abs(P[:, 1]) - h * .72) < .004)), ink=.7) if axis == 0 else s.loft(rrect(d, h, .003, 1), bev(w, .002), c, (0, y + h, x), rx(lean), f'{tag}{i}', fn=lambda P, N, q, i=i: mixc(mixc(q, hx('f6e3bd'), 1. * (np.hypot(P[:, 0], P[:, 1]) < h * .5)), hx(SP[(i * 3 + 1) % 8]), 1. * (np.hypot(P[:, 0], P[:, 1]) < h * .28)), ink=.7); x += w * 2 + .002; i += 1
@prop
def shelf_crates():
    s = Prop('shelf_crates', .024, 1024, .8, .035); crate(s, (-.21, .0, .125), .20, .155, .115, 'e2683c', 'ca'); crate(s, (.205, .085, .125), .20, .155, .115, '3f8f9a', 'cb')
    lps(s, -.375, -.20, -.135, .12, .115, .090, 3); spray(s, (-.14, -.137, .13), 'f2b93c'); spray(s, (-.065, -.137, .12), 'c8503f')
    lps(s, .045, .14, -.05, .12, .115, .090, 8, tag='lq'); s.sheet(tube([(.27, -.05 + a, .13) for a in (0, .002, .06, .075, .078)], [.005, .055, .070, .066, .005], 14), .006, 'fbf5e6', 'cup', wrap=True, gloss=.4)
    spray(s, (-.28, .155, .12), '5c7f5a'); spray(s, (-.20, .155, .15), 'fbf5e6'); shoe(s, (.21, .242, .13), .42, .5, 'c8503f', 'sh'); return s
def shoe(s, c, L, yaw, col, tag, side=1):
    """A chunky low sneaker, toe towards +x before turning; L is its length."""
    R = ry(yaw).astype(F); c = np.array(c, F); k = L / 1.0; o = lambda p: ((p - c) @ R) / k
    def sole(p): q = o(p); return smax((np.maximum(np.abs(q[..., 0] * 1) / .5, 0) ** 3 + (np.abs(q[..., 2] - .012 * np.sin(q[..., 0] * 5)) / (.155 + .025 * np.sin(q[..., 0] * 4 + .4))) ** 3) ** (1 / 3) * .16 - .16, np.abs(q[..., 1] - .055) - .055, .025) * k
    def upper(p):
        q = o(p); d = ellipsoid(q, (.22, .13, 0), (.27, .11, .145)); d = smin(d, ellipsoid(q, (-.20, .20, 0), (.27, .17, .135)), .10); d = smax(d, -ellipsoid(q, (-.24, .40, 0), (.17, .13, .085)), .02); return smax(d, .09 - q[..., 1], .01) * k
    f = .034 * L / .42 * .42
    s.part(tag + 's', sole, 'fbf5e6', hard=False, fine=max(.010, f), fn=lambda P, N, q: mixc(q, hx(col), 1. * (np.abs((P[:, 1] - c[1]) / k - .045) < .012)))
    def up(P, N, q):
        Q = ((P - c) @ R) / k; x, y, z = Q.T; a = np.abs(z); q = mixc(q, hx('fbf5e6'), 1. * (x > .30)); q = mixc(q, hx('fbf5e6'), 1. * (np.abs(x + .05 - .8 * (y - .2)) < .035) * (a > .07) + 1. * (np.abs(x + .16 - .8 * (y - .2)) < .035) * (a > .07)); q = mixc(q, hx('fbf5e6'), 1. * (np.abs(np.mod(x / .075, 1) - .5) < .24) * (a < .075) * (x > -.03) * (x < .24)); return mixc(q, INK, .85 * ss(.012, .006, np.abs(x - .30)) + .8 * ss(.010, .005, np.abs(a - .078)) * (x > -.05) * (x < .26))
    s.part(tag + 'u', upper, col, hard=False, fine=max(.010, f), fn=up)
@prop
def sneakers():
    s = Prop('sneakers', .02, 1024, .9, .02); shoe(s, (0, 0, .055), .30, .35, 'c8503f', 'a'); shoe(s, (-.01, 0, -.075), .30, .10, 'c8503f', 'b')
    for q in s.parts: q['fine'] = .011
    return s
def speaker(s, c, r, tag, cone='2f2b38', ring='cfd3dc', R=None):
    s.loft(circ(r, 28), bev(.012, .006), ring, c, R, tag, gloss=.7, fn=lambda P, N, q: mixc(mixc(mixc(q, hx(cone), ss(r * .84, r * .80, np.hypot(P[:, 0], P[:, 1]))), hx('5b5668'), .9 * ss(.004, .002, np.abs(np.hypot(P[:, 0], P[:, 1]) - r * .58))), hx('8d879c'), ss(r * .28, r * .25, np.hypot(P[:, 0], P[:, 1]))))
def radio(s, c, w, h, d, col, trim, tag='rb'):
    """The big two-speaker boombox."""
    x, y, z = c; body = lambda P, N, q: mixc(mixc(mixc(q, hx(trim), 1. * (P[:, 1] > y + h * 1.52) * (N[:, 2] > .5)), hx('cfe9f2'), 1. * (np.abs(P[:, 0] - x) < w * .55) * (np.abs(P[:, 1] - y - h * 1.75) < h * .10) * (N[:, 2] > .5)), INK, .9 * ss(.004, .002, np.abs(P[:, 1] - y - h * 1.52)) * (N[:, 2] > .5) + .9 * (np.abs(P[:, 0] - x) < w * .55) * (np.abs(P[:, 1] - y - h * 1.75) < h * .10) * (np.mod(P[:, 0] / .022, 1) < .16) * (N[:, 2] > .5))
    s.part(tag, lambda p: box(p, (x, y + h, z), (w, h, d), .020), col, fn=body, gloss=.3, hard=False, fine=.014); fz = z + d + .004
    for k in (1, -1): speaker(s, (x + k * w * .62, y + h * .74, fz), h * .60, tag + 'sp%d' % k)
    s.loft(rrect(w * .20, h * .42, .01), bev(.010, .004), '3b3646', (x, y + h * .78, fz), None, tag + 'tape', gloss=.4, fn=lambda P, N, q: mixc(mixc(q, hx('f1e4c8'), 1. * (np.abs(P[:, 1]) < h * .20) * (np.abs(P[:, 0]) < w * .15)), INK, 1. * (np.hypot(np.abs(P[:, 0]) - w * .075, P[:, 1]) < h * .085)))
    for i in range(5): s.loft(rrect(.011, .009, .003, 2), bev(.008, .003), ['e2683c', 'fbf5e6', 'fbf5e6', 'f2b93c', 'fbf5e6'][i], (x + (i - 2) * .030, y + h * .20, fz), None, tag + 'k%d' % i, ink=.5)
    s.sheet(tube(curve([(x - w * .72, y + h * 1.95, z), (x - w * .70, y + h * 2.45, z), (x, y + h * 2.52, z), (x + w * .70, y + h * 2.45, z), (x + w * .72, y + h * 1.95, z)], 22), .013, 8), .006, trim, tag + 'h', wrap=True, gloss=.6); s.sheet(tube([(x + w * .55, y + h * 2, z - d * .6), (x + w * .95, y + h * 3.15, z - d * .6), (x + w * .96, y + h * 3.18, z - d * .6)], [.006, .004, .010], 6), .003, 'cfd3dc', tag + 'a', wrap=True, gloss=.8, ink=.5)
@prop
def boombox_stand():
    s = Prop('boombox_stand', .024, 1024, .85, .04); crate(s, (0, .165, 0), .30, .165, .20, 'e2683c', 'c1'); crate(s, (.02, .49, 0), .28, .155, .19, '3f8f9a', 'c2', R=ry(.06))
    lps(s, -.24, .02, .025, .02, .125, .125, 5); spray(s, (.10, .022, .08), 'f2b93c', .20, .038); spray(s, (.19, .022, .06), '5c7f5a', .20, .038); lps(s, -.20, .04, .36, .02, .12, .12, 12, tag='lr'); s.part('ball', lambda p: ellipsoid(p, (.16, .435, .06), (.078, .078, .078)), 'e2a63c', hard=False, fine=.014, fn=lambda P, N, c: mixc(c, INK, .9 * ss(.006, .003, np.minimum(np.abs(P[:, 0] - .16), np.minimum(np.abs(P[:, 1] - .435), np.abs(np.hypot(P[:, 0] - .235, P[:, 1] - .435) - .06))))))
    radio(s, (0, .648, .01), .30, .105, .075, '3a3642', 'e2683c'); s.loft(np.array([(.115 * math.cos(a), .29 + .115 * math.sin(a)) for a in np.linspace(0, math.pi, 13)] + [(-.115, y) for y in np.linspace(.29, -.29, 9)[1:-1]] + [(-.115 * math.cos(a), -.29 - .115 * math.sin(a)) for a in np.linspace(0, math.pi, 13)] + [(.115, y) for y in np.linspace(-.29, .29, 9)[1:-1]]), bev(.013, .006), 'f2b93c', (.43, .405, .02), rz(-.13) @ ry(-1.0) @ rx(-.0), 'deck', fn=lambda P, N, c: mixc(mixc(mixc(c, hx('c8503f'), 1. * (P[:, 1] < -.05 + .5 * P[:, 0])), hx('fbf5e6'), star2(P[:, 0], P[:, 1] - .13, .085)), hx('c98d52'), 1. * (np.abs(N[:, 2]) < .5))); return s
# ------------------------------------------------------------------ screens and records
@prop
def tv_crt():
    s = Prop('tv_crt', .026, 1024, .95, .045); s.part('stand', lambda p: box(p, (0, .165, 0), (.44, .022, .23), .02), 'e6e2f2', gloss=.5, hard=False)
    for x in (1, -1):
        for z in (1, -1): s.sheet(tube([(x * .37, .15, z * .16), (x * .40, .012, z * .18), (x * .40, .0, z * .18)], [.018, .018, .012], 9), .006, 'c9ced8', 'leg', wrap=True, gloss=.9)
    irid = lambda P, N, c: mixc(mixc(c, hx('9fd0ff'), ss(.2, .9, .5 + .5 * np.sin(P[:, 1] * 11 + P[:, 0] * 3))), hx('6f5bb8'), .45 * (np.abs(np.mod(P[:, 1] / .040, 1) - .5) < .10) * (P[:, 2] < .02) + .55 * ss(.05, .03, np.hypot(np.mod(P[:, 2] + .5, .16) - .08, P[:, 1] - .30)) * (np.abs(N[:, 0]) > .7))
    s.part('body', lambda p: smin(box(p, (0, .400, .06), (.335, .210, .135), .055), ellipsoid(p, (0, .385, -.09), (.25, .165, .17)), .08), 'c3aef5', gloss=.6, fn=irid, hard=False); s.part('flat', lambda p: box(p, (0, .600, .04), (.25, .018, .11), .012), 'e6e2f2', gloss=.6, hard=False)
    G = np.zeros((21, 15, 3))                                       # bulging glass
    for i in range(21):
        for j in range(15): u, v_ = i / 20 * 2 - 1, j / 14 * 2 - 1; sq = (1 - .10 * v_ * v_, 1 - .10 * u * u); G[i, j] = (-.045 + u * .225 * sq[0], .415 - v_ * .150 * sq[1], .197 + .030 * (1 - u * u) * (1 - v_ * v_) ** .7)
    def scr(P, N, c, st):
        x, y = P[:, 0] + .045, P[:, 1] - .415; c = mixc(hx('2b2d72') + 0 * P, hx('8a4fc8'), ss(-.15, .15, y)); c = mixc(c, hx('ff8fd0'), 1. * (y < -.05 + .018 * np.sin(x * 30))); c = mixc(c, hx('ffb9e2'), 1. * (y < -.085 + .012 * np.sin(x * 22 + 1))); c = mixc(c, hx('ffe07a'), ss(.052, .049, np.hypot(x - .10, y - .06))); c = mixc(c, hx('ffffff'), star2(x + .13, y - .07, .040, 4, .25) + star2(x + .02, y - .10, .022, 4, .25)); kx, ky = x + .055, y + .045
        cat = np.minimum(np.hypot(kx, (ky - .055) * 1.05) - .042, np.hypot(kx * 1.1, ky * .8) - .045)
        for sx in (1, -1): cat = np.minimum(cat, np.maximum(np.abs(kx - sx * .026) * 2.2 - (.118 - ky), .06 - ky))
        c = mixc(c, INK, ss(.002, 0, cat)); c = c * (1 - .10 * (np.mod(P[:, 1] / .009, 1) < .4))[:, None]; e = np.minimum(np.minimum(st[:, 0], 1 - st[:, 0]) * 1.5, np.minimum(st[:, 1], 1 - st[:, 1])); c = mixc(c, hx('ffffff'), .55 * (np.abs(x + .55 * y + .11) < .012) * (y > 0)); return mixc(c, INK, ss(.055, .040, e))
    s.sheet(G, .012, '2b2d72', 'scr', glow=1, fn=scr)
    for i, y in enumerate((.52, .455)): s.loft(circ(.026, 18), bev(.014, .006), 'e6e2f2', (.265, y, .200), None, 'kn%d' % i, gloss=.8, fn=lambda P, N, c: mixc(c, INK, (np.abs(P[:, 0]) < .004) * (P[:, 1] > 0) * 1.))
    speaker(s, (.265, .335, .197), .042, 'sp', '5a4a92', 'e6e2f2')
    s.part('con', lambda p: smin(box(p, (-.16, .212, .165), (.10, .024, .055), .014), box(p, (-.16, .238, .15), (.05, .010, .032), .006), .01), 'e6e2f2', fine=.012, hard=False, fn=lambda P, N, c: mixc(c, hx('ff7ab8'), 1. * (np.hypot(P[:, 0] + .235, P[:, 2] - .19) < .010))); s.parts[-1]['f'] = (lambda f: lambda p: f(p + np.array([0, 0, -.0], F)))(s.parts[-1]['f']); return s
@prop
def turntable():
    s = Prop('turntable', .028, 1024, .95, .045); w = '4a2e2a'
    s.part('cab', lambda p: np.maximum(box(p, (-.10, .335, 0), (.46, .165, .225), .014), -np.minimum(box(p, (-.32, .335, .10), (.205, .135, .225), .008), box(p, (.115, .335, .10), (.205, .135, .225), .008))), w, fn=wood(0, '1f1218'), flow=(1, 0, 0)); 
    for x in (-.48, .28):
        for z in (1, -1): s.sheet(tube([(x, .175, z * .17), (x + (.03 if x > 0 else -.03), .012, z * .19), (x + (.03 if x > 0 else -.03), 0, z * .19)], [.024, .014, .012], 9), .006, 'c79a4c', 'leg', wrap=True, gloss=.6)
    lps(s, -.50, -.15, .205, .03, .115, .115, 21); lps(s, -.065, .10, .205, .03, .115, .115, 22, tag='lz'); s.part('skull', lambda p: smax(smin(ellipsoid(p, (.215, .285, .08), (.062, .062, .062)), box(p, (.215, .235, .095), (.034, .030, .034), .012), .03), -np.minimum(ellipsoid(p, (.19, .285, .140), (.017, .019, .02)), ellipsoid(p, (.24, .285, .140), (.017, .019, .02))), .006), 'e9dfca', fine=.010, hard=False, fn=lambda P, N, c: mixc(c, INK, 1. * (np.minimum(np.hypot(P[:, 0] - .19, P[:, 1] - .285), np.hypot(P[:, 0] - .24, P[:, 1] - .285)) < .017) * (P[:, 2] > .10)))
    s.part('plinth', lambda p: box(p, (-.16, .545, 0), (.27, .040, .19), .012), '241c26', gloss=.4, fine=.018, hard=False, fn=lambda P, N, c: mixc(c, hx('c79a4c'), ss(.004, .002, np.abs(P[:, 1] - .530)) * (N[:, 1] < .5)))
    s.loft(circ(.165, 44), bev(.012, .005), 'cfd3dc', (-.21, .597, 0), FLAT, 'plat', gloss=.8); g = lambda P, N, c: mixc(mixc(mixc(c, hx('4a4456'), .7 * (np.mod(np.hypot(P[:, 0], P[:, 1]) / .010, 1) < .25)), hx('8c88a0'), .5 * (np.abs(np.mod(np.arctan2(P[:, 0], P[:, 1]) + .7, np.pi) - .3) < .16)), hx('8d2a42'), ss(.050, .047, np.hypot(P[:, 0], P[:, 1])))
    s.loft(circ(.155, 44), bev(.007, .003), '1d1a26', (-.21, .616, 0), FLAT, 'lp', gloss=.3, fn=g); s.sheet(tube([(-.21, .62, 0), (-.21, .642, 0), (-.21, .644, 0)], [.006, .005, .001], 8), .002, 'cfd3dc', 'pin', wrap=True, gloss=.9)
    s.sheet(tube([(.055, .585, -.12), (.055, .635, -.12), (.055, .640, -.12)], [.030, .024, .004], 12), .006, 'cfd3dc', 'piv', wrap=True, gloss=.9); s.sheet(tube(curve([(.055, .645, -.15), (.055, .648, -.10), (.045, .645, .03), (-.045, .632, .085)], 14), .007, 7), .004, 'cfd3dc', 'arm', wrap=True, gloss=.9); s.part('head', lambda p: box(p, (-.065, .630, .096), (.026, .009, .012), .004, ry(-.6)), '8d2a42', fine=.008, hard=False)
    for i in range(2): s.loft(circ(.014, 14), bev(.006, .003), 'c79a4c', (.05, .592, .06 + i * .06), FLAT, 'kb%d' % i, gloss=.8, ink=.6)
    # the little guitar amp on the floor
    s.part('amp', lambda p: box(p, (.60, .225, .02), (.175, .200, .115), .024), '2b2430', gloss=.1, hard=False, fn=lambda P, N, c: mixc(c, hx('c79a4c'), (np.abs(P[:, 1] - .375) < .032) * (N[:, 2] > .6) * (np.abs(P[:, 0] - .60) < .150) * 1.)); s.loft(rrect(.145, .115, .012), bev(.006, .003), '4a3a40', (.60, .205, .137), None, 'grill', fn=lambda P, N, c: mixc(mixc(c, hx('2b2126'), .8 * ((np.mod((P[:, 0] + P[:, 1]) / .016, 1) < .35) | (np.mod((P[:, 0] - P[:, 1]) / .016, 1) < .35))), hx('8d2a42'), 1. * (np.abs(np.hypot(P[:, 0], P[:, 1]) - .085) < .0035)))
    for i in range(4): s.loft(circ(.013, 14), bev(.008, .004), 'e9dfca', (.505 + i * .042, .375, .138), None, 'ak%d' % i, ink=.6, fn=lambda P, N, c: mixc(c, INK, (np.abs(P[:, 0]) < .003) * (P[:, 1] > 0) * 1.))
    s.loft(circ(.008, 10), bev(.006, .003), 'ff5a4a', (.70, .375, .138), None, 'led', glow=1, ink=.4)
    s.sheet(tube(curve([(.52, .42, .02), (.53, .462, .02), (.67, .462, .02), (.68, .42, .02)], 12), .011, 8), .005, 'c79a4c', 'ah', wrap=True, gloss=.5)
    for x in (.46, .74): s.sheet(tube([(x, .030, .02), (x, .0, .02)], [.022, .020], 9), .005, '1d1a26', 'af', wrap=True)
    return s
# ------------------------------------------------------------------ trinkets
@prop
def boombox():
    """A bubbly CD player."""
    s = Prop('boombox', .018, 1024, .85, .025); s.part('body', lambda p: smin(ellipsoid(p, (0, .100, 0), (.105, .100, .090)), np.minimum(ellipsoid(p, (.125, .080, .008), (.080, .080, .075)), ellipsoid(p, (-.125, .080, .008), (.080, .080, .075))), .035), '8fc6f7', gloss=.6, hard=False, fine=.012, fn=lambda P, N, c: mixc(mixc(c, hx('c9b6ff'), ss(.02, .16, P[:, 1])), hx('ffffff'), 1. * (np.abs(P[:, 1] - .028) < .006)))
    for x in (1, -1): speaker(s, (x * .130, .080, .078), .056, 'sp%d' % x, '4a4a8c', 'eef1f8', ry(x * .25))
    s.loft(circ(.062, 30), bev(.008, .004), 'dfe6f5', (0, .168, .030), rx(-1.0), 'lid', gloss=.9, fn=lambda P, N, c: mixc(mixc(mixc(c, hx('ffc0e4'), ss(.2, .9, np.sin(np.arctan2(P[:, 0], P[:, 1]) * 2))), hx('a8e2f5'), ss(.2, .9, np.sin(np.arctan2(P[:, 0], P[:, 1]) * 2 + 2.5))), INK, ss(.012, .010, np.hypot(P[:, 0], P[:, 1])) + ss(.002, .001, np.abs(np.hypot(P[:, 0], P[:, 1]) - .022))))
    s.loft(rrect(.040, .015, .006), bev(.006, .003), '2b2d72', (0, .092, .088), rx(-.08), 'lcd', glow=1, fn=lambda P, N, c: mixc(c, hx('7ff0d0'), 1. * (np.abs(P[:, 1]) < .012 * np.abs(np.sin(np.floor(P[:, 0] / .0065) * 2.1)) + .001) * (np.mod(P[:, 0] / .0065, 1) < .65) * (np.abs(P[:, 0]) < .033)))
    for i in range(4): s.loft(circ(.0075, 10), bev(.005, .002), ['ff7ab8', 'eef1f8', 'eef1f8', 'ffd15c'][i], ((i - 1.5) * .022, .056, .082), None, 'b%d' % i, ink=.5)
    s.sheet(tube(curve([(-.12, .140, -.01), (-.10, .235, -.02), (0, .262, -.02), (.10, .235, -.02), (.12, .140, -.01)], 18), .011, 8), .005, 'eef1f8', 'han', wrap=True, gloss=.8); return s
@prop
def lavalamp():
    """Only the metal; the glass and its slow blobs are drawn live (shaders/lava.gdshader)."""
    s = Prop('lavalamp', .02, 512, .85, .03); s.sheet(turn(0, 0, list(zip((0, .001, .012, .10, .112, .114), [.004, .082, .086, .046, .050, .004])), 24), .004, 'c9ced8', 'base', wrap=True, gloss=.9, fn=lambda P, N, c, st: mixc(mixc(c, hx('c9b6ff'), .8 * ss(.02, .10, P[:, 1])), hx('ffd15c'), star2(np.arctan2(P[:, 0], P[:, 2]) * .07, P[:, 1] - .055, .022)))
    s.sheet(turn(0, 0, list(zip((.372, .374, .384, .425, .432, .434), [.004, .040, .043, .022, .016, .002])), 24), .004, 'c9ced8', 'cap', wrap=True, gloss=.9); s.sheet(tube(curve([(0, .012, -.08), (.02, .008, -.13), (.09, .007, -.14), (.13, .007, -.10)], 12), .006, 6), .003, '4a4658', 'cord', wrap=True, ink=.5); return s
@prop
def snowglobe():
    """Base, snowy hill, cottage and trees; the glass and the falling snow are drawn live."""
    s = Prop('snowglobe', .02, 1024, .85, .02); s.sheet(turn(0, 0, list(zip((0, .001, .012, .030, .050, .068, .070), [.004, .118, .124, .110, .108, .100, .004])), 32), .004, '8a4a35', 'base', wrap=True, gloss=.4, fn=lambda P, N, c, st: mixc(mixc(c, hx('e2b34e'), 1. * (np.abs(P[:, 1] - .064) < .006) + 1. * (np.abs(P[:, 1] - .014) < .004)), hx('e2b34e'), star2(np.mod(np.arctan2(P[:, 0], P[:, 2]) / (2 * np.pi) * 9, 1) * .08 - .04, P[:, 1] - .040, .012)))
    s.part('hill', lambda p: smax(smin(ellipsoid(p, (.02, .058, 0), (.092, .034, .092)), ellipsoid(p, (-.04, .070, -.02), (.050, .026, .050)), .02), .064 - p[..., 1], .004), 'f3f6ff', fine=.008, hard=False, fn=lambda P, N, c: mixc(c, hx('b9cdf0'), .7 * ss(.080, .066, P[:, 1])))
    s.part('house', lambda p: box(p, (-.022, .112, -.012), (.030, .026, .024), .003), 'c8503f', fine=.0065, fn=lambda P, N, c: mixc(mixc(c, hx('ffe08a'), 1. * (np.maximum(np.abs(P[:, 0] + .034), np.abs(P[:, 1] - .116)) < .0075) * (N[:, 2] > .6)), hx('5d3420'), 1. * (np.abs(P[:, 0] + .010) < .0075) * (P[:, 1] < .115) * (N[:, 2] > .6)))
    s.part('roof', lambda p: smax(np.abs(p[..., 0] + .022) * .72 + (p[..., 1] - .172) * .69, np.maximum(.133 - p[..., 1], np.abs(p[..., 2] + .012) - .030), .004), 'f7f9ff', fine=.0065, hard=False); s.part('chim', lambda p: box(p, (-.002, .163, -.020), (.0065, .014, .0065), .001), '8a4a35', fine=.0065)
    for x, z, h in ((.045, .010, .085), (.030, -.045, .100), (.066, -.018, .062)):
        s.sheet(tube([(x, .078, z), (x, .092, z)], [.005, .005], 7), .002, '5d3420', 'tr', wrap=True, ink=.5)
        for i in range(3): y = .088 + h * .26 * i; r = h * .34 * (1 - .24 * i); s.sheet(tube([(x, y, z), (x, y + .002, z), (x, y + h * .42, z), (x, y + h * .425, z)], [r * .4, r, .004, .001], 12), .002, '3f7a5a', 'cone', wrap=True, ink=.5, fn=lambda P, N, c, st, y=y, h=h: mixc(c, hx('f3f6ff'), 1. * (P[:, 1] > y + h * .16 + .006 * np.sin(np.arctan2(P[:, 0], P[:, 2]) * 5))))
    return s
@prop
def candelabra():
    s = Prop('candelabra', .02, 1024, .85, .025); ir = '35303c'; z = 0; s.sheet(turn(0, 0, list(zip((0, .001, .010, .022, .035, .10, .12, .14, .20, .22), [.004, .085, .088, .060, .018, .013, .026, .013, .012, .020])), 20), .004, ir, 'stem', wrap=True, gloss=.4)
    for x in (1, -1): s.sheet(tube(curve([(0, .15, 0), (x * .05, .125, 0), (x * .105, .145, 0), (x * .115, .205, 0)], 14), .0095, 8), .004, ir, 'arm', wrap=True, gloss=.4); s.sheet(tube(curve([(x * .02, .10, 0), (x * .06, .075, 0), (x * .075, .10, 0), (x * .055, .112, 0)], 12), .006, 7), .003, ir, 'curl', wrap=True, ink=.6)
    for i, (x, y, h) in enumerate(((0, .225, .115), (.115, .205, .085), (-.115, .205, .100))):
        s.sheet(tube([(x, y - .006, 0), (x, y - .002, 0), (x, y + .010, 0), (x, y + .012, 0)], [.006, .032, .040, .034], 16), .004, ir, 'cup', wrap=True, gloss=.4); s.sheet(tube([(x, y + a, 0) for a in (.004, .006, h * .9, h, h + .001)], [.004, .021, .020, .017, .002], 14), .003, 'efe3cf', 'can', wrap=True, fn=lambda P, N, c, st, x=x, y=y, h=h: mixc(c, hx('ffffff'), .8 * (P[:, 1] > y + h * (.72 + .16 * np.sin(np.arctan2(P[:, 0] - x, P[:, 2]) * 3 + x * 40)))))
        for a in (.4, 2.2, 4.4): s.sheet(tube([(x + .020 * math.sin(a), y + h * q, .020 * math.cos(a)) for q in (.95, .7, .52, .46)], [.004, .005, .008, .002], 7), .002, 'fbf3e4', 'drip', wrap=True, ink=.4)
        t = np.linspace(0, 1, 9); s.sheet(tube([(x + .004 * math.sin(k * 3 + i), y + h + .004 + .058 * k, 0) for k in t], .0155 * np.sin(np.pi * np.clip(t * .82 + .12, 0, 1)) ** 1.0 * (1 - .55 * t) + .0006, 10), .003, 'ff9a3a', 'flame', wrap=True, glow=1, ink=.5, fn=lambda P, N, c, st: mixc(mixc(c, hx('ffd86b'), ss(.75, .55, st[:, 1])), hx('fffbe0'), ss(.42, .28, st[:, 1])))
    return s
@prop
def teaset():
    s = Prop('teaset', .02, 1024, .85, .02); ro = lambda c, cy, R: (lambda P, N, q, st: q)
    s.loft(circ(.165, 40), [(-.012, -.006), (-.004, -.006), (0, .002), (0, .010), (-.006, .010), (-.012, .002)], 'fbe3e6', (0, .007, 0), FLAT, 'tray', gloss=.5, fn=lambda P, N, c: mixc(mixc(c, hx('fffaf4'), ss(.140, .137, np.hypot(P[:, 0], P[:, 1]))), hx('e8798a'), ss(.0035, .002, np.abs(np.hypot(P[:, 0], P[:, 1]) - .138))))
    def flor(P, N, c, st, cx=-.035, cz=-.035): a = np.arctan2(P[:, 0] - cx, P[:, 2] - cz) * .062; u = np.mod(a + .03, .066) - .033; w = P[:, 1] - .072; an = np.arctan2(u, w); rr = np.hypot(u, w); c = mixc(c, hx('e8798a'), ss(1.05, .95, rr / (.0125 + .0045 * np.cos(an * 5)))); c = mixc(c, hx('f2c14e'), ss(.005, .004, rr)); return mixc(c, hx('e2b34e'), 1. * (np.abs(P[:, 1] - .108) < .003))
    s.sheet(turn(-.035, -.035, list(zip((.012, .013, .022, .050, .080, .106, .113, .114), [.004, .036, .040, .066, .066, .042, .036, .004])), 24), .004, 'fffaf4', 'pot', wrap=True, gloss=.5, fn=flor); s.sheet(turn(-.035, -.035, list(zip((.110, .112, .124, .131, .134, .140, .148, .150), [.004, .038, .028, .010, .008, .012, .008, .001])), 20), .004, 'f6b3bf', 'lid', wrap=True, gloss=.5)
    s.sheet(tube(curve([(.020, .050, -.030), (.058, .058, -.024), (.066, .092, -.022), (.084, .108, -.020)], 12), np.linspace(.017, .009, 12), 9), .003, 'fffaf4', 'spout', wrap=True, gloss=.5); s.sheet(tube(curve([(-.090, .092, -.040), (-.136, .100, -.044), (-.140, .056, -.044), (-.094, .044, -.040)], 14), .0075, 8), .003, 'e2b34e', 'han', wrap=True, gloss=.6)
    for i, (x, z) in enumerate(((.085, .060), (-.045, .095))):
        s.loft(circ(.040, 24), bev(.004, .002), 'f6b3bf', (x, .017, z), FLAT, 'sau%d' % i, gloss=.4, ink=.6); s.sheet(turn(x, z, list(zip((.020, .021, .034, .058, .059, .044), [.004, .014, .025, .030, .027, .003])), 20), .003, 'fffaf4', 'cup', wrap=True, gloss=.4, ink=.7, fn=lambda P, N, c, st, x=x, z=z: mixc(mixc(c, hx('c9834a'), 1. * (st[:, 1] > .82)), hx('e8798a'), 1. * (np.abs(P[:, 1] - .050) < .0028) * (st[:, 1] < .7))); s.sheet(tube(curve([(x + .026, .050, z), (x + .045, .050, z), (x + .040, .034, z), (x + .022, .034, z)], 9), .0042, 6), .002, 'e2b34e', 'ch', wrap=True, gloss=.5, ink=.5)
    return s
@prop
def plush_bat():
    s = Prop('plush_bat', .02, 1024, .9, .022); f = '5b4a72'; s.part('body', lambda p: smin(ellipsoid(p, (0, .155, 0), (.098, .088, .082)), ellipsoid(p, (0, .070, .005), (.070, .070, .062)), .035), f, hard=False, fine=.012, fn=lambda P, N, c: mixc(c, hx('c9b2d8'), ss(1.02, .96, np.hypot(P[:, 0] / .045, (P[:, 1] - .062) / .046)) * (N[:, 2] > .2)))
    for x in (1, -1):
        s.part('ear%d' % x, lambda p, x=x: smax(ellipsoid(p, (x * .060, .235, -.004), (.036, .070, .026), rz(x * .25)), -ellipsoid(p, (x * .061, .235, .024), (.020, .046, .018), rz(x * .25)), .006), f, k=.012, hard=False, fine=.012, fn=lambda P, N, c, x=x: mixc(c, hx('e58a96'), ss(1.1, .95, np.hypot((P[:, 0] - x * .062) / .021, (P[:, 1] - .235) / .046)) * (P[:, 2] > .002)))
        s.part('foot%d' % x, lambda p, x=x: ellipsoid(p, (x * .034, .016, .030), (.026, .016, .032)), '3b3050', hard=False, fine=.012); s.loft(circ(.021, 20), bev(.007, .003), '1d1a26', (x * .040, .168, .076), ry(x * .42) @ rx(-.05), 'eye%d' % x, gloss=.6, ink=.5, fn=lambda P, N, c: mixc(mixc(c, hx('ffffff'), ss(.0065, .005, np.hypot(P[:, 0] + .006, P[:, 1] - .007)) + ss(.0032, .002, np.hypot(P[:, 0] - .007, P[:, 1] + .007))), hx('6b5f86'), ss(.0016, .0008, np.abs(np.hypot(P[:, 0], P[:, 1]) - .018))))
        G = np.zeros((25, 9, 3))
        for i in range(25):
            k = i / 24; top = .165 + .070 * math.sin(k * math.pi * .75); bot = .100 - .03 * k + .038 * abs(math.sin(k * math.pi * 3)) ** .7 - .0 * k + .10 * k ** 5
            for j in range(9): t = j / 8; G[i, j] = (x * (.055 + .205 * k), top + (min(bot, top - .004) - top) * t, -.018 - .02 * math.sin(k * 3) + .014 * math.sin(k * math.pi * 3) * t)
        s.sheet(G if x < 0 else G[::-1], .012, '7d4f7f', 'wing%d' % x, fn=lambda P, N, c, st, x=x: mixc(c, hx('3b3050'), .9 * ss(.035, .020, np.minimum(np.abs(np.mod((st[:, 0] if x < 0 else 1 - st[:, 0]) * 3, 1) - 0), 1 - np.mod((st[:, 0] if x < 0 else 1 - st[:, 0]) * 3, 1))) + ss(.12, .08, st[:, 1]))); s.sheet(tube([(x * .014, .124, .080), (x * .014, .110, .083), (x * .014, .108, .083)], [.006, .003, .0005], 7), .001, 'fffaf0', 'fang', wrap=True, ink=.5)
    s.pen([(-.030, .128, .074), (-.012, .122, .081), (0, .128, .082), (.012, .122, .081), (.030, .128, .074)], .004); s.pen([(-.02, .032, .062), (0, .036, .066), (.02, .032, .062)], .003); satin_bow(s, (0, .097, .062), .045, 'd9a43a', '8a5a1f', tails=.8); return s
@prop
def pl_rose():
    s = Prop('pl_rose', .02, 1024, .85, .025); s.sheet(turn(0, 0, list(zip((0, .001, .012, .10, .165, .205, .235, .238, .225, .18), [.004, .070, .078, .112, .100, .064, .080, .074, .060, .055])), 28), .004, 'fff3f0', 'vase', wrap=True, gloss=.6, fn=lambda P, N, c, st: mixc(mixc(mixc(c, hx('f6b3bf'), 1. * (np.mod(np.arctan2(P[:, 0], P[:, 2]) * 7 / 2 / np.pi, 1) < .5) * (P[:, 1] < .19)), hx('e2b34e'), 1. * (np.abs(P[:, 1] - .196) < .006) + 1. * (P[:, 1] > .231)), hx('fff3f0'), heart2(np.mod(np.arctan2(P[:, 0], P[:, 2]) * 7 / 2 / np.pi, 1) * .09 - .0225, P[:, 1] - .105, .020) * (P[:, 1] < .19)))
    satin_bow(s, (0, .200, .072), .075, 'e8607a', '9c2f48', tails=1.2)
    for i in range(11):
        a = i * 2.39996; R = .022 + .034 * math.sqrt(i); h = .455 - .016 * i; top = np.array([math.sin(a) * R * 1.25, h, math.cos(a) * R * 1.25]); s.sheet(tube(curve([(math.sin(a) * .02, .20, math.cos(a) * .02), top * [.55, .75, .55], top], 7), .006, 6), .003, '5d8a4a', 'st', wrap=True, ink=.5); ax = top * [1, 0, 1] * 4.0 + [0, 1, 0]; ax /= np.linalg.norm(ax); u = np.cross(ax, [0, 0, 1.]); u /= np.linalg.norm(u); w = np.cross(ax, u); col = ['e8607a', 'f7a6b6', 'fff0ea', 'd9455f'][i % 4]
        for lay, (n_, ln, wd, op) in enumerate(((1, .040, .020, .0), (3, .044, .026, .10), (4, .048, .032, .40), (5, .050, .036, .85))):
            for q in range(n_): b = q * 2 * math.pi / n_ + lay * .8 + i; o = u * math.cos(b) + w * math.sin(b); s.sheet(leaf(top + o * (.004 + .003 * lay) - ax * .006 * lay, o * op + ax, -o, ln, wd, -.75 + .45 * lay * .8, .7, 7, 6, .55), .005, col, 'pet', ink=.6, fn=lambda P, N, c, st, lay=lay: mixc(c * (1 - .26 * ss(.45, .0, st[:, 1]) * (1 if lay > 1 else .5))[:, None], hx('fff3ea'), .40 * ss(.80, 1, st[:, 1])))
        for q in range(2): b = a + 1.0 + q * 2.4; m = top * [.7, .80, .7]; d = np.array([math.sin(b), .35, math.cos(b)]); s.sheet(leaf(m, d, (0, 1, 0), .075, .024, .4, .3, 5, 7, .7), .005, ['5c9a54', '78b06a'][q], 'lf', fn=veins('a5c986', 3, .03), ink=.6)
    return s
