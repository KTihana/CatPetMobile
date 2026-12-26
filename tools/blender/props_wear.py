"""Things for the head. Units: the cat's head size = 1, origin in the middle of the head, face towards +z."""
from prop import *
import cat_shape as C
from cat_shape import STAGES
P_ = {}
def prop(f): P_[f.__name__] = f; return f
def _head(p, grow=0.0, ears=True, tufts=True):
    """The biggest head any cat has, in head units, swollen by grow."""
    q = np.stack([p[..., 2], p[..., 0], p[..., 1]], -1).astype(F); S = dict(STAGES['teen']); h = S['head']; w = q * h; S0 = dict(S); H = v(0, 0, 0); D = C.head_dims(S); d = ellipsoid(w, H, (D['x'], D['y'], D['z']))
    for s in (1, -1): d = smin(d, ellipsoid(w, v(.16 * h, s * .47 * h, -.32 * h), (.50 * h, .50 * h, .44 * h)), .12)
    d = smin(d, ellipsoid(w, v(.76 * h, 0, -.33 * h), (.22 * h, .31 * h, .19 * h)), .10)
    if tufts:
        for s in (1, -1):
            for yy, zz, ln in [(.96, -.26, .20), (.90, -.62, .24)]: a = np.array([-.02 * h, s * yy * h * .86, zz * h]); d = smin(d, capsule(w, a, a + np.array([-.10 * h, s * ln * h, -ln * .62 * h]), .20 * h, .085 * h), .10)
    d = d / h - grow
    return d
def _ears(p, grow=0.0, stage='teen'):
    q = np.stack([p[..., 2], p[..., 0], p[..., 1]], -1).astype(F); S = STAGES[stage]; h = S['head']; e = [C.ear(q * h, S, np.zeros(3), s, 'std')[0] / h for s in (1, -1)]; return np.minimum(*e) - grow
def _cast(f, o, d, r0=0.2, r1=2.6):
    """How far from o along each d until f turns positive."""
    lo, hi = np.full(len(d), r0), np.full(len(d), r1)
    for _ in range(26): m = (lo + hi) / 2; i = f((o + d * m[:, None]).astype(F)) < 0; lo = np.where(i, m, lo); hi = np.where(i, hi, m)
    return o + d * lo[:, None]
def earholes():
    """Where the cat's own ears come up through a hat: base, up, across, forward for each ear, in game space."""
    S = STAGES['teen']; g = lambda q: np.array([q[1], q[2], q[0]], float); o = []
    for s in (1, -1): i = C.ear(np.zeros((1, 3), F), S, np.zeros(3), s, 'std')[2]; o.append((g(i['base']) / S['head'], g(i['U']), g(i['A']), g(i['T'])))
    return o
RA, RT = .555, .315                                               # half width and half depth of an ear opening
def earcut(p, g=0.0):
    d = None
    for b, U, A, T in earholes(): q = p - b.astype(F); a, t, u = q @ A.astype(F), q @ T.astype(F), q @ U.astype(F); e = (np.sqrt((a / (RA + g)) ** 2 + (t / (RT + g)) ** 2) - 1) * RT; e = np.maximum(e, -u - .30); d = e if d is None else np.minimum(d, e)
    return d
def earslot(p):
    """A close opening that narrows with the ear: for soft hats that climb up around it."""
    L = STAGES['teen']['ear'] / STAGES['teen']['head']; d = None
    for b, U, A, T in earholes(): q = p - b.astype(F); a, t, u = q @ A.astype(F), q @ T.astype(F), q @ U.astype(F); k = np.clip(1 - np.maximum(u, 0) / (L * 1.12), .02, 1); e = np.maximum((np.sqrt((a / (.53 * k)) ** 2 + (t / (.26 * k + .03)) ** 2) - 1) * .26 * k, np.maximum(-u - .30, u - L * 1.02)); d = e if d is None else np.minimum(d, e)
    return d
def earrims(s, f, col='23202c', r=.036):
    """A rubber ring round each opening."""
    for i, (b, U, A, T) in enumerate(earholes()):
        t = np.linspace(0, 2 * math.pi, 49); o = b + np.outer(np.cos(t) * RA, A) + np.outer(np.sin(t) * RT, T) - U * .55; P = _cast(f, o, np.tile(U, (49, 1)), 0, 2.2); s.sheet(tube(P, r, 8), .010, col, 'ear%d' % i, wrap=True, gloss=.35)
def helmet(id, livery, visor):
    s = Prop(id, .050, 1024, .9, 0); s.feature = .6
    def shell(p):
        d = smin(ellipsoid(p, (0, .03, -.04), (1.27, 1.12, 1.21)), ellipsoid(p, (0, -.34, -.02), (1.24, .84, 1.16)), .30); d = smin(d, ellipsoid(p, (0, -.50, .60), (.66, .36, .54)), .20); return smax(d, -(p[..., 1] + .97), .07)
    PY, PW, PH = -.05, 1.00, .43
    def port(p): a, b = np.abs(p[..., 0]) / PW, np.abs(p[..., 1] - PY) / PH; return np.maximum(((a ** 4 + b ** 4) ** .25 - 1) * PH, .10 - p[..., 2])
    s.part('shell', shell, 'ffffff', fn=livery, gloss=.55, hard=False)
    s.cut(port, .02); s.cut(earcut, .02); s.cut(lambda p: ellipsoid(p, (0, -.10, -.02), (1.15, 1.00, 1.10)), .02); s.cut(lambda p: cylinder(p, (0, -.95, -.02), .98, .35, .03, 1), .02)
    t = np.linspace(0, 2 * math.pi, 73)[:-1]; ce = lambda x: np.sign(x) * np.abs(x) ** .5; o = np.stack([PW * .995 * ce(np.cos(t)), PY + PH * .995 * ce(np.sin(t)), np.zeros(72)], 1); rim = _cast(shell, o, np.tile([0, 0, 1.], (72, 1)), 0.0); rim = np.concatenate([rim, rim[:1]]); s.sheet(tube(rim, .040, 8), .012, '23202c', 'lip', wrap=True, gloss=.5); earrims(s, shell)
    az, el = np.linspace(-1.42, 1.42, 41), np.linspace(.40, .86, 11); A, E = np.meshgrid(az, el, indexing='ij'); d = np.stack([np.sin(A) * np.cos(E), np.sin(E) * (1 - .35 * np.abs(A / 1.42) ** 3), np.cos(A) * np.cos(E)], -1).reshape(-1, 3); d /= np.linalg.norm(d, axis=1)[:, None]
    G = _cast(lambda p: np.minimum(shell(p) - .055, _head(p, .20, tufts=False)), np.zeros(3), d).reshape(41, 11, 3)
    def glass(P, N, c, st): c = mixc(c, c * .55, ss(.0, .9, st[:, 1])); c = mixc(c, hx('ffffff'), .85 * ss(.020, .014, np.abs(st[:, 0] - .30 + .06 * st[:, 1])) + .55 * ss(.008, .004, np.abs(st[:, 0] - .345 + .06 * st[:, 1]))); return mixc(c, INK, ss(.045, .03, np.minimum(np.minimum(st[:, 1], 1 - st[:, 1]) * .5, np.minimum(st[:, 0], 1 - st[:, 0]) * 2)))
    s.sheet(G, .035, visor, 'visor', fn=glass, gloss=.8)
    for x in (1, -1): s.loft(circ(.100, 24), bev(.085, .03), 'c9cedb', (x * 1.215, .28, .22), ry(x * math.pi / 2), 'bolt%d' % x, gloss=.9, fn=lambda P, N, c: mixc(c, INK, ss(.016, .010, np.abs(P[:, 1])) * (np.abs(P[:, 0]) < .055) * (N[:, 2] > .7)))
    for i in (-1, 0, 1): s.part('vent%d' % i, lambda p, i=i: box(p, (i * .20, -.70, 1.09), (.065, .034, .07), .025), '23202c', hard=False)
    t = np.linspace(0, 2 * math.pi, 73); o = np.stack([0 * t, np.full(73, -.80), 0 * t], 1); lo = _cast(shell, o, np.stack([np.sin(t), 0 * t, np.cos(t)], 1), .3)
    s.sheet(tube(lo - [0, .055, 0], .050, 8), .012, '23202c', 'hem', wrap=True, gloss=.35)                                        # rubber edge round the neck
    return s
def number(P, txt, at, h, w=.22):
    """Crisp racing digits drawn from strokes, on both sides of the helmet. Returns ink depth: >0 inside."""
    G = {'1': [[(.15, .75), (.5, 1), (.5, 0)]], '2': [[(.05, .75), (.25, 1), (.75, 1), (.95, .72), (.05, 0), (1, 0)]], '6': [[(.85, .95), (.35, .75), (.08, .35), (.3, 0), (.7, 0), (.92, .28), (.7, .52), (.3, .5), (.08, .3)]]}; m = np.zeros(len(P))
    for side in (1, -1):
        u = (P[:, 2] - at[2]) * -side; y = P[:, 1] - at[1]; W = .62 * h; x0 = -len(txt) * W * .62
        for i, ch in enumerate(txt):
            for st in G[ch]:
                for a, b in zip(st[:-1], st[1:]):
                    a_, b_ = np.array([x0 + i * W * 1.32 + a[0] * W, (a[1] - .5) * h]), np.array([x0 + i * W * 1.32 + b[0] * W, (b[1] - .5) * h]); e = b_ - a_; t = np.clip(((u - a_[0]) * e[0] + (y - a_[1]) * e[1]) / (e @ e), 0, 1); d = np.hypot(u - a_[0] - e[0] * t, y - a_[1] - e[1] * t); m = np.maximum(m, ss(w * h * .5 + .008, w * h * .5 - .008, d) * (P[:, 0] * side > .3))
    return m
def _b(x, w, e=.008): return ss(w + e, w - e, np.abs(x))
@prop
def helm_senna():
    def L(P, N, c):
        c = np.tile(hx('ffd21f'), (len(P), 1)); y = P[:, 1] + .10 * P[:, 2]; c = mixc(c, hx('0f7a43'), _b(y - .42, .115)); c = mixc(c, hx('16306e'), _b(y + .58, .115)); c = mixc(c, hx('fff6d8'), np.maximum(_b(y - .42, .150) - _b(y - .42, .128), _b(y + .58, .150) - _b(y + .58, .128))); return mixc(c, hx('16306e'), number(P, '12', (0, -.12, -.36), .36))
    return helmet('helm_senna', L, '2b2838')
