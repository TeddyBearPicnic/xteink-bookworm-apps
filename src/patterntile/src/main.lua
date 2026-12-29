-- Pattern Tile (MIT): one square, drawn with a finger, that repeats as wallpaper or cloth. A line that
-- leaves the square comes back in on the other side, in every layout, because the whole plane is folded
-- back into the one square. tiles.txt lists the tiles; the lines of one are in t<id>.txt.
local U = require('ui')
local K = require('ink')
local W, H = kit.W, kit.H
local floor, max, min = math.floor, math.max, math.min
local T, M = 360, 48                                            -- the square, and the edge around it that shows its neighbours
local MAX = 110                                                 -- lines in one tile
local tiles, tile, pad, tool = {}, nil, nil, 'pen'
local stamp = { name = 'leaf', size = 2, turn = 0 }
local cache = {}                                                -- what is worked out for the screen: [key] = { rev, items }
local LAYOUTS = { { 'straight', 'Straight' }, { 'drop', 'Half-drop' }, { 'brick', 'Brick' }, { 'mirror', 'Mirrored' }, { 'turn', 'Turned' } }
local LNAME = {}
for _, l in ipairs(LAYOUTS) do LNAME[l[1]] = l[2] end

local function save_list()
  local r = {}
  for i, t in ipairs(tiles) do r[i] = { t.id, t.name, t.day, t.layout } end
  U.save('tiles.txt', r)
end
local function strokes_of(t)
  if tile == t and pad then return pad.strokes end
  if not t.strokes then t.strokes = U.text_strokes(kit.read('t' .. t.id .. '.txt')) end
  return t.strokes
end

------------------------------------------------------------------ the plane

