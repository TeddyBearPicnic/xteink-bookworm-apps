"""Offline test: every crossing has one strand over and one under, and the drawings are the knots they are called:
the ends are joined and the Jones polynomial (from the Kauffman bracket) is compared with the known one."""
import itertools, os, sys
from collections import Counter
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(s if s in g.texts() else next(x for x in g.texts() if x.startswith(s)))


def jones(paths):
    """paths: closed lines of (x, y, 'O'/'U' or None); the bracket, corrected for writhe, up to a factor"""
    cross, segs = {}, []                                 # crossing -> its two passes with directions
    for c, p in enumerate(paths):
        ids = [i for i, q in enumerate(p) if q[2]]
        for n, i in enumerate(ids):
            x, y, w = p[i]; dx, dy = p[(i + 1) % len(p)][0] - p[i - 1][0], p[(i + 1) % len(p)][1] - p[i - 1][1]
            cross.setdefault((round(x, 3), round(y, 3)), {})[w] = ((c, (n - 1) % len(ids)), (c, n), dx, dy)     # arc in, arc out
    pd, writhe = [], 0
    for q in cross.values():
        assert set(q) == {'O', 'U'}, q
        ui, uo, ux, uy = q['U']; oi, oo, ox, oy = q['O']
        s = 1 if ox * uy - oy * ux > 0 else -1; writhe += s
        pd.append((ui, oi, uo, oo) if s > 0 else (ui, oo, uo, oi))
    total = Counter()
    arcs = {a for x in pd for a in x}
    for st in itertools.product((0, 1), repeat=len(pd)):
        up = {a: a for a in arcs}
        def f(a):
            while up[a] != a: a = up[a]
            return a
        for (a, b, c, d), k in zip(pd, st):
            for u, v in (((a, b), (c, d)) if k else ((a, d), (b, c))): up[f(u)] = f(v)
        loops = len({f(a) for a in arcs}); e = len(st) - 2 * sum(st); poly = Counter({e: 1})
        for _ in range(loops - 1):
            nxt = Counter()
            for p, v in poly.items(): nxt[p + 2] -= v; nxt[p - 2] -= v
            poly = nxt
        for p, v in poly.items(): total[p] += v
    sign = -1 if writhe % 2 else 1
    return {p - 3 * writhe: v * sign for p, v in total.items() if v}


def flip(j): return {-p: v for p, v in j.items()}
def times(a, b):
    o = Counter()
    for p, v in a.items():
        for q, w in b.items(): o[p + q] += v * w
    return {p: v for p, v in o.items() if v}


K = {k.id: k for k in g.api.knots.values()}
assert len(K) == 13
W = {}                                                   # for every rope: its points with the crossings put in
for k in K.values():
    d = g.api.solve(k); assert d.bad == 0, k.id
    W[k.id] = []
    for i, c in d.cs.items():
        xy = list(c.c.values()); pts = [(m + 1, xy[2 * m], xy[2 * m + 1], None) for m in range(len(xy) // 2)]
        pts += [(h[1], h[2].x, h[2].y, k.ropes[i].walk[n - 1]) for n, h in d.hits[i].items()]
        W[k.id].append([p[1:] for p in sorted(pts, key=lambda p: p[0])])
def cut(line, keep): return [p if p[2] is None or (round(p[0], 3), round(p[1], 3)) in keep else (p[0], p[1], None) for p in line]
def own(line): c = Counter((round(p[0], 3), round(p[1], 3)) for p in line if p[2]); return {q for q, n in c.items() if n == 2}
def solo(id, i=0): l = W[id][i]; return jones([cut(l, own(l))])
tre = {4: 1, 12: 1, 16: -1}; TRE = (tre, flip(tre)); EIGHT = {8: 1, 4: -1, 0: 1, -4: -1, -8: 1}
assert solo('overhand') in TRE, solo('overhand')
assert solo('eight') == EIGHT, solo('eight')
assert solo('slip') == {0: 1}, solo('slip')              # one pull on the end leaves no knot
a, b = W['reef']; ring = a + b[::-1]                      # the parcel's string: long part, end, end, long part
assert jones([ring]) == times(tre, flip(tre)), 'a granny is the product of two equal ones'
for i in (0, 1): assert solo('fisher', i) in TRE          # each half is an overhand knot,
assert solo('fisher', 0) == solo('fisher', 1)             # and both turn the same way
bow = solo('bowline'); assert len(bow) > 3 and bow != EIGHT and bow not in TRE
a, b = W['sheet']; sheet = jones([a[::-1] + b[::-1]])     # long part of the bend joined to the second rope's end: a bowline
assert sheet == bow, (bow, sheet)
# hitches: the way each crossing goes was worked out by hand and is held here
walk = lambda id: ''.join(p[2] for p in W[id][0] if p[2])
assert (walk('clove'), walk('cow'), walk('round'), walk('taut')) == ('UOOU', 'UOOU', 'UO' * 6, 'UO' * 8)
# the app
g.check(); T('Join two ropes'); g.check(); T('Sheet bend'); t = g.check(); assert any('lifting people' in x for x in t); T('Keep'); g.restart(); T('Favourites'); assert 'Sheet bend' in g.check()
g.key('back'); T('Tie up a parcel'); assert any('carry weight' in x for x in g.check()); g.key('back')
for k in K.values():
    g.L.globals().KK = k; g.L.execute("__TEST.api.U.home(); __TEST.api.U.go('knot', KK)"); g.check(); T('Show me')
    for i in range(1, len(k.steps) + 1): t = g.check(); assert any(x.startswith('Step %d of' % i) for x in t); g.key('down')
g.restart(); T('All knots'); g.check(); T('Overhand knot'); T('Keep'); T('Kept'); g.restart(); assert len(g.api.fav()) == 1
print('knotbook: all checks pass')
