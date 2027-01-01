"""Make My Library's files from a folder of EPUBs.

    pip install pillow
    python tools/make_library.py "D:\\Books" E:\\XTApps\\mylibrary\\files

The first path is your EPUB folder (subfolders too), the second the app's folder on the reader's card (or any
folder, to look first). Everything is read from the books themselves: title, author, series, subjects, blurb,
cover, chapters and their length. Ratings and notes you made in the app are never touched.
"""
import argparse, html, io, os, posixpath, re, struct, sys, zipfile, zlib
import xml.etree.ElementTree as ET
from urllib.parse import unquote
from PIL import Image, ImageOps

SKIP = re.compile(r'(?i)^(cover|title page|copyright.*|contents|table of contents|dedication|praise.*|about the (author|publisher).*|also by.*|imprint|colophon|uncopyright)$')
CARRIED = {'fiction', 'general', 'novel', 'novels', 'literature'}          # subjects that say nothing


def local(e): return e.tag.rsplit('}', 1)[-1] if isinstance(e.tag, str) else ''
def every(root, name): return [e for e in root.iter() if local(e) == name]
def clean(s): return re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', html.unescape(s or '')))).strip()
def words(raw):
    t = re.sub(r'(?is)<(script|style|head)\b.*?</\1>', ' ', raw)
    return len(re.findall(r"\w[\w'’-]*", html.unescape(re.sub(r'<[^>]+>', ' ', t))))


def read_book(path):
    z = zipfile.ZipFile(path); names = set(z.namelist())
    opf = next(e.get('full-path') for e in every(ET.fromstring(z.read('META-INF/container.xml')), 'rootfile'))
    root, base = ET.fromstring(z.read(opf)), posixpath.dirname(opf)
    at = lambda href, b=base: posixpath.normpath(posixpath.join(b, unquote(href.split('#')[0])))
    one = lambda n: next((clean(e.text) for e in every(root, n) if clean(e.text)), '')
    items = {e.get('id'): e for e in every(root, 'item')}
    metas = every(root, 'meta')
    named = {m.get('name'): m.get('content') or '' for m in metas if m.get('name')}
    props = {}
    for m in metas:
        if m.get('property') and m.text: props.setdefault(m.get('property'), m.text.strip())
    series = named.get('calibre:series') or props.get('belongs-to-collection') or ''
    number = named.get('calibre:series_index') or props.get('group-position') or ''
    try: number = f'{float(number):g}'
    except ValueError: number = ''
    subjects = []
    for e in every(root, 'subject'):
        s = clean(e.text).split(' -- ')[0].split(',')[0][:18].strip()
        if s and s.lower() not in CARRIED and s not in subjects: subjects.append(s)
    spine = [at(items[e.get('idref')].get('href')) for e in every(root, 'itemref') if e.get('idref') in items]
    count = {f: words(z.read(f).decode('utf-8', 'replace')) if f in names else 0 for f in spine}
    # the chapters: the book's own contents, EPUB 3 first, then EPUB 2
    toc = []
    nav = next((i for i in items.values() if 'nav' in (i.get('properties') or '').split()), None)
    ncx = next((i for i in items.values() if (i.get('media-type') or '').endswith('ncx+xml')), None)
    try:
        if nav is not None:
            f = at(nav.get('href')); doc = z.read(f).decode('utf-8', 'replace')
            part = re.search(r'(?is)<nav\b[^>]*toc.*?</nav>', doc)
            for h, t in re.findall(r'(?is)<a\b[^>]*href="([^"]+)"[^>]*>(.*?)</a>', part.group(0) if part else doc): toc.append((clean(t), at(h, posixpath.dirname(f))))
        elif ncx is not None:
            f = at(ncx.get('href'))
            for p in every(ET.fromstring(z.read(f)), 'navPoint'):
                toc.append((clean(next(e.text for e in every(p, 'text'))), at(next(e.get('src') for e in every(p, 'content')), posixpath.dirname(f))))
    except (KeyError, StopIteration, ET.ParseError): toc = []
    starts = []
    for t, f in toc:
        if f in count and t and (not starts or starts[-1][1] != f): starts.append((t, f))
    chapters = []
    for k, (t, f) in enumerate(starts):
        a = spine.index(f); b = spine.index(starts[k + 1][1]) if k + 1 < len(starts) else len(spine)
        chapters.append((t, sum(count[x] for x in spine[a:max(b, a + 1)])))
    chapters = [c for c in chapters if c[1] > 0 and not SKIP.match(c[0])]
    cover = next((i for i in items.values() if 'cover-image' in (i.get('properties') or '')), None)
    if cover is None: cover = items.get(named.get('cover', ''))
    if cover is None: cover = next((i for i in items.values() if 'cover' in (i.get('href') or '').lower() and (i.get('media-type') or '').startswith('image')), None)
    pic = None
    if cover is not None and at(cover.get('href')) in names:
        try: pic = Image.open(io.BytesIO(z.read(at(cover.get('href'))))).convert('L')
        except Exception: pic = None                                      # an SVG or a damaged picture
    return dict(title=one('title') or os.path.splitext(os.path.basename(path))[0], author=one('creator') or 'Unknown', series=series,
                number=number, subjects=subjects[:2], blurb=one('description'), words=sum(count.values()), chapters=chapters, cover=pic)


