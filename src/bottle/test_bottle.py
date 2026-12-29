"""Join, throw one in, find one, once a day."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import online, join, tap, when
g = online(HERE); when(g, 2026, 12, 29); g.restart(); join(g, 'I have an invitation')
tap(g, 'Write a note'); g.check(); g.type('Is the sea tired?'); tap(g, 'Write'); tap(g, 'Save'); tap(g, 'Throw it in'); g.check(); tap(g, 'Close'); s = g.post.sent[0]; assert s['kind'] == 'bottle' and 'to' not in s and s['body'] == 'Is the sea tired?'
tap(g, 'Walk along'); assert 'Along the tide line' in g.check(); tap(g, 'Close'); assert '(Walk along the beach)' in g.check(); when(g, 2026, 12, 30); g.post.add('bottle', '', 9, 'Hello from nobody.\n\nWave back.')
tap(g, 'Walk along'); assert any('9 days at sea' in x for x in g.check()), g.texts(); assert not g.post.wait; g.restart(); tap(g, 'Bottles on the shelf'); g.check(); g.tap(200, 110); g.check(); tap(g, 'Smash it'); tap(g, 'Smash it'); assert g.api.count()[0] == 0; print('bottle: all checks pass')
