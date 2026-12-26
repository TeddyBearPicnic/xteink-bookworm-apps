"""Offline test: a plate is designed, drawn on, kept, copied and printed eight to a sheet; every frame and motif draws."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
g.check(); T('Make a bookplate'); g.check(); g.type('Ana & Robin of the Long Lane House'); T('Name'); g.type('Since 1998'); T('Small line'); g.check()
T('Frame'); g.check(); T('Window'); T('Words'); g.check(); T('From the library'); T('Picture'); g.check(); T('Fern'); assert g.api.plates()[1].motif == 10 and g.api.plates()[1].frame == 4
T('Picture'); T('Draw my own'); g.stroke([(60, 120), (200, 300), (400, 150)]); g.check(); g.stroke([(90, 400), (300, 420)]); g.check(); T('Done'); assert '(Done)' not in g.check() and 'Every change is kept.' in g.texts()
g.restart(); t = g.check(); assert 'From the library of' in t and 'Since 1998' in t and len(g.api.plates()) == 1
T('Print a sheet'); s = str(next(v for v in g.L.globals().files.values())); assert s.count('Since 1998') == 8 and 'Ana &amp; Robin' in s and 'landscape' in s; T('Close')
T('Save as one'); one = next(str(v) for k, v in g.L.globals().files.items() if 'picture' in str(k)); assert one.count('Since 1998') == 1; T('Close')
T('More'); T('Make a copy'); T('Picture'); T('Draw on'); n = len(g.api.plates()[1].strokes); assert n == 2; T('Start again'); g.tap_label('Wipe'); g.check(); g.key('back'); g.key('back'); g.key('back')
g.restart(); assert 'Bookplate 1 of 2' in g.check(); g.key('down'); T('Print a sheet'); T('Close'); assert 'polyline' in str(g.file('Bookplate 1 Ana Robin of the Long Lane House sheet.html'))   # the first one kept its drawing
for f in range(1, 9):
    for m in range(1, 13): g.api.set(f, m); g.check()
T('More'); T('Delete'); g.tap_label('Delete'); assert len(g.api.plates()) == 1; g.restart(); T('More'); T('Delete'); g.tap_label('Delete'); assert 'Make a bookplate' in g.check()
print('bookplate: all checks pass')
