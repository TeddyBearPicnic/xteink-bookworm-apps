"""The apps' icons, in the manner of a phone's: one sign in even lines on a clean light tile.
The signs are look/glyphs/<app>.svg (Phosphor Icons, regular weight, MIT: look/glyphs/LICENSE) or drawn below.
Each size is drawn for its size, and the set has one rule: the main shape's outline is 4 dots wide, its details 2 (3 and 2 in the small ones). The signs keep their own
grid (16 of 256 units a line, edges on every 8th), so they are never scaled one by one.
python look/icons.py [app ...]      (pip install cairocffi pillow numpy scipy; rsvg-convert)"""
import glob, io, math, os, re, subprocess, sys
import cairocffi as C
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
N = 1024                                                 # everything is drawn at this size, then made small


def squircle(n, inset, e=5.0):
    """Apple's kind of tile: the sides bend into the corners without a seam (a superellipse)"""
    v = (np.arange(n * 2) + .5) / (n * 2) * 2 - 1; k = 1 - 2 * inset / n; x, y = np.abs(np.meshgrid(v, v)) / k
    m = ((np.minimum(x, 2) ** e + np.minimum(y, 2) ** e) <= 1).astype('u1') * 255
    return np.asarray(Image.fromarray(m).resize((n, n), Image.BOX)).astype(float) / 255


class G:
    """a sheet of 96 x 96 units for the signs drawn here; v: 1 draws, 0 cuts out"""
    def __init__(s):
        s.sf = C.ImageSurface(C.FORMAT_ARGB32, N, N); c = s.c = C.Context(s.sf); c.scale(N / 96, N / 96)
        c.set_line_cap(C.LINE_CAP_ROUND); c.set_line_join(C.LINE_JOIN_ROUND)
    def _do(s, v, lw):
        s.c.set_operator(C.OPERATOR_OVER if v else C.OPERATOR_CLEAR); s.c.set_source_rgb(0, 0, 0)
        if lw: s.c.set_line_width(lw); s.c.stroke()
        else: s.c.fill()
        s.c.set_operator(C.OPERATOR_OVER)
    def box(s, x, y, w, h, r=0, v=1, lw=None):
        c = s.c; r = max(r, .01); c.new_path()
        for cx, cy, a in ((x + w - r, y + r, -90), (x + w - r, y + h - r, 0), (x + r, y + h - r, 90), (x + r, y + r, 180)): c.arc(cx, cy, r, math.radians(a), math.radians(a + 90))
        c.close_path(); s._do(v, lw)
    def el(s, x, y, rx, ry=None, v=1, lw=None):
        c = s.c; c.new_path(); c.save(); c.translate(x, y); c.scale(rx, ry or rx); c.arc(0, 0, 1, 0, 2 * math.pi); c.restore(); s._do(v, lw)
    def path(s, d, v=1, lw=None):                        # points, or six numbers for a curve
        c = s.c; c.new_path(); c.move_to(*d[0])
        for k in d[1:]: c.line_to(*k) if len(k) == 2 else c.curve_to(*k)
        if not lw: c.close_path()
        s._do(v, lw)
    def round(s, pts, r, v=1):                           # a shape with soft corners
        s.path(pts, v); s.path(pts + [pts[0]], v, r)
    def text(s, t, x, y, px, face, v=1):
        c = s.c; c.select_font_face(face, C.FONT_SLANT_NORMAL, C.FONT_WEIGHT_BOLD); c.set_font_size(px)
        xb, yb, w, h, _, _ = c.text_extents(t); c.move_to(x - w / 2 - xb, y - h / 2 - yb); c.text_path(t); s._do(v, None)
    def turned(s, a, x, y, fn): s.c.save(); s.c.translate(x, y); s.c.rotate(math.radians(a)); fn(); s.c.restore()
    def mask(s): return np.frombuffer(bytes(s.sf.get_data()), 'u1').reshape(N, N, 4)[..., 3]


