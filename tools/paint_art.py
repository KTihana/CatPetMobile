"""Prints for the walls, drawn with the icons' ink and gouache:  python tools/paint_art.py jdm wave ...  | all
Each one is saved as build/prints/<name>.png; tools/blender/props_art.py puts it in a frame."""
import sys, os; sys.path.insert(0, 'tools')
from ink_icon import *
from make_ui_icons import cat, flower, spark, paw, pawflat, fish, cloudq, glint
from PIL import ImageFont
ART = {}
def art(w, h, bg, **k):
    def g(f): ART[f.__name__] = (f, w, h, bg, k); return f
    return g
def text(p, t, x, y, size, col='0e0a14', op=1, rot=0, track=0, shadow=None, anchor='mm'):
    """Hand-set lettering with our own type (Lilita One). size in units."""
    f = ImageFont.truetype('assets/fonts/LilitaOne-Regular.ttf', int(size * p.k)); W = sum(f.getlength(c) + track * p.k for c in t); im = Image.new('L', (int(W + size * p.k), int(size * p.k * 1.7))); d = ImageDraw.Draw(im); cx = size * p.k / 2
    for c in t: d.text((cx, im.height / 2), c, font=f, fill=255, anchor='lm'); cx += f.getlength(c) + track * p.k
    im = im.rotate(rot, expand=True, resample=3); L = Image.new('L', (p.W, p.H)); px, py = (x + p.w) * p.k, (p.h - y) * p.k; L.paste(im, (int(px - im.width / 2) if anchor == 'mm' else int(px), int(py - im.height / 2))); q = np.asarray(L) / 255.
    if shadow: s2 = np.roll(q, (int(.012 * p.k), int(.012 * p.k)), (0, 1)); p.col += (hx(shadow) - p.col) * s2[..., None]
    p.col += (hx(col) - p.col) * (q * op)[..., None]
def shut(P): P = np.array(P); return np.r_[P, P[:1]]
def neko(p, x, y, s, col, w=16):
    """The two katakana of 'neko', brushed."""
    f = lambda P: tr(P, x, y, s)
    for P in ([(-.62, .50), (-.52, .40)], [(-.86, .24), (-.30, .28), (-.46, .02), (-.92, -.22)], [(-.60, .04), (-.60, -.56)], [(-.44, -.02), (-.26, -.16)]): p.pen(f(P), w * s / .4, col, taper=.03)
    for P in ([(.16, .26), (.78, .28), (.76, -.44)], [(.12, -.42), (.84, -.40)]): p.pen(f(P), w * s / .4, col, taper=.03)
def grad(p, stops, wob=.03):
    """Painted sky: (height, colour) from bottom to top."""
    y = p.Y + p.noise(60, 5) * wob * .4; c = np.stack([np.interp(y, [a for a, _ in stops], [hx(b)[i] for _, b in stops]) for i in range(3)], -1); C, own, M = p.strokes(0, 26); src = c[np.clip(C[:, 1], 0, p.H - 1), np.clip(C[:, 0], 0, p.W - 1)]; j = np.random.default_rng(2).normal(0, .022, (len(C), 1)); p.col = c + ((src * (1 + j))[own] - c) * (M * .8)[..., None]
def tone(p, q, col, cell=.022, k=.6, rot=45, fade=None):
    """Print dots."""
    a = math.radians(rot); u, v = (p.X * math.cos(a) + p.Y * math.sin(a)) / cell, (-p.X * math.sin(a) + p.Y * math.cos(a)) / cell; d = np.hypot(u - np.floor(u) - .5, v - np.floor(v) - .5); r = k * .7 if fade is None else np.clip(fade, 0, 1) * .72; p.fill(q & (d < r), col)
def flat(p, q, col, **k): return p.add(q, col, puff=k.pop('puff', 0), cast=k.pop('cast', 0), rim=k.pop('rim', 0), **k)
def border(p, m, col, line=6):
    q = (np.abs(p.X) > p.w - m) | (np.abs(p.Y) > p.h - m); C, own, M = p.strokes(0, 26); p.col = np.where(q[..., None], hx(col) * (1 + np.random.default_rng(3).normal(0, .012, (len(C), 1)))[own], p.col); w, h = p.w - m, p.h - m; p.pen([(-w, -h), (w, -h), (w, h), (-w, h), (-w, -h)], line, taper=0)
def wheel(p, x, y, r, rim='e8e4ee', spokes=5):
    flat(p, p.m(ell(x, y, r)), '2a2436', puff=30, ink=.8); flat(p, p.m(ell(x, y, r * .68)), rim, puff=40, ink=.7)
    for i in range(spokes): a = 2 * math.pi * i / spokes + .3; p.pen([(x + r * .18 * math.cos(a + .5), y + r * .18 * math.sin(a + .5)), (x + r * .60 * math.cos(a + .32), y + r * .60 * math.sin(a + .32))], r * 62, '3a3148', taper=0); 
    p.dot(x, y, r * .15, col='3a3148')
