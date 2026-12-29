"""Twelve keys on twelve days, then a decision that is remembered."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import story, tap, when
import datetime
for pick in ('Keep it', 'Sell it', 'Fill it'):
    g = story(HERE); d = datetime.date(2026, 12, 29); when(g, d.year, d.month, d.day); g.restart(); g.check(); tap(g, 'Take the keys')
    for i in range(12):
        assert g.api.here() == i + 1; tap(g, 'Turn the key'); g.check()
        if 'To the end' in g.texts(): tap(g, 'To the end')
        g.check(); tap(g, 'Put away'); g.check(); d += datetime.timedelta(1); when(g, d.year, d.month, d.day)
    tap(g, pick); a = g.check(); g.restart(); assert g.texts()[2:6] == a[2:6], (a, g.texts())
print('inheritance: all checks pass')
