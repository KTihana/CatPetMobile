"""Things for the four games, the comet opening and the park. y = 0 is the floor unless a line says otherwise."""
from prop import *
P_ = {}
def prop(f): P_[f.__name__] = f; return f
def ring_flow(P, N): return np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1)
def _b(d, w, e=.004): return ss(w + e, w - e, np.abs(d))
def ang(P): return np.arctan2(P[:, 0], P[:, 2])
def turned(s, name, pts, col, fn=None, gloss=.5, c=(0, 0, 0), glow=0, n=44, op=.5):
    """Exact pottery: a (radius, height) outline from the foot, up the outside, over the rim and in."""
    q = [np.array(a, float) for a in pts if a[0] > 0]; L = []
    for a, b in zip(q[:-1], q[1:]): k = max(1, int(np.ceil(np.linalg.norm(b - a) / .035))); L += [a + (b - a) * j / k for j in range(k)]
    L = np.array(L + [q[-1]]); M = L.copy()
    for _ in range(2): M[1:-1] = .5 * M[1:-1] + .25 * (M[:-2] + M[2:])
    g = (lambda P, N, c_: fn(np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1), np.stack([N[:, 0], N[:, 2], -N[:, 1]], 1), c_)) if fn else None
    s.loft(circ(1, n), [(r - 1, h) for r, h in M], col, c, FLAT, name, g, gloss, glow, flow=ring_flow, op=op)
# ------------------------------------------------------------------ things that break
@prop
def br_vase():
    s = Prop('br_vase', .024, 512, 1, .03)
    def fn(P, N, c):
        y = P[:, 1]; a = ang(P); c = mixc(c, hx('f6ecd6'), _b(y - .27, .105)); q = np.mod(a * 5 / 2 / np.pi, 1) - .5; r = np.hypot(q * .30, y - .27); t = np.arctan2(q * .30, y - .27); c = mixc(c, hx('d9503f'), ss(1.05, .95, r / (.050 + .016 * np.cos(t * 5)))); c = mixc(c, hx('f2c14e'), ss(.017, .013, r)); return mixc(c, INK, .85 * (_b(y - .378, .004) + _b(y - .162, .004)) + .8 * _b(y - .53, .004))
    turned(s, 'v', [(0, 0), (.10, 0), (.115, .03), (.17, .16), (.20, .28), (.165, .40), (.085, .49), (.080, .56), (.135, .63), (.115, .63), (.060, .56), (.060, .50), (0, .48)], '2f7f8c', fn); return s
@prop
def br_mug():
    s = Prop('br_mug', .020, 512, 1, .025); fn = lambda P, N, c: mixc(mixc(c, hx('fff3dc'), 1. * (np.abs(P[:, 1] - .16 - .022 * np.sign(np.sin(ang(P) * 8))) < .028)), hx('5a3a2c'), 1. * (P[:, 1] > .235) * (np.hypot(P[:, 0], P[:, 2]) < .115))
    turned(s, 'm', [(0, 0), (.115, 0), (.135, .02), (.140, .30), (.115, .30), (.112, .24), (0, .24)], 'e8874a', fn); s.part('h', lambda p: torus(p, (.165, .155, 0), .075, .023, 2), 'e8874a', k=.02, gloss=.5, hard=False); return s
@prop
def br_books():
    s = Prop('br_books', .015, 512, .9, .03); y = 0
    for i, (c, h, a, w) in enumerate([('b9402f', .062, .10, .23), ('2f6d78', .050, -.16, .21), ('e2a63c', .070, .28, .20), ('5a4a7a', .045, -.05, .17)]):
        R = ry(a); s.part('c%d' % i, lambda p, y=y, h=h, w=w, R=R: smax(box(p, (0, y + h, 0), (w, h, .15), .014, R), -box(p, (.03, y + h, .02), (w, h - .016, .15), .003, R), .003), c, hard=False); s.part('p%d' % i, lambda p, y=y, h=h, w=w, R=R: box(p, (0, y + h, 0), (w - .02, h - .016, .138), .004, R), 'fbf0d8', hard=False, seam=0, fn=lambda P, N, q: mixc(q, hx('b59f86'), .7 * (np.mod(P[:, 1], .014) < .003) * (np.abs(N[:, 1]) < .5))); y += h * 2
    return s
@prop
def br_lamp():
    s = Prop('br_lamp', .026, 512, 1, .03); turned(s, 'b', [(0, 0), (.13, 0), (.135, .03), (.05, .06), (.035, .10), (.085, .17), (.085, .22), (.030, .29), (.022, .40), (0, .40)], '7a4a7c')
    turned(s, 'sh', [(.215, .345), (.228, .345), (.135, .60), (.12, .60), (.10, .585)], 'f6cf7a', lambda P, N, c: mixc(mixc(c, hx('fff0c0'), .7 * ss(.60, .40, P[:, 1])), hx('c8503f'), _b(P[:, 1] - .365, .012) + _b(P[:, 1] - .592, .010)), 0); return s
@prop
def br_bowl():
    """Fishbowl: water, gravel, weed, one unbothered fish."""
    s = Prop('br_bowl', .022, 512, .9, .03)
    def fn(P, N, c):
        x, y = P[:, 0], P[:, 1]; z = P[:, 2]; w = y < .31 + .010 * np.sin(ang(P) * 5); c = mixc(c, hx('7fd0e2'), 1. * w); c = mixc(c, hx('e9d3a0'), 1. * (y < .075 + .012 * np.sin(ang(P) * 9))); f = z > 0
        for k in (-.13, .15): c = mixc(c, hx('4f9a5c'), _b(x - k - .02 * np.sin(y * 40), .013) * (y > .06) * (y < .24) * f)
        c = mixc(c, INK, ss(1.13, 1.08, np.hypot((x + .01) / .075, (y - .20) / .050)) * f); c = mixc(c, INK, f * ss(.007, 0, np.maximum(np.abs(y - .20) - (x - .045) * .62, x - .135))); c = mixc(c, hx('f08a3c'), ss(1, .95, np.hypot((x + .01) / .075, (y - .20) / .050)) * f); c = mixc(c, hx('f08a3c'), f * ss(.002, -.004, np.maximum(np.abs(y - .20) - (x - .05) * .55, x - .128)))
        c = mixc(c, hx('ffffff'), f * ss(.020, .017, np.hypot(x + .05, y - .212))); c = mixc(c, INK, f * ss(.009, .007, np.hypot(x + .052, y - .210)))
        for bx, by, r in ((-.10, .26, .012), (-.08, .285, .008), (.10, .265, .010)): c = mixc(c, hx('f4fdff'), f * ss(r, r * .7, np.hypot(x - bx, y - by)))
        return mixc(c, INK, .8 * _b(y - .312, .004) * (N[:, 1] < .8))
    turned(s, 'g', [(0, 0), (.12, 0), (.205, .08), (.235, .19), (.205, .31), (.150, .37), (.165, .40), (.135, .40), (.120, .37), (.10, .33), (0, .33)], 'd4eef2', fn, .9); return s
