"""The pictures of the five stories, 480 x 372, inked and painted.   python scenes.py   writes ../data/<name>.txt and /tmp/st/*.png"""
import base64, io, sys
from cast import *
HERE = os.path.dirname(os.path.abspath(__file__)); W, H = 480, 372; P = {}
def pic(f): P[f.__name__] = f; return f
def room(p, wall=.90, floor=.74, y=286, stripes=True):
    p.shape([(-9, -9), (490, -9), (490, y), (-9, y)], wall, 0)
    if stripes: [p.shape([(x, -9), (x+12, -9), (x+12, y), (x, y)], wall-.07, 0) for x in range(8, 480, 44)]
    p.shape([(-9, y), (490, y), (490, 390), (-9, 390)], floor, 0); p.shape([(-9, y-9), (490, y-9), (490, y), (-9, y)], 1.0, 2.6)
def hill(p, y=290, f=.80, a=8): p.shape(cat_pts([(-9, 390), (-9, y)], curve([(-9, y), (90, y-a), (240, y+a*.4), (380, y-a), (490, y)]), [(490, 390)]), f, 3)
def grass(p, xs, y=300): [p.line([(x+a*5, y), (x+a*8, y-10)], 2.2, 2) for x in xs for a in (-1, 0, 1)]
def window(p, x, y, w=92, h=96, sky=1.0, night=False):
    p.rect(x, y, w, h, .12 if night else sky, 5); p.line([(x+w/2, y), (x+w/2, y+h)], 4, 0, 1.0 if night else 0); p.line([(x, y+h/2), (x+w, y+h/2)], 4, 0, 1.0 if night else 0); p.rect(x-8, y+h, w+16, 10, 1.0, 3)
def drip(p, x, y, r, f=.45): p.shape(cat_pts(curve([(x, y-r*1.9), (x-r*.7, y-r*.4), (x-r*.8, y+r*.3), (x, y+r*.9)]), curve([(x, y+r*.9), (x+r*.8, y+r*.3), (x+r*.7, y-r*.4), (x, y-r*1.9)])), f, 2.6)
def splash(p, x, y, k=1, f=.45, a0=-.5, a1=.5, n=11, L=170, seed=1):
    """a sneeze, or a trumpet: flying to the right from (x, y)"""
    r = np.random.default_rng(seed); m = n//2; e = [(x+L*k*.45*math.cos(a0*.7), y+L*k*.45*math.sin(a0*.7))]
    for i in range(m*2+1): a = a0+(a1-a0)*i/(m*2); d = L*k*((1.0+.10*r.random()) if i % 2 == 0 else .97); e.append((x+d*math.cos(a), y+d*math.sin(a)))
    e.append((x+L*k*.45*math.cos(a1*.7), y+L*k*.45*math.sin(a1*.7)))
    p.shape(cat_pts([(x, y-3)], curve(e, n=10), [(x, y+3)]), f, 3.4, (-6, -5, f*.7)); [drip(p, x+(L+22+60*r.random())*k*math.cos(a), y+(L+22+60*r.random())*k*math.sin(a), 6+6*r.random(), f) for a in np.linspace(a0, a1, 7)]
def bowl(p, x, y, k=1, f=.5, full=True):
    with p.at(x, y, k): p.shape(cat_pts([(-26, -20)], curve([(-26, -20), (-20, -4), (-8, 2), (8, 2), (20, -4), (26, -20)])), 1.0, 3, (-6, -2, .74)); p.oval(0, -20, 26, 7, f if full else 1.0, 2.8); full and steam(p, 0, -30, .7)
def wave(p, y, f, a=7, ph=0): p.shape(cat_pts([(x, y+a*math.sin(x/26+ph)) for x in range(-10, 500, 6)], [(500, 400), (-10, 400)]), f, 3)
def candle(p, x, y, lit=False):
    p.rect(x-7, y-52, 14, 52, 1.0, 3); p.line([(x, y-52), (x, y-60)], 3, 0)
    if lit: drip(p, x, y-68, 9, 1.0)
def table(p, x, y, w, h=70, f=.62):
    for s in (-1, 1): p.rect(x+s*(w/2-16)-5, y, 10, h, f*.7, 3)
    p.rect(x-w/2, y-6, w, 14, f, 3.2, 5)
def sock(p, x, y, k=1, f=.8, rot=0, pat=0, flip=False):
    with p.at(x, y, k, rot, flip):
        o = curve([(-11, -40), (11, -40), (11, -12), (28, 0), (30, 13), (14, 16), (-8, 10), (-12, -8)], True, 6); p.shape(o, f, 2.8)
        with p.clip(o):
            c = 0 if f > .5 else 1.0
            if pat == 0: [p.line([(-20, q), (20, q)], 4, 0, c) for q in (-30, -20, -10)]
            elif pat == 1: [p.oval(a, b, 3.6, 3.6, c, 0) for a, b in ((-3, -28), (5, -18), (-4, -8), (10, 4), (20, 8))]
            else: p.shape([(16, -6), (40, -6), (40, 30), (16, 30)], c, 0)
        p.rect(-13, -44, 26, 8, 1.0 if f < .9 else .5, 2.6, 3)
def heap(p, x, y, w, h, n=60, seed=3):
    r = np.random.default_rng(seed); q = []
    for i in range(n): t = i/n; yy = y-h*(1-t); half = w/2*math.sqrt(max(.02, t+.05)); q.append((x+r.uniform(-half, half), yy+r.uniform(-6, 6)))
    for i, (a, b) in enumerate(q): sock(p, a, b, .95, (1.0, .30, .72, .5, .9)[i % 5], r.uniform(-1.6, 1.6), i % 3, i % 2 == 0)
