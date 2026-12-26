-- Field Notes (MIT): a nature journal. A sketch, a name if you know it, the place, the day and a line;
-- and when each thing comes back, year by year. notes.txt lists the pages; a sketch is s<id>.txt.
-- It never names what was seen, and never says what is safe to eat.
local U = require('ui')
local W, H = kit.W, kit.H
local notes, cur, pad = {}, nil, nil     -- { id, kind, name, place, day, line }
local shown = {}
local PW, PH = 440, 380
local SAFE = 'This app does not say what is safe to eat.'

local KINDS = {
  { 'bird', 'Bird', function(d) d.white({ 8, 34, 20, 24, 32, 20, 42, 26, 52, 38, 74, 46, 76, 54, 54, 54, 42, 62, 28, 60, 18, 50, 18, 38 }, 3); d.dot(27, 31, 3); d.line({ 32, 42, 44, 52, 58, 47 }, 3); d.line({ 30, 61, 28, 72 }, 3); d.line({ 38, 62, 38, 72 }, 3); d.line({ 14, 73, 62, 73 }, 3) end },
  { 'plant', 'Plant', function(d) d.line({ 40, 74, 40, 36 }, 3); for i = 0, 5 do local t = i * math.pi / 3; d.disc(40 + math.sin(t) * 14, 24 - math.cos(t) * 14, 7, 3) end; d.disc(40, 24, 7, 3); d.dot(40, 24, 3); d.white({ 40, 66, 22, 60, 14, 46, 32, 50 }, 3); d.white({ 40, 58, 58, 54, 66, 40, 48, 43 }, 3) end },
  { 'tree', 'Tree', function(d) d.white({ 34, 76, 36, 52, 44, 52, 46, 76 }, 3); d.disc(24, 42, 16, 3); d.disc(56, 42, 16, 3); d.disc(40, 24, 20, 3); d.hollow(40, 42, 17); d.line({ 26, 57, 54, 57 }, 3); d.line({ 32, 30, 36, 34 }, 2); d.line({ 48, 22, 52, 26 }, 2); d.line({ 20, 44, 24, 48 }, 2) end },
  { 'insect', 'Insect', function(d) d.line({ 40, 24, 32, 8 }, 2); d.line({ 40, 24, 48, 8 }, 2); d.white({ 38, 34, 14, 14, 6, 24, 12, 42, 36, 46 }, 3); d.white({ 42, 34, 66, 14, 74, 24, 68, 42, 44, 46 }, 3); d.white({ 37, 46, 16, 48, 16, 64, 28, 68, 38, 54 }, 3); d.white({ 43, 46, 64, 48, 64, 64, 52, 68, 42, 54 }, 3); d.fill(37, 22, 6, 44, 3); d.dot(18, 28, 3); d.dot(62, 28, 3) end },
  { 'animal', 'Animal', function(d) d.white({ 26, 34, 20, 6, 30, 4, 38, 30, 44, 30, 52, 4, 61, 7, 55, 34, 62, 48, 54, 64, 40, 70, 26, 64, 18, 48 }, 3); d.dot(31, 46, 3); d.dot(49, 46, 3); d.poly({ 36, 54, 44, 54, 40, 59 }); d.line({ 24, 56, 8, 53 }, 2); d.line({ 56, 56, 72, 53 }, 2) end },
  { 'mushroom', 'Mushroom', function(d) d.white({ 32, 42, 30, 70, 38, 74, 50, 70, 47, 42 }, 3); d.white({ 8, 44, 12, 26, 26, 12, 42, 8, 58, 14, 69, 28, 72, 44, 56, 47, 24, 47 }, 3); d.disc(28, 28, 5, 2); d.disc(50, 24, 4, 2); d.disc(44, 37, 3, 2); d.line({ 14, 75, 66, 75 }, 2) end },
  { 'sky', 'Sky', function(d) d.disc(50, 26, 13, 3); for i = 0, 7 do local t = i * math.pi / 4; d.line({ 50 + math.cos(t) * 18, 26 + math.sin(t) * 18, 50 + math.cos(t) * 25, 26 + math.sin(t) * 25 }, 2) end; d.disc(22, 54, 12, 3); d.disc(54, 56, 11, 3); d.disc(38, 46, 15, 3); d.hollow(38, 55, 13); d.hollow(24, 55, 9); d.hollow(52, 57, 8); d.line({ 20, 67, 56, 67 }, 3) end },
  { 'other', 'Other', function(d) d.disc(34, 34, 22, 4); d.line({ 50, 50, 70, 70 }, 7); d.line({ 23, 30, 28, 23, 35, 21 }, 2) end },
}
local KIND = {}
for _, k in ipairs(KINDS) do KIND[k[1]] = k end