def comicmaker(g):                                       # a shout
    p = []
    for i in range(24): a = math.pi * i / 12; r = 40 if i % 2 == 0 else 29; p.append((48 + r * math.sin(a), 48 - r * math.cos(a)))
    g.round(p, 4); g.path([(48, 30), (48, 50)], 0, 9); g.el(48, 64, 5, v=0)
def draculadays(g):                                      # a bat
    r = [(48, 38), (50, 38), (53, 30), (56, 39), (60, 42), (68, 41, 70, 35, 72, 28), (84, 32, 92, 44, 92, 60), (86, 54, 80, 54, 76, 60), (71, 55, 65, 56, 61, 62), (57, 60, 51, 64, 48, 72)]
    for k in (1, -1): d = [tuple(48 + k * (v - 48) if j % 2 == 0 else v for j, v in enumerate(q)) for q in r]; g.path(d); g.path(d + [d[0]], 1, 1.5)
def quiltplanner(g):                                     # an eight-pointed star block
    g.box(12, 12, 72, 72, 12); q = 15; g.box(48 - q, 48 - q, 2 * q, 2 * q, 0, 0)
    for a in range(0, 360, 90): g.turned(a, 48, 48, lambda: (g.path([(-q, -q + 1), (-q, -2 * q), (0, -q + 1)], 0), g.path([(q, -q + 1), (q, -2 * q), (0, -q + 1)], 0)))
class Pen:
    """for the signs drawn in lines: each shape covers what is behind it, may have shade, and gets a line of the same width"""
    def __init__(s, w): s.l, s.s, s.w = G(), G(), w
    def q(s, v): return round(v / 1.5) * 1.5
    def put(s, fn, shade=False, solid=True):             # fn(sheet, v, lw)
        if solid: fn(s.l, 0, None); fn(s.s, 0, None)
        if shade: fn(s.s, 1, None)
        fn(s.l, 1, s.w)
    def shape(s, d, shade=False, solid=True): d = [tuple(map(s.q, k)) for k in d]; s.put(lambda g, v, lw: g.path(d + [d[0]] * bool(lw), v, lw), shade, solid)
    def line(s, d): s.l.path([tuple(map(s.q, k)) for k in d], 1, s.w)
    def box(s, x, y, w, h, r=3, shade=False): x, y, w, h = map(s.q, (x, y, w, h)); s.put(lambda g, v, lw: g.box(x, y, w, h, r, v, lw), shade)
    def el(s, x, y, rx, ry=None, shade=False): x, y, rx = map(s.q, (x, y, rx)); s.put(lambda g, v, lw: g.el(x, y, rx, ry, v, lw), shade)
    def dot(s, x, y, r): s.l.el(x, y, r)
    def turned(s, a, x, y, fn):
        for g in (s.l, s.s): g.c.save(); g.c.translate(x, y); g.c.rotate(math.radians(a))
        fn()
        for g in (s.l, s.s): g.c.restore()


def pages(p, y, h, shade=True):                          # an open book
    for k in (-1, 1): p.shape([(48, y + 6), (48 + k * 10, y - 1, 48 + k * 26, y - 2, 48 + k * 40, y + 2), (48 + k * 40, y + h), (48 + k * 26, y + h - 4, 48 + k * 10, y + h - 3, 48, y + h + 4)], shade)
def bookworm(p):                                         # a small caterpillar lying on a book
    p.shape([(86, 66), (16, 66), (4, 66, 4, 90, 16, 90), (86, 90)]); p.line([(20, 78), (86, 78)])
    p.el(76, 51, 13); p.el(58, 47, 15); p.el(36, 38, 22)
    for k in (-1, 1): p.line([(36 + k * 5, 17), (36 + k * 6, 10, 36 + k * 8, 5, 36 + k * 12, 3)])
    p.line([(29, 47), (32, 52.5, 40, 52.5, 43, 47)])
