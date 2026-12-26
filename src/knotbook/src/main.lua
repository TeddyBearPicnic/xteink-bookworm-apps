-- Knot Book (MIT): useful knots by what you need them for, one step on each screen. The rope is a white
-- band with two edges; where it goes under, it stops short of the part above. The knots are in knots.lua.
local U = require('ui')
local DATA = require('knots')
local W, H = kit.W, kit.H
local fav, BY = {}, {}                   -- favourites in the order they were chosen
for _, k in ipairs(DATA.list) do BY[k.id] = k end
local NOT = 'Not for climbing, lifting people, or anything where a slip could hurt someone.'
local RW, SUB = 20, 6                    -- the rope's width, and the parts between two points

------------------------------------------------------------------ geometry: from points to a curve and its crossings

-- curve: { x1, y1, x2, y2, .. }, SUB parts between two points; hidden[i]: part i runs behind the pole
local function curve(r)
  local p, o, hidden = r.p, {}, {}
  local n = #p // 2
  local function q(i, k) i = math.max(0, math.min(n - 1, i)); return p[i * 2 + k] end
  local function behind(i) for _, b in ipairs(r.back or {}) do if i + 1 >= b[1] and i + 1 < b[2] then return true end end return false end
  for i = 0, n - 2 do
    local back, a_back, d_back = behind(i), behind(i - 1), behind(i + 1)
    for s = 0, SUB - 1 do
      local t = s / SUB
      for k = 1, 2 do
        local a, b, c, d = q(i - 1, k), q(i, k), q(i + 1, k), q(i + 2, k)
        if back or a_back then a = b end                          -- straight behind the pole, and a clean turn over its edge
        if back or d_back then d = c end
        o[#o + 1] = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
      end
      hidden[#o // 2] = back or nil
    end
  end
  o[#o + 1] = p[#p - 1]; o[#o + 1] = p[#p]
  return o, hidden
end
-- every crossing: { rope and place (part number and the piece of it) of the one on top, the same of the one below, sine }
local function solve(k)
  if k.done then return k.done end
  local cs, hits = {}, {}
  for i, r in ipairs(k.ropes) do local c, h = curve(r); cs[i] = { c = c, h = h, n = #c // 2 } ; hits[i] = {} end
  for i = 1, #cs do
    for j = i, #cs do
      local A, B = cs[i], cs[j]
      local a, b = A.c, B.c
      for m = 1, A.n - 1 do
        local x1, y1, x2, y2 = a[m * 2 - 1], a[m * 2], a[m * 2 + 1], a[m * 2 + 2]
        local lx, hx, ly, hy = math.min(x1, x2), math.max(x1, x2), math.min(y1, y2), math.max(y1, y2)
        if not A.h[m] then
          for q = (i == j) and m + 2 or 1, B.n - 1 do
            local x3, y3, x4, y4 = b[q * 2 - 1], b[q * 2], b[q * 2 + 1], b[q * 2 + 2]
            if not ((x3 < lx and x4 < lx) or (x3 > hx and x4 > hx) or (y3 < ly and y4 < ly) or (y3 > hy and y4 > hy)) and not B.h[q] then
              local ux, uy, vx, vy = x2 - x1, y2 - y1, x4 - x3, y4 - y3
              local det = ux * vy - uy * vx
              if det ~= 0 then
                local t, s = ((x3 - x1) * vy - (y3 - y1) * vx) / det, ((x3 - x1) * uy - (y3 - y1) * ux) / det
                if t >= 0 and t < 1 and s >= 0 and s < 1 then
                  local c = { x = x1 + ux * t, y = y1 + uy * t, sin = math.abs(det) / math.sqrt((ux * ux + uy * uy) * (vx * vx + vy * vy)) }
                  hits[i][#hits[i] + 1] = { m + t, c, 1 }; hits[j][#hits[j] + 1] = { q + s, c, 2 }
                end
              end
            end
          end
        end
      end
    end
  end
  local list, bad = {}, 0
  for i, l in ipairs(hits) do
    table.sort(l, function(p, q) return p[1] < q[1] end)
    local walk = k.ropes[i].walk
    if #walk ~= #l then bad = bad + 1 end
    for n, h in ipairs(l) do
      local c, up = h[2], walk:sub(n, n) == 'O'
      if not c.seen then c.seen = true; list[#list + 1] = c end
      if up then if c.over then bad = bad + 1 end; c.over = { i, h[1] } else if c.under then bad = bad + 1 end; c.under = { i, h[1] } end
    end
  end
  k.done = { cs = cs, list = list, bad = bad, hits = hits }
  return k.done
end
-- a loop tied with the doubled rope: two ropes beside each other, that meet at the fold
for _, k in ipairs(DATA.list) do
  if k.double then
    local p, a, b = k.double, {}, {}
    local n = #p // 2
    for i = 1, n do
      local i1, i2 = math.max(1, i - 1), math.min(n, i + 1)
      local dx, dy = p[i2 * 2 - 1] - p[i1 * 2 - 1], p[i2 * 2] - p[i1 * 2]
      local l = math.sqrt(dx * dx + dy * dy)
      local w = i == n and 34 or 15
      if i == n then p = { table.unpack(p) }; p[n * 2 - 1] = 398 end
      a[#a + 1] = p[i * 2 - 1] - dy / l * w; a[#a + 1] = p[i * 2] + dx / l * w
      b[#b + 1] = p[i * 2 - 1] + dy / l * w; b[#b + 1] = p[i * 2] - dx / l * w
    end
    k.ropes = { { p = a, walk = 'UUOOUUOOUUOO' }, { p = b, walk = 'UUOOUUOOUUOO' } }
    for _, s in ipairs(k.steps) do s[1][2] = s[1][1] end
  end
end

------------------------------------------------------------------ drawing the rope

local function at(c, u) local m = math.max(1, math.min(#c // 2 - 1, math.floor(u))); local t = u - m; return c[m * 2 - 1] + (c[m * 2 + 1] - c[m * 2 - 1]) * t, c[m * 2] + (c[m * 2 + 2] - c[m * 2]) * t end
-- the place on the curve that lies d further along (or back)
local function along(c, u, d)
  local n, dir = #c // 2, d < 0 and -1 or 1
  d = math.abs(d)
  while true do
    local nxt = dir > 0 and math.floor(u) + 1 or math.ceil(u) - 1
    if nxt < 1 or nxt > n then return dir > 0 and n or 1, d end
    local x, y = at(c, u); local x2, y2 = at(c, nxt)
    local l = math.sqrt((x2 - x) ^ 2 + (y2 - y) ^ 2)
    if l >= d then return u + (nxt - u) * d / l, 0 end
    d, u = d - l, nxt
  end
end
local function piece(c, u, v) local o = { at(c, u) }; for m = math.floor(u) + 1, math.ceil(v) - 1 do o[#o + 1] = c[m * 2 - 1]; o[#o + 1] = c[m * 2] end; local x, y = at(c, v); o[#o + 1] = x; o[#o + 1] = y; return o end
local function draw_knot(gg, k, step, X, Y, s)
  local d = solve(k)
  local cut = step and k.steps[step][1] or nil
  local edge = s < 0.5 and 1 or 3
  local wide = math.max(5, math.floor(RW * s + 0.5))
  local half = (wide - edge) / 2 / s
  local function line(p, w, white)
    local n, q = #p, {}
    if n < 4 then return end
    for i = 1, n, 2 do
      local x, y = X + math.floor(p[i] * s + 0.5), Y + math.floor(p[i + 1] * s + 0.5)
      if #q == 0 or x ~= q[#q - 1] or y ~= q[#q] then q[#q + 1] = x; q[#q + 1] = y end
      if #q >= 120 and i < n - 3 then gg:polyline(q, { line_width = w, color = white and 0 or nil }); q = { q[#q - 3], q[#q - 2], q[#q - 1], q[#q] } end
    end
    if #q >= 4 then gg:polyline(q, { line_width = w, color = white and 0 or nil }) end
  end
  -- the two edges of the rope along these points
  local function edges(p)
    local n, a, b = #p, {}, {}
    if n < 4 then return end
    for i = 1, n, 2 do
      local i1, i2 = math.max(1, i - 2), math.min(n - 1, i + 2)
      local dx, dy = p[i2] - p[i1], p[i2 + 1] - p[i1 + 1]
      local l = math.sqrt(dx * dx + dy * dy)
      if l > 0 then a[#a + 1] = p[i] - dy / l * half; a[#a + 1] = p[i + 1] + dx / l * half; b[#b + 1] = p[i] + dy / l * half; b[#b + 1] = p[i + 1] - dx / l * half end
    end
    line(a, edge); line(b, edge)
  end
  local ends, front, back = {}, {}, {}
  for i, c in ipairs(d.cs) do
    local e = cut and math.min(c.n, (cut[i] - 1) * SUB + 1) or c.n
    ends[i] = e
    local from = 1
    while from < e do
      local h, to = c.h[from], from
      while to < e and (c.h[to] or false) == (h or false) do to = to + 1 end
      local l = h and back or front
      l[#l + 1] = { c.c, from, to }
      from = to
    end
  end
  for _, l in ipairs({ back, front }) do
    if l == front and k.pole then
      local y1, y2 = Y + math.floor(k.pole[1] * s), Y + math.floor(k.pole[2] * s)
      gg:rect(X, y1, math.floor(440 * s), y2 - y1, { fill = true, color = 0 })
      local w = s < 0.5 and 2 or 4
      gg:line(X, y1, X + math.floor(440 * s), y1, { line_width = w }); gg:line(X, y2, X + math.floor(440 * s), y2, { line_width = w })
      if s >= 0.5 then
        for g = 0, 3 do local gx, gy = X + math.floor((g < 2 and 6 + g * 14 or 366 + (g - 2) * 14) * s), y1 + (y2 - y1) * (g % 2 + 1) // 3; gg:line(gx, gy, gx + math.floor(46 * s), gy) end
        for _, b in ipairs(back) do                             -- where it runs behind: dots
          for a = 0, 40 do local m, left = along(b[1], b[2], a * 14); if left > 0 or m > b[3] then break end; local x, y = at(b[1], m); if y > k.pole[1] + 12 and y < k.pole[2] - 8 then gg:circle(X + math.floor(x * s), Y + math.floor(y * s), 2, { fill = true }) end end
        end
      end
    end
    for _, f in ipairs(l) do
      local c, u, v = f[1], f[2], f[3]
      if l == back then                                         -- where it turns over the edge of the pole, the turn is drawn by the front part
        local function sharp(m) return m > 1 and m < #c // 2 and (c[m * 2] - c[m * 2 - 2]) * (c[m * 2 + 2] - c[m * 2]) < 0 end
        local dx, dy = c[v * 2 - 1] - c[u * 2 - 1], c[v * 2] - c[u * 2]
        local skip = 24 * math.sqrt(dx * dx + dy * dy) / math.max(1, math.abs(dy))
        if sharp(u) then u = along(c, u, skip) end
        if sharp(v) then v = along(c, v, -skip) end
      end
      if v > u then f.p = piece(c, u, v); line(f.p, wide, true) end
    end
    for _, f in ipairs(l) do
      if f.p then edges(f.p) end
      if l == front then
        local c = f[1]
        for _, m in ipairs({ f[2], f[3] }) do
          if m > 1 and m < #c // 2 and (c[m * 2] - c[m * 2 - 2]) * (c[m * 2 + 2] - c[m * 2]) < 0 and f.p then      -- a round end
            local x, y, y0 = c[m * 2 - 1], c[m * 2], m == f[2] and c[m * 2 + 2] or c[m * 2 - 2]
            local x0 = m == f[2] and c[m * 2 + 1] or c[m * 2 - 3]
            local d1 = math.sqrt((x - x0) ^ 2 + (y - y0) ^ 2)
            local dx, dy, q = (x - x0) / d1, (y - y0) / d1, {}
            for a = 0, 6 do local t = a * math.pi / 6; q[#q + 1] = x - dy * half * math.cos(t) + dx * half * math.sin(t) * 0.7; q[#q + 1] = y + dx * half * math.cos(t) + dy * half * math.sin(t) * 0.7 end
            line(q, edge)
          end
        end
      end
    end
  end
  if k.double then                                              -- the fold that joins the two
    local a, b = d.cs[1].c, d.cs[2].c
    local x1, y1 = at(a, ends[1]); local x2, y2 = at(b, ends[2]); local xa, ya = at(a, ends[1] - 1); local xb, yb = at(b, ends[2] - 1)
    local l = math.sqrt((x1 - xa) ^ 2 + (y1 - ya) ^ 2)
    local dx, dy, r = (x1 - xa) / l, (y1 - ya) / l, math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / 2
    local p = { xa, ya }
    for i = 0, 8 do local t = i * math.pi / 8; p[#p + 1] = (x1 + x2) / 2 + (x1 - x2) / 2 * math.cos(t) + dx * r * math.sin(t); p[#p + 1] = (y1 + y2) / 2 + (y1 - y2) / 2 * math.cos(t) + dy * r * math.sin(t) end
    p[#p + 1] = xb; p[#p + 1] = yb
    line(p, wide, true); edges(p)
  end
  for _, c in ipairs(d.list) do
    local o, u = c.over, c.under
    if o[2] <= ends[o[1]] and u[2] <= ends[u[1]] then
      local cv = d.cs[o[1]].c
      local L = math.min(26, (RW / 2 + 5) / math.max(0.45, c.sin))
      local e = ends[o[1]]
      local function part(m) return piece(cv, along(cv, o[2], -m), math.min(e, (along(cv, o[2], m)))) end
      line(part(L), wide + (s < 0.5 and 2 or 8), true); edges(part(L + 3))
    end
  end
  if s >= 0.5 then
    for i, c in ipairs(d.cs) do
      if k.ropes[i].lay then                                    -- the second rope has a twist, to tell them apart
        local u = along(c.c, 1, 10)
        while u < ends[i] - 0.5 do
          local x, y = at(c.c, u); local x2, y2 = at(c.c, math.min(c.n, u + 0.5))
          local ok = true
          for _, q in ipairs(d.list) do if q.under[1] == i and q.under[2] <= ends[i] and q.over[2] <= ends[q.over[1]] and (q.x - x) ^ 2 + (q.y - y) ^ 2 < 24 * 24 and math.abs(q.under[2] - u) < 5 then ok = false end end
          local l = math.sqrt((x2 - x) ^ 2 + (y2 - y) ^ 2)
          if ok and l > 0 then
            local dx, dy = (x2 - x) / l * 5, (y2 - y) / l * 5
            gg:line(X + math.floor((x - dx + dy) * s), Y + math.floor((y - dy - dx) * s), X + math.floor((x + dx - dy) * s), Y + math.floor((y + dy + dx) * s), { line_width = 2 })
          end
          local nu, left = along(c.c, u, 13)
          if left > 0 or nu <= u then break end
          u = nu
        end
      end
      if not k.double and ends[i] > 1 then line(piece(c.c, along(c.c, ends[i], -15), ends[i]), wide) end      -- the end you work with is black
    end
  end
end

------------------------------------------------------------------ screens

local function save() local r = {}; for i, id in ipairs(fav) do r[i] = { id } end; U.save('favourites.txt', r) end
local function is_fav(id) for i, f in ipairs(fav) do if f == id then return i end end end
local function star(gg, x, y, r, on) local p = {}; for i = 0, 10 do local t, q = i * math.pi / 5, i % 2 == 0 and r or r * 0.45; p[#p + 1] = math.floor(x + math.sin(t) * q); p[#p + 1] = math.floor(y - math.cos(t) * q) end; if on then gg:polygon(p, { fill = true }) else gg:polyline(p, { line_width = 2 }) end end
local S = {}
function S.home(gg)
  U.head(gg, 'Knot Book', 'What do you need to do?')
  for i, n in ipairs(DATA.needs) do
    local y, first, c = 78 + (i - 1) * 93, nil, 0
    for _, k in ipairs(DATA.list) do if k.need == n[1] then first = first or k; c = c + 1 end end
    gg:rect(12, y, W - 24, 85, { line_width = 2, radius = 12 })
    draw_knot(gg, first, nil, 24, y + 4, 0.175)
    U.text(gg, 116, y + 16, U.fit(n[2], W - 140, 'medium'), 'medium'); U.text(gg, 116, y + 46, c == 1 and first.name or U.n(c, 'knot'))
    U.hit(12, y, W - 24, 85, function() U.page.list = 1; if c == 1 then U.go('knot', first) else U.go('list', n) end end)
  end
  U.para(gg, 20, 642, W - 40, NOT)
  U.bar(gg, { { 'Favourites', function() U.page.list = 1; U.go('list', { 'fav', 'Favourites' }) end }, { 'All knots', function() U.page.list = 1; U.go('list', { 'all', 'All knots' }) end } })
end
function S.list(gg, n)
  local l = {}
  if n[1] == 'fav' then for _, id in ipairs(fav) do l[#l + 1] = BY[id] end
  else for _, k in ipairs(DATA.list) do if n[1] == 'all' or k.need == n[1] then l[#l + 1] = k end end end
  U.head(gg, n[2], U.n(#l, 'knot'))
  if #l == 0 then
    star(gg, 240, 260, 90)
    U.para(gg, 40, 400, W - 80, 'Tap Keep on a knot that you use often, and find it here.', 'medium')
  end
  local a, b = U.pager(gg, 'list', #l, 4, 684)
  for i = a, b do
    local k, y = l[i], 76 + (i - a) * 151
    gg:rect(12, y, W - 24, 142, { line_width = 2, radius = 12 })
    draw_knot(gg, k, nil, 22, y + 6, 0.295)
    local yy = U.para(gg, 168, y + 14, W - 200, k.name, 'medium', 2)
    U.para(gg, 168, yy + 2, W - 200, k.good, 'small', (y + 138 - yy) // 24)
    U.hit(12, y, W - 24, 142, function() U.go('knot', k) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.knot(gg, k)
  local y0 = #kit.wrap(k.name, 'large', W - 70) > 1 and U.para(gg, 14, 10, W - 70, k.name, 'large') or 46
  if y0 == 46 then U.text(gg, 14, 10, k.name, 'large') end
  star(gg, W - 34, 28, 17, is_fav(k.id))
  draw_knot(gg, k, nil, 60, y0 + 8, 0.82)
  local y = y0 + 376
  U.text(gg, 20, y, 'Good for'); y = U.para(gg, 20, y + 23, W - 40, k.good, 'medium') + 8
  U.text(gg, 20, y, 'Not for'); y = U.para(gg, 20, y + 23, W - 40, k.no:sub(1, 1):upper() .. k.no:sub(2), 'medium') + 8
  U.para(gg, 20, math.max(y, 676), W - 40, NOT)
  U.bar(gg, { { 'Back', U.back }, { is_fav(k.id) and 'Kept' or 'Keep', function() local i = is_fav(k.id); if i then table.remove(fav, i) else fav[#fav + 1] = k.id end; save() end }, { 'Show me', function() U.page.step = 1; U.go('step', k) end, { on = true } } })
end
function S.step(gg, k)
  local n = #k.steps
  U.pager(gg, 'step', n, 1)
  local i = U.page.step
  U.head(gg, k.name, 'Step ' .. i .. ' of ' .. n .. (k.double and '' or '. The end you work with is black.'))
  draw_knot(gg, k, i, 20, 78, 1)
  for j = 1, n do local x = 240 + (j * 2 - n - 1) * 12; gg:circle(x, 538, 5, { fill = j == i, line_width = 2 }) end
  U.para(gg, 24, 560, W - 48, k.steps[i][2], 'medium', 5)
  U.hit(0, 78, W // 2, 450, function() U.page.step = math.max(1, i - 1) end); U.hit(W // 2, 78, W // 2, 450, function() U.page.step = math.min(n, i + 1) end)
  U.bar(gg, { { 'Back', U.back }, { '<', function() U.page.step = i - 1 end, { off = i == 1 } }, { '>', function() U.page.step = i + 1 end, { off = i == n } } })
end
-- the worked-out curves are kept for the knots on the screen only
local function forget() for _, k in ipairs(DATA.list) do k.done = nil end end
function U.enter() forget() end
function U.leave() forget() end
U.run(S, { load = function() fav = {}; for _, f in ipairs(U.rows('favourites.txt')) do if BY[f[1]] and not is_fav(f[1]) then fav[#fav + 1] = f[1] end end end })
if rawget(_G, '__TEST') then __TEST.api.solve, __TEST.api.knots, __TEST.api.fav = solve, DATA.list, function() return fav end end
