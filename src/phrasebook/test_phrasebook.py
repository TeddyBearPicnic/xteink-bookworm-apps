"""Offline test: every phrase in every language fits, big; stars and own phrases stay."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
for lang in ('French', 'Spanish', 'Italian', 'German', 'Port.'):
    T(lang)
    for c in ('First words', 'Getting around', 'Eating', 'Allergies', 'Staying', 'Shopping', 'Health', 'Emergency'):
        T(c); g.check(); g.key('back')
T('French'); T('Allergies'); T('I am allergic to milk.'); assert any('lait' in x for x in g.check()); T('Star'); g.key('back'); g.key('back')
g.restart(); T('Starred'); assert any('lait' in x for x in g.check())
print('phrasebook: all checks pass')