def glasses(g, c, lw):                                   # wire frames, much too big for him
    for k in (-1, 1):
        c.el(36 + k * 17.5, 29, 14); g.el(36 + k * 17.5, 29, 14, lw=lw); g.el(36 + k * 12.5, 31, 3.2)
    g.path([(32, 27), (34, 24, 38, 24, 40, 27)], lw=lw)
def cord(g, c, lw): g.path([(72, 51), (72, 70)], lw=lw); g.el(72, 72, 3.9); g.path([(42, 51), (54, 51)], lw=6)      # the lamp's, thin, with a ball
WORN = dict(bookworm=glasses, nightlibrary=cord)                            # drawn last and always thin, over whatever is behind
def wordclock(p):                                        # the words of a clock, one of them lit
    for y, a, b in ((15, 12, 42), (15, 54, 84), (33, 12, 30), (33, 42, 84), (58.5, 75, 84), (84, 12, 48), (84, 60, 84)): p.line([(a, y), (b, y)])
    p.box(9, 46.5, 54, 24, 9); p.line([(21, 58.5), (51, 58.5)])
def foldit(p):                                           # a paper boat
    p.shape([(48, 12), (48, 54), (22, 54)], True); p.shape([(48, 12), (48, 54), (74, 54)]); p.shape([(8, 46), (24, 57), (48, 57), (72, 57), (88, 46), (76, 82), (20, 82)], True)
def lettering(p):                                        # a letter between its guide lines
    for y in (15, 84): p.line([(8, y), (88, y)])
    p.el(43, 52, 19, 21, True); p.line([(64, 31), (64, 64), (64, 72, 70, 74, 76, 71)])
def littlelibraries(p):                                  # a house of books on a post
    p.box(43, 72, 10, 18, 1); p.box(20, 36, 56, 36, 3); p.shape([(48, 10), (86, 37), (10, 37)], True)
    for x, t in ((32, 48), (42, 52), (52, 48)): p.line([(x, 63), (x, t)])
    p.line([(61, 63), (65, 50)])
def stitchchart(p):                                      # a heart on squared cloth
    h = [(48, 84), (22, 64, 10, 50, 10, 34), (10, 12, 38, 8, 48, 28), (58, 8, 86, 12, 86, 34), (86, 50, 74, 64, 48, 84)]
    p.shape(h, True)
    for x, y in ((30, 32), (66, 32), (48, 46), (36, 56), (60, 56), (48, 68)):
        for k in (-1, 1): p.line([(x - 3.6, y - 3.6 * k), (x + 3.6, y + 3.6 * k)])
def sourdough(p):                                        # a round loaf, scored
    p.shape([(8, 62), (8, 38, 28, 24, 48, 24), (68, 24, 88, 38, 88, 62), (88, 74, 80, 76, 72, 76), (24, 76), (16, 76, 8, 74, 8, 62)], True)
    for x in (30, 48, 66): p.line([(x - 6, 60), (x - 3, 50, x + 2, 44, x + 6, 40)])
def storytime(p):                                        # a star over an open book
    pages(p, 54, 30); q = []
    for k in range(10): a = math.pi * k / 5; r = 18 if k % 2 == 0 else 8.5; q.append((48 + r * math.sin(a), 26 - r * math.cos(a)))
    p.shape(q)
def bottle(p):                                           # a letter in a bottle, on the waves
    def b(): p.shape([(-12, -13), (20, -13), (30, -13, 30, 13, 20, 13), (-12, 13), (-20, 13, -20, 6, -28, 6), (-34, 6), (-34, -6), (-28, -6), (-20, -6, -20, -13, -12, -13)]); p.box(-41, -5, 7, 10, 2, True); p.box(-7, -5, 24, 10, 2, True)
    p.turned(-24, 50, 36, b)
    p.line([(8, 78), (17, 68, 26, 88, 35, 78), (44, 68, 53, 88, 62, 78), (71, 68, 80, 88, 89, 78)])
