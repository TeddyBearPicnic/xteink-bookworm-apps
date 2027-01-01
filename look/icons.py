"""The apps' icons, in the manner of a phone's: one fine-lined sign with a little shade on a clean light tile.
The signs are look/glyphs/<light|thin|duotone>/<app>.svg (Phosphor Icons, MIT: look/glyphs/LICENSE) or drawn below.
Each size is drawn for its size, so a line is about two dots wide on the reader everywhere.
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
def teacupboard(g):                                      # a teapot
    g.el(44, 56, 25, 22); g.box(27, 74, 34, 7, 3); g.path([(66, 60), (76, 58, 76, 42, 86, 38), (82, 34), (70, 38, 68, 44, 64, 48)]); g.path([(22, 48), (4, 44, 6, 72, 24, 66)], 1, 6); g.path([(27, 38), (34, 28, 54, 28, 61, 38)]); g.el(44, 26, 5); g.path([(25, 42), (36, 45, 52, 45, 63, 42)], 0, 3)
class Pen:
    """for the signs drawn in lines: each shape covers what is behind it, may have shade, and gets a line of the same width"""
    def __init__(s, w): s.l, s.s, s.w = G(), G(), w
    def put(s, fn, shade=False, solid=True):             # fn(sheet, v, lw)
        if solid: fn(s.l, 0, None); fn(s.s, 0, None)
        if shade: fn(s.s, 1, None)
        fn(s.l, 1, s.w)
    def shape(s, d, shade=False, solid=True): s.put(lambda g, v, lw: g.path(d + [d[0]] * bool(lw), v, lw), shade, solid)
    def line(s, d): s.l.path(d, 1, s.w)
    def box(s, x, y, w, h, r=3, shade=False): s.put(lambda g, v, lw: g.box(x, y, w, h, r, v, lw), shade)
    def el(s, x, y, rx, ry=None, shade=False): s.put(lambda g, v, lw: g.el(x, y, rx, ry, v, lw), shade)
    def dot(s, x, y, r): s.l.el(x, y, r)
    def turned(s, a, x, y, fn):
        for g in (s.l, s.s): g.c.save(); g.c.translate(x, y); g.c.rotate(math.radians(a))
        fn()
        for g in (s.l, s.s): g.c.restore()


def pages(p, y, h, shade=True):                          # an open book
    for k in (-1, 1): p.shape([(48, y + 6), (48 + k * 10, y - 1, 48 + k * 26, y - 2, 48 + k * 40, y + 2), (48 + k * 40, y + h), (48 + k * 26, y + h - 4, 48 + k * 10, y + h - 3, 48, y + h + 4)], shade)
def bookworm(p):                                         # a smiling worm behind an open book
    p.el(80, 52, 10, shade=True); p.el(66, 44, 14, shade=True)
    for k in (-1, 1): p.line([(44 + k * 8, 18), (44 + k * 9, 12, 44 + k * 11, 9, 44 + k * 14, 7)]); p.dot(44 + k * 15.5, 6, 3.6)
    p.el(44, 40, 23)
    for x in (36, 52): p.dot(x, 36, p.w * .8)
    p.line([(36, 46), (40, 52, 48, 52, 52, 46)]); pages(p, 60, 26)
def wordclock(p):                                        # the words of a clock, one of them lit
    for y, r in ((20, (30, 34)), (40, (20, 44)), (60, (44, 20)), (80, (26, 38))):
        x = 13
        for w in r: p.line([(x + 2, y), (x + w - 2, y)]); x += w + 7
    p.box(8, 49, 55, 22, 8, True); p.line([(18, 60), (53, 60)])
def foldit(p):                                           # a paper boat
    p.shape([(48, 12), (48, 54), (22, 54)], True); p.shape([(48, 12), (48, 54), (74, 54)]); p.shape([(8, 46), (24, 57), (48, 57), (72, 57), (88, 46), (76, 82), (20, 82)], True)
def lettering(p):                                        # a letter between its guide lines
    for y in (20, 76): p.line([(8, y), (88, y)])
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
LINES = dict(bookworm=bookworm, wordclock=wordclock, foldit=foldit, lettering=lettering, littlelibraries=littlelibraries, stitchchart=stitchchart, sourdough=sourdough, storytime=storytime, bottle=bottle)
OWN = dict(teacupboard=teacupboard, comicmaker=comicmaker, draculadays=draculadays, quiltplanner=quiltplanner)


def svg(app, weight, only_shade=False):
    t = open(f'{ROOT}/look/glyphs/{weight}/{app}.svg', encoding='utf-8').read()
    if only_shade: t = re.sub(r'<path (?![^>]*opacity=)[^>]*/>', '', t).replace('opacity="0.2"', '')
    return np.asarray(Image.open(io.BytesIO(subprocess.run(['rsvg-convert', '-w', str(N), '-h', str(N)], input=t.encode(), capture_output=True, check=True).stdout)))[..., 3] > 127


def sign(app, weight='light', share=.66):
    """two sheets, the lines and the shade inside them; centred, and all of them looking equally big"""
    if app in LINES: p = Pen({'light': 4.7, 'thin': 3.2}[weight]); LINES[app](p); line, shade = p.l.mask() > 127, p.s.mask() > 127
    elif app in OWN:
        g = G(); OWN[app](g); m = g.mask() > 127
        t = {'light': 12, 'thin': 8}[weight] / 256 * N / 2 * 1.05
        far = ndimage.distance_transform_edt(m); near = ndimage.distance_transform_edt(~m)
        line, shade = (far <= t) & (near <= t), m & (far > t)                  # the edge of the solid sign, as a line
    else: line, shade = svg(app, weight), svg(app, 'duotone', True)
    ys, xs = np.where(line); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    w, h = x1 - x0, y1 - y0; side = share * N * (max(w, h) / math.sqrt(w * h)) ** .35; k = min(side, .74 * N) / max(w, h)
    out = []
    for m in (line, shade):
        im = Image.fromarray(m[y0:y1, x0:x1].astype('u1') * 255).resize((round(w * k), round(h * k)), Image.LANCZOS)
        o = Image.new('L', (N, N), 0); o.paste(im, ((N - im.width) // 2, (N - im.height) // 2)); out.append(o)
    return out


def dots(line, shade, n, cut=105):
    """black and white dots: the lines solid, the shade as an even screen of single dots"""
    l = np.asarray(line.resize((n, n), Image.BOX)) > cut; s = np.asarray(shade.resize((n, n), Image.BOX)) > 127
    s &= ~ndimage.binary_dilation(l, iterations=1)       # air between a line and the first dot
    y, x = np.mgrid[:n, :n]; s &= ((x + 2 * (y // 2 % 2)) % 4 == 0) & (y % 2 == 0)
    return Image.fromarray(np.where(l | s, 0, 255).astype('u1')).convert('1')


def make(app):
    # the reader: 88 x 88 dots, which is what its grid shows dot for dot (another size is stretched and gets ragged edges);
    # it draws the tile's corners and rim itself, so there is only the sign
    dots(*sign(app, 'thin'), 88).save(f'{ROOT}/src/{app}/icon.png')
    # Reading Home's button (it draws the tile), and the sign alone by a title
    dots(*sign(app, 'thin', .68), 64).save(f'{ROOT}/look/small/{app}-64.png')
    l, d = sign(app, 'light', .74); b = l.getbbox(); m = max(b[2] - b[0], b[3] - b[1]) / 2 * 1.05; x, y = (b[0] + b[2]) / 2, (b[1] + b[3]) / 2
    at = lambda im: im.transform((N, N), Image.EXTENT, (x - m, y - m, x + m, y + m), Image.BILINEAR)
    dots(at(l), at(d), 40).save(f'{ROOT}/look/small/{app}-40.png')
    # the page: the same sign in graphite on white, lit from above
    tile = squircle(N, 4); line, shade = (np.asarray(im).astype(float)[..., None] / 255 for im in sign(app, 'light'))
    y = np.linspace(0, 1, N)[:, None, None]
    c = np.array((255, 255, 255.)) * (1 - y) + np.array((240, 241, 245.)) * y
    c = c * (1 - shade) + np.array((206, 209, 219.)) * shade; c = c * (1 - line) + np.array((58, 60, 70.)) * line
    edge = (tile - squircle(N, 10))[..., None] * .16; c = c * (1 - edge)
    Image.fromarray(np.dstack([np.broadcast_to(c, (N, N, 3)), tile * 255]).astype('u1'), 'RGBA').resize((256, 256), Image.LANCZOS).save(f'{ROOT}/docs/icons/{app}.png', optimize=True)


if __name__ == '__main__':
    for app in sys.argv[1:] or sorted({os.path.basename(f)[:-4] for f in glob.glob(f'{ROOT}/look/glyphs/light/*.svg')} | set(OWN) | set(LINES)): make(app)
