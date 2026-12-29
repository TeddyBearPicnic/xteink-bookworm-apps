"""A question, a line, a kept answer."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import story, tap, when
g = story(HERE); g.check(); g.type('Shall I go?'); tap(g, 'Write the question'); g.check(); tap(g, 'Open the book'); assert any('Shall I go' in x for x in g.check()); tap(g, 'Keep')
for _ in range(120): tap(g, 'Ask again'); g.check()
tap(g, 'Back'); g.restart(); assert g.api.kept() == 1; tap(g, 'Kept answers'); g.check(); g.tap(100, 110); g.check(); tap(g, 'Let it go'); assert g.api.kept() == 0; g.check(); print('bookoracle: all checks pass')
