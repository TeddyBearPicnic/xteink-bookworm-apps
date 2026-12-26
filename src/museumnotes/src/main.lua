-- Museum Notes (MIT): a visit, the works you stopped at, a quick sketch of each, and why. The sketches
-- hang on a wall. visits.txt: one row per visit; v<id>.txt: its works; w<id>.txt: the sketch of a work.
local U = require('ui')
local W, H = kit.W, kit.H
local visits, visit, works, work, pad = {}, nil, {}, nil, nil     -- visits: { id, museum, day, with, n }
local shown, shown_n = {}, 0
local PW, PH = 440, 360
local WHY = { 'the colour', 'the light', 'a face', 'a hand', 'the size', 'it is funny', 'it is sad', 'the quiet', 'a small detail', 'how it is made', 'it felt familiar', 'unknown' }
local LOOK = {
  'Stay for three minutes. Nothing else is asked of you. See what turns up in the third one.',
  'Start in one corner and walk along the edges with your eyes before you go to the middle.',
  'Find the brightest spot. Then find the darkest. What happens between them?',
  'Where does the light come from? Follow it until it stops.',
  'Count the hands. If there are none, count something else.',
  'Step back until it is small. Then come close until it falls apart into marks.',
  'What would you hear if you stood inside it?',
  'What happened one minute before this? And one minute after?',
  'Find the part that the maker did quickly, and the part that took patience.',
  'Look away, and draw what you remember. Then look again. What did you leave out?',
  'Which colour is there only once?',
  'Find a shape that comes back somewhere else in the work.',
  'Cover half of it with your hand. Is the other half still a picture?',
  'Who or what is looking at you? Who is looking away?',
  'Imagine it in your kitchen. Where would it hang, or stand? What would it say at breakfast?',
  'What is the temperature in there? Is there any wind?',
  'Give it a title of your own before you read the label.',
  'Stand the way it stands. What do your shoulders do?',
  'Find something the maker could have left out. Why is it there?',
  'Ask it one question. You do not need an answer.',
  'Look at the edges, where it ends. What is just outside?',
  'Choose the smallest thing you can see, and give it a whole minute.',
}

------------------------------------------------------------------ keeping

