"""The cat as one lump of clay: head, neck, torso, ears, legs and tail in a single field.
Cat space: x ahead, y left, z up. The rest pose is Poses.stand(), the same numbers the game uses."""
import sys, os, math
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'art_src'))
from catrig import STAGES, spline, bend, V
import poses
from sdf import *
RES = 0.0235
def frame(stage):
    S = STAGES[stage]; p = poses.stand(S); hip, ch = p['spine'][0], p['spine'][-1]; r = S['r']; l = S['leg']; J = {}
    for k in ('fl', 'fr', 'hl', 'hr'):
        s = 1 if k[1] == 'l' else -1; hind = k[0] == 'h'
        o = (hip if hind else ch) + V(0, s * r * .60 * (1.05 if hind else .82), -r * .30); paw = np.array(p[k], float)
        ank = paw + V(-(.06 if hind else .03), 0, .05)
        kn = bend(o, ank, l * .62, l * .66, V(1, s * .25, 0)) if hind else bend(o, ank, l * .60, l * .60, V(-1, 0, -.2))
        J[k] = [o, kn, ank, paw]
    return S, p, J
def head_dims(S): h = S['head']; return dict(x=h * .90, y=h * 1.07, z=h * .93)
def ear(p, S, H, s, var):
    """A curved triangular ear with a scooped front. Local axes: a across, t thickness (forward), u up the ear."""
    h = S['head']; e = S['ear'] * 1.12; hw = e * .64
    base = H + V(-.02 * h, s * .47 * h, .60 * h); tilt = s * .52; back = -.10
    U = V(math.sin(back), math.sin(tilt), math.cos(tilt)); U /= np.linalg.norm(U); A = np.cross(U, V(1, 0, 0)) * -1; A /= np.linalg.norm(A); T = np.cross(A, U); T *= np.sign(T[0])
    q = p - v(*base); a, t, u = q @ v(*A), q @ v(*T), q @ v(*U)
    Ht = e * 1.30
    if var == 'fold':                    # the tip folds forward and down
        k = np.clip(u - e * .52, 0, None); t = t - k * .80; u = u + k * .10
    w = np.clip(u / Ht, -.35, 1); aw = hw * (1 - w) * (1 + .22 * np.sin(np.pi * np.clip(w, 0, 1))) + .020; tw = aw * .50 + .006
    lean = t + .10 * u                                                                           # leans back a touch
    d = (np.sqrt((a / aw) ** 2 + (lean / tw) ** 2) - 1) * np.minimum(aw, tw) * .9
    d = smax(d, u - Ht, .02); d = smax(d, -(u + e * .40), .05)
    w2 = np.clip(u / (Ht * .84), -.35, 1); ai = hw * .74 * (1 - w2) * (1 + .22 * np.sin(np.pi * np.clip(w2, 0, 1))) + .003; ti = ai * .54 + .003; lean = lean + .0                                                                 # the scoop: a smaller cone, pushed forward
    cup = (np.sqrt((a / ai) ** 2 + ((lean - tw * .90) / ti) ** 2) - 1) * np.minimum(ai, ti) * .9
    cup = smax(cup, u - Ht * .84, .01); cup = smax(cup, -(u - e * .10), .06)
    return d, cup, dict(base=base, U=U, A=A, T=T)
