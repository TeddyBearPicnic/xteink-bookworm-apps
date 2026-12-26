"""Offline test: every letter of every hand draws inside the budget, tracing is kept, words and sheets come out."""
import os, string, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
g.check(); G = g.api.G
for h in G.HANDS.values():
    for c in string.ascii_letters + string.digits + ".,!?'-":
        s, w = G.letter(c, h); assert 1 <= len(s) <= 4 and w > 3, (h.id, c)
        for p in s.values():
            v = list(p.values()); assert len(v) >= 2 and len(v) % 2 == 0
            assert all(-22 < x < w + 34 for x in v[::2]) and all(-42 < y < 102 for y in v[1::2]), (h.id, c, v)
most = 0
for name in ('Round', 'Slanted', 'Tall', 'Broad'):
    T(name)
    for s, n in (('ABC', 26), ('abc', 26), ('123', 10)):
        T(s); g.check(); g.tap(60, 170)
        for three in (False, True):
            if three: T('In a row')
            for _ in range(n): g.check(); most = max(most, g.commands()); g.key('down')
        g.key('back')
    g.key('back')
for w in ('a', 'Winter tea', 'WWWWWWWWWWWWWWWWWW', 'mmmmmmmmmmmmmmmmmm', "Don't, ok?"):
    g.type(w); T('Type a word')
    for _ in range(4):
        g.check(); most = max(most, g.commands()); T('Hand')
    g.key('back')
g.type('Zoë'); T('Type a word'); assert any('left out' in x for x in g.check()); T('Close'); assert g.api.st().word == 'Zo'
g.stroke([(50, 100), (90, 200), (150, 120)]); assert len(g.api.pad().strokes) == 1; g.key('back'); g.restart(); assert g.api.st().what == 'Zo'
g.type('Zo'); T('Type a word'); g.check(); assert len(g.api.pad().strokes) == 1; T('Clear'); assert not len(g.api.pad().strokes); T('Undo'); assert len(g.api.pad().strokes) == 1
for _ in range(4):                                            # a full pad in each hand
    for k in range(80):
        if any('full of ink' in x for x in g.texts()): break
        g.stroke([(40 + k, 80), (90 + k, 200), (150 + k, 100 + k)])
    assert k < 79; T('Close'); g.check(); most = max(most, g.commands()); T('Hand')
for s in ('Print "', 'Capitals', 'Small', 'Numbers'): T('Print'); T(s); T('Close'); g.check()
assert len(list(g.L.globals().files)) == 4 and all('<svg' in str(v) for v in g.L.globals().files.values())
assert most < 950, most
assert not list(g.L.globals().bad_names)
print('lettering: all checks pass, at most', most, 'commands')