def mylibrary(p):                                        # two books standing, one leaning on them
    p.box(9, 10.5, 15, 75, 3); p.box(33, 28.5, 15, 57, 3)
    for x, y in ((9, 24), (9, 72), (33, 42), (33, 72)): p.line([(x, y), (x + 15, y)])
    def b(): p.box(-7.5, -31.5, 15, 63, 3); p.line([(-7.5, -18), (7.5, -18)]); p.line([(-7.5, 18), (7.5, 18)])
    p.turned(-16, 73.5, 53, b)
def nightlibrary(p):                                     # a lamp, with a cord to pull
    p.shape([(31.5, 12), (64.5, 12), (82.5, 51), (13.5, 51)]); p.line([(48, 51), (48, 84)]); p.line([(31.5, 84), (64.5, 84)])
def sketchprompts(p):                                    # a light bulb on its screw
    p.shape([(36, 64.5), (36, 54, 19.5, 51, 19.5, 34.5), (19.5, 18, 33, 7.5, 48, 7.5), (63, 7.5, 76.5, 18, 76.5, 34.5), (76.5, 51, 60, 54, 60, 64.5)])
    p.line([(37.5, 75), (58.5, 75)]); p.line([(42, 84), (54, 84)]); p.line([(51, 19.5), (58.5, 21, 63, 25.5, 64.5, 33)])
def notebook(p):                                         # a notebook with an empty name plate
    p.box(13.5, 10.5, 69, 75, 6); p.line([(28.5, 10.5), (28.5, 85.5)]); p.box(42, 25.5, 27, 19.5, 2)
def teacupboard(p):                                      # a teapot
    p.line([(24, 46), (4, 40, 4, 74, 26, 70)]); p.shape([(66, 62), (78, 60, 76, 44, 90, 40), (82, 34), (72, 36, 70, 44, 62, 46)])
    p.shape([(20, 56), (20, 42, 30, 36, 45, 36), (60, 36, 70, 42, 70, 56), (70, 70, 62, 80, 56, 82), (34, 82), (28, 80, 20, 70, 20, 56)]); p.line([(25, 46), (65, 46)]); p.el(45, 29, 5.5)
def calendar(p):                                         # a month, as a little grid
    p.box(10, 16, 76, 70, 7)
    p.shape([(10, 36), (10, 23), (10, 19, 13, 16, 17, 16), (79, 16), (83, 16, 86, 19, 86, 23), (86, 36)], True)
    for x in (30, 66): p.line([(x, 8), (x, 22)])
    for x in (35.3, 60.7): p.line([(x, 36), (x, 86)])
    p.line([(10, 61), (86, 61)])
LINES = dict(mylibrary=mylibrary, nightlibrary=nightlibrary, sketchprompts=sketchprompts, notebook=notebook, teacupboard=teacupboard, calendar=calendar, bookworm=bookworm, wordclock=wordclock, foldit=foldit, lettering=lettering, littlelibraries=littlelibraries, stitchchart=stitchchart, sourdough=sourdough, storytime=storytime, bottle=bottle)
OWN = dict(comicmaker=comicmaker, draculadays=draculadays, quiltplanner=quiltplanner)


def sign(app):
    """the sign's lines on its own grid, N x N; never scaled by itself, which would change the width of its lines"""
    if app in LINES: p = Pen(6); LINES[app](p); return p.l.mask() > 127
    if app in OWN:                                       # the edge of a solid sign, as a line
        g = G(); OWN[app](g); m = g.mask() > 127; t = 3 / 96 * N
        return (ndimage.distance_transform_edt(m) <= t) & (ndimage.distance_transform_edt(~m) <= t)
    return np.asarray(Image.open(io.BytesIO(subprocess.run(['rsvg-convert', '-w', str(N), '-h', str(N), f'{ROOT}/look/glyphs/{app}.svg'], capture_output=True, check=True).stdout)))[..., 3] > 127


