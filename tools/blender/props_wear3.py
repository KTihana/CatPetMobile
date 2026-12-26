"""Hats, hoods, glasses and things for the back of v3. Units as in props_wear.py: the cat's head = 1, face towards +z."""
import props_wear as W
from props_wear import *
from props_wear import _head, _ears, _cast, _b
import shutil
P_ = {}
def prop(f): P_[f.__name__] = f; return f
HOUSE = dict(gryff=('a3202e', 'f0b73c'), slyth=('1d7a4c', 'd5dbe2'), raven=('2650ac', 'cf9a5c'), huffle=('f4c22e', '35303c'))
class Twin(Prop):
    """The same clay in another coat of paint: borrows mesh and UVs of `of` (catalogue field "mesh")."""
    of = None
    def bounds(s, fg=None):                                                      # the same search on a smaller stage, to spare memory
        x = np.arange(-1.9, 2.4, .1, dtype=F); G = np.stack(np.meshgrid(x, x, x, indexing='ij'), -1).reshape(-1, 3); m = s.field(G, fg) < .10; assert m.any(), s.id
        return G[m].min(0) - .06, G[m].max(0) + .06
    def paint(s, out='build/art'):
        if s.of:
            for e in ('.npz', '.uv.npz'): shutil.copy(f'{out}/{s.of}{e}', f'{out}/{s.id}{e}')
        Prop.paint(s, out)
def xz(R): n = R * [1, 0, 1]; return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-9)
def ringd(f, y0, k, a, r1=2.4): a = np.asarray(a, float); o = np.zeros((len(a), 3)); o[:, 1] = y0; return _cast(f, o, np.stack([np.sin(a), k * np.cos(a), np.cos(a)], 1), .2, r1)      # a: 0 front, + to the cat's left
def brim(s, f, y0, k, wide, rise, col, fn=None, th=.050, n=96, m=9, **kw):
    """A brim: wide(a) and rise(a, 0..1) of the angle a, 0 = front. Returns its edge."""
    a = np.arange(n) * 2 * math.pi / n; a_ = np.where(a > math.pi, a - 2 * math.pi, a); R = ringd(f, y0, k, a_); o = xz(R); G = np.zeros((n, m, 3))
    for j in range(m): t = j / (m - 1); G[:, j] = R + o * (wide(a_) * t - .05)[:, None]; G[:, j, 1] += rise(a_, t)
    s.sheet(G, th, col, 'brim', wrap=True, fn=fn, flow=lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1), **kw); E = G[:, -1]; return np.concatenate([E, E[:1]])
def rivets(s, P, r, col, name='rv', gloss=.9):
    from scipy.spatial import cKDTree
    T = cKDTree(np.asarray(P)); s.part(name, lambda p: (T.query(p.reshape(-1, 3), distance_upper_bound=.5)[0].reshape(p.shape[:-1]).clip(0, .5) - r).astype(F), col, gloss=gloss, hard=False, fine=.016)
def sheaths(p, grow, tip, r):
    """Cloth over the cat's own ears, with soft round tips."""
    e = _ears(p, grow)
    for b, U, A, T in earholes(): q = np.stack([(p - b.astype(F)) @ A.astype(F), (p - b.astype(F)) @ U.astype(F), (p - b.astype(F)) @ T.astype(F) * 1.45], -1); e = smin(e, capsule(q, (0, .30, 0), (0, tip, -.10), .36, r) * .8, .10)
    return e
def puffheart(s, c, M, size, deep, col, name, fine=.018, **kw):
    """A plump little cushion of a heart, facing M's third axis."""
    H = [tuple(q) for q in heart(size, 40)]
    def g(p): q = (p - np.asarray(c, F)) @ np.asarray(M, F); d = prism((q[..., 0], q[..., 1]), 0 * q[..., 2], H, 9.); b = np.clip(-d / (size * .55), 0, 1); return np.maximum(d, np.abs(q[..., 2]) - deep * (.25 + .75 * np.sqrt(b * (2 - b)))).astype(F) * .8
    s.part(name, g, col, hard=False, fine=fine, k=.004, **kw)
# ------------------------------------------------------------------ wizard hats
def _wizard(h):
    a, b = HOUSE[h]; s = Twin('hat_' + h, .034, 1024, .9, .05); s.of = None if h == 'gryff' else 'hat_gryff'; s.feature = .9; blk = '34324e'
    path = curve([(0, .74, -.06), (.0, 1.10, -.10), (-.05, 1.36, -.15), (.03, 1.58, -.24), (.20, 1.80, -.27), (.46, 1.93, -.20), (.66, 1.84, -.10)], 33); t = np.linspace(0, 1, 33); rad = np.interp(t, [0, .22, .42, .60, .80, 1], [.78, .57, .42, .300, .185, .055])
    rad = rad * (1 + .10 * np.sin(t * 34) * ss(.12, .3, t) * ss(1., .8, t))                                                                               # buckled like an old felt hat
    f0 = lambda p: _head(p, .080, tufts=False); f = lambda p: smin(f0(p), chain(p, path, rad, .05), .16); y0, k = .47, .015
    pl = lambda P: P[:, 1] - y0 - k * P[:, 2]
    def fold(P, N, c):
        d, i = cKDTree(path).query(P); u = t[i]; q = np.sin(u * 34 - math.pi + .9 * np.sin(np.arctan2(P[:, 0], P[:, 2]) * 2)); c = mixc(c, hx('16121d'), .75 * ss(.55, .95, q) * ss(.12, .25, u)); return mixc(c, hx('5d5468'), .55 * ss(.35, .8, -q) * ss(.12, .25, u))
    s.part('felt', lambda p: smax(f(p), -tilt(p, y0, k), .03), blk, fn=fold, hard=False)
    def rib(P, N, c): v_ = pl(P); return mixc(mixc(c, hx(b), 1. * (np.abs(v_ - .145) < .034)), INK, .8 * ss(.010, .006, np.abs(np.abs(v_ - .145) - .036)))
    s.part('band', lambda p: smax(f(p) - .028, np.abs(tilt(p, y0, k) - .145) - .105, .02), a, k=.004, fn=rib, hard=False)
    s.cut(earslot, .015); s.cut(lambda p: _head(p, .015, tufts=False), .02)
    e = brim(s, f, y0 + .02, k, lambda a_: .40 + .09 * np.cos(a_ - math.pi) + .05 * np.sin(a_ * 3 + .8), lambda a_, u: u * (.07 * np.cos(a_ * 2 + .3) + .035 * np.sin(a_ * 5) - .02) + .07 * np.sin(u * math.pi) * .4, blk, fn=lambda P, N, c, st: mixc(mixc(c, hx('16121d'), .5 * ss(.6, .95, np.sin(st[:, 0] * 60 + 3 * st[:, 1]))), hx('5d5468'), .8 * ss(.93, .97, st[:, 1])))
    q = _cast(f, np.array([[0, y0 + .145, 0.]]), np.array([[0, 0, 1.]]), .2)[0]                                                                        # a square buckle
    s.part('buckle', lambda p: np.maximum(box((p - q.astype(F)) @ rx(-.42).astype(F), (0, 0, .045), (.150, .125, .024), .018), -box((p - q.astype(F)) @ rx(-.42).astype(F), (0, 0, .05), (.090, .068, .2), .010)), b if h != 'huffle' else 'c9ced8', gloss=.95, hard=False, fine=.016); return s
