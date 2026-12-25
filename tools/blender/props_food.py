"""Bowls, food, the loose pieces that pour, and toys. Game space, y up, standing on y = 0."""
from prop import *
P_ = {}
def prop(f): P_[f.__name__] = f; return f
AN = lambda P: np.arctan2(P[:, 0], P[:, 2])
def star2(u, v_, r, n=5, k=.42, e=.06): an = np.arctan2(u, v_); rr = np.hypot(u, v_); m = np.pi / n; q = np.abs(np.mod(an, 2 * m) - m) / m; return ss(1 + e, 1 - e, rr / (r * (k + (1 - k) * q ** 1.6) + 1e-9))
def heart2(u, v_, r, e=.05): x, y = u / r, v_ / r + .10; return ss(e, -e, (x * x + y * y - .62) ** 3 - 1.5 * x * x * y ** 3)
def dot(d, r, e=.003): return ss(r + e, r - e, d)
def paw2(u, v_, r):
    m = dot(np.hypot(u / 1.15, v_ + r * .25), r * .42)
    for x, y in ((-.62, .20), (-.24, .58), (.24, .58), (.62, .20)): m = np.maximum(m, dot(np.hypot(u - x * r, v_ - y * r), r * .19))
    return m
ringflow = lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1)
OUT = [(0, 0), (.165, 0), (.185, .012), (.245, .112), (.248, .128), (.226, .130), (.212, .112), (.150, .032), (0, .028)]
# ------------------------------------------------------------------ bowls
def bowl(id, col, fn=None, gloss=.55, f=None, inside='fff6ea', out=OUT, ink=.9):
    s = Prop(id, .0125, 1024, ink, .022, .9); s.feature = 9
    g = f or (lambda p: lathe(p, (0, 0, 0), out, .004))
    def paint(P, N, c):
        r = np.hypot(P[:, 0], P[:, 2]); inn = ss(-.05, .05, -(P[:, 0] * N[:, 0] + P[:, 2] * N[:, 2]) / (r + 1e-6)) * (P[:, 1] > .02); inn = np.maximum(inn, 1. * (r < .15) * (P[:, 1] > .015))
        k = fn(P, N, c) if fn else c; return mixc(k, hx(inside), inn)
    s.part('bowl', g, col, gloss=gloss, fn=paint, flow=ringflow, hard=False); return s
def band(P, y, w): return ss(w + .002, w - .001, np.abs(P[:, 1] - y))
@prop
def bowl_pink():
    def fn(P, N, c):
        c = mixc(c, hx('fff3e6'), ss(.052, .049, P[:, 1] - .008 * np.sin(AN(P) * 9))); f = P[:, 2] > .1
        for x in (1, -1): c = mixc(c, INK, f * dot(np.hypot(P[:, 0] - x * .055, P[:, 1] - .078), .0115)); c = mixc(c, hx('ffffff'), f * dot(np.hypot(P[:, 0] - x * .055 + .004, P[:, 1] - .082), .004, .0015)); c = mixc(c, hx('ef6f86'), f * .8 * ss(1.1, .9, np.hypot((P[:, 0] - x * .088) / .017, (P[:, 1] - .062) / .009)))
        c = mixc(c, hx('c4475f'), f * ss(1.1, .9, np.hypot(P[:, 0] / .009, (P[:, 1] - .068) / .006))); return mixc(c, INK, f * (P[:, 1] < .064) * ss(.0032, .0016, np.abs(np.hypot(np.abs(P[:, 0]) - .009, P[:, 1] - .063) - .009)))
    s = bowl('bowl_pink', 'f39ab0', fn, inside='ffe3e6')
    for x in (1, -1):
        s.part('ear%d' % x, lambda p, x=x: (lambda q: smax(smax(np.abs(q[..., 0]) * .90 + q[..., 1] * .52 - .052, -q[..., 1] - .030, .008), np.abs(q[..., 2]) - .016, .012))((p - v(x * .135, .125, .165)) @ (ry(x * .65) @ rz(-x * .22)).astype(F)), 'f39ab0', k=.022, gloss=.55, hard=False, seam=0, fn=lambda P, N, c, x=x: (lambda q: mixc(c, hx('fff3e6'), 1. * (np.abs(q[:, 0]) * .9 + q[:, 1] * .52 < .028) * (q[:, 1] > .006) * (q[:, 2] > 0)))((P - [x * .135, .125, .165]) @ (ry(x * .65) @ rz(-x * .22))))
    return s
@prop
def bowl_blue():
    def fn(P, N, c):
        u, y = AN(P) * .22, P[:, 1]; w = .078; m = np.zeros(len(P)); done = np.zeros(len(P), bool)
        for r in range(0, 5):                                                  # overlapping wave scales, front rows first
            o = (r % 2) * w / 2; cx = (np.round((u - o) / w) * w + o); d = np.hypot(u - cx, y - r * .027 + .006); inside = (d < w / 2 + .001) & ~done; q = np.abs(np.mod(d / .0125 + .15, 1) - .5); m = np.where(inside, ss(.17, .28, q), m); done |= inside
        c = mixc(hx('f3f7f4') + 0 * P, hx('2f62a6'), (1 - m) * (y < .108)); return mixc(c, hx('24508c'), band(P, .122, .012))
    return bowl('bowl_blue', '2f62a6', fn, inside='eaf3f6')
@prop
def bowl_gold():
    def fn(P, N, c):
        a = np.mod(AN(P) + .35, .70) - .35; c = mixc(c, hx('fbe7cb'), paw2(a * .225, P[:, 1] - .064, .034)); c = mixc(c, hx('9c4a30'), .9 * band(P, .018, .006)); return mixc(c, hx('fbe7cb'), band(P, .120, .0035))
    return bowl('bowl_gold', 'cf7046', fn, gloss=0, inside='e8a078')
