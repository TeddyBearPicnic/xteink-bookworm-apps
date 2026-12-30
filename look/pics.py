"""The bookworm on empty pages, 240 x 170, drawn with the tools and the light of its own room:  python look/pics.py"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, f'{HERE}/../src/bookworm/art')
from art import *
G = dict(w=240, h=170)


def at(p, fn, x, y, k, ox, oy, *a):
    c = p.c; c.save(); c.translate(x-ox*k, y-oy*k); c.scale(k, k); fn(p, *a); c.restore()


def calendar(p):
    p.rect(174, 104, 58, 54, ('l', 174, 104, 232, 158, 1, 1, .7), 3, 4); p.rect(174, 104, 58, 14, .25, 3, 4)
    for x in range(184, 230, 11):
        for y in (127, 137, 147): p.rect(x-3, y-3, 5, 5, .1 if (x, y) == (206, 137) else .6, 0)


def cards(p):
    for a, x in ((-.35, 26), (-.05, 42), (.28, 60)):
        c = p.c; c.save(); c.translate(x, 152); c.rotate(a); p.rect(-16, -54, 32, 50, ('l', -16, 0, 16, 0, 1, 1, .7), 3, 4); p.star(0, -29, 8, .1); c.restore()


def quotes(p):
    for x, s in ((36, 1), (204, -1)):
        for d in (-12, 12):
            p.el(x+d, 106, 9, 9, .1, 0); p.path([(x+d-s*8, 106), (x+d-s*8, 94, x+d-s*2, 86, x+d+s*8, 84)], None, 5)


def clock(p):
    for s in (-1, 1): p.el(204+s*17, 102, 9, 9, .3, 3); p.poly([(204+s*14, 150), (204+s*20, 160)], None, 5, False)
    p.el(204, 130, 27, 27, ('r', 204, 130, 28, 195, 120, 1, 1, .9, .5), 4); p.poly([(204, 130), (204, 114)], None, 4, False); p.poly([(204, 130), (216, 136)], None, 4, False)


def letter(p):
    p.rect(6, 118, 58, 38, ('l', 6, 118, 64, 156, 1, 1, .72), 3, 4)
    for y, w in ((128, 42), (137, 42), (146, 26)): p.poly([(14, y), (14+w, y)], None, 2, False)
def pencil(p):
    p.poly([(182, 154), (186, 138), (222, 72), (234, 79), (197, 145)], ('l', 200, 100, 214, 110, 1, .75, .4), 3); p.poly([(182, 154), (185, 144), (190, 148)], .1, 0); p.poly([(217, 82), (229, 89)], None, 3, False)


PICS = {'cal': ('lamp', calendar, 'none', 'idle'), 'cards': (cards, 'tea', 'party', 'pet'), 'globe': ('telescope', 'globe', 'none', 'idle'), 'look': ('stack', None, 'sleuth', 'idle'),
        'quote': (quotes, None, 'flowers', 'pet'), 'tbr': ('stack', 'fish', 'party', 'pet'), 'time': ('plant', clock, 'headphones', 'idle'), 'write': (letter, pencil, 'beret', 'idle')}
for name, (a, b, h, pose) in PICS.items():
    g = np.ones((170, 240)); p = P(240, 170, True); p.el(122, 160, 96, 7, .5, 0); t, m = p.layer(); g = np.where(m, t, g)
    for q, side, x, ox in ((a, left, 36, 62), (b, right, 208, 414)):
        if q: g = put(g, q, **G) if callable(q) else put(g, at, side, x, 160, .68, ox, 390, q, **G)
    g = put(g, at, worm, 116, 160, .80, CX, BASE, 3, pose, body=.06, **G)
    if h != 'none': g = put(g, at, hat, 116, 160, .80, CX, BASE, h, 'worm', 3, body=.1, cast=(3, 4, .4), **G)
    dots(g).save(f'{HERE}/pics/{name}.png', optimize=True)
