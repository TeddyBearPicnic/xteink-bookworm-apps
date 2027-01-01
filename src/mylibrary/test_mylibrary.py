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


g = run('{}')
assert 'No books yet' in g.texts(), g.texts()
g = run('''{ { id = 'a', title = 'Dracula', author = 'Bram Stoker', percent = 50, read_sec = 7200, sec = 7200 },
            { id = 'b', title = 'Emma', author = '', percent = 0, read_sec = 0, sec = 0 } }''')
t = g.texts()
assert 'Bram Stoker' in t and 'Unknown author' in ' '.join(t).replace('...', '') or 'Unknown' in ' '.join(t), t
g.tap_label('See as list')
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
g.tap_label('See as list')
g.tap(200, 150)
t = ' '.join(g.texts())
assert 'The story of number' in t, t
assert g.commands() < 950, g.commands()
print('my library tests passed')
