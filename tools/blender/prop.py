"""One kit for every prop. Game space: x right, y up, z towards you.
Solid parts melt into one watertight skin; sheets (petals, leaves, cloth) are closed slabs. Where two parts or two faces
meet, the painter inks the seam by itself."""
import sys, os, math, json
sys.path.insert(0, os.path.dirname(__file__))
from sdf import *
from paint import Bake, hx, ss, warm_ao, INK, cKDTree
V3 = lambda *a: np.array(a, float)
def rx(a): c, s = math.cos(a), math.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a): c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a): c, s = math.cos(a), math.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def cyl(p, c, r, h, rd=.01): return cylinder(p, c, r, h, rd, 1)
def tor(p, c, R, r): return torus(p, c, R, r, 1)
def lathe(p, c, pts, rd=.0):
    """Turned on a wheel: a closed outline of (radius, height) points."""
    q = p - v(*c); x = np.sqrt(q[..., 0] ** 2 + q[..., 2] ** 2); y = q[..., 1]; P = np.array(pts, F); d = np.full(x.shape, 9e9, F); s = np.ones(x.shape, F); n = len(P)
    for i in range(n):
        a, b = P[i], P[i - 1]; e = b - a; wx, wy = x - a[0], y - a[1]; t = np.clip((wx * e[0] + wy * e[1]) / max(e @ e, 1e-12), 0, 1); d = np.minimum(d, (wx - e[0] * t) ** 2 + (wy - e[1] * t) ** 2)
        c1, c2, c3 = y >= a[1], y < b[1], e[0] * wy > e[1] * wx; fl = (c1 & c2 & c3) | (~c1 & ~c2 & ~c3); s = np.where(fl, -s, s)
    return s * np.sqrt(d) - rd
def prism(q2, y, poly, h, rd=0):
    """Any flat outline (x, z pairs) pushed up: y within +-h."""
    P = np.array(poly, F); x, z = q2; d = np.full(x.shape, 9e9, F); s = np.ones(x.shape, F)
    for i in range(len(P)):
        a, b = P[i], P[i - 1]; e = b - a; wx, wy = x - a[0], z - a[1]; t = np.clip((wx * e[0] + wy * e[1]) / max(e @ e, 1e-12), 0, 1); d = np.minimum(d, (wx - e[0] * t) ** 2 + (wy - e[1] * t) ** 2)
        c1, c2, c3 = z >= a[1], z < b[1], e[0] * wy > e[1] * wx; fl = (c1 & c2 & c3) | (~c1 & ~c2 & ~c3); s = np.where(fl, -s, s)
    a = s * np.sqrt(d) + rd; b = np.abs(y) - h + rd
    return np.minimum(np.maximum(a, b), 0) + np.sqrt(np.maximum(a, 0) ** 2 + np.maximum(b, 0) ** 2) - rd
