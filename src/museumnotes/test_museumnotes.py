"""Offline test: a visit, works with sketches and reasons, one favourite, the wall, the cards and the booklet."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
works = lambda: list(g.L.globals().__TEST.api.works().values())
def work(title, first=False):
    T('Something stopped' if first else '+ Work'); g.check(); g.stroke([(60, 60), (200, 200), (300, 100), (380, 300)])
    if title: g.type(title); T('Title')
g.check(); g.type('Museum <of> the "river" & sea'); T('Start a visit'); g.check()
T('Something stopped'); T('Done'); assert len(works()) == 0 and 'Your wall is still bare' in g.check()                              # an empty one is not kept
work('Jug', True); g.type('Room of jugs'); T('Room'); T('Why did'); T('The light'); g.type('it leans, like me'); T('In my own'); g.check(); T('Done'); g.restart()
T('Museum <of>'); T('Jug'); t = g.check(); assert 'Jug' in t and any('The light, it leans' in x for x in t); T('Mark as'); T('Back')
work('Boat'); T('Done'); assert any('Room of jugs' in x for x in g.check()); T('Mark as'); assert [bool(w.fav) for w in works()] == [False, True]; T('Back')
for k in range(18): work('A work with a long name on its label, number %d' % k); g.key('back')
g.check(); T('>'); g.check(); T('More'); T('Print'); T('Works 1 to 8'); T('Close'); T('More'); T('Print'); T('Works 17 to 20'); T('Close')
f = {str(k): str(g.file(str(k))) for k in g.L.globals().files}; assert len(f) == 2 and sorted(v.count('</svg>') for v in f.values()) == [3, 5] and all('<of>' not in v for v in f.values()), {k: v.count('</svg>') for k, v in f.items()}
T('More'); g.type('Ada and the children'); T('With whom'); assert any('with Ada' in x for x in g.check()); T('More'); g.type('2026-13-40'); T('Change the date'); assert 'I did not get that date' in g.check(); T('Close')
T('More'); g.type('2026-08-14'); T('Change the date'); assert any('14 Aug 2026' in x for x in g.check()); T('Back'); T('Look slowly')
for k in range(23): g.check(); T('Next card')
T('Back'); g.restart(); T('Museum <of>'); T('More'); T('Delete this'); g.tap_label('Delete'); assert 'Start a visit' in g.check() and not [k for k in g.store if str(k)[0] == 'w']
print('museumnotes: all checks pass')
