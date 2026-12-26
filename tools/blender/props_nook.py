"""The shells of the two extra rooms: the balcony's railing, posts, beam and the roofs beyond; the den's panelling and window.
Metres as they stand in the room (not scaled again)."""
from prop import *
P_ = {}
def prop(f): P_[f.__name__] = f; return f
def down(s, dy):
    """Clay is only looked for within 3.2 m of the middle, so tall pieces are lowered by dy; the room lifts them again."""
    o = np.array([0, dy, 0])
    for q in s.parts:
        f, g, w = q['f'], q['fn'], q['flow']; q['f'] = lambda p, f=f: f(p + o.astype(F))
        if g: q['fn'] = lambda P, N, c, g=g: g(P + o, N, c)
        if callable(w): q['flow'] = lambda P, N, w=w: w(P + o, N)
    for q in s.sheets:
        if 'mesh' in q: m = q['mesh']; q['mesh'] = (m[0] - o,) + tuple(m[1:]); q['c'] = q['c'] - o
        else: q['G'] = q['G'] - o
    return s
def tiles(dark, light, w=.20, h=.17):
    """Rows of round roof tiles, every one its own shade."""
    def g(P, N, c):
        r = P[:, 1] / h; i = np.floor(r); u = P[:, 0] / w + .5 * np.mod(i, 2); k = np.floor(u); fx = np.abs(np.mod(u, 1) - .5) * 2; fy = np.mod(r, 1); e = .10 + .34 * fx ** 2.4
        v_ = np.mod(np.sin(i * 12.99 + k * 78.2) * 437.58, 1); q = mixc(c, hx(light), .55 * (v_ > .66)); q = mixc(q, hx(dark), .34 * (v_ < .25) + .30 * ss(.55, 1.0, fy)); return mixc(q, INK, .82 * ss(.075, .035, np.abs(fy - e)) + .55 * ss(.90, .97, fx) * (fy > e))
    return g
def bricks(c2, w=.26, h=.105):
    def g(P, N, c):
        r = P[:, 1] / h; i = np.floor(r); u = (P[:, 0] + P[:, 2]) / w + .5 * np.mod(i, 2); v_ = np.mod(np.sin(i * 7.1 + np.floor(u) * 41.3) * 437.58, 1); return mixc(c, hx(c2), .55 * (v_ > .72) * ss(.0, .12, np.mod(r, 1)))
    return g
def pane(s, x, y, w, h, z, n, bars=1, frame='f4ead6', glass='ffd98c'):
    """A window that can light up: frame, sill, warm glass with bars."""
    s.loft(rrect(w + .055, h + .055, .02), bev(.028, .010), frame, (x, y, z), None, 'fr%d' % n)
    def g(P, N, c, *a): X, Y = P[:, 0], P[:, 1]; q = mixc(c, hx('fff3c4'), .8 * (np.mod(X * 1.3 + Y, .36) < .10)); q = mixc(q, hx('d98a5a'), .55 * ((np.abs(X) > w * .62) & (Y > -h * .3))); return mixc(q, INK, .92 * np.maximum(ss(.016, .009, np.abs(X)) * bars, ss(.016, .009, np.abs(Y - h * .15))))
    s.loft(rrect(w, h, .015), bev(.012, .004), glass, (x, y, z + .032), None, 'gl%d' % n, glow=1, fn=g)
    s.loft(rrect(w + .10, .026, .010), bev(.055, .010), frame, (x, y - h - .075, z + .03), None, 'si%d' % n)
