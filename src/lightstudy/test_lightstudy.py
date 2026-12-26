"""Offline test: the light against sums done by hand, the budget for many lamps, drawing from memory, print, restart."""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s))); g.check()
see = lambda *a: g.api.see(*a)
SP, CP = math.sin(math.radians(24)), math.cos(math.radians(24))
P = lambda x, y, z: (x, y * SP + z * CP)                       # where a point of the scene is seen
for lx, ly in ((-.6, .3), (.7, .7), (0, .5), (.4, -.8), (-.9, -.1)):
    L = g.api.lamp(lx, ly); assert abs(sum(v * v for v in L) - 1) < 1e-6
    # the ball's edge between light and shade is where the surface is square to the lamp
    for k in range(400):
        a, b = k * .37, math.acos(1 - 2 * ((k + .5) / 400)); n = (math.sin(b) * math.cos(a), math.sin(b) * math.sin(a), math.cos(b))
        if -n[1] * CP + n[2] * SP < .1: continue               # not on the side we see
        d = sum(p * q for p, q in zip(n, L))
        if abs(d) < .03: continue
        c, got = see('ball', lx, ly, *P(104 * n[0], 104 * n[1], 104 + 104 * n[2])); assert (c in (1, 2)) == (d > 0), (n, d, c); assert abs(got - d) < 1e-6
    # the shadow of the cone's tip falls where the line from the lamp through the tip meets the table
    t = 212 / L[2]; x, y = -L[0] * t, -L[1] * t
    if math.hypot(x, y) > 110:
        m = math.hypot(x, y)
        for f, want in (((m - 8) / m, 5), ((m + 8) / m, 0)):
            q = P(x * f, y * f, 0); c = see('cone', lx, ly, *q)[0]
            if q[1] <= 128 and y * f < 0: assert c == want, (lx, ly, f, c)
worst = 0
for s in ('Ball', 'Box', 'Cylinder', 'Cone', 'Head'):
    T(s)
    for k in range(12):
        a, r = k * math.pi / 6, 86 if k % 3 else 40
        g.stroke([(112, 606), (120, 600), (int(112 + r * math.cos(a)), int(606 + r * math.sin(a)))]); g.check(); T('Labels'); g.check(); worst = max(worst, g.commands()); T('Labels')
assert worst < 700, worst
T('Draw it'); T('Compare'); T('Close'); g.stroke([(100, 200), (200, 300), (300, 200)]); g.stroke([(100, 400), (300, 400)]); T('Outline to'); g.check(); T('Undo'); g.key('back'); g.restart()
light = g.api.light(); T('My drawings'); g.check(); T('Head, 25'); g.check(); T('On top'); g.check(); T('Draw on'); g.stroke([(100, 430), (300, 430)]); T('Compare'); T('More'); T('Print both')
h = str(g.file([str(k) for k in g.L.globals().files][0])); assert h.count('<svg') == 1 and 'From memory, 25 Dec 2026' in h and 'polyline' in h; T('Close')
T('More'); T('Delete this'); g.tap_label('Delete'); T('Print'); assert len(list(g.L.globals().files)) == 2; T('Close'); g.restart(); assert g.api.light() == light and not [k for k in g.store if str(k).startswith('s1')]
print('lightstudy: all checks pass, at most', worst, 'draw commands')
