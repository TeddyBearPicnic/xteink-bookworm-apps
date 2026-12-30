"""Puts the three-dimensional pictures (scenes3d.py) on the first pages and the empty pages of the small apps.
   python look/build.py --plain && python look/heroes3d.py render [names]   renders to /tmp/sc (some minutes)
   python look/heroes3d.py                                                  writes heroes.json and pics/*.png"""
import base64, io, json, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from scenes3d import SC, finish, render, empties
# which picture belongs to which lines; `keys` prints them for an app whose first page has changed
KEYS = json.load(open(f'{HERE}/keys.json')); OUT = '/tmp/sc'
if sys.argv[1:2] == ['render']:
    os.makedirs(OUT, exist_ok=True)
    for n in sys.argv[2:] or SC: render(n).save(f'{OUT}/{n}.png'); print(n, flush=True)
    if not sys.argv[2:]: empties(f'{HERE}/pics')
    raise SystemExit
out = {}; total = 0
for name, (app, key) in KEYS.items():
    z = np.load(f'{OUT}/{name}.npz'); im = finish(z['l'].astype(float), z['e'].astype(float), name); a = np.asarray(im.convert('L')) < 128
    ys, xs = np.where(a.sum(1) > 0)[0], np.where(a.sum(0) > 0)[0]; x0, x1, y0, y1 = xs[0]//2*2, xs[-1]+1, ys[0]//2*2, ys[-1]+1
    f = io.BytesIO(); im.convert('1').crop((x0, y0, x1, y1)).save(f, 'PNG', compress_level=9); total += len(f.getvalue())
    out.setdefault(app, {})[str(key)] = [base64.b64encode(f.getvalue()).decode(), int(x0), int(y0+SC[name][4])]
json.dump(out, open(f'{HERE}/heroes.json', 'w'), indent=0, sort_keys=True); print(len(KEYS), 'pictures', total//1024, 'KB')
