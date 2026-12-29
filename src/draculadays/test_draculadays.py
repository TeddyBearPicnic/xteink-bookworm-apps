"""Dracula arrives on its dates, from today or from 3 May, and every file can be read."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import story, tap, when
g = story(HERE); when(g, 2026, 12, 29); g.restart(); g.check(); tap(g, 'Begin today'); assert g.api.here() == 1; g.check()
tap(g, 'Open it'); g.check()
for _ in range(60):
    if 'To the end' in g.texts(): tap(g, 'To the end'); g.check()
    if g.api.unread() is None: break
assert g.api.unread() is None; tap(g, 'Put away'); assert any('comes tomorrow' in x for x in g.check()), g.texts()
when(g, 2026, 12, 31); assert g.api.here() == 7, g.api.here(); when(g, 2027, 7, 10); n = len(list(g.api['items']().values())); assert n == 218 and g.api.here() == n
ats = [int(x.at) for x in g.api['items']().values()]; assert ats == sorted(ats) and ats[0] == 0 and ats[-1] == 188
for i, it in enumerate(g.api['items']().values()): t = it.text(); assert len(t) > 40, (i, t)
tap(g, 'All so far'); g.check(); tap(g, 'Back'); tap(g, 'Options'); g.check(); tap(g, 'Start again'); tap(g, 'Start again')
g.restart(); when(g, 2026, 12, 29)
g = story(HERE); when(g, 2027, 2, 1); g.restart(); tap(g, 'Keep the real dates'); assert g.api.here() == 0; assert any('91 days' in x or '3 May' in x for x in g.check()), g.texts()
when(g, 2027, 5, 5); assert g.api.here() == 7; g.restart(); assert g.api.here() == 7; print('draculadays: all checks pass')
