"""Ink and paint: draws the way hand-made cartoon films were made. Creatures get a line from a brush, thin where the
light falls and thick underneath, over flat paint with one shadow tone. Backgrounds are painted, softer and darker, so that
the creatures stand out. Everything is drawn four times as large and then turned into dots."""
import math, os, sys
import numpy as np, cairocffi as C
from PIL import Image
from scipy.ndimage import gaussian_filter
Z = 4; TAU = 2*math.pi
_r = np.random.default_rng(5); _n = lambda s, a=(1000, 1000): (lambda q: q/abs(q).max())(gaussian_filter(_r.standard_normal(a), s))
WX, WY = _n(38), _n(38)                                              # nothing drawn by hand is quite straight
STROKES = .6*_n((1.2, 9))+.4*_n((14, 30))                             # the brush marks in the painted backgrounds


def curve(p, closed=False, n=14):
    """a smooth line through the points"""
    p = np.asarray(p, float); m = len(p); g = (lambda i: p[i % m]) if closed else (lambda i: p[max(0, min(m-1, i))]); t = np.linspace(0, 1, n, endpoint=False)[:, None]; o = []
    for i in range(m if closed else m-1):
        a, b, c, d = g(i-1), g(i), g(i+1), g(i+2); o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.concatenate(o+([] if closed else [p[-1:]]))
def oval(x, y, rx, ry, rot=0, n=48, a0=0, a1=TAU):
    t = np.linspace(a0, a1, n, endpoint=a1-a0 < TAU-1e-6); a, b = rx*np.cos(t), ry*np.sin(t); return np.stack([x+a*math.cos(rot)-b*math.sin(rot), y+a*math.sin(rot)+b*math.cos(rot)], 1)
def dense(p, step, closed):
    q = np.concatenate([p, p[:1]]) if closed else p; o = []
    for a, b in zip(q, q[1:]): k = max(1, int(np.hypot(*(b-a))/step)); o.append(a+(b-a)*np.arange(k)[:, None]/k)
    return np.concatenate(o+([] if closed else [q[-1:]]))