local function list(s) local o = {}; for l in (s or ''):gmatch('[^\n]+') do o[#o + 1] = l end return o end
local function save_visits() local r = {}; for i, v in ipairs(visits) do r[i] = { v.id, v.museum, v.day, v.with, v.n, v.top, v.last } end; U.save('visits.txt', r) end
local function save()
  local r = { { 'N', visit.last or 0 } }
  for _, w in ipairs(works) do r[#r + 1] = { 'W', w.id, w.title, w.maker, w.year, w.room, table.concat(w.why, '\n'), w.fav and 1 or 0 } end
  U.save('v' .. visit.id .. '.txt', r)
  local top = 0
  for _, w in ipairs(works) do if w.fav then top = w.id end end
  if visit.n ~= #works or visit.top ~= top then visit.n, visit.top = #works, top; save_visits() end
end
local function open_visit(v)
  visit, works = v, {}
  for _, f in ipairs(U.rows('v' .. v.id .. '.txt')) do
    if f[1] == 'W' then works[#works + 1] = { id = tonumber(f[2]) or 0, title = f[3] or '', maker = f[4] or '', year = f[5] or '', room = f[6] or '', why = list(f[7]), fav = f[8] == '1' } end
  end
end
local function name(vid, id) return 'w' .. vid .. 'n' .. id .. '.txt' end
local function strokes(vid, id)
  local k = name(vid, id)
  if not shown[k] then
    if shown_n >= 8 then shown, shown_n = {}, 0 end
    shown[k] = U.text_strokes(kit.read(k)); shown_n = shown_n + 1
  end
  return shown[k]
end
local function cap(s) return (s:gsub('^%l', string.upper)) end

------------------------------------------------------------------ frames, a museum and an eye

local function star(g, x, y, r) local p = {}; for i = 0, 9 do local a, q = i * math.pi / 5, i % 2 == 0 and r or r * 0.42; p[#p + 1] = x + math.floor(math.sin(a) * q + 0.5); p[#p + 1] = y - math.floor(math.cos(a) * q + 0.5) end; g:polygon(p, { fill = true }) end
-- a picture frame around x, y, w, h (the picture's place); four kinds, by the number of the work
local function frame(g, k, x, y, w, h, t)
  k = k % 4
  local function r(o, lw, rad) g:rect(x - o, y - o, w + 2 * o, h + 2 * o, { line_width = lw, radius = rad or 1 }) end
  if k == 1 then r(t, 3); r(t - 4, 1); r(1, 2)
    for _, c in ipairs({ { -t, -t, 0, 0 }, { w + t - 1, -t, w, 0 }, { -t, h + t - 1, 0, h }, { w + t - 1, h + t - 1, w, h } }) do g:line(x + c[1], y + c[2], x + c[3], y + c[4], { line_width = 2 }) end
  elseif k == 2 then r(t, 2, 8); r(1, 3)
    local n = math.max(4, (w + t) // 18); for i = 0, n do local cx = x - t // 2 + (w + t) * i // n; g:circle(cx, y - t // 2, 2, { fill = true }); g:circle(cx, y + h + t // 2, 2, { fill = true }) end
    local m = math.max(3, (h + t) // 18); for i = 1, m - 1 do local cy = y - t // 2 + (h + t) * i // m; g:circle(x - t // 2, cy, 2, { fill = true }); g:circle(x + w + t // 2, cy, 2, { fill = true }) end
  elseif k == 3 then r(t, 5); r(1, 1)
  else r(t, 2); r(1, 2); for i = 0, (w + 2 * t) // 12 - 1 do g:line(x - t + 4 + i * 12, y - 2, x - t + 11 + i * 12, y - t + 1); g:line(x - t + 4 + i * 12, y + h + t - 2, x - t + 11 + i * 12, y + h + 1) end end
end
local function museum(g, x, y, s)
  local d = U.pen(g, x, y, s)
  d.white({ 20, 60, 150, 6, 280, 60 }, 4); d.line({ 46, 54, 150, 14, 254, 54 }, 2); d.disc(150, 38, 10, 3); d.box(24, 60, 252, 14, 3)
  for i = 0, 5 do local cx = 38 + i * 41; d.box(cx - 4, 74, 26, 7, 2); d.box(cx, 81, 18, 74, 3); d.line({ cx + 6, 84, cx + 6, 152 }, 1); d.line({ cx + 12, 84, cx + 12, 152 }, 1); d.box(cx - 4, 155, 26, 7, 2) end
  d.box(16, 162, 268, 10, 3); d.box(6, 172, 288, 10, 3); d.box(-4, 182, 308, 10, 3)
  d.fill(143, 104, 14, 51, 2)
end
local function eye(g, x, y, s)
  local d = U.pen(g, x, y, s)
  d.white({ 0, 50, 22, 26, 50, 11, 80, 6, 110, 11, 138, 26, 160, 50, 138, 72, 110, 86, 80, 91, 50, 86, 22, 72 }, 4)
  d.disc(80, 48, 33, 3); for i = 0, 23 do local a = i * math.pi / 12; d.line({ 80 + math.cos(a) * 19, 48 + math.sin(a) * 19, 80 + math.cos(a) * 29, 48 + math.sin(a) * 29 }, 2) end
  d.dot(80, 48, 15); d.hollow(86, 42, 5)
  for i = 0, 4 do local a = math.rad(-140 + i * 25); d.line({ 80 + math.cos(a) * 62, 58 + math.sin(a) * 58, 80 + math.cos(a) * 76, 58 + math.sin(a) * 76 }, 3) end
end
local function details(w)
  local o = {}
  if w.maker ~= '' then o[#o + 1] = w.maker end
  if w.year ~= '' then o[#o + 1] = w.year end
  return table.concat(o, ', ')
end

------------------------------------------------------------------ the booklet: pages of 480 x 680, a cover and two works a page

local PER = 8                                          -- works in one file: a long visit becomes several booklets
local function booklet(part)
  local pages = {}
  local parts = math.max(1, (#works + PER - 1) // PER)
  local g = U.svg()
  g:rect(24, 24, 432, 632, { line_width = 3, radius = 4 }); g:rect(32, 32, 416, 616, { line_width = 1, radius = 2 })
  museum(g, 90, 130, 1)
  local y = 390
  for i, l in ipairs(kit.wrap(visit.museum, 'large', 380)) do if i <= 3 then U.center(g, 0, 480, y, l, 'large'); y = y + 38 end end
  U.center(g, 0, 480, y + 10, U.date(visit.day, true), 'medium')
  if visit.with ~= '' then U.center(g, 0, 480, y + 44, U.fit('With ' .. visit.with, 390)) end
  U.center(g, 0, 480, 600, U.n(#works, 'work') .. (parts > 1 and ', booklet ' .. part .. ' of ' .. parts or ''))
  pages[1] = g:done()
  for i = (part - 1) * PER + 1, math.min(#works, part * PER), 2 do
    g = U.svg()
    for k = 0, 1 do
      local w = works[i + k]
      if w then
        local top = 34 + k * 324
        frame(g, w.id, 135, top + 14, 210, 172, 12); U.draw_strokes(g, U.text_strokes(kit.read(name(visit.id, w.id))), 135, top + 14, 210 / PW)
        if w.fav then star(g, 412, top + 40, 14); U.center(g, 362, 100, top + 60, 'favourite') end
        U.center(g, 0, 480, top + 206, U.fit(w.title ~= '' and w.title or 'No title', 420, 'medium'), 'medium')
        local s = details(w)
        if w.room ~= '' then s = s .. (s ~= '' and '. ' or '') .. 'Room ' .. w.room end
        U.center(g, 0, 480, top + 234, U.fit(s, 420))
        for n, l in ipairs(kit.wrap(#w.why > 0 and cap(table.concat(w.why, ', ')) or '', 'small', 400)) do if n <= 2 then U.center(g, 0, 480, top + 256 + (n - 1) * 22, l) end end
      end
    end
    U.center(g, 0, 480, 652, tostring(#pages)); pages[#pages + 1] = g:done()
  end
  local title = g.q(visit.museum):gsub('"', '')
  local o = { '<!doctype html><meta charset="utf-8"><title>', title, '</title><style>@page{size:148mm 210mm;margin:0}body{margin:0;background:#ddd;text-align:center;font-family:Verdana,Arial,sans-serif}svg{background:#fff;width:480px;max-width:96vw;height:auto;margin:10px}button{font-size:17px;padding:10px 18px;margin:14px}@media print{.no{display:none}body{background:#fff}svg{display:block;margin:0;width:100vw;max-width:100vw;height:99vh;break-after:page}svg:last-of-type{break-after:auto}}</style><div class="no"><button onclick="print()">Print</button><p>Pages of A5. To make a booklet, choose two pages per sheet, or booklet, in the print window.</p></div>' }
  for _, p in ipairs(pages) do o[#o + 1] = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 480 680" font-family="Verdana,Arial,sans-serif">'; o[#o + 1] = p; o[#o + 1] = '</svg>' end
  U.export('museumnotes', U.safe(visit.museum) .. ' ' .. U.date(visit.day, true) .. (parts > 1 and ' part ' .. part or '') .. '.html', table.concat(o))
end
local function print_visit()
  local parts = (#works + PER - 1) // PER
  if parts <= 1 then booklet(1); return end
  local m = {}
  for i = 1, math.min(8, parts) do m[i] = { 'Works ' .. (i - 1) * PER + 1 .. ' to ' .. math.min(#works, i * PER), function() booklet(i) end } end
  U.menu('Which part?', m)
end

------------------------------------------------------------------ screens

local S = {}
local function ask_day(v)
  U.ask('Which day? Like 2026-08-14', '', function(s)
    local yy, mm, dd = s:match('^(%d%d%d%d)%D(%d+)%D(%d+)$')
    mm, dd = tonumber(mm), tonumber(dd)
    if yy and mm >= 1 and mm <= 12 and dd >= 1 and dd <= 31 then v.day = U.days(tonumber(yy), mm, dd); save_visits() else U.say('I did not get that date', 'Write it like 2026-08-14: year, month, day.') end
  end, 10)
end
local function new_visit()
  U.ask('Which museum?', '', function(s)
    local id = 0
    for _, v in ipairs(visits) do id = math.max(id, v.id) end
    local v = { id = id + 1, museum = s ~= '' and s or 'A museum', day = U.today(), with = '', n = 0, top = 0, last = 0 }
    table.insert(visits, 1, v); save_visits(); open_visit(v); U.page.wall = 1; U.go('wall')
  end, 60)
end
function S.home(gg)
  U.head(gg, 'Museum Notes', #visits == 0 and 'What made you stop?' or U.n(#visits, 'visit'))
  if #visits == 0 then
    U.mid(gg, function(gg)
    museum(gg, 60, 120, 1.2)
    U.para(gg, 44, 400, W - 88, 'Take it along. At each work that stops you, make a quick sketch and note why. At home your own gallery is waiting.', 'medium')
    U.btn(gg, 60, 570, W - 120, 76, 'Start a visit', new_visit, { on = true }) end)
  else museum(gg, 340, 8, 0.4) end
  local a, b = U.pager(gg, 'home', #visits, 5, #visits > 0 and 684 or nil)
  for i = a, b do
    local v, y = visits[i], 98 + (i - a) * 116
    gg:rect(12, y, W - 24, 106, { line_width = 1, radius = 10 })
    if v.top > 0 then frame(gg, v.top, 30, y + 18, 86, 70, 7); U.draw_strokes(gg, strokes(v.id, v.top), 30, y + 18, 86 / PW) else museum(gg, 30, y + 22, 0.3) end
    U.text(gg, 142, y + 16, U.fit(v.museum, W - 166, 'medium'), 'medium')
    U.text(gg, 142, y + 46, U.date(v.day, true) .. ', ' .. U.n(v.n, 'work')); if v.with ~= '' then U.text(gg, 142, y + 70, U.fit('with ' .. v.with, W - 166)) end
    U.hit(12, y, W - 24, 106, function() open_visit(v); U.page.wall = 1; U.go('wall') end)
  end
  U.bar(gg, { { '+ Visit', new_visit, { on = #visits > 0 } }, { 'Look slowly', function() U.go('look') end } })
end
local function sketch(w)
  pad = U.pad({ x = 20, y = 12, w = PW, h = PH, pen = 4, strokes = strokes(visit.id, w.id) })
  local vid = visit.id
  pad.changed = function() shown[name(vid, w.id)] = pad.strokes; kit.write(name(vid, w.id), U.strokes_text(pad.strokes)) end
end
local function edit(w) work = w; sketch(w); U.go('edit') end
local function new_work()
  local id = visit.last or 0
  for _, w in ipairs(works) do id = math.max(id, w.id) end
  local room = works[#works] and works[#works].room or ''
  local w = { id = id + 1, title = '', maker = '', year = '', room = room, why = {} }
  works[#works + 1] = w; visit.last = w.id; save(); save_visits(); edit(w)
end
-- the wall: four frames a page, hung a little unevenly
local HANG = { { 34, 128, 188 }, { 268, 148, 178 }, { 40, 418, 176 }, { 256, 404, 188 } }
function S.wall(gg)
  U.head(gg, visit.museum, U.date(visit.day, true) .. (visit.with ~= '' and ', with ' .. visit.with or ''))
  if #works == 0 then
    gg:line(240, 96, 150, 170, { line_width = 2 }); gg:line(240, 96, 330, 170, { line_width = 2 }); gg:circle(240, 94, 5, { fill = true }); frame(gg, 1, 110, 186, 260, 200, 18)
    U.center(gg, 0, W, 262, 'Your wall is still bare', 'medium')
    U.para(gg, 50, 440, W - 100, 'Stand in front of something. A few lines are enough: it is for remembering, not for hanging in a museum.', 'medium')
    U.btn(gg, 60, 590, W - 120, 72, 'Something stopped me', new_work, { on = true })
  end
  local a, b = U.pager(gg, 'wall', #works, 4, #works > 0 and 686 or nil)
  if #works > 0 then gg:line(0, 668, W, 668, { line_width = 3 }); gg:line(0, 676, W, 676) end
  for i = a, b do
    local w, h = works[i], HANG[i - a + 1]
    local ww, hh = h[3], h[3] * PH // PW
    gg:line(h[1] + ww // 2, h[2] - 34, h[1] + 24, h[2] - 12); gg:line(h[1] + ww // 2, h[2] - 34, h[1] + ww - 24, h[2] - 12); gg:circle(h[1] + ww // 2, h[2] - 34, 3, { fill = true })
    frame(gg, w.id, h[1], h[2], ww, hh, 12); U.draw_strokes(gg, strokes(visit.id, w.id), h[1], h[2], ww / PW)
    local y = h[2] + hh + 20
    U.center(gg, h[1] - 10, ww + 20, y, U.fit(w.title ~= '' and w.title or 'No title yet', ww + 16)); U.center(gg, h[1] - 10, ww + 20, y + 22, U.fit(details(w), ww + 16))
    if w.fav then gg:circle(h[1] + ww + 2, h[2] + hh + 2, 18, { fill = true, color = 0 }); gg:circle(h[1] + ww + 2, h[2] + hh + 2, 18, { line_width = 2 }); star(gg, h[1] + ww + 2, h[2] + hh + 3, 13) end
    U.hit(h[1] - 14, h[2] - 30, ww + 28, hh + 90, function() work = w; U.go('view') end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ Work', new_work, { on = #works > 0 } }, { 'More', function()
    U.menu(visit.museum, { { 'Print the booklet', print_visit }, { 'With whom', function() U.ask('Who came along?', visit.with, function(s) visit.with = s; save_visits() end, 60) end },
      { 'Name of the museum', function() U.ask('Which museum?', visit.museum, function(s) if s ~= '' then visit.museum = s; save_visits() end end, 60) end }, { 'Change the date', function() ask_day(visit) end },
      { 'Look slowly', function() U.go('look') end },
      { 'Delete this visit', function() U.sure('Delete this visit?', 'Its sketches and notes go too. This cannot be undone.', 'Delete', function()
        for _, w in ipairs(works) do U.remove(name(visit.id, w.id)) end
        U.remove('v' .. visit.id .. '.txt'); shown, shown_n = {}, 0
        for i, v in ipairs(visits) do if v == visit then table.remove(visits, i) break end end
        save_visits(); U.home() end) end } })
  end } })
end
local function favourite(w) local on = not w.fav; for _, q in ipairs(works) do q.fav = false end; w.fav = on; save() end
function U.leave(from)                                 -- a work with nothing in it is not kept
  if from ~= 'edit' or not work or #pad.strokes > 0 or #work.why > 0 or work.title .. work.maker .. work.year ~= '' then return end
  U.remove(name(visit.id, work.id)); shown[name(visit.id, work.id)] = nil
  for i, q in ipairs(works) do if q == work then table.remove(works, i) break end end
  save(); work = nil
end
local function at(w) for i, q in ipairs(works) do if q == w then return i end end return 1 end
function S.view(gg)
  local w = work
  if not w then U.back(); S.wall(gg); return end
  frame(gg, w.id, 40, 44, 400, 327, 22); U.draw_strokes(gg, strokes(visit.id, w.id), 40, 44, 400 / PW)
  if #strokes(visit.id, w.id) == 0 then U.center(gg, 0, W, 196, 'No sketch yet', 'medium') end
  gg:rect(40, 420, W - 80, 236, { line_width = 2, radius = 4 })                            -- the label on the wall
  local y = U.para(gg, 60, 436, W - 130, w.title ~= '' and w.title or 'No title yet', 'large', 2)
  if details(w) ~= '' then y = U.para(gg, 60, y + 2, W - 120, details(w), 'medium', 1) end
  if w.room ~= '' then U.text(gg, 60, y + 2, U.fit('Room ' .. w.room, W - 120)); y = y + 26 end
  gg:line(60, y + 8, 120, y + 8, { line_width = 2 })
  U.para(gg, 60, y + 18, W - 120, #w.why > 0 and cap(table.concat(w.why, ', ')) or 'Why did you stop? Tap Edit.', 'medium', math.max(1, (646 - y - 18) // 29))
  if w.fav then star(gg, 414, 450, 16) end
  local i = at(w)
  U.btn(gg, 12, 670, 90, 54, '<', function() work = works[i - 1] end, { off = i == 1 }); U.btn(gg, W - 102, 670, 90, 54, '>', function() work = works[i + 1] end, { off = i == #works })
  U.btn(gg, 110, 670, W - 220, 54, w.fav and 'Your favourite' or 'Mark as favourite', function() favourite(w) end, { on = w.fav })
  U.bar(gg, { { 'Back', U.back }, { 'Edit', function() edit(w) end }, { 'Delete', function() U.sure('Take it off the wall?', 'The sketch and the notes go too. This cannot be undone.', 'Delete', function()
    U.remove(name(visit.id, w.id)); shown[name(visit.id, w.id)] = nil; table.remove(works, i); save(); U.back() end) end } })
end
local function field(gg, x, y, w, label, key, hint, max)
  gg:rect(x, y, w, 60, { line_width = 1, radius = 10 }); U.text(gg, x + 12, y + 5, label)
  U.text(gg, x + 12, y + 29, work[key] ~= '' and U.fit(work[key], w - 24, 'medium') or hint, work[key] ~= '' and 'medium' or 'small')
  U.hit(x, y, w, 60, function() U.ask(label, work[key], function(s) work[key] = s; save() end, max) end)
end
function S.edit(gg)
  U.draw_pad(gg, pad)
  if #pad.strokes == 0 and not pad.live then U.center(gg, 0, W, 170, 'Sketch here with your finger', 'medium'); U.center(gg, 0, W, 202, 'Ten seconds is fine') end
  for i, b in ipairs({ { 'Fine', 2 }, { 'Pen', 4 }, { 'Brush', 9 }, { 'Eraser', 0 } }) do U.btn(gg, 12 + (i - 1) * 93, 386, 87, 48, b[1], function() pad.pen = b[2] end, { on = pad.pen == b[2], font = 'small' }) end
  U.btn(gg, 384, 386, 84, 48, 'Undo', function() U.pad_undo(pad) end, { font = 'small', off = not pad.before })
  field(gg, 12, 446, W - 24, 'Title', 'title', 'from the label, or your own', 100)
  field(gg, 12, 514, W - 24, 'Maker', 'maker', 'who made it', 80)
  field(gg, 12, 582, 224, 'Year', 'year', 'or about when', 30); field(gg, 244, 582, 224, 'Room', 'room', 'where it hangs', 30)
  gg:rect(12, 650, W - 24, 76, { line_width = 3, radius = 10 }); U.text(gg, 26, 658, 'Why did you stop?')
  U.text(gg, 26, 687, #work.why > 0 and U.fit(cap(table.concat(work.why, ', ')), W - 90, 'medium') or 'tap to choose', #work.why > 0 and 'medium' or 'small')
  gg:polyline({ W - 36, 680, W - 28, 688, W - 36, 696 }, { line_width = 2 }); U.hit(12, 650, W - 24, 76, function() U.page.opt = 1; U.go('why') end)
  U.bar(gg, { { 'Done', function() U.back(); if U.cur == 'wall' and work then U.go('view') end end, { on = true } }, { 'Look slowly', function() U.go('look') end } })
end
function S.why(gg)
  U.head(gg, 'Why did you stop?', 'Tap all that fit')
  local opts, on, has = {}, {}, {}
  for _, s in ipairs(WHY) do opts[#opts + 1] = s; has[s:lower()] = true end
  for _, s in ipairs(work.why) do on[s:lower()] = true; if not has[s:lower()] then opts[#opts + 1] = s end end
  local function toggle(s) for i, v in ipairs(work.why) do if v:lower() == s:lower() then table.remove(work.why, i); save(); return end end; work.why[#work.why + 1] = s; save() end
  local a, b = U.pager(gg, 'opt', #opts, 16, 684)
  for i = a, b do U.btn(gg, 12 + (i - a) % 2 * 232, 86 + (i - a) // 2 * 64, 224, 54, U.fit(cap(opts[i]), 206), function() toggle(opts[i]) end, { on = on[opts[i]:lower()] }) end
  U.btn(gg, 12, 612, W - 24, 60, 'In my own words', function() U.ask('Why did you stop?', '', function(s) if s ~= '' and not on[s:lower()] then toggle(s) end end, 160) end)
  U.bar(gg, { { 'Done', U.back, { on = true } } })
end
function S.look(gg)
  U.page.look = U.page.look or U.today() % #LOOK + 1
  U.pager(gg, 'look', #LOOK, 1)
  local i = U.page.look
  U.head(gg, 'Look slowly', 'One work, one card. Take your time.')
  gg:rect(30, 92, W - 60, 540, { line_width = 4, radius = 20 }); gg:rect(40, 102, W - 80, 520, { line_width = 1, radius = 14 })
  eye(gg, 130, 150, 1.375)
  local rows = kit.wrap(LOOK[i], 'large', W - 130)
  for n, l in ipairs(rows) do U.center(gg, 0, W, 440 - #rows * 19 + (n - 1) * 38, l, 'large') end
  U.center(gg, 0, W, 590, i .. ' of ' .. #LOOK)
  U.btn(gg, 30, 650, 200, 68, 'Card before', function() U.page.look = (i - 2) % #LOOK + 1 end); U.btn(gg, 250, 650, 200, 68, 'Next card', function() U.page.look = i % #LOOK + 1 end)
  U.bar(gg, { { 'Back', U.back } })
end
U.run(S, { load = function()
    visits = {}
    for _, f in ipairs(U.rows('visits.txt')) do visits[#visits + 1] = { id = tonumber(f[1]) or 0, museum = f[2] or '', day = tonumber(f[3]) or 0, with = f[4] or '', n = tonumber(f[5]) or 0, top = tonumber(f[6]) or 0, last = tonumber(f[7]) or 0 } end
  end,
  pointer = function(ev) return U.cur == 'edit' and pad ~= nil and U.pad_input(pad, ev) end })
if rawget(_G, '__TEST') then __TEST.api.works = function() return works end; __TEST.api.visits = function() return visits end end
