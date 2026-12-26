"""Floors and walls as seamless painted tiles. python tools/paint_surfaces.py floor_wood wall_paint ... | all
Each tile covers `size` metres of room."""
import sys, json, numpy as np; sys.path.insert(0, 'tools/blender')
from PIL import Image
from paint import hx, ss, INK, jitter
from scipy.spatial import cKDTree
T = 1024
class Tile:
    def __init__(s, size, base):
        s.size = size; g = ((np.arange(T) + .5) / T * size).astype(np.float32); s.x, s.y = np.meshgrid(g, g); s.col = np.tile(hx(base).astype(np.float32), (T, T, 1)); s.px = size / T
    def put(s, m, c): c = hx(c) if isinstance(c, str) else c; s.col += (c - s.col) * np.clip(m, 0, 1)[..., None]
    def dabs(s, step, ang, long=2.6, op=.5, hue=4, val=.05, seed=1, layers=2):
        """Wrapping gouache strokes."""
        rng = np.random.default_rng(seed); src = s.col.reshape(-1, 3).astype(np.float32); out = src.copy()
        for l in range(layers):
            r = step * (1 - .3 * l); n = int((s.size / r) ** 2 * 1.6); c = rng.random((n, 2)) * s.size; a = (ang + rng.normal(0, .12, n)).astype(np.float32); ij = (c / s.px).astype(int) % T; own = src[ij[:, 1] * T + ij[:, 0]]; dc = jitter(own, hue, val, rng).astype(np.float32); K = cKDTree(c, boxsize=s.size); c = c.astype(np.float32)
            for y0 in range(0, T, 64):                                # in strips, to stay small in memory
                k = slice(y0 * T, min(y0 + 64, T) * T); X = np.stack([s.x.ravel()[k], s.y.ravel()[k]], 1); _, j = K.query(X, k=6); j = np.sort(j, 1); C, S0 = out[k], src[k]
                for q in range(6): e = j[:, q]; d = X - c[e]; d -= np.round(d / s.size) * s.size; ca, sa = np.cos(a[e]), np.sin(a[e]); u = (d[:, 0] * ca + d[:, 1] * sa) / (r * long * .5); w = (-d[:, 0] * sa + d[:, 1] * ca) / (r * .5) / (1 - .4 * np.clip(u, -1, 1)); same = np.abs(own[e] - S0).sum(1) < .10; m = ss(1, .7, np.sqrt(u * u + w * w)) * op * same; C = C + (dc[e] - C) * m[:, None]
                out[k] = C
        s.col = out.reshape(T, T, 3)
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
# ------------------------------------------------------------------ v3 papers. Motifs are drawn with the icons' ink (tools/ink_icon.py) and stamped round the tile without a seam
sys.path.insert(0, 'tools')
def motif(f, w=1.0, h=1.0, S=700, line=1.0, outer=.8):
    from ink_icon import Pic
    p = Pic(w, h, S=S, outer=outer, line=line); f(p); return p.art()
def stamp(s, im, w, at, op=1.0, flip=False):
    """im: RGBA drawing, w: its width in metres, at: (x, y) middles in metres from the top left."""
    k = int(round(w / s.px)); h = int(round(k * im.shape[0] / im.shape[1])); q = im.copy(); q[..., :3] *= q[..., 3:]; L = np.stack([np.asarray(Image.fromarray(q[..., i].astype(np.float32)).resize((k, h), Image.LANCZOS)) for i in range(4)], -1)
    for n, (x, y) in enumerate(at):
        M = L[:, ::-1] if flip and n % 2 else L; iy = (np.arange(h) + int(round(y / s.px - h / 2))) % T; ix = (np.arange(k) + int(round(x / s.px - k / 2))) % T; g = np.ix_(iy, ix); a = np.clip(M[..., 3:], 0, 1) * op; s.col[g] = s.col[g] * (1 - a) + np.clip(M[..., :3], 0, 1) * op
def turned(im, a):
    q = im.astype(np.float32); q[..., :3] *= q[..., 3:]; q = np.stack([np.asarray(Image.fromarray(q[..., i]).rotate(a, resample=2, expand=True)) for i in range(4)], -1).copy(); q[..., :3] /= np.maximum(q[..., 3:], 1e-3); return q