# ------------------------------------------------------------------ the new prints
@art(1, .72, '1b1740', line=.8)
def jdm(p):
    """A night-time drift past the harbour lights."""
    grad(p, [(-.72, 'e0567f'), (-.15, '8d3f8f'), (.25, '3a2a72'), (.72, '15143a')]); r = np.random.default_rng(3); sun = p.m(ell(.30, .20, .43)); flat(p, sun, 'ff7a5c', grad='ffd15c', ink=0)
    for i in range(5): p.fill(sun & (np.abs(p.Y + .10 - i * .085) < .017 - i * .0024), '8d3f8f')
    for i in range(46):
        x, y = r.uniform(-1, 1), r.uniform(.25, .70)
        if math.hypot(x - .30, y - .20) > .46: p.dot(x, y, r.uniform(.003, .007), col='fdf0d8')
    q = np.zeros_like(sun)
    for i in range(20): x = -1 + i * .11; h = r.uniform(-.04, .30) - .2 * (abs(x - .3) < .3); q |= p.m([(x, -.4), (x, h), (x + .095, h), (x + .095, -.4)])
    q |= p.m([(-.30, -.4), (-.265, .44), (-.255, .60), (-.245, .44), (-.21, -.4)]); flat(p, q, '221c4a', ink=.5); win = q & (np.mod(p.X / .027, 1) < .45) & (np.mod(p.Y / .036, 1) < .42) & (np.mod(np.sin(np.floor(p.X / .027) * 12.9 + np.floor(p.Y / .036) * 78.2) * 43758.5, 1) > .60); p.fill(win, 'ffd98a')
    flat(p, p.m([(-1.1, -.30), (1.1, -.26), (1.1, -.8), (-1.1, -.8)]), '2c2350', ink=.8, grad='171335'); 
    p.fill(p.m([(-1.1, -.505), (1.1, -.465), (1.1, -.48), (-1.1, -.522)]), 'f3cf7a')
    p.add(p.m([(-1.1, -.20), (1.1, -.16), (1.1, -.225), (-1.1, -.265)]), 'c9c0dd', puff=20, cast=0, ink=.7); [p.fill(p.m(rr(x, -.26 + x * .02, .012, .05, .005)), '0e0a14') for x in np.arange(-.95, 1, .24)]
    for x, y, a in ((-.98, -.40, .20), (-.80, -.32, .19), (-.62, -.42, .17), (-.92, -.52, .17), (-.70, -.53, .13), (-.52, -.50, .10)): p.add(p.m(ell(x, y, a, a * .8)), 'f3dbe9', puff=110, ink=.8, grad='b48fc9', cast=6)
    f = lambda P: tr(P, .12, -.27, .86, 3, 1, .88)                                               # our own square little coupe
    p.fill(p.m(f(ell(-.02, -.30, .92, .07))), '0c0a1c', .8); body = f(spl([(-.80, -.20), (-.84, .02), (-.80, .13), (-.62, .17), (-.42, .20), (-.24, .39), (-.10, .425), (.12, .425), (.26, .38), (.50, .19), (.74, .15), (.84, .06), (.85, -.12), (.80, -.20), (.3, -.23), (-.4, -.23)])); blue = '3f7fd8'
    p.add(p.m(f([(-.92, .33), (-.52, .34), (-.52, .285), (-.92, .27)]), rd=15), blue, puff=30); [p.add(p.m(f([(x, .28), (x + .05, .28), (x + .07, .12), (x, .12)])), '221c3a', puff=0, ink=.6) for x in (-.84, -.62)]
    p.add(p.m(body), blue, puff=90, ang=0, decals=[(p.m(f([(-1, -.02), (1, -.06), (1, -.11), (-1, -.07)])), 'fdf0d8'), (p.m(f([(-1, -.09), (1, -.13), (1, -.16), (-1, -.12)])), 'ee4a62')])
    flat(p, p.m(f([(-.33, .20), (-.20, .37), (.05, .385), (.05, .20)]), rd=8), 'f7c7a0', ink=.8, grad='7a5fb8'); flat(p, p.m(f([(.10, .20), (.10, .385), (.22, .365), (.41, .20)]), rd=8), 'f7c7a0', ink=.8, grad='7a5fb8')
    x, y = f([(.215, .255)])[0]; p.fill(p.m(ell(x, y, .055, .050)) | p.m([(x - .052, y + .01), (x - .046, y + .088), (x - .008, y + .04)]) | p.m([(x + .052, y + .01), (x + .046, y + .088), (x + .008, y + .04)]), '15102a'); [p.dot(x + s * .020, y + .008, .009, col='ffe27a') for s in (-1, 1)]
    for x, y in ((-.52, -.20), (.52, -.20)): a = f([(x, y)])[0]; p.fill(p.m(ell(a[0], a[1] + .01, .165)), '0e0a14'); a = f([(x, y - .005)])[0]; wheel(p, a[0], a[1], .138, 'f7e6c0', 5)
    p.pen(f([(.075, .19), (.10, -.18)]), 5); p.pen(f([(-.30, .18), (-.34, -.12)]), 5); p.fill(p.m(f(rr(-.22, .11, .05, .012, .01))), '0e0a14'); p.add(p.m(f(rr(.80, .05, .045, .045, .02))), 'fff3b0', puff=0, ink=.6, cast=0); p.fill(p.m(f([(.85, .10), (1.35, .28), (1.35, -.30), (.85, .0)])), 'fff0b0', .32); p.add(p.m(f(rr(-.82, .05, .025, .04, .01))), 'ff5a5a', puff=0, ink=.6, cast=0); p.dot(*f([(-.06, .02)])[0], .068, col='fdf0d8'); text(p, '7', *f([(-.06, .025)])[0], .105, 'ee4a62', rot=3)
    for i in range(7): y = -.68 + i * .055; p.pen([(-.98 + (i * 37 % 10) * .03, y), (-.58 + (i * 53 % 10) * .05, y + .01)], 3.5, 'f7b7cf', op=.7)
    neko(p, -.70, .43, .23, 'fdf0d8', 13); text(p, 'MIDNIGHT DRIFT', .40, -.60, .118, 'ffd15c', shadow='0e0a14', track=.008); border(p, .035, 'fdf0d8')
@art(1, .72, 'f6d9a8', line=.8)
def supercar(p):
    """A red wedge from the front, sunset behind."""
    grad(p, [(-.72, 'f3e2c0'), (.72, 'f3e2c0')]); C = ['2f8f96', '55b3a0', 'f7c85a', 'f08a3e', 'e2563f']
    for i, c in enumerate(C): flat(p, p.m(ell(0, -.10, .92 - i * .13, .64 - i * .095)) & (p.Y > -.16), c, ink=.6)
    flat(p, p.m(ell(0, -.04, .30, .25)) & (p.Y > -.16), 'fff0c0', ink=.6)
    for sx in (-1, 1):
        x = sx * .80; p.pen(spl([(x, -.18), (x + sx * .015, .10), (x - sx * .03, .40)], False), 13, '2a2040', taper=.02)
        for a in (10, 50, 95, 135, 175, 215, -30): e = math.radians(a); bx, by = x - sx * .03, .40; L = spl([(bx, by), (bx + .13 * math.cos(e), by + .13 * math.sin(e) + .03), (bx + .25 * math.cos(e), by + .16 * math.sin(e) - .07)], False); p.fill(p.tube(L, [.010, .030, .004]), '2a2040')
    flat(p, p.m([(-1.1, -.16), (1.1, -.16), (1.1, -.8), (-1.1, -.8)]), '5a4a86', ink=.8, grad='332a5c')
    for i in range(-9, 10): p.pen([(i * .10, -.17), (i * .42, -.74)], 3.4, 'f7a0bd', taper=0, op=.8)
    for y in (-.20, -.255, -.34, -.46, -.62): p.pen([(-1, y), (1, y)], 3.4, 'f7a0bd', taper=0, op=.8)
    red = 'e23b3f'; f = lambda P: tr(P, 0, -.24, .98); p.fill(p.m(f(ell(0, -.31, .80, .07))), '1a1434', .85)
    for sx in (-1, 1): p.add(p.m(f(rr(sx * .56, -.20, .125, .135, .04))), '221c30', puff=50); p.pen(f([(sx * .52, -.10), (sx * .52, -.31)]), 5, '6b5f80'); p.pen(f([(sx * .60, -.10), (sx * .60, -.31)]), 5, '6b5f80')
    p.add(p.m(f([(-.66, .47), (.66, .47), (.66, .40), (-.66, .40)]), rd=15), red, puff=30); [p.add(p.m(f([(sx * .60, .43), (sx * .66, .43), (sx * .66, .10), (sx * .56, .10)])), 'b02a3c', puff=20) for sx in (-1, 1)]
    p.add(p.m(f([(-.46, .14), (-.31, .39), (-.27, .42), (.27, .42), (.31, .39), (.46, .14)]), rd=20), red, puff=60); flat(p, p.m(f([(-.41, .13), (-.285, .345), (.285, .345), (.41, .13)]), rd=15), '27356e', ink=.8, grad='8fb8e8'); p.fill(p.m(f([(-.41, .13), (-.285, .345), (.285, .345), (.41, .13)]), rd=15) & p.m(f([(-.30, .10), (-.12, .36), (-.02, .36), (-.20, .10)])), 'ffffff', .55)
    for sx in (-1, 1): x, y = f([(sx * .14, .19)])[0]; p.fill((p.m(ell(x, y, .062, .055)) | p.m([(x - .058, y + .01), (x - .05, y + .095), (x - .01, y + .045)]) | p.m([(x + .058, y + .01), (x + .05, y + .095), (x + .01, y + .045)])) & (p.Y > f([(0, .135)])[0][1]), '140f28'); [p.dot(x + s * .022, y + .008, .010, col='ffe27a') for s in (-1, 1)]
    p.add(p.m(f(spl([(-.74, -.12), (-.73, .04), (-.60, .125), (-.40, .15), (0, .16), (.40, .15), (.60, .125), (.73, .04), (.74, -.12), (.60, -.20), (0, -.215), (-.60, -.20)]))), red, puff=80, ang=0)
    for sx in (-1, 1):
        p.pen(f([(sx * .20, .15), (sx * .30, -.06)]), 5); p.add(p.m(f([(sx * .36, .02), (sx * .36, .15), (sx * .58, .14), (sx * .60, .01)]), rd=10), red, puff=25, ink=.8); p.add(p.m(f(rr(sx * .475, .075, .080, .042, .012))), 'fff6c8', puff=0, ink=.7, cast=0); p.add(p.m(f([(sx * .40, -.10), (sx * .66, -.08), (sx * .67, -.15), (sx * .40, -.165)]), rd=8), '1a1428', puff=0, ink=.6, cast=0); p.add(p.m(f(rr(sx * .69, -.02, .025, .028, .008))), 'f7b23c', puff=0, ink=.5, cast=0); p.add(p.m(f(spl([(sx * .50, .20), (sx * .60, .26), (sx * .66, .22), (sx * .58, .17)]))), red, puff=30, ink=.8)
    p.add(p.m(f([(-.33, -.09), (.33, -.09), (.31, -.165), (-.31, -.165)]), rd=8), '1a1428', puff=0, ink=.6, cast=0); [p.pen(f([(-.31, y), (.31, y)]), 2.6, '6b5f80', taper=0) for y in (-.115, -.14)]; p.pen(f([(-.60, .06), (-.44, -.02), (.44, -.02), (.60, .06)][1:3]), 4.5)
    text(p, 'NINE LIVES GT', 0, .605, .12, 'e2563f', shadow='0e0a14', track=.03); border(p, .035, 'fffaf0')
