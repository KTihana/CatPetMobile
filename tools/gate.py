"""One heavy job at a time on this small PC. The lock is a Windows file lock, so it is let go by itself when its process ends.
In a script:      import gate; gate.enter()            (or gate.enter('light') for small previews without Blender or Godot)
From the shell:   tools/heavy.sh [light|import] ...    A job started inside a held slot does not queue again."""
import os, sys, time, random, subprocess
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = os.path.join(ROOT, 'build', 'gate'); _held = []
def _try(name):
    f = open(os.path.join(D, name), 'a+b')
    try:
        if os.name == 'nt':
            import msvcrt; f.seek(0); msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
        else:
            import fcntl; fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
        return f
    except OSError: f.close(); return None
def _turn(slot, mine):
    """True when nobody alive stands before us. A ticket is a locked file: if it can be locked, its owner is gone."""
    q = os.path.join(D, 'queue')
    for n in sorted(os.listdir(q)):
        if not n.startswith(slot + '-'): continue
        if n == mine: return True
        try: f = _try(os.path.join('queue', n))
        except OSError: return False          # just being removed: look again in a moment
        if f is None: return False
        f.close()
        try: os.remove(os.path.join(q, n))
        except OSError: pass
    return True
def enter(slot='heavy', first=False, what=''):
    """Waits for the slot: first come, first served; an import goes before the others."""
    if os.environ.get('CATPET_SLOT'): return
    os.makedirs(os.path.join(D, 'queue'), exist_ok=True); t = time.time(); mine = '%s-%d-%017.6f-%d' % (slot, 0 if first else 1, t, os.getpid()); ticket = _try(os.path.join('queue', mine))
    while True:
        f = _try(slot) if _turn(slot, mine) else None
        if f: break
        time.sleep(.5 + .5 * random.random())
    ticket.close()
    try: os.remove(os.path.join(D, 'queue', mine))
    except OSError: pass
    _held.append(f); os.environ['CATPET_SLOT'] = slot
    try: open(os.path.join(D, slot + '.txt'), 'w', encoding='utf8').write('%s pid %d since %s\n' % (what or ' '.join(sys.argv)[:300], os.getpid(), time.strftime('%H:%M:%S')))          # who has it
    except OSError: pass
    if time.time() - t > 5: print('waited %.0fs for the %s slot' % (time.time() - t, slot), file=sys.stderr, flush=True)
if __name__ == '__main__':
    a = sys.argv[1:]; slot = 'heavy'
    if a and a[0] == 'light': slot = 'light'; a = a[1:]
    enter(slot, a == ['import'], ' '.join(a)[:300])
    if a == ['import']:
        try: r = subprocess.run([os.environ['GODOT'], '--headless', '--path', '.', '--import'], cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding='utf8', errors='replace', timeout=400)
        except subprocess.TimeoutExpired: sys.exit('the import took more than 400 s')
        L = [l for l in r.stdout.splitlines() if any(k in l.lower() for k in ('script error', 'parse error', 'failed'))]; print('\n'.join(L[:8])); sys.exit(0)
    import shlex; os.environ['CATPET_CMD'] = shlex.join(a)          # quoting survives the trip through Windows this way
    sys.exit(subprocess.run([os.environ['CATPET_BASH'], 'tools/gate_run.sh'], cwd=ROOT).returncode)
