"""Every room can be reached, every door leads somewhere, every way through can end, and all of it fits."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import story, tap, when
g = story(HERE); R = {k: list(v.values()) for k, v in g.api.R.items()}
doors = {k: [list(d.values()) for d in v[2:]] for k, v in R.items()}; seen, todo = set(), ['hall']
while todo:
    k = todo.pop()
    if k in seen: continue
    seen.add(k); [todo.append(d[1]) for d in doors[k]]
assert seen == set(R), set(R) - seen
ends = {k for k in R if not doors[k]}; ok = set(ends)
for _ in R: ok |= {k for k in R if any(d[1] in ok for d in doors[k])}
assert ok == set(R) and len(ends) >= 12, len(ends)
import random; random.seed(1); visited = set()
for _ in range(150):
    g.check(); tap(g, 'Go in' if 'Go in' in g.texts() else 'Go on')
    for _ in range(40):
        t = g.check(); at = g.api.at(); visited.add(at)
        if at in ends: break
        d = random.choice(doors[at]); tap(g, d[0][:30]);
        if g.api.at() == at: tap(g, d[0][:30])
    else: raise SystemExit('lost in the house')
    tap(g, 'Home')
assert visited == set(R), set(R) - visited; assert g.api.found() == len(ends); g.restart(); tap(g, 'Ways out'); g.check(); g.tap(100, 100); g.check(); print('whichdoor: all checks pass,', len(R), 'rooms', len(ends), 'endings')