def grid(s, nx, ny, brick=.5, ox=0, oy=0): return [(((i + .5 + brick * (j % 2)) / nx * s.size + ox) % s.size, ((j + .5) / ny * s.size + oy) % s.size) for j in range(ny) for i in range(nx)]
def cloudy(s, seed, k=2):
    """Soft seamless noise, -1..1."""
    r = np.random.default_rng(seed); o = 0
    for i in range(7): a, b = r.integers(-k, k + 1, 2); a = a or 1; o = o + np.sin((s.x * a + s.y * b) / s.size * 2 * np.pi + r.random() * 6.3 + 1.1 * np.sin((s.x * b - s.y * a) / s.size * 2 * np.pi + i))
    return o / 4.2
def w_chrome():
    s = Tile(2.0, 'c9d2ea'); n = 8; u, v, i, j = cell(s, n, n); h = 1 / n; e = h - np.maximum(np.abs(u), np.abs(v)); t = (v / h + .35 * np.sin(u / h * 1.6 + 1)) * .5 + .5
    st = [(0, 'aab6e0'), (.38, 'dfe6fa'), (.50, 'f8f8ff'), (.56, 'b3bfe6'), (.80, 'd3dbf4'), (1, 'f3f4ff')]; s.col = np.stack([np.interp(t, [a for a, _ in st], [hx(b)[k] for _, b in st]) for k in range(3)], -1); s.put((cloudy(s, 3) > .25) * .22, 'f6b6e4'); s.put((cloudy(s, 8) > .45) * .22, '9ce3f2')
    s.dabs(.07, .2, 2.6, .5, 4, .025, 3); r = ss(.030, .024, e); s.put(r * (np.where(np.abs(u) > np.abs(v), u, -v) > 0), '7f8cc4'); s.put(r * (np.where(np.abs(u) > np.abs(v), u, -v) <= 0), 'fbfcff'); s.ink(e, .0034, .85); s.ink(np.abs(e - .028), .0014, .6)
    u, v, i, j = cell(s, n, n, 0, h, h); d = np.hypot(u, v) - .024; edge(s, d, 'eef1ff', .0030, .9); s.put(ss(.007, .004, np.hypot(u + .007, v - .008)), 'ffffff'); u, v, i, j = cell(s, 4, 4, .5); d = star(u + .125, v + .0, .070, 4, .22); edge(s, d, 'ffffff', .0032, .9); s.put((d < -.003) * (u + .125 > v * .6) * .5, 'b8a6f5'); s.save('wall_chrome')
def w_irid():
    s = Tile(2.0, 'dcd3ff'); c = cloudy(s, 5, 1); d = cloudy(s, 9, 1); s.put(ss(-.6, .8, c), 'a9e2f7'); s.put(ss(0, 1, d), 'ffc4e6'); s.put(ss(.45, 1, -c * .6 - d * .6) * .8, 'fff2bd'); s.dabs(.13, .25, 3.2, .75, 7, .022, 3)
    def m(p): from make_ui_icons import cloudq; p.add(cloudq(p, 0, 0, .95), 'fdfaff', puff=200, grad='c5c0fa', ang=0)
    def m2(p): from ink_icon import star as st; p.add(p.m(st(0, 0, .9, .24, 4)), 'ffffff', puff=0, rim=0)
    C = motif(m, 1.1, .75, outer=.55); stamp(s, C, .40, [(.42, .36), (1.45, .86), (.55, 1.40)], .9); stamp(s, C, .25, [(1.12, .30), (.95, .98), (1.62, 1.62), (1.80, .42), (.05, .92), (1.10, 1.80)], .85, True); S_ = motif(m2, outer=.7); stamp(s, S_, .085, [(.80, .62), (1.62, .20), (.20, 1.16), (1.22, 1.36), (.12, .10), (1.88, 1.14)]); stamp(s, S_, .05, [(.90, .70), (.32, 1.72), (1.40, .55), (1.86, 1.84), (.78, 1.62), (1.70, 1.24)]); s.col = np.roll(s.col, -100, 1); s.save('wall_irid')
def wnoise(seed, sig):
    """Irregular seamless noise with an even spread."""
    from scipy.ndimage import gaussian_filter
    n = gaussian_filter(np.random.default_rng(seed).normal(0, 1, (T, T)).astype(np.float32), sig, mode='wrap'); return n / n.std()
