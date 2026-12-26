-- The arithmetic of a quilt. Every length is a whole number of eighths of an inch, so nothing is rounded
-- until the end. Seams are 1/4 in: a patch is cut 1/2 in larger each way (4), a square for two triangles
-- 7/8 in larger (7), a square for four triangles 1 1/4 in larger (10).
local C = {}
C.WIDTH = 336                           -- 42 in of usable width
-- pieces, in units of the block's grid (n x n):
--   { 'R', x, y, w, h, fabric }                       a square or a rectangle
--   { 'H', x, y, corner, fabric, other }              a square of two triangles; corner 1 to 4: top left, top right, bottom right, bottom left
--   { 'Q', x, y, top, right, bottom, left }           a square of four triangles
--   { 'G', x, y, side, large, small }                 one large triangle, its long edge on that side ('t' 'b': 2 x 1, 'l' 'r': 1 x 2), and two small ones
local function log_cabin()
  local p = { { 'R', 3, 3, 1, 1, 1 } }
  for k = 1, 3 do
    local a, z = 3 - k, 3 + k
    p[#p + 1] = { 'R', a + 1, a, 2 * k - 1, 1, 2 }; p[#p + 1] = { 'R', z, a, 1, 2 * k, 2 }
    p[#p + 1] = { 'R', a + 1, z, 2 * k, 1, 3 }; p[#p + 1] = { 'R', a, a, 1, 2 * k + 1, 3 }
  end
  return p
end
local function geese() local p = {}; for y = 0, 3 do for x = 0, 2, 2 do p[#p + 1] = { 'G', x, y, 'b', 1, 2 } end end return p end
C.BLOCKS = {
  { 'nine', 'Nine patch', 3, { { 'R', 0, 0, 1, 1, 1 }, { 'R', 1, 0, 1, 1, 2 }, { 'R', 2, 0, 1, 1, 1 }, { 'R', 0, 1, 1, 1, 2 }, { 'R', 1, 1, 1, 1, 1 }, { 'R', 2, 1, 1, 1, 2 }, { 'R', 0, 2, 1, 1, 1 }, { 'R', 1, 2, 1, 1, 2 }, { 'R', 2, 2, 1, 1, 1 } } },
  { 'four', 'Four patch', 2, { { 'R', 0, 0, 1, 1, 1 }, { 'R', 1, 0, 1, 1, 2 }, { 'R', 0, 1, 1, 1, 2 }, { 'R', 1, 1, 1, 1, 1 } } },
  { 'pinwheel', 'Pinwheel', 2, { { 'H', 0, 0, 2, 1, 2 }, { 'H', 1, 0, 3, 1, 2 }, { 'H', 1, 1, 4, 1, 2 }, { 'H', 0, 1, 1, 1, 2 } } },
  { 'hourglass', 'Hourglass', 1, { { 'Q', 0, 0, 1, 2, 1, 2 } } },
  { 'log', 'Log cabin', 7, log_cabin() },
  { 'friend', 'Friendship star', 3, { { 'R', 0, 0, 1, 1, 2 }, { 'R', 2, 0, 1, 1, 2 }, { 'R', 1, 1, 1, 1, 1 }, { 'R', 0, 2, 1, 1, 2 }, { 'R', 2, 2, 1, 1, 2 },
    { 'H', 1, 0, 4, 1, 2 }, { 'H', 2, 1, 1, 1, 2 }, { 'H', 1, 2, 2, 1, 2 }, { 'H', 0, 1, 3, 1, 2 } } },
  { 'rail', 'Rail fence', 3, { { 'R', 0, 0, 3, 1, 1 }, { 'R', 0, 1, 3, 1, 3 }, { 'R', 0, 2, 3, 1, 2 } } },
  { 'churn', 'Churn dash', 3, { { 'H', 0, 0, 3, 1, 2 }, { 'H', 2, 0, 4, 1, 2 }, { 'H', 2, 2, 1, 1, 2 }, { 'H', 0, 2, 2, 1, 2 }, { 'R', 1, 1, 1, 1, 2 },
    { 'R', 1, 0, 1, 0.5, 2 }, { 'R', 1, 0.5, 1, 0.5, 1 }, { 'R', 1, 2, 1, 0.5, 1 }, { 'R', 1, 2.5, 1, 0.5, 2 }, { 'R', 0, 1, 0.5, 1, 2 }, { 'R', 0.5, 1, 0.5, 1, 1 }, { 'R', 2, 1, 0.5, 1, 1 }, { 'R', 2.5, 1, 0.5, 1, 2 } } },
  { 'geese', 'Flying geese', 4, geese() },
  { 'hst', 'Half-square triangles', 1, { { 'H', 0, 0, 4, 1, 2 } } },
  { 'sawtooth', 'Sawtooth star', 4, { { 'R', 0, 0, 1, 1, 2 }, { 'R', 3, 0, 1, 1, 2 }, { 'R', 0, 3, 1, 1, 2 }, { 'R', 3, 3, 1, 1, 2 }, { 'R', 1, 1, 2, 2, 1 },
    { 'G', 1, 0, 't', 2, 1 }, { 'G', 1, 3, 'b', 2, 1 }, { 'G', 0, 1, 'l', 2, 1 }, { 'G', 3, 1, 'r', 2, 1 } } },
  { 'ohio', 'Ohio star', 3, { { 'R', 0, 0, 1, 1, 2 }, { 'R', 2, 0, 1, 1, 2 }, { 'R', 1, 1, 1, 1, 1 }, { 'R', 0, 2, 1, 1, 2 }, { 'R', 2, 2, 1, 1, 2 },
    { 'Q', 1, 0, 2, 1, 2, 1 }, { 'Q', 1, 2, 2, 1, 2, 1 }, { 'Q', 0, 1, 1, 2, 1, 2 }, { 'Q', 2, 1, 1, 2, 1, 2 } } },
}
C.BLOCK = {}
for _, b in ipairs(C.BLOCKS) do C.BLOCK[b[1]] = b end

-- the patches as convex shapes { fabric, x1, y1, ... } in units
function C.shapes(id)
  local o = {}
  for _, p in ipairs(C.BLOCK[id][4]) do
    local k, x, y = p[1], p[2], p[3]
    if k == 'R' then o[#o + 1] = { p[6], x, y, x + p[4], y, x + p[4], y + p[5], x, y + p[5] }
    elseif k == 'H' then
      local q = { x, y, x + 1, y, x + 1, y + 1, x, y + 1 }
      local function at(c) c = (c - 1) % 4; return q[c * 2 + 1], q[c * 2 + 2] end
      for s = 0, 2, 2 do
        local c = p[4] + s
        local ax, ay = at(c - 1); local bx, by = at(c); local cx, cy = at(c + 1)
        o[#o + 1] = { s == 0 and p[5] or p[6], ax, ay, bx, by, cx, cy }
      end
    elseif k == 'Q' then
      local mx, my = x + 0.5, y + 0.5
      o[#o + 1] = { p[4], x, y, x + 1, y, mx, my }; o[#o + 1] = { p[5], x + 1, y, x + 1, y + 1, mx, my }
      o[#o + 1] = { p[6], x + 1, y + 1, x, y + 1, mx, my }; o[#o + 1] = { p[7], x, y + 1, x, y, mx, my }
    else
      local d, a, b = p[4], p[5], p[6]
      if d == 'b' then o[#o + 1] = { a, x, y + 1, x + 1, y, x + 2, y + 1 }; o[#o + 1] = { b, x, y, x + 1, y, x, y + 1 }; o[#o + 1] = { b, x + 1, y, x + 2, y, x + 2, y + 1 }
      elseif d == 't' then o[#o + 1] = { a, x, y, x + 2, y, x + 1, y + 1 }; o[#o + 1] = { b, x, y, x + 1, y + 1, x, y + 1 }; o[#o + 1] = { b, x + 2, y, x + 2, y + 1, x + 1, y + 1 }
      elseif d == 'l' then o[#o + 1] = { a, x, y, x + 1, y + 1, x, y + 2 }; o[#o + 1] = { b, x, y, x + 1, y, x + 1, y + 1 }; o[#o + 1] = { b, x + 1, y + 1, x + 1, y + 2, x, y + 2 }
      else o[#o + 1] = { a, x + 1, y, x + 1, y + 2, x, y + 1 }; o[#o + 1] = { b, x, y, x + 1, y, x, y + 1 }; o[#o + 1] = { b, x, y + 1, x + 1, y + 2, x, y + 2 } end
    end
  end
  return o
end

local function up(a, b) return (a + b - 1) // b end

-- q: block, u (one unit of the block, in eighths), cols, rows, map (fabric of each of the block's roles),
--    plain (0, or the fabric of every other block), border (eighths), bfab, binding (0, or a fabric), backing
function C.plain_at(q, r, c) return (q.plain or 0) > 0 and (r + c) % 2 == 1 end
function C.size(q)
  local b = C.BLOCK[q.block][3] * q.u
  return b * q.cols + 2 * q.border, b * q.rows + 2 * q.border, b
end
function C.plan(q)
  local W, H, B = C.size(q)
  local n = q.cols * q.rows
  local np = (q.plain or 0) > 0 and n // 2 or 0
  local out = { w = W, h = H, block = B, blocks = n - np, plain = np, fabrics = {} }
  local need = { {}, {}, {}, {} }                      -- need[fabric][key] = { kind, a, b, pieces }
  local function add(f, kind, a, b, count)
    if a < b then a, b = b, a end
    local key = kind .. a .. 'x' .. b
    local e = need[f][key]
    if not e then e = { kind = kind, a = a, b = b, n = 0 }; need[f][key] = e; need[f][#need[f] + 1] = e end
    e.n = e.n + count
  end
  local function f(role) return q.map[role] end
  for _, p in ipairs(C.BLOCK[q.block][4]) do
    local k, u, m = p[1], q.u, n - np
    if k == 'R' then add(f(p[6]), 'rect', math.floor(p[4] * u + 0.5) + 4, math.floor(p[5] * u + 0.5) + 4, m)
    elseif k == 'H' then add(f(p[5]), 'half', u + 7, u + 7, m); add(f(p[6]), 'half', u + 7, u + 7, m)
    elseif k == 'Q' then for i = 4, 7 do add(f(p[i]), 'quarter', u + 10, u + 10, m) end
    else add(f(p[5]), 'quarter', 2 * u + 10, 2 * u + 10, m); add(f(p[6]), 'half', u + 7, u + 7, 2 * m) end
  end
  if np > 0 then add(q.plain, 'rect', B + 4, B + 4, np) end
  for i = 1, 4 do
    local e = { cuts = {}, len = 0 }
    table.sort(need[i], function(a, b) if a.b ~= b.b then return a.b > b.b end; if a.a ~= b.a then return a.a > b.a end; return a.kind > b.kind end)
    for _, c in ipairs(need[i]) do
      c.cut = c.kind == 'half' and up(c.n, 2) or c.kind == 'quarter' and up(c.n, 4) or c.n
      local s1 = C.WIDTH >= c.a and up(c.cut, C.WIDTH // c.a) or nil          -- strips as high as the short side
      local s2 = C.WIDTH >= c.b and up(c.cut, C.WIDTH // c.b) or nil          -- or as high as the long side
      if s1 and (not s2 or s1 * c.b <= s2 * c.a) then c.strips, c.high = s1, c.b else c.strips, c.high = s2, c.a end
      c.len = c.strips * c.high
      e.len = e.len + c.len; e.cuts[#e.cuts + 1] = c
    end
    out.fabrics[i] = e
  end
  local function strips(fab, kind, total, high, lost)   -- strips joined end to end; each join takes `lost`
    local k = up(total - lost, C.WIDTH - lost)
    local e = out.fabrics[fab]
    e.cuts[#e.cuts + 1] = { kind = kind, a = total, b = high, n = k, cut = k, strips = k, high = high, len = k * high }
    e.len = e.len + k * high
  end
  if q.border > 0 then
    out.side, out.top = H - 2 * q.border + 4, W + 4     -- two sides first, then the top and the bottom
    strips(q.bfab, 'border', 2 * out.side + 2 * out.top, q.border + 4, 4)
  end
  if q.binding > 0 then strips(q.binding, 'binding', 2 * W + 2 * H + 80, 20, 20) end   -- 10 in to spare; joins on the slant take 2 1/2 in
  for i = 1, 4 do local e = out.fabrics[i]; e.eighths = up(e.len, 36); e.metres = C.metres(e.len) end
  if q.backing then
    local a, b = W + 64, H + 64                         -- 4 in more on every side
    local p1, p2 = up(a - 4, C.WIDTH - 4), up(b - 4, C.WIDTH - 4)
    local l1, l2 = p1 * b, p2 * a
    local k = { w = a, h = b, panels = l1 <= l2 and p1 or p2, long = l1 <= l2 and b or a, len = math.min(l1, l2) }
    k.eighths, k.metres = up(k.len, 36), C.metres(k.len)
    out.backing = k
  end
  return out
end
-- up to the next 10 cm, as tenths of a metre: an eighth of an inch is 0.3175 cm
function C.metres(len) return up(len * 3175, 100000) end

function C.frac(e)                      -- 28 -> '3 1/2'
  local w, r = e // 8, e % 8
  if r == 0 then return tostring(w) end
  local d = 8
  while r % 2 == 0 do r, d = r // 2, d // 2 end
  return (w > 0 and w .. ' ' or '') .. r .. '/' .. d
end
function C.cm(e) return (('%.1f'):format(e * 0.3175):gsub('%.0$', '')) end
function C.yards(n) return C.frac(n) .. (n > 8 and ' yards' or ' yard') end
function C.m(n) return n // 10 .. '.' .. n % 10 .. ' m' end
return C