def star(n=5, R=1, r=.5, a0=math.pi / 2): return [((R if i % 2 == 0 else r) * math.cos(a0 + math.pi * i / n), (R if i % 2 == 0 else r) * math.sin(a0 + math.pi * i / n)) for i in range(2 * n)]
def heart(s=1, n=40): return [(s * .0625 * 16 * math.sin(t) ** 3, s * .0625 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in np.linspace(0, 2 * math.pi, n, endpoint=False)]
class Prop:
    def __init__(s, id, res=.03, size=512, ink=1.0, step=.05, line=1.0):
        s.id, s.res, s.size, s.ink, s.step, s.line = id, res, size, ink, step, line; s.parts = []; s.cuts = []; s.sheets = []; s.pens = []; s.look = {}; s.after = []; s.feature = .62
    def part(s, name, f, col, k=.012, flow=(0, 1, 0), fn=None, gloss=0, glow=0, seam=1, op=.5, hard=True, fine=0):
        """fn(P, N, base colours) -> colours paints a pattern on this part."""
        s.parts.append(dict(name=name, f=f, col=col, k=k, flow=flow, fn=fn, gloss=gloss, glow=glow, seam=seam, op=op, hard=hard, fine=fine)); return s
    def cut(s, f, k=.012): s.cuts.append((len(s.parts), f, k)); return s                          # carve everything added so far
    def sheet(s, G, th, col, name='sheet', flow=None, fn=None, gloss=0, glow=0, ao=None, wrap=False, op=.5, rib=None, ink=1):
        s.sheets.append(dict(G=np.array(G, float), th=th, col=col, name=name, flow=flow, fn=fn, gloss=gloss, glow=glow, ao=ao, wrap=wrap, op=op, rib=rib, seam=1, k=0, ink=ink)); return s
    def loft(s, out, prof, col, c=(0, 0, 0), R=None, name='loft', fn=None, gloss=0, glow=0, flow=(1, 0, 0), op=.5, ink=1, ao=None):
        """An exact flat-ish solid: an outline (x, y pairs, anticlockwise) stacked along z. prof = (offset outwards, height) from back to front. fn gets the untransformed local points."""
        O = np.array(out, float); m = len(O); t = np.roll(O, -1, 0) - np.roll(O, 1, 0); nr = np.stack([t[:, 1], -t[:, 0]], 1); nr /= np.linalg.norm(nr, axis=1)[:, None] + 1e-9; ce = O.mean(0); rings = []; nn = []; pr = np.array(prof, float)
        d = np.gradient(pr, axis=0); d /= np.linalg.norm(d, axis=1)[:, None] + 1e-9
        def ring(q, h, a, b): rings.append(np.c_[q, np.full(m, h)]); nn.append(np.c_[nr * a, np.full(m, b)])
        first, last = O + nr * pr[0][0], O + nr * pr[-1][0]
        for k in (.002, .35, .7): ring(ce + (first - ce) * k, pr[0][1], 0, -1)
        for j, (o, h) in enumerate(pr): ring(O + nr * o, h, d[j][1], -d[j][0])
        for k in (.7, .35, .002): ring(ce + (last - ce) * k, pr[-1][1], 0, 1)
        G = np.stack(rings, 1); N = np.stack(nn, 1); N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-9; n = G.shape[1]; I = np.arange(m * n).reshape(m, n); i0 = np.arange(m); i1 = (i0 + 1) % m
        Q = np.stack([I[i0][:, :-1], I[i1][:, :-1], I[i1][:, 1:], I[i0][:, 1:]], -1).reshape(-1, 4); R = np.eye(3) if R is None else R; loc = G.reshape(-1, 3); st = np.stack(np.meshgrid(np.linspace(0, 1, m), np.linspace(0, 1, n), indexing='ij'), -1).reshape(-1, 2)
        s.sheets.append(dict(mesh=(loc @ R.T + np.array(c, float), Q, N.reshape(-1, 3) @ R.T, st), R=R, c=np.array(c, float), col=col, name=name, flow=flow, fn=fn, gloss=gloss, glow=glow, ao=ao, wrap=False, op=op, rib=None, seam=1, k=0, ink=ink)); return s
    def pen(s, pts, w=.006, op=.95, taper=True, colour=INK): s.pens.append((pts, w, op, taper, colour)); return s
    def field(s, p, g=None):
        d = None; c = 0
        for i, q in enumerate(s.parts):
            if g is not None and q['fine'] != g:
                while c < len(s.cuts) and s.cuts[c][0] <= i + 1: c += 1
                continue
            e = q['f'](p); d = e if d is None else smin(d, e, q['k'])
            while c < len(s.cuts) and s.cuts[c][0] == i + 1: d = smax(d, -s.cuts[c][1](p), s.cuts[c][2]); c += 1
        return d
    def bounds(s, fg=None):
        """Find the clay by looking for it on a coarse grid."""
        b = getattr(s, 'box', None)
        if b: return np.array(b[0], F), np.array(b[1], F)
        g = np.linspace(-3.2, 3.2, 65, dtype=F); G = np.stack(np.meshgrid(g, g, g, indexing='ij'), -1).reshape(-1, 3); d = s.field(G, fg); m = d < .10; assert m.any(), s.id
        return G[m].min(0) - .06, G[m].max(0) + .06
    def build(s, out='build/art'):
        PP, QQ, NN, AO, PI, ST = [], [], [], [], [], []; off = 0; f = s.field
        LN = []
        for gi, g in enumerate(sorted({q['fine'] for q in s.parts}, reverse=False)):       # coarse body first, then each finer group on its own
            h = g or s.res; ff = lambda p, g=g: s.field(p, g); lo, hi = s.bounds(g); P, Q = mesh(ff, lo, hi, h, 1, 3); N = normals(ff, P, h); c = check(P, Q)
            if c['open_edges']: print('  !!', s.id, c)
            PP.append(P); QQ.append(Q + off); NN.append(N); AO.append(occlusion(f, P + N * .004, N, s.res * 5)); PI.append(np.full(len(P), -1 - gi)); ST.append(np.zeros((len(P), 2))); LN.append(np.full(len(P), s.ink * (.65 if g else 1))); off += len(P)
        for i, h in enumerate(s.sheets):
            P, Q, N, st = h['mesh'] if 'mesh' in h else slab(h['G'], h['th'], h['wrap']); Q, N = outward(P, Q, N); ao = np.ones(len(P)) if h['ao'] is None else h['ao'](st)
            PP.append(P); QQ.append(Q + off); NN.append(N); AO.append(ao); PI.append(np.full(len(P), i)); ST.append(st); LN.append(np.full(len(P), s.ink * h['ink'])); off += len(P)
        P, Q, N, ao = np.concatenate(PP), np.concatenate(QQ), np.concatenate(NN), np.concatenate(AO); sh = np.concatenate(PI); st = np.concatenate(ST)
        os.makedirs(out, exist_ok=True); np.savez_compressed(f'{out}/{s.id}.npz', P=P, Q=Q, N=N, ao=ao, line=np.concatenate(LN), rim=np.clip(ao * 1.2 - .2, 0, 1), sheet=sh, st=st, space='game', edges=creases(P, Q, s.feature)); print('built', s.id, len(P), 'verts', np.round(P.min(0), 2), np.round(P.max(0), 2))
    def paint(s, out='build/art'):
        b = Bake(f'{out}/{s.id}.npz', s.size); d = b.d; P, N = b.P, b.N; n = len(P); sh = d['sheet'][b.V[:, 0]]; st = b.at(d['st']); ao = b.at(d['ao']); col = np.zeros((n, 3)); flow = np.zeros((n, 3)); alpha = np.ones(n); seam = np.full(n, 9.); s.crisp = np.zeros(n, bool); hard = np.ones(n, bool); w = .0055 * s.line * max(1, s.res / .03)
        for gi, g in enumerate(sorted({q['fine'] for q in s.parts})):
            solid = np.nonzero(sh == -1 - gi)[0]; pl = [q for q in s.parts if q['fine'] == g]
            if not len(solid): continue
            p = P[solid].astype(F); D = np.stack([q['f'](p) for q in pl], 1); o = np.argsort(D, 1); own = o[:, 0]
            if len(pl) > 1:
                gap = D[np.arange(len(p)), o[:, 1]] - D[np.arange(len(p)), own]; sm = np.array([q['seam'] for q in pl]); seam[solid] = np.where((sm[own] > 0) & (sm[o[:, 1]] > 0), gap * (.7 if not g else 1.3), 9)
            hard[solid] = np.array([q['hard'] for q in pl])[own]
            for i, q in enumerate(pl): s._coat(q, solid[own == i], P, N, st, col, flow, alpha)
        for i, q in enumerate(s.sheets): s._coat(q, np.nonzero(sh == i)[0], P, N, st, col, flow, alpha)
        hard[sh >= 0] = False; flow += np.random.default_rng(1).normal(0, 1e-3, flow.shape); col = b.dabs(col, flow, step=s.step, long=2.4, op=.5, seed=3, crisp=s.crisp) if s.step else col
        col = warm_ao(col, ao, np.array([.64, .40, .46]), .62); col += (INK - col) * ((1 - ss(w * .35, w * .35 + b.px() * 1.2, seam)) * .92)[:, None]
        E = d['edges']
        if len(E): dd, _ = cKDTree(E).query(P, distance_upper_bound=w * 4); ww = w * (.42 + .22 * np.sin(P @ np.array([31., 23, 27]))); col += (INK - col) * ((1 - ss(ww, ww + b.px() * 1.2, dd)) * .85 * hard)[:, None]
        for i, (pts, wd, o_, tp, c) in enumerate(s.pens): col = b.ink(col, pts, wd, o_, i, tp, c, wd * .25)
        for g in s.after: col = g(b, col)
        b.save(np.concatenate([np.clip(col, 0, 1), alpha[:, None]], 1), f'assets/models/paint_{s.id}.png')
        if s.look:
            p = 'assets/models/looks.json'; L = json.load(open(p)) if os.path.exists(p) else {}; L[s.id] = s.look; json.dump(L, open(p, 'w'), indent=1)
    def _coat(s, q, m, P, N, st, col, flow, alpha):
        if not len(m): return
        base = np.tile(hx(q['col']), (len(m), 1)); fl = q['flow']; flow[m] = fl(P[m], N[m]) if callable(fl) else (0, 1, 0) if fl is None else fl
        s.crisp[m] = q['fn'] is not None
        if 'mesh' in q and q['fn']: base = q['fn']((P[m] - q['c']) @ q['R'], N[m] @ q['R'], base)
        elif q['fn']: base = q['fn'](P[m], N[m], base) if 'G' not in q else q['fn'](P[m], N[m], base, st[m])
        if q.get('rib'): base = base + (INK - base) * ((1 - ss(q['rib'], q['rib'] * 1.8, np.abs(st[m][:, 0] - .5))) * .7 * ss(1, .9, st[m][:, 1]))[:, None]
        col[m] = base; alpha[m] = .1 if q['glow'] else 1 - .5 * q['gloss']
def outward(P, Q, N):
    """Turns a closed part the right way round when its points were given in the other order (else it shows as flat black)."""
    T = np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]); A = P - P.mean(0); v = (A[T[:, 0]] * np.cross(A[T[:, 1]], A[T[:, 2]])).sum() / 6
    return (Q[:, ::-1], -N) if v < -.01 * np.ptp(P, axis=0).prod() else (Q, N)
