"""Frankenstein comes at the pace that was chosen, and every letter can be read."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import story, tap, when
g = story(HERE); when(g, 2026, 12, 29); g.restart(); g.check(); tap(g, 'Every other day'); assert g.api.here() == 1; when(g, 2027, 1, 2); assert g.api.here() == 3
n = len(list(g.api['items']().values())); assert n == 56
for it in g.api['items']().values(): assert len(it.text()) > 200
tap(g, 'Open it'); g.check(); g.key('right'); g.check(); tap(g, 'To the end'); g.check(); assert int(g.api.unread()) == 2; tap(g, 'Next'); g.check(); tap(g, 'Aa'); g.check(); tap(g, 'Put away')
tap(g, 'Options'); tap(g, 'Read ahead'); tap(g, 'Open everything'); assert g.api.here() == n; print('frankpost: all checks pass')
