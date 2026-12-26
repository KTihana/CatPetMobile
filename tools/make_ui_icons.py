"""Every small picture of the interface, painted by hand in code (tools/ink_icon.py), with ink, gouache strokes, light from the upper left and plum shade.
  python tools/make_ui_icons.py            all of them
  python tools/make_ui_icons.py ic_love st_bow ...     just these
Afterwards import. ic_* are icons, st_* are scrapbook stickers with a cut paper border."""
import os, re, sys, json
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, 'tools'); from ink_icon import *
ALL = {}
def ico(f): ALL[f.__name__] = f; return f
RED, ROSE, ORANGE, GOLD, CREAM, PLUM, LILAC, TEAL, MINT, SKY, BLUE, GREEN, BROWN, PINK = 'e3434f', 'e85f86', 'f08a3e', 'f7bd3c', 'fdf0d8', '5a3568', 'b793ee', '3fb3a6', '86dcb8', '7cc6f2', '3f86dc', '5cb867', 'a9693f', 'f7a0bd'
# ------------------------------------------------------------------ parts used again and again
def glint(p, x, y, s=.12, rot=40): p.dot(x, y, s, s * .48, rot); p.dot(x - s * 1.25, y - s * 1.45, s * .34, s * .30, rot)
def spark(p, x, y, r, col='fff6da', rot=0, line=.8): p.add(p.m(star(x, y, r, .30, 4, rot), rd=8), col, puff=0, ink=line, cast=0, rim=0)
def paw(p, x, y, s, col=CREAM, rot=0, puff=70, ink=1.0, **k):
    """Pad and four toes."""
    f = lambda P: tr(P, x, y, s, rot)
    for tx, ty, a, b, r in ((-.62, .18, .19, .26, 28), (-.25, .56, .20, .28, 8), (.25, .56, .20, .28, -8), (.62, .18, .19, .26, -28)): p.add(p.m(f(ell(tx, ty, a, b, r))), col, puff=puff, ink=ink, **k)
    p.add(p.m(f(spl([(0, .12), (.30, -.05), (.52, -.38), (.36, -.66), (0, -.58), (-.36, -.66), (-.52, -.38), (-.30, -.05)]))), col, puff=puff * 1.4, ink=ink, **k)
def pawflat(p, x, y, s, col, rot=0, op=1):
    f = lambda P: tr(P, x, y, s, rot); q = p.m(*[f(ell(tx, ty, a, b, r)) for tx, ty, a, b, r in ((-.62, .18, .18, .25, 28), (-.25, .56, .19, .27, 8), (.25, .56, .19, .27, -8), (.62, .18, .18, .25, -28))]) | p.m(f(spl([(0, .12), (.30, -.05), (.52, -.38), (.36, -.62), (0, -.54), (-.36, -.62), (-.52, -.38), (-.30, -.05)]))); p.fill(q, col, op); return q
def cat(p, x, y, s, fur, inner='ee9a94', eye='4fa24a', stripes=None, muzzle=None, mood='', rot=0, patch=None, eyes=1.0):
    """A cat's face from the front, in the cats' own proportions."""
    f = lambda P: tr(P, x, y, s, rot); t = lambda a, b: tuple(f([(a, b)])[0])
    for sx in (-1, 1):
        flat = mood == 'angry'; E = [(sx * .90, .18), (sx * (1.10 if flat else .86), .72 if flat else 1.08), (sx * .16, .62)]; p.add(p.m(f(E), rd=60 * s), fur if not patch or sx < 0 else patch, puff=60, ang=70); I = [(sx * .80, .36), (sx * (.98 if flat else .78), .60 if flat else .86), (sx * .36, .60)]; p.add(p.m(f(I), rd=45 * s), inner, puff=0, ink=.35, cast=0, rim=0, tone=1)
    H = spl([(0, .74), (.50, .68), (.88, .36), (.98, -.08), (.80, -.50), (.42, -.74), (0, -.78), (-.42, -.74), (-.80, -.50), (-.98, -.08), (-.88, .36), (-.50, .68)]); q = p.m(f(H)); D = []
    if patch: D.append((p.m(f(spl([(.05, .9), (.02, .4), (.20, .0), (.55, -.25), (1.2, -.2), (1.2, 1)]))), patch))
    if muzzle: D.append((p.m(f(spl([(0, .02), (.26, -.18), (.50, -.52), (.30, -.95), (-.30, -.95), (-.50, -.52), (-.26, -.18)]))), muzzle))
    if stripes:
        D += [(p.tube(f([(a, .80), (a * .72, .44)]), [.065 * s, .012 * s]), stripes) for a in (-.34, 0, .34)] + [(p.tube(f([(sx * 1.02, b), (sx * .72, b + .02)]), [.055 * s, .010 * s]), stripes) for sx in (-1, 1) for b in (.02, -.24)]
    p.add(q, fur, puff=430 * s, decals=D, ang=60)
    for sx in (-1, 1):
        ex, ey = sx * .43, -.04
        if mood == 'sleep': p.pen(f(arc(ex, ey + .08, .22, 200, 340)), 13 * s ** .5); continue
        if mood == 'happy': p.pen(f(arc(ex, ey - .12, .22, 20, 160)), 14 * s ** .5); continue
        E = p.m(f(ell(ex, ey, .27 * eyes, .33 * eyes, 0)))
        if mood == 'angry': E = E & p.m(f([(sx * .02, -.10), (sx * 1.0, .42), (sx * 1.0, -1), (sx * .02, -1)]))
        p.fill(E, '0e0a14'); I = E & p.m(f(ell(ex, ey - .02, .205 * eyes, .265 * eyes))); p.fill(I, eye); p.fill(I & p.m(f(ell(ex, ey - .19, .20 * eyes, .15 * eyes))), 'f2e27a' if eye != '3f86dc' else 'a8e2ff', .75)
        p.fill(E & p.m(f(ell(ex, ey + .01, .115 * eyes, .20 * eyes))), '0e0a14'); a = t(ex - .09, ey + .13); p.dot(*a, .085 * s, .095 * s); a = t(ex + .10, ey - .13); p.dot(*a, .036 * s)
        if mood == 'angry': p.pen(f([(sx * .06, .06), (sx * .74, .44)]), 17 * s ** .5, taper=.1)
        else: p.pen(f([(ex + sx * .22, ey + .20), (ex + sx * .36, ey + .32)]), 8 * s ** .5, taper=.25)
    p.fill(p.m(f([(-.085, -.32), (.085, -.32), (0, -.43)]), rd=22 * s), '0e0a14'); p.fill(p.m(f([(-.055, -.335), (.055, -.335), (0, -.41)]), rd=14 * s), 'd9667a')
    if mood == 'angry': p.pen(f(arc(0, -.66, .15, 25, 155)), 9 * s ** .5)
    else:
        for sx in (-1, 1): p.pen(f(arc(sx * .105, -.44, .105, 180 if sx > 0 else 180, 360)), 8 * s ** .5, taper=.2)
def steam(p, x, y, h=.42, col='fff8ec'):
    for i in (-1, 0, 1): a = np.linspace(0, 1, 30); p.add(p.tube(np.stack([x + i * .26 + .07 * np.sin(a * 6.5 + i), y + a * h * (1.18 if i == 0 else 1)], 1), [.020, .050, .050, .014]), col, puff=30, ink=.7, cast=0, rim=0, ang=90)
def bubble(p, x, y, r, col='bfe8fb'):
    p.add(p.m(ell(x, y, r)), col, puff=1000 * r, ink=.8, cast=8, tone=.55); p.pen(arc(x, y, r * .70, 118, 165), 9 * (r / .16) ** .5, 'fffdf6'); p.dot(x + r * .38, y - r * .42, r * .13, op=.8)
def phone(p, x, y, rot, s=1.0):
    s *= 1.22
    p.add(p.m(rr(x, y, .36 * s, .66 * s, .10 * s, rot)), '5b6fd0', puff=60); p.add(p.m(rr(x, y, .27 * s, .52 * s, .05 * s, rot)), 'bfeaf6', puff=0, ink=.7, cast=0, grad='f7c3dc', ang=90); q = p.m(rr(x, y, .27 * s, .52 * s, .05 * s, rot)); a = tr([(-.30, .12), (.06, .56), (-.10, .60), (-.40, .30)], x, y, s, rot); p.fill(q & p.m(a), 'ffffff', .55); pawflat(p, *tr([(0, -.10)], x, y, s, rot)[0], .20 * s, 'e85f86', rot)
def bowl(p, y=-.42, col=ROSE, rim='f58fab', fill='8a4f33', w=.86, h=.62, mark=None):
    p.add(p.m(ell(0, y - h, w * .60, .10)), rim, puff=60)
    p.add(p.m(spl([(-w, y), (-w * .97, y - h * .32), (-w * .76, y - h * .86), (-w * .45, y - h * 1.04), (0, y - h * 1.09), (w * .45, y - h * 1.04), (w * .76, y - h * .86), (w * .97, y - h * .32), (w, y), (0, y + .04)])), col, puff=260, ang=15)
    p.add(p.m(ell(0, y, w, w * .24)), rim, puff=45, ang=0); p.add(p.m(ell(0, y - .005, w * .84, w * .165)), fill, puff=0, ink=.7, cast=0, rim=0)
    if mark: mark(0, y - h * .62)
def tub(p, y=0):
    for x in (-.52, .52): p.add(p.m(spl([(x - .12, y - .46), (x + .12, y - .46), (x + .16 * np.sign(x), y - .66), (x + .05 * np.sign(x), y - .76), (x - .08 * np.sign(x), y - .64)])), GOLD, puff=60)
    p.add(p.m(spl([(-.92, y), (-.86, y - .26), (-.66, y - .50), (-.30, y - .58), (.30, y - .58), (.66, y - .50), (.86, y - .26), (.92, y), (0, y + .02)])), 'f58fab', puff=280, ang=15); p.add(p.m(rr(0, y, 1.0, .085, .08)), 'fdf0d8', puff=60, ang=0)
def foam(p, y, blobs, col='f4fbff'):
    q = np.zeros((p.H, p.W), bool)
    for x, dy, r in blobs: q |= p.m(ell(x, y + dy, r))
    p.add(q, col, puff=130, tone=.8, ang=45)
    for x, dy, r in blobs[1::2]: p.pen(arc(x, y + dy, r * .72, 95, 170), 6, '9cc3ea', op=.9)
