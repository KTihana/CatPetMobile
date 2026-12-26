"""Furniture of v3: empty shelves and cases, cosy seats, lamps, themed beds, rugs, plants and the balcony's things.
Same units as props_home: metres before the room's 1.4 scale, feet on y = 0, wall pieces with their back on z = 0."""
from props_room import *
from props_room import _band
P_ = {}
def prop(f): P_[f.__name__] = f; return f
OAK, OAK2, IRON, BRASS, CREAM = 'c08850', '9c6a3e', '2f2935', 'd9a43a', 'fbf3e3'
def tilt(p, c, R): return ((p - np.array(c, F)) @ np.asarray(R, F)).astype(F)
def bar(s, pts, r, col, name='bar', m=9, n=None, close=False, **k):
    """A bent pipe with closed ends, through the given points."""
    P = curve(pts, n) if n else np.array(pts, float)
    if close: s.sheet(tube(P, r, m), r * .3, col, name, wrap=True, **k); return P
    P = np.concatenate([[P[0], P[0] + (P[1] - P[0]) * .02], P[1:-1], [P[-1] + (P[-2] - P[-1]) * .02, P[-1]]]); R = np.full(len(P), r); R[0] = R[-1] = r * .25; s.sheet(tube(P, R, m), r * .3, col, name, wrap=True, **k); return P
def ball(s, c, r, col, name='ball', m=16, sy=1, **k):
    t = np.linspace(.03, .97, 11) * math.pi; s.sheet(tube([(c[0], c[1] - r * sy * math.cos(a), c[2]) for a in t], [r * math.sin(a) for a in t], m), .004, col, name, wrap=True, **k)
def rim(s, y, w, d, r=.004, col=INK): s.pen([(-w, y, d), (w, y, d)], r, .5, True, col)
def grain(axis=0, c2='6b3f2a'): return wood(axis, c2)
# ------------------------------------------------------------------ empty wall shelves
def bracket(s, x, y, L, H, t, col, name, **k):
    """A sawn wooden bracket: flat along the wall and the board, a sweeping curve between."""
    a = np.linspace(0, math.pi / 2, 14); q = [(y, .004), (y, L)] + [(y - .022, L)] + [(y - H + (H - .03) * math.sin(b), L - .008 - (L - .045) * math.cos(b - 0) ** 1 * 1.0) if 0 else (y - .026 - (H - .05) * (1 - math.cos(b)) ** 1.0, L - .012 - (L - .050) * math.sin(b)) for b in a] + [(y - H, .038), (y - H - .012, .020), (y - H, .004)]
    s.part(name, lambda p: prism((p[..., 1], p[..., 2]), p[..., 0] - x, q, t, .004), col, fine=.011, hard=False, **k)
@prop
def shelf_e_wood():
    s = Prop('shelf_e_wood', .024, 1024, .9, .035); w = .47
    X = np.linspace(w, -w, 26); out = np.concatenate([[(x, .118 + .008 * math.sin(x * 9 + 1) + .005 * math.sin(x * 23)) for x in X], [(-w - .006, y) for y in (.06, 0, -.06)], [(x, -.118) for x in X[::-1]], [(w + .006, y) for y in (-.06, 0, .06)]])
    out[:, 1] *= -1; out = out[::-1]                                # FLAT turns local +y into -z, so the wavy living edge faces the room
    def fn(P, N, c):
        x, z = P[:, 0], P[:, 2]; k = np.hypot((x + .20) / 2.6, z - .13); q = np.sin((z + .030 * np.sin(x * 5) + .05 * np.exp(-((x - .16) / .09) ** 2) * np.sign(z - .12)) * 150); c = mixc(c, hx('7a4a2b'), .60 * ss(.72, .95, q)); c = mixc(c, hx('6b3f2a'), .9 * ss(.022, .014, np.hypot((x - .16) / 1.5, z - .12)) * (N[:, 1] > .5)); end = np.abs(N[:, 0]) > .7
        c = np.where(end[:, None], mixc(hx('dba869') + 0 * P, hx('7a4a2b'), .7 * (np.sin(np.hypot(P[:, 1] + .06, z - .12) * 420) > .3)), c); return mixc(c, hx('7b4f33'), .70 * ss(.35, .8, N[:, 2]) * ss(-.2, .5, np.sin(P[:, 1] * 260 + 2.5 * np.sin(x * 31))))
    s.loft(out, bev(.024, .010), 'c98f55', (0, 0, .122), FLAT, 'board', fn=lambda P, N, c: fn(P @ FLAT.T + [0, 0, .122], N @ FLAT.T, c), flow=(1, 0, 0))
    for i, x in enumerate((-.29, .29)):
        bracket(s, x, -.022, .175, .165, .018, '8a5a33', 'br%d' % i, fn=wood(1)); ball(s, (x, -.158, .040), .011, BRASS, 'sc%d' % i, gloss=.8)
    return s
def crate2(s, c, w, h, d, col, t=.009):
    """The same crate from exact slats: straight edges, clean square holes, a flat floor."""
    x0, y0, z0 = c; lo = hx(col) * .82; k = dict(gloss=.25, r=.004)
    block(s, (x0, y0 - h + t, z0), w, d, t, col, 'fl', r=.005, gloss=.25, R=FLAT, corner=.012, fn=lambda P, N, q: mixc(q, lo, .8 * (N[:, 1] > .5) * np.maximum(ss(.05, .03, np.abs(np.mod(P[:, 0] / .09, 1) - .5)), ss(.05, .03, np.abs(np.mod(P[:, 2] / .06, 1) - .5)))))
    block(s, (x0, y0, z0 - d + t), w - .004, h - .006, t, col, 'bk', fn=lambda P, N, q: mixc(mixc(q, lo, .9 * (np.abs(np.mod(P[:, 0] / .09, 1) - .5) < .33) * (np.abs(np.mod((P[:, 1] - y0) / .083 + .5, 1) - .5) < .33)), INK, .7 * ss(.028, .015, np.maximum(np.abs(np.mod(P[:, 0] / .09, 1) - .5) * 1.08 - .355, np.abs(np.mod((P[:, 1] - y0) / .083 + .5, 1) - .5) - .33).__abs__())), **k)
    for x in (1, -1):
        for i in range(4): block(s, (x0 + x * (w - t), y0 - h + .030 + i * (2 * h - .060) / 3, z0), d, .024 if i in (0, 3) else .012, t, col, 'sl%d' % i, R=ry(math.pi / 2), **k)
        for i in range(5): block(s, (x0 + x * (w - t), y0, z0 - d + .012 + i * (2 * d - .024) / 4), .012 if i % 4 else .015, h, t + .0012, col, 'up%d' % i, R=ry(math.pi / 2), **k)
    return s
@prop
def shelf_e_skate():
    """A milk crate on the wall with a skate deck screwed on for a lid."""
    s = Prop('shelf_e_skate', .024, 1024, .8, .035); crate2(s, (0, -.172, .125), .36, .166, .120, '3f8f9a')
    cap = [(.36 + .118 * math.cos(a), .118 * math.sin(a)) for a in np.linspace(-math.pi / 2, math.pi / 2, 17)]; top = [(x, .118) for x in np.linspace(.36, -.36, 14)[1:-1]]; O = np.array(cap + top); O = np.concatenate([O, -O])
    def ply(P, N, c):
        side = np.abs(N[:, 2]) < .55; g = .5 + .5 * np.sin(P[:, 0] * 260 + 3 * np.sin(P[:, 1] * 190)); a = mixc(hx('302c38') + 0 * P, hx('4a4456'), .5 * (g > .8)); b = mixc(hx('e8b36a') + 0 * P, hx('c8503f'), 1. * (np.abs(P[:, 2]) < .004)); u = mixc(hx('e2683c') + 0 * P, hx('ffd15c'), star2(P[:, 0], P[:, 1], .09)); return np.where(side[:, None], b, np.where((N[:, 2] > 0)[:, None], a, u))
    s.loft(O, bev(.013, .005), 'e8b36a', (0, .008, .128), FLAT, 'deck', fn=ply); Pm = s.sheets[-1]['mesh'][0]; Pm[:, 1] += .42 * np.clip(np.abs(Pm[:, 0]) - .375, 0, 1) ** 1.35
    for i, (x, z) in enumerate([(x + a, z) for x in (-.25, .25) for a in (-.03, .03) for z in (.105, .150)]): ball(s, (x, .021, z), .009, 'd8dce6', 'b%d' % i, 10, .45, gloss=.8, ink=.6)
    s.sheet(np.array([[(x, y, .0235) for y in (-.050, -.078, -.106)] for x in np.linspace(-.085, .085, 9)])[:, ::-1], .004, 'f4ead2', 'stk', fn=lambda P, N, c, st: mixc(mixc(c, hx('c8503f'), ss(.010, .008, np.abs(np.abs(P[:, 1] + .078) - .020))), INK, .95 * (np.abs(P[:, 1] + .078 - .010 * (np.abs(np.mod(P[:, 0] / .030, 1) - .5) * 4 - 1)) < .0045) * (np.abs(P[:, 0]) < .062)))
    return s
def scroll(c, r, a0, turns, sgn=1, x=0, n=26, k=.75):
    """Points of an iron curl in the wall's plane."""
    return [(c[0] + sgn * r * (1 - k * t) * math.cos(a0 + turns * 2 * math.pi * t), c[1] + r * (1 - k * t) * math.sin(a0 + turns * 2 * math.pi * t), c[2]) for t in np.linspace(0, 1, n)]
def gothic(w, y0, h, n=15):
    """A pointed arch from (-w, y0) over the tip at y0 + h to (w, y0)."""
    R = (w * w + h * h) / (2 * w); a1 = math.asin(h / R); L = [(w - R + R * math.cos(a), y0 + R * math.sin(a)) for a in np.linspace(0, a1, n)]; return [(-x, y) for x, y in L] + [(x, y) for x, y in L[::-1][1:]]
def ogee(w, y0, h, n=33): X = np.linspace(-1, 1, n); return [(w * x, y0 + h * (.68 * math.sqrt(max(0, 1 - x * x)) + .32 * (1 - abs(x)) ** 2.2)) for x in np.sign(X) * np.sin(np.abs(X) * math.pi / 2) ** .9]
@prop
def shelf_e_goth():
    s = Prop('shelf_e_goth', .024, 1024, .9, .035); w = .385; oak = '5a3a34'
    for i, y in enumerate((0., .335)):
        block(s, (0, y, .118), w - .012, .108, .016, oak, 'bd%d' % i, .006, FLAT, fn=wood(0, '2c1c22'), corner=.012)
        for q in np.linspace(-.30, .30, 6): ball(s, (q, y - .001, .228), .0075, 'b9a06a', 'st', 10, gloss=.6, ink=.5)
    for x in (1, -1):
        bar(s, [(x * w, -.16, .016), (x * w, .10, .016), (x * w, .34, .016), (x * w, .42, .016)], .013, IRON, 'post%d' % x, gloss=.35); ball(s, (x * w, -.172, .016), .022, IRON, 'kn', gloss=.5)
        for y in (0., .335): bar(s, [(x * w, y - .020, .010), (x * w, y - .021, .12), (x * w, y - .018, .222)], .010, IRON, 'arm', gloss=.35); bar(s, [(x * w, y - .135, .014), (x * w, y - .125, .070), (x * w, y - .085, .150), (x * w, y - .028, .205)], .0085, IRON, 'str', n=12, gloss=.35); ball(s, (x * w, y - .018, .228), .015, IRON, 'kn2', gloss=.5)
        bar(s, scroll((x * .275, .455, .016), .062, -math.pi / 2, 1.35, x), .0075, IRON, 'scr', 8, gloss=.35)
        bar(s, scroll((x * .115, .470, .016), .050, -math.pi / 2, 1.3, -x), .0070, IRON, 'scr2', 8, gloss=.35)
    bar(s, [(x, y, .016) for x, y in ogee(w, .42, .44)], .013, IRON, 'arch', 10, gloss=.35); bar(s, [(x, y, .016) for x, y in ogee(.175, .39, .285, 25)], .009, IRON, 'arch2', 9, gloss=.35)
    bar(s, [(-w, .395, .016), (0, .395, .016), (w, .395, .016)], .010, IRON, 'rail', gloss=.35); ball(s, (0, .880, .018), .026, IRON, 'fin', sy=1.5, gloss=.5)
    s.sheet(tube([(0, .738, .014), (0, .738, .016), (0, .738, .030), (0, .738, .034)], [.006, .036, .034, .006], 20), .003, '8d2a42', 'rose', wrap=True, gloss=.7, fn=lambda P, N, c, st: mixc(c, hx('f0a0a8'), .9 * ss(.010, .007, np.hypot(P[:, 0] + .012, P[:, 1] - .750)))); return s
@prop
def shelf_e_cute():
    s = Prop('shelf_e_cute', .024, 1024, .9, .035); w = .45; block(s, (0, 0, .118), w, .115, .017, 'fff6ea', 'board', .012, FLAT, corner=.04, fn=lambda P, N, c: mixc(c, hx('f3b9c0'), .0 * P[:, 0]))
    n = 8; X = np.linspace(-w + .015, w - .015, n * 12 + 1); G = np.zeros((len(X), 7, 3))
    for i, x in enumerate(X):
        L = .036 + .046 * abs(math.sin(math.pi * i / 12)) ** .7
        for j in range(7): G[i, j] = (x, -.012 - L * j / 6, .226)
    def fr(P, N, c, st): u = np.mod((P[:, 0] + w - .015) / ((2 * w - .03) / n), 1) - .5; q = (2 * w - .03) / n; c = mixc(c, hx('ffffff'), ss(.86, .89, st[:, 1])); c = mixc(c, INK, .75 * ss(.022, .010, np.abs(st[:, 1] - .86))); return mixc(c, hx('fff6ea'), heart2(u * q, P[:, 1] + .046, .019))
    s.sheet(G[:, ::-1], .014, 'f3a9b6', 'skirt', fn=lambda P, N, c, st: fr(P, N, c, np.stack([st[:, 0], 1 - st[:, 1]], 1)))
    for x in (1, -1):
        G = np.zeros((25, 7, 3))
        for i, z in enumerate(np.linspace(.010, .220, 25)):
            for j in range(7): G[i, j] = (x * (w - .012), -.012 - (.036 + .040 * abs(math.sin(math.pi * i / 12))) * j / 6, z)
        s.sheet(G if x < 0 else G[:, ::-1], .012, 'f3a9b6', 'side')
        s.part('hb%d' % x, lambda p, x=x: prism((p[..., 2], p[..., 1]), p[..., 0] - x * .27, [(.085 + a * .9, -.105 + b) for a, b in heart(.100)], .014, .006), 'fff6ea', fine=.011, hard=False, fn=lambda P, N, c: mixc(c, hx('ee8fa0'), ss(.004, 0, heart_d(P[:, 2] - .085, P[:, 1] + .105, .066)))); s.part('hw%d' % x, lambda p, x=x: box(p, (x * .27, -.09, .010), (.016, .085, .010), .005), 'fff6ea', fine=.011, hard=False)
    return s
def heart_d(x, y, r): return prism((x.astype(F), y.astype(F)), 0 * x.astype(F), heart(r), 1)
@prop
def shelf_e_y2k():
    s = Prop('shelf_e_y2k', .024, 1024, .9, .035); w = .42; ch = 'c9d0de'
    ir = lambda P, N, c: mixc(mixc(mixc(hx('bfe4ff') + 0 * P, hx('d9b8ff'), ss(-.2, .9, np.sin(P[:, 0] * 8 + P[:, 2] * 6))), hx('ffc4e6'), .8 * ss(.3, 1, np.sin(P[:, 0] * 7 - P[:, 2] * 9 + 2))), hx('ffffff'), .8 * (np.abs(np.mod(P[:, 0] + P[:, 2] * .6, .42) - .10) < .014) + .8 * (np.abs(np.mod(P[:, 0] + P[:, 2] * .6, .42) - .145) < .005))
    for i, y in enumerate((0., .335)): block(s, (0, y, .118), w, .102, .013, 'cfe0ff', 'sh%d' % i, .008, FLAT, fn=ir, gloss=.6, corner=.045)
    for x in (1, -1):
        a = rrect(.112, .270, .108, 8); L = [(x * (w - .035), .165 + q[1], .126 + q[0]) for q in a] ; L = L + L[:1]; s.sheet(tube(L, .0125, 10), .004, ch, 'loop%d' % x, wrap=True, gloss=.95, fn=chrome)
        for y in (0., .335):
            for z in (.016, .236): ball(s, (x * (w - .035), y, z), .021, ch, 'kn', 14, gloss=.95, fn=chrome)
    for sx, sy, r, c in ((0, .075, .050, 'ff9fd8'), ): pass
    s.loft(even(np.array(star(4, .066, .020)), 48), bev(.008, .004), 'ff9fd8', (0, .468, .012), None, 'star', gloss=.8, fn=lambda P, N, c: mixc(c, hx('ffffff'), star2(P[:, 0], P[:, 1], .030, 4, .25))); return s
