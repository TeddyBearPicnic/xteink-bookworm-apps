"""Folds paper with real geometry and writes src/foldit/src/models.lua. Every facet keeps its place on the flat sheet
(mat) and the rigid motion that brings it to where it lies now, so a diagram can only follow from the one before."""
import os
import math, sys
from shapely.geometry import Polygon, LineString
from shapely.ops import unary_union
E = 1e-7
def ap(A, p): a, b, c, d, e, f = A; return (a * p[0] + b * p[1] + e, c * p[0] + d * p[1] + f)
def mul(A, B):                                                   # A after B
    a, b, c, d, e, f = A; g, h, i, j, k, l = B
    return (a * g + b * i, a * h + b * j, c * g + d * i, c * h + d * j, a * k + b * l + e, c * k + d * l + f)
def inv(A): a, b, c, d, e, f = A; D = a * d - b * c; return (d / D, -b / D, -c / D, a / D, (b * f - d * e) / D, (c * e - a * f) / D)
def refl(p, q):
    dx, dy = q[0] - p[0], q[1] - p[1]; l = dx * dx + dy * dy; c, s = (dx * dx - dy * dy) / l, 2 * dx * dy / l
    return (c, s, s, -c, p[0] - c * p[0] - s * p[1], p[1] - s * p[0] + c * p[1])
def side(p, q, r): return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
def clip(poly, p, q, sg):                                        # the part of a convex polygon on one side of a line
    o = []
    for i, a in enumerate(poly):
        b = poly[(i + 1) % len(poly)]; u, v = side(p, q, a) * sg, side(p, q, b) * sg
        if u >= -E: o.append(a)
        if (u > E and v < -E) or (u < -E and v > E): t = u / (u - v); o.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    r = []
    for a in o:
        if not r or math.dist(a, r[-1]) > 1e-6: r.append(a)
    if len(r) > 1 and math.dist(r[0], r[-1]) < 1e-6: r.pop()
    return r if len(r) > 2 and Polygon(r).area > 1e-6 else None
class F:
    def __init__(s, mat, A, tag): s.mat, s.A, s.tag = mat, A, tag
    @property
    def at(s): return [ap(s.A, p) for p in s.mat]
    @property
    def white(s): a, b, c, d, _, _ = s.A; return a * d - b * c > 0
class Paper:
    def __init__(s, id, name, about, sheet, size):
        s.id, s.name, s.about, s.size = id, name, about, size
        s.f = [F(sheet, (1, 0, 0, 1, 0, 0), 'sheet')]; s.area = Polygon(sheet).area; s.creases = []; s.steps = []; s.checks = 0
    def poly(s, f): return Polygon(f.at)
    def look(s):                                                 # bottom to top, without what is fully covered
        out, above = [], None
        for f in reversed(s.f):
            p = s.poly(f)
            if above is None or p.difference(above).area > 1e-5:
                cr = []
                for a, b in s.creases:
                    m = LineString([a, b]).intersection(Polygon(f.mat))
                    if m.length > .02 and all(LineString([f.mat[i], f.mat[(i + 1) % len(f.mat)]]).distance(m.centroid) > 1e-5 for i in range(len(f.mat))): cr.append([ap(f.A, c) for c in m.coords])
                out.append((f.white, f.at, cr))
            above = p if above is None else unary_union([above, p])
        return out[::-1]
    def check(s):
        assert abs(sum(Polygon(f.mat).area for f in s.f) - s.area) < 1e-5, 'paper lost'
        for i, f in enumerate(s.f):                              # paper that is joined on the sheet is still joined
            for g in s.f[i + 1:]:
                assert Polygon(f.mat).intersection(Polygon(g.mat)).area < 1e-6
                for k in range(len(f.mat)):
                    a, b = f.mat[k], f.mat[(k + 1) % len(f.mat)]
                    m = LineString([a, b]).intersection(Polygon(g.mat).buffer(1e-7).exterior.buffer(1e-6))
                    if m.length > 1e-3 and m.geom_type == 'LineString':
                        for c in (m.coords[0], m.coords[-1]):
                            s.checks += 1; assert math.dist(ap(f.A, c), ap(g.A, c)) < 1e-4, (s.id, len(s.steps), 'torn', c)
    def step(s, text, lines=(), arrows=()): s.steps.append(dict(look=s.look(), text=text, lines=list(lines), arrows=list(arrows)))
    def fold(s, p, q, to, pick=None, behind=False):              # `to`: a point on the side that moves
        sg = 1 if side(p, q, to) > 0 else -1; R = refl(p, q); stay, move = [], []
        for i, f in enumerate(s.f):
            if pick and not pick(i, f): stay.append((i, f)); continue
            I = inv(f.A)
            m, k = clip(f.at, p, q, sg), clip(f.at, p, q, -sg)
            if k: stay.append((i, F([ap(I, c) for c in k], f.A, f.tag)))
            if m: move.append((i, F([ap(I, c) for c in m], mul(R, f.A), f.tag)))
        assert move, 'nothing moves'
        for i, f in move:                                        # nothing may lie in the way of what is lifted
            was = Polygon([ap(R, c) for c in f.at])
            for j, g in stay:
                if (j < i) if behind else (j > i): assert was.intersection(s.poly(g)).area < 1e-5, (s.id, len(s.steps), 'blocked')
        mv = [f for _, f in reversed(move)]; st = [f for _, f in stay]
        s.f = mv + st if behind else st + mv
        s.check()
    def crease(s, p, q):
        for f in s.f:
            m = LineString([p, q]).intersection(s.poly(f))
            if m.length > 1e-3: I = inv(f.A); s.creases.append(tuple(ap(I, c) for c in m.coords))
    def turn(s):
        for f in s.f: f.A = mul((-1, 0, 0, 1, 0, 0), f.A)
        s.f.reverse()
    def done(s, text, marks=(), look=None): s.steps.append(dict(look=look or s.look(), text=text, lines=[], arrows=[], marks=list(marks)))