def bed(p, x, y, w=230):
    p.rect(x, y-86, 14, 96, .4, 3.2, 4); p.rect(x+w-14, y-60, 14, 70, .4, 3.2, 4); p.rect(x+12, y-46, w-24, 32, .84, 3.2, 8); p.oval(x+46, y-56, 32, 14, 1.0, 3)
    p.shape(curve([(x+72, y-50), (x+130, y-60), (x+w-16, y-50), (x+w-14, y-16), (x+80, y-14)], True, 8), .6, 3); [p.line([(x+90+i*30, y-54), (x+88+i*30, y-16)], 2, 0) for i in range(4)]
def oven(p, x, y, glow=False, door=False):
    p.rect(x, y-150, 130, 150, .84, 3.6, 6); p.rect(x-5, y-158, 140, 12, .4, 3.2, 3); [p.oval(x+24+i*28, y-132, 7, 7, .2, 2.6) for i in range(4)]
    if door: p.rect(x+16, y-112, 98, 78, .10, 3.4, 6); p.shape([(x+14, y-34), (x+116, y-34), (x+134, y-10), (x-4, y-10)], .7, 3.2)
    else: p.rect(x+16, y-112, 98, 78, .96 if glow else .24, 3.4, 6); p.line([(x+22, y-120), (x+108, y-120)], 5, 0)
def cake(p, x, y, w, h, f=.66, ice=True, flat=False, ch=0):
    if flat: p.shape(curve([(x-w/2, y), (x-w*.42, y-h), (x-w*.1, y-h*.5), (x+w*.2, y-h*.9), (x+w*.46, y-h*.7), (x+w/2, y)], True, 7), f, 3.2, (-3, -2, .44)); return
    p.shape(cat_pts([(x-w/2, y), (x-w/2, y-h)], [(x+w/2, y-h), (x+w/2, y)], curve([(x+w/2, y), (x, y+w*.09), (x-w/2, y)])), f, 3.4, (-w*.1, 0, f*.66)); p.oval(x, y-h, w/2, w*.11, 1.0, 3)
    if ice: e = [(x-w/2+w*i/8, y-h+(w*.17 if i % 2 else w*.09)+(4 if i % 3 == 0 else 0)) for i in range(9)]; p.shape(cat_pts([(x-w/2, y-h)], curve(e), [(x+w/2, y-h)]), 1.0, 2.8); p.oval(x, y-h, w/2-2, w*.10, 1.0, 0)
    for i in range(ch): X = x-w*.3+w*.6*i/max(1, ch-1); p.rect(X-3, y-h-26, 6, 24, 1.0, 2.4); drip(p, X, y-h-34, 5, 1.0)
def clock(p, x, y, r, h=10, m=2):
    p.oval(x, y, r, r, 1.0, 4); [p.line([(x+r*.80*math.sin(a), y-r*.80*math.cos(a)), (x+r*.9*math.sin(a), y-r*.9*math.cos(a))], 3, 0) for a in np.arange(0, 6.2, math.pi/6)]
    p.line([(x, y), (x+r*.45*math.sin(h*math.pi/6), y-r*.45*math.cos(h*math.pi/6))], 5, 0); p.line([(x, y), (x+r*.7*math.sin(m*math.pi/6), y-r*.7*math.cos(m*math.pi/6))], 4, 0)
def horn(p, x, y, k=1, rot=0, flip=False):
    with p.at(x, y, k, rot, flip):
        p.ink_(p.pts(oval(34, 6, 18, 11)), 6, True); p.line([(0, 0), (70, 0)], 7, 0, smooth=False); p.shape(cat_pts(curve([(62, -4), (84, -8), (98, -26)]), curve([(98, -26), (104, 0), (98, 26)]), curve([(98, 26), (84, 8), (62, 4)])), .8, 3.4); p.oval(99, 0, 7, 26, .3, 3); p.rect(-6, -5, 8, 10, 1.0, 2.8, 2); [p.rect(26+i*10, -13, 6, 10, 1.0, 2.4, 2) for i in range(3)]
def note(p, x, y, k=1, f=0): p.oval(x, y, 8*k, 6*k, f, 2.4, -.3); p.line([(x+7*k, y-1), (x+7*k, y-30*k)], 3, 0); p.line([(x+7*k, y-30*k), (x+18*k, y-24*k), (x+19*k, y-14*k)], 3.4, 2)
def zig(p, x, y, r, n=12, f=1.0): p.shape([(x+(r if i % 2 == 0 else r*.72)*math.sin(i*math.pi/n), y-(r if i % 2 == 0 else r*.72)*.72*math.cos(i*math.pi/n)) for i in range(2*n)], f, 3.2)
def pan(p, x, y, k=1, rot=0):
    with p.at(x, y, k, rot): p.shape([(-24, -26), (24, -26), (22, 4), (-22, 4)], .62, 3, (-6, 0, .4)); p.oval(0, -26, 24, 6, .86, 2.8); p.line([(24, -20), (52, -24)], 7, 0)
def ice(p, y=280, sea=True):
    p.shape([(-9, -9), (490, -9), (490, y), (-9, y)], .92, 0); p.shape([(20, y), (110, 120), (150, 150), (200, 90), (290, y)], 1.0, 3, (-14, 0, .80)); p.shape([(260, y), (350, 140), (400, 176), (440, 130), (520, y)], 1.0, 3, (-12, 0, .82)); p.shape([(-9, y), (490, y), (490, 390), (-9, 390)], 1.0, 3)
    [p.line([(x, y+30+x % 23), (x+40, y+28+x % 23)], 2, 1, .5) for x in range(20, 460, 88)]
def cookie(p, x, y, r, half=0):
    if half: o = cat_pts(oval(0, 0, r, r, 0, 20, math.pi/2, 1.5*math.pi), [(3, -r*.5), (-4, -r*.1), (4, r*.3)]); o = o*(1 if half < 0 else -1, 1)+(x, y)
    else: o = oval(x, y, r, r*.96)
    p.shape(o, .74, 3.2, (-r*.1, -r*.1, .5))
    with p.clip(o): [p.oval(x+a*r, y+b*r, r*.14, r*.13, 0, 0) for a, b in ((-.5, -.3), (.3, -.5), (.5, .2), (-.12, .1), (-.45, .5), (.2, .62), (-.1, -.62))]
