"""Offline test: dreams are kept, tagged later, counted into stars, looked up by month and printed."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
def day(y, m, d): g.L.execute('NOW.year, NOW.month, NOW.day = %d, %d, %d' % (y, m, d))
def dream(t): g.type(t); T('Write it down'); T('Save'); return g.check()
sky = lambda: {str(s.name): int(s.n) for s in g.L.globals().__TEST.api.sky().values()}
g.check(); T('The sky'); g.check(); T('Back')
g.type(''); T('Write it down'); T('Save'); assert 'Write it down' in g.texts()                             # nothing written, nothing kept
day(2026, 11, 30); dream('The foxes ran over the Bridge. Christmas lights.'); T('Good night'); g.restart()
day(2026, 12, 2); dream("A fox\u2019s house on the bridge, at christmas.\nChildren and \u00c9mile."); T('Add who'); T('Sister'); T('Places next'); g.type('The bridge'); T('Something else'); T('Done'); g.restart()
day(2026, 12, 3); dream('One child was talking to \u00e9mile and my sister.'); T('Good night')
s = sky(); assert s.get('fox', s.get('foxes')) == 2 and s['bridge'] == 2 and s['christmas'] == 2 and s['sister'] == 2 and s['\u00e9mile'] == 2 and s.get('child', s.get('children')) == 2 and 'the' not in s and 'was' not in s, s
for a, b in dict(ladies='lady', boxes='box', glass='glass', houses='house', bus='bus', churches='church', dresses='dress', teeth='tooth').items(): assert g.L.globals().__TEST.api.single(a) == b, a
T('The sky'); g.check(); T('bridge'); t = g.check(); assert 'In 2 dreams' in t; T('Leave it out'); T('Leave it out'); T('Back'); g.restart(); assert 'bridge' not in sky()
T('The sky'); T('Left out: 1'); T('Show bridge'); assert sky()['bridge'] == 2; T('Back')
T('By month'); assert 'December 2026' in g.check(); T('<'); assert 'November 2026' in g.check(); T('30'); assert '30 Nov 2026' in g.check(); g.key('back'); g.key('back')
dream('A long one about waterfalls. ' * 180); T('Add who'); T('Done'); g.check(); T('>'); g.check(); T('Print'); assert any('<svg' in str(g.file(str(k))) for k in g.L.globals().files); T('Close')
T('Delete'); T('Delete'); assert len(g.L.globals().__TEST.api.dreams()) == 3
words = 'lighthouse violin kitchen tiger ladder orange window bicycle garden mirror whale castle pencil umbrella candle river'.split()
for k in range(120): dream(' '.join(words[(k + j) % 16] for j in range(1 + k % 5))); T('Good night')
T('The sky'); g.check(); T('>'); g.check(); g.restart(); g.check(); assert g.L.globals().__TEST.api.sky()[1].n > 10
print('dreamlog: all checks pass')
