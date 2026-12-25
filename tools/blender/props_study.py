"""The study corner, the dressing room and the winter street: desk, laptop, notebook, books, mug, cushion, mirror, clothes rail, snow cat."""
from props_home import *
from props_food import paw2, dot
P_ = {}
def prop(f): P_[f.__name__] = f; return f
RF = lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1)
def line(d, w=.0022): return ss(w + .0012, w - .0006, np.abs(d))
@prop
def desk():
    """A low desk, top at .335. The front faces the player; the cat sits behind."""
    s = Prop('desk', .03, 1024, .9, .045); w = 'c08850'
    block(s, (0, .318, 0), .95, .262, .017, w, 'top', .010, FLAT, fn=wood(0), corner=.05)
    block(s, (0, .235, .205), .86, .062, .012, 'b27a44', 'apron', .008, fn=wood(0))
    for i, x in enumerate((-.56, 0, .56)):
        block(s, (x, .235, .222), .235, .046, .010, 'd9a05c', 'dr%d' % i, .010, fn=lambda P, N, c, x=x: mixc(wood(0)(P, N, c), hx('8a5a33'), line(np.maximum(np.abs(P[:, 0] - x) - .208, np.abs(P[:, 1] - .235) - .030))), corner=.015)
        s.part('knob%d' % i, lambda p, x=x: ellipsoid(p, (x, .235, .244), (.017, .017, .015)), 'e2b34e', gloss=.8, fine=.008, hard=False)
    for x in (1, -1): block(s, (x * .82, .235, 0), .012, .062, .205, 'b27a44', 'side%d' % x, .006, fn=wood(2))
    for i, (x, z) in enumerate([(1, 1), (1, -1), (-1, 1), (-1, -1)]): rod(s, (x * .82, .30, z * .195), (x * .875, 0, z * .215), .034, .020, 'a86f3c', 'leg%d' % i, fn=lambda P, N, c, st: wood(1)(P, N, c))
    return s
@prop
def laptop():
    """Open, with its lid towards the player and the screen towards the cat behind the desk."""
    s = Prop('laptop', .02, 1024, .8, .03, .9); m = 'b9a6e6'
    def keys(P, N, c):
        u, w = P[:, 0], P[:, 2]; k = (np.abs(np.mod(u, .030) - .015) < .0115) & (np.abs(np.mod(w + .02, .028) - .014) < .0105) & (np.abs(u) < .165) & (w > -.035) & (w < .075) & (N[:, 1] > .6); pad = (np.abs(u) < .05) & (np.abs(w + .085) < .030) & (N[:, 1] > .6); return mixc(mixc(c, hx('fff6ea'), 1. * k), hx('9d88d2'), 1. * pad)
    block(s, (0, .012, 0), .200, .130, .010, m, 'base', .007, FLAT, fn=keys, corner=.02)
    a = .30; R = rx(a); o = np.array([0, .022, .118]); up = R @ np.array([0, 1., 0]); c = o + up * .128; n = R @ np.array([0, 0, 1.])
    def lid(P, N, q):
        L = (P - c) @ R; f = (N @ n) > .5; u, w = L[:, 0], L[:, 1]; q = mixc(q, hx('ffd15c'), star2(u + .115, w - .062, .034) * f); q = mixc(q, hx('f58fb2'), heart2(u - .120, w + .060, .026) * f); q = mixc(q, hx('fff6ea'), dot(np.hypot(u, w), .052) * f); q = mixc(q, hx('7a5fd0'), paw2(u, w, .034) * f); q = mixc(q, hx('8fe0c8'), dot(np.hypot(u - .130, w - .070), .016) * f)
        b = ((N @ n) < -.5) & (np.abs(u) < .182) & (np.abs(w) < .108); q = mixc(q, hx('fdf3da'), 1. * b); return mixc(q, hx('8a7f92'), b * (np.mod(w, .024) < .006) * (np.abs(u) < .14 - .05 * np.sin(np.floor(w / .024) * 5)))
    block(s, tuple(c), .200, .126, .008, m, 'lid', .006, R, fn=lid, corner=.02, gloss=.2); return s
