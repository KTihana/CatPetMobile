"""Build props end to end:  python tools/build_assets.py headphones helm_senna ...   |  all
Clay (here) -> UVs and .glb (Blender, one start for the whole batch) -> painted textures (here). Two at a time to spare memory."""
import sys, os, subprocess, time
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, 'tools/blender')
def table():
    import importlib; T = {}
    for m in ('props_wear', 'props_home', 'props_room', 'props_food', 'props_town', 'props_life', 'props_games', 'props_study', 'props_cars', 'props_tech', 'props_furn3', 'props_nook', 'props_wear3', 'props_fun', 'props_art'):
        if not os.path.exists(f'tools/blender/{m}.py'): continue
        try: T.update(importlib.import_module(m).P_)
        except Exception as e: print('skipped', m, type(e).__name__, e)      # its owner is mid-edit; the others can go on
    return T
def clay(i): table()[i]().build()
def paint(i): table()[i]().paint()
if __name__ == '__main__':
    import gate; gate.enter()      # one build at a time on this PC
    a = sys.argv[1:]; ids = list(table()) if a == ['all'] else a; t = time.time(); os.makedirs('assets/models', exist_ok=True)
    with ProcessPoolExecutor(2) as ex:
        list(ex.map(clay, ids)); print('clay %.0fs' % (time.time() - t), flush=True)
        r = subprocess.run([os.environ['BLENDER'], '-b', '--factory-startup', '--python', 'tools/blender/blender_export.py', '--'] + [f'build/art/{i}.npz' for i in ids], capture_output=True, text=True)
        for l in (r.stdout + r.stderr).splitlines():
            if any(k in l for k in ('EXPORTED', 'Error', 'Trace', 'line ')): print(l)
        print('uv %.0fs' % (time.time() - t), flush=True)
        for i in ids:
            pass
        list(ex.map(paint, ids))
    sys.path.insert(0, 'tools'); import strays, inside_out
    for i in ids: strays.check(i); inside_out.check(i)
    print('done %.0fs' % (time.time() - t))
