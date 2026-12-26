"""The hand that draws icons, stickers and prints: solid shapes lit like little clay things, painted with gouache strokes, held by a bold uneven ink line.
Everything is in units: x right, y up, -1 to 1. Shapes are true/false pictures, so they combine with & | ~."""
import os, math, numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt as _edt, gaussian_filter as blur, shift as _shift
from scipy.spatial import cKDTree
INK = np.array([14, 10, 20], np.float32) / 255
LX, LY, LZ = -.46, .55, .70
F = np.float32                                                        # the PC is small: single precision everywhere
def edt(q): return _edt(q).astype(F)
def hx(s): return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
# ---------------------------------------------------------------- outlines (lists of points)
def spl(P, closed=True, n=14):
    P = np.array(P, float); m = len(P); out = []
    for i in range(m if closed else m - 1):
        p = [P[(i + k) % m] if closed else P[min(max(i + k, 0), m - 1)] for k in (-1, 0, 1, 2)]
        for t in np.arange(n) / n: out.append(.5 * (2 * p[1] + (p[2] - p[0]) * t + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * t * t + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * t ** 3))
    if not closed: out.append(P[-1])
    return np.array(out)
def tr(P, x=0, y=0, s=1, rot=0, sx=1, sy=1):
    a = math.radians(rot); P = np.array(P, float) * [sx * s, sy * s]; return np.stack([P[:, 0] * math.cos(a) - P[:, 1] * math.sin(a) + x, P[:, 0] * math.sin(a) + P[:, 1] * math.cos(a) + y], 1)
def ell(x, y, a, b=None, rot=0, n=90): t = np.arange(n) / n * 2 * math.pi; return tr(np.stack([a * np.cos(t), (b or a) * np.sin(t)], 1), x, y, 1, rot)
def rr(x, y, w, h, r=.05, rot=0):
    """Rounded box by its middle and half sizes."""
    q = []
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)): q += [(sx * (w - r) + r * math.cos(math.radians(a0 + 90 * i / 8)), sy * (h - r) + r * math.sin(math.radians(a0 + 90 * i / 8))) for i in range(9)]
    return tr(q, x, y, 1, rot)