for _h in HOUSE: P_['hat_' + _h] = (lambda h: lambda: _wizard(h))(_h)
# ------------------------------------------------------------------ hoods: plump plush, room for the fluffiest cheeks
LOW = 1.22                                                         # how much further the face opening goes down than up
def hoodshape(p, g=0.): return smin(ellipsoid(p, (0, .04, -.06), (1.17 + g, 1.07 + g, 1.09 + g)), ellipsoid(p, (0, -.40, -.06), (1.25 + g, .80 + g, 1.04 + g)), .30)
def faceport(p, y=-.10, w=.90, h=.60): a, b = np.abs(p[..., 0]) / w, (p[..., 1] - y); b = np.abs(b) / np.where(b > 0, h, h * LOW); return np.maximum(((a ** 2.6 + b ** 2.6) ** (1 / 2.6) - 1) * h, .12 - p[..., 2])
def portline(f, y=-.10, w=.90, h=.60, n=72):
    """The rim of the face opening on a hood."""
    t = np.linspace(0, 2 * math.pi, n + 1)[:-1]; c, q = np.cos(t), np.sin(t); e = lambda x: np.sign(x) * np.abs(x) ** (2 / 2.6); o = np.stack([w * e(c), y + np.where(q > 0, h, h * LOW) * e(q), 0 * t], 1); return _cast(f, o, np.tile([0, 0, 1.], (n, 1)), 0.)
def hoodclay(s, f, col, fn=None, ears=None, port=(-.10, .90, .60), low=-.90, inner=.015, **kw):
    s.part('hood', lambda p: smax(smin(f(p), _head(p, inner + .100), .06), -(p[..., 1] - low - .12 * np.clip(p[..., 2], -1, 1)), .05), col, fn=fn, hard=False, **kw); s.cut(lambda p: faceport(p, *port), .04)
    if ears: s.cut(ears, .015)
    s.cut(lambda p: np.minimum(_head(p, inner), cylinder(p, (0, -.95, -.05), .80, .45, .05, 1)), .02)
@prop
def bee_hood():
    s = Twin('bee_hood', .046, 1024, .9, .05); s.feature = 9; y = 'ffd257'; f = lambda p: hoodshape(p, -.02)
    fur = lambda P, N, c: mixc(mixc(c, hx('ffe89a'), .5 * ss(.45, .9, np.sin(P[:, 0] * 23 + 2 * np.sin(P[:, 1] * 9)) * np.sin(P[:, 1] * 19 + P[:, 2] * 11))), hx('e8a52e'), .45 * ss(.55, .95, np.sin(P[:, 0] * 31 + P[:, 2] * 17) * np.sin(P[:, 1] * 27 + 1.3)))
    hoodclay(s, f, y, fn=lambda P, N, c: mixc(fur(P, N, c), hx('2c2430'), 1. * (np.abs(P[:, 2] + .55 - .10 * P[:, 1]) < .13) + 0.), ears=earslot)
    R = portline(f); s.part('trim', lambda p: fluff(p, chain(p, np.concatenate([R[::2], R[:1]]), [.082] * 37, .02), .014, 20), 'fffaf0', k=.02, hard=False, fn=lambda P, N, c: mixc(c, hx('dccfe0'), .5 * ss(.6, .95, np.sin(P[:, 0] * 31 + 3 * np.sin(P[:, 1] * 27)) * np.sin(P[:, 2] * 29 + P[:, 1] * 11))))
    for x in (1, -1):
        b = _cast(f, np.array([[x * .15, .2, .30]]), np.array([[0, 1., 0]]), .1)[0]; T = curve([b - [0, .05, 0], b + [x * .02, .22, .03], b + [x * .10, .42, .10], b + [x * .22, .55, .18]], 17); s.sheet(tube(T, .034, 9), .008, '2c2430', 'stalk', wrap=True, gloss=.3)
        c = T[-1] + np.array([x * .035, .10, .02]); M = rz(-x * .28) @ rx(-.10); puffheart(s, c, M, .215, .095, '2c2430', 'heart%d' % x, gloss=.3, fn=lambda P, N, q, c=c, M=M: (lambda l: mixc(q, hx('8d7a98'), ss(1.1, .8, np.hypot((l[:, 0] + .095) / .036, (l[:, 1] - .085) / .050)) * (l[:, 2] > 0)))((P - c) @ M))
    return s
@prop
def dragon_hood():
    """A little night dragon of our own: the cat's ears sit inside its two swept-back ear plates."""
    s = Twin('dragon_hood', .046, 1024, .95, .05); s.feature = 9; k = '3b3c58'; EC = [(x * .46, .80, .60) for x in (1, -1)]
    def f(p):
        d = smin(hoodshape(p, -.01), ellipsoid(p, (0, .66, .34), (.92, .46, .74)), .20); e = sheaths(p, .095, 1.14, .155)
        return smin(d, e, .14)
    def scale(P, N, c): a, b = P[:, 0] / .13, (P[:, 1] * .8 - P[:, 2] * .6) / .10; r = np.mod(np.floor(b), 2) * .5; u, v_ = np.mod(a + r, 1) - .5, np.mod(b, 1); c = mixc(c, hx('24222e'), .55 * ss(.09, .03, np.abs(np.hypot(u, v_ - 1.0) - .62)) * (P[:, 2] < .35)); return mixc(c, hx('58546a'), .5 * ss(.5, .95, P[:, 1]) * (N[:, 1] > .5))
    port = (-.12, .90, .52); hoodclay(s, f, k, fn=scale, port=port); R = portline(f, *port); s.sheet(tube(np.concatenate([R, R[:1]]), .050, 8), .010, '24222e', 'lip', wrap=False)
    for x in (1, -1):
        c = _cast(f, np.array([[x * .47, .58, .0]]), np.array([[x * .10, .34, 1.]]), .1)[0]; n = np.array([x * .34, .42, .84]); n /= np.linalg.norm(n); u = np.array([-x * .22, 1., 0]); u -= n * (u @ n); u /= np.linalg.norm(u); M = np.stack([np.cross(u, n), u, n], 1); t = np.linspace(0, 2 * math.pi, 49)[:-1]
        O = np.stack([.345 * np.cos(t), .300 * np.sin(t) * (1 + .10 * np.cos(t) * x)], 1); s.loft(O * 1.13, [(-.02, -.16), (0, -.02), (-.02, .020), (-.05, .030)], '1b1822', tuple(c - n * .02), M, 'sock%d' % x)
        def eye(P, N, q, x=x): r = np.hypot(P[:, 0] / .345, P[:, 1] / .30); q = hx('eaff62') + (hx('6cd424') - hx('eaff62')) * ss(-.18, .26, P[:, 1])[:, None]; q = mixc(q, hx('2f8a1a'), ss(.76, .98, r)); X = P[:, 0] + x * .050; q = mixc(q, hx('f6ffb0'), .7 * ss(.020, .010, np.abs(np.hypot(X / .75, P[:, 1]) - .262)) * (P[:, 1] < -.08)); q = mixc(q, INK, ss(1.04, .97, np.hypot(X / .150, P[:, 1] / .225))); q = mixc(q, hx('ffffff'), ss(1.08, .94, np.hypot((X + .070) / .070, (P[:, 1] - .100) / .078)) + ss(1.1, .9, np.hypot((X - .062) / .034, (P[:, 1] + .100) / .038))); return q
        s.loft(O, [(-.02, -.10), (0, .010), (-.04, .055), (-.11, .090), (-.19, .108)], 'b8f03a', tuple(c), M, 'eye%d' % x, fn=eye)
        root = {y: _cast(f, np.array([[0, y, z]]), np.array([[x * 1., 0, 0]]), .3)[0] for y, z in ((.12, -.10), (-.17, -.06), (-.46, -.02))}
        def fins(p, x=x, root=root):                                                                                                                             # ear frills on the cheeks: three soft leaves, fanned
            d = None
            for y, z, L, w, up in ((.12, -.10, .30, .110, .42), (-.17, -.06, .34, .120, .06), (-.46, -.02, .26, .100, -.30)):
                b = root[y]; u = np.array([x * .70, up, -.62]); u /= np.linalg.norm(u); t = np.cross(u, [0, 1., 0]); t /= np.linalg.norm(t); v_ = np.cross(t, u); q = p - (b + u * (L * .62)).astype(F); e = ellipsoid(np.stack([q @ u.astype(F), q @ v_.astype(F), q @ t.astype(F)], -1), (0, 0, 0), (L, w, .052)); d = e if d is None else smin(d, e, .05)
            return d
        s.part('frill%d' % x, fins, '43456a', k=.05, hard=False, fine=.024)
        q = _cast(f, np.array([[x * .11, .52, .3]]), np.array([[0, 0, 1.]]), .1)[0]; s.part('nos%d' % x, lambda p, q=q: ellipsoid(p, tuple(q), (.036, .022, .020)), '120f18', hard=False, fine=.016)
    for i, (y, z) in enumerate([(1.05, -.05), (1.0, -.40), (.80, -.72), (.50, -.95)]): d = np.array([0, y, z]); d /= np.linalg.norm(d); b = _cast(f, np.zeros((1, 3)), d[None], .3)[0]; s.part('sp%d' % i, lambda p, b=b, d=d, i=i: capsule(p, b - d * .04, b + d * (.12 - .015 * i) + [0, 0, -.07], .105 - .010 * i, .050), '24222e', k=.03, hard=False)
    return s
