-- Perspective Grid (MIT): lines that run to one, two or three vanishing points, which may lie far outside the
-- page; draw over them with a finger, or let the app set a box that obeys them. grids.txt lists the sketches,
-- d<id>.txt keeps the strokes and the boxes of one. A box is kept as a corner and three lengths and worked out
-- from the points each time, so it stays right when a point moves.
local U = require('ui')
local W, H = kit.W, kit.H
local floor, sqrt = math.floor, math.sqrt
local PX, PY, PW, PH = 12, 10, 456, 440
local FAR = 2700                                 -- how far from the page a point may go
local list, sk = {}, nil                         -- { id, name, kind, day, hy, ax, bx, cx, cy, dens, grid, solid }
local boxes, pad, mode, sel, drag, fresh = {}, nil, 'draw', 'a', nil, nil
local thumbs = {}
local START = { { hy = 170, ax = 228, bx = 640, cx = 228, cy = 1000 }, { hy = 150, ax = -170, bx = 640, cx = 228, cy = 1000 }, { hy = 70, ax = -260, bx = 720, cx = 228, cy = 980 } }
local KIND = { 'One point', 'Two points', 'Three points' }

local real, hush = kit.refresh, false            -- fewer screens while something is dragged
function kit.refresh() if not hush then real() end end

------------------------------------------------------------------ lines

local function clip(x1, y1, x2, y2)              -- the part of a line inside the page
  local a, b, dx, dy = 0, 1, x2 - x1, y2 - y1
  for i = 1, 4 do
    local p, q
    if i == 1 then p, q = -dx, x1 elseif i == 2 then p, q = dx, PW - x1 elseif i == 3 then p, q = -dy, y1 else p, q = dy, PH - y1 end
    if p == 0 then if q < 0 then return end
    else
      local r = q / p
      if p < 0 then if r > b then return end; if r > a then a = r end
      else if r < a then return end; if r < b then b = r end end
    end
  end
  return x1 + a * dx, y1 + a * dy, x1 + b * dx, y1 + b * dy
end
local function meet(p, q, r, s)                  -- where the line p q meets the line r s
  local x1, y1, x2, y2 = q[1] - p[1], q[2] - p[2], s[1] - r[1], s[2] - r[2]
  local d = x1 * y2 - y1 * x2
  if math.abs(d) < 1e-6 then return nil end
  local t = ((r[1] - p[1]) * y2 - (r[2] - p[2]) * x2) / d
  return { p[1] + t * x1, p[2] + t * y1 }
end
local function pen(g, x, y, s)
  return function(x1, y1, x2, y2, w)
    local a, b, c, d = clip(x1, y1, x2, y2)
    if a and math.abs(a - c) + math.abs(b - d) > 1 then g:line(x + floor(a * s + 0.5), y + floor(b * s + 0.5), x + floor(c * s + 0.5), y + floor(d * s + 0.5), { line_width = w or 1 }) end
  end
