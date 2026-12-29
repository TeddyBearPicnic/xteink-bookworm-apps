"""Offline test of Bookworm 2: python3 apps/bookworm/test_bookworm.py [ART_DIR [SHOT_DIR]]"""
import os, sys, io
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
import render
from PIL import Image, ImageFont
render.font = lambda px, bold=False, c={}: c.setdefault(px, ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf', px))
u8 = lambda s: str(s).encode('latin-1', 'replace').decode('utf-8', 'replace')
render.measure = lambda px, s: int(round(render.font(int(px)).getlength(u8(s))))
from harness import Game
ART, OUT = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else None)
old = open(os.path.join(HERE, 'test_reader.txt')).read()
nimg = 0
def before(g):
    global nimg
    render.before(g); L = g.L; L.execute(old)
    st = L.globals().store
    L.execute('pack = {}')
    for f in os.listdir(ART): L.globals().tmp = open(os.path.join(ART, f), encoding='latin-1').read(); L.execute(f"pack['{f}'] = tmp")
    L.execute('''ctx.package = { open_text = function(self, n, o) local d, at = assert(pack[n], n), 0
      return { seek = function(s, p) at = p end, close = function() end, read_line = function() if at >= #d then return nil end local e = d:find('\\n', at + 1, true); local l = d:sub(at + 1, e - 1); at = e; assert(#l <= o.max_line_bytes); return l end } end }''')
    def dec(b):
        global nimg
        im = Image.open(io.BytesIO(b.encode('latin-1'))); im.load(); assert im.mode == '1'; nimg += 1; render.image_for(f'i{nimg}', im); return f'i{nimg}', im.width, im.height
    L.globals().pydec = dec
    L.execute('''alive, maxalive = 0, 0
      ctx.image = { decode = function(self, b) local k, w, h = pydec(b); alive = alive + 1; maxalive = math.max(maxalive, alive); assert(alive <= 8, 'nine pictures')
        return { key = k, width = w, height = h, release = function(s) assert(not s.gone); s.gone = true; alive = alive - 1 end } end }''')
g = Game(HERE, before_load=before, encoding='latin-1'); L = g.L
A = lambda: g.api
S, V, HM = lambda: A().state(), lambda: A().view(), lambda: A().home()
P = A().P
texts = lambda: ' '.join(g.texts())
shots = []
def shot(n):
    cs = render._calls(g)
    for c in cs:
        for i, v in enumerate(c):
            if c[0] == 'text' and i == 3: c[i] = u8(v)
    assert len(cs) < 900, len(cs); g.no_err()
    for c in cs:
        if c[0] == 'text':
            f = c[4]['font']; assert c[1] >= 0 and c[1] + render.measure(f['px'], c[3].encode().decode('latin-1')) <= 481, ('off the screen', c[3])
    if OUT: render.paint(cs).save(f'{OUT}/{n}.png'); shots.append(n)
def when(day, hour, month=12): L.execute(f"NOW = {{ valid=true, year=2026, month={month}, day={day}, hour={hour}, minute=30, second=0 }}")
def read(minutes, day, hour=19, title='Emma', author='Jane Austen', book='b1', fin=False, pct=40):
    when(day, hour); d = f'2026-12-{day:02d}'
    L.execute(f'''R.total=R.total+{minutes*60}; R.daysec["{d}"]=(R.daysec["{d}"] or 0)+{minutes*60}; R.today=R.daysec["{d}"]; R.streak=R.streak+1
      R.current={{id="{book}",title="{title}",author="{author}",percent={pct},page=120}}
      local f; for _,b in ipairs(R.books) do if b.id=="{book}" then f=b end end
      if not f then f={{id="{book}",title="{title}",author="{author}"}}; R.books[#R.books+1]=f end; f.finished={str(fin).lower()}
      R.bookdays[#R.bookdays+1]={{date="{d}",id="{book}",title="{title}",sec={minutes*60}}}; on_resume(ctx)''')
# the old app's saved state (1.1.0: an egg, no taps, no home) is taken over
L.execute('''on_leave(ctx); ctx.state = { bw = { v=1, species='worm', name='Pip', gen=1, awards={}, lineage={}, seen={}, finished=0, tod={night=0,morning=0,day=0,evening=0},
  first_total=5000, last_total=5000, base=5000, born=20805, hatched=false, stage=1, gen_finished=0, pets=0, taste={}, tasted={}, events={} } }''')