def rain(p, n=46, seed=2): r = np.random.default_rng(seed); [p.line([(x, y), (x-6, y+20)], 2, 1) for x, y in zip(r.uniform(0, 480, n), r.uniform(0, 280, n))]
def snail(p, x, y, k=1, flip=False):
    with p.at(x, y, k, 0, flip): p.shape(curve([(-30, 0), (-18, -8), (12, -8), (20, -22), (30, -24), (34, -12), (26, 0)], True), .84, 2.8); p.oval(-4, -20, 18, 17, .5, 3); p.line([(-4, -20), (4, -22), (2, -30), (-10, -28), (-12, -16), (2, -9)], 2.4, 1); [p.line([(27+a, -23), (30+a*2, -34)], 2.2, 0) for a in (-3, 4)]; [p.oval(30+a*2, -35, 2.6, 2.6, 0, 0) for a in (-3, 4)]; p.line([(24, -9), (31, -10)], 2, 1)
def door(p, x, y, w=96, h=170, f=.5): p.rect(x-8, y-h-8, w+16, h+8, 1.0, 3); p.rect(x, y-h, w, h, f, 3.4); p.rect(x+14, y-h+14, w-28, h*.36, f*.8, 2.4); p.rect(x+14, y-h*.5, w-28, h*.38, f*.8, 2.4); p.oval(x+w-12, y-h*.46, 5, 5, 1.0, 2.4)
def shake(p, x, y, r): [p.line([(x+s*r, y-10), (x+s*(r+8), y), (x+s*r, y+10)], 3, 1) for s in (-1, 1)]

# ---------------------------------------------------------------- 1 the dragon who sneezed soup
@pic
def d1(p): sky(p); hill(p); house(p, 386, 288, 92, 74, 46); tree(p, 70, 290, 1.1); critter(p, 'dragon', 216, 322, 74, 'worry', L=(-1.1, -1.3), R=(.22, -2.36), tail=-1); bowl(p, 356, 330, 1.2)
def sky(p): p.shape([(-9, -9), (490, -9), (490, 390), (-9, 390)], .94, 0); cloud(p, 110, 70, .5, .9); cloud(p, 390, 56, .4, .9)
@pic
def d2(p):
    room(p); window(p, 340, 60); [p.shape(curve([(a, 40), (b, 40), (b+s*4, 110), (b-s*8, 190), (a, 188)], True, 8), .7, 3) for a, b, s in ((306, 336, 1), (468, 438, -1))]
    critter(p, 'dragon', 116, 330, 62, 'oh', L=(-1.1, -1.2), R=(1.0, -1.1), tail=-1); splash(p, 122, 190, 1.0, .46, -.46, .20, 9, 168); critter(p, 'dragon', 392, 338, 48, 'happy', L=(-1.3, -1.8), R=(1.1, -1.1), old=True, flip=True); [drip(p, a, b, 8, .46) for a, b in ((322, 120), (452, 96), (384, 180), (352, 214), (426, 204))]
@pic
def d3(p):
    room(p, .92, .76, 290, False); p.rect(170, 34, 210, 112, .16, 5); p.text(275, 84, 'Today: fire', 26, 1.0); p.line([(200, 104), (346, 106)], 2.4, 1, 1.0)
    critter(p, 'dragon', 424, 320, 44, 'happy', L=(-1.2, -1.9), old=True, tail=False); critter(p, 'dragon', 58, 322, 38, 'joy', tail=False); table(p, 316, 304, 116, 46); candle(p, 340, 298); candle(p, 290, 298, True)
    critter(p, 'dragon', 176, 352, 62, 'hold', L=(-.18, -2.42), R=(.18, -2.42), tail=-1); [steam(p, 176+s*66, 190, s*.9) for s in (-1, 1)]
@pic
def d5a(p):
    room(p); p.rect(150, 60, 190, 250, .5, 4, 6); p.rect(160, 72, 84, 226, .62, 3); p.rect(248, 72, 84, 226, .16, 3); p.oval(236, 186, 5, 5, 1.0, 2.4)
    with p.clip([(248, 72), (332, 72), (332, 298), (248, 298)]): critter(p, 'dragon', 292, 330, 56, 'worry', tail=False, L=(-.5, -1.7), R=(.5, -1.7))
    p.shape(curve([(120, 318), (180, 300), (300, 302), (390, 308), (440, 332), (330, 352), (190, 350)], True), .48, 3); [drip(p, a, b, 7, .48) for a, b in ((250, 250), (330, 270), (404, 298), (130, 300))]; critter(p, 'dragon', 420, 300, 34, 'oh', flip=True, old=True)
@pic
def d5b(p):
    room(p); p.shape([(-9, -9), (490, -9), (490, 22), (-9, 22)], 1.0, 3); 
    with p.at(236, 196): p.shape(oval(0, 0, 128, 118), .70, 4, (-16, -10, .46)); p.oval(6, 22, 78, 78, 1.0, 2.6); [p.line([(-60, -4+i*24), (6, 4+i*24), (70, -4+i*24)], 2.2, 1) for i in range(4)]; [p.limb([(s*108, 10), (s*146, -4), (s*160, -26)], 14, 12, .70, 3) for s in (-1, 1)]; [p.oval(s*44, 118, 26, 13, .70, 3) for s in (-1, 1)]
    critter(p, 'dragon', 236, 320, 66, 'hold', body=False); shake(p, 236, 130, 100); p.shadow(236, 346, 90, 10, .3); [p.line([(236+s*70, 30), (236+s*84, 44)], 3, 1) for s in (-1, 1)]; critter(p, 'dragon', 52, 350, 32, 'oh', L=(-1.2, -2)); critter(p, 'dragon', 430, 350, 32, 'oh', R=(1.2, -2))
