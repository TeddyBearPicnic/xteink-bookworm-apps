"""Offline test: the sums against quilts worked out by hand, then a quilt made, changed, kept and printed."""
import base64, os, re, struct, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
C, P = g.api['C'], g.api['P']
def plan(block, inches, cols, rows, border=0, bfab=2, binding=0, plain=0, backing=False, map=(1, 2, 3)):
    n = C.BLOCK[block][3]; u = inches * 8 / n; assert u == int(u)
    return C.plan(g.L.table_from(dict(block=block, u=int(u), cols=cols, rows=rows, border=int(border * 8), bfab=bfab, binding=binding, plain=plain, backing=backing, map=g.L.table_from(map))))
def cuts(p, f): return [(str(c.kind), c.a / 8, c.b / 8, int(c.cut), int(c.strips), c.high / 8) for c in p.fabrics[f].cuts.values()]
def buy(p, f): return p.fabrics[f].len / 8, p.fabrics[f].eighths / 8, p.fabrics[f].metres / 10

# Nine patch, 9 in blocks, 4 x 5, a 4 in border of fabric 2, binding of fabric 1, with a backing.
#   20 blocks. Fabric 1: 5 x 20 = 100 squares of 3 1/2; 12 to a 42 in strip, so 9 strips, 31 1/2 in.
#   Fabric 2: 4 x 20 = 80 squares, 7 strips, 24 1/2 in.
#   Centre 36 x 45; finished 44 x 53. Border strips: 2 x 45 1/2 + 2 x 44 1/2 = 180 in; five strips joined give 5 x 42 - 4 x 1/2 = 208
#   and four give 166 1/2, so five, 4 1/2 in each: 22 1/2 in. Fabric 2 is 47 in: 10.4 eighths of a yard, so 11/8.
#   Binding: 2 x 44 + 2 x 53 + 10 = 204 in; six strips with slanted joins give 252 - 5 x 2 1/2 = 239 1/2, five give 200, so six: 15 in.
#   Fabric 1 is 46 1/2 in: 10.3 eighths, so 11/8 too; in metres 1.181, so 1.2; 47 in is 1.194 m, so 1.2.
#   Backing 52 x 61: two lengths of 52 in side by side cover 83 1/2 in; 104 in, 2.89 yards, so 3; 2.64 m, so 2.7.
p = plan('nine', 9, 4, 5, 4, 2, 1, 0, True)
assert (p.w, p.h) == (44 * 8, 53 * 8)
assert cuts(p, 1) == [('rect', 3.5, 3.5, 100, 9, 3.5), ('binding', 204, 2.5, 6, 6, 2.5)], cuts(p, 1)
assert cuts(p, 2) == [('rect', 3.5, 3.5, 80, 7, 3.5), ('border', 180, 4.5, 5, 5, 4.5)], cuts(p, 2)
assert buy(p, 1) == (46.5, 1.375, 1.2) and buy(p, 2) == (47, 1.375, 1.2) and (p.side, p.top) == (45.5 * 8, 44.5 * 8)
assert (p.backing.panels, p.backing.long / 8, p.backing.eighths / 8, p.backing.metres / 10) == (2, 52, 3, 2.7)
# Hourglass, 8 in, 2 x 2: 8 triangles of each, from squares of 9 1/4 cut in four: 2 squares, one strip, 9 1/4 in, more than 1/4 yard (9 in), so 3/8.
p = plan('hourglass', 8, 2, 2); assert cuts(p, 1) == cuts(p, 2) == [('quarter', 9.25, 9.25, 2, 1, 9.25)] and buy(p, 1) == (9.25, 0.375, 0.3)
# Pinwheel, 8 in, 3 x 3: 36 triangles of each, from 18 squares of 4 7/8; 8 to a strip, 3 strips, 14 5/8 in, 3.25 eighths, so 1/2 yard.
p = plan('pinwheel', 8, 3, 3); assert cuts(p, 1) == [('half', 4.875, 4.875, 18, 3, 4.875)] and buy(p, 1) == (14.625, 0.5, 0.4)
# Flying geese, 8 in, 1 x 1: 8 geese of 2 x 4. Geese: 2 squares of 5 1/4 in four. Sky: 16 triangles, 8 squares of 2 7/8.
p = plan('geese', 8, 1, 1); assert cuts(p, 1) == [('quarter', 5.25, 5.25, 2, 1, 5.25)] and cuts(p, 2) == [('half', 2.875, 2.875, 8, 1, 2.875)]
# Sawtooth star, 8 in, 1 x 1: centre 4 1/2, 8 points from 4 squares of 2 7/8; background 4 corners 2 1/2 and 4 triangles from one 5 1/4.
p = plan('sawtooth', 8, 1, 1); assert cuts(p, 1) == [('rect', 4.5, 4.5, 1, 1, 4.5), ('half', 2.875, 2.875, 4, 1, 2.875)] and cuts(p, 2) == [('quarter', 5.25, 5.25, 1, 1, 5.25), ('rect', 2.5, 2.5, 4, 1, 2.5)]
# Friendship star, 9 in, 1 x 1: centre and 4 triangles (2 squares of 3 7/8); background 4 squares of 3 1/2 and 4 triangles.
p = plan('friend', 9, 1, 1); assert cuts(p, 1) == [('half', 3.875, 3.875, 2, 1, 3.875), ('rect', 3.5, 3.5, 1, 1, 3.5)] and cuts(p, 2) == [('half', 3.875, 3.875, 2, 1, 3.875), ('rect', 3.5, 3.5, 4, 1, 3.5)]
# Churn dash, 9 in, 1 x 1: the bars are 1 1/2 x 3 finished, so 2 x 3 1/2 cut, four of each.
p = plan('churn', 9, 1, 1); assert ('rect', 3.5, 2, 4, 1, 2) in cuts(p, 1) and ('rect', 3.5, 2, 4, 1, 2) in cuts(p, 2) and ('rect', 3.5, 3.5, 1, 1, 3.5) in cuts(p, 2)
# Log cabin, 7 in, 1 x 1: the light logs are 1 2 3 4 5 6 long (cut 1/2 more), the dark ones 2 3 4 5 6 7.
p = plan('log', 7, 1, 1); assert [c[1] for c in cuts(p, 2)] == [6.5, 5.5, 4.5, 3.5, 2.5, 1.5] and [c[1] for c in cuts(p, 3)] == [7.5, 6.5, 5.5, 4.5, 3.5, 2.5] and all(c[2] == 1.5 for c in cuts(p, 2))
# Four patch, 6 in, 5 x 5 with plain squares of fabric 4 between: 13 blocks and 12 squares of 6 1/2; 6 to a strip, 2 strips, 13 in, so 3/8 yard.
p = plan('four', 6, 5, 5, plain=4); assert (p.blocks, p.plain) == (13, 12) and cuts(p, 4) == [('rect', 6.5, 6.5, 12, 2, 6.5)] and buy(p, 4) == (13, 0.375, 0.4) and cuts(p, 1)[0][3] == 26
# Rail fence, 12 in, 3 x 3: 9 bars of 4 1/2 x 12 1/2 of each: 3 to a strip, 13 1/2 in. (Turned round: 9 to a strip, 12 1/2 in, which is less.)
p = plan('rail', 12, 3, 3); assert cuts(p, 1) == [('rect', 12.5, 4.5, 9, 1, 12.5)]
assert str(C.frac(28)) == '3 1/2' and str(C.frac(7)) == '7/8' and str(C.frac(74)) == '9 1/4' and str(C.frac(16)) == '2' and str(C.cm(28)) == '8.9'
# every block's patches cover it exactly
for b in C.BLOCKS.values():
    area = 0
    for s in C.shapes(b[1]).values():
        v = list(s.values())[1:]; q = list(zip(v[::2], v[1::2])); area += abs(sum(q[i - 1][0] * q[i][1] - q[i][0] * q[i - 1][1] for i in range(len(q)))) / 2
    assert area == b[3] ** 2, (b[1], area)