def chrome(P, N, c, st=None): y = N[:, 1]; c = mixc(hx('dfe5f0') + 0 * P, hx('7f89a8'), ss(.05, -.15, y) * ss(-.75, -.5, y)); return mixc(c, hx('ffffff'), ss(.35, .5, y) * ss(.85, .7, y))
# ------------------------------------------------------------------ standing cases
GL = dict(w=.41, d=.185, y0=.115, y1=1.315)
@prop
def case_glass():
    """Only the frame, the glass shelves and the lights; the panes are drawn live (src/live.gd)."""
    s = Prop('case_glass', .026, 1024, .85, .035); w, d = GL['w'], GL['d']; wh = 'eceef6'
    block(s, (0, .055, 0), w + .020, d + .020, .055, wh, 'base', .016, FLAT, corner=.03, fn=lambda P, N, c: mixc(c, hx('b9a4ff'), 1. * (np.abs(P[:, 1] - .032) < .008) * (np.abs(N[:, 1]) < .5))); block(s, (0, 1.345, 0), w + .020, d + .020, .030, wh, 'cap', .014, FLAT, corner=.03)
    block(s, (0, .715, -d + .004), w - .012, .600, .006, 'dfd2ff', 'back', .003, fn=lambda P, N, c: mixc(mixc(c, hx('bfe4ff'), ss(1.3, .1, P[:, 1])), hx('ffffff'), .75 * sum(star2(P[:, 0] - x, P[:, 1] - y, r, 4, .22) for x, y, r in ((-.28, 1.18, .05), (.24, 1.05, .035), (.05, .60, .03), (.30, .48, .05), (-.22, .30, .035), (-.10, .92, .03)))))
    for x in (1, -1):
        for z in (1, -1): rod(s, (x * w, .10, z * d), (x * w, 1.33, z * d), .0135, .0135, 'c9d0de', 'p%d%d' % (x, z), gloss=.95, fn=lambda P, N, c, st: mixc(mixc(c, hx('7f89a8'), 1. * (N[:, 0] > .55)), hx('ffffff'), 1. * (np.abs(N[:, 0] + .25) < .22)))
    for i, y in enumerate((.415, .715, 1.015)):
        block(s, (0, y - .008, 0), w - .006, d - .008, .008, 'd3f0f2', 'sh%d' % i, .004, FLAT, gloss=.6, fn=lambda P, N, c: mixc(mixc(c, hx('5fb8b4'), .85 * (np.abs(N[:, 1]) < .5)), hx('ffffff'), .8 * (N[:, 1] > .5) * ((np.abs(np.mod(P[:, 0] + P[:, 2] * .8, .40) - .1) < .025) + (np.abs(np.mod(P[:, 0] + P[:, 2] * .8, .40) - .16) < .007))))
        for x in (1, -1):
            for z in (1, -1): ball(s, (x * (w - .004), y - .012, z * (d - .006)), .017, 'c9d0de', 'cl', 10, gloss=.9, ink=.6)
    s.sheet(tube([(-w + .05, 1.306, d - .030), (-w + .06, 1.306, d - .030), (w - .06, 1.306, d - .030), (w - .05, 1.306, d - .030)], [.003, .011, .011, .003], 9), .003, 'fdf6ff', 'led', wrap=True, glow=1); bar(s, [(-.045, .66, d + .016), (-.045, .72, d + .022), (-.045, .78, d + .016)], .008, 'ff9fd8', 'hd', n=8, gloss=.8); return s
@prop
def case_wood():
    s = Prop('case_wood', .028, 1024, .9, .04); w = .43; c1 = 'c98f55'; yy = (.075, .405, .735)
    block(s, (0, .56, -.150), w - .010, .500, .010, 'a9713f', 'back', .004, flow=(0, 1, 0), fn=lambda P, N, c: mixc(mixc(wood(1)(P, N, c), hx('8a5a33'), .35 * (np.mod(np.floor((P[:, 0] + 3) / .105), 2) == 0)), INK, .8 * ss(.0035, .002, np.abs(np.mod(P[:, 0] + .0525, .105) - .0525))))
    for x in (1, -1):
        block(s, (x * w, .565, 0), .022, .520, .165, c1, 'side%d' % x, .008, fn=wood(1), flow=(0, 1, 0))
        block(s, (x * w, .565, .166), .026, .500, .006, 'dba869', 'st%d' % x, .004, fn=wood(1), flow=(0, 1, 0))
        for z in (1, -1): s.sheet(turn(x * (w - .025), z * .125, [(0, .004), (0, .022), (.012, .030), (.034, .036), (.052, .024), (.062, .034), (.066, .004)], 18), .004, '8a5a33', 'ft%d%d' % (x, z), wrap=True)
    for i, y in enumerate(yy): block(s, (0, y - .016, .004), w - .020, .156, .016, c1, 'sh%d' % i, .006, FLAT, fn=wood(0)); block(s, (0, y - .016, .163), w - .022, .017, .005, 'dba869', 'ed%d' % i, .003, fn=wood(0))
    block(s, (0, 1.083, .010), w + .048, .195, .020, 'dba869', 'top', .012, FLAT, fn=wood(0), corner=.025); block(s, (0, 1.047, .006), w + .032, .180, .016, OAK2, 'corn', .010, FLAT, fn=wood(0), corner=.02)
    X = np.linspace(-w + .024, w - .024, 41); O = np.concatenate([[(x, 1.034) for x in X[::-1][::4]], [(x, 1.034 - .024 - .030 * (abs(x) / w) ** 4 - .010 * math.cos(x * 22)) for x in X]]); s.sheet(np.array([[(x, 1.034, .160), (x, 1.034 - (.026 + .034 * (abs(x) / w) ** 3 + .006 * math.cos(x * 30)) * .5, .160), (x, 1.034 - (.026 + .034 * (abs(x) / w) ** 3 + .006 * math.cos(x * 30)), .160)] for x in X])[::-1], .012, 'dba869', 'apron', fn=lambda P, N, c, st: wood(0)(P, N, c)); return s
@prop
def case_goth():
    s = Prop('case_goth', .028, 1024, .9, .04); w = .43; ok, dk, ed = '4e333c', '2f1f2a', '6e4a4a'; yy = (.095, .425, .755)
    arch = lambda k, y0, h: np.array([(k, .0)] + [(x, y) for x, y in gothic(k, y0, h, 14)[::-1]] + [(-k, .0)])
    O = even(arch(w, .98, .42), 120)[::1]; O = O if sum(O[:, 0] * np.roll(O[:, 1], -1) - O[:, 1] * np.roll(O[:, 0], -1)) > 0 else O[::-1]
    def bk(P, N, c):
        x, y = P[:, 0], P[:, 1]; c = mixc(hx('5b2440') + 0 * P, hx('7a3352'), .8 * (np.abs(np.mod((x + .5 * np.floor(np.mod(y / .11, 2)) * .1) / .10, 1) - .5) < .05 + .20 * np.abs(np.sin(y / .11 * np.pi)) ** 3)); c = mixc(c, hx('b98a4a'), .7 * star2(np.mod(x + .05, .10) - .05, np.mod(y, .11) - .055, .020, 4, .35)); return c
    s.loft(O, bev(.010, .003), '5b2440', (0, .04, -.150), None, 'back', fn=lambda P, N, c: bk(P, N, c))
    A = [(x, y + .04) for x, y in arch(w, .98, .42)[1:-1]]
    s.part('arch', lambda p: smax(np.abs(prism((p[..., 0], p[..., 1]), p[..., 2], [(w, -.3)] + A + [(-w, -.3)], .165, .004)) * 1. - .0, 0 * p[..., 0] - 1, .01) - .02 if 0 else np.maximum(np.maximum(prism((p[..., 0], p[..., 1]), p[..., 2], [(w + .022, .05)] + [(x * (1 + .022 / w), y + .024 * (y - .98) / .42) for x, y in A] + [(-w - .022, .05)], .165, .006), -prism((p[..., 0], p[..., 1]), p[..., 2] - .02, [(w - .022, -.1)] + [(x * (1 - .022 / w), y - .030 * (y - .98) / .42) for x, y in A] + [(-w + .022, -.1)], .6, 0)), -9), ok, fn=wood(1, '241620'), flow=(0, 1, 0), fine=.021)
    for i, y in enumerate(yy): block(s, (0, y - .016, .002), w - .018, .158, .016, ok, 'sh%d' % i, .005, FLAT, fn=wood(0, '241620')); block(s, (0, y - .016, .163), w - .022, .016, .006, ed, 'ed%d' % i, .003, fn=lambda P, N, c, y=y: mixc(c, hx('b98a4a'), star2(np.mod(P[:, 0] + .035, .07) - .035, P[:, 1] - y + .016, .012, 4, .4)))
    block(s, (0, .036, .006), w + .050, .186, .036, dk, 'foot', .012, FLAT, corner=.015, fn=wood(0, '1a1018'))
    for x in (1, -1):
        s.sheet(turn(x * (w + .012), .165, [(.070, .004), (.070, .034), (.100, .034), (.115, .022), (.90, .020), (.915, .034), (.945, .034), (.960, .024), (1.02, .024), (1.03, .036), (1.05, .036), (1.17, .004)], 14, 3), .004, ed, 'col%d' % x, wrap=True, fn=lambda P, N, c, st: mixc(c, hx('b98a4a'), 1. * ((np.abs(P[:, 1] - .93) < .008) + (np.abs(P[:, 1] - .085) < .008))))
        ball(s, (x * (w + .012), 1.185, .165), .018, 'b98a4a', 'fin', gloss=.7)
    s.sheet(tube(curve([(x, y, .160) for x, y in [(w, .97)] + A + [(-w, .97)]], 48), .027, 10), .005, ed, 'arm', wrap=True, fn=lambda P, N, c, st: mixc(wood(0, '3a2428')(P, N, c), hx('b98a4a'), .9 * (np.abs(st[:, 0] - .25) < .035)))
    bar(s, [(x, y, .150) for x, y in gothic(.200, .985, .235, 11)], .010, ed, 'tr1'); 
    for x in (1, -1): bar(s, [(x * .200, .985, .150), (x * .270, 1.09, .150), (x * .345, 1.135, .150)], .009, ed, 'tr2', n=10)
    r = circ(.062, 33); r = np.concatenate([r[:-1], r[:1]]); s.sheet(tube([(a, 1.265 + b, .150) for a, b in r], .010, 9), .003, ed, 'rosew', wrap=True)
    def glassrose(P, N, c, st):
        x, y = P[:, 0], P[:, 1] - 1.265; q = np.hypot(x, y); a = np.arctan2(y, x); c = np.where((np.mod(a / math.pi * 4 + .5, 2) < 1)[:, None], hx('d8485f'), hx('8a58b4')); c = mixc(c, hx('ffd27a'), ss(.017, .015, q)); return mixc(c, INK, .95 * np.maximum((np.abs(np.mod(a / math.pi * 4 + .5, 1) - .5) > .5 - .05 / np.maximum(q, .02) * .03) * (q > .016), ss(.0025, .0015, np.abs(q - .0165))))
    s.sheet(turn(0, 0, [(.056, 0), (.050, .006), (.025, .010), (.001, .011)], 20, 3) if 0 else tube([(0, 1.265, z) for z in (.138, .150, .156, .158)], [.058, .056, .034, .001], 22), .003, 'd8485f', 'gem', wrap=True, gloss=.8, fn=glassrose)
    ball(s, (0, 1.485, .0), .026, 'b98a4a', 'tip', sy=1.5, gloss=.7); return s
WY = (.036, .356, .676, .996, 1.316)                               # tops of the wavy shelf's five levels
@prop
def shelf_wave():
    """One white ribbon that snakes from the floor to the top: five flat levels, four round bends."""
    s = Prop('shelf_wave', .030, 1024, 1, .06); th = .036; X = .32; pts = [(-.475, WY[0] - th / 2)]; R = .16
    for i, y in enumerate(WY):
        y -= th / 2; d = 1 if i % 2 == 0 else -1
        for x in np.linspace(-X, X, 13): pts.append((d * x, y))
        if i < 4:
            for a in np.linspace(-math.pi / 2, math.pi / 2, 19)[1:-1]: c, q = math.cos(a), math.sin(a); pts.append((d * (X + .185 * c ** .85), y + R + R * math.copysign(abs(q) ** .95, q)))
    pts.append((.475, WY[4] - th / 2)); P = np.array(pts); D = np.linspace(-.150, .150, 9); G = np.array([[(x, y, z) for z in D] for x, y in P])
    def fn(P, N, c, st):
        e = np.minimum(st[:, 1], 1 - st[:, 1]) * .30; up = N[:, 1]; c = mixc(c, hx('dcd8ee'), .8 * ss(.1, -.6, up)); c = mixc(c, hx('f1e3e6'), .5 * ss(.6, 0, np.abs(up))); return mixc(c, INK, .8 * ss(.0045, .0025, np.abs(e - .010)) * (.55 + .45 * np.sin(P[:, 0] * 14 + P[:, 1] * 9) > .2))
    s.sheet(G[:, ::-1], th, 'fdfaf3', 'ribbon', fn=fn, gloss=.25, ao=lambda st: np.ones(len(st))); return s
# ------------------------------------------------------------------ cosy seats
def folds(P, cen, n, seed, r0=.10, r1=.60, dy=0.):
    """Creases running out from a middle: 0 in the crease, about 1 between; each one starts and ends where it likes."""
    r = np.random.default_rng(seed); x, z = P[..., 0] - cen[0], P[..., 2] - cen[1]; a = np.arctan2(x, z); q = np.hypot(x, z); o = np.full(a.shape, 9.)
    for i in range(n):
        b = (i + r.uniform(-.3, .3)) * 2 * math.pi / n; k0, k1 = r0 + r.uniform(0, .5) * (r1 - r0), r1 * r.uniform(.8, 1.15); w = r.uniform(-.35, .35); d = np.abs(np.mod(a - b - w * (q - r0) + math.pi, 2 * math.pi) - math.pi) * np.maximum(q, .05); o = np.minimum(o, d + 2. * np.maximum(0, k0 - q) + 2. * np.maximum(0, q - k1))
    return o
def pillow(s, c, r, R, col, name, fn=None, k=.012):
    """A plump square throw pillow with pinched corners."""
    def f(p):
        q = tilt(p, c, R); u, w = np.abs(q[..., 0]) / r[0], np.abs(q[..., 1]) / r[1]; e = np.clip(1 - np.maximum(u, w) ** 2.4, 0, 1); pin = 1 + .10 * np.minimum(np.minimum(u, w), 1) ** 3; return np.maximum(np.abs(q[..., 2]) - r[2] * (e ** .55 + .06), np.maximum(np.abs(q[..., 0]) - r[0] * pin, np.abs(q[..., 1]) - r[1] * pin)) * .55
    s.part(name, f, col, k=k, hard=False, fine=.016, flow=(1, .2, 0), fn=None if fn is None else lambda P, N, c_: fn((P - np.array(c)) @ np.asarray(R), N, c_)); return s
def linen(P, N, c, a=.10): return c * (1 - a * ((np.sin(P[:, 0] * 420 + P[:, 2] * 60) > .75) * .5 + (np.sin(P[:, 1] * 420 + P[:, 2] * 200) > .8) * .5))[:, None]
@prop
def beanbag():
    s = Prop('beanbag', .034, 1024, 1.05, .055); s.feature = 9
    def body(p):
        d = smin(ellipsoid(p, (0, .215, .03), (.64, .235, .60)), ellipsoid(p, (0, .46, -.27), (.50, .29, .27), rx(-.18)), .22); d = smin(d, smin(ellipsoid(p, (.46, .34, -.06), (.17, .16, .32)), ellipsoid(p, (-.46, .34, -.06), (.17, .16, .32)), .05), .16)
        d = smax(d, -ellipsoid(p, (0, .52, .13), (.36, .235, .36)), .13); a = np.arctan2(p[..., 0], p[..., 2]); low = np.clip((.30 - p[..., 1]) / .25, 0, 1); q = folds(p, (0, .10), 17, 4, .28, .66); q2 = folds(p, (0, .05), 11, 9, .34, .75)
        d = d + .020 * np.exp(-(q / .028) ** 2) + .014 * np.exp(-(q2 / .022) ** 2) - .012 * np.sin(p[..., 1] * 21 + 3 * np.sin(a * 2.3)) * low * (p[..., 1] > .02); return smax(d, .006 - p[..., 1], .03).astype(F)
    def paint(P, N, c):
        a = np.arctan2(P[:, 0], P[:, 2]); q = np.minimum(folds(P, (0, .10), 17, 4, .28, .66), folds(P, (0, .05), 11, 9, .34, .75)); c = linen(P, N, c); c = mixc(c, hx('d9b99a'), .55 * ss(.055, .010, q)); c = mixc(c, INK, .85 * ss(.0065, .0035, q) * (.5 + .5 * np.sin(P[:, 1] * 17 + a * 7) > .28)); c = mixc(c, hx('fffdf4'), .6 * ss(.6, .95, N[:, 1]))
        se = np.abs(P[:, 1] - .235 - .018 * np.sin(a * 3)); c = mixc(c, INK, .85 * ss(.005, .003, se) * (np.hypot(P[:, 0], P[:, 2]) > .45)); return mixc(c, hx('b98f6e'), .9 * (np.abs(se - .014) < .003) * (np.mod(a * 30, 1) < .55) * (np.hypot(P[:, 0], P[:, 2]) > .45))
    s.part('bag', body, 'f6e8cf', k=.012, hard=False, fn=paint, flow=lambda P, N: np.stack([P[:, 0], P[:, 1] * 0 - .3, P[:, 2]], 1))
    pillow(s, (-.23, .555, -.115), (.185, .165, .075), ry(.35) @ rx(-.55) @ rz(.25), 'd9796a', 'p1', lambda q, N, c: mixc(linen(q, N, c), hx('fbeede'), 1. * (np.abs(np.mod(q[:, 0] / .066 + .5, 1) - .5) < .13)))
    pillow(s, (.24, .535, -.105), (.165, .150, .070), ry(-.40) @ rx(-.55) @ rz(-.35), '6f9a8d', 'p2', lambda q, N, c: mixc(linen(q, N, c), hx('f2d48c'), star2(np.mod(q[:, 0] + .05, .10) - .05, np.mod(q[:, 1] + .05, .10) - .05, .026, 4, .3)))
    s.sheet(tube(curve([(0, .725, -.40), (-.03, .80, -.43), (0, .835, -.44), (.03, .80, -.43), (0, .725, -.41)], 16), .012, 7), .004, 'c89a6c', 'loop', wrap=True); return s
