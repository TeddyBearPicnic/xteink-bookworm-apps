-- Book Oracle (MIT; the lines are from novels in the public domain): ask, and a book opens somewhere.
local U = require('ui')
local T = require('story')
local W, H = kit.W, kit.H
local LINES = {}
for _, l in ipairs(T.lines('lines.tsv')) do local f = T.fields(l); if f[3] then LINES[#LINES + 1] = f end end
local kept, question, last, recent = {}, '', nil, {}
local function save() U.save('kept.txt', kept) end
local function open()
  local n
  for _ = 1, 20 do n = math.random(#LINES); if not recent[n] then break end end
  recent[n] = true; local c = 0; for _ in pairs(recent) do c = c + 1 end; if c > #LINES // 2 then recent = {} end
  last = { line = n, q = question, day = U.today() }; U.go('answer')
end
local function book(gg, x, y, w, h)
  local m = x + w // 2
  gg:polyline({ m, y + 14, m - 40, y, x, y + 10, x, y + h, m - 40, y + h - 10, m, y + h + 4, m + 40, y + h - 10, x + w, y + h, x + w, y + 10, m + 40, y, m, y + 14, m, y + h + 4 }, { line_width = 3 })
  for i = 1, (h - 40) // 16 do
    local yy = y + 14 + i * 16
    gg:line(x + 16, yy, m - 18 - (i % 4 == 0 and 40 or 0), yy, { line_width = 1 }); gg:line(m + 18, yy, x + w - 16 - (i % 5 == 0 and 50 or 0), yy, { line_width = 1 })
  end
end
local S = {}
function S.home(gg)
  U.head(gg, 'Book Oracle', U.n(#LINES, 'line') .. ' from eight old novels')
  book(gg, 90, 130, W - 180, 190)
  local y = U.para(gg, 40, 356, W - 80, question ~= '' and ('"' .. question .. '"') or 'Hold a question in your mind, then open the book. Whatever it says is your answer.', 'medium', 4)
  U.btn(gg, 40, 500, W - 80, 66, 'Open the book', open, { on = true })
  U.btn(gg, 40, 582, W - 80, 58, question ~= '' and 'Ask something else' or 'Write the question down', function() U.ask('Your question', question, function(s) question = s end, 140) end)
  U.bar(gg, { { 'Kept answers', function() U.page.kept = 1; U.go('kept') end, { off = #kept == 0 } } })
end
local function answer(gg, q, f, day)
  U.head(gg, day and U.date(day, true) or 'The book says')
  local y = 90
  if q ~= '' then y = U.para(gg, 28, y, W - 56, 'You asked: ' .. q, 'small', 4) + 14 end
  local font, ls, lh = U.big(f[1], W - 72, 640 - y - 40, { 52, 46, 40, 36 })
  gg:rect(16, y, W - 32, 640 - y, { line_width = 2 }); gg:rect(22, y + 6, W - 44, 628 - y, { line_width = 1 })
  local top = y + (640 - y - #ls * lh) // 2
  for i, l in ipairs(ls) do U.center(gg, 0, W, top + (i - 1) * lh, l, font) end
  U.center(gg, 0, W, 660, f[2], 'medium'); U.center(gg, 0, W, 692, f[3])
end
function S.answer(gg)
  answer(gg, last.q, LINES[last.line])
  U.bar(gg, { { 'Back', function() question = ''; U.back() end }, { last.kept and 'Kept' or 'Keep', function() if not last.kept then last.kept = true; table.insert(kept, 1, { last.day, last.q, table.unpack(LINES[last.line]) }); save() end end },
    { 'Ask again', function() U.back(); open() end, { on = true } } })
end
function S.kept(gg)
  U.head(gg, 'Kept answers', U.n(#kept, 'answer'))
  local a, b = U.pager(gg, 'kept', #kept, 6, 678)
  for i = a, b do
    local y, k = 82 + (i - a) * 97, kept[i]
    gg:rect(16, y, W - 32, 88, { line_width = 2 })
    U.text(gg, 28, y + 8, U.fit(k[2] ~= '' and k[2] or U.date(tonumber(k[1])), W - 60)); local ls = kit.wrap(k[3], 'medium', W - 60)
    U.text(gg, 28, y + 34, ls[1], 'medium'); if ls[2] then U.text(gg, 28, y + 60, U.fit(ls[2] .. (ls[3] and ' ...' or ''), W - 60)) end
    U.hit(16, y, W - 32, 88, function() U.go('one', i) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.one(gg, i)
  local k = kept[i]; if not k then U.back(); return S[U.cur](gg, U.arg) end
  answer(gg, k[2], { k[3], k[4], k[5] }, tonumber(k[1]))
  U.bar(gg, { { 'Back', U.back }, { 'Let it go', function() table.remove(kept, i); save(); U.back() end } })
end
U.run(S, { load = function() kept = U.rows('kept.txt'); math.randomseed((kit.now_ms() or 1) + U.today()) end })
if rawget(_G, '__TEST') then __TEST.api.last = function() return last end; __TEST.api.kept = function() return #kept end end
