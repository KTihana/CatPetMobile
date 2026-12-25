"""Furniture and room pieces. Metres before the room's 1.4 scale; feet on y = 0, back towards -z."""
from prop import *
P_ = {}
def prop(f): P_[f.__name__] = f; return f
def quilt(P, N, c, s=.16, dark=.72): u, w = (P[:, 0] + P[:, 2]) / s, (P[:, 0] - P[:, 2]) / s; e = np.minimum(np.abs(u - np.round(u)), np.abs(w - np.round(w))); return c * (1 - (1 - dark) * ss(.10, .02, e))[:, None]
@prop
def bed_basket():
    s = Prop('bed_basket', .032, 1024, 1, .035); s.feature = 9
    R = .62; n = 6
    for i in range(n):
        y = .045 + i * .058; r = .55 + .075 * (i / (n - 1)) ** .7
        def coil(p, y=y, r=r):
            dip = np.where(y > .10, .105 * np.exp(-((np.arctan2(p[..., 0], p[..., 2])) / .55) ** 4) * (y / .33), 0).astype(F); q = p.copy(); q[..., 1] = q[..., 1] + dip; return tor(q, (0, y, 0), r, .040)
        def weave(P, N, c, i=i): a = np.arctan2(P[:, 0], P[:, 2]) * 13 + i * .5; e = np.abs(a - np.round(a)); sl = np.abs((a + (P[:, 1] * 9)) - np.round(a + P[:, 1] * 9)); return mixc(mixc(c, hx('f0c98a'), .5 * ss(.20, .5, e)), hx('5d3420'), .85 * ss(.075, .02, sl))
        s.part('coil%d' % i, coil, ['c98d4e', 'd39a58'][i % 2], k=.020, fn=weave, flow=lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1))
    s.part('floor', lambda p: cyl(p, (0, .05, 0), .56, .045, .02), 'b87d42', hard=False)
    s.part('cushion', lambda p: smin(ellipsoid(p, (0, .135, 0), (.50, .085, .50)), tor(p, (0, .160, 0), .385, .082), .10), 'fbe9d2', k=.012, fn=lambda P, N, c: quilt(P, N, mixc(c, hx('e9897f'), .85 * ss(.012, .004, np.abs(np.mod(P[:, 0] + .5 * P[:, 2], .17) - .085) - .018))), flow=(1, 0, .3))
    def blanket(p):
        q = np.arctan2(p[..., 0], p[..., 2]) - 2.45; r = np.sqrt(p[..., 0] ** 2 + p[..., 2] ** 2); a = np.hypot(r - .625, p[..., 1] - .335); d = np.abs(a - .058) - .018; w = np.abs(q) * .62 - .20 - .012 * np.sin(p[..., 1] * 40); return smax(smax(d, w.astype(F), .02), -(p[..., 1] - .17), .02)
    s.part('blanket', blanket, '4f7f86', k=.004, fn=lambda P, N, c: mixc(mixc(c, hx('f6e3bd'), 1. * (np.mod(np.arctan2(P[:, 0], P[:, 2]) * .62, .10) < .022)), hx('e9a53c'), 1. * (np.mod(P[:, 1], .09) < .016)))
    return s
WW, WH = 1.35, 1.65
@prop
def window():
    """Fits a hole of 1.35 x 1.65; origin in the middle of the hole at the wall's face; the wall is 0.24 thick."""
    s = Prop('window', .040, 1024, .7, .06, .75); w, h = WW / 2, WH / 2; c = 'f7efe0'; vt = lambda P, N: np.where(np.abs(P[:, :1]) > w - .06, [[0, 1., 0]], [[1., 0, 0]])
    s.part('jamb', lambda p: np.maximum(box(p, (0, 0, -.12), (w + .02, h + .02, .115), .01), -box(p, (0, 0, -.12), (w - .055, h - .055, .4), .02)), c, flow=vt)
    s.part('case', lambda p: np.maximum(box(p, (0, .01, .030), (w + .125, h + .115, .040), .018), -box(p, (0, 0, 0), (w - .012, h - .012, .4), .015)), c, flow=vt)
    s.part('head', lambda p: smin(box(p, (0, h + .150, .05), (w + .20, .050, .075), .02), box(p, (0, h + .215, .06), (w + .25, .022, .105), .015), .01), 'fbf5e8', flow=(1, 0, 0))
    s.part('sill', lambda p: box(p, (0, -h - .035, .095), (w + .22, .040, .150), .020), 'fbf5e8', flow=(1, 0, 0)); s.part('apron', lambda p: box(p, (0, -h - .130, .035), (w + .14, .055, .030), .015), c, flow=(1, 0, 0))
    s.part('bars', lambda p: np.minimum(box(p, (0, 0, -.13), (.026, h, .030), .010), np.minimum(box(p, (0, .20, -.13), (w, .026, .030), .010), box(p, (0, -.34, -.13), (w, .020, .026), .010))), c, flow=vt)
    s.part('latch', lambda p: smin(capsule(p, (.028, -.10, -.09), (.028, -.02, -.085), .014), ellipsoid(p, (.028, -.115, -.085), (.026, .026, .02)), .01), 'd9a43a', gloss=.9)
    for x in (1, -1):
        for y in (h + .03, -h - .03): s.pen([(x * (w + .012), y - math.copysign(.03, y), .072), (x * (w + .115), y + math.copysign(.07, y), .072)], .005)
    return s
def curtain(id, c1, c2, trim, fn=None):
    s = Prop(id, .034, 1024, .85, .06); w, h = WW / 2, WH / 2; top, bot = h + .30, -h - .44
    s.part('rod', lambda p: cylinder(p, (0, top + .045, .235), .024, w + .52, .01, 0), '8a5a33', flow=(1, 0, 0), fn=wood(0))
    for x in (1, -1):
        s.part('fin%d' % x, lambda p, x=x: smin(ellipsoid(p, (x * (w + .58), top + .045, .235), (.062, .062, .062)), cylinder(p, (x * (w + .515), top + .045, .235), .042, .016, .008, 0), .02), 'd9a43a', gloss=.8)
        s.part('brk%d' % x, lambda p, x=x: smin(capsule(p, (x * (w + .42), top + .02, .235), (x * (w + .42), top - .02, .03), .016), cylinder(p, (x * (w + .42), top - .02, .018), .045, .016, .008, 2), .02), 'd9a43a', gloss=.8)
        for j in range(5): xx = x * (w + .40 - j * .155); s.part('ring%d%d' % (x, j), lambda p, xx=xx: torus(p, (xx, top + .030, .235), .047, .011, 0), 'e2b34e', gloss=.8)
        m, n = 57, 34; G = np.zeros((m, n, 3))                    # pleats: gathered at the tieback, flaring again to the hem
        for j in range(n):
            t = j / (n - 1); y = top - .01 + (bot - top) * t; tie = math.exp(-((t - .60) / .13) ** 2); wd = .74 * (1 - .66 * tie) * (1 - .10 * ss(.75, .60, t) * 0) + .06 * ss(.75, 1, t); out = w + .45; amp = .058 * (1 - .45 * tie) * (.75 + .5 * t)
            for i in range(m):
                k = i / (m - 1); ph = k * 2 * math.pi * 4.0; G[i, j] = (x * (out - wd * (1 - k) - .02 * tie), y + .020 * math.sin(ph) * ss(.94, 1, t) - .05 * (1 - k) * math.exp(-((t - .52) / .2) ** 2), .225 + amp * math.sin(ph + .5 * math.sin(t * 5)) + .012 * math.sin(ph * 2.3 + 1) + .02 * tie)
        if x < 0: G = G[::-1]
        def cloth(P, N, c, st, x=x):
            k = st[:, 0] if x > 0 else 1 - st[:, 0]; t = st[:, 1]; fold = np.sin(k * 2 * np.pi * 4 + .5 * np.sin(t * 5)); q = c.copy()
            if fn: q = fn(P, N, q, k, t)
            q = mixc(q, hx(c2), ss(.955, .958, t)); q = mixc(q, hx(trim), _band(t, .953, .004)); q = q * (1 - .13 * ss(.1, -.9, fold))[:, None]; return mixc(q, INK, .8 * ss(.026, .010, np.abs(np.mod(k * 4 + .5 * np.sin(t * 5) / 2 / np.pi - .75 + .5, 1) - .5)) * ss(.02, .2, t) * ss(-.5, -.1, np.sin(t * 13 + np.floor(k * 4) * 2.1)))
        s.sheet(G, .012, c1, 'cloth%d' % x, fn=cloth, op=.4, ao=lambda st: 1 - .22 * np.exp(-((st[:, 1] - .60) / .10) ** 2))
        ty = top + (bot - top) * .60; tx = x * (w + .45 - .74 * .34 / 2 - .02)
        s.part('tie%d' % x, lambda p, x=x, tx=tx: smax(np.abs(ellipsoid(p, (tx, ty, .240), (.158, .20, .085))) - .012, np.abs(p[..., 1] - ty - .10 * (p[..., 0] - tx) * x) - .032, .01), c2, flow=(1, 0, 0))
    return s
def _band(x, c, w): return ss(w * 1.4, w, np.abs(x - c))
@prop
def cur_pink(): return curtain('cur_pink', 'eeb0a4', 'fbead6', 'c0564e', lambda P, N, c, k, t: mixc(c, hx('f8e6d2'), 1. * (np.hypot(np.mod(k * 9 + .5 * np.floor(np.mod(t * 17, 2)), 1) - .5, (np.mod(t * 17, 1) - .5) * 1.1) < .13)))
def lights(id, cord, bulb, sockets='3a3340', glow=1):
    """Fairy lights: one real drooping cord from nail to nail, a socket and a bulb at every step. 4.8 wide, hung from y = 0."""
    s = Prop(id, .020, 1024, .75, .05, .7); nails = [(-2.38, 0), (-.80, .02), (.80, .02), (2.38, 0)]; pts = []
    for (x0, y0), (x1, y1) in zip(nails[:-1], nails[1:]):
        for i in range(24): k = i / 24; pts.append((x0 + (x1 - x0) * k, y0 + (y1 - y0) * k - .34 * (1 - (2 * k - 1) ** 2), .05 + .012 * math.sin(k * 19)))
    pts.append((2.38, 0, .05)); P = np.array(pts); s.sheet(tube(P, .013, 7), .006, cord, 'cord', wrap=True)
    for x, y in nails: s.sheet(tube([(x, y + .012, .0), (x, y + .012, .075), (x, y + .012, .080)], [.016, .016, .034], 8), .006, 'd9a43a', 'nail', wrap=True, gloss=.8)
    for j, i in enumerate(range(3, 72, 6)):
        p = P[i]; a = .10 * math.sin(j * 2.3); d = np.array([math.sin(a), -math.cos(a), .10]); s.sheet(tube([p + d * .002, p + d * .012, p + d * .055, p + d * .062], [.004, .024, .026, .020], 9), .006, sockets, 'sock', wrap=True); bulb(s, p + d * .055, d, j)
    return s
