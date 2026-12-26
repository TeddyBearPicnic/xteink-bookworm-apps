-- Light Study (MIT): simple shapes under a lamp that you move. The light is worked out, not drawn by heart: for
-- every hatching line the app looks along it, asks what it meets there, how that surface is turned to the lamp and
-- whether something is in the way. The eye is far off and looks down 24 degrees; the lamp is far off too.
-- light.txt keeps the lamp, sketches.txt the list of drawings from memory, s<id>.txt their strokes.
local U = require('ui')
local W, H = kit.W, kit.H
local sin, cos, sqrt, floor = math.sin, math.cos, math.sqrt, math.floor
local PITCH = math.rad(24)
local SP, CP = sin(PITCH), cos(PITCH)
local SX, SY, SW, SH = 12, 74, 456, 396          -- the scene on the screen
local OX, OY = 228, 268                          -- the middle of the table, in the scene
local BACK = 128                                 -- the far edge of the table, above OY
local DX, DY, DR = 112, 606, 100                 -- the dial: the table from above
local shape, lx, ly, labels = 'ball', -0.62, 0.30, false       -- the lamp on the dial: right, and towards you, 0..1
local sketches, sk, pad, way, outline = {}, nil, nil, 'side', false     -- sk: { id, shape, lx, ly, day }
local drag = nil

local real, hush = kit.refresh, false            -- fewer screens while the lamp is moving
function kit.refresh() if not hush then real() end end

------------------------------------------------------------------ solids; x right, y away, z up

local function ball(r)                           -- each gives the nearest hit after t0: t, and the surface's direction
  return function(ox, oy, oz, dx, dy, dz, t0)
    local pz = oz - r
    local b, c = ox * dx + oy * dy + pz * dz, ox * ox + oy * oy + pz * pz - r * r
    local q = b * b - c
    if q <= 0 then return end
    local t = -b - sqrt(q)
    if t > t0 then return t, (ox + t * dx) / r, (oy + t * dy) / r, (pz + t * dz) / r end
  end
end
local function cylinder(r, h)
  return function(ox, oy, oz, dx, dy, dz, t0)
    local a, b, c = dx * dx + dy * dy, ox * dx + oy * dy, ox * ox + oy * oy - r * r
    local q = b * b - a * c
    local best, nx, ny, nz
    if q > 0 and a > 1e-9 then
      local t = (-b - sqrt(q)) / a
      local z = oz + t * dz
      if t > t0 and z >= 0 and z <= h then best, nx, ny, nz = t, (ox + t * dx) / r, (oy + t * dy) / r, 0 end
    end
    if dz < -1e-9 then
      local t = (h - oz) / dz
      local x, y = ox + t * dx, oy + t * dy
      if t > t0 and x * x + y * y <= r * r and (not best or t < best) then best, nx, ny, nz = t, 0, 0, 1 end
    end
    return best, nx, ny, nz
  end
end
local function cone(r, h)
  local k = r / h
  local l = sqrt(1 + k * k)
  return function(ox, oy, oz, dx, dy, dz, t0)
    local p = oz - h
    local a = dx * dx + dy * dy - k * k * dz * dz
    local b = ox * dx + oy * dy - k * k * p * dz
    local c = ox * ox + oy * oy - k * k * p * p
    local q = b * b - a * c
    if q <= 0 or math.abs(a) < 1e-9 then return end
    local s = sqrt(q)
    local t1, t2 = (-b - s) / a, (-b + s) / a
    if t1 > t2 then t1, t2 = t2, t1 end
    for i = 1, 2 do
      local t = i == 1 and t1 or t2
      local z = oz + t * dz
      if t > t0 and z >= 0 and z <= h then
        local x, y = ox + t * dx, oy + t * dy
        local m = sqrt(x * x + y * y)
        if m < 1e-6 then return t, 0, 0, 1 end
        return t, x / m / l, y / m / l, k / l
      end
    end
  end
end
-- a solid with flat sides: a list of planes { nx, ny, nz, d }, the inside is n.p <= d
local function planes(list, turn, scale)
  local ct, st, out = cos(turn), sin(turn), {}
  for i, p in ipairs(list) do
    local l = sqrt(p[1] ^ 2 + p[2] ^ 2 + p[3] ^ 2)
    out[i] = { (p[1] * ct - p[2] * st) / l, (p[1] * st + p[2] * ct) / l, p[3] / l, p[4] / l * (scale or 1) }
  end
  return out
end
local function faceted(ps)
  return function(ox, oy, oz, dx, dy, dz, t0)
    local a, b, n = t0, 1e9, nil
    for i = 1, #ps do
      local p = ps[i]
      local v, w = p[1] * dx + p[2] * dy + p[3] * dz, p[4] - p[1] * ox - p[2] * oy - p[3] * oz
      if v < -1e-9 then local t = w / v; if t > a then a, n = t, p end
      elseif v > 1e-9 then local t = w / v; if t < b then b = t end
      elseif w < 0 then return end
      if a > b then return end
    end
    if n then return a, n[1], n[2], n[3] end
  end
