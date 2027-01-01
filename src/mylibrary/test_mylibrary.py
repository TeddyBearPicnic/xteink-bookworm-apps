"""My Library without a list from a computer: the shelf is filled from the reader's own records."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
from harness import Game

BOOKS = r'''
BB = %s
ctx.reader = { all_books = function() return BB end, books = function() return BB end, current = function() return BB[1] end,
  summary = function() return {} end, days = function() return {} end, book_days = function() return {} end, cover = function() return nil end }
'''


def run(books):
    return Game(HERE, before_load=lambda g: g.L.execute(BOOKS % books))


def to_list(g):
    g.tap_label('View: 12'); g.tap_label('List'); g.draw()


g = run('{}')
g.no_err()
assert 'No books yet' in g.texts(), g.texts()
g = run('''{ { id = 'a', title = 'Dracula', author = 'Bram Stoker', percent = 50, read_sec = 7200, sec = 7200 },
            { id = 'b', title = 'Emma', author = '', percent = 0, read_sec = 0, sec = 0 } }''')
t = g.texts()
assert 'Dracula' in t and 'Emma' in t and any(x.startswith('Bram') for x in t) and any(x.startswith('Unk') for x in t), t
to_list(g)
t = g.texts()
assert any('2 h left' in x for x in t), t
g.tap(200, 150)
t = g.texts()
assert '50%' in t and 'left' in t and 'started' in t, t
g.key('back'); g.tap_label('Emma')
t = g.texts()
assert 'Emma' in t and '-' in t and not any('about' in x and 'min' in x for x in t), t

# a big library: 260 books with their descriptions in files of their own
g = Game(HERE, before_load=lambda g: g.L.execute('''
local rows = {}
for i = 1, 260 do
  local id = string.format('%02d', i)
  rows[i] = table.concat({ id, 'Book number ' .. id, 'Writer ' .. (i % 40), '', '', 'Novel', 'cozy', '90000', '20' }, '\\t')
  store['bl_' .. id .. '.txt'] = 'The story of number ' .. id .. '.'
end
store['books.tsv'] = table.concat(rows, '\\n')
'''))
to_list(g)
g.tap(200, 150)
t = ' '.join(g.texts())
assert 'The story of number' in t, t
assert g.commands() < 950, g.commands()

# the walls: 4, 6 or 12 covers a page, never more than 8 pictures decoded at once, each book opened by its own cover
SHEET = '''
alive, most, pngs, png = 0, 0, 0, {}
for i = 1, 260 do local id = string.format('%02d', i); for _, k in ipairs({ 'cs_', 'cl_', 'cb_' }) do store[k .. id .. '.jpg'] = k .. id end end
ctx.image = ctx.image or {}
ctx.image.decode = function(_, d)
  alive = alive + 1; if alive > most then most = alive end
  assert(alive <= 8, 'too many pictures')
  if d:sub(2, 4) == 'PNG' then pngs = pngs + 1; png[pngs] = d end
  return { key = d, width = 110, height = 165, release = function() alive = alive - 1 end }
end
'''
ROWS = '''
local rows = {}
for i = 1, 260 do local id = string.format('%02d', i); rows[i] = table.concat({ id, 'Book ' .. string.format('%03d', i), 'Writer', '', '', 'Novel', 'cozy', '90000', '20' }, '\\t') end
store['books.tsv'] = table.concat(rows, '\\n')
'''
import io, zlib, struct
from PIL import Image, ImageChops
def cover_of(i):
    im = Image.new('1', (112, 165), 1)
    for k in range(9):
        if i >> k & 1: im.paste(0, (4 + 12 * k, 10, 12 + 12 * k, 150))
    return im
def piece(im):
    d = im.tobytes(); raw = b''.join(b'\0' + d[y * 14:y * 14 + 14] for y in range(165)); c = zlib.compressobj(9, zlib.DEFLATED, -15)
    z = c.compress(raw) + c.flush(zlib.Z_FULL_FLUSH)
    return struct.pack('>II', zlib.adler32(raw), len(z)) + b'IDAT' + z + struct.pack('>I', zlib.crc32(b'IDAT' + z))
def pieces(g):
    for i in range(1, 261): g.L.globals().store['cp_%02d.bin' % i] = piece(cover_of(i)).decode('latin-1')
def strict(png):
    b = png.encode('latin-1'); at = 8; data = b''
    while at < len(b):
        n, = struct.unpack('>I', b[at:at + 4]); assert zlib.crc32(b[at + 4:at + 8 + n]) == struct.unpack('>I', b[at + 8 + n:at + 12 + n])[0]
        if b[at + 4:at + 8] == b'IDAT': data += b[at + 8:at + 8 + n]
        at += 12 + n
    zlib.decompress(data)                            # the whole check number has to fit
    im = Image.open(io.BytesIO(b)); im.load(); return im
for layers in ('true', 'false'):                     # with the 12-a-page pieces, and without them
    g = Game(HERE, before_load=lambda g: (g.L.execute(ROWS + SHEET), pieces(g) if layers == 'true' else None), encoding='latin-1')
    for n, where in ((12, [(20, 150), (460, 150), (20, 690), (460, 690)]), (4, [(100, 200), (400, 200), (100, 600), (400, 600)]), (6, [(60, 200), (400, 200), (60, 600), (400, 600)])):
        now = [x for x in g.texts() if x.startswith('View: ')][0]
        g.tap_label(now); t = g.texts()
        assert '4 covers' in t and '6 covers' in t and '12 covers' in t and 'List' in t, t
        g.tap_label('%d covers' % n); t = g.texts()
        assert 'View: %d' % n in t and '1/%d' % -(-260 // n) in t, (n, t)
        assert sum(x.startswith('Book ') or x.startswith('Boo') for x in t) >= (n if layers == 'true' else min(n, 8)), t
        cols = {12: 4, 4: 2, 6: 3}[n]; first = [1, cols, n - cols + 1, n]
        for (x, y), b in zip(where, first):
            g.draw(); g.tap(x, y); t = ' '.join(g.texts()); assert 'Book %03d' % b in t, (n, x, y, b, t); g.key('back')
        g.tap_label('Next >'); t = g.texts()
        assert '2 / %d' % -(-260 // n) in t and 'Menu' in t and 'Shelf' not in t and not any(x.startswith('View') for x in t), t      # one small bar
        g.draw(); g.tap(where[3][0], where[3][1]); t = ' '.join(g.texts()); assert 'Book %03d' % (2 * n) in t, (n, t); g.key('back')
        assert '2 / %d' % -(-260 // n) in g.texts()
        g.tap_label('Menu'); assert 'View: %d' % n in g.texts(); g.tap_label('Next >')
        g.no_err(); assert g.commands() < 950
        g.tap_label('Menu')
    assert g.g.most <= 8, g.g.most
    if layers == 'true':
        seen = [strict(x) for x in g.g.png.values()]
        assert len(seen) >= 8 and {x.size for x in seen} == {(112, 2 * 198 + 165), (112, 2 * 248 + 165)}, [x.size for x in seen]
        for k, x in enumerate(seen[:4]):             # page 1: books 1-12, four columns
            for n in range(3): assert ImageChops.difference(x.crop((0, n * 198, 112, n * 198 + 165)).convert('L'), cover_of(1 + k + 4 * n).convert('L')).getbbox() is None, (k, n)
            assert x.crop((0, 165, 112, 198)).convert('L').getextrema() == (255, 255)
    g.g.on_leave(); assert g.g.alive == 0, g.g.alive

# filters, reading a book from its cover, hold for its page, and the shelf kept for the way back
FILT = """
local function row(id, t, a, k) return table.concat({ id, t, a, '', '', 'Tag' .. id, '', '90000', '20', k }, '\\t') end
store['books.tsv'] = table.concat({ row('01', 'Comet', 'Carl Sagan', 'Nonfiction'), row('02', 'Contact', 'Carl Sagan', 'Novel'), row('03', 'Emma', 'Jane Austen', 'Classic'),
  row('04', 'Letters', 'Kurt Vonnegut', 'Nonfiction'), row('05', 'Slaughterhouse-Five', 'Kurt Vonnegut', 'Novel'), row('06', 'Slaughterhouse-Five', 'Barrons', 'Nonfiction') }, '\\n')