def _stripe(P, y0, slope=.10): return P[:, 1] + slope * P[:, 2] - y0
@prop
def helm_schumi():
    def L(P, N, c):
        c = np.tile(hx('d8202a'), (len(P), 1)); w = P[:, 1] + .20 * np.sin(P[:, 2] * 2.2) + .52
        for i, k in enumerate(('17151d', 'd8202a', 'f6c52c')): c = mixc(c, hx(k), _b(w - .115 + i * .115, .0575))
        c = mixc(c, hx('fff8ec'), _b(w - .195, .012)); c = mixc(c, hx('fff8ec'), _b(w + .195, .012)); top = ss(.98, 1.0, P[:, 1]); a = np.zeros(len(P))
        for q in range(7): x, z = .30 * math.sin(q * .9), -.20 - .62 * q / 6 + .1; u, v_ = P[:, 0] - (q - 3) * .20, P[:, 2] + .62 + .05 * abs(q - 3); an = np.arctan2(u, v_); a = np.maximum(a, ss(1.05, .95, np.hypot(u, v_) / (.060 + .028 * np.cos(an * 5))) * (P[:, 1] > .5))
        c = mixc(c, hx('fff3d6'), a); return mixc(c, hx('ffffff'), number(P, '1', (0, .13, -.42), .36))
    return helmet('helm_schumi', L, '23202c')
@prop
def helm_max():
    def L(P, N, c):
        c = np.tile(hx('f6f4ee'), (len(P), 1)); y = P[:, 1]; z = P[:, 2]; c = mixc(c, hx('18244f'), ss(-.004, .004, -(y + .42 + .10 * z))); zig = np.abs(np.mod(z * 1.6 + 5, 1) - .5) * .56; h = y - zig + .12
        c = mixc(c, hx('18244f'), _b(h - .02, .150)); c = mixc(c, hx('f0502a'), _b(h - .02, .105)); c = mixc(c, hx('ff9a3a'), _b(h - .05, .026)); top = y - .16 * np.abs(P[:, 0])
        c = mixc(c, hx('18244f'), ss(.80, .81, top) * (z < .35)); x = P[:, 0]; zz = z + .42; m = np.arctan2(x, zz); rr = np.hypot(x, zz); mane = ss(1.03, .97, rr / (.25 + .045 * np.cos(m * 11))) * (y > .5); c = mixc(c, hx('d9a43a'), mane); f = ss(1.04, .96, np.hypot(x / .150, zz / .155)) * (y > .5); c = mixc(c, hx('f7d27a'), f)
        for ex in (1, -1): c = mixc(c, INK, ss(1.1, .9, np.hypot((x - ex * .055) / .020, (zz - .03) / .026)) * (y > .5))
        c = mixc(c, INK, ss(1.1, .9, np.hypot(x / .030, (zz - .095) / .020)) * (y > .5))
        for i, k in enumerate(('c8202f', 'ffffff', '21468b')): c = mixc(c, hx(k), _b(y + .75 + i * .052, .026))
        return mixc(c, hx('18244f'), number(P, '1', (0, .42, -.62), .30))
    return helmet('helm_max', L, 'e8702a')
@prop
def helm_kimi():
    def L(P, N, c):
        c = np.tile(hx('16346e'), (len(P), 1)); y, z = P[:, 1], P[:, 2]; w = y - .34 * z; c = mixc(c, hx('f4f6f6'), ss(.40, .41, w)); c = mixc(c, hx('35c6d8'), _b(w - .33, .070)); c = mixc(c, hx('b6e83a'), _b(w - .19, .045)); c = mixc(c, hx('b6e83a'), _b(w - .10, .012)); c = mixc(c, hx('0d2148'), ss(-.55, -.56, y + .1 * z))
        for i, k in enumerate(('1f8f4d', 'ffffff', 'd0312f')): c = mixc(c, hx(k), _b(y + .1 * z + .60 + i * .056, .028))
        return mixc(c, hx('ffffff'), number(P, '12', (0, -.17, -.34), .32))
    return helmet('helm_kimi', L, '20243a')
@prop
def helm_charles():
    def L(P, N, c):
        c = np.tile(hx('c81f2c'), (len(P), 1)); y, z = P[:, 1], P[:, 2]; band = _b(y + .52 + .08 * z, .125); d = np.mod((z * np.sign(P[:, 0]) + y * .9) / .20, 1); c = mixc(c, hx('fbf7f0'), band); c = mixc(c, hx('e23a44'), band * ss(.52, .48, np.abs(d - .5) * 2)); c = mixc(c, INK, np.maximum(_b(y + .52 + .08 * z - .130, .007), _b(y + .52 + .08 * z + .130, .007)))
        w = y - .20 * z; c = mixc(c, hx('fbf7f0'), ss(.62, .63, w)); c = mixc(c, hx('7c1420'), _b(w - .60, .035)); c = mixc(c, hx('c81f2c'), _b(P[:, 0], .16) * ss(.62, .63, w)); return mixc(c, hx('fbf7f0'), number(P, '16', (0, .05, -.36), .34))
    return helmet('helm_charles', L, '9c2a34')

# ==================================================================== hats, clips, glasses
def tilt(p, y0, k): return p[..., 1] - y0 - k * p[..., 2]                     # above a slanted plane: >0 above
def hatshell(s, col, grow, y0, k, fn=None, name='shell', extra=None, holes=True, **kw):
    """Cloth over the top of the head, open below, with room for both ears."""
    f = lambda p: _head(p, grow, tufts=False)
    def g(p):
        d = f(p)
        if extra: d = extra(p, d)
        return smax(d, -tilt(p, y0, k), .03)
    s.part(name, g, col, fn=fn, hard=False, **kw)
    if holes: s.cut(earslot if holes == 'slot' else earcut, .015 if holes == 'slot' else .03)
    s.cut(lambda p: _head(p, .015, tufts=False), .02); return f
def ringpts(f, y0, k, n=61, r1=2.4):
    """Points round the head where the slanted plane meets a shell."""
    t = np.linspace(0, 2 * math.pi, n); o = np.zeros((n, 3)); o[:, 1] = y0; d = np.stack([np.sin(t), k * np.cos(t), np.cos(t)], 1); return _cast(f, o, d, .2, r1)
def softrims(s, f, col, r=.045): earrims(s, f, col, r)
def slotrims(s, f, col, r=.030):
    """A rolled edge along the narrowing ear openings that earslot cuts. f: the whole outer shape of the hat."""
    L = STAGES['teen']['ear'] / STAGES['teen']['head']; us = np.linspace(-.28, L * 1.0, 260); th = np.linspace(0, 2 * math.pi, 97)[:-1]
    for i, (b, U, A, T) in enumerate(earholes()):
        k = np.clip(1 - np.maximum(us, 0) / (L * 1.12), .02, 1); P = b + np.cos(th)[:, None, None] * (.53 * k)[None, :, None] * A + np.sin(th)[:, None, None] * (.26 * k + .03)[None, :, None] * T + us[None, :, None] * U
        ins = f(P.reshape(-1, 3).astype(F)).reshape(P.shape[:2]) < 0; j = np.where(ins.any(1), ins.shape[1] - 1 - ins[:, ::-1].argmax(1), 0); Q = P[np.arange(len(th)), j]
        for _ in range(4): Q = (np.roll(Q, 1, 0) + 2 * Q + np.roll(Q, -1, 0)) / 4
        s.sheet(tube(np.concatenate([Q, Q[:1]]), r, 8), .010, col, 'ear%d' % i, wrap=True)
def onfur(c, U, A, T, r):
    """Moves c along T until a flat thing of size r lies on the front of the ear."""
    f = lambda p: np.minimum(_ears(p), _head(p, 0, tufts=False)); t = np.linspace(-.7, .7, 281); o = []
    for a, u in ((0, 0), (.6, 0), (-.6, 0), (0, .6), (0, -.6)):
        d = f((c + A * a * r + U * u * r + T * t[:, None]).astype(F)) < 0
        if d.any(): o.append(t[d].max())
    return c + T * (.5 * max(o) + .5 * float(np.mean(o)))
def earedge(b, U, E, T, u):
    """The outer edge of an ear at height u: the point on it, and how far the ear reaches back and forth just inside."""
    a = np.linspace(0, 1.0, 201); t = np.linspace(-.5, .5, 101); P = b + U * u + E * a[:, None, None] + T * t[None, :, None]; d = _ears(P.reshape(-1, 3).astype(F)).reshape(201, 101) < 0; i = np.flatnonzero(d.any(1)).max(); m = t[d[max(i - 10, 0)]]
    return b + U * u + E * a[i] + T * (m.min() + m.max()) / 2, (m.max() - m.min()) / 2
def fluff(p, d, a=.022, q=16): return d - a * np.sin(p[..., 0] * q + 2 * np.sin(p[..., 1] * q * .7)) * np.sin(p[..., 1] * q + 1.3) * np.sin(p[..., 2] * q + .7)
def knitpaint(cell=.075, dark=.62):
    def g(P, N, c):
        a = np.arctan2(P[:, 0], P[:, 2]); u = a * 1.05 / cell; fr = np.abs(u - np.floor(u) - .5) * 2; r = P[:, 1] / cell + .5 * fr; e = np.abs(r - np.floor(r) - .5) * 2; m = ss(.72, .96, e) * .42 + ss(.86, 1, fr) * .42; return c * (1 - m[:, None] * np.array([.75, .9, .7]) * (dark / .62))
    return g
def ribpaint(n=46):
    def g(P, N, c): a = np.arctan2(P[:, 0], P[:, 2]); q = np.abs(np.mod(a * n / (2 * math.pi), 1) - .5) * 2; return c * (1 - .42 * ss(.55, .95, q))[:, None]
    return g
@prop
def santa():
    s = Prop('santa', .0405, 1024, .9, .05); red = 'd42a36'
    path = curve([(0, .78, -.05), (.02, 1.18, -.10), (.16, 1.52, -.16), (.44, 1.72, -.18), (.74, 1.66, -.12), (.94, 1.42, -.04)], 19); rad = np.interp(np.linspace(0, 1, 19), [0, .3, .6, 1], [.72, .47, .27, .115])
    fold = lambda P, N, c: mixc(c, hx('9c1826'), .55 * ss(.80, .97, np.sin(P[:, 1] * 17 + P[:, 0] * 9 + 2 * np.sin(P[:, 2] * 4))) * (P[:, 1] > 1.0))
    f = hatshell(s, red, .085, .40, -.10, fn=fold, holes='slot', extra=lambda p, d: smin(d, chain(p, path, rad, .10), .22)); slotrims(s, lambda p: smin(f(p), chain(p, path, rad, .10), .22), 'a81f2b')
    R = ringpts(f, .42, -.10); s.part('trim', lambda p: fluff(p, chain(p, R[::3], [.125] * 21, .02)), 'fbf6ee', k=.02, hard=False, flow=(0, 1, .4), fn=lambda P, N, c: mixc(c, hx('cfd3e6'), .55 * ss(.6, .95, np.sin(P[:, 0] * 31 + 3 * np.sin(P[:, 1] * 27)) * np.sin(P[:, 2] * 29 + P[:, 1] * 11))))
    s.part('pom', lambda p: fluff(p, ellipsoid(p, tuple(path[-1] + [.03, -.10, .02]), (.205, .205, .205)), .03, 19), 'fbf6ee', k=.01, hard=False, fn=lambda P, N, c: mixc(c, hx('cfd3e6'), .5 * (np.sin(P[:, 0] * 37) * np.sin(P[:, 1] * 41) > .5)))
    return s
