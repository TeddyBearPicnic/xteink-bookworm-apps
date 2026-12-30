"""Bookworm's room, its bed and its night sky, painted like the background of an old cartoon film."""
from furniture import *


def room(p):
    p.wob = 1; p.rect(0, 0, 480, 266, .78, 0)
    p.shape([(-9, -9), (489, -9), (489, 270), (-9, 270)], ('r', 236, 214, 40, 330, .93, .86, .72, .52), 0)            # lamplight on plaster
    for i in range(-1, 7):                                                # a stencil on the wall, half worn away
        for j in range(5):
            x, y = 30+i*74+37*(j % 2), 26+j*54; v = .60 if abs(x-236)+abs(y-190) > 190 else .70
            for s in (-1, 1): p.shape(np.concatenate([curve([(x, y+13), (x+s*3, y+2), (x+s*12, y-2)]), curve([(x+s*12, y-2), (x+s*9, y+8), (x, y+13)])]), v, 0)
            p.shape(np.concatenate([curve([(x, y+4), (x-5, y-6), (x, y-15)]), curve([(x, y-15), (x+5, y-6), (x, y+4)])]), v, 0); p.oval(x, y+18, 1.8, 1.8, v, 0)
    p.shape([(-5, -5), (485, -5), (485, 7), (-5, 7)], .34, 0); p.line([(-5, 8), (240, 9), (485, 8)], 2, 0)
    p.shape([(-5, 262), (485, 262), (485, 350), (-5, 350)], ('l', 0, 262, 0, 350, .66, .78, .62), 0)                    # panelling with round tops
    for i in range(-1, 9):
        x = 8+i*60; a = np.concatenate([[(x, 344)], oval(x+23, 292, 23, 15, 0, 14, math.pi, TAU), [(x+46, 344)]]); p.shape(a, .90, 1.4); p.shape(np.concatenate([[(x+6, 340)], oval(x+24, 294, 18, 11, 0, 14, math.pi, TAU), [(x+42, 340)]]), .78, 0)
    p.shape([(-5, 252), (485, 252), (485, 264), (-5, 264)], .86, 2); p.line([(-5, 268), (485, 268)], 1.4, 0)
    p.shape([(-5, 348), (485, 348), (485, 405), (-5, 405)], ('l', 0, 348, 0, 400, .44, .70), 0); p.line([(-5, 349), (485, 349)], 2.4, 0)
    for x in range(-460, 960, 62): p.line([(240+(x-240)*.70, 351), (x, 402)], 1.5, 0, 0, False)
    for a, b, l in ((40, 366, 30), (120, 390, 22), (386, 392, 30), (440, 364, 24), (300, 358, 20)): p.line([(a, b), (a+l*.5, b-1.5), (a+l, b)], 1.1)
    p.oval(240, 386, 196, 17, .22, 0); p.oval(240, 382, 196, 16.5, .46, 2.4); p.oval(240, 381, 174, 13, .86, 1.4); p.oval(240, 380.5, 150, 9.5, .60, 1.4)
    for i in range(44): t = i*TAU/44; p.oval(240+185*math.cos(t), 382+14.6*math.sin(t), 2.6, 1.2, .88, 0)