@prop
def bowl_moon():
    def g(p):
        a = np.arctan2(p[..., 0], p[..., 2]); k = 1 + .115 * np.cos(a * 5) * np.clip(p[..., 1] / .10 + .25, 0, 1); q = p / np.stack([k, np.ones_like(k), k], -1); return lathe(q, (0, 0, 0), OUT, .004) * .82
    irid = lambda P, N, c: mixc(mixc(mixc(c, hx('8fd6f0'), ss(.2, 1, .5 + .5 * np.sin(AN(P) * 2 + P[:, 1] * 40))), hx('f7a8dc'), .85 * ss(.45, 1, .5 + .5 * np.sin(AN(P) * 3 - P[:, 1] * 30 + 2))), hx('ffffff'), .9 * ss(.10, .06, np.abs(np.mod(AN(P) * 5 / 6.283 + P[:, 1] * 3, 1) - .5)))
    return bowl('bowl_moon', 'c9c6ee', irid, gloss=.95, f=g, inside='dfe6fa')
@prop
def bowl_water():
    def fn(P, N, c):
        a = np.mod(AN(P) + .39, .785) - .39; u, y = a * .22, P[:, 1] - .058; d = np.where(y > 0, np.abs(u) * 1.0 + y * .52, np.hypot(u, y)) ; return mixc(mixc(c, hx('ffffff'), ss(.020, .017, d)), hx('ffffff'), band(P, .118, .005))
    return bowl('bowl_water', '58b4e0', fn, inside='c8ecf6')
@prop
def bowl_check():
    fn = lambda P, N, c: mixc(mixc(c, hx('f4ead6'), 1. * (np.mod(np.floor((AN(P) + 7) / .2618) + np.floor((P[:, 1] - .018) / .030 + 20), 2) == 0) * (P[:, 1] > .018) * (P[:, 1] < .108)), hx('d9472f'), 1. * (P[:, 1] > .110) + 1. * (P[:, 1] < .016)); return bowl('bowl_check', '25222c', fn, inside='f4ead6')
@prop
def bowl_berry():
    def fn(P, N, c):
        a, y = AN(P), P[:, 1]; r = np.round((y - .030) / .032); s = np.mod(a + r * .16, .32) - .16; d = np.hypot(s * .21 / .60, (y - .030 - r * .032) * .72); return mixc(mixc(c, hx('ffe39a'), ss(.0080, .0060, d) * (y > .02) * (y < .098)), hx('a8263c'), .5 * ss(.0125, .0085, d) * (d > .0075) * (y > .02) * (y < .098))
    s = bowl('bowl_berry', 'e2485f', fn, inside='fff0ea')
    n = 97; m = 5; G = np.zeros((n, m, 3))
    for i in range(n):
        a = 2 * math.pi * i / (n - 1); w = math.cos(a * 14)
        for j in range(m): t = j / (m - 1); R = .238 + .036 * t + .010 * w * t; G[i, j] = (math.sin(a) * R, .128 - .010 * t * t + .010 * w * t, math.cos(a) * R)
    s.sheet(G, .011, 'fff3ee', 'frill', fn=lambda P, N, c, st: mixc(c, hx('ef8fa2'), ss(.80, .86, st[:, 1])), gloss=.4, ink=.6)
    return s
@prop
def bowl_bat():
    fn = lambda P, N, c: mixc(mixc(c, hx('d9a43a'), band(P, .118, .0035)), hx('d9a43a'), (P[:, 2] > .1) * dot(np.hypot(P[:, 0], P[:, 1] - .066), .028) * (1 - dot(np.hypot(P[:, 0] - .012, P[:, 1] - .073), .024))); s = bowl('bowl_bat', '2b2632', fn, gloss=.12, inside='4b2338')
    W = [(0, .030), (.050, .100), (.105, .130), (.185, .140), (.172, .090), (.180, .045), (.130, .056), (.115, .010), (.074, .030), (.048, -.012), (.0, .0)]
    for x in (1, -1): R = ry(-x * .55) @ rz(0); s.loft([(x * a, b) for a, b in W][::-x], bev(.012, .007), '6a4a86', (x * .205, .050, .02), R, 'wing', fn=lambda P, N, c, x=x: mixc(c, INK, .75 * (P[:, 0] * x > .02) * np.maximum.reduce([ss(.0030, .0016, np.abs(np.cross(np.array([x * ex, ey]) / math.hypot(ex, ey), np.stack([P[:, 0], P[:, 1] - .03], 1)))) for ex, ey in ((.15, .055), (.11, -.02))])), ink=.6)
    return s
@prop
def bowl_wood():
    s = Prop('bowl_wood', .0145, 1024, .9, .025, .9); s.part('top', lambda p: box(p, (0, .155, 0), (.40, .018, .19), .014), 'c08850', fn=wood(0), flow=(1, 0, 0)); s.cut(lambda p: cyl(p, (.195, .16, 0), .148, .05, .002)); s.cut(lambda p: cyl(p, (-.195, .16, 0), .148, .05, .002))
    for x in (1, -1): s.part('leg%d' % x, lambda p, x=x: box(p, (x * .345, .075, 0), (.018, .078, .165), .010), 'a8713e', fn=wood(1)); s.part('bowl%d' % x, lambda p, x=x: lathe(p, (x * .195, .058, 0), [(0, 0), (.095, 0), (.144, .098), (.168, .120), (.168, .130), (.140, .128), (.092, .028), (0, .024)], .003), 'f3ead8', gloss=.5, hard=False, fine=.0115, flow=ringflow, fn=lambda P, N, c, x=x: mixc(c, hx('d9583f' if x > 0 else '4f86b8'), ss(.157, .161, np.hypot(P[:, 0] - x * .195, P[:, 2]))))
    s.part('bar', lambda p: box(p, (0, .055, 0), (.34, .016, .016), .006), 'a8713e', fn=wood(0), flow=(1, 0, 0)); return s
