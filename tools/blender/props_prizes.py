"""Packs, minis, cups, medals and the capsule machine. Read together with props_cars.py, which registers them.
Each is sculpted about 1 unit tall and saved small (see Mini)."""
from props_cars import *
from PIL import Image, ImageDraw, ImageFont
P_ = {}
def prop(f): P_[f.__name__] = f; return f
GOLD, GOLD_L, GOLD_D = 'e0a432', 'fbe39a', '9a5a22'
def ang(P): return np.arctan2(P[:, 0], P[:, 2])
def ring_flow(P, N): return np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1)
def turned(s, name, pts, col, fn=None, gloss=.5, c=(0, 0, 0), glow=0, n=40, ink=1, R=None):
    """Exact pottery: a (radius, height) outline from the foot, up the outside, over the rim and in."""
    q = [np.array(a, float) for a in pts if a[0] > 0]; L = []
    for a, b in zip(q[:-1], q[1:]): k = max(1, int(np.ceil(np.linalg.norm(b - a) / .05))); L += [a + (b - a) * j / k for j in range(k)]
    M = np.array(L + [q[-1]])
    for _ in range(2): M[1:-1] = .5 * M[1:-1] + .25 * (M[:-2] + M[2:])
    g = (lambda P, N, c_: fn(np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1), np.stack([N[:, 0], N[:, 2], -N[:, 1]], 1), c_)) if fn else None
    s.loft(circ(1, n), [(r - 1, h) for r, h in M], col, c, FLAT if R is None else R @ FLAT, name, g, gloss, glow, flow=ring_flow, ink=ink)
def ball(s, name, c, r, col, fn=None, gloss=.6, n=9, m=16, ink=1, glow=0):
    r = np.broadcast_to(np.array(r, float), (3,)); t = np.linspace(.12, math.pi - .12, n); a = np.arange(m) * 2 * math.pi / m; G = np.array([[(c[0] + r[0] * math.sin(q) * math.sin(b), c[1] - r[1] * math.cos(q), c[2] + r[2] * math.sin(q) * math.cos(b)) for b in a] for q in t]); skin(s, G, col, name, fn, gloss, ink, glow)
def metal(col=GOLD, hi=GOLD_L, lo=GOLD_D):
    """Comic gold: a bright band, a deep band, a thin bright line."""
    def g(P, N, c):
        t = N[:, 1] * .8 + N[:, 0] * -.45 + N[:, 2] * .25; c = mixc(np.tile(hx(col), (len(P), 1)), hx(lo), .85 * ss(-.12, -.18, t)); c = mixc(c, hx(hi), .95 * ss(.52, .56, t) * ss(.80, .76, t)); return mixc(c, hx('fff6d6'), .9 * ss(.90, .93, t))
    return g
def gold_part(s, name, f, **k): s.part(name, f, GOLD, fn=k.pop('fn', metal()), gloss=.8, hard=False, **k)
def pawd(x, y, r):
    """Distance to a paw print about r wide."""
    d = np.hypot(x / 1.15, y + r * .28) - r * .52
    for px, py, q in ((-.78, .22, .22), (-.30, .66, .25), (.30, .66, .25), (.78, .22, .22)): d = np.minimum(d, np.hypot(x - px * r, (y - py * r) * .82) - q * r)
    return d
def font(z): return ImageFont.truetype('assets/fonts/LilitaOne-Regular.ttf', z)
def words(c, u, w, t, h, col, on=1., W=None):
    """Letters h tall, centred on u = w = 0."""
    f = font(160); b = f.getbbox(t); im = Image.new('L', (b[2] - b[0] + 24, b[3] - b[1] + 24)); ImageDraw.Draw(im).text((12 - b[0], 12 - b[1]), t, 255, f); A = np.asarray(im, float) / 255; k = (A.shape[0] - 24) / h; x, y = u * k + A.shape[1] / 2, A.shape[0] / 2 - w * k; m = map_coordinates(A, [y, x], order=1, cval=0); return mixc(c, hx(col), ss(.35, .65, m) * on)
# ------------------------------------------------------------------ packs: the car itself and the clear bubble are added live (src/live.gd)
CARD = (.125, .180)                                                   # half width, half height
def pack(id, car, col):
    def f():
        s = Prop(id, .02, 1024, .8, .0); s.look = {'ink': .0015}; A = np.asarray(Image.open(f'tools/art_src/card_{car}.png').convert('RGB'), float) / 255; H, W = A.shape[:2]; w, h = CARD
        def art(P, N, c):
            x, y = (P[:, 0] / w * .5 + .5) * W - .5, (.5 - P[:, 1] / h * .5) * H - .5; q = np.stack([map_coordinates(A[..., i], [y, x], order=1, mode='nearest') for i in range(3)], 1); b = mixc(np.tile(hx('efe3cd'), (len(P), 1)), hx(col), .35 * ss(.001, -.001, pawd(np.mod(P[:, 0] + .03 * (np.floor(P[:, 1] / .06) % 2), .06) - .03, np.mod(P[:, 1], .06) - .03, .013))); b = mixc(b, hx('fffaf0'), 1. * (np.maximum(np.abs(P[:, 0]) - .085, np.abs(P[:, 1] + .02) - .055) < 0)); b = mixc(b, INK, 1. * (np.abs(P[:, 0] - .04) < .03) * (np.abs(P[:, 1] + .045) < .012) * (np.sin(P[:, 0] * 2600) + np.sin(P[:, 0] * 1570) > .1)); return np.where((N[:, 2] > .5)[:, None], q, np.where((N[:, 2] < -.5)[:, None], words(b, -P[:, 0], P[:, 1] - .005, 'HOT PAWS', .022, col), hx('f6ecd8')))
        s.loft(rrect(w, h, .010, 5), bev(.0022, .0010), 'f6ecd8', (0, h, .0022), None, 'card', art, .35)
        s.loft(rrect(.098, .0045, .002, 2), bev(.044, .002), '2a2334', (0, .0530, .048), None, 'tray', lambda P, N, c: mixc(c, hx('5b5470'), .8 * (np.abs(np.abs(P[:, 0]) - .080) < .0035) * (N[:, 1] > .5)), .4); return s
    f.__name__ = id; P_[id] = f
for _c, _k in (('rx7', 'e2742c'), ('r34', '3d63c0'), ('miata', '2f8a68'), ('f40', 'c8352f'), ('959', '7a5aa0')): pack('card_' + _c, _c, _k)
# ------------------------------------------------------------------ tiny cats on tiny stands
def eyes(c, x, y, dx, r, iris, on, shut=False, py=1.18):
    q = r / .078; r = .078
    for sg in (1, -1):
        u, w = (x - sg * dx) / q, y / q
        if shut: c = mixc(c, INK, on * ss(.016, .008, np.abs(np.hypot(u, w - r * .4) - r)) * (w < r * .1)); continue
        d = np.hypot(u, w / py) - r; c = mixc(c, INK, on * ss(.016, .008, d)); c = mixc(c, hx(iris), on * ss(-.010, -.018, d)); c = mixc(c, c * .55, on * ss(-.010, -.018, d) * ss(.02, .05, w)); c = mixc(c, INK, on * ss(.004, -.004, np.hypot(u / .75, w / py) - r * .56)); c = mixc(c, hx('ffffff'), on * ss(.004, -.004, np.hypot(u + r * .34, w - r * .42) - r * .30)); c = mixc(c, hx('ffffff'), on * ss(.004, -.004, np.hypot(u - r * .36, w + r * .45) - r * .14))
    return c
def smile(c, x, y, on, k=1., nose='e0707a'):
    c = mixc(c, hx(nose), on * ss(.004, -.004, np.maximum(np.abs(x) - (y + .018 * k) * .95, y - .014 * k))); return mixc(c, INK, on * ss(.009 * k, .004 * k, np.abs(np.hypot(np.abs(x) - .030 * k, y + .022 * k) - .030 * k)) * (y < -.018 * k))
