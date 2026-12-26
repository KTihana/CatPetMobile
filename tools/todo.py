"""Recount OVERHAUL_TODO.md. Usage: python tools/todo.py"""
import re, sys
P = sys.argv[1] if len(sys.argv) > 1 else 'OVERHAUL_TODO.md'
s = open(P, encoding='utf8').read()
pc = []
for part in re.split(r'^## Phase \d', s, flags=re.M)[1:]:
    part = part.split('\n## ')[0]
    done, todo = part.count('- [x]'), part.count('- [ ]')
    pc.append(round(100 * done / (done + todo)))
line = ' | '.join(f'Phase {i + (P != "OVERHAUL_TODO.md")}: {p}%' for i, p in enumerate(pc)) + f' | **Overall: {round(sum(pc) / len(pc))}%**'
s = re.sub(r'^Phase [01]: \d+%.*$', line, s, count=1, flags=re.M)
open(P, 'w', encoding='utf8', newline='\n').write(s)
print(line)