@prop
def notebook():
    s = Prop('notebook', .02, 1024, .8, .03, .9); block(s, (0, .006, 0), .210, .140, .005, 'e2647a', 'cover', .004, FLAT, corner=.012)
    def page(P, N, c):
        t = N[:, 1] > .5; u = np.abs(P[:, 0]) - .105; z = P[:, 2]; c = mixc(c, hx('c9b7dc'), .8 * t * (np.mod(z + .004, .024) < .003)); k = np.floor((z + .1) / .024); wig = np.sin(P[:, 0] * 260 + k * 3) * .0045; ln = np.abs(np.mod(z + .1, .024) - .014 - wig) < .0018
        L = P[:, 0] < 0; c = mixc(c, hx('4a3a6a'), .85 * t * ln * (np.abs(u) < .070 - .02 * np.mod(k, 3)) * (np.abs(z) < .098) * (L | (z < -.02))); c = mixc(c, hx('ffd15c'), .55 * t * L * (np.abs(z + .036) < .010) * (np.abs(u) < .05)); return mixc(c, hx('f58fb2'), t * heart2(P[:, 0] - .105, -(z - .045), .034))
    for x in (1, -1): block(s, (x * .1015, .020, 0), .097, .128, .009, 'fdf6e4', 'page%d' % x, .008, rz(x * .035) @ FLAT, fn=page, corner=.008)
    s.sheet(tube([(.02, .040, .10), (.035, .040, .088), (.13, .040, .012), (.142, .040, .003)], [.0015, .0085, .0085, .0085], 8), .003, 'f2b632', 'pencil', wrap=True, fn=lambda P, N, c, st: mixc(mixc(c, hx('f0d2a8'), 1. * (P[:, 0] < .036)), hx('f58fb2'), 1. * (P[:, 0] > .130))); return s
@prop
def bookpile():
    s = Prop('bookpile', .02, 1024, .8, .03, .9); y = 0
    for i, (c, h, w, d, a, x) in enumerate([('4f86b8', .030, .150, .098, .06, 0), ('d9584a', .024, .135, .092, -.16, .01), ('5fae8c', .034, .140, .088, .10, -.005), ('8f73e8', .022, .118, .084, -.28, .015)]):
        R = ry(a); f = lambda P, N, q, R=R, x=x, y=y, h=h, w=w, d=d: (lambda L: mixc(mixc(q, hx('fbf0d4'), 1. * ((L[:, 0] > w - .003) | (np.abs(L[:, 2]) > d + .5)) * (np.abs(L[:, 1]) < h - .007)), hx('f6d98a'), 1. * (np.abs(np.abs(L[:, 0]) - w * .72) < .006) * (L[:, 2] > d - .012)))((P - np.array([x, y + h, 0])) @ R)
        block(s, (x, y + h, 0), w, d, h, c, 'b%d' % i, .007, R @ FLAT, fn=f, corner=.010); y += 2 * h
    s.sheet(tube(curve([(.02, y - .002, .07), (.03, y + .002, .088), (.03, y - .03, .104), (.034, y - .075, .108)], 14), .0045, 6), .002, 'ffd15c', 'ribbon', wrap=True); return s
@prop
def mug():
    s = Prop('mug', .0065, 512, .9, .02, .9); s.feature = 9; s.part('mug', lambda p: lathe(p, (0, 0, 0), [(0, .006), (.050, .006), (.061, .022), (.064, .150), (.050, .150), (.049, .125), (0, .125)], .0045), 'f58fb2', gloss=.6, hard=False, flow=RF, fn=lambda P, N, c: mixc(mixc(mixc(c, hx('fff6ea'), dot(np.hypot(P[:, 0], P[:, 1] - .080), .036) * (P[:, 2] > .02)), hx('7a4a66'), paw2(P[:, 0], P[:, 1] - .078, .026) * (P[:, 2] > .02)), hx('7a4a30'), 1. * (np.hypot(P[:, 0], P[:, 2]) < .0515) * (P[:, 1] > .10)))
    s.part('h', lambda p: chain(p, [(.058, .125, 0), (.105, .122, 0), (.120, .080, 0), (.100, .042, 0), (.058, .040, 0)], [.011] * 5, .012), 'f58fb2', gloss=.6, hard=False)
    for i, (x, z) in enumerate([(-.015, .012), (.018, -.010)]): s.part('marsh%d' % i, lambda p, x=x, z=z: ellipsoid(p, (x, .132, z), (.016, .011, .016)), 'fff6ea', fine=.007, hard=False)
    return s
