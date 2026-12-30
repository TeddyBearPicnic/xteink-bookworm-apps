"""The room and everything in it, as solid things."""
from kit3d import *
WHITE, PAPER, MID, DARK, INK = .86, .74, .36, .13, .015
px = lambda x, d=0: (x-240)/100*(CAM_D+d)/CAM_D                 # where a point of the screen is, at a depth behind the pet
pz = lambda y, d=0: CAM_H-(y-HOR)/100*(CAM_D+d)/CAM_D


def room():
    n = 512; yy, xx = np.mgrid[0:n, 0:n]/n; a = np.full((n, n), .80); a[(xx*8) % 1 < .46] = .66
    im = Image.fromarray((a*255).astype(np.uint8)); from PIL import ImageDraw; d = ImageDraw.Draw(im)
    for i in range(8):
        for j in range(4):
            x, y = (i+.73)*64, (j+(.25 if i % 2 else .75))*128
            d.line((x, y+12, x, y-4), 40, 2); d.line((x, y+6, x-3, y+2), 40, 2); d.line((x, y+6, x+3, y+2), 40, 2); d.ellipse((x-2, y-9, x+2, y-4), 20)
    paper = tex(np.asarray(im)/255, 'paper')
    grid(lambda u, v: (-5+10*u, WALL, 1.05+4.2*v), 1, 1, mat(.7, .9, .05, tex=paper), 0)
    m = mat(.50, .5); box(-5, WALL-.06, 0, 5, WALL, 1.05, m, 0, 0); box(-5, WALL-.13, .98, 5, WALL, 1.10, mat(WHITE, .4), .03, 1); box(-5, WALL-.12, 0, 5, WALL, .17, mat(WHITE, .4), .03, 1)
    for i in range(-7, 8): box(i*.72-.27, WALL-.10, .28, i*.72+.27, WALL-.05, .86, mat(.62, .5), .035, 0)
    for i in range(-14, 15): box(i*.42-.205, -4, -.1, i*.42+.205, WALL, 0, mat((.40, .50, .33, .45)[i % 4], .45), .012, 0)      # floor boards
    for r, h, g in ((1.98, .035, .10), (1.84, .045, .80), (1.52, .052, .30), (1.40, .058, .72)): lathe([(r, 0), (r, h-.012), (r-.012, h), (0, h)], mat(g, .95, .05), 0, cy=.55, sy=.60)
    for i in range(72):                                              # its fringe
        t = i*math.pi/36; x, y = 1.98*math.cos(t), .55+1.19*math.sin(t); cyl((x, y, .02), (x*1.045, .55+(y-.55)*1.045, .015), .013, .018, mat(.75, .9), 0, 6)


def light():
    world(.42); lamp(-2.8, -5.2, 7.6, 1.8, 720, (0, .8, .4)); lamp(-5.5, .5, 4.6, 1.6, 90, (0, 1, .6))


# ------------------------------------------------------------------ the pets. R: the size of the head; they look at you (-y)
R_OF = {1: .36, 2: .42, 3: .48, 4: .52}
SEAT = pz(330)
BODY = dict(worm=.80, ink=.42, dragon=.62)
black = lambda: mat(INK, .12, .8)
def headz(R): return SEAT+R*1.95
def face(R, z, f, pose, kind, wide=.44, dy=.10):
    """eyes, mouth, cheeks and glasses on a head at height z"""
    rx, ry, rz = 1.08*R, .98*R, R
    def on(x, h, out=0): q = max(.02, 1-(x/rx)**2-(h/rz)**2); return -(ry*math.sqrt(q)+out)
    e, up, r = R*wide, -R*dy, R*.205
    for s in (-1, 1):
        x = s*e
        if pose in ('pet', 'treat', 'sleep', 'nap'):
            g = 1 if pose in ('pet', 'treat') else -1; tube([(x+r*1.05*math.cos(t), on(x+r*1.05*math.cos(t), up+g*r*.8*math.sin(t), .012), z+up+g*r*.8*math.sin(t)-(r*.3 if g > 0 else -r*.2)) for t in np.linspace(.15, math.pi-.15, 9)], R*.035, black(), 0)
        else:
            y = on(x, up); ell(x, y+.03*R, z+up, r, r*.42, r*1.22, black(), 0, 0); k = -.32 if pose != 'sulky' else .32
            ell(x+k*r, y-r*.34, z+up+r*.48, r*.36, r*.12, r*.40, mat(1, .3, emit=1.6), 0, 0); ell(x-k*r*.9, y-r*.36, z+up-r*.5, r*.17, r*.08, r*.18, mat(1, .3, emit=1.6), 0, 0)
        if pose == 'sulky': tube([(x+s*r*1.3, on(x+s*r*1.1, up+r*1.5, .02), z+up+r*1.65), (x-s*r*.9, on(x-s*r*.9, up+r*.9, .03), z+up+r*1.0)], R*.04, black(), 0)
        if pose == 'hungry': tube([(x+s*r*1.0, on(x+s*r, up+r*1.7, .02), z+up+r*1.65), (x-s*r*.6, on(x-s*r*.6, up+r*2, .02), z+up+r*2.1)], R*.032, black(), 0)
        ell(s*R*.70, on(s*R*.70, -R*.36)+.012*R, z-R*.36, R*.13, R*.05, R*.08, mat(f*.45, .9), 0, 0)
    mz = z-R*(.50 if kind != 'dragon' else .60)
    def line(pts, w=.032): tube([(a*R, on(a*R, mz-z+b*R, .012 if kind != 'dragon' else .17*R), mz+b*R) for a, b in pts], R*w, black(), 0)
    if pose == 'idle': line([(-.15, .02), (-.10, -.05), (0, -.09), (.10, -.05), (.15, .02)])
    elif pose == 'pet': ell(0, on(0, mz-z-.04*R)+(.02 if kind != 'dragon' else -.13)*R, mz-.04*R, R*.16, R*.07, R*.14, mat(.03, .5), 0, 0); ell(0, on(0, mz-z-.1*R)-(.03 if kind != 'dragon' else .18)*R, mz-.11*R, R*.10, R*.04, R*.055, mat(.5, .6), 0, 0)
    elif pose == 'treat': line([(-.16, 0), (-.08, -.07), (0, .02), (.08, -.07), (.16, 0)])
    elif pose == 'sulky': line([(-.15, -.1), (-.08, 0), (0, .03), (.08, 0), (.15, -.1)])
    else: ell(0, on(0, mz-z)-(.0 if kind != 'dragon' else .15*R), mz, R*(.08 if pose == 'hungry' else .055), R*.05, R*(.10 if pose == 'hungry' else .06), mat(.02, .5), 0, 0)
def glasses(R, z, dy=.10, wide=.44):
    m = mat(.03, .25, .6)
    for s in (-1, 1):
        ring(s*R*wide, -R*1.02, z-R*dy, R*.34, R*.036, m, 0); tube([(s*R*(wide+.33), -R*1.0, z-R*dy*.6), (s*R*1.04, -R*.5, z+R*.02), (s*R*1.09, R*.05, z+R*.05)], R*.03, m, 0)
    tube([(-R*.10, -R*1.04, z-R*dy), (0, -R*1.08, z-R*dy+R*.05), (R*.10, -R*1.04, z-R*dy)], R*.034, m, 0)
def openbook(x, y, z, w):
    with at(x, y, z, w, 0, 0, -.42):
        for s in (-1, 1):
            grid(lambda u, v: (s*u*.52, -.02-.10*math.sin(u*2.6)*(1-u*.4), .36*v), 12, 1, mat(.10, .5), 1, .03)
            grid(lambda u, v: (s*u*.49, .035-.10*math.sin(u*2.6)*(1-u*.4), .02+.34*v), 12, 1, mat(WHITE, .7), 0, .05)
        star(.25, -.135, .19, .07, mat(.8, .5), line=0, d=.12); cyl((0, -.01, 0), (0, -.01, .36), .022, .022, mat(.06, .5), 0)
def hands(R, z, pose, f):
    m = mat(f, .55); b = SEAT; r = R*.17
    if pose == 'idle': openbook(0, -R*.98, b+R*.12, R*1.42); hs = ((-.68, -1.08, .36), (.68, -1.08, .36))
    elif pose == 'treat':
        cyl((0, -R*.92, b+R*.52), (0, -R*1.04, b+R*.54), R*.33, R*.33, mat(.42, .8), 1, bevel=.03)
        for a, c in ((-.12, .1), (.12, .02), (-.02, -.14), (.05, .18)): ball(a*R, -R*1.05, b+R*(.53+c), R*.045, mat(.03), 0)
        hs = ((-.38, -1.0, .46), (.38, -1.0, .46))
    elif pose == 'hungry':
        with at(0, -R*1.0, b+R*.30): lathe([(0, 0), (R*.4, .01), (R*.74, R*.10), (R*.76, R*.12), (R*.70, R*.11), (R*.42, R*.045), (0, R*.045)], mat(WHITE, .3)); ball(R*.1, 0, R*.06, R*.03, mat(.05), 0)
        hs = ((-.76, -1.0, .38), (.76, -1.0, .38))
    elif pose == 'sulky':
        for s, q in ((1, 0), (-1, .10)): tube([(-s*R*.72, -R*.35, b+R*.72), (-s*R*.45, -R*.78, b+R*(.52+q)), (s*R*.35, -R*.86, b+R*(.54+q))], R*.12, m)
        return
    elif pose == 'pet': hs = ((-.52, -.72, .70), (.52, -.72, .70))
    else: hs = ((-.36, -.70, .40), (.36, -.70, .40))
    for a, y, h in hs:
        ball(a*R, y*R, b+h*R, r, m); s = 1 if a > 0 else -1; tube([(s*R*.70, -R*.25, b+R*.80), (s*R*.84, -R*.62, b+R*.62), (a*R, y*R+r*.4, b+h*R)], R*.095, m, 0)
