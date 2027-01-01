"""Put the shared look on every app and make the packages.

    python look/build.py [app ...] [--xtpack PATH]

Each app in src/ is bundled as upstream does it, look.lua is added to its index.lua, and the result goes
to build/<app>. With --xtpack (the xtpack.py of github.com/omer-faruq-xteink/touch-licorice-apps) each one
is also packed to packages/<app>.xtapp.   --plain leaves labels as the apps write them (the tests need it).
"""
import argparse, base64, io, json, os, shutil, subprocess, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
# app: (title whose place gets the icon, version, [[start of a text, picture, y], ...])
APPS = {
    'anki': ('Anki', '1.7.7', [['Done for now!', 'cards', 430]]),
    'inkhome': (None, '1.5.1', []),
    'tbr': (None, '1.4.6', [['No books on the wishlist', 'tbr', 330], ['Nothing planned yet', 'tbr', 330], ['No finished books', 'tbr', 330]]),
    'hlreview': ('Highlight Review', '1.5.7', [['No highlights yet', 'quote', 520], ['All done for today', 'quote', 420], ['Today: ', 'quote', 100]]),
    'dict': ('Dictionary', '1.5.6', [['No words yet', 'look', 330], ['Nothing to review now', 'look', 330], ['Tap the box and type', 'look', 330]]),
    'wikipedia': ('Wikipedia', '2.3.6', [['Nothing read yet', 'globe', 330], ['Nothing found', 'globe', 330], ['Nothing saved yet', 'globe', 330], ['Offline', 'globe', 494]]),
    'notes': (None, '1.5.5', []),
    'notebook': ('Notebook', '1.5.6', [['No notes', 'write', 330]]),
    'calendar': (None, '1.8.7', [['No events in these', 'cal', 300]]),
    'timekeeper': ('Timekeeper', '1.4.6', [['Tap Start', 'time', 420]]),
    'litclock': (None, '1.3.5', []),
    'wordclock': (None, '1.3.5', []),
    'mylibrary': (None, '2.8.3', [['Nothing here', 'look', 330]]),
    'bookworm': (None, '2.6.5', []),
    'comicmaker': (None, '1.4.6', []),
    'sketchprompts': (None, '1.2.5', []),
    'patternreader': (None, '1.3.6', []),
    'songbook': (None, '1.2.5', []),
    'phrasebook': (None, '1.2.5', []),
    'plantdiary': (None, '1.3.6', []),
    'pantry': (None, '1.3.6', []),
    'guestbook': (None, '1.3.5', []),
    'housemanual': (None, '1.2.5', []),
    'letterdesk': (None, '1.3.6', []),
    'buddyread': (None, '1.3.6', []),
    'whoswho': (None, '1.3.6', []),
    'lendinglibrary': (None, '1.3.6', []),
    'bookplate': (None, '1.4.6', []),
    'bookclub': (None, '1.3.6', []),
    'patterntile': (None, '1.3.5', []),
    'flipbook': (None, '1.4.6', []),
    'foldit': (None, '1.2.5', []),
    'lettering': (None, '1.3.5', []),
    'mandala': (None, '1.4.6', []),
    'fieldnotes': (None, '1.4.6', []),
    'worrybox': (None, '1.3.6', []),
    'knotbook': (None, '1.2.5', []),
    'storymap': (None, '1.4.6', []),
    'readaloud': (None, '1.3.6', []),
    'littlelibraries': (None, '1.3.6', []),
    'translationbench': (None, '1.3.6', []),
    'blockprint': (None, '1.4.6', []),
    'lightstudy': (None, '1.3.5', []),
    'perspective': (None, '1.3.5', []),
    'stitchchart': (None, '1.3.6', []),
    'quiltplanner': (None, '1.3.6', []),
    'wordmagnets': (None, '1.2.5', []),
    'sourdough': (None, '1.3.6', []),
    'teacupboard': (None, '1.3.6', []),
    'mendingbasket': (None, '1.4.6', []),
    'dreamlog': (None, '1.3.6', []),
    'museumnotes': (None, '1.4.6', []),
    'cloudspotter': (None, '1.3.6', []),
    'casefiles': (None, '1.2.6', []),
    'draculadays': (None, '1.2.6', []),
    'frankpost': (None, '1.2.6', []),
    'whichdoor': (None, '1.2.6', []),
    'nightlibrary': (None, '1.2.6', []),
    'bookoracle': (None, '1.2.6', []),
    'marginghost': (None, '1.2.6', []),
    'inheritance': (None, '1.2.6', []),
    'missingperson': (None, '1.2.6', []),
    'correspondence': (None, '1.2.6', []),
    'nightradio': (None, '1.1.5', []),
    'expeditionlog': (None, '1.2.6', []),
    'penpal': (None, '1.2.6', []),
    'bottle': (None, '1.2.6', []),
    'storytime': (None, '1.0.2', []),
    'timecapsule': (None, '1.2.6', []),
}


