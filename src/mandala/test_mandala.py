"""Offline test: strokes go round, keep their petals, fill up kindly, come back after a restart and print."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s))); E = g.tap_label
g.check(); T('Draw a'); n0 = g.commands(); g.stroke([(240, 100), (260, 80), (280, 110)]); assert g.commands() >= n0 + 16; g.check()
E('6'); T('Mirror'); T('Guide'); n0 = g.commands(); g.stroke([(300, 240), (330, 250)]); assert g.commands() in (n0 + 6, n0 + 7), (n0, g.commands())
s = list(g.api.pad().strokes.values()); assert (s[0].n, s[0].m, s[1].n, s[1].m) == (8, True, 6, False)
g.stroke([(300, 300), (479, 460)]); s = list(g.api.pad().strokes.values())[-1]; assert max(abs(v) for v in s.values() if isinstance(v, int)) < 224
T('Undo'); assert len(g.api.pad().strokes) == 2; g.restart(); g.check(); T('Go on'); assert len(g.api.pad().strokes) == 2 and g.api.set().n == 6 and not g.api.set().guides
T('Tools'); g.check(); T('Clear all'); E('Clear'); g.check(); T('Undo'); assert len(g.api.pad().strokes) == 2
E('12'); T('Mirror'); T('Guide')
for k in range(60):
    if any('This mandala is full' in x for x in g.texts()): break
    g.stroke([(240 + (i * 7 + k) % 90, 60 + i * 2 % 150) for i in range(80)]); g.check()
assert 25 < k < 59 and g.commands() < 950, (k, g.commands()); T('Close'); g.check(); T('Print'); g.check(); assert g.commands() < 950
T('A page to'); T('Close'); T('Print'); T('Just as'); T('Close'); assert all('<use' in str(v) for v in g.L.globals().files.values()) and len(list(g.L.globals().files)) == 2
T('Done'); g.check(); T('+ New'); g.stroke([(240, 100), (260, 80)]); T('Done'); assert '1 / 2' in g.check(); g.key('down'); assert '2 / 2' in g.check()
T('Go on'); T('More'); T('Delete'); E('Delete'); assert len(g.api.all()) == 1; g.check()
assert not list(g.L.globals().bad_names)
print('mandala: all checks pass')