def _beanie(id, col, cuff, y0, slouch, tag):
    s = Prop(id, .040, 1024, .9, 0); s.feature = 9
    ex = (lambda p, d: smin(d, ellipsoid(p, (0, .92, -.42), (.80, .40, .66)), .30)) if slouch else (lambda p, d: smin(d, ellipsoid(p, (0, .84, -.02), (.72, .26, .66)), .20))
    f = hatshell(s, col, .080, y0, -.10, fn=knitpaint(), extra=ex)
    R = ringpts(f, y0 + .03, -.10); G = np.zeros((61, 7, 3)); up = np.array([0, 1, 0])
    for j, h in enumerate(np.linspace(-.13, .13, 7)): q = R + up * h; n = q * [1, 0, 1]; n /= np.linalg.norm(n, axis=1)[:, None]; G[:, j] = q + n * (.055 + .030 * math.cos(h / .13 * 1.4))
    s.sheet(G, .060, cuff, 'cuff', fn=lambda P, N, c, st: c * (1 - .45 * ss(.55, .95, np.abs(np.mod(st[:, 0] * 52, 1) - .5) * 2))[:, None], wrap=False); softrims(s, lambda p: ex(p, f(p)), cuff, .050)
    if tag: q = R[0]; s.loft(rrect(.115, .075, .015, 2), bev(.014, .006), tag, tuple(q + [0, .0, .125]), rx(-.10), 'tag', fn=lambda P, N, c: mixc(c, INK, star2_(P[:, 0], P[:, 1], .055)))
    return s
def star2_(u, v_, r, n=5, k=.42, e=.06): an = np.arctan2(u, v_); rr = np.hypot(u, v_); m = np.pi / n; q = np.abs(np.mod(an, 2 * m) - m) / m; return ss(1 + e, 1 - e, rr / (r * (k + (1 - k) * q ** 1.6) + 1e-9))
@prop
def beanie(): return _beanie('beanie', 'd99a2b', 'c2811d', .52, False, 'fbf0d8')
@prop
def beanie_black(): return _beanie('beanie_black', '2c2833', '3a3543', .46, True, None)
@prop
def beret():
    s = Prop('beret', .042, 1024, .9, .05); f0 = lambda p: _head(p, .055, tufts=False); R_ = rz(-.16) @ rx(-.10)
    def top(p): d = ellipsoid(p, (.08, .92, -.10), (1.03, .32, .98), R_); return d
    s.part('felt', top, 'f0b4c0', hard=False, fn=lambda P, N, c: mixc(c, hx('d98a9c'), .5 * ss(.86, .98, np.sin(np.arctan2(P[:, 0] - .1, P[:, 2] + .1) * 9)) * ss(.2, .8, np.hypot(P[:, 0] - .1, P[:, 2] + .1))), flow=lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1))
    s.part('neckb', lambda p: smax(smax(_head(p, .085, tufts=False), -tilt(p, .60, -.08), .03), p[..., 1] - 1.0, .03), 'd98a9c', k=.09, hard=False); s.cut(earcut, .03); s.cut(lambda p: _head(p, .015, tufts=False), .02)
    s.sheet(tube(ringpts(lambda p: _head(p, .060, tufts=False), .60, -.08), .050, 8), .012, 'c97a90', 'roll', wrap=True)                  # a rolled edge that sits on the fur
    s.part('stalk', lambda p: capsule(p, (.08, 1.17, -.12), (.11, 1.34, -.15), .035, .025), 'd98a9c', hard=False, fine=.022)
    satinbow(s, (.62, .86, .66), .24, 'fff3e6', 'e8cdb8', ry(.65) @ rz(-.25)); return s
def satinbow(s, c, w, col, dark, R=None, tails=True, fine=.022, name='bow'):
    """Two loops, a knot and two tails; w is the half width."""
    R = np.eye(3) if R is None else R; c = np.array(c, float); L = lambda p: (p - c.astype(F)) @ R.astype(F) / w
    fold = lambda P, N, q: (lambda l: mixc(q, hx(dark), .75 * ss(.70, .95, np.sin(l[:, 1] / (np.abs(l[:, 0]) + .25) * 9)) * (np.abs(l[:, 0]) > .15) + .0))(((P - c) @ R) / w)
    for x in (1, -1):
        def loop(p, x=x):
            q = L(p); a = q[..., 0] * x; t = np.clip(a, 0, 1.05); h = .12 + .42 * np.sin(np.clip(t / 1.05, 0, 1) * math.pi * .82) ** .9; th = .10 + .20 * np.sin(np.clip(t / 1.05, 0, 1) * math.pi * .9); d = (np.sqrt((q[..., 1] / h) ** 2 + ((q[..., 2]) / th) ** 2) - 1) * np.minimum(h, th); return smax(np.maximum(d, -a), a - 1.02, .12) * w
        s.part(f'{name}l{x}', loop, col, fn=fold, gloss=.35, hard=False, fine=fine, k=.006)
        if tails: s.part(f'{name}t{x}', lambda p, x=x: (lambda q: box(q, (x * .30, -.62, -.04), (.17, .50, .045), .03, rz(x * .36)) * w)(L(p)), col, fn=fold, gloss=.35, hard=False, fine=fine, k=.006)
    s.part(name + 'k', lambda p: ellipsoid(L(p), (0, 0, .06), (.18, .22, .20)) * w, dark, gloss=.35, hard=False, fine=fine, k=.006)
@prop
def cap():
    s = Prop('cap', .040, 1024, .9, .05); a, b = '2f3b4c', 'e2683c'; pan = lambda P, N, c: mixc(c, INK, .8 * ss(.030, .012, np.abs(np.sin(np.arctan2(P[:, 0], P[:, 2] + .02) * 3)) * np.hypot(P[:, 0], P[:, 2])))
    def shape(p): d = np.minimum(_head(p, .085, tufts=False), 9); return smin(d, ellipsoid(p, (0, .74, -.02), (.90, .36, .84)), .18)
    s.part('crown', lambda p: smax(shape(p), -tilt(p, .46, .02), .03), a, fn=pan, hard=False); s.cut(earcut, .03); s.cut(lambda p: _head(p, .015, tufts=False), .02)
    s.cut(lambda p: ellipsoid(p, (0, .52, 1.0), (.34, .27, .5)), .02)                                                         # the gap above the strap, worn at the front
    s.sheet(tube(ringpts(lambda p: shape(p) + .02, .47, .02), .030, 8), .010, '263040', 'hem', wrap=True)
    R = ringpts(shape, .50, .02); fr = R[np.abs(np.arctan2(R[:, 0], R[:, 2])) < .55]; fr = fr[np.argsort(fr[:, 0])]; s.sheet(tube(fr + [0, .01, .0], .050, 8), .012, b, 'strap', wrap=True)
    m, n = 25, 9; G = np.zeros((m, n, 3))
    for i in range(m):
        t = (i / (m - 1) - .5) * 1.95; base = _cast(shape, np.array([[0, .50, 0.]]), np.array([[math.sin(t), -.02, -math.cos(t)]]), .2)[0]
        for j in range(n): k = j / (n - 1); G[i, j] = base * [.985, 1, .985] + np.array([math.sin(t) * .10, -.10 * (1 - (t / .975) ** 2) - .06 * k, -.62 * (math.cos(t * .92) ** .8)]) * k + [0, -.01, 0]
    s.sheet(G, .050, b, 'bill', fn=lambda P, N, c, st: mixc(c, hx('fbe0c8'), .7 * ss(.012, .006, np.abs(np.mod(st[:, 1] * 5, 1) - .5) * .2) * ss(.02, .06, st[:, 0]) * ss(.98, .94, st[:, 0])))
    s.part('button', lambda p: ellipsoid(p, (0, 1.115, -.02), (.075, .045, .075)), b, hard=False, fine=.022)
    back = _cast(shape, np.array([[0, .72, 0.]]), np.array([[0, .10, -1.]]), .2)[0]; s.loft([(x * .19, y * .19) for x, y in circ(1, 28)], bev(.022, .010), 'fbf0d8', tuple(back + [0, 0, -.012]), ry(math.pi) @ rx(.30), 'badge', fn=lambda P, N, c: mixc(mixc(c, INK, ss(.010, .005, np.abs(np.hypot(P[:, 0], P[:, 1]) - .165))), hx('3f8f9a'), star2_(P[:, 0], P[:, 1], .135)))
    return s
@prop
def horns():
    s = Prop('horns', .024, 1024, .9, .03); s.feature = 9
    for x in (1, -1):
        P = curve([(x * .20, .74, .42), (x * .235, .94, .50), (x * .33, 1.14, .50), (x * .36, 1.36, .40), (x * .26, 1.54, .30)], 27); r = np.linspace(1, 0, 27) ** .75 * .118 + .010; G = tube(P, r * (1 + .05 * np.sin(np.arange(27) * 1.9)), 16)
        s.sheet(G, .012, 'b3202f', 'horn%d' % x, wrap=True, gloss=.6, fn=lambda P, N, c, st: mixc(mixc(mixc(c, hx('3a0c18'), ss(.45, 1.0, st[:, 1])), hx('5a1020'), .8 * ss(.28, .08, np.abs(np.mod(st[:, 1] * 9, 1) - .5)) * ss(.75, .5, st[:, 1])), hx('ff8a7a'), .75 * ss(.045, .02, np.abs(st[:, 0] - .56)) * ss(.02, .1, st[:, 1]) * ss(.8, .6, st[:, 1])))
        base = _cast(lambda p: _head(p, .0, tufts=False), np.array([[x * .20, .2, .30]]), np.array([[0, 1., .16]]), .1)[0]; s.part('ring%d' % x, lambda p, base=base, x=x: (lambda q: smax(np.abs(np.hypot(q[..., 0], q[..., 2]) - .115) - .045, np.abs(q[..., 1]) - .035, .03))((p - base.astype(F)) @ rx(.45).astype(F)), '2a2430', gloss=.5, hard=False)
    return s