def rattan(P, N, c, st): return mixc(mixc(c, hx('8a5226'), .8 * ss(.10, .04, np.abs(np.mod(st[:, 1] * 9, 1) - .5))), hx('f0cf90'), .6 * ss(.5, .9, N[:, 1]))
@prop
def papasan():
    s = Prop('papasan', .032, 1024, 1.0, .05); s.feature = 9; rt = 'c98a45'; T = rx(.30); C = np.array([0, .50, -.02]); R = .575; loc = lambda q: C + T @ np.array(q, float); ringp = lambda r, y, n=40, f=lambda q: q: [f((r * math.sin(a), y, r * math.cos(a))) for a in np.linspace(0, 2 * math.pi, n)]
    for r, y in ((.40, .030), (.415, .062)): s.sheet(tube(ringp(r, y), .021, 9), .006, rt, 'base', wrap=True, fn=rattan)
    up = lambda q: np.array(q) + np.array([0, .245 + .28 * -q[2] * .6, 0]); s.sheet(tube(ringp(.315, .03, 36, up), .019, 9), .006, rt, 'mid', wrap=True, fn=rattan)
    for i in range(8):
        a, b = i * math.pi / 4 + .2, (i + (1 if i % 2 else -1) * 1.15) * math.pi / 4 + .2; q = (.315 * math.sin(b), .03, .315 * math.cos(b)); bar(s, [(.405 * math.sin(a), .045, .405 * math.cos(a)), tuple(np.array([(.405 * math.sin(a) + q[0]) * .44, .16, (.405 * math.cos(a) + q[2]) * .44])), tuple(up(q))], .0165, rt, 'leg', 8, 9, fn=rattan)
    for r, y in ((R, .105), (R + .008, .070)): s.sheet(tube(ringp(r, y, 48, loc), .023, 9), .007, rt, 'rim', wrap=True, fn=rattan)
    for i in range(14): a = i * math.pi / 7; bar(s, [loc((math.sin(a) * R * k, -.115 + .20 * k ** 2.6, math.cos(a) * R * k)) for k in (.30, .5, .7, .86, 1.0)], .012, rt, 'rib', 7, fn=rattan)
    for i in range(12): a = (i + .5) * math.pi / 6; o = loc((math.sin(a) * (R + .004), .088, math.cos(a) * (R + .004))); t_ = T @ np.array([math.cos(a), 0, -math.sin(a)]); s.sheet(tube([o - t_ * .030, o - t_ * .029, o + t_ * .029, o + t_ * .030], [.02, .038, .038, .02], 10), .006, 'e3b06a', 'wrap', wrap=True, fn=lambda P, N, c, st: mixc(c, hx('8a5226'), .85 * (np.abs(np.mod(st[:, 1] * 7, 1) - .5) < .14)))
    tuft = [(0., 0.)] + [(.205 * math.sin(a), .205 * math.cos(a)) for a in np.arange(6) * math.pi / 3 + .3] + [(.395 * math.sin(a), .395 * math.cos(a)) for a in np.arange(11) * math.pi * 2 / 11]
    def lines(q):
        x, z = q[..., 0], q[..., 2]; r = np.hypot(x, z); a = np.arctan2(x, z); d6 = np.abs(np.mod((a - .3) / (math.pi / 3) + .5, 1) - .5) * math.pi / 3 * r; d11 = np.abs(np.mod(a / (math.pi * 2 / 11) + .5, 1) - .5) * math.pi * 2 / 11 * r
        return np.where(r < .205, d6, np.where(r < .395, np.minimum(d11 * 1.3, np.abs(r - .205) * 1.6), np.minimum(d11, np.abs(r - .395) * 1.6)))
    def cush(p):
        q = tilt(p, C, T); r = np.hypot(q[..., 0], q[..., 2]); y0 = -.040 + .215 * np.clip(r / .56, 0, 1.2) ** 2.3; th = .070 + .010 * np.sin(np.clip(r / .56, 0, 1) * 6); d = np.maximum((np.abs(q[..., 1] - y0) - th) * .80, 0 * r - 9); d = smax(d, r - .585, .10); g = np.zeros_like(r)
        for x, z in tuft: g = np.maximum(g, np.exp(-((q[..., 0] - x) ** 2 + (q[..., 2] - z) ** 2) / .0020))
        return (d + (.036 * g + .017 * np.exp(-(lines(q) / .024) ** 2)) * (q[..., 1] > y0)).astype(F)
    def cp(P, N, c):
        q = (P - C) @ T; top = (N @ T)[:, 1] > .1; e = lines(q); c = linen(P, N, c, .07); c = mixc(c, hx('dcb793'), .55 * ss(.045, .008, e) * top); c = mixc(c, INK, .75 * ss(.0055, .003, e) * top * (np.sin(q[:, 0] * 31 + q[:, 2] * 23) > -.55)); r = np.hypot(q[:, 0], q[:, 2])
        for x, z in tuft: c = mixc(c, hx('b9835a'), top * ss(.019, .016, np.hypot(q[:, 0] - x, q[:, 2] - z))); c = mixc(c, INK, .9 * top * ss(.004, .002, np.abs(np.hypot(q[:, 0] - x, q[:, 2] - z) - .019)))
        return c
    s.part('cushion', cush, 'fbeeda', k=.01, hard=False, fn=cp)
    m, n = 33, 30; G = np.zeros((m, n, 3)); a0 = math.pi + .62     # the throw: over the back rim, half inside, half hanging
    for i in range(m):
        k = i / (m - 1) * 2 - 1
        for j in range(n):
            t = j / (n - 1); w = .205 + .018 * math.sin(t * 6); path = [(.27, .118), (.40, .168), (.50, .240), (.585, .275), (.652, .215), (.672, .08), (.678, -.06), (.690, -.20)]; u = t * (len(path) - 1); h = min(int(u), len(path) - 2); f = u - h; a, b = path[max(h - 1, 0)], path[h]; c, d = path[h + 1], path[min(h + 2, len(path) - 1)]
            cr = [.5 * (2 * b[v_] + (c[v_] - a[v_]) * f + (2 * a[v_] - 5 * b[v_] + 4 * c[v_] - d[v_]) * f * f + (3 * b[v_] - a[v_] - 3 * c[v_] + d[v_]) * f ** 3) for v_ in (0, 1)]; ang = a0 + k * w / .56; wav = .014 * math.sin(k * 7 + t * 4) * (.4 + t); sag = -.018 * abs(k) ** 2 * (t > .5)
            G[i, j] = loc(((cr[0] + wav * (t > .45)) * math.sin(ang), cr[1] + .010 * math.sin(k * 6 + 1) + sag, (cr[0] + wav * (t > .45)) * math.cos(ang)))
    def cable(P, N, c, st):
        u, t = st[:, 0], st[:, 1]; q = np.mod(u * 5, 1) - .5; j = np.mod(t * 9, 1); tw = .22 * np.sin(j * 2 * np.pi); c = mixc(c, hx('fff1cf'), .5 * (np.abs(q) < .30)); c = mixc(c, hx('8a4c1e'), .80 * np.maximum(ss(.07, .03, np.abs(q - tw)), ss(.07, .03, np.abs(q + tw)) * (np.abs(tw) > .06))); c = mixc(c, hx('8a4c1e'), .85 * ss(.045, .02, np.abs(np.abs(q) - .36))); rows = np.abs(np.mod(t * 46 + .5 * np.abs(np.mod(u * 5 * 6, 1) - .5), 1) - .5); return mixc(c, hx('9a5a26'), .45 * ss(.16, .06, rows) * (np.abs(q) > .36))
    s.sheet(G, .024, 'e2a63c', 'throw', fn=cable)
    for e, sg in ((0, -1), (n - 1, 1)):
        for i in range(17):
            g = G[int(i * (m - 1) / 16), e]; b = G[int(i * (m - 1) / 16), e - sg * 2]; d = g - b; d /= np.linalg.norm(d); end = g + d * .065 + ([0, -.02, 0] if sg > 0 else [0, .006, 0]); s.sheet(tube(curve([g - d * .01, g + d * .025 + [.004 * math.sin(i * 3), 0, 0], end], 6), [.010, .013, .009, .011, .012, .004], 6), .004, 'f0bd58', 'fr', wrap=True, ink=.5)
    return s
def braid(cell=.055, dark='6e4320', lite='f2d198'):
    """Three-strand plait along the ring at every height."""
    def g(P, N, c, st=None):
        a = np.arctan2(P[:, 0], P[:, 2]) * .30; r = np.hypot(P[:, 0], P[:, 2]); return c
    return g
@prop
def pouf_jute():
    s = Prop('pouf_jute', .020, 1024, 1, .035); s.feature = 9; rows = []; H = .30; n = 6                  # each ring of the plait is its own rope of lozenges
    for i in range(n): y = .027 + i * .0470; rows.append((.235 + .055 * math.sin(math.pi * (i + .55) / n) ** .8, y))
    for i, r in enumerate((.212, .166, .120, .074, .030)): rows.append((r, .2715 + .003 * i))
    s.sheet(turn(0, 0, [(.012, .004), (.012, .215), (.04, .235), (.14, .262), (.24, .235), (.268, .19), (.270, .004)], 32), .004, '9a6a38', 'core', wrap=True)
    for i, (r, y) in enumerate(rows):
        M = max(6, int(round(2 * math.pi * r / .080))); side = i < n; K = M * 6
        for h in range(2):
            L = []; Rr = []
            for q in range(K + 1): a = 2 * math.pi * q / K + i * .4; ph = q / 6 * math.pi + h * math.pi; o, u = .013 * math.sin(ph), .008 * math.cos(ph); rr, yy = (r + u, y + o) if side else (r + o, y + u); L.append((rr * math.sin(a), yy, rr * math.cos(a)))
            s.sheet(tube(L, .0215, 5), .005, ['d9ac68', 'c9985a'][h], 'pl%d%d' % (i, h), wrap=True, ink=.5, fn=lambda P, N, c, st, K=K: mixc(mixc(c, hx('7a4c24'), .55 * (np.sin(st[:, 1] * K * 1.1 + st[:, 0] * 25) > .55)), hx('f6deb0'), .45 * ss(.4, .9, N[:, 1])))
    return s
# ------------------------------------------------------------------ lamps. painted alpha .1 = lit from inside (glow_up 0..1)
def glassy(P, N, c, st, hot='fff6d8', a=.6): return mixc(c, hx(hot), a * ss(.0, .9, N[:, 2] * .7 + N[:, 1] * .4))
def bulb(s, c, r, col='ffe3a0', d=(0, -1, 0), k=1.25):
    d = np.array(d, float); d /= np.linalg.norm(d); c = np.array(c, float); t = np.linspace(0, 1, 11); s.sheet(tube([c + d * r * (q * 2 * k - k) for q in t], [r * max(.06, (.42 if q < .12 else math.sin(math.pi * min(.97, .12 + q * .86)))) for q in t], 14), .003, col, 'bulb', wrap=True, glow=1, fn=lambda P, N, c_, st: mixc(c_, hx('fffdf0'), .85 * ss(.45, .05, np.abs(st[:, 1] - .6)))); return s
def metal(dark='8a5a22', lite='ffe6a0'): return lambda P, N, c, st=None: mixc(mixc(c, hx(dark), .75 * ss(.15, -.35, N[:, 1] + .5 * N[:, 0] * -1)), hx(lite), .85 * ss(.45, .6, N[:, 0] * -.6 + N[:, 1] * .5 + N[:, 2] * .3) * ss(.95, .8, N[:, 0] * -.6 + N[:, 1] * .5 + N[:, 2] * .3))
@prop
def lamp_arch():
    s = Prop('lamp_arch', .026, 1024, .9, .035); bx, tx = -.30, .27; br = 'cf9a3c'
    s.loft(circ(.165, 48), bev(.030, .012), 'efe7e4', (bx, .030, 0), FLAT, 'base', gloss=.4, fn=lambda P, N, c: mixc(mixc(c, hx('b9aeb8'), .8 * ss(.10, .03, np.abs(np.sin(P[:, 0] * 23 + 2.2 * np.sin(P[:, 1] * 17 + P[:, 0] * 9))))), hx('8f8494'), .6 * ss(.05, .015, np.abs(np.sin(P[:, 1] * 19 + 2 * np.sin(P[:, 0] * 25))))))
    s.sheet(turn(bx, 0, [(.055, .004), (.058, .045), (.070, .042), (.084, .024), (.120, .019), (.150, .026), (.160, .016), (.165, .004)], 20), .004, br, 'foot', wrap=True, gloss=.7, fn=metal())
    A = [(bx, .10, 0), (bx, .45, 0), (bx, .80, 0), (bx + .012, 1.02, 0), (bx + .085, 1.215, 0), (bx + .235, 1.325, 0), (bx + .40, 1.315, 0), (tx - .040, 1.245, 0), (tx, 1.155, 0)]; bar(s, A, .0125, br, 'arm', 12, 60, gloss=.7, fn=metal())
    for y in (.52, .98): ball(s, (bx + (.006 if y > .9 else 0), y, 0), .021, br, 'jt', sy=.8, gloss=.8, fn=metal())
    s.sheet(tube([(bx + .018, .50, 0), (bx + .019, .50, 0), (bx + .055, .505, 0), (bx + .056, .505, 0)], [.004, .014, .014, .004], 10), .003, '8d2a42', 'knob', wrap=True, gloss=.7)
    D = [(1.158, .004), (1.158, .022), (1.128, .026), (1.122, .034), (1.100, .092), (1.055, .148), (.990, .176), (.978, .182), (.974, .174)]; s.sheet(turn(tx, 0, D[::-1], 40, 5), .004, br, 'dome', wrap=True, gloss=.8, fn=metal())
    s.sheet(turn(tx, 0, [(.977, .173), (.992, .168), (1.052, .140), (1.095, .086), (1.112, .004)], 36, 4), .003, 'fff0c8', 'inner', wrap=True, glow=1, fn=lambda P, N, c, st: mixc(c, hx('ffc460'), ss(1.02, .975, P[:, 1])))
    bulb(s, (tx, 1.035, 0), .046); bar(s, [(tx + .10, .985, .11), (tx + .102, .90, .112), (tx + .10, .84, .11)], .0028, 'e9c779', 'pull', 6, ink=.5); ball(s, (tx + .10, .83, .11), .012, '8d2a42', 'pull', 10, gloss=.6); return s
@prop
def lamp_cloud():
    s = Prop('lamp_cloud', .020, 1024, .85, .03); s.feature = 9
    block(s, (0, .016, 0), .098, .098, .016, 'b27a44', 'ply', .008, FLAT, fn=wood(0), corner=.024); block(s, (0, .037, 0), .080, .080, .006, 'e8d3b0', 'plate', .004, FLAT, corner=.02)
    g = .064
    for i in range(3):
        for j in range(3):
            for k in range(3):
                if (i, j, k) == (1, 1, 1): continue
                o = np.array([(i - 1) * g, .080 + j * g, (k - 1) * g]); t = np.linspace(.02, .98, 11) * math.pi; s.sheet(tube([o - [0, .0385 * math.cos(a), 0] for a in t], [.0385 * math.sin(a) for a in t], 18), .003, 'fff0dc', 'b', wrap=True, glow=1, ink=.8, fn=lambda P, N, c, st, o=o: mixc(mixc(mixc(c, hx('ffd3b4'), .75 * ss(.15, -.75, N[:, 1] + .3 * N[:, 0])), hx('ffb9a8'), .45 * ss(.45, .80, 1 - np.abs(((P - o) / .0385) @ np.array([.42, .33, .84])))), hx('ffffff'), .95 * ss(.93, .955, N @ np.array([-.45, .62, .64]))))
    bar(s, [(.06, .012, -.095), (.12, .008, -.12), (.17, .007, -.09), (.215, .007, -.115)], .0055, 'f3ead8', 'cord', 7, 16, ink=.6); return s
@prop
def lamp_mushroom():
    s = Prop('lamp_mushroom', .020, 1024, .9, .03); s.feature = 9; n = 18
    def rib(G, a=.045, k=n):                                        # turn a smooth wheel shape into ribbed glass
        m = G.shape[0]
        for i in range(m): f = 1 + a * abs(math.sin(i / m * math.pi * k)) ** .7 - a * .5; G[i, :, 0] *= f; G[i, :, 2] *= f
        return G
    def gl(P, N, c, st): u = np.abs(np.mod(st[:, 0] * n * 143 / 144, 1)); e = np.minimum(u, 1 - u); c = mixc(c, hx('fff0c4'), .75 * ss(.10, .45, e) * ss(.1, .7, st[:, 1])); c = mixc(c, hx('d9622e'), .55 * ss(.35, .0, st[:, 1])); return mixc(c, hx('8a3416'), .75 * ss(.10, .03, e))
    s.sheet(rib(turn(0, 0, [(.0, .004), (.0, .066), (.008, .075), (.030, .070), (.080, .047), (.130, .038), (.170, .040), (.195, .052), (.198, .004)], 144, 4), .05), .004, 'f59a4a', 'stem', wrap=True, glow=1, fn=lambda P, N, c, st: gl(P, N, c, np.stack([st[:, 0], .35 + .5 * st[:, 1]], 1)))
    s.sheet(rib(turn(0, 0, [(.182, .004), (.180, .060), (.172, .120), (.170, .138), (.180, .149), (.205, .150), (.245, .132), (.285, .092), (.308, .045), (.314, .004)], 144, 4)), .004, 'f8923c', 'cap', wrap=True, glow=1, fn=gl)
    for a0, w in ((-.55, .16), (-.28, .05)): G = np.array([[(.001 + 1.035 * r_ * math.sin(a), y, 1.035 * r_ * math.cos(a)) for y, r_ in ((.212, .147), (.235, .138), (.262, .117), (.283, .092))] for a in np.linspace(a0 - w, a0 + w, 5)]); s.sheet(G, .002, 'fffaf0', 'glint', glow=1, ink=0)
    s.sheet(turn(0, 0, [(-.0005, .004), (-.0005, .080), (.006, .083), (.012, .078), (.013, .004)], 30), .003, BRASS, 'foot', wrap=True, gloss=.8, fn=metal()); bar(s, [(.05, .006, -.06), (.12, .006, -.10), (.18, .006, -.06), (.23, .006, -.08)], .005, '4a3a34', 'cord', 7, 16, ink=.5); return s
