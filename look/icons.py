"""Draw the apps' icons (96 x 96, one bit): a light tile, white shapes with a thick black outline.
Most are drawn as white shapes on a black tile and turned light by light(); the ones that begin with i.paper() are
drawn light by hand.   python look/icons.py [app ...]      (pip install cairocffi pillow numpy scipy)"""
import math, os
import cairocffi as C
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as N
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))



def disc(r): y, x = np.ogrid[-r:r + 1, -r:r + 1]; return x * x + y * y <= r * r
def light(im):
    """white shapes on black (384 x 384) become white shapes with an outline on white; thin white lines become black ones"""
    a = np.array(im) > 127; n = 384
    m = Image.new('L', (n, n), 0); ImageDraw.Draw(m).rounded_rectangle((4, 4, n - 5, n - 5), 80, 255); tile = np.array(m) > 0
    w, k = a & tile, ~a & tile
    lab, _ = N.label(k); bg = np.isin(lab, list(set(np.unique(lab[N.binary_dilation(~tile, iterations=3) & k])) - {0}))      # the black that reaches the edge is only the tile
    thin = w & ~(N.binary_dilation(N.binary_opening(w, disc(16)), disc(9)) & w)
    tl, _ = N.label(thin); keep = np.zeros_like(w)
    for t, q in enumerate(N.find_objects(tl), 1):
        on = tl[q] == t
        ring = N.binary_dilation(np.pad(on, 3), iterations=3)[3:-3, 3:-3] & ~on
        if (bg[q] & ring).sum() > .45 * max(1, ring.sum()):
            if on.sum() >= 400: keep[q] |= on
            else: w[q] &= ~on; bg[q] |= on                         # a crumb left over from a corner
    shape = w & ~keep; d = N.distance_transform_edt(~shape)
    return Image.fromarray((~((k & ~bg) | (bg & (d > 0) & (d <= 14)) | keep) * 255).astype('u1'))
def rim(im, w=9): im = im.copy(); ImageDraw.Draw(im).rounded_rectangle((5, 5, 378, 378), 80, None, 0, w); return im
def page_icon(g):
    """the same icon for the page on GitHub, 256 x 256: warm paper and dark ink, clear corners"""
    n = 1024; g = np.asarray(g.resize((n, n), Image.LANCZOS)).astype(float)[..., None] / 255
    m = Image.new('L', (n, n), 0); ImageDraw.Draw(m).rounded_rectangle((12, 12, n - 13, n - 13), 214, 255)
    c = np.array((38, 34, 40.)) * (1 - g) + np.array((255, 250, 238.)) * g
    return Image.fromarray(np.dstack([c, np.asarray(m)]).astype('u1'), 'RGBA').resize((256, 256), Image.LANCZOS)