@art(.80, .80, '2a2450', line=.8)
def album(p):
    """A glossy record sleeve: chrome cat over a candy sky."""
    grad(p, [(-.8, 'ffb3dc'), (-.1, 'b79cff'), (.8, '6fd3f5')]); 
    for i in range(-9, 10): p.pen([(i * .09, -.28), (i * .30, -.82)], 2.6, 'ffffff', taper=0, op=.75)
    for y in (-.28, -.325, -.39, -.48, -.60, -.75): p.pen([(-.8, y), (.8, y)], 2.6, 'ffffff', taper=0, op=.75)
    for x, y, r, c in ((-.52, .42, .16, 'ff8fc8'), (.58, .50, .10, 'fff0a8'), (.60, -.10, .13, '8fe8d8'), (-.62, -.12, .09, 'fff0a8')): p.add(p.m(ell(x, y, r)), c, puff=1000 * r, gloss=.9, cast=0); p.dot(x - r * .35, y + r * .42, r * .22, r * .12, 35)
    q = p.m(ell(0, .02, .66, .17, -16)) & ~p.m(ell(0, .03, .585, .115, -16)); p.add(q, 'fbe86a', puff=30, cast=0)
    f = lambda P: tr(P, 0, .02, .47); H = p.m(f(spl([(0, .74), (.50, .68), (.88, .36), (.98, -.08), (.80, -.50), (.42, -.74), (0, -.78), (-.42, -.74), (-.80, -.50), (-.98, -.08), (-.88, .36), (-.50, .68)]))) | p.m(f([(.92, .1), (.90, 1.14), (.12, .66)]), rd=40) | p.m(f([(-.92, .1), (-.90, 1.14), (-.12, .66)]), rd=40)
    y = (p.Y - .02) / .47 + .10 * np.sin(p.X * 7) + p.noise(70, 9) * .02; st = [(-.88, '3f3390'), (-.66, '6a58cf'), (-.46, 'd3c0ff'), (-.34, 'b9a6f5'), (-.18, '2d2a66'), (-.12, 'fff5ff'), (.12, 'b7c9ff'), (.38, '6f86e8'), (.44, '2d2a66'), (.50, 'ffffff'), (.75, 'c9dcff'), (1.1, '8aa0f0')]; chrome = np.stack([np.interp(y, [a for a, _ in st], [hx(b)[i] for _, b in st]) for i in range(3)], -1); p.add(H, chrome, puff=70, step=26, cast=0, vari=.6)
    for sx in (-1, 1): p.fill(p.m(f(ell(sx * .40, -.02, .25, .30))), '0e0a14'); p.fill(p.m(f(star(sx * .40, -.02, .27, .30, 4))), 'ff7ac0'); p.fill(p.m(f(star(sx * .40, -.02, .12, .34, 4))), 'ffffff')
    p.fill(p.m(f([(-.07, -.34), (.07, -.34), (0, -.42)])), '0e0a14'); [p.pen(f(arc(sx * .10, -.44, .10, 180, 360)), 6) for sx in (-1, 1)]
    q = p.m(ell(0, .02, .66, .17, -16)) & ~p.m(ell(0, .03, .585, .115, -16)) & p.m(tr([(-1, 0), (1, 0), (1, -1), (-1, -1)], 0, .02, 1, -16)); p.add(q, 'fbe86a', puff=30, cast=8)
    for x, y, r in ((-.30, .60, .12), (.36, .30, .09), (-.66, .16, .07), (.30, -.36, .08)): p.add(p.m(star(x, y, r, .22, 4), rd=4), 'ffffff', puff=0, ink=.6, cast=0, rim=0)
    text(p, 'NINE LIVES', 0, -.57, .22, 'ffffff', shadow='4a2f86', track=.01); text(p, 'dream club mix', .02, -.70, .085, '4a2f86', track=.012); text(p, 'SIDE A', .60, .70, .075, '4a2f86')
@art(.74, 1, 'f4e8cc', line=.7)
def botanic(p):
    """An old plant plate: catmint, with a helper."""
    grad(p, [(-1, 'eedcb6'), (1, 'f7edd4')]); G = ['5f8f5a', '7aa865', '4a7a58']; r = np.random.default_rng(8)
    def leafy(x, y, L, a, c, w=.36):
        P = tr(spl([(0, 0), (.22, w * .8), (.55, w * .86), (.85, w * .42), (1, 0), (.85, -w * .42), (.55, -w * .86), (.22, -w * .8)]), x, y, L, a); p.add(p.m(P), c, puff=60, ink=.9, ang=a, cast=8); p.pen(tr([(0, 0), (.95, 0)], x, y, L, a), 4.5)
        for t in (.25, .45, .65):
            for s in (-1, 1): p.pen(tr([(t, 0), (t + .16, s * w * .55)], x, y, L, a), 3)
    for P, top in ((spl([(0, -.52), (.02, 0), (-.03, .36), (.01, .50)], False), (.01, .50)), (spl([(.0, -.34), (.18, -.02), (.34, .22)], False), (.34, .22)), (spl([(0, -.40), (-.20, -.10), (-.36, .12)], False), (-.36, .12))):
        p.add(p.tube(P, [.020, .014]), '4a7a58', puff=18, ink=.8)
        x, y = top
        for k in range(7):
            p.add(p.m(ell(x, y - .075 + k * .055, .046 - k * .003, .036)), '8f6fd0', puff=40, ink=.7, cast=0)
            for s in (-1, 1): p.add(p.m(ell(x + s * (.075 - k * .007), y - .10 + k * .055, .048 - k * .003, .036, s * 35)), ['a78be0', '8f6fd0', 'c4aaf0'][int(r.integers(3))], puff=40, ink=.7, cast=4)
        p.add(p.m(ell(x, y + .30, .035, .05)), 'c4aaf0', puff=30, ink=.7)
    for x, y, L, a, c in ((0, -.30, .40, 18, 0), (0, -.32, .40, 162, 1), (.0, -.05, .30, 40, 1), (0, -.08, .30, 142, 0), (-.02, .22, .24, 35, 2), (-.02, .20, .24, 148, 1), (.19, .02, .22, -5, 2), (-.21, -.06, .22, 185, 2)): leafy(x, y, L, a, G[c])
    for i in range(7): a = -90 + (i - 3) * 17; e = math.radians(a); p.pen(spl([(0, -.50), (.13 * math.cos(e) + .02 * (-1) ** i, -.50 + .12 * math.sin(e)), (.30 * math.cos(e), -.50 + .24 * math.sin(e))], False), 8, '8a5f3c', taper=.04)
    flower(p, .50, -.38, .13, 'c4aaf0', n=5, rot=18, k=.42); text(p, 'fig. 2', .50, -.585, .055, '6b4a34'); p.add(p.m(ell(-.50, .70, .07, .10, 20)), 'b98a4a', puff=60, ink=.9); p.add(p.m(ell(-.36, .76, .05, .075, -20)), 'b98a4a', puff=50, ink=.9); text(p, 'fig. 3', -.45, .545, .055, '6b4a34')
    cat(p, -.44, -.52, .165, 'f0923f', stripes='c55f2a', muzzle='fdecd0'); None
    p.fill(p.m(rr(0, -.835, .56, .085, .01)), 'fbf3dd'); p.pen(shut(rr(0, -.835, .56, .085, .01)), 3.5, taper=0); text(p, 'NEPETA CATARIA', 0, -.815, .095, '4a3040', track=.012); text(p, 'the noble catmint', 0, -.885, .052, '7a5a48', track=.006)
    border(p, .045, 'f7edd4', 3); p.pen([(-.665, -.925), (.665, -.925), (.665, .925), (-.665, .925), (-.665, -.925)], 2.5, '6b4a34', taper=0)
