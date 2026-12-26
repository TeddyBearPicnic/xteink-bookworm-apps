"""Offline test: a sighting is sketched and written down, kept, comes back a year later, and prints."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
def day(y, m, d): g.L.execute('NOW.year, NOW.month, NOW.day = %d, %d, %d' % (y, m, d))
SAFE = 'This app does not say what is safe to eat.'
g.check(); T('+ New'); g.check(); T('Bird'); T('Done'); assert len(g.api.notes()) == 0      # nothing written: nothing kept
day(2025, 4, 11); T('+ New'); T('Bird'); g.stroke([(100, 100), (150, 160), (220, 120)]); g.type('Swallow'); T('Its name'); g.type('The pond'); T('Where'); g.type('Low and fast'); T('A line'); g.check()
g.restart(); t = g.check(); assert 'Swallow' in t and 'The pond' in t                          # kept without Done
day(2026, 4, 14); T('+ New'); T('Bird'); T('Its name'); T('Swallow'); T('Where'); T('The pond'); T('Done')
T('Comes back'); assert 'First seen this year on 14 Apr' in g.check(); T('Swallow'); t = g.check(); assert 'first seen on 11 Apr' in t and 'first seen on 14 Apr' in t
g.key('back'); g.key('back'); T('Places'); assert '2 pages' in g.check(); T('The pond'); g.check(); g.key('back'); g.key('back')
T('+ New'); T('Mushroom'); assert SAFE in g.check(); g.type('W' * 60); T('Its name'); g.type('Ring of nine under the beech. ' * 6); T('A line'); T('When'); g.type('2026-02-31'); T('Another day'); assert any('did not get' in x for x in g.check()); T('Close'); T('Done')
g.tap(100, 150); assert SAFE in g.check(); T('More'); T('Print'); T('Close')
f = g.L.globals().files; assert any('<svg' in str(f[k]) and SAFE in str(f[k]) for k in f)
T('More'); T('Tear it out'); g.tap_label('Tear out'); g.check(); g.restart(); assert len(g.api.notes()) == 2
g.key('back')
for i in range(30): T('+ New'); T('Plant'); g.stroke([(60, 60), (90, 200), (300, 90 + i)]); T('Done')
g.check(); g.key('down'); g.check(); g.restart(); assert len(g.api.notes()) == 32 and not list(g.L.globals().bad_names.values())
print('fieldnotes: all checks pass')
