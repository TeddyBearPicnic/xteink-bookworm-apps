"""Offline test: a thing goes in the basket, its parts are bought, it is mended, and breaks again."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
def put(kind, name): g.type(name); T('Put' if any(x.startswith('Put ') for x in g.texts()) else '+ Mend'); T(kind); g.check()
g.check(); put('Shoe', 'Brown boots'); T('What is wrong'); T('A broken lace'); T('Done'); T('What it needs'); T('Laces'); g.type('Cobbler\'s wax'); T('In my own'); g.check(); T('Done')
T('Sketch it'); g.stroke([(60, 120), (200, 300), (300, 200)]); g.key('back'); g.restart()                  # nothing is lost
put('Bag', 'Green bag'); T('What it needs'); g.type('laces'); T('In my own'); T('Done'); T('Back')
T('To buy'); t = g.check(); assert sum(x == 'Laces' or x == 'laces' for x in t) == 1 and any('Green bag, Brown boots' in x for x in t), t   # one line for the same part
T('Laces' if 'Laces' in t else 'laces'); T('Cobbler'); g.restart(); T('To buy'); assert 'You have all of it' in g.check(); T('Back')
T('Brown boots'); assert any('Last time' in x for x in g.texts()) is False; T('Mended'); T('New laces'); g.type('waxed them too'); T('In my own'); T('Mended'); assert any('New laces, waxed them too' in x for x in g.check()); g.restart()
assert '1 thing waiting' in g.texts(); put('Shoe', 'My old brown boot'); t = g.check(); assert any('Last time' in x for x in t) and any('New laces, waxed' in x for x in t); T('Back')
T('Mended'); T('Brown boots'); T('It broke again'); assert any('Last time' in x for x in g.check()); T('Back')
put('Something', 'Kettle'); assert any('Unplug it first' in x for x in g.check()); T('Delete'); T('Take it out')
for k in range(40): put('Dish', 'A very long name for one of the many cups in this house, number %d' % k); T('Back')
g.check(); T('Mended'); g.check(); g.restart(); assert '43 things waiting' in g.check()
print('mendingbasket: all checks pass')
