-- Little Libraries (MIT): the free book boxes near you, each with its own drawing, what it tends to have, and
-- what you took and left on each visit. All in boxes.txt: B a box, V a visit, T a book to bring next time.
local U = require('ui')
local W, H = kit.W, kit.H
local boxes, visits, bring = {}, {}, {}      -- { id, name, where, shape, note } / { box, day, took = {}, left = {} } / 'title'
local sel, vis = nil, nil

local function list(s) local o = {}; for l in (s or ''):gmatch('[^\n]+') do o[#o + 1] = l end return o end
local function save()
  local r = {}
  for _, b in ipairs(boxes) do r[#r + 1] = { 'B', b.id, b.name, b.where, b.shape, b.note } end
  for _, v in ipairs(visits) do r[#r + 1] = { 'V', v.box, v.day, table.concat(v.took, '\n'), table.concat(v.left, '\n') } end
  for _, t in ipairs(bring) do r[#r + 1] = { 'T', t } end
  U.save('boxes.txt', r)
end
local function visits_of(b)                       -- the latest first
  local o = {}
  for i, v in ipairs(visits) do if v.box == b.id then o[#o + 1] = { v, i } end end
  table.sort(o, function(p, q) if p[1].day ~= q[1].day then return p[1].day > q[1].day end return p[2] > q[2] end)
  for i, p in ipairs(o) do o[i] = p[1] end
  return o
end
local function totals()
  local t, l = 0, 0
  for _, v in ipairs(visits) do t = t + #v.took; l = l + #v.left end
  return t, l
end

------------------------------------------------------------------ the boxes, 160 wide and 180 high, standing on y = 180

local function books(d, x, y, w, h, n)             -- a shelf of books; y is where they stand
  local tall, wide = { 0.86, 0.72, 0.92, 0.78, 0.66, 0.9 }, { 9, 12, 8, 11, 9, 13 }
  local i, at = n, x + 2
  while true do
    local k = i % 6 + 1
    if at + wide[k] > x + w - 12 then break end
    local bh = h * tall[k]
    if i % 3 == 0 then d.fill(at, y - bh, wide[k] - 2, bh, 1) else d.line({ at, y, at, y - bh, at + wide[k] - 2, y - bh, at + wide[k] - 2, y }, 2); if i % 3 == 1 then d.line({ at, y - bh * 0.72, at + wide[k] - 2, y - bh * 0.72 }, 2) end end
    at = at + wide[k] + 1; i = i + 1
  end
  d.line({ at + 1, y, at + 8, y - h * 0.7 }, 4)
end
local function grass(d, x) d.line({ x, 180, x - 4, 170 }, 2); d.line({ x + 3, 180, x + 4, 167 }, 2); d.line({ x + 6, 180, x + 11, 171 }, 2) end
local SHAPES = {
  { 'house', 'Little house', function(d)
    d.fill(74, 118, 12, 62); d.line({ 60, 134, 74, 122 }, 4); d.line({ 100, 134, 86, 122 }, 4)
    d.box(32, 44, 96, 76, 3); d.white({ 20, 48, 80, 8, 140, 48 }, 3); d.line({ 34, 46, 80, 16, 126, 46 }, 2)
    d.disc(80, 34, 5, 2); d.box(41, 56, 78, 54, 3); books(d, 43, 108, 74, 46, 1); d.dot(114, 84, 2.5); grass(d, 48); grass(d, 104)
  end },
  { 'cupboard', 'Cupboard', function(d)
    d.box(26, 20, 108, 150, 3); d.fill(20, 12, 120, 8); d.fill(32, 170, 10, 10); d.fill(118, 170, 10, 10)
    d.box(34, 28, 44, 134, 2); d.box(82, 28, 44, 134, 2)
    for r = 0, 2 do local y = 70 + r * 44; d.fill(34, y, 44, 3); d.fill(82, y, 44, 3); books(d, 35, y, 42, 32, r + 1); books(d, 83, y, 42, 32, r * 2 + 4) end
    d.dot(76, 100, 3); d.dot(84, 100, 3)
  end },
  { 'phone', 'Phone booth', function(d)
    d.box(40, 24, 80, 150, 3); d.white({ 36, 24, 44, 10, 116, 10, 124, 24 }, 3); d.fill(34, 172, 92, 8); d.box(48, 30, 64, 14, 2); d.fill(56, 35, 48, 4)
    d.box(50, 52, 60, 114, 2)
    for r = 0, 2 do local y = 87 + r * 38; d.fill(50, y, 60, 3); books(d, 52, y, 56, 28, r + 2) end
    d.line({ 104, 112, 104, 122 }, 4)
  end },
  { 'stump', 'Tree stump', function(d)
    d.white({ 34, 34, 38, 110, 32, 154, 10, 180, 44, 174, 62, 180, 82, 173, 104, 180, 120, 174, 152, 180, 128, 154, 122, 110, 126, 34 }, 3)
    d.white({ 26, 34, 44, 22, 80, 17, 116, 22, 134, 34, 116, 45, 80, 49, 44, 45 }, 3); d.line({ 56, 34, 70, 28, 90, 28, 104, 34, 90, 40, 70, 40, 56, 34 }, 2); d.dot(80, 34, 2)
    d.white({ 50, 136, 50, 84, 60, 68, 80, 62, 100, 68, 110, 84, 110, 136 }, 3); books(d, 53, 135, 56, 44, 3)
    d.line({ 42, 60, 43, 96 }, 2); d.line({ 117, 58, 116, 92 }, 2); d.line({ 44, 146, 38, 164 }, 2); d.line({ 114, 146, 121, 164 }, 2); d.line({ 78, 146, 78, 164 }, 2)
    d.line({ 128, 30, 140, 14 }, 3); d.white({ 140, 14, 142, 4, 152, 0, 151, 10 }, 2)
  end },
  { 'shelf', 'Open shelf', function(d)
    d.fill(24, 20, 6, 160); d.fill(130, 20, 6, 160); d.line({ 14, 24, 80, 6, 146, 24 }, 4)
    for r = 0, 2 do local y = 70 + r * 46; d.fill(24, y, 112, 5); books(d, 31, y, 98, 36, r * 2 + 1) end
    d.white({ 58, 180, 62, 171, 98, 171, 102, 180 }, 2)
  end },
  { 'crate', 'Crate or basket', function(d)
    books(d, 32, 118, 100, 58, 2)
    d.box(20, 92, 120, 86, 3); for r = 0, 2 do d.box(20, 92 + r * 29, 120, 28, 2) end
    d.fill(26, 92, 6, 86); d.fill(128, 92, 6, 86); d.box(62, 99, 36, 13, 2, 6); for _, x in ipairs({ 23, 137 }) do for r = 0, 2 do d.dot(x, 106 + r * 29, 1.5) end end
  end },
}
local SHAPE = {}
for _, s in ipairs(SHAPES) do SHAPE[s[1]] = s end
local function picture(gg, shape, x, y, s) (SHAPE[shape] or SHAPES[1])[3](U.pen(gg, x, y, s)) end
local function ground(gg, x, y, w) gg:line(x, y, x + w, y, { line_width = 3 }) end

------------------------------------------------------------------ screens

local S = {}
local function add_box()
  U.ask('What do you call it?', '', function(s)
    local id = 0
    for _, b in ipairs(boxes) do id = math.max(id, b.id) end
    for _, v in ipairs(visits) do id = math.max(id, v.box) end
    sel = { id = id + 1, name = s ~= '' and s or 'Book box ' .. (id + 1), where = '', shape = SHAPES[id % #SHAPES + 1][1], note = '' }
    boxes[#boxes + 1] = sel; save(); U.page.visits = 1; U.go('box'); U.go('shape')
  end, 50)
end
function S.home(gg)
  local t, l = totals()
  U.head(gg, 'Little Libraries', #boxes == 0 and 'The free book boxes near you' or #visits == 0 and U.n(#boxes, 'box', 'boxes') .. ' so far' or U.n(t, 'book') .. ' found, ' .. l .. ' given')
  if #boxes == 0 then U.mid(gg, function(gg)
    picture(gg, 'house', 116, 110, 1.55); ground(gg, 60, 389, 360)
    U.para(gg, 44, 430, W - 88, 'Somewhere on your walk there is a box of books that belongs to everybody. Write down where it is, what you found in it, and what you gave back.', 'medium')
  end) end
  local a, b = U.pager(gg, 'home', #boxes, 4, 684)
  for i = a, b do
    local q, k = boxes[i], i - a
    local x, y = 12 + (k % 2) * 232, 78 + (k // 2) * 302
    picture(gg, q.shape, x + 34, y, 1); ground(gg, x + 6, y + 180, 212)
    U.center(gg, x, 224, y + 192, U.fit(q.name, 216, 'medium'), 'medium')
    local v = visits_of(q)[1]
    U.center(gg, x, 224, y + 222, U.fit(q.where ~= '' and q.where or 'Where is it?', 216))
    U.center(gg, x, 224, y + 246, v and 'Visited ' .. U.ago(U.today() - v.day) or 'Not visited yet')
    U.hit(x, y, 224, 280, function() sel = q; U.page.visits = 1; U.go('box') end)
  end
  U.bar(gg, { { '+ A box', add_box, { on = #boxes == 0 } }, { #bring > 0 and 'To bring: ' .. #bring or 'To bring', function() U.go('bring') end } })
end

local function shape_grid(gg, y0)
  for i, s in ipairs(SHAPES) do
    local x, y = 12 + ((i - 1) % 2) * 232, y0 + ((i - 1) // 2) * 212
    gg:rect(x, y, 224, 202, { line_width = s[1] == sel.shape and 5 or 2, radius = 12 })
    picture(gg, s[1], x + 48, y + 12, 0.8); U.center(gg, x, 224, y + 168, s[2], 'medium')
    U.hit(x, y, 224, 202, function() sel.shape = s[1]; save(); U.back() end)
  end
end
function S.shape(gg)
  U.head(gg, 'What does it look like?', 'Pick the closest one')
  shape_grid(gg, 82)
  U.bar(gg, { { 'Keep this one', U.back } })
end

local function where() U.ask('Where is it?', sel.where, function(s) sel.where = s; save() end, 90) end
local function what() U.ask('What does it tend to have?', sel.note, function(s) sel.note = s; save() end, 200) end
local function visit()
  local t = U.today()
  for _, v in ipairs(visits_of(sel)) do if v.day == t then vis = v; U.page.took, U.page.left = 1, 1; U.go('visit'); return end end
  vis = { box = sel.id, day = t, took = {}, left = {} }
  visits[#visits + 1] = vis; save(); U.page.took, U.page.left = 1, 1; U.go('visit')
end
local function line_of(v)
  local p = {}
  if #v.took > 0 then p[#p + 1] = 'Took ' .. table.concat(v.took, ', ') end
  if #v.left > 0 then p[#p + 1] = 'Left ' .. table.concat(v.left, ', ') end
  return p[1] or 'Just looked', p[2]
end
function S.box(gg)
  local b, vs = sel, visits_of(sel)
  picture(gg, b.shape, 14, 16, 1.05); ground(gg, 10, 206, 176)
  U.hit(10, 10, 180, 200, function() U.go('shape') end)
  local y = U.para(gg, 206, 22, W - 220, b.name, 'large', 2)
  U.hit(200, 10, W - 200, y - 12, function() U.ask('What do you call it?', b.name, function(s) if s ~= '' then b.name = s; save() end end, 50) end)
  U.para(gg, 206, y + 6, W - 220, b.where ~= '' and b.where or 'Tap to write where it is.', 'small', 3)
  U.hit(200, y, W - 200, 78, where)
  U.text(gg, 206, 184, vs[1] and 'Last visit ' .. U.ago(U.today() - vs[1].day) or 'Not visited yet')
  gg:rect(12, 222, W - 24, 100, { line_width = 2, radius = 10 })
  U.text(gg, 26, 232, 'It tends to have')
  U.para(gg, 26, 258, W - 52, b.note ~= '' and b.note or 'Picture books? Old crime novels? Tap to write it.', b.note ~= '' and 'medium' or 'small', 2)
  U.hit(12, 222, W - 24, 100, what)
  local t, l = 0, 0
  for _, v in ipairs(vs) do t = t + #v.took; l = l + #v.left end
  U.text(gg, 14, 340, U.n(#vs, 'visit'), 'medium'); U.right(gg, W - 14, 344, t .. ' taken, ' .. l .. ' left here')
  if #vs == 0 then U.para(gg, 40, 420, W - 80, 'Next time you pass, tap "I was here" and write down what you took and what you left. A visit just to look counts too.', 'medium') end
  local f, z = U.pager(gg, 'visits', #vs, 4, 684)
  for i = f, z do
    local v, vy = vs[i], 374 + (i - f) * 76
    gg:rect(12, vy, W - 24, 70, { line_width = 1, radius = 10 })
    local p, q = line_of(v)
    U.text(gg, 24, vy + 12, U.date(v.day)); U.text(gg, 24, vy + 36, tostring((U.civil(v.day))))
    U.text(gg, 100, vy + (q and 12 or 24), U.fit(p, W - 126)); if q then U.text(gg, 100, vy + 36, U.fit(q, W - 126)) end
    U.hit(12, vy, W - 24, 70, function() vis = v; U.page.took, U.page.left = 1, 1; U.go('visit') end)
  end
  U.bar(gg, { { 'Back', U.back }, { 'I was here', visit, { on = true } }, { 'More', function()
    U.menu(b.name, { { 'Change the name', function() U.ask('What do you call it?', b.name, function(s) if s ~= '' then b.name = s; save() end end, 50) end }, { 'Change where it is', where }, { 'Change the drawing', function() U.go('shape') end },
      { 'Remove this box', function() U.sure('Remove ' .. b.name .. '?', #vs > 0 and 'Its ' .. U.n(#vs, 'visit') .. ' and the books in them go too.' or nil, 'Remove', function()
        for i = #visits, 1, -1 do if visits[i].box == b.id then table.remove(visits, i) end end
        for i, q in ipairs(boxes) do if q == b then table.remove(boxes, i) break end end
        save(); U.home() end) end } }) end } })
end

local function book_menu(t, i, word)
  U.menu(t[i], { { 'Change the title', function() U.ask('Which book?', t[i], function(s) if s ~= '' then t[i] = s; save() end end, 90) end }, { word, function() table.remove(t, i); save() end } })
end
local function add_to(t, title) U.ask(title, '', function(s) t[#t + 1] = s ~= '' and s or 'A book'; save(); U.page[t == vis.took and 'took' or 'left'] = 99 end, 90) end
local function leave()
  if #bring == 0 then add_to(vis.left, 'Which book did you leave?'); return end
  local m = {}
  for i = 1, math.min(6, #bring) do m[#m + 1] = { U.fit(bring[i], 360, 'medium'), function() vis.left[#vis.left + 1] = table.remove(bring, i); save(); U.page.left = 99 end } end
  m[#m + 1] = { 'Another book', function() add_to(vis.left, 'Which book did you leave?') end }
  U.menu('From your list, or another?', m)
end
local function shelf(gg, key, y, title, t, label, fn, none)
  U.text(gg, 14, y + 10, title, 'large')
  U.btn(gg, W - 212, y, 200, 50, label, fn, { on = false })
  if #t == 0 then U.text(gg, 14, y + 78, none) end
  local a, b = U.pager(gg, key, #t, 4, y + 246)
  for i = a, b do
    local ry = y + 60 + (i - a) * 46
    gg:rect(16, ry + 5, 10 + i % 3 * 3, 32, { fill = i % 2 == 0 }); U.text(gg, 46, ry + 10, U.fit(t[i], W - 64, 'medium'), 'medium'); gg:line(12, ry + 42, W - 12, ry + 42)
    U.hit(0, ry, W, 46, function() book_menu(t, i, 'Take it off this visit') end)
  end
end
function S.visit(gg)
  U.text(gg, 14, 12, U.fit(sel.name, W - 28, 'medium'), 'medium')
  U.btn(gg, 12, 48, 80, 48, '<', function() vis.day = vis.day - 1; save() end); U.btn(gg, W - 92, 48, 80, 48, '>', function() vis.day = vis.day + 1; save() end, { off = vis.day >= U.today() })
  U.center(gg, 100, W - 200, 60, vis.day == U.today() and 'Today' or U.date(vis.day, true), 'large')
  shelf(gg, 'took', 116, 'Took', vis.took, '+ Took a book', function() add_to(vis.took, 'Which book did you take?') end, 'Nothing this time.')
  shelf(gg, 'left', 424, 'Left', vis.left, '+ Left a book', leave, 'Nothing this time.')
  U.bar(gg, { { 'Done', U.back, { on = true } }, { 'Remove visit', function() U.sure('Remove this visit?', 'The books on it go too.', 'Remove', function()
    for i, v in ipairs(visits) do if v == vis then table.remove(visits, i) break end end
    save(); U.back() end) end } })
end

function S.bring(gg)
  U.head(gg, 'To bring next time', #bring == 0 and 'Books that could move on' or U.n(#bring, 'book') .. ' in the bag')
  local d = U.pen(gg, 170, #bring == 0 and 130 or 78, #bring == 0 and 0.9 or 0.6)
  books(d, 34, 70, 100, 60, 1); d.white({ 16, 54, 148, 54, 138, 160, 26, 160 }, 3); d.line({ 52, 56, 52, 20, 62, 8, 102, 8, 112, 20, 112, 56 }, 4)
  d.line({ 82, 96, 82, 126 }, 3); d.white({ 82, 96, 62, 90, 62, 118, 82, 126 }, 3); d.white({ 82, 96, 102, 90, 102, 118, 82, 126 }, 3)
  if #bring == 0 then U.para(gg, 44, 320, W - 88, 'Finished with a book, and somebody else might love it? Put it on this list. When you leave it in a box, pick it from here.', 'medium') end
  local a, b = U.pager(gg, 'bring', #bring, 9, 684)
  for i = a, b do
    local y = 190 + (i - a) * 54
    gg:rect(20, y + 8, 24, 34, { line_width = 2, radius = 2 }); gg:line(26, y + 8, 26, y + 41)
    U.text(gg, 58, y + 14, U.fit(bring[i], W - 80, 'medium'), 'medium'); gg:line(12, y + 50, W - 12, y + 50)
    U.hit(0, y, W, 54, function() book_menu(bring, i, 'Take it off the list') end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ A book', function() U.ask('Which book will you bring?', '', function(s) if s ~= '' then bring[#bring + 1] = s; save(); U.page.bring = 99 end end, 90) end, { on = true } } })
end

U.run(S, { load = function()
  boxes, visits, bring = {}, {}, {}
  for _, f in ipairs(U.rows('boxes.txt')) do
    if f[1] == 'B' then boxes[#boxes + 1] = { id = tonumber(f[2]) or 0, name = f[3] or '', where = f[4] or '', shape = SHAPE[f[5]] and f[5] or 'house', note = f[6] or '' }
    elseif f[1] == 'V' then visits[#visits + 1] = { box = tonumber(f[2]) or 0, day = tonumber(f[3]) or 0, took = list(f[4]), left = list(f[5]) }
    elseif f[1] == 'T' and f[2] then bring[#bring + 1] = f[2] end
  end
end })
if rawget(_G, '__TEST') then __TEST.api.data = function() return boxes, visits, bring end end
