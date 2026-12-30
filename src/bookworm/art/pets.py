"""The creatures of Bookworm, inked and painted. Drawn around the middle of the head; one unit is about half a head."""
from ink import *
U_OF = {1: 34, 2: 38, 3: 41, 4: 44}; NECK = {1: 1.62, 2: 1.95, 3: 2.22, 4: 2.42}; BASE = 332; CX = 240
def head(st, kind='worm'): return U_OF[st], BASE-NECK[st]*U_OF[st]
CLOSED = ('pet', 'sleep', 'nap')


def eyes(p, y, pose, gap=.31, rx=.25, ry=.38, skin=1.0, look=(.05, .08), lash=True):
    """tall eyes with a heavy upper lid, as they were painted then"""
    if pose in CLOSED:
        for s in (-1, 1):
            if pose == 'pet': p.line([(s*gap-rx*1.15, y+.12), (s*gap-rx*.3, y-.14), (s*gap+rx*.4, y-.13), (s*gap+rx*1.15, y+.13)], 4)
            else: p.line([(s*gap-rx*1.1, y+.02), (s*gap-rx*.4, y+.17), (s*gap+rx*.4, y+.17), (s*gap+rx*1.1, y+.02)], 3.8); [p.line([(s*(gap+rx*a), y+b), (s*(gap+rx*(a+.42)), y+b+.10)], 2.2, 2) for a, b in ((.95, .05), (.55, .14), (.1, .17))]
        return
    dx, dy = dict(sulky=(.12, .02), treat=(0, .13), hungry=(0, -.06)).get(pose, look); big = 1.06 if pose in ('treat', 'hungry') else 1
    for s in (-1, 1):
        e = oval(s*gap, y, rx*big, ry*big, s*.07); p.shape(e, 1.0, 2.2)
        with p.clip(e):
            p.oval(s*gap+dx-s*.03, y+dy+.02, rx*.70, ry*.66, 0.0, 0); p.oval(s*gap+dx-s*.03-.055, y+dy-.10, .058, .085, 1.0, 0, .2); p.oval(s*gap+dx-s*.03+.06, y+dy+.14, .03, .04, 1.0, 0)
            if pose == 'sulky': p.shape([(s*gap-.5, y-.8), (s*gap+.5, y-.8), (s*gap+.5, y-(.02 if s < 0 else .20)), (s*gap-.5, y-(.20 if s < 0 else .02))], skin, 2.6)
        if pose != 'sulky': p.ink_(p.pts(oval(s*gap, y, rx*big, ry*big, s*.07, 20, -math.pi*.93, -math.pi*.07)), 3.8, False, 1)
        if lash and pose != 'sulky': [p.line([(s*(gap+rx*a), y-ry*b), (s*(gap+rx*a+.12), y-ry*b-.09)], 2.4, 2) for a, b in ((.86, .60), (1.0, .28))]
def brows(p, y, pose, gap=.33):
    k = dict(idle=[(-.17, .03), (.02, -.07), (.19, .02)], treat=[(-.17, 0), (0, -.10), (.18, -.02)], hungry=[(-.16, -.10), (.02, -.05), (.19, .08)], sulky=[(-.20, .16), (0, .06), (.20, -.02)], pet=[(-.17, 0), (0, -.09), (.18, 0)]).get(pose, [(-.15, .02), (.02, -.03), (.17, .05)])
    for s in (-1, 1): p.line([(s*(gap+a), y+b) for a, b in k], 4.2, 1)