# ------------------------------------------------------------------ hearts, stars, money
@ico
def ic_love(p): p.add(p.m(heart(0, 0, .86, -8)), 'ee4a62', puff=330, grad='cf2f5e', ang=45); glint(p, -.40, .43, .17)
@ico
def ic_heartbroken(p):
    z = [(0, 1.2), (0, .36), (.15, .24), (-.12, .0), (.12, -.26), (-.04, -.50), (0, -.80), (0, -1.2)]; H = heart(0, 0, .82)
    for sx, r, dx in ((-1, 9, -.10), (1, -9, .10)):
        cutr = p.m(tr(z + [(sx * 2, -1.2), (sx * 2, 1.2)], dx, 0, 1, r)); p.add(p.m(tr(H, dx, 0, 1, r)) & cutr, 'a897c9', puff=190, grad='8a6fb0', ang=60)
    glint(p, -.52, .40, .12)
    p.add(p.m(spl([(.30, -.62), (.38, -.76), (.30, -.88), (.22, -.76)])), SKY, puff=60, ink=.7)
@ico
def ic_star(p): p.add(p.m(star(0, 0, .95, .54, 5, 6), rd=110), 'ffd651', puff=300, grad='fbae38', ang=60); glint(p, -.20, .36, .11, 55)
@ico
def ic_coin(p):
    p.add(p.m(ell(.06, -.07, .84)), 'cf7f2c', puff=90, ang=45); p.add(p.m(ell(-.03, .03, .84)), 'ffcf4a', puff=70, ang=45, grad='f9b03c'); p.add(p.m(ell(-.03, .03, .64)), 'ffd964', puff=0, ink=.7, cast=0, rim=0, ang=45, grad='fbb944'); paw(p, -.03, .02, .50, 'e08a2c', ink=.8, puff=60)
    p.pen(arc(-.03, .03, .74, 112, 160), 10, 'fffdf6'); p.pen(arc(-.03, .03, .74, 98, 104), 9, 'fffdf6'); spark(p, .66, .62, .24)
# ------------------------------------------------------------------ care
def kibble(p, y):
    r = np.random.default_rng(4)
    for x, dy in ((-.52, .02), (.50, .03), (-.28, .05), (.26, .06), (0, .03), (-.40, .16), (.40, .17), (-.14, .20), (.16, .21), (-.25, .33), (.25, .33), (0, .37), (0, .12)): p.add(p.m(star(x, y + dy, .165, .72, 5, r.uniform(0, 70)), rd=35) if (x * 100) % 3 < 1.5 else p.m(ell(x, y + dy, .15, .125, r.uniform(0, 90))), ('c98046', 'b4683a', 'd99556')[int(r.integers(3))], puff=100, ink=.8, cast=10)
@ico
def ic_food(p):
    bowl(p, -.20, TEAL, '8fe0cc'); kibble(p, -.16); p.add(p.m(spl([(-.80, -.22), (-.5, -.34), (0, -.39), (.5, -.34), (.80, -.22), (.86, -.25), (.5, -.43), (0, -.48), (-.5, -.43), (-.86, -.25)])), '8fe0cc', puff=30, ink=.7, cast=0, ang=0)
    f = lambda P: tr(P, .02, -.62, .24); p.fill(p.m(f(ell(-.2, 0, .85, .50))) | p.m(f([(.4, 0), (1.15, .55), (1.0, 0), (1.15, -.55)]), rd=10), 'fdf0d8'); p.dot(-.15, -.59, .026, col='0e0a14')
@ico
def ic_water(p):
    D = lambda x, y, s, r=0: tr(spl([(0, 1.0), (.16, .66), (.44, .20), (.60, -.20), (.52, -.58), (.26, -.82), (0, -.88), (-.26, -.82), (-.52, -.58), (-.60, -.20), (-.44, .20), (-.16, .66)]), x, y, s, r)
    p.add(p.m(D(-.10, .04, .98)), '3f9be8', puff=300, grad='2c62c8', ang=75); p.pen(arc(-.12, -.18, .38, 125, 190), 20, 'fffdf6'); p.dot(-.25, .30, .045, .07, -25); p.pen(arc(-.10, -.20, .40, 285, 335), 13, '9fe0ff', op=.8); p.add(p.m(D(.68, .42, .34, -14)), '5cb6f0', puff=150, ink=.9); p.dot(.61, .38, .035, .06)
@ico
def ic_bath(p):
    tub(p, -.12); foam(p, -.02, [(-.62, .06, .22), (-.32, .16, .27), (.04, .20, .30), (.38, .13, .25), (.66, .05, .20)]); bubble(p, .54, .62, .20); bubble(p, -.56, .56, .15); bubble(p, .05, .76, .13); pawflat(p, 0, -.42, .17, 'fdf0d8')
def yarn(p, x, y, r, col='ec5f7c', seed=2):
    q = p.m(ell(x, y, r)); p.add(q, col, puff=1000 * r, ang=30)
    f = lambda P, rot: tr(P, x, y, r, rot)
    for rot, off in ((28, (-.75, -.45, -.15, .15, .45, .75)), (-52, (-.62, -.34, -.06, .22, .50))):
        for o in off:
            t = np.linspace(-1, 1, 40); c = q & (p.m(f([(-2, -.02), (2, .36), (2, 2), (-2, 2)], 0)) if rot > 0 else ~p.m(f([(-2, -.02), (2, .36), (2, 2), (-2, 2)], 0))); p.pen(f(np.stack([t * 1.02, o + .30 * (1 - t * t) * (.6 if o < 0 else 1)], 1), rot), 7.5 * (r / .7) ** .5, '4a1a3c', taper=0, op=.88, clip=c); p.pen(f(np.stack([t * 1.02, o + .075 + .30 * (1 - t * t) * (.6 if o < 0 else 1)], 1), rot), 6 * (r / .7) ** .5, 'ffd0cf', taper=.2, op=.45, clip=c & p.m(ell(x - .16 * r, y + .18 * r, r * .72)))
    p.pen(f([(-1.0, -.10), (-.4, .10), (.3, .20), (.98, .22)], 0), 10 * (r / .7) ** .5, taper=0, clip=q)
@ico
def ic_play(p): p.add(p.tube(spl([(-.10, -.66), (.35, -.80), (.70, -.70), (.62, -.50), (.80, -.42), (.98, -.55)], False), .052), 'ec5f7c', puff=52, ang=0); yarn(p, -.10, .04, .76)
def moon(p, x, y, s, rot=-14, col='ffde72', g='fcb84c'): p.add(p.m(tr(ell(0, 0, 1), x, y, s, 0)) & ~p.m(tr(ell(.46, .22, .80), x, y, s, rot + 14)), col, puff=260 * s, grad=g, ang=80)
def zed(p, x, y, s, col, rot=-8): p.add(p.m(tr([(-1, 1), (1, 1), (1, .52), (-.10, -.50), (1, -.50), (1, -1), (-1, -1), (-1, -.52), (.10, .50), (-1, .50)], x, y, s, rot), rd=30), col, puff=50, ink=.9)
@ico
def ic_sleep(p): moon(p, -.10, -.06, .84); p.pen(arc(-.50, -.05, .13, 200, 340), 12); p.dot(-.56, -.27, .09, .06, col='f08a6c', op=.75); p.pen(arc(-.36, -.30, .10, 210, 330), 9); zed(p, .34, .30, .20, 'b793ee'); zed(p, .74, .70, .145, 'cdb0f6')
def fish(p, x=0, y=0, s=1.0, col='f79a4b', fin='e4633a', belly='fde0b2', rot=0):
    f = lambda P: tr(P, x, y, s, rot)
    p.add(p.m(f(spl([(.42, .06), (.62, .30), (.90, .46), (.84, .12), (.80, -.02), (.88, -.30), (.62, -.22), (.42, -.02)]))), fin, puff=70 * s, ang=0); p.pen(f([(.60, .10), (.80, .30)]), 6); p.pen(f([(.60, 0), (.78, -.14)]), 6); p.add(p.m(f(spl([(-.14, .34), (.06, .62), (.32, .58), (.36, .26)]))), fin, puff=70 * s, ang=90)
    p.add(p.m(f(spl([(-.90, .02), (-.72, .28), (-.35, .44), (.10, .38), (.50, .10), (.52, .0), (.10, -.32), (-.35, -.42), (-.74, -.24)]))), col, puff=300 * s, ang=0, decals=[(p.m(f(spl([(-.95, -.05), (-.5, -.16), (0, -.12), (.5, 0), (.5, -.6), (-.9, -.6)]))), belly)], tone=.8); p.add(p.m(f(spl([(-.18, -.02), (.16, .10), (.20, -.20), (.0, -.22)]))), fin, puff=60 * s, ang=0); p.pen(f(arc(-.62, .02, .28, -48, 50)), 10 * s)
    for a, b in ((.02, .20), (.18, .16), (.30, .06), (-.12, .24)): p.pen(f(arc(a, b, .07, -70, 60)), 6 * s)
    a = f([(-.64, .10), (-.67, .14), (-.60, .06)]); p.dot(*a[0], .11 * s, col='0e0a14'); p.dot(*a[1], .042 * s); p.dot(*a[2], .02 * s); p.pen(f(arc(-.84, -.10, .09, 250, 350)), 7 * s)
@ico
def ic_treat(p): fish(p, rot=14); spark(p, -.78, .62, .20); spark(p, .52, -.56, .15)
# ------------------------------------------------------------------ thought pictures, for bubbles on cream paper
@ico
def ic_think_food(p): steam(p, 0, .22, .50, 'ffffff'); ic_food(p)
@ico
def ic_think_water(p): ic_water(p)
@ico
def ic_think_bath(p): ic_bath(p)
@ico
def ic_think_sleep(p):
    P = spl([(-.92, -.30), (-.50, -.26), (0, -.22), (.50, -.26), (.92, -.30), (.86, -.55), (.92, -.84), (.50, -.80), (0, -.84), (-.50, -.80), (-.92, -.84), (-.86, -.55)]); moon(p, -.02, .22, .64, -14); p.pen(arc(-.33, .20, .11, 200, 340), 12); zed(p, .42, .46, .17, 'b793ee'); zed(p, .76, .78, .12, 'cdb0f6'); p.add(p.m(P), 'a9c3f5', puff=200, ang=0, grad='8f9fe6'); p.pen([(-.80, -.42), (-.60, -.48)], 7); p.pen([(.80, -.42), (.60, -.48)], 7); p.pen([(-.20, -.40), (0, -.46), (.18, -.42)], 6); pawflat(p, 0, -.60, .13, 'fdf0d8', op=.9)
@ico
def ic_think_love(p): p.add(p.m(heart(.58, .50, .34, 14)), 'f78fae', puff=150, ink=.9); glint(p, .43, .66, .07); p.add(p.m(heart(-.12, -.08, .76, -8)), 'ee4a62', puff=300, grad='cf2f5e', ang=45); glint(p, -.47, .30, .15)
@ico
def ic_think_play(p): ic_play(p)
@ico
def ic_think_treat(p): fish(p, rot=10)
def vein(p, x, y, s, col='e3434f', ink=1.0):
    for i in range(4): a = [(.16, .92), (.20, .42), (.42, .20), (.92, .16)]; p.add(p.tube(tr(spl(a, False), x, y, s, 90 * i + 6), [.03 * s, .145 * s, .165 * s, .145 * s, .03 * s]), col, puff=110 * s, ink=ink, ang=45)
