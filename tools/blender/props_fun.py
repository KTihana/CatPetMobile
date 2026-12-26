"""Small visitors: a butterfly for the day and a glowing moth for the night. Body along z (head at +z), wings pinned at the origin, flat in x and z:
turn a wing about z to beat it, mirror x for the left one."""
from prop import *
P_ = {}
def prop(f): P_[f.__name__] = f; return f
FLAT = rx(math.pi / 2)
def outline(fore, hind):
    """root -> hind wing -> notch -> fore wing -> root, anticlockwise, both lobes smooth."""
    a = curve([(x, y, 0) for x, y in hind], 26)[:, :2]; b = curve([(x, y, 0) for x, y in fore], 30)[:, :2]; return np.concatenate([a, b[1:-1]])
def edge(P, O):
    d, _ = cKDTree(np.concatenate([O + (np.roll(O, -1, 0) - O) * k for k in np.linspace(0, 1, 6, endpoint=False)])).query(P[:, :2]); return d
def veins_(P, lines, w): return sum(ss(w, w * .45, np.min(np.linalg.norm(P[:, None, :2] - curve([(x, y, 0) for x, y in L], 24)[None, :, :2], axis=2), 1)) for L in lines)
def body(id, col, stripe, fur, glow=0):
    s = Prop(id, .0055, 256, .6, .010, .42); s.feature = 9; s.box = ((-.05, -.05, -.12), (.05, .06, .10))
    s.part('b', lambda p: smin(smin(capsule(p, (0, 0, -.004), (0, -.004, -.075), .0125, .0060), ellipsoid(p, (0, .002, .014), (.017, .016, .021)), .008), ellipsoid(p, (0, .006, .043), (.0135, .0130, .0130)), .006), col, hard=False, flow=(0, 0, -1), glow=glow,
        fn=lambda P, N, c: mixc(mixc(c, hx(stripe), .8 * (np.mod(P[:, 2], .020) < .008) * (P[:, 2] < -.010)), hx(fur), 1. * (np.abs(P[:, 2] - .014) < .017)))
    for x in (1, -1):
        s.sheet(tube([(x * .0085, .009, .0500), (x * .0095, .0105, .0535), (x * .0100, .0112, .0555)], [.0052, .0040, .0006], 9), .0008, '17121c', 'eye', wrap=True, gloss=.9, ink=.2, fn=lambda P, N, c, st: mixc(c, hx('ffffff'), 1. * (N[:, 1] > .75)))
        A = curve([(x * .005, .014, .050), (x * .016, .034, .072), (x * .034, .040, .090)], 10); s.sheet(tube(A, .0016, 6), .0006, '2e1a3c', 'ant', wrap=True, ink=.3); s.sheet(tube([A[-1] + np.array([0, 0, -.001]) * 0, A[-1] + np.array([x * .003, .001, .003]), A[-1] + np.array([x * .007, .001, .006])], [.0008, .0042, .0008], 8), .0006, stripe, 'knob', wrap=True, ink=.4, glow=glow)
    return s
FO = [(.112, -.002), (.146, .040), (.176, .098), (.172, .146), (.128, .156), (.062, .110), (.004, .020)]
HI = [(.004, -.014), (.024, -.066), (.058, -.112), (.100, -.120), (.134, -.080), (.134, -.034), (.112, -.002)]
@prop
def butterfly_body(): return body('butterfly_body', '3a2440', '7a4a6a', 'd9875a')
@prop
def butterfly_wing():
    s = Prop('butterfly_wing', .006, 512, .7, .010, .5); s.feature = 9; O = outline(FO, HI)
    def fn(P, N, c, *a):
        x, y = P[:, 0], P[:, 1]; up = y > -.002 + (x - .112) * .1; r = np.hypot(x, y); e = edge(P, O)
        c = mixc(hx('ffcf4a') + 0 * P, hx('f4793a'), ss(.03, .150, r)); c = np.where(up[:, None], c, mixc(hx('ffe08a') + 0 * P, hx('ef6a92'), ss(.03, .115, r)))
        c = mixc(c, INK, .55 * np.clip(veins_(P, [[(.004, .004), (.07, .075), (.150, .135)], [(.004, .002), (.08, .050), (.160, .082)], [(.004, -.006), (.06, -.040), (.120, -.052)], [(.004, -.010), (.04, -.060), (.090, -.106)]], .0034), 0, 1))
        c = mixc(c, hx('2e1a3c'), ss(.020 + .004 * np.sin(np.arctan2(y, x) * 26), .015, e) * (r > .075))
        for q, w in (((.158, .128), .0062), ((.163, .098), .0052), ((.139, .143), .0050), ((.148, .066), .0044), ((.122, -.070), .0050), ((.101, -.104), .0052), ((.074, -.106), .0042)): c = mixc(c, hx('fff6e2'), ss(w, w * .7, np.hypot(x - q[0], y - q[1])))
        q = np.hypot(x - .078, y + .062); c = mixc(c, hx('2e1a3c'), ss(.0175, .0155, q)); c = mixc(c, hx('5fb8e0'), ss(.0125, .0105, q)); return mixc(c, hx('ffffff'), ss(.0050, .0036, np.hypot(x - .075, y + .058)))
    s.loft(O, bev(.0028, .0016, 2), 'f4793a', (0, 0, 0), FLAT, 'wing', fn=fn, flow=(1, 0, .5)); return s
MF = [(.104, -.006), (.150, .026), (.196, .074), (.192, .112), (.140, .128), (.066, .094), (.004, .020)]
MH = [(.004, -.014), (.020, -.060), (.050, -.104), (.066, -.176), (.088, -.182), (.092, -.124), (.122, -.064), (.104, -.006)]
@prop
def moth_body(): return body('moth_body', 'f4ecff', 'b79be8', 'fffaf0')
@prop
def moth_wing():
    s = Prop('moth_wing', .006, 512, .7, .010, .5); s.feature = 9; O = outline(MF, MH)
    def fn(P, N, c, *a):
        x, y = P[:, 0], P[:, 1]; r = np.hypot(x, y); e = edge(P, O); c = mixc(hx('f2fff6') + 0 * P, hx('8fdcd8'), ss(.04, .175, r)); c = mixc(c, hx('b9a4f0'), ss(.024, .012, e) * (r > .05)); c = mixc(c, hx('fffbe8'), ss(.0040, .0026, np.abs(e - .026)) * (r > .07))
        c = mixc(c, hx('6fb8c4'), .7 * np.clip(veins_(P, [[(.004, .004), (.08, .065), (.170, .100)], [(.004, .0), (.09, .035), (.160, .045)], [(.004, -.010), (.05, -.060), (.076, -.165)]], .0030), 0, 1))
        for (a_, b), w in (((.112, .068), .0165), ((.070, -.062), .0140)): q = np.hypot(x - a_, y - b); c = mixc(c, hx('6a4aa8'), ss(w, w * .88, q)); c = mixc(c, hx('ffd76a'), ss(w * .74, w * .62, q)); c = mixc(c, hx('6a4aa8'), ss(w * .62, w * .50, np.hypot(x - a_ - w * .22, y - b - w * .10)))
        return c
    s.loft(O, bev(.0028, .0016, 2), '8fdcd8', (0, 0, 0), FLAT, 'wing', fn=fn, flow=(1, 0, .5), glow=1); return s
