"""Dracula cut into its diary entries, letters and cuttings, in the order of their dates.
    python src/draculadays/make_data.py "Dracula.epub"      (the Standard Ebooks edition: public domain)"""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from epub import Book, clean, paragraphs, parts, write
MON = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December']; M = '|'.join(MON)
DATE = re.compile(rf'(?:(\d{{1,2}})(?:\s?[–-]\s?\d{{1,2}})? ({M})|({M}) (\d{{1,2}}))')
START = re.compile(rf'^“?(?:\d{{1,2}}(?:\s?[–-]\s?\d{{1,2}})? (?:{M})|(?:{M}) \d{{1,2}})\b')
def day(t):
    m = DATE.search(t)
    return (MON.index(m[2] or m[3]) + 1, int(m[1] or m[4])) if m else None
b = Book(sys.argv[1]); items, last, who = [], (5, 3), ''
for n in range(1, 28):
    s = b.section(f'chapter-{n}'); heads = [clean(p.get_text()) for p in (s.header.find_all('p') if s.header else [])]
    for k, block in enumerate(s.find_all('blockquote', recursive=False)):
        ps = paragraphs(block)
        if (block.get('epub:type') or '').endswith('diary-entry'): title = heads[0] if heads else who
        else: title, ps = ps[0], ps[1:]
        title = title.replace('—continued', '').replace(' continued', '').rstrip('.'); who = title
        cut, demeter = [[]], title.startswith('Cutting')
        for i, p in enumerate(ps):
            if sum(map(len, cut[-1])) > 90 and START.match(p) and not p.startswith('June 12') and not p.startswith('“') and not (demeter and not p.startswith('9 August')): cut.append([])
            cut[-1].append(p)
        for c in cut:
            d = day(title) if title.startswith(('Cutting', 'The ', 'Telegram, Oct')) and c is cut[0] else None
            d = d or next((day(p[:60]) for p in c[:2] if START.match(p)), None) or next((day(p) for p in c[:4] if len(p) < 90 and day(p)), None) or last
            last = d; items.append([d, len(items), title, c])
epi = paragraphs(b.section('epilogue')); items.append([(11, 7), len(items), 'Note, seven years after', [p for p in epi if p.lower() not in ('note', 'epilogue')]])
items.sort(key=lambda x: (x[0], x[1]))
out = os.path.join(HERE, 'data'); os.makedirs(out, exist_ok=True); [os.remove(os.path.join(out, f)) for f in os.listdir(out)]
import datetime; first = datetime.date(1893, 5, 3); idx = []; n = 0
for d, _, title, ps in items:
    pp = parts(ps)
    for j, q in enumerate(pp):
        n += 1; f = f'd{(n + 1) // 2:03d}.txt'; write(os.path.join(out, 'x'), q)          # a package holds 128 files at most: two pieces to a file
        with open(os.path.join(out, f), 'a', encoding='utf-8', newline='\n') as h: h.write(('=\n' if n % 2 == 0 else '') + open(os.path.join(out, 'x'), encoding='utf-8').read())
        idx.append(f'{(datetime.date(1893, *d) - first).days}\t{d[1]}\t{d[0]}\t{title}\t{j + 1 if len(pp) > 1 else ""}\t{len(pp) if len(pp) > 1 else ""}\t{f}\t{2 - n % 2}')
open(os.path.join(out, 'index.tsv'), 'w', encoding='utf-8', newline='\n').write('\n'.join(idx) + '\n')
os.remove(os.path.join(out, 'x')); print(len(items), 'entries', n, 'pieces', sum(len(p) for i in items for p in i[3]), 'characters')
