"""Every way of answering leads to a last letter, and the post takes a night."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import story, tap, when
import datetime
for k in range(3):
    g = story(HERE); d = datetime.date(2026, 12, 29); when(g, 2026, 12, 29); g.restart()
    for i in range(6):
        g.check(); tap(g, 'Read it'); g.check(); tap(g, 'Answer')
        if g.api.screen() == 'letter': tap(g, 'Answer')
        g.check(); a = list(list(g.api.L[i + 1].values())[-1 if False else 0].values()) if False else list(g.api.L[i + 1][1].values()); g.tap_label(next(x for x in g.texts() if a[k].startswith(x)))
        assert any('on its way' in x for x in g.check()), g.texts(); g.restart(); assert g.api.arrived() == i + 1; d += datetime.timedelta(1); when(g, d.year, d.month, d.day); assert g.api.arrived() == i + 2
    assert g.api.ending() == k + 1; tap(g, 'Read it'); g.check(); tap(g, 'Back'); tap(g, 'All the letters'); g.check()
print('correspondence: all checks pass')