def drop(cols):
    def f(s, p, d, j): t = np.linspace(0, 1, 9); r = .058 * np.sin(np.pi * np.clip(t * .86 + .13, 0, 1)) ** .75; r[-1] = .004; s.sheet(tube([p + d * .155 * k for k in t], r, 12), .006, cols[j % len(cols)], 'bulb', wrap=True, glow=1, fn=lambda P, N, c, st: mixc(mixc(c, hx('fffbe6'), .75 * ss(.75, .3, np.abs(st[:, 1] - .45) * 2)), hx('ffffff'), .9 * ss(.05, .03, np.hypot(st[:, 0] - .30, (st[:, 1] - .40) * 1.0))))
    return f
def starb(cols):
    def f(s, p, d, j):
        c = p + d * .105; G = np.zeros((2 * 10 + 1, 2, 3)); o = star(5, .105, .050); o = o + o[:1]
        for z, fl in ((.030, 1), (-.030, -1)):
            G = np.array([[(c[0], c[1], c[2] + z), (c[0] + x, c[1] + y, c[2])] for x, y in o]); G = np.stack([G[:, 0], G[:, 0] * .5 + G[:, 1] * .5, G[:, 1]], 1); s.sheet(G[::-fl], .008, cols[j % len(cols)], 'star', glow=1, fn=lambda P, N, q, st: mixc(q, hx('fffbe6'), .6 * ss(.9, .2, st[:, 1])))
    return f
@prop
def light_warm(): return lights('light_warm', '3f3a36', drop(['ffc65a', 'ffb648']))
@prop
def light_star(): return lights('light_star', '7a5a86', starb(['ffd460', 'ff9fb8', 'a5d8ff']))
# ------------------------------------------------------------------ shared little helpers
def C_(P, x, y, r, e=.004, a='xy'): i, j = 'xyz'.index(a[0]), 'xyz'.index(a[1]); return ss(r + e, r - e, np.hypot(P[:, i] - x, P[:, j] - y))
def L_(P, x, w, a='x', e=.003): return ss(w + e, w - e, np.abs(P[:, 'xyz'.index(a)] - x))
def star2(u, v_, r, n=5, k=.42, e=.06): an = np.arctan2(u, v_); rr = np.hypot(u, v_); m = np.pi / n; q = np.abs(np.mod(an, 2 * m) - m) / m; return ss(1 + e, 1 - e, rr / (r * (k + (1 - k) * q ** 1.6) + 1e-9))
def heart2(u, v_, r, e=.05): x, y = u / r, v_ / r + .10; return ss(e, -e, (x * x + y * y - .62) ** 3 - 1.5 * x * x * y ** 3)
def leg4(s, w, d, h, r, col, inset=.06, splay=.03, **k):
    for i, (x, z) in enumerate([(1, 1), (1, -1), (-1, 1), (-1, -1)]): s.part('leg%d' % i, lambda p, x=x, z=z: smax(capsule(p, (x * (w - inset), h, z * (d - inset)), (x * (w - inset + splay), .0, z * (d - inset + splay)), r, r * .72), -p[..., 1], .01), col, flow=(0, 1, 0), **k)
def even(P, n):
    """The same closed outline with evenly spaced points."""
    Q = np.vstack([P, P[:1]]); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; t = np.linspace(0, d[-1], n, endpoint=False); return np.stack([np.interp(t, d, Q[:, 0]), np.interp(t, d, Q[:, 1])], 1)
def soften(P, k=5):
    """Round off the sharp points of a closed outline."""
    for _ in range(k): P = P * .5 + (np.roll(P, 1, 0) + np.roll(P, -1, 0)) * .25
    return P
def turn(x, z, prof, m=24, k=4):
    """Turned on a wheel: (height, radius) from the bottom up the outside (and back down inside), with smooth curves between the points. Use with sheet(wrap=True); st[:, 1] still runs evenly over the given points."""
    Q = np.array(prof, float); n = len(Q); d = np.linalg.norm(np.diff(Q, axis=0), axis=1); T = np.zeros_like(Q)
    for i in range(1, n - 1): a, b = (Q[i] - Q[i - 1]) / (d[i - 1] + 1e-9), (Q[i + 1] - Q[i]) / (d[i] + 1e-9); T[i] = (a + b) * .5 * max(0, a @ b) if min(d[i - 1], d[i]) > .006 else 0
    L = []
    for i in range(n - 1):
        t0 = T[i] if T[i].any() else (Q[i + 1] - Q[i]) / (d[i] + 1e-9); t1 = T[i + 1] if T[i + 1].any() else (Q[i + 1] - Q[i]) / (d[i] + 1e-9)
        for t in np.arange(k) / k: L.append((2 * t ** 3 - 3 * t * t + 1) * Q[i] + (t ** 3 - 2 * t * t + t) * d[i] * t0 + (3 * t * t - 2 * t ** 3) * Q[i + 1] + (t ** 3 - t * t) * d[i] * t1)
    L = np.array(L + [Q[-1]]); a = np.arange(m) * 2 * math.pi / m; return np.stack([x + np.cos(a)[:, None] * L[:, 1], np.tile(L[:, 0], (m, 1)), z + np.sin(a)[:, None] * L[:, 1]], -1)
def block(s, c, w, h, d, col, name, r=.008, R=None, fn=None, gloss=0, flow=(1, 0, 0), ink=1, bv=None, corner=None):
    """An exact board or book: half sizes, soft edges, straight lines. fn gets points in the prop's own space."""
    c = np.array(c, float); M = np.eye(3) if R is None else R; b = bv or min(r, d * .7); s.loft(rrect(w, h, corner or min(r, w * .9, h * .9), 2), bev(d, b), col, c, M, name, gloss=gloss, flow=flow, ink=ink, fn=None if fn is None else lambda P, N, q: fn(P @ M.T + c, N @ M.T, q)); return s
def rod(s, a, b, r0, r1, col, name, m=12, **k):
    """A straight round leg or bar with closed ends."""
    a, b = np.array(a, float), np.array(b, float); q = [a, a + (b - a) * .004] + [a + (b - a) * t for t in (.33, .66)] + [b - (b - a) * .004, b]; s.sheet(tube(q, [r0 * .2, r0, r0 + (r1 - r0) * .33, r0 + (r1 - r0) * .66, r1, r1 * .2], m), min(r0, r1) * .3, col, name, wrap=True, **k)
def pot(s, col, h=.24, r=.17, base=.7, rimh=.05, fn=None, gloss=.5, y0=0):
    f = lambda p: lathe(p, (0, y0, 0), [(0, 0), (r * base, 0), (r * (base + (1 - base) * .75), h * .55), (r, h - rimh), (r * 1.12, h - rimh), (r * 1.14, h), (r * .98, h), (r * .94, h - .035), (0, h - .035)], .006); s.part('pot', f, col, gloss=gloss, fn=fn, hard=False, fine=max(.012, r * .11), flow=lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1))
    def soil(p): return ellipsoid(p, (0, y0 + h - .040, 0), (r * .96, .032 , r * .96)) - .004 * np.sin(p[..., 0] * 90) * np.sin(p[..., 2] * 80 + 1)
    s.part('soil', soil, '4a3128', k=.004, hard=False, fine=max(.012, r * .11), fn=lambda P, N, c: mixc(c, hx('6d4a39'), .8 * (np.sin(P[:, 0] * 130 + 3 * np.sin(P[:, 2] * 90)) > .5))); return s
def veins(c2, n=5, mid=.020, rim=None):
    def g(P, N, c, st):
        k, t = np.abs(st[:, 0] - .5) * 2, st[:, 1]; c = mixc(c, hx(c2), .75 * ss(.10, .04, np.abs(np.mod((t - k * .30) * n, 1) - .5)) * ss(1.0, .75, k) * ss(.04, .15, t)); c = c * (1 - .16 * ss(.0, .7, .7 - t))[:, None]
        if rim: c = mixc(c, hx(rim), ss(.80, .90, k))
        return mixc(c, INK, .75 * ss(mid * 2.6, mid * 1.2, k) * ss(1, .85, t))
    return g
def stem(s, pts, r, col): P = curve(pts, 10); s.sheet(tube(P, r, 7), .006, col, 'stem', wrap=True); return P
def legs_wood(c='8a5a33'): return dict(col=c, fn=wood(1))
# ------------------------------------------------------------------ beds
def cushion(p, c, r, puff=.05): return ellipsoid(p, c, r) - puff * 0
@prop
def bed_donut():
    s = Prop('bed_donut', .036, 1024, 1, .045); s.feature = 9
    s.part('ring', lambda p: (lambda q: torus(q, (0, .17, 0), .43, .165, 1) - .010 * np.cos(np.arctan2(p[..., 0], p[..., 2]) * 14))(p * v(1, 1, 1)), 'f0a7b4', flow=lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1), fn=lambda P, N, c: mixc(mixc(c, hx('fbe3d4'), ss(.0, .02, .105 + .018 * np.sin(np.arctan2(P[:, 0], P[:, 2]) * 7) - P[:, 1])), hx('d9798c'), .5 * ss(.10, .03, np.abs(np.mod(np.arctan2(P[:, 0], P[:, 2]) * 14 / 2 / np.pi, 1) - .5)) * (P[:, 1] > .13)))
    s.part('pillow', lambda p: ellipsoid(p, (0, .085, 0), (.44, .085, .44)), 'fff3e4', k=.01, fn=lambda P, N, c: quilt(P, N, c, .15, .82), flow=(1, 0, 0))
    r = np.random.default_rng(3); cs = ['ffd668', '8fd0c9', 'ffffff', '9c7fd0']
    for i in range(26): a = i * 2.399; R = .43 + r.uniform(-.09, .10); y = .17 + math.sqrt(max(.165 ** 2 - (R - .43) ** 2, 0)); b = r.uniform(0, 3); o = np.array([math.sin(a) * R, y + .006, math.cos(a) * R]); d = np.array([math.sin(b), 0, math.cos(b)]) * .024; s.sheet(tube([o - d * 1.3, o - d, o + d, o + d * 1.3], [.004, .013, .013, .004], 7), .005, cs[i % 4], 'spr', wrap=True, ink=.35)
    return s
