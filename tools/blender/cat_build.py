"""Clay -> mesh, bones, weights, shape keys, vertex paint. Writes build/art/cat_<stage>_<var>.npz for blender_export.py."""
import json
from cat_shape import *
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def bones(I):
    """name, parent, head, tail. Same joints as Rig in src/rig.gd."""
    S, P, J, H, h = I['S'], I['P'], I['J'], I['H'], I['S']['head']; sp = spline(P['spine'], 4); T = I['tail']; B = [('Root', None, V(0, 0, 0), V(0, 0, .1))]
    def add(n, p, a, b): B.append((n, p, np.array(a, float), np.array(b, float)))
    add('Pelvis', 'Root', sp[0], sp[1]); add('Spine_01', 'Pelvis', sp[1], sp[2]); add('Spine_02', 'Spine_01', sp[2], sp[3]); add('Chest', 'Spine_02', sp[3], I['nb'] + V(.04, 0, .03))
    add('Neck', 'Chest', I['nb'], I['nt']); add('Head', 'Neck', H, H + V(0, 0, h * .9))
    for s, n in ((1, 'L'), (-1, 'R')): e = I['ears'][s]; add('Ear_' + n, 'Head', e['base'], e['base'] + e['U'] * S['ear'])
    for n, at, d in (('Head', V(0, 0, h * .8), V(0, 0, .1)), ('Face', V(h * .9, 0, 0), V(.1, 0, 0))): add('Mount_' + n, 'Head', H + at, H + at + d)
    add('Mount_Neck', 'Neck', I['nb'], I['nb'] + V(0, 0, .1)); add('Mount_Back', 'Spine_02', sp[2] + V(0, 0, S['r']), sp[2] + V(0, 0, S['r'] + .1))
    for i in range(6): add('Tail_%02d' % (i + 1), 'Pelvis' if i == 0 else 'Tail_%02d' % i, T[i], T[i + 1])
    for k, n in (('fl', 'L'), ('fr', 'R'), ('hl', 'L'), ('hr', 'R')):
        o, kn, ank, paw = J[k]; nm = ('Shoulder', 'UpperArm', 'Forearm', 'FrontPaw') if k[0] == 'f' else ('Thigh', 'Shin', 'Hock', 'BackPaw'); par = 'Chest' if k[0] == 'f' else 'Pelvis'
        if k[0] == 'f': seg = [(o + V(0, 0, .04), o), (o, kn), (kn, ank), (ank, paw + V(.08, 0, 0))]
        else: seg = [(o, kn), (kn, ank), (ank, ank + V(.01, 0, -.03)), (paw, paw + V(.08, 0, 0))]
        for m, (a, b) in zip(nm, seg): add(m + '_' + n, par, a, b); par = m + '_' + n
    return B
def along(p, P):
    """Position along a polyline, in joints: 0 at the first, 1 at the second..."""
    best = np.full(len(p), 9., F); t = np.zeros(len(p), F)
    for i in range(len(P) - 1):
        a, b = v(*P[i]), v(*P[i + 1]); u = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1); d = length(p - a - u[:, None] * (b - a)); m = d < best; best[m] = d[m]; t[m] = i + u[m]
    return t
def lerp_chain(t, n):
    W = np.zeros((len(t), n), F); i = np.clip(t.astype(int), 0, n - 2); g = np.clip(t - i, 0, 1); g = g * g * (3 - 2 * g); W[np.arange(len(t)), i] = 1 - g; W[np.arange(len(t)), i + 1] += g; return W