def medallion(c1, c2, gold, crest):
    """One damask flower: a fan of leaves above, a smaller one below, a scroll on each side."""
    def f(p):
        from ink_icon import spl, ell, tr, heart as ht
        k = dict(puff=34, cast=0, rim=.5, tone=.75); L = lambda x, y, n, w, a, c: (p.add(p.m(tr(spl([(0, 0), (.22, w * .55), (.60, w), (.88, w * .55), (1, 0), (.88, -w * .55), (.60, -w), (.22, -w * .55)]), x, y, n, a)), c, ang=a, **k), p.pen(tr([(.22, 0), (.84, 0)], x, y, n, a), 5, gold))
        for sx in (-1, 1):
            t = np.linspace(0, 1, 40); an = np.radians(250 + 470 * t); r = .235 * (1 - t) + .055; S = np.stack([sx * (.53 + r * np.cos(an)), -.10 + r * np.sin(an)], 1); p.add(p.tube(np.r_[[(sx * .06, -.40), (sx * .22, -.42)], S], [.030, .055, .050, .045, .040, .050]), c1, **k); p.add(p.m(ell(sx * .55, -.10, .062)), gold, puff=50, cast=0)
        for a, n, w in ((76, .46, .21), (52, .62, .20), (27, .76, .18)): [L(0, .02, n, w, 90 + q * a, c2 if a == 52 else c1) for q in (-1, 1)]
        L(0, .02, .92, .16, 90, c2)
        for a, n, w in ((48, .42, .20), (22, .56, .18)): [L(0, -.22, n, w, -90 + q * a, c1) for q in (-1, 1)]
        L(0, -.22, .72, .15, -90, c2)
        if crest == 'heart': p.add(p.m(ell(0, -.08, .19, .21)), c1, puff=70, cast=0); p.add(p.m(ht(0, -.09, .125)), gold, puff=50, cast=0, ink=.7)
        else: p.add(p.m([(q * np.cos(2 * np.pi * (i + o) / 10), -.08 + q * np.sin(2 * np.pi * (i + o) / 10)) for i in range(10) for o, q in ((-.3, .17), (-.18, .225), (.18, .225), (.3, .17))]), gold, puff=40, cast=0); p.add(p.m(ell(0, -.08, .085)), c1, puff=40, cast=0, ink=.8)
    return f
def ogee(s, c, w=.0042):
    """The curved lattice that holds the medallions, two lines wide."""
    u, v, i, j = cell(s, 4, 4, .5); d = np.abs(np.abs(u) - .125 * (1 + np.cos(v * 2 * np.pi))) / np.sqrt(1 + (.785 * np.sin(v * 2 * np.pi)) ** 2); q = np.abs(d - .0085); s.put(ss(w + .002, w, q), c); s.ink(np.abs(q - w), .0009, .65)
def w_baroque():
    s = Tile(2.0, '2c1a30'); s.put(ss(-.3, .9, cloudy(s, 4)) * .5, '3a2140'); s.dabs(.085, 1.35, 2.4, .5, 4, .04, 3); ogee(s, 'a87c42'); stamp(s, motif(medallion('6b2845', '8a3954', 'c0924e', 'heart'), .85, 1.0, outer=.4, line=.7), .355, grid(s, 4, 4), .86); s.save('wall_baroque')
def w_dstripe():
    s = Tile(2.0, '3b3250'); u, v, i, j = cell(s, 8, 1); wob = .002 * per(s.y, s.size, 5, i) + .001 * per(s.y, s.size, 17, i * 2); a = i % 2 == 0; s.put(a, '272138'); s.put(ss(.2, .9, cloudy(s, 6)) * .35, '4c3c62'); s.dabs(.075, 1.57, 3.2, .55, 4, .045, 4); e = .125 - np.abs(u + wob); s.ink(e, .0030, .9); q = np.abs(e - .020); s.put(ss(.0055, .0035, q) * a, 'a87f4a'); s.ink(np.where(a, np.abs(q - .005), 9), .0010, .5)
    def bat(p): from ink_icon import ell; [p.add(p.m([(sx * .06, .12), (sx * .44, .42), (sx * .96, .30), (sx * .80, -.10), (sx * .58, .02), (sx * .40, -.24), (sx * .22, -.06), (sx * .04, -.28)], rd=15), 'c9a2e6', puff=30, cast=0, rim=0) for sx in (-1, 1)]; p.add(p.m(ell(0, .02, .15, .24)) | p.m([(.13, .1), (.12, .42), (.0, .2)]) | p.m([(-.13, .1), (-.12, .42), (0, .2)]), 'c9a2e6', puff=60, cast=0, rim=0)
    B = motif(bat, 1.05, .60, outer=.6); stamp(s, B, .19, [((k * 2 + 1.5) * .25, (.25 if k % 2 else .75) + q) for k in range(4) for q in (0, 1)], .9); s.save('wall_dstripe')
