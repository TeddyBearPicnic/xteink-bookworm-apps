"""The apps' icons, in the manner of a phone's: one solid, simple sign in the middle of a clean light tile.
The signs are look/glyphs/<app>.svg (Phosphor Icons, fill weight, MIT: look/glyphs/LICENSE) or drawn below.
python look/icons.py [app ...]      (pip install cairocffi pillow numpy; rsvg-convert)"""
import glob, io, math, os, subprocess, sys
import cairocffi as C
import numpy as np
from PIL import Image, ImageFilter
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


def bookworm(g):                                         # a smiling worm behind an open book
    g.c.translate(4, 4); g.c.scale(.9, .9)
    g.el(88, 54, 10); g.el(76, 45, 15, v=0); g.el(76, 45, 12); g.el(44, 40, 30, v=0); g.el(44, 40, 24.5, lw=6)
    for k in (-1, 1): g.path([(44 + k * 9, 17), (44 + k * 10, 11, 44 + k * 12, 7, 44 + k * 17, 4)], 1, 4.6); g.el(44 + k * 17.5, 4, 4.6)
    for x in (34, 54): g.el(x, 37, 4.4, 5.6)
    g.path([(35.5, 47), (39.5, 54, 48.5, 54, 52.5, 47)], 1, 4.4)
    def page(k, lw=None): p = [(44 + k * 2, 67), (44 + k * 12, 59, 44 + k * 28, 58, 44 + k * 42, 62), (44 + k * 42, 88), (44 + k * 28, 84, 44 + k * 12, 85, 44 + k * 2, 93)]; g.path(p + [p[0]] * bool(lw), not lw, lw)
    for lw in (9, None): page(-1, lw); page(1, lw)
def comicmaker(g):                                       # a shout
    p = []
    for i in range(24): a = math.pi * i / 12; r = 40 if i % 2 == 0 else 29; p.append((48 + r * math.sin(a), 48 - r * math.cos(a)))
    g.round(p, 4); g.path([(48, 30), (48, 50)], 0, 9); g.el(48, 64, 5, v=0)
def wordclock(g): g.text('IT IS', 48, 28, 28, 'Poppins'); g.box(12, 44, 72, 34, 9); g.text('TEN', 48, 61, 28, 'Poppins', 0)
def foldit(g):                                           # a paper boat
    g.round([(46, 14), (46, 50), (24, 50)], 4); g.round([(53, 14), (53, 50), (75, 50)], 4); g.round([(9, 46), (22, 57), (77, 57), (90, 46), (76, 80), (23, 80)], 5)
def lettering(g): g.text('a', 48, 48, 100, 'DejaVu Serif')
def draculadays(g):                                      # a bat
    r = [(48, 38), (50, 38), (53, 30), (56, 39), (60, 42), (68, 41, 70, 35, 72, 28), (84, 32, 92, 44, 92, 60), (86, 54, 80, 54, 76, 60), (71, 55, 65, 56, 61, 62), (57, 60, 51, 64, 48, 72)]
    for k in (1, -1): d = [tuple(48 + k * (v - 48) if j % 2 == 0 else v for j, v in enumerate(q)) for q in r]; g.path(d); g.path(d + [d[0]], 1, 1.5)
def littlelibraries(g):                                  # a house of books on a post
    g.round([(48, 12), (82, 36), (14, 36)], 7); g.box(20, 36, 56, 36, 6); g.box(43, 70, 10, 18, 3); g.box(28, 43, 40, 21, 2.5, 0)
    for x, h in ((31, 18), (38, 14), (45, 18), (52, 16)): g.box(x, 64 - h, 5, h, 1)
    g.turned(-16, 60, 64, lambda: g.box(0, -16, 5, 16, 1))
def quiltplanner(g):                                     # an eight-pointed star block
    g.box(12, 12, 72, 72, 12); q = 15; g.box(48 - q, 48 - q, 2 * q, 2 * q, 0, 0)
    for a in range(0, 360, 90): g.turned(a, 48, 48, lambda: (g.path([(-q, -q + 1), (-q, -2 * q), (0, -q + 1)], 0), g.path([(q, -q + 1), (q, -2 * q), (0, -q + 1)], 0)))
def stitchchart(g):                                      # a heart in cross stitch squares
    for y, r in enumerate(('.##.##.', '#######', '#######', '.#####.', '..###..', '...#...')):
        for x, k in enumerate(r):
            if k == '#': g.box(12.5 + x * 10.3, 17 + y * 10.3, 9, 9, 2)
def sourdough(g):                                        # a round loaf, scored
    g.path([(10, 62), (10, 40, 28, 26, 48, 26), (68, 26, 86, 40, 86, 62), (86, 72, 78, 74, 70, 74), (26, 74), (18, 74, 10, 72, 10, 62)])
    for x in (30, 48, 66): g.path([(x - 6, 58), (x - 3, 48, x + 2, 42, x + 6, 38)], 0, 5.5)
def teacupboard(g):                                      # a teapot
    g.el(44, 56, 25, 22); g.box(27, 74, 34, 7, 3); g.path([(66, 60), (76, 58, 76, 42, 86, 38), (82, 34), (70, 38, 68, 44, 64, 48)]); g.path([(22, 48), (4, 44, 6, 72, 24, 66)], 1, 6); g.path([(27, 38), (34, 28, 54, 28, 61, 38)]); g.el(44, 26, 5); g.path([(25, 42), (36, 45, 52, 45, 63, 42)], 0, 3)
