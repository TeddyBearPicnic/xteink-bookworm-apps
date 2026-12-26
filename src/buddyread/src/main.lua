-- Buddy Read (MIT): two friends, one book. Notes by chapter travel sealed, in a file, in QR codes or (one
-- small note) in a short code to type, and each opens only when its chapter has been read.
-- books.txt: the books; b<id>m.txt: my notes; b<id>f.txt: the friend's notes, kept scrambled.
local U = require('ui')
local W, H = kit.W, kit.H
local books, me = {}, { id = '', name = '' }        -- book: { id, title, friend, at, day }
local book, mine, theirs = nil, {}, {}               -- mine: { ch, text, day }; theirs: { ch, from, day, open, sealed }
local note, letter, found, form = nil, nil, nil, nil
local qr, qr_of = nil, nil
local QUICK = { 'I gasped.', 'I laughed out loud.', 'I cried a little.', 'I did not see that coming.', 'I have a theory.', 'This is my favourite chapter so far.',
  'There is someone here I do not trust.', 'Stay with it, it gets better.', 'I had to read it twice.', 'Call me when you get here.' }

------------------------------------------------------------------ sealing: a checksum, a scramble, letters that travel well

local function sum(s)
  local h = 0x811c9dc5
  for i = 1, #s do h = ((h ~ s:byte(i)) * 0x01000193) & 0xffffffff end
  return h
end
local function scramble(s, key)                      -- the same step seals and opens
  local o, k = {}, key & 0x7fffffff
  for i = 1, #s do k = (k * 1103515245 + 12345) & 0x7fffffff; o[i] = string.char(s:byte(i) ~ ((k >> 16) & 255)) end
  return table.concat(o)
