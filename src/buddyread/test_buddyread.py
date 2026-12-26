"""Offline test: notes go from one reader to another by file, by QR parts and by short code, and stay sealed."""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from uitest import App
def tap(g, s): g.tap_label(next(x for x in g.texts() if x.startswith(s)))
def start(g, title, friend, me):
    tap(g, '+ Start'); g.type(title); g.tap(60, 310); g.type(friend); g.tap(60, 394); g.type(me); g.tap(60, 478); tap(g, 'Start'); g.check()
def write(g, ch, text):
    tap(g, '+ Write'); g.type(str(ch)); g.tap(320, 40); g.type(text); tap(g, 'Write'); tap(g, 'Save'); g.check(); tap(g, 'Done')
a = App(HERE); a.check(); start(a, 'The Long Shore', 'Robin', 'Ana'); assert '(Send)' in a.check()
tap(a, 'My own notes'); LONG = 'Élodie knew it.\n\n' + 'The lamp was a clue, I think. ' * 45
write(a, 7, 'the lighthouse keeper did it!'); write(a, 2, LONG); write(a, 31, 'I gasped.')
a.restart(); tap(a, 'The Long'); tap(a, 'Send'); a.check(); tap(a, 'As a file'); tap(a, 'Close')
name = next(str(k) for k in a.L.globals().files); f = str(a.file(name)); assert 'lighthouse' not in f and 'clue' not in f and 'from Ana' in f

b = App(HERE, files={name: f}); start(b, 'the long shore', 'Ana', 'Robin'); tap(b, 'Get notes'); b.check(); tap(b, 'The Long Shore'); assert any('3 new notes from Ana' in x for x in b.check()); tap(b, 'Close')
assert not any('lighthouse' in str(v) for v in b.store.values())                       # not to be read on the card either
tap(b, 'Chapter 7'); assert any(x.startswith('Sealed until') for x in b.check()); tap(b, 'Close')
b.type('2'); b.tap(240, 150); tap(b, 'Chapter 7'); assert any(x.startswith('Sealed until') for x in b.check()); tap(b, 'Close')
tap(b, 'Chapter 2'); assert any('Élodie knew it.' in x for x in b.check()); b.key('back'); b.restart(); tap(b, 'the long'); assert '1 to open' not in b.check()
b.type('7'); b.tap(240, 150); assert '1 to open' in b.check(); tap(b, 'Chapter 7'); assert any('lighthouse keeper' in x for x in b.check()); b.key('back')
tap(b, 'Get notes'); tap(b, 'The Long Shore'); assert 'You had these already' in b.check(); tap(b, 'Close'); assert len(b.api.theirs()) == 3

# QR parts, in any order, in a text file; a missing part and a changed letter are noticed
a.tap_label(next(x for x in a.texts() if x.endswith('QR codes'))); parts = []
for i in range(13):
    a.check(); q = str(a.L.globals().qrtext)
    if q in parts: break
    parts.append(q); a.key('down')
assert 2 < len(parts) < 13 and all(len(p) < 300 for p in parts), len(parts)
for files, want in ({'x.txt': 'hello\n' + '\n\n'.join(reversed(parts))}, '3 notes'), ({'x.txt': parts[0]}, 'Part 2 of'), ({'a.txt': f, 'x.txt': parts[0]}, '3 notes'), ({'x.txt': f[:-20] + ('A' if f[-20] != 'A' else 'B') + f[-19:]}, 'Damaged'):
    c = App(HERE, files=files); start(c, 'The Long Shore', '', 'Cy'); tap(c, 'Get notes'); assert any(x.startswith(want) for x in c.check()), (want, c.texts())
tap(a, 'Done'); a.key('back'); a.restart(); tap(a, 'The Long'); tap(a, 'Get notes'); assert not any(x.startswith('from Ana') for x in a.check()); a.key('back')     # its own file is not offered

# short codes: one feeling is six letters; a wrong letter is noticed; long notes have none
note = lambda ch, t: a.L.table(ch=ch, text=t)
q = str(a.api.code_for(note(31, 'I gasped.'))); assert len(q) == 7
assert a.api.code_for(note(1, 'x' * 31)) is None and a.api.code_for(note(1, 'It was 4 of them')) is None
for ch in (1, 7, 40, 999):
    for t in ('I gasped.', "Don't trust the aunt, will you?"[:30], 'Did i miss it?'):
        code = str(a.api.code_for(note(ch, t))); r = a.api.read_code(code.lower().replace('0', 'o')); assert r.ch == ch and str(r.text).lower() == t.lower()
        flat = code.replace(' ', '')
        for k in range(len(flat)): assert a.api.read_code(flat[:k] + ('A' if flat[k] != 'A' else 'B') + flat[k + 1:]) is None
tap(b, 'Get notes'); b.type('ZZZ ZZZ'); tap(b, 'Type a'); assert 'That code does not add up' in b.check(); tap(b, 'Close')
b.type(str(b.api.code_for(b.L.table(ch=8, text='Watch the aunt.')))); tap(b, 'Type a'); assert any('1 new note' in x for x in b.check()); tap(b, 'Close'); assert 'Chapter 8' in b.check()
tap(b, 'More'); tap(b, 'Remove this'); b.tap_label('Remove'); assert '+ Start a book' in b.check() and len(b.L.globals().bad_names) == 0
print('buddyread: all checks pass')
