"""Shop fittings and the street. World metres, feet on y = 0, fronts towards +z. Wall pieces have their back at z = 0."""
from prop import *
import props_home as H
from props_home import star2, heart2, line2, el, catface
P_ = {}
WINDOWS = {}
def prop(f): P_[f.__name__] = f; return f
R1 = np.ones
from PIL import Image as _I, ImageDraw as _D, ImageFont as _T
_fonts = {}
def text(x, y, t, cx, cy, h):
    """Hand-lettered words: 1 inside the letters. h is the height of the letters in metres."""
    if t not in _fonts:
        f = _T.truetype('assets/fonts/LilitaOne-Regular.ttf', 120); b = f.getbbox(t); im = _I.new('L', (b[2] - b[0] + 40, 150)); _D.Draw(im).text((20 - b[0], 10), t, 255, f); _fonts[t] = np.asarray(im, float) / 255
    A = _fonts[t]; k = 88 / h; u = (x - cx) * k + A.shape[1] / 2; v_ = -(y - cy) * k + 77; m = (u > 1) & (u < A.shape[1] - 2) & (v_ > 1) & (v_ < 147); o = np.zeros(len(x)); i, j = u[m], v_[m]; a, b = i.astype(int), j.astype(int); fa, fb = i - a, j - b; o[m] = (A[b, a] * (1 - fa) + A[b, a + 1] * fa) * (1 - fb) + (A[b + 1, a] * (1 - fa) + A[b + 1, a + 1] * fa) * fb; return ss(.35, .65, o)
def turned(c, prof, n=40):
    """A thin turned shell as a grid: clean rims where a solid would come out ragged."""
    return np.array([[(c[0] + r_ * math.sin(a), c[1] + y, c[2] + r_ * math.cos(a)) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)] for r_, y in prof]).swapaxes(0, 1)
def brass(**k): return dict(gloss=.8, hard=False, **k)
FL = lambda P, N: np.where(np.abs(N[:, 1:2]) > .7, [[1., 0, 0]], [[0, 1., 0]])
RING = lambda P, N: np.stack([P[:, 2], 0 * P[:, 0], -P[:, 0]], 1)
def panels(cxs, cy, w, h, dark, z=1):
    def g(P, N, c):
        for x in cxs: d = np.maximum(np.abs(P[:, 0] - x) - w, np.abs(P[:, 1] - cy) - h); f = (N[:, 2] > .7); c = c * (1 - .13 * (d < -.012) * f)[:, None]; c = mixc(c, hx(dark), .85 * ss(.010, .005, np.abs(d)) * f)
        return c
    return g
# ================================================================== inside the shops
@prop
def counter_wood():
    """The furniture shop's workbench."""
    s = Prop('counter_wood', .040, 1024, 1, .055); w = 'b77b45'
    s.part('top', lambda p: box(p, (0, .80, 0), (1.12, .060, .40), .02), 'cc9156', fn=wood(0), flow=(1, 0, 0)); s.part('body', lambda p: box(p, (0, .40, -.04), (1.02, .345, .30), .012), w, fn=lambda P, N, c: panels((-.68, 0, .68), .40, .27, .25, '4a2a1c')(P, N, wood(1)(P, N, c)))
    s.part('foot', lambda p: box(p, (0, .045, -.03), (1.06, .045, .33), .012), '7a4a2c', fn=wood(0), flow=(1, 0, 0))
    s.part('vise', lambda p: np.minimum(box(p, (.86, .72, .44), (.13, .075, .030), .012), box(p, (.86, .72, .515), (.13, .075, .025), .012)), '6f7685', gloss=.6, fine=.016, hard=False); s.part('screw', lambda p: smin(capsule(p, (.86, .72, .42), (.86, .72, .62), .018), capsule(p, (.77, .72, .61), (.95, .72, .61), .012), .01), 'b9bfca', gloss=.8, fine=.012, hard=False)
    s.part('ruler', lambda p: box(p, (-.60, .868, .22), (.24, .008, .024), .004, ry(.12)), 'f0c75a', fine=.010, hard=False, fn=lambda P, N, c: mixc(c, INK, .9 * (np.mod(P[:, 0], .036) < .005) * (P[:, 2] > .20)))
    s.part('ham', lambda p: capsule(p, (-.20, .878, .24), (.12, .878, .16), .016), 'c98d52', fine=.012, hard=False); s.part('hamh', lambda p: box(p, (.13, .888, .155), (.030, .028, .075), .012, ry(-.24)), '7b8494', gloss=.7, fine=.012, hard=False); return s
@prop
def counter_bout():
    s = Prop('counter_bout', .040, 1024, .9, .06); c = 'f6d9dc'
    s.part('body', lambda p: box(p, (0, .41, 0), (.66, .37, .30), .06), c, flow=(0, 1, 0), fn=lambda P, N, q: mixc(q, hx('e7aab4'), 1. * (np.mod(P[:, 0] / .11 + (np.abs(N[:, 0]) > .7) * P[:, 2] / .11, 1) < .16) * (np.abs(N[:, 1]) < .7))); s.part('top', lambda p: box(p, (0, .80, 0), (.74, .035, .37), .03), 'fdf6ec', hard=False, flow=(1, 0, 0), fn=lambda P, N, q: mixc(q, hx('d9c7c4'), .5 * ss(.05, .0, np.abs(np.sin(P[:, 0] * 5 + 2.2 * np.sin(P[:, 2] * 7)))))); s.part('foot', lambda p: box(p, (0, .035, 0), (.69, .035, .33), .02), 'd9a43a', gloss=.7, hard=False)
    s.part('trim', lambda p: box(p, (0, .735, 0), (.685, .022, .325), .02), 'd9a43a', gloss=.7, hard=False); return s
@prop
def counter_case():
    """The pastry case: wood below, open glass box above (the panes themselves are added by the shop)."""
    s = Prop('counter_case', .038, 1024, 1, .055); s.part('body', lambda p: box(p, (0, .235, 0), (1.10, .235, .34), .015), 'eaf0e0', fn=lambda P, N, c: mixc(panels((-.73, 0, .73), .24, .30, .16, '3b6b62')(P, N, c), hx('57a395'), 1. * (P[:, 1] < .06)), flow=(1, 0, 0))
    s.part('deck', lambda p: box(p, (0, .49, 0), (1.14, .025, .38), .012), 'c98d52', fn=wood(0), flow=(1, 0, 0)); s.part('top', lambda p: box(p, (0, .985, -.02), (1.14, .030, .36), .012), 'c98d52', fn=wood(0), flow=(1, 0, 0))
    s.part('shelf', lambda p: box(p, (0, .735, -.06), (1.06, .012, .24), .005), 'e9ecef', gloss=.5, fine=.020, hard=False)
    for x in (-1.105, 1.105):
        for z in (-.335, .305): s.part('po%d%d' % (x * 10, z * 10), lambda p, x=x, z=z: box(p, (x, .735, z), (.020, .235, .020), .006), 'd9a43a', gloss=.8, fine=.020, hard=False)
    s.part('back', lambda p: box(p, (0, .735, -.350), (1.09, .235, .012), .005), 'fbf3e2', fine=.020, hard=False); return s
@prop
def register():
    s = Prop('register', .020, 1024, .9, .035); c = '9c3b3f'
    s.part('base', lambda p: box(p, (0, .055, 0), (.25, .055, .21), .015), '7a4a2c', fn=wood(0), flow=(1, 0, 0)); s.part('body', lambda p: smax(box(p, (0, .20, -.03), (.225, .125, .165), .04), (p[..., 1] - .30 + (p[..., 2] + .02) * .9) * .74, .03), c, gloss=.5, hard=False)
    s.part('drawer', lambda p: box(p, (0, .055, .212), (.19, .032, .008), .006), 'a8703f', fn=wood(0), flow=(1, 0, 0)); s.part('pull', lambda p: ellipsoid(p, (0, .055, .232), (.030, .012, .014)), 'd9a43a', fine=.010, **brass())
    for r_ in range(3):
        for k in range(5): x, y, z = -.13 + k * .065, .225 + .045 * (2 - r_) * .75, .035 + r_ * .042; s.part('key%d%d' % (r_, k), lambda p, x=x, y=y, z=z: smin(cylinder(p, (x, y + .012, z), .021, .010, .006, 1), cylinder(p, (x, y - .02, z), .008, .03, .002, 1), .004), 'fff6e4' if (k + r_) % 4 else 'f2b84b', fine=.0085, hard=False)
    s.part('disp', lambda p: box(p, (0, .385, -.10), (.17, .065, .050), .02), 'd9a43a', gloss=.7, hard=False); s.loft(rrect(.135, .040, .01, 2), bev(.006, .002), '1d2b2a', (0, .387, -.047), None, 'num', lambda P, N, c: mixc(c, hx('ffe9a0'), text(P[:, 0], P[:, 1], '9 LIVES', 0, 0, .040)))
    for x in (1, -1): s.part('ear%d' % x, lambda p, x=x: prism((p[..., 0] - x * .115, p[..., 1] - .445), p[..., 2] + .10, [(-.042, 0), (.042, 0), (x * .012, .065)], .022, .008), 'd9a43a', fine=.014, **brass())
    s.part('crank', lambda p: smin(capsule(p, (.22, .19, -.03), (.285, .19, -.03), .012), capsule(p, (.285, .19, -.03), (.285, .285, .0), .011), .01), 'b9bfca', fine=.011, **brass()); s.part('knob', lambda p: ellipsoid(p, (.285, .305, .005), (.024, .028, .024)), '2a2430', gloss=.6, fine=.011, hard=False); return s
@prop
def show_turn():
    """Turning display disc."""
    s = Prop('show_turn', .045, 1024, .9, .06); s.loft(circ(1.0, 72), bev(.050, .02), 'c98d52', (0, .10, 0), FLAT, 'disc', lambda P, N, c: mixc(mixc(wood(0)(P, N, c), INK, .8 * ss(.008, .004, np.abs(np.hypot(P[:, 0], P[:, 1]) - .90)) * (N[:, 2] > .7)), INK, .75 * ss(.008, .004, np.abs(np.mod(P[:, 1] / .25, 1) - .5) * .25) * (np.hypot(P[:, 0], P[:, 1]) < .90) * (N[:, 2] > .7)), flow=(1, 0, 0)); s.loft(circ(.84, 60), bev(.030, .01), '4a4652', (0, .028, 0), FLAT, 'base', gloss=.3); s.loft(circ(1.012, 72), bev(.016, .01), 'd9a43a', (0, .098, 0), FLAT, 'band', gloss=.8); return s
@prop
def show_podium():
    s = Prop('show_podium', .045, 1024, .9, .055); vel = lambda P, N, c: mixc(c, hx('f3a3b4'), .5 * ss(.5, .9, .5 + .5 * np.sin(P[:, 0] * 14 + 2 * np.sin(P[:, 1] * 9))))
    s.loft(circ(1.22, 80), bev(.045, .02), 'c9566f', (0, .045, 0), FLAT, 'b', vel, flow=(1, .4, 0)); s.loft(circ(1.23, 80), bev(.010, .006), 'e2b34e', (0, .078, 0), FLAT, 'g1', gloss=.8); s.loft(circ(1.0, 72), bev(.050, .03), 'd96a82', (0, .135, 0), FLAT, 'a', vel, flow=(1, .4, 0)); s.loft(circ(1.012, 72), bev(.010, .006), 'e2b34e', (0, .160, 0), FLAT, 'g2', gloss=.8); return s
@prop
def show_mirror():
    """Tall vanity mirror with bulbs and cat ears. The glass itself is dark; the shop shines light on it."""
    s = Prop('show_mirror', .030, 1024, .9, .045); O = [(.42 * np.sign(math.cos(a)) * abs(math.cos(a)) ** .8, 1.02 + .72 * np.sign(math.sin(a)) * abs(math.sin(a)) ** .8) for a in np.linspace(0, 2 * math.pi, 64, endpoint=False)]; E = [(x * 1.20, 1.02 + (y - 1.02) * 1.115) for x, y in O]
    s.loft(E, bev(.040, .022), 'e8b84e', (0, 0, 0), None, 'frame', gloss=.6); s.loft(O, bev(.012, .004), 'bcd7e2', (0, 0, .036), None, 'glass', lambda P, N, c: mixc(mixc(c, hx('e4f1f5'), .85 * ss(.06, .055, np.abs(P[:, 0] + .6 * (P[:, 1] - 1.1) + .10)) + .7 * ss(.018, .014, np.abs(P[:, 0] + .6 * (P[:, 1] - 1.1) - .02))), hx('8fb0c4'), .5 * ss(.6, 1.05, np.hypot(P[:, 0] / .42, (P[:, 1] - 1.02) / .72))), gloss=.9)
    for i in range(14):
        a = math.pi * (-.12 + 1.24 * i / 13); s.part('b%d' % i, lambda p, a=a: ellipsoid(p, (.462 * np.sign(math.cos(a)) * abs(math.cos(a)) ** .8, 1.02 + .762 * np.sign(math.sin(a)) * abs(math.sin(a)) ** .8, .055), (.038, .038, .034)), 'fff0b8', glow=1, fine=.016, hard=False)
    for x in (1, -1): s.part('ear%d' % x, lambda p, x=x: prism((p[..., 0] - x * .30, p[..., 1] - 1.70), p[..., 2], [(-.14, -.06), (.14, -.12) if x > 0 else (.14, -.06), (x * .05, .20)] if x > 0 else [(-.14, -.12), (.14, -.06), (-.05, .20)], .030, .015), 'e8b84e', gloss=.6, hard=False); s.part('leg%d' % x, lambda p, x=x: chain(p, [(x * .30, .42, 0), (x * .34, .16, .02), (x * .40, .03, .20)], [.032, .030, .026], .02), 'e8b84e', gloss=.6, hard=False)
    s.part('legb', lambda p: chain(p, [(0, .40, -.03), (0, .03, -.32)], [.03, .026], .02), 'e8b84e', gloss=.6, hard=False); return s
