"""Offline test: people are added, linked and drawn; 24 of them still fit; a restart keeps all; the page prints."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
g.check(); g.type('The Mill at Low Water'); T('+ A book'); g.check(); assert '(Picture)' in g.texts()
def add(name, note=''):
    g.type(name); T('+ Person'); g.check()
    if note: g.type(note); g.tap(100, 200); g.check()
    g.key('back')
def link(a, kind, b, word=None):
    T(a); T('+ Link'); g.tap_label(b); g.check()
    if word: g.type(word)
    T(kind); g.check(); g.key('back')
for n in ('Ada', 'Bertil', 'Cora', 'Dov', 'Edda'): add(n, 'Keeps the ' + n + ' house')
link('Ada', 'husband', 'Bertil'); link('Ada', 'parent', 'Cora'); link('Cora', 'child', 'Bertil'); link('Dov', 'brother', 'Cora'); link('Edda', 'worker', 'Ada'); link('Edda', 'Something', 'Dov', 'godmother')
assert len(g.api.links()) == 6; link('Bertil', 'parent', 'Cora'); assert len(g.api.links()) == 6      # said twice, kept once
near = lambda n: sorted((str(x.p.name), str(x['is'])) for x in g.api.near(next(p for p in g.api.people().values() if p.name == n)).values())
assert near('Cora') == [('Ada', 'parent'), ('Bertil', 'parent'), ('Dov', 'sibling')], near('Cora')
assert ('Edda', 'worker') in near('Ada') and ('Ada', 'boss') in near('Edda')
g.restart(); T('The Mill'); assert len(g.api.people()) == 5 and near('Edda')[1] == ('Dov', 'godmother to them')
T('Picture'); g.check(); T('Family'); g.check(); T('Around'); g.check(); g.key('back')
for i in range(19): add('Person number %d of the long list' % i)
g.L.execute("local p, l = __TEST.api.people(), __TEST.api.links(); for i = 1, #p - 1 do l[#l + 1] = { a = p[1].id, b = p[i + 1].id, kind = ({ 'parent', 'friend', 'rival', 'partner', 'boss', 'other' })[i % 6 + 1], word = 'x' } end")
T('Picture'); g.tap_label('Everybody'); g.check(); g.key('down'); g.check(); T('Around'); [(g.key('down'), g.check()) for _ in range(4)]; T('Family'); g.check(); g.key('back')
T('More'); T('Print'); t = str(next(v for k, v in g.L.globals().files.items())); assert '<svg' in t and 'godmother: Edda' in t and 'Keeps the Ada house' in t; T('Close')
T('Ada'); T('Delete'); g.tap_label('Delete'); g.check(); assert len(g.api.people()) == 23 and all(l.a and l.b for l in g.api.links().values())
g.restart(); g.check(); T('The Mill'); T('More'); T('Delete'); g.tap_label('Delete'); assert '+ A book' in g.check() and not any(str(k).startswith('b1') for k in g.store.keys())
print('whoswho: all checks pass')
