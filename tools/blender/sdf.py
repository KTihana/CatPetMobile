"""Clay for the asset builder: shapes as distance fields, melted together, then turned into one quad mesh.
Everything melted in one field comes out as ONE continuous watertight surface, so there are no seams to hide."""
import numpy as np
F = np.float32
def v(*a): return np.array(a, F)
def smin(a, b, k):                       # soft union: k is the width of the blend
    h = np.clip(k - np.abs(a - b), 0, None) / k
    return np.minimum(a, b) - h * h * h * k / 6
def smax(a, b, k): return -smin(-a, -b, k)
def length(p): return np.sqrt((p * p).sum(-1))
def ellipsoid(p, c, r, R=None):
    q = p - v(*c)
    if R is not None: q = q @ np.asarray(R, F)
    r = v(*r); k0 = length(q / r); k1 = length(q / (r * r))
    return np.where(k1 > 1e-6, k0 * (k0 - 1) / np.maximum(k1, 1e-6), -r.min())
def capsule(p, a, b, ra, rb=None, ease=False):
    a, b = v(*a), v(*b); rb = ra if rb is None else rb
    ab = b - a; t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    s = t * t * (3 - 2 * t) if ease else t
    return length(p - a - t[..., None] * ab) - (ra + (rb - ra) * s)
def chain(p, P, R, k=0.02):
    """A soft tube through points P with radii R."""
    d = None
    for i in range(len(P) - 1):
        c = capsule(p, P[i], P[i + 1], R[i], R[i + 1]); d = c if d is None else smin(d, c, k)
    return d