def coat_of(kind):
    """The same coats as the big cats, simplified: (fur, inner ear, iris, stand, pattern)."""
    st = lambda f, a=.5, w=.012: lambda P: ss(w, -w * .3, np.abs(np.mod(f(P) + .5 * a, a) - .5 * a) - a * .16)
    def tabby(P, N, c, hd): c = mixc(c, hx('c4561c'), .85 * np.where(hd, st(lambda q: q[:, 0] + .02 * np.sin(q[:, 1] * 30), .13)(P) * (P[:, 1] > .80) * (np.abs(P[:, 0]) < .20) * (P[:, 2] > -.1), st(lambda q: q[:, 1] + .02 * np.sin(ang(q) * 3), .13)(P) * (np.abs(ang(P)) > .7))); return mixc(c, hx('fff0d6'), np.where(hd, ss(1.1, .95, np.hypot(P[:, 0] / .16, (P[:, 1] - .53) / .085)) * (P[:, 2] > 0), ss(1.1, .95, np.hypot(P[:, 0] / .13, (P[:, 1] - .32) / .17)) * (P[:, 2] > 0)))
    def tux(P, N, c, hd): return mixc(c, hx('fbf3e6'), np.where(hd, np.maximum(ss(1.05, .95, np.hypot(P[:, 0] / .19, (P[:, 1] - .50) / .11)), ss(.03, .02, np.abs(P[:, 0]) - .02 - (.80 - P[:, 1]) * .10) * (P[:, 1] < .92)) * (P[:, 2] > 0), np.maximum(ss(1.05, .95, np.hypot(P[:, 0] / .14, (P[:, 1] - .30) / .20)) * (P[:, 2] > 0), 1. * (P[:, 1] < .115))))
    def cali(P, N, c, hd): c = mixc(c, hx('ee8c32'), np.where(hd, ss(-.01, .01, P[:, 0] - .035 + .02 * np.sin(P[:, 1] * 20)) * ss(.60, .62, P[:, 1]), ss(1.05, .95, np.hypot((P[:, 0] - .16) / .16, (P[:, 1] - .32) / .12)))); return mixc(c, hx('4a3f46'), np.where(hd, ss(.01, -.01, P[:, 0] + .10 + .02 * np.sin(P[:, 1] * 22)) * ss(.64, .66, P[:, 1]), ss(1.05, .95, np.hypot((P[:, 0] + .15) / .14, (P[:, 1] - .24) / .12))))
    def siam(P, N, c, hd): return mixc(c, hx('b98a62'), np.where(hd, ss(.94, 1.0, P[:, 1]), 1. * (P[:, 1] < .10) * .7))
    def moon(P, N, c, hd): x, y = P[:, 0], P[:, 1] - .82; return mixc(mixc(c, hx('b8e4f0'), .8 * np.where(hd, ss(.92, 1.0, P[:, 1]), ss(.20, .08, P[:, 1]))), hx('ffe38a'), hd * (P[:, 2] > 0) * ss(.004, -.004, np.maximum(np.hypot(x, y) - .055, .048 - np.hypot(x - .030, y - .012))))
    def stars(P, N, c, hd): r = np.random.default_rng(5); q = P[r.integers(0, len(P), 34)]; d, i = cKDTree(q).query(P); return mixc(mixc(c, hx('6a86c0'), .55 * ss(.35, .1, P[:, 1])), hx('ffe9a8'), ss(.013 + .009 * (i % 4 == 0), .007 + .009 * (i % 4 == 0), d))
    def flame(P, N, c, hd): w = .03 * np.sin(ang(P) * 7) + .02 * np.sin(ang(P) * 13); c = mixc(c, hx('f9a03c'), .95 * np.where(hd, ss(.86, .94, P[:, 1] + w) * .9, ss(.20, .12, P[:, 1] + w))); return mixc(c, hx('6a3a72'), .8 * np.where(hd, ss(1.0, 1.06, P[:, 1]), ss(.40, .46, P[:, 1] + w)))
    plain = lambda P, N, c, hd: mixc(c, hx('5a5064'), .7 * st(lambda q: q[:, 1] + .03 * np.sin(ang(q) * 4), .16)(P) * ~hd)
    return {'mindi': ('ee9138', 'f0a090', '6fbf4a', '3f8f8a', tabby), 'mochi': ('f3e2c2', 'f0b0a0', '58aee6', 'e58a96', siam), 'otto': ('3d3640', 'e88f96', 'f2a62e', 'e2a63c', tux), 'patches': ('fbf1e0', 'f0a9a0', '6fbf4a', '6f9f58', cali), 'spooks': ('3a3444', '9a6f98', 'c4e24e', '7a58b0', plain), 'luna': ('d6c6ee', 'f0a9c0', '9a70e0', '4a4a90', moon), 'cosmo': ('35487e', '8a78c0', 'f6b23c', '2a2350', stars), 'commet': ('e4562a', '8a4c84', 'f9b83c', '3a2a5a', flame)}[kind]
def sx(p): return np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
def tiny(kind, pose):
    s = Mini('mini_' + kind, .105, res=.026, size=512, step=.05, line=1.5, ink=1); s.look = {'ink': .0015}; fur, ear, iris, stand, pat = coat_of(kind); fl = kind == 'spooks'; low = {'loaf': .10}.get(pose, 0); H = np.array([0, .72 - low, .05], F)
    turned(s, 'stand', [(0, 0), (.33, 0), (.345, .02), (.345, .05), (.32, .07), (0, .07)], stand, lambda P, N, c: mixc(mixc(c, c * .5 + .5, .7 * (N[:, 1] > .8) * (np.hypot(P[:, 0], P[:, 2]) > .27) * (np.hypot(P[:, 0], P[:, 2]) < .295)), hx('fff3d8'), 1. * (np.abs(P[:, 1] - .035) < .006)), .5)
    def head(p):
        q = sx(p); d = ellipsoid(q, H, (.305, .262, .255)); d = smin(d, ellipsoid(q, H + v(.15, -.09, .05), (.165, .145, .16)), .06); d = smin(d, ellipsoid(q, H + v(0, -.10, .21), (.10, .055, .055)), .04)
        a, b = H + v(.175, .16, -.01), H + v(.255, .40, -.03); e = capsule(q * v(1, 1, 1), a, b, .105, .014); e = smax(e, np.abs((q[..., 2] - H[2] + .015)) - .050, .03); e = smax(e, -(ellipsoid(q, (a + b) / 2 + v(-.004, -.01, .060), (.050, .115, .040))), .012); d = smin(d, e, .025)
        if fl: d = smin(d, chain(q, [H + v(.22, -.10, 0), H + v(.36, -.19, -.02)], [.10, .02], .02), .05)
        return d
    def bod(p):
        q = sx(p); z = p
        if pose == 'loaf': d = ellipsoid(p, (0, .235, -.06), (.245, .185, .27)); d = smin(d, ellipsoid(q, (.09, .115, .19), (.075, .052, .07)), .03)
        else:
            d = smin(ellipsoid(p, (0, .235, -.03), (.215, .185, .205)), ellipsoid(p, (0, .40, .0), (.150, .19, .140)), .10); d = smin(d, ellipsoid(q, (.155, .14, .09), (.085, .085, .15)), .04)
            if pose == 'wave': d = smin(d, capsule(p, (-.075, .36, .10), (-.075, .105, .175), .056, .058), .025); d = smin(d, chain(p, [(.10, .38, .08), (.30, .40, .14), (.385, .60, .16)], [.055, .052, .064], .02), .025)
            else: d = smin(d, capsule(q, (.068, .36, .10), (.072, .105, .175), .056, .060), .022)
        if fl: d = smin(d, ellipsoid(p, (0, .44, .08), (.17, .12, .11)), .06)
        return d
    tR = [.062, .066, .064, .050] if not fl and kind != 'commet' else [.07, .10, .125, .06]; T = [(.12, .14, -.20), (.30, .13, -.10), (.36, .16, .08), (.27, .13, .24)] if pose != 'wave' else [(-.08, .14, -.20), (-.28, .16, -.20), (-.37, .32, -.16), (-.33, .47, -.12)]
    def paint_(hd):
        def g(P, N, c):
            c = pat(P + V3(0, low, 0) * hd, N, c, np.full(len(P), hd)); x, y = P[:, 0], P[:, 1] - H[1]; on = 1. * (P[:, 2] > .10)
            if not hd: k = 1. * (P[:, 1] < .15) * (P[:, 2] > .16) if pose != 'loaf' else 0 * x; return mixc(c, INK, .85 * k * (np.abs(np.abs(np.abs(x) - .072) - .018) < .005) * (P[:, 1] < .135))
            e = ss(.004, -.004, np.hypot((np.abs(x) - .215) / .050, (y - .27) / .105) - 1) * (P[:, 2] > .02) * (N[:, 2] > .2); c = mixc(c, hx(ear), e); c = eyes(c, x, y - .01, .132, .078, iris, on, kind == 'mochi' and pose == 'loaf'); c = smile(c, x, y + .092, on, 1., 'e0707a'); c = mixc(c, hx('f08a90'), on * .55 * ss(1.1, .8, np.hypot((np.abs(x) - .225) / .040, (y + .085) / .024)))
            for k in (0, 1): c = mixc(c, INK, on * .8 * ss(.006, .003, np.abs(y + .070 + .035 * k - (np.abs(x) - .2) * (.10 - .25 * k))) * (np.abs(x) > .262) * (np.abs(x) < .32))
            return c
        return g
    s.part('head', head, fur, fn=paint_(True), k=.02, hard=False, gloss=.25); s.part('body', bod, fur, fn=paint_(False), k=.02, hard=False, gloss=.25); s.part('tail', lambda p: chain(p, T, tR, .03), fur, fn=lambda P, N, c: mixc(pat(P, N, c, np.zeros(len(P), bool)), hx({'mindi': 'fff0d6', 'otto': 'fbf3e6', 'mochi': 'b98a62', 'commet': 'f9d060'}.get(kind, fur)), 1. * (np.linalg.norm(P - np.array(T[-1]), axis=1) < .085)), k=.014, hard=False, gloss=.25)
    return s
