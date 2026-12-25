"""Offline test: chords sit over the words, move with the key, and have a shape."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE, files={'Mine.cho': '{title: Mine}\n[C]One [Am7]two [F/G]three [Weird]four\nno chords here\n' + '[G]la la\n' * 80})
T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
if not any(x == 'Mine' for x in g.check()): T('Add files'); g.key('back')
T('Mine'); t = g.check(); assert 'Am7' in t and 'Weird' in t
T('Key'); T('Up a step'); T('Close'); t = g.check(); assert 'Bbm7' in t and 'C#' in t, t
g.restart(); T('Mine'); assert 'Bbm7' in g.check(); T('Chords'); g.check(); g.key('back'); g.key('back')
for s in ('Amazing', 'Scarborough', 'Auld'):
    T(s); T('Key')
    for k in range(11):
        T('Up a step'); T('Close'); T('Chords'); t = g.check(); assert not any('no shape' in x for x in t), t; g.key('back'); T('Key')
    T('Close'); g.key('back')
print('songbook: all checks pass')
