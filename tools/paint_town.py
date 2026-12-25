"""Painted tiles for the shops and the street:  python tools/paint_town.py all"""
import sys; sys.path.insert(0, 'tools')
from paint_surfaces import *
def leafy(s):
    n = 5; q = s.size / n
    for i in range(n):
        for j in range(n):
            cx, cy = (i + .5) * q, (j + .5) * q + (.5 * q if i % 2 else 0); dx = (s.x - cx + s.size / 2) % s.size - s.size / 2; dy = (s.y - cy + s.size / 2) % s.size - s.size / 2; s.put(ss(.007, .004, np.abs(dx - .02 * np.sin(dy * 16))) * (np.abs(dy) < .15), '6f8f74')
            for k in range(6): yy = -.13 + k * .05; sg = 1 if k % 2 else -1; a = .7 * sg; u = (dx - .035 * sg) * np.cos(a) + (dy - yy) * np.sin(a) * -1; w = (dx - .035 * sg) * np.sin(a) + (dy - yy) * np.cos(a); s.put(ss(1.05, .92, np.hypot(u / .036, w / .014)), ['7fa384', '94b592'][k % 2])
def bowstripe(s):
    s.put(np.abs(np.mod(s.x / .4, 1) - .5) < .25, 'fbe3e4'); n = 5; q = s.size / n
    for i in range(n):
        for j in range(n):
            dx = (s.x - (i + .5) * q + 1) % s.size - 1; dy = (s.y - (j + (.5 if i % 2 else 0) + .25) * q + 1) % s.size - 1; a = np.abs(dx); d = np.maximum(np.abs(dy) - .012 - a * .42, a - .062); s.put(ss(.003, -.003, d), 'e58a9c'); s.put(ss(.016, .013, np.hypot(dx, dy)), 'c9566f')
def gingham(s):
    a = np.mod(s.x / .2, 1) < .5; b = np.mod(s.y / .2, 1) < .5; s.put((a ^ b) * .5, 'f3dc98'); s.put((a & b) * 1., 'f3dc98')
def checker(id, c1, c2, n=6, size=2.0):
    s = Tile(size, c1); q = size / n; m = (np.floor(s.x / q) + np.floor(s.y / q)) % 2 == 0; s.put(m, c2); v = np.sin(s.x * np.pi * 2 + 2.2 * np.sin(s.y * np.pi * 3) + 1.3 * np.sin(s.x * np.pi * 4)); s.put(ss(.985, 1, np.abs(v)) * .22, '8a7a86'); s.dabs(.06, .7, 2.2, .4, 4, .035, 3); f = np.minimum(np.abs(np.mod(s.x / q + .5, 1) - .5), np.abs(np.mod(s.y / q + .5, 1) - .5)) * q; s.ink(f, .0030); s.save(id)
def cobble(id, cols, mortar, size=3.0, n=13, seed=4):
    s = Tile(size, mortar); rng = np.random.default_rng(seed); g = np.stack(np.meshgrid(np.arange(n), np.arange(n), indexing='ij'), -1).reshape(-1, 2).astype(float); g[:, 0] += .5 * (g[:, 1] % 2); c = ((g + .5 + rng.uniform(-.17, .17, g.shape)) / n * size) % size; X = np.stack([s.x.ravel(), s.y.ravel()], 1); d, j = cKDTree(c, boxsize=size).query(X, k=2, workers=2); e = ((d[:, 1] - d[:, 0]) / 2).reshape(T, T); k = j[:, 0].reshape(T, T); C = np.array([hx(cols[rng.integers(len(cols))]) * (1 + rng.normal(0, .05)) for _ in range(len(c))]); m = ss(.010, .016, e); s.col += (C[k] - s.col) * m[..., None]
    dx = (X - c[j[:, 0]]); dx -= np.round(dx / size) * size; hi = ss(.02, .09, -(dx[:, 0] + dx[:, 1])).reshape(T, T); s.put(hi * m * .30, 'fff3de'); s.put(ss(.02, .09, (dx[:, 0] + dx[:, 1]).reshape(T, T)) * m * .30, '6a5266'); s.dabs(.05, .8, 2, .45, 4, .04, 5); s.ink(np.abs(e - .014), .0045, .85); s.save(id)
def grass(id, base, c2, c3, size=3.0):
    s = Tile(size, base); s.put(ss(.2, .9, per(s.x, size, 2) * per(s.y, size, 2, 1) + .4 * per(s.x, size, 5, s.y * 2)), c2); s.dabs(.07, 1.45, 2.6, .5, 5, .05, 6); rng = np.random.default_rng(8)
    for i in range(150):
        cx, cy = rng.random(2) * size; dx = (s.x - cx + size / 2) % size - size / 2; dy = -((s.y - cy + size / 2) % size - size / 2)
        for a in (-.5, 0, .5): s.put(ss(.0055, .0025, np.abs(dx - a * dy * .9)) * (dy > 0) * (dy < .055 - .015 * abs(a)) * .85, '2f5a3a' if i % 3 else c3)
        if i % 9 == 0:
            an = np.arctan2(dy + .03, dx - .05); s.put(ss(1.05, .9, np.hypot(dx - .05, dy + .03) / (.024 + .008 * np.cos(an * 5))), ['fff6e0', 'ffd97a', 'f6a6b4'][i % 27 // 9]); s.put(ss(.009, .006, np.hypot(dx - .05, dy + .03)), 'e2a63c')
    s.save(id)
SET = dict(shop_wall_a=lambda: plaster('shop_wall_a', 'd9e0c8', 0, 0, leafy), shop_wall_b=lambda: plaster('shop_wall_b', 'f4c9cf', 0, 0, bowstripe), shop_wall_c=lambda: plaster('shop_wall_c', 'fbf0cf', 0, 0, gingham),
    shop_floor_b=lambda: checker('shop_floor_b', 'fbeee6', 'eeb4bd'), shop_floor_c=lambda: checker('shop_floor_c', 'fbf5e6', '8cc4b4'), street_cobble=lambda: cobble('street_cobble', ['d9b99a', 'cfa88a', 'e3c9a8', 'c79c86', 'd3b3a6'], '8f7468'),
    street_grass=lambda: grass('street_grass', '7fae5c', '94c06a', 'cfe39a'), street_snow=lambda: grass('street_snow', 'e9f1f6', 'dbe6f0', 'ffffff'))
if __name__ == '__main__':
    for i in (list(SET) if sys.argv[1:] == ['all'] else sys.argv[1:]): SET[i]()