def lua(v):
    if isinstance(v, str): return json.dumps(v, ensure_ascii=False)
    if isinstance(v, list): return '{ ' + ', '.join(lua(x) for x in v) + ' }'
    return str(v)


def b64(im):
    b = io.BytesIO(); im.save(b, 'PNG', compress_level=9); return base64.b64encode(b.getvalue()).decode()


def picture(name): return base64.b64encode(open(f'{HERE}/pics/{name}.png', 'rb').read()).decode()
def icon(app): return b64(Image.open(f'{HERE}/small/{app}-40.png').convert('1'))


HELP = json.load(open(f'{HERE}/help.json', encoding='utf-8'))
HEROES = json.load(open(f'{HERE}/heroes.json')) if os.path.exists(f'{HERE}/heroes.json') else {}


def small(a): return os.path.exists(f'{ROOT}/src/{a}/bundle.py') and "'ui'" in open(f'{ROOT}/src/{a}/bundle.py').read()


def build(a, plain=False):
    src, out = f'{ROOT}/src/{a}', f'{ROOT}/build/{a}'
    if os.path.exists(f'{src}/bundle.py'): subprocess.run([sys.executable, f'{src}/bundle.py'], check=True, stdout=subprocess.DEVNULL)
    shutil.rmtree(out, ignore_errors=True); os.makedirs(out)
    for f in sorted(os.listdir(src)):
        if f in ('index.lua', 'lockscreen.lua', 'icon.png') or f.endswith('.json') or f.upper().startswith('LICENSE'): shutil.copy(f'{src}/{f}', out)
        elif f in ('data', 'lib') and os.path.isdir(f'{src}/{f}'): shutil.copytree(f'{src}/{f}', f'{out}/{f}')
    title, version, empty = APPS[a]
    m = json.load(open(f'{out}/manifest.json', encoding='utf-8')); m['version'] = version
    if small(a) and not plain: title = m['display_name']
    json.dump(m, open(f'{out}/manifest.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
    pics = {e[1]: picture(e[1]) for e in empty}
    if title: pics['icon'] = icon(os.path.basename(src))
    cfg = ('{ ' + ('plain = true, ' if plain else '') + ('loose = true, ' if a == 'notes' else '') + ('live = true, ' if a in ('notes', 'wikipedia') else '') + ('own = true, ' if small(a) else '') + (f'title = {lua(title)}, ' if title else '')
           + (f'help = {lua(HELP[a])}, ' if a in HELP else '') + ('hero = { ' + ', '.join(f'[{k}] = {{ "{v[0]}", {v[1]}, {v[2]} }}' for k, v in HEROES[a].items()) + ' }, ' if a in HEROES and not plain else '')
           + 'empty = ' + lua(empty) + ', pics = { ' + ', '.join(f'{k} = {lua(v)}' for k, v in pics.items()) + ' } }')
    code = open(f'{out}/index.lua', encoding='utf-8').read().rstrip()
    look = open(f'{HERE}/look.lua', encoding='utf-8').read().replace('__SKIN__', cfg)
    open(f'{out}/index.lua', 'w', encoding='utf-8', newline='\n').write(code + '\n' + look)


if __name__ == '__main__':
    p = argparse.ArgumentParser(); p.add_argument('apps', nargs='*'); p.add_argument('--xtpack'); p.add_argument('--plain', action='store_true')
    o = p.parse_args()
    for a in o.apps or APPS:
        build(a, o.plain); print('built', a)
        if o.xtpack:
            os.makedirs(f'{ROOT}/packages', exist_ok=True)
            subprocess.run([sys.executable, o.xtpack, f'{ROOT}/build/{a}', '-o', f'{ROOT}/packages/{a}.xtapp'], check=True, stdout=subprocess.DEVNULL)
            print('packed', a)