@ico
def ic_angry(p): vein(p, 0, 0, .95)
@ico
def ic_think_angry(p): cat(p, -.08, -.16, .74, 'e8743c', stripes='b8482c', muzzle='fde0b2', mood='angry', eye='f2c23c'); vein(p, .66, .62, .30, ink=.8)
# ------------------------------------------------------------------ dock and menu
@ico
def ic_town(p):
    p.add(p.m([(-.86, -.80), (-.86, .22), (-.02, .22), (-.02, -.80)], rd=30), 'f2795f', puff=45, ang=90); p.add(p.m([(-.98, .18), (-.72, .66), (-.16, .66), (.10, .18)], rd=40), '5a3568', puff=60, ang=0); p.add(p.m(ell(-.44, .40, .13)), 'ffe7a0', puff=0, ink=.8, cast=0); p.pen([(-.44, .28), (-.44, .52)], 6, taper=0); p.pen([(-.56, .40), (-.32, .40)], 6, taper=0)
    p.add(p.m([(.02, -.80), (.02, .52), (.84, .52), (.84, -.80)], rd=30), 'fbe3b4', puff=45, ang=90); p.add(p.m([(-.05, .50), (.10, .80), (.76, .80), (.92, .50)], rd=30), '3f8fc4', puff=50, ang=0)
    for x in (.24, .62): p.add(p.m(rr(x, .24, .115, .15, .03)), 'ffd873', puff=0, ink=.8, cast=0, grad='f7a94c'); p.pen([(x, .10), (x, .38)], 6, taper=0)
    for i, x0 in ((0, -.86), (1, .02)):
        w = .84 if i == 0 else .82; n = 4; y = -.10
        for j in range(n): a, b = x0 - .04 + (w + .08) * j / n, x0 - .04 + (w + .08) * (j + 1) / n; p.add(p.m(spl([(a, y + .10), (b, y + .10), (b + .01, y - .10), ((a + b) / 2, y - .20), (a - .01, y - .10)])), (('fdf0d8', TEAL), ('e3434f', 'fdf0d8'))[i][j % 2], puff=40, ink=.8, cast=12, ang=90)
    p.add(p.m([(-.72, -.80), (-.72, -.36), (-.46, -.36), (-.46, -.80)], rd=40), '7a4630', puff=30); p.dot(-.52, -.60, .025, col='ffd873'); p.add(p.m(rr(-.24, -.54, .13, .13, .03)), 'ffd873', puff=0, ink=.8, cast=0); p.add(p.m([(.52, -.80), (.52, -.36), (.76, -.36), (.76, -.80)], rd=40), '3f8f86', puff=30); p.add(p.m(rr(.26, -.54, .16, .14, .03)), 'c9edf8', puff=0, ink=.8, cast=0); p.add(p.m(rr(-.01, -.84, .98, .065, .05)), 'b9a8c8', puff=40, ang=0)
@ico
def ic_more(p):
    for sx in (-1, 1): p.add(p.m([(sx * .82, .50), (sx * .74, 1.0), (sx * .26, .72)], rd=45), 'ee6f90', puff=60); p.add(p.m([(sx * .70, .70), (sx * .67, .86), (sx * .46, .76)], rd=20), 'ffc2d2', puff=0, ink=.4, cast=0, rim=0)
    for y, c in ((.52, 'ee6f90'), (-.10, '9a6fe0'), (-.72, '43b8a4')): p.add(p.m(rr(0, y, .92, .225, .21)), c, puff=215, ang=0); p.pen([(-.66, y + .10), (-.28, y + .11)], 13, 'fffdf6'); p.dot(-.14, y + .11, .028)
@ico
def ic_home(p):
    p.add(p.m([(.36, .30), (.36, .84), (.60, .84), (.60, .30)], rd=20), 'a65d48', puff=40); p.add(p.m([(-.66, -.78), (-.66, .10), (0, .66), (.66, .10), (.66, -.78)], rd=30), 'fbe3b4', puff=50, ang=90); p.add(p.tube([(-.90, .02), (0, .76), (.90, .02)], .115), 'e5534e', puff=100, ang=40); p.add(p.m(np.r_[[(-.20, -.78)], arc(0, -.28, .20, 180, 0), [(.20, -.78)]], rd=10), '8a5236', puff=35, ang=90); p.dot(.10, -.44, .032, col='ffd873'); p.add(p.m(heart(0, .30, .15)), 'e85f86', puff=60, ink=.8)
    for x in (-.43, .43): p.add(p.m(rr(x, -.32, .125, .15, .03)), 'ffd873', puff=0, ink=.8, cast=0, grad='f7a94c'); p.pen([(x, -.46), (x, -.18)], 6, taper=0); p.pen([(x - .12, -.32), (x + .12, -.32)], 6, taper=0)
    for x in (-.52, .50): p.add(p.m(ell(x, -.76, .22, .14)), '5cb867', puff=110)
@ico
def ic_wear(p):
    p.add(p.m(ell(0, -.60, .98, .27, 0)), '4b2f63', puff=110, ang=0); p.add(p.m(spl([(-.64, .78), (-.54, .16), (-.58, -.52), (0, -.68), (.58, -.52), (.54, .16), (.64, .78), (0, .70)])), '6b4590', puff=240, ang=85); p.add(p.m(ell(0, .78, .66, .17)), '7d55a6', puff=40, ang=0); q = p.m(spl([(-.545, -.12), (0, -.26), (.545, -.12), (.575, -.50), (0, -.67), (-.575, -.50)])); p.add(q, 'ee5f84', puff=60, ang=0, ink=.8, cast=0)
    for sx in (-1, 1): p.add(p.m(spl([(.30, -.34), (.30 + sx * .30, -.12), (.30 + sx * .36, -.34), (.30 + sx * .28, -.56)])), 'fbd268', puff=90, ink=.9)
    p.add(p.m(ell(.30, -.34, .085, .10)), 'f2a445', puff=70, ink=.9)
@ico
def ic_room(p):
    for x in (-.58, .58): p.add(p.m([(x - .07, -.60), (x + .07, -.60), (x + .04, -.86), (x - .04, -.86)], rd=15), 'a9693f', puff=40)
    p.add(p.m(spl([(-.62, -.40), (-.66, .30), (-.44, .72), (0, .80), (.44, .72), (.66, .30), (.62, -.40)])), '38a89c', puff=180, ang=80)
    for x, y in ((-.24, .46), (.24, .46), (0, .24)): p.dot(x, y, .032, col='0e0a14')
    p.add(p.m(rr(0, -.52, .62, .20, .08)), '38a89c', puff=70, ang=0); p.add(p.m(rr(0, -.24, .52, .17, .14)), '7fdcc6', puff=150, ang=0)
    for sx in (-1, 1): p.add(p.m(spl([(sx * .48, -.70), (sx * .50, -.10), (sx * .60, .10), (sx * .84, .10), (sx * .94, -.12), (sx * .86, -.70)])), '46bfae', puff=130, ang=80); p.pen(arc(sx * .72, -.10, .11, 0, 330), 7)
    p.add(p.m(rr(.10, .06, .25, .23, .06, 18)), 'f7b23c', puff=110); p.fill(p.m(heart(.10, .05, .12, 18)), 'fdf0d8')
@ico
def ic_set(p):
    g = []; n = 8
    for i in range(n * 4): a = 2 * math.pi * (i - 1.5) / (n * 4); r = .94 if i % 4 in (0, 1, 2) and i % 4 != 3 else .70; 
    for i in range(n):
        c = 2 * math.pi * i / n
        for da, r in ((-.27, .70), (-.17, .95), (.17, .95), (.27, .70)): g.append((r * math.sin(c + da), r * math.cos(c + da)))
    hole = p.m(ell(0, 0, .30)); p.add(p.m(g, rd=45) & ~hole, 'b9b4d6', puff=110, ang=45, grad='8f86bd'); p.add(p.m(ell(0, 0, .52)) & ~hole, 'f7bd3c', puff=80, ang=45, ink=.8); p.pen(arc(0, 0, .42, 110, 165), 9, 'fffdf6')
@ico
def ic_photo(p):
    p.add(p.m(rr(-.52, .44, .18, .12, .05)), 'e85f86', puff=50); p.add(p.m([(-.28, .36), (-.18, .66), (.34, .66), (.44, .36)], rd=50), '6b4590', puff=60); p.add(p.m(rr(0, -.10, .94, .56, .16)), 'b793ee', puff=110, ang=0, decals=[(p.m(rr(0, -.14, 2, .24, .01)), '6b4590')]); p.add(p.m(ell(.06, -.10, .48)), 'fdf0d8', puff=60, ang=45); p.add(p.m(ell(.06, -.10, .36)), '27356e', puff=30, ang=45, ink=.9, cast=0); p.fill(p.m(ell(.06, -.10, .25)), '3f86dc'); p.fill(p.m(ell(.06, -.16, .20)) & p.m(ell(.06, -.10, .25)), '7fd0f7', .9); p.fill(p.m(ell(.06, -.10, .13)), '0e0a14'); glint(p, -.05, .05, .085); p.add(p.m(rr(.70, .26, .12, .08, .03)), 'ffe7a0', puff=30, ink=.8); p.pen([(-.74, .30), (-.50, .32)], 8, 'fffdf6')
@ico
def ic_friends(p): cat(p, .38, .20, .56, 'b7a2e0', eye='3f86dc', inner='e39ab8'); cat(p, -.30, -.22, .66, 'f0923f', stripes='c55f2a', muzzle='fdecd0')
@ico
def ic_study(p):
    p.add(p.m([(-.96, -.56), (0, -.72), (.96, -.56), (.96, -.68), (0, -.86), (-.96, -.68)], rd=20), '8a3f6a', puff=30)
    for sx in (-1, 1): p.add(p.m(spl([(0, -.72), (0, .0), (sx * .02, .64), (sx * .40, .78), (sx * .90, .66), (sx * .90, .0), (sx * .90, -.60), (sx * .45, -.54)])), 'fdf0d8', puff=70, ang=90, tone=.8)
    for y in (.48, .26, .04): p.pen([(-.76, y), (-.45, y + .06), (-.16, y - .02)], 11, '8d7fb5', taper=.06)
    p.pen([(-.76, -.24), (-.5, -.19), (-.36, -.21)], 11, '8d7fb5', taper=.06); p.add(p.m(star(.40, .26, .28, .52, 5, 8), rd=40), 'f7bd3c', puff=60, ink=.7); f = lambda P: tr(P, .52, -.10, .92, -38)
    p.add(p.m(f([(-.10, .82), (.10, .82), (.10, -.42), (0, -.72), (-.10, -.42)])), 'f29a3c', puff=60, ang=60); p.add(p.m(f([(-.10, -.42), (.10, -.42), (0, -.72)])), 'fbe3b4', puff=20, ink=.7, cast=0); p.fill(p.m(f([(-.035, -.62), (.035, -.62), (0, -.72)])), '0e0a14'); p.add(p.m(f(rr(0, .84, .10, .10, .05))), 'ee6f90', puff=60, ink=.8); p.pen(f([(.02, .70), (.02, -.40)]), 6)
