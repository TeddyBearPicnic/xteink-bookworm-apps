"""Light and shadow for the first pages: runs each small app, takes the lines of the picture on its first page, paints
them again with shaded sides and a soft shadow (the tools of Bookworm's room), and writes heroes.json, which build.py
puts in the app. A picture is known by its lines, so an app that draws something else simply shows its own lines.
   python look/build.py --plain && python look/heroes.py [apps ...] [--sheet picture.png]"""
import base64, io, json, os, sys, tempfile, shutil
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
for p in ('tools/story', 'tools/gamekit', 'src/bookworm/art'): sys.path.insert(0, f'{ROOT}/{p}')
from art import P, put, dots, soft, shift, C
from scipy import ndimage
from uitest import App
import storytest
SKIP = {'housemanual', 'guestbook', 'lettering', 'phrasebook', 'knotbook', 'wordmagnets', 'sketchprompts', 'lightstudy', 'foldit', 'patterntile', 'nightradio', 'songbook', 'perspective'}
STEPS = {'pantry': [['Fridge'], ['Cupboard']], 'nightlibrary': [['Knock']]}
W, H = 480, 800


def draw(p, calls, walls):
    c = p.c
    rings = {(q[1], q[2]) for q in calls if q[0] == 'circle' and not (isinstance(q[-1], dict) and q[-1].get('fill'))}
    for k, *a in calls:
        o = a[-1] if a and isinstance(a[-1], dict) else {}
        lw = o.get('line_width', 1); fill = (1.0 if o.get('color') == 0 else 0.0) if o.get('fill') else None
        if walls == 'white':
            if fill is not None or o.get('color') != 0: continue
        elif walls and fill == 1.0: pass
        elif walls and (fill is None and (lw < 3 or o.get('color') == 0) or k == 'circle' and a[2] < 7): continue
        w = 0 if fill is not None else lw; ink = 1.0 if o.get('color') == 0 else 0.0
        if k == 'rect':
            x, y, w_, h_ = a[:4]; r = o.get('radius') or (0 if o.get('fill') or not (w_ >= 34 and h_ >= 26 and w_ < 476) else int(min(12, h_/4)))
            i = 0 if fill is not None else lw/2
            c.new_path(); r = min(r, w_/2, h_/2)
            if r:
                x0, y0, x1, y1 = x+i, y+i, x+w_-i, y+h_-i
                for cx, cy, t in ((x1-r, y0+r, -.5), (x1-r, y1-r, 0), (x0+r, y1-r, .5), (x0+r, y0+r, 1)): c.arc(cx, cy, r, t*np.pi, (t+.5)*np.pi)
                c.close_path()
            else: c.rectangle(x+i, y+i, w_-2*i, h_-2*i)
        elif k == 'circle': c.new_path(); c.arc(a[0]+.5, a[1]+.5, max(.5, a[2]-(lw/2 if fill is None else 0)), 0, 7)
        elif k == 'line': c.new_path(); c.move_to(a[0]+.5, a[1]+.5); c.line_to(a[2]+.5, a[3]+.5)
        elif k in ('polyline', 'polygon'):
            t = a[0]; c.new_path(); c.move_to(t[0]+.5, t[1]+.5); [c.line_to(t[i]+.5, t[i+1]+.5) for i in range(2, len(t), 2)]
            if k == 'polygon': c.close_path()
        else: raise SystemExit('cannot paint ' + k)
        v = fill if fill is not None else ink; c.set_source_rgb(v, v, v)
        if fill == 1.0 and (walls or k == 'circle' and (a[0], a[1]) not in rings): c.set_operator(C.OPERATOR_CLEAR); c.fill(); c.set_operator(C.OPERATOR_OVER)      # a bite out of a moon
        elif fill is not None: c.fill()
        else: c.set_line_width(max(1, w)); c.stroke()