class I:
    def __init__(s):
        s.sf = C.ImageSurface(C.FORMAT_ARGB32, 384, 384); c = s.c = C.Context(s.sf); c.scale(4, 4)
        c.set_source_rgb(1, 1, 1); c.paint(); c.set_line_cap(C.LINE_CAP_ROUND); c.set_line_join(C.LINE_JOIN_ROUND)
        s.box(1, 1, 94, 94, 20, 0); s.hand = False
    def paper(s): s.hand = True; s.box(0, 0, 96, 96, 0, 1)            # a white sheet: from here on it is drawn as it will look
    def out(s, fn, *a, lw=3.8, fill=1): fn(*a, v=fill); fn(*a, v=0, lw=lw)            # a shape with its outline
    def path(s, d, v=0, lw=3.8):                         # M, C, Z as in SVG, numbers only
        c = s.c; c.new_path()
        for k in d:
            if len(k) == 2: c.move_to(*k) if not c.has_current_point() else c.line_to(*k)
            else: c.curve_to(*k)
        if lw is None: c.close_path()
        s._do(v, lw)
    def _do(s, v, lw=None):
        s.c.set_source_rgb(v, v, v)
        if lw: s.c.set_line_width(lw); s.c.stroke()
        else: s.c.fill()
    def box(s, x, y, w, h, r=0, v=1, lw=None):
        c = s.c; r = max(r, .01); c.new_path()
        for cx, cy, a in ((x + w - r, y + r, -90), (x + w - r, y + h - r, 0), (x + r, y + h - r, 90), (x + r, y + r, 180)): c.arc(cx, cy, r, math.radians(a), math.radians(a + 90))
        c.close_path(); s._do(v, lw)
    def poly(s, pts, v=1, lw=None, close=True):
        s.c.new_path(); s.c.move_to(*pts[0]); [s.c.line_to(*p) for p in pts[1:]]
        if close: s.c.close_path()
        s._do(v, lw)
    def line(s, pts, v=0, lw=4): s.poly(pts, v, lw, False)
    def el(s, x, y, rx, ry=None, v=1, lw=None):
        ry = ry or rx; c = s.c; c.new_path(); c.save(); c.translate(x, y); c.scale(rx, ry); c.arc(0, 0, 1, 0, 2 * math.pi); c.restore(); s._do(v, lw)
    def text(s, t, x, y, px, v=0, face='DejaVu Sans', bold=True):
        c = s.c; c.select_font_face(face, C.FONT_SLANT_NORMAL, C.FONT_WEIGHT_BOLD if bold else C.FONT_WEIGHT_NORMAL); c.set_font_size(px)
        xb, yb, w, h, _, _ = c.text_extents(t); c.set_source_rgb(v, v, v); c.move_to(x - w / 2 - xb, y - h / 2 - yb); c.show_text(t)
    def turned(s, a, x, y, fn): s.c.save(); s.c.translate(x, y); s.c.rotate(math.radians(a)); fn(); s.c.restore()
    def book(s, x, y, w, h):                             # an open book, its spine at (x, y)
        for k in (-1, 1): s.poly([(x, y), (x + k * w * .45, y - h * .16), (x + k * w, y), (x + k * w, y + h), (x + k * w * .45, y + h * .84), (x, y + h)])
        s.line([(x, y + 2), (x, y + h)], 0, 3)
    def save(s, name):
        im = Image.frombuffer('RGBA', (384, 384), bytes(s.sf.get_data()), 'raw', 'BGRA', 0, 1).convert('L'); im = rim(im if s.hand else light(im))
        page_icon(im).save(f'{ROOT}/docs/icons/{name}.png', optimize=True)
        im.resize((96, 96), Image.LANCZOS).point(lambda v: 255 if v > 127 else 0).convert('1').save(f'{ROOT}/src/{name}/icon.png')


def anki(i):
    i.turned(14, 56, 46, lambda: i.box(-23, -31, 46, 62, 7)); i.turned(-7, 40, 50, lambda: (i.box(-28, -35, 56, 70, 9, 0), i.box(-24, -31, 48, 62, 7), i.text('?', 0, 0, 44)))
def calendar(i):
    i.box(17, 22, 62, 58, 8); i.box(17, 36, 62, 4, 0, 0)
    for x in (32, 64): i.box(x - 6, 12, 12, 20, 6, 0); i.box(x - 3, 15, 6, 15, 3)
    i.text('31', 48, 60, 28)
def dict_(i):
    i.box(21, 13, 56, 70, 7); i.box(29, 13, 4, 70, 0, 0); i.text('Aa', 55, 40, 27); i.box(41, 58, 28, 5, 2, 0)
def hlreview(i):
    i.box(14, 17, 68, 62, 9)
    for x in (33, 57):
        i.el(x, 38, 8.5, v=0); i.poly([(x - 8.5, 38), (x + 7, 25), (x + 3, 21), (x - 6, 28)], 0)
    i.box(24, 56, 48, 5, 2, 0); i.box(24, 66, 32, 5, 2, 0)
def inkhome(i):
    i.poly([(48, 11), (87, 45), (76, 45), (76, 82), (20, 82), (20, 45), (9, 45)]); i.poly([(48, 11), (87, 45), (76, 45), (76, 82), (20, 82), (20, 45), (9, 45)], 1, 3)
    for k in (-1, 1): i.poly([(48, 52), (48 + k * 10, 49), (48 + k * 19, 52), (48 + k * 19, 70), (48 + k * 10, 67), (48, 70)], 0)
    i.line([(48, 53), (48, 71)], 1, 2.5)
def litclock(i):
    i.book(48, 56, 34, 24); i.el(48, 33, 25, v=0); i.el(48, 33, 21); i.line([(48, 20), (48, 34), (57, 39)], 0, 5)
def mylibrary(i):
    i.box(12, 73, 72, 7, 2); i.box(16, 22, 13, 49, 2); i.box(31, 30, 11, 41, 2); i.box(44, 18, 13, 53, 2)
    i.turned(-15, 66, 71, lambda: i.box(0, -46, 12, 46, 2))
    i.box(19, 31, 7, 4, 0, 0); i.box(47, 28, 7, 4, 0, 0); i.box(47, 35, 7, 4, 0, 0)
