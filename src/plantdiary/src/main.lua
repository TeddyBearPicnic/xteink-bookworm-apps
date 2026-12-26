-- Plant Diary (MIT): each plant with its portrait, when it was watered and what happened to it.
local U = require('ui')
local W, H = kit.W, kit.H
local plants, sel = {}, nil            -- { id, name, kind, every, place, born, log = { { day, what, text } } }

------------------------------------------------------------------ portraits, 160 x 180; droop 0 or 1

local function pot(d) d.white({ 50, 128, 110, 128, 102, 174, 58, 174 }, 3); d.box(45, 118, 70, 14, 3, 2) end
local function leaf(d, x, y, a, l, w, dark)
  a = math.rad(a)
  local s, c = math.sin(a), -math.cos(a)
  local tx, ty = x + s * l, y + c * l
  local mx, my = x + s * l * 0.45, y + c * l * 0.45
  local p = { x, y, mx - c * w, my + s * w, tx, ty, mx + c * w, my - s * w }
  if dark then d.poly(p) else d.white(p, 2); d.line({ x, y, x + s * l * 0.8, y + c * l * 0.8 }, 1) end
end
local KINDS = {
  { 'leafy', 'Leafy', function(d, z) for i, a in ipairs({ -78, -50, -24, 4, 30, 56, 82 }) do local b = z and a * 1.45 or a; leaf(d, 80, 120, b, 66 + (i % 2) * 24 - (z and 10 or 0), 11, i % 3 == 0) end end },
  { 'split', 'Split-leaf', function(d, z)
    for _, q in ipairs({ { 38, 62 }, { 120, 52 }, { 82, 26 } }) do
      local x, y = q[1], q[2] + (z and 26 or 0)
      d.line({ 80, 120, (80 + x) / 2 + 4, y + 34, x, y + 14 }, 3)
      d.poly({ x, y + 30, x - 26, y + 14, x - 28, y - 6, x - 12, y - 18, x, y - 12, x + 12, y - 18, x + 28, y - 6, x + 26, y + 14 })
      for k = -1, 1, 2 do d.line({ x + k * 8, y + 2, x + k * 30, y - 2 }, 0) end
      for k = -1, 1, 2 do d.hollow(x + k * 13, y + 2, 4); d.hollow(x + k * 12, y + 15, 3) end
    end end },
  { 'cactus', 'Cactus', function(d, z) local k = z and 5 or 0
    d.box(62, 38 + k, 36, 84 - k, 3, 18); d.box(34, 62 + k, 20, 32, 3, 10); d.box(50, 80 + k, 16, 12, 0, 2); d.line({ 52, 93 + k, 62, 93 + k }, 3); d.box(106, 50 + k, 20, 34, 3, 10); d.line({ 98, 83 + k, 108, 83 + k }, 3)
    for y = 50 + k, 110, 14 do d.line({ 72, y, 72, y + 6 }, 2); d.line({ 88, y + 4, 88, y + 10 }, 2) end
    d.disc(80, 34 + k, 8, 2); d.dot(80, 34 + k, 3) end },
  { 'succulent', 'Succulent', function(d, z) for _, r in ipairs({ { 9, 46 }, { 7, 32 }, { 5, 18 } }) do for i = 0, r[1] - 1 do local a = -100 + i * 200 / (r[1] - 1); leaf(d, 80, 118, z and a * 1.1 or a, r[2], 9, r[2] == 32) end end end },
  { 'snake', 'Snake plant', function(d, z) for i, q in ipairs({ { 62, -9, 78 }, { 72, -3, 98 }, { 84, 4, 90 }, { 96, 10, 70 }, { 78, 0, 58 } }) do local t = q[2] * (z and 3.2 or 1); local x2, y2 = q[1] + math.sin(math.rad(t)) * q[3], 120 - math.cos(math.rad(t)) * q[3]; d.white({ q[1] - 7, 120, (q[1] + x2) / 2 - 8, (120 + y2) / 2, x2, y2, (q[1] + x2) / 2 + 8, (120 + y2) / 2, q[1] + 7, 120 }, 2); for k = 1, 4 do local f = k / 5; local x, y = q[1] + (x2 - q[1]) * f, 120 + (y2 - 120) * f; d.line({ x - 6 + k, y + 2, x, y - 2, x + 6 - k, y + 2 }, 2) end end end },
  { 'flower', 'Flowering', function(d, z)
    for i, q in ipairs({ { 48, 50 }, { 82, 28 }, { 116, 56 } }) do
      local x, y = q[1], q[2] + (z and 30 or 0)
      d.line({ 80, 120, (80 + x) / 2, (120 + y) / 2 - 8, x, y }, 3)
      for k = 0, 5 do local a = k * math.pi / 3; d.disc(x + math.cos(a) * 10, y + math.sin(a) * 10, 7, 2) end
      d.dot(x, y, 6)
    end
    leaf(d, 80, 118, -62, 44, 10, true); leaf(d, 80, 118, 64, 44, 10, true) end },
  { 'tree', 'Little tree', function(d, z) d.fill(76, 60, 8, 62); local k = z and 12 or 0; for _, q in ipairs({ { 54, 58, 22 }, { 106, 58, 22 }, { 80, 34, 26 }, { 80, 60, 22 } }) do d.disc(q[1], q[2] + k, q[3], 3) end; d.hollow(80, 52 + k, 24); for _, q in ipairs({ { 60, 50 }, { 80, 30 }, { 98, 56 }, { 78, 62 }, { 112, 60 }, { 48, 64 } }) do d.line({ q[1] - 5, q[2] + k, q[1], q[2] - 4 + k, q[1] + 5, q[2] + k }, 2) end end },
  { 'herb', 'Herb', function(d, z) for i, x in ipairs({ -26, -9, 9, 26 }) do local t = x * (z and 1.9 or 1); local tx, ty = 80 + t, 120 - 84 + (i % 2) * 16 + (z and 18 or 0); d.line({ 80 + x * 0.4, 120, tx, ty }, 2); for k = 1, 4 do local f = 0.25 + k * 0.18; local px, py = 80 + x * 0.4 + (tx - 80 - x * 0.4) * f, 120 + (ty - 120) * f; leaf(d, px, py, -58, 17, 6, k % 2 == 0); leaf(d, px, py, 58, 17, 6, k % 2 == 1) end; leaf(d, tx, ty, 0, 14, 6) end end },
}
local KIND = {}
for _, k in ipairs(KINDS) do KIND[k[1]] = k end
local function portrait(gg, kind, x, y, s, droop) local d = U.pen(gg, x, y, s); (KIND[kind] or KINDS[1])[3](d, droop); pot(d) end