@prop
def br_pot():
    s = Prop('br_pot', .024, 512, 1, .03); turned(s, 'p', [(0, 0), (.115, 0), (.155, .19), (.18, .19), (.18, .25), (.145, .25), (.14, .22), (0, .22)], 'c9653f', lambda P, N, c: mixc(mixc(c, hx('f3dcc0'), 1. * (np.abs(P[:, 1] - .10 - .02 * np.sign(np.sin(ang(P) * 9))) < .010)), hx('4a3128'), 1. * (np.hypot(P[:, 0], P[:, 2]) < .135) * (P[:, 1] > .20)), 0)
    for i in range(9): a = i * 2.4; u = .35 + .10 * i; d = np.array([math.sin(a), u, math.cos(a)]); s.sheet(leaf((math.sin(a) * .03, .215, math.cos(a) * .03), d, (-d[0], .6, -d[2]), .27 - .012 * i, .050, .35, .4, 5, 8, .7), .009, ['5c9a54', '7fae63', '4a8048'][i % 3], 'l', fn=lambda P, N, c, st: mixc(c, hx('b9d98a'), .8 * ss(.10, .05, np.abs(st[:, 0] - .5))), ink=.8)
    return s
@prop
def br_teapot():
    s = Prop('br_teapot', .022, 512, 1, .03); f = lambda P, N, c: mixc(mixc(c, hx('ffffff'), 1. * (np.hypot((np.mod(ang(P) * .19 + .03 * np.floor(P[:, 1] / .065), .065) - .0325), np.mod(P[:, 1], .065) - .0325) < .014)), hx('c04a5a'), 0 * P[:, 0])
    turned(s, 'b', [(0, 0), (.10, 0), (.18, .07), (.195, .16), (.15, .25), (.08, .285), (0, .29)], 'e88a98', f); s.part('sp', lambda p: chain(p, [(-.15, .10, 0), (-.24, .15, 0), (-.27, .25, 0), (-.31, .275, 0)], [.045, .034, .026, .024], .02), 'e88a98', k=.03, gloss=.5, hard=False); s.part('h', lambda p: chain(p, [(.15, .23, 0), (.26, .24, 0), (.29, .15, 0), (.17, .07, 0)], [.022] * 4, .015), 'fff3e0', gloss=.5, hard=False); s.part('k', lambda p: ellipsoid(p, (0, .315, 0), (.035, .035, .035)), 'fff3e0', gloss=.5, hard=False); return s
@prop
def br_plates():
    s = Prop('br_plates', .020, 512, .9, .03); cs = ['fbf3e4', '9fcbd4', 'f2b84b', 'fbf3e4', 'e88a72']
    for i in range(5): dx = .012 * math.sin(i * 2.1); s.loft(circ(.185 + .008 * (i % 2), 40), bev(.014, .010), cs[i], (dx, .018 + i * .034, .01 * math.cos(i * 3)), FLAT, 'p%d' % i, gloss=.5, fn=lambda P, N, c: mixc(c, hx('3f6f9e'), _b(np.hypot(P[:, 0], P[:, 1]) - .150, .006)))
    return s
@prop
def br_jar():
    s = Prop('br_jar', .024, 512, 1, .03)
    def fn(P, N, c):
        x, y = P[:, 0], P[:, 1]; f = P[:, 2] > 0
        for sx in (1, -1): c = mixc(c, INK, f * ss(1.05, .95, np.hypot((x - sx * .065) / .020, (y - .20) / .028)))
        c = mixc(c, hx('d9707a'), f * ss(1.05, .95, np.hypot(x / .016, (y - .165) / .011))); return mixc(c, INK, f * .9 * ss(.007, .004, np.abs(np.hypot(np.abs(x) - .022, y - .148) - .022)) * (y < .148))
    turned(s, 'j', [(0, 0), (.13, 0), (.175, .05), (.18, .22), (.14, .30), (0, .30)], 'f0b65c', fn); turned(s, 'lid', [(0, .30), (.15, .30), (.155, .33), (.05, .37), (0, .37)], '8a5236')
    for x in (1, -1): s.part('e%d' % x, lambda p, x=x: capsule(p, (x * .09, .345, 0), (x * .125, .415, 0), .040, .012), '8a5236', gloss=.5, hard=False)
    return s
def shard(id, col, k):
    @prop
    def f():
        s = Prop(id, .016, 256, .9, 0); o = [[(-.09, -.05), (.07, -.07), (.10, .03), (-.01, .09)], [(-.06, -.08), (.08, -.02), (-.02, .10)]][k]; s.loft(np.array(o), bev(.014, .006), col, (0, 0, 0), None, 's', lambda P, N, c: mixc(c, hx('fff6e6'), 1. * (np.abs(N[:, 2]) < .5)), gloss=.5); return s
    f.__name__ = id; P_[id] = f
for i, (c, k) in enumerate((('2f7f8c', 0), ('e8874a', 1), ('c9653f', 0), ('f0b65c', 1), ('e88a98', 0), ('bfe6ee', 1))): shard('br_shard%d' % i, c, k)
P_.pop('f', None)
@prop
def br_fish():
    s = Prop('br_fish', .009, 256, .9, .02); s.part('b', lambda p: smin(ellipsoid(p, (0, 0, 0), (.10, .065, .042)), ellipsoid(p, (.125, 0, 0), (.045, .070, .014)), .04), 'f08a3c', hard=False, fn=lambda P, N, c: mixc(mixc(mixc(c, hx('fff3dc'), 1. * (np.abs(P[:, 0]) < .018)), hx('ffffff'), ss(.022, .018, np.hypot(P[:, 0] + .06, P[:, 1] - .015))), INK, ss(.011, .008, np.hypot(P[:, 0] + .062, P[:, 1] - .015)))); return s
# ------------------------------------------------------------------ Crashy Cats: things to run along (top at y = 0, left end at x = 0, 2 long)
@prop
def cr_shelf():
    s = Prop('cr_shelf', .030, 1024, .9, .045); s.part('pl', lambda p: box(p, (1, -.045, 0), (1.0, .045, .34), .008), 'b57a45', fn=wood(0), flow=(1, 0, 0)); s.part('lip', lambda p: box(p, (1, -.060, .345), (1.0, .055, .018), .008), '9a6236', fn=wood(0), flow=(1, 0, 0))
    for x in (.35, 1.65): s.part('b%d' % (x > 1), lambda p, x=x: np.minimum(capsule(p, (x, -.11, .22), (x, -.42, -.30), .030), np.minimum(box(p, (x, -.30, -.31), (.03, .19, .022), .01), box(p, (x, -.112, -.03), (.03, .022, .29), .01))), '3a3040', gloss=.4, hard=False)
    return s
