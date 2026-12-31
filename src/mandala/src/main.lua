-- Mandala (MIT): each stroke of a finger comes back all around the circle. Only the strokes themselves are kept,
-- with the petals and the mirror they were drawn with. list.txt lists the mandalas; the strokes are in m<id>.txt.
local U = require('ui')
local K = require('ink')
local W, H = kit.W, kit.H
local floor, max, min, cos, sin, pi = math.floor, math.max, math.min, math.cos, math.sin, math.pi
local R, CX, CY = 224, 240, 238
local ROOM = 780                                                 -- lines the reader can draw at once, all copies counted
local all, cur, pad = {}, nil, nil
local set = { n = 8, mirror = true, guides = true, pen = 4 }

local function save_list()
  local r = { { 'set', set.n, set.mirror and 1 or 0, set.guides and 1 or 0, set.pen } }
  for _, m in ipairs(all) do r[#r + 1] = { m.id, m.name, m.day } end
  U.save('list.txt', r)
end
local function strokes(m)
  if cur == m and pad then return pad.strokes end
  if m.strokes then return m.strokes end
  for _, o in ipairs(all) do if o ~= cur then o.strokes = nil end end   -- one at a time in memory
  local out = {}
  for _, f in ipairs(U.rows('m' .. m.id .. '.txt')) do
    local s = U.text_strokes(f[3])[1]
    if s then s.n, s.m = max(1, tonumber(f[1]) or 8), f[2] == '1'; out[#out + 1] = s end
  end
  m.strokes = out
  return out
end
local function store(m, list)
  local r = {}
  for i, s in ipairs(list) do r[i] = { s.n, s.m and 1 or 0, U.strokes_text({ s }) } end
  U.save('m' .. m.id .. '.txt', r)
end
local function cost(s) return s.n * (s.m and 2 or 1) end
local function used(list) local n = 0; for _, s in ipairs(list) do n = n + cost(s) end return n end

------------------------------------------------------------------ drawing

-- all copies of a stroke: fn(cos, sin, side)
local function around(st, fn)
  for k = 0, st.n - 1 do
    local a = 2 * pi * k / st.n
    fn(cos(a), sin(a), 1)
    if st.m then fn(cos(a), sin(a), -1) end
  end
end
local function draw(gg, list, cx, cy, s)
  pcall(function() ctx.budget:extend() end)
  for _, st in ipairs(list) do
    local lw = max(1, floor(st.w * s + 0.5))
    around(st, function(c, d, side)
      local q = {}
      for i = 1, #st, 2 do local x, y = st[i] * side * s, st[i + 1] * s; q[i], q[i + 1] = cx + x * c - y * d, cy + x * d + y * c end
      K.draw(gg, q, lw)
    end)
  end
end
local function ring(gg, cx, cy, r) gg:circle(cx, cy, floor(r), { line_width = 2 }) end
local function guides(gg)
  local n = set.n * (set.mirror and 2 or 1)
  for k = 0, n - 1 do
    local a = 2 * pi * k / n - pi / 2
    local far = set.mirror and k % 2 == 1 and 0.55 or 1          -- the mirrors between two petals are shorter
    gg:line(floor(CX + 14 * cos(a) + 0.5), floor(CY + 14 * sin(a) + 0.5), floor(CX + R * far * cos(a) + 0.5), floor(CY + R * far * sin(a) + 0.5), { line_width = 1 })
  end
  for _, r in ipairs({ 56, 112, 168 }) do gg:circle(CX, CY, r, { line_width = 1 }) end
end
local function sample()
  local o = {}
  local function add(w, n, m, p) p.w, p.n, p.m = w, n, m; o[#o + 1] = p end
  local function arc(fn, k) local p = {}; for i = 0, k do local r, a = fn(i / k); p[#p + 1] = floor(r * sin(a) + 0.5); p[#p + 1] = floor(-r * cos(a) + 0.5) end return p end
  add(4, 8, true, arc(function(t) return 40 + 88 * t, 0.36 * sin(pi * t) end, 12))
  add(2, 8, true, arc(function(t) return 52 + 56 * t, 0.18 * sin(pi * t) end, 8))
  add(4, 8, true, arc(function(t) return 128 + 62 * sin(pi * t / 2), pi / 8 - (pi / 8) * t * 0.98 + 0.1 * sin(pi * t) end, 10))
  add(2, 8, true, arc(function(t) return 200, t * pi / 8 end, 5))
  add(4, 8, true, arc(function(t) return 200 + 18 * sin(pi * t), t * pi / 8 end, 6))
  add(9, 8, false, arc(function() return 156, 0 end, 0)); add(6, 8, false, arc(function() return 118, pi / 8 end, 0))
  add(2, 8, true, arc(function(t) return 22 + 12 * sin(pi * t), t * pi / 8 end, 5)); add(9, 1, false, { 0, 0 })
  return o
end

------------------------------------------------------------------ the page to colour

local function page(colouring)
  local list = strokes(cur)
  local g = U.svg()
  g:raw('<g transform="translate(500 560) scale(2.05)" fill="none" stroke="#000" stroke-linecap="round" stroke-linejoin="round">')
  for i, st in ipairs(list) do
    local passes = { { colouring and 2 or st.w, '#000' } }
    if colouring and st.w >= 9 then passes = { { st.w + 1.6, '#000' }, { st.w - 1.6, '#fff' } } end      -- a broad line becomes a band to colour in
    for k, q in ipairs(passes) do
      local id = 's' .. i .. '-' .. k
      local shape
      if #st == 2 then
        local r = (st.w + 1) / 2 + (colouring and 1.5 or 0)
        if colouring then shape = ('<circle cx="%d" cy="%d" r="%.1f" fill="#fff" stroke-width="2"/>'):format(st[1], st[2], r) else shape = ('<circle cx="%d" cy="%d" r="%.1f" fill="#000" stroke="none"/>'):format(st[1], st[2], r) end
      else shape = '<polyline points="' .. table.concat(st, ' ') .. '"/>' end
      g:raw('<defs><g id="' .. id .. '">' .. shape .. '</g></defs><g stroke="' .. q[2] .. '" stroke-width="' .. q[1] .. '">')
      around(st, function(c, d, side) g:raw(('<use href="#%s" transform="matrix(%.4f %.4f %.4f %.4f 0 0)"/>'):format(id, c * side, d * side, -d, c)) end)
      g:raw('</g>')
    end
  end
  g:raw(('<circle r="%d" stroke-width="2"/></g>'):format(R + 2))
  g:raw(('<text x="500" y="1110" font-size="24" text-anchor="middle">%s</text>'):format(g.q(cur.name)))
  local name = cur.name .. (colouring and ', to colour' or '')
  U.export('mandala', U.safe(name) .. '.html', U.page_html(name, g:done(), 1000, 1290))
end
local function print_menu()
  if #strokes(cur) == 0 then U.say('Nothing to print yet', 'Draw a line in the circle first.'); return end
  U.menu('Print or share', { { 'A page to colour in', function() page(true) end }, { 'Just as it is drawn', function() page(false) end } })
end

------------------------------------------------------------------ screens

local function left() return max(0, (ROOM - used(pad.strokes)) // (set.n * (set.mirror and 2 or 1))) end
local function changed() cur.strokes = pad.strokes; store(cur, pad.strokes) end
local function open(m)
  local s = strokes(m)
  cur = m
  pad = K.pad({ x = CX - R, y = CY - R, w = 2 * R, h = 2 * R, ox = R, oy = R, strokes = s, pen = set.pen })
  pad.show = function(gg) local l = K.simplify(pad.live, 1); l.n, l.m, l.w = set.n, set.mirror, pad.live.w; draw(gg, { l }, CX, CY, 1) end
  pad.changed = function()
    local l = pad.strokes[#pad.strokes]
    if l and not l.n then
      local w, tol = l, 1.6
      while #w > 118 do w = K.simplify(l, tol); tol = tol * 1.5 end
      w.w, w.n, w.m = l.w, set.n, set.mirror
      pad.strokes[#pad.strokes] = w
    end
    U.soon(changed)
  end
  pad.now = true                                                 -- the count of lines left is needed at once; only the writing waits
  pad.full = function(quiet)
    if left() > 0 then return false end
    if quiet then return true end
    U.say('This mandala is full', 'The reader cannot draw more lines on one screen. It is ready to print and colour. Undo a stroke, or choose fewer petals, to add something small.')
    return true
  end
  pad.limit = function(x, y) local d = math.sqrt(x * x + y * y); if d > R - 4 then return floor(x * (R - 4) / d), floor(y * (R - 4) / d) end return x, y end
end
local function new()
  local id = 0
  for _, m in ipairs(all) do id = max(id, m.id) end
  local m = { id = id + 1, name = 'Mandala ' .. id + 1, day = U.today(), strokes = {} }
  table.insert(all, 1, m); save_list(); store(m, {}); U.page.home = 1; open(m); U.go('draw')
end

local S = {}
function S.home(gg)
  if cur then cur.strokes = pad and pad.strokes or cur.strokes; cur, pad = nil, nil end
  if #all == 0 then
    U.head(gg, 'Mandala', 'One line, all around')
    ring(gg, 240, 272, 186); draw(gg, sample(), 240, 272, 0.82)
    U.para(gg, 36, 490, W - 72, 'Draw one small line and it blossoms around the circle. Slowly, stroke by stroke, it becomes a picture to print and colour in.', 'medium')
    U.bar(gg, { { 'Draw a mandala', new, { on = true } } })
    return
  end
  U.head(gg, 'Mandala', U.n(#all, 'mandala') .. ' in the drawer')
  U.pager(gg, 'home', #all, 1, 668)
  local m = all[U.page.home]
  ring(gg, 240, 308, 214); draw(gg, strokes(m), 240, 308, 0.94)
  if #strokes(m) == 0 then U.center(gg, 0, W, 298, 'still empty') end
  U.center(gg, 0, W, 546, U.fit(m.name, W - 40, 'large'), 'large'); U.center(gg, 0, W, 586, U.date(m.day, true) .. ', ' .. U.n(#strokes(m), 'stroke'))
  local function go() open(m); U.go('draw') end
  U.hit(20, 90, W - 40, 440, go)
  U.bar(gg, { { '+ New', new }, { 'Go on drawing', go, { on = true } } })
end
function S.draw(gg)
  if not pad then U.home(); return end
  if set.guides then guides(gg) end
  draw(gg, pad.strokes, CX, CY, 1)
  if pad.live and not U.skip then local l = K.simplify(pad.live, 1); l.n, l.m, l.w = set.n, set.mirror, pad.live.w; draw(gg, { l }, CX, CY, 1) end
  ring(gg, CX, CY, R + 2)
  U.pen_row(gg, pad, { y = 476, h = 48, rub = false, plain = true, pick = function(p) set.pen = p; save_list() end, undo = function() K.undo(pad) end, can_undo = #pad.past > 0, redo = function() K.redo(pad) end, can_redo = #pad.next > 0, clear = function() U.sure('Clear the circle?', 'Undo brings it back until you leave.', 'Clear', function() K.remember(pad); pad.strokes = {}; changed() end) end })
  U.text(gg, 14, 550, 'Petals')
  for i, n in ipairs({ 4, 6, 8, 10, 12 }) do U.btn(gg, 84 + (i - 1) * 78, 534, 72, 48, tostring(n), function() set.n = n; save_list() end, { on = set.n == n }) end
  U.btn(gg, 12, 592, 224, 48, set.mirror and 'Mirror is on' or 'Mirror is off', function() set.mirror = not set.mirror; save_list() end, { on = set.mirror, font = 'small' })
  U.btn(gg, 244, 592, 224, 48, set.guides and 'Guide lines are on' or 'Guide lines are off', function() set.guides = not set.guides; save_list() end, { on = set.guides, font = 'small' })
  local l = left()
  U.center(gg, 0, W, 656, #pad.strokes == 0 and 'Draw anywhere in the circle with one finger.' or l == 0 and 'The circle is full, and ready to print.' or l < 12 and ('Room for ' .. U.n(l, 'more stroke', 'more strokes') .. ' like this.') or 'Petals and mirror count for the next stroke.')
  gg:rect(60, 690, W - 120, 12, { line_width = 1 }); local fill = floor((W - 124) * min(1, used(pad.strokes) / ROOM)); if fill > 0 then gg:rect(62, 692, fill, 8, { fill = true }) end
  U.center(gg, 0, W, 706, 'how full the circle is')
  U.bar(gg, { { 'Done', U.back }, { 'Print', print_menu }, { 'More', function()
    U.menu(cur.name, { { 'Rename', function() U.ask('Name of the mandala', cur.name, function(s) if s ~= '' then cur.name = s; save_list() end end, 40) end },
      { 'Delete', function() U.sure('Delete ' .. cur.name .. '?', 'This cannot be undone.', 'Delete', function()
        U.remove('m' .. cur.id .. '.txt')
        for i, m in ipairs(all) do if m == cur then table.remove(all, i) break end end
        cur, pad = nil, nil; save_list(); U.home() end) end } }) end } })
end

U.run(S, {
  load = function()
    all = {}
    for _, f in ipairs(U.rows('list.txt')) do
      if f[1] == 'set' then set = { n = max(4, min(12, tonumber(f[2]) or 8)), mirror = f[3] == '1', guides = f[4] == '1', pen = tonumber(f[5]) or 4 }
      else all[#all + 1] = { id = tonumber(f[1]) or 0, name = f[2] or 'Mandala', day = tonumber(f[3]) or 0 } end
    end
  end,
  pointer = function(ev)
    if U.cur ~= 'draw' or not pad then return false end
    if ev.phase == 'down' and ((ev.x or 0) - CX) ^ 2 + ((ev.y or 0) - CY) ^ 2 > R * R then pad.live = nil; return false end
    return K.input(pad, ev)
  end,
})
if rawget(_G, '__TEST') then __TEST.api.all = function() return all end; __TEST.api.pad = function() return pad end; __TEST.api.set = function() return set end end
