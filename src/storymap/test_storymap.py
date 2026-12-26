"""Offline test: a map is drawn, stamped and pinned, kept, walked in chapter order, and printed with its key."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(s if s in g.texts() else next(x for x in g.texts() if x.startswith(s)))
def stamp(i, x, y): g.draw(); g.tap(12 + i % 5 * 92 + 40, 600 + i // 5 * 66 + 30); g.tap(x, y)
def pin(x, y, name, ch, line): T('Pin'); g.tap(x, y); g.type(name); T('The place'); g.type(str(ch)); g.tap(290, 390); g.type(line); g.tap(100, 520); g.check()
g.check(); g.type('The marsh road'); T('+ New map'); g.check(); g.stroke([(40, 40), (200, 90), (300, 400)]); stamp(2, 300, 300); stamp(9, 100, 400); assert len(g.api.map().stamps) == 2
g.tap(300, 300); T('Move it'); g.tap(350, 250); g.tap(100, 400); T('Take it away'); assert len(g.api.map().stamps) == 1; T('Done')
pin(200, 200, 'The keep', 7, 'The key fits.'); T('Done'); pin(300, 400, 'Reed Town', 2, 'They missed the boat.'); g.restart()          # kept without Done
T('The marsh road'); assert [p.name for p in g.api.map().pins.values()] == ['Reed Town', 'The keep'] and len(g.api.map().strokes) == 1 and len(g.api.map().stamps) == 1
T('Pin'); g.tap(100, 100); g.key('back'); assert len(g.api.map().pins) == 2                                                            # a pin without words is not kept
g.tap(200, 180); assert 'The key fits.' in g.check(); g.tap(60, 560); assert 'The key fits.' not in g.check()
T('Walk'); g.check(); T('Walk the map'); assert 'They missed the boat.' in g.check(); g.key('down'); assert 'The key fits.' in g.check(); g.key('down'); assert '2 of 2' in g.check(); g.key('back'); g.key('back')
T('More'); T('Print the map'); T('Close'); f = g.L.globals().files; s = [str(f[k]) for k in f]; assert any('1.' in x and 'Reed Town, chapter 2' in x and 'The key fits.' in x for x in s)
T('Draw')
for i in range(110): stamp(i % 10, 40 + i * 37 % 400, 40 + i * 53 % 460); g.key('back') if any('This stamp' in x or 'The map is full' in x for x in g.texts()) else None
g.draw(); g.tap(150, 560)
for i in range(900):
    if any('The map is full' in x for x in g.texts()): break
    g.stroke([(30 + i % 400, 30), (40 + i % 400, 500)])
g.check(); assert 'The map is full' in g.texts(); T('Close'); T('Done'); g.check(); g.key('back'); g.check()
for i in range(4): g.type('Book %d' % i); T('+ New map'); g.key('back'); g.key('back')
g.check(); g.key('down'); g.check(); T('The marsh road'); T('More'); T('Delete'); g.tap_label('Delete'); g.check(); g.restart(); assert len(g.api.books()) == 4 and not list(g.L.globals().bad_names.values())
print('storymap: all checks pass')
