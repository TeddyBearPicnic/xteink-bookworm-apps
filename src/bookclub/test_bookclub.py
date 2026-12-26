"""Offline test: members, a meeting, the turn that moves on, verdicts, the cards; all of it there after a restart."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
def day(y, m, d): g.L.execute('NOW.year, NOW.month, NOW.day = %d, %d, %d' % (y, m, d))
g.check(); T('Who is in'); g.check()
for n in ('Ana', 'Ben', 'Cy'): g.type(n); T('+ Add'); g.check()
g.type('Ben'); T('+ Add'); assert any('already' in x for x in g.check()); T('Close'); g.key('back')
assert '(We met)' in g.check(); g.type('The Long Shore'); g.tap(200, 100); g.type('E. Writer'); g.tap(200, 170); g.type("Ana's kitchen"); T('Where')
T('When'); T('Choose the day'); g.check(); T('>'); g.tap_label('14'); assert 'Thursday 14 Jan' in g.check() and 'We meet in 20 days' in g.texts(); g.type('19:30'); T('When'); T('Set the time')
T('Invitation'); t = str(g.file('Next meeting.txt')); assert 'Thursday 14 Jan at 19:30' in t and "Ana's pick" in t and 'Snacks: Ben' in t; T('Close')
g.restart(); day(2027, 1, 14); assert 'We meet today' in g.check(); T('We met'); g.check(); T('Yes, we met'); g.check()
s = g.api.state(); assert (s.turn, s.snack) == (2, 3)
g.tap(222 + 4 * 44 - 8, 197); g.type('I would follow that ferryman anywhere, but not into the last chapter, thank you.'); g.tap(100, 235)
g.tap(222 + 1 * 44 - 8, 197 + 127); assert '2.5 from 2 readers' in g.check(); g.key('back'); assert 'No book chosen yet' in g.check()
T('Members'); T('Ana'); g.type('Anneke'); T('Change the name'); g.check(); T('Ben'); T('Earlier'); s = g.api.state(); assert [str(x) for x in s.members.values()] == ['Ben', 'Anneke', 'Cy'] and s.turn == 1
T('Cy'); T('Leaves'); T('Leaves'); s = g.api.state(); assert len(s.members) == 2 and s.snack == 1; g.key('back')
g.restart(); T('The shelf'); g.check(); T('The Long Shore'); t = g.check(); assert 'Anneke' in t and any('ferryman' in x for x in t); g.key('back')
for i in range(11): g.type('Earlier book %d' % i); T('+ An earlier'); g.check(); T('<'); g.tap_label(str(i + 1)); assert any('We met %d Dec 2026' % (i + 1) in x for x in g.check()); g.key('back')
g.check(); g.key('down'); g.check(); g.key('back')
T('Question'); g.check(); T('We used it'); g.check(); T('Keep it'); T('Draw a card'); g.check(); g.restart(); s = g.api.state(); assert len(list(s.used.keys())) == 1 and len(list(s.kept.keys())) == 1
T('Question'); T('Favourites'); assert 'Stop keeping it' in g.check(); T('Stop'); assert any('No favourites' in x for x in g.check())
assert 38 <= g.api.count <= 45
for i in range(1, g.api.count + 1): g.api.show(i); g.check()
g.tap_label('Not used yet')
for i in range(g.api.count - 1): T('We used it'); g.check()
T('Shuffle'); g.check(); assert len(list(g.api.state().used.keys())) == 0 and len(g.L.globals().bad_names) == 0
print('bookclub: all checks pass')