for _k, _p in (('mindi', 'sit'), ('mochi', 'loaf'), ('otto', 'wave'), ('patches', 'sit'), ('spooks', 'sit'), ('luna', 'loaf'), ('cosmo', 'wave'), ('commet', 'sit')): P_['mini_' + _k] = (lambda k=_k, p=_p: tiny(k, p))
def mini(id, k=.105, **q): s = Mini(id, k, res=q.pop('res', .024), size=512, step=.05, line=1.5, **q); s.look = {'ink': .0015}; return s
@prop
def mini_ramen():
    s = mini('mini_ramen'); y0 = .06
    def bowl(P, N, c): a = ang(P); q = P[:, 1]; out = np.hypot(P[:, 0], P[:, 2]) > .30 + (q - .12) * .4; c = mixc(c, hx('fff3dc'), 1. * (np.abs(q - .47) < .030)); u = np.mod(a * 9 / math.pi, 1) - .5; r = np.maximum(np.abs(u), np.abs((q - .47) / .06)); return mixc(c, hx('2c2440'), 1. * (np.abs(q - .47) < .030) * (np.abs(r - .30) < .09))
    turned(s, 'bowl', [(0, 0), (.20, 0), (.20, .07), (.36, .20), (.47, .40), (.50, .54), (.465, .545), (.44, .47), (0, .47)], 'cf3f36', bowl, .6)
    def soup(P, N, c): r = np.hypot(P[:, 0], P[:, 2]); a = np.arctan2(P[:, 0] - .05, P[:, 2] - .03); q = np.hypot(P[:, 0] - .05, P[:, 2] - .03); c = mixc(c, hx('f9dc8a'), 1. * (np.sin(q * 85 + 1.2 * np.sin(a * 3)) > -.35) * (r < .37)); return mixc(c, INK, .75 * (np.abs(np.sin(q * 85 + 1.2 * np.sin(a * 3)) + .35) < .16) * (r < .37))
    turned(s, 'soup', [(0, .44), (.44, .44), (.44, .505), (.36, .530), (0, .545)], 'e0913c', soup, .7)
    for x, z, r in ((-.19, .13, .3), (-.02, .24, -.3)): s.loft(outline([(.135, 0), (.07, .095), (-.07, .095), (-.135, 0), (-.07, -.095), (.07, -.095)]), bev(.035, .02), 'fffaf0', (x, .575, z), rx(-1.15) @ rz(r), 'egg', lambda P, N, c: mixc(mixc(c, hx('f29a2e'), 1. * (np.hypot(P[:, 0], P[:, 1]) < .062) * (N[:, 2] > .3)), hx('ffd37a'), 1. * (np.hypot(P[:, 0] + .02, P[:, 1] - .02) < .020) * (N[:, 2] > .3)), .5)
    a = np.linspace(0, 2 * math.pi, 40, endpoint=False); s.loft(np.stack([(.115 + .014 * np.cos(a * 9)) * np.cos(a), (.115 + .014 * np.cos(a * 9)) * np.sin(a)], 1), bev(.022, .008), 'fff6f0', (.20, .60, .14), rx(-1.0), 'naruto', lambda P, N, c: mixc(c, hx('f06a92'), 1. * (np.abs(np.mod(np.hypot(P[:, 0], P[:, 1]) - np.arctan2(P[:, 1], P[:, 0]) * .0080, .050) - .025) < .010) * (np.hypot(P[:, 0], P[:, 1]) < .085)), .3)
    s.loft(rrect(.115, .15, .012, 2), bev(.010, .005), '2f4a3a', (-.10, .67, -.23), rx(-.30) @ rz(.10), 'nori'); s.loft(rrect(.115, .15, .012, 2), bev(.010, .005), '3a5a46', (.06, .65, -.27), rx(-.25) @ rz(-.15), 'nori2')
    for i in range(7): q = i * 2.4; ball(s, 'on', (.12 + .07 * math.cos(q), .56, -.06 + .06 * math.sin(q)), (.028, .018, .028), ['7cbf5a', 'a6d86a'][i % 2], None, .2, 6, 8, .6)
    for d in (0, .075): X = np.array([(.10 + d, .60, -.10), (.36 + d, .72, -.02), (.62 + d, .84, .06)]); skin(s, np.swapaxes(tube(X, [.012, .016, .020], 8), 0, 1), 'a8432e', 'chop', lambda P, N, c: mixc(c, hx('f2c14e'), 1. * (np.abs(P[:, 0] - .56 - .0) < .025)), .5, .8)
    return s
@prop
def mini_ufo():
    s = mini('mini_ufo'); turned(s, 'stand', [(0, 0), (.30, 0), (.31, .03), (.29, .055), (0, .055)], '4a3f78', lambda P, N, c: mixc(c, hx('8ff0d8'), 1. * (np.abs(np.hypot(P[:, 0], P[:, 2]) - .22) < .02)))
    turned(s, 'beam', [(0, .05), (.20, .05), (.09, .46), (0, .46)], 'a8f5dc', lambda P, N, c: mixc(c, hx('ecfff4'), 1. * (np.mod(P[:, 1] + .02 * ang(P), .11) < .035)), 0, glow=1, ink=.6)
    def hull(P, N, c): c = metal('b9c0d8', 'f4f7ff', '6f6c9a')(P, N, c); a = np.mod(ang(P) * 5 / math.pi, 1) - .5; d = np.hypot(a * .27, P[:, 1] - .612) - .030; c = mixc(c, INK, ss(.016, .008, d)); k = np.floor(ang(P) * 5 / math.pi) % 2; return mixc(c, np.where(k[:, None] > 0, hx('ffd15c'), hx('ff7ab8')), ss(.004, -.004, d))
    turned(s, 'hull', [(0, .42), (.16, .42), (.30, .48), (.47, .56), (.475, .585), (.30, .655), (.225, .69), (0, .69)], 'b9c0d8', hull, .8)
    def glass(P, N, c):
        x, y = P[:, 0], P[:, 1] - .80; on = 1. * (P[:, 2] > .05); d = np.maximum(np.hypot(x / .150, y / .125) - 1, -9) * .13
        for sg in (1, -1): d = np.minimum(d, np.maximum(np.abs(x - sg * .10 - .1 * sg * (y - .10)) - (.175 - y) * .55, -(y - .04)) * .8)
        c = mixc(c, INK, on * ss(.018, .010, d)); c = mixc(c, hx('8fdc7a'), on * ss(.004, -.004, d)); c = eyes(c, x, y - .002, .062, .040, 'f6e27a', on); c = smile(c, x, y + .048, on, .6); return mixc(c, hx('ffffff'), .95 * ss(.012, .006, np.abs(np.hypot(x + .03, y + .04) - .175)) * (x < -.08) * (P[:, 2] > 0))
    turned(s, 'dome', [(0, .68), (.225, .68), (.215, .78), (.165, .875), (.08, .925), (.012, .935)], 'b4e6f2', glass, .9); s.part('ant', lambda p: smin(capsule(p, (0, .92, 0), (0, 1.0, 0), .012), ellipsoid(p, (0, 1.015, 0), (.034, .034, .034)), .01), 'ff7ab8', fine=.012, hard=False, gloss=.5); return s
