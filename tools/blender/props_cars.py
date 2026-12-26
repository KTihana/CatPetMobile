"""The die-cast cars, their packs, and (from props_prizes.py) the minis, cups, medals and the capsule machine.
A car is drawn like a blueprint: side view, plan and cross-section, cut from one block of clay at life size in metres
(nose at -x), then saved at toy size. y = 0 is the ground under its wheels."""
from prop import *
import shutil
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.ndimage import map_coordinates, spline_filter
P_ = {}
SCALE = .22 / 4.3                                                     # life size to toy size
class Mini(Prop):
    """Sculpted at a comfortable size, saved small, so that pens, brushes and grids need no tiny numbers."""
    def __init__(s, id, scale, **k): super().__init__(id, **k); s.sc = scale
    def build(s, out='build/art'):
        big = out + '/big'; super().build(big); d = dict(np.load(f'{big}/{s.id}.npz'))
        if getattr(s, 'car', None): s.car.smooth_lips(d); np.savez_compressed(f'{big}/{s.id}.npz', **d)
        d['P'] = d['P'] * s.sc; d['edges'] = d['edges'] * s.sc; np.savez_compressed(f'{out}/{s.id}.npz', **d)
    def paint(s, out='build/art'):
        big = out + '/big'; shutil.copy(f'{out}/{s.id}.uv.npz', f'{big}/{s.id}.uv.npz'); super().paint(big)
        for r in getattr(s, 'rares', ()): r().repaint(s.id, out)
    def repaint(s, base, out='build/art'):
        """The same model in another coat of paint."""
        shutil.copy(f'{out}/big/{base}.npz', f'{out}/big/{s.id}.npz'); shutil.copy(f'{out}/{base}.uv.npz', f'{out}/{s.id}.uv.npz'); s.paint(out)
# ------------------------------------------------------------------ drawing tools
def outline(pts, step=.03, shut=True):
    """Points into a smooth outline; a third value marks a hard corner."""
    n = len(pts); X = np.array([q[:2] for q in pts], float); co = [i for i, q in enumerate(pts) if len(q) > 2]; o = []
    if not co: X = np.r_[X, X[:1]]; t = np.r_[0, np.cumsum(np.sqrt(np.linalg.norm(np.diff(X, axis=0), axis=1)))]; return CubicSpline(t, X, bc_type='periodic')(np.linspace(0, t[-1], max(24, int(t[-1] ** 2 / step / 6)), endpoint=False))
    for a, b in zip(co, co[1:] + [co[0] + n]):
        q = X[[i % n for i in range(a, b + 1)]]; t = np.r_[0, np.cumsum(np.sqrt(np.linalg.norm(np.diff(q, axis=0), axis=1)) + 1e-6)]
        if len(q) == 2: o.append(q[:1]); continue
        m = max(6, int(np.linalg.norm(np.diff(q, axis=0), axis=1).sum() / step)); o.append(CubicSpline(t, q, bc_type='natural')(np.linspace(0, t[-1], m))[:-1])
    return np.concatenate(o)
def pd(P, x, y, near=.08):
    """Signed distance to a flat outline, negative inside. Points further off than near just get 9."""
    P = np.asarray(P, float)
    if near is not None: lo, hi = P.min(0) - near, P.max(0) + near; m = np.nonzero((x > lo[0]) & (x < hi[0]) & (y > lo[1]) & (y < hi[1]))[0]; o = np.full(len(x), 9.); o[m] = pd(P, x[m], y[m], None); return o
    d = np.full(x.shape, 9e9); s = np.ones(x.shape)
    for i in range(len(P)):
        a, b = P[i], P[i - 1]; e = b - a; wx, wy = x - a[0], y - a[1]; t = np.clip((wx * e[0] + wy * e[1]) / max(e @ e, 1e-12), 0, 1); d = np.minimum(d, (wx - e[0] * t) ** 2 + (wy - e[1] * t) ** 2)
        c1, c2, c3 = y >= a[1], y < b[1], e[0] * wy > e[1] * wx; s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return s * np.sqrt(d)
class Flat:
    """That distance kept on a fine sheet, so clay can ask for it a million times."""
    def __init__(s, P, h=.015, m=.7):
        P = np.asarray(P, float); s.lo = P.min(0) - m; n = np.ceil((P.max(0) + m - s.lo) / h).astype(int) + 1; s.h = h; s.n = n; g = np.meshgrid(s.lo[0] + h * np.arange(n[0]), s.lo[1] + h * np.arange(n[1]), indexing='ij'); s.g = spline_filter(pd(P, *g, None)).astype(F)
    def __call__(s, x, y):
        a, b = (x - s.lo[0]) / s.h, (y - s.lo[1]) / s.h; ca, cb = np.clip(a, 0, s.n[0] - 1), np.clip(b, 0, s.n[1] - 1); return map_coordinates(s.g, [ca, cb], order=3, prefilter=False, mode='nearest', output=F) + np.hypot(a - ca, b - cb).astype(F) * s.h
