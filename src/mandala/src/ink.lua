-- Lines drawn with a finger (MIT): fewer points for the same line, lines cut at the edge of a window, and
-- a pad that remembers its last changes. A stroke is { w = 4, x1, y1, x2, y2, ... } in whole numbers.
local U = require('ui')
local K = { simplify = U.simplify, rub = U.rub }
local floor, max, min, abs = math.floor, math.max, math.min, math.abs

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
function K.pad(o) o.strokes, o.past, o.next, o.pen = o.strokes or {}, {}, {}, o.pen or 4; return o end
local function show(pad)
  local draw = pad.show or function(gg) U.draw_strokes(gg, { pad.live }, pad.x + (pad.ox or 0), pad.y + (pad.oy or 0)) end
  return function(gg)                                            -- the line as it will stay: a curve, not the raw points
    local raw = pad.live; if not raw then return end
    if not pad.shape then pad.live = U.smooth(raw, 1.1) end
    pcall(draw, gg)
    pad.live = raw
  end
end
function K.remember(pad)
  local c = {}
  for i, s in ipairs(pad.strokes) do c[i] = s end
  pad.past[#pad.past + 1] = c; pad.next = {}
  if #pad.past > 20 then table.remove(pad.past, 1) end
end
function K.undo(pad) local s = table.remove(pad.past); if s then pad.next[#pad.next + 1] = pad.strokes; pad.strokes = s; pad.changed() end end
function K.redo(pad) local s = table.remove(pad.next); if s then pad.past[#pad.past + 1] = pad.strokes; pad.strokes = s; pad.changed() end end
-- take a finger's movement; o.erase(x, y) rubs out and says whether it did, o.full(quiet) stops a new line
function K.input(pad, ev)
  local x, y, ph = floor((ev.x or 0) - pad.x), floor((ev.y or 0) - pad.y), ev.phase
  if ph == 'down' then
    pad.live, pad.rub, pad.deny = nil, nil, nil
    if x < 0 or y < 0 or x >= pad.w or y >= pad.h then return false end
    pad.deny = pad.pen > 0 and pad.full and pad.full(true)
    if pad.deny then return true end
    x, y = x - (pad.ox or 0), y - (pad.oy or 0)
    if pad.pen == 0 then K.remember(pad); pad.rub = { pad.erase(x, y) } else pad.live = { w = pad.pen, x, y }; U.quick(pad.live, show(pad)) end
    return true
  end
  if pad.deny then if ph == 'up' then pad.deny = nil; pad.full() end return true end      -- say it when the finger is up, or lifting it would close the note
  if not pad.live and not pad.rub then return x >= 0 and y >= 0 and x < pad.w and y < pad.h end
  x, y = max(0, min(pad.w - 1, x)) - (pad.ox or 0), max(0, min(pad.h - 1, y)) - (pad.oy or 0)
  if pad.limit then x, y = pad.limit(x, y) end
  if pad.rub then if pad.erase(x, y) then pad.rub[1] = true end
  else
    local s = pad.live
    if pad.shape then U.shape(pad.shape, s, x, y)
    elseif abs(x - s[#s - 1]) + abs(y - s[#s]) >= 3 then s[#s + 1] = x; s[#s + 1] = y end
  end
  if ph == 'up' then
    if pad.rub then if pad.rub[1] then pad.changed() else table.remove(pad.past) end
    else K.remember(pad); pad.live.x0, pad.live.y0 = nil, nil; pad.strokes[#pad.strokes + 1] = pad.shape and pad.live or U.smooth(pad.live, 1.1); U.inked = true; U.commit(); if pad.now then pad.changed() else U.soon(pad.changed) end end
    pad.live, pad.rub = nil, nil; U.quick(nil)
  end
  return true
end
return K
