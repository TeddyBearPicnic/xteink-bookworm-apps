"""Puts the pictures of cels.py on the first pages and the empty pages of the small apps:  python look/heroes.py"""
import base64, io, json, os
import numpy as np
from cels import HERE, SC, draw, empties
# which picture belongs to which lines of an app: [app, key]; run an app with __HERO_LOG set to see the keys of its first page
KEYS = json.load(open(f'{HERE}/keys.json')); out, total = {}, 0
for name, (app, key) in KEYS.items():
    im = draw(name); a = np.asarray(im.convert('L')) < 128; ys, xs = np.where(a.any(1))[0], np.where(a.any(0))[0]; x0, x1, y0, y1 = xs[0]//2*2, xs[-1]+1, ys[0]//2*2, ys[-1]+1
    f = io.BytesIO(); im.crop((x0, y0, x1, y1)).save(f, 'PNG', compress_level=9); total += len(f.getvalue()); out.setdefault(app, {})[str(key)] = [base64.b64encode(f.getvalue()).decode(), int(x0), int(y0+SC[name][1])]
json.dump(out, open(f'{HERE}/heroes.json', 'w'), indent=0, sort_keys=True); empties(f'{HERE}/pics'); print(len(KEYS), 'pictures', total//1024, 'KB')
