"""Offline test: amounts, dates, using up and the shopping list."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
g.check()
for x in ('2 lasagne', 'peas'): g.type(x); T('+ Add')
T('lasagne'); g.type('27 Dec'); T('Best before'); g.key('back') if 'Close' in g.texts() else None
assert any('use in 2 days' in x for x in g.check()), g.texts()
T('lasagne'); T('One less'); g.key('back') if 'Close' in g.texts() else None
g.restart(); t = g.check(); assert 'x 2' not in t and 'lasagne' in t, t
T('Use one'); T('Add to shopping'); T('Shopping'); assert any(x == 'peas' for x in g.check())
g.key('back'); [(g.type('%d thing %d' % (i + 1, i)), T('+ Add')) for i in range(30)]; g.check()
print('pantry: all checks pass')