end
local function both(x, y, z, d) return { x, y, z, d }, { -x, y, z, d } end
local function set(...) local o = {}; for _, v in ipairs({ ... }) do o[#o + 1] = v end return o end
local function add(o, a, b) o[#o + 1] = a; if b then o[#o + 1] = b end end
local function head_parts()                      -- looks towards you (-y) before it is turned
  local skull = set({ 0, -1, 0, 75 }, { 0, 1, 0, 104 }, { 0, 0, 1, 272 }, { 0, 0, -1, -165 }, { 0, -0.6, 0.8, 232 }, { 0, 0.6, 0.8, 246 }, { 0, 0.75, -0.66, -46 })
  add(skull, both(1, 0, 0, 72)); add(skull, both(0.7, 0, 0.71, 218)); add(skull, both(0.8, -0.6, 0, 88)); add(skull, both(0.75, 0.66, 0, 100))
  local face = set({ 0, -1, 0, 68 }, { 0, 1, 0, 44 }, { 0, 0, 1, 166 }, { 0, 0, -1, -62 }, { 0, 0.5, -0.866, -66 })
  add(face, both(0.944, 0, -0.33, 12.4)); add(face, both(0.7, -0.7, -0.12, 66))
  local nose = set({ 0, 1, 0, -68.6 }, { 0, 0, -1, -112 }); add(nose, both(0.82, -0.5, 0.283, 80.7))
  local mouth = set({ 0, 1, 0, -68.6 }, { 0, -1, 0, 77 }, { 0, -0.5, 0.87, 124 }, { 0, -0.5, -0.87, -33 }); add(mouth, both(0.7, -0.7, 0, 72))
  local neck = set({ 0, -1, 0, 30 }, { 0, 1, 0, 66 }, { 0, 0, 1, 180 }, { 0, 0, -1, 0 }); add(neck, both(1, 0, 0, 40)); add(neck, both(0.7, -0.7, 0, 38)); add(neck, both(0.7, 0.7, 0, 62))
  return { skull, face, nose, mouth, neck }
end
local SHAPES = {
  { 'ball', 'Ball', function() return { ball(104) } end, { -106, 106, -12, 204 } },
  { 'box', 'Box', function() return { faceted(planes({ { 1, 0, 0, 82 }, { -1, 0, 0, 82 }, { 0, 1, 0, 82 }, { 0, -1, 0, 82 }, { 0, 0, 1, 160 }, { 0, 0, -1, 0 } }, math.rad(32))) } end, { -118, 118, -52, 200 }, true },
  { 'cylinder', 'Cylinder', function() return { cylinder(78, 188) } end, { -80, 80, -36, 210 } },
  { 'cone', 'Cone', function() return { cone(100, 212) } end, { -102, 102, -44, 196 } },
  { 'head', 'Head', function() local o = {}; for i, p in ipairs(head_parts()) do o[i] = faceted(planes(p, math.rad(-36), 0.84)) end return o end, { -112, 112, -36, 240 }, true },
}
local BY = {}
for _, s in ipairs(SHAPES) do BY[s[1]] = s end

------------------------------------------------------------------ outlines, as lists of points: x to the right, u up

local function ring(r, z, a, b, n) local p = {}; for i = 0, n do local t = a + (b - a) * i / n; p[#p + 1] = r * cos(t); p[#p + 1] = r * sin(t) * SP + z * CP end return p end
local function edges_of(parts, solids)           -- the edges of flat-sided solids, without what is hidden
  local out = {}
  for _, ps in ipairs(parts) do
    local on = {}                                -- the corners on each pair of planes
    for i = 1, #ps do
      for j = i + 1, #ps do
        for k = j + 1, #ps do
          local a, b, c = ps[i], ps[j], ps[k]
          local bx, by, bz = b[2] * c[3] - b[3] * c[2], b[3] * c[1] - b[1] * c[3], b[1] * c[2] - b[2] * c[1]
          local det = a[1] * bx + a[2] * by + a[3] * bz
          if math.abs(det) > 1e-6 then
            local cx, cy, cz = c[2] * a[3] - c[3] * a[2], c[3] * a[1] - c[1] * a[3], c[1] * a[2] - c[2] * a[1]
            local dx, dy, dz = a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1]
            local x, y, z = (a[4] * bx + b[4] * cx + c[4] * dx) / det, (a[4] * by + b[4] * cy + c[4] * dy) / det, (a[4] * bz + b[4] * cz + c[4] * dz) / det
            local fine = true
            for _, p in ipairs(ps) do if p[1] * x + p[2] * y + p[3] * z > p[4] + 0.01 then fine = false break end end
            if fine then for _, key in ipairs({ i * 100 + j, i * 100 + k, j * 100 + k }) do on[key] = on[key] or {}; local l = on[key]; l[#l + 1] = { x, y, z } end end
          end
        end
      end
    end
    for key, l in pairs(on) do
      local p, q = ps[key // 100], ps[key % 100]
      local fp, fq = -p[2] * CP + p[3] * SP > 1e-6, -q[2] * CP + q[3] * SP > 1e-6
      local a, b, far = l[1], l[1], 1
      for _, v in ipairs(l) do for _, w in ipairs(l) do local d = (v[1] - w[1]) ^ 2 + (v[2] - w[2]) ^ 2 + (v[3] - w[3]) ^ 2; if d > far then a, b, far = v, w, d end end end
      if far > 4 and (fp or fq) then
        local n, from = math.max(2, floor(sqrt(far) / 3)), nil
        for i = 0, n + 1 do
          local seen = false
          local x, y, z = a[1] + (b[1] - a[1]) * i / n, a[2] + (b[2] - a[2]) * i / n, a[3] + (b[3] - a[3]) * i / n
          if i <= n then
            seen = true
            for _, hit in ipairs(solids) do if hit(x, y - CP, z + SP, 0, -CP, SP, 0) or hit(x, y - 900 * CP, z + 900 * SP, 0, CP, -SP, 0) and (hit(x, y - 900 * CP, z + 900 * SP, 0, CP, -SP, 0)) < 898.5 then seen = false break end end
          end
          if seen and not from then from = i
          elseif not seen and from then
            local e = i - 1
            if e > from then
              local x1, y1, z1 = a[1] + (b[1] - a[1]) * from / n, a[2] + (b[2] - a[2]) * from / n, a[3] + (b[3] - a[3]) * from / n
              local x2, y2, z2 = a[1] + (b[1] - a[1]) * e / n, a[2] + (b[2] - a[2]) * e / n, a[3] + (b[3] - a[3]) * e / n
              out[#out + 1] = { x1, y1 * SP + z1 * CP, x2, y2 * SP + z2 * CP }
            end
            from = nil
          end
        end
      end
    end
    pcall(function() ctx.budget:extend() end)
  end
  return out
end
local made = {}                                  -- the solids and outline of the shape in use
local function build(name)
  if made.name == name then return made end
  local solids, lines = BY[name][3](), nil
  local PI = math.pi
  if name == 'ball' then lines = {}; local p = {}; for i = 0, 48 do local t = i * PI / 24; p[#p + 1] = 104 * cos(t); p[#p + 1] = 104 * CP + 104 * sin(t) end; lines[1] = p
  elseif name == 'cylinder' then lines = { ring(78, 188, 0, 2 * PI, 40), ring(78, 0, PI, 2 * PI, 22), { -78, 0, -78, 188 * CP }, { 78, 0, 78, 188 * CP } }
  elseif name == 'cone' then
    local t = math.asin(100 * SP / (212 * CP))
    local p = ring(100, 0, PI - t, 2 * PI + t, 30)
    p[#p + 1] = 0; p[#p + 1] = 212 * CP; p[#p + 1] = p[1]; p[#p + 1] = p[2]
    lines = { p }
  elseif name == 'box' then lines = edges_of({ planes({ { 1, 0, 0, 82 }, { -1, 0, 0, 82 }, { 0, 1, 0, 82 }, { 0, -1, 0, 82 }, { 0, 0, 1, 160 }, { 0, 0, -1, 0 } }, math.rad(32)) }, solids)
  else local ps = {}; for i, p in ipairs(head_parts()) do ps[i] = planes(p, math.rad(-36), 0.84) end; lines = edges_of(ps, solids) end
  made = { name = name, solids = solids, lines = lines }
  return made
end

------------------------------------------------------------------ light

local function lamp(x, y)                        -- the direction to the lamp, from its place on the dial
  local r = math.min(1, sqrt(x * x + y * y))
  local el = math.rad(89 - 76 * r)
  if r < 0.01 then return 0, 0, 1 end
  return x / r * cos(el), -y / r * cos(el), sin(el)
end
-- what the eye meets at (x, u): 0 bare, 1 light, 2 halftone, 3 core shadow (or the shadow side), 4 reflected light, 5 cast shadow
local function seer(name, x0, y0)
  local solids, flat = build(name).solids, BY[name][5]
  local lx_, ly_, lz_ = lamp(x0, y0)
  local many = #solids > 1
  local one = solids[1]
  local function dark(x, y, z) for i = 1, #solids do if solids[i](x, y, z, lx_, ly_, lz_, 0.05) then return true end end return false end
  return function(x, u)
    local oy, oz = u * SP - 900 * CP, u * CP + 900 * SP
    local t, nx, ny, nz
    if many then
      for i = 1, #solids do local a, b, c, d = solids[i](x, oy, oz, 0, CP, -SP, 0); if a and (not t or a < t) then t, nx, ny, nz = a, b, c, d end end
    else t, nx, ny, nz = one(x, oy, oz, 0, CP, -SP, 0) end
    if not t then
      if u > BACK then return 0, 0 end
      return dark(x, u / SP, 0) and 5 or 0, 0
    end
    local d = nx * lx_ + ny * ly_ + nz * lz_
    if d > 0.001 then
      if many and dark(x + nx, oy + t * CP + ny, oz - t * SP + nz) then return 5, d end
      return d > 0.55 and 1 or 2, d
    end
    if flat then return 3, d end
    -- in the shade: the table throws light back at what looks down or away from the lamp
    return 0.5 * -d + 0.25 * (1 - nz) < 0.34 and 3 or 4, d
  end
end

local scene = {}
local function hatch(out, see, x, u, dx, du, n, want)       -- the parts of one line where want(kind) is true
  local on, from = false, 0
  for i = 0, n + 1 do
    local now = i <= n and want[see(x + dx * i, u + du * i)] or false
    if now ~= on then
      local a, b = i - 1, i                      -- find the edge more exactly
      if i > n then a = n; b = n
      elseif i == 0 then a, b = 0, 0
      else for _ = 1, 4 do local m = (a + b) / 2; if (want[see(x + dx * m, u + du * m)] or false) == on then a = m else b = m end end end
      if now then from = b
      elseif a - from > 0.35 then out[#out + 1] = floor(x + dx * from + 0.5); out[#out + 1] = floor(u + du * from + 0.5); out[#out + 1] = floor(x + dx * a + 0.5); out[#out + 1] = floor(u + du * a + 0.5) end
      on = now
    end
  end
end
local ALL, DEEP, SOFT, CAST = { [3] = true, [4] = true, [5] = true }, { [3] = true }, { [2] = true, [3] = true, [4] = true, [5] = true }, { [5] = true }
local function compute(name, x0, y0)
  if scene.name == name and scene.x == x0 and scene.y == y0 then return scene end
  local see, b, flat = seer(name, x0, y0), BY[name][4], BY[name][5]
  local out, far = {}, {}
  local x1, x2, u1, u2 = b[1], b[2], b[3], b[4]
  local none = { [3] = true, [5] = true }        -- every other line only in the core
  local k = 0
  for c = x1 - u2, x2 - u1, 9 do                 -- lines that rise to the right: x - u = c
    k = k + 1
    local ax = math.max(x1, u1 + c)
    local n = floor((math.min(x2, u2 + c) - ax) / 5)
    -- on an object: the shade; the table's shadow gets its own, level lines
    local want = k % 4 == 0 and SOFT or (flat or k % 2 == 0) and ALL or none
    hatch(out, function(x, u) local v = see(x, u); if v == 5 then local _, d = see(x, u); if d == 0 then return 0 end end return v end, ax, ax - c, 5, 5, n, want)
    if k % 6 == 0 then pcall(function() ctx.budget:extend() end) end
  end
  k = 0
  for c = x1 + u1, x2 + u2, flat and 18 or 9 do             -- and across them where it is darkest: x + u = c
    k = k + 1
    local ax = math.max(x1, c - u2)
    hatch(out, see, ax, c - ax, 5, -5, floor((math.min(x2, c - u1) - ax) / 5), DEEP)
    if k % 6 == 0 then pcall(function() ctx.budget:extend() end) end
  end
  for u = floor(BACK) - 4, OY - SH + 4, -7 do
    hatch(far, function(x, v) local c, d = see(x, v); return d == 0 and c or 0 end, 4 - OX, u, 6, 0, (SW - 8) // 6, CAST)
    if u % 3 == 0 then pcall(function() ctx.budget:extend() end) end
  end
  scene = { name = name, x = x0, y = y0, segs = out, cast = far, see = see }
  return scene
end
local NAMES = { 'light', 'halftone', 'core shadow', 'reflected light', 'cast shadow' }
local function marks(sc)                         -- one good spot for each kind: inside its own area, far from its edge
  if sc.marks then return sc.marks end
  local b, flat = BY[sc.name][4], BY[sc.name][5]
  local kind, best, bright = {}, {}, {}
  local G = 12
  for j = 0, SH // G do
    for i = 0, SW // G do
      local x, u = i * G - OX, OY - j * G
      if x >= 6 - OX and u >= OY - SH + 12 and u < math.max(b[4], BACK) then
        local c, d = sc.see(x, u)
        if c == 5 and d ~= 0 then c = 0 end      -- a shadow of the head on itself: only the table's gets the name
        if c > 0 then kind[j * 100 + i] = c; if c == 1 then bright[j * 100 + i] = d end end
      end
    end
    if j % 5 == 0 then pcall(function() ctx.budget:extend() end) end
  end
  for key, c in pairs(kind) do
    do
      local n = bright[key] and bright[key] * 14 or 0
      for dj = -2, 2 do for di = -2, 2 do if kind[key + dj * 100 + di] == c then n = n + 1 end end end
      local x, u = key % 100 * G - OX, OY - key // 100 * G
      n = n - math.abs(x) / 1000 + u / 10000
      if not best[c] or n > best[c][3] then best[c] = { x, u, n } end
    end
  end
  local left, right = {}, {}
  for c = 1, 5 do
    local m = best[c]
    if m then
      local word = flat and (c == 1 and 'light side' or c == 3 and 'shadow side') or NAMES[c]
      local q = { word, OX + m[1], OY - m[2], 0, c == 5 and -26 or 40 }
      local l = (sc.x < 0) == (c <= 2)            -- light and halftone on the lamp's side, the shadows on the other
      table.insert(l and left or right, q)
    end
  end
  for _, col in ipairs({ left, right }) do
    table.sort(col, function(p, q) return p[3] < q[3] end)
    local y = 12
    for i, q in ipairs(col) do q[4] = math.max(y, math.min(SH - 34 - (#col - i) * 34, q[3] - q[5])); y = q[4] + 34 end
  end
  sc.marks = { left, right }
  return sc.marks
end

------------------------------------------------------------------ drawing the scene

local function lamp_at(x0, y0) local a, b, c = lamp(x0, y0); return math.max(24, math.min(SW - 24, floor(OX + a * 215))), math.max(24, math.min(SH - 24, floor(OY - 80 - (b * SP + c * CP) * 172))) end
local function bulb(g, x, y, r)
  g:circle(x, y, r, { fill = true, color = 0 }); g:circle(x, y, r, { line_width = 2 })
  for i = 0, 7 do local t = i * math.pi / 4; g:line(floor(x + cos(t) * (r + 4) + 0.5), floor(y + sin(t) * (r + 4) + 0.5), floor(x + cos(t) * (r + 9) + 0.5), floor(y + sin(t) * (r + 9) + 0.5), { line_width = 2 }) end
end
local function draw_lines(g, name, x, y, s, w)
  for _, l in ipairs(build(name).lines) do
    local p = {}
    for i = 1, #l, 2 do p[i] = x + floor((OX + l[i]) * s + 0.5); p[i + 1] = y + floor((OY - l[i + 1]) * s + 0.5) end
    g:polyline(p, { line_width = w or 3 })
  end
end
local function table_edge(g, name, x, y, s)      -- the far edge of the table, behind the object
  local see = build(name).solids
  local yy, from = y + floor((OY - BACK) * s), 0
  local oy, oz = BACK * SP - 900 * CP, BACK * CP + 900 * SP
  for i = 0, SW // 4 + 1 do
    local free = i <= SW // 4
    if free then for _, hit in ipairs(see) do if hit(i * 4 - OX, oy, oz, 0, CP, -SP, 0) then free = false break end end end
    if free and not from then from = i elseif not free and from then if i > from then g:line(x + floor(from * 4 * s), yy, x + floor(math.min(SW, i * 4) * s), yy) end; from = nil end
  end
end
local function draw_scene(g, sc, x, y, s, lab, bare)
  for _, l in ipairs({ sc.segs, sc.cast }) do
    for i = 1, #l, 4 do g:line(x + floor((OX + l[i]) * s), y + floor((OY - l[i + 1]) * s), x + floor((OX + l[i + 2]) * s), y + floor((OY - l[i + 3]) * s)) end
  end
  table_edge(g, sc.name, x, y, s)
  draw_lines(g, sc.name, x, y, s, s < 0.8 and 2 or 3)
  if lab then
    local m = marks(sc)
    for k = 1, 2 do
      for _, q in ipairs(m[k]) do
        local w = kit.width(kit.font('small'), q[1])
        local tx = k == 1 and x + 8 or x + SW - 8 - w
        local ty, mx, my = y + floor(q[4]), x + q[2], y + q[3]
        local ex = k == 1 and tx + w + 6 or tx - 6
        g:line(ex, ty + 11, mx, my, { line_width = 5, color = 0 }); g:line(ex, ty + 11, mx, my, { line_width = 2 })
        g:circle(mx, my, 6, { fill = true, color = 0 }); g:circle(mx, my, 4, { fill = true })
        g:rect(tx - 5, ty - 2, w + 10, 25, { fill = true, color = 0 }); g:text(tx, ty, q[1], { font = kit.font('small') })
      end
    end
  elseif not bare then
    local bx, by = lamp_at(sc.x, sc.y)
    if sc.see(bx - OX, OY - by) == 0 then bulb(g, x + floor(bx * s), y + floor(by * s), 9) end
  end
end
local function dial(g, cx, cy, r, x0, y0)
  g:circle(cx, cy, r, { line_width = 2 }); g:circle(cx, cy, r * 62 // 100, { line_width = 1 }); g:circle(cx, cy, r * 3 // 10, { line_width = 1 })
  g:rect(cx - 5, cy - 5, 10, 10, { fill = true })
  local px, py = cx + floor(x0 * r * 0.9), cy + floor(y0 * r * 0.9)
  g:line(cx, cy, px, py, { line_width = 2 }); bulb(g, px, py, r > 60 and 11 or 6)
end
local function words(x, y)
  local r = sqrt(x * x + y * y)
  if r < 0.2 then return 'straight above' end
  local a, o = math.deg(math.atan(y, x)), nil                   -- 0 right, 90 towards you
  local k = floor((a + 382.5) / 45) % 8
  o = ({ [0] = 'from the right', 'from the front, right', 'from the front', 'from the front, left', 'from the left', 'from behind, left', 'from behind', 'from behind, right' })[k]
  return (r < 0.5 and 'high, ' or r < 0.8 and 'halfway up, ' or 'low, ') .. o
end

------------------------------------------------------------------ storage

local function save() kit.write('light.txt', table.concat({ shape, floor(lx * 1000), floor(ly * 1000), labels and 1 or 0 }, ' ')) end
local function save_sketches() local r = {}; for i, s in ipairs(sketches) do r[i] = { s.id, s.shape, floor(s.lx * 1000), floor(s.ly * 1000), s.day } end; U.save('sketches.txt', r) end
local function strokes(s) s.strokes = s.strokes or U.text_strokes(kit.read('s' .. s.id .. '.txt')); return s.strokes end
local function start_pad()
  pad = U.pad({ x = SX, y = SY, w = SW, h = SH, strokes = sk and strokes(sk) or {}, pen = pad and pad.pen or 3 })
  pad.changed = function()
    if not sk then
      local id = 0
      for _, s in ipairs(sketches) do id = math.max(id, s.id) end
      sk = { id = id + 1, shape = shape, lx = lx, ly = ly, day = U.today() }; table.insert(sketches, 1, sk); save_sketches()
    end
    sk.strokes = pad.strokes; kit.write('s' .. sk.id .. '.txt', U.strokes_text(pad.strokes))
  end
end
local function print_sheet()
  local g = U.svg()
  local sc = compute(shape, lx, ly)
  g:text(32, 20, BY[shape][2], { font = kit.font('large') }); U.right(g, 488, 28, 'Light ' .. words(lx, ly))
  g:raw('<g transform="translate(32 62)">'); draw_scene(g, sc, 0, 0, 1, labels); g:raw('</g>'); g:rect(32, 62, SW, SH, { line_width = 2 })
  g:rect(32, 478, SW, SH, { line_width = 2 })
  if sk then g:raw('<g transform="translate(32 478)">'); U.draw_strokes(g, strokes(sk), 0, 0); g:raw('</g>'); g:text(40, 884, 'From memory, ' .. U.date(sk.day, true), { font = kit.font('small') })
  else g:text(40, 884, 'Cover the top and draw it from memory. Then compare.', { font = kit.font('small') }) end
  U.export('lightstudy', BY[shape][2] .. (sk and ' from memory ' .. sk.id or ' ' .. words(lx, ly):gsub(',', '')) .. '.html', U.page_html(BY[shape][2] .. ', light ' .. words(lx, ly), g:done(), 520, 920))
end

------------------------------------------------------------------ screens

local S = {}
local function icon(gg, name, x, y)
  local d = U.pen(gg, x, y, 1)
  if name == 'ball' then d.disc(22, 20, 16, 2) for i = 0, 2 do d.line({ 24 + i * 5, 33 - i * 2, 35 + i, 20 - i * 3 }, 2) end
  elseif name == 'box' then d.line({ 6, 12, 22, 4, 38, 12, 38, 30, 22, 38, 6, 30, 6, 12, 22, 19, 38, 12 }, 2); d.line({ 22, 19, 22, 38 }, 2) for i = 0, 2 do d.line({ 26 + i * 4, 34 - i * 2, 26 + i * 4, 19 - i * 2 }, 1) end
  elseif name == 'cylinder' then d.line({ 8, 8, 14, 4, 30, 4, 36, 8, 30, 12, 14, 12, 8, 8, 8, 32, 14, 36, 30, 36, 36, 32, 36, 8 }, 2) for i = 0, 2 do d.line({ 26 + i * 4, 35 - i, 26 + i * 4, 13 - i }, 1) end
  elseif name == 'cone' then d.line({ 6, 30, 22, 3, 38, 30, 32, 36, 22, 38, 12, 36, 6, 30 }, 2); d.line({ 26, 36, 23, 8 }, 1); d.line({ 31, 35, 25, 12 }, 1)
  else d.line({ 12, 6, 20, 2, 32, 4, 37, 12, 35, 22, 28, 28, 28, 38, 14, 38, 14, 30, 9, 28, 9, 21, 5, 19, 9, 13, 12, 6 }, 2); d.line({ 9, 13, 18, 14, 14, 20 }, 1) end
end
function S.home(gg)
  sk = nil
  U.head(gg, 'Light Study', 'Light ' .. words(drag and drag[1] or lx, drag and drag[2] or ly))
  gg:rect(SX, SY, SW, SH, { line_width = 2, radius = 2 })
  if made.name ~= shape and drag then drag = nil end
  draw_scene(gg, compute(shape, lx, ly), SX, SY, 1, labels, drag ~= nil)
  if drag then local bx, by = lamp_at(drag[1], drag[2]); bulb(gg, SX + bx, SY + by, 9) end
  dial(gg, DX, DY, DR, drag and drag[1] or lx, drag and drag[2] or ly)
  U.center(gg, 12, 200, 480, 'Drag the lamp'); U.center(gg, 12, 200, 711, 'your side')
  for i, s in ipairs(SHAPES) do
    local x, y = 232 + ((i - 1) % 3) * 80, 482 + ((i - 1) // 3) * 80
    gg:rect(x, y, 78, 74, { line_width = shape == s[1] and 5 or 2, radius = 10 }); icon(gg, s[1], x + 16, y + 4); U.center(gg, x, 78, y + 48, s[2])
    U.hit(x, y, 76, 74, function() shape = s[1]; save() end)
  end
  U.btn(gg, 392, 562, 78, 74, 'Labels', function() labels = not labels; save() end, { on = labels, font = 'small' })
  U.para(gg, 232, 646, 238, 'In the middle the lamp is high, at the edge it is low.', 'small', 3)
  U.bar(gg, { { 'Draw it', function() sk, pad, outline = nil, nil, false; start_pad(); U.go('memory') end, { on = true } }, { 'My drawings', function() U.page.list = 1; U.go('list') end }, { 'Print', print_sheet } })
end
function S.memory(gg)
  U.head(gg, BY[shape][2] .. ', from memory', 'Light ' .. words(lx, ly))
  dial(gg, W - 44, 36, 28, lx, ly)
  if outline then draw_lines(gg, shape, SX, SY, 1, 1) end
  U.draw_pad(gg, pad)
  for i, b in ipairs({ { 'Fine', 2 }, { 'Pen', 3 }, { 'Brush', 8 }, { 'Eraser', 0 } }) do U.btn(gg, 12 + (i - 1) * 116, 488, 108, 50, b[1], function() pad.pen = b[2] end, { on = pad.pen == b[2] }) end
  U.btn(gg, 12, 548, 108, 50, 'Undo', function() U.pad_undo(pad) end, { off = not pad.before }); U.btn(gg, 128, 548, 224, 50, 'Outline to start', function() outline = not outline end, { on = outline })
  U.btn(gg, 360, 548, 108, 50, 'Clear', function() if #pad.strokes > 0 then U.sure('Clear the paper?', nil, 'Clear', function() pad.before, pad.strokes = pad.strokes, {}; pad.changed() end) end end, { off = #pad.strokes == 0 })
  U.para(gg, 20, 616, W - 40, 'Where does the shadow side begin? Where is it darkest? How long is the shadow on the table, and which way does it fall?', 'small', 4)
  U.bar(gg, { { 'Back', U.back }, { 'Compare', function() if #pad.strokes == 0 then U.say('The paper is still empty', 'Draw what you remember first.') else U.go('compare') end end, { on = true } } })
end
function S.compare(gg)
  U.btn(gg, 12, 10, 224, 48, 'Side by side', function() way = 'side' end, { on = way == 'side' }); U.btn(gg, 244, 10, 224, 48, 'On top', function() way = 'top' end, { on = way == 'top' })
  local sc = compute(shape, lx, ly)
  if way == 'side' then
    local s = 0.78
    local w, h, x = floor(SW * s), floor(SH * s), (W - floor(SW * s)) // 2
    gg:rect(x, 72, w, h, { line_width = 2, radius = 2 }); draw_scene(gg, sc, x, 72, s)
    gg:rect(x, 80 + h, w, h, { line_width = 2, radius = 2 }); U.draw_strokes(gg, strokes(sk), x, 80 + h, s)
    U.center(gg, 0, W, 84 + 2 * h + 2, 'Above, the light. Below, you.')
  else
    gg:rect(SX, SY, SW, SH, { line_width = 2, radius = 2 }); draw_scene(gg, sc, SX, SY, 1); U.draw_strokes(gg, strokes(sk), SX, SY, 1)
    U.para(gg, 20, 490, W - 40, 'Look at the big things first: the edge between light and shade, and where the cast shadow starts and ends.', 'small', 4)
  end
  U.bar(gg, { { 'Back', U.back }, { 'Draw on', function() U.back(); start_pad(); if U.cur ~= 'memory' then U.go('memory') end end }, { 'More', function() U.menu(BY[shape][2] .. ', ' .. U.date(sk.day, true), { { 'Print both', print_sheet },
    { 'Delete this drawing', function() U.sure('Delete this drawing?', 'This cannot be undone.', 'Delete', function() U.remove('s' .. sk.id .. '.txt'); for i, s in ipairs(sketches) do if s == sk then table.remove(sketches, i) break end end; save_sketches(); sk = nil; U.home() end) end } }) end } })
end
function S.list(gg)
  U.head(gg, 'My drawings', #sketches == 0 and 'From memory' or U.n(#sketches, 'drawing') .. ' from memory')
  if #sketches == 0 then
    gg:rect(110, 120, 260, 226, { line_width = 3, radius = 2 }); draw_lines(gg, 'ball', 110, 120, 0.57, 2); bulb(gg, 150, 160, 9)
    U.para(gg, 44, 380, W - 88, 'Look at a shape until you know its shadows. Then tap "Draw it": the shape hides and you draw what you remember. Your drawings stay here, next to the light they were made in.', 'medium')
  end
  local a, b = U.pager(gg, 'list', #sketches, 6, 690)
  for i = a, b do
    local s, k = sketches[i], i - a
    local x, y = 12 + (k % 2) * 232, 76 + (k // 2) * 204
    gg:rect(x, y, 224, 194, { line_width = 2, radius = 2 })
    local l = strokes(s)
    local few = {}
    for j = 1, math.min(110, #l) do few[j] = l[j] end
    U.draw_strokes(gg, few, x, y, 0.42)
    U.center(gg, x, 224, y + 168, BY[s.shape][2] .. ', ' .. U.date(s.day))
    U.hit(x, y, 224, 194, function() sk, shape, lx, ly = s, s.shape, s.lx, s.ly; save(); U.go('compare') end)
  end
  for i, s in ipairs(sketches) do if i < a or i > b then s.strokes = nil end end
  U.bar(gg, { { 'Back', U.back } })
end

U.run(S, {
  load = function()
    sketches, sk, pad, drag = {}, nil, nil, nil
    local n, a, b, l = (kit.read('light.txt') or ''):match('^(%a+) (%-?%d+) (%-?%d+) (%d)')
    if BY[n] then shape, lx, ly, labels = n, tonumber(a) / 1000, tonumber(b) / 1000, l == '1' end
    for _, f in ipairs(U.rows('sketches.txt')) do if BY[f[2]] then sketches[#sketches + 1] = { id = tonumber(f[1]) or 0, shape = f[2], lx = (tonumber(f[3]) or 0) / 1000, ly = (tonumber(f[4]) or 0) / 1000, day = tonumber(f[5]) or 0 } end end
  end,
  pointer = function(ev)
    hush = false
    if U.cur == 'memory' and pad then return U.pad_input(pad, ev) end
    if U.cur ~= 'home' then drag = nil; return false end
    local x, y = ev.x or 0, ev.y or 0
    if ev.phase == 'down' then
      local bx, by = lamp_at(lx, ly)
      if (x - DX) ^ 2 + (y - DY) ^ 2 <= (DR + 12) ^ 2 then drag = { lx, ly, 'dial' }
      elseif (x - SX - bx) ^ 2 + (y - SY - by) ^ 2 < 1600 then drag = { lx, ly, 'lamp', x, y, math.atan(ly, lx), sqrt(lx * lx + ly * ly) }
      else return false end
      drag.at = { x, y }
    elseif not drag then return false end
    if drag[3] == 'dial' then
      local a, b = (x - DX) / (DR * 0.9), (y - DY) / (DR * 0.9)
      local r = sqrt(a * a + b * b)
      if r > 1 then a, b = a / r, b / r end
      drag[1], drag[2] = a, b
    else                                         -- the lamp itself: sideways goes round, up and down is its height
      local t, r = drag[6] - (x - drag[4]) / 110 * (drag[2] > 0 and 1 or -1), math.max(0.05, math.min(1, drag[7] + (y - drag[5]) / 220))
      drag[1], drag[2] = cos(t) * r, sin(t) * r
    end
    if ev.phase == 'up' then lx, ly = floor(drag[1] * 1000) / 1000, floor(drag[2] * 1000) / 1000; drag = nil; save()
    elseif ev.phase ~= 'down' and math.abs(x - drag.at[1]) + math.abs(y - drag.at[2]) < 14 then hush = true
    else drag.at = { x, y } end
    return true
  end,
})
if rawget(_G, '__TEST') then __TEST.api.see = function(n, a, b, x, u) return seer(n, a, b)(x, u) end; __TEST.api.lamp = lamp; __TEST.api.light = function() return lx, ly end end
