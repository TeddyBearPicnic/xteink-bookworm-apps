"""Join, write, post, collect, answer; nothing is lost when the mailbox cannot be reached."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from storytest import online, join, tap, when
g = online(HERE); join(g, 'I have an invitation'); g.restart(); assert g.api.M.joined()
tap(g, 'Look in the letterbox'); assert any('on the way' in x for x in g.check()); tap(g, 'Close')
for i in range(7): g.post.add('letter', 'Bo', 3, f'Dear Ada,\n\nLetter {i}\twith a back\\slash. ' + 'It is raining here. ' * 60)
tap(g, 'Look in the letterbox'); g.check(); assert g.api.count()[0] == 7 and not g.post.wait, (g.api.count(), len(g.post.wait)); g.restart(); assert g.api.count()[0] == 7
g.tap(100, 110); assert any('3 days on the way' in x for x in g.check()); g.key('right'); g.check(); tap(g, 'Answer'); g.check(); assert g.api.screen() == 'desk'
g.type('Dear Bo,\n\nYes & no = 100%.'); tap(g, 'Write'); g.check(); tap(g, 'Save'); g.check(); tap(g, 'Seal it'); g.check()
g.L.globals().OFFLINE = True; tap(g, 'By ship'); assert any('safe on the desk' in x or 'Not posted' in x for x in g.check()); tap(g, 'Close'); g.L.globals().OFFLINE = False
tap(g, 'By ship'); g.check(); tap(g, 'Close'); s = g.post.sent[0]; assert s['body'] == 'Dear Bo,\n\nYes & no = 100%.' and s['to'] == 'P2' and s['days'] == '7'; assert g.api.count()[1] == 1
tap(g, 'Sent'); g.check(); g.tap(100, 100); g.check(); tap(g, 'Back'); tap(g, 'Back'); tap(g, 'Write a letter'); g.check(); tap(g, 'Bo'); g.check(); g.key('back'); g.key('back')
tap(g, 'Leave'); tap(g, 'Leave'); g.check(); assert not g.api.M.joined(); assert g.api.count()[0] == 7; assert not list(g.L.globals().bad_names.values()); print('penpal: all checks pass')
