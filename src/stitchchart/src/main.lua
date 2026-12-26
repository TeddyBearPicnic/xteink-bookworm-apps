-- Stitch Chart (MIT): cross-stitch charts of up to 60 x 80 stitches with eight symbols, a mode that reads
-- one row at a time, sizes for four cloths, and a chart to print. charts.txt lists them; c<id>.txt is a chart:
-- its thread names, the ticked rows, the row in hand, and one string a row ('.' is empty, 1 to 8 a symbol).
local U = require('ui')
local W, H = kit.W, kit.H
local MAXW, MAXH = 60, 80
local list, ch = {}, nil                -- list: { id, name, day }; ch: { meta, w, h, rows, names, done, row }
local NAMES = { 'X', 'dot', 'slash', 'half', 'diamond', 'plus', 'peak', 'full' }
local sym, tool, mirror, zoom = 1, 'draw', 1, 30
local vx, vy = 0, 0                     -- the first column and row on the screen
local undo, live = {}, nil
local MIRROR = { 'Mirror: off', 'Mirror: sides', 'Mirror: all four' }

------------------------------------------------------------------ files

local function save_list() local r = {}; for i, c in ipairs(list) do r[i] = { c.id, c.name, c.day } end; U.save('charts.txt', r) end
local function file(m) return 'c' .. m.id .. '.txt' end
local function save()
  local n = { 'N' }
  for i = 1, 8 do n[i + 1] = ch.names[i] end
  local r = { n, { 'D', ch.done }, { 'P', ch.row } }
  for _, s in ipairs(ch.rows) do r[#r + 1] = { 'R', s } end
  U.save(file(ch.meta), r)
end
local function load_chart(m)
  local c = { meta = m, rows = {}, names = {}, done = '', row = 1 }
  for i = 1, 8 do c.names[i] = '' end
  for _, f in ipairs(U.rows(file(m))) do
    if f[1] == 'N' then for i = 1, 8 do c.names[i] = f[i + 1] or '' end
    elseif f[1] == 'D' then c.done = f[2] or ''
    elseif f[1] == 'P' then c.row = tonumber(f[2]) or 1
    elseif f[1] == 'R' then c.rows[#c.rows + 1] = f[2] or '' end
  end
  if #c.rows == 0 then c.rows[1] = ('.'):rep(20) end
  c.w, c.h = #c.rows[1], #c.rows
  c.done = (c.done .. ('0'):rep(c.h)):sub(1, c.h)
  c.row = math.max(1, math.min(c.h, c.row))
  return c
end

------------------------------------------------------------------ what a chart holds

local function counts(c)
  local n, all, x1, y1, x2, y2 = { 0, 0, 0, 0, 0, 0, 0, 0 }, 0, nil, nil, 0, 0
  for y, s in ipairs(c.rows) do
    local a = s:find('[1-8]')
    if a then
      local b = #s - #s:match('%.*$')
      x1, x2, y1, y2 = math.min(x1 or a, a), math.max(x2, b), y1 or y, y
      for i = 1, 8 do local _, k = s:gsub(tostring(i), ''); n[i] = n[i] + k; all = all + k end
    end
  end
  return n, all, x1 and x2 - x1 + 1 or 0, y1 and y2 - y1 + 1 or 0
end
local function runs(s)                  -- { count, symbol or 0 } from left to right, without the empty end
  local out = {}
  s = s:gsub('%.+$', '')
  local i = 1
  while i <= #s do
    local c = s:sub(i, i)
    local j = i
    while s:sub(j + 1, j + 1) == c do j = j + 1 end
    out[#out + 1] = { j - i + 1, tonumber(c) or 0, i }
    i = j + 1
  end
  return out
end
local function ticked(c) local _, n = c.done:gsub('1', ''); return n end
local function busy(c) local n = 0; for _, s in ipairs(c.rows) do if s:find('[1-8]') then n = n + 1 end end return n end
-- the chart in little: runs of filled cells as rects, coarser until there are at most `max` of them
local function small(c, max)
  if c.map and c.map.max == max then return c.map end
  local step = 0
  while true do
    step = step + 1
    local m = { max = max, step = step }
    for y = 1, c.h, step do
      local from, was = nil, 0                -- 0 empty, 1 a light symbol, 2 a dark one
      for x = 1, c.w + step, step do
        local k, dark = 0, 0
        if x <= c.w then for q = y, math.min(c.h, y + step - 1) do
          local t = c.rows[q]:sub(x, x + step - 1)
          local _, e = t:gsub('[1-8]', ''); local _, f = t:gsub('[1458]', ''); k = k + e; dark = dark + f
        end end
        local now = k * 3 < step * step and 0 or dark * 2 >= k and 2 or 1
        if now ~= was then if was > 0 then m[#m + 1] = { from - 1, y - 1, x - from, was } end; from, was = x, now end
      end
      if #m > max then break end
    end
    if #m <= max then c.map = m; return m end
  end
end
local function draw_small(gg, c, x, y, bw, bh, max)
  local s = math.min(bw / c.w, bh / c.h)
  if s > 2 then s = math.floor(s) end
  local function n(v) return math.floor(v * s) end
  local w, h = n(c.w), n(c.h)
  x, y = x + (bw - w) // 2, y + (bh - h) // 2
  gg:rect(x - 3, y - 3, w + 6, h + 6, { line_width = 2, radius = 1 })
  local m = small(c, max)
  for _, r in ipairs(m) do
    local y2 = math.min(c.h, r[2] + m.step)
    local x2 = math.min(c.w, r[1] + r[3])
    local top, hh = n(r[2]), math.max(1, n(y2) - n(r[2]))
    if r[4] == 1 and hh > 1 then top = top + hh // 2; hh = math.max(1, hh // 4) end
    gg:rect(x + n(r[1]), y + top, math.max(1, n(x2) - n(r[1])), hh, { fill = true })
  end
  return x, y, s
end

------------------------------------------------------------------ the symbols: a run of n cells of size c

local function path(gg, p, lw)          -- long lines in pieces
  local q = {}
  for i = 1, #p, 2 do
    q[#q + 1] = p[i]; q[#q + 1] = p[i + 1]
    if #q >= 100 and i + 2 < #p then gg:polyline(q, { line_width = lw }); q = { p[i], p[i + 1] } end
  end
  if #q >= 4 then gg:polyline(q, { line_width = lw }) end
end
-- the lines go from cell to cell along the grid, where they do not show
local function symbol(gg, k, x, y, c, n)
  local lw = c >= 26 and 3 or 2
  if k == 8 then gg:rect(x + 2, y + 2, c * n - 3, c - 3, { fill = true }); return end
  if k == 1 or k == 3 or k == 7 then
    local p = {}
    local function to(a, b) p[#p + 1] = a; p[#p + 1] = b end
    for i = 0, n - 1 do
      local a, b = x + i * c, x + i * c + c
      if k == 1 then to(a, y); to(b, y + c); to(b, y); to(a, y + c); to(b, y + c); to(b, y)
      elseif k == 3 then to(a, y + c); to(b, y); to(b, y + c)
      else to(a, y + c); to(a + c // 2, y + 3); to(b, y + c) end
    end
    path(gg, p, lw); return
  end
  for i = 0, n - 1 do
    local a = x + i * c
    local mx, my = a + c // 2, y + c // 2
    if k == 2 then gg:circle(mx, my, math.max(2, c // 5), { fill = true })
    elseif k == 4 then gg:polygon({ a + c - 1, y + 2, a + c - 1, y + c - 1, a + 2, y + c - 1 }, { fill = true })
    elseif k == 5 then local r = c // 2 - 2; gg:polygon({ mx, my - r, mx + r, my, mx, my + r, mx - r, my }, { fill = true })
    elseif k == 6 then local r = c // 2 - 3; gg:polyline({ mx - r, my, mx + r, my, mx, my, mx, my - r, mx, my + r }, { line_width = lw }) end
  end
end
local function chip(gg, k, x, y, c) gg:rect(x, y, c + 1, c + 1, { line_width = 1, radius = 1 }); symbol(gg, k, x, y, c, 1) end
local function thread(c, k) return c.names[k] ~= '' and c.names[k] or NAMES[k] end

------------------------------------------------------------------ the page to print

local function print_chart()
  local c = ch
  local n, all, dw, dh = counts(c)
  local s = math.min(30, 900 / c.w, 1060 / c.h)
  local g, w, h = U.svg(), 1000, 1414
  local ox, oy = (w - c.w * s) / 2, 112
  g:text(50, 28, c.meta.name, { font = kit.font('large') })
  g:text(50, 62, c.w .. ' x ' .. c.h .. ' squares. The heavy lines are 10 squares apart.', { font = kit.font('small') })
  g:raw(('<g transform="translate(%.2f %.2f) scale(%.4f)" stroke="#000" fill="none" stroke-width="1.4" stroke-linecap="round">'):format(ox, oy, s / 10))
  local thin, thick = {}, {}
  for i = 0, c.w do local t = (i % 10 == 0 or i == c.w) and thick or thin; t[#t + 1] = 'M' .. i * 10 .. ' 0V' .. c.h * 10 end
  for i = 0, c.h do local t = (i % 10 == 0 or i == c.h) and thick or thin; t[#t + 1] = 'M0 ' .. i * 10 .. 'H' .. c.w * 10 end
  g:raw('<path stroke-width=".5" d="' .. table.concat(thin) .. '"/><path stroke-width="1.6" d="' .. table.concat(thick) .. '"/>')
  local one = {                         -- one cell, from its top left corner
    'm2 2l6 6m0-6l-6 6', 'm5 5h0', 'm2 8l6-6', 'm9 1v8h-8z', 'm5 1l4 4l-4 4l-4-4z', 'm5 2v6m-3-3h6', 'm2 8l3-6l3 6' }
  local function mark(k) return k == 2 and ' stroke-width="4"' or (k == 4 or k == 5 or k == 8) and ' fill="#000" stroke="none"' or '' end
  for k = 1, 8 do
    if n[k] > 0 then
      g:raw('<path' .. mark(k) .. ' d="')
      for y, row in ipairs(c.rows) do
        local o = {}
        for _, r in ipairs(runs(row)) do
          if r[2] == k then
            local x = (r[3] - 1) * 10
            if k == 8 then o[#o + 1] = 'M' .. x .. ' ' .. (y - 1) * 10 .. 'h' .. r[1] * 10 .. 'v10h-' .. r[1] * 10 .. 'z'
            else for i = 0, r[1] - 1 do o[#o + 1] = 'M' .. x + i * 10 .. ' ' .. (y - 1) * 10 .. one[k] end end
          end
        end
        if #o > 0 then g:raw(table.concat(o)) end
      end
      g:raw('"/>')
    end
  end
  g:raw('</g>')
  for i = 10, c.w, 10 do U.center(g, math.floor(ox + i * s) - 30, 60, oy - 20, tostring(i)) end
  for i = 10, c.h, 10 do U.right(g, math.floor(ox) - 6, math.floor(oy + i * s) - 12, tostring(i)) end
  local y, k2 = math.floor(oy + c.h * s) + 22, 0
  for k = 1, 8 do
    if n[k] > 0 then
      local x, yy = 50 + (k2 % 3) * 310, y + (k2 // 3) * 32
      g:raw(('<g transform="translate(%d %d) scale(2.2)" stroke="#000" fill="none" stroke-width="1.4" stroke-linecap="round"><path stroke-width=".5" d="M0 0h10v10h-10z"/><path%s d="M0 0%s"/></g>'):format(x, yy, mark(k), one[k] or 'h10v10h-10z'))
      U.text(g, x + 32, yy + 1, U.fit(thread(c, k), 170) .. ', ' .. n[k])
      k2 = k2 + 1
    end
  end
  y = y + (k2 + 2) // 3 * 32 + 6
  local o = {}
  for _, ct in ipairs({ 11, 14, 16, 18 }) do o[#o + 1] = ('%d count: %.1f x %.1f in'):format(ct, dw / ct, dh / ct) end
  if all > 0 then U.text(g, 50, y, U.n(all, 'stitch', 'stitches') .. '. Finished size on ' .. table.concat(o, ', ')) end
  U.export('stitchchart', U.safe(c.meta.name) .. '.html', U.page_html(c.meta.name, g:done(), w, h))
end

------------------------------------------------------------------ examples of our own

local EXAMPLES = {
  { 'Toadstool', { 'Red', 'White', 'Moss green', '', 'Cream', '', '', '' }, {
    '.......11111.......', '.....111111111.....', '....11221111111....', '...1122221112211...', '..111222211222211..', '..111122111222211..', '.11111111111221111.',
    '.12211111111111111.', '1122211122111112211', '1122111222211122211', '1111111122111111111', '.11111111111111111.', '...5555555555555...', '......5555555......', '......5555555......',
    '......5555555......', '......5555555..3...', '..3...5555555.33...', '..33.555555555.3.3.', '3.3335555555553333.', '3333333333333333333' } },
  { 'Night window', { '', 'Midnight blue', 'Frame brown', '', 'Gold', '', '', '' }, {
    '3333333333333333333', '3222222223222222223', '3222522223222255223', '3225552223222552223', '3222522223225522223', '3222222223225522223', '3222222223225522223', '3222222523222552223',
    '3222222223222255223', '3333333333333333333', '3222222223222222223', '3252222223222225223', '3222222223222222223', '3222225223252222223', '3222255523222222223', '3222225223222222223',
    '3222222223222252223', '3222222223222222223', '3333333333333333333', '.33333333333333333.' } },
  { 'Leafy border', { '', 'Berry', '', 'Leaf green', '', '', 'Stem green', '' }, {
    '....44......44......44..', '...4444....4444....4444.', '...4444....4444....4444.', '....444.....444.....444.', '.22...7..22...7..22...7.', '2222..77222..77222..77..', '.22.77..77.77..77.77..77',
    '..77.....77.....77......', '.7......7.......7.......', '7..444.7...444.7...444..', '...4444....4444....4444.', '...4444....4444....4444.', '....44......44......44..' } },
}

------------------------------------------------------------------ making and opening

local function view_size()
  local z = zoom
  return z, math.min(ch.w, 440 // z), math.min(ch.h, 480 // z)
end
local function clamp()
  local _, c, r = view_size()
  vx, vy = math.max(0, math.min(ch.w - c, vx)), math.max(0, math.min(ch.h - r, vy))
end
local function open(m, screen)
  ch = load_chart(m); undo, live, vx, vy = {}, nil, 0, 0
  zoom = 440 // math.max(ch.w, ch.h * 440 // 480) >= 20 and math.max(20, math.min(40, 440 // math.max(ch.w, ch.h * 440 // 480))) or 30
  if screen then U.go(screen) end
end
local function new_id() local id = 0; for _, c in ipairs(list) do id = math.max(id, c.id) end return id + 1 end
local function create(name, w, h, rows, names)
  local m = { id = new_id(), name = name ~= '' and name or 'Untitled chart', day = U.today() }
  ch = { meta = m, w = w, h = h, rows = rows or {}, names = names or {}, done = ('0'):rep(h), row = 1 }
  if not rows then for y = 1, h do ch.rows[y] = ('.'):rep(w) end end
  for i = 1, 8 do ch.names[i] = ch.names[i] or '' end
  table.insert(list, 1, m); save_list(); save(); U.page.home = 1
  U.home(); open(m, 'chart')
end
local function sizes(s) local a, b = s:match('^%s*(%d+)%D+(%d+)%s*$'); a, b = tonumber(a), tonumber(b); if a and a >= 5 and a <= MAXW and b >= 5 and b <= MAXH then return a, b end end
local BAD = 'Write it like 30 x 45: squares across, then squares down. From 5 up to ' .. MAXW .. ' across and ' .. MAXH .. ' down.'

------------------------------------------------------------------ changing cells

local function cell(x, y) return ch.rows[y]:sub(x, x) end
local function put1(x, y, c)
  if x < 1 or y < 1 or x > ch.w or y > ch.h then return end
  local s = ch.rows[y]
  if s:sub(x, x) ~= c then ch.rows[y] = s:sub(1, x - 1) .. c .. s:sub(x + 1); ch.map = nil end
end
local function put(x, y, c)
  put1(x, y, c)
  if mirror >= 2 then put1(ch.w + 1 - x, y, c) end
  if mirror == 3 then put1(x, ch.h + 1 - y, c); put1(ch.w + 1 - x, ch.h + 1 - y, c) end
end
local function keep(before)
  for y = 1, #before do if before[y] ~= ch.rows[y] then undo[#undo + 1] = before; if #undo > 20 then table.remove(undo, 1) end; save(); return end end
end
local function snap() local o = {}; for i, s in ipairs(ch.rows) do o[i] = s end return o end
local function pour(x, y, c)
  local from = cell(x, y)
  if from == c then return end
  local todo = { { x, y } }
  while #todo > 0 do
    local q = table.remove(todo)
    local px, py = q[1], q[2]
    if cell(px, py) == from then
      local a, b = px, px
      while a > 1 and cell(a - 1, py) == from do a = a - 1 end
      while b < ch.w and cell(b + 1, py) == from do b = b + 1 end
      local s = ch.rows[py]
      ch.rows[py] = s:sub(1, a - 1) .. c:rep(b - a + 1) .. s:sub(b + 1)
      for _, ny in ipairs({ py - 1, py + 1 }) do
        if ny >= 1 and ny <= ch.h then
          local r, i = ch.rows[ny], a
          while i <= b do if r:sub(i, i) == from then todo[#todo + 1] = { i, ny }; while i <= b and r:sub(i, i) == from do i = i + 1 end else i = i + 1 end end
        end
      end
    end
  end
  ch.map = nil
end

------------------------------------------------------------------ screens

local S = {}
local function hoop(gg, cx, cy)
  local rows = EXAMPLES[1][3]
  gg:circle(cx, cy, 142, { line_width = 4 }); gg:circle(cx, cy, 128, { line_width = 2 })
  gg:rect(cx - 16, cy - 164, 32, 24, { fill = true, color = 0 }); gg:rect(cx - 16, cy - 164, 32, 24, { line_width = 3, radius = 4 }); gg:line(cx, cy - 164, cx, cy - 142, { line_width = 2 })
  for y, r in ipairs(rows) do for _, q in ipairs(runs(r)) do if q[2] > 0 then symbol(gg, q[2], cx - 85 + (q[3] - 1) * 9, cy - 96 + (y - 1) * 9, 9, q[1]) end end end
end
function S.home(gg)
  U.head(gg, 'Stitch Chart', #list == 0 and 'Draw a chart, then stitch it row by row' or U.n(#list, 'chart'))
  if #list == 0 then U.mid(gg, function(gg)
    hoop(gg, W // 2, 262)
    U.para(gg, 36, 440, W - 72, 'Tap squares to fill them, name your threads, and let the reader keep your place while your hands are busy.', 'medium')
    U.btn(gg, 40, 590, W - 80, 60, 'Start from an example', function() U.go('examples') end)
  end) end
  local a, b = U.pager(gg, 'home', #list, 5, 672)
  for i = a, b do
    local m, y = list[i], 78 + (i - a) * 118
    if not m.c then local c = load_chart(m); small(c, 140); m.c = { w = c.w, h = c.h, map = c.map, done = ticked(c), busy = busy(c) } end
    gg:rect(12, y, W - 24, 108, { line_width = 2, radius = 10 })
    draw_small(gg, m.c, 24, y + 10, 88, 88, 140)
    U.text(gg, 132, y + 14, U.fit(m.name, W - 160, 'medium'), 'medium')
    U.text(gg, 132, y + 46, m.c.w .. ' x ' .. m.c.h .. ', ' .. U.date(m.day))
    U.text(gg, 132, y + 72, m.c.done == 0 and 'Not started yet' or m.c.done >= m.c.busy and 'All stitched' or m.c.done .. ' of ' .. m.c.busy .. ' rows stitched')
    U.hit(12, y, W - 24, 108, function() m.c = nil; open(m, 'chart') end)
  end
  U.bar(gg, { { '+ New chart', function() U.go('new') end, { on = true } }, #list > 0 and { 'Examples', function() U.go('examples') end } or nil })
end
function S.new(gg)
  U.head(gg, 'New chart', 'How many squares?')
  local function named(w, h) U.ask('Name your chart', '', function(s) create(s, w, h) end, 40) end
  for i, z in ipairs({ { 20, 20 }, { 30, 30 }, { 40, 40 }, { 60, 20 }, { 40, 60 }, { 60, 80 } }) do
    local x, y = 12 + ((i - 1) % 2) * 232, 84 + ((i - 1) // 2) * 178
    gg:rect(x, y, 224, 168, { line_width = 2, radius = 10 })
    local s = 1.4
    local w, h = math.floor(z[1] * s), math.floor(z[2] * s)
    local px, py = x + (224 - w) // 2, y + 66 - h // 2
    gg:rect(px, py, w, h, { line_width = 2, radius = 1 })
    for k = 10, z[1] - 1, 10 do gg:line(px + math.floor(k * s), py, px + math.floor(k * s), py + h) end
    for k = 10, z[2] - 1, 10 do gg:line(px, py + math.floor(k * s), px + w, py + math.floor(k * s)) end
    U.center(gg, x, 224, y + 134, z[1] .. ' x ' .. z[2], 'medium')
    U.hit(x, y, 224, 168, function() named(z[1], z[2]) end)
  end
  U.btn(gg, 12, 626, W - 24, 56, 'Another size', function() U.ask('Squares across x down', '30 x 45', function(s) local w, h = sizes(s); if w then U.ask('Name your chart', '', function(n) create(n, w, h) end, 40) else U.say('I did not get that size', BAD) end end, 12) end)
  U.bar(gg, { { 'Back', U.back } })
end
function S.examples(gg)
  U.head(gg, 'Examples', 'A copy is yours to change')
  for i, e in ipairs(EXAMPLES) do
    local y = 84 + (i - 1) * 212
    gg:rect(12, y, W - 24, 202, { line_width = 2, radius = 10 })
    e.c = e.c or { rows = e[3], w = #e[3][1], h = #e[3] }
    local z = 8
    local ox, oy = 118 - e.c.w * z // 2, y + 101 - e.c.h * z // 2
    for r, s in ipairs(e[3]) do for _, q in ipairs(runs(s)) do if q[2] > 0 then symbol(gg, q[2], ox + (q[3] - 1) * z, oy + (r - 1) * z, z, q[1]) end end end
    U.text(gg, 236, y + 60, e[1], 'medium'); U.text(gg, 236, y + 94, e.c.w .. ' x ' .. e.c.h .. ' squares')
    U.hit(12, y, W - 24, 202, function() local r, n = {}, {}; for k, s in ipairs(e[3]) do r[k] = s end; for k, s in ipairs(e[2]) do n[k] = s end; create(e[1], e.c.w, e.c.h, r, n) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end

local GX, GY = 20, 14
local function grid(gg)
  local z, c, r = view_size()
  local gx, gy = GX + (440 - c * z) // 2, GY + (480 - r * z) // 2
  for y = 1, r do
    for _, q in ipairs(runs(ch.rows[vy + y]:sub(vx + 1, vx + c))) do if q[2] > 0 then symbol(gg, q[2], gx + (q[3] - 1) * z, gy + (y - 1) * z, z, q[1]) end end
  end
  for i = 0, c do gg:line(gx + i * z, gy, gx + i * z, gy + r * z, { line_width = ((vx + i) % 10 == 0 or vx + i == ch.w) and 3 or 1 }) end
  for i = 0, r do gg:line(gx, gy + i * z, gx + c * z, gy + i * z, { line_width = ((vy + i) % 10 == 0 or vy + i == ch.h) and 3 or 1 }) end
  return gx, gy, z, c, r
end
local box = {}                          -- where the grid and the little map are, for the finger
function S.chart(gg)
  clamp()
  local gx, gy, z, c, r = grid(gg)
  box = { gx = gx, gy = gy, z = z, c = c, r = r }
  local mx, my, ms = draw_small(gg, ch, 14, 510, 124, 158, 170)
  box.mx, box.my, box.ms = mx, my, ms
  if c < ch.w or r < ch.h then
    local x1, y1, w1, h1 = mx + math.floor(vx * ms), my + math.floor(vy * ms), math.floor(c * ms), math.floor(r * ms)
    gg:rect(x1 - 1, y1 - 1, w1 + 2, h1 + 2, { line_width = 1, color = 0, radius = 1 }); gg:rect(x1 - 3, y1 - 3, w1 + 6, h1 + 6, { line_width = 3, radius = 2 })
  end
  for k = 1, 8 do
    local x, y = 150 + ((k - 1) % 4) * 80, 506 + ((k - 1) // 4) * 54
    gg:rect(x, y, 74, 48, { line_width = k == sym and 4 or 1, radius = 8 }); chip(gg, k, x + 23, y + 10, 28)
    U.hit(x, y, 74, 48, function() sym = k; if tool == 'erase' then tool = 'draw' end end)
  end
  U.btn(gg, 150, 616, 314, 48, 'Thread: ' .. (ch.names[sym] ~= '' and U.fit(ch.names[sym], 160) or 'tap to name it'), function() U.ask('Which thread is ' .. NAMES[sym] .. '?', ch.names[sym], function(s) ch.names[sym] = s; save() end, 30) end, { font = 'small' })
  local w = 86
  local t = { { 'Draw', function() tool = 'draw' end, { on = tool == 'draw' } }, { 'Pour', function() tool = 'pour' end, { on = tool == 'pour' } }, { 'Eraser', function() tool = 'erase' end, { on = tool == 'erase' } },
    { 'Undo', function() ch.rows = table.remove(undo); ch.map = nil; save() end, { off = #undo == 0 } }, { zoom < 40 and 'Closer' or 'Wider', function() local cx, cy = vx + c // 2, vy + r // 2; zoom = zoom < 30 and 30 or zoom < 40 and 40 or 20; local _, c2, r2 = view_size(); vx, vy = cx - c2 // 2, cy - r2 // 2 end } }
  for i, b in ipairs(t) do local o = b[3] or {}; o.font = 'small'; U.btn(gg, 12 + (i - 1) * (w + 7), 676, w, 48, b[1], b[2], o) end
  U.bar(gg, { { 'Done', U.back }, { 'Stitch it', function()
      if busy(ch) == 0 then U.say('The chart is still empty', 'Fill some squares first.'); return end
      while not ch.rows[ch.row]:find('[1-8]') do ch.row = ch.row % ch.h + 1 end
      U.page.runs = 1; U.go('stitch') end, { on = true } }, { 'More', function()
    U.menu(ch.meta.name, {
      { MIRROR[mirror], function() mirror = mirror % 3 + 1; U.say(MIRROR[mirror], mirror == 1 and 'You draw only where you touch.' or mirror == 2 and 'What you draw on one side appears on the other.' or 'What you draw appears in all four corners.') end },
      { 'Copy the left half over', function()
        local old, half = snap(), ch.w // 2
        for y, s in ipairs(ch.rows) do ch.rows[y] = s:sub(1, ch.w - half) .. s:sub(1, half):reverse() end
        ch.map = nil; keep(old) end },
      { 'Size and threads', function() U.go('info') end },
      { 'Print it', print_chart },
      { 'Change the size', function() U.ask('Squares across x down', ch.w .. ' x ' .. ch.h, function(s)
        local nw, nh = sizes(s)
        if not nw then U.say('I did not get that size', BAD); return end
        local lost = false
        for y, q in ipairs(ch.rows) do if (y > nh and q or q:sub(nw + 1)):find('[1-8]') then lost = true end end
        local function go()
          for y = 1, math.max(nh, ch.h) do ch.rows[y] = y <= nh and ((ch.rows[y] or '') .. ('.'):rep(nw)):sub(1, nw) or nil end
          ch.w, ch.h, ch.map, undo = nw, nh, nil, {}
          ch.done = (ch.done .. ('0'):rep(nh)):sub(1, nh); ch.row = math.min(nh, ch.row); save()
        end
        if lost then U.sure('Cut some stitches off?', 'There are stitches outside the new size, on the right or at the bottom. This cannot be undone.', 'Cut them off', go) else go() end end, 12) end },
      { 'Rename', function() U.ask('New name', ch.meta.name, function(s) if s ~= '' then ch.meta.name = s; save_list() end end, 40) end },
      { 'Delete', function() U.sure('Delete ' .. ch.meta.name .. '?', 'This cannot be undone.', 'Delete', function()
        U.remove(file(ch.meta)); for i, m in ipairs(list) do if m == ch.meta then table.remove(list, i) break end end; save_list(); U.home() end) end },
    }) end } })
end

function S.stitch(gg)
  local y0 = ch.row
  local s = ch.rows[y0]
  local rs = runs(s)
  local did = ch.done:sub(y0, y0) == '1'
  U.text(gg, 14, 10, 'Row ' .. y0 .. ' of ' .. ch.h, 'large')
  U.text(gg, 14, 46, ticked(ch) .. ' of ' .. busy(ch) .. ' rows ticked')
  local mx, my, ms = draw_small(gg, ch, 366, 12, 100, 100, 120)
  local ly = my + math.floor((y0 - 0.5) * ms)
  gg:line(mx - 14, ly, mx - 4, ly, { line_width = 5 }); gg:line(mx + math.floor(ch.w * ms) + 4, ly, mx + math.floor(ch.w * ms) + 12, ly, { line_width = 5 })
  if did then gg:polyline({ 252, 30, 264, 42, 288, 14 }, { line_width = 5 }); U.text(gg, 246, 50, 'done') end
  -- the row itself, 10 to 20 squares to a line
  local per = ch.w <= 12 and ch.w or ch.w <= 30 and 10 or 20
  local z = math.min(44, 440 // per)
  local y = 128
  for from = 0, ch.w - 1, per do
    local n = math.min(per, ch.w - from)
    local x = ch.w <= per and (W - n * z) // 2 or 20
    if ch.w > per then U.text(gg, x, y, from + 1 .. ' to ' .. from + n); y = y + 22 end
    for _, q in ipairs(runs(s:sub(from + 1, from + n))) do if q[2] > 0 then symbol(gg, q[2], x + (q[3] - 1) * z, y, z, q[1]) end end
    for i = 0, n do gg:line(x + i * z, y, x + i * z, y + z, { line_width = (from + i) % 10 == 0 and 3 or 1 }) end
    gg:line(x, y, x + n * z, y, { line_width = 2 }); gg:line(x, y + z, x + n * z, y + z, { line_width = 2 })
    y = y + z + 8
  end
  y = y + 6
  local rowsfit = (668 - y) // 62
  local more = #rs > rowsfit * 3
  if more then rowsfit = (668 - 50 - y) // 62 end
  local a, b = U.pager(gg, 'runs', #rs, rowsfit * 3, more and 620 or nil)
  if #rs == 0 then U.center(gg, 0, W, y + 60, 'Nothing to stitch in this row', 'medium') end
  for i = a, b do
    local q = rs[i]
    local x, yy = 12 + ((i - a) % 3) * 154, y + ((i - a) // 3) * 62
    gg:rect(x, yy, 148, 54, { line_width = q[2] > 0 and 2 or 1, radius = 9 })
    U.text(gg, x + 10, yy + 13, tostring(q[1]), 'large')
    if q[2] > 0 then chip(gg, q[2], x + 46, yy + 12, 28); U.text(gg, x + 82, yy + 17, U.fit(ch.names[q[2]] ~= '' and ch.names[q[2]] or 'of ' .. NAMES[q[2]], 64)) else U.text(gg, x + 46, yy + 17, 'empty') end
  end
  local function to(d) ch.row = math.max(1, math.min(ch.h, ch.row + d)); U.page.runs = 1; save() end
  U.btn(gg, 12, 674, 104, 54, '<', function() to(-1) end, { off = y0 == 1 }); U.btn(gg, W - 116, 674, 104, 54, '>', function() to(1) end, { off = y0 == ch.h })
  U.btn(gg, 124, 674, W - 248, 54, did and 'Not done after all' or 'Row done', function()
    ch.done = ch.done:sub(1, y0 - 1) .. (did and '0' or '1') .. ch.done:sub(y0 + 1)
    U.page.runs = 1
    if not did then
      local n = nil
      for k = 1, ch.h - 1 do local r = (y0 - 1 + k) % ch.h + 1; if ch.done:sub(r, r) == '0' and ch.rows[r]:find('[1-8]') then n = r break end end
      if n then ch.row = n else U.say('That was the last row', 'The whole of ' .. ch.meta.name .. ' is stitched.') end
    end
    save()
  end, { on = not did })
  U.bar(gg, { { 'Back', U.back }, { 'Rows', function() U.go('rows') end }, { 'Threads', function() U.go('info') end } })
end
function S.rows(gg)
  U.head(gg, 'Rows', 'Tap a row to go to it. Black rows are done.')
  local a, b = U.pager(gg, 'rows', ch.h, 48, 680)
  for i = a, b do
    local x, y = 12 + ((i - a) % 6) * 77, 84 + ((i - a) // 6) * 73
    U.btn(gg, x, y, 71, 54, tostring(i), function() ch.row = i; U.page.runs = 1; save(); U.back() end, { on = ch.done:sub(i, i) == '1' })
    if i == ch.row then gg:line(x + 14, y + 60, x + 57, y + 60, { line_width = 4 }) end
  end
  U.bar(gg, { { 'Back', U.back }, { 'Start over', function() U.sure('Take all the ticks away?', 'The chart itself stays.', 'Start over', function() ch.done, ch.row = ('0'):rep(ch.h), 1; save() end) end, { off = ticked(ch) == 0 } } })
end
function S.info(gg)
  local n, all, dw, dh = counts(ch)
  U.head(gg, ch.meta.name, all == 0 and 'Nothing drawn yet' or U.n(all, 'stitch', 'stitches') .. ', ' .. dw .. ' across and ' .. dh .. ' down')
  U.text(gg, 14, 84, 'Threads', 'medium')
  for k = 1, 8 do
    local x, y = 12 + ((k - 1) % 2) * 232, 116 + ((k - 1) // 2) * 66
    gg:rect(x, y, 224, 58, { line_width = n[k] > 0 and 2 or 1, radius = 9 }); chip(gg, k, x + 12, y + 14, 28)
    U.text(gg, x + 54, y + 8, U.fit(ch.names[k] ~= '' and ch.names[k] or 'no name yet', 160)); U.text(gg, x + 54, y + 31, U.n(n[k], 'stitch', 'stitches'))
    U.hit(x, y, 224, 58, function() U.ask('Which thread is ' .. NAMES[k] .. '?', ch.names[k], function(s) ch.names[k] = s; save() end, 30) end)
  end
  U.text(gg, 14, 396, 'Finished size', 'medium')
  for i, ct in ipairs({ 11, 14, 16, 18 }) do
    local y = 430 + (i - 1) * 50
    gg:line(14, y + 46, W - 14, y + 46)
    for a = 0, 3 do for b = 0, 3 do local d = ({ [11] = 11, [14] = 9, [16] = 8, [18] = 7 })[ct]; gg:rect(20 + a * d, y + 1 + b * d, d - 2, d - 2, { fill = true }) end end
    U.text(gg, 76, y + 12, ct .. ' count')
    U.text(gg, 186, y + 12, ('%.1f x %.1f in'):format(dw / ct, dh / ct)); U.right(gg, W - 16, y + 12, ('%.1f x %.1f cm'):format(dw / ct * 2.54, dh / ct * 2.54))
  end
  U.para(gg, 14, 644, W - 28, 'This is the stitched part only, one stitch to each square of the cloth. Cut the cloth larger, about 3 in (8 cm) more on every side.')
  U.bar(gg, { { 'Back', U.back }, { 'Print it', print_chart } })
end

------------------------------------------------------------------ the finger on the grid

local function line_to(x, y)
  local c = tool == 'erase' and '.' or tostring(sym)
  local x0, y0 = live.x or x, live.y or y
  local n = math.max(math.abs(x - x0), math.abs(y - y0), 1)
  for i = 0, n do put(math.floor(x0 + (x - x0) * i / n + 0.5), math.floor(y0 + (y - y0) * i / n + 0.5), c) end
  live.x, live.y = x, y
end
local function pointer(ev)
  if U.cur ~= 'chart' or not ch or not box.gx then return false end
  local px, py = math.floor(ev.x or 0), math.floor(ev.y or 0)
  local x, y = vx + (px - box.gx) // box.z + 1, vy + (py - box.gy) // box.z + 1
  local inside = px >= box.gx and py >= box.gy and px < box.gx + box.c * box.z and py < box.gy + box.r * box.z
  if ev.phase == 'down' then
    live = nil
    if inside then live = { old = snap() }; if tool ~= 'pour' then line_to(x, y) end; return true end
    if px < 146 and py > 500 and py < 672 then live = { map = true }; return true end
    return false
  end
  if not live then return false end
  if live.map then
    if ev.phase == 'up' then
      vx, vy = math.floor((px - box.mx) / box.ms - box.c / 2 + 0.5), math.floor((py - box.my) / box.ms - box.r / 2 + 0.5)
      live = nil
    end
    return true
  end
  if tool == 'pour' then if ev.phase == 'up' then if inside then pour(x, y, tostring(sym)) end; local o = live.old; live = nil; keep(o) end
  else
    line_to(math.max(vx + 1, math.min(vx + box.c, x)), math.max(vy + 1, math.min(vy + box.r, y)))
    if ev.phase == 'up' then local o = live.old; live = nil; keep(o) end
  end
  return true
end
U.run(S, { load = function() list = {}; for _, f in ipairs(U.rows('charts.txt')) do list[#list + 1] = { id = tonumber(f[1]) or 0, name = f[2], day = tonumber(f[3]) or 0 } end end,
  pointer = pointer, leave = function() if live and live.old then local o = live.old; live = nil; keep(o) end end,
  turn = function(d)
    if U.cur == 'chart' then local _, _, r = view_size(); vy = vy + d * math.max(1, r - 2); clamp(); return true end
    if U.cur == 'stitch' and not (U.turning and U.page.runs + d >= 1 and U.page.runs + d <= U.turning[2]) then ch.row = math.max(1, math.min(ch.h, ch.row + d)); U.page.runs = 1; save(); return true end
  end })
if rawget(_G, '__TEST') then __TEST.api.chart = function() return ch end; __TEST.api.runs = runs; __TEST.api.counts = counts end