# ------------------------------------------------------------------ loose food and liquids
def bit(id, col, f, fn=None, res=.006, gloss=0): s = Prop(id, res, 256, .55, .012, .6); s.feature = 9; s.part('b', f, col, fn=fn, gloss=gloss, hard=False); return s
@prop
def bit_kibble(): return bit('bit_kibble', 'b06a34', lambda p: prism((p[..., 0], p[..., 2]), p[..., 1], star(4, .036, .021), .010, .006), lambda P, N, c: mixc(c, hx('7a4422'), dot(np.hypot(P[:, 0], P[:, 2]), .008)))
@prop
def bit_fish(): return bit('bit_fish', 'd9963e', lambda p: smin(ellipsoid(p, (.006, 0, 0), (.036, .012, .020)), prism((p[..., 0], p[..., 2]), p[..., 1], [(-.022, 0), (-.052, .024), (-.044, 0), (-.052, -.024)], .009, .004), .006), lambda P, N, c: mixc(c, INK, dot(np.hypot(P[:, 0] - .025, P[:, 2] - .004), .0040, .001)))
@prop
def bit_tuna(): return bit('bit_tuna', 'e0a184', lambda p: box(p, (0, 0, 0), (.036, .017, .024), .010, ry(.3)) - .004 * np.sin(p[..., 0] * 160), lambda P, N, c: mixc(c, hx('b87058'), .6 * (np.sin(P[:, 0] * 260) > .5)))
@prop
def bit_salmon(): return bit('bit_salmon', 'f58a5e', lambda p: box(p, (0, 0, 0), (.045, .010, .026), .008) + .012 * p[..., 0] * 0, lambda P, N, c: mixc(c, hx('ffe0cc'), ss(.24, .16, np.abs(np.mod((P[:, 0] + .4 * np.abs(P[:, 2])) / .020, 1) - .5))), gloss=.3)
@prop
def bit_cake(): return bit('bit_cake', 'f3cf8c', lambda p: box(p, (0, 0, 0), (.030, .026, .026), .010), lambda P, N, c: mixc(mixc(c, hx('f7a3b8'), 1. * (P[:, 1] > .012)), hx('e2526a'), 1. * (np.abs(P[:, 1] + .005) < .004)))
@prop
def bit_sushi():
    return bit('bit_sushi', 'fbf7ee', lambda p: cyl(p, (0, 0, 0), .032, .018, .006), lambda P, N, c: mixc(mixc(c, hx('24352f'), ss(.027, .029, np.hypot(P[:, 0], P[:, 2]))), hx('f27a4e'), dot(np.hypot(P[:, 0], P[:, 2]), .012)))
def fluid(id, col, hi):
    s = Prop(id, .02, 512, 0, .03); s.loft(circ(.205, 48), [(-.010, -.006), (0, -.002), (-.004, .002)], col, (0, 0, 0), FLAT, 'f', gloss=.7, fn=lambda P, N, c: mixc(mixc(c, hx(hi), .9 * ss(.12, .06, np.abs(np.mod(np.hypot(P[:, 0] - .02, P[:, 1]) / .058, 1) - .5)) * (np.sin(np.arctan2(P[:, 1], P[:, 0]) * 2 + np.hypot(P[:, 0], P[:, 1]) * 30) > .1)), hx('ffffff'), .9 * ss(1.1, .9, np.hypot((P[:, 0] + .09) / .035, (P[:, 1] - .08) / .014)))); return s
@prop
def fluid_water(): return fluid('fluid_water', '7fd0ee', 'd8f4fb')
@prop
def fluid_milk(): return fluid('fluid_milk', 'fffaf0', 'f0dfc8')
# ------------------------------------------------------------------ food as it is sold and carried
@prop
def food_kibble():
    s = Prop('food_kibble', .0125, 1024, .9, .025, .9); s.feature = 9
    def bag(p): t = np.clip(p[..., 1] / .34, 0, 1); w = .118 + .012 * np.sin(t * 3.1); d = .072 * (1 - .62 * np.clip((t - .62) / .38, 0, 1)); return smax(smax(np.abs(p[..., 0]) - w, np.abs(p[..., 2]) - d, .03), np.abs(p[..., 1] - .165) - .163, .018)
    def art(P, N, c):
        x, y = P[:, 0], P[:, 1]; f = N[:, 2] > .3; c = mixc(c, hx('fbeed6'), 1. * (y < .085 + .010 * np.sin(x * 60))); c = mixc(c, hx('fbeed6'), f * dot(np.hypot(x, y - .175), .066)); c = mixc(c, INK, f * ss(.0032, .0016, np.abs(np.hypot(x, y - .175) - .066)))
        for sx in (1, -1): c = mixc(c, hx('3b3543'), f * ss(.002, 0, np.maximum(np.abs(x - sx * .028) * 1.5 - (.224 - y), .19 - y)) * (y < .226))
        c = mixc(c, hx('3b3543'), f * ss(1.05, .97, np.hypot(x / .046, (y - .172) / .036)))
        for sx in (1, -1): c = mixc(c, hx('ffd15c'), f * ss(1.1, .9, np.hypot((x - sx * .020) / .010, (y - .176) / .011))); c = mixc(c, INK, f * ss(1.1, .9, np.hypot((x - sx * .020) / .0038, (y - .176) / .009)))
        for i in range(5): c = mixc(c, hx('b06a34'), f * star2(x - (i - 2) * .040, y - .042 - .010 * (i % 2), .015, 4, .55))
        c = mixc(c, hx('a8322f'), 1. * (np.abs(y - .292) < .007)); return mixc(c, INK, .5 * ss(.0035, .0015, np.abs(np.abs(x) - .098 - .01 * np.sin(y * 24))) * (y > .09))
    s.part('bag', bag, 'd9503f', fn=art, hard=False); s.part('fold', lambda p: box(p, (0, .325, .006), (.112, .018, .032), .010), 'c1402f', hard=False); s.part('clip', lambda p: box(p, (.055, .325, .030), (.012, .030, .012), .005), 'ffd15c', gloss=.5, fine=.008, hard=False); return s
