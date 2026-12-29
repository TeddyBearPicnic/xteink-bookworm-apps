"""Nine pages with either answer, a day apart, and then the stamp."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import story, tap, when
import datetime
for k in (1, 2):
    g = story(HERE); d = datetime.date(2026, 12, 29); when(g, 2026, 12, 29); g.restart()
    for n in range(1, 10):
        g.check(); tap(g, 'Open the book'); g.check(); assert g.api.state()[0] == n
        if n < 9: g.tap(100, 570 + k * 62); g.check(); tap(g, 'Close'); g.check(); tap(g, 'Shut the book'); assert any('tomorrow' in x for x in g.check()); d += datetime.timedelta(1); when(g, d.year, d.month, d.day)
    tap(g, 'Stamp it'); assert g.api.state()[1]; g.restart(); g.check()
print('marginghost: all checks pass')