@prop
def halo():
    s = Prop('halo', .030, 512, .75, 0); s.feature = 9; t = np.linspace(0, 2 * math.pi, 73)[:-1]; pts = np.stack([.56 * np.cos(t), 1.62 + .05 * np.sin(t), .56 * np.sin(t) - .02], 1); G = np.zeros((10, 72, 3))
    for i in range(10): a = 2 * math.pi * i / 10; rr = .56 + .082 * math.cos(a); G[i] = np.stack([rr * np.cos(t), 1.62 + .05 * np.sin(t) + .062 * math.sin(a), rr * np.sin(t) - .02], 1)
    G = np.concatenate([G, G[:, :1]], 1); s.sheet(G, .012, 'ffd24a', 'ring', wrap=True, glow=1, fn=lambda P, N, c, st: mixc(mixc(c, hx('fff6c8'), ss(.12, .02, np.abs(st[:, 0] - .28))), hx('e09a1e'), .8 * ss(.12, .04, np.abs(st[:, 0] - .80)))); return s
def headband(s, col, w=.075, z=.34, dark=None, gloss=.4):
    """A band over the top, in front of the ears."""
    f = lambda p: _head(p, .012, tufts=False); a = np.linspace(-1.62, 1.62, 45); d = np.stack([np.sin(a), np.cos(a), 0 * a], 1); G = np.zeros((45, 5, 3))
    for j, k in enumerate(np.linspace(-1, 1, 5)): G[:, j] = _cast(f, np.tile([0, -.05, z + k * w], (45, 1)), d, .2) + d * .018 * (1 - k * k)
    s.sheet(G, .035, col, 'band', gloss=gloss, fn=lambda P, N, c, st: mixc(c, hx(dark or col), .8 * ss(.36, .44, np.abs(st[:, 1] - .5)))); return G[22, 2]
@prop
def bow_head():
    s = Prop('bow_head', .034, 1024, .9, .03); top = headband(s, 'f5a3b4', dark='d97488'); satinbow(s, tuple(top + [0, .20, .05]), .56, 'f7b2c0', 'd9708a', rx(-.12), fine=.030); return s
def onears(sides=(1, -1), up=.36, fr=.30, out=.0):
    """Places on the front rim of each ear, with a frame facing forwards."""
    o = []
    for i, (b, U, A, T) in enumerate(earholes()):
        x = 1 if b[0] > 0 else -1
        if x in sides: o.append((x, b + U * up + T * fr + A * (out * x if A[0] > 0 else -out * x), U, A, T))
    return o
@prop
def clips_star():
    s = Prop('clips_star', .030, 512, .8, .02); fr = lambda U, T: np.stack([np.cross(U, T), U, T], 1)
    for x, c, U, A, T in onears(up=.14, fr=0, out=.22): s.loft(star(5, .175, .088), bev(.030, .020), 'c9d6ff', tuple(onfur(c, U, A, T, .175)), fr(U, T), 'st', gloss=.9, fn=lambda P, N, q: mixc(mixc(q, hx('ff9fdc'), ss(-.10, .12, P[:, 0] + P[:, 1])), hx('ffffff'), .8 * ss(.012, .006, np.abs(P[:, 0] - .3 * P[:, 1] + .03))))
    for x, c, U, A, T in onears((1,), up=.46, fr=0, out=.06): s.loft(star(4, .13, .048), bev(.026, .014), 'fff0a8', tuple(onfur(c, U, A, T, .13)), fr(U, T), 'st2', gloss=.9)
    return s
@prop
def ear_cuffs():
    """Silver cuffs on the ear edge and a safety pin through one ear."""
    s = Prop('ear_cuffs', .024, 512, .8, 0); sv = 'd3d8e4'; fr = lambda U, T: np.stack([np.cross(U, T), U, T], 1)
    for i, (b, U, A, T) in enumerate(earholes()):
        x = 1 if b[0] > 0 else -1; E = A * (1 if A[0] * x > 0 else -1); L = STAGES['teen']['ear'] / STAGES['teen']['head']
        for j, k in enumerate((.36, .50) if x > 0 else (.66,)):                                              # hoops that wrap the outer edge
            c, th_ = earedge(b, U, E, T, L * k); c = c - E * .030; ax = U * .93 - E * .37; ax /= np.linalg.norm(ax); u, w = np.cross(ax, T), T; u /= np.linalg.norm(u); w = np.cross(u, ax); t = np.linspace(0, 2 * math.pi, 33); P = c + np.outer(np.cos(t) * .062, u) + np.outer(np.sin(t) * (th_ + .030), w); s.sheet(tube(P, .022, 8), .008, sv, 'cuff%d%d' % (i, j), wrap=True, gloss=.95)
        if x < 0:
            S = STAGES['teen']; ear = lambda p: C.ear((p[:, [2, 0, 1]] * S['head']).astype(F), S, np.zeros(3), -1, 'std')[0]
            z_ = .62; c = earedge(b, U, E, T, L * .34)[0] - E * .15; ax = E * .96 + U * .28; v = U * .96 - E * .28                       # it lies across the edge, the clasp outside
            def top(q, w=.45): t = np.linspace(-w, w, 181); d = ear(q + T * t[:, None]); return t[d < 0].max() if (d < 0).any() else -w
            e = np.linspace(-.26, .34, 25) * z_; tilt = np.linspace(0, -.16, 25) * z_; lift = max(top(c + ax * a_ + v * .07 * z_) - i_ for a_, i_ in zip(e, tilt)) + .022      # rests on the front of the ear
            q = lambda a_, b_, z=0.: c + ax * a_ * z_ + v * b_ * z_ + T * (lift + np.interp(a_ * z_, e, tilt) + z)
            s.sheet(tube(curve([q(.32, .07), q(.15, .078), q(-.05, .078), q(-.20, .072), q(-.29, .0), q(-.20, -.07), q(-.08, -.078, -.07), q(.06, -.078, -.12), q(.20, -.074, -.06), q(.32, -.06)], 41), .017, 8), .006, sv, 'pin', wrap=True, gloss=.95)      # back bar in front, needle through the ear
            R = np.stack([ax, v, np.cross(ax, v)], 1); h = q(.33, .0); s.part('head', lambda p, h=h, R=R: box((p - h.astype(F)) @ R.astype(F), (0, 0, 0), (.036, .066, .024), .015), sv, gloss=.95, hard=False, fine=.014)
        else:
            c = onfur(b + U * .16, U, A, T, .085); s.loft(star(4, .085, .030), bev(.022, .012), sv, tuple(c), fr(U, T), 'stud', gloss=.95)
    return s
@prop
def clips_pearl():
    s = Prop('clips_pearl', .024, 512, .8, .02)
    for x, c, U, A, T in onears(up=.10, fr=.32, out=.25):
        E = np.cross(U, T)
        for k in range(5): a = k * 2 * math.pi / 5 + .3; d = E * math.cos(a) + U * math.sin(a); s.sheet(leaf(c + d * .03, d, T, .135, .062, -.35, .35, 7, 7, .7), .016, 'fbd0d8', 'pet', fn=lambda P, N, q, st: mixc(q, hx('e8889c'), .8 * ss(.45, .05, st[:, 1])))
        s.part('pearl%d' % x, lambda p, c=c, T=T: ellipsoid(p, tuple(c + T * .045), (.052, .052, .052)), 'fffaf0', gloss=.9, hard=False)
        for k in range(3): q = c - U * (.17 + .075 * k) + T * .02; s.part('dr%d%d' % (x, k), lambda p, q=q, k=k: ellipsoid(p, tuple(q), (.034 - .004 * k,) * 3), 'fffaf0', gloss=.9, hard=False, fine=.016)
    return s
@prop
def crown():
    s = Prop('crown', .024, 1024, .85, .02); f = lambda p: _head(p, .015, tufts=False); a = np.linspace(-.95, .95, 41); G = np.zeros((41, 7, 3)); zz = .36
    base = _cast(f, np.tile([0, .0, .30], (41, 1)), np.stack([np.sin(a), np.cos(a), .20 + 0 * a], 1), .2)
    for i in range(41): u = a[i] / .95; h = .085 + .26 * (1 - abs(u)) ** 1.0 + .085 * max(0, math.cos(u * math.pi * 4)) * (1 - abs(u) * .5); d = np.array([math.sin(a[i]) * .55, 1, .22]); d /= np.linalg.norm(d); G[i] = base[i] + np.outer(np.linspace(-.02, 1, 7) * h, d)
    def lace(P, N, c, st): q = np.abs(np.mod(st[:, 0] * 8, 1) - .5); return mixc(mixc(c, hx('b9780f'), .9 * ss(.10, .05, np.abs(np.hypot(q * 1.2, (st[:, 1] - .5) * .9) - .34))), hx('fff3b8'), .8 * ss(.90, .96, st[:, 1]) + .8 * ss(.10, .05, st[:, 1]))
    s.sheet(G, .040, 'f2bf45', 'tiara', gloss=.8, fn=lace)
    for i, (k, col, r) in enumerate([(20, 'e0506e', .062), (10, '8fd0f0', .042), (30, '8fd0f0', .042)]): c = G[k, 3] + np.array([0, 0, .035]); s.part('gem%d' % i, lambda p, c=c, r=r: ellipsoid(p, tuple(c), (r, r * 1.15, r * .7)), col, gloss=.95, hard=False)
    for i in (20, 10, 30, 15, 25): c = G[i, 6] + np.array([0, .03, 0]); s.part('p%d' % i, lambda p, c=c: ellipsoid(p, tuple(c), (.036,) * 3), 'fffaf0', gloss=.9, hard=False, fine=.017)
    return s
