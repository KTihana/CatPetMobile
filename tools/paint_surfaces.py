"""Floors and walls as seamless painted tiles. python tools/paint_surfaces.py floor_wood wall_paint ... | all
Each tile covers `size` metres of room."""
import sys, json, numpy as np; sys.path.insert(0, 'tools/blender')
from PIL import Image
from paint import hx, ss, INK, jitter
from scipy.spatial import cKDTree
T = 1024
class Tile:
    def __init__(s, size, base):
        s.size = size; g = (np.arange(T) + .5) / T * size; s.x, s.y = np.meshgrid(g, g); s.col = np.tile(hx(base), (T, T, 1)); s.px = size / T
    def put(s, m, c): c = hx(c) if isinstance(c, str) else c; s.col += (c - s.col) * np.clip(m, 0, 1)[..., None]
    def dabs(s, step, ang, long=2.6, op=.5, hue=4, val=.05, seed=1, layers=2):
        """Wrapping gouache strokes."""
        rng = np.random.default_rng(seed); X = np.stack([s.x.ravel(), s.y.ravel()], 1); C = s.col.reshape(-1, 3); src = C.copy()
        for l in range(layers):
            r = step * (1 - .3 * l); n = int((s.size / r) ** 2 * 1.6); c = rng.random((n, 2)) * s.size; a = ang + rng.normal(0, .12, n); ij = (c / s.px).astype(int) % T; dc = jitter(src[ij[:, 1] * T + ij[:, 0]], hue, val, rng); _, j = cKDTree(c, boxsize=s.size).query(X, k=6, workers=2); j = np.sort(j, 1)
            for q in range(6):
                e = j[:, q]; d = X - c[e]; d -= np.round(d / s.size) * s.size; ca, sa = np.cos(a[e]), np.sin(a[e]); u = (d[:, 0] * ca + d[:, 1] * sa) / (r * long * .5); w = (-d[:, 0] * sa + d[:, 1] * ca) / (r * .5) / (1 - .4 * np.clip(u, -1, 1)); same = np.abs(src[e * 0 + ij[e, 1] * T + ij[e, 0]] - src).sum(1) < .10; m = ss(1, .7, np.sqrt(u * u + w * w)) * op * same; C = C + (dc[e] - C) * m[:, None]
        s.col = C.reshape(T, T, 3)
    def ink(s, d, w, op=.9): s.put(ss(w + s.px, w, d + .0) * op, INK)
    def save(s, id): Image.fromarray((np.clip(s.col, 0, 1) * 255 + .5).astype(np.uint8)).save(f'assets/models/tile_{id}.png'); p = 'assets/models/tiles.json'; import os; L = json.load(open(p)) if os.path.exists(p) else {}; L[id] = s.size; json.dump(L, open(p, 'w')); print('tile', id)
def per(x, size, k, ph=0): return np.sin(x / size * 2 * np.pi * k + ph)
def planks(id, cols, dark, size=2.0, rows=10, seed=2):
    s = Tile(size, cols[0]); rng = np.random.default_rng(seed); h = size / rows; r = np.floor(s.y / h).astype(int); wob = .0022 * per(s.x, size, 7, r) + .0013 * per(s.x, size, 23, r * 2.1); fy = (s.y / h - r) * h + wob; ends = [np.sort((rng.random() + np.array([0, .47 + .1 * rng.random()])) % 1) * size for _ in range(rows)]; gapx = np.full((T, T), 9.)
    for i in range(rows):
        m = r == i; k = np.zeros((T, T), int)
        for e in ends[i]: k += s.x > e; d = np.abs(s.x - e); gapx = np.where(m, np.minimum(gapx, np.minimum(d, size - d)), gapx)
        for q in range(3): c = hx(cols[rng.integers(len(cols))]); s.put(m & (k % 2 == q % 2) & (q < 2), c * (1 + rng.normal(0, .035)))
    s.dabs(.055, 0, 5, .55, seed=seed); g = np.zeros((T, T))
    for i in range(rows):
        m = r == i; y0 = fy - h / 2; a = rng.random(4) * 6; g = np.where(m, np.sin((y0 + .012 * per(s.x, size, 2, a[0]) + .006 * per(s.x, size, 5, a[1])) * 210) * (per(s.x, size, 3, a[2]) * .5 + .5), g)
        kx, ky = rng.random() * size, (i + .35 + .3 * rng.random()) * h
        if i % 3 == 0: dx = np.abs(s.x - kx); dx = np.minimum(dx, size - dx); d = np.hypot(dx * .55, s.y - ky); s.put(ss(.020, .012, d) * .6, dark); s.ink(np.abs(d - .021) - .0002, .0014, .7); s.ink(np.abs(d - .031) - .0002, .0010, .35)
    s.put(ss(.80, .97, g) * .42, dark); edge = np.minimum(fy, h - fy); s.put(ss(.020, .004, edge) * .30, hx(dark)); s.ink(edge, .0030 + .0012 * per(s.x, size, 11, 1)); s.ink(np.where(edge > .004, gapx, 9), .0028)
    for i in range(rows):
        for e in ends[i]:
            for sx in (-.028, .028):
                for fyy in (.25, .75): dx = np.abs(s.x - e - sx); dx = np.minimum(dx, size - dx); s.ink(np.hypot(dx, s.y - (i + fyy) * h) - .0035, .0012, .85)
    s.save(id)