# ------------------------------------------------------------------ small signs
def arrow(p, x, y, s, rot, col): p.add(p.m(tr([(-.95, .0), (-.10, .84), (-.10, .36), (.90, .36), (.90, -.36), (-.10, -.36), (-.10, -.84)], x, y, s, rot), rd=70), col, puff=190 * s, ang=rot)
@ico
def ic_left(p): arrow(p, 0, 0, .92, 0, 'fbc84c'); p.pen([(-.62, .14), (-.24, .50)], 12, 'fffdf6')
@ico
def ic_right(p): arrow(p, 0, 0, .92, 180, 'fbc84c'); p.pen([(-.70, .20), (-.20, .20)], 12, 'fffdf6')
@ico
def ic_go(p): p.add(p.m([(-.60, .84), (.84, 0), (-.60, -.84)], rd=130), '4fc58c', puff=230, ang=0, grad='2f9f86'); p.pen([(-.44, .28), (-.44, .52), (-.24, .44)], 14, 'fffdf6')
@ico
def ic_pause(p):
    for x in (-.40, .40): p.add(p.m(rr(x, 0, .26, .78, .12)), 'fdf0d8', puff=170, ang=90, grad='f5bfa8'); p.pen([(x - .11, .50), (x - .11, .10)], 13, 'ffffff')
@ico
def ic_close(p): p.add(p.tube([(-.62, .62), (.62, -.62)], .215) | p.tube([(.62, .62), (-.62, -.62)], .215), 'ea4a50', puff=200, ang=45, grad='c42f4c'); p.pen([(-.72, .58), (-.44, .32)], 14, 'fffdf6'); p.pen([(.44, .60), (.62, .74)], 11, 'fffdf6')
@ico
def ic_ok(p): p.add(p.tube(spl([(-.74, .04), (-.24, -.50), (.20, .20), (.80, .70)], False), [.20, .22, .22, .19]), '55c46f', puff=190, ang=45, grad='2f9f6a'); p.pen([(.34, .48), (.72, .78)], 13, 'fffdf6'); p.pen([(-.80, .10), (-.62, -.08)], 13, 'fffdf6')
def ring(p, a0, a1, r, w, col, head=.34, ang=45):
    e = math.radians(a1); d = 1 if a1 > a0 else -1; q = p.tube(arc(0, 0, r, a0, a1), w); c = np.array([r * math.cos(e), r * math.sin(e)]); t = np.array([-math.sin(e), math.cos(e)]) * d; nrm = np.array([math.cos(e), math.sin(e)]); return q | p.m([c + nrm * head - t * .04, c + t * head * 1.25, c - nrm * head - t * .04], rd=50)
