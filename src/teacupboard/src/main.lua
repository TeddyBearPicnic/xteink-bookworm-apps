-- Tea Cupboard (MIT): your teas as tins on a shelf, a steeping timer that counts down slowly for e-ink, a pick for
-- the time of day, and a list to buy. teas.txt: one tea a line; list.txt: other things to buy; steep.txt: the pot on now.
local U = require('ui')
local W, H = kit.W, kit.H
local teas, extra, tea, pot = {}, {}, nil, nil           -- pot: { id, ends, secs }: ends in seconds of the reader's clock
local pick, want_caf = nil, nil
-- general starting points: name, C, half minutes, has caffeine
local KINDS = {
  { 'Black', 96, 8, true }, { 'Green', 80, 4, true }, { 'Oolong', 90, 6, true }, { 'White', 85, 7, true }, { 'Pu-erh', 96, 6, true },
  { 'Spiced chai', 96, 10, true }, { 'Rooibos', 98, 12, false }, { 'Herbal', 98, 12, false }, { 'Other', 90, 6, true },
}
local LEFT = { [0] = 'Out', 'Low', 'Half', 'Full' }
local TASTE = { 'floral', 'grassy', 'nutty', 'malty', 'smoky', 'sweet', 'honey', 'fruity', 'citrus', 'berry', 'spicy', 'minty', 'earthy', 'woody', 'creamy', 'toasty', 'fresh', 'bitter', 'brisk', 'mellow', 'light', 'rich' }

local function save()
  local r = {}
  for i, t in ipairs(teas) do r[i] = { t.id, t.kind, t.name, t.left, t.cups, table.concat(t.notes, ';'), t.caf and 1 or 0, t.half, t.temp, t.own } end
  U.save('teas.txt', r)