def mouth(p, y, pose, w=.46):
    if pose == 'idle':
        p.line([(-w, y-.10), (-w*.55, y+.06), (0, y+.12), (w*.55, y+.05), (w, y-.12)], 3)
        for s in (-1, 1): p.line([(s*(w-.05), y-.18), (s*(w+.05), y-.10), (s*(w+.04), y-.02)], 2.2)
    elif pose in ('pet', 'treat'):
        d = .33 if pose == 'pet' else .28; y -= .06; m = curve([(-w*.86, y-.08), (-w*.4, y-.01), (0, y+.02), (w*.4, y-.01), (w*.86, y-.08), (w*.58, y+d*.62), (0, y+d), (-w*.58, y+d*.62)], True); p.shape(m, 0.0, 3)
        with p.clip(m): p.oval(0, y+d*1.02, w*.5, d*.42, .74, 0)
        for s in (-1, 1): p.line([(s*w*.80, y-.18), (s*w*.98, y-.10), (s*w*.98, y)], 2.2)
    elif pose == 'hungry': p.line([(-.20, y+.10), (-.09, y+.03), (.02, y+.08), (.12, y+.02), (.21, y+.09)], 3); p.line([(-.10, y+.20), (.10, y+.20)], 2)
    elif pose == 'sulky': p.line([(-.24, y+.13), (-.04, y+.01), (.24, y+.10)], 3.6); p.line([(-.09, y+.21), (.10, y+.21)], 2)
    else: p.oval(.02, y+.04, .085, .10, 0.0, 0)
def cheeks(p, y, x=.78):
    for s in (-1, 1): [p.line([(s*x+a*.075-.03, y+.075), (s*x+a*.075+.03, y-.075)], 1.7) for a in (-1, 0, 1)]
def specs(p, y, gap=.31, r=.39):
    """round glasses with a thin wire, sitting on the nose; the light slides over one corner of each"""
    for s in (-1, 1):
        o = oval(s*gap, y+.02, r*.90, r*1.12, 0, 60); p.ink_(p.pts(o), 2.5, True); p.line([(s*(gap+r*.88), y-.06), (s*(gap+r*.88+.17), y-.14), (s*(gap+r*.88+.30), y-.12)], 2.4, 2)
def hand(p, x, y, rot=0, k=1, flip=False, fill=1.0, point=False):
    """a small round hand with three fingers and a thumb"""
    with p.at(x, y, k, rot, flip):
        f = [(-.16, .02), (-.19, -.12), (-.13, -.25), (-.05, -.20), (-.02, -.29), (.07, -.28), (.08, -.18), (.17, -.20), (.21, -.09), (.17, .05), (.05, .13), (-.08, .12)]; p.blob(f, fill, 2.6)
        p.line([(-.04, -.20), (-.05, -.08)], 1.6, 2); p.line([(.085, -.18), (.06, -.07)], 1.6, 2)
def book(p, x, y, w, rot=0):
    """an open book, seen from outside: covers towards us, pages above"""
    with p.at(x, y, w, rot):
        for s in (-1, 1): p.blob([(0, -.27), (s*.20, -.35), (s*.44, -.31), (s*.47, .0), (s*.3, .16), (0, .18)], 1.0, 2) ; [p.line([(s*.03, -.25-q), (s*.22, -.325-q), (s*.44, -.285-q)], 1.2) for q in (.0,)]
        for s in (-1, 1): p.shape(curve([(0, -.22), (s*.02, -.22), (s*.25, -.28), (s*.50, -.24), (s*.51, -.22), (s*.49, .14), (s*.47, .16), (s*.24, .12), (s*.02, .20), (0, .20)], True, 6), .34, 3.2, (0, -.05, .20))
        p.line([(0, -.24), (0, .20)], 3, 0); p.star(.255, -.06, .085, 1.0); p.line([(-.40, -.12), (-.13, -.12)], 2.2, 1, 1.0); p.line([(-.36, -.02), (-.16, -.02)], 2.2, 1, 1.0)
def hearts(p, pose):
    if pose == 'pet': [p.heart(a, b, r, 0.0, 0, t) for a, b, r, t in ((-1.52, -.30, .17, -.25), (1.50, -.42, .21, .22), (1.80, .22, .12, .1), (-1.78, .24, .11, -.1))]
    elif pose == 'sulky': p.line([(1.22, -.38), (1.52, -.62), (1.72, -.34), (1.42, -.18), (1.36, -.50), (1.66, -.76), (1.92, -.42), (1.62, -.10)], 2.8)
    elif pose == 'hungry': [p.line([(-1.32-q*.2, .74), (-1.42-q*.2, .94), (-1.30-q*.2, 1.12), (-1.42-q*.2, 1.32)], 2.4) for q in (0, 1)]
    elif pose == 'sleep': p.text(1.32, -.10, 'z', .46); p.text(1.66, -.52, 'Z', .66)