def notebook(i):
    i.box(25, 13, 54, 70, 7)
    for y in (24, 38, 52, 66): i.box(15, y, 20, 7, 3.5, 0); i.box(17, y + 1.5, 16, 4, 2)
    for y, w in ((30, 28), (43, 28), (56, 18)): i.box(42, y, w, 5, 2, 0)
def notes(i):
    i.c.new_path(); i.c.move_to(16, 66); i.c.curve_to(26, 40, 36, 44, 32, 60); i.c.curve_to(28, 80, 44, 78, 48, 70); i._do(1, 7)
    i.turned(40, 60, 42, lambda: (i.box(-9, -34, 18, 46, 3), i.poly([(-9, 15), (9, 15), (0, 33)]), i.box(-9, -24, 18, 4, 0, 0)))
def tbr(i):
    for x, y, w in ((14, 65, 66), (20, 48, 60), (13, 31, 62)): i.box(x, y, w, 14, 4); i.box(x + 8, y + 5, 14, 4, 1, 0)
    i.box(47, 10, 20, 26, 0, 0); i.poly([(50, 12), (64, 12), (64, 38), (57, 32), (50, 38)])
def timekeeper(i):                                       # a stopwatch
    i.paper(); i.out(i.box, 41, 9, 14, 8, 2); i.box(45, 16, 6, 9, 0, 0); i.line([(74, 22), (80, 28)], 0, 7); i.out(i.el, 48, 53, 30, lw=5)
    i.poly([(48, 53), (48, 31), (59, 34), (67, 43), (70, 53)], 0); i.el(48, 53, 4, v=0)
    for x, y in ((48, 77), (24, 53)): i.el(x, y, 2.4, v=0)
def wikipedia(i):                                        # an encyclopedia: a globe on an open book
    i.book(48, 62, 36, 20); i.el(48, 38, 31, v=0); i.el(48, 38, 27)
    i.line([(48, 11), (48, 65)], 0, 3); i.line([(21, 38), (75, 38)], 0, 3)
    c = i.c
    for rx in (13.5,): c.new_path(); c.save(); c.translate(48, 38); c.scale(rx, 27); c.arc(0, 0, 1, 0, 2 * math.pi); c.restore(); i._do(0, 3)
    for y, dx in ((25, 22), (51, 22)): c.new_path(); c.move_to(48 - dx, y); c.curve_to(40, y + (4 if y < 38 else -4), 56, y + (4 if y < 38 else -4), 48 + dx, y); i._do(0, 3)
def wordclock(i):
    i.box(13, 13, 70, 70, 9); i.box(18, 37, 60, 22, 4, 0); i.text('TEN', 48, 48, 20, 1); i.text('IT IS', 48, 26, 15); i.text("O'CLOCK", 48, 70, 11.5)

def comicmaker(i):                                       # two panels and somebody shouting
    i.box(13, 13, 42, 33, 4); i.box(59, 13, 24, 33, 4); i.box(13, 50, 70, 33, 4)
    i.el(34, 27, 13, 9, 0); i.poly([(28, 32), (24, 42), (37, 34)], 0); i.line([(71, 21), (71, 32)], 0, 5); i.el(71, 39, 2.8, v=0)
    i.el(48, 65, 12, v=0); i.el(43.5, 62, 2.2); i.el(52.5, 62, 2.2); i.el(48, 70, 3.4, 3)
def sketchprompts(i):                                    # a pencil and what it drew
    i.turned(45, 56, 40, lambda: (i.box(-9, -30, 18, 12, 4), i.box(-9, -15, 18, 34), i.poly([(-9, 22), (9, 22), (0, 38)]), i.poly([(-3.4, 32), (3.4, 32), (0, 38)], 0)))
    i.line([(18, 80), (32, 74), (44, 82), (58, 74), (72, 82), (80, 76)], 1, 5)
def patternreader(i):                                    # a ball of yarn on two needles
    for k in (-1, 1): i.line([(48 - k * 32, 82), (48 + k * 30, 18)], 1, 5); i.el(48 + k * 30, 17, 5.5)
    i.el(48, 54, 29, v=0); i.el(48, 54, 26)
    for d in (-11, 0, 11): i.turned(-35, 48, 54, lambda: i.line([(-23 + abs(d) * .35, d - 3), (0, d + 3), (23 - abs(d) * .35, d - 3)], 0, 3.4))