V, M = 'v', 'm'
DIA = [(0, 1), (-1, 0), (0, -1), (1, 0)]
models = []
def diamond(id, name, about): p = Paper(id, name, about, DIA, 'A square'); models.append(p); return p

# ---------------------------------------------------------------- dog
p = diamond('dog', 'Dog', 'Ears that hang, a nose to draw')
p.step('Put the coloured side down, with a corner at the top. Fold the top corner down to the bottom corner.', [((-1, 0), (1, 0), V)], [((0, 1), (0, -1))]); p.fold((-1, 0), (1, 0), (0, 1))
e = ((.4, 0), (.72, -.28)); el = ((-.4, 0), (-.72, -.28)); R = refl(*e)
p.step('Fold the two side corners down at a slant. These are the ears; they may be long or short.', [(*e, V), (*el, V)], [((1, 0), ap(R, (1, 0))), ((-1, 0), (-ap(R, (1, 0))[0], ap(R, (1, 0))[1]))]); p.fold(*e, (1, 0)); p.fold(*el, (-1, 0))
p.step('Fold the bottom corner up a little, both layers together.', [((-.28, -.72), (.28, -.72), V)], [((0, -1), (0, -.44))]); p.fold((-1, -.72), (1, -.72), (0, -1))
p.done('Draw two eyes and a nose. Every dog comes out a little different.', [('dot', .2, -.3, .035), ('dot', -.2, -.3, .035), ('nose', 0, -.5, .07)])
# ---------------------------------------------------------------- cat
p = diamond('cat', 'Cat', 'Two ears and room for whiskers')
p.step('Put the coloured side down, with a corner at the top. Fold the bottom corner up to the top corner.', [((-1, 0), (1, 0), V)], [((0, -1), (0, 1))]); p.fold((-1, 0), (1, 0), (0, -1))
p.step('Fold the top corner down to the middle of the bottom edge, both layers together.', [((-.5, .5), (.5, .5), V)], [((0, 1), (0, 0))]); p.fold((-1, .5), (1, .5), (0, 1))
c = math.tan(math.radians(37.5)); t = .75 / (1 + c); e = ((.25, 0), (.25 + t, c * t)); el = tuple((-x, y) for x, y in e); R = refl(*e); tip = ap(R, (1, 0))
p.step('Fold the two side corners up at a slant, so that their tips stand above the top edge. These are the ears.', [(*e, V), (*el, V)], [((1, 0), tip), ((-1, 0), (-tip[0], tip[1]))]); p.fold(*e, (1, 0)); p.fold(*el, (-1, 0))
p.step('Turn the paper over.', [], [('turn',)]); p.turn()
w = [('line', s * .17, .17 + d, s * .42, .19 + 2.2 * d) for s in (-1, 1) for d in (-.03, .02)]
p.done('Draw the face: eyes, a nose and whiskers.', [('dot', .17, .32, .035), ('dot', -.17, .32, .035), ('nose', 0, .2, .04)] + w)
# ---------------------------------------------------------------- cup
p = diamond('cup', 'Cup', 'It opens, and holds nuts or berries')
p.step('Put the coloured side down, with a corner at the top. Fold the bottom corner up to the top corner.', [((-1, 0), (1, 0), V)], [((0, -1), (0, 1))]); p.fold((-1, 0), (1, 0), (0, -1))
k = math.sqrt(2) - 1; P, Q = (k, 1 - k), (-k, 1 - k); assert abs((1 - k) - (1 + k) * math.tan(math.pi / 8)) < 1e-9
p.step('Bring the upper left edge down onto the bottom edge. Press the fold and open it again. The line ends at a point on the right edge.', [((-1, 0), P, V)], [((-.5, .5), ap(refl((-1, 0), P), (-.5, .5)), 'unfold')]); p.crease((-1, 0), P)
def bis(a, b): m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); return m, (m[0] - (b[1] - a[1]), m[1] + b[0] - a[0])
def across(p, l):                                               # the crease line, only as long as the paper
    a, b = l; d = (b[0] - a[0], b[1] - a[1]); g = LineString([(a[0] - 9 * d[0], a[1] - 9 * d[1]), (a[0] + 9 * d[0], a[1] + 9 * d[1])]).intersection(unary_union([p.poly(f) for f in p.f]).buffer(1e-9)); return g.coords[0], g.coords[-1]