@prop
def lamp_tiffany():
    s = Prop('lamp_tiffany', .020, 1024, .9, .03); bz = '7a5a34'; n = 12
    s.sheet(turn(0, 0, [(.0, .004), (.0, .088), (.010, .092), (.022, .074), (.034, .050), (.050, .026), (.075, .018), (.105, .026), (.130, .034), (.155, .024), (.190, .014), (.250, .012), (.255, .004)], 32, 4), .004, bz, 'base', wrap=True, gloss=.5, fn=lambda P, N, c, st: mixc(metal('3f2a1c', 'e0b86a')(P, N, c), INK, .55 * (P[:, 1] < .15) * ss(.10, .04, np.abs(np.mod(np.arctan2(P[:, 0], P[:, 2]) * 8 / 2 / np.pi + 3 * P[:, 1], 1) - .5))))
    def glass(P, N, c, st):
        y = P[:, 1]; a = np.arctan2(P[:, 0], P[:, 2]); u = np.mod(a * n / 2 / np.pi, 1) - .5; pn = np.floor(a * n / 2 / np.pi).astype(int) % n; r = np.hypot(P[:, 0], P[:, 2]); q = u * r * 2 * np.pi / n; t = (y - .245) / (.435 - .245); fr = np.sin(P[:, 0] * 210 + 4 * np.sin(y * 90)) * .5 + .5
        c = mixc(hx('f7d27a') + 0 * P, hx('f0a94a'), ss(.2, .9, t)); c = mixc(c, hx('fff0b8'), .45 * fr); L = np.minimum(np.abs(u) - .5, 0) * -r * 2 * np.pi / n; L = np.minimum(L, np.abs(t - .80) * .13)
        cols = np.array([hx(h) for h in ('d9364e', '7a4fc0', '2f7fc4')]); fl = cols[pn % 3]; cx, cy = q, y - .312; an = np.arctan2(cx, cy); rr = np.hypot(cx, cy); pr = .024 + .006 * np.cos(an * 5); inn = rr < pr; c = np.where(inn[:, None], fl * (.82 + .3 * fr)[:, None], c); L = np.where(inn, np.minimum(np.abs(rr - pr), np.where(rr > .009, np.abs(np.mod(an * 5 / 2 / np.pi + .5, 1) - .5) * rr * 1.2, 9)), np.minimum(L, np.abs(rr - pr))); c = np.where((rr < .009)[:, None], hx('ffd34a'), c); L = np.minimum(L, np.abs(rr - .009))
        for sg in (1, -1): X, Y = q - sg * .024, y - .272; e = np.hypot((X + sg * Y * .5) / .012, (Y) / .021); m = (e < 1) & ~inn; c = np.where(m[:, None], hx('3f9a5a') * (.85 + .35 * fr)[:, None], c); L = np.where(inn, L, np.minimum(L, np.abs(e - 1) * .013))
        c = np.where((t > .80)[:, None], np.where((np.mod(np.floor(a * n / np.pi), 2) == 0)[:, None], hx('3f9a8a'), hx('e06a3c')) * (.85 + .3 * fr)[:, None], c); b = t < .10; c = np.where(b[:, None], np.where((np.mod(np.floor(a * n * 2 / np.pi), 2) == 0)[:, None], hx('c0394f'), hx('f2b93c')), c); L = np.minimum(L, np.abs(t - .10) * .19); L = np.where(b | (t > .8), np.minimum(L, np.abs(np.mod(a * n * (2 if 1 else 1) / np.pi, 1) - 0) * .02 + 9 * ~b), L)
        return mixc(c, hx('1d1216'), ss(.0032, .0018, L))
    pf = [(.236, .172), (.247, .176), (.275, .170), (.330, .140), (.385, .092), (.425, .046), (.437, .030)]; s.sheet(turn(0, 0, pf, 72, 5), .004, 'f7d27a', 'shade', wrap=True, glow=1, fn=glass)
    s.sheet(turn(0, 0, [(.432, .004), (.432, .036), (.442, .036), (.450, .018), (.462, .010), (.470, .014), (.482, .004)], 18), .003, bz, 'cap', wrap=True, gloss=.6, fn=metal('3f2a1c', 'e0b86a'))
    for x in (1, -1): bar(s, [(x * .012, .245, 0), (x * .030, .262, 0), (x * .046, .255, 0)], .005, bz, 'arm', 7, 8, ink=.5); bulb(s, (x * .052, .285, 0), .018, d=(0, 1, 0))
    bar(s, [(.055, .245, .06), (.056, .20, .062), (.055, .165, .06)], .0022, 'd9b060', 'ch', 6, ink=.4); ball(s, (.055, .160, .06), .008, 'c0394f', 'bead', 10, gloss=.7); return s
@prop
def lamp_neon():
    s = Prop('lamp_neon', .020, 1024, .85, .035, .8); z = .052
    s.loft(circ(.285, 56), bev(.009, .004), '3a3560', (0, 0, .010), None, 'plate', gloss=.35, fn=lambda P, N, c: mixc(mixc(c, hx('5a4f9a'), ss(.16, .15, np.abs(P[:, 0] + P[:, 1] * .7 - .10)) * .5 + ss(.02, .015, np.abs(P[:, 0] + P[:, 1] * .7 - .30)) * .6), hx('8f86d6'), 1. * (np.abs(N[:, 2]) < .5)))
    R = .205; o = .125; r2 = .165; th = math.acos((R * R + o * o - r2 * r2) / (2 * R * o)); ph = math.acos((r2 * r2 + o * o - R * R) / (2 * r2 * o)); rot = .45
    A = [(R * math.cos(a), R * math.sin(a)) for a in np.linspace(rot + th, rot + 2 * math.pi - th, 54)]; c2 = (o * math.cos(rot), o * math.sin(rot)); B = [(c2[0] + r2 * math.cos(a), c2[1] + r2 * math.sin(a)) for a in np.linspace(rot + math.pi + (math.pi - ph) * 1 - 0, rot + math.pi - (math.pi - ph), 40)]
    B = B if np.hypot(*(np.array(B[0]) - A[-1])) < np.hypot(*(np.array(B[-1]) - A[-1])) else B[::-1]; M = A + B[2:-1] + A[:1]; M = np.array(M) + [-.015, 0]; neon(s, [(x, y, z) for x, y in M], '4fd8ff', .0145)
    def st(cx, cy, r, col, k=.42, n=5, w=.010):
        q = star(n, r, r * k); q = q + q[:1]; P = []
        for a, b in zip(q[:-1], q[1:]): P += [(cx + a[0] + (b[0] - a[0]) * i / 5, cy + a[1] + (b[1] - a[1]) * i / 5, z) for i in range(5)]
        neon(s, P + [(cx + q[-1][0], cy + q[-1][1], z)], col, w)
    st(.092, .038, .072, 'ff7fc8', .45, 5, .0105); st(.185, -.105, .036, 'ffe08a', .3, 4, .008); st(.150, .165, .030, 'ffe08a', .3, 4, .008)
    for x, y in ((-.215, .03), (-.10, -.18), (-.03, .188), (.092, .106), (.04, -.02), (.185, -.07)): s.sheet(tube([(x, y, .016), (x, y, z - .006)], [.010, .007], 8), .003, 'd8dcf0', 'pin', wrap=True, ink=.5)
    for x, y in ((0, .262), (0, -.262), (.262, 0), (-.262, 0)): ball(s, (x, y, .021), .011, 'e9ecf5', 'bolt', 12, gloss=.8, ink=.6)
    bar(s, [(-.10, -.26, .014), (-.13, -.36, .012), (-.08, -.44, .012), (-.12, -.52, .012)], .0065, '2f2a44', 'wire', 7, 18, ink=.5); block(s, (-.12, -.55, .018), .022, .032, .016, '2f2a44', 'plug', .008); return s
@prop
def lamp_salt():
    s = Prop('lamp_salt', .013, 1024, .9, .022); r = np.random.default_rng(12); s.feature = 9
    pl = []
    for i in range(34):
        a = i * 2.39996; e = -.25 + 1.45 * (i / 33) ** .9; n = np.array([math.cos(e) * math.sin(a), math.sin(e), math.cos(e) * math.cos(a)]); n += r.normal(0, .10, 3); n /= np.linalg.norm(n); pl.append((n, 1 / math.sqrt((n[0] / .092) ** 2 + (n[1] / .125) ** 2 + (n[2] / .086) ** 2) * 0 + math.sqrt((n[0] * .094) ** 2 + (n[1] * .150) ** 2 + (n[2] * .088) ** 2) * r.uniform(.90, 1.04)))
    PN = np.array([q[0] for q in pl]); PD = np.array([q[1] for q in pl]); C = np.array([0, .158, 0])
    def rock(p): q = p - C.astype(F); d = (q @ PN.T.astype(F)) - PD.astype(F); return np.maximum(d.max(-1), .034 - p[..., 1])
    def pf(P, N, c):
        d = (P - C) @ PN.T - PD; i = d.argmax(1); q = np.sort(d, 1); tone = np.array([.0, .35, .15, .6, .25])[i % 5]; y = ss(.03, .27, P[:, 1]); c = mixc(hx('ff9a5c') + 0 * P, hx('ffc9a0'), tone); c = mixc(c, hx('e8623c'), .55 * ss(.5, 1, y) + .25 * ss(.12, .0, y)); core = np.exp(-((P[:, 1] - .125) / .06) ** 2) * ss(-.1, .8, N[:, 2]); c = mixc(c, hx('fff0b8'), .70 * core); st = np.sin((P[:, 1] + .6 * P[:, 0]) * 95 + 4 * np.sin(P[:, 0] * 50)); c = mixc(c, hx('fff3e0'), .22 * ss(.80, .98, st) * (i % 3 == 0)); e = q[:, -1] - q[:, -2]; c = mixc(c, hx('fff6e4'), .75 * ss(.0060, .0035, e) * (N[:, 1] + N[:, 0] * .3 > -.1)); return mixc(c, hx('a8452c'), .85 * ss(.0016, .0008, e))
    s.part('rock', rock, 'ff9a5c', glow=1, fn=pf, k=.001, flow=(.4, 1, 0))
    s.sheet(turn(0, 0, [(0, .004), (0, .078), (.006, .086), (.026, .090), (.038, .084), (.042, .072), (.042, .004)], 36, 3), .004, '7a4a2b', 'base', wrap=True, fn=lambda P, N, c, st: mixc(wood(0)(P, N, c), hx('b98050'), .6 * (P[:, 1] > .039))); bar(s, [(.07, .008, -.05), (.13, .006, -.085), (.18, .006, -.05), (.225, .006, -.075)], .0045, '2f2935', 'cord', 7, 16, ink=.5); return s
@prop
def lamp_star():
    s = Prop('lamp_star', .016, 1024, .9, .03); c0 = np.array([.012, .212, 0]); s.feature = 9
    s.sheet(turn(0, 0, [(0, .004), (0, .082), (.008, .088), (.020, .080), (.026, .060), (.050, .030), (.056, .004)], 36, 3), .004, '3b447e', 'base', wrap=True, gloss=.5, fn=lambda P, N, c, st: mixc(c, hx('f2d48c'), star2(np.mod(np.arctan2(P[:, 0], P[:, 2]) * 6 / 2 / np.pi, 1) * .05 - .025, P[:, 1] - .015, .008, 4, .3) + 1. * (np.abs(P[:, 1] - .028) < .003)))
    a = np.linspace(-math.pi * .5, math.pi * .98, 40); rr = .155; pts = [(-.0 + rr * math.cos(b + math.pi) * -1 * -1, .200 + rr * math.sin(b), 0) for b in a]; pts = [(-(rr) * math.cos(b), .200 + rr * math.sin(b), 0) for b in a]; w = [.006 + .021 * math.sin(math.pi * min(1, (i + 6) / 46)) ** .9 for i in range(40)]; w[0] = .022; w[-1] = .002
    pts = [(-x, y, z) for x, y, z in pts][::1]; pts = [(-abs(x) if 0 else x, y, z) for x, y, z in pts]; s.sheet(tube([(-x, y, z) for x, y, z in pts], w, 12), .004, 'e8bd5a', 'moon', wrap=True, gloss=.7, fn=metal('a8702c', 'fff0b8'))
    n, R, k, d = 5, .088, .50, .040; O = star(n, R, R * k); L = len(O)
    for sg in (1, -1):
        for i in range(L):
            p, q = O[i], O[(i + 1) % L]; A, B, C = c0 + [0, 0, sg * d], c0 + [p[0], p[1], 0], c0 + [q[0], q[1], 0]; m = 7; G = np.array([[A + ((B + (C - B) * (i_ / 6)) - A) * (.02 + .98 * j / 6) for j in range(m)] for i_ in range(m)]); s.sheet(G if sg < 0 else G[::-1], .005, 'ffd97a', 'fac', glow=1, ink=.45, fn=lambda P, N, c, st, i=i: mixc(mixc(mixc(c, hx('fff6cc'), .85 * ss(.85, .05, st[:, 1])), hx('f29a4a'), (.18 if i % 2 else .42) * ss(.1, 1, st[:, 1])), hx('a8622c'), .9 * ss(.05, .025, np.minimum(st[:, 0], 1 - st[:, 0])) + 0 * st[:, 1]))
    bar(s, [(.012, .296, 0), (.012, .315, 0), (.012, .335, 0)], .0025, 'e8bd5a', 'th', 6, ink=.4); return s
