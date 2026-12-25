"""Painter: finds where every texture pixel sits on the 3D surface, then lays gouache dabs and ink there.
Because dabs live in 3D, strokes run straight across texture seams."""
import numpy as np, colorsys
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import distance_transform_edt
INK = np.array([14, 10, 20]) / 255.
def hx(s): return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)]) / 255.
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
class Bake:
    def __init__(s, npz, size):
        d = np.load(npz); u = np.load(npz[:-4] + '.uv.npz'); s.T = T = size; s.d = d; Q = d['Q']
        uv, li = u['uv'], u['li']; quad = Q[:, 2] != Q[:, 3]; n = np.where(quad, 4, 3); st = np.concatenate([[0], np.cumsum(n)[:-1]])
        t1 = np.stack([st, st + 1, st + 2], 1); t2 = np.stack([st, st + 2, st + 3], 1)[quad]; L = np.concatenate([t1, t2]); X = uv[L] * T; X[..., 1] = T - X[..., 1]; V = li[L]
        lo = np.clip(np.floor(X.min(1) - .5).astype(int), 0, T - 1); hi = np.clip(np.ceil(X.max(1) + .5).astype(int), 0, T - 1); w, h = (hi - lo + 1).T; c = w * h
        k = np.repeat(np.arange(len(L)), c); o = np.arange(c.sum()) - np.repeat(np.concatenate([[0], np.cumsum(c)[:-1]]), c); x = lo[k, 0] + o % w[k]; y = lo[k, 1] + o // w[k]
        A, B, C = X[k, 0], X[k, 1], X[k, 2]; px, py = x + .5, y + .5; den = (B[:, 1] - C[:, 1]) * (A[:, 0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (A[:, 1] - C[:, 1]); den = np.where(np.abs(den) < 1e-9, 1e-9, den)
        a = ((B[:, 1] - C[:, 1]) * (px - C[:, 0]) + (C[:, 0] - B[:, 0]) * (py - C[:, 1])) / den; b = ((C[:, 1] - A[:, 1]) * (px - C[:, 0]) + (A[:, 0] - C[:, 0]) * (py - C[:, 1])) / den; m = (a > -.02) & (b > -.02) & (a + b < 1.02)
        s.pix = y[m] * T + x[m]; s.pix, i = np.unique(s.pix, return_index=True); a, b, k = a[m][i], b[m][i], k[m][i]; s.W = np.stack([a, b, 1 - a - b], 1); s.V = V[k]
        s.P = s.at(d['P']); s.N = s.at(d['N']); s.N /= np.linalg.norm(s.N, axis=1)[:, None] + 1e-9
    def at(s, A):
        A = np.asarray(A, float); return np.einsum('ij,ij...->i...', s.W, A[s.V])
    def dabs(s, col, flow, step=.030, long=2.1, op=.55, hue=4, val=.06, seed=1, layers=2, crisp=None):
        """Tapered strokes along the flow, each one flat colour picked up where it starts."""
        rng = np.random.default_rng(seed); out = col.copy(); vari = np.ones_like(col); n = len(s.P); area = n / s.T ** 2
        for l in range(layers):
            r = step * (1 - .35 * l); vox = np.floor(s.P / (r * .62) + rng.random(3)).astype(np.int64); key = (vox * [73856093, 19349663, 83492791]).sum(1); p = rng.permutation(n); _, i = np.unique(key[p], return_index=True); c = p[i]; c = c[rng.permutation(len(c))]
            f = flow[c] + rng.normal(0, .22, (len(c), 3)); N = s.N[c]; f -= N * (f * N).sum(1)[:, None]; f /= np.linalg.norm(f, axis=1)[:, None] + 1e-6; g = np.cross(N, f)
            dc = jitter(col[c], hue, val, rng); rt = 1 + rng.normal(0, val * 1.25, (len(c), 1)) + rng.normal(0, .02, (len(c), 3)); _, j = cKDTree(s.P[c]).query(s.P, k=9, workers=2); j = np.sort(j, 1)
            for q in range(9):
                e = j[:, q]; r3 = s.P - s.P[c[e]]; a = (r3 * f[e]).sum(1) / (r * long * .5); b = (r3 * g[e]).sum(1) / (r * .55); w = 1 - .45 * np.clip(a, -1, 1)          # one end thinner than the other
                m = ss(1.0, .72, np.sqrt(a * a + (b / w) ** 2)) * ((s.N * N[e]).sum(1) > .4) * op * (.75 + .25 * np.sin(b * 9 + e)); out += (dc[e] - out) * m[:, None]; vari += (rt[e] - vari) * m[:, None]
        return out if crisp is None else np.where(crisp[:, None], col * vari, out)       # patterned parts: the brush only changes the tone, the drawing stays sharp
    def ink(s, col, pts, width, op=.95, seed=0, taper=True, colour=INK, wob=.0022):
        """A pen line through 3D points, thin at the ends, never perfectly straight."""
        pts = np.asarray(pts, float); rng = np.random.default_rng(seed); seg = np.linalg.norm(np.diff(pts, axis=0), axis=1); t = np.concatenate([[0], np.cumsum(seg)]); n = max(4, int(t[-1] / .004)); u = np.linspace(0, t[-1], n)
        q = np.stack([np.interp(u, t, pts[:, i]) for i in range(3)], 1); ph = rng.random(3) * 9
        for i in range(3): q[:, i] += wob * np.sin(u * 37 + ph[i]) + wob * .6 * np.sin(u * 91 + ph[i] * 2)
        k = u / t[-1]; w = width * (np.sin(np.pi * np.clip(k * .9 + .05, 0, 1)) ** .6 if taper else 1) * (1 + .18 * np.sin(u * 61 + ph[0])); d, j = cKDTree(q).query(s.P, distance_upper_bound=width * 3); ok = np.isfinite(d); j[~ok] = 0; w = np.broadcast_to(w, (n,))
        px = 1.2 * s.px(); m = np.where(ok, 1 - ss(-px * .6, px * .6, d - w[j]), 0) * op; col += (colour - col) * m[:, None]; return col
    def px(s):
        if not hasattr(s, '_px'): s._px = float(np.median(np.linalg.norm(np.diff(s.P, axis=0), axis=1)[np.diff(s.pix) == 1]))
        return s._px
    def save(s, col, path, q=92):
        T = s.T; im = np.zeros((T * T, col.shape[1])); im[s.pix] = np.clip(col, 0, 1); f = np.zeros(T * T, bool); f[s.pix] = True; _, ix = distance_transform_edt(~f.reshape(T, T), return_indices=True); im = im.reshape(T, T, -1)[ix[0], ix[1]]
        Image.fromarray((im * 255 + .5).astype(np.uint8)).save(path); print('painted', path, 'pixel %.2f mm' % (s.px() * 1000))
def jitter(c, hue, val, rng):
    n = len(c); a = rng.normal(0, hue / 360 * 2 * np.pi, n); k = 1 + rng.normal(0, val, n); m = c.mean(1, keepdims=True); d = c - m        # turn the colour about grey, then lighten or darken
    ax = np.ones(3) / np.sqrt(3); r = d * np.cos(a)[:, None] + np.cross(ax, d) * np.sin(a)[:, None]; return np.clip((m + r) * k[:, None], 0, 1)
def warm_ao(col, ao, tint=np.array([.62, .36, .42]), amt=.55):
    k = ((1 - ao) * amt)[:, None]; return col * (1 - k) + col * tint * k
