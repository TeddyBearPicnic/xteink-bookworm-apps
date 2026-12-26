-- Story Map (MIT): draw the map of a book with a finger and stamps, and pin what happened where.
-- books.txt lists the maps; m<id>.txt holds one: S the drawing, T a stamp, P a pin.
local U = require('ui')
local W, H = kit.W, kit.H
local MW, MH = 456, 520
local books, book, map, pad = {}, nil, nil, nil     -- books: { id, name, day }; map: { strokes, stamps = { { kind, x, y } }, pins = { { id, x, y, name, ch, line } } }
local tool, moving, picked, pinning = 'pen', nil, nil, false

local function save_books() local r = {}; for i, b in ipairs(books) do r[i] = { b.id, b.name, b.day } end; U.save('books.txt', r) end
local function file(b) return 'm' .. b.id .. '.txt' end
local function load_map(b)
  local m = { strokes = {}, stamps = {}, pins = {} }
  for _, f in ipairs(U.rows(file(b))) do
    if f[1] == 'S' then m.strokes = U.text_strokes(f[2])
    elseif f[1] == 'T' then m.stamps[#m.stamps + 1] = { f[2], tonumber(f[3]) or 0, tonumber(f[4]) or 0 }
    elseif f[1] == 'P' then m.pins[#m.pins + 1] = { id = tonumber(f[2]) or 0, x = tonumber(f[3]) or 0, y = tonumber(f[4]) or 0, name = f[5] or '', ch = tonumber(f[6]) or 1, line = f[7] or '' } end
  end
  return m
end
local function sort() table.sort(map.pins, function(a, b) if a.ch ~= b.ch then return a.ch < b.ch end; return a.id < b.id end) end
local function save()
  sort()
  local r = { { 'S', U.strokes_text(map.strokes) } }
  for _, t in ipairs(map.stamps) do r[#r + 1] = { 'T', t[1], t[2], t[3] } end
  for _, p in ipairs(map.pins) do r[#r + 1] = { 'P', p.id, p.x, p.y, p.name, p.ch, p.line } end
  U.save(file(book), r); book.small = nil
end

------------------------------------------------------------------ stamps, 60 x 60

local STAMPS = {
  { 'town', function(d) for _, q in ipairs({ { 2, 26, 18 }, { 40, 28, 17 }, { 19, 18, 22 } }) do local x, y, w = q[1], q[2], q[3]; d.box(x, y, w, 50 - y, 2); d.white({ x - 2, y, x + w / 2, y - 12, x + w + 2, y }, 2); d.fill(x + w / 2 - 2, y + 8, 4, 6) end; d.line({ 0, 51, 60, 51 }, 2) end },
  { 'house', function(d) d.box(13, 26, 34, 27, 3); d.box(40, 8, 6, 14, 2); d.white({ 7, 27, 30, 7, 53, 27 }, 3); d.fill(25, 38, 10, 15); d.box(17, 32, 6, 6, 1) end },
  { 'castle', function(d) d.box(14, 28, 32, 26, 3); for _, x in ipairs({ 5, 41 }) do d.box(x, 18, 14, 36, 3); d.white({ x - 2, 18, x + 7, 4, x + 16, 18 }, 3); d.fill(x + 5, 25, 4, 7) end; for i = 0, 2 do d.fill(20 + i * 8, 24, 5, 5) end; d.fill(25, 40, 10, 14, 4) end },
  { 'forest', function(d) for _, q in ipairs({ { 30, 4 }, { 14, 14 }, { 46, 14 } }) do local x, y = q[1], q[2]; d.fill(x - 2, y + 32, 4, 10); d.white({ x, y, x - 13, y + 33, x + 13, y + 33 }, 3); d.line({ x - 5, y + 20, x + 3, y + 20 }, 2) end end },
  { 'mountain', function(d) d.white({ 26, 50, 43, 18, 59, 50 }, 3); d.white({ 1, 50, 22, 8, 43, 50 }, 3); d.poly({ 22, 8, 14, 24, 20, 21, 24, 27, 30, 24 }); d.line({ 46, 32, 50, 44 }, 2) end },
  { 'water', function(d) for i = 0, 2 do local y, x = 16 + i * 14, i % 2 * 6; d.line({ x, y, x + 7, y - 6, x + 14, y, x + 21, y + 4, x + 28, y - 4, x + 35, y, x + 42, y + 4, x + 52, y - 4 }, 3) end end },
  { 'road', function(d) d.box(27, 6, 6, 48, 2); d.white({ 14, 10, 46, 10, 56, 17, 46, 24, 14, 24 }, 3); d.white({ 46, 28, 14, 28, 4, 35, 14, 42, 46, 42 }, 3); d.line({ 20, 17, 40, 17 }, 2); d.line({ 20, 35, 40, 35 }, 2); d.line({ 18, 54, 42, 54 }, 3) end },
  { 'ship', function(d) d.poly({ 5, 40, 55, 40, 46, 52, 14, 52 }); d.line({ 29, 4, 29, 40 }, 3); d.white({ 33, 8, 50, 20, 50, 34, 33, 34 }, 3); d.white({ 25, 12, 10, 34, 25, 34 }, 3); d.line({ 0, 57, 10, 54, 20, 57, 30, 54, 40, 57, 50, 54, 60, 57 }, 2) end },
  { 'cave', function(d) d.white({ 3, 52, 6, 30, 18, 14, 34, 8, 48, 18, 56, 34, 58, 52 }, 3); d.poly({ 18, 52, 20, 36, 30, 27, 40, 36, 43, 52 }); d.line({ 12, 32, 16, 26 }, 2); d.line({ 46, 26, 50, 34 }, 2) end },
  { 'x', function(d) d.line({ 12, 10, 48, 50 }, 8); d.line({ 48, 10, 12, 50 }, 8) end },
}
local STAMP = {}
for _, s in ipairs(STAMPS) do STAMP[s[1]] = s[2] end
local SZ = 0.95                          -- the size of a stamp on the map

local function cost() local n = #map.stamps * 9 + #map.pins * 4; for _, s in ipairs(map.strokes) do n = n + 1 + #s // 120 end return n end
local blocked = false
local function full(quiet) if cost() < 760 then return false end; if quiet then return true end; U.say('The map is full', 'The screen cannot show more than this. Rub something out first.'); return true end
local function draw_map(g, m, x, y, s, max)
  local l, left = m.strokes, max
  if max then l = {}; for _, q in ipairs(m.strokes) do left = left - 1 - #q // 120; if left <= 0 then break end; l[#l + 1] = q end end
  U.draw_strokes(g, l, x, y, s)
  for _, t in ipairs(m.stamps) do
    if left then left = left - 9; if left <= 0 then break end end
    if STAMP[t[1]] then STAMP[t[1]](U.pen(g, x + math.floor(t[2] * s), y + math.floor(t[3] * s), SZ * s)) end
  end
end
-- a pin stands with its point on the place; its number is its place in the story
local function draw_pin(g, x, y, n, on)
  local r = on and 19 or 15
  local cy = y - r - 12
  g:polygon({ x - r + 3, cy + r // 2, x + r - 3, cy + r // 2, x, y }, { fill = true })
  g:circle(x, cy, r, { fill = true }); g:circle(x, cy, r - (on and 6 or 3), { fill = true, color = 0 })
  local s = tostring(n)
  g:text(x - kit.width(kit.font('small'), s) // 2, cy - 9, s, { font = kit.font('small') })
end
local function frame(gg, x, y) gg:rect(x - 3, y - 3, MW + 6, MH + 6, { line_width = 3, radius = 4 }) end

------------------------------------------------------------------ the page to print

local function print_map()
  local g = U.svg()
  local s, PW = 1.6, 768
  U.center(g, 0, PW, 20, U.fit(book.name, PW - 60, 'large'), 'large')
  g:raw(('<g transform="translate(19 66) scale(%.2f)">'):format(s))
  frame(g, 0, 0); draw_map(g, map, 0, 0, 1)
  for i, p in ipairs(map.pins) do draw_pin(g, p.x, p.y, i) end
  g:raw('</g>')
  local top = 66 + math.floor(MH * s) + 26
  local cols, bottom = { top, top, top }, top
  local per = math.max(1, (#map.pins + 2) // 3)
  for i, p in ipairs(map.pins) do
    local c = (i - 1) // per + 1
    local x, y = 19 + (c - 1) * 246, cols[c]
    U.text(g, x, y, i .. '.'); y = U.para(g, x + 28, y, 204, (p.name ~= '' and p.name or 'A place') .. ', chapter ' .. p.ch, 'small')
    if p.line ~= '' then y = U.para(g, x + 28, y, 204, p.line, 'small') end
    cols[c] = y + 12; bottom = math.max(bottom, cols[c])
  end
  U.export('storymap', 'Map of ' .. U.safe(book.name) .. ' ' .. book.id .. '.html', U.page_html('Map of ' .. book.name, g:done(), PW, math.max(1000, bottom + 10)))
end

------------------------------------------------------------------ screens

local S = {}
local function open_book(b) book, map, pad, picked, pinning, tool, moving = b, load_map(b), nil, nil, false, 'pen', nil; sort(); U.go('map') end
local function title_of(p) return p.name ~= '' and p.name or 'A place' end
function S.home(gg)
  U.head(gg, 'Story Map', #books == 0 and 'Every story happens somewhere' or U.n(#books, 'map'))
  if #books == 0 then U.mid(gg, function(gg)
    local d = U.pen(gg, 60, 100, 1)
    d.white({ 0, 10, 90, 0, 180, 12, 270, 0, 360, 10, 354, 130, 360, 256, 270, 246, 180, 258, 90, 246, 0, 256, 6, 130 }, 4)
    for _, x in ipairs({ 90, 180, 270 }) do for i = 0, 7 do d.line({ x, 16 + i * 29, x, 28 + i * 29 }, 1) end end
    for _, t in ipairs({ { 'castle', 250, 24 }, { 'mountain', 118, 34 }, { 'mountain', 164, 22 }, { 'forest', 26, 40 }, { 'house', 30, 172 }, { 'water', 196, 176 }, { 'ship', 262, 150 }, { 'x', 146, 170 } }) do STAMP[t[1]](U.pen(gg, 60 + t[2], 100 + t[3], 1.1)) end
    for _, p in ipairs({ { 98, 208 }, { 112, 214 }, { 128, 212 }, { 74, 160 }, { 82, 146 }, { 96, 134 }, { 112, 126 }, { 130, 122 }, { 150, 120 }, { 170, 120 }, { 190, 118 }, { 210, 112 }, { 228, 104 }, { 242, 96 } }) do d.dot(p[1], p[2], 3) end
    U.para(gg, 40, 392, W - 80, 'Draw the lands of the book you are reading. Stamp the towns and mountains, and put a pin where something happened.', 'medium')
    U.para(gg, 40, 510, W - 80, 'Later you can walk the map in the order of the chapters.', 'medium')
  end) end
  local a, b = U.pager(gg, 'home', #books, 3, 684)
  for i = a, b do
    local k, y = books[i], 78 + (i - a) * 200
    gg:rect(12, y, W - 24, 190, { line_width = 2, radius = 12 })
    local s = 0.33
    gg:rect(24, y + 9, math.floor(MW * s) + 2, math.floor(MH * s) + 2, { line_width = 1, radius = 2 })
    k.small = k.small or load_map(k)
    draw_map(gg, k.small, 25, y + 10, s, 240)
    for j, p in ipairs(k.small.pins) do if j <= 20 then gg:circle(25 + math.floor(p.x * s), y + 10 + math.floor(p.y * s), 4, { fill = true }) end end
    local yy = U.para(gg, 194, y + 20, W - 226, k.name, 'medium', 3)
    U.text(gg, 194, yy + 8, #k.small.pins == 0 and 'No pins yet' or U.n(#k.small.pins, 'pin')); U.text(gg, 194, yy + 34, 'begun ' .. U.date(k.day, true))
    U.hit(12, y, W - 24, 190, function() open_book(k) end)
  end
  U.bar(gg, { { '+ New map', function()
    U.ask('Which book is it for?', '', function(s)
      local id = 0
      for _, k in ipairs(books) do id = math.max(id, k.id) end
      local k = { id = id + 1, name = s ~= '' and s or 'A story', day = U.today() }
      U.remove(file(k)); table.insert(books, 1, k); save_books(); open_book(k); U.go('draw')
    end, 80)
  end, { on = true } } })
end
local MX, MY = 12, 52
local function card(gg, p, i, y)
  U.text(gg, 16, y, U.fit(i .. '. ' .. title_of(p), W - 150, 'large'), 'large'); U.right(gg, W - 16, y + 6, 'Chapter ' .. p.ch)
  U.para(gg, 16, y + 38, W - 32, p.line ~= '' and p.line or 'Nothing written about it yet.', 'medium', 3)
end
function S.map(gg)
  U.text(gg, 14, 14, U.fit(book.name, W - 28, 'medium'), 'medium')
  frame(gg, MX, MY); draw_map(gg, map, MX, MY, 1)
  local sel
  for i, p in ipairs(map.pins) do if p == picked then sel = i else draw_pin(gg, MX + p.x, MY + p.y, i) end end
  if sel then draw_pin(gg, MX + picked.x, MY + picked.y, sel, true) end
  local y = MY + MH + 14
  if pinning then U.text(gg, 16, y, 'Tap the map where it happened.', 'large')
  elseif sel then
    card(gg, picked, sel, y)
    U.hit(0, y, W, 140, function() U.go('pin', picked) end)
  else
    U.para(gg, 16, y, W - 32, #map.pins == 0 and (#map.strokes + #map.stamps == 0 and 'An empty sheet. Tap Draw to begin the map, then Pin for the places where something happened.' or 'Tap Pin, then the place where something happened.') or 'Tap a pin to read it. Tap its words to change them.', 'medium', 4)
  end
  U.bar(gg, { { 'Back', function() if pinning then pinning = false else U.back() end end }, { 'Draw', function() pinning = false; U.go('draw') end }, { 'Pin', function() if not full() then pinning, picked = not pinning, nil end end, { on = pinning } },
    { 'Walk', function() pinning = false; U.page.pins = 1; U.go('pins') end }, { 'More', function()
      U.menu(U.fit(book.name, 380, 'medium'), { { 'Print the map', print_map }, { 'Rename', function() U.ask('Which book is it for?', book.name, function(s) if s ~= '' then book.name = s; save_books() end end, 80) end },
        { 'Delete', function() U.sure('Delete this map?', 'The drawing and its pins go too. This cannot be undone.', 'Delete', function()
          U.remove(file(book)); for i, k in ipairs(books) do if k == book then table.remove(books, i) break end end; save_books(); book, map = nil, nil; U.home() end) end } })
    end } })
end
local function tap_map(x, y)
  if pinning then
    local id, ch = 0, 1
    for _, p in ipairs(map.pins) do if p.id > id then id, ch = p.id, p.ch end end
    local p = { id = id + 1, x = math.max(16, math.min(MW - 16, x)), y = math.max(44, y), name = '', ch = ch, line = '' }
    map.pins[#map.pins + 1] = p; pinning, picked = false, p; save(); U.go('pin', p)
    return
  end
  local best, bd = nil, 34 * 34
  for _, p in ipairs(map.pins) do local dx, dy = p.x - x, p.y - 24 - y; local d = dx * dx + dy * dy; if d < bd then best, bd = p, d end end
  picked = best
end
function S.pin(gg, p)
  U.head(gg, 'What happened here?', book.name)
  local d = U.pen(gg, 190, 84, 1)
  d.poly({ 16, 62, 84, 62, 50, 118 }); d.dot(50, 44, 40); d.hollow(50, 44, 30); d.line({ 10, 122, 34, 116 }, 3); d.line({ 66, 116, 90, 122 }, 3)
  local n = 0
  for i, q in ipairs(map.pins) do if q == p then n = i end end
  U.center(gg, 190, 100, 114, tostring(n), 'large')
  local function field(y, h, label, v, fn, lines)
    gg:rect(12, y, W - 24, h, { line_width = 2, radius = 12 }); U.text(gg, 28, y + 10, label)
    U.para(gg, 28, y + 38, W - 60, v ~= '' and v or 'tap to write', v ~= '' and 'medium' or 'small', lines); U.hit(12, y, W - 24, h, fn)
  end
  field(236, 80, 'The place', p.name, function() U.ask('What is this place called?', p.name, function(s) p.name = s; save() end, 60) end, 1)
  gg:rect(12, 328, W - 24, 84, { line_width = 2, radius = 12 }); U.text(gg, 28, 338, 'Chapter')
  U.btn(gg, 120, 344, 84, 52, '-', function() p.ch = math.max(1, p.ch - 1); save() end); U.btn(gg, 372, 344, 84, 52, '+', function() p.ch = math.min(999, p.ch + 1); save() end)
  U.center(gg, 204, 168, 354, tostring(p.ch), 'large')
  U.hit(210, 332, 156, 76, function() U.ask('Which chapter? A number', tostring(p.ch), function(s) local c = tonumber(s:match('%d+')); if c then p.ch = math.floor(math.max(1, math.min(999, c))); save() end end, 6) end)
  field(424, 156, 'What happened', p.line, function() U.ask('What happened here?', p.line, function(s) p.line = s; save() end, 160) end, 4)
  U.center(gg, 0, W, 610, 'Pins are numbered in the order of the chapters.')
  U.bar(gg, { { 'Take out', function() U.sure('Take out this pin?', 'Its words go too.', 'Take out', function() for i, q in ipairs(map.pins) do if q == p then table.remove(map.pins, i) break end end; picked = nil; save(); U.back() end) end }, { 'Done', U.back, { on = true } } })
end
function S.pins(gg)
  local n = #map.pins
  U.head(gg, 'In the order of the story', n == 0 and book.name or U.n(n, 'pin') .. '. Tap one to start there.')
  if n == 0 then
    draw_pin(gg, 240, 240, 1, true)
    U.para(gg, 40, 290, W - 80, 'There are no pins yet. Go back, tap Pin, and tap the map where something happened.', 'medium')
  end
  local a, b = U.pager(gg, 'pins', n, 6, 684)
  for i = a, b do
    local p, y = map.pins[i], 80 + (i - a) * 100
    draw_pin(gg, 38, y + 52, i)
    if i < b then for k = 0, 3 do gg:circle(38, y + 62 + k * 10, 2, { fill = true }) end end
    U.text(gg, 76, y + 8, U.fit(title_of(p), W - 210, 'medium'), 'medium'); U.right(gg, W - 16, y + 11, 'Chapter ' .. p.ch); U.para(gg, 76, y + 36, W - 96, p.line, 'small', 2)
    U.hit(0, y, W, 98, function() U.page.walk = i; U.go('walk') end)
  end
  U.bar(gg, { { 'Back', U.back }, { 'Walk the map', function() U.page.walk = 1; U.go('walk') end, { on = n > 0, off = n == 0 } } })
end
function S.walk(gg)
  local n = #map.pins
  U.pager(gg, 'walk', n, 1)
  local i = U.page.walk
  local p, q = map.pins[i], map.pins[i - 1]
  U.text(gg, 14, 14, U.fit(book.name, W - 130, 'medium'), 'medium'); U.right(gg, W - 14, 17, i .. ' of ' .. n)
  frame(gg, MX, MY); draw_map(gg, map, MX, MY, 1)
  for k = math.max(2, i - 12), i - 1 do local c, e = map.pins[k - 1], map.pins[k]; gg:line(MX + c.x, MY + c.y, MX + e.x, MY + e.y, { line_width = 1 }) end
  if q then                                                     -- the way from the pin before, as footprints
    local dx, dy = p.x - q.x, p.y - q.y
    local l = math.max(1, math.sqrt(dx * dx + dy * dy))
    for k = 1, math.min(40, math.floor(l / 13)) do local s = k % 2 == 0 and 4 or -4; gg:circle(MX + math.floor(q.x + dx / l * k * 13 - dy / l * s), MY + math.floor(q.y + dy / l * k * 13 + dx / l * s), 4, { fill = true }) end
    draw_pin(gg, MX + q.x, MY + q.y, i - 1)
  end
  draw_pin(gg, MX + p.x, MY + p.y, i, true)
  card(gg, p, i, MY + MH + 14)
  U.bar(gg, { { 'Back', U.back }, { '<', function() U.page.walk = i - 1 end, { off = i == 1 } }, { '>', function() U.page.walk = i + 1 end, { off = i == n } } })
end
local function setup()
  pad = U.pad({ x = 12, y = 14, w = MW, h = MH, strokes = map.strokes, pen = pad and pad.pen or 4 })
  pad.changed = function() map.strokes = pad.strokes; save() end
end
function S.draw(gg)
  if not pad or pad.strokes ~= map.strokes then setup() end
  frame(gg, pad.x, pad.y); draw_map(gg, map, pad.x, pad.y, 1)
  if type(pad.live) == 'table' then U.draw_strokes(gg, { pad.live }, pad.x, pad.y) end
  if #map.strokes + #map.stamps == 0 and not pad.live then U.center(gg, 0, W, 240, 'Draw a coast, a river, a border', 'medium'); U.center(gg, 0, W, 272, 'or choose a stamp and tap the map', 'medium') end
  for _, p in ipairs(map.pins) do gg:circle(pad.x + p.x, pad.y + p.y, 5, { fill = true }) end
  for i, b in ipairs({ { 'Fine', 2 }, { 'Pen', 4 }, { 'Brush', 9 }, { 'Eraser', 0 } }) do U.btn(gg, 12 + (i - 1) * 93, 546, 87, 46, b[1], function() tool, pad.pen, moving = 'pen', b[2], nil end, { on = tool == 'pen' and pad.pen == b[2], font = 'small' }) end
  U.btn(gg, 384, 546, 84, 46, 'Undo', function() U.pad_undo(pad) end, { font = 'small', off = not pad.before })
  for i, s in ipairs(STAMPS) do
    local x, y = 12 + (i - 1) % 5 * 92, 600 + (i - 1) // 5 * 66
    gg:rect(x, y, 88, 62, { line_width = tool == s[1] and 5 or 1, radius = 10 }); s[2](U.pen(gg, x + 18, y + 5, 0.86))
    U.hit(x, y, 88, 62, function() tool, moving = s[1], nil end)
  end
  if tool ~= 'pen' or moving then U.hit(pad.x, pad.y, pad.w, pad.h, function() end) end
  local hint = moving and 'Tap its new place' or tool ~= 'pen' and 'Tap a stamp to move it' or nil
  if hint then U.text(gg, 22, U.BAR_Y + 17, hint); U.btn(gg, 244, U.BAR_Y, 224, 54, 'Done', U.back, { on = true })
  else U.bar(gg, { { 'Done', U.back, { on = true } } }) end
end
local function put(x, y)
  local half = math.floor(30 * SZ)
  local nx, ny = math.max(0, math.min(MW - half * 2, x - half)), math.max(0, math.min(MH - half * 2, y - half))
  if moving then moving[2], moving[3] = nx, ny; moving = nil; save(); return end
  for i = #map.stamps, 1, -1 do
    local t = map.stamps[i]
    if x >= t[2] + 6 and x < t[2] + half * 2 - 6 and y >= t[3] + 6 and y < t[3] + half * 2 - 6 then
      U.menu('This stamp', { { 'Move it', function() moving = t end }, { 'Take it away', function() table.remove(map.stamps, i); save() end } })
      return
    end
  end
  if not full() then map.stamps[#map.stamps + 1] = { tool, nx, ny }; save() end
end
-- a pin that was left without a word is not kept
function U.leave(name)
  if name == 'pin' and U.arg and U.arg.name == '' and U.arg.line == '' and map then
    for i, q in ipairs(map.pins) do if q == U.arg then table.remove(map.pins, i); picked = nil; save() break end end
  elseif name == 'draw' then pad, moving = nil, nil
  elseif name == 'map' then picked, pinning = nil, false end
end
U.run(S, {
  load = function() books = {}; for _, f in ipairs(U.rows('books.txt')) do if tonumber(f[1]) then books[#books + 1] = { id = tonumber(f[1]), name = f[2] or '', day = tonumber(f[3]) or 0 } end end end,
  pointer = function(ev)
    if U.cur == 'draw' and pad then
      if tool == 'pen' and not moving then
        local x, y = (ev.x or 0) - pad.x, (ev.y or 0) - pad.y
        if ev.phase == 'down' and pad.pen > 0 and x >= 0 and y >= 0 and x < MW and y < MH and full(true) then blocked = true end
        if blocked then if ev.phase == 'up' then blocked = false; full() end; return true end      -- said when the finger lifts: a box opened sooner would be closed by it
        return U.pad_input(pad, ev)
      end
      local x, y = math.floor((ev.x or 0) - pad.x), math.floor((ev.y or 0) - pad.y)
      if x < 0 or y < 0 or x >= MW or y >= MH then return false end
      if ev.phase == 'up' then put(x, y) end
      return true
    elseif U.cur == 'map' and map then
      local x, y = math.floor((ev.x or 0) - MX), math.floor((ev.y or 0) - MY)
      if x < 0 or y < 0 or x >= MW or y >= MH then return false end
      if ev.phase == 'up' then tap_map(x, y) end
      return true
    end
    return false
  end,
})
if rawget(_G, '__TEST') then __TEST.api.map = function() return map end; __TEST.api.books = function() return books end end
