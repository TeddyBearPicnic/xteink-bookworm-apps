-- Fold It (MIT): origami models that everybody may fold, one fold on each screen. The shapes come from models.lua,
-- which is worked out by folding a sheet with geometry. at.txt keeps the step where each model was left.
local U = require('ui')
local MODELS = require('models')
local W, H = kit.W, kit.H
local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt
local at, last, model = {}, nil, nil                             -- at[id] = the step reached

local function save()
  local r = { { 'last', last or '' } }
  for _, m in ipairs(MODELS) do if at[m.id] then r[#r + 1] = { m.id, at[m.id] } end end
  U.save('at.txt', r)
end
local function find(id) for _, m in ipairs(MODELS) do if m.id == id then return m end end end

------------------------------------------------------------------ drawing a step

local function bounds(st, more)
  local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
  local function add(p, i) for k = i, #p, 2 do x0, x1, y0, y1 = min(x0, p[k]), max(x1, p[k]), min(y0, p[k + 1]), max(y1, p[k + 1]) end end
  for _, f in ipairs(st.s) do add(f, 1) end
  if more then for _, a in ipairs(st.a or {}) do if #a > 2 then add(a, 2) end end end
  return x0, y0, x1, y1
end
-- slanted lines over a shape without dents: the coloured side of the paper
local function hatch(gg, p, gap, kind)
  local a, b = 1, kind == 2 and -1 or 1                          -- lines along a x + b y = d
  if kind == 1 then a, b = 0, 1 end
  local lo, hi = 1e9, -1e9
  for i = 1, #p, 2 do local d = a * p[i] + b * p[i + 1]; lo, hi = min(lo, d), max(hi, d) end
  local d = (floor(lo / gap) + 1) * gap
  while d < hi do
    local x1, y1, x2, y2
    for i = 1, #p, 2 do
      local j = i + 2 > #p and 1 or i + 2
      local u, v = a * p[i] + b * p[i + 1] - d, a * p[j] + b * p[j + 1] - d
      if (u <= 0 and v > 0) or (u > 0 and v <= 0) then
        local t = u / (u - v)
        local x, y = p[i] + (p[j] - p[i]) * t, p[i + 1] + (p[j + 1] - p[i + 1]) * t
        if x1 then x2, y2 = x, y else x1, y1 = x, y end
      end
    end
    if x2 and (x2 - x1) ^ 2 + (y2 - y1) ^ 2 > 9 then gg:line(floor(x1 + 0.5), floor(y1 + 0.5), floor(x2 + 0.5), floor(y2 + 0.5), { line_width = 1 }) end
    d = d + gap
  end
end
local function dashes(gg, x1, y1, x2, y2, behind)
  local l = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
  local ux, uy, d, k = (x2 - x1) / l, (y2 - y1) / l, 0, 0
  gg:line(floor(x1 + 0.5), floor(y1 + 0.5), floor(x2 + 0.5), floor(y2 + 0.5), { line_width = 7, color = 0 })
  while d < l do
    local n = behind and k % 2 == 1 and 2 or 11
    local e = min(l, d + n)
    gg:line(floor(x1 + ux * d + 0.5), floor(y1 + uy * d + 0.5), floor(x1 + ux * e + 0.5), floor(y1 + uy * e + 0.5), { line_width = 3 })
    d, k = e + 7, k + 1
  end
end
local function head(gg, x, y, ux, uy, open)
  local n, w = 15, 8
  local bx, by = x - ux * n, y - uy * n
  local p = { floor(x + 0.5), floor(y + 0.5), floor(bx - uy * w + 0.5), floor(by + ux * w + 0.5), floor(bx + uy * w + 0.5), floor(by - ux * w + 0.5) }
  gg:polygon(p, { fill = true, color = open and 0 or nil })
  if open then p[7], p[8] = p[1], p[2]; gg:polyline(p, { line_width = 2 }) end
end
local function arrow(gg, kind, x1, y1, x2, y2)
  local dx, dy = x2 - x1, y2 - y1
  local l = sqrt(dx * dx + dy * dy)
  if l < 2 then return end
  local s = (dx > 0 or (dx == 0 and dy > 0)) and 1 or -1         -- bend upward, or to the right
  local bend = min(0.28 * l, 70)
  local cx, cy = (x1 + x2) / 2 + dy / l * bend * s * 1.6, (y1 + y2) / 2 - dx / l * bend * s * 1.6
  local function on(t) return (1 - t) ^ 2 * x1 + 2 * t * (1 - t) * cx + t * t * x2, (1 - t) ^ 2 * y1 + 2 * t * (1 - t) * cy + t * t * y2 end
  local p, q = {}, {}
  for i = 0, 16 do local x, y = on(0.03 + 0.93 * i / 16); p[#p + 1] = floor(x + 0.5); p[#p + 1] = floor(y + 0.5) end
  gg:polyline(p, { line_width = 7, color = 0 }); gg:polyline(p, { line_width = 3 })
  local ax, ay = on(0.86); local k = sqrt((x2 - ax) ^ 2 + (y2 - ay) ^ 2)
  head(gg, x2, y2, (x2 - ax) / k, (y2 - ay) / k, kind == 'behind')
  if kind == 'unfold' then ax, ay = on(0.14); k = sqrt((x1 - ax) ^ 2 + (y1 - ay) ^ 2); head(gg, x1, y1, (x1 - ax) / k, (y1 - ay) / k) end
  return q
end
-- in the middle of (cx, cy), as large as fits in w x h; big: with fold lines, arrows and marks
local function draw(gg, st, cx, cy, w, h, big, most)
  local x0, y0, x1, y1 = bounds(st, big)
  local s = min(w / (x1 - x0), h / (y1 - y0), most or 9)
  local ox, oy = cx - (x0 + x1) / 2 * s, cy - (y0 + y1) / 2 * s
  local function X(v) return floor(ox + v * s + 0.5) end
  local function Y(v) return floor(oy + v * s + 0.5) end
  local lw = big and 3 or 2
  for _, f in ipairs(st.s) do
    local p = {}
    for i = 1, #f, 2 do p[i], p[i + 1] = X(f[i]), Y(f[i + 1]) end
    gg:polygon(p, { fill = true, color = 0 })
    if not f.w then hatch(gg, p, big and 11 or 7, f.h) end
    for _, c in ipairs(f.c or {}) do gg:line(X(c[1]), Y(c[2]), X(c[3]), Y(c[4]), { line_width = 1 }) end
    p[#p + 1] = p[1]; p[#p + 1] = p[2]
    gg:polyline(p, { line_width = lw })
  end
  for _, m in ipairs(st.m or {}) do
    if m[1] == 'dot' then gg:circle(X(m[2]), Y(m[3]), max(3, floor(m[4] * s) + 4), { fill = true, color = 0 }); gg:circle(X(m[2]), Y(m[3]), max(2, floor(m[4] * s)), { fill = true })
    elseif m[1] == 'nose' then local r = m[4]; gg:polygon({ X(m[2] - r), Y(m[3] - r * 0.6), X(m[2] + r), Y(m[3] - r * 0.6), X(m[2]), Y(m[3] + r * 0.7) }, { fill = true })
    elseif m[1] == 'line' then gg:line(X(m[2]), Y(m[3]), X(m[4]), Y(m[5]), { line_width = big and 3 or 1 })
    elseif m[1] == 'box' then
      local bw, bh = floor(m[4] * s), floor(m[5] * s)
      gg:rect(X(m[2]), Y(m[3]), bw, bh, { fill = true, color = 0 }); gg:polyline({ X(m[2]), Y(m[3]), X(m[2]) + bw, Y(m[3]), X(m[2]) + bw, Y(m[3]) + bh, X(m[2]), Y(m[3]) + bh, X(m[2]), Y(m[3]) }, { line_width = lw })
      if m[4] == m[5] then gg:line(X(m[2]) + bw // 2, Y(m[3]), X(m[2]) + bw // 2, Y(m[3]) + bh, { line_width = lw - 1 }); gg:line(X(m[2]), Y(m[3]) + bh // 2, X(m[2]) + bw, Y(m[3]) + bh // 2, { line_width = lw - 1 }) end
    end
  end
  if not big then return end
  for _, l in ipairs(st.l or {}) do dashes(gg, X(l[2]), Y(l[3]), X(l[4]), Y(l[5]), l[1] == 'm') end
  for _, a in ipairs(st.a or {}) do
    if a[1] == 'turn' then                                       -- the sign for turning over: a line with a loop
      local y, p = floor(oy + y1 * s) + 34, {}
      for i = 0, 30 do local t = i / 30; local g = t * 2 * math.pi; p[#p + 1] = floor(cx - 70 + 140 * t + 36 * math.sin(g) + 0.5); p[#p + 1] = floor(y - 13 * (1 - math.cos(g)) + 13.5) end
      gg:polyline(p, { line_width = 3 }); head(gg, p[#p - 1] + 12, p[#p], 1, 0)
    else arrow(gg, a[1], X(a[2]), Y(a[3]), X(a[4]), Y(a[5])) end
  end
end

------------------------------------------------------------------ screens

local S = {}
local function start(m) model = m; last = m.id; at[m.id] = max(1, min(at[m.id] or 1, #m.steps)); save(); U.go('step') end
function S.home(gg)
  local m0 = last and find(last)
  local going = m0 and at[last] and at[last] > 1 and at[last] < #m0.steps
  U.head(gg, 'Fold It', 'A sheet of paper is all you need')
  for i, m in ipairs(MODELS) do
    local x, y = 12 + ((i - 1) % 2) * 232, 74 + ((i - 1) // 2) * 163
    gg:rect(x, y, 224, 155, { line_width = 2, radius = 10 })
    draw(gg, m.steps[#m.steps], x + 112, y + 52, 150, 84)
    U.center(gg, x, 224, y + 102, m.name, 'medium')
    local n = at[m.id]
    U.center(gg, x, 224, y + 129, n == #m.steps and 'folded' or n and n > 1 and ('at step ' .. n .. ' of ' .. #m.steps - 1) or U.n(#m.steps - 1, 'step'))
    U.hit(x, y, 224, 155, function() start(m) end)
  end
  U.bar(gg, { { 'The signs', function() U.go('signs') end }, going and { 'Go on: ' .. m0.name, function() start(m0) end, { on = true } } or { 'Start with the dog', function() start(MODELS[1]) end } })
end
local function to(n)
  n = max(1, min(#model.steps, n))
  if n ~= at[model.id] then at[model.id] = n; save() end
end
function S.step(gg)
  if not model then U.home(); return end
  local n, m = at[model.id], #model.steps
  local st = model.steps[n]
  U.text(gg, 14, 10, model.name, 'large')
  U.right(gg, W - 14, 16, n == m and 'Finished' or ('Step ' .. n .. ' of ' .. m - 1), 'medium')
  for i = 1, m do                                                -- how far along
    local w = (W - 28) / m
    gg:rect(floor(14 + (i - 1) * w), 50, floor(w) - 4, 6, { fill = i <= n, line_width = 1 })
  end
  draw(gg, st, W // 2, 282, 400, n < m and st.a and st.a[1][1] == 'turn' and 310 or 384, true, n > 1 and n < m and 0.36 or 0.4)
  if n < m then
    U.para(gg, 16, 506, 312, st.t, 'medium', 7)
    gg:rect(344, 506, 124, 128, { line_width = 1, radius = 10 })
    draw(gg, model.steps[n + 1], 406, 558, 100, 84)
    U.center(gg, 344, 124, 608, 'then')
    if n == 1 then U.text(gg, 16, 706, U.fit('Paper: ' .. model.paper, W - 32)) end
  else U.para(gg, 24, 520, W - 48, st.t, 'medium', 5) end
  U.hit(0, 60, W // 3, 440, function() to(n - 1) end); U.hit(W // 3, 60, W, 440, function() to(n + 1) end)
  U.bar(gg, n < m and { { 'Models', U.back }, { '<', function() to(n - 1) end, { off = n == 1 } }, { n == m - 1 and 'Done' or 'Next', function() to(n + 1) end, { on = true } } }
    or { { 'Models', U.back }, { '<', function() to(n - 1) end }, { 'Fold it again', function() to(1) end } })
end
function S.signs(gg)
  U.head(gg, 'The signs', 'What the lines in the drawings mean')
  local function row(y, title, text) U.text(gg, 176, y, title, 'medium'); U.para(gg, 176, y + 28, W - 196, text, 'small', 3) end
  local y = 92
  gg:rect(24, y, 60, 72, { line_width = 3, radius = 1 }); local p = { 84, y, 144, y, 144, y + 72, 84, y + 72 }
  hatch(gg, p, 11); p[9], p[10] = p[1], p[2]; gg:polyline(p, { line_width = 3 })
  row(y, 'Two sides', 'White is one side of the paper, lines are the coloured side.')
  y = 200; dashes(gg, 24, y + 34, 144, y + 34); row(y, 'Dashes', 'Fold here, towards you.')
  y = 288; dashes(gg, 24, y + 34, 144, y + 34, true); row(y, 'Dash and dot', 'Fold here, away from you, to the back.')
  y = 376; gg:line(24, y + 34, 144, y + 34, { line_width = 1 }); row(y, 'Thin line', 'A fold that was made before and opened again.')
  y = 464; arrow(gg, 'fold', 30, y + 62, 140, y + 62); row(y, 'Black arrow', 'The paper moves over the front. A white head means behind; two heads mean fold it and open it.')
  y = 580; local q = {}
  for i = 0, 30 do local t = i / 30; local g = t * 2 * math.pi; q[#q + 1] = floor(20 + 118 * t + 31 * math.sin(g) + 0.5); q[#q + 1] = floor(y + 40 - 12 * (1 - math.cos(g))) end
  gg:polyline(q, { line_width = 3 }); head(gg, q[#q - 1] + 12, q[#q], 1, 0); row(y, 'Loop', 'Turn the whole paper over, from side to side.')
  U.para(gg, 24, 672, W - 48, 'A square from a letter sheet: fold a top corner down to the opposite side and cut off the strip below.')
  U.bar(gg, { { 'Back', U.back } })
end

U.run(S, {
  load = function() at = {}; for _, f in ipairs(U.rows('at.txt')) do if f[1] == 'last' then last = f[2] ~= '' and f[2] or nil elseif find(f[1]) then at[f[1]] = max(1, min(tonumber(f[2]) or 1, #find(f[1]).steps)) end end end,
  turn = function(d) if U.cur == 'step' then to(at[model.id] + d); return true end end,
})
if rawget(_G, '__TEST') then __TEST.api.models = MODELS; __TEST.api.at = function(id) return at[id] end end
