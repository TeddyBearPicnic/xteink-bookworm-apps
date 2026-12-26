"""Offline test: a tile is drawn over its edge, repeated in every layout, kept, filled up and printed."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
LAYOUTS = ('straight', 'drop', 'brick', 'mirror', 'turn')
# every place of every layout is undone by fold: that is what makes a line meet itself again
for l in LAYOUTS:
    for i in range(-3, 4):
        for j in range(-3, 4):
            a, b, c, d, e, f = g.api.place(l, i, j)
            for x, y in ((10, 20), (300, 77), (181, 359)):
                assert tuple(g.api.fold(l, a * x + b * y + e, c * x + d * y + f)) == (x, y), (l, i, j)
g.check(); T('Draw the first'); g.stroke([(300, 200), (400, 210), (460, 230)]); T('Stamp'); T('heart'); g.tap(200, 200); g.check()
n = len(g.api.pad().strokes); assert n == 2; T('Undo'); assert len(g.api.pad().strokes) == 1
T('Eraser'); g.stroke([(70, 224), (75, 224), (80, 230)]); assert len(g.api.pad().strokes) >= 1 and g.api.pad().past      # the piece that came back in on the left
T('Repeat'); [(T(l), g.check()) for l in ('Half-drop', 'Brick', 'Mirrored', 'Turned')]
T('Print'); T('A sheet, small'); assert any('<use' in str(g.file(str(k))) for k in g.L.globals().files); T('Close')
g.restart(); g.check(); T('Tile 1' if 'Tile 1' in g.texts() else 'Tile'); assert g.api.tiles()[1].layout == 'turn'
# a full square: kept inside the drawing budget on every screen
T('Pen')
for k in range(120):
    if any('is full' in x for x in g.texts()): break
    x, y = 20 + k * 37 % 400, 20 + k * 53 % 380
    g.stroke([(x, y), (x + 9, y + 22), (x + 30, y + 4), (x + 44, y + 50)])
assert k >= 100; g.check(); T('Close'); g.check(); T('Repeat')
for l in ('Straight', 'Half-drop', 'Brick', 'Mirrored', 'Turned'):
    T(l); g.check()
    for _ in range(4): g.key('down'); g.check()
g.key('back'); T('Done'); g.check(); g.restart(); g.check(); T('Tile 1'); assert len(g.api.pad().strokes) >= 100
T('More'); T('Make a copy'); T('More'); T('Delete'); g.tap_label('Delete'); assert len(g.api.tiles()) == 1
assert not list(g.L.globals().bad_names)
print('patterntile: all checks pass')