-- where square (i, j) of a layout takes a point (x, y) of the tile: x' = a x + b y + e, y' = c x + d y + f
local function place(layout, i, j)
  if layout == 'drop' then return 1, 0, 0, 1, i * T, j * T + (i % 2) * T // 2 end
  if layout == 'brick' then return 1, 0, 0, 1, i * T + (j % 2) * T // 2, j * T end
  if layout == 'mirror' then
    local a, d = i % 2 == 0 and 1 or -1, j % 2 == 0 and 1 or -1
    return a, 0, 0, d, (a == 1 and i or i + 1) * T, (d == 1 and j or j + 1) * T
  end
  if layout == 'turn' then
    local x, y = (i // 2) * 2 * T, (j // 2) * 2 * T
    if i % 2 == 0 and j % 2 == 0 then return 1, 0, 0, 1, x, y
    elseif j % 2 == 0 then return 0, -1, 1, 0, x + 2 * T, y
    elseif i % 2 == 0 then return 0, 1, -1, 0, x, y + 2 * T
    else return -1, 0, 0, -1, x + 2 * T, y + 2 * T end
  end
  return 1, 0, 0, 1, i * T, j * T
end
-- the point of the tile that shows at (x, y) of the plane
local function fold(layout, x, y)
  local i = floor(x / T)
  local j = floor(y / T)
  if layout == 'drop' then j = floor((y - (i % 2) * T // 2) / T) elseif layout == 'brick' then i = floor((x - (j % 2) * T // 2) / T) end
  local a, b, c, d, e, f = place(layout, i, j)
  x, y = x - e, y - f
  return a * x + c * y, b * x + d * y                            -- turns and mirrors: the way back is the table turned over
end
-- the lines that show in a window of the plane: items { points on the screen, line width }
local function look(list, layout, wx, wy, ww, wh, s, sx, sy, most)
  pcall(function() ctx.budget:extend() end)
  local out, few = {}, {}
  for k, st in ipairs(list) do
    local p = s < 0.8 and K.simplify(st, 0.7 / s) or st
    local x0, y0, x1, y1 = p[1], p[2], p[1], p[2]
    for i = 3, #p, 2 do x0, x1, y0, y1 = min(x0, p[i]), max(x1, p[i]), min(y0, p[i + 1]), max(y1, p[i + 1]) end
    few[k] = { p, x0, y0, x1, y1, max(1, floor(st.w * s + 0.5)) }
  end
  local x2, y2 = wx + ww, wy + wh
  for j = floor(wy / T) - 2, floor(y2 / T) + 1 do
    for i = floor(wx / T) - 2, floor(x2 / T) + 1 do
      local a, b, c, d, e, f = place(layout, i, j)
      if e - 2 * T < x2 and e + 2 * T > wx and f - 2 * T < y2 and f + 2 * T > wy then
        for _, q in ipairs(few) do
          local ax, ay, bx, by = a * q[2] + b * q[3] + e, c * q[2] + d * q[3] + f, a * q[4] + b * q[5] + e, c * q[4] + d * q[5] + f
          if min(ax, bx) <= x2 and max(ax, bx) >= wx and min(ay, by) <= y2 and max(ay, by) >= wy then
            if most and #out >= most then return out, true end
            local p, z = q[1], {}
            for k = 1, #p, 2 do z[k], z[k + 1] = a * p[k] + b * p[k + 1] + e, c * p[k] + d * p[k + 1] + f end
            local runs = #z == 2 and { z } or K.clip(z, wx, wy, x2, y2)
            for _, r in ipairs(runs) do
              for k = 1, #r, 2 do r[k], r[k + 1] = floor(sx + (r[k] - wx) * s + 0.5), floor(sy + (r[k + 1] - wy) * s + 0.5) end
              out[#out + 1] = { r, q[6] }
            end
          end
        end
      end
    end
  end
  return out
end
local function draw_items(gg, items) for _, i in ipairs(items) do K.draw(gg, i[1], i[2]) end end
-- a frame full of the pattern: `size` is how large one square shows; it is made larger when there is too much to draw
local function window(gg, key, list, layout, x, y, w, h, size, most, rev)
  local c = cache[key]
  if not c or c.rev ~= rev then
    local s = size
    while s < min(w, h) and (w / s + 1) * (h / s + 1) * #list > most do s = s * 1.25 end
    s = min(s, max(size, min(w, h)))
    local items, cut = look(list, layout, 0, 0, w * T / s, h * T / s, s / T, x, y, most)
    c = { rev = rev, items = items, size = s, cut = cut }
    cache[key] = c
  end
  draw_items(gg, c.items)
  for _, r in ipairs({ { x - 10, y - 10, w + 20, 10 }, { x - 10, y + h, w + 20, 10 }, { x - 10, y, 10, h }, { x + w, y, 10, h } }) do gg:rect(r[1], r[2], r[3], r[4], { fill = true, color = 0 }) end
  gg:rect(x - 2, y - 2, w + 4, h + 4, { line_width = 2, radius = 1 })
  return c
end

------------------------------------------------------------------ stamps: each one line, about the middle, 1 = its size

local function curve(n, fn) local o = {}; for i = 0, n do local x, y = fn(i / n); o[#o + 1] = x; o[#o + 1] = y end return o end
local cos, sin, pi = math.cos, math.sin, math.pi
local STAMPS = {
  { 'leaf', curve(28, function(t)
    if t <= 0.4 then local u = t / 0.4; return -0.5 * sin(pi * u), 1 - 2 * u elseif t <= 0.8 then local u = (t - 0.4) / 0.4; return 0.5 * sin(pi * u), -1 + 2 * u end
    return 0, 1 - 1.6 * (t - 0.8) / 0.2 end) },
  { 'flower', curve(50, function(t) local a = t * 2 * pi; local r = 0.42 + 0.58 * math.abs(sin(2.5 * a)); return r * sin(a), -r * cos(a) end) },
  { 'star', curve(10, function(t) local i = floor(t * 10 + 0.5); local r = i % 2 == 0 and 1 or 0.42; return r * sin(i * pi / 5), -r * cos(i * pi / 5) end) },
  { 'heart', curve(26, function(t) local a = t * 2 * pi; return sin(a) ^ 3, -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)) / 16 end) },
  { 'dot' },
  { 'ring', curve(24, function(t) return sin(t * 2 * pi), -cos(t * 2 * pi) end) },
  { 'drop', curve(24, function(t) local a = t * 2 * pi; return 0.95 * sin(a) * sin(a / 2) ^ 1.4, -cos(a) end) },
  { 'moon', curve(28, function(t)
    if t < 0.6 then local a = -0.9 - (t / 0.6) * (2 * pi - 1.8); return cos(a), sin(a) end
    local a = 2.4 + (1 - (t - 0.6) / 0.4) * 0 + ((t - 0.6) / 0.4) * (2 * pi - 4.8); local r = sin(0.9) / sin(2.4); return cos(0.9) + r * -cos(2.4) + r * cos(a), r * sin(a) end) },
  { 'swirl', curve(34, function(t) local a = t * 4.5 * pi; return (0.06 + 0.94 * t) * cos(a), (0.06 + 0.94 * t) * sin(a) end) },
  { 'wave', curve(24, function(t) return -1 + 2 * t, -0.42 * sin(t * 4 * pi) end) },
  { 'plus', { 0, -1, 0, 1, 0, 0, -1, 0, 1, 0 } },
  { 'spark', { 0, -1, 0, 1, 0, 0, 0.87, -0.5, -0.87, 0.5, 0, 0, -0.87, -0.5, 0.87, 0.5 } },
  { 'diamond', { 0, -1, 0.7, 0, 0, 1, -0.7, 0, 0, -1 } },
  { 'zigzag', { -1, 0.35, -0.6, -0.35, -0.2, 0.35, 0.2, -0.35, 0.6, 0.35, 1, -0.35 } },
  { 'fish', curve(26, function(t) local a = -0.62 + t * (2 * pi + 1.24) + pi / 2; return 0.1 + 0.95 * sin(a) * (sin(a) < 0 and 1 or 0.9) - 0.1, 0.55 * sin(2 * a) * (sin(a) < 0 and 0.95 or 1) end) },
  { 'cloud', { -0.75, 0.5, -1, 0.25, -0.9, -0.1, -0.6, -0.2, -0.45, -0.55, 0, -0.7, 0.35, -0.5, 0.45, -0.2, 0.8, -0.15, 1, 0.15, 0.85, 0.5, -0.75, 0.5 } },
}
-- the fish: a body and a tail in one line
STAMPS[15][2] = { 0.55, 0, 0.95, -0.5, 0.95, 0.5, 0.55, 0, 0.3, -0.3, -0.1, -0.46, -0.5, -0.42, -0.85, -0.2, -1, 0, -0.85, 0.2, -0.5, 0.42, -0.1, 0.46, 0.3, 0.3, 0.55, 0 }
local STAMP = {}
for _, s in ipairs(STAMPS) do STAMP[s[1]] = s end
local SIZES = { { 'Small', 15, 3 }, { 'Middle', 28, 4 }, { 'Large', 48, 5 } }
local function stamped(name, x, y, r, w, turn)
  if name == 'dot' then return { w = max(4, floor(r * 0.7)), floor(x), floor(y) } end
  local o, a = { w = w }, (turn or 0) * pi / 4
  local p = STAMP[name][2]
  for i = 1, #p, 2 do o[#o + 1] = floor(x + r * (p[i] * cos(a) - p[i + 1] * sin(a)) + 0.5); o[#o + 1] = floor(y + r * (p[i] * sin(a) + p[i + 1] * cos(a)) + 0.5) end
  return o
end
local function sample()                                          -- the picture for an empty shelf
  local o = { stamped('flower', 180, 176, 92, 7, 0), stamped('ring', 180, 180, 22, 6), stamped('leaf', 60, 300, 58, 6, 1), stamped('leaf', 304, 304, 58, 6, 7), stamped('dot', 180, 330, 26, 3), stamped('dot', 40, 60, 26, 3), stamped('dot', 322, 64, 26, 3) }
  return o
end

------------------------------------------------------------------ pages for a computer

local function sheet(across, block)
  local list, layout = strokes_of(tile), tile.layout
  local bw, bh = 1, 1                                            -- squares in the smallest piece that repeats straight
  if layout == 'drop' or layout == 'mirror' or layout == 'turn' then bw = 2 end
  if layout == 'brick' or layout == 'mirror' or layout == 'turn' then bh = 2 end
  local w, h
  if across then w = across * T; h = floor(w * 1.36) elseif block then w, h = bw * T, bh * T else w, h = T, T end
  local one = {}
  for i, st in ipairs(list) do
    if #st == 2 then one[i] = ('<circle cx="%d" cy="%d" r="%.1f" fill="#000" stroke="none"/>'):format(st[1], st[2], (st.w + 1) / 2)
    else one[i] = '<polyline stroke-width="' .. st.w .. '" points="' .. table.concat(st, ' ') .. '"/>' end
  end
  local o = { '<defs><g id="t" fill="none" stroke="#000" stroke-linecap="round" stroke-linejoin="round">' .. table.concat(one) .. '</g></defs>' }
  for j = -2, h // T + 1 do for i = -2, w // T + 1 do
    local a, b, c, d, e, f = place(layout, i, j)
    o[#o + 1] = ('<use href="#t" transform="matrix(%d %d %d %d %d %d)"/>'):format(a, c, b, d, e, f)
  end end
  local name = U.safe(tile.name) .. (across and (', sheet ' .. across .. ' across') or block and ', block' or ', one tile')
  local html = U.page_html(name, table.concat(o), w, h):gsub('<svg id="s"', '%0 style="overflow:hidden"', 1)
  U.export('patterntile', name .. '.html', html)
end
local function print_menu()
  if #strokes_of(tile) == 0 then U.say('Nothing to print yet', 'Draw something in the square first.'); return end
  local m = { { 'A sheet, large repeat', function() sheet(3) end }, { 'A sheet, middle repeat', function() sheet(5) end }, { 'A sheet, small repeat', function() sheet(8) end }, { 'The single tile', function() sheet() end } }
  if tile.layout ~= 'straight' then m[#m + 1] = { 'The block that repeats straight', function() sheet(nil, true) end } end
  U.menu('Print or share', m)
end

------------------------------------------------------------------ screens

local function changed()
  tile.strokes, tile.rev = pad.strokes, (tile.rev or 0) + 1
  kit.write('t' .. tile.id .. '.txt', U.strokes_text(pad.strokes))
end
local function full(quiet)
  if #pad.strokes < MAX then return false end
  if quiet then return true end
  U.say('This square is full', 'It holds ' .. MAX .. ' lines, so that the reader can still show it repeated. Rub something out, or start another tile.')
  return true
end
local function open(t)
  tile, tool = t, 'pen'
  local s = strokes_of(t)
  pad = K.pad({ x = 12, y = 12, w = T + 2 * M, h = T + 2 * M, ox = M, oy = M, strokes = s, pen = 4 })
  pad.changed, pad.full = changed, full
  pad.show = function(gg) draw_items(gg, look({ pad.live }, tile.layout, -M, -M, T + 2 * M, T + 2 * M, 1, pad.x, pad.y, 12)) end
  pad.erase = function(x, y) x, y = fold(tile.layout, x, y); return K.rub(pad, x, y, 12, function(a, b) return fold(tile.layout, a, b) end) end
end
local function shut() if tile and pad then tile.strokes = pad.strokes end; tile, pad, cache = nil, nil, {} end
local function new()
  local id = 0
  for _, t in ipairs(tiles) do id = max(id, t.id) end
  local t = { id = id + 1, name = 'Tile ' .. id + 1, day = U.today(), layout = 'straight', strokes = {} }
  table.insert(tiles, 1, t); save_list(); kit.write('t' .. t.id .. '.txt', ''); cache = {}; open(t); U.go('draw')
end

local S = {}
function S.home(gg)
  if tile then shut() end
  if #tiles == 0 then
    local s = sample()
    window(gg, 'empty', s, 'drop', 40, 96, 400, 330, 100, 400, 0)
    U.head(gg, 'Pattern Tile', 'One square, over and over')
    U.para(gg, 40, 456, W - 80, 'Draw in one square and it repeats like wallpaper or cloth. A line that runs off one side comes back in on the other, so the joins never show.', 'medium')
    U.bar(gg, { { 'Draw the first tile', new, { on = true } } })
    return
  end
  local a, b = U.pager(gg, 'home', #tiles, 4, 680)
  for i = a, b do
    local t, k = tiles[i], i - a
    local x, y = 14 + (k % 2) * 232, 84 + (k // 2) * 296
    window(gg, 'home' .. t.id, strokes_of(t), t.layout, x, y, 220, 220, 74, 200, (t.rev or 0) .. t.layout)
    if #strokes_of(t) == 0 then U.center(gg, x, 220, y + 98, 'still empty') end
    U.text(gg, x, y + 228, U.fit(t.name, 216, 'medium'), 'medium'); U.text(gg, x, y + 254, LNAME[t.layout] .. ', ' .. U.date(t.day))
    U.hit(x, y, 220, 280, function() cache = {}; open(t); U.go('draw') end)
  end
  U.head(gg, 'Pattern Tile', U.n(#tiles, 'tile') .. ' on the shelf')
  U.bar(gg, { { '+ New tile', new, { on = true } } })
end

function S.draw(gg)
  if not pad then U.home(); return end
  local rev = (tile.rev or 0) .. tile.layout
  local c = cache.pad
  if not c or c.rev ~= rev then c = { rev = rev, items = look(pad.strokes, tile.layout, -M, -M, T + 2 * M, T + 2 * M, 1, pad.x, pad.y, 420) }; cache.pad = c end
  draw_items(gg, c.items)
  if pad.live and not U.skip then draw_items(gg, look({ pad.live }, tile.layout, -M, -M, T + 2 * M, T + 2 * M, 1, pad.x, pad.y, 12)) end
  for _, r in ipairs({ { 0, 0, W, 11 }, { 0, 469, W, 24 }, { 0, 0, 11, 480 }, { 469, 0, 11, 480 } }) do gg:rect(r[1], r[2], r[3], r[4], { fill = true, color = 0 }) end
  gg:rect(10, 10, 460, 460, { line_width = 1, radius = 1 })
  local x, y, e = pad.x + M, pad.y + M, 26                        -- the square: corners and thin sides
  gg:rect(x - 1, y - 1, T + 2, T + 2, { line_width = 1, radius = 1 })
  for _, q in ipairs({ { x, y, 1, 1 }, { x + T, y, -1, 1 }, { x, y + T, 1, -1 }, { x + T, y + T, -1, -1 } }) do gg:polyline({ q[1] + e * q[3], q[2], q[1], q[2], q[1], q[2] + e * q[4] }, { line_width = 4 }) end
  if #pad.strokes == 0 and not pad.live then U.center(gg, 0, W, 214, 'Draw in the square,', 'medium'); U.center(gg, 0, W, 244, 'and over its edges too', 'medium') end
  U.pen_row(gg, pad, { y = 482, h = 48, plain = true, on = tool == 'pen', pick = function() tool = 'pen' end, undo = function() K.undo(pad) end, can_undo = #pad.past > 0, redo = function() K.redo(pad) end, can_redo = #pad.next > 0 })
  -- how it looks from further away
  window(gg, 'strip', pad.strokes, tile.layout, 14, 544, W - 28, 176, 88, 380, rev)
  U.hit(14, 544, W - 28, 176, function() U.go('view') end)
  U.bar(gg, { { 'Done', U.back }, { 'Stamp', function() if tool == 'stamp' then tool = 'pen' else U.go('stamps') end end, { on = tool == 'stamp' } }, { 'Repeat', function() U.go('view') end }, { 'More', function()
    U.menu(tile.name, { { 'Print or share', print_menu }, { 'Rename', function() U.ask('Name of the tile', tile.name, function(s) if s ~= '' then tile.name = s; save_list() end end, 40) end },
      { 'Make a copy to change', function()
        local id = 0
        for _, t in ipairs(tiles) do id = max(id, t.id) end
        local c2 = { id = id + 1, name = kit.short(tile.name, 32) .. ' copy', day = U.today(), layout = tile.layout, strokes = { table.unpack(pad.strokes) } }
        kit.write('t' .. c2.id .. '.txt', U.strokes_text(c2.strokes)); table.insert(tiles, 1, c2); save_list(); cache = {}; open(c2)
      end },
      { 'Clear the square', function() U.sure('Clear the square?', 'Undo brings it back until you leave.', 'Clear', function() K.remember(pad); pad.strokes = {}; changed() end) end },
      { 'Delete this tile', function() U.sure('Delete ' .. tile.name .. '?', 'This cannot be undone.', 'Delete', function()
        U.remove('t' .. tile.id .. '.txt')
        for i, t in ipairs(tiles) do if t == tile then table.remove(tiles, i) break end end
        save_list(); shut(); U.home() end) end } }) end } })
end
function S.stamps(gg)
  U.head(gg, 'Stamps', 'Pick one, then tap the square')
  local z = SIZES[stamp.size]
  for i, s in ipairs(STAMPS) do
    local x, y = 12 + ((i - 1) % 4) * 116, 80 + ((i - 1) // 4) * 126
    gg:rect(x, y, 108, 116, { line_width = s[1] == stamp.name and 4 or 1, radius = 10 })
    local p = stamped(s[1], x + 54, y + 48, 30, 3, stamp.turn)
    K.draw(gg, p, p.w); U.center(gg, x, 108, y + 90, s[1])
    U.hit(x, y, 108, 116, function() stamp.name, tool = s[1], 'stamp'; U.back() end)
  end
  for i, b in ipairs(SIZES) do U.btn(gg, 12 + (i - 1) * 116, 600, 108, 50, b[1], function() stamp.size = i end, { on = stamp.size == i, font = 'small' }) end
  U.btn(gg, 360, 600, 108, 50, 'Turn', function() stamp.turn = (stamp.turn + 1) % 8 end, { font = 'small' })
  U.center(gg, 0, W, 674, 'A stamp becomes a drawn line: you can rub parts of it out.')
  U.bar(gg, { { 'Back', U.back }, { 'Use the ' .. stamp.name, function() tool = 'stamp'; U.back() end, { on = true } } })
end
local zoom = 3
local ZOOM = { 220, 150, 110, 76, 57 }
function S.view(gg)
  if not pad then U.home(); return end
  local c = window(gg, 'view', pad.strokes, tile.layout, 12, 12, W - 24, 560, ZOOM[zoom], 760, zoom .. (tile.rev or 0) .. tile.layout)
  for i, l in ipairs(LAYOUTS) do U.btn(gg, 12 + (i - 1) * 92, 586, 88, 50, l[2], function() tile.layout = l[1]; save_list() end, { on = tile.layout == l[1], font = 'small' }) end
  local wide = c.size > ZOOM[zoom] * 1.05
  U.btn(gg, 12, 648, 88, 50, '-', function() zoom = max(1, zoom - 1) end, { off = zoom == 1 }); U.btn(gg, W - 100, 648, 88, 50, '+', function() zoom = min(#ZOOM, zoom + 1) end, { off = zoom == #ZOOM or wide })
  U.center(gg, 100, W - 200, 663, wide and 'As many as fit here' or ('Repeats across: ' .. floor((W - 24) / c.size + 0.5)))
  U.center(gg, 0, W, 706, wide and 'The printed sheet shows more repeats.' or 'Changing the layout never breaks a line.')
  U.bar(gg, { { 'Back to drawing', U.back }, { 'Print or share', print_menu, { on = true } } })
end

U.run(S, {
  load = function()
    tiles = {}
    for _, f in ipairs(U.rows('tiles.txt')) do tiles[#tiles + 1] = { id = tonumber(f[1]) or 0, name = f[2] or 'Tile', day = tonumber(f[3]) or 0, layout = LNAME[f[4]] and f[4] or 'straight' } end
  end,
  pointer = function(ev)
    if U.cur ~= 'draw' or not pad then return false end
    if tool == 'pen' then return K.input(pad, ev) end
    local x, y = floor((ev.x or 0) - pad.x), floor((ev.y or 0) - pad.y)
    if x < 0 or y < 0 or x >= pad.w or y >= pad.h then return false end
    if ev.phase == 'up' and not full() then
      local z = SIZES[stamp.size]
      K.remember(pad); pad.strokes[#pad.strokes + 1] = stamped(stamp.name, x - M, y - M, z[2], z[3], stamp.turn); changed()
    end
    return true
  end,
  turn = function(d) if U.cur == 'view' then zoom = max(1, min(#ZOOM, zoom + d)); return true end end,
})
if rawget(_G, '__TEST') then __TEST.api.tiles = function() return tiles end; __TEST.api.pad = function() return pad end; __TEST.api.fold = fold; __TEST.api.place = place end