def _phones(id, shell, pad, disc, badge, wire=False):
    s = Prop(id, .042, 1024, .85, .05); s.feature = 9; band = curve([(-1.13, .0, .16), (-1.10, .55, .24), (-.62, 1.03, .34), (0, 1.13, .38), (.62, 1.03, .34), (1.10, .55, .24), (1.13, .0, .16)], 29); G = np.zeros((29, 5, 3))
    s.sheet(tube(band, .055 if not wire else .035, 10), .012, shell, 'band', wrap=True, gloss=.9 if not wire else .4)
    pd = band[8:21] - np.array([0, .080, 0]); s.sheet(tube(pd, [.06] + [.115] * 11 + [.06], 10), .012, pad, 'pad', wrap=True, fn=lambda P, N, c, st: mixc(c, INK, .5 * ss(.12, .05, np.abs(np.mod(st[:, 1] * 8, 1) - .5))))
    for x in (1, -1):
        s.loft(circ(.375, 40), [(-.09, -.115), (-.03, -.10), (0, -.05), (0, .04), (-.03, .09), (-.10, .115)], shell, (x * 1.205, -.06, .14), ry(x * math.pi / 2), 'cup', gloss=.9 if not wire else .3)
        s.part('cushion%d' % x, lambda p, x=x: torus(p, (x * 1.09, -.06, .14), .26, .105, 0), pad, k=.02, hard=False)
        s.loft(circ(.255, 40), bev(.022, .010), disc, (x * 1.325, -.06, .14), ry(x * math.pi / 2), 'disc', gloss=.6, fn=badge)
        s.sheet(tube(curve([(x * 1.21, .22, .15), (x * 1.23, .40, .19), (x * 1.12, .52, .235)], 7), .045, 8), .010, 'aab0be', 'yoke', wrap=True, gloss=.9)
    if wire: s.sheet(tube(curve([(1.22, -.42, .16), (1.18, -.62, .30), (1.0, -.86, .36), (.80, -1.02, .44)], 15), .022, 6), .006, '2a2430', 'wire', wrap=True)
    return s
@prop
def headphones(): return _phones('headphones', 'd3d9e6', '2f2b3c', 'e85a4f', lambda P, N, c: mixc(mixc(c, hx('fff0c8'), star2_(P[:, 0], P[:, 1], .165)), INK, ss(.012, .006, np.abs(np.hypot(P[:, 0], P[:, 1]) - .215))))
@prop
def phones_retro(): return _phones('phones_retro', '4a4a55', 'e2732f', '2f2b35', lambda P, N, c: mixc(c, hx('f1e4c8'), 1. * (np.abs(np.mod(np.hypot(P[:, 0], P[:, 1]) / .062, 1) - .5) < .16)), True)
# ---- glasses: lenses float just in front of the eyes, arms run back along the head
def facez(x, y, grow=0): f = lambda p: _head(p, grow, tufts=False); x, y = np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(y, float)); return _cast(f, np.stack([x, y, 0 * x], 1), np.tile([0, 0, 1.], (len(x), 1)), .1)[:, 2]
EX, EY = .475, -.045
def lensframe(x): R = ry(x * .46) @ rx(.04); return R
def lens(s, out, x, col, frame, gloss=0, off=.075, th=.022, rim=.034, fn=None, clear=False, y=EY, ex=EX):
    """One glass and its rim. out: outline round 0,0."""
    O = np.array(out, float); R = lensframe(x); z = float(facez(x * ex, y)[0]) + off; c = np.array([x * ex, y, z]); q = O @ R[:, :2].T + c; need = facez(q[:, 0], np.clip(q[:, 1], -.75, .7)) + .035 - q[:, 2]; c = c + [0, 0, max(0, float(np.nanmax(np.where(np.abs(q[:, 0]) < .95, need, -1))))]
    if not clear: s.loft(O, bev(th, .010), col, tuple(c), R, 'lens%d' % x, gloss=gloss, fn=fn)
    P = np.concatenate([O, O[:1]]) @ R[:, :2].T + c; s.sheet(tube(P, rim, 8), .008, frame, 'rim%d' % x, wrap=True, gloss=.7); return c, R
def arms(s, x, a, frame, r=.030):
    y = a[1]; f = lambda p: _head(p, .03, tufts=False); z = np.linspace(a[2] - .05, -.15, 9); side = _cast(f, np.stack([0 * z, y + 0 * z, z], 1), np.tile([x, 0, 0.], (9, 1)), .3); side[:, 0] = np.where(np.abs(side[:, 0]) < abs(a[0]), np.maximum(np.abs(side[:, 0]), abs(a[0]) * .9) * x, side[:, 0]); s.sheet(tube(np.concatenate([[a], side[1:]]), r, 6), .006, frame, 'arm%d' % x, wrap=True, gloss=.6)
def bridge(s, a, b, up, frame, r=.030): m = (a + b) / 2 + [0, up, 0]; m[2] = max(m[2], float(facez(0, m[1])[0]) + .05); s.sheet(tube(curve([a, m, b], 11), r, 8), .006, frame, 'bridge', wrap=True, gloss=.7)
@prop
def glasses():
    s = Prop('glasses', .03, 512, .8, 0); C = {}
    for x in (1, -1): C[x] = lens(s, circ(.355, 40), x, 'ffffff', '7a4a2c', clear=True, rim=.036)
    for x in (1, -1): c, R = C[x]; arms(s, x, c + R @ [x * .355, .06, 0], '7a4a2c')
    bridge(s, C[1][0] + C[1][1] @ [-.352, .06, .0], C[-1][0] + C[-1][1] @ [.352, .06, .0], .05, '7a4a2c'); return s
def tint_(a, b, streak=True):
    def g(P, N, c): t = ss(-.30, .30, P[:, 1]); c = hx(a) + (hx(b) - hx(a)) * t[:, None]; return mixc(c, hx('ffffff'), (.8 * ss(.030, .022, np.abs(P[:, 0] + .55 * P[:, 1] + .07)) + .55 * ss(.012, .007, np.abs(P[:, 0] + .55 * P[:, 1] - .01))) * streak)
    return g
@prop
def shades_oval():
    s = Prop('shades_oval', .03, 512, .8, 0); O = circ(1, 40) * [.345, .235]; C = {x: lens(s, O, x, 'a01828', '2a2430', rim=.024, fn=tint_('d8344a', '5a0c1c'), y=-.11) for x in (1, -1)}
    for x in (1, -1): c, R = C[x]; arms(s, x, c + R @ [x * .345, .02, 0], '2a2430', .022)
    bridge(s, C[1][0] + C[1][1] @ [-.342, .03, 0], C[-1][0] + C[-1][1] @ [.342, .03, 0], .05, '2a2430', .022); return s
def wrapz(P, off=.045):
    """A gently wrapped plane in front of the face, like real sunglasses: depth for points x, y. off: how far it stays off the fur."""
    x, y = np.asarray(P, float).T; f = facez(np.clip(np.abs(x), 0, .93), np.clip(y, -.8, .75)); best = None
    for b in np.linspace(.0, .7, 29): a = float((f + b * x * x).max()) + off; g = float((a - b * x * x - f).mean()); best = min(best or (9, 0, 0), (g, a, b))
    return lambda q: best[1] - best[2] * np.asarray(q, float)[..., 0] ** 2
def templ(s, a, frame, r=.022):
    """A thin temple from the corner of the frame, over the cheek, to the foot of the ear."""
    x = np.sign(a[0]); f = lambda p: _head(p, .028, tufts=False); t = np.linspace(0, 1, 12)[1:]; z = a[2] - .10 + (-.12 - a[2] + .10) * t; y = a[1] + (.40 - a[1]) * t ** 1.4; q = _cast(f, np.stack([0 * z, y, z], 1), np.tile([x, 0, 0.], (11, 1)), .3); q[:, 0] = x * np.maximum(np.abs(q[:, 0]), np.interp(t, [0, .35], [abs(a[0]) * .97, 0])); q = np.concatenate([[a], q]); s.sheet(tube(curve(q[::2].tolist() + [q[-1]], 25), np.interp(np.linspace(0, 1, 25), [0, .15, 1], [r * 1.25, r, r * .9]), 8), .006, frame, 'arm%d' % x, wrap=True, gloss=.7)
@prop
def shades_heart():
    """Slim hearts in one curved front: gold wire, cherry-to-rose glass, two streaks of light."""
    s = Prop('shades_heart', .03, 768, .85, 0); gold = 'e6a868'; t = np.linspace(0, 2 * math.pi, 73)[:-1]
    hx_, hy = .55 * np.sin(t) ** 3 + .45 * np.sin(t), (13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)) / 16; O = np.stack([hx_ * .400, (hy + .13) * .470], 1); O[:, 0] += .05 * O[:, 1]                          # a slight lift at the outer lobes
    O[:, 1] += .10 * O[:, 0]; ex, ey = .475, -.060; Z = wrapz(np.concatenate([O * k + [ex, ey] for k in (1.06, .8, .5, .2)]))
    def fn(P, N, c, st): u, v_ = np.abs(P[:, 0]) - ex, P[:, 1] - ey; g = ss(-.36, .30, v_); c = hx('ff9fb6') + (hx('a3123f') - hx('ff9fb6')) * g[:, None]; q = P[:, 0] - np.sign(P[:, 0]) * ex + .62 * v_; c = mixc(c, hx('fff3f4'), .85 * ss(.034, .027, np.abs(q + .115)) + .6 * ss(.013, .008, np.abs(q + .045))); return mixc(c, hx('6d0a2c'), .55 * ss(.92, .99, np.abs(2 * st[:, 1] - 1)))
    for x in (1, -1):
        T = np.linspace(.6, 35.4, 40); at = lambda i: np.stack([np.interp(i, np.arange(73), np.r_[O[:, k], O[0, k]]) for k in (0, 1)], 1) * .99; A_, B_ = at(T), at(72 - T); C_ = at(np.array([0.])) + (at(np.array([36.])) - at(np.array([0.]))) * ((T - .6) / 34.8)[:, None]      # ruled from the middle line out to both sides: no pinched centre
        G = np.stack([A_ + (C_ - A_) * k for k in (0, .12, .35, .68)] + [C_ + (B_ - C_) * k for k in (0, .32, .65, .88, 1)], 1); e_ = np.abs(np.linspace(-1, 1, 9))[None]; Q = np.concatenate([(G + [ex, ey]) * [x, 1], (Z(G + [ex, ey]) + .012 * (1 - e_ ** 2))[..., None]], 2); Q = Q if x < 0 else Q[::-1]
        s.sheet(Q, .020, 'd84a74', 'lens%d' % x, fn=fn); R = np.concatenate([O, O[:1]]) * 1.015 + [ex, ey]; s.sheet(tube(np.concatenate([R * [x, 1], (Z(R) + .004)[:, None]], 1), .0185, 8), .005, gold, 'rim%d' % x, wrap=True, gloss=.75, ink=.45)
        i = int(np.argmax(O[:, 0] + .9 * O[:, 1])); a = O[i] * 1.03 + [ex, ey]; templ(s, np.array([x * a[0], a[1], float(Z(a)) - .005]), gold, .0145)
    j = int(np.argmin(O[:, 0] - .25 * O[:, 1])); a = O[j] * 1.02 + [ex, ey]; q = [np.array([x * a[0], a[1], float(Z(a))]) for x in (1, -1)]; m = np.array([0, a[1] + .055, max(float(Z(np.zeros(2))), float(facez(0, a[1] + .055)[0]) + .04)]); s.sheet(tube(curve([q[0], m, q[1]], 17), .0150, 8), .006, gold, 'bridge', wrap=True, gloss=.75); return s
