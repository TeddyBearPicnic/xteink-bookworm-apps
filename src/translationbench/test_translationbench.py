"""Offline test: the example, typing, swap, words, a long Latin-1 file, reading, print, restart."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
g.check(); T('Try a poem'); g.check()
g.type('Tomorrow, at first light,\nwhen the fields turn white'); T('Yours'); assert 'Demain' in ' '.join(g.check()); T('Save'); g.check()
g.type('Tomorrow at dawn'); T('Another wording'); g.key('back'); T('Swap'); g.restart()      # Back keeps the words
T('Demain'); assert g.api.lines()[1][2] == 'Tomorrow at dawn' and 'Tomorrow, at' in g.api.lines()[1][3]
assert g.api.bare("L'aube,") == 'aube' and g.api.bare('«Élan»') == 'élan' and g.api.bare("don't") == "don't"
g.type('A note & more'); T('Note'); T('Cancel'); assert g.api.lines()[1][4] == ''
g.type('A note & more'); T('Note'); T('Save'); T('Words'); g.type('aube = dawn'); T('+ A word'); g.key('back'); assert 'aube: dawn' in g.check()
T('Next empty'); assert '2 of 8' in g.check(); T('Read'); g.check(); T('Only mine'); g.check(); g.key('back')
T('More'); T('Print both'); h = [str(g.file(str(k))) for k in g.L.globals().files][0]; assert '<sup>1</sup>' in h and 'A note &amp; more' in h and 'Tomorrow at dawn' in h
g.key('back'); g.key('back')
g.L.execute(r"files['long.txt'] = ('Un caf\233 noir. ' ):rep(6000)"); T('+ A text'); T('From a .txt'); g.check(); T('long.txt'); t = g.check(); assert any('It is a long one' in x for x in t); T('Close')
assert 'café' in g.api.lines()[1][1]; n = len(g.api.lines()); assert 300 < n <= 600
T('Read'); seen = 0
for k in range(80): g.key('down'); g.check()
for k in range(80): g.key('up')
g.check(); g.key('back'); g.key('back'); g.restart(); assert any(x == '1 of 8 lines' for x in g.check())
T('long'); T('More'); T('Delete this'); g.tap_label('Delete'); assert any('1 text on' in x for x in g.check())
print('translationbench: all checks pass')