def paint(calls, lo, hi):
    top, h = lo-6, min(H-lo+6, hi-lo+26)
    def moved(c):
        k, *a = c; a = list(a)
        if k == 'line': a[1] -= top; a[3] -= top
        elif k in ('polyline', 'polygon'): a[0] = [v-top if i % 2 else v for i, v in enumerate(a[0])]
        else: a[1] -= top
        return [k, *a]
    calls = [moved(c) for c in calls]
    p = P(W, h, True); draw(p, calls, False); g, m = p.layer()
    q = P(W, h, True); draw(q, calls, True); wall = (lambda v: (v[0] < .2) & v[1])(q.layer())
    m = ndimage.binary_fill_holes(m); g = np.where(p.layer()[1], g, 1.0)
    s = np.zeros(g.shape); n = 11                                     # the side of each part that faces away from the light
    for k in range(1, n): s += shift(wall, -k, -k) * (n-k)
    s = np.clip(s/(n*2.3), 0, 1)
    e = 1-soft(m & shift(m, -9, -8), 5)
    t = np.where(g > .2, np.maximum(.38, g - .42*s - .26*np.clip(e*1.5-.15, 0, 1)), g)
    cast = soft(shift(m, 9, 9), 4)
    out = np.where(m, t, 1-.46*cast)
    q = P(W, h, True); draw(q, calls, 'white'); out = np.where(q.layer()[1] & (g > .2), 1, out)
    ys, xs = np.where(out < .97); x0, x1 = xs.min()//2*2, min(W, xs.max()+2); y0, y1 = ys.min()//2*2, ys.max()+2
    return dots(out).crop((x0, y0, x1, y1)), int(x0), int(y0+top-lo)


def lua(v):
    if hasattr(v, 'items'):
        ks = list(v.keys())
        return [lua(v[i+1]) for i in range(len(ks))] if ks and all(isinstance(k, int) for k in ks) else {str(k): lua(x) for k, x in v.items() if k != 'font'}
    return v


if __name__ == '__main__':
    args = [a for a in sys.argv[1:]]; sheet = None
    if '--sheet' in args: i = args.index('--sheet'); sheet = args[i+1]; del args[i:i+2]
    out = json.load(open(f'{HERE}/heroes.json')) if args and os.path.exists(f'{HERE}/heroes.json') else {}
    t = tempfile.mkdtemp(); ims = []
    for a in args or sorted(json.load(open(f'{HERE}/help.json'))):
        if a in SKIP: continue
        d = f'{t}/{a}'; shutil.copytree(f'{ROOT}/src/{a}', d); shutil.copytree(f'{ROOT}/build/{a}', d, dirs_exist_ok=True); open(f'{d}/bundle.py', 'w').write('pass\n')
        got = {}
        def log(key, lo, hi, rec):
            if int(key) in got: return
            c = [[lua(r[i]) for i in range(1, int(r['n'])+1)] for r in rec.values() if not r['ui']]
            got[int(key)] = (c, int(lo), int(hi))
        story = "'story'" in open(f'{ROOT}/src/{a}/bundle.py').read()
        b = lambda g: g.L.globals().__setitem__('__HERO_LOG', log)
        g = storytest.story(d, before=b) if story else App(d, before=b)
        g.draw()
        for step in STEPS.get(a, []):
            for s in step: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
            g.draw()
        out[a] = {}
        for key, (c, lo, hi) in got.items():
            im, x, dy = paint(c, lo, hi); f = io.BytesIO(); im.save(f, 'PNG', compress_level=9)
            out[a][str(key)] = [base64.b64encode(f.getvalue()).decode(), x, dy]; ims.append((a, im)); print(a, key, len(c), 'lines', im.size, len(f.getvalue()), 'B')
    json.dump(out, open(f'{HERE}/heroes.json', 'w'), indent=0, sort_keys=True); shutil.rmtree(t)
    if sheet:
        from PIL import Image
        S = Image.new('L', (5*490, (len(ims)+4)//5*400), 200)
        for i, (_, im) in enumerate(ims): S.paste(im.convert('L').crop((0, 0, 480, 390)), (i%5*490, i//5*400))
        S.save(sheet)