@ico
def ic_turn(p): p.add(ring(p, 215, -65, .62, .165, 0, .40), '3fb3a6', puff=150, grad='2a8a9a'); p.pen(arc(0, 0, .70, 100, 150), 12, 'fffdf6')
@ico
def ic_reset(p):
    for r in (0, 180): p.add(ring(p, 168 + r, 28 + r, .66, .14, 0, .35), ('ea4a50', 'f08a3e')[r // 180], puff=130)
    pawflat(p, 0, -.02, .40, '0e0a14'); paw(p, 0, -.02, .36, 'fdf0d8', ink=.6, puff=40); p.pen(arc(0, 0, .73, 105, 150), 11, 'fffdf6')
@ico
def ic_mail(p):
    p.add(p.m(rr(0, 0, .94, .64, .08)), 'fdf0d8', puff=60, ang=0); p.pen([(-.86, -.56), (-.22, .02)], 8); p.pen([(.86, -.56), (.22, .02)], 8); p.add(p.m([(-.93, .62), (.93, .62), (0, -.20)], rd=60) & p.m(rr(0, 0, .94, .64, .08)), 'ffe0cf', puff=70, ang=0); p.add(p.m(heart(0, -.10, .27)), 'e3434f', puff=130); glint(p, -.12, .02, .05)
@ico
def ic_note(p):
    c = '9a6fe0'; p.add(p.m([(-.46, -.50), (-.46, .48), (.72, .82), (.72, -.20), (.52, -.20), (.52, .38), (-.26, .16), (-.26, -.50)], rd=25), c, puff=70, ang=15)
    for x, y in ((-.52, -.54), (.47, -.24)): p.add(p.m(ell(x, y, .30, .235, 18)), 'b793ee', puff=230); glint(p, x - .08, y + .08, .07)
    p.pen([(-.34, .40), (.20, .56)], 9, 'fffdf6')
@ico
def ic_mic(p):
    p.add(p.tube(arc(0, .06, .56, 180, 360), .075), 'a79fcb', puff=74); p.add(p.m(rr(0, -.66, .075, .16, .03)), 'a79fcb', puff=60); p.add(p.m(rr(0, -.84, .42, .095, .08)), 'a79fcb', puff=80, ang=0); p.add(p.m(rr(0, .34, .35, .58, .34)), 'ee6f90', puff=330, ang=90, decals=[(p.m(rr(0, .10, .5, .055, .01)), 'fbd268')])
    for i in range(3):
        for j in (-1, 0, 1): p.dot(j * .17, .36 + i * .155, .032, col='5a2444')
    glint(p, -.18, .74, .075)
@ico
def ic_lock(p):
    p.add(p.tube(np.r_[[(-.38, -.05)], arc(0, .34, .38, 180, 0), [(.38, -.05)]], .105), 'b9b4d6', puff=104); p.add(p.m(rr(0, -.34, .70, .52, .16)), 'f3b23a', puff=170, ang=15, grad='dd852f'); p.fill(p.m(ell(0, -.24, .15)) | p.m([(-.075, -.26), (.075, -.26), (.12, -.60), (-.12, -.60)], rd=15), '0e0a14')
    for sx in (-1, 1): p.fill(p.m([(sx * .145, -.23), (sx * .135, -.04), (sx * .03, -.12)], rd=8), '0e0a14')
    glint(p, -.46, -.03, .085)
@ico
def ic_gift(p):
    p.add(p.m([(-.70, -.80), (-.74, .10), (.74, .10), (.70, -.80)], rd=30), 'ee6f90', puff=70, ang=90); p.add(p.m([(-.16, -.80), (-.17, .10), (.17, .10), (.16, -.80)]), 'fbd268', puff=30, ink=.8, cast=0, ang=90); p.add(p.m(rr(0, .16, .86, .18, .06)), 'f58fab', puff=70, ang=0); p.add(p.m([(-.18, -.015), (-.18, .335), (.18, .335), (.18, -.015)]), 'ffdc80', puff=30, ink=.8, cast=0, ang=90)
    for sx in (-1, 1): p.add(p.m(spl([(0, .40), (sx * .30, .82), (sx * .62, .80), (sx * .62, .48), (sx * .30, .34)])), 'fbd268', puff=120); p.add(p.m(spl([(sx * .16, .47), (sx * .34, .66), (sx * .48, .64), (sx * .44, .50)])), 'c9782e', puff=0, ink=.6, cast=0, rim=0)
    p.add(p.m(ell(0, .44, .14, .13)), 'f2a445', puff=110)
@ico
def ic_paw(p): paw(p, 0, 0, 1.12, 'fbdfc6', puff=90, ang=60); pawflat(p, 0, -.02, .62, 'ee7f98') if 0 else None; glint(p, -.18, -.22, .085)
def beans(p): pass
@ico
def ic_game(p):
    p.add(p.m(spl([(-.50, .46), (0, .40), (.50, .46), (.84, .26), (.98, -.32), (.84, -.62), (.58, -.52), (.32, -.22), (-.32, -.22), (-.58, -.52), (-.84, -.62), (-.98, -.32), (-.84, .26)])), '7d5bd0', puff=230, ang=0); p.add(p.m(rr(-.50, .10, .24, .085, .03)) | p.m(rr(-.50, .10, .085, .24, .03)), 'fdf0d8', puff=40, ink=.9)
    for x, y, c in ((.50, .27, 'fbd268'), (.34, .10, '55c46f'), (.66, .10, 'ea4a50'), (.50, -.07, '5cb6f0')): p.add(p.m(ell(x, y, .095)), c, puff=90, ink=.8); p.dot(x - .03, y + .035, .022)
    for x in (-.10, .10): p.add(p.m(rr(x, .12, .06, .032, .03, 20)), 'cdb0f6', puff=20, ink=.7)
    p.pen([(-.72, .36), (-.44, .40)], 9, 'fffdf6')
@ico
def ic_shake(p):
    phone(p, 0, 0, 0)
    for sx in (-1, 1):
        for r, w in ((.68, .065), (.92, .065)): p.add(p.tube(arc(0, 0, r, -28 if sx > 0 else 152, 28 if sx > 0 else 208), [.02, w, w, .02]), 'f08a3e', puff=50, ink=.8)
@ico
def ic_tilt(p): phone(p, 0, 0, -16, .92); arrow(p, -.80, .14, .30, 0, 'f08a3e'); arrow(p, .80, -.14, .30, 180, 'f08a3e')
@ico
def ic_blow(p):
    for P, w in (([(-.86, .20), (.0, .22), (.42, .26), (.58, .50), (.40, .70), (.20, .56)], .085), ([(-.96, -.10), (0, -.08), (.60, -.08), (.86, .14), (.74, .36), (.58, .26)], .085), ([(-.70, -.40), (.10, -.38), (.42, -.46), (.42, -.70), (.22, -.74)], .080)): p.add(p.tube(spl(P, False), [.03, w, w, w, w * .8]), '7cc6f2', puff=85, ang=0); 
    p.pen([(-.5, .26), (.0, .27)], 8, 'fffdf6'); p.pen([(-.5, -.04), (.2, -.03)], 8, 'fffdf6')
# ------------------------------------------------------------------ new in v3
@ico
def ic_gacha(p):
    for sx in (-1, 1): p.add(p.m([(sx * .60, .60), (sx * .52, 1.0), (sx * .14, .84)], rd=40), 'ea4a50', puff=60); p.add(p.m([(sx * .50, .74), (sx * .47, .88), (sx * .28, .82)], rd=20), 'f7a0bd', puff=0, ink=.4, cast=0, rim=0)
    p.add(p.m([(-.58, -.94), (-.62, -.22), (.62, -.22), (.58, -.94)], rd=60), 'ea4a50', puff=100, ang=90, grad='c42f4c'); g = p.m(ell(0, .26, .66, .62)); p.add(g, 'cdeefa', puff=300, tone=.45)
    for x, y, c in ((-.38, -.02, 'fbd268'), (-.02, -.08, '86dcb8'), (.36, -.02, 'ee6f90'), (-.22, .20, 'b793ee'), (.18, .18, '5cb6f0'), (-.44, .30, 'f08a3e'), (.44, .32, 'fbd268')): p.add(p.m(ell(x, y, .165)) & g, c, puff=150, ink=.8, cast=8, decals=[(p.m(tr([(-1, 0), (1, 0), (1, 1), (-1, 1)], x, y, .2, 20)), 'fff7ea')])
    p.pen(arc(0, .26, .54, 115, 165), 20, 'ffffff', op=.95); p.dot(.34, .66, .06, .04, -35, op=.9); p.add(p.m(rr(0, -.26, .72, .10, .08)), 'fbd268', puff=80, ang=0); p.add(p.m(ell(-.22, -.60, .19)), 'fdf0d8', puff=60); p.add(p.m(rr(-.22, -.60, .055, .17, .04, 35)), '6b4590', puff=40, ink=.8); p.add(p.m([(.12, -.86), (.12, -.52), (.46, -.52), (.46, -.86)], rd=50), '3a2148', puff=0, ink=.8); p.add(p.m(ell(.29, -.77, .11)), '5cb6f0', puff=100, ink=.7, cast=0)
def cup(p, col='ffd04c', g='f3a236'):
    for sx in (-1, 1): p.add(p.tube(spl([(sx * .48, .60), (sx * .86, .62), (sx * .84, .20), (sx * .36, .02)], False), .075), col, puff=74, grad=g)
    p.add(p.m([(-.10, -.10), (-.10, -.50), (.10, -.50), (.10, -.10)]), g, puff=60); p.add(p.m(rr(0, -.52, .28, .075, .05)), col, puff=60, ang=0); p.add(p.m([(-.46, -.88), (-.40, -.58), (.40, -.58), (.46, -.88)], rd=30), '6b3f5a', puff=60, ang=0); p.add(p.m(rr(0, -.72, .20, .065, .02)), 'fbe3b4', puff=0, ink=.6, cast=0)
    p.add(p.m(spl([(-.58, .78), (-.56, .40), (-.38, .04), (0, -.14), (.38, .04), (.56, .40), (.58, .78), (0, .74)])), col, puff=270, ang=80, grad=g); p.add(p.m(ell(0, .78, .62, .12)), 'ffe08a', puff=40, ang=0); p.fill(p.m(ell(0, .77, .50, .065)), 'a85a28')
@ico
def ic_trophy(p): cup(p); p.add(p.m(star(0, .33, .25, .52, 5), rd=30), 'fff3c4', puff=60, ink=.8); p.pen([(-.42, .56), (-.36, .28)], 15, 'fffdf6'); spark(p, .74, .86, .17)
@ico
def ic_badge(p):
    for sx, c in ((-1, '5b6fd0'), (1, '5b6fd0')): p.add(p.m(tr([(-.20, .10), (.20, .10), (.20, -.92), (0, -.74), (-.20, -.92)], sx * .24, -.02, 1, sx * 15)), c, puff=40, ang=90, decals=[(p.m(tr([(-.06, .2), (.06, .2), (.06, -1), (-.06, -1)], sx * .24, -.02, 1, sx * 15)), 'fdf0d8')])
    n = 14; g = [((.70 + .075 * math.cos(n * t)) * math.sin(t), (.70 + .075 * math.cos(n * t)) * math.cos(t) + .24) for t in np.linspace(0, 2 * math.pi, 240, endpoint=False)]; p.add(p.m(g), 'ea4a63', puff=90, ang=45)
    for i in range(n): t = 2 * math.pi * (i + .5) / n; p.pen([(.50 * math.sin(t), .24 + .50 * math.cos(t)), (.63 * math.sin(t), .24 + .63 * math.cos(t))], 6)
    p.add(p.m(ell(0, .24, .49)), 'fbd268', puff=70, grad='f2a445'); paw(p, 0, .24, .34, 'fff3d0', ink=.75, puff=50); p.pen(arc(0, .24, .41, 110, 155), 9, 'fffdf6')
@ico
def ic_wish(p):
    for i, c in enumerate(('ee6f90', 'fbd268', '5cb6f0')): d = (i - 1) * .22; p.add(p.tube(spl([(.12 + d * .7, .10 - d * .7), (-.36 + d * .55, -.36 - d * .75), (-.84 + d * .9 + .08 * (i == 1) * -1, -.80 - d * .55)], False), [.115, .10, .02]), c, puff=90, ang=45, cast=8)
    p.add(p.m(star(.28, .26, .72, .54, 5, 14), rd=90), 'ffd651', puff=240, grad='fbae38'); glint(p, .12, .54, .09, 55); spark(p, -.55, .52, .20); spark(p, .76, -.60, .16)
@ico
def ic_trick(p):
    p.add(p.m(spl([(-.34, -.95), (-.36, -.40), (-.46, .0), (-.36, .34), (0, .44), (.36, .34), (.46, .0), (.36, -.40), (.34, -.95)])), 'f0923f', puff=230, ang=85, decals=[(p.tube([(-.6, -.60), (-.12, -.62)], [.06, .02]), 'c55f2a'), (p.tube([(.6, -.52), (.12, -.55)], [.06, .02]), 'c55f2a'), (p.tube([(-.6, -.82), (-.10, -.84)], [.06, .02]), 'c55f2a')])
    for x, y, r in ((-.38, .30, 24), (-.14, .50, 8), (.14, .50, -8), (.38, .30, -24)): p.add(p.m(ell(x, y, .165, .22, r)), 'fbdfc6', puff=140); p.fill(p.m(ell(x, y + .03, .080, .105, r)), 'e8718c')
    p.fill(p.m(spl([(0, .20), (.20, .04), (.24, -.12), (0, -.14), (-.24, -.12), (-.20, .04)])), 'e8718c')
    for a in (40, 90, 140, 8, 172): c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); p.add(p.tube([(c * .78, .20 + s_ * .72), (c * 1.02, .20 + s_ * .96)], [.030, .055]), 'fbd268', puff=50, ink=.8)
def polaroid(p, x, y, s, rot):
    f = lambda P: tr(P, x, y, s, rot); p.add(p.m(f(rr(0, 0, .52, .62, .03))), 'fffaf0', puff=25); q = p.m(f(rr(0, .09, .42, .42, .02))); p.add(q, '8fd6f2', puff=0, ink=.7, cast=0, rim=0, grad='fbd9b0'); return f, q
@ico
def ic_scrapbook(p):
    p.add(p.m(rr(.05, -.06, .74, .86, .08)), 'fdf0d8', puff=30); p.add(p.m(rr(-.03, .0, .76, .86, .08)), 'e85f86', puff=60, ang=90, decals=[(p.m(rr(-.74, 0, .14, 2, .01)), 'a53a68')]); f, q = polaroid(p, .12, .06, .82, -8); a = f([(0, .02)])[0]; cat(p, a[0], a[1], .25, 'f0923f', mood='happy'); p.add(p.m(f(rr(0, .62, .22, .085, .01, 6))), '86dcb8', puff=0, ink=.7, cast=8, decals=[(p.m(f(rr(i * .12, .62, .02, .2, .01, 6))), 'fdf0d8') for i in (-1, 0, 1)]); p.add(p.m(heart(.44, -.62, .19, -12)), 'fbd268', puff=70, ink=.9)
    for y in (-.62, -.30, .30, .62): p.add(p.tube([(-.90, y), (-.66, y)], .045), 'b9b4d6', puff=44, ink=.8)
@ico
def polaroid_(p): f, q = polaroid(p, 0, 0, 1.35, -7); a = f([(0, -.02)])[0]; cat(p, a[0], a[1], .40, 'f0923f', stripes='c55f2a', muzzle='fdecd0', mood='happy')
@ico
def ic_sticker(p):
    c = ell(0, 0, .88); q = p.m(c); fold = p.m([(.16, -1.2), (1.2, -.02), (1.2, -1.2)]); p.add(q & ~fold, 'fbd268', puff=60, ang=45, grad='f7a94c'); 
    for sx in (-1, 1): p.dot(-.10 + sx * .32, .20, .10, .15, col='0e0a14'); p.dot(-.13 + sx * .32, .26, .035, .045); p.dot(-.10 + sx * .52, -.06, .10, .06, col='f07f6c', op=.8)
    for sx in (-1, 1): p.pen(arc(-.10 + sx * .10, -.04, .10, 180, 360), 11, taper=.15)
    p.add(p.m(spl([(.20, -.86), (.24, -.50), (.10, -.22), (.42, -.24), (.86, -.08), (.62, -.42)])), 'fff7ea', puff=110, ang=45)
@ico
def ic_rooms(p):
    p.add(p.m(rr(0, -.02, .62, .90, .05)), '8a5236', puff=60, ang=90); p.add(p.m([(-.48, -.88), (-.48, .74), (.48, .74), (.48, -.88)]), 'ffe08a', puff=0, ink=.8, cast=0, grad='f7a94c'); p.glow(.05, -.1, .7, 'fff8d8', .8); p.add(p.m([(-.48, .74), (.14, .56), (.14, -.98), (-.48, -.86)], rd=12), '3fb3a6', puff=40, ang=90)
    for a, b in ((.42, .08), (-.10, -.66)): p.add(p.m([(-.36, a + .15), (.03, a + .04), (.03, b + .0), (-.36, b + .06)], rd=20), '2f9088', puff=30, ink=.7, cast=0)
    p.add(p.m(ell(.055, -.10, .055)), 'fbd268', puff=50, ink=.8); p.add(p.m(rr(0, -.93, .82, .07, .05)), 'b793ee', puff=50, ang=0); pawflat(p, .32, -.60, .12, 'c9782e', 10, .8); pawflat(p, .30, -.22, .10, 'c9782e', -8, .6)
@ico
def ic_balcony(p):
    q = p.m(np.r_[[(-.84, -.40)], arc(0, .10, .84, 180, 0), [(.84, -.40)]]); p.add(q, '8fd6f5', puff=0, grad='fde3b8', ang=0); p.fill(p.m(star(.36, .50, .36, .66, 12)) & q, 'fff0b0', .8); p.add(p.m(ell(.36, .50, .20)), 'ffcf4a', puff=160, ink=.8, cast=0)
    foamq = p.m(ell(-.42, .30, .17)) | p.m(ell(-.22, .36, .19)) | p.m(ell(-.04, .28, .14)) | p.m(rr(-.24, .22, .30, .09, .08)); p.add(foamq, 'fffaf0', puff=100, ink=.8, cast=0)
    p.add(p.m(ell(-.40, -.42, .46, .30)) & q, '5cb867', puff=120, ink=.8); p.add(p.m(ell(.42, -.44, .48, .24)) & q, '3f9f6a', puff=120, ink=.8)
    for x in (-.72, -.36, 0, .36, .72): p.add(p.tube([(x, -.16), (x, -.80)], .050), 'fdf0d8', puff=48, ink=.9)
    p.add(p.m(rr(0, -.14, .98, .085, .06)), 'fdf0d8', puff=60, ang=0); p.add(p.m(rr(0, -.84, .98, .10, .06)), 'e9b98a', puff=60, ang=0)
    for x, y, c in ((-.36, .10, 'ee6f90'), (.0, .22, 'fff3c4'), (.36, .08, 'b793ee')): p.add(p.tube([(x * .7, -.16), (x, y)], .026), '3f9f6a', puff=20, ink=.7); p.add(p.m(star(x, y, .21, .62, 5, x * 90), rd=60), c, puff=60, ink=.8); p.dot(x, y, .058, col='f7a94c')
    p.add(p.m([(-.36, -.10), (-.28, -.50), (.28, -.50), (.36, -.10)], rd=30), 'd9704a', puff=90)
@ico
def ic_den(p):
    p.add(p.m([(-.34, -.50), (.34, -.50), (.42, -.70), (-.42, -.70)], rd=30), 'cbbba6', puff=50); p.add(p.m(rr(0, .16, .86, .68, .14)), 'e9dcc4', puff=110, ang=0); p.add(p.m(rr(0, .22, .66, .48, .12)), '1f3f4a', puff=60, ink=.9, cast=0, rim=0); q = p.m(rr(0, .22, .62, .44, .10))
    for sx in (-1, 1): p.fill(p.m([(sx * .30, .28), (sx * .27, .58), (sx * .06, .42)], rd=8), '7ff0b8')
    p.fill(p.m(ell(0, .20, .33, .27)), '7ff0b8')
    for sx in (-1, 1): p.dot(sx * .14, .22, .05, .075, col='123038')
    p.pen(arc(-.045, .10, .045, 180, 360), 7, '123038'); p.pen(arc(.045, .10, .045, 180, 360), 7, '123038'); p.fill(q & p.m([(-.62, .30), (-.30, .70), (-.12, .70), (-.62, .06)]), 'ffffff', .28)
    p.dot(.66, -.38, .035, col='ea4a50'); p.add(p.m([(-.80, -.70), (.80, -.70), (.94, -.94), (-.94, -.94)], rd=30), 'd8c8ae', puff=50, ang=0)
    for y, n in ((-.78, 7), (-.87, 7)):
        for i in range(n): p.fill(p.m(rr((i - 3) * .20 * (1 + (y < -.8) * .06), y, .065, .024, .01)), '6b5a72')
@ico
def ic_lamp(p):
    p.add(p.m([(-.96, -.94), (.96, -.94), (.60, -.10), (-.60, -.10)], rd=60), 'ffe9a0', puff=0, ink=0, cast=0, rim=0, out=False) if 0 else None; p.add(p.m(ell(0, -.84, .42, .12)), 'a9693f', puff=70, ang=0); p.add(p.m(spl([(-.06, -.12), (.06, -.12), (.10, -.34), (.30, -.50), (.26, -.74), (0, -.80), (-.26, -.74), (-.30, -.50), (-.10, -.34)])), '3fb3a6', puff=200, ang=80); p.pen(arc(-.02, -.56, .19, 120, 190), 10, 'fffdf6'); p.add(p.m(ell(0, -.10, .60, .11)), 'fff3b8', puff=0, cast=0, ink=.9)
    p.add(p.m(spl([(-.34, .74), (0, .70), (.34, .74), (.50, .34), (.74, -.08), (0, -.20), (-.74, -.08), (-.50, .34)])), 'fbc84c', puff=130, ang=85, grad='ffe9a0', tone=.7); p.pen([(-.14, .68), (-.28, -.12)], 5, 'c9782e'); p.pen([(.14, .68), (.28, -.12)], 5, 'c9782e'); p.add(p.m(ell(0, .78, .07)), 'a9693f', puff=60, ink=.8)
    for a in (150, 30, 178, 2): c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); p.add(p.tube([(c * .84, .22 + s_ * .60), (c * 1.02, .22 + s_ * .76)], [.026, .046]), 'ffdc80', puff=40, ink=.8)