@prop
def cr_counter():
    s = Prop('cr_counter', .034, 1024, .9, .05); s.part('top', lambda p: box(p, (1, -.045, 0), (1.0, .045, .42), .012), 'f4e7cf', gloss=.4, flow=(1, 0, 0), fn=lambda P, N, c: mixc(c, hx('c9b59a'), .7 * (np.sin(P[:, 0] * 31 + 4 * np.sin(P[:, 2] * 13 + P[:, 0] * 5)) > .92))); s.part('body', lambda p: box(p, (1, -.66, -.03), (.985, .57, .34), .01), '4f8a86', flow=(0, 1, 0)); s.part('kick', lambda p: box(p, (1, -1.27, -.06), (.97, .06, .30), .008), '2c3a44', flow=(1, 0, 0))
    for i, x in enumerate((.50, 1.50)):
        s.part('dr%d' % i, lambda p, x=x: box(p, (x, -.225, .315), (.44, .100, .016), .010), '5f9d97', flow=(1, 0, 0), fn=lambda P, N, q, x=x: q)
        s.part('kn%d' % i, lambda p, x=x: capsule(p, (x - .10, -.225, .36), (x + .10, -.225, .36), .020), 'd9a43a', gloss=.8, hard=False)
        s.part('do%d' % i, lambda p, x=x: np.maximum(box(p, (x, -.76, .315), (.44, .40, .016), .010), -box(p, (x, -.76, .345), (.34, .30, .022), .004)), '5f9d97'); s.part('kd%d' % i, lambda p, x=x, i=i: ellipsoid(p, (x + (.36 if i == 0 else -.36), -.62, .35), (.028, .028, .024)), 'd9a43a', gloss=.8, hard=False)
    return s
@prop
def cr_table():
    s = Prop('cr_table', .034, 1024, .9, .05); s.part('cloth', lambda p: box(p, (1, -.030, 0), (1.0, .030, .42), .014), 'f7ead2', hard=False, flow=(1, 0, 0), fn=lambda P, N, c: mixc(mixc(c, hx('d9604a'), .55 * (np.mod(P[:, 0], .20) < .10)), hx('d9604a'), .55 * (np.mod(P[:, 2] + .42, .20) < .10)))
    m, n = 61, 7; G = np.zeros((m, n, 3))
    for i in range(m):
        k = i / (m - 1); d = .20 + .04 * abs(math.sin(k * math.pi * 8))
        for j in range(n): G[i, j] = (.004 + 1.992 * k, -.02 - d * j / (n - 1), .425 + .016 * math.sin(k * 40) * j / (n - 1))
    s.sheet(G, .014, 'f7ead2', 'skirt', fn=lambda P, N, c, st: mixc(mixc(mixc(c, hx('d9604a'), .55 * (np.mod(P[:, 0], .20) < .10)), hx('d9604a'), .55 * (np.mod(P[:, 1], .20) < .10)), hx('ffffff'), ss(.90, .93, st[:, 1])))
    s.part('ap', lambda p: box(p, (1, -.13, 0), (.92, .070, .34), .01), 'a86c3e', fn=wood(0), flow=(1, 0, 0))
    for x in (.14, 1.86):
        for z in (.28, -.28): s.part('l%d%d' % (x > 1, z > 0), lambda p, x=x, z=z: chain(p, [(x, -.1, z), (x, -.45, z), (x, -.9, z), (x, -1.32, z)], [.055, .040, .050, .030], .02), 'a86c3e', fn=wood(1), hard=False)
    return s
@prop
def cr_cucumber():
    """The one thing no cat trusts."""
    s = Prop('cr_cucumber', .022, 512, 1, .03); s.part('b', lambda p: chain(p, [(-.27, .085, 0), (-.10, .080, .02), (.10, .080, .02), (.27, .095, 0)], [.066, .082, .082, .060], .04), '4f8f3f', hard=False, gloss=.5, flow=(1, 0, 0), fn=lambda P, N, c: mixc(mixc(c, hx('86c05a'), .8 * (np.cos(np.arctan2(P[:, 1] - .085, P[:, 2]) * 7) > .72)), hx('d8ecae'), ss(.020, .014, np.hypot(np.mod(P[:, 0], .11) - .055, np.mod(np.arctan2(P[:, 1] - .085, P[:, 2]) * .085 + .03 * np.floor(P[:, 0] / .11), .09) - .045)))); s.part('st', lambda p: capsule(p, (.31, .10, 0), (.36, .13, 0), .020, .014), '7a5a34', hard=False); return s
# ------------------------------------------------------------------ Zoomies: obstacles in the hallway, facing +z
@prop
def zo_basket():
    """Laundry basket: jump it."""
    s = Prop('zo_basket', .030, 512, 1, .035); wk = lambda P, N, c: mixc(c, hx('7a4f28'), .75 * ss(.36, .20, np.abs(np.mod(P[:, 0] * 9 + P[:, 2] * 9 + .5 * (np.floor(P[:, 1] / .055) % 2), 1) - .5) * -1 + .5) * 0 + .7 * ss(.10, .04, np.abs(np.mod(P[:, 1] / .055, 1) - .5)) + .5 * ss(.10, .03, np.abs(np.mod(np.arctan2(P[:, 0], P[:, 2]) * 14 / np.pi + .5 * np.floor(P[:, 1] / .055), 1) - .5)))
    s.part('b', lambda p: lathe(p * v(.80, 1, 1), (0, 0, 0), [(0, 0), (.27, 0), (.36, .40), (.31, .40), (.22, .06), (0, .06)], .01), 'cf9a55', fn=wk, hard=False, flow=ring_flow); s.part('rim', lambda p: torus(p * v(.80, 1, 1), (0, .40, 0), .355, .032, 1), 'e0b06a', hard=False)
    for i, (x, y, z, c) in enumerate([(-.18, .40, .05, 'e58a7a'), (.12, .43, -.06, '6fa7b8'), (.22, .38, .12, 'f4e6c4'), (-.05, .40, .17, 'e2b04a'), (-.10, .45, -.14, 'f4e6c4')]): s.part('c%d' % i, lambda p, x=x, y=y, z=z, i=i: ellipsoid(p, (x, y, z), (.19, .10, .15), rz(.3 * math.sin(i * 2)) @ ry(i)), c, k=.006, hard=False, fn=(lambda P, N, q: mixc(q, hx('ffffff'), .8 * (np.mod(P[:, 0] + P[:, 1], .07) < .02))) if i % 2 else None)
    return s
@prop
def zo_vac():
    """Robot vacuum with opinions: jump it."""
    s = Prop('zo_vac', .026, 512, 1, .03)
    def fn(P, N, c):
        x, z = P[:, 0], P[:, 2]; r = np.hypot(x, z); c = mixc(c, hx('dfe5ee'), 1. * (r < .27) * (N[:, 1] > .5)); c = mixc(c, INK, _b(r - .27, .005) * (N[:, 1] > .5)); c = mixc(c, hx('ff6a5a'), ss(.045, .040, np.hypot(x, z + .10)) * (N[:, 1] > .5))
        f = (N[:, 2] > .35); y = P[:, 1]
        for sx in (1, -1): c = mixc(c, hx('9ff0ff'), f * 1. * (np.abs(x - sx * .11) < .045) * (y > .070) * (y < .105 + sx * 0 - np.abs(x - sx * .11) * 0) * (y < .118 - (sx * x) * .22))
        return c
    turned(s, 'b', [(0, .03), (.36, .03), (.385, .06), (.385, .13), (.35, .165), (0, .17)], '3a4152', fn, .6); s.part('l', lambda p: cyl(p, (0, .185, -.10), .070, .025, .012), '4a5266', gloss=.6, hard=False)
    for x in (1, -1): s.part('w%d' % x, lambda p, x=x: cylinder(p, (x * .30, .05, 0), .05, .03, .01, 0), '20242e', hard=False)
    return s