class Ink:
    def __init__(s, w, h, bg=None):
        s.w, s.h = w, h; s.sf = C.ImageSurface(C.FORMAT_ARGB32, w*Z, h*Z); s.c = C.Context(s.sf); s.c.set_line_cap(C.LINE_CAP_ROUND); s.c.set_line_join(C.LINE_JOIN_ROUND); s.M = [np.array([[Z, 0, 0], [0, Z, 0]], float)]; s.lk = 1; s.wob = 1; s.dim = 1
        s.c.set_source_rgb(1, 1, 1); s.c.paint()
        if bg is not None: s.load(bg)
    def save(s): s.sf.flush(); return bytes(s.sf.get_data())
    def load(s, b): s.sf.flush(); s.sf.get_data()[:] = b; s.sf.mark_dirty()
    # where things are
    def at(s, x=0, y=0, k=1, rot=0, flip=False): return _At(s, x, y, k, rot, flip)
    def pts(s, p):
        m = s.M[-1]; q = np.asarray(p, float)@m[:, :2].T+m[:, 2]
        if s.wob: i, j = np.clip(q[:, 1]/Z+60, 0, 999).astype(int), np.clip(q[:, 0]/Z+100, 0, 999).astype(int); q = q+np.stack([WX[i, j], WY[i, j]], 1)*2.2*Z*s.wob
        return q
    @property
    def k(s): m = s.M[-1]; return math.sqrt(abs(np.linalg.det(m[:, :2])))/Z
    def _path(s, q, closed=True):
        s.c.new_path(); s.c.move_to(*q[0]); [s.c.line_to(*v) for v in q[1:]]; s.c.close_path() if closed else None
    def _tone(s, v, a=1):
        if isinstance(v, tuple):
            k, x0, y0, x1, y1, *t = v; a0, a1 = (np.asarray([(x0, y0), (x1, y1)] if k == 'l' else [(x0, y0), (x0, y0)], float)@s.M[-1][:, :2].T+s.M[-1][:, 2])
            g = C.LinearGradient(*a0, *a1) if k == 'l' else C.RadialGradient(*a0, x1*s.k*Z, *a0, y1*s.k*Z)
            for i, q in enumerate(t): g.add_color_stop_rgba(i/(len(t)-1), q, q, q, a)
            s.c.set_source(g)
        else: s.c.set_source_rgba(v, v, v, a)
    def ink_(s, q, lw, closed, taper=0, col=0.0):
        """one pull of the brush"""
        q = dense(q, 2.0, closed); n = len(q)
        if n < 2: return
        d = np.roll(q, -1, 0)-np.roll(q, 1, 0)
        if not closed: d[0], d[-1] = q[1]-q[0], q[-1]-q[-2]
        d /= np.maximum(1e-6, np.hypot(d[:, 0], d[:, 1]))[:, None]; nr = np.stack([d[:, 1], -d[:, 0]], 1)
        if closed:
            if np.sum(q[:, 0]*np.roll(q[:, 1], -1)-np.roll(q[:, 0], -1)*q[:, 1]) < 0: nr = -nr
            f = .62+.75*np.clip(nr@np.array((.5, .87)), 0, 1)
        else:
            t = np.linspace(0, 1, n); f = np.ones(n)*(.85+.25*np.abs(d[:, 0]))
            if taper: f *= (np.minimum(1, np.sin(np.pi*np.clip(t, .02, .98)))**.6 if taper == 1 else np.clip(1-t, .08, 1)**.7 if taper == 2 else np.clip(t, .08, 1)**.7)*1.1
        if closed: f = np.stack([np.roll(f, j) for j in range(-6, 7)]).mean(0)
        s.c.set_source_rgb(col, col, col); w = lw*Z*s.lk*f; a = q; b = np.roll(q, -1, 0)
        for i in range(n if closed else n-1): s.c.set_line_width(max(.6, w[i])); s.c.move_to(*a[i]); s.c.line_to(*b[i]); s.c.stroke()
    def shape(s, p, fill=1.0, lw=3, sh=None, col=0.0, a=1):
        """paint inside a closed line, then ink it. sh = (dx, dy, tone): the same shape moved leaves the shadow uncovered"""
        q = s.pts(p)
        if fill is not None:
            s._path(q); s._tone(fill if sh is None else sh[2], a)
            if sh is None: s.c.fill()
            else:
                s.c.save(); s.c.clip_preserve(); s.c.fill(); m = s.M[-1]; o = np.array(sh[:2])@m[:, :2].T; s._path(q+o); s._tone(fill); s.c.fill(); s.c.restore()
        if lw: s.ink_(q, lw, True, col=col)
    def line(s, p, lw=2.4, taper=1, col=0.0, smooth=True): s.ink_(s.pts(curve(p) if smooth else p), lw, False, taper, col)
    def oval(s, x, y, rx, ry, fill=1.0, lw=3, rot=0, sh=None): s.shape(oval(x, y, rx, ry, rot), fill, lw, sh)
    def blob(s, p, fill=1.0, lw=3, sh=None): s.shape(curve(p, True), fill, lw, sh)
    def limb(s, p, r0, r1, fill, lw=3, sh=None, n=16, mid=None, tip=True):
        """an arm, a tail or a tentacle: thick at one end, thin at the other"""
        c = curve(p, n=n); t = np.linspace(0, 1, len(c)); r = r0+(r1-r0)*t if mid is None else np.interp(t, (0, .5, 1), (r0, mid, r1)); d = np.gradient(c, axis=0); d /= np.maximum(1e-9, np.hypot(d[:, 0], d[:, 1]))[:, None]; nn = np.stack([d[:, 1], -d[:, 0]], 1)
        q = s.pts(c); k = s.k*Z; w = lw*Z*s.lk; o = np.array((.35, .6))*w*.34; X = s.c
        def run(z, g, v):
            if isinstance(v, tuple): s._tone(v)
            else: X.set_source_rgb(v, v, v)
            m = len(z) if tip else len(z)-2
            for i in range(m-1): X.set_line_width(max(1, 2*g[i])); X.move_to(*z[i]); X.line_to(*z[i+1]); X.stroke()
        if lw: run(q+o*.5, r*k+w*.46, 0)
        if sh: run(q, r*k-w*.40, sh[2]); run(q+np.array(sh[:2])@s.M[-1][:, :2].T*.45, np.maximum(1, (r*k-w*.40)*.74), fill)
        else: run(q, r*k-w*.40, fill)
        return c, nn, r
    def shadow(s, x, y, rx, ry, a=.42): s._path(s.pts(oval(x, y, rx, ry))); s.c.set_source_rgba(0, 0, 0, a); s.c.fill()
    def clip(s, p): return _Clip(s, p)
    def heart(s, x, y, r, fill=0.0, lw=0, rot=0):
        t = np.linspace(0, TAU, 50, endpoint=False); a, b = r*np.sin(t)**3, -r/16*(13*np.cos(t)-5*np.cos(2*t)-2*np.cos(3*t)-np.cos(4*t)); s.shape(np.stack([x+a*math.cos(rot)-b*math.sin(rot), y+a*math.sin(rot)+b*math.cos(rot)], 1), fill, lw)
    def star(s, x, y, r, fill=0.0, lw=0, n=5, k=.45, rot=0): s.shape([(x+math.sin(i*math.pi/n+rot)*(r if i % 2 == 0 else r*k), y-math.cos(i*math.pi/n+rot)*(r if i % 2 == 0 else r*k)) for i in range(2*n)], fill, lw)
    def text(s, x, y, t, px, col=0.0, font='Liberation Serif', rot=0, bold=True):
        c = s.c; m = s.M[-1]; k = s.k*Z; c.save(); c.translate(*(np.array((x, y))@m[:, :2].T+m[:, 2])); c.rotate(rot+math.atan2(m[1, 0], m[0, 0])); c.select_font_face(font, C.FONT_SLANT_ITALIC if font.endswith('Serif') else C.FONT_SLANT_NORMAL, C.FONT_WEIGHT_BOLD if bold else C.FONT_WEIGHT_NORMAL); c.set_font_size(px*k); e = c.text_extents(t); c.set_source_rgb(col, col, col); c.move_to(-e[2]/2-e[0], 0); c.show_text(t); c.restore(); c.new_path()
    def tones(s, paint=.05):
        """tones 0..1, and where the ink is. Ink is never mixed with the paint next to it"""
        s.sf.flush(); a = np.frombuffer(s.sf.get_data(), np.uint8).reshape(s.h*Z, s.w*Z, 4)[:, :, 0].astype(float)/255; q = a.reshape(s.h, Z, s.w, Z).transpose(0, 2, 1, 3).reshape(s.h, s.w, Z*Z)
        k = q < .13; n = k.sum(2); t = np.where(n < Z*Z, (q*~k).sum(2)/np.maximum(1, Z*Z-n), 0)
        if paint: b = STROKES[:s.h, :s.w]*paint*4; t = np.where((t > .16) & (t < .93), np.clip(t+b*(1-abs(2*t-1)*.5), .10, .97), t)
        return t, n >= Z*Z*.42
    # the calls of the older drawings (furniture and hats), in the new hand
    def el(s, x, y, rx, ry, fill=1.0, lw=3, rot=0, a0=0, a1=TAU): s.shape(oval(x, y, rx, ry, rot), s._f(fill), lw*.8) if a1-a0 > TAU-.01 else s.ink_(s.pts(oval(x, y, rx, ry, rot, 30, a0, a1)), lw*.85, False, 1)
    def arc(s, x, y, rx, ry, a0, a1, lw=3): s.el(x, y, rx, ry, None, lw, 0, math.radians(a0), math.radians(a1))
    def _f(s, f):
        if not isinstance(f, tuple): return f if f is None or f < .2 else f*s.dim
        if s.dim != 1: f = tuple(f[:5 if f[0] == 'l' else 6])+tuple(v if v < .2 else v*s.dim for v in f[5 if f[0] == 'l' else 6:])
        t = [v for v in (f[5:] if f[0] == 'l' else f[6:])]; m = sum(t)/len(t); t = [m+(v-m)*.62 for v in t]
        return ('l', *f[1:5], *t) if f[0] == 'l' else ('r', f[4], f[5], 0, f[3]*1.25, *t)
    def poly(s, p, fill=1.0, lw=3, close=True):
        if fill is not None or close: s.shape(p, s._f(fill), lw*.8)
        else: s.ink_(s.pts(p), lw*.85, False, 0)
    def rect(s, x, y, w, h, fill=1.0, lw=3, r=0):
        r = min(r, w/2, h/2); p = [(x, y), (x+w, y), (x+w, y+h), (x, y+h)] if not r else np.concatenate([oval(a, b, r, r, 0, 7, t, t+math.pi/2) for a, b, t in ((x+w-r, y+r, -math.pi/2), (x+w-r, y+h-r, 0), (x+r, y+h-r, math.pi/2), (x+r, y+r, math.pi))]); s.shape(dense(np.asarray(p, float), 6, True), s._f(fill), lw*.8)
    def path(s, d, fill=1.0, lw=3, close=False):
        o = [np.array([d[0]], float)]; t = np.linspace(0, 1, 18)[1:, None]
        for q in d[1:]:
            a = o[-1][-1]
            if len(q) == 2: o.append(np.array([q], float))
            else: b, c, e = map(np.array, (q[:2], q[2:4], q[4:])); o.append((1-t)**3*a+3*(1-t)**2*t*b+3*(1-t)*t*t*c+t**3*e)
        p = np.concatenate(o)
        if close or fill is not None: s.shape(p, s._f(fill), lw*.8)
        else: s.ink_(s.pts(p), lw*.85, False, 0)
    def smooth(s, p, fill=None, lw=3, close=False):
        if close or fill is not None: s.shape(curve(p, True), s._f(fill), lw*.8)
        else: s.ink_(s.pts(curve(p)), lw*.85, False, 1)