def extras(R, z, pose):
    if pose == 'pet':
        for a, h, r in ((-1.62, .12, .08), (1.62, .20, .10), (1.84, -.36, .055), (-1.80, -.36, .05)): heart(a*R, -.3, z+h*R, r, mat(.05, .35, .6), 0, .5)
    elif pose == 'hungry':
        for q in (0, 1): tube([(-R*1.42-q*.09, -.3, z-R*.6), (-R*1.54-q*.09, -.3, z-R*.8), (-R*1.40-q*.09, -.3, z-R), (-R*1.52-q*.09, -.3, z-R*1.2)], .013, mat(.03), 0)
    elif pose == 'sulky':
        tube([(R*1.62+.14*math.cos(t)*(1-t/26), -.3, z+.09*math.sin(t*1.3)) for t in np.linspace(0, 14, 40)], .012, mat(.03), 0, False)
    elif pose == 'sleep': text('z', R*1.34, -.3, z-R*.4, .22, mat(.03)); text('Z', R*1.66, -.3, z, .32, mat(.03))
def worm(st, pose):
    R = R_OF[st]; z = headz(R); f = BODY['worm']; m, d = mat(f, .55), mat(.30, .55); b = SEAT
    for i, (dx, r, y) in enumerate([(.72, .50, .30), (1.18, .43, .58), (1.54, .35, .74), (1.72, .25, .50)][:{1: 2, 2: 3, 3: 3, 4: 4}[st]]):
        ell(dx*R, y*R, b+r*R*.98, r*R*.80, r*R, r*R, d if i % 2 == 0 else m, -.25)
        if i < 3: ell(dx*R-.05, y*R-r*R*.8, b+.02, .06, .08, .035, mat(.05, .4), 0, 0)
    ell(0, 0, b+R*.60, R*.78, R*.72, R*.66, m)
    for q in (.42, .70): tube([(R*.74*math.sin(t)*(1 if q > .5 else .93), -R*.70*math.cos(t)*(1 if q > .5 else .95), b+R*q) for t in np.linspace(-1.0, 1.0, 11)], R*.014, mat(.25), 0)
    for s in (-1, 1): ell(s*R*.38, -R*.62, b+R*.07, R*.20, R*.24, R*.12, mat(.05, .35, .5))
    for s in (-1, 1): tube([(s*R*.34, 0, z+R*.85), (s*R*.42, -.02, z+R*1.18), (s*R*.62, -.04, z+R*1.34), (s*R*.82, -.05, z+R*1.28)], R*.040, mat(.05, .4)); ball(s*R*.86, -.05, z+R*1.27, R*.12, mat(.04, .25, .6))
    ell(0, 0, z, R*1.08, R*.98, R, m); face(R, z, f, pose, 'worm')
    if st >= 3: glasses(R, z)
    if st == 4:
        for s in (-1, 1): tube([(s*R*.64, -R*.70, z+R*.36), (s*R*.42, -R*.80, z+R*.46), (s*R*.22, -R*.86, z+R*.40)], R*.055, mat(.9, .9), 0)
    hands(R, z, pose, f); extras(R, z, pose)
def ink(st, pose):
    R = R_OF[st]; z = headz(R)-R*.12; f = BODY['ink']; m = mat(f, .35, .5); b = SEAT; w = R*.15
    for a, y in ((1.42, .1), (-1.42, .1), (1.02, -.55), (-1.02, -.55), (.42, -.80), (-.42, -.80), (.9, .75), (-.9, .75)):
        s = 1 if a > 0 else -1
        tube([(a*R*.35, y*R*.35, b+R*.8), (a*R*.55, y*R*.6, b+R*.38), (a*R*.8, y*R*.9, b+w*.9), (a*R*1.05, y*R*1.05, b+w*.8), (a*R*1.05+s*R*.20, y*R*1.1, b+w*1.3), (a*R*1.05+s*R*.12, y*R*1.1, b+w*2.5)], w, m, 1, taper=[1.4, 1.25, 1, .85, .6, .35])
    ell(0, 0, z+R*.05, R*1.10, R, R*1.12, m); ell(0, 0, b+R*.75, R*.72, R*.66, R*.5, m, 0, 0)
    for a, h, r in ((-.55, .62, .12), (-.30, .82, .08), (.62, .55, .09)): ell(a*R, -math.sqrt(max(0, 1-(a/1.1)**2-((h-.05)/1.12)**2))*R*.985, z+h*R, r*R, r*R*.35, r*R, mat(.14, .4), 0, 0)
    face(R, z, f, pose, 'ink', dy=.14)
    if st >= 3: glasses(R, z, .14)
    hands(R, z, pose, f); extras(R, z, pose)
def dragon(st, pose):
    R = R_OF[st]; z = headz(R); f = BODY['dragon']; m = mat(f, .5); b = SEAT; dk = mat(.17, .55)
    k = R*(.66 if st < 3 else .86)
    for s in (-1, 1):                                                 # wings: fingers with a skin between them
        o = (s*R*.55, R*.45, b+R*.85); tips = [(s*(R*.55+k*.75), R*.75, b+R*.85+k*1.15), (s*(R*.55+k*1.35), R*.60, b+R*.85+k*.75), (s*(R*.55+k*1.45), R*.45, b+R*.85+k*.10), (s*(R*.55+k*.95), R*.35, b+R*.85-k*.30)]
        for t in tips: tube([o, tuple((p+q)/2+(.06*R if i == 2 else 0) for i, (p, q) in enumerate(zip(o, t))), t], R*.045, m, 0, taper=[1.2, 1, .4])
        for t, u in zip(tips, tips[1:]):
            def skin(a, c, t=t, u=u):
                p = [t[i]*(1-a)+u[i]*a for i in range(3)]; sag = 1-.22*math.sin(a*math.pi)*c
                return tuple(o[i]+(p[i]-o[i])*c*sag+(.05*R*math.sin(a*math.pi)*c if i == 1 else 0) for i in range(3))
            grid(skin, 8, 8, dk, 1, .012)
    tube([(R*.35, R*.4, b+R*.25), (R*.95, R*.55, b+R*.14), (R*1.45, R*.2, b+R*.13), (R*1.66, -R*.1, b+R*.38), (R*1.62, -R*.15, b+R*.62)], R*.17, m, 1, taper=[1.5, 1.2, .9, .6, .4]); heart(R*1.62, -R*.17, b+R*.80, R*.20, mat(.05, .3, .6), 1, .45)
    ell(0, 0, b+R*.60, R*.78, R*.72, R*.66, m); ell(0, -R*.20, b+R*.56, R*.52, R*.56, R*.52, mat(.86, .6), 0, 0)
    for q in (.36, .56, .76): tube([(R*.42*math.sin(t), -R*(.20+.56*math.sqrt(max(0, 1-((q-.56)/.52)**2))*math.cos(t*.62)), b+R*q) for t in np.linspace(-1.1, 1.1, 9)], R*.014, mat(.2), 0)
    for s in (-1, 1): ell(s*R*.42, -R*.66, b+R*.12, R*.24, R*.26, R*.15, m)
    for s in (-1, 1):
        tube([(s*R*.42, 0, z+R*.80), (s*R*.56, .02, z+R*1.12), (s*R*.74, .02, z+R*1.42)], R*.17, mat(.88, .4), 1, taper=[1.2, .8, .12])
        ell(s*R*1.18, .03, z+R*.16, R*.36, R*.12, R*.17, m, -s*.45); ell(s*R*1.20, -.02, z+R*.16, R*.26, R*.10, R*.10, mat(.2, .7), -s*.45, 0)
    for i in range(4): ell(0, R*(-.55+i*.35), z+R*(.90+.12*math.sin(i)), R*.07, R*.13, R*.14, dk, 0, 0)
    ell(0, 0, z, R*1.08, R*.98, R*.98, m); ell(0, -R*.72, z-R*.46, R*.44, R*.42, R*.29, mat(.86, .55), 0, 1)
    for s in (-1, 1): ell(s*R*.14, -R*1.115, z-R*.36, R*.045, R*.03, R*.055, mat(.03), 0, 0)
    face(R, z, f, pose, 'dragon', .50, .06)
    if st >= 3: glasses(R, z, .06, .50)
    hands(R, z, pose, f); extras(R, z, pose)