@prop
def zo_chair():
    """Armchair: go round it."""
    s = Prop('zo_chair', .040, 1024, 1, .05); f = lambda P, N, c: mixc(c, hx('f0c46a'), 1. * (np.hypot(np.mod(P[:, 0] + .06 * (np.floor(P[:, 1] / .12) % 2), .12) - .06, np.mod(P[:, 1], .12) - .06) < .017) * (np.abs(N[:, 2]) > .4))
    s.part('base', lambda p: box(p, (0, .30, 0), (.40, .15, .34), .06), '3f7a72', hard=False); s.part('back', lambda p: box(p, (0, .80, -.24), (.40, .46, .11), .10, rx(-.10)), '3f7a72', k=.03, hard=False, fn=f); s.part('seat', lambda p: box(p, (0, .48, .06), (.29, .085, .30), .07), '4f948a', k=.006, hard=False, fn=None)
    for x in (1, -1): s.part('arm%d' % x, lambda p, x=x: smin(cylinder(p, (x * .41, .66, .04), .10, .34, .05, 2), box(p, (x * .41, .42, .04), (.075, .24, .32), .05), .04), '3f7a72', k=.02, hard=False); s.part('ft%d' % x, lambda p, x=x: np.minimum(capsule(p, (x * .34, .15, .28), (x * .37, 0.02, .31), .04, .025), capsule(p, (x * .34, .15, -.26), (x * .37, .02, -.29), .04, .025)), '6b4326', hard=False)
    s.part('pil', lambda p: box(p, (.10, .68, .06), (.17, .16, .06), .055, rx(-.25) @ rz(.25)), 'e2a63c', k=.006, hard=False); return s
@prop
def zo_boxes():
    """Wobbly moving boxes: go round them."""
    s = Prop('zo_boxes', .036, 1024, 1, .05); tape = lambda P, N, c: c
    def fn(cx, a, y0, ic):
        def g(P, N, c):
            q = (P - [cx, y0, 0]) @ ry(a); c = mixc(c, hx('efd9a8'), 1. * (np.abs(q[:, 0]) < .045) * ((np.abs(N[:, 1]) > .6) | (q[:, 1] > .12))); f = (N @ ry(a))[:, 2] > .7; x, y = q[:, 0], q[:, 1] + .03; r = np.hypot(x, y)
            if ic == 0: c = mixc(c, INK, f * .85 * (ss(.06, .05, np.hypot(x / 1.15, y + .03)) + sum(ss(.026, .020, np.hypot(x - u, y - w)) for u, w in ((-.075, .035), (-.03, .07), (.03, .07), (.075, .035)))))
            if ic == 1: c = mixc(c, INK, f * .85 * (_b(x + .06, .012) + _b(x - .06, .012)) * (y > -.09) * (y < .04)); c = mixc(c, INK, f * .85 * (sum((np.abs(x - u) < .035 - (y - .04) * .9) * (y > .03) * (y < .078) for u in (-.06, .06))))
            return c
        return g
    for i, (x, y, w, h, a, c, ic) in enumerate([(0, .29, .40, .29, .06, 'c89456', 0), (.03, .80, .34, .22, -.14, 'd6a566', 1), (-.04, 1.17, .24, .15, .22, 'be8849', 0)]): s.part('b%d' % i, lambda p, x=x, y=y, w=w, h=h, a=a: box(p, (x, y, 0), (w, h, w * .84), .012, ry(a)), c, fn=fn(x, a, y, ic), k=.004)
    return s
@prop
def zo_rack():
    """Laundry line across the lane: slide under it. Cloth hangs from .62 up."""
    s = Prop('zo_rack', .030, 1024, 1, .04)
    for x in (1, -1): s.part('p%d' % x, lambda p, x=x: capsule(p, (x * .56, 0, 0), (x * .56, 1.62, 0), .030), 'b57a45', hard=False, fn=wood(1)); s.part('f%d' % x, lambda p, x=x: capsule(p, (x * .56, .03, -.26), (x * .56, .03, .26), .032), '8a5a33', hard=False, fn=wood(2))
    s.part('bar', lambda p: capsule(p, (-.56, 1.56, 0), (.56, 1.56, 0), .026), 'b57a45', hard=False, fn=wood(0), flow=(1, 0, 0))
    def cloth(x0, x1, y1, col, fn, ph):
        m, n = 21, 15; G = np.zeros((m, n, 3))
        for i in range(m):
            for j in range(n): k, t = i / (m - 1), j / (n - 1); G[i, j] = (x0 + (x1 - x0) * k, 1.575 - (1.575 - y1 - .02 * math.sin(k * 7 + ph)) * t, .035 + .035 * math.sin(k * 9 + ph) * t)
        s.sheet(G, .016, col, 'cl', fn=fn)
    cloth(-.50, .06, .70, 'f4e6c4', lambda P, N, c, st: mixc(c, hx('d9604a'), 1. * (np.mod(st[:, 1] * 7, 1) < .30)), 0); cloth(.10, .50, .80, '6fa7b8', lambda P, N, c, st: mixc(c, hx('fdf6e6'), star_(st[:, 0] - .5, (.55 - st[:, 1]) * 1.9, .30)), 2)
    for x in (-.42, -.02, .17, .43): s.part('peg%d' % (x * 100), lambda p, x=x: box(p, (x, 1.56, .045), (.016, .05, .022), .006), 'e2b45e', hard=False, fine=.016)
    return s
def star_(u, w, r, n=5, k=.45): an = np.arctan2(u, w); rr = np.hypot(u, w); m = np.pi / n; q = np.abs(np.mod(an, 2 * m) - m) / m; return ss(1.06, .94, rr / (r * (k + (1 - k) * q ** 1.6) + 1e-9))
@prop
def zo_gate():
    """Two lanes wide, knee high: jump it."""
    s = Prop('zo_gate', .030, 1024, 1, .04)
    for y in (.10, .52): s.part('r%d' % (y * 100), lambda p, y=y: box(p, (0, y, 0), (1.08, .035, .030), .014), 'fbf1de', hard=False, flow=(1, 0, 0))
    for i in range(11): x = -1.0 + i * .2; s.part('s%d' % i, lambda p, x=x: capsule(p, (x, .08, 0), (x, .60, 0), .024), ['e88a72', 'f2c14e', '6fa7b8'][i % 3], hard=False)
    for x in (1, -1): s.part('e%d' % x, lambda p, x=x: np.minimum(box(p, (x * 1.08, .32, 0), (.035, .32, .04), .014), box(p, (x * 1.08, .03, 0), (.04, .03, .22), .014)), 'fbf1de', hard=False)
    return s