def piece(cover, out, w=112, h=165):
    """A cover in black and white dots as a finished part of a PNG: for a page of 12, My Library puts three of them
    in one picture without working on the dots. 4 bytes: Adler-32 of the rows; then an IDAT chunk whose deflate
    data ends on a byte and looks back at nothing before it."""
    page = Image.new('1', (w, h), 1)
    page.paste(ImageOps.autocontrast(ImageOps.fit(cover, (110, h), Image.LANCZOS), cutoff=1).convert('1'), (1, 0))
    n, d = w // 8, page.tobytes()
    raw = b''.join(b'\0' + d[y * n:(y + 1) * n] for y in range(h))
    c = zlib.compressobj(9, zlib.DEFLATED, -15)
    z = c.compress(raw) + c.flush(zlib.Z_FULL_FLUSH)
    with open(out, 'wb') as f:
        f.write(struct.pack('>II', zlib.adler32(raw), len(z)) + b'IDAT' + z + struct.pack('>I', zlib.crc32(b'IDAT' + z)))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('books'); p.add_argument('out'); o = p.parse_args()
    found = []
    for d, _, fs in os.walk(o.books):
        for f in fs:
            if f.lower().endswith('.epub') and not f.startswith(('.', '_')):
                try: found.append(read_book(os.path.join(d, f)))
                except Exception as e: print(f'skipped {f}: {e}')
    if not found: sys.exit('No EPUBs could be read in that folder.')
    found.sort(key=lambda b: re.sub(r'^(the|a|an) ', '', b['title'].lower()))
    os.makedirs(o.out, exist_ok=True)
    tab = lambda s: re.sub(r'[\t\r\n]+', ' ', str(s))
    save = lambda n, t: open(os.path.join(o.out, n), 'w', encoding='utf-8', newline='\n').write(t)
    rows = []
    for f in os.listdir(o.out):                     # one description file for each book; the single blurbs.tsv of older versions goes
        if re.fullmatch(r'bl_\d+\.txt|blurbs\.tsv', f): os.remove(os.path.join(o.out, f))
    for k, b in enumerate(found, 1):
        i = f'{k:02d}'
        rows.append('\t'.join(map(tab, (i, b['title'], b['author'], b['series'], b['number'], ','.join(b['subjects']), '', b['words'], len(b['chapters'])))))
        if b['blurb']:
            t = b['blurb'] if len(b['blurb']) <= 900 else b['blurb'][:900].rsplit(' ', 1)[0] + ' ...'
            save(f'bl_{i}.txt', tab(t))
        save(f'ch_{i}.txt', ''.join(f'{tab(t)[:60]}\t{n}\n' for t, n in b['chapters']))
        for kind, size in (('cs', (48, 72)), ('cl', (150, 225)), ('cb', (170, 255))):
            f = os.path.join(o.out, f'{kind}_{i}.jpg')
            if b['cover']: ImageOps.autocontrast(ImageOps.fit(b['cover'], size, Image.LANCZOS), cutoff=1).save(f, quality=80)
            elif os.path.exists(f): os.remove(f)
        f = os.path.join(o.out, f'cp_{i}.bin')
        if b['cover']: piece(b['cover'], f)
        elif os.path.exists(f): os.remove(f)
    save('books.tsv', '\n'.join(rows) + '\n')
    print(f'{len(found)} books written to {o.out}')


if __name__ == '__main__': main()
