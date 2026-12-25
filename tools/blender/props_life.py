"""Bath, presents, coins and keepsakes. Game space, standing on y = 0. The tub is life-size; the rest is scaled in play."""
from props_food import *
P_ = {}
def prop(f): P_[f.__name__] = f; return f
@prop
def tub():
    """Inside: half length .72, half depth .48, floor at .15, water at .50, rim at .60."""
    s = Prop('tub', .030, 1024, 1, .06); s.feature = 9; K = v(1.46, 1, 1)
    body = lambda p: lathe(p / K, (0, 0, 0), [(0, .10), (.34, .10), (.47, .22), (.525, .56), (.560, .585), (.560, .615), (.500, .615), (.480, .585), (.430, .25), (.33, .15), (0, .15)], .008)
    s.part('tub', body, 'fff6ea', gloss=.6, hard=False, flow=lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1), fn=lambda P, N, c: (lambda r, inn: mixc(mixc(mixc(c, hx('f3a9b6'), (1 - inn) * ss(.545, .54, P[:, 1])), hx('fff6ea'), (1 - inn) * heart2(np.mod(np.arctan2(P[:, 0] / 1.46, P[:, 2]) * .62 + .13, .26) - .13, P[:, 1] - .37, .062)), hx('d9a43a'), (1 - inn) * ss(.010, .006, np.abs(P[:, 1] - .540))))(np.hypot(P[:, 0] / 1.46, P[:, 2]), 1. * ((P[:, 0] * N[:, 0] / 2 + P[:, 2] * N[:, 2] < 0) & (P[:, 1] > .145) | (N[:, 1] > .7) & (P[:, 1] < .3))))
    for x in (1, -1):
        for z in (1, -1): s.part('claw%d%d' % (x, z), lambda p, x=x, z=z: smin(smin(capsule(p, (x * .47, .19, z * .29), (x * .56, .10, z * .36), .055, .035), capsule(p, (x * .56, .10, z * .36), (x * .55, .045, z * .37), .035, .040), .03), ellipsoid(p, (x * .575, .035, z * .395), (.060, .036, .060)), .03), 'e2b34e', gloss=.85, fine=.020, hard=False)
    s.part('tap', lambda p: chain(p, [(-.92, .30, 0), (-.92, .78, 0), (-.86, .86, 0), (-.74, .86, 0), (-.70, .80, 0)], [.028] * 5, .02), 'e2b34e', gloss=.85, fine=.018, hard=False)
    s.part('base', lambda p: capsule(p, (-.92, .02, 0), (-.92, .32, 0), .030), 'e2b34e', gloss=.85, fine=.018, hard=False); s.part('foot', lambda p: cyl(p, (-.92, .016, 0), .07, .016, .01), 'e2b34e', gloss=.85, fine=.018, hard=False)
    for z, c in ((1, 'e2526a'), (-1, '58b4e0')): s.part('knob%d' % z, lambda p, z=z: smin(capsule(p, (-.92, .74, 0), (-.92, .74, z * .10), .014), ellipsoid(p, (-.92, .74, z * .115), (.032, .032, .024)), .01), c, gloss=.6, fine=.016, hard=False)
    return s
@prop
def tub_water():
    s = Prop('tub_water', .03, 1024, 0, .08); o = circ(.462, 56) * [1.46, 1]; r = np.random.default_rng(2)
    def fn(P, N, c):
        d = np.minimum.reduce([np.abs(np.hypot((P[:, 0] - x) * .8, P[:, 1] - y) - R) for x, y, R in ((0, 0, .47), (0, 0, .36), (.45, .15, .09), (-.42, -.2, .07), (-.45, .22, .11), (.3, -.3, .06))]); return mixc(c, hx('e4f8fc'), .9 * ss(.011, .006, d) * (np.sin(np.arctan2(P[:, 1], P[:, 0]) * 5 + P[:, 0] * 6) > -.35))
    s.loft(o, [(-.01, -.012), (0, 0), (-.004, .004)], '8ad4ea', (0, 0, 0), FLAT, 'w', fn, gloss=.6); return s
@prop
def drop():
    s = Prop('drop', .008, 256, .7, .02, .7); s.sheet(tube([(0, .06 - .105 * t, 0) for t in np.linspace(0, 1, 9)], [.001, .007, .014, .021, .027, .030, .028, .019, .002], 12), .004, '7fd0ee', 'd', wrap=True, gloss=.8, fn=lambda P, N, c, st: mixc(c, hx('ffffff'), .95 * ss(1.1, .9, np.hypot((P[:, 0] + .010) / .006, (P[:, 1] + .008) / .012)) * (P[:, 2] > 0))); return s