def weigh(m, thin, worn=None):
    """the theme of the set: the main shape's outline keeps its thick line; what is inside it, and the small things
    beside it, get a line of `thin` parts of it"""
    u = N / 256; w = 16 * u; cut = w * (1 - thin) / 2
    lab, n = ndimage.label(m); full = [ndimage.binary_fill_holes(lab == i + 1) for i in range(n)]; big = max(f.sum() for f in full)
    far = ndimage.distance_transform_edt(m); out = np.zeros_like(m)
    body = np.zeros_like(m)                              # every main shape, filled
    for f in full:
        if f.sum() >= .30 * big: body |= f
    body = ndimage.binary_fill_holes(body); edge = body & (ndimage.distance_transform_edt(body) <= w * 1.04)
    for i, f in enumerate(full):
        c = lab == i + 1; ys, xs = np.where(c)
        if max(np.ptp(ys), np.ptp(xs)) < 27 * u: out |= c                      # a dot stays a dot
        elif f.sum() >= .30 * big: out |= (c & edge) | (c & (far > cut))
        else: out |= c & (far > cut)
    if worn: g, c = G(), G(); worn(g, c, 6 * thin); out = (out & ~(c.mask() > 127)) | (g.mask() > 127)
    return out


def dots(m, n, grid, thin=.56, worn=None):
    """the sign at grid x grid dots, in the middle of n x n"""
    k = 16; im = Image.fromarray(weigh(m, thin, worn).astype('u1') * 255).resize((grid * k, grid * k), Image.BOX)
    a = np.roll(np.asarray(im), (k // 4, k // 4), (0, 1))      # a quarter dot aside: no edge falls in the middle of a dot
    a = np.asarray(Image.fromarray(a).resize((grid, grid), Image.BOX)) > 127
    ys, xs = np.where(a); a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; h, w = a.shape
    out = np.full((n, n), 255, 'u1'); y, x = (n - h) // 2, (n - w) // 2; out[max(y, 0):y + h, max(x, 0):x + w][a[max(-y, 0):, max(-x, 0):][:n, :n]] = 0
    return Image.fromarray(out).convert('1')


def make(app):
    m = sign(app); worn = WORN.get(app)
    # the reader: 88 x 88 dots, which is what its grid shows dot for dot (another size is stretched and gets ragged edges);
    # it draws the tile's corners and rim itself, so there is only the sign
    dots(m, 88, 64, worn=worn).save(f'{ROOT}/src/{app}/icon.png')
    dots(m, 64, 48, .66, worn).save(f'{ROOT}/look/small/{app}-64.png')      # Reading Home's button (it draws the tile)
    dots(m, 40, 46, .68, worn).save(f'{ROOT}/look/small/{app}-40.png')      # the sign alone, by a title
    # the page: the same sign in graphite on white, lit from above
    m = weigh(m, .6, worn); ys, xs = np.where(m); k = round(N * .74); im = Image.fromarray(m.astype('u1') * 255).resize((k, k), Image.LANCZOS); o = Image.new('L', (N, N), 0)
    o.paste(im, (round(N / 2 - (xs.min() + xs.max()) / 2 * .74), round(N / 2 - (ys.min() + ys.max()) / 2 * .74)))
    tile = squircle(N, 4); line = np.asarray(o).astype(float)[..., None] / 255
    y = np.linspace(0, 1, N)[:, None, None]
    c = np.array((255, 255, 255.)) * (1 - y) + np.array((236, 238, 243.)) * y
    c = c * (1 - line) + (np.array((74, 76, 86.)) * (1 - y) + np.array((34, 35, 42.)) * y) * line
    edge = (tile - squircle(N, 10))[..., None] * .16; c = c * (1 - edge)
    Image.fromarray(np.dstack([c, tile * 255]).astype('u1'), 'RGBA').resize((256, 256), Image.LANCZOS).save(f'{ROOT}/docs/icons/{app}.png', optimize=True)


if __name__ == '__main__':
    for app in sys.argv[1:] or sorted({os.path.basename(f)[:-4] for f in glob.glob(f'{ROOT}/look/glyphs/*.svg')} | set(OWN) | set(LINES)): make(app)
