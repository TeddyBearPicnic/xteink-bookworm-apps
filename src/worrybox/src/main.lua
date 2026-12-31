-- Worry Box (MIT): at night a worry is written down and the lid closes until morning. Then each one is
-- taken out: kept one more night, turned into one small step, or let go. worries.txt holds everything.
-- The page for a night that is too much can be reached from every screen, also while writing.
local U = require('ui')
local W, H = kit.W, kit.H
local worries, gone, hour = {}, {}, 7   -- { id, text, day, state = 'in' | 'plan', from (the day it may be taken out), step, done }; gone: days
local sel, writing = nil, false
local HELP = 'If it is too much tonight'

local function save()
  local r = { { 'H', hour } }
  for _, w in ipairs(worries) do r[#r + 1] = { 'W', w.id, w.text, w.day, w.state, w.from, w.step or '', w.done and 1 or 0 } end
  for _, d in ipairs(gone) do r[#r + 1] = { 'G', d } end
  U.save('worries.txt', r)
end
local function clock() return tonumber(U.now().hour) or 12 end
local function morning() return clock() >= hour and U.today() + 1 or U.today() end       -- the day the lid opens next
local function ready(w) return w.state == 'in' and (w.from < U.today() or w.from == U.today() and clock() >= hour) end
local function count()
  local r, n, p = 0, 0, 0
  for _, w in ipairs(worries) do if w.state == 'plan' then p = p + 1 elseif ready(w) then r = r + 1 else n = n + 1 end end
  return r, n, p
end
local function drop(w) for i, q in ipairs(worries) do if q == w then table.remove(worries, i) break end end save() end
local function at(h) return (h + 11) % 12 + 1 .. (h < 12 and ' am' or ' pm') end

------------------------------------------------------------------ drawings

local function smooth(p, open)
  local n, o = #p // 2, {}
  local function q(i, k) if open then i = math.max(0, math.min(n - 1, i)) end return p[(i % n) * 2 + k] end
  for i = 0, open and n - 2 or n - 1 do
    for s = 0, 3 do
      local t = s / 4
      for k = 1, 2 do
        local a, b, c, d = q(i - 1, k), q(i, k), q(i + 1, k), q(i + 2, k)
        o[#o + 1] = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
      end
    end
  end
  if open then o[#o + 1] = p[#p - 1]; o[#o + 1] = p[#p] end
  return o
end
local function star(d, x, y, r) d.line({ x - r, y, x + r, y }, 2); d.line({ x, y - r, x, y + r }, 2) end
local function moon(d, x, y) d.white(smooth({ x + 14, y - 26, x - 8, y - 24, x - 24, y - 6, x - 22, y + 16, x - 4, y + 28, x + 16, y + 24, x + 2, y + 14, x - 4, y, x + 2, y - 14 }), 3) end
local function sun(d, x, y)
  d.disc(x, y, 24, 3)
  for i = 0, 11 do local t = i * math.pi / 6; d.line({ x + math.cos(t) * 32, y + math.sin(t) * 32, x + math.cos(t) * 42, y + math.sin(t) * 42 }, 3) end
end
local function cat(d, x, y, awake)
  if awake then
    d.line(smooth({ x + 34, y - 6, x + 58, y - 12, x + 60, y - 34, x + 48, y - 42 }, true), 7)
    d.white(smooth({ x - 26, y, x - 28, y - 30, x - 14, y - 54, x + 14, y - 54, x + 34, y - 26, x + 40, y }), 3)
    d.white({ x - 34, y - 62, x - 34, y - 94, x - 20, y - 82, x + 2, y - 82, x + 16, y - 94, x + 16, y - 62, x + 6, y - 48, x - 24, y - 48 }, 3)
    d.dot(x - 20, y - 66, 3); d.dot(x + 2, y - 66, 3); d.poly({ x - 12, y - 60, x - 6, y - 60, x - 9, y - 56 })
    d.line({ x - 12, y - 2, x - 12, y - 24 }, 2); d.line({ x + 6, y - 2, x + 6, y - 24 }, 2)
    return
  end
  d.white(smooth({ x - 52, y, x - 56, y - 20, x - 34, y - 40, x + 4, y - 46, x + 42, y - 34, x + 58, y - 12, x + 50, y }), 3)
  d.line(smooth({ x + 52, y - 4, x + 20, y - 2, x - 8, y - 6, x - 16, y - 12 }, true), 5)
  d.white({ x - 62, y - 14, x - 60, y - 46, x - 46, y - 34, x - 30, y - 34, x - 18, y - 46, x - 16, y - 14, x - 26, y - 3, x - 52, y - 3 }, 3)
  d.line({ x - 54, y - 20, x - 49, y - 17, x - 44, y - 20 }, 2); d.line({ x - 34, y - 20, x - 29, y - 17, x - 24, y - 20 }, 2); d.poly({ x - 42, y - 13, x - 36, y - 13, x - 39, y - 10 })
  for i = 0, 2 do d.line({ x + 8 + i * 13, y - 42 + i * 4, x + 10 + i * 13, y - 32 + i * 4 }, 2) end
end
-- the box, 300 wide; its feet stand on y = 0; n: papers to be seen when it is open
local function box(d, open, n)
  if open then
    d.white({ -138, -150, -126, -232, 126, -232, 138, -150 }, 4); d.white({ -122, -152, -112, -220, 112, -220, 122, -152 }, 2)
    for i = 1, 13 do d.line({ -122 + i * 17, -154, -114 + i * 16, -218 }, 1) end
    d.fill(-140, -158, 280, 12)
    for i = 1, math.min(n, 5) do
      local x = -122 + i * 38 + (i % 2) * 6
      local k = i % 2 == 0 and 7 or -8
      d.white({ x, -140, x + k, -206 + i % 3 * 8, x + k + 44, -210 + i % 3 * 8, x + 46, -140 }, 3)
      for j = 0, 2 do d.line({ x + k + 9, -194 + i % 3 * 8 + j * 12, x + k + 36, -196 + i % 3 * 8 + j * 12 }, 2) end
    end
  else
    d.white({ -150, -148, -150, -168, -138, -196, -112, -210, 112, -210, 138, -196, 150, -168, 150, -148 }, 4)
    d.line({ -148, -174, 148, -174 }, 2); d.line({ -138, -194, 138, -194 }, 2)
    for _, x in ipairs({ -112, 88 }) do d.box(x, -209, 24, 60, 3); d.dot(x + 12, -198, 3); d.dot(x + 12, -162, 3) end
  end
  d.box(-150, -148, 300, 140, 4, 4)
  d.line({ -148, -102, 148, -102 }, 2); d.line({ -148, -55, 148, -55 }, 2)
  for _, q in ipairs({ { -96, -86, 40 }, { 20, -88, 52 }, { -60, -40, 60 }, { 60, -28, 30 }, { -70, -122, 30 }, { 52, -126, 26 }, { -128, -30, 24 } }) do d.line({ q[1], q[2], q[1] + q[3] / 2, q[2] + 3, q[1] + q[3], q[2] }, 1) end
  for _, x in ipairs({ -112, 88 }) do d.box(x, -148, 24, 140, 3); for _, y in ipairs({ -134, -78, -22 }) do d.dot(x + 12, y, 3) end end
  d.box(-140, -8, 34, 10, 3); d.box(106, -8, 34, 10, 3)
  if open then d.box(-17, -146, 34, 40, 3, 4) else d.box(-20, -160, 40, 54, 3, 5) end
  d.dot(0, -128, 5); d.poly({ -3, -127, 3, -127, 5, -113, -5, -113 })
end
local function ground(d, x) d.line({ x - 200, 2, x + 200, 2 }, 2); d.line({ x - 170, 10, x - 60, 10 }, 1); d.line({ x + 20, 10, x + 160, 10 }, 1) end

------------------------------------------------------------------ screens

local S = {}
local function help(gg) U.btn(gg, 70, 682, W - 140, 46, HELP, function() U.go('help') end, { font = 'small' }) end
local function write()
  writing = true
  U.write('Write it down', '', function(t)
    t = t:gsub('^%s+', ''):gsub('%s+$', '')
    if t == '' then return end
    local id = 0
    for _, w in ipairs(worries) do id = math.max(id, w.id) end
    worries[#worries + 1] = { id = id + 1, text = t, day = U.today(), state = 'in', from = morning() }
    save(); U.home(); U.go('closed')
  end, 500)
end
function S.home(gg)
  writing = false
  local r, n, p = count()
  local day = clock() >= hour and clock() < 19
  if day and clock() >= 12 and r > 0 then U.head(gg, 'Worry Box', 'Good day') else U.head(gg, 'Worry Box', r > 0 and (day and 'Good morning' or 'Take your time') or 'It can wait in here until morning') end
  U.btn(gg, W - 152, 12, 140, 46, 'Opens ' .. at(hour), function() U.go('hour') end, { font = 'small' })
  local d = U.pen(gg, 240, 396, 1)
  ground(d, 0)
  if r > 0 then if day then sun(d, -168, -262) else moon(d, -168, -262) end; box(d, true, r); cat(d, 164, 0, true)
  else moon(d, -164, -262); star(d, 60, -290, 6); star(d, 150, -262, 8); star(d, -80, -284, 5); star(d, 186, -200, 5); star(d, -196, -190, 5); box(d); cat(d, 24, -210) end
  local a, b = 'The box is empty.', 'Is something going round in your head? Write it down and leave it here for the night.'
  if r > 0 then a, b = 'The lid is open.', (r == 1 and 'One worry is' or r .. ' worries are') .. ' ready, whenever you are. One at a time.'
  elseif n > 0 then a, b = (n == 1 and 'One worry is' or n .. ' worries are') .. ' in the box.', 'The lid is closed until ' .. at(hour) .. '. Nothing needs an answer before then.' end
  U.center(gg, 0, W, 424, a, 'large')
  local rows = kit.wrap(b, 'medium', W - 80)
  for i, l in ipairs(rows) do U.center(gg, 0, W, 464 + (i - 1) * 29, l, 'medium') end
  if r > 0 then U.btn(gg, 40, 544, W - 80, 60, r == 1 and 'Take it out' or 'Take one out', function() U.go('take') end, { on = true })
    U.btn(gg, 40, 614, W - 80, 56, 'Write a worry', write)
  else
    U.btn(gg, 40, 544, W - 80, 60, 'Write a worry', write, { on = true })
    if n > 0 then U.btn(gg, 40, 614, W - 80, 56, 'Open the lid early', function()
      U.sure('Open it now?', 'It is your box. You can open it whenever you need to.', 'Open it', function()
        for _, w in ipairs(worries) do if w.state == 'in' then w.from = 0 end end
        save(); U.go('take')
      end)
    end) end
  end
  help(gg)
  U.bar(gg, { { p > 0 and 'Plans, ' .. p or 'Plans', function() U.page.plans = 1; U.go('plans') end }, { 'Look back', function() U.go('look') end } })
end
function S.closed(gg)
  writing = false
  local d = U.pen(gg, 240, 470, 1.25)
  ground(d, 0); moon(d, -128, -286); star(d, 40, -330, 7); star(d, 130, -290, 8); star(d, -40, -300, 5); star(d, 168, -230, 5); box(d); cat(d, 24, -210)
  U.center(gg, 0, W, 520, 'It is in the box.', 'large')
  U.center(gg, 0, W, 564, 'The lid stays closed until ' .. at(hour) .. '.', 'medium')
  U.center(gg, 0, W, 594, 'You have done enough for today.', 'medium')
  help(gg)
  U.bar(gg, { { 'One more', write }, { 'Good night', U.back, { on = true } } })
end
function S.take(gg)
  local w, n = nil, 0
  for _, q in ipairs(worries) do if ready(q) then w = w or q; n = n + 1 end end
  if not w then
    U.head(gg, 'That is all of them')
    local d = U.pen(gg, 240, 420, 1); ground(d, 0); sun(d, -168, -262); box(d, true, 0); cat(d, 164, 0, true)
    U.para(gg, 40, 460, W - 80, 'You looked at each one. The box is ready for whenever you need it again.', 'medium')
    help(gg); U.bar(gg, { { 'Close', U.home, { on = true } } })
    return
  end
  U.text(gg, 16, 14, n == 1 and 'One to look at' or n .. ' to look at', 'medium'); U.right(gg, W - 16, 18, 'written ' .. U.ago(U.today() - w.day))
  gg:polyline({ W - 60, 54, 24, 54, 24, 478, W - 24, 478, W - 24, 90, W - 60, 54, W - 60, 90, W - 24, 90 }, { line_width = 3 })
  local rows = kit.wrap(w.text, 'medium', W - 128)
  local a, b = U.pager(gg, 'paper' .. w.id, #rows, 12)
  for i = a, b do U.text(gg, 46, 78 + (i - a) * 29, rows[i], 'medium') end
  if #rows > 12 then
    U.btn(gg, 40, 430, 90, 44, '<', function() U.page['paper' .. w.id] = math.max(1, U.page['paper' .. w.id] - 1) end); U.btn(gg, W - 130, 430, 90, 44, '>', function() U.page['paper' .. w.id] = U.page['paper' .. w.id] + 1 end)
    U.center(gg, 0, W, 442, U.page['paper' .. w.id] .. ' / ' .. (#rows + 11) // 12)
  end
  U.btn(gg, 24, 492, W - 48, 56, 'Make a plan', function()
    U.ask('One small next step', '', function(s) if s ~= '' then w.state, w.step, w.day = 'plan', s, U.today(); save() end end, 120)
  end)
  U.btn(gg, 24, 554, W - 48, 56, 'Keep it one more night', function() w.from = morning(); save() end)
  U.btn(gg, 24, 616, W - 48, 56, 'Let it go', function()
    U.sure('Let it go?', 'The paper is torn up and the words are gone. The box only remembers that you let one go.', 'Let it go', function() gone[#gone + 1] = U.today(); drop(w) end)
  end)
  help(gg)
  U.bar(gg, { { 'Not now', U.back } })
end
function S.plans(gg)
  local l = {}
  for _, w in ipairs(worries) do if w.state == 'plan' then l[#l + 1] = w end end
  table.sort(l, function(a, b) if a.done ~= b.done then return b.done and true or false end; return a.id > b.id end)
  U.head(gg, 'Small steps', #l == 0 and 'One is enough' or 'Tick one when it is done')
  if #l == 0 then
    local d = U.pen(gg, 120, 120, 3)
    d.box(14, 4, 54, 66, 1, 3); for i = 0, 2 do d.box(21, 14 + i * 17, 9, 9, 1, 1); d.line({ 36, 19 + i * 17, 60, 19 + i * 17 }, 1) end; d.line({ 22, 18, 25, 22, 32, 11 }, 1.5)
    U.para(gg, 40, 380, W - 80, 'In the morning a worry can turn into one small thing to do: a call, a question, a list. Those are kept here.', 'medium')
  end
  local a, b = U.pager(gg, 'plans', #l, 5, 632)
  for i = a, b do
    local w, y = l[i], 78 + (i - a) * 110
    gg:rect(16, y + 8, 48, 48, { line_width = 3, radius = 8 })
    if w.done then gg:polyline({ 26, y + 32, 37, y + 45, 56, y + 18 }, { line_width = 6 }) end
    U.hit(4, y, 76, 100, function() w.done = not w.done; save() end)
    U.para(gg, 80, y + 4, W - 100, w.step, 'medium', 2); U.text(gg, 80, y + 66, U.fit(w.text:gsub('\n', ' '), W - 104))
    gg:line(16, y + 98, W - 16, y + 98)
    U.hit(80, y, W - 80, 100, function() sel = w; U.go('plan') end)
  end
  help(gg)
  U.bar(gg, { { 'Back', U.back } })
end
function S.plan(gg)
  local w = sel
  U.head(gg, 'The step')
  local y = U.para(gg, 24, 64, W - 48, w.step, 'large', 5)
  U.text(gg, 24, y + 20, 'It came from this, ' .. U.date(w.day, true) .. ':')
  U.para(gg, 24, y + 50, W - 48, w.text, 'medium', (520 - y) // 29)
  U.btn(gg, 24, 612, W - 48, 58, w.done and 'Not done after all' or 'It is done', function() w.done = not w.done; save() end, { on = false })
  help(gg)
  U.bar(gg, { { 'Back', U.back }, { 'Reword', function() U.ask('One small next step', w.step, function(s) if s ~= '' then w.step = s; save() end end, 120) end }, { 'Remove', function() U.sure('Remove this step?', 'The worry it came from goes too. This cannot be undone.', 'Remove', function() drop(w); U.back() end) end } })
end
local function bird(gg, x, y, s, k) U.pen(gg, x, y, s).line(k and { 0, 6, 12, 0, 22, 10, 33, 1, 44, 8 } or { 0, 0, 12, 2, 22, 12, 32, 2, 44, 0 }, 3) end
function S.look(gg)
  local n = #gone
  U.head(gg, 'Looking back', n == 0 and 'Nothing let go yet, and that is fine' or 'Each bird is a worry you let go')
  local d = U.pen(gg, 240, 440, 1)
  d.line(smooth({ -240, 0, -170, -34, -90, -12, -10, -52, 80, -18, 160, -44, 240, -6 }, true), 3); d.line(smooth({ -240, 26, -120, 6, 0, 24, 120, 4, 240, 24 }, true), 2)
  d.line({ 150, -40, 150, -86 }, 4); d.disc(150, -104, 24, 3)
  for i = 1, math.max(1, math.min(n, 40)) do
    if n > 0 then bird(gg, 26 + (i * 97 + i * i * 13) % 390, 96 + ((i * 7) % 11) * 22, 0.6 + (i % 4) * 0.16, i % 2 == 0) end
  end
  local a = n == 0 and 'When a worry has nothing left to tell you, you can let it go here.' or (n == 1 and 'One worry let go, ' or n .. ' worries let go, the last one ') .. U.ago(U.today() - gone[n]) .. '.'
  local y = U.para(gg, 40, 490, W - 80, a, 'medium')
  if n > 0 then U.para(gg, 40, y + 10, W - 80, 'Some weeks there are many and some weeks none. Neither is better.', 'medium') end
  help(gg)
  U.bar(gg, { { 'Back', U.back } })
end
function S.hour(gg)
  U.head(gg, 'When is it morning?', 'The lid opens at this time')
  sun(U.pen(gg, 240, 176, 1.5), 0, 0)
  for i = 0, 8 do local h = 4 + i; U.btn(gg, 24 + (i % 3) * 148, 300 + (i // 3) * 84, 136, 56, at(h), function() hour = h; save(); U.back() end, { on = h == hour }) end
  help(gg)
  U.bar(gg, { { 'Back', U.back } })
end
function S.help(gg)
  writing = false
  U.head(gg, HELP)
  local d = U.pen(gg, 240, 226, 1)                                  -- a lit window in the dark, and two cups on the sill
  d.box(-70, -140, 140, 130, 4, 3); d.line({ 0, -140, 0, -10 }, 3); d.line({ -70, -78, 70, -78 }, 3); d.box(-90, -10, 180, 12, 3)
  for i = 0, 6 do local t = math.pi + i * math.pi / 6; d.line({ math.cos(t) * 104, -76 + math.sin(t) * 84, math.cos(t) * 122, -76 + math.sin(t) * 100 }, 2) end
  for _, x in ipairs({ -46, 16 }) do d.white({ x, -36, x + 26, -36, x + 23, -11, x + 3, -11 }, 3); d.line({ x + 25, -31, x + 33, -29, x + 31, -20, x + 24, -18 }, 2); d.line({ x + 9, -42, x + 12, -48, x + 8, -54 }, 2); d.line({ x + 18, -42, x + 21, -48, x + 17, -54 }, 2) end
  local y = U.para(gg, 24, 250, W - 48, 'You do not have to carry it alone.', 'large') + 12
  y = U.para(gg, 24, y, W - 48, 'Tell someone you trust, now, even if it is late. You could say:', 'medium') + 4
  y = U.para(gg, 48, y, W - 80, '"I am having a hard night. Can you stay with me for a while?"', 'medium') + 18
  gg:rect(12, y, W - 24, 182, { line_width = 4, radius = 12 })
  U.para(gg, 30, y + 16, W - 60, 'If you might be in danger, or might hurt yourself, contact your local crisis line or emergency number now.', 'medium')
  U.para(gg, 30, y + 112, W - 60, 'You do not need to be sure that it is serious enough.', 'medium')
  U.bar(gg, { { 'Back', U.back } })
end
U.run(S, { load = function()
  worries, gone, hour = {}, {}, 7
  for _, f in ipairs(U.rows('worries.txt')) do
    if f[1] == 'H' then hour = tonumber(f[2]) or 7
    elseif f[1] == 'G' then gone[#gone + 1] = tonumber(f[2]) or 0
    elseif f[1] == 'W' and tonumber(f[2]) then worries[#worries + 1] = { id = tonumber(f[2]), text = f[3], day = tonumber(f[4]) or 0, state = f[5], from = tonumber(f[6]) or 0, step = f[7] ~= '' and f[7] or nil, done = f[8] == '1' } end
  end
end })
-- while writing, the shared editor has the screen: the button is added to it, and pressing it keeps the words first
local BX, BY, BW, BH = 208, 60, 260, 44
do
  local draw, input = on_draw, on_input
  function on_draw(c, gg)
    draw(c, gg)
    if gg and writing and not kit.modal() then
      gg:rect(BX, BY, BW, BH, { line_width = 2, radius = 10 }); U.center(gg, BX, BW, BY + 12, HELP)
    end
  end
  function on_input(c, ev)
    if writing and type(ev) == 'table' and ev.type == 'pointer' then
      local x, y = ev.x or 0, ev.y or 0
      if x >= BX and x < BX + BW and y >= BY and y < BY + BH then
        if ev.phase == 'up' then
          input(c, { type = 'pointer', phase = 'up', gesture = 'tap', x = W - 60, y = 34 })       -- Save
          writing = false; U.go('help'); kit.refresh()
        end
        return true
      end
    end
    return input(c, ev)
  end
end
if rawget(_G, '__TEST') then __TEST.api.worries = function() return worries end; __TEST.api.gone = function() return gone end end