@prop
def jug():
    s = Prop('jug', .0125, 1024, .9, .02, .9); s.feature = 9; s.part('jug', lambda p: smin(lathe(p, (0, 0, 0), [(0, 0), (.078, 0), (.112, .055), (.108, .13), (.070, .205), (.072, .262), (.086, .285), (.080, .292), (.050, .278), (.044, .225), (0, .215)], .003), capsule(p, (-.075, .262, 0), (-.112, .292, 0), .014), .03), '4f86b8', gloss=.6, hard=False, flow=ringflow, fn=lambda P, N, c: mixc(mixc(c, hx('f3f7f4'), 1. * (np.abs(P[:, 1] - .10 - .012 * np.sin(AN(P) * 6)) < .024)), hx('f3f7f4'), 1. * (P[:, 1] > .268)))
    s.part('h', lambda p: chain(p, [(.070, .240, 0), (.135, .235, 0), (.165, .175, 0), (.145, .105, 0), (.100, .080, 0)], [.014] * 5, .02), '4f86b8', gloss=.6, hard=False); return s
@prop
def sponge():
    s = Prop('sponge', .0125, 512, .9, .02, .9); holes = np.random.default_rng(5).uniform([-.12, 0, -.075], [.12, .09, .075], (46, 3))
    s.part('s', lambda p: box(p, (0, .045, 0), (.120, .042, .076), .026), 'ffd15c', hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('ef8fa2'), 1. * (P[:, 1] < .026)), hx('c98a22'), .85 * np.maximum.reduce([dot(np.linalg.norm(P - h, axis=1), .010 + .006 * (i % 3)) for i, h in enumerate(holes)]) * (P[:, 1] > .030)))
    for i, (x, y, z, r) in enumerate([(-.07, .095, .02, .028), (-.03, .105, -.02, .036), (.03, .098, .03, .024), (.075, .092, -.02, .020)]): s.part('b%d' % i, lambda p, x=x, y=y, z=z, r=r: ellipsoid(p, (x, y, z), (r, r, r)), 'eaf8fc', gloss=.8, hard=False)
    return s
@prop
def shower():
    s = Prop('shower', .0125, 512, .9, .02, .9); s.part('head', lambda p: smin(lathe(p, (0, 0, 0), [(0, .010), (.095, .010), (.100, .024), (.060, .055), (.028, .075), (0, .075)], .006), capsule(p, (0, .07, 0), (.02, .13, -.02), .020), .02), 'cfd4dc', gloss=.85, hard=False, fn=lambda P, N, c: mixc(c, hx('4a4652'), dot(np.hypot(np.mod(P[:, 0] + .013, .026) - .013, np.mod(P[:, 2] + .013, .026) - .013), .0055, .0015) * (N[:, 1] < -.6)))
    s.part('grip', lambda p: capsule(p, (.02, .13, -.02), (.10, .30, -.07), .024, .021), 'f3a9b6', gloss=.4, hard=False); s.sheet(tube(curve([(.10, .30, -.07), (.14, .38, -.09), (.20, .36, -.10), (.23, .27, -.11)], 20), .012, 8), .004, 'cfd4dc', 'hose', wrap=True, gloss=.6, fn=lambda P, N, c, st: mixc(c, INK, .6 * (np.mod(st[:, 1] * 22, 1) < .25)), ink=.7); return s
# ---- presents
GW = .165
def wrapfn(P, N, c):
    ab = np.abs(N); u = np.where(ab[:, 0] > .6, P[:, 2], P[:, 0]); w = np.where(ab[:, 1] > .6, P[:, 2], P[:, 1]); q = np.mod(u / .055 + .5, 1) - .5, np.mod(w / .055 + np.floor(u / .055 + .5) * .5, 1) - .5; c = mixc(c, hx('fff3d6'), star2(q[0], q[1], .30, 5, .45)); return mixc(c, hx('ffd15c'), 1. * (np.abs(P[:, 0]) < .024) * (ab[:, 0] < .6) + 1. * (np.abs(P[:, 2]) < .024) * (ab[:, 2] < .6))
@prop
def gift_box():
    s = Prop('gift_box', .0155, 1024, .9, .022, .9); s.part('box', lambda p: smax(box(p, (0, .125, 0), (GW, .125, GW), .008), -box(p, (0, .165, 0), (GW - .018, .135, GW - .018), .006), .003), '7a5fd0', fn=lambda P, N, c: mixc(wrapfn(P, N, c), hx('4b3a86'), 1. * ((np.maximum(np.abs(P[:, 0]), np.abs(P[:, 2])) < GW - .010) & (P[:, 1] > .02)))); return s
def ribbonbow(s, y, c='ffd15c', k=1.):
    for x in (1, -1):
        for z in (0, 1): a = x * (.55 if not z else 2.2); d = np.array([math.sin(a), .75, math.cos(a)]); o = np.array([0, y, 0]); G = np.zeros((7, 13, 3)); sd = np.cross(d, [0, 1, 0]); sd /= np.linalg.norm(sd); [G.__setitem__((i, j), o + (np.array([d[0], 0, d[2]]) * .085 * math.sin(math.pi * j / 12) * (1 + .2 * math.cos(math.pi * j / 6)) + np.array([0, .080, 0]) * math.sin(math.pi * j / 12) * (1.0 - .9 * j / 12 + .1)) * k + sd * (i / 6 - .5) * .042 * k * (.35 + .65 * math.sin(math.pi * j / 12))) for i in range(7) for j in range(13)]; s.sheet(G, .007, c, 'loop', fn=lambda P, N, q, st: mixc(q, hx('d99a22'), .7 * ss(.10, .04, np.minimum(st[:, 0], 1 - st[:, 0]))), ink=.7)
    s.part('knot', lambda p: ellipsoid(p, (0, y + .012, 0), (.024 * k, .020 * k, .024 * k)), 'f2b632', fine=.009, hard=False)