def bedframe(s, w, d, col, h=.16): s.part('base', lambda p: box(p, (0, h, 0), (w, .055, d), .02), col, fn=wood(0), flow=(1, 0, 0)); leg4(s, w, d, h, .036, col, .05, .01)
@prop
def bed_canopy():
    s = Prop('bed_canopy', .040, 1024, .95, .05); W, D = .74, .56; s.part('base', lambda p: box(p, (0, .15, 0), (W, .07, D), .03), 'fbf3e8', flow=(1, 0, 0)); leg4(s, W, D, .15, .040, 'fbf3e8', .05, 0)
    s.part('matt', lambda p: box(p, (0, .245, 0), (W - .05, .07, D - .04), .06), 'f6c3cc', k=.01, fn=lambda P, N, c: quilt(P, N, c, .17, .80), flow=(1, 0, 0), hard=False)
    for x in (-.38, .38): s.part('pil%d' % (x > 0), lambda p, x=x: ellipsoid(p, (x * .72, .37, -.36), (.25, .13, .12), rx(-.35)), 'fffaf2', k=.01, hard=False)
    s.part('bowc', lambda p: ellipsoid(p, (0, .35, -.24), (.045, .045, .035)), 'd9586c', hard=False)
    for x in (1, -1): s.part('bow%d' % x, lambda p, x=x: ellipsoid(p, (x * .085, .355, -.235), (.075, .055, .028), rz(x * .3)), 'e8798a', hard=False)
    for x, z in ((1, 1), (1, -1), (-1, 1), (-1, -1)): s.part('post%d%d' % (x, z), lambda p, x=x, z=z: smin(capsule(p, (x * (W - .045), .1, z * (D - .045)), (x * (W - .045), 1.36, z * (D - .045)), .026), ellipsoid(p, (x * (W - .045), 1.42, z * (D - .045)), (.045, .05, .045)), .02), 'fbf3e8', hard=False)
    s.part('ringt', lambda p: np.maximum(box(p, (0, 1.32, 0), (W - .015, .028, D - .015), .015), -box(p, (0, 1.32, 0), (W - .075, .2, D - .075), .01)), 'fbf3e8', hard=False)
    lace = lambda P, N, c, st: mixc(mixc(c, hx('ffffff'), ss(.80, .82, st[:, 1])), hx('e8798a'), .9 * ss(.10, .06, np.hypot(np.mod(st[:, 0] * 18, 1) - .5, (st[:, 1] - .90) * 6)) + .8 * ss(.010, .004, np.abs(st[:, 1] - .81)))
    for sd in range(3):                                            # scalloped valance round three sides
        a, b = [((-W, D), (W, D)), ((W, D), (W, -D)), ((-W, -D), (-W, D))][sd]; m = 61; G = np.zeros((m, 5, 3))
        for i in range(m):
            k = i / (m - 1); n = 9 if sd == 0 else 7; dr = .13 + .055 * abs(math.sin(k * math.pi * n)); nx, nz = [(0, 1), (1, 0), (-1, 0)][sd]; q = .010 * math.sin(k * math.pi * 2 * n * 1.5)
            for j in range(5): G[i, j] = (a[0] + (b[0] - a[0]) * k + nx * (.01 + q * j / 4), 1.335 - dr * j / 4, a[1] + (b[1] - a[1]) * k + nz * (.01 + q * j / 4))
        s.sheet(G, .010, 'f9d3da', 'val%d' % sd, fn=lace)
    for x in (1, -1):                                              # gathered drapes at the back posts
        m, n = 33, 18; G = np.zeros((m, n, 3))
        for j in range(n):
            t = j / (n - 1); w = .34 * (1 - .62 * math.exp(-((t - .55) / .17) ** 2))
            for i in range(m): k = i / (m - 1); G[i, j] = (x * (W - .03 - w * k), 1.31 - 1.02 * t, -D + .03 + .030 * math.sin(k * 2 * math.pi * 4) * (.5 + .5 * t) + .02)
        s.sheet(G if x < 0 else G[::-1], .010, 'fbe3e6', 'drape%d' % x, fn=lambda P, N, c, st: c * (1 - .14 * ss(.1, -.9, np.sin(st[:, 0] * 2 * np.pi * 4)))[:, None])
    return s
@prop
def bed_goth():
    """Tufted velvet chaise."""
    s = Prop('bed_goth', .038, 1024, 1, .05); v1, v2 = '6d1f33', '8d2a42'
    leg4(s, .70, .42, .13, .040, '241c26', .06, .02, gloss=.5, hard=False); s.part('frame', lambda p: box(p, (0, .155, 0), (.72, .040, .43), .03), '241c26', gloss=.4, hard=False)
    s.part('seat', lambda p: box(p, (0, .25, .03), (.69, .075, .40), .07), v2, k=.01, hard=False, flow=(1, 0, 0), fn=lambda P, N, c: quilt(P, N, c, .15, .62))
    def back(p):
        t = np.clip(p[..., 0] / .72 * .5 + .5, 0, 1); top = .50 + .26 * np.sin(np.clip(t * 1.05, 0, 1) * math.pi * .5 + .15) ** 3; u, w = p[..., 0], p[..., 1]; g = .15; a, b = (u + w) / g, (u - w) / g; dim = np.exp(-(((a - np.round(a)) ** 2 + (b - np.round(b)) ** 2) / .035)); d = np.abs(p[..., 2] + .33 + .10 * (p[..., 1] - .3)) - .075 + .022 * dim; return smax(smax(smax(d, p[..., 1] - top.astype(F), .07), np.abs(p[..., 0]) - .71, .06), .17 - p[..., 1], .03)
    s.part('back', back, v1, k=.012, hard=False, fn=lambda P, N, c: mixc(quilt(np.stack([P[:, 0], P[:, 0] * 0, P[:, 1]], 1), N, c, .15, .60), hx('d9a43a'), 1. * (np.hypot(np.abs((P[:, 0] + P[:, 1]) / .15 - np.round((P[:, 0] + P[:, 1]) / .15)), np.abs((P[:, 0] - P[:, 1]) / .15 - np.round((P[:, 0] - P[:, 1]) / .15))) < .13) * (N[:, 2] > .3)))
    s.part('arm', lambda p: smin(cylinder(p, (.68, .50, .02), .115, .37, .05, 2), box(p, (.69, .33, .02), (.062, .16, .35), .04), .06), v1, k=.02, hard=False, fn=lambda P, N, c: mixc(c, hx('4a1424'), .7 * ss(.012, .005, np.abs(np.mod(np.hypot(P[:, 0] - .68, P[:, 1] - .50), .040) - .02)) * (N[:, 2] > .7) * (P[:, 1] > .38)))
    s.part('bolster', lambda p: cylinder(p, (-.52, .375, .02), .085, .30, .05, 2), '2a2330', k=.008, hard=False, fn=lambda P, N, c: mixc(c, hx('d9a43a'), ss(.012, .007, np.abs(np.abs(P[:, 2] - .02) - .25))))
    return s
@prop
def bed_bubble():
    """Inflatable bubble chair."""
    s = Prop('bed_bubble', .040, 1024, 1, .06); s.feature = 9; irid = lambda P, N, c: mixc(mixc(c, hx('9fd8ff'), ss(.1, .9, .5 + .5 * np.sin(P[:, 1] * 9 + P[:, 0] * 4))), hx('ffb7e6'), .8 * ss(.4, 1, .5 + .5 * np.sin(P[:, 0] * 7 - P[:, 1] * 5 + 2)))
    s.part('seat', lambda p: ellipsoid(p, (0, .16, .04), (.56, .16, .50)) + .10 * np.exp(-((p[..., 0] / .30) ** 2 + ((p[..., 2] - .06) / .28) ** 2)) * (p[..., 1] > .15), 'c9b6ff', gloss=.7, hard=False, fn=irid)
    for i in range(7): a = (i - 3) * .52; c = (math.sin(a) * .47, .30 + .10 * math.cos(a * .8), .06 - math.cos(a) * .47); s.part('tube%d' % i, lambda p, c=c, a=a: ellipsoid(p, c, (.17, .25 + .05 * math.cos(a), .15), ry(a)), 'c9b6ff', k=.02, gloss=.7, hard=False, fn=irid)
    s.part('valve', lambda p: cyl(p, (.60, .13, .12), .028, .03, .01), 'e9ecf5', gloss=.9, hard=False); return s
@prop
def bed_futon():
    """Skate-deck bench with a low futon."""
    s = Prop('bed_futon', .026, 1024, 1, .05)
    s.part('deck', lambda p: (lambda y: smax(np.abs(p[..., 1] - y) - .022, (lambda x, z: np.where(x > 0, np.hypot(np.maximum(x, 0), z), z) - .36)(np.abs(p[..., 0]) - .46, np.abs(p[..., 2])), .02) * .9)(.165 + .16 * np.clip(np.abs(p[..., 0]) - .55, 0, 1) ** 1.3), 'c98d52', hard=False, fn=lambda P, N, c: mixc(wood(0)(P, N, c), hx('25222c'), 1. * (N[:, 1] > .5)), flow=(1, 0, 0))
    for x in (1, -1):
        s.part('truck%d' % x, lambda p, x=x: smin(box(p, (x * .46, .118, 0), (.05, .03, .06), .015), capsule(p, (x * .46, .075, -.27), (x * .46, .075, .27), .022), .03), 'b9bfca', gloss=.8, hard=False)
        for z in (1, -1): s.part('w%d%d' % (x, z), lambda p, x=x, z=z: cylinder(p, (x * .46, .070, z * .29), .070, .040, .02, 2), 'f3e3c4', hard=False, fn=lambda P, N, c, x=x: mixc(c, hx('e2683c'), ss(.034, .028, np.hypot(P[:, 0] - x * .46, P[:, 1] - .07))))
    s.part('futon', lambda p: box(p, (0, .255, 0), (.60, .065, .35), .06), '5c6b4f', k=.008, hard=False, flow=(1, 0, 0), fn=lambda P, N, c: mixc(c * (1 - .3 * ss(.08, .02, np.abs(np.mod(P[:, 0] / .15, 1) - .5)))[:, None], hx('f3e3c4'), star2(P[:, 0] - .33, P[:, 2] - .12, .10) * (N[:, 1] > .7)))
    s.part('pil', lambda p: box(p, (-.40, .37, -.08), (.15, .055, .20), .05, rz(-.35)), 'e2a63c', k=.008, hard=False); s.part('pil2', lambda p: box(p, (-.34, .43, .10), (.13, .050, .16), .05, rz(-.7) @ rx(.2)), 'c9503a', k=.008, hard=False); return s
