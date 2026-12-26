"""The words the three star cats speak: Croatian in Glagolitic letters, brushed by hand-made strokes.
Reads tools/art_src/glagolitic.txt, writes assets/icons/word_<n>.png (cream, for the starry bubble) and assets/words.json [latin, english, glagolitic].
    python tools/make_words.py            then import"""
import json, math, unicodedata, numpy as np
from PIL import Image, ImageDraw, ImageFilter
H, SS, INK_R = 200, 3, .053
def arc(x, y, rx, ry, a, b, n=28): return [(x + rx * math.cos(math.radians(a + (b - a) * i / n)), y + ry * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)]
def ring(x, y, r, ry=None, a=-90): return arc(x, y, r, ry or r, a, a + 360, 40)
def bez(p, q, r, s, n=20): return [tuple((1 - t) ** 3 * p[i] + 3 * (1 - t) ** 2 * t * q[i] + 3 * (1 - t) * t * t * r[i] + t ** 3 * s[i] for i in (0, 1)) for t in [k / n for k in range(n + 1)]]
# letter: (code point, width, strokes). y runs 0 (top) to 1 (bottom)
G = {
'A': (0x2C00, .62, [[(.31, 0), (.31, 1)], [(.03, .72), (.03, .47), (.59, .47), (.59, .72)]]),
'B': (0x2C01, .62, [[(.04, 0), (.04, .95), (.58, .95), (.55, .80)], [(.04, .48), (.60, .48), (.60, 0)], [(.32, 0), (.32, .48)]]),
'V': (0x2C02, 1.12, [ring(.23, .27, .20), ring(.89, .27, .20), [(.42, .33)] + bez((.42, .33), (.42, .50), (.28, .58), (.30, .74)) + arc(.56, .74, .26, .23, 180, 0) + bez((.82, .74), (.84, .58), (.70, .50), (.70, .33))]),
'G': (0x2C03, .92, [ring(.24, .26, .20), ring(.67, .73, .21), bez((.43, .30), (.42, .52), (.26, .74), (.22, .98)), [(.34, .66), (.47, .66)]]),
'D': (0x2C04, 1.12, [ring(.23, .73, .20), ring(.89, .73, .20), [(.42, .67)] + bez((.42, .67), (.42, .50), (.28, .42), (.30, .26)) + arc(.56, .26, .26, .23, 180, 360) + bez((.82, .26), (.84, .42), (.70, .50), (.70, .67))]),
'E': (0x2C05, .50, [[(.04, .24)] + arc(.25, .24, .20, .21, 180, 360) + [(.45, .76)] + arc(.25, .76, .20, .21, 0, 180), [(.16, .37), (.45, .37)], [(.16, .63), (.45, .63)]]),
'I': (0x2C0B, .70, [[(.35, .50), (.05, .03), (.65, .03), (.35, .50)], ring(.35, .70, .30, .27)]),
'K': (0x2C0D, .46, [[(.05, 0), (.05, .29), (.41, .29), (.41, .70), (.05, .70), (.05, 1)]]),
'L': (0x2C0E, 1.12, [ring(.23, .73, .20), ring(.89, .73, .20), [(.42, .70)] + bez((.42, .70), (.40, .50), (.28, .42), (.30, .26)) + arc(.56, .26, .26, .23, 180, 360) + bez((.82, .26), (.84, .42), (.72, .50), (.70, .70)), bez((.16, .54), (.40, .42), (.72, .42), (.96, .54))]),
'M': (0x2C0F, 1.24, [ring(.22, .24, .18), ring(1.02, .24, .18), [(.22, .05), (1.02, .05)], [(.62, .05), (.62, .38), (.45, .58)], [(.62, .38), (.79, .58)], ring(.34, .77, .19), ring(.90, .77, .19)]),
'N': (0x2C10, .72, [[(.28, 1), (.28, .04)] + arc(.42, .28, .26, .25, -90, 90) + [(.24, .53)] + arc(.24, .74, .20, .21, -90, -180), [(.16, .97), (.28, .97)]]),
'O': (0x2C11, .46, [ring(.23, .24, .19), ring(.23, .76, .19), [(.42, .24), (.42, .76)]]),
'R': (0x2C13, .52, [[(.05, 0), (.05, .97), (.24, .97)] + arc(.24, .71, .24, .26, 90, -90) + [(.05, .45)]]),
'S': (0x2C14, .70, [[(.35, .50), (.05, .97), (.65, .97), (.35, .50)], ring(.35, .30, .30, .27, 90)]),
'H': (0x2C18, .66, [bez((.17, 0), (.17, .5), (.20, .84), (.03, .98)), ring(.43, .74, .20), [(.18, .72), (.23, .72)]]),
'Č': (0x2C1D, .72, [bez((.12, 0), (.12, .3), (.10, .45), (.04, .60)), bez((.60, 0), (.60, .3), (.62, .45), (.68, .60)), [(.04, .60), (.68, .60)], [(.10, .32), (.62, .32)], [(.40, .32), (.32, .60)], ring(.36, .79, .18)]),
}
def word(g):
    L = [G[c] for c in g]; gap = .20; w = sum(l[1] for l in L) + gap * (len(L) - 1); pad = .12; s = H * SS / (1 + 2 * pad); im = Image.new('L', (int((w + 2 * pad) * s), H * SS), 0); d = ImageDraw.Draw(im); x = pad; rnd = np.random.default_rng(len(g) * 7 + ord(g[0]))
    for l in L:
        for st in l[2]:
            P = []
            for a, b in zip(st, st[1:]):
                n = max(1, int(math.dist(a, b) / .006)); P += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n, math.atan2(b[1] - a[1], b[0] - a[0])) for i in range(n)]
            P.append((*st[-1], P[-1][2])); ph = rnd.uniform(0, 6)
            for i, (u, v, an) in enumerate(P):
                r = INK_R * (.84 + .26 * abs(math.sin(an - .6))) * (1 + .07 * math.sin(i * .045 + ph)); r *= min(1, .80 + i * .02, .72 + (len(P) - i) * .02)
                cx, cy = (x + u) * s, (pad + v * (1) + .008 * math.sin(i * .02 + ph)) * s; d.ellipse((cx - r * s, cy - r * s, cx + r * s, cy + r * s), 255)
        x += l[1] + gap
    a = np.asarray(im, np.float32) / 255; h, w_ = a.shape; grain = np.asarray(Image.fromarray((rnd.random((h // 9 + 1, w_ // 9 + 1)) * 255).astype(np.uint8)).resize((w_, h), 3), np.float32) / 255; soft = np.asarray(im.filter(ImageFilter.GaussianBlur(5)), np.float32) / 255
    a = np.clip((soft + (grain - .5) * .20 - .44) * 9, 0, 1); t = np.linspace(0, 1, h)[:, None]; k = (1 - .22 * t + .10 * (grain - .5))[..., None]
    rgb = np.array([255, 244, 206], np.float32) * k + np.array([255, 190, 120], np.float32) * (1 - k); o = np.dstack([np.clip(rgb, 0, 255), a * 255]).astype(np.uint8); return Image.fromarray(o, 'RGBA').resize((w_ // SS, h // SS), 1)
if __name__ == '__main__':
    out = []
    for ln in open('tools/art_src/glagolitic.txt', encoding='utf8'):
        if ln.startswith('#') or '|' not in ln: continue
        g, hr, en = [unicodedata.normalize('NFC', q.strip()) for q in ln.split('|')]; g = g.split(); word(g).save('assets/icons/word_%d.png' % len(out)); out.append([hr, en, ''.join(chr(G[c][0]) for c in g)])
    json.dump(out, open('assets/words.json', 'w', encoding='utf8', newline='\n'), ensure_ascii=False); print(len(out), 'words')