# ------------------------------------------------------------------ bread
@prop
def bread():
    s = Twin('bread', .036, 1024, 1.0, .06); s.feature = .9; z0, zh = .40, .125
    half = np.array(curve([(0, 1.08, 0), (.30, 1.10, 0), (.72, 1.20, 0), (1.14, 1.15, 0), (1.38, .90, 0), (1.34, .62, 0), (1.23, .40, 0), (1.23, .0, 0), (1.24, -.60, 0), (1.20, -.92, 0), (1.02, -1.06, 0), (.50, -1.07, 0), (0, -1.06, 0)], 60))[:, :2]; O = np.concatenate([half[:-1], (half * [-1, 1])[::-1][:-1]]); O = [tuple(q) for q in O]
    t = np.linspace(0, 2 * math.pi, 65)[:-1]; H = np.max([np.linalg.norm(_cast(lambda p: _head(p, .012), np.tile([0, -.02, z], (64, 1)), np.stack([np.cos(t), np.sin(t), 0 * t], 1), .3) - [0, -.02, z], axis=1) for z in np.linspace(z0 - zh, z0 + zh, 6)], 0); hole = [(r * math.cos(a), r * math.sin(a) - .02) for r, a in zip(H, t)]
    out = lambda p: prism((p[..., 0], p[..., 1]), 0 * p[..., 0], O, 9.); hol = lambda p: prism((p[..., 0], p[..., 1]), 0 * p[..., 0], hole, 9.)
    slabz = lambda p, h: np.abs(p[..., 2] - z0) - h
    def crumb(P, N, c):
        d = -out(P.astype(F)); g = np.random.default_rng(4); q = np.stack([g.uniform(-1.4, 1.4, 340), g.uniform(-1.1, 1.4, 340)], 1); r = g.uniform(.010, .034, 340); D, i = cKDTree(q).query(P[:, :2]); c = mixc(c, hx('e2b676'), .9 * ss(1.15, .85, D / r[i]) * (np.abs(N[:, 2]) > .5)); c = mixc(c, hx('fff3d2'), .55 * ss(.4, .9, np.sin(P[:, 0] * 9 + 2 * np.sin(P[:, 1] * 7)))); c = mixc(c, hx('d99a4e'), .75 * ss(.26, .10, d)); return mixc(c, hx('e0a85c'), .7 * ss(.07, .015, hol(P.astype(F))))
    def crust(P, N, c): g = np.random.default_rng(7); q = g.uniform([-1.5, -1.2, z0 - .2], [1.5, 1.5, z0 + .2], (260, 3)); D, _ = cKDTree(q).query(P); c = mixc(c, hx('e09a4a'), .7 * ss(.3, .9, np.sin(P[:, 0] * 6 + P[:, 1] * 5))); return mixc(mixc(c, hx('7c4216'), .6 * ss(.5, .95, np.sin(P[:, 0] * 11 - P[:, 1] * 8))), hx('f8dca0'), .9 * ss(.030, .022, D))
    s.part('crumb', lambda p: smax(smax(out(p) + .05, slabz(p, zh - .022), .03), -hol(p), .03), 'f9dfa9', fn=crumb, hard=False)
    s.part('crust', lambda p: smax(smax(out(p), -out(p) - .105, .04), slabz(p, zh + .012), .06), 'b96c28', fn=crust, hard=False, k=.02); return s
# ------------------------------------------------------------------ sleepy beanies: soft ears over the real ones
def _sleepy(id, col, dark, thread, blush, hc, of=None):
    s = Twin(id, .034, 1024, .9, 0); s.of = of; s.feature = 9; y0, k = .47, -.05
    def f(p):                                                                    # one plump pillow: a broad flat face that runs up into the ears without a step, so no edge or shadow crosses it
        q = p - np.array([0, .74, .02], F); w = ((np.abs(q[..., 0]) / 1.20) ** 3.0 + (np.abs(q[..., 1]) / .48) ** 3.0 + (np.abs(q[..., 2]) / .86) ** 3.0) ** (1 / 3.0); d = smin(_head(p, .075, tufts=False), ((w - 1) * .50).astype(F), .16)
        return smin(d, sheaths(p, .100, 1.10, .180), .32)
    yarn = lambda P, N, c: W.knitpaint(.066, .5)(P, N, c)
    face0 = _cast(f, np.array([[0, .86, 0.]]), np.array([[0, 0, 1.]]), .1)[0]
    def paint(P, N, c):
        c = yarn(P, N, c); on = (P[:, 2] > .30); K = 1.32; u, v_ = P[:, 0] / K, (P[:, 1] - .835) / K; th = .025
        for x in (1, -1): c = mixc(c, hx(blush), .85 * ss(1.1, .6, np.hypot((u - x * .52) / .105, (v_ + .085) / .070)) * on)
        line = np.full(len(P), 9.)
        for x in (1, -1): q = np.clip(u, *sorted((x * .27, x * .47))); line = np.minimum(line, np.hypot(u - q, v_ - .02 + .03 * ((q - x * .37) / .10) ** 2 * -.5))
        for x in (1, -1):                                                       # the w of the mouth
            a = np.arctan2(v_ + .005, u - x * .070); line = np.minimum(line, np.where(a < 0, np.abs(np.hypot(u - x * .070, v_ + .005) - .070), np.minimum(np.hypot(u - x * .140, v_ + .005), np.hypot(u, v_ + .005))))
        tw = .72 + .28 * np.sign(np.sin((u * 1.0 + v_ * .8) * 150)); m = ss(th + .004, th - .004, line) * on; return mixc(mixc(c, INK, .55 * ss(th + .022, th + .006, line) * on * .0), hx(thread) * 1., m * (.80 + .20 * tw))
    s.part('wool', lambda p: smax(f(p), -tilt(p, y0, k), .03), col, fn=paint, hard=False); s.cut(lambda p: np.minimum(_head(p, .015, tufts=False), _ears(p, .030)), .02)
    R = ringpts(f, y0 + .03, k, 97)[:-1]; n = xz(R); G = np.zeros((96, 7, 3)); h_ = np.linspace(-.12, .12, 7)
    for j, h in enumerate(h_): G[:, j] = R + [0, h, 0] + n * (.050 + .034 * math.cos(h / .12 * 1.4))
    s.sheet(G, .060, dark, 'cuff', wrap=True, fn=lambda P, N, c, st: c * (1 - .42 * ss(.55, .95, np.abs(np.mod(st[:, 0] * 54, 1) - .5) * 2))[:, None])
    for i, (b, U, A, T) in enumerate(earholes()):                               # a heart on each ear
        o = b + U * .74 - T * 0; q = _cast(f, o[None], T[None], .02, .9)[0]; e = _cast(f, (o + U * .16)[None], T[None], .02, .9)[0]; up = e - q; up /= np.linalg.norm(up); x = np.cross(up, T); x /= np.linalg.norm(x); m = np.cross(x, up) + [0, 0, .9]; m /= np.linalg.norm(m); up = up - m * (up @ m); up /= np.linalg.norm(up); x = np.cross(up, m); puffheart(s, q + m * .02, np.stack([x, up, m], 1), .165, .060, hc, 'heart%d' % i)
    return s