def worrybox(g):                                         # a box with a lock
    g.box(12, 24, 72, 18, 7); g.box(16, 46, 64, 34, 6); g.box(38, 34, 20, 26, 6, 0); g.box(41, 37, 14, 20, 4); g.el(48, 44, 2.8, v=0); g.box(46.6, 45, 2.8, 7, 1, 0)
def storytime(g):                                        # a star over an open book
    p = []
    for k in range(10): a = math.pi * k / 5; r = 18 if k % 2 == 0 else 8.5; p.append((48 + r * math.sin(a), 27 - r * math.cos(a)))
    g.round(p, 4)
    for k in (-1, 1): g.path([(48 + k * 2, 56), (48 + k * 12, 48, 48 + k * 28, 47, 48 + k * 40, 51), (48 + k * 40, 82), (48 + k * 28, 78, 48 + k * 12, 79, 48 + k * 2, 87)])
def bottle(g):                                           # a bottle on the waves
    def b(): g.box(-15, -13, 46, 26, 11); g.path([(-8, -12), (-19, -9, -20, -6, -28, -6), (-28, 6), (-20, 6, -19, 9, -8, 12)]); g.box(-41, -6, 10, 12, 3); g.box(-3, -5.5, 22, 11, 3, 0)
    g.turned(-24, 50, 34, b); g.path([(8, 78), (17, 68, 26, 88, 35, 78), (44, 68, 53, 88, 62, 78), (71, 68, 80, 88, 89, 78)], 1, 7)
OWN = dict(sourdough=sourdough, teacupboard=teacupboard, worrybox=worrybox, storytime=storytime, bookworm=bookworm, comicmaker=comicmaker, wordclock=wordclock, lettering=lettering, foldit=foldit, draculadays=draculadays, littlelibraries=littlelibraries, quiltplanner=quiltplanner, stitchchart=stitchchart, bottle=bottle)


def sign(app):
    """the app's sign, centred, all of them looking equally big: wide ones wider, solid ones a little smaller"""
    if app in OWN: g = G(); OWN[app](g); m = g.mask()
    else: m = np.asarray(Image.open(io.BytesIO(subprocess.run(['rsvg-convert', '-w', str(N), '-h', str(N), f'{ROOT}/look/glyphs/{app}.svg'], capture_output=True, check=True).stdout)))[..., 3]
    ys, xs = np.where(m > 127); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    w, h = x1 - x0, y1 - y0; full = (m[y0:y1, x0:x1] > 127).mean()
    side = .64 * N * (1.06 - .16 * full) * (max(w, h) / math.sqrt(w * h)) ** .35; k = min(side, .72 * N) / max(w, h)
    im = Image.fromarray(m[y0:y1, x0:x1]).resize((round(w * k), round(h * k)), Image.LANCZOS)
    out = Image.new('L', (N, N), 0); out.paste(im, ((N - im.width) // 2, (N - im.height) // 2)); return out


def make(app):
    s = sign(app); a = np.asarray(s).astype(float) / 255
    tile = squircle(N, 4)
    # the reader: 88 x 88 dots, which is what its grid shows dot for dot (another size is stretched and gets ragged edges);
    # it draws the tile's corners and rim itself, so there is only the sign
    bw = lambda im, n, t=140: im.resize((n, n), Image.LANCZOS).point(lambda v: 255 if v > t else 0).convert('1')
    bw(Image.fromarray((255 * (1 - a)).astype('u1')), 88).save(f'{ROOT}/src/{app}/icon.png')
    # smaller ones are drawn for their size, not shrunk from the 96: Reading Home's button, and the sign alone by a title
    rim = tile - squircle(N, 4 + N / 48 * 1.6); e = Image.fromarray(np.where(tile > 0, 255 * (1 - a) * (1 - rim), 255).astype('u1'))
    bw(e, 48, 150).save(f'{ROOT}/look/small/{app}-48.png')
    b = s.getbbox(); m = max(b[2] - b[0], b[3] - b[1]) / 2 * 1.06; x, y = (b[0] + b[2]) / 2, (b[1] + b[3]) / 2
    bw(Image.fromarray(255 - np.asarray(s)).transform((N, N), Image.EXTENT, (x - m, y - m, x + m, y + m), Image.BILINEAR, fillcolor=255), 40).save(f'{ROOT}/look/small/{app}-40.png')
    # the page: the same sign in graphite on brushed silver, lit from above
    y = np.linspace(0, 1, N)[:, None, None]
    bg = np.array((255, 255, 255.)) * (1 - y) + np.array((222, 224, 230.)) * y
    ink = np.array((86, 88, 96.)) * (1 - y) + np.array((22, 22, 28.)) * y
    sh = np.asarray(s.filter(ImageFilter.GaussianBlur(16)).transform((N, N), Image.AFFINE, (1, 0, 0, 0, 1, -12))).astype(float)[..., None] / 255 * .22
    c = bg * (1 - sh) + np.array((40, 42, 60.)) * sh; c = c * (1 - a[..., None]) + ink * a[..., None]
    edge = (tile - squircle(N, 10))[..., None] * .16; c = c * (1 - edge)
    Image.fromarray(np.dstack([c, tile * 255]).astype('u1'), 'RGBA').resize((256, 256), Image.LANCZOS).save(f'{ROOT}/docs/icons/{app}.png', optimize=True)


if __name__ == '__main__':
    for app in sys.argv[1:] or sorted({os.path.basename(f)[:-4] for f in glob.glob(f'{ROOT}/look/glyphs/*.svg')} | set(OWN)): make(app)