# ------------------------------------------------------------------ furniture
def panel2(P, w, h, cx=0, cy=0, t=.006): d = np.maximum(np.abs(P[:, 0] - cx) - w, np.abs(P[:, 1] - cy) - h); return ss(t, t * .5, np.abs(d))
@prop
def dresser_pink():
    s = Prop('dresser_pink', .032, 1024, .9, .045); c = 'f3b9c0'; block(s, (0, .34, 0), .42, .22, .215, c, 'body', .016); block(s, (0, .585, .01), .47, .25, .030, 'fff6ea', 'top', .024, FLAT, corner=.05); leg4(s, .42, .21, .14, .034, 'fff6ea', .04, .02, hard=False)
    for y in (.225, .345, .470):
        for x in ((-.205, .205) if y > .4 else (0,)):
            w = .185 if y > .4 else .385; block(s, (x, y, .222), w, .050, .016, 'f9cdd2', 'd%d%d' % (y * 100, x * 100), .009, fn=lambda P, N, q, x=x, y=y, w=w: mixc(q, hx('d98a97'), .8 * panel2(P, w - .025, .030, x, y) * (N[:, 2] > .8)))
            for kx in ((0,) if y > .4 else (-.2, .2)): s.part('k%d%d%d' % (y * 100, x * 100, kx * 10), lambda p, kx=kx, x=x, y=y: ellipsoid(p, (x + kx, y, .245), (.024, .024, .020)), 'e2b34e', gloss=.9, hard=False)
    hp = soften(even(np.array(heart(.28, 200))[::-1], 72)); hi = hp * .80 + [0, .008]; s.loft(hp, bev(.026, .016), 'fff6ea', (0, .90, -.16), None, 'mir', fn=lambda P, N, q: mixc(q, hx('f3b9c0'), .9 * ss(.05, .03, np.abs(np.mod(np.arctan2(P[:, 1], P[:, 0]) * 14 / 2 / np.pi, 1) - .5)) * (N[:, 2] > .3)))
    s.part('neck', lambda p: box(p, (0, .66, -.16), (.05, .09, .018), .01), 'fff6ea', hard=False)
    s.loft(hi, bev(.008, .003), 'cfe9f2', (0, .90, -.132), None, 'glass', gloss=.8, fn=lambda P, N, q: mixc(q, hx('ffffff'), .9 * ss(.03, .026, np.abs(P[:, 0] + .4 * P[:, 1] + .06)) + .7 * ss(.010, .008, np.abs(P[:, 0] + .4 * P[:, 1] + .005)))); return s
@prop
def desk_study():
    s = Prop('desk_study', .034, 1024, .9, .045); w = 'c08850'; block(s, (0, .59, 0), .60, .30, .030, w, 'top', .012, FLAT, fn=wood(0), corner=.03); block(s, (-.36, .30, 0), .19, .27, .26, 'b27a44', 'sideL', .010, fn=wood(1), flow=(0, 1, 0))
    for i, y in enumerate((.46, .30, .13)): block(s, (-.36, y, .270), .165, .070, .014, w, 'dr%d' % i, .008, fn=wood(0)); s.part('h%d' % i, lambda p, y=y: capsule(p, (-.41, y + .01, .290), (-.31, y + .01, .290), .012), '4a4652', gloss=.8, hard=False)
    for z in (1, -1): rod(s, (.55, 0, z * .26), (.52, .575, z * .24), .021, .031, w, 'leg%d' % z, fn=lambda P, N, c, st: wood(1)(P, N, c))
    block(s, (.17, .47, -.25), .37, .085, .012, 'b27a44', 'brace', .006, fn=wood(0))
    s.part('lampb', lambda p: cyl(p, (.42, .632, -.12), .075, .014, .008), '3f7a72', gloss=.7, hard=False); s.part('lamp1', lambda p: chain(p, [(.42, .64, -.12), (.50, .82, -.14), (.36, .97, -.08)], [.012] * 3, .004), 'd9a43a', gloss=.7, hard=False)
    s.part('shade', lambda p: lathe((p - v(.33, .955, -.06)) @ (rz(-.5)).astype(F), (0, 0, 0), [(.018, .055), (.040, .055), (.105, -.050), (.088, -.050), (.030, .035), (0, .035)], .006), '3f7a72', gloss=.7, hard=False); s.part('bulb', lambda p: ellipsoid(p, (.315, .925, -.055), (.032, .032, .032)), 'ffe08a', glow=1, hard=False)
    block(s, (-.12, .638, .08), .105, .075, .016, 'c8503f', 'book', .006, ry(.25) @ FLAT); block(s, (-.12, .662, .075), .095, .068, .008, 'fbf3df', 'pages', .003, ry(.12) @ FLAT, fn=lambda P, N, c: mixc(c, hx('8a7f92'), .6 * (np.mod(P[:, 2], .018) < .004) * (N[:, 1] > .7) * (np.abs(P[:, 0] + .12) < .075))); s.part('mug', lambda p: lathe(p, (.14, .62, .12), [(0, 0), (.040, 0), (.044, .085), (.034, .085), (.032, .02), (0, .02)], .004), 'f0a24a', gloss=.6, hard=False)
    for q in s.parts:
        if q['name'] in ('lampb', 'lamp1', 'shade', 'bulb', 'book', 'pages', 'mug') or q['name'][0] == 'h': q['fine'] = .012
    return s
SP = ['c8503f', '3f6f9e', 'e2a63c', '5c7f5a', '7d4f7f', 'e8d6b0', '2f4858', 'd98a67']
def books(s, x0, x1, y, z, seed, hmax=.20, d=.075, tag='b'):
    r = np.random.default_rng(seed); x = x0; i = 0
    while x < x1 - .03:
        w = r.uniform(.017, .032); h = hmax * r.uniform(.72, 1); t = 0 if i % 6 != 5 else -.20; c = SP[r.integers(8)]; x += w
        block(s, (x + (.022 if t else 0), y + h / 2 + (.003 if t else 0), z), w - .0015, h / 2, d, c, f'{tag}{seed}_{i}', .006, rz(t), ink=.7, fn=lambda P, N, q, x=x, h=h, i=i: mixc(mixc(q, hx('f6e3bd'), 1. * (N[:, 2] > .5) * ((np.abs(P[:, 1] - y - h * .82) < .005) + (np.abs(P[:, 1] - y - h * .20) < .005) + (i % 3 == 0) * (np.abs(P[:, 1] - y - h * .52) < h * .13) * (np.abs(P[:, 0] - x) < .012))), hx('fbf3df'), 1. * (N[:, 1] > .7))); x += w + (.03 if t else .001); i += 1
@prop
def bookcase():
    s = Prop('bookcase', .032, 1024, .9, .045); w = '8a5a33'
    block(s, (0, .62, -.155), .42, .58, .013, '6f4529', 'back', .004, fn=wood(1), flow=(0, 1, 0))
    for x in (1, -1): block(s, (x * .408, .62, 0), .020, .59, .168, w, 'side%d' % x, .006, fn=wood(1), flow=(0, 1, 0))
    for y in (.048, .413, .803): block(s, (0, y, .004), .388, .158, .017, w, 'sh%d' % (y * 100), .005, FLAT, fn=wood(0))
    block(s, (0, 1.207, .012), .462, .192, .024, '9c6a3e', 'crown', .010, FLAT, fn=wood(0), corner=.02); block(s, (0, .024, .008), .448, .178, .024, '9c6a3e', 'foot', .008, FLAT, fn=wood(0), corner=.02)
    books(s, -.38, .12, .065, .02, 5, .28, .11); books(s, -.38, .38, .430, .02, 6, .30, .11); books(s, -.12, .38, .820, .02, 7, .28, .11)
    s.part('glo', lambda p: ellipsoid(p, (-.25, .945, .03), (.075, .075, .075)), '4f8fb0', gloss=.6, hard=False, fn=lambda P, N, c: mixc(c, hx('7fae63'), 1. * (np.sin(P[:, 0] * 50 + 2) + np.sin(P[:, 1] * 44 + P[:, 2] * 30) > .55))); s.part('glob', lambda p: smin(cyl(p, (-.25, .832, .03), .050, .012, .006), capsule(p, (-.25, .83, .03), (-.25, .88, .03), .012), .02), 'd9a43a', gloss=.7, hard=False)
    block(s, (.25, .126, .03), .10, .060, .09, 'e2a63c', 'box', .008, fn=lambda P, N, c: mixc(c, hx('8a5a33'), panel2(P, .07, .035, .25, .126) * (N[:, 2] > .5))); return s