l = bis((-1, 0), P); p.step('Fold the left corner over to that point.', [(*across(p, l), V)], [((-1, 0), P)]); p.fold(*l, (-1, 0))
l = bis((1, 0), Q); p.step('Fold the right corner over to the left edge in the same way. The top of the flap runs level.', [(*across(p, l), V)], [((1, 0), Q)]); p.fold(*l, (1, 0))
top = [max(c[1] for c in f.at) for f in p.f[2:]]; assert all(abs(t - (1 - k)) < 1e-6 for t in top), top
p.step('Two layers stand up at the top. Fold the front one down over the flaps. You can tuck it into the pocket.', [(Q, P, V)], [((0, 1), (0, 1 - 2 * k))]); p.fold(Q, P, (0, 1), lambda i, f: i == 1)
p.step('Fold the last layer down behind, on the same line.', [(Q, P, M)], [((0, 1), (0, 1 - 2 * k), 'behind')]); p.fold(Q, P, (0, 1), lambda i, f: i == 0, True)
p.done('Squeeze the sides a little and the cup opens between its layers.')
# ---------------------------------------------------------------- hat
h = 11 / 8.5 / 2
p = Paper('hat', 'Paper hat', 'From a letter sheet, or a newspaper to wear', [(-.5, h), (-.5, -h), (.5, -h), (.5, h)], 'A whole sheet of letter or A4 paper'); models.append(p)
p.step('Lay the sheet upright. Fold the top edge down to the bottom edge.', [((-.5, 0), (.5, 0), V)], [((0, h), (0, -h))]); p.fold((-1, 0), (1, 0), (0, h))
p.step('Fold it in half sideways, press the fold and open it again. This marks the middle.', [((0, 0), (0, -h), V)], [((.5, -.4), (-.5, -.4), 'unfold')]); p.crease((0, 0), (0, -h))
p.step('Fold both top corners down so that they meet at the middle line.', [((0, 0), (.5, -.5), V), ((0, 0), (-.5, -.5), V)], [((.5, 0), (0, -.5)), ((-.5, 0), (0, -.5))]); p.fold((0, 0), (.5, -.5), (.5, 0)); p.fold((0, 0), (-.5, -.5), (-.5, 0))
def front(p, y):                                                 # the frontmost sheet that reaches below y
    return max(i for i, f in enumerate(p.f) if min(c[1] for c in f.at) < y - 1e-3)