def w_stencil():
    s = Tile(2.0, 'b9b5b4'); concrete_bits(s, 'a39f9f'); s.put(ss(.1, .9, cloudy(s, 2)) * .4, 'c9c4bf'); s.dabs(.10, .4, 2.8, .5, 3, .03, 6); u, v, i, j = cell(s, 2, 2, .5); e = np.minimum(.5 - np.abs(u), .5 - np.abs(v)); s.ink(e, .0040, .7); s.put(ss(.012, .007, np.abs(e - .011)) * .5, 'dcd8d2'); q = np.hypot(np.abs(u) - .43, np.abs(v) - .43) - .013; edge(s, q, '8f8a8c', .0026, .7)
    def face(p):
        from ink_icon import ell, arc
        q = p.m(ell(0, -.10, .80, .66)) | p.m([(.78, 0), (.74, .94), (.12, .44)], rd=30) | p.m([(-.78, 0), (-.74, .94), (-.12, .44)], rd=30)
        for sx in (-1, 1): q = q & ~p.m(ell(sx * .34, -.04, .16, .22))
        q = q & ~p.m([(-.10, -.34), (.10, -.34), (0, -.46)]) & ~p.tube(arc(.12, -.46, .12, 180, 350), .035) & ~p.tube(arc(-.12, -.46, .12, 190, 360), .035) & ~(np.abs(p.X) < .028); p.fill(q, '4a4656')
    def arrow(p): q = p.m([(-.9, -.16), (.25, -.16), (.25, -.55), (.92, 0), (.25, .55), (.25, .16), (-.9, .16)]) & ~(np.abs(p.X + .30) < .035); p.fill(q, 'c4553a')
    def nine(p): from ink_icon import ell; q = (p.m(ell(-.45, .28, .38, .42)) & ~p.m(ell(-.45, .28, .16, .20))) | p.tube([(-.16, .2), (-.24, -.60)], .11); q2 = p.m(ell(.45, 0, .38, .70)) & ~p.m(ell(.45, 0, .15, .46)); p.fill((q | q2) & ~(np.abs(p.Y - .28) < .03) & ~(np.abs(p.X - .45) < .028), '3a7f8f')
    def st_(p): from ink_icon import star as st; q = p.m(st(0, 0, .95, .45)) & ~p.m(st(0, 0, .62, .45)); p.fill(q & ~(np.abs(p.X) < .03), 'c99a3a')
    wear = ss(-1.25, -.75, .75 * wnoise(11, 9) + .65 * wnoise(12, 2.2)); keep = s.col.copy(); f = lambda g, w, at: stamp(s, motif(g, outer=0), w, at, .60); f(face, .46, [(.50, .50)]); f(arrow, .40, [(1.50, .50)]); f(nine, .40, [(1.0, 1.50)]); f(st_, .36, [(.0, 1.50)]); s.col = keep + (s.col - keep) * wear[..., None]; s.col = np.roll(s.col, (512, -256), (0, 1)); s.save('wall_stencil')
def w_oldbrick():
    from scipy.ndimage import distance_transform_edt as edt
    s = Tile(2.0, 'cbbba6'); u, v, i, j = cell(s, 5, 16, .5); w, h = .2, 2 / 32; ro = .0022 * wnoise(5, 9) + .0010 * wnoise(6, 3); d = np.maximum(np.abs(u) - w + .010, np.abs(v) - h + .010); cn = np.hypot(np.maximum(np.abs(u) - w + .022, 0), np.maximum(np.abs(v) - h + .022, 0)) - .012; d = np.maximum(d, cn) + ro; t = rnd(i, j)[..., None]; pal = [hx(c) for c in ('9a5442', 'b0674e', '86483e', 'c07f5e', '7a4a4a')]; c = pal[4]
    for k in range(4): c = np.where(t < .85 - k * .22, pal[k], c)
    s.put(d < 0, c); s.put((d < -.003) * ss(h - .026, h - .018, v) * .35, 'e8b08c'); s.put((d < -.003) * ss(-h + .028, -h + .018, v) * .35, '5a2f3a'); s.put((d < -.006) * (wnoise(9, 2) > 1.9) * .35, '5a2f3a'); s.dabs(.042, .1, 2.0, .6, 5, .075, 5); s.ink(np.abs(d + .001), .0017, .85)
    a = rnd(i, j, 5); q = np.abs(u - (a - .92) * 2.2 - .5 * v + .010 * wnoise(14, 7)); s.ink(np.where((d < -.004) & (a > .86), q, 9), .0013, .8)
    m = wnoise(23, 46) + .10 * wnoise(24, 7) > 1.75; P = 128; M = np.pad(m, P, mode='wrap'); e = (edt(~M) - edt(M))[P:-P, P:-P] * s.px                   # old plaster still clinging on
    s.put(ss(.020, .0, e) * (e > 0) * .45, '3a2430'); s.put(ss(s.px, -s.px, e), 'e6d9c4'); s.put((e < 0) * ss(-.030, -.004, e) * .5, 'c4b097'); s.put((e < -.01) * (np.abs(wnoise(31, 12)) < .035) * .6, '9a8672'); s.ink(np.abs(e), .0022, .9); s.save('wall_oldbrick')
