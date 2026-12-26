"""The clothes of v3, grown on the cat like those in garment.py. Built the same way: bash tools/heavy.sh bash tools/build_clothes.sh robe_gryff ...
Twins (robe_slyth, scarf_raven ...) share the model of the gryff one: once that is built, only paint them:
  bash tools/heavy.sh light "$PY" tools/blender/garment.py paint robe_slyth:adult:std ..."""
from garment import *
import garment as G, shutil
from props_wear import star2_
HOUSE = dict(gryff=('a3202e', 'f0b73c', 'fox'), slyth=('1d7a4c', 'd5dbe2', 'frog'), raven=('2650ac', 'cf9a5c', 'owl'), huffle=('f4c22e', '35303c', 'hog'))
FINE = ('btn', 'btl', 'clip', 'clasp', 'cl', 'cdial', 'str', 'tip', 'pom', 'gem', 'pull', 'bkn', 'charm', 'bow', 'cbow', 'pou', 'pov', 'rp', 'wp', 'spike', 'loop', 'ca', 'cb')
LINKS = ('clchain', 'clink')
def parts(p, q, n, name, s):
    """Which points move as one: every bead by itself, a pocket with its flap, the watch with its chain."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    if name.startswith('clink'): s._pin = p[np.argmin(np.abs(p[:, 1]))].copy(); return [(n, n + len(p), s._pin)]
    if name == 'cdial': return [(n, n + len(p), s._pin)]
    if name.startswith(('pou', 'pov', 'rp')): return []                                                    # wide and flat: these bend with the cloth, or a corner sinks in
    if name.startswith(('wp', 'ca', 'cb')) and 'bow' not in name:
        if name[-1] not in 'fb': s._pin = p.mean(0)
        return [(n, n + len(p), s._pin)]
    if name.startswith(('bow', 'cbow', 'btl', 'bkn', 'loop', 'clchain', 'str', 'tip')): return []
    E = np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 3]]]); k, l = connected_components(coo_matrix((np.ones(len(E)), (E[:, 0], E[:, 1])), (len(p), len(p)))); o = []
    if (np.diff(l) < 0).any(): return [(n, n + len(p), None)] if k == 1 else []
    for i in range(k): j = np.flatnonzero(l == i); o.append((n + int(j[0]), n + int(j[-1]) + 1, None))
    return o
def garment(f): G_[f.__name__] = f(); return f
class Cloth(Garment):
    """More cuts: hemf(a) metres to trim (+) or lengthen (-) the hem at angle a (0 spine, pi belly) · flare(e, a) extra room e metres inside the hem ·
    hollow: how deep the skirt is open from behind · thigh: drapes over the thighs · bell: wide sleeves · legs: trousers down to this point (1 knee .. 2 ankle) ·
    shine: wet or metallic cloth · of: shares the model of another garment, only the paint is its own."""
    def __init__(s, id, col, hemf=None, flare=None, hollow=0., thigh=False, bell=0., legs=0., shine=0., of=None, tuck=.046, open_=None, streak=None, **k):
        Garment.__init__(s, id, col, **k); s.streak = streak; s.open_, s.hemf, s.flare, s.hollow, s.thigh, s.bell, s.legs, s.shine, s.of, s.tuck = open_, hemf, flare, hollow, thigh, bell, legs, shine, of, tuck
    def frame(s, f):
        I = f.info; S = I['S']; hip, ch = I['hip'], I['ch']; ax = I['nt'] - I['nb']; L = np.linalg.norm(ax); return I, S, hip, ch, v(*(ax / L)), L, v(*I['nb']), S['r'] / .285, float(hip[0] + (ch[0] - hip[0]) * s.hem)
    def around(s, p, f): I, S, hip, ch, *_ = s.frame(f); zc = hip[2] + (ch[2] - hip[2]) * np.clip((p[..., 0] - hip[0]) / (ch[0] - hip[0]), 0, 1); return np.arctan2(p[..., 1], p[..., 2] - zc)
    def e1(s, p, f): I, S, hip, ch, ax, L, nb, k, hx_ = s.frame(f); e = p[..., 0] - hx_; return e - k * s.hemf(s.around(p, f)) if s.hemf else e
    def leg(s, p, f, key):
        J = f.info['J']; o, kn, ank, paw = J[key]; k = f.info['S']['r'] / .285; i = int(s.legs); a, b = [v(*q) for q in ((kn, ank) if i else (o, kn))]; e = b - a; l = np.sqrt(e @ e); return (s.legs - i) * l - (p - a) @ (e / l), k      # how far inside the trouser hem
    def body(s, p, f):
        q = f.parts(p); a = q['torso']
        return smin(smin(a, q['hl'], .10), q['hr'], .10) if s.thigh else a
    def room(s, p, f, e1): k = f.info['S']['r'] / .285; return k * s.flare(e1 / k, s.around(p, f)).astype(F) if s.flare else 0.
    def clay(s, f):
        I, S, hip, ch, ax, L, nb, k, hx_ = s.frame(f); J = I['J']
        def roll(e, c=1): return s.thick * k + s.cuff * k * c * np.exp(-((e - .030) / .026) ** 2)
        def torso(p):
            a = s.body(p, f); e1 = s.e1(p, f).astype(F); up = (p - nb) @ ax; front = p[..., 0] > ch[0] - S['r'] * .9; e2 = np.where(front, s.neck * L - up, 9).astype(F)
            t = np.maximum(roll(e1), roll(e2, s.neckcuff)) + s.room(p, f, e1); t = t + s.puff * k * np.abs(np.sin(e1 / (.105 * k) * math.pi)) ** .6 * ss32(.05, .10, np.minimum(e1, e2)) if s.puff else t; d = a - t
            if s.legs:
                for key in ('hl', 'hr'): m, _ = s.leg(p, f, key); d = smin(d, smax(f.parts(p)[key] - roll(m).astype(F), -m.astype(F), .014), .06)
                d = smax(d, -(f.parts(p)['tail'] - .012 * k), .02)
            if s.open_: d = smax(d, (k * s.open_(s.around(p, f)) - (p[..., 0] - hx_)).astype(F), .012)
            d = smax(d, -e1, .014); d = smax(d, np.where(front, -e2, -1).astype(F), .014)
            if s.hollow: d = smax(d, -np.maximum(np.maximum(a - t + s.tuck * k, e1 - s.hollow * k), .012 * k - a - .03).astype(F), .010)
            return d.astype(F)
        def sleeve(p, key):
            o, kn, ank, paw = J[key]; i = int(s.sleeve); a, b = [v(*q) for q in ((kn, ank) if i else (o, kn))]; e = b - a; l = np.sqrt(e @ e); e = e / l; m = (s.sleeve - i) * l - (p - a) @ e; d = f.parts(p)[key] - roll(m) - s.bell * k * ss32(.13, .0, m); d = d if i else smax(d, capsule(p, o, b, S["lr"] * 1.95, S["lr"] * 1.75).astype(F), .012); return smax(d, -m.astype(F), .014)
        return dict(torso=torso, fl=lambda p: sleeve(p, 'fl'), fr=lambda p: sleeve(p, 'fr'))
    def build(s, stage, var):
        if s.of: return                                                                       # the twin's model is used
        f = field(stage, var); k = .86 if stage == 'kitten' else 1; A = s.pieces(f); small = [a for a in A if a[0].startswith(FINE)]; own = (G.mesh, G.normals); cut = [0]
        def mesh_(g, lo, hi, h, *q):                                                          # buttons, chains and pockets get a finer grid of their own
            s._pc = (f, [a for a in A if a not in small]); P, Q = own[0](s.full(f), lo, hi, h, *q); s._pc = (f, A); P, Q = largest(P, Q); cut[0] = len(P); s._loose = []; s._pin = None; L = [(P, Q)]; n = len(P); x = [np.arange(lo[i], hi[i], .020 * k, dtype=F) for i in range(3)]; g3 = np.stack(np.meshgrid(*x, indexing='ij'), -1).reshape(-1, 3); near = g3[np.abs(f.parts(g3)['torso']) < .16 * k] if small else g3
            for a in small:
                m = a[1](near) < .022 * k
                if not m.any(): print('  lost', a[0]); continue
                p, q_ = own[0](a[1], near[m].min(0) - .03 * k, near[m].max(0) + .03 * k, (.0062 if a[0].startswith(LINKS) else .0125) * k, 1, 3); L.append((p, q_ + n)); s._loose += parts(p, q_, n, a[0], s); n += len(p)
            return np.concatenate([a[0] for a in L]).astype(P.dtype), np.concatenate([a[1] for a in L])
        def normals_(g, P, h):
            N = own[1](g, P, h)
            if small and len(P) > cut[0]: N[cut[0]:] = own[1](lambda p: G.Garment._melt([(*a[:5], .0005) for a in small], p), P[cut[0]:], .008 * k)
            return N
        G.mesh, G.normals = mesh_, normals_
        try: Garment.build(s, stage, var)
        finally: G.mesh, G.normals = own
        if s.legs: s.tailhole(stage, var)
    def reweigh(s, stage, var):
        if s.of: return
        Garment.reweigh(s, stage, var)
        if s.legs: s.tailhole(stage, var)
    def tailhole(s, stage, var):
        """The seat of trousers: cloth round the tail's hole goes with the tail's first bone, as the fur under it does, so the hole never leaves the tail."""
        p = f'build/art/{s.id}_{stage}_{var}.npz'; d = dict(np.load(p, allow_pickle=True)); f = field(stage, var); names = [str(n) for n in d['names']]; P = d['P']; k = f.info['S']['r'] / .285
        W = np.zeros((len(P), len(names)), F); np.put_along_axis(W, d['bi'].astype(int), d['bw'].astype(F), 1); T = s.follow(f, stage, var, P, d['Q'], names)[:, [i for i, n in enumerate(names) if n.startswith('Tail')]].sum(1)
        t = np.minimum(np.clip(T * 1.7, 0, .9) * ss(.20 * k, .06 * k, f.parts(P.astype(F))['tail']), W[:, names.index('Pelvis')]); W[:, names.index('Pelvis')] -= t; W[:, names.index('Tail_01')] += t; d['bi'], d['bw'] = B.four(W); np.savez_compressed(p, **d); print('  tail hole', stage, var, int((t > .1).sum()), 'points follow, at most', round(float(t.max()), 2), flush=True)
    def settle(s, f, P, W, names):
        """Pockets, buttons, bows and the watch never stretch: each rides on the cloth under its middle."""
        W = Garment.settle(s, f, P, W, names); L = getattr(s, '_loose', [])
        if L:
            from scipy.spatial import cKDTree
            t = cKDTree(P[:L[0][0]])
            for a, b, at in L: W[a:b] = W[t.query(P[a:b].mean(0) if at is None else at)[1]]
        return W
    def paint(s, stage, var, size=None):
        if s.of:
            for e in ('.npz', '.uv.npz'): shutil.copy(f'build/art/{s.of}_{stage}_{var}{e}', f'build/art/{s.id}_{stage}_{var}{e}')
        b = Bake(f'build/art/{s.id}_{stage}_{var}.npz', size or s.size); f = field(stage, var); P, N = b.P, b.N; p = P.astype(F); I, S, hip, ch, ax, L, nb, k, hx_ = s.frame(f); J = I['J']; n = len(P); A = s.pieces(f); alpha = 1 - .5 * s.shine * ss(.10, .30, (s.e1(P, f)) / k); w = .0042; who = np.full(n, -1); nc = 3 if s.sleeve > 0 else 1
        c = s.clay(f); D = np.stack([c[q](p) for q in ('torso', 'fl', 'fr')], 1); own = D[:, :nc].argmin(1); base_d = D[:, :nc].min(1); up = (P - nb) @ ax; e1 = s.e1(P, f); front = P[:, 0] > ch[0] - S['r'] * .9; e2 = np.where(front, s.neck * L - up, 9.); rad = np.linalg.norm(P - nb, axis=1); q_ = ss(.10, .38, e1); along = e1 * (1 - q_) + (ch[0] - hx_ + .06 - rad) * q_; ang = s.around(P, f); ro = ang * S['r']; edge = np.minimum(e1, e2); edge = np.where(s.open_(ang) > .01, np.minimum(edge, P[:, 0] - hx_ - k * s.open_(ang) + .012 * k), edge) if s.open_ else edge; leg = np.full(n, 9.)
        for j, key in ((1, 'fl'), (2, 'fr')):
            o, kn, ank, paw = J[key]; i = int(s.sleeve); a, q = (kn, ank) if i else (o, kn); e = q - a; l = np.linalg.norm(e); e /= l; m = own == j; al = (P[m] - a) @ e; edge[m] = (s.sleeve - i) * l - al; along[m] = al + 3; r = P[m] - a - al[:, None] * e; ro[m] = np.arctan2(r[:, 1], r[:, 0]) * .13
        if s.legs:
            hl = np.stack([f.parts(p)[key] for key in ('hl', 'hr')], 1); j = hl.argmin(1); lg = np.where(j == 0, s.leg(P, f, 'hl')[0], s.leg(P, f, 'hr')[0]); near = (hl.min(1) < .10 * k) & (own == 0) & (P[:, 0] < hip[0] + .22 * k); leg = np.where(near, lg, 9.); edge = np.where(near, np.minimum(edge, lg), edge)
        inside = np.zeros(n)
        if s.hollow: a = s.body(p, f); t = s.room(p, f, e1.astype(F)) + s.thick * k; inside = ss(.70, .86, (t - a) / (s.tuck * k)) * (e1 < s.hollow * k + .002) * (own == 0)
        mid = np.where(front & (P[:, 2] < I['nb'][2] + .08), np.abs(P[:, 1]), np.where(np.abs(ang) > 2.0, np.abs(P[:, 1]), 9.))
        d = dict(P=P, N=N, along=along / k, round=ro / k, edge=edge / k, e1=e1 / k, e2=e2 / k, own=own, x=P[:, 0], up=up / k, front=front, I=I, b=b, dorsal=ang, mid=mid / k, back=np.stack([ro / k, (P[:, 0] - (hip[0] * .45 + ch[0] * .55)) / k], 1), chest=np.stack([P[:, 1] / k, (P[:, 2] - ch[2] + .06) / k], 1), onback=(np.abs(ang) < 1.5) & (own == 0) & ~(front & (P[:, 2] < I['nb'][2])), onchest=front & (own == 0) & (N[:, 0] > .1), k=k, leg=leg / k, inside=inside, side=np.stack([(P[:, 0] - (hip[0] * .5 + ch[0] * .5)) / k, (np.abs(ang) - 1.35) * S['r'] / k], 1), left=P[:, 1] > 0, body=own == 0)
        col = np.tile(hx(s.col), (n, 1)); alpha = 1 - (1 - alpha) * s.streak(d) if s.streak else alpha; col = s.fn(d, col) if s.fn else col; col = b.dabs(col, np.where((own > 0)[:, None], [[0, 0, 1.]], [[1., 0, .15]]), step=.016, long=2.0, op=.22, val=.05, seed=5, crisp=np.ones(n, bool))
        for lim in ([.064 + s.cuff * .3] if s.cuff > .008 else [.022]): col += (INK - col) * ((1 - ss(w * .4, w * .4 + b.px(), np.abs(edge / k - lim))) * .85 * (1 - inside))[:, None]
        if s.sleeve > 0: q = np.sort(D, 1); m = (np.abs(P[:, 2] - (ch[2] - .02)) < .16) * ss(ch[2] - .085 * k, ch[2] - .045 * k, P[:, 2]); col += (INK - col) * ((1 - ss(w * .5, w * .5 + b.px(), (q[:, 1] - q[:, 0]))) * m * .8)[:, None]
        if A:
            E = np.stack([a[1](p) for a in A], 1); i = E.argmin(1); m = E.min(1) < base_d + .002; who[m] = i[m]
            for j, a in enumerate(A):
                m = who == j
                if m.any(): q = np.tile(hx(a[2]), (m.sum(), 1)); q = a[3](P[m], N[m], q) if a[3] else q; col[m] = q; alpha[m] = 1 - .5 * a[4]
            H = np.sort(np.concatenate([E, base_d[:, None]], 1), 1); g = H[:, 1] - H[:, 0]; near = np.sort(E, 1)[:, 0]; col += (INK - col) * ((1 - ss(w * .5, w * .5 + b.px(), g)) * (near < .02) * .85)[:, None]
        ao = b.at(b.d['ao']); col = warm_ao(col, ao, np.array([.60, .38, .48]), .55); b.save(np.concatenate([np.clip(col, 0, 1), alpha[:, None]], 1), f'assets/models/paint_{s.id}_{stage}_{var}.png')
# ================================================================ little drawings; u to the right, v up, in units of their own size
def disc(u, v_, x, y, r, ry=None, e=.05): return ss(1 + e, 1 - e, np.hypot((u - x) / r, (v_ - y) / (ry or r)))
def tri(u, v_, pts):
    d = np.full(len(u), 9.); pts = np.array(pts, float); a = pts - np.roll(pts, 1, 0); sg = np.sign((np.roll(pts, 1, 0)[:, 0] * pts[:, 1] - pts[:, 0] * np.roll(pts, 1, 0)[:, 1]).sum())
    for i in range(len(pts)): p0 = pts[i - 1]; e = pts[i] - p0; e /= np.linalg.norm(e); d = np.minimum(d, sg * (e[0] * (v_ - p0[1]) - e[1] * (u - p0[0])))
    return ss(-.02, .03, d)
def face(c, u, v_, kind, on):
    """Our own four house animals: fox, frog, owl, hedgehog."""
    def put(m, h): nonlocal c; c = mixc(c, INK if h == 'ink' else hx(h), m * on)
    eye = lambda x, y, r: (put(disc(u, v_, x, y, r) + disc(u, v_, -x, y, r), 'ink'), put(disc(u, v_, x + r * .3, y + r * .35, r * .38) + disc(u, v_, -x + r * .3, y + r * .35, r * .38), 'ffffff'))
    if kind == 'fox':
        for g, h in ((.09, 'ink'), (0, 'f28a35')):
            for x in (1, -1): put(tri(u, v_, [(x * (.10 - g * .5), .22), (x * (.62 + g), .92 + g * 1.4), (x * (.74 + g), .02)]), h)
            put(disc(u, v_, 0, -.05, .74 + g, .54 + g), h)
        for x in (1, -1): put(disc(u, v_, x * .42, -.24, .34, .28), 'fff3de'); put(tri(u, v_, [(x * .32, .36), (x * .58, .70), (x * .62, .22)]), '7a2a24')
        put(disc(u, v_, 0, -.36, .20, .20), 'fff3de'); eye(.31, .04, .13); put(disc(u, v_, 0, -.26, .11, .08), 'ink')
    elif kind == 'frog':
        for g, h in ((.09, 'ink'), (0, '8fdc62')): put(disc(u, v_, .38, .40, .30 + g) + disc(u, v_, -.38, .40, .30 + g), h); put(disc(u, v_, 0, -.10, .80 + g, .56 + g), h)
        put(disc(u, v_, 0, -.40, .52, .22), 'd8f5a8')
        for x in (1, -1): put(disc(u, v_, x * .38, .42, .21), 'ffffff'); put(disc(u, v_, x * .36, .40, .13), 'ink'); put(disc(u, v_, x * .32, .46, .05), 'ffffff'); put(disc(u, v_, x * .54, -.06, .12, .08), 'f79a96')
        put(ln(np.hypot(u / 1.5, v_ - .12) - .30, .035) * (v_ < -.02), 'ink')
    elif kind == 'owl':
        for g, h in ((.09, 'ink'), (0, 'b07a48')):
            for x in (1, -1): put(tri(u, v_, [(x * .05, .40), (x * (.62 + g), .88 + g * 1.4), (x * (.72 + g), .10)]), h)
            put(disc(u, v_, 0, -.02, .72 + g, .68 + g), h)
        for x in (1, -1): put(disc(u, v_, x * .30, .08, .36), 'fbe6c0'); put(disc(u, v_, x * .28, .08, .20), 'ink'); put(disc(u, v_, x * .22, .16, .075), 'ffffff')
        put(tri(u, v_, [(-.12, -.06), (.12, -.06), (0, -.36)]), 'f0a030'); put(disc(u, v_, 0, -.52, .30, .10), 'e2b883')
    else:
        an = np.arctan2(u, v_); r = np.hypot(u, v_ - .02); sp = .80 + .13 * (np.abs(np.mod(an * 15 / (2 * math.pi), 1) - .5) * 2)
        put(ss(.03, -.03, r - sp - .08), 'ink'); put(ss(.03, -.03, r - sp + .02), '8a5a3a'); put(disc(u, v_, 0, -.16, .56, .50), 'ffe9c8'); put(disc(u, v_, .22, .20, .24, .20) + disc(u, v_, -.22, .20, .24, .20), 'ffe9c8'); eye(.26, -.04, .12); put(disc(u, v_, 0, -.24, .13, .10), 'ink')
        for x in (1, -1): put(disc(u, v_, x * .40, -.26, .11, .08), 'f79a96')
    return c
def shieldd(u, v_): return np.where(v_ > 0, np.maximum(np.abs(u) - 1, v_ - 1.05), (np.sqrt((np.abs(u) + .25) ** 2 / 1.5625 + (np.minimum(v_, 0) / 1.42) ** 2) - 1) * 1.05)
def crest(c, u, v_, r, h, on):
    a, b, kind = HOUSE[h]; u, v_ = u / r, v_ / r; q = shieldd(u, v_)
    for g, k in ((.26, INK), (.17, hx(b)), (.02, INK), (-.05, hx(a if h != 'huffle' else 'f4c22e'))): c = mixc(c, k, ss(.03, -.03, q - g) * on)
    c = mixc(c, hx(a) * .72, ss(.03, -.03, q + .05) * on * (u * 1. > 0) * .8); return face(c, u / .92, (v_ + .06) / .92, kind, on)
SEG = {'0': [[(.28, .06), (.72, .06), (.94, .3), (.94, .7), (.72, .94), (.28, .94), (.06, .7), (.06, .3), (.28, .06)]], '1': [[(.18, .76), (.55, 1), (.55, 0)], [(.2, 0), (.9, 0)]]}
def digits(u, v_, txt, h, w=.17):
    """0..1 ink of a number, centred."""
    m = np.zeros(len(u)); W = .62 * h; st = W * 1.36; x0 = -(len(txt) - 1) * st / 2 - W / 2
    for i, ch in enumerate(txt):
        for l in SEG[ch]:
            for a, b in zip(l[:-1], l[1:]): a_, b_ = np.array([x0 + i * st + a[0] * W, (a[1] - .5) * h]), np.array([x0 + i * st + b[0] * W, (b[1] - .5) * h]); e = b_ - a_; t = np.clip(((u - a_[0]) * e[0] + (v_ - a_[1]) * e[1]) / (e @ e), 0, 1); m = np.maximum(m, ss(w * h * .5 + .003, w * h * .5 - .003, np.hypot(u - a_[0] - e[0] * t, v_ - a_[1] - e[1] * t)))
    return m
def paw(u, v_, r): return np.clip(disc(u, v_, 0, -.22 * r, .50 * r, .42 * r) + sum(disc(u, v_, x * r, y * r, .185 * r, .24 * r) for x, y in ((-.60, .16), (-.23, .50), (.23, .50), (.60, .16))), 0, 1)
def tria(x): return np.abs(np.mod(x, 1) - .5) * 2                                                                                             # 0..1..0
# ================================================================ pieces laid on the cloth
def on_side(B, f, ang, x): """A point on the cloth: angle from the spine (+ left), x metres ahead of the hip.""" ; o = B.hip + (B.ch - B.hip) * np.clip(x * B.k / (B.ch[0] - B.hip[0]), 0, 1); return B.cast(o, [0, math.sin(ang), math.cos(ang)], B.th)[0]
def pocket(name, col, sides, ang, x, w, h, puff=.022, flap=None, btn=None, fn=None, gloss=0):
    """Patch pockets on the flanks. sides: 1 left, -1 right; ang from the spine; x ahead of the hip; w along the body, h around it."""
    def a(B):
        k, r = B.k, B.S['r']; o = []; xc = B.hip[0] + x * k
        def co(p): t = np.clip((p[..., 0] - B.hip[0]) / (B.ch[0] - B.hip[0]), 0, 1); zc = B.hip[2] + (B.ch[2] - B.hip[2]) * t; return p[..., 0] - xc, np.arctan2(p[..., 1], p[..., 2] - zc) * r
        for sd in sides:
            def g(p, sd=sd, w=w, h=h, dv=0., pf=puff): a_, b_ = co(p); b_ = b_ * sd - ang * r - dv * k; q1, q2 = np.abs(a_) - (w - .012) * k, np.abs(b_) - (h - .012) * k; d2 = np.minimum(np.maximum(q1, q2), 0) + np.sqrt(np.maximum(q1, 0) ** 2 + np.maximum(q2, 0) ** 2) - .012 * k; t = B.tor(p); return np.maximum(smax(t - B.th - pf * k, d2.astype(F), .010), B.th - .02 - t)
            tag = '%s%d%d' % (name, int(x * 100), sd); o.append((tag, g, col, fn, gloss, .003))
            if flap: o.append((tag + 'f', lambda p, sd=sd, g=g: g(p, sd, w * 1.06, h * .34, -h * .66, puff + .010), flap, None, gloss, .002))
            if btn: c = B.cast(B.hip + (B.ch - B.hip) * np.clip(x * k / (B.ch[0] - B.hip[0]), 0, 1), [0, sd * math.sin(ang - h * .42 * k / r), math.cos(ang - h * .42 * k / r)], B.th + (puff + .012) * k)[0]; o.append((tag + 'b', lambda p, c=c: length(p - c.astype(F)) - .013 * k, btn, None, .9, .002))
        return o
    return a
def belt(x, half, th, col, fn=None, gloss=.2):
    def a(B):
        k = B.k; xc = B.hip[0] + x * k; return [('belt', lambda p: (lambda t: np.maximum(smax(t - B.th - th * k, np.abs(p[..., 0] - xc) - half * k, .008), B.th - .02 - t))(B.tor(p)), col, (lambda P, N, q: fn((P[:, 0] - xc) / k, N, q)) if fn else None, gloss, .003)]
    return a
def gown_hood(col, lining, drop=.0):
    """A pointed hood lying on the back, its lining showing round the neck."""
    def a(B):
        k = B.k; c = B.ch + np.array([-.13 * k, 0, B.S['r'] * .90]); t = c + np.array([-.30 * k, 0, -.005 * k])
        def g(p): d = ellipsoid(p, tuple(c), (.160 * k, .215 * k, .085 * k)); d = smin(d, capsule(p, c + np.array([-.06, 0, -.0]) * k, t, .115 * k, .030 * k), .07); return smax(d, -ellipsoid(p, tuple(c + np.array([.085 * k, 0, .070 * k])), (.120 * k, .150 * k, .070 * k)), .02)
        def pt(P, N, q): m = ellipsoid(P.astype(F), tuple(c + np.array([.085 * k, 0, .070 * k])), (.120 * k, .150 * k, .070 * k)); q = q * (1 - .22 * ss(.6, .95, np.sin((P[:, 0] - c[0]) / k * 52 + 6 * np.abs(P[:, 1]) / k)))[:, None]; q = mixc(q, hx(lining), ss(.018, .008, m) * (P[:, 0] > c[0] - .06 * k)); return mixc(q, INK, .85 * ln(m - .020, .004) * (P[:, 0] > c[0] - .10 * k))
        return [('hood', g, col, pt, 0, .030)]
    return a
def brooch(B, at, r, col, gloss=.9): return lambda p: length(p - at.astype(F)) - r * B.k
def flatlapel(w, depth=.012): return openfront(w, depth)
# ================================================================ the four house robes: one cut, four linings
def _robe(h):
    a, b, kind = HOUSE[h]; blk = '34324e'
    def flare(e, an): t = ss(.40, .0, e); return t * (.060 + .020 * np.sin(an * 9 + .6))
    def fn(d, c):
        c = mixc(c, hx('15121c'), .55 * ss(.55, .95, np.sin(d['round'] * 26 + 2.5 * np.sin(d['along'] * 7))) * ss(.5, .1, d['e1']) * d['body']); c = mixc(c, hx('5c556b'), .35 * ss(.6, .95, np.sin(d['round'] * 26 + 2.2 + 2.5 * np.sin(d['along'] * 7))) * ss(.5, .1, d['e1']) * d['body'])
        e = d['edge']; sat = hx(a) * (1 + .22 * np.sin(d['round'] * 40 + d['along'] * 13))[:, None]; hem = (d['body'] & (d['e1'] < .050)) * 1.; cuff = (d['own'] > 0) * (e < .052) * 1.
        c = mixc(c, hx(a), np.maximum(hem, cuff)); c = mixc(c, hx(b), 1. * (np.abs(e - .061) < .009) * ((d['own'] > 0) | (d['e1'] < .1))); c = c * (1 - d['inside'][:, None]) + np.clip(sat, 0, 1) * d['inside'][:, None]
        z = d['mid']; o = z < .078; c = mixc(c, sat.clip(0, 1).mean(0) * 0 + hx(a), 1. * o * (d['inside'] < .5)); c = mixc(c, hx('ffffff'), .28 * o * ss(.55, .9, np.sin(d['P'][:, 2] * 60 + d['P'][:, 1] * 30))); c = mixc(c, hx(b), 1. * (np.abs(z - .071) < .007) * (d['inside'] < .5)); c = mixc(c, INK, .9 * ln(z - .080, .004) + .7 * ln(z - .063, .003))
        u, v_ = d['chest'].T; c = crest(c, u - .150, v_ - .035, .050, h, d['onchest'] * 1.); u, v_ = d['back'].T; return crest(c, -u, v_ + .165, .088, h, d['onback'] * 1.)
    return Cloth('robe_' + h, blk, of=None if h == 'gryff' else 'robe_gryff', thick=.036, hem=-.12, thigh=True, sleeve=1.42, bell=.022, neck=.46, cuff=.008, flare=flare, hollow=.12, cover=(.10, 1.40, .46), res=.026, size=1024, fn=fn, extra=openfront(.078, .014), adds=both(gown_hood(blk, a), lambda B: [('clasp%d' % s, brooch(B, B.front(.030 * B.k, s * .060 * B.k, B.th + .010)[0], .017, b), b, None, .9, .003) for s in (1, -1)] + [('clchain', links(B.front(np.array([.040, .050, .054, .050, .040]) * B.k, np.array([.045, .022, 0, -.022, -.045]) * B.k, B.th + .016), .013 * B.k, .011 * B.k, .0062 * B.k, False), b, None, .9, .002)]))
for _h in HOUSE: G_['robe_' + _h] = _robe(_h)
# ================================================================ bee
def bib(col='ffffff', w=.105, drop=.085):
    """A white lace collar that falls low on the chest, so that it still shows under a hood."""
    def a(B):
        c0 = B.nb + B.ax * B.L * .30; W = lambda an: w + drop * ss(1.15, .25, np.abs(an)) + .020 * np.abs(np.cos(an * 6))
        def g(p):
            q = p - c0.astype(F); u = -(q @ B.ax.astype(F)); an = np.arctan2(q[..., 1], q @ B.fr.astype(F)); d = B.f.parts(p)['torso']; return smax(smax(d - (B.th + .020), B.th * .3 - d, .004), np.maximum(u - (W(an) * B.k).astype(F), -u - .035 * B.k), .008)
        def pt(P, N, c):
            q = P - c0; u = -(q @ B.ax) / B.k; an = np.arctan2(q[:, 1], q @ B.fr); e = W(an) - u; m = np.abs(np.mod(an * 6 / np.pi + .5, 1) - .5); c = mixc(c, hx('c9b4d8'), .8 * ss(.013, .009, np.hypot(m * .110, e - .026)) + .75 * ln(e - .050, .0035) * (np.mod(an * 24, 1) < .6)); return mixc(c, INK, .7 * ln(e - .004, .003))
        return [('collar', g, col, pt, 0, .004)]
    return a
@garment
def bee_tunic():
    def fuzz(p, d, f): k = f.info['S']['r'] / .285; return d - .0045 * k * np.sin(p[..., 0] / k * 118 + 2 * np.sin(p[..., 1] / k * 90)) * np.sin(p[..., 1] / k * 110 + 1) * np.sin(p[..., 2] / k * 114)
    def fn(d, c):
        t = np.where(d['own'] > 0, np.mod((d['edge'] - .0) / .140, 1), np.mod((d['along'] - .078) / .210, 1)) + .018 * np.sin(d['round'] * 90) ; c = mixc(c, hx('ffe487'), .5 * ss(.3, .9, np.sin(d['round'] * 55 + 2 * np.sin(d['along'] * 60)) * np.sin(d['along'] * 62))); c = mixc(c, hx('2e2632'), ss(.50, .53, t) * (d['edge'] > .062)); dk = ss(.50, .53, t) * (d['edge'] > .062); c = mixc(c, hx('54485c'), .55 * dk * ss(.45, .9, np.sin(d['round'] * 75 + 2 * np.sin(d['along'] * 60)) * np.sin(d['along'] * 80)))
        e = d['edge'] < .062; c = mixc(c, hx('f0ad2a'), e * 1.); return ribs(d, stitches(d, c, .034, .55), .060, .026)
    return Cloth('bee_tunic', 'ffce3e', thick=.046, hem=.06, sleeve=1.05, neck=.50, cuff=.018, fn=fn, extra=fuzz, size=768, adds=both(bib(), lambda B: [('pom%d' % s, lambda p, q=B.front(.105 * B.k, s * .030 * B.k, B.th + .046 * B.k)[0]: length(p - q.astype(F)) - .024 * B.k, '2e2632', None, .3, .003) for s in (1, -1)]))
# ================================================================ night dragon
@garment
def dragon_hoodie():
    def fn(d, c):
        u, w = d['round'] / .062, d['along'] / .052; r = np.mod(np.floor(w), 2) * .5; a, b_ = np.mod(u + r, 1) - .5, np.mod(w, 1); on = d['body'] * (d['edge'] > .07) * (np.abs(d['dorsal']) < 2.1); c = mixc(c, hx('1b1b2c'), .75 * on * ss(.10, .03, np.abs(np.hypot(a, b_ - 1.) - .60))); c = mixc(c, hx('6a6c94'), .35 * on * ss(.25, .05, np.hypot(a, b_ - .55)))
        z = np.where(np.abs(d['dorsal']) > 1.6, np.abs(d['P'][:, 1]) / d['k'], 9.); be = z < .100; q = np.mod(np.where(d['front'], d['P'][:, 2], d['P'][:, 0]) / d['k'] / .060, 1); c = mixc(c, hx('70729a'), 1. * be * (d['edge'] > .05)); c = mixc(c, hx('4a4c6c'), .9 * be * ss(.75, .98, q)); c = mixc(c, INK, .85 * ln(z - .102, .004) * (d['edge'] > .05)); e = d['edge'] < .062; c = mixc(c, hx('23212c'), e * 1.); return ribs(d, c, .058, .022, .74)
    def nubs(B):
        k = B.k; o = []
        for i, t in enumerate(np.linspace(.12, .60, 5)): c = B.cast(B.hip + (B.ch - B.hip) * t, [0, 0, 1], B.th - .006)[0]; h = .062 - .005 * abs(i - 1.5); o.append(('spike%d' % i, lambda p, c=c, h=h: capsule(p, c, c + np.array([-.035, 0, h]) * k, .030 * k, .008 * k), '23212c', None, .15, .016))
        return o
    return Cloth('dragon_hoodie', '40415c', thick=.040, hem=.02, sleeve=0, neck=.52, cuff=.018, fn=fn, size=768, adds=both(hood('40415c'), strings('b8f03a', '2f8a1a'), nubs))
# ================================================================ vault jumpsuit, with trousers
@garment
def vault_suit():
    Y = 'ffd034'
    def fn(d, c):
        c = c * (1 - .07 * (np.sin(d['round'] * 380 + d['along'] * 380) > .2))[:, None]; z = np.where((np.abs(d['dorsal']) > 1.6) | d['front'], np.abs(d['P'][:, 1]) / d['k'], 9.) ; m = z < .040; c = mixc(c, hx(Y), m * d['body'] * 1.); c = mixc(c, INK, d['body'] * (.9 * ln(z - .040, .004) + .8 * ln(z, .0028))); e = d['edge']; c = mixc(c, hx(Y), (e < .046) * 1.); c = mixc(c, INK, .9 * ln(e - .048, .004))
        sm = np.abs(np.abs(d['dorsal']) - 1.45) * .285; c = mixc(c, hx('16306e'), .8 * d['body'] * ln(sm, .003) * (d['edge'] > .05) * (z > .05)); u, v_ = d['back'].T; on = d['onback'] * 1.; g = digits(-u, v_ + .015, '101', .175, .24); c = mixc(c, INK, g * on); return mixc(c, hx(Y), digits(-u, v_ + .015, '101', .175, .155) * on)
    bl = lambda x, N, q: mixc(mixc(q, hx('e8b878'), .85 * ln(np.abs(x) - .021, .0028)), hx('3a2018'), 0 * x)
    def bk(B): k = B.k; c = B.cast(B.hip + np.array([.215 * k, 0, 0]), [0, 0, -1], B.th + .016 * k)[0]; return []
    return Cloth('vault_suit', '2f6fd0', thick=.032, hem=-9, legs=1.35, sleeve=1.50, neck=.56, cuff=.012, fn=fn, size=1024, cover=(-1, 1.45, .52), adds=both(belt(.205, .030, .016, '8a5228', bl), pocket('pou', '9c6234', (1, -1), 1.62, .205, .050, .062, .040, '7a4522', 'f0c050'), pocket('pov', '9c6234', (1, -1), .95, .205, .040, .048, .034, '7a4522', 'f0c050')))
# ================================================================ steam
@garment
def vest_steam():
    def fn(d, c):
        u, w = d['round'], d['along']; p_ = (np.mod(u / .058, 1) - .5); c = mixc(c, hx('5e3420'), .85 * ss(.34, .40, np.abs(p_))); c = mixc(c, hx('c98a4c'), .9 * ss(.050, .030, np.abs(p_)) * (np.mod(w / .030, 1) < .62)); z = d['mid']; e = d['edge']; c = mixc(c, hx('d9a24a'), 1. * (np.abs(e - .036) < .010)); c = mixc(c, INK, .8 * ln(np.abs(e - .036) - .011, .003)); pl = z < .070; c = mixc(c, hx('5a3222'), pl * 1.); c = mixc(c, INK, .9 * ln(z - .072, .004) + .85 * ln(z, .003)); u, v_ = d['back'].T; on = d['onback'] * 1.; r = np.hypot(u, v_ + .0); a = np.arctan2(u, v_); gr = .098 + .016 * np.sign(np.sin(a * 11)); c = mixc(c, INK, on * ss(.006, .0, r - gr - .008)); c = mixc(c, hx('e0a83e'), on * ss(.004, .0, r - gr)); c = mixc(c, INK, on * (ln(r - .070, .004) + ln(r - .026, .004))); return mixc(c, hx('6a3a24'), on * ss(.032, .036, r) * ss(.066, .062, r) * (np.abs(np.mod(a * 6 / (2 * math.pi), 1) - .5) < .30))
    def chain_(B):
        k = B.k; top = B.front(.085 * k, .040 * k, B.th + .018 * k)[0]; end = B.front(.115 * k, .215 * k, B.th + .012 * k)[0]; t = np.linspace(0, 1, 13); P = B.front((.085 + .030 * t + .085 * np.sin(t * math.pi)) * k, (.040 + .175 * t) * k, B.th + .016 * k); w = P[7] + np.array([.018, 0, -.052]) * k
        X, Z = np.array([0, 1., 0]), np.array([.30, 0, .95]); Y = np.cross(Z, X); R = np.stack([X, Z, Y], 1)
        def dial(p): q = (p - w.astype(F)) @ R.astype(F); return cylinder(q, (0, 0, 0), .060 * k, .017 * k, .008 * k, 2)
        def pt(P_, N, q): l = (P_ - w) @ R / k * .77; r = np.hypot(l[:, 0], l[:, 1]); f_ = np.abs((N @ R)[:, 2]) > .6; q = mixc(q, hx('fff6e0'), f_ * ss(.036, .033, r)); q = mixc(q, INK, f_ * (ln(r - .035, .0025) + (np.abs(l[:, 0]) < .003) * (l[:, 1] > 0) * (l[:, 1] < .024) + (np.abs(l[:, 1] - .3 * l[:, 0]) < .003) * (l[:, 0] > 0) * (l[:, 0] < .020))); return q
        return [('clink', links(P, .0150 * k, .0125 * k, .0070 * k, False), 'f0bb4a', None, .95, .002), ('cdial', dial, 'f0bb4a', pt, .8, .003)]
    def btn2(B): k = B.k; return [('btn%d' % s, beads(B.front((np.arange(3) * .066 + .030) * k, s * .042 * k, B.th + .008), .0205 * k), 'f0bb4a', None, .95, .003) for s in (1, -1)]
    return Cloth('vest_steam', '7c4a2e', thick=.034, hem=.16, sleeve=0, neck=.44, cuff=.006, fn=fn, size=768, hemf=lambda a: .05 * np.cos(a * 2) * 0 - .05 * ss(2.4, 3.1, np.abs(a)), extra=openfront(.070), adds=both(btn2, chain_, pocket('wp', '5a3222', (1, -1), 1.45, .30, .055, .030, .014)))
# ================================================================ rain
@garment
def raincoat():
    def fn(d, c): c = mixc(c, hx('fff2a0'), .75 * ss(.80, .90, np.sin(d['round'] * 13 + 2.2 * np.sin(d['along'] * 5))) * (d['edge'] > .05)); z = d['mid']; e = d['edge']; c = mixc(c, hx('fffaf0'), (e < .034) * 1.); c = mixc(c, INK, .85 * ln(e - .036, .0035)); c = mixc(c, hx('e8a51e'), .9 * ln(e - .058, .003) * (np.mod((d['round'] + d['along']) / .022, 1) < .6)); return mixc(c, INK, .9 * ln(z - .050, .004) * (d['edge'] > .036))
    return Cloth('raincoat', 'ffcf33', thick=.036, hem=.0, sleeve=1.45, bell=.014, neck=.46, cuff=.010, shine=.85, streak=lambda d: ss(.013, .008, np.abs(np.mod(d['round'] + .012 * np.sin(d['along'] * 8), .15) - .075)) * ss(-.6, -.3, np.sin(d['along'] * 13 + d['round'] * 5)), fn=fn, size=768, flare=lambda e, a: ss(.26, .0, e) * (.030 + .010 * np.sin(a * 7)), hollow=.06, cover=(.12, 1.42, .45), extra=openfront(.050, .010), adds=both(lambda B: [('hood', g, col, lambda P, N, q: mixc(q, hx('fff2a0'), .7 * ss(.75, .9, np.sin(P[:, 1] / B.k * 24 + 1))), .7, so) for _, g, col, fp, gl, so in hood('ffcf33')(B)], buttons('fffaf0', 3, .024, .072, .035, .8), pocket('rp', 'ffd955', (1, -1), 1.50, .235, .060, .055, .016, 'fffaf0', None, None, .7)))
# ================================================================ Y2K
def rainbow(t): K = np.array([hx(h) for h in ('ff9fdc', 'c9a0ff', '8fc4ff', '8ff0e0', 'f4ffb0', 'ffc8a8', 'ff9fdc')]); t = np.mod(t, 1) * 6; i = np.clip(t.astype(int), 0, 5); q = (t - i)[:, None]; return K[i] * (1 - q) + K[i + 1] * q
@garment
def jacket_holo():
    def fn(d, c):
        q = np.mod(d['e1'] / .105, 1); s_ = np.abs(q - .5) * 2; c = rainbow(d['round'] * .75 + d['e1'] * 1.7 + .10 * np.sin(d['round'] * 9 + d['e1'] * 14)); c = mixc(c, hx('ffffff'), .75 * ss(.40, .10, np.abs(s_ - .25)) * ss(.0, .5, np.sin(d['round'] * 11 + d['e1'] * 5))); c = mixc(c, hx('7a6ad0'), .65 * ss(.70, .97, s_)); e = d['edge']; c = mixc(c, hx('e6ecfa'), (e < .046) * 1.); z = d['mid']; c = mixc(c, hx('ffffff'), (z < .016) * 1.); c = mixc(c, INK, .75 * (z < .010) * (np.mod(d['P'][:, 2] / .016, 1) < .35)); u, v_ = d['back'].T; on = d['onback'] * 1.; 
        return mixc(c, INK, .85 * ln(z - .018, .003) + .8 * ln((.5 - np.abs(q - .5)) * .105, .0025) * (e > .046) + .85 * ln(e - .046, .0035))
    return Cloth('jacket_holo', 'cdd5e8', thick=.044, hem=.26, sleeve=0, neck=.72, cuff=.014, puff=.030, shine=.75, fn=fn, size=768, adds=lambda B: [('pull', lambda p, c=B.front(.05 * B.k, 0, B.th + .030)[0]: smin(length(p - c.astype(F)) - .012 * B.k, capsule(p, c, c + np.array([.012, 0, -.055]) * B.k, .008 * B.k, .017 * B.k), .01), 'ff5fb8', None, .8, .003)])
def pleats(n, deep, out, top):
    """Knife pleats: every fold leans over the next."""
    return lambda e, a: ss(top, .0, e) * out + deep * ss(top + .01, top - .10, e) * (np.mod(a * n / (2 * math.pi), 1) ** 1.3)
def skirtline(d, top): return d['e1'] < top
bare = lambda a: .285 * ss(1.70, 2.30, np.abs(a))                                                                                            # a skirt is open under the belly, so nothing bunches up when the cat sits
def _skirt(id, col, fn, n=20, top=.30, out=.085, deep=.030, **k): return Cloth(id, col, hem=-.10, thigh=True, flare=pleats(n, deep, out, top), hollow=top - .09, cover=(k.pop('cv', .24), k.get('sleeve', 0), k.get('neck', .45)), res=.024, cuff=.004, fn=fn, tuck=.046, open_=bare, **k)
def pleatink(d, c, n, top, dark=.62): q = np.mod(d['dorsal'] * n / (2 * math.pi), 1); m = (d['e1'] < top) * d['body']; c = c * (1 - (1 - dark) * (ss(.30, .0, q) * m)[:, None] * np.array([1, .95, .75])); return mixc(c, INK, .85 * m * ss(.05, .025, np.minimum(q, 1 - q)))
@garment
def skirt_y2k():
    n, top = 22, .30
    def fn(d, c):
        sk = (d['e1'] < top) & d['body']; pl = plaid(d, 'a9d4ff', '6fa4ec', '4f7fd6', 'ffffff', .11); c = np.where(sk[:, None], pl, c); c = pleatink(d, c, n, top); c = mixc(c, hx('ffffff'), 1. * sk * (np.abs(d['e1'] - .030) < .010)); wb = np.abs(d['e1'] - top - .008) < .032; c = mixc(c, hx('ff8ad4'), wb * d['body'] * 1.); c = mixc(c, INK, .9 * d['body'] * ln(np.abs(d['e1'] - top - .008) - .033, .004)); c = mixc(c, hx('ff8ad4'), 1. * (~sk) * (d['edge'] < .024)); 
        for (u, v_), on, r in ((d['chest'].T, d['onchest'], .060), (d['back'].T, d['onback'], .085)): v_ = v_ + (.085 if on is d['onchest'] else -.085); c = mixc(c, INK, on * hrt(u, v_, r * 1.12)); c = mixc(c, hx('ff5fb8'), on * hrt(u, v_, r)); c = mixc(c, hx('ffd9f0'), on * disc(u, v_, -r * .40, r * .30, r * .18, r * .13))
        c = c * (1 - d['inside'][:, None]) + hx('5d86cc') * d['inside'][:, None]; return c
    return _skirt('skirt_y2k', 'fffafd', fn, n, top, sleeve=.80, neck=.40, thick=.030, size=768, adds=lambda B: [('charm%d' % i, lambda p, c=on_side(B, B.f, a, .235) + np.array([0, math.sin(a), math.cos(a)]) * .022 * B.k: length(p - c.astype(F)) - .017 * B.k, 'dfe5f2', None, .95, .002) for i, a in enumerate(np.linspace(.30, 1.75, 5).tolist() + np.linspace(-.30, -1.75, 5).tolist())])
# ================================================================ goth
@garment
def coat_goth():
    def fn(d, c):
        c = mixc(c, hx('8a2f5e'), .55 * ss(.5, .95, np.sin(d['round'] * 17 + 3 * np.sin(d['along'] * 6)))); c = mixc(c, hx('2a0c20'), .5 * ss(.6, .95, np.sin(d['round'] * 17 + 2.6 + 3 * np.sin(d['along'] * 6)))); e = d['edge']; z = d['mid']; c = mixc(c, hx('1d1622'), (e < .052) * 1.); c = mixc(c, hx('c9a45a'), .95 * ln(e - .040, .0035)); lap = z < .095 - .30 * np.clip(d['chest'][:, 1] * -1, 0, .2); c = mixc(c, hx('1d1622'), (z < .110) * d['onchest'] * (z > .040) * 1.); c = mixc(c, hx('8e2f45'), (z < .040) * 1.); c = mixc(c, INK, .9 * ln(z - .110, .004) * d['onchest'] + .9 * ln(z - .040, .004)); u, v_ = d['back'].T; on = d['onback']; v_ = v_ - .02; m = np.maximum(np.hypot(u, v_) - .098, .078 - np.hypot(u - .040, v_ - .022)); st = np.minimum(*[(np.abs(u - x) ** .6 + np.abs(v_ - y) ** .6) - q for x, y, q in ((.052, .030, .125), (.090, -.050, .090))]); c = mixc(c, hx('1d1622'), on * np.maximum(ss(.010, .006, m), ss(.035, .02, st))); return mixc(c, hx('e8c878'), on * np.maximum(ss(.002, -.002, m), ss(.004, -.006, st)))
    tails = lambda a: -.20 * ss(.10, .38, np.abs(a)) * ss(1.30, .85, np.abs(a)) + .02 * ss(1.5, 2.2, np.abs(a))
    def jabot(B):
        k = B.k; o = []
        for i, (dn, w) in enumerate(((.045, .058), (.095, .050), (.145, .040))):
            c = B.front(dn * k, 0, B.th + .010 * k)[0]; o.append(('jab%d' % i, lambda p, c=c, w=w: (lambda q: smax(ellipsoid(q, (0, 0, 0), (.026 * k, w * k, .040 * k)) - .006 * k * np.sin(q[..., 1] / k * 120), -(q[..., 2] + .030 * k), .008))((p - c.astype(F))), 'f6eef4', lambda P, N, q, c=c: mixc(q, hx('b9a3c4'), .7 * ss(.4, .95, np.sin((P[:, 1] - c[1]) / k * 120 + 1.5))), 0, .003))
        c = B.front(.012 * k, 0, B.th + .024 * k)[0]; return o + [('gem', lambda p: ellipsoid(p, tuple(c), (.018 * k, .022 * k, .026 * k)), 'c2243c', None, .95, .003)]
    return Cloth('coat_goth', '5e1d42', thick=.036, hem=.04, thigh=True, hemf=tails, sleeve=1.50, bell=.010, neck=.50, cuff=.006, cover=(.12, 1.48, .48), fn=fn, size=768, adds=both(jabot, lambda B: [('btn%d' % s, beads(B.front((np.arange(3) * .055 + .070) * B.k, s * .085 * B.k, B.th + .005), .0145 * B.k), 'd8dce6', None, .95, .003) for s in (1, -1)]))
@garment
def skirt_goth():
    top = .32
    def flare(e, a): return ss(top, .0, e) * .075 + ss(.17, .150, e) * .022 + .012 * np.sin(a * 17) * ss(.20, .0, e) + .010 * np.sin(a * 17 + 1.5) * ss(.34, .2, e) * ss(.16, .2, e)
    def fn(d, c):
        e, r = d['e1'], d['round']; sk = (e < top) & d['body']
        for lo in (.0, .165):
            q = e - lo; on = sk & (q > -.002) & (q < .072); sc = tria(r / .046) * .023; c = mixc(c, hx('b98fd0'), on * .95 * np.clip(ln(np.hypot(sc - .0, q - .016) - .013, .0028) + dot(sc - .023, q - .034, .005) + ln(q - .056, .003) + ln(np.abs(sc - .0115) - (q - .034) * .45, .0025) * (q > .034) * (q < .056), 0, 1))
        c = mixc(c, INK, .9 * sk * ln(e - .160, .005)); z = np.abs(r); lace = d['onback'] & (e > top + .03); c = mixc(c, hx('2a1f30'), 1. * (~sk) * (d['along'] > 9)); c = mixc(c, hx('1b151f'), 1. * lace * (z < .050)); c = mixc(c, hx('d65a8a'), 1. * lace * (z < .046) * (ln(np.abs(tria((e - top) / .075) - z / .046) * .035, .0045))); c = mixc(c, INK, .9 * lace * ln(z - .052, .004)); ed = d['edge']; c = mixc(c, hx('b98fd0'), 1. * (~sk) * (ed < .020)); bo = np.abs(tria(r / .11) - .5); c = mixc(c, hx('6a2a52'), .7 * (~sk) * d['body'] * (~lace) * ss(.03, .015, tria(r / .11))); wb = np.abs(e - top - .010) < .026; c = mixc(c, hx('d65a8a'), wb * d['body'] * 1.); c = mixc(c, INK, .9 * d['body'] * ln(np.abs(e - top - .010) - .027, .004)); return c * (1 - d['inside'][:, None]) + hx('5a2a52') * d['inside'][:, None]
    def bow(B): k = B.k; c = B.cast(B.hip + np.array([.235 * k, 0, 0]), [0, 0, 1], B.th + .030 * k)[0]; return [(n, g, col, pt, gl, so) for n, g, col, pt, gl, so in _bowtop(B, c, .115, 'd65a8a', '8e2f5c')]
    return Cloth('skirt_goth', '3a2c44', hem=-.12, thigh=True, flare=flare, hollow=.22, cover=(.24, 0, .42), sleeve=0, neck=.42, thick=.032, cuff=.004, tuck=.046, open_=bare, res=.024, fn=fn, size=1024, adds=bow)
def _bowtop(B, c, w, col, dark, tails=.7):
    """A satin bow lying flat on the back, tails towards the rump."""
    k = B.k; R = np.stack([[0, 1., 0], [1., 0, .12], [-.12, 0, 1.]], 1); R /= np.linalg.norm(R, axis=0); w = w * k; L = lambda p: (p - c.astype(F)) @ R.astype(F) / w; o = []
    fold = lambda P, N, q: (lambda l: mixc(q, hx(dark), .8 * ss(.65, .95, np.sin(l[:, 1] / (np.abs(l[:, 0]) + .25) * 9)) * (np.abs(l[:, 0]) > .2)))((P - c) @ R / w)
    for x in (1, -1):
        def loop(p, x=x): q = L(p); a = q[..., 0] * x; t = np.clip(a, 0, 1.05); s_ = np.sin(np.clip(t / 1.05, 0, 1) * math.pi * .82); h = .14 + .42 * s_ ** .9; g = .12 + .20 * s_; d = (np.sqrt((q[..., 1] / h) ** 2 + ((q[..., 2] - .10) / g) ** 2) - 1) * np.minimum(h, g); return smax(np.maximum(d, -a), a - 1.02, .12) * w
        o.append(('bow%d' % x, loop, col, fold, .35, .004))
        if tails: o.append(('btl%d' % x, lambda p, x=x: (lambda q: box(q, (x * .30, -tails * .5 - .15, -.02), (.15, tails * .5, .07), .04, rz(x * .34)) * w)(L(p)), col, fold, .35, .004))
    return o + [('bkn', lambda p: ellipsoid(L(p), (0, 0, .12), (.19, .24, .22)) * w, dark, None, .35, .004)]
# ================================================================ skater
@garment
def varsity():
    def fn(d, c):
        sl = d['own'] > 0; c = mixc(c, hx('fff0d2'), sl * 1.); c = mixc(c, hx('d9bf94'), .5 * sl * ss(.7, .95, np.sin(d['along'] * 60))); e = d['edge']; rb = e < .072; c = mixc(c, hx('fff0d2'), rb * 1.); c = mixc(c, hx('e2683c'), rb * (np.abs(e - .026) < .009) * 1. + rb * (np.abs(e - .050) < .009)); c = ribs(d, c, .072, .020, .80); z = d['mid']; c = mixc(c, hx('fff0d2'), (z < .012) * (~rb) * 1.); c = mixc(c, INK, .85 * ln(z - .014, .003) * (~rb))
        u, v_ = d['back'].T; on = d['onback'] * 1.; v_ = v_ + .02; r = .125; c = mixc(c, INK, on * paw(u, v_, r * 1.13)); c = mixc(c, hx('fff0d2'), on * paw(u, v_, r * 1.03)); c = mixc(c, hx('e2683c'), on * paw(u, v_, r * .88)); u, v_ = d['chest'].T; on = d['onchest'] * 1.; u, v_ = u - .125, v_ + .050; q = np.abs(np.hypot(u, v_) - .034); op = ~((u > .008) & (np.abs(v_) < .020)); c = mixc(c, INK, on * op * ss(.021, .018, q)); return mixc(c, hx('fff0d2'), on * op * ss(.014, .011, q))
    return Cloth('varsity', '27448c', thick=.036, cuff=.018, hem=.10, sleeve=1.52, neck=.52, fn=fn, size=768, adds=buttons('fff0d2', 4, .0155, .058, .035, .6))
@garment
def vest_cargo():
    def fn(d, c): z = d['mid']; c = canv(d, c); e = d['edge']; c = mixc(c, hx('3a3f2c'), (e < .030) * 1.); c = mixc(c, INK, .85 * ln(e - .032, .0035)); c = mixc(c, hx('e2683c'), 1. * (z < .012)); c = mixc(c, INK, .85 * ln(z - .014, .003) + .5 * ln(z - .045, .0028)); u, v_ = d['back'].T; on = d['onback'] * 1.; wb = np.mod((v_ - .03) / .058, 1); m = on * (np.abs(u) < .13) * (np.abs(v_ - .03) < .087); c = mixc(c, hx('3a3f2c'), m * (np.abs(wb - .5) < .23)); return mixc(c, INK, .8 * m * (ln(np.abs(wb - .5) * .058 - .0135, .003) + ln(np.mod(u / .065 + .5, 1) * .065 - .0325, .003) * (np.abs(wb - .5) < .23)))
    def clip(B): k = B.k; return [('clip%d' % i, lambda p, c=B.front(dn * k, 0, B.th + .012 * k)[0]: box(p, tuple(c), (.014 * k, .040 * k, .017 * k), .007 * k), '2a2d2a', None, .7, .003) for i, dn in enumerate((.050, .125))]
    o = 'a8a268'; return Cloth('vest_cargo', '8d8a54', thick=.034, hem=.12, sleeve=0, neck=.44, cuff=.008, fn=fn, size=768, adds=both(clip, pocket('ca', o, (1, -1), 1.40, .200, .062, .068, .030, '77753f', 'e2683c'), pocket('cb', o, (1, -1), 1.40, .345, .060, .058, .026, '77753f', 'e2683c')))
# ================================================================ sweet
@garment
def hoodie_ribbon():
    def fn(d, c):
        e = d['edge'] < .068; c = mixc(c, hx('fff3f6'), e * 1.); u, v_ = d['back'].T; on = d['onback'] & (d['e1'] > .08); z = np.abs(u); lc = on * (z < .058) * (np.abs(v_ + .03) < .16) * 1.; c = mixc(c, hx('fff3f6'), lc); c = mixc(c, hx('e0527e'), lc * ln(np.abs(tria((v_ + .03) / .080) - z / .052) * .036, .0055)); c = mixc(c, INK, .9 * on * (np.abs(v_ + .03) < .163) * ln(z - .060, .004)); g = np.mod(d['round'] / .085 + .5 * np.mod(np.floor(d['along'] / .085), 2), 1) * .085 - .0425; w = np.mod(d['along'] / .085, 1) * .085 - .0425; c = mixc(c, hx('fff3f6'), .95 * (lc < .5) * (~e) * hrt(g, w, .013)); return ribs(d, c, .064, .020, .80)
    def tb(B): k = B.k; c = B.cast(B.hip + (B.ch - B.hip) * .10, [0, 0, 1], B.th + .008)[0]; return _bowtop(B, c, .120, 'f0648e', 'b8385f') + [(('cbow' + n), g, col, pt, gl, so) for n, g, col, pt, gl, so in bowat(B, B.front(.055 * k, 0, B.th + .020 * k)[0], .085, 'f0648e', 'b8385f', .7, .35)]
    return Cloth('hoodie_ribbon', 'ffb8cc', thick=.038, cuff=.020, hem=.08, sleeve=1.45, neck=.52, fn=fn, size=768, adds=both(hood('ffb8cc'), tb))
@garment
def skirt_cute():
    n, top = 16, .30
    def flare(e, a): return ss(top, .0, e) * .085 + .017 * np.sin(a * n) * ss(top, .05, e)
    def fn(d, c):
        e, r = d['e1'], d['round']; sk = (e < top) & d['body']; c = mixc(c, hx('ea3f52'), sk * 1.); c = mixc(c, hx('b8233c'), .6 * sk * ss(.3, .95, -np.sin(d['dorsal'] * n))); u = np.mod(r / .075 + .5 * np.mod(np.floor(e / .062), 2), 1) * .075 - .0375; w = np.mod(e / .062, 1) * .062 - .031; sd = np.hypot(u * 1.7, w) - .0105; c = mixc(c, INK, .55 * sk * (e > .045) * ss(.004, .001, sd - .003)); c = mixc(c, hx('fff0a8'), 1. * sk * (e > .045) * ss(.002, -.001, sd)); c = mixc(c, hx('ffffff'), 1. * sk * (e < .034)); c = mixc(c, INK, .85 * sk * ln(e - .036, .0035))
        lf = top - .010 - .075 * (1 - tria(r / .128)) ** 1. ; g = d['body'] & (e > lf) & (e < top + .036); c = mixc(c, hx('6cb04e'), g * 1.); c = mixc(c, hx('a8d878'), .9 * g * ln((1 - tria(r / .128)) * .064 * 0 + np.abs(np.mod(r / .128, 1) - .5) * .128 * 0 + tria(r / .128 + .5) * .064, .0035) * (e < top)); c = mixc(c, INK, .9 * d['body'] * (ln((e - lf) * .55, .0035) * (e < top + .03) + ln(e - top - .036, .004))); to = (~sk) & (~g); c = mixc(c, hx('ffd3da'), 1. * to * d['body'] * (np.mod(r / .046, 1) < .35)); return mixc(c, hx('ea3f52'), 1. * to * (d['edge'] < .020)) * (1 - d['inside'][:, None]) + hx('ffd3da') * d['inside'][:, None]
    return Cloth('skirt_cute', 'fffaf0', hem=-.10, thigh=True, flare=flare, hollow=.20, cover=(.24, .75, .42), sleeve=.85, bell=.012, neck=.42, thick=.032, cuff=.004, tuck=.046, open_=bare, res=.024, fn=fn, size=1024, adds=both(lacecollar('ffffff', .075), lambda B: bowat(B, B.front(.075 * B.k, 0, B.th + .030 * B.k)[0], .070, 'ea3f52', 'a01f36', .6, .35)))
# ================================================================ house scarves and the locket: rigid rings, see docs/WEAR_V3.md
class RingTwin(Garment):
    of = None
    def build(s, stage, var):
        if not s.of: Garment.build(s, stage, var)
    def paint(s, stage, var, size=None):
        if s.of:
            for e in ('.npz', '.uv.npz'): shutil.copy(f'build/art/{s.of}_{stage}_{var}{e}', f'build/art/{s.id}_{stage}_{var}{e}')
        Garment.paint(s, stage, var, size)
def _scarf3(h):
    a, b, _ = HOUSE[h]; LL = {'tail': (.060, .310, .070), 'tail-1': (-.064, .215, .064)}
    def adds(B):
        k = B.k; x0 = B.R + .040 * k
        yarn = lambda q, across, along: q * (1 - (.26 * ss(.55, .95, tria(across / .0165)) + .16 * ss(.6, .95, tria(along / .013 + .5 * tria(across / .0165))))[:, None])
        def two(q, t, w=.098): m = np.mod(t / w, 1) > .52; return np.where(m[:, None], hx(b), q) + (INK - q) * 0
        def roll(P, N, q): t = np.arctan2(P[:, 1], P[:, 0]); L = 2 * math.pi * (B.R / k + .04); n = round(L / .098); u = t * n / (2 * math.pi); m = np.mod(u + .26, 1) > .52; q = np.where(m[:, None], hx(b), q); q = mixc(q, INK, .55 * ln(np.abs(np.mod(u + .26, 1) - .52) * .098, .0025)); return yarn(q, P[:, 2] / k + .004 * np.sin(t * 20), t * L / (2 * math.pi))
        def ring_(z, r, th): return lambda p: (lambda t: np.maximum(np.sqrt(np.maximum((t - .006 * k) / th, -.4) ** 2 + ((p[..., 2] - z * k - .012 * k * np.sin(2 * np.arctan2(p[..., 1], p[..., 0]) + z * 40)) / (r * k)) ** 2) * r * k - r * k, -t - .010 * k).astype(F))(np.hypot(p[..., 0], p[..., 1]) - B.R)
        def tail(p, y, L, w, x):
            dn = -p[..., 2] / k; yy = p[..., 1] / k - y - .010 * np.sin(dn * 14); fr = ss32(L - .052, L - .044, dn) * ss32(.35, .75, np.abs(np.mod((yy + .5) / .0235, 1) - .5) * 2); d = np.stack([(p[..., 0] - x) / k - .006 * np.sin(dn * 16), yy, dn - L * .5 + .02], -1)
            return (box(d, (0, 0, 0), (.0215, w, L * .5 + .02), .016) + fr * .015).astype(F) * k
        def tp(y, L, w):
            def g(P, N, q): dn = -P[:, 2] / k; yy = P[:, 1] / k - y - .010 * np.sin(dn * 14); m = np.mod((L - .05 - dn) / .098, 1) < .46; m &= dn < L - .05; q = np.where(m[:, None], hx(b), q); q = mixc(q, INK, .55 * (dn < L - .03) * ln(np.minimum(np.abs(np.mod((L - .05 - dn) / .098, 1) - .46), np.abs(np.mod((L - .05 - dn) / .098 + .5, 1) - .5)) * .098, .0025)); f_ = dn > L - .046; q = np.where(f_[:, None], np.where((np.mod(np.floor((yy + .5) / .0235), 2) > 0)[:, None], hx(a), hx(b)), q); return np.where(f_[:, None], mixc(q, INK, .9 * ss(.62, .85, np.abs(np.mod((yy + .5) / .0235, 1) - .5) * 2)), yarn(q, yy, dn))
            return g
        o = [('roll', ring_(-.004, .046, .050), a, roll, 0, .006), ('rollb', ring_(.066, .042, .046), a, roll, 0, .006)]
        for n, (y, L, w) in LL.items(): o.append((n, lambda p, y=y, L=L, w=w, x=x0 + (.030 if n == 'tail' else .010) * k: tail(p, y, L, w, x), a, tp(y, L, w), 0, .006))
        c = np.array([x0 + .046 * k, .002 * k, -.004 * k]); return o + [('loop', lambda p: ellipsoid(p, tuple(c), (.050 * k, .080 * k, .064 * k)), a, lambda P, N, q: yarn(q, P[:, 1] / k, P[:, 2] / k), 0, .006)]
    s = RingTwin('scarf_' + h, 'ffffff', base=False, adds=adds, res=.0125, size=768, sleeve=0, line=.6, rigid=True); s.of = None if h == 'gryff' else 'scarf_gryff'; return s
for _h in HOUSE: G_['scarf_' + _h] = _scarf3(_h)
def _locket(B, q, k):
    """A plump golden heart with a hinge and a little engraved paw."""
    c = q + np.array([.030, 0, -.098]) * k; H = [tuple(p) for p in heart(.086 * k, 40)]
    def g(p): r = p - c.astype(F); d = prism((r[..., 1], r[..., 2]), 0 * r[..., 0], H, 9.); b = np.clip(-d / (.048 * k), 0, 1); return np.maximum(d, np.abs(r[..., 0]) - .030 * k * (.30 + .70 * np.sqrt(b * (2 - b)))).astype(F) * .8
    def pt(P, N, col): r = (P - c) / k; u, w = r[:, 1], r[:, 2]; d = prism((u, w), 0 * u, [tuple(p) for p in heart(.086, 40)], 9.); col = mixc(col, hx('c98a24'), .85 * ln(d + .018, .0035) * (r[:, 0] > 0)); col = mixc(col, hx('a8641c'), .9 * paw(u, w - .004, .036) * (r[:, 0] > 0)); return mixc(col, INK, .85 * ln(r[:, 0], .0025) * (np.abs(N[:, 0]) < .75))
    return [('charm', g, 'ffcb52', pt, .75, .002), ('charmr', lambda p: (lambda r: np.sqrt((np.hypot(r[..., 0], r[..., 2]) - .013 * k) ** 2 + r[..., 1] ** 2) - .0055 * k)(p - (c + np.array([0, 0, .062]) * k).astype(F)), 'ffcb52', None, .95, .002)]
G.BONES['charmr'] = 'Charm'; G.BONES.setdefault('loop', 'Ring')
G_['chain_heart'] = neckwear('chain_heart', necklace('chain_heart', [(.012, .0205, 0)], 'ffcb52', .95, _locket, 'link'), .0105)
