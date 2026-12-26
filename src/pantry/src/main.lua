-- Pantry (MIT): what is in the freezer, the fridge and the cupboard, how much, and since when.
local U = require('ui')
local W, H = kit.W, kit.H
local PLACES = { { 'freezer', 'Freezer' }, { 'fridge', 'Fridge' }, { 'cupboard', 'Cupboard' } }
local items, place, sort, buy = {}, 'freezer', 'old', {}       -- { name, place, n, day, by }; buy: what ran out

local function save()
  local r = { { 'S', sort, place } }
  for _, i in ipairs(items) do r[#r + 1] = { 'I', i.name, i.place, i.n, i.day, i.by or '' } end
  for _, b in ipairs(buy) do r[#r + 1] = { 'B', b } end
  U.save('pantry.txt', r)
end
local function name(k) for _, p in ipairs(PLACES) do if p[1] == k then return p[2] end end end
local function shown()
  local o = {}
  for _, i in ipairs(items) do if i.place == place then o[#o + 1] = i end end
  table.sort(o, function(a, b)
    if sort == 'az' then return a.name:lower() < b.name:lower() end
    local x, y = a.by or 1e9, b.by or 1e9
    if x ~= y then return x < y end
    if a.day ~= b.day then return a.day < b.day end
    return a.name < b.name
  end)
  return o
end
local function drop(i) for k, x in ipairs(items) do if x == i then table.remove(items, k) break end end end
local function used(i)
  i.n = i.n - 1
  if i.n <= 0 then
    drop(i)
    kit.show({ title = 'That was the last ' .. i.name, rows = { { { 'Add to shopping', function() kit.close(); buy[#buy + 1] = i.name; save() end }, { 'No need', kit.close } } }, cancel = kit.close })
  end
  save()
end
-- "18 Mar", "18/3", "2027-03-18" or "5" (days from now)
local function read_day(s)
  local t = U.today()
  local y, m, d = s:match('^(%d%d%d%d)%-(%d+)%-(%d+)$')
  if y then return U.days(tonumber(y), tonumber(m), tonumber(d)) end
  if s:match('^%d+$') then return t + tonumber(s) end
  local dd, mm = s:match('^(%d+)%s*(%a%a%a)')
  if dd then for i, n in ipairs(U.MON) do if n:lower() == mm:lower() then m = i end end; d = tonumber(dd) end
  if not m then
    local mo, dy = s:match('^(%a%a%a)%a*%s*(%d+)$')
    if mo then for i, n in ipairs(U.MON) do if n:lower() == mo:lower() then m = i end end; d = tonumber(dy) end
  end
  if not m or not d or d < 1 or d > 31 then return nil end
  local yy = U.civil(t)
  local day = U.days(yy, m, d)
  return day < t - 60 and U.days(yy + 1, m, d) or day
end
local function best(i)
  U.ask('Best before? Like 18 Mar, or days from now', i.by and U.date(i.by) or '', function(s)
    if s == '' then i.by = nil; save(); return end
    local d = read_day(s)
    if d then i.by = d; save() else U.say('I did not get that date', 'Write it like 18 Mar, or a number of days such as 5.') end
  end, 12)
end
local function add(n)
  local q, rest = n:match('^(%d+)%s*x?%s+(.+)$')
  local i = { name = rest or n, place = place, n = math.max(1, math.min(99, tonumber(q) or 1)), day = U.today() }
  items[#items + 1] = i; save()
end

local S = {}
function S.home(gg)
  local t = U.today()
  local soon = 0
  for _, i in ipairs(items) do if i.by and i.by - t <= 3 then soon = soon + 1 end end
  U.head(gg, 'Pantry', #items == 0 and 'What is in the house?' or soon > 0 and U.n(soon, 'thing') .. ' to use up soon' or U.n(#items, 'thing') .. ' in the house')
  for k, p in ipairs(PLACES) do
    local n = 0
    for _, i in ipairs(items) do if i.place == p[1] then n = n + 1 end end
    U.btn(gg, 12 + (k - 1) * 154, 76, 148, 50, p[2] .. (n > 0 and (' ' .. n) or ''), function() place = p[1]; U.page.home = 1; save() end, { on = place == p[1], font = 'small' })
  end
  local l = shown()
  if #l == 0 then U.mid(gg, function(gg)
    local d = U.pen(gg, 130, 150, 1)
    if place == 'freezer' or place == 'fridge' then
      d.box(0, 0, 220, 270, 5, 16); d.line({ 0, 92, 220, 92 }, 4); d.fill(22, 30, 9, 40, 4); d.fill(22, 116, 9, 74, 4); d.fill(20, 270, 24, 10); d.fill(176, 270, 24, 10)
      if place == 'freezer' then for k = 0, 2 do local a = k * math.pi / 3; local c, s = math.cos(a) * 30, math.sin(a) * 30; d.line({ 124 - c, 46 - s, 124 + c, 46 + s }, 4) end
      else d.box(92, 136, 34, 66, 3, 4); d.line({ 92, 156, 126, 156 }, 3); d.disc(158, 184, 18, 3); d.line({ 158, 166, 164, 156 }, 3); d.box(82, 202, 112, 8, 3) end
    else
      d.box(0, 0, 220, 270, 5, 4); d.line({ 0, 132, 220, 132 }, 5)
      for i, h in ipairs({ 70, 52, 84 }) do local x = 22 + (i - 1) * 62; d.box(x, 130 - h, 48, h, 3, 8); d.fill(x + 6, 122 - h, 36, 9, 2); d.box(x + 9, 130 - h * 0.62, 30, 20, 2) end
      d.box(24, 190, 40, 74, 3, 3); d.ring(44, 226, 11, 3); d.box(84, 212, 52, 52, 3, 8); d.line({ 84, 228, 136, 228 }, 2); d.poly({ 158, 264, 202, 264, 196, 206, 164, 206 }); d.fill(170, 196, 20, 10, 2)
    end
    U.para(gg, 40, 470, W - 80, 'Nothing in the ' .. name(place):lower() .. '. Tap + Add and write something like "2 lasagne".', 'medium') end, 136) end
  local a, b = U.pager(gg, 'home', #l, 8, 684)
  for k = a, b do
    local i, y = l[k], 138 + (k - a) * 67
    local late = i.by and i.by < t
    U.text(gg, 16, y + 6, U.fit(i.name, 250, 'medium'), 'medium')
    local s = (i.day == t and 'added today' or 'since ' .. U.date(i.day)) .. (t - i.day > 60 and (', ' .. U.ago(t - i.day):gsub(' ago', '')) or '')
    if i.by then s = late and 'best before ' .. U.date(i.by) .. ', check it' or i.by == t and 'best before today' or i.by - t <= 7 and 'use in ' .. U.n(i.by - t, 'day') or 'best before ' .. U.date(i.by) end
    if i.by and i.by - t <= 3 then gg:rect(12, y + 32, kit.width(kit.font('small'), s) + 16, 25, { line_width = 2, radius = 8 }); U.text(gg, 20, y + 34, s) else U.text(gg, 16, y + 34, s) end
    U.right(gg, W - 122, y + 16, 'x ' .. i.n, 'medium')
    U.btn(gg, W - 110, y + 6, 98, 46, 'Use one', function() used(i) end, { font = 'small' })
    gg:line(12, y + 62, W - 12, y + 62)
    U.hit(0, y, W - 114, 64, function()
      local other = {}
      for _, p in ipairs(PLACES) do if p[1] ~= i.place then other[#other + 1] = { 'To ' .. p[2]:lower(), function() kit.close(); i.place, i.day = p[1], U.today(); save() end } end end
      kit.show({ title = i.name, cancel = kit.close, rows = { { { 'One more', function() i.n = math.min(99, i.n + 1); save() end }, { 'One less', function() kit.close(); used(i) end } }, { { 'Best before', function() kit.close(); best(i) end }, { 'Rename', function() kit.close(); U.ask('Name', i.name, function(s) if s ~= '' then i.name = s; save() end end, 40) end } }, other,
        { { 'All gone', function() kit.close(); i.n = 1; used(i) end }, { 'Close', kit.close } } } })
    end)
  end
  U.bar(gg, { { '+ Add', function() U.ask('What went in the ' .. name(place):lower() .. '?', '', function(s) if s ~= '' then add(s) end end, 40) end, { on = true } },
    { sort == 'old' and 'Oldest first' or 'A to Z', function() sort = sort == 'old' and 'az' or 'old'; save() end, { font = 'small' } }, { 'Shopping' .. (#buy > 0 and (' ' .. #buy) or ''), function() U.go('buy') end, { font = 'small' } } })
end
function S.buy(gg)
  U.head(gg, 'Shopping', #buy == 0 and 'Nothing ran out' or 'Tap what is in the basket')
  local a, b = U.pager(gg, 'buy', #buy, 9, 684)
  for i = a, b do
    local y = 84 + (i - a) * 66
    gg:rect(20, y + 12, 32, 32, { line_width = 2, radius = 6 }); U.text(gg, 70, y + 14, U.fit(buy[i], W - 100, 'medium'), 'medium'); gg:line(12, y + 60, W - 12, y + 60)
    U.hit(0, y, W, 64, function()
      local n = buy[i]
      kit.show({ title = 'Got ' .. n .. '?', cancel = kit.close, rows = { { { 'Yes, into the ' .. name(place):lower(), function() kit.close(); table.remove(buy, i); add(n) end } }, { { 'Just cross it off', function() kit.close(); table.remove(buy, i); save() end } }, { { 'Close', kit.close } } } })
    end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ Add', function() U.ask('What do you need?', '', function(s) if s ~= '' then buy[#buy + 1] = s; save() end end, 40) end } })
end
U.run(S, { load = function()
  items, buy = {}, {}
  for _, f in ipairs(U.rows('pantry.txt')) do
    if f[1] == 'S' then sort, place = f[2], f[3] elseif f[1] == 'B' then buy[#buy + 1] = f[2]
    elseif f[1] == 'I' then items[#items + 1] = { name = f[2], place = f[3], n = tonumber(f[4]) or 1, day = tonumber(f[5]) or 0, by = tonumber(f[6]) } end
  end end })
if rawget(_G, '__TEST') then __TEST.api.items = function() return items end; __TEST.api.read_day = read_day; __TEST.api.buy = function() return buy end end
