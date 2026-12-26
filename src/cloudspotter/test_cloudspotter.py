"""Offline test: the path reaches every cloud, each page fits, sightings are kept, dated and removed."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
g = App(HERE); T = lambda s: g.tap_label(next(x for x in g.texts() if x.startswith(s)))
def ways(at, found, depth=0):                            # follow every drawn choice
    for way in PATH[at]:
        T(way); t = g.check()
        if 'How to know it' in t: found.add(t[0])
        else: ways(way, found, depth + 1)
        g.key('back'); g.advance(400)
PATH = {'start': ['Wisps and', 'A sheet', 'Heaps or', 'Something odd'], 'Wisps and': ['Hooks', 'A straight'], 'A sheet': ['Thin', 'Grey', 'Dark', 'Low', 'All around'],
        'Heaps or': ['Separate', 'A huge', 'Many'], 'Many': ['Tiny', '1 to 3', 'Wider'], 'Something odd': ['Smooth', 'Pouches', 'A line', 'It is on']}
g.check(); T('Which cloud'); found = set(); ways('start', found); assert len(found) == 14, found
T('Back'); T('All clouds')
for k in range(3): g.check(); T('>') if k < 2 else None
T('Fog')
for k in range(14):
    t = g.check(); i = t.index('How to know it'); assert max(int(v.y) for v in g.draw() if str(v.s) not in ('Back', '<', '>', 'I saw it')) < 716, t[0]
    if t[0].startswith('Cirrostratus'): assert any('Never look' in x for x in t)
    if t[0].startswith('Cumulonimbus'): assert any('When you hear' in x for x in t)
    T('>')
g.type('Over the harbour'); T('I saw it'); g.check(); g.restart(); assert any('Last seen: Fog, today' in x for x in g.check())
T('My sky'); T('Fog'); assert 'Over the harbour' in g.check(); g.type('the 3rd'); T('Another day'); T('Close'); g.type('2026-08-14'); T('Another day'); assert '14 Aug 2026' in g.check()
g.type('A very long line about the wind and the light over the roofs, and what we said to each other when the first drops came down on the way home from the lake'); T('Over the'); g.check()
for k in range(9): T('About'); T('>'); g.type('word ' * 30); T('I saw it'); g.check()
g.restart(); T('My sky'); g.check(); T('>'); g.check(); T('Fog, 14 Aug'); T('Delete'); T('Delete'); g.check(); g.restart(); assert '9 skies in your album' in g.check()
print('cloudspotter: all checks pass')