def slab(G, th, wrap=False):
    """A grid of points given thickness: front, back and a rounded rim, one closed skin."""
    m, n = G.shape[:2]; du = np.gradient(G, axis=0) if not wrap else (np.roll(G, -1, 0) - np.roll(G, 1, 0)); dv = np.gradient(G, axis=1); N = np.cross(du, dv); N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-9
    T = np.broadcast_to(np.asarray(th, float) if np.ndim(th) else np.full((m, n), th), (m, n)).copy(); O = np.zeros_like(G)
    uu = du / (np.linalg.norm(du, axis=2, keepdims=True) + 1e-9); vv = dv / (np.linalg.norm(dv, axis=2, keepdims=True) + 1e-9)
    if not wrap: O[0] -= uu[0]; O[-1] += uu[-1]
    O[:, 0] -= vv[:, 0]; O[:, -1] += vv[:, -1]; edge = np.linalg.norm(O, axis=2) > 0; T[edge] *= .55
    A = G + N * T[..., None] / 2; B = G - N * T[..., None] / 2; I = np.arange(m * n).reshape(m, n); q = []
    a = np.arange(m if wrap else m - 1)
    i0, i1 = a, (a + 1) % m; f = np.stack([I[i0][:, :-1], I[i1][:, :-1], I[i1][:, 1:], I[i0][:, 1:]], -1).reshape(-1, 4); q += [f, f[:, ::-1] + m * n]
    def rim(r): r = np.array(r); q.append(np.stack([r[:-1], r[1:], r[1:] + m * n, r[:-1] + m * n], 1)[:, ::-1])
    if wrap: rim(np.r_[I[:, 0], I[0, 0]]); rim(np.r_[I[:, -1], I[0, -1]][::-1])
    else: rim(np.r_[I[:, 0], I[-1, 1:], I[-2::-1, -1], I[0, -2::-1]])
    na = N + O * .9; nb = -N + O * .9; NN = np.concatenate([na.reshape(-1, 3), nb.reshape(-1, 3)]); NN /= np.linalg.norm(NN, axis=1, keepdims=True); s, t = np.meshgrid(np.linspace(0, 1, m), np.linspace(0, 1, n), indexing='ij'); st = np.stack([s, t], -1).reshape(-1, 2)
    return np.concatenate([A.reshape(-1, 3), B.reshape(-1, 3)]), np.concatenate(q), NN, np.concatenate([st, st])