@prop
def pouf():
    """A flat round cushion, 1 across and .06 high, stretched to fit."""
    s = Prop('pouf', .02, 1024, .9, .035, .9); s.feature = 9
    def f(P, N, c):
        r = np.hypot(P[:, 0], P[:, 2]); a = np.arctan2(P[:, 0], P[:, 2]); t = N[:, 1] > .4; c = mixc(c, hx('fbe3ea'), t * ss(.31, .30, r)); c = mixc(c, hx('e2647a'), .9 * t * line(r - .345, .004)); k = 2 * np.pi / 12; q = np.mod(a, k) - k / 2; c = mixc(c, hx('fff6ea'), t * heart2(q * .395, r - .395, .030)); return mixc(c, hx('f58fb2'), t * paw2(P[:, 0], -P[:, 2], .15))
    s.part('c', lambda p: lathe(p, (0, 0, 0), [(0, .004), (.470, .004), (.490, .018), (.490, .036), (.470, .052), (.42, .058), (0, .058)], .003), 'f3a0b8', hard=False, flow=RF, fn=f)
    s.sheet(tube([(.494 * math.cos(t), .028, .494 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 64)], .0095, 8), .003, 'e2b34e', 'cord', wrap=True, gloss=.5, fn=lambda P, N, c, st: mixc(c, hx('9c6a1e'), .6 * (np.mod(st[:, 1] * 90 + st[:, 0] * 2, 1) < .25))); return s
@prop
def mirror():
    """A standing oval mirror with a bow, .94 high."""
    s = Prop('mirror', .02, 1024, .9, .035, .95); w = 'f7ead6'; C = (0, .52, 0); R = rx(-.06); E = lambda rx_, ry_, n=64: circ(1, n) * [rx_, ry_]
    s.loft(E(.272, .372), bev(.020, .012), w, C, R, 'frame', gloss=.35, fn=lambda P, N, c: mixc(mixc(c, hx('d9a43a'), line(np.hypot(P[:, 0] / .272, P[:, 1] / .372) - .985, .010)), hx('d9a43a'), line(np.hypot(P[:, 0] / .272, P[:, 1] / .372) - .845, .014)))
    def glass(P, N, c):
        k = P[:, 0] * .75 - P[:, 1] * .55; c = mixc(c, hx('9cc7e2'), ss(.0, -.35, P[:, 1])); return mixc(c, hx('f6fcff'), .85 * ((np.abs(k + .075) < .026) + (np.abs(k + .012) < .010)) * (N[:, 2] > .5))
    s.loft(E(.226, .320), bev(.006, .004), 'c4e2ef', tuple(np.array(C) + R @ np.array([0, 0, .020])), R, 'glass', gloss=.7, fn=glass)
    for x in (1, -1):
        rod(s, (x * .292, .74, 0), (x * .292, .035, 0), .017, .020, w, 'post%d' % x); s.part('ball%d' % x, lambda p, x=x: ellipsoid(p, (x * .292, .765, 0), (.026, .026, .026)), 'd9a43a', gloss=.8, fine=.010, hard=False)
        rod(s, (x * .292, .05, -.17), (x * .292, .022, .17), .020, .020, w, 'foot%d' % x); s.part('pin%d' % x, lambda p, x=x: capsule(p, (x * .262, .52, 0), (x * .315, .52, 0), .013), 'd9a43a', gloss=.8, fine=.010, hard=False)
    rod(s, (-.29, .11, 0), (.29, .11, 0), .013, .013, w, 'bar')
    for x in (1, -1): s.part('bow%d' % x, lambda p, x=x: ellipsoid((p - v(x * .062, .895, .018)) @ rz(x * .35).astype(F), (0, 0, 0), (.060, .038, .022)), 'f58fb2', fine=.010, hard=False)
    s.part('knot', lambda p: ellipsoid(p, (0, .890, .026), (.022, .024, .022)), 'e2647a', fine=.010, hard=False); return s
