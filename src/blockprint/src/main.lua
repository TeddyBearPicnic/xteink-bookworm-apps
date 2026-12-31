-- Block Print (MIT): a black block that is cut in white with a finger, as in a linocut; ink back closes a cut.
-- The drawing is the finished print; the block itself is its mirror. blocks.txt lists the blocks, b<id>.txt
-- holds the cuts of one ("width:x y x y", a width over 100 is ink), k<id>.txt a lighter copy for the wall.
local U = require('ui')
local W, H = kit.W, kit.H
local blocks, pale = {}, false        -- { id, name, size, day }; pale: black cuts on white, less flashing
local cur, cuts, redo = nil, {}, {}
local tool, gouge, stamp, live, shown, full = 'cut', 6, 'leaf', nil, nil, false
local thumbs = {}
local SIZE = { square = { 440, 440, 'Square', 10 }, tall = { 340, 510, 'Tall', 15 }, wide = { 456, 304, 'Wide', 15 } }
local GOUGES = { { 'Thin', 3 }, { 'Medium', 6 }, { 'Wide', 14 } }

-- while a finger moves, the black block is not drawn again for every step
local real, hush = kit.refresh, false
function kit.refresh() if not hush then real() end end

------------------------------------------------------------------ cuts

local function box() return SIZE[cur.size] end
local function cost(list) local n, p = 0, 0; for _, s in ipairs(list) do n = n + (#s + 117) // 118 + (s.w % 100 >= 8 and #s > 2 and 2 or 0); p = p + #s end return n, p end
local function draw_cuts(g, list, x, y, s, mirror, light)       -- mirror: the width to turn over in
  for _, st in ipairs(list) do
    local ink = st.w > 100
    local w = math.max(1, math.floor(st.w % 100 * s + 0.5))
    local c = 0
    if ink ~= (light or false) then c = nil end
    local function px(v) return x + math.floor((mirror and mirror - v or v) * s) end
    local function dot(i) g:circle(px(st[i]), y + math.floor(st[i + 1] * s), math.max(1, w // 2), { fill = true, color = c }) end
    if #st == 2 then dot(1)
    else
      if w >= 8 then dot(1); dot(#st - 1) end
      local p = {}
      for i = 1, #st, 2 do
        p[#p + 1] = px(st[i]); p[#p + 1] = y + math.floor(st[i + 1] * s)
        if #p >= 120 then g:polyline(p, { line_width = w, color = c }); p = { p[#p - 1], p[#p] } end
      end
      if #p >= 4 then g:polyline(p, { line_width = w, color = c }) end
    end
  end
end
local function trim(g, x, y, w, h, m)                 -- nothing sticks out over the edge
  g:rect(x - m, y - m, w + 2 * m, m, { fill = true, color = 0 }); g:rect(x - m, y + h, w + 2 * m, m, { fill = true, color = 0 })
  g:rect(x - m, y, m, h, { fill = true, color = 0 }); g:rect(x + w, y, m, h, { fill = true, color = 0 })
end
local function draw_block(g, list, size, x, y, s, mirror)
  local z = SIZE[size]
  local w, h = math.floor(z[1] * s), math.floor(z[2] * s)
  g:rect(x, y, w, h, { fill = true })
  draw_cuts(g, list, x, y, s, mirror and z[1] or nil)
  trim(g, x, y, w, h, math.ceil(7 * s) + 1)
end
local function thin_out(s)                        -- a line keeps the points that bend it
  if #s <= 4 or s.w % 100 >= 8 then return s end
  local n = #s // 2
  local keep = { [1] = true, [n] = true }
  local todo = { { 1, n } }
  while #todo > 0 do
    local t = table.remove(todo)
    local a, b = t[1], t[2]
    local ax, ay, bx, by = s[a * 2 - 1], s[a * 2], s[b * 2 - 1], s[b * 2]
    local dx, dy = bx - ax, by - ay
    local l = math.sqrt(dx * dx + dy * dy)
    local far, at = 0.9, nil
    for i = a + 1, b - 1 do
      local px, py = s[i * 2 - 1] - ax, s[i * 2] - ay
      local d = l > 0 and math.abs(px * dy - py * dx) / l or math.sqrt(px * px + py * py)
      if d > far then far, at = d, i end
    end
    if at then keep[at] = true; todo[#todo + 1] = { a, at }; todo[#todo + 1] = { at, b } end
  end
  local o = { w = s.w, op = s.op }
  for i = 1, n do if keep[i] then o[#o + 1] = s[i * 2 - 1]; o[#o + 1] = s[i * 2] end end
  return o
end

local function save_list()
  local r = { { 'S', pale and 1 or 0 } }
  for _, b in ipairs(blocks) do r[#r + 1] = { 'B', b.id, b.name, b.size, b.day } end
  U.save('blocks.txt', r)
end
local function save() kit.write('b' .. cur.id .. '.txt', U.strokes_text(cuts)) end
local function small_copy(b, list)                -- at most 130 cuts, the ones that show most, in their order
  local size = {}
  for i, s in ipairs(list) do
    local x0, x1, y0, y1 = 999, 0, 999, 0
    for k = 1, #s, 2 do x0 = math.min(x0, s[k]); x1 = math.max(x1, s[k]); y0 = math.min(y0, s[k + 1]); y1 = math.max(y1, s[k + 1]) end
    size[i] = { i, (x1 - x0 + y1 - y0 + s.w % 100) * (s.w % 100) }
  end
  table.sort(size, function(p, q) if p[2] ~= q[2] then return p[2] > q[2] end return p[1] < q[1] end)
  local take, o = {}, {}
  for i = 1, math.min(130, #size) do take[size[i][1]] = true end
  for i, s in ipairs(list) do
    if take[i] then
      local t, k = { w = s.w }, math.max(1, #s // 2 // 24 + 1) * 2
      for j = 1, #s, k do t[#t + 1] = s[j]; t[#t + 1] = s[j + 1] end
      if #s > 2 and (t[#t - 1] ~= s[#s - 1] or t[#t] ~= s[#s]) then t[#t + 1] = s[#s - 1]; t[#t + 1] = s[#s] end
      o[#o + 1] = t
    end
  end
  thumbs[b.id] = o
  kit.write('k' .. b.id .. '.txt', U.strokes_text(o))
end
local function thumb(b)
  if not thumbs[b.id] then
    local t = kit.read('k' .. b.id .. '.txt')
    if t then thumbs[b.id] = U.text_strokes(t) else small_copy(b, U.text_strokes(kit.read('b' .. b.id .. '.txt'))) end
  end
  return thumbs[b.id]
end
local function count_full() local n, p = cost(cuts); full = n > 760 or p > 16000 end
local function open_block(b)
  cur, cuts, redo, live, tool = b, U.text_strokes(kit.read('b' .. b.id .. '.txt')), {}, nil, 'cut'
  for i, s in ipairs(cuts) do s.op = i end
  count_full()
end
local function close_block() if cur then small_copy(cur, cuts) end end
function U.leave(s) if s == 'cut' then close_block() end end

local function next_op() return #cuts > 0 and cuts[#cuts].op + 1 or 1 end
local function changed() save(); count_full() end
local function undo()
  if #cuts == 0 then return end
  local op, g = cuts[#cuts].op, {}
  while #cuts > 0 and cuts[#cuts].op == op do table.insert(g, 1, table.remove(cuts)) end
  redo[#redo + 1] = g; changed()
end
local function again()
  local g = table.remove(redo)
  if not g then return end
  for _, s in ipairs(g) do cuts[#cuts + 1] = s end
  changed()
end

------------------------------------------------------------------ stamps: small sets of cuts, 80 x 80

local function round(cx, cy, r, n, a0) local o = {}; for i = 0, n do local t = (a0 or 0) + i * 2 * math.pi / n; o[#o + 1] = math.floor(cx + math.cos(t) * r + 0.5); o[#o + 1] = math.floor(cy + math.sin(t) * r + 0.5) end return o end
local function rays(cx, cy, a, b, n) local o = {}; for i = 0, n - 1 do local t = i * 2 * math.pi / n; o[#o + 1] = { math.floor(cx + math.cos(t) * a + 0.5), math.floor(cy + math.sin(t) * a + 0.5), math.floor(cx + math.cos(t) * b + 0.5), math.floor(cy + math.sin(t) * b + 0.5) } end return o end
local STAMPS = {
  { 'leaf', { { 8, 74, 22, 58, 40, 40, 58, 20 }, { 20, 60, 16, 44, 20, 28, 34, 14, 54, 8, 70, 8, 72, 24, 66, 42, 52, 56, 36, 62, 20, 60 }, { 34, 46, 32, 30 }, { 45, 34, 46, 20 }, { 34, 46, 50, 46 }, { 45, 34, 60, 32 } } },
  { 'fern', { { 40, 78, 40, 50, 42, 26, 48, 6 }, { 40, 66, 22, 58 }, { 40, 66, 58, 60 }, { 40, 52, 20, 42 }, { 40, 52, 60, 44 }, { 41, 38, 25, 28 }, { 41, 38, 60, 28 }, { 44, 24, 32, 14 }, { 44, 24, 60, 16 } } },
  { 'flower', { round(40, 28, 7, 10), { 40, 21, 34, 10, 40, 3, 46, 10, 40, 21 }, { 47, 27, 57, 20, 64, 27, 57, 33, 47, 28 }, { 33, 27, 23, 20, 16, 27, 23, 33, 33, 28 }, { 40, 35, 34, 45, 40, 52, 46, 45, 40, 35 }, { 40, 52, 40, 78 }, { 40, 72, 54, 66, 60, 56 } } },
  { 'sun', (function() local o = rays(40, 40, 24, 37, 10); o[#o + 1] = round(40, 40, 16, 16); return o end)() },
  { 'star', { { 40, 4, 49, 29, 76, 30, 55, 46, 62, 72, 40, 57, 18, 72, 25, 46, 4, 30, 31, 29, 40, 4 } } },
  { 'bird', { { 4, 36, 18, 24, 32, 28, 40, 42, 48, 28, 62, 24, 76, 36 }, { 40, 42, 40, 47 } } },
  { 'fish', { { 6, 40, 20, 26, 38, 22, 54, 32, 74, 22, 70, 40, 74, 58, 54, 48, 38, 58, 20, 54, 6, 40 }, { 20, 37 }, { 32, 30, 36, 40, 32, 50 }, { 44, 34, 47, 40, 44, 46 } } },
  { 'waves', { { 2, 26, 12, 18, 22, 26, 32, 18, 42, 26, 52, 18, 62, 26, 72, 18, 78, 22 }, { 2, 44, 12, 36, 22, 44, 32, 36, 42, 44, 52, 36, 62, 44, 72, 36, 78, 40 }, { 2, 62, 12, 54, 22, 62, 32, 54, 42, 62, 52, 54, 62, 62, 72, 54, 78, 58 } } },
  { 'rain', { { 14, 8, 8, 24 }, { 38, 4, 32, 20 }, { 62, 10, 56, 26 }, { 24, 32, 18, 48 }, { 48, 30, 42, 46 }, { 72, 36, 66, 52 }, { 12, 56, 6, 72 }, { 36, 56, 30, 72 }, { 60, 58, 54, 74 } } },
}
local STAMP = {}
for _, s in ipairs(STAMPS) do STAMP[s[1]] = s[2] end
local function place(x, y)
  local z, op = box(), next_op()
  local ox, oy = math.max(0, math.min(z[1] - 80, x - 40)), math.max(0, math.min(z[2] - 80, y - 40))
  for _, l in ipairs(STAMP[stamp]) do
    local s = { w = math.min(gouge, 6), op = op }
    for i = 1, #l, 2 do s[#s + 1] = l[i] + ox; s[#s + 1] = l[i + 1] + oy end
    cuts[#cuts + 1] = s
  end
  redo = {}; changed()
end

------------------------------------------------------------------ pages to print

local function svg(mirror)
  local z, o = box(), {}
  for i, s in ipairs(cuts) do
    if i % 60 == 0 then pcall(function() ctx.budget:extend() end) end
    local c = s.w > 100 and '#000' or '#fff'
    local p = {}
    for k = 1, #s, 2 do p[#p + 1] = (mirror and z[1] - s[k] or s[k]) .. ' ' .. s[k + 1] end
    if #s == 2 then p[2] = p[1] end
    o[i] = '<path d="M' .. table.concat(p, 'L') .. '" stroke="' .. c .. '" stroke-width="' .. s.w % 100 .. '"/>'
  end
  return ('<svg id="s" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d"><rect width="%d" height="%d" fill="#000"/><g fill="none" stroke-linecap="round" stroke-linejoin="round">'):format(z[1], z[2], z[1] * 4, z[2] * 4, z[1], z[2]) .. table.concat(o) .. '</g></svg>'
end
local function export(mirror)
  local z = box()
  local wide = z[1] >= z[2]
  local name = U.safe(cur.name) .. (cur.name == 'Block ' .. cur.id and '' or ' ' .. cur.id) .. (mirror and ' transfer' or ' print')
  local about = mirror and 'This sheet is mirrored, the way the block has to look. Lay carbon paper on the block and this sheet on top, face up, then trace. Cut away what is white here. If you rub a sheet off face down instead, take the finished print: that turns itself over.'
    or 'This is how the finished print looks. To trace it on a block with carbon paper, take the transfer sheet, which is mirrored. To rub it off face down, use this one.'
  local html = '<!doctype html><meta charset="utf-8"><title>' .. name .. '</title><style>@page{size:portrait;margin:10mm}body{margin:0;background:#ddd;text-align:center;font-family:Verdana,Arial,sans-serif}svg{height:auto;margin:16px;print-color-adjust:exact;-webkit-print-color-adjust:exact}button,input{font-size:17px;padding:10px 14px;margin:6px}input{width:70px}p{max-width:640px;margin:14px auto 0;line-height:1.5}.cap{font-size:12px;margin:0 auto}@media print{.no{display:none}body{background:#fff}svg{margin:8mm 0 3mm}}</style>'
    .. '<div class="no"><p>' .. about .. '</p><label>' .. (wide and 'Width' or 'Height') .. ' in cm <input id="c" type="number" min="3" max="' .. (wide and 18 or 24) .. '" step="0.5" value="' .. z[4] .. '" oninput="z()"></label><button onclick="print()">Print</button><button onclick="p()">Save as a picture</button></div>'
    .. svg(mirror) .. (mirror and '<p class="cap">Mirrored, to trace on the block</p>' or '')
    .. '<script>var s=document.getElementById("s");function z(){var v=Math.min(' .. (wide and 18 or 24) .. ',Math.max(3,+document.getElementById("c").value||' .. z[4] .. '));s.style.width=v' .. (wide and '' or '*' .. z[1] .. '/' .. z[2]) .. '+"cm"}z();function p(){var i=new Image;i.onload=function(){var c=document.createElement("canvas");c.width=' .. z[1] * 4 .. ';c.height=' .. z[2] * 4 .. ';c.getContext("2d").drawImage(i,0,0,c.width,c.height);var l=document.createElement("a");l.download=document.title+".png";l.href=c.toDataURL();l.click()};var k=s.cloneNode(true);k.removeAttribute("style");i.src="data:image/svg+xml;charset=utf-8,"+encodeURIComponent(new XMLSerializer().serializeToString(k))}</script>'
  U.export('blockprint', name .. '.html', html)
end

------------------------------------------------------------------ screens

local S = {}
local function peg(gg, x, y) gg:rect(x - 5, y - 10, 10, 26, { fill = true, color = 0 }); gg:rect(x - 5, y - 10, 10, 26, { line_width = 2, radius = 2 }); gg:line(x - 5, y + 2, x + 5, y + 2, { line_width = 2 }) end
local function hang(gg, list, size, x, y, w, h)          -- a print on paper, pegged to a line; returns its foot
  local z = SIZE[size]
  local s = math.min((w - 20) / z[1], (h - 24) / z[2])
  local bw, bh = math.floor(z[1] * s), math.floor(z[2] * s)
  local px = x + (w - bw) // 2
  gg:rect(px - 10, y, bw + 20, bh + 24, { fill = true, color = 0 }); gg:rect(px - 10, y, bw + 20, bh + 24, { line_width = 1, radius = 1 })
  draw_block(gg, list, size, px, y + 12, s, false)
  peg(gg, px + 10, y); peg(gg, px + bw - 10, y)
  return y + bh + 24
end
local function start()
  local function make(size)
    local id = 0
    for _, b in ipairs(blocks) do id = math.max(id, b.id) end
    local b = { id = id + 1, name = 'Block ' .. (id + 1), size = size, day = U.today() }
    table.insert(blocks, 1, b); save_list(); kit.write('b' .. b.id .. '.txt', ''); U.remove('k' .. b.id .. '.txt'); thumbs = {}; open_block(b); U.page.home = 1; U.go('cut')
  end
  U.menu('Which block?', { { 'Square, 10 by 10 cm', function() make('square') end }, { 'Tall, 10 by 15 cm', function() make('tall') end }, { 'Wide, 15 by 10 cm', function() make('wide') end } })
end
function S.home(gg)
  cur = nil
  U.head(gg, 'Block Print', #blocks == 0 and 'Cut in white, print in black' or U.n(#blocks, 'print') .. ' on the line')
  if #blocks == 0 then U.mid(gg, function(gg)
    gg:line(0, 110, W, 110, { line_width = 2 })
    local l = {}
    for _, q in ipairs(STAMP.leaf) do local t = { w = 11 }; for i = 1, #q, 2 do t[#t + 1] = q[i] * 9 // 2 + 40; t[#t + 1] = q[i + 1] * 9 // 2 + 35 end; l[#l + 1] = t end
    l[#l + 1] = { w = 6, 14, 14, 426, 14, 426, 426, 14, 426, 14, 14 }
    hang(gg, l, 'square', 110, 110, 260, 264)
    U.para(gg, 44, 420, W - 88, 'In a linocut you draw the light. Take a black block, cut away what should stay white, and see it printed. Then trace it on a real block, already mirrored.', 'medium')
  end) end
  local a, b = U.pager(gg, 'home', #blocks, 4, 684)
  for i = a, b do
    local q, k = blocks[i], i - a
    local x, y = 8 + (k % 2) * 232, 92 + (k // 2) * 298
    if k % 2 == 0 then gg:line(0, y, W, y, { line_width = 2 }) end
    local f = hang(gg, thumb(q), q.size, x, y, 232, 236)
    U.center(gg, x, 232, f + 8, U.fit(q.name, 220, 'medium'), 'medium')
    U.hit(x, y - 10, 232, 286, function() open_block(q); U.go('cut') end)
  end
  U.bar(gg, { { '+ A new block', start, { on = true } } })
end

local function pad_at() local z = box(); return (W - z[1]) // 2, 12 + (510 - z[2]) // 2 end
function S.cut(gg)
  local x, y = pad_at()
  local z = box()
  if not pale then gg:rect(x, y, z[1], z[2], { fill = true }) end
  draw_cuts(gg, cuts, x, y, 1, nil, pale)
  if live and not U.skip then draw_cuts(gg, { live }, x, y, 1, nil, pale) end
  trim(gg, x, y, z[1], z[2], 8); if pale then gg:rect(x - 2, y - 2, z[1] + 4, z[2] + 4, { line_width = 2, radius = 1 }) end
  for i, g in ipairs(GOUGES) do U.btn(gg, 12 + (i - 1) * 115, 536, 109, 50, g[1], function() gouge = g[2]; if tool ~= 'stamp' then tool = 'cut' end end, { on = tool ~= 'ink' and gouge == g[2] }) end
  U.btn(gg, 357, 536, 111, 50, 'Ink back', function() tool = 'ink' end, { on = tool == 'ink' })
  U.btn(gg, 12, 594, 109, 50, 'Undo', undo, { off = #cuts == 0 }); U.btn(gg, 127, 594, 109, 50, 'Redo', again, { off = #redo == 0 })
  U.btn(gg, 242, 594, 226, 50, tool == 'stamp' and 'Put away: ' .. stamp or 'Stamps', function() if tool == 'stamp' then tool = 'cut' else U.go('stamps') end end, { on = tool == 'stamp' })
  U.para(gg, 14, 660, W - 28, full and 'This block is full of cuts. You can still undo, look at the print, or start another block.' or tool == 'ink' and 'Paint over a cut to close it. Real lino does not forgive like this.' or tool == 'stamp' and 'Tap the block to cut the ' .. stamp .. ' there.' or 'Your finger is the gouge: what you cut stays white.', 'small', 3)
  U.bar(gg, { { 'Done', U.back }, { 'See the print', function() U.go('print', false) end, { on = true } }, { 'More', function()
    U.menu(cur.name, { { 'Name', function() U.ask('Name this block', cur.name, function(s) if s ~= '' then cur.name = s; save_list() end end, 40) end },
      { pale and 'Work on black again' or 'Work on white, it flashes less', function() pale = not pale; save_list() end },
      { 'Start this block again', function() U.sure('Ink the whole block again?', 'All its cuts close. This cannot be undone.', 'Ink it', function() cuts, redo = {}, {}; changed() end) end },
      { 'Delete this block', function() U.sure('Delete ' .. cur.name .. '?', 'This cannot be undone.', 'Delete', function()
        U.remove('b' .. cur.id .. '.txt'); U.remove('k' .. cur.id .. '.txt'); thumbs[cur.id] = nil
        for i, b in ipairs(blocks) do if b == cur then table.remove(blocks, i) break end end
        save_list(); cur = nil; U.home() end) end } }) end } })
end
function S.stamps(gg)
  U.head(gg, 'Stamps', 'Small cuts to repeat, in the thin or medium gouge')
  for i, s in ipairs(STAMPS) do
    local x, y = 12 + ((i - 1) % 3) * 155, 90 + ((i - 1) // 3) * 190
    gg:rect(x, y, 146, 178, { line_width = 2, radius = 12 })
    local l = {}
    for k, q in ipairs(s[2]) do l[k] = { w = 4, table.unpack(q) } end
    draw_cuts(gg, l, x + 25, y + 18, 1.2, nil, true); U.center(gg, x, 146, y + 142, s[1], 'medium')
    U.hit(x, y, 146, 178, function() stamp, tool = s[1], 'stamp'; U.back() end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.print(gg, mirror)
  U.btn(gg, 12, 10, 224, 48, 'The print', function() U.arg = false end, { on = not mirror }); U.btn(gg, 244, 10, 224, 48, 'The block', function() U.arg = true end, { on = mirror })
  local z = box()
  if mirror then
    local s = math.min(400 / z[1], 440 / z[2])
    local w, h = math.floor(z[1] * s), math.floor(z[2] * s)
    local x, y = (W - w) // 2 - 6, 84 + (440 - h) // 2
    draw_block(gg, cuts, cur.size, x, y, s, true); gg:rect(x, y, w, h, { line_width = 2, radius = 1 })
    gg:polygon({ x + w, y, x + w + 12, y + 12, x + w + 12, y + h + 12, x + 12, y + h + 12, x, y + h, x + w, y + h }, { fill = true, color = 0 })
    gg:polyline({ x + w, y, x + w + 12, y + 12, x + w + 12, y + h + 12, x + 12, y + h + 12, x, y + h }, { line_width = 2 }); gg:line(x + w, y + h, x + w + 12, y + h + 12, { line_width = 2 })
    U.para(gg, 20, 556, W - 40, 'The block is the mirror of the print. The transfer sheet comes like this, ready to trace with carbon paper.', 'small', 3)
    U.btn(gg, 12, 652, W - 24, 60, 'Save the transfer sheet', function() export(true) end)
  else
    gg:line(0, 92, W, 92, { line_width = 2 })
    hang(gg, cuts, cur.size, 20, 92, W - 40, 440)
    U.para(gg, 20, 556, W - 40, 'This is how it comes off the block: what you cut is paper, the rest is ink.', 'small', 3)
    U.btn(gg, 12, 652, W - 24, 60, 'Save the finished print', function() export(false) end)
  end
  U.bar(gg, { { 'Back to the block', U.back } })
end

U.run(S, {
  load = function()
    blocks, pale, thumbs, cur = {}, false, {}, nil
    for _, f in ipairs(U.rows('blocks.txt')) do
      if f[1] == 'S' then pale = f[2] == '1' else blocks[#blocks + 1] = { id = tonumber(f[2]) or 0, name = f[3] or '', size = SIZE[f[4]] and f[4] or 'square', day = tonumber(f[5]) or 0 } end
    end
  end,
  leave = function() if live and cur then cuts[#cuts + 1] = thin_out(live); live = nil; save() end; close_block() end,
  pointer = function(ev)
    hush = false
    if U.cur ~= 'cut' or not cur then live = nil; return false end
    local px, py = pad_at()
    local z = box()
    local x, y = math.floor((ev.x or 0) - px), math.floor((ev.y or 0) - py)
    local inside = x >= 0 and y >= 0 and x < z[1] and y < z[2]
    if ev.phase == 'down' then
      if not inside or full then return false end
      if tool ~= 'stamp' then live = { w = tool == 'ink' and 114 or gouge, op = next_op(), x, y }; shown = { x, y }; U.quick(live, function(gg) if not live then return end; local s = U.smooth(live, 0.9); s.w, s.op = live.w, live.op; draw_cuts(gg, { s }, px, py, 1, nil, pale); trim(gg, px, py, z[1], z[2], 8) end) end
      return true
    end
    if tool == 'stamp' then if ev.phase == 'up' and inside and not full then place(x, y); return true end return false end
    if not live then return false end
    x, y = math.max(0, math.min(z[1] - 1, x)), math.max(0, math.min(z[2] - 1, y))
    if math.abs(x - live[#live - 1]) + math.abs(y - live[#live]) >= 4 then live[#live + 1] = x; live[#live + 1] = y end
    if ev.phase == 'up' then local w, op = live.w, live.op; local z = U.smooth(live, 0.9); z.w, z.op = w, op; cuts[#cuts + 1] = z; U.inked = true; U.commit(); live, redo = nil, {}; U.quick(nil); count_full(); U.soon(save)
    elseif math.abs(x - shown[1]) + math.abs(y - shown[2]) >= 6 then shown = { x, y }
    else hush = true end
    return true
  end,
})
if rawget(_G, '__TEST') then __TEST.api.cuts = function() return cuts end; __TEST.api.full = function() return full end end