@pic
def d6(p):
    room(p, .94, .8, 300, False); window(p, 26, 40); critter(p, 'dragon', 92, 292, 60, 'oh', L=(-1.0, -2.1), R=(1.0, -2.1), tail=False); splash(p, 98, 156, 1.36, .5, -.52, .16, 11, 176, 4)
    wave(p, 292, .52, 8); wave(p, 318, .44, 7, 2); p.rect(290, 268, 60, 14, .7, 3, 3); [critter(p, 'dragon', x, 300, 26, 'oh', L=(-1.1, -2.1), R=(1.1, -2.1), tail=False) for x in (262, 420)]; wave(p, 304, .48, 7, 1); [p.oval(a, b, 14, 6, .9, 2.4) for a, b in ((60, 330), (330, 344), (214, 340))]
@pic
def d7(p):
    room(p); critter(p, 'dragon', 116, 330, 58, 'joy', old=True, L=(-1.1, -1.3), R=(1.1, -1.9)); bowl(p, 184, 226, 1.0); critter(p, 'dragon', 376, 330, 58, 'happy', L=(-1.0, -1.4), R=(1.0, -1.4), flip=True); p.heart(250, 96, 16, .2, 2.4); p.heart(284, 66, 10, .2, 2.4)
    p.line([(196, 220), (214, 178)], 4, 0)
@pic
def d8(p):
    sky(p); hill(p, 280); [p.line([(20, 52), (130, 78), (240, 86), (350, 78), (460, 50)], 3, 0)]; [p.shape([(x-13, y), (x+13, y+1), (x, y+26)], (.3, 1.0, .6)[i % 3], 2.6) for i, (x, y) in enumerate(((56, 62), (108, 74), (160, 82), (212, 86), (264, 86), (316, 82), (368, 74), (420, 62)))]
    p.shape(cat_pts([(176, 250)], curve([(176, 250), (184, 316), (240, 330), (296, 316), (304, 250)])), .3, 4, (-12, 0, .14)); p.oval(240, 250, 65, 15, .5, 3.4); steam(p, 214, 232, 1); steam(p, 262, 230, 1.1)
    critter(p, 'dragon', 100, 330, 54, 'joy', L=(-1.0, -1.3), R=(1.2, -1.7), tail=False); critter(p, 'dragon', 388, 332, 50, 'joy', flip=True, tail=False, L=(-1.0, -1.2), R=(1.2, -1.6)); bowl(p, 318, 268, .8); [p.shape(curve([(206+i*22, 346), (200+i*22, 328), (208+i*22, 316), (216+i*22, 328), (212+i*22, 346)], True, 6), 1.0, 2.8) for i in range(4)]

# ---------------------------------------------------------------- 2 who stole the socks
def street(p): sky(p); hill(p, 296, .84, 3); house(p, 84, 298, 116, 96, 54); house(p, 400, 298, 116, 100, 50, .84, .4)
@pic
def s1(p):
    street(p); p.line([(130, 128), (240, 146), (352, 126)], 3, 0); [sock(p, x, y+46, .9, f, 0, k) for x, y, f, k in ((164, 134, .3, 0), (212, 142, .9, 1), (264, 144, .5, 2), (314, 136, 1.0, 0))]; critter(p, 'duck', 240, 356, 44, 'oh', L=(-1.2, -2.0), R=(1.2, -2.0))
@pic
def s2(p): room(p, .5, .44, 290); window(p, 346, 44, 80, 84, night=True); bed(p, 150, 306, 260); [sock(p, 190+i*36, 338, .8, (1.0, .3, .75)[i % 3], (-.5, .3, 1.2)[i % 3], i % 3, i % 2 == 0) for i in range(6)]; critter(p, 'raccoon', 96, 342, 60, 'joy', L=(-.6, -1.6), R=(.6, -1.6)); sock(p, 84, 262, .9, .95, -.3, 1); sock(p, 108, 262, .9, .3, .3, 0, True)
@pic
def s3(p): room(p); door(p, 326, 290, 112, 200, .16); critter(p, 'duck', 376, 336, 50, 'worry', L=(-1.2, -1.8)); sock(p, 312, 232, .8, .95, 0, 1); critter(p, 'raccoon', 214, 340, 58, 'happy', L=(-1.1, -1.1), R=(1.1, -1.9), at=(-.08, .02), tail=-1); heap(p, 74, 334, 130, 120, 26)
@pic
def s5a(p): room(p); heap(p, 130, 350, 250, 190, 64, 5); bed(p, 20, 128, 230); critter(p, 'raccoon', 300, 346, 52, 'worry', L=(-1.2, -2.1), R=(1.2, -2.1)); critter(p, 'fox', 412, 346, 50, 'cross', flip=True, tail=False, R=(.3, -1.5), L=(-.9, -1.2)); [p.line([(262+i*8, 60+i*26), (310+i*8, 54+i*26), (352+i*8, 62+i*26)], 3, 1) for i in range(3)]
@pic
def s5b(p):
    room(p); heap(p, 124, 344, 190, 230, 70, 8); [p.oval(124+s*34, 170, 21, 25, 1.0, 3.6) for s in (-1, 1)]; [p.oval(124+s*34+3, 174, 9, 11, 0, 0) for s in (-1, 1)]; p.shape(curve([(82, 214), (124, 222), (166, 214), (148, 252), (124, 258), (98, 252)], True), .05, 3); [p.shape([(x, 217), (x+12, 218), (x+6, 230)], 1.0, 0) for x in (98, 118, 138)]
    [sock(p, 124+s*118, 200, 1.3, .3 if s < 0 else .9, -s*1.4, 0, s < 0) for s in (-1, 1)]; critter(p, 'raccoon', 318, 346, 50, 'oh', L=(-1.1, -2.1), R=(1.1, -2.1)); critter(p, 'fox', 418, 346, 46, 'oh', flip=True, tail=False)