@prop
def mini_frog():
    """A frog under a leaf."""
    s = mini('mini_frog'); turned(s, 'stand', [(0, 0), (.35, 0), (.365, .02), (.35, .055), (0, .06)], '7ec8d8', lambda P, N, c: mixc(c, hx('e8fbff'), 1. * (np.abs(np.mod(np.hypot(P[:, 0], P[:, 2]), .11) - .055) < .010) * (N[:, 1] > .7)))
    def body(p):
        q = sx(p); d = smin(ellipsoid(p, (0, .22, -.03), (.20, .175, .185)), ellipsoid(p, (0, .41, .02), (.235, .165, .19)), .07); d = smin(d, ellipsoid(q, (.125, .555, .05), (.082, .082, .080)), .04); d = smin(d, ellipsoid(q, (.19, .13, .05), (.085, .075, .14)), .035); return smin(d, ellipsoid(q, (.21, .085, .17), (.075, .028, .065)), .02)
    def fn(P, N, c):
        x, y = P[:, 0], P[:, 1]; on = 1. * (P[:, 2] > .05); c = mixc(c, hx('f4f2c0'), on * ss(1.05, .95, np.hypot(x / .17, (y - .27) / .17)) * ss(.42, .38, y)); c = mixc(c, hx('fffaf0'), on * ss(.004, -.004, np.hypot(np.abs(x) - .130, y - .565) - .056)); c = mixc(c, INK, on * ss(.010, .005, np.abs(np.hypot(np.abs(x) - .130, y - .565) - .058))); c = mixc(c, INK, on * ss(.004, -.004, np.hypot(np.abs(x) - .125, y - .562) - .036)); c = mixc(c, hx('ffffff'), on * ss(.004, -.004, np.hypot(x + .012 - np.sign(x) * .125, y - .578) - .013))
        c = mixc(c, INK, on * ss(.010, .005, np.abs(y - .385 - .55 * x * x)) * (np.abs(x) < .155)); return mixc(c, hx('f59aa0'), on * .8 * ss(1.1, .85, np.hypot((np.abs(x) - .185) / .035, (y - .43) / .022)))
    s.part('frog', body, '78b94a', fn=fn, hard=False, gloss=.5); s.part('arm', lambda p: chain(p, [(.16, .30, .08), (.29, .30, .17), (.30, .41, .17)], [.045, .036, .042], .02), '78b94a', k=.02, hard=False, gloss=.5)
    s.part('stem', lambda p: chain(p, [(.30, .22, .17), (.31, .70, .15), (.20, .99, .04), (.10, 1.04, 0)], [.018] * 4, .01), '3f7a4a', fine=.016, hard=False); A = np.linspace(0, 2 * math.pi, 33)[:-1]; G = np.zeros((32, 8, 3))
    for i, a in enumerate(A):
        for j in range(8): t = .02 + j / 7 * .98; r = t * (.47 + .03 * math.cos(a * 7)) * (1 - .75 * math.exp(-((a - math.pi * .5) / .16) ** 2) * t ** 2); G[i, j] = (.06 + r * math.sin(a), 1.065 - .18 * t * t + .012 * math.cos(a * 7) * t, r * math.cos(a) * .95)
    s.sheet(G, .024, '4f9a50', 'leaf', wrap=True, gloss=.4, fn=lambda P, N, c, st: mixc(mixc(c, hx('a9d86e'), .9 * (np.abs(np.mod(st[:, 0] * 7 + .5, 1) - .5) < .035 / np.maximum(st[:, 1], .15) * .5)), hx('3f8048'), .5 * (N[:, 1] < 0)))
    for x, y, z in ((-.25, 1.045, .20), (.27, 1.02, .22), (-.05, 1.095, .12)): ball(s, 'drop', (x, y - .03, z), (.032, .026, .032), 'c9f0fa', None, .9, 6, 10, .5)
    return s
@prop
def mini_radio():
    s = mini('mini_radio'); fr = lambda P, N, c: c
    def face(P, N, c):
        x, y = P[:, 0], P[:, 1] - .36; on = 1. * (N[:, 2] > .5); d = np.hypot(x + .20, y + .02) - .165; c = mixc(c, hx('fff0d0'), on * ss(.004, -.004, d - .03)); c = mixc(c, INK, on * ss(.010, .005, np.abs(d - .03))); c = mixc(c, hx('6a4a3a'), on * ss(.004, -.004, d)); g = np.hypot(np.mod(x + .20, .055) - .0275, np.mod(y, .055) - .0275) - .013; c = mixc(c, hx('f2c14e'), on * (d < -.015) * ss(.003, -.003, g))
        q = np.maximum(np.abs(x - .19) - .155, np.abs(y - .10) - .062); c = mixc(c, INK, on * ss(.014, .008, q)); c = mixc(c, hx('fbe6a8'), on * ss(.003, -.003, q)); c = mixc(c, INK, on * (q < -.012) * (np.mod(x, .038) < .008) * (y > .115)); c = mixc(c, hx('e2403a'), on * (q < 0) * (np.abs(x - .235) < .007)); return mixc(c, hx('fff3dc'), 1. * (np.abs(y + .20) < .012) * (np.abs(N[:, 1]) < .5))
    s.loft(rrect(.44, .265, .12, 6), bev(.14, .035), '3fa39a', (0, .36, 0), None, 'box', lambda P, N, c: face(P + V3(0, .36, 0), N, c), .55)
    for x in (.115, .265): s.loft(circ(.058, 20), bev(.030, .012), 'f0a24a', (x, .245, .155), None, 'knob', lambda P, N, c: mixc(c, INK, 1. * (np.abs(P[:, 0]) < .007) * (P[:, 1] > .012) * (N[:, 2] > .5)), .7)
    for x in (-.28, .28): ball(s, 'foot', (x, .065, 0), (.06, .065, .09), '6a4a3a', None, .2, 6, 10)
    X = spl([(-.33, .60, 0), (-.27, .73, 0), (0, .77, 0), (.27, .73, 0), (.33, .60, 0)], 17); skin(s, np.swapaxes(tube(X, .032, 8), 0, 1), '8a5236', 'handle', None, .4); s.part('aer', lambda p: smin(capsule(p, (.33, .60, -.09), (.52, .98, -.09), .012), ellipsoid(p, (.525, .99, -.09), (.026, .026, .026)), .008), 'd5d9e6', fine=.012, hard=False, gloss=.8); return s
@prop
def mini_planet():
    s = mini('mini_planet'); turned(s, 'stand', [(0, 0), (.24, 0), (.25, .03), (.10, .07), (.035, .12), (.035, .24), (0, .24)], '4a3f78', metal(), .8); R = rz(-.38) @ rx(.22); C = V3(0, .56, 0)
    def pl(P, N, c): q = (P - C) @ R; y = q[:, 1] + .015 * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 3); c = mixc(c, hx('f7c1a0'), 1. * (np.abs(y - .12) < .045)); c = mixc(c, hx('c85a78'), 1. * (np.abs(y + .06) < .04)); c = mixc(c, hx('ffe3b8'), 1. * (np.abs(y - .02) < .015)); c = mixc(c, hx('b04a72'), 1. * (y < -.19)); return mixc(c, hx('ffe3b8'), ss(1.05, .9, np.hypot((q[:, 0] + .10) / .06, (q[:, 1] + .13) / .03)) * (q[:, 2] > 0))
    ball(s, 'planet', C, .285, 'ee8a7a', pl, .7, 15, 28); O = circ(1, 56); r0, r1 = .36, .50
    G = np.array([[C + R @ V3(r * o[0], h, r * o[1]) for r, h in ((r0, 0), (r0 + .01, .012), (r1 - .01, .012), (r1, 0), (r1 - .01, -.012), (r0 + .01, -.012), (r0, 0))] for o in O]); st = lambda P: np.hypot(*(((P - C) @ R)[:, [0, 2]]).T)
    s.sheet(G, .002, 'f6d27a', 'ring', wrap=True, gloss=.6, fn=lambda P, N, c, t: mixc(mixc(c, hx('9a6ac0'), 1. * (np.abs(st(P) - .425) < .012)), hx('fff3cc'), 1. * (st(P) > .455) * (st(P) < .475)))
    ball(s, 'moon', (.40, .92, .05), .055, 'e9e4f4', None, .6, 8, 12); s.part('wire', lambda p: chain(p, [(.10, .80, 0), (.24, .93, .03), (.39, .92, .05)], [.009] * 3, .005), 'e0a432', fine=.012, hard=False, gloss=.7)
    return s
# ------------------------------------------------------------------ the capsule machine: feet on 0, hub of its crank at HUB
HUB = (0, .64, .475); CAPS = ['f0706a', 'f6c34a', '6cc4a4', '6aa8ea', 'b48ae6', 'f59ac0', 'f59a4a']
def capsule_fn(c0, col, R):
    def g(P, N, c): q = (P - c0) @ R; y = q[:, 1]; c = np.where(y[:, None] > 0, hx('fbf6ee'), hx(col)); c = mixc(c, hx(col), .18 * (y > 0)); return mixc(c, INK, ss(.011, .005, np.abs(y)))
    return g