@prop
def nook_roof_a():
    """A long tiled roof with a dormer and a chimney. 3.4 wide, about 4.6 high, front at z = 0."""
    s = Prop('nook_roof_a', .062, 1024, .8, .08, .8); s.part('body', lambda p: box(p, (0, 1.45, -.55), (1.55, 1.45, .50), .02), 'efd9b4', fn=lambda P, N, c: mixc(c, hx('d8b98c'), .5 * (np.mod(P[:, 1], .9) < .05)), flow=(0, 1, 0))
    A = .62; R = rx(-A)
    s.part('roof', lambda p: box(p, (0, 3.42, -.42), (1.78, .86, .055), .03, R), 'c8614a', fn=tiles('8f3a34', 'e58a63'), flow=(0, 1, 0))
    s.part('ridge', lambda p: capsule(p, (-1.76, 4.12, -.92), (1.76, 4.12, -.92), .075), 'a84a3c', flow=(1, 0, 0)); s.part('gut', lambda p: capsule(p, (-1.80, 2.72, .16), (1.80, 2.72, .16), .050), '6f7f86', flow=(1, 0, 0), hard=False)
    s.part('chim', lambda p: box(p, (1.02, 4.25, -.62), (.20, .52, .18), .015), 'b9705a', fn=bricks('d99a7a')); s.part('chcap', lambda p: box(p, (1.02, 4.78, -.62), (.26, .045, .24), .015), 'e8dcc4'); s.part('pot', lambda p: cyl(p, (1.02, 4.92, -.62), .09, .11, .02), 'c8614a', hard=False)
    s.part('dorm', lambda p: box(p, (-.55, 3.38, .02), (.42, .40, .42), .015), 'f6ead0'); s.part('dr1', lambda p: np.minimum(box(p, (-.80, 3.88, .02), (.36, .045, .52), .02, rz(.62)), box(p, (-.30, 3.88, .02), (.36, .045, .52), .02, rz(-.62))), 'a84a3c', flow=(0, 0, 1)); s.part('dfill', lambda p: smax(np.abs(p[..., 0] + .55) * .60 + (p[..., 1] - 4.02) * .82, np.maximum(np.abs(p[..., 2] - .02) - .40, 3.6 - p[..., 1]), .01), 'f6ead0')
    pane(s, -.55, 3.42, .20, .24, .45, 0)
    for i, x in enumerate((-1.02, -.34, .34, 1.02)): pane(s, x, 1.95, .19, .30, -.045, 10 + i)
    for i, x in enumerate((-1.02, .34, 1.02)): pane(s, x, .95, .19, .30, -.045, 20 + i)
    return down(s, 2.9)
@prop
def nook_roof_b():
    """A round tower with a pointed hat beside a narrow blue-roofed house."""
    s = Prop('nook_roof_b', .062, 1024, .8, .08, .8)
    s.part('body', lambda p: box(p, (.55, 1.55, -.55), (.95, 1.55, .50), .02), 'f0c9b8', fn=lambda P, N, c: mixc(c, hx('dba390'), .5 * (np.mod(P[:, 1], .95) < .05)))
    s.part('gab', lambda p: smax(np.abs(p[..., 0] - .55) * .74 + (p[..., 1] - 4.02) * .67, np.maximum(np.abs(p[..., 2] + .55) - .50, 3.05 - p[..., 1]), .01), 'f0c9b8')
    s.part('rf', lambda p: np.minimum(box(p, (-.02, 3.60, -.50), (.84, .055, .64), .025, rz(.835)), box(p, (1.12, 3.60, -.50), (.84, .055, .64), .025, rz(-.835))), '4f7f94', fn=tiles('2f4f6a', '86b4bd', .18, .14), flow=(0, 1, 0))
    s.part('tow', lambda p: cyl(p, (-.95, 1.95, -.35), .56, 1.95, .02), 'f3e4c6', hard=False, fn=lambda P, N, c: mixc(c, hx('d2b98e'), .55 * (np.mod(P[:, 1] + .1, .98) < .06))); s.part('tring', lambda p: tor(p, (-.95, 3.90, -.35), .56, .075), 'c98d4e', hard=False)
    s.part('cone', lambda p: lathe(p, (-.95, 3.92, -.35), [(0, 0), (.74, 0), (.70, .09), (.34, .86), (.05, 1.62), (0, 1.64)], .01), '4f7f94', hard=False, fn=tiles('2f4f6a', '86b4bd', .20, .16), flow=(0, 1, 0)); s.part('ball', lambda p: np.minimum(ellipsoid(p, (-.95, 5.62, -.35), (.075, .075, .075)), capsule(p, (-.95, 5.5, -.35), (-.95, 5.86, -.35), .018)), 'e2ab45', gloss=.7, hard=False)
    pane(s, .55, 3.36, .17, .22, -.045, 0)
    for i, (x, y) in enumerate(((.12, 2.30), (.98, 2.30), (.12, 1.35), (.98, 1.35))): pane(s, x, y, .20, .28, -.045, 10 + i, frame='fff3e2')
    for i, y in enumerate((3.15, 2.15, 1.20)): pane(s, -.95, y, .15, .27, .205, 20 + i)
    return down(s, 2.9)
