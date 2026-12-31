"""Offline test: a worry waits for the morning, is kept, planned or let go; the page for a hard night is always there."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(s if s in g.texts() else next(x for x in g.texts() if x.startswith(s)))
HELP = 'If it is too much tonight'
def at(d, h): g.L.execute('NOW.day, NOW.hour = %d, %d' % (d, h))
def helped():                                            # the page opens from here, and Back returns
    before = g.api.screen(); T(HELP); t = g.check(); assert any('someone you trust' in x for x in t) and any('crisis line' in x for x in t); assert not any(c.isdigit() for x in t for c in x); g.key('back'); assert g.api.screen() == before
at(24, 23); g.check(); helped()
g.type('The letter.'); T('Write a worry'); assert HELP in g.texts(); T(HELP); assert g.api.screen() == 'help'; g.key('back'); helped()   # also while writing, and the words are kept
T('Good night'); assert 'One worry is in the box.' in g.check() and not any('letter' in x for x in g.texts()); g.restart(); assert len(g.api.worries()) == 1
g.type('My knee.\n\n' + 'It clicks on the stairs. ' * 40); T('Write a worry'); T('Save'); T('Good night'); at(25, 6); assert 'Take one out' not in g.check()
at(25, 7); T('Take one out'); assert 'The letter.' in g.check(); helped(); T('Keep it'); g.check(); T('>'); g.check(); g.type('Ring the doctor'); T('Make a plan'); assert 'That is all of them' in g.check(); helped(); T('Close')
assert 'One worry is in the box.' in g.check(); T('Plans'); g.check(); helped(); g.tap(40, 110); g.restart(); assert any(w.done for w in g.api.worries().values())
T('Open the lid early'); T('Open it'); assert 'The letter.' in g.check(); T('Let it go'); m = [v for v in g.draw() if str(v.s) == 'Let it go'][-1]; g.tap(int(m.x) + 2, int(m.y) + 5)
g.check(); g.restart(); assert len(g.api.gone()) == 1 and not any('letter' in str(g.store[k]) for k in g.store)
T('Look back'); assert any('One worry let go' in x for x in g.check()); helped(); g.key('back'); T('Opens'); helped(); T('9 am'); g.restart(); assert 'Opens 9 am' in g.check()
g.type('   '); T('Write a worry'); T('Save'); assert len(g.api.worries()) == 1
for i in range(14):
    g.type('Worry number'); T('Write a worry' if g.api.screen() == 'home' else 'One more'); g.key('back')
g.check(); assert len(g.api.worries()) == 15
print('worrybox: all checks pass')