# ------------------------------------------------------------------ garden nook
@prop
def hammock():
    """A striped sling between two bent-wood arms, with a cushion: a cat lies in the dip."""
    s = Prop('hammock', .034, 1024, .95, .045); s.feature = 9; wd = 'b8763c'; W = .78
    for z in (1, -1): s.sheet(tube(curve([(-W - .02, .030, z * .33), (-.3, .030, z * .34), (.3, .030, z * .34), (W + .02, .030, z * .33)], 20), .028, 10), .008, wd, 'run', wrap=True, fn=lambda P, N, c, st: wood(0)(P, N, c))
    for x in (-.52, .52): block(s, (x, .060, 0), .040, .36, .018, 'a5672f', 'cross', .008, FLAT, fn=wood(2))
    for x in (1, -1):
        bar(s, [(x * .30, .062, 0), (x * .56, .110, 0), (x * .80, .300, 0), (x * .93, .560, 0), (x * .975, .800, 0)], .034, wd, 'arm', 12, 26, fn=lambda P, N, c, st: wood(1)(P, N, c)); ball(s, (x * .977, .815, 0), .040, 'a5672f', 'cap', sy=.7)
        s.sheet(tube(curve([(x * .955, .74, 0), (x * .90, .735, 0), (x * .87, .722, 0)], 5), .011, 7), .004, BRASS, 'hook', wrap=True, gloss=.7)
        rod(s, (x * .655, .580, -.30), (x * .655, .580, .30), .017, .017, 'a5672f', 'spr')
        for k in np.linspace(-.27, .27, 7): bar(s, [(x * .872, .722, 0), (x * .77, .655 - .010, k * .55), (x * .655, .582, k)], .006, 'f0e0bf', 'rope', 6, 7, ink=.5)
    sag = lambda x, z: .575 - .345 * (1 - (x / .655) ** 2) ** 1.0 * (1 - .28 * (abs(z) / .30) ** 2.2) + .0
    m, n = 49, 21; X = np.linspace(-.652, .652, m); Z = np.linspace(-.30, .30, n); G = np.array([[(x, sag(x, z) + .006 * math.sin(z * 60) * (abs(x) / .655) ** 3, z * (1 - .05 * (1 - (x / .655) ** 2))) for z in Z] for x in X])
    pal = ['f3e6cf', 'e58a5c', 'f3e6cf', '5f9a94', 'f3e6cf', 'e2b14a']
    def cloth(P, N, c, st):
        u = st[:, 1] * 12; i = np.floor(u).astype(int) % 6; c = np.array([hx(q) for q in pal])[i]; f = np.mod(u, 1); c = mixc(c, INK, .45 * ss(.05, .02, np.minimum(f, 1 - f))); c = mixc(c, hx('fffaf0'), .8 * (i % 2 == 1) * (np.abs(np.mod(st[:, 0] * 44, 1) - .5) + np.abs(f - .5) < .28)); c = c * (1 - .10 * (np.sin(st[:, 0] * 900) > .5))[:, None]; cr = np.abs(np.abs(st[:, 0] - .5) - .36 - .03 * np.sin(st[:, 1] * 17)); return mixc(c, INK, .5 * ss(.004, .002, cr) * (np.sin(st[:, 1] * 41) > .35))
    s.sheet(G[:, ::-1], .020, 'f3e6cf', 'sling', fn=lambda P, N, c, st: cloth(P, N, c, st))
    for z in (0, n - 1):
        sg = 1 if z else -1
        for i in range(2, 47, 2): g = G[i, z]; s.sheet(tube(curve([g, g + [0, -.030, sg * .012], g + [.006 * math.sin(i), -.085, sg * .010]], 5), [.007, .010, .007, .010, .003], 6), .003, ['f3e6cf', 'e2b14a'][i // 2 % 2], 'fr', wrap=True, ink=.5)
    for z in (1, -1):
        pass
    y = sag(-.40, 0); pillow(s, (-.42, y + .075, -.02), (.135, .175, .058), rz(-.50) @ rx(-math.pi / 2), '5f9a94', 'pil', lambda q, N, c: mixc(linen(q, N, c), hx('fbeede'), 1. * (np.abs(np.abs(q[:, 0]) - .075) < .010) + star2(q[:, 0], q[:, 1], .045, 5, .4)))
    s.part('pad', lambda p: (lambda x, z, y0: smax(smax((np.abs(p[..., 1] - y0 - .028) - .020) * .8, np.abs(x) - .40, .03), np.abs(z) - .235, .03))(p[..., 0] - .06, p[..., 2], .575 - .345 * (1 - np.clip(p[..., 0] / .655, -1, 1) ** 2) * (1 - .28 * np.clip(np.abs(p[..., 2]) / .30, 0, 1.1) ** 2.2) + .012 * np.cos(p[..., 0] * 44) * 0).astype(F), 'fbeeda', hard=False, fine=.018, k=.008, fn=lambda P, N, c: quilt(P, N, linen(P, N, c), .13, .74)); return s
@prop
def birdfeeder():
    """A little house on a post. Birds land on the tray's rim and the two pegs (see FEEDER_SPOTS in the report)."""
    s = Prop('birdfeeder', .022, 1024, .9, .035); s.box = ((-.40, -.02, -.40), (.40, 1.55, .40)); g, rf, w = '7fa88a', 'c8543f', 'b8763c'
    s.sheet(turn(0, 0, [(0, .004), (0, .165), (.012, .172), (.030, .150), (.045, .070), (.075, .040), (.10, .030), (.12, .004)], 30), .005, '6b5a4c', 'foot', wrap=True)
    rod(s, (0, .06, 0), (0, .935, 0), .026, .022, w, 'post', fn=lambda P, N, c, st: wood(1)(P, N, c)); bar(s, [(0, .70, 0), (.09, .78, .0), (.14, .925, .0)], .012, w, 'br', n=8); bar(s, [(0, .70, 0), (-.09, .78, .0), (-.14, .925, .0)], .012, w, 'br', n=8)
    block(s, (0, .940, 0), .205, .165, .012, w, 'tray', .005, FLAT, fn=wood(0), corner=.02)
    for a, b, W, D in ((0, .163, .210, .010), (0, -.163, .210, .010), (.205, 0, .010, .163), (-.205, 0, .010, .163)): block(s, (a, .962, b), W, D, .022, 'dba869', 'rim', .006, FLAT, fn=wood(0 if W > D else 2))
    s.part('seed', lambda p: ellipsoid(p, (0, .950, 0), (.185, .026, .145)) - .004 * np.sin(p[..., 0] * 170) * np.sin(p[..., 2] * 150), 'd9a860', fine=.012, hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('3a2c30'), 1. * (np.sin(P[:, 0] * 190 + 2 * np.sin(P[:, 2] * 90)) * np.sin(P[:, 2] * 170) > .45)), hx('f6e0a0'), 1. * (np.sin(P[:, 0] * 160 + 2) * np.sin(P[:, 2] * 210 + 1) > .6)))
    for x in (1, -1):
        for z in (1, -1): rod(s, (x * .165, .955, z * .120), (x * .165, 1.225, z * .120), .012, .012, 'fbf3e3', 'pil')
    s.sheet(turn(0, 0, [(.965, .004), (.965, .060), (.985, .056), (1.18, .056), (1.185, .004)], 24), .004, 'bfe0e6', 'tube', wrap=True, gloss=.7, fn=lambda P, N, c, st: mixc(mixc(mixc(c, hx('d9a860'), 1. * (P[:, 1] < 1.12)), hx('6b4a2a'), 1. * (P[:, 1] < 1.12) * (np.sin(np.arctan2(P[:, 0], P[:, 2]) * 31 + P[:, 1] * 40) * np.sin(P[:, 1] * 240) > .45)), hx('ffffff'), .85 * (np.abs(np.arctan2(P[:, 0], P[:, 2]) + .45) < .11)))
    for z in (1, -1):
        O = np.array([(-.180, 1.215), (.180, 1.215), (0, 1.365)]); s.loft(soften(even(O, 48), 1) - [0, 1.265], bev(.008, .003), 'fbf3e3', (0, 1.265, z * .125), None, 'gab', fn=lambda P, N, c: mixc(c, hx('c8543f'), heart2(P[:, 0], P[:, 1] + .002, .030)))
    for x in (1, -1):
        A = math.atan2(.150, .180); R = rz(-x * A); c = np.array([x * .118, 1.312, 0]); s.sheet(np.array([[c + R @ np.array([(q - .5) * .300, .0045 * math.sin(q * 4 * 2 * math.pi - 1.2), zz]) for zz in np.linspace(.205, -.205, 7)] for q in np.linspace(0, 1, 29)]), .020, rf, 'roof', gloss=.1, fn=lambda P, N, c_, st, x=x: (lambda r_, q: mixc(mixc(mixc(c_, hx('e0785a'), .7 * (np.mod(np.floor(q * 9 + .5 * np.mod(np.floor(r_ * 5), 2)) * 7 + np.floor(r_ * 5) * 3, 5) < 2)), INK, .85 * ss(.07, .035, np.abs(np.mod(r_ * 5, 1) - .5 + .5 * 0) * -1 + .5)), INK, .7 * ss(.07, .035, .5 - np.abs(np.mod(q * 9 + .5 * np.mod(np.floor(r_ * 5), 2), 1) - .5))))(st[:, 0], st[:, 1]))
    rod(s, (0, 1.405, -.212), (0, 1.405, .212), .017, .017, 'a5432f', 'ridge'); ball(s, (0, 1.405, .222), .024, BRASS, 'kn', gloss=.7); ball(s, (0, 1.405, -.222), .024, BRASS, 'kn', gloss=.7)
    for x in (1, -1): rod(s, (x * .20, .968, 0), (x * .335, .968, 0), .009, .009, 'dba869', 'peg')
    for i in range(9): a = i * .7; y = .10 + i * .062; d = np.array([math.sin(a), .35, math.cos(a)]); s.sheet(leaf((math.sin(a) * .028, y, math.cos(a) * .028), d, (0, 1, 0), .070, .032, .4, .2, 5, 7, .75), .006, ['5c9a54', '78b06a'][i % 2], 'ivy', fn=veins('a5c986', .01, .03), ink=.6)
    s.sheet(tube(curve([(math.sin(i * .35) * .032, .07 + i * .031, math.cos(i * .35) * .032) for i in range(20)], 40), .006, 6), .003, '5d8a4a', 'vine', wrap=True, ink=.5); return s
def flower(s, c, r, col, eye='ffd34a', n=6, up=(0, .6, 1), tag='fl', two=None, cup=-.5):
    """An open bloom facing up."""
    c = np.array(c, float); u = np.array(up, float); u /= np.linalg.norm(u); a = np.cross(u, [0, 1, .01]); a /= np.linalg.norm(a); b = np.cross(u, a)
    for i in range(n): t = 2 * math.pi * i / n; d = a * math.cos(t) + b * math.sin(t); s.sheet(leaf(c + d * r * .10, d + u * .35, u, r, r * (.44 if n > 5 else .56), .30, .25, 3, 6, .62), .005, col, tag, fn=lambda P, N, q, st: mixc(q * (1 - .22 * ss(.45, .05, st[:, 1]))[:, None], hx(two or 'fff3e0'), .5 * ss(.8, 1, st[:, 1]) if not two else ss(.45, .30, st[:, 1])), ink=.65)
    t = np.linspace(.05, .95, 6) * math.pi; s.sheet(tube([c + u * r * (.16 - .20 * math.cos(q)) for q in t], [r * .25 * math.sin(q) for q in t], 9), .003, eye, tag + 'e', wrap=True, ink=.6)
def bunch(s, pts, col, tag='lv', seed=2, L=.10, W=.036, n=6, y=.0, cols=None, up=.8):
    r = np.random.default_rng(seed)
    for k, (x, y_, z) in enumerate(pts):
        for i in range(n): a = i * 2.4 + k; d = np.array([math.sin(a), up * r.uniform(.4, 1.3), math.cos(a)]); s.sheet(leaf((x, y_, z), d, (-d[0], .6, -d[2]), L * r.uniform(.8, 1.2), W, .35, .3, 3, 6, .75), .006, (cols or [col, '6b9a55', '86b46a'])[i % 3], tag, fn=veins('b5d48e', .01, .03), ink=.6)
@prop
def planter():
    """A wooden flower box in full bloom."""
    s = Prop('planter', .026, 1024, .85, .032); w, d = .40, .13; tl = '5f9a94'
    s.box = ((-.55, -.02, -.30), (.55, .75, .35))
    for i in range(3): y = .070 + i * .068; block(s, (0, y, d), w, .032, .012, [tl, '6aa79f', '558c87'][i], 'f%d' % i, .006, fn=wood(0, '2f5f5c')); block(s, (0, y, -d), w, .032, .012, tl, 'k%d' % i, .006, fn=wood(0, '2f5f5c')); block(s, (-w + .006, y, 0), d, .032, .012, tl, 'l%d' % i, .006, ry(math.pi / 2), fn=wood(2, '2f5f5c')); block(s, (w - .006, y, 0), d, .032, .012, tl, 'r%d' % i, .006, ry(math.pi / 2), fn=wood(2, '2f5f5c'))
    for x in (1, -1):
        for z in (1, -1): block(s, (x * (w + .004), .125, z * (d + .004)), .024, .125, .024, 'fbf3e3', 'po', .008); ball(s, (x * (w + .004), .262, z * (d + .004)), .022, 'fbf3e3', 'pk', 12, .8)
    s.part('soil', lambda p: box(p, (0, .195, 0), (w - .02, .025, d - .015), .02) - .004 * np.sin(p[..., 0] * 90) * np.sin(p[..., 2] * 80), '4a3128', fine=.018, hard=False); s.part('hrt', lambda p: box(p, (0, .138, d + .016), (.055, .030, .006), .004), 'fbf3e3', fine=.010, hard=False, fn=lambda P, N, c: mixc(c, hx('e8607a'), heart2(P[:, 0], P[:, 1] - .138, .020)))
    bunch(s, [(x, .215, z) for x in np.linspace(-.33, .33, 7) for z in (-.06, .06)], '5c9a54', L=.12, W=.034, n=5, seed=5)
    cs = [('f7a6b6', 'ffd34a', 6, None), ('fffaf0', 'f2b93c', 9, None), ('8f7bdf', 'ffe08a', 5, 'fff0b8'), ('ffc84a', '8a4a2a', 7, None), ('e8607a', 'ffe08a', 5, 'ffd6dc')]
    for i in range(15): x = -.34 + .68 * (i / 14) + .02 * math.sin(i * 5); z = [.085, -.02, .03][i % 3]; h = .31 + .075 * ((i * 7) % 4) / 3 - (.04 if z > .05 else -.04); c, e, n, tw = cs[i % 5]; stem(s, [(x * .95, .20, z * .6), (x, (h + .2) / 2, z), (x, h - .006, z)], .006, '6f9f5a'); flower(s, (x, h, z), .058, c, e, n, (x * .5, .75, .8), two=tw)
    for i, x in enumerate((-.33, -.20, .105, .22, .34)):             # trailing ivy over the front
        P = curve([(x, .22, .10), (x + .01, .245, .150), (x + .015 * math.sin(i), .19, .172), (x + .03 * math.sin(i * 2), .10 + .02 * (i % 2), .165)], 9); s.sheet(tube(P, .0045, 5), .003, '5d8a4a', 'v', wrap=True, ink=.4)
        for j in range(2, 9): b = 1.3 if j % 2 else -1.3; s.sheet(leaf(P[j], (math.sin(b), -.6, .6), (0, .4, 1), .046, .022, .3, .15, 3, 5, .7), .005, ['86b46a', '5c9a54'][j % 2], 'iv', fn=veins('d8e8b0', .01, .04), ink=.5)
    return s
# ---- two small birds, beak towards +z, feet at y = 0; wings are their own models, pinned at (+-.028, .064, .002)
WINGAT = (.028, .064, .002)
def bird(id, back, belly, breast, capc, cheek=None, bib=None, eye_ring=None):
    s = Prop(id, .0052, 512, .55, .012, .42); s.feature = 9
    def f(p):
        b = ellipsoid(p, (0, .055, -.004), (.034, .035, .044), rx(-.30)); h = ellipsoid(p, (0, .0945, .024), (.0265, .0255, .0265)); d = smin(b, h, .022); t = box(p, (0, .043, -.066), (.0105, .0035, .032), .003, rx(.30)); return smin(d, t, .018)
    def fn(P, N, c):
        x, y, z = P.T; c = hx(back) + 0 * P; ax = np.abs(x); fr = ss(-.012, .006, z + .25 * (.06 - y)); bel = ss(.006, -.004, y - .052 + 1.1 * (z + .012) * -.55 - .010 * np.sin(ax * 90)); c = mixc(c, hx(belly), ss(.004, -.004, y - .050 - .35 * z) * (z > -.055)); 
        if breast: q = np.hypot(ax / .029, (y - .077) / .033); c = mixc(c, hx(breast), ss(1.05, .97, q) * (z > .006))
        if breast and not cheek: c = mixc(c, hx(breast), ss(1.05, .95, np.hypot((y - .089) / .020, (z - .046) / .020)))
        hd = y > .079
        if capc: c = mixc(c, hx(capc), ss(.099, .1015, y - .10 * (z - .02)) * (z > -.012))
        if cheek: c = mixc(c, hx(cheek), ss(1.06, .96, np.hypot((y - .0915) / .0115, (z - .026) / .0165)) * (ax > .010)); c = mixc(c, hx(bib), 1. * (ax < .0055 + .003 * np.sin(y * 300)) * (z > .012) * (y < .088) * (y > .040)); c = mixc(c, hx(bib), ss(.0022, .0014, np.abs(y - .1005)) * (z > -.004) * 1. + ss(.004, .003, np.abs(np.hypot((y - .0915), (z - .026) * .75) - .0150)) * (y < .0905) * (ax > .006))
        tl = z < -.050; c = mixc(c, hx(back) * .62, 1. * tl); return mixc(c, INK, .6 * tl * (np.abs(ax - .005) < .0009))
    s.part('body', f, back, hard=False, fn=fn, flow=(0, .3, -1))
    s.sheet(tube([(0, .0935, .046), (0, .0932, .0475), (0, .0920, .054), (0, .0908, .0605)], [.0055, .0052, .0036, .0006], 9), .001, 'e8a23c' if cheek is None else '4a4652', 'beak', wrap=True, ink=.45)
    for x in (1, -1):
        t = np.linspace(.05, .95, 7) * math.pi; e = np.array([x * .0212, .0985, .0385]); o = np.array([x * .80, .10, .60]); o /= np.linalg.norm(o); s.sheet(tube([e - o * .0050 * math.cos(q) * .6 for q in t], [.0060 * math.sin(q) for q in t], 12), .001, '17121c', 'eye', wrap=True, gloss=.9, ink=.2, fn=lambda P, N, c, st, e=e, x=x: mixc(c, hx('ffffff'), ss(.0022, .0015, np.linalg.norm(P - (e + [x * .0026, .0022, .0020]), axis=1))))
        P = [(x * .013, .028, .002), (x * .014, .014, .006), (x * .014, .003, .003)]; s.sheet(tube(P, [.0022, .0016, .0018], 6), .0008, 'b86a3a' if cheek is None else '5a5f74', 'leg', wrap=True, ink=.3)
        for a in (-.5, 0, .5, math.pi): s.sheet(tube([(x * .014, .003, .003), (x * .014 + math.sin(a) * .008, .003, .003 + math.cos(a) * .010), (x * .014 + math.sin(a) * .013, .0012, .003 + math.cos(a) * .015)], [.0018, .0015, .0004], 6), .0006, 'b86a3a' if cheek is None else '5a5f74', 'toe', wrap=True, ink=.3)
    return s
def wing(id, col, edge, barc):
    """Right wing (+x side), folded along the body; the shoulder is the origin. Turn about z to lift it; mirror x for the left."""
    s = Prop(id, .006, 256, .5, .010, .42); s.feature = 9; m, n = 11, 13; G = np.zeros((m, n, 3))
    for j in range(n):
        t = j / (n - 1); z = .014 - .074 * t; h = .0185 * math.sin(math.pi * min(1, .16 + .80 * t)) ** .75 * (1 - .35 * t); 
        for i in range(m): q = i / (m - 1) * 2 - 1; G[i, j] = (.0065 * (1 - q * q) + .004 - .018 * t - .008 * t * t + .002 * math.sin(t * 3), .002 - .018 * t + q * h - .006 * t * t, z)
    def fn(P, N, c, st):
        u, t = st[:, 0], st[:, 1]; c = mixc(c, hx(edge), ss(.42, .47, t)); c = mixc(c, hx(barc), 1. * (np.abs(t - .40 - .06 * np.sin(u * 3)) < .035)); f = np.abs(np.mod(u * 5, 1) - .5); c = mixc(c, INK, .85 * ss(.10, .04, f) * (t > .47)); return mixc(c, INK, .7 * ss(.06, .03, np.abs(np.mod(t * 9 + np.abs(np.mod(u * 4, 1) - .5) * 1.2, 1) - .5)) * (t < .34) * (t > .06))
    s.sheet(G, .0032, col, 'wing', fn=fn, flow=(0, 0, -1)); return s
