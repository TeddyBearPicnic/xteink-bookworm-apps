"""Offline test: a pattern from a file keeps its row, its counters and its place."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE, files={'My hat.txt': 'My hat\n\n# Brim\nCO 80 sts\nRow 1: k2, p2\nRow 2: p2, k2\n' + '\n'.join('Row %d: k to end, then turn the work around and look at it for a while' % i for i in range(3, 90))})
T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
if not any('My hat' in x for x in g.check()): T('Add a file'); g.key('back')
T('My hat'); g.check()
for _ in range(6): T('Row done')
a = g.check(); g.restart(); T('My hat'); assert g.check() == a, (a, g.texts())
g.key('back'); T('Garter'); g.check()
print('patternreader: all checks pass')
