"""Draw the apps' icons (96 x 96, one bit): solid white shapes on a black tile, so that they stay clear at
48 pixels on the home screen.   python look/icons.py      (pip install cairocffi pillow)"""
import math, os
import cairocffi as C
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class I:
    def __init__(s):
        s.sf = C.ImageSurface(C.FORMAT_ARGB32, 384, 384); c = s.c = C.Context(s.sf); c.scale(4, 4)
        c.set_source_rgb(1, 1, 1); c.paint(); c.set_line_cap(C.LINE_CAP_ROUND); c.set_line_join(C.LINE_JOIN_ROUND)
        s.box(1, 1, 94, 94, 20, 0)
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
        im = Image.frombuffer('RGBA', (384, 384), bytes(s.sf.get_data()), 'raw', 'BGRA', 0, 1).convert('L')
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
def timekeeper(i):
    i.box(41, 9, 14, 8, 2); i.box(45, 14, 6, 10, 0); i.line([(74, 24), (79, 29)], 1, 7); i.el(48, 53, 31); i.el(48, 53, 24, v=0); i.poly([(48, 53), (48, 33), (60, 37), (67, 48), (67, 53)]); i.el(48, 53, 4)
def wikipedia(i):                                        # an encyclopedia: a globe on an open book
    i.book(48, 62, 36, 20); i.el(48, 38, 31, v=0); i.el(48, 38, 27)
    i.line([(48, 11), (48, 65)], 0, 3); i.line([(21, 38), (75, 38)], 0, 3)
    c = i.c
    for rx in (13.5,): c.new_path(); c.save(); c.translate(48, 38); c.scale(rx, 27); c.arc(0, 0, 1, 0, 2 * math.pi); c.restore(); i._do(0, 3)
    for y, dx in ((25, 22), (51, 22)): c.new_path(); c.move_to(48 - dx, y); c.curve_to(40, y + (4 if y < 38 else -4), 56, y + (4 if y < 38 else -4), 48 + dx, y); i._do(0, 3)
def wordclock(i):
    i.box(13, 13, 70, 70, 9); i.box(18, 37, 60, 22, 4, 0); i.text('TEN', 48, 48, 20, 1); i.text('IT IS', 48, 26, 15); i.text("O'CLOCK", 48, 70, 11.5)


if __name__ == '__main__':
    for name, fn in dict(anki=anki, calendar=calendar, dict=dict_, hlreview=hlreview, inkhome=inkhome, litclock=litclock, mylibrary=mylibrary, notebook=notebook,
                         notes=notes, tbr=tbr, timekeeper=timekeeper, wikipedia=wikipedia, wordclock=wordclock).items():
        i = I(); fn(i); i.save(name)