@ico
def ic_clothing(p):
    p.add(p.tube(spl([(0, .62), (.14, .72), (.10, .90), (-.06, .92), (-.13, .82)], False), .040), 'b9b4d6', puff=38, ink=.8); q = p.m([(-.30, .56), (.30, .56), (.62, .42), (.98, -.10), (.68, -.32), (.50, -.10), (.52, -.84), (-.52, -.84), (-.50, -.10), (-.68, -.32), (-.98, -.10), (-.62, .42)], rd=55); D = [(p.m(rr(0, y, 1.2, .070, .01)), c) for y, c in ((.10, 'fdf0d8'), (-.18, 'fbd268'), (-.46, 'fdf0d8'))]; body = p.m([(-.52, .6), (.52, .6), (.50, -.10), (.53, -.9), (-.53, -.9), (-.50, -.10)]); p.add(q, 'e85f72', puff=110, ang=90, decals=[(d & body, c) for d, c in D])
    p.pen([(-.49, .12), (-.50, -.12)], 8); p.pen([(.49, .12), (.50, -.12)], 8); p.add(p.m(spl([(-.32, .60), (0, .50), (.32, .60), (.20, .30), (0, .24), (-.20, .30)])), 'c43f5c', puff=50, ang=0); p.fill(p.m(spl([(-.22, .57), (0, .50), (.22, .57), (.12, .38), (0, .345), (-.12, .38)])), '3a1838'); p.add(p.m(rr(0, -.80, .54, .09, .05)), 'c43f5c', puff=50, ang=90)
    for x in np.linspace(-.42, .42, 8): p.pen([(x, -.74), (x, -.87)], 5)
@ico
def ic_furniture(p):
    p.add(p.m(ell(0, .52, .46, .44)), 'f7bd3c', puff=70); p.add(p.m(ell(0, .52, .34, .32)), 'bfe8fb', puff=0, ink=.8, cast=0, grad='9fb8f0'); p.fill(p.m(ell(0, .52, .33, .31)) & p.m([(-.34, .46), (.06, .90), (.18, .90), (-.24, .34)]), 'ffffff', .7)
    for x in (-.64, .64): p.add(p.m([(x - .10, -.74), (x + .10, -.74), (x + .05, -.96), (x - .05, -.96)], rd=20), '7a4630', puff=50)
    p.add(p.m([(-.80, -.78), (-.80, .02), (.80, .02), (.80, -.78)], rd=40), 'c97f4a', puff=70, ang=0); p.add(p.m(rr(0, .04, .92, .10, .05)), 'e0a066', puff=60, ang=0)
    for y in (-.22, -.56): p.add(p.m(rr(0, y, .66, .135, .04)), 'e0a066', puff=45, ink=.8, cast=0, ang=0); [p.add(p.m(ell(x, y, .065)), 'fbd268', puff=60, ink=.8) for x in (-.32, .32)]
@ico
def ic_snacks(p):
    p.add(p.m([(.10, -.72), (.10, .42), (.80, .42), (.80, -.72)], rd=30), 'fffaf0', puff=50, ang=90, decals=[(p.m(rr(.5, -.62, 1, .20, .01)), '5cb6f0')]); p.add(p.m([(.06, .40), (.20, .74), (.70, .74), (.84, .40)], rd=20), 'e4eefa', puff=40, ang=0); p.add(p.m(rr(.45, .82, .28, .10, .03)), '5cb6f0', puff=40, ang=0); fish(p, .46, .12, .28, 'ee6f90', 'c9486c', 'fbd9e0')
    c = p.m(ell(-.28, -.26, .66, .62)); h = p.m(ell(-.28, -.22, .20, .16)); p.add(c & ~h, 'd99556', puff=220, ang=30); f = [((r := .555 + .035 * math.sin(7 * t) + .02 * math.sin(11 * t + 1)) * math.cos(t) - .28, r * .94 * math.sin(t) - .21) for t in np.linspace(0, 2 * math.pi, 200, endpoint=False)]; p.add(p.m(f) & ~p.m(ell(-.28, -.20, .235, .19)), 'f58fb4', puff=150, ink=.8, cast=8, ang=30)
    r = np.random.default_rng(6)
    for i in range(15): a = i * 2 * math.pi / 15; d = .40 + .08 * (-1) ** i; p.add(p.tube([(-.28 + d * math.cos(a) + .035 * math.cos(i * 2.1), -.21 + d * .92 * math.sin(a) + .035 * math.sin(i * 2.1)), (-.28 + d * math.cos(a) - .035 * math.cos(i * 2.1), -.21 + d * .92 * math.sin(a) - .035 * math.sin(i * 2.1))], .022), ('fbd268', 'fffaf0', '5cb6f0', '86dcb8')[i % 4], puff=0, ink=.4, cast=0, rim=0)
@ico
def ic_cheat(p):
    f = lambda P: tr(P, 0, 0, 1, -40); c = 'f9c545'; g = 'e88f2f'
    for sx in (-1, 1): p.add(p.m(f([(sx * .36, .60), (sx * .34, 1.06), (sx * .02, .86)]), rd=30), c, puff=60)
    for y in (-.62, -.88): p.add(p.m(f([(0, y + .08), (.36, y + .08), (.36, y - .08), (0, y - .08)]), rd=20), c, puff=50, ang=0)
    p.add(p.tube(f([(0, .20), (0, -.94)]), .095), c, puff=94, ang=50, grad=g); p.add(p.m(f(ell(0, .50, .42, .40))) & ~p.m(f(ell(0, .50, .17, .16))), c, puff=120, grad=g); p.add(p.tube(f([(-.15, .06), (.15, .06)]), .06), 'fdf0d8', puff=55, ink=.8); spark(p, -.52, .46, .26); spark(p, .62, .10, .18); spark(p, -.60, -.10, .13)
@ico
def ic_rare(p):
    T = [(-.56, .62), (.56, .62), (.94, .20), (0, -.86), (-.94, .20)]; q = p.m(T, rd=20); p.add(q, '9a6fe0', puff=0)
    F = [([(-.56, .62), (-.94, .20), (-.40, .20)], 'd9c2ff'), ([(-.56, .62), (0, .62), (-.40, .20)], 'f4eaff'), ([(0, .62), (-.40, .20), (.40, .20)], 'c8a6fa'), ([(0, .62), (.56, .62), (.40, .20)], 'ae86ee'), ([(.56, .62), (.94, .20), (.40, .20)], '8a5fd6'), ([(-.94, .20), (-.40, .20), (0, -.86)], 'b48cf4'), ([(-.40, .20), (.40, .20), (0, -.86)], '9a6fe0'), ([(.40, .20), (.94, .20), (0, -.86)], '6a43b8')]
    for P, c in F: p.add(p.m(P) & q, c, puff=0, ink=0, cast=0, rim=0, ang=60, vari=1.6)
    for a, b in (((-.94, .20), (.94, .20)), ((-.56, .62), (-.40, .20)), ((0, .62), (-.40, .20)), ((0, .62), (.40, .20)), ((.56, .62), (.40, .20)), ((-.40, .20), (0, -.86)), ((.40, .20), (0, -.86))): p.pen([a, b], 6.5, taper=.02)
    p.pen([(-.50, .52), (-.76, .26)], 10, 'ffffff'); p.pen([(-.52, .08), (-.24, -.36)], 11, 'ffffff', op=.85); spark(p, .72, .72, .27); spark(p, -.74, -.50, .18)
