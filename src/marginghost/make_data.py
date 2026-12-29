"""The pages of the haunted copy: passages of Wuthering Heights, chapter III, word for word.
    python src/marginghost/make_data.py "Wuthering Heights.epub"      (the Standard Ebooks edition: public domain)"""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from epub import Book, paragraphs, write
ps = paragraphs(Book(sys.argv[1]).section('chapter-3')); os.makedirs(HERE + '/data', exist_ok=True)
def cut(t, a, b): i = t.index(a); return t[i:t.index(b, i) + len(b)]
P = [[ps[1]], [ps[2]], [ps[3]], [cut(ps[4], 'In vapid', 'Catherines;')], [ps[5]], [ps[13]], [cut(ps[21], 'This time, I remembered', 'ice-cold hand!')], [cut(ps[21], 'The intense horror', 'on the moor!”')], [cut(ps[21], '“Begone!”', 'for twenty years!”')]]
for i, p in enumerate(P): write(f'{HERE}/data/p{i + 1}.txt', p); print(i + 1, sum(map(len, p)), p[-1][-90:])
