"""Offline test: the Wi-Fi code, the pages, and guest view hides the changing."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
g.check(); g.type('Moss; Cottage', 'a:b"c'); T('Wi-Fi'); T('Set it up'); g.check()
assert str(g.L.globals().qrtext) == 'WIFI:T:WPA;S:Moss\\; Cottage;P:a\\:b\\"c;;', g.L.globals().qrtext
g.key('back'); assert g.L.globals().alive == 0
T('Bins'); g.type('Tuesday.'); T('Write'); g.check(); g.key('back'); assert 'Tuesday.' in g.check()     # Back keeps what was written
g.key('back'); T('Guest view'); g.restart(); t = g.check(); assert '+ Page' not in t
T('Bins'); t = g.check(); assert 'Tuesday.' in t and 'Write' not in t and 'More' not in t
print('housemanual: all checks pass')