@prop
def cattree():
    s = Prop('cattree', .042, 1024, 1, .05); pl = 'd8c3a0'; rope = lambda P, N, c: mixc(c, hx('7a5230'), .85 * ss(.30, .12, np.abs(np.mod((P[:, 1] + .012 * np.arctan2(P[:, 0], P[:, 2])) / .040, 1) - .5)))
    pile = lambda P, N, c: c * (1 - .12 * (np.sin(P[:, 0] * 120 + 2 * np.sin(P[:, 2] * 60)) > .6))[:, None]
    block(s, (0, .035, 0), .42, .36, .035, pl, 'base', .030, FLAT, fn=pile, corner=.07)
    def hammock(x, y, z, R, r, col, tag): s.sheet(turn(x, z, [(y - r * .9, .004), (y - r * .95, R * .62), (y - r * .85, R * .86), (y - r * .15, R * 1.0), (y + r * .62, R * .93), (y + r * .70, R * .80), (y + r * .10, R * .72), (y - r * .1, R * .50), (y - r * .1, .004)], 36, 3), .008, pl, tag, wrap=True, fn=lambda P, N, c, st: mixc(pile(P, N, c), hx('a98a5c'), 1. * (np.abs(np.mod(np.arctan2(P[:, 0] - x, P[:, 2] - z) * 28 / 2 / np.pi, 1) - .5) < .16) * (np.abs(st[:, 1] - .40) < .030))); s.sheet(turn(x, z, [(y - r * .15, .004), (y + r * .02, R * .40), (y + r * .1, R * .62), (y - r * .1, R * .75)][::-1][::-1], 30, 3), .006, col, tag + 'c', wrap=True, fn=lambda P, N, c, st: mixc(c, hx('fbeede'), 1. * (np.abs(st[:, 1] - .55) < .03)))
    for i, (x, z, a, b) in enumerate([(-.27, -.15, .05, 1.10), (.25, .12, .05, .62), (.27, -.20, .05, .86)]): s.sheet(turn(x, z, [(a, .050), (b, .050)], 20, 10), .010, 'c99a5e', 'post%d' % i, wrap=True, flow=(1, 0, 0), fn=lambda P, N, c, st, x=x, z=z: mixc(c, hx('7a5230'), .9 * (np.abs(np.mod((P[:, 1] + .038 * np.arctan2(P[:, 0] - x, P[:, 2] - z) / 2 / np.pi) / .038, 1) - .5) < .13)))
    s.part('house', lambda p: smax(box(p, (-.13, .25, .02), (.22, .185, .22), .05), -cylinder(p, (-.13, .24, .25), .125, .20, .02, 2), .02), pl, hard=False, fine=.024, fn=pile)
    hammock(.24, .665, .04, .235, .062, '6f9a8d', 'mid'); s.sheet(turn(.27, -.20, [(.858, .004), (.856, .15), (.866, .183), (.886, .192), (.906, .183), (.914, .15), (.914, .004)], 36, 3), .008, pl, 'tray', wrap=True, fn=lambda P, N, c, st: mixc(mixc(pile(P, N, c), hx('d9796a'), 1. * (np.hypot(P[:, 0] - .27, P[:, 2] + .20) < .11) * (N[:, 1] > .5)), hx('fbeede'), 1. * (np.abs(np.hypot(P[:, 0] - .27, P[:, 2] + .20) - .115) < .006) * (N[:, 1] > .5)))
    hammock(-.22, 1.155, -.12, .265, .070, 'd9796a', 'top')
    s.sheet(tube(curve([(-.44, 1.11, -.05), (-.445, .98, -.05), (-.435, .86, -.045)], 8), .007, 6), .004, '4a4652', 'cord', wrap=True); s.part('pom', lambda p: ellipsoid(p, (-.435, .82, -.045), (.050, .050, .050)) - .005 * np.sin(p[..., 0] * 90) * np.sin(p[..., 1] * 90), 'e2a63c', hard=False); return s
# ------------------------------------------------------------------ rugs (thick, edged, fringed)
def rug(id, out, col, fn, th=.020, size=1024, fringe=None, flow=(1, 0, 0)):
    s = Prop(id, .030, size, .8, .035); s.feature = 9; s.loft(out, bev(th, .014), col, (0, th, 0), FLAT, 'rug', lambda P, N, c: fn(np.stack([P[:, 0], P[:, 2] + th, -P[:, 1]], 1), N, c), flow=flow)
    if fringe:
        for i, (a, d) in enumerate(fringe): a = np.array(a, float); d = np.array(d, float); s.sheet(tube(curve([a, a + d * .5 + [0, .004, 0], a + d], 5), [.013, .010, .013, .015, .005], 6), .004, 'fbeed8', 'fr', wrap=True, ink=.5)
    return s
def rad(P): return np.hypot(P[:, 0], P[:, 2])
@prop
def rug_round():
    return rug('rug_round', circ(.80, 64), 'f3e6cf', lambda P, N, c: mixc(mixc(mixc(c, hx('d9a98c'), 1. * (np.mod(np.floor(rad(P) / .066), 4) == 2)), hx('9fb3a4'), 1. * (np.mod(np.floor(rad(P) / .066), 6) == 4)), INK, .55 * ss(.12, .05, np.abs(np.mod(rad(P) / .066, 1) - .5) * -1 + .5) + .35 * ss(.14, .06, np.abs(np.mod(np.arctan2(P[:, 0], P[:, 2]) * np.floor(rad(P) / .066 + 1) * 3 + rad(P) * 8, 1) - .5))), flow=lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1))
@prop
def rug_heart():
    H = heart(.80); fr = []
    pts = np.array(H); n = len(pts)
    for i in range(0, n): p = pts[i]; q = pts[(i + 1) % n] - pts[i - 1]; o = np.array([q[1], -q[0]]); o /= np.linalg.norm(o); o = o if o @ (p - [0, .1]) > 0 else -o; fr.append(((p[0] - o[0] * .01, .02, -p[1] + o[1] * .01), (o[0] * .07, -.014, -o[1] * .07)))
    def fn(P, N, c): d = prism((P[:, 0], -P[:, 2]), P[:, 1] * 0, H, 1); c = mixc(c, hx('fbeed8'), ss(-.10, -.104, d)); c = mixc(c, hx('e58a96'), ss(-.15, -.154, d)); c = mixc(c, hx('fbeed8'), heart2(np.mod(P[:, 0], .24) - .12, np.mod(-P[:, 2], .24) - .12, .055) * ss(-.19, -.20, d)); return mixc(c, INK, .8 * (ss(.005, .002, np.abs(d + .10)) + ss(.005, .002, np.abs(d + .15))))
    return rug('rug_heart', np.array([(a, b) for a, b in H if abs(a) > .03] + [(0, .33), (0, -.85)])[np.argsort([math.atan2(b, a) for a, b in H if abs(a) > .03] + [math.pi / 2, -math.pi / 2])], 'd96a7c', fn, fringe=fr)
@prop
def rug_moon():
    def fn(P, N, c):
        x, y = P[:, 0], -P[:, 2]; r_ = rad(P); c = mixc(c, hx('f2d48c'), ss(.02, .016, np.abs(r_ - .70))); c = mixc(c, hx('f2d48c'), ss(.40, .394, np.hypot(x, y)) * ss(.330, .336, np.hypot(x - .15, y - .08)))
        for i in range(11): a = i * 2.4; R = .22 + .036 * i; c = mixc(c, hx('fbeed8'), star2(x - R * math.cos(a) - .06, y - R * math.sin(a), .035 + .02 * (i % 3), 4, .28))
        for i in range(8): a = i * math.pi / 4; c = mixc(c, hx('f2d48c'), ss(.045, .040, np.hypot(x - .765 * math.cos(a), y - .765 * math.sin(a))) * ss(.034, .038, np.hypot(x - (.765 + .02) * math.cos(a), y - .765 * math.sin(a))))
        return mixc(c, INK, .7 * ss(.004, .002, np.abs(r_ - .655)))
    return rug('rug_moon', circ(.84, 64), '3d4676', fn)
def rect_rug(id, w, d, col, fn, tass=True, tc='fbeed8'): return rug(id, rrect(w, d, .02), col, fn, fringe=[((s * (w - .005), .02, -d + .03 + i * (2 * d - .06) / 15), (s * .085, -.014, .006 * math.sin(i * 5))) for s in (1, -1) for i in range(16)] if tass else None)
@prop
def rug_check():
    def fn(P, N, c): q = np.floor(P[:, 0] / .19 + 50) + np.floor(P[:, 2] / .19 + 50); wear = np.sin(P[:, 0] * 41 + 3 * np.sin(P[:, 2] * 23)) + np.sin(P[:, 2] * 57 + P[:, 0] * 13); c = mixc(c, hx('e6dccb'), 1. * (np.mod(q, 2) == 0)); c = mixc(c, hx('8a7c78'), .35 * (wear > 1.3)); e = np.maximum(np.abs(P[:, 0]) - .85, np.abs(P[:, 2]) - .52); c = mixc(c, hx('6d1f33'), ss(-.075, -.071, e)); return mixc(c, INK, .8 * ss(.005, .002, np.abs(e + .075)))
    return rect_rug('rug_check', .85, .52, '2a2430', fn)
@prop
def rug_holo():
    def fn(P, N, c): x, y = P[:, 0], P[:, 2]; h = .5 + .5 * np.sin(x * 5 + y * 7); c = mixc(mixc(hx('b9a4ff') + 0 * P, hx('8fe0f5'), h), hx('ffb3df'), .8 * ss(.5, 1, .5 + .5 * np.sin(x * 6 - y * 4 + 2))); q = np.mod(np.floor(x / .17 + 50) + np.floor(y / .17 + 50), 2); c = mixc(c, hx('fbfaff'), q * .85); e = np.hypot(x / .85, y / .60); m = star2(x, -y, .34, 4, .25); c = mixc(c, hx('2f2b4c'), star2(x, -y, .40, 4, .27)); return mixc(c, hx('f4f0ff'), m)
    return rug('rug_holo', rrect(.86, .60, .24, 10), 'c9b6ff', fn)
@prop
def rug_street():
    def fn(P, N, c):
        x, y = P[:, 0], -P[:, 2]; c = mixc(c, hx('e2683c'), 1. * (y + .45 * x < -.18)); c = mixc(c, hx('f1e4c8'), ss(.03, .026, np.abs(y + .45 * x + .18))); 
        for i in range(4): c = mixc(c, hx('f1e4c8'), 1. * (np.abs(x + .62 - i * .09 - .3 * y) < .022) * (y > .16) * (y < .42))
        cx, cy = x - .30, y - .12; c = mixc(c, hx('ffd15c'), ss(.205, .200, np.hypot(cx, cy)))
        for sx in (1, -1): c = mixc(c, hx('ffd15c'), 1. * (cy > .10) * (np.abs(cx - sx * .13) + .6 * np.abs(cy - .12) < .10)); c = mixc(c, INK, .95 * (ss(.010, .007, np.abs(cx - sx * .075 - (cy - .03))) + ss(.010, .007, np.abs(cx - sx * .075 + (cy - .03)))) * (np.hypot(cx - sx * .075, cy - .03) < .045))
        c = mixc(c, INK, .95 * ss(.011, .008, np.abs(np.hypot(cx, cy + .01) - .115)) * (cy < -.05)); return mixc(c, INK, .85 * ss(.012, .008, np.abs(np.hypot(cx, cy) - .205)) * (cy < .13))
    return rect_rug('rug_street', .82, .54, '35414a', fn, False)
