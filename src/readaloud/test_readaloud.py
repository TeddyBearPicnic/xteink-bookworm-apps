"""Offline test: a book is read aloud over some evenings, its voices are kept, and it ends on the shelf."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(s if s in g.texts() else next(x for x in g.texts() if x.startswith(s)))
def day(d): g.L.execute('NOW.day = %d' % d)
book = lambda: g.api.books()[1]
g.check(); g.type('The bear and the bees'); T('+ A book'); g.check(); g.type('Mia'); T('A child'); g.type('Bim'); T('A cat'); g.restart(); t = g.check(); assert 'Mia' in t and 'Bim' in t
T('Read tonight'); T('+1'); T('+1'); T('Done'); t = g.check(); assert 'Chapter 2' in t and '1 evening, last today' in t
T('Read tonight'); T('+5'); g.restart(); assert 'Chapter 7' in g.check() and len(g.api.get(book()).nights) == 1             # one evening a day
day(26); T('Read tonight'); g.type('128'); g.tap(150, 200); T('Pages'); T('Done'); assert 'Page 128' in g.check() and '2 evenings, last today' in g.check()
T('The voices'); g.check(); g.type('Old Bram'); T('+ Character'); T('Low'); T('Gruff'); T('High'); g.type('Boots full of honey'); T('A note'); g.check(); g.restart()
T('The voices'); t = g.check(); assert 'high, gruff' in t and 'Boots full of honey' in t                                     # low gave way to high
for i in range(12): g.type('Somebody with a long name %d' % i); T('+ Character'); [T(v) for v in ('Slow', 'Whispery', 'Sing-song', 'Shaky', 'Sleepy')]; g.check(); g.key('back')
g.check(); g.key('down'); g.check(); g.key('back')
g.tap(100, 200)                                                                                                              # the rug
for i in range(4): g.type(''); T('A bear')
g.check(); T('A dog'); assert 'The rug is full' in g.check(); T('Close'); T('Done')
T('This book'); g.check(); T('We finished'); g.type('He knew all along. ' * 9); T('Tap here'); T('Mia'); g.check(); g.restart()
assert g.api.books()[1].done and g.api.books()[1].by == 'Mia'; T('Finished'); t = g.check(); assert 'Mia' in t and any('He knew' in x for x in t)
T('The bear'); g.check(); T('Read again'); assert 'Not begun yet' in g.check()
for i in range(7): g.type('Book %d' % i); T('+ Book')
T('All books'); g.check(); g.key('down'); T('The bear'); assert 'The bear and the bees' in g.check()
T('This book'); T('More'); T('Delete'); g.tap_label('Delete'); g.check(); g.restart(); assert len(g.api.books()) == 7 and not list(g.L.globals().bad_names.values())
print('readaloud: all checks pass')