def machine_body(s, small=False):
    red, cream = 'e4574f', 'fff0d6'
    def box_(P, N, c):
        x, y = P[:, 0], P[:, 1]; f = 1. * (N[:, 2] > .55); q = pd(rrect(.40, .36, .10), x, y - .60); c = mixc(c, INK, f * ss(.022, .014, q)); c = mixc(c, hx(cream), f * ss(.003, -.003, q)); sd = 1. * (np.abs(N[:, 0]) > .6); c = mixc(c, hx('f7b7a4'), sd * ss(.004, -.004, pawd(P[:, 2], y - .62, .17)))
        for sg in (1, -1): c = mixc(c, INK, f * ss(.013, .007, np.abs(np.hypot(x - sg * .235, y - .815) - .062)) * (y > .815)); c = mixc(c, hx('f59a98'), f * .9 * ss(1.1, .85, np.hypot((x - sg * .30) / .05, (y - .745) / .026)))
        for sg in (1, -1):
            for k in (0, 1): c = mixc(c, INK, f * ss(.009, .005, np.abs(y - .655 + .065 * k - (np.abs(x) - .27) * (.10 - .2 * k))) * (x * sg > .285) * (x * sg < .375))
        return mixc(c, hx('f6c34a'), 1. * (np.abs(y - 1.005) < .022) * (np.abs(N[:, 1]) < .6))
    s.loft(rrect(.50, .44, .13, 6), [(o, h_) for o, h_ in bev(.50, .05)], red, (0, .56, 0), FLAT, 'box', lambda P, N, c: box_(P @ FLAT.T + V3(0, .56, 0), N @ FLAT.T, c), .5); s.loft(rrect(.53, .47, .14, 6), bev(.055, .025), '5a3550', (0, .055, 0), FLAT, 'foot', None, .3)
    gm = metal(); s.loft(rrect(.485, .425, .20, 6), bev(.045, .03), GOLD, (0, 1.09, 0), FLAT, 'collar', lambda P, N, c: gm(P, N @ FLAT.T, c), .8)
    s.loft(rrect(.20, .125, .05, 5), bev(.045, .02), '5a3550', (0, .265, .435), None, 'chute', lambda P, N, c: mixc(c, hx('1b1624'), 1. * (pd(rrect(.155, .085, .035), P[:, 0], P[:, 1]) < 0) * (N[:, 2] > .5)), .4); s.loft(rrect(.150, .060, .03, 4), bev(.010, .006), 'f6c34a', (0, .290, .487), rx(-.12), 'flap', lambda P, N, c: mixc(c, hx('a5623a'), 1. * ss(.003, -.003, pawd(P[:, 0], P[:, 1], .045))), .6)
    s.loft(circ(.155, 32), bev(.035, .015), GOLD, (0, HUB[1], .445), None, 'plate', lambda P, N, c: mixc(gm(P, N, c), hx('9a5a22'), 1. * (np.abs(np.hypot(P[:, 0], P[:, 1]) - .125) < .008)), .8); s.loft(rrect(.055, .075, .018, 3), bev(.02, .01), GOLD, (.29, .455, .45), None, 'coin', lambda P, N, c: mixc(gm(P, N, c), INK, 1. * (np.abs(P[:, 0]) < .010) * (np.abs(P[:, 1]) < .045)), .8)
    turned(s, 'cap', [(0, 1.985), (.33, 1.985), (.37, 2.01), (.35, 2.06), (.22, 2.125), (.02, 2.145)], red, lambda P, N, c: mixc(c, hx(cream), 1. * (np.abs(P[:, 1] - 2.025) < .014)), .6)
    for sg in (1, -1): s.loft(outline([(-.115, -.06, 1), (.115, -.06, 1), (.045, .13), (0, .175, 1), (-.045, .13)]), bev(.05, .035), red, (sg * .20, 2.125, 0), rz(-sg * .42), 'ear', lambda P, N, c: mixc(c, hx('f9b3aa'), 1. * (np.maximum(np.abs(P[:, 0]) * 1.8 - (.105 - P[:, 1]), -.03 - P[:, 1]) < 0) * (N[:, 2] > .3)), .5)
    ball(s, 'knob', (0, 2.165, 0), .045, GOLD, metal(), .8, 7, 12)
def fill_caps(s, n=60, r=.115):
    """Drop capsules into the bowl one after another; keep the ones you can see."""
    g = np.random.default_rng(4); C = np.array([0, 1.57, 0]); Rb = np.array([.475, .475, .435]) - r; B = []
    for i in range(n):
        best = None
        for _ in range(140):
            a, q = g.uniform(0, 2 * math.pi), math.sqrt(g.uniform(0, 1)); x, z = q * Rb[0] * math.cos(a), q * Rb[2] * math.sin(a); k = 1 - (x / Rb[0]) ** 2 - (z / Rb[2]) ** 2; y = max(C[1] - Rb[1] * math.sqrt(max(k, 0)), 1.12 + r)
            for b in B:
                d = (x - b[0]) ** 2 + (z - b[2]) ** 2
                if d < 4 * r * r: y = max(y, b[1] + math.sqrt(4 * r * r - d))
            if y < 1.72 and (best is None or y < best[1]): best = (x, y, z)
        if best is None: break
        B.append(best)
    for i, b in enumerate(B):
        if b[2] > -.12 or b[1] > 1.45: a = g.uniform(-1, 1, 3); R = rz(a[0] * 1.4) @ rx(a[1]); ball(s, 'caps%d' % i, b, r, CAPS[i % 7], capsule_fn(np.array(b), CAPS[i % 7], R), .7, 7, 12, .55)
@prop
def gachapon():
    s = Prop('gachapon', .03, 1024, 1, .045); s.look = {'ink': .0024}; machine_body(s); fill_caps(s); turned(s, 'bed', [(0, 1.10), (.36, 1.10), (.36, 1.15), (0, 1.15)], '7a3a52', None, .2); return s
@prop
def gacha_crank():
    s = Prop('gacha_crank', .012, 256, 1, .03); m = metal(); s.look = {'ink': .0024}; s.loft(circ(.105, 28), bev(.022, .012), GOLD, (0, 0, .025), None, 'disc', m, .8); s.loft(rrect(.155, .034, .032, 5), bev(.034, .016), 'e4574f', (0, 0, .075), None, 'bar', lambda P, N, c: mixc(c, hx('fff0d6'), 1. * (np.hypot(P[:, 0], P[:, 1]) < .020) * (N[:, 2] > .5)), .6)
    for x in (.128, -.128): ball(s, 'grip', (x, 0, .105), (.040, .040, .046), GOLD, m, .8, 7, 12)
    return s
def shell(id, top):
    s = Prop(id, .02, 256, 1, .03); q = [(.0, -.5), (.20, -.458), (.36, -.347), (.46, -.196), (.5, 0), (.455, 0), (.415, -.17), (.32, -.31), (.17, -.42), (0, -.45)] if not top else [(.0, .5), (.20, .458), (.36, .347), (.46, .196), (.5, 0), (.455, 0), (.415, .17), (.32, .31), (.17, .42), (0, .45)]
    q = [(max(r, .004), y) for r, y in q]; fn = lambda P, N, c: mixc(c, hx('b9aec4'), .8 * (np.abs(np.abs(P[:, 1]) - .035) < .008) * (np.hypot(P[:, 0], P[:, 2]) > .47)); turned(s, 'half', q[::-1] if top else q, 'fbf6ee', fn, .8); s.look = {'ink': .0024}; return s
@prop
def capsule_top(): return shell('capsule_top', True)
@prop
def capsule_bottom(): return shell('capsule_bottom', False)
@prop
def mini_gachapon():
    s = Mini('mini_gachapon', .056, res=.03, size=512, step=.06, line=1.8); s.look = {'ink': .0015}; machine_body(s, True); C = np.array([0, 1.57, 0]); g = np.random.default_rng(2); D = g.normal(0, 1, (60, 3)); D /= np.linalg.norm(D, axis=1)[:, None]
    for _ in range(60): d = D[:, None] - D[None]; r = np.linalg.norm(d, axis=2) + np.eye(60); D += .03 * (d / r[..., None] ** 3).sum(1) / 60; D /= np.linalg.norm(D, axis=1)[:, None]
    def bowl(P, N, c):
        q = (P - C) / V3(.475, .475, .435); q /= np.linalg.norm(q, axis=1)[:, None]; d, i = cKDTree(D).query(q); on = q[:, 1] < .22; k = np.array([hx(a) for a in CAPS])[i % 7]; up = ((q - D[i]) @ V3(.5, .85, .1) > 0)[:, None]; k = np.where(up, hx('fbf6ee'), k); k = mixc(k, INK, ss(.215, .235, d) + ss(.018, .010, np.abs((q - D[i]) @ V3(.5, .85, .1)))); c = np.where((on & (d < .26))[:, None], k, np.where(on[:, None], hx('5a3550'), c)); return mixc(c, hx('ffffff'), .95 * ss(.05, .03, np.abs(np.hypot(q[:, 0] + .1, q[:, 1] - .05) - .72)) * (q[:, 0] < -.35) * (q[:, 1] > .05) * (q[:, 2] > 0))
    ball(s, 'bowl', C, (.475, .475, .435), 'c4e8f2', bowl, .9, 15, 30); m = metal(); s.loft(rrect(.155, .034, .032, 5), bev(.034, .016), '6aa8ea', (0, HUB[1], .53), rz(.5), 'bar', None, .6); return s