local function sort() table.sort(notes, function(a, b) if a.day ~= b.day then return a.day > b.day end; return a.id > b.id end) end
local function save()
  sort()
  local r = {}
  for i, n in ipairs(notes) do r[i] = { n.id, n.kind, n.name, n.place, n.day, n.line } end
  U.save('notes.txt', r)
end
local function file(n) return 's' .. n.id .. '.txt' end
local function strokes(n)
  if not shown[n.id] then
    local c = 0
    for _ in pairs(shown) do c = c + 1 end
    if c >= 5 then shown = {} end
    shown[n.id] = U.text_strokes(kit.read(file(n)))
  end
  return shown[n.id]
end
local function drop(n)
  U.remove(file(n)); shown[n.id] = nil
  for i, q in ipairs(notes) do if q == n then table.remove(notes, i) break end end
  save()
end
local function called(n) return n.name ~= '' and n.name or KIND[n.kind][2] end
local function careful(n) return n.kind == 'plant' or n.kind == 'mushroom' end
local function icon(g, kind, x, y, s) KIND[kind][3](U.pen(g, math.floor(x), math.floor(y), s)) end
-- the sketch, or the picture of its kind when nothing is drawn
local function sketch(g, n, x, y, s)
  local l = strokes(n)
  if #l > 0 then U.draw_strokes(g, l, x, y, s) else local k = 3 * s; icon(g, n.kind, x + PW * s / 2 - 40 * k, y + PH * s / 2 - 40 * k, k) end
end
local function number(n) for i, q in ipairs(notes) do if q == n then return #notes - i + 1 end end return 0 end
local function draw_page(g, n, x, y)
  g:rect(x, y, 460, 690, { line_width = 3, radius = 14 })
  for i = 0, 10 do g:circle(x + 30 + i * 40, y + 15, 5, { fill = true }); g:line(x + 30 + i * 40, y - 9, x + 30 + i * 40, y + 15, { line_width = 4 }) end
  sketch(g, n, x + 10, y + 30, 1)
  g:line(x + 14, y + 418, x + 446, y + 418, { line_width = 2 })
  icon(g, n.kind, x + 14, y + 426, 0.75)
  U.text(g, x + 88, y + 428, U.fit(called(n), 350, 'large'), 'large')
  U.text(g, x + 88, y + 464, U.fit(U.date(n.day, true) .. (n.place ~= '' and ', ' .. n.place or ''), 350))
  local rows = kit.wrap(n.line, 'medium', 420)
  for i = 0, 4 do
    local ly = y + 530 + i * 30
    g:line(x + 18, ly, x + 442, ly, { line_width = 1 })
    if rows[i + 1] and n.line ~= '' then U.text(g, x + 20, ly - 25, rows[i + 1], 'medium') end
  end
  if careful(n) then U.text(g, x + 20, y + 662, SAFE) else U.right(g, x + 440, y + 662, 'Page ' .. number(n)) end
end

------------------------------------------------------------------ names that come back