end
local function draw_grid(g, k, x, y, s, dens)
  local line = pen(g, x, y, s)
  local d = dens or k.dens
  if k.kind == 1 then                            -- a room of tiles: the page is its opening, each frame is as deep as the last
    local n = ({ 4, 7, 11 })[d]
    for i = 0, n - 1 do
      local u, v = PW * i / n, PH * i / n
      line(u, 0, k.ax, k.hy); line(PW, v, k.ax, k.hy); line(PW - u, PH, k.ax, k.hy); line(0, PH - v, k.ax, k.hy)
    end
    for i = 1, ({ 4, 7, 12 })[d] do
      local t = 1 / (1 + i * ({ 0.8, 0.45, 0.28 })[d])
      local x1, y1, x2, y2 = k.ax * (1 - t), k.hy * (1 - t), k.ax * (1 - t) + PW * t, k.hy * (1 - t) + PH * t
      line(x1, y1, x2, y1); line(x2, y1, x2, y2); line(x2, y2, x1, y2); line(x1, y2, x1, y1)
    end
  else
    local function rays(vx, vy, level)
      local n = ({ 9, 16, 26 })[d]
      if vx >= 0 and vx <= PW and vy >= 0 and vy <= PH then
        for i = 0, n * 2 - 1 do local t = i * math.pi / n; line(vx, vy, vx + 1500 * math.cos(t), vy + 1500 * math.sin(t)) end
        return
      end
      local mid, a, b = math.atan(PH / 2 - vy, PW / 2 - vx), 9, -9
      for i = 0, 3 do
        local t = (math.atan((i // 2) * PH - vy, (i % 2) * PW - vx) - mid + 3 * math.pi) % (2 * math.pi) - math.pi
        a, b = math.min(a, t), math.max(b, t)
      end
      local step = (b - a) / n
      local from = a + step / 2
      if level then local h = ((vx < PW / 2 and 0 or math.pi) - mid + 3 * math.pi) % (2 * math.pi) - math.pi; from = h + math.ceil((a - h) / step) * step end
      while from < b do local t = mid + from; line(vx, vy, vx + 9000 * math.cos(t), vy + 9000 * math.sin(t)); from = from + step end
    end
    rays(k.ax, k.hy, true); rays(k.bx, k.hy, true)
    if k.kind == 3 then rays(k.cx, k.cy, false)
    else local n = ({ 6, 10, 16 })[d]; for i = 1, n - 1 do line(PW * i / n, 0, PW * i / n, PH) end end
  end
  line(0, k.hy, PW, k.hy, s < 0.6 and 2 or 3)
end

------------------------------------------------------------------ boxes that follow the points

local function dist(p, q) return sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) end
local function toward(p, v, l) local d = math.max(1, dist(p, v)); local t = math.max(4 / d, math.min(0.9, l / d)); return { p[1] + (v[1] - p[1]) * t, p[2] + (v[2] - p[2]) * t } end
local function up(k, p)                          -- the way up at p: straight, or on the line through the third point
  if k.kind ~= 3 then return 0, -1 end
  local d = math.max(1, dist(p, { k.cx, k.cy }))
  local x, y = (p[1] - k.cx) / d, (p[2] - k.cy) / d
  if y > 0 then x, y = -x, -y end
  return x, y
end
-- b: { 1, x, y, w, h, t } seen from the front, or { 2, x, y, h, la, lb }: the nearest edge stands on x, y
-- gives its corners, the faces that show, the hidden edges and the handles; nil when it cannot be made
local function shape(k, b)
  if (b[1] == 1) ~= (k.kind == 1) then return end
  if b[1] == 1 then
    local x1, y1, x2, y2, t = b[2], b[3], b[2] + b[4], b[3] + b[5], b[6]
    local f = { { x1, y1 }, { x2, y1 }, { x2, y2 }, { x1, y2 } }
    local r = {}
    for i, p in ipairs(f) do r[i] = { p[1] + (k.ax - p[1]) * t, p[2] + (k.hy - p[2]) * t } end
    local faces, see = {}, { y1 > k.hy, x2 < k.ax, y2 < k.hy, x1 > k.ax }      -- top, right, bottom, left
    for i = 1, 4 do if see[i] then faces[#faces + 1] = { f[i], f[i % 4 + 1], r[i % 4 + 1], r[i] } end end
    faces[#faces + 1] = f
    local hidden, far = {}, 1                 -- far: the front corner nearest to the point; the back one behind it is in sight
    for i = 1, 4 do
      if not see[i] then hidden[#hidden + 1] = { r[i], r[i % 4 + 1] } end
      if not see[i] and not see[(i + 2) % 4 + 1] then hidden[#hidden + 1] = { f[i], r[i] } end
      if dist(f[i], { k.ax, k.hy }) < dist(f[far], { k.ax, k.hy }) then far = i end
    end
    return faces, hidden, { { 't', r[far][1], r[far][2], far } , { 'move', f[4][1], f[4][2] } }
  end
  local va, vb = { k.ax, k.hy }, { k.bx, k.hy }
  local a = { b[2], b[3] }
  local ux, uy = up(k, a)
  local top = { a[1] + ux * b[4], a[2] + uy * b[4] }
  local function post(p) if k.kind == 3 then return { k.cx, k.cy } end return { p[1], p[2] - 1000 } end
  local c, d = toward(a, va, b[5]), toward(a, vb, b[6])
  local c2, d2 = meet(c, post(c), top, va), meet(d, post(d), top, vb)
  local e = meet(c, vb, d, va)
  local e2 = c2 and d2 and meet(c2, vb, d2, va)
  if not (e and e2) then return end
  local faces, hidden = {}, {}
  if top[2] > k.hy then faces[1] = { top, c2, e2, d2 } else hidden[#hidden + 1] = { c2, e2 }; hidden[#hidden + 1] = { d2, e2 } end
  if a[2] < k.hy then faces[#faces + 1] = { a, c, e, d } else hidden[#hidden + 1] = { c, e }; hidden[#hidden + 1] = { d, e } end
  hidden[#hidden + 1] = { e, e2 }
  faces[#faces + 1] = { a, c, c2, top }; faces[#faces + 1] = { a, d, d2, top }
  return faces, hidden, { { 'la', c[1], c[2] }, { 'lb', d[1], d[2] }, { 'h', top[1], top[2] }, { 'move', a[1], a[2] } }
end
local function inside(p)                         -- a face, cut off at the edges of the page
  for side = 1, 4 do
    local o = {}
    local function depth(q) return side == 1 and q[1] or side == 2 and PW - q[1] or side == 3 and q[2] or PH - q[2] end
    for i = 1, #p do
      local a, b = p[i], p[i % #p + 1]
      local u, v = depth(a), depth(b)
      if u >= 0 then o[#o + 1] = a end
      if (u >= 0) ~= (v >= 0) then local t = u / (u - v); o[#o + 1] = { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t } end
    end
    p = o
    if #p < 3 then return end
  end
  return p
end
local function draw_boxes(g, k, bs, x, y, s)
  local line = pen(g, x, y, s)
  for _, b in ipairs(bs) do
    local faces, hidden = shape(k, b)
    for _, f in ipairs(faces or {}) do
      local p = k.solid and inside(f)
      if p then local o = {}; for _, q in ipairs(p) do o[#o + 1] = x + floor(q[1] * s + 0.5); o[#o + 1] = y + floor(q[2] * s + 0.5) end; g:polygon(o, { fill = true, color = 0 }) end
    end
    for _, f in ipairs(faces or {}) do for i = 1, 4 do local p, q = f[i], f[i % 4 + 1]; line(p[1], p[2], q[1], q[2], s < 0.6 and 2 or 3) end end
    if not k.solid then for _, h in ipairs(hidden or {}) do line(h[1][1], h[1][2], h[2][1], h[2][2]) end end
  end
end

------------------------------------------------------------------ storage

local FIELDS = { 'id', 'name', 'kind', 'day', 'hy', 'ax', 'bx', 'cx', 'cy', 'dens', 'grid', 'solid', 'other' }     -- other: ax as it was for one point, or for more
local function save_list()
  local r = {}
  for i, k in ipairs(list) do r[i] = {}; for j, f in ipairs(FIELDS) do local v = k[f]; r[i][j] = type(v) == 'boolean' and (v and 1 or 0) or type(v) == 'number' and floor(v + 0.5) or v end end
  U.save('grids.txt', r)
end
local function file(k) return 'd' .. k.id .. '.txt' end
local function save()
  local r = { { 'S', U.strokes_text(pad.strokes) } }
  for _, b in ipairs(boxes) do local f = { 'B' }; for i, v in ipairs(b) do f[i + 1] = b[1] == 1 and i == 6 and ('%.4f'):format(v) or floor(v + 0.5) end; r[#r + 1] = f end
  U.save(file(sk), r); thumbs[sk.id] = nil
end
local function load_file(k)
  local st, bs = {}, {}
  for _, f in ipairs(U.rows(file(k))) do
    if f[1] == 'S' then st = U.text_strokes(f[2]) elseif f[1] == 'B' and #f == 7 then local b = {}; for i = 2, 7 do b[i - 1] = tonumber(f[i]) or 0 end; bs[#bs + 1] = b end
  end
  return st, bs
end
local function open_sketch(k)
  sk, mode, sel, drag, fresh = k, 'draw', k.kind == 1 and 'hy' or 'a', nil, nil
  local st
  st, boxes = load_file(k)
  pad = U.pad({ x = PX, y = PY, w = PW, h = PH, strokes = st, pen = pad and pad.pen or 3 }); pad.changed = save
end
local function thumb(k)
  if not thumbs[k.id] then local st, bs = load_file(k); local few = {}; for i = 1, math.min(100, #st) do few[i] = st[i] end; local fb = {}; for i = 1, math.min(8, #bs) do fb[i] = bs[i] end; thumbs[k.id] = { few, fb } end
  return thumbs[k.id]
end
local function fix(k)                            -- the points keep their order and stay within reach
  local lo, hi = -FAR, PW + FAR
  k.hy = math.max(-400, math.min(PH + 400, k.hy)); k.ax = math.max(lo, math.min(hi, k.ax))
  if k.kind > 1 then
    if k.ax > hi - 100 then k.ax = hi - 100 end
    k.bx = math.max(k.ax + 100, math.min(hi, k.bx))
  end
  k.cx = math.max(-900, math.min(PW + 900, k.cx))
  if k.cy < PH / 2 then k.cy = math.max(-660, math.min(k.hy - 200, -120, k.cy)) else k.cy = math.min(1080, math.max(k.hy + 200, PH + 120, k.cy)) end
end

local function export(what)
  local g = U.svg()
  if what ~= 'plain' then draw_grid(g, sk, 12, 12, 1) end
  if what ~= 'only' then draw_boxes(g, sk, boxes, 12, 12, 1); U.draw_strokes(g, pad.strokes, 12, 12) end
  g:rect(12, 12, PW, PH, { line_width = 2 })
  U.export('perspective', U.safe(sk.name) .. ' ' .. sk.id .. (what == 'plain' and ' without grid' or what == 'only' and ' empty grid' or '') .. '.html', U.page_html(sk.name, g:done(), 480, 464, 'landscape'))
end

------------------------------------------------------------------ screens

local S = {}
local SAMPLE = { { 1, 270, 240, 110, 120, 0.4 }, { 2, 250, 370, 130, 130, 150 }, { 2, 240, 330, 170, 110, 120 } }
local function sample(gg, kind, x, y, s)
  local k = { kind = kind, dens = 1, solid = true }
  for f, v in pairs(START[kind]) do k[f] = v end
  gg:rect(x - 2, y - 2, floor(PW * s) + 4, floor(PH * s) + 4, { line_width = 2, radius = 1 })
  draw_grid(gg, k, x, y, s); draw_boxes(gg, k, { SAMPLE[kind] }, x, y, s)
end
function S.home(gg)
  U.head(gg, 'Perspective Grid', #list == 0 and 'Lines that know where they are going' or U.n(#list, 'sketch', 'sketches'))
  if #list == 0 then U.mid(gg, function(gg)
    sample(gg, 2, 74, 90, 0.73)
    U.para(gg, 44, 440, W - 88, 'Streets, rooms, towers: put the vanishing points where you like, even far off the page, and draw over the lines with your finger. Hide the grid when you are done.', 'medium')
  end) end
  local a, b = U.pager(gg, 'home', #list, 4, 684)
  for i = a, b do
    local k, j = list[i], i - a
    local x, y = 12 + (j % 2) * 232, 80 + (j // 2) * 296
    gg:rect(x, y, 224, 216, { line_width = 2, radius = 1 })
    local t = thumb(k)
    if k.grid then draw_grid(gg, k, x, y, 0.49, 1) end
    draw_boxes(gg, k, t[2], x, y, 0.49); U.draw_strokes(gg, t[1], x, y, 0.49)
    U.center(gg, x, 224, y + 224, U.fit(k.name, 216, 'medium'), 'medium'); U.center(gg, x, 224, y + 252, KIND[k.kind] .. ', ' .. U.date(k.day))
    U.hit(x, y, 224, 280, function() open_sketch(k); U.go('sketch') end)
  end
  U.bar(gg, { { '+ A new grid', function() U.go('new') end, { on = true } } })
end
local ABOUT = { 'You look straight at one side: down a street, into a room.', 'You look at a corner. The edges run off to both sides, posts stay upright.', 'You look up at a tower, or down on it: the posts lean together too.' }
function S.new(gg)
  U.head(gg, 'Which grid?', 'You can change it later')
  for i = 1, 3 do
    local y = 80 + (i - 1) * 216
    gg:rect(12, y, W - 24, 206, { line_width = 2, radius = 12 }); sample(gg, i, 26, y + 14, 0.4)
    U.text(gg, 224, y + 22, KIND[i], 'large'); U.para(gg, 224, y + 66, W - 246, ABOUT[i], 'small', 5)
    U.hit(12, y, W - 24, 206, function()
      local id = 0
      for _, k in ipairs(list) do id = math.max(id, k.id) end
      local k = { id = id + 1, name = 'Sketch ' .. (id + 1), kind = i, day = U.today(), dens = 2, grid = true, solid = true, other = i == 1 and START[2].ax or START[1].ax }
      for f, v in pairs(START[i]) do k[f] = v end
      table.insert(list, 1, k); save_list(); open_sketch(k); U.page.home = 1; U.back(); U.go('sketch')
    end)
  end
  U.bar(gg, { { 'Back', U.back } })
end

local MAP = { x = 12, y = 582, w = 300, h = 94, s = 1 / 19 }
local function to_map(x, y) return MAP.x + MAP.w // 2 + floor((x - PW / 2) * MAP.s + 0.5), MAP.y + MAP.h // 2 + floor((y - PH / 2) * MAP.s + 0.5) end
local function points() local o = { { 'a', sk.ax, sk.hy } }; if sk.kind > 1 then o[2] = { 'b', sk.bx, sk.hy } end; if sk.kind > 2 then o[3] = { 'c', sk.cx, sk.cy } end return o end
local function handle(gg, x, y, big) gg:circle(x, y, big and 11 or 8, { fill = true, color = 0 }); gg:circle(x, y, big and 11 or 8, { line_width = 3 }); gg:circle(x, y, 3, { fill = true }) end
local function move(dx, dy)
  local function by(v, lo, hi) return (v < lo or v > hi) and 40 or 8 end
  if sel == 'hy' then sk.hy = sk.hy + dy * by(sk.hy, 0, PH)
  elseif sel == 'c' then sk.cx = sk.cx + dx * by(sk.cx, 0, PW); sk.cy = sk.cy + dy * 40
    if dy ~= 0 and sk.cy > -120 and sk.cy < PH + 120 then sk.cy = dy < 0 and -120 or PH + 120 end      -- it jumps over the page
  else local f = sel == 'a' and 'ax' or 'bx'; sk[f] = sk[f] + dx * by(sk[f], 0, PW) end
  fix(sk); save_list()
end
local function set_kind(n)
  if n == sk.kind then return end
  if (n == 1) ~= (sk.kind == 1) then sk.ax, sk.other = sk.other, sk.ax end
  sk.kind = n
  sel = n == 1 and 'hy' or 'a'; fix(sk); save_list(); thumbs[sk.id] = nil
end
local function last_box() for i = #boxes, 1, -1 do if (boxes[i][1] == 1) == (sk.kind == 1) then return boxes[i], i end end end
function S.sketch(gg)
  if sk.grid then draw_grid(gg, sk, PX, PY, 1) end
  draw_boxes(gg, sk, boxes, PX, PY, 1)
  if fresh then draw_boxes(gg, sk, { fresh }, PX, PY, 1) end
  U.draw_pad(gg, pad)
  for i, m in ipairs({ { 'draw', 'Draw' }, { 'box', 'Boxes' }, { 'points', 'Points' } }) do U.btn(gg, 12 + (i - 1) * 154, 480, 148, 46, m[2], function() mode = m[1] end, { on = mode == m[1] }) end
  local hint
  if mode == 'draw' then
    hint = #pad.strokes == 0 and #boxes == 0 and 'Draw with your finger, along the lines.' or sk.name
    for i, b in ipairs({ { 'Fine', 2 }, { 'Pen', 3 }, { 'Brush', 8 }, { 'Eraser', 0 } }) do U.btn(gg, 12 + (i - 1) * 116, 540, 108, 52, b[1], function() pad.pen = b[2] end, { on = pad.pen == b[2] }) end
    U.btn(gg, 12, 602, 108, 52, 'Undo', function() U.pad_undo(pad) end, { off = not pad.before })
    U.btn(gg, 128, 602, 224, 52, sk.grid and 'Hide the grid' or 'Show the grid', function() sk.grid = not sk.grid; save_list() end)
    U.btn(gg, 360, 602, 108, 52, 'Clear', function() U.sure('Clear the drawing?', 'The grid and the boxes stay.', 'Clear', function() pad.before, pad.strokes = pad.strokes, {}; save() end) end, { off = #pad.strokes == 0 })
    U.btn(gg, 12, 664, W - 24, 54, 'Print', function() U.menu('Print', { { 'With the grid', function() export('grid') end }, { 'Without the grid', function() export('plain') end }, { 'Only the grid, to draw on paper', function() export('only') end } }) end)
  elseif mode == 'box' then
    local b = last_box()
    hint = sk.kind == 1 and 'Drag from corner to corner: the front of a box.' or 'Drag up or down: the nearest edge of a box.'
    U.para(gg, 20, 542, W - 40, b and (sk.kind == 1 and 'The last box has two handles. Pull the round one to make it deeper, or the square one to move it.' or 'The last box has handles. Pull a round one to make it longer or taller, or the square one to move it.')
      or 'The app finds the other edges: they all run to the vanishing points. If you move a point later, the box follows.', 'small', 3)
    U.btn(gg, 12, 626, 224, 54, sk.solid and 'See through them' or 'Make them solid', function() sk.solid = not sk.solid; save_list() end)
    U.btn(gg, 244, 626, 224, 54, 'Remove the last', function() local _, i = last_box(); if i then table.remove(boxes, i); save() end end, { off = not b })
    local n = 0
    for _, q in ipairs(boxes) do if (q[1] == 1) ~= (sk.kind == 1) then n = n + 1 end end
    if n > 0 then U.text(gg, 20, 694, U.n(n, 'box', 'boxes') .. (sk.kind == 1 and ' only fit two or three points.' or ' only fit one point.')) end
    for _, h in ipairs(b and select(3, shape(sk, b)) or {}) do
      if h[2] >= 0 and h[2] <= PW and h[3] >= 0 and h[3] <= PH then
        local x, y = PX + floor(h[2]), PY + floor(h[3])
        if h[1] == 'move' then gg:rect(x - 9, y - 9, 18, 18, { fill = true, color = 0 }); gg:rect(x - 9, y - 9, 18, 18, { line_width = 3 }) else handle(gg, x, y) end
      end
    end
  else
    hint = 'Drag a point or the horizon, here or on the map.'
    for i = 1, 3 do U.btn(gg, 12 + (i - 1) * 104, 532, 98, 44, i == 1 and '1 point' or i .. ' points', function() set_kind(i) end, { on = sk.kind == i, font = 'small' }) end
    U.btn(gg, 324, 532, 144, 44, 'Lines: ' .. ({ 'few', 'some', 'many' })[sk.dens], function() sk.dens = sk.dens % 3 + 1; save_list() end, { font = 'small' })
    gg:rect(MAP.x, MAP.y, MAP.w, MAP.h, { line_width = 1, radius = 6 })
    local x1, y1 = to_map(0, 0)
    local x2, y2 = to_map(PW, PH)
    local _, hy = to_map(0, sk.hy)
    gg:line(MAP.x + 2, hy, MAP.x + MAP.w - 3, hy); gg:rect(x1, y1, x2 - x1, y2 - y1, { line_width = 2, radius = 1 })
    for _, p in ipairs(points()) do
      local mx, my = to_map(p[2], p[3])
      gg:circle(mx, my, sel == p[1] and 8 or 5, { fill = true }); if sel == p[1] then gg:circle(mx, my, 4, { fill = true, color = 0 }) end
      local x, y = p[2], p[3]                    -- on the page itself: the point, or an arrow to where it is
      if x >= 0 and x <= PW and y >= 0 and y <= PH then handle(gg, PX + floor(x), PY + floor(y), true)
      else
        local ex, ey = PX + floor(math.max(14, math.min(PW - 14, x))), PY + floor(math.max(14, math.min(PH - 14, y)))
        local tri = (x < 0 and { -10, 0, 6, -10, 6, 10 }) or (x > PW and { 10, 0, -6, -10, -6, 10 }) or (y < 0 and { 0, -10, -10, 6, 10, 6 }) or { 0, 10, -10, -6, 10, -6 }
        gg:polygon({ ex + tri[1], ey + tri[2], ex + tri[3], ey + tri[4], ex + tri[5], ey + tri[6] }, { fill = true })
      end
    end
    local side, high = sel ~= 'hy', sel == 'hy' or sel == 'c'
    U.btn(gg, 322, 582, 70, 44, '<', function() move(-1, 0) end, { off = not side }); U.btn(gg, 398, 582, 70, 44, '>', function() move(1, 0) end, { off = not side })
    U.btn(gg, 322, 632, 70, 44, 'Up', function() move(0, -1) end, { off = not high, font = 'small' }); U.btn(gg, 398, 632, 70, 44, 'Down', function() move(0, 1) end, { off = not high, font = 'small' })
    local names = sk.kind == 1 and { { 'a', 'The point' }, { 'hy', 'Horizon' } } or sk.kind == 2 and { { 'a', 'Left' }, { 'b', 'Right' }, { 'hy', 'Horizon' } } or { { 'a', 'Left' }, { 'b', 'Right' }, { 'c', 'Third' }, { 'hy', 'Horizon' } }
    local w = (W - 24 - (#names - 1) * 6) // #names
    for i, n in ipairs(names) do U.btn(gg, 12 + (i - 1) * (w + 6), 684, w, 44, n[2], function() sel = n[1] end, { on = sel == n[1], font = 'small' }) end
  end
  U.center(gg, 0, W, 457, U.fit(hint, W - 30))
  U.bar(gg, { { 'Done', U.back }, { 'More', function() U.menu(sk.name, {
    { 'Name', function() U.ask('Name this sketch', sk.name, function(s) if s ~= '' then sk.name = s; save_list() end end, 40) end },
    { 'Same grid, empty page', function()
      local id = 0
      for _, k in ipairs(list) do id = math.max(id, k.id) end
      local k = {}
      for f, v in pairs(sk) do k[f] = v end
      k.id, k.name, k.day, k.grid = id + 1, 'Sketch ' .. (id + 1), U.today(), true
      table.insert(list, 1, k); save_list(); open_sketch(k); save()
    end },
    { 'Delete', function() U.sure('Delete ' .. sk.name .. '?', 'This cannot be undone.', 'Delete', function()
      U.remove(file(sk)); thumbs[sk.id] = nil
      for i, k in ipairs(list) do if k == sk then table.remove(list, i) break end end
      save_list(); U.home() end) end } }) end } })
end

------------------------------------------------------------------ the finger

local function box_down(x, y)
  local b = last_box()
  if b then
    local _, _, hs = shape(sk, b)
    local best, d = nil, 28 * 28
    for _, h in ipairs(hs or {}) do local e = (h[2] - x) ^ 2 + (h[3] - y) ^ 2; if e < d then best, d = h, e end end
    if best then drag = { 'handle', b, best[1], best[4], x - b[2], y - b[3] }; return end
  end
  if sk.kind > 1 and (x < sk.ax + 20 or x > sk.bx - 20) then drag = { 'no' }; return end
  drag = { 'box', x, y }
end
local function box_move(x, y)
  if drag[1] == 'box' then
    local x0, y0 = drag[2], drag[3]
    if sk.kind == 1 then
      if math.abs(x - x0) < 14 or math.abs(y - y0) < 14 then fresh = nil; return end
      fresh = { 1, math.min(x, x0), math.min(y, y0), math.abs(x - x0), math.abs(y - y0), 0.3 }
    else
      local h = y0 - y
      if math.abs(h) < 14 then fresh = nil; return end
      local a = { x0, y0 }
      if h < 0 then local ux, uy = up(sk, a); a = { x0 + ux * h, y0 + uy * h }; h = -h end
      if sk.kind == 3 and sk.cy < a[2] then h = math.min(h, 0.85 * dist(a, { sk.cx, sk.cy })) end
      fresh = { 2, a[1], a[2], h, math.min(110, 0.4 * dist(a, { sk.ax, sk.hy })), math.min(110, 0.4 * dist(a, { sk.bx, sk.hy })) }
      if not shape(sk, fresh) then fresh = nil end
    end
  elseif drag[1] == 'handle' then
    local b, what = drag[2], drag[3]
    local old = { table.unpack(b) }
    if what == 'move' then
      b[2], b[3] = x - drag[5], y - drag[6]
      if b[1] == 2 then b[2] = math.max(sk.ax + 20, math.min(sk.bx - 20, b[2])) end
    elseif what == 't' then
      local i = drag[4]
      local px, py = b[2] + ((i == 2 or i == 3) and b[4] or 0), b[3] + (i >= 3 and b[5] or 0)
      local vx, vy = sk.ax - px, sk.hy - py
      b[6] = math.max(0.04, math.min(0.92, ((x - px) * vx + (y - py) * vy) / math.max(1, vx * vx + vy * vy)))
    elseif what == 'h' then b[4] = math.max(12, b[3] - y); if sk.kind == 3 and sk.cy < b[3] then b[4] = math.min(b[4], 0.85 * dist({ b[2], b[3] }, { sk.cx, sk.cy })) end
    else
      local v = { what == 'la' and sk.ax or sk.bx, sk.hy }
      local d = math.max(1, dist({ b[2], b[3] }, v))
      local l = ((x - b[2]) * (v[1] - b[2]) + (y - b[3]) * (v[2] - b[3])) / d
      b[what == 'la' and 5 or 6] = math.max(8, math.min(0.9 * d, l))
    end
    if not shape(sk, b) then for i = 1, 6 do b[i] = old[i] end end
  end
end
local function box_up()
  if drag[1] == 'no' then U.say('Start between the two points', 'The nearest edge of a box stands between the left and the right vanishing point.')
  elseif drag[1] == 'handle' then save()
  elseif fresh then
    if #boxes >= 24 then U.say('That is a full street', 'This page takes 24 boxes. Remove one, or start a new page.') else boxes[#boxes + 1] = fresh; save() end
  end
  fresh, drag = nil, nil
end
local function point_down(x, y)                  -- x, y on the page
  for _, p in ipairs(points()) do if (p[2] - x) ^ 2 + (p[3] - y) ^ 2 < 1300 then sel = p[1]; drag = { 'point', 1, x - p[2], y - p[3] }; return true end end
  if math.abs(y - sk.hy) < 26 then sel = 'hy'; drag = { 'point', 1, 0, y - sk.hy }; return true end
end
local function map_down(x, y)
  local best, d = 'hy', 700
  for _, p in ipairs(points()) do local mx, my = to_map(p[2], p[3]); local e = (mx - x) ^ 2 + (my - y) ^ 2; if e < d then best, d = p[1], e end end
  if best == 'hy' and math.abs(select(2, to_map(0, sk.hy)) - y) > 16 then return false end
  local mx, my = to_map(best == 'b' and sk.bx or best == 'c' and sk.cx or best == 'a' and sk.ax or 0, best == 'c' and sk.cy or sk.hy)
  sel = best; drag = { 'point', 1 / MAP.s, best == 'hy' and 0 or x - mx, y - my, x, y, x, y }
  return true
end
local function point_move(x, y)                  -- also over the map, where one step is a long way
  local px, py
  if drag[5] then
    if x == drag[7] and y == drag[8] then return end
    drag[7], drag[8] = x, y
    px, py = (x - drag[3] - MAP.x - MAP.w // 2) / MAP.s + PW / 2, (y - drag[4] - MAP.y - MAP.h // 2) / MAP.s + PH / 2
    if (sel == 'a' or sel == 'b') and math.abs(y - drag[6]) < 6 then py = sk.hy end     -- sideways only, unless meant
  else px, py = x - drag[3], y - drag[4] end
  if sel == 'hy' then sk.hy = py
  elseif sel == 'c' then sk.cx, sk.cy = px, py
  elseif sel == 'a' then sk.ax, sk.hy = px, py
  else sk.bx, sk.hy = px, py end
  if sel == 'a' and sk.kind > 1 then sk.ax = math.min(sk.ax, sk.bx - 100) end
  fix(sk)
end

U.run(S, {
  load = function()
    list, sk, pad, thumbs, drag, fresh = {}, nil, nil, {}, nil, nil
    for _, f in ipairs(U.rows('grids.txt')) do
      local k = {}
      for j, n in ipairs(FIELDS) do if n == 'name' then k[n] = f[j] or '' elseif n == 'grid' or n == 'solid' then k[n] = f[j] ~= '0' else k[n] = tonumber(f[j]) or 0 end end
      if START[k.kind] and k.id > 0 then k.dens = math.max(1, math.min(3, k.dens)); list[#list + 1] = k end
    end
  end,
  leave = function() if sk and drag and drag[1] == 'handle' then save() end; if sk then save_list() end end,
  pointer = function(ev)
    hush = false
    if U.cur ~= 'sketch' or not pad then drag, fresh = nil, nil; return false end
    local x, y = floor((ev.x or 0) - PX), floor((ev.y or 0) - PY)
    local on = x >= 0 and y >= 0 and x < PW and y < PH
    if mode == 'draw' then return U.pad_input(pad, ev) end
    if ev.phase == 'down' then
      drag, fresh = nil, nil
      if mode == 'box' then if on then box_down(x, y) end
      elseif on then point_down(x, y)
      elseif ev.x >= MAP.x and ev.x < MAP.x + MAP.w and ev.y >= MAP.y and ev.y < MAP.y + MAP.h then map_down(ev.x, ev.y) end
      if drag then drag.at = { ev.x, ev.y } end
      return drag ~= nil
    end
    if not drag then return false end
    if mode == 'box' then x, y = math.max(0, math.min(PW, x)), math.max(0, math.min(PH, y)); box_move(x, y); if ev.phase == 'up' then box_up() end
    else
      if drag[5] then point_move(ev.x, ev.y) else point_move(x, y) end
      if ev.phase == 'up' then drag = nil; thumbs[sk.id] = nil; save_list() end
    end
    if ev.phase ~= 'up' then if math.abs(ev.x - drag.at[1]) + math.abs(ev.y - drag.at[2]) < 24 then hush = true else drag.at = { ev.x, ev.y } end end
    return true
  end,
})
if rawget(_G, '__TEST') then __TEST.api.shape = function(i) return shape(sk, boxes[i]) end; __TEST.api.sk = function() return sk end; __TEST.api.boxes = function() return boxes end end