@prop
def zo_door():
    """Door frame between rooms: opening 4.1 wide, 2.7 high."""
    s = Prop('zo_door', .055, 1024, 1.2, .08, 1.5); w = wood(1)
    for x in (1, -1): s.part('j%d' % x, lambda p, x=x: np.minimum(box(p, (x * 2.17, 1.40, 0), (.13, 1.40, .13), .025), box(p, (x * 2.17, .17, 0), (.17, .17, .17), .03)), 'a86c3e', fn=w)
    s.part('t', lambda p: np.minimum(box(p, (0, 2.84, 0), (2.42, .17, .15), .03), box(p, (0, 3.03, 0), (2.52, .045, .20), .02)), 'a86c3e', fn=wood(0), flow=(1, 0, 0)); s.part('pl', lambda p: box(p, (0, 2.83, .15), (.95, .125, .03), .025), 'fbe9c6', hard=False, flow=(1, 0, 0)); return s
@prop
def zo_window():
    """Sunny window, middle at the origin, facing +z."""
    s = Prop('zo_window', .050, 512, 1, .04); s.loft(rrect(.66, .76, .01), bev(.03, .004), 'ffe9a8', (0, 0, 0), None, 'g', glow=1, fn=lambda P, N, c: mixc(c, hx('fff8dc'), 1. * (np.mod(P[:, 0] * 1.6 + P[:, 1], .9) < .22)))
    for q, (x, y, w, h, d) in enumerate([(0, .80, .78, .075, .07), (0, -.82, .86, .075, .11), (.70, 0, .065, .78, .06), (-.70, 0, .065, .78, .06), (0, 0, .034, .76, .045), (0, .10, .68, .034, .045)]): s.part('f%d' % q, lambda p, x=x, y=y, w=w, h=h, d=d: box(p, (x, y, d * .5), (w, h, d), .014), 'fbe9c6', hard=False, flow=(1, 0, 0) if w > h else (0, 1, 0))
    return s
# ------------------------------------------------------------------ Paw Duel
@prop
def du_table():
    """Low table, top at y = 0."""
    s = Prop('du_table', .05, 1024, 1, .06, 1.3); s.part('t', lambda p: smax(np.hypot(np.hypot(p[..., 0], 0) * 1., 0) * 0 + (np.abs(p[..., 0] / 2.05) ** 4 + np.abs(p[..., 2] / 2.35) ** 4) ** .25 * 2.05 - 2.05, np.abs(p[..., 1] + .08) - .08, .03), 'b9793f', fn=wood(2, f=.7), flow=(0, 0, 1), hard=False)
    s.part('ap', lambda p: smax((np.abs(p[..., 0] / 1.8) ** 4 + np.abs(p[..., 2] / 2.1) ** 4) ** .25 * 1.8 - 1.8, np.abs(p[..., 1] + .24) - .10, .03), '8f5a30', hard=False)
    for x in (1, -1):
        for z in (1, -1): s.part('l%d%d' % (x, z), lambda p, x=x, z=z: capsule(p, (x * 1.3, -.2, z * 1.6), (x * 1.4, -.96, z * 1.7), .13, .09), '8f5a30', fn=wood(1), hard=False)
    return s
@prop
def du_mat():
    """Play mat on the table, 3 x 3.6."""
    def fn(P, N, c):
        x, y = P[:, 0], P[:, 1]; c = mixc(c, hx('e2684f'), 1. * (y < 0)); e = np.maximum(np.abs(x) - 1.5, np.abs(y) - 1.8); c = mixc(c, hx('fbe9c6'), _b(e + .09, .022, .006)); c = mixc(c, hx('fbe9c6'), _b(np.hypot(x, y) - .42, .022, .006) + _b(y, .022, .006) * (np.hypot(x, y) > .42)); c = mixc(c, hx('fbe9c6'), ss(.41, .40, np.hypot(x, y)))
        for sy in (1, -1):
            c = mixc(c, INK, ss(.150, .140, np.hypot(x / 1.12, y * sy - .0 + .03 - .0)) * (sy > 0))
            yy = y * sy - 1.25
            for u, w, r in ((0, -.05, .16), (-.19, .10, .070), (-.07, .19, .075), (.07, .19, .075), (.19, .10, .070)): c = mixc(c, hx('fbe9c6'), .55 * ss(r, r - .012, np.hypot(x - u, yy + w * sy * 0 + w * -1)))
        for u, w in ((-.135, .105), (-.05, .165), (.05, .165), (.135, .105)): c = mixc(c, INK, ss(.052, .044, np.hypot(x - u, y - w)))
        return c
    s = Prop('du_mat', .05, 1024, .8, .05); s.loft(rrect(1.5, 1.8, .16), bev(.014, .010), '3f8f8a', (0, .014, 0), FLAT, 'mat', fn); return s
@prop
def du_paw():
    """A big soft paw at the origin reaching along -z, ending in a wristband at z = .55. White, tinted in the game."""
    s = Prop('du_paw', .028, 512, 1.1, .04); toe = [(-.190, .15, -.24), (-.066, .165, -.32), (.066, .165, -.32), (.190, .15, -.24)]
    def f(p):
        d = smin(capsule(p, (0, .26, .10), (0, .27, .60), .190, .170), ellipsoid(p, (0, .20, -.05), (.285, .200, .300)), .14)
        for t in toe: d = smin(d, ellipsoid(p, t, (.094, .120, .118)), .040)
        return smax(d, -(p[..., 1] - .012), .03)
    def fn(P, N, c):
        b = (N[:, 1] < -.3); c = mixc(c, hx('ff8f9e'), b * ss(1.05, .95, np.hypot(P[:, 0] / .13, (P[:, 2] - .02) / .11)))
        for t in toe: c = mixc(c, hx('ff8f9e'), b * ss(1.05, .95, np.hypot((P[:, 0] - t[0]) / .045, (P[:, 2] - t[2]) / .055)))
        return c
    s.part('a', f, 'f6f1ea', hard=False, flow=(0, 0, 1), fn=fn)
    for x, z0, z1 in ((-.130, -.405, -.21), (0, -.450, -.23), (.130, -.405, -.21)): s.pen([(x, .09, z0), (x, .20, z0 + .030), (x * .95, .285, z1)], .012)
    return s
@prop
def du_arm():
    """Arm from z = 0 to 1, stretched in the game."""
    s = Prop('du_arm', .030, 256, 1.1, .03); s.part('a', lambda p: smax(np.hypot(p[..., 0], p[..., 1] - .27) - .172 - .02 * p[..., 2], np.abs(p[..., 2] - .5) - .5, .01), 'f6f1ea', hard=False, flow=(0, 0, 1)); return s
@prop
def du_band():
    s = Prop('du_band', .020, 256, 1, .03); s.part('b', lambda p: torus(p * v(1, 1, .62), (0, .27, .0), .172, .034, 2), 'ffffff', hard=False, flow=(1, 0, 0), fn=lambda P, N, c: mixc(c, hx('ffd98a'), 1. * (np.abs(P[:, 2]) < .012))); return s
# ------------------------------------------------------------------ Icy Tower: floors 2.4 wide, top at y = 0; a wall tile .62 wide, 2 high
def icicles(s, col, n=9, w=1.12, y=-.20):
    r = np.random.default_rng(3)
    for i in range(n): x = -w + 2 * w * (i + .5) / n + r.uniform(-.04, .04); L = r.uniform(.07, .20); s.part('i%d' % i, lambda p, x=x, L=L: capsule(p, (x, y, .24), (x, y - L, .25), .036, .006), col, k=.02, gloss=.8, hard=False)
