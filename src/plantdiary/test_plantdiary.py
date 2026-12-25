"""Offline test: watering days are counted, a plant droops when late, notes stay."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
def day(y, m, d): g.L.execute('NOW.year, NOW.month, NOW.day = %d, %d, %d' % (y, m, d))
g.check(); g.type('Basil'); T('+ Add'); g.check(); T('Herb'); g.check()
if g.api.screen() != 'home': g.key('back')
while g.api.screen() != 'home': g.key('back')
T('Water'); day(2027, 1, 3); assert any('late' in x for x in g.check()), g.texts()
T('Basil'); T('Water'); T('New leaf'); g.type('Moved'); T('+ Note'); t = g.check(); assert 'Moved' in t and any('in 3 days' in x for x in t), t
g.restart(); T('Basil'); assert 'Moved' in g.check()
print('plantdiary: all checks pass')
