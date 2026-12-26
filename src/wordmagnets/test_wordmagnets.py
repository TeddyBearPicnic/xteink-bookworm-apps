"""Offline test: words are dragged and tapped onto the door, tidied, kept, read as lines, printed and thrown away."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
board, drawer = lambda: g.api['board'](), lambda: g.api['drawer'](); words = lambda l: [str(t.w) for t in l.values()]
L = lambda *t: [str(x) for x in g.api['lines'](g.L.table_from([g.L.table_from(dict(w=w, x=x, y=y)) for w, x, y in t])).values()]
assert L(('rain', 100, 20), ('the', 10, 30), ('shine', 10, 90), ('-ing', 90, 84), ('knee', 10, 150), ('-s', 80, 150)) == ['the rain', 'shining', 'knees']
n = len({w for s in g.api['sets'].values() for w in s[2].values()}); assert 230 <= n <= 300, n
g.check(); d = words(drawer()); assert len(d) > 8
t = drawer()[1]; g.stroke([(int(t.x) + 6, int(t.y) + 8), (60, 300), (106, 108)]); assert words(board()) == d[:1] and (board()[1].x, board()[1].y) == (100, 100) and len(drawer()) == len(d) - 1
t = drawer()[1]; w = str(t.w); g.tap(int(t.x) + 6, int(t.y) + 8); assert words(board()) == [d[0], w] and board()[2].y == 100       # a tap puts it beside the last one
g.stroke([(105, 105), (250, 300), (300, 640)]); assert words(board()) == [w] and str(drawer()[1].w) == d[0]                        # and off the bottom puts it away
g.restart(); assert words(board()) == [w] and str(drawer()[1].w) == d[0]
for _ in range(80):
    if len(drawer()) == 0: T('Deal')
    g.draw(); t = drawer()[1]; g.stroke([(int(t.x) + 6, int(t.y) + 8), (200, 200), (30 + _ * 37 % 380, 30 + _ * 53 % 470)])
    if any('door is full' in x for x in g.texts()): break
T('Close'); assert len(board()) == 60; g.check(); T('Tidy'); g.check()
assert all(12 <= t.x and t.x + len(str(t.w).strip('-')) * 10 + 22 <= 472 and 8 <= t.y and t.y + 38 <= 548 for t in board().values()), [(str(t.w), t.x, t.y) for t in board().values()]
T('Words'); g.check(); T('Sea'); assert any(w in [str(x) for x in g.api['sets'][4][2].values()] for w in words(drawer()))
T('Words'); T('My own words'); g.check(); g.type('grandma -ment grandma ' + 'x' * 60); T('+ Add'); g.check(); assert 'grandma' in words(drawer()); g.key('back'); g.key('back')
T('Poems'); g.check(); T('Keep'); g.check(); T('As words'); g.check(); T('Print'); assert '<svg' in str(g.file([str(k) for k in g.L.globals().files][0])); T('Close')
T('More'); g.type('Sixty words'); T('Give'); g.key('back'); g.key('back'); T('More'); T('Clear'); T('Clear it'); assert len(board()) == 0; g.check()
g.restart(); T('Poems'); T('Sixty'); T('More'); T('Put it'); assert len(board()) == 60
T('Poems'); T('Sixty'); T('More'); T('Throw it'); T('Throw away'); assert not any('Sixty' in x for x in g.check())
assert not list(g.L.globals().bad_names.values()); print('wordmagnets: all checks pass')