@pic
def s6(p):
    sky(p); hill(p, 306, .84, 2); p.rect(120, 110, 240, 200, 1.0, 4); p.shape([(96, 116), (240, 26), (384, 116)], .3, 4); p.rect(296, 26, 32, 50, .6, 3.4); [sock(p, *q) for q in ((302, 24, .9, .9, -.6, 0), (322, 14, .9, .4, .5, 1), (340, 40, .9, 1.0, 1.0, 2), (286, 6, .8, .7, -1.2, 1))]
    for x in (146, 278): p.rect(x, 144, 58, 58, .12, 3.4); [sock(p, x+14+i*15, 196+(i % 2)*10, .8, (1.0, .7, .4)[i], (-.4, .4, 1)[i], i) for i in range(3)]
    p.rect(212, 208, 60, 102, .12, 3.6); heap(p, 242, 346, 230, 96, 44, 9)
    with p.clip([(0, 0), (480, 0), (480, 300), (0, 300)]): critter(p, 'raccoon', 242, 402, 48, 'worry', body=False)
@pic
def s7(p): room(p); heap(p, 240, 356, 400, 60, 60, 4); critter(p, 'raccoon', 240, 344, 72, 'worry', L=(-1.5, -2.3), R=(1.5, -2.3)); [p.line([(240+s*(120+i*16), 90+i*36), (240+s*(150+i*16), 78+i*40)], 4, 1) for s in (-1, 1) for i in range(3)]; [p.line([(150+i*60, 296), (140+i*66, 276), (150+i*66, 260)], 3, 1) for i in range(4)]
@pic
def s8(p):
    street(p); critter(p, 'duck', 150, 348, 58, 'joy', L=(-1.0, -1.3), R=(1.2, -1.7))
    def f(p): [p.shape([(s*.40-.30, -.52), (s*.40+.30, -.52), (s*.46+.36, -.02), (s*.46-.36, -.02)], 1.0, 3) for s in (-1, 1)]; [p.line([(s*.42-.28, -.4+i*.14), (s*.42+.30, -.4+i*.14)], 4, 0) for s in (-1, 1) for i in range(3)]
    critter(p, 'raccoon', 316, 348, 58, 'joy', L=(-1.2, -2.0), R=(1.2, -2.0), front=f); [sock(p, 316+s*70, 240, .8, 1.0, s*2.9, 0, s < 0) for s in (-1, 1)]; p.heart(236, 110, 16, .2, 2.4)

# ---------------------------------------------------------------- 3 the hippo who could not wait
@pic
def h1(p): sky(p); hill(p); tree(p, 420, 292, 1.2); critter(p, 'hippo', 270, 316, 66, 'joy', L=(-1.6, -1.9), R=(1.5, -1.0), rot=.16); [p.line([(20+i*8, 130+i*40), (110+i*8, 126+i*40), (160+i*4, 132+i*40)], 4, 2) for i in range(4)]; [p.oval(150-i*36, 322+i*2, 16-i*3, 9-i*2, 1.0, 2.6) for i in range(3)]; p.shape([(150, 84), (178, 76), (184, 100), (156, 106)], .74, 3)
def kitchen(p): room(p); clock(p, 78, 74, 36); p.rect(150, 60, 120, 10, .4, 3); [mug(p, x, 60, .6, f, 1, False) for x, f in ((176, 1.0), (214, .4), (246, .8))]
@pic
def h2(p):
    kitchen(p); table(p, 336, 270, 220, 70); critter(p, 'hippo', 128, 336, 62, 'happy', L=(-1.0, -1.3), R=(1.7, -1.9)); p.shape(cat_pts([(282, 214)], curve([(282, 214), (292, 254), (330, 266), (368, 254), (378, 214)])), 1.0, 3.6, (-10, 0, .76)); p.oval(330, 214, 48, 11, .8, 3); p.line([(236, 206), (330, 214)], 7, 0)
    [p.oval(330+a, b, r, r*.9, 1.0, 2.4) for a, b, r in ((-30, 176, 10), (0, 160, 13), (32, 178, 9), (14, 186, 7))]; p.oval(410, 254, 12, 15, 1.0, 3); p.oval(434, 256, 11, 14, 1.0, 3); [p.oval(200+i*20, 300+(i % 2)*14, 4, 4, 1.0, 2) for i in range(3)]
@pic
def h3(p): kitchen(p); oven(p, 318, 320, door=True); cake(p, 383, 280, 76, 20, .6, flat=True); steam(p, 366, 250, 1.2); steam(p, 400, 246, 1.2); critter(p, 'hippo', 170, 340, 64, 'oh', L=(-1.2, -2.0), R=(1.5, -1.6)); p.line([(238, 240), (318, 300)], 0.1, 0)
@pic
def h5a(p):
    kitchen(p); critter(p, 'hippo', 160, 276, 62, 'joy', L=(-1.6, -2.4), R=(1.6, -2.4)); p.shadow(160, 344, 60, 9, .35); [p.line([(160+s*(74+i*14), 316+i*6), (160+s*(92+i*14), 328+i*6)], 4, 1) for s in (-1, 1) for i in range(2)]
    table(p, 370, 282, 170, 60); cake(p, 370, 274, 118, 22, .62, flat=True); [p.oval(300+a, b, 11, 14, 1.0, 3, r) for a, b, r in ((14, 208, .4), (60, 176, -.3), (110, 204, .6), (146, 170, 0))]; [p.line([(300+a, b+22), (300+a, b+34)], 2.4, 1) for a, b in ((14, 208), (60, 176), (110, 204), (146, 170))]
