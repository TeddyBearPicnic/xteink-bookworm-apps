-- Sketch Prompts (MIT): something to draw, a pose made up on the spot, a timer, and a page of the days you drew.
local U = require('ui')
local W, H = kit.W, kit.H
local seed, mode, cur, minutes = 1, 'idea', nil, 10
local log, kept = {}, {}                 -- day -> how many; prompts kept
local ends, left = nil, nil              -- the timer: when it ends (ms), what is left when paused

local WHO = { 'a tired wizard', 'a very small knight', 'your neighbour as a bird', 'a librarian', 'an old sailor', 'a fox in a coat', 'a frog on holiday', 'a proud snail', 'a robot gardener', 'twins', 'a baker at 4 am',
  'a ghost who is shy', 'a bear with luggage', 'a queen in slippers', 'a night bus driver', 'a cat with a job', 'a lost tourist', 'a giant', 'a moth in love', 'a child in a big hat', 'a dragon with a cold', 'an octopus chef',
  'someone running late', 'a retired pirate', 'a mushroom family', 'a crow collector', 'a violinist', 'a swimmer', 'a scarecrow', 'your future self' }
local DOES = { 'waiting for a train', 'eating noodles', 'asleep in a strange place', 'carrying something far too big', 'hiding from the rain', 'reading by candle', 'dancing alone', 'repairing a clock', 'losing an argument',
  'feeding pigeons', 'opening a letter', 'climbing a ladder', 'having a bad hair day', 'telling a secret', 'taking a photo', 'stealing a biscuit', 'learning to skate', 'watering plants', 'missing the last bus',
  'finding a door', 'on the phone', 'wrapped in a blanket', 'trying not to laugh', 'walking a tiny dog', 'looking at the stars' }
local WHERE = { 'on a rooftop', 'in a launderette', 'under a table', 'at the bottom of the sea', 'in a greenhouse', 'on a crowded tram', 'in a museum after closing', 'inside a teacup', 'at a bus stop', 'in deep snow', 'in a treehouse',
  'in a lift', 'at a market', 'in a forest of umbrellas', 'on the moon', 'in a very small kitchen', 'at the end of a pier', 'in a bookshop', 'in a storm', 'in a queue' }
local THING = { 'your left shoe', 'a crumpled receipt', 'keys', 'the nearest plant', 'a half-eaten apple', 'your hand holding a pen', 'a mug, from above', 'headphones', 'a chair with clothes on it', 'an egg', 'a glass of water',
  'the view from the window', 'a spoon and what it reflects', 'a plug and its cable', 'a folded towel', 'scissors', 'a paper bag', 'a clove of garlic', 'your bag, open', 'the kitchen tap', 'a light switch and its shadow', 'a jar of something',
  'an old photo', 'a pair of glasses', 'a sock', 'a toothbrush', 'a bunch of bananas', 'a door handle', 'a lamp that is on', 'three things in a row' }
local RULE = { 'Do not lift the pen.', 'Use your other hand.', 'Only straight lines.', 'Only shadows, no outlines.', 'Draw what is around it, not the thing.', 'Do not look at the paper.', 'Start with the smallest part.',
  'Fill the whole page.', 'No bigger than a stamp.', 'Only dots.', 'Draw it from memory.', 'Upside down.', 'Only circles.', 'Make it look heavy.', 'Make it look a hundred years old.', 'Use three thicknesses of line.', 'Ten lines at most.',
  'Give it a face.', 'Draw it twice: fast, then slow.', 'Only the edges in the light.' }