def canned(id, col, fn):
    s = Prop(id, .0115, 1024, .9, .02, .9); s.feature = 9; s.part('can', lambda p: cyl(p, (0, .048, 0), .115, .046, .010), 'cfd4dc', gloss=.7, hard=False, flow=ringflow, fn=lambda P, N, c: mixc(c, fn(P), 1. * (P[:, 1] > .015) * (P[:, 1] < .081) * (np.hypot(P[:, 0], P[:, 2]) > .108))); return s
def fish2(u, v_, r):
    b = ss(1.05, .95, np.hypot(u / r, v_ / (r * .46))); t = 1. * (u < -r * .8) * (u > -r * 1.55) * (np.abs(v_) < (-u - r * .7) * .62); return np.maximum(b, t)
@prop
def food_tuna():
    def lab(P): a = np.mod(AN(P) + .52, 1.047) - .52; c = np.tile(hx('2f7fa8'), (len(P), 1)); c = mixc(c, hx('fbeed6'), fish2(a * .115, P[:, 1] - .048, .026)); c = mixc(c, INK, dot(np.hypot(a * .115 - .015, P[:, 1] - .051), .0028, .001)); return mixc(c, hx('ffd15c'), 1. * (np.abs(P[:, 1] - .020) < .004) + 1. * (np.abs(P[:, 1] - .076) < .004))
    s = canned('food_tuna', '2f7fa8', lab); s.cut(lambda p: cyl(p, (0, .100, 0), .098, .022, .004)); s.part('fish', lambda p: ellipsoid(p, (0, .078, 0), (.108, .030, .108)) - .0022 * np.sin(p[..., 0] * 70 + 2 * np.sin(p[..., 2] * 40)), 'e8ad90', hard=False, fn=lambda P, N, c: mixc(c, hx('c27a60'), .55 * (np.sin(P[:, 0] * 110 + 3 * np.sin(P[:, 2] * 50)) > .5)))
    s.sheet(tube(curve([(-.03, .100, -.10), (-.05, .150, -.115), (0, .185, -.118), (.05, .150, -.115), (.03, .100, -.10)], 17), .006, 6), .003, 'cfd4dc', 'ring', wrap=True, gloss=.7, ink=.6)
    s.sheet(leaf((.02, .102, .02), (.7, .5, .3), (0, 1, 0), .06, .016, .3, .2, 5, 7), .006, '6fa85c', 'herb', ink=.6); return s
def plate(s, col='f3ead8', edge='4f86b8', r=.150): s.loft(circ(r, 56), [(-.060, 0), (-.004, .020), (0, .025), (-.004, .029), (-.012, .028), (-.052, .013), (-r * .9, .013)], col, (0, 0, 0), FLAT, 'plate', fn=lambda P, N, c: mixc(c, hx(edge), 1. * (np.abs(np.hypot(P[:, 0], P[:, 1]) - r * .88) < r * .035) * (N[:, 2] > .2)), gloss=.5)
@prop
def food_salmon():
    s = Prop('food_salmon', .0115, 1024, .9, .018, .9); plate(s)
    for i, (x, z, a) in enumerate([(-.028, -.012, .25), (.034, .014, -.1)]): s.part('st%d' % i, lambda p, x=x, z=z, a=a: smax(box(p, (x, .046 + .012 * i, z), (.078, .022, .042), .016, ry(a) @ rz(-.12 * i)), -9 - 0 * p[..., 0], .01), 'f58a5e', gloss=.35, hard=False, fine=.0095, fn=lambda P, N, c, a=a, x=x, z=z: (lambda q: mixc(mixc(c, hx('ffe6d6'), ss(.15, .09, np.abs(np.mod((q[:, 0] + .5 * np.abs(q[:, 2])) / .026, 1) - .5)) * (N[:, 1] > .2)), hx('c9c2cc'), 1. * (q[:, 2] < -.034)))((P - [x, 0, z]) @ ry(a)))
    s.loft(circ(.030, 20), bev(.004, .002), 'ffe27a', (.085, .040, .070), rx(-1.1) @ rz(.3), 'lemon', fn=lambda P, N, c: (lambda r, a: mixc(mixc(c, hx('fff6cf'), ss(.026, .024, r) * (r > .021)), hx('fffbe0'), ss(.10, .05, np.abs(np.mod(a * 8 / 6.283, 1) - .5)) * (r < .022)))(np.hypot(P[:, 0], P[:, 1]), np.arctan2(P[:, 1], P[:, 0])), ink=.6); return s