when(23, 10); g.restart()
assert not S().hatched and HM().crumbs == 60 and S().name == 'Pip'; shot('01-egg')
for _ in range(2): g.tap(240, 330)
shot('02-crack'); assert not S().hatched
g.tap(240, 330); assert S().hatched and V().stage_key == 'hatchling' and S().awards['hatch']; shot('03-hatched')
g.tap(240, 330); assert A().pose() == 'pet'
g.tap_label('Treat'); g.tap_label('Biscuit: 5 crumbs'); assert A().pose() == 'treat'; assert HM().crumbs in (55, 65, 60), HM().crumbs; shot('04-treat')
# decorate: try on, put back, buy, wear
g.tap_label('Decorate'); g.tap_label('Seat'); g.tap_label('Teacup'); assert 'Get it for 45' in texts(); shot('05-try'); c = HM().crumbs
g.tap_label('Get it for 45'); assert HM().crumbs in (c-45, c-40) and HM().on.seat == 'cup'; g.tap_label('Hats'); g.tap_label('Party hat'); assert HM().on.hat == 'party'
g.tap_label('Crown'); assert 'more crumbs' in texts(); g.tap(300, 760); assert HM().on.hat == 'party'; g.tap_label('Put back'); g.tap_label('Back'); assert A().screen() == 'home'
# reading: crumbs, wishes once, growing, a gift
c = HM().crumbs; read(26, 23); assert HM().crumbs >= c+26+15, HM().crumbs; c2 = HM().crumbs; L.execute('on_resume(ctx)'); assert HM().crumbs == c2, 'paid twice'
read(50, 23, title='The Hobbit', author='J.R.R. Tolkien', book='b2'); assert HM().on.hat == 'wizard' and V().stage_key == 'young', (HM().on.hat, V().stage_key); shot('06-gift')
read(60, 24, title='The Hobbit', author='J.R.R. Tolkien', book='b2', fin=True, pct=100); assert HM().books == 1 and S().awards['book1'] and S().awards['h2']; shot('07-finished')
L.execute('ctx.state.home.crumbs = 900')
for tab, it in (('Wall', 'Fairy lights'), ('Left', 'Sleepy cat'), ('Right', 'Little stove'), ('Seat', 'Toadstool'), ('Hats', 'Scholar cap')):
    g.tap_label('Decorate'); g.tap_label(tab); g.tap_label(it); pr = [t for t in g.texts() if t.startswith('Get it')]; [g.tap_label(x) for x in pr]
    if tab == 'Hats': shot('08-decorate')
    g.tap_label('Back')
read(300, 25, hour=20); assert V().stage_key == 'grown'; shot('09-grown')
for x, y in ((60, 100), (60, 400), (420, 400), (240, 90)): g.tap(x, y); g.no_err()
shot('10-room'); g.tap_label('More'); g.tap_label('Diary'); shot('11-diary'); g.key('back'); assert A().screen() == 'home'
g.tap_label('More'); g.tap_label('Family'); shot('12-family'); g.tap(240, 200); assert 'Bring in the ink octopus egg?' in texts(); shot('13-ask'); g.tap_label('Yes')
assert S().species == 'ink'; [g.tap(240, 330) for _ in range(3)]; assert S().hatched; shot('14-octopus')
g.tap_label('More'); g.tap_label('Family'); g.tap(400, 200); g.tap_label('Yes'); [g.tap(240, 330) for _ in range(3)]; read(400, 26, hour=12); shot('15-dragon')
g.tap_label('More'); g.tap_label('Family'); g.tap_label('Awards'); shot('16-awards'); g.tap_label('Back'); g.tap_label('Back')
g.tap_label('More'); shot('17-more'); g.tap_label('How it works'); shot('18-help'); g.tap_label('Back'); g.tap_label('More'); g.tap_label('Family'); g.tap(80, 200); g.tap_label('Wake'); assert S().name == 'Pip'
# keepsakes, postcards, my year, visits
ex = lambda: A().ex()
assert len(ex().keep) == 1 and ex().keep[1].title == 'The Hobbit' and ex().keep[1].key in ('potion', 'ball'), dict(ex().keep[1])
assert len(ex().cards) >= 3 and len({ex().cards[i + 1].place for i in range(len(ex().cards))}) == len(ex().cards)
n = len(ex().cards); L.execute('on_resume(ctx)'); assert len(ex().cards) == n and len(ex().keep) == 1, 'counted twice'
g.tap(420, 164); assert A().screen() == 'keep'; shot('24-keepsakes'); g.tap(60, 140); assert 'From The Hobbit, by J.R.R. Tolkien.' in texts(); shot('25-one'); g.tap_label('Close')
L.execute('''files = {}; ctx.files = ctx.files or {}; ctx.files.write = function(self, n, d) files[n] = d return true end; ctx.base64 = { encode = function(self, b) return pyb64(b) end }''') if False else None
import base64 as B64
L.globals().pyb64 = lambda b: B64.b64encode(b.encode('latin-1')).decode()
L.execute('''files = {}; ctx.files = ctx.files or {}; ctx.files.write = function(self, n, d) files[n] = d return true end; ctx.base64 = { encode = function(self, b) return pyb64(b) end }
  ctx.qr = { encode = function(self, t) qrtext = t; return ctx.image:decode(QRPNG) end }''')
