"""Every book both ways: nothing left unfilled, every page fits, the same again and a new one, names, pictures there and let go."""
import os, re, sys, glob
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
opened = set()
def before(g):
    G = g.L.globals()
    def lines(n):
        opened.add(n); return g.L.table_from(open(f'{HERE}/data/{n}').read().splitlines())
    G.py_lines = lines
    g.L.execute('''most = 0; now_live = 0
    ctx.package = { open_text = function(self, n) local t, i = py_lines(n), 0; return { read_line = function() i = i + 1; return t[i] end, close = function() end } end }
    ctx.base64 = { decode = function(self, s) return s end }
    ctx.image = { decode = function(self, b) now_live = now_live + 1; most = math.max(most, now_live); return { key = b, width = 480, height = 372, release = function() now_live = now_live - 1 end } end }''')
g = App(HERE, before=before); T = lambda s: g.tap_label(s if s in g.texts() else next(x for x in g.texts() if x.startswith(s))); G = g.L.globals()
def read(way):
    out = []
    for p in range(1, 10):
        t = g.check(); assert g.api.page() == p, (g.api.page(), p); s = ' '.join(t); assert not re.search(r'[{}]|nil', s), s; out.append(s)
        if p == 4: g.tap(240, 470 + 110 * way)
        elif p < 9: T('Next') if p % 2 else g.tap(400, 300)
    return out
for i in range(5):
    for way in (0, 1):
        g.check(); T(list(g.api.B.values())[i].about)
        if way == 0: g.type('Bob the Great'); g.tap(240, 530); assert 'Bob the Great' in g.check()
        T('Make up' if way else 'Tell me'); a = read(way); assert 'Bob the Great' in ' '.join(a); assert 'The End' in a[-1]; T('Another story')
    T(list(g.api.B.values())[i].about); T('The same'); same = read(1); assert same[:3] == a[:3] and same[4:] == a[4:], (same, a); T('Another story')
    b = [None]
G.on_leave(G.ctx); g.restart(); assert sum('read' in x for x in g.check()) >= 5; T(list(g.api.B.values())[0].about); T('Make up'); g.key('down'); assert g.api.page() == 2; g.key('up'); g.key('back'); g.check()
assert G.most <= 8, G.most; G.on_leave(G.ctx); assert G.now_live == 0, G.now_live
assert {os.path.basename(f) for f in glob.glob(f'{HERE}/data/*.txt')} == opened, 'a picture nobody sees'
assert len(opened) == 45, len(opened)
print('storytime: all checks pass')