@prop
def rack():
    """A clothes rail with one piece from each of the four styles."""
    s = Prop('rack', .02, 1024, .9, .035, .95); m = 'e2b34e'
    for x in (1, -1):
        rod(s, (x * .43, 1.20, -.05), (x * .43, .04, -.05), .014, .014, m, 'post%d' % x, gloss=.7); rod(s, (x * .43, .040, -.155), (x * .43, .040, .055), .013, .013, m, 'foot%d' % x, gloss=.7)
        for z in (-.145, .045): s.part('w%d%d' % (x, z > 0), lambda p, x=x, z=z: ellipsoid(p, (x * .43, .020, z), (.014, .020, .020)), '4a4652', gloss=.6, fine=.009, hard=False)
        s.part('cap%d' % x, lambda p, x=x: ellipsoid(p, (x * .455, 1.205, -.05), (.022, .022, .022)), 'f58fb2', gloss=.7, fine=.010, hard=False)
    rod(s, (-.455, 1.205, -.05), (.455, 1.205, -.05), .013, .013, m, 'rail', gloss=.7); rod(s, (-.43, .16, -.05), (.43, .16, -.05), .010, .010, m, 'low', gloss=.7)
    items = [(-.285, .118, .42, .055, 1.0, 'e8559a', lambda P, N, c: mixc(mixc(c, hx('fff6ea'), 1. * (np.abs(P[:, 1] + .20) < .012) + 1. * (np.abs(P[:, 1] + .235) < .005)), hx('fff6ea'), star2(P[:, 0], P[:, 1] + .30, .045))),
             (-.095, .108, .47, .060, 1.05, '3a3142', lambda P, N, c: mixc(c, hx('c8404a'), .9 * (np.abs(np.mod(P[:, 1], .085) - .042) < .013))),
             (.095, .118, .40, .060, 1.0, '6f8f4a', lambda P, N, c: mixc(mixc(c, hx('fff6ea'), dot(np.hypot(P[:, 0], P[:, 1] + .20), .048)), hx('f0793a'), paw2(P[:, 0], P[:, 1] + .205, .030))),
             (.285, .100, .50, .030, 1.45, 'c9b2ee', lambda P, N, c: mixc(mixc(c, hx('fff6ea'), 1. * (P[:, 1] < -.465 - .010 * np.cos(P[:, 0] * 130))), hx('f58fb2'), np.max([heart2(np.mod(P[:, 0] + .03, .06) - .03, np.mod(P[:, 1], .07) - .035, .013)], 0)))]
    for i, (x, W, H, sl, fl, c, f) in enumerate(items):
        R = ry(.42); g = lambda P, N, q, W=W, f=f: mixc(f(P, N, q), hx('2c2833'), .85 * ss(1.06, .96, np.hypot(P[:, 0] / (W * .36), (P[:, 1] - .002) / .036)))
        O = even(np.array([(-W * .40, 0), (-W * .93, -.030), (-W * .90, -.15), (-W * fl, -H), (W * fl, -H), (W * .90, -.15), (W * .93, -.030), (W * .40, 0)]), 90)
        for k in (1, -1):
            c0 = np.array([k * (W * .93 + sl * .30), -.030 - sl * .95, 0]); s.loft(rrect(.036, sl * .85 + .022, .010, 2), bev(.015, .010), c, tuple(np.array([x, 1.125, -.05]) + R @ c0), R @ rz(k * .62), 'sleeve%d%d' % (i, k), fn=(lambda P, N, q: mixc(q, hx('c8404a'), .9 * (np.abs(np.mod(P[:, 1], .05) - .025) < .009))) if i == 1 else (lambda P, N, q, sl=sl: mixc(q, hx('fff6ea'), 1. * (np.abs(P[:, 1] + sl * .85 + .004) < .005))))
        s.loft(O, bev(.019, .012), c, (x, 1.125, -.05), R, 'cloth%d' % i, fn=g, ink=1); s.sheet(tube(curve([(x, 1.110, -.05), (x, 1.170, -.05), (x + .016, 1.205, -.05), (x, 1.226, -.05), (x - .016, 1.208, -.05)], 14), .0055, 6), .002, '4a4652', 'hook%d' % i, wrap=True, gloss=.6)
    return s
