"""Pictures on the Play screen, cut from the test shots (evidence/g_<game>.png, made by tests/qa_games.gd --only=one)."""
from PIL import Image, ImageDraw
W, H = 468, 351
for name, src, x, y, *w in (('zoomies', 'evidence/g_zoomies.png', 966, 330), ('tower', 'evidence/g_tower.png', 966, 1070), ('duel', 'evidence/qa_games.png', 1058, 128, 380), ('crashy', 'evidence/g_crashy.png', 966, 1050)):
    im = Image.open(src).convert('RGB').crop((x, y, x + (w or [W])[0], y + (w or [W])[0] * H // W)).resize((W, H), Image.LANCZOS); m = Image.new('L', (W * 4, H * 4)); ImageDraw.Draw(m).rounded_rectangle((8, 8, W * 4 - 8, H * 4 - 8), 130, 255)
    out = Image.new('RGBA', (W, H)); ink = Image.new('RGBA', (W, H), (14, 10, 20, 255)); out.paste(ink, mask=m.resize((W, H), Image.LANCZOS))
    m2 = Image.new('L', (W * 4, H * 4)); ImageDraw.Draw(m2).rounded_rectangle((36, 36, W * 4 - 36, H * 4 - 36), 104, 255); out.paste(im, mask=m2.resize((W, H), Image.LANCZOS)); out.save('assets/icons/card_%s.png' % name)
