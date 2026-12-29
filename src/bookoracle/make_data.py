"""Candidate lines for the oracle: short whole sentences from public-domain novels (Standard Ebooks editions).
The 217 in data/lines.tsv were then chosen by hand: this writes data/candidates.tsv.
    python src/bookoracle/make_data.py FOLDER_WITH_THE_EPUBS"""
import glob, os, random, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'story'))
from epub import Book, clean
from bs4 import BeautifulSoup
BAD = re.compile(r"\b(kill|dead|death|die[ds]?|dying|blood|murder|suicid|hang|corpse|coffin|grave|knife|pistol|gun|slave|savage|negro|gips|gyps|jew|nigger|mad|idiot|wife|husband|sir|miss|mrs?|madam|aunt|uncle|chapter|drunk|devil|hell|vampire|Count|monster|whip|beat|struck|strangl|drown|kiss|naked|breast|girl|boy|he|she|his|her|him|hers|they|them|their|said|cried|replied|asked)\w*\b", re.I)
random.seed(7); out = []
for f in sorted(glob.glob(sys.argv[1] + '/*.epub')):
    title, author = os.path.basename(f)[:-5].split(', '); b = Book(f); got = set()
    for n in b.names:
        if not re.search(r'/text/(chapter|letter)-[\d-]+\.xhtml', n): continue
        for p in BeautifulSoup(b.z.read(n).decode('utf-8'), 'html.parser').find_all('p'):
            for s in re.findall(r'(?:^|(?<=[.!?”] )|(?<=“))([A-Z][^.!?“”;:]{24,108}[.!])(?=[ ”]|$)', clean(p.get_text())):
                w = s.split()
                if BAD.search(s) or re.search(r'\d|—|\(', s) or any(x[0].isupper() and not re.match(r"I\b", x) for x in w[1:]): continue
                if re.match(r'(And|But|So|Then|Which|That|This|These|Those|Here|Now|Well|Or|Nor) ', s) or not re.search(r'\b(you|your|will|must|shall|should|never|always|nothing|everything|every|time|heart|light|door|wait|begin|hope|good|better|best|enough|may|can|cannot|morning|night|road|home)\b', s): continue
                got.add(s)
    got = sorted(got); random.shuffle(got); print(title, len(got)); out += [f'{s}\t{title}\t{author}' for s in got[:90]]
os.makedirs(HERE + '/data', exist_ok=True); open(HERE + '/data/candidates.tsv', 'w', encoding='utf-8', newline='\n').write('\n'.join(out) + '\n')