def creases(P, Q, lim):
    """Points along every hard edge."""
    A, B, C, D = [P[Q[:, i]] for i in range(4)]; n = np.cross(C - A, D - B); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12; e = np.concatenate([Q[:, [0, 1]], Q[:, [1, 2]], Q[:, [2, 3]], Q[:, [3, 0]]]); f = np.tile(np.arange(len(Q)), 4); k = np.sort(e, 1); o = np.lexsort((k[:, 1], k[:, 0])); k, f = k[o], f[o]
    m = (k[1:] == k[:-1]).all(1); i = np.nonzero(m)[0]; h = (n[f[i]] * n[f[i + 1]]).sum(1) < math.cos(lim); a, b = P[k[i[h], 0]], P[k[i[h], 1]]; return np.concatenate([a + (b - a) * t for t in (0, .25, .5, .75)]) if h.any() else np.zeros((0, 3))
def leaf(at, dir_, up, L, W, curl=.35, fold=.25, m=7, n=9, tip=1.0, wave=0):
    """A curved leaf or petal: grows from at along dir_, drooping by curl, cupped by fold."""
    d = np.array(dir_, float); d /= np.linalg.norm(d); u = np.array(up, float); u -= d * (u @ d); u /= np.linalg.norm(u) + 1e-9; s = np.cross(d, u); G = np.zeros((m, n, 3)); ang = 0; p = np.array(at, float); c = []
    for j in range(n):
        t = j / (n - 1); c.append((p.copy(), ang)); ang += -curl * 2 / (n - 1) * (.4 + t * 1.2); p = p + (d * math.cos(ang) + u * math.sin(ang)) * L / (n - 1)
    for j in range(n):
        t = j / (n - 1); w = W * (math.sin(math.pi * min(1, (t * .93 + .05)) ** (.8 * tip)) ** .8 + .03); q, a = c[j]; uu = u * math.cos(a) - d * math.sin(a)
        for i in range(m): k = i / (m - 1) * 2 - 1; G[i, j] = q + s * k * w + uu * (abs(k) ** 1.6 * w * fold + wave * math.sin(t * 14 + k * 2) * W * abs(k))
    return G