def w_gingham():
    s = Tile(2.0, 'fdf3ee'); n = 16; k = s.size / n; a = np.mod(np.floor(s.x / k), 2); b = np.mod(np.floor(s.y / k), 2); s.put(((a + b) == 1) * 1., 'f7c3cf'); s.put((a + b) == 2, 'ee93ab'); ex = np.abs(np.mod(s.x / k + .5, 1) - .5) * k; ey = np.abs(np.mod(s.y / k + .5, 1) - .5) * k; g = np.sin((s.x + s.y) * 2 * np.pi / .0125); s.put((a + b == 1) * (g > .2) * .30, 'ffffff'); s.dabs(.05, .785, 2.0, .35, 3, .02, 3); s.ink(np.minimum(ex, ey), .0009, .30)
    def h(p): from make_ui_icons import ic_love; p.add(p.m(__import__('ink_icon').heart(0, 0, .85)), 'e2506e', puff=260); p.dot(-.36, .38, .15, .08, 40)
    stamp(s, motif(h), .115, [((i * .5 + .25 * (j % 2) + .0625) % 2, j * .25 + .0625) for j in range(8) for i in range(4)][::1], .95); s.save('wall_gingham')
def w_trellis():
    s = Tile(2.0, 'dcebd8'); s.put(ss(-.2, .8, cloudy(s, 7)) * .5, 'cfe3cf'); s.dabs(.085, 1.35, 2.4, .5, 4, .025, 3); k = .5; p1 = np.abs(np.mod((s.x + s.y) / k + .5, 1) - .5) * k / 1.414; p2 = np.abs(np.mod((s.x - s.y) / k + .5, 1) - .5) * k / 1.414
    for q in (p1, p2): s.put(ss(.030, .020, np.abs(q - .006)) * .22, '5f7f6a'); edge(s, q - .0155, 'fffaf0', .0028, .8); s.put(ss(.0035, .0015, np.abs(q - .009)) * .5, 'd9cdb8')
    def rose(p):
        from ink_icon import spl, tr, ell, arc
        for a in (25, 150, 265): p.add(p.m(tr(spl([(0, 0), (.45, .26), (.98, 0), (.45, -.26)]), 0, 0, .98, a)), '6fa878', puff=60, ang=a); p.pen(tr([(.4, 0), (.86, 0)], 0, 0, .98, a), 8)
        for i in range(5): a = 72 * i + 18; p.add(p.m(ell(.30 * np.cos(np.radians(a)), .30 * np.sin(np.radians(a)), .33, .30, a)), 'f08fa6', puff=110)
        p.add(p.m(ell(0, 0, .33)), 'e8708f', puff=120); p.pen(spl([(.20, .06), (.05, .20), (-.16, .08), (-.10, -.12), (.08, -.10), (.06, .04)], False), 13)
    def bud(p): from ink_icon import ell, tr, spl; [p.add(p.m(tr(spl([(0, 0), (.4, .24), (.9, 0), (.4, -.24)]), 0, -.1, 1, a)), '7fb585', puff=60) for a in (30, 150)]; p.add(p.m(ell(0, .10, .34, .40)), 'fbd3da', puff=160); p.pen([(0, .40), (-.06, .02)], 11)
    at = [(x, y) for i in range(4) for j in range(4) for x, y in ((i * .5, j * .5), (i * .5 + .25, j * .5 + .25))]; R_ = motif(rose, 1.05, 1.05); stamp(s, R_, .185, [q for n, q in enumerate(at) if n % 2 == 0], 1, True); stamp(s, motif(bud, 1.05, .7), .12, [q for n, q in enumerate(at) if n % 2], 1, True); s.save('wall_trellis')