def window(p, k):
    time, winter = k[0], k[1] == 'w'; x, y, w, h = 27, 18, 90, 134; cx = x+w/2; sky = dict(d=.97, e=.74, n=.10)[time]
    arch = np.concatenate([[(x, y+h)], oval(cx, y+42, w/2, 42, 0, 26, math.pi, TAU), [(x+w, y+h)]]); g = np.concatenate([[(x-8, y+h+2)], oval(cx, y+42, w/2+8, 50, 0, 26, math.pi, TAU), [(x+w+8, y+h+2)]])
    p.shape(g, .84, 2.6); p.shape(arch, sky, 0)
    with p.clip(arch):
        if time == 'n':
            p.oval(x+62, y+36, 14, 14, 1.0, 0); p.oval(x+55, y+32, 12.5, 12.5, sky, 0); [p.star(x+a, y+b, r, 1.0, 0, 4, .3) for a, b, r in ((24, 34, 4), (38, 58, 3), (16, 66, 3), (76, 62, 4), (44, 18, 3))]
        elif time == 'e': p.oval(cx-6, y+88, 20, 20, 1.0, 1.6); [p.shape(curve([(x+a, y+b), (x+a+20, y+b-5), (x+a+44, y+b), (x+a+20, y+b+4)], True), .92, 0) for a, b in ((-8, 40), (44, 54), (6, 66))]
        else:
            p.oval(x+66, y+34, 11, 11, 1.0, 2)
            for a, b, z in ((26, 46, 1), (62, 64, .7)): p.shape(curve([(x+a-20*z, y+b), (x+a-15*z, y+b-9*z), (x+a-4*z, y+b-14*z), (x+a+8*z, y+b-10*z), (x+a+18*z, y+b-2*z), (x+a+8*z, y+b+3*z), (x+a-10*z, y+b+3*z)], True), 1.0, 1.6)
        far, near = (.86, 1.0) if winter else dict(d=(.74, .56), e=(.48, .30), n=(.30, .22))[time]
        p.shape(np.concatenate([curve([(x-4, y+98), (x+22, y+84), (x+52, y+96), (x+w+4, y+82)]), [(x+w+4, y+h+4), (x-4, y+h+4)]]), far, 1.6)
        q = x+66; p.shape([(q-7, y+90), (q-7, y+72), (q+7, y+72), (q+7, y+90)], .9 if time != 'n' else .55, 1.6); p.shape([(q-10, y+74), (q, y+54), (q+10, y+74)], .16, 1.4); p.shape([(q+7, y+90), (q+7, y+80), (q+17, y+80), (q+17, y+90)], .8 if time != 'n' else .45, 1.4); p.shape([(q+5, y+81), (q+12, y+73), (q+20, y+81)], .16, 1.2); p.oval(q, y+80, 2, 2.6, 1.0 if time == 'n' else .1, 0)      # somebody lives over there
        p.shape(np.concatenate([curve([(x-4, y+112), (x+24, y+104), (x+58, y+116), (x+w+4, y+106)]), [(x+w+4, y+h+4), (x-4, y+h+4)]]), near, 1.8)
        for a, b, z in ((16, 116, 1), (30, 122, .7), (80, 118, .8)):
            if winter: [p.shape([(x+a-9*z*(1-i*.25), y+b-i*9*z), (x+a, y+b-(i+1.6)*9*z), (x+a+9*z*(1-i*.25), y+b-i*9*z)], .26 if time != 'd' else .40, 1.2) for i in range(3)]
            else: p.shape([(x+a-1.4, y+b+3), (x+a-1.4, y+b-6), (x+a+1.4, y+b-6), (x+a+1.4, y+b+3)], .1, 0); p.oval(x+a, y+b-13*z, 7.5*z, 10*z, .40 if time != 'n' else .16, 1.4)
        if winter: [p.oval(x+a, y+b, 1.9, 1.9, 1.0, 1 if time == 'd' else 0) for a, b in ((12, 30), (30, 48), (50, 34), (18, 84), (78, 48), (44, 74), (70, 100), (30, 100), (84, 88), (58, 116))]
    p.ink_(p.pts(arch), 3.4, True); p.line([(cx, y), (cx, y+h)], 3.4, 0, 0, False); [p.line([(x, y+a), (x+w, y+a)], 2.6, 0, 0, False) for a in (42, 88)]
    p.line(oval(cx, y+42, w*.25, 21, 0, 14, math.pi, TAU), 2.2, 0)
    p.shape([(x-15, y+h), (x+w+15, y+h), (x+w+12, y+h+11), (x-12, y+h+11)], .92, 2.6)
    for s, ex in ((1, x-18), (-1, x+w+16)):                                # heavy curtains, caught back with a cord
        X = lambda a: ex+s*a; C_ = np.concatenate([curve([(X(-3), y-12), (X(24), y-12), (X(38), y-10)]), curve([(X(38), y-10), (X(35), y+30), (X(22), y+62), (X(8), y+84)]), curve([(X(8), y+84), (X(17), y+104), (X(21), y+126), (X(19), y+146)]), curve([(X(19), y+146), (X(10), y+142), (X(2), y+147), (X(-6), y+143)])]); p.shape(C_, .50, 2.8, (-5, -2, .30))
        [p.line([(X(a), y-8), (X(a*.92), y+28), (X(a*.5), y+60), (X(4), y+80)], 1.8, 2) for a in (9, 18, 28)]; [p.line([(X(4), y+92), (X(a), y+118), (X(a+1), y+142)], 1.6, 2) for a in (4, 11)]; p.shape(curve([(X(-5), y+80), (X(4), y+85), (X(13), y+80), (X(13), y+87), (X(4), y+92), (X(-5), y+88)], True), .95, 2.2)
    sw = [(x-20, y-14), (x+w+20, y-14)]; top = np.concatenate([[(x-24, y-18), (x+w+22, y-18)], curve([(x+w+22, y+2), (x+w-4, y+14), (cx+24, y+3), (cx, y+16), (cx-24, y+3), (x+4, y+14), (x-24, y+2)])]); p.shape(top, .62, 2.6, (-2, -4, .38)); [p.line([(cx+a, y-10), (cx+a*.92, y+4)], 1.5, 2) for a in (-52, -32, -14, 14, 32, 52)]; [p.oval(a, y-1, 2.6, 4.6, 1.0, 1.4) for a in (cx-24, cx+24)]


