"""Offline test: frames are drawn, traced, copied, moved and deleted, kept, played and printed as cards."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
E = lambda s: g.tap_label(s)
frames = lambda: list(g.api.books()[1].frames.values())
g.check(); g.type('Snail'); T('+ New'); g.stroke([(100, 200), (150, 180), (200, 260)]); g.check()
T('Copy this'); g.stroke([(120, 100), (300, 120)]); t = g.check(); assert 'Frame 2 of 2' in t and len(g.api.pad().strokes) == 2
g.key('up'); assert 'Frame 1 of 2' in g.check() and len(g.api.pad().strokes) == 1
T('Copy this'); g.check(); assert frames() == [1, 3, 2]
g.restart(); g.check(); T('Snail'); g.check(); assert frames() == [1, 3, 2]
E('Later'); assert frames() == [3, 1, 2]; E('Delete'); E('Delete'); assert frames() == [3, 2]; g.check()
for _ in range(30):
    if '(Copy)' in g.texts(): break
    E('Copy'); g.check()
assert len(frames()) == 24; T('Draw frame'); T('Eraser'); g.stroke([(110, 190), (150, 190)]); assert len(g.api.pad().past) == 1
E('Pen')
for k in range(100):                                          # many long lines: the frame says when it is full
    if any('is full' in x for x in g.texts()): T('Close'); break
    y = 50 + k * 3; g.stroke([(20 + i * 20, y + (i % 2) * 30) for i in range(21)])
assert k >= 80; g.check(); T('Copy') if '(Copy this frame, and draw on the copy)' not in g.texts() else None; g.key('down'); g.check(); T('Done'); g.check()
T('Play'); g.key('down'); assert g.api.at() == 2; g.key('up'); g.key('up'); assert g.api.at() == 24; g.check()
T('Turn by'); assert g.L.globals().ticking == 1000; g.L.execute('on_tick(ctx)'); assert g.api.at() == 1; T('Speed'); assert g.L.globals().ticking == 2000
g.key('back'); assert g.L.globals().ticking == 0; T('More'); T('Print')
h = str(next(iter(g.L.globals().files.values()))); assert h.count('<svg') == 3 and '>24</text>' in h
T('Close'); g.restart(); g.check(); T('Snail'); T('More'); T('Delete this'); E('Delete'); assert not list(g.api.books().values()); T('Look at'); g.check()
assert not list(g.L.globals().bad_names)
print('flipbook: all checks pass')