@pic
def h5b(p):
    kitchen(p); critter(p, 'hippo', 118, 340, 64, 'cross', L=(-.9, -1.1), R=(1.2, -2.1)); p.shape([(196, 162), (330, 112), (326, 212)], 1.0, 0); [p.line([(196+i*10, 168-(i-1)*18), (300, 160-(i-1)*42)], 4, 1) for i in range(3)]; table(p, 380, 290, 160, 56); cake(p, 380, 252, 86, 50, .7); [p.oval(380+s*17, 226, 8, 10, 1.0, 2.6) for s in (-1, 1)]; [p.oval(380+s*17, 228, 3.4, 4.6, 0, 0) for s in (-1, 1)]; p.oval(380, 246, 6, 5, 0, 0)
    [p.limb([(380+s*24, 254), (380+s*(30+6), 268), (380+s*34, 282)], 4, 4, .7, 2.6) for s in (-1, 1)]; [p.limb([(380+s*42, 232), (380+s*62, 220), (380+s*66, 200)], 4, 4, .7, 2.6) for s in (-1, 1)]
@pic
def h6(p): kitchen(p); oven(p, 330, 320, glow=True); p.rect(108, 268, 120, 16, .5, 3.4, 4); [p.rect(120+i*86, 284, 12, 60, .4, 3) for i in range(2)]; critter(p, 'hippo', 168, 306, 58, 'hold', L=(-.7, -.7), R=(.7, -.7), sit=True); [p.oval(a, b, 19, 23, f, 3) for a, b, f in ((286, 130, .4), (316, 100, 1.0), (300, 172, .74))]; [p.line([(a, b+23), (a-2, b+60), (292, 262)], 1.8, 1) for a, b in ((286, 130), (316, 100), (300, 172))]
@pic
def h7(p):
    kitchen(p); table(p, 338, 300, 190, 56); cake(p, 338, 292, 120, 78); cake(p, 338, 216, 88, 56); cake(p, 338, 162, 58, 40)
    p.shape([(312, 116), (364, 116), (382, 150), (294, 150)], .5, 3.4); [p.line([(300+i*15, 148), (314+i*9, 118)], 2, 0) for i in range(6)]; critter(p, 'hippo', 130, 340, 64, 'joy', L=(-1.6, -2.3), R=(1.6, -2.3)); star(p, 246, 110, 12); star(p, 440, 130, 10); star(p, 428, 210, 7)
@pic
def h8(p):
    room(p); door(p, 22, 290, 104, 206, .94); critter(p, 'tortoise', 112, 344, 58, 'happy', old=True, L=(-1.0, -1.2), R=(1.2, -1.9)); p.shape([(76, 158), (112, 98), (148, 158)], .3, 3.2); p.oval(112, 98, 7, 7, 1.0, 2.6); critter(p, 'hippo', 386, 344, 54, 'joy', L=(-1.3, -1.7), R=(1.1, -1.2)); table(p, 256, 316, 110, 40); cake(p, 256, 308, 78, 56, ch=4)

# ---------------------------------------------------------------- 4 the worst band in the world
@pic
def b1(p): ice(p); critter(p, 'penguin', 130, 338, 62, 'joy', L=(.5, -2.1), R=(1.1, -2.2)); horn(p, 150, 198, 1.35, -.10); zig(p, 372, 152, 74); [note(p, *q) for q in ((346, 164, 1), (380, 150, 1.2), (404, 176, .8))]; critter(p, 'seal', 452, 336, 32, 'oh', rot=-.75, L=(-1.2, -2.1), R=(1.2, -2.1)); [p.line([(300+i*12, 214+i*22), (326+i*12, 208+i*22)], 3, 1) for i in range(3)]
@pic
def b2(p): ice(p); critter(p, 'penguin', 112, 336, 54, 'worry', L=(-1.0, -1.3), R=(1.0, -1.2)); horn(p, 154, 268, .7, .5); critter(p, 'seal', 336, 330, 58, 'joy', L=(-1.3, -2.0), R=(1.3, -2.0)); [p.line([(336+s*78, 214), (336+s*40, 252)], 5, 0) for s in (-1, 1)]; [pan(p, x, 344, 1.1) for x in (258, 398)]; pan(p, 330, 352, 1.3); note(p, 226, 130, 1); note(p, 450, 120, .9)
@pic
def b3(p):
    ice(p); critter(p, 'penguin', 92, 336, 50, 'joy', L=(.5, -2.1), R=(1.1, -2.2)); horn(p, 108, 222, 1.0, -.2); critter(p, 'seal', 230, 344, 48, 'joy', L=(-1.2, -1.6), R=(1.2, -1.6)); pan(p, 212, 356, 1.2); critter(p, 'bear', 376, 336, 64, 'joy', L=(-1.1, -2.0), R=(1.0, -1.2))
    p.ink_(p.pts([(290, 196), (322, 252), (258, 252)]), 6, True); p.line([(290, 160), (290, 192)], 2.4, 0); p.shape(curve([(120, 60), (180, 40), (262, 56), (280, 88), (200, 96), (128, 90)], True), 1.0, 3); [p.line([(130+i*34, 104), (124+i*34, 130)], 3, 1) for i in range(5)]; [note(p, *q) for q in ((182, 136, .9), (330, 90, 1), (440, 116, .9))]
@pic
def b5a(p):
    p.shape([(-9, -9), (490, -9), (490, 390), (-9, 390)], .22, 0); p.shape(curve([(20, 390), (36, 160), (130, 60), (260, 36), (390, 74), (456, 190), (470, 390)], True, 10), .84, 4); [p.shape([(x-14, y), (x+14, y), (x, y+l)], .3, 3) for x, y, l in ((150, 54, 54), (216, 38, 40), (290, 40, 62), (352, 60, 40))]
    critter(p, 'penguin', 132, 336, 50, 'worry', L=(.5, -2.1), R=(1.1, -2.2)); horn(p, 148, 222, 1.0, -.1); [p.text(276+i*50, 180+i*28, t, 38-i*7, 0) for i, t in enumerate(())]; [p.text(a, b, 'toot', c, 0) for a, b, c in ((250, 176, 38), (310, 140, 29), (356, 114, 21))]; critter(p, 'bear', 396, 344, 44, 'oh', L=(-.7, -2.7), R=(.7, -2.7))