local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648; return (seed >> 8) % n + 1 end
local function pick(t) return t[rnd(#t)] end
local function up(s) return (s:gsub('^%l', string.upper)) end

------------------------------------------------------------------ poses: a wooden figure

local ACTS = {        -- torso lean, head, then upper and lower angles of arm, arm, leg, leg (0 is down, 90 to the right)
  { 'standing', 0, 0, -14, -8, 14, 10, -7, -3, 8, 4 }, { 'walking', 6, 4, -32, -14, 34, 58, -26, -46, 26, 14 }, { 'running', 20, 6, -58, 30, 48, 128, -38, -108, 62, 6 },
  { 'throwing', -14, -8, -118, -172, 72, 84, -24, -10, 30, 22 }, { 'reaching up', 3, 16, -26, -16, 168, 174, -10, -6, 14, 8 }, { 'dancing', -9, 12, -128, -168, 108, 162, 10, 2, 62, 10 },
  { 'kicking', -16, 6, -78, -52, 62, 88, -10, -2, 78, 74 }, { 'bending down', 72, 24, 16, 8, 26, 14, -6, 0, 12, 6 }, { 'sitting on the floor', -12, 4, -38, -18, 22, 40, 84, 88, 66, 118 },
  { 'kneeling', 4, 8, -16, 26, 30, 62, 2, -88, 78, 0 }, { 'jumping', 5, 6, -142, -158, 144, 158, -44, -96, 40, 92 }, { 'thinking', 10, 22, -10, 62, 34, 154, -8, -4, 12, 4 },
  { 'fencing', 14, 4, -122, -92, 86, 88, -48, -34, 58, 6 }, { 'pushing', 32, 6, 78, 84, 88, 94, -44, -32, 30, -18 }, { 'stretching', -20, -20, -160, -176, 158, 178, -14, -6, 16, 8 },
}
local function new_pose()
  local a = pick(ACTS)
  local q = { a[1], flip = rnd(2) == 1 }
  for i = 2, #a do q[i] = a[i] + rnd(17) - 9 end
  return q
end
local function draw_pose(gg, q, cx, cy, s)
  local f = q.flip and -1 or 1
  local function to(x, y, a, l) a = math.rad(a); return x + math.sin(a) * l * f, y + math.cos(a) * l end
  local function n(v) return math.floor(v * s + 0.5) end
  local P = function(x, y) return cx + n(x), cy + n(y) end
  local function limb(x1, y1, x2, y2, w1, w2)
    local dx, dy = x2 - x1, y2 - y1
    local l = math.max(0.01, math.sqrt(dx * dx + dy * dy))
    local nx, ny = -dy / l, dx / l
    local pts = {}
    for _, k in ipairs({ { 0, w1 * 0.7 }, { 0.2, w1 }, { 0.75, (w1 + w2) / 2 }, { 1, w2 * 0.8 }, { 1, -w2 * 0.8 }, { 0.75, -(w1 + w2) / 2 }, { 0.2, -w1 }, { 0, -w1 * 0.7 } }) do
      local X, Y = P(x1 + dx * k[1] + nx * k[2], y1 + dy * k[1] + ny * k[2]); pts[#pts + 1] = X; pts[#pts + 1] = Y
    end
    gg:polygon(pts, { fill = true, color = 0 }); pts[#pts + 1] = pts[1]; pts[#pts + 1] = pts[2]; gg:polyline(pts, { line_width = 3 })
  end
  local function joint(x, y, r) local X, Y = P(x, y); gg:circle(X, Y, n(r), { fill = true, color = 0 }); gg:circle(X, Y, n(r), { line_width = 3 }) end
  -- how low the feet are, so that the figure stands on its line
  local hx, hy = 0, 0
  local k1x, k1y = to(hx - 8 * f, hy, q[8], 46); local f1x, f1y = to(k1x, k1y, q[9], 46)
  local k2x, k2y = to(hx + 8 * f, hy, q[10], 46); local f2x, f2y = to(k2x, k2y, q[11], 46)
  local low = math.max(f1y, f2y, k1y, k2y, 14) + 10
  if q[1] == 'jumping' then low = low + 28 end
  local dy = 104 - low
  hy, k1y, f1y, k2y, f2y = hy + dy, k1y + dy, f1y + dy, k2y + dy, f2y + dy
  local wx, wy = to(hx, hy, 180 - q[2] * 0.5, 26)
  local nx, ny = to(wx, wy, 180 - q[2], 40)
  local ex, ey = to(nx, ny, 180 - q[2] - q[3], 30)
  local a1x, a1y = to(nx - 16 * f, ny + 6, q[4], 36); local b1x, b1y = to(a1x, a1y, q[5], 34)
  local a2x, a2y = to(nx + 16 * f, ny + 6, q[6], 36); local b2x, b2y = to(a2x, a2y, q[7], 34)
  local gx1, gy = P(-110, 106); gg:line(gx1, gy, gx1 + n(220), gy, { line_width = 2 })
  limb(nx - 16 * f, ny + 6, a1x, a1y, 7, 6); limb(a1x, a1y, b1x, b1y, 6, 4); joint(a1x, a1y, 5); joint(b1x, b1y, 6)
  limb(hx - 8 * f, hy, k1x, k1y, 11, 8); limb(k1x, k1y, f1x, f1y, 8, 5); joint(k1x, k1y, 7); limb(f1x, f1y, f1x + 18 * f, f1y + 5, 5, 4)
  limb(hx, hy, wx, wy, 16, 13); limb(wx, wy, nx, ny, 14, 22); joint(wx, wy, 8)
  limb(hx + 8 * f, hy, k2x, k2y, 11, 8); limb(k2x, k2y, f2x, f2y, 8, 5); joint(k2x, k2y, 7); limb(f2x, f2y, f2x + 18 * f, f2y + 5, 5, 4)
  joint(ex, ey, 17); local X1, Y1 = P(ex - 12, ey); local X2 = P(ex + 12, ey); gg:line(X1, Y1, X2, Y1, { line_width = 1 }); local X3, Y3 = P(ex, ey - 16); local _, Y4 = P(ex, ey + 16); gg:line(X3, Y3, X3, Y4, { line_width = 1 })
  limb(nx + 16 * f, ny + 6, a2x, a2y, 7, 6); limb(a2x, a2y, b2x, b2y, 6, 4); joint(a2x, a2y, 5); joint(b2x, b2y, 6)
end

------------------------------------------------------------------ prompts, the timer, the days

local function new()
  if mode == 'idea' then cur = { up(pick(WHO)) .. ', ' .. pick(DOES) .. ', ' .. pick(WHERE) .. '.' }
  elseif mode == 'thing' then cur = { up(pick(THING)) .. '.', pick(RULE) }
  else cur = { pose = new_pose() } end
end
local function ms() return kit.now_ms() or 0 end
local function tick(on) pcall(function() ctx:set_tick(on and 5000 or 0) end); pcall(function() ctx.device:keep_awake(on and minutes * 60000 + 60000 or 0) end) end
local function stop() ends, left = nil, nil; tick(false) end
local function save()
  local r = {}
  for d, n in pairs(log) do r[#r + 1] = { 'D', d, n } end
  table.sort(r, function(a, b) return a[2] < b[2] end)
  for _, k in ipairs(kept) do r[#r + 1] = { 'K', k } end
  r[#r + 1] = { 'M', minutes }
  U.save('sketch.txt', r)
end
local function did() local d = U.today(); log[d] = (log[d] or 0) + 1; stop(); save(); U.say('Drawn!', U.n(log[d], 'drawing') .. ' today.'); new() end

local S = {}
function S.home(gg)
  if not cur then new() end
  for i, m in ipairs({ { 'idea', 'Imagine' }, { 'thing', 'Look' }, { 'pose', 'Pose' } }) do
    U.btn(gg, 12 + (i - 1) * 154, 12, 148, 48, m[2], function() if mode ~= m[1] then mode = m[1]; stop(); new() end end, { on = mode == m[1] })
  end
  gg:rect(12, 76, W - 24, 430, { line_width = 3, radius = 14 })
  if cur.pose then draw_pose(gg, cur.pose, W // 2, 304, 1.44); U.center(gg, 0, W, 474, up(cur.pose[1]))
  else
    local d = U.pen(gg, 392, 428, 1)                               -- a pencil, and the line it has begun
    d.line({ -346, 58, -290, 50, -240, 60, -180, 50, -110, 60, -50, 52, 0, 60 }, 3)
    d.poly({ 0, 60, 6, 40, 20, 54 }); d.white({ 8, 38, 46, 0, 60, 14, 22, 52 }, 3); d.line({ 40, 6, 54, 20 }, 3)
    local f, rows, lh = U.big(cur[1], W - 90, 230, { 52, 46, 40 })
    local y = 250 - (#rows * lh + (cur[2] and 60 or 0)) // 2
    for _, l in ipairs(rows) do U.text(gg, 45, y, l, f); y = y + lh end
    if cur[2] then gg:line(45, y + 12, 145, y + 12, { line_width = 3 }); U.para(gg, 45, y + 30, W - 90, cur[2], 'medium') end
  end
  local t = ends and math.max(0, ends - ms()) or left
  if t then
    local s = math.ceil(t / 1000)
    U.center(gg, 0, W, 524, s <= 0 and 'Time! Pens down.' or ('%d:%02d'):format(s // 60, s % 60), 'large')
    gg:rect(40, 566, W - 80, 14, { line_width = 2, radius = 7 })
    local w = math.floor((W - 88) * (1 - t / (minutes * 60000)))
    if w > 6 then gg:rect(44, 570, w, 6, { fill = true, radius = 3 }) end
    U.btn(gg, 12, 596, 224, 54, left and 'Go on' or 'Pause', function() if left then ends, left = ms() + left, nil; tick(true) else left, ends = math.max(0, ends - ms()), nil; tick(false) end end, { off = s <= 0 })
    U.btn(gg, 244, 596, 224, 54, 'Stop', stop)
  else
    U.text(gg, 14, 526, 'How long?')
    for i, m in ipairs({ 1, 2, 5, 10, 20, 30 }) do U.btn(gg, 12 + (i - 1) * 77, 550, 71, 44, m .. ' min', function() minutes = m; save() end, { on = minutes == m, font = 'small' }) end
    U.btn(gg, 12, 604, W - 24, 54, 'Start the timer', function() ends = ms() + minutes * 60000; tick(true) end)
  end
  U.btn(gg, 12, 668, 224, 56, 'I drew it', did, { on = true }); U.btn(gg, 244, 668, 224, 56, 'Something else', function() stop(); new() end)
  U.bar(gg, { { 'My days', function() U.go('days') end }, { 'Keep', function() if cur.pose then U.say('Poses cannot be kept', 'Every one is made up on the spot.') else table.insert(kept, 1, cur[1] .. (cur[2] and (' ' .. cur[2]) or '')); while #kept > 60 do table.remove(kept) end; save(); U.say('Kept') end end }, { 'Kept', function() U.go('kept') end } })
end
function S.days(gg)
  local today = U.today()
  local all, n, streak = 0, 0, 0
  for _, c in pairs(log) do all = all + c; n = n + 1 end
  local d = log[today] and today or today - 1
  while log[d] do streak = streak + 1; d = d - 1 end
  U.head(gg, 'My days', U.n(all, 'drawing') .. ' on ' .. U.n(n, 'day') .. (streak > 1 and (', ' .. streak .. ' in a row') or ''))
  local first = today - (today + 3) % 7 - 77           -- twelve weeks, Monday first
  for k, l in ipairs({ 'M', 'T', 'W', 'T', 'F', 'S', 'S' }) do U.center(gg, 70 + (k - 1) * 56, 50, 84, l) end
  for w = 0, 11 do
    local y = 112 + w * 50
    local _, m, dd = U.civil(first + w * 7)
    if dd <= 7 or w == 0 then U.text(gg, 14, y + 12, U.MON[m]) end
    for k = 0, 6 do
      local day = first + w * 7 + k
      local x = 70 + k * 56
      if day <= today then
        local c = log[day]
        if c then gg:circle(x + 25, y + 21, math.min(20, 11 + c * 3), { fill = true }) else gg:circle(x + 25, y + 21, 3, { fill = true }) end
        if day == today then gg:rect(x + 1, y - 2, 48, 46, { line_width = 2, radius = 8 }) end
      end
    end
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.kept(gg)
  U.head(gg, 'Kept for later', #kept == 0 and 'Tap Keep under an idea you like' or 'Tap one to draw it now')
  local a, b = U.pager(gg, 'kept', #kept, 6, 670)
  for i = a, b do
    local y = 80 + (i - a) * 96
    U.para(gg, 20, y + 8, W - 40, kept[i], 'medium', 3); gg:line(14, y + 94, W - 14, y + 94)
    U.hit(0, y, W, 94, function() U.menu('This idea', { { 'Draw it now', function() mode, cur = 'idea', { kept[i] }; U.back() end }, { 'Forget it', function() table.remove(kept, i); save() end } }) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
U.run(S, {
  load = function()
    log, kept = {}, {}
    for _, f in ipairs(U.rows('sketch.txt')) do
      if f[1] == 'D' then log[tonumber(f[2])] = tonumber(f[3]) elseif f[1] == 'K' then kept[#kept + 1] = f[2] elseif f[1] == 'M' then minutes = tonumber(f[2]) or 10 end
    end
    seed = (U.today() * 7919 + (tonumber(U.now().second) or 0) * 131 + (ms() % 100000)) % 2147483648
  end,
  tick = function() if ends then if ends - ms() <= 0 then tick(false) end; kit.refresh() end end,
  leave = function() if ends then left, ends = math.max(0, ends - ms()), nil end; tick(false) end,
})
if rawget(_G, '__TEST') then __TEST.api.cur = function() return cur end; __TEST.api.log = function() return log end; __TEST.api.pose = function(i) mode = 'pose'; cur = { pose = { table.unpack(ACTS[i]) } } end; __TEST.api.acts = #ACTS end
