"""Offline test: a book goes out, is late, gets a polite note and comes home; borrowed books keep to their own side."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
def day(y, m, d): g.L.execute('NOW.year, NOW.month, NOW.day = %d, %d, %d' % (y, m, d))
def lend(title, who, due, start='+ Lend'):
    T(start); assert '(Stamp it)' in g.check(); g.type(title); g.tap(60, 120); g.type(who); g.tap(60, 200); T(due); g.check(); T('Stamp it'); g.check()
lend('The Quiet Orchard', 'Robin', 'Two weeks'); g.key('back')
lend('A Field Guide to Weather and Other Things That Will Not Keep Still', 'Sam', 'No hurry'); g.key('back')
lend('Salt Roads', 'Ines', 'Four weeks'); g.restart(); g.check()
order = lambda: [next(t for t in ('Quiet', 'Field', 'Salt') if t in x) for x in g.check() if any(t in x for t in ('Quiet', 'Field', 'Salt'))]
assert order() == ['Quiet', 'Salt', 'Field'], order()
day(2027, 1, 10); assert '1 book past the date' in g.check() and '2 days past the date' in g.texts()
T('The Quiet'); T('Reminder'); assert any('We had said 8 Jan' in x for x in [' '.join(g.check())]); g.type('Ana'); T('Sign it')
for _ in range(3): T('>'); assert 'Ana' in g.check()
T('Save as'); t = str(next(v for k, v in g.L.globals().files.items())); assert t.startswith('Hello Robin') and t.endswith('Ana\n'); T('Close'); g.key('back')
T('More'); T('Four more'); assert not any('past the date' in x for x in g.check())
T('It came home'); assert 'CAME HOME' in g.check(); g.key('back'); g.restart(); assert order() == ['Salt', 'Field']
T('Came home'); T('The Quiet'); g.check(); T('Lend it again'); g.type('Dov'); g.tap(60, 200); T('Another day'); T('>'); assert 'March 2027' in g.check(); g.tap_label('15'); T('Stamp it')
t = g.check(); assert 'Robin' in t and 'Dov' in t and '15 Mar' in t; g.key('back')         # both times on one slip
T('Borrowed'); assert not any('Salt' in x for x in g.check()); lend('Tide Tables', 'Mo', 'Two months', '+ Borrow'); T('A note'); g.check(); g.key('back'); T('I gave it back'); g.key('back')
T('Lent out'); T('Came home'); assert not any('Tide' in x for x in g.check()); g.key('back')
T('Salt'); T('More'); T('Tear up'); g.tap_label('Tear up'); assert len(g.api.loans()) == 4 and order() == ['Quiet', 'Field']
for i in range(40): g.L.execute(f"local l = __TEST.api.loans(); l[#l + 1] = {{ id = 100 + {i}, dir = 'out', title = 'Book {i}', who = 'W{i}', since = 20800, due = 20900 + {i} }}")
[(g.key('down'), g.check()) for _ in range(12)]
print('lendinglibrary: all checks pass')