@pic
def b5b(p):
    room(p); critter(p, 'penguin', 216, 338, 62, 'joy', L=(.5, -2.1), R=(1.0, -2.1), at=(0, 0)); horn(p, 236, 200, 1.1, -.35); p.shape(cat_pts([(80, 236)], curve([(80, 236), (98, 322), (160, 344), (300, 344), (360, 322), (380, 236)])), 1.0, 4, (-14, 0, .78)); p.rect(66, 226, 328, 18, 1.0, 3.6, 8); [p.oval(x, 224+(i % 2)*4, 20, 17, 1.0, 2.8) for i, x in enumerate(range(92, 380, 30))]
    [p.oval(a, b, r, r, 1.0, 2.8) for a, b, r in ((372, 120, 24), (420, 82, 16), (346, 70, 13), (432, 160, 12), (392, 40, 9))]; note(p, 372, 128, .8); note(p, 420, 88, .5); [p.line([(a-r*.5, b-r*.3), (a-r*.2, b-r*.6)], 2.4, 1) for a, b, r in ((372, 120, 24), (420, 82, 16))]; [p.oval(110+s*0, 350, 14, 9, .4, 3) for s in (0,)]; p.oval(330, 350, 14, 9, .4, 3)
@pic
def b6(p):
    ice(p, 250); critter(p, 'penguin', 80, 308, 46, 'happy', L=(.5, -2.1), R=(1.1, -2.2)); horn(p, 96, 200, .85, -.2); critter(p, 'bear', 262, 300, 46, 'happy', L=(-1.1, -1.8)); wave(p, 316, .5, 6); p.shape(curve([(392, 352), (372, 300), (386, 256), (414, 246), (440, 262), (446, 306), (430, 352)], True), .84, 3.6, (-8, -4, .6)); p.shape([(390, 252), (414, 224), (434, 252)], .5, 3)
    [p.oval(402+a, 282, 11, 13, 1.0, 2.8) for a in (0, 28)]; [p.oval(400+a, 284, 5, 6, 0, 0) for a in (0, 28)]; p.oval(414, 312, 9, 7, .05, 2.4); wave(p, 336, .42, 6, 2); p.shape(curve([(286, 90), (330, 60), (420, 60), (462, 92), (430, 126), (330, 128)], True), 1.0, 3); p.shape([(398, 122), (420, 122), (412, 160)], 1.0, 3); p.shape([(400, 112), (420, 112), (412, 124)], 1.0, 0); p.text(374, 104, 'Again!', 32)
@pic
def b7(p):
    p.shape([(-9, -9), (490, -9), (490, 390), (-9, 390)], .16, 0); p.shape([(240, -60), (20, 330), (460, 330)], .96, 0); p.shape(curve([(-9, 306), (240, 292), (490, 306)]).tolist()+[(490, 390), (-9, 390)], .6, 3.4)
    for s in (-1, 1): p.shape(cat_pts([(240+s*250, -9), (240+s*140, -9)], curve([(240+s*140, -9), (240+s*166, 90), (240+s*200, 180), (240+s*190, 300)]), [(240+s*250, 300)]), .42, 3.6); [p.line([(240+s*(172+i*22), 0), (240+s*(200+i*16), 150), (240+s*(204+i*14), 294)], 2.6, 0) for i in range(3)]
    critter(p, 'penguin', 240, 312, 56, 'joy', L=(.5, -2.1), R=(1.1, -2.2)); horn(p, 256, 186, 1.1, -.45); critter(p, 'seal', 122, 316, 40, 'joy', L=(-1.2, -1.7), R=(1.2, -1.7)); pan(p, 126, 326, .9); critter(p, 'bear', 384, 314, 44, 'joy', L=(-1.2, -2.0)); [note(p, *q) for q in ((180, 80, 1), (322, 60, 1), (374, 116, .8), (120, 120, .8))]; [p.oval(20+i*50, 366, 19, 20, .1, 0) for i in range(10)]; [p.oval(20+i*50+s*12, 348, 6, 6, .1, 0) for i in range(10) for s in (-1, 1)]
@pic
def b8(p): ice(p); critter(p, 'penguin', 170, 340, 68, 'happy', L=(-1.0, -1.2), R=(1.3, -1.5)); critter(p, 'penguin', 392, 344, 38, 'joy', L=(-1.2, -1.9), R=(1.1, -2.1)); horn(p, 262, 236, .8, .1); star(p, 74, 90, 12); star(p, 410, 80, 14); star(p, 330, 60, 8)

