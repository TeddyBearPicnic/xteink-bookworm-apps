"""Offline test: teas are shelved, tasted and steeped (also over a restart), picked for the evening, and bought again."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s))); has = lambda s: any(s in x for x in g.check())
def at(h, m, s=0): g.L.execute('NOW.hour, NOW.minute, NOW.second = %d, %d, %d' % (h, m, s))
G = g.L.globals(); tea = lambda i: g.api['teas']()[i]
C = g.api['coarse']; assert [str(C(s)) for s in (240, 211, 210, 181, 61, 60, 50, 41, 1, 0, -5)] == ['4 minutes', '4 minutes', '3 1/2 minutes', '3 1/2 minutes', '1 1/2 minutes', '1 minute', '50 seconds', '50 seconds', '10 seconds', 'Ready', 'Ready']
g.check(); g.type('Breakfast'); T('+ Tea'); g.check(); T('Black'); assert has('with caffeine'); T('Low'); g.tap(360, 270); assert tea(1).cups == 4 and tea(1).left == 1
T('Tap to choose'); T('malty'); g.type('biscuits; jam'); T('+ My own'); assert has('biscui'); T('Done'); assert has('malty, biscuits, jam')
T('Steep it'); assert has('96 C, 205 F') and has('4 min'); T('Start'); assert has('4 minutes') and G.ticking == 5000 and G.awake > 240000
at(10, 7, 0); g.g.on_tick(); assert has('2 1/2 minutes'); g.restart(); assert has('2 1/2 minutes'); T('Half a'); assert has('3 minutes')
at(10, 9, 40); g.g.on_tick(); assert G.ticking == 0 and has('Ready'); T('Too strong'); assert tea(1).half == 7 and has('3 1/2 min'); T('Close'); g.check()
g.key('back'); g.type('Garden mint'); T('+ Tea'); T('Herbal'); assert has('no caffeine'); T('Back'); at(20, 0); T('What shall'); assert has('Good evening') and has('Garden mint'); T('Caffeine'); assert has('Breakfast')
T('Make this'); T('Start'); g.restart(); assert has('minutes'); g.key('back'); at(23, 0); g.restart(); assert has('on the shelf') and 'steep.txt' not in dict(g.store.items())
T('To buy, 1'); g.type('Honey'); T('+ Something'); assert has('Honey') and has('running low'); T('Breakfast'); assert tea(1).left == 3; T('Close'); T('Honey'); assert has('Nothing just now'); T('Back')
for i in range(20): g.type('Tea with quite a long name %d' % i); T('+ Tea'); T(['Black', 'Green', 'Oolong', 'White', 'Pu-erh', 'Spiced', 'Rooibos', 'Other'][i % 8]); g.check(); T('Steep it'); g.check(); g.key('back'); g.key('back')
g.check(); g.key('down'); assert has('2 / 3'); g.key('up'); T('Breakfast'); T('Take off'); T('Take it off'); assert len(g.api['teas']()) == 21; g.check()
assert not list(g.L.globals().bad_names.values()); print('teacupboard: all checks pass')
