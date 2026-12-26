-- Lines drawn with a finger (MIT): fewer points for the same line, lines cut at the edge of a window, and
-- a pad that remembers its last changes. A stroke is { w = 4, x1, y1, x2, y2, ... } in whole numbers.
local K = {}
local floor, max, min, abs = math.floor, math.max, math.min, math.abs

-- leave out the points that lie within tol of the line between their neighbours
function K.simplify(p, tol)
  local n = #p // 2
  if n < 3 then return p end
  local keep, todo = { [1] = true, [n] = true }, { 1, n }
  while #todo > 0 do
    local b, a = table.remove(todo), table.remove(todo)
    local ax, ay = p[a * 2 - 1], p[a * 2]
    local dx, dy = p[b * 2 - 1] - ax, p[b * 2] - ay
    local l = dx * dx + dy * dy
    local far, at = tol * tol, nil
    for i = a + 1, b - 1 do
      local ux, uy = p[i * 2 - 1] - ax, p[i * 2] - ay
      local t = l > 0 and max(0, min(1, (ux * dx + uy * dy) / l)) or 0
      ux, uy = ux - t * dx, uy - t * dy
      local d = ux * ux + uy * uy
      if d > far then far, at = d, i end
    end
    if at then keep[at] = true; todo[#todo + 1] = a; todo[#todo + 1] = at; todo[#todo + 1] = at; todo[#todo + 1] = b end
  end
  local o = { w = p.w }
  for i = 1, n do if keep[i] then o[#o + 1] = p[i * 2 - 1]; o[#o + 1] = p[i * 2] end end
  return o
end
-- the parts of a line inside a window
function K.clip(p, x0, y0, x1, y1)
  local runs, run = {}, nil
  for i = 1, #p - 3, 2 do
    local ax, ay, bx, by = p[i], p[i + 1], p[i + 2], p[i + 3]
    local dx, dy, t0, t1 = bx - ax, by - ay, 0, 1
    local function side(d, q)                                   -- d * t <= q
      if d == 0 then return q >= 0 end
      local t = q / d
      if d < 0 then if t > t1 then return false end; if t > t0 then t0 = t end
      else if t < t0 then return false end; if t < t1 then t1 = t end end
      return true
    end
    if side(-dx, ax - x0) and side(dx, x1 - ax) and side(-dy, ay - y0) and side(dy, y1 - ay) and t1 > t0 then
      if not run or t0 > 0 then run = { ax + dx * t0, ay + dy * t0 }; runs[#runs + 1] = run end
      run[#run + 1] = ax + dx * t1; run[#run + 1] = ay + dy * t1
      if t1 < 1 then run = nil end
    else run = nil end
  end
  return runs
end
-- draw points that are already in screen units, in pieces the reader can take; returns the commands used
function K.draw(gg, p, lw)
  if #p == 2 then gg:circle(floor(p[1]), floor(p[2]), max(1, (lw + 1) // 2), { fill = true }); return 1 end
  local q, n = {}, 0
  for i = 1, #p, 2 do
    q[#q + 1] = floor(p[i] + 0.5); q[#q + 1] = floor(p[i + 1] + 0.5)
    if #q >= 120 and i < #p - 1 then gg:polyline(q, { line_width = lw }); n = n + 1; q = { q[#q - 1], q[#q] } end
  end
  gg:polyline(q, { line_width = lw })
  return n + 1
end

-- a pad: x, y, w, h on the screen; ox, oy: what is taken off to get the drawing's own units
function K.pad(o) o.strokes, o.past, o.pen = o.strokes or {}, {}, o.pen or 4; return o end
function K.remember(pad)
  local c = {}
  for i, s in ipairs(pad.strokes) do c[i] = s end
  pad.past[#pad.past + 1] = c
  if #pad.past > 20 then table.remove(pad.past, 1) end
end
function K.undo(pad) local s = table.remove(pad.past); if s then pad.strokes = s; pad.changed() end end
-- take a finger's movement; o.erase(x, y) rubs out and says whether it did, o.full(quiet) stops a new line
function K.input(pad, ev)
  local x, y, ph = floor((ev.x or 0) - pad.x), floor((ev.y or 0) - pad.y), ev.phase
  if ph == 'down' then
    pad.live, pad.rub, pad.deny = nil, nil, nil
    if x < 0 or y < 0 or x >= pad.w or y >= pad.h then return false end
    pad.deny = pad.pen > 0 and pad.full and pad.full(true)
    if pad.deny then return true end
    x, y = x - (pad.ox or 0), y - (pad.oy or 0)
    if pad.pen == 0 then K.remember(pad); pad.rub = { pad.erase(x, y) } else pad.live = { w = pad.pen, x, y } end
    return true
  end
  if pad.deny then if ph == 'up' then pad.deny = nil; pad.full() end return true end      -- say it when the finger is up, or lifting it would close the note
  if not pad.live and not pad.rub then return x >= 0 and y >= 0 and x < pad.w and y < pad.h end
  x, y = max(0, min(pad.w - 1, x)) - (pad.ox or 0), max(0, min(pad.h - 1, y)) - (pad.oy or 0)
  if pad.limit then x, y = pad.limit(x, y) end
  if pad.rub then if pad.erase(x, y) then pad.rub[1] = true end
  else
    local s = pad.live
    if abs(x - s[#s - 1]) + abs(y - s[#s]) >= 4 then s[#s + 1] = x; s[#s + 1] = y end
  end
  if ph == 'up' then
    if pad.rub then if pad.rub[1] then pad.changed() else table.remove(pad.past) end
    else K.remember(pad); pad.strokes[#pad.strokes + 1] = K.simplify(pad.live, 1.1); pad.changed() end
    pad.live, pad.rub = nil, nil
  end
  return true
end
-- rub out near (x, y): same(px, py) gives where a point of a line shows; r: how wide the eraser is
function K.rub(pad, x, y, r, same)
  local out, hit = {}, false
  for _, st in ipairs(pad.strokes) do
    local rr = (r + st.w / 2) ^ 2
    local function near(px, py) if same then px, py = same(px, py) end; return (px - x) ^ 2 + (py - y) ^ 2 <= rr end
    if #st == 2 then if near(st[1], st[2]) then hit = true else out[#out + 1] = st end
    else
      local piece, cut = { w = st.w, st[1], st[2] }, false
      local parts = {}
      for i = 1, #st - 3, 2 do
        local ax, ay, bx, by = st[i], st[i + 1], st[i + 2], st[i + 3]
        local n = max(1, floor(max(abs(bx - ax), abs(by - ay)) / 7 + 0.5))
        for k = 0, n - 1 do
          local x1, y1 = floor(ax + (bx - ax) * k / n + 0.5), floor(ay + (by - ay) * k / n + 0.5)
          local x2, y2 = floor(ax + (bx - ax) * (k + 1) / n + 0.5), floor(ay + (by - ay) * (k + 1) / n + 0.5)
          if near((x1 + x2) / 2, (y1 + y2) / 2) then
            cut = true
            if #piece >= 4 then parts[#parts + 1] = piece end
            piece = { w = st.w, x2, y2 }
          else piece[#piece + 1] = x2; piece[#piece + 1] = y2 end
        end
      end
      if #piece >= 4 then parts[#parts + 1] = piece end
      if cut then hit = true; for _, q in ipairs(parts) do out[#out + 1] = K.simplify(q, 0.6) end else out[#out + 1] = st end
    end
  end
  if hit then pad.strokes = out end
  return hit
end
return K