@prop
def show_rail():
    """Clothes rail, 1.7 wide."""
    s = Prop('show_rail', .032, 512, 1, .05); g = 'd9a43a'
    for x in (1, -1): s.part('p%d' % x, lambda p, x=x: capsule(p, (x * .84, .05, 0), (x * .84, 1.62, 0), .024), g, **brass()); s.part('f%d' % x, lambda p, x=x: capsule(p, (x * .84, .045, -.30), (x * .84, .045, .30), .028), g, **brass()); s.part('k%d' % x, lambda p, x=x: ellipsoid(p, (x * .84, 1.66, 0), (.042, .05, .042)), g, **brass())
    s.part('bar', lambda p: capsule(p, (-.84, 1.52, 0), (.84, 1.52, 0), .020), g, **brass()); return s
@prop
def show_form():
    """Linen cat dress form, sized for grown garments of an adult cat; the cloth is placed on it at the same origin."""
    s = Prop('show_form', .034, 512, 1, .05); s.part('body', lambda p: smin(capsule(p, (0, .46, -.34), (0, .485, .33), .262, .232), capsule(p, (0, .53, .40), (0, .70, .60), .165, .14), .12), 'ead9bd', hard=False, flow=(0, 0, 1), fn=lambda P, N, c: mixc(c, hx('8a6a4a'), .7 * ss(.006, .003, np.abs(P[:, 0])) * (np.mod(P[:, 2] + P[:, 1], .05) < .032)))
    s.part('cap', lambda p: ellipsoid(p, (0, .755, .665), (.115, .075, .095), rx(.75)), '8a5a33', hard=False, fn=wood(0)); s.part('pole', lambda p: capsule(p, (0, .05, 0), (0, .30, 0), .030), '8a5a33', hard=False); s.part('foot', lambda p: smin(cyl(p, (0, .025, 0), .24, .022, .012), cyl(p, (0, .06, 0), .07, .03, .02), .04), '8a5a33', fn=wood(0), hard=False); return s
@prop
def show_hat():
    """Hat stand: a wooden cat head on a turned post. Head units match the cat's (size .41), centre at y = .62."""
    s = Prop('show_hat', .026, 512, 1, .04); h = .41; s.part('head', lambda p: ellipsoid(p, (0, .62, 0), (h * .98, h * .86, h * .84)), 'd9a56c', hard=False, fn=lambda P, N, c: mixc(mixc(wood(0)(P, N, c), INK, .9 * sum(ss(.012, .006, np.abs(np.hypot(P[:, 0] - x * .17, P[:, 1] - .60) - .05)) * (P[:, 1] < .60) for x in (1, -1)) * (N[:, 2] > .2)), hx('c8707a'), ss(1.1, .9, np.hypot(P[:, 0] / .028, (P[:, 1] - .535) / .02)) * (N[:, 2] > .2)))
    s.part('post', lambda p: lathe(p, (0, 0, 0), [(0, 0), (.20, 0), (.20, .03), (.06, .06), (.045, .14), (.075, .19), (.045, .24), (.05, .32), (0, .32)], .006), '8a5a33', hard=False, fn=wood(1)); return s
@prop
def show_shelf():
    """Wall shelf 1.5 wide with iron brackets."""
    s = Prop('show_shelf', .030, 512, .95, .045); s.part('pl', lambda p: box(p, (0, 0, .19), (.75, .026, .19), .010), 'b77b45', fn=wood(0), flow=(1, 0, 0))
    for x in (-.55, .55): s.part('b%d' % (x * 9), lambda p, x=x: np.minimum(capsule(p, (x, -.03, .012), (x, -.26, .012), .014), np.minimum(capsule(p, (x, -.040, .02), (x, -.040, .33), .013), chain(p, [(x, -.24, .02), (x, -.16, .14), (x, -.045, .28)], [.011] * 3, .01))), '3a3440', gloss=.4, fine=.016, hard=False)
    return s
@prop
def show_plate():
    s = Prop('show_plate', .02, 512, .9, .03); s.loft(circ(.46, 56), [(-.18, -.022), (-.17, -.012), (0, .020), (.004, .026), (-.004, .032), (-.12, .010), (-.16, .002)], 'fbf7ee', (0, .022, 0), FLAT, 'pl', lambda P, N, c: mixc(mixc(c, hx('57a395'), ss(.016, .013, np.abs(np.hypot(P[:, 0], P[:, 1]) - .425))), hx('57a395'), 1. * (np.abs(np.hypot(P[:, 0], P[:, 1]) - .37) < .012) * (np.mod(np.arctan2(P[:, 0], P[:, 1]) * 24 / 2 / np.pi, 1) < .5)), gloss=.5); return s
@prop
def show_cake():
    """Cake stand."""
    s = Prop('show_cake', .02, 512, .9, .03); s.loft(circ(.24, 48), bev(.012, .008), 'f6c9cf', (0, .19, 0), FLAT, 'top', gloss=.5, fn=lambda P, N, c: mixc(c, hx('fff8f0'), 1. * (np.abs(np.hypot(P[:, 0], P[:, 1]) - .20) < .01))); s.part('leg', lambda p: lathe(p, (0, 0, 0), [(0, 0), (.13, 0), (.12, .02), (.035, .05), (.028, .10), (.05, .13), (.04, .18), (0, .18)], .004), 'f6c9cf', gloss=.5, fine=.014, hard=False); return s
def jar(id, col, stuff):
    s = Prop(id, .018, 512, .9, .028); s.part('jar', lambda p: lathe(p, (0, 0, 0), [(0, 0), (.095, 0), (.110, .03), (.110, .20), (.085, .235), (.085, .25), (0, .25)], .006), 'e4f0ee', gloss=.7, hard=False, fn=lambda P, N, c: mixc(stuff(P, N, np.tile(hx(col), (len(P), 1))), hx('e4f0ee'), 1. * (P[:, 1] > .175))); s.part('lid', lambda p: smin(cyl(p, (0, .268, 0), .095, .022, .01), ellipsoid(p, (0, .305, 0), (.028, .024, .028)), .012), 'b77b45', hard=False, fn=wood(0)); return s
dots = lambda c2, k=60: (lambda P, N, c: mixc(c, hx(c2), 1. * (np.sin(P[:, 0] * k + P[:, 2] * 20) * np.sin(P[:, 1] * k) * np.sin(P[:, 2] * k + 1) > .22) + 1. * (np.sin(np.arctan2(P[:, 0], P[:, 2]) * 9) * np.sin(P[:, 1] * 70) > .55)))
@prop
def jar_a(): return jar('jar_a', 'd98a4a', dots('f3c26a'))
@prop
def jar_b(): return jar('jar_b', 'e58a96', dots('fff3e0'))
@prop
def jar_c(): return jar('jar_c', '8cbf9a', dots('f6e08a'))
@prop
def show_wall():
    """Display wall: a timber frame, 2.3 x 2.3 inside, that shows a wallpaper, a picture, a shelf, lights or curtains."""
    s = Prop('show_wall', .050, 1024, .95, .06); w = 1.15; t = 'a56a3c'
    s.part('fr', lambda p: np.maximum(box(p, (0, 1.24, 0), (w + .09, 1.24, .055), .012), -box(p, (0, 1.24, .09), (w, 1.13, .07), .006)), t, fn=wood(1))
    for x in (1, -1): s.part('ft%d' % x, lambda p, x=x: smax(box(p, (x * (w + .03), .10, 0), (.045, .10, .30), .012), (p[..., 1] - .24 + np.abs(p[..., 2]) * .7) * .8, .01), '8a5a33', fn=wood(2), flow=(0, 0, 1))
    return s
@prop
def show_tools():
    """Peg board with tools."""
    s = Prop('show_tools', .022, 1024, .9, .035); s.loft(rrect(.62, .42, .03, 3), bev(.018, .008), 'd6b98c', (0, 0, .018), None, 'board', lambda P, N, c: mixc(c, hx('7a5a3c'), ss(.010, .007, np.hypot(np.mod(P[:, 0], .08) - .04, np.mod(P[:, 1], .08) - .04)) * (N[:, 2] > .7)))
    m = dict(gloss=.7, fine=.012, hard=False); st, wd = '8f98a8', 'c9503a'
    s.part('saw', lambda p: prism((p[..., 0], p[..., 1]), p[..., 2] - .045, [(-.52, .22), (-.10, .30), (-.10, .17), (-.52, .165)], .008, .003), st, fn=lambda P, N, c: mixc(c, INK, .8 * (P[:, 1] < .185) * (np.mod(P[:, 0], .026) < .008)), **m); s.part('sawh', lambda p: smax(ellipsoid(p, (-.05, .235, .045), (.075, .085, .018)), -ellipsoid(p, (-.045, .235, .045), (.032, .042, .05)), .01), wd, fine=.012, hard=False)
    for i, x in enumerate((-.45, -.31, -.17)): L = .16 + .03 * i; s.part('sc%d' % i, lambda p, x=x, L=L: capsule(p, (x, .03, .045), (x, .03 - L, .045), .009), st, **m); s.part('sh%d' % i, lambda p, x=x: capsule(p, (x, .09, .045), (x, .03, .045), .024, .019), ['f2b84b', '3f8f9a', wd][i], fine=.012, hard=False)
    s.part('hh', lambda p: capsule(p, (.16, .24, .045), (.16, -.12, .045), .017, .021), 'c98d52', fine=.012, hard=False); s.part('hd', lambda p: smin(box(p, (.14, .26, .045), (.085, .030, .026), .010), capsule(p, (.22, .26, .045), (.27, .235, .045), .016, .008), .02), st, **m)
    s.part('wr', lambda p: smax(smin(capsule(p, (.40, .22, .04), (.40, -.10, .04), .020), cylinder(p, (.40, .25, .04), .055, .013, .005, 2), .02), -box(p, (.40, .30, .04), (.022, .055, .05), .004), .006), st, **m); s.part('tape', lambda p: cylinder(p, (.40, -.24, .05), .085, .030, .012, 2), 'f2b84b', fine=.012, hard=False, fn=lambda P, N, c: mixc(c, INK, ss(.006, .003, np.abs(np.hypot(P[:, 0] - .40, P[:, 1] + .24) - .055)) + ss(.018, .014, np.hypot(P[:, 0] - .40, P[:, 1] + .24)))); return s
@prop
def show_wood():
    """Leaning planks and paint tins."""
    s = Prop('show_wood', .036, 1024, .95, .05)
    for i, (x, h, c, a) in enumerate([(-.26, 1.35, 'c98d52', .03), (-.10, 1.15, '9c6a3e', -.04), (.05, 1.48, 'e0b57c', .02)]): s.loft(rrect(.065, h / 2, .006, 2), bev(.020, .005), c, (x, h / 2 * .985, -.10 - .055 * (i % 2)), rx(-.10) @ rz(a), 'pl%d' % i, wood(1))
    for i, (x, y, z, c) in enumerate([(.30, 0, .06, '3f8f9a'), (.30, .20, .04, 'e2683c'), (.08, 0, .16, 'f0c75a')]): s.part('tin%d' % i, lambda p, x=x, y=y, z=z: lathe(p, (x, y, z), [(0, 0), (.095, 0), (.095, .175), (.103, .18), (.103, .195), (0, .195)], .004), 'c4c9d3', gloss=.5, fine=.018, hard=False, fn=lambda P, N, q, y=y, c=c: mixc(q, hx(c), 1. * (np.abs(P[:, 1] - y - .10) < .055) + 1. * (P[:, 1] > y + .17) * (N[:, 1] > .7)))
    return s