# ------------------------------------------------------------------ cups. about .22 tall
def plinth(s, col, txt, w=.30, wood_='6b3f2a'):
    s.loft(rrect(w, w * .80, .05, 4), bev(.075, .02), wood_, (0, .075, 0), FLAT, 'plinth', lambda P, N, c: wood(0, '43241c', 1.2)(P, N, c), .5); s.loft(rrect(w * .86, w * .68, .04, 4), bev(.028, .012), col, (0, .176, 0), FLAT, 'step', None, .6); m = metal()
    s.loft(rrect(w * .74, .042, .012, 3), bev(.012, .006), GOLD, (0, .080, w * .80 + .004), None, 'plate', lambda P, N, c: words(m(P, N, c), P[:, 0], P[:, 1], txt, .042, '4a2a1c', 1. * (N[:, 2] > .5)), .8)
def cup(id): s = Mini(id, .20, res=.022, size=512, step=.05, line=1.4); s.look = {'ink': .0015}; return s
@prop
def trophy_crashy():
    """A vase that has been broken once and mended with gold, a proud cat on the lid."""
    s = cup('trophy_crashy'); plinth(s, '2f7f8c', 'CRASHY CATS'); g = np.random.default_rng(11); q = np.stack([g.uniform(-math.pi, math.pi, 26), g.uniform(.2, .95, 26)], 1)
    def fn(P, N, c):
        a, y = ang(P), P[:, 1]; X = np.stack([a * .24, y], 1); T = cKDTree(np.concatenate([q * [.24, 1], (q + [2 * math.pi, 0]) * [.24, 1], (q - [2 * math.pi, 0]) * [.24, 1]])); d, _ = T.query(X, k=2); e = (d[:, 1] - d[:, 0]) + .008 * np.sin(y * 90); c = mixc(c, hx('fff0d6'), 1. * (np.abs(y - .56) < .125)); f = P[:, 2] > 0; z = pawd(P[:, 0], y - .56, .095); c = mixc(c, hx('e2574a'), f * ss(.004, -.004, z)); c = mixc(c, INK, .8 * (np.abs(np.abs(y - .56) - .125) < .007)); m = ss(.018, .012, e); k = ss(.030, .024, e); c = mixc(c, INK, k * .85); return mixc(c, hx('f6c34a'), m)
    turned(s, 'vase', [(0, .20), (.11, .20), (.12, .23), (.075, .28), (.14, .38), (.235, .52), (.245, .62), (.18, .76), (.115, .83), (.115, .88), (.175, .94), (.155, .94), (.10, .89), (0, .88)], '2f8f9c', fn, .7)
    for sg in (1, -1): X = spl([(sg * .15, .80, 0), (sg * .28, .87, 0), (sg * .37, .76, 0), (sg * .34, .60, 0), (sg * .225, .50, 0)], 21); skin(s, np.swapaxes(tube(X, .026, 8), 0, 1), GOLD, 'h', metal(), .8)
    topcat(s, (0, .90, 0), .40); return s
def topcat(s, c, k, col=GOLD, tag='cat', turn=0, fine=.018):
    """A little gold cat, sitting."""
    c = np.array(c, F); R = ry(turn).astype(F)
    def f(p):
        q = ((p - c) @ R) / k; a = sx(q); d = smin(ellipsoid(q, (0, .22, -.03), (.20, .20, .19)), ellipsoid(q, (0, .38, 0), (.14, .18, .13)), .08); d = smin(d, capsule(a, (.065, .34, .08), (.07, .05, .15), .055, .058), .02); d = smin(d, ellipsoid(q, (0, .64, .03), (.225, .19, .19)), .03); e = capsule(a, (.13, .75, .02), (.19, .93, 0), .075, .012); d = smin(d, smax(e, np.abs(a[..., 2] - .01) - .04, .02), .02); return smin(d, chain(q, [(.12, .06, -.17), (.30, .07, -.08), (.31, .08, .10)], [.05, .05, .04], .02), .02) * k
    m = metal(*(() if col == GOLD else (col,)))
    def fn(P, N, q): X = ((P - c) @ R) / k; q = m(P, N, q); on = 1. * (X[:, 2] > .08); q = mixc(q, INK, on * ss(.02, .008, np.abs(np.hypot(np.abs(X[:, 0]) - .095, X[:, 1] - .635) - .042)) * (X[:, 1] > .635)); return smile(q, X[:, 0], X[:, 1] - .575, on, 1.0, '7a3a22')
    s.part(tag, f, col, fn=fn, gloss=.8, hard=False, fine=fine)
@prop
def trophy_tower():
    """Steps of blue ice, snow on every ledge, a star on the top."""
    s = cup('trophy_tower'); plinth(s, '4a7fc0', 'ICY TOWER'); y = .20
    for i, (w, h) in enumerate(((.245, .085), (.205, .080), (.165, .075), (.125, .070), (.085, .065))):
        t = i * .42; O = [(w * math.cos(a + t) * (1 + .05 * math.sin(a * 5 + i)), w * math.sin(a + t) * (1 + .05 * math.cos(a * 3 + i))) for a in np.linspace(0, 2 * math.pi, 8)[:-1]]
        def ice(P, N, c, h=h): a = np.arctan2(N[:, 1], N[:, 0]); c = mixc(c, hx('eafaff'), .9 * (np.sin(a * 2.2 + 1) > .45) * (np.abs(N[:, 2]) < .6)); c = mixc(c, hx('4f8fd6'), .8 * (np.sin(a * 2.2 + 1) < -.55) * (np.abs(N[:, 2]) < .6)); return mixc(c, hx('ffffff'), .8 * (np.abs(np.mod(P[:, 0] + P[:, 2] * .8, .16) - .05) < .010) * (np.abs(N[:, 2]) < .6))
        s.loft(outline([p + (1,) for p in O]), bev(h, .012), '9fd8f4', (0, y + h, 0), FLAT, 'ice%d' % i, ice, .9); y += 2 * h; s.loft(outline([(x * 1.03, z * 1.03, 1) for x, z in O]), bev(.017, .015), 'ffffff', (0, y, 0), FLAT, 'snow%d' % i, None, .2, ink=.7)
        for j in range(5): a = t + 1.3 * j + .3; q = w * 1.03; skin(s, np.swapaxes(tube([(q * math.cos(a), y, q * math.sin(a)), (q * 1.02 * math.cos(a), y - .03, q * 1.02 * math.sin(a)), (q * math.cos(a), y - .055 - .02 * (j % 2), q * math.sin(a))], [.018, .012, .002], 6), 0, 1), 'f2fcff', 'icicle', None, .7, .5)
    m = metal(); S5 = np.array(star(5, .155, .088)); C = V3(0, y + .135, 0)
    def face(P, N, c): x, w = P[:, 0], P[:, 1] - C[1]; f = 1. * (N[:, 2] > .4); return smile(eyes(m(P, N, c), x, w - .015, .036, .019, '3a2a1c', f), x, w + .020, f, .5, '9a5a22')
    s.part('star', lambda p: prism((p[..., 0], p[..., 1] - F(C[1])), p[..., 2], S5, .050, .034), GOLD, fn=face, gloss=.8, hard=False, fine=.016); return s