i0 = front(p, -.5); p.step('Two strips stick out at the bottom. Fold only the front one up, over the two corners.', [((-.5, -.5), (.5, -.5), V)], [((0, -h), (0, h - 1))]); p.fold((-1, -.5), (1, -.5), (0, -h), lambda i, f: i == i0)
p.step('Turn the paper over.', [], [('turn',)]); p.turn()
i1 = front(p, -.5); p.step('Fold the other strip up in the same way.', [((-.5, -.5), (.5, -.5), V)], [((0, -h), (0, h - 1))]); p.fold((-1, -.5), (1, -.5), (0, -h), lambda i, f: i == i1)
p.done('Open the hat from below. A double sheet of newspaper makes one that fits a head.')
# ---------------------------------------------------------------- helmet
p = diamond('helmet', 'Samurai helmet', 'The kabuto, with two horns')
p.step('Put the coloured side down, with a corner at the top. Fold the top corner down to the bottom corner.', [((-1, 0), (1, 0), V)], [((0, 1), (0, -1))]); p.fold((-1, 0), (1, 0), (0, 1))
p.step('Fold both side corners down to the bottom corner.', [((0, 0), (.5, -.5), V), ((0, 0), (-.5, -.5), V)], [((1, 0), (0, -1)), ((-1, 0), (0, -1))]); p.fold((0, 0), (.5, -.5), (1, 0)); p.fold((0, 0), (-.5, -.5), (-1, 0))
for f in p.f[2:]: f.tag = 'horn'
p.f[1].tag = 'front'; p.f[0].tag = 'back'
horn = lambda i, f: f.tag == 'horn'
p.step('Fold the two loose points up to the top corner.', [((-.5, -.5), (.5, -.5), V)], [((.1, -.9), (.1, -.1)), ((-.1, -.9), (-.1, -.1))]); p.fold((-1, -.5), (1, -.5), (0, -1), horn)
e = ((0, -.5), (.17, -.17)); el = ((0, -.5), (-.17, -.17)); t = ap(refl(*e), (0, 0))
for f in p.f[2:-4]: f.tag = 'under'                             # only the loose points, not the paper below them
rt = [f for f in p.f if f.tag == 'horn' and min(c[0] for c in f.at) > -E]
for f in rt: f.tag = 'horn r'
p.step('Fold the two points outward at a slant, so that they stick out past the edges. These are the horns.', [(*e, V), (*el, V)], [((0, 0), t), ((0, 0), (-t[0], t[1]))]); p.fold(*e, (0, 0), lambda i, f: f.tag == 'horn r'); p.fold(*el, (0, 0), horn)
p.step('Fold the front layer of the bottom corner up, not quite to its middle.', [((-.38, -.62), (.38, -.62), V)], [((0, -1), (0, -.24))]); p.fold((-1, -.62), (1, -.62), (0, -1), lambda i, f: f.tag == 'front')
p.step('Fold it up once more, on the line where the horns begin. This is the brim.', [((-.5, -.5), (.5, -.5), V)], [((.3, -.62), (.3, -.38))]); p.fold((-1, -.5), (1, -.5), (0, -1), lambda i, f: f.tag == 'front')
p.step('Fold the last corner behind, or tuck it up inside the helmet.', [((-.5, -.5), (.5, -.5), M)], [((0, -1), (0, -.1), 'behind')]); p.fold((-1, -.5), (1, -.5), (0, -1), lambda i, f: f.tag == 'back', True)
p.done('Open it from below. A big square of newspaper makes one to wear.')
# ---------------------------------------------------------------- house
p = Paper('house', 'House', 'Two roofs, and windows to draw', [(-1, 1), (-1, -1), (1, -1), (1, 1)], 'A square'); models.append(p)
p.step('Put the coloured side down. Fold the top edge down to the bottom edge.', [((-1, 0), (1, 0), V)], [((0, 1), (0, -1))]); p.fold((-1, 0), (1, 0), (0, 1))
p.f[0].tag, p.f[1].tag = 'back', 'front'
p.step('Fold it in half sideways, press the fold and open it again. This marks the middle.', [((0, 0), (0, -1), V)], [((1, -.6), (-1, -.6), 'unfold')]); p.crease((0, 0), (0, -1))
p.step('Fold both sides in to the middle line.', [((.5, 0), (.5, -1), V), ((-.5, 0), (-.5, -1), V)], [((1, -.5), (0, -.5)), ((-1, -.5), (0, -.5))]); p.fold((.5, 0), (.5, -1), (1, -.5)); p.fold((-.5, 0), (-.5, -1), (-1, -.5))
def squash(p, s):                                               # open one flap: its top becomes a roof
    top, low = (next(f for f in p.f if f.tag == t and s * sum(c[0] for c in f.at) > 0 and max(s * c[0] for c in f.at) < .5 + E) for t in ('back', 'front'))
    P = (s * .5, 0)
    top.A = mul(refl(P, (s * .5, -1)), top.A); p.f.remove(top); p.f.insert(0, top)
    for f, V_ in ((top, (s, -.5)), (low, (0, -.5))):
        i = p.f.index(f); I = inv(f.A); Q0 = (s if f is top else 0, 0); sg = 1 if side(P, V_, Q0) > 0 else -1
        m, k = clip(f.at, P, V_, sg), clip(f.at, P, V_, -sg)
        p.f[i] = F([ap(I, c) for c in k], f.A, f.tag); p.f.append(F([ap(I, c) for c in m], mul(refl(P, V_), f.A), 'roof'))
    p.check()