def snowcap(s, col='f4f8ff', w=1.2):
    s.part('snow', lambda p: smin(box(p, (0, -.024, 0), (w + .012, .030, .38), .026), smax(box(p, (0, -.075, .355), (w + .008, .085, .040), .030), (-.085 - .040 * np.sin(p[..., 0] * 9 + 1) * (.6 + .4 * np.sin(p[..., 0] * 23))) - p[..., 1], .02), .02), col, hard=False)
def step(id, build):
    def f():
        s = Prop(id, .046, 1024, 1, .04); build(s); return s
    f.__name__ = id; P_[id] = f
def bricks(cols, a=.30, b=.115):
    def g(P, N, c):
        r = np.floor((P[:, 1] + 9) / b); u = P[:, 0] / a + .5 * np.mod(r, 2); k = np.mod(np.floor(u) * 7 + r * 3, len(cols)).astype(int); c = np.array([hx(q) for q in cols])[k]; e = np.minimum(np.abs(np.mod(u, 1) - .5) * -a + a / 2, np.abs(np.mod((P[:, 1] + 9) / b, 1) - .5) * -b + b / 2); return mixc(c, INK, .85 * ss(.007, .003, e) * (np.abs(N[:, 1]) < .7))
    return g
def _ice(s):
    s.part('b', lambda p: box(p, (0, -.135, 0), (1.18, .115, .34), .03), '8fd2ea', gloss=.8, flow=(1, .3, 0), hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('c9f0fa'), .8 * _b(np.mod(P[:, 0] * 2.3 + P[:, 1] * 2.6, 1) - .5, .07, .02)), hx('5aa8cf'), .8 * ss(-.17, -.25, P[:, 1]))); snowcap(s); icicles(s, 'a8e2f4')
def _stone(s): s.part('b', lambda p: box(p, (0, -.125, 0), (1.18, .125, .34), .02), '8d86a8', fn=bricks(['8d86a8', '9b93b4', '7f789a', 'a49cbb'])); snowcap(s, 'f4f8ff')
def _wood(s): s.part('b', lambda p: box(p, (0, -.10, 0), (1.18, .10, .34), .02), 'b57a45', fn=wood(0), flow=(1, 0, 0)); s.part('m1', lambda p: np.minimum(box(p, (-.95, -.11, 0), (.05, .125, .36), .015), box(p, (.95, -.11, 0), (.05, .125, .36), .015)), '4a4656', gloss=.6, hard=False); snowcap(s, 'f4f8ff')
def _candy(s): s.part('b', lambda p: capsule(p, (-1.06, -.13, 0), (1.06, -.13, 0), .13), 'fbf3ec', gloss=.7, hard=False, fn=lambda P, N, c: mixc(c, hx('e2485a'), 1. * (np.mod((P[:, 0] + .12 * np.arctan2(P[:, 2], P[:, 1] + .13)) / .30, 1) < .5))); s.part('sn', lambda p: smax(box(p, (0, -.018, 0), (1.10, .030, .20), .028), -.05 - p[..., 1] - .02 * np.sin(p[..., 0] * 11), .01), 'fff7fb', hard=False)
def _star(s):
    s.part('b', lambda p: box(p, (0, -.115, 0), (1.18, .105, .34), .04), '4a4a9a', gloss=.5, hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('6f6fd0'), ss(-.2, 0, P[:, 1])), hx('ffe08a'), star_(np.mod(P[:, 0], .34) - .17, P[:, 1] + .12, .075, 5) * (N[:, 2] > .6))); s.part('trim', lambda p: np.minimum(capsule(p, (-1.18, -.02, .34), (1.18, -.02, .34), .030), capsule(p, (-1.18, -.21, .34), (1.18, -.21, .34), .026)), 'f2c14e', gloss=.8, hard=False)
for n_, f_ in (('tw_stone', _stone), ('tw_wood', _wood), ('tw_ice', _ice), ('tw_candy', _candy), ('tw_star', _star)): step(n_, f_)
def wallp(id, cols, trim):
    def f():
        s = Prop(id, .062, 1024, 1, .05); s.part('w', lambda p: box(p, (0, 1, 0), (.31, 1.0, .34), .004), cols[0], fn=bricks(cols, .31, .20), hard=False)
        s.part('t', lambda p: box(p, (0, 1.90, .02), (.36, .075, .36), .02), trim, hard=False, gloss=.4); return s
    f.__name__ = id; P_[id] = f
wallp('tw_wall0', ['5f5a80', '6b658d', '555075', '746e96'], '8d86a8'); wallp('tw_wall1', ['3f7396', '4b83a6', '376886', '5a93b4'], 'a8e2f4'); wallp('tw_wall2', ['413a78', '4b4388', '39326a', '574e98'], 'f2c14e')
# ------------------------------------------------------------------ the lookout and the comet
@prop
def lo_deck():
    """Wooden rooftop deck, 7 wide, front edge at z = 1.6, top at y = 0."""
    s = Prop('lo_deck', .062, 1024, 1.2, .09, 1.4); cols = ['a8693c', '9a5d34', 'b57545', '935930']
    def fn(P, N, c):
        k = np.floor((P[:, 2] + 9) / .32).astype(int); c = np.array([hx(q) for q in cols])[(k * 7 + np.floor(P[:, 0] / 1.7 + k * .37).astype(int)) % 4]; c = wood(0, '5f3522', .8)(P, N, c); top = N[:, 1] > .6; e = np.abs(np.mod((P[:, 2] + 9) / .32, 1) - .5) * -.32 + .16; c = mixc(c, INK, .9 * top * ss(.014, .007, e)); j = np.abs(np.mod(P[:, 0] / 1.7 + k * .37, 1) - .5) * -1.7 + .85; return mixc(c, INK, .85 * top * ss(.012, .006, j))
    s.part('d', lambda p: box(p, (0, -.07, -.2), (3.5, .07, 1.8), .015), cols[0], fn=fn, flow=(1, 0, 0)); s.part('beam', lambda p: box(p, (0, -.26, 1.45), (3.4, .13, .09), .02), '7a4a2a', fn=wood(0), flow=(1, 0, 0))
    for x in (-3.0, -1.0, 1.0, 3.0): s.part('po%d' % x, lambda p, x=x: box(p, (x, -1.1, 1.35), (.10, .95, .10), .02), '7a4a2a', fn=wood(1))
    return s