def pennants(id, cols, w=1.75, n=9, fn=None):
    s = Prop(id, .03, 512, .8, .035); drop = .22; f = lambda x: -drop * (1 - (x / w) ** 2); P = [(x, f(x), .03) for x in np.linspace(-w, w, 33)]; s.sheet(tube(P, .010, 6), .005, '4a3a44', 'cord', wrap=True)
    for i in range(n):
        x = -w + (i + .5) * 2 * w / n; hw = .135; G = np.zeros((5, 7, 3))
        for a in range(5):
            for b in range(7): k, t = a / 4 * 2 - 1, b / 6; xx = x + k * hw * (1 - t * .97); G[a, b] = (xx, f(x + k * hw) - t * .27, .035 + .012 * math.sin(t * 3 + i))
        s.sheet(G, .008, cols[i % len(cols)], 'flag', fn=fn[i % len(fn)] if fn else None, ink=.8)
    return s
spot = lambda c2: (lambda P, N, c, st: mixc(c, hx(c2), ss(.020, .015, np.hypot(np.mod(P[:, 0], .075) - .0375, np.mod(P[:, 1], .075) - .0375))))
strp = lambda c2: (lambda P, N, c, st: mixc(c, hx(c2), 1. * (np.mod(P[:, 0] / .05, 1) < .45)))
@prop
def bunt_a(): return pennants('bunt_a', ['e2a63c', '3f7a72', 'c8503f', 'f3e6cc'], fn=[None, spot('f3e6cc'), None, strp('c98d52')])
@prop
def bunt_b(): return pennants('bunt_b', ['f3a9b6', 'fff6ea', 'c9b6e8', 'fbd9a0'], fn=[spot('fff6ea'), strp('f3a9b6'), None, spot('ffffff')])
@prop
def bunt_c(): return pennants('bunt_c', ['57a395', 'fff6ea', 'f2b84b', 'e8705a'], fn=[strp('fff6ea'), spot('e8705a'), None, spot('fff6ea')])
def lamp(id, shade, inner, prof):
    """Hanging lamp: origin at the ceiling end, 1 m of cord."""
    s = Prop(id, .024, 512, .95, .04); s.sheet(tube([(0, 0, 0), (0, -.35, 0), (0, -.72, 0)], .010, 6), .005, '2a2430', 'cord', wrap=True); s.sheet(turned((0, -1.0, 0), prof), .014, shade, 'sh', gloss=.5, wrap=True, fn=lambda P, N, c, st: mixc(c, hx(inner), 1. * (N[:, 1] < -.05))); s.part('cap', lambda p: cyl(p, (0, -.735, 0), .040, .045, .012), 'd9a43a', **brass()); s.part('bulb', lambda p: ellipsoid(p, (0, -.985, 0), (.060, .065, .060)), 'ffe59a', glow=1, hard=False); return s
CONE = [(.03, .262), (.06, .25), (.12, .19), (.18, .13), (.24, .07), (.30, .01), (.31, -.02)]; DOME = [(.03, .262), (.08, .255), (.14, .235), (.20, .195), (.245, .14), (.272, .08), (.284, .02), (.286, -.02)]
@prop
def lamp_a(): return lamp('lamp_a', '3f5f58', 'fff0c4', CONE)
@prop
def lamp_b(): return lamp('lamp_b', 'f3b3bf', 'fff0d8', DOME)
@prop
def lamp_c(): return lamp('lamp_c', 'f2b84b', 'fff3cc', DOME)
def chalk(id, art, w=.42, h=.55, fr='a56a3c'):
    s = Prop(id, .026, 1024, .95, .04); s.loft(rrect(w, h, .004, 1), bev(.010, .003), '2b3a38', (0, 0, .016), None, 'slate', lambda P, N, c: art(P[:, 0], P[:, 1], mixc(c, hx('41524f'), .5 * ss(.3, 1, np.sin(P[:, 0] * 9 + P[:, 1] * 4) * np.sin(P[:, 1] * 7 - P[:, 0] * 3))), w, h), flow=(1, .3, 0)); s.part('fr', lambda p: np.maximum(box(p, (0, 0, .022), (w + .045, h + .045, .022), .010), -box(p, (0, 0, .05), (w - .006, h - .006, .042), .003)), fr, fn=wood(1)); return s
W_, Y_, P__, M_ = 'f6f1e4', 'ffd97a', 'f6a6b4', '9fdcc4'
def fishp(x, y, cx, cy, r): u, w = (x - cx) / r, (y - cy) / r; return np.maximum(ss(1.05, .95, np.hypot(u + .15, w / .55)), 1. * (u > .62) * (u < 1.15) * (np.abs(w) < (u - .55) * .9))
def ring2(a, b, w=.06): return ss(b + w, b, a) * ss(b - w * 2.2, b - w * 1.2, a)
@prop
def chalk_a():
    def art(x, y, c, w, h): c = mixc(c, hx(Y_), text(x, y, 'FURNITURE', 0, .39, .115)); c = mixc(c, hx(W_), text(x, y, 'made to nap on', 0, .24, .062)); b = np.maximum(np.maximum(np.abs(x) - .25, np.abs(y + .08) - .055), 0); c = mixc(c, hx(W_), line2(np.maximum(np.abs(x) - .27, np.abs(y + .10) - .06), .006) + line2(np.maximum(np.abs(x + .17) - .07, np.abs(y + .01) - .035), .005) + ss(.012, .008, np.abs(x - .23)) * (np.abs(y + .20) < .045) + ss(.012, .008, np.abs(x + .23)) * (np.abs(y + .20) < .045)); c = mixc(c, hx(P__), heart2(x - .06, y - .08, .045)); return mixc(c, hx(M_), text(x, y, 'beds  shelves  rugs', 0, -.36, .055))
    return chalk('chalk_a', art)
@prop
def chalk_b():
    def art(x, y, c, w, h): c = mixc(c, hx(P__), text(x, y, 'CLOTHING', 0, .39, .12)); c = mixc(c, hx(W_), text(x, y, 'wear your mood', 0, .25, .062)); a = np.abs(x); c = mixc(c, hx(P__), ss(.006, -.004, np.maximum(np.abs(y + .02) - .03 - a * .42, a - .20)) * (a > .02)); c = mixc(c, hx(Y_), ss(.05, .044, np.hypot(x, y + .02))); c = mixc(c, hx(W_), text(x, y, 'try it on!', 0, -.24, .085)); return mixc(c, hx(M_), sum(star2(x - q, y + .42, .035, 4, .25) for q in (-.28, -.10, .10, .28)))
    return chalk('chalk_b', art, fr='e8b84e')
@prop
def chalk_c():
    def art(x, y, c, w, h): c = mixc(c, hx(Y_), text(x, y, 'SNACKS & TOYS', 0, .39, .082)); c = mixc(c, hx(W_), text(x, y, 'and little cars', 0, .25, .062)); c = mixc(c, hx(M_), fishp(x, y, 0, .06, .17)); c = mixc(c, INK, ss(.016, .011, np.hypot(x + .13, y - .085))); c = mixc(c, hx(W_), text(x, y, 'fresh today', 0, -.13, .075)); c = mixc(c, hx(P__), text(x, y, 'tuna mousse', 0, -.26, .058)); return mixc(c, hx(W_), text(x, y, 'salmon slice', 0, -.37, .058))
    return chalk('chalk_c', art, fr='57a395')
@prop
def show_special():
    """Little easel sign for the item of the day."""
    s = Prop('show_special', .018, 512, .9, .03); s.loft(rrect(.20, .12, .03, 4), bev(.012, .006), 'fff3d6', (0, .17, 0), rx(-.22), 'card', lambda P, N, c: mixc(mixc(mixc(c, hx('c8503f'), line2(np.maximum(np.abs(P[:, 0]) - .182, np.abs(P[:, 1]) - .102), .004)), hx('c8503f'), text(P[:, 0], P[:, 1], "TODAY'S", 0, .040, .052)), INK, text(P[:, 0], P[:, 1], 'SPECIAL', 0, -.035, .062)))
    for x in (1, -1): s.part('l%d' % x, lambda p, x=x: capsule(p, (x * .10, .315, -.075), (x * .15, .01, .005), .011), 'b77b45', fine=.012, hard=False)
    s.part('b', lambda p: capsule(p, (0, .29, -.07), (0, .01, -.19), .011), 'b77b45', fine=.012, hard=False); return s
def easel(id, col, ink, a, b, art):
    s = Prop(id, .018, 512, .9, .03); s.loft(rrect(.25, .14, .035, 4), bev(.012, .006), col, (0, .19, 0), rx(-.22), 'card', lambda P, N, c: mixc(mixc(art(P[:, 0], P[:, 1], mixc(c, hx(ink), line2(np.maximum(np.abs(P[:, 0]) - .230, np.abs(P[:, 1]) - .120), .004))), hx(ink), text(P[:, 0], P[:, 1], a, .038, .044, .046)), hx(ink), text(P[:, 0], P[:, 1], b, .038, -.044, .052)))
    for x in (1, -1): s.part('l%d' % x, lambda p, x=x: capsule(p, (x * .12, .35, -.078), (x * .18, .01, .005), .011), 'b77b45', fine=.012, hard=False)
    s.part('b', lambda p: capsule(p, (0, .32, -.075), (0, .01, -.20), .011), 'b77b45', fine=.012, hard=False); return s
def crescent(x, y, r): return np.maximum(np.hypot(x, y) - r, r * .82 - np.hypot(x - r * .48, y - r * .22))
def dropd(x, y, r): return np.where(y > 0, np.maximum(np.abs(x) - r * np.clip(1 - y / (r * 2.1), 0, 1), y - r * 2.1), np.hypot(x, y) - r)
@prop
def show_rain(): return easel('show_rain', 'dff0f6', '27506b', 'RAINY DAY', 'SPECIAL', lambda x, y, c: mixc(c, hx('5b9fd0'), sum(ss(.004, -.003, dropd(x - a, y - b, .017)) for a, b in ((-.180, .050), (-.150, -.020), (-.192, -.070)))))
@prop
def show_night(): return easel('show_night', '2e2a5a', 'ffe6a0', 'NIGHT', 'SPECIAL', lambda x, y, c: mixc(mixc(c, hx('ffd15c'), ss(.004, -.004, crescent(x + .165, y - .015, .050))), hx('fff3d0'), sum(star2(x - a, y - b, .018, 4, .3) for a, b in ((.150, .075), (.195, .040), (-.105, .085), (-.165, -.085)))))
def garland(id, shapes, w=1.75, n=9):
    """Cut-out shapes on a cord, hung in place of the bunting."""
    s = Prop(id, .03, 1024, .8, .035); f = lambda x: -.22 * (1 - (x / w) ** 2); s.sheet(tube([(x, f(x), .03) for x in np.linspace(-w, w, 33)], .010, 6), .005, '4a3a44', 'cord', wrap=True)
    for i in range(n):
        x = -w + (i + .5) * 2 * w / n; O, c, fn, gl = shapes[i % len(shapes)]; O = O if O is MOON_ else np.array(O, float); L = .10 + .07 * (i % 3); top = 0 if O is MOON_ else O[:, 1].max(); s.sheet(tube([(x, f(x), .03), (x, f(x) - L * .5, .03), (x, f(x) - L, .03)], .005, 5), .003, '4a3a44', 'th', wrap=True, ink=.5)
        if O is MOON_: s.part('moon%d' % i, lambda p, x=x, y=f(x) - L - .118: moon(p, (x, y, .03), .130, .014), c, fine=.014, glow=gl, hard=False); continue
        s.loft(resample(O, .03), bev(.014, .008), c, (x, f(x) - L - top + .012, .03), rz(.10 * math.sin(i * 2.1)), 'cut', fn, glow=gl)
    return s
MOON_ = 'moon'
def moon(p, c, r, h): q = p - v(*c); x, y, z = q[..., 0], q[..., 1], q[..., 2]; d = smax(np.hypot(x, y) - r, r * .80 - np.hypot(x - r * .50, y - r * .16), .012); return smax(d, np.abs(z) - h, h * .8)
DROP = [(.070 * math.cos(a), .070 * math.sin(a)) for a in np.linspace(math.pi - .45, 2 * math.pi + .45, 24)] + [(0, .165)]
CLOUD = [(-.15, -.06), (.15, -.06), (.185, -.03), (.19, .01), (.165, .045), (.125, .055), (.105, .095), (.06, .12), (.01, .115), (-.03, .09), (-.075, .095), (-.115, .07), (-.13, .035), (-.17, .03), (-.19, 0), (-.18, -.04)]
UMB = [(-.17, -.02), (-.115, .0), (-.057, -.02), (0, .0), (.057, -.02), (.115, .0), (.17, -.02), (.155, .055), (.11, .11), (.05, .145), (0, .155), (-.05, .145), (-.11, .11), (-.155, .055)]
@prop
def gar_night():
    st = [(x * .12, y * .12) for x, y in star(5, 1, .5)]; sm = [(x * .085, y * .085) for x, y in star(5, 1, .5)]
    return garland('gar_night', [(st, 'ffd97a', None, 1), (MOON_, 'fff0b8', None, 1), (sm, 'ffe9a8', None, 1)])