def egg(p, kind, crack, x=CX, y=BASE-2, k=1.0):
    f, d = dict(worm=(1.0, .74), ink=(.42, .24), dragon=(.78, .50), locked=(.40, .26))[kind]; h = 122; w = 48
    with p.at(x, y, k):
        p.shadow(4, 0, 56, 7)
        if crack: [p.line(oval(s*66, -60, 8, 22, 0, 9, -.9 if s > 0 else math.pi-.9, .9 if s > 0 else math.pi+.9), 2.8) for s in (-1, 1)]
    with p.at(x, y, k, (0, -.10, .10, 0)[crack]):
        E = curve([(0, 0), (w*.66, -h*.05), (w*1.02, -h*.28), (w*.98, -h*.52), (w*.66, -h*.86), (0, -h), (-w*.66, -h*.86), (-w*.98, -h*.52), (-w*1.02, -h*.28), (-w*.66, -h*.05)], True); p.shape(E, f, 3.6, (-9, -6, d))
        with p.clip(E):
            if kind == 'worm': [p.oval(a, -b, r, r*.9, .46, 1.8, .3, (-2, -1, .28)) for a, b, r in ((-22, 34, 9), (20, 54, 11), (-10, 76, 8), (27, 22, 7), (9, 100, 7), (-32, 60, 6), (36, 84, 6), (0, 12, 6))]
            elif kind == 'ink': [p.line([(a, -b+(6 if i % 2 else -5)+a*a*.004) for i, a in enumerate(range(-60, 61, 13))], 3.4, 0, 1.0) for b in (22, 52, 82)]
            elif kind == 'dragon': [p.line(oval((a+.5*(j % 2))*19, -b, 9.5, 9, 0, 9, 0, math.pi), 2.2) for j, b in enumerate(range(12, 124, 18)) for a in range(-4, 4)]
        if kind == 'locked': p.text(0, -h*.32, '?', 54, 1.0)
        elif kind != 'ink': p.line([(-27, -66), (-25, -84), (-15, -99)], 3.4, 1, 1.0 if kind != 'worm' else .82)
        if crack: z = [(-40, 70), (-26, 58), (-14, 76), (0, 55), (13, 78), (24, 60), (40, 74)][:4 if crack == 1 else 7]; p.line([(a, -b) for a, b in z], 3.6, 0, 0, False)
        if crack == 3:
            hole = [(-26, -58), (-14, -76), (0, -55), (13, -78), (24, -60), (30, -92), (6, -104), (-24, -94)]; p.shape(hole, 0.0, 2.6)
            for s in (-1, 1): p.oval(2+s*9, -80, 7, 8.5, 1.0, 0); p.oval(3+s*9, -78, 3.6, 5, 0.0, 0)


