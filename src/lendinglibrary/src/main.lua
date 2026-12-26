-- Lending Library (MIT): books lent and books borrowed, each on an old due slip with stamps; what came home stays
-- in the history. loans.txt: one loan a line.
local U = require('ui')
local W, H = kit.W, kit.H
local loans, side, sel, form = {}, 'out', nil, nil     -- { id, dir = 'out' | 'in', title, who, since, due or nil, back or nil }
local cal, me = nil, ''
local version = 1

local function save()
  local r = { { 'M', me } }
  for _, l in ipairs(loans) do r[#r + 1] = { 'L', l.id, l.dir, l.title, l.who, l.since, l.due or '', l.back or '' } end
  U.save('loans.txt', r)
end
local function late(l) return not l.back and l.due and l.due < U.today() end
local function open_list(dir)                        -- past the date first, then by date, then those without one
  local o = {}
  for _, l in ipairs(loans) do if l.dir == dir and not l.back then o[#o + 1] = l end end
  table.sort(o, function(a, b)
    local x, y = a.due or 1 << 30, b.due or 1 << 30
    if x ~= y then return x < y end
    if a.since ~= b.since then return a.since < b.since end
    return a.id < b.id
  end)
  return o
end
local function when(l)
  if not l.due then return 'no date set' end
  local n = l.due - U.today()
  return n == 0 and 'due today' or n == 1 and 'due tomorrow' or n > 1 and 'due in ' .. n .. ' days' or U.n(-n, 'day') .. ' past the date'
end

------------------------------------------------------------------ pictures

local function tilted(g, x, y, w, h, a, lw)          -- a frame a little askew, as a hand stamp leaves it
  local c, s, cx, cy = math.cos(a), math.sin(a), x + w / 2, y + h / 2
  local p = {}
  for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 }, { -1, -1 } }) do local dx, dy = q[1] * w / 2, q[2] * h / 2; p[#p + 1] = math.floor(cx + dx * c - dy * s + 0.5); p[#p + 1] = math.floor(cy + dx * s + dy * c + 0.5) end
  g:polyline(p, { line_width = lw })
end
local function stamp(g, x, y, w, h, top, date, i)
  local a = ({ 0.05, -0.04, 0.03, -0.06, 0.045 })[i % 5 + 1]
  tilted(g, x, y, w, h, a, 3); tilted(g, x + 6, y + 6, w - 12, h - 12, a, 1)
  U.center(g, x, w, y + h // 2 - 28, top); U.center(g, x, w, y + h // 2 - 4, date, 'large')
end
local function shelf(gg, x, y, gone)                 -- a shelf with a gap where the lent book stood
  local d = U.pen(gg, x, y, 1)
  local bx = 0
  for i, b in ipairs({ { 34, 120 }, { 26, 104 }, { 40, 130 }, { 38, 112, true }, { 28, 124 }, { 44, 100 }, { 30, 118 } }) do
    if b[3] and gone then d.line({ bx + 4, 122, bx + 34, 122 }, 1); for k = 0, 4 do d.line({ bx + 5, 26 + k * 20, bx + 5, 36 + k * 20 }, 1); d.line({ bx + 35, 26 + k * 20, bx + 35, 36 + k * 20 }, 1); if k < 3 then d.line({ bx + 6 + k * 11, 20, bx + 13 + k * 11, 20 }, 1) end end
    else d.box(bx, 134 - b[2], b[1], b[2], 3, 3); d.line({ bx + 1, 148 - b[2], bx + b[1] - 1, 148 - b[2] }, 2); d.line({ bx + 1, 122, bx + b[1] - 1, 122 }, 2); if i % 2 == 1 then d.fill(bx + b[1] / 2 - 4, 70, 8, 22, 2) end end
    bx = bx + b[1] + 3
  end
  d.fill(-24, 134, bx + 45, 6, 2)
end

------------------------------------------------------------------ choosing a day

local function choose_day(title, from, fn) local y, m = U.civil(from); cal = { title = title, y = y, m = m, day = from, fn = fn }; U.go('day') end
local FULL = { 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December' }

local S = {}
function S.day(gg)
  local c = cal
  U.head(gg, c.title, 'Tap a day')
  local function move(n) local k = c.y * 12 + c.m - 1 + n; c.y, c.m = k // 12, k % 12 + 1 end
  U.btn(gg, 12, 90, 80, 56, '<', function() move(-1) end); U.btn(gg, W - 92, 90, 80, 56, '>', function() move(1) end)
  U.center(gg, 0, W, 104, FULL[c.m] .. ' ' .. c.y, 'large')
  for i, n in ipairs({ 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su' }) do U.center(gg, 12 + (i - 1) * 65, 65, 170, n) end
  local first = U.days(c.y, c.m, 1)
  local n = (c.m == 12 and U.days(c.y + 1, 1, 1) or U.days(c.y, c.m + 1, 1)) - first
  local off, today = (first + 3) % 7, U.today()
  for i = 0, n - 1 do
    local k = i + off
    local x, y = 12 + (k % 7) * 65, 200 + (k // 7) * 74
    if first + i == today then gg:circle(x + 32, y + 34, 27, { line_width = 2 }) end
    if first + i == c.day then gg:rect(x + 3, y + 5, 59, 59, { line_width = 4, radius = 10 }) end
    U.center(gg, x, 65, y + 23, tostring(i + 1), 'medium')
    U.hit(x, y, 65, 74, function() U.back(); c.fn(first + i) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end

------------------------------------------------------------------ screens

function S.home(gg)
  local out, inn = open_list('out'), open_list('in')
  local o = side == 'out' and out or inn
  local n = 0
  for _, l in ipairs(o) do if late(l) then n = n + 1 end end
  U.head(gg, 'Lending Library', #loans == 0 and 'Every book finds its way home' or n > 0 and U.n(n, 'book') .. ' past the date' or #o == 0 and 'Nothing on loan' or 'All in good time')
  U.btn(gg, 12, 76, 224, 48, 'Lent out  ' .. #out, function() side = 'out'; U.page.home = 1 end, { on = side == 'out', font = 'small' })
  U.btn(gg, 244, 76, 224, 48, 'Borrowed  ' .. #inn, function() side = 'in'; U.page.home = 1 end, { on = side == 'in', font = 'small' })
  if #o == 0 then U.mid(gg, function(gg)
    shelf(gg, 104, 180, side == 'out' and #loans == 0)
    U.para(gg, 40, 370, W - 80, side == 'in' and 'Nothing here is borrowed. When a friend lends you a book, write it down, and it will not live on your shelf for years by accident.' or #loans == 0 and 'There is a gap on the shelf and nobody remembers who has it. Write down a book when you lend it, and this app remembers.' or 'All your books are at home.', 'medium')
  end, 136) end
  local a, b = U.pager(gg, 'home', #o, 4, 684)
  for i = a, b do
    local l, y = o[i], 136 + (i - a) * 136
    gg:rect(12, y, W - 24, 126, { line_width = late(l) and 5 or 2, radius = 8 })
    if l.due then stamp(gg, 28, y + 20, 122, 84, 'DUE', U.date(l.due), l.id) else tilted(gg, 28, y + 20, 122, 84, 0.04, 1); U.center(gg, 28, 122, y + 52, 'no date') end
    local rows = kit.wrap(l.title, 'medium', W - 196)
    for k = 1, math.min(2, #rows) do U.text(gg, 170, y + 12 + (k - 1) * 27, U.fit(k == 2 and table.concat(rows, ' ', 2) or rows[k], W - 196, 'medium'), 'medium') end
    U.text(gg, 170, y + 70, U.fit((l.dir == 'out' and 'with ' or 'from ') .. l.who, W - 196)); U.text(gg, 170, y + 95, U.fit(when(l), W - 196))
    U.hit(12, y, W - 24, 126, function() sel = l; U.go('slip') end)
  end
  U.bar(gg, { { side == 'out' and '+ Lend a book' or '+ Borrow a book', function() form = { dir = side, title = '', who = '', since = U.today(), due = U.today() + 28 }; U.go('form') end, { on = true } }, { side == 'out' and 'Came home' or 'Given back', function() U.page.past = 1; U.go('past') end } })
end
local function people()                              -- the names used before, the latest first
  local o, s = {}, {}
  for i = #loans, 1, -1 do local w = loans[i].who; if not s[w] then s[w] = true; o[#o + 1] = w end end
  return o
end
function S.form(gg)
  local f = form
  U.head(gg, f.loan and 'Change the slip' or f.dir == 'out' and 'A book goes out' or 'A book comes in')
  local function field(y, label, val, fn)
    gg:rect(12, y, W - 24, 76, { line_width = 2, radius = 10 }); U.text(gg, 26, y + 10, label); U.text(gg, 26, y + 38, val ~= '' and U.fit(val, W - 56, 'medium') or 'tap to write', val ~= '' and 'medium' or 'small'); U.hit(12, y, W - 24, 76, fn)
  end
  field(76, 'Which book?', f.title, function() U.ask('Which book?', f.title, function(s) f.title = s end, 90) end)
  local function type_who() U.ask(f.dir == 'out' and 'Who takes it?' or 'Whose is it?', f.who, function(s) f.who = s end, 40) end
  field(162, f.dir == 'out' and 'Who takes it?' or 'Whose is it?', f.who, type_who)
  local names = people()
  for i = 1, math.min(3, #names) do U.btn(gg, 12 + (i - 1) * 154, 246, 148, 46, U.fit(names[i], 124), function() f.who = names[i] end, { on = f.who == names[i], font = 'small' }) end
  field(306, f.dir == 'out' and 'Lent on' or 'Borrowed on', U.date(f.since, true), function() choose_day('Which day was it?', f.since, function(d) if f.due then f.due = d + math.max(0, f.due - f.since) end; f.since = d end) end)
  U.text(gg, 14, 402, f.due and 'Back by ' .. U.date(f.due, true) or 'No date for coming back', 'medium')
  for i, q in ipairs({ { 'Two weeks', 14 }, { 'Four weeks', 28 }, { 'Two months', 61 } }) do U.btn(gg, 12 + (i - 1) * 154, 438, 148, 52, q[1], function() f.due = f.since + q[2] end, { on = f.due == f.since + q[2], font = 'small' }) end
  U.btn(gg, 12, 498, 225, 52, 'Another day', function() choose_day('Back by which day?', f.due or f.since + 28, function(d) f.due = math.max(d, f.since) end) end, { font = 'small', on = f.due ~= nil and f.due ~= f.since + 14 and f.due ~= f.since + 28 and f.due ~= f.since + 61 })
  U.btn(gg, 243, 498, 225, 52, 'No hurry', function() f.due = nil end, { font = 'small', on = not f.due })
  if f.due then stamp(gg, 160, 590, 160, 104, 'DUE', U.date(f.due), 2) else tilted(gg, 160, 590, 160, 104, 0.04, 1); U.center(gg, 0, W, 632, 'no date') end
  local ready = f.title ~= '' and f.who ~= ''
  U.bar(gg, { { 'Back', U.back }, { f.loan and 'Keep' or 'Stamp it', function()
    if f.loan then local l = f.loan; l.title, l.who, l.since, l.due = f.title, f.who, f.since, f.due; save(); U.back(); return end
    local id = 0
    for _, l in ipairs(loans) do id = math.max(id, l.id) end
    local l = { id = id + 1, dir = f.dir, title = f.title, who = f.who, since = f.since, due = f.due }
    loans[#loans + 1] = l; save(); side = f.dir; U.page.home = 1; sel = l; U.home(); U.go('slip')
  end, { on = ready, off = not ready } } })
end
local function same(l)                               -- every time this book went out, the oldest first
  local o, key = {}, l.title:lower()
  for _, q in ipairs(loans) do if q.dir == l.dir and q.title:lower() == key then o[#o + 1] = q end end
  table.sort(o, function(a, b) if a.since ~= b.since then return a.since < b.since end return a.id < b.id end)
  return o
end
function S.slip(gg)
  local l = sel
  gg:rect(50, 14, W - 100, 520, { line_width = 2, radius = 6 })
  U.center(gg, 0, W, 28, 'DATE DUE', 'large')
  gg:line(50, 66, W - 50, 66, { line_width = 3 })
  U.text(gg, 62, 74, l.dir == 'out' and 'with' or 'from'); U.text(gg, 208, 74, 'due'); U.text(gg, 318, 74, 'home')
  local past = same(l)
  local at = 1
  for i, q in ipairs(past) do if q == l then at = i end end
  local first = math.max(1, math.min(at, #past - 5))
  for k = 0, 6 do
    gg:line(50, 98 + k * 46, W - 50, 98 + k * 46)
    local q = past[first + k]
    if q and k < 6 then
      local y = 110 + k * 46
      U.text(gg, 62, y, U.fit(q.who, 136)); U.text(gg, 208, y, q.due and U.date(q.due) or 'no date'); U.text(gg, 318, y, q.back and U.date(q.back) or '')
      if q == l then gg:polygon({ 30, y, 44, y + 9, 30, y + 18 }, { fill = true }) end
    end
  end
  gg:line(198, 66, 198, 374); gg:line(308, 66, 308, 374)
  if l.back then stamp(gg, 150, 392, 180, 88, l.dir == 'out' and 'CAME HOME' or 'GIVEN BACK', U.date(l.back), l.id)
  elseif l.due then stamp(gg, 150, 392, 180, 88, late(l) and 'WAS DUE' or 'DUE', U.date(l.due), l.id) end
  -- the pocket the slip stands in
  gg:polygon({ 24, 496, 170, 496, 240, 528, 310, 496, W - 24, 496, W - 24, 658, 24, 658 }, { fill = true, color = 0 })
  gg:polyline({ 24, 496, 170, 496, 240, 528, 310, 496, W - 24, 496, W - 24, 658, 24, 658, 24, 496 }, { line_width = 3 })
  local rows = kit.wrap(l.title, 'large', W - 80)
  if #rows > 1 then U.center(gg, 0, W, 532, U.fit(rows[1], W - 80, 'large'), 'large'); U.center(gg, 0, W, 566, U.fit(table.concat(rows, ' ', 2), W - 80, 'large'), 'large') else U.center(gg, 0, W, 548, U.fit(l.title, W - 80, 'large'), 'large') end
  U.center(gg, 0, W, 606, U.fit((l.dir == 'out' and 'with ' or 'from ') .. l.who .. ' since ' .. U.date(l.since, true), W - 70))
  U.center(gg, 0, W, 630, l.back and (l.dir == 'out' and 'home since ' or 'given back ') .. U.date(l.back, true) or when(l))
  if l.back then U.btn(gg, 12, 668, W - 24, 58, l.dir == 'out' and 'Lend it again' or 'Borrow it again', function() form = { dir = l.dir, title = l.title, who = '', since = U.today(), due = U.today() + 28 }; U.go('form') end)
  else U.btn(gg, 12, 668, W - 24, 58, l.dir == 'out' and 'It came home' or 'I gave it back', function() l.back = U.today(); save() end, { font = 'large' }) end
  local bar = { { 'Back', U.back } }
  if not l.back then bar[#bar + 1] = { l.dir == 'out' and 'Reminder' or 'A note', function() version = 1; U.go('remind') end, { on = late(l) and l.dir == 'out' } } end
  bar[#bar + 1] = { 'More', function()
    local m = {}
    if l.back then m[1] = { 'Not home after all', function() l.back = nil; save() end }
    else m[1] = { 'Four more weeks', function() l.due = math.max(l.due or 0, U.today()) + 28; save() end }; m[2] = { 'Change the slip', function() form = { loan = l, dir = l.dir, title = l.title, who = l.who, since = l.since, due = l.due }; U.go('form') end } end
    m[#m + 1] = { 'Tear up this slip', function() U.sure('Tear up this slip?', 'It leaves the history too. This cannot be undone.', 'Tear up', function() for i, q in ipairs(loans) do if q == l then table.remove(loans, i) break end end; save(); U.back() end) end }
    U.menu(U.fit(l.title, 360, 'medium'), m)
  end }
  U.bar(gg, bar)
end
local function letters(l)
  local t, day, since = l.title, l.due and U.date(l.due), U.date(l.since)
  local bye = me ~= '' and '\n\n' .. me or ''
  local hello = 'Hello ' .. l.who .. ',\n\n'
  if l.dir == 'in' then
    return { hello .. 'I still have your copy of ' .. t .. '. It is safe here. Is it all right if I keep it a little longer?' .. bye,
      hello .. 'I have finished ' .. t .. ' and would like to bring it back to you. When does it suit you? Thank you for lending it to me.' .. bye,
      hello .. 'This is just to say that I have not forgotten ' .. t .. '. You will get it back' .. (l.due and l.due >= U.today() and ' by ' .. day or ' soon') .. '. Thank you for your patience.' .. bye }
  end
  return { hello .. 'I hope you are enjoying ' .. t .. '. When you have finished it, could you bring it back? ' .. (late(l) and 'We had said ' .. day .. ', so I thought I would ask.' or day and 'We had said ' .. day .. '.' or 'There is no rush.') .. bye,
    hello .. 'Do you still have my copy of ' .. t .. '? I lent it to you on ' .. since .. ' and would love to have it on my shelf again. I can come and fetch it if that is easier.' .. bye,
    hello .. 'A small note from my shelf: there is a gap where ' .. t .. ' used to stand. It misses its neighbours. Could it come home soon?' .. bye }
end
function S.remind(gg)
  local l = sel
  local all = letters(l)
  gg:rect(14, 14, W - 28, 592, { line_width = 2, radius = 4 }); gg:rect(20, 20, W - 40, 580, { line_width = 1, radius = 2 })
  local f = #kit.wrap(all[version], 'large', W - 84) <= 14 and 'large' or 'medium'
  U.para(gg, 42, 52, W - 84, all[version], f, f == 'large' and 14 or 18)
  U.btn(gg, 12, 616, 90, 50, '<', function() version = (version - 2) % #all + 1 end); U.btn(gg, W - 102, 616, 90, 50, '>', function() version = version % #all + 1 end)
  U.center(gg, 0, W, 631, 'Wording ' .. version .. ' of ' .. #all)
  U.btn(gg, 12, 676, W - 24, 52, me ~= '' and 'Signed: ' .. U.fit(me, 200, 'medium') or 'Sign it with your name', function() U.ask('Your name', me, function(s) me = s; save() end, 30) end)
  U.bar(gg, { { 'Back', U.back }, { 'Save as text', function()
    local name = 'Note to ' .. U.safe(l.who) .. ' about ' .. U.safe(l.title) .. '.txt'
    if U.fwrite(name, all[version] .. '\n') then U.say('Saved', 'Connect the reader to a computer. The note is ' .. U.folder('lendinglibrary') .. '/' .. name .. ', ready to paste into a message.') else U.say('Not saved', 'The reader did not let the app write the file.') end
  end, { on = true } } })
end
function S.past(gg)
  local o = {}
  for _, l in ipairs(loans) do if l.back and l.dir == side then o[#o + 1] = l end end
  table.sort(o, function(a, b) if a.back ~= b.back then return a.back > b.back end return a.id > b.id end)
  U.head(gg, side == 'out' and 'Came home' or 'Given back', #o > 0 and U.n(#o, 'slip') .. ' in the drawer' or 'Nothing in the drawer yet')
  if #o == 0 then shelf(gg, 104, 160, false); U.para(gg, 40, 350, W - 80, side == 'out' and 'When a lent book is home again, its slip moves here, so you can still see who had it and when.' or 'When you have given a book back, its slip moves here.', 'medium') end
  local a, b = U.pager(gg, 'past', #o, 7, 684)
  for i = a, b do
    local l, y = o[i], 80 + (i - a) * 86
    U.text(gg, 20, y + 10, U.fit(l.title, W - 40, 'medium'), 'medium')
    U.text(gg, 20, y + 44, U.fit((l.dir == 'out' and 'with ' or 'from ') .. l.who .. ', ' .. U.date(l.since) .. ' to ' .. U.date(l.back, true), W - 40))
    gg:line(20, y + 78, W - 20, y + 78); U.hit(0, y, W, 84, function() sel = l; U.go('slip') end)
  end
  U.bar(gg, { { 'Back', U.back } })
end

U.run(S, { load = function()
    loans = {}
    for _, f in ipairs(U.rows('loans.txt')) do
      if f[1] == 'M' then me = f[2] or '' elseif f[1] == 'L' then loans[#loans + 1] = { id = tonumber(f[2]) or 0, dir = f[3], title = f[4], who = f[5], since = tonumber(f[6]) or 0, due = tonumber(f[7]), back = tonumber(f[8]) } end
    end
  end })
if rawget(_G, '__TEST') then __TEST.api.loans = function() return loans end end