@prop
def gar_rain():
    return garland('gar_rain', [(CLOUD, 'eef4f8', lambda P, N, c: mixc(c, hx('b9cfe0'), ss(.0, -.05, P[:, 1])), 0), (DROP, '6fb4e0', lambda P, N, c: mixc(c, hx('dff2fb'), ss(.012, .008, np.hypot(P[:, 0] + .025, P[:, 1] + .01) - .012)), 0), (UMB, 'e8705a', lambda P, N, c: mixc(c, hx('ffd97a'), 1. * (np.abs(np.abs(P[:, 0]) - .057) < .032)), 0), (DROP, '4f93c8', None, 0)])
@prop
def corner_rain():
    """A stand with a folded umbrella, and a small pair of wellingtons."""
    s = Prop('corner_rain', .030, 1024, 1, .045)
    s.part('st', lambda p: np.maximum(lathe(p, (-.16, 0, 0), [(0, 0), (.155, 0), (.175, .46), (.150, .46), (.130, .04), (0, .04)], .004), -9), '3f6f8f', fine=.022, gloss=.5, hard=False, fn=lambda P, N, c: mixc(c, hx('dff0f6'), sum(ss(.004, -.003, dropd(np.mod(np.arctan2(P[:, 0] + .16, P[:, 2]) * .16 + o, .125) - .0625, P[:, 1] - h_, .020)) for o, h_ in ((0, .12), (.0625, .27)))))
    for i, (a, c, c2) in enumerate(((.16, 'e8705a', 'ffd97a'), (-.20, 'ffd15c', 'fff3dc'))):
        d = np.array([a, 1.0, -.05 - .06 * i]); d /= np.linalg.norm(d); o = np.array([-.16 + .05 * (1 if a > 0 else -1), .06, .0])
        s.part('um%d' % i, lambda p, o=o, d=d: capsule(p, tuple(o + d * .10), tuple(o + d * .86), .030, .078) - .010 * np.cos(np.arctan2(p[..., 0] - o[0], p[..., 2]) * 5 + p[..., 1] * 9), c, fine=.018, hard=False, fn=lambda P, N, q, c2=c2: mixc(q, hx(c2), 1. * (np.mod(np.arctan2(P[:, 0] + .16, P[:, 2]) * 5 / 6.283 + P[:, 1] * 1.43, 1) < .28)))
        tp = o + d * .86; s.part('uh%d' % i, lambda p, tp=tp, d=d: chain(p, [tuple(tp - d * .02), tuple(tp + d * .20)] + [tuple(tp + d * (.20 + .05 * math.sin(q)) + np.array([.05 - .05 * math.cos(q), 0, 0])) for q in (.5, 1.0, 1.6, 2.2, 2.8, 3.3)], [.016] * 8, .012), '8a5a33', fine=.016, hard=False)
    for i, (x, z, a) in enumerate(((.20, .10, .25), (.40, .02, .55))):
        M = ry(a); s.part('bo%d' % i, lambda p, x=x, z=z, M=M: (lambda q: smax(smin(capsule(q, (0, .07, 0), (0, .34, -.01), .066, .078), ellipsoid(q, (0, .055, .085), (.070, .060, .115)), .05), q[..., 1] - .33, .006))((p - v(x, 0, z)) @ M.astype(F)), 'ffce4a', fine=.018, gloss=.7, hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('e8705a'), 1. * (np.abs(P[:, 1] - .305) < .022)), hx('4a3a44'), 1. * (P[:, 1] < .022)))
    return s
@prop
def corner_night():
    """A tall lantern stand: a glowing moon on a hook, stars on threads, and a stack of night-blue boxes."""
    s = Prop('corner_night', .030, 1024, 1, .045); ir = 'd9a43a'
    s.part('ft', lambda p: lathe(p, (0, 0, 0), [(0, 0), (.20, 0), (.20, .025), (.05, .06), (0, .06)], .005), ir, fine=.024, **brass()); s.part('po', lambda p: chain(p, [(0, .04, 0), (0, 1.35, 0), (.05, 1.52, 0), (.20, 1.58, 0), (.32, 1.50, 0)], [.020] * 5, .02), ir, fine=.022, **brass())
    s.sheet(tube([(.32, 1.50, 0), (.32, 1.44, 0), (.32, 1.38, 0)], .006, 5), .003, '4a3a44', 'th', wrap=True, ink=.5); s.part('moon', lambda p: moon(p, (.32, 1.165, 0), .215, .034), 'fff0b8', fine=.016, glow=1, hard=False, fn=lambda P, N, c: mixc(c, hx('ffd97a'), .7 * sum(ss(.03, .02, np.hypot(P[:, 0] - .32 - a, P[:, 1] - 1.165 - b)) for a, b in ((-.12, .06), (-.10, -.10), (-.165, -.02)))))
    for i, (x, L, r_) in enumerate(((.10, .20, .055), (.20, .40, .042))): s.sheet(tube([(x, 1.55, .02), (x, 1.55 - L / 2, .02), (x, 1.55 - L, .02)], .004, 5), .003, '4a3a44', 'th', wrap=True, ink=.4); s.loft(resample([(a * r_, b * r_) for a, b in star(5, 1, .5)], .02), bev(.012, .007), 'ffe08a', (x, 1.55 - L - r_ * .9, .02), None, 'st', glow=1)
    stars = lambda P, N, c: mixc(c, hx('ffe6a0'), 1. * (np.sin(P[:, 0] * 31 + P[:, 2] * 17) * np.sin(P[:, 1] * 37 + 1) * np.sin(P[:, 2] * 29 + P[:, 0] * 11) > .62))
    s.part('b1', lambda p: box(p, (.34, .13, .10), (.19, .13, .16), .015, ry(.2)), '2e2a5a', fine=.026, fn=stars); s.part('b1l', lambda p: box(p, (.34, .275, .10), (.20, .030, .17), .012, ry(.2)), '5a4a9c', fine=.026); s.part('b2', lambda p: box(p, (.32, .385, .09), (.13, .085, .12), .012, ry(-.25)), '4a3f8c', fine=.022, fn=stars); s.part('rb', lambda p: box(p, (.32, .39, .09), (.022, .090, .126), .008, ry(-.25)), 'ffd15c', fine=.018, hard=False); s.part('bw', lambda p: smin(ellipsoid(p, (.28, .50, .09), (.050, .030, .026), rz(-.4)), ellipsoid(p, (.36, .50, .09), (.050, .030, .026), rz(.4)), .015), 'ffd15c', fine=.014, hard=False); return s
@prop
def show_table():
    """Low show table: 1.3 x .8, flat top at y = .50."""
    s = Prop('show_table', .032, 1024, .95, .05); w = 'b77b45'
    s.part('top', lambda p: box(p, (0, .472, 0), (.65, .028, .40), .012), 'cc9156', fn=wood(0), flow=(1, 0, 0)); s.part('ap', lambda p: box(p, (0, .405, 0), (.57, .045, .33), .006), w, fn=wood(0), flow=(1, 0, 0), fine=.026)
    for x in (1, -1):
        for z in (1, -1): s.part('l%d%d' % (x, z), lambda p, x=x, z=z: lathe(p, (x * .55, 0, z * .31), [(0, 0), (.026, 0), (.036, .06), (.028, .10), (.042, .22), (.030, .33), (.046, .36), (.046, .44), (0, .44)], .003), w, fine=.022, hard=False, fn=wood(1))
    return s
@prop
def show_pegs():
    """Peg board for card packs: six hooks, at x = -.40, 0, .40 and y = .42, -.09."""
    s = Prop('show_pegs', .022, 1024, .9, .035); s.loft(rrect(.64, .54, .03, 3), bev(.018, .008), '57a395', (0, 0, .018), None, 'board', lambda P, N, c: mixc(mixc(c, hx('2f5f58'), ss(.009, .006, np.hypot(np.mod(P[:, 0], .08) - .04, np.mod(P[:, 1], .08) - .04)) * (np.abs(P[:, 0]) < .60) * (np.abs(P[:, 1]) < .50)), hx('fbf3e2'), 1. * (np.maximum(np.abs(P[:, 0]) - .615, np.abs(P[:, 1]) - .515) > 0)))
    for i in range(6): x, y = -.40 + .40 * (i % 3), .42 - .51 * (i // 3); s.part('h%d' % i, lambda p, x=x, y=y: chain(p, [(x, y, .03), (x, y, .13), (x, y + .028, .145)], [.010] * 3, .004), 'c9ced8', fine=.012, **brass())
    return s
@prop
def doorbell():
    s = Prop('doorbell', .016, 512, .9, .03); s.part('arm', lambda p: chain(p, [(0, 0, .01), (0, .10, .05), (0, .13, .16), (0, .06, .20)], [.012] * 4, .01), '3a3440', gloss=.4, hard=False); s.part('pl', lambda p: box(p, (0, 0, .008), (.035, .07, .010), .006), '3a3440', gloss=.4, hard=False); s.sheet(turned((0, -.13, .20), [(.008, .17), (.03, .165), (.047, .14), (.056, .10), (.064, .06), (.078, .025), (.10, 0)]), .010, 'e2b34e', 'bell', gloss=.9, wrap=True); s.part('cl', lambda p: ellipsoid(p, (0, -.135, .20), (.025, .025, .025)), '8a5a33', hard=False); s.sheet(tube([(0, -.15, .20), (.005, -.24, .20), (0, -.32, .20)], .007, 6), .003, 'c8503f', 'r', wrap=True); return s
@prop
def crate_fish():
    s = Prop('crate_fish', .026, 512, 1, .04); w = 'c98d52'
    for y in (.06, .17, .28): s.part('a%d' % (y * 100), lambda p, y=y: np.maximum(box(p, (0, y, 0), (.36, .042, .25), .006), -box(p, (0, y, 0), (.335, .1, .225), .004)), w, fn=wood(0), flow=(1, 0, 0))
    s.part('fl', lambda p: box(p, (0, .02, 0), (.34, .015, .23), .004), w)
    s.part('ice', lambda p: ellipsoid(p, (0, .20, 0), (.34, .13, .23)) - .012 * np.sin(p[..., 0] * 40) * np.sin(p[..., 2] * 44), 'dceef4', gloss=.6, hard=False)
    for i, (x, z, a) in enumerate([(-.16, .04, .3), (.05, -.03, -.15), (.20, .06, .5)]):
        c = np.array([x, .345, z]); d = np.array([math.sin(a), .10, math.cos(a)]); s.part('f%d' % i, lambda p, c=c, a=a: ellipsoid(p, tuple(c), (.052, .045, .16), ry(a)), ['7f9fb8', 'f0957a', '8fb0a8'][i], gloss=.5, fine=.014, hard=False, fn=lambda P, N, q: mixc(q, hx('eef3f2'), ss(.345, .325, P[:, 1]))); s.part('t%d' % i, lambda p, c=c, d=d, a=a: ellipsoid(p, tuple(c - d * .19), (.055, .014, .045), ry(a)), ['5f7f98', 'd9755a', '6f9088'][i], fine=.012, hard=False)
    return s
# ------------------------------------------------------------------ hats and tools for the keepers (head units like props_wear)
@prop
def toque():
    s = Prop('toque', .040, 512, .85, .06); s.part('puff', lambda p: ellipsoid(p, (0, 1.72, .12), (.58, .34, .54)) + .035 * np.cos(np.arctan2(p[..., 0], p[..., 2] - .12) * 9) * ss(1.2, 1.7, p[..., 1]).astype(F), 'fffaf0', hard=False); s.part('band', lambda p: lathe(p, (0, .80, .14), [(0, 0), (.40, 0), (.42, .62), (0, .62)], .02), 'fff4e6', k=.05, hard=False, fn=lambda P, N, c: mixc(c, hx('57a395'), 1. * (np.abs(P[:, 1] - 1.02) < .055))); return s
@prop
def pencil_ear():
    """The carpenter's flat cap with a pencil."""
    s = Prop('pencil_ear', .036, 512, .9, .05); s.part('cap', lambda p: smax(ellipsoid(p, (0, .96, .16), (.62, .26, .62), rx(.18)), .86 - p[..., 1] + (p[..., 2] - .16) * .18, .03), '6b5a45', hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('4f4334'), .8 * (np.mod(P[:, 0], .12) < .02) + .8 * (np.mod(P[:, 2], .12) < .02)), hx('c98d52'), .5 * (np.abs(np.mod(P[:, 0] + .06, .12) - .06) < .006))); s.part('peak', lambda p: smax(ellipsoid(p, (0, .90, .74), (.46, .055, .26), rx(.30)), .45 - p[..., 2], .02), '5b4c3a', hard=False); s.part('btn', lambda p: ellipsoid(p, (0, 1.23, .12), (.05, .035, .05)), '4f4334', hard=False)
    s.part('pen', lambda p: capsule(p, (.655, 1.02, -.42), (.70, .93, .62), .042), 'f2b84b', fine=.020, hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('f3dcc0'), 1. * (P[:, 2] > .50)), INK, 1. * (P[:, 2] > .59))); return s