def plaster(id, base, dado, trim, motif=None, size=2.0):
    s = Tile(size, base)
    if motif: motif(s)
    s.dabs(.085, 1.35, 2.4, .42, 4, .028, 3); s.save(id)
def sprigs(c1, c2, stem):
    def g(s):
        n = 6; q = s.size / n
        for i in range(n):
            for j in range(n):
                cx, cy = (i + .5 * (j % 2) + .25) * q, (j + .5) * q; dx = (s.x - cx + s.size / 2) % s.size - s.size / 2; dy = (s.y - cy + s.size / 2) % s.size - s.size / 2; f = 1 if (i + j) % 2 else -1; X = dx * f; s.put(ss(.006, .003, np.abs(X - .10 * dy * np.sin(dy * 20)) + 9 * (np.abs(dy - .035) > .055)), stem)
                for a, yy in ((.9, .04), (-.9, .065)): u = X * np.cos(a) + (dy - yy) * np.sin(a) - .026 * np.sign(a); w = -X * np.sin(a) + (dy - yy) * np.cos(a); s.put(ss(1.05, .9, np.hypot(u / .026, w / .010)), stem)
                an = np.arctan2(dy + .028, X); rr = np.hypot(X, dy + .028); s.put(ss(1.04, .94, rr / (.030 + .010 * np.cos(an * 5))), c1 if (i * 2 + j) % 3 else c2); s.put(ss(.011, .008, rr), 'f3c567')
    return g
# ------------------------------------------------------------------ helpers for repeats
def cell(s, nx, ny, brick=0.0, ox=0, oy=0):
    """Repeat an nx x ny grid: local x, y (metres, y up on the wall is -y in the picture), cell numbers."""
    w, h = s.size / nx, s.size / ny; y = (s.y + oy) / h; j = np.floor(y); x = (s.x + ox) / w + brick * (j % 2); i = np.floor(x); return (x - i - .5) * w, -(y - j - .5) * h, (i % nx).astype(int), (j % ny).astype(int)
def rnd(i, j, k=0): return np.mod(np.sin(i * 12.9898 + j * 78.233 + k * 37.7) * 43758.5453, 1)
def star(u, v, r, n=5, k=.42, rot=0): an = np.arctan2(u, v) + rot; m = np.pi / n; q = np.abs(np.mod(an, 2 * m) - m) / m; return np.hypot(u, v) - r * (k + (1 - k) * q ** 1.6)
def heart(u, v, r): x, y = np.abs(u) / r, v / r + .10; return np.where(y > .0, np.hypot(x - .44, y - .22) - .50, (x * .80 + -y * .62) - .72 + .0) * r * .8
def edge(s, d, c, w=.0032, op=.9): s.put(ss(s.px, -s.px, d), c); s.ink(np.abs(d) - w * .5, w * .5, op)          # flat shape with a pen line round it
def wall(id, base, motif, size=2.0, step=.085, val=.028, op=.42, after=None):
    s = Tile(size, base); motif(s); s.dabs(step, 1.35, 2.4, op, 4, val, 3)
    if after: after(s)
    s.save(id)
