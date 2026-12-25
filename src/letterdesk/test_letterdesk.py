"""Offline test: a letter is written, sealed, waits for its day and opens."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
def day(y, m, d): g.L.execute('NOW.year, NOW.month, NOW.day = %d, %d, %d' % (y, m, d))
g.check(); g.type('me'); T('+ Write'); g.type('Hello.\n\n' + 'It snowed and I read all day. ' * 60); T('Write'); T('Save'); g.type('Robin'); T('Sign it'); g.check(); g.restart()
T('To me'); assert any('Hello.' in x for x in g.check()); T('Seal it'); T('In a year'); t = g.check(); assert not any('Hello' in x for x in t) and 'Break the seal' not in t
g.restart(); T('To me'); assert 'Break the seal' not in g.check(); g.key('back')
day(2027, 12, 25); T('To me'); T('Break the seal'); t = g.check(); assert any('Hello.' in x for x in t); T('Print')
assert any('<svg' in str(g.file(str(k))) for k in g.L.globals().files)
print('letterdesk: all checks pass')
