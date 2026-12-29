"""Shut by day, one tale a night, the night lasts past midnight."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import story, tap, when
import datetime
g = story(HERE); when(g, 2026, 12, 29, 14); assert 'Closed' in g.check(); tap(g, 'Knock anyway'); g.check()
g = story(HERE); d = datetime.date(2026, 12, 29); when(g, 2026, 12, 29, 21); g.restart()
for i in range(12):
    when(g, d.year, d.month, d.day, 23); tap(g, 'Borrow it'); g.check()
    while '>' in g.texts() and g.texts() != (tap(g, '>'), g.texts())[1] and g.api.screen() == 'tale':
        g.check(); p = next(x for x in g.texts() if ' / ' in x); a, b = p.split(' / ')
        if a == b: break
    tap(g, 'Good night'); d += datetime.timedelta(1); when(g, d.year, d.month, d.day, 2); assert 'Read it again' in g.check()
when(g, d.year, d.month, d.day, 22); assert any('every book' in x for x in g.check()); tap(g, 'My library card'); g.check(); print('nightlibrary: all checks pass')