@prop
def nook_roof_c():
    """A flat roof with a water tank, a washing line and an aerial, over green shutters."""
    s = Prop('nook_roof_c', .062, 1024, .8, .08, .8)
    s.part('body', lambda p: box(p, (0, 1.72, -.55), (1.35, 1.72, .52), .02), 'c98f78', fn=bricks('e2b094', .30, .12)); s.part('corn', lambda p: smin(box(p, (0, 3.42, -.50), (1.46, .075, .62), .02), box(p, (0, 3.29, -.52), (1.40, .05, .57), .02), .02), 'f1e2c4', flow=(1, 0, 0)); s.part('par', lambda p: np.maximum(box(p, (0, 3.60, -.55), (1.40, .14, .55), .02), -box(p, (0, 3.70, -.55), (1.28, .16, .43), .01)), 'e6d2b0', flow=(1, 0, 0))
    s.part('tank', lambda p: cyl(p, (.72, 4.46, -.60), .37, .36, .02), 'a8693f', hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('6b3f2a'), .75 * (np.mod(np.arctan2(P[:, 0] - .72, P[:, 2] + .6) * 4.2, 1) < .09)), hx('4a4f5c'), .9 * (np.abs(np.mod(P[:, 1] - .05, .30) - .15) < .022))); s.part('hat', lambda p: lathe(p, (.72, 4.80, -.60), [(0, 0), (.45, 0), (.44, .05), (0, .36)], .01), '5f7f78', hard=False)
    s.part('legs', lambda p: np.minimum.reduce([capsule(p, (.72 + a * .27, 3.60, -.60 + b * .22), (.72 + a * .24, 4.14, -.60 + b * .20), .032) for a in (-1, 1) for b in (-1, 1)]), '5d3420', fine=.03, hard=False)
    s.part('aer', lambda p: np.minimum.reduce([capsule(p, (-1.05, 3.6, -.6), (-1.05, 4.85, -.6), .022)] + [capsule(p, (-1.05 - w, y, -.6), (-1.05 + w, y, -.6), .016) for w, y in ((.30, 4.75), (.24, 4.60), (.18, 4.45))]), '4a4458', fine=.03, hard=False)
    for i, (x, y) in enumerate(((-.82, 2.55), (0, 2.55), (.82, 2.55), (-.82, 1.45), (0, 1.45), (.82, 1.45))):
        pane(s, x, y, .17, .31, -.028, i)
        for k in (-1, 1): s.loft(rrect(.075, .33, .01), bev(.018, .006), '5f8f7a', (x + k * .335, y, -.015), None, 'sh%d%d' % (i, k), fn=lambda P, N, c, *a: mixc(c, hx('2f5548'), .7 * (np.mod(P[:, 1], .075) < .018)))
    return down(s, 2.9)
IRON, WOODC = '35525a', 'c98d52'
@prop
def nook_rail():
    """1.6 of railing, feet at y = 0: a warm wooden hand rail on inked iron, with a small cat's head in the middle."""
    s = Prop('nook_rail', .030, 1024, .85, .045, .8)
    s.part('top', lambda p: box(p, (0, .985, 0), (.80, .032, .062), .020), WOODC, fn=wood(0), flow=(1, 0, 0), hard=False); s.loft(rrect(.80, .016, .006), bev(.016, .006), IRON, (0, .915, 0), None, 'r1'); s.loft(rrect(.80, .020, .006), bev(.018, .006), IRON, (0, .115, 0), None, 'r2')
    for i in range(8):
        x = -.70 + i * .20
        if i in (3, 4): s.sheet(tube([(x, .13, 0), (x, .30, 0)], .013, 8), .005, IRON, 'b%d' % i, wrap=True); s.sheet(tube([(x, .74, 0), (x, .91, 0)], .013, 8), .005, IRON, 'c%d' % i, wrap=True); continue
        s.sheet(tube([(x, .13, 0), (x, .5, 0), (x, .91, 0)], .013, 8), .005, IRON, 'b%d' % i, wrap=True); s.part('k%d' % i, lambda p, x=x: ellipsoid(p, (x, .52, 0), (.030, .042, .030)), 'd9a43a', gloss=.7, fine=.014, hard=False)
    t = np.linspace(0, 2 * math.pi, 45); s.sheet(tube(np.stack([.185 * np.cos(t), .52 + .185 * np.sin(t), 0 * t], 1), .013, 8), .005, IRON, 'ring', wrap=True)
    for x in (-.10, .10): s.sheet(tube([(x, .30, 0), (x * .96, .37, 0)], .013, 8), .005, IRON, 'u%d' % (x > 0), wrap=True); s.sheet(tube([(x, .74, 0), (x * .96, .67, 0)], .013, 8), .005, IRON, 'o%d' % (x > 0), wrap=True)
    head = [(.105 * math.cos(a), -.012 + .085 * math.sin(a)) for a in np.linspace(math.radians(-205), math.radians(25), 26)] + [(.092, .115), (.045, .068), (-.045, .068), (-.092, .115)]; s.loft(head, bev(.014, .005), IRON, (0, .515, 0), None, 'cat', fn=lambda P, N, c, *a: mixc(c, hx('f2d9a0'), ss(.017, .012, np.hypot((np.abs(P[:, 0]) - .042) * 1.1, P[:, 1] - .005)) * (N[:, 2] > .5)))
    for x in (-.80, .80): s.part('f%d' % (x > 0), lambda p, x=x: np.minimum(box(p, (x * .985, .47, 0), (.020, .47, .020), .006), box(p, (x * .975, .02, 0), (.045, .02, .05), .010)), IRON, hard=False)
    return s
