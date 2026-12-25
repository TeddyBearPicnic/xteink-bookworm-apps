"""Offline test: a guest draws, signs and leaves a line, and the page stays."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
g.check(); T('Sign the book'); g.stroke([(200 + i * 2, 200 + i % 9) for i in range(40)])
g.type('Robin'); T('Your name'); g.type('Best soup & <bread>'); T('A line'); g.check(); T('Done'); assert any('Robin' in x for x in g.check()); T('Close')
g.restart(); T('Read'); assert 'Robin' in g.check()
g.key('back'); T('Sign the book'); T('Cancel'); g.check()
print('guestbook: all checks pass')