@ico
def ic_attack(p):
    for i, x in enumerate((-.46, .02, .50)): P = spl([(x + .40, .92), (x + .14, .30), (x - .10, -.34), (x - .42, -.94)], False); p.add(p.tube(P, [.01, .115, .145, .095, .01]), ('f0573f', 'ea4a50', 'd6354c')[i], puff=120, ang=65); p.pen(P[8:26] + [-.035, .0], 9, 'ffd9b8', op=.9)
@ico
def ic_defend(p):
    S = spl([(0, .92), (.40, .78), (.76, .74), (.78, .20), (.58, -.40), (0, -.94), (-.58, -.40), (-.78, .20), (-.76, .74), (-.40, .78)]); p.add(p.m(S), 'f7bd3c', puff=80, ang=60); q = p.m(tr(S, 0, .0, .80)); p.add(q, '3f86dc', puff=150, ink=.9, decals=[(p.m([(0, 1), (1, 1), (1, -1), (0, -1)]), '5b6fd0')], ang=80); paw(p, 0, .02, .42, 'fdf0d8', ink=.8, puff=60); p.pen([(-.52, .52), (-.52, .22), (-.44, -.02)], 12, 'fffdf6')
# ------------------------------------------------------------------ stickers
def stk(f): ALL[f.__name__] = f; f.sticker = 26; return f
@stk
def st_heart(p): ic_love(p)
@stk
def st_hearts(p):
    for x, y, s, r, c in ((.44, .34, .46, 14, 'f58fb4'), (-.46, -.40, .38, 10, 'fbc84c'), (-.22, .30, .50, -14, 'ee4a62'), (.38, -.40, .42, -8, 'b793ee')): p.add(p.m(heart(x, y, s, r)), c, puff=190, ink=.9); glint(p, x - .20 * s / .4, y + .20 * s / .4, .06)
@stk
def st_star(p): ic_star(p); [p.dot(sx * .20, -.02, .058, .085, col='0e0a14') for sx in (-1, 1)]; [p.dot(sx * .20 - .015, .02, .02, .025) for sx in (-1, 1)]; [p.dot(sx * .36, -.14, .075, .045, col='ee6a5c', op=.8) for sx in (-1, 1)]; p.pen(arc(0, -.12, .08, 190, 350), 9)
@stk
def st_sparkle(p): p.add(p.m(star(-.14, -.08, .82, .28, 4), rd=40), 'fff0b8', puff=130, grad='fbc84c'); p.add(p.m(star(.56, .56, .40, .28, 4), rd=20), 'f7c3dc', puff=80); p.add(p.m(star(.58, -.62, .28, .28, 4), rd=15), 'a9d9fb', puff=60)
@stk
def st_paw(p): paw(p, 0, 0, 1.05, 'ee6f90', puff=110); glint(p, -.16, -.24, .08)
@stk
def st_bow(p): bow(p)
def bow(p, c='ee6f90', d='c9486c'):
    for sx in (-1, 1): p.add(p.m([(sx * .06, -.02), (sx * .34, -.18), (sx * .56, -.86), (sx * .34, -.72), (sx * .14, -.84)], rd=30), c, puff=60, ang=75); p.add(p.m(spl([(sx * .05, .10), (sx * .46, .52), (sx * .92, .50), (sx * .98, .06), (sx * .84, -.30), (sx * .44, -.22), (sx * .05, -.06)])), c, puff=210, ang=0); p.pen([(sx * .20, .06), (sx * .40, .16), (sx * .62, .18)], 9); p.pen([(sx * .20, -.02), (sx * .40, -.08), (sx * .56, -.06)], 8)
    p.add(p.m(rr(0, .02, .17, .20, .09)), d, puff=140); glint(p, -.62, .32, .09)
def flower(p, x, y, r, col, mid='fbc84c', n=6, rot=0, k=.36):
    for i in range(n): a = math.radians(rot + 360 * i / n); p.add(p.m(ell(x + r * .60 * math.cos(a), y + r * .60 * math.sin(a), r * .44, r * k, math.degrees(a))), col, puff=260 * r, ink=.85, cast=8, ang=math.degrees(a) % 180); p.pen([(x + r * .34 * math.cos(a), y + r * .34 * math.sin(a)), (x + r * .66 * math.cos(a), y + r * .66 * math.sin(a))], 5, 'a56a8c', op=.6)
    p.add(p.m(ell(x, y, r * .29)), mid, puff=250 * r, ink=.9)
@stk
def st_daisy(p): flower(p, 0, 0, .95, 'fffaf0', n=9, k=.27)
@stk
def st_flowers(p):
    for a, b in (((-.30, .10), (-.06, -.90)), ((.38, .20), (.04, -.90)), ((.02, .40), (0, -.90))): p.add(p.tube([a, b], .035), '4f9f5c', puff=30, ink=.8)
    for sx in (-1, 1): p.add(p.m(spl([(sx * .02, -.70), (sx * .24, -.40), (sx * .60, -.36), (sx * .36, -.66)])), '5cb867', puff=80)
    flower(p, -.42, .12, .44, 'f58fb4', n=5, rot=18, k=.42); flower(p, .46, .16, .42, 'b793ee', n=5, rot=40, k=.42); flower(p, .02, .54, .44, 'fffaf0', n=7, k=.32)
@stk
def st_tulip(p):
    p.add(p.tube([(0, .10), (.02, -.92)], .05), '4f9f5c', puff=40)
    for sx in (-1, 1): p.add(p.m(spl([(sx * .02, -.90), (sx * .20, -.40), (sx * .56, .0), (sx * .46, -.52)])), '5cb867', puff=90, ang=70)
    for x, r in ((-.24, 14), (.24, -14)): p.add(p.m(tr(spl([(0, .62), (.24, .20), (.20, -.30), (-.20, -.30), (-.24, .20)]), x, .36, 1, r)), 'e0445e', puff=130, ang=85)
    p.add(p.m(spl([(0, .96), (.26, .50), (.22, .10), (0, .02), (-.22, .10), (-.26, .50)])), 'f0647a', puff=160, ang=85)
def cloudq(p, x, y, s): return p.m(*[tr(ell(a, b, r), x, y, s) for a, b, r in ((-.56, -.12, .34), (-.18, .16, .44), (.30, .06, .38), (.66, -.18, .28))][:1]) | p.m(tr(ell(-.18, .16, .44), x, y, s)) | p.m(tr(ell(.30, .06, .38), x, y, s)) | p.m(tr(ell(.66, -.18, .28), x, y, s)) | p.m(tr(rr(.04, -.30, .86, .17, .16), x, y, s))
@stk
def st_cloud(p): p.add(cloudq(p, 0, 0, 1), 'fbfaff', puff=240, grad='bfd0f7', ang=0); [p.dot(x, -.02, .05, .075, col='0e0a14') for x in (-.22, .14)]; [p.dot(x, -.14, .07, .045, col='f58fab', op=.85) for x in (-.36, .28)]; p.pen(arc(-.04, -.10, .07, 190, 350), 8)
@stk
def st_moon(p): moon(p, 0, 0, .88); p.pen(arc(-.42, .02, .13, 200, 340), 12); p.dot(-.50, -.20, .09, .06, col='f08a6c', op=.75); p.add(p.m(star(.46, .22, .30, .5, 5, 12), rd=30), 'fff0b8', puff=80, ink=.9)
@stk
def st_sun(p):
    for i in range(10): a = 36 * i; p.add(p.m(tr([(-.13, .60), (0, .98 if i % 2 else .88), (.13, .60)], 0, 0, 1, a), rd=25), 'f79a3c', puff=60, ink=.9)
    p.add(p.m(ell(0, 0, .60)), 'fccb48', puff=330); [p.dot(sx * .20, .06, .055, .085, col='0e0a14') for sx in (-1, 1)]; [p.dot(sx * .36, -.10, .09, .055, col='f0704c', op=.8) for sx in (-1, 1)]; p.pen(arc(0, -.04, .13, 200, 340), 10)
@stk
def st_rainbow(p):
    for r, c in ((.78, 'ea4a50'), (.63, 'f79a3c'), (.48, 'fbd268'), (.33, '55c46f'), (.18, '5cb6f0')): p.add(p.tube(arc(0, -.36, r, 0, 180), .085), c, puff=50, ink=.6, cast=0)
    for x in (-.52, .52): p.add(cloudq(p, x, -.46, .48), 'fbfaff', puff=120, grad='cfdcfa', ink=.9)
@stk
def st_fish(p): fish(p, rot=8, col='7cc6f2', fin='3f86dc', belly='f4fbff')
@stk
def st_cat(p): cat(p, 0, 0, .86, 'f0923f', stripes='c55f2a', muzzle='fdecd0')
@stk
def st_cat_black(p): cat(p, 0, 0, .86, '4a4458', inner='c98aa8', eye='f2c23c', mood='')
@stk
def st_cat_nap(p): cat(p, -.06, -.14, .74, 'f3e2c4', patch='f0923f', mood='sleep'); zed(p, .66, .68, .20, 'b793ee')
@stk
def st_ghost(p):
    for sx in (-1, 1): p.add(p.m([(sx * .56, .46), (sx * .54, .96), (sx * .14, .72)], rd=40), 'f6f3ff', puff=60)
    p.add(p.m(spl([(0, .78), (.48, .62), (.64, .16), (.68, -.40), (.74, -.80), (.46, -.66), (.24, -.86), (0, -.68), (-.24, -.86), (-.46, -.66), (-.74, -.80), (-.68, -.40), (-.64, .16), (-.48, .62)])), 'f6f3ff', puff=300, ang=85, grad='cbbcf0'); [p.dot(sx * .22, .20, .085, .135, col='0e0a14') for sx in (-1, 1)]; [p.dot(sx * .22 - .025, .26, .03, .04) for sx in (-1, 1)]; [p.dot(sx * .42, -.02, .10, .06, col='f58fab', op=.85) for sx in (-1, 1)]; p.dot(0, -.02, .05, .07, col='0e0a14')