def w_ribbon():
    s = Tile(2.0, 'fbf1ea'); u, v, i, j = cell(s, 5, 1); wob = .0022 * per(s.y, 2, 4, i); s.put(np.abs(u + wob) < .068, 'cfc0ee'); s.put(np.abs(u + wob) < .040, 'e2d6f8'); s.dabs(.07, 1.57, 3.0, .45, 4, .022, 3); s.ink(np.abs(np.abs(u + wob) - .068), .0016, .7); q = np.abs(np.abs(u + wob) - .055); s.put(ss(.004, .002, q) * (np.mod(s.y / .025, 1) < .55), 'fffaff'); U = np.abs(np.abs(u) - .2 + .045); s.put(ss(.0048, .003, np.abs(U - .0)), 'f3bccb')
    def b(p): from make_ui_icons import bow; bow(p, 'f08fae', 'd9688f')
    stamp(s, motif(b, 1.05, 1.0), .235, [((i + .5) * .4, (.30 + .8 * i + j) % 2) for i in range(5) for j in range(2)]); u, v, i, j = cell(s, 5, 10, 0, .2); d = heart(u, v, .020) + 9 * ((i + j) % 2); s.put(ss(0, -.002, d), 'ee93ab'); s.save('wall_ribbon')
def w_panel():
    s = Tile(2.0, 'b9794a'); rng = np.random.default_rng(9); n = 10; w = 2 / n; i = np.floor(s.x / w).astype(int) % n; f = (s.x / w - np.floor(s.x / w)) * w; C = ['b9794a', 'c48554', 'ad6d42', 'cb9060', 'b47248']; order = [0, 2, 1, 4, 3, 0, 1, 2, 3, 4]
    for k in range(n): s.put(i == k, C[order[k]])
    s.dabs(.050, 1.57, 5.5, .6, 4, .05, 4); g = np.zeros((T, T))
    for k in range(n): m = i == k; a = rng.random(5) * 6; y0 = rng.random() * 2; dy = (s.y - y0 + 1) % 2 - 1; fx = f - w * (.5 + .2 * np.sin(a[4])); r_ = np.sqrt((fx / .038) ** 2 + (dy / .34) ** 2 + .10) + .10 * per(s.y, 2, 3, a[0]) + .04 * per(s.y, 2, 9, a[1]); g = np.where(m, np.abs(np.mod(r_ * 2.6, 1) - .5) * 2, g)
    s.put(ss(.84, .97, g) * .48, '7a4526'); s.put(ss(.16, .04, g) * .16, 'e0a878'); e = np.minimum(f, w - f) + .0010 * per(s.y, 2, 7, i); s.put(ss(.020, .006, e) * .5 * (f > w / 2), '6b3a28'); s.put(ss(.016, .006, e) * .35 * (f < w / 2), 'efbf90'); s.ink(e, .0044, .95); s.save('wall_panel')
def w_sage():
    s = Tile(2.0, 'b9c9ac'); s.put(ss(-.3, .8, cloudy(s, 13)) * .6, 'aebf9f'); s.dabs(.085, 1.35, 2.4, .5, 4, .028, 3)
    def fern(p):
        from ink_icon import spl, tr
        B = spl([(-.10, -1.0), (.04, -.4), (.0, .2), (-.12, .9)], False); p.add(p.tube(B, [.022, .012]), '6f8f66', puff=18, cast=0)
        for t in range(9):
            q = B[int(4 + t * (len(B) - 8) / 9)]
            for sx in (-1, 1): L = .52 - .045 * t; a = 90 - sx * (62 - 2 * t); p.add(p.m(tr(spl([(0, 0), (.35, .15), (.75, .12), (1, 0), (.75, -.12), (.35, -.15)]), q[0], q[1], L, a)), ('7f9f74', '8fae82')[t % 2], puff=36, cast=0, ang=a, ink=.8)
    def euc(p):
        from ink_icon import spl, ell
        B = spl([(.16, -1.0), (-.06, -.3), (.08, .3), (-.06, .92)], False); p.add(p.tube(B, [.022, .010]), '8a6f52', puff=18, cast=0)
        for t in range(6):
            q = B[int(5 + t * (len(B) - 7) / 6)]
            for sx in (-1, 1): r_ = .185 - .015 * t; y = q[1] + (.16 if sx > 0 else .02); p.pen([tuple(q), (q[0] + sx * r_ * .6, y + .03)], 6, '8a6f52', taper=0); p.add(p.m(ell(q[0] + sx * (r_ + .10), y + .06, r_, r_ * .84, sx * 25)), ('e9eddb', 'd6dfc6')[(t + (sx > 0)) % 2], puff=60, cast=0, ink=.8, tone=.45, rim=.5); p.pen([(q[0] + sx * .12, y + .03), (q[0] + sx * (r_ * 1.3 + .10), y + .09)], 3, '8fa07e')
        p.add(p.m(ell(-.06, .95, .07, .10)), 'e9eddb', puff=40, cast=0, ink=.8, tone=.45)
    def berry(p):
        from ink_icon import spl, ell
        for a, b in (((0, -.95), (0, .3)), ((0, -.3), (-.45, .45)), ((0, -.1), (.42, .52))): p.add(p.tube([a, b], .018), '8a6f52', puff=16, cast=0, ink=.7)
        for x, y in ((0, .45), (-.52, .56), (.50, .64), (-.24, .20), (.24, .26)): p.add(p.m(ell(x, y, .16)), 'e0a183', puff=150, cast=0, ink=.9); p.dot(x - .05, y + .06, .035)
    a, b, c = [np.pad(turned(motif(f, .85, 1.12, outer=.45), t), ((2, 2), (2, 2), (0, 0))) for f, t in ((fern, 9), (euc, -8), (berry, 5))]; stamp(s, a, .44, grid(s, 4, 4, .5)[0::2], .9, True); stamp(s, b, .43, grid(s, 4, 4, .5)[1::2], .9, True); stamp(s, c, .17, grid(s, 4, 4, .5, .25, .02), .85, True); s.save('wall_sage')
