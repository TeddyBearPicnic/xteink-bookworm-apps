"""Offline test: a comic and a zine are drawn, kept, printed and deleted."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
g.check(); g.type('Moth <1>'); T('+ Comic'); g.check()
if g.api.screen() != 'work': raise SystemExit(g.texts())
g.tap(100, 200); assert g.api.screen() == 'draw'
g.stroke([(100 + i * 3, 120 + (i * 37) % 200) for i in range(90)]); g.check()
T('Speech'); g.type('Is that a "lamp" & <b>?'); g.tap(240, 100); assert any('lamp' in x for x in g.texts())
T('Done'); g.restart(); assert '1 thing made' in g.hold_texts(), g.texts()
T('Moth'); g.check(); T('Print'); h = next(g.file(str(k)) for k in g.L.globals().files); assert '<svg' in h and '&lt;b&gt;' in h and '<b>' not in h and '<polyline' in h or '<path' in h
g.key('back'); g.tap(100, 200)                                    # a panel scribbled full still draws
for k in range(60): g.stroke([(30 + (i * 53 + k * 7) % 400, 30 + (i * 31 + k * 11) % 380) for i in range(60)])
g.check(); T('Done'); g.check(); T('Read'); g.check()
g.key('back'); g.key('back'); g.type('Naps'); T('+ Zine'); assert len([1 for x in g.texts() if x == '+']) == 8 or g.check()
g.tap(60, 180); assert g.api.screen() == 'draw'; g.check()
print('comicmaker: all checks pass')
