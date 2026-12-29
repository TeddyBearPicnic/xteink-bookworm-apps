"""Offline test: every document opens, the two detectives hold different halves, and the case can be solved."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(s if s in g.texts() else next(x for x in g.texts() if x.startswith(s)))
def count(): return len(g.api.docs())
g.check(); T('I am Detective A'); g.check(); a = list(g.api.docs().values())
T('Start over'); g.draw(); T('Start over') if 'Start this case again?' not in g.texts() else None
m = [v for v in g.draw() if str(v.s) == 'Start over'][-1]; g.tap(int(m.x) + 2, int(m.y) + 5); assert g.api.mode() == ''
T('I am Detective B'); b = list(g.api.docs().values()); assert set(a) & set(b) == {1, 2} and set(a) | set(b) == set(range(1, 13))
g.L.execute('store["case.txt"] = nil'); g = App(HERE); T = lambda s: g.tap_label(s if s in g.texts() else next(x for x in g.texts() if x.startswith(s)))
T('Solve it alone'); assert count() == 12
titles = ['Mrs Marrow', 'The guest', 'Weather', 'Under the', 'Mr Alder', 'Nell', "Tom's", 'A letter', "Priya's ticket", "Priya's message", 'Page one', 'From a diary']
for i, t in enumerate(titles):
    if i == 7: T('>')
    T(t); g.check(); assert g.api.screen() == 'doc'
    if '>' in g.texts(): T('>'); g.check()
    T('Back to the evidence')
g.restart(); assert 'all read' in g.check()
T('Accuse'); g.check(); T('Tom Marrow'); T('While it was'); T('To hide'); T('That is my answer'); assert any('2 of 3' in x for x in g.check()); T('Close')
T('Mr Alder'); T('That is my answer'); assert g.api.screen() == 'solved', g.texts(); g.check()
print('casefiles: all checks pass')