def star(x, y, R, k=.5, n=5, rot=0): return tr([((R if i % 2 == 0 else R * k) * math.sin(math.pi * i / n), (R if i % 2 == 0 else R * k) * math.cos(math.pi * i / n)) for i in range(2 * n)], x, y, 1, rot)
def heart(x, y, s, rot=0): t = np.linspace(0, 2 * math.pi, 120, endpoint=False); return tr(np.stack([np.sin(t) ** 3, (13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)) / 16 + .12], 1), x, y, s, rot)
def arc(x, y, r, a0, a1, n=60, b=None): t = np.radians(np.linspace(a0, a1, n)); return np.stack([x + r * np.cos(t), y + (b or r) * np.sin(t)], 1)
_noise = {}; _strokes = {}
class Pic:
    S = int(os.environ.get("INK_S", 1024))          # INK_S=512 for a quick look
    def __init__(s, w=1.0, h=1.0, S=None, seed=1, bg=None, outer=1.0, line=1.0, wob=2.0):
        """w, h: half sizes of the sheet in units. bg None = see-through."""
        s.k = (S or Pic.S) / 2; s.w, s.h = w, h; s.W, s.H = int(round(2 * w * s.k)), int(round(2 * h * s.k)); s.u = s.k / 512.; s.seed = seed; s.wob = wob
        s.col = np.zeros((s.H, s.W, 3), F) + INK if bg is None else np.tile(hx(bg), (s.H, s.W, 1)); s.a = np.zeros((s.H, s.W), F) if bg is None else np.ones((s.H, s.W), F); s.bg = bg; s.outer, s.line = 24 * outer, 11 * line; s.sil = np.zeros((s.H, s.W), bool); s.n_ = 0
        s.x = ((np.arange(s.W) + .5) / s.k - w).astype(F); s.y = (h - (np.arange(s.H) + .5) / s.k).astype(F); s.X, s.Y = np.meshgrid(s.x, s.y)
    # ---- shapes
    def px(s, P): P = np.asarray(P, float); return [((p[0] + s.w) * s.k, (s.h - p[1]) * s.k) for p in P]
    def m(s, *polys, rd=0):
        """Fill outlines. rd rounds every corner (thousandths of a unit)."""
        im = Image.new('L', (s.W, s.H)); d = ImageDraw.Draw(im)
        for P in polys: d.polygon(s.px(P), fill=255)
        q = np.array(im) > 127; return s.round(q, rd) if rd else q
    def round(s, q, rd):
        if not q.any(): return q
        r = rd * s.k / 1000; sl = s.box(q, 2); z = q.copy(); n = int(r) + 3; q = np.pad(q[sl], n); i = edt(q) > r; q = edt(~i) <= r if i.any() else q; o = edt(~q) <= r * .7; q = edt(o) > r * .7; z[sl] = q[n:-n, n:-n]; return z
    def box(s, q, p):
        ys, xs = np.nonzero(q.any(1))[0], np.nonzero(q.any(0))[0]; return (slice(max(ys[0] - p, 0), ys[-1] + 1 + p), slice(max(xs[0] - p, 0), xs[-1] + 1 + p))
    def tube(s, P, w, taper=None, blunt=True):
        """A line with a body. w = width or list of widths along it."""
        im = Image.new('L', (s.W, s.H)); d = ImageDraw.Draw(im); P = np.array(P, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; n = max(3, int(L[-1] * s.k / 2)); u = np.linspace(0, L[-1], n); q = np.stack([np.interp(u, L, P[:, i]) for i in (0, 1)], 1); t = u / max(L[-1], 1e-9); w = np.atleast_1d(np.asarray(w, float)); W = np.interp(t, np.linspace(0, 1, len(w)), w); W = blur(W, max(1, n * .06), mode='nearest') if len(w) > 1 else W
        if taper: W = W * np.clip(np.sin(np.pi * np.clip(t * (1 - 2 * taper) + taper, 0, 1)), 0, 1) ** .7
        for (x, y), r in zip(s.px(q), W * s.k): d.ellipse((x - r, y - r, x + r, y + r), fill=255)
        return np.array(im) > 127
    def noise(s, sc, seed):
        k = (sc, seed, s.H, s.W, s.u)
        if k not in _noise: r = blur(np.random.default_rng(seed).normal(0, 1, (s.H // 4 + 1, s.W // 4 + 1)), sc * s.u / 4, mode='wrap'); r /= r.std() + 1e-9; _noise[k] = np.asarray(Image.fromarray(r.astype(np.float32)).resize((s.W, s.H), 3))
        return _noise[k]
    def strokes(s, ang, step):
        """Which brush stroke lies on top at every pixel, and how thickly."""
        ang = int(round(ang / 15.) * 15) % 180; k = (ang, step, s.H, s.W, s.u); f = 'build/strokes/%d_%d_%d_%d_%d.npz' % (ang, step, s.W, s.H, int(s.u * 100))
        if k in _strokes: return _strokes[k]
        if os.path.exists(f): z = np.load(f); _strokes[k] = (z['c'], z['o'], z['m']); return _strokes[k]
        rng = np.random.default_rng(ang + step); r = step * s.u; n = int(s.W * s.H / r / r * 1.5); c = rng.random((n, 2)) * [s.W, s.H]; a = -math.radians(ang) + rng.normal(0, .16, n); T_ = cKDTree(c); c32, a = c.astype(F), a.astype(F); OW, MM = [], []
        for y0 in range(0, s.H, 96):                                  # in strips, to stay small in memory
            yy, xx = np.mgrid[y0:min(y0 + 96, s.H), 0:s.W]; X = np.stack([xx.ravel(), yy.ravel()], 1).astype(F); _, j = T_.query(X, k=7); j = np.sort(j, 1); own = np.full(len(X), -1, np.int32); M = np.zeros(len(X), F)
            for q in range(7):
                e = j[:, q]; d = X - c32[e]; ca, sa = np.cos(a[e]), np.sin(a[e]); u = (d[:, 0] * ca + d[:, 1] * sa) / (r * 1.75); v = (-d[:, 0] * sa + d[:, 1] * ca) / (r * .62) / (1 - .4 * np.clip(u, -1, 1)); m = ss(1, .78, np.sqrt(u * u + v * v)) * (.82 + .18 * np.sin(v * 9 + e)); t = m > .25; own[t] = e[t]; M[t] = m[t]
            OW.append(own); MM.append(M)
        own, M = np.concatenate(OW), np.concatenate(MM)
        z = (c.astype(int), own.reshape(s.H, s.W), M.reshape(s.H, s.W)); os.makedirs('build/strokes', exist_ok=True); np.savez(f, c=z[0], o=z[1], m=z[2]); _strokes[k] = z; return z
    # ---- painting
    def add(s, q, col, puff=60, ink=None, ang=60, step=26, decals=(), cast=None, lift=0, gloss=0, rim=1, vari=1.0, tone=1.0, out=True, normal=None, grad=None, lit='fff3d8', deep=1):
        """One part. puff: how far the edge rounds over (thousandths of a unit), 0 = flat card. decals: (shape, colour) drawn on it."""
        s.n_ += 1
        if not q.any(): return s
        u = s.u; w = (s.line if ink is None else 11 * ink) * u; ys, xs = np.nonzero(q); p = int(w * 2 + 30 * u + abs(cast or 0) * u) + 4; sl = (slice(max(ys.min() - p, 0), ys.max() + p), slice(max(xs.min() - p, 0), xs.max() + p)); Q = q[sl]; di = edt(np.pad(Q, 1))[1:-1, 1:-1]; do = edt(~Q); nz = s.noise(46, 3 + s.n_ % 5)[sl]; nf = s.noise(9, 11)[sl]
        gy, gx = np.gradient(blur(np.where(Q, di, -do), 5 * u)); nd = np.hypot(gx, gy) + 1e-6; ox, oy = -gx / nd, gy / nd                    # outward direction, y up
        if normal is not None: nx, ny, nzv = [np.broadcast_to(v, (s.H, s.W))[sl] if np.ndim(v) else np.full(Q.shape, float(v)) for v in normal]
        elif puff:
            R = min(puff * s.k / 1000, di.max()); t = np.clip(di / R, 0, 1); h = R * np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)); h = blur(np.where(Q, h, 0), 3 * u) if puff < 40 else blur(np.where(Q, h, 0), 6 * u); hy, hx_ = np.gradient(h); nx, ny, nzv = -hx_, hy, np.ones_like(h); l = np.sqrt(nx * nx + ny * ny + 1); nx, ny, nzv = nx / l, ny / l, nzv / l
        else: nx, ny, nzv = 0, 0, np.ones(Q.shape)
        lam = (nx * LX + ny * LY + nzv * LZ) + lift; C, own, M = s.strokes(ang, step); own, M = own[sl], M[sl]; rng = np.random.default_rng(s.seed * 100 + s.n_); jl = rng.normal(0, .035 * vari, len(C)).astype(F); jc = (rng.normal(0, .035 * vari, (len(C), 1)) + rng.normal(0, .016 * vari, (len(C), 3))).astype(F); cy, cx = C[:, 1] - sl[0].start, C[:, 0] - sl[1].start; ok = (cy >= 0) & (cx >= 0) & (cy < Q.shape[0]) & (cx < Q.shape[1]); cy, cx = np.where(ok, cy, 0), np.where(ok, cx, 0); ok &= Q[cy, cx]; lc = lam[cy, cx]; good = (own >= 0) & ok[own]; mm = M * good
        lam = lam + (lc[own] + jl[own] - lam) * mm * .72 + nf * .008
        c = np.tile(hx(col) if isinstance(col, str) else np.asarray(col, F), Q.shape + (1,)) if np.ndim(col) < 3 else np.asarray(col, F)[sl].copy()
        if grad is not None: g_ = np.clip((s.Y[sl] - s.Y[ys.max(), 0]) / max(s.Y[ys.min(), 0] - s.Y[ys.max(), 0], 1e-6) + nz * .05, 0, 1); g_ = g_ + (np.where(ok, g_[cy, cx], .5)[own] - g_) * mm * .8; c = hx(grad) + (c - hx(grad)) * g_[..., None]
        for d in decals: c = np.where(d[0][sl][..., None], hx(d[1]), c) if len(d) < 3 else c + (hx(d[1]) - c) * (d[0][sl] * d[2])[..., None]
        c = c * (1 + jc[own] * mm[..., None]); y = c.mean(-1, keepdims=True)
        sh = ss(.46, .39, lam) * .86 * tone; yw = np.clip((np.minimum(c[..., 0], c[..., 1]) - c[..., 2]) * 1.7, 0, 1)[..., None]; c = c + (c * (np.float32([.68, .52, .74]) * (1 - yw) + np.float32([.90, .62, .62]) * yw) + np.float32([.030, .010, .055]) - c) * sh[..., None]          # plum shade; gold turns to amber instead of mud
        s2 = ss(.12, .04, lam) * .6 * tone * deep; c = c + (c * np.float32([.68, .60, .82]) - c) * s2[..., None]
        li = ss(.865, .915, lam) * .52 * tone; c = c + (hx(lit) - c) * li[..., None]
        if rim:
            f = ox * LX + oy * LY; b = ss(5, 7.5, di / u) * ss(15, 12, di / u) * ss(.42, .56, f + nz * .13) * rim * .85; c = c + (hx('fffaf0') - c) * b[..., None]; b = ss(5, 8, di / u) * ss(17, 13, di / u) * ss(.40, .60, -f + nz * .12) * rim * .40; c = c + (hx('b7a6f2') - c) * b[..., None]
        if gloss: b = ss(.955, .972, lam) * gloss; c = c + (1 - c) * b[..., None]
        A = s.col[sl]; al = s.a[sl]
        if cast is None: cast = 16
        if cast: r = cast * u; sm = blur(_shift(Q.astype(np.float32), (r, r * .75), order=0), 1.6 * u); A += (A * np.float32([.60, .48, .68]) - A) * (np.clip(sm, 0, 1) * .8 * (al > .5))[..., None]
        if w > 0: ww = w * (.86 + .30 * np.clip(-(ox * LX + oy * LY), -.6, 1) + .16 * nz) + nf * .5 * u; b = ss(.7, -.7, do - ww); A += (INK - A) * b[..., None]; np.maximum(al, b, out=al)
        e = ss(-.2, 1.2, di + nf * .4 * (w > 0)) * Q; A += (c - A) * e[..., None]; np.maximum(al, e, out=al)
        if out: s.sil |= q
        return s
    def pen(s, P, w=11, col='', taper=.12, op=.96, clip=None):
        """A drawn line; w = half thickness in pixels of a 1024 sheet."""
        q = s.tube(P, w / 512., taper); return s.fill(q if clip is None else q & clip, col or '0e0a14', op)
    def dot(s, x, y, a, b=None, rot=0, col='fffdf6', op=1): return s.fill(s.m(ell(x, y, a, b, rot)), col, op)
    def fill(s, q, col, op=1):
        """Flat ink or paint, no light."""
        if not q.any(): return s
        sl = s.box(q, 4); q = blur(q[sl].astype(np.float32), .7 * s.u) * op; s.col[sl] += (hx(col) - s.col[sl]) * q[..., None]; s.a[sl] = np.maximum(s.a[sl], q); return s
    def glow(s, x, y, r, col, op=.6):
        d = np.hypot(s.X - x, s.Y - y) / r; m = np.clip(1 - d, 0, 1) ** 1.5 * op; s.col += (hx(col) - s.col) * m[..., None]; return s
    def art(s):
        """The finished drawing with its bold outer contour, as RGBA 0..1."""
        if s.outer and s.sil.any() and s.bg is None:
            do = edt(~s.sil); gy, gx = np.gradient(blur(do, 6 * s.u)); nz = s.noise(60, 21); ww = s.outer * s.u * (.90 + .26 * np.clip(-(gx * LX - gy * LY), -.7, 1) + .11 * nz); b = ss(1, -1, do - ww); s.col = s.col * s.a[..., None] + INK * (1 - s.a[..., None]); s.a = np.maximum(s.a, b)
        g = s.noise(2.2, 31) * .012; return np.dstack([np.clip(s.col * (1 + g[..., None]), 0, 1), s.a])
    def fit(s, size=256, pad=.03, sticker=0):
        """Crop to the drawing and centre it on a square."""
        im = s.art(); a = im[..., 3]
        if sticker:                                                   # die-cut paper border with a thin line
            r = sticker * s.u; n = int(r + 14 * s.u); im = np.pad(im, ((n, n), (n, n), (0, 0))); a = im[..., 3]; do = edt(a < .5); do = blur(do, 3 * s.u); pa = ss(1, -1, do - r); ln = ss(1, -1, do - r - 5 * s.u); bg = np.array([1, .975, .93]) * np.where(do < r, 1, 0)[..., None] + hx('6f5a7e') * np.where(do < r, 0, 1)[..., None]; c = im[..., :3] * a[..., None] + bg * (1 - a[..., None]); im = np.dstack([c, np.maximum(a, ln)]); a = im[..., 3]
        ys, xs = np.nonzero(a > .02); im = im[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; H, W = im.shape[:2]; n = int(max(H, W) * (1 + 2 * pad)); o = np.zeros((n, n, 4)); y, x = (n - H) // 2, (n - W) // 2; o[y:y + H, x:x + W] = im; o[..., :3] *= o[..., 3:]                        # shrink with premultiplied colour: no fringe
        L = [np.asarray(Image.fromarray(o[..., i].astype(np.float32)).resize((size, size), Image.LANCZOS)) for i in range(4)]; al = np.clip(L[3], 0, 1); c = np.stack(L[:3], -1) / np.maximum(al, 1e-3)[..., None]; c = np.where(al[..., None] > .01, c, INK); return Image.fromarray((np.clip(np.dstack([c, al]), 0, 1) * 255 + .5).astype(np.uint8))

def patient(f):
    """Other jobs share this small PC: when memory is short, wait a little and try again."""
    import time, gc
    for k in range(40):
        try: return f()
        except MemoryError: gc.collect(); time.sleep(6 + k)
    return f()
