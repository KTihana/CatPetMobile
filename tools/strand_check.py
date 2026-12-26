"""The long necklace row as a rope that rests on the cat: finds the balls that stand in for the body (python tools/strand_check.py fit -> wear_fit.json)
and measures the rope against the real skin in every pose (python tools/strand_check.py). Same sums as Cat3D._strand in src/cat.gd."""
import sys, json, numpy as np
sys.path.insert(0, 'tools'); from fit_check import Skin, J, FIT, M, cKDTree
WANT = {'Neck': 5, 'Chest': 9, 'Spine_02': 5, 'Shoulder_L': 3, 'Shoulder_R': 3, 'UpperArm_L': 3, 'UpperArm_R': 3, 'Forearm_L': 2, 'Forearm_R': 2, 'FrontPaw_L': 1, 'FrontPaw_R': 1}
PAD = .018                             # balls touch the skin from inside, so between them the fur stands out this much further
N, SAG, BEAD = 16, .175, .024          # links, how far the front hangs on a grown cat, half a bead
def balls(key):
    """Balls that touch the skin from inside, in rest place, one bone each."""
    b = Skin(f'build/art/cat_{key}.npz'); top = b.bi[np.arange(len(b.bi)), b.bw.argmax(1)]; out = []
    for n, k in WANT.items():
        m = (top == b.names.index(n)) & (b.bw.max(1) > .5)
        if m.sum() < 12: m = top == b.names.index(n)
        P, Nn = b.P[m], b.N[m]
        if len(P) < 8: continue
        c = P[np.linspace(0, len(P) - 1, k).astype(int)]
        for _ in range(12): a = np.linalg.norm(P[:, None] - c[None], axis=2).argmin(1); c = np.stack([P[a == i].mean(0) if (a == i).any() else c[i] for i in range(k)])
        for i in range(k):
            q, w = P[a == i], Nn[a == i]
            if len(q) < 6: continue
            A = np.zeros((3 * len(q), 4)); A[:, :3] = np.tile(np.eye(3), (len(q), 1)); A[:, 3] = w.reshape(-1); s = np.linalg.lstsq(A, q.reshape(-1), rcond=None)[0]; r = float(np.clip(s[3], .03, .22)); ce = (q - w * r).mean(0); r += float(np.percentile(np.linalg.norm(q - ce, axis=1) - r, 70)); out.append([n] + [round(float(x), 4) for x in ce] + [round(r, 4)])
    return out
def rope(R, T, C, rad, sag, tries=4):
    """The back lies beside the short row, the front sags straight down; then everything is pushed out of the body, off the neck and up from the floor."""
    a = np.arange(N) * 2 * np.pi / N; d = np.stack([np.sin(a), 0 * a, np.cos(a)], 1); r = R + BEAD; w = np.clip((np.cos(a) + .35) / 1.35, 0, 1); w = w * w * (3 - 2 * w); P = (d * r * (1 + .10 * w)[:, None] + np.array([0, -.035, 0])) @ T[:, :3].T + T[:, 3]; P[:, 1] -= sag * w; B0 = P.copy()
    for _ in range(tries):
        q = P[:, None] - C[None]; l = np.linalg.norm(q, axis=2); over = rad[None] + BEAD - l; k = over.argmax(1); i = np.arange(N); o = np.maximum(over[i, k], 0) * (w > .02); P = P + q[i, k] / np.maximum(l[i, k], 1e-6)[:, None] * o[:, None]
        p = (P - T[:, 3]) @ T[:, :3]; h = np.hypot(p[:, 0], p[:, 2]); m = (np.abs(p[:, 1]) < .06) & (h < r); P[m] += ((p * [1, 0, 1])[m] * (r / np.maximum(h[m], 1e-6) - 1)[:, None]) @ T[:, :3].T
        P[:, 1] = np.maximum(P[:, 1], BEAD)
        s_ = (np.roll(P, 1, 0) + np.roll(P, -1, 0)) / 2 - P; P = P + s_ * .25 * (w > .02)[:, None]          # neighbours pull each other smooth
    K = np.concatenate([P[N // 2:], P[:N // 2 + 1]]); l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(K, axis=0), axis=1))]; at = np.linspace(0, l[-1], N + 1)[:-1]; P = np.roll(np.stack([np.interp(at, l, K[:, i]) for i in range(3)], 1), N // 2, 0)          # links evenly spaced from the nape
    P[:, 1] = np.maximum(P[:, 1], BEAD); e = np.linalg.norm(np.roll(P, -1, 0) - P, axis=1); return P, l[-1] / N
def run(full):
    for key in J:
        b = Skin(f'build/art/cat_{key}.npz'); B = FIT['balls'][key]; R = FIT['ring'][key]; body = ~np.isin(b.bi[np.arange(len(b.bi)), b.bw.argmax(1)], [i for i, n in enumerate(b.names) if n.startswith(('Head', 'Ear', 'Tail'))]); rows = []
        for n, q in J[key].items():
            T = M(q['ring']); C = np.array([M(q[x[0]])[:, :3] @ x[1:4] + M(q[x[0]])[:, 3] for x in B]); P, L = rope(R, T, C, np.array([x[4] for x in B]), SAG * {'k': .60, 't': .86, 'a': 1}[key[0]]); S, Nn = b.pose(q); S, Nn = S[body], Nn[body]
            X = np.concatenate([P * (1 - t) + np.roll(P, -1, 0) * t for t in (0, .5)]); d, i = cKDTree(S).query(X); s = ((X - S[i]) * Nn[i]).sum(1); p = (X - T[:, 3]) @ T[:, :3]; low = np.abs(p[:, 1]) > .05      # the fur gives way at the ring itself
            free = np.minimum(d, X[:, 1]); up = (X[:, 1] - T[1, 3])[free > .10].max(initial=-9); st = L * N / (2 * np.pi * (R + BEAD)); rows.append((n, -min(0, s[low].min(initial=0)) * 1000, 0 if up < .02 else up * 1000, (T[1, 3] - P[:, 1].min()) * 1000, P[:, 1].min(), st))
        r = np.array([x[1:] for x in rows]); print('%-13s poses %d  sunk into the skin: median %.0f, worst %.0f mm (%s)   standing up in the air: worst %.0f mm (%s)   longest strand %.2f x the ring, shortest %.2f' % (key, len(rows), np.median(r[:, 0]), r[:, 0].max(), rows[r[:, 0].argmax()][0], r[:, 1].max(), rows[r[:, 1].argmax()][0], r[:, 4].max(), r[:, 4].min()))
        for x in rows:
            if full or x[0].endswith('0.1') and x[0].split()[0] in ('sit', 'sleep', 'loaf', 'stand', 'eat', 'roll'): print('     %-10s sunk %3.0f   in the air %3.0f   hangs %3.0f mm below the ring, lowest %.2f' % x[:5])
if __name__ == '__main__':
    p = 'assets/models/wear_fit.json'
    if 'fit' in sys.argv: FIT['balls'] = {k: [x[:4] + [round(x[4] + PAD, 4)] for x in balls(k)] for k in J}; json.dump(FIT, open(p, 'w')); print({k: len(v) for k, v in FIT['balls'].items()})
    run('full' in sys.argv)
