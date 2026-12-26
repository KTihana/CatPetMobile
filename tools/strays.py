"""Finds models whose sculpted part ran away to the edge of the builder's search box (3.2 m), or that hold invalid points:
python tools/strays.py [ids]     Looks at the finished .glb and, where it still exists, at build/art/<id>.npz."""
import sys, json, struct, glob, os, numpy as np
MEANT = {'lo_deck'}          # really this wide (reaches the box on purpose)
def points(f):
    b = open(f, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]; o = []
    for m in j['meshes']:
        for p in m['primitives']:
            a = j['accessors'][p['attributes']['POSITION']]; v = j['bufferViews'][a['bufferView']]; s = v.get('byteStride', 12); at = v.get('byteOffset', 0) + a.get('byteOffset', 0)
            o.append(np.ndarray((a['count'], 3), '<f4', B, at, (s, 4)).copy())
    return np.concatenate(o)
def check(i):
    why = []
    for f, load in ((f'assets/models/{i}.glb', points), (f'build/art/{i}.npz', lambda f: np.load(f, allow_pickle=True)['P'])):
        if not os.path.exists(f): continue
        P = load(f); ok = np.isfinite(P).all(1)
        if not ok.all(): why.append(f'{(~ok).sum()} invalid points in {f}')
        # runaway clay stops at the search box (about 3.2 to 3.3 m); the houses are really taller than that
        if ok.any() and 3.12 < np.abs(P[ok]).max() < 3.33 and i not in MEANT: why.append(f'reaches {np.abs(P[ok]).max():.2f} m in {f}')
    if why: print(f'RUNAWAY SHAPE {i}: ' + '; '.join(why))
    return bool(why)
if __name__ == '__main__':
    ids = sys.argv[1:] or sorted(os.path.basename(f)[:-4] for f in glob.glob('assets/models/*.glb')); print(sum(check(i) for i in ids), 'of', len(ids), 'models are faulty')