# ================================================================== the street
def scallop(P, u, y0, c, dark, row=.17, wd=.22, top=None):
    """Rows of round shingles; u runs along the roof, w up it."""
    w = y0; k = np.floor(w / row); f = w / row - k; x = np.mod(u / wd + .5 * np.mod(k, 2), 1) - .5; e = f - (1 - np.sqrt(np.clip(1 - (x * 2) ** 2, 0, 1))) * .55; t = np.sin(k * 12.9 + np.floor(u / wd + .5 * np.mod(k, 2)) * 78.2); c = c * (1 + .09 * t)[:, None]; c = mixc(c, hx(dark), .55 * ss(.30, .0, f)); return mixc(c, INK, .9 * ss(.075, .035, np.abs(e)))
def siding(c2, step=.17): return lambda P, N, c: mixc(mixc(c, hx(c2), .45 * ss(.25, .05, np.mod(P[:, 1], step) / step)), INK, .55 * ss(.006, .003, np.abs(np.mod(P[:, 1] + step / 2, step) - step / 2)))
def bricks(c2, mortar='e9d6bd'):
    def g(P, N, c):
        u = np.where(np.abs(N[:, 0]) > .7, P[:, 2], P[:, 0]); r = np.floor(P[:, 1] / .13); x = u / .30 + .5 * np.mod(r, 2); f, k = np.mod(P[:, 1] / .13, 1), np.mod(x, 1); t = np.sin(r * 12.9 + np.floor(x) * 78.2) * 43758.5; t = t - np.floor(t); c = mixc(c, hx(c2), t * .9); m = np.maximum(ss(.90, .95, np.abs(f - .5) * 2), ss(.955, .98, np.abs(k - .5) * 2)); return mixc(c, hx(mortar), m)
    return g
def timber(P, N, c):
    d = np.minimum.reduce([np.abs(np.abs(P[:, 0]) - 1.24), np.abs(P[:, 1] - 1.98), np.abs(np.abs(P[:, 0]) * .9 + P[:, 1] - 3.15), np.abs(P[:, 1] - 2.62)]) - .055; c = mixc(c, hx('6b4630'), ss(.006, -.002, d)); return mixc(c, INK, .85 * ss(.007, .003, np.abs(d)))
def stucco(c2): return lambda P, N, c: mixc(c, hx(c2), .7 * ss(.55, .62, np.sin(P[:, 0] * 6 + 2 * np.sin(P[:, 1] * 5)) * np.sin(P[:, 1] * 7 + P[:, 0] * 2)))
HEAD = [(-.33, -.12), (-.26, -.24), (-.10, -.30), (.10, -.30), (.26, -.24), (.33, -.12), (.35, .04), (.345, .17), (.33, .37), (.24, .33), (.13, .245), (0, .235), (-.13, .245), (-.24, .33), (-.33, .37), (-.345, .17), (-.35, .04)]
def resample(P, d=.035):
    P = np.array(P, float); o = []
    for i in range(len(P)):
        a, b = P[i], P[(i + 1) % len(P)]; k = max(1, int(np.linalg.norm(b - a) / d)); o += [a + (b - a) * j / k for j in range(k)]
    return np.array(o)
# little pictures for the signs, drawn in x, y within about .28
def pic_bed(x, y, c): c = mixc(c, hx('8a5a33'), 1. * (np.abs(x + .185) < .018) * (np.abs(y + .02) < .12) + 1. * (np.abs(x - .185) < .018) * (np.abs(y + .06) < .08)); c = mixc(c, hx('3f8f9a'), 1. * (np.abs(x) < .17) * (np.abs(y + .055) < .045)); c = mixc(c, hx('fff6e4'), ss(1.05, .95, np.hypot((x + .10) / .07, (y - .01) / .042))); return mixc(c, INK, line2(np.maximum(np.abs(x) - .17, np.abs(y + .055) - .045), .006) + line2((np.hypot((x + .10) / .07, (y - .01) / .042) - 1) * .05, .005))
def pic_bow(x, y, c): a = np.abs(x); d = np.maximum(np.abs(y + .02) - .035 - a * .55, a - .19); c = mixc(c, INK, ss(.018, .010, d)); c = mixc(c, hx('e8607a'), ss(.004, -.004, d)); c = mixc(c, INK, ss(.062, .056, np.hypot(x, y + .02))); return mixc(c, hx('f9a8b8'), ss(.048, .042, np.hypot(x, y + .02)))
def pic_fish(x, y, c): c = mixc(c, INK, fishp(x, y + .02, -.02, 0, .195)); c = mixc(c, hx('f0957a'), fishp(x, y + .02, -.02, 0, .17)); c = mixc(c, INK, line2(np.abs(x + .07) - .0 + .9 * np.abs(y + .02) - .03, .005) * (np.abs(y + .02) < .06)); return mixc(c, INK, ss(.018, .012, np.hypot(x + .125, y - .01)))
def paw2(x, y, r): d = np.hypot(x / 1.12, (y + .25 * r) * 1.15) - .55 * r; o = ss(.006, -.004, d); 
def pawm(x, y, r):
    o = ss(1.05, .95, np.hypot(x / (.56 * r), (y + .28 * r) / (.46 * r)))
    for a, b in ((-.58, .28), (-.22, .62), (.22, .62), (.58, .28)): o = np.maximum(o, ss(1.05, .95, np.hypot((x - a * r) / (.20 * r), (y - b * r) / (.25 * r))))
    return o
def pic_zoom(x, y, c): c = mixc(c, INK, pawm(x - .05, y + .01, .185)); c = mixc(c, hx('f2b84b'), pawm(x - .05, y + .01, .155)); return mixc(c, INK, sum(ss(.010, .006, np.abs(y - q)) * (x < -.09 + .03 * abs(q) * 9) * (x > -.23 + abs(q)) for q in (.08, .0, -.08)))
def pic_tower(x, y, c): c = mixc(c, INK, 1. * (np.abs(x) < .125 - y * .12) * (y > -.215) * (y < .165)); c = mixc(c, hx('9fdcf2'), 1. * (np.abs(x) < .108 - y * .12) * (y > -.20) * (y < .15)); c = mixc(c, INK, sum(ss(.007, .004, np.abs(y - q)) * (np.abs(x) < .11 - q * .12) for q in (-.11, -.02, .07))); c = mixc(c, hx('ffffff'), sum(1. * (np.abs(x - q) < .02) * (y > .10 + 0 * x) * (y < .19) for q in (-.075, 0, .075))); return mixc(c, INK, pawm(x, y + .155, .05))
def pic_crash(x, y, c): r_ = np.hypot(x / .11, (y + .06) / .13); v_ = np.maximum(ss(1.05, .97, r_), 1. * (np.abs(x) < .055) * (y > .02) * (y < .15)); c = mixc(c, INK, np.maximum(ss(1.20, 1.12, r_), 1. * (np.abs(x) < .070) * (y > .02) * (y < .165))); c = mixc(c, hx('5b8fd0'), v_); c = mixc(c, hx('fff6e4'), v_ * (np.abs(y + .06) < .022)); z = np.abs(x - .05 * np.sign(np.sin(y * 48)) * .6 + .0); c = mixc(c, INK, ss(.012, .007, z) * (y < .10) * (y > -.19)); return mixc(c, hx('e2683c'), sum(star2(x - a, y - b, .055, 4, .3) for a, b in ((-.19, .10), (.19, .06), (.17, -.15))))
def pic_duel(x, y, c):
    for s_, k in ((-1, 'e8705a'), (1, '4f9fc0')): c = mixc(c, INK, pawm((x - s_ * .115), y + .02, .135)); c = mixc(c, hx(k), pawm((x - s_ * .115), y + .02, .11))
    return mixc(c, hx('ffd15c'), star2(x, y - .13, .075, 4, .28))
def catsign(s, at, pic, col='fff3dc', sc=1.0, rim='8a5a33'):
    """A cat-head board on an iron bracket."""
    O = resample(HEAD) * sc; s.loft(O, bev(.035, .014), rim, at, None, 'sg', gloss=.1); I = O * .90 + [0, -.002 * sc]
    s.loft(I, bev(.010, .004), col, (at[0], at[1], at[2] + .036), None, 'sp', lambda P, N, c: mixc(pic(P[:, 0] / sc, (P[:, 1]) / sc + .02, c), hx('f0a9a0'), 0 * P[:, 0]))
class Street(Prop):
    """Things of the street are only ever seen from the front: what the camera cannot see gets hardly any room in the picture, the rest twice as sharp."""
    tex = {}; back = True
    def unwrap(s, *a): import props_tech; return props_tech.Prop.unwrap(s, *a)
    def seen(s, P, Q, cell=.014):
        T = np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]); f = np.tile(np.arange(len(Q)), 2); a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]; n = np.cross(b - a, c - a); ar = np.linalg.norm(n, axis=1) / 2; g = np.random.default_rng(2); k = np.repeat(np.arange(len(T)), np.floor(ar * 3 / cell ** 2 + g.random(len(T))).astype(int) + (ar > 1e-9)); u, w = g.random((2, len(k))); m = u + w > 1; u[m], w[m] = 1 - u[m], 1 - w[m]
        p = (a[k] + (b - a)[k] * u[:, None] + (c - a)[k] * w[:, None]).astype('f4'); n = (n / (ar[:, None] * 2 + 1e-15))[k].astype('f4'); f = f[k]; ok = np.zeros(len(f))
        for w in (-.45, 0, .45):
            for h in (-.12, .18):
                d = np.array([math.sin(w) * math.cos(h), math.sin(h), math.cos(w) * math.cos(h)], 'f4'); r = np.array([math.cos(w), 0, -math.sin(w)], 'f4'); q = np.cross(d, r); x, y, z = ((p @ r) / cell).astype(int), ((p @ q) / cell).astype(int), p @ d; x -= x.min(); y -= y.min(); i = x * (y.max() + 1) + y; Z = np.full(i.max() + 1, -9, 'f4'); np.maximum.at(Z, i, z); ok = np.maximum(ok, np.clip(n @ d, 0, 1) ** 1.4 * (z > Z[i] - .03))
        return np.bincount(f, ok, len(Q)), np.bincount(f, minlength=len(Q))
    def build(s, out='build/art'):
        super().build(out); f = f'{out}/{s.id}.npz'; d = dict(np.load(f))
        for h in s.sheets: h.setdefault('R', np.eye(3))
        d['uv'] = s.unwrap(d['P'], d['Q'], d['sheet']); np.savez_compressed(f, **d)
def slabs(s, c, x, lo, hi, half, col, fn):
    """A pitched roof as two exact slabs, so its edges and their shadows are straight. lo, hi: (under, top) at the eaves and at the ridge, x the reach to each side."""
    s.loft([(0, c[1] + hi[0]), (x, c[1] + lo[0]), (x, c[1] + lo[1]), (0, c[1] + hi[1])], bev(half, .010), col, (c[0], 0, c[2]), None, 'sl0', fn); s.loft([(0, c[1] + hi[1]), (-x, c[1] + lo[1]), (-x, c[1] + lo[0]), (0, c[1] + hi[0])], bev(half, .010), col, (c[0], 0, c[2]), None, 'sl1', fn)
def even(O, step):
    """The same outline with points at even distances, corners kept."""
    O = np.array(O, float); L = []
    for a, b in zip(O, np.roll(O, -1, 0)): n = max(1, int(round(np.linalg.norm(b - a) / step))); L += [a + (b - a) * i / n for i in range(n)]
    return L
def solid(s, O, half, col, c, name, fn=None, r=.010, flow=(1, 0, 0), step=.05):
    """Straight timber and stone as an exact solid: clean edges, inked by the outline only. fn gets points in the space of the house."""
    c = np.array(c, float); s.loft(even(O, step), bev(half, r), col, c, None, name, None if fn is None else lambda P, N, q: fn(P + c, N, q), flow=flow)
def slab_(w, h, r=.012): return rrect(w, h, r, 2)
def door_(s, z, dx, door, trim, paint):
    dw, dh = .30, 1.05
    arch = lambda w, y0: [(-w, y0), (w, y0)] + [(w * math.cos(a), dh + .08 + w * math.sin(a)) for a in np.linspace(0, math.pi, 33)]
    solid(s, arch(dw + .07, .05), .055, trim, (dx, 0, z + .02), 'dfr'); solid(s, arch(dw, .14), .045, door, (dx, 0, z + .045), 'dor', lambda P, N, c: paint(P, wood(1)(P, N, c), dx, dh), .006)
    s.part('kn', lambda p: ellipsoid(p, (dx - .20, .66, z + .11), (.030, .030, .028)), 'e2b34e', fine=.020, gloss=.9, hard=False)