def gear_(p, x, y, r, n, line, fill=None):
    from ink_icon import ell
    P = [(x + R * np.cos(2 * np.pi * (i + o) / n), y + R * np.sin(2 * np.pi * (i + o) / n)) for i in range(n) for o, R in ((-.30, r * .84), (-.18, r), (.18, r), (.30, r * .84))]; P.append(P[0])
    if fill: p.fill(p.m(P[:-1]) & ~p.m(ell(x, y, r * .5)), fill, .55)
    p.pen(P, 7, line, taper=0); [p.pen(np.r_[ell(x, y, r * q), ell(x, y, r * q)[:1]], 5, line, taper=0) for q in (.62, .18)]
    for a in np.linspace(0, 2 * np.pi, 6)[:-1]: p.pen([(x + r * .18 * np.cos(a), y + r * .18 * np.sin(a)), (x + r * .62 * np.cos(a), y + r * .62 * np.sin(a))], 5, line, taper=0)
def w_blueprint():
    s = Tile(2.0, '27507f'); s.put(ss(-.3, .9, cloudy(s, 17)) * .6, '1f4470'); s.dabs(.10, .4, 2.8, .5, 3, .03, 3); 
    for n, w_, o in ((40, .0010, .28), (8, .0018, .45)): u, v, i, j = cell(s, n, n); e = s.size / n / 2 - np.maximum(np.abs(u), np.abs(v)); s.put(ss(w_ * 2, w_, e) * o, '9cc4e6')
    L = 'd6e8f6'
    def gears(p): gear_(p, -.22, .18, .62, 14, L, '4a7fb2'); gear_(p, .56, -.40, .38, 9, L, '4a7fb2'); gear_(p, -.52, -.66, .26, 7, L, '4a7fb2'); p.pen([(-.95, .18), (.60, .18)], 3, L, taper=0, op=.6); p.pen([(-.22, .95), (-.22, -.95)], 3, L, taper=0, op=.6)
    def gauge(p):
        from ink_icon import ell, arc
        c = lambda P: np.r_[P, P[:1]]; p.fill(p.m(ell(0, .12, .66)), '4a7fb2', .45); p.pen(c(ell(0, .12, .70)), 9, L, taper=0); p.pen(c(ell(0, .12, .58)), 4, L, taper=0)
        for a in range(-40, 221, 26): q = np.radians(a); p.pen([(.44 * np.cos(q), .12 + .44 * np.sin(q)), (.55 * np.cos(q), .12 + .55 * np.sin(q))], 6, L, taper=0)
        p.pen([(0, .12), (.27, .42)], 9, L); p.dot(0, .12, .07, col=L); p.pen([(-.14, -.57), (-.14, -.92), (.14, -.92), (.14, -.57)], 7, L, taper=0)
    def ship(p):
        from ink_icon import ell, spl
        c = lambda P: np.r_[P, P[:1]]; p.fill(p.m(ell(-.05, .18, .78, .36)), '4a7fb2', .5); p.pen(c(ell(-.05, .18, .78, .36)), 9, L, taper=0); p.pen(c(ell(-.05, .18, .78, .14)), 4, L, taper=0); [p.pen(P, 7, L, taper=0) for P in ([(.55, .36), (.92, .58), (.92, .24), (.70, .18)], [(.55, .0), (.92, -.22), (.92, .12)], [(-.40, -.36), (-.32, -.54), (.18, -.54), (.28, -.36), (-.40, -.36)], [(-.28, -.36), (-.30, -.14)], [(.18, -.36), (.22, -.16)], [(-.66, .40), (-.62, .70), (-.42, .50)], [(-.34, .52), (-.24, .78), (-.10, .54)])]; [p.dot(-.24 + i * .16, -.45, .035, col=L) for i in range(3)]
    G, H, Z = motif(gears, S=512, outer=0), motif(gauge, S=512, outer=0), motif(ship, 1.05, .85, S=512, outer=0)
    def cog(p): gear_(p, 0, 0, .9, 10, L, '4a7fb2')
    K = motif(cog, S=512, outer=0); stamp(s, G, .62, [(.48, .48), (1.48, 1.48)], .85); stamp(s, Z, .66, [(1.48, .46), (.48, 1.46)], .85); stamp(s, H, .32, [(1.0, .98), (.0, 1.98)], .85); stamp(s, K, .20, [(1.0, .14), (.0, 1.14), (.02, .74), (1.02, 1.74)], .8)
    for y0, x0 in ((.94, 0), (1.94, 1)): d = np.abs((s.y - y0 + 1) % 2 - 1) + 9 * ((np.abs((s.x - x0 + 1) % 2 - 1) < .20) | (np.abs((s.x - x0 - 1 + 1) % 2 - 1) < .20)); s.put(ss(.0040, .0022, d) * (np.mod(s.x / .05, 1) < .62) * .7, L)
    s.col = np.roll(s.col, -246, 1); s.save('wall_blueprint')