@art(1, .74, 'f3e0bd', line=.85)
def wave(p):
    """A big wave whose foam ends in paws; three cats hold on to their boat."""
    grad(p, [(-.74, 'e6cfa4'), (.1, 'f6e6c4'), (.74, 'eec9a0')]); flat(p, p.m(ell(.46, .36, .19)), 'e2533f', ink=.7)
    for x, y, L in ((.62, .50, .30), (.10, .54, .22), (.72, .28, .20)): p.fill(p.tube([(x - L, y), (x + L * .4, y)], [.003, .018, .004]), 'fbf3dd'); 
    p.add(p.m([(-.02, -.20), (.24, .10), (.29, .135), (.34, .10), (.66, -.20)], rd=10), '6f86b8', puff=20, ink=.7, cast=0); p.fill(p.m([(.205, .06), (.24, .10), (.29, .135), (.34, .10), (.39, .05), (.34, .065), (.31, .03), (.28, .07), (.25, .03)]), 'fbf6ea')
    D, M_, L_ = '23407a', '3a6fb0', '8cc4dc'
    p.add(p.m(spl([(1.1, -.80), (1.1, .02), (.86, .12), (.66, .0), (.40, -.18), (.10, -.24), (-.2, -.8)])), M_, puff=90, ang=30, decals=[(p.tube(spl([(1.1, -.10 - i * .10), (.80, -.03 - i * .11), (.50, -.24 - i * .09), (.05, -.38 - i * .08)], False), .016), L_) for i in range(4)])
    B = spl([(-1.1, -.8), (-1.1, .30), (-.90, .56), (-.56, .66), (-.22, .56), (-.02, .32), (-.10, .20), (-.24, .30), (-.42, .32), (-.56, .18), (-.58, -.08), (-.40, -.34), (-.05, -.50), (.45, -.52), (1.1, -.46), (1.1, -.8)]); q = p.m(B)
    str_ = [(p.tube(spl([(-1.02 + i * .10, -.8), (-1.0 + i * .085, -.10), (-.90 + i * .06, .28 - i * .02), (-.60 + i * .025, .52 - i * .055), (-.30 - i * .02, .47 - i * .035)], False), [.020, .022, .018, .004]), [L_, D][i % 2]) for i in range(5)]
    p.add(q, M_, puff=80, ang=75, decals=str_ + [(p.tube(spl([(-.55, -.20 - i * .09), (-.25, -.50 - i * .07), (.30, -.60 - i * .06), (1.05, -.56 - i * .06)], False), .013), [L_, D][i % 2]) for i in range(4)])
    foam = np.zeros_like(q); r = np.random.default_rng(5); line = spl([(-1.04, .36), (-.88, .60), (-.56, .71), (-.20, .61), (.02, .36), (-.06, .18), (-.20, .22)], False)
    for i in range(0, len(line), 5): foam |= p.m(ell(line[i][0] + r.uniform(-.02, .02), line[i][1] + r.uniform(-.02, .02), r.uniform(.05, .085)))
    p.add(foam, 'fdf8ec', puff=60, ink=.9, cast=10)
    for x, y, s, a in ((.13, .34, .145, -60), (.06, .13, .135, -110), (-.12, .13, .12, -165), (.05, .55, .12, -25), (-.30, .20, .10, 180)): paw(p, x, y, s, 'fdf8ec', a, ink=.75, puff=40, cast=8); pawflat(p, x, y, s * .60, 'f2a0a8', a)
    for i in range(26): a = r.uniform(-1.6, .9); d = r.uniform(.22, .5); p.dot(.0 + d * math.cos(a), .32 + d * math.sin(a), r.uniform(.006, .014), col='fdf8ec')
    f = lambda P: tr(P, .52, -.30, .62, 14); p.fill(p.m(f([(-.02, .1), (.02, .1), (.02, .74), (-.02, .74)])), '5a3a2c') if 0 else None
    for x, c, st in ((-.30, '3b3543', None), (.0, 'f0923f', 'c55f2a'), (.30, 'fbf0dc', None)): a = f([(x, .16)])[0]; cat(p, a[0], a[1], .105, c, stripes=st, eye='e8c23c' if c == '3b3543' else '4fa24a', rot=14)
    p.add(p.m(f(spl([(-.72, .14), (-.50, .02), (0, -.03), (.50, .02), (.72, .14), (.52, -.16), (0, -.22), (-.52, -.16)]))), 'c9824a', puff=50, ang=15, decals=[(p.m(f([(-1, .0), (1, .0), (1, -.05), (-1, -.05)])), 'e2533f')])
    p.add(p.m(spl([(-.10, -.54), (.18, -.47), (.46, -.52), (.76, -.44), (1.1, -.50), (1.1, -.8), (-.2, -.8)])), D, puff=50, ang=0); 
    for x in (.05, .34, .62, .90): p.pen(arc(x, -.62, .10, 30, 150), 6, L_)
    p.fill(p.m(rr(-.90, -.44, .055, .19, .008)), 'e2533f'); p.pen(shut(rr(-.90, -.44, .055, .19, .008)), 3, taper=0); neko_v(p, -.90, -.44); border(p, .035, 'fbf3dd')
def neko_v(p, x, y):
    f = lambda P: tr(P, x, y, .12)
    for P in ([(.0, 1.30), (.10, 1.18)], [(-.26, 1.06), (.28, 1.08), (.10, .82), (-.32, .60)], [(.0, .82), (.0, .26)], [(.14, .80), (.30, .66)], [(-.28, -.24), (.28, -.22), (.27, -.90)], [(-.32, -.88), (.34, -.86)]): p.pen(f(P), 4.6, 'fdf0d8', taper=.03)