def cottage(id, wall, wfn, roof, rdark, name, pic, kind='A', awn=None, door='7a4a2c', dx=.72, trim='fbf3e2', extra=None, base='8f8a86', sign='fff3dc', porch=False):
    s = Street(id, .058, 1024, 1.05, .075, 1.5); hw, d, h = 1.35, .85, 2.15; s.feature = .5; WIN = []
    def bounds(fg=None):                                           # the kit looks for clay up to 3.2 m only; these roofs are taller
        g = [np.linspace(a, b, n, dtype=F) for a, b, n in ((-2., 2., 41), (-.1, 4.4, 46), (-1.6, 1.7, 34))]; G = np.stack(np.meshgrid(*g, indexing='ij'), -1).reshape(-1, 3); m = s.field(G, fg) < .10; return G[m].min(0) - .06, G[m].max(0) + .06
    s.bounds = bounds
    s.part('wall', lambda p: box(p, (0, h / 2, 0), (hw, h / 2, d), .015), wall, fn=wfn, flow=FL)
    if kind == 'A':                                               # ridge from left to right: the front slope shows its shingles
        R = [(d + .24, h - .16), (d + .24, h - .03), (.0, h + 1.10), (-d - .24, h - .03), (-d - .24, h - .16), (0, h + .92)]
        s.part('roof', lambda p: prism((p[..., 2], p[..., 1]), p[..., 0], R, hw + .20, .01), roof, flow=(1, 0, 0), fn=lambda P, N, c: np.where((np.abs(N[:, 0]) > .7)[:, None], mixc(c, hx(rdark), .5 * R1(len(P))), scallop(P, P[:, 0], np.hypot(np.abs(P[:, 2]) - d - .24, P[:, 1] - h), c, rdark)))
        s.part('gab', lambda p: prism((p[..., 2], p[..., 1]), p[..., 0], [(d, h - .1), (0, h + .95), (-d, h - .1)], hw, .01), wall, fn=wfn, flow=FL)
        s.part('ridge', lambda p: capsule(p, (-hw - .22, h + 1.11, 0), (hw + .22, h + 1.11, 0), .060), rdark, hard=False, flow=(1, 0, 0))
        for x in (1, -1): s.part('rear%d' % x, lambda p, x=x: prism((p[..., 0] - x * (hw - .02), p[..., 1] - h - 1.10), p[..., 2], [(-.17, 0), (.17, 0), (x * .07, .30)], .055, .03), rdark, hard=False)
        cx = -dx * .62; s.part('dorm', lambda p: box(p, (cx, h + .42, .62), (.36, .34, .40), .012), wall, fn=wfn, flow=FL); s.loft([(cx, h + 1.00), (cx + .44, h + .67), (cx + .60, h + .67), (cx, h + 1.12)], bev(.50, .010), roof, (0, 0, .60), None, 'dr', dfn := (lambda P, N, c: np.where((N[:, 2] > .7)[:, None], hx(rdark) * R1((len(P), 1)), scallop(P, P[:, 2], np.abs(P[:, 0] - cx) * 1.2, c, rdark)))); s.loft([(cx, h + 1.12), (cx - .60, h + .67), (cx - .44, h + .67), (cx, h + 1.00)], bev(.50, .010), roof, (0, 0, .60), None, 'dl', dfn); s.part('dg', lambda p: prism((p[..., 0] - cx, p[..., 1] - h), p[..., 2] - .62, [(-.36, .74), (.36, .74), (0, 1.02)], .39, .005), wall, fn=wfn)
        up = (cx, h + .50, 1.02, .22, .24)
    else:                                                          # steep front gable
        slabs(s, (0, h, 0), hw + .24, (-.22, -.06), (1.36, 1.55), d + .20, roof, lambda P, N, c: np.where((np.abs(N[:, 2]) > .7)[:, None], hx(trim) * R1((len(P), 1)), scallop(P, P[:, 2], np.hypot(np.abs(P[:, 0]) - hw - .24, P[:, 1] - h), c, rdark)))
        s.part('gab', lambda p: prism((p[..., 0], p[..., 1]), p[..., 2], [(-hw, h - .1), (0, h + 1.40), (hw, h - .1)], d, .01), wall, fn=wfn, flow=FL)
        for x in (1, -1): s.part('ear%d' % x, lambda p, x=x: prism((p[..., 0] * x, p[..., 1] - h), p[..., 2] - d + .02, [(.05, 1.42), (.40, 1.08), (.36, 1.80)], .06, .025), rdark, hard=False)
        up = (0, h + .52, d, .25, .25)
    s.part('base', lambda p: box(p, (0, .10, 0), (hw + .05, .10, d + .05), .02), base, flow=(1, 0, 0), fn=lambda P, N, c: mixc(mixc(c, hx('6f6a6a'), .5 * (np.sin(np.floor((P[:, 0] + P[:, 2]) / .27) * 78.2) > .1)), INK, .85 * ss(.010, .005, np.abs(np.mod(P[:, 0] + P[:, 2], .27) - .135) * -1 + .135)))
    s.part('chim', lambda p: box(p, (-.95 if kind == 'A' else .80, h + .95, -.28), (.15, .42, .15), .01), 'a8553f', fn=bricks('c26a4c')); s.part('chc', lambda p: box(p, (-.95 if kind == 'A' else .80, h + 1.38, -.28), (.19, .045, .19), .012), rdark)
    z = d
    # a door with a round top
    if not porch: door_(s, z, dx, door, trim, door2); pane(s, z, dx, False); solid(s, slab_(.46, .07, .02), .20, 'b9b2aa', (dx, .07, z + .22), 'step', r=.016)
    # the big window
    wx, wy, ww, wh = -.42, 1.02, .62, .44; glassfn = lambda P, N, c: mixc(mixc(c, hx('dff1f3'), .8 * ss(.05, .045, np.abs(np.mod(P[:, 0] + .55 * P[:, 1], .55) - .2))), hx('7fa8bd'), .5 * ss(.3, -.4, P[:, 1]))
    def win(tag, x, y, w, hh, zz, bars=(1, 1), arch=False):
        s.loft(rrect(w, hh, .01, 1), bev(.012, .004), 'a9cfdc', (x, y, zz + .012), None, 'gl' + tag, glassfn, gloss=.6)
        s.part('wf' + tag, lambda p: np.maximum(box(p, (x, y, zz + .02), (w + .055, hh + .055, .040), .010), -box(p, (x, y, zz + .02), (w - .005, hh - .005, .2), .004)), trim, fine=.030)
        for i in range(bars[0]): bx = x + (i + 1) / (bars[0] + 1) * 2 * w - w; s.part('bv%s%d' % (tag, i), lambda p, bx=bx: box(p, (bx, y, zz + .038), (.016, hh, .014), .004), trim, fine=.022, hard=False)
        for i in range(bars[1]): by = y + (i + 1) / (bars[1] + 1) * 2 * hh - hh; s.part('bh%s%d' % (tag, i), lambda p, by=by: box(p, (x, by, zz + .038), (w, .014, .014), .004), trim, fine=.022, hard=False)
        s.part('ws' + tag, lambda p: box(p, (x, y - hh - .075, zz + .05), (w + .10, .030, .075), .010), trim, fine=.030); WIN.append([round(q, 3) for q in (x, y, zz + .027, w, hh)])
    win('a', wx, wy, ww, wh, z, (2, 1)); win('u', up[0], up[1], up[3], up[4], up[2])
    # flower box under it
    s.part('fb', lambda p: smax(box(p, (wx, .43, z + .14), (ww + .02, .085, .11), .02), -box(p, (wx, .53, z + .14), (ww - .03, .05, .075), .01), .01), '9c6a3e', fine=.030, fn=wood(0), flow=(1, 0, 0)); s.part('fl', lambda p: ellipsoid(p, (wx, .50, z + .14), (ww * .95, .085, .10)) - .022 * np.sin(p[..., 0] * 34) * np.sin(p[..., 1] * 40 + p[..., 2] * 30), '5c9a54', fine=.026, hard=False, fn=lambda P, N, c: mixc(c, hx('8cc06a'), .8 * (np.sin(P[:, 0] * 50) * np.sin(P[:, 1] * 60) > .2)))
    r = np.random.default_rng(len(id) * 7 + ord(id[-1])); FC = [['e8607a', 'fff3dc'], ['ffd15c', 'e8705a'], ['b48ae0', 'fff3dc'], ['f79ab0', 'ffd15c']][ord(id[3]) % 4]
    for i in range(11):
        a, b = wx - ww * .88 + i * ww * .176, .56 + r.uniform(-.02, .05); q = np.array([a, b, z + .20 + r.uniform(-.04, .03)])
        for j in range(5): t = j * 1.2566 + i; o = np.array([math.cos(t), math.sin(t), .3]); s.sheet(leaf(q, o, (0, 0, 1), .052, .024, -.2, .2, 5, 4, .7), .008, FC[i % 2], 'pt', ink=.45)
        s.sheet(tube([q + [0, 0, .0], q + [0, 0, .014], q + [0, 0, .024]], [.013, .014, .004], 6), .004, 'f2b84b' if FC[i % 2] != 'ffd15c' else '8a4a2c', 'ct', wrap=True, ink=.3)
    if awn:                                                        # striped awning with a scalloped edge
        a0, a1 = wx - ww - .10, wx + ww + .10; m = 49; G = np.zeros((m, 8, 3)); n = 9
        for i in range(m):
            k = i / (m - 1); sc = abs(math.sin(k * math.pi * n))
            for j in range(8): t = min(1, j / 5); q = max(0, j - 5) / 2; G[i, j] = (a0 + (a1 - a0) * k, 1.80 - .27 * t ** 1.15 - q * (.05 + .06 * sc), z + .02 + .44 * t + .01 * q)
        s.sheet(G, .018, awn[0], 'aw', fn=lambda P, N, c, st: mixc(mixc(c, hx(awn[1]), 1. * (np.mod(np.floor(st[:, 0] * n), 2) == 0)), INK, .8 * ss(.012, .005, np.abs(st[:, 1] - 5 / 7)) + .5 * ss(.05, .02, np.abs(np.mod(st[:, 0] * n + .5, 1) - .5))), flow=(0, -1, .6))
    # name board and hanging sign
    bw, bh, th = (.46, .13, .15) if porch else (.90, .165, .185 if len(name) < 12 else .165)
    s.board = ((-.52, 1.87, z + .27) if porch else (-.02, 1.89, z + .27) if kind == 'A' else (-.02, 1.985, z + .045), bw, bh, th, name, trim, rdark)
    s.loft(rrect(bw, bh, .05, 4), bev(.022, .010), trim, (-.52, 1.87, z + .27) if porch else (-.02, 1.89, z + .27) if kind == 'A' else (-.02, 1.985, z + .045), None, 'nb', lambda P, N, c: mixc(mixc(c, hx(rdark), line2(np.maximum(np.abs(P[:, 0]) - bw + .035, np.abs(P[:, 1]) - bh + .030), .006)), INK, text(P[:, 0], P[:, 1], name, 0, -.004, th)))
    if pic:
        sx = 1.02; s.part('irn', lambda p: np.minimum(capsule(p, (sx + .16, 1.93, z), (sx + .16, 1.93, z + .42), .020), chain(p, [(sx + .16, 1.70, z), (sx + .16, 1.72, z + .18), (sx + .16, 1.92, z + .32)], [.014] * 3, .01)), '3a3440', fine=.024, gloss=.3, hard=False)
        s.after_sign = (sx + .10, 1.42, z + .36); catsign(s, s.after_sign, pic, sign, .92, rdark)
        for x in (-.2, .2): s.part('ch%d' % (x * 10), lambda p, x=x: capsule(p, (s.after_sign[0] + x * .8, s.after_sign[1] + .24, z + .36), (sx + .16, 1.93, z + .38), .008), '3a3440', fine=.018, hard=False)
    if extra: extra(s, z, h)
    WINDOWS[id] = WIN; s.look_windows = WIN; return s
def pane(s, z, dx, home):
    """The lit window in a front door, a part of its own so it shines at night."""
    if home:
        O = [(-.180, .805), (.180, .805)] + [(.180 * math.cos(a), 1.10 + .180 * math.sin(a)) for a in np.linspace(0, math.pi, 25)]
        fn = lambda P, N, c: mixc(mixc(mixc(c, hx('fff6da'), .8 * ss(.03, .02, np.abs(P[:, 0] + .5 * (P[:, 1] - 1.05) + .05))), hx('6b3a24'), ss(.018, .013, np.abs(P[:, 0])) + ss(.018, .013, np.abs(P[:, 1] - 1.04))), INK, line2(np.where(P[:, 1] > 1.10, np.hypot(P[:, 0], P[:, 1] - 1.10) - .176, np.maximum(np.abs(P[:, 0]) - .176, .809 - P[:, 1])), .010))
        s.loft(O, bev(.006, .003), 'ffe2a0', (dx, 0, z + .092), None, 'pane', fn, glow=1)
    else: s.loft(circ(.128, 32), bev(.006, .003), 'ffe9a8', (dx, 1.07, z + .092), None, 'pane', lambda P, N, c: mixc(c, INK, ss(.008, .004, np.abs(P[:, 0])) + line2(np.hypot(P[:, 0], P[:, 1]) - .122, .008)), glow=1)