store['ids.tsv'] = '01\\te2_comet\\n04\\te2_letters'
opened, home, toasts = {}, false, 0
ctx.dialog = ctx.dialog or {}; ctx.dialog.toast = function() toasts = toasts + 1 end
ctx.system = { open = function(_, w, o) opened[#opened + 1] = w .. ':' .. (o and o.id or ''); if o and o.id == 'bad' then error('no book') end return true end,
  is_home = function() return home end, set_home = function(_, f) home = true; f(ctx, true) end, clear_home = function() home = false end }
ctx.reader = { library = function(_, o) return { { id = 'e2_notes', title = 'Slaughterhouse-Five (Barrons Book Notes)', author = 'Barrons' }, { id = 'e2_sf', title = 'Slaughterhouse-Five: A Novel', author = 'Kurt Vonnegut' } } end,
  all_books = function() return {} end, books = function() return {} end, current = function() end, summary = function() return {} end, days = function() return {} end, book_days = function() return {} end, cover = function() end }
"""
g = Game(HERE, before_load=lambda g: g.L.execute(FILT))
op = lambda: list(g.g.opened.values())
count = lambda: [int(x.split(' ')[0]) for x in g.texts() if 'tap reads' in x][0]
books = lambda: sorted({x for x in g.texts() if x in ('Comet', 'Contact', 'Emma', 'Letters') or x.startswith('Slaugh') and '...' not in x})
assert count() == 6, books()
g.no_err()
g.tap_label('Type'); t = g.texts()
assert 'Nonfiction (3)' in t and 'Novel (2)' in t and 'Classic (1)' in t and 'All types (6)' in t and 'Not started (6)' in t, t
g.tap_label('Nonfiction (3)'); assert count() == 3 and 'Nonfiction' in g.texts(), books()
g.tap_label('Author'); t = g.texts()
assert 'Carl Sagan (1)' in t and 'Kurt Vonnegut (1)' in t and not any('Austen' in x for x in t), t
g.tap_label('Carl Sagan (1)'); assert books() == ['Comet'] and 'Sagan' in g.texts(), books()
g.tap(40, 200); assert op() == ['book:e2_comet'], op()
g.restart(); assert books() == ['Comet'], books()                       # as it was left
g.tap_label('Nonfiction'); g.tap_label('Clear all'); assert count() == 6
n = len(op()); to_list(g); g.tap_label('Letters'); assert op()[n:] == ['book:e2_letters'], op()
r = [x for x in g.draw() if str(x.s).startswith('Slaugh')]; n = len(op())
for x in r: g.tap(int(x.x) + 3, int(x.y) + 5)
assert op()[n:] == ['book:e2_sf', 'book:e2_notes'] or op()[n:] == ['book:e2_notes', 'book:e2_sf'], op()      # two books of one name: each its own
n = len(op()); g.tap_label('Emma'); assert g.g.toasts == 1 and 'Open book' in g.texts() and len(op()) == n, g.texts()     # unknown to the reader: its page
g.key('back'); assert count() == 6
x, y = g.recs()['Comet']; n = len(op())
g.L.execute("on_input(ctx, {type='pointer', phase='down', x=%d, y=%d}); on_input(ctx, {type='pointer', phase='hold', x=%d, y=%d}); on_input(ctx, {type='pointer', phase='up', gesture='long', x=%d, y=%d})" % ((x + 3, y + 5) * 3))
assert 'Open book' in g.texts() and len(op()) == n, g.texts()
g.tap_label('Open book'); assert op()[-1] == 'book:e2_comet'
g.tap_label('More'); g.tap_label('Home screen: off'); assert g.g.home and 'Home screen: My Library' in g.texts()
g.tap_label('Files'); assert op()[-1] == 'files:'
g.tap_label('Home screen: My Library'); assert not g.g.home
g.tap_label('Shelf'); g.tap_label('Apps'); assert op()[-1] == 'apps:', op(); g.no_err(); g.key('back'); g.no_err()
print('my library tests passed')