@prop
def trophy_zoomies():
    """A gold cup too fast to stand still: wings, a bolt, streaming flames."""
    s = cup('trophy_zoomies'); plinth(s, 'e2683c', 'ZOOMIES'); m = metal(); B = np.array([(.03, .16), (-.09, -.02), (-.015, -.02), (-.045, -.17), (.095, .035), (.018, .035), (.075, .16)])
    def fn(P, N, c): c = m(P, N, c); d = pd(B * .86, P[:, 0], P[:, 1] - .63); f = 1. * (P[:, 2] > 0); r = np.hypot(P[:, 0], P[:, 1] - .63) - .165; c = mixc(c, hx('e2574a'), f * ss(.004, -.004, r)); c = mixc(c, INK, f * ss(.012, .006, np.abs(r))); c = mixc(c, INK, f * ss(.018, .011, d)); return mixc(c, hx('ffe27a'), f * ss(.003, -.003, d))
    turned(s, 'cup', [(0, .20), (.15, .20), (.155, .225), (.055, .27), (.045, .33), (.075, .37), (.17, .43), (.25, .56), (.275, .76), (.305, .81), (.28, .82), (.245, .76), (.21, .60), (0, .56)], GOLD, fn, .8)
    for sg in (1, -1):
        for i, (a, L) in enumerate(((.28, .44), (.62, .42), (.98, .36))): d = (sg * math.cos(a), math.sin(a), -.18); s.sheet(leaf((sg * .235, (.50 + .085 * i), -.02), d, (0, -math.sin(a) * .2, 1), L, .070, -.35, .25, 7, 10, .62), .026, ['fff3dc', 'f7d9a0', 'f2b84b'][i], 'wing', gloss=.4, fn=lambda P, N, c, st: mixc(c, hx('b5702c'), .8 * (np.abs(st[:, 0] - .5) < .035) * (st[:, 1] < .85)))
    bolt = np.array([(.10, .42), (-.13, .13), (-.005, .13), (-.075, -.10), (.15, .20), (.03, .20), (.17, .42)]); s.part('bolt', lambda p: prism((p[..., 0], p[..., 1] - F(.80)), p[..., 2], bolt, .048, .018), 'ffd23f', fn=lambda P, N, c: mixc(mixc(c, hx('fff6c4'), 1. * (np.abs(np.mod(P[:, 0] + P[:, 1] * .7, .24) - .1) < .022) * (N[:, 2] > .6)), hx('f08a2c'), .9 * (np.abs(N[:, 2]) < .5)), gloss=.7, hard=False, fine=.018)
    return s
@prop
def trophy_duel():
    """One big golden paw, held up for a high five: four toes apart, pink pads to the front."""
    s = cup('trophy_duel'); plinth(s, '7a4a8c', 'PAW DUEL'); m = metal(); Y = .74; T = ((-.158, .085, .40), (-.058, .172, .13), (.058, .172, -.13), (.158, .085, -.40))
    def toe(x, y, t): x, y = x - F(t[0]), y - F(t[1]); a, b = F(math.cos(t[2])), F(math.sin(t[2])); return x * a + y * b, -x * b + y * a      # each toe points outward
    def paw(p):
        q = np.stack([p[..., 0], p[..., 1] - F(Y), p[..., 2]], -1); d = chain(p, [(0, .20, 0), (0, .40, 0), (0, .62, 0)], [.100, .088, .100], .04); d = smin(d, ellipsoid(q, (0, -.015, 0), (.165, .135, .085)), .05)
        for t in T: u, v = toe(q[..., 0], q[..., 1], t); d = smin(d, ellipsoid(np.stack([u, v, q[..., 2]], -1), (0, .012, .010), (.050, .082, .060)), .006)
        return d
    def fn(P, N, c):
        x, y = P[:, 0], P[:, 1]; c = m(P, N, c); c = mixc(c, np.where(x[:, None] < 0, hx('e2574a'), hx('4f8fd6')), 1. * (y < .43)); c = mixc(c, INK, ss(.012, .006, np.abs(y - .43))); c = mixc(c, hx('fff3dc'), 1. * (np.abs(y - .355) < .014)); y = y - Y
        D = [np.min([np.hypot(x / 1.15, (y + .012) / .85) - .058, np.hypot(x - .048, y + .046) - .036, np.hypot(x + .048, y + .046) - .036], 0)]
        for t in T: u, v = toe(x, y, t); D.append(np.hypot(u, (v - .014) / 1.35) - .027)
        d = np.min(D, 0); on = 1. * (P[:, 2] > .015); c = mixc(c, INK, on * ss(.012, .007, d)); return mixc(mixc(c, hx('ff8fae'), on * ss(.002, -.003, d)), hx('ffc4d2'), on * ss(-.010, -.015, d) * (N[:, 1] > .12))
    s.part('paw', paw, GOLD, fn=fn, gloss=.7, hard=False, fine=.016, k=.008)
    O = np.array(star(9, .33, .23)); s.loft(O, bev(.014, .008), 'ffe27a', (0, .80, -.115), None, 'pow', lambda P, N, c: mixc(c, hx('ff9a3c'), 1. * (np.hypot(P[:, 0], P[:, 1]) > .255)), .3); return s
# ------------------------------------------------------------------ medals in frames, back at z = 0, middle at 0
def medal(id, rib, col, txt, emblem, velvet):
    def f():
        s = Prop(id, .02, 1024, .8, .028); w, h = .150, .190; s.look = {'ink': .0020}; m = metal()
        s.loft(rrect(w, h, .004, 1), bev(.006, .002), velvet, (0, 0, .012), None, 'mat', lambda P, N, c: mixc(c, hx('fff3dc'), 1. * (np.abs(np.maximum(np.abs(P[:, 0]) - w + .022, np.abs(P[:, 1]) - h + .022)) < .0016))); fw = .026
        for a, L, W in ((0, h, w), (1, w, h)):                       # straight bars; the brass corners hide their ends
            for sg in (1, -1): R = rz(math.pi / 2 * (sg if a == 0 else (0 if sg < 0 else 2))); q = R @ V3(0, 1, 0) * -(W + fw); B = rrect(L + fw * .6, fw, .009, 2); B = np.array(B, float); B = np.concatenate([np.linspace(B[i], B[(i + 1) % len(B)], 9 if np.linalg.norm(B[i] - B[(i + 1) % len(B)]) > .1 else 1, endpoint=False) for i in range(len(B))]); s.loft(B, [(0, 0), (0, .028), (-.004, .034), (-.0055, .035), (-.0075, .035)], '7a4a30', (q[0], q[1], 0), R, 'fr', lambda P, N, c: mixc(wood(0, '4a2a20', 2.)(P, N, c), hx('f2c14e'), 1. * (np.abs(P[:, 1] - fw + .010) < .0035) * (N[:, 2] > .2)), .5)
        for cx in (1, -1):
            for cy in (1, -1): s.loft(rrect(fw * 1.05, fw * 1.05, .007, 3), [(0, 0), (0, .034), (-.005, .040)], GOLD, (cx * (w + fw), cy * (h + fw), 0), None, 'corner', lambda P, N, c: mixc(m(P, N, c), INK, 1. * (np.abs(np.hypot(P[:, 0], P[:, 1]) - .0125) < .0016) * (N[:, 2] > .5)), .8)      # brass corners over the mitres
        for sg in (1, -1): O = np.array([(-.026, 0), (.026, 0), (.026, .125), (-.026, .125)]); s.loft(np.concatenate([np.linspace(O[i], O[(i + 1) % 4], 6, endpoint=False) for i in range(4)]), bev(.0035, .0015), rib, (0, .030, .024 + .003 * sg), rz(sg * .36), 'rib', lambda P, N, c: mixc(c, hx(col), 1. * (np.abs(P[:, 0]) < .010)), .2)
        a = np.linspace(0, 2 * math.pi, 96, endpoint=False); O = np.stack([(.076 + .0030 * np.cos(a * 24)) * np.cos(a), (.076 + .0030 * np.cos(a * 24)) * np.sin(a)], 1); s.loft(O, bev(.007, .004), GOLD, (0, -.022, .031), None, 'disc', lambda P, N, c: m(P, N, c), .8)
        def face(P, N, c): x, y = P[:, 0], P[:, 1]; r = np.hypot(x, y); c = mixc(c, hx('fff0c0'), .55 * (np.abs(np.mod(x + y * .7, .11) - .045) < .012)); c = mixc(c, INK, ss(.0022, .0010, np.abs(r - .0585))); return emblem(x, y, c)
        s.loft(circ(.064, 48), bev(.005, .003), 'f0bb4a', (0, -.022, .037), None, 'face', face, .7); s.loft(rrect(.078, .017, .004, 2), bev(.004, .002), GOLD, (0, -.148, .021), None, 'plate', lambda P, N, c: words(m(P, N, c), P[:, 0], P[:, 1], txt, .015, '4a2a1c', 1. * (N[:, 2] > .5)), .8); return s
    P_[id] = f