@prop
def beanie_cream(): return _sleepy('beanie_cream', 'fff0d6', 'f3d9b2', '5a3a34', 'f79a96', 'f2869a')
@prop
def beanie_plum(): return _sleepy('beanie_plum', '5b4a6b', '46385a', 'ffe9d2', 'e8708f', 'f0a8c8', 'beanie_cream')
# ------------------------------------------------------------------ steam: leather, brass, glass
BR, BR2, CU, LE, LE2 = 'e0a83e', '9a6420', 'c8743a', '8a4f2c', '5c3220'
def cog(n, r, tooth=.18, hole=0): o = []; [o.extend([(rr * math.cos(2 * math.pi * (i + k) / n), rr * math.sin(2 * math.pi * (i + k) / n)) for k, rr in ((.02, r * (1 - tooth)), (.22, r * (1 - tooth)), (.32, r), (.60, r), (.72, r * (1 - tooth)))]) for i in range(n)]; return o
def brass(P, N, c): return mixc(mixc(c, hx('fff0b0'), .6 * ss(.4, .9, np.sin(P[:, 1] * 16 + P[:, 0] * 9))), hx(BR2), .5 * ss(.5, .95, np.sin(P[:, 1] * 16 + P[:, 0] * 9 + 2.6)))
def cogface(r, col=BR, spokes=5, hub=.22):
    """Paint for a gear: sunk windows between its spokes."""
    def g(P, N, c): q = np.hypot(P[:, 0], P[:, 1]) / r; a = np.arctan2(P[:, 1], P[:, 0]); w = ss(.34, .37, q) * ss(.64, .61, q) * ss(.30, .36, np.abs(np.mod(a * spokes / (2 * math.pi), 1) - .5) * -1 + .5 + .16); f = np.abs(N[:, 2]) > .5; c = mixc(c, hx('4a2c1a'), w * f); return mixc(mixc(c, INK, .9 * ss(.05, .02, np.abs(q - hub)) * f), hx('fff0b0'), .5 * ss(.06, .02, np.abs(q - .72)) * f)
    return g
def frame_(n, up=(0, 1, 0)): n = np.array(n, float); n /= np.linalg.norm(n); u = np.array(up, float); u -= n * (u @ n); u /= np.linalg.norm(u); return np.stack([np.cross(u, n), u, n], 1)
def goggles(s, C, r, glass=('9fe8dc', '1f7f86'), frame=BR, bridge_=True, cogs=True, depth=.13):
    """C: {side: (centre on the surface, normal)}."""
    for x, (c, n) in C.items():
        M = frame_(n); c = np.array(c, float); s.loft(circ(r * 1.02, 44), [(-.03, -.09), (0, -.08), (0, depth - .05), (.0, depth - .02)], LE2, tuple(c), M, 'cup%d' % x, fn=lambda P, N, q: mixc(q, hx('e8c890'), .9 * ss(.007, .004, np.abs(P[:, 2] - .02)) * (np.mod(np.arctan2(P[:, 1], P[:, 0]) * 9, 1) < .55)))
        s.sheet(tube(np.concatenate([circ(r, 44), circ(r, 44)[:1]]) @ M[:, :2].T + c + M[:, 2] * depth, r * .20, 10), .010, frame, 'ring%d' % x, wrap=True, gloss=.95, fn=lambda P, N, q, st: mixc(q, hx(BR2), .8 * ss(.10, .05, np.abs(np.mod(st[:, 1] * 8 + .5, 1) - .5)) * (np.abs(st[:, 0] - .5) < .2)))
        def pane(P, N, q): t = ss(-r, r, P[:, 1] + .3 * P[:, 0]); q = hx(glass[0]) + (hx(glass[1]) - hx(glass[0])) * t[:, None]; d = (P[:, 0] + .55 * P[:, 1]) / r; return mixc(q, hx('ffffff'), .9 * ss(.12, .09, np.abs(d + .28)) + .7 * ss(.045, .03, np.abs(d - .02)))
        s.loft(circ(r * .93, 40), [(-.02, depth - .06), (0, depth - .01), (-.05, depth + .02), (-.10, depth + .035)], glass[0], tuple(c), M, 'glass%d' % x, fn=pane, gloss=.5)
        if cogs: g = c + M @ [x * r * 1.02, r * .52, depth + .005]; s.loft(cog(9, r * .42), bev(.022, .008), CU, tuple(g), M, 'cog%d' % x, gloss=.9, fn=cogface(r * .42))
    if bridge_: a, b = [C[x][0] + frame_(C[x][1]) @ [-x * r * 1.0, .02, depth * .8] for x in (1, -1)]; m = (a + b) / 2 + [0, .01, .03]; s.sheet(tube(curve([a, m, b], 9), r * .14, 8), .008, frame, 'bridge', wrap=True, gloss=.9)