def hiding(p, kind):
    """behind a big book, with only the eyes above it"""
    U = 42; f, d = dict(worm=(1.0, .74), ink=(.42, .24), dragon=(.78, .50))[kind]; y = BASE-2; p.shadow(CX+8, y, 84, 8)
    if kind == 'worm': [p.oval(CX+x, y-r, r, r, v, 3, 0, (-4, -3, .7*v)) for x, r, v in ((100, 11, 1.0), (84, 14, .66), (64, 17, 1.0))]
    elif kind == 'ink': p.limb([(CX+44, y-14), (CX+80, y-9), (CX+100, y-22), (CX+90, y-36), (CX+80, y-30)], 13, 3, f, 3, (-3, -3, d))
    else: p.limb([(CX+44, y-14), (CX+84, y-10), (CX+100, y-32)], 13, 4, f, 3, (-3, -3, d)); p.shape(curve([(CX+100, y-56), (CX+112, y-42), (CX+106, y-34), (CX+99, y-37), (CX+92, y-34), (CX+88, y-44)], True), .24, 2.6)
    with p.at(CX, y-112, U):
        if kind == 'worm': [(p.line([(s*.34, -.72), (s*.46, -1.0), (s*.74, -1.12), (s*.92, -1.02)], 3.6, 0), p.oval(s*.98, -.98, .12, .12, 0.0, 0)) for s in (-1, 1)]
        if kind == 'dragon':
            for s in (-1, 1): p.shape(np.concatenate([curve([(s*.34, -.6), (s*.36, -.95), (s*.60, -1.2)]), curve([(s*.60, -1.2), (s*.64, -.9), (s*.66, -.5)])]), 1.0, 2.8); p.shape(np.concatenate([curve([(s*.84, -.2), (s*1.16, -.5), (s*1.62, -.52)]), curve([(s*1.62, -.52), (s*1.4, -.1), (s*.92, .2)])]), f, 3)
        p.shape(curve([(0, -.88), (.5, -.80), (.84, -.48), (.96, .1), (.9, .8), (-.9, .8), (-.96, .1), (-.84, -.48), (-.5, -.80)], True), f, 3.6, (-.15, -.08, d)); brows(p, -.52, 'hungry'); eyes(p, -.04, 'idle', .33, .25, .38, f, (0, .12))
    T = [(CX-62, y-106), (CX+62, y-110), (CX+64, y), (CX-60, y+2)]; p.shape([(T[1][0]-2, T[1][1]+3), (T[1][0]+10, T[1][1]+9), (T[2][0]+10, y-5), (T[2][0], y)], .92, 2.4); p.shape(T, .34, 3.6, (-5, -4, .20)); p.shape([T[0], (CX-44, y-106.6), (CX-43, y+1.5), T[3]], .14, 2.4)
    p.shape([(CX-26, y-84), (CX+46, y-86), (CX+46, y-58), (CX-26, y-56)], .96, 2.4); p.text(CX+10, y-72, 'DO NOT', 15, 0, rot=-.02); p.text(CX+10, y-60, 'DISTURB', 12, 0, rot=-.02); p.star(CX+10, y-32, 13, .92, 0, 5, .42)
    for s in (-1, 1):
        if kind == 'ink': p.limb([(CX+s*44, y-116), (CX+s*46, y-104), (CX+s*40, y-92), (CX+s*34, y-98)], 7, 2.5, f, 2.6)
        else: p.blob([(CX+s*34, y-114), (CX+s*52, y-114), (CX+s*54, y-102), (CX+s*50, y-95), (CX+s*46, y-101), (CX+s*42, y-94), (CX+s*38, y-101), (CX+s*34, y-97), (CX+s*31, y-104)], f, 2.6)


# ---------------------------------------------------------------- the sleep screen, 480 x 800
def sky(p, winter):
    p.wob = 1; p.rect(-5, -5, 490, 345, .09, 0); p.oval(410, 60, 32, 32, .97, 0); p.oval(394, 51, 29, 29, .09, 0); rng = np.random.default_rng(7)
    for _ in range(52):
        x, y = rng.uniform(0, 480), rng.uniform(0, 328)
        if (abs(x-236) < 214 and 66 < y < 266) or math.hypot(x-410, y-60) < 48: continue
        p.oval(x, y, 2.4, 2.4, 1.0, 0) if winter else p.star(x, y, rng.choice((3, 4.5, 6.5)), 1.0, 0, 4, .28)
    cl = np.concatenate([oval(a, b, r, q, 0, 16, t0, t1) for a, b, r, q, t0, t1 in ((92, 190, 44, 38, 1.5, 4.4), (138, 132, 46, 42, 3.0, 5.4), (222, 108, 52, 42, 3.4, 6.0), (308, 122, 44, 40, 4.1, 6.5), (366, 168, 44, 40, 4.6, 7.4), (326, 214, 40, 28, .2, 1.9), (250, 224, 46, 26, .7, 2.5), (166, 220, 44, 28, .8, 2.7))]); p.shape(cl, 1.0, 0, (-6, -9, .62))
    for a, b, r in ((196, 272, 14), (216, 299, 9), (228, 318, 5)): p.oval(a, b, r*1.1, r*.92, 1.0, 0, 0, (-2.5, -3, .62))
