"""Plain paragraphs from a Standard Ebooks epub (public-domain texts, CC0 editions)."""
import re, zipfile
from bs4 import BeautifulSoup

def clean(s):
    s = s.replace('\ufeff', '').replace('\u2060', '').replace('\u200a', '').replace('\u00a0', ' ').replace('\u2009', ' ').replace('\u202f', ' ').replace('\u2011', '-').replace('\u2e3a', '\u2014\u2014')
    return re.sub(r'\s+', ' ', s).strip()

class Book:
    def __init__(self, path): self.z = zipfile.ZipFile(path); self.names = self.z.namelist()
    def section(self, name):
        n = next(x for x in self.names if x.endswith(f'/text/{name}.xhtml'))
        s = BeautifulSoup(self.z.read(n).decode('utf-8'), 'html.parser').section
        for a in s.select('a[epub\\:type="noteref"], a[role="doc-noteref"]'): a.decompose()
        return s

def paragraphs(node):
    out = []
    for p in node.find_all(['p', 'h2', 'h3', 'h4']):
        for br in p.find_all('br'): br.replace_with(' / ' if False else ' ')
        t = clean(p.get_text())
        if t: out.append(t)
    return out

def parts(ps, most=7500):
    """long pieces in parts of about the same length, cut between paragraphs"""
    total = sum(map(len, ps)); n = max(1, round(total / most + .3)); out, cur, size = [], [], 0
    for p in ps:
        if cur and len(out) < n - 1 and size + len(p) / 2 > total / n: out.append(cur); cur, size = [], 0
        cur.append(p); size += len(p)
    return out + [cur]

def write(path, ps):
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        for p in ps:
            first = True
            while p:
                cut = len(p)
                while len(p[:cut].encode()) > 1900: cut -= 50
                f.write(('' if first else '\\') + p[:cut] + '\n'); p = p[cut:]; first = False
