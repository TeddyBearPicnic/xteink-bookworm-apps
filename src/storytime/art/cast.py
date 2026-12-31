"""Who is in the stories: animals inked and painted with the brush of Bookworm's room. A creature stands with its feet at
(x, y); one unit is about half a head. Hands are given as points, so that anybody can hold anything."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '../../bookworm/art')); sys.path.insert(0, os.path.join(HERE, '../../../look'))
from cels import *
import pets
cat_pts = lambda *a: np.concatenate([np.asarray(q, float) for q in a])

SKIN = dict(dragon=.70, raccoon=.62, hippo=.66, penguin=.13, fox=.56, badger=.40, duck=1.0, seal=.52, bear=1.0, tortoise=.74)
def look(p, kind, y, mood, gap=.33, rx=.22, ry=.32, skin=1.0, at=(.03, .05)):
    """the eyes and brows; moods: happy, joy, worry, cross, oh, sleep, hold"""
    ink = 1.0 if kind in ('raccoon', 'badger') else 0
    if mood in ('joy', 'sleep'):
        for s in (-1, 1): u = -1 if mood == 'joy' else 1; p.line([(s*gap-rx*1.2, y-u*.08), (s*gap-rx*.45, y+u*.10), (s*gap+rx*.45, y+u*.10), (s*gap+rx*1.2, y-u*.08)], 4.2, 1, ink)
    elif mood == 'hold':
        for s in (-1, 1): p.line([(s*(gap+.17), y-.14), (s*(gap-.10), y), (s*(gap+.17), y+.13)], 4, 0, ink, smooth=False)
    else:
        r = dict(oh=1.22, worry=1.08).get(mood, 1.0)
        for s in (-1, 1):
            e = oval(s*gap, y, rx*r, ry*r); p.shape(e, 1.0, 2.6); d = .60 if mood != 'oh' else .42
            p.oval(s*gap+at[0], y+at[1], rx*d, ry*d*.95, 0, 0); p.oval(s*gap+at[0]-rx*.22, y+at[1]-ry*.26, rx*.2, ry*.18, 1.0, 0)
    b = dict(happy=(-.02, -.05, 0), joy=(-.06, -.12, -.03), worry=(-.20, -.12, .02), cross=(.10, .02, -.12), oh=(-.16, -.22, -.14), sleep=(0, .02, 0), hold=(.12, .0, -.10))[mood]
    dark = skin < .3
    for s in (-1, 1): p.line([(s*(gap-.19), y-ry-.14+b[0]), (s*gap, y-ry-.17+b[1]), (s*(gap+.20), y-ry-.10+b[2])], 4, 1, 1.0 if dark else 0)
def mouth(p, y, mood, w=.34, x=0):
    with p.at(x, 0):
        if mood == 'happy': p.line([(-w, y-.06), (-w*.4, y+.08), (w*.4, y+.08), (w, y-.06)], 3.2, 1)
        elif mood == 'joy':
            m = cat_pts(curve([(-w, y-.08), (0, y-.02), (w, y-.08)]), curve([(w, y-.08), (w*.6, y+.24), (0, y+.32), (-w*.6, y+.24), (-w, y-.08)])); p.shape(m, .05, 3)
            with p.clip(m): p.oval(0, y+.32, w*.6, .16, .7, 0)
        elif mood in ('worry', 'cross'): p.line([(-w*.7, y+.10), (0, y-.02), (w*.7, y+.10)], 3.2, 1)
        elif mood == 'oh': p.oval(0, y+.06, w*.38, .17, .05, 2.4)
        elif mood == 'hold': p.line([(-w*.6, y+.03), (-w*.2, y-.03), (w*.2, y+.05), (w*.6, y)], 3.4, 1)
        elif mood == 'sleep': p.oval(0, y+.05, w*.22, .08, .05, 2)
def arm(p, sx, sy, hx, hy, f, r=.15, bend=.2):
    mx, my = (sx+hx)/2+(.25 if hx > sx else -.25)*bend*2, (sy+hy)/2+bend; p.limb([(sx, sy), (mx, my), (hx, hy)], r, r*.86, f, 3); p.oval(hx, hy, r*1.25, r*1.15, f, 2.8)

def critter(p, kind, x, y, k=44, mood='happy', L=(-1.0, -1.35), R=(1.0, -1.35), flip=False, rot=0, at=(.03, .05), tail=True, front=None, old=False, sit=False, body=True):
    """kind at (x, y), its feet on the ground. L, R: where its hands are (None: behind it). front(p): something it wears or holds"""
    f = SKIN[kind]; sh = lambda a=.16: (-a, -a*.4, max(.05, f*.64)); g = GEO[kind]
    if sit: L, R = (L and (L[0], L[1]+.35)), (R and (R[0], R[1]+.35))
    with p.at(x, y, k, rot, flip):
        if body: p.oval(0, .02, 1.05, .13, .72, 0)
        dy = .35 if sit else 0
        with p.at(0, dy):
            if tail and body:
                with p.at(0, 0, 1, 0, tail == -1): TAIL.get(kind, lambda p, f: None)(p, f)
            if body:
                for s in (-1, 1):                                         # feet
                    ft = .30 if kind in ('penguin', 'duck') else f; p.oval(s*g['leg'], -.10-dy*(1 if sit else 0), .34, .16, ft if kind not in ('penguin', 'duck') else .55, 3)
                if not sit: [p.shape([(s*g['leg']-.17, -.8), (s*g['leg']+.17, -.8), (s*g['leg']+.17, -.14), (s*g['leg']-.17, -.14)], f, 2.6) for s in (-1, 1)] if kind not in ('penguin', 'duck') else None
                if kind == 'tortoise': c = oval(.05, -1.30, 1.22, 1.12); p.shape(c, .40, 3.6, (-.14, -.1, .24)); [p.line([(math.cos(q)*.9+.05, -1.3+math.sin(q)*.8), (math.cos(q)*1.18+.05, -1.3+math.sin(q)*1.08)], 2.6, 0) for q in np.arange(-3.6, .7, .42)]
                b = g['w']; o = curve([(0, -2.25), (b*.62, -2.05), (b*.95, -1.35), (b*.86, -.58), (b*.4, -.30), (-b*.4, -.30), (-b*.86, -.58), (-b*.95, -1.35), (-b*.62, -2.05)], True); p.shape(o, f, 3.4, sh())
                with p.clip(o): p.oval(.04, -1.12, b*.60, .86, 1.0 if f < .9 else .93, 0 if f > .9 else 2.2)
                if kind == 'dragon': [p.line([(-b*.5, -1.62+i*.28), (0, -1.55+i*.28), (b*.52, -1.62+i*.28)], 1.8, 1) for i in range(4)]
            for h, s in ((L, -1), (R, 1)):
                if h and body: arm(p, s*g['w']*.72, -1.78, h[0], h[1], f if kind != 'penguin' else .13)
            with p.at(0, g['head']+(0 if body else 0)):
                HEAD[kind](p, f, mood, at)
                if old: SPEC(p)
            if front: front(p)
def SPEC(p):
    for s in (-1, 1): p.ink_(p.pts(oval(s*.34, -.08, .32, .30)), 3, True)
    p.line([(-.05, -.10), (.05, -.10)], 3, 0)

def ears(p, f, x, y, r, inner=.3): [(p.oval(s*x, y, r, r*1.05, f, 3.2), p.oval(s*x, y+.03, r*.52, r*.56, inner, 0)) for s in (-1, 1)]
def h_dragon(p, f, m, at):
    for s in (-1, 1): p.shape(curve([(s*.34, -.78), (s*.42, -1.12), (s*.66, -1.36), (s*.62, -1.02), (s*.62, -.66)], True), 1.0, 3); p.shape(cat_pts(curve([(s*.80, -.40), (s*1.22, -.62), (s*1.34, -.30)]), curve([(s*1.34, -.30), (s*1.14, -.16), (s*.86, -.02)])), f*.8, 3)
    p.shape([(-.13, -.90), (0, -1.28), (.13, -.90)], .3, 2.8); p.shape(curve([(0, -.98), (.62, -.80), (.90, -.28), (.86, .26), (.62, .62), (0, .76), (-.62, .62), (-.86, .26), (-.90, -.28), (-.62, -.80)], True), f, 3.6, (-.14, -.08, f*.66))
    p.oval(0, .34, .66, .40, min(1, f+.20), 2.6); [p.oval(s*.20, .15, .06, .07, 0, 0) for s in (-1, 1)]; look(p, 'dragon', -.20, m, at=at); mouth(p, .42, m, .40)
def h_raccoon(p, f, m, at):
    ears(p, f, .66, -.80, .30, .15); p.shape(curve([(0, -.92), (.60, -.80), (.98, -.18), (1.12, .22), (.70, .56), (0, .76), (-.70, .56), (-1.12, .22), (-.98, -.18), (-.60, -.80)], True), f, 3.6, (-.12, -.08, f*.66))
    for s in (-1, 1): p.blob([(s*.06, -.18), (s*.34, -.44), (s*.72, -.32), (s*.98, .10), (s*.62, .22), (s*.24, .12)], .10, 0); p.line([(s*.30, -.66), (s*.62, -.56), (s*.86, -.34)], 6, 1, 1.0)
    p.oval(0, .30, .44, .32, 1.0, 2.4); look(p, 'raccoon', -.10, m, .36, .21, .26, .9, at); p.oval(0, .14, .14, .10, 0, 0); mouth(p, .36, m, .26)
def h_hippo(p, f, m, at):
    ears(p, f, .58, -.86, .19, .4); p.shape(curve([(0, -.92), (.54, -.80), (.74, -.30), (.80, .2), (0, .6), (-.80, .2), (-.74, -.30), (-.54, -.80)], True), f, 3.6, (-.12, -.08, f*.66)); look(p, 'hippo', -.32, m, .30, .19, .26, at=at)
    p.shape(curve([(0, .02), (.66, .02), (1.06, .34), (.98, .74), (.5, .92), (0, .94), (-.5, .92), (-.98, .74), (-1.06, .34), (-.66, .02)], True), min(1, f+.14), 3.6, (-.12, -.06, f*.8)); [p.oval(s*.42, .20, .10, .075, .08, 0, s*.4) for s in (-1, 1)]; mouth(p, .58, m, .56)
    if m in ('happy', 'joy'): [p.shape([(s*.20-.09, .60), (s*.20+.09, .60), (s*.20+.08, .78), (s*.20-.08, .78)], 1.0, 2.2) for s in (-1, 1)]
def h_penguin(p, f, m, at):
    p.shape(curve([(0, -.98), (.60, -.82), (.88, -.22), (.80, .40), (.4, .72), (0, .78), (-.4, .72), (-.80, .40), (-.88, -.22), (-.60, -.82)], True), .13, 3.6); p.blob([(0, -.34), (.30, -.60), (.66, -.40), (.66, .16), (.36, .56), (0, .64), (-.36, .56), (-.66, .16), (-.66, -.40), (-.30, -.60)], 1.0, 0)
    look(p, 'penguin', -.14, m, .30, .18, .25, 1.0, at)
    if m in ('joy', 'oh'): p.shape(curve([(-.26, .14), (0, .02), (.26, .14), (.16, .42), (0, .50), (-.16, .42)], True), .5, 3); p.oval(0, .28, .13, .10, .05, 0)
    else: p.shape(curve([(-.26, .16), (0, .04), (.26, .16), (0, .38)], True), .5, 3); p.line([(-.2, .18), (0, .22), (.2, .18)], 2.4, 1)
def h_fox(p, f, m, at):
    for s in (-1, 1): p.shape(cat_pts(curve([(s*.28, -.72), (s*.58, -1.18), (s*.84, -1.46)]), curve([(s*.84, -1.46), (s*.98, -.96), (s*.90, -.42)])), f, 3.4); p.shape([(s*.50, -.82), (s*.80, -1.22), (s*.84, -.72)], .12, 0)
    p.shape(cat_pts(curve([(0, -.84), (.56, -.74), (.92, -.26), (1.22, .12)]), curve([(1.22, .12), (.70, .44), (.30, .70), (0, .82)]), curve([(0, .82), (-.30, .70), (-.70, .44), (-1.22, .12)]), curve([(-1.22, .12), (-.92, -.26), (-.56, -.74), (0, -.84)])), f, 3.6, (-.12, -.08, f*.66))
    for s in (-1, 1): p.shape(cat_pts(curve([(s*1.12, .12), (s*.60, .02), (s*.16, .24), (0, .30)]), [(0, .78)], curve([(0, .78), (s*.30, .66), (s*.70, .40), (s*1.12, .12)])), 1.0, 0)
    look(p, 'fox', -.22, m, .33, .19, .27, at=at); p.oval(0, .32, .16, .12, 0, 0); mouth(p, .56, m, .24)
def h_badger(p, f, m, at):
    ears(p, .12, .66, -.72, .22, 1.0); p.shape(curve([(0, -.90), (.58, -.76), (.86, -.20), (.70, .32), (.34, .70), (0, .80), (-.34, .70), (-.70, .32), (-.86, -.20), (-.58, -.76)], True), 1.0, 3.6, (-.12, -.06, .78))
    for s in (-1, 1): p.blob([(s*.18, -.80), (s*.50, -.74), (s*.60, -.20), (s*.42, .30), (s*.22, .36), (s*.16, -.2)], .10, 0)
    look(p, 'badger', -.18, m, .36, .19, .25, .9, at); p.oval(0, .34, .18, .13, 0, 0); mouth(p, .56, m, .24)
def h_duck(p, f, m, at):
    p.line([(0, -.86), (-.06, -1.14), (-.22, -1.22)], 4, 2); p.line([(.02, -.86), (.10, -1.10), (.24, -1.12)], 4, 2); p.oval(0, -.10, .76, .80, 1.0, 3.6, 0, (-.12, -.08, .80)); look(p, 'duck', -.24, m, .28, .17, .25, at=at)
    if m in ('joy', 'oh'): p.shape(curve([(-.50, .20), (0, .06), (.50, .20), (.30, .56), (0, .64), (-.30, .56)], True), .48, 3.2); p.oval(0, .38, .26, .13, .06, 0)
    else: p.shape(curve([(-.54, .24), (0, .06), (.54, .24), (.30, .44), (0, .48), (-.30, .44)], True), .48, 3.2); p.line([(-.40, .27), (0, .31), (.40, .27)], 2.4, 1)
def h_seal(p, f, m, at):
    p.shape(curve([(0, -.88), (.58, -.74), (.86, -.16), (.78, .36), (.4, .70), (0, .76), (-.4, .70), (-.78, .36), (-.86, -.16), (-.58, -.74)], True), f, 3.6, (-.12, -.08, f*.66)); look(p, 'seal', -.18, m, .34, .21, .28, at=at); [p.oval(s*.20, .34, .28, .22, .92, 2.4) for s in (-1, 1)]; p.oval(0, .18, .16, .11, 0, 0)
    [p.line([(s*.34, .34+i*.08), (s*.78, .28+i*.13)], 1.6, 2) for s in (-1, 1) for i in (0, 1)]; mouth(p, .58, m, .22)
def h_bear(p, f, m, at):
    ears(p, 1.0, .64, -.72, .26, .6); p.shape(curve([(0, -.92), (.62, -.76), (.92, -.14), (.84, .36), (.46, .70), (0, .78), (-.46, .70), (-.84, .36), (-.92, -.14), (-.62, -.76)], True), 1.0, 3.6, (-.14, -.08, .82)); p.oval(0, .30, .42, .33, .92, 2.6); look(p, 'bear', -.18, m, .34, .17, .23, at=at); p.oval(0, .14, .17, .12, 0, 0); mouth(p, .36, m, .24)
def h_tortoise(p, f, m, at): p.shape(curve([(0, -.80), (.56, -.66), (.78, -.10), (.66, .44), (.30, .68), (0, .72), (-.30, .68), (-.66, .44), (-.78, -.10), (-.56, -.66)], True), f, 3.6, (-.12, -.08, f*.66)); look(p, 'tortoise', -.10, m, .33, .20, .24, at=at); mouth(p, .34, m, .34); [p.line([(s*.62, .20), (s*.50, .30)], 2, 1) for s in (-1, 1)]
HEAD = {k[2:]: v for k, v in list(globals().items()) if k.startswith('h_')}
def t_dragon(p, f):
    p.limb([(.5, -.6), (1.3, -.35), (1.8, -.6), (1.85, -1.1)], .32, .10, f, 3.2); p.shape([(1.70, -1.05), (1.88, -1.55), (2.12, -1.10), (1.9, -1.0)], .3, 3)
    for s in (-1, 1): p.shape(cat_pts(curve([(s*.55, -1.75), (s*1.05, -2.35), (s*1.65, -2.45)]), curve([(s*1.65, -2.45), (s*1.50, -2.05), (s*1.62, -1.75)]), curve([(s*1.62, -1.75), (s*1.25, -1.75), (s*1.15, -1.45)]), [(s*.6, -1.35)]), f*.7, 3)
def t_raccoon(p, f):
    c, nn, r = p.limb([(.4, -.5), (1.25, -.4), (1.75, -.9), (1.7, -1.6)], .30, .26, f, 3.4)
    for i in (12, 21, 30, 39): a = c[i]; q = nn[i]*r[i]*.92; p.line([a-q, a+nn[i]*0+np.gradient(c, axis=0)[i]*1.2, a+q], 9, 0, .10)
def t_fox(p, f):
    c, nn, r = p.limb([(.4, -.55), (1.2, -.30), (1.9, -.75), (1.95, -1.6)], .22, .16, f, 3.4, mid=.42); p.shape(curve([(1.60, -1.42), (1.80, -1.66), (2.0, -2.12), (2.22, -1.60), (2.24, -1.34), (1.94, -1.28)], True), 1.0, 3.2)
def t_badger(p, f): p.limb([(.5, -.6), (1.1, -.6), (1.4, -.8)], .2, .14, .3, 3)
def t_hippo(p, f): p.limb([(.9, -1.0), (1.3, -1.1), (1.42, -.9)], .08, .06, f, 2.6)
def t_duck(p, f): p.shape(curve([(.5, -.8), (1.1, -1.25), (1.3, -1.1), (1.05, -.65), (.6, -.45)], True), 1.0, 3)
TAIL = dict(dragon=t_dragon, raccoon=t_raccoon, fox=t_fox, badger=t_badger, hippo=t_hippo, duck=t_duck)
GEO = dict(dragon=dict(w=.86, leg=.44, head=-2.72), raccoon=dict(w=.80, leg=.40, head=-2.70), hippo=dict(w=1.10, leg=.54, head=-2.82), penguin=dict(w=.92, leg=.36, head=-2.66), fox=dict(w=.74, leg=.38, head=-2.72), badger=dict(w=.88, leg=.44, head=-2.68), duck=dict(w=.80, leg=.34, head=-2.62), seal=dict(w=.90, leg=.40, head=-2.66), bear=dict(w=1.06, leg=.52, head=-2.80), tortoise=dict(w=.78, leg=.40, head=-2.62))
