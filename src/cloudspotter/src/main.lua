-- Cloud Spotter (MIT): ten kinds of cloud and four special ones, drawn; a short path to tell them apart;
-- and an album of the skies you saw. seen.txt: one row per sighting.
local U = require('ui')
local C = require('clouds')
local W, H = kit.W, kit.H
local seen, sel = {}, nil                     -- { id, cloud, day, line }, the newest first

local function save() local r = {}; for i, s in ipairs(seen) do r[i] = { s.id, s.cloud, s.day, s.line } end; U.save('seen.txt', r) end
local function count(id) local n = 0; for _, s in ipairs(seen) do if s.cloud == id then n = n + 1 end end return n end
local function draw(gg, id, x, y, s, lw) C.draw(U, gg, id, x, y, s, lw or 3) end
local function ask_line(s) U.ask('A line about it', s.line, function(t) s.line = t; save() end, 160) end
local function spot(id)
  local n = 0
  for _, s in ipairs(seen) do n = math.max(n, s.id) end
  sel = { id = n + 1, cloud = id, day = U.today(), line = '' }
  table.insert(seen, 1, sel); save(); U.home(); U.go('album'); U.go('sight'); ask_line(sel)
end
local function open(id) U.page.cloud = C.by[id].i; U.go('cloud') end