local function groups()
  local by, out = {}, {}
  for _, n in ipairs(notes) do
    if n.name ~= '' then
      local k = n.name:lower()
      if not by[k] then by[k] = { name = n.name, kind = n.kind, list = {}, years = {}, months = {} }; out[#out + 1] = by[k] end
      local q, y, m = by[k], U.civil(n.day)
      q.list[#q.list + 1] = n; q.months[m] = true
      if not q.years[y] or n.day < q.years[y] then q.years[y] = n.day end
    end
  end
  table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
  return out
end
local LET = { 'J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D' }
local function when(q)
  local y = U.civil(U.today())
  if q.years[y] then return 'First seen this year on ' .. U.date(q.years[y]) end
  for k = y - 1, y - 60, -1 do if q.years[k] then return 'Not yet this year. In ' .. k .. ': ' .. U.date(q.years[k]) end end
  return ''
end
local SX, CW = 24, 36                    -- the strip: its left edge, a month's width
local function month_x(day) local y, m, d = U.civil(day); local len = (m == 12 and U.days(y + 1, 1, 1) or U.days(y, m + 1, 1)) - U.days(y, m, 1); return SX + (m - 1) * CW + (d - 1) * CW // len end

------------------------------------------------------------------ screens

local S = {}
local function open_edit(n) cur, pad = n, nil; U.go('edit') end
local function open_page(list, i) U.page.page = i; U.go('page', list) end
local function scene(gg)                                        -- a bird on a branch, a mushroom, a pencil at work
  local d = U.pen(gg, 40, 96, 1)
  d.box(20, 20, 360, 250, 3, 12); for i = 0, 8 do d.dot(48 + i * 38, 34, 4); d.line({ 48 + i * 38, 12, 48 + i * 38, 34 }, 4) end
  d.line({ 40, 176, 120, 168, 200, 174, 262, 160 }, 5); d.line({ 200, 174, 226, 190 }, 3)
  d.white({ 226, 190, 240, 184, 252, 192, 240, 200 }, 2); d.white({ 262, 160, 274, 148, 288, 150, 278, 163 }, 2)
  icon(gg, 'bird', 130, 158, 1.45); icon(gg, 'plant', 82, 280, 0.9)
  for i = 0, 2 do d.line({ 130, 214 + i * 16, 230 - i * 24, 214 + i * 16 }, 2) end
  d.white({ 236, 236, 330, 142, 344, 156, 250, 250 }, 3); d.poly({ 236, 236, 250, 250, 228, 258 }); d.line({ 318, 154, 332, 168 }, 3)
end
function S.home(gg)
  local places = {}
  local np = 0
  for _, n in ipairs(notes) do if n.place ~= '' and not places[n.place:lower()] then places[n.place:lower()] = true; np = np + 1 end end
  U.head(gg, 'Field Notes', #notes == 0 and 'What did you see today?' or U.n(#notes, 'page') .. (np > 0 and ', ' .. U.n(np, 'place') or ''))
  if #notes == 0 then
    scene(gg)
    U.para(gg, 40, 420, W - 80, 'The first swallow, a beetle on the step, a strange cloud. Sketch it with your finger, and write where and when.', 'medium')
    U.para(gg, 40, 560, W - 80, 'After a year or two, these pages show you when each one comes back.', 'medium')
    U.btn(gg, 60, 650, W - 120, 66, '+ New sighting', function() U.go('kind') end, { on = true, font = 'large' })
    return
  end
  local a, b = U.pager(gg, 'home', #notes, 4, 684)
  for i = a, b do
    local n, k = notes[i], i - a
    local x, y = 12 + (k % 2) * 234, 76 + (k // 2) * 302
    gg:rect(x, y, 222, 292, { line_width = 2, radius = 10 })
    for j = 0, 5 do gg:circle(x + 21 + j * 36, y + 9, 3, { fill = true }); gg:line(x + 21 + j * 36, y - 5, x + 21 + j * 36, y + 9, { line_width = 2 }) end
    sketch(gg, n, x + 5, y + 20, 0.48)
    gg:line(x + 8, y + 208, x + 214, y + 208)
    U.text(gg, x + 12, y + 216, U.fit(called(n), 200, 'medium'), 'medium')
    U.text(gg, x + 12, y + 244, U.date(n.day, true))
    U.text(gg, x + 12, y + 266, U.fit(n.place, 200))
    U.hit(x, y, 222, 292, function() open_page(notes, i) end)
  end
  U.bar(gg, { { '+ New', function() U.go('kind') end, { on = true } }, { 'Comes back', function() U.page.back = 1; U.go('names') end }, { 'Places', function() U.page.places = 1; U.go('places') end } })
end
function S.kind(gg)
  U.head(gg, 'New sighting', 'What kind of thing was it?')
  for i, k in ipairs(KINDS) do
    local x, y = 12 + ((i - 1) % 2) * 234, 84 + ((i - 1) // 2) * 160
    gg:rect(x, y, 222, 150, { line_width = 2, radius = 12 })
    k[3](U.pen(gg, x + 66, y + 14, 1.1)); U.center(gg, x, 222, y + 114, k[2], 'medium')
    U.hit(x, y, 222, 150, function()
      if cur and U.arg == 'change' then cur.kind = k[1]; save(); U.back(); return end
      local id = 0
      for _, n in ipairs(notes) do id = math.max(id, n.id) end
      local n = { id = id + 1, kind = k[1], name = '', place = '', day = U.today(), line = '' }
      U.remove(file(n)); shown[n.id] = nil
      notes[#notes + 1] = n; save(); U.home(); open_edit(n)
    end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
-- known answers to tap, or a new one to type
local function choose(title, field, max)
  local seen, list = {}, {}
  for _, n in ipairs(notes) do
    local v = n[field]
    if v ~= '' and n ~= cur and not seen[v:lower()] and (field == 'place' or n.kind == cur.kind) then seen[v:lower()] = true; list[#list + 1] = v end
  end
  local function set(s) cur[field] = s; save() end
  local function type_it() U.ask(title, cur[field], set, max) end
  if #list == 0 then type_it(); return end
  U.page.pick = 1
  U.go('pick', { title = title, list = list, set = set, type_it = type_it, now = cur[field] })
end
function S.pick(gg, o)
  U.head(gg, o.title, 'Tap one you have written before')
  local a, b = U.pager(gg, 'pick', #o.list, 8, 672)
  for i = a, b do U.btn(gg, 12, 80 + (i - a) * 72, W - 24, 62, U.fit(o.list[i], W - 60, 'medium'), function() U.back(); o.set(o.list[i]) end, { on = false }) end
  U.bar(gg, { { 'Back', U.back }, { 'Write a new one', function() U.back(); o.type_it() end, { on = true } } })
end
local function choose_day()
  local t = U.today()
  local function set(day) cur.day = day; save() end
  U.menu('When was it?', { { 'Today', function() set(t) end }, { 'Yesterday', function() set(t - 1) end }, { 'Two days ago', function() set(t - 2) end },
    { 'Another day', function()
      U.ask('Which day? Like 2026-04-14', '', function(s)
        local y, m, d = s:match('^(%d%d%d%d)%D(%d+)%D(%d+)$')
        y, m, d = tonumber(y), tonumber(m), tonumber(d)
        local day = y and m >= 1 and m <= 12 and d >= 1 and d <= 31 and U.days(y, m, d)
        local _, m2 = U.civil(day or 0)
        if not day or m2 ~= m then U.say('I did not get that date', 'Write it like 2026-04-14: year, month, day.') elseif day > t then U.say('That day is still to come', 'Choose today or a day before it.') else set(day) end
      end, 10)
    end } })
end
local function field(gg, x, y, w, label, v, fn)
  gg:rect(x, y, w, 62, { line_width = 2, radius = 10 })
  U.text(gg, x + 12, y + 6, label); U.text(gg, x + 12, y + 30, v ~= '' and U.fit(v, w - 24, 'medium') or 'tap to add', v ~= '' and 'medium' or 'small')
  U.hit(x, y, w, 62, fn)
end
function S.edit(gg)
  local n = cur
  if not pad then
    pad = U.pad({ x = 20, y = 14, w = PW, h = PH, strokes = strokes(n), pen = 4 })
    pad.changed = function() shown[n.id] = pad.strokes; kit.write(file(n), U.strokes_text(pad.strokes)) end
  end
  if #pad.strokes == 0 and not pad.live then U.center(gg, 0, W, 180, 'Sketch it here with your finger', 'medium') end
  U.draw_pad(gg, pad)
  for i, b in ipairs({ { 'Fine', 2 }, { 'Pen', 4 }, { 'Brush', 9 }, { 'Eraser', 0 } }) do U.btn(gg, 12 + (i - 1) * 93, 406, 87, 46, b[1], function() pad.pen = b[2] end, { on = pad.pen == b[2], font = 'small' }) end
  U.btn(gg, 384, 406, 84, 46, 'Undo', function() U.pad_undo(pad) end, { font = 'small', off = not pad.before })
  field(gg, 12, 462, 340, 'Its name, if you know it', n.name, function() choose('What is it called?', 'name', 60) end)
  gg:rect(360, 462, 108, 62, { line_width = 2, radius = 10 }); icon(gg, n.kind, 386, 465, 0.7); U.hit(360, 462, 108, 62, function() U.go('kind', 'change') end)
  field(gg, 12, 532, 270, 'Where', n.place, function() choose('Where was it?', 'place', 60) end)
  field(gg, 290, 532, 178, 'When', U.date(n.day, true), choose_day)
  field(gg, 12, 602, W - 24, 'A line about it', n.line, function() U.ask('What was it doing? How did it look?', n.line, function(s) n.line = s; save() end, 200) end)
  U.center(gg, 0, W, 690, careful(n) and SAFE or 'Every change is kept as you make it.')
  U.bar(gg, { { 'Tear out', function() U.sure('Tear out this page?', 'This cannot be undone.', 'Tear out', function() drop(n); cur, pad = nil, nil; U.home() end) end }, { 'Done', function() U.back() end, { on = true } } })
end
function S.page(gg, list)
  for i = #list, 1, -1 do if number(list[i]) == 0 then table.remove(list, i) end end
  local n = #list
  if n == 0 then U.back(); return end
  U.pager(gg, 'page', n, 1)
  local i = U.page.page
  local p = list[i]
  draw_page(gg, p, 10, 22)
  if n > 1 then U.hit(10, 60, 150, 360, function() U.page.page = math.max(1, i - 1) end); U.hit(320, 60, 150, 360, function() U.page.page = math.min(n, i + 1) end) end
  U.bar(gg, { { 'Back', U.back }, { '<', function() U.page.page = i - 1 end, { off = i == 1 } }, { '>', function() U.page.page = i + 1 end, { off = i == n } }, { 'More', function()
    U.menu(U.fit(called(p), 380, 'medium'), { { 'Change this page', function() open_edit(p) end },
      { 'Print this page', function() local g = U.svg(); draw_page(g, p, 10, 20); U.export('fieldnotes', 'Field notes, ' .. U.safe(called(p)) .. ' ' .. p.id .. '.html', U.page_html('Field notes, ' .. called(p), g:done(), 480, 722)) end },
      { 'Tear it out', function() U.sure('Tear out this page?', 'This cannot be undone.', 'Tear out', function() drop(p); for k, q in ipairs(list) do if q == p then table.remove(list, k) break end end; if #list == 0 then U.home() end end) end } })
  end } })
end
function S.names(gg)
  local q = groups()
  U.head(gg, 'When it comes back', #q == 0 and 'A year in twelve squares' or 'Tap a name to see each year')
  if #q == 0 then
    for i = 1, 12 do gg:rect(SX + (i - 1) * CW, 150, CW, 40, { line_width = 1, radius = 1 }); U.center(gg, SX + (i - 1) * CW, CW, 196, LET[i]) end
    icon(gg, 'bird', SX + 3 * CW - 20, 92, 0.8)
    U.para(gg, 40, 260, W - 80, 'Give a sighting a name, and write that same name the next time. This page then shows the months it was here, and the first day of each year.', 'medium')
  end
  local a, b = U.pager(gg, 'back', #q, 4, 684)
  for i = a, b do
    local e, y = q[i], 78 + (i - a) * 150
    icon(gg, e.kind, 22, y, 0.62)
    U.text(gg, 84, y + 2, U.fit(e.name, W - 110, 'medium'), 'medium'); U.text(gg, 84, y + 29, U.fit(when(e), W - 100))
    for m = 1, 12 do
      local x = SX + (m - 1) * CW
      gg:rect(x, y + 58, CW, 34, { line_width = 1, radius = 1 })
      if e.months[m] then for k = 1, 5 do gg:line(x + k * 6, y + 61, x + k * 6, y + 89, { line_width = 3 }) end end
      U.center(gg, x, CW, y + 98, LET[m])
    end
    gg:line(12, y + 134, W - 12, y + 134)
    U.hit(0, y - 6, W, 144, function() U.page.years = 1; U.go('years', e.name:lower()) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.years(gg, key)
  local e
  for _, q in ipairs(groups()) do if q.name:lower() == key then e = q end end
  if not e then U.back(); return end
  icon(gg, e.kind, 14, 10, 0.8)
  U.text(gg, 92, 14, U.fit(e.name, W - 110, 'large'), 'large'); U.text(gg, 92, 50, U.n(#e.list, 'page') .. ' in the book')
  local ys = {}
  for y in pairs(e.years) do ys[#ys + 1] = y end
  table.sort(ys, function(p, q) return p > q end)
  for m = 1, 12 do U.center(gg, SX + (m - 1) * CW, CW, 98, LET[m]) end
  local a, b = U.pager(gg, 'years', #ys, 5, 672)
  for i = a, b do
    local y, top = ys[i], 124 + (i - a) * 106
    gg:line(SX, top + 24, SX + 12 * CW, top + 24, { line_width = 2 })
    for m = 0, 12 do gg:line(SX + m * CW, top + 16, SX + m * CW, top + 32) end
    for _, n in ipairs(e.list) do if U.civil(n.day) == y and n.day ~= e.years[y] then gg:line(month_x(n.day), top + 10, month_x(n.day), top + 38, { line_width = 3 }) end end
    gg:circle(month_x(e.years[y]), top + 24, 10, { fill = true })
    U.text(gg, SX, top + 50, tostring(y), 'medium'); U.text(gg, SX + 70, top + 52, 'first seen on ' .. U.date(e.years[y]))
  end
  U.bar(gg, { { 'Back', U.back }, { 'Its pages', function() open_page(e.list, 1) end, { on = true } } })
end
function S.places(gg)
  local by, list = {}, {}
  for _, n in ipairs(notes) do
    if n.place ~= '' then
      local k = n.place:lower()
      if not by[k] then by[k] = { name = n.place, list = {}, kinds = {}, set = {} }; list[#list + 1] = by[k] end
      local q = by[k]
      q.list[#q.list + 1] = n
      if not q.set[n.kind] then q.set[n.kind] = true; q.kinds[#q.kinds + 1] = n.kind end
    end
  end
  U.head(gg, 'Places', #list == 0 and 'Where you go looking' or 'What you met in each')
  if #list == 0 then icon(gg, 'tree', 140, 110, 2.4); U.para(gg, 40, 340, W - 80, 'Add a place to a page, such as the pond or the back step, and it is listed here.', 'medium') end
  local a, b = U.pager(gg, 'places', #list, 5, 684)
  for i = a, b do
    local q, y = list[i], 80 + (i - a) * 120
    gg:rect(12, y, W - 24, 110, { line_width = 2, radius = 12 })
    U.text(gg, 28, y + 10, U.fit(q.name, W - 60, 'medium'), 'medium')
    U.text(gg, 28, y + 40, U.n(#q.list, 'page')); U.text(gg, 28, y + 66, 'last ' .. U.ago(U.today() - q.list[1].day))
    for k = 1, math.min(5, #q.kinds) do icon(gg, q.kinds[k], W - 28 - k * 54, y + 46, 0.6) end
    U.hit(12, y, W - 24, 110, function() open_page(q.list, 1) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end

-- a page that was opened and left with nothing on it is not kept
function U.leave(name)
  if name == 'edit' and cur then
    local n = cur
    if n.name == '' and n.place == '' and n.line == '' and #strokes(n) == 0 then drop(n) end
    cur, pad = nil, nil
  end
end
U.run(S, {
  load = function()
    notes, shown = {}, {}
    for _, f in ipairs(U.rows('notes.txt')) do
      if tonumber(f[1]) then notes[#notes + 1] = { id = tonumber(f[1]), kind = KIND[f[2]] and f[2] or 'other', name = f[3] or '', place = f[4] or '', day = tonumber(f[5]) or 0, line = f[6] or '' } end
    end
    sort()
  end,
  pointer = function(ev) return U.cur == 'edit' and pad ~= nil and U.pad_input(pad, ev) end,
})
if rawget(_G, '__TEST') then __TEST.api.notes = function() return notes end end
