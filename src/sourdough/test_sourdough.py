"""Offline test: the sums by hand, a starter fed and put away, a bake with its times, and its note first on the next."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s))); has = lambda s: any(s in x for x in g.check())
def at(d, h, m=0): g.L.execute('NOW.day, NOW.hour, NOW.minute = %d, %d, %d' % (d, h, m))
F = g.api['feeding']; assert F(100, 1) == (33, 33, 33) and F(100, 2) == (20, 40, 40) and F(110, 5) == (10, 50, 50) and F(30, 5) == (3, 15, 15)
# 500 flour, 350 water, 100 starter (50 + 50), 10 salt: 400 / 550 = 72.7%, 10 / 550 = 1.8%, 50 / 550 = 9.1%
s = g.api['sums'](g.L.table_from(dict(flour=500, water=350, starter=100, salt=10))); assert [round(s[k], 1) for k in ('hydration', 'salt', 'before', 'starter', 'all')] == [72.7, 1.8, 9.1, 20, 960]
L = g.api['life']; assert L(0, 300)[0] == 1 and 1 < L(150, 300)[0] < 2 and L(330, 300)[0] == 2 and L(700, 300)[0] < 2 and all(L(a, 300)[1] <= 18 for a in range(0, 3000, 20))
g.check(); g.type('Bubbles'); T('Name my'); assert has('Keep'); T('1:5:5'); assert has('9 g') and has('45 g'); T('1:2:2'); T('Fed it'); assert has('Just fed')
at(25, 13, 5); assert has('Waking up') and has('3 h'); at(25, 18, 5); assert has('as high'); T('To the fridge'); at(27, 18, 5); assert has('Asleep in the cold'); at(31, 18, 0); at(31, 18, 10); g.restart(); assert has('6 days')
g.L.execute('NOW.year, NOW.month, NOW.day = 2027, 1, 2'); assert has('and due'); T('Take it out'); T('Does it look'); assert has('spoiled'); T('Close'); T('Feedings'); g.check(); T('Back')
at(2, 9); T('Start a bake'); assert has('Hydration 72.7%'); g.type('375'); g.tap(180, 80); assert has('Hydration 77.3%')            # 425 / 550
g.type('abc'); g.tap(180, 80); assert has('did not get'); T('Close')
T('Mixed'); at(2, 9, 40); T('Folded'); at(2, 10, 10); T('Folded again'); assert has('2 times, last 10:10 am'); at(2, 14); T('Shaped'); at(3, 8); T('In the oven'); assert has('18 h after'); at(3, 8, 45); T('Out of'); assert has('How was it')
g.restart(); T('Start a bake'); assert not has('You said'); g.key('back'); T('All bakes'); T('Loaf 1'); assert has('45 min after'); g.type('8:50'); T('Out of'); T('Change'); assert has('50 min after')
T('Verdict'); T('Dense'); g.type('Water down to 340, and wait until it has really doubled before shaping'); T('Tap to write'); g.check(); T('Done'); assert has('Dense. Next time'); T('Back'); g.check(); T('Loaf 2'); assert has('You said, after Loaf 1') and has('Water down to 340')
g.check(); T('Delete'); T('Delete it'); assert len(g.api['bakes']()) == 1; g.restart(); assert has('Next time: Water down')
assert not list(g.L.globals().bad_names.values()); print('sourdough: all checks pass')