# ------------------------------------------------------------------ pictures on the wall. back at z = 0
def framed(id, w, h, frame, art, mat=None, gloss=0, fr=.035):
    s = Prop(id, .024, 1024, .9, .028); s.loft(rrect(w, h, .004, 1), bev(.010, .003), 'f6ecd8', (0, 0, .031), None, 'art', art, flow=(1, .4, 0))
    s.part('frame', lambda p: np.maximum(box(p, (0, 0, .024), (w + fr, h + fr, .024), .012), -box(p, (0, 0, .067), (w - .008, h - .008, .04), .004)), frame, gloss=gloss, flow=lambda P, N: np.where(np.abs(P[:, :1]) > w - .01, [[0, 1., 0]], [[1., 0, 0]]))
    for x in (1, -1):
        for y in (1, -1): s.pen([(x * (w - .006), y * (h - .006), .049), (x * (w + fr - .004), y * (h + fr - .004), .049)], .004)
    return s
def el(P, x, y, a, b, e=.03): return ss(1 + e, 1 - e, np.hypot((P[:, 0] - x) / a, (P[:, 1] - y) / b))
def line2(d, w=.0035): return ss(w + .002, w, np.abs(d))
def catface(P, c, x, y, r, fur, ear='f0a9a0', eye='5c9a4e', o=1):
    X, Y = P[:, 0] - x, P[:, 1] - y
    for sx in (1, -1): ex = X * sx - r * .60; t = ss(.01, 0, np.maximum(np.abs(ex) * 2.2 - (r * 1.45 - Y), r * .3 - Y)); c = mixc(c, INK, ss(.02, .012, np.maximum(np.abs(ex) * 2.2 - (r * 1.45 - Y), r * .3 - Y))); c = mixc(c, hx(fur), t); c = mixc(c, hx(ear), ss(.005, 0, np.maximum(np.abs(ex) * 2.6 - (r * 1.22 - Y), r * .5 - Y)))
    c = mixc(c, INK, ss(1.07, 1.05, np.hypot(X / (r * 1.12), Y / r))); c = mixc(c, hx(fur), ss(1.0, .985, np.hypot(X / (r * 1.12), Y / r)))
    for sx in (1, -1): c = mixc(c, INK, ss(1.05, .95, np.hypot((X - sx * r * .45) / (r * .27), (Y + r * .08) / (r * .33)))); c = mixc(c, hx(eye), ss(1.05, .95, np.hypot((X - sx * r * .45) / (r * .21), (Y + r * .10) / (r * .27)))); c = mixc(c, INK, ss(1.05, .95, np.hypot((X - sx * r * .45) / (r * .10), (Y + r * .08) / (r * .20)))); c = mixc(c, hx('ffffff'), ss(1.1, .9, np.hypot((X - sx * r * .45 + r * .07) / (r * .07), (Y - r * .04) / (r * .08))))
    c = mixc(c, hx('d9707a'), ss(1.1, .9, np.hypot(X / (r * .09), (Y + r * .38) / (r * .06)))); return mixc(c, INK, .95 * ss(.13 * r * .35, .13 * r * .2, np.abs(np.hypot(np.abs(X) - r * .10, Y + r * .48) - r * .10)) * (Y < -r * .48))
@prop
def post_cat():
    def art(P, N, c):
        c = mixc(c, hx('f3b9c0'), 1. + 0 * P[:, 0]); c = mixc(c, hx('fbeed8'), el(P, 0, .02, .185, .25)); c = mixc(c, INK, .8 * line2((np.hypot(P[:, 0] / .185, (P[:, 1] - .02) / .25) - 1) * .2, .003)); c = mixc(c, INK, el(P, 0, -.20, .145, .13)); c = mixc(c, hx('ea9148'), el(P, 0, -.205, .137, .125)); c = mixc(c, hx('fbeed8'), ss(-.17, -.166, P[:, 1]) * 0); c = catface(P, c, 0, .0, .115, 'ea9148')
        c = mixc(c, hx('c8503f'), el(P, 0, -.135, .10, .024)); 
        for i in range(10): a = i * math.pi / 5 + .3; fx, fy = .215 * math.cos(a), .02 + .285 * math.sin(a); an = np.arctan2(P[:, 0] - fx, P[:, 1] - fy); rr = np.hypot(P[:, 0] - fx, P[:, 1] - fy); c = mixc(c, INK, ss(1.18, 1.1, rr / (.026 + .009 * np.cos(an * 5)))); c = mixc(c, hx(['fffaf0', 'd9586c'][i % 2]), ss(1.0, .95, rr / (.026 + .009 * np.cos(an * 5)))); c = mixc(c, hx('f2c14e'), ss(.010, .008, rr))
        return c
    return framed('post_cat', .25, .32, 'e2b34e', art, gloss=.5)
@prop
def post_moon():
    def art(P, N, c):
        x, y = P[:, 0], P[:, 1]; c = mixc(hx('232a55') + 0 * P, hx('5b5a9c'), ss(.3, -.3, y)); c = mixc(c, hx('f6e2a4'), el(P, 0, .06, .125, .125)); c = mixc(c, hx('232a55'), el(P, .055, .085, .105, .105)); r_ = np.random.default_rng(5)
        for i in range(24): c = mixc(c, hx('fbf3d8'), star2(x - r_.uniform(-.21, .21), y - r_.uniform(-.1, .28), r_.uniform(.008, .022), 4, .25))
        for k, (h, q) in enumerate((('3f3f78', -.12), ('2f2f5e', -.19), ('1c1c3e', -.25))): c = mixc(c, hx(q and h), 1. * (y < q + .035 * np.sin(x * (13 + 5 * k) + k * 2)))
        c = mixc(c, hx('15142b'), el(P, -.09, -.155, .035, .05)); 
        for sx in (-.108, -.072): c = mixc(c, hx('15142b'), 1. * (np.abs(x - sx) * 1.6 < -.085 - y) * (y > -.13) * (y < -.07))
        return c
    return framed('post_moon', .23, .30, '6b4a34', art)
@prop
def post_ghost():
    def art(P, N, c):
        x, y = P[:, 0], P[:, 1]; c = mixc(hx('5a2438') + 0 * P, hx('8d2a42'), .6 * (np.mod(np.arctan2(x, y + .05) * 14 / 2 / np.pi, 1) < .5)); g = lambda q: ss(q, q - .004, np.where(y > .03, np.hypot(x, y - .03) - .115, np.maximum(np.abs(x) - .115 - .10 * (.03 - y) * .3, -.16 + .018 * np.sin(x * 60) - y))); c = mixc(c, INK, g(.008)); c = mixc(c, hx('f4efe4'), g(0.)); 
        for sx in (1, -1): c = mixc(c, INK, el(P, sx * .042, .045, .020, .030)); c = mixc(c, hx('f0a0a8'), el(P, sx * .075, .005, .018, .010)); c = mixc(c, hx('f4efe4'), 1. * (np.abs(x - sx * .07) * 1.5 < .185 - y) * (y > .11))
        c = mixc(c, INK, el(P, 0, .010, .014, .018)); c = mixc(c, hx('f2d48c'), 1. * (np.abs(y + .235) < .035)); 
        for i, w in enumerate((.02, .012, .024, .016, .02, .014, .022, .012, .018)): c = mixc(c, INK, 1. * (np.abs(x - (-.15 + i * .037)) < w * .5) * (np.abs(y + .235) < .018))
        return c
    return framed('post_ghost', .23, .30, '2a2430', art)
@prop
def post_star():
    def art(P, N, c): x, y = P[:, 0], P[:, 1]; c = mixc(hx('8f7bff') + 0 * P, hx('ff9fd8'), ss(-.3, .3, y + .3 * np.sin(x * 6))); g = np.minimum(np.abs(np.mod(x / .055, 1) - .5), np.abs(np.mod(y / .055, 1) - .5)); c = mixc(c, hx('ffffff'), .35 * ss(.44, .48, .5 - g + 0) * 0 + .30 * ss(.06, .03, g)); c = mixc(c, INK, star2(x, y, .215, 4, .24)); c = mixc(mixc(c, hx('e9edf7'), star2(x, y, .195, 4, .23)), hx('9fc4ff'), .8 * star2(x, y, .195, 4, .23) * (x > y * .6)); c = mixc(c, hx('fffbe0'), star2(x - .15, y - .19, .05, 4, .2) + star2(x + .15, y + .20, .035, 4, .2)); return c
    return framed('post_star', .24, .30, 'cfd6e4', art, gloss=.9)
@prop
def post_vinyl():
    """Two records and a sleeve, hung on brackets."""
    s = Prop('post_vinyl', .022, 1024, .9, 0); grooves = lambda cx, cy, lab: (lambda P, N, c: (lambda r_: mixc(mixc(mixc(mixc(c, hx('4a4456'), .7 * (np.mod(r_ / .010, 1) < .25) * (r_ > .062)), hx('8c88a0'), .55 * (np.abs(np.mod(np.arctan2(P[:, 0] - cx, P[:, 1] - cy) + .7, np.pi) - .3) < .16) * (r_ > .064) * (r_ < .17)), hx(lab), ss(.060, .057, r_)), INK, ss(.0085, .007, r_) + ss(.003, .0015, np.abs(r_ - .060)) + .8 * ss(.003, .0015, np.abs(r_ - .040)) * (P[:, 1] > cy)))(np.hypot(P[:, 0] - cx, P[:, 1] - cy)))
    for i, (x, y, lab) in enumerate([(-.21, .13, 'c8503f'), (.22, .17, 'e2a63c'), (.20, -.20, '5c7f9a')]): s.loft(circ(.185, 56), bev(.010, .006), '1d1a26', (x, y, .028), None, 'rec%d' % i, grooves(0, 0, lab), .35)
    def sleeve(P, N, c): P = P + [-.20, -.24, 0]; x, y = P[:, 0] + .20, P[:, 1] + .24; c = mixc(c, hx('8d2a42'), 1. * (y < -.03)); c = mixc(c, hx('f1e4c8'), el(P, -.20, -.20, .075, .075)); c = mixc(c, INK, el(P, -.17, -.185, .062, .062)); c = mixc(c, INK, .9 * (np.abs(np.mod(x / .024, 1) - .5) < .2) * (np.abs(y + .11) < .016 + .006 * np.sin(x * 90))); return c
    s.loft(rrect(.165, .165, .006, 2), bev(.010, .003), '2f2836', (-.20, -.24, .022), None, 'sleeve', sleeve)
    for i, (x, y) in enumerate([(-.21, -.06), (.22, -.015), (.20, -.385), (-.20, -.41)]): s.part('br%d' % i, lambda p, x=x, y=y: smin(box(p, (x, y, .025), (.028, .010, .025), .006), box(p, (x, y + .012, .046), (.028, .016, .006), .004), .006), 'd9a43a', gloss=.7, hard=False, fine=.010)
    return s
