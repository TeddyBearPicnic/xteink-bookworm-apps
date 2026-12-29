"""All three stations play to the end, and the serial moves on."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import story, tap, when
g = story(HERE); g.check()
for s in ('88.2', '94.6', '101.4', '101.4', '101.4', '101.4', '101.4'):
    g.tap(12 + ('88.2', '94.6', '101.4').index(s) * 154 + 20, 700); n = 0
    while g.api.on()[0]: g.check(); g.g.on_tick(); n += 1; assert n < 80
    assert n > 9; g.check()
assert g.api.ep() == 1; tap(g, 'Play'); tap(g, 'Pause'); tap(g, 'Usual'); g.check(); print('nightradio: all checks pass')