class _At:
    def __init__(s, i, x, y, k, rot, flip): s.i = i; c, n = math.cos(rot)*k, math.sin(rot)*k; f = -1 if flip else 1; s.m = np.array([[c*f, -n, x], [n*f, c, y]])
    def __enter__(s): a = s.i.M[-1]; s.i.M.append(np.column_stack([a[:, :2]@s.m[:, :2], a[:, :2]@s.m[:, 2]+a[:, 2]])); return s.i
    def __exit__(s, *a): s.i.M.pop()
class _Clip:
    def __init__(s, i, p): s.i, s.p = i, p
    def __enter__(s): s.i.c.save(); s.i._path(s.i.pts(s.p)); s.i.c.clip()
    def __exit__(s, *a): s.i.c.restore(); s.i.c.new_path()


def bits(t, e, seed=1):
    """to black and white dots; the error of each dot goes to its neighbours, lines stay whole"""
    h, w = t.shape; t = np.clip(t, 0, 1); rng = np.random.default_rng(seed); q = [[*r, 0, 0, 0] for r in (t+rng.uniform(-.05, .05, t.shape)*((t > .02) & (t < .98))).tolist()]+[[0]*(w+3)]*2; q = [list(r) for r in q]; line = e.tolist(); out = np.zeros((h, w), np.uint8); T = t.tolist()
    for y in range(h):
        d = 1 if y % 2 == 0 else -1; row, r1 = q[y], q[y+1]; o = out[y]; ln = line[y]; tt = T[y]
        for x in (range(w) if d == 1 else range(w-1, -1, -1)):
            if ln[x]: continue
            g = tt[x]
            if g >= .985: o[x] = 1; continue
            if g <= .02: continue
            v = row[x]; b = v > .5; o[x] = b; r = (v-b)*.94; row[x+d] += r*7/16; r1[x-d] += r*3/16; r1[x] += r*5/16; r1[x+d] += r/16
    return Image.fromarray(out*255).convert('1', dither=0)