@prop
def lo_rail():
    """One railing bay, 2 wide, centred."""
    s = Prop('lo_rail', .034, 1024, 1, .05); c = 'a05f36'; s.part('top', lambda p: box(p, (0, .90, 0), (1.02, .045, .075), .025), c, fn=wood(0), flow=(1, 0, 0), hard=False); s.part('low', lambda p: box(p, (0, .18, 0), (1.0, .032, .035), .012), c, fn=wood(0), flow=(1, 0, 0), hard=False)
    for i in range(7): x = -.78 + .26 * i; s.part('b%d' % i, lambda p, x=x: chain(p, [(x, .18, 0), (x, .42, 0), (x, .60, 0), (x, .88, 0)], [.026, .046, .026, .030], .012), 'b57545', hard=False)
    for x in (1, -1): s.part('p%d' % x, lambda p, x=x: np.minimum(box(p, (x * 1.0, .50, 0), (.065, .50, .065), .015), ellipsoid(p, (x * 1.0, 1.06, 0), (.085, .085, .085))), '8a5230', fn=wood(1), hard=False)
    return s
@prop
def lo_lantern():
    """Paper lantern, hung from the origin."""
    s = Prop('lo_lantern', .026, 512, 1, .03); s.part('b', lambda p: ellipsoid(p, (0, -.36, 0), (.20, .215, .20)) - .007 * np.cos(p[..., 1] * 120), 'ffb65c', glow=1, hard=False, flow=ring_flow, fn=lambda P, N, c: mixc(mixc(mixc(c, hx('ffe3a0'), ss(.20, .0, np.abs(P[:, 1] + .38))), hx('d9603c'), .75 * (np.cos(P[:, 1] * 120) < -.75)), hx('d9402f'), star_(np.mod(ang(P) * .2 + .157, .314) - .157, P[:, 1] + .36, .075, 5)))
    for y in (-.145, -.575): s.part('c%d' % (-y * 100), lambda p, y=y: cyl(p, (0, y, 0), .085, .024, .008), '5a2f2a', hard=False)
    s.sheet(tube([(0, .02, 0), (0, -.06, 0), (0, -.13, 0)], .008, 6), .004, '3a2a2a', 'st', wrap=True); s.sheet(tube([(0, -.60, 0), (0, -.66, 0), (0, -.80, 0)], [.012, .026, .034], 8), .01, 'd9402f', 'tas', wrap=True); return s
@prop
def lo_grass():
    s = Prop('lo_grass', .03, 512, .8, .03); r = np.random.default_rng(2)
    for i in range(17): x = -.55 + 1.1 * i / 16 + r.uniform(-.03, .03); L = r.uniform(.30, .62) * (1 - .35 * abs(x)); s.sheet(leaf((x, 0, r.uniform(-.10, .10)), (r.uniform(-.35, .35), 1, r.uniform(-.1, .2)), (0, 0, 1), L, .036, r.uniform(-.4, .4), .4, 5, 8, .45), .010, ['4d8a72', '3b7565', '62a07e', '7ab487'][i % 4], 'g', fn=lambda P, N, c, st: mixc(c, hx('c9e39a'), .55 * ss(.6, 1, st[:, 1])))
    return s
def _cloud(id, L, cols):
    def f():
        s = Prop(id, .055, 512, 1.4, .08, 1.3); s.part('c', lambda p: smax(np.minimum.reduce([ellipsoid(p, (x, y, 0), (r, r * .92, .30)) for x, y, r in L]), -(p[..., 1]), .10), cols[0], hard=False, flow=(1, .2, 0), fn=lambda P, N, c: mixc(mixc(c, hx(cols[1]), ss(.42, .38, P[:, 1] + .06 * np.sin(P[:, 0] * 6))), hx(cols[2]), ss(.17, .14, P[:, 1] + .04 * np.sin(P[:, 0] * 8 + 1)))); return s
    f.__name__ = id; P_[id] = f
_cloud('lo_cloud1', [(-1.1, .1, .38), (-.55, .32, .50), (.10, .48, .62), (.75, .28, .50), (1.25, .08, .34)], ('ffd9b8', 'f2a58f', 'b9709c')); _cloud('lo_cloud2', [(-.7, .10, .32), (-.15, .30, .44), (.45, .20, .40), (.95, .06, .26)], ('f8b59a', 'd98099', '8a5a9a'))
def gem(p, c, U, L, r, sides=6, a0=0.0, tip=.42, base=.30):
    """A hexagonal crystal: sharp faces, a point at each end. L up from c."""
    U = np.array(U, float); U /= np.linalg.norm(U); A = np.cross(U, [0, 0, 1.] if abs(U[2]) < .9 else [1., 0, 0]); A /= np.linalg.norm(A); B = np.cross(U, A); q = p - v(*c); u, a, b = q @ U.astype(F), q @ A.astype(F), q @ B.astype(F); d = np.full(u.shape, -9, F)
    for i in range(sides):
        t = a0 + 2 * math.pi * i / sides; w = a * math.cos(t) + b * math.sin(t); n = math.hypot(r, tip * L); d = np.maximum(d, w - r * (1 + .10 * math.sin(i * 2.6))); d = np.maximum(d, (w * tip * L + (u - L * (1 - tip)) * r) / n - r * tip * L / n); m = math.hypot(r, base * L); d = np.maximum(d, (w * base * L - (u - L * base * .6) * r) / m - r * base * L / m)
    return d
CR = ['7fd8f4', 'b79cf6', 'f6a8dc', '9ff0e2', 'ffd98a']
def facets(cols, seed=1):
    D = np.random.default_rng(seed).normal(size=(26, 3)); D /= np.linalg.norm(D, axis=1)[:, None]
    def g(P, N, c): k = (N @ D.T).argmax(1); a = np.array([hx(cols[i % len(cols)]) for i in range(26)])[k]; b = 1 + .16 * np.sin(k * 2.7); c = np.clip(a * b[:, None], 0, 1); return mixc(c, hx('ffffff'), .75 * _b(np.mod(P[:, 0] * 1.4 + P[:, 1] * 2.1 + k * .13, 1) - .5, .035, .012))
    return g
def _crystal(id, G, core=0, size=1024, res=.030):
    def f():
        s = Prop(id, res, size, 1.25, 0, 1.5); s.feature = .42
        s.part('g', lambda p: np.minimum.reduce(([ellipsoid(p, (0, 0, 0), (core,) * 3)] if core else []) + [gem(p, *g) for g in G]), CR[0], gloss=.8, fn=facets(CR), seam=0); return s
    f.__name__ = id; P_[id] = f