p.step('Lift the front layer of the left flap out to the left. Its top corner comes down: press it flat, so that a pointed roof appears.', [((-.5, 0), (0, -.5), V)], [((-.04, -.75), (-1, -.75), 'open'), ((0, 0), (-.5, -.5))]); squash(p, -1)
p.step('Do the same on the right.', [((.5, 0), (0, -.5), V)], [((.04, -.75), (1, -.75), 'open'), ((0, 0), (.5, -.5))]); squash(p, 1)
win = [('box', s * .75 - .1, -.62, .2, .2) for s in (-1, 1)] + [('box', -.12, -.62, .24, .38)]
p.done('Draw a door and windows. Fold the two sides a little to the back and the house stands up.', win)
# ---------------------------------------------------------------- dart
h = 11 / 8.5; y0 = -h / 2; T = (0, h / 2); a1 = math.tan(math.pi / 8); a2 = math.tan(math.pi / 16)
p = Paper('dart', 'Paper dart', 'The plane that everybody knows', [(-.5, -y0), (-.5, y0), (.5, y0), (.5, -y0)], 'A whole sheet of letter or A4 paper'); models.append(p)
p.step('Lay the sheet upright, the coloured side down. Fold it in half the long way, press the fold and open it again.', [(T, (0, y0), V)], [((.5, -.3), (-.5, -.3), 'unfold')]); p.crease(T, (0, y0))
c = T[1] - .5
p.step('Fold both top corners down to the middle line.', [(T, (.5, c), V), (T, (-.5, c), V)], [((.5, T[1]), (0, c)), ((-.5, T[1]), (0, c))]); p.fold(T, (.5, c), (.5, T[1])); p.fold(T, (-.5, c), (-.5, T[1]))
b = T[1] - .5 / a1; assert b > y0
p.step('Fold both slanted edges in to the middle line. The nose gets sharp.', [(T, (.5, b), V), (T, (-.5, b), V)], [((.42, c - .1), ap(refl(T, (.5, b)), (.42, c - .1))), ((-.42, c - .1), ap(refl(T, (-.5, b)), (-.42, c - .1)))]); p.fold(T, (.5, b), (.5, c)); p.fold(T, (-.5, b), (-.5, c))
p.step('Fold the left half away behind the right half.', [(T, (0, y0), M)], [((-.42, -.45), (.42, -.45), 'behind')]); n = len(p.f); p.fold(T, (0, y0), (-1, 0), None, True)
for i, f in enumerate(p.f): f.tag = 'far' if f.white == False and False else f.tag
far = len(p.f) - sum(1 for f in p.f if f.tag == 'near')
half = sum(1 for f in p.f) // 2; w = a2 * h
def wing(p): return [(T, (w, y0), V)]
r = ap(refl(T, (w, y0)), (.5, b))
p.step('Now the front wing: fold it over to the left, so that its slanted edge lies along the folded edge.', wing(p), [((.5, b), r)]); p.fold(T, (w, y0), (.5, b), lambda i, f: i >= half)
p.step('Fold the other wing down behind in the same way.', [(T, (w, y0), M)], [((.5, b), r, 'behind')]); p.fold(T, (w, y0), (.5, b), lambda i, f: i < half, True)
# the open plane: each wing turned by a right angle about its fold
d = (w, -h); L = math.hypot(*d); u = (d[0] / L, d[1] / L); nrm = (-u[1], u[0])
def wing3(q, s): v = (q[0] - T[0], q[1] - T[1]); t = v[0] * u[0] + v[1] * u[1]; z = v[0] * nrm[0] + v[1] * nrm[1]; return (T[1] - (T[1] + t * u[1]), t * u[0], s * z)   # along, up, across
def view(q, yaw=math.radians(33), pitch=math.radians(20)):
    x, y, z = q; x, z = x * math.cos(yaw) - z * math.sin(yaw), x * math.sin(yaw) + z * math.cos(yaw); return (x, y * math.cos(pitch) + z * math.sin(pitch))
