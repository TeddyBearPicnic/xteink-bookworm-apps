-- The clouds: their drawings (240 x 160, made of lines so that they scale) and what is said about them.
local C = {}
local sin, cos, sqrt, pi = math.sin, math.cos, math.sqrt, math.pi

------------------------------------------------------------------ tools for engraving

-- the upper edge of overlapping circles { x, y, r }, no lower than base
local function heap(cs, base)
  return function(x) local y = base; for _, c in ipairs(cs) do local u = x - c[1]; if u > -c[3] and u < c[3] then y = math.min(y, c[2] - sqrt(c[3] * c[3] - u * u)) end end return y end
end
local function flat(y) return function() return y end end
-- a white body between two edges, with an outline
local function body(d, x0, x1, top, bot, w, step)
  local p = {}
  step = step or 2.5
  local n = math.ceil((x1 - x0) / step)
  for i = 0, n do local x = x0 + (x1 - x0) * i / n; p[#p + 1] = x; p[#p + 1] = top(x) end
  for i = n, 0, -1 do local x = x0 + (x1 - x0) * i / n; p[#p + 1] = x; p[#p + 1] = bot(x) end
  d.white(p, w)
end
-- level lines inside a body; pad: how far they stay from its edge
local function hatch(d, x0, x1, top, bot, y0, y1, step, w, pad)
  pad = pad or 2
  for i = 0, math.floor((y1 - y0) / step) do
    local y = y0 + i * step
    local a
    for x = x0, x1 + 2, 2 do
      local inside = x <= x1 and top(x) + pad < y and y < bot(x) - 1
      if inside and not a then a = x elseif not inside and a then if x - a > 5 then d.line({ a + 1, y, x - 3, y }, w) end; a = nil end
    end
  end
end
local function tree(d, x, y, h) d.line({ x, y, x, y - h * 0.4 }, 2); d.white({ x, y - h, x + h * 0.32, y - h * 0.25, x - h * 0.32, y - h * 0.25 }, 1.5) end
local function house(d, x, y) d.box(x, y - 11, 18, 11, 1.5); d.white({ x - 3, y - 11, x + 9, y - 20, x + 21, y - 11 }, 1.5); d.fill(x + 7, y - 6, 4, 6) end
local function ground(d)                               -- the same small place under every sky
  d.wipe({ 0, 146, 40, 141, 90, 140, 140, 145, 190, 147, 240, 141, 240, 160, 0, 160 }); d.line({ 0, 146, 40, 141, 90, 140, 140, 145, 190, 147, 240, 141 }, 2)
  house(d, 178, 148); tree(d, 28, 144, 18); tree(d, 40, 143, 13); d.line({ 70, 150, 110, 149 }, 1); d.line({ 120, 154, 158, 155 }, 1); d.line({ 20, 153, 52, 154 }, 1)
end
local function sun(d, x, y, r) d.disc(x, y, r, 2); for i = 0, 11 do local a = i * pi / 6; d.line({ x + cos(a) * (r + 4), y + sin(a) * (r + 4), x + cos(a) * (r + (i % 2 == 0 and 12 or 8)), y + sin(a) * (r + (i % 2 == 0 and 12 or 8)) }, 1.5) end end
local function rain(d, x0, x1, y0, y1, gap, w)
  local k = 0
  for x = x0, x1, gap do for y = y0 + k % 3 * 7, y1 - 10, 21 do local q = x - (y - y0) * 0.25; if q > 5 and q < 238 then d.line({ q, y, q - 3, y + 12 }, w or 1.5) end end; k = k + 1 end
end

------------------------------------------------------------------ the drawings

local P = {}
function P.cirrus(d)
  local function tail(x, y, len, fan, n, h)              -- threads that run together, each with its own small hook
    for k = 0, n - 1 do
      local v = k / (n - 1) - 0.5
      local l = len - 26 * (k * 5 % n) / n
      local p = {}
      for i = 0, 11 do local t = i / 11; p[#p + 1] = x + l * t + v * 10 * (1 - t); p[#p + 1] = y + v * fan * (1 - t * 0.55) - 13 * sin(t * pi * 0.75) end
      local ex, ey, q = p[#p - 1], p[#p], h * (0.65 + 0.35 * (k % 3) / 2)
      for i = 1, 5 do local a = i * 0.55; p[#p + 1] = ex + sin(a) * q; p[#p + 1] = ey - (1 - cos(a)) * q end
      d.line(p, k % 3 == 1 and 2 or 1)
    end
  end
  tail(10, 52, 98, 32, 7, 10); tail(116, 88, 104, 30, 7, 9); tail(124, 36, 98, 24, 6, 9); tail(20, 108, 78, 18, 5, 7)
  ground(d)
end
function P.cirrocumulus(d)
  for r = 0, 10 do for i = 0, 17 do
    local x, y = 12 + i * 13 + r % 2 * 6, 17 + r * 10.5 + 4 * sin(i * 0.75 + r * 0.25)
    local u, v = (x - 120 - (y - 68) * 0.35) / 104, (y - 68) / 54
    local e = u * u + v * v
    if e < 1 and (e < 0.72 or (i * 7 + r * 5) % 3 > 0) and x > 6 and x < 234 then d.disc(x, y, e < 0.5 and 3.6 or 2.6, 1.3) end
  end end
  ground(d)
end
function P.cirrostratus(d)
  local cx, cy = 120, 66
  for k = 0, 13 do
    local y = 8 + k * 9.5
    local hx = math.abs(y - cy) < 52 and sqrt(52 * 52 - (y - cy) ^ 2) or 0
    local a, b = (k * 37) % 26, 240 - (k * 53) % 30
    if hx > 0 then d.line({ a, y + 2, cx - hx - 26, y, cx - hx - 4, y }, 1); d.line({ cx + hx + 4, y, cx + hx + 26, y, b, y - 2 }, 1) else d.line({ a, y + 2, 120, y, b, y - 1 }, 1) end
  end
  d.disc(cx, cy, 45, 3); d.ring(cx, cy, 49, 1); d.disc(cx, cy, 11, 2.5)
  ground(d)
end
local function lump(d, x, y, w, h, shade)
  local cs = { { x - w * 0.27, y, w * 0.24 }, { x + w * 0.02, y - h * 0.25, w * 0.31 }, { x + w * 0.3, y, w * 0.21 } }
  local top = heap(cs, y)
  local x0, x1 = x - w * 0.51, x + w * 0.51
  local function bot(q) local u = (q - x) / (w * 0.51); return y + h * 0.42 * sqrt(math.max(0, 1 - u * u)) end
  body(d, x0, x1, top, bot, 1.7, w / 14)
  hatch(d, x - w * 0.36, x1, top, bot, y - h * 0.02, y + h * 0.4, shade or 2.6, 1.3, 3)
end
function P.altocumulus(d)
  local rows = { { 122, 20, 9, 8 }, { 102, 25, 12, 7 }, { 79, 31, 15, 6 }, { 54, 38, 18, 5 }, { 25, 46, 20, 4 } }
  for r, q in ipairs(rows) do
    local n = q[4]
    for i = 0, n - 1 do local x = 120 + (i - (n - 1) / 2) * q[2] * 1.17 + (r % 2 - 0.5) * q[2] * 0.4; if x > q[2] * 0.55 and x < 239 - q[2] * 0.55 then lump(d, x, q[1] + 3 * sin(i * 2.1 + r), q[2], q[3]) end end
  end
  ground(d)
end
function P.altostratus(d)
  local cx, cy = 150, 60
  for k = 0, 27 do
    local y = 5 + k * 5
    local v = math.abs(y - cy)
    local r = 19 + (k % 2) * 5
    local hx = v < r and sqrt(r * r - v * v) or 0
    local w = k % 3 == 0 and 2.4 or 1.6
    if hx > 0 then d.line({ 0, y, 60, y + 1, cx - hx, y }, w); d.line({ cx + hx, y, 210, y + 1, 240, y }, w); if v < 11 then local q = sqrt(121 - v * v); d.line({ cx - q, y, cx + q, y }, 1) end
    else d.line({ 0, y, 70, y + 1.5, 160, y - 0.5, 240, y + 1 }, w) end
  end
  ground(d)
end
function P.nimbostratus(d)
  local function edge(x) return 62 + 5 * math.abs(sin(x * 0.052 + 0.4)) ^ 0.7 + 3 * math.abs(sin(x * 0.13)) end
  rain(d, 14, 262, 62, 146, 10)
  body(d, 0, 240, flat(1), edge, 2)
  hatch(d, 0, 240, flat(0), edge, 5, 74, 3.6, 2.2, 1)
  for _, q in ipairs({ { 60, 80, 34 }, { 170, 84, 40 }, { 112, 92, 24 } }) do body(d, q[1] - q[3], q[1] + q[3], function(x) local u = (x - q[1]) / q[3]; return q[2] - 5 * sqrt(math.max(0, 1 - u * u)) - 1.5 * sin(x * 0.5) end, function(x) local u = (x - q[1]) / q[3]; return q[2] + 4 * sqrt(math.max(0, 1 - u * u)) end, 1.5); for j = -1, 1 do d.line({ q[1] - q[3] + 6 + j * j * 5, q[2] + j * 2.6, q[1] + q[3] - 6 - j * j * 5, q[2] + j * 2.6 }, 1.6) end end
  ground(d); d.line({ 118, 152, 142, 152 }, 2); d.line({ 124, 155, 150, 155 }, 1)
end
local function roll(d, x, base, w, h)
  local cs = { { x - w * 0.36, base - h * 0.2, w * 0.15 }, { x - w * 0.14, base - h * 0.42, w * 0.21 }, { x + w * 0.13, base - h * 0.34, w * 0.22 }, { x + w * 0.37, base - h * 0.16, w * 0.14 } }
  local top = heap(cs, base)
  local function bot(q) local u = (q - x) / (w * 0.52); return base + h * 0.2 * (1 - u * u) + 1.2 * sin(q * 0.35) end
  body(d, x - w * 0.51, x + w * 0.51, top, bot, 2.2, 3)
  hatch(d, x - w * 0.5, x + w * 0.5, top, bot, base - h * 0.3, base + h * 0.2, 3, 1.8, 3)
  hatch(d, x + w * 0.05, x + w * 0.5, top, bot, base - h * 0.5, base - h * 0.32, 4, 1.2, 4)
end
function P.stratocumulus(d)
  for i = 0, 5 do roll(d, 23 + i * 38.8, 118 + i % 2 * 2, 41, 17) end
  for i = 0, 3 do roll(d, 32 + i * 59, 88 - i % 2 * 3, 60, 27) end
  roll(d, 46, 45, 88, 40); roll(d, 128, 48, 84, 36); roll(d, 197, 44, 82, 42)
  ground(d)
end
function P.stratus(d)
  d.line({ 0, 126, 30, 104, 62, 88, 96, 102, 128, 118, 170, 132, 240, 138 }, 2)      -- a hill and a tower with their tops gone
  ground(d)
  d.box(98, 62, 20, 84, 2); d.box(104, 98, 8, 13, 1.5); d.box(118, 122, 36, 24, 2); d.white({ 116, 122, 124, 112, 150, 112, 156, 122 }, 2); d.fill(105, 134, 7, 12)
  local function edge(x) return 86 + 4 * sin(x * 0.045) + 2 * sin(x * 0.13) end
  local p = { 0, 0, 240, 0 }
  for x = 240, 0, -6 do p[#p + 1] = x; p[#p + 1] = edge(x) end
  d.wipe(p)
  for k = 0, 10 do local y = 7 + k * 7; local a = k * 29 % 40; d.line({ 0, y, 240, y }, k > 8 and 1 or 1.6) end
  for x = 4, 230, 30 do d.line({ x, edge(x) - 1, x + 18, edge(x + 18) - 1 }, 1) end
end
function P.cumulus(d)
  sun(d, 208, 28, 11)
  local function one(cs, base, x0, x1)
    local top = heap(cs, base)
    body(d, x0, x1, top, flat(base), 2.5, 2)
    hatch(d, x0, x1, top, flat(base), base - 13, base - 3, 3.2, 1.6, 3)
    for _, c in ipairs(cs) do if c[4] then local p = {}; for i = 0, 6 do local a = c[4] + i * 0.24; p[#p + 1] = c[1] + cos(a) * c[3]; p[#p + 1] = c[2] + sin(a) * c[3] end; d.line(p, 1.8) end end
  end
  one({ { 28, 98, 10 }, { 42, 92, 13 }, { 56, 98, 10 } }, 104, 18, 66)
  one({ { 88, 90, 15, -0.9 }, { 104, 72, 20, -0.2 }, { 128, 58, 25, 0.3 }, { 152, 72, 20, 0.6 }, { 170, 88, 16 }, { 126, 84, 24, -2.4 } }, 104, 73, 186)
  one({ { 204, 100, 6 }, { 213, 96, 8 }, { 223, 100, 6 } }, 104, 198, 229)
  ground(d)
end
function P.cumulonimbus(d)
  rain(d, 88, 178, 118, 148, 7, 1.6)
  local L, R = { { 78, 100, 14 }, { 74, 84, 13 }, { 82, 68, 13 }, { 86, 52, 12 } }, { { 166, 100, 15 }, { 172, 82, 14 }, { 162, 66, 13 }, { 158, 50, 12 } }
  local cs = {}
  for i = 1, 4 do cs[#cs + 1] = L[i]; cs[#cs + 1] = R[i] end
  for _, c in ipairs(cs) do d.dot(c[1], c[2], c[3] + 1.4) end
  for _, c in ipairs(cs) do d.hollow(c[1], c[2], c[3] - 0.8) end
  d.wipe({ 84, 36, 160, 36, 170, 100, 168, 112, 76, 112, 74, 100 })
  local folds = function() for _, c in ipairs({ { 104, 92, 15, 3.5 }, { 128, 78, 17, 3.7 }, { 106, 68, 13, 3.4 }, { 146, 96, 14, 3.9 }, { 143, 64, 12, 3.8 } }) do local p = {}; for i = 0, 8 do local a = c[4] + i * 0.28; p[#p + 1] = c[1] + cos(a) * c[3]; p[#p + 1] = c[2] + sin(a) * c[3] end; d.line(p, 2) end end
  d.white({ 12, 24, 30, 17, 60, 11, 110, 8, 170, 8, 212, 12, 234, 19, 214, 24, 196, 30, 176, 36, 160, 44, 84, 44, 70, 38, 50, 31, 30, 28 }, 2.5)   -- the anvil
  d.wipe({ 87, 38, 157, 38, 160, 60, 84, 60 }); folds()
  for i = 0, 4 do d.line({ 32 + i * 9, 23 - i * 0.6 + i % 2, 60 + i * 9, 22 + i * 3, 74 + i * 7, 25 + i * 4 }, 1); d.line({ 214 - i * 9, 19 + i * 0.6 + i % 2, 186 - i * 8, 20 + i * 2.6, 170 - i * 6, 24 + i * 4 }, 1) end
  for i = 0, 5 do d.line({ 70 + (i % 2) * 3, 118 - i * 3.4, 178 - i * 2, 118 - i * 3.4 }, 2.4) end                    -- its dark base
  d.poly({ 128, 116, 114, 134, 122, 134, 114, 150, 134, 129, 125, 129, 136, 116 })
  ground(d)
end
function P.lenticular(d)
  local function lens(x, y, w, up, dn, n)
    local function a(q) local u = (q - x) / w; return y - up * (1 - u * u) ^ 1.3 end
    local function b(q) local u = (q - x) / w; return y + dn * (1 - u * u) ^ 1.6 end
    body(d, x - w, x + w, a, b, 2.5, 4)
    for i = 1, n do local p = {}; for k = 0, 16 do local u = -0.8 + k * 0.1 + i * 0.02; p[#p + 1] = x + u * w; p[#p + 1] = y - up * (1 - u * u) ^ 1.3 * (1 - i * 1.0 / (n + 1)) + dn * 0.4 * i / n end; d.line(p, 1.2) end
  end
  d.white({ 20, 148, 62, 118, 80, 122, 116, 84, 128, 92, 138, 90, 168, 122, 184, 118, 224, 148 }, 2.5)
  d.white({ 97, 104, 116, 84, 128, 92, 138, 90, 152, 105, 143, 103, 136, 109, 126, 101, 116, 109, 108, 101 }, 1.5); for i = 0, 4 do d.line({ 142 + i * 8, 112 + i * 6, 130 + i * 9, 126 + i * 4 }, 1.3) end
  lens(126, 66, 92, 13, 8, 3); lens(118, 47, 74, 13, 7, 3); lens(124, 28, 50, 12, 6, 2); lens(212, 104, 24, 5, 3, 0)
  ground(d)
end
function P.mammatus(d)
  local rows = { { 110, 8, 10 }, { 97, 11, 13 }, { 78, 16, 20 }, { 50, 24, 30 } }      -- round pouches, the far ones first
  for r, q in ipairs(rows) do
    local rr = q[2] * 1.12
    for i = -1, 240 // q[3] + 1 do
      local x, y = (i + (r % 2) * 0.5) * q[3] * 1.35, q[1] + 2.5 * sin(i * 2.3 + r)
      local x0, x1 = math.max(0, x - rr), math.min(240, x + rr)
      if x1 - x0 > 5 then
        local function e(k) return function(z) local u = (z - x) / rr; return y + k * rr * sqrt(math.max(0, 1 - u * u)) end end
        body(d, x0, x1, e(-1), e(1), 2, rr / 8)
        for k = 1, r == 1 and 1 or r do                    -- the dark of its underside, bent like the pouch
          local p = {}
          for j = 0, 8 do local a = 0.35 + k * 0.1 + j * (2.44 - k * 0.2) / 8; local z = x + cos(a) * rr * (1 - k * 0.13); if z > 1 and z < 239 then p[#p + 1] = z; p[#p + 1] = y + sin(a) * rr * (1 - k * 0.13) end end
          if #p >= 4 then d.line(p, 1.3) end
        end
      end
    end
  end
  d.wipe({ 0, 0, 240, 0, 240, 38, 0, 38 })
  for i = 0, 9 do d.line({ 0, 4 + i * 3.7, 240, 4 + i * 3.7 }, i < 6 and 2 or 1.2) end
  ground(d)
end
function P.contrail(d)
  for i = 0, 17 do local y = 7 + i * 7.6; d.line({ 0, y, 240, y }, 1) end
  local p, n = {}, 26                                  -- an old one: wide and woolly
  for i = 0, n do local t = i / n; p[#p + 1] = 6 + t * 226; p[#p + 1] = 34 + t * 62 - 6 - 3 * math.abs(sin(i * 1.3)) end
  for i = n, 0, -1 do local t = i / n; p[#p + 1] = 6 + t * 226; p[#p + 1] = 34 + t * 62 + 5 + 4 * math.abs(sin(i * 1.1 + 1)) end
  d.white(p, 1.5)
  local function at(t, o) return 14 + t * 176 + o * 0.55, 128 - t * 100 + o end                                      -- a new one: two straight lines behind a small plane
  for _, o in ipairs({ -4, 4 }) do
    local x1, y1 = at(0, o * 1.7); local x2, y2 = at(0.95, o * 0.8)
    d.white({ x1 - 1.6, y1 - 3, x2, y2 - 0.6, x2, y2 + 0.6, x1 + 1.6, y1 + 3 }, 1.5)
  end
  local ax, ay = 0.87, -0.49
  local function pt(f, s) return 200 + ax * f - ay * s, 22 + ay * f + ax * s end
  local function shape(t) local o = {}; for i = 1, #t, 2 do local x, y = pt(t[i], t[i + 1]); o[#o + 1] = x; o[#o + 1] = y end return o end
  d.wipe(shape({ 20, -20, 20, 20, -18, 20, -18, -20 }))
  d.poly(shape({ 17, 0, 12, 2.4, -13, 2, -13, -2, 12, -2.4 })); d.poly(shape({ 5, 0, -6, 17, -10, 17, -4, 0, -10, -17, -6, -17 })); d.poly(shape({ -9, 0, -14, 7, -16, 7, -13, 0, -16, -7, -14, -7 }))
  ground(d)
end
function P.fog(d)
  local function big(x, y, h, w, open)
    local r = h * 0.22
    d.line({ x, y, x, y - h * 0.5 }, w * 1.6)
    if open then for i = 0, 11, 2 do local p = {}; for k = 0, 3 do local a = (i + k / 3) * pi / 6; p[#p + 1] = x + cos(a) * r * 1.3; p[#p + 1] = y - h * 0.68 + sin(a) * r * 1.3 end; d.line(p, w) end; return end
    for _, c in ipairs({ { -0.8, 0.55 }, { 0.8, 0.55 }, { 0, 0.8 }, { -0.5, 0.75 }, { 0.5, 0.75 } }) do d.dot(x + c[1] * r, y - h * c[2], r + w * 0.6) end
    for _, c in ipairs({ { -0.8, 0.55 }, { 0.8, 0.55 }, { 0, 0.8 }, { -0.5, 0.75 }, { 0.5, 0.75 }, { 0, 0.6 } }) do d.hollow(x + c[1] * r, y - h * c[2], r - w * 0.5) end
  end
  big(214, 98, 34, 1, true); big(182, 102, 42, 1, true); big(136, 116, 62, 1.4)
  for i = 0, 5 do d.line({ 110 + i * 22, 92 + i % 3 * 5, 128 + i * 22, 92 + i % 3 * 5 }, 1) end
  big(56, 146, 112, 3); for i = 0, 5 do d.line({ 62 + i * 3, 44 + i * 9, 82 - i, 44 + i * 9 }, 2) end
  for i = 0, 6 do local x, h = 92 + i * 21, 30 - i * 3; d.box(x, 148 - i * 3.4 - h * 0.8, 5 - i * 0.4, h * 0.8, i < 3 and 2 or 1) end
  d.line({ 92, 131, 160, 124 }, 2); d.line({ 160, 124, 218, 121 }, 1)
  for k = 0, 17 do                                     -- the fog lies over everything near the ground
    local y = 86 + k * 4.2
    local x = (k * 71) % 50 - 40
    for j = 0, 3 do
      local a, b = math.max(0, x), math.min(240, x + 44 + (k * 13 + j * 29) % 40)
      if b - a > 8 then d.wipe({ a, y - 1.5, b, y - 1.5, b, y + 1.5, a, y + 1.5 }); d.line({ a, y, b, y }, k > 8 and k % 2 == 0 and 1.6 or 1) end
      x = b + 14 + (k * 7 + j * 11) % 20
    end
  end
end
-- g: the canvas, s: the size; w: also a frame round it
function C.draw(U, g, id, x, y, s, frame)
  local d = U.pen(g, x, y, s)
  function d.wipe(p) local o = {}; for i = 1, #p, 2 do o[i] = x + math.floor(p[i] * s + 0.5); o[i + 1] = y + math.floor(p[i + 1] * s + 0.5) end; g:polygon(o, { fill = true, color = 0 }) end
  P[id](d)
  if frame then
    local w, h, lw = math.floor(240 * s), math.floor(160 * s), frame
    g:rect(x, y, w, h, { line_width = lw, radius = 1 })
  end
end

------------------------------------------------------------------ the words. lo, hi: kilometres, in the temperate parts of the world

C.list = {
  { 'cirrus', 'Cirrus', 'High', 5, 13, 'Latin for a curl of hair', 'White threads, hooks and feathers, so thin that the sun shines through. Made of ice crystals.', 'Often dry for now. When they thicken and spread over the sky, a change may come within a day or two.' },
  { 'cirrocumulus', 'Cirrocumulus', 'High', 5, 13, 'Small heaps, high up', 'Rows of tiny white grains or ripples without any shading. At arm\'s length each looks smaller than your little finger is wide.', 'Often dry, and often gone again soon. It may come before a change.' },
  { 'cirrostratus', 'Cirrostratus', 'High', 5, 13, 'A layer, high up', 'A thin milky veil. You still have a shadow, and there may be a halo, a large ring round the sun or moon.', 'When it thickens, rain or snow may follow within about a day.', 'Never look straight at the sun, not even through a veil. Hide it behind a roof or your hand and look beside it.' },
  { 'altocumulus', 'Altocumulus', 'Middle', 2, 7, 'Heaps in the middle', 'Many rounded lumps in patches or rows, with a shaded side. At arm\'s length each is about one to three fingers wide.', 'Often dry. On a warm, sticky morning, tall ones like little towers may come before thunder later in the day.' },
  { 'altostratus', 'Altostratus', 'Middle', 2, 7, 'A layer in the middle', 'A grey or bluish sheet over most of the sky. The sun is a pale spot, as if behind frosted glass, without a halo. No shadows.', 'Often comes before steady rain or snow, and may grow into nimbostratus.', 'Never look straight at the sun, even when it is dim.' },
  { 'nimbostratus', 'Nimbostratus', 'Low and middle', 0.5, 6, 'The rain layer', 'Thick, dark grey, without a shape, and it hides the sun. Rain or snow falls from it, often with ragged shreds below.', 'Rain or snow that is steady and often goes on for hours.' },
  { 'stratocumulus', 'Stratocumulus', 'Low', 0.3, 2, 'A layer of heaps', 'Big soft lumps or rolls, grey and white, often with blue gaps. At arm\'s length each is wider than three fingers.', 'Mostly dry and dull. It may bring a little drizzle or light snow.' },
  { 'stratus', 'Stratus', 'Low', 0, 2, 'Latin for spread out', 'A flat, even, grey layer with hardly any shape. It may hide hilltops and the tops of towers.', 'Dull, often with mist. It may bring drizzle or fine snow.' },
  { 'cumulus', 'Cumulus', 'Low', 0.3, 2, 'Latin for a heap', 'Separate white heaps with crisp edges, a flat base and a rounded top, like cauliflower. Blue sky in between.', 'Small ones often mean a fair day. If they keep growing taller, showers may follow.' },
  { 'cumulonimbus', 'Cumulonimbus', 'From low to high', 0.3, 13, 'The rain heap', 'A huge tower with a dark base. The top often spreads out flat, like an anvil.', 'Often heavy showers, and lightning and thunder. It may bring hail and strong gusts.', 'When you hear thunder, go indoors or into a car with a hard roof. Stay there until half an hour after the last thunder.' },
  { 'lenticular', 'Lenticular', 'Mostly middle', 2, 7, 'Shaped like a lens', 'Smooth and rounded like a lens or a stack of plates. It stands almost still near hills and mountains, while the wind blows through it.', 'Often a sign of strong wind higher up. On a mountain the wind may be rough.' },
  { 'mammatus', 'Mammatus', 'Under a larger cloud', 2, 8, 'Pouches that hang down', 'Rounded pouches that hang from the underside of a cloud, most often from the anvil of a thundercloud.', 'A thunderstorm is often near, or has just passed.', 'When you hear thunder, go indoors or into a car with a hard roof. Stay there until half an hour after the last thunder.' },
  { 'contrail', 'Contrail', 'High', 8, 13, 'Short for condensation trail', 'A straight white line behind a plane: water from its engines, frozen to ice in very cold air.', 'If it vanishes quickly the air up there is dry. If it stays and spreads the air is moist, and a change may come.' },
  { 'fog', 'Fog', 'On the ground', 0, 0.3, 'A cloud that touches the ground', 'You are inside the cloud. Everything further than a kilometre away is hidden, often much nearer things too.', 'After a clear, calm night it often lifts when the sun warms the ground. By the sea it may stay longer.' },
}
C.by = {}
for nr, c in ipairs(C.list) do
  C.by[c[1]] = { i = nr, id = c[1], name = c[2], band = c[3], lo = c[4], hi = c[5], means = c[6], know = c[7], weather = c[8], care = c[9] }
  C.list[nr] = C.by[c[1]]
end
-- the path: a question and its drawn choices, each a cloud ('=...') or another question
C.ask = {
  start = { 'What do you see?', 'The nearest will do', { { 'Wisps and threads', 'cirrus', 'wisps' }, { 'A sheet over the sky', 'altostratus', 'sheet' }, { 'Heaps or lumps', 'cumulus', 'heaps' }, { 'Something odd', 'lenticular', 'odd' } } },
  wisps = { 'What kind of wisps?', nil, { { 'Hooks and feathers', 'cirrus', '=cirrus' }, { 'A straight line', 'contrail', '=contrail' } } },
  sheet = { 'What is the sheet like?', 'Never look straight at the sun.', { { 'Thin, a halo or shadows', 'cirrostratus', '=cirrostratus' }, { 'Grey, the sun a pale spot', 'altostratus', '=altostratus' }, { 'Dark, steady rain or snow', 'nimbostratus', '=nimbostratus' }, { 'Low, flat and grey', 'stratus', '=stratus' }, { 'All around me', 'fog', '=fog' } } },
  heaps = { 'One heap, or many?', nil, { { 'Separate heaps, flat below', 'cumulus', '=cumulus' }, { 'A huge dark tower', 'cumulonimbus', '=cumulonimbus' }, { 'Many lumps together', 'altocumulus', 'lumps' } } },
  lumps = { 'How big is one lump?', 'Hold up your hand at arm\'s length, well away from the sun.', { { 'Tiny grains: high', 'cirrocumulus', '=cirrocumulus' }, { '1 to 3 fingers: middle', 'altocumulus', '=altocumulus' }, { 'Wider: low', 'stratocumulus', '=stratocumulus' } } },
  odd = { 'What is odd about it?', nil, { { 'Smooth as a lens', 'lenticular', '=lenticular' }, { 'Pouches hanging down', 'mammatus', '=mammatus' }, { 'A line behind a plane', 'contrail', '=contrail' }, { 'It is on the ground', 'fog', '=fog' } } },
}
return C
