"""Offline test: prompts of three kinds, the timer, the days and the kept list."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
seen = set()
for k in range(40): seen.add(' '.join(g.check())); T('Something else')
assert len(seen) > 30
T('Keep'); T('Look'); g.check(); T('Pose')
for k in range(30): g.check(); T('Something else')
T('5 min'); T('Start'); assert g.L.globals().ticking; g.check(); T('Stop'); g.check()
T('I drew it'); g.key('back'); T('My days'); assert any('1 drawing' in x for x in g.check()); g.key('back'); g.restart()
T('My days'); assert any('1 drawing' in x for x in g.check()); g.key('back'); T('Kept'); g.check()
print('sketchprompts: all checks pass')
