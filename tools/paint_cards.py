"""The card backs of the HOT PAWS packs: tools/art_src/hero_car_*.png (from tools/still.py) on painted scenes -> tools/art_src/card_*.png
  python tools/paint_cards.py [rx7 r34 miata f40 959]"""
import sys, math, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter, maximum_filter
W, H = 1000, 1440; INK = (14, 10, 20)
def rgb(s): return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
def font(z): return ImageFont.truetype('assets/fonts/LilitaOne-Regular.ttf', z)
class Art:
    def __init__(s, seed): s.im = Image.new('RGB', (W, H)); s.d = ImageDraw.Draw(s.im); s.r = np.random.default_rng(seed)
    def sky(s, cols, y0, y1):
        """Flat bands of gouache with a wavering brush edge."""
        n = len(cols)
        for i, c in enumerate(cols): y = y0 + (y1 - y0) * i / n; s.d.polygon([(0, H), (0, y)] + [(x, y + 7 * math.sin(x * .013 + i * 2) + 4 * math.sin(x * .041 + i)) for x in range(0, W + 20, 20)] + [(W, H)], fill=rgb(c))
    def shape(s, pts, col, w=9): s.d.polygon(pts, fill=rgb(col)); s.d.line(list(pts) + [pts[0], pts[1]], fill=INK, width=w, joint='curve') if w else None
    def dot(s, x, y, r, col, w=9): s.d.ellipse([x - r, y - r, x + r, y + r], fill=rgb(col), outline=INK if w else None, width=w)
    def hills(s, y, amp, f, col, ph=0, w=9): s.shape([(-30, H)] + [(x, y - amp * (math.sin(x * f + ph) + .5 * math.sin(x * f * 2.3 + ph * 2))) for x in range(-30, W + 40, 14)] + [(W + 30, H)], col, w)
    def rays(s, cx, cy, n, col, a0=0):
        for i in range(n): a = a0 + 2 * math.pi * i / n; b = a + math.pi / n; s.d.polygon([(cx, cy), (cx + 2200 * math.cos(a), cy + 2200 * math.sin(a)), (cx + 2200 * math.cos(b), cy + 2200 * math.sin(b))], fill=rgb(col))
    def car(s, name, cx, cy, w, shade):
        c = Image.open(f'tools/art_src/hero_car_{name}.png'); c = c.crop(c.getbbox()); k = w / c.width; c = c.resize((w, int(c.height * k)), Image.LANCZOS); x, y = cx - w // 2, cy - c.height // 2
        s.d.ellipse([x - 10, y + c.height * .72, x + w + 6, y + c.height * 1.05], fill=rgb(shade)); s.im.paste(c, (x, y), c); s.d = ImageDraw.Draw(s.im); return x, y, c.height
    def text(s, t, x, y, z, fill, stroke=14, drop=None, skew=.0, anchor='mm'):
        f = font(z); L = Image.new('RGBA', (W * 2, z * 3)); d = ImageDraw.Draw(L); c = (W, z * 3 // 2)
        if drop: d.text((c[0] + 9, c[1] + 12), t, font=f, fill=INK, stroke_width=stroke, stroke_fill=INK, anchor=anchor); d.text((c[0] + 5, c[1] + 7), t, font=f, fill=rgb(drop), stroke_width=max(stroke - 6, 0), stroke_fill=rgb(drop), anchor=anchor)
        d.text(c, t, font=f, fill=rgb(fill), stroke_width=stroke, stroke_fill=INK, anchor=anchor); d.text(c, t, font=f, fill=rgb(fill), anchor=anchor)
        L = L.transform(L.size, Image.AFFINE, (1, skew, -skew * c[1], 0, 1, 0), Image.BICUBIC); s.im.paste(L, (x - W, y - z * 3 // 2), L); s.d = ImageDraw.Draw(s.im)
    def header(s, a, b):
        s.shape([(-20, -20), (W + 20, -20), (W + 20, 206), (W * .62, 226), (W * .3, 238), (-20, 262)], a, 12); s.shape([(-20, 262), (W * .3, 238), (W * .62, 226), (W + 20, 206), (W + 20, 232), (W * .62, 254), (W * .3, 268), (-20, 296)], b, 9)
        for i in range(-3, 9): s.d.polygon([(i * 130, -10), (i * 130 + 34, -10), (i * 130 - 50, 215), (i * 130 - 84, 215)], fill=tuple(int(q * .90) for q in rgb(a)))
        s.shape([(-20, 262), (W * .3, 238), (W * .62, 226), (W + 20, 206), (W + 20, 232), (W * .62, 254), (W * .3, 268), (-20, 296)], b, 9)
        # a paw that leaves flames behind
        fl = [(300, 60), (225, 74), (150, 52), (182, 92), (60, 92), (150, 128), (40, 152), (165, 168), (120, 200), (260, 190)]; s.shape(fl, 'f7682c', 10); s.shape([(300, 88), (235, 96), (200, 90), (215, 112), (140, 116), (205, 136), (160, 160), (270, 166)], 'ffd24a', 0)
        s.text('HOT PAWS', 638, 122, 140, 'ffe45a', 13, 'e2453a', .16); X, Y = 232, 128
        for q in (10, 0):
            for px, py, rx, ry in ((0, 26, 50, 40), (-50, -22, 19, 25), (-18, -46, 20, 27), (20, -46, 20, 27), (52, -20, 19, 25)): s.d.ellipse([X + px - rx - q, Y + py - ry - q, X + px + rx + q, Y + py + ry + q], fill=INK if q else rgb('fff3dc'))
        s.d.rounded_rectangle([W / 2 - 74, 14, W / 2 + 74, 44], 15, fill=rgb('2a2334'), outline=INK, width=6)                                       # the hole it hangs by
    def finish(s, name):
        A = np.asarray(s.im, float) / 255; g = gaussian_filter(s.r.normal(0, 1, (H, W)), 1.1); g2 = gaussian_filter(s.r.normal(0, 1, (H, W)), (3, 26)); lum = A.mean(2, keepdims=True); A = A * (1 + (.10 * g2 / g2.std() * .35 + .025 * g / g.std())[..., None] * np.clip(lum * 2, 0, 1)); im = Image.fromarray((np.clip(A, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im); d.rectangle([7, 7, W - 8, H - 8], outline=INK, width=9); im.save(f'tools/art_src/card_{name}.png'); print('card', name)
def panel(a, col, name, sub, y=1010):
    """The lower third sits behind the bubble: one calm colour, the name on a plate at the foot."""
    a.shape([(-20, y), (W + 20, y - 60), (W + 20, H + 20), (-20, H + 20)], col, 12)
    for i in range(12): a.d.line([(-20 + i * 110, H), (120 + i * 110, y - 0 + 20)], fill=tuple(int(q * .93) for q in rgb(col)), width=26)
    a.d.polygon([(-20, y), (W + 20, y - 60), (W + 20, y - 90), (-20, y - 30)], fill=INK); a.shape([(40, 1316), (960, 1300), (948, 1412), (54, 1418)], 'fff3dc', 9); a.text(name, 300, 1362, 82 if len(name) < 9 else 66, 'e2453a', 9, None, .12); a.text(sub, 752, 1360, 44, '2a2334', 0)
def rx7():
    a = Art(1); a.sky(['2a2458', '46307a', '7a3f8e', 'b9548c', 'e8776e', 'f7a860'], 230, 760); a.dot(760, 430, 104, 'ffeebc'); a.dot(728, 402, 15, 'f3d290', 0); a.dot(790, 460, 22, 'f3d290', 0)
    for i in range(26): x, y = a.r.uniform(20, 980), a.r.uniform(300, 470); a.dot(x, y, a.r.uniform(2, 5), 'fff3dc', 0)
    a.hills(690, 80, .0075, '3c2a64', 1); a.hills(770, 60, .010, '2a2050', 3); a.shape([(-30, 1040), (-30, 860), (300, 800), (640, 790), (1030, 850), (1030, 1040)], '4a4668'); a.d.line([(-30, 930), (400, 870), (1030, 930)], fill=rgb('ffe45a'), width=10)
    for i in range(9): x = 40 + i * 120; a.shape([(x, 808 - abs(i - 4) * -8), (x + 78, 802 - abs(i - 4) * -8), (x + 78, 840), (x, 846)], 'fff3dc' if i % 2 else 'e2453a', 7)
    a.car('rx7', 500, 780, 900, '1d1838'); a.header('e2453a', 'ffd24a'); panel(a, 'f2b041', 'RX-7 FD', 'NIGHT PASS  1/5'); return a
def r34():
    a = Art(2); a.sky(['1b1a4a', '26307a', '3454a8', '5a86d0'], 230, 800)
    for i in range(16): w = a.r.integers(50, 120); x = i * 68 - 30; h = a.r.integers(150, 380); a.shape([(x, 900), (x, 850 - h), (x + w, 850 - h), (x + w, 900)], ['2a2a66', '34397e', '241f52'][i % 3], 8); [a.d.rectangle([x + 14 + 24 * q, 875 - h + 34 * k, x + 24 + 24 * q, 893 - h + 34 * k], fill=rgb(['ffe27a', '8fe6ff', 'ff8ac0', '34397e'][a.r.integers(4)])) for q in range(int(w - 20) // 24) for k in range(int(h) // 38)]
    a.shape([(-30, 1040), (-30, 830), (1030, 760), (1030, 1040)], '3a3a5e')
    for i in range(20): y = a.r.uniform(300, 960); x = a.r.uniform(-100, 900); L = a.r.uniform(120, 420); a.d.polygon([(x, y), (x + L, y - L * .065 - 4), (x + L, y - L * .065 + 4)], fill=rgb(['8fe6ff', 'ffffff', 'ff8ac0'][i % 3]))
    a.car('r34', 500, 760, 900, '17143a'); a.header('3f6fd8', 'ff8ac0'); panel(a, '6fb4ea', 'SKYLINE R34', 'EXPRESSWAY  2/5'); return a
def miata():
    a = Art(3); a.sky(['5cc4e6', '8ad8ea', 'bdeaea', 'ffeec4'], 230, 640); a.rays(780, 440, 14, 'ffe9a8', .1); a.dot(780, 440, 90, 'ffdf5a')
    for x, y, k in ((190, 420, 1), (470, 360, .7)):
        for dx, r in ((-70, 40), (-20, 58), (45, 48), (90, 30)): a.dot(x + dx * k, y, r * k + 7, '0e0a14', 0)
        for dx, r in ((-70, 40), (-20, 58), (45, 48), (90, 30)): a.dot(x + dx * k, y, r * k, 'ffffff', 0)
    a.shape([(-30, 1000), (-30, 640), (1030, 640), (1030, 1000)], '2f9fc0'); [a.d.line([(x, y), (x + 60, y)], fill=rgb('c9f3f4'), width=7) for x, y in zip(a.r.uniform(0, 960, 16), a.r.uniform(655, 740, 16))]
    a.shape([(560, 780), (700, 610), (860, 560), (1030, 590), (1030, 800)], '6cba6a'); a.shape([(-30, 1040), (-30, 800), (400, 760), (1030, 800), (1030, 1040)], 'e9cf98')
    X = 120; a.shape([(X, 830), (X + 14, 640), (X + 44, 520), (X + 72, 526), (X + 50, 660), (X + 48, 830)], 'a5683a')
    for g in (-2.7, -2.1, -1.5, -.9, -.3, .25): p = [(X + 58 + 150 * t * math.cos(g) , 522 + 150 * t * math.sin(g) + 110 * t * t - (18 if 0 < t < 1 else 0)) for t in (0, .35, .7, 1)] + [(X + 58 + 150 * t * math.cos(g), 540 + 150 * t * math.sin(g) + 110 * t * t + 16 * (t < 1)) for t in (.7, .35)]; a.shape(p, '3f9a58', 7)
    a.car('miata', 520, 800, 860, 'a8875a'); a.header('2f9a78', 'ffdf5a'); panel(a, 'f59a8c', 'MIATA NA', 'SEASIDE  3/5'); return a
def f40():
    a = Art(4); a.sky(['3a1a4a', '8a2a5a', 'd8435a', 'f7803c', 'ffb94a'], 230, 700); a.dot(500, 560, 250, 'ffe45a')
    for i in range(6): y = 560 + i * 40; a.d.rectangle([240, y, 760, y + 8 + i * 3], fill=rgb('f7803c'))
    a.shape([(-30, 1040), (-30, 780), (1030, 780), (1030, 1040)], '4a1f56')
    for i in range(-14, 15): a.d.line([(500 + i * 34, 782), (500 + i * 240, 1100)], fill=rgb('ff6ab0'), width=6)
    for i in range(7): y = 790 + 5 * i * i + 8 * i; a.d.line([(0, y), (W, y)], fill=rgb('ff6ab0'), width=5)
    a.hills(770, 26, .016, '5a2a5e', 2, 8); a.d.rectangle([-10, 782, W + 10, 790], fill=INK); a.car('f40', 500, 770, 900, '24102e'); a.header('e2342c', 'ffe45a'); panel(a, 'ffc94a', 'F40', 'SUNSET GRID  4/5'); return a
def p959():
    a = Art(5); a.sky(['5a8ad0', '8ab4de', 'f0d6b0', 'f7bf80'], 230, 660); a.dot(200, 420, 74, 'fff3cc'); a.hills(640, 70, .006, 'd98a5a', 2); a.hills(730, 60, .009, 'e6a562', 4); a.hills(830, 30, .007, 'f2c27a', 1)
    for x, k in ((890, 1.), (90, .7)): y = 760; a.shape([(x - 16 * k, y), (x - 16 * k, y - 190 * k), (x, y - 206 * k), (x + 16 * k, y - 190 * k), (x + 16 * k, y)], '4f9a5c'); a.shape([(x - 16 * k, y - 70 * k), (x - 58 * k, y - 76 * k), (x - 60 * k, y - 140 * k), (x - 38 * k, y - 140 * k), (x - 36 * k, y - 100 * k), (x - 16 * k, y - 96 * k)], '4f9a5c')
    for x, y, r in ((950, 850, 80), (880, 800, 60), (820, 870, 66), (980, 770, 50), (760, 905, 44)): a.dot(x, y, r, 'f9e2b4', 8)
    for x, y, r in ((950, 850, 74), (880, 806, 54), (820, 870, 58), (760, 905, 36), (900, 880, 70)): a.dot(x, y, r, 'f9e2b4', 0)
    a.car('959', 490, 780, 880, 'b0703c'); a.header('7a5ac0', 'ffb94a'); panel(a, '9ad0c8', '959', 'DUNE RUN  5/5'); return a
ALL = {'rx7': rx7, 'r34': r34, 'miata': miata, 'f40': f40, '959': p959}
if __name__ == '__main__':
    for k in sys.argv[1:] or ALL: ALL[k]().finish(k)