def cookie(p, x, y, r): p.oval(x, y, r, r*.96, .70, 3, 0, (-.05, -.05, .48)); [p.oval(x+a*r, y+b*r, r*.13, r*.12, 0.0, 0) for a, b in ((-.4, -.3), (.3, -.45), (.45, .2), (-.1, .15), (-.35, .5), (.12, .62))]; p.oval(x-r*.80, y-r*.78, r*.42, r*.40, .82, 0); p.line([(x-r*.98, y-r*.33), (x-r*.55, y-r*.42), (x-r*.42, y-r*.62), (x-r*.33, y-r*.95)], 2.6, 0)
def plate(p, x, y, w): p.oval(x, y, w*.5, w*.15, 1.0, 2.8, 0, (0, -.05, .66)); p.oval(x, y-.03, w*.31, w*.075, .86, 1.6); p.oval(x+.10, y-.05, .035, .025, 0.0, 0); p.oval(x-.08, y-.02, .025, .02, 0.0, 0)
def bow(p, y, k=1, fill=.12):
    for s in (-1, 1): p.blob([(s*.04, y), (s*.30*k, y-.17*k), (s*.40*k, y-.02), (s*.31*k, y+.16*k)], fill, 2.6); p.line([(s*.09, y), (s*.25*k, y-.03)], 1.6, 2, 1.0)
    p.oval(0, y, .085*k, .095*k, fill, 2.4)


def worm(p, st, pose):
    U, hy = head(st); L = NECK[st]                                       # from the middle of the head to the ground
    with p.at(CX, hy, U):
        p.shadow(.35, L-.02, 1.75, .13)
        n = {1: 3, 2: 4, 3: 4, 4: 5}[st]; T = [(.80, L-.33, .37), (1.20, L-.29, .325), (1.55, L-.30, .28), (1.84, L-.44, .235), (1.98, L-.72, .185)][:n]      # the tail, turning up at the end
        for i, (x, y, r) in reversed(list(enumerate(T))): p.oval(x, y, r, r*1.02, 1.0 if i % 2 else .66, 3, 0, (-.09, -.08, .74 if i % 2 else .42))
        x, y, r = T[-1]; p.line([(x+r*.5, y-r*.8), (x+r*1.3, y-r*1.5), (x+r*1.1, y-r*2.2)], 2.6, 2)
        w = .60+.05*st; b = [(-.36, .72), (-.50, L*.55+.22), (-w-.10, L-.56), (-w+.04, L-.10), (-.30, L), (.30, L), (w+.02, L-.10), (w+.12, L-.56), (.52, L*.55+.22), (.36, .72)]; body = curve(b, True); p.shape(body, 1.0, 3.2, (-.13, -.05, .72))
        with p.clip(body):
            m = max(2, int((L-.8)/.36))
            for i in range(m):
                y = 1.10+i*(L-1.12)/m; p.line([(-1.0, y-.05), (-.45, y+.085), (0, y+.12), (.45, y+.085), (1.0, y-.05)], 2, 0)
                if i % 2 == 0: h = (L-1.12)/m; p.shape(np.concatenate([curve([(.30, y+.10), (.55, y+.06), (1.0, y-.05)]), curve([(1.0, y-.05+h), (.55, y+.06+h), (.36, y+.09+h)])]), .56, 0)
        for s in (-1, 1): p.oval(s*.40, L-.045, .25, .12, .26, 2.6, 0)
        for s in (-1, 1):                                                 # feelers
            q = 1 if s > 0 else 1.08; p.line([(s*.34, -.92), (s*.44*q, -1.22), (s*.72*q, -1.40), (s*.96*q, -1.34)], 3.6, 0); p.oval(s*1.03*q, -1.31, .125, .12, 0.0, 0); p.oval(s*1.03*q-.04, -1.35, .035, .03, 1.0, 0)
        H = curve([(0, -1.06), (.46, -.97), (.80, -.68), (.95, -.20), (1.05, .30), (1.03, .66), (.74, .98), (0, 1.12), (-.74, .98), (-1.03, .66), (-1.05, .30), (-.95, -.20), (-.80, -.68), (-.46, -.97)], True)
        p.shape(H, 1.0, 3.6, (-.17, -.10, .74))
        if st >= 2 and pose != 'nap': bow(p, 1.17, .92 if st < 4 else 1.05)
        brows(p, -.66 if st >= 3 else -.60, pose); eyes(p, -.08, pose, .33, *((.21, .33) if st >= 3 else (.25, .38)), lash=st < 3); cheeks(p, .50, .80)
        if st >= 3: specs(p, -.08, .345)
        p.oval(0, .36, .125, .095, 0.0, 0); p.oval(-.04, .335, .035, .022, 1.0, 0); mouth(p, .72, pose)
        if pose != 'nap': arms(p, pose, L, 1.0, 1.22 if st > 1 else 1.08); hearts(p, pose)