@prop
def food_cake():
    s = Prop('food_cake', .0125, 1024, .9, .02, .9); plate(s, edge='e58a96', r=.155); s.part('cake', lambda p: cyl(p, (0, .065, 0), .108, .052, .012), 'f3cf8c', hard=False, flow=ringflow, fn=lambda P, N, c: mixc(mixc(c, hx('e2526a'), 1. * (np.abs(P[:, 1] - .055) < .006)), hx('c99a52'), .4 * (np.sin(P[:, 0] * 260) * np.sin(P[:, 1] * 310) * np.sin(P[:, 2] * 240) > .35)))
    s.part('ice', lambda p: smin(cyl(p, (0, .118, 0), .112, .013, .012), torus(p, (0, .116, 0), .100, .015 + .006 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 9), 1), .01), 'f7a3b8', k=.004, gloss=.4, hard=False)
    s.part('drip', lambda p: np.where(p[..., 1] < .120, smax(np.abs(np.hypot(p[..., 0], p[..., 2]) - .111) - .009, .070 + .030 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 9) - p[..., 1], .008), 9).astype(F) * .8, 'f7a3b8', k=.006, gloss=.4, hard=False, seam=0)
    for i in range(6): a = i * 1.047; s.part('cr%d' % i, lambda p, a=a: ellipsoid(p, (math.sin(a) * .075, .140, math.cos(a) * .075), (.019, .017, .019)), 'fff6ee', fine=.0085, hard=False)
    s.sheet(tube([(0, .125, 0), (0, .2, 0)], .0095, 8), .004, 'ffffff', 'candle', wrap=True, fn=lambda P, N, c, st: mixc(c, hx('58b4e0'), 1. * (np.mod(st[:, 1] * 4 + st[:, 0], 1) < .5)), ink=.6); s.sheet(tube([(0, .200, 0), (0, .214, 0), (0, .232, 0), (0, .255, 0)], [.004, .013, .011, .002], 8), .003, 'ffc93f', 'flame', wrap=True, glow=1, ink=.6)
    s.loft(star(5, .028, .014), bev(.004, .002), 'c98a4a', (.055, .150, .045), rx(-.5), 'biscuit', ink=.6); return s
@prop
def food_sushi():
    s = Prop('food_sushi', .0110, 1024, .9, .018, .9); s.part('board', lambda p: box(p, (0, .024, 0), (.165, .010, .085), .006), 'c08850', fn=wood(0), flow=(1, 0, 0))
    for x in (1, -1): s.part('ft%d' % x, lambda p, x=x: box(p, (x * .105, .008, 0), (.012, .010, .075), .004), '9c6a3e', fn=wood(2))
    for i, x in enumerate((-.090, -.005)):
        s.part('rice%d' % i, lambda p, x=x: box(p, (x, .055, .0), (.030, .020, .052), .018, ry(.2)), 'fbf7ee', fine=.0085, hard=False, fn=lambda P, N, c: mixc(c, hx('e2d8c6'), .5 * (np.sin(P[:, 0] * 420) * np.sin(P[:, 1] * 380 + 1) * np.sin(P[:, 2] * 400) > .3)))
        s.part('top%d' % i, lambda p, x=x: box(p - v(0, 0, 0), (x, .083 - 0, .0), (.034, .010, .062), .009, ry(.2)), ['f58a5e', 'e0506a'][i], fine=.0085, gloss=.4, hard=False, fn=lambda P, N, c, x=x: mixc(c, hx('ffe6d6'), ss(.17, .10, np.abs(np.mod((P[:, 2] + .5 * (P[:, 0] - x)) / .024, 1) - .5))))
        s.part('nori%d' % i, lambda p, x=x: box(p, (x, .068, .0), (.037, .029, .011), .006, ry(.2)), '24352f', fine=.0085, hard=False)
    for i, (z, c) in enumerate(((-.036, 'f27a4e'), (.036, '8fc46a'))): s.part('roll%d' % i, lambda p, z=z: cylinder(p, (.092, .064, z), .030, .026, .005, 0), '24352f', fine=.0085, hard=False, fn=lambda P, N, q, z=z, c=c: (lambda r: mixc(mixc(q, hx('fbf7ee'), ss(.026, .024, r) * (np.abs(N[:, 0]) > .5)), hx(c), ss(.012, .010, r) * (np.abs(N[:, 0]) > .5)))(np.hypot(P[:, 1] - .064, P[:, 2] - z)))
    return s
@prop
def food_milk():
    s = Prop('food_milk', .0115, 1024, .9, .02, .9); s.feature = 9
    s.part('bottle', lambda p: lathe(p, (0, 0, 0), [(0, 0), (.070, 0), (.078, .015), (.078, .115), (.060, .155), (.036, .180), (.034, .215), (.040, .222), (.040, .232), (0, .232)], .004), 'fffdf6', gloss=.6, hard=False, flow=ringflow, fn=lambda P, N, c: (lambda a: mixc(mixc(mixc(c, hx('cfe6f2'), 1. * (P[:, 1] > .168) * (P[:, 1] < .215)), hx('58b4e0'), 1. * (np.abs(P[:, 1] - .070) < .042)), hx('ffffff'), paw2(a * .078, P[:, 1] - .070, .026)))(np.mod(AN(P) + .785, 1.571) - .785))
    s.part('cap', lambda p: cyl(p, (0, .232, 0), .046, .014, .008), 'e2526a', gloss=.4, hard=False); return s
@prop
def treat_fish():
    s = Prop('treat_fish', .009, 1024, .8, .015, .8)
    for i, (x, z, a, y) in enumerate([(-.065, .015, .4, .014), (.055, -.030, -.5, .014), (.025, .042, .9, .032)]):
        R = ry(a); f = lambda p, x=x, z=z, y=y, R=R: (lambda q: smin(ellipsoid(q, (.010, 0, 0), (.062, .013, .034)), prism((q[..., 0], q[..., 2]), q[..., 1], [(-.040, 0), (-.088, .036), (-.074, 0), (-.088, -.036)], .008, .004), .010))((p - v(x, y, z)) @ R.astype(F))
        s.part('f%d' % i, f, 'e09a3e', k=.002, hard=False, fn=lambda P, N, c, x=x, z=z, y=y, R=R: (lambda q: mixc(mixc(mixc(c, hx('b56a24'), .75 * ss(1.0, 1.35, np.hypot(q[:, 0] / .055, q[:, 2] / .030)) * (q[:, 0] > -.04)), INK, dot(np.hypot(q[:, 0] - .045, q[:, 2] - .008), .0045, .0012)), hx('a85f20'), .9 * (np.abs(np.hypot(q[:, 0] - .055, q[:, 2]) - .032) < .0022) * (np.abs(q[:, 2]) < .024) + .8 * (np.abs(np.hypot(q[:, 0] - .02, q[:, 2]) - .032) < .0022) * (np.abs(q[:, 2]) < .024) * (q[:, 0] < .01)))((P - [x, y, z]) @ R))
    return s