@prop
def tophat_steam():
    s = Twin('tophat_steam', .036, 1024, .95, .05); s.feature = .8; y0, k = .47, .02; c0 = (0, 0, -.06)
    cr = [(0, .60), (.66, .60), (.645, .95), (.655, 1.30), (.72, 1.66), (.74, 1.73), (.70, 1.76), (0, 1.74)]; f = lambda p: smin(_head(p, .080, tufts=False), lathe(p, c0, cr, .01), .12); pl = lambda P: P[:, 1] - y0 - k * P[:, 2]
    def leather(P, N, c): a = np.arctan2(P[:, 0], P[:, 2] + .06); c = mixc(c, hx('b0703e'), .40 * ss(.3, .95, np.sin(P[:, 1] * 5 + 2 * np.sin(a * 2)))); sm = np.abs(np.mod(a / (math.pi / 2) + .5, 1) - .5) * .9; c = mixc(c, INK, .8 * ss(.010, .006, sm) * (P[:, 1] > .8) * (P[:, 1] < 1.70)); return mixc(c, hx('f0cf96'), .9 * ss(.007, .004, np.abs(sm - .040)) * (np.mod(P[:, 1] / .06, 1) < .55) * (P[:, 1] > .8) * (P[:, 1] < 1.70))
    s.part('felt', lambda p: smax(f(p), -tilt(p, y0, k), .03), LE, fn=leather, hard=False)
    s.part('band', lambda p: smax(f(p) - .026, np.abs(tilt(p, y0, k) - .33) - .085, .02), '3a2622', k=.004, hard=False); s.part('tin', lambda p: smax(f(p) - .036, np.abs(p[..., 1] - 1.675) - .042, .015), BR, k=.004, hard=False, gloss=.95, fn=brass)
    s.cut(earslot, .015); s.cut(lambda p: _head(p, .015, tufts=False), .02)
    e = brim(s, f, y0 + .02, k, lambda a: .32 + .04 * np.cos(a * 2), lambda a, u: u ** 2 * .16 * np.sin(a) ** 2 - .02 * u, LE, fn=lambda P, N, c, st: mixc(c, hx('b0703e'), .4 * ss(.3, .95, np.sin(st[:, 0] * 40)))); s.sheet(tube(e, .036, 8), .008, BR, 'edge', wrap=True, gloss=.95)
    C = {}
    for x in (1, -1): q = _cast(f, np.array([[x * .30, .98, -.06]]), np.array([[x * .10, 0, 1.]]), .1)[0]; C[x] = (q, (x * .30, .12, 1))
    goggles(s, C, .205, ('ffd98a', 'c8642a')); a = np.linspace(-math.pi, math.pi, 61)[:-1]; R = _cast(f, np.tile([0, .98, -.06], (60, 1)), np.stack([np.sin(a), 0 * a, np.cos(a)], 1), .1); G = np.stack([R + [0, h, 0] + xz(R - [0, 0, -.06]) * .012 for h in np.linspace(-.055, .055, 4)], 1); m = np.abs(np.abs(a) - math.pi / 2) > .0; s.sheet(G, .030, LE2, 'strap', wrap=True)
    c = _cast(f, np.array([[.0, 1.44, -.06]]), np.array([[.42, 0, 1.]]), .1)[0]; M = frame_((.42, -.02, 1)); s.loft(cog(12, .185), bev(.026, .010), BR, tuple(c), M, 'g1', gloss=.9, fn=cogface(.185)); s.loft(cog(8, .105), bev(.022, .008), CU, tuple(c + M @ [-.225, -.135, .012]), M, 'g2', gloss=.9, fn=cogface(.105))
    return s
@prop
def aviator_steam():
    s = Twin('aviator_steam', .043, 1024, .95, .05); s.feature = 9; port = (-.16, .86, .60)
    f = lambda p: smin(_head(p, .085, tufts=False), ellipsoid(p, (0, -.24, -.06), (1.20, .60, .92)), .24)
    low = lambda p: p[..., 1] + .62 - .46 * np.clip(-p[..., 2] - .05, 0, 1)
    def leather(P, N, c): c = mixc(c, hx('b0703e'), .40 * ss(.3, .95, np.sin(P[:, 1] * 5 + 2 * np.sin(P[:, 2] * 4)))); sm = np.abs(np.abs(P[:, 0]) - .34 * ss(-1.2, .2, P[:, 1])); on = 1. * (P[:, 1] > .1); c = mixc(c, INK, .8 * ss(.011, .006, sm) * on); return mixc(c, hx('f0cf96'), .9 * ss(.007, .004, np.abs(sm - .040)) * (np.mod((P[:, 2] - P[:, 1]) / .07, 1) < .55) * on)
    s.part('cap', lambda p: smax(smin(f(p), _head(p, .115), .06), -low(p), .05), LE, fn=leather, hard=False); s.cut(lambda p: faceport(p, *port), .04); s.cut(earslot, .015); s.cut(lambda p: np.minimum(_head(p, .015), cylinder(p, (0, -.95, -.05), .85, .62, .05, 1)), .02)
    R = portline(f, *port); up = R[R[:, 1] > -.55]; up = up[np.argsort(np.arctan2(up[:, 0], up[:, 1] + .3))]; cre = lambda P, N, c: mixc(c, hx('d2b48a'), .55 * ss(.6, .95, np.sin(P[:, 0] * 31 + 3 * np.sin(P[:, 1] * 27)) * np.sin(P[:, 2] * 29 + P[:, 1] * 11)))
    s.part('fleece', lambda p: fluff(p, chain(p, up[::2], [.085] * len(up[::2]), .02), .014, 20), 'fff1d6', k=.02, hard=False, fn=cre)
    for x in (1, -1):
        b = _cast(f, np.array([[0, -.44, .12]]), np.array([[x * 1., 0, 0]]), .3)[0]; T = curve([b + [x * .02, .0, 0], b + [-x * .02, -.30, .05], b + [-x * .10, -.50, .10]], 9); s.sheet(np.stack([T + [0, 0, w] for w in np.linspace(-.055, .055, 4)], 1), .030, LE2, 'strap%d' % x); s.loft(circ(.085, 20), bev(.025, .010), BR, tuple(b + [x * .03, 0, 0]), frame_((x, 0, 0)), 'snap%d' % x, gloss=.95)
    C = {}
    for x in (1, -1): q = _cast(f, np.array([[x * .33, .70, 0.]]), np.array([[x * .06, .05, 1.]]), .1)[0]; C[x] = (q, (x * .32, .52, .85))
    goggles(s, C, .235); return s
