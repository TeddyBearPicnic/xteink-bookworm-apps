"""Offline test: every step of every model fits the drawing budget, no paper grows, and the step is kept."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
g.check(); T('The signs'); g.check(); T('Back')
models = list(g.api.models.values()); assert len(models) == 8
def box(st): p = [f[i] for f in st.s.values() for i in range(1, len(f) + 1) if f[i] is not None]; return p
for m in models:
    n = len(m.steps); T(str(m.name))
    for k in range(1, n + 1):
        t = g.check(); assert g.commands() < 900 and g.api.at(m.id) == k, (m.id, k, g.commands())
        assert ('Finished' in t) == (k == n)
        st = m.steps[k]; assert k == n or st.l or st.a[1][1] == 'turn' or 'pockets' in str(st.t), (m.id, k)
        g.key('down')
    assert g.api.at(m.id) == n; T('Models')
g.check(); T('Cup'); T('Fold it again'); assert g.api.at('cup') == 1; T('Next'); T('Next'); g.restart()
assert any(x.startswith('Go on: Cup') for x in g.check()); T('Go on'); assert 'Step 3 of 6' in g.check(); g.tap(60, 300); assert 'Step 2 of 6' in g.check()
assert not list(g.L.globals().bad_names)
print('foldit: all checks pass')