@prop
def shades_batty():
    """Tiny smoked ovals in black wire, a bat across the nose, a fine chain from hinge to ear."""
    s = Prop('shades_batty', .026, 768, .8, 0); k_ = '2b2733'; sv = 'c3c6d4'; O = circ(1, 48) * [.325, .225]; C = {x: lens(s, O, x, '3a2a4c', k_, rim=.026, fn=tint_('5b3f86', '17131f'), y=-.10) for x in (1, -1)}
    for x in (1, -1):
        c, R = C[x]; a = c + R @ [x * .335, .02, 0]; arms(s, x, a, k_, .022); f = lambda p: _head(p, .045, tufts=False); t = np.linspace(0, 1, 61); z = a[2] - .04 + (-.12 - a[2] + .04) * t; y = a[1] - .02 - .30 * np.sin(math.pi * t) ** .9
        q = _cast(f, np.stack([0 * z, y, z], 1), np.tile([x, 0, 0.], (61, 1)), .3); q[:, 0] = x * np.maximum(np.abs(q[:, 0]), np.interp(t, [0, .12], [abs(a[0]), .3])); s.sheet(tube(q, .011 + .013 * np.abs(np.sin(t * math.pi * 15)), 7), .005, sv, 'chain%d' % x, wrap=True, gloss=.9, ink=.5)
    bridge(s, C[1][0] + C[1][1] @ [-.322, .03, 0], C[-1][0] + C[-1][1] @ [.322, .03, 0], .05, k_, .022)
    H = [(0, -.075), (.035, -.035), (.085, -.060), (.115, -.015), (.175, -.020), (.225, .075), (.150, .062), (.085, .050), (.045, .040), (.040, .092), (.016, .066)]; B = H + [(-x, y) for x, y in H[:0:-1]]; m = np.array([0, C[1][0][1] + .085, 0.]); m[2] = float(facez(0, m[1])[0]) + .105; B = [(x * 1.35, y * 1.45) for x, y in B]
    s.loft(B, bev(.022, .010), 'c3c6d4', tuple(m), rx(-.05), 'bat', gloss=.85, fn=lambda P, N, c: mixc(c, hx('b3123c'), sum(ss(.015, .011, np.hypot(P[:, 0] - x * .022, P[:, 1] - .045)) for x in (1, -1)) * (N[:, 2] > .5))); return s
@prop
def shades_skate():
    """Chunky wrap-rounds: smoked orange glass in a fat black frame, lime stripe along the sides."""
    s = Prop('shades_skate', .03, 1024, .9, 0); m, n = 65, 9; a = np.linspace(-1.12, 1.12, m); f = lambda p: _head(p, .10, tufts=False); G = np.zeros((m, n, 3)); b = np.abs(a); lo = -.315 + .20 * ss(.30, .0, b) + .15 * ss(.55, 1.12, b); hi = .185 - .07 * ss(.6, 1.12, b) - .035 * ss(.22, 0, b); k_, li = '2a2a33', 'b6e83a'
    for j in range(n): y = lo + (hi - lo) * j / (n - 1); G[:, j] = _cast(f, np.stack([0 * a, y * .9, 0 * a], 1), np.stack([np.sin(a), 0 * a, np.cos(a)], 1), .3); G[:, j, 1] = y
    def fn(P, N, c, st): c = hx('ffb23e') + (hx('5a2136') - hx('ffb23e')) * ss(.05, .85, st[:, 1])[:, None]; x = st[:, 0] - .06 * st[:, 1]; return mixc(c, hx('fff6e0'), .85 * ss(.016, .012, np.abs(x - .24)) + .6 * ss(.007, .004, np.abs(x - .275)) + .8 * ss(.012, .008, np.abs(x - .66)))
    s.sheet(G, .028, 'ff9a3c', 'shield', fn=fn); E = np.concatenate([G[:, -1], G[-1, ::-1][1:], G[::-1, 0][1:], G[0][1:]]); s.sheet(tube(E, .046, 9), .010, k_, 'frame', wrap=True, gloss=.55)
    T = G[4:-4, -1] + [0, .030, 0]; T = T + (T * [1, 0, 1]) / np.linalg.norm(T * [1, 0, 1], axis=1)[:, None] * .034; s.sheet(tube(T, .017, 7), .006, li, 'brow', wrap=True, gloss=.4)
    for x in (1, -1):
        e = G[-1 if x > 0 else 0]; y = e[:, 1].mean(); z = np.linspace(e[4, 2] + .02, -.18, 12); Q = _cast(lambda p: _head(p, .06, tufts=False), np.stack([0 * z, y + .0 * z, z], 1), np.tile([x, 0, 0.], (12, 1)), .3); Q[:, 0] = x * np.maximum(np.abs(Q[:, 0]), np.interp(np.arange(12), [0, 3], [abs(e[4, 0]), .4]))
        w = np.interp(np.arange(12), [0, 11], [.105, .062]); A = np.stack([Q + np.outer(w * h, [0, 1, 0]) for h in np.linspace(-1, 1, 7)], 1); A = A if x > 0 else A[:, ::-1]; s.sheet(A, .050, k_, 'arm%d' % x, gloss=.5, fn=lambda P, N, c, st: mixc(c, hx(li), ss(.17, .14, np.abs(st[:, 1] - .5)) * (np.abs(P[:, 0]) > .3)))
    return s
@prop
def shades_flower():
    """Two flowers of rose glass, a little daisy at each hinge."""
    s = Prop('shades_flower', .026, 768, .8, 0); fr = 'fff1dc'; t = np.linspace(0, 2 * math.pi, 101)[:-1]; r = .300 + .072 * np.abs(np.cos(2.5 * (t - math.pi / 2))) ** .8; O = np.stack([r * np.cos(t), r * np.sin(t)], 1); g = tint_('ffc2dc', 'c667c4')
    def fn(P, N, c): rr = np.hypot(P[:, 0], P[:, 1]); an = np.arctan2(P[:, 1], P[:, 0]) - math.pi / 2; return mixc(g(P, N, c), hx('fff0f8'), .45 * ss(.10, .04, np.abs(np.sin(2.5 * an + math.pi / 2))) * ss(.30, .16, rr) * ss(.05, .09, rr))
    C = {x: lens(s, O, x, 'f08cc0', fr, rim=.032, fn=fn, y=-.06) for x in (1, -1)}
    for x in (1, -1):
        c, R = C[x]; a = c + R @ [x * .345, .12, 0]; arms(s, x, a, fr, .024); u = np.linspace(0, 2 * math.pi, 41)[:-1]; q = .066 + .024 * np.cos(5 * u); s.loft(np.stack([q * np.cos(u), q * np.sin(u)], 1), bev(.022, .010), 'ffffff', tuple(a + R @ [0, 0, .030]), R, 'daisy%d' % x, fn=lambda P, N, c: mixc(c, hx('ffc53a'), ss(.038, .031, np.hypot(P[:, 0], P[:, 1]))))
    bridge(s, C[1][0] + C[1][1] @ [-.335, .07, 0], C[-1][0] + C[-1][1] @ [.335, .07, 0], .05, fr, .026); return s
@prop
def shades():
    """One wrap-round shield."""
    s = Prop('shades', .03, 512, .85, 0); m, n = 49, 9; G = np.zeros((m, n, 3)); a = np.linspace(-1.18, 1.18, m); f = lambda p: _head(p, .085, tufts=False)
    for j in range(n):
        k = j / (n - 1); y = np.where(np.abs(a) < .22, np.interp(np.abs(a), [0, .22], [.09, 0]), 0) * (1 - k) + (-.51 + .07 * np.abs(a) ** 2 + .0) * (1 - k) + (.20 - .05 * np.abs(a) ** 2) * k; y = y + .07; G[:, j] = _cast(f, np.stack([0 * a, y, 0 * a], 1), np.stack([np.sin(a), 0 * a, np.cos(a)], 1), .3)
        G[:, j, 1] *= 1
    e = ss(1.18, .85, np.abs(a)); mid = G[:, n // 2, 1:2].copy(); G[:, :, 1] = mid + (G[:, :, 1] - mid) * (.35 + .65 * e)[:, None]
    def fn(P, N, c, st): c = hx('2be0d0') + (hx('7a3cf0') - hx('2be0d0')) * ss(.0, 1., st[:, 1])[:, None]; c = mixc(c, hx('ff5ac8'), .7 * ss(.35, .0, np.abs(st[:, 0] - .5))); c = mixc(c, hx('ffffff'), .9 * ss(.016, .011, np.abs(st[:, 0] - .30 - .05 * st[:, 1])) + .6 * ss(.007, .004, np.abs(st[:, 0] - .335 - .05 * st[:, 1])) + .7 * ss(.010, .006, np.abs(st[:, 0] - .70 - .05 * st[:, 1]))); return mixc(c, hx('dfe4f2'), ss(.90, .93, st[:, 1]))
    s.sheet(G, .030, '2be0d0', 'shield', fn=fn)
    for x in (1, -1): q = G[-1 if x > 0 else 0, n // 2]; arms(s, x, q, 'dfe4f2', .034)
    return s

# ==================================================================== things on the back. y up, -z away from the cat; the cat's back is near z = -.26
BZ = -.26
def canvas(P, N, c): return c * (1 - .10 * (np.sin(P[:, 0] * 190) * np.sin(P[:, 1] * 190) > .3))[:, None]
def stitch(d, step, along): return ss(.007, .004, np.abs(d)) * (np.abs(np.mod(along / step, 1) - .5) < .30)
def buckle(s, x, y, z, i, col='c9ced8'): s.part('bk%d' % i, lambda p: np.maximum(box(p, (x, y, z), (.055, .045, .018), .010), -box(p, (x, y, z), (.030, .020, .05), .005)), col, gloss=.9, hard=False, fine=.016)
@prop
def backpack():
    s = Prop('backpack', .030, 1024, .95, .04); a, b = '6b7a45', '8a5a33'
    s.part('sack', lambda p: smin(box(p, (0, -.04, BZ - .20), (.40, .44, .20), .13), ellipsoid(p, (0, -.18, BZ - .26), (.40, .28, .20)), .08), a, hard=False, fn=canvas); s.part('pocket', lambda p: box(p, (0, -.22, BZ - .43), (.26, .17, .06), .05), '7d8c52', hard=False, k=.02, fn=canvas)
    s.part('flap', lambda p: smax(box(p, (0, .20, BZ - .22), (.43, .24, .235), .13), -(p[..., 1] - .06 + .10 * (1 - (p[..., 0] / .43) ** 2)), .02), '56643a', hard=False, k=.01, fn=lambda P, N, c: mixc(canvas(P, N, c), hx('e6d3a8'), stitch(P[:, 1] - .09 + .10 * (1 - (P[:, 0] / .43) ** 2), .045, P[:, 0])))
    for i, x in enumerate((-.19, .19)): s.part('st%d' % i, lambda p, x=x: box(p, (x, .02, BZ - .455), (.042, .24, .014), .010), b, hard=False, fine=.020); buckle(s, x, -.10, BZ - .505, i)
    s.sheet(tube(curve([(-.12, .42, BZ - .14), (-.08, .54, BZ - .16), (.08, .54, BZ - .16), (.12, .42, BZ - .14)], 11), .026, 8), .008, b, 'loop', wrap=True)
    s.loft(circ(.085, 24), bev(.012, .006), 'e2a63c', (0, -.24, BZ - .50), ry(math.pi), 'badge', fn=lambda P, N, c: mixc(c, INK, star2_(P[:, 0], P[:, 1], .055))); return s
@prop
def pack_cyber():
    s = Prop('pack_cyber', .028, 1024, .95, 0); s.part('shell', lambda p: box(p, (0, .0, BZ - .17), (.36, .42, .19), .17), 'cfd6e8', gloss=.9, hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('9fb4ff'), ss(.2, -.5, P[:, 1])), hx('ffb0e6'), .7 * ss(.2, .5, P[:, 1] + .3 * P[:, 0])))
    s.loft(rrect(.235, .285, .12, 6), bev(.030, .016), '2b2f55', (0, .0, BZ - .365), ry(math.pi), 'screen', gloss=.8, fn=lambda P, N, c: mixc(mixc(c, hx('58e6e0'), star2_(P[:, 0], P[:, 1] - .03, .185, 4, .24)), hx('ff7ad0'), ss(.012, .007, np.abs(np.hypot(P[:, 0] / 1.25, P[:, 1] - .03) - .13)) * (np.abs(P[:, 1] - .03 + .5 * P[:, 0]) < .12) + (np.abs(P[:, 1] + .20) < .010) * (np.abs(P[:, 0]) < .13)))
    for x in (1, -1): s.part('fin%d' % x, lambda p, x=x: capsule(p, (x * .34, .16, BZ - .15), (x * .47, -.22, BZ - .20), .055, .035), '7f8bb5', gloss=.9, hard=False); s.part('lamp%d' % x, lambda p, x=x: ellipsoid(p, (x * .20, .385, BZ - .30), (.040, .040, .040)), '58f0e0', glow=1, hard=False, fine=.018)
    s.sheet(tube(curve([(-.11, .40, BZ - .10), (-.08, .53, BZ - .12), (.08, .53, BZ - .12), (.11, .40, BZ - .10)], 11), .028, 8), .008, '7f8bb5', 'loop', wrap=True, gloss=.9); return s