HOR, EYE = -104, 5.6
def V(x, y, z): k = 900/(9+y); return 240+x*k, HOR+(EYE-z)*k
_s = lambda t: (lambda q: q*q*(3-2*q))(min(1, max(0, t)))
def quilt_at(u, v):
    """across (0..1), from the foot to the chin (0..1) -> a point in the room: over somebody asleep, round the edges, down the sides in folds"""
    hx, y0, r = 1.74, .50, .13; x, y = (u-.5)*5.30, -.34+2.70*v; g = 1 if x >= 0 else -1; X, Y = min(abs(x), hx), max(y, y0); ox, oy = abs(x)-X, Y-y; d = math.hypot(ox, oy); w = .74-.10*(Y-y0)/1.9
    z = 1.10+.40*math.exp(-(X/w)**4)*_s((Y-.42)/.45)*(1-.72*_s((Y-1.55)/.7))+.20*math.exp(-((X-.27)/.17)**2-((Y-.86)/.20)**2)+.012*math.sin(x*7+Y*5)
    if d <= 0: return x, y, z
    nx, ny = ox/d, -oy/d; s = g*(X+(math.pi/2-math.atan2(oy, ox))*.34*(ox > 0)+(Y-y0)*(ox > 0)); k = _s((d-.10)/.75); e = min(d/r, math.pi/2)
    out = r*math.sin(e)+.12*k+k*(.13*math.sin(s*6.6+.6)+.045*math.sin(s*12+1.7)); return g*(X+nx*out), Y+ny*out, z-r*(1-math.cos(e))-max(0, d-r*math.pi/2)*.985