def arms(p, pose, L, skin, sy, r=.105, sw=.42):
    """what the arms do; sy: the shoulders"""
    A = lambda s, *q: p.limb([(s*sw, sy), *[(s*a, b) for a, b in q]], r*1.12, r*.92, skin, 2.6)
    b = sy+.52 if L > 1.9 else sy+.28
    if pose == 'idle': [A(s, (.72, b-.02), (.60, b+.14)) for s in (-1, 1)]; book(p, 0, b+.10, 1.28, -.03); [hand(p, s*.64, b+.14, s*-.75, .92, s > 0, skin) for s in (-1, 1)]
    elif pose == 'treat': [A(s, (.70, b-.10), (.42, b-.02)) for s in (-1, 1)]; cookie(p, 0, b-.08, .33); [hand(p, s*.36, b+.06, s*-.7, .88, s > 0, skin) for s in (-1, 1)]
    elif pose == 'hungry': [A(s, (.78, b-.04), (.70, b+.18)) for s in (-1, 1)]; plate(p, 0, b+.16, 1.35); [hand(p, s*.68, b+.22, s*-.9, .9, s > 0, skin) for s in (-1, 1)]
    elif pose == 'sulky': A(1, (.80, b-.16), (.30, b-.02), (-.24, b-.06)); A(-1, (-.0+.80, b-.14), (.34, b+.08), (-.26, b-.02)); hand(p, .32, b-.10, .9, .8, True, skin); hand(p, -.28, b-.12, -.9, .8, False, skin)
    elif pose == 'pet': [A(s, (.86, b-.20), (.74, sy-.10)) for s in (-1, 1)]; [hand(p, s*.72, sy-.16, s*-.25, 1.0, s > 0, skin) for s in (-1, 1)]
    else: [A(s, (.70, b), (.34, b+.12)) for s in (-1, 1)]; [hand(p, s*.26, b+.14, s*-1.1, .85, s > 0, skin) for s in (-1, 1)]


def ink(p, st, pose):
    U, hy = head(st); L = NECK[st]; f, d = .42, .24
    with p.at(CX, hy, U):
        p.shadow(0, L, 2.0, .15)
        T = [(1, [(.45, .7), (.95, L*.55+.2), (1.25, L-.12), (1.72, L-.10), (2.02, L-.38), (1.90, L-.66), (1.68, L-.60)]), (-1, [(.45, .7), (.90, L*.55+.2), (1.22, L-.10), (1.66, L-.12), (1.96, L-.44), (1.78, L-.72), (1.60, L-.56)]),
             (1, [(.3, .8), (.62, L*.6+.2), (.78, L-.10), (1.14, L-.02), (1.40, L-.14), (1.38, L-.32), (1.22, L-.34)]), (-1, [(.3, .8), (.58, L*.6+.2), (.74, L-.10), (1.08, L-.02), (1.36, L-.14), (1.32, L-.34), (1.16, L-.32)])]
        k = 1 if st > 1 else .86
        for s, q in T:
            c, nn, r = p.limb([(s*a*k, b) for a, b in q], .27, .055, f, 3, (-.07, -.06, d)); n = len(c)
            for t in np.linspace(.48, .90, 6): i = int(t*n); u = -s; p.oval(*(c[i]+nn[i]*r[i]*.42*u), r[i]*.42, r[i]*.36, 1.0, 1.3)
        B = curve([(-.42, .62), (-.62, L*.6+.1), (-.66, L-.12), (0, L-.02), (.66, L-.12), (.62, L*.6+.1), (.42, .62)], True); p.shape(B, f, 3, (-.12, 0, d))
        H = curve([(0, -1.12), (.54, -1.03), (.94, -.70), (1.09, -.18), (.99, .28), (.98, .66), (.70, 1.00), (0, 1.13), (-.70, 1.00), (-.98, .66), (-.99, .28), (-1.09, -.18), (-.94, -.70), (-.54, -1.03)], True); p.shape(H, f, 3.6, (-.18, -.11, d))
        with p.clip(H): [p.oval(a, b, r*1.2, r, .80, 0, .4) for a, b, r in ((-.70, -.50, .13), (-.46, -.74, .085), (-.84, -.22, .07), (.62, -.80, .06))]; p.oval(0, .60, .66, .46, .80, 0)
        brows(p, -.62 if st >= 3 else -.56, pose, .35); eyes(p, -.02, pose, .35, *((.22, .34) if st >= 3 else (.27, .40)), f, lash=st < 3); cheeks(p, .54, .74)
        if st >= 3: specs(p, -.02, .36)
        p.oval(0, .42, .07, .05, 0.0, 0); mouth(p, .76, pose, .40)
        if st >= 2 and pose != 'nap': bow(p, 1.20, .92 if st < 4 else 1.05, 1.0)
        if pose != 'nap':
            sy = 1.22 if st > 1 else 1.08; arms_ink(p, pose, L, f, d, sy); hearts(p, pose)