def stripes(s):
    u, v, i, j = cell(s, 6, 1); wob = .003 * per(s.y, s.size, 5, i); s.put(np.abs(u + wob) < .083, 'f4b9b0'); s.put(ss(.0045, .002, np.abs(np.abs(u + wob) - .098)), 'e08a86')
    q = np.abs(u) > .083 + .02; uu, vv, a, b = cell(s, 6, 9, 0, s.size / 12, 0); s.put(ss(.0, -.002, heart(uu, vv, .024)), 'e79a92')
def stripes_ink(s): u, v, i, j = cell(s, 6, 1); wob = .003 * per(s.y, s.size, 5, i); s.ink(np.abs(np.abs(u + wob) - .083) - .0, .0010, .45)
def hearts(s):
    u, v, i, j = cell(s, 7, 8, .5); k = rnd(i, j) - .5; a = k * .5; x, y = u * np.cos(a) - v * np.sin(a), u * np.sin(a) + v * np.cos(a); big = (i + j) % 3 == 0; r = np.where(big, .070, .046); d = heart(x, y, r); s.put(ss(.012, 0, d) * .5, 'fff1ea'); 
    for c, m in (('e9788a', big), ('f7c3c4', ~big)): s.put((d < 0) & m, c)
    s.put(ss(1.1, .8, np.hypot((x + r * .42) / (r * .16), (y - r * .28) / (r * .10))), 'fffaf4'); s.ink(np.abs(d + .001), .0015, .85)
    u, v, i, j = cell(s, 7, 8, .5, s.size / 14); s.put(ss(.0085, .006, np.hypot(u, v)), 'e9a39c')
def night(s):
    s.put(.5 + .5 * per(s.y, s.size, 1) * per(s.x, s.size, 1, 1), '34305f')
    u, v, i, j = cell(s, 5, 5, .5); t = rnd(i, j, 3); r = .035 + .030 * rnd(i, j, 1); du, dv = (rnd(i, j, 4) - .5) * .10, (rnd(i, j, 5) - .5) * .10; x, y = u - du, v - dv
    m1 = t < .55; d = star(x, y, r, 5, .45); s.put(ss(s.px, -s.px, d) * m1, 'f3cf7a'); s.ink(np.where(m1, np.abs(d), 9), .0016, .9); d = star(x, y, r * 1.1, 4, .24); m2 = (t >= .55) & (t < .85); s.put(ss(s.px, -s.px, d) * m2, 'f4ead0'); s.ink(np.where(m2, np.abs(d), 9), .0013, .8)
    m3 = t >= .85; d = np.maximum(np.hypot(x, y) - .058, .050 - np.hypot(x - .026, y - .014)); s.put(ss(s.px, -s.px, d) * m3, 'f3cf7a'); s.ink(np.where(m3, np.abs(d), 9), .0017, .9)
    u, v, i, j = cell(s, 23, 23, .5); s.put(ss(.0055, .003, np.hypot(u + (rnd(i, j) - .5) * .06, v + (rnd(i, j, 2) - .5) * .06)) * (rnd(i, j, 7) > .62), 'c9c4ea')
def lilac(s):
    u, v, i, j = cell(s, 5, 6, .5); f = np.where((i + j) % 2, 1, -1); x = u * f
    d = np.minimum(np.minimum(np.hypot(x, (v + .012) * 1.25) - .050, np.hypot(x - .055, (v + .022) * 1.25) - .036), np.hypot(x + .055, (v + .022) * 1.25) - .034); d = np.maximum(d, -(v + .048)); edge(s, d, 'f6f0fb', .0028, .75); s.put((d < -.004) * (v < -.026) * .8, 'd9cdf0')
    u, v, i, j = cell(s, 5, 6, .5, s.size / 10); d = star(u, v, .030, 4, .26); edge(s, d, 'fff0b8', .0020, .7)
def brick(s):
    u, v, i, j = cell(s, 5, 14, .5); w, h = s.size / 10, s.size / 28; wob = .0025 * per(s.x, s.size, 17, j) + .002 * per(s.y, s.size, 23, i); d = np.maximum(np.abs(u) - w + .008, np.abs(v) - h + .008) + wob; T_ = rnd(i, j)[..., None]; c = np.where(T_ < .3, hx('b5593f'), np.where(T_ < .62, hx('c96a48'), np.where(T_ < .86, hx('a94c3b'), hx('d98a5f')))); s.put(d < 0, c); s.put((d < -.003) * (v > h - .022) * .35, 'f0b48c')
    s.dabs(.045, 0, 2.2, .5, 5, .06, 4); s.ink(np.abs(d + .001), .0016, .85)
    a = per(s.x, s.size, 31, v * 90) * per(s.y, s.size, 37, u * 60); s.ink(np.where((d < -.012) & (rnd(i, j, 5) > .55) & (a > .93), 0, 9), .001, .5)