def quilt(p):
    NX, NY, K = 10, 5, 7; L = np.array((.55, -.35, .76)); cells = []
    for i in range(NX):
        for j in range(NY):
            f = (1.0, .80, .95, .52)[(i*3+j*2) % 4]
            for a in range(K):
                for b in range(K):
                    P = [np.array(quilt_at((i+(a+q)/K)/NX, (j+(b+r)/K)/NY)) for q, r in ((0, 0), (1, 0), (1, 1), (0, 1))]; n = np.cross(P[1]-P[0], P[3]-P[0]); n = n/max(1e-9, np.linalg.norm(n)); W = [V(*q) for q in P]
                    area = sum(W[t][0]*W[(t+1) % 4][1]-W[(t+1) % 4][0]*W[t][1] for t in range(4)); l = n@L; c = np.mean(P, 0); cells.append((c[1]-c[2]*.02, W, f if l > .30 else f*.70 if l > -.02 else f*.44, area))
    p.wob = 0
    for _, W, f, a in sorted(cells, key=lambda t: -t[0]):
        if a < 0: m = np.mean(W, 0); p.shape(m+(np.array(W)-m)*1.12, f, 0)
    def on(i, j, pts): return [V(*quilt_at((i+.5+x)/NX, (j+.5-y)/NY)) for x, y in pts]
    vis = lambda u, v: (lambda A, B, D: (B[0]-A[0])*(D[1]-A[1])-(B[1]-A[1])*(D[0]-A[0]) < -1e-3)(*(V(*quilt_at(*q)) for q in ((u, v), (u+.01, v), (u, v+.012))))
    def seam(q, lw, dash=0):
        run = []; o = []
        for k, (u, v) in enumerate(q):
            if vis(min(u, .985), min(v, .985)) and (not dash or k % dash < dash*.6): run.append(V(*quilt_at(u, v)))
            else: o.append(run); run = []
        [p.ink_(p.pts(r), lw, False, 0) for r in o+[run] if len(r) > 1]
    for i in range(NX+1): seam([(i/NX, t/60) for t in range(61)], 3 if i in (0, NX) else 1.9)
    for j in range(NY+1): seam([(t/160, j/NY) for t in range(161)], 3.2 if j == 0 else 1.9)
    for i in range(NX):
        for e in (.13, .87): seam([((i+e)/NX, t/200) for t in range(201)], 1.1, 7)
    for j in range(NY):
        for e in (.13, .87): seam([(t/520, (j+e)/NY) for t in range(521)], 1.1, 7)
    t = np.linspace(0, TAU, 40, endpoint=False); he = np.stack([.27*np.sin(t)**3, -.017*(13*np.cos(t)-5*np.cos(2*t)-2*np.cos(3*t)-np.cos(4*t))], 1); st = [(math.sin(q*math.pi/5)*(.30 if q % 2 == 0 else .13), -math.cos(q*math.pi/5)*(.30 if q % 2 == 0 else .13)) for q in range(10)]
    for i in range(NX):
        for j in range(NY):
            if not all(vis((i+a)/NX, (j+b)/NY) for a in (.25, .5, .75) for b in (.25, .5, .75)): continue
            m = (i+j*2) % 4; col = .95 if (i*3+j*2) % 4 == 3 else 0.0
            if m == 0: p.shape(on(i, j, he), col, 0)
            elif m == 1: p.shape(on(i, j, st), col, 0)
            elif m == 2: [p.shape(on(i, j, oval(q, 0, .065, .075, 0, 12)), col, 0) for q in (-.2, 0, .2)]
    top = [V(*quilt_at(t/160, 1)) for t in range(12, 149)]; up = [(x, y-9+1.5*math.sin(k*.35)) for k, (x, y) in enumerate(top)]; lo = [(x+(x-240)*.02, y+15+3*math.sin(k*.21+1)) for k, (x, y) in enumerate(top)]
    p.shape(up+lo[::-1], 1.0, 3, (0, -5, .70)); [p.line([(up[k][0], up[k][1]+4), (up[k][0]+2, (up[k][1]+lo[k][1])/2), (lo[k][0], lo[k][1]-3)], 1.6, 2) for k in (10, 24, 41, 55, 84, 99, 115, 128)]; p.wob = 1
def nightcap(p, U):
    p.shape(curve([(-.80, -.66), (-.74, -1.18), (-.34, -1.62), (.24, -1.66), (.78, -1.36), (1.14, -.86), (1.24, -.36), (1.06, -.40), (.86, -.74), (.80, -.66)], True), .36, 3.4, (-.12, -.06, .20)); p.line([(.22, -1.52), (.52, -1.28), (.66, -1.0)], 2.2, 2); p.line([(-.02, -1.50), (.18, -1.36), (.28, -1.18)], 1.8, 2)
    c = oval(0, -.68, .86, .17, 0, 13); p.shape(curve(np.concatenate([oval(0, -.68, .93, .20, 0, 22)*[1, 1]+np.stack([.035*np.cos(np.arange(22)*math.pi), .035*np.cos(np.arange(22)*math.pi)], 1)]), True, 5), 1.0, 3, (0, -.07, .72)); p.oval(1.16, -.22, .19, .19, 1.0, 3, 0, (-.05, -.05, .72))
