"""A capsule stays shut until its day; friends' capsules come through the mailbox."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import online, join, tap, when
g = online(HERE); when(g, 2027, 1, 31); g.restart(); g.check(); tap(g, 'Write to yourself'); g.check(); g.type('Dear me.'); tap(g, 'Write'); tap(g, 'Save'); tap(g, 'Choose the day'); g.check(); tap(g, 'In a month'); assert any('28 Feb 2027' in x for x in g.check()), g.texts()
tap(g, 'In ten years'); g.check(); tap(g, 'In a month'); tap(g, '- 1 day'); tap(g, 'That day'); tap(g, 'Close the lid'); g.check(); tap(g, 'Close it'); g.check(); assert g.api.count() == 1
g.tap(200, 110); assert 'Not yet' in g.check(); tap(g, 'Close'); when(g, 2027, 2, 27); g.restart(); assert 'Open it' in g.check(); g.tap(200, 110); assert 'Dear me.' in g.check(); tap(g, 'Back')
join(g, 'Send them to friends'); tap(g, 'Write to a friend'); g.check(); tap(g, 'Bo'); g.type('Dear Bo.'); tap(g, 'Write'); tap(g, 'Save'); tap(g, 'Close the lid'); g.check(); tap(g, 'Close'); s = g.post.sent[0]; assert s['days'] == '365' and s['to'] == 'P2' and s['kind'] == 'capsule', s
g.post.add('capsule', 'Bo', 400, 'You did it.'); tap(g, 'Has anything'); g.check(); tap(g, 'Close'); assert g.api.count() == 2 and not g.post.wait; g.restart(); g.check(); print('timecapsule: all checks pass')
