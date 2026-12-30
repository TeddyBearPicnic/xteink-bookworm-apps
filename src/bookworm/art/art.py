"""Bookworm 2: the pictures. Drawn once in gray, turned into 1-bit dots (safe on any e-ink mode),
cut into tiles that never overlap, and packed into one file: art.bin + an index for the app."""
import cairocffi as C, math, io, json, struct, sys
import numpy as np
from PIL import Image
SW, SH = 480, 400
BASE = 332                      # the top of the seat
CX = 240
R_OF = {1: 36, 2: 42, 3: 48, 4: 52}
Z = 3                           # drawn three times as large without soft edges, so every line comes out whole and black
_b = np.array([[0, 2], [3, 1]])
for _ in range(2): _b = np.block([[4*_b, 4*_b+2], [4*_b+3, 4*_b+1]])
BAY = _b / 64 + 1/128            # 64 tones, so a shadow can fade
W_, K_ = 1.0, 0.0

class P:
    def __init__(s, w=SW, h=SH, clear=False):
        s.w, s.h = w, h
        s.sf = C.ImageSurface(C.FORMAT_ARGB32, w*Z, h*Z); s.c = C.Context(s.sf); s.c.scale(Z, Z)
        s.c.set_antialias(C.ANTIALIAS_NONE)
        if not clear: s.c.set_source_rgb(1, 1, 1); s.c.paint()
        s.c.set_line_join(C.LINE_JOIN_ROUND); s.c.set_line_cap(C.LINE_CAP_ROUND)
    def fs(s, fill=None, lw=3, ink=0.0):
        c = s.c
        if fill is not None:
            if isinstance(fill, tuple):              # a fade: ('l', x0, y0, x1, y1, g0, g1, ...) or ('r', x, y, r, light x, light y, g0, g1, ...)
                g = C.LinearGradient(*fill[1:5]) if fill[0] == 'l' else C.RadialGradient(fill[4], fill[5], 0, fill[1], fill[2], fill[3])
                t = fill[5:] if fill[0] == 'l' else fill[6:]
                for i, v in enumerate(t): g.add_color_stop_rgb(i/(len(t)-1), v, v, v)
                c.set_source(g)
            else: c.set_source_rgb(fill, fill, fill)
            c.fill_preserve() if lw else c.fill()
        if lw: c.set_line_width(lw); c.set_source_rgb(ink, ink, ink); c.stroke()
    def el(s, x, y, rx, ry, fill=1.0, lw=3, rot=0, a0=0, a1=2*math.pi):
        c = s.c; c.save(); c.translate(x, y); c.rotate(rot); c.scale(rx, ry); c.new_sub_path(); c.arc(0, 0, 1, a0, a1); c.restore(); s.fs(fill, lw)
    def arc(s, x, y, rx, ry, a0, a1, lw=3):
        s.el(x, y, rx, ry, None, lw, 0, math.radians(a0), math.radians(a1))
    def poly(s, pts, fill=1.0, lw=3, close=True):
        s.c.move_to(*pts[0]); [s.c.line_to(*p) for p in pts[1:]]
        if close: s.c.close_path()
        s.fs(fill, lw)
    def rect(s, x, y, w, h, fill=1.0, lw=3, r=0):
        c = s.c
        if r:
            c.new_sub_path(); c.arc(x+w-r, y+r, r, -math.pi/2, 0); c.arc(x+w-r, y+h-r, r, 0, math.pi/2)
            c.arc(x+r, y+h-r, r, math.pi/2, math.pi); c.arc(x+r, y+r, r, math.pi, 1.5*math.pi); c.close_path()
        else: c.rectangle(x, y, w, h)
        s.fs(fill, lw)
    def path(s, d, fill=1.0, lw=3, close=False):
        """d: [(x,y), (x1,y1,x2,y2,x,y), ...] curves"""
        s.c.move_to(*d[0])
        for q in d[1:]: s.c.line_to(*q) if len(q) == 2 else s.c.curve_to(*q)
        if close: s.c.close_path()
        s.fs(fill, lw)
    def smooth(s, pts, fill=None, lw=3, close=False):
        n = len(pts); g = lambda i: pts[i % n] if close else pts[max(0, min(n-1, i))]
        s.c.move_to(*pts[0])
        for i in range(n if close else n-1):
            p0, p1, p2, p3 = g(i-1), g(i), g(i+1), g(i+2)
            s.c.curve_to(p1[0]+(p2[0]-p0[0])/6, p1[1]+(p2[1]-p0[1])/6, p2[0]-(p3[0]-p1[0])/6, p2[1]-(p3[1]-p1[1])/6, *p2)
        if close: s.c.close_path()
        s.fs(fill, lw)
    def tube(s, pts, w, fill, lw=3):
        s.smooth(pts, None, w + 2*lw); s.c.new_path()
        s.smooth_col(pts, w, fill)
    def smooth_col(s, pts, w, col):
        n = len(pts); g = lambda i: pts[max(0, min(n-1, i))]; s.c.move_to(*pts[0])
        for i in range(n-1):
            p0, p1, p2, p3 = g(i-1), g(i), g(i+1), g(i+2)
            s.c.curve_to(p1[0]+(p2[0]-p0[0])/6, p1[1]+(p2[1]-p0[1])/6, p2[0]-(p3[0]-p1[0])/6, p2[1]-(p3[1]-p1[1])/6, *p2)
        s.c.set_line_width(w); s.c.set_source_rgb(col, col, col); s.c.stroke()
    def heart(s, x, y, r, fill=0.0, lw=0):
        s.path([(x, y+r), (x-1.7*r, y-0.2*r, x-0.9*r, y-1.3*r, x, y-0.45*r), (x+0.9*r, y-1.3*r, x+1.7*r, y-0.2*r, x, y+r)], fill, lw, True)
    def star(s, x, y, r, fill=0.0, lw=0, n=5, k=.45):
        s.poly([(x+math.sin(i*math.pi/n)*(r if i%2==0 else r*k), y-math.cos(i*math.pi/n)*(r if i%2==0 else r*k)) for i in range(2*n)], fill, lw)
    def text(s, x, y, t, px, col=0.0, font='Liberation Serif', bold=True):
        s.c.select_font_face(font, C.FONT_SLANT_NORMAL, C.FONT_WEIGHT_BOLD if bold else C.FONT_WEIGHT_NORMAL); s.c.set_font_size(px)
        e = s.c.text_extents(t); s.c.set_source_rgb(col, col, col); s.c.move_to(x - e[2]/2 - e[0], y); s.c.show_text(t); s.c.new_path()
    def gray(s): return s.layer()[0]
    def layer(s):
        """the tones, and where there is anything at all. A pixel is ink when nearly half of it is; if not, it takes the
        tone of the rest, never a mix of the two"""
        s.sf.flush(); a = np.frombuffer(s.sf.get_data(), np.uint8).reshape(s.h*Z, -1, 4)[:, :s.w*Z].astype(float)/255
        cut_ = lambda q: q.reshape(s.h, Z, s.w, Z).transpose(0, 2, 1, 3).reshape(s.h, s.w, Z*Z)
        v, al = cut_(a[:, :, 0]), cut_(a[:, :, 3]) > .5
        ink = (v < .19) & al; t = np.where(ink | ~al, np.nan, v)
        with np.errstate(all='ignore'):
            import warnings; warnings.simplefilter('ignore'); m = np.nanmedian(t, axis=2)
        m = np.where(m > .985, 1, m); n = ink.sum(axis=2)
        return np.where(n >= 4, 0, np.nan_to_num(m, nan=0)), (n >= 4) | (al.sum(axis=2) >= 5)
    def ball(s, x, y, rx, ry, fill, lw=3, shade=.34):
        """a round part of a creature: light from the upper left, dark towards the lower right"""
        r = max(rx, ry); c = s.c; c.save(); c.translate(x, y); c.scale(rx/r, ry/r); c.new_sub_path(); c.arc(0, 0, r, 0, 2*math.pi)
        g = C.RadialGradient(-r*.34, -r*.40, r*.1, -r*.08, -r*.10, r*1.12)
        for o, d in ((0, 0), (.62, 0), (.80, shade*.35), (1, shade)): v = max(.22, min(1, fill+.06*(o == 0))-d); g.add_color_stop_rgb(o, v, v, v)
        c.set_source(g); c.fill(); c.restore(); s.el(x, y, rx, ry, None, lw)
def shift(m, dx, dy):
    o = np.zeros_like(m); h, w = m.shape
    o[max(0, dy):h+min(0, dy), max(0, dx):w+min(0, dx)] = m[max(0, -dy):h+min(0, -dy), max(0, -dx):w+min(0, -dx)]; return o
def soft(m, r):                  # a blurred mask
    a = m.astype(float)
    for ax in (0, 1):
        q = np.pad(a, [(r+1, r) if k == ax else (0, 0) for k in (0, 1)], mode='edge').cumsum(axis=ax)
        a = (np.take(q, range(2*r+1, q.shape[ax]), ax) - np.take(q, range(0, q.shape[ax]-2*r-1), ax)) / (2*r+1)
    return a
