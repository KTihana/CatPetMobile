"""Quick look at raw meshes without an engine: python tools/preview.py out.png a.npz b.npz"""
import sys, numpy as np
from PIL import Image
def draw(P, Q, N, yaw, pitch=.12, W=440, H=440, k=230, cx=(.12, 0, .74)):
    c, s = np.cos(yaw), np.sin(yaw); R = np.array([[-s, c, 0], [0, 0, 1], [c, s, 0]]); cp, sp = np.cos(pitch), np.sin(pitch); R = np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]]) @ R
    p = (P - np.array(cx)) @ R.T; n = N @ R.T; X = p[:, 0] * k + W / 2; Y = H / 2 - p[:, 1] * k
    im = np.full((H, W, 3), 236, np.uint8); zb = np.full((H, W), -9.); T = np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]])
    L = np.array([-.42, .72, .55]); L /= np.linalg.norm(L)
    m = 8; A, B, C = T.T                                     # splat many points per triangle
    for i in range(m):
        for j in range(m - i):
            a, b = i / (m - 1), j / (m - 1); w = 1 - a - b; x = (X[A] * w + X[B] * a + X[C] * b).astype(int); y = (Y[A] * w + Y[B] * a + Y[C] * b).astype(int); z = p[A, 2] * w + p[B, 2] * a + p[C, 2] * b
            nn = n[A] * w + n[B] * a + n[C] * b; nn /= np.linalg.norm(nn, axis=1)[:, None] + 1e-9; ok = (x >= 0) & (x < W) & (y >= 0) & (y < H) & (nn[:, 2] > -.2)
            o = np.argsort(z[ok]); x, y, z, nn = x[ok][o], y[ok][o], z[ok][o], nn[ok][o]; f = z > zb[y, x]; x, y, z, nn = x[f], y[f], z[f], nn[f]
            d = nn @ L; col = np.where(d[:, None] > .25, [255, 190, 110], np.where(d[:, None] > -.15, [240, 145, 62], [165, 80, 70])); col = np.where(nn[:, 2:3] < .16, [20, 14, 24], col); im[y, x] = col; zb[y, x] = z
    return im
if __name__ == '__main__':
    rows = []
    for f in sys.argv[2:]:
        d = np.load(f); rows.append(np.concatenate([draw(d['P'], d['Q'], d['N'], y) for y in (0, .7, 1.57, 3.14)], 1))
    Image.fromarray(np.concatenate(rows)).save(sys.argv[1])