def ivy(s, line, n, seed, L=.105, face=(0, 0, 1)):
    """Leaves up a stalk, big ones low, every one its own green; a few small white flowers."""
    r = np.random.RandomState(seed); Q = np.array(line); s.sheet(tube(Q, .010, 6), .004, '6b5a34', 'vine%d' % seed, wrap=True)
    for i in range(n):
        k = (i + .5) / n * (len(Q) - 1); j = int(k); at = Q[j] + (Q[min(j + 1, len(Q) - 1)] - Q[j]) * (k - j); a = r.uniform(-1, 1); d = V3(math.cos(i * 2.4) * .9, -.25 + .5 * a, .55); d /= np.linalg.norm(d); l = L * r.uniform(.75, 1.2) * (1.1 - .35 * i / n)
        s.sheet(leaf(at + V3(0, 0, .012), d, V3(*face), l, l * .62, curl=.3, fold=.25), .005, ['5f9a57', '7cb562', '4a8452', '92c46c'][r.randint(4)], 'lf%d_%d' % (seed, i))
        if i % 9 == 4: s.part('fl%d_%d' % (seed, i), lambda p, q=at + d * l * .8 + V3(0, .02, .03): np.minimum.reduce([ellipsoid(p, tuple(q + V3(.024 * math.cos(t), .024 * math.sin(t), 0)), (.019, .019, .010)) for t in np.arange(5) * 1.257]), 'fff4ea', fine=.010, hard=False)
@prop
def nook_post():
    """Painted corner post, 4.2 high, with ivy round it."""
    s = Prop('nook_post', .034, 1024, .85, .05, .8); c = 'f3e6cc'
    s.part('post', lambda p: box(p, (0, 2.10, 0), (.068, 2.10, .068), .012), c, fn=wood(1, 'b79a72'), flow=(0, 1, 0)); s.part('base', lambda p: smin(box(p, (0, .14, 0), (.098, .14, .098), .015), box(p, (0, .31, 0), (.082, .025, .082), .010), .01), c, flow=(1, 0, 0)); s.part('cap', lambda p: smin(box(p, (0, 4.04, 0), (.105, .045, .105), .012), box(p, (0, 3.93, 0), (.085, .025, .085), .010), .01), c, flow=(1, 0, 0))
    t = np.linspace(0, 1, 60); ivy(s, np.stack([.085 * np.sin(t * 15 + .6), .06 + 3.1 * t, .075 + .012 * np.cos(t * 15)], 1), 58, 3); return down(s, 2.1)
@prop
def nook_beam():
    """What the fairy lights and hanging pots are hooked to: a painted beam with rafter ends. 5.1 wide, its underside at y = 0."""
    s = Prop('nook_beam', .036, 1024, .85, .055, .8); c = 'f3e6cc'
    s.part('beam', lambda p: box(p, (0, .10, 0), (2.56, .095, .070), .012), c, fn=wood(0, 'b79a72'), flow=(1, 0, 0))
    for i in range(6): x = -2.25 + i * .90; s.part('raf%d' % i, lambda p, x=x: smax(box(p, (x, .285, .16), (.045, .085, .46), .010), (p[..., 2] - .50) * .75 - (p[..., 1] - .25) * .66, .01), 'e8d6b4', fn=wood(2, 'b79a72'), flow=(0, 0, 1))
    t = np.linspace(0, 1, 40); ivy(s, np.stack([-2.45 + 2.0 * t, .19 + .035 * np.sin(t * 17), .085 + .01 * np.cos(t * 11)], 1), 46, 5); ivy(s, np.stack([2.45 - 1.05 * t, .19 + .035 * np.sin(t * 12), .085 + .01 * np.cos(t * 11)], 1), 24, 8); return s