@prop
def post_deck():
    """Two skateboard decks, graphics out."""
    s = Prop('post_deck', .024, 1024, .9, .02)
    cap = [(.115 * math.cos(a), .29 + .115 * math.sin(a)) for a in np.linspace(0, math.pi, 17)]; side = [(-.115, y) for y in np.linspace(.29, -.29, 11)[1:-1]]; O = np.array(cap + side); O = np.concatenate([O, -O])
    def deck(x, t, col, fn):
        s.loft(O, bev(.013, .006), col, (x, 0, .055), rz(t), 'deck', fn); Pm, Q, Nm, st = s.sheets[-1]['mesh']; q = (Pm - [x, 0, .055]) @ rz(t); Pm[:, 2] -= .16 * np.clip(np.abs(q[:, 1]) - .28, 0, 1) ** 1.2 * 1.6
    def g1(P, N, c): q = P; y = q[:, 1]; x = q[:, 0]; c = mixc(c, hx('e2683c'), 1. * (y < .05 + .10 * np.abs(np.mod(x / .08, 1) - .5))); c = mixc(c, hx('ffd15c'), 1. * (y < -.08 + .10 * np.abs(np.mod(x / .08 + .3, 1) - .5))); c = mixc(c, hx('f1e4c8'), star2(x, y - .24, .075)); return mixc(c, INK, .9 * line2(y - .05 - .10 * np.abs(np.mod(x / .08, 1) - .5), .004))
    def g2(P, N, c): q = P; c = mixc(c, hx('f1e4c8'), 1. * (np.mod(np.floor(q[:, 0] / .058 + 9) + np.floor(q[:, 1] / .058 + 40), 2) == 0) * (np.abs(q[:, 1]) > .16)); return catface(q, c, 0, 0, .080, '3b3543', eye='ffd15c')
    deck(-.17, .06, '3f8f9a', lambda P, N, c: mixc(g1(P, N, c), hx('c98d52'), 1. * (np.abs(N[:, 2]) < .5))); deck(.17, -.05, 'c8503f', lambda P, N, c: mixc(g2(P, N, c), hx('c98d52'), 1. * (np.abs(N[:, 2]) < .5)))
    for i, (x, y) in enumerate([(-.17, .20), (-.17, -.20), (.17, .20), (.17, -.20)]):
        for k in range(4): xx, yy = x + (.024 if k % 2 else -.024), y + (.03 if k > 1 else -.03); s.part('b%d%d' % (i, k), lambda p, xx=xx, yy=yy: ellipsoid(p, (xx, yy, .068), (.009, .009, .006)), 'cfd3dc', gloss=.8, fine=.007, hard=False)
    return s
@prop
def mirror_moon():
    s = Prop('mirror_moon', .015, 1024, .9, .03); ir = '2f2935'
    s.loft(circ(.222, 56), bev(.010, .004), 'b9cfe0', (0, 0, .018), None, 'glass', gloss=.9, fn=lambda P, N, c: mixc(mixc(c, hx('e9f3f8'), .9 * ss(.05, .046, np.abs(P[:, 0] + P[:, 1] + .06)) + .8 * ss(.016, .013, np.abs(P[:, 0] + P[:, 1] - .05))), hx('8aa4bd'), .5 * ss(.17, .215, np.hypot(P[:, 0], P[:, 1]))))
    s.part('ring', lambda p: torus(p, (0, 0, .025), .235, .026, 2), ir, gloss=.4, hard=False)
    s.part('cres', lambda p: smax(smax(np.hypot(p[..., 0], p[..., 1] - .02) - .345, .30 - np.hypot(p[..., 0], p[..., 1] - .085), .01), np.abs(p[..., 2] - .025) - .018, .012), ir, gloss=.4, hard=False)
    for i in range(5): a = (i - 2) * .52; R = .36 + (.05 if i == 2 else 0); r_ = .045 if i == 2 else .034; c = (math.sin(a) * R, math.cos(a) * R, .026); s.part('ph%d' % i, lambda p, c=c, r_=r_: cylinder(p, c, r_, .014, .008, 2), 'f0e3c0', gloss=.3, hard=False, fine=.012, fn=lambda P, N, q, c=c, r_=r_, i=i: mixc(q, hx('3b3448'), 1. * (np.hypot(P[:, 0] - c[0] - [-.9, -1.4, 9, 1.4, .9][i] * r_, P[:, 1] - c[1]) < r_ * 1.25))); s.part('ps%d' % i, lambda p, a=a, R=R: capsule(p, (math.sin(a) * .24, math.cos(a) * .24, .025), (math.sin(a) * R, math.cos(a) * R, .02), .008), ir, fine=.012, hard=False)
    s.part('drop', lambda p: chain(p, [(0, -.34, .025), (0, -.40, .025), (0, -.44, .025)], [.012, .022, .004], .01), 'd9a43a', gloss=.8, hard=False, fine=.012); return s
# ------------------------------------------------------------------ shelves. back at z = 0
def plank(s, y, w=.42, d=.105, col='9c6a3e', chrome=False):
    s.part('pl%d' % (y * 100), lambda p: box(p, (0, y, d), (w, .018, d), .008), col, fn=None if chrome else wood(0), flow=(1, 0, 0), gloss=.8 if chrome else 0, hard=not chrome)
    for x in (1, -1): s.part('bk%d%d' % (x, y * 100), lambda p, x=x: smax(np.minimum(box(p, (x * w * .72, y - .075, .012), (.012, .075, .012), .005), np.abs(np.hypot(p[..., 1] - y + .15, p[..., 2] - .155) - .145) * 0 + capsule(p, (x * w * .72, y - .135, .02), (x * w * .72, y - .025, .15), .010)), -p[..., 2], .004), 'cfd3dc' if chrome else '3a3440', gloss=.6, fine=.012, hard=False)
@prop
def shelf_books():
    s = Prop('shelf_books', .024, 1024, .9, .035); plank(s, 0); books(s, -.38, .14, .018, .10, 11, .22, .070); s.part('pt', lambda p: lathe(p, (.29, .018, .10), [(0, 0), (.045, 0), (.062, .085), (.052, .085), (.048, .07), (0, .07)], .004), 'c96a45', fine=.012, hard=False)
    for i in range(13): a = i * 2.4; t = .3 + .06 * (12 - i) / 2; d = (math.sin(a) * t * 1.2, 1.0 - .05 * (12 - i), math.cos(a) * t * 1.2); s.sheet(leaf((.29, .095, .10), d, (-d[0], .8, -d[2]), .10 - .003 * i, .024, -.25, .5, 5, 6), .008, ['6f9f78', '86b48a'][i % 2], 'suc', fn=lambda P, N, c, st: mixc(c, hx('e58a96'), .8 * ss(.8, 1, st[:, 1])), ink=.6)
    return s
@prop
def shelf_games():
    s = Prop('shelf_games', .024, 1024, .9, .03); plank(s, 0, col='cfd3dc', chrome=True); r = np.random.default_rng(4); x = -.36
    for i in range(9): c = ['ff7ab8', '7ad0f0', 'c9b6ff', 'ffd15c', '8fe0b8'][i % 5]; s.part('cd%d' % i, lambda p, x=x: box(p, (x, .080, .10), (.0095, .060, .060), .003), c, gloss=.5, fine=.010, hard=False, fn=lambda P, N, q: mixc(q, hx('ffffff'), 1. * (np.abs(P[:, 1] - .10) < .012))); x += .0215
    s.part('con', lambda p: box(p, (.04, .055, .10), (.13, .036, .085), .012), 'ece8f4', fine=.014, hard=False, fn=lambda P, N, c: mixc(mixc(mixc(c, hx('8f86a8'), 1. * (np.abs(P[:, 1] - .052) < .006) * (N[:, 2] > .5)), hx('c9b6ff'), 1. * (np.abs(P[:, 0] - .04) < .055) * (N[:, 1] > .5)), hx('ff7ab8'), 1. * (np.hypot(P[:, 0] - .13, P[:, 1] - .07) < .010) * (N[:, 2] > .5)))
    s.part('cart', lambda p: box(p, (.04, .115, .09), (.050, .034, .010), .004), '7a5fd0', fine=.010, hard=False, fn=lambda P, N, c: mixc(c, hx('ffd15c'), star2(P[:, 0] - .04, P[:, 1] - .122, .020)))
    s.part('crt', lambda p: smin(box(p, (.29, .105, .105), (.085, .078, .070), .028), box(p, (.29, .10, .04), (.055, .05, .035), .02), .03), 'b9e6f0', gloss=.5, fine=.014, hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('1f2447'), ss(1.02, .98, (np.abs((P[:, 0] - .275) / .058) ** 4 + np.abs((P[:, 1] - .112) / .050) ** 4) ** .25) * (N[:, 2] > .4)), hx('8ff0c8'), star2(P[:, 0] - .275, P[:, 1] - .112, .032, 4, .3) * (N[:, 2] > .4))); return s