@prop
def bird_robin(): return bird('bird_robin', '8a6a52', 'f1e6d6', 'e8662e', None)
@prop
def bird_robin_wing(): return wing('bird_robin_wing', '7f6049', '5f4638', 'b08f6c')
@prop
def bird_tit(): return bird('bird_tit', '7fa06a', 'f6d256', 'f6d256', '3f78c0', 'fbf8f0', '26304e')
@prop
def bird_tit_wing(): return wing('bird_tit_wing', '5a8fc4', '3a5f9a', 'fbf8f0')
# ------------------------------------------------------------------ owl and themed beds
@prop
def owl_night():
    """A glazed night owl holding a crescent moon; its eyes shine."""
    s = Prop('owl_night', .0085, 1024, .85, .018, .8); s.feature = 9; nv = '39437c'
    def f(p):
        q = p.copy(); q[..., 0] = np.abs(q[..., 0]); b = ellipsoid(q, (0, .118, 0), (.074, .092, .064)); h = ellipsoid(q, (0, .212, .004), (.072, .058, .058)); e = capsule(q, (.036, .243, 0), (.062, .288, -.004), .020, .003); t = box(q, (0, .045, -.062), (.030, .034, .010), .008, rx(.45)); return smin(smin(smin(b, h, .030), e, .018), t, .02)
    def fn(P, N, c):
        x, y, z = P.T; ax = np.abs(x); fr = N[:, 2] > -.05; bel = ss(1.05, .98, np.hypot(ax / .050, (y - .108) / .066)) * fr; c = mixc(c, hx('e6dcf2'), bel); row = np.floor(y / .020); sc = np.abs(np.hypot(np.mod(x + .5 * .024 * np.mod(row, 2), .024) - .012, np.mod(y, .020) - .020) - .0125); c = mixc(c, hx('6d5fae'), .95 * ss(.0024, .0013, sc) * bel * (y < .165)); c = mixc(c, INK, .8 * ss(.0022, .0011, np.abs(np.hypot(ax / .050, (y - .108) / .066) - 1.02) * .055) * fr)
        fd = np.hypot((ax - .031) / .035, (y - .216) / .036); c = mixc(c, hx('f4ecd8'), ss(1.04, .98, fd) * fr); c = mixc(c, hx('b9a4e0'), .8 * ss(1.04, .98, fd) * (fd > .74) * fr * (np.sin(np.arctan2(ax - .031, y - .216) * 16) > 0)); c = mixc(c, INK, .85 * ss(.05, .025, np.abs(fd - 1.03)) * fr); c = mixc(c, hx('f2d48c'), sum(star2(x - a, y - b, r, 4, .28) for a, b, r in ((.0, .256, .012), (-.055, .165, .010), (.057, .150, .008))) * fr * (bel < .5))
        c = mixc(c, hx('f2d48c'), 1. * (y > .272)); return mixc(c, hx('f2d48c'), star2(x, y - .13, .022, 4, .3) * (N[:, 2] < -.4) + star2(x - .03, y - .17, .012, 4, .3) * (N[:, 2] < -.4))
    s.part('body', f, nv, gloss=.6, fn=fn, hard=False)
    for x in (1, -1):
        G = np.zeros((9, 13, 3))
        for j in range(13):
            t = j / 12; hw = .040 * math.sin(math.pi * min(1, .18 + .76 * t)) ** .8
            for i in range(9): q = i / 8 * 2 - 1; a = q * hw / .070 - .10 - .25 * t; G[i, j] = (x * (.0765 + .010 * math.sin(t * 3)) * math.cos(a) * (.78 + .24 * math.sin(math.pi * (.25 + .6 * t))), .180 - .118 * t, .066 * math.sin(-a * 1.0) * (.9) - .004)
        s.sheet(G if x < 0 else G[::-1], .010, '2a3166', 'wing', gloss=.6, fn=lambda P, N, c, st: mixc(mixc(c, hx('5a68b4'), 1. * (np.mod(st[:, 1] * 6 + np.abs(st[:, 0] - .5), 1) < .22) * (st[:, 1] < .62)), INK, .8 * ss(.12, .05, np.abs(np.mod(st[:, 0] * 5, 1) - .5)) * (st[:, 1] > .60)))
        t = np.linspace(.04, .96, 9) * math.pi; e = np.array([x * .031, .217, .0515]); o = np.array([x * .22, .04, .97]); o /= np.linalg.norm(o); s.sheet(tube([e - o * .012 * math.cos(q) for q in t], [.0215 * math.sin(q) for q in t], 20), .002, 'ffc23c', 'eye', wrap=True, glow=1, ink=.8, fn=lambda P, N, c, st, e=e: (lambda d: mixc(mixc(mixc(c, hx('fff0a0'), ss(.018, .011, d)), INK, ss(.0098, .0088, d)), hx('ffffff'), ss(.0042, .0034, np.hypot(P[:, 0] - e[0] + .005, P[:, 1] - e[1] - .005))))(np.hypot(P[:, 0] - e[0] - x * .001, P[:, 1] - e[1])))
        for i in (-1, 0, 1): ball(s, (x * .030 + i * .012, .022, .058), .0085, 'f2b04a', 'claw', 8, 1.2, ink=.5, gloss=.5)
    s.sheet(tube([(0, .207, .058), (0, .206, .062), (0, .196, .074), (0, .184, .070)], [.004, .010, .0075, .001], 10), .002, 'f2b04a', 'beak', wrap=True, gloss=.6, ink=.6)
    a = np.linspace(-math.pi * .96, -math.pi * .04, 24); s.sheet(tube([(.093 * math.cos(b), .1035 + .093 * math.sin(b), .010) for b in a], [.001 + .0165 * math.sin(math.pi * (i + .3) / 23.6) for i in range(24)], 12), .003, 'f4d27a', 'moon', wrap=True, gloss=.7, fn=metal('b98032', 'fff6cc'))
    s.sheet(turn(0, 0, [(0, .004), (0, .052), (.006, .055), (.013, .048), (.015, .004)], 28), .003, '2a3166', 'foot', wrap=True, gloss=.6); return s
def velvet(P, N, c): return mixc(c, c * 1.35 + .03, .7 * ss(.55, .2, np.abs(N[:, 1] - .45)))
@prop
def bed_cyber():
    """An open pod: a white shell with neon seams, chrome feet and a holographic pad."""
    s = Prop('bed_cyber', .034, 1024, 1, .05); s.feature = 9; sh = 'eceaf6'; m, n = 65, 30; G = np.zeros((m, n, 3))
    for i in range(m):                                              # shell: a bowl whose rim climbs into a hood at the back
        a = 2 * math.pi * i / (m - 1); bk = (.5 - .5 * math.cos(a)) ** 1.7; top = .25 + .62 * bk
        for j in range(n):
            t = j / (n - 1); e = t * (math.pi * (.40 + .235 * bk)); r = .60 * math.sin(max(.02, e)) ** .72; y = .055 + (1 - math.cos(e)) / (1 - math.cos(math.pi * (.40 + .235 * bk))) * (top - .055); G[i, j] = (r * math.sin(a) * 1.03, y, r * math.cos(a) * .98)
    def fn(P, N, c, st):
        r = np.hypot(P[:, 0] / 1.03, P[:, 2] / .98); a = np.arctan2(P[:, 0], P[:, 2]); inn = (N * np.stack([P[:, 0], P[:, 1] - .42, P[:, 2]], 1)).sum(1) < 0; irr = mixc(mixc(hx('c9b6ff') + 0 * P, hx('9fe0ff'), ss(-.3, .8, np.sin(P[:, 1] * 9 + a * 2))), hx('ffb7e6'), .85 * ss(.2, 1, np.sin(P[:, 1] * 6 - a * 3 + 1))); c = np.where(inn[:, None], irr, c); t = st[:, 1]
        c = mixc(c, INK, .85 * ~inn * ss(.006, .003, np.abs(t - .52))); sm = np.abs(np.mod(a / (math.pi / 3), 1) - .5); c = mixc(c, INK, .75 * ~inn * ss(.008, .004, sm) * (t > .52)); c = mixc(c, hx('8f7bff'), 1. * ~inn * (np.abs(t - .60) < .018)); hexx = np.abs(np.mod(a * 5, 1) - .5) + np.abs(np.mod(P[:, 1] * 9, 1) - .5); return mixc(c, hx('ffffff'), .6 * inn * ss(.10, .05, np.abs(hexx - .5)) * (P[:, 1] > .34))
    s.sheet(G[::-1], .040, sh, 'shell', fn=fn, gloss=.6)
    edge = [tuple(G[i, -1]) for i in range(m)]; s.sheet(tube(edge, .026, 9), .006, 'ff8fd8', 'neon', wrap=True, glow=1, fn=lambda P, N, c, st: mixc(mixc(c, hx('7fe0ff'), ss(.35, .75, P[:, 1])), hx('ffffff'), .6 * ss(.2, .9, N[:, 1] + .5 * N[:, 2])))
    s.sheet(turn(0, 0, [(.02, .004), (.02, .36), (.035, .385), (.055, .36), (.075, .25), (.076, .004)], 40), .006, 'b9bfd2', 'base', wrap=True, gloss=.9, fn=chrome); s.sheet(tube([(.372 * math.sin(a), .038, .372 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 40)], .012, 8), .004, '7fe0ff', 'ug', wrap=True, glow=1)
    s.part('pad', lambda p: smin(ellipsoid(p, (0, .150, .03), (.445, .085, .43)), tor(p * v(1, 1, 1), (0, .175, .03), .355, .075), .10), 'd9ccff', k=.01, hard=False, fn=lambda P, N, c: quilt(P, N, mixc(mixc(c, hx('b4ecff'), ss(-.2, .8, np.sin(P[:, 0] * 7 + P[:, 2] * 6))), hx('ffd0ee'), .85 * ss(.2, 1, np.sin(P[:, 0] * 6 - P[:, 2] * 8 + 2))), .15, .74), flow=(1, 0, .3))
    pillow(s, (0, .335, -.255), (.20, .125, .062), rx(-.42), 'fff6fd', 'pil', lambda q, N, c: mixc(mixc(c, hx('ff8fd8'), star2(q[:, 0], q[:, 1], .070, 4, .25)), hx('8f7bff'), 1. * (np.abs(np.abs(q[:, 0]) - .15) < .008))); return s
def coffin2(w, d0, d1): return np.array([(-1.0, d0 * .62), (-.38, d0), (1.0, d1), (1.0, -d1), (-.38, -d0), (-1.0, -d0 * .62)]) * [w, 1]
@prop
def bed_coffin():
    """Velvet-lined, lid leaning open at the back, silver bat clasps."""
    s = Prop('bed_coffin', .032, 1024, .95, .045); W = .72; wd, vel = '3a2430', '8d2140'; O = coffin2(W, .44, .27); inn = O * [.90, .84]; O2 = [tuple(q) for q in O]; I2 = [tuple(q) for q in inn]
    s.part('box', lambda p: np.maximum(prism((p[..., 0], p[..., 2]), p[..., 1] - .165, O2, .115, .012), -prism((p[..., 0], p[..., 2]), p[..., 1] - .30, I2, .20, .012)), wd, fn=lambda P, N, c: mixc(wood(0, '190d14')(P, N, c), hx('6a4350'), .6 * (np.abs(P[:, 1] - .270) < .012)), flow=(1, 0, 0), fine=.022)
    mo = even(ccw(O * [1.035, 1.07]), 96); s.loft(mo - mo.mean(0), bev(.030, .012), '2a1822', (mo.mean(0)[0], .052, -mo.mean(0)[1]), FLAT, 'mould', fn=wood(0, '120810'))
    rl = even(ccw(O * [.950, .920]), 72); rl = np.concatenate([rl, rl[:1]]); s.sheet(tube([(x, .278, z) for x, z in rl], .031, 10), .006, '4a2f3a', 'rail', wrap=True, fn=lambda P, N, c, st: wood(0, '190d14')(P, N, c))
    def quil(p):
        d = prism((p[..., 0], p[..., 2]), p[..., 1] - .13, I2, .085, .045); t = p[..., 0] / .155; u = p[..., 2] / .155; a, b = t + u, t - u; g = np.exp(-((a - np.round(a)) ** 2 + (b - np.round(b)) ** 2) / .030); return (smin(d, np.maximum(np.abs(prism((p[..., 0], p[..., 2]), p[..., 1] * 0, I2, 9)) - .045, np.abs(p[..., 1] - .215) - .060), .05) + .022 * g * (p[..., 1] > .16) * (prism((p[..., 0], p[..., 2]), p[..., 1] * 0, I2, 9) < -.09)).astype(F)
    def vp(P, N, c):
        c = velvet(P, N, c); e = prism((P[:, 0].astype(F), P[:, 2].astype(F)), 0 * P[:, 1].astype(F), I2, 9); t, u = P[:, 0] / .155, P[:, 2] / .155; a, b = t + u, t - u; l = np.minimum(np.abs(a - np.round(a)), np.abs(b - np.round(b))); m = e < -.075; c = mixc(c, hx('4a0f24'), .75 * ss(.10, .02, l) * m); c = mixc(c, INK, .6 * ss(.03, .014, l) * m); bt = np.hypot(a - np.round(a), b - np.round(b)); c = mixc(c, hx('e0b45a'), 1. * (bt < .11) * m); c = mixc(c, INK, .85 * ss(.03, .015, np.abs(bt - .125)) * m); pl = np.arctan2(P[:, 0] / 2, P[:, 2]) * 34; return mixc(c, hx('4a0f24'), .55 * (~m) * ss(.18, .06, np.abs(np.mod(pl, 1) - .5)))
    s.part('velvet', quil, vel, hard=False, k=.006, fn=vp, fine=.022)
    pillow(s, (-.44, .305, .0), (.125, .185, .058), rz(-.24) @ rx(-math.pi / 2), 'e9dcd6', 'pil', lambda q, N, c: mixc(mixc(c, hx('b9a0a8'), .8 * (np.abs(np.maximum(np.abs(q[:, 0]) / .125, np.abs(q[:, 1]) / .185) - .80) < .02)), hx('8d2140'), heart2(-q[:, 1], -q[:, 0], .045)))
    L = rx(-.17); at = np.array([0, .455, -.505])                   # the lid, standing on its long side behind the box
    lo = np.array(O)[:, :] * [1.0, 1.0]; lo = lo[::-1] if sum(lo[:, 0] * np.roll(lo[:, 1], -1) - lo[:, 1] * np.roll(lo[:, 0], -1)) < 0 else lo
    lo = even(lo, 96)
    def lid(P, N, c):
        x, y = P[:, 0], P[:, 1]; c = wood(0, '190d14')(P, N, c); ed = -heart_poly(x, y, O2); c = mixc(c, hx('6a4350'), .8 * (np.abs(ed - .050) < .006)); inside = ed > .085; t, u = x / .115, y / .115; a, b = t + u, t - u; l = np.minimum(np.abs(a - np.round(a)), np.abs(b - np.round(b))); bt = np.hypot(a - np.round(a), b - np.round(b)); fr = N[:, 2] > .5; q = mixc(hx(vel) + 0 * P, hx('4a0f24'), .8 * ss(.11, .03, l)); q = mixc(q, hx('e0b45a'), 1. * (bt < .13)); q = mixc(q, INK, .8 * ss(.03, .015, np.abs(bt - .14))); c = np.where((inside & fr)[:, None], q, c); return mixc(c, INK, .85 * fr * ss(.005, .003, np.abs(ed - .085)))
    s.loft(lo, bev(.026, .012), wd, at, L, 'lid', fn=lid, flow=(1, 0, 0))
    m = [(0, .010), (.018, .030), (.022, .018), (.050, .034), (.095, .012), (.074, .006), (.062, -.014), (.044, -.004), (.026, -.022), (.012, -.010), (0, -.034)]; bat = np.array([(x, y) for x, y in m[::-1]] + [(-x, y) for x, y in m[1:-1]]); bat = even(bat, 72)
    s.loft(bat, bev(.007, .004), 'd3d6e2', (.14, .170, .3935), ry(-math.atan2(.17, .72 * 1.38) * -1.0), 'bat', gloss=.8)
    for x in (-.60, .62):
        for z in (1, -1): ball(s, (x, .022, z * (.26 if x < 0 else .22)), .030, 'c9b06a', 'ft', 14, .75, gloss=.7)
    return s
def heart_poly(x, y, O): return prism((x.astype(F), y.astype(F)), 0 * x.astype(F), O, 9)
@prop
def bed_ramp():
    """A little half-pipe: ply on ribs, steel coping, painted sides, a floor cushion in the curve."""
    s = Prop('bed_ramp', .030, 1024, .95, .045); W, D, R, F0 = .74, .40, .44, .27; H = .40
    X = np.concatenate([[-W, -W + .10], -F0 - R * np.sin(np.linspace(1.16, 0, 13)) * .905 / .917 * (W - .10 - F0) / (.44 * .905), [-.12, 0, .12]]); X = np.concatenate([X, -X[:-3][::-1]]); prof = lambda x: .055 + (0 if abs(x) < F0 else (H - .055) * (1 - math.sqrt(max(0, 1 - min(1, (abs(x) - F0) / (W - .10 - F0)) ** 2 * .86))) / (1 - math.sqrt(1 - .86)))
    pts = [(x, prof(x)) for x in X]; Z = np.linspace(-D, D, 9); G = np.array([[(x, y, z) for z in Z] for x, y in pts])
    def ply(P, N, c, st): c = wood(0, '9a6a3c')(P, N, c); c = mixc(c, INK, .7 * ss(.0035, .002, np.abs(P[:, 2])) * (N[:, 1] > 0)); c = mixc(c, INK, .75 * ss(.0035, .002, np.abs(np.abs(P[:, 0]) - F0)) * (N[:, 1] > 0)); w = star2(P[:, 0] - .52, P[:, 2] - .20, .10, 5, .42); c = mixc(c, INK, star2(P[:, 0] - .52, P[:, 2] - .20, .118, 5, .45)); c = mixc(c, hx('ffd15c'), w); c = mixc(c, hx('6b4a34'), .35 * (np.abs(np.sin(P[:, 0] * 9 + P[:, 2] * 13) + np.sin(P[:, 2] * 31)) < .03)); return c
    s.sheet(G[:, ::-1], .026, 'e3b274', 'ply', fn=ply)
    side = [(x, y - .012) for x, y in pts] + [(W, .0), (W * .5, .0), (0, .0), (-W * .5, .0), (-W, .0)]
    def art(P, N, c):
        x, y = P[:, 0], P[:, 1]; q = c.copy(); q = mixc(q, hx('e2683c'), 1. * (y < .10 + .045 * np.sin(x * 13)) ); q = mixc(q, hx('ffd15c'), 1. * (y < .050 + .030 * np.sin(x * 13 + .6))); q = mixc(q, INK, .9 * (ss(.006, .003, np.abs(y - .10 - .045 * np.sin(x * 13))) + ss(.006, .003, np.abs(y - .05 - .030 * np.sin(x * 13 + .6)))))
        for sx in (1, -1): X_, Y_ = x - sx * .60, y - .22; q = mixc(q, INK, star2(X_, Y_, .085, 5, .44)); q = mixc(q, hx('fbf3e3'), star2(X_, Y_, .070, 5, .42))
        return q
    for z in (1, -1): s.part('side%d' % z, lambda p, z=z: prism((p[..., 0], p[..., 1]), p[..., 2] - z * (D + .004), side, .016, .005), '2f7f8a', fine=.018, hard=False, fn=art, flow=(1, 0, 0))
    for x in (1, -1):
        block(s, (x * (W - .012), (H - .02) / 2, 0), D - .01, (H - .03) / 2, .012, 'b27a44', 'end%d' % x, .005, ry(math.pi / 2), fn=wood(2)); s.sheet(tube([(x * (W - .105), H + .006, z) for z in (-D - .035, -D - .034, 0, D + .034, D + .035)], [.004, .021, .021, .021, .004], 12), .005, 'c9d0de', 'cop%d' % x, wrap=True, gloss=.95, fn=chrome)
    def pad(p): y0 = .068 + .30 * np.clip((np.abs(p[..., 0]) - .20) / .32, 0, 1.2) ** 2.2; e = ((np.abs((p[..., 0] + .5 * p[..., 2] * 0) / .15 - np.round(p[..., 0] / .15))) / .10); return smax(smax((np.abs(p[..., 1] - y0 - .055) - .050) * .75, np.abs(p[..., 0]) - .47, .05), np.abs(p[..., 2]) - .34, .06).astype(F) + .010 * np.exp(-e ** 2).astype(F)
    s.part('pad', pad, '41506a', hard=False, k=.006, fn=lambda P, N, c: (lambda q: mixc(mixc(q, INK, .8 * ss(.026, .012, np.abs(P[:, 0] / .15 - np.round(P[:, 0] / .15)))), hx('e2683c'), 1. * (np.abs(np.abs(P[:, 2]) - .27) < .020)))(linen(P, N, c)))
    pillow(s, (-.36, .335, -.04), (.13, .19, .058), rz(-.78) @ rx(-math.pi / 2), 'c8503f', 'pil', lambda q, N, c: mixc(linen(q, N, c), hx('f3e3c4'), 1. * (np.mod(np.floor(q[:, 0] / .044 + 40) + np.floor(q[:, 1] / .044 + 40), 2) == 0))); return s