def door2(P, c, dx, dh):
    x, y = P[:, 0] - dx, P[:, 1]; c = mixc(c, INK, .8 * ss(.007, .003, np.abs(np.mod(x + .05, .10) - .05) * -1 + .05)); d = np.hypot(x, y - dh - .02) - .13; c = mixc(c, hx('ffe9a8'), ss(.004, -.004, d)); c = mixc(c, INK, line2(d, .010) + ss(.007, .003, np.abs(x)) * (d < 0)); k = np.maximum(np.abs(x) - .235, np.abs(y - .235) - .055); c = mixc(c, hx('d9a43a'), ss(.004, -.004, k)); return mixc(c, INK, line2(k, .008))
def door3(P, c, dx, dh):
    """The front door at home: warm boards, two sunk panels, a round-topped window with four panes and a letter slot."""
    x, y = P[:, 0] - dx, P[:, 1]
    for y0, y1 in ((.24, .50), (.585, .72)):
        for q in (-.125, .125): e = np.maximum(np.abs(x - q) - .092, np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2); c = c * (1 - .20 * ss(.0, -.012, e) * ss(-.035, -.02, e))[:, None]; c = mixc(c, INK, line2(e, .007))
    g = np.where(y > 1.10, np.hypot(x, y - 1.10) - .185, np.maximum(np.abs(x) - .185, .80 - y)); c = mixc(c, hx('ffe2a0'), ss(.004, -.004, g)); c = mixc(c, hx('fff6da'), .8 * ss(.03, .02, np.abs(x + .5 * (y - 1.05) + .05)) * (g < 0)); c = mixc(c, hx('6b3a24'), (ss(.018, .013, np.abs(x)) + ss(.018, .013, np.abs(y - 1.04))) * (g < 0)); c = mixc(c, INK, line2(g, .011))
    e = np.maximum(np.abs(x) - .075, np.abs(y - .655) - .020); c = mixc(c, hx('e2b34e'), ss(.004, -.004, e)); return mixc(c, INK, line2(e, .006) + ss(.004, .001, np.abs(y - .655)) * (np.abs(x) < .055))
def porch_(s, z, dx):
    """Deck, step, two turned posts, a little shingled gable, rails, a hanging lantern, pots and a mat."""
    w = 'c98d52'; T = 'fbf3e2'; X = (dx - .47, dx + .50)
    solid(s, slab_(.60, .075), .22, w, (dx, .075, z + .20), 'deck', lambda P, N, c: mixc(wood(0)(P, N, c), INK, .75 * ss(.006, .003, np.abs(np.mod(P[:, 2] - z, .11) - .055)) * (N[:, 1] > .7)))
    solid(s, slab_(.42, .038), .085, 'b9b2aa', (dx, .038, z + .49), 'stp')
    for i, x in enumerate(X):
        s.part('po%d' % i, lambda p, x=x: lathe(p, (x, .15, z + .36), [(0, 0), (.055, 0), (.055, .16), (.034, .20), (.046, .30), (.034, .62), (.030, 1.10), (.052, 1.18), (.052, 1.40), (0, 1.40)], .004), T, fine=.026, hard=False)
        s.part('ra%d' % i, lambda p, x=x: capsule(p, (x, .62, z + .02), (x, .62, z + .36), .024), T, fine=.026, hard=False)
        for k in range(2): s.part('ba%d%d' % (i, k), lambda p, x=x, k=k: capsule(p, (x, .15, z + .12 + k * .11), (x, .62, z + .12 + k * .11), .014), T, fine=.022, hard=False)
    solid(s, slab_(.55, .035, .008), .038, T, (dx + .015, 1.555, z + .36), 'bm', r=.008)
    slabs(s, (dx + .015, 0, z + .235), .66, (1.57, 1.66), (1.98, 2.08), .245, 'c8604a', lambda P, N, c: np.where((N[:, 2] > .7)[:, None], hx(T) * R1((len(P), 1)), scallop(P, P[:, 2], np.hypot(np.abs(P[:, 0]) - .66, P[:, 1] - 1.6), c, '7f2f2c', .12, .16)))
    solid(s, [(.56, 1.58), (0, 1.97), (-.56, 1.58)], .17, 'f3d9a6', (dx + .015, 0, z + .20), 'pg', r=.004)
    H = np.array([(.0052 * 16 * math.sin(a) ** 3, .0052 * (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a))) for a in np.linspace(0, -2 * math.pi, 800)]); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(H, axis=0), axis=1))]; u = (np.arange(36) + .5) / 36 * L[-1]; H = np.stack([np.interp(u, L, H[:, 0]), np.interp(u, L, H[:, 1])], 1)
    s.loft(H, bev(.012, .004), 'e8607a', (dx + .015, 1.77, z + .376), None, 'heart', None, .3)
    lx = dx + .015; ir = '3a3440'; s.part('lc', lambda p: capsule(p, (lx, 1.54, z + .37), (lx, 1.44, z + .37), .009), ir, fine=.018, hard=False)
    s.part('lt', lambda p: lathe(p, (lx, 1.20, z + .37), [(0, .20), (.082, .19), (.030, .245), (0, .25)], .004), ir, fine=.016, hard=False); s.part('lg', lambda p: lathe(p, (lx, 1.20, z + .37), [(0, .02), (.050, .02), (.066, .19), (0, .19)], .003), 'ffd98a', fine=.016, glow=1, hard=False); s.part('lb', lambda p: cyl(p, (lx, 1.21, z + .37), .062, .012, .005), ir, fine=.016, hard=False)
    for a in range(4): t = a * 1.571 + .785; s.part('lr%d' % a, lambda p, t=t: capsule(p, (lx + .052 * math.sin(t), 1.22, z + .37 + .052 * math.cos(t)), (lx + .068 * math.sin(t), 1.39, z + .37 + .068 * math.cos(t)), .007), ir, fine=.014, hard=False)
    s.loft(rrect(.24, .10, .02, 3), bev(.010, .005), 'a8553f', (dx, .160, z + .24), FLAT, 'mat', lambda P, N, c: mixc(c, hx('f3e0b8'), line2(np.maximum(np.abs(P[:, 0]) - .205, np.abs(P[:, 1]) - .065), .008) + heart2(P[:, 0], P[:, 1], .035)))
    r = np.random.default_rng(3)
    for i, (x, zz) in enumerate(((dx - .62, z + .36), (dx + .69, z + .30))):
        s.part('pt%d' % i, lambda p, x=x, zz=zz: lathe(p, (x, 0, zz), [(0, 0), (.075, 0), (.105, .17), (.122, .17), (.122, .215), (0, .215)], .004), 'c8704a', fine=.022, hard=False)
        s.part('sh%d' % i, lambda p, x=x, zz=zz: ellipsoid(p, (x, .37, zz), (.155, .175, .150)) - .016 * np.sin(p[..., 0] * 42) * np.sin(p[..., 1] * 40) * np.sin(p[..., 2] * 44 + 1), '5c9a54', fine=.022, hard=False, fn=lambda P, N, c: mixc(c, hx('8cc06a'), .8 * (np.sin(P[:, 0] * 60) * np.sin(P[:, 1] * 66) > .25)))
        for k in range(8):
            a, e = r.uniform(-1.2, 1.2), r.uniform(-.2, 1.2); q = np.array([x + math.sin(a) * math.cos(e) * .160, .37 + math.sin(e) * .178, zz + math.cos(a) * math.cos(e) * .158])
            for j in range(5): t = j * 1.2566 + k; s.sheet(leaf(q, (math.cos(t), math.sin(t), .35), (0, .2, 1), .038, .018, -.2, .2, 5, 4, .7), .006, ['fff3dc', 'f79ab0'][k % 2], 'pf', ink=.4)
@prop
def h_home():
    def ex(s, z, h):
        s.sheet(tube(curve([(-1.28, .1, z + .03), (-1.22, .8, z + .06), (-1.30, 1.4, z + .05), (-1.05, 1.9, z + .06), (-1.1, 2.1, z + .1)], 18), .016, 6), .005, '6b7f4a', 'iv', wrap=True)
        for i in range(26): t = i / 25; q = np.array([-1.27 + .10 * math.sin(i * 1.3) + .12 * t, .25 + 1.80 * t, z + .05]); a = i * 2.4; s.sheet(leaf(q, (math.cos(a), math.sin(a) - .2, .5), (0, 0, 1), .13, .055, .2, .2, 5, 5, .75), .010, ['5c9a54', '78b06a', '4a8048'][i % 3], 'l', ink=.5)
    return cottage('h_home', 'fbe8c8', timber, 'c8604a', '7f2f2c', 'HOME', None, 'A', door='b8703c', extra=ex, porch=True)
@prop
def h_furn(): return cottage('h_furn', 'c98f56', siding('9c6236'), '4f7f78', '234a4a', 'FURNITURE', pic_bed, 'B', ('3f7a72', 'f6ead0'), '6b3a24')
@prop
def h_bout(): return cottage('h_bout', 'f7c4cd', stucco('fbd9dd'), '9a6fc0', '4f2f70', 'CLOTHING', pic_bow, 'A', ('e8708a', 'fff3ee'), 'd9586c', trim='fffaf2')
@prop
def h_snack(): return cottage('h_snack', 'f6e6b4', siding('e0c478'), 'e8705a', '8a2f30', 'SNACKS & TOYS', pic_fish, 'B', ('57a395', 'fffaf0'), '2f6b62', trim='fffaf0')
@prop
def h_zoom():
    def ex(s, z, h):
        for i, k in enumerate((-.9, -.55, -.2)): s.loft(resample([(-.16, -.05), (.06, -.05), (.18, 0), (.06, .05), (-.16, .05), (-.05, 0)], .03), bev(.015, .006), ['f2b84b', 'e8705a', 'f2b84b'][i], (k, 2.62 - .62 + .30, z + .03), None, 'ar')
    return cottage('h_zoom', 'a8553f', bricks('c26a4c'), 'f2b84b', '8a4f1c', 'ZOOMIES', pic_zoom, 'A', ('f2b84b', '2f2836'), '2f4858', extra=None)
@prop
def h_tower():
    def ex(s, z, h):
        for i in range(17): x = -1.45 + i * .18; L = .16 + .14 * abs(math.sin(i * 2.3)); y = 2.0 + (1.52 - abs(x) * 1.18) * 0; s.part('ic%d' % i, lambda p, x=x, L=L: capsule(p, (x, h - .19 + max(0, 1.55 - abs(x) * 1.13), z + .20), (x, h - .19 - L + max(0, 1.55 - abs(x) * 1.13), z + .20), .045, .006), 'd8f2fb', gloss=.7, fine=.026, hard=False)
        s.part('snow', lambda p: smax(prism((p[..., 0], p[..., 1]), p[..., 2], [(1.62, h - .02), (1.62, h + .10), (0, h + 1.72), (-1.62, h + .10), (-1.62, h - .02), (0, h + 1.55)], 1.02, .05), -(p[..., 1] - h - .42 - .10 * np.sin(p[..., 2] * 7 + p[..., 0] * 5)), .04), 'f4fbff', hard=False)
    return cottage('h_tower', '8fb4d6', bricks('a9cbe6', 'dcecf6'), '5f86b8', '2a3f70', 'ICY TOWER', pic_tower, 'B', None, '3f4a80', trim='eef7fb', extra=ex)
@prop
def h_crash():
    def ex(s, z, h):
        for i, (x, y, a, c) in enumerate([(-.80, 2.52, .5, '5b8fd0'), (.10, 2.70, -.4, 'e8705a'), (-.35, 2.95, 1.2, 'f6ead0')]): pass
    return cottage('h_crash', '9cc3a4', siding('78a684'), '6b5a8f', '33285a', 'CRASHY CATS', pic_crash, 'A', ('8f7bc0', 'fff3dc'), 'c8503f', extra=None)