def arms_ink(p, pose, L, f, d, sy):
    b = sy+.52 if L > 1.9 else sy+.28; A = lambda s, *q: p.limb([(s*.42, sy), *[(s*x, y) for x, y in q]], .17, .06, f, 2.6, (-.04, -.04, d))
    if pose == 'idle': book(p, 0, b+.10, 1.28, .03); [A(s, (.86, b), (.80, b+.28), (.52, b+.22), (.44, b+.06)) for s in (-1, 1)]
    elif pose == 'treat': cookie(p, 0, b-.06, .33); [A(s, (.80, b-.04), (.62, b+.24), (.34, b+.16), (.30, b+.02)) for s in (-1, 1)]
    elif pose == 'hungry': plate(p, 0, b+.14, 1.35); [A(s, (.92, b), (.92, b+.30), (.64, b+.34), (.56, b+.18)) for s in (-1, 1)]
    elif pose == 'sulky': A(1, (.86, b-.08), (.50, b+.12), (-.10, b+.02), (-.24, b-.14)); A(-1, (.84, b-.06), (.40, b+.20), (-.16, b+.10), (-.30, b-.06))
    elif pose == 'pet': [A(s, (.98, b-.12), (1.22, sy-.20), (1.10, sy-.46), (.96, sy-.36)) for s in (-1, 1)]
    else: [A(s, (.78, b), (.60, b+.24), (.26, b+.22), (.20, b+.08)) for s in (-1, 1)]