class Line1:
    def __init__(s, pts, lo=-1, hi=6): q = np.array(pts, float); s.x = np.linspace(lo, hi, 1400); c = PchipInterpolator(q[:, 0], q[:, 1]); s.y = c(np.clip(s.x, q[0, 0], q[-1, 0]))
    def __call__(s, x): return np.interp(x, s.x, s.y).astype(F)
def mirror(half): return [(u, z) + tuple(r) for u, z, *r in half] + [(u, -z) + tuple(r) for u, z, *r in half[::-1] if z > 1e-6]
def skin(s, G, col, name, fn=None, gloss=.6, ink=1, glow=0, op=.4):
    """Rings (n along, m round) into one closed crisp solid."""
    G = np.array(G, float); n, m = G.shape[:2]; c0, c1 = G[0].mean(0), G[-1].mean(0); G = np.concatenate([[c0 + (G[0] - c0) * .01], [c0 + (G[0] - c0) * .9], G, [c1 + (G[-1] - c1) * .9], [c1 + (G[-1] - c1) * .01]]); n += 4
    dv = np.roll(G, -1, 1) - np.roll(G, 1, 1); du = np.gradient(G, axis=0); N = np.cross(dv, du); N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-12; ax0 = c0 - G[3].mean(0); ax1 = c1 - G[-4].mean(0)
    for a in (0, 1): N[a] = ax0 / (np.linalg.norm(ax0) + 1e-9)
    for a in (-1, -2): N[a] = ax1 / (np.linalg.norm(ax1) + 1e-9)
    C = G.mean(1, keepdims=True); flip = ((G - C) * N)[2:-2].sum() < 0; N[2:-2] *= -1 if flip else 1; I = np.arange(n * m).reshape(n, m); r = np.roll(I, -1, 1); Q = np.stack([I[:-1], r[:-1], r[1:], I[1:]], -1).reshape(-1, 4); Q = Q[:, ::-1] if flip else Q
    st = np.stack(np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing='ij'), -1).reshape(-1, 2)
    s.sheets.append(dict(mesh=(G.reshape(-1, 3), Q, N.reshape(-1, 3), st), R=np.eye(3), c=np.zeros(3), col=col, name=name, flow=(1, 0, 0), fn=fn, gloss=gloss, glow=glow, ao=None, wrap=False, op=op, rib=None, seam=1, k=0, ink=ink))
def sweep(path, chord, thick, m=14, lean=0, power=2.6):
    """A blade drawn along a path across the car: rounded section, chord fore and aft, thickness square to the path."""
    X = np.array(path, float); n = len(X); T = np.gradient(X, axis=0); T[:, 0] = 0; T /= np.linalg.norm(T, axis=1)[:, None]; U = np.stack([0 * T[:, 0], T[:, 2], -T[:, 1]], 1); c, h = np.broadcast_to(chord, (n,)), np.broadcast_to(thick, (n,)); a = np.arange(m) * 2 * math.pi / m; e = 2 / power
    ca, sa = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** e, np.sign(np.sin(a)) * np.abs(np.sin(a)) ** e
    return X[:, None] + ca[None, :, None] * c[:, None, None] / 2 * V3(1, 0, 0) + (sa[None] * h[:, None] / 2 + lean * ca[None] * c[:, None] / 2)[..., None] * U[:, None]
def spl(P, n): P = np.array(P, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1) ** .5)]; return CubicSpline(t, P, bc_type='natural')(np.linspace(0, t[-1], n))
class Pen:
    """Draws on the finished surface. u from the nose, y up, z across, a = |z|."""
    def __init__(k, P, N, c, L): k.u, k.y, k.z = P[:, 0] + L / 2, P[:, 1], P[:, 2]; k.a = np.abs(k.z); k.N = N; k.c = c.copy(); k.side = np.abs(N[:, 2]) > .42; k.top = N[:, 1] > .45; k.front = N[:, 0] < -.30; k.back = N[:, 0] > .30; k.all = np.ones(len(P), bool)
    def fill(k, d, col, on=None, op=1.): k.c = mixc(k.c, hx(col) if isinstance(col, str) else col, op * ss(.005, -.005, d) * (1. if on is None else on))
    def ink(k, d, w=.011, on=None, col='0e0a14', op=.95): k.c = mixc(k.c, hx(col), op * ss(w + .006, w - .004, np.abs(d)) * (1. if on is None else on))
    def patch(k, P, x, y, col, on=None, w=.012, line='0e0a14'):
        d = pd(P, x, y); k.fill(d, col, on)
        if w: k.ink(d, w, on, line)
        return d
    def glass(k, P, x, y, on=None, dark='27304e', w=.014, way=1.):
        d = pd(P, x, y); q = k.u * .9 * way + k.y * 1.7 + k.z * .35; g = mixc(np.tile(hx(dark), (len(q), 1)), hx('4f79a0'), ss(.70, 1.25, k.y) * .65); g = mixc(g, hx('d9f1f6'), .85 * ss(.012, 0, np.abs(np.mod(q, .95) - .40) - .085) + .8 * ss(.010, 0, np.abs(np.mod(q, .95) - .58) - .022)); k.fill(d, g, on); k.ink(d, w, on); return d
    def lamp(k, x, y, r, col, on, rim='0e0a14', core='fff3d8'):
        d = np.hypot(x, y) - r; k.fill(d, col, on); k.fill(np.hypot(x, y) - r * .42, core, on); k.fill(np.hypot(x + r * .38, y - r * .40) - r * .20, 'ffffff', on); k.ink(d, .012, on, rim)
