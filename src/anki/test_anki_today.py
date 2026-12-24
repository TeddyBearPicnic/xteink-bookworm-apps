"""Study today, the progress page, progress files shared by several card files, one picture for several cards:

  python -I apps/anki/test_anki_today.py
"""
import os, sys, re
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(HERE)), 'tools', 'gamekit'))
from harness import Game  # noqa: E402
g = Game(HERE, stubs='''fake_epoch = 1798072000
ctx.clock.now = function(self) local e = fake_epoch; return { epoch_sec = e, hour = e % 86400 // 3600, minute = e % 3600 // 60, second = e % 60, valid = true } end
ctx.storage.list = function() local t = {} for k in pairs(store) do t[#t + 1] = k end return t end
ctx.storage.remove = function(self, n) store[n] = nil return true end
user = {}
ctx.files = { path = '/AppFiles/anki', exists = function(self, n) return user[n] ~= nil end, read = function(self, n, o, l) local t = user[n]; return t and t:sub(o + 1, o + l) end,
  list = function(self) local t = {} for k in pairs(user) do t[#t + 1] = { name = k } end return t end }''')
L = g.L; A = lambda: g.api
def deck(key, name, cards, per, start=0, pic=False):
    L.globals().user[key + '_info.txt'] = f'name={name}\ncards={cards}\nshards={-(-cards // per)}\nper={per}\n'
    for s in range(-(-cards // per)):
        L.globals().user[f'{key}_c{s:03d}.txt'] = ''.join(f'{key}{k}\t{key} front {k}\tback {k}' + ('' if not pic else '\tPIC%d\t' % s if k % per == 0 else '\t=1\t') + '\n' for k in range(s * per, min(cards, s * per + per)))
def open_(k): A().open(k)
def rate(n): 
    g.tap(240, 300); bw = (480 - 24 - 24) // 4; g.tap(12 + (n - 1) * (bw + 8) + bw // 2, 730)
front = lambda: str(A().card().f)
sc = lambda: str(A().screen())
skip = lambda d: L.execute(f'fake_epoch = fake_epoch + {d} * 86400')
deck('aa', 'Art::Plates', 60, 6, pic=True); deck('bb', 'Med::Words', 300, 100); deck('cc', 'Untouched', 50, 100)
g.restart()
assert not any('Study today' in t for t in g.texts()), 'one or no deck started: nothing to mix'

# several card files share one progress file, and the cards come back as themselves
open_('aa'); seen = []
for _ in range(15): seen.append(front()); assert A().card().fs == f'PIC{int(seen[-1].split()[-1]) // 6}'; rate(4)
assert seen == [f'aa front {k}' for k in range(15)] and sc() == 'done'
assert [k for k in g.store.keys() if str(k).startswith('aa_p')] == ['aa_p000.txt'], list(g.store.keys())
open_('bb')
for k in range(15): assert front() == f'bb front {k}'; rate(4)
at, fr = A().at, A()['from']; d = [x for x in A().decks().values() if x.key == 'aa'][0]
for s, l in ((0, 0), (3, 5), (33, 5), (34, 0), (99, 2)):
    f, k = at(d, s, l); assert tuple(fr(d, f, k)) == (s, l) and k < 204
print('anki: shared progress files OK')

# Study today: due cards of the started decks, ten of a deck at a time; the untouched one stays out
g.L.execute('on_leave()'); skip(12); g.restart()
assert 'Study today' in g.texts() and '30 due' in g.texts(), g.texts()
g.tap_label('Study today'); assert sc() == 'study'
order = []
while sc() == 'study': order.append(front()); rate(3); assert len(order) < 200
keys = [o[:2] for o in order]
assert keys[:10] == ['aa'] * 10 and keys[10:20] == ['bb'] * 10 and 'cc' not in keys and sum(int(o.split()[-1]) < 15 for o in order) == 30, order
assert len(set(order)) == 45, len(set(order))           # 30 due and the day's 15 new cards, shared out
new = [o for o in dict.fromkeys(order) if int(o.split()[-1]) >= 15]; assert len({o[:2] for o in new}) == 2, new
assert 'All done, see you tomorrow' not in g.texts()
g.tap(240, 730); assert sc() == 'decks' and 'All done, see you tomorrow' in g.texts(), g.texts()
# undo goes back over the change of deck
skip(30); g.restart(); g.tap_label('Study today')
for _ in range(9): rate(4)
nine = front(); rate(4); assert front()[:2] != nine[:2]
g.tap(400, 30); g.tap_label('Undo'); assert front() == nine
before = len(A().queue()); g.tap(400, 30); g.tap_label('Delete card'); g.tap_label('Delete'); assert front() != nine
print('anki: Study today OK')

# a deck put in, one left out
g.tap(400, 30); g.tap_label('Decks')
hold = L.eval("function(x, y) on_input(ctx, {type='pointer', phase='down', x=x, y=y}); on_input(ctx, {type='pointer', phase='hold', gesture='long', x=x, y=y}); on_input(ctx, {type='pointer', phase='up', x=x, y=y}) end")
hold(*g.recs()['Untouched']); g.tap_label('Put in Study today'); assert 'cc+' in str(g.store['settings.txt'])
hold(*g.recs()['Untouched']); assert 'Leave out of today' in g.texts(); g.tap_label('Leave out of today'); assert 'cc-' in str(g.store['settings.txt'])

# the progress page
g.tap_label('Progress'); t = g.texts()
assert sc() == 'stats' and 'day streak' in t and 'remembered' in t and 'Coming up' in t and '100%' in t, t
assert any(re.fullmatch(r'\d+ of 410 cards started.*', x) for x in t), t
g.no_err(); g.key('back'); assert sc() == 'decks'
g.L.execute('on_leave()'); s = str(g.store['stats.txt']); assert len(s.split('\n')) == 4 and re.match(r'^\d+ 30 30 0 0 \d+\n', s), s
g.restart(); g.tap_label('Progress'); assert 'day streak' in g.texts()
print('anki today tests passed')