def dragon(p, st, pose):
    U, hy = head(st); L = NECK[st]; f, d = .78, .50
    with p.at(CX, hy, U):
        p.shadow(.2, L-.01, 1.7, .14); w = .72 if st < 3 else 1.0
        for s in (-1, 1):                                                 # wings like an umbrella
            X = lambda a, b: (s*(.40+a*w*1.12), 1.28+b*w*.95); W = np.concatenate([curve([X(0, 0), X(.36, -.62), X(1.02, -.98), X(1.44, -.86)]), curve([X(1.44, -.86), X(1.24, -.55), X(1.28, -.18)]), curve([X(1.28, -.18), X(1.02, -.24), X(.86, .08)]), curve([X(.86, .08), X(.60, -.06), X(.40, .26)]), curve([X(.40, .26), X(.2, .24), X(0, .36)])])
            p.shape(W, .36, 3); [p.line([X(.05, 0), X(*q)], 2) for q in ((1.26, -.20), (.86, .05))]
        c, nn, r = p.limb([(.45, L-.32), (1.00, L-.18), (1.48, L-.16), (1.80, L-.40), (1.74, L-.74)], .30, .09, f, 3, (-.07, -.07, d)); p.blob([(1.72, L-1.12), (1.98, L-.86), (1.86, L-.70), (1.73, L-.76), (1.58, L-.70), (1.48, L-.88)], .24, 2.8)
        for t in (.30, .5, .7): i = int(t*len(c)); q = c[i]-nn[i]*r[i]*(1 if nn[i][1] > 0 else -1); p.shape([q+(-.07, .03), q+(.02, -.13), q+(.09, .02)], .30, 2)
        b = [(-.38, .72), (-.54, L*.55+.2), (-.80, L-.52), (-.66, L-.08), (0, L), (.66, L-.08), (.82, L-.52), (.56, L*.55+.2), (.38, .72)]; body = curve(b, True); p.shape(body, f, 3.2, (-.12, -.04, d))
        B = curve([(-.26, .9), (-.36, L*.6+.2), (-.46, L-.46), (-.34, L-.08), (0, L-.03), (.34, L-.08), (.46, L-.46), (.36, L*.6+.2), (.26, .9)], True); p.shape(B, 1.0, 2)
        with p.clip(B): [p.line([(-.6, y-.05), (0, y+.06), (.6, y-.05)], 1.8, 0) for y in np.arange(1.2, L, .24)]
        for s in (-1, 1): p.oval(s*.50, L-.08, .32, .17, f, 2.8, 0, (-.03, -.05, d)); [p.line([(s*.50+q, L-.02), (s*.50+q, L+.06)], 2) for q in (-.10, .06)]
        for s in (-1, 1):                                                 # horns, ears
            p.shape(np.concatenate([curve([(s*.34, -.80), (s*.36, -1.16), (s*.60, -1.44)]), curve([(s*.60, -1.44), (s*.64, -1.10), (s*.66, -.72)])]), 1.0, 2.8); [p.line([(s*.36, y), (s*.50, y+.05), (s*.63, y)], 1.6) for y in (-.95, -1.10)]
            E = np.concatenate([curve([(s*.84, -.38), (s*1.16, -.74), (s*1.62, -.80)]), curve([(s*1.62, -.80), (s*1.46, -.34), (s*1.18, -.04), (s*.92, .04)])]); p.shape(E, f, 3); p.line([(s*.98, -.24), (s*1.24, -.46), (s*1.46, -.64)], 2.6, 2)
        H = curve([(0, -1.00), (.44, -.92), (.78, -.66), (.92, -.20), (1.06, .30), (1.04, .66), (.74, .96), (0, 1.09), (-.74, .96), (-1.04, .66), (-1.06, .30), (-.92, -.20), (-.78, -.66), (-.44, -.92)], True); p.shape(H, f, 3.6, (-.17, -.10, d))
        p.shape(curve([(-.76, .52), (-.44, .26), (0, .22), (.44, .26), (.76, .52), (.62, .86), (0, .99), (-.62, .86)], True), 1.0, 0)
        brows(p, -.68 if st >= 3 else -.60, pose, .36); eyes(p, -.12, pose, .34, *((.21, .33) if st >= 3 else (.25, .38)), f, lash=st < 3)
        [p.line([(s*.20, .36), (s*.14, .29), (s*.08, .35)], 3) for s in (-1, 1)]; [p.oval(a, b, .035, .03, .28, 0) for a, b in ((-.86, .20), (-.94, .36), (.90, .18), (.82, .30))]
        if st >= 3: specs(p, -.12, .35)
        mouth(p, .68, pose, .50)
        if st >= 2 and pose != 'nap': bow(p, 1.17, .92 if st < 4 else 1.05)
        if pose != 'nap': arms(p, pose, L, f, 1.22 if st > 1 else 1.08, .115); hearts(p, pose)
KIND = dict(worm=worm, ink=ink, dragon=dragon)
if __name__ == '__main__':
    S = Image.new('L', (1700, 1120), 255); i = 0
    for k in KIND:
        for st, po in ((4, 'idle'), (4, 'pet'), (3, 'treat'), (4, 'sulky'), (3, 'hungry'), (2, 'sleep'), (1, 'idle')):
            p = Ink(480, 360); p.rect(0, 0, 480, 360, .72, 0); KIND[k](p, st, po); S.paste(bits(*p.tones()).crop((120, 130, 360, 345)).convert('L'), (i % 7*242, i//7*220)); i += 1
    S.crop((0, 0, 1700, 660)).save('/tmp/pets.png'); S.crop((0, 0, 484, 660)).resize((1452, 1980), 0).save('/tmp/petz.png')
