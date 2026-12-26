"""Offline test: every edge of a box runs to its vanishing point, points move, the budget, print, restart."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s))); g.check()
P = lambda p: (p[1], p[2])
def off(p, q, v):                                              # how far the line p q passes from the point v
    dx, dy = q[0] - p[0], q[1] - p[1]; return abs((v[0] - p[0]) * dy - (v[1] - p[1]) * dx) / max(1e-9, (dx * dx + dy * dy) ** .5)
def right(i=1):
    faces, hidden, _ = g.api.shape(i); k = g.api.sk(); v = [(k.ax, k.hy)] + ([(k.bx, k.hy)] if k.kind > 1 else []) + ([(k.cx, k.cy)] if k.kind == 3 else [])
    e = [(P(f[j]), P(f[j % 4 + 1])) for f in faces.values() for j in range(1, 5)] + [(P(h[1]), P(h[2])) for h in hidden.values()]
    assert len(e) >= 9
    for p, q in e:
        ok = any(off(p, q, x) < 1e-3 for x in v) or (k.kind < 3 and abs(p[0] - q[0]) < 1e-6) or (k.kind == 1 and abs(p[1] - q[1]) < 1e-6); assert ok, (k.kind, p, q)
for n, name in ((1, 'One'), (2, 'Two'), (3, 'Three')):
    T('+ A new'); g.check(); T(name); g.check(); T('Boxes'); g.check()
    for a, b in (((280, 300), (380, 400)), ((250, 400), (250, 300)), ((200, 60), (240, 110))): g.stroke([a, ((a[0] + b[0]) // 2, (a[1] + b[1]) // 2), b])
    k = len(g.api.boxes()); assert k >= 2, k
    for i in range(1, k + 1): right(i)
    T('Remove'); g.check(); h = [x for x in g.api.shape(len(g.api.boxes()))[2].values()][0]; x, y = 12 + int(h[2]), 10 + int(h[3])
    g.stroke([(x, y), (x - 10, y), (x - 25, y - 4)]); right(len(g.api.boxes())); T('See through'); g.check(); T('Points'); g.check()
    if n > 1: ax = g.api.sk().ax; T('Left'); T('<'); assert g.api.sk().ax < ax
    T('Horizon'); T('Down'); right(1); hy = g.api.sk().hy; g.stroke([(300, 10 + int(hy)), (300, 60 + int(hy)), (300, 90 + int(hy))]); assert g.api.sk().hy == hy + 80; right(1)
    for _ in range(3): T('Lines'); g.check()
    if n == 3:
        T('Third'); [T('Up') for _ in range(25)]; assert g.api.sk().cy < 0; right(1); g.check(); [T('Down') for _ in range(25)]; assert g.api.sk().cy > 440
    T('1 point'); g.check(); T('3 points'); g.check(); T('%d point' % n)
    T('Draw'); g.stroke([(50, 50), (90, 90), (150, 60)]); T('Hide the grid'); g.check(); g.key('back'); g.check()
T('Sketch 2'); assert g.api.sk().kind == 2 and not g.api.sk().grid; right(1)
for what in ('With the', 'Without the', 'Only the'): T('Print'); T(what); T('Close')
f = {str(k): str(g.file(str(k))).count('<line') for k in g.L.globals().files}; a, b, c = (next(v for k, v in f.items() if k.endswith(e)) for e in ('2.html', 'without grid.html', 'empty grid.html')); assert a > b > 8 and a > c > 20, f
s = str(g.store['d2.txt']); g.restart(); T('Sketch 2'); T('Boxes'); assert str(g.store['d2.txt']) == s
for i in range(30): g.stroke([(30 + i * 13, 420), (30 + i * 13, 400), (30 + i * 13, 380)]) if len(g.api.boxes()) < 24 else None; g.check()
g.key('back'); T('Sketch 2'); T('More'); T('Same grid'); assert len(g.api.boxes()) == 0; T('More'); T('Delete'); g.tap_label('Delete'); g.restart(); assert '3 sketches' in g.check()
print('perspective: all checks pass')
