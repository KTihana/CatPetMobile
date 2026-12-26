"""Pictures for the walls. The prints themselves are drawn by tools/paint_art.py (build/prints/*.png); here they get paper, frames and tape."""
import os
from prop import *
from PIL import Image
from scipy.ndimage import map_coordinates
P_ = {}
def prop(f): P_[f.__name__] = f; return f
_im = {}
def picture(name, w, h, x=0, y=0):
    """fn for loft and part: looks the print up at every point of a w x h (half sizes) sheet."""
    def g(P, N, c):
        if name not in _im:
            f = f'build/prints/{name}.png'
            if not os.path.exists(f): sys.exit(f'first: python tools/paint_art.py {name}')
            a = Image.open(f); k = 900 / max(a.size); _im[name] = np.asarray(a.resize((int(a.width * k), int(a.height * k)), Image.LANCZOS), float) / 255
        a = _im[name]; u = np.clip((P[:, 0] - x) / w * .5 + .5, 0, 1) * (a.shape[1] - 1); v = np.clip(.5 - (P[:, 1] - y) / h * .5, 0, 1) * (a.shape[0] - 1)
        return np.stack([map_coordinates(a[..., i], [v, u], order=1) for i in range(3)], 1) if len(P) else c
    return g
def front(fn, side): return lambda P, N, c: np.where((N[:, 2] > .5)[:, None], fn(P, N, c), hx(side))
def framed(id, name, w, h, col, fr=.032, gloss=0, corners=None, wood_=None):
    s = Prop(id, .022, 1024, .9, .028); s.loft(rrect(w, h, .004, 1), bev(.010, .003), 'f6ecd8', (0, 0, .031), None, 'art', front(picture(name, w - .006, h - .006), 'f6ecd8'), flow=(1, .4, 0))
    s.part('frame', lambda p: np.maximum(box(p, (0, 0, .024), (w + fr, h + fr, .024), .012), -box(p, (0, 0, .067), (w - .008, h - .008, .04), .004)), col, gloss=gloss, fn=wood_, flow=lambda P, N: np.where(np.abs(P[:, :1]) > w - .01, [[0, 1., 0]], [[1., 0, 0]]))
    for x in (1, -1):
        for y in (1, -1):
            s.pen([(x * (w - .006), y * (h - .006), .049), (x * (w + fr - .004), y * (h + fr - .004), .049)], .004)
            if corners: s.part('c%d%d' % (x, y), lambda p, x=x, y=y: ellipsoid(p, (x * (w + fr * .5), y * (h + fr * .5), .048), (.017, .017, .012)), corners, gloss=.8, fine=.009, hard=False)
    return s
def sheet_(id, name, w, h, tapes, bend=.02, extra=None):
    """A loose paper print held by tape."""
    s = Prop(id, .02, 1024, .8, .028); m, n = 25, 33; G = np.zeros((m, n, 3))
    for i in range(m):
        for j in range(n): a, b = i / (m - 1) * 2 - 1, j / (n - 1) * 2 - 1; G[i, j] = (a * w, b * h, .012 + bend * (max(0, a * .9 - b * 1.0 - .9)) ** 2 * 1.6 + .004 * abs(b) ** 3)
    pic = picture(name, w, h); s.sheet(G, .007, 'f6ecd8', 'art', (1, .3, 0), lambda P, N, c, st: np.where((N[:, 2] > .2)[:, None], pic(P, N, c), hx('f6ecd8')))
    for k, (x, y, a, c, c2) in enumerate(tapes): R = rz(a); s.loft(rrect(.050, .017, .002, 1), bev(.003, .001), c, (x, y, .024), R, 'tape%d' % k, lambda P, N, q, c2=c2: mixc(q, hx(c2), 1. * (np.mod((P[:, 0] + P[:, 1]) / .018, 1) < .42)), .2, ink=.7)
    return s
@prop
def post_jdm(): return framed('post_jdm', 'jdm', .36, .259, '262030', .024, .5)
@prop
def post_supercar(): return framed('post_supercar', 'supercar', .36, .259, 'e9e4ee', .026, .6)
@prop
def post_album(): return framed('post_album', 'album', .245, .245, 'cfd6e8', .030, .9)
@prop
def post_wave(): return framed('post_wave', 'wave', .365, .270, '8a5a38', .026, 0, wood_=wood(0))
@prop
def post_blueprint(): return framed('post_blueprint', 'blueprint', .36, .259, '8a4a2c', .034, .3, 'e2ac48', wood(0))
@prop
def post_starmap(): return framed('post_starmap', 'starmap', .243, .320, 'd9a441', .032, .8, 'f3cf7a')
@prop
def post_zine(): return sheet_('post_zine', 'zine', .237, .320, [(-.20, .305, .7, 'f7a8c4', 'fff4ee'), (.20, .305, -.7, 'f2c53a', '2a2436'), (-.20, -.305, -.75, '8fdcc0', 'fffaf0')])
@prop
def post_botanic():
    """A linen school chart between two wooden rails."""
    w, h = .245, .331; s = Prop('post_botanic', .02, 1024, .9, .028); s.loft(rrect(w, h, .003, 1), bev(.006, .002), 'f4e8cc', (0, 0, .020), None, 'art', front(picture('botanic', w, h), 'f4e8cc'), flow=(1, .3, 0))
    for y in (h, -h):
        s.part('r%d' % (y > 0), lambda p, y=y: box(p, (0, y, .024), (w + .030, .018, .017), .012), '9c6a3e', fn=wood(0), flow=(1, 0, 0), fine=.012, hard=False)
        for x in (1, -1): s.part('k%d%d' % (y > 0, x), lambda p, x=x, y=y: ellipsoid(p, (x * (w + .040), y, .024), (.018, .020, .018)), '6b4230', fine=.010, hard=False)
    for x in (1, -1): s.sheet(tube(curve([(x * .16, h + .012, .024), (x * .08, h + .070, .022), (0, h + .122, .018)], 10), .0055, 8), 0.001, 'c9a877', 'cord', wrap=True, ink=.6)
    s.part('nail', lambda p: ellipsoid(p, (0, h + .126, .020), (.015, .015, .015)), 'e2ac48', gloss=.8, fine=.008, hard=False); return s