# the pictures are whole PNG files
d = base64.b64decode(str(P.block(C.shapes('ohio'), 3, 45, g.L.table_from([8, 1, 4])))); at, data = 8, b''
while at < len(d):
    n, kind = struct.unpack('>I4s', d[at:at + 8]); body = d[at + 8:at + 8 + n]; assert zlib.crc32(kind + body) == struct.unpack('>I', d[at + 8 + n:at + 12 + n])[0]; data += body if kind == b'IDAT' else b''; at += 12 + n
assert len(zlib.decompress(data)) == 45 * 7
# in use
g.check(); g.type('Sunday'); T('+ New'); g.check(); T('Pinwheel'); t = g.check(); assert any(x.startswith('42 x 51 in') for x in t), t
Q = g.api['quilt']; g.tap(150, 200); assert str(Q().rule) == 'hand' and '1' in str(Q().hand); g.restart(); T('Sunday'); assert str(Q().rule) == 'hand' and str(Q().block) == 'pinwheel'
T('Fabrics'); g.type('Blue check'); T('Name'); g.tap(300, 100); g.check(); T('Back'); T('Layout')
for _ in range(12): T('+')
g.check(); T('Turning'); T('Spinning'); T('Plain'); T('Fabric 3'); T('Binding'); T('Leave'); g.check(); g.tap_label('Back'); T('What'); g.check(); T('Print')
h = str(g.file('Sunday.html')); assert '<svg' in h and ('squares of' in h or 'strips' in h); T('Close'); g.key('down'); g.check(); T('Back')
T('More'); T('Make'); assert any('Sunday copy' in x for x in g.check()); T('More'); g.tap_label('Delete'); g.tap_label('Delete'); assert any('1 quilt' in x for x in g.check())
Q().cols, Q().rows = 10, 12; T('Sunday'); g.check()
assert not list(g.L.globals().bad_names.values()); print('quiltplanner: all checks pass')