# ------------------------------------------------------------------ rain
@prop
def rainhat():
    s = Twin('rainhat', .036, 1024, .95, .05); s.feature = 9; y = 'ffcf33'; y0, k = .50, .06; f = lambda p: smin(_head(p, .080, tufts=False), ellipsoid(p, (0, .82, -.05), (.84, .44, .80)), .20)
    shine = lambda P, N, c: mixc(mixc(c, hx('fff2a0'), .8 * ss(.86, .94, np.sin(P[:, 0] * 4.2 + 1.9)) * (P[:, 1] > .75) * (P[:, 2] > 0)), INK, .75 * ss(.028, .012, np.abs(np.sin(np.arctan2(P[:, 0], P[:, 2] + .05) * 2 + math.pi / 2)) * np.hypot(P[:, 0], P[:, 2])) * (P[:, 1] > .8))
    s.part('dome', lambda p: smax(f(p), -tilt(p, y0, k), .03), y, fn=shine, hard=False, gloss=.75); s.part('band', lambda p: smax(f(p) - .026, np.abs(tilt(p, y0, k) - .13) - .070, .02), 'fffaf0', k=.004, hard=False)
    s.cut(earslot, .015); s.cut(lambda p: _head(p, .015, tufts=False), .02)
    e = brim(s, f, y0 + .02, k, lambda a: .36 + .20 * ss(1.6, 3.1, np.abs(a)), lambda a, u: -u * (.02 + .30 * ss(1.0, 3.0, np.abs(a))) + .03 * np.sin(a * 6) * u, y, gloss=.75, fn=lambda P, N, c, st: mixc(mixc(c, hx('fff2a0'), .8 * ss(.80, .88, np.sin(st[:, 0] * 2 * math.pi * 3 + .6)) * (np.abs(st[:, 1] - .55) < .2)), hx('d9912a'), .9 * ss(.06, .03, np.abs(np.mod(st[:, 1] * 3.2, 1) - .5)) * (np.mod(st[:, 0] * 90, 1) < .6)))
    s.sheet(tube(e, .030, 8), .008, 'f0b01e', 'edge', wrap=True, gloss=.6); s.part('button', lambda p: ellipsoid(p, (0, 1.27, -.05), (.085, .055, .085)), 'fffaf0', hard=False, fine=.022, gloss=.5)
    q = _cast(f, np.array([[.0, y0 + .15, 0.]]), np.array([[0, 0, 1.]]), .2)[0]; M = frame_((0, .42, .9))                                                 # a little duck on the band
    def duck(P, N, c): c = mixc(c, INK, ss(1.1, .9, np.hypot(P[:, 0] - .055, P[:, 1] - .075) / .016)); return c
    t = np.linspace(0, 2 * math.pi, 41)[:-1]; s.loft(np.stack([.125 * np.cos(t), .125 * np.sin(t) + .03], 1), [(0, 0), (0, .05), (-.02, .075), (-.05, .088)], 'ffe066', tuple(q + M[:, 2] * .01), M, 'duck', gloss=.5, fn=lambda P, N, c: mixc(mixc(c, INK, sum(ss(1.1, .9, np.hypot(P[:, 0] - x * .052, P[:, 1] - .055) / .018) for x in (1, -1))), hx('f79a96'), .8 * sum(ss(1.1, .8, np.hypot(P[:, 0] - x * .085, P[:, 1] - .012) / .022) for x in (1, -1))))
    s.part('beak', lambda p: ellipsoid((p - (q + M @ [0, .012, .095]).astype(F)) @ M.astype(F), (0, 0, 0), (.055, .026, .040)), 'f0803a', hard=False, fine=.016); return s
# ------------------------------------------------------------------ for the face
@prop
def glasses_round():
    s = Twin('glasses_round', .03, 512, .7, 0); g = 'e0ab45'; C = {x: lens(s, circ(.345, 48), x, 'ffffff', g, clear=True, rim=.031) for x in (1, -1)}
    for x in (1, -1):
        c, R = C[x]; arms(s, x, c + R @ [x * .345, .09, 0], g, .027); s.sheet(tube(curve([c + R @ [-x * .325, -.10, 0], c + R @ [-x * .345, -.16, -.03], c + R @ [-x * .33, -.21, -.045]], 7), .013, 6), .005, g, 'pad%d' % x, wrap=True, gloss=.9)
        for d, w in ((-.02, .020), (.055, .009)):                                # a glint of glass, drawn as two thin bars
            q = [c + R @ [d - .13 + .25 * u + (0 if x > 0 else .02), -.10 + .30 * u - .30, .012] for u in np.linspace(0, 1, 5)]
    bridge(s, C[1][0] + C[1][1] @ [-.342, .06, .0], C[-1][0] + C[-1][1] @ [.342, .06, .0], .075, g, .030); return s
