-- Sourdough (MIT): a starter that rises and falls in its jar as the hours pass, its feedings, and bakes with
-- their times and the one thing to change. Times are minutes of the reader's clock. starter.txt: S the starter,
-- F a feeding; bakes.txt: one bake a line.
local U = require('ui')
local W, H = kit.W, kit.H
local st, feeds, bakes, bk = nil, {}, {}, nil            -- st: { name, day, place, since, age }: age is the time it had already risen when it was moved
local want, ratio = 100, 2
local RATIOS = { 1, 2, 5 }
local STAGES = { { 'mix', 'Mixed' }, { 'fold', 'Folded' }, { 'shape', 'Shaped' }, { 'oven', 'In the oven' }, { 'out', 'Out of the oven' } }
local VERDICTS = { 'Flat', 'Dense', 'Good', 'Best yet' }

local function now() local n = U.now(); if n.hour then return U.today() * 1440 + n.hour * 60 + (n.minute or 0) end; return (tonumber(n.local_sec) or 0) // 60 end
local function clock(t) local h = t % 1440 // 60; return ('%d:%02d %s'):format((h + 11) % 12 + 1, t % 60, h < 12 and 'am' or 'pm') end
local function span(m) m = math.max(0, m); return m < 60 and m .. ' min' or m < 1440 and (m // 60 .. ' h' .. (m % 60 > 0 and m < 600 and ' ' .. m % 60 .. ' min' or '')) or U.n(m // 1440, 'day') end
local function when(t) local d = U.today() - t // 1440; return (d <= 0 and 'today' or d == 1 and 'yesterday' or U.date(t // 1440)) .. ', ' .. clock(t) end
local function save()
  local r = {}
  if st then r[1] = { 'S', st.name, st.day, st.place, st.since, st.age } end
  for _, f in ipairs(feeds) do r[#r + 1] = { 'F', f.t, f.keep, f.flour, f.water } end
  U.save('starter.txt', r)
end
local function save_bakes()
  local r = {}
  for i, b in ipairs(bakes) do r[i] = { b.id, b.name, b.day, b.flour, b.water, b.starter, b.salt, b.mix or '', table.concat(b.folds, ' '), b.shape or '', b.oven or '', b.out or '', b.verdict, b.note } end
  U.save('bakes.txt', r)
end

------------------------------------------------------------------ sums

-- 1 : r : r of starter, flour and water, for the total wanted; whole grams
local function feeding(total, r) local k = math.max(1, math.floor(total / (1 + 2 * r) + 0.5)); return k, k * r, k * r end
-- the starter is half flour and half water, as it is fed here
local function sums(b)
  local f, w = b.flour + b.starter / 2, b.water + b.starter / 2
  if f <= 0 then return nil end
  return { hydration = w / f * 100, salt = b.salt / f * 100, starter = b.flour > 0 and b.starter / b.flour * 100 or 0, before = b.starter / 2 / f * 100, flour = f, water = w, all = b.flour + b.water + b.starter + b.salt }
end
local function pct(v) return (('%.1f'):format(v):gsub('%.0$', '')) .. '%' end

-- how far along it is, in minutes on the counter; the fridge slows it down a lot
local function age() local t = now() - st.since; return st.age + math.max(0, st.place == 'fridge' and t // 14 or t) end
local function top_at() local f = feeds[1]; local r = f and f.flour / math.max(1, f.keep) or 1; return r < 1.5 and 300 or r < 3 and 420 or 600 end
-- the height in the jar (1: as it was fed, 2: doubled) and the number of bubbles
local function life(a, top)
  local x = a / top
  if x < 0.15 then return 1, 2 elseif x < 1 then return 1 + (x - 0.15) / 0.85, 4 + math.floor(x * 14) elseif x < 1.5 then return 2, 18 elseif x < 3 then return 2 - (x - 1.5) / 1.5 * 0.8, 10 end
  return 1.1, 3
end
local function mood()
  local a, top = age(), top_at()
  local x = a / top
  if st.place == 'fridge' then
    local d = (now() - feeds[1].t) // 1440
    return d >= 7 and 'Asleep, and due for a feed' or 'Asleep in the cold'
  end
  return x < 0.15 and 'Just fed, settling in' or x < 0.6 and 'Waking up' or x < 1 and 'On the way up' or x < 1.5 and 'About as high as it gets' or x < 3 and 'Sinking back, getting hungry' or 'Hungry'
end

------------------------------------------------------------------ pictures

local BUB = { 30, 20, 120, 34, 70, 60, 146, 70, 24, 90, 100, 96, 56, 122, 136, 118, 84, 24, 40, 50, 158, 40, 116, 66, 18, 56, 152, 98, 66, 92, 104, 128, 34, 128, 90, 76 }
local function jar(gg, x, y, s, level, bubbles, band)
  local d = U.pen(gg, x, y, s)
  -- 180 wide, 270 high: the glass from y = 40; the starter at rest is 75 high
  d.box(4, 40, 172, 226, 4, 22)
  local h = 75 * level
  local top = 258 - h
  local p = { 11, 258 - 14, 11, top }
  for i = 0, 8 do p[#p + 1] = 11 + i * 19.75; p[#p + 1] = top + ((i % 2 == 0) and 0 or (level > 1.3 and -7 or -2)) end
  p[#p + 1] = 169; p[#p + 1] = 258 - 14
  d.line(p, 3)
  for i = 1, 6 do for k = 0, 8 do local yy = 252 - i * 24 + (k % 2) * 10; if yy > top + 8 then d.dot(20 + k * 17.5, yy, 1.2) end end end
  for i = 1, bubbles do
    local bx, by = BUB[i * 2 - 1], 250 - BUB[i * 2] * (h - 20) / 130
    if by > top + 9 then d.disc(bx, by, 3 + (i * 5) % 7, 2) end
  end
  if band then d.box(1, 180, 178, 7, 2, 2) end             -- a rubber band where it was when it was fed
  d.white({ 14, 42, 6, 58, 2, 52, 18, 26, 34, 16, 146, 16, 162, 26, 178, 52, 172, 58, 164, 42 }, 3)       -- a cloth on top
  d.line({ 14, 40, 166, 40 }, 4); for i = 0, 5 do d.line({ 40 + i * 20, 20, 36 + i * 21, 36 }, 1) end
end
local function loaf(gg, x, y, s)
  local d = U.pen(gg, x, y, s)
  local p = {}
  for i = 0, 18 do local t = i * math.pi / 18; p[#p + 1] = 90 - math.cos(t) * 84; p[#p + 1] = 80 - math.sin(t) * 68 end
  for _, v in ipairs({ 172, 88, 164, 94, 16, 94, 8, 88 }) do p[#p + 1] = v end
  d.white(p, 4)
  d.line({ 34, 60, 90, 36, 146, 60 }, 3); for k = -1, 1, 2 do for i = 0, 2 do d.line({ 90 + k * (14 + i * 18), 44 + i * 9, 90 + k * (24 + i * 18), 64 + i * 7 }, 3) end end
  d.line({ 90, 36, 90, 72 }, 3)
end

------------------------------------------------------------------ screens

local S = {}
local BAD = 'Pink or orange streaks, or anything fuzzy: that is spoiled. Throw all of it away, wash the jar well and begin again. Do not scoop it off and carry on.'
local function last_note() for _, b in ipairs(bakes) do if b.note ~= '' then return b.note, b end end end
function S.home(gg)
  if not st then
    U.head(gg, 'Sourdough', 'A jar, a loaf, and what you learned')
    U.mid(gg, function(gg)
    jar(gg, 150, 100, 1, 1.9, 16)
    U.para(gg, 40, 410, W - 80, 'Give your starter a name. Note when you feed it, and the jar here rises and sinks as the hours pass.', 'medium')
    U.btn(gg, 40, 550, W - 80, 64, 'Name my starter', function() U.ask('What is it called?', '', function(s) st = { name = s ~= '' and s or 'Starter', day = U.today(), place = 'counter', since = now(), age = 9999 }; save(); U.go('feed') end, 30) end, { on = true }) end)
  else
    U.head(gg, st.name, feeds[1] and 'Fed ' .. when(feeds[1].t) or 'Not fed yet')
    local level, bubbles = 1.1, 3
    if feeds[1] then level, bubbles = life(age(), top_at()) end
    jar(gg, 24, 76, 1, level, bubbles, feeds[1] ~= nil)
    if feeds[1] then
      U.text(gg, 226, 104, span(now() - feeds[1].t), 'large'); U.text(gg, 226, 140, 'since the last feed')
      U.para(gg, 226, 186, W - 240, mood(), 'medium', 3)
      U.para(gg, 226, 258, W - 240, 'The band is where it was when you fed it. This is a guess: look at the real jar.', 'small', 5)
    else U.para(gg, 226, 130, W - 240, 'Tap Feed it, and it will tell you how many grams of each.', 'medium') end
    U.btn(gg, 12, 372, 224, 54, 'Feed it', function() U.go('feed') end, { on = true })
    U.btn(gg, 244, 372, 224, 54, st.place == 'fridge' and 'Take it out' or 'To the fridge', function() st.age, st.since, st.place = age(), now(), st.place == 'fridge' and 'counter' or 'fridge'; save() end, { off = not feeds[1] })
    U.btn(gg, 12, 438, 224, 50, 'Feedings', function() U.page.feeds = 1; U.go('feeds') end, { off = not feeds[1] }); U.btn(gg, 244, 438, 224, 50, 'Does it look odd?', function() U.say('When to throw it away', BAD) end)
  end
  if st then
    gg:line(14, 504, W - 14, 504)
    loaf(gg, 16, 514, 0.72)
    U.text(gg, 164, 516, #bakes == 0 and 'No loaves yet' or U.n(#bakes, 'loaf', 'loaves') .. ' so far', 'medium')
    local n = last_note()
    U.para(gg, 164, 546, W - 180, n and 'Next time: ' .. n or 'Write down the times, and one thing to change.', 'small', 3)
    U.btn(gg, 12, 652, W - 24, 64, bakes[1] and not bakes[1].out and 'Go on with ' .. U.fit(bakes[1].name, 230, 'medium') or 'Start a bake', function()
      if bakes[1] and not bakes[1].out then bk = bakes[1]; U.go('bake'); return end
      local o, id = bakes[1] or { flour = 500, water = 350, starter = 100, salt = 10 }, 0
      for _, b in ipairs(bakes) do id = math.max(id, b.id) end
      bk = { id = id + 1, name = 'Loaf ' .. id + 1, day = U.today(), flour = o.flour, water = o.water, starter = o.starter, salt = o.salt, folds = {}, verdict = '', note = '' }
      table.insert(bakes, 1, bk); save_bakes(); U.go('bake')
    end)
    U.bar(gg, { { 'All bakes', function() U.page.bakes = 1; U.go('bakes') end, { off = #bakes == 0 } }, { 'Rename', function() U.ask('What is it called?', st.name, function(s) if s ~= '' then st.name = s; save() end end, 30) end } })
  end
end
function S.feed(gg)
  U.head(gg, 'Feed ' .. st.name, 'How much do you want to end up with?')
  U.btn(gg, 12, 84, 84, 58, '-', function() want = math.max(30, want - (want > 200 and 50 or 10)) end, { off = want <= 30 }); U.btn(gg, W - 96, 84, 84, 58, '+', function() want = math.min(1500, want + (want >= 200 and 50 or 10)) end, { off = want >= 1500 })
  U.center(gg, 96, W - 192, 96, want .. ' g', 'large')
  U.text(gg, 14, 160, 'Starter, flour and water:')
  for i, r in ipairs(RATIOS) do U.btn(gg, 12 + (i - 1) * 154, 188, 148, 52, '1:' .. r .. ':' .. r, function() ratio = r end, { on = ratio == r }) end
  U.para(gg, 14, 252, W - 28, ratio == 1 and 'A small feed. It is usually ready soonest.' or ratio == 2 and 'A middling feed.' or 'A big feed. It takes the longest, often overnight.')
  local k, f, w = feeding(want, ratio)
  for i, q in ipairs({ { 'Keep', k, 'starter' }, { 'Add', f, 'flour' }, { 'Add', w, 'water' } }) do
    local x = 12 + (i - 1) * 154
    local d = U.pen(gg, x + 24, 306, 1)
    if i == 1 then d.box(16, 16, 68, 76, 3, 10); d.line({ 19, 54, 34, 50, 50, 55, 66, 50, 81, 54 }, 3); d.disc(36, 70, 5, 2); d.disc(58, 76, 7, 2); d.disc(66, 62, 4, 2); d.fill(12, 8, 76, 8, 3)
    elseif i == 2 then d.white({ 22, 24, 78, 24, 86, 92, 14, 92 }, 3); d.white({ 22, 24, 30, 8, 70, 8, 78, 24 }, 3); d.line({ 50, 80, 50, 44 }, 3); for n = 0, 2 do d.line({ 40, 48 + n * 9, 50, 56 + n * 9, 60, 48 + n * 9 }, 3) end
    else d.white({ 18, 20, 74, 20, 70, 92, 22, 92 }, 3); d.line({ 74, 32, 92, 36, 88, 66, 72, 68 }, 3); d.line({ 22, 46, 36, 42, 50, 47, 62, 42, 72, 46 }, 3); d.line({ 24, 62, 40, 62 }, 2); d.line({ 24, 76, 40, 76 }, 2) end
    U.center(gg, x, 148, 412, q[1]); U.center(gg, x, 148, 438, q[2] .. ' g', 'large'); U.center(gg, x, 148, 476, 'of ' .. q[3])
  end
  U.center(gg, 0, W, 520, 'That makes ' .. k + f + w .. ' g in the jar.', 'medium')
  U.para(gg, 20, 562, W - 40, 'Look at it first. ' .. BAD)
  U.bar(gg, { { 'Back', U.back }, { 'Fed it just now', function()
    local t = now()
    table.insert(feeds, 1, { t = t, keep = k, flour = f, water = w }); while #feeds > 200 do table.remove(feeds) end
    st.age, st.since, st.place = 0, t, 'counter'; save(); U.back()
  end, { on = true } } })
end
function S.feeds(gg)
  U.head(gg, 'Feedings', U.n(#feeds, 'feeding') .. ' written down')
  local a, b = U.pager(gg, 'feeds', #feeds, 8, 676)
  for i = a, b do
    local f, y = feeds[i], 78 + (i - a) * 73
    U.text(gg, 16, y + 10, when(f.t), 'medium'); if feeds[i + 1] then U.right(gg, W - 16, y + 13, span(f.t - feeds[i + 1].t) .. ' later') end
    U.text(gg, 16, y + 40, f.keep .. ' g kept, ' .. f.flour .. ' g flour, ' .. f.water .. ' g water'); gg:line(14, y + 70, W - 14, y + 70)
  end
  U.bar(gg, { { 'Back', U.back }, { 'Take the last away', function() U.sure('Take the last feeding away?', 'For when it was a slip of the finger.', 'Take away', function()
    table.remove(feeds, 1); st.place = 'counter'; st.since, st.age = feeds[1] and feeds[1].t or now(), feeds[1] and 0 or 9999; save(); if not feeds[1] then U.home() end end) end } })
end
function S.bakes(gg)
  U.head(gg, 'Bakes', U.n(#bakes, 'loaf', 'loaves'))
  local a, b = U.pager(gg, 'bakes', #bakes, 5, 676)
  for i = a, b do
    local k, y = bakes[i], 76 + (i - a) * 119
    local s = sums(k)
    gg:rect(12, y, W - 24, 111, { line_width = 2, radius = 10 }); loaf(gg, 22, y + 22, 0.55)
    U.text(gg, 134, y + 10, U.fit(k.name, 200, 'medium'), 'medium'); U.right(gg, W - 26, y + 13, U.date(k.day))
    U.text(gg, 134, y + 42, (s and 'Hydration ' .. pct(s.hydration) or '') .. (k.verdict ~= '' and ', ' .. k.verdict:lower() or k.out and '' or ', not out yet'))
    if k.note ~= '' then U.text(gg, 134, y + 70, U.fit('Next time: ' .. k.note, W - 160)) end
    U.hit(12, y, W - 24, 111, function() bk = k; U.go('bake') end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
local function set_time(title, t, fn)
  U.ask(title .. ' at? Like 2:05 pm', clock(t), function(s)
    local h, m, half = s:lower():match('^%s*(%d+)[:. h]*(%d*)%s*([ap]?)[.m ]*$'); h, m = tonumber(h), tonumber(m) or m == '' and 0
    if not h or h > 23 or m > 59 or half ~= '' and (h < 1 or h > 12) then U.say('I did not get that time', 'Write it like 2:05 pm.'); return end
    if half ~= '' then h = h % 12 + (half == 'p' and 12 or 0) end
    fn(t // 1440 * 1440 + h * 60 + m); save_bakes()
  end, 8)
end
function S.bake(gg)
  local b = bk
  U.text(gg, 14, 10, U.fit(b.name, 300, 'large'), 'large'); U.right(gg, W - 16, 16, U.date(b.day, true)); U.hit(0, 0, W, 48, function() U.ask('Name this loaf', b.name, function(s) if s ~= '' then b.name = s; save_bakes() end end, 30) end)
  local y = 50
  local note = nil                                         -- what the bake before this one said
  for i, o in ipairs(bakes) do if o == b then for j = i + 1, #bakes do if bakes[j].note ~= '' then note = bakes[j]; break end end; break end end
  if note then
    gg:rect(12, y, W - 24, 78, { line_width = 3, radius = 8 }); U.text(gg, 24, y + 6, U.fit('You said, after ' .. note.name .. ':', W - 50)); U.para(gg, 24, y + 28, W - 50, note.note, 'small', 2); y = y + 84
  end
  local part = { { 'Flour', 'flour', 25 }, { 'Water', 'water', 10 }, { 'Starter', 'starter', 10 }, { 'Salt', 'salt', 1 } }
  for i, q in ipairs(part) do
    local x = 12 + (i - 1) * 116
    gg:rect(x, y, 108, 62, { line_width = 2, radius = 8 }); U.center(gg, x, 108, y + 6, q[1]); U.center(gg, x, 108, y + 30, b[q[2]] .. ' g', 'medium')
    U.hit(x, y, 108, 62, function() U.ask(q[1] .. ', in grams', tostring(b[q[2]]), function(s) local v = tonumber((s:gsub(',', '.'):match('^%d+%.?%d*')) or ''); if v and v <= 9999 and (v > 0 or q[2] ~= 'flour') then b[q[2]] = v == math.floor(v) and math.floor(v) or v; save_bakes() else U.say('I did not get that', 'Write a number of grams, like 350.') end end, 6) end)
  end
  y = y + 70
  local s = sums(b)
  U.text(gg, 14, y, 'Hydration ' .. pct(s.hydration), 'large'); U.right(gg, W - 16, y + 6, 'dough ' .. math.floor(s.all + 0.5) .. ' g')
  U.text(gg, 14, y + 34, 'Salt ' .. pct(s.salt) .. ', and ' .. pct(s.before) .. ' of the flour is in the starter.')
  U.text(gg, 14, y + 57, 'Starter is ' .. pct(s.starter) .. ' of the flour you add.')
  y = y + 86
  local prev = nil
  for i, g in ipairs(STAGES) do
    local k, yy = g[1], y + (i - 1) * 70
    local t = k ~= 'fold' and b[k] or k == 'fold' and b.folds[#b.folds] or nil
    U.btn(gg, 12, yy, 176, 52, k == 'fold' and #b.folds > 0 and 'Folded again' or g[2], function()
      local n = now()
      if k == 'fold' then b.folds[#b.folds + 1] = n; save_bakes()
      elseif b[k] then U.menu(g[2] .. ' ' .. when(b[k]), { { 'Change the time', function() set_time(g[2], b[k], function(v) b[k] = v end) end }, { 'Not yet after all', function() b[k] = nil; save_bakes() end } })
      else b[k] = n; save_bakes(); if k == 'out' then U.go('verdict') end end
    end, { on = not t and (i == 1 or prev ~= nil) and k ~= 'fold', font = 'small' })
    if t then
      U.text(gg, 200, yy + 4, (k == 'fold' and U.n(#b.folds, 'time') .. ', last ' or '') .. clock(t), 'medium')
      if prev then U.text(gg, 200, yy + 29, span(t - prev) .. ' after the step before') end
      if k == 'fold' then U.btn(gg, 398, yy + 2, 70, 46, 'Undo', function() table.remove(b.folds); save_bakes() end, { font = 'small' }) end
      prev = t
    else U.text(gg, 200, yy + 16, prev and i > 1 and (k ~= 'fold' or not b.shape) and span(now() - prev) .. ' so far' or 'tap when it happens') ; if k ~= 'fold' then prev = nil end end
  end
  y = y + 356
  U.text(gg, 14, y, U.fit((b.verdict ~= '' and b.verdict .. '. ' or '') .. (b.note ~= '' and 'Next time: ' .. b.note or b.verdict == '' and 'How was it? Tap Verdict.' or ''), W - 28))
  U.bar(gg, { { 'Back', U.back }, { 'Verdict', function() U.go('verdict') end, { on = b.out ~= nil and b.verdict == '' } }, { 'Delete', function() U.sure('Delete ' .. b.name .. '?', 'Its times and its note go too.', 'Delete it', function() for i, o in ipairs(bakes) do if o == b then table.remove(bakes, i) break end end; save_bakes(); U.back() end) end } })
end
function S.verdict(gg)
  local b = bk
  U.head(gg, 'How was it?', b.name .. ', ' .. U.date(b.day, true))
  loaf(gg, 110, 84, 1.45)
  for i, v in ipairs(VERDICTS) do U.btn(gg, 12 + ((i - 1) % 2) * 232, 262 + ((i - 1) // 2) * 66, 224, 54, v, function() b.verdict = b.verdict == v and '' or v; save_bakes() end, { on = b.verdict == v, font = 'medium' }) end
  U.text(gg, 14, 410, 'Next time, change one thing:', 'medium')
  gg:rect(12, 444, W - 24, 130, { line_width = 2, radius = 10 }); U.para(gg, 26, 456, W - 52, b.note ~= '' and b.note or 'Tap to write it. It is the first thing you will see when you start the next loaf.', b.note ~= '' and 'medium' or 'small', 4)
  local function write() U.ask('Next time change', b.note, function(s) b.note = s; save_bakes() end, 140) end
  U.hit(12, 444, W - 24, 130, write)
  for i, c in ipairs({ 'A little less water', 'A little more water', 'Let it rise longer', 'Bake it longer' }) do U.btn(gg, 12 + ((i - 1) % 2) * 232, 588 + ((i - 1) // 2) * 60, 224, 52, c, function() b.note = c; save_bakes() end, { font = 'small', on = b.note == c }) end
  U.bar(gg, { { 'Done', U.back, { on = true } } })
end
U.run(S, { load = function()
  st, feeds, bakes, bk = nil, {}, {}, nil
  local function n(v) local x = tonumber(v); return x and (x == math.floor(x) and math.floor(x) or x) end
  for _, f in ipairs(U.rows('starter.txt')) do
    if f[1] == 'S' then st = { name = f[2], day = n(f[3]) or 0, place = f[4], since = n(f[5]) or 0, age = n(f[6]) or 0 } elseif f[1] == 'F' then feeds[#feeds + 1] = { t = n(f[2]) or 0, keep = n(f[3]) or 0, flour = n(f[4]) or 0, water = n(f[5]) or 0 } end
  end
  for _, f in ipairs(U.rows('bakes.txt')) do
    local b = { id = n(f[1]) or 0, name = f[2], day = n(f[3]) or 0, flour = n(f[4]) or 500, water = n(f[5]) or 0, starter = n(f[6]) or 0, salt = n(f[7]) or 0, mix = n(f[8]), folds = {}, shape = n(f[10]), oven = n(f[11]), out = n(f[12]), verdict = f[13] or '', note = f[14] or '' }
    for t in (f[9] or ''):gmatch('%d+') do b.folds[#b.folds + 1] = tonumber(t) end
    bakes[#bakes + 1] = b
  end
end })
if rawget(_G, '__TEST') then local a = __TEST.api; a.feeding, a.sums, a.life = feeding, sums, life; a.bakes = function() return bakes end; a.starter = function() return st end end