def holo(s):
    k = .5 + .5 * np.sin((s.x + s.y) / s.size * 2 * np.pi); q = .5 + .5 * np.sin((s.x * 2 - s.y) / s.size * 2 * np.pi + 1); s.put(k, 'd3dcff'); s.put(ss(.5, 1, q) * .8, 'ffd0ec')
    u, v, i, j = cell(s, 10, 10); g = np.minimum(.1 - np.abs(u), .1 - np.abs(v)); s.put(ss(.0055, .003, g), 'a48bf0'); s.put(ss(.0020, .0008, g), 'fbf9ff')
    u, v, i, j = cell(s, 5, 5, .5); m = rnd(i, j, 2) > .35; x, y = u, v; d = np.where(m, star(x, y, .072, 4, .22), 9); s.put(ss(.020, 0, d) * .6, 'ffffff'); edge(s, d, 'f7f5ff', .0030, .9); s.put((d < -.002) * (x > y * .5) * .75, 'a9c3ff')
def damask(s):
    n, m = 4, 3; u, v, i, j = cell(s, n, m, .5); w, h = s.size / n, s.size / m; V = v / h; U = u / w
    og = np.abs(np.abs(U) - .25 * (1 + np.cos(V * 2 * np.pi))) * w; s.put(ss(.013, .011, og), '55305a'); s.put(ss(.0030, .0015, og), 'b98a4a'); 
    x, y = np.abs(u), v
    for a, r, q, yy in ((0, .085, .030, .055), (.75, .075, .026, .02), (1.45, .070, .022, -.02), (2.3, .055, .018, -.05)): e = (x * np.sin(a) + (y - yy) * np.cos(a)); f = (x * np.cos(a) - (y - yy) * np.sin(a)); d = (np.hypot((e - r * .95) / r, f / q) - 1) * q; edge(s, d, '6d3a66', .0024, .8); s.put((d < -.004) * (np.abs(f) < .0022) * .8, 'b98a4a')
    d = np.hypot(x, (y - .035) * .8) - .024; edge(s, d, 'b98a4a', .0026, .9); d = heart(u, -(y + .125), .036); edge(s, d, '8d2a42', .0024, .9)
def concrete_bits(s, dark): 
    a = per(s.x, s.size, 2, per(s.y, s.size, 1) * 2) * per(s.y, s.size, 3, per(s.x, s.size, 2)); s.put(ss(.2, .9, a) * .35, dark); u, v, i, j = cell(s, 37, 37, .5); s.ink(np.where(rnd(i, j, 3) > .72, np.hypot(u + (rnd(i, j) - .5) * .03, v + (rnd(i, j, 2) - .5) * .03), 9) - .001, .0016 , .55)