def put(bg, fn, *a, cast=(9, 7, .34), body=.22, w=SW, h=SH):
    """draw a thing on a picture so that it stands in front of it: a soft shadow behind it, a darker side at its lower right"""
    p = P(w, h, True); fn(p, *a); g, m = p.layer()
    if cast: s_ = soft(shift(m, cast[0], cast[1]), 3); bg = np.where(bg > .19, np.maximum(.24, bg - cast[2]*s_), bg)
    if body:
        e = 1 - soft(m & shift(m, -7, -6), 4); g = np.where((g > .19) & m, np.maximum(.24, g - body*np.clip(e*1.5-.15, 0, 1)), g)
    return np.where(m, g, bg)
def dots(a):
    h, w = a.shape; t = np.tile(BAY, (h//4+1, w//4+1))[:h, :w]
    return Image.fromarray(((a >= t)*255).astype(np.uint8)).convert('1', dither=0)

# ---------------------------------------------------------------- the room
def room(p):
    c = p.c
    p.rect(0, 0, SW, 262, ('r', 250, 190, 330, 235, 170, 1, .99, .93, .82, .68), 0)      # the wall, lit in the middle, dim in the corners
    for x in range(12, SW, 48):                      # wallpaper: soft stripes with a sprig between them
        c.set_source_rgba(.45, .45, .45, .16); c.rectangle(x, 0, 22, 262); c.fill()
        for y in range(90 if (x//48) % 2 else 44, 250, 92):
            for q in ((x+35, y+8, x+35, y-1), (x+35, y+4, x+31, y), (x+35, y+4, x+39, y)): p.poly([q[:2], q[2:]], None, 1.4, False)
            p.el(x+35, y-4, 2.2, 2.2, 0, 0)
    p.rect(0, 0, SW, 7, .55, 0); p.poly([(0, 8), (SW, 8)], None, 2, False)                # a picture rail under the ceiling
    p.rect(0, 262, SW, 92, ('l', 0, 262, 0, 350, .66, .84, .80, .62), 0)                   # panels, each let into the wood
    p.rect(-4, 254, SW+8, 10, 1, 2); p.rect(0, 264, SW, 4, .4, 0)
    for x in range(-22, SW, 58):
        p.rect(x, 280, 46, 58, ('l', x, 280, x+46, 338, .52, .80, .95), 0)
        p.poly([(x, 338), (x, 280), (x+46, 280)], None, 2.6, False); c.set_source_rgb(1, 1, 1); c.set_line_width(2.4); c.move_to(x+1, 338); c.line_to(x+46, 338); c.line_to(x+46, 281); c.stroke()
    p.rect(0, 352, SW, SH-352, ('l', 0, 352, 0, SH, .52, .72, .86), 0)                    # boards that run away from you
    for x in range(-420, 960, 66): p.poly([(240+(x-240)*.72, 354), (x, SH)], None, 1.4, False)
    p.rect(-4, 344, SW+8, 10, ('l', 0, 344, 0, 354, 1, .8), 2)
    p.el(240, 384, 190, 15, .3, 0)                   # the rug: its thickness first, then its rings
    p.el(240, 380, 190, 15, .50, 2.6); p.el(240, 380, 168, 11.5, 1, 1.6); p.el(240, 380, 146, 8.5, .74, 1.6)

def window(p, k):
    time, winter = k[0], k[1] == 'w'
    x, y, w, h = 26, 22, 92, 128
    sky = dict(d=1.0, e=.72, n=.12)[time]
    p.rect(x, y, w, h, ('l', x, y, x, y+h, max(.2, sky-.22), sky) if sky > .2 else sky, 0); c = p.c; c.save(); c.rectangle(x, y, w, h); c.clip()
    if time == 'n':
        p.el(x+66, y+30, 15, 15, 1, 0); p.el(x+59, y+26, 13, 13, sky, 0)
        for a, b in ((14, 18), (36, 42), (20, 62), (48, 14), (80, 62)): p.star(x+a, y+b, 4, 1, 0, 4, .35)
    elif time == 'e':
        p.el(x+46, y+92, 22, 22, 1, 2)
        for q in (40, 58): p.poly([(x+4, y+q), (x+34, y+q)], None, 2, False); p.poly([(x+56, y+q-8), (x+88, y+q-8)], None, 2, False)
    else:
        p.el(x+68, y+28, 13, 13, 1, 2.5)
        for i in range(8): a = i*math.pi/4; p.poly([(x+68+math.cos(a)*18, y+28+math.sin(a)*18), (x+68+math.cos(a)*23, y+28+math.sin(a)*23)], None, 2.5, False)
        for a, b, r in ((14, 50, 9), (26, 45, 12), (39, 51, 9)): p.el(x+a, y+b, r, r, 1, 2)
        p.rect(x+8, y+51, 38, 11, 1, 0); p.poly([(x+8, y+60), (x+45, y+60)], None, 2, False)
    g = (1.0 if winter else dict(d=.72, e=.4, n=.35)[time])
    p.path([(x-5, y+h+5), (x-5, y+100), (x+20, y+78, x+44, y+88, x+60, y+100), (x+74, y+94, x+88, y+92, x+w+5, y+98), (x+w+5, y+h+5)], g, 2.5, True)
    if winter:
        for a, b in ((12, 12), (30, 28), (52, 50), (16, 74), (80, 74), (44, 66), (84, 12), (30, 100), (62, 112)): p.el(x+a, y+b, 3, 3, 1, 1.5 if time != 'n' else 0)
        p.poly([(x+16, y+118), (x+28, y+84), (x+40, y+118)], .5, 2)
    else:
        p.rect(x+20, y+96, 5, 20, .2, 0); p.el(x+22, y+88, 13, 14, .55 if time != 'n' else .25, 2)
    c.restore()
    p.rect(x, y, w, h, None, 6); p.poly([(x+w/2, y), (x+w/2, y+h)], None, 4, False); p.poly([(x, y+h*.45), (x+w, y+h*.45)], None, 4, False)
    p.rect(x-10, y+h+1, w+20, 9, 1, 3)
    for sgn, ex in ((1, x-14), (-1, x+w+14)):       # curtains, tied
        p.path([(ex, y-8), (ex+sgn*34, y-8), (ex+sgn*34, y+40, ex+sgn*20, y+62, ex+sgn*9, y+76), (ex+sgn*18, y+96, ex+sgn*18, y+118, ex+sgn*17, y+134), (ex-sgn*4, y+134), (ex, y-8)], ('l', ex, 0, ex+sgn*34, 0, .92, .5, .95, .55, .85), 2.5, True)
        for q in (10, 20): p.path([(ex+sgn*q, y-6), (ex+sgn*q, y+30, ex+sgn*(q*.6), y+56, ex+sgn*5, y+74)], None, 1.5)
        p.rect(min(ex, ex+sgn*12)-1, y+72, 14, 6, .1, 0)
    p.poly([(x-16, y-10), (x+w+14, y-10)], None, 5, False); p.el(x-17, y-10, 5, 5, .1, 0); p.el(x+w+14, y-10, 5, 5, .1, 0)

def shelf(p, n):
    x, y, w, h = 362, 10, 108, 212
    p.rect(x, y, w, h, ('l', x, y, x+w, y+h, .92, .60), 4, 3)
    for i in range(3):                               # deep shelves: dark at the top and the left, light where a board catches it
        a, b = x+7, y+8+i*68
        p.rect(a, b, w-14, 60, ('l', a, b, a+30, b+60, .30, .62, .90, .96), 2.5); p.poly([(a, b), (a+8, b+8), (a+8, b+53), (a, b+60)], .45, 1.5); p.rect(a+2, b+53, w-18, 6, 1, 0); p.poly([(a+8, b+53), (a+w-15, b+53)], None, 1.5, False)
    fills = [(9, 46, .15), (12, 40, .8), (8, 50, .5), (13, 44, 1), (9, 38, .3), (11, 50, .88), (8, 43, .1), (12, 47, .65)]
    k = 0; want = [3, 5, 8, 12, 17, 24][n]
    for row in (0, 1, 2):
        bx, by = x+10, y+8+row*68+59
        for j in range(8):
            bw, bh, f = fills[(j+row*3) % 8]
            if k >= want or bx+bw > x+w-10: break
            if j == 5 and row != 1: p.poly([(bx+2, by), (bx+2+bw, by-3), (bx+bw-7, by-bh), (bx-8, by-bh+3)], f, 2); bx += bw+3
            else:
                p.rect(bx, by-bh, bw, bh, ('l', bx, 0, bx+bw, 0, max(.2, f-.12), min(1, f+.18), max(.2, f-.25)) if f > .2 else f, 2); p.poly([(bx+1, by-bh+8), (bx+bw-1, by-bh+8)], None if f > .3 else None, 1.5, False)
                bx += bw+1
            k += 1
    if n < 3:                                        # room for more books: a picture and a trailing plant for now
        p.rect(x+16, y+98, 34, 34, 1, 3, 2); p.heart(x+33, y+115, 9, .15)
        for s, l in ((-1, 16), (1, 20), (0, 12)):
            p.path([(x+78, y+116), (x+78+s*8, y+104, x+78+s*14, y+106, x+78+s*15, y+106+l)], None, 2)
            for q in (.45, .75, 1): p.el(x+78+s*15*q, y+107+l*q*q-(4 if q < 1 else 0), 3.6, 3, .5, 1.6)
        p.poly([(x+68, y+116), (x+88, y+116), (x+85, y+134), (x+71, y+134)], .75, 2.5)
    if n < 4:
        p.rect(x+66, y+174, 24, 28, .9, 2.5, 5); p.rect(x+68, y+168, 20, 7, .3, 2); p.el(x+74, y+192, 4, 4, .2, 0); p.el(x+83, y+195, 3, 3, .2, 0)

def wallart(p, k):
    x0, x1 = 152, 336
    if k == 'lights':
        pts = [(x0-10, 22), (x0+50, 48), (240, 54), (x1-50, 48), (x1+10, 22)]; p.smooth(pts, None, 2.5)
        for i, t in enumerate(np.linspace(.06, .94, 9)):
            x = x0+(x1-x0)*t; y = 54-32*(2*t-1)**2
            p.rect(x-3, y, 6, 6, .1, 0); p.path([(x-3, y+6), (x-12, y+22, x+12, y+22, x+3, y+6)], ('r', x, y+13, 11, x-3, y+10, 1, .95, .55 if i % 2 else .3), 2.5, True)
            for a in (60, 90, 120): r = math.radians(a); p.poly([(x+math.cos(r)*18, y+12+math.sin(r)*10), (x+math.cos(r)*22, y+12+math.sin(r)*16)], None, 1.5, False)
    elif k == 'moon':
        p.rect(182, 12, 116, 84, .3, 3); p.rect(190, 20, 100, 68, .1, 2.5); p.el(240, 50, 20, 20, 1, 0); p.el(248, 45, 17, 17, .1, 0)
        for a, b in ((204, 34), (212, 66), (276, 38), (270, 72)): p.star(a, b, 5, 1, 0, 4, .3)
        p.path([(190, 88), (190, 78), (210, 68, 226, 84, 246, 78), (262, 72, 276, 82, 290, 74), (290, 88)], .5, 0, True)
    elif k == 'clock':
        p.poly([(196, 50), (240, 10), (284, 50)], .3, 3); p.rect(206, 44, 68, 48, .85, 3); p.el(240, 66, 18, 18, 1, 3)
        p.poly([(240, 66), (240, 54)], None, 3, False); p.poly([(240, 66), (249, 70)], None, 3, False)
        p.rect(231, 25, 18, 15, 1, 2.5, 7); p.el(240, 33, 4, 4, .1, 0); p.poly([(232, 92), (230, 106)], None, 2, False); p.poly([(248, 92), (250, 102)], None, 2, False)
        p.el(230, 104, 4, 5, .1, 0); p.el(250, 101, 4, 5, .1, 0)
    elif k == 'bunting':
        pts = [(x0-10, 16), (x0+50, 34), (240, 40), (x1-50, 34), (x1+10, 16)]
        for i, t in enumerate(np.linspace(.08, .92, 8)):
            x = x0+(x1-x0)*t; y = 40-24*(2*t-1)**2; f = (1, .15, .7)[i % 3]
            p.poly([(x-12, y-1), (x+12, y-1), (x, y+30)], f, 2.5)
            if f == 1: p.heart(x, y+8, 5)
        p.smooth(pts, None, 3)
    elif k == 'map':
        p.rect(170, 14, 140, 82, .93, 3); p.rect(166, 8, 148, 8, .2, 2, 4); p.rect(166, 94, 148, 8, .2, 2, 4)
        p.smooth([(184, 40), (204, 28), (226, 36), (222, 56), (200, 66), (186, 58)], .65, 2, True); p.smooth([(252, 62), (268, 46), (294, 52), (298, 74), (274, 84)], .65, 2, True)
        for i in range(6): p.poly([(228+i*8, 50+i*3-(i % 2)*2), (232+i*8, 52+i*3-(i % 2)*2)], None, 2.5, False)
        for s in (-1, 1): p.poly([(276-6, 64-6*s), (276+6, 64+6*s)], None, 3.5, False)
        p.el(286, 30, 9, 9, 1, 2); p.poly([(286, 22), (289, 30), (286, 38), (283, 30)], .1, 0)

def left(p, k):
    fl = 388
    if k == 'plant':
        for a, l in ((-62, 84), (-38, 104), (-14, 116), (12, 112), (36, 98), (60, 80)):
            r = math.radians(a); ex, ey = 62+math.sin(r)*l*.62, 326-math.cos(r)*l
            nx, ny = math.cos(r)*13, math.sin(r)*13; mx, my = (62+ex)/2, (326+ey)/2
            p.path([(62, 326), (mx-nx*1.4, my-ny*1.4, mx-nx*1.4, my-ny*1.4, ex, ey), (mx+nx*1.4, my+ny*1.4, mx+nx*1.4, my+ny*1.4, 62, 326)], ('l', mx-nx, my-ny, mx+nx, my+ny, .88, .62, .34), 2.5, True)
            p.poly([(62, 326), (ex, ey)], None, 1.5, False)
        p.poly([(34, 328), (90, 328), (82, fl), (42, fl)], ('l', 34, 0, 90, 0, .9, 1, .92, .5), 3); p.rect(37, 333, 50, 5, .4, 0); p.rect(30, 320, 64, 13, ('l', 30, 0, 94, 0, .95, 1, .6), 3, 3)
        p.el(54, 354, 2.5, 3.5, .1, 0); p.el(70, 354, 2.5, 3.5, .1, 0); p.arc(62, 358, 6, 5, 20, 160, 2.5)
    elif k == 'lamp':
        p.poly([(62, 236), (62, fl-8)], None, 6, False); p.el(62, fl-4, 26, 7, .15, 2)
        p.poly([(38, 188), (86, 188), (104, 244), (20, 244)], ('l', 20, 0, 104, 0, .78, 1, .95, .6), 3)
        for a in (-12, 0, 12): p.poly([(62+a, 190), (62+a*2.2, 242)], None, 1.5, False)
        for i in range(-4, 5): p.el(62+i*9, 250, 2.5, 4, .1, 0)
        for a, b in ((8, 262), (30, 272), (94, 272), (114, 262)): p.poly([(62+(a-62)*.86, b-8), (a, b)], None, 2, False)
    elif k == 'telescope':
        for a in (-26, 0, 28): p.poly([(62, 296), (62+a, fl)], None, 5, False)
        c = p.c; c.save(); c.translate(62, 284); c.rotate(-.62)
        p.rect(-46, -13, 62, 26, ('l', 0, -13, 0, 13, .8, 1, .45), 3, 3); p.rect(14, -17, 34, 34, ('l', 0, -17, 0, 17, .9, 1, .5), 3, 3); p.rect(-60, -8, 16, 16, .2, 2, 2); p.poly([(-20, -13), (-20, 13)], None, 3, False); c.restore()
        p.el(62, 292, 7, 7, .1, 0); p.star(104, 200, 8, 0, 0, 4, .3); p.star(22, 222, 5, 0, 0, 4, .3)
    elif k == 'cat':
        p.el(62, 356, 50, 28, ('l', 12, 0, 112, 0, .55, .3), 3); 
        p.el(62, 344, 44, 18, 1, 2.5)
        p.path([(26, 344), (24, 306, 100, 300, 102, 342), (92, 356, 36, 358, 26, 344)], .16, 3, True)
        p.el(42, 330, 20, 17, .16, 3); p.poly([(26, 322), (26, 304), (39, 314)], .16, 3); p.poly([(46, 313), (58, 304), (59, 322)], .16, 3)
        c = p.c; c.set_source_rgb(1, 1, 1); c.set_line_width(2.2)
        for x in (35, 50): c.new_sub_path(); c.arc(x, 327, 4, .3, 2.8); c.stroke()
        c.arc(42.5, 334, 2, 0, 7); c.fill()
        c.set_line_width(5); c.move_to(98, 342); c.curve_to(92, 356, 70, 356, 58, 350); c.stroke()
        p.path([(12, 356), (14, fl+4, 110, fl+4, 112, 356), (96, 372, 28, 372, 12, 356)], ('l', 12, 0, 112, 0, .85, .95, .7, .42), 3, True)
        for x in range(24, 104, 12): p.poly([(x, 368-abs(62-x)*.1), (x+4, 380-abs(62-x)*.12)], None, 2, False)
        p.text(84, 296, 'z', 18); p.text(96, 282, 'z', 24)
    elif k == 'stack':
        for i, (w, f, d) in enumerate(((92, .85, 0), (80, .2, 6), (86, 1, -4), (66, .6, 3), (72, .9, -3))):
            y = fl-18-i*19; p.rect(62-w/2+d, y, w, 18, ('l', 0, y, 0, y+18, min(1, f+.12), max(.2, f-.22)) if f > .25 else f, 3, 3); p.rect(62-w/2+d+8, y+5, 6, 8, 1 if f < .5 else .2, 0)
        p.path([(50, fl-94), (52, fl-80, 76, fl-80, 78, fl-94)], 1, 0); p.rect(48, fl-116, 30, 22, 1, 3, 4); p.arc(80, fl-106, 7, 7, -90, 90, 3)
        for x in (56, 66): p.smooth([(x, fl-122), (x+4, fl-128), (x, fl-134), (x+4, fl-140)], None, 2)

def right(p, k):
    fl = 388
    if k == 'tea':
        p.el(414, 316, 48, 11, .3, 3); p.el(414, 312, 48, 11, ('l', 366, 0, 462, 0, 1, 1, .72), 3); p.poly([(414, 322), (414, fl-8)], None, 6, False); p.path([(414, 366), (398, 376, 392, 384, 388, fl)], None, 5); p.path([(414, 366), (430, 376, 436, 384, 440, fl)], None, 5)
        p.path([(376, 312), (370, 276, 420, 276, 414, 312)], ('r', 395, 300, 30, 386, 290, 1, .78, .5, .28), 3, True); p.path([(414, 300), (424, 296, 424, 288, 430, 282)], None, 5); p.arc(374, 296, 8, 10, 90, 270, 4); p.el(395, 282, 14, 4, 1, 2.5); p.el(395, 276, 3.5, 3.5, .1, 0)
        p.path([(430, 296), (430, 316, 454, 316, 454, 296)], ('l', 430, 0, 454, 0, 1, 1, .5), 3, True); p.arc(455, 302, 5, 5, -90, 90, 2.5); p.smooth([(438, 290), (442, 284), (438, 278), (442, 270)], None, 2); p.smooth([(447, 290), (451, 284), (447, 278)], None, 2)
    elif k == 'globe':
        p.rect(384, 350, 60, fl-350, ('l', 384, 0, 444, 0, .95, .85, .5), 3, 3); p.rect(390, 358, 48, 10, 1, 2)
        p.el(414, 296, 32, 32, ('r', 414, 296, 33, 402, 284, 1, 1, .92, .45), 3); c = p.c; c.save(); c.arc(414, 296, 30, 0, 7); c.clip()
        p.smooth([(390, 282), (404, 270), (420, 278), (414, 294), (400, 300)], .45, 0, True); p.smooth([(420, 306), (440, 296), (446, 310), (430, 324)], .45, 0, True); c.restore()
        p.arc(414, 296, 40, 40, -60, 110, 4); p.poly([(414, 336), (414, 348)], None, 5, False); p.rect(398, 344, 32, 7, .15, 2, 3)
    elif k == 'gram':
        p.rect(378, 340, 74, 36, ('l', 378, 0, 452, 0, .5, .38, .22), 3, 3); p.rect(372, 374, 86, 10, ('l', 372, 0, 458, 0, 1, .55), 3, 3); p.el(404, 336, 26, 6, .1, 2)
        p.path([(434, 338), (444, 312, 420, 306, 414, 296)], None, 6)
        p.path([(410, 300), (398, 274, 384, 262, 370, 254), (392, 238, 440, 238, 462, 262), (442, 270, 428, 284, 420, 298)], ('l', 372, 0, 460, 0, 1, .92, .7, .4), 3, True)
        p.path([(370, 254), (392, 264, 440, 270, 462, 262)], None, 2.5)
        for a in (394, 414, 436): p.path([(a, 246), (a+2, 264, 414, 286, 415, 298)], None, 1.5)
        p.text(376, 300, '\u266a', 24, font='DejaVu Sans'); p.text(456, 306, '\u266b', 22, font='DejaVu Sans')
    elif k == 'stove':
        p.path([(440, 270), (440, 246), (476, 246)], None, 15); p.rect(376, 270, 80, 96, ('l', 376, 0, 456, 0, .52, .36, .22), 3, 8); p.rect(368, 264, 96, 11, .1, 2, 3); p.rect(388, 288, 56, 50, 1, 3, 6)
        p.path([(396, 336), (388, 316, 406, 312, 404, 296), (416, 304, 416, 312, 418, 316), (424, 312, 424, 306, 424, 302), (438, 316, 438, 328, 434, 336)], .7, 2.5, True); p.path([(408, 336), (404, 322, 416, 322, 415, 312), (426, 322, 426, 330, 422, 336)], 1, 2, True)
        for x in (384, 448): p.poly([(x, 366), (x-2, fl)], None, 6, False)
    elif k == 'fish':
        p.rect(384, 346, 60, fl-346, ('l', 384, 0, 444, 0, .95, .85, .5), 3, 3); p.poly([(384, 362), (444, 362)], None, 2, False); p.el(414, 356, 2, 2, .1, 0)
        p.path([(396, 284), (362, 300, 372, 344, 396, 345), (432, 345), (456, 344, 466, 300, 432, 284)], 1, 3, True); p.el(414, 284, 19, 4, 1, 3)
        c = p.c; p.path([(376, 304), (390, 300, 400, 308, 414, 304), (428, 300, 440, 308, 452, 304), (456, 330, 446, 341, 432, 342), (396, 342), (382, 341, 372, 330, 376, 304)], ('l', 376, 304, 452, 342, .96, .8, .5), 0, True)
        p.el(410, 322, 13, 8, .35, 2.5); p.poly([(422, 322), (434, 313), (434, 331)], .35, 2.5); p.el(404, 320, 2, 2, 1, 0); p.el(390, 312, 2.5, 2.5, 1, 1.5); p.el(386, 303, 2, 2, 1, 1.5)

def seat(p, k):
    y = BASE + dict(books=4, cushion=5, cup=8, pumpkin=5, toad=5)[k]
    p.el(CX, 391, 98, 7, .45, 0)
    if k == 'books':
        for x, yy, w, f in ((-86, y+34, 172, .25), (-78, y+16, 160, .85), (-84, y-2, 166, 1)):
            h = 19
            p.rect(CX+x, yy, w, h, ('l', 0, yy, 0, yy+h, .72, 1, .86), 3, 4); p.rect(CX+x, yy, 26, h, ('l', 0, yy, 0, yy+h, min(1, f+.2), f if f < 1 else .75, max(.2, f-.35)), 3, 4)
            for q in (6, 10, 14): p.poly([(CX+x+30, yy+q), (CX+x+w-6, yy+q)], None, 1, False)
    elif k == 'cushion':
        p.path([(CX-92, y+14), (CX-70, y-8, CX+70, y-8, CX+92, y+14), (CX+104, y+40, CX+96, y+52, CX+80, y+52), (CX+40, y+60, CX-40, y+60, CX-80, y+52), (CX-96, y+52, CX-104, y+40, CX-92, y+14)], ('r', CX, y+24, 108, CX-34, y+4, 1, .92, .7, .36), 3, True)
        for s in (-1, 1):
            p.path([(CX+s*88, y+16), (CX+s*50, y+30, CX+s*30, y+30, CX, y+32)], None, 2)
            for q in (-6, 0, 6): p.poly([(CX+s*92, y+50), (CX+s*(104+abs(q)*.3), y+58+q*.6)], None, 2.5, False)
        p.el(CX, y+33, 5, 4, .1, 0)
    elif k == 'cup':
        p.el(CX, y+54, 96, 9, 1, 3); p.path([(CX-74, y), (CX-70, y+44, CX-40, y+54, CX-20, y+54), (CX+20, y+54), (CX+40, y+54, CX+70, y+44, CX+74, y)], ('l', CX-74, 0, CX+74, 0, .82, 1, 1, .84, .45), 3, True)
        p.path([(CX+72, y+8), (CX+106, y+2, CX+102, y+38, CX+62, y+34)], None, 6)
        p.el(CX, y+2, 74, 8, ('l', CX-74, 0, CX+74, 0, .35, .8, .95), 3)
        for a in (-44, -22, 0, 22, 44): p.heart(CX+a, y+28, 5, .15)
    elif k == 'pumpkin':
        for rx, f in ((88, .55), (58, .66), (26, .75)): p.el(CX, y+27, rx, 30, ('l', CX-rx, y, CX+rx, y+40, min(1, f+.25), f, max(.22, f-.3)), 3)
        p.poly([(CX-38, y+27), (CX-14, y+27), (CX-26, y+11)], .05, 0); p.poly([(CX+38, y+27), (CX+14, y+27), (CX+26, y+11)], .05, 0)
        p.path([(CX-36, y+34), (CX-14, y+52, CX+14, y+52, CX+36, y+34), (CX+14, y+42, CX-14, y+42, CX-36, y+34)], .05, 0, True)
    elif k == 'toad':
        p.path([(CX-26, y+20), (CX-34, y+56), (CX+34, y+56), (CX+26, y+20)], ('l', CX-30, 0, CX+32, 0, .95, 1, .5), 3, True); p.rect(CX-26, y+30, 52, 6, .4, 0)
        p.path([(CX-94, y+26), (CX-86, y-12, CX+86, y-12, CX+94, y+26), (CX+60, y+36, CX-60, y+36, CX-94, y+26)], ('r', CX, y+10, 104, CX-40, y-6, .72, .52, .4, .24), 3, True)
        for a, b, r in ((-60, 14, 9), (-22, 6, 7), (20, 16, 10), (62, 12, 8)): p.el(CX+a, y+b, r*1.3, r*.7, 1, 2)
        p.el(CX-9, y+44, 2, 3, .1, 0); p.el(CX+9, y+44, 2, 3, .1, 0)

# ---------------------------------------------------------------- the creatures
BODY = dict(worm=1.0, ink=.80, dragon=.92)
def eyes(p, x, y, R, pose, wide=.44):
    e = R*wide; r = R*.215
    if pose in ('pet', 'treat', 'sleep', 'nap'):
        for s in (-1, 1):
            if pose in ('sleep', 'nap'): p.arc(x+s*e, y-r*.2, r*1.05, r*.8, 15, 165, 3.2)
            else: p.arc(x+s*e, y+r*.6, r*1.05, r*1.1, 200, 340, 3.6)
        return
    for s in (-1, 1):
        ex = x+s*e
        p.el(ex, y, r, r*1.22, .02, 0)
        lx = r*.3 if pose == 'sulky' else -r*.28
        p.el(ex+lx, y-r*.45, r*.40, r*.42, 1, 0); p.el(ex-lx*.9, y+r*.5, r*.2, r*.2, 1, 0)
    if pose == 'sulky':
        for s in (-1, 1): p.poly([(x+s*(e+r*1.3), y-r*1.55), (x+s*(e-r*.9), y-r*.75)], None, 4, False)
    if pose == 'hungry':
        for s in (-1, 1): p.poly([(x+s*(e+r*1.1), y-r*1.4), (x+s*(e-r*.5), y-r*2.0)], None, 3, False)

def mouth(p, x, y, R, pose):
    if pose == 'idle': p.arc(x, y-R*.03, R*.15, R*.13, 15, 165, 3)
    elif pose == 'pet': p.path([(x-R*.17, y-R*.03), (x-R*.15, y+R*.24, x+R*.15, y+R*.24, x+R*.17, y-R*.03)], .1, 2.5, True)
    elif pose == 'treat':
        p.smooth([(x-R*.16, y+R*.04), (x-R*.08, y+R*.1), (x, y+R*.02), (x+R*.08, y+R*.1), (x+R*.16, y+R*.04)], None, 3)
        for a, b in ((-.42, .16), (.44, .2), (.34, .34)): p.el(x+a*R, y+b*R, 2, 2, .1, 0)
    elif pose == 'hungry': p.el(x, y+R*.06, R*.09, R*.11, .1, 0)
    elif pose == 'sulky': p.arc(x, y+R*.17, R*.16, R*.13, 200, 340, 3.2)
    elif pose in ('sleep', 'nap'): p.el(x, y+R*.05, R*.06, R*.07, .15, 0)

def blush(p, x, y, R):
    for s in (-1, 1): p.el(x+s*R*.72, y, R*.15, R*.09, .62, 0)

def glasses(p, x, y, R):
    for s in (-1, 1): p.el(x+s*R*.44, y, R*.36, R*.36, None, 3)
    p.arc(x, y, R*.10, R*.09, 180, 360, 3)
    for s in (-1, 1): p.poly([(x+s*R*.80, y-R*.05), (x+s*R*.97, y-R*.12)], None, 3, False)

def openbook(p, x, y, w):
    h = w*.42
    for s in (-1, 1):
        p.path([(x, y), (x+s*w*.2, y-h*.32, x+s*w*.4, y-h*.22, x+s*w*.52, y-h*.12), (x+s*w*.52, y+h*.72), (x+s*w*.4, y+h*.6, x+s*w*.2, y+h*.5, x, y+h*.85)], .35, 3, True)
    p.poly([(x, y), (x, y+h*.85)], None, 3, False); p.star(x+w*.27, y+h*.2, w*.09, 1, 0); p.poly([(x-w*.4, y+h*.1), (x-w*.14, y+h*.02)], None, 2, False)

def plate(p, x, y, w):
    p.el(x, y, w*.5, w*.14, 1, 3); p.el(x, y-1, w*.32, w*.07, .88, 1.5); p.el(x+w*.1, y-2, 1.8, 1.8, .1, 0)

def cookie(p, x, y, r):
    p.el(x, y, r, r, .72, 3)
    for a, b in ((-.3, -.3), (.35, -.1), (-.1, .4)): p.el(x+a*r, y+b*r, r*.15, r*.15, .05, 0)
    p.el(x-r*.85, y-r*.75, r*.5, r*.5, None, 0)

def extras(p, x, y, R, pose):
    if pose == 'pet':
        for a, b, r in ((-1.62, -.12, 8), (1.62, -.18, 10), (1.86, .36, 6), (-1.84, .38, 5)): p.heart(x+a*R, y+b*R, r)
    elif pose == 'sulky':
        cx, cy = x+R*1.65, y-R*.02
        p.smooth([(cx-15, cy+5), (cx-4, cy-10), (cx+10, cy-2), (cx-2, cy+9), (cx-9, cy-3), (cx+5, cy-12), (cx+16, cy+4), (cx+2, cy+3)], None, 2.8)
    elif pose == 'hungry':
        for q in (0, 1): p.smooth([(x-R*1.45-q*9, y+R*.6), (x-R*1.57-q*9, y+R*.8), (x-R*1.43-q*9, y+R*1.0), (x-R*1.55-q*9, y+R*1.2)], None, 2.5)
    elif pose == 'sleep':
        p.text(x+R*1.32, y+R*.42, 'z', 20); p.text(x+R*1.66, y+R*.06, 'Z', 28)

def hands(p, x, y, R, pose, fill, by):
    """what it holds, with two little hands"""
    hr = R*.17
    if pose == 'idle': openbook(p, x, by-R*.52, R*1.42); hs = ((-.62, -.40), (.62, -.40))
    elif pose == 'treat': cookie(p, x, by-R*.52, R*.34); hs = ((-.38, -.42), (.38, -.42))
    elif pose == 'hungry': plate(p, x, by-R*.30, R*1.5); hs = ((-.68, -.36), (.68, -.36))
    elif pose == 'sulky':
        p.tube([(x-R*.5, by-R*.62), (x, by-R*.42), (x+R*.42, by-R*.55)], R*.18, fill); p.tube([(x+R*.5, by-R*.68), (x, by-R*.50), (x-R*.42, by-R*.40)], R*.18, fill); return
    elif pose == 'pet': hs = ((-.42, -.62), (.42, -.62))
    else: hs = ((-.3, -.36), (.3, -.36))
    for a, b in hs: p.el(x+a*R, by+b*R, hr, hr, fill, 3)

def headc(stage): R = R_OF[stage]; return R, BASE - R*1.98 + (2 if stage < 3 else 0)

def worm(p, st, pose):
    R, hy = headc(st); f = BODY['worm']; y0 = BASE-2
    n = {1: 2, 2: 3, 3: 3, 4: 4}[st]
    segs = [(.78, .50), (1.22, .42), (1.54, .34), (1.76, .24)][:n]
    for i in range(n-1, -1, -1):                    # the tail, curling round to the right
        dx, r = segs[i]; up = .22*max(0, i-1)
        p.ball(CX+dx*R, y0-r*R-up*R, r*R, r*R, f if i % 2 else .66, 3)
        p.el(CX+dx*R-4, y0-2, 5, 4, .1, 0) if up == 0 else None
    p.ball(CX, y0-R*.62, R*.80, R*.66, f, 3)        # the tummy
    p.arc(CX, y0-R*.66, R*.62, R*.42, 25, 155, 2); 
    for s in (-1, 1): p.el(CX+s*R*.42, y0-1, R*.20, R*.12, .1, 0)
    for s in (-1, 1):                               # antennae
        p.path([(CX+s*R*.35, hy-R*.85), (CX+s*R*.42, hy-R*1.2, CX+s*R*.62, hy-R*1.35, CX+s*R*.80, hy-R*1.30)], None, 3.2); p.el(CX+s*R*.84, hy-R*1.28, R*.12, R*.12, .05, 0)
    p.ball(CX, hy, R*1.10, R, f, 3.4)
    blush(p, CX, hy+R*.34, R)
    eyes(p, CX, hy+R*.10, R, pose); mouth(p, CX, hy+R*.46, R, pose)
    if st >= 3: glasses(p, CX, hy+R*.10, R)
    if st == 4:
        for s in (-1, 1): p.path([(CX+s*R*.62, hy-R*.36), (CX+s*R*.5, hy-R*.5, CX+s*R*.35, hy-R*.5, CX+s*R*.22, hy-R*.4)], None, 4)
    hands(p, CX, hy, R, pose, f, y0); extras(p, CX, hy, R, pose)

def ink(p, st, pose):
    R, hy = headc(st); f = BODY['ink']; y0 = BASE-3; w = R*.30
    for a, d in ((1.55, 1), (-1.55, -1), (1.05, 1), (-1.05, -1), (.5, 1), (-.5, -1)):  # arms along the seat
        x = CX+a*R; p.tube([(CX+a*R*.45, y0-R*.95), (CX+a*R*.62, y0-R*.5), (CX+a*R*.85, y0-w*.55), (x, y0-w*.5), (x+d*w*.75, y0-w*1.35), (x+d*w*.1, y0-w*1.75)], w, f)
    p.path([(CX-R*1.08, hy+R*.2), (CX-R*1.2, hy-R*1.25, CX+R*1.2, hy-R*1.25, CX+R*1.08, hy+R*.2), (CX+R*1.0, hy+R*1.05, CX-R*1.0, hy+R*1.05, CX-R*1.08, hy+R*.2)], ('r', CX, hy, R*1.25, CX-R*.4, hy-R*.45, .98, .86, .74, .42), 3.4, True)
    for a, b, r in ((-.62, -.52, .11), (-.40, -.70, .07), (.66, -.44, .08)): p.el(CX+a*R, hy+b*R, r*R, r*R, .35, 0)
    blush(p, CX, hy+R*.40, R); eyes(p, CX, hy+R*.14, R, pose); mouth(p, CX, hy+R*.50, R, pose)
    if st >= 3: glasses(p, CX, hy+R*.14, R)
    hands(p, CX, hy, R, pose, f, y0-R*.02); extras(p, CX, hy, R, pose)

def dragon(p, st, pose):
    R, hy = headc(st); f = BODY['dragon']; y0 = BASE-2
    for s in (-1, 1):                               # wings
        k = R*(.62 if st < 3 else .8); x, y = CX+s*R*.7, y0-R*.85
        p.path([(x, y), (x+s*k*.6, y-k*1.0, x+s*k*1.2, y-k*.9, x+s*k*1.5, y-k*.8), (x+s*k*1.35, y-k*.3), (x+s*k*1.05, y-k*.35, x+s*k*1.0, y-k*.1, x+s*k*.95, y+k*.12), (x+s*k*.7, y-k*.05, x+s*k*.5, y+k*.1, x, y+k*.45)], ('l', x, y-k, x+s*k*1.4, y, .75, .5, .3), 3, True)
        p.poly([(x, y), (x+s*k*1.35, y-k*.75)], None, 2, False)
    p.tube([(CX+R*.5, y0-R*.25), (CX+R*1.1, y0-R*.16), (CX+R*1.5, y0-R*.2), (CX+R*1.68, y0-R*.55)], R*.26, f)
    p.heart(CX+R*1.70, y0-R*.78, R*.24, .15, 0)
    p.ball(CX, y0-R*.62, R*.80, R*.66, f, 3); p.el(CX, y0-R*.52, R*.5, R*.52, ('l', CX-R*.4, y0-R, CX+R*.45, y0, 1, 1, .72), 2)
    for q in (.3, .52, .74): p.arc(CX, y0-R*q-R*.12, R*.42, R*.10, 20, 160, 1.6)
    for s in (-1, 1): p.el(CX+s*R*.48, y0-R*.1, R*.26, R*.15, f, 3)
    for s in (-1, 1):                               # horns and ears
        p.path([(CX+s*R*.32, hy-R*.80), (CX+s*R*.40, hy-R*1.25, CX+s*R*.60, hy-R*1.35, CX+s*R*.74, hy-R*1.42), (CX+s*R*.82, hy-R*1.0, CX+s*R*.76, hy-R*.8, CX+s*R*.68, hy-R*.62)], 1, 3, True)
        p.path([(CX+s*R*.92, hy-R*.25), (CX+s*R*1.3, hy-R*.6, CX+s*R*1.5, hy-R*.45, CX+s*R*1.62, hy-R*.4), (CX+s*R*1.45, hy-R*.05, CX+s*R*1.2, hy+R*.08, CX+s*R*.98, hy+R*.15)], .55, 3, True)
    p.ball(CX, hy, R*1.10, R*.98, f, 3.4)
    for a, b in ((-.12, -.78), (.12, -.78), (0, -.6)): p.arc(CX+a*R, hy+b*R, R*.09, R*.08, 10, 170, 2)
    p.el(CX, hy+R*.50, R*.46, R*.30, 1, 2)
    for s in (-1, 1): p.el(CX+s*R*.13, hy+R*.36, 2, 2.6, .1, 0)
    blush(p, CX, hy+R*.36, R*1.08); eyes(p, CX, hy+R*.06, R, pose, .5); mouth(p, CX, hy+R*.56, R, pose)
    if st >= 3:
        for s in (-1, 1): p.el(CX+s*R*.50, hy+R*.06, R*.34, R*.34, None, 3)
        p.arc(CX, hy+R*.06, R*.16, R*.09, 180, 360, 3)
    hands(p, CX, hy, R, pose, f, y0); extras(p, CX, hy, R, pose)
KIND = dict(worm=worm, ink=ink, dragon=dragon)

def egg(p, kind, crack, x=CX, y=BASE-2, k=1.0):
    f = dict(worm=1, ink=.86, dragon=.92, locked=.7)[kind]; h = 122*k; w = 48*k
    tilt = (0, -.10, .10, 0)[crack]; c = p.c; c.save(); c.translate(x, y); c.rotate(tilt)
    p.path([(0, 0), (w*.72, 0, w*1.08, -h*.20, w*1.02, -h*.44), (w*.95, -h*.76, w*.52, -h, 0, -h), (-w*.52, -h, -w*.95, -h*.76, -w*1.02, -h*.44), (-w*1.08, -h*.20, -w*.72, 0, 0, 0)], ('r', 0, -h*.45, h*.62, -w*.4, -h*.66, 1, f, max(.4, f-.14), max(.3, f-.55)), 3.4, True)
    if kind == 'worm':
        for a, b, r in ((-20, 34, 8), (18, 52, 10), (-10, 72, 7), (24, 24, 6), (8, 94, 6), (-26, 56, 5)): p.el(a*k, -b*k, r*k, r*k, .5, 0)
    elif kind == 'ink':
        for b in (30, 58, 86): p.smooth([(a*k, (-b+(5 if i % 2 else -5))*k) for i, a in enumerate(range(-32 if b > 60 else -40, 41 if b < 60 else 33, 12))], None, 3)
    elif kind == 'dragon':
        for r_, b in enumerate((22, 42, 62, 82, 100)):
            for a in range(-2, 3):
                ax = (a+.5*(r_ % 2))*18
                if abs(ax) < (41, 42, 36, 26, 14)[r_]: p.arc(ax*k, -b*k, 9*k, 9*k, 0, 180, 2.2)
    else: p.text(0, -h*.34, '?', 52*k)
    if crack: 
        z = [(-34, 70), (-22, 58), (-12, 74), (0, 56), (12, 76), (22, 60), (34, 74)][:3+crack*2 if crack < 2 else 7]
        p.poly([(a*k, -b*k) for a, b in z], None, 4, False)
        if crack == 3: p.el(-8*k, -84*k, 5*k, 6*k, .02, 0); p.el(10*k, -84*k, 5*k, 6*k, .02, 0)
    c.restore()
    if crack:
        for s in (-1, 1): p.arc(x+s*76*k, y-60*k, 8, 20, -50 if s > 0 else 130, 50 if s > 0 else 230, 3)

def hiding(p, kind):
    y = BASE-2; f = BODY[kind]
    if kind == 'dragon': p.tube([(CX+50, y-12), (CX+76, y-10), (CX+90, y-24)], 11, f); p.heart(CX+92, y-36, 10, .15)
    if kind == 'ink': p.tube([(CX+48, y-10), (CX+74, y-7), (CX+88, y-16), (CX+80, y-24)], 12, f)
    if kind == 'worm': p.el(CX+62, y-13, 13, 13, f, 3); p.el(CX+82, y-10, 10, 10, .62, 3)
    p.rect(CX-58, y-132, 116, 132, ('l', CX-58, 0, CX+58, 0, .46, .34, .22), 4, 5); p.rect(CX-58, y-132, 20, 132, .1, 3, 5); p.rect(CX-24, y-112, 66, 24, 1, 2.5, 3); p.text(CX+9, y-94, 'DO NOT', 14)
    p.rect(CX-24, y-74, 68, 42, .02, 2, 18)
    for s in (-1, 1): p.el(CX+10+s*15, y-53, 9, 10, 1, 0); p.el(CX+12+s*15, y-51, 4.5, 5.5, 0, 0)

HATS = ['none', 'cap', 'wizard', 'top', 'beret', 'flowers', 'sleuth', 'party', 'crown', 'santa', 'space', 'headphones']
def hat(p, k, kind, st):
    R, hy = headc(st); b = hy-R*(.72 if kind != 'ink' else .76); x = CX; u = R/50
    X = lambda a: x+a*u; Y = lambda a: b-a*u
    if k == 'cap':
        p.path([(X(-30), Y(-4)), (X(-30), Y(16)), (X(30), Y(16)), (X(30), Y(-4)), (X(12), Y(4), X(-12), Y(4), X(-30), Y(-4))], .25, 3, True); p.poly([(X(-52), Y(20)), (X(0), Y(38)), (X(52), Y(20)), (X(0), Y(4))], .15, 3)
        p.c.set_source_rgb(1, 1, 1); p.poly([(X(0), Y(21)), (X(40), Y(16)), (X(42), Y(-2))], None, 2.5, False); p.el(X(42), Y(-4), 4*u, 6*u, 1, 2)
    elif k == 'wizard':
        p.path([(X(-32), Y(4)), (X(-18), Y(30), X(-8), Y(56), X(14), Y(74)), (X(12), Y(54), X(24), Y(24), X(32), Y(4))], ('l', X(-24), 0, X(28), 0, .55, .36, .2), 3, True); p.el(x, Y(2), 50*u, 9*u, .3, 3); p.star(X(2), Y(28), 9*u, 1); p.star(X(-14), Y(14), 5*u, 1); p.star(X(17), Y(13), 5*u, 1)
    elif k == 'top':
        p.rect(X(-26), Y(50), 52*u, 48*u, ('l', X(-26), 0, X(26), 0, .24, .5, .24, .2), 3, 3); p.rect(X(-26), Y(16), 52*u, 10*u, .8, 0); p.el(x, Y(3), 44*u, 7*u, .12, 3)
    elif k == 'beret':
        p.path([(X(-34), Y(0)), (X(-66), Y(16), X(-40), Y(40), X(0), Y(36)), (X(44), Y(36), X(52), Y(12), X(34), Y(0)), (X(12), Y(8), X(-12), Y(8), X(-34), Y(0))], ('l', X(-50), Y(40), X(46), Y(0), .6, .36, .2), 3, True); p.poly([(X(-2), Y(36)), (X(2), Y(46))], None, 4, False)
    elif k == 'flowers':
        for i, a in enumerate((-38, -20, 0, 20, 38)):
            fx, fy = X(a), Y(12-abs(a)*.32); r = (8 if i % 2 else 10)*u
            for q in range(5): t = q*2*math.pi/5-.3; p.el(fx+math.cos(t)*r*.8, fy+math.sin(t)*r*.8, r*.58, r*.58, 1 if i % 2 == 0 else .6, 2)
            p.el(fx, fy, r*.42, r*.42, .1, 0)
    elif k == 'sleuth':
        p.path([(X(-36), Y(4)), (X(-34), Y(44), X(34), Y(44), X(36), Y(4))], ('l', X(-36), 0, X(36), 0, .9, .74, .4), 3, True); p.path([(X(-36), Y(5)), (X(-50), Y(4), X(-58), Y(-1), X(-56), Y(-4)), (X(-40), Y(-2), X(-20), Y(4), X(0), Y(5)), (X(20), Y(4), X(40), Y(-2), X(56), Y(-4)), (X(58), Y(-1), X(50), Y(4), X(36), Y(5))], .4, 3, True)
        for a in (-18, 0, 18): p.path([(X(a), Y(6)), (X(a*.9), Y(20), X(a*.6), Y(30), X(0), Y(35))], None, 1.6)
        p.arc(x, Y(14), 34*u, 7*u, 190, 350, 1.6); p.el(X(-6), Y(38), 6*u, 4*u, .3, 2); p.el(X(6), Y(38), 6*u, 4*u, .3, 2)
    elif k == 'party':
        p.poly([(X(-24), Y(2)), (X(4), Y(60)), (X(28), Y(4))], 1, 3); 
        for a0, a1 in ((14, 6), (32, 24), (47, 40)): w = lambda h: 26*(1-h/60); p.poly([(X(-w(a0)+a0*.06), Y(a0)), (X(w(a0)+a0*.06), Y(a0)), (X(w(a1)+a1*.06), Y(a1)), (X(-w(a1)+a1*.06), Y(a1))], .3, 0)
        for q in range(7): t = q*2*math.pi/7; p.poly([(X(4), Y(60)), (X(4)+math.cos(t)*9*u, Y(60)+math.sin(t)*9*u)], None, 3, False)
    elif k == 'crown':
        p.poly([(X(-34), Y(2)), (X(-40), Y(38)), (X(-20), Y(22)), (X(0), Y(46)), (X(20), Y(22)), (X(40), Y(38)), (X(34), Y(2))], ('l', X(-38), 0, X(38), 0, 1, .85, .5), 3); p.poly([(X(-35), Y(9)), (X(35), Y(9))], None, 2, False)
        for a, h in ((-40, 40), (0, 48), (40, 40)): p.el(X(a), Y(h), 4.5*u, 4.5*u, .1, 0)
        for a in (-18, 0, 18): p.poly([(X(a), Y(20)), (X(a+4), Y(15)), (X(a), Y(10)), (X(a-4), Y(15))], .1, 0)
    elif k == 'santa':
        p.path([(X(-34), Y(6)), (X(-24), Y(46), X(10), Y(60), X(46), Y(34)), (X(30), Y(34), X(30), Y(20), X(34), Y(6))], ('l', X(-30), Y(56), X(36), Y(8), .7, .42, .24), 3, True); p.rect(X(-40), Y(12), 80*u, 14*u, 1, 3, 7*u); p.el(X(49), Y(30), 9*u, 9*u, 1, 3)
    elif k == 'space':
        p.path([(X(-40), Y(0)), (X(-36), Y(40), X(36), Y(40), X(40), Y(0)), (X(14), Y(6), X(-14), Y(6), X(-40), Y(0))], ('l', X(-36), 0, X(38), 0, 1, 1, .5), 3, True); p.rect(X(-10), Y(30), 20*u, 12*u, .3, 2, 3); p.poly([(X(0), Y(31)), (X(0), Y(48))], None, 3, False); p.star(X(0), Y(54), 8*u, 0)
        p.path([(X(-39), Y(8)), (X(-14), Y(14), X(14), Y(14), X(39), Y(8))], None, 2)
    elif k == 'headphones':
        p.arc(x, Y(-14), 50*u, 46*u, 198, 342, 8*u); 

SEATS = ['books', 'cushion', 'cup', 'pumpkin', 'toad']
def split(st, kind): R, hy = headc(st); return int(hy - R*(.60 if kind != 'ink' else .64))

# ---------------------------------------------------------------- the sleep screen, 480 x 800
def night_top(winter):
    p = P(480, 330); p.rect(0, 0, 480, 330, .10, 0)
    p.el(408, 58, 30, 30, 1, 0); p.el(394, 50, 27, 27, .10, 0)
    import random; g = random.Random(7)
    for _ in range(46):
        x, y = g.randrange(480), g.randrange(330)
        if abs(x-240) < 205 and 78 < y < 262 or math.hypot(x-408, y-58) < 45: continue
        (p.el(x, y, 2.6, 2.6, 1, 0) if winter else p.star(x, y, g.choice((4, 5, 7)), 1, 0, 4, .32))
    cl = [(96, 150, 56), (150, 122, 52), (222, 112, 58), (300, 118, 56), (366, 146, 58), (330, 190, 52), (250, 200, 52), (168, 200, 54), (110, 186, 46)]
    def cloud(q):
        for a, b, r in cl: q.el(a, b, r, r, 1, 0)
        q.rect(96, 104, 280, 116, 1, 0)
        for a, b, r in ((196, 272, 14), (214, 298, 9), (226, 317, 5)): q.el(a, b, r, r, ('r', a, b, r, a-r*.3, b-r*.3, 1, 1, .6), 0)
    g = put(p.gray(), cloud, cast=None, body=.42, w=480, h=330)
    return g
def _ss(a, b, v): v = min(1, max(0, (v-a)/(b-a))); return v*v*(3-2*v)
def cloth(t, s):
    """the quilt: t across (-1..1), s down (0..1) -> x, y, height. It lies over the sleeper, turns over the edges of the
    mattress and hangs down at both sides"""
    s = max(0, s); a = abs(t); g = 1 if t > 0 else -1; edge = .70
    flat, over = min(a, edge)/edge, _ss(edge-.10, 1, a)
    hw = 146+34*s
    x = 240+g*(hw*flat+(30+14*s)*max(0, a-edge)/(1-edge))
    lump = 34*math.exp(-(t/.36)**2)*(1-.55*s) + 12*math.exp(-((a-.17)/.10)**2)*math.exp(-((s-.86)/.16)**2)     # the body, and two feet
    fold = 0 if a < edge else 5*math.sin(s*15+g)*over
    return x+g*fold, 262+122*s**1.12-lump+112*over*(1-.25*s), lump-60*over
def quilt(p):
    c = p.c; NT, NS, K = 10, 4, 8
    def tone(t, s, u, v, f):                                    # light from the upper right, and every patch is stuffed
        slope = (cloth(t+.04, s)[2]-cloth(t-.04, s)[2])/10
        puff = .30*max(0, abs(u-.44)*2-.55)+.26*max(0, v-.55)
        side = _ss(.66, .82, abs(t))*(.30 if t < 0 else .16)+.12*_ss(.8, 1, abs(t))
        return max(.21, min(1, f-puff-side-max(0, slope)*.12))
    for i in list(range(0, NT//2))+list(range(NT-1, NT//2-1, -1)):
        for j in range(NS):
            f = (1, .80, .97, .68)[(i*3+j*2) % 4]
            for q in range(K):
                for r in range(K):
                    e = .012
                    P4 = [cloth(-1+2*(i+(q+a)/K)/NT, (j+(r+b)/K)/NS)[:2] for a, b in ((-e, -e), (1+e, -e), (1+e, 1+e), (-e, 1+e))]
                    u, v = (q+.5)/K, (r+.5)/K
                    p.poly(P4, tone(-1+2*(i+u)/NT, (j+v)/NS, u, v, f), 0)
            tt, ss = -1+2*(i+.5)/NT, (j+.5)/NS                  # a heart, a star or three knots, lying on the cloth
            o = cloth(tt, ss); a = cloth(tt+.05, ss); b = cloth(tt, ss+.06); w = 2/NT/.05; h = 1/NS/.06
            ax, ay, bx, by = (a[0]-o[0])*w/30, (a[1]-o[1])*w/30, (b[0]-o[0])*h/26, (b[1]-o[1])*h/26
            c.save(); c.transform(C.Matrix(ax, ay, bx, by, o[0], o[1])); k = (i+j*2) % 4
            if k == 0: p.heart(0, 0, 8, .1)
            elif k == 1: p.star(0, 0, 10, .1)
            elif k == 2:
                for n in (-8, 0, 8): p.el(n, 0, 2.3, 2.3, .1, 0)
            c.restore()
    seam = lambda pts, lw: p.poly(pts, None, lw, False)
    for i in range(NT+1): seam([cloth(-1+2*i/NT, s/30)[:2] for s in range(31)], 2.6 if i in (0, NT) else 1.9)
    for j in range(1, NS+1): seam([cloth(-1+t/40, j/NS)[:2] for t in range(81)], 1.9)
    c.set_dash([5, 4])                                      # the stitches, just inside each seam
    for i in range(NT):
        for d in (.11, .89): seam([cloth(-1+2*(i+d)/NT, s/30)[:2] for s in range(31)], 1)
    for j in range(NS):
        for d in (.11, .89): seam([cloth(-1+t/40, (j+d)/NS)[:2] for t in range(81)], 1)
    c.set_dash([])
def sheet(p):                                                   # the linen, turned back over the quilt's top edge
    top = [cloth(-1+t/40, 0) for t in range(81)]
    up = [(x, y-10) for x, y, _ in top]; low = [(x+(2 if x > 240 else -2), y+17+2*math.sin(k*.5)) for k, (x, y, _) in enumerate(top)]
    n = len(up); p.poly(up+low[::-1], 1, 3); m = lambda q, r, w: (q[0]+(r[0]-q[0])*w, q[1]+(r[1]-q[1])*w)
    for k in range(0, n-1):                                     # it rolls away from the light
        a, b, e, f = up[k], up[k+1], low[k], low[k+1]; g = .15*_ss(.68, .9, abs(k-40)/40)
        for w0, w1, v in ((.10, .5, 1), (.5, .72, .88), (.72, .93, .66)): p.poly([m(a, e, w0), m(b, f, w0), m(b, f, w1), m(a, e, w1)], v-g, 0)
    for k in (9, 19, 30, 52, 62, 71): p.poly([(up[k][0], up[k][1]+5), (low[k][0]+3, low[k][1]-5)], None, 1.3, False)
def post(p, x, y, h, w=18):
    p.rect(x-w/2, y, w, h, ('l', x-w/2, 0, x+w/2, 0, .34, .72, .42, .22), 3, 4); p.rect(x-w/2-3, y+10, w+6, 6, ('l', x-w/2, 0, x+w/2, 0, .5, 1, .3), 2, 2)
    p.el(x, y-9, 13, 13, ('r', x, y-9, 13.5, x+4, y-14, 1, .82, .55, .28), 3)
def headboard(p):
    p.path([(62, 380), (62, 96), (62, 20, 418, 20, 418, 96), (418, 380)], ('l', 62, 0, 418, 0, .36, .55, .66, .5), 4, True)
    p.path([(82, 380), (82, 104), (84, 42, 396, 42, 398, 104), (398, 380)], ('l', 82, 60, 398, 300, .92, .82, .62), 3, True)
    for x in range(114, 390, 36):                               # boards, each with a dark groove
        y = 58+((x-240)/158)**2*44; p.poly([(x, y+4), (x, 260)], None, 2.2, False); p.c.set_source_rgb(1, 1, 1); p.c.set_line_width(1.6); p.c.move_to(x+2.6, y+5); p.c.line_to(x+2.6, 260); p.c.stroke()
    p.el(240, 40, 24, 13, ('r', 240, 40, 25, 247, 34, 1, .8, .5), 2.5); p.heart(240, 40, 7, .1)
def pillow(p):
    p.path([(106, 220), (92, 150, 122, 128, 176, 134), (220, 128, 262, 128, 306, 134), (362, 128, 390, 150, 374, 220), (330, 236, 150, 236, 106, 220)], ('r', 240, 186, 172, 292, 150, 1, 1, .93, .62), 3.5, True)
    for q in ([(118, 156), (140, 162), (152, 176)], [(364, 152), (342, 160), (332, 174)], [(120, 206), (140, 200), (150, 190)], [(362, 206), (344, 200), (334, 190)]): p.smooth(q, None, 1.8)
def sleeper(p, kind, st, what):
    c = p.c; c.save()
    if what == 'bed':
        R, hy = headc(st); k = 1.5+.1*(4-st); c.translate(240-CX*k, 190-hy*k); c.scale(k, k); KIND[kind](p, st, 'nap')
        b = hy-R*.72; u = R/50; X = lambda a: CX+a*u; Y = lambda a: b-a*u                                  # a nightcap
        p.path([(X(-34), Y(4)), (X(-30), Y(44), X(10), Y(52), X(56), Y(16)), (X(62), Y(6), X(66), Y(-4), X(66), Y(-12)), (X(50), Y(6), X(38), Y(12), X(34), Y(4))], ('l', X(-30), Y(0), X(40), Y(46), .26, .5, .78), 3, True)
        p.path([(X(8), Y(44)), (X(20), Y(34), X(26), Y(24), X(28), Y(12))], None, 1.6)
        p.rect(X(-40), Y(10), 80*u, 13*u, ('l', 0, Y(10), 0, Y(-3), 1, 1, .6), 3, 6*u); p.el(X(67), Y(-17), 8*u, 8*u, ('r', X(67), Y(-17), 8.5*u, X(70), Y(-14), 1, .95, .55), 3)
    elif what == 'egg': c.translate(240-CX*1.5, 262-BASE*1.5); c.scale(1.5, 1.5); egg(p, kind, 0)
    else: c.translate(240-CX*1.35, 280-BASE*1.35); c.scale(1.35, 1.35); hiding(p, kind)
    c.restore()
def foot(p):                                                    # the foot of the bed, nearest to you
    p.path([(34, 396), (34, 372), (120, 346, 360, 346, 446, 372), (446, 396)], ('l', 0, 350, 0, 394, .9, .62, .4), 3.5, True)
    p.path([(44, 380), (130, 357, 350, 357, 436, 380)], None, 1.6)
def bed(kind, st, what):
    S_ = dict(w=480, h=470)
    p = P(480, 470); p.rect(0, 0, 480, 356, .10, 0); p.rect(0, 352, 480, 118, ('l', 0, 352, 0, 392, .25, .5), 0)
    for x in range(-300, 800, 70): p.poly([(240+(x-240)*.7, 352), (x, 392)], None, 1.4, False)
    p.poly([(0, 352), (480, 352)], None, 3, False)
    for x, y in ((24, 30), (452, 60), (36, 120), (440, 150)): p.star(x, y, 4, 1, 0, 4, .32)
    g = put(p.gray(), headboard, body=0, cast=None, **S_)
    for x in (62, 418): g = put(g, post, x, 206, 180, cast=(-6, 4, .3), body=0, **S_)
    g = put(g, pillow, cast=(-8, 8, .42), body=0, **S_)
    g = put(g, sleeper, kind, st, what, cast=(-9, 8, .38), body=.05, **S_)
    g = put(g, quilt, cast=(-5, -9, .30), body=0, **S_)
    g = put(g, sheet, cast=(-2, 9, .45), body=0, **S_)
    g = put(g, foot, cast=(0, -8, .34), body=0, **S_)
    for x in (34, 446): g = put(g, post, x, 338, 60, 20, cast=(-6, 0, .3), body=0, **S_)
    p = P(480, 470, True); p.rect(-4, 392, 488, 90, 1, 0); p.poly([(0, 392), (480, 392)], None, 3, False); a, m = p.layer()
    return np.where(m, a, g)

def portrait(kind, st):
    p = P(480, 400)
    c = p.c; c.save(); k = .74 if st else 1; c.translate(66-CX*k if st else 70-CX, 332-332*k); c.scale(k, k)
    if st == 0: egg(p, kind, 0)
    else: KIND[kind](p, st, 'pet' if st == 9 else 'idle')
    c.restore(); a = p.gray(); return a[172:334, 0:140]

def icon():
    p = P(96, 96); c = p.c; p.rect(0, 0, 96, 96, 0, 0, 16)
    for s in (-1, 1): p.path([(48+s*13, 24), (48+s*15, 14, 48+s*20, 10, 48+s*25, 11)], None, 3, ) if False else None
    c.set_source_rgb(1, 1, 1); c.set_line_width(3.5)
    for s in (-1, 1): c.move_to(48+s*11, 24); c.curve_to(48+s*12, 14, 48+s*17, 10, 48+s*22, 11); c.stroke(); c.arc(48+s*23, 11, 4, 0, 7); c.fill()
    p.el(48, 43, 29, 25, 1, 0)
    for s in (-1, 1): p.el(48+s*12, 43, 10, 10, 1, 3.4); p.el(48+s*12, 43, 4.4, 5.4, 0, 0); p.el(48+s*12-1.6, 41, 1.7, 1.7, 1, 0)
    p.poly([(46, 42), (50, 42)], None, 3, False); p.arc(48, 55, 5, 4, 15, 165, 2.6)
    for s in (-1, 1): p.path([(48, 72), (48+s*12, 65, 48+s*24, 67, 48+s*34, 70), (48+s*34, 88), (48+s*24, 85, 48+s*12, 83, 48, 90)], 1, 0, True)
    c.set_source_rgb(0, 0, 0); c.set_line_width(3); c.move_to(48, 72); c.line_to(48, 90); c.stroke()
    for s in (-1, 1):
        for q in (0, 7): c.set_line_width(2); c.move_to(48+s*7, 74+q-1); c.line_to(48+s*28, 72+q); c.stroke()
    return Image.fromarray((p.gray() > .5).astype(np.uint8)*255)