@prop
def gift_lid():
    s = Prop('gift_lid', .0145, 1024, .9, .022, .9); W = GW + .012; s.part('lid', lambda p: smax(box(p, (0, .028, 0), (W, .030, W), .008), -box(p, (0, -.012, 0), (W - .020, .040, W - .020), .004), .003), '8f73e8', fn=wrapfn); ribbonbow(s, .058); return s
@prop
def gift():
    s = Prop('gift', .0155, 1024, .9, .022, .9); W = GW + .012; s.part('box', lambda p: box(p, (0, .115, 0), (GW, .115, GW), .008), '7a5fd0', fn=wrapfn); s.part('lid', lambda p: box(p, (0, .262, 0), (W, .030, W), .008), '8f73e8', fn=wrapfn, k=.002); ribbonbow(s, .292); return s
def coinface(P, N, c): r = np.hypot(P[:, 0], P[:, 1]); c = mixc(c, hx('c9841c'), ss(.0045, .0025, np.abs(r - .080))); return mixc(c, hx('b5701a'), paw2(P[:, 0], P[:, 1], .055) * (np.abs(N[:, 2]) > .6))
@prop
def coin(): s = Prop('coin', .02, 512, .8, .02, .9); s.loft(circ(.10, 40), bev(.016, .007), 'ffc93f', (0, .10, 0), None, 'coin', coinface, gloss=.9); return s
@prop
def coins():
    s = Prop('coins', .02, 1024, .8, .02, .9); r = np.random.default_rng(4)
    for x, z, n in ((-.10, 0, 5), (.105, .02, 3), (.0, .125, 2), (.01, -.12, 7)):
        for i in range(n): s.loft(circ(.10, 36), bev(.0155, .006), ['ffc93f', 'f6b92e'][i % 2], (x + r.uniform(-.008, .008), .016 + i * .031, z + r.uniform(-.008, .008)), FLAT, 'c', coinface, gloss=.8, ink=.7)
    s.loft(circ(.10, 36), bev(.0155, .006), 'ffc93f', (.215, .10, .13), rx(-.35) @ ry(-.5), 'c', coinface, gloss=.8, ink=.7); return s
@prop
def cardbox():
    """Open cardboard box a cat fits in: inside half width .42, half depth .40, walls .40 high."""
    s = Prop('cardbox', .030, 1024, 1, .05); c = 'c99a62'; W, D, H = .46, .44, .40
    s.part('box', lambda p: smax(box(p, (0, H / 2, 0), (W, H / 2, D), .006), -box(p, (0, H / 2 + .05, 0), (W - .034, H / 2 + .014, D - .034), .004), .004), c, flow=(1, 0, 0), fn=lambda P, N, q: mixc(mixc(mixc(q, hx('a87a46'), 1. * ((np.abs(P[:, 0]) < W - .02) & (np.abs(P[:, 2]) < D - .02))), hx('e8d6b0'), .9 * (np.abs(P[:, 0]) < .05) * (N[:, 2] > .6) * (P[:, 2] > D - .02)), hx('5a3a22'), (N[:, 2] > .6) * (P[:, 2] > D - .02) * paw2(P[:, 0] - .27, P[:, 1] - .20, .075)))
    for i, (o, u, d, L) in enumerate([((0, H, D - .012), (W, 0, 0), (0, -.35, 1), .24), ((0, H, -D + .012), (W, 0, 0), (0, .55, -1), .24), ((W - .012, H, 0), (0, 0, D), (1, -.10, 0), .24), ((-W + .012, H, 0), (0, 0, D), (-1, .25, 0), .24)]):
        d = np.array(d, float); d /= np.linalg.norm(d); G = np.zeros((9, 6, 3)); [G.__setitem__((a, b), np.array(o) + np.array(u) * (a / 4 - 1) * .985 + d * L * b / 5 + np.array([0, -.03 * (b / 5) ** 2, 0])) for a in range(9) for b in range(6)]; s.sheet(G, .018, 'd6a86e', 'flap', fn=lambda P, N, q, st: mixc(q, hx('a87a46'), .6 * ss(.03, .01, np.abs(np.mod(st[:, 0] * 14, 1) - .5) * .2)), ink=.9)
    return s
@prop
def polaroid(): s = Prop('polaroid', .02, 512, .8, .03, .9); s.loft(rrect(.20, .24, .012), bev(.008, .003), 'fffaf0', (0, .24, 0), None, 'p', lambda P, N, c: mixc(c, hx('3b3543'), 1. * (np.abs(P[:, 0]) < .172) * (np.abs(P[:, 1] - .035) < .172) * (N[:, 2] > .5))); return s