def weights(f, P, Q, names):
    I = f.info; S, J, H = I['S'], I['J'], I['H']; a = f.parts(P); ix = {n: i for i, n in enumerate(names)}; W = np.zeros((len(P), len(names)), F)
    G = {k: a[k] for k in a}; m = np.min(list(G.values()), 0)
    tau = dict(torso=.040, head=.026, tail=.020); s = {k: np.exp(-np.clip(G[k] - m, 0, 1) / tau.get(k, .034)) for k in G}; tot = sum(s.values()); s = {k: s[k] / tot for k in s}
    sp = spline(I['P']['spine'], 4); st = lerp_chain(along(P, sp), 4)
    ax = v(*(I['nt'] - I['nb'])); L = np.sqrt(ax @ ax); up = np.where(P[:, 0] > I['ch'][0] - S['r'] * .9, ((P - v(*I['nb'])) @ ax) / (L * L), -9)   # how far up the neck
    c2n = ss(-.35, .35, up); n2h = ss(.30, 1.05, up)
    body = np.zeros((len(P), 6), F); body[:, :4] = st * (1 - c2n)[:, None]; body[:, 4] = c2n * (1 - n2h); body[:, 5] = c2n * n2h
    for j, n in enumerate(('Pelvis', 'Spine_01', 'Spine_02', 'Chest', 'Neck', 'Head')): W[:, ix[n]] += s['torso'] * body[:, j]
    W[:, ix['Head']] += s['head']
    tl = lerp_chain(np.clip(along(P, I['tail']) - .15, 0, 5), 6)
    for j in range(6): W[:, ix['Tail_%02d' % (j + 1)]] += s['tail'] * tl[:, j]
    for k, n in (('fl', 'L'), ('fr', 'R'), ('hl', 'L'), ('hr', 'R')):
        o, kn, ank, paw = J[k]; t = along(P, [o + V(0, 0, .10), o, kn, ank, paw])
        c = lerp_chain(np.clip(t - .55, 0, 3) if k[0] == 'f' else np.clip(t - 1.1, 0, 3), 4)
        if k[0] == 'h': c = lerp_chain(np.clip(t - 1.45, 0, 3), 4)
        nm = ('Shoulder', 'UpperArm', 'Forearm', 'FrontPaw') if k[0] == 'f' else ('Thigh', 'Shin', 'Hock', 'BackPaw')
        for j, x in enumerate(nm): W[:, ix[x + '_' + n]] += s[k] * c[:, j]
    rigid = W[:, ix['Head']] > .97; W = blur(P, Q, W, 7, rigid)
    for s_, n in ((1, 'L'), (-1, 'R')):
        e = I['ears'][s_]; q = P - v(*e['base']); u = q @ v(*e['U']); g = ss(.02, .55 * S['ear'], u) * (np.abs(q @ v(*e['A'])) < S['ear'] * 1.1) * (s['head'] > .2) * (P[:, 1] * s_ > 0)
        W[:, ix['Ear_' + n]] = g * W[:, ix['Head']]; W[:, ix['Head']] *= 1 - g
    return W
def four(W):
    o = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, o, 1); w[w < .004] = 0; return o, w / w.sum(1, keepdims=True)