end
local function save_list() local r = {}; for i, x in ipairs(extra) do r[i] = { x } end; U.save('list.txt', r) end
local function secs() local n = U.now(); if n.hour then return U.today() * 86400 + n.hour * 3600 + (n.minute or 0) * 60 + (n.second or 0) end; return tonumber(n.local_sec) or 0 end
local function hour() return tonumber(U.now().hour) or 12 end
local function by_id(id) for _, t in ipairs(teas) do if t.id == id then return t end end end
local function mins(half) return (half // 2 > 0 and half // 2 .. '' or '') .. (half % 2 == 1 and (half > 1 and ' 1/2' or '1/2') or '') .. ' min' end
local function heat(c) return c .. ' C, ' .. ((c * 9 + 2) // 5 + 32) .. ' F' end

------------------------------------------------------------------ pictures

-- a tin, 100 x 130; its band is different for each kind; the little window shows how much is left
local function tin(gg, x, y, s, t)
  local d = U.pen(gg, x, y, s)
  d.box(8, 26, 84, 102, 3, 8); d.box(4, 10, 92, 18, 3, 6); d.box(38, 1, 24, 10, 3, 4)
  local k = t.kind
  if k == 1 then d.fill(9, 44, 82, 5); d.fill(9, 54, 82, 5)
  elseif k == 2 then for i = 0, 5 do d.line({ 14 + i * 14, 60, 22 + i * 14, 42 }, 2) end
  elseif k == 3 then for i = 0, 4 do d.ring(18 + i * 16, 51, 7, 2) end
  elseif k == 4 then for i = 0, 5 do d.dot(17 + i * 13, 46 + i % 2 * 10, 3) end
  elseif k == 5 then for i = 0, 2 do d.box(14 + i * 26, 42, 20, 18, 2, 1); d.box(19 + i * 26, 47, 10, 8, 1) end
  elseif k == 6 then for i = 0, 4 do local a = 18 + i * 16; d.line({ a - 6, 51, a + 6, 51 }, 2); d.line({ a, 43, a, 59 }, 2); d.line({ a - 4, 45, a + 4, 57 }, 2); d.line({ a + 4, 45, a - 4, 57 }, 2) end
  elseif k == 7 then d.line({ 10, 58, 20, 44, 30, 58, 40, 44, 50, 58, 60, 44, 70, 58, 80, 44, 90, 58 }, 3)
  elseif k == 8 then for i = 0, 3 do local a = 22 + i * 19; for q = 0, 4 do d.dot(a + math.sin(q * 1.2566) * 5, 51 - math.cos(q * 1.2566) * 5, 2.6) end; d.hollow(a, 51, 2) end
  else d.line({ 9, 44, 91, 44 }, 2); d.line({ 9, 58, 91, 58 }, 2) end
  d.box(38, 72, 24, 48, 2, 6)
  local h = ({ [0] = 0, 10, 23, 40 })[t.left]
  if h > 0 then d.fill(42, 116 - h, 16, h, 2) end
end
local function cup(gg, x, y, s, steam, full)
  local d = U.pen(gg, x, y, s)
  d.disc(152, 92, 24, 5); d.white({ 24, 60, 150, 60, 146, 96, 134, 122, 116, 136, 58, 136, 40, 122, 28, 96 }, 4)
  if full then d.line({ 30, 74, 48, 70, 66, 75, 86, 70, 106, 75, 126, 70, 144, 74 }, 3) end
  d.white({ 8, 142, 168, 142, 150, 154, 26, 154 }, 3)
  for i = 0, (steam or 0) - 1 do local a = 58 + i * 28; d.line({ a, 48, a + 7, 38, a - 3, 26, a + 5, 14, a, 4 }, 3) end
end
local function small_cup(gg, x, y, on)
  local p = { x + 3, y + 8, x + 31, y + 8, x + 28, y + 24, x + 22, y + 30, x + 12, y + 30, x + 6, y + 24 }
  gg:circle(x + 33, y + 16, 6, { line_width = 3 })
  if on then gg:polygon(p, { fill = true }) else gg:polygon(p, { fill = true, color = 0 }); p[#p + 1] = p[1]; p[#p + 1] = p[2]; gg:polyline(p, { line_width = 2 }) end
end

------------------------------------------------------------------ the timer

local shown = nil
local function tick(on, s) pcall(function() ctx:set_tick(on and 5000 or 0) end); pcall(function() ctx.device:keep_awake(on and (s + 90) * 1000 or 0) end) end
local function set_pot(p) pot, shown = p, nil; if p then U.save('steep.txt', { { p.id, p.ends, p.secs } }); tick(true, math.max(0, p.ends - secs())) else U.remove('steep.txt'); tick(false) end end
-- whole minutes, then half ones, then tens of seconds, always rounded up
local function coarse(s)
  if s <= 0 then return 'Ready' elseif s <= 50 then return (s + 9) // 10 * 10 .. ' seconds' elseif s <= 60 then return '1 minute' end
  local half = (s + 29) // 30
  return (half % 2 == 0 and tostring(half // 2) or half // 2 .. ' 1/2') .. ' minutes'
end
local function start(t) set_pot({ id = t.id, ends = secs() + t.half * 30, secs = t.half * 30 }) end

------------------------------------------------------------------ choosing

local function choices() local o = {}; for _, t in ipairs(teas) do if t.left > 0 and (want_caf == nil or t.caf == want_caf) then o[#o + 1] = t end end return o end
local function choose()
  local o, bag = choices(), {}
  for _, t in ipairs(o) do if t ~= pick or #o == 1 then for _ = 1, t.cups == 0 and 3 or t.cups do bag[#bag + 1] = t end end end   -- the ones you like come up more often
  pick = #bag > 0 and bag[math.random(#bag)] or nil
end
local function part() local h = hour(); return h < 5 and 'It is the middle of the night' or h < 11 and 'Good morning' or h < 14 and 'Around midday' or h < 17 and 'An afternoon cup' or h < 21 and 'Good evening' or 'Late in the evening' end

------------------------------------------------------------------ screens

local S = {}
local function open(t) tea = t; U.go('tea') end
local function new_tea()
  local m = {}
  for i, k in ipairs(KINDS) do m[i] = { k[1], function()
    U.ask('What is it called?', '', function(s)
      local id = 0
      for _, t in ipairs(teas) do id = math.max(id, t.id) end
      local t = { id = id + 1, kind = i, name = s ~= '' and s or k[1] .. ' tea', left = 3, cups = 0, notes = {}, caf = k[4], half = k[3], temp = k[2], own = '' }
      teas[#teas + 1] = t; save(); open(t)
    end, 40)
  end } end
  U.menu('What kind of tea?', m)
end
function S.home(gg)
  U.head(gg, 'Tea Cupboard', #teas == 0 and 'Every tin in its place' or U.n(#teas, 'tea') .. ' on the shelf')
  if pot and by_id(pot.id) then U.btn(gg, 268, 8, 200, 48, coarse(pot.ends - secs()), function() tea = by_id(pot.id); U.go('steep') end, { on = true }) end
  if #teas == 0 then
    for i = 0, 2 do tin(gg, 56 + i * 130, 116, 1, { kind = i * 3 + 1, left = 3 - i }) end
    gg:rect(14, 247, W - 28, 12, { line_width = 3, radius = 2 }); gg:line(50, 259, 50, 284, { line_width = 4 }); gg:line(W - 50, 259, W - 50, 284, { line_width = 4 })
    cup(gg, 150, 300, 1, 3, true)
    U.para(gg, 36, 486, W - 72, 'Put your teas on the shelf: what they taste of, how long they steep, and which ones are running low.', 'medium')
  end
  local a, b = U.pager(gg, 'home', #teas, 9, 622)
  for r = 0, 2 do if a + r * 3 <= b then
    local y = 76 + r * 182
    gg:rect(8, y + 118, W - 16, 9, { line_width = 2, radius = 2 })
    for c = 0, 2 do
      local t = teas[a + r * 3 + c]
      if t and a + r * 3 + c <= b then
        local x = 12 + c * 154
        tin(gg, x + 30, y, 0.9, t); U.center(gg, x, 148, y + 132, U.fit(t.name, 144))
        U.hit(x, y, 148, 164, function() open(t) end)
      end
    end
  end end
  U.btn(gg, 12, 672, W - 24, 54, 'What shall I have?', function() want_caf = nil; if hour() >= 16 or hour() < 5 then want_caf = false end; choose(); U.go('pick') end, { off = #teas == 0 })
  local low = #extra
  for _, t in ipairs(teas) do if t.left <= 1 then low = low + 1 end end
  U.bar(gg, { { '+ Tea', new_tea, { on = true } }, { low > 0 and 'To buy, ' .. low or 'To buy', function() U.go('buy') end } })
end
function S.tea(gg)
  local t = tea
  U.head(gg, t.name, KINDS[t.kind][1] .. (t.caf and ', with caffeine' or ', no caffeine or very little'))
  tin(gg, 20, 82, 1.5, t)
  U.text(gg, 196, 86, 'How much is left?')
  for i = 0, 3 do U.btn(gg, 196 + (i % 2) * 138, 112 + (i // 2) * 54, 132, 48, LEFT[3 - i], function() t.left = 3 - i; save() end, { on = t.left == 3 - i, font = 'small' }) end
  U.text(gg, 196, 228, 'How much do you like it?')
  for i = 1, 5 do small_cup(gg, 198 + (i - 1) * 54, 252, i <= t.cups); U.hit(192 + (i - 1) * 54, 246, 54, 48, function() t.cups = t.cups == i and i - 1 or i; save() end) end
  gg:rect(12, 306, W - 24, 132, { line_width = 2, radius = 10 }); U.text(gg, 26, 316, 'Tastes of')
  local words = table.concat(t.notes, ', ')
  U.para(gg, 26, 344, W - 52, words ~= '' and words or 'Tap to choose some words', words ~= '' and 'medium' or 'small', 3)
  U.hit(12, 306, W - 24, 132, function() U.go('notes') end)
  gg:rect(12, 448, W - 24, 92, { line_width = 2, radius = 10 }); U.text(gg, 26, 458, 'A line of your own')
  U.para(gg, 26, 484, W - 52, t.own ~= '' and t.own or 'Tap to write: who gave it, or what goes with it', 'small', 2)
  U.hit(12, 448, W - 24, 92, function() U.ask('A line of your own', t.own, function(s) t.own = s; save() end, 100) end)
  U.btn(gg, 12, 552, W - 24, 52, 'Caffeine: ' .. (t.caf and 'yes' or 'none or little'), function() t.caf = not t.caf; save() end)
  U.btn(gg, 12, 622, W - 24, 72, 'Steep it: ' .. t.temp .. ' C, ' .. mins(t.half), function() U.go('steep') end)
  U.bar(gg, { { 'Back', U.back }, { 'Rename', function() U.ask('What is it called?', t.name, function(s) if s ~= '' then t.name = s; save() end end, 40) end }, { 'Take off', function() U.sure('Take ' .. t.name .. ' off the shelf?', 'Its notes go too.', 'Take it off', function()
    if pot and pot.id == t.id then set_pot(nil) end; for i, o in ipairs(teas) do if o == t then table.remove(teas, i) break end end; save(); U.home() end) end } })
end
function S.notes(gg)
  local t = tea
  U.head(gg, 'What does it taste of?', t.name)
  local has, all = {}, {}
  for i, n in ipairs(t.notes) do has[n] = i end
  local known = {}
  for i, n in ipairs(TASTE) do known[n] = true; all[i] = n end
  for _, n in ipairs(t.notes) do if not known[n] then all[#all + 1] = n end end
  for i, n in ipairs(all) do
    local x, y = 12 + ((i - 1) % 4) * 116, 84 + ((i - 1) // 4) * 58
    if i <= 40 then U.btn(gg, x, y, 108, 50, U.fit(n, 96), function() if has[n] then table.remove(t.notes, has[n]) else t.notes[#t.notes + 1] = n end; save() end, { on = has[n] ~= nil, font = 'small' }) end
  end
  U.bar(gg, { { 'Done', U.back }, { '+ My own word', function() U.ask('Your word', '', function(s) s = s:gsub(';', ','); if s ~= '' and not has[s] and #all < 40 then t.notes[#t.notes + 1] = s; save() end end, 20) end } })
end
function S.steep(gg)
  local t = tea
  U.head(gg, t.name, KINDS[t.kind][1])
  if pot and pot.id == t.id then
    local s = pot.ends - secs()
    local ready = s <= 0
    cup(gg, 80, 100, 1.8, ready and 3 or math.max(1, 3 - (s * 3 - 1) // pot.secs), true)
    shown = coarse(s)
    U.center(gg, 0, W, 430, shown, 'large'); U.center(gg, 0, W, 472, ready and 'Take the leaves out and enjoy it.' or 'to go, about')
    if not ready then
      local n = pot.secs // 30                             -- one mark for each half minute
      local w = math.min(28, 440 // n)
      for i = 1, n do local x = (W - n * w) // 2 + (i - 1) * w; gg:rect(x, 512, w - 4, 16, { line_width = 2, radius = 2 }); if (pot.secs - s) // 30 >= i then gg:rect(x, 512, w - 4, 16, { fill = true, radius = 2 }) end end
      U.para(gg, 40, 560, W - 80, 'Leave this screen open. It stays awake until your tea is ready, but it makes no sound.')
      U.btn(gg, 80, 650, W - 160, 54, 'Half a minute more', function() pot.secs = pot.secs + 30; pot.ends = pot.ends + 30; set_pot(pot) end)
    else
      U.center(gg, 0, W, 540, 'How was the time?', 'medium')
      for i, q in ipairs({ { 'Too weak', 1 }, { 'Just right', 0 }, { 'Too strong', -1 } }) do U.btn(gg, 12 + (i - 1) * 154, 576, 148, 54, q[1], function() t.half = math.max(1, math.min(30, t.half + q[2])); save(); set_pot(nil); U.back(); if q[2] ~= 0 then U.say('Next time: ' .. mins(t.half), t.name .. ' will remember it.') end end, { font = 'small' }) end
    end
    U.bar(gg, { { ready and 'Done' or 'Stop', function() set_pot(nil); U.back() end, { on = ready } } })
    return
  end
  cup(gg, 125, 76, 1.3, 0, false)
  U.text(gg, 20, 330, 'Water', 'medium')
  U.btn(gg, 12, 362, 72, 58, '-', function() t.temp = math.max(20, t.temp - (t.temp > 100 and 5 or t.temp % 5 > 0 and t.temp % 5 or 5)); save() end, { off = t.temp <= 20 }); U.btn(gg, W - 84, 362, 72, 58, '+', function() t.temp = math.min(100, t.temp + 5 - t.temp % 5); save() end, { off = t.temp >= 100 })
  U.center(gg, 84, W - 168, 376, heat(t.temp), 'large')
  U.text(gg, 20, 440, 'Time', 'medium')
  U.btn(gg, 12, 472, 72, 58, '-', function() t.half = t.half - 1; save() end, { off = t.half <= 1 }); U.btn(gg, W - 84, 472, 72, 58, '+', function() t.half = t.half + 1; save() end, { off = t.half >= 30 })
  U.center(gg, 84, W - 168, 486, mins(t.half), 'large')
  U.para(gg, 20, 552, W - 40, 'These begin as general starting points for ' .. KINDS[t.kind][1]:lower() .. ' tea. The packet knows best, and your own taste after that. What you set here is kept.')
  U.btn(gg, 120, 646, 240, 56, 'Start', function()
    if pot and by_id(pot.id) and pot.ends > secs() then U.sure('Another tea is steeping', by_id(pot.id).name .. ' is still in the pot.', 'Start this one', function() start(t) end) else start(t) end
  end, { on = true })
  U.bar(gg, { { 'Back', U.back } })
end
function S.pick(gg)
  U.head(gg, part(), 'What shall I have?')
  for i, o in ipairs({ { 'Anything', nil }, { 'Caffeine', true }, { 'Without', false } }) do U.btn(gg, 12 + (i - 1) * 154, 84, 148, 50, o[1], function() want_caf = o[2]; choose() end, { on = want_caf == o[2] }) end
  if pick then
    local t = pick
    tin(gg, 150, 170, 1.8, t)
    U.center(gg, 0, W, 424, U.fit(t.name, W - 40, 'large'), 'large')
    U.center(gg, 0, W, 466, KINDS[t.kind][1] .. ', ' .. t.temp .. ' C, ' .. mins(t.half))
    if #t.notes > 0 then U.center(gg, 0, W, 494, U.fit(table.concat(t.notes, ', '), W - 40)) end
    if t.cups > 0 then for i = 1, 5 do small_cup(gg, 115 + (i - 1) * 52, 526, i <= t.cups) end end
    U.btn(gg, 12, 596, W - 24, 60, 'Make this one', function() tea = t; U.go('steep') end)
    U.btn(gg, 12, 666, W - 24, 54, 'Something else', choose, { off = #choices() < 2 })
  else
    cup(gg, 125, 220, 1.3, 0, false)
    U.para(gg, 40, 470, W - 80, want_caf == false and 'There is nothing without caffeine in the cupboard just now.' or want_caf and 'There is nothing with caffeine in the cupboard just now.' or 'All the tins are empty. Time to go shopping.', 'medium')
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.buy(gg)
  local o = {}
  for _, t in ipairs(teas) do if t.left <= 1 then o[#o + 1] = { t.name, LEFT[t.left] == 'Out' and 'the tin is empty' or 'running low', t } end end
  for i, x in ipairs(extra) do o[#o + 1] = { x, 'your own note', nil, i } end
  U.head(gg, 'To buy', #o == 0 and 'Nothing just now' or 'Tap one when you have it')
  if #o == 0 then cup(gg, 125, 170, 1.3, 3, true); U.para(gg, 50, 420, W - 100, 'The cupboard is well stocked. Teas come here by themselves when you mark them low or out.', 'medium') end
  local a, b = U.pager(gg, 'buy', #o, 8, 676)
  for i = a, b do
    local q, y = o[i], 78 + (i - a) * 73
    gg:rect(20, y + 14, 30, 30, { line_width = 2, radius = 4 })
    U.text(gg, 68, y + 8, U.fit(q[1], W - 90, 'medium'), 'medium'); U.text(gg, 68, y + 37, q[2]); gg:line(14, y + 68, W - 14, y + 68)
    U.hit(0, y, W, 68, function() if q[3] then q[3].left = 3; save(); U.say('Welcome back, ' .. q[1], 'The tin is full again.') else table.remove(extra, q[4]); save_list() end end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ Something else', function() U.ask('What else?', '', function(s) if s ~= '' then extra[#extra + 1] = s; save_list() end end, 60) end } })
end
local function resume() if pot then tick(true, math.max(0, pot.ends - secs())) end; shown = nil end
U.run(S, {
  load = function()
    math.randomseed((kit.now_ms() or 1) % 100000 + U.today())
    teas, extra, pot, tea = {}, {}, nil, nil
    for _, f in ipairs(U.rows('teas.txt')) do
      local k = KINDS[tonumber(f[2]) or 9] and tonumber(f[2]) or 9
      local t = { id = tonumber(f[1]) or 0, kind = k, name = f[3] or '', left = math.max(0, math.min(3, tonumber(f[4]) or 3)), cups = tonumber(f[5]) or 0, notes = {}, caf = f[7] == '1', half = tonumber(f[8]) or KINDS[k][3], temp = tonumber(f[9]) or KINDS[k][2], own = f[10] or '' }
      for n in (f[6] or ''):gmatch('[^;]+') do t.notes[#t.notes + 1] = n end
      teas[#teas + 1] = t
    end
    for _, f in ipairs(U.rows('list.txt')) do extra[#extra + 1] = f[1] end
    local p = U.rows('steep.txt')[1]
    if p then                                              -- closed while a pot was on: go on with it, unless it is long over
      p = { id = tonumber(p[1]), ends = tonumber(p[2]) or 0, secs = math.max(30, tonumber(p[3]) or 30) }
      if by_id(p.id) and secs() < p.ends + 900 and p.ends - secs() <= p.secs then pot = p; resume(); tea = by_id(p.id); U.go('steep') else U.remove('steep.txt') end
    end
  end,
  resume = resume,
  leave = function() tick(false) end,
  tick = function()
    if not pot then return end
    local s = pot.ends - secs()
    if coarse(s) ~= shown then shown = coarse(s); U.refresh() end          -- only when the words change
    if s <= 0 then pcall(function() ctx:set_tick(0) end) end
  end,
})
if rawget(_G, '__TEST') then local a = __TEST.api; a.teas = function() return teas end; a.pot = function() return pot end; a.coarse = coarse end