DECO = {}                                                             # special paint jobs, by body colour
def shine(k, paint, hi=None, lo=None):
    """Lacquer the comic way: a pale sky band along the shoulders, a deep one under them, slashes on the lid."""
    c = hx(paint); hi = hx(hi) if hi else c + (np.array([1, .97, .90]) - c) * .62; lo = hx(lo) if lo else c * np.array([.62, .50, .66]); ny, nz = k.N[:, 1], np.abs(k.N[:, 2]); e = .02
    k.c[:] = c; sd = ss(.40, .52, nz); k.c = mixc(k.c, lo, .85 * ss(-.03 + e, -.03 - e, ny) * ss(.95, .7, k.y)); k.c = mixc(k.c, hi, .9 * ss(.30 - e, .30 + e, ny) * ss(.47 + e, .47 - e, ny) * sd)
    q = k.u - k.z * .35; t = ny > .80
    for u0, w in ((.62, .055), (.76, .018), (2.62, .06), (2.76, .018)): k.c = mixc(k.c, hi, .75 * ss(w + .008, w - .008, np.abs(q - u0)) * t)
    if paint in DECO: DECO[paint](k)
# ------------------------------------------------------------------ the car itself
def wheel(s, u, z, r, w, style, rim='d8dbe4', col='8c90a4', L=4.3, lip=None):
    """Tyre and dish turned on a lathe; the spokes stand clear in front of a dark barrel."""
    for sg in (1, -1):
        R = np.eye(3) if sg > 0 else ry(math.pi); c = (u - L / 2, r, sg * z); h = w / 2; rr = r * .70
        def fn(P, N, q, r=r, rr=rr, h=h):
            d = np.hypot(P[:, 0], P[:, 1]); q = mixc(q, hx('5a5468'), 1. * (np.abs(d - r * .86) < .010) * (N[:, 2] > .5)); f = P[:, 2] > 0; q = mixc(q, hx(lip or rim), 1. * (d < rr + .012) * f); q = mixc(q, INK, f * ss(.012, .006, np.abs(d - rr - .010))); q = mixc(q, hx('241f30'), f * ss(rr - .040, rr - .048, d)); q = mixc(q, hx('6a6478'), f * 1. * (np.abs(d - r * .40) < .045)); return mixc(q, INK, f * .8 * (np.abs(np.abs(d - r * .40) - .045) < .007))
        s.loft(circ(1, 36), [(r - .035 - 1, -h), (r - 1, -h + .035), (r - 1, h - .035), (r - .035 - 1, h), (rr - 1, h), (rr - .035 - 1, h - .035), (rr - .05 - 1, h - .055)], '2c2734', c, R, 'tyre', fn, 0)
        n, fat, twist, hub = style; T = np.linspace(0, 2 * math.pi, n * 10, endpoint=False); ph = np.abs(np.mod(T * n / 2 / math.pi, 1) - .5) * 2; o = rr - .030; ang_ = (1 - ph) * math.pi / n * 1.0
        rad = np.where((1 - ph) * math.pi / n * 1 < 9, np.minimum(o, np.maximum(hub * r, fat * r / np.maximum(np.sin(np.minimum(ang_, 1.5)), 1e-3))), 0); O = np.stack([rad * np.cos(T + twist), rad * np.sin(T + twist)], 1)
        def sp(P, N, q, r=r): d = np.hypot(P[:, 0], P[:, 1]); q = mixc(q, hx(col), .9 * (N[:, 2] < .6)); q = mixc(q, hx(col), ss(.10 * r + .03, .10 * r + .02, d)); return mixc(q, INK, .9 * (np.abs(d - .10 * r - .026) < .006) + .8 * ss(.030, .022, d))
        s.loft(O, [(-.004, h - .056), (0, h - .050), (0, h - .020), (-.010, h - .010)], rim, c, R, 'spokes', sp, .6, ink=.55)