KIND = dict(worm=worm, ink=ink, dragon=dragon)


def egg(kind, crack, z=None):
    b = SEAT if z is None else z; f = dict(worm=.85, ink=.50, dragon=.66, locked=.30)[kind]; m = mat(f, .4, .4); H = 1.22; D = mat(.10, .5)
    r = lambda h: .50*math.sqrt(max(0, 1-(2*h-1)**2))*(1-.22*(h-.42)*2)                        # half its width at a height from 0 to 1
    with at(0, 0, b, 1, 0, (0, -.12, .12, 0)[crack]):
        lathe([(r(i/40), H*i/40) for i in range(41)], m)
        on = lambda a, h: (r(h)*math.sin(a)*1.004, -r(h)*math.cos(a)*1.004, H*h)
        if kind == 'worm':
            for a, h, s in ((-.42, .28, .09), (.40, .42, .11), (-.22, .60, .08), (.62, .20, .07), (.16, .78, .07), (-.75, .46, .06), (1.1, .5, .09), (-1.2, .3, .08)):
                x, y, zz = on(a, h); ell(x*.98, y*.98, zz, s*math.cos(a), .02+abs(s*math.sin(a)), s, mat(.30, .5), 0, 0)
        elif kind == 'ink':
            for h in (.25, .48, .70): tube([on(-1.5+i*.15, h+(.035 if i % 2 else -.035)) for i in range(21)], .017, D, 0, False, False)
        elif kind == 'dragon':
            for j, h in enumerate((.18, .34, .50, .66, .80)):
                for i in range(-3, 4):
                    a = (i+.5*(j % 2))*.42
                    if abs(a) < 1.45: tube([on(a+.19*math.cos(t), h-.075*math.sin(t)) for t in np.linspace(0, math.pi, 7)], .013, D, 0)
        else: text('?', 0, -.53, .40, .62, D)
        if crack:
            q = [(-.70, .58), (-.46, .48), (-.25, .61), (0, .46), (.25, .62), (.46, .49), (.70, .60)]
            tube([on(a, h) for a, h in (q[:5] if crack == 1 else q)], .022, mat(.01), 0, False, False)
            if crack == 3:
                for s in (-1, 1): x, y, zz = on(s*.20, .70); ell(x, y, zz, .05, .03, .065, black(), 0, 0); ball(x-.015, y-.03, zz+.02, .015, mat(1, emit=2), 0)
    if crack:
        for s in (-1, 1): tube([(s*(.70+.09*math.cos(t)), -.2, b+.6+.2*math.sin(t)) for t in np.linspace(-.9, .9, 7)], .014, mat(.03), 0)
def hiding(kind):
    b = SEAT; f = BODY[kind]; m = mat(f, .5)
    if kind == 'dragon': tube([(.4, .3, b+.1), (.75, .2, b+.08), (.92, 0, b+.24)], .07, m); heart(.93, 0, b+.38, .10, mat(.05))
    if kind == 'ink': tube([(.4, .2, b+.1), (.74, .1, b+.08), (.90, 0, b+.16), (.82, 0, b+.27)], .08, m, 1, taper=[1.2, 1, .7, .4])
    if kind == 'worm': ell(.60, .2, b+.15, .13, .16, .15, mat(.3)); ell(.80, .1, b+.12, .10, .12, .12, m)
    with at(0, 0, b, 1, -.18):
        c = mat(.16, .45, .4); box(-.58, -.16, 0, .58, -.10, 1.36, c, .03); box(-.58, .22, 0, .58, .28, 1.36, c, .03); box(-.60, -.15, 0, -.50, .27, 1.36, c, .04); box(-.52, -.10, .04, .54, .22, 1.32, mat(.85, .8), 0)
        box(-.26, -.18, .92, .42, -.15, 1.20, mat(.85), .02, 0); text('DO NOT', .08, -.185, 1.0, .155, mat(.02))
        ell(.08, -.155, .52, .36, .02, .20, mat(.005), 0, 0)
        for s in (-1, 1): ell(.08+s*.15, -.165, .52, .09, .03, .10, mat(.95, emit=.5), 0, 0); ell(.10+s*.15, -.19, .50, .045, .02, .055, black(), 0, 0)


HATS = ['none', 'cap', 'wizard', 'top', 'beret', 'flowers', 'sleuth', 'party', 'crown', 'santa', 'space', 'headphones']
def hat(k, kind, st):
    if k == 'none': return
    R = R_OF[st]; z = headz(R)-(R*.12 if kind == 'ink' else 0)
    with at(0, 0, z+R*.70+(R*.14 if kind == 'ink' else 0), R/.5, 0, 0, .10):
        if k == 'cap':
            m = mat(.07, .6); lathe([(.36, -.06), (.36, .16), (0, .18)], m)
            with at(0, 0, .21, 1, math.pi/4, 0, 0): box(-.40, -.40, 0, .40, .40, .035, m, .01)
            ball(0, 0, .26, .03, mat(.5), 0); tube([(0, 0, .26), (.35, -.25, .255), (.46, -.32, .20), (.47, -.33, .0)], .014, mat(.85), 0); cyl((.47, -.33, .02), (.47, -.33, -.12), .02, .045, mat(.85), 1)
        elif k == 'wizard':
            m = mat(.13, .6); lathe([(.56, -.03), (.58, .0), (.56, .02), (.34, .05)], m)
            tube([(0, 0, .0), (-.02, 0, .25), (.0, 0, .48), (.10, 0, .64), (.20, -.02, .72)], .34, m, 1, taper=[1, .74, .42, .2, .04]); tube([(.345*math.cos(t), .345*math.sin(t), .07) for t in np.linspace(0, 2*math.pi, 30)], .028, mat(.7), 0, True)
            for x, h, r in ((.03, .30, .085), (-.14, .17, .05), (.17, .16, .05)): star(x, -.30+h*.42, h, r, mat(.95, emit=.4), d=.15, line=0)
        elif k == 'top':
            m = mat(.05, .35, .5); lathe([(.46, 0), (.48, .02), (.46, .04), (.28, .04), (.27, .06), (.30, .50), (.28, .52), (0, .52)], m); lathe([(.279, .06), (.283, .16)], mat(.7), 0)
        elif k == 'beret': ell(.05, .02, .12, .52, .46, .17, mat(.12, .8), .12); lathe([(.33, -.05), (.34, .04)], mat(.05), 0); cyl((.05, 0, .26), (.08, 0, .38), .018, .012, mat(.12), 1)
        elif k == 'flowers':
            for i in range(13):
                t = i*2*math.pi/13+.24; x, y = .40*math.sin(t), -.38*math.cos(t); big = i % 2 == 0; q = .085 if big else .065
                with at(x, y, .10 if big else .07, 1, t, 0, -.5):
                    for p in range(5): a = p*2*math.pi/5; ell(q*.85*math.cos(a), 0, q*.85*math.sin(a), q*.62, q*.3, q*.62, mat(.9 if big else .45, .7), 0, 1)
                    ball(0, -.02, 0, q*.42, mat(.06), 0)
        elif k == 'sleuth':
            t = np.full((64, 64), .55); t[:, ::16] = .15; t[::16, :] = .15; t[:, 1::16] = .15; m = mat(.45, .8); lathe([(.39, -.03)]+[(.40*math.cos(a), .40*math.sin(a)) for a in np.linspace(.1, 1.57, 12)], m)
            for s in (-1, 1): ell(0, s*.42, .0, .30, .24, .03, mat(.25, .7))
            for i in range(6): a = i*math.pi/6; tube([(.405*math.cos(q)*math.cos(a), .405*math.cos(q)*math.sin(a), .405*math.sin(q)) for q in np.linspace(.05, math.pi-.05, 14)], .008, mat(.1), 0)
            for s in (-1, 1): ell(s*.07, -.02, .44, .08, .05, .05, mat(.2))
        elif k == 'party':
            cyl((0, 0, -.02), (.05, 0, .60), .27, .015, mat(.88, .5))
            for h in (.08, .24, .40): q = .27*(1-h/.61); cyl((.08*h, 0, h), (.08*(h+.08), 0, h+.08), q*1.015, .27*(1-(h+.08)/.61)*1.02, mat(.13, .5), 0, caps=False)
            for i in range(26): a = i*2.4; b_ = math.acos(1-2*(i+.5)/26); cyl((.05, 0, .61), (.05+.11*math.sin(b_)*math.cos(a), .11*math.sin(b_)*math.sin(a), .61+.11*math.cos(b_)), .012, .008, mat(.05), 0, 6)
        elif k == 'crown':
            m = mat(.26, .2, .9); n = 60
            def f(u, v): a = u*2*math.pi; h = .12+.24*abs(math.cos(a*2.5+math.pi/2*0))**1.5; r = .35+.06*v; return (r*math.sin(a), -r*math.cos(a), -.03+h*v)
            grid(f, 80, 6, m, 1, .025)
            for i in range(5): a = i*2*math.pi/5; ball(.415*math.sin(a), -.415*math.cos(a), .36, .045, mat(.92, .2, .8), 1); ball(.375*math.sin(a+.63), -.375*math.cos(a+.63), .05, .035, mat(.05, .1, .9), 0)
        elif k == 'santa':
            m = mat(.15, .75); lathe([(.40, 0), (.42, .05), (.40, .10), (0, .10)], mat(.9, .95), 1); tube([(0, 0, .02), (.0, .02, .28), (.14, .02, .44), (.36, .0, .36), (.50, -.03, .14)], .38, m, 1, taper=[1, .84, .55, .3, .14]); ball(.52, -.05, .08, .095, mat(.95, .95))
            for i in range(22): a = i*2*math.pi/22; ball(.40*math.cos(a), .40*math.sin(a), .05, .075, mat(.92, .95), 0)
        elif k == 'space':
            lathe([(.42, -.05)]+[(.43*math.cos(a), .40*math.sin(a)) for a in np.linspace(0, 1.57, 14)], mat(.80, .15, .9)); tube([(.435*math.cos(t), .435*math.sin(t), .0) for t in np.linspace(0, 2*math.pi, 40)], .035, mat(.2, .3), 1, True)
            box(-.11, -.44, .10, .11, -.34, .24, mat(.08, .2, .8), .03); cyl((0, 0, .38), (0, 0, .58), .015, .012, mat(.05), 0); ball(0, 0, .62, .055, mat(.05, .2, .8))
        elif k == 'headphones':
            tube([(.60*math.cos(t), .02, -.32+.62*math.sin(t)) for t in np.linspace(.12, math.pi-.12, 24)], .045, mat(.06, .3, .6), 1)
            for s in (-1, 1): cyl((s*.50, .02, -.28), (s*.63, .02, -.28), .17, .15, mat(.10, .4), 1, bevel=.04); cyl((s*.46, .02, -.28), (s*.51, .02, -.28), .16, .17, mat(.5, .9), 0)


