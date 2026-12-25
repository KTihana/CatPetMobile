"""Clothes grown out of the cat's own body:  python tools/blender/garment.py knit:adult:std ...  (add paint to colour them)
The cloth is the body's surface pushed outwards and cut at neck, hem and cuffs, with the body's own bones, so it bends with the cat."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from prop import *
import cat_build as B
from cat_shape import field, STAGES
G_ = {}
def ss32(a, b, x): return ss(a, b, x).astype(F)
SIZES = [(a, b) for a in ('kitten', 'teen', 'adult') for b in ('std', 'fluff')]
class Bits:
    """Small things laid on cloth or neck. at(): the skin point seen from inside the chest in some direction."""
    def __init__(s, f, th=0.):
        I = s.I = f.info; s.f = f; S = I['S']; s.k = S['r'] / .285 * (.80 if f.info['stage'] == 'kitten' else 1); s.nb, s.nt, s.ch, s.hip = I['nb'], I['nt'], I['ch'], I['hip']; s.ax = (s.nt - s.nb) / np.linalg.norm(s.nt - s.nb); s.fr = np.array([-s.ax[2] * -1, 0, -s.ax[0]]); s.fr /= np.linalg.norm(s.fr); s.th = th; s.S = S; s.L = np.linalg.norm(s.nt - s.nb)
    def tor(s, p): return s.f.parts(p.astype(F))['torso']
    def cast(s, o, d, th=0.):
        o, d = np.atleast_2d(np.asarray(o, float)), np.atleast_2d(np.asarray(d, float)); d = d / np.linalg.norm(d, axis=1)[:, None]; lo, hi = np.zeros(len(d)), np.full(len(d), .8)
        for _ in range(22): m = (lo + hi) / 2; i = s.tor(o + d * m[:, None]) < th; lo = np.where(i, m, lo); hi = np.where(i, hi, m)
        return o + d * lo[:, None]
    def ring(s, u, th, n=48, lean=0.):
        """Points round the neck, u metres above its root; lean drops the front."""
        t = np.arange(n) * 2 * math.pi / n; o = s.nb + s.ax * u; d = np.outer(np.cos(t), s.fr - s.ax * lean) + np.outer(np.sin(t), [0, 1., 0]) + np.outer(np.cos(t) < 0, s.ax * lean) * np.abs(np.cos(t))[:, None]; return s.cast(np.tile(o, (n, 1)), d, th)
    def front(s, down, y=0., th=0.):
        """A point on the chest: metres below the collar, y to the side."""
        down, y = np.broadcast_arrays(np.atleast_1d(np.asarray(down, float)), np.atleast_1d(np.asarray(y, float))); z0 = s.nb[2] - .02; o = np.stack([np.full(len(down), s.ch[0] - .05), y * .6, z0 - down], 1); d = np.stack([np.ones(len(down)), y * .4 / .3, -.25 * np.ones(len(down))], 1); return s.cast(o, d, th)
def beads(P, r):
    from scipy.spatial import cKDTree
    t = cKDTree(P); R = np.broadcast_to(np.asarray(r, float), (len(P),))
    def g(p): q = p.reshape(-1, 3); d, i = t.query(q, k=min(3, len(P))); return (d - R[i]).min(1).reshape(p.shape[:-1]).astype(F)
    return g
def links(P, a, b, r, close=True):
    """A real chain: stretched rings, every second one turned."""
    from scipy.spatial import cKDTree
    P = np.asarray(P, float); n = len(P); T = np.roll(P, -1, 0) - np.roll(P, 1, 0) if close else np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; C = P.mean(0); O = P - C; O -= T * (O * T).sum(1)[:, None]; O /= np.linalg.norm(O, axis=1)[:, None]; W = np.cross(T, O); t = cKDTree(P)
    def g(p):
        q = p.reshape(-1, 3); _, i = t.query(q, k=min(4, n)); best = np.full(len(q), 9.)
        for j in range(i.shape[1]): e = i[:, j]; v_ = q - P[e]; x = (v_ * T[e]).sum(1); y = (v_ * W[e]).sum(1); z = (v_ * O[e]).sum(1); m = e % 2 == 1; y, z = np.where(m, z, y), np.where(m, y, z); best = np.minimum(best, np.sqrt((np.hypot(np.maximum(np.abs(x) - a, 0), y) - b) ** 2 + z ** 2) - r)
        return best.reshape(p.shape[:-1]).astype(F)
    return g
class Garment:
    """thick, hem (0 rump .. 1 chest), sleeve (1 elbow .. 2 wrist), neck (share of the neck), cuff (how fat the rolled edges are).
    puff: quilted rolls. adds(bits) -> extra pieces (name, field, colour, paint, gloss, softness)."""
    def __init__(s, id, col, thick=.030, hem=.14, sleeve=1.55, neck=.55, cuff=.020, res=.028, fn=None, extra=None, adds=None, puff=0, neckcuff=1.3, base=True, size=512, line=.85, sway=None): s.__dict__.update(locals())
    def clay(s, f):
        I = f.info; S, J = I['S'], I['J']; hip, ch = I['hip'], I['ch']; hx_ = hip[0] + (ch[0] - hip[0]) * s.hem; ax = I['nt'] - I['nb']; L = np.linalg.norm(ax); ax = v(*(ax / L)); nb = v(*I['nb']); k = S['r'] / .285
        def roll(e, c=1): return s.thick * k + s.cuff * k * c * np.exp(-((e - .030) / .026) ** 2)                 # e: how far inside the edge
        def torso(p):
            a = f.parts(p)['torso']; e1 = p[..., 0] - hx_; up = (p - nb) @ ax; front = p[..., 0] > ch[0] - S['r'] * .9; e2 = np.where(front, s.neck * L - up, 9).astype(F)
            t = np.maximum(roll(e1), roll(e2, s.neckcuff)); t = t + s.puff * k * np.abs(np.sin(e1 / (.105 * k) * math.pi)) ** .6 * ss32(.05, .10, np.minimum(e1, e2)) if s.puff else t
            d = a - t; d = smax(d, -e1, .014); return smax(d, np.where(front, -e2, -1).astype(F), .014)
        def sleeve(p, key):
            o, kn, ank, paw = J[key]; i = int(s.sleeve); a, b = [v(*q) for q in ((kn, ank) if i else (o, kn))]; e = b - a; l = np.sqrt(e @ e); e = e / l; t = (s.sleeve - i) * l; m = t - (p - a) @ e; d = f.parts(p)[key] - roll(m); d = d if i else smax(d, capsule(p, o, b, S["lr"] * 1.95, S["lr"] * 1.75).astype(F), .012); return smax(d, -m.astype(F), .014)
        return dict(torso=torso, fl=lambda p: sleeve(p, 'fl'), fr=lambda p: sleeve(p, 'fr'))
    def pieces(s, f):
        if not hasattr(s, '_pc') or s._pc[0] is not f: s._pc = (f, s.adds(Bits(f, s.thick * f.info['S']['r'] / .285)) if s.adds else [])
        return s._pc[1]
    def full(s, f):
        c = s.clay(f); A = s.pieces(f)
        def g(p):
            d = None
            if s.base:
                d = c['torso'](p)
                if s.sleeve > 0: d = smin(smin(d, c['fl'](p), .06), c['fr'](p), .06)
                if s.extra: d = s.extra(p, d, f)
            for a in A: e = a[1](p).astype(F); d = e if d is None else smin(d, e, a[5])
            return d
        return g
    def build(s, stage, var):
        f = field(stage, var); g = s.full(f); k = .86 if stage == 'kitten' else 1; lo, hi = f.lo - .08, f.hi + .08
        if not s.base:                                                                                    # small things: look for them first, then use a fine grid
            x = [np.arange(lo[i], hi[i], .03, dtype=F) for i in range(3)]; G = np.stack(np.meshgrid(*x, indexing='ij'), -1).reshape(-1, 3); G = G[(G[:, 0] > f.info['hip'][0]) & (G[:, 2] < f.info['H'][2])]; m = g(G) < .03; lo, hi = G[m].min(0) - .03, G[m].max(0) + .03
        P, Q = mesh(g, lo, hi, s.res * k, 1, 3)
        if s.base and not s.adds: P, Q = largest(P, Q)
        N = normals(g, P, s.res); I = f.info; bn = B.bones(I); names = [b[0] for b in bn]; W = s.follow(f, stage, var, P, Q, names)
        for h in ('Head', 'Ear_L', 'Ear_R'): W[:, names.index('Neck')] += W[:, names.index(h)]; W[:, names.index(h)] = 0                              # cloth never follows the face
        for h in [n for n in names if n.startswith('Tail') or n.startswith('BackPaw') or n.startswith('Hock')]: W[:, names.index('Pelvis')] += W[:, names.index(h)]; W[:, names.index(h)] = 0
        A = s.pieces(f) if not s.base else []; stiff = np.zeros(len(P), bool); ref = 0
        if A:                                                                                             # bells, bows and charms hang from one point: they never stretch
            E = np.stack([a[1](P.astype(F)) for a in A], 1).argmin(1); stiff = np.array([a[0].startswith(('bell', 'charm', 'loop', 'tail', 'knot', 'oring', 'end')) and s.id not in ('scarf',) for a in A])[E]; 
            if stiff.any() and not stiff.all():
                from scipy.spatial import cKDTree
                j = np.flatnonzero(~stiff); d, i = cKDTree(P[j]).query(P[stiff]); ref = int(j[i[d.argmin()]]); W[stiff] = W[ref]
        bi, bw = B.four(W); c = check(P, Q); sp = W[:, [names.index(n) for n in ('Pelvis', 'Spine_01', 'Spine_02', 'Chest')]].sum(1); tn = normals(lambda p: f.parts(p)['torso'], P, .03); K = [('belly', tn * (I['S']['r'] * .2 * sp)[:, None]), ('over', tn * .045 * k)]; K = [(n_, np.where(stiff[:, None], v_[ref], v_)) for n_, v_ in K]
        if s.sway: w = s.sway(P, Bits(f)); K += [('sway', np.array([0, .16, 0]) * w[:, None])]
        dz = lambda z: .012 + .022 * np.log1p(np.exp(np.clip((z - .012) / .022, -40, 40))); lay = P[:, 2] < .16; P2 = P.copy(); P2[lay, 2] = dz(P[lay, 2])      # on short legs cloth lies on the floor, not in it
        for i, (n_, v_) in enumerate(K):
            if n_ == 'over': v_ = v_.copy(); m = lay | (P[:, 2] + v_[:, 2] < .16); v_[m, 2] = dz(P[m, 2] + v_[m, 2]) - P2[m, 2]; K[i] = (n_, v_)
        ao = occlusion(g, P, N, .10); P = P2; np.savez_compressed(f'build/art/{s.id}_{stage}_{var}.npz', P=P, Q=Q, N=N, bi=bi, bw=bw, ao=ao, line=np.full(len(P), s.line), rim=np.clip(ao, 0, 1), names=names, parents=[b[1] or '' for b in bn], bh=[b[2] for b in bn], bt=[b[3] for b in bn], keys=np.stack([x[1] for x in K]), key_names=[x[0] for x in K], edges=creases(P, Q, .7)); print(s.id, stage, var, c, flush=True)
    def follow(s, f, stage, var, P, Q, names):
        """Cloth moves with the very skin under it, so nothing pokes through when the cat sits or curls."""
        from scipy.spatial import cKDTree
        c = np.load(f'build/art/cat_{stage}_{var}.npz', allow_pickle=True); assert list(c['names']) == list(names); W0 = np.zeros((len(c['P']), len(names)), F); np.put_along_axis(W0, c['bi'].astype(int), c['bw'].astype(F), 1); keep = W0[:, [names.index(n) for n in ('Head', 'Ear_L', 'Ear_R')]].sum(1) < .6; p, W0 = c['P'][keep], W0[keep]
        d, i = cKDTree(p).query(P, k=6); w = 1 / (d + .004) ** 2; W = (W0[i] * (w / w.sum(1, keepdims=True))[..., None]).sum(1).astype(F); return B.blur(P, Q, W, 3, np.zeros(len(P), bool))
    def paint(s, stage, var, size=None):
        b = Bake(f'build/art/{s.id}_{stage}_{var}.npz', size or s.size); f = field(stage, var); P, N = b.P, b.N; p = P.astype(F); I = f.info; J = I['J']; n = len(P); A = s.pieces(f); alpha = np.ones(n); w = .0042; col = np.zeros((n, 3)); who = np.full(n, -1)
        k = I['S']['r'] / .285
        if s.base:
            c = s.clay(f); D = np.stack([c[q](p) for q in ('torso', 'fl', 'fr')], 1); own = D[:, :3 if s.sleeve > 0 else 1].argmin(1); base_d = D[:, :3 if s.sleeve > 0 else 1].min(1)
            hip, ch = I['hip'], I['ch']; hx_ = hip[0] + (ch[0] - hip[0]) * s.hem; ax = I['nt'] - I['nb']; L = np.linalg.norm(ax); up = (P - I['nb']) @ (ax / L); e1 = P[:, 0] - hx_; front = P[:, 0] > ch[0] - I['S']['r'] * .9; e2 = np.where(front, s.neck * L - up, 9.); along = e1.copy(); rad = np.linalg.norm(P - I['nb'], axis=1); q_ = ss(.10, .38, e1); along = along * (1 - q_) + (ch[0] - hx_ + .06 - rad) * q_; zc = hip[2] + (ch[2] - hip[2]) * np.clip((P[:, 0] - hip[0]) / (ch[0] - hip[0]), 0, 1); ang = np.arctan2(P[:, 1], P[:, 2] - zc); ro = ang * I['S']['r']; edge = np.minimum(e1, e2)
            for j, key in ((1, 'fl'), (2, 'fr')):
                o, kn, ank, paw = J[key]; i = int(s.sleeve); a, q = (kn, ank) if i else (o, kn); e = q - a; l = np.linalg.norm(e); e /= l; m = own == j; al = (P[m] - a) @ e; edge[m] = (s.sleeve - i) * l - al; along[m] = al + 3; r = P[m] - a - al[:, None] * e; ro[m] = np.arctan2(r[:, 1], r[:, 0]) * .13
            mid = np.where(front & (P[:, 2] < I['nb'][2] + .08), np.abs(P[:, 1]), np.where(np.abs(ang) > 2.0, np.abs(P[:, 1]), 9.))                                    # distance from the front opening
            d = dict(P=P, N=N, along=along / k, round=ro / k, edge=edge / k, e1=e1 / k, e2=e2 / k, own=own, x=P[:, 0], up=up / k, front=front, I=I, b=b, dorsal=ang, mid=mid / k, back=np.stack([ro / k, (P[:, 0] - (hip[0] * .45 + ch[0] * .55)) / k], 1), chest=np.stack([P[:, 1] / k, (P[:, 2] - ch[2] + .06) / k], 1), onback=(np.abs(ang) < 1.5) & (own == 0) & ~(front & (P[:, 2] < I['nb'][2])), onchest=front & (own == 0) & (N[:, 0] > .1), k=k)
            col = np.tile(hx(s.col), (n, 1)); col = s.fn(d, col) if s.fn else col; col = b.dabs(col, np.where((own > 0)[:, None], [[0, 0, 1.]], [[1., 0, .15]]), step=.016, long=2.0, op=.22, val=.05, seed=5, crisp=np.ones(n, bool))
            for lim in ([.064 + s.cuff * .3] if s.cuff > .008 else [.022]): col += (INK - col) * ((1 - ss(w * .4, w * .4 + b.px(), np.abs(edge / k - lim))) * .85)[:, None]
            if s.sleeve > 0: q = np.sort(D, 1); m = np.abs(P[:, 2] - (ch[2] - .02)) < .16; col += (INK - col) * ((1 - ss(w * .5, w * .5 + b.px(), (q[:, 1] - q[:, 0]))) * m * .8)[:, None]
        else: base_d = np.full(n, 9.)
        if A:
            E = np.stack([a[1](p) for a in A], 1); i = E.argmin(1); m = E.min(1) < base_d + (.002 if s.base else 0); who[m] = i[m]
            for j, a in enumerate(A):
                m = who == j
                if m.any(): q = np.tile(hx(a[2]), (m.sum(), 1)); q = a[3](P[m], N[m], q) if a[3] else q; col[m] = q; alpha[m] = 1 - .5 * a[4]
            H = np.sort(np.concatenate([E, base_d[:, None]], 1), 1); g = H[:, 1] - H[:, 0]; near = np.sort(E, 1)[:, 0]; col += (INK - col) * ((1 - ss(w * .5, w * .5 + b.px(), g)) * (near < .02) * .85)[:, None]
        ao = b.at(b.d['ao']); col = warm_ao(col, ao, np.array([.60, .38, .48]), .55); b.save(np.concatenate([np.clip(col, 0, 1), alpha[:, None]], 1), f'assets/models/paint_{s.id}_{stage}_{var}.png')
def ribs(d, c, lim=.070, step=.030, dark=.62):
    """Ribbing at every edge."""
    m = d['edge'] < lim; q = np.abs(d['round'] / step - np.floor(d['round'] / step) - .5) * 2; k = ss(.62, .95, q) * m; return c * (1 - k[:, None] * (1 - np.array([dark, dark * .92, dark * 1.05])))
def stitches(d, c, cell=.030, amt=1.0):
    """Little V stitches in rows; c is already coloured."""
    k = d['round'] / (cell * .95); fr = np.abs(k - np.floor(k) - .5) * 2; r = d['along'] / cell + .5 * fr; e = np.abs(r - np.floor(r) - .5) * 2; m = (d['edge'] > .075) * amt; return c * (1 - ((ss(.74, .96, e) * .42 + ss(.88, 1, fr) * .38 + ss(.14, 0, fr) * .22) * m)[:, None] * np.array([.75, .95, .70]))
def rows(d, cell=.030): k = d['round'] / (cell * .95); fr = np.abs(k - np.floor(k) - .5) * 2; return np.floor(d['along'] / cell + .5 * fr), np.floor(k)
def garment(f): G_[f.__name__] = f(); return f
# ---------------------------------------------------------------- drawing helpers, all in metres of an adult
def star2(u, v_, r, n=5, k=.42, e=.06): an = np.arctan2(u, v_); rr = np.hypot(u, v_); m = np.pi / n; q = np.abs(np.mod(an, 2 * m) - m) / m; return ss(1 + e, 1 - e, rr / (r * (k + (1 - k) * q ** 1.6) + 1e-9))
def hrt(u, v_, r, e=.05): x, y = u / r, v_ / r + .10; return ss(e, -e, (x * x + y * y - .62) ** 3 - 1.5 * x * x * y ** 3)
def ln(d, w=.004): return ss(w + .002, w, np.abs(d))
def dot(u, v_, r): return ss(r + .003, r - .001, np.hypot(u, v_))
def zone(d, w, frm=9): return (d['mid'] < w) * 1.
def buttons(col, n=4, r=.017, gap=.055, start=.02, gloss=.7):
    def a(B): return [('btn', beads(B.front(np.arange(n) * gap * B.k + start * B.k, 0, B.th + .006), r * B.k), col, None, gloss, .004)]
    return a
def strings(col, tip, y=.045, L=.16):
    def a(B):
        o = []
        for s in (1, -1): P = B.front(np.linspace(.0, L, 9) * B.k, s * (y + np.linspace(0, .012, 9)) * B.k, B.th + .012); o.append(('str%d' % s, (lambda P: lambda p: chain(p, P, [.0105 * B.k] * 9, .004))(P), col, None, 0, .004)); o.append(('tip%d' % s, (lambda q: lambda p: ellipsoid(p, tuple(q), (.016 * B.k, .016 * B.k, .026 * B.k)))(P[-1] - [0, 0, .015]), tip, None, .7, .003))
        return o
    return a
def hood(col, lining=None):
    def a(B): k = B.k; c = B.ch + np.array([-.15 * k, 0, B.S['r'] * .92]); return [('hood', lambda p: smin(ellipsoid(p, tuple(c), (.165 * k, .200 * k, .092 * k)), ellipsoid(p, tuple(c + [-.13 * k, 0, -.01]), (.14 * k, .145 * k, .080 * k)), .06), col, lambda P, N, q: q * (1 - .22 * ss(.7, .95, np.sin((P[:, 0] - c[0]) * 60 + 5 * np.abs(P[:, 1]))))[:, None], 0, .035)]
    return a
def both(*fs): return lambda B: [q for f in fs for q in f(B)]
def openfront(w, depth=.016):
    """The two halves of a jacket stand proud of the shirt beneath."""
    def e(p, d, f): I = f.info; k = I['S']['r'] / .285; r = p[..., 0] > I['ch'][0] - I['S']['r'] * .9; zc = I['ch'][2]; low = p[..., 2] < zc; return d + depth * k * ss32((w + .010) * k, (w - .010) * k, np.abs(p[..., 1])) * (r | low)
    return e
def plaid(d, a, b, c, l, cell=.085):
    u, v_ = np.mod(d['round'] / cell, 1), np.mod(d['along'] / cell, 1); q = np.tile(hx(a), (len(u), 1)); m1, m2 = np.abs(u - .5) < .25, np.abs(v_ - .5) < .25; q = mixc(q, hx(b), .55 * m1 + .0); q = mixc(q, hx(b), .55 * m2); q = mixc(q, hx(c), .8 * (m1 & m2)); return mixc(q, hx(l), .75 * (np.abs(u - .06) < .025) + .75 * (np.abs(v_ - .06) < .025))
@garment
def knit():
    def fn(d, c):
        r, k = rows(d); a = d['own'] > 0; cream, blue, red = hx('fbeed6'), hx('3f6f9e'), hx('d9533f')
        band = np.mod(r - 4, 17); m = (band >= 1) & (band <= 7); c = mixc(c, cream, m * 1.); hrt_ = np.mod(k, 9) - 4; z = band - 1; ah = np.abs(hrt_); pat = m & (((z >= 1) & (z <= 5)) & (ah <= np.array([0, 1, 2, 3, 3, 2])[np.clip(z, 0, 5).astype(int)]) & ~((z == 5) & (ah == 0)))
        c = mixc(c, red, pat * 1.); c = mixc(c, cream, ((band == 9) | (band == 16)) * (np.mod(k, 2) == 0) * 1.); e = d['edge'] < .075; c = mixc(c, hx('2f567f'), e * 1.); return ribs(d, stitches(d, c))
    return Garment('knit', '4f86b8', thick=.032, cuff=.024, sleeve=1.30, fn=fn, size=768)
@garment
def hoodie():
    def fn(d, c): e = d['edge'] < .070; c = mixc(c, hx('e58aa0'), e * 1.); u, v_ = d['back'].T; c = mixc(c, hx('fff6ea'), hrt(u, v_, .085) * d['onback']); return ribs(d, c, .066, .020, .74)
    return Garment('hoodie', 'f7b3c2', thick=.034, cuff=.020, sleeve=1.45, fn=fn, adds=both(hood('f7b3c2'), strings('fff6ea', 'e2b34e')))
# ---- Y2K
@garment
def track():
    def fn(d, c):
        e = d['edge'] < .070; c = mixc(c, hx('d63f86'), e * 1.); st = np.where(d['own'] > 0, np.abs(np.abs(d['round']) - .13), np.abs(np.abs(d['dorsal']) - 1.25) * .285); c = mixc(c, hx('ffffff'), ((st < .034) & (np.abs(st - .017) > .005)) * (~e) * 1.); u, v_ = d['back'].T; c = mixc(c, hx('fff3b8'), star2(u, v_, .10) * d['onback']); c = mixc(c, INK, .8 * ln(np.abs(star2(u, v_, .112) - .5) * .02, .003) * 0); z = d['mid']; c = mixc(c, hx('dfe4f2'), (z < .011) * 1.); return ribs(d, mixc(c, INK, .85 * ln(z - .013, .003) + .7 * (z < .011) * (np.mod(d['P'][:, 2] / .014, 1) < .3)), .064, .020, .74)
    return Garment('track', 'f06fae', thick=.034, cuff=.020, sleeve=1.45, fn=fn, adds=both(hood('f06fae'), lambda B: [('pull', lambda p: ellipsoid(p, tuple(B.front(.03 * B.k, 0, B.th + .012)[0]), (.012, .016 * B.k, .026 * B.k)), 'dfe4f2', None, .9, .003)]))
@garment
def puffer():
    def fn(d, c): q = np.mod(d['e1'] / .105, 1); s_ = np.abs(q - .5) * 2; c = mixc(c, hx('f4f7ff'), ss(.55, .15, s_)); c = mixc(c, hx('8d97b8'), .85 * ss(.70, .95, s_)); c = mixc(c, hx('b9a6ff'), .35 * ss(.3, .9, np.sin(d['round'] * 14))); e = d['edge'] < .05; c = mixc(c, hx('6f7aa5'), e * 1.); z = d['mid']; c = mixc(c, hx('ff6fc0'), (z < .014) * 1.); return mixc(c, INK, .85 * ln(z - .016, .003) + .8 * ln((.5 - np.abs(q - .5)) * .105, .0025) * (d['edge'] > .05))
    return Garment('puffer', 'cdd5e8', thick=.040, hem=.30, sleeve=0, neck=.75, cuff=.014, puff=.026, fn=fn)
@garment
def tee_star():
    def fn(d, c):
        c = mixc(c, hx('6fd6f2'), ((d['own'] > 0) | (d['edge'] < .028)) * 1.); 
        for q, on in ((d['back'], d['onback']), (d['chest'], d['onchest'])): u, v_ = q.T; k = .125 if on is d['onback'] else .085; c = mixc(c, INK, star2(u, v_, k * 1.12, 4, .27) * on); c = mixc(c, hx('ff5fb8'), star2(u, v_, k, 4, .25) * on); c = mixc(c, hx('fff3a8'), star2(u - k * .75, v_ - k * .6, k * .38, 4, .25) * on); c = mixc(c, INK, .9 * ln(np.hypot(u / 1.5, v_ * 1.3) - k * .62, .004) * on * (np.abs(v_ + .3 * u) < k * .55) * (star2(u, v_, k, 4, .25) < .5))
        return c
    return Garment('tee_star', 'f7f4ff', thick=.022, hem=.34, sleeve=.80, neck=.42, cuff=.006, fn=fn)
@garment
def raglan():
    def fn(d, c):
        sl = (d['own'] > 0) | (d['edge'] < .026); c = mixc(c, hx('25222c'), sl * 1.); u = d['round']; v_ = np.where(d['own'] > 0, -d['edge'] + .24, d['e1']); f_ = lambda a, h: h + .055 * np.abs(np.mod(u / .105 + a, 1) - .5) * 2 + .055 * np.abs(np.mod(u / .067 + a * 2 + .06 * np.sin(v_ * 40), 1) - .5) * 2; al = np.where(d['own'] > 0, d['edge'], d['e1'])
        for h, k in ((.105, INK), (.092, hx('e23b2e')), (.050, hx('ff8a2a')), (.005, hx('ffd84a'))): c = mixc(c, k, ss(.004, -.002, al - f_(.1, h)) * 1.)
        return c
    return Garment('raglan', 'f3efe6', thick=.024, hem=.24, sleeve=1.25, neck=.45, cuff=.006, fn=fn)
# ---- Goth and grunge
@garment
def cardi_goth():
    def fn(d, c): z = d['mid']; r, k = rows(d, .036); c = mixc(c, hx('6d1f33'), 1. * (np.mod(r, 6) < 1)); e = (d['edge'] < .075) | (z < .052); c = mixc(c, hx('2a2430'), e * 1.); c = ribs(d, stitches(d, c, .036)); c = mixc(c, hx('16131c'), .9 * dot(np.mod(d['round'] / .30, 1) * .30 - .12, np.mod(d['along'] / .37 + .3, 1) * .37 - .16, .024) * (np.abs(d['dorsal']) < 2)); c = mixc(c, hx('8d8794'), (z < .010) * 1.); return mixc(c, INK, .85 * ln(z - .012, .003) + .8 * ln(z - .052, .003))
    return Garment('cardi_goth', '4a4452', thick=.038, hem=.04, sleeve=1.55, neck=.42, cuff=.022, fn=fn, adds=buttons('b9b2a4', 3, .018, .060))
@garment
def turtle():
    def fn(d, c): q = np.abs(np.mod(d['round'] / .036, 1) - .5) * 2; c = c * (1 - .42 * ss(.55, .95, q))[:, None]; return mixc(c, hx('4a1220'), .6 * (d['edge'] < .055))
    return Garment('turtle', '7a2036', thick=.028, hem=.12, sleeve=1.60, neck=.95, cuff=.022, neckcuff=1.9, fn=fn)
@garment
def flannel():
    def fn(d, c): z = d['mid']; c = plaid(d, 'd23a3f', '5a2432', '2a1c28', 'f6e2c0', .125); t = z < .062; c = mixc(c, hx('2f2a38'), t * 1.); u, v_ = d['chest'].T; c = mixc(c, hx('e9e2d2'), t * d['onchest'] * (star2(u, v_ - .01, .042) + ln(np.hypot(u, v_ - .01) - .050, .004))); return mixc(c, INK, .9 * ln(z - .064, .004) + .7 * ln(d['edge'] - .030, .003))
    return Garment('flannel', 'b3262f', thick=.036, hem=.02, sleeve=1.50, neck=.40, cuff=.006, fn=fn, extra=openfront(.062))
@garment
def vest_velvet():
    def lace(p, d, f): return d
    def fn(d, c): u, a = d['round'], d['along']; dm = np.sin(u * 42) * np.sin(a * 42); c = mixc(c, hx('6b2350'), .8 * ss(.45, .6, dm)); L = d['edge'] < .062; sc = np.abs(np.mod(u / .040, 1) - .5); c = mixc(c, hx('1a141f'), L * 1.); c = mixc(c, hx('efe6ea'), L * .9 * (ln(np.hypot(sc * .040, d['edge'] - .020) - .014, .0025) + dot(sc * .04, d['edge'] - .046, .006))); z = d['mid']; c = mixc(c, hx('c9a45a'), .95 * ln(np.abs(np.mod(d['P'][:, 2] / .05, 1) - .5) * .05 * 1.6 - z * .9, .0035) * (z < .034)); return mixc(c, INK, .85 * ln(z - .038, .003))
    return Garment('vest_velvet', '451a3c', thick=.026, hem=.20, sleeve=0, neck=.48, cuff=.008, fn=fn)
# ---- Skater
def pocket(d, c, dark, w=.105, top=.34, bot=.10): return c
@garment
def hoodie_skate():
    def fn(d, c):
        e = d['edge'] < .070; c = mixc(c, hx('23262f'), e * 1.); u, v_ = d['back'].T; on = d['onback']; c = mixc(c, INK, dot(u, v_, .128) * on); c = mixc(c, hx('ffc93c'), dot(u, v_, .118) * on)
        for s in (1, -1): c = mixc(c, INK, on * (ln((u - s * .045) - (v_ - .028), .007) + ln((u - s * .045) + (v_ - .028), .007)) * (np.hypot(u - s * .045, v_ - .028) < .028)); c = mixc(c, hx('ffc93c'), 0 * u)
        c = mixc(c, INK, on * ln(np.hypot(u, v_ + .005) - .062, .007) * (v_ < -.028)); lp = d['own'] > 0; c = mixc(c, hx('e2683c'), lp * (np.abs(d['edge'] - .115) < .018) * 1.); return ribs(d, c, .066, .020, .74)
    return Garment('hoodie_skate', '39404d', thick=.038, cuff=.020, sleeve=1.50, hem=.06, fn=fn, adds=both(hood('39404d'), strings('f1e4c8', 'e2683c')))
@garment
def jacket_skate():
    def fn(d, c): z = d['mid']; c = mixc(canv(d, c), hx('4a5236'), (d['edge'] < .055) * 1.); t = z < .066; c = mixc(c, hx('f1ead8'), t * 1.); u, v_ = d['chest'].T; c = mixc(c, hx('e2683c'), t * d['onchest'] * star2(u, v_ - .01, .048)); u, v_ = d['back'].T; on = d['onback']; c = mixc(c, hx('f1ead8'), on * (np.abs(v_ - .02) < .055) * (np.abs(u) < .13)); c = mixc(c, hx('c8503f'), on * (np.abs(v_ - .02) < .046) * (np.abs(u) < .12) * (np.mod((u + v_) / .045, 1) < .5)); return mixc(c, INK, .9 * ln(z - .068, .004) + .7 * ln(d['edge'] - .055, .003))
    return Garment('jacket_skate', '6d7a4a', thick=.038, hem=.10, sleeve=1.55, neck=.45, cuff=.016, fn=fn, extra=openfront(.066))
def canv(d, c): return c * (1 - .10 * (np.sin(d['round'] * 420) * np.sin(d['along'] * 420) > .3))[:, None]
@garment
def vest_chore():
    def fn(d, c): z = d['mid']; c = canv(d, c); e = d['edge']; c = mixc(c, hx('f3dcae'), .9 * ln(e - .036, .0035) * (np.mod((d['round'] + d['along']) / .022, 1) < .6)); t = z < .055; c = mixc(c, hx('3c4a58'), t * 1.); a = np.abs(np.abs(d['dorsal']) - 1.35) * .285; b = d['e1'] - .16; bx = np.maximum(a - .075, np.abs(b) - .065); c = mixc(c, hx('a8763c'), (bx < 0) * .7); c = mixc(c, INK, .85 * ln(bx, .003) + .8 * ln(b - .035, .003) * (bx < 0) + .9 * ln(z - .057, .004)); return c
    return Garment('vest_chore', 'c08a4a', thick=.034, hem=.16, sleeve=0, neck=.45, cuff=.008, fn=fn, extra=openfront(.055))
# ---- Cutesy
def lacecollar(col='fffaf0', w=.085):
    def a(B):
        c0 = B.nb + B.ax * B.L * .30
        def g(p):
            q = p - c0.astype(F); u = -(q @ B.ax.astype(F)); an = np.arctan2(q[..., 1], q @ B.fr.astype(F)); r = np.sqrt((q * q).sum(-1)); ww = (w + .016 * np.abs(np.cos(an * 6))) * B.k; return smax(smax(B.f.parts(p)['torso'] - (B.th + .016), .0 - B.f.parts(p)['torso'] + B.th * .3, .004), np.maximum(u - ww, -u - .035 * B.k), .008)
        def pt(P, N, c): q = P - c0; u = -(q @ B.ax) / B.k; an = np.arctan2(q[:, 1], q @ B.fr); e = np.abs(np.mod(an * 6 / np.pi, 1) - .5); return mixc(mixc(c, hx('e8a0b0'), .8 * dot(e * .06, u - w * .86, .008) + .75 * ln(u - w * .52, .003) * (np.mod(an * 24, 1) < .6)), hx('e3cfd6'), .5 * (np.sin(an * 70) * np.sin(u * 300) > .4))
        return [('collar', g, col, pt, 0, .004)]
    return a
@garment
def cardi_lace():
    def fn(d, c): z = d['mid']; r, k = rows(d, .030); c = mixc(c, hx('fff6ea'), 1. * (np.mod(r, 7) == 3) * (np.mod(k, 4) < 2)); e = (d['edge'] < .070) | (z < .045); c = mixc(c, hx('f4a9b8'), e * 1.); c = ribs(d, stitches(d, c)); return mixc(c, INK, .85 * ln(z, .003) + .8 * ln(z - .045, .003))
    return Garment('cardi_lace', 'f9c9d2', thick=.032, hem=.14, sleeve=1.45, neck=.42, cuff=.020, fn=fn, adds=both(lacecollar(), lambda B: [('btn', beads(B.front((np.arange(3) * .055 + .085) * B.k, 0, B.th + .006), .018 * B.k), 'fffaf0', None, .9, .004)]))
@garment
def tunic():
    def ruf(p, d, f):
        I = f.info; k = I['S']['r'] / .285; hx_ = I['hip'][0] + (I['ch'][0] - I['hip'][0]) * .02; e = (p[..., 0] - hx_) / k; zc = I['hip'][2]; a = np.arctan2(p[..., 1], p[..., 2] - zc); return d - k * (ss32(.13, .0, e) * (.030 + .024 * np.sin(a * 13)) + np.exp(-((e - .15) / .012) ** 2) * -.010)
    def fn(d, c): e = d['e1']; c = mixc(c, hx('fff6ea'), (e < .13) * 1.); c = mixc(c, hx('d9a8e0'), .5 * (e < .13) * ss(.3, .9, np.sin(d['dorsal'] * 13 + 3.1))); c = mixc(c, hx('ffffff'), .9 * dot(np.mod(d['round'] / .062, 1) * .062 - .031, np.mod(d['along'] / .062 + .5 * np.mod(np.floor(d['round'] / .062), 2), 1) * .062 - .031, .010) * (e > .14)); c = mixc(c, hx('b48ad0'), (np.abs(e - .142) < .012) * 1.); return mixc(c, INK, .8 * ln(e - .128, .003))
    return Garment('tunic', 'd9c2f0', thick=.028, hem=.02, sleeve=.62, neck=.42, cuff=.012, fn=fn, extra=ruf, adds=lacecollar('fff6ea', .060))
@garment
def knit_berry():
    def fn(d, c):
        u = np.mod(d['round'] / .15 + .5 * np.mod(np.floor(d['along'] / .13), 2), 1) * .15 - .075; w = np.mod(d['along'] / .13, 1) * .13 - .065; m = (d['edge'] > .085) & (d['P'][:, 0] < d['I']['ch'][0] + .06); b = np.maximum(np.abs(u) * (1 + .0) - .040 * np.clip(1 - ((w + .008) / .046) ** 2, 0, 1) ** .5 * (1 + .25 * np.sign(w)), -9); c = stitches(d, c); c = mixc(c, hx('e0384c'), m * ss(.003, -.001, b) * (np.abs(w + .008) < .046)); c = mixc(c, hx('fff0b0'), m * .95 * sum(dot(u - a, w - q, .0045) for a, q in ((0, 0), (.018, .015), (-.018, .015), (0, -.028), (.015, -.014), (-.015, -.014)))); c = mixc(c, hx('5f9a4c'), m * star2(u, w - .036, .030, 5, .35)); e = d['edge'] < .072; c = mixc(c, hx('e0586c'), e * 1.); return ribs(d, c)
    return Garment('knit_berry', 'fff1dc', thick=.032, hem=.12, sleeve=1.35, neck=.60, cuff=.022, fn=fn, size=768)
# ================================================================ round the neck
def band(B, u, half, th, lean=0.):
    n = (B.ax + B.fr * lean); n = n / np.linalg.norm(n); c = B.nb + B.ax * u; return lambda p: (lambda t: np.maximum(smax(t - th, np.abs((p - c.astype(F)) @ n.astype(F)) - half, .008), -t - .012 * B.k))(B.f.parts(p)['torso'])
def neckwear(id, adds, res=.0125, size=512, **k): return Garment(id, 'ffffff', base=False, adds=adds, res=res, size=size, sleeve=0, line=.5, **k)
def bowat(B, c, w, col, dark, tails=.0, tilt=0.):
    c = np.asarray(c, float); X = np.array([0, 1., 0]); Z = np.array([math.sin(tilt), 0, math.cos(tilt)]); Y = np.cross(X, Z) * -1; Y *= np.sign(Y[0]); w = w * B.k; o = []; fold = lambda P, N, q: (lambda a, b: mixc(q, hx(dark), .8 * ss(.65, .95, np.sin(b / (np.abs(a) + .25) * 9)) * (np.abs(a) > .2)))((P - c) @ X / w, (P - c) @ Z / w); L = lambda p: ((p - c.astype(F)) @ X.astype(F) / w, (p - c.astype(F)) @ Z.astype(F) / w, (p - c.astype(F)) @ Y.astype(F) / w)
    for x in (1, -1):
        def loop(p, x=x): a, b, y = L(p); a = a * x; t = np.clip(a, 0, 1.05); s_ = np.sin(np.clip(t / 1.05, 0, 1) * math.pi * .82); h = .14 + .42 * s_ ** .9; g = .12 + .18 * s_; d = (np.sqrt((b / h) ** 2 + ((y - .10) / g) ** 2) - 1) * np.minimum(h, g); return smax(np.maximum(d, -a), a - 1.02, .12) * w
        o.append(('loop%d' % x, loop, col, fold, .35, .004))
        if tails: o.append(('tail%d' % x, lambda p, x=x: (lambda q: box(np.stack([q[0], q[1], q[2]], -1), (x * .26, -tails * .5 - .1, .03), (.15, tails * .5, .05), .04, rz(x * .28)) * w)(L(p)), col, fold, .35, .004))
    o.append(('knot', lambda p: (lambda q: ellipsoid(np.stack(q, -1), (0, 0, .12), (.19, .24, .20)) * w)(L(p)), dark, None, .35, .004)); return o
U0 = .020
def collar(id, col, bell, stud=None):
    def a(B): k = B.k; u = U0 * k; f0 = B.ring(u, .03 * k, 4)[0]; c = f0 + B.fr * .026 * k - B.ax * .052 * k; o = [('band', band(B, u, .024 * k, .024 * k), col, lambda P, N, q: mixc(q, INK, .5 * ln(np.abs((P - B.nb - B.ax * u) @ B.ax) / k - .015, .0025)), .2, .004), ('bell', lambda p: ellipsoid(p, tuple(c), (.060 * k,) * 3), bell, lambda P, N, q: mixc(q, INK, .95 * (ln((P[:, 2] - c[2]) / k + .006, .0035) + dot(P[:, 1] / k, (P[:, 2] - c[2]) / k + .022, .010) * (P[:, 0] > c[0]))), .9, .003)]; return o + ([('stud', beads(B.ring(u, .024 * k, 15)[1:], .011 * k), stud, None, .9, .003)] if stud else [])
    return neckwear(id, a)
G_['collar_red_bell'] = collar('collar_red_bell', 'd4303c', 'f2bf45'); G_['collar_bell'] = collar('collar_bell', '2c2833', 'cdd3e2', 'cdd3e2')
def paisley(P, N, q):
    a, b = P[:, 1], P[:, 2] + .6 * P[:, 0]; u, w = np.mod(a / .062 + .5 * np.mod(np.floor(b / .055), 2), 1) * .062 - .031, np.mod(b / .055, 1) * .055 - .0275; r = np.hypot(u, w * 1.2 + .3 * u); return mixc(mixc(q, hx('f6efdc'), .95 * (ln(r - .017, .0028) + dot(u, w, .0055)) + .9 * dot(np.abs(u) - .031, np.abs(w) - .0275, .0045)), q[0] * .7, .0 * r)
def bandana(id, col):
    def a(B):
        k = B.k; u = U0 * k; c = B.nb + B.ax * u; fr, ax = B.fr.astype(F), B.ax.astype(F)
        def patch(p): q = p - c.astype(F); dn = -(q @ ax) / k; w = .175 * (1 - np.clip(dn, 0, .23) / .23) + .012; return smax(smax(B.f.parts(p)['torso'] - (.030 + .010 * np.sin(q[..., 1] / k * 38) * np.clip(dn / .1, 0, 1)) * k, (np.abs(q[..., 1]) / k - w) * k * .75, .008), np.maximum(-(q @ fr), np.maximum(-dn - .01, dn - .225) * k), .006)
        e = lambda P, N, q: mixc(paisley(P, N, q), hx('f6efdc'), (lambda dn, y: .9 * ln(.175 * (1 - np.clip(dn, 0, .23) / .23) - y - .010, .0035))(-((P - c) @ B.ax) / k, np.abs(P[:, 1]) / k)); bk = B.ring(u, .026 * k, 4)[2]
        o = [('patch', patch, col, e, 0, .010), ('roll', band(B, u, .026 * k, .038 * k), col, paisley, 0, .010), ('knot', lambda p: ellipsoid(p, tuple(bk), (.036 * k, .042 * k, .034 * k)), col, None, 0, .008)]
        for x in (1, -1): o.append(('end%d' % x, lambda p, x=x: capsule(p, bk, bk + np.array([-.075, x * .055, .012]) * k, .012 * k, .026 * k), col, paisley, 0, .008))
        return o
    return neckwear(id, a, .014, 384, sway=lambda P, B: ss(.02, .22, -((P - B.nb - B.ax * U0 * B.k) @ B.ax) / B.k) * ((P - B.nb) @ B.fr > 0) + ss(.02, .10, (B.ring(U0 * B.k, .03 * B.k, 4)[2][0] - P[:, 0]) / B.k))
G_['bandana_green'] = bandana('bandana_green', '2f7d5b')
def _scarf(B):
    k = B.k; u = .065 * k; y0 = .085 * k; rib = lambda P, N, q: (lambda t: mixc(q * (1 - .30 * ss(.55, .95, np.abs(np.mod(t / .024, 1) - .5) * 2))[:, None], hx('fbe6c0'), 0 * t))(np.arctan2((P - B.nb) @ B.fr, P[:, 1]) * .2 / k); c = B.nb + B.ax * u
    def tail(p, y=y0, L=.27, th=.040): q = p - c.astype(F); dn = -(q @ B.ax.astype(F)); return smax(smax(B.f.parts(p)['torso'] - th * k, np.abs(q[..., 1] - y) - .050 * k, .014), np.maximum(np.maximum(-dn, dn - L * k), -(q @ B.fr.astype(F))), .010)
    def st(P, N, q): dn = -((P - c) @ B.ax) / k; q = mixc(q, hx('fbe6c0'), 1. * (np.mod(dn / .078, 1) < .30)); q = q * (1 - .28 * ss(.6, .95, np.abs(np.mod(P[:, 1] / .020 / k, 1) - .5) * 2))[:, None]; return mixc(q, INK, .8 * (dn > .225) * ss(.30, .40, np.abs(np.mod(P[:, 1] / .025 / k, 1) - .5)))
    return [('roll', lambda p: smin(band(B, u - .022 * k, .040 * k, .062 * k)(p), band(B, u + .040 * k, .038 * k, .056 * k)(p), .012), 'c8503f', rib, 0, .02), ('tail', tail, 'c8503f', st, 0, .02)]
G_['scarf'] = neckwear('scarf', _scarf, .015, 384, sway=lambda P, B: ss(.04, .27, -((P - B.nb - B.ax * .065 * B.k) @ B.ax) / B.k) * ((P - B.nb) @ B.fr > 0) * (P[:, 1] > .02))
def tie(id, col, dark, w, bcol, tails=0., lace=False):
    def a(B): k = B.k; u = U0 * k; f0 = B.ring(u, .034 * k, 4)[0] + B.fr * .012 * k; return [('band', band(B, u, .020 * k, .022 * k), bcol, None, .2, .004)] + bowat(B, f0, w, col, dark, tails, .55)
    return neckwear(id, a, .0125, 384, sway=(lambda P, B: ss(.05, .22, -((P - B.nb - B.ax * U0 * B.k) @ B.ax) / B.k) * ((P - B.nb) @ B.fr > 0)) if tails else None)
G_['bow_red'] = tie('bow_red', 'd4303c', '8f1826', .150, '8f1826'); G_['bow_blue'] = tie('bow_blue', '8fc4ee', '5a90c4', .175, 'fff6ea', .7); G_['bow_velvet'] = tie('bow_velvet', '7a2044', '4f1230', .175, '4f1230', 1.15)
def necklace(id, rows_, col, gloss, charm=None, kind='bead', extra=None):
    def a(B):
        k = B.k; o = []
        for i, (u, r, lean) in enumerate(rows_):
            R0 = B.ring(u * k, r * k * (.8 if kind == 'bead' else 1.45), 400, lean); L = np.linalg.norm(np.diff(R0, axis=0), axis=1).sum(); st = (r * 1.9 if kind == 'bead' else r * 3.0) * k; n = max(8, int(L / st) // 2 * 2); q = np.interp(np.arange(n) / n * L, np.r_[0, np.cumsum(np.linalg.norm(np.diff(R0, axis=0), axis=1))], np.arange(400)).astype(int); P = R0[q]; o.append(('row%d' % i, beads(P, r * k) if kind == 'bead' else links(P, r * 1.0 * k, r * .80 * k, r * .40 * k), col, None, gloss, .002)); last = (R0[0], u)
        return o + (charm(B, last[0], k) if charm else [])
    return a
def flat(c, B, out, th, tilt=.45):
    """A little plate hanging on the chest: outline x, y in metres."""
    X = np.array([0, 1., 0]); Z = np.array([math.sin(tilt), 0, math.cos(tilt)]); Y = np.array([math.cos(tilt), 0, -math.sin(tilt)]); O = [tuple(q) for q in out]; return lambda p: prism(((p - c.astype(F)) @ X.astype(F), (p - c.astype(F)) @ Z.astype(F)), (p - c.astype(F)) @ Y.astype(F), O, th, .004), (X, Z)
def ch_heart(B, q, k): c = q + B.fr * .022 * k - B.ax * .082 * k; g, _ = flat(c, B, np.array(heart(.066 * k)), .013 * k); return [('charm', g, 'e8506e', None, .9, .002)]
def ch_moon(B, q, k):
    c = q + B.fr * .018 * k - B.ax * .066 * k; X = np.array([0, 1., 0]); Z = np.array([math.sin(.45), 0, math.cos(.45)]); Y = np.array([math.cos(.45), 0, -math.sin(.45)])
    def g(p): r = p - c.astype(F); x, z, y = r @ X.astype(F), r @ Z.astype(F), r @ Y.astype(F); return np.maximum(smax(np.hypot(x, z) - .058 * k, .046 * k - np.hypot(x - .026 * k, z - .012 * k), .004), np.abs(y) - .014 * k)
    return [('charm', g, 'f3e7b8', None, .9, .002)]
def ch_star(B, q, k): c = q + B.fr * .018 * k - B.ax * .072 * k; g, _ = flat(c, B, np.array(star(4, .078 * k, .028 * k)), .013 * k); return [('charm', g, 'ff8ad4', None, .9, .002)]
def ch_lock(B, q, k): c = q + B.fr * .020 * k - B.ax * .052 * k; return [('charm', lambda p: box(p, tuple(c), (.020 * k, .042 * k, .036 * k), .008 * k), 'e2b34e', lambda P, N, z: mixc(z, INK, .9 * dot(P[:, 1] / k, (P[:, 2] - c[2]) / k, .008)), .9, .002)]
G_['pearls'] = neckwear('pearls', necklace('pearls', [(.050, .0225, 0), (-.005, .0250, .10)], 'fffaf0', .95, ch_heart), .0115); G_['choker_chrome'] = neckwear('choker_chrome', necklace('choker_chrome', [(.020, .031, 0)], 'd5dcec', .95, ch_star, 'link'), .0115)
G_['chains'] = neckwear('chains', necklace('chains', [(.045, .0190, 0), (-.030, .0210, .16)], 'c9cedc', .9, ch_moon, 'link'), .0100); G_['chain_skate'] = neckwear('chain_skate', necklace('chain_skate', [(.010, .0280, .10)], 'bfc6d6', .9, ch_lock, 'link'), .0115)
def _ring(B):
    k = B.k; u = U0 * k; f0 = B.ring(u, .024 * k, 4)[0] + B.fr * .010 * k; Z = np.array([math.sin(.4), 0, math.cos(.4)]); Y = np.array([math.cos(.4), 0, -math.sin(.4)]); c = f0 - Z * .030 * k; return [('band', band(B, u, .030 * k, .022 * k), '241f2b', lambda P, N, q: mixc(q, hx('4a4456'), .8 * ln(np.abs((P - B.nb - B.ax * u) @ B.ax) / k - .020, .003)), .5, .004), ('stud', beads(B.ring(u, .022 * k, 17)[1:], .0125 * k), 'd5dae6', None, .9, .003), ('oring', lambda p: (lambda q: np.sqrt((np.hypot(q @ np.array([0, 1, 0], F), q @ Z.astype(F)) - .046 * k) ** 2 + (q @ Y.astype(F)) ** 2) - .0120 * k)(p - c.astype(F)), 'd5dae6', None, .95, .002)]
G_['choker_ring'] = neckwear('choker_ring', _ring, .0115)
# ================================================================ shoulder straps, tinted in the game
def _straps(B):
    """One band before the shoulders, one behind the arms, and a side strap to join them."""
    k = B.k; w = .027 * k; r = B.S['r']; xg = B.ch[0] - r * .92; n = B.ax + B.fr * .35; n /= np.linalg.norm(n); c = B.nb - B.ax * .045 * k; zs = B.ch[2] - .030 * k
    def split(p): return np.abs(p[..., 0] - xg) - w, np.abs((p - c.astype(F)) @ n.astype(F)) - w, np.maximum(np.maximum(np.abs(p[..., 2] - zs) - w, xg - p[..., 0]), (p - c.astype(F)) @ n.astype(F))
    def g(p): q = B.f.parts(p); a, b, d = split(p); return np.minimum(smax(q['torso'] - .020 * k, np.minimum(a, b), .006), smax(np.minimum(q['torso'], np.minimum(q['fl'], q['fr'])) - .020 * k, d, .006))
    return [('strap', g, 'e6e6e6', lambda P, N, q: mixc(q, hx('9a9a9a'), .8 * ln(np.min(np.abs(np.stack(split(P))), 0) - .008 * k, .0025) * (np.mod((P[:, 0] + P[:, 1] + P[:, 2]) / .020, 1) < .6)), 0, .004)]
def _sling(B):
    k = B.k; n = np.array([.80, .52, .18]); n /= np.linalg.norm(n); c = B.hip + (B.ch - B.hip) * .72; return [('strap', lambda p: smax(B.f.parts(p)['torso'] - .020 * k, np.abs((p - c.astype(F)) @ n.astype(F)) - .026 * k, .006), 'e6e6e6', lambda P, N, q: mixc(q, hx('9a9a9a'), .8 * ln(np.abs((P - c) @ n) / k - .018, .0025)), 0, .004)]
G_['straps'] = neckwear('straps', _straps, .016, 256); G_['sling'] = neckwear('sling', _sling, .016, 256)
if __name__ == '__main__':
    a = sys.argv[1:]; do = 'paint' if 'paint' in a else 'build'
    for q in [x for x in a if ':' in x]: i, s_, w = q.split(':'); getattr(G_[i], do)(s_, w)