@prop
def shades_visor():
    """A slim mirror bar right across the eyes, chrome above and below."""
    s = Twin('shades_visor', .03, 1024, .85, 0); m, n = 57, 9; a = np.linspace(-1.36, 1.36, m); f = lambda p: _head(p, .095, tufts=False); G = np.zeros((m, n, 3)); w = .335 * (1 - .52 * ss(.85, 1.36, np.abs(a)))
    for j in range(n): v_ = j / (n - 1) * 2 - 1; y = -.045 + .075 * np.abs(a) + v_ * w; G[:, j] = _cast(f, np.stack([0 * a, y * .9, 0 * a], 1), np.stack([np.sin(a), 0 * a, np.cos(a)], 1), .3); G[:, j, 1] = y; G[:, j] += xz(G[:, j]) * (.045 * (1 - v_ ** 2))
    def sky(P, N, c, st):                                                        # sunset in a mirror
        t, x = st[:, 1], st[:, 0]; h = .46 + .035 * np.sin(x * 21) + .02 * np.sin(x * 47); c = np.tile(hx('241a4a'), (len(P), 1)); c = mixc(c, hx('6a5af0'), ss(h - .02, .02, t)); up = ss(h, 1., t)[:, None]; sk = hx('ffd0ec') * (1 - up) + hx('58b8ff') * up; c = np.where((t > h)[:, None], sk, c); c = mixc(c, hx('ff8ad4'), .9 * ss(.05, .02, np.abs(t - h - .05))); c = mixc(c, hx('ffffff'), .95 * ss(.018, .013, np.abs(x - .30 - .07 * t)) + .7 * ss(.007, .004, np.abs(x - .335 - .07 * t)) + .7 * ss(.012, .008, np.abs(x - .72 - .07 * t))); return c
    s.sheet(G, .030, '58b8ff', 'mirror', fn=sky)
    for j, nm in ((0, 'lo'), (n - 1, 'hi')): s.sheet(tube(G[:, j], .040, 8), .010, 'dfe5f2', nm, wrap=True, gloss=.95, fn=lambda P, N, c, st: mixc(c, hx('8f9abc'), .8 * ss(.16, .05, np.abs(st[:, 0] - .72))))
    for x in (1, -1): q = G[-1 if x > 0 else 0]; s.part('hinge%d' % x, lambda p, q=q, x=x: box(p, tuple(q[n // 2]), (.050, .175, .085), .035), 'dfe5f2', gloss=.95, hard=False); s.part('led%d' % x, lambda p, q=q, x=x: box(p, tuple(q[n // 2] + [x * .055, 0, .0]), (.018, .085, .024), .012), 'ff6fd0', glow=1, hard=False, fine=.014); arms(s, x, q[n // 2] + [0, .02, -.05], 'dfe5f2', .036)
    return s
# ================================================================== on the back: see docs/WEAR_V3.md. Roots at x = +-.06 .. .10, y 0, z -.30
def turned(O): O = np.asarray(O, float); return O if (O[:, 0] * np.roll(O[:, 1], -1) - np.roll(O[:, 0], -1) * O[:, 1]).sum() > 0 else O[::-1]        # anticlockwise, for lofts
@prop
def wings_bee():
    s = Twin('wings_bee', .028, 1024, .9, 0); s.feature = 9; bro = '3a2a30'
    def wing(ang, L, W, z, sweep, n=34):
        t = np.linspace(0, 1, n); w = W * np.sin(math.pi * t ** 1.45) ** .62 * (.18 + .82 * ss(0, .45, t)); d = np.array([math.cos(ang), math.sin(ang)]); e = np.array([-d[1], d[0]]); mid = np.outer(t * L, d) + np.outer(-sweep * L * np.sin(t * math.pi * .5) ** 2, e); up, lo = mid + e * (w * 1.05)[:, None], mid - e * (w * .95)[:, None]; return d, e, np.concatenate([lo, up[::-1][1:-1]]), t, W, L, sweep
    def fn(d, e, L, W, sw, O, x):
        T = cKDTree(np.concatenate([O + (np.roll(O, -1, 0) - O) * k for k in np.linspace(0, 1, 9)[:-1]]))
        def g(P, N, c):
            q = P[:, :2] * [x, 1]; a = q @ d / L; b = (q @ e + sw * L * np.sin(np.clip(a, 0, 1) * math.pi * .5) ** 2) / W; h = np.clip(a, 0, 1); c = hx('fff7e2') + (hx('bfeeff') - hx('fff7e2')) * ss(.15, .6, h)[:, None]; c = mixc(c, hx('d9c6ff'), .9 * ss(.50, .85, h + .15 * np.sin(b * 3))); c = mixc(c, hx('ffd0ea'), .9 * ss(.80, 1.0, h + .10 * b)); c = mixc(c, hx('ffffff'), .75 * ss(.12, .05, np.abs(b - .30 + .4 * (h - .5))) * ss(.2, .35, h) * ss(.85, .7, h))
            env = np.sin(math.pi * np.clip(h, 0.02, .98) ** 1.45) ** .62 * (.18 + .82 * ss(0, .45, h)) + 1e-3; r = b / env; m = np.zeros(len(P)); V_ = (-.62, -.28, .05, .38, .70)
            for i, k in enumerate(V_): m = np.maximum(m, ss(.022, .012, np.abs(r - k) * env * W) * (h > .04) * (h < .97))
            for i in range(len(V_) - 1):                                              # cross veins make little cells
                on = (r > V_[i]) & (r < V_[i + 1])
                for a0 in np.array([.30, .47, .62, .76, .88]) + .045 * ((i % 2) * 2 - 1): m = np.maximum(m, on * ss(.017, .009, np.abs(h - a0 - .05 * (r - V_[i])) * L))
            D = T.query(q)[0]; c = mixc(c, hx('b8894a'), m * .95); return mixc(mixc(c, hx(bro), ss(.044, .036, D)), hx('8a5a3a'), .9 * ss(.014, .008, np.abs(D - .020)) * (np.abs(N[:, 2]) > .5))
        return g
    for ang, L, W, z, sw, yaw in ((.86, 1.30, .335, -.36, .10, .16), (-.06, .92, .250, -.33, -.10, .10)):
        d, e, O, t, W, L, sw = wing(ang, L, W, z, sw)
        for x in (1, -1): s.loft(turned(O * [x, 1]), bev(.015, .007), 'dff4ff', (x * .055, .0, z), ry(x * yaw), 'w', fn=fn(d, e, L, W, sw, O, x), gloss=.35, op=.3)
    s.part('hub', lambda p: smin(ellipsoid(p, (0, .01, -.335), (.125, .135, .050)), ellipsoid(p, (0, .01, -.36), (.06, .06, .05)), .03), 'ffce3e', hard=False, fine=.020, fn=lambda P, N, c: mixc(c, hx('2e2632'), 1. * (np.abs(np.mod(P[:, 1] / .10 + .25, 1) - .5) < .24))); return s
def blade(at, ang, L, W, z, tip=.18): d = np.array([math.cos(ang), math.sin(ang)]); e = np.array([-d[1], d[0]]); t = np.array([0, .10, .35, .70, 1 - tip * .5, 1.]); w = np.array([.42, .62, .90, 1., .72, .10]) * W; up = np.array(at)[:2] + np.outer(t * L, d); return np.concatenate([up - np.outer(w, e), (up + np.outer(w * .8, e))[::-1]])
@prop
def wings_steam():
    """Riveted copper feathers on a brass arm. The big cogs at the elbows are separate and turn: src/live.gd."""
    s = Twin('wings_steam', .028, 1024, .95, 0); s.feature = 9; arch = curve([(.08, .0, -.33), (.24, .26, -.37), (.48, .54, -.41), (.74, .68, -.43), (.92, .62, -.43)], 31)
    def metal(o, ang, L, W, col, dk, li):
        d = np.array([math.cos(ang), math.sin(ang)]); e = np.array([-d[1], d[0]]); o = np.array(o)[:2]
        def g(P, N, c, x=1): q = (P[:, :2] * [np.sign(P[:, 0].mean()), 1]) - o; a, b = q @ d / L, q @ e / W; c = mixc(c, hx(li), .75 * ss(.16, .06, np.abs(b - .34)) * ss(1., .8, a)); c = mixc(c, hx(dk), .75 * ss(-.1, -.75, b)); c = mixc(c, hx(dk), .7 * ss(.35, .0, a)); c = mixc(c, INK, .9 * ss(.050, .025, np.abs(b)) * (a > .30) * (a < .90)); rv = np.hypot((np.mod(a * 6, 1) - .5) / 6 * L, (np.abs(b) - .52) * W); return mixc(mixc(c, INK, .9 * ss(.024, .018, rv) * (a > .3) * (a < .82)), hx(li), ss(.015, .010, rv) * (a > .3) * (a < .82))
        return g
    for lay, (n, j0, j1, a0, a1, L0, L1, W, z, col, dk, li) in enumerate(((9, 6, 30, -1.66, -.10, .50, .44, .112, .0, 'c8743a', '7a3a20', 'ffc08a'), (7, 5, 28, -1.62, -.12, .32, .27, .092, -.045, 'e0a83e', '8a5a1e', 'fff0b0'))):
        for i in range(n):
            k = i / (n - 1); o = arch[int(j0 + (j1 - j0) * k)]; ang = a0 + (a1 - a0) * k ** 1.15; L = L0 + (L1 - L0) * k + (.16 if lay == 0 else .05) * math.sin(math.pi * k); O = blade(o, ang, L, W, 0); g = metal(o, ang, L, W, col, dk, li)
            for x in (1, -1): s.loft(turned(O * [x, 1]), bev(.011, .005), col, (0, 0, -.395 + z - .0055 * i), None, 'f', fn=g, gloss=.55, op=.3)
    for x in (1, -1):
        s.sheet(tube(arch * [x, 1, 1] + [0, 0, -.045], np.interp(np.linspace(0, 1, 31), [0, .5, 1], [.062, .058, .040]), 10), .010, BR, 'arm', wrap=True, gloss=.95, fn=lambda P, N, c, st: mixc(c, hx('8a5a1e'), .85 * ss(.10, .05, np.abs(np.mod(st[:, 1] * 9, 1) - .5))))
        s.sheet(tube(curve([(x * .10, -.02, -.40), (x * .34, .12, -.47), (x * .56, .42, -.49)], 13), .030, 8), .008, CU, 'pipe', wrap=True, gloss=.95)
        for j, r in ((30, .062), (15, .075)): c = arch[j] * [x, 1, 1] + [0, 0, -.045]; s.part('ball%d%d' % (j, x), lambda p, c=c, r=r: ellipsoid(p, tuple(c), (r, r, r)), CU, gloss=.95, hard=False, fine=.020)
    s.loft(circ(.135, 40), bev(.040, .016), LE, (0, .0, -.345), ry(math.pi), 'hub', fn=lambda P, N, c: mixc(c, hx('e8c890'), .9 * ss(.007, .004, np.abs(np.hypot(P[:, 0], P[:, 1]) - .112)) * (np.mod(np.arctan2(P[:, 1], P[:, 0]) * 6, 1) < .55)))
    s.loft(circ(.082, 32), bev(.024, .010), 'fff3d2', (0, .0, -.395), ry(math.pi), 'dial', gloss=.4, fn=lambda P, N, c: mixc(mixc(mixc(c, INK, .9 * ss(.006, .003, np.abs(np.hypot(P[:, 0], P[:, 1]) - .060)) * 0 + .9 * (np.abs(np.hypot(P[:, 0], P[:, 1]) - .056) < .008) * (np.abs(np.mod(np.arctan2(P[:, 1], P[:, 0]) * 12 / (2 * math.pi), 1) - .5) < .18)), hx('d4303c'), ss(.010, .006, np.abs(P[:, 0] - .6 * P[:, 1])) * (P[:, 1] > -.01) * (P[:, 1] < .048)), hx(BR), 1. * (np.hypot(P[:, 0], P[:, 1]) > .068))); return s
@prop
def wings_cyber():
    s = Twin('wings_cyber', .028, 1024, .95, 0); s.feature = 9; root = np.array([.07, .0, -.33]); el = np.array([.50, .46, -.40]); arch = curve([root, (.24, .30, -.37), el, (.86, .62, -.43)], 25)
    P5 = [((.50, .50), .60, .86, .105), ((.52, .44), .22, .92, .100), ((.44, .34), -.16, .84, .092), ((.32, .22), -.54, .70, .084), ((.20, .10), -.92, .54, .074)]
    def panel(o, ang, L, W, i):
        d = np.array([math.cos(ang), math.sin(ang)]); e = np.array([-d[1], d[0]]); o = np.array(o)
        def g(P, N, c): q = P[:, :2] * [np.sign(P[:, 0].mean()), 1] - o; a, b = q @ d / L, q @ e / W; c = hx('eef2ff') + (hx('9aa8dc') - hx('eef2ff')) * ss(.1, 1., a)[:, None]; c = mixc(c, hx('2b2f55'), ss(.62, .58, np.abs(b + .10)) * ss(.16, .18, a) * ss(.90, .88, a + b * .10)); c = mixc(c, hx('4a52a0'), .9 * (np.abs(np.mod(a * 9 + b * .8, 1) - .5) < .06) * (np.abs(b + .1) < .56) * (a > .18) * (a < .88)); return mixc(c, INK, .85 * ss(.05, .03, np.abs(np.abs(b + .10) - .62)) * (a > .16) * (a < .90))
        return d, e, g
    for i, (o, ang, L, W) in enumerate(P5):
        d, e, g = panel(o, ang, L, W, i); t = np.array([0, .16, .80, 1.]); oo = np.array(o); up = oo + np.outer(t * L, d); O = np.concatenate([up - np.outer(np.array([.35, .95, .88, -.55]) * W, e), (up + np.outer(np.array([.35, .80, .95, .95]) * W, e))[::-1]]); col = ('58f0f0', '6fb8ff', 'a98aff', 'ff7ae0', 'ff6fae')[i]; z = -.40 - .014 * i
        for x in (1, -1):
            s.loft(turned(O * [x, 1]), bev(.016, .006), 'dfe5f6', (0, 0, z), None, 'p', fn=g, gloss=.8, op=.3)
            for zz in (-.022, .022): E = [np.r_[(oo + d * (L * a) - e * (W * b)) * [x, 1], z + zz] for a, b in ((.20, .10), (.55, .10), (.86, .10))]; s.sheet(tube(np.array(E), .020, 6), .006, col, 'neon', wrap=True, glow=1, ink=.4)
            E = [np.r_[(oo + d * (L * a) + e * (W * b)) * [x, 1], z] for a, b in ((.18, .84), (.80, .99), (1.0, .98))]; s.sheet(tube(np.array(E), .017, 6), .005, col, 'rim', wrap=True, glow=1, ink=.6)
    for x in (1, -1):
        s.sheet(tube(arch * [x, 1, 1] + [0, 0, -.06], np.interp(np.linspace(0, 1, 25), [0, .5, 1], [.070, .066, .036]), 10), .010, 'dfe5f6', 'arm', wrap=True, gloss=.95, fn=lambda P, N, c, st: mixc(c, hx('6a74a8'), .9 * ss(.06, .03, np.abs(np.mod(st[:, 1] * 5, 1) - .5)))); c = (el + [0, 0, -.07]) * [x, 1, 1]
        s.loft(circ(.105, 32), bev(.050, .020), 'dfe5f6', tuple(c), ry(math.pi), 'joint', gloss=.95); 
        for zz, f_ in ((-.052, 1), (.052, 0)): s.loft(circ(.060, 28), bev(.012, .006), '58f0f0', tuple(c + [0, 0, zz]), ry(math.pi * f_), 'core', glow=1, ink=.5)
    s.part('hub', lambda p: box(p, (0, .0, -.345), (.105, .150, .042), .038), 'dfe5f6', gloss=.95, hard=False, fine=.020); s.loft(star(4, .085, .030), bev(.016, .008), 'ff7ae0', (0, .0, -.392), ry(math.pi), 'gem', glow=1, ink=.6); return s
@prop
def umbrella():
    """Open, held up behind the shoulders by a little harness: ribs, scallops, a curved handle and a cat's ears on top."""
    s = Twin('umbrella', .036, 1024, .95, .05); s.feature = 9; ax = np.array([0, .10, -1.]); ax /= np.linalg.norm(ax); b0 = np.array([0, -.04, -.30]); X = np.array([1., 0, 0]); Y = np.cross(ax, X); H = 1.42; R = .86; top = b0 + ax * H; at = lambda u, w, h: b0 + np.multiply.outer(u, X) + np.multiply.outer(w, Y) + np.multiply.outer(h, ax)
    s.sheet(tube(np.array([b0 + ax * h for h in np.linspace(.0, H + .02, 13)]), .026, 9), .008, 'a86a3a', 'stick', wrap=True, gloss=.3); n, m = 64, 12; a = -np.arange(n) * 2 * math.pi / n; G = np.zeros((n, m, 3)); q = np.abs(np.mod(a * 8 / (2 * math.pi), 1) - .5) * 2                   # 1 at a rib, 0 between
    for j in range(m): t = j / (m - 1); r = R * t * (1 - .07 * (1 - q) * t); G[:, j] = at(np.cos(a) * r, np.sin(a) * r, H - .50 * t ** 2.1 + .055 * (1 - q) * t ** 3 - .030 * (1 - q) * np.sin(t * math.pi))
    yel, wh = 'ffcf33', 'fffaf0'
    def cloth(P, N, c, st): k = np.mod(np.floor(st[:, 0] * 8), 2); c = np.where((k > .5)[:, None], hx(wh), hx(yel)); e = np.abs(np.mod(st[:, 0] * 8, 1) - .5); c = mixc(c, INK, .85 * ss(.030, .018, (.5 - e) * np.maximum(st[:, 1], .05) * .67)); return mixc(c, hx('e8a51e'), .9 * ss(.014, .008, np.abs(st[:, 1] - .93)) * (np.mod(st[:, 0] * 110, 1) < .6))
    s.sheet(G, .024, yel, 'canopy', wrap=True, fn=cloth, gloss=.35)
    for i in range(8): an = 2 * math.pi * i / 8; e = at(math.cos(an) * R * 1.0, math.sin(an) * R * 1.0, H - .50); s.part('tip%d' % i, lambda p, e=e: ellipsoid(p, tuple(e), (.034, .034, .034)), 'a86a3a', hard=False, fine=.018)
    s.part('knob', lambda p: capsule(p, top, top + ax * .11, .040, .026), 'a86a3a', hard=False, fine=.018)
    s.part('clasp', lambda p: box(p, (0, -.04, -.295), (.17, .12, .040), .036), 'a86a3a', hard=False, gloss=.2, fn=lambda P, N, c: mixc(c, hx('f0cf96'), .9 * ss(.008, .005, np.abs(np.maximum(np.abs(P[:, 0]) - .14, np.abs(P[:, 1] + .04) - .09))) * (np.mod((P[:, 0] + P[:, 1]) / .04, 1) < .55))); return s
