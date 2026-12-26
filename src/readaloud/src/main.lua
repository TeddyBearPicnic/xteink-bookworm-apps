-- Read-Aloud (MIT): the books you read to somebody. Who listens, where you stopped, the evenings, the voice
-- of each character on one page to keep by you, and what was said when the book was finished.
-- books.txt lists the books; b<id>.txt holds one: L a listener, C a character, N an evening.
local U = require('ui')
local W, H = kit.W, kit.H
local books, more = {}, {}              -- { id, title, unit, at, done, line, by }; more[id]: { who = { { name, look } }, cast = { { name, voices, note } }, nights = { day } }

local function save()
  local r = {}
  for i, b in ipairs(books) do r[i] = { b.id, b.title, b.unit, b.at, b.done or '', b.line, b.by } end
  U.save('books.txt', r)
end
local function file(b) return 'b' .. b.id .. '.txt' end
local function get(b)
  if not more[b.id] then
    local m = { who = {}, cast = {}, nights = {} }
    for _, f in ipairs(U.rows(file(b))) do
      if f[1] == 'L' then m.who[#m.who + 1] = { name = f[2] or '', look = f[3] }
      elseif f[1] == 'C' then local c = { name = f[2] or '', v = {}, note = f[4] or '' }; for v in (f[3] or ''):gmatch('[^,]+') do c.v[v] = true end; m.cast[#m.cast + 1] = c
      elseif f[1] == 'N' then m.nights[#m.nights + 1] = tonumber(f[2]) end
    end
    more[b.id] = m
  end
  return more[b.id]
end
local VOICES = { 'low', 'high', 'slow', 'quick', 'whispery', 'loud', 'gruff', 'sing-song', 'shaky', 'sleepy' }
local function words(c, sep) local o = {}; for _, v in ipairs(VOICES) do if c.v[v] then o[#o + 1] = v end end return table.concat(o, sep or ', ') end
local function put(b)
  local m, r = get(b), {}
  for _, l in ipairs(m.who) do r[#r + 1] = { 'L', l.name, l.look } end
  for _, c in ipairs(m.cast) do r[#r + 1] = { 'C', c.name, words(c, ','), c.note } end
  for _, n in ipairs(m.nights) do r[#r + 1] = { 'N', n } end
  U.save(file(b), r)
end
local function where(b) return b.at == 0 and 'Not begun yet' or (b.unit == 'page' and 'Page ' or 'Chapter ') .. b.at end
local function reading(done) local l = {}; for _, b in ipairs(books) do if (b.done ~= nil) == done then l[#l + 1] = b end end return l end
local function first(b) for i, q in ipairs(books) do if q == b then table.remove(books, i) break end end table.insert(books, 1, b); save() end
local function names(m) local o = {}; for i, l in ipairs(m.who) do o[i] = l.name end; if #o < 2 then return o[1] or '' end; local z = table.remove(o); return table.concat(o, ', ') .. ' and ' .. z end

------------------------------------------------------------------ the scene; listeners sit on the rug, their feet at y = 0

local LOOKS = {
  { 'child', 'A child', function(d) d.white({ -20, 0, -17, -34, -9, -42, 9, -42, 17, -34, 20, 0 }, 3); d.disc(0, -56, 18, 3); d.poly({ -18, -58, -16, -72, -4, -78, 10, -76, 18, -66, 18, -58, 6, -66, -8, -64 }); d.dot(-6, -54, 2); d.dot(6, -54, 2); d.line({ -5, -47, 0, -45, 5, -47 }, 2); d.line({ -12, -20, 0, -14, 12, -20 }, 2) end },
  { 'girl', 'Another child', function(d) d.white({ -22, 0, -12, -38, 12, -38, 22, 0 }, 3); d.line({ -17, -58, -28, -46, -26, -36 }, 6); d.line({ 17, -58, 28, -46, 26, -36 }, 6); d.disc(0, -56, 18, 3); d.line({ -16, -60, 0, -70, 16, -60 }, 3); d.dot(-6, -54, 2); d.dot(6, -54, 2); d.line({ -5, -47, 0, -45, 5, -47 }, 2); for i = -1, 1 do d.dot(i * 9, -14, 2) end end },
  { 'grown', 'A grown-up', function(d) d.white({ -25, 0, -23, -52, -11, -62, 11, -62, 23, -52, 25, 0 }, 3); d.disc(0, -79, 20, 3); d.line({ -19, -84, -12, -96, 4, -99, 16, -92, 19, -83 }, 5); d.ring(-7, -78, 6, 2); d.ring(7, -78, 6, 2); d.line({ -5, -67, 0, -65, 5, -67 }, 2); d.line({ 0, -60, 0, -4 }, 2) end },
  { 'cat', 'A cat', function(d) d.line({ 16, -4, 30, -10, 30, -28, 24, -34 }, 5); d.white({ -18, 0, -18, -24, -10, -38, 10, -38, 20, -20, 21, 0 }, 3); d.white({ -20, -36, -20, -64, -9, -54, 7, -54, 18, -64, 18, -36, 8, -28, -10, -28 }, 3); d.dot(-9, -43, 2.5); d.dot(7, -43, 2.5); d.poly({ -4, -37, 2, -37, -1, -34 }); d.line({ -8, -2, -8, -16 }, 2); d.line({ 5, -2, 5, -16 }, 2) end },
  { 'dog', 'A dog', function(d) d.line({ 18, -6, 32, -20 }, 5); d.white({ -20, 0, -18, -30, -8, -42, 12, -40, 22, -20, 22, 0 }, 3); d.disc(-2, -52, 17, 3); d.poly({ -19, -64, -28, -56, -26, -36, -18, -44 }); d.poly({ 15, -64, 24, -56, 22, -36, 14, -44 }); d.dot(-8, -55, 2.5); d.dot(4, -55, 2.5); d.dot(-2, -46, 4); d.line({ -8, -40, -2, -42, 4, -40 }, 2) end },
  { 'bear', 'A bear', function(d) d.disc(-13, -65, 8, 3); d.disc(13, -65, 8, 3); d.disc(-20, -30, 7, 3); d.disc(20, -30, 7, 3); d.disc(0, -22, 21, 3); d.disc(-13, -5, 8, 3); d.disc(13, -5, 8, 3); d.disc(0, -53, 18, 3); d.dot(-7, -57, 2.5); d.dot(7, -57, 2.5); d.disc(0, -48, 6, 2); d.dot(0, -50, 2.5); d.line({ 0, -34, 0, -16 }, 1) end },
}
local LOOK = {}
for _, l in ipairs(LOOKS) do LOOK[l[1]] = l[3] end
local MAX = 6
local function room(gg, y, who)                                 -- the floor is at y + 250
  local d = U.pen(gg, 0, y, 1)
  d.box(196, 14, 96, 104, 3, 3); d.line({ 244, 14, 244, 118 }, 2); d.line({ 196, 66, 292, 66 }, 2)                      -- the window, the moon
  d.poly({ 276, 24, 264, 26, 258, 36, 261, 48, 272, 54, 280, 52, 272, 46, 268, 38, 270, 30 }); d.dot(216, 36, 2); d.dot(228, 52, 2); d.dot(212, 92, 2); d.dot(262, 100, 2)
  d.fill(330, 72, 126, 5); for i, h in ipairs({ 40, 48, 36, 44, 50, 38 }) do d.box(334 + i * 14, 72 - h, 13, h, 2) end; d.white({ 434, 72, 440, 32, 451, 34, 445, 72 }, 2)      -- a shelf
  d.line({ 0, 250, 480, 250 }, 3)
  d.line({ 34, 246, 34, 64 }, 4); d.poly({ 14, 250, 54, 250, 46, 242, 22, 242 }); d.white({ 18, 26, 50, 26, 66, 66, 2, 66 }, 3)                 -- the lamp
  for _, l in ipairs({ { 8, 78, 2, 92 }, { 34, 80, 34, 92 }, { 62, 78, 72, 92 } }) do if l[1] ~= 34 then d.line(l, 2) end end
  d.white({ 84, 170, 80, 92, 90, 72, 108, 64, 152, 64, 170, 72, 180, 92, 176, 170 }, 4)                                 -- the chair
  for _, q in ipairs({ { 112, 92 }, { 148, 92 }, { 130, 112 }, { 112, 132 }, { 148, 132 } }) do d.dot(q[1], q[2], 3) end
  d.box(74, 160, 112, 34, 4, 8); d.box(62, 130, 32, 106, 4, 14); d.box(166, 130, 32, 106, 4, 14); d.box(92, 192, 76, 40, 4, 4)
  d.fill(70, 236, 10, 14); d.fill(180, 236, 10, 14)
  d.white({ 130, 160, 112, 152, 94, 156, 94, 178, 112, 174, 130, 182, 148, 174, 166, 178, 166, 156, 148, 152 }, 3); d.line({ 130, 160, 130, 182 }, 2)      -- the open book
  for i = 0, 1 do d.line({ 100, 162 + i * 6, 122, 164 + i * 6 }, 1); d.line({ 138, 164 + i * 6, 160, 162 + i * 6 }, 1) end
  -- the rug; one row, wider as more come
  local n = math.min(MAX, #who)
  d.white({ 34, 306, 60, 272, 420, 272, 446, 306, 420, 336, 60, 336 }, 3); d.line({ 52, 306, 72, 280, 408, 280, 428, 306, 408, 328, 72, 328, 52, 306 }, 1)
  for i = 1, n do
    local x = 240 + math.floor((i - (n + 1) / 2) * 68)
    LOOK[who[i].look](U.pen(gg, x, y + 312, 1))
    local s = U.fit(who[i].name, 66)
    U.center(gg, x - 34, 68, y + 342, s)
  end
end

------------------------------------------------------------------ a voice, drawn: the line it makes in the air

local function voice(gg, c, x, y, w, h)
  local v = c.v
  local waves = v.high and 9 or v.low and 3 or 5
  if v.quick then waves = waves + 3 elseif v.slow then waves = math.max(2, waves - 2) end
  local amp = h * (v.loud and 0.44 or (v.whispery or v.sleepy) and 0.15 or 0.28)
  local lw = v.whispery and 2 or v.loud and 5 or v.low and 5 or 3
  local mid = y + h * (v.high and 0.38 or v.low and 0.62 or 0.5)
  local p, n = {}, 48
  for i = 0, n do
    local t = i / n
    local a = math.sin(t * waves * 2 * math.pi)
    if v.gruff then a = 2 * math.abs(2 * ((t * waves) % 1) - 1) - 1 end
    local e = v['sing-song'] and math.sin(t * 2 * math.pi) * h * 0.2 or 0
    if v.shaky then a = a + (i % 2 == 0 and 0.35 or -0.35) end
    local k = v.sleepy and (1 - t * 0.8) or 1
    p[#p + 1] = math.floor(x + t * w); p[#p + 1] = math.floor(math.max(y, math.min(y + h, mid + (a * amp * k + e) * math.min(1, t * 6, (1 - t) * 6 + 0.2) + (v.sleepy and t * h * 0.25 or 0))))
  end
  if v.whispery then for i = 1, #p, 4 do gg:circle(p[i], p[i + 1], 2, { fill = true }) end else gg:polyline(p, { line_width = lw }) end
end

------------------------------------------------------------------ screens

local S = {}
local function new_book()
  U.ask('Which book?', '', function(s)
    local id = 0
    for _, b in ipairs(books) do id = math.max(id, b.id) end
    local b = { id = id + 1, title = s ~= '' and s or 'Our book', unit = books[1] and books[1].unit or 'chapter', at = 0, line = '', by = '' }
    local who = {}
    if books[1] then for i, l in ipairs(get(books[1]).who) do who[i] = { name = l.name, look = l.look } end end
    more[b.id] = { who = who, cast = {}, nights = {} }; put(b)
    table.insert(books, 1, b); save(); U.home()
    if #who == 0 then U.go('who', b) end
  end, 80)
end
local function evenings(m) local n = #m.nights; return n == 0 and 'No evenings yet' or U.n(n, 'evening') .. ', last ' .. U.ago(U.today() - m.nights[n]) end
function S.home(gg)
  local l = reading(false)
  local b = l[1]
  U.head(gg, 'Read-Aloud', b and (#l > 1 and #l .. ' books on the go' or 'One more chapter?') or 'A book is better with company')
  if not b then
    room(gg, 74, { { name = '', look = 'child' }, { name = '', look = 'cat' }, { name = '', look = 'bear' } })
    U.para(gg, 40, 440, W - 80, 'Keep the book you are reading to somebody: where you stopped, who listens, and which voice each character has.', 'medium')
    U.btn(gg, 60, 586, W - 120, 64, '+ A book to read', new_book, { on = true })
  else
    local m = get(b)
    room(gg, 74, m.who)
    if #m.who == 0 then U.center(gg, 0, W, 370, 'Tap the rug to say who listens') end
    U.hit(0, 74, W, 370, function() U.go('who', b) end)
    U.text(gg, 16, 452, U.fit(b.title, W - 32, 'large'), 'large')
    U.text(gg, 16, 490, where(b), 'medium'); U.text(gg, 16, 520, evenings(m))
    local again = m.nights[#m.nights] == U.today()
    U.btn(gg, 12, 556, W - 24, 66, again and 'Read tonight. Where did you stop?' or 'Read tonight', function()
      if not again then m.nights[#m.nights + 1] = U.today(); put(b) end
      first(b); U.go('stop', b)
    end, { on = not again })
    U.btn(gg, 12, 632, 224, 56, 'The voices', function() U.page.cast = 1; U.go('voices', b) end); U.btn(gg, 244, 632, 224, 56, 'This book', function() U.go('book', b) end)
  end
  U.bar(gg, { { '+ Book', new_book }, { 'All books', function() U.page.books = 1; U.go('books') end, { off = #books == 0 } }, { 'Finished', function() U.page.shelf = 1; U.go('shelf') end } })
end
function S.stop(gg, b)
  U.head(gg, 'Where did you stop?', b.title)
  local d = U.pen(gg, 240, 330, 1.7)                              -- the open book with its ribbon
  d.white({ 0, -8, -44, -24, -112, -14, -112, -124, -44, -134, 0, -118, 44, -134, 112, -124, 112, -14, 44, -24 }, 3); d.line({ 0, -118, 0, -8 }, 2); d.poly({ 78, -132, 92, -130, 92, 6, 85, -4, 78, 6 })
  for i = 0, 5 do d.line({ 14, -102 + i * 13, 66, -112 + i * 13 }, 1) end
  U.center(gg, 60, 170, 172, b.unit == 'page' and 'Page' or 'Chapter', 'medium'); U.center(gg, 60, 170, 206, b.at == 0 and '-' or tostring(b.at), 'large')
  U.hit(50, 110, 380, 230, function() U.ask('Which ' .. b.unit .. '? A number', b.at > 0 and tostring(b.at) or '', function(s) local n = tonumber(s:match('%d+')); if n then b.at = math.floor(math.min(9999, n)); save() end end, 6) end)
  local big = b.unit == 'page' and 10 or 5
  for i, n in ipairs({ -big, -1, 1, big }) do U.btn(gg, 12 + (i - 1) * 116, 372, 108, 60, (n > 0 and '+' or '') .. n, function() b.at = math.max(0, math.min(9999, b.at + n)); save() end) end
  U.btn(gg, 12, 460, 224, 50, 'Chapters', function() b.unit = 'chapter'; save() end, { on = b.unit == 'chapter' }); U.btn(gg, 244, 460, 224, 50, 'Pages', function() b.unit = 'page'; save() end, { on = b.unit == 'page' })
  U.para(gg, 24, 540, W - 48, evenings(get(b)) .. '.', 'medium')
  U.btn(gg, 12, 620, W - 24, 58, 'That was the end of the book', function() b.done = U.today(); save(); U.home(); U.go('said', b) end)
  U.bar(gg, { { 'Done', U.home, { on = true } } })
end
function S.voices(gg, b)
  local m = get(b)
  U.head(gg, 'The voices', b.title)
  if #m.cast == 0 then
    voice(gg, { v = { low = true, gruff = true } }, 90, 110, 300, 70); voice(gg, { v = { high = true } }, 90, 190, 300, 60); voice(gg, { v = { whispery = true } }, 90, 260, 300, 60)
    U.para(gg, 40, 360, W - 80, 'Was the giant the gruff one? Give each character a voice, and prop this page up beside you while you read.', 'medium')
  end
  local a, c = U.pager(gg, 'cast', #m.cast, 5, 682)
  for i = a, c do
    local q, y = m.cast[i], 78 + (i - a) * 120
    U.text(gg, 16, y + 4, U.fit(q.name, 290, 'large'), 'large')
    local s = words(q)
    if s == '' then s = 'your own voice' end
    if kit.width(kit.font('large'), s) <= 300 then U.text(gg, 16, y + 40, s, 'large') else U.para(gg, 16, y + 36, 300, s, 'small', 2) end U.text(gg, 16, y + 82, U.fit(q.note, W - 32, 'medium'), 'medium')
    voice(gg, q, 326, y + 8, 138, 56)
    gg:line(12, y + 110, W - 12, y + 110)
    U.hit(0, y - 4, W, 116, function() U.go('character', q) end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ Character', function()
    U.ask('Who speaks?', '', function(s) if s == '' then return end; local q = { name = s, v = {}, note = '' }; m.cast[#m.cast + 1] = q; put(b); U.page.cast = 99; U.go('character', q) end, 40)
  end, { on = true } } })
end
local function owner(c) for _, b in ipairs(books) do for i, q in ipairs(get(b).cast) do if q == c then return b, i end end end end
function S.character(gg, c)
  local b, at = owner(c)
  if not b then U.back(); return end
  U.head(gg, c.name, 'How do they sound?')
  gg:rect(12, 78, W - 24, 130, { line_width = 3, radius = 24 }); gg:polygon({ 60, 205, 100, 205, 52, 240 }, { fill = true, color = 0 }); gg:line(60, 207, 52, 240, { line_width = 3 }); gg:line(100, 207, 52, 240, { line_width = 3 })
  voice(gg, c, 40, 96, W - 80, 94)
  local against = { low = 'high', high = 'low', slow = 'quick', quick = 'slow', whispery = 'loud', loud = 'whispery' }
  for i, v in ipairs(VOICES) do
    U.btn(gg, 12 + (i - 1) % 2 * 232, 256 + (i - 1) // 2 * 62, 224, 54, v:sub(1, 1):upper() .. v:sub(2), function() c.v[v] = not c.v[v] or nil; if c.v[v] and against[v] then c.v[against[v]] = nil end; put(b) end, { on = c.v[v] })
  end
  gg:rect(12, 576, W - 24, 104, { line_width = 2, radius = 12 }); U.text(gg, 28, 586, 'A note to yourself'); U.para(gg, 28, 612, W - 60, c.note ~= '' and c.note or 'tap to write, such as: like someone with a cold', c.note ~= '' and 'medium' or 'small', 2)
  U.hit(12, 576, W - 24, 104, function() U.ask('What helps you find the voice?', c.note, function(s) c.note = s; put(b) end, 80) end)
  U.bar(gg, { { 'Take out', function() U.sure('Take out ' .. c.name .. '?', nil, 'Take out', function() table.remove(get(b).cast, at); put(b); U.back() end) end }, { 'Rename', function() U.ask('Who speaks?', c.name, function(s) if s ~= '' then c.name = s; put(b) end end, 40) end }, { 'Done', U.back, { on = true } } })
end
function S.who(gg, b)
  local m = get(b)
  U.head(gg, 'Who is listening?', #m.who == 0 and 'Tap everyone who comes to sit down' or 'Tap somebody on the rug to change them')
  room(gg, 74, m.who)
  local n = math.min(MAX, #m.who)
  for i = 1, n do
    local l = m.who[i]
    U.hit(240 + math.floor((i - (n + 1) / 2) * 68) - 34, 280, 68, 164, function()
      U.menu(l.name, { { 'Another name', function() U.ask('Who is it?', l.name, function(s) if s ~= '' then l.name = s; put(b) end end, 24) end }, { 'Not listening any more', function() table.remove(m.who, i); put(b) end } })
    end)
  end
  for i, k in ipairs(LOOKS) do
    local x, y = 12 + (i - 1) % 3 * 155, 456 + (i - 1) // 3 * 134
    gg:rect(x, y, 146, 126, { line_width = 2, radius = 12 }); k[3](U.pen(gg, x + 73, y + 92, 0.8)); U.center(gg, x, 146, y + 98, k[2])
    U.hit(x, y, 146, 126, function()
      if #m.who >= MAX then U.say('The rug is full', 'There is room for six on it.'); return end
      U.ask('Who is it?', '', function(s) m.who[#m.who + 1] = { name = s ~= '' and s or k[2]:gsub('^An?%a* ', ''), look = k[1] }; put(b) end, 24)
    end)
  end
  U.bar(gg, { { 'Done', U.back, { on = true } } })
end
function S.book(gg, b)
  local m = get(b)
  U.head(gg, b.title, b.done and 'Finished ' .. U.date(b.done, true) or where(b))
  local rows = { { 'Listeners', #m.who > 0 and names(m) or 'nobody yet', function() U.go('who', b) end }, { 'Voices', #m.cast > 0 and U.n(#m.cast, 'character') or 'none yet', function() U.page.cast = 1; U.go('voices', b) end } }
  if b.done then rows[3] = { 'Somebody said', b.line ~= '' and b.line or 'nothing written', function() U.go('said', b) end } else rows[3] = { 'Where you stopped', where(b), function() U.go('stop', b) end } end
  for i, r in ipairs(rows) do
    local y = 78 + (i - 1) * 88
    gg:rect(12, y, W - 24, 80, { line_width = 2, radius = 12 }); U.text(gg, 28, y + 10, r[1]); U.text(gg, 28, y + 40, U.fit(r[2], W - 60, 'medium'), 'medium'); U.hit(12, y, W - 24, 80, r[3])
  end
  U.text(gg, 16, 356, evenings(m), 'medium')
  -- a small moon for each evening, its date below
  local a, z = U.pager(gg, 'nights', #m.nights, 20, 684)
  for i = a, z do
    local day = m.nights[#m.nights - i + 1]
    local x, y = 12 + (i - a) % 5 * 92, 392 + (i - a) // 5 * 70
    gg:circle(x + 44, y + 17, 15, { fill = true }); gg:circle(x + 51, y + 12, 13, { fill = true, color = 0 }); U.center(gg, x, 88, y + 38, U.date(day))
  end
  if #m.nights == 0 then U.para(gg, 16, 392, W - 32, 'Each time you tap Read tonight, a moon is added here with its date.', 'medium') end
  U.bar(gg, { { 'Back', U.back }, { b.done and 'Read again' or 'We finished', function() if b.done then b.done = nil; b.at = 0; first(b); U.home() else b.done = U.today(); save(); U.home(); U.go('said', b) end end }, { 'More', function()
    U.menu(U.fit(b.title, 380, 'medium'), { { 'Rename', function() U.ask('Which book?', b.title, function(s) if s ~= '' then b.title = s; save() end end, 80) end },
      { 'Delete', function() U.sure('Delete this book?', 'Its voices and evenings go too. This cannot be undone.', 'Delete', function() U.remove(file(b)); more[b.id] = nil; for i, q in ipairs(books) do if q == b then table.remove(books, i) break end end; save(); U.home() end) end } })
  end } })
end
function S.books(gg)
  local l = reading(false)
  U.head(gg, 'Books on the go', #l == 0 and 'None at the moment' or 'Tap one to read it next')
  local a, z = U.pager(gg, 'books', #l, 5, 684)
  for i = a, z do
    local b, y = l[i], 78 + (i - a) * 120
    gg:rect(12, y, W - 24, 112, { line_width = 2, radius = 12 })
    U.text(gg, 28, y + 12, U.fit(b.title, W - 60, 'medium'), 'medium'); U.text(gg, 28, y + 44, where(b)); U.text(gg, 28, y + 72, U.fit(evenings(get(b)), 250))
    for k, w in ipairs(get(b).who) do if k <= 3 then LOOK[w.look](U.pen(gg, W - 48 - (k - 1) * 52, y + 100, 0.75)) end end
    U.hit(12, y, W - 24, 112, function() first(b); U.home() end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
local function bubble(gg, x, y, w, h) gg:rect(x, y, w, h, { line_width = 3, radius = 20 }); gg:polygon({ x + 34, y + h - 3, x + 68, y + h - 3, x + 28, y + h + 24 }, { fill = true, color = 0 }); gg:line(x + 34, y + h - 1, x + 28, y + h + 24, { line_width = 3 }); gg:line(x + 68, y + h - 1, x + 28, y + h + 24, { line_width = 3 }) end
function S.said(gg, b)
  local m = get(b)
  U.head(gg, 'The end', b.title)
  U.text(gg, 16, 84, 'What did somebody say about it?', 'medium')
  bubble(gg, 12, 122, W - 24, 200)
  U.para(gg, 34, 142, W - 68, b.line ~= '' and b.line or 'Tap here to write it down, in their own words.', 'medium', 6)
  U.hit(12, 122, W - 24, 200, function() U.ask('What did they say?', b.line, function(s) b.line = s; if s ~= '' and b.by == '' and #m.who == 1 then b.by = m.who[1].name end; save() end, 180) end)
  for i, l in ipairs(m.who) do if i <= MAX and (l.name == b.by) then LOOK[l.look](U.pen(gg, 40, 446, 1)) end end
  U.text(gg, 84, 392, b.by ~= '' and 'said ' .. U.fit(b.by, 300, 'large') or 'Who said it?', 'large')
  for i = 1, math.min(MAX, #m.who) + 1 do
    local l = m.who[i <= MAX and i or 0]
    local x, y = 12 + (i - 1) % 3 * 155, 470 + (i - 1) // 3 * 64
    if l then U.btn(gg, x, y, 146, 54, U.fit(l.name, 126, 'small'), function() b.by = l.name; save() end, { on = b.by == l.name, font = 'small' })
    else U.btn(gg, x, y, 146, 54, 'Someone else', function() U.ask('Who said it?', '', function(s) b.by = s; save() end, 24) end, { font = 'small' }) end
  end
  U.bar(gg, { { 'Done', function() U.back() end, { on = true } } })
end
function S.shelf(gg)
  local l = reading(true)
  table.sort(l, function(a, b) if a.done ~= b.done then return a.done > b.done end; return a.id > b.id end)
  U.head(gg, 'Finished together', #l == 0 and 'The shelf is waiting' or U.n(#l, 'book'))
  if #l == 0 then
    local d = U.pen(gg, 60, 120, 1); d.fill(0, 150, 360, 8); for i = 0, 4 do d.box(20 + i * 30, 50 + i % 2 * 14, 28, 100 - i % 2 * 14, 3) end; d.white({ 180, 150, 206, 52, 232, 58, 206, 150 }, 3); LOOK.bear(U.pen(gg, 350, 268, 1.1))
    U.para(gg, 40, 330, W - 80, 'When you reach the last page, the book comes here with a line that somebody said about it.', 'medium')
  end
  local a, z = U.pager(gg, 'shelf', #l, 3, 684)
  for i = a, z do
    local b, y = l[i], 78 + (i - a) * 200
    if b.line ~= '' then
      bubble(gg, 12, y, W - 24, 102); U.para(gg, 30, y + 12, W - 60, b.line, #kit.wrap(b.line, 'medium', W - 60) > 3 and 'small' or 'medium', #kit.wrap(b.line, 'medium', W - 60) > 3 and 4 or 3)
      U.text(gg, 88, y + 108, U.fit(b.by ~= '' and b.by or 'Somebody', W - 80), 'small')
    else U.text(gg, 60, y + 60, 'Nothing written down') end
    U.text(gg, 16, y + 136, U.fit(b.title, W - 32, 'medium'), 'medium')
    U.text(gg, 16, y + 164, U.fit(U.date(b.done, true) .. ', ' .. U.n(#get(b).nights, 'evening'), W - 32))
    gg:line(12, y + 190, W - 12, y + 190); U.hit(0, y, W, 190, function() U.go('book', b) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function U.enter(name) if name == 'book' then U.page.nights = 1 end end
U.run(S, { load = function()
  books, more = {}, {}
  for _, f in ipairs(U.rows('books.txt')) do
    if tonumber(f[1]) then books[#books + 1] = { id = tonumber(f[1]), title = f[2] or '', unit = f[3] == 'page' and 'page' or 'chapter', at = tonumber(f[4]) or 0, done = tonumber(f[5]), line = f[6] or '', by = f[7] or '' } end
  end
  for _, b in ipairs(books) do for _, l in ipairs(get(b).who) do if not LOOK[l.look] then l.look = 'child' end end end
end })
if rawget(_G, '__TEST') then __TEST.api.books = function() return books end; __TEST.api.get = get end