local S = {}
function S.home(gg)
  local last = seen[1]
  U.head(gg, 'Cloud Spotter', #seen == 0 and 'Look up. What is over you today?' or U.n(#seen, 'sky', 'skies') .. ' in your album')
  draw(gg, last and last.cloud or 'cumulus', 12, 84, 1.9)
  U.hit(12, 84, 456, 304, function() if last then sel = last; U.go('sight') else open('cumulus') end end)
  U.center(gg, 0, W, 400, last and U.fit('Last seen: ' .. C.by[last.cloud].name .. ', ' .. U.ago(U.today() - last.day), W - 30) or 'Cumulus, a heap of fair weather')
  U.btn(gg, 30, 440, W - 60, 92, 'Which cloud is it?', function() U.go('path', 'start') end, { on = true, font = 'large' })
  U.btn(gg, 30, 548, 204, 72, 'All clouds', function() U.go('all') end); U.btn(gg, 246, 548, 204, 72, 'My sky album', function() U.page.album = 1; U.go('album') end)
  U.center(gg, 0, W, 658, 'When you hear thunder, go indoors.'); U.center(gg, 0, W, 684, 'Never look straight at the sun.')
end
local function card(gg, x, y, id, a, b, fn)              -- a drawing with a line or two below it
  draw(gg, id, x, y, 0.93); U.center(gg, x, 223, y + 154, U.fit(a, 222)); if b then U.center(gg, x, 223, y + 176, U.fit(b, 222)) end
  U.hit(x, y, 224, 198, fn)
end
local function cell(i) return 12 + i % 2 * 233, 84 + i // 2 * 204 end
function S.path(gg, key)
  local q = C.ask[key]
  local fits = q[2] and kit.width(kit.font('small'), q[2]) <= W - 74
  U.head(gg, q[1], fits and q[2] or nil)
  if q[2] and not fits then U.para(gg, 14, #q[3] <= 4 and 486 or 688, W - 28, q[2]) end                  -- never cut short: it can be about the sun
  for i, o in ipairs(q[3]) do
    local x, y = cell(i - 1)
    card(gg, x, y, o[2], o[1], nil, function() if o[3]:sub(1, 1) == '=' then open(o[3]:sub(2)) else U.go('path', o[3]) end end)
  end
  if #q[3] <= 4 then U.para(gg, 30, #q[3] <= 2 and 300 or q[2] and not fits and 546 or 510, W - 60, key == 'start' and 'Skies are often mixed. Choose the cloud that caught your eye, and look at the others after that.' or key == 'lumps' and 'The higher a cloud is, the smaller its lumps look. Your fingers are a good ruler.' or 'Not sure? Open the nearest one and read how to know it. Back brings you here again.', 'medium') end
  U.bar(gg, { { 'Back', U.back }, { 'All clouds', function() U.go('all') end } })
end
function S.all(gg)
  local a, b = U.pager(gg, 'all', #C.list, 6, 688)
  U.head(gg, 'All clouds', ({ 'From high to low', 'Low, and one that reaches from low to high', 'And two you will meet' })[U.page.all])
  for i = a, b do
    local c = C.list[i]
    local x, y = cell(i - a)
    local n = count(c.id)
    card(gg, x, y, c.id, c.name, c.band .. (n > 0 and ', seen ' .. (n == 1 and 'once' or n .. ' times') or ''), function() U.page.cloud = i; U.go('cloud') end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
-- how high it is: a scale of 14 km with a mountain of 4 km beside it
local function heights(gg, c, x, y, w, h)
  local function at(km) return y + h - math.floor(h * km / 14) end
  gg:line(x, y + h, x + w, y + h, { line_width = 3 })
  gg:polygon({ x + 26, y + h, x + 48, at(3), x + 55, at(3.4), x + 62, at(4), x + 72, at(2.6), x + 88, y + h }, { fill = true, color = 0 }); gg:polyline({ x + 26, y + h, x + 48, at(3), x + 55, at(3.4), x + 62, at(4), x + 72, at(2.6), x + 88, y + h }, { line_width = 2 })
  for _, km in ipairs({ 0, 2, 4, 6, 8, 10, 12, 14 }) do gg:line(x, at(km), x + (km % 4 == 0 and 10 or 6), at(km), { line_width = 2 }) end
  gg:line(x, y, x, y + h, { line_width = 2 })
  local t, b = at(c.hi), math.max(at(c.hi) + 8, at(c.lo))
  if b >= y + h then b = y + h - 2; t = math.min(t, b - 8) end
  gg:rect(x + 14, t, w - 14, b - t, { line_width = 2, radius = 5 })
  for q = t + 5, b - 4, 5 do gg:line(x + 18, q, x + w - 5, q) end
end
local function km(v) return v < 1 and tostring(math.floor(v * 1000)) .. ' m' or v .. ' km' end
function S.cloud(gg)
  U.pager(gg, 'cloud', #C.list, 1)
  local i = U.page.cloud
  local c = C.list[i]
  U.head(gg, c.name, c.means)
  draw(gg, c.id, 12, 70, 1.9)
  heights(gg, c, 16, 392, 100, 240)
  U.para(gg, 14, 644, 116, c.lo == 0 and 'Up to about\n' .. km(c.hi) or c.id == 'mammatus' and 'Mostly at middle height' or 'About\n' .. (c.lo < 1 and km(c.lo) or c.lo) .. ' to ' .. km(c.hi))
  local y = 388
  local function part(t, s) U.text(gg, 136, y, t, 'medium'); y = U.para(gg, 136, y + 28, W - 150, s) + 8 end
  part('How to know it', c.know); part('Weather it often brings', c.weather)
  if c.care then
    local n = #kit.wrap(c.care, 'small', W - 176)
    gg:rect(134, y + 2, W - 146, n * 24 + 14, { line_width = 3, radius = 8 }); U.para(gg, 146, y + 10, W - 176, c.care)
  end
  U.bar(gg, { { 'Back', U.back }, { '<', function() U.page.cloud = (i - 2) % #C.list + 1 end }, { '>', function() U.page.cloud = i % #C.list + 1 end }, { 'I saw it', function() spot(c.id) end, { on = true } } })
end
function S.album(gg)
  U.head(gg, 'My sky album', #seen == 0 and 'Still empty' or U.n(#seen, 'sky', 'skies'))
  if #seen == 0 then
    draw(gg, 'cirrus', 72, 120, 1.4)
    for _, p in ipairs({ { 72, 120, 1, 1 }, { 408, 120, -1, 1 }, { 72, 344, 1, -1 }, { 408, 344, -1, -1 } }) do gg:polygon({ p[1] - 8 * p[3], p[2] - 8 * p[4], p[1] + 30 * p[3], p[2] - 8 * p[4], p[1] - 8 * p[3], p[2] + 30 * p[4] }, { fill = true }) end
    U.para(gg, 44, 400, W - 88, 'Find a cloud, tap "I saw it", and it is pasted in here with the day and a line of yours.', 'medium')
    U.btn(gg, 60, 560, W - 120, 76, 'Which cloud is it?', function() U.home(); U.go('path', 'start') end, { on = true })
  end
  local a, b = U.pager(gg, 'album', #seen, 6, 688)
  for i = a, b do
    local s = seen[i]
    local x, y = cell(i - a)
    card(gg, x, y, s.cloud, C.by[s.cloud].name .. ', ' .. U.date(s.day), s.line ~= '' and s.line or nil, function() sel = s; U.go('sight') end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.sight(gg)
  local s = sel
  local c = C.by[s.cloud]
  draw(gg, s.cloud, 12, 24, 1.9)
  for _, p in ipairs({ { 12, 24, 1, 1 }, { 468, 24, -1, 1 }, { 12, 328, 1, -1 }, { 468, 328, -1, -1 } }) do gg:polygon({ p[1] - 7 * p[3], p[2] - 7 * p[4], p[1] + 30 * p[3], p[2] - 7 * p[4], p[1] - 7 * p[3], p[2] + 30 * p[4] }, { fill = true }) end
  U.text(gg, 24, 352, c.name, 'large'); U.right(gg, W - 24, 358, U.date(s.day, true), 'medium')
  for i = 0, 5 do gg:line(24, 430 + i * 34, W - 24, 430 + i * 34) end
  local rows = kit.wrap(s.line ~= '' and s.line or 'Tap to write a line: where you were, what the wind did.', 'medium', W - 56)
  for i, l in ipairs(rows) do if i <= 6 then U.text(gg, 26, 403 + (i - 1) * 34, l, 'medium') end end
  U.hit(12, 340, W - 24, 280, function() ask_line(s) end)
  U.btn(gg, 12, 660, 224, 60, 'About ' .. c.name, function() open(s.cloud) end); U.btn(gg, 244, 660, 224, 60, 'Another day', function()
    U.ask('Which day? Like 2026-08-14', '', function(t)
      local yy, mm, dd = t:match('^(%d%d%d%d)%D(%d+)%D(%d+)$')
      mm, dd = tonumber(mm), tonumber(dd)
      if yy and mm >= 1 and mm <= 12 and dd >= 1 and dd <= 31 then
        s.day = U.days(tonumber(yy), mm, dd); table.sort(seen, function(a, b) if a.day ~= b.day then return a.day > b.day end return a.id > b.id end); save()
      else U.say('I did not get that date', 'Write it like 2026-08-14: year, month, day.') end
    end, 10)
  end)
  U.bar(gg, { { 'Back', U.back }, { 'Delete', function() U.sure('Take it out of the album?', 'This cannot be undone.', 'Delete', function() for i, q in ipairs(seen) do if q == s then table.remove(seen, i) break end end; save(); U.back() end) end } })
end
U.run(S, { load = function()
  seen = {}
  for _, f in ipairs(U.rows('seen.txt')) do if C.by[f[2]] then seen[#seen + 1] = { id = tonumber(f[1]) or 0, cloud = f[2], day = tonumber(f[3]) or 0, line = f[4] or '' } end end
end })
if rawget(_G, '__TEST') then __TEST.api.seen = function() return seen end end