# ------------------------------------------------------------------ plants
@prop
def pl_monstera():
    s = Prop('pl_monstera', .028, 1024, .9, .035); pot(s, 'c96a45', .25, .175, fn=lambda P, N, c: mixc(c, hx('f3dcc0'), 1. * (np.abs(P[:, 1] - .10 - .016 * np.sign(np.sin(np.arctan2(P[:, 0], P[:, 2]) * 14))) < .012)), gloss=0)
    def monst(P, N, c, st): return veins('9cc46e', 4, .022)(P, N, c, st)
    for i in range(8):
        a = i * 2.4 + .4; h = .42 + .055 * i; R = .10 + .24 * (1 - i / 9); tip = np.array([math.sin(a) * R, h, math.cos(a) * R]); st_ = stem(s, [(0, .20, 0), (math.sin(a) * R * .35, .20 + (h - .2) * .6, math.cos(a) * R * .35), tip], .012, '5d8a4a'); d = np.array([math.sin(a), .10, math.cos(a)]); L = .30 - .010 * i; G = leaf(tip, d, (0, 1, 0), L, .155, .45, .18, 25, 33, .9); m, n = G.shape[:2]; mid = G[m // 2].copy()
        for j in range(n):                                          # split edges: pull the rim back towards the midrib in notches
            t = j / (n - 1)
            for q in range(m): k = abs(q / (m - 1) * 2 - 1); cut = max(0, math.cos((t * 4.6 - k * .55) * 2 * math.pi) - .55) / .45 * (t > .12) * (t < .93); f = 1 - cut * .62 * ss(.25, .9, np.array(k)); G[q, j] = mid[j] + (G[q, j] - mid[j]) * f
        s.sheet(G, .009, ['4f8a4c', '5c9a54', '447a47'][i % 3], 'leaf', fn=monst, flow=lambda P, N, d=d: np.tile(d, (len(P), 1)))
    return s
@prop
def pl_snake():
    s = Prop('pl_snake', .026, 1024, .9, .03); pot(s, 'f3ead8', .20, .145, .85, fn=lambda P, N, c: mixc(c, hx('3f6f77'), 1. * (np.abs(np.mod(np.arctan2(P[:, 0], P[:, 2]) * 8 / 2 / np.pi + (P[:, 1] * 6), 1) - .5) < .10)))
    band = lambda P, N, c, st: mixc(mixc(c, hx('2f5f48'), .9 * (np.sin(st[:, 1] * 34 + 3 * np.sin(st[:, 0] * 9)) > .25)), hx('e6d27a'), ss(.80, .86, np.abs(st[:, 0] - .5) * 2))
    for i in range(9): a = i * 2.4; R = .02 + .010 * i; L = .62 - .045 * i; tl = .10 + .035 * i; s.sheet(leaf((math.sin(a) * R, .15, math.cos(a) * R), (math.sin(a) * tl, 1, math.cos(a) * tl), (-math.sin(a), 0, -math.cos(a)), L, .042, .10, .45, 7, 14, .55), .012, '6f9f6a', 'leaf', fn=band)
    return s
@prop
def pl_tulip():
    s = Prop('pl_tulip', .026, 1024, .9, .03); pot(s, 'f6c9cf', .19, .14, .72, fn=lambda P, N, c: mixc(c, hx('fff6ea'), heart2(np.mod(np.arctan2(P[:, 0], P[:, 2]) * .14 * 1.0, .088) - .044, P[:, 1] - .085, .026)))
    for i in range(7):
        a = i * 2.4 + .3; R = .045 + .022 * i; h = .50 - .022 * i + .03 * (i % 2); top = np.array([math.sin(a) * R * 1.3, h, math.cos(a) * R * 1.3]); stem(s, [(math.sin(a) * .03, .15, math.cos(a) * .03), (math.sin(a) * R, .33, math.cos(a) * R), top], .009, '6f9f5a'); col = ['e8607a', 'ffd15c', 'f7a6b6', 'f4efe4'][i % 4]
        for lay, n_, op in ((0, 3, .30), (1, 3, .14)):
            for q in range(n_): b = q * 2 * math.pi / n_ + lay * math.pi / 3 + i; o = np.array([math.sin(b), 0, math.cos(b)]); G = leaf(top + o * .006 - [0, .004, 0], o * (.75 if lay == 0 else .62) + np.array([0, 1, 0]), -o, .100, .046, -.95 if lay == 0 else -.8, .55, 7, 8, .8); s.sheet(G, .007, col, 'pet', fn=lambda P, N, c, st: mixc(c * (1 - .22 * ss(.35, .0, st[:, 1]))[:, None], hx('fff3e0'), .45 * ss(.85, 1, st[:, 1]) + .25 * ss(.05, .02, np.abs(st[:, 0] - .5))), ink=.8)
        b = a + 1.1; s.sheet(leaf((math.sin(a) * .04, .155, math.cos(a) * .04), (math.sin(b) * .45, 1, math.cos(b) * .45), (-math.sin(b), .2, -math.cos(b)), .30, .032, .35, .5, 5, 10, .8), .008, ['7fae63', '6b9a55'][i % 2], 'leaf', fn=veins('a5c986', 0.01, .02))
    return s
def hangpot(s, col, fn=None):
    """Wall bracket, cord and a pot: origin on the wall."""
    s.part('plate', lambda p: box(p, (0, -.03, .008), (.022, .075, .010), .006), '3a3440', gloss=.5, fine=.012, hard=False); s.part('arm', lambda p: chain(p, [(0, .01, .01), (0, .035, .13), (0, .03, .24), (0, .0, .265), (0, -.018, .25)], [.011] * 5, .004), '3a3440', gloss=.5, fine=.012, hard=False)
    c = np.array([0, -.42, .25]); s.part('pot', lambda p: lathe(p, tuple(c), [(0, 0), (.080, .005), (.125, .07), (.130, .14), (.115, .14), (.110, .115), (0, .115)], .006), col, gloss=.5, fn=fn, hard=False, fine=.016)
    for i in range(3): a = i * 2 * math.pi / 3; s.sheet(tube(curve([(0, -.02, .25), (math.sin(a) * .07, -.17, .25 + math.cos(a) * .07), (math.sin(a) * .126, -.29, .25 + math.cos(a) * .126)], 7), .0055, 6), .003, 'e6d3a8', 'cord', wrap=True, ink=.5)
    s.part('soil', lambda p: ellipsoid(p, tuple(c + [0, .115, 0]), (.108, .016, .108)), '4a3128', fine=.016, hard=False); return c + np.array([0, .12, 0])
@prop
def pl_ivy():
    s = Prop('pl_ivy', .03, 1024, .8, .03); o = hangpot(s, 'f3ead8', lambda P, N, c: mixc(c, hx('c8503f'), 1. * (np.abs(P[:, 1] + .335) < .010) + 1. * (np.abs(P[:, 1] + .305) < .004))); r = np.random.default_rng(6)
    for i in range(9):
        a = i * .698 + .2; L = r.uniform(.30, .62); d = np.array([math.sin(a), 0, math.cos(a)]); d[2] = max(d[2], -.6); P = curve([o, o + d * .09 + [0, .03, 0], o + d * .145 + [0, -.05, 0], o + d * .16 + [.01 * math.sin(i), -L * .6, 0], o + d * .15 + [.03 * math.sin(i * 2), -L, 0]], 16); s.sheet(tube(P, .005, 5), .003, '5d8a4a', 'vine', wrap=True, ink=.5)
        for j in range(2, 16): b = a + (1 if j % 2 else -1) * 1.2; ld = np.array([math.sin(b), -.5, math.cos(b)]); G = leaf(P[j], ld, (0, .5, 0) + d, .062 + .018 * math.sin(j * 1.7), .036, .3, .15, 7, 7, .75); s.sheet(G, .006, ['5c9a54', '78b06a', '4a8048'][(i + j) % 3], 'lf', fn=lambda P, N, c, st: mixc(mixc(c, hx('e9f0c8'), .8 * ss(.72, .82, np.abs(st[:, 0] - .5) * 2)), INK, .5 * ss(.05, .025, np.abs(st[:, 0] - .5))), ink=.6)
    return s
@prop
def pl_pearls():
    s = Prop('pl_pearls', .03, 1024, .8, .03); o = hangpot(s, '7fa8a0', lambda P, N, c: mixc(c, hx('f3ead8'), 1. * (np.mod(P[:, 1] / .030, 1) < .3))); r = np.random.default_rng(8)
    for i in range(13):
        a = i * .483; L = r.uniform(.25, .62); d = np.array([math.sin(a), 0, math.cos(a)]); P = curve([o, o + d * .10 + [0, .02, 0], o + d * .138 + [0, -.05, 0], o + d * .142 + [0, -L * .6, 0], o + d * .138 + [.012 * math.sin(i * 3), -L, 0]], 14); s.sheet(tube(P, .0035, 5), .002, '6f9f5a', 'v', wrap=True, ink=.3)
        for j in range(1, 14): q = P[j] + [.010 * math.sin(j * 2.1), 0, .010 * math.cos(j * 2.1)]; t = np.linspace(0, 1, 6); rr = .017 * np.sin(np.pi * np.clip(t * .94 + .03, 0, 1)) ** .6; s.sheet(tube([q + [0, .017 - .042 * k, 0] for k in t], rr, 8), .003, ['8cbf6a', '7aae5c', 'a3cf80'][(i + j) % 3], 'p', wrap=True, fn=lambda P, N, c, st: mixc(c, hx('d8f0b0'), .8 * ss(.06, .03, np.abs(st[:, 0] - .3))), ink=.6)
    return s
@prop
def pl_philo():
    s = Prop('pl_philo', .028, 1024, .9, .035); pot(s, '2c2833', .24, .17, .8, gloss=.1, fn=lambda P, N, c: mixc(c, hx('d9a43a'), ss(.030, .027, np.hypot(np.arctan2(P[:, 0], P[:, 2]) * .15, P[:, 1] - .11)) * ss(.024, .027, np.hypot(np.arctan2(P[:, 0], P[:, 2]) * .15 - .012, P[:, 1] - .115))))
    for i in range(11): a = i * 2.4; h = .30 + .040 * i; R = .06 + .20 * (1 - i / 12); tip = np.array([math.sin(a) * R, h, math.cos(a) * R]); stem(s, [(0, .20, 0), tip * [.4, .7, .4] + [0, .05, 0], tip], .010, '6d3346'); d = np.array([math.sin(a), .05, math.cos(a)]); s.sheet(leaf(tip, d, (0, 1, 0), .24 - .006 * i, .085, .55, .25, 7, 12, .65), .009, ['33503f', '3f5f48', '5a3547'][i % 3], 'leaf', fn=veins('86a878', 4, .025))
    return s
@prop
def succulent():
    s = Prop('succulent', .018, 512, .9, .02); pot(s, 'f0a24a', .11, .085, .8, .025, gloss=.4, fn=lambda P, N, c: mixc(c, hx('fff3df'), 1. * (np.abs(P[:, 1] - .045 - .010 * np.sin(np.arctan2(P[:, 0], P[:, 2]) * 9)) < .008)))
    for i in range(26): t = i / 25; a = i * 2.39996; e = 1.35 * t ** .8 + .10; d = np.array([math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)]); s.sheet(leaf(np.array([0, .098 + .03 * t, 0]) + d * .010, d, (-d[0], 1.2 - d[1], -d[2]), .092 * (1 - .55 * t), .025 * (1 - .35 * t), -.35, .6, 5, 6, .55), .010, ['7fb08a', '93c29a', '6fa07c'][i % 3], 'l', fn=lambda P, N, c, st: mixc(c, hx('e0708a'), .85 * ss(.72, 1, st[:, 1])), ink=.7)
    return s