def keys(f, P, N, sp):
    """Expression shape keys, as offsets."""
    I = f.info; S, H, h = I['S'], I['H'], I['S']['head']; K = {k: np.zeros_like(P) for k in ('ear_droop', 'ear_perk', 'ear_back', 'cheek_puff', 'squash_wide')}
    hw = ss(.04, -.01, f.parts(P)['head']); q = (P - v(*H)) / h
    for s in (1, -1):
        e = I['ears'][s]; r = P - v(*e['base']); U, A, T = [v(*e[k]) for k in 'UAT']; u = np.clip(r @ U, 0, None) * (P[:, 1] * s > 0) * (np.abs(r @ A) < S['ear'] * 1.1) * (np.linalg.norm(r, axis=1) < S['ear'] * 1.7); g = ss(0, S['ear'] * .5, u); un = u / S['ear']
        out = v(0, s, 0)
        def turn(axis, ang):                                             # swing the ear about its root, more towards the tip
            a = ang * g; k = axis / np.sqrt(axis @ axis); c, si = np.cos(a)[:, None], np.sin(a)[:, None]; return r * c + np.cross(k, r) * si + k * (r @ k)[:, None] * (1 - c) - r
        K['ear_droop'] += turn(v(1, 0, 0), -s * 1.05) - v(0, 0, 1) * (un * .02 * g)[:, None]
        K['ear_back'] += turn(v(0, 1, 0), -.75) + turn(v(1, 0, 0), -s * .42)
        K['ear_perk'] += (U * (.14 * u * g)[:, None]) + turn(v(1, 0, 0), s * .12)
        c = np.exp(-((q[:, 0] - .55) / .45) ** 2 - ((q[:, 1] - s * .62) / .34) ** 2 - ((q[:, 2] + .32) / .30) ** 2) * hw
        K['cheek_puff'] += (v(.10, s * .16, .03) * h)[None] * c[:, None]
    ear_off = np.clip((q[:, 2] - .5) / .4, 0, 1)
    K['squash_wide'] += np.stack([q[:, 0] * .05, q[:, 1] * .09, np.where(q[:, 2] < .9, -q[:, 2] * .10, -.09)], 1) * h * hw[:, None]
    K['belly'] = N * (S['r'] * .2 * sp)[:, None]                              # breathing in, sitting plump
    return K
def build(stage, var, out='build/art'):
    f = field(stage, var); k = .85 if stage == 'kitten' else 1; res = RES * k
    P, Q = mesh(f, f.lo, f.hi, res); P, Q = largest(P, Q); c = check(P, Q); assert c['open_edges'] == 0 and c['pieces'] == 1, c
    N = normals(f, P, res); I = f.info; S, H, h = I['S'], I['H'], I['S']['head']; B = bones(I); names = [b[0] for b in B]; W = weights(f, P, Q, names); bi, bw = four(W); a = f.parts(P)
    q = (P - v(*H)) / h; ao = occlusion(f, P, N); line = np.ones(len(P), F)
    earz = np.max([W[:, names.index('Ear_L')], W[:, names.index('Ear_R')]], 0)
    paw = ss(lerp := .16, .06, P[:, 2]); line = 1 - .42 * paw - .35 * ss(.5, 1, earz)
    cup = np.min([ear(P, S, H, s, var)[1] for s in (1, -1)], 0); inner = ss(.012, -.002, np.abs(cup)) * ss(.02, .2, earz); line *= 1 - .85 * inner
    rim = np.clip(ao * 1.3 - .25, 0, 1) * (1 - .8 * inner)
    face = ss(.05, .45, q[:, 0]) * ss(.03, 0, a['head'] - 0) * ss(.80, .55, q[:, 2]) * ss(-1.02, -.80, q[:, 2]) * (1 - ss(.0, .1, earz))      # where the smooth face normals go
    lim = {n: a[n] for n in a}; part = np.argmin(np.stack([lim[n] for n in ('torso', 'fl', 'fr', 'hl', 'hr', 'tail', 'head')], 1), 1)
    K = keys(f, P, N, W[:, [names.index(n) for n in ('Pelvis', 'Spine_01', 'Spine_02', 'Chest')]].sum(1))
    np.savez_compressed(f'{out}/cat_{stage}_{var}.npz', P=P, Q=Q, N=N, bi=bi, bw=bw, ao=ao, line=line, rim=rim, face=face, head=np.concatenate([q[:, [1, 2, 0]], np.clip(W[:, names.index('Head')] + earz, 0, 1)[:, None]], 1), earz=earz, inner=inner, part=part,
                        tailt=along(P, I['tail']) / 6, names=names, parents=[b[1] or '' for b in B], bh=[b[2] for b in B], bt=[b[3] for b in B], proxy=np.array([H, [I['D']['x'], I['D']['y'], I['D']['z']]]), keys=np.stack(list(K.values())), key_names=list(K))
    print(stage, var, c)
if __name__ == '__main__':
    for a in sys.argv[1:] or ['adult:std', 'adult:fluff']: build(*a.split(':'))