class Car:
    def __init__(c, L, side, plan, tuck, cabin, cplan, tumble, belt, wheels, arch, k=.16, kc=.14, crown=.03, ridges=(), flares=(), extra=None, ground=.15, archin=.55, ccrown=.10, join=.05, res=.053):
        c.L, c.k, c.kc, c.crown, c.ridges, c.flares, c.extra, c.wheels, c.arch, c.belt, c.archin, c.ccrown, c.join, c.res = L, k, kc, crown, ridges, flares, extra, wheels, arch, belt, archin, ccrown, join, res; c.S = Flat(outline(side)); c.T = Flat(outline(mirror(plan))); c.tuck = Line1(tuck, -.5, 2); c.C = Flat(outline(cabin)) if cabin else None; c.Q = Flat(outline(mirror(cplan))) if cabin else None; c.tum = Line1(tumble, -.5, 2) if cabin else None
    def f(c, p, arch=True):
        u, y, a = p[..., 0] + c.L / 2, p[..., 1], np.abs(p[..., 2]); yy = y + c.crown * a * a
        for ur, zr, h, su, sz in c.ridges: yy = yy - h * np.exp(-((u - ur) / su) ** 2 - ((a - zr) / sz) ** 2)
        zz = a + c.tuck(y)
        for ur, yr, h, su, sy in c.flares: zz = zz - h * np.exp(-((u - ur) / su) ** 2 - ((y - yr) / sy) ** 2)
        d = smax(c.S(u, yy), c.T(u, zz), c.k)
        if c.C: d = smin(d, smax(c.C(u, y + c.ccrown * a * a), c.Q(u, a + c.tum(y)), c.kc), c.join)
        for (uw, r), ra in zip(c.wheels, c.arch if arch else ()): d = smax(d, -smax(np.sqrt((u - uw) ** 2 + (y - r) ** 2) - ra, c.archin - a, .02), .07)
        return c.extra(d, u, y, a, p) if c.extra else d
    def smooth_lips(c, d):
        """Skin right beside a wheel arch keeps the normal and the light of the whole wing, so no torn shading there."""
        P = d['P'].astype(F); g = lambda p: c.f(p, False); u, y = P[:, 0] + c.L / 2, P[:, 1]; n = np.min([np.abs(np.hypot(u - uw, y - r) - ra) for (uw, r), ra in zip(c.wheels, c.arch)], 0); m = np.nonzero((d['sheet'] == -1) & (n < .12) & (np.abs(g(P)) < .035))[0]
        d['N'][m] = normals(g, P[m], .05); d['ao'][m] = np.maximum(d['ao'][m], .92); d['rim'][m] = 1
    def well(c, k):
        """Inside of the arches and the floor go dark; a pen line runs round each lip."""
        for (uw, r), ra in zip(c.wheels, c.arch): d = np.hypot(k.u - uw, k.y - r) - ra; k.fill(d - .012, '1b1624', k.a > c.archin - .06)
        k.fill(.0 - ss(-.75, -.85, k.N[:, 1]) + .5, '1b1624', k.y < .32)
def lips(s, car):
    """The rolled edge of each wheel arch, laid exactly on the skin: a clean black line whatever the angle."""
    A = np.linspace(.0, 1.2, 241)
    for (uw, r), ra in zip(car.wheels, car.arch):
        T = np.linspace(-.45, math.pi + .45, 34); x, y = uw + (ra + .002) * np.cos(T), r + (ra + .002) * np.sin(T); ok = y > .16; x, y = x[ok], y[ok]; g = np.stack(np.broadcast_arrays((x - car.L / 2)[:, None], y[:, None], A[None]), -1).astype(F); a = np.array([A[max(np.nonzero(q < 0)[0], default=0)] for q in car.f(g, False)]); a[1:-1] = (a[:-2] + 2 * a[1:-1] + a[2:]) / 4
        for sg in (1, -1): skin(s, np.swapaxes(tube(np.stack([x - car.L / 2, y, sg * (a - .010)], 1), .022, 8), 0, 1), '15111c', 'lip', lambda P, N, c: c, 0, .5)
def die(id, car, col, paint, size=1024):
    s = Mini(id, SCALE, res=car.res, size=size, step=.13, line=3.2); s.look = {'ink': .0016}
    def fn(P, N, c): k = Pen(P, N, c, car.L); paint(k); car.well(k); return k.c
    s.part('body', car.f, col, fn=fn, gloss=.62, hard=False); s.car = car; lips(s, car); return s
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'car_shapes.py'), encoding='utf8').read())
import props_prizes as _p
P_.update(_p.P_)