@prop
def bed_cloud():
    """A hollowed strawberry: seeds, leaf collar behind, cream inside."""
    s = Prop('bed_cloud', .034, 1024, 1, .05); s.feature = 9; rd = 'e2495c'; tp = lambda z: 1 - .26 * np.clip((z + .1) / .7, -.3, 1) ** 2
    def berry(p):
        z = p[..., 2]; k = tp(z); q = p.copy(); q[..., 0] = q[..., 0] / k; d = smin(ellipsoid(q, (0, .20, 0), (.62, .215, .60)), torus(q, (0, .285, 0), .455, .135, 1), .10); return smax(smax(d, -ellipsoid(q, (0, .47, .02), (.42, .285, .42)), .09), .006 - p[..., 1], .03).astype(F)
    def bp(P, N, c):
        a = np.arctan2(P[:, 0], P[:, 2]); inn = ss(.40, .385, np.hypot(P[:, 0] / tp(P[:, 2]), P[:, 2])) * (P[:, 1] > .1); c = mixc(c, hx('ff8f86'), .6 * ss(.30, .42, P[:, 1])); c = mixc(c, hx('b82a48'), .55 * ss(.16, .02, P[:, 1])); row = np.floor(P[:, 1] / .078); n = 18; u = (np.mod(a * n / 2 / np.pi + .5 * np.mod(row, 2), 1) - .5) * .19; w = np.mod(P[:, 1], .078) - .039; e = np.hypot(u / (.0125 * (1 - np.clip(w * 18, -.3, .6))), w / .021); sd = (1 - inn); c = mixc(c, hx('8f1c38'), sd * ss(1.9, 1.5, np.hypot(u / .0125, (w - .003) / .021))); c = mixc(c, hx('ffd97a'), sd * ss(1.05, .95, e)); c = mixc(c, INK, .7 * sd * ss(.16, .08, np.abs(e - 1.08))); return mixc(c, hx('ffe3dc'), inn)
    s.part('berry', berry, rd, hard=False, fn=bp, gloss=.25, flow=lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1))
    def cr(p): q = p.copy(); q[..., 0] = q[..., 0] / tp(p[..., 2]); a = np.arctan2(p[..., 0], p[..., 2]); return smin(ellipsoid(q, (0, .185, .02), (.40, .080, .39)), torus(q, (0, .215, .02), .315, .066 + .010 * np.cos(a * 13), 1), .08).astype(F)
    s.part('cream', cr, 'fff4e2', hard=False, k=.008, fn=lambda P, N, c: mixc(quilt(P, N, c, .14, .84), hx('f3c9b6'), .7 * ss(.10, .03, np.abs(np.mod(np.arctan2(P[:, 0], P[:, 2]) * 13 / 2 / np.pi, 1) - .5)) * (np.hypot(P[:, 0], P[:, 2]) > .29)))
    for i in range(9):
        a = math.pi + (i - 4) * .27; o = np.array([math.sin(a) * .50 , .355 + .02 * (i % 2), math.cos(a) * .47]); d = np.array([math.sin(a) * (.8 + .5 * (i % 2)), .75 - .5 * (i % 2), math.cos(a) * (.7 + .4 * (i % 2))]); s.sheet(leaf(o - d * .06, d, (-math.sin(a), 1, -math.cos(a)), .30 - .012 * abs(i - 4), .088, .95 if i % 2 else .55, .3, 7, 12, .72), .020, ['6ba84e', '5a9445'][i % 2], 'leaf', fn=veins('b5d98a', 5, .025))
    s.sheet(tube(curve([(0, .34, -.50), (.0, .50, -.56), (.03, .60, -.62), (.075, .655, -.67)], 9), [.010, .034, .030, .027, .025, .024, .024, .026, .008], 11), .006, '7fb45a', 'stem', wrap=True)
    pillow(s, (-.17, .345, -.215), (.135, .120, .055), ry(.3) @ rx(-.62) @ rz(.2), 'ffb9c4', 'p1', lambda q, N, c: mixc(c, hx('ffffff'), heart2(q[:, 0], q[:, 1], .055))); 
    c = (.225, .325, .20) if 0 else (.17, .350, -.225); flower(s, c, .115, 'fffaf4', 'ffd34a', 5, (.05, .75, .65)); return s
# ------------------------------------------------------------------ rugs
def ccw(O): O = np.array(O, float); return O if (O[:, 0] * np.roll(O[:, 1], -1) - O[:, 1] * np.roll(O[:, 0], -1)).sum() > 0 else O[::-1]
def outd(O): O_ = [tuple(q) for q in O]; return lambda P: prism((P[:, 0].astype(F), -P[:, 2].astype(F)), 0 * P[:, 0].astype(F), O_, 9)
@prop
def rug_star():
    """A star chart: rings, constellations and the sun's road in gold."""
    sets = [[(-.34, .30), (-.22, .38), (-.10, .33), (-.02, .42), (.10, .38), (-.10, .33), (-.14, .20)], [(.22, .30), (.36, .24), (.44, .10), (.34, .02), (.22, .10), (.22, .30)], [(-.46, .04), (-.36, -.06), (-.42, -.20), (-.28, -.28), (-.36, -.06)], [(.02, -.24), (.14, -.32), (.28, -.28), (.40, -.36), (.28, -.28), (.30, -.14)], [(-.12, -.40), (-.20, -.50), (-.05, -.52)]]
    def fn(P, N, c):
        x, y = P[:, 0], -P[:, 2]; r = np.hypot(x, y); a = np.arctan2(x, y); g = hx('f0c868'); w = hx('fdf3d8'); c = mixc(c, hx('46549a'), .55 * ss(.5, .1, np.hypot(x + .12, y - .10)) * (np.sin(x * 9 + 2 * np.sin(y * 7)) > -.2)); c = mixc(c, hx('1e2450'), 1. * (r > .625)); 
        for q, t in ((.625, .005), (.745, .006), (.60, .0022)): c = mixc(c, g, ss(t + .002, t, np.abs(r - q)))
        k = np.abs(np.mod(a * 72 / 2 / np.pi, 1) - .5); c = mixc(c, g, 1. * (k < .07) * (r > .625) * (r < np.where(np.mod(np.round(a * 72 / 2 / np.pi - .5), 6) == 0, .69, .65)))
        for i in range(12): b = (i + .5) * math.pi / 6; X, Y = x - .690 * math.sin(b), y - .690 * math.cos(b); c = mixc(c, w, star2(X, Y, .030, 4, .26) if i % 3 == 0 else ss(.021, .018, np.hypot(X, Y)) * (ss(.014, .017, np.hypot(X - .010, Y - .004)) if i % 3 == 1 else ss(.010, .012, np.hypot(X, Y))) )
        c = mixc(c, g, .9 * ss(.0045, .003, np.abs(np.hypot(x - .10, y + .05) - .43)) * (np.mod(np.arctan2(x - .1, y + .05) * 16, 1) < .6) * (r < .60))
        for L in sets:
            for (x0, y0), (x1, y1) in zip(L[:-1], L[1:]): d = np.array([x1 - x0, y1 - y0]); n = np.linalg.norm(d); u = np.clip(((x - x0) * d[0] + (y - y0) * d[1]) / n ** 2, 0, 1); c = mixc(c, hx('aebcf0'), .95 * ss(.0045, .003, np.hypot(x - x0 - u * d[0], y - y0 - u * d[1])))
            for i, (x0, y0) in enumerate(L): c = mixc(c, w, star2(x - x0, y - y0, .034 if i % 2 else .046, 4, .28))
        q = np.random.default_rng(4)
        for i in range(60): b, R = q.uniform(0, 6.28), .58 * math.sqrt(q.uniform(0, 1)); c = mixc(c, w, .85 * ss(.0065, .0045, np.hypot(x - R * math.sin(b), y - R * math.cos(b))))
        s_ = np.hypot(x, y); c = mixc(c, g, ss(.105, .10, s_ + .016 * np.cos(a * 12))); c = mixc(c, hx('1e2450'), ss(.005, .003, np.abs(s_ - .066))); return mixc(c, INK, .85 * (np.hypot(x - .024, y - .014) < .008) + .85 * (np.hypot(x + .024, y - .014) < .008) + .8 * ss(.005, .003, np.abs(np.hypot(x, y + .002) - .026)) * (y < -.010))
    return rug('rug_star', circ(.80, 72), '2d3772', fn)
@prop
def rug_berry():
    O = []
    for t in np.linspace(0, 2 * math.pi, 90, endpoint=False): x, y = math.sin(t), math.cos(t); k = 1 - .30 * max(0, -y) ** 1.6; O.append((.66 * x * k * (1 + .06 * (y > 0) * y), .60 * y - .10 * (y < 0) * y * y + .02))
    O = ccw(even(np.array(O), 90)); dO = outd(O)
    def fn(P, N, c):
        x, y = P[:, 0], -P[:, 2]; d = dO(P); c = mixc(c, hx('f2707c'), .55 * ss(.5, .05, np.hypot(x + .18, y - .10))); c = mixc(c, hx('fbe3d8'), 1. * (np.abs(d + .040) < .011)); row = np.floor(y / .150 + .5); u = np.mod(x + .095 * np.mod(row, 2), .190) - .095; w = np.mod(y + .075, .150) - .075; e = np.hypot(u / (.019 * (1 + np.clip(-w * 12, -.5, .4))), w / .032); m = (d < -.085); c = mixc(c, hx('a82540'), m * ss(1.75, 1.45, np.hypot(u / .019, (w - .004) / .032))); c = mixc(c, hx('ffdc84'), m * ss(1.05, .96, e)); return mixc(c, INK, .7 * m * ss(.14, .07, np.abs(e - 1.07)))
    s = rug('rug_berry', O, 'df4258', fn)
    for i in range(7): a = (i - 3) * .52; d = np.array([math.sin(a), 0, -math.cos(a) * .45 + .45 * (abs(i - 3) == 3) + (.55 if i % 2 else .10)]); G = leaf((math.sin(a) * .035, .046 + .003 * (i % 2), -.545), d + [0, .02, 0], (0, 1, 0), .33 - .02 * (i % 2), .082, .06, .06, 7, 12, .72); s.sheet(G, .018, ['6ba84e', '5a9445'][i % 2], 'leaf', fn=veins('b5d98a', 5, .025))
    s.sheet(tube(curve([(0, .050, -.53), (.01, .055, -.62), (.05, .045, -.71)], 8), [.012, .030, .027, .025, .024, .024, .026, .010], 10), .005, '86b95e', 'st', wrap=True); return s
@prop
def rug_flame():
    """Hot-rod flames licking from a dark mat."""
    T = [(-.78, .36), (-.40, .47), (.05, .40), (.56, .47), (.78, .34)]
    def lick(x, y, k, ph): return y - (-.30 + k + .20 * np.abs(((x + ph) / .30) % 2 - 1) ** 1.6 * 2.2 + .06 * np.sin(x * 9 + ph * 7))
    def fn(P, N, c):
        x, y = P[:, 0], -P[:, 2]; y = y + .035 * np.sin(x * 6); X = x + .11 * np.sin((y + .3) * 6)
        for k, ph, col in ((.16, 0, 'c8392e'), (.02, .05, 'f07a2e'), (-.11, .10, 'ffc93c'), (-.23, .15, 'fff0b0')): d = lick(X, y, k, ph); c = mixc(c, hx(col), ss(.004, -.004, d)); c = mixc(c, INK, .9 * ss(.009, .005, np.abs(d)) )
        e = np.maximum(np.abs(x) - .82, np.abs(P[:, 2]) - .52); c = mixc(c, hx('f1e4c8'), 1. * (np.abs(e + .040) < .009)); return mixc(c, INK, .7 * ss(.004, .002, np.abs(np.abs(e + .040) - .010)))
    return rug('rug_flame', rrect(.82, .52, .07, 6), '2b2734', fn)
@prop
def rug_wavy():
    O = ccw([((.70 + .050 * math.cos(t * 9)) * math.copysign(abs(math.cos(t)) ** .72, math.cos(t)) * 1.10, (.70 + .050 * math.cos(t * 9)) * math.copysign(abs(math.sin(t)) ** .72, math.sin(t)) * .74) for t in np.linspace(0, 2 * math.pi, 144, endpoint=False)]); dO = outd(O)
    def fn(P, N, c):
        x, y = P[:, 0], -P[:, 2]; d = dO(P); u = x + .055 * np.sin(y * 9); w = y + .055 * np.sin(x * 9); a, b = u / .165, w / .165; k = np.mod(np.floor(a + 40) + np.floor(b + 40), 2) == 0; c = np.where(k[:, None], hx('fdfaf6'), np.where((np.mod(np.floor(b + 40), 2) == 0)[:, None], hx('b79cf2'), hx('8fd6ee'))); l = np.minimum(np.abs(a - np.round(a)), np.abs(b - np.round(b))) * .165; c = mixc(c, INK, .6 * ss(.0045, .0025, l)); c = np.where((d > -.075)[:, None], hx('f79ad0'), c); c = mixc(c, hx('ffd8ee'), 1. * (np.abs(d + .037) < .007)); return mixc(c, INK, .85 * ss(.006, .0035, np.abs(d + .075)))
    return rug('rug_wavy', O, 'f79ad0', fn, flow=lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1))
@prop
def rug_kilim():
    def fn(P, N, c):
        q = .0125; x, y = (np.floor(P[:, 0] / q) + .5) * q, (np.floor(-P[:, 2] / q) + .5) * q; ax, ay = np.abs(x), np.abs(y); cr, rs, tl, oc, dk = [hx(h) for h in ('f3e2c2', 'b8452f', '2f7a78', 'e0a040', '4a2c38')]
        dia = lambda cx, w, h: np.abs(ax - cx) / w + ay / h
        for cx in (0, .46): 
            for m, col in ((1.0, dk), (.90, cr), (.74, tl), (.56, oc), (.40, rs), (.20, cr)): c = np.where((dia(cx, .235, .335) < m)[:, None], col, c)
        f = np.minimum(np.abs(ax - .23), 9) / .10 + np.abs(ay - .28) / .09; c = np.where((f < 1)[:, None], oc, c); c = np.where((f < .55)[:, None], dk, c)
        e = ay > .375; c = np.where(e[:, None], cr, c); z = np.abs(np.mod(x / .10, 1) - .5) * .10; c = np.where((e & (ay - .385 < z * 1.4) & (ay > .385))[:, None], rs, c); c = np.where((ay > .470)[:, None], tl, c); g = ax > .705; c = np.where(g[:, None], cr, c); zz = np.abs(np.mod(y / .125 + .5, 1) - .5) * .125; c = np.where((g & (np.abs(ax - .755) + zz < .045))[:, None], tl, c); c = np.where((g & (np.abs(ax - .755) + zz < .020))[:, None], oc, c); c = np.where((np.abs(ax - .712) < .008)[:, None], dk, c); c = np.where((np.abs(ay - .380) < .007)[:, None], dk, c)
        r = np.mod(P[:, 2] / q, 1); s_ = np.mod(P[:, 0] / q + .5 * np.floor(P[:, 2] / q), 1); c = c * (1 - .14 * (r < .25) - .10 * (s_ < .18))[:, None]; wn = np.sin(P[:, 0] * 7 + 2 * np.sin(P[:, 2] * 9)); return c * (1 + .05 * wn)[:, None]
    return rect_rug('rug_kilim', .82, .52, 'b8452f', fn, tc='f3e2c2')
# ------------------------------------------------------------------ plants
def foot3(s, r, h, col='8a5a33'):
    for i in range(3): a = i * 2 * math.pi / 3 + .5; rod(s, (r * math.sin(a) * 1.15, 0, r * math.cos(a) * 1.15), (r * math.sin(a) * .8, h, r * math.cos(a) * .8), .010, .016, col, 'ft')