# ------------------------------------------------------------------ toys
def feathers(s, o, n=5, L=.17, cols=('ef5f7a', 'ffd15c', '58c2c9', 'a77be0', 'ff9a4a'), down=1):
    for i in range(n):
        a = i * 2 * math.pi / n + .3; d = np.array([math.sin(a) * .62, -down, math.cos(a) * .62]); G = leaf(o, d, (math.sin(a), .3, math.cos(a)), L * (1 - .10 * (i % 2)), .030, .45, .25, 7, 15, .75)
        for j in range(15):
            for q in (0, 6): G[q, j] += (G[3, j] - G[q, j]) * (.55 if j % 3 == 2 and j > 3 else 0)       # little splits
        s.sheet(G, .006, cols[i % len(cols)], 'feather', fn=lambda P, N, c, st: mixc(mixc(c * (1 - .16 * ss(.25, .1, np.abs(np.mod((st[:, 1] - np.abs(st[:, 0] - .5) * .5) * 11, 1) - .5)))[:, None], hx('fff7e6'), .65 * ss(.80, .95, st[:, 1])), hx('fff7e6'), ss(.07, .04, np.abs(st[:, 0] - .5))), ink=.6)
@prop
def wand_lure():
    s = Prop('wand_lure', .009, 1024, .8, .014, .8); s.part('bead', lambda p: ellipsoid(p, (0, 0, 0), (.026, .022, .026)), 'd9a43a', gloss=.8, hard=False); s.part('bell', lambda p: ellipsoid(p, (0, .036, 0), (.018, .018, .018)), 'ffd15c', gloss=.9, hard=False); feathers(s, np.array([0, -.012, 0])); return s
@prop
def wand_stick():
    s = Prop('wand_stick', .010, 512, .8, .016, .8); s.part('grip', lambda p: capsule(p, (0, 0, 0), (0, .17, 0), .020, .017), '3f6f9e', hard=False, fn=lambda P, N, c: mixc(c, hx('fbeed6'), 1. * (np.mod(P[:, 1] / .034 + AN(P) / 6.283, 1) < .35))); s.sheet(tube(curve([(0, .16, 0), (0, .45, 0), (0, .75, 0)], 12), np.linspace(.011, .006, 12), 8), .004, 'c08850', 'stick', wrap=True, ink=.7); return s
@prop
def toy_wand():
    s = Prop('toy_wand', .011, 1024, .85, .016, .8); A = curve([(-.30, .02, 0), (-.17, .20, 0), (.02, .40, 0), (.20, .505, 0), (.30, .50, 0)], 22); s.sheet(tube(A, np.linspace(.012, .006, 22), 8), .004, 'c08850', 'stick', wrap=True); s.part('grip', lambda p: chain(p, A[:7], [.021] * 7, .01), '3f6f9e', hard=False, fn=lambda P, N, c: mixc(c, hx('fbeed6'), 1. * (np.mod((P[:, 0] + P[:, 1]) / .036, 1) < .35)))
    s.sheet(tube(curve([(.30, .50, 0), (.325, .42, 0), (.31, .33, 0), (.315, .255, 0)], 10), .0035, 6), .002, 'fbeed6', 'string', wrap=True, ink=.5); s.part('bead', lambda p: ellipsoid(p, (.315, .240, 0), (.024, .020, .024)), 'd9a43a', gloss=.8, hard=False); feathers(s, np.array([.315, .228, 0]), 5, .19); return s
@prop
def toy_yarn():
    s = Prop('toy_yarn', .018, 1024, .85, .02, .9); c = np.array([0, .14, 0]); s.part('core', lambda p: ellipsoid(p, tuple(c), (.128, .128, .128)), 'c8405a', hard=False); r = np.random.default_rng(3)
    for i in range(24):
        n = r.normal(size=3); n /= np.linalg.norm(n); u = np.cross(n, [.3, 1, .2]); u /= np.linalg.norm(u); w = np.cross(n, u); off = r.uniform(-.62, .62); R = .134; t = np.linspace(0, 2 * math.pi, 37); P = c + n * off * R + (np.cos(t)[:, None] * u + np.sin(t)[:, None] * w) * R * math.sqrt(1 - off * off); s.sheet(tube(P, .0105, 6), .004, ['ef5f7a', 'e24e6c', 'f57a90'][i % 3], 'yarn', wrap=True, fn=lambda P, N, q, st: mixc(q, hx('a82c48'), .55 * ss(.22, .10, np.abs(np.mod(st[:, 1] * 34 + st[:, 0], 1) - .5))), ink=.45)
    s.sheet(tube(curve([(.10, .06, .09), (.17, .012, .12), (.24, .011, .05), (.31, .011, .11), (.35, .011, .06)], 26), .0105, 6), .004, 'ef5f7a', 'tail', wrap=True, ink=.7); return s