@prop
def pack_bat():
    s = Prop('pack_bat', .030, 1024, .95, .04); k = '2f2a3a'; face = lambda P, N, c: mixc(mixc(mixc(canvas(P, N, c), hx('f3e9d8'), sum(ss(1.05, .95, np.hypot((P[:, 0] - x * .13) / .062, (P[:, 1] - .03) / .085)) for x in (1, -1)) * (N[:, 2] < -.2)), INK, sum(ss(1.05, .9, np.hypot((P[:, 0] - x * .125) / .030, (P[:, 1] - .02) / .055)) for x in (1, -1)) * (N[:, 2] < -.2)), hx('e58a96'), ss(1.1, .9, np.hypot(P[:, 0] / .035, (P[:, 1] + .075) / .024)) * (N[:, 2] < -.2))
    s.part('sack', lambda p: ellipsoid(p, (0, -.02, BZ - .19), (.39, .42, .24)), k, hard=False, fn=face)
    for x in (1, -1):
        s.part('ear%d' % x, lambda p, x=x: capsule(p, (x * .19, .30, BZ - .18), (x * .27, .55, BZ - .20), .11, .015), k, hard=False, k=.05); s.part('fang%d' % x, lambda p, x=x: capsule(p, (x * .055, -.12, BZ - .425), (x * .055, -.19, BZ - .425), .022, .004), 'fff6e8', hard=False, fine=.014)
        o = [(0, .17), (.16, .24), (.38, .20), (.44, .04), (.36, .02), (.32, -.08), (.22, -.03), (.14, -.13), (.06, -.05), (0, -.12)]; O = [(x * a, b) for a, b in o]; O = O if x < 0 else O[::-1]; s.loft(O, bev(.018, .008), '4a2f4f', (x * .33, .03, BZ - .16), ry(math.pi + x * .55) if False else ry(-x * .35), 'wing%d' % x, fn=lambda P, N, c, x=x: mixc(c, INK, .85 * sum(ss(.010, .005, np.abs(P[:, 1] - .19 + sl * P[:, 0] * x)) for sl in (.9, .5, .15)) * (np.abs(N[:, 2]) > .5)))
    s.sheet(tube(curve([(-.09, .39, BZ - .12), (-.06, .51, BZ - .13), (.06, .51, BZ - .13), (.09, .39, BZ - .12)], 11), .024, 8), .008, '4a4456', 'loop', wrap=True); return s
@prop
def pack_board():
    s = Prop('pack_board', .030, 1024, .95, .04); a = '4b5563'
    s.part('sack', lambda p: box(p, (0, .0, BZ - .17), (.36, .46, .18), .11), a, hard=False, fn=lambda P, N, c: mixc(canvas(P, N, c), hx('e2683c'), 1. * (np.abs(P[:, 1] - .30) < .03) * (N[:, 2] < .3))); s.part('pocket', lambda p: box(p, (0, -.24, BZ - .36), (.28, .16, .045), .04), '3a424e', hard=False, fn=canvas)
    cp = [(.115 * math.cos(t), .37 + .115 * math.sin(t)) for t in np.linspace(0, math.pi, 13)]; O = np.array(cp + [(-.115, y) for y in np.linspace(.37, -.37, 9)[1:-1]]); O = np.concatenate([O, -O]); R = ry(math.pi) @ rz(.22)
    def g(P, N, c): q = np.mod(np.floor(P[:, 0] / .058 + 9) + np.floor(P[:, 1] / .058 + 40), 2); c = mixc(c, hx('fbe8c8'), q * (P[:, 1] < -.02)); c = mixc(c, INK, line_(P[:, 1] + .02)); return mixc(mixc(c, hx('fbe8c8'), star2_(P[:, 0], P[:, 1] - .24, .085)), hx('c98d52'), 1. * (np.abs(N[:, 2]) < .5))
    s.loft(O, bev(.016, .007), '3f9a96', (0, .02, BZ - .440), R, 'deck', fn=g)
    for i, y in enumerate((.26, -.26)):
        for x in (1, -1): c = R @ np.array([x * .10, y, -.045]) + [0, .02, BZ - .440]; s.part('w%d%d' % (i, x), lambda p, c=c: ellipsoid((p - c.astype(F)) @ R.astype(F), (0, 0, 0), (.036, .052, .052)), 'f3e3c4', hard=False, fine=.018)
    for i, y in enumerate((.20, -.16)): s.part('st%d' % i, lambda p, y=y: box(p, (0, y, BZ - .462), (.24, .026, .022), .012), '22242c', hard=False, fine=.018)
    s.sheet(tube(curve([(-.12, .44, BZ - .10), (-.08, .56, BZ - .12), (.08, .56, BZ - .12), (.12, .44, BZ - .10)], 11), .026, 8), .008, '22242c', 'loop', wrap=True); return s
def line_(d, w=.005): return ss(w + .003, w, np.abs(d))
@prop
def pack_heart():
    s = Prop('pack_heart', .030, 1024, .95, .04); H = np.array(heart(.50, 48))[::-1]; H = H[np.abs(H[:, 0]) > .02] if False else H
    def q(p): d = prism((p[..., 0], p[..., 1] + .0), p[..., 2] * 0, [tuple(a) for a in H], 1); b = np.clip(-d / .24, 0, 1); th = .07 + .15 * np.sqrt(b * (2 - b)); return np.maximum(d, np.abs(p[..., 2] - BZ + .15) - th) * .8
    def quilt_(P, N, c): a, b = (P[:, 0] + P[:, 1]) / .13, (P[:, 0] - P[:, 1]) / .13; e = np.minimum(np.abs(a - np.round(a)), np.abs(b - np.round(b))); c = mixc(c, hx('d97a92'), .7 * ss(.07, .02, e)); return mixc(c, hx('fff6ea'), 1. * (np.hypot(a - np.round(a), b - np.round(b)) < .13))
    s.part('heart', q, 'f8b9c6', hard=False, fn=quilt_); s.part('zip', lambda p: np.maximum(np.abs(q(p)) - .016, np.abs(p[..., 2] - BZ + .15) - .020), 'fff3e2', hard=False, k=.01, fine=.022); satinbow(s, (0, .36, BZ - .33), .20, 'fff6ea', 'e8b0bc', ry(math.pi) @ rx(.0))
    s.sheet(tube(curve([(-.09, .30, BZ - .06), (-.06, .47, BZ - .08), (.06, .47, BZ - .08), (.09, .30, BZ - .06)], 11), .024, 8), .008, 'f3a0b2', 'loop', wrap=True); return s
@prop
def bag_chrome():
    s = Prop('bag_chrome', .028, 1024, .95, 0); s.part('bag', lambda p: box(p, (0, -.02, BZ - .12), (.46, .21, .13), .11), 'c4cbda', gloss=.95, hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('ffffff'), ss(.35, .9, np.sin(P[:, 1] * 24 + P[:, 0] * 6))), hx('8e97b4'), .8 * ss(.6, .95, np.sin(P[:, 1] * 24 + P[:, 0] * 6 + 2.4))))
    s.part('flap', lambda p: smax(box(p, (0, .06, BZ - .125), (.475, .16, .150), .11), -(p[..., 1] - .0), .02), 'e8ecf6', gloss=.95, hard=False, k=.01, fn=lambda P, N, c: mixc(c, hx('9aa4c4'), .8 * ss(.5, .95, np.sin(P[:, 1] * 30 + P[:, 0] * 5)))); s.loft(star(4, .12, .042), bev(.022, .012), 'ff8ad4', (0, -.01, BZ - .285), ry(math.pi), 'star', gloss=.9)
    for x in (1, -1): s.part('ring%d' % x, lambda p, x=x: torus(p, (x * .44, .17, BZ - .10), .055, .016, 0), 'aab2c8', gloss=.9, hard=False, fine=.014)
    return s