def box(p, c, h, r=0.0, R=None):
    q = p - v(*c)
    if R is not None: q = q @ np.asarray(R, F)
    q = np.abs(q) - (v(*h) - r)
    return length(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - r
def cylinder(p, c, r, h, round_=0.0, axis=2):
    q = p - v(*c); i = [x for x in range(3) if x != axis]
    a = np.sqrt(q[..., i[0]] ** 2 + q[..., i[1]] ** 2) - (r - round_); b = np.abs(q[..., axis]) - (h - round_)
    return np.minimum(np.maximum(a, b), 0) + np.sqrt(np.maximum(a, 0) ** 2 + np.maximum(b, 0) ** 2) - round_
def torus(p, c, R, r, axis=2):
    q = p - v(*c); i = [x for x in range(3) if x != axis]
    return np.sqrt((np.sqrt(q[..., i[0]] ** 2 + q[..., i[1]] ** 2) - R) ** 2 + q[..., axis] ** 2) - r

def mesh(f, lo, hi, h, smooth=2, snap=3):
    """Surface nets: quads around every place the field changes sign, then pulled exactly onto the surface."""
    lo, hi = np.array(lo, F), np.array(hi, F)
    n = np.ceil((hi - lo) / h).astype(int) + 1
    ax = [lo[i] + h * np.arange(n[i], dtype=F) for i in range(3)]
    D = np.empty(n, F)
    for i in range(0, n[0], 8):          # in slices, to stay small in memory
        g = np.stack(np.meshgrid(ax[0][i:i + 8], ax[1], ax[2], indexing='ij'), -1); D[i:i + 8] = f(g)
    I = D < 0
    c = [I[x:n[0] - 1 + x, y:n[1] - 1 + y, z:n[2] - 1 + z] for x in (0, 1) for y in (0, 1) for z in (0, 1)]
    s = sum(a.astype(np.int8) for a in c); cell = (s > 0) & (s < 8)
    idx = -np.ones(cell.shape, np.int64); C = np.argwhere(cell); idx[cell] = np.arange(len(C))
    off = np.array([(x, y, z) for x in (0, 1) for y in (0, 1) for z in (0, 1)])
    val = np.stack([D[C[:, 0] + o[0], C[:, 1] + o[1], C[:, 2] + o[2]] for o in off], 1)
    P = np.zeros((len(C), 3)); W = np.zeros(len(C))
    for a in range(8):
        for b in range(a + 1, 8):
            if np.abs(off[a] - off[b]).sum() != 1: continue
            m = (val[:, a] < 0) != (val[:, b] < 0); t = val[:, a] / np.where(m, val[:, a] - val[:, b], 1)
            P += np.where(m[:, None], off[a] + t[:, None] * (off[b] - off[a]), 0); W += m
    P = lo + (C + P / W[:, None]) * h
    Q = []
    for d in range(3):
        u, w = (d + 1) % 3, (d + 2) % 3
        sl = [slice(1, m - 1) for m in n]; sl[d] = slice(0, n[d] - 1); s2 = list(sl); s2[d] = slice(1, n[d])
        A, B = I[tuple(sl)], I[tuple(s2)]; e = np.argwhere(A != B); org = np.ones(3, int); org[d] = 0; e = e + org
        def at(du, dw):
            q = e.copy(); q[:, u] -= du; q[:, w] -= dw; return idx[q[:, 0], q[:, 1], q[:, 2]]
        q = np.stack([at(1, 1), at(0, 1), at(0, 0), at(1, 0)], 1); fl = ~A[tuple((e - org).T)]
        q[fl] = q[fl][:, ::-1]; Q.append(q)
    Q = np.concatenate(Q); assert (Q >= 0).all()
    P = P.astype(F); E = np.concatenate([Q[:, [0, 1]], Q[:, [1, 2]], Q[:, [2, 3]], Q[:, [3, 0]]])
    for it in range(smooth):             # even out the quads, then back onto the surface
        S = np.zeros_like(P); K = np.zeros(len(P), F)
        np.add.at(S, E[:, 0], P[E[:, 1]]); np.add.at(S, E[:, 1], P[E[:, 0]]); np.add.at(K, E[:, 0], 1); np.add.at(K, E[:, 1], 1)
        P = P * 0.4 + 0.6 * S / K[:, None]; P = project(f, P, h, snap)
    return P, Q
def grad(f, P, e):
    G = np.stack([f(P + v(*(e * (np.arange(3) == i)))) - f(P - v(*(e * (np.arange(3) == i)))) for i in range(3)], -1) / (2 * e)
    return G
def project(f, P, h, steps):
    for _ in range(steps):
        G = grad(f, P, h * 0.25); P = P - (np.clip(f(P), -h, h) / np.maximum((G * G).sum(-1), 0.25))[:, None] * G
    return P.astype(F)
def normals(f, P, h):
    G = grad(f, P, h * 0.35); return G / np.maximum(length(G), 1e-6)[:, None]
def check(P, Q):
    """Watertight and in one piece?"""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    E = np.sort(np.concatenate([Q[:, [0, 1]], Q[:, [1, 2]], Q[:, [2, 3]], Q[:, [3, 0]]]), 1)
    _, c = np.unique(E, axis=0, return_counts=True)
    n, _ = connected_components(coo_matrix((np.ones(len(E)), (E[:, 0], E[:, 1])), (len(P), len(P))))
    return dict(verts=len(P), quads=len(Q), open_edges=int((c % 2).sum()), pieces=int(n))
def largest(P, Q):
    """Drop crumbs: keep the biggest connected piece."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    E = np.concatenate([Q[:, [0, 1]], Q[:, [1, 2]], Q[:, [2, 3]], Q[:, [3, 0]]])
    _, l = connected_components(coo_matrix((np.ones(len(E)), (E[:, 0], E[:, 1])), (len(P), len(P))))
    k = l == np.bincount(l).argmax(); m = np.cumsum(k) - 1
    return P[k], m[Q[k[Q[:, 0]]]]
def occlusion(f, P, N, reach=.16, n=6):
    """How shut-in each point is, straight from the field: 1 open, 0 deep crevice."""
    o = np.zeros(len(P), F)
    for i in range(1, n + 1):
        h = reach * (i / n) ** 1.5; o += np.clip(h - f(P + N * h), 0, h) / h / n
    return np.clip(1 - 1.25 * o, 0, 1)
def blur(P, Q, X, it, keep=None):
    E = np.concatenate([Q[:, [0, 1]], Q[:, [1, 2]], Q[:, [2, 3]], Q[:, [3, 0]]]); K = np.zeros(len(P)); np.add.at(K, E[:, 0], 1); np.add.at(K, E[:, 1], 1)
    from scipy.sparse import coo_matrix
    A = coo_matrix((np.ones(len(E)), (E[:, 0], E[:, 1])), (len(P), len(P))); A = (A + A.T).tocsr()
    for _ in range(it):
        Y = .5 * X + .5 * (A @ X) / (K[:, None] if X.ndim > 1 else K)
        X = Y if keep is None else np.where(keep[:, None] if X.ndim > 1 else keep, X, Y)
    return X