@prop
def toy_mouse():
    s = Prop('toy_mouse', .0125, 1024, .9, .02, .9); g = '8f93b8'
    s.part('body', lambda p: smin(ellipsoid(p, (-.01, .062, 0), (.105, .064, .070)), ellipsoid(p, (.085, .048, 0), (.058, .038, .040)), .04), g, hard=False, flow=(1, 0, 0), fn=lambda P, N, c: mixc(mixc(mixc(c, hx('f0a9a0'), ss(.132, .135, P[:, 0])), hx('fbeed6'), 1. * (np.abs(P[:, 2]) < .0030 * 1) * (P[:, 1] > .06) * (np.mod(P[:, 0] / .020, 1) < .6)), hx('e8d5b5'), star2(P[:, 0] + .045, P[:, 1] - .070, .026, 4, .5) * (np.abs(N[:, 2]) > .4)))
    for z in (1, -1):
        s.loft(circ(.036, 22), bev(.007, .005), g, (.035, .125, z * .050), ry(math.pi / 2 - z * .5) @ rx(-.25), 'ear', fn=lambda P, N, c: mixc(c, hx('f4b6ae'), dot(np.hypot(P[:, 0], P[:, 1]), .025)), ink=.8); s.part('eye%d' % z, lambda p, z=z: ellipsoid(p, (.102, .064, z * .030), (.0095, .0095, .0075)), '17121c', gloss=.9, fine=.006, hard=False)
        for k in range(3): s.sheet(tube([(.130, .046, z * .010), (.140 - .004 * k, .050 + .012 * (k - 1), z * .070)], .0018, 5), .001, '3b3543', 'wh', wrap=True, ink=0)
    s.sheet(tube(curve([(-.105, .045, 0), (-.18, .020, .03), (-.25, .014, -.04), (-.32, .016, .02)], 20), np.linspace(.011, .006, 20), 7), .004, 'f0a9a0', 'tail', wrap=True, ink=.8); return s
@prop
def toy_ball():
    s = Prop('toy_ball', .0115, 1024, .9, .018, .9); c = (0, .105, 0); s.part('ball', lambda p: ellipsoid(p, c, (.105, .105, .105)), 'f2b632', gloss=.85, hard=False, flow=ringflow, fn=lambda P, N, q: mixc(q, hx('d9583f'), 1. * (np.abs(P[:, 1] - .105) < .017)))
    s.cut(lambda p: box(p, (0, .038, 0), (.010, .045, .15), .008), .006); s.cut(lambda p: box(p, (0, .038, 0), (.15, .045, .010), .008), .006); s.cut(lambda p: ellipsoid(p, c, (.086, .086, .086)), .004); s.part('clap', lambda p: ellipsoid(p, (0, .055, 0), (.026, .026, .026)), '4a4652', gloss=.6, hard=False)
    s.part('loop', lambda p: torus(p, (0, .222, 0), .020, .007, 2), 'd99a22', gloss=.8, fine=.007, hard=False); return s
@prop
def toy_fish():
    s = Prop('toy_fish', .0135, 1024, .9, .02, .9)
    def scal(P, N, c):
        r = np.round((P[:, 0] + .10) / .030); z = np.mod(P[:, 1] + (np.mod(r, 2)) * .019, .038) - .019; m = np.abs(np.hypot((P[:, 0] + .10 - r * .030 + .008), z) - .020); c = mixc(c, hx('24608a'), .8 * ss(.0040, .0020, m) * (P[:, 0] < .085) * (P[:, 0] > -.17)); c = mixc(c, hx('fbeed6'), ss(.088, .092, P[:, 0])); c = mixc(c, INK, .9 * ss(.0040, .002, np.abs(P[:, 0] - .090)))
        for q in (0,): d = np.hypot(P[:, 0] - .150, P[:, 1] - .115); c = mixc(c, hx('ffffff'), dot(d, .020)); c = mixc(c, INK, dot(d, .012) + ss(.003, .0015, np.abs(d - .020)))
        c = mixc(c, INK, ss(.0035, .0018, np.abs(P[:, 1] - .070 + .3 * (P[:, 0] - .19))) * (P[:, 0] > .170)); return mixc(c, hx('ef8fa2'), dot(np.hypot(P[:, 0] - .125, P[:, 1] - .078), .012))
    s.part('body', lambda p: ellipsoid(p, (.02, .092, 0), (.200, .088, .058)), '58a8d0', hard=False, flow=(1, 0, 0), fn=scal); s.part('tail', lambda p: prism((p[..., 0], p[..., 1] - .092), p[..., 2], [(-.13, 0), (-.27, .100), (-.235, 0), (-.27, -.080)], .022, .018), 'f27a4e', k=.02, hard=False, fn=lambda P, N, c: mixc(c, hx('fbeed6'), ss(.2, .1, np.abs(np.mod((P[:, 1] - .092) / (-P[:, 0] - .06) * 5, 1) - .5)) * (P[:, 0] < -.19)))
    s.part('fin', lambda p: prism((p[..., 0], p[..., 1]), p[..., 2], [(-.05, .165), (.0, .225), (.07, .165)], .018, .012), 'f27a4e', k=.012, hard=False); return s
@prop
def toy_laser():
    s = Prop('toy_laser', .0105, 1024, .9, .016, .8); R = rz(math.pi / 2)
    s.part('tube', lambda p: smin(cylinder(p, (0, .030, 0), .028, .115, .008, 0), cylinder(p, (.125, .030, 0), .023, .018, .006, 0), .006), '3b3f5c', gloss=.7, hard=False, fn=lambda P, N, c: mixc(mixc(mixc(c, hx('d9dde6'), 1. * (P[:, 0] > .105)), hx('ffd15c'), 1. * (np.abs(P[:, 0] - .098) < .005)), hx('8f96c8'), .8 * (np.mod(P[:, 0] / .012, 1) < .4) * (P[:, 0] < -.04)))
    s.part('btn', lambda p: cyl(p, (.045, .060, 0), .012, .007, .004), 'ef3f4f', gloss=.6, fine=.006, hard=False); s.part('tip', lambda p: ellipsoid(p, (.146, .030, 0), (.006, .012, .012)), 'ff5060', glow=1, fine=.006, hard=False)
    s.sheet(tube(curve([(-.115, .030, 0), (-.150, .040, .01), (-.180, .015, .04), (-.150, .008, .07), (-.118, .012, .04)], 18), .006, 6), .003, 'ef3f4f', 'strap', wrap=True, ink=.7); return s