def tube(pts, r, m=10):
    """Points and radii into a closed-round sheet grid (use with wrap=True)."""
    P = np.array(pts, float); n = len(P); R = np.broadcast_to(r, (n,)); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; u = np.cross(T[0], [0, 0, 1.] if abs(T[0][2]) < .9 else [1., 0, 0]); G = np.zeros((m, n, 3))
    for j in range(n):
        u = u - T[j] * (u @ T[j]); u /= np.linalg.norm(u); w = np.cross(T[j], u)
        for i in range(m): a = -2 * math.pi * i / m; G[i, j] = P[j] + R[j] * (u * math.cos(a) + w * math.sin(a))
    return G
def curve(P, n):
    from catrig import spline
    return np.array(spline([np.array(p, float) for p in P], n))
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'art_src'))
def circ(r=1, n=48, c=(0, 0)): t = np.arange(n) * 2 * math.pi / n; return np.stack([c[0] + r * np.cos(t), c[1] + r * np.sin(t)], 1)
def rrect(w, h, r, n=6):
    q = []
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1): a = math.radians(a0 + 90 * i / n); q.append((sx * (w - r) + r * math.cos(a), sy * (h - r) + r * math.sin(a)))
    P = np.array(q); L = []                                           # extra points along the long sides keep the skin even
    for i in range(len(P)):
        a, b = P[i], P[(i + 1) % len(P)]; k = max(1, int(np.linalg.norm(b - a) / .08)); L += [a + (b - a) * j / k for j in range(k)]
    return np.array(L)
def bev(h, r, n=3): return [(-r + r * math.sin(a), -h + r - r * math.cos(a)) for a in np.linspace(0, math.pi / 2, n + 1)] + [(-r + r * math.cos(a), h - r + r * math.sin(a)) for a in np.linspace(0, math.pi / 2, n + 1)]
FLAT = rx(-math.pi / 2)                                               # local z becomes up
# ---- patterns
def mixc(a, b, m): return a + (b - a) * np.clip(m, 0, 1)[:, None]
def wood(axis=0, dark='6b3f2a', f=1.0):
    def g(P, N, c):
        a, b = P[:, (axis + 1) % 3] + .7 * P[:, (axis + 2) % 3], P[:, axis]; q = np.sin((a + .035 * np.sin(b * 5 * f) + .012 * np.sin(b * 17 * f)) * 70 * f); return mixc(c, hx(dark), .50 * ss(.80, .97, q) + .12 * ss(-.2, .6, np.sin(a * 23 * f + b * 2)))
    return g
def knit(cols, cell=.034, axis=0):
    """Rows of little V stitches; cols(row position) gives the yarn colour."""
    def g(P, N, c):
        a = P[:, axis]; q = np.delete(P, axis, 1); th = np.arctan2(q[:, 0], q[:, 1] - np.mean(q[:, 1])) * .28; r = a / cell; k = th / (cell * .92); fr = np.abs(k - np.floor(k) - .5) * 2; row = r + .45 * fr; c = cols(np.floor(row) * cell, c); e = np.abs(row - np.floor(row) - .5) * 2; return mixc(c, c * np.array([.55, .45, .55]), .75 * np.maximum(ss(.80, .98, e), ss(.90, 1, fr)) + .4 * ss(.10, .0, fr))
    return g
