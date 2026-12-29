"""Played many times by a sensible and by a careless leader: it always ends, and sense mostly gets there."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import story, tap, when
import datetime, random
random.seed(3); there = {0: 0, 1: 0}
for run in range(40):
    g = story(HERE); d = datetime.date(2026, 12, 29); when(g, d.year, d.month, d.day); g.restart(); g.L.execute(f'math.randomseed({run + 5})'); tap(g, 'Set out')
    for n in range(80):
        s = g.api.g()
        if s.done: break
        if run < 4: g.check()
        if s.ev: g.api.answer(random.choice((1, 2))); continue
        if s.last and int(s.last) and run < 2: assert any('tomorrow' in x for x in g.check())
        d += datetime.timedelta(1); when(g, d.year, d.month, d.day)
        if run % 2: a = random.choice(('march', 'march', 'march', 'rest', 'fish'))
        else: a = 'rest' if s.str <= 3 or int(s.w) == 7 else 'fish' if s.food < 12 else 'march'
        g.api.act(a)
    assert g.api.g().done; there[run % 2] += g.api.g().done == 'there'; g.check(); g.restart(); g.check(); tap(g, 'The log'); g.check()
assert there[0] >= 13, there; print('expeditionlog: all checks pass', there)