import segno
q = io.BytesIO(); segno.make('BOOKWORM', error='m').save(q, kind='png', scale=1, border=0); im = Image.open(q).convert('1'); q = io.BytesIO(); im.save(q, 'PNG'); L.globals().QRPNG = q.getvalue().decode('latin-1')
g.tap_label('My year'); assert 'My 2026 in books' in texts() and 'Mostly fantasy' in texts(); shot('26-year'); g.tap_label('Save picture'); page = L.eval("files['My 2026 in books.html']"); assert page.count('<svg') == 1 and 'data:image/png;base64,iVBOR' in page and '<polygon' in page; g.tap_label('Close')
if OUT: open(f'{OUT}/year.html', 'w', encoding='utf-8').write(u8(page))
g.key('back'); assert A().screen() == 'keep'; g.key('back')
g.tap_label('Postcards'); shot('27-card'); assert 'Greetings from' in texts(); g.tap(395, 30); assert f'Card 2 of {n}' in texts(), texts(); g.tap_label('Sleep screen: in bed'); assert HM().lockcard; g.key('back')
g.tap_label('More'); g.tap_label('Visits'); shot('28-visits'); mine = str(A().code()); assert mine.startswith('PIP-') and len(mine) == 15 and mine in str(L.eval('qrtext')), mine
def typed(t): L.globals().typed = t; L.execute('ctx.input = ctx.input or {}; ctx.input.text = function(self, o, f) f(ctx, typed) end'); g.tap_label('Type a code')
typed(mine); assert 'That code did not work' in texts(); g.tap_label('Close')
E = A().E; items = A().R.SLOT.hat['items']
friend = str(E.encode(L.eval("{ name = 'Zoë Inka', species = 'ink', stage = 3, hat = 'crown', taste = 'mystery', trait = 'owl', books = 41, hours = 333, keep = 'key' }"), items))
d = E.decode(friend.lower().replace('-', ' '), items); assert (d.species, d.stage, d.hat, d.taste, d.trait, d.books, d.hours, d.keep) == ('ink', 3, 'crown', 'mystery', 'owl', 41, 333, 'key'), dict(d)
bad = friend[:-1] + ('A' if friend[-1] != 'A' else 'B'); typed(bad); assert 'That code did not work' in texts(); g.tap_label('Close')
c = HM().crumbs; typed(friend); assert A().screen() == 'guest' and HM().crumbs == c + 20 and len(ex().keep) == 2; shot('29-guest'); g.tap_label('Back'); assert A().screen() == 'visit'; shot('30-friends')
typed(friend); assert HM().crumbs == c + 20 and len(ex().friends) == 1 and len(ex().keep) == 2; g.key('back'); g.key('back')
E2 = E.load(); assert len(E2.keep) == 2 and len(E2.cards) == n and len(E2.friends) == 1
L.execute("sk = ctx.state.home; for i = 1, 40 do local e = __TEST.api.ex(); e.keep[#e.keep+1] = { day = e.keep[1].day, key = __TEST.api.E.THINGS[(i * 7) % 19 + 1][1], title = 'Book number ' .. i, author = 'A. Writer', id = 'x' .. i } end; __TEST.api.ex().year = nil")
g.tap_label('Keepsakes'); shot('31-many'); g.tap(395, 30); g.tap(450, 30); g.tap_label('My year'); shot('32-year-many'); g.key('back'); g.key('back'); L.execute('on_leave(ctx)'); g.restart()
assert len(ex().keep) == 2
# hunger
def gap(day, hour=12): when(day, hour); L.execute('R.today = 0; on_resume(ctx)')
gap(27); assert V().hunger == 'full'; gap(28); assert V().hunger == 'peckish'; gap(30); assert V().hunger == 'hungry'; shot('19-hungry'); gap(31); assert V().hunger == 'sulky'; shot('20-sulky')
when(31, 23); L.execute('on_resume(ctx)')
L.execute("ctx.state.bw.treat_day = nil; NOW = { valid=true, year=2027, month=1, day=8, hour=12, minute=0, second=0 }; on_resume(ctx)"); assert V().hunger == 'hiding'; shot('21-hiding')
g.tap_label('Treat'); g.tap_label('Biscuit: 5 crumbs'); assert V().hunger == 'sulky', V().hunger
# night: it sleeps, a pat wakes it
L.execute("NOW = { valid=true, year=2027, month=1, day=8, hour=23, minute=0, second=0 }; R.today=1200; R.daysec['2027-01-08']=1200; on_resume(ctx); on_resume(ctx)"); assert A().pose() == 'sleep'; shot('22-night'); g.tap(240, 330); assert A().pose() != 'sleep'
# setting off only when told to
L.execute('R.total = R.total + 60*3600; on_resume(ctx)'); assert S().name == 'Pip' and V().can_fly; g.tap_label('More'); g.tap_label('Family'); g.tap_label('Let Pip set off'); g.tap_label('Yes, goodbye')
assert S().gen == 2 and not S().hatched and len(S().lineage) == 1
# every picture any state may ask for exists
miss = L.eval('''(function() local X, R, o = __TEST.api.X, __TEST.api.R, {}
  local function q(n) if not X.has(n) then o[#o+1] = n end end
  for _, k in ipairs({'worm','ink','dragon'}) do for s = 1, 4 do for _, i in ipairs(R.SLOT.hat.items) do q('h_'..k..s..'_'..i[1]) end
    for _, p in ipairs({'idle','pet','treat','hungry','sulky','sleep'}) do q('b_'..k..s..'_'..p) end; q('p_'..k..s); q('z_'..k..s) end; for t = 0, 3 do q('e_'..k..t) end; q('hide_'..k); q('p_'..k..'0'); q('z_'..k..'0'); q('z_'..k..'h') end
  for sl, pre in pairs({ seat='t_', wall='a_', left='l_', right='r_' }) do for _, i in ipairs(R.SLOT[sl].items) do q(pre..i[1]) end end
  for h = 0, 23 do for _, m in ipairs({1, 6}) do q(R.window({ hour=h, month=m })) end end; for n = 0, 5 do q('s_'..n) end; return table.concat(o, ' ') end)()'''); assert miss == '', miss
print('most pictures alive', L.eval('maxalive'))
# no pictures on the card: it says so; no statistics: still opens
L.execute("on_leave(ctx); sv = pack; pack = {}; on_resume(ctx)"); assert 'pictures are missing' in texts(); L.execute('pack = sv; on_leave(ctx)')
# the sleep screen
L.execute("saves=0; ctx.state.bw.hatched = true; ctx.state.bw.stage = 2; ctx.state.bw.base = ctx.state.bw.base - 6*3600; ctx.lock = { set_interval = function() end }; ctx.require = nil")
L.execute(f"dofile([[{HERE}/lockscreen.lua]]); on_load(ctx)"); g.draw(); assert 'Greetings from' in texts(); shot('33-lock-card'); L.execute('ctx.state.home.lockcard = false'); g.draw(); shot('23-lock'); assert 'grown bookworm' in texts() and L.eval('saves') >= 1
L.execute("ctx.reader = nil; ctx.state = {}; __TEST = {}"); g.draw(); g.restart(); assert 'no reading statistics' in texts()
print('ALL OK', len(shots))
