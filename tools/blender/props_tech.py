"""Computers, the arcade cabinet, the electric guitar, desks and the brass things. Glowing screens, cogs and planets are added live by src/live.gd.
The pictures on the screens:  python tools/blender/props_tech.py"""
from props_home import *
from PIL import Image, ImageDraw, ImageFont
P_ = {}
def prop(f): P_[f.__name__] = f; return f
# ------------------------------------------------------------------ flat, exact unwrapping, so that lettering and small drawings stay sharp
class Prop(Prop):
    """The usual prop, but tubes are single skins with closed ends, and every flat face gets its own straight piece of the picture. tex = {start of a part's name: how much finer it is painted}."""
    tex = {}
    def sheet(s, G, th, col, name='sheet', flow=None, fn=None, gloss=0, glow=0, ao=None, wrap=False, op=.5, rib=None, ink=1):
        if not wrap: return super().sheet(G, th, col, name, flow, fn, gloss, glow, ao, wrap, op, rib, ink)
        G = np.array(G, float); m, n = G.shape[:2]; N = np.cross(np.roll(G, -1, 0) - np.roll(G, 1, 0), np.gradient(G, axis=1)); N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-12; G = G + N * th / 2; t = np.linspace(0, 1, n)
        if np.linalg.norm(G[:, 0].mean(0) - G[:, -1].mean(0)) > 1e-6:                              # not a closed hoop: shut both ends
            a, b = G[:, 0].mean(0), G[:, -1].mean(0); da, db = a - G[:, 1].mean(0), b - G[:, -2].mean(0); e = lambda d: np.tile(d / (np.linalg.norm(d) + 1e-12), (m, 1))[:, None]
            G = np.concatenate([np.tile(a, (m, 1))[:, None], G, np.tile(b, (m, 1))[:, None]], 1); N = np.concatenate([e(da), N, e(db)], 1); t = np.r_[0, t, 1]; n += 2
        I = np.arange(m * n).reshape(m, n); J = np.roll(I, -1, 0); Q = np.stack([I[:, :-1], J[:, :-1], J[:, 1:], I[:, 1:]], -1).reshape(-1, 4); st = np.stack([np.repeat(np.arange(m) / (m - 1), n), np.tile(t, m)], 1)
        A = G.reshape(-1, 3); A = A - A.mean(0); vol = sum(np.einsum('ij,ij->i', A[Q[:, 0]], np.cross(A[Q[:, i]], A[Q[:, i + 1]])).sum() for i in (1, 2))
        if vol < 0:                                                                                  # wound inside out: the ink hull would cover it
            Q = Q[:, [1, 0, 3, 2]]; N = np.where(((np.arange(n) > 0) & (np.arange(n) < n - 1))[None, :, None] | (np.linalg.norm(G[:, 0].mean(0) - G[:, -1].mean(0)) < 1e-6), -N, N)
        s.sheets.append(dict(mesh=(G.reshape(-1, 3), Q, N.reshape(-1, 3), st), tube=(m, n), R=np.eye(3), c=np.zeros(3), col=col, name=name, flow=flow, fn=fn, gloss=gloss, glow=glow, ao=ao, wrap=False, op=op, rib=None, seam=1, k=0, ink=ink)); return s
    def _coat(s, q, m, P, N, st, col, flow, alpha):
        if q.get('tube') and q['fn'] and len(m): f = q['fn']; q = dict(q, fn=lambda p, n, c: f(p, n, c, st[m]))
        super()._coat(q, m, P, N, st, col, flow, alpha)
        s.crisp[m] = True                                                            # strokes change only the tone, so a neighbour's colour never creeps in
    def build(s, out='build/art'):
        super().build(out); f = f'{out}/{s.id}.npz'
        if any(not q['fine'] for q in s.parts): return
        d = dict(np.load(f)); d['uv'] = s.unwrap(d['P'], d['Q'], d['sheet']); np.savez_compressed(f, **d)
    def seen(s, P, Q, cell=.008):
        """Which faces can be seen from anywhere a player looks from? The rest gets hardly any room in the picture."""
        T = np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]); f = np.tile(np.arange(len(Q)), 2); a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]; n = np.cross(b - a, c - a); ar = np.linalg.norm(n, axis=1) / 2; rng = np.random.default_rng(2); k = np.repeat(np.arange(len(T)), np.floor(ar * 3 / cell ** 2 + rng.random(len(T))).astype(int) + (ar > 1e-9)); u, v_ = rng.random((2, len(k))); m = u + v_ > 1; u[m], v_[m] = 1 - u[m], 1 - v_[m]
        p = (a[k] + (b - a)[k] * u[:, None] + (c - a)[k] * v_[:, None]).astype('f4'); n = (n / (ar[:, None] * 2 + 1e-15))[k].astype('f4'); f = f[k]; ok = np.zeros(len(f), bool)
        for w in np.arange(12) * math.pi / 6:
            if s.back and math.cos(w) < .1: continue
            for h in (.12, .75):
                d = np.array([math.sin(w) * math.cos(h), math.sin(h), math.cos(w) * math.cos(h)], 'f4'); r = np.array([math.cos(w), 0, -math.sin(w)], 'f4'); t = np.cross(d, r); x, y, z = ((p @ r) / cell).astype(int), ((p @ t) / cell).astype(int), p @ d; x -= x.min(); y -= y.min(); i = x * (y.max() + 1) + y; Z = np.full(i.max() + 1, -9, 'f4'); np.maximum.at(Z, i, z); ok |= (n @ d > .08) & (z > Z[i] - .010)
        return np.bincount(f, ok, len(Q)), np.bincount(f, minlength=len(Q))
    def unwrap(s, P, Q, sh):
        from scipy.sparse import coo_matrix
        from scipy.sparse.csgraph import connected_components
        seen = s.seen(P, Q); F_ = np.zeros((len(Q), 4, 2)); C = []; own = sh[Q[:, 0]]                                   # C: faces of each piece, F_: their corners in metres
        for i in np.unique(own):
            fc = np.nonzero(own == i)[0]; q = Q[fc]; h = s.sheets[i] if i >= 0 else None; k = max([v_ for n_, v_ in s.tex.items() if h and h['name'].startswith(n_)] or [1.])
            if h and h.get('tube'):
                m, n = h['tube']; G = P[q.min():q.min() + m * n].reshape(m, n, 3); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G, axis=1), axis=2).mean(0))]; w = np.linalg.norm(G - np.roll(G, 1, 0), axis=2).sum(0); w = max(np.percentile(w, 70), 1e-4); a, j = np.divmod(np.arange(m * (n - 1)), n - 1)
                F_[fc] = np.stack([np.stack([a, a + 1, a + 1, a], 1) * w / m, np.stack([L[j], L[j], L[j + 1], L[j + 1]], 1)], -1) * k; C.append(fc); continue
            R = h['R'] if h else np.eye(3); A = P[q]; n = np.cross(A[:, 2] - A[:, 0], np.where((q[:, 2] == q[:, 3])[:, None], A[:, 1] - A[:, 0], A[:, 3] - A[:, 1])); nl = n @ R; ax = np.abs(nl).argmax(1)
            if h and h['name'].startswith('keys'): ax[:] = 1
            else: ax = ax + 3 * (nl[np.arange(len(q)), ax] < 0)
            v0 = q.min(); nv = q.max() - v0 + 1; r = np.repeat(np.arange(len(q)), 4); c = (q - v0).ravel() + nv * np.repeat(ax, 4); _, lb = connected_components(coo_matrix((np.ones(len(r)), (r, len(q) + c)), (len(q) + 6 * nv,) * 2), False); lb = lb[:len(q)]
            if h and h['name'].startswith('keys'): lb[:] = 0
            for l in np.unique(lb): g = lb == l; e = [x for x in range(3) if x != ax[g][0] % 3]; F_[fc[g]] = (A[g] @ R)[..., e] * k * float(np.clip(seen[0][fc[g]].sum() / max(seen[1][fc[g]].sum(), 1) * 2.2 - .15, .10, 1)) * (.5 if (n[g] / (np.linalg.norm(n[g], axis=1)[:, None] + 1e-15))[:, 2].mean() < -.7 else 1); C.append(fc[g])
        box = []
        for g in C:
            f = F_[g]; lo, hi = f.reshape(-1, 2).min(0), f.reshape(-1, 2).max(0); f = f - lo; w, h = hi - lo
            if h > w: f = f[..., ::-1]; w, h = h, w
            F_[g] = f; box.append((w, h))
        box = np.array(box); o = np.lexsort((-box[:, 0], -box[:, 1])); mg = 3.0 / s.size
        def pack(k):
            sky = [(0., 0., 1.)]; at = np.zeros((len(box), 2))                                   # skyline: (x, y, width)
            for i in o:
                w, h = box[i] * k + mg; best = None
                if w > 1: return None
                for a in range(len(sky)):
                    x = sky[a][0]
                    if x + w > 1: break
                    y = 0; b = a; r = w
                    while r > 1e-9 and b < len(sky): y = max(y, sky[b][1]); r -= sky[b][2]; b += 1
                    if y + h <= 1 and (best is None or (y, x) < best[:2]): best = (y, x)
                if best is None: return None
                y, x = best; at[i] = (x + mg / 2, y + mg / 2); new = []
                for (a, b, c) in sky:
                    if a + c <= x + 1e-12 or a >= x + w - 1e-12: new.append((a, b, c)); continue
                    if a < x: new.append((a, b, x - a))
                    if a + c > x + w: new.append((x + w, b, a + c - x - w))
                new.append((x, y + h, w)); new.sort(); sky = []
                for q in new:
                    if sky and abs(sky[-1][1] - q[1]) < 1e-9: sky[-1] = (sky[-1][0], q[1], sky[-1][2] + q[2])
                    else: sky.append(q)
            return at
        lo, hi = 0, 1 / math.sqrt((box[:, 0] * box[:, 1]).sum()); best = None
        for _ in range(12):
            k = (lo + hi) / 2; a = pack(k)
            if a is None: hi = k
            else: lo, best = k, (k, a)
        k, at = best
        for i, g in enumerate(C): F_[g] = F_[g] * k + at[i]
        quad = Q[:, 2] != Q[:, 3]; keep = np.ones((len(Q), 4), bool); keep[~quad, 3] = False; print('  unwrapped', s.id, len(C), 'pieces, %.2f mm a dot, %d%% full' % (1000 / k / s.size, (box[:, 0] * box[:, 1]).sum() * k * k * 100)); return F_[keep]
    back = False
RF = lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1)
def block(s, c, w, h, d, col, name, r=.008, R=None, fn=None, gloss=0, flow=(1, 0, 0), ink=1, bv=None, corner=None, glow=0):
    c = np.array(c, float); M = np.eye(3) if R is None else R; s.loft(rrect(w, h, corner or min(r, w * .9, h * .9), 2), bev(d, bv or min(r, d * .7)), col, c, M, name, gloss=gloss, glow=glow, flow=flow, ink=ink, fn=None if fn is None else lambda P, N, q: fn(P @ M.T + c, N @ M.T, q)); return s
# ------------------------------------------------------------------ exact solids of any outline
def ccw(O):
    O = np.array(O, float); a = (O[:, 0] * np.roll(O[:, 1], -1) - np.roll(O[:, 0], -1) * O[:, 1]).sum(); return O if a > 0 else O[::-1]
def offs(O, o):
    """The outline pushed outwards by o, corners kept sharp."""
    a = O - np.roll(O, 1, 0); b = np.roll(O, -1, 0) - O; n = lambda t: np.stack([t[:, 1], -t[:, 0]], 1) / (np.linalg.norm(t, axis=1)[:, None] + 1e-12); p, q = n(a), n(b); m = p + q; m /= np.linalg.norm(m, axis=1)[:, None] + 1e-9; return O + m * (o / np.clip((m * p).sum(1), .5, 1))[:, None]
def clip(P):
    """Cut any simple anticlockwise outline into triangles."""
    I = list(range(len(P))); T = []; cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(I) > 3:
        best = None
        for k in range(len(I)):
            i, j, l = I[k - 1], I[k], I[(k + 1) % len(I)]; a, b, c = P[i], P[j], P[l]; ar = cr(a, b, c)
            if ar <= 1e-12: continue
            R = P[[q for q in I if q not in (i, j, l)]]
            if len(R) and ((cr(a, b, R.T) >= -1e-12) & (cr(b, c, R.T) >= -1e-12) & (cr(c, a, R.T) >= -1e-12)).any(): continue
            e = [np.linalg.norm(a - b), np.linalg.norm(b - c), np.linalg.norm(c - a)]; q = ar / max(e) ** 2
            if best is None or q > best[0]: best = (q, k, (i, j, l))
        if best is None: best = (0, 0, (I[-1], I[0], I[1]))
        T.append(best[2]); del I[best[1]]
    T.append(tuple(I)); return np.array([(a, b, c, c) for a, b, c in T])
def raw(s, P, Q, N, col, c, R, name, fn, local, st=None, **k):
    R = np.eye(3) if R is None else R; c = np.array(c, float); g = None if fn is None else fn if local else (lambda p, n, q: fn(p @ R.T + c, n @ R.T, q))
    s.sheets.append(dict(mesh=(P @ R.T + c, Q, N @ R.T, np.zeros((len(P), 2)) if st is None else st), R=R, c=c, col=col, name=name, flow=k.get('flow', (1, 0, 0)), fn=g, gloss=k.get('gloss', 0), glow=k.get('glow', 0), ao=k.get('ao'), wrap=False, op=.5, rib=None, seam=1, k=0, ink=k.get('ink', 1)))
def skin(s, rings, col, c=(0, 0, 0), R=None, name='skin', fn=None, local=False, loop=False, **k):
    """Outlines with the same number of points stacked along local z, back to front: [(outline, z)]. loop joins the last to the first (a frame)."""
    G = np.stack([np.c_[o, np.full(len(o), z)] for o, z in rings], 1); m, n = G.shape[:2]; du = np.roll(G, -1, 0) - np.roll(G, 1, 0); dv = np.roll(G, -1, 1) - np.roll(G, 1, 1)
    if not loop: dv[:, 0] = G[:, 1] - G[:, 0]; dv[:, -1] = G[:, -1] - G[:, -2]
    N = np.cross(du, dv); N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-12; I = np.arange(m * n).reshape(m, n); J = np.roll(I, -1, 0); a = np.arange(n if loop else n - 1); b = (a + 1) % n
    Q = [np.stack([I[:, a], J[:, a], J[:, b], I[:, b]], -1).reshape(-1, 4)]
    if not loop:
        T = clip(rings[-1][0]); Q.append(I[:, -1][T]); T = clip(rings[0][0]); Q.append(I[:, 0][T[:, [0, 2, 1, 1]]]); N[:, 0] = (0, 0, -1); N[:, -1] = (0, 0, 1)
    raw(s, G.reshape(-1, 3), np.concatenate(Q), N.reshape(-1, 3), col, c, R, name, fn, local, **k); return s
def plate(s, out, d, col, c=(0, 0, 0), R=None, name='plate', r=.003, n=2, **k):
    """A flat piece of any outline, half thickness d, edges rounded by r."""
    O = ccw(out); return skin(s, [(offs(O, o), z) for o, z in bev(d, min(r, d * .95), n)], col, c, R, name, **k)