def street(s):
    concrete_bits(s, 'a89f98'); C = ['e2683c', '3f8f9a', 'f2b93c', 'c8503f', '5c7f5a']
    def tor_(cx, cy): return (s.x - cx + s.size / 2) % s.size - s.size / 2, -((s.y - cy + s.size / 2) % s.size - s.size / 2)
    def blob(cx, cy, r, c, seed):
        x, y = tor_(cx, cy); an = np.arctan2(y, x); d = np.hypot(x, y) - r * (1 + .10 * np.sin(an * 3 + seed) + .06 * np.sin(an * 7 + seed * 2)); s.put(ss(.006, -.006, d), c); r_ = np.random.default_rng(seed)
        for q in range(4): xx = r_.uniform(-.7, .7) * r; L = r_.uniform(.10, .26); s.put(ss(.006, .004, np.abs(x - xx)) * (y < -r * .5) * (y > -r * .75 - L), c); s.put(ss(.011, .008, np.hypot(x - xx, y + r * .75 + L)), c)
        for q in range(26): a, k = r_.uniform(0, 6.3), r * r_.uniform(1.15, 1.6); s.put(ss(.009, .005, np.hypot(x - k * np.cos(a), y - k * np.sin(a)) / r_.uniform(.5, 1.3)), c)
    blob(.45, .50, .26, C[1], 3); blob(1.45, 1.30, .28, C[0], 5); blob(1.50, .30, .17, C[2], 8); blob(.45, 1.55, .19, C[3], 9)
    x, y = tor_(.45, .50); d = np.hypot(x * .92, y) - .150                                                               # a cat face in marker
    for sx in (1, -1): d = np.minimum(d, np.maximum(np.abs(x - sx * .088) * 2.4 - (.235 - y), .06 - y))
    s.put(ss(.016, .010, d), 'fbf5e6'); s.put(ss(.004, 0, d), 'f2b93c'); s.ink(np.abs(d) - .001, .0050); 
    for sx in (1, -1): s.ink(np.minimum(np.abs(x - sx * .062 - (y - .02)), np.abs(x - sx * .062 + (y - .02))) + 9 * (np.hypot(x - sx * .062, y - .02) > .032) - .001, .0052)
    s.ink(np.abs(np.hypot(np.abs(x) - .028, y + .045) - .028) + 9 * (y > -.045), .0052)
    x, y = tor_(1.45, 1.30); d = star(x, y, .20, 5, .46); s.put(ss(.020, .014, d), 'fbf5e6'); s.put(ss(.004, 0, d), 'f2b93c'); s.ink(np.abs(d) - .001, .0050); s.put((d < -.03) * (np.mod((x + y) / .035, 1) < .4), 'f6d06c')
    x, y = tor_(1.50, .30)
    for k in range(3): p = np.abs(y - (.055 - k * .055) - .030 * np.abs(np.mod(x / .09, 1) * 2 - 1)) + 9 * (np.abs(x) > .20); s.ink(p - .004, .0050)
    x, y = tor_(.45, 1.55); d = np.maximum(np.abs(np.abs(x) - .0), 0); a = np.minimum(np.abs(x - y), np.abs(x + y)) + 9 * (np.maximum(np.abs(x), np.abs(y)) > .085); s.put(ss(.026, .020, a), 'fbf5e6'); s.ink(a - .009, .0050)
    for cx, cy, c in ((1.0, .85, C[2]), (.95, 1.85, C[1]), (1.92, .85, C[3]), (.02, 1.02, C[0])):
        x, y = tor_(cx, cy); t = np.mod(x / .05, 1); p = np.abs(y - .022 * np.sin(x * 42) - .012 * np.sin(x * 95)) + 9 * (np.abs(x) > .15); s.put(ss(.013, .010, p), c); s.ink(np.abs(p - .0125) + 0, .0014, .5)
def checks(id, c1, c2, n, size=2.0, gloss=False, seam=.0026, vals=.03):
    s = Tile(size, c1); u, v, i, j = cell(s, n, n); s.put((i + j) % 2 == 1, c2); t = (rnd(i, j, 4) - .5)[..., None] * vals; s.col = s.col * (1 + t); h = size / n / 2; e = h - np.maximum(np.abs(u), np.abs(v)); s.put(ss(.020, .002, e) * .22, hx(c2) * .7); s.dabs(.060, .5, 2.4, .5, 4, .035, 6)
    if gloss: s.put((np.abs(u + v * 1.0 + h * .55) < .020) * (e > .018) * .75 + (np.abs(u + v + h * .82) < .006) * (e > .018) * .6, 'ffffff')
    s.put(ss(.016, .014, e) * ss(.010, .012, e) * .25, 'ffffff'); s.ink(e + .0012 * per(s.x + s.y, size, 21), seam); s.save(id)
def carpet(s):
    u, v, i, j = cell(s, 44, 44, .5); a = rnd(i, j) * 3.1; x = u * np.cos(a) - v * np.sin(a); y = u * np.sin(a) + v * np.cos(a); t = rnd(i, j, 2); s.put(ss(.8, .5, np.hypot(x / .010, y / .026)) * (t > .45), 'c9b2ea'); s.put(ss(.8, .5, np.hypot(x / .010, y / .026)) * (t < .22), '9a7fc6')
    u, v, i, j = cell(s, 4, 4, .5); d = star(u, v, .055, 5, .5); s.put(ss(.004, -.004, d), 'efe4fb'); s.ink(np.abs(d) - .0, .0016, .45)