def bed(p):
    p.rect(-60, -5, 600, 580, .09, 0); p.shape([(-60, 330), (540, 330), (540, 475), (-60, 475)], ('l', 0, 330, 0, 470, .13, .34), 0)
    for x in range(-560, 1100, 74): p.line([(240+(x-240)*.62, 330), (x, 474)], 1.6, 0, 0, False)
    for x, y, r in ((22, 34, 6), (460, 74, 5), (38, 128, 4), (446, 168, 5)): p.star(x, y, r, 1.0, 0, 4, .28)
    B = np.concatenate([[(76, 330), (74, 120)], curve([(74, 120), (88, 78), (128, 70), (150, 44), (196, 38), (240, 14), (284, 38), (330, 44), (352, 70), (392, 78), (406, 120)]), [(404, 330)]]); p.shape(B, .56, 4, (-6, 5, .32)); p.shape(np.concatenate([[(98, 330), (97, 132)], curve([(97, 132), (108, 100), (142, 92), (166, 68), (204, 60), (240, 40), (276, 60), (314, 68), (338, 92), (372, 100), (383, 132)]), [(382, 330)]]), .80, 2.8, (6, 5, .52))
    [p.line([(x, 64+abs(x-240)**1.35*.034), (x, 250)], 1.8, 0, .12, False) for x in range(126, 370, 38)]
    for s in (-1, 1): p.line([(240+s*8, 34), (240+s*24, 44), (240+s*40, 38), (240+s*34, 30), (240+s*28, 36)], 2.4)
    p.heart(240, 40, 11, .95, 2.6)
    for x in (62, 418): p.shape(curve([(x-11, 330), (x-10, 240), (x-13, 200), (x-8, 170), (x-11, 126), (x+11, 126), (x+8, 170), (x+13, 200), (x+10, 240), (x+11, 330)], True, 8), .52, 3.2, (-4, 0, .28)); p.oval(x, 116, 15, 6, .70, 2.8); p.oval(x, 98, 15, 16, .80, 3.2, 0, (3, -4, .46)); p.line([(x-8, 184), (x+8, 184)], 2.2, 0)
    p.shape(curve([(92, 262), (84, 196), (104, 156), (150, 150), (200, 158), (240, 152), (282, 158), (332, 150), (376, 156), (396, 196), (388, 262), (240, 276)], True), 1.0, 3.6, (6, -10, .72)); [p.line(q, 2, 2) for q in ([(108, 172), (128, 182), (138, 198)], [(372, 172), (352, 182), (342, 196)], [(100, 238), (120, 228), (132, 226)], [(380, 238), (360, 228), (350, 226)])]
    p.shape([(66, 330), (414, 330), (430, 432), (50, 432)], .26, 3); [p.shape([(x-9, 420), (x+9, 420), (x+7, 458), (x-7, 458)], .30, 3) for x in (62, 418)]
def sleeper(p, kind, st, what):
    if what == 'bed':
        U, hy = head(st, kind); k = (62+3*st)/U
        with p.at(238, 163, k, -.05):
            with p.at(-CX, -hy): p.lk = 1.15; KIND[kind](p, st, 'nap')
            with p.at(0, 0, U): nightcap(p, U)
            p.lk = 1
    elif what == 'egg': egg(p, kind, 0, 240, 292, 1.5)
    else:
        with p.at(240-CX*1.3, 306-BASE*1.3, 1.3): hiding(p, kind)
def portrait(p, kind, st):
    p.wob = .5
    if st == 0: egg(p, kind, 0, 70, 150, 1.0)
    else:
        k = .80
        with p.at(64-CX*k, 152-BASE*k, k): KIND[kind](p, st, 'idle')
if __name__ == '__main__':
    import sys
    p = Ink(480, 400); room(p); B = p.save(); S = Image.new('L', (1460, 880), 128); PAINT = .05
    def scene(k, st, po, h, w, a, l, r, t, n):
        p = Ink(480, 400, B); p.dim = .88; window(p, w); shelf(p, n); wallart(p, a); left(p, l); right(p, r); seat(p, t); p.dim = 1; KIND[k](p, st, po) if po != 'egg' and po != 'hide' else egg(p, k, st) if po == 'egg' else hiding(p, k)
        if h: hat(p, h, k, st)
        return bits(*p.tones()).convert('L')
    S.paste(scene('worm', 4, 'idle', 'flowers', 'dn', 'lights', 'plant', 'tea', 'books', 2), (0, 0)); S.paste(scene('dragon', 3, 'pet', 'wizard', 'nw', 'moon', 'cat', 'stove', 'toad', 4), (490, 0)); S.paste(scene('ink', 4, 'treat', 'top', 'en', 'clock', 'lamp', 'globe', 'cushion', 5), (980, 0))
    for i, (k, st, w) in enumerate((('worm', 4, 'bed'), ('ink', 2, 'bed'), ('dragon', 1, 'hide'))): p = Ink(480, 470); bed(p); sleeper(p, k, st, w); quilt(p); S.paste(bits(*p.tones()).convert('L'), (490*i, 408))
    S.save('/tmp/room.png')