rim = [T, (w, y0), (.5, y0), (.5, b)]; body = [T, (0, y0), (w, y0)]
near, farw = ([view(wing3(q, s)) for q in rim] for s in (-1, 1)); bd = [view((T[1] - q[1], q[0], 0)) for q in body]
for s in (1, -1):
    a = [wing3(q, s) for q in rim]
    for i in range(4): assert abs(math.dist(a[i], a[i - 1]) - math.dist(rim[i], rim[i - 1])) < 1e-9; p.checks += 1
p.done('Lift both wings until they are level. Hold the dart below and send it off gently.', [], [(False, farw, []), (False, bd, [], 1), (False, near, [])])
# ---------------------------------------------------------------- fortune teller
p = Paper('fortune', 'Fortune teller', 'Numbers outside, answers inside', [(0, 1), (-1, 0), (0, -1), (1, 0)], 'A square'); models.append(p)
p.step('Put the coloured side down, with a corner at the top. Fold it corner to corner and open it, both ways. The lines cross in the middle.', [((-1, 0), (1, 0), V), ((0, 1), (0, -1), V)], [((.04, -.98), (.04, .98), 'unfold'), ((-.98, .04), (.98, .04), 'unfold')]); p.crease((-1, 0), (1, 0)); p.crease((0, 1), (0, -1))
H = .5; C4 = [((H, H), (-H, H), (0, 1)), ((H, -H), (-H, -H), (0, -1)), ((H, H), (H, -H), (1, 0)), ((-H, H), (-H, -H), (-1, 0))]
p.step('Fold all four corners to the middle.', [(a, b, V) for a, b, _ in C4], [(c, (c[0] * .04, c[1] * .04)) for _, _, c in C4]); [p.fold(*x) for x in C4]
p.step('Turn the paper over.', [], [('turn',)]); p.turn()
D4 = [((H, 0), (0, H), (H, H)), ((H, 0), (0, -H), (H, -H)), ((-H, 0), (0, H), (-H, H)), ((-H, 0), (0, -H), (-H, -H))]
p.step('Fold the four new corners to the middle.', [(a, b, V) for a, b, _ in D4], [(c, (c[0] * .06, c[1] * .06)) for _, _, c in D4]); [p.fold(*x) for x in D4]
g = .25
p.step('Fold it in half edge to edge and open it, first one way, then the other.', [((-g, -g), (g, g), V), ((-g, g), (g, -g), V)], [((.2, -.27), (-.27, .2), 'unfold')]); p.crease((-g, -g), (g, g)); p.crease((-g, g), (g, -g))
p.step('Turn the paper over.', [], [('turn',)]); p.turn()
p.step('Four square pockets lie open in the middle. Slip two thumbs and two fingers under them, and push all four outer corners together.', [], [((.47, 0), (.15, 0)), ((-.47, 0), (-.15, 0)), ((0, .47), (0, .15)), ((0, -.47), (0, -.15))])
# 3D: O the middle, M the middles of the edges, C the outer corners, P the free corners of the pockets; an edge of a pocket is 1
be = math.radians(58); k_, v_ = math.cos(be), math.sqrt(2) * math.sin(be); lo, hi = 0, math.atan2(math.sqrt(2) * math.sin(be), math.cos(be))
f_ = lambda al: math.cos(al) * k_ + math.sin(al) * v_ - 1
for _ in range(80): mid = (lo + hi) / 2; lo, hi = (mid, hi) if f_(mid) < 0 else (lo, mid)
al = (lo + hi) / 2; O = (0, 0, 0); Ms = [(math.cos(al) * math.cos(t), math.cos(al) * math.sin(t), math.sin(al)) for t in (0, math.pi / 2, math.pi, 3 * math.pi / 2)]
Cs = [(math.cos(be) * x, math.cos(be) * y, v_) for x, y in ((1, 1), (-1, 1), (-1, -1), (1, -1))]
sub = lambda a, b: tuple(x - y for x, y in zip(a, b)); dot = lambda a, b: sum(x * y for x, y in zip(a, b)); cr = lambda a, b: (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def mir(o, a, b, c): n = cr(sub(b, a), sub(c, a)); t = 2 * dot(sub(o, a), n) / dot(n, n); return tuple(x - t * y for x, y in zip(o, n))
tris = []
yaw, pit = math.radians(45), math.radians(30)
def proj(q): x, y, z = q; x, y = x * math.cos(yaw) - y * math.sin(yaw), x * math.sin(yaw) + y * math.cos(yaw); return (x, z * math.cos(pit) + y * math.sin(pit)), y * math.cos(pit) - z * math.sin(pit)
for i in range(4):
    a, b, c = Ms[i], Ms[(i + 1) % 4], Cs[i]; P_ = mir(O, a, b, c)
    for x, y, d_ in ((O, a, 1), (a, c, 1), (O, c, math.sqrt(2)), (P_, a, 1), (P_, b, 1), (P_, c, math.sqrt(2)), (c, b, 1)): assert abs(math.dist(x, y) - d_) < 1e-6, (i, math.dist(x, y), d_); p.checks += 1
    tris += [(0, (O, a, c)), (0, (O, b, c)), (1, (P_, a, c)), (2, (P_, b, c))]
tris.sort(key=lambda t: -sum(proj(q)[1] for q in t[1]) / 3)
p.done('Write numbers on the outside and an answer under each flap inside. Open and close it, and let somebody choose.', [], [(False, [proj(q)[0] for q in t], [], k) for k, t in tris])

# ---------------------------------------------------------------- write
def n(v): return str(int(round(v * 1000)))
def pts(l): return '{' + ','.join(n(x) + ',' + n(-y) for x, y in l) + '}'
out = ['-- GENERATED from folded geometry: every shape is the sheet of paper, reflected over its folds.\n-- a step: s = facets from the back to the front { w = white side up, points..., c = older creases, h = hatch },\n-- l = fold lines { kind, points }, a = arrows { kind, points }, m = marks to draw, t = what to do\nreturn {\n']
for m in models:
    out.append(' { id = %r, name = %r, about = %r, paper = %r, steps = {\n' % (m.id, m.name, m.about, m.size))
    for s in m.steps:
        fs = []
        for f in s['look']:
            fs.append('{' + pts(f[1])[1:-1] + (',w=1' if f[0] else '') + (',c={' + ','.join(pts(c) for c in f[2]) + '}' if f[2] else '') + (',h=%d' % f[3] if len(f) > 3 else '') + '}')
        ls = ['{%r,%s}' % (l[2], pts(l[:2])[1:-1]) for l in s['lines']]
        ar = ["{'turn'}" if a[0] == 'turn' else '{%r,%s}' % (a[2] if len(a) > 2 else 'fold', pts(a[:2])[1:-1]) for a in s['arrows']]
        mk = []
        for k in s.get('marks', ()):
            if k[0] == 'line': mk.append("{'line',%s,%s,%s,%s}" % (n(k[1]), n(-k[2]), n(k[3]), n(-k[4])))
            elif k[0] == 'box': mk.append("{'box',%s,%s,%s,%s}" % (n(k[1]), n(-k[2]), n(k[3]), n(k[4])))
            else: mk.append('{%r,%s,%s,%s}' % (k[0], n(k[1]), n(-k[2]), n(k[3])))
        out.append('  { t = %s, s = {%s}%s%s%s },\n' % ('"' + s['text'] + '"', ','.join(fs), ', l = {' + ','.join(ls) + '}' if ls else '', ', a = {' + ','.join(ar) + '}' if ar else '', ', m = {' + ','.join(mk) + '}' if mk else ''))
    out.append(' } },\n')
    print(m.id, len(m.steps) - 1, 'steps', m.checks, 'checks', 'facets', [len(s['look']) for s in m.steps])
out.append('}\n')
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'foldit', 'src', 'models.lua'), 'w').write(''.join(out))
