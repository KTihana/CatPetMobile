"""Do clothes fit?  Numbers from the real models in every pose, age and build.
godot --headless --path . -- --test=qa_fit --only=dump   writes how the bones sit; then:
python tools/fit_check.py rings            fur over collars, air under them
python tools/fit_check.py poke knit ...    fur outside the cloth (add nomask to see it without body masking)"""
import sys, json, zlib, numpy as np
from scipy.spatial import cKDTree
G = lambda p: p[..., [1, 2, 0]]                         # cat space -> game space
J = json.load(open('build/fit/bones.json')); FIT = json.load(open('assets/models/wear_fit.json')); OVER = .045
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
M = lambda q: np.array(q).reshape(3, 4)
class Skin:
    def __init__(s, path):
        d = np.load(path, allow_pickle=True); s.P, s.N = G(d['P']).astype(float), G(d['N']).astype(float); s.names = [str(n) for n in d['names']]; s.bi, s.bw = d['bi'].astype(int), d['bw'].astype(float); s.Q = d['Q']; kn = [str(k) for k in d['key_names']]; s.belly = G(d['keys'][kn.index('belly')]).astype(float) if 'belly' in kn else 0; s.d = d
    def pose(s, q):
        T = np.stack([M(q[n]) for n in s.names]); A = (T[s.bi] * s.bw[..., None, None]).sum(1); P = s.P + s.belly * (q['fat'] - 1) / .2; N = np.einsum('nij,nj->ni', A[:, :, :3], s.N); return np.einsum('nij,nj->ni', A[:, :, :3], P) + A[:, :, 3], N / np.linalg.norm(N, axis=1)[:, None]
def cover(key, body, id):
    d = np.load(f'build/art/cat_{key}.uv.npz'); uv = d['uv']; im = np.frombuffer(zlib.decompress(open(f'assets/models/cover_{key}.bin', 'rb').read()), np.uint8).reshape(256, 256, 4) / 255.; v = np.zeros((len(body.P), 2)); v[d['li']] = uv
    m = im[np.clip(((1 - v[:, 1]) * 256).astype(int), 0, 255), np.clip((v[:, 0] * 256).astype(int), 0, 255)]; h, sl, ne, _ = FIT['cover'][id]; L = FIT['len'][key]
    e = np.minimum((m[:, 0] * 1.6 - h) * L[0], np.minimum((ne - (m[:, 1] * 2.5 - 1)) * L[1], (sl - (m[:, 2] * 4 - 1)) * L[2])); return ss(.012, .060, e) * m[:, 3]
def poke(ids, mask=True):
    tot = 0
    for id in ids:
        for key in J:
            try: g = Skin(f'build/art/{id}_{key}.npz')
            except FileNotFoundError: continue
            b = Skin(f'build/art/cat_{key}.npz'); c = cover(key, b, id); r = {'k': .235, 't': .215, 'a': .285}[key[0]]; amt = .05 * min(1, r / .25) if mask else 0; on = c > .9; line = []
            for n, q in J[key].items():
                P, N = b.pose(q); P = P - N * (c * amt)[:, None]; V, VN = g.pose(q); d, i = cKDTree(V).query(P[on]); s = ((P[on] - V[i]) * VN[i]).sum(1); out = s > .003; tot += out.sum()
                if out.sum(): line.append(f'{n}:{out.sum()}({s.max() * 1000:.0f}mm {collections(b, on, out)})')
            print(id, key, on.sum(), 'covered;', ' '.join(line) or 'none outside', flush=True)
    print('POKE', tot)
def collections(b, on, out):
    from collections import Counter
    k = np.flatnonzero(on)[out]; return Counter(b.names[x] for x in b.bi[k, 0]).most_common(1)[0][0]
def rings(over=0.):
    LIMB = ('Head', 'Ear', 'Tail', 'UpperArm', 'Forearm', 'FrontPaw', 'Thigh', 'Shin', 'Hock', 'BackPaw', 'Mount')
    for key in J:
        b = Skin(f'build/art/cat_{key}.npz'); limb = np.isin(b.bi, [i for i, n in enumerate(b.names) if n.startswith(LIMB)]); lw = (limb * b.bw).sum(1); R = FIT['ring'][key] + over; rows = []
        for n, q in J[key].items():
            T = M(q['ring']); P, _ = b.pose(q); p = (P - T[:, 3]) @ T[:, :3]; rho = np.hypot(p[:, 0], p[:, 2]); m = (np.abs(p[:, 1]) < .03) & (lw < .35); o = np.maximum(rho - R - np.maximum(np.abs(p[:, 1]) - .03, 0) * 1.3, 0); after = rho - o * (1 - ss(.12, .26, rho - R)); an = np.degrees(np.arctan2(p[:, 0], p[:, 2]))
            far = [after[m & (np.abs((an - a + 180) % 360 - 180) < 15)].max(initial=0) for a in range(-60, 61, 30)]; raw = [rho[m & (np.abs((an - a + 180) % 360 - 180) < 15)].max(initial=0) for a in range(-180, 180, 30)]
            low = T[1, 3] - R * np.hypot(T[1, 0], T[1, 2]); rows.append((n, (after[m & (rho - R < .14)] - R).max(initial=0) * 1000, (R - min(far)) * 1000, low, ' '.join('--' if not x else '%02.0f' % (x * 100) for x in raw)))
        print(key, 'R', R)
        for x in rows:
            if 'full' in sys.argv or x[1] > 8 or x[2] > 45 or x[3] < .03 or x[0][-1] == '1' and x[0].split()[0] in ('sit', 'stand', 'eat', 'loaf', 'sleep'): print('   %-12s fur over %4.0f mm  air %4.0f mm  lowest %.2f   room %s' % x)
if __name__ == '__main__':
    a = sys.argv[1:]
    if a[0] == 'rings': rings()
    else: ids = [x for x in a[1:] if x != 'nomask'] or list(FIT['cover']); poke(ids, 'nomask' not in a)
