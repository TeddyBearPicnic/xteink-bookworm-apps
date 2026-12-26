"""Offline test: cuts, ink back, undo and redo, a stamp, a full block, both printed sheets, restart."""
import os, sys, re, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s))); n = lambda: len(g.api.cuts())
g.check(); T('+ A new'); T('Tall'); g.check()                 # 340 x 510, its corner at 70, 12
g.stroke([(100, 100), (110, 100), (130, 101), (160, 100), (200, 100)]); assert n() == 1 and len(g.api.cuts()[1]) <= 6
T('Wide'); g.stroke([(100, 200), (150, 220), (200, 260)]); T('Ink back'); g.stroke([(150, 90), (150, 120)]); assert g.api.cuts()[3].w == 114
T('Undo'); T('Undo'); assert n() == 1; T('Redo'); assert n() == 2; T('Stamps'); g.check(); T('leaf'); g.tap(300, 300); assert n() == 8; T('Undo'); assert n() == 2; g.restart()
T('Block 1'); assert n() == 2; g.check(); T('See the print'); g.check(); T('Save the finished'); T('Close'); T('The block'); g.check(); T('Save the transfer'); T('Close')
f = {str(k): str(g.file(str(k))) for k in g.L.globals().files}
a = next(v for k, v in f.items() if 'transfer' in k); b = next(v for k, v in f.items() if 'print.html' in k)
assert 'M30 88' in b and 'M310 88' in a, re.findall('M[^"]*', a)[:3]          # mirrored: 340 - 30
g.key('back'); T('More'); T('Work on white'); g.check(); g.restart(); g.check(); T('Block 1'); random.seed(1)
while not g.api.full():
    x, y = random.randint(80, 380), random.randint(20, 480); g.stroke([(x, y), (x + 9, y + 9), (x + 20, y + 5)])
k = n(); g.stroke([(100, 100), (200, 200)]); assert n() == k; g.check(); T('See the print'); g.check(); g.key('back'); g.key('back'); g.check()
g.restart(); g.check(); T('Block 1'); assert n() == k; T('More'); T('Delete this'); g.tap_label('Delete'); g.restart(); assert 'Cut in white, print in black' in g.check()
print('blockprint: all checks pass')
