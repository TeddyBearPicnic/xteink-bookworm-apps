"""Every paper can be found from words in the papers before it, and the case can be solved."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import story, tap, when
import re
g = story(HERE); g.check(); D = [list(d.values()) for d in g.api.D.values()]
known, words, tried = set(), {'ida', 'fenn', 'ida fenn'}, set()
while words - tried:
    w = min(words - tried); tried.add(w)
    for k, i in g.api['try'](w).items():
        if k != 'all' and i not in known:
            known.add(i); t = (D[i - 1][0] + ' ' + D[i - 1][2]).lower(); ws = re.findall(r"[a-z]+", t); words |= {x for x in ws if len(x) > 3} | {a + ' ' + b for a, b in zip(ws, ws[1:])}
assert known == set(range(1, len(D) + 1)), set(range(1, len(D) + 1)) - known
g = story(HERE)
for w in ('Ida Fenn', 'Lisle', 'hell box', 'gannet sound', 'pike', 'skerry'):
    g.type(w); tap(g, 'Search'); g.check()
    for i in range(4):
        if g.api.res()[i + 1]: g.tap(100, 110 + i * 78); assert g.api.screen() == 'doc'; g.check(); tap(g, 'Back')
    tap(g, 'Back')
g.type('zebra'); tap(g, 'Search'); assert any('Nothing under' in x for x in g.check()); tap(g, 'Back'); g.restart(); g.check(); tap(g, 'Papers found so far'); g.check(); tap(g, 'Back')
tap(g, 'I know where'); g.check(); tap(g, 'In London'); tap(g, 'I. Gray'); tap(g, 'Garrow and'); tap(g, 'Hand it in'); assert any('2 of 3' in x for x in g.check()); tap(g, 'Close'); tap(g, 'At the Skerry'); tap(g, 'Hand it in'); g.check(); assert g.api.solved(); print('missingperson: all checks pass')