@prop
def snowcat():
    s = Prop('snowcat', .026, 1024, .9, .045); sn = 'f4f6fb'
    s.part('body', lambda p: smin(ellipsoid(p, (0, .20, 0), (.255, .215, .245)), ellipsoid(p, (0, .43, 0), (.165, .13, .155)), .035), sn, hard=False, fn=lambda P, N, c: mixc(c, hx('b9c6ea'), .5 * ss(.10, .0, P[:, 1])))
    def head(p):
        q = p * v(1, 1, 1); d = ellipsoid(p, (0, .660, .01), (.205, .160, .170))
        for x in (1, -1): d = smin(d, capsule(p, (x * .125, .770, 0), (x * .160, .878, 0), .055, .010), .025)
        return d
    s.part('head', head, sn, hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('f7b6c6'), 1. * (np.abs(np.abs(P[:, 0]) - .148) < .026 * np.clip((.872 - P[:, 1]) / .07, 0, 1)) * (P[:, 1] > .800) * (N[:, 2] > .25)), hx('f7a8ba'), .8 * (P[:, 2] > 0) * dot(np.hypot((np.abs(P[:, 0]) - .125) / 1.3, P[:, 1] - .610), .020)))
    for x in (1, -1):
        s.part('eye%d' % x, lambda p, x=x: ellipsoid(p, (x * .075, .675, .168), (.021, .026, .016)), '2c2833', gloss=.9, fine=.009, hard=False)
        for j, y in enumerate((.628, .602)): rod(s, (x * .125, y, .125), (x * .275, y + (.030 if j == 0 else -.018), .120), .0055, .004, '6b4a33', 'wh%d%d' % (x, j), 6)
        rod(s, (x * .15, .44, .03), (x * .33, .56, .06), .012, .008, '6b4a33', 'arm%d' % x, 8, fn=lambda P, N, c, st: wood(0)(P, N, c))
    s.part('nose', lambda p: ellipsoid(p, (0, .632, .182), (.020, .014, .014)), 'f0793a', fine=.009, hard=False)
    s.pen([(-.036, .605, .176), (-.018, .594, .178), (0, .612, .180), (.018, .594, .178), (.036, .605, .176)], .006)
    s.part('scarf', lambda p: tor(p, (0, .530, 0), .140, .036), 'd9484a', fine=.014, hard=False, flow=RF, fn=lambda P, N, c: mixc(c, hx('fff6ea'), 1. * (np.mod(np.arctan2(P[:, 0], P[:, 2]) * 3.2 + .3, 1) < .30))); s.part('tail', lambda p: box((p - v(.085, .435, .165)) @ rz(.18).astype(F), (0, 0, 0), (.034, .090, .013), .010), 'd9484a', fine=.014, hard=False, fn=lambda P, N, c: mixc(c, hx('fff6ea'), 1. * (np.mod(P[:, 1] / .055, 1) < .34)))
    for j, y in enumerate((.36, .26)): s.part('btn%d' % j, lambda p, y=y: ellipsoid(p, (0, y, (.188, .238)[j == 1] if False else (.190 if y > .3 else .238)), (.020, .020, .014)), '2c2833', gloss=.7, fine=.009, hard=False)
    return s