@stk
def st_bat(p):
    for sx in (-1, 1): p.add(p.m([(sx * .10, .22), (sx * .50, .52), (sx * .98, .42), (sx * .90, -.02), (sx * .78, -.18), (sx * .64, -.06), (sx * .48, -.30), (sx * .30, -.14), (sx * .10, -.30)], rd=25), '7d5bd0', puff=90, ang=20); p.pen([(sx * .22, .16), (sx * .52, .42), (sx * .62, .0)], 7); p.pen([(sx * .52, .42), (sx * .44, -.20)], 6); p.add(p.m([(sx * .28, .20), (sx * .26, .62), (sx * .04, .40)], rd=25), '5a3f8c', puff=50)
    p.add(p.m(ell(0, .02, .36, .40)), '5a3f8c', puff=330); [p.dot(sx * .14, .10, .085, .10, col='fbd268') for sx in (-1, 1)]; [p.dot(sx * .14, .09, .045, .075, col='0e0a14') for sx in (-1, 1)]; [p.dot(sx * .14 - .02, .13, .02) for sx in (-1, 1)]; p.pen(arc(0, -.04, .10, 200, 340), 7); [p.fill(p.m([(sx * .08, -.12), (sx * .02, -.125), (sx * .05, -.20)]), 'fffaf0') for sx in (-1, 1)]
@stk
def st_berry(p):
    p.add(p.m(spl([(0, .52), (.52, .56), (.74, .20), (.50, -.40), (0, -.90), (-.50, -.40), (-.74, .20), (-.52, .56)])), 'ea4a55', puff=320, ang=60, grad='cf2f4e')
    for x, y in ((-.40, .16), (0, .18), (.40, .16), (-.22, -.10), (.22, -.10), (0, -.38), (-.24, -.42), (.24, -.42), (0, -.66)): p.add(p.m(ell(x, y, .036, .055)), 'ffe08a', puff=20, ink=.35, cast=0, rim=0)
    p.add(p.m([q for i in range(6) for q in ((.52 * math.sin(math.pi * i / 3 + .5), .56 + .26 * math.cos(math.pi * i / 3 + .5)), (.17 * math.sin(math.pi * (i + .5) / 3 + .5), .56 + .10 * math.cos(math.pi * (i + .5) / 3 + .5)))], rd=20), '5cb867', puff=60); p.add(p.tube(spl([(0, .58), (.04, .76), (.16, .92)], False), .045), '4f9f5c', puff=40)
@stk
def st_cherry(p):
    for a in ([(-.42, -.10), (-.26, .36), (.22, .80)], [(.40, -.24), (.38, .30), (.22, .80)]): p.add(p.tube(spl(a, False), .035), '6f8f3c', puff=30, ink=.8)
    p.add(p.m(spl([(.20, .80), (.52, .94), (.90, .74), (.58, .58)])), '5cb867', puff=90); p.pen([(.30, .78), (.72, .76)], 6)
    for x, y in ((-.42, -.38), (.42, -.50)): p.add(p.m(ell(x, y, .41, .39)), 'd92f4a', puff=370, grad='b01f48'); glint(p, x - .14, y + .15, .085)
@stk
def st_mushroom(p):
    p.add(p.m(spl([(-.28, .06), (.28, .06), (.30, -.40), (.36, -.76), (0, -.86), (-.36, -.76), (-.30, -.40)])), 'fdf0d8', puff=170, ang=85); [p.dot(sx * .13, -.38, .042, .065, col='0e0a14') for sx in (-1, 1)]; [p.dot(sx * .24, -.50, .06, .04, col='f58fab', op=.85) for sx in (-1, 1)]; p.pen(arc(0, -.45, .055, 190, 350), 7); q = spl([(-.92, .02), (-.74, .50), (-.36, .82), (0, .88), (.36, .82), (.74, .50), (.92, .02), (.46, -.12), (0, -.16), (-.46, -.12)]); p.add(p.m(q), 'ea4a50', puff=300, ang=20, decals=[(p.m(ell(x, y, a, b, r)), 'fffaf0') for x, y, a, b, r in ((-.42, .40, .17, .19, 30), (.10, .62, .19, .14, 0), (.54, .28, .15, .18, -30), (-.02, .12, .15, .12, 0), (-.76, .06, .10, .10, 0))])
@stk
def st_planet(p):
    R = ell(0, 0, .98, .27, 18); r = ell(0, 0, .74, .15, 18); q = p.m(R) & ~p.m(r); p.add(q, 'fbd268', puff=50); f = p.m(tr([(-2, 0), (2, 0), (2, 2), (-2, 2)], 0, 0, 1, 18)); p.add(p.m(ell(0, 0, .60)), 'b793ee', puff=500, decals=[(p.m(tr(rr(0, y, 1, h, .01), 0, 0, 1, 18)), c) for y, h, c in ((.30, .07, 'f58fb4'), (.02, .05, '8a5fd6'), (-.36, .09, 'f58fb4'))]); p.add(q & ~f, 'fbd268', puff=50, ink=.9); glint(p, -.24, .32, .09); spark(p, .68, .64, .16); spark(p, -.68, -.56, .14)
@stk
def st_bolt(p): p.add(p.m([(.20, .95), (-.58, -.08), (-.08, -.08), (-.24, -.95), (.60, .20), (.10, .20)], rd=50), 'fccb48', puff=120, ang=70, grad='f58f35'); p.pen([(.04, .58), (-.30, .12)], 12, 'fffdf6')
@stk
def st_crown(p):
    p.add(p.m([(-.80, -.52), (-.92, .42), (-.42, .02), (0, .68), (.42, .02), (.92, .42), (.80, -.52)], rd=40), 'fccb48', puff=100, ang=80, grad='f2a035'); p.add(p.m(rr(0, -.50, .82, .15, .08)), 'f7b23c', puff=80, ang=0)
    for x, y, c in ((-.92, .46, 'ee6f90'), (0, .74, '5cb6f0'), (.92, .46, 'ee6f90')): p.add(p.m(ell(x, y, .125)), c, puff=110, ink=.9); p.dot(x - .04, y + .045, .03)
    for x, c in ((-.42, '55c46f'), (0, 'ea4a50'), (.42, '55c46f')): p.add(p.m(ell(x, -.50, .085, .09)), c, puff=70, ink=.7); p.dot(x - .025, -.47, .02)
@stk
def st_butterfly(p):
    for sx in (-1, 1): p.add(p.m(spl([(sx * .06, -.04), (sx * .50, -.12), (sx * .72, -.46), (sx * .50, -.82), (sx * .20, -.60)])), 'f58fb4', puff=110, decals=[(p.m(ell(sx * .48, -.46, .15, .17)), 'fdf0d8')]); p.add(p.m(spl([(sx * .06, .02), (sx * .30, .62), (sx * .74, .86), (sx * .98, .52), (sx * .74, .06), (sx * .36, -.10)])), 'b793ee', puff=130, decals=[(p.m(ell(sx * .66, .46, .19, .22, sx * -30)), 'fbd268'), (p.m(ell(sx * .36, .22, .09, .12, sx * -30)), 'fdf0d8')]); p.pen(spl([(sx * .02, .36), (sx * .10, .66), (sx * .24, .80)], False), 9, taper=.02); p.dot(sx * .25, .81, .035, col='0e0a14')
    p.add(p.m(rr(0, -.06, .075, .46, .07)), '5a3568', puff=70)
def tape(p, col, D, seed=3):
    r = np.random.default_rng(seed); z = lambda x: [(x + (.022 if i % 2 else -.022), y) for i, y in enumerate(np.linspace(-.20, .20, 11))]; q = p.m(tr(z(-.96) + z(.96)[::-1], 0, 0, 1, 4)); p.add(q, col, puff=0, ink=.55, decals=[(p.m(tr(d, 0, 0, 1, 4)), c) for d, c in D], cast=0, rim=0, ang=0, vari=1.5); p.fill(q & p.m(tr(rr(0, .15, 1, .022, .01), 0, 0, 1, 4)), 'ffffff', .35); p.outer = 10
def st_tape_pink(p): tape(p, 'f7a8c4', [(rr(-.95 + i * .19, 0, .042, .4, .01, 24), 'fff4ee') for i in range(12)])
def st_tape_mint(p): tape(p, '8fdcc0', [(ell(-.88 + i * .16, (-1) ** i * .085, .045), 'fffaf0') for i in range(12)])
def st_tape_star(p): tape(p, '4a4a8c', [(star(-.80 + i * .32, (-1) ** i * .045, .105, .48, 5, i * 20), 'fbd268') for i in range(6)] + [(ell(-.64 + i * .32, (-1) ** i * .08, .018), 'fffaf0') for i in range(5)])
def st_tape_check(p): tape(p, 'fbf4e6', [(rr(-.96 + (i + .5) * .133, (j - 1) * .133, .067, .067, .001), '3a3044') for i in range(15) for j in range(3) if (i + j) % 2])
for f in (st_tape_pink, st_tape_mint, st_tape_star, st_tape_check): ALL[f.__name__] = f; f.sticker = 0
ALL['polaroid'] = ALL.pop('polaroid_')
def make(id): return patient(lambda: draw(id))
def draw(id):
    f = ALL[id]; p = Pic(1.25, 1.25, seed=sum(map(ord, id)) % 97); f(p); p.fit(256, .02, getattr(f, 'sticker', 0)).save('assets/icons/%s.png' % id); return id
def words():
    """Rare cats' words, from the original pixel letters, and the paper speech bubble."""
    from PIL import ImageFilter
    sys.path.insert(0, 'tools/art_src'); from glagolitic_letters import GLAG as G
    ink = (46, 26, 60, 255); words = []
    for ln in open('tools/art_src/glagolitic.txt', encoding='utf8'):
        if ln.startswith('#') or '|' not in ln: continue
        g, h, e = [x.strip() for x in ln.split('|')]; L = [G[c] for c in g.split()]
        w = sum(len(r[0]) + 1 for r in L) - 1; im = Image.new('RGBA', (w * 16, 112), (255, 255, 255, 0)); d = ImageDraw.Draw(im); x = 0
        for r in L:
            for j, row in enumerate(r):
                for i, c in enumerate(row):
                    if c == '#': d.rectangle(((x + i) * 16, j * 16, (x + i) * 16 + 15, j * 16 + 15), ink)
            x += len(r[0]) + 1
        im.save('assets/icons/word_%d.png' % len(words)); words.append([h, e])
    json.dump(words, open('assets/words.json', 'w', encoding='utf8'), ensure_ascii=False); print(len(words), 'words')
if __name__ == '__main__':
    import gate; gate.enter('light')      # one preview at a time on this PC
    a = sys.argv[1:]
    if a == ['words']: words(); sys.exit()
    ids = [i for i in ALL if not a or any(i == q or (q.endswith('*') and i.startswith(q[:-1])) for q in a)]
    with ProcessPoolExecutor(int(os.environ.get('JOBS', 1))) as ex:
        for i in ex.map(make, ids): print(i, flush=True)