@prop
def h_duel(): return cottage('h_duel', 'f0d9b4', timber, '3f8fae', '1d4560', 'PAW DUEL', pic_duel, 'B', ('4f9fc0', 'f8e6d0'), 'a8453a')
@prop
def st_lamp():
    s = Prop('st_lamp', .030, 512, 1, .05); ir = '3a3f4a'; s.part('post', lambda p: lathe(p, (0, 0, 0), [(0, 0), (.15, 0), (.15, .06), (.08, .12), (.055, .30), (.038, .40), (.032, 1.75), (.055, 1.80), (.055, 1.86), (0, 1.86)], .006), ir, gloss=.35, hard=False)
    s.part('cage', lambda p: np.maximum(lathe(p, (0, 1.88, 0), [(0, 0), (.09, 0), (.15, .34), (0, .34)], .004), -lathe(p, (0, 1.90, 0), [(0, 0), (.07, .0), (.128, .30), (0, .30)], .0)), 'ffe9a8', fine=.022, glow=1, hard=False, fn=lambda P, N, c: mixc(c, hx(ir), 1. * (np.abs(np.mod(np.arctan2(P[:, 0], P[:, 2]) / (np.pi / 2) + .5, 1) - .5) < .09))); s.part('roof', lambda p: lathe(p, (0, 2.22, 0), [(0, 0), (.20, 0), (.19, .03), (.05, .14), (0, .16)], .006), ir, gloss=.35, hard=False)
    for x in (1, -1): s.part('ear%d' % x, lambda p, x=x: prism((p[..., 0] - x * .095, p[..., 1] - 2.27), p[..., 2], [(-.05, 0), (.05, 0), (x * .02, .11)], .022, .01), ir, fine=.020, hard=False)
    return s
def tree(id, cols, blobs, h=1.0):
    s = Prop(id, .062, 1024, 1, .09, 1.2); s.part('trunk', lambda p: smin(capsule(p, (0, 0, 0), (.04, h + .3, 0), .13, .08), smin(capsule(p, (.03, h * .7, 0), (.34, h + .25, .05), .06, .04), capsule(p, (.02, h * .8, 0), (-.30, h + .30, 0), .06, .04), .05), .08), '7a5236', fn=wood(1, f=.5), hard=False)
    for i, (x, y, z, r_) in enumerate(blobs): s.part('b%d' % i, lambda p, x=x, y=y, z=z, r_=r_: (ellipsoid(p, (x, y, z), (r_, r_ * .86, r_ * .9)) - .035 * np.sin(p[..., 0] * 13 + i) * np.sin(p[..., 1] * 14) * np.sin(p[..., 2] * 12 + 1)), cols[i % len(cols)], k=.05, hard=False, flow=(.6, .4, 0), fn=lambda P, N, c: mixc(mixc(c, c * 1.18, .8 * (np.sin(P[:, 0] * 19) * np.sin(P[:, 1] * 22 + P[:, 2] * 9) > .35)), INK, .35 * (np.abs(np.sin(P[:, 0] * 19 + 2) * np.sin(P[:, 1] * 22 + P[:, 2] * 9) - .55) < .03)))
    return s
@prop
def st_tree(): return tree('st_tree', ['5c9a54', '78b06a', '4a8a50'], [(0, 1.95, 0, .72), (-.52, 1.62, .05, .48), (.52, 1.66, .02, .50), (.10, 2.45, -.02, .50), (-.15, 1.62, .34, .42)])
@prop
def st_blossom(): return tree('st_blossom', ['f3a9bb', 'fbc7cf', 'e98fa8'], [(0, 1.92, 0, .66), (-.55, 1.70, .05, .46), (.55, 1.74, .02, .46), (.12, 2.38, 0, .46), (.18, 1.66, .34, .38)])
@prop
def st_bench():
    s = Prop('st_bench', .032, 1024, 1, .045); w = 'b77b45'
    for i, z in enumerate((-.14, 0, .14)): s.part('s%d' % i, lambda p, z=z: box(p, (0, .40, z), (.62, .022, .056), .010), w, fn=wood(0), flow=(1, 0, 0), hard=False)
    for i, y in enumerate((.56, .70)): s.part('b%d' % i, lambda p, y=y: box(p, (0, y, -.22 - (y - .4) * .25), (.62, .052, .020), .010, rx(-.24)), w, fn=wood(0), flow=(1, 0, 0), hard=False)
    for x in (1, -1): s.part('l%d' % x, lambda p, x=x: np.minimum(chain(p, [(x * .50, 0, .20), (x * .50, .37, .16), (x * .50, .37, -.18), (x * .50, .78, -.30)], [.026] * 4, .01), np.minimum(capsule(p, (x * .50, .37, -.16), (x * .50, 0, -.24), .026), chain(p, [(x * .50, .38, .17), (x * .50, .56, .19), (x * .50, .57, -.22)], [.020] * 3, .01))), '3a3f4a', gloss=.35, hard=False)
    return s
@prop
def st_fence():
    s = Prop('st_fence', .034, 512, 1, .05); c = 'fbf5e8'
    for y in (.22, .46): s.part('r%d' % (y * 100), lambda p, y=y: box(p, (0, y, -.03), (.62, .032, .018), .008), c, hard=False, flow=(1, 0, 0))
    for i in range(6): x = -.51 + i * .204; s.part('p%d' % i, lambda p, x=x: np.minimum(prism((p[..., 0] - x, p[..., 1]), p[..., 2], [(-.065, 0), (.065, 0), (.065, .56), (.05, .68), (.0, .60), (-.05, .68), (-.065, .56)], .018, .006), 9), c, hard=False)
    return s
@prop
def st_mail():
    s = Prop('st_mail', .026, 512, 1, .04); s.part('post', lambda p: box(p, (0, .32, 0), (.045, .32, .045), .01), '8a5a33', fn=wood(1)); s.part('box', lambda p: np.maximum(np.minimum(box(p, (0, .72, 0), (.13, .09, .22), .01), cylinder(p, (0, .80, 0), .13, .22, .01, 2)), -9), 'd9584a', gloss=.4, hard=False, fn=lambda P, N, c: mixc(mixc(c, hx('fff3dc'), pawm(P[:, 0], P[:, 1] - .78, .085) * (N[:, 2] > .7)), INK, .8 * line2(np.hypot(P[:, 0], P[:, 1] - .79) - .115, .004) * (N[:, 2] > .7)))
    s.part('flag', lambda p: smin(capsule(p, (.145, .72, -.05), (.145, .98, -.05), .010), box(p, (.145, .95, .01), (.008, .035, .06), .004), .004), 'f2b84b', fine=.012, hard=False)
    for x in (1, -1): s.part('ear%d' % x, lambda p, x=x: prism((p[..., 0] - x * .075, p[..., 1] - .895), p[..., 2] - .12, [(-.045, 0), (.045, -.01), (x * .02, .09)], .02, .01), 'd9584a', fine=.016, hard=False)
    return s
def bushy(id, cols, fl):
    s = Prop(id, .042, 512, 1, .06); s.part('b', lambda p: smin(smin(ellipsoid(p, (0, .22, 0), (.36, .27, .27)), ellipsoid(p, (-.30, .16, .04), (.22, .19, .20)), .08), ellipsoid(p, (.30, .17, .03), (.23, .20, .20)), .08) - .022 * np.sin(p[..., 0] * 22) * np.sin(p[..., 1] * 24) * np.sin(p[..., 2] * 21), cols[0], hard=False, fn=lambda P, N, c: mixc(c, hx(cols[1]), .9 * (np.sin(P[:, 0] * 30) * np.sin(P[:, 1] * 34 + P[:, 2] * 12) > .25))); r = np.random.default_rng(3)
    for i in range(13):
        a, e = r.uniform(-1.5, 1.5), r.uniform(.1, 1.3); q = np.array([math.sin(a) * math.cos(e) * .42, .22 + math.sin(e) * .27, math.cos(a) * math.cos(e) * .28])
        for j in range(5): t = j * 1.2566 + i; u = np.array([math.cos(t), math.sin(t), .35]); s.sheet(leaf(q, u, (0, .2, 1), .058, .027, -.2, .2, 5, 4, .7), .008, fl[i % len(fl)], 'pt', ink=.5)
        s.sheet(tube([q, q + [0, 0, .016], q + [0, 0, .028]], [.015, .016, .004], 6), .004, 'f2b84b', 'ct', wrap=True, ink=.3)
    return s
@prop
def st_bush(): return bushy('st_bush', ['4f8f50', '78b06a'], ['fff3dc', 'f79ab0'])
@prop
def st_bush2(): return bushy('st_bush2', ['5c9a54', '8cc06a'], ['e8705a', 'ffd15c'])
@prop
def st_fountain():
    s = Prop('st_fountain', .045, 1024, 1, .06); st = 'c9c2bc'; s.part('basin', lambda p: np.maximum(lathe(p, (0, 0, 0), [(0, 0), (.95, 0), (.95, .10), (.86, .14), (.88, .38), (.98, .42), (.98, .50), (.80, .50), (.78, .42), (0, .40)], .01), -9), st, hard=False, flow=RING, fn=lambda P, N, c: mixc(c, INK, .6 * ss(.010, .005, np.abs(np.mod(np.arctan2(P[:, 0], P[:, 2]) * 10 / 2 / np.pi, 1) - .5)) * (P[:, 1] < .42) * (P[:, 1] > .12)))
    s.loft(circ(.80, 56), bev(.012, .004), '7fc4d6', (0, .425, 0), FLAT, 'wa', lambda P, N, c: mixc(c, hx('e9f8fa'), .9 * ss(.014, .008, np.abs(np.mod(np.hypot(P[:, 0], P[:, 1]) + .02 * np.sin(np.arctan2(P[:, 0], P[:, 1]) * 5), .20) - .10)) * (np.sin(np.arctan2(P[:, 0], P[:, 1]) * 3 + np.hypot(P[:, 0], P[:, 1]) * 9) > -.3)), gloss=.4)
    s.part('ped', lambda p: lathe(p, (0, 0, 0), [(0, .3), (.20, .3), (.12, .5), (.12, .75), (.34, .88), (.34, .93), (0, .93)], .01), st, hard=False)
    s.part('cat', lambda p: smin(ellipsoid(p, (0, 1.06, 0), (.17, .20, .16)), ellipsoid(p, (0, 1.36, .04), (.19, .165, .165)), .06), 'e2b34e', gloss=.6, hard=False, fine=.028, fn=lambda P, N, c: mixc(c, INK, sum(ss(.010, .005, np.abs(np.hypot(P[:, 0] - x * .075, P[:, 1] - 1.36) - .028)) * (P[:, 1] > 1.36) for x in (1, -1)) * (P[:, 2] > .10)))
    for x in (1, -1): s.part('e%d' % x, lambda p, x=x: prism((p[..., 0] - x * .11, p[..., 1] - 1.48), p[..., 2] - .02, [(-.06, -.01), (.06, -.03) if x > 0 else (.06, -.01), (x * .035, .15)], .035, .02), 'e2b34e', gloss=.6, hard=False, fine=.024)
    return s
@prop
def show_wains():
    """Wainscot: 1.3 wide, 1.12 tall, back at z = 0. Tinted by the shop."""
    s = Prop('show_wains', .034, 512, .7, .06); s.part('b', lambda p: box(p, (0, .55, .015), (.652, .55, .015), .004), 'fbf6ea', flow=(0, 1, 0)); s.part('sk', lambda p: box(p, (0, .09, .035), (.652, .09, .035), .010), 'fbf6ea', flow=(1, 0, 0)); s.part('rl', lambda p: box(p, (0, 1.09, .040), (.652, .035, .040), .012), 'fbf6ea', flow=(1, 0, 0))
    for x in (-.325, .325): s.part('pn%d' % (x * 9), lambda p, x=x: np.maximum(box(p, (x, .61, .03), (.27, .36, .012), .006), -box(p, (x, .61, .05), (.215, .305, .03), .006)), 'fbf6ea', flow=(0, 1, 0), fine=.024)
    return s
@prop
def porch_home():
    """Front door and porch of Home, on their own sheet of paint. Same origin as h_home."""
    s = Street('porch_home', .030, 1024, 1.05, .055, 1.3); door_(s, .85, .72, 'b8703c', 'fbf3e2', door3); s.tex = {'mat': 5., 'heart': 1.5}; pane(s, .85, .72, True); porch_(s, .85, .72); return s
def board(k):
    """The name board of a house once more, on its own sheet of paint: crisp letters. It sits just in front of the one on the house, same origin."""
    (x, y, z), bw, bh, th, name, trim, dark = P_['h_' + k]().board; bw += .014; bh += .014
    s = Street('board_' + k, .03, 1024, 1, .06); s.loft(rrect(bw, bh, .055, 5), bev(.030, .012), trim, (x, y, z + .012), None, 'nb', lambda P, N, c: mixc(mixc(mixc(c, hx('e9d3ad'), .55 * ss(-.02, -bh, P[:, 1])), hx(dark), line2(np.maximum(np.abs(P[:, 0]) - bw + .040, np.abs(P[:, 1]) - bh + .034), .0065)), INK, text(P[:, 0], P[:, 1], name, 0, -.004, th)))
    for sx in (1, -1): s.part('nail%d' % sx, lambda p, sx=sx: ellipsoid(p, (x + sx * (bw - .068), y, z + .044), (.013, .013, .008)), 'd9a43a', gloss=.6, fine=.008, hard=False)
    return s
for _k in ('home', 'furn', 'bout', 'snack', 'zoom', 'tower', 'crash', 'duel'): P_['board_' + _k] = (lambda k: lambda: board(k))(_k)