------------------------------------------------------------------ what is kept

local function save()
  local r = {}
  for _, p in ipairs(plants) do
    r[#r + 1] = { 'P', p.id, p.name, p.kind, p.every, p.place or '', p.born }
    for _, l in ipairs(p.log) do r[#r + 1] = { 'L', p.id, l[1], l[2], l[3] or '' } end
  end
  U.save('plants.txt', r)
end
local function last(p, what) for _, l in ipairs(p.log) do if l[2] == what then return l[1] end end end
local function due(p) return (last(p, 'water') or p.born) + p.every - U.today() end          -- days left; 0 today
local function note(p, what, text) table.insert(p.log, 1, { U.today(), what, text }); while #p.log > 80 do table.remove(p.log) end; save() end
local function when(p) local n = due(p); return n < 0 and U.n(-n, 'day') .. ' late' or n == 0 and 'Water today' or 'Water in ' .. U.n(n, 'day') end
local function sorted() local o = {}; for i, p in ipairs(plants) do o[i] = p end; table.sort(o, function(a, b) local x, y = due(a), due(b); if x ~= y then return x < y end return a.id < b.id end); return o end
local WHAT = { water = 'Watered', feed = 'Fed', pot = 'Repotted', leaf = 'New leaf!', note = '' }

local S = {}
function S.home(gg)
  local n = 0
  for _, p in ipairs(plants) do if due(p) <= 0 then n = n + 1 end end
  U.head(gg, 'Plant Diary', #plants == 0 and 'Nobody lives here yet' or n == 0 and 'Everyone is fine today' or U.n(n, 'plant') .. (n == 1 and ' is' or ' are') .. ' thirsty')
  if #plants == 0 then U.mid(gg, function(gg)
    -- a window, and the three on its sill
    gg:rect(20, 90, 440, 242, { line_width = 4, radius = 2 }); for _, x in ipairs({ 166, 313 }) do gg:line(x, 92, x, 328, { line_width = 3 }) end
    gg:circle(424, 126, 17, { line_width = 3 }); gg:polyline({ 190, 122, 200, 114, 212, 118, 224, 108, 240, 114, 250, 122, 190, 122 }, { line_width = 2 })
    for i, k in ipairs({ 'split', 'cactus', 'flower' }) do portrait(gg, k, 14 + (i - 1) * 146, 150, 1) end
    gg:rect(6, 330, 468, 16, { line_width = 4, radius = 2 })
    U.para(gg, 40, 384, W - 80, 'Add your plants. Each gets a portrait, and it droops when you forget the water.', 'medium')
  end) end
  local l = sorted()
  local a, b = U.pager(gg, 'home', #l, 4, 684)
  for i = a, b do
    local p, k = l[i], i - a
    local x, y = 12 + (k % 2) * 232, 80 + (k // 2) * 300
    local d = due(p)
    gg:rect(x, y, 224, 288, { line_width = d <= 0 and 5 or 2, radius = 14 })
    portrait(gg, p.kind, x + 40, y + 6, 0.9, d < 0)
    U.center(gg, x, 224, y + 172, U.fit(p.name, 200, 'medium'), 'medium'); U.center(gg, x, 224, y + 202, when(p))
    U.hit(x, y, 224, 230, function() sel = p; U.page.log = 1; U.go('plant') end)
    U.btn(gg, x + 12, y + 232, 200, 46, last(p, 'water') == U.today() and 'Watered' or 'Water', function() if last(p, 'water') ~= U.today() then note(p, 'water') end end, { font = 'small', on = d <= 0 })
  end
  U.bar(gg, { { '+ Add a plant', function() U.go('kind') end, { on = #plants == 0 } } })
end
function S.kind(gg, change)
  U.head(gg, 'Which one is it like?', 'Pick the closest')
  for i, k in ipairs(KINDS) do
    local x, y = 12 + ((i - 1) % 3) * 154, 80 + ((i - 1) // 3) * 208
    gg:rect(x, y, 146, 198, { line_width = 2, radius = 12 }); portrait(gg, k[1], x + 9, y + 4, 0.8); U.center(gg, x, 146, y + 164, k[2])
    U.hit(x, y, 146, 198, function()
      if change then change.kind = k[1]; save(); U.back(); return end
      U.ask('What is it called?', '', function(s)
        local id = 0
        for _, p in ipairs(plants) do id = math.max(id, p.id) end
        sel = { id = id + 1, name = s ~= '' and s or k[2], kind = k[1], every = (k[1] == 'cactus' or k[1] == 'succulent' or k[1] == 'snake') and 21 or k[1] == 'herb' and 3 or 7, born = U.today(), log = {} }
        plants[#plants + 1] = sel; save(); U.home(); U.go('plant')
      end, 30)
    end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.plant(gg)
  local p = sel
  local d = due(p)
  gg:rect(12, 12, 190, 214, { line_width = 3, radius = 14 }); portrait(gg, p.kind, 27, 24, 1, d < 0)
  U.para(gg, 218, 14, W - 230, p.name, 'large', 2)
  U.text(gg, 218, 92, U.fit(p.place and p.place ~= '' and p.place or KIND[p.kind][2], W - 230)); U.text(gg, 218, 120, when(p), 'medium')
  U.text(gg, 218, 152, 'Every ' .. U.n(p.every, 'day')); U.text(gg, 218, 178, 'Here since ' .. U.date(p.born, true))
  for i, b in ipairs({ { 'Water', 'water' }, { 'Feed', 'feed' }, { 'Repot', 'pot' }, { 'New leaf', 'leaf' } }) do
    local today = last(p, b[2]) == U.today()
    U.btn(gg, 12 + (i - 1) * 116, 240, 108, 50, b[1], function() if not today then note(p, b[2]) end end, { font = 'small', on = today })
  end
  U.text(gg, 14, 308, 'Diary', 'medium')
  if #p.log == 0 then U.text(gg, 14, 344, 'Nothing yet.') end
  local a, b = U.pager(gg, 'log', #p.log, 8, 684)
  for i = a, b do
    local l, y = p.log[i], 342 + (i - a) * 42
    U.text(gg, 14, y + 6, U.date(l[1])); U.text(gg, 110, y + 6, U.fit(l[2] == 'note' and l[3] or WHAT[l[2]], W - 130)); gg:line(14, y + 36, W - 14, y + 36)
    U.hit(0, y, W, 40, function() U.menu(l[2] == 'note' and l[3] or WHAT[l[2]], { { 'Take it out', function() table.remove(p.log, i); save() end } }) end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ Note', function() U.ask('What happened?', '', function(s) if s ~= '' then note(p, 'note', s) end end, 160) end }, { 'Change', function()
    U.menu(p.name, { { 'How often to water', function() U.ask('Water every how many days?', tostring(p.every), function(s) local n = tonumber(s); if n and n >= 1 then p.every = math.min(365, math.floor(n)); save() end end, 3) end },
      { 'Name', function() U.ask('Name', p.name, function(s) if s ~= '' then p.name = s; save() end end, 30) end },
      { 'Where it lives', function() U.ask('Where does it live?', p.place or '', function(s) p.place = s; save() end, 30) end },
      { 'Portrait', function() U.go('kind', p) end },
      { 'Remove', function() U.sure('Remove ' .. p.name .. '?', 'Its diary goes too.', 'Remove', function() for i, q in ipairs(plants) do if q == p then table.remove(plants, i) break end end; save(); U.home() end) end } }) end } })
end
U.run(S, { load = function()
  plants = {}
  local by = {}
  for _, f in ipairs(U.rows('plants.txt')) do
    if f[1] == 'P' then local p = { id = tonumber(f[2]), name = f[3], kind = f[4], every = tonumber(f[5]) or 7, place = f[6], born = tonumber(f[7]) or 0, log = {} }; plants[#plants + 1] = p; by[p.id] = p
    elseif f[1] == 'L' and by[tonumber(f[2])] then local l = by[tonumber(f[2])].log; l[#l + 1] = { tonumber(f[3]) or 0, f[4], f[5] } end
  end end })
if rawget(_G, '__TEST') then __TEST.api.plants = function() return plants end; __TEST.api.due = due end