# ------------------------------------------------------------------ what stands and hangs in the room
def onwall(x, y): return px(x, WALL), pz(y, WALL)
def window(k):
    t, win = k[0], k[1] == 'w'; n = 256; sky = dict(d=.95, e=.42, n=.02)[t]; yy, xx = np.mgrid[0:n, 0:n]/n
    a = np.full((n, n), sky)*(1-.35*(1-yy) if t != 'n' else 1); im = Image.fromarray((np.clip(a, 0, 1)*255).astype(np.uint8)); from PIL import ImageDraw; d = ImageDraw.Draw(im)
    if t == 'n':
        d.ellipse((150, 30, 215, 95), 255); d.ellipse((132, 20, 197, 85), 5)
        for x, y in ((36, 40), (95, 85), (60, 128), (120, 30), (220, 130), (180, 120)): d.ellipse((x-4, y-4, x+4, y+4), 255)
    elif t == 'e': d.ellipse((80, 130, 180, 230), 255)
    else:
        d.ellipse((160, 28, 215, 83), 255, 0, 5)
        for x, y, r in ((40, 100, 22), (72, 88, 30), (104, 102, 22)): d.ellipse((x-r, y-r, x+r, y+r), 255)
    g = (.95 if win else .45)*(1 if t == 'd' else .75 if t == 'e' else .35)
    d.polygon([(0, 256), (0, 185), (60, 160), (130, 178), (200, 158), (256, 172), (256, 256)], int(255*g*.8)); d.polygon([(0, 256), (0, 215), (90, 190), (180, 212), (256, 200), (256, 256)], int(255*g))
    for x, h in ((62, 60), (200, 44)): d.polygon([(x-h*.36, 218), (x, 218-h), (x+h*.36, 218)], int(255*(.18 if t != 'n' else .08)))
    if win:
        for i in range(26): x, y = (i*i*37+i*91) % 256, (i*i*53+i*29) % 250; d.ellipse((x-3, y-3, x+3, y+3), 255)
    x0, z0 = onwall(24, 152); x1, z1 = onwall(116, 26); W = WALL
    grid(lambda u, v: (x0+(x1-x0)*u, W-.02, z0+(z1-z0)*v), 1, 1, mat(.5, .4, emit=0, tex=tex(np.asarray(im)/255, 'sky'+k)), 0)
    m = mat(.85, .4); c = (x0+x1)/2; h = (z0+z1)/2+.1
    for a in ((x0-.09, z0-.05, x0+.03, z1+.09), (x1-.03, z0-.05, x1+.09, z1+.09), (x0-.09, z1-.03, x1+.09, z1+.09), (x0-.09, z0-.09, x1+.09, z0+.03)): box(a[0], W-.18, a[1], a[2], W, a[3], m, .02)
    box(c-.03, W-.12, z0, c+.03, W, z1, m, .012); box(x0, W-.12, h-.03, x1, W, h+.03, m, .012); box(x0-.18, W-.34, z0-.14, x1+.18, W, z0-.06, m, .025)
    cyl((x0-.24, W-.36, z1+.16), (x1+.24, W-.36, z1+.16), .028, .028, mat(.06, .3, .6)); [ball(x, W-.36, z1+.16, .06, mat(.06, .3, .6)) for x in (x0-.25, x1+.25)]
    for s, e in ((-1, x0-.17), (1, x1+.17)):                            # curtains, tied back, with real folds
        def cu(u, v, s=s, e=e):
            w = .52*(1-.66*math.exp(-((v-.36)/.16)**2))*(1-.18*max(0, .36-v)); a = u*w
            return (e-s*a, W-.30-.055*math.cos(u*22)*(.6+.4*w/.52)-.02, z1+.15-(1-v)*1.86)
        grid(cu, 60, 30, mat(.40, .85), 1, .012); cyl((e-s*.10, W-.42, z1+.15-.64*1.86), (e-s*.10, W-.24, z1+.15-.64*1.86), .11, .11, mat(.06), 1)
def book(x, z, w, h, d, g, y=WALL, tilt=0):
    with at(x, 0, z, 1, 0, tilt): m = mat(g, .55); box(0, y-d, 0, w, y-.03, h, m, .018); [box(-.002, y-d-.004, h*q, w+.002, y-d+.02, h*q+.018, mat(.8 if g < .3 else .08), 0, 0) for q in (.16, .82)]
def shelf(n):
    x0, z0 = onwall(368, 214); x1, z1 = onwall(464, 14); D = .46; Y = WALL; m = mat(.66, .5)
    box(x0, Y-.04, z0, x1, Y, z1, mat(.45, .7), 0, 0)
    for a in ((x0-.05, x0+.03), (x1-.03, x1+.05)): box(a[0], Y-D, z0, a[1], Y, z1, m, .015)
    hs = [z0+(z1-z0)*i/3 for i in range(4)]
    for h in hs: box(x0-.05, Y-D-.02, h-.04, x1+.05, Y, h+.03, m, .015)
    fills = [(.13, .60, .06), (.17, .52, .55), (.11, .64, .28), (.18, .56, .85), (.13, .50, .14), (.15, .63, .62), (.11, .55, .04), (.16, .60, .40)]; want = [3, 5, 8, 12, 15, 17][n]; k = 0
    for row in (2, 1, 0):
        x = x0+.05
        for j in range(7):
            w, h, g = fills[(j+row*3) % 8]
            if k >= want or x+w > x1-.05: break
            if (j == 4 or j == want-k-1 and j > 2) and x+w+.18 < x1-.04: book(x+.02, hs[row]+.03, w, h, .36, g, tilt=.22); x += w+.18
            else: book(x, hs[row]+.03, w, h, .36, g); x += w+.008
            k += 1
    z = hs[1]+.03
    if n < 3:
        with at(x0+.30, Y-.30, z, 1, .15, 0, -.12): box(-.2, -.02, 0, .2, .02, .46, mat(.88), .02); box(-.15, -.03, .05, .15, -.018, .41, mat(.75), 0, 0); heart(0, -.035, .22, .09, mat(.05), 0, .15)
        pot(x0+.86, Y-.28, z, .15, trail=True)
    if n < 4: jar(x1-.27, Y-.28, hs[0]+.03)
def jar(x, y, z):
    lathe([(0, 0), (.14, 0), (.155, .03), (.155, .26), (.12, .31), (.12, .34)], mat(.75, .15, .8), 1, cx=x, cy=y); cyl((x, y, .34+z-z), (x, y, .40), .135, .135, mat(.08, .4), 1) if False else None
    for o in GROUP[-1:]: o.matrix_world = o.matrix_world @ Matrix.Translation((0, 0, z))
    cyl((x, y, z+.33), (x, y, z+.40), .135, .135, mat(.08, .4), 1, bevel=.02)
    for i in range(7): a = i*2.4; ball(x+.09*math.cos(a), y-.10+.02*math.sin(a), z+.06+.028*i, .035, mat(.12), 0)
