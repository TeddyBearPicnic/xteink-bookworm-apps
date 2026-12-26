"""Offline test: boxes, visits, books taken and left, the list to bring, restart and limits."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
g.check(); g.type('Corner of the park'); T('+ A box'); g.check(); T('Tree stump'); g.type('By the north gate'); T('Tap to write where'); g.type('Crime novels'); T('Picture books?')
T('I was here'); g.type('A blue atlas'); T('+ Took'); g.type(''); T('+ Took'); t = g.check(); assert 'A blue atlas' in t and 'A book' in t
T('Done'); g.key('back'); T('To bring'); g.type('Garden birds'); T('+ A book'); g.check(); g.restart()
assert any('2 books found, 0 given' == x for x in g.check()); T('Corner'); T('I was here'); T('+ Left'); T('Garden birds'); g.check(); g.key('back'); g.restart()
assert '2 books found, 1 given' in g.check() and 'To bring' in g.check()
assert 'V\t1\t' in str(g.store['boxes.txt']) and 'Tree' not in g.check()
T('Corner'); T('I was here'); T('<'); g.key('back'); assert any('yesterday' in x for x in g.check())
T('I was here')                                         # a second day
for k in range(9): g.type('A very long title of a book that goes on and on and on %d' % k); T('+ Took')
g.check(); g.key('back'); assert '2 visits' in g.check(); g.key('back')
for k in range(9): g.type('Box %d' % k); T('+ A box'); g.key('back'); g.check(); g.key('back')
assert any('1 / 3' in x for x in g.check()); T('Corner'); T('More'); T('Remove this box'); g.tap_label('Remove'); g.restart(); assert '9 boxes so far' in g.check()
print('littlelibraries: all checks pass')