# ================================================================== the den
@prop
def den_panel():
    """2.5 of dark wood panelling, 1.42 high, back at z = 0."""
    s = Prop('den_panel', .034, 1024, .8, .05, .8); w = '9a6238'; g = wood(1, '5d3420'); gx = wood(0, '5d3420')
    s.part('board', lambda p: box(p, (0, .70, .006), (1.25, .69, .012), .002), 'a86d40', fn=lambda P, N, c: mixc(g(P, N, c), INK, .55 * ss(.006, .003, np.abs(np.mod(P[:, 0] + .104, .208) - .104))), flow=(0, 1, 0))
    for y, h in ((.22, .055), (.96, .040), (1.27, .050)): s.part('r%d' % (y * 100), lambda p, y=y, h=h: box(p, (0, y, .020), (1.25, h, .020), .008), w, fn=gx, flow=(1, 0, 0))
    for i in range(5): x = -1.0 + i * .5; s.part('s%d' % i, lambda p, x=x: box(p, (x, .74, .013), (.046, .55, .016), .006), w, fn=g, flow=(0, 1, 0))
    for i in range(6):                                              # raised middles
        x = -1.25 + i * .5; x0, x1 = max(x - .15, -1.25), min(x + .15, 1.25)
        s.part('u%d' % i, lambda p, x0=x0, x1=x1: box(p, ((x0 + x1) / 2, 1.115, .016), ((x1 - x0) / 2, .058, .014), .008), 'b47a48', fn=gx, flow=(1, 0, 0))
        for y, h, q in ((.59, .23, 1),): s.loft(rrect((x1 - x0) / 2, h, .006) + np.array([0, 0]), [(0, 0), (0, .010), (-.030 * q, .022), (-.034 * q, .022)], 'b47a48', ((x0 + x1) / 2, y, .016), None, 'm%d%d' % (i, y * 100), fn=lambda P, N, c, *a: g(P, N, c))
    s.part('skirt', lambda p: smin(box(p, (0, .085, .024), (1.25, .085, .024), .006), box(p, (0, .175, .017), (1.25, .012, .017), .006), .006), '7d4a2b', fn=gx, flow=(1, 0, 0)); s.part('cap', lambda p: smin(box(p, (0, 1.345, .034), (1.25, .026, .034), .010), box(p, (0, 1.385, .046), (1.25, .018, .046), .010), .008), 'b47a48', fn=gx, flow=(1, 0, 0)); return s
@prop
def den_window():
    """The den's wide window: hole 1.90 x 1.20, stained wood, six panes. Same origin as the first room's window."""
    s = Prop('den_window', .040, 1024, .7, .06, .75); w, h = .95, .60; c = 'a86d40'; vt = lambda P, N: np.where(np.abs(P[:, :1]) > w - .06, [[0, 1., 0]], [[1., 0, 0]]); f = lambda P, N, q: np.where(np.abs(P[:, :1]) > w - .02, wood(1, '5d3420')(P, N, q), wood(0, '5d3420')(P, N, q))
    s.part('jamb', lambda p: np.maximum(box(p, (0, 0, -.12), (w + .02, h + .02, .115), .01), -box(p, (0, 0, -.12), (w - .055, h - .055, .4), .02)), '8f5a33', flow=vt)
    s.part('case', lambda p: np.maximum(box(p, (0, .01, .030), (w + .115, h + .105, .040), .018), -box(p, (0, 0, 0), (w - .012, h - .012, .4), .015)), c, flow=vt, fn=f)
    s.part('head', lambda p: smin(box(p, (0, h + .135, .05), (w + .18, .045, .070), .02), box(p, (0, h + .190, .06), (w + .22, .020, .095), .012), .01), 'b47a48', flow=(1, 0, 0), fn=wood(0, '5d3420'))
    s.part('sill', lambda p: box(p, (0, -h - .035, .095), (w + .20, .038, .150), .018), 'b47a48', flow=(1, 0, 0), fn=wood(0, '5d3420')); s.part('apron', lambda p: box(p, (0, -h - .115, .030), (w + .12, .045, .026), .012), c, flow=(1, 0, 0), fn=wood(0, '5d3420'))
    s.part('bars', lambda p: np.minimum(np.minimum(box(p, (-.30, 0, -.13), (.024, h, .030), .010), box(p, (.30, 0, -.13), (.024, h, .030), .010)), box(p, (0, .12, -.13), (w, .022, .026), .010)), c, flow=vt)
    s.part('latch', lambda p: smin(capsule(p, (.30, -.20, -.09), (.30, -.12, -.085), .014), ellipsoid(p, (.30, -.215, -.085), (.024, .024, .02)), .01), 'd9a43a', gloss=.9); return s