# ------------------------------------------------------------------ the first prints, redrawn
@prop
def post_cat(): return framed('post_cat', 'portrait', .25, .3205, 'e2ac48', .034, .6)
@prop
def post_moon(): return framed('post_moon', 'moonlit', .236, .3105, '6b4a34', .034, 0, wood_=wood(0))
@prop
def post_ghost(): return framed('post_ghost', 'gig', .236, .3105, '241c2c', .030, .3)
@prop
def post_star(): return framed('post_star', 'chrome', .246, .3075, 'cfd6e4', .032, .9)
@prop
def post_vinyl():
    """Three records and a sleeve, hung on brackets."""
    s = Prop('post_vinyl', .022, 1024, .9, 0)
    def grooves(lab, dot): 
        def g(P, N, c): r_ = np.hypot(P[:, 0], P[:, 1]); an = np.arctan2(P[:, 0], P[:, 1]); c = mixc(c, hx('4a4456'), .7 * (np.mod(r_ / .010, 1) < .25) * (r_ > .068)); c = mixc(c, hx('9a96b8'), .60 * (np.abs(np.mod(an + .7, np.pi) - .3) < .16) * (r_ > .070) * (r_ < .172)); c = mixc(c, hx(lab), ss(.066, .063, r_)); c = mixc(c, hx(dot), 1. * (np.abs(np.mod(an / (2 * np.pi) * 8, 1) - .5) < .22) * (r_ < .054) * (r_ > .036)); return mixc(c, INK, ss(.0085, .007, r_) + ss(.003, .0015, np.abs(r_ - .066)))
        return g
    for i, (x, y, lab, dot) in enumerate([(-.21, .13, 'd9484a', 'f7c85a'), (.22, .17, 'f2b23c', 'c94f4a'), (.20, -.20, '3fa59a', 'fdf0d8')]): s.loft(circ(.185, 56), bev(.010, .006), '1d1a26', (x, y, .028), None, 'rec%d' % i, grooves(lab, dot), .35)
    s.loft(rrect(.185, .185, .005, 2), bev(.011, .003), 'fdf0d8', (-.20, -.255, .023), None, 'sleeve', front(picture('sleeve', .185, .185), 'fdf0d8'))
    for i, (x, y) in enumerate([(-.21, -.055), (.22, -.015), (.20, -.385), (-.20, -.445)]): s.part('br%d' % i, lambda p, x=x, y=y: smin(box(p, (x, y, .025), (.028, .010, .025), .006), box(p, (x, y + .012, .046), (.028, .016, .006), .004), .006), 'd9a43a', gloss=.7, hard=False, fine=.010)
    return s
@prop
def post_deck():
    """Two skateboard decks, graphics out."""
    s = Prop('post_deck', .024, 1024, .9, .02)
    cap = [(.115 * math.cos(a), .29 + .115 * math.sin(a)) for a in np.linspace(0, math.pi, 17)]; side = [(-.115, y) for y in np.linspace(.29, -.29, 11)[1:-1]]; O = np.array(cap + side); O = np.concatenate([O, -O])
    for x, t, name in ((-.17, .06, 'deck_a'), (.17, -.05, 'deck_b')):
        s.loft(O, bev(.013, .006), 'c98d52', (x, 0, .055), rz(t), name, front(picture(name, .146, .405), 'c98d52')); Pm = s.sheets[-1]['mesh'][0]; q = (Pm - [x, 0, .055]) @ rz(t); Pm[:, 2] -= .16 * np.clip(np.abs(q[:, 1]) - .28, 0, 1) ** 1.2 * 1.6
        for yy in (.20, -.20):
            for k in range(4): c = np.array([.024 if k % 2 else -.024, yy + (.03 if k > 1 else -.03), 0]) @ rz(t).T; s.part('b%s%d%d' % (name, yy > 0, k), lambda p, cx=x + c[0], cy=c[1]: ellipsoid(p, (cx, cy, .068), (.009, .009, .006)), 'cfd3dc', gloss=.8, fine=.007, hard=False)
    return s
