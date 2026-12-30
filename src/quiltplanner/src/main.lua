-- Quilt Planner (MIT): twelve old blocks in one-bit cloth, laid out in rows, with the finished size, the
-- fabric to buy and what to cut. calc.lua does the sums, pics.lua the cloth. A quilt is one line of quilts.txt.
local U = require('ui')
local C = require('calc')
local P = require('pics')
local W, H = kit.W, kit.H
local list, q = {}, nil
local RULES = { { 'same', 'All the same way' }, { 'turn', 'Every other one turned' }, { 'spin', 'Spinning in fours' }, { 'rows', 'Every other row turned' }, { 'hand', 'Turned by hand' } }
local FIELDS = { 'id', 'name', 'day', 'block', 'u', 'cols', 'rows', 'map', 'plain', 'border', 'bfab', 'binding', 'backing', 'rule', 'hand', 'cloth', 'n1', 'n2', 'n3', 'n4' }
local NUM = { id = 1, day = 1, u = 1, cols = 1, rows = 1, plain = 1, border = 1, bfab = 1, binding = 1 }

local function digits(t) return table.concat(t) end
local function undigits(s) local t = {}; for d in s:gmatch('%d') do t[#t + 1] = tonumber(d) end return t end
local function save()
  local r = {}
  for i, k in ipairs(list) do
    r[i] = { n = #FIELDS }
    for j, f in ipairs(FIELDS) do local v = k[f]; r[i][j] = type(v) == 'table' and digits(v) or type(v) == 'boolean' and (v and '1' or '0') or v end
  end
  U.save('quilts.txt', r)
end
local function load()
  list = {}
  for _, f in ipairs(U.rows('quilts.txt')) do
    local k = {}
    for j, n in ipairs(FIELDS) do local v = f[j] or ''; k[n] = NUM[n] and (tonumber(v) or 0) or v end
    k.map, k.cloth, k.backing = undigits(k.map), undigits(k.cloth), k.backing == '1'
    if C.BLOCK[k.block] and #k.map == 3 and #k.cloth == 4 then list[#list + 1] = k end
  end
end
local function fabric(i) return q['n' .. i] ~= '' and q['n' .. i] or 'Fabric ' .. i end
local function rot(k, r, c)             -- quarter turns of the block in row r, column c (from 0)
  if k.rule == 'turn' then return (r + c) % 2 elseif k.rule == 'spin' then return ({ [0] = 0, 1, 3, 2 })[(r % 2) * 2 + c % 2] elseif k.rule == 'rows' then return r % 2 * 2
  elseif k.rule == 'hand' then local i = r * 10 + c + 1; return tonumber(k.hand:sub(i, i)) or 0 end
  return 0
end

------------------------------------------------------------------ pictures: at most eight are kept decoded

local live, want, n_live = {}, {}, 0
local function drop(all) for key, im in pairs(live) do if all or not want[key] then if im then pcall(function() im:release() end); n_live = n_live - 1 end; live[key] = nil end end end
local function image(key, make)
  want[key] = true
  if live[key] == nil then
    if n_live >= 7 then drop(false) end
    local ok, im = pcall(function() return ctx.image:decode(ctx.base64:decode(make())) end)
    live[key] = ok and im or false
    if live[key] then n_live = n_live + 1 end
  end
  return live[key]
end
local function cloths(k, map) local o = {}; for r = 1, 3 do o[r] = k.cloth[map[r]] end return o end
local function draw_block(gg, k, id, x, y, w, turn)
  local n, map = C.BLOCK[id][3], k.map
  local cl = cloths(k, map)
  local im = image('b' .. id .. digits(cl) .. '.' .. turn .. '.' .. w, function() return P.block(P.turn(C.shapes(id), n, turn), n, w, cl) end)
  if im then gg:image(im, x, y, { w = w, h = w }); return end
  for _, s in ipairs(P.turn(C.shapes(id), n, turn)) do  -- no pictures here: black shapes for the dark cloths
    if P.CLOTH[cl[s[1]]][3] then
      local p = {}
      for i = 2, #s do p[#p + 1] = (i % 2 == 0 and x or y) + math.floor(s[i] * w / n) end
      gg:polygon(p, { fill = true })
    end
  end
end
local function draw_flat(gg, cloth, x, y, w, h)
  if w < 1 or h < 1 then return end
  local im = image('f' .. cloth .. '.' .. w .. 'x' .. h, function() return P.flat(w, h, cloth) end)
  if im then gg:image(im, x, y, { w = w, h = h }) elseif P.CLOTH[cloth][3] then gg:rect(x, y, w, h, { fill = true }) end
end
-- the whole quilt inside a box; returns where its blocks are
local function draw_quilt(gg, k, bx, by, bw, bh)
  local bd = k.border / (C.BLOCK[k.block][3] * k.u)
  local w = math.floor(math.min(bw / (k.cols + 2 * bd), bh / (k.rows + 2 * bd), 150))
  local b = math.floor(bd * w + 0.5)
  local tw, th = w * k.cols + 2 * b, w * k.rows + 2 * b
  local x, y = bx + (bw - tw) // 2, by + (bh - th) // 2
  if b > 0 then
    local cl = k.cloth[k.bfab]
    draw_flat(gg, cl, x, y, tw, b); draw_flat(gg, cl, x, y + th - b, tw, b); draw_flat(gg, cl, x, y + b, b, th - 2 * b); draw_flat(gg, cl, x + tw - b, y + b, b, th - 2 * b)
  end
  for r = 0, k.rows - 1 do for c = 0, k.cols - 1 do
    local px, py = x + b + c * w, y + b + r * w
    if C.plain_at(k, r, c) then draw_flat(gg, k.cloth[k.plain], px, py, w, w) else draw_block(gg, k, k.block, px, py, w, rot(k, r, c)) end
  end end
  for c = 0, k.cols do gg:line(x + b + c * w, y + b, x + b + c * w, y + th - b) end
  for r = 0, k.rows do gg:line(x + b, y + b + r * w, x + tw - b, y + b + r * w) end
  gg:rect(x - 2, y - 2, tw + 4, th + 4, { line_width = 3, radius = 2 })
  return x + b, y + b, w
end

------------------------------------------------------------------ the plan in words

local function size_text(a, b) return C.frac(a) .. ' x ' .. C.frac(b) .. ' in' end
local function cut_text(c)
  if c.kind == 'border' or c.kind == 'binding' then return U.n(c.strips, 'strip') .. ' ' .. C.frac(c.high) .. ' in wide, for the ' .. c.kind end
  local shape = c.a == c.b and U.n(c.cut, 'square') .. ' of ' .. C.frac(c.a) .. ' in' or c.cut .. ' pieces ' .. size_text(c.b, c.a)
  return shape
end
local function cut_note(c)
  local cm = c.a == c.b and C.cm(c.a) .. ' cm' or C.cm(c.b) .. ' x ' .. C.cm(c.a) .. ' cm'
  if c.kind == 'border' then return C.cm(c.high) .. ' cm wide. Join them, then cut the four sides.' end
  if c.kind == 'binding' then return C.cm(c.high) .. ' cm wide. Join them on the slant.' end
  local s = cm .. ', from ' .. U.n(c.strips, 'strip') .. ' ' .. C.frac(c.high) .. ' in high'
  if c.kind == 'half' then s = cm .. '. Cut corner to corner: ' .. c.cut * 2 .. ' triangles' .. (c.cut * 2 > c.n and ', ' .. c.n .. ' used' or '')
  elseif c.kind == 'quarter' then s = cm .. '. Cut on both diagonals: ' .. c.cut * 4 .. ' triangles' .. (c.cut * 4 > c.n and ', ' .. c.n .. ' used' or '') end
  return s
end
local NOTES = { 'Seams are 1/4 in (6 mm) and are already in every size here.', 'Cloth is counted as 42 in (107 cm) of usable width, cut in strips across it, with a new strip for each size.',
  'Yards are rounded up to the next eighth, metres to the next 10 cm. Nothing is added for shrinking or slips, so buy a little more.' }
local function border_text(pl) return 'Border sides 2 x ' .. C.frac(pl.side) .. ' in, then top and bottom 2 x ' .. C.frac(pl.top) .. ' in. Measure your quilt first.' end

local function print_plan()
  local pl = C.plan(q)
  local g = U.svg()
  local n, bd = C.BLOCK[q.block][3], q.border / (C.BLOCK[q.block][3] * q.u)
  g:text(50, 34, q.name, { font = kit.font('large') })
  U.text(g, 50, 70, C.BLOCK[q.block][2] .. ', ' .. q.cols .. ' x ' .. q.rows .. ' blocks of ' .. C.frac(pl.block) .. ' in. Finished: ' .. size_text(pl.w, pl.h) .. ' (' .. C.cm(pl.w) .. ' x ' .. C.cm(pl.h) .. ' cm)')
  local defs = { '<defs>' }
  for i = 1, 4 do
    local d = {}
    for y = 0, 7 do for x = 0, 7 do if P.bit(q.cloth[i], x, y) == 1 then d[#d + 1] = 'M' .. x .. ' ' .. y .. 'h1v1h-1z' end end end
    defs[#defs + 1] = '<pattern id="f' .. i .. '" width="8" height="8" patternUnits="userSpaceOnUse"><rect width="8" height="8" fill="#fff"/><path d="' .. table.concat(d) .. '"/></pattern>'
  end
  local w = math.floor(math.min(560 / (q.cols + 2 * bd), 560 / (q.rows + 2 * bd), 160))
  w = w // (2 * n) * 2 * n                              -- every corner on a whole pixel
  g:raw(table.concat(defs) .. '</defs>')
  local b = math.floor(bd * w + 0.5)
  local tw, th = w * q.cols + 2 * b, w * q.rows + 2 * b
  local x0, y0 = 50, 110
  g:raw(('<rect x="%d" y="%d" width="%d" height="%d" fill="url(#f%d)" stroke="#000" stroke-width="3"/>'):format(x0, y0, tw, th, q.bfab))
  local turned = {}
  for t = 0, 3 do turned[t] = P.turn(C.shapes(q.block), n, t) end
  for f = 1, 4 do                                       -- one path for each fabric, so that it prints quickly
    g:raw('<path stroke="#000" stroke-width=".8" stroke-linejoin="round" fill="url(#f' .. f .. ')" d="')
    for r = 0, q.rows - 1 do
      local o = {}
      for c = 0, q.cols - 1 do
        local x, y = x0 + b + c * w, y0 + b + r * w
        if C.plain_at(q, r, c) then if q.plain == f then o[#o + 1] = 'M' .. x .. ' ' .. y .. 'h' .. w .. 'v' .. w .. 'h-' .. w .. 'z' end
        else
          for _, s in ipairs(turned[rot(q, r, c)]) do
            if q.map[s[1]] == f then
              o[#o + 1] = 'M'
              for i = 2, #s do o[#o + 1] = (i > 2 and ' ' or '') .. math.floor((i % 2 == 0 and x or y) + s[i] * w / n + 0.5) end
              o[#o + 1] = 'z'
            end
          end
        end
      end
      if #o > 0 then g:raw(table.concat(o)) end
    end
    g:raw('"/>')
  end
  local y = 116
  U.text(g, 650, y, 'Buy', 'large'); y = y + 44
  for i = 1, 4 do
    if #pl.fabrics[i].cuts > 0 then
      g:raw(('<rect x="650" y="%d" width="50" height="42" fill="url(#f%d)" stroke="#000" stroke-width="2"/>'):format(y, i))
      U.text(g, 714, y - 2, U.fit(fabric(i), 240, 'medium'), 'medium'); U.text(g, 714, y + 24, C.yards(pl.fabrics[i].eighths) .. ' or ' .. C.m(pl.fabrics[i].metres)); y = y + 60
    end
  end
  if pl.backing then
    local k = pl.backing
    U.text(g, 650, y, 'Backing', 'medium'); U.text(g, 650, y + 28, C.yards(k.eighths) .. ' or ' .. C.m(k.metres)); y = y + 54
    U.para(g, 650, y, 300, U.n(k.panels, 'length') .. ' of ' .. C.frac(k.long) .. ' in, for ' .. size_text(k.w, k.h) .. '. Wadding: the same size.')
  end
  y = math.max(110 + th + 30, 560)
  U.text(g, 50, y, 'Cut', 'large'); y = y + 44
  local top, col, low = y, 0, y
  for i = 1, 4 do
    local e = pl.fabrics[i]
    if #e.cuts > 0 then
      local need = 34 + #e.cuts * 56
      if col == 0 and y > top and y + need > 1230 then col, y = 1, top end
      local x = 50 + col * 460
      g:raw(('<rect x="%d" y="%d" width="24" height="24" fill="url(#f%d)" stroke="#000" stroke-width="2"/>'):format(x, y, i))
      U.text(g, x + 34, y, U.fit(fabric(i), 380, 'medium'), 'medium'); y = y + 34
      for _, c in ipairs(e.cuts) do g:rect(x + 4, y + 3, 14, 14, { line_width = 1 }); U.text(g, x + 34, y, cut_text(c)); U.text(g, x + 34, y + 23, cut_note(c)); y = y + 56 end
      y = y + 10; low = math.max(low, y)
    end
  end
  y = low + 6
  if q.border > 0 then y = U.para(g, 50, y, 900, border_text(pl)) end
  for _, s in ipairs(NOTES) do y = U.para(g, 50, y, 900, s) end
  U.export('quiltplanner', U.safe(q.name) .. '.html', U.page_html(q.name, g:done(), 1000, math.max(1414, y + 30)))
end

------------------------------------------------------------------ screens

local S = {}
local SHOW = { block = 'sawtooth', u = 16, cols = 3, rows = 2, map = { 1, 2, 3 }, cloth = { 8, 1, 4, 2 }, plain = 0, border = 12, bfab = 3, binding = 0, rule = 'same', hand = '' }
function S.home(gg)
  U.head(gg, 'Quilt Planner', #list == 0 and 'From a block to a shopping list' or U.n(#list, 'quilt'))
  if #list == 0 then U.hero = 1; U.mid(gg, function(gg)
    gg:line(0, 112, W, 124, { line_width = 3 })          -- a quilt on the washing line
    draw_quilt(gg, SHOW, 60, 122, W - 120, 270)
    for _, x in ipairs({ 110, 240, 366 }) do gg:rect(x, 104, 12, 30, { fill = true, color = 0 }); gg:rect(x, 104, 12, 30, { line_width = 2, radius = 3 }) end
    U.para(gg, 36, 440, W - 72, 'Pick an old block, choose your cloth and how many blocks you want. The sums are done for you: the finished size, what to buy and what to cut.', 'medium')
  end) end
  local a, b = U.pager(gg, 'home', #list, 5, 672)
  for i = a, b do
    local k, y = list[i], 78 + (i - a) * 118
    gg:rect(12, y, W - 24, 108, { line_width = 2, radius = 10 })
    draw_block(gg, k, k.block, 24, y + 12, 84, 0); gg:rect(23, y + 11, 86, 86, { line_width = 2, radius = 1 })
    local w, h = C.size(k)
    U.text(gg, 126, y + 14, U.fit(k.name, W - 150, 'medium'), 'medium'); U.text(gg, 126, y + 46, C.BLOCK[k.block][2] .. ', ' .. k.cols .. ' x ' .. k.rows); U.text(gg, 126, y + 72, size_text(w, h))
    U.hit(12, y, W - 24, 108, function() q = k; U.go('quilt') end)
  end
  U.bar(gg, { { '+ New quilt', function()
    U.ask('Name your quilt', '', function(s)
      local id = 0
      for _, k in ipairs(list) do id = math.max(id, k.id) end
      q = { id = id + 1, name = s ~= '' and s or 'My quilt', day = U.today(), block = 'nine', u = 24, cols = 4, rows = 5, map = { 1, 2, 3 }, plain = 0, border = 24, bfab = 3, binding = 1, backing = true, rule = 'same', hand = '',
        cloth = { 8, 1, 4, 2 }, n1 = '', n2 = '', n3 = '', n4 = '' }
      table.insert(list, 1, q); save(); U.page.home = 1; U.go('quilt'); U.page.blocks = 1; U.go('blocks')
    end, 40)
  end, { on = true } } })
end
function S.quilt(gg)
  local w, h, b = C.size(q)
  U.head(gg, q.name, size_text(w, h) .. ' finished, or ' .. C.cm(w) .. ' x ' .. C.cm(h) .. ' cm')
  local x, y, s = draw_quilt(gg, q, 16, 78, W - 32, 500)
  U.hit(x, y, s * q.cols, s * q.rows, function() end)
  for r = 0, q.rows - 1 do for c = 0, q.cols - 1 do
    if not C.plain_at(q, r, c) then U.hit(x + c * s, y + r * s, s, s, function()
      if q.rule ~= 'hand' then local t = {}; for i = 0, 11 do for j = 0, 9 do t[#t + 1] = rot(q, i, j) end end; q.rule, q.hand = 'hand', digits(t) end
      local i = r * 10 + c + 1
      q.hand = q.hand:sub(1, i - 1) .. (rot(q, r, c) + 1) % 4 .. q.hand:sub(i + 1); save()
    end) end
  end end
  U.center(gg, 0, W, 590, C.BLOCK[q.block][2] .. ', ' .. C.frac(b) .. ' in blocks. Tap one to turn it.')
  for i, t in ipairs({ { 'Block', 'blocks' }, { 'Fabrics', 'fabrics' }, { 'Layout', 'layout' } }) do U.btn(gg, 12 + (i - 1) * 154, 622, 148, 48, t[1], function() U.page.blocks = 1; U.go(t[2]) end) end
  U.btn(gg, 12, 678, W - 24, 50, 'What to buy and cut', function() U.page.cut = 1; U.go('cut') end)
  U.bar(gg, { { 'Done', U.back }, { 'Print it', print_plan }, { 'More', function()
    U.menu(q.name, { { 'Rename', function() U.ask('New name', q.name, function(s) if s ~= '' then q.name = s; save() end end, 40) end },
      { 'Make a copy', function() local k, id = {}, 0; for _, o in ipairs(list) do id = math.max(id, o.id) end; for f, v in pairs(q) do k[f] = type(v) == 'table' and undigits(digits(v)) or v end; k.id, k.name, k.day = id + 1, U.safe(q.name):sub(1, 34) .. ' copy', U.today(); table.insert(list, 1, k); q = k; save() end },
      { 'Delete', function() U.sure('Delete ' .. q.name .. '?', 'This cannot be undone.', 'Delete', function() for i, k in ipairs(list) do if k == q then table.remove(list, i) break end end; save(); U.home() end) end } }) end } })
end
local function fit_u(id, size)          -- the unit that keeps the block nearest to the size, from 4 to 16 in
  local n, best = C.BLOCK[id][3], nil
  for u = 4, 128, 4 do local b = n * u; if b >= 32 and b <= 128 and (not best or math.abs(b - size) < math.abs(best * n - size)) then best = u end end
  return best
end
function S.blocks(gg)
  U.head(gg, 'Pick a block', 'You can change it at any time')
  local a, b = U.pager(gg, 'blocks', #C.BLOCKS, 6, 684)
  for i = a, b do
    local k = C.BLOCKS[i]
    local x, y = 12 + ((i - a) % 2) * 232, 78 + ((i - a) // 2) * 200
    gg:rect(x, y, 224, 192, { line_width = k[1] == q.block and 4 or 1, radius = 10 })
    draw_block(gg, q, k[1], x + 44, y + 12, 136, 0); gg:rect(x + 43, y + 11, 138, 138, { line_width = 2, radius = 1 })
    U.center(gg, x, 224, y + 160, k[2])
    U.hit(x, y, 224, 192, function() local _, _, size = C.size(q); q.block = k[1]; q.u = fit_u(k[1], size); save(); U.back() end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
local function inside(s, x, y)
  local pos, neg = false, false
  for k = 2, #s, 2 do
    local x1, y1, x2, y2 = s[k], s[k + 1], s[k + 2] or s[2], s[k + 3] or s[3]
    local d = (x2 - x1) * (y - y1) - (y2 - y1) * (x - x1)
    if d > 0 then pos = true elseif d < 0 then neg = true end
  end
  return not (pos and neg)
end
local BX, BY, BW = 120, 92, 240
function S.fabrics(gg)
  U.head(gg, 'Fabrics', 'Tap a patch to give it another fabric')
  draw_block(gg, q, q.block, BX, BY, BW, 0); gg:rect(BX - 2, BY - 2, BW + 4, BW + 4, { line_width = 3, radius = 1 })
  for i = 1, 4 do
    local y = 352 + (i - 1) * 84
    gg:rect(12, y, W - 24, 76, { line_width = 2, radius = 10 })
    draw_flat(gg, q.cloth[i], 24, y + 10, 84, 56); gg:rect(23, y + 9, 86, 58, { line_width = 2, radius = 1 })
    U.text(gg, 124, y + 12, U.fit(fabric(i), 200, 'medium'), 'medium'); U.text(gg, 124, y + 42, P.CLOTH[q.cloth[i]][1])
    U.hit(12, y, 330, 76, function() U.go('cloth', i) end)
    U.btn(gg, 350, y + 12, 106, 52, 'Name', function() U.ask('What is it? Like: blue check', q['n' .. i], function(s) q['n' .. i] = s; save() end, 30) end, { font = 'small' })
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.cloth(gg, i)
  U.head(gg, 'A cloth for ' .. fabric(i), 'It only has to look a little like yours')
  local im = image('all', function() return P.row(208, 52, 18) end)
  if im then gg:image(im, 24, 90, { w = 208, h = 70 * #P.CLOTH }) end
  for k, c in ipairs(P.CLOTH) do
    local y = 84 + (k - 1) * 70
    local on = q.cloth[i] == k
    gg:rect(12, y, W - 24, 64, { line_width = on and 4 or 1, radius = 10 })
    U.text(gg, 250, y + 20, c[1], 'medium')
    U.hit(12, y, W - 24, 64, function() q.cloth[i] = k; save(); U.back() end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.layout(gg)
  local w, h, b = C.size(q)
  U.head(gg, 'Layout', size_text(w, h) .. ', or ' .. C.cm(w) .. ' x ' .. C.cm(h) .. ' cm')
  local n = C.BLOCK[q.block][3]
  local function set(k, v) q[k] = v; save() end
  local function step(y, label, value, less, more)
    U.text(gg, 20, y + 13, label, 'medium'); U.btn(gg, 250, y, 56, 48, '-', less, { off = not less }); U.center(gg, 306, 106, y + 13, value, 'medium'); U.btn(gg, 412, y, 56, 48, '+', more, { off = not more })
  end
  step(82, 'Blocks across', tostring(q.cols), q.cols > 1 and function() set('cols', q.cols - 1) end, q.cols < 10 and function() set('cols', q.cols + 1) end)
  step(138, 'Blocks down', tostring(q.rows), q.rows > 1 and function() set('rows', q.rows - 1) end, q.rows < 12 and function() set('rows', q.rows + 1) end)
  step(194, 'Block, finished', C.frac(b) .. ' in', b - 4 * n >= 32 and q.u > 4 and function() set('u', q.u - 4) end, b + 4 * n <= 128 and function() set('u', q.u + 4) end)
  step(250, 'Border, finished', q.border == 0 and 'none' or C.frac(q.border) .. ' in', q.border > 0 and function() set('border', q.border - 4) end, q.border < 96 and function() set('border', q.border + 4) end)
  local function pick(y, label, value, fn) U.btn(gg, 12, y, W - 24, 52, label .. ': ' .. value, fn) end
  local function name(i) return i == 0 and 'none' or U.fit(fabric(i), 200, 'medium') end
  local function fabs(title, key, none) local m = {}; if none then m[1] = { none, function() set(key, 0) end } end; for i = 1, 4 do m[#m + 1] = { fabric(i), function() set(key, i) end } end; U.menu(title, m) end
  local rule = ''
  for _, r in ipairs(RULES) do if r[1] == q.rule then rule = r[2] end end
  pick(318, 'Turning', rule, function() local m = {}; for i = 1, 4 do m[i] = { RULES[i][2], function() set('rule', RULES[i][1]) end } end; U.menu('How do the blocks lie?', m) end)
  pick(378, 'Plain squares between', q.plain == 0 and 'none' or name(q.plain), function() fabs('Every other block a plain square of', 'plain', 'No plain squares') end)
  pick(438, 'Border', name(q.bfab), function() fabs('Fabric for the border', 'bfab') end)
  pick(498, 'Binding', name(q.binding), function() fabs('Fabric for the binding', 'binding', 'Leave it out') end)
  pick(558, 'Backing', q.backing and 'counted' or 'left out', function() set('backing', not q.backing) end)
  U.para(gg, 20, 632, W - 40, 'Binding is cut 2 1/2 in wide and folded double. Backing is 4 in larger than the quilt on every side.')
  U.bar(gg, { { 'Back', U.back } })
end
function S.cut(gg)
  local pl = C.plan(q)
  U.head(gg, 'Buy and cut', C.BLOCK[q.block][2] .. ', ' .. pl.blocks .. ' blocks' .. (pl.plain > 0 and ' and ' .. U.n(pl.plain, 'plain square') or ''))
  local pages = { {} }                  -- { height, draw } packed on pages
  local used = 0
  local function item(h, fn, with) if used + h + (with or 0) > 590 then pages[#pages + 1] = {}; used = 0 end; local p = pages[#pages]; p[#p + 1] = { used, fn }; used = used + h end
  for i = 1, 4 do
    local e = pl.fabrics[i]
    if #e.cuts > 0 then
      item(66, function(y)
        draw_flat(gg, q.cloth[i], 16, y + 6, 60, 48); gg:rect(15, y + 5, 62, 50, { line_width = 2, radius = 1 })
        U.text(gg, 90, y + 4, U.fit(fabric(i), 370, 'medium'), 'medium'); U.text(gg, 90, y + 32, 'Buy ' .. C.yards(e.eighths) .. ' or ' .. C.m(e.metres))
      end, 56)
      for _, c in ipairs(e.cuts) do item(56, function(y) gg:circle(26, y + 12, 4, { fill = true }); U.text(gg, 44, y + 2, cut_text(c)); U.text(gg, 44, y + 25, U.fit(cut_note(c), 424)) end) end
      item(10, function(y) gg:line(14, y + 2, W - 14, y + 2) end)
    end
  end
  if pl.backing then
    local k = pl.backing
    item(92, function(y) U.text(gg, 16, y + 4, 'Backing', 'medium'); U.text(gg, 16, y + 34, 'Buy ' .. C.yards(k.eighths) .. ' or ' .. C.m(k.metres) .. ': ' .. U.n(k.panels, 'length') .. ' of ' .. C.frac(k.long) .. ' in'); U.text(gg, 16, y + 60, 'for ' .. size_text(k.w, k.h) .. '. Wadding: the same size.') end)
  end
  local notes = (q.border > 0 and border_text(pl) .. '\n' or '') .. table.concat(NOTES, '\n')
  item(U.para(nil, 0, 0, W - 32, notes) + 12, function(y) U.para(gg, 16, y + 10, W - 32, notes) end)
  U.pager(gg, 'cut', #pages, 1, 684)
  for _, p in ipairs(pages[U.page.cut]) do p[2](82 + p[1]) end
  U.bar(gg, { { 'Back', U.back }, { 'Print it', print_plan } })
end
local screens = {}
local shown = nil
for name, fn in pairs(S) do screens[name] = function(gg, arg) if shown ~= name then want = {}; drop(true); shown = name end; want = {}; fn(gg, arg); drop(false) end end
U.run(screens, { load = load, leave = function() drop(true) end,
  pointer = function(ev)
    if U.cur ~= 'fabrics' or ev.phase ~= 'up' then return false end
    local x, y = (ev.x or 0) - BX, (ev.y or 0) - BY
    if x < 0 or y < 0 or x >= BW or y >= BW then return false end
    local n = C.BLOCK[q.block][3]
    for _, s in ipairs(C.shapes(q.block)) do if inside(s, x * n / BW, y * n / BW) then q.map[s[1]] = q.map[s[1]] % 4 + 1; save(); break end end
    return true
  end })
if rawget(_G, '__TEST') then __TEST.api.C, __TEST.api.P = C, P; __TEST.api.quilt = function() return q end; __TEST.api.live = function() return n_live end end