end
local B64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_'
local B64N = {}
for i = 1, 64 do B64N[B64:byte(i)] = i - 1 end
local function b64(s)
  local o = {}
  for i = 1, #s, 3 do
    local a, b, c = s:byte(i, i + 2)
    local n = (a << 16) | ((b or 0) << 8) | (c or 0)
    for k = 0, c and 3 or b and 2 or 1 do local v = (n >> (18 - 6 * k)) & 63; o[#o + 1] = B64:sub(v + 1, v + 1) end
  end
  return table.concat(o)
end
local function unb64(s)
  local o, n, bits = {}, 0, 0
  for i = 1, #s do
    local v = B64N[s:byte(i)]
    if not v then return nil end
    n = ((n << 6) | v) & 0xffffff; bits = bits + 6
    if bits >= 8 then bits = bits - 8; o[#o + 1] = string.char((n >> bits) & 255) end
  end
  return table.concat(o)
end
local function seal(s) local k = sum(s); return ('%08x'):format(k), b64(scramble(s, k)) end
local function unseal(key, data)
  local k = tonumber(key, 16)
  local raw = k and unb64(data)
  local s = raw and scramble(raw, k)
  return s and sum(s) == k and s or nil
end

-- the short code: check (3 letters), kind (1), chapter (2), then a letter of code for each letter of the note
local CROCK, SAY = '0123456789ABCDEFGHJKMNPQRSTVWXYZ', " abcdefghijklmnopqrstuvwxyz.,?!'"
local SHORT = 30
local function mix(list, key, dir)
  local o, k = {}, key * 7919 + 13
  for i, v in ipairs(list) do k = (k * 1103515245 + 12345) & 0x7fffffff; o[i] = (v + dir * ((k >> 16) & 31)) & 31 end
  return o
end
local function check(list) local h = sum(table.concat(list, ',')); return (h ~ (h >> 15)) & 0x7fff end
local function code_for(n)
  local body, q = { 31, n.ch >> 5 & 31, n.ch & 31 }, nil
  for i, s in ipairs(QUICK) do if s == n.text then q = i end end
  if q then body[1] = q - 1
  else
    local t = n.text:lower():gsub('%s+', ' ')
    if #t > SHORT or t == '' then return nil end
    for c in t:gmatch('.') do local i = SAY:find(c, 1, true); if not i then return nil end; body[#body + 1] = i - 1 end
  end
  local k = check(body)
  local all = { k >> 10 & 31, k >> 5 & 31, k & 31 }
  for _, v in ipairs(mix(body, k, 1)) do all[#all + 1] = v end
  local o = {}
  for i, v in ipairs(all) do o[#o + 1] = CROCK:sub(v + 1, v + 1); if i % 3 == 0 and i < #all then o[#o + 1] = ' ' end end
  return table.concat(o)
end
local function read_code(s)
  s = s:upper():gsub('[^%w]', ''):gsub('O', '0'):gsub('[IL]', '1'):gsub('U', 'V')
  local v = {}
  for c in s:gmatch('.') do v[#v + 1] = CROCK:find(c, 1, true) - 1 end
  if #v < 6 or #v > SHORT + 6 then return nil end
  local k = v[1] << 10 | v[2] << 5 | v[3]
  local body = mix({ table.unpack(v, 4) }, k, -1)
  if check(body) ~= k then return nil end
  local ch = body[2] << 5 | body[3]
  if body[1] ~= 31 then return QUICK[body[1] + 1] and { ch = ch, text = QUICK[body[1] + 1] } or nil end
  local o = {}
  for i = 4, #body do o[#o + 1] = SAY:sub(body[i] + 1, body[i] + 1) end
  return { ch = ch, text = (table.concat(o):gsub('^%l', string.upper):gsub('%f[%w]i%f[%W]', 'I')) }
end

------------------------------------------------------------------ keeping

local function save()
  local r = { { 'M', me.id, me.name } }
  for _, b in ipairs(books) do r[#r + 1] = { 'B', b.id, b.title, b.friend, b.at, b.day } end
  U.save('books.txt', r)
end
local function save_mine() local r = {}; for i, n in ipairs(mine) do r[i] = { n.ch, n.day, n.text } end; U.save('b' .. book.id .. 'm.txt', r) end
local function save_theirs(b, list) local r = {}; for i, n in ipairs(list) do r[i] = { n.ch, n.from, n.day, n.open and 1 or 0, n.key, n.data } end; U.save('b' .. b.id .. 'f.txt', r) end
local function sort(l) table.sort(l, function(a, b) if a.ch ~= b.ch then return a.ch < b.ch end return a.pos < b.pos end) end
local function load_theirs(b)
  local l = {}
  for i, f in ipairs(U.rows('b' .. b.id .. 'f.txt')) do l[i] = { ch = tonumber(f[1]) or 1, from = f[2], day = tonumber(f[3]) or 0, open = f[4] == '1', key = f[5], data = f[6], pos = i } end
  return l
end
local function open_book(b)
  book, mine, theirs = b, {}, load_theirs(b)
  for i, f in ipairs(U.rows('b' .. b.id .. 'm.txt')) do mine[i] = { ch = tonumber(f[1]) or 1, day = tonumber(f[2]) or 0, text = f[3] or "", pos = i } end
end
local function words(n) return unseal(n.key, n.data) or 'This note was damaged and cannot be read.' end
local function counts(b, l) local wait, ready = 0, 0; for _, n in ipairs(l) do if not n.open then if n.ch <= b.at then ready = ready + 1 else wait = wait + 1 end end end return wait, ready end
local function add(from, list)                       -- new notes from the friend; a note that is here already is passed over
  local have, new = {}, 0
  for _, n in ipairs(theirs) do have[n.ch .. '.' .. n.key] = true end
  for _, n in ipairs(list) do
    local key, data = seal(n.text)
    if not have[n.ch .. '.' .. key] then
      have[n.ch .. '.' .. key] = true; new = new + 1
      theirs[#theirs + 1] = { ch = n.ch, from = from, day = U.today(), open = false, key = key, data = data, pos = #theirs + 1 }
    end
  end
  sort(theirs); for i, n in ipairs(theirs) do n.pos = i end
  save_theirs(book, theirs)
  return new
end

------------------------------------------------------------------ the parcel: all my notes as one text, whole or in parts

local function esc(s) return (s:gsub('\\', '\\\\'):gsub('\n', '\\n'):gsub('\t', ' ')) end
local function unesc(s) return (s:gsub('\\(.)', function(c) return c == 'n' and '\n' or c end)) end
local function parcel()
  local r = { table.concat({ 'A', me.id, esc(me.name), esc(book.title) }, '\t') }
  for _, n in ipairs(mine) do r[#r + 1] = table.concat({ 'N', n.ch, esc(n.text) }, '\t') end
  return table.concat(r, '\n')
end
local function parts(size)
  local key, data = seal(parcel())
  local n = math.max(1, (#data + size - 1) // size)
  local o = {}
  for i = 1, n do o[i] = ('BR1.%s.%d.%d.%s.'):format(key, i, n, data:sub((i - 1) * size + 1, i * size)) end
  return o
end
local function unpack_parcel(s)
  local p = { notes = {} }
  for l in s:gmatch('[^\n]+') do
    local f = {}
    for x in (l .. '\t'):gmatch('([^\t]*)\t') do f[#f + 1] = unesc(x) end
    if f[1] == 'A' then p.id, p.from, p.title = f[2], f[3], f[4] elseif f[1] == 'N' and tonumber(f[2]) then p.notes[#p.notes + 1] = { ch = tonumber(f[2]), text = f[3] or '' } end
  end
  return p.title and p or nil
end
local function look_in_folder()                      -- every parcel in the text files of the app's folder
  local set, order = {}, {}
  for _, name in ipairs(U.files({ 'txt' })) do
    for id, i, total, data in U.fread(name):gmatch('BR1%.(%x+)%.(%d+)%.(%d+)%.([%w_%-%s]+)%.') do
      local s = set[id .. '.' .. total]               -- the whole file and the codes of the same notes may both be there
      if not s then s = { n = tonumber(total), file = name, key = id }; set[id .. '.' .. total] = s; order[#order + 1] = s end
      s[tonumber(i)] = data:gsub('%s', '')
    end
  end
  local out, bad, whole = { own = 0 }, {}, {}
  for _, s in ipairs(order) do
    local key, missing = s.key, nil
    if s.n >= 1 and s.n < 1000 then
      for i = 1, s.n do if not s[i] then missing = missing or i end end
      if missing then bad[#bad + 1] = { key = key, file = s.file, bad = 'Part ' .. missing .. ' of ' .. s.n .. ' is missing' }
      else
        local t = unseal(key, table.concat(s, '', 1, s.n))
        local p = t and unpack_parcel(t)
        if not p then bad[#bad + 1] = { key = key, file = s.file, bad = 'Damaged. Ask for it once more' }
        elseif whole[key] then p = nil
        elseif p.id == me.id then out.own, whole[key] = out.own + 1, true
        else whole[key], out[#out + 1] = true, p end
      end
    end
  end
  for _, q in ipairs(bad) do if not whole[q.key] then out[#out + 1] = q end end
  return out
end

------------------------------------------------------------------ pictures

-- an envelope in 120 x 80; kind: 'sealed' | 'ready' | 'open'
local function envelope(gg, x, y, s, kind, ch)
  local d = U.pen(gg, x, y, s)
  if kind == 'open' then
    d.white({ 4, 30, 60, 2, 116, 30, 116, 78, 4, 78 }, 2)
    d.box(18, 14, 84, 50, 2, 2); for i = 0, 2 do d.line({ 28, 24 + i * 8, 92 - i * 12, 24 + i * 8 }, 2) end
    d.white({ 4, 30, 60, 58, 116, 30, 116, 78, 4, 78 }, 2)
  else
    d.box(4, 14, 112, 64, kind == 'ready' and 5 or 2, 4); d.line({ 6, 17, 60, 50, 114, 17 }, kind == 'ready' and 4 or 2)
    if kind == 'sealed' then d.dot(60, 48, 17); d.hollow(60, 48, 13); d.ring(60, 48, 10, 1); d.fill(56, 47, 8, 7); d.ring(60, 46, 3, 2) end
  end
  if ch then U.center(gg, x, math.floor(120 * s), y + math.floor(84 * s), ch) end
end
local function two_books(gg, x, y, s)                -- two open books, and a sealed letter on its way between them
  local d = U.pen(gg, x, y, s)
  for _, k in ipairs({ 0, 230 }) do
    d.white({ k + 65, 130, k + 35, 120, k + 5, 128, k + 5, 78, k + 35, 70, k + 65, 80 }, 3); d.white({ k + 65, 130, k + 95, 120, k + 125, 128, k + 125, 78, k + 95, 70, k + 65, 80 }, 3)
    for i = 0, 2 do d.line({ k + 14, 88 + i * 10, k + 35, 83 + i * 10, k + 56, 90 + i * 10 }, 2); d.line({ k + 74, 90 + i * 10, k + 95, 83 + i * 10, k + 116, 88 + i * 10 }, 2) end
  end
  for i = 0, 10 do local t = 0.18 + i * 0.064; if i < 3 or i > 7 then local a, b = 40 + t * 280, 62 - math.sin(t * math.pi) * 52; d.dot(a, b, 2.4) end end
  envelope(gg, x + math.floor(132 * s), y - math.floor(26 * s), s * 0.8, 'sealed')
end

------------------------------------------------------------------ screens

local S = {}
local function field(gg, y, label, val, fn, max)
  gg:rect(12, y, W - 24, 72, { line_width = 2, radius = 10 }); U.text(gg, 26, y + 8, label); U.text(gg, 26, y + 36, val ~= '' and U.fit(val, W - 56, 'medium') or 'tap to write', val ~= '' and 'medium' or 'small')
  U.hit(12, y, W - 24, 72, function() U.ask(label, val, fn, max) end)
end
local function title_of(b) return b.friend ~= '' and 'with ' .. b.friend or 'with a friend' end
local function them() return book.friend ~= '' and book.friend or 'your friend' end

function S.home(gg)
  U.head(gg, 'Buddy Read', #books == 0 and 'One book, two readers' or 'Notes that wait for you')
  if #books == 0 then U.mid(gg, function(gg)
    two_books(gg, 62, 170, 1)
    U.para(gg, 40, 350, W - 80, 'Read the same book as a friend. Each of you writes notes by chapter and sends them over, sealed.', 'medium')
    U.para(gg, 40, 484, W - 80, 'A note opens only when you say you have read that far, so nobody gives the story away.', 'medium')
  end) end
  local a, b = U.pager(gg, 'home', #books, 4, 678)
  for i = a, b do
    local q, y = books[i], 84 + (i - a) * 146
    q.list = q.list or { counts(q, load_theirs(q)) }
    gg:rect(12, y, W - 24, 134, { line_width = 2, radius = 10 })
    local wait, ready = q.list[1], q.list[2]
    envelope(gg, 24, y + 24, 0.95, ready > 0 and 'ready' or wait > 0 and 'sealed' or 'open')
    U.para(gg, 156, y + 12, W - 180, U.fit(q.title, 540, 'medium'), 'medium', 2)
    U.text(gg, 156, y + 74, U.fit(title_of(q), W - 180))
    U.text(gg, 156, y + 100, U.fit(ready > 0 and U.n(ready, 'note') .. ' to open now' or wait > 0 and U.n(wait, 'note') .. ' sealed, further on' or q.at > 0 and 'You have read chapter ' .. q.at or 'Not started yet', W - 180))
    U.hit(12, y, W - 24, 134, function() open_book(q); U.page.f = 1; U.go('book') end)
  end
  U.bar(gg, { { '+ Start a book', function() form = { title = '', friend = '' }; U.go('form') end, { on = true } } })
end
function S.form(gg)
  U.head(gg, form.book and 'About this book' or 'A book to share')
  two_books(gg, 62, 100, 1)
  field(gg, 270, 'Which book?', form.title, function(s) form.title = s end, 80)
  field(gg, 354, 'Who is reading it with you?', form.friend, function(s) form.friend = s end, 30)
  field(gg, 438, 'Your own name, for your notes', me.name, function(s) me.name = s; save() end, 30)
  U.para(gg, 26, 534, W - 52, 'Chapters are counted 1, 2, 3 from the start, so agree on that if your editions differ.')
  U.bar(gg, { { 'Back', U.back }, { form.book and 'Keep' or 'Start', function()
    local f = form
    if f.book then f.book.title, f.book.friend = f.title, f.friend; save(); U.back(); return end
    local id = 0
    for _, q in ipairs(books) do id = math.max(id, q.id) end
    local q = { id = id + 1, title = f.title, friend = f.friend, at = 0, day = U.today() }
    table.insert(books, 1, q); save(); open_book(q); U.home(); U.page.f = 1; U.go('book')
  end, { on = form.title ~= '', off = form.title == '' } } })
end
local function set_at(n) book.at = math.max(0, math.min(999, n)); book.list = nil; save() end
function S.book(gg)
  U.head(gg, book.title, title_of(book))
  gg:rect(12, 78, W - 24, 112, { line_width = 2, radius = 10 })
  U.center(gg, 0, W, 88, book.at == 0 and 'I have not finished a chapter yet' or 'I have read to the end of chapter')
  U.btn(gg, 92, 120, 80, 56, '-', function() set_at(book.at - 1) end, { off = book.at == 0 }); U.btn(gg, W - 172, 120, 80, 56, '+', function() set_at(book.at + 1) end)
  U.center(gg, 172, W - 344, 132, tostring(book.at), 'large')
  U.hit(180, 116, W - 360, 64, function() U.ask('Which chapter have you finished?', tostring(book.at), function(s) if tonumber(s) then set_at(math.floor(tonumber(s))) end end, 3) end)
  local wait, ready = counts(book, theirs)
  U.text(gg, 14, 204, U.fit('From ' .. them(), 230, 'medium'), 'medium')
  if #theirs > 0 then U.right(gg, W - 14, 208, ready > 0 and ready .. ' to open' or wait > 0 and wait .. ' still sealed' or 'all opened') end
  if #theirs == 0 then
    envelope(gg, 150, 260, 1.5, 'open')
    U.para(gg, 50, 410, W - 100, 'No notes here yet. When ' .. them() .. ' has sent you some, tap Get notes. To send yours, write a few and tap Send.', 'medium')
  end
  local a, b = U.pager(gg, 'f', #theirs, 9, 600)
  for i = a, b do
    local n = theirs[i]
    local x, y = 24 + ((i - a) % 3) * 148, 240 + ((i - a) // 3) * 118
    envelope(gg, x, y, 1.1, n.open and 'open' or n.ch <= book.at and 'ready' or 'sealed', 'Chapter ' .. n.ch)
    U.hit(x, y, 140, 116, function()
      if not n.open and n.ch > book.at then U.say('Sealed until chapter ' .. n.ch, book.at == 0 and 'Read on. When you have finished that chapter, say so at the top and this opens.' or 'You have finished chapter ' .. book.at .. '. When you have finished chapter ' .. n.ch .. ', say so at the top and this opens.'); return end
      if not n.open then n.open = true; book.list = nil; save_theirs(book, theirs) end
      letter = n; U.page.text = 1; U.go('letter')
    end)
  end
  U.btn(gg, 12, 660, W - 24, 60, 'My own notes: ' .. #mine, function() U.page.m = 1; U.go('mine') end)
  U.bar(gg, { { 'Back', U.back }, { 'Get notes', function() found = nil; U.go('get') end, { on = #theirs == 0 and #mine > 0 } }, { 'Send', function() U.go('send') end, { off = #mine == 0 } }, { 'More', function()
    U.menu(U.fit(book.title, 360, 'medium'), { { 'Change the names', function() form = { title = book.title, friend = book.friend, book = book }; U.go('form') end },
      { 'Remove this book', function() U.sure('Remove ' .. U.fit(book.title, 300, 'medium') .. '?', 'Your notes and the ones you were sent go too. This cannot be undone.', 'Remove', function()
        U.remove('b' .. book.id .. 'm.txt'); U.remove('b' .. book.id .. 'f.txt')
        for i, q in ipairs(books) do if q == book then table.remove(books, i) break end end
        save(); U.home() end) end } })
  end } })
end
local function paper(gg, y, h, text)                 -- the words of a note on a sheet; more pages when it is long
  gg:rect(14, y, W - 28, h, { line_width = 2, radius = 4 })
  local rows = kit.wrap(text, 'medium', W - 76)
  local per = (h - 60) // 32
  local a, b = U.pager(gg, 'text', #rows, per)
  for i = a, b do U.text(gg, 36, y + 24 + (i - a) * 32, rows[i], 'medium') end
  local pages = (#rows + per - 1) // per
  if pages > 1 then U.center(gg, 0, W, y + h - 28, U.page.text .. ' / ' .. pages) end
  return pages
end
function S.letter(gg)
  U.head(gg, 'Chapter ' .. letter.ch, 'from ' .. (letter.from ~= '' and letter.from or them()))
  local pages = paper(gg, 80, 636, words(letter))
  if pages > 1 then U.hit(0, 80, W // 2, 636, function() U.page.text = math.max(1, U.page.text - 1) end); U.hit(W // 2, 80, W // 2, 636, function() U.page.text = math.min(pages, U.page.text + 1) end) end
  U.bar(gg, { { 'Back', U.back }, { 'Write back', function() note = { ch = letter.ch, text = '', day = U.today() }; U.page.text = 1; U.go('note') end }, { 'Throw away', function()
    U.sure('Throw this note away?', 'It comes back if you get the same file again.', 'Throw away', function() for i, n in ipairs(theirs) do if n == letter then table.remove(theirs, i) break end end; book.list = nil; save_theirs(book, theirs); U.back() end) end } })
end

function S.mine(gg)
  U.head(gg, 'My own notes', book.title)
  if #mine == 0 then
    U.pen(gg, 180, 150, 1.2).box(0, 0, 100, 120, 3, 4); local d = U.pen(gg, 180, 150, 1.2); for i = 0, 3 do d.line({ 16, 26 + i * 18, 84 - i * 9, 26 + i * 18 }, 2) end; d.white({ 118, 24, 128, 32, 76, 98, 62, 104, 66, 90 }, 3)
    U.para(gg, 40, 340, W - 80, 'What made you gasp, what you think is coming, a line you loved. Write it by chapter. It only opens when ' .. them() .. ' has read that far.', 'medium')
  end
  local a, b = U.pager(gg, 'm', #mine, 6, 680)
  for i = a, b do
    local n, y = mine[i], 80 + (i - a) * 98
    gg:rect(12, y, W - 24, 90, { line_width = 2, radius = 10 })
    U.text(gg, 26, y + 10, 'Chapter ' .. n.ch, 'medium'); U.right(gg, W - 26, y + 12, U.date(n.day)); U.text(gg, 26, y + 48, U.fit(n.text:gsub('\n', ' '), W - 56))
    U.hit(12, y, W - 24, 90, function() note = n; U.page.text = 1; U.go('note') end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ Write a note', function() note = { ch = math.max(1, book.at), text = '', day = U.today() }; U.page.text = 1; U.go('note') end, { on = true } } })
end
local function put()                                 -- keep the note at every change; an empty one is not a note
  if note.text == '' then return end
  if not note.pos then mine[#mine + 1] = note; note.pos = #mine end
  sort(mine); for i, n in ipairs(mine) do n.pos = i end
  save_mine()
end
function S.note(gg)
  U.text(gg, 14, 26, 'About chapter', 'medium')
  U.btn(gg, 200, 12, 72, 54, '-', function() note.ch = math.max(1, note.ch - 1); put() end, { off = note.ch == 1 }); U.btn(gg, W - 84, 12, 72, 54, '+', function() note.ch = math.min(999, note.ch + 1); put() end)
  U.center(gg, 272, W - 356, 24, tostring(note.ch), 'large')
  U.hit(276, 10, W - 364, 58, function() U.ask('Which chapter?', tostring(note.ch), function(s) local c = tonumber(s); if c and c >= 1 then note.ch = math.min(999, math.floor(c)); put() end end, 3) end)
  local function write() U.write('Chapter ' .. note.ch, note.text, function(t) t = t:gsub('^%s+', ''):gsub('%s+$', ''); if t ~= '' then note.text = t; put() end end, 1500) end
  local pages = paper(gg, 80, 520, note.text ~= '' and note.text or 'Tap here to write.')
  if pages > 1 then U.hit(14, 80, W // 2 - 14, 520, function() U.page.text = math.max(1, U.page.text - 1) end); U.hit(W // 2, 80, W // 2 - 14, 520, function() U.page.text = math.min(pages, U.page.text + 1) end) else U.hit(14, 80, W - 28, 520, write) end
  U.btn(gg, 12, 612, 224, 54, 'Write', write, { on = note.text == '' }); U.btn(gg, 244, 612, 224, 54, 'Pick a feeling', function() U.go('quick') end)
  local c = note.text ~= '' and code_for(note) or nil
  if c then U.btn(gg, 12, 674, W - 24, 54, 'Short code to type', function() U.go('code', c) end) else U.center(gg, 0, W, 690, note.text == '' and 'It is saved as you go.' or 'Saved. Tap Send later to share it.') end
  U.bar(gg, { { 'Done', U.back }, { 'Delete', function() U.sure('Delete this note?', 'If you have sent it already, ' .. them() .. ' keeps it.', 'Delete', function()
    for i, n in ipairs(mine) do if n == note then table.remove(mine, i) break end end; save_mine(); U.back() end) end, { off = not note.pos } } })
end
function S.quick(gg)
  U.head(gg, 'Pick a feeling', 'It becomes the note, and has a very short code')
  for i, q in ipairs(QUICK) do
    U.btn(gg, 12, 78 + (i - 1) * 64, W - 24, 56, q, function()
      local function set() note.text = q; put(); U.back() end
      if note.text ~= '' and note.text ~= q then U.sure('Replace what you wrote?', nil, 'Replace', set) else set() end
    end, { on = note.text == q })
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.code(gg, c)
  U.head(gg, 'A short code', 'Chapter ' .. note.ch .. ', this one note')
  local rows = kit.wrap(c, 'large', 330)
  gg:rect(40, 110, W - 80, 60 + #rows * 48, { line_width = 3, radius = 12 }); gg:rect(48, 118, W - 96, 44 + #rows * 48, { line_width = 1, radius = 8 })
  for i, l in ipairs(rows) do U.center(gg, 0, W, 144 + (i - 1) * 48, l, 'large') end
  U.para(gg, 40, 210 + #rows * 48, W - 80, 'Send these letters to ' .. them() .. ' in a message. They type them in Buddy Read: open the book, Get notes, Type a short code.', 'medium')
  U.para(gg, 40, 380 + #rows * 48, W - 80, 'Spaces and capitals do not matter. If one letter is wrong, the app says so. A short code holds no capitals, so the note may look a little plainer on the other side.')
  U.bar(gg, { { 'Done', U.back } })
end

local function free() if qr then pcall(function() qr:release() end) end; qr, qr_of = nil, nil end
local function named(fn) if me.name == '' then U.ask('Your name, so they know who wrote it', '', function(s) me.name = s; save(); if s ~= '' then fn() end end, 30) else fn() end end
local function save_file()
  local name = 'Buddy Read ' .. U.safe(book.title) .. ' from ' .. U.safe(me.name) .. '.txt'
  local p = parts(1 << 24)[1]
  local head, data = p:match('^(BR1%.%x+%.%d+%.%d+%.)(.*)$')
  local rows = { 'Buddy Read', '', 'Sealed notes about ' .. book.title .. ', from ' .. me.name .. '.', 'Copy this file into the folder AppFiles/buddyread on your reader (the folder may have another name, the app shows it).',
    'Then open the book in Buddy Read and tap Get notes. Please do not change the letters below.', '', head }
  for i = 1, #data, 64 do rows[#rows + 1] = data:sub(i, i + 63) end
  if U.fwrite(name, table.concat(rows, '\n') .. '\n') then U.say('Saved', 'Connect the reader to a computer. The file is ' .. U.folder('buddyread') .. '/' .. name .. '. Send it to ' .. them() .. ' any way you like.')
  else U.say('Not saved', 'The reader did not let the app write the file.') end
end
function S.send(gg)
  U.head(gg, 'Send my notes', U.n(#mine, 'note') .. ' about ' .. book.title)
  local function card(y, h, title, text, fn, off)
    gg:rect(12, y, W - 24, h, { line_width = off and 1 or 2, radius = 12 })
    U.text(gg, 140, y + 14, title, 'medium'); U.para(gg, 140, y + 46, W - 170, text)
    if fn and not off then U.hit(12, y, W - 24, h, fn) end
    return U.pen(gg, 30, y + 22, 1)
  end
  local n = #parts(240)
  local d = card(84, 190, 'As a file', 'For everything, long notes too. You need a computer to take the file off the reader. Your friend puts it in the same folder on theirs.', function() named(save_file) end)
  d.white({ 10, 0, 60, 0, 86, 26, 86, 106, 10, 106 }, 3); d.line({ 60, 0, 60, 26, 86, 26 }, 3); for i = 0, 3 do d.line({ 24, 44 + i * 14, 72, 44 + i * 14 }, 2) end
  d = card(288, 212, n == 1 and 'As a QR code' or 'As ' .. n .. ' QR codes', n > 12 and 'Your notes are too long for this now. Save the file instead.' or 'A phone reads it as sealed text. The reader has no camera, so that text still has to reach your friend\'s reader in a .txt file. Handy when you have no computer here.', function() named(function() U.page.qr = 1; U.go('qr', parts(240)) end) end, n > 12)
  for _, q in ipairs({ { 4, 4 }, { 60, 4 }, { 4, 60 } }) do d.box(q[1], q[2], 30, 30, 4); d.fill(q[1] + 10, q[2] + 10, 10, 10) end
  for i, v in ipairs({ 44, 8, 44, 28, 8, 44, 28, 44, 44, 44, 60, 50, 78, 44, 50, 62, 66, 70, 82, 62, 46, 80, 74, 84 }) do if i % 2 == 1 then d.fill(v, ({ 44, 8, 44, 28, 8, 44, 28, 44, 44, 44, 60, 50, 78, 44, 50, 62, 66, 70, 82, 62, 46, 80, 74, 84 })[i + 1], 8, 8) end end
  d = card(514, 190, 'One small note', 'A short code to type, no cable needed. Only for a feeling, or up to ' .. SHORT .. ' letters. Open that note and tap Short code.', function() U.page.m = 1; U.go('mine') end)
  d.box(4, 20, 90, 60, 3, 8); for r = 0, 2 do for c = 0, 4 do d.fill(15 + c * 15, 32 + r * 14, 8, 7, 1) end end
  U.bar(gg, { { 'Back', U.back } })
end
function S.qr(gg, list)
  U.pager(gg, 'qr', #list, 1, #list > 1 and 676 or nil)
  local i = U.page.qr
  U.head(gg, #list == 1 and 'One code' or 'Code ' .. i .. ' of ' .. #list, 'Sealed notes about ' .. book.title)
  if qr_of ~= list[i] then free(); qr = U.try(function() return ctx.qr:encode(list[i]) end); qr_of = list[i] end
  if qr then local m = tonumber(qr.width) or 33; local s = math.max(1, 420 // m) * m; pcall(function() gg:image(qr, (W - s) // 2, 84 + (420 - s) // 2, { w = s, h = s }) end)
  else U.para(gg, 40, 200, W - 80, 'This code could not be drawn. Save the file instead.', 'medium') end
  U.para(gg, 24, 522, W - 48, 'Scan ' .. (#list == 1 and 'it' or 'them all') .. ' with a phone and send the text on. It begins with BR1. Your friend puts the text into a .txt file' .. (#list == 1 and '' or ' (all parts, in any order)') .. ' and copies it to the Buddy Read folder on their reader.')
  U.bar(gg, { { 'Done', U.back } })
end
local function told(new, from)
  local wait, ready = counts(book, theirs)
  U.back()
  U.say(new == 0 and 'You had these already' or U.n(new, 'new note') .. (from ~= '' and ' from ' .. from or ''), ready > 0 and ready .. ' can be opened now.' or wait > 0 and 'Sealed until you get there. No peeking.' or nil)
end
function S.get(gg)
  if not found then found = look_in_folder() end
  U.head(gg, 'Get notes', 'about ' .. book.title)
  U.btn(gg, 12, 82, W - 24, 58, 'Type a short code', function()
    U.ask('The short code', '', function(s)
      if s == '' then return end
      local n = read_code(s)
      if not n or n.ch < 1 then U.say('That code does not add up', 'One of the letters is different. Compare it with the message and type it again.') return end
      told(add(book.friend, { n }), book.friend)
    end, 60)
  end, { on = #found == 0 })
  U.text(gg, 14, 160, 'Files in the folder', 'medium')
  if #found == 0 then
    envelope(gg, 162, 206, 1.3, 'sealed')
    U.para(gg, 30, 340, W - 60, 'No sealed notes found. Connect the reader to a computer and copy the file you were sent, a .txt, into the folder', 'medium')
    U.center(gg, 0, W, 470, U.fit(U.folder('buddyread'), W - 40, 'medium'), 'medium')
    U.para(gg, 30, 512, W - 60, 'Text from QR codes works too: paste it into a .txt file.' .. (found.own > 0 and ' (The file you saved yourself is there. It is for your friend, so it is left out here.)' or ''))
  end
  local a, b = U.pager(gg, 'get', #found, 4, 640)
  for i = a, b do
    local p, y = found[i], 196 + (i - a) * 110
    gg:rect(12, y, W - 24, 102, { line_width = 2, radius = 10 }); envelope(gg, 20, y + 14, 0.85, 'sealed')
    if p.bad then U.text(gg, 138, y + 18, U.fit(p.bad, W - 160, 'medium'), 'medium'); U.text(gg, 138, y + 54, U.fit(p.file, W - 160))
    else
      U.text(gg, 138, y + 12, U.fit(p.title, W - 160, 'medium'), 'medium'); U.text(gg, 138, y + 42, U.fit('from ' .. p.from, W - 160)); U.text(gg, 138, y + 68, U.n(#p.notes, 'note'))
      U.hit(12, y, W - 24, 102, function()
        local function take() if book.friend == '' then book.friend = p.from; save() end; book.list = nil; told(add(p.from, p.notes), p.from) end
        if p.title:lower():gsub('%W', '') == book.title:lower():gsub('%W', '') then take() else U.sure('Is it the same book?', 'These notes are about ' .. p.title .. '. Your page is called ' .. book.title .. '.', 'Yes, take them', take) end
      end)
    end
  end
  U.bar(gg, { { 'Back', U.back }, { 'Look again', function() found = nil end } })
end

U.leave = function(cur) if cur == 'qr' then free() end end
U.run(S, { load = function()
    books = {}
    for _, f in ipairs(U.rows('books.txt')) do
      if f[1] == 'M' then me.id, me.name = f[2], f[3] or '' elseif f[1] == 'B' then books[#books + 1] = { id = tonumber(f[2]), title = f[3], friend = f[4], at = tonumber(f[5]) or 0, day = tonumber(f[6]) or 0 } end
    end
    if me.id == '' then me.id = ('%x%x'):format(math.random(1, 1 << 30), (kit.now_ms() or 0) & 0xffff); save() end
  end, leave = free, resume = function() found = nil end })
if rawget(_G, '__TEST') then __TEST.api.code_for, __TEST.api.read_code = code_for, read_code; __TEST.api.theirs = function() return theirs end; __TEST.api.mine = function() return mine end end