_dirs = [(0, 1, .1), (.8, .55, .3), (-.85, .5, .25), (.95, -.35, .2), (-.9, -.45, .3), (.1, -.95, .25), (.45, .35, .9), (-.45, .15, .95), (.05, -.5, .9), (.3, .6, -.8), (-.4, -.1, -.9)]
_crystal('cm_comet', [((0, 0, 0), d, .66 + .20 * math.sin(i * 2.3) + (.22 if i == 0 else 0), .22 + .03 * math.cos(i * 1.7), 6, i * .4) for i, d in enumerate(_dirs)], .34)
_crystal('cm_half1', [((0, 0, 0), d, .62 + .16 * math.sin(i * 2.3), .21, 6, i * .4) for i, d in enumerate(_dirs) if d[0] < .02], .24, 512); _crystal('cm_half2', [((0, 0, 0), d, .62 + .16 * math.sin(i * 2.3), .21, 6, i * .4) for i, d in enumerate(_dirs) if d[0] > .02], .24, 512)
_crystal('cm_shard', [((0, -.16, 0), (0, 1, 0), .34, .075, 6, .2)], 0, 256, .016)
# ------------------------------------------------------------------ the park
@prop
def pk_tree():
    s = Prop('pk_tree', .060, 1024, 1.2, .08, 1.3); s.part('t', lambda p: smin(chain(p, [(0, 0, 0), (.03, .5, 0), (-.02, 1.0, 0), (.02, 1.4, 0)], [.17, .11, .10, .08], .05), np.minimum(capsule(p, (0, .9, 0), (.38, 1.35, .05), .06, .04), capsule(p, (0, 1.0, 0), (-.36, 1.45, 0), .06, .04)), .05), '7a4a2f', fn=wood(1), hard=False)
    B = [(0, 1.75, 0, .52), (.48, 1.55, .08, .38), (-.46, 1.62, .05, .40), (.18, 2.10, -.03, .36), (-.22, 1.42, .28, .30), (.24, 1.45, .30, .28)]; lf = lambda P, N, c: mixc(mixc(c, hx('a9cf73'), .9 * (np.sin(P[:, 0] * 21 + 2 * np.sin(P[:, 1] * 17)) * np.sin(P[:, 1] * 23 + P[:, 2] * 19) > .45)), INK, .7 * (np.abs(np.sin(P[:, 0] * 13 + P[:, 1] * 9) * np.sin(P[:, 1] * 15 - P[:, 2] * 11) - .80) < .02))
    for i, (x, y, z, r) in enumerate(B): s.part('f%d' % i, lambda p, x=x, y=y, z=z, r=r: ellipsoid(p, (x, y, z), (r, r * .88, r * .9)) - .020 * np.sin(p[..., 0] * 19) * np.sin(p[..., 1] * 17) * np.sin(p[..., 2] * 18 + 1), ['6da653', '5c9650', '7db55c'][i % 3], k=.02, hard=False, fn=lf)
    return s
@prop
def pk_bush():
    s = Prop('pk_bush', .040, 512, 1.1, .05); fl = lambda P, N, c: mixc(mixc(c, hx('a9cf73'), .8 * (np.sin(P[:, 0] * 31) * np.sin(P[:, 1] * 27 + P[:, 2] * 20) > .5)), hx('f6a8b4'), ss(.032, .026, np.hypot(np.mod(P[:, 0] + .09 * np.floor(P[:, 1] / .17), .19) - .095, np.mod(P[:, 1], .17) - .085)))
    for i, (x, y, r) in enumerate([(-.30, .20, .26), (.05, .28, .33), (.36, .18, .24)]): s.part('b%d' % i, lambda p, x=x, y=y, r=r: smax(ellipsoid(p, (x, y, 0), (r, r, r * .8)) - .014 * np.sin(p[..., 0] * 27) * np.sin(p[..., 1] * 25), -p[..., 1], .03), ['5c9650', '6da653', '528a4a'][i], k=.015, hard=False, fn=fl)
    return s
@prop
def pk_bench():
    s = Prop('pk_bench', .034, 1024, 1, .05)
    for i, z in enumerate((.16, .0, -.16)): s.part('s%d' % i, lambda p, z=z: box(p, (0, .42, z), (.82, .025, .068), .012), 'c98d52', fn=wood(0), flow=(1, 0, 0))
    for i, y in enumerate((.62, .80)): s.part('b%d' % i, lambda p, y=y: box(p, (0, y, -.25 - (y - .6) * .25), (.82, .070, .022), .012), 'c98d52', fn=wood(0), flow=(1, 0, 0))
    for x in (1, -1): s.part('l%d' % x, lambda p, x=x: np.minimum(chain(p, [(x * .66, .0, .24), (x * .66, .39, .20), (x * .66, .39, -.20), (x * .66, .0, -.26)], [.028] * 4, .01), capsule(p, (x * .66, .39, -.22), (x * .66, .90, -.35), .028)), '35313f', gloss=.6, hard=False)
    return s
@prop
def pk_ground():
    """Park lawn, 6 x 6, scaled up in the park. A sandy path curves through."""
    def fn(P, N, c):
        x, y = P[:, 0], P[:, 1]; n = np.sin(x * 9 + 3 * np.sin(y * 7)) * np.sin(y * 11 + 2 * np.sin(x * 6)); c = mixc(c, hx('8fc45e'), 1. * (n > .35)); c = mixc(c, hx('5f9e4e'), 1. * (n < -.45))
        u, w = x * 26 + 1.3 * np.sin(y * 31), y * 17; i, j = np.floor(u), np.floor(w); h = np.mod(np.sin(i * 12.99 + j * 78.2) * 43758.5, 1); f, g = u - i - .5, w - j; c = mixc(c, hx('3d6f3a'), .85 * (h > .62) * (np.abs(f + (g - .5) * (h - .8) * 2) < .10 * (1 - g)) * (g < .85))
        a, b = np.mod(x * 1.9 + .5 * np.floor(y * 2.3), 1) - .5, np.mod(y * 2.3, 1) - .5; k = np.mod(np.sin(np.floor(x * 1.9 + .5 * np.floor(y * 2.3)) * 9.1 + np.floor(y * 2.3) * 5.7) * 951.1, 1); r = np.hypot(a / 1.9, b / 2.3); t = np.arctan2(a, b); fl = k > .6; c = mixc(c, hx('fff3e6'), fl * ss(.030, .025, r - .010 * np.cos(t * 5))); c = mixc(c, hx('f2b03c'), fl * ss(.012, .009, r))
        d = np.abs(y - .55 - .22 * np.sin(x * 1.3)) - .34 - .02 * np.sin(x * 23); c = mixc(c, hx('e2c08a'), ss(.012, -.004, d)); c = mixc(c, INK, .8 * _b(d, .006)); return mixc(c, hx('c79f68'), .7 * (d < -.03) * (np.sin(x * 37 + 2 * np.sin(y * 29)) * np.sin(y * 41) > .80))
    s = Prop('pk_ground', .08, 2048, 0, .05); s.loft(rrect(3, 3, .05), bev(.01, .004), '74b055', (0, -.01, 0), FLAT, 'g', fn, ink=False) if 'ink' in __import__('inspect').signature(s.loft).parameters else s.loft(rrect(3, 3, .05), bev(.01, .004), '74b055', (0, -.01, 0), FLAT, 'g', fn); return s
@prop
def zo_coin():
    """The coin in the hallway: round, gold, a star on each face. Its middle is at 0."""
    f = lambda P, N, c: mixc(mixc(c, hx('c9822e'), ss(.012, .004, np.abs(np.hypot(P[:, 0], P[:, 1]) - .235))), hx('fff1b8'), star_(P[:, 0], P[:, 1], .16))
    s = Prop('zo_coin', .022, 512, 1.3, .03); s.part('c', lambda p: tor(p[..., [0, 2, 1]], (0, 0, 0), .265, .036), 'e9a53a', gloss=.8, hard=False)
    s.part('d', lambda p: cyl(p[..., [0, 2, 1]], (0, 0, 0), .265, .026, .008), 'ffcf4d', gloss=.7, hard=False, fn=f); return s