@art(.76, 1, '1c1f4a', line=.7)
def starmap(p):
    """The cats' own sky, with the Great Cat in the middle."""
    grad(p, [(-1, '2b2358'), (.2, '1c2150'), (1, '14173c')]); g = 'e9c06a'; r = np.random.default_rng(12); R = .60; cy = .12
    flat(p, p.m(ell(0, cy, R + .06)), 'e9c06a', puff=25, ink=.8); flat(p, p.m(ell(0, cy, R + .02)), '171a42', ink=.6); flat(p, p.m(ell(0, cy, R)), '26306e', ink=0, grad='1a1d4c'); disc = p.m(ell(0, cy, R))
    for i in range(72): a = math.radians(5 * i); k = .025 if i % 6 else .0; p.pen([((R + .02 + k * .7) * math.cos(a), cy + (R + .02 + k * .7) * math.sin(a)), ((R + .055) * math.cos(a), cy + (R + .055) * math.sin(a))], 2.6, '0e0a14', taper=0)
    for rr_ in (.20, .40): p.pen(arc(0, cy, rr_, 0, 360, 120), 1.8, g, taper=0, op=.55)
    for i in range(12): a = math.radians(30 * i); p.pen([(.05 * math.cos(a), cy + .05 * math.sin(a)), (R * math.cos(a), cy + R * math.sin(a))], 1.6, g, taper=0, op=.42)
    p.pen(arc(.10, cy + .06, .45, 0, 360, 120), 1.8, 'b793ee', taper=0, op=.7); m = (np.abs(p.Y - cy - .35 * p.X + p.noise(50, 4) * .03) < .10) & disc; p.fill(m, '7a6fc4', .30); mm = (np.abs(p.Y - cy - .35 * p.X + p.noise(30, 7) * .03) < .045) & disc; p.fill(mm, 'b7a6f2', .25)
    for i in range(150): a, d = r.uniform(0, 6.3), R * .97 * r.uniform(0, 1) ** .5; p.dot(d * math.cos(a), cy + d * math.sin(a), r.uniform(.003, .007), col=['fdf0d8', 'cfe0ff', 'ffe2a8'][i % 3])
    f = lambda P: tr(P, 0, cy - .01, .42); pts = f([(-.72, .92), (-.30, .52), (.30, .52), (.72, .92), (.86, .10), (.52, -.50), (0, -.74), (-.52, -.50), (-.86, .10), (-.34, .04), (.34, .04), (0, -.24), (-.18, -.44), (.18, -.44)]); 
    p.fill(p.m(pts[:9]), '6f7fe0', .22)
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 8), (8, 0), (11, 12), (11, 13)): p.pen([pts[a], pts[b]], 3.4, 'fdf0d8', taper=.02)
    for i, (x, y) in enumerate(pts): s = .060 if i in (9, 10) else .042 if i < 9 else .024; p.fill(p.m(star(x, y, s * 1.35, .3, 4)), '0e0a14'); p.fill(p.m(star(x, y, s, .32, 4)), 'ffe08a' if i in (9, 10) else 'fff8e4')
    for C_, P in ((0, [(-.44, .40), (-.36, .46), (-.28, .43), (-.24, .50), (-.36, .52)]), (1, [(.33, -.30), (.40, -.22), (.47, -.27), (.42, -.36), (.33, -.30)]), (2, [(-.46, -.16), (-.40, -.24), (-.44, -.32), (-.34, -.36)])):
        P = [(x, y + cy - .0) for x, y in P if math.hypot(x, y) < .60]; p.pen(P, 2.2, 'cfe0ff', taper=0, op=.8); [p.dot(x, y, .010, col='fff8e4') for x, y in P]
    for i, x in enumerate(np.linspace(-.52, .52, 7)):
        q = p.m(ell(x, -.66, .062)); flat(p, q, 'f7e3a8', puff=30, ink=.7)
        if i != 3: p.fill(q & p.m(ell(x + {3: 0, 2: .042, 1: .078}[abs(i - 3)] * (1 if i < 3 else -1), -.66, .070)), '2b2f66') if abs(i - 3) == 3 else p.fill(q & ~p.m(ell(x + {2: .055, 1: .024}[abs(i - 3)] * (1 if i < 3 else -1), -.66, .064)), '2b2f66')
    text(p, 'THE NINE HEAVENS', 0, -.83, .105, g, track=.014); p.pen([(-.60, -.755), (.60, -.755)], 2.2, g); p.pen([(-.60, -.905), (.60, -.905)], 2.2, g)
    for sx in (-1, 1): [p.add(p.m(star(sx * .62, y, .055, .34, 8), rd=4), 'f3cf7a', puff=20, ink=.6, cast=0) for y in (.86, -.40)]
    border(p, .035, '14173c', 3); p.pen([(-.69, -.93), (.69, -.93), (.69, .93), (-.69, .93), (-.69, -.93)], 3, g, taper=0)
@art(.74, 1, 'f3ead6', line=1.1)
def zine(p):
    """Photocopied cat with attitude."""
    grad(p, [(-1, 'f3ead6'), (1, 'f7efe0')]); full = np.ones((p.H, p.W), bool); p.fill(p.m([(-.8, .10), (.8, .42), (.8, -.62), (-.8, -.86)]), 'f2c53a'); tone(p, p.m([(-.8, .10), (.8, .42), (.8, -.62), (-.8, -.86)]), 'e88a2c', .034, fade=np.clip((.2 - p.Y) * .8, 0, .75)); p.fill(p.m([(-.8, .98), (-.1, 1.02), (-.42, .10), (-.8, -.02)]), 'e2533f'); tone(p, p.m([(.1, 1.02), (.8, 1.02), (.8, .44), (.30, .33)]), '3a7f8f', .040, fade=np.clip((p.Y - .1) * .8, 0, .8))
    p.add(p.m(spl([(-.50, -.92), (-.46, -.56), (-.24, -.36), (.24, -.36), (.46, -.56), (.50, -.92), (0, -1.1)])), '2a2436', puff=60, decals=[(p.m([(-.10, -.30), (.10, -.30), (.05, -.62), (-.05, -.62)]), 'f3ead6')]); [p.pen([(sx * .10, -.40), (sx * .22, -.62), (sx * .02, -.78)], 8, 'f3ead6', taper=.02) for sx in (-1, 1)]; [p.dot(sx * .30, -.66, .035, col='e2533f') for sx in (-1,)]; p.fill(p.m(star(.30, -.66, .055, .46)), 'f2c53a')
    cat(p, 0, .02, .52, 'fbf6ea', inner='e2533f', patch='2a2436', eyes=.01); H = p.m(tr(spl([(0, .74), (.50, .68), (.88, .36), (.98, -.08), (.80, -.50), (.42, -.74), (0, -.78), (-.42, -.74), (-.80, -.50), (-.98, -.08), (-.88, .36), (-.50, .68)]), 0, .02, .50)); tone(p, H & (p.X > -.1), '0e0a14', .026, fade=np.clip((p.X - p.Y) * .9 - .10, 0, .7))
    for sx in (-1, 1): p.add(p.m(tr([(-.24, .10), (.24, .13), (.20, -.12), (.06, -.17), (-.14, -.13)], sx * .225, .03, 1.0, 0) if sx > 0 else tr([(.24, .10), (-.24, .13), (-.20, -.12), (-.06, -.17), (.14, -.13)], sx * .225, .03), rd=25), '17131f', puff=20, ink=1); p.pen([(sx * .225 - .10, .10), (sx * .225 - .03, -.04)], 11, 'fdf6e4'); p.pen([(sx * .225 - .02, .10), (sx * .225 + .03, .0)], 6, 'fdf6e4')
    p.pen([(-.03, .10), (.03, .10)], 14, taper=0); p.fill(p.m(spl([(.02, -.26), (.12, -.26), (.13, -.36), (.075, -.41), (.02, -.36)])), '0e0a14'); p.fill(p.m(spl([(.035, -.265), (.108, -.265), (.112, -.35), (.075, -.385), (.036, -.35)])), 'e2533f')
    for i, (c, bg, fg, rot, y) in enumerate((('M', 'e2533f', 'f3ead6', 8, .74), ('E', 'f7efe0', '17131f', -6, .78), ('O', '17131f', 'f2c53a', 5, .73), ('W', '3a7f8f', 'f7efe0', -9, .77))): x = -.45 + i * .30; p.add(p.m(tr([(-.13, .15), (.12, .16), (.135, -.14), (-.12, -.15)], x, y, 1, rot)), bg, puff=0, ink=.6, cast=14, rim=0); text(p, c, x, y, .27, fg, rot=rot)
    p.add(p.m([(-.70, -.80), (.18, -.75), (.17, -.90), (-.69, -.94)]), '17131f', puff=0, ink=.5, cast=8, rim=0); text(p, 'NO MASTERS', -.26, -.845, .115, 'f3ead6', rot=3, track=.006); p.add(p.m(ell(.50, -.80, .13)), 'e2533f', puff=0, ink=.8, cast=8, rim=0); text(p, 'No.9', .50, -.80, .11, 'f7efe0', rot=-10)
    for x, y, s in ((.58, .56, .07), (-.60, .16, .06)): p.pen([(x - s, y - s), (x + s, y + s)], 11, '17131f' if x < 0 else 'e2533f'); p.pen([(x - s, y + s), (x + s, y - s)], 11, '17131f' if x < 0 else 'e2533f')
    n = p.noise(1.6, 77); p.col = np.where(((n > 2.6) & (p.col.mean(-1) < .4))[..., None], hx('f3ead6'), p.col)
