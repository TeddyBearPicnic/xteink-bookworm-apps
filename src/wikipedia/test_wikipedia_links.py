"""Links and pictures in the Wikipedia app, against a stand-in for the MediaWiki API:

  python -I apps/wikipedia/test_wikipedia_links.py [SHOTS_DIR]
"""
import io, json, os, sys, urllib.parse
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'gamekit'))
import render  # noqa: E402
from harness import Game  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402
render.font = lambda px, bold=False, c={}: c.setdefault(px, ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf', px))
SHOTS = sys.argv[1] if len(sys.argv) > 1 else None
u8 = lambda s: str(s).encode('latin-1', 'replace').decode('utf-8', 'replace')
if SHOTS: render.measure = lambda px, s: int(round(render.font(int(px)).getlength(u8(s))))

LIGHT = '''A '''.strip() + ''' lighthouse is a tower that shows a light to guide ships. Most stand on a headland or a reef, and a lens throws the beam far out to sea. The keeper's work was done by hand until the 20th century.

The Pharos of Alexandria, a wonder of the ancient world, was one of the tallest buildings on Earth for centuries.

== History ==
Fires on hilltops came first. Later they were raised on platforms, and in time the platform became a tower.

=== Lenses ===
In 1822 Augustin-Jean Fresnel made a lens of glass rings. It caught far more of the lamp's light than a mirror.

''' + '\n\n'.join('Many coasts were lit one after another, each light with a pattern of its own so that sailors could tell them apart on a dark night.' for _ in range(6)) + '''

== Keepers ==
A keeper lived beside the light, trimmed the wick and wound the clockwork. Grace Darling became famous for a rescue in 1838.

== See also ==
Lightvessel
'''
WIKI = '''{{Short description|Tower with a light}}
{{Infobox building
| name = Lighthouse
| image = Pharos.jpg
| caption = none
| nationality = [[Egypt|Egyptian]]
| first_lit = {{start date|280|3|14|df=y}}
| height = {{convert|100|m|ft|abbr=on}}<ref name="x">{{cite|title=A}}</ref>
| material = {{plainlist|
* [[Granite]]
* limestone
}}
| owner = {{flagicon|Egypt}} [[Ptolemy I Soter|Ptolemy I]]<br />Ptolemy II
| coordinates = {{coord|31|12|N}}
| map_caption = Map
| empty_one =
}}
A '''.replace('\n', '\n') + """'''lighthouse''' is a [[tower]] that shows a light to guide [[ship]]s.<ref>{{cite web|title=[[Nope]]}}</ref> Most stand on a [[headland]] or a [[reef]], and a [[Lens (optics)|lens]] throws the beam far out to sea. The [[Lighthouse keeper|keeper]]'s work was done by hand until the [[20th century]]. [[File:Flag of X.svg|20px]] [[Category:Towers]] [[fr:Phare]]

The [[Lighthouse of Alexandria|Pharos of Alexandria]], a [[Seven Wonders of the Ancient World|wonder of the ancient world]], was one of the tallest.

== History ==
[[File:Hill fire.jpg|thumb|upright=1.2|alt=A fire|A fire on a hill, lit for [[ship]]s at ''night'']]
Fires on hilltops came first.

=== Lenses ===
In 1822 [[Augustin-Jean Fresnel]] made a lens of glass rings.
<gallery>
File:Fresnel lens.png|A lens of glass rings
File:Tiny.png|Too small
</gallery>

== Keepers ==
[[Image:Grace_Darling.jpg|thumb|Grace "Darling" at sea]]
[[Grace Darling]] became famous. [[File:Sound.ogg|A foghorn]]
"""
KEEPER = 'A lighthouse keeper looks after the light of a lighthouse.\n\n== Work ==\nWicks were trimmed at dusk.\n'
WORDS = {'lens': '== English ==\n\n=== Etymology ===\nFrom Latin lens, a lentil.\n\n=== Noun ===\nlens (plural lenses)\n\nA piece of glass that bends light.\n1693, someone, a quotation\nThe part of the eye that focuses.\nSynonyms: crystalline lens\n\n=== Verb ===\nlens (third-person singular lenses)\n\nTo film.\n\n== Latin ==\n\n=== Noun ===\nlens f\n\na lentil\n'}
SIZE = {'Lighthouse photo.jpg': (330, 440, 1200), 'Hill fire.jpg': (330, 220, 900), 'Fresnel lens.png': (330, 330, 640), 'Tiny.png': (40, 40, 40), 'Grace Darling.jpg': (250, 300, 250)}
net = {'fail': False, 'cut': False, 'asked': [], 'pics_fail': False, 'hold': False}


def picture(w, h, name):
    im = Image.new('L', (w, h), 235); d = ImageDraw.Draw(im)
    for y in range(h): d.line((0, y, w, y), fill=250 - y * 120 // h)
    if 'fire' in name:
        d.polygon([(0, h), (w // 2, h // 2), (w, h)], fill=70); d.polygon([(w // 2 - 20, h // 2 + 6), (w // 2, h // 5), (w // 2 + 22, h // 2 + 6)], fill=255)
    elif 'lens' in name:
        for r in range(w // 2 - 10, 10, -26): d.ellipse((w // 2 - r, h // 2 - r, w // 2 + r, h // 2 + r), outline=20, width=6)
    else:
        d.polygon([(w * .36, h), (w * .43, h * .28), (w * .57, h * .28), (w * .64, h)], fill=255, outline=0)
        for k in range(3): d.polygon([(w * (.385 + .02 * k), h * (.85 - .2 * k)), (w * (.615 - .02 * k), h * (.85 - .2 * k)), (w * (.605 - .02 * k), h * (.76 - .2 * k)), (w * (.395 + .02 * k), h * (.76 - .2 * k))], fill=30)
        d.rectangle((w * .44, h * .18, w * .56, h * .28), fill=255, outline=0, width=3); d.pieslice((w * .42, h * .1, w * .58, h * .26), 180, 360, fill=20)
        d.polygon([(w * .56, h * .2), (w, h * .08), (w, h * .36), (w * .56, h * .26)], fill=255)
    b = io.BytesIO(); im.save(b, 'JPEG'); return b.getvalue()


def answer(url):
    net['asked'].append(url)
    if net['fail']: return 503, 'busy'
    u = urllib.parse.urlsplit(url); q = dict(urllib.parse.parse_qsl(u.query))
    if u.netloc == 'upload.wikimedia.org':
        name = urllib.parse.unquote(u.path.split('/')[-1]).split('px-', 1); w = int(name[0]); name = name[-1].replace('_', ' ')
        if net['pics_fail']: return 429, 'x' * 99
        sw, sh, ow = SIZE[name]
        return 200, picture(w, sh * w // sw, name).decode('latin-1')
    if 'wiktionary' in u.netloc:
        assert u.netloc == 'en.wiktionary.org'
        w = q['titles']; pg = {'title': w, 'missing': True} if w not in WORDS else {'title': w, 'extract': WORDS[w]}
        return 200, json.dumps({'query': {'pages': [pg]}}, ensure_ascii=False).encode().decode('latin-1')
    if q.get('list') == 'search': body = {'query': {'search': [{'title': 'Lighthouse', 'snippet': 'a tower'}]}}
    elif q['prop'] == 'imageinfo':
        assert q['iiurlwidth'] == '330' and len(q['titles'].split('|')) <= 24
        pages = []
        for t in q['titles'].split('|'):
            n = t[5:]; pg = {'title': 'File:' + n, 'missing': True, 'known': True}
            if n in SIZE:
                w, h, ow = SIZE[n]
                pg['imageinfo'] = [{'thumburl': f'https://upload.wikimedia.org/wikipedia/commons/thumb/a/ab/{urllib.parse.quote(n)}/{w}px-{urllib.parse.quote(n)}?utm=x', 'thumbwidth': w, 'thumbheight': h, 'width': ow, 'height': h}]
            pages.append(pg)
        body = {'query': {'pages': pages}}
    elif q['prop'] == 'links': body = {'query': {'pages': [{'title': 'Lighthouse', 'links': [{'ns': 0, 'title': 'Clockwork (mechanism)'}, {'ns': 0, 'title': 'Lightvessel'}]}]}}
    elif q['prop'] == 'revisions':
        raw = json.dumps({'query': {'pages': [{'title': q['titles'], 'revisions': [{'slots': {'main': {'contentmodel': 'wikitext', 'content': WIKI if q['titles'] == 'Lighthouse' else 'Of a [[Lighthouse|lighthouse]].'}}}]}]}}, ensure_ascii=False)
        return 200, raw[:raw.index('== Keepers')].encode().decode('latin-1') if net['cut'] else raw.encode().decode('latin-1')
    else:
        t = q['titles']; pg = {'title': t, 'extract': LIGHT if t == 'Lighthouse' else KEEPER}
        if t == 'Lighthouse': pg['pageimage'] = 'Lighthouse_photo.jpg'; pg['thumbnail'] = {'source': 'https://upload.wikimedia.org/wikipedia/commons/thumb/a/ab/Lighthouse_photo.jpg/330px-Lighthouse_photo.jpg', 'width': 330, 'height': 440}
        body = {'query': {'pages': [pg]}}
    return 200, json.dumps(body, ensure_ascii=False).encode().decode('latin-1')


g = None
def start():
    global g
    def before(g):
        render.before(g); L = g.L
        n = [0]
        def lua(v):
            if isinstance(v, dict): return L.table_from({k: lua(x) for k, x in v.items()})
            if isinstance(v, list): return L.table_from([lua(x) for x in v])
            return v.encode().decode('latin-1') if isinstance(v, str) else v
        def request(self, opts, fn):
            st, b = answer(str(opts['url']))
            r = L.table_from({'status': st, 'body': b})
            queue.append((fn, r))
            return L.table_from({'cancel': lambda self: None})
        L.globals().ctx.net = L.table_from({'request': request, 'keep_wifi': lambda self, ms: None})
        L.globals().ctx.json = L.table_from({'decode': lambda self, s: lua(json.loads(str(s).encode('latin-1').decode()))})
        L.globals().ctx.storage.remove = lambda self, n: L.globals().store.__setitem__(n, None)
        def dec(b, mw, mh):
            try: im = Image.open(io.BytesIO(b.encode('latin-1'))); im.load()
            except Exception: return None
            im.thumbnail((int(mw), int(mh))); n[0] += 1; render.image_for(f'i{n[0]}', im); return f'i{n[0]}', im.width, im.height
        L.globals().pydec = dec
        L.execute('''alive, most = 0, 0
          ctx.image = { decode = function(self, b, o) local k, w, h = pydec(b, o and o.max_w or 480, o and o.max_h or 800); if not k then return nil end
            alive = alive + 1; most = math.max(most, alive); assert(alive <= 8, 'nine pictures')
            return { key = k, width = w, height = h, release = function(s) assert(not s.gone, 'released twice'); s.gone = true; alive = alive - 1 end } end }''')
    g = Game(HERE, before_load=before, encoding='latin-1')
queue = []
start(); L = g.L
A = lambda: g.api
def go(k=99):
    while queue and k: fn, r = queue.pop(0); fn(L.globals().ctx, r); k -= 1
shot_n = [0]
def shot(name):
    g.no_err()
    if not SHOTS: return
    cs = render._calls(g)
    for c in cs:
        if c[0] == 'text': c[3] = u8(c[3])
    assert len(cs) < 900; render.paint(cs).save(f'{SHOTS}/{shot_n[0]:02d}-{name}.png'); shot_n[0] += 1
def bar(k): bw = (480 - 16 - 18) // 4; g.tap(8 + (k - 1) * (bw + 6) + bw // 2, 30)
texts = lambda: [u8(t) for t in g.texts()]
sc = lambda: str(A().screen())
D = lambda: A().rich.doc()
def pics(): return [(str(p.file), u8(p.cap), u8(p.sec)) for p in D().pics.values()]
def links(): return {u8(l.t): (int(l.x0), int(l.x1)) for ln in A().art().lines.values() if ln.lk for l in ln.lk.values()}
def spans(): return {u8(s.t): u8(str(A().art().text)[int(s.a) - 1:int(s.b)]) for s in A().x.spans.values()}
def find(title):
    """the page and the place of a link"""
    for p in range(int(A().art().pages) + 1):
        g.draw()
        y = 70; a = A().art(); i = int(a.starts[a.page]); e = int(a.starts[a.page + 1] or len(a.lines) + 1)
        for k in range(i, e):
            ln = a.lines[k]
            for l in (ln.lk.values() if ln.lk else []):
                if u8(l.t) == title: return 12 + (int(l.x0) + int(l.x1)) // 2, y + int(ln.h) // 2
            y += int(ln.h)
        bar(3); go()
    raise AssertionError(title)

g.draw(); assert 'Pictures: on' in texts(); shot('home')
def search():
    g.tap_label('Search'); L.eval('inputs[#inputs]')(L.globals().ctx, 'light'); go(); g.tap(100, 90)
search()
go(1)                                             # the text is there first, with its lead picture's place
assert sc() == 'article' and len(D().pics) == 1 and not spans(); shot('text-first')
go()
assert A().status() is None, A().status()
assert pics() == [('Lighthouse photo.jpg', '', ''), ('Hill fire.jpg', 'A fire on a hill, lit for ships at night', 'History'),
                  ('Fresnel lens.png', 'A lens of glass rings', 'Lenses'), ('Grace Darling.jpg', 'Grace "Darling" at sea', 'Keepers')], pics()
s = spans()
assert s['Ship'] == 'ships' and s['Lens (optics)'] == 'lens' and s['Lighthouse keeper'] == 'keeper' and s['Lighthouse of Alexandria'] == 'Pharos of Alexandria', s
assert s['Seven Wonders of the Ancient World'] == 'wonder of the ancient world' and s['Augustin-Jean Fresnel'] == 'Augustin-Jean Fresnel' and s['20th century'] == '20th century' and s['Grace Darling'] == 'Grace Darling', s
assert not any(k.startswith(('Category', 'Fr:', 'File')) for k in s) and 'Lighthouse' not in s, s
assert int(L.globals().alive) >= 1, ([(p.file, p.state, p.on, p.w, p.lead) for p in D().pics.values()], net['asked'], A().art().page, [(bool(l.pic), l.s) for l in A().art().lines.values()][:6]); shot('article')
facts = {str(f[1]): u8(f[2]) for f in A().rich.facts().values()}
assert facts == {'Nationality': 'Egyptian', 'First lit': '14 March 280', 'Height': '100 m', 'Material': 'Granite, limestone', 'Owner': 'Ptolemy I, Ptolemy II'}, facts
print('links and pictures found OK')

# page through: pictures come with their page and are let go after it
seen = 0
for _ in range(int(A().art().pages) - 1):
    bar(3); go(); g.draw(); seen = max(seen, int(L.globals().alive)); shot('page')
assert seen >= 1 and int(L.globals().most) <= 8
for _ in range(20): bar(2)
go(); assert int(A().art().page) == 1

# a tap on a link opens that article; Back comes back to the place
x, y = find('Lighthouse keeper'); pg = int(A().art().page)
g.tap(x, y); go()
assert str(A().art().title) == 'Lighthouse keeper' and 'titles=Lighthouse%20keeper' in ''.join(net['asked'][-3:]); shot('keeper')
assert spans() == {'Lighthouse': 'lighthouse'}, spans()
n = len(net['asked'])
g.key('back'); go()
assert str(A().art().title) == 'Lighthouse' and int(A().art().page) == pg and sc() == 'article' and spans()['Ship'] == 'ships'
assert not any('prop=' in u for u in net['asked'][n:]), 'coming back asks nothing of the API'
g.tap(*find('Lighthouse keeper')); go(); bar(1); go(); assert str(A().art().title) == 'Lighthouse'
print('following links OK')

# hold a word: its meaning; hold a link: save it for later
def hold(x, y): L.eval("function(x, y) for _, p in ipairs({'down', 'hold', 'up'}) do on_input(ctx, {type='pointer', phase=p, x=x, y=y, gesture=p == 'up' and 'long' or nil}) end end")(x, y)
while int(A().art().page) > 1: bar(2)
go(); hold(*find('Lens (optics)')); assert 'Looking it up…' in texts() and 'Link to Lens (optics)' in texts(); go(); t = texts()
assert 'noun: A piece of glass that bends light.' in t and 'The part of the eye that focuses.' in t and 'verb: To film.' in t and not any('1693' in x or 'lentil' in x or 'plural' in x for x in t), t; shot('meaning')
assert 'highlights.txt' not in g.store or not g.store['highlights.txt']
g.tap_label('Highlight'); assert 'highlights.txt' in g.store and '\tlens\t' in str(g.store['highlights.txt']).replace(',', ''), g.store['highlights.txt']
hold(*find('Reef')); go(); assert 'No meaning found for this word.' in texts(); g.tap(240, 200); assert 'Close' not in texts() and int(A().art().page) == 1
hold(*find('Lighthouse keeper')); g.tap_label('Save for later'); go(); assert str(A().art().title) == 'Lighthouse' and 'Saved for later: Lighthouse keeper' in texts() and 'Lighthouse keeper' in str(g.store['later.txt'])
assert spans()['Ship'] == 'ships' and len(D().pics) == 4
g.key('back') if sc() != 'article' else None
print('meaning and save for later OK')

# the facts page
g.tap_label('Quick facts'); t = texts(); assert sc() == 'facts' and 'Height' in t and '14 March 280' in t; shot('facts'); g.key('back'); assert sc() == 'article'
# the contents
bar(4); t = texts()
assert sc() == 'toc' and 'Quick facts' in t and 'Pictures (4)' in t and 'History' in t and 'Lenses' in t and 'Keepers' in t; shot('contents')
g.tap_label('Keepers'); go(); assert sc() == 'article' and 'Keepers' in texts(); shot('keepers')
bar(4); g.key('back'); assert sc() == 'article'
# the pictures, large
bar(4); g.tap_label('Pictures (4)'); go(); assert sc() == 'pic' and '1/4' in texts() and '/500px-Lighthouse' in net['asked'][-1], net['asked'][-1]; shot('big')
bar(3); go(); assert 'A fire on a hill, lit for ships at night' in ' '.join(texts()); shot('big2')
bar(3); bar(3); go(); g.draw(); assert '/250px-Grace' in net['asked'][-1], net['asked'][-1]     # never wider than the original
assert int(L.globals().alive) == 1
g.key('back'); go(); assert sc() == 'article'
# a tap on a picture in the text
while int(A().art().page) > 1: bar(2)
go(); g.draw(); a = A().art(); g.tap(240, 200); go(); assert sc() == 'pic', (sc(), a.page, a.title, [(p.file, p.state) for p in D().pics.values()], texts()[:12]); g.tap(240, 400); go(); assert sc() == 'article'
print('contents and full screen OK')

# read before: links and the first pictures without Wi-Fi
bar(1); assert int(L.globals().alive) == 0, int(L.globals().alive)
bar(1); net['fail'] = True; n = len(net['asked'])
g.tap_label(next(t for t in g.texts() if str(t).startswith('Read before'))); g.tap(100, 90 + 0); go()
if str(A().art().title) != 'Lighthouse': bar(1); g.tap(100, 90 + 76); go()
g.draw(); assert str(A().art().title) == 'Lighthouse' and len(D().pics) == 4 and int(L.globals().alive) >= 1 and spans()['Ship'] == 'ships'
g.no_err(); assert not any('Error' in t or 'failed' in t for t in texts())
g.tap(*find('Reef')); go(); assert str(A().art().title) == 'Lighthouse' and any('Could not load' in t for t in texts()), texts()[-3:]
net['fail'] = False
# a restart comes back with them
g.restart(); L = g.L
print('offline OK')

bar(1); bar(1); net['fail'] = True
g.tap_label('Saved (1)'); shot('saved'); g.tap(100, 90); go(); assert str(A().art().title) == 'Lighthouse keeper' and spans() == {'Lighthouse': 'lighthouse'}; bar(1); assert sc() == 'saved'
bar(4); g.tap_label('Remove'); assert not str(g.store['later.txt'] or '')
net['fail'] = False; bar(1)
# a picture that does not come: said, and asked again with a tap; an answer cut short: the rest by title
for k in [k for k in g.store.keys() if str(k)[:2] in ('m_', 'p_')]: g.store[k] = None
start(); L = g.L; net['pics_fail'] = net['cut'] = True
search(); go(); g.draw()
assert 'Tap to try again' in texts(), texts(); shot('not-loaded')
assert spans().get('Lightvessel') == 'Lightvessel' and spans().get('Clockwork (mechanism)') == 'clockwork', spans()
net['pics_fail'] = False; g.tap(240, 200); go(); g.draw(); assert int(L.globals().alive) >= 1 and 'Tap to try again' not in texts()
# pictures off
bar(1); bar(1); g.tap_label('Pictures: on'); assert 'pics=0' in str(g.store['settings.txt'])
for k in [k for k in g.store.keys() if str(k)[:2] in ('m_', 'p_')]: g.store[k] = None
n = len(net['asked']); search(); go(); g.draw(); assert not any('upload.' in u or 'imageinfo' in u for u in net['asked'][n:]) and spans() and int(L.globals().alive) == 0
print('wikipedia links tests passed')
