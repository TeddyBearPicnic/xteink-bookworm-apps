-- Letter Desk (MIT): slow letters. Write one, seal it, and choose the day it may be opened. Until then
-- the app shows the envelope and nothing else (the words stay on the card, so it is a promise, not a safe).
local U = require('ui')
local W, H = kit.W, kit.H
local letters, sel = {}, nil          -- { id, to, from, day, open, state = 'draft' | 'sealed' | 'opened', stamp, text }
local STAMPS = {
  { 'bird', function(d) d.poly({ 8, 30, 26, 20, 34, 8, 40, 20, 54, 16, 44, 30, 36, 42, 20, 42 }); d.hollow(41, 22, 2); d.line({ 26, 42, 24, 52 }, 2); d.line({ 32, 42, 32, 52 }, 2) end },
  { 'moon', function(d) d.poly({ 40, 6, 24, 10, 14, 24, 14, 38, 24, 51, 40, 55, 51, 50, 36, 43, 29, 31, 30, 17 }); d.dot(48, 18, 2); d.dot(52, 32, 2) end },
  { 'leaf', function(d) d.white({ 50, 8, 52, 26, 40, 44, 20, 48, 12, 38, 16, 22, 32, 10 }, 3); d.line({ 46, 13, 22, 38, 8, 54 }, 3) end },
  { 'tea', function(d) d.white({ 12, 24, 44, 24, 40, 48, 16, 48 }, 3); d.line({ 43, 28, 54, 30, 50, 41, 41, 41 }, 3); d.fill(8, 51, 40, 4); d.line({ 22, 18, 25, 12, 21, 6 }, 2); d.line({ 33, 18, 36, 12, 32, 6 }, 2) end },
  { 'boat', function(d) d.poly({ 6, 42, 54, 42, 46, 53, 14, 53 }); d.line({ 30, 6, 30, 42 }, 3); d.white({ 33, 10, 50, 37, 33, 37 }, 2); d.poly({ 27, 14, 27, 37, 13, 37 }) end },
  { 'star', function(d) local p = {}; for i = 0, 9 do local t, r = i * math.pi / 5, i % 2 == 0 and 26 or 11; p[#p + 1] = 30 + math.sin(t) * r; p[#p + 1] = 31 - math.cos(t) * r end; d.poly(p) end },
}
local STAMP = {}
for _, s in ipairs(STAMPS) do STAMP[s[1]] = s[2] end
local function file(l) return 'l' .. l.id .. '.txt' end
local function save()
  local r = {}
  for _, l in ipairs(letters) do r[#r + 1] = { l.id, l.to, l.from, l.day, l.open or '', l.state, l.stamp } end
  U.save('letters.txt', r)
end
local function text(l) if not l.text then l.text = kit.read(file(l)) or '' end return l.text end
local function put(l, t) l.text = t; kit.write(file(l), t) end
local function ready(l) return l.state == 'sealed' and l.open <= U.today() end
local function envelope(gg, l, x, y, w, h, back)
  gg:rect(x, y, w, h, { line_width = 3, radius = 4 })
  if back then
    gg:line(x, y, x + w // 2, y + h * 6 // 10, { line_width = 3 }); gg:line(x + w, y, x + w // 2, y + h * 6 // 10, { line_width = 3 })
    local cx, cy, r = x + w // 2, y + h * 6 // 10, h // 8
    gg:circle(cx, cy, r, { fill = true }); gg:circle(cx, cy, r - 5, { line_width = 2, color = 0 }); gg:circle(cx, cy, r - 5, { fill = true, color = 0 })
    STAMP[l.stamp](U.pen(gg, cx - r + 8, cy - r + 8, (r * 2 - 16) / 60))
    return
  end
  local s = h * 0.36
  local sx, sy = x + w - math.floor(s) - 12, y + 12
  gg:rect(sx, sy, math.floor(s), math.floor(s * 1.12), { line_width = 2, radius = 1 }); STAMP[l.stamp](U.pen(gg, sx + math.floor(s * 0.1), sy + math.floor(s * 0.14), s * 0.8 / 60))
  for k = 0, 2 do gg:line(sx - math.floor(s * 0.75), sy + 10 + k * 9, sx + 6, sy + 10 + k * 9) end
end

local S = {}
function S.home(gg)
  local n, wait = 0, 0
  for _, l in ipairs(letters) do if ready(l) then n = n + 1 elseif l.state == 'sealed' then wait = wait + 1 end end
  U.head(gg, 'Letter Desk', n > 0 and U.n(n, 'letter') .. ' may be opened today' or wait > 0 and U.n(wait, 'letter') .. ' on the way' or 'Write slowly. Open it later.')
  local o = {}
  for _, l in ipairs(letters) do o[#o + 1] = l end
  local rank = function(l) return ready(l) and 0 or l.state == 'draft' and 1 or l.state == 'sealed' and 2 or 3 end
  table.sort(o, function(a, b) local x, y = rank(a), rank(b); if x ~= y then return x < y end; if x == 2 and a.open ~= b.open then return a.open < b.open end; return a.id > b.id end)
  if #o == 0 then U.mid(gg, function(gg)
    envelope(gg, { stamp = 'bird' }, 60, 130, 300, 190)
    for i, w in ipairs({ 120, 150, 90 }) do gg:line(100, 222 + i * 22, 100 + w, 222 + i * 22, { line_width = 2 }) end
    local d = U.pen(gg, 336, 236, 1)                                   -- an ink bottle, and the pen that waits in it
    d.line({ 52, 26, 86, -92 }, 9); d.poly({ 82, -90, 92, -88, 98, -124 }); d.box(20, 20, 62, 16, 4, 3); d.box(4, 34, 94, 76, 4, 12); d.fill(14, 62, 74, 38, 6)
    gg:line(40, 347, 440, 347, { line_width = 4 })
    U.para(gg, 40, 384, W - 80, 'A letter to yourself in a year. To a friend, for their birthday. To whoever finds this reader.', 'medium')
  end) end
  local a, b = U.pager(gg, 'home', #o, 5, 678)
  for i = a, b do
    local l, y = o[i], 80 + (i - a) * 118
    envelope(gg, l, 24, y + 7, 132, 86, l.state == 'sealed')
    U.text(gg, 182, y + 10, U.fit('To ' .. l.to, W - 196, 'medium'), 'medium')
    U.text(gg, 182, y + 42, U.fit(l.state == 'draft' and 'Not sealed yet' or ready(l) and 'Open it today!' or l.state == 'sealed' and 'Opens ' .. U.date(l.open, true) or 'From ' .. U.date(l.day, true), W - 196))
    if l.state == 'sealed' and not ready(l) then U.text(gg, 182, y + 68, 'in ' .. U.n(l.open - U.today(), 'day')) end
    if ready(l) then gg:rect(8, y - 6, W - 16, 112, { line_width = 4, radius = 10 }) end
    U.hit(0, y, W, 112, function() sel = l; U.page.text = 1; U.go(l.state == 'draft' and 'draft' or 'sealed') end)
  end
  U.bar(gg, { { '+ Write a letter', function()
    U.ask('Who is it to?', '', function(s)
      local id = 0
      for _, l in ipairs(letters) do id = math.max(id, l.id) end
      sel = { id = id + 1, to = s ~= '' and s or 'my future self', from = letters[1] and letters[1].from or '', day = U.today(), state = 'draft', stamp = STAMPS[id % #STAMPS + 1][1], text = '' }
      table.insert(letters, 1, sel); save(); U.page.text = 1; U.go('draft')
    end, 40)
  end, { on = true } } })
end
local function lines(l)
  local rows = { 'Dear ' .. l.to .. ',', '' }
  for p in (text(l) .. '\n'):gmatch('([^\n]*)\n') do if p == '' then rows[#rows + 1] = '' else for _, r in ipairs(kit.wrap(p, 'medium', W - 72)) do rows[#rows + 1] = r end end end
  while rows[#rows] == '' and #rows > 2 do rows[#rows] = nil end
  if l.from ~= '' then rows[#rows + 1] = ''; rows[#rows + 1] = '>' .. l.from end
  return rows
end
local function paper(gg, l, bottom)
  local rows = lines(l)
  gg:rect(14, 14, W - 28, bottom - 14, { line_width = 2, radius = 3 })
  U.right(gg, W - 36, 28, U.date(l.day, true))
  local per = (bottom - 80) // 32
  local a, b = U.pager(gg, 'text', #rows, per)
  for i = a, b do
    local y = 60 + (i - a) * 32
    if rows[i]:sub(1, 1) == '>' and i == #rows then U.right(gg, W - 40, y, rows[i]:sub(2), 'medium') else U.text(gg, 36, y, rows[i], 'medium') end
  end
  if #rows > per then
    U.center(gg, 0, W, bottom - 26, U.page.text .. ' / ' .. ((#rows + per - 1) // per))
    U.hit(0, 14, W // 2, bottom - 14, function() U.page.text = math.max(1, U.page.text - 1) end); U.hit(W // 2, 14, W // 2, bottom - 14, function() U.page.text = math.min((#rows + per - 1) // per, U.page.text + 1) end)
  end
end
local function seal(l)
  if text(l) == '' then U.say('There is nothing in it yet', 'Write something first.'); return end
  local t = U.today()
  local y, m, d = U.civil(t)
  local function close(day) l.open, l.state, l.day = day, 'sealed', t; save(); U.back(); U.go('sealed') end
  local function year(n) return U.days(y + n, m, m == 2 and d == 29 and 28 or d) end
  U.menu('When may it be opened?', { { 'In a week', function() close(t + 7) end }, { 'In a month', function() close(t + 30) end }, { 'In six months', function() close(t + 182) end }, { 'In a year', function() close(year(1)) end },
    { 'On a day I choose', function()
      U.ask('Which day? Like 2027-08-14', '', function(s)
        local yy, mm, dd = s:match('^(%d%d%d%d)%D(%d+)%D(%d+)$')
        mm, dd = tonumber(mm), tonumber(dd)
        local day = yy and mm >= 1 and mm <= 12 and dd >= 1 and dd <= 31 and U.days(tonumber(yy), mm, dd)
        if not day then U.say('I did not get that date', 'Write it like 2027-08-14: year, month, day.') elseif day <= t then U.say('That day is already here', 'Choose one that is still to come.') else close(day) end
      end, 10)
    end } })
end
function S.draft(gg)
  local l = sel
  paper(gg, l, 594)
  U.hit(14, 14, W - 28, #lines(l) > 16 and 40 or 580, function() U.write('To ' .. l.to, text(l), function(t) put(l, t) end, 8000) end)
  U.btn(gg, 12, 604, 224, 54, 'Write', function() U.write('To ' .. l.to, text(l), function(t) put(l, t) end, 8000) end, { on = text(l) == '' })
  U.btn(gg, 244, 604, 224, 54, l.from ~= '' and 'Signed ' .. U.fit(l.from, 110) or 'Sign it', function() U.ask('Sign as', l.from, function(s) l.from = s; save() end, 40) end)
  for i, s in ipairs(STAMPS) do
    local x = 12 + (i - 1) * 77
    gg:rect(x, 666, 71, 62, { line_width = l.stamp == s[1] and 4 or 1, radius = 6 }); s[2](U.pen(gg, x + 9, 671, 0.88)); U.hit(x, 666, 71, 62, function() l.stamp = s[1]; save() end)
  end
  U.bar(gg, { { 'Back', U.back }, { 'Tear up', function() U.sure('Tear it up?', 'This cannot be undone.', 'Tear it up', function() U.remove(file(l)); for i, q in ipairs(letters) do if q == l then table.remove(letters, i) break end end; save(); U.home() end) end }, { 'Seal it', function() seal(l) end, { on = text(l) ~= '' } } })
end
function S.sealed(gg)
  local l = sel
  if l.state == 'opened' then
    paper(gg, l, 720)
    U.bar(gg, { { 'Back', U.back }, { 'Print', function()
      local g = U.svg()
      local rows, y = lines(l), 90
      U.right(g, W - 36, 36, U.date(l.day, true))
      for i, r in ipairs(rows) do if r:sub(1, 1) == '>' and i == #rows then U.right(g, W - 40, y, r:sub(2), 'medium') else U.text(g, 36, y, r, 'medium') end; y = y + 32 end
      U.export('letterdesk', 'Letter to ' .. U.safe(l.to) .. ' ' .. l.id .. '.html', U.page_html('Letter to ' .. l.to, g:done(), 480, math.max(620, y + 40)))
    end }, { 'Tear up', function() U.sure('Tear it up?', 'This cannot be undone.', 'Tear it up', function() U.remove(file(l)); for i, q in ipairs(letters) do if q == l then table.remove(letters, i) break end end; save(); U.home() end) end } })
    return
  end
  envelope(gg, l, 40, 130, W - 80, 270, true)
  U.center(gg, 0, W, 440, U.fit('To ' .. l.to, W - 40, 'large'), 'large')
  U.center(gg, 0, W, 486, 'Sealed ' .. U.date(l.day, true), 'medium')
  if ready(l) then
    U.btn(gg, 80, 560, W - 160, 84, 'Break the seal', function() l.state = 'opened'; save() end, { on = true })
    U.bar(gg, { { 'Not yet', U.back } })
  else
    local n = l.open - U.today()
    U.center(gg, 0, W, 560, 'Opens ' .. U.date(l.open, true), 'medium'); U.center(gg, 0, W, 600, n == 1 and 'Only one more sleep' or n .. ' more sleeps', 'large')
    U.bar(gg, { { 'Back', U.back } })
  end
end
U.run(S, { load = function() letters = {}; for _, f in ipairs(U.rows('letters.txt')) do letters[#letters + 1] = { id = tonumber(f[1]), to = f[2], from = f[3], day = tonumber(f[4]) or 0, open = tonumber(f[5]), state = f[6], stamp = STAMP[f[7]] and f[7] or 'bird' } end end })
if rawget(_G, '__TEST') then __TEST.api.letters = function() return letters end end