@art(1, .72, '1f4f86', line=.6)
def blueprint(p):
    """Plans for an airship with ears."""
    grad(p, [(-.72, '1a4278'), (.72, '27609c')]); w = 'e6f2fb'; g = np.minimum(np.abs(np.mod(p.X / .08 + .5, 1) - .5), np.abs(np.mod(p.Y / .08 + .5, 1) - .5)) * .08; p.col += (hx('6fa3d0') - p.col) * (ss(.0026, .0008, g) * .45)[..., None]; g = np.minimum(np.abs(np.mod(p.X / .4 + .5, 1) - .5), np.abs(np.mod(p.Y / .4 + .5, 1) - .5)) * .4; p.col += (hx('9cc4e6') - p.col) * (ss(.0034, .0012, g) * .5)[..., None]
    L = lambda P, k=5, o=.95: p.pen(P, k, w, taper=.01, op=o); cl = lambda P: np.r_[P, P[:1]]; cx, cy = -.06, .20; A, B_ = .66, .27; hull = ell(cx, cy, A, B_); p.fill(p.m(hull), '3f7cb8', .75); q = p.m(hull)
    tone(p, q, w, .020, fade=np.clip((cy - p.Y) * 2.0 - .06 + (p.X - cx) * .15, 0, .5)); L(cl(hull), 9)
    for k in (.35, .7): L(ell(cx, cy, A, B_ * k)[0:46], 3.4, .8); L(ell(cx, cy, A, B_ * k)[45:90], 3.4, .8)
    for x in (-.62, -.32, .0, .32, .62): b = B_ * math.sqrt(1 - x * x); t = np.linspace(-1, 1, 24); L(np.stack([cx + A * x + .055 * np.sqrt(np.clip(1 - t * t, 0, 1)) * (1 if x >= 0 else -1), cy + b * t], 1), 3.6, .85)
    for sx in (-1, 1): e = tr([(-.09, 0), (.0, .17), (.10, -.02)], cx - .42 + sx * .10, cy + .215 + .03 * sx, 1, 14); p.fill(p.m(e), '3f7cb8', .9); L(e, 8)
    for sx in (-1, 1): p.fill(p.m(ell(cx - .47 + sx * .085, cy + .045, .038, .052)), w); p.fill(p.m(ell(cx - .47 + sx * .085, cy + .04, .016, .036)), '1a4278')
    L(arc(cx - .495, cy - .055, .028, 180, 360), 5); L(arc(cx - .439, cy - .055, .028, 180, 360), 5)
    for P in ([(cx + .52, cy + .15), (cx + .80, cy + .36), (cx + .84, cy + .10), (cx + .645, cy + .04)], [(cx + .52, cy - .15), (cx + .80, cy - .36), (cx + .84, cy - .10), (cx + .645, cy - .04)]): p.fill(p.m(P), '3f7cb8', .9); L(cl(np.array(P)), 7); L([P[0], P[2]], 3)
    gon = spl([(cx - .27, cy - .36), (cx - .22, cy - .46), (cx + .22, cy - .46), (cx + .30, cy - .36)]); p.fill(p.m(gon), '3f7cb8', .9); L(cl(gon), 7); [L(cl(ell(cx - .16 + i * .11, cy - .405, .028)), 4) for i in range(4)]; [L([(cx + a, cy - .355), (cx + a * 1.25, cy - .25)], 4) for a in (-.24, -.08, .08, .24)]
    for a in range(0, 360, 60): e = math.radians(a + 15); L([(cx + .86, cy), (cx + .86 + .035 * math.cos(e), cy + .11 * math.sin(e))], 6)
    def gear(x, y, r, n):
        P = [(x + R * math.cos(2 * math.pi * (i + o) / n), y + R * math.sin(2 * math.pi * (i + o) / n)) for i in range(n) for o, R in ((-.30, r * .82), (-.18, r), (.18, r), (.30, r * .82))]; p.fill(p.m(P), '3f7cb8', .9); L(cl(np.array(P)), 6); L(cl(ell(x, y, r * .55)), 4); L(cl(ell(x, y, r * .18)), 5); [L([(x + r * .18 * math.cos(a), y + r * .18 * math.sin(a)), (x + r * .55 * math.cos(a), y + r * .55 * math.sin(a))], 4) for a in np.linspace(0, 6.28, 6)[:-1]]
    gear(-.76, -.40, .155, 12); gear(-.545, -.50, .092, 8); gear(-.60, -.285, .062, 7)
    D = lambda a, b: (p.pen([a, b], 2.6, w, taper=0), p.dot(*a, .010, col=w)); D((cx - .545, cy + .30), (-.72, .50)); D((cx + .05, cy + .20), (.22, .55)); D((cx + .20, cy - .41), (.44, -.36)); D((-.545, -.50), (-.36, -.58))
    text(p, 'LISTENING', -.76, .605, .060, w); text(p, 'EARS', -.76, .54, .060, w); text(p, 'CATNIP GAS', .34, .585, .060, w); text(p, 'NAP CABIN', .60, -.355, .060, w); text(p, 'PURR DRIVE', -.19, -.585, .060, w); L([(cx - A, cy + .33), (cx - A, cy + .33)], 2)
    p.fill(p.m(rr(.64, -.53, .29, .125, .005)), '1a4278'); L(cl(rr(.64, -.53, .29, .125, .005)), 5); L([(.35, -.55), (.93, -.55)], 3); text(p, 'AIRSHIP No.9', .64, -.485, .078, w); text(p, 'plate IV   1 : 90', .64, -.60, .052, w); border(p, .035, '1a4278', 0.1); L([(-.94, -.66), (.94, -.66), (.94, .66), (-.94, .66), (-.94, -.66)], 5)
# ------------------------------------------------------------------ the first six prints, drawn again
@art(.78, 1, 'f6cdb8', line=.8)
def portrait(p):
    """The orange cat as a turn-of-the-century poster queen."""
    grad(p, [(-1, 'f2b49c'), (1, 'f9dcc0')]); flat(p, p.m(ell(0, .16, .66)), 'c9824a', puff=0, ink=.9); flat(p, p.m(ell(0, .16, .61)), 'fbe6bd', ink=.6)
    for i in range(24): a = 2 * math.pi * i / 24; p.fill(p.m([(0, .16), (.61 * math.cos(a), .16 + .61 * math.sin(a)), (.61 * math.cos(a + .13), .16 + .61 * math.sin(a + .13))]), 'f7cf8c', .9)
    flat(p, p.m(ell(0, .16, .50)), '3a8f8c', ink=.7); [p.fill(p.m(star(.55 * math.cos(a), .16 + .55 * math.sin(a), .032, .4, 4)), 'c94f4a') for a in np.linspace(0, 2 * math.pi, 17)[:-1]]
    p.add(p.m(spl([(-.62, -1.1), (-.56, -.62), (-.34, -.30), (0, -.22), (.34, -.30), (.56, -.62), (.62, -1.1)])), 'f0923f', puff=140, ang=80, decals=[(p.m(spl([(0, -.30), (.20, -.42), (.24, -.75), (0, -1.05), (-.24, -.75), (-.20, -.42)])), 'fdecd0')] + [(p.tube([(sx * .64, y), (sx * .36, y + .05)], [.035, .005]), 'c55f2a') for sx in (-1, 1) for y in (-.58, -.72, -.86)])
    cat(p, 0, .13, .46, 'f0923f', stripes='c55f2a', muzzle='fdecd0'); p.add(p.m(spl([(-.33, -.24), (0, -.36), (.33, -.24), (.35, -.32), (0, -.46), (-.35, -.32)])), 'c93f50', puff=30, ang=0); p.add(p.m(ell(0, -.42, .058)), 'ffcf4a', puff=55, ink=.8)
    for x, y, r, c, n in ((-.60, -.62, .20, 'ee6f80', 6), (.60, -.60, .21, 'ee6f80', 6), (-.40, -.84, .17, 'fffaf0', 8), (.40, -.84, .17, 'fffaf0', 8), (-.68, -.88, .14, 'b793ee', 5), (.68, -.88, .14, 'b793ee', 5), (0, -.88, .19, 'ee6f80', 6)):
        for a in (35, 145, 260): p.add(p.m(tr(spl([(0, 0), (.5, .22), (1, 0), (.5, -.22)]), x, y, r * 1.35, a + x * 40)), '5f9f68', puff=30, ink=.7, cast=6)
        flower(p, x, y, r, c, n=n, rot=x * 90, k=.38 if n < 8 else .28)
    for sx in (-1, 1): flower(p, sx * .62, .84, .13, 'ee6f80', n=6); p.pen(spl([(sx * .50, .90), (sx * .30, .94), (sx * .12, .90)], False), 8, 'c9824a'); p.pen(spl([(sx * .70, .70), (sx * .73, .50), (sx * .70, .34)], False), 8, 'c9824a')
    border(p, .035, 'fbe6bd')
