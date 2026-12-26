"""Offline test: a chart is drawn, mirrored, undone, poured, stitched row by row, kept over a restart and printed."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
C = lambda: g.api['chart'](); rows = lambda: [str(x) for x in C().rows.values()]
R = lambda s: [(int(r[1]), int(r[2])) for r in g.api['runs'](s).values()]
assert R('1111..222...') == [(4, 1), (2, 0), (3, 2)] and R('.....') == []
g.check(); T('+ New'); g.check(); g.type('4 x 200'); T('Another'); assert any('did not get' in x for x in g.check()); T('Close')
g.type('20 x 24', 'Sampler'); T('Another'); g.check()                       # 20 squares of 20 px, from (40, 14)
z = 440 // 22
g.stroke([(41, 15), (45 + 5 * z, 15)]); assert rows()[0] == '1' * 6 + '.' * 14, rows()[0]
T('More'); T('Mirror: off'); T('Close'); g.tap(41, 15 + z); assert rows()[1] == '1' + '.' * 18 + '1'
T('Undo'); assert rows()[1] == '.' * 20
T('More'); T('Copy the left'); assert rows()[0] == '1' * 6 + '.' * 8 + '1' * 6
g.tap(195, 520 + 48); g.check(); T('Pour'); g.tap(41 + 5 * z, 15 + 9 * z); assert rows()[0] == '1' * 6 + '5' * 8 + '1' * 6 and rows()[23] == '5' * 20
T('Undo'); T('Eraser'); g.tap(41, 15); assert rows()[0] == '.' + '1' * 5 + '.' * 8 + '1' * 5 + '.'
g.type('Dark blue'); T('Thread'); T('Stitch it'); t = g.check(); assert 'Row 1 of 24' in t and t.count('5') == 2 and 'of X' in t, t
T('Row done'); assert any('last row' in x for x in g.check()); T('Close'); g.restart()
T('Sampler'); assert str(C().done).startswith('10') and rows()[0].count('1') == 10 and str(C().names[5]) == 'Dark blue'
T('More'); g.type('10 x 10'); T('Change'); T('Cut them'); assert len(rows()) == 10 and len(rows()[0]) == 10; g.check()
T('More'); T('Print'); assert '<svg' in str(g.file('Sampler.html')); T('Close')
# the largest chart with no two squares alike stays inside the draw budget at every zoom
T('Done'); g.type('Full'); T('+ New'); T('60 x 80')
for y in range(80): C().rows[y + 1] = ''.join('.12345678'[(x * 5 + y * 7 + x * y) % 9] for x in range(60))
C().map = None
for k in ('Closer', 'Wider', 'Closer'): g.check(); T(k)
n, every, w, h = g.api['counts'](C()); assert (w, h) == (60, 80) and every == sum(n.values()) == sum(1 for r in rows() for c in r if c != '.')
T('Stitch it'); g.check(); T('Threads'); t = g.check(); assert '5.5 x 7.3 in' in t and '3.3 x 4.4 in' in t, t       # 60 / 11, 80 / 11; 60 / 18, 80 / 18
assert not list(g.L.globals().bad_names.values()); print('stitchchart: all checks pass')
