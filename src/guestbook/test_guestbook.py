"""Offline test: a guest draws, signs and leaves a line, and the page stays."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
g.check(); T('Sign the book'); g.stroke([(200 + i * 2, 200 + i % 9) for i in range(40)])
g.type('Robin'); T('Your name'); g.type('Best soup & <bread>'); T('A line'); g.check(); T('Done'); assert any('Robin' in x for x in g.check()); T('Close')
g.restart(); T('Read'); assert 'Robin' in g.check()
g.key('back'); T('Sign the book'); T('Cancel'); g.check()
# e-ink: nothing is drawn again when nothing changed, and a drawn line loses its corners but keeps its ends
g.L.execute("INV = 0; ctx.invalidate = function() INV = INV + 1 end"); g.draw()
f = g.L.eval("function(ph, x, y, ge) return on_input(ctx, { type = 'pointer', phase = ph, x = x, y = y, gesture = ge }) end")
f('down', 240, 4, None); f('up', 240, 4, 'tap'); assert g.L.eval('INV') == 0
s = g.L.eval("(function() local s = __TEST.api.U.smooth({ w = 3, 0, 0, 40, 60, 80, 80, 120, 60, 160, 0 }); return #s .. ' ' .. s[1] .. ' ' .. s[#s - 1] .. ' ' .. s[#s] end)()").split(); assert int(s[0]) > 14 and s[1:] == ['0', '160', '0'], s

print('guestbook: all checks pass')