@art(.76, 1, '232a5c', line=.75)
def moonlit(p):
    """A cat on a roof under a very big moon."""
    grad(p, [(-1, '8a6fc0'), (-.2, '4f4c9c'), (.5, '262c66'), (1, '191c48')]); r = np.random.default_rng(5); cx, cy = .06, .28
    for rr_, c in ((.62, '3a3f86'), (.54, '4c4f9c')): p.fill(p.m(ell(cx, cy, rr_)), c, .8)
    for i in range(46): x, y = r.uniform(-.74, .74), r.uniform(-.2, .97); p.dot(x, y, r.uniform(.004, .009), col='fdf0d8')
    for x, y, s in ((-.56, .78, .075), (.60, .84, .055), (-.62, .20, .05), (.64, -.04, .05), (-.30, .90, .04)): p.fill(p.m(star(x, y, s, .22, 4)), 'fff0b8')
    p.add(p.m(ell(cx, cy, .45)), 'fbe3a0', puff=180, ang=45, tone=.6, decals=[(p.m(ell(cx + a, cy + b, c, c * .85)), 'eecb84') for a, b, c in ((-.18, .16, .085), (.16, .20, .055), (.22, -.06, .10), (-.05, -.10, .05), (-.26, -.12, .045), (.05, .32, .035))])
    for x, y, s in ((-.52, .02, .30), (.56, .40, .24)): p.add(cloudq(p, x, y, s), 'b7a6e8', puff=60, ink=.8, grad='7f74c4', cast=0)
    for i, (x, h, w, c) in enumerate(((-.64, -.26, .22, '3d3a78'), (-.26, -.38, .17, '4a4488'), (.66, -.22, .20, '3d3a78'), (.34, -.40, .15, '4a4488'))):
        flat(p, p.m([(x - w, -1.1), (x - w, h - .14), (x, h + .10), (x + w, h - .14), (x + w, -1.1)]), c, puff=10, ink=.8); [flat(p, p.m(rr(x + a, h - .24 - b, .035, .05, .01)), 'ffd873', ink=.6) for a in (-.07, .07) for b in (0, .17) if (i + int(a * 100) + int(b * 10)) % 3]
    p.add(p.m([(-.9, -.80), (-.36, -.52), (.42, -.52), (.9, -.80), (.9, -1.1), (-.9, -1.1)]), 'a8485c', puff=30, ang=0)
    for j in range(5): [p.pen(arc(-.78 + i * .13 + .065 * (j % 2), -.60 - j * .085, .065, 190, 350), 4.5) for i in range(13)]
    p.add(p.m([(.42, -.72), (.42, -.36), (.60, -.36), (.60, -.80)]), '8a5a6a', puff=20); p.add(p.m(rr(.51, -.35, .12, .035, .01)), '6b4458', puff=20)
    p.add(p.tube(spl([(.10, -.48), (.28, -.50), (.36, -.38), (.28, -.26), (.20, -.30)], False), [.045, .045, .035]), '2a2440', puff=40, ink=.9); p.add(p.m(spl([(-.20, -.54), (-.18, -.30), (-.10, -.10), (.0, -.04), (.10, -.10), (.18, -.30), (.20, -.54)])), '2a2440', puff=100, ang=85); cat(p, 0, .08, .215, '2a2440', inner='7a5a8a', eye='f2c23c'); border(p, .035, 'fbe3b4')
@art(.76, 1, '7a2438', line=.8)
def gig(p):
    """A gig poster for a ghost."""
    grad(p, [(-1, '6a1c3c'), (1, 'a8324a')]); q = np.ones((p.H, p.W), bool)
    for i in range(18): a = 2 * math.pi * i / 18; p.fill(p.m([(0, .10), (2 * math.cos(a), .10 + 2 * math.sin(a)), (2 * math.cos(a + .175), .10 + 2 * math.sin(a + .175))]), 'd9504a')
    tone(p, q, '3a1230', .034, fade=np.clip(np.hypot(p.X, p.Y - .1) * .8 - .30, 0, .55)); flat(p, p.m(ell(0, .10, .56)), 'fbc84c', ink=1); tone(p, p.m(ell(0, .10, .55)), 'e88a2c', .030, fade=np.clip((.2 - p.Y) * .8, 0, .7))
    for sx in (-1, 1): p.add(p.m([(sx * .33, .36), (sx * .33, .70), (sx * .07, .53)], rd=30), 'f6f0ff', puff=40); p.fill(p.m([(sx * .29, .44), (sx * .29, .60), (sx * .16, .53)], rd=15), 'f0a0b4')
    p.add(p.m(spl([(0, .58), (.29, .48), (.40, .20), (.42, -.14), (.50, -.44), (.32, -.36), (.18, -.50), (0, -.38), (-.18, -.50), (-.32, -.36), (-.50, -.44), (-.42, -.14), (-.40, .20), (-.29, .48)])), 'f6f0ff', puff=170, ang=85, grad='c4b4ec')
    for sx in (-1, 1): p.dot(sx * .145, .24, .068, .10, col='0e0a14'); p.dot(sx * .145 - .02, .285, .022, .03); p.dot(sx * .27, .10, .055, .032, col='f58fab')
    p.fill(p.m(ell(0, .07, .055, .075)), '0e0a14'); p.fill(p.m(ell(0, .035, .035, .032)), 'e85f72')
    f = lambda P: tr(P, -.02, -.16, .60, 24); p.add(p.m(f([(.10, .05), (.86, .035), (.86, -.035), (.10, -.05)])), '7a4630', puff=15); p.add(p.m(f(spl([(-.42, .0), (-.36, .22), (-.16, .20), (-.02, .13), (.12, .20), (.22, .10), (.16, -.02), (.22, -.12), (.10, -.22), (-.06, -.16), (-.20, -.24), (-.38, -.20)]))), '3fb3a6', puff=60); p.dot(*f([(-.04, 0)])[0], .045, col='0e0a14'); p.add(p.m(f(rr(.92, 0, .09, .065, .02))), '3fb3a6', puff=20); [p.pen(f([(-.26, y), (.88, y)]), 2.4, 'fdf0d8', taper=0) for y in (-.022, 0, .022)]
    for x, y, r in ((-.34, -.10, 20), (.30, -.06, -10)): p.add(p.m(ell(x, y, .085, .065, r)), 'f6f0ff', puff=60)
    text(p, 'THE BOOS', 0, .825, .235, 'fdf0d8', shadow='0e0a14', track=.012); p.fill(p.m([(-.8, -.60), (.8, -.54), (.8, -.82), (-.8, -.86)]), '17101f'); text(p, 'ONE NIGHT ONLY', 0, -.695, .125, 'fbc84c', rot=2, track=.008); text(p, 'bring a blanket', 0, -.895, .078, 'fdf0d8', track=.008); border(p, .035, 'fdf0d8')
