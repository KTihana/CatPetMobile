"""Finds closed parts whose faces point inwards (they show as flat black with a pale rim):  python tools/inside_out.py [ids]
Reads build/art/<id>.npz; a closed part turned the right way round has a positive volume."""
import sys, glob, os, numpy as np
def check(i, say=True):
    f = f'build/art/{i}.npz'
    if not os.path.exists(f): return 0
    z = np.load(f, allow_pickle=True)
    if 'sheet' not in z.files or 'Q' not in z.files: return 0
    P, Q, S = z['P'], z['Q'], z['sheet']; bad = []
    for u in np.unique(S):
        if u < 0: continue
        q = Q[S[Q[:, 0]] == u]
        if len(q) < 4: continue
        T = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]); c = P[np.unique(q)].mean(0); a, b, d = P[T[:, 0]] - c, P[T[:, 1]] - c, P[T[:, 2]] - c
        n = np.cross(b - a, d - a); v = (a * n).sum() / 6; box = np.ptp(P[np.unique(q)], axis=0).prod()
        w = (n * z['N'][T].mean(1)).sum(1); against = (w < 0).mean()          # faces against their own stored normals
        if v < -.02 * box or against > .6: bad.append((int(u), round(float(v / max(box, 1e-9)), 2), round(float(against), 2)))
    if bad and say: print(f'INSIDE OUT {i}: {len(bad)} parts (part, volume share, faces against normals): {bad[:6]}')
    return len(bad)
if __name__ == '__main__':
    ids = sys.argv[1:] or sorted(os.path.basename(f)[:-4] for f in glob.glob('build/art/*.npz') if not f.endswith('.uv.npz')); print(sum(bool(check(i)) for i in ids), 'of', len(ids), 'models have inside-out parts')