def stencil(c, d, col, w=.0022): c = mixc(c, INK, ss(w + .0008, w - .0002, d)); return mixc(c, hx(col), ss(.0004, -.0004, d))
def em_crashy(x, y, c):
    v1 = outline([(-.012, .030, 1), (.012, .030, 1), (.009, .018), (.022, .002), (.018, -.020), (.010, -.032, 1), (-.010, -.032, 1), (-.018, -.020), (-.022, .002), (-.009, .018)], .004); c = stencil(c, pd(v1, x, y), '2f8f9c'); k = np.abs(x - .004 * np.sign(np.sin(y * 420)) - .1 * y) ; c = mixc(c, INK, ss(.0018, .0008, k) * (pd(v1, x, y) < 0))
    for a in (.5, 1.1, 2.1, 2.7, 3.6, 5.8): u, w = x - .044 * math.cos(a), y - .038 * math.sin(a); c = stencil(c, pd(np.array([(-.005, -.004), (.006, -.002), (0, .007)]) @ np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]]), u, w), 'e2574a', .0016)
    return c
def em_tower(x, y, c):
    for i, (px, w) in enumerate(((0, .034), (-.010, .026), (.008, .020))): c = stencil(c, np.maximum(np.abs(x - px) - w, np.abs(y + .032 - i * .021) - .006), 'a8e0f8'); c = mixc(c, hx('ffffff'), 1. * (np.maximum(np.abs(x - px) - w, np.abs(y + .0285 - i * .021) - .0022) < 0))
    return stencil(c, pd(np.array(star(5, .019, .0095)), x - .006, y - .032), 'ffe27a')
def em_zoom(x, y, c):
    for i, w in enumerate((.020, .028, .016)): c = stencil(c, np.maximum(np.abs(x + .026) - w * .8, np.abs(y - .018 + .018 * i) - .0022), 'fff3dc', .0016)
    return stencil(c, pd(np.array([(.012, .042), (-.018, .000), (.004, .000), (-.008, -.042), (.034, .012), (.012, .012), (.032, .042)]), x - .008, y), 'e2574a')
def em_duel(x, y, c):
    c = stencil(c, pd(np.array(star(9, .050, .030)), x, y), 'ffe27a')
    for sg, k in ((-1, 'e2574a'), (1, '4f8fd6')): c = stencil(c, pawd((x - sg * .020) * .95 - sg * y * .25, y + sg * x * .25, .018), k, .0016)
    return c
medal('medal_crashy', '2f7f8c', 'fff0d6', 'CRASHY CATS', em_crashy, '3a2f52'); medal('medal_tower', '4a7fc0', 'ffffff', 'ICY TOWER', em_tower, '2c3a66'); medal('medal_zoomies', 'e2574a', 'ffe27a', 'ZOOMIES', em_zoom, '4a2540'); medal('medal_duel', '7a4a8c', 'ffb0c8', 'PAW DUEL', em_duel, '27504c')
@prop
def plaque_cars():
    """Walnut shield, golden car, five studs for the five cars."""
    s = Prop('plaque_cars', .02, 1024, .8, .028); s.look = {'ink': .0020}; m = metal(); sh = outline([(-.23, .16, 1), (-.12, .175), (0, .20, 1), (.12, .175), (.23, .16, 1), (.225, -.02), (.13, -.15), (0, -.21, 1), (-.13, -.15), (-.225, -.02)], .02)[::-1]
    s.loft(sh, [(-.006, 0), (0, .006), (0, .020), (-.010, .030)], '6b3f2a', (0, 0, 0), None, 'wood', wood(0, '43241c', 2.), .5); s.loft(sh * .86, [(0, 0), (0, .006), (-.005, .010)], GOLD, (0, .002, .028), None, 'gold', lambda P, N, c: mixc(mixc(m(P, N, c), hx('fff0c0'), .6 * (np.abs(np.mod(P[:, 0] + P[:, 1] * .6, .30) - .1) < .022) * (N[:, 2] > .7)), INK, .8 * (np.abs(pd(sh * .86, P[:, 0], P[:, 1]) + .012) < .0014)), .8)
    k = .315 / 4.358; L = F40.L; body = outline([(.10, .14, 1), (.0, .28), (.015, .40), (.45, .585), (.9, .70), (1.25, .785), (1.62, .955), (2.02, 1.092), (2.30, 1.124), (2.65, 1.10), (3.3, .98), (3.70, .90), (3.98, 1.10), (4.08, 1.155, 1), (4.36, 1.155, 1), (4.33, .90), (4.31, .52), (4.34, .30), (4.20, .18, 1)], .05)
    def car(P, N, c):
        u, y = P[:, 0] / k + L / 2, P[:, 1] / k + .62; c = mixc(c, INK, ss(.022, .010, np.abs(pd(outline([(1.42, .80, 1), (1.98, 1.02), (2.35, 1.05), (3.05, .86, 1)]), u, y)))); c = mixc(c, INK, ss(.020, .008, np.abs(y - .47)) * (N[:, 2] > .5)); c = mixc(c, INK, ss(.018, .008, np.abs(u - 2.46)) * (y < .85) * (y > .47))
        for uw in (1.0, 3.45): d = np.hypot(u - uw, y - .33); c = mixc(c, INK, ss(.38, .36, d)); c = mixc(c, hx(GOLD_L), ss(.24, .22, d)); c = mixc(c, INK, ss(.09, .07, d))
        return c
    gm = metal('f0bb4a'); s.loft((body - [L / 2, .62])[::-1] * k if ((body[:, 0] * np.roll(body[:, 1], -1) - np.roll(body[:, 0], -1) * body[:, 1]).sum() < 0) else (body - [L / 2, .62]) * k, bev(.010, .006), 'f0bb4a', (0, .035, .044), None, 'car', lambda P, N, c: car(P, N, gm(P, N, c)), .8)
    for uw in (1.0, 3.45): s.loft(circ(.34 * k, 24), bev(.012, .004), '3a2f3f', ((uw - L / 2) * k, .035 + (.33 - .62) * k, .046), None, 'wh', lambda P, N, c: mixc(mixc(c, hx(GOLD_L), 1. * (np.hypot(P[:, 0], P[:, 1]) < .23 * k)), INK, 1. * (np.hypot(P[:, 0], P[:, 1]) < .07 * k)), .6)
    for i in range(5): x = (i - 2) * .052; O = np.array(star(5, .021, .0105)); s.loft(outline([tuple(p) for p in O], .003), bev(.006, .0015), 'f2c14e', (x, .117 + .008 * (1 - abs(i - 2) / 2), .042), None, 'st', gm, .8, ink=.7)
    s.loft(rrect(.128, .026, .008, 3), bev(.006, .003), '7a2f2a', (0, -.060, .042), None, 'plate', lambda P, N, c: words(mixc(c, hx('f2c14e'), 1. * (np.abs(pd(rrect(.128, .026, .008), P[:, 0], P[:, 1]) + .005) < .0012)), P[:, 0], P[:, 1], 'HOT PAWS', .026, 'ffe9a8', 1. * (N[:, 2] > .5)), .4); s.loft(rrect(.066, .013, .005, 3), bev(.005, .003), '7a2f2a', (0, -.106, .041), None, 'plate2', lambda P, N, c: words(c, P[:, 0], P[:, 1], 'COLLECTOR', .012, 'ffe9a8', 1. * (N[:, 2] > .5)), .4); return s
@prop
def buddy_star():
    """A fat little star with a face. Middle at 0; it floats beside its cat (src/cat.gd)."""
    s = Prop('buddy_star', .013, 512, .9, .03, line=.8); s.look = {'glow_up': .55}; O = np.array(star(5, .215, .135)); T = Flat(O, .004, .3)
    def fn(P, N, c): x, y = P[:, 0], P[:, 1]; r = np.hypot(x, y); f = 1. * (N[:, 2] > .25); c = mixc(c, hx('fff3b8'), ss(.05, .0, np.abs(y - .06 + x * .5) - .012) * .5 * f); c = mixc(c, hx('f29a3c'), .75 * ss(-.02, -.12, y + .04 * np.sin(x * 40)) * 1.); c = eyes(c, x, y - .006, .052, .026, '6a3a8c', f); c = smile(c, x, y + .040, f, .55, 'e0707a'); return mixc(c, hx('ff8a8a'), .8 * f * ss(1.1, .8, np.hypot((np.abs(x) - .092) / .018, (y + .030) / .011)))
    def f(p): a = T(p[..., 0], p[..., 1]) + .052; b = np.abs(p[..., 2]) - .030 * np.exp(-(p[..., 0] ** 2 + p[..., 1] ** 2) / .012).astype(F) - .012; return np.minimum(np.maximum(a, b), 0) + np.hypot(np.maximum(a, 0), np.maximum(b, 0)) - .052
    s.part('star', f, 'ffd24a', fn=fn, gloss=.6, hard=False); return s