@prop
def bag_sling():
    s = Prop('bag_sling', .028, 1024, .95, .04); R = rz(.35); L = lambda p: p @ R.astype(F)
    s.part('bag', lambda p: smin(box(L(p), (0, 0, BZ - .13), (.40, .24, .13), .11), ellipsoid(L(p), (.06, -.02, BZ - .19), (.30, .20, .12)), .05), '59664a', hard=False, fn=lambda P, N, c: (lambda q: mixc(mixc(canvas(P, N, c), hx('1f222a'), ss(.018, .012, np.abs(q[:, 1] - .10)) * (N[:, 2] < .4)), hx('d8dcc8'), 1. * (np.abs(q[:, 1] + .10) < .020) * (np.abs(q[:, 0] - .12) < .10)))(P @ R))
    s.part('pull', lambda p: capsule(L(p), (.20, .10, BZ - .30), (.27, .04, BZ - .31), .016), 'e2683c', hard=False, fine=.014)
    for i, x in enumerate((-.42, .42)): s.part('cl%d' % i, lambda p, x=x: box(L(p), (x, .05, BZ - .08), (.045, .060, .025), .012), '2a2d36', hard=False, fine=.018)
    return s
# ---- wings: x sideways, root at x = +-.10, flat against z just behind the back
def mirror(G): G = G * [-1, 1, 1]; return G[::-1]
def feather(at, d, L, W, z, curl=.12): d = np.array(d, float); return leaf(np.array(at, float) + [0, 0, z], d, (0, 0, -1), L, W, curl, .18, 7, 12, 1.25)
@prop
def wings_angel():
    s = Prop('wings_angel', .03, 1024, .8, .03); s.feature = 9; Z = -.30; arch = curve([(.10, -.05, Z), (.20, .34, Z - .07), (.46, .74, Z - .13), (.82, .98, Z - .15), (1.14, 1.06, Z - .15)], 31)      # raised: up from the shoulders, then out
    vane = lambda dk: (lambda P, N, c, st: mixc(mixc(mixc(c, hx(dk), .8 * ss(.45, 0, st[:, 1])), hx(dk), .55 * ss(.12, .04, np.abs(np.mod((st[:, 1] - np.abs(st[:, 0] - .5) * .5) * 11, 1) - .5))), hx('a99bc4'), .9 * ss(.05, .02, np.abs(st[:, 0] - .5)) * ss(1, .9, st[:, 1])))
    F_ = []
    for i in range(10): k = i / 9; j = int(8 + 22 * k); a = -1.20 + 1.75 * k ** 1.15; F_.append((arch[j], (math.cos(a), math.sin(a), 0), .50 + .36 * math.sin(math.pi * (.25 + .62 * k)), .095, .030 + .0045 * i, 'fffdf6', 'd9cfe8'))           # long feathers
    for i in range(9): k = i / 8; j = int(5 + 23 * k); a = -1.25 + 1.70 * k ** 1.1; F_.append((arch[j], (math.cos(a), math.sin(a), 0), .36 + .14 * math.sin(math.pi * (.2 + .6 * k)), .085, -.030 - .0045 * i, 'fff8ea', 'e3d3dc'))
    for i in range(9): k = i / 8; j = int(3 + 26 * k); a = -1.30 + 1.65 * k; F_.append((arch[j], (math.cos(a), math.sin(a), 0), .22 + .05 * math.sin(math.pi * k), .070, -.085 - .004 * i, 'ffffff', 'efdfe2'))
    for at, d, L, W, z, c, dk in F_:
        G = feather(at, d, L, W, z)
        for H in (G, mirror(G)): s.sheet(H, .016, c, 'fe', fn=vane(dk), ink=.8)
    P = arch + [0, 0, -.05]; r = np.interp(np.linspace(0, 1, 31), [0, .3, .8, 1], [.075, .085, .060, .035])
    for x in (1, -1): s.sheet(tube(P * [x, 1, 1], r, 12), .010, 'fffdf6', 'bone', wrap=True, fn=lambda P, N, c, st: mixc(c, hx('e3d3dc'), .7 * ss(.10, .04, np.abs(np.mod(st[:, 1] * 12 + .5 * np.sin(st[:, 0] * 12), 1) - .5))))
    return s
@prop
def wings_bat():
    s = Prop('wings_bat', .03, 1024, .9, .03); s.feature = 9; Z = -.30; wr = np.array([.52, .60, Z - .10]); ro = np.array([.09, .05, Z]); tips = [np.array(q) for q in [(1.42, .62, Z - .22), (1.40, .10, Z - .20), (1.06, -.30, Z - .17), (.62, -.42, Z - .12), (.12, -.34, Z - .02)]]; tu = lambda q, a: ro + np.array([(q - ro)[0] * math.cos(a) - (q - ro)[1] * math.sin(a), (q - ro)[0] * math.sin(a) + (q - ro)[1] * math.cos(a), (q - ro)[2]]); wr = tu(wr, .16); tips = [tu(q, a) for q, a in zip(tips, (.46, .42, .36, .28, .10))]; cv = [curve([wr, (wr + t) / 2 + np.array([.05, .10, -.05]) * (1 - i * .22), t], 13) for i, t in enumerate(tips[:4])]; cv.append(np.array([ro + (tips[4] - ro) * k for k in np.linspace(0, 1, 13)]))
    skin = lambda P, N, c, st: mixc(mixc(mixc(c, hx('4a1430'), .8 * ss(.25, .75, st[:, 1])), hx('a83a55'), .55 * ss(.10, .03, np.abs(st[:, 0] - .5)) * ss(.1, .3, st[:, 1])), hx('2a0c1c'), .5 * ss(.06, .02, np.abs(np.mod(st[:, 1] * 3 + .3 * np.sin(st[:, 0] * 9), 1) - .5)))
    for i in range(4):
        a, b = cv[i], cv[i + 1]; m = 9; G = np.zeros((m, 13, 3))
        for q in range(m):
            k = q / (m - 1); w = math.sin(math.pi * k); L = a * (1 - k) + b * k; o = wr if i < 3 else wr * (1 - k) + ro * k
            for j in range(13): t = j / 12; pull = 1 - .20 * w * t ** 2; G[q, j] = o + (L[j] - o) * pull + np.array([0, 0, -.07 * w * math.sin(math.pi * min(t, .9))])
        for H in (G, mirror(G)): s.sheet(H, .014, '7a2440', 'skin', fn=skin)
    for x in (1, -1):
        for i in range(4): s.sheet(tube(cv[i] * [x, 1, 1], np.linspace(.040, .012, 13), 9), .008, '2c1a2a', 'rib', wrap=True, gloss=.45)
        s.sheet(tube(curve([ro, (ro + wr) / 2 + [.02, -.02, -.02], wr], 13) * [x, 1, 1], np.linspace(.070, .050, 13), 10), .010, '2c1a2a', 'arm', wrap=True, gloss=.45); s.sheet(tube(curve([wr, wr + [-.03, .13, -.02], wr + [.05, .22, -.03]], 9) * [x, 1, 1], np.linspace(.048, .004, 9), 9), .006, 'e8d8c0', 'claw', wrap=True, gloss=.6)
    return s
@prop
def wings_fly():
    s = Prop('wings_fly', .03, 1024, .9, 0); s.feature = 9; Z = -.31
    up = np.array(curve([(.06, .04), (.22, .52), (.62, .95), (1.08, 1.02), (1.26, .74), (1.02, .34), (.52, .02), (.12, -.04), (.06, .04)] if False else [(.06, .04, 0), (.22, .52, 0), (.62, .95, 0), (1.08, 1.02, 0), (1.26, .74, 0), (1.02, .34, 0), (.52, .02, 0), (.12, -.05, 0), (.06, .02, 0)], 57))[:-1, :2]; lo = np.array(curve([(.06, -.02, 0), (.42, -.02, 0), (.88, -.10, 0), (1.02, -.42, 0), (.80, -.66, 0), (.62, -.60, 0), (.56, -.92, 0), (.40, -.70, 0), (.16, -.34, 0), (.06, -.05, 0)], 57))[:-1, :2]
    def fn(ce, rt, O):
        def g(P, N, c):
            q = P[:, :2] * [np.sign(P[:, 0].mean() + 1e-9), 1]; d = q - rt; a = np.arctan2(d[:, 1], d[:, 0]); r = np.hypot(d[:, 0], d[:, 1]); h = .5 + .5 * np.sin(r * 5 + a * 3); c = hx('8fe4ff') + (hx('c79bff') - hx('8fe4ff')) * h[:, None]; c = mixc(c, hx('ff9fe0'), ss(.55, 1.15, r)); c = mixc(c, hx('ffffff'), .5 * ss(.82, .98, np.sin(r * 11 - a * 4)))
            ed = np.min(np.hypot(q[:, None, 0] - np.repeat(O, 1, 0)[None, :, 0], q[:, None, 1] - O[None, :, 1]), 1) if len(q) < 4e4 else cKDTree(np.concatenate([O + (np.roll(O, -1, 0) - O) * t for t in np.linspace(0, 1, 9)[:-1]])).query(q)[0]
            v_ = np.min([np.abs(np.sin(a - b)) * r for b in ce], 0); c = mixc(c, hx('dfe6f6'), ss(.026, .020, v_) * (r > .05)); c = mixc(c, INK, .9 * (ss(.007, .003, np.abs(v_ - .024)))); c = mixc(c, hx('dfe6f6'), ss(.052, .046, ed)); c = mixc(c, INK, .9 * ss(.007, .003, np.abs(ed - .050)))
            return c
        return g
    for x in (1, -1):
        for O, ce, z, t in ((up, (1.28, .98, .70, .42), Z - .03, .20), (lo, (-.25, -.62, -.98), Z, .10)):
            Q = O * [x, 1]; Q = Q if (np.roll(Q, -1, 0)[:, 0] * Q[:, 1] - Q[:, 0] * np.roll(Q, -1, 0)[:, 1]).sum() < 0 else Q[::-1]; s.loft(Q, bev(.012, .005), 'a8d8ff', (0, 0, z), ry(x * t), 'w', fn=fn(ce, np.array([.06, 0]), O), gloss=.55, op=.3)
        s.part('hub%d' % x, lambda p, x=x: ellipsoid(p, (x * .07, .0, Z - .01), (.055, .13, .055)), 'cdd6ea', gloss=.95, hard=False, fine=.02)
    return s