@prop
def pl_fern():
    s = Prop('pl_fern', .030, 1024, .75, .03); s.box = ((-.30, -.02, -.30), (.30, .42, .30)); foot3(s, .13, .10); s.part('stand', lambda p: cyl(p, (0, .095, 0), .150, .014, .006), 'a5672f', fine=.016, fn=wood(0)); pot(s, '5f8f9a', .20, .155, .78, .045, y0=.108, fn=lambda P, N, c: mixc(mixc(c, hx('f3ead8'), 1. * (np.abs(P[:, 1] - .195 - .018 * np.sin(np.arctan2(P[:, 0], P[:, 2]) * 11)) < .010)), hx('f2c46a'), 1. * (np.abs(P[:, 1] - .150) < .006)))
    r = np.random.default_rng(3); q = 0
    for k, (n, e, L) in enumerate(((11, .18, .50), (9, .62, .46), (6, 1.05, .40))):
        for i in range(n):
            a = 2 * math.pi * (i + .5 * k + r.uniform(-.15, .15)) / n; d = np.array([math.sin(a), 0, math.cos(a)]); LL = L * r.uniform(.88, 1.1); M = 15; P = []; p = np.array([0, .29, 0]) + d * .03; an = e + .55
            for j in range(M): P.append(p.copy()); an -= (2.0 + .5 * (k == 0)) / M; p = p + (d * math.cos(an) + np.array([0, 1, 0]) * math.sin(an)) * LL / M
            P = np.array(P); s.sheet(tube(P, np.linspace(.0055, .002, M), 5), .002, '5d8a4a', 'st', wrap=True, ink=.35); sd = np.cross(d, [0, 1, 0]); col = ['5fa04e', '76b45c', '4c8a48'][(i + k) % 3]
            for sg in (1, -1):                                       # each side of the frond is one toothed sheet
                m = 43; G = np.zeros((m, 3, 3))
                for u in range(m):
                    t = u / (m - 1); x = t * (M - 1); h = min(int(x), M - 2); b = P[h] + (P[h + 1] - P[h]) * (x - h); T_ = P[h + 1] - P[h]; T_ /= np.linalg.norm(T_); w = .078 * math.sin(math.pi * min(1, .12 + .88 * t)) ** .75 * (.30 + .70 * abs(math.sin(t * 14 * math.pi)) ** .8); up_ = np.cross(sd, T_)
                    for v_ in range(3): f = v_ / 2; G[u, v_] = b + sg * sd * w * f + T_ * w * f * .55 - up_ * -1 * w * f * f * .30 * -1
                s.sheet(G if sg > 0 else G[:, ::-1], .0045, col, 'fr', ink=.45, fn=lambda P_1, N, c, st, sg=sg: (lambda f: mixc(mixc(c * (1 - .28 * ss(.35, .0, f))[:, None], hx('b9e08a'), .45 * ss(.7, 1, f)), INK, .55 * ss(.13, .05, np.abs(np.mod(st[:, 0] * 14 + .5, 1) - .5) * -1 + .5) * (f > .1)))(st[:, 1] if sg > 0 else 1 - st[:, 1]))
    return s
def tulip(s, top, r, col, i=0, tip='fff3e0', dark=.22):
    for lay, n_ in ((0, 3), (1, 3)):
        for q in range(n_): b = q * 2 * math.pi / n_ + lay * math.pi / 3 + i; o = np.array([math.sin(b), 0, math.cos(b)]); s.sheet(leaf(top + o * r * .10 - [0, r * .05, 0], o * (.80 if lay == 0 else .62) + np.array([0, 1, 0]), -o, r * 1.65, r * .74, -.70 if lay == 0 else -.62, .60, 7, 9, .62), r * .10, col, 'pet', fn=lambda P, N, c, st: mixc(mixc(c * (1 - dark * ss(.40, .0, st[:, 1]))[:, None], hx(tip), .55 * ss(.82, 1, st[:, 1])), c * .72, .6 * ss(.035, .015, np.abs(st[:, 0] - .5))), ink=.7)
@prop
def pl_tulips():
    s = Prop('pl_tulips', .024, 1024, .85, .028); s.box = ((-.2, -.02, -.2), (.2, .40, .2))
    s.sheet(turn(0, 0, [(0, .004), (0, .072), (.012, .080), (.05, .108), (.11, .122), (.17, .100), (.215, .062), (.240, .056), (.262, .074), (.266, .068), (.24, .046), (.236, .004)], 44, 5), .005, 'fbf6ee', 'vase', wrap=True, gloss=.6, fn=lambda P, N, c, st: (lambda a, y: mixc(mixc(mixc(mixc(c, hx('4f7fc4'), 1. * (np.abs(y - .215) < .006) + 1. * (np.abs(y - .030) < .006) + (y > .250)), hx('4f7fc4'), ss(1.1, 1.0, np.hypot(np.mod(a * 5 / 2 / np.pi + .5, 1) - .5, (y - .118) / .30) / (.17 + .05 * np.cos(np.arctan2(np.mod(a * 5 / 2 / np.pi + .5, 1) - .5, (y - .118) / .30) * 6)))), hx('ffd15c'), ss(.055, .045, np.hypot(np.mod(a * 5 / 2 / np.pi + .5, 1) - .5, (y - .118) / .30))), hx('7fb0dc'), .9 * ss(.05, .035, np.abs(np.mod(a * 5 / 2 / np.pi, 1) - .5 - .22 * np.sin((y - .118) * 45))) * (np.abs(y - .118) < .075)))(np.arctan2(P[:, 0], P[:, 2]), P[:, 1]))
    r = np.random.default_rng(1); cols = ['e8607a', 'f7a6b6', 'ffc84a', 'fbf3ea', 'c879d0']
    for i in range(11):
        a = i * 2.39996 + .4; R = .030 + .021 * math.sqrt(i) * 1.9; h = .555 - .017 * i + .018 * (i % 3); top = np.array([math.sin(a) * R * 1.35, h, math.cos(a) * R * 1.35]); stem(s, [(math.sin(a) * .018, .23, math.cos(a) * .018), (math.sin(a) * R * .8, .36, math.cos(a) * R * .8), top], .0078, '7fae5f'); tulip(s, top, .060, cols[i % 5], i)
    for i in range(9): a = i * .698 + .15; s.sheet(leaf((math.sin(a) * .030, .235, math.cos(a) * .030), (math.sin(a) * .62, 1, math.cos(a) * .62), (-math.sin(a), .3, -math.cos(a)), .28 + .03 * (i % 3), .034, .75, .45, 5, 12, .8), .007, ['7fae63', '6b9a55'][i % 2], 'leaf', fn=veins('b5d48e', .01, .02), ink=.8)
    return s
def rose(s, c, r, col, dark, up=(0, 1, .4), seed=0, edge=None):
    """A rose: a tight spiral heart and rings of rolled petals."""
    c = np.array(c, float); u = np.array(up, float); u /= np.linalg.norm(u); a = np.cross(u, [.01, 0, 1]); a /= np.linalg.norm(a); b = np.cross(u, a)
    for lay, (n, e, L, W) in enumerate(((3, 1.42, .72, .42), (4, 1.12, .88, .52), (5, .74, 1.0, .60), (6, .30, 1.02, .64))):
        for i in range(n): t = 2 * math.pi * (i + .5 * lay) / n + seed; o = a * math.cos(t) + b * math.sin(t); d = o * math.cos(e) + u * math.sin(e); s.sheet(leaf(c + o * r * .10 * lay - u * r * .10 * lay, d, u if e < .9 else -o, r * L, r * W, -.75 if lay < 2 else -.35, .55 if lay < 2 else .35, 5, 7, .50), r * .085, col, 'rp', fn=lambda P, N, q, st: mixc(mixc(q, hx(dark), .75 * ss(.75, .10, st[:, 1])), hx(edge or 'ffffff'), (.55 if edge else .2) * ss(.86, .98, st[:, 1])), ink=.7)
@prop
def pl_blackrose():
    s = Prop('pl_blackrose', .024, 1024, .85, .028); s.box = ((-.24, -.02, -.24), (.24, .32, .24)); ir = '2f2935'
    s.sheet(turn(0, 0, [(0, .004), (0, .090), (.016, .094), (.030, .058), (.050, .030), (.068, .040), (.085, .092), (.125, .135), (.175, .146), (.205, .138), (.222, .160), (.236, .162), (.236, .146), (.205, .124), (.204, .004)], 44, 4), .005, '3a3344', 'urn', wrap=True, gloss=.45, fn=lambda P, N, c, st: (lambda a, y: mixc(mixc(mixc(c, hx('c79a4c'), 1. * (np.abs(y - .192) < .006) + 1. * (np.abs(y - .088) < .004)), hx('8d2a42'), 1. * (np.abs(np.mod(a * 6 / 2 / np.pi, 1) - .5) * 2 < .55 - np.abs(y - .142) / .055)), hx('c79a4c'), ss(.07, .04, np.abs(np.abs(np.mod(a * 6 / 2 / np.pi, 1) - .5) * 2 - .68 + np.abs(y - .142) / .055)) * (np.abs(y - .142) < .036)))(np.arctan2(P[:, 0], P[:, 2]), P[:, 1]))
    for x in (1, -1): bar(s, [(x * .130, .115, 0), (x * .185, .130, 0), (x * .200, .180, 0), (x * .160, .200, 0)], .0085, ir, 'hd', 8, 14, gloss=.5)
    s.part('soil', lambda p: ellipsoid(p, (0, .200, 0), (.140, .020, .140)), '2f2228', fine=.016, hard=False); r = np.random.default_rng(8)
    for i in range(9):
        a = i * 2.39996; R = [0, .11, .12, .125, .115, .20, .20, .20, .20][i] if i else 0; h = .585 - .10 * (R / .12) ** 1.1 + .02 * (i % 2); top = np.array([math.sin(a) * R, h, math.cos(a) * R]); P = stem(s, [(math.sin(a) * .03, .20, math.cos(a) * .03), (math.sin(a) * R * .55, .20 + (h - .2) * .55, math.cos(a) * R * .55), top], .0085, '4a4a38'); rose(s, top + [0, .008, 0], .088 if i < 5 else .076, '3a2438' if i % 3 else '5a1a30', '140a14', (math.sin(a) * R * 3.4, 1, math.cos(a) * R * 3.4 + .25), i, 'a04a6c')
        for j in (3, 5, 7): b = a + j * 1.9; s.sheet(leaf(P[j], (math.sin(b), .35, math.cos(b)), (0, 1, 0), .105, .036, .45, .3, 5, 8, .72), .006, ['3f5f48', '33503f'][j % 2], 'lf', fn=veins('7fa070', 4, .03), ink=.7); q = P[j] + (P[j + 1] - P[j]) * .5; s.sheet(tube([q, q + np.array([math.sin(b + 2), .5, math.cos(b + 2)]) * .020], [.005, .0006], 5), .002, '6d3346', 'th', wrap=True, ink=.4)
    return s
def pad_leaves(s, c, R, n, col, seed, L=.045, W=.020, flat=.55, tag='pl', cols=None):
    """A cloud of leaves over a flattened dome."""
    r = np.random.default_rng(seed); c = np.array(c, float); s.part(tag + str(seed), lambda p: ellipsoid(p, tuple(c), (R * .86, R * flat * .74, R * .86)) + .006 * np.sin(p[..., 0] * 70) * np.sin(p[..., 1] * 80 + 1) * np.sin(p[..., 2] * 75), cols[2] if cols else col, k=.02, fine=.016, hard=False, seam=0)
    for i in range(n):
        y = 1 - 1.55 * (i + .5) / n; a = i * 2.39996; q = math.sqrt(max(0, 1 - y * y)); o = np.array([q * math.sin(a), y, q * math.cos(a)]); p = c + o * [R * .84, R * flat * .72, R * .84]; d = o * [1, .6, 1] + np.array([0, .30, 0]) + r.normal(0, .30, 3); s.sheet(leaf(p, d, o + [0, .5, 0], L * r.uniform(.8, 1.25), W, .35, .3, 3, 5, .7), .005, (cols or [col])[i % len(cols or [col])], tag, ink=.5, fn=lambda P, N, k, st: mixc(mixc(k * (1 - .25 * ss(.4, 0, st[:, 1]))[:, None], hx('d2ec9a'), .35 * ss(.7, 1, st[:, 1])), INK, .5 * ss(.06, .03, np.abs(st[:, 0] - .5))))
@prop
def pl_bonsai():
    s = Prop('pl_bonsai', .022, 1024, .8, .026); s.box = ((-.32, -.02, -.24), (.32, .52, .24)); gl = '3f6f8a'
    for x in (1, -1):
        for z in (1, -1): block(s, (x * .125, .012, z * .070), .024, .012, .018, gl, 'ft', .005)
    s.part('tray', lambda p: np.maximum(box(p, (0, .056, 0), (.180 + .0, .036, .118), .022) - .0, -box(p, (0, .105, 0), (.164, .040, .102), .016)), gl, gloss=.6, hard=False, fine=.012, fn=lambda P, N, c: mixc(mixc(c, hx('a9d0d6'), .8 * (P[:, 1] > .084)), hx('24485e'), .6 * ss(.05, .024, P[:, 1])))
    s.part('moss', lambda p: ellipsoid(p, (-.02, .078, 0), (.160, .030, .098)) - .004 * np.sin(p[..., 0] * 120) * np.sin(p[..., 2] * 110), '7fa84a', fine=.013, hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('b4d06a'), .8 * (np.sin(P[:, 0] * 160) * np.sin(P[:, 2] * 170 + 1) > .35)), hx('8a6a4a'), ss(.115, .135, np.abs(P[:, 0] + .02))))
    for i, (x, z, r) in enumerate(((.115, .040, .026), (.085, .068, .017), (-.12, .055, .020))): s.part('st%d' % i, lambda p, x=x, z=z, r=r: ellipsoid(p, (x, .098, z), (r, r * .75, r * .85)), 'b9b4b8', fine=.010, hard=False)
    tr = lambda P, N, c, st: mixc(mixc(c, hx('4a2c20'), .7 * ss(.35, .8, np.sin(st[:, 0] * 44 + st[:, 1] * 16 + 2 * np.sin(st[:, 1] * 21)))), hx('c89a6c'), .5 * ss(.5, .9, N[:, 0] * -.5 + N[:, 2] * .6))
    T = curve([(-.035, .085, 0), (.030, .150, .010), (.065, .215, .010), (.020, .285, 0), (-.045, .345, -.005), (-.020, .410, 0), (.010, .455, 0)], 34); s.sheet(tube(T, np.linspace(1, 0, 34) ** .8 * .032 + .010, 14), .005, '7d4f36', 'trunk', wrap=True, fn=tr)
    for i, d in enumerate(((-.09, .02), (.03, .07), (-.05, -.06), (-.01, .055))): s.sheet(tube(curve([(-.030, .112, 0), (-.035 + d[0] * .5, .096, d[1] * .5), (-.035 + d[0], .080, d[1])], 6), [.020, .017, .013, .010, .007, .003], 8), .004, '7d4f36', 'root', wrap=True, fn=tr)
    cs = ['5f9a4a', '78b25a', '4a8044']
    for i, (p0, p1, R, n) in enumerate((((.060, .215, .01), (.185, .275, .020), .100, 90), ((-.035, .335, 0), (-.170, .370, .010), .105, 95), ((.0, .30, 0), (.055, .345, -.075), .080, 50), ((-.02, .410, 0), (.010, .485, 0), .115, 110))):
        m = (np.array(p0) + p1) / 2 + [0, .012, 0]; s.sheet(tube(curve([p0, m, p1], 8), np.linspace(.013, .006, 8), 8), .003, '7d4f36', 'br', wrap=True, fn=tr); pad_leaves(s, np.array(p1) + [0, .012, 0], R, n, cs[0], 20 + i, .042, .017, .55, cols=cs)
    return s
@prop
def pl_olive():
    s = Prop('pl_olive', .030, 1024, .75, .03); s.box = ((-.30, -.02, -.30), (.30, 1.25, .30)); pot(s, 'e9dcc6', .27, .185, .78, .05, gloss=0, fn=lambda P, N, c: mixc(mixc(c, hx('c98d6a'), .9 * (np.abs(P[:, 1] - .135) < .032) * (np.abs(np.mod(np.arctan2(P[:, 0], P[:, 2]) * 9 / 2 / np.pi, 1) - .5) * 2 < 1 - np.abs(P[:, 1] - .135) / .032)), INK, .5 * ss(.004, .002, np.abs(np.abs(P[:, 1] - .135) - .038))))
    tr = lambda P, N, c, st: mixc(mixc(c, hx('5a4438'), .75 * ss(.3, .8, np.sin(st[:, 0] * 38 + st[:, 1] * 12 + 2 * np.sin(st[:, 1] * 17)))), hx('d9c2a4'), .5 * ss(.5, .9, N[:, 0] * -.5 + N[:, 2] * .6)); T = curve([(0, .22, 0), (.018, .40, .008), (-.018, .58, 0), (.012, .76, 0), (0, .88, 0)], 24); s.sheet(tube(T, np.linspace(.034, .018, 24), 12), .006, 'a08870', 'tr', wrap=True, fn=tr); r = np.random.default_rng(5); cs = ['8fa876', '7a9664', 'a9bc8c', '6b8a5c']
    for i in range(19):
        a = i * 2.39996; e = -.15 + 1.5 * (i / 18); d = np.array([math.sin(a) * math.cos(e), math.sin(e) * .95 + .10, math.cos(a) * math.cos(e)]); o = T[14 + int(9 * i / 18)]; L = r.uniform(.27, .36) * (1.06 - .22 * (i / 18)); P = curve([o, o + d * L * .5 + [0, .03, 0], o + d * L + [0, -.015, 0]], 11); s.sheet(tube(P, np.linspace(.010, .0035, 11), 6), .003, '8f7a62', 'br', wrap=True, ink=.5)
        for j in range(2, 11):
            t_ = P[min(j + 1, 10)] - P[j - 1]; t_ /= np.linalg.norm(t_); sd = np.cross(t_, [0, 1, 0]); sd /= np.linalg.norm(sd) + 1e-9
            for sg in (1, -1): b = t_ * .75 + sg * sd * .85 + np.array([0, r.uniform(-.1, .5), 0]); s.sheet(leaf(P[j], b, (0, 1, 0) + 0 * b, r.uniform(.080, .105), .0165, .25, .25, 3, 5, .62), .005, cs[(i + j + (sg > 0)) % 4], 'lf', ink=.5, fn=lambda Q, N, c, st: mixc(mixc(c, hx('dfe8c4'), .7 * ss(.10, .05, np.abs(st[:, 0] - .5))), hx('c4d0b4'), .5 * (N[:, 1] < -.2)))
            if j % 4 == 0 and i % 2 == 0: ball(s, P[j] + [.010, -.026, .010], .0165, ['4a3a52', '7a8a4a'][i // 2 % 2], 'ol', 10, 1.35, gloss=.7, ink=.6)
        s.sheet(leaf(P[-1], d, (0, 1, 0), .10, .017, .3, .25, 5, 6, .62), .005, cs[i % 4], 'lf', ink=.5)
    return s