@prop
def toy_tunnel():
    s = Prop('toy_tunnel', .03, 1024, 1, .035); n = 41; m = 40; G = np.zeros((m, n, 3)); L = .50; R0 = .345
    for j in range(n):
        x = -L + 2 * L * j / (n - 1); R = R0 + .016 * math.cos(j / (n - 1) * math.pi * 2 * 8)
        for i in range(m): a = -2 * math.pi * i / m; y = .345 + math.cos(a) * R; G[i, j] = (x, max(y, .006), math.sin(a) * R)
    s.sheet(G, .020, 'f2b632', 'tun', wrap=True, fn=lambda P, N, c, st: (lambda inn: mixc(mixc(mixc(mixc(c, hx('ef6f5a'), 1. * (np.mod(st[:, 1] * 4 + .125, 1) < .5)), hx('fbeed6'), ss(.030, .022, np.abs(np.mod(st[:, 1] * 4 + .375, .5) - .25))), hx('fbeed6'), .95 * paw2(np.where(P[:, 2] > 0, P[:, 0] - np.round(P[:, 0] / .25) * .25, 9), P[:, 1] - .36, .055)), hx('7a4a8c'), inn))(1. * ((P[:, 1] - .345) * N[:, 1] + P[:, 2] * N[:, 2] < 0)))
    for x in (1, -1): t = np.linspace(0, 2 * math.pi, 49); s.sheet(tube(np.stack([0 * t + x * L, np.maximum(.345 + np.cos(t) * (R0 + .018), .018), np.sin(t) * (R0 + .018)], 1), .018, 8), .006, '3f8f9a', 'rim', wrap=True, ink=.8)
    s.sheet(tube(curve([(L, .68, 0), (L + .01, .60, .0), (L, .53, 0)], 7), .004, 6), .002, 'fbeed6', 'cord', wrap=True, ink=.4); s.part('pom', lambda p: ellipsoid(p, (L, .500, 0), (.045, .045, .045)) - .006 * np.sin(p[..., 0] * 80) * np.sin(p[..., 1] * 80) * np.sin(p[..., 2] * 80), '58c2c9', fine=.016, hard=False); return s
@prop
def toy_cyber():
    s = Prop('toy_cyber', .012, 1024, .9, .018, .8); s.part('ball', lambda p: ellipsoid(p, (0, .105, 0), (.105, .105, .105)), '8f7bff', gloss=.6, hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('ff8fd8'), ss(-.05, .08, P[:, 1] - .105 + .04 * np.sin(P[:, 0] * 30))), hx('4fd8f0'), .8 * ss(.02, .10, -P[:, 1] + .09)))
    for k, (a, b) in enumerate(((0, .5), (1.05, -.5), (2.1, .2))):
        t = np.linspace(0, 2 * math.pi, 61); R = ry(a) @ rx(math.pi / 2 - b) ; P = np.stack([np.cos(t), 0 * t, np.sin(t)], 1) @ R.T * .1065 + [0, .105, 0]; s.sheet(tube(P, .0062, 6), .003, 'bfffe8', 'ring', wrap=True, glow=1, ink=.6)
    return s
@prop
def toy_bat():
    s = Prop('toy_bat', .0125, 1024, .9, .02, .9); b = '4a3a5e'
    def face(P, N, c):
        f = P[:, 2] > .02
        for x in (1, -1): c = mixc(c, hx('ffd15c'), f * dot(np.hypot(P[:, 0] - x * .030, P[:, 1] - .105), .0165)); c = mixc(c, INK, f * ss(1.1, .9, np.hypot((P[:, 0] - x * .030) / .006, (P[:, 1] - .105) / .012)) + f * ss(.0028, .0014, np.abs(np.hypot(P[:, 0] - x * .030, P[:, 1] - .105) - .0165))); c = mixc(c, hx('ffffff'), f * ss(.002, 0, np.maximum(np.abs(P[:, 0] - x * .012) * 1.6 - (P[:, 1] - .058), P[:, 1] - .074))); c = mixc(c, hx('e07a98'), f * .8 * dot(np.hypot(P[:, 0] - x * .056, P[:, 1] - .082), .010))
        c = mixc(c, INK, f * ss(.0028, .0014, np.abs(P[:, 1] - .075)) * (np.abs(P[:, 0]) < .024)); return mixc(c, hx('7a648f'), 1. * (P[:, 1] < .052) * (np.hypot(P[:, 0] / .045, (P[:, 1] - .03) / .045) < 1) * f)
    s.part('body', lambda p: ellipsoid(p, (0, .088, 0), (.082, .088, .070)), b, hard=False, fn=face)
    for x in (1, -1):
        s.part('ear%d' % x, lambda p, x=x: (lambda q: smax(np.hypot(q[..., 0], q[..., 2] * 1.5) + q[..., 1] * .55 - .040, -q[..., 1] - .02, .012))((p - v(x * .045, .160, 0)) @ rz(-x * .35).astype(F)), b, k=.01, hard=False, fn=lambda P, N, c: mixc(c, hx('e07a98'), .9 * (N[:, 2] > .55) * (P[:, 1] > .165) * (P[:, 1] < .205)))
        W = [(0, .035), (.055, .085), (.115, .100), (.165, .080), (.150, .040), (.118, .030), (.108, -.004), (.075, .012), (.050, -.030), (.0, -.020)]; s.loft([(x * p_, q) for p_, q in W][::-x], bev(.012, .009), '6a4a80', (x * .070, .085, -.012), ry(x * .30), 'wing', fn=lambda P, N, c, x=x: mixc(c, INK, .8 * np.maximum.reduce([ss(.0042, .0022, np.abs(np.cross(np.array([x * ex, ey]) / math.hypot(ex, ey), np.stack([P[:, 0], P[:, 1] - .03], 1)))) * (P[:, 0] * x > .01) for ex, ey in ((.13, .035), (.11, -.03))])), ink=.8)
    s.sheet(tube(curve([(0, .170, -.01), (.01, .23, -.01), (-.01, .29, 0)], 9), .0035, 6), .002, 'fbeed6', 'str', wrap=True, ink=.4); return s