def frame(s, O, I, d, col, c=(0, 0, 0), R=None, name='frame', r=.004, deep=None, **k):
    """A frame: outer and inner outline (same number of points). deep = (inner outline, z) at the back of a funnel."""
    O, I = ccw(O), ccw(I); B, bz = deep if deep else (I, -d); L = [(offs(O, -r), -d), (O, -d + r), (O, d - r), (offs(O, -r * .3), d - r * .3), (offs(O, -r), d), (offs(I, r), d), (offs(I, r * .3), d - r * .3), (I, d - r), (B, bz), (offs(B, r), bz - .001)]; return skin(s, L, col, c, R, name, loop=True, **k)
SIDE = ry(math.pi / 2)                                                 # local x = away from you, y up, local z = to the right
def ext(s, zy, hw, col, x=0, name='ext', r=.004, **k): return plate(s, [(-z, y) for z, y in zy], hw, col, (x, 0, 0), SIDE, name, r, **k)
def disc(s, c, ax, r, h, col, name, m=20, r1=None, **k): c, a = np.array(c, float), np.array(ax, float); a = a / np.linalg.norm(a); r1 = r if r1 is None else r1; b = min(h * .5, r * .25); s.sheet(tube([c, c + a * h * .01, c + a * (h - b), c + a * h, c + a * h * 1.001], [r * .1, r, r1, r1 - b * .7, r1 * .1], m), .001, col, name, wrap=True, **k)
def ring(s, c, ax, R, r, col, name, m=40, q=8, **k):
    a = np.array(ax, float); a /= np.linalg.norm(a); u = np.cross(a, [0, 1, 0] if abs(a[1]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); w = np.cross(a, u); t = np.linspace(0, 2 * math.pi, m + 1); s.sheet(tube([np.array(c) + R * (u * math.cos(i) + w * math.sin(i)) for i in t], r, q), r * .3, col, name, wrap=True, **k)
def ball(s, c, r, col, name, m=16, **k):
    r = np.broadcast_to(r, (3,)); t = np.linspace(.02, math.pi - .02, 11); a = np.arange(m) * 2 * math.pi / m; G = np.stack([c[0] + r[0] * np.cos(a)[:, None] * np.sin(t), c[1] - r[1] * np.cos(t) * np.ones((m, 1)), c[2] + r[2] * np.sin(a)[:, None] * np.sin(t)], -1); s.sheet(G, .001, col, name, wrap=True, **k)
# ------------------------------------------------------------------ small drawings laid on a surface
def font(z): return ImageFont.truetype('assets/fonts/LilitaOne-Regular.ttf', z)
def art(w, h, f, k=4):
    """Draw with PIL on a clear sheet of w x h; painted large and shrunk for clean edges."""
    im = Image.new('RGBA', (w * k, h * k), (0, 0, 0, 0)); f(ImageDraw.Draw(im), k); return np.asarray(im.resize((w, h), Image.LANCZOS), float) / 255
def words(t, col, z=64):
    x0, y0, x1, y1 = font(z * 4).getbbox(t); im = Image.new('RGBA', (x1 - x0 + 16, y1 - y0 + 16), tuple(int(v_ * 255) for v_ in hx(col)) + (0,)); ImageDraw.Draw(im).text((8 - x0, 8 - y0), t, font=font(z * 4), fill='#' + col); return np.asarray(im.resize((im.width // 4, im.height // 4), Image.LANCZOS), float) / 255
def pick(A, u, w):
    """Read a picture at u, w (0..1 from the lower left), smooth between its dots."""
    h, b = A.shape[:2]; x, y = np.clip(u, 0, 1) * b - .5, (1 - np.clip(w, 0, 1)) * h - .5; i, j = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = (x - i)[:, None], (y - j)[:, None]; g = lambda a, b_: A[np.clip(b_, 0, h - 1), np.clip(a, 0, b - 1)]; return (g(i, j) * (1 - fx) + g(i + 1, j) * fx) * (1 - fy) + (g(i, j + 1) * (1 - fx) + g(i + 1, j + 1) * fx) * fy
def stamp(c, A, u, w, W, on, H=None):
    """Lay picture A, W wide, centred on u = w = 0."""
    H = W * A.shape[0] / A.shape[1] if H is None else H; q = pick(A, u / W + .5, w / H + .5); on = on & (np.abs(u) < W / 2) & (np.abs(w) < H / 2); return mixc(c, q[:, :3], q[:, 3] * on)
def keyboard(s, rows, pitch, c, R, base, ink='4a4452', h=.007, name='keys', gap=.0022, sculpt=0):
    """rows from the back: (depth in keys, 'label:width:colour ...'); '_' is a space. All caps in one skin, legends drawn from one picture. Returns {label: (x, z)} in local space."""
    W = max(sum(float(k.split(':')[1]) if ':' in k else 1 for k in r[1].split()) for r in rows) * pitch; D = sum(r[0] for r in rows) * pitch; K = 2000 / W; im = Image.new('RGB', (2000, int(D * K)), '#' + base); dr = ImageDraw.Draw(im); P, Q, N, at = [], [], [], {}; z = -D / 2
    for ri, (dp, r) in enumerate(rows):
        x = -W / 2
        for k in r.split():
            q = k.split(':'); w = (float(q[1]) if len(q) > 1 and q[1] else 1) * pitch; col = q[2] if len(q) > 2 else base; t = q[0].replace('~', ' ')
            if t != '_':
                cx, cz = x + w / 2, z + dp * pitch / 2; at[t] = (cx, cz); hw, hd = w / 2 - gap / 2, dp * pitch / 2 - gap / 2; X, Y = (cx + W / 2) * K, (cz + D / 2) * K; dr.rectangle([X - w / 2 * K, Y - dp * pitch / 2 * K, X + w / 2 * K, Y + dp * pitch / 2 * K], fill='#' + col)
                if t.strip() and t[0] != '.': f = font(int(pitch * K * (.52 if len(t) == 1 else .30) * min(1, dp * 1.25))); dr.text((X, Y), t, font=f, fill='#' + (q[3] if len(q) > 3 else ink), anchor='mm')
                i = pitch * .11; o = len(P) * 12; y1 = h + sculpt * (ri - len(rows) / 2) ** 2; e = i * .8; sg = [(1, 1), (-1, 1), (-1, -1), (1, -1)]
                P.append([(cx + a * hw, 0, cz + b * hd) for a, b in sg] + [(cx + a * (hw - i * .7), y1 - .0012, cz + b * (hd - i * .7)) for a, b in sg] + [(cx + a * (hw - i * .7 - e * .5), y1, cz + b * (hd - i * .7 - e * .5)) for a, b in sg]); N.append([(a * .68, .25, b * .68) for a, b in sg] + [(a * .5, .7, b * .5) for a, b in sg] + [(0, 1, 0)] * 4)
                for l in (0, 4): Q += [(o + l + (j + 1) % 4, o + l + j, o + l + 4 + j, o + l + 4 + (j + 1) % 4) for j in range(4)]
                Q.append((o + 11, o + 10, o + 9, o + 8))
            x += w
        z += dp * pitch
    A = np.asarray(im, float) / 255; N = np.array(N, float).reshape(-1, 3); N /= np.linalg.norm(N, axis=1)[:, None]; P = np.array(P, float).reshape(-1, 3); Q = np.array(Q)
    a, b, c_ = P[Q[0, 0]], P[Q[0, 1]], P[Q[0, 2]]; assert np.cross(b - a, c_ - a) @ N[Q[0, 0]] > 0
    raw(s, P, Q, N, base, c, R, name, lambda p, n, q: pick(A, p[:, 0] / W + .5, .5 - p[:, 2] / D) * (.66 + .34 * ss(.45, .8, n[:, 1]))[:, None], True, ink=.35); return at
def cable(s, pts, r, col, name='cable', n=26, **k): s.sheet(tube(curve(pts, n), r, 7), r * .4, col, name, wrap=True, ink=.6, **k)
def mouse(s, c, a, w, d, h, col, btn, name, wheel=None):
    R = ry(a); O = soften(even(rrect(w, d, w * .75, 6), 40), 3); L = [(offs(O, -.003), 0), (O, .003), (O, h * .45), (offs(O, -w * .10), h * .75), (offs(O, -w * .28), h * .95), (offs(O, -w * .5), h)]
    def f(P, N, q): t = (P[:, 1] > d * .12) & (N[:, 2] > .15); q = mixc(q, hx(btn), 1. * t * (np.abs(P[:, 0]) < w * .86)); return mixc(q, INK, .9 * np.maximum(ss(.0016, .0006, np.abs(P[:, 0])) * t, ss(.0016, .0006, np.abs(P[:, 1] - d * .12)) * (N[:, 2] > .15)))
    skin(s, L, col, c, R @ FLAT, name, f, True, gloss=.3)
    if wheel: disc(s, np.array(c) + R @ np.array([-.004, h * .86, -d * .50]), R @ np.array([1., 0, 0]), .009, .008, wheel, name + 'w', 14)
# ------------------------------------------------------------------ computers: one set each, middle of the set at 0, flat on y = 0
@prop
def pc_ibm():
    s = Prop('pc_ibm', .02, 1024, .85, .035, .9); s.tex = {'keys': 2.3, 'unit': 1.3, 'bezel': 1.3, 'drive': 1.3}; b, b2, dk = 'dccba0', 'eadfbe', '2b2731'
    label = words('PAW PC', 'fdf6e4', 40); label2 = words('16 KB', 'a08f68', 26)
    def unit(P, N, c):
        f = N[:, 2] > .6; x, y = P[:, 0], P[:, 1]; v_ = f * (x > -.325) * (x < -.105) * (y > .030) * (y < .078); c = mixc(c, INK, .85 * v_ * ss(.0036, .0022, np.abs(np.mod(y, .0125) - .006)))
        c = mixc(c, hx('3d6fb0'), 1. * f * (np.abs(x + .255) < .062) * (np.abs(y - .117) < .017)); c = stamp(c, label, x + .255, y - .117, .100, f); side = np.abs(N[:, 0]) > .7; return mixc(c, INK, .7 * side * (np.abs(P[:, 2] + .17) < .07) * (np.abs(y - .085) < .035) * ss(.0032, .0020, np.abs(np.mod(P[:, 2], .016) - .008)))
    block(s, (-.045, .0835, -.10), .305, .0735, .175, b, 'unit', .008, fn=unit, corner=.010)
    for x in (1, -1):
        for z in (1, -1): disc(s, (-.045 + x * .27, 0, -.10 + z * .14), (0, 1, 0), .016, .012, dk, 'foot', 12)
    for i, x in enumerate((.0, .165)):
        block(s, (x, .083, .074), .078, .058, .009, dk, 'drive%d' % i, .004, corner=.006); block(s, (x, .088, .084), .066, .0045, .0035, '0f0c14', 'slot%d' % i, .001); block(s, (x, .098, .088), .015, .016, .006, '4a4452', 'latch%d' % i, .004); ball(s, (x - .056, .043, .084), .0055, 'ff5a3c' if i == 0 else '7a2f2c', 'led%d' % i, 10, gloss=.8, ink=.4)
    block(s, (.262, .100, -.16), .006, .020, .013, 'd8432f', 'switch', .004, ry(0))
    # the tube: foot, deep housing, bezel round a sunk screen
    block(s, (-.045, .166, -.10), .110, .012, .095, dk, 'neck', .004); T = rx(-.05); C = np.array([-.045, .345, .0]); O = rrect(.205, .168, .022, 4); I = rrect(.150, .118, .030, 4)
    if len(I) != len(O): O, I = even(O, 88), even(I, 88)
    B = lambda kx, ky, dy=0: O * [kx, ky] + [0, dy]
    def hous(P, N, c): return mixc(c, INK, .8 * (np.abs(N[:, 1]) > .5) * (P[:, 1] > 0) * (np.abs(P[:, 0]) < .115) * (P[:, 2] > -.17) * (P[:, 2] < -.07) * ss(.0036, .0022, np.abs(np.mod(P[:, 2], .0145) - .007)))
    skin(s, [(B(.60, .56, .02), -.262), (B(.63, .59, .02), -.257), (B(.68, .64, .015), -.20), (B(.94, .92), -.05), (B(.96, .95), -.029), (B(.965, .955), -.028)], b, C, T, 'hous', hous, True)
    tag = words('PAW PC', '3d6fb0', 30)
    frame(s, O, I, .026, b2, C, T, 'bezel', .008, deep=(I * .945, -.018), local=True, fn=lambda P, N, c: stamp(mixc(c, hx('b9a77c'), 1. * (P[:, 2] < .013) * (np.maximum(np.abs(P[:, 0]) - .150, np.abs(P[:, 1]) - .118) < .001)), tag, P[:, 0] + .125, P[:, 1] + .143, .060, N[:, 2] > .8))
    skin(s, [(I * .99, -.030), (I * .99, -.024)], '0d1a14', C, T, 'dark')
    for i, x in enumerate((.105, .145)): disc(s, C + T @ np.array([x, -.143, .024]), T @ np.array([0, 0, 1.]), .0105, .010, '4a4452', 'knob%d' % i, 14)
    ball(s, C + T @ np.array([.070, -.143, .027]), .005, '6dff8f', 'on', 10, glow=1, ink=.4)
    # keyboard on a wedge
    K = rx(.10); kc = np.array([-.075, .026, .185]); block(s, kc, .285, .092, .017, b, 'kb', .008, K @ FLAT, corner=.014)
    g = 'b7a98a'; keyboard(s, [(1, f'F1:1:{g} F2:1:{g} _:.35 Esc:1:{g} 1 2 3 4 5 6 7 8 9 0 - = Del:1.6:{g} _:.35 7 8 9'), (1, f'F3:1:{g} F4:1:{g} _:.35 Tab:1.5:{g} Q W E R T Y U I O P [ ] \\:1.1:{g} _:.35 4 5 6'), (1, f'F5:1:{g} F6:1:{g} _:.35 Ctrl:1.8:{g} A S D F G H J K L ; Enter:2.8:{g} _:.35 1 2 3'), (1, f'F7:1:{g} F8:1:{g} _:.35 Shift:2.2:{g} Z X C V B N M , . / Shift:2.4:{g} _:.35 0 . +:1:{g}'), (1, f'F9:1:{g} F0:1:{g} _:.35 Alt:2:{g} _:.4 ~:8.6 _:.4 Caps:2:{g} _:1.55 .:1:{g}')], .0262, kc + K @ np.array([0, .016, -.002]), K, 'f3ead2', '4a4452', .013, sculpt=.0006)
    t = np.linspace(0, 1, 230); bx = curve([(.196, .026, .115), (.235, .020, .085), (.285, .020, .080), (.325, .020, .030), (.320, .024, -.060), (.262, .045, -.100)], 230); T2 = np.gradient(bx, axis=0); T2 /= np.linalg.norm(T2, axis=1)[:, None]; u = np.cross(T2, [0, 1, 0]); w = np.cross(u, T2); am = .0125 * ss(0, .06, t) * ss(1, .94, t); ph = t * 2 * math.pi * 21; s.sheet(tube(bx + (u * np.cos(ph)[:, None] + w * np.sin(ph)[:, None]) * am[:, None], .0042, 6), .002, 'cdbb90', 'coil', wrap=True, ink=.45)
    mouse(s, (.292, 0, .195), -.10, .037, .055, .032, b, b2, 'mouse'); cable(s, [(.298, .014, .140), (.310, .006, .110), (.352, .005, .080), (.375, .005, .000), (.345, .006, -.14), (.262, .030, -.200)], .0036, 'a89a78', 'mcord'); return s
@prop
def pc_modern():
    s = Prop('pc_modern', .02, 1024, .85, .035, .9); s.tex = {'keys': 2.3, 'mat': 1.2, 'board': 1.2}; w, lil, gr = 'f6f1ee', 'b79df0', '3a3450'
    def mat_(P, N, c):
        x, z = P[:, 0], P[:, 2]; c = mixc(c, hx('9a86dc'), ss(-.02, .02, z + .05 * np.sin(x * 9) - .06)); c = mixc(c, hx('7d6cc6'), ss(-.02, .02, z + .04 * np.sin(x * 11 + 2) - .16))
        for i in range(12): c = mixc(c, hx('fff3cf'), star2(x + .40 - i * .073, z - .045 + .10 * math.sin(i * 2.4), .012 + .005 * (i % 3), 4, .3))
        e = np.maximum(np.abs(x + .09) - .335, np.abs(z - .125) - .148); return mixc(c, hx('fff3cf'), .9 * ss(.0022, .0010, np.abs(np.mod(e * 0 + e + .008, 9)) ))
    block(s, (-.09, .003, .125), .345, .158, .003, 'b7a5ec', 'mat', .002, FLAT, fn=mat_, corner=.025)
    plate(s, rrect(.095, .065, .02, 5), .005, w, (-.09, .0055, -.14), FLAT, 'foot', gloss=.4); plate(s, [(-.026, 0), (.026, 0), (.018, .19), (-.018, .19)], .009, 'd9d3e2', (-.09, .008, -.165), rx(.06), 'post')
    M = rx(-.04); C = np.array([-.09, .285, -.135]); O = rrect(.350, .168, .014, 4); skin(s, [(O * [.55, .6], -.040), (O * [.62, .68], -.036), (offs(O, -.01), -.012), (O, -.006), (O, .008), (offs(O, -.003), .012)], w, C, M, 'mon', gloss=.3)
    plate(s, rrect(.341, .159, .009, 3), .002, '17131f', C + M @ np.array([0, 0, .0125]), M, 'glassback', .001, ink=.3); block(s, C + M @ np.array([0, .178, .004]), .022, .010, .010, gr, 'cam', .004, M); ball(s, C + M @ np.array([0, .178, .013]), .006, '8fd8ff', 'lens', 10, gloss=1, ink=.4)
    K = rx(.05); kc = np.array([-.135, .017, .130]); block(s, kc, .183, .070, .010, w, 'kb', .006, K @ FLAT, corner=.012); p_, l_, m_ = 'f7a9c4', 'c7b3f5', 'a7e3d3'
    keyboard(s, [(1, f'Esc:1:{p_} 1 2 3 4 5 6 7 8 9 0 - = .:1:{l_}'), (1, f'Tab:1.4:{l_} Q W E R T Y U I O P [ ] .:.6:{l_}'), (1, f'Caps:1.7:{l_} A S D F G H J K L ; Enter:2.3:{p_}'), (1, f'Shift:2.1:{l_} Z X C V B N M , . / .:1.9:{l_}'), (1, f'Ctrl:1.3:{l_} Fn:1.2:{l_} Alt:1.2:{l_} ~:5.6:{m_} Alt:1.2:{l_} .:1.1:{l_} .:1.2:{l_} .:1.2:{l_}')], .0252, kc + K @ np.array([0, .009, 0]), K, 'fffaf0', '5b4f78', .013, gap=.0026, sculpt=.0005)
    mouse(s, (.135, .006, .140), .12, .030, .046, .030, w, 'fffaf6', 'mouse', p_)
    # glass case, turned a little so both panes show
    A = ry(.38); c0 = np.array([.385, 0, -.075]); q = lambda *a: c0 + A @ np.array(a, float); H = .345; hx_, hz_ = .078, .150
    for n_, c, a, b, d, R in (('bot', (0, .026, 0), hx_, hz_, .014, FLAT), ('top', (0, H, 0), hx_, hz_, .011, FLAT), ('back', (0, .185, -hz_ + .008), hx_, .160, .008, None), ('right', (hx_ - .007, .185, 0), hz_, .160, .007, SIDE)): block(s, q(*c), a, b, d, w, n_, .005, A if R is None else A @ R, gloss=.3)
    for x in (1, -1):
        for z in (1, -1): disc(s, q(x * .055, 0, z * .12), (0, 1, 0), .013, .013, gr, 'cf', 10)
    block(s, q(hx_ - .016, .185, -.012), hz_ * .84, .135, .003, '4b4270', 'board', .001, A @ SIDE, fn=lambda P, N, c: (lambda L: mixc(mixc(c, hx('8f7fd0'), .9 * ss(.0024, .0012, np.abs(np.mod(L[:, 1] + .35 * np.abs(np.mod(L[:, 2], .06) - .03), .024) - .012))), hx('ffd98a'), ss(.0045, .0035, np.hypot(np.mod(L[:, 1], .048) - .024, np.mod(L[:, 2], .06) - .030))))((P - c0) @ A), ink=.5)
    block(s, q(.018, .135, -.030), .034, .021, .098, 'fbf7ff', 'gpu', .005, A); block(s, q(-.017, .135, -.030), .003, .006, .085, 'ff9ed0', 'gpul', .001, A, ink=.4, glow=1)
    ax = A @ np.array([-1., 0, 0])
    disc(s, q(.050, .235, -.050), ax, .042, .040, 'e9e2f6', 'cool', 20); ring(s, q(.008, .235, -.050), ax, .036, .0055, '8ff2ff', 'cr', 28, 7, glow=1, ink=.5)
    for i in range(3): y = .085 + i * .098; disc(s, q(.050, y, .098), ax, .044, .020, '5a4f86', 'fan%d' % i, 20, ink=.6); ring(s, q(.028, y, .098), ax, .038, .0052, ['ff9ed0', 'c5a5ff', '8ff2ff'][i], 'fr%d' % i, 28, 7, glow=1, ink=.5)
    for i in range(3): block(s, q(.045, .245, .006 + i * .013), .012, .036, .0035, ['ffd98a', 'fbf7ff', 'ffd98a'][i], 'ram%d' % i, .002, A, ink=.4)
    # somebody lives on the graphics card
    k = lambda x, y, z: q(-.004 + x, .156 + y, .020 + z); s.part('kb', lambda p: ellipsoid(p, tuple(k(0, .022, 0)), (.017, .023, .018)), 'ffb765', fine=.006, hard=False); s.part('kh', lambda p: smin(ellipsoid(p, tuple(k(0, .055, .002)), (.022, .018, .019)), np.minimum(capsule(p, tuple(k(-.012, .066, 0)), tuple(k(-.015, .080, 0)), .006, .002), capsule(p, tuple(k(.012, .066, 0)), tuple(k(.015, .080, 0)), .006, .002)), .006), 'ffb765', fine=.006, hard=False)
    return s
@prop
def pc_x220t():
    s = Prop('pc_x220t', .02, 1024, .85, .035, .9); s.tex = {'keys': 2.0, 'base': 1.4, 'nub': 3, 'tb': 1.5, 'led': 2}; b, b2 = '25242f', '2f2e3b'; Y = .046
    badge = words('CatPad', 'd9d6e0', 40); mod = words('X220t', 'c9c6d2', 26)
    def deck(P, N, c):
        t = N[:, 1] > .7; x, z = P[:, 0], P[:, 2]; c = mixc(c, INK, .8 * t * (np.abs(x) < .234) * (np.abs(z + .050) < .099)); c = stamp(c, badge, x - .185, -(z - .143), .078, t); return stamp(c, mod, x + .195, -(z - .143), .052, t)
    block(s, (0, .025, 0), .255, .178, .021, b, 'base', .005, FLAT, fn=deck, corner=.010); block(s, (0, .030, -.190), .150, .016, .016, b2, 'batt', .005)
    for x in (1, -1):
        for z in (1, -1): disc(s, (x * .215, 0, z * .14), (0, 1, 0), .012, .008, '18151c', 'ft', 10)
    k, l = '26232c', 'ded9e8'; at = keyboard(s, [(.62, 'Esc:1.2 _:.35 .:.8 .:.8 .:.8 .:.8 _:3.65 PrSc ScLk Paus _:.4 Ins Home PgUp'), (.62, 'F1 F2 F3 F4 _:.4 F5 F6 F7 F8 _:.4 F9 F10 F11 F12 _:.2 Del End PgDn'.replace('F1 ', 'F1:.95 ', 1)), (1, '` 1 2 3 4 5 6 7 8 9 0 - = Back:1.95'), (1, 'Tab:1.45 Q W E R T Y U I O P [ ] \\:1.5'), (1, "Caps:1.7 A S D F G H J K L ; ' Enter:2.25:26232c:8fd0ff"), (1, 'Shift:2.2 Z X C V B N M , . / Shift:2.75'), (1, 'Fn:1:26232c:8fd0ff Ctrl:1.15 .:.9 Alt:1.1 ~:5.1 Alt:1.1 .:.9 Ctrl:1.1 <:.87 v:.87 >:.86')], .0309, (0, Y - .001, -.050), np.eye(3), k, l, .0085, gap=.0030)
    nx = (at['G'][0] + at['H'][0]) / 2; nz = -.050 + at['G'][1] + .0125
    s.sheet(turn(nx, nz, [(Y, .002), (Y + .001, .0080), (Y + .009, .0080), (Y + .0105, .0125), (Y + .0155, .0130), (Y + .0190, .0090), (Y + .0198, .001)], 18, 3), .001, 'f0202c', 'nub', wrap=True, ink=.6, fn=lambda P, N, c, st: mixc(c, hx('ff7a78'), .8 * (N[:, 1] > .5) * (np.hypot(np.mod(P[:, 0] - nx, .005) - .0025, np.mod(P[:, 2] - nz, .005) - .0025) < .0012)))
    block(s, (nx, Y + .0015, .120), .052, .032, .0018, '45414e', 'pad', .0012, FLAT, corner=.004, ink=.6, fn=lambda P, N, c: mixc(c, hx('5d5868'), .8 * ss(.0014, .0009, np.hypot(np.mod(P[:, 0], .006) - .003, np.mod(P[:, 2], .006) - .003)) * (N[:, 1] > .7)))
    for i, (x, w_, c) in enumerate(((-.036, .017, 'e2333c'), (0, .015, '4f9be0'), (.036, .017, 'e2333c'))): block(s, (nx + x, Y + .0035, .076), w_, .0105, .0040, k, 'tb%d' % i, .0025, FLAT, corner=.004, ink=.6, fn=lambda P, N, q, c=c, x=x: mixc(q, hx(c), 1. * (np.abs(P[:, 2] - .083) < .0018) * (N[:, 1] > .7)))
    for i, c in enumerate(('7dff9a', '7dff9a', 'ffc65a')): block(s, (-.226 + .016 * i, Y + .0012, .062), .0050, .0024, .0016, c, 'led%d' % i, .0008, FLAT, glow=1, ink=.25)
    # one swivel post in the middle, the screen turned on it
    disc(s, (0, Y - .002, -.150), (0, 1, 0), .046, .010, b2, 'swiv', 26); R = ry(-.40) @ rx(-.17); H = np.array([0, Y + .006, -.150]); block(s, H + R @ np.array([0, .012, 0]), .032, .018, .009, '504c5a', 'hinge', .004, R)
    C = H + R @ np.array([0, .198, 0]); O = even(rrect(.255, .176, .012, 4), 88); I = even(rrect(.208, .121, .004, 4), 88) + [0, .010]
    skin(s, [(offs(O, -.005), -.016), (O, -.011), (O, .004), (offs(O, -.002), .006)], b, C, R, 'lid', lambda P, N, c: stamp(mixc(c, hx('e2333c'), 1. * (N[:, 2] < -.7) * (np.hypot(P[:, 0] - .197, P[:, 1] + .118) < .005)), badge[:, ::-1], P[:, 0] - .150, P[:, 1] + .138, .100, N[:, 2] < -.7), True)
    frame(s, offs(O, -.001), I, .006, b2, C + R @ np.array([0, 0, .0115]), R, 'rim', .002, local=True, fn=lambda P, N, c: stamp(c, badge, P[:, 0] + .192, P[:, 1] + .145, .062, N[:, 2] > .7), ink=.7); skin(s, [(offs(I, .002), .0055), (offs(I, .002), .0075)], '101418', C, R, 'dark', ink=0)
    for i in range(4): block(s, C + R @ np.array([.232, -.05 + i * .020, .018]), .0085, .0055, .002, '55505f', 'sb%d' % i, .001, R, ink=.5)
    for i, c in enumerate(('7dff9a', '8fd0ff')): block(s, C + R @ np.array([.10 + .018 * i, -.145, .018]), .0055, .0025, .0012, c, 'sl%d' % i, .0006, R, glow=1, ink=.25)
    # the pen lies in front
    a, d = np.array([.285, .0085, .175]), np.array([.03, 0, -.30]); d = d / np.linalg.norm(d); s.sheet(tube([a, a + d * .004, a + d * .022, a + d * .024, a + d * .190, a + d * .192, a + d * .212, a + d * .216], [.001, .002, .0075, .0085, .0085, .0088, .0085, .002], 12), .001, b, 'pen', wrap=True, ink=.6, fn=lambda P, N, c, st: mixc(c, hx('e2333c'), 1. * (((P - a) @ d) > .1905))); return s
# ------------------------------------------------------------------ the cabinet nobody remembers
@prop
def polybius():
    s = Prop('polybius', .02, 1024, .95, .06, .9); s.tex = {'side': 1.2, 'cm': 1.5, 'red': 1.8}; bk, b2, cy = '23202f', '322e42', '5fe9f5'; W = .300
    side = [(-.30, .012), (.235, .012), (.235, .600), (.345, .690), (.352, .752), (.150, .862), (.050, 1.190), (.188, 1.222), (.222, 1.440), (.200, 1.470), (-.262, 1.470), (-.30, 1.430)]; O = ccw(np.array(side))
    def deco(P, N, c):
        z, y = P[:, 2], P[:, 1]; on = np.abs(N[:, 0]) > .7; e = prism((z, y), 0 * z, O, 1).astype(float); t = (y - 1.02) * .80 + (z + .06) * .60
        for i in range(3): c = mixc(c, hx(cy), ss(.0185, .0170, np.abs(t + .095 * i)) * on * ss(-.018, -.020, e))
        for x0, y0, r, f in ((-.215, .345, .030, 1), (-.150, .270, .018, 1), (-.235, .215, .014, -1), (.165, .505, .026, 1), (.110, .570, .014, -1), (.175, 1.385, .020, 1), (.125, 1.335, .011, -1)): u, w_ = z - x0, (y - y0) * f; c = mixc(c, hx('fbfaff'), ss(.0015, -.0005, np.maximum(-w_ - r * .55, np.abs(u) * .866 + w_ * .5 - r * .55)) * on)
        return mixc(c, hx('7a4fd0'), 1. * (np.abs(N[:, 0]) < .5))
    for x in (1, -1): plate(s, [(-z, y) for z, y in side], .014, bk, (x * W, 0, 0), SIDE, 'side%d' % x, .004, fn=deco)
    w = W - .013; block(s, (0, .735, -.285), w, .715, .008, bk, 'back', .003); block(s, (0, 1.452, -.06), w, .19, .008, bk, 'top', .003, FLAT); block(s, (0, .035, .195), w, .030, .010, '16131c', 'toe', .003); block(s, (0, .335, .205), w, .270, .012, b2, 'kick', .003)
    # coin door
    block(s, (0, .330, .222), .150, .190, .008, '4a4658', 'door', .006, fn=lambda P, N, c: mixc(c, INK, .85 * (N[:, 2] > .7) * ss(.0022, .0012, np.abs(np.maximum(np.abs(P[:, 0]) - .136, np.abs(P[:, 1] - .330) - .176))))); one = words('1 COIN', 'fbfaff', 34)
    for x in (1, -1):
        block(s, (x * .066, .395, .232), .044, .068, .007, '26222e', 'cm%d' % x, .004); block(s, (x * .066, .408, .240), .029, .040, .005, 'ff2f36', 'red%d' % x, .003, glow=1, fn=lambda P, N, c, x=x: mixc(mixc(c, hx('ffd0b0'), .75 * ss(.034, .010, np.hypot(P[:, 0] - x * .066, P[:, 1] - .408))), hx('2a0810'), 1. * (np.abs(P[:, 0] - x * .066) < .0042) * (np.abs(P[:, 1] - .412) < .022)))
        block(s, (x * .066, .250, .232), .038, .042, .007, '26222e', 'ret%d' % x, .004); block(s, (x * .066, .244, .238), .026, .026, .005, '8f1c26', 'flap%d' % x, .003, glow=1, fn=lambda P, N, c: mixc(c, hx('ff4a44'), ss(.262, .225, P[:, 1])))
    disc(s, (0, .330, .230), (0, 0, 1), .012, .006, 'c9ced8', 'lock', 16, gloss=.8)
    # control panel
    ext(s, [(.215, .600), (.334, .694), (.340, .738), (.120, .850), (.120, .600)], w, b2, 0, 'ctrl', .006, fn=lambda P, N, c: mixc(c, hx('7a4fd0'), 1. * (N[:, 1] > .6) * (ss(.0035, .0022, np.abs(np.abs(P[:, 0]) - .262)) * (P[:, 2] > .145) * (P[:, 2] < .322) + (np.abs(P[:, 0]) < .264) * (ss(.0035, .0022, np.abs(P[:, 2] - .322)) + ss(.0035, .0022, np.abs(P[:, 2] - .145))))))
    n = np.array([0, .891, .454]); up = np.array([0, .454, -.891]); o = np.array([0, .794, .230]); at = lambda x, y, h=0: o + np.array([x, 0, 0]) + up * y + n * h
    disc(s, at(0, -.005), n, .040, .006, '16131c', 'jb', 24); a = at(0, -.005, .004); t = n * .062; rod(s, a, a + t, .0065, .0065, 'c9ced8', 'js', 10, gloss=.8); ball(s, a + t * 1.25, .024, '17141d', 'jt', 18, gloss=1)
    for i, (x, y, c) in enumerate(((-.200, -.014, '17141d'), (-.112, .006, '9a5cff'), (.112, .006, '9a5cff'), (.200, -.014, '17141d'))): disc(s, at(x, y), n, .029, .006, '4a4658', 'br%d' % i, 22); disc(s, at(x, y, .004), n, .021, .012, c, 'bt%d' % i, 20, gloss=.9)
    for i, x in enumerate((-.070, .070)): disc(s, at(x, .086), n, .012, .008, 'fbfaff', 'st%d' % i, 14, ink=.7)
    # deep screen
    u = np.array([0, .345, -.112]); u /= np.linalg.norm(u); R = np.stack([[1., 0, 0], u, np.cross([1, 0, 0], u)], 1); C = np.array([0, 1.026, .064]); I = rrect(.238, .152, .020, 4); O2 = even(rrect(w, .186, .006, 4), 96); I = even(I, 96); frame(s, O2, I, .012, '1a1722', C, R, 'bez', .004, deep=(I * [.93, .92], -.062), local=True, fn=lambda P, N, c: mixc(c, hx('6b3fc0'), .8 * (N[:, 2] > .7) * ss(.0028, .0016, np.abs(np.maximum(np.abs(P[:, 0]) - .250, np.abs(P[:, 1]) - .164))))); skin(s, [(I * .96, -.072), (I * .96, -.066)], '07060c', C, R, 'dark', ink=0)
    # marquee box and the grille under it
    ext(s, [(.030, 1.205), (.165, 1.232), (.192, 1.420), (.180, 1.445), (.030, 1.445)], w, b2, 0, 'marq', .004, fn=lambda P, N, c: mixc(c, INK, .95 * (N[:, 1] < -.6) * (np.abs(P[:, 0]) < .20) * ss(.0042, .0030, np.hypot(np.mod(P[:, 0], .016) - .008, np.mod(P[:, 2], .016) - .008))))
    u = np.array([0, .188, .027]); u /= np.linalg.norm(u); R = np.stack([[1., 0, 0], u, np.cross([1, 0, 0], u)], 1); frame(s, even(rrect(w - .004, .094, .006, 3), 80), even(rrect(w - .020, .080, .006, 3), 80), .006, '16131c', np.array([0, 1.327, .1815]) + R[:, 2] * .004, R, 'mrim', .003); return s
# ------------------------------------------------------------------ guitar: y along the neck, front to +z
def guitar(s, R, c, k=1.0):
    ice, wh, ch = 'a9dcee', 'fbfaf4', 'c9ced8'; c = np.array(c, float); at = lambda x, y, z: c + R @ (np.array([x, y, z], float) * k); pl = lambda O, d, col, x, y, z, name, r=.002, **q: plate(s, np.array(O) * k, d * k, col, at(x, y, z), R, name, r * k, **q)
    B = curve([(.0, -.200, 0), (.070, -.196, 0), (.132, -.166, 0), (.162, -.105, 0), (.156, -.045, 0), (.128, .010, 0), (.121, .050, 0), (.136, .098, 0), (.153, .140, 0), (.150, .172, 0), (.130, .180, 0), (.108, .146, 0), (.084, .106, 0), (.046, .082, 0), (-.040, .090, 0), (-.068, .116, 0), (-.090, .162, 0), (-.114, .212, 0), (-.140, .236, 0), (-.161, .210, 0), (-.158, .160, 0), (-.140, .100, 0), (-.128, .050, 0), (-.140, -.005, 0), (-.166, -.060, 0), (-.168, -.120, 0), (-.136, -.174, 0), (-.072, -.198, 0), (.0, -.200, 0)], 130)[:-1, :2]
    B = soften(even(B, 110), 2); shine = lambda P, N, q: mixc(mixc(q, hx('d4f1f8'), .8 * ss(.02, .06, P[:, 1] / k + .25 * P[:, 0] / k - .10) * (N[:, 2] > .3)), hx('6fb3cf'), .55 * ss(-.02, -.035, prism((P[:, 0] / k, P[:, 1] / k), P[:, 0] * 0, B, 1) * -1 - .035 + .004))
    plate(s, B * k, .024 * k, ice, at(0, 0, 0), R, 'body', .012 * k, 4, gloss=.9, fn=lambda P, N, q: mixc(q, hx('d9f3fa'), .75 * (N[:, 2] > .2) * ss(-.03, .03, P[:, 1] / k * .8 - P[:, 0] / k * .6 - .09)), local=True)
    G = soften(even(curve([(-.040, .083, 0), (-.070, .108, 0), (-.096, .150, 0), (-.116, .180, 0), (-.131, .172, 0), (-.130, .140, 0), (-.112, .094, 0), (-.082, .040, 0), (-.066, .000, 0), (-.062, -.050, 0), (-.048, -.078, 0), (.040, -.080, 0), (.062, -.106, 0), (.092, -.142, 0), (.122, -.130, 0), (.134, -.090, 0), (.122, -.040, 0), (.098, .008, 0), (.094, .050, 0), (.112, .100, 0), (.130, .134, 0), (.119, .138, 0), (.089, .096, 0), (.046, .074, 0), (-.040, .083, 0)], 120)[:-1, :2], 90), 1)
    pl(G, .0022, wh, 0, 0, .0255, 'guard', .001, ink=.6, gloss=.3, local=True, fn=lambda P, N, q: mixc(q, hx('8f8a94'), 1. * (np.min([np.hypot(P[:, 0] / k - x, P[:, 1] / k - y) for x, y in ((-.121, .166), (-.112, .105), (.121, .124), (.103, .068), (.122, -.055), (.100, -.130), (-.055, -.066))], 0) < .0032)))
    for i, (y, a) in enumerate(((.046, 0), (.001, 0), (-.050, -.16))):
        Z = R @ rz(a); plate(s, rrect(.039, .0095, .009, 4) * k, .0055 * k, 'fffdf8', at(0, y, .030), Z, 'pu%d' % i, .002 * k, ink=.7, local=True, fn=lambda P, N, q: mixc(q, hx('6d6874'), 1. * (np.hypot(np.mod(P[:, 0] / k, .0115) - .00575, P[:, 1] / k) < .0031) * (np.abs(P[:, 0]) / k < .034) * (N[:, 2] > .7)))
    for i, (x, y) in enumerate(((.066, -.058), (.086, -.090), (.104, -.118))): disc(s, at(x, y, .027), R @ np.array([0, 0, 1.]), .0125 * k, .013 * k, wh, 'kn%d' % i, 16, ink=.7)
    a = at(.052, -.026, .027); rod(s, a, a + R @ np.array([.006, .010, .016]) * k, .0028 * k, .0034 * k, wh, 'sel', 8, ink=.5)
    pl(rrect(.041, .021, .003, 2), .005, ch, 0, -.102, .028, 'bridge', gloss=.9)
    for i in range(6): pl(rrect(.0052, .011, .001, 1), .0032, 'eef1f6', -.0285 + i * .0114, -.100, .036, 'sad%d' % i, .001, gloss=.8, ink=.5)
    w = [at(*p) for p in ((.034, -.108, .034), (.040, -.106, .050), (.056, -.080, .060), (.082, -.024, .062), (.096, .018, .062))]; s.sheet(tube(curve(w, 16), .0036 * k, 8), .001, ch, 'bar', wrap=True, gloss=.9, ink=.7); d = w[-1] - w[-2]; d /= np.linalg.norm(d); rod(s, w[-1] - d * .004, w[-1] + d * .030 * k, .0062 * k, .0055 * k, wh, 'tip', 10, ink=.7)
    pl(rrect(.013, .030, .012, 5), .002, ch, .128, -.150, .0225, 'jack', .001, gloss=.9, ink=.5)
    # neck, frets, head
    y0, y1 = .064, .640; neck = lambda P, N, q: (lambda y, x: mixc(mixc(q, hx('8d8a90'), 1. * (np.min([np.abs(y - (y1 - (y1 + .100) * (1 - 2 ** (-f / 12)))) for f in range(1, 22)], 0) < .0019) * (N[:, 2] > .5)), hx('2a2430'), 1. * (np.min([np.hypot(x - e, y - (y1 - (y1 + .100) * (1 - (2 ** (-f / 12) + 2 ** (-(f - 1) / 12)) / 2))) for f, e in ((3, 0), (5, 0), (7, 0), (9, 0), (12, .010), (12, -.010), (15, 0), (17, 0), (19, 0))], 0) < .0050) * (N[:, 2] > .5)))((P @ np.eye(3))[:, 1] / k, P[:, 0] / k)
    plate(s, np.array([(-.029, y0), (.029, y0), (.0215, y1), (-.0215, y1)]) * k, .011 * k, 'eabf7c', at(0, 0, .029), R, 'neck', .005 * k, 3, fn=neck, local=True, gloss=.5); pl(rrect(.0215, .003, .001, 1), .0125, 'fff6e4', 0, y1 + .002, .029, 'nut', .001, ink=.6)
    Hd = soften(even(curve([(-.0215, 0, 0), (.0215, 0, 0), (.030, .020, 0), (.050, .030, 0), (.062, .052, 0), (.052, .074, 0), (.040, .090, 0), (.030, .140, 0), (.014, .176, 0), (-.012, .184, 0), (-.028, .160, 0), (-.036, .090, 0), (-.040, .036, 0), (-.0215, 0, 0)], 80)[:-1, :2], 60), 1)
    from props_food import paw2
    pl(Hd, .008, 'eabf7c', 0, y1 + .004, .024, 'head', .003, gloss=.5, local=True, fn=lambda P, N, q: mixc(q, hx('5a90b0'), paw2(P[:, 0] / k - .030, P[:, 1] / k - .052, .015) * (N[:, 2] > .7)))
    for i in range(6):
        y = y1 + .030 + i * .0235; x = -.026 + i * .0030; disc(s, at(x + .008, y, .031), R @ np.array([0, 0, 1.]), .0056 * k, .012 * k, ch, 'peg%d' % i, 10, gloss=.9, ink=.5); a = at(x - .010, y, .020); rod(s, a, at(x - .030, y, .020), .0026 * k, .0026 * k, ch, 'sh%d' % i, 6, ink=.4); s.sheet(tube([at(x - .030, y, .020), at(x - .031, y, .020), at(x - .043, y, .020), at(x - .044, y, .020)], np.array([.001, .0072, .0072, .001]) * k, 8), .001, 'eef1f6', 'tn%d' % i, wrap=True, gloss=.8, ink=.5)
        sx, nx = -.0285 + i * .0114, -.0165 + i * .0066; s.sheet(tube([at(sx * .92, -.100, .0415), at(nx, y1 + .002, .0425), at(x + .008, y, .036)], .00095 * k, 4), .0003, 'f4f4f8', 'str%d' % i, wrap=True, ink=0)
def picks(s, base, cols, R=np.eye(3), dx=.05, z=0.0):
    O = soften(even(np.array([(0, -.026), (.012, -.012), (.022, .012), (.016, .022), (0, .024), (-.016, .022), (-.022, .012), (-.012, -.012)]), 36), 2)
    for i, col in enumerate(cols): plate(s, O, .0028, col, np.array(base) + R @ np.array([(i - (len(cols) - 1) / 2) * dx, 0, z]), R @ rz(.25 * math.sin(i * 2.3)), 'pick%d' % i, .0015, ink=.7, local=True, fn=lambda P, N, c: mixc(c, hx('fffaf0'), star2(P[:, 0], P[:, 1], .009) * (np.abs(N[:, 2]) > .7)), gloss=.5)
PICKS = ['f26a8d', 'ffd15c', '6fd6b4', '9a7cf0']
@prop
def guitar_stand():
    s = Prop('guitar_stand', .02, 1024, .85, .05, .9); s.tex = {'body': 1.2, 'guard': 1.4, 'pu': 1.6, 'neck': 1.5, 'head': 1.6, 'pick': 1.5}; R = rx(-.17); k = 1.0; bk = '2f2b36'; guitar(s, R, (0, .330, .02), k)
    up = lambda x, y, z: np.array([0, .330, .02]) + R @ np.array([x, y, z])
    top = up(0, .47, -.028); foot = np.array([0, .10, -.045]); rod(s, foot, top, .013, .011, bk, 'mast', 12)
    for x in (1, -1):
        s.sheet(tube(curve([foot, (x * .06, .085, .02), (x * .170, .030, .150), (x * .200, .012, .200)], 18), .0115, 9), .002, bk, 'leg%d' % x, wrap=True); ball(s, (x * .200, .014, .200), (.020, .014, .020), 'f26a8d', 'cap%d' % x)
        a = up(x * .085, -.214, -.050); s.sheet(tube(curve([foot + [0, .02, 0], (x * .05, .118, -.02), tuple(a), tuple(up(x * .085, -.214, .035)), tuple(up(x * .085, -.196, .046))], 18), .0095, 9), .002, bk, 'arm%d' % x, wrap=True); rod(s, up(x * .085, -.2135, -.030), up(x * .085, -.2135, .034), .0125, .0125, '6d6880', 'foam%d' % x, 10)
        s.sheet(tube(curve([tuple(top), tuple(up(x * .030, .474, -.024)), tuple(up(x * .042, .476, .012)), tuple(up(x * .040, .478, .040))], 12), .008, 8), .002, bk, 'yoke%d' % x, wrap=True)
    s.sheet(tube(curve([foot, (0, .07, -.12), (0, .014, -.215)], 12), .0115, 9), .002, bk, 'legb', wrap=True); ball(s, (0, .014, -.215), (.020, .014, .020), 'f26a8d', 'capb')
    for i, (x, z, a) in enumerate(((-.115, .235, .5), (-.065, .262, 2.2), (.075, .250, 4.0))): picks(s, (x, .0032, z), [PICKS[i]], ry(a) @ FLAT)
    return s
@prop
def guitar_wall():
    s = Prop('guitar_wall', .02, 1024, .85, .05, .9); s.tex = {'body': 1.2, 'guard': 1.4, 'pu': 1.6, 'neck': 1.5, 'head': 1.6, 'pick': 1.5}; s.back = True; c = (0, -.235, .062); guitar(s, np.eye(3), c)
    y = c[1] + .610; block(s, (0, y, .012), .052, .078, .012, '9a6236', 'mount', .004, fn=wood(1), corner=.02); rod(s, (0, y, .020), (0, y, .050), .013, .011, '2f2b36', 'arm', 12)
    for x in (1, -1): s.sheet(tube(curve([(0, y, .050), (x * .032, y, .052), (x * .040, y + .006, .085), (x * .040, y + .012, .112)], 14), .0095, 9), .002, '2f2b36', 'yoke%d' % x, wrap=True); ball(s, (x * .040, y + .013, .114), .0125, '2f2b36', 'yk%d' % x, 12)
    block(s, (.200, .240, .008), .105, .045, .008, '9a6236', 'board', .004, fn=wood(0), corner=.012); block(s, (.200, .218, .020), .095, .010, .007, 'b27a44', 'lip', .003, fn=wood(0)); picks(s, (.200, .245, .021), PICKS, rx(-.10), .046); return s
# ------------------------------------------------------------------ desks: 1.40 x .70, flat top at .62
def knob(s, c, col='d9a43a', r=.017, name='k', ax=(0, 0, 1)): c = np.array(c, float); a = np.array(ax, float); disc(s, c, a, r * .55, r * .9, col, name + 's', 10, gloss=.8, ink=.6); ball(s, c + a * r * 1.3, r, col, name, 14, gloss=.9)
def grain(col, dark='6b3f2a', ax=0, f=1.0): return dict(col=col, fn=wood(ax, dark, f), flow=np.eye(3)[ax])
@prop
def desk_wood():
    """Cubby desk on slim splayed legs, brass feet."""
    s = Prop('desk_wood', .02, 1024, .95, .05); a, b, d = 'c98a52', 'b87843', '7a4a30'
    block(s, (0, .605, 0), .700, .350, .015, name='top', r=.007, R=FLAT, corner=.035, **grain(a)); block(s, (0, .425, -.005), .655, .315, .011, name='low', r=.004, R=FLAT, **grain(b)); block(s, (0, .505, -.312), .655, .078, .008, name='back', r=.002, **grain(d))
    for x in (-.645, -.215, .215, .645): block(s, (x, .513, -.005), .310, .079, .010, name='wall%d' % (x * 100), r=.003, R=SIDE, **grain(b, ax=2))
    for i, x in enumerate((-.430, .430)):
        block(s, (x, .513, .295), .198, .070, .014, name='dr%d' % i, r=.006, **grain(a)); s.pen([(x - .180, .567, .3095), (x + .180, .567, .3095)], .0022, .5); knob(s, (x, .513, .309), name='kn%d' % i, r=.020)
    for j, (c, w, h, x) in enumerate((('4f86b8', .016, .058, -.165), ('d9584a', .013, .050, -.133), ('f0c25a', .015, .062, -.103), ('6fae8c', .012, .047, -.074))): block(s, (x, .436 + h, .12), w, h, .10, c, 'bk%d' % j, .004, fn=lambda P, N, q, h=h: mixc(q, hx('fff3d6'), 1. * (np.abs(np.abs(P[:, 1] - .436 - h) - h * .62) < .004)))
    for i, (x, z) in enumerate([(1, 1), (1, -1), (-1, 1), (-1, -1)]):
        t, f = np.array([x * .575, .418, z * .235]), np.array([x * .650, 0, z * .300]); m = t + (f - t) * .80; rod(s, t, m, .033, .024, name='leg%d' % i, fn=lambda P, N, c, st: wood(1)(P, N, c), col=a, flow=(0, 1, 0)); rod(s, m, f, .0245, .018, 'd9a43a', 'tip%d' % i, gloss=.8); disc(s, t + [0, -.004, 0], (0, 1, 0), .050, .012, b, 'pl%d' % i)
    return s
@prop
def desk_goth():
    """Dark oak: turned legs, pointed arches, a red leather writing surface."""
    s = Prop('desk_goth', .02, 1024, .95, .05); a, b, g = '4e3230', '3c2629', 'c79a45'; dk = '1f1319'
    def top(P, N, c): t = N[:, 1] > .7; e = np.maximum(np.abs(P[:, 0]) - .600, np.abs(P[:, 2]) - .255); c = mixc(wood(0, dk)(P, N, c), hx('6d1f33') * (1 + .05 * np.sin(P[:, 0] * 31 + 2 * np.sin(P[:, 2] * 23)))[:, None], t * ss(.0015, -.0015, e)); c = mixc(c, hx(g), .95 * t * (ss(.0042, .0030, np.abs(e + .014)) + ss(.0022, .0012, np.abs(e + .026)))); k = np.hypot(np.abs(P[:, 0]) - .562, np.abs(P[:, 2]) - .217); return mixc(c, hx(g), .95 * t * star2(np.abs(P[:, 0]) - .556, np.abs(P[:, 2]) - .211, .024, 4, .3))
    block(s, (0, .610, 0), .700, .350, .010, a, 'top', .005, FLAT, fn=top, corner=.012); block(s, (0, .592, 0), .682, .332, .009, b, 'mould', .008, FLAT, fn=wood(0, dk), corner=.010)
    def arch(w, n, h0, h1):                                          # a board whose lower edge is a row of pointed arches
        P = [(w, h1), (-w, h1), (-w, 0)]; c = 2 * w / n
        for i in range(n):
            x0 = -w + c * i; m, q = .018, c - .036
            for t in np.linspace(0, 1, 8): P.append((x0 + m + q * .5 * (1 - math.cos(t * math.pi / 2)) , h0 * math.sin(t * math.pi / 2) ** .8))
            for t in np.linspace(1, 0, 8)[1:]: P.append((x0 + m + q - q * .5 * (1 - math.cos(t * math.pi / 2)), h0 * math.sin(t * math.pi / 2) ** .8))
            P.append((x0 + c, 0)) if i < n - 1 else None
        P.append((w, 0)); return np.array(P)
    plate(s, arch(.590, 5, .066, .185), .011, a, (0, .398, .300), None, 'apron', .004, fn=lambda P, N, c: mixc(wood(0, dk)(P, N, c), hx(g), .9 * (N[:, 2] > .7) * ss(.0030, .0020, np.abs(P[:, 1] - .478)))); block(s, (0, .490, -.300), .590, .092, .010, b, 'backb', .003, fn=wood(0, dk))
    for x in (1, -1): plate(s, arch(.245, 2, .066, .185), .010, b, (x * .615, .398, 0), SIDE, 'sd%d' % x, .004, fn=wood(2, dk))
    for i, x in enumerate((-.355, 0, .355)): block(s, (x, .533, .314), .150, .038, .007, '5c3c36', 'dr%d' % i, .005, fn=wood(0, dk)); disc(s, (x, .540, .321), (0, 0, 1), .014, .006, g, 'rs%d' % i, 14, gloss=.8, ink=.7); ring(s, (x, .522, .331), (0, .25, 1), .017, .0036, g, 'rg%d' % i, 22, 7, gloss=.8, ink=.7)
    for i, (x, z) in enumerate([(1, 1), (1, -1), (-1, 1), (-1, -1)]):
        s.sheet(turn(x * .625, z * .285, [(0, .004), (.001, .024), (.020, .036), (.045, .036), (.062, .022), (.072, .022), (.088, .034), (.104, .022), (.150, .021), (.240, .034), (.330, .023), (.342, .023), (.356, .035), (.370, .023), (.384, .023), (.385, .004)], 18), .002, a, 'leg%d' % i, wrap=True, fn=lambda P, N, c, st: wood(1, dk)(P, N, c)); block(s, (x * .625, .484, z * .285), .036, .100, .036, a, 'post%d' % i, .005, fn=wood(1, dk), flow=(0, 1, 0)); 
        if z > 0: block(s, (x * .625, .490, .323), .013, .070, .003, b, 'pan%d' % i, .002, ink=.6); ball(s, (x * .625, .490, .327), .009, g, 'pn%d' % i, 10, gloss=.8, ink=.6)
    for x in (1, -1): rod(s, (x * .625, .080, -.270), (x * .625, .080, .270), .014, .014, b, 'st%d' % x, 10)
    rod(s, (-.62, .080, 0), (.62, .080, 0), .014, .014, b, 'stm', 10); s.sheet(turn(0, 0, [(.050, .002), (.054, .012), (.066, .030), (.094, .030), (.104, .014), (.122, .022), (.142, .010), (.160, .001)], 16), .001, g, 'fin', wrap=True, gloss=.8); return s
@prop
def desk_skate():
    """Plywood on steel pipe, with a red tool drawer covered in stickers."""
    s = Prop('desk_skate', .02, 1024, .95, .05); s.tex = {'dr': 1.4}; pi, red = '43404d', 'cf4a35'
    def ply(P, N, c): e = np.abs(N[:, 1]) < .5; q = mixc(wood(0, 'a9743c')(P, N, c), hx('8a5a33'), .95 * e * (np.mod(P[:, 1] + .001, .0125) < .0052)); t = N[:, 1] > .7; q = mixc(q, hx('3fa7a0'), t * ss(.0015, -.0015, np.abs(P[:, 0] * .8 + P[:, 2] + .62) - .035)); return mixc(q, hx('f0793a'), t * ss(.0015, -.0015, np.abs(P[:, 0] * .8 + P[:, 2] + .54) - .018))
    block(s, (0, .601, 0), .700, .350, .019, 'dcae72', 'top', .004, FLAT, fn=ply, corner=.030)
    for x, zz in ((-.590, .260), (.610, .260)):
        for z in (1, -1):
            rod(s, (x, .022, z * zz), (x, .580, z * zz), .017, .017, pi, 'p%d%d' % (x > 0, z), 12, gloss=.6); disc(s, (x, .570, z * zz), (0, 1, 0), .045, .012, pi, 'fl%d%d' % (x > 0, z), 18, gloss=.6); disc(s, (x, 0, z * zz), (0, 1, 0), .030, .026, '1f1c26', 'ft%d%d' % (x > 0, z), 14); disc(s, (x, .110, z * zz), (0, 1, 0), .025, .050, pi, 'te%d%d' % (x > 0, z), 14, gloss=.6)
        rod(s, (x, .135, -zz), (x, .135, zz), .015, .015, pi, 'lo%d' % (x > 0), 12, gloss=.6)
    rod(s, (-.590, .135, -.235), (.610, .135, -.235), .015, .015, pi, 'bar', 12, gloss=.6)
    st = [(lambda u, w: star2(u, w, .036), 'ffd15c', .30, .500), (lambda u, w: C_(np.stack([u, w], 1), 0, 0, .030), '3fa7a0', .490, .310), (lambda u, w: 1. * (np.maximum(np.abs(u) - .038, np.abs(w) - .018) < 0), 'fbf3df', .290, .335), (lambda u, w: heart2(u, w, .030), 'f58fb2', .500, .487)]; ow = words('OLLIE', 'cf4a35', 40); from props_food import paw2
    def front(P, N, c):
        f = N[:, 2] > .7; c = mixc(c, hx('9c3226'), .8 * (np.sin(P[:, 0] * 70 + 9 * np.sin(P[:, 1] * 31)) > .985) * f)
        for g_, col, x, y in st: u, w = P[:, 0] - x, P[:, 1] - y; k = g_(u, w); k2 = g_(u * .86, w * .86); c = mixc(c, hx('fffaf0'), k2 * f); c = mixc(c, hx(col), k * f)
        c = stamp(c, ow, P[:, 0] - .290, P[:, 1] - .335, .062, f); return mixc(c, hx('fffaf0'), paw2(P[:, 0] - .490, P[:, 1] - .308, .020) * f)
    block(s, (.395, .400, .020), .185, .178, .285, red, 'cab', .008, corner=.010)
    for i, (y, h) in enumerate(((.518, .046), (.418, .046), (.302, .062))): block(s, (.395, y, .308), .170, h, .008, 'dd5a40', 'dr%d' % i, .005, fn=front); hy = y + h - .018; rod(s, (.335, hy, .332), (.455, hy, .332), .0065, .0065, 'd6d9e2', 'h%d' % i, 10, gloss=.9); [rod(s, (x, hy, .312), (x, hy, .332), .005, .005, 'd6d9e2', 'hh%d%d' % (i, x > .4), 8, gloss=.9, ink=.6) for x in (.340, .450)]
    # a board parked on the bar
    B = ry(.0) @ rx(-.30); O = rrect(.300, .075, .074, 9); skin(s, [(offs(O, -.003), -.006), (O, -.003), (O, .003), (offs(O, -.003), .006)], 'dcae72', (-.250, .235, -.130), B, 'deck', lambda P, N, c: mixc(mixc(c, hx('3fa7a0'), 1. * (N[:, 2] > .5)), hx('ffd15c'), (N[:, 2] > .5) * np.maximum(star2(P[:, 0], P[:, 1], .050), ss(.004, .002, np.abs(np.abs(P[:, 0]) - .150)))), True)
    for x in (-.19, .19):
        w = lambda x_, y_, z_: np.array([-.250, .235, -.130]) + B @ np.array([x_, y_, z_]); rod(s, w(x, -.050, .030), w(x, .050, .030), .008, .008, 'c9ced8', 'ax%d' % (x > 0), 8, gloss=.8); [disc(s, w(x, y, .030), B @ np.array([0, 1., 0]), .021, .026, 'fbf3df', 'wh%d%d' % (x > 0, y > 0), 16) for y in (-.062, .036)]
    return s
@prop
def desk_cute():
    """Pastel pink with a scalloped lace edge, heart knobs, round feet."""
    s = Prop('desk_cute', .02, 1024, .95, .05); pk, wh, li, go = 'f5b3c4', 'fff6ee', 'd3bff2', 'e2b34e'
    block(s, (0, .604, 0), .700, .350, .016, pk, 'top', .012, FLAT, corner=.060, fn=lambda P, N, c: mixc(c, hx(wh), .95 * (N[:, 1] > .7) * ss(.0050, .0036, np.abs(prism((P[:, 0], P[:, 2]), P[:, 0] * 0, rrect(.660, .310, .035, 4), 1) )))); W = .640
    def scal(w, n, h0): P = [(w, h0), (-w, h0)]; c = w / n; [P.append((-w + c * (2 * i + 1 - math.cos(t)), .0 - c * .62 * math.sin(t))) for i in range(n) for t in np.linspace(0, math.pi, 9)[(1 if i else 0):]]; return np.array(P)
    dots = lambda n, w, ax: (lambda P, N, c: mixc(c, hx(pk), .95 * ss(.0095, .0080, np.hypot(np.mod(P[:, ax] + w, 2 * w / n) - w / n, P[:, 1] - .472)) * (np.abs(N[:, 2 - ax]) > .7)))
    plate(s, scal(W, 11, .112), .008, wh, (0, .478, .312), None, 'lace', .003, fn=dots(11, W, 0)); block(s, (0, .530, -.300), W, .058, .010, 'f7c4d0', 'backb', .004)
    for x in (1, -1): plate(s, scal(.300, 5, .112), .008, wh, (x * .645, .478, 0), SIDE, 'ls%d' % x, .003, fn=dots(5, .300, 2))
    H = soften(even(np.array(heart(.034)), 40), 2)
    for i, x in enumerate((-.400, 0, .400)): block(s, (x, .535, .325), .165, .042, .008, li if i == 1 else pk, 'dr%d' % i, .006, corner=.018, fn=lambda P, N, c, x=x: mixc(c, hx(wh), .9 * (N[:, 2] > .7) * ss(.0030, .0018, np.abs(np.maximum(np.abs(P[:, 0] - x) - .150, np.abs(P[:, 1] - .535) - .028))))); plate(s, H, .008, go, (x, .535, .341), None, 'he%d' % i, .005, gloss=.9)
    for i, (x, z) in enumerate([(1, 1), (1, -1), (-1, 1), (-1, -1)]): s.sheet(turn(x * .600, z * .270, [(0, .002), (.004, .022), (.030, .038), (.056, .022), (.064, .020), (.080, .029), (.094, .020), (.200, .025), (.420, .036), (.436, .044), (.452, .036), (.590, .036), (.591, .002)], 18), .002, wh, 'leg%d' % i, wrap=True, fn=lambda P, N, c, st: mixc(mixc(c, hx(pk), 1. * (P[:, 1] < .058)), hx(go), 1. * (np.abs(P[:, 1] - .080) < .013)))
    for k in (1, -1): plate(s, [(k * a, b) for a, b in ((.004, 0), (.050, .028), (.062, .010), (.060, -.018), (.048, -.030))], .008, 'f08aa8', (0, .452, .334), None, 'bow%d' % k, .005); plate(s, [(k * a, b) for a, b in ((.0, -.004), (.014, -.004), (.040, -.056), (.026, -.050), (.018, -.062))], .005, 'e2718f', (0, .452, .330), None, 'rib%d' % k, .003)
    ball(s, (0, .453, .342), (.014, .016, .011), 'e2718f', 'knot', 12); return s
# ------------------------------------------------------------------ brass and mahogany
BR, CO, MA, DK = 'd6a648', 'c8743f', '7d3a2a', '3a2130'
def metal(P, N, c): return mixc(mixc(c, c * [.72, .62, .60], .55 * ss(.2, -.7, N[:, 1] + .3 * np.sin(P[:, 0] * 40 + P[:, 2] * 23))), np.array([1., .93, .70]), .45 * ss(.55, .85, N[:, 1] * .8 + N[:, 2] * .3))
MT = lambda P, N, c, st: metal(P, N, c)
def rivets(c, u, w, pts, r, col='f3d389'):
    d = np.min([np.hypot(u - a, w - b) for a, b in pts], 0); return mixc(mixc(c, INK, .9 * ss(r * 1.45, r * 1.2, d)), hx(col), ss(r * 1.05, r * .85, d))
def cog(id, n, r, spokes, col, hub):
    """A real gear lying in the xy plane; teeth of one size, so any two mesh."""
    s = Prop(id, .02, 256, .8, .02, .6); O = []; I = []; p = 2 * math.pi / n; m = .0085
    for i in range(n):
        for a, R in ((-.29, r - m), (-.25, r - m * .2), (-.15, r + m), (0, r + m), (.15, r + m), (.25, r - m * .2), (.29, r - m), (.5, r - m)): t = (i + a) * p; O.append((R * math.cos(t), R * math.sin(t))); I.append(((r - m * 3.4) * math.cos(t), (r - m * 3.4) * math.sin(t)))
    frame(s, O, I, .0075, col, name='rim', r=.0018, gloss=.7, fn=metal)
    for i in range(spokes): a = 2 * math.pi * i / spokes + .2; block(s, (math.cos(a) * r * .42, math.sin(a) * r * .42, 0), r * .40, r * .075, .0050, col, 'sp%d' % i, .0015, rz(a), gloss=.5, fn=metal)
    disc(s, (0, 0, -.009), (0, 0, 1), r * .27, .018, hub, 'hub', 20, gloss=.8, fn=MT); disc(s, (0, 0, .008), (0, 0, 1), r * .11, .006, DK, 'pin', 12); return s
@prop
def cog_a(): return cog('cog_a', 16, .100, 5, BR, CO)
@prop
def cog_b(): return cog('cog_b', 12, .075, 4, CO, BR)
@prop
def clock_hand_h(): s = Prop('clock_hand_h', .02, 128, .8, .02, .6); plate(s, soften(even(np.array([(-.007, -.03), (.007, -.03), (.006, .06), (.020, .078), (.017, .098), (0, .128), (-.017, .098), (-.020, .078), (-.006, .06)]), 60), 1), .003, 'f6e6c0', name='h', r=.0015); disc(s, (0, 0, -.002), (0, 0, 1), .016, .008, BR, 'c', 16, gloss=.8); return s
@prop
def clock_hand_m(): s = Prop('clock_hand_m', .02, 128, .8, .02, .6); plate(s, soften(even(np.array([(-.006, -.05), (.006, -.05), (.0045, .115), (.013, .134), (.011, .150), (0, .188), (-.011, .150), (-.013, .134), (-.0045, .115)]), 70), 1), .003, 'f6e6c0', name='m', r=.0015); disc(s, (0, 0, -.002), (0, 0, 1), .012, .010, 'f3d389', 'c', 16, gloss=.8); return s
def gauge(s, c, R, r, name, k=.6):
    f = np.asarray(R) @ np.array([0, 0, 1.]); disc(s, np.array(c) - f * .012, f, r, .020, BR, name + 'b', 24, gloss=.8, fn=MT)
    def face(P, N, q): u, w = P[:, 0], P[:, 1]; a = np.arctan2(u, w); h = np.hypot(u, w); q = mixc(q, hx('d8503c'), 1. * (a > 1.1) * (a < 2.2) * (np.abs(h - r * .64) < r * .10)); q = mixc(q, INK, .9 * (np.abs(np.mod(a + .2, .4) - .2) * h < r * .035) * (h > r * .52) * (h < r * .74) * (np.abs(a) < 2.3)); t = u * math.sin(k) + w * math.cos(k); d = np.abs(u * math.cos(k) - w * math.sin(k)); return mixc(q, INK, 1. * (((d < r * .05) & (t > -r * .1) & (t < r * .60)) | (h < r * .11)))
    plate(s, circ(r * .82, 28), .0015, 'fdf1d6', np.array(c) + f * .0095, R, name + 'f', .001, local=True, fn=face, ink=.4)
@prop
def clock_gear():
    """The case and dial; cogs and hands are live. Middle of the dial at 0, back flat on the wall."""
    s = Prop('clock_gear', .02, 1024, .95, .04, .9); s.tex = {'dial': 1.7, 'gaf': 2.2}; s.back = True; t = np.arange(96) * 2 * math.pi / 96; O = np.stack([np.cos(t), np.sin(t)], 1) * (.318 + .016 * np.cos(t * 8) ** 3)[:, None]
    plate(s, O, .012, MA, (0, 0, .012), None, 'wood', .007, 3, gloss=.4, fn=lambda P, N, c: (lambda a, h: mixc(mixc(c, hx('4a1f1c'), .6 * ss(.4, .9, np.sin(h * 210 + 2.5 * np.sin(a * 5)))), hx(BR), .95 * (N[:, 2] > .7) * ss(.0032, .0020, np.abs(h - .300))))(np.arctan2(P[:, 1], P[:, 0]), np.hypot(P[:, 0], P[:, 1])))
    plate(s, circ(.200, 60), .002, DK, (0, 0, .026), None, 'well', .001, ink=0, fn=lambda P, N, c: mixc(mixc(c, hx('5d3846'), .8 * (np.mod((P[:, 0] + P[:, 1]) / .030, 1) < .10) + .8 * (np.mod((P[:, 0] - P[:, 1]) / .030, 1) < .10)), hx('1a0f18'), .6 * ss(.10, .19, np.hypot(P[:, 0], P[:, 1]))))
    num = [words(q, '3a2130', 60) for q in 'XII I II III IIII V VI VII VIII IX X XI'.split()]
    def dial(P, N, c):
        f = N[:, 2] > .7; a = np.arctan2(P[:, 0], P[:, 1]); h = np.hypot(P[:, 0], P[:, 1]); c = mixc(c, hx('e8cf9d'), .5 * f * ss(.02, .0, np.abs(h - .186) - .0) + .35 * f * (np.sin(a * 3 + h * 60) > .8)); c = mixc(c, hx(DK), f * (np.abs(np.mod(a + math.pi / 60, math.pi / 30) - math.pi / 60) * h < .0016) * (h > .243) * (h < .254)); c = mixc(c, hx(DK), 1. * f * (np.abs(h - .243) < .0011))
        for i, w in enumerate(num): b = i * math.pi / 6; u = P[:, 0] * math.cos(b) - P[:, 1] * math.sin(b); q = P[:, 0] * math.sin(b) + P[:, 1] * math.cos(b) - .216; H = .040; c = stamp(c, w, u, q, H * w.shape[1] / w.shape[0] * (.92 if i != 8 else .80), f, H)
        return c
    m = 96; frame(s, circ(.262, m), circ(.180, m), .005, 'fbeccb', (0, 0, .066), None, 'dial', .002, fn=dial, ink=.8)
    frame(s, circ(.196, m), circ(.180, m), .018, BR, (0, 0, .044), None, 'tube', .002, fn=metal, gloss=.6); frame(s, circ(.190, m), circ(.174, m), .004, BR, (0, 0, .073), None, 'inner', .003, fn=metal, gloss=.8); frame(s, circ(.288, m), circ(.254, m), .024, BR, (0, 0, .050), None, 'bezel', .008, gloss=.8, fn=lambda P, N, c: rivets(metal(P, N, c), P[:, 0], P[:, 1], [(math.cos(a) * .271, math.sin(a) * .271) for a in np.arange(12) * math.pi / 6 + math.pi / 12], .0068))
    # the bridge that carries the wheels
    for a in (.5, .5 + math.pi * 2 / 3, .5 + math.pi * 4 / 3): block(s, (math.cos(a) * .092, math.sin(a) * .092, .031), .092, .008, .003, CO, 'br%d' % (a * 10), .002, rz(a), fn=metal)
    # pipes, a gauge and a little crown
    for x in (1, -1): s.sheet(tube(curve([(x * .150, .262, .030), (x * .165, .330, .030), (x * .110, .362, .030), (0, .366, .030)], 22), .0115, 10), .001, CO, 'pipe%d' % x, wrap=True, gloss=.7, fn=MT); disc(s, (x * .152, .290, .030), (0, 1, 0), .018, .014, BR, 'cl%d' % x, 14, gloss=.8)
    s.sheet(turn(0, .030, [(.344, .002), (.348, .022), (.364, .026), (.380, .018), (.388, .011), (.398, .020), (.412, .011), (.424, .001)], 16), .001, BR, 'crown', wrap=True, gloss=.8, fn=MT); gauge(s, (-.225, -.235, .040), np.eye(3), .062, 'ga'); return s
def orb(s, c, r, cols, name, tilt=.4, **k): ball(s, c, r, cols[0], name, 20, gloss=.5, fn=lambda P, N, q, st: (lambda y: mixc(mixc(q, hx(cols[1]), 1. * (np.sin(y / r * 6 + 1.2 * np.sin(np.arctan2(P[:, 0] - c[0], P[:, 2] - c[2]) * 2)) > .35)), hx(cols[2]), .9 * (np.sin(y / r * 6 + 1.2 * np.sin(np.arctan2(P[:, 0] - c[0], P[:, 2] - c[2]) * 2)) > .88)))((P[:, 1] - c[1]) * math.cos(tilt) + (P[:, 0] - c[0]) * math.sin(tilt)), **k)
def arm(id, L, y, f): s = Prop(id, .02, 256, .8, .02, .6); s.sheet(turn(0, 0, [(-.008, .010), (-.007, .0145), (.007, .0145), (.008, .010)], 14), .001, BR, 'col', wrap=True, gloss=.8, fn=MT); rod(s, (.010, 0, 0), (L, 0, 0), .0036, .0030, BR, 'arm', 8, gloss=.8, ink=.7); rod(s, (L, -.003, 0), (L, y, 0), .0032, .0026, BR, 'up', 8, gloss=.8, ink=.7); ball(s, (-.026, 0, 0), .0095, CO, 'wt', 10, gloss=.8, ink=.7); rod(s, (-.026, 0, 0), (-.008, 0, 0), .003, .003, BR, 'wr', 6, ink=.5); f(s, (L, y, 0)); return s
@prop
def orrery_a(): return arm('orrery_a', .082, .042, lambda s, c: orb(s, c, .0165, ('e07a4a', 'c2553a', 'f7b27a'), 'p'))
@prop
def orrery_b():
    def f(s, c): orb(s, c, .0215, ('4f9fd0', '6fbf8c', 'f4f8ff'), 'p'); rod(s, c, (c[0] + .036, c[1] + .012, 0), .0018, .0016, BR, 'ma', 6, ink=.5); ball(s, (c[0] + .038, c[1] + .014, 0), .0075, 'f1ead8', 'moon', 12)
    return arm('orrery_b', .130, .062, f)
@prop
def orrery_c():
    def f(s, c): orb(s, c, .0265, ('f4a6b0', 'dd7f97', 'ffe3c4'), 'p', .35); R = rz(.35) @ FLAT; frame(s, circ(.047, 40), circ(.034, 40), .0012, 'c9a2e8', c, R, 'ring', .0006, ink=.7)
    return arm('orrery_c', .186, .080, f)
@prop
def orrery():
    """Base, column, sun and sky ring; the planets' arms are live."""
    s = Prop('orrery', .02, 512, .9, .03, .8); s.tex = {'sky': 1.4}; s.sheet(turn(0, 0, [(0, .003), (.001, .108), (.012, .112), (.022, .104), (.026, .094), (.040, .090), (.046, .074), (.047, .002)], 36), .002, MA, 'base', wrap=True, gloss=.5, fn=lambda P, N, c, st: rivets(mixc(wood(0, '4a1f1c')(P, N, c), hx(BR), 1. * (np.abs(P[:, 1] - .024) < .003)), np.mod(np.arctan2(P[:, 0], P[:, 2]) + math.pi / 12, math.pi / 6) - math.pi / 12, P[:, 1] * 11 - .033 * 11, [(0, 0)], .045))
    s.sheet(turn(0, 0, [(.046, .002), (.047, .060), (.056, .056), (.070, .034), (.080, .016), (.092, .0105), (.190, .0085), (.196, .013), (.204, .0085), (.268, .0060), (.270, .001)], 24), .001, BR, 'col', wrap=True, gloss=.8, fn=MT); ball(s, (0, .285, 0), .0330, 'ffc44a', 'sun', 22, glow=1, fn=lambda P, N, c, st: mixc(mixc(c, hx('ff9a3a'), .9 * (np.sin(P[:, 1] * 260 + 2 * np.sin(np.arctan2(P[:, 0], P[:, 2]) * 3)) > .55)), hx('fff0b0'), .9 * ss(.4, .8, N[:, 1])))
    R = rx(-.38) @ rz(.10); T = R @ FLAT; frame(s, circ(.250, 72), circ(.236, 72), .0045, BR, (0, .200, 0), T, 'sky', .002, gloss=.8, local=True, fn=lambda P, N, c: mixc(metal(P, N, c), hx(DK), .9 * (N[:, 2] > .7) * (np.abs(np.mod(np.arctan2(P[:, 0], P[:, 1]) + .0436, .0873) - .0436) * .243 < .0014)))
    for x in (1, -1): s.sheet(tube(curve([(x * .080, .036, 0), (x * .175, .070, 0), tuple(np.array([0, .200, 0]) + R @ np.array([x * .243, -.004, 0]))], 14), [.0065] * 13 + [.005], 8), .001, CO, 'hold%d' % x, wrap=True, gloss=.7, fn=MT)
    for i, a in enumerate(np.arange(3) * 2 * math.pi / 3 + .5): ball(s, (.092 * math.sin(a), .006, .092 * math.cos(a)), (.016, .0062, .016), BR, 'ft%d' % i, 10, ink=.6)
    return s
@prop
def telescope():
    """On a mahogany tripod, looking up and away to the window."""
    s = Prop('telescope', .02, 1024, .95, .04); H = np.array([0, .640, 0]); 
    for i in range(3):
        a = i * 2 * math.pi / 3 + .52; d = np.array([math.sin(a), 0, math.cos(a)]); t = H + d * .040 + [0, -.030, 0]; m = d * .190 + [0, .290, 0]; f = d * .315; n = np.array([d[2], 0, -d[0]])
        for k in (1, -1): rod(s, t + n * .017 * k, m + n * .013 * k, .0125, .0125, MA, 'l%d%d' % (i, k), 10, fn=lambda P, N, c, st: wood(1, '4a1f1c')(P, N, c), flow=(0, 1, 0), gloss=.3)
        rod(s, m + (t - m) * .20, f + (m - f) * .10, .0165, .0120, '8f4532', 'lo%d' % i, 10, fn=lambda P, N, c, st: wood(1, '4a1f1c')(P, N, c), flow=(0, 1, 0), gloss=.3); u = (t - m) / np.linalg.norm(t - m); disc(s, m - u * .012, u, .034, .040, BR, 'cl%d' % i, 16, gloss=.8, fn=MT); rod(s, f + (m - f) * .11, f, .0130, .0050, BR, 'tp%d' % i, 10, gloss=.8); knob(s, m + d * .032, BR, .010, 'w%d' % i, d); rod(s, m * [0, 1, 0] + d * .010, m, .0055, .0055, BR, 'sp%d' % i, 8, gloss=.7)
    disc(s, (0, .280, 0), (0, 1, 0), .026, .020, BR, 'mid', 18, gloss=.8, fn=MT); s.sheet(turn(0, 0, [(.590, .004), (.594, .048), (.622, .058), (.644, .050), (.652, .030), (.700, .024), (.712, .034), (.726, .034), (.734, .010)], 24), .001, BR, 'head', wrap=True, gloss=.8, fn=MT)
    D = np.array([-.52, .46, -.72]); D /= np.linalg.norm(D); P0 = np.array([0, .790, 0]); at = lambda t: P0 + D * t; L = [(-.420, .004), (-.418, .030), (-.396, .034), (-.384, .022), (-.372, .0205), (-.290, .0205), (-.288, .034), (-.272, .035), (-.268, .030), (-.170, .030), (-.168, .048), (-.146, .050), (-.140, .046), (.200, .050), (.206, .057), (.226, .058), (.232, .051), (.350, .054), (.354, .068), (.396, .070), (.402, .062), (.392, .058), (.380, .004)]
    Pt = np.array([at(t) for t, _ in L]); rr = [r for _, r in L]; u = np.cross(D, [0, 1, 0]); u /= np.linalg.norm(u); w = np.cross(u, D); an = np.arange(28) * 2 * math.pi / 28; G = Pt[None] + (np.cos(an)[:, None, None] * w + np.sin(an)[:, None, None] * u) * np.array(rr)[None, :, None]
    def tb(P, N, c, st): t = (P - P0) @ D; a = np.arctan2((P - P0) @ u, (P - P0) @ w); c = metal(P, N, c); le = (t > -.138) & (t < .198); c = mixc(c, hx('6e3a2a') * (1 + .10 * np.sin(t * 160 + a * 5) * np.sin(a * 9))[:, None], 1. * le); c = mixc(c, hx('e8c48a'), 1. * le * (np.minimum(np.abs(t + .130), np.abs(t - .190)) < .0018) * (np.mod(a * 9, 1) < .6)); return mixc(c, hx('7fc6e8'), 1. * (t > .372) * (np.linalg.norm(np.cross(P - P0, D), axis=1) < .0565) * (N @ D > .2))
    s.sheet(G, .001, BR, 'tube', wrap=True, gloss=.8, fn=tb); o = np.array(w) * .074; rod(s, at(-.130) + o, at(.060) + o, .0125, .0145, BR, 'find', 12, gloss=.8, fn=MT); [rod(s, at(t) + w * .045, at(t) + o, .006, .006, CO, 'fh%d' % (t > 0), 8) for t in (-.09, .02)]
    for k in (1, -1): rod(s, (0, .722, 0) + u * .040 * k, P0 + u * .058 * k, .011, .011, BR, 'yk%d' % k, 10, gloss=.7); disc(s, P0 + u * .050 * k, u * k, .024, .016, CO, 'pv%d' % k, 18, gloss=.8, fn=MT)
    rod(s, (0, .722, 0) - u * .042, (0, .722, 0) + u * .042, .012, .012, BR, 'yb', 10, gloss=.7); return s
@prop
def lamp_edison():
    """Copper pipe, a red valve, a gauge. The bulb's glass and filament are live."""
    s = Prop('lamp_edison', .02, 512, .9, .03, .8); s.tex = {'gf': 2.5}; z = 0; s.sheet(turn(0, 0, [(0, .003), (.001, .098), (.014, .102), (.024, .094), (.026, .003)], 32), .001, MA, 'base', wrap=True, gloss=.5, fn=lambda P, N, c, st: wood(0, '4a1f1c')(P, N, c)); x = -.045
    pp = lambda a, b, n: rod(s, a, b, .0125, .0125, CO, n, 14, gloss=.8, fn=MT); col = lambda c, ax, n, r=.0185, h=.018: disc(s, np.array(c) - np.array(ax) * h / 2, ax, r, h, BR, n, 16, gloss=.9, fn=MT)
    disc(s, (x, .025, 0), (0, 1, 0), .036, .009, BR, 'fl', 22, gloss=.8, fn=lambda P, N, c, st: rivets(metal(P, N, c), P[:, 0] - x, P[:, 2], [(.027 * math.cos(a), .027 * math.sin(a)) for a in (.8, 2.37, 3.94, 5.5)], .0040)); pp((x, .030, 0), (x, .325, 0), 'v'); col((x, .044, 0), (0, 1, 0), 'c0'); col((x, .140, 0), (0, 1, 0), 'c1', .021, .040); col((x, .305, 0), (0, 1, 0), 'c2')
    s.sheet(tube(curve([(x, .318, 0), (x, .345, 0), (x + .010, .360, 0), (x + .030, .366, 0), (.040, .366, 0), (.064, .360, 0), (.075, .345, 0), (.075, .322, 0)], 26), .0128, 12), .001, CO, 'bend', wrap=True, gloss=.8, fn=MT); col((x + .034, .366, 0), (1, 0, 0), 'c3'); col((.040, .366, 0), (1, 0, 0), 'c4')
    s.sheet(turn(.075, 0, [(.274, .003), (.275, .021), (.300, .023), (.306, .027), (.318, .026), (.326, .016), (.327, .002)], 20), .001, BR, 'sock', wrap=True, gloss=.8, fn=lambda P, N, c, st: mixc(metal(P, N, c), INK, .7 * (P[:, 1] < .300) * (np.mod(P[:, 1], .0070) < .0018)))
    pp((x, .140, 0), (x, .140, .040), 'tee'); ring(s, (x, .140, .050), (0, 0, 1), .027, .0048, 'd8402f', 'wheel', 30, 8, gloss=.8); [rod(s, (x, .140, .050), (x + .027 * math.cos(a), .140 + .027 * math.sin(a), .050), .0030, .0030, 'd8402f', 'sp%d' % i, 7, ink=.6) for i, a in enumerate(np.arange(5) * 2 * math.pi / 5 + .3)]; ball(s, (x, .140, .052), .0075, BR, 'nut', 10, gloss=.9, ink=.7)
    pp((x, .232, 0), (x - .024, .232, 0), 'side'); col((x, .232, 0), (0, 1, 0), 'c5', .019, .030); gauge(s, (x - .046, .232, .008), np.eye(3), .029, 'g', -.7); s.sheet(tube(curve([(-.06, .012, -.075), (-.09, .006, -.115), (-.02, .005, -.140), (.06, .005, -.120)], 16), .0045, 7), .001, '5a4030', 'cord', wrap=True, ink=.5); return s
@prop
def chair_leather():
    """A deep buttoned armchair; the cat lies on the seat cushion."""
    s = Prop('chair_leather', .030, 1024, 1, .05); l1, l2 = '7a3f28', '8f4e31'; g = .165
    diam = lambda u, w: ((u + w) / g, (u - w) / g)
    def tuft(u, w): a, b = diam(u, w); a, b = np.abs(a - np.round(a)), np.abs(b - np.round(b)); return .030 * np.exp(-(a * a + b * b) / .022) + .012 * np.exp(-np.minimum(a, b) ** 2 / .0035)
    def fold(u, w, c, on=1.): a, b = diam(u, w); e = np.minimum(np.abs(a - np.round(a)), np.abs(b - np.round(b))); return mixc(c, c * [.42, .34, .40], .85 * ss(.085, .018, e) * on)
    top = lambda x: (.90 + .055 * np.cos(np.clip(x / .50, -1, 1) * math.pi)).astype(F)
    def back(p): y, x = p[..., 1], p[..., 0]; d = np.abs(p[..., 2] + .335 + .16 * (y - .3)) - .105 + tuft(x, y - .02).astype(F) * (p[..., 2] > -.36 - .16 * (y - .3)); return smax(smax(smax(d, y - top(x), .11), np.abs(x) - .50, .10), .14 - y, .03)
    s.part('frame', lambda p: box(p, (0, .165, .0), (.545, .070, .425), .035), l1, k=.02, hard=False, flow=(1, 0, 0)); s.part('back', back, l2, k=.015, hard=False, fine=.0175, fn=lambda P, N, c: fold(P[:, 0], P[:, 1] - .02, c, (N[:, 2] > .15) * ss(.90, .84, P[:, 1])))
    for x in (1, -1):
        s.part('arm%d' % x, lambda p, x=x: smin(cylinder(p, (x * .505, .490, .035), .098, .420, .035, 2), box(p, (x * .505, .310, .035), (.074, .175, .410), .035), .05), l2, k=.018, hard=False, flow=(0, 0, 1), fn=lambda P, N, c, x=x: mixc(mixc(c, hx('55271c'), .85 * (N[:, 2] > .6) * (P[:, 1] > .39) * ss(.0065, .0035, np.abs(np.mod(np.hypot(P[:, 0] - x * .505, P[:, 1] - .490) + .0125 * np.arctan2(P[:, 1] - .490, (P[:, 0] - x * .505) * x) / math.pi, .025) - .0125))), hx('55271c'), .0 * P[:, 0]))
    s.part('cush', lambda p: box(p, (0, .285, .055), (.420, .070, .375), .060) - .014 * np.exp(-((p[..., 0] / .30) ** 2 + ((p[..., 2] - .05) / .28) ** 2)).astype(F), '9a5838', k=.008, hard=False, flow=(1, 0, 0), fn=lambda P, N, c: mixc(mixc(c, hx('55271c'), .9 * ss(.0055, .0030, np.abs(np.abs(P[:, 1] - .285) - .046)) * (P[:, 2] > .30)), hx('c98a5c'), .35 * (np.sin(P[:, 0] * 13 + 3 * np.sin(P[:, 2] * 9)) > .86) * (N[:, 1] > .6)))
    B = []
    for i in range(-7, 8):
        for j in range(-7, 14):
            u, w = (i + j) * g / 2, (i - j) * g / 2 + .02
            if abs(u) < .42 and .40 < w < .855: B.append((u, w))
    for i, (u, w) in enumerate(sorted(set((round(a, 4), round(b, 4)) for a, b in B))): ball(s, (u, w, -.335 - .16 * (w - .3) + .105 - .026), (.0145, .0145, .010), BR, 'bt%d' % i, 10, gloss=.8, ink=.6)
    for x in (1, -1):
        for i in range(8): ball(s, (x * .505 + (-.052 if i < 4 else .052), .175 + .062 * (i % 4), .447), .0085, BR, 'nl%d%d' % (x, i), 8, gloss=.8, ink=.5)
        ball(s, (x * .505, .490, .457), (.019, .019, .011), BR, 'ro%d' % x, 12, gloss=.8, ink=.7)
        for z in (.33, -.33): s.sheet(turn(x * .455, z, [(0, .002), (.002, .018), (.018, .026), (.034, .018), (.044, .022), (.070, .036), (.110, .038), (.111, .002)], 16), .001, '3f201c', 'lg%d%d' % (x, z > 0), wrap=True, gloss=.5, fn=lambda P, N, c, st: mixc(c, hx(BR), 1. * (P[:, 1] < .036)))
    for i in range(13): ball(s, (-.36 + i * .06, .128, .428), .0085, BR, 'nf%d' % i, 8, gloss=.8, ink=.5)
    return s
@prop
def rug_gear():
    """A round rug woven as one great wheel."""
    n = 18; t = np.arange(n * 12) * 2 * math.pi / (n * 12); O = np.stack([np.cos(t), np.sin(t)], 1) * (.775 + .055 * np.clip(np.cos(t * n) * 2.6, -1, 1))[:, None]
    def wheel(x, y, r, k, a0=0): h = np.hypot(x, y); a = np.arctan2(y, x) + a0; e = r * (1 + .11 * np.clip(np.cos(a * k) * 2.4, -1, 1)); body = ss(.003, -.003, h - e) * ss(-.003, .003, h - r * .66); m = max(4, k // 3); sp = ss(.003, -.003, np.abs(np.sin((a * m / 2))) * h * 2 / m - r * .085) * (h < r * .7); return np.maximum(np.maximum(body, sp), ss(.003, -.003, h - r * .24)) * (1 - ss(.003, -.003, h - r * .10))
    def fn(P, N, c):
        x, y = P[:, 0], -P[:, 2]; h = np.hypot(x, y); a = np.arctan2(y, x); c = mixc(c, hx('27424d'), ss(.003, -.003, h - .660)); c = mixc(c, hx('f1dcae'), ss(.0095, .0075, np.abs(h - .660)) + ss(.006, .0045, np.abs(h - .628))); c = mixc(c, hx('f1dcae'), .9 * ss(.016, .013, np.hypot(np.mod(a + math.pi / n, 2 * math.pi / n) - math.pi / n, 0) * h) * ss(.016, .013, np.abs(h - .715)))
        for (u, w, r, k, q, col) in ((0, 0, .270, 20, 0, 'd6a648'), (.405, .175, .150, 11, .1, 'c8743f'), (-.330, .310, .160, 12, .3, 'c8743f'), (-.360, -.270, .170, 12, 0, 'e3c27a'), (.215, -.415, .165, 12, .2, 'b85a3c'), (.075, .470, .115, 9, .2, 'e3c27a'), (.470, -.170, .110, 9, 0, 'e3c27a')): d = wheel(x - u, y - w, r, k, q); o = np.maximum(wheel(x - u - .007, y - w + .009, r, k, q), wheel(x - u, y - w, r * 1.03, k, q)); c = mixc(c, hx('16262f'), .75 * o); c = mixc(c, hx(col), d)
        for i in range(10): b = i * 2.4 + .4; R = .30 + .030 * i; c = mixc(c, hx('f1dcae'), star2(x - R * math.cos(b), y - R * math.sin(b), .022, 4, .3) * (np.abs(c - hx('27424d')).sum(1) < .05))
        return c
    return rug('rug_gear', O, 'a8542f', fn)
# ------------------------------------------------------------------ pictures for the live screens
def poly_letters():
    """POLYBIUS in our own angular capitals: strokes on a 4 x 6 grid."""
    return {'P': [[(0, 0), (0, 6), (3, 6), (4, 5), (4, 3.6), (3, 2.6), (0, 2.6)]], 'O': [[(1, 0), (0, 1), (0, 5), (1, 6), (3, 6), (4, 5), (4, 1), (3, 0), (1, 0)]], 'L': [[(0, 6), (0, 0), (3.8, 0)]], 'Y': [[(0, 6), (2, 3.2), (4, 6)], [(2, 3.2), (2, 0)]], 'B': [[(0, 0), (0, 6), (3, 6), (3.8, 5.2), (3.8, 4), (3, 3.2), (0, 3.2)], [(3, 3.2), (4, 2.3), (4, .9), (3, 0), (0, 0)]], 'I': [[(0, 0), (0, 6)]], 'U': [[(0, 6), (0, 1), (1, 0), (3, 0), (4, 1), (4, 6)]], 'S': [[(4, 5.2), (3.2, 6), (1, 6), (0, 5), (0, 4), (.8, 3.2), (3.2, 2.8), (4, 2), (4, 1), (3, 0), (.8, 0), (0, .8)]]}
def screens(out='assets/models'):
    # marquee
    W, H, K = 1024, 304, 3; im = Image.new('RGB', (W * K, H * K), '#0a1030'); d = ImageDraw.Draw(im); L = poly_letters()
    for i in range(H * K): t = i / (H * K); d.line([(0, i), (W * K, i)], fill=tuple(int(a + (b - a) * (1 - abs(t * 2 - 1)) ** 1.2) for a, b in zip((10, 14, 48), (38, 120, 168))))
    for i in range(3):
        for x0, sg in ((0, 1), (W, -1)): x = (x0 + sg * (6 + i * 24)) * K; d.polygon([(x, 0), (x + sg * 13 * K, 0), (x + sg * (13 - 60) * K, H * K), (x - sg * 60 * K, H * K)], fill='#39cfe6')
    u = 19.5; adv = {'I': 2.0}; tot = sum(adv.get(c, 6.0) for c in 'POLYBIUS') - 2; x = (W - tot * u) / 2; y0 = H / 2 + 3 * u
    for w_, col in ((56, '#0b0a20'), (40, '#46e2f4'), (24, '#f4ffff')):
        px = x
        for ch in 'POLYBIUS':
            for st in L[ch]:
                q = [((px + a * u) * K, (y0 - b * u) * K) for a, b in st]; d.line(q, fill=col, width=int(w_ * .72 * K))
                for a, b in q: r = w_ * .36 * K; d.ellipse([a - r, b - r, a + r, b + r], fill=col)
            px += adv.get(ch, 6.0) * u
    im.resize((W, H), Image.LANCZOS).save(f'{out}/live_polybius.png')
    # green pixels, one picture dot = one screen dot (white on black; the shader colours it)
    import string
    im = Image.new('L', (160, 120), 0); d = ImageDraw.Draw(im); f = {}
    FONT = '''A 01110 10001 10001 11111 10001 10001 10001|B 11110 10001 10001 11110 10001 10001 11110|C 01111 10000 10000 10000 10000 10000 01111|D 11110 10001 10001 10001 10001 10001 11110|E 11111 10000 10000 11110 10000 10000 11111|F 11111 10000 10000 11110 10000 10000 10000|G 01111 10000 10000 10011 10001 10001 01111|H 10001 10001 10001 11111 10001 10001 10001|I 11111 00100 00100 00100 00100 00100 11111|K 10001 10010 10100 11000 10100 10010 10001|L 10000 10000 10000 10000 10000 10000 11111|M 10001 11011 10101 10101 10001 10001 10001|N 10001 11001 10101 10011 10001 10001 10001|O 01110 10001 10001 10001 10001 10001 01110|P 11110 10001 10001 11110 10000 10000 10000|R 11110 10001 10001 11110 10100 10010 10001|S 01111 10000 10000 01110 00001 00001 11110|T 11111 00100 00100 00100 00100 00100 00100|U 10001 10001 10001 10001 10001 10001 01110|V 10001 10001 10001 10001 10001 01010 00100|W 10001 10001 10001 10101 10101 11011 10001|X 10001 01010 00100 00100 00100 01010 10001|Y 10001 01010 00100 00100 00100 00100 00100|0 01110 10011 10101 10101 11001 10001 01110|1 00100 01100 00100 00100 00100 00100 01110|2 01110 10001 00001 00110 01000 10000 11111|9 01110 10001 10001 01111 00001 00001 01110|6 01110 10000 10000 11110 10001 10001 01110|4 00010 00110 01010 10010 11111 00010 00010|. 00000 00000 00000 00000 00000 00000 00100|> 01000 00100 00010 00001 00010 00100 01000|: 00000 00100 00000 00000 00000 00100 00000|? 01110 10001 00001 00110 00100 00000 00100|- 00000 00000 00000 11111 00000 00000 00000'''
    for g in FONT.split('|'): q = g.split(' '); f[q[0]] = q[1:]
    def text(x, y, t):
        for ch in t:
            for j, r in enumerate(f.get(ch, [])):
                for i, b in enumerate(r):
                    if b == '1': im.putpixel((x + i, y + j), 255)
            x += 6
    text(12, 12, 'PAW-DOS 1.09'); text(12, 24, '640K OF NAPS OK'); text(12, 40, 'A>RUN MEOW'); text(12, 104, 'A>')
    cat = ['...X.......X....', '..XXX.....XXX...', '..XXXX...XXXX...', '..XXXXXXXXXXX...', '.XXXXXXXXXXXXX..', '.XX..XXXXX..XX..', '.XX..XXXXX..XX..', '.XXXXXX.XXXXXX..', '.XXXXX.X.XXXXX..', '..XXXXXXXXXXX...', '...XXXXXXXXX....']
    for j, r in enumerate(cat):
        for i, ch in enumerate(r):
            if ch == 'X': d.rectangle([14 + i * 3, 56 + j * 4 - 1, 16 + i * 3, 59 + j * 4 - 1], fill=255)
    text(72, 62, 'HELLO CAT'); text(72, 74, 'FEED ME?'); text(72, 86, 'Y : N'); im.save(f'{out}/live_ibm.png')
    # cosy desktop: dusk hills, moon, a cat on the hill, a little player window
    W, H, K = 1024, 480, 3; im = Image.new('RGB', (W * K, H * K)); d = ImageDraw.Draw(im); X = lambda *a: [v_ * K for v_ in a]
    bands = ['#3b2f73', '#59408c', '#82519f', '#b065a6', '#dc7fa2', '#f6a48f', '#ffcb8c']
    for i, c in enumerate(bands): y = i * 46 - (20 if i == 0 else 0); pts = [(x * K, (y + 7 * math.sin(x * .011 + i * 1.7)) * K) for x in range(0, W + 8, 8)]; d.polygon(pts + [(W * K, H * K), (0, H * K)], fill=c)
    d.ellipse(X(700, 50, 812, 162), fill='#fff1c4'); d.ellipse(X(722, 84, 742, 104), fill='#f3dca0'); d.ellipse(X(764, 112, 778, 126), fill='#f3dca0')
    rng = np.random.default_rng(4)
    for i in range(34):
        x, y, r = rng.uniform(20, W - 20), rng.uniform(12, 175), rng.uniform(2, 5.5)
        if 680 < x < 830 and y < 180: continue
        d.polygon([(int((x + math.cos(a * math.pi / 4) * (r if a % 2 == 0 else r * .32)) * K), int((y + math.sin(a * math.pi / 4) * (r if a % 2 == 0 else r * .32)) * K)) for a in range(8)], fill='#fff6d8')
    hill = lambda b, a, f_, p, c: d.polygon([(x * K, (b - a * math.sin(x * f_ + p)) * K) for x in range(0, W + 8, 8)] + [(W * K, H * K), (0, H * K)], fill=c)
    hill(318, 34, .0062, .4, '#8a5ba6'); hill(362, 30, .0078, 2.2, '#5f4590'); hill(408, 26, .0056, 4.6, '#3d3170')
    cx, cy_ = 636, 392; d.ellipse(X(cx - 25, cy_ - 52, cx + 25, cy_ + 12), fill='#1d1738'); d.ellipse(X(cx - 21, cy_ - 84, cx + 21, cy_ - 46), fill='#1d1738'); d.polygon(X(cx - 20, cy_ - 68) + X(cx - 18, cy_ - 98) + X(cx - 3, cy_ - 80), fill='#1d1738'); d.polygon(X(cx + 20, cy_ - 68) + X(cx + 18, cy_ - 98) + X(cx + 3, cy_ - 80), fill='#1d1738'); d.arc(X(cx + 6, cy_ - 34, cx + 56, cy_ + 10), 270, 110, fill='#1d1738', width=9 * K)
    d.rounded_rectangle(X(70, 96, 372, 306), 16 * K, fill='#1b1530'); d.rounded_rectangle(X(75, 101, 367, 301), 12 * K, fill='#fff7ec'); d.rounded_rectangle(X(75, 101, 367, 133), 12 * K, fill='#f7a9c4'); d.rectangle(X(75, 120, 367, 133), fill='#f7a9c4')
    for i, c in enumerate(('#ff6f7d', '#ffd15c', '#6fd6b4')): d.ellipse(X(88 + i * 22, 109, 102 + i * 22, 123), fill=c)
    d.rounded_rectangle(X(92, 148, 178, 234), 8 * K, fill='#9a7cf0'); d.ellipse(X(106, 162, 164, 220), fill='#2a2145'); d.ellipse(X(126, 182, 144, 200), fill='#ffd15c'); d.text(X(194, 148), 'nap songs', font=font(28 * K), fill='#4a3a6a'); d.text(X(194, 184), 'purr & rain', font=font(20 * K), fill='#a08fc0'); d.rounded_rectangle(X(194, 222, 350, 230), 4 * K, fill='#e2d6f2'); d.rounded_rectangle(X(194, 222, 268, 230), 4 * K, fill='#f26a8d'); d.ellipse(X(260, 217, 278, 235), fill='#f26a8d')
    d.polygon(X(206, 250) + X(206, 282) + X(232, 266), fill='#4a3a6a'); d.polygon(X(150, 250) + X(150, 282) + X(124, 266), fill='#c9b8e8'); d.polygon(X(290, 250) + X(290, 282) + X(316, 266), fill='#c9b8e8')
    d.rounded_rectangle(X(330, 434, 694, 474), 14 * K, fill='#fff7ec')
    for i, c in enumerate(('#f26a8d', '#ffd15c', '#6fd6b4', '#5aa9e6', '#9a7cf0', '#ff9a5c', '#7ad0e8', '#c7b3f5')): d.rounded_rectangle(X(346 + i * 43, 440, 374 + i * 43, 468), 8 * K, fill=c)
    im.resize((W, H), Image.LANCZOS).save(f'{out}/live_desktop.png')
    # tablet: a drawing half done with the pen
    W, H = 768, 448; im = Image.new('RGB', (W * K, H * K), '#fdf3dc'); d = ImageDraw.Draw(im); d.rectangle(X(0, 0, W, 40), fill='#34506e'); d.text(X(18, 6), 'my cat.paw', font=font(24 * K), fill='#fdf3dc')
    for i, c in enumerate(('#e2333c', '#ffb13c', '#3fa37a', '#3f7fc4', '#7a55c8', '#2a2430')): d.ellipse(X(20, 62 + i * 58, 60, 102 + i * 58), fill=c)
    d.line(X(82, 40, 82, H), fill='#d9c9a4', width=3 * K)
    for y in range(80, H, 40): d.line(X(82, y, W, y), fill='#eadfc2', width=2 * K)
    ln = lambda pts, c='#2a2430', w_=7: (d.line([(int(a * K), int(b * K)) for a, b in np.array(curve([(x, y, 0) for x, y in pts], 60))[:, :2]], fill=c, width=w_ * K, joint='curve'))
    d.ellipse(X(296, 146, 520, 340), fill='#ffb35c'); d.polygon(X(306, 206) + X(312, 92) + X(392, 152), fill='#ffb35c'); d.polygon(X(510, 206) + X(504, 92) + X(424, 152), fill='#ffb35c')
    ln([(306, 210), (308, 140), (312, 92)]); ln([(312, 92), (350, 118), (384, 150)]); ln([(384, 150), (408, 146), (432, 150)]); ln([(432, 150), (466, 118), (504, 92)]); ln([(504, 92), (508, 140), (510, 210)]); ln([(510, 210), (524, 260), (490, 320), (408, 342), (326, 320), (292, 260), (306, 210)])
    for x in (356, 460): d.ellipse(X(x - 21, 208, x + 21, 262), fill='#2a2430'); d.ellipse(X(x - 11, 216, x + 5, 234), fill='#fdf3dc')
    d.polygon(X(396, 268) + X(420, 268) + X(408, 282), fill='#e2646e'); ln([(382, 288), (396, 300), (408, 284)], w_=5); ln([(408, 284), (420, 300), (434, 288)], w_=5)
    for s_ in (-1, 1):
        for j in (-1, 1): ln([(408 + s_ * 92, 276 + j * 9), (408 + s_ * 130, 272 + j * 18), (408 + s_ * 158, 274 + j * 24)], w_=4)
    ln([(570, 130), (590, 100), (612, 124), (634, 100), (654, 130), (612, 172), (570, 130)], '#e2333c', 8); ln([(570, 380), (610, 366), (650, 388), (700, 372)], '#3f7fc4', 7)
    im.resize((W, H), Image.LANCZOS).save(f'{out}/live_tablet.png')
if __name__ == '__main__': screens()