def field(stage, var, garment=False):
    S, P, J = frame(stage); r, lr, h = S['r'], S['lr'], S['head']; fl = var == 'fluff'; f = 1.10 if fl else 1.0
    hip, ch = [np.array(P['spine'][i], float) for i in (0, -1)]; H = np.array(P['head'], float); D = head_dims(S)
    nb = ch + V(.02, 0, .04); nt = H + V(-.08 * h, 0, -.55 * h)
    T = np.array(P['tail'], float); tr = S['tr']; tc = spline(np.concatenate([[hip + V(-.02, 0, r * .10)], T]), 15)
    tt = np.linspace(0, 1, 15)
    if var == 'flame': tR = tr * (1.0 + 1.9 * np.sin(np.clip(tt * 1.10 - .08, 0, 1) * math.pi) ** 1.4) * (1 - .72 * tt ** 4)
    elif fl: tR = tr * (1.35 + 1.45 * np.sin(np.clip(tt * .95, 0, 1) * math.pi) ** .8)
    else: tR = tr * (1.12 - .10 * tt + .16 * np.clip((tt - .6) / .4, 0, 1))
    def torso(p):
        d = capsule(p, hip + V(.02, 0, -.01), ch + V(-.05, 0, .0), r * .97 * f, r * .86 * f)
        d = smin(d, ellipsoid(p, hip + V(.03, 0, -.02), (r * 1.06 * f, r * .98 * f, r * 1.02 * f)), .10)       # gumdrop bottom
        d = smin(d, ellipsoid(p, ch + V(.045, 0, -.03), (r * .72 * f, r * .74 * f, r * .84 * f)), .08)         # chest
        return smin(d, capsule(p, nb, nt, r * .66 * f, r * .70 * f), .13)
    def headf(p):
        q = p - v(*H); d = ellipsoid(p, H, (D['x'], D['y'], D['z']))
        for s in (1, -1): d = smin(d, ellipsoid(p, H + V(.16 * h, s * .47 * h, -.32 * h), (.50 * h, .50 * h, .44 * h)), .12)   # soft cheeks
        d = smin(d, ellipsoid(p, H + V(.76 * h, 0, -.33 * h), (.22 * h, .31 * h, .19 * h)), .10)                              # gentle muzzle
        for s in (1, -1):                                                                                                       # cheek tufts
            for j, (yy, zz, ln) in enumerate([(.94, -.50, .13)] if not fl else [(.96, -.26, .20), (.90, -.62, .24)]):
                a = H + V(-.02 * h, s * yy * h * .86, zz * h); b = a + V(-.10 * h, s * ln * h, -ln * .62 * h); d = smin(d, capsule(p, a, b, .20 * h, .085 * h), .10)
        return d
    def legs(p, k):
        o, kn, ank, paw = J[k]; hind = k[0] == 'h'; s = 1 if k[1] == 'l' else -1; g = 1.12 if fl else 1
        d = chain(p, [o, kn, ank], [lr * 1.75 * g, lr * 1.42 * g, lr * 1.04 * g] if hind else [lr * 1.40 * g, lr * 1.16 * g, lr * 1.02 * g], .05)
        c = paw + V(lr * .38, 0, lr * .86 - .05)
        d = smin(d, ellipsoid(p, c, (lr * 1.42 * g, lr * 1.20 * g, lr * .90)), .05)
        d = smax(d, -(p[..., 2] - .006), .02)                                                    # flat soles
        for t in (-1, 1): d = smax(d, -capsule(p, c + V(lr * 1.36, t * lr * .40, -lr * .5), c + V(lr * 1.16, t * lr * .40, lr * .42), .011), .022)      # toe notches
        return d
    def tail(p): return chain(p, tc, tR, .03)
    def tufts(p, d):
        if not fl: return d
        for s in (1, -1):
            for a, b, R in [((.12, .11, .02), (.20, .13, -.13), .085), ((.13, .03, -.05), (.24, .035, -.22), .090), ((.02, .18, -.02), (.06, .24, -.16), .080)]:
                d = smin(d, capsule(p, ch + V(a[0], a[1] * s, a[2]), ch + V(b[0], b[1] * s, b[2]), R, .030), .08)
        return d
    ears = {s: ear(np.zeros((1, 3), F), S, H, s, var)[2] for s in (1, -1)}
    def parts(p):
        o = {'torso': tufts(p, torso(p)), 'head': headf(p), 'tail': tail(p)}
        for k in J: o[k] = legs(p, k)
        return o
    def full(p, ears_=True):
        a = parts(p); d = smin(a['torso'], a['head'], .10)
        for k in J: d = smin(d, a[k], .075)
        d = smin(d, a['tail'], .06)
        if ears_:
            for s in (1, -1):
                e, cup, _ = ear(p, S, H, s, var); d = smin(d, e, .045); d = smax(d, -cup, .020)
        return d
    full.parts = parts; full.info = dict(S=S, P=P, J=J, H=H, D=D, hip=hip, ch=ch, nb=nb, nt=nt, tail=T, ears=ears, var=var, stage=stage)
    b = np.concatenate([T, np.stack(sum(J.values(), []))]); m = tR.max() + .06
    hx = np.array([H - [D['x'] + .1, D['y'] + .22, D['z'] + .1], H + [D['x'] + .2, D['y'] + .22, D['z'] + S['ear'] * 1.5]])
    full.lo = np.minimum(np.minimum(b.min(0) - m, hx[0]), [hip[0] - r * 1.3 - .1, -r * 1.3, 0]); full.lo[2] = -.035
    full.hi = np.maximum(np.maximum(b.max(0) + m, hx[1]), [0, r * 1.3, 0])
    return full
