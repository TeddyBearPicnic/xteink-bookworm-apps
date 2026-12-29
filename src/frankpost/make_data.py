"""Frankenstein cut into letters of about one sitting.
    python src/frankpost/make_data.py "Frankenstein.epub"      (the Standard Ebooks edition: public domain)"""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from epub import Book, paragraphs, parts, write
b = Book(sys.argv[1]); items = []
DATE = re.compile(r'^((?:[A-Z][\w. ]+, )?(?:Dec|March|July|August|September)\.? \d+\w\w)(?:, 17.*)?\.?$')
def letters(ps):
    cut, date = [], None
    for p in ps:
        m = DATE.match(p)
        if m: cut.append([m[1], []])
        elif not p.startswith('To Mrs. Saville') and cut: cut[-1][1].append(p)
    return cut
for n in range(1, 5):
    for d, ps in letters(paragraphs(b.section(f'letter-{n}'))): items.append(('Robert Walton to his sister', d, ps))
for n in range(1, 25):
    s = b.section(f'chapter-{n}'); [h.decompose() for h in s.find_all('h2')]; ps = paragraphs(s); end = []
    if n == 24:
        at = next(i for i, p in enumerate(ps) if p.startswith('August 26th')); at -= ps[at - 1].startswith('Walton'); end = letters(ps[at:]); ps = ps[:at]
    q = parts(ps, 9000)
    for j, x in enumerate(q): items.append(('The stranger\'s story', f'Chapter {n}' + (f', part {j + 1} of {len(q)}' if len(q) > 1 else ''), x))
    for d, ps in end: items.append(('Robert Walton to his sister', d, ps))
out = os.path.join(HERE, 'data'); os.makedirs(out, exist_ok=True); [os.remove(os.path.join(out, f)) for f in os.listdir(out)]
for i, (t, d, ps) in enumerate(items): write(f'{out}/f{i + 1:02d}.txt', ps)
open(f'{out}/index.tsv', 'w', encoding='utf-8', newline='\n').write(''.join(f'{t}\t{d}\n' for t, d, _ in items))
print(len(items), 'letters', sum(len(p) for i in items for p in i[2]), 'characters'); print([(d, sum(map(len, p))) for _, d, p in items])