@art(.80, 1, 'b7a2ff', line=.8)
def chrome(p):
    """Y2K star with planets and butterflies."""
    grad(p, [(-1, 'ff9fd4'), (-.1, 'b99cff'), (1, '6f8cf5')]); g = np.minimum(np.abs(np.mod(p.X / .16 + .5, 1) - .5), np.abs(np.mod(p.Y / .16 + .5, 1) - .5)) * .16; p.col += (1 - p.col) * (ss(.005, .0016, g) * .45)[..., None]
    for x, y, r, c in ((.52, .70, .17, 'ffd0ea'), (-.56, -.70, .15, '9ff0e0'), (-.58, .74, .08, 'fff0a8')): p.add(p.m(ell(x, y, r)), c, puff=1000 * r, gloss=.9, cast=0); p.dot(x - r * .35, y + r * .42, r * .24, r * .13, 35)
    st = [(-1.0, '8a7ff0'), (-.5, 'f7dcff'), (-.12, '5a55c0'), (-.05, '2a2766'), (.0, 'ffffff'), (.25, 'bcd2ff'), (.5, '7f98f5'), (.75, 'f4f7ff'), (1, 'a9b8ff')]
    def metal(cy, s): y = (p.Y - cy) / s + .12 * np.sin(p.X / s * 3); return np.stack([np.interp(y, [a for a, _ in st], [hx(b)[i] for _, b in st]) for i in range(3)], -1)
    def orb(a, b, rot, half): e = p.m(ell(0, .02, a, b, rot)) & ~p.m(ell(0, .02, a - .055, b - .045, rot)); return e & p.m(tr([(-1.4, 0), (1.4, 0), (1.4, half * 1.4), (-1.4, half * 1.4)], 0, .02, 1, rot))
    for rot in (28, -28): p.add(orb(.68, .20, rot, 1), 'fff3b0', puff=22, cast=0, ink=.8)
    p.add(p.m(star(0, .02, .74, .25, 4), rd=22), metal(.02, .74), puff=90, step=26, cast=14, vari=.6); p.add(p.m(star(0, .02, .34, .40, 4, 45), rd=14), metal(.02, .34), puff=50, cast=8, vari=.6)
    for rot in (28, -28): p.add(orb(.68, .20, rot, -1), 'fff3b0', puff=22, cast=10, ink=.8)
    for x, y, r in ((-.42, .42, .13), (.44, -.38, .12), (.62, .24, .08), (-.64, -.22, .08), (.60, -.66, .09), (-.18, .84, .08)): p.add(p.m(star(x, y, r, .2, 4), rd=3), 'ffffff', puff=0, ink=.6, cast=0, rim=0)
    for x, y, s, a in ((.42, .40, .16, -18), (-.40, -.44, .14, 20)):
        for sx in (-1, 1): p.add(p.m(tr(spl([(.04, .0), (.40, .66), (.98, .70), (.84, .10), (.40, -.08)]), x, y, s, a, sx)), 'ff8fc8', puff=40, ink=.8); p.add(p.m(tr(spl([(.04, .0), (.44, -.10), (.70, -.50), (.36, -.72)]), x, y, s, a, sx)), 'fff0a8', puff=30, ink=.8)
        p.add(p.m(tr(rr(0, 0, .07, .42, .06), x, y, s, a)), '3a2f6b', puff=20, ink=.6)
    flat(p, p.m(rr(0, -.845, .66, .085, .085)), '3a2f6b', ink=.8); text(p, 'STAR CAT 2000', 0, -.845, .125, 'ffffff', track=.012); border(p, .035, 'f4f0ff')
@art(.8, .8, '8a2a42', line=.9)
def sleeve(p):
    """The record sleeve between the records."""
    grad(p, [(-.8, '5a1c3c'), (.8, 'c9504a')]); flat(p, p.m(ell(0, .10, .56)), 'f7c85a', ink=.8); flat(p, p.m(ell(0, .10, .44)), 'f08a3e', ink=.5); flat(p, p.m(ell(0, .10, .32)), 'd9484a', ink=.5); cat(p, 0, .06, .36, '2f2840', inner='8a5a78', eye='f2c23c')
    for sx in (-1, 1): p.add(p.m(ell(sx * .37, .02, .095, .14)), '3fb3a6', puff=80)
    p.pen(arc(0, .06, .40, 12, 168), 20, taper=0); p.pen(arc(0, .06, .40, 14, 166), 11, '3fb3a6', taper=0); text(p, 'LOW PURR', 0, -.56, .24, 'fdf0d8', shadow='0e0a14', track=.02); border(p, .03, 'fdf0d8', 3)
@art(.36, 1, '2f8f96', line=.9)
def deck_a(p):
    """Skateboard: sun, wave and a paw."""
    grad(p, [(-1, '1f5f7a'), (0, '3fa8a4'), (1, 'f7c85a')]); 
    for i in range(9): p.fill(p.m([(0, .34), (1.4 * math.cos(.35 * i), .34 + 1.4 * math.sin(.35 * i)), (1.4 * math.cos(.35 * i + .175), .34 + 1.4 * math.sin(.35 * i + .175))]), 'f0a040')
    p.add(p.m(ell(0, .36, .27)), 'e2533f', puff=60, cast=0); [p.dot(sx * .09, .40, .026, .04, col='0e0a14') for sx in (-1, 1)]; [p.pen(arc(sx * .035, .31, .035, 180, 360), 6) for sx in (-1, 1)]
    for i, c in enumerate(('fdf0d8', '3f86b8', '23407a')): y = .06 - i * .20; p.add(p.m([(-.5, -1.1)] + [(x, y + .07 * abs(math.sin((x + i * .13) * 9)) ** .7) for x in np.linspace(-.4, .4, 60)] + [(.5, -1.1)]), c, puff=20, cast=8)
    p.fill(p.m([(-.5, -.52), (.5, -.44), (.5, -.50), (-.5, -.58)]), 'fdf0d8'); paw(p, 0, -.72, .17, 'f7c85a', ink=.9, puff=40); p.fill(p.m([(-.5, -.92), (.5, -.86), (.5, -.90), (-.5, -.96)]), 'fdf0d8')
@art(.36, 1, 'e2533f', line=.9)
def deck_b(p):
    """Skateboard: a loud cat on checks."""
    grad(p, [(-1, 'c93f3c'), (1, 'f0703f')]); k = .12; q = (np.mod(np.floor(p.X / k + 50) + np.floor(p.Y / k + 50), 2) == 0) & ((p.Y > .44) | (p.Y < -.46)); p.fill(q, 'fdf0d8'); p.fill((p.Y > .44) & ~q | (p.Y < -.46) & ~q, '2a2436')
    for s in (.44, -.46): p.pen([(-.4, s), (.4, s)], 8, taper=0)
    for i in range(16): a = 2 * math.pi * i / 16; p.fill(p.m([(0, 0), (.8 * math.cos(a), .8 * math.sin(a)), (.8 * math.cos(a + .2), .8 * math.sin(a + .2))]) & (np.abs(p.Y + .01) < .44), 'f7c85a')
    cat(p, 0, -.02, .30, '2f2840', inner='e2533f', mood='angry', eye='f2c23c'); p.fill(p.m(spl([(-.10, -.16), (0, -.13), (.10, -.16), (.07, -.24), (-.07, -.24)])), '0e0a14'); p.add(p.m(spl([(-.05, -.19), (.05, -.19), (.055, -.32), (0, -.36), (-.055, -.32)])), 'f07f98', puff=30, ink=.8); p.pen([(0, -.20), (0, -.31)], 4); [p.fill(p.m([(sx * .085, -.155), (sx * .045, -.145), (sx * .06, -.20)]), 'fffaf0') for sx in (-1, 1)]
    text(p, 'SCRATCH', 0, .30, .13, 'fdf0d8', shadow='0e0a14')
def make(n): return patient(lambda: draw(n))
def draw(n):
    if not (os.environ.get('INK_S')): Pic.S = 1200
    f, w, h, bg, k = ART[n]; p = Pic(w, h, bg=bg, seed=sum(map(ord, n)) % 90, **k); f(p); os.makedirs('build/prints', exist_ok=True); Image.fromarray((p.art()[..., :3] * 255 + .5).astype(np.uint8)).save('build/prints/%s.png' % n); return n
if __name__ == '__main__':
    import gate; gate.enter('light')      # one preview at a time on this PC
    from concurrent.futures import ProcessPoolExecutor
    a = sys.argv[1:]
    with ProcessPoolExecutor(int(os.environ.get('JOBS', 1))) as ex:
        for n in ex.map(make, list(ART) if a == ['all'] else a): print(n, flush=True)