def w_brass():
    s = Tile(2.0, 'a97b40'); c = cloudy(s, 31, 1); s.put(ss(-.3, .9, c), 'b98a4a'); s.put(ss(.0, 1, -c) * .6, '8f6538'); s.dabs(.075, 1.35, 2.6, .5, 3, .03, 4); s.put(ss(.9, 2.2, wnoise(8, 26)) * .35, '71907f'); s.put((wnoise(3, 1.4) > 2.3) * .35, '5a3a28'); ogee(s, 'dcb468', .0050)
    stamp(s, motif(medallion('c99a50', 'd6aa5e', 'f3d592', 'gear'), .85, 1.0, outer=.45, line=.8), .355, grid(s, 4, 4), .92); u, v, i, j = cell(s, 4, 4, .5, .25, 0); d = np.hypot(np.abs(u), v) - .019; edge(s, d, 'e8c47c', .0030, .85); s.put(ss(.006, .003, np.hypot(u + .005, v - .006)), 'fff0c8'); s.save('wall_brass')
SET = dict(floor_wood=lambda: planks('floor_wood', ['d9a066', 'cf9459', 'e0ab74', 'c98b52'], '7a4526'), wall_paint=lambda: plaster('wall_paint', 'f3e4cb', 0, 0, sprigs('e09a88', '9fb6a0', '93a784')),
    floor_dark=lambda: planks('floor_dark', ['6b4433', '5f3b2d', '75503b', '573527'], '2b1a1c', seed=5), wall_stripe=lambda: wall('wall_stripe', 'fbeadb', stripes, after=stripes_ink), wall_heart=lambda: wall('wall_heart', 'fbd9d4', hearts), wall_night=lambda: wall('wall_night', '252547', night), wall_lilac=lambda: wall('wall_lilac', 'd6c6ee', lilac), wall_brick=lambda: wall('wall_brick', 'd9c3ab', brick, op=.12), wall_holo=lambda: wall('wall_holo', 'e6d8ff', holo, op=.25), wall_damask=lambda: wall('wall_damask', '3b2344', damask, op=.3), wall_street=lambda: wall('wall_street', 'cfc6bb', street, op=.25),
    floor_check=lambda: checks('floor_check', 'fdf1e6', 'f2b4b4', 8), floor_tile=lambda: checks('floor_tile', 'f7f6ff', '4b4a78', 8, gloss=True), floor_carpet=lambda: wall('floor_carpet', 'b59ad8', carpet, op=.2), floor_stone=lambda: wall('floor_stone', '7d7a8c', stone, op=.1), floor_concrete=lambda: wall('floor_concrete', 'b9bab5', concrete, op=.12))
SET.update({k.replace('w_', 'wall_', 1): v for k, v in list(globals().items()) if k.startswith('w_')})
if __name__ == '__main__':
    import gate; gate.enter('light')      # one preview at a time on this PC
    from ink_icon import patient
    for i in (list(SET) if sys.argv[1:] == ['all'] else sys.argv[1:]): patient(SET[i])