# ---------------------------------------------------------------- 5 the last cookie
def wood(p): sky(p); hill(p); tree(p, 52, 292, 1.3); tree(p, 440, 292, 1.15, .5); grass(p, (120, 206, 330, 392), 352)
def tug(p, a, b, y=336, k=56, **o): critter(p, 'fox', 150, y, k, a, tail=-1, L=(-1.0, -1.2), R=(1.35, -1.75), **o); critter(p, 'badger', 330, y, k, b, flip=True, tail=-1, L=(-1.0, -1.2), R=(1.35, -1.75))
@pic
def c1(p): wood(p); critter(p, 'fox', 130, 336, 56, 'oh', L=(-1.0, -1.3), R=(1.1, -1.8), tail=-1); critter(p, 'badger', 356, 336, 56, 'oh', flip=True, tail=-1, R=(1.1, -1.8)); p.shape(curve([(196, 340), (200, 312), (284, 312), (288, 340)], True, 8), .4, 3); p.oval(242, 312, 50, 11, 1.0, 3); cookie(p, 242, 288, 25); [p.line([(242+44*math.cos(a), 280+40*math.sin(a)), (242+58*math.cos(a), 280+54*math.sin(a))], 3, 1) for a in (-2.6, -2.1, -1.57, -1.0, -.5)]
@pic
def c2(p): wood(p); tug(p, 'cross', 'cross'); cookie(p, 240, 236, 30); [p.line([(240+s*20, 184), (240+s*34, 160)], 4, 1) for s in (-1, 0, 1)]
@pic
def c3(p): p.shape([(-9, -9), (490, -9), (490, 390), (-9, 390)], .78, 0); hill(p, 290, .6); rain(p); cloud(p, 240, 44, .86, .6); tug(p, 'hold', 'hold'); cookie(p, 240, 236, 30); snail(p, 240, 360, 1.15); [p.oval(a, b, 34, 7, .9, 2.2) for a, b in ((70, 356), (410, 360))]
@pic
def c5a(p):
    wood(p)
    with p.at(0, 0): critter(p, 'fox', 116, 420, 92, 'oh', R=(1.1, -1.3), at=(.10, 0), tail=False); critter(p, 'badger', 366, 420, 92, 'oh', flip=True, tail=False, R=(1.1, -1.3), at=(.10, 0))
    cookie(p, 242, 306, 34); p.line([(196, 182), (222, 186), (240, 180), (262, 186), (286, 182)], 2.4, 0); p.oval(242, 96, 9, 6, 0, 0); [p.oval(242+s*9, 88, 9, 5, 1.0, 2.2, s*.5) for s in (-1, 1)]; p.line([(214, 128), (236, 120), (226, 106), (238, 102)], 2, 1)
@pic
def c5b(p):
    sky(p); hill(p); [p.rect(396+i*34, 214, 14, 84, 1.0, 3) for i in range(3)]; p.rect(388, 236, 100, 12, 1.0, 3); critter(p, 'fox', 130, 330, 52, 'hold', L=(-1.3, -1.6), R=(1.35, -1.75), rot=.14, tail=-1); critter(p, 'badger', 316, 330, 52, 'hold', flip=True, tail=-1, R=(1.35, -1.75), L=(-1.3, -1.6), rot=-.02); cookie(p, 224, 240, 27); [p.line([(6+i*4, 160+i*44), (50+i*4, 158+i*44), (72, 162+i*44)], 4, 2) for i in range(4)]; [p.oval(80-i*22, 338, 12-i*2, 7, 1.0, 2.4) for i in range(3)]
@pic
def c6(p): p.shape([(-9, -9), (490, -9), (490, 390), (-9, 390)], .30, 0); hill(p, 290, .5); moon(p, 420, 62, 34); [star(p, *q, 1.0) for q in ((60, 50, 9), (150, 90, 6), (250, 40, 8), (330, 96, 5))]; tug(p, 'worry', 'worry'); cookie(p, 212, 236, 27, -1); cookie(p, 268, 236, 27, 1); [p.oval(240+a, 236+b, 2.4, 2.4, 1.0, 1.4) for a, b in ((-2, 10), (4, 24), (-4, 40), (3, 56))]
@pic
def c7(p): p.shape([(-9, -9), (490, -9), (490, 390), (-9, 390)], .34, 0); hill(p, 290, .54); moon(p, 420, 56, 30); critter(p, 'duck', 240, 340, 56, 'joy', L=(-1.0, -1.7), R=(1.0, -1.7)); critter(p, 'fox', 92, 340, 52, 'oh', R=(1.1, -1.8), L=(-1.0, -1.2), tail=-1); critter(p, 'badger', 392, 340, 52, 'oh', flip=True, tail=-1, R=(1.1, -1.4)); cookie(p, 152, 238, 22, -1); [p.oval(330+a, 250+b, 3, 3, .9, 1.6) for a, b in ((0, 0), (-12, 8), (-22, 0), (-32, 12), (-6, 16))]
@pic
def c8(p): p.shape([(-9, -9), (490, -9), (490, 390), (-9, 390)], .34, 0); hill(p, 290, .54); moon(p, 70, 56, 30); critter(p, 'fox', 88, 344, 50, 'joy', R=(1.1, -1.5), tail=-1); critter(p, 'badger', 202, 344, 50, 'joy', R=(1.1, -1.5)); critter(p, 'duck', 392, 344, 54, 'happy', L=(-1.3, -1.4), R=(-.7, -1.2)); p.rect(268, 272, 92, 74, .8, 3.8, 6); p.rect(280, 296, 68, 30, 1.0, 2.6, 4); p.text(314, 318, 'cookies', 19); [cookie(p, *q) for q in ((290, 264, 20), (332, 266, 19), (310, 246, 20))]; p.heart(150, 120, 14, 1.0, 2.6)

def face(kind):
    p = Ink(108, 108); critter(p, kind, 54, 172 if kind != 'dragon' else 174, 38, 'happy', body=False); return p
if __name__ == '__main__':
    out = os.path.join(HERE, '../data'); os.makedirs(out, exist_ok=True); os.makedirs('/tmp/st', exist_ok=True); tot = 0; only = sys.argv[1:]
    for n, f in list(P.items())+[('f_'+k, k) for k in ('dragon', 'raccoon', 'hippo', 'penguin', 'fox')]:
        if only and n not in only: continue
        if isinstance(f, str): p = face(f)
        else: p = Ink(W, H); f(p); p.ink_(p.pts([(1, 1), (W-1, 1), (W-1, H-1), (1, H-1)]), 3.4, True)
        t, e = p.tones(); im = bits(t, e, 1); im.save(f'/tmp/st/{n}.png'); b = io.BytesIO(); im.save(b, 'PNG', optimize=True); s = base64.b64encode(b.getvalue()).decode(); tot += len(s)
        open(f'{out}/{n}.txt', 'w').write('\n'.join(s[i:i+2000] for i in range(0, len(s), 2000))+'\n')
    print(len(P), 'pictures', tot)