def songbook(i):                                         # two notes over an open book
    i.book(48, 60, 34, 22); i.line([(38, 44), (38, 18), (62, 13), (62, 39)], 1, 5); i.poly([(38, 17), (62, 12), (62, 21), (38, 26)])
    i.el(32, 45, 8.5, 6.5); i.el(56, 40, 8.5, 6.5)
def phrasebook(i):                                       # two people talking
    i.box(12, 15, 50, 34, 10); i.poly([(22, 44), (20, 60), (38, 46)]); i.box(32, 40, 54, 40, 12, 0); i.box(35, 43, 48, 33, 10); i.poly([(62, 72), (74, 86), (76, 70)])
    i.text('?', 28, 32, 26); i.text('!', 59, 59, 27)
def plantdiary(i):
    i.poly([(29, 58), (67, 58), (62, 83), (34, 83)]); i.box(25, 53, 46, 10, 2); i.line([(27, 64.5), (69, 64.5)], 0, 2.5); i.line([(48, 54), (48, 34)], 1, 4.5)
    for a, x, y, r in ((-48, 32, 35, 19), (48, 64, 35, 19), (0, 48, 24, 16)): i.turned(a, x, y, lambda: (i.el(0, 0, 9.5, r, 0), i.el(0, 0, 8, r - 2), i.line([(0, r - 5), (0, -r + 9)], 0, 2.4)))
def pantry(i):                                           # two jars on a shelf
    for x, w in ((16, 28), (52, 28)): i.box(x + 3, 21, w - 6, 9, 2.5); i.box(x, 33, w, 37, 6)
    i.box(20, 43, 20, 15, 2, 0); i.el(60, 45, 4, v=0); i.el(71, 48, 4, v=0); i.el(63, 57, 4, v=0); i.el(73, 60, 4, v=0); i.box(11, 74, 74, 7, 2)
def guestbook(i):
    i.book(46, 36, 34, 40); i.line([(20, 57), (25, 50), (28, 60), (33, 52), (38, 58)], 0, 3.4)
    i.turned(38, 68, 34, lambda: (i.box(-8, -26, 16, 50, 4, 0), i.poly([(-8, 22), (8, 22), (0, 40)], 0), i.box(-5, -23, 10, 40, 3), i.poly([(-5, 20), (5, 20), (0, 33)])))
def housemanual(i):                                      # a house with a question in it
    i.poly([(48, 12), (86, 46), (75, 46), (75, 82), (21, 82), (21, 46), (10, 46)]); i.poly([(48, 12), (86, 46), (75, 46), (75, 82), (21, 82), (21, 46), (10, 46)], 1, 3); i.text('?', 48, 56, 42)
def letterdesk(i):                                       # a sealed envelope
    i.box(11, 23, 74, 51, 6); i.line([(13, 27), (48, 54), (83, 27)], 0, 4); i.el(48, 54, 14, v=0); i.el(48, 54, 11)
    i.poly([(48, 61.5), (40.5, 53), (41, 49), (45, 48), (48, 51), (51, 48), (55, 49), (55.5, 53)], 0)


if __name__ == '__main__':
    import glob, runpy, sys                              # the newer apps' icons: one file each, python look/icons.py [app ...]
    more = {os.path.basename(f)[:-3]: f for f in sorted(glob.glob(f'{ROOT}/look/icon_parts/*.py'))}
    for name, f in more.items():
        if not sys.argv[1:] or name in sys.argv[1:]: i = I(); runpy.run_path(f)['draw'](i); i.save(name)
    for name, fn in dict(anki=anki, calendar=calendar, dict=dict_, hlreview=hlreview, inkhome=inkhome, litclock=litclock, mylibrary=mylibrary, notebook=notebook,
                         notes=notes, tbr=tbr, timekeeper=timekeeper, wikipedia=wikipedia, wordclock=wordclock,
                         comicmaker=comicmaker, sketchprompts=sketchprompts, patternreader=patternreader, songbook=songbook, phrasebook=phrasebook, plantdiary=plantdiary,
                         pantry=pantry, guestbook=guestbook, housemanual=housemanual, letterdesk=letterdesk).items():
        if not sys.argv[1:] or name in sys.argv[1:]: i = I(); fn(i); i.save(name)