def stone(s):
    c = np.random.default_rng(12).random((46, 2)) * s.size; X = np.stack([s.x.ravel(), s.y.ravel()], 1); dd, jj = cKDTree(c, boxsize=s.size).query(X, k=2); d = c[jj[:, 1]] - c[jj[:, 0]]; d -= np.round(d / s.size) * s.size; m = X - c[jj[:, 0]]; m -= np.round(m / s.size) * s.size; e = ((d / 2 - m) * d).sum(1) / np.linalg.norm(d, axis=1); e = e.reshape(T, T); i = jj[:, 0].reshape(T, T); pal = np.array([hx(k) for k in ('7d7a8c', '8b889a', '6f6c80', '948d98', '75788f')]); s.col = pal[i % 5] * (1 + (rnd(i, i) - .5)[..., None] * .10); s.put(ss(.045, .012, e) * .35, '4a4660'); s.dabs(.060, .4, 2.2, .5, 5, .05, 7); s.put(ss(.010, .006, np.abs(e - .026)) * (np.sin(i * 7. + s.x * 9) > .1) * .35, 'c4c2d4'); e = e + .0025 * per(s.x, s.size, 19) * per(s.y, s.size, 17); s.put(ss(.013, .009, e), '3a3550'); s.ink(np.abs(e - .013), .0022, .9)
def concrete(s):
    concrete_bits(s, '8f918f'); u, v, i, j = cell(s, 2, 2); e = .5 - np.maximum(np.abs(u), np.abs(v)); s.dabs(.10, .3, 3, .4, 3, .03, 8); s.ink(e - .0, .0050); s.put(ss(.012, .008, np.abs(e - .012)) * .4, 'd5d5cf')
    r = np.random.default_rng(4)
    for k in range(9): cx, cy, a, L = r.random() * 2, r.random() * 2, r.uniform(-.5, .5), r.uniform(.15, .45); x, y = (s.x - cx + 1) % 2 - 1, (s.y - cy + 1) % 2 - 1; p, q = x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a); s.put(ss(.004, .001, np.abs(q + .02 * np.sin(p * 6))) * (np.abs(p) < L) * .6, 'e2e2dc')
    cr = np.abs((s.y - 1.42) + .05 * per(s.x, 2, 3) + .025 * per(s.x, 2, 8, 1) + .010 * per(s.x, 2, 21, 2)) + 9 * ((s.x < .3) | (s.x > 1.15)); s.ink(cr, .0026, .9)
    x, y = s.x - .5, -(s.y - .5); d = np.abs(star(x, y, .20, 5, .46)); s.put(ss(.012, .007, d) * (rnd(np.floor(s.x * 90), np.floor(s.y * 90)) > .25), 'f2b93c')
SET = dict(floor_wood=lambda: planks('floor_wood', ['d9a066', 'cf9459', 'e0ab74', 'c98b52'], '7a4526'), wall_paint=lambda: plaster('wall_paint', 'f3e4cb', 0, 0, sprigs('e09a88', '9fb6a0', '93a784')),
    floor_dark=lambda: planks('floor_dark', ['6b4433', '5f3b2d', '75503b', '573527'], '2b1a1c', seed=5), wall_stripe=lambda: wall('wall_stripe', 'fbeadb', stripes, after=stripes_ink), wall_heart=lambda: wall('wall_heart', 'fbd9d4', hearts), wall_night=lambda: wall('wall_night', '252547', night), wall_lilac=lambda: wall('wall_lilac', 'd6c6ee', lilac), wall_brick=lambda: wall('wall_brick', 'd9c3ab', brick, op=.12), wall_holo=lambda: wall('wall_holo', 'e6d8ff', holo, op=.25), wall_damask=lambda: wall('wall_damask', '3b2344', damask, op=.3), wall_street=lambda: wall('wall_street', 'cfc6bb', street, op=.25),
    floor_check=lambda: checks('floor_check', 'fdf1e6', 'f2b4b4', 8), floor_tile=lambda: checks('floor_tile', 'f7f6ff', '4b4a78', 8, gloss=True), floor_carpet=lambda: wall('floor_carpet', 'b59ad8', carpet, op=.2), floor_stone=lambda: wall('floor_stone', '7d7a8c', stone, op=.1), floor_concrete=lambda: wall('floor_concrete', 'b9bab5', concrete, op=.12))
if __name__ == '__main__':
    for i in (list(SET) if sys.argv[1:] == ['all'] else sys.argv[1:]): SET[i]()