def pot(x, y, z, r, trail=False):
    with at(x, y, z):
        lathe([(0, 0), (r*.66, 0), (r*.95, r*1.35), (r*1.08, r*1.35), (r*1.10, r*1.65), (r*.95, r*1.65), (r*.90, r*1.4), (0, r*1.4)], mat(.55, .6))
        if trail:
            for i in range(9):
                a = i*2.4; q = .6+.4*((i*37) % 10)/10; X, Y_ = math.cos(a), -abs(math.sin(a)); p = [(0, 0, r*1.6), (X*r*.9, Y_*r*.9, r*2.3), (X*r*1.7, Y_*r*1.3, r*1.7), (X*r*1.8, Y_*r*1.4, r*(1.4-q*1.6))]
                tube(p, .012, mat(.12), 0)
                for t in (.45, .7, .95): c = Vector(p[1]).lerp(Vector(p[3]), t); ell(c.x, c.y, c.z+.03, r*.30, r*.12, r*.24, mat(.25, .5), a, 1, 16)
def wallart(k):
    Y = WALL; at_ = lambda x, y: onwall(x, y)
    if k == 'lights':
        P3 = [(*at_(x, y),) for x, y in ((144, 24), (175, 44), (210, 54), (244, 57), (278, 54), (313, 44), (344, 24))]; tube([(x, Y-.10, z) for x, z in P3], .014, mat(.04), 0)
        for i in range(11):
            t = i/10; x = 152+184*t; y = 27+30*(1-(2*t-1)**2); X, Z = at_(x, y); cyl((X, Y-.10, Z), (X, Y-.10, Z-.07), .03, .035, mat(.04), 1); ell(X, Y-.10, Z-.15, .062, .062, .09, mat(.95, .2, emit=1.3 if i % 2 == 0 else .25), 0, 1)
    elif k == 'bunting':
        tube([(*(lambda q: (q[0], Y-.08, q[1]))(at_(x, y)),) for x, y in ((144, 16), (190, 34), (244, 41), (298, 34), (344, 16))], .015, mat(.04), 0)
        for i in range(8):
            t = .06+.88*i/7; X, Z = at_(144+200*t, 17+24*(1-(2*t-1)**2))
            with at(X, Y-.09, Z, 1, (.25, -.2, .1)[i % 3]): slab([(-.16, 0), (.16, 0), (0, -.44)], -.012, .012, mat((.85, .08, .40)[i % 3], .8), .008); (heart(0, -.02, -.14, .06, mat(.05), 0, .1) if i % 3 == 0 else None)
    elif k in ('moon', 'map'):
        n = 256; yy, xx = np.mgrid[0:n, 0:n*3//2]/n; from PIL import ImageDraw
        if k == 'moon':
            im = Image.new('L', (384, 256), 12); d = ImageDraw.Draw(im); d.ellipse((130, 50, 250, 170), 245); d.ellipse((165, 40, 275, 150), 12)
            for x, y in ((50, 60), (80, 160), (310, 70), (300, 150), (330, 200), (30, 120)): d.polygon([(x, y-14), (x+4, y-4), (x+14, y), (x+4, y+4), (x, y+14), (x-4, y+4), (x-14, y), (x-4, y-4)], 255)
            d.polygon([(0, 256), (0, 215), (90, 185), (190, 215), (290, 190), (384, 218), (384, 256)], 110); X0, Z0 = at_(180, 100); X1, Z1 = at_(300, 14)
        else:
            im = Image.new('L', (384, 256), 205); d = ImageDraw.Draw(im); d.polygon([(40, 90), (100, 50), (160, 80), (140, 150), (80, 170), (40, 140)], 95); d.polygon([(220, 150), (270, 100), (345, 120), (350, 190), (290, 215)], 95)
            for i in range(7): d.line((130+i*22, 110+i*7, 141+i*22, 113+i*7), 10, 6)
            d.line((285, 140, 312, 170), 5, 8); d.line((312, 140, 285, 170), 5, 8); d.ellipse((310, 28, 350, 68), 235, 20, 4); d.polygon([(330, 32), (338, 48), (330, 64), (322, 48)], 20); X0, Z0 = at_(172, 98); X1, Z1 = at_(308, 16)
        t = tex(np.asarray(im)/255, 'art'+k); by = Y-.06
        if k == 'map':
            grid(lambda u, v: (X0+(X1-X0)*u, by-.03-.05*math.cos(v*9)*(1-v), Z0+(Z1-Z0)*v), 2, 20, mat(.7, .9, tex=t), 1, .01)
            for z in (Z0, Z1): cyl((X0-.09, by-.05, z), (X1+.09, by-.05, z), .055, .055, mat(.14, .4), 1); [ball(x, by-.05, z, .075, mat(.14, .4), 1) for x in (X0-.1, X1+.1)]
        else:
            grid(lambda u, v: (X0+(X1-X0)*u, by, Z0+(Z1-Z0)*v), 1, 1, mat(.5, .6, tex=t), 0); w = .10
            for a in ((X0-w, Z0-w, X0, Z1+w), (X1, Z0-w, X1+w, Z1+w), (X0-w, Z0-w, X1+w, Z0), (X0-w, Z1, X1+w, Z1+w)): box(a[0], by-.12, a[1], a[2], Y, a[3], mat(.55, .4), .03)
    elif k == 'clock':
        X, Z = at_(244, 62)
        with at(X, Y-.22, Z):
            box(-.42, -.02, -.36, .42, .22, .30, mat(.42, .5), .02); [slab([(s*.02, .78), (s*.66, .22), (s*.60, .12), (s*.02, .64)], -.12, .24, mat(.14, .6), .015) for s in (-1, 1)]; slab([(-.40, .28), (0, .64), (.40, .28)], .0, .2, mat(.42, .5), 0)
            cyl((0, -.05, -.03), (0, -.02, -.03), .25, .25, mat(.9, .4), 1, bevel=.01)
            for i in range(12): a = i*math.pi/6; ball(.20*math.sin(a), -.055, -.03+.20*math.cos(a), .014, mat(.03), 0)
            tube([(0, -.065, -.03), (0, -.065, .13)], .016, mat(.02), 0); tube([(0, -.065, -.03), (.11, -.065, -.08)], .016, mat(.02), 0)
            ell(0, -.03, .42, .09, .03, .10, mat(.02), 0, 0); ell(0, -.08, .42, .06, .07, .06, mat(.8), 0, 1); cyl((0, -.14, .42), (0, -.20, .41), .02, .002, mat(.2), 0)
            for x, h in ((-.14, .52), (.12, .40)): cyl((x, .05, -.36), (x, .05, -.36-h+.12), .008, .008, mat(.05), 0, 6); ell(x, .05, -.36-h+.06, .05, .05, .09, mat(.08, .5), 0, 1)
def left(k):
    if k == 'none': return
    X = px(62, .3)
    with at(X, .3, 0):
        if k == 'plant':
            lathe([(0, 0), (.21, 0), (.29, .50), (.33, .50), (.34, .64), (.29, .64), (.27, .54), (0, .54)], mat(.80, .5))
            for s in (-1, 1): ell(s*.085, -.262, .30, .022, .012, .032, mat(.02), 0, 0)
            tube([(-.05, -.262, .22), (0, -.262, .195), (.05, -.262, .22)], .011, mat(.02), 0)
            for i in range(11):
                a = i*2.4; ln = 1.08-.035*i; t = .16+.05*i; dx, dy = math.sin(a), -math.cos(a)*.8
                def leaf(u, v, dx=dx, dy=dy, ln=ln, t=t):
                    q = v*ln; o = t*q*q*.75+.05*v; w = .115*math.sin(math.pi*min(1, v*.94+.06))**.8; h = .55+q*(1-.20*t*q); sx, sy = -dy, dx; c = (u-.5)*2
                    return (dx*o+sx*w*c, dy*o+sy*w*c-(.045*abs(c))*0, h+.05*abs(c))
                grid(leaf, 6, 16, mat((.16, .24, .34)[i % 3], .4, .5), 1, .008)
        elif k == 'lamp':
            lathe([(0, 0), (.25, 0), (.26, .03), (.10, .07), (.03, .10), (.025, 1.45), (0, 1.45)], mat(.06, .3, .6)); lathe([(.45, 1.36), (.27, 1.94)], mat(.92, .8, emit=.55), 1); ring(0, 0, 1.36, .45, .014, mat(.1), 0, 1, 'Z'); ring(0, 0, 1.94, .27, .012, mat(.1), 0, 1, 'Z')
            for i in range(30): a = i*math.pi/15; cyl((.45*math.cos(a), .45*math.sin(a), 1.36), (.45*math.cos(a), .45*math.sin(a), 1.28), .010, .016, mat(.12), 0, 6)
        elif k == 'telescope':
            for a in (0, 2.1, 4.2): cyl((0, 0, .95), (.30*math.sin(a), -.30*math.cos(a), 0), .03, .022, mat(.08, .4), 1)
            ball(0, 0, .97, .08, mat(.08, .3)); 
            with at(0, 0, 1.08, 1, -.5, -.62):
                cyl((-.42, 0, 0), (.20, 0, 0), .10, .12, mat(.72, .25, .7), 1); cyl((.16, 0, 0), (.50, 0, 0), .15, .16, mat(.88, .25, .7), 1, bevel=.015); cyl((-.56, 0, 0), (-.40, 0, 0), .065, .07, mat(.06), 1); ring(0, 0, 0, .122, .012, mat(.08), 0) if False else None
                cyl((.499, 0, 0), (.505, 0, 0), .135, .135, mat(.03, .05, .9), 0); [cyl((x, 0, 0), (x+.04, 0, 0), .127, .127, mat(.1), 0) for x in (-.18, .10)]
        elif k == 'cat':
            for i in range(5): r = .50-.015*(4-i)+.02*(i % 2); tube([(r*math.cos(t), r*.62*math.sin(t), .055+i*.075) for t in np.linspace(0, 2*math.pi, 40)], .05, mat((.42, .56)[i % 2], .8), 1, True)
            ell(0, 0, .24, .46, .28, .12, mat(.85, .95), 0, 0); m = mat(.035, .45, .35)
            ell(.08, .02, .47, .40, .27, .22, m); ell(-.24, -.16, .50, .20, .18, .17, m)
            for s in (-1, 1): cyl((-.24+s*.11, -.15, .57), (-.24+s*.14, -.14, .74), .07, .005, m, 1); tube([(-.24+s*.075-.045, -.335, .465), (-.24+s*.075, -.345, .44), (-.24+s*.075+.045, -.335, .465)], .010, mat(.9, emit=.6), 0)
            ell(-.24, -.342, .415, .02, .01, .014, mat(.7, emit=.4), 0, 0); tube([(.42, -.02, .44), (.40, -.22, .40), (.18, -.30, .38), (-.02, -.31, .38)], .055, m, 1)
            text('z', .22, -.2, .92, .19, mat(.03)); text('Z', .36, -.2, 1.10, .26, mat(.03))
        elif k == 'stack':
            z = 0
            for w, g, d, r in ((.96, .60, 0, .05), (.84, .07, .05, -.10), (.90, .88, -.04, .12), (.72, .28, .02, -.06), (.78, .62, -.02, .2)):
                with at(d, 0, z, 1, r): c = mat(g, .5); box(-w/2, -.30, 0, w/2, .30, .022, c, .008); box(-w/2, -.30, .165, w/2, .30, .187, c, .008); box(-w/2, .27, 0, w/2, .31, .187, c, .01); box(-w/2+.02, -.28, .02, w/2-.02, .28, .167, mat(.88, .9), 0, 0); [box(-w/2+.03, -.283+.001*q, .035+.024*q, w/2-.03, -.279, .041+.024*q, mat(.45), 0, 0) for q in range(6)]
                z += .19
            with at(0, -.03, z): lathe([(0, .0), (.13, 0), (.15, .03), (.16, .24), (.145, .24), (.13, .05), (0, .05)], mat(.88, .3, .5)); lathe([(0, .20), (.147, .20)], mat(.10, .2), 0); tube([(.15, 0, .20), (.25, 0, .19), (.25, 0, .07), (.15, 0, .06)], .02, mat(.88, .3), 1); [tube([(x, 0, .30), (x+.03, 0, .36), (x-.02, 0, .42), (x+.02, 0, .49)], .010, mat(.05), 0) for x in (-.05, .05)]
def right(k):
    if k == 'none': return
    with at(px(414, .3), .3, 0):
        if k == 'tea':
            lathe([(.03, .10), (.028, .70), (.10, .74), (.46, .75), (.48, .77), (.47, .79), (0, .79)], mat(.72, .35, .5)); [tube([(0, 0, .22), (.16*math.sin(a), -.16*math.cos(a), .20), (.28*math.sin(a), -.28*math.cos(a), .0)], .025, mat(.12, .4), 1) for a in (.5, 2.6, 4.7)]
            with at(-.16, .02, .79):
                lathe([(0, 0), (.12, 0), (.18, .08), (.19, .15), (.14, .24), (.08, .27), (0, .28)], mat(.30, .2, .8)); ball(0, 0, .30, .028, mat(.05)); tube([(.16, 0, .10), (.26, 0, .14), (.31, 0, .25)], .035, mat(.30, .2, .8), 1, taper=[1.2, .8, .6]); tube([(-.15, 0, .20), (-.27, 0, .22), (-.28, 0, .10), (-.17, 0, .07)], .017, mat(.05), 1)
            with at(.24, -.12, .79): lathe([(0, .01), (.13, .01), (.14, .025), (0, .03)], mat(.88, .3)); lathe([(0, .03), (.05, .03), (.095, .13), (.085, .13), (0, .06)], mat(.9, .25, .5)); lathe([(0, .11), (.085, .11)], mat(.08), 0); [tube([(x, 0, .16), (x+.025, 0, .21), (x-.015, 0, .26), (x+.015, 0, .32)], .009, mat(.05), 0) for x in (-.03, .04)]
        elif k == 'globe':
            box(-.28, -.24, 0, .28, .24, .30, mat(.45, .5), .03); box(-.22, -.25, .10, .22, -.23, .20, mat(.75), .01, 0); lathe([(0, .30), (.16, .30), (.14, .34), (.03, .37), (.03, .46), (0, .46)], mat(.08, .3, .6))
            n = 256; yy, xx = np.mgrid[0:n//2, 0:n]; rng = np.random.default_rng(5); from scipy.ndimage import gaussian_filter; q = gaussian_filter(rng.standard_normal((n//2, n)), 11, mode='wrap'); a = np.where(q > q.std()*.35, .22, .86); a[::16, :] = np.minimum(a[::16, :], .5)
            grid(lambda u, v: (.33*math.sin(v*math.pi)*math.sin(u*2*math.pi), -.33*math.sin(v*math.pi)*math.cos(u*2*math.pi), .84-.33*math.cos(v*math.pi)), 48, 24, mat(.6, .2, .7, tex=tex(a, 'globe')), 1)
            tube([(.41*math.cos(t), 0, .84+.41*math.sin(t)) for t in np.linspace(-1.35, 1.75, 20)], .022, mat(.08, .25, .7), 1)
        elif k == 'gram':
            box(-.36, -.30, .04, .36, .30, .38, mat(.17, .4), .02); box(-.42, -.35, 0, .42, .35, .06, mat(.35, .4), .02); cyl((-.04, -.02, .38), (-.04, -.02, .42), .27, .27, mat(.03, .2, .8), 1); cyl((-.04, -.02, .42), (-.04, -.02, .424), .08, .08, mat(.7), 0)
            tube([(.28, .22, .40), (.30, .28, .75), (.18, .20, .95), (.0, .05, 1.02)], .035, mat(.30, .2, .8), 1)
            with at(-.04, 0, 1.03, 1, 0, -.75, .75): lathe([(.04, 0), (.07, .12), (.13, .24), (.25, .34), (.40, .39), (.41, .40), (.38, .39), (.24, .33), (.12, .22), (.05, .1), (0, .02)], mat(.27, .25, .8)); [tube([(r_*math.cos(a), r_*math.sin(a), h+.004) for r_, h in ((.08, .13), (.13, .23), (.25, .335), (.40, .395))], .007, mat(.1), 0) for a in np.linspace(0, 6.28, 9)[:-1]]
        elif k == 'stove':
            m = mat(.075, .45, .5); box(-.42, -.34, .18, .42, .34, 1.12, m, .05); box(-.48, -.40, 1.12, .48, .40, 1.20, mat(.05, .35, .5), .03); [cyl((x, y, 0), (x*.94, y*.94, .20), .035, .05, m, 1) for x in (-.36, .36) for y in (-.28, .28)]
            box(-.29, -.385, .34, .29, -.33, .92, mat(.14, .3, .6), .04); box(-.22, -.395, .41, .22, -.375, .85, mat(.95, emit=2.4), .03, 0); [cyl((x, -.40, .41), (x, -.40, .85), .012, .012, mat(.03), 0, 8) for x in (-.11, 0, .11)]
            for x, h, w in ((-.10, .26, .09), (.06, .34, .11), (.0, .20, .13)): slab([(x-w, .42), (x-w*.8, .42+h*.4), (x, .42+h), (x+w*.7, .42+h*.45), (x+w, .42)], -.402, -.396, mat(.35, emit=.2), 0, 0)
            ball(.25, -.40, .64, .03, mat(.8, .2), 0); cyl((.22, .10, 1.18), (.22, .10, 1.50), .11, .11, m, 1); ball(.22, .10, 1.50, .112, m, 0); cyl((.22, .10, 1.50), (1.2, .10, 1.50), .11, .11, m, 1)
        elif k == 'fish':
            box(-.30, -.26, 0, .30, .26, .42, mat(.45, .5), .03); box(-.24, -.27, .08, .24, -.255, .30, mat(.55), .01, 1); ball(0, -.28, .19, .022, mat(.05), 0)
            Z = .42; prof = [(0, 0), (.22, 0), (.36, .12), (.41, .30), (.36, .47), (.25, .56), (.27, .60)]; lathe([(r, Z+h) for r, h in prof], mat(.95, .05, 1, trans=1), 1); lathe([(r*.96, Z+.01+h) for r, h in prof[:5]]+[(0, Z+.48)], mat(.62, .2, .4), 0)
            with at(.02, -.40, Z+.27, 1, .15): ell(0, 0, 0, .11, .05, .07, mat(.10, .3, .6), 0, 0); slab([(.08, 0), (.19, .08), (.17, 0), (.19, -.08)], -.01, .01, mat(.10), .004, 0); ball(-.06, -.045, .015, .013, mat(1, emit=1.5), 0)
            for x, h in ((-.18, .30), (-.21, .38), (-.16, .43)): ball(x, -.36, Z+h, .02, mat(.98, emit=.5), 0)
SEATS = ['books', 'cushion', 'cup', 'pumpkin', 'toad']
def seat(k):
    T = SEAT+.02
    if k == 'books':
        z = 0
        for w, g, d, r in ((1.76, .10, .0, .03), (1.60, .72, .03, -.05), (1.68, .36, -.02, .02)):
            h = T/3
            with at(d, .05, z, 1, r):
                c = mat(g, .5); box(-w/2, -.36, 0, w/2, .60, .028, c, .01); box(-w/2, -.36, h-.03, w/2, .60, h, c, .01); box(-w/2-.01, -.36, 0, -w/2+.05, .60, h, c, .02); box(-w/2+.03, -.33, .02, w/2-.03, .57, h-.02, mat(.88, .9), 0, 0)
                for q in range(6): box(-w/2+.05, -.335, .042+q*(h-.08)/5.5, w/2-.035, -.329, .048+q*(h-.08)/5.5, mat(.35), 0, 0)
            z += h
    elif k == 'cushion':
        n = 256; yy, xx = np.mgrid[0:n, 0:n]; a = np.where(((xx//32)+(yy//32)) % 2 == 0, .62, .40); m = mat(.5, .85, tex=tex(a, 'cush'))
        def f(s): return lambda u, v: ((u*2-1)*.98*(1-.10*(v*2-1)**2), .05+(v*2-1)*.72*(1-.10*(u*2-1)**2), T*.5+s*T*.52*((1-(u*2-1)**4)*(1-(v*2-1)**4))**.5*(1-.25*math.exp(-((u-.5)**2+(v-.5)**2)*40)))
        grid(f(1), 40, 40, m); grid(f(-1), 40, 40, m)
        for x in (-1, 1):
            for y in (-1, 1): cyl((x*.90, .05+y*.66, T*.5), (x*1.04, .05+y*.78, .06), .03, .07, mat(.12, .8), 1)
    elif k == 'cup':
        lathe([(0, .02), (.60, .03), (.92, .09), (.95, .11), (.60, .07), (0, .06)], mat(.88, .25, .6)); lathe([(0, .07), (.28, .07), (.30, .10), (.55, .24), (.70, .48), (.74, T), (.70, T), (.66, .46), (0, .30)], mat(.90, .22, .7)); lathe([(0, T-.05), (.70, T-.05)], mat(.13, .15, .8), 0)
        tube([(.70, 0, T-.08), (.98, 0, T-.06), (1.0, 0, .30), (.60, 0, .22)], .05, mat(.90, .22, .7), 1)
        for i in range(-3, 4): a = i*.42; r = .665; heart(0, 0, 0, .055, mat(.05), 0, .15); GROUP[-1].matrix_world = XF[-1] @ Matrix.Translation((r*math.sin(a), -r*math.cos(a), .42)) @ Matrix.Rotation(a, 4, 'Z')
    elif k == 'pumpkin':
        n = 11; m = mat(.42, .4, .4)
        for i in range(n): a = i*2*math.pi/n; ell(.36*math.sin(a), .05-.33*math.cos(a), T*.5, .42, .40, T*.52, m, 0, 1)
        for s in (-1, 1): slab([(s*.44, .28), (s*.18, .28), (s*.30, .46)], -.80, -.60, mat(.004), .0, 0)
        slab([(-.46, .20), (-.30, .10), (0, .06), (.30, .10), (.46, .20), (.20, .15), (.10, .19), (0, .14), (-.10, .19), (-.20, .15)], -.80, -.60, mat(.004), 0, 0)
    elif k == 'toad':
        lathe([(0, 0), (.36, 0), (.34, .08), (.27, .22), (.27, .40), (0, .42)], mat(.85, .6)); lathe([(.27, .20), (.40, .15), (.42, .17), (.27, .26)], mat(.75, .7), 1)
        cap = lambda r: T-.34*(r/.98)**2.6; lathe([(.25, .26), (.80, .24), (.95, .27), (.98, .32)]+[(r, cap(r)) for r in (.95, .88, .78, .66, .5, .3, 0)], mat(.12, .3, .6))
        for a, r, q in ((-.9, .72, .12), (-.25, .82, .10), (.4, .74, .13), (1.05, .78, .10), (0, .45, .08), (-1.9, .6, .1), (2, .6, .1), (.75, .42, .09), (-.6, .42, .07)): ell(r*math.sin(a), -r*math.cos(a), cap(r)+.0, q, q, .035, mat(.9, .5), 0, 0)
        for s in (-1, 1): ell(s*.08, -.275, .14, .02, .012, .03, mat(.02), 0, 0)
        tube([(-.05, -.29, .08), (0, -.295, .06), (.05, -.29, .08)], .01, mat(.02), 0)


# ------------------------------------------------------------------ the bed, seen from its foot
BED = dict(w=480, h=470, hor=-104, eye=5.6)
def quilt_picture():
    """what is sewn on it: patches, hearts, stars, knots, seams and stitches; and how far each patch is stuffed"""
    from PIL import ImageDraw
    from scipy.ndimage import gaussian_filter
    n, NX, NY = 160, 8, 4; im = Image.new('L', (NX*n, NY*n), 255); d = ImageDraw.Draw(im); bu = Image.new('L', im.size, 255); q = ImageDraw.Draw(bu)
    for i in range(NX):
        for j in range(NY):
            k = (i*3+j*2) % 4; x, y = i*n, j*n; g = (240, 120, 215, 62)[k]; d.rectangle((x, y, x+n, y+n), g); c = 10 if g > 100 else 235; m = (i+j*2) % 4; X, Y = x+n/2, y+n/2
            if m == 0: d.polygon([(X+44*math.sin(a)**3, Y-2.8*(13*math.cos(a)-5*math.cos(2*a)-2*math.cos(3*a)-math.cos(4*a))) for a in np.linspace(0, 6.28, 40)], c)
            elif m == 1: d.polygon([(X+math.sin(t*math.pi/5)*(50 if t % 2 == 0 else 21), Y-math.cos(t*math.pi/5)*(50 if t % 2 == 0 else 21)) for t in range(10)], c)
            elif m == 2:
                for t in (-38, 0, 38): d.ellipse((X+t-12, Y-12, X+t+12, Y+12), c)
            for t in range(16, n-16, 26):
                for a in ((t, 13, t+14, 13), (t, n-13, t+14, n-13), (13, t, 13, t+14), (n-13, t, n-13, t+14)): d.line([x+v if z % 2 == 0 else y+v for z, v in enumerate(a)], c, 4)
    for i in range(NX+1): d.line((i*n, 0, i*n, NY*n), 15, 5); q.line((i*n, 0, i*n, NY*n), 0, 16)
    for j in range(NY+1): d.line((0, j*n, NX*n, j*n), 15, 5); q.line((0, j*n, NX*n, j*n), 0, 16)
    b = gaussian_filter(np.asarray(bu).astype(float), 13); return tex(np.asarray(im)/255, 'quilt'), tex((b-b.min())/(b.max()-b.min()), 'quiltb')
MAT_TOP = 1.05
def drape():
    """how the quilt lies: over the mattress and somebody asleep, round the edges of the bed and down its sides in folds"""
    NU, NV = 144, 84; hx, y0, r = 1.74, .50, .13; V = np.zeros((NV+1, NU+1, 3)); ss = lambda t: (lambda q: q*q*(3-2*q))(min(1, max(0, t)))
    for j in range(NV+1):
        for i in range(NU+1):
            u, v = i/NU, j/NV; x, y = (u-.5)*5.20, -.30+2.66*v; sg = 1 if x >= 0 else -1
            X, Y = min(abs(x), hx), max(y, y0); ox, oy = abs(x)-X, Y-y; d = math.hypot(ox, oy); w = .72-.10*(Y-y0)/1.9
            z = MAT_TOP+.05+.34*math.exp(-(X/w)**4)*ss((Y-.42)/.45)*(1-.75*ss((Y-1.55)/.7))+.16*math.exp(-((X-.27)/.17)**2-((Y-.86)/.20)**2)-.03*math.exp(-((X-.95)/.2)**2)
            z += .012*math.sin(x*7+Y*5)*math.sin(Y*6-x*2)                                                       # small creases
            puff = .052*(abs(math.sin(math.pi*8*u)*math.sin(math.pi*4*v)))**.45
            if d > 0:
                nx, ny = ox/d, -oy/d; t = math.atan2(oy, ox); s = sg*(X+(math.pi/2-t)*.34*(ox > 0)+(Y-y0)*(ox > 0)); k = ss((d-.10)/.75)
                out = r*math.sin(min(d/r, math.pi/2))+.10*k+k*(.12*math.sin(s*7.5+.6)+.045*math.sin(s*13+1.7)); down = r*(1-math.cos(min(d/r, math.pi/2)))+max(0, d-r*math.pi/2)*.985; q = min(1, d/r)
                V[j, i] = sg*(X+nx*(out+puff*q)), Y+ny*(out+puff*q), z-down+puff*(1-q)
            else: V[j, i] = x, y, z+puff
    return V
def bed_fixed():
    """what is the same for everybody: wall, floor, frame, mattress, pillow, quilt and sheet"""
    box(-9, 4.6, -1, 9, 4.7, 12, mat(.0, 1, 0), 0, 0)
    for i in range(-16, 17): box(i*.5-.245, -4, -.1, i*.5+.245, 4.6, 0, mat((.10, .13, .08)[i % 3], .4), .01, 0)
    for x, y, r in ((-2.9, 4.4, .05), (2.75, 4.4, .06), (-2.6, 3.1, .04), (2.95, 2.4, .05)):
        with at(x, 4.5, y): star(0, 0, 0, r*1.9, mat(1, emit=3), 4, .32, line=0)
    m = mat(.42, .4, .4); arch = lambda w, h0, h1: [(-w, 0), (w, 0), (w, h0)]+[(w*math.cos(t), h0+(h1-h0)*math.sin(t)) for t in np.linspace(0, math.pi, 30)[1:-1]]+[(-w, h0)]
    slab(arch(2.02, 2.75, 3.72), 4.08, 4.24, m, .05); slab(arch(1.76, 2.62, 3.44), 4.02, 4.12, mat(.70, .5), .03, 1)
    for i in range(-4, 5): x = i*.37; t = 2.62+.82*math.sqrt(max(0, 1-(x/1.76)**2)); box(x-.012, 3.985, .9, x+.012, 4.03, t-.06, mat(.05), 0, 0)
    ell(0, 4.02, 3.66, .32, .12, .20, mat(.8, .3), 0, 1); heart(0, 3.90, 3.66, .10, mat(.03), 0, .2)
    for x, y, h in ((-2.12, 4.12, 2.62), (2.12, 4.12, 2.62)):
        lathe([(.12, 0), (.13, h*.35), (.10, h*.42), (.13, h*.5), (.12, h-.10), (.16, h-.06), (.16, h-.01), (.08, h+.02), (0, h+.02)], m, 1, cx=x, cy=y); ball(x, y, h+.16, .17, mat(.66, .25, .6), 1)
    box(-1.80, .42, .25, 1.80, 4, MAT_TOP, mat(.85, .8), .14, 1); box(-1.84, .40, .10, 1.84, 4, .30, mat(.3, .4), .04, 1)
    def pil(u, v): a, b = u*2-1, v*2-1; k = ((1-abs(a)**2.6)*(1-abs(b)**2.6))**.55; dent = .30*math.exp(-(a/.42)**2-((b+.1)/.6)**2); return a*1.62*(1+.06*abs(b)**3), b*.80*(1+.05*abs(a)**3), k, dent
    def up(u, v): x, y, k, d = pil(u, v); return x, y, .42*k-d*k+.012*math.sin(u*38)*k*(1-k)*3
    def dn(u, v): x, y, k, d = pil(u, v); return x, y, -.30*k
    with at(0, 3.38, MAT_TOP+.50, 1, 0, 0, .62): grid(up, 50, 30, mat(.92, .85), 1); grid(dn, 30, 20, mat(.92, .85), 1)
    a, b = quilt_picture(); V = drape(); NV, NU = V.shape[0]-1, V.shape[1]-1; ix = lambda u, v: tuple(V[int(round(v*NV)), int(round(u*NU))]); o = grid(ix, NU, NV, mat(.5, .85, .1, tex=a, bump=b), 1); q = o.modifiers.new('sb', 'SUBSURF'); q.levels = q.render_levels = 1; q = o.modifiers.new('so', 'SOLIDIFY'); q.thickness = .07; q.offset = 1
    e = V[-1]; e1 = V[-6]; from scipy.ndimage import gaussian_filter1d as g1                          # the linen: comes out from under the quilt and folds back over its edge
    E, E1 = g1(e, 1.5, axis=0), g1(e1, 1.5, axis=0)
    def lin(u, v):
        i = u*NU; j = int(min(NU-1, i)); f = i-j; p = Vector(E[j]*(1-f)+E[j+1]*f); q = Vector(E1[j]*(1-f)+E1[j+1]*f); back = (q-p); back.normalize(); t_ = Vector(E[min(NU, j+1)]-E[max(0, j)]); t_.normalize(); nn = t_.cross(-back); nn.normalize(); nn = nn if nn.z > -.2 else -nn
        r = .085; w = .50+.03*math.sin(u*31)
        if v < .35: a = v/.35*math.pi; return p-back*(r*math.sin(a))+nn*(r*(1-math.cos(a)))
        s_ = (v-.35)/.65; return p+back*(s_*w)+nn*(2*r+.018*math.sin(u*46+s_*2)*s_+.02)
    grid(lin, 176, 20, mat(.93, .85), 1, .025)
def nightcap(kind, st):
    R = R_OF[st]; z = headz(R)-(R*.12 if kind == 'ink' else 0)
    with at(0, 0, z+R*.66, R/.5, 0, 0, .16):
        m = mat(.20, .8); tube([(0, 0, -.05), (0, .04, .25), (.12, .02, .42), (.36, -.04, .36), (.54, -.12, .12), (.58, -.16, -.08)], .40, m, 1, taper=[1.03, .86, .58, .32, .16, .10])
        for i in range(24): a = i*2*math.pi/24; ball(.43*math.cos(a), .43*math.sin(a), -.02, .085, mat(.93, .95), 0)
        lathe([(.41, -.09), (.48, -.06), (.50, -.02), (.48, .03), (.40, .06)], mat(.93, .95), 1); ball(.59, -.19, -.18, .12, mat(.95, .95), 1)
def sleeper(kind, st, what):
    if what == 'bed':
        R = R_OF[st]; k = (.88+.03*st)/R; hz = 2.20
        with at(0, 2.86, hz, k, 0, 0, -.20):
            with at(0, 0, -headz(R)): KIND[kind](st, 'nap'); nightcap(kind, st)
    elif what == 'egg':
        with at(0, 2.75, MAT_TOP-.35, 1.75, 0, 0, -.12): egg(kind, 0, 0)
    else:
        with at(0, 2.72, MAT_TOP-.25, 1.36, 0, 0, -.16):
            with at(0, 0, -SEAT): hiding(kind)
def bed_light(): world(.16); lamp(4.2, -4.5, 9.5, 2.0, 1150, (0, 1.6, 1)); lamp(-5, -5, 6, 4, 130, (0, 2, 1))


# ------------------------------------------------------------------ the sky over the bed: the dream is a real cloud
def sky(winter):
    f = lambda x, y: ((x-240)/100, (165-y)/100)
    box(-6, 3, -6, 6, 3.1, 6, mat(0, 1, 0), 0, 0)
    mb = bpy.data.metaballs.new('cloud'); mb.resolution = .05; mb.render_resolution = .035; mb.threshold = .85
    def blob(x, y, r, dy=0, sq=1): X, Z = f(x, y); e = mb.elements.new(); e.co = (X, dy, Z); e.radius = r/100*1.62
    for x, y, r in ((96, 152, 54), (150, 122, 52), (222, 110, 58), (300, 116, 56), (366, 146, 56), (330, 192, 50), (250, 202, 52), (168, 202, 52), (110, 188, 44)): blob(x, y, r)
    for x in range(140, 341, 50): blob(x, 158, 50, .10)
    add(mb, mat(.95, .9, .05, emit=.22), True, 1)
    for x, y, r in ((196, 272, 15), (214, 299, 10), (226, 319, 6)): X, Z = f(x, y); ball(X, 0, Z, r/100, mat(.95, .9, .05))
    X, Z = f(408, 58); ball(X, 1.2, Z, .31, mat(1, emit=2.2), 0); ball(X-.15, .8, Z+.09, .28, mat(0, 1, 0), 0)
    import random; g = random.Random(7)
    for _ in range(46):
        x, y = g.randrange(480), g.randrange(330)
        if abs(x-240) < 205 and 78 < y < 262 or math.hypot(x-408, y-58) < 45: continue
        X, Z = f(x, y); ball(X, 2, Z, .026, mat(1, emit=3), 0) if winter else star(X, 2, Z, g.choice((.045, .055, .075)), mat(1, emit=3), 4, .32, line=0)
