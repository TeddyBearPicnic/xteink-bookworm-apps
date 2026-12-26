-- Bookplate Maker (MIT): a label for the inside of a book: a frame, a drawn motif or one's own drawing, a few words
-- and a name; printed eight to a sheet, or kept as one picture. plates.txt lists them; d<id>.txt is a plate's own drawing.
local U = require('ui')
local W, H = kit.W, kit.H
local PW, PH, PX, PY = 360, 480, 60, 60               -- a plate, and where it stands on the screen
local plates, pad = {}, nil                          -- { id, frame, motif (0: my own), words, name, line }
local at = 1

local function save() local r = {}; for i, p in ipairs(plates) do r[i] = { p.id, p.frame, p.motif, p.words, p.name, p.line } end; U.save('plates.txt', r) end
local function mine(p) if not p.strokes then p.strokes = U.text_strokes(kit.read('d' .. p.id .. '.txt')) end return p.strokes end

------------------------------------------------------------------ frames, 360 x 480; the middle, 40 to 320 by 44 to 436, stays free

local function mirror(d, fn)                         -- the same corner four times: fn(X, Y) with X and Y turning the numbers round
  for _, k in ipairs({ { false, false }, { true, false }, { false, true }, { true, true } }) do
    fn(function(p) local o = {}; for i = 1, #p, 2 do o[i] = k[1] and 360 - p[i] or p[i]; o[i + 1] = k[2] and 480 - p[i + 1] or p[i + 1] end return o end)
  end
end
local function leaf(d, x, y, dx, dy, s, w)           -- a pointed leaf from x, y towards dx, dy; w: how wide
  w = w or 0.26
  local p = {}
  for _, q in ipairs({ { 0, 0 }, { 0.25, 0.75 }, { 0.5, 1 }, { 0.75, 0.6 }, { 1, 0 }, { 0.75, -0.6 }, { 0.5, -1 }, { 0.25, -0.75 } }) do p[#p + 1] = x + (dx * q[1] - dy * q[2] * w) * s; p[#p + 1] = y + (dy * q[1] + dx * q[2] * w) * s end
  d.poly(p)
end
local function moon(cx, cy, r)                       -- a crescent, open to the right
  local p = {}
  for i = 0, 16 do local t = math.rad(50 + i * 260 / 16); p[#p + 1] = cx + math.cos(t) * r; p[#p + 1] = cy + math.sin(t) * r end
  local x, h = cx + math.cos(math.rad(50)) * r, math.sin(math.rad(50)) * r
  for i = 0, 12 do local t = -1 + i / 6; p[#p + 1] = x - math.sqrt(1 - t * t) * r * 0.95; p[#p + 1] = cy + t * h end
  return p
end
local function dome(cx, base, rx, ry)                -- a mushroom's hat
  local p = {}
  for i = 0, 12 do local t = math.pi - i * math.pi / 12; p[#p + 1] = cx + math.cos(t) * rx; p[#p + 1] = base - math.sin(t) * ry end
  return p
end
local FRAMES = {
  { 'Two lines', function(d) d.box(6, 6, 348, 468, 6); d.box(18, 18, 324, 444, 1.5) end },
  { 'Fans', function(d)
    d.box(6, 6, 348, 468, 2); d.box(14, 14, 332, 452, 4)
    mirror(d, function(m) for i = 0, 4 do local t = i * math.pi / 8; d.line(m({ 14, 14, 14 + math.cos(t) * 56, 14 + math.sin(t) * 56 }), 2) end
      local a = {}; for i = 0, 8 do local t = i * math.pi / 16; a[#a + 1] = 14 + math.cos(t) * 56; a[#a + 1] = 14 + math.sin(t) * 56 end; d.line(m(a), 3) end)
  end },
  { 'Leaves', function(d)
    d.box(18, 18, 324, 444, 2, 8)
    for i = 0, 9 do local x = 45 + i * 30; local k = i % 2 == 0 and 1 or -1; leaf(d, x, 18, 0.8, 0.6 * k, 28); leaf(d, x, 462, 0.8, 0.6 * k, 28) end
    for i = 0, 13 do local y = 45 + i * 30; local k = i % 2 == 0 and 1 or -1; leaf(d, 18, y, 0.6 * k, 0.8, 28); leaf(d, 342, y, 0.6 * k, 0.8, 28) end
  end },
  { 'Window', function(d)
    for _, q in ipairs({ { 14, 6, 6 }, { 26, 18, 2 } }) do
      local p = { q[1], 466, q[1], 150 }
      for i = 0, 20 do local t = math.pi - i * math.pi / 20; p[#p + 1] = 180 + math.cos(t) * (180 - q[1]); p[#p + 1] = 150 - math.sin(t) * (150 - q[2]) end
      p[#p + 1] = 360 - q[1]; p[#p + 1] = 466; d.line(p, q[3])
    end
    d.box(4, 456, 352, 18, 3, 2)
  end },
  { 'Stitches', function(d)
    d.box(6, 6, 348, 468, 4, 18)
    for i = 0, 11 do d.line({ 36 + i * 25, 22, 49 + i * 25, 22 }, 3); d.line({ 36 + i * 25, 458, 49 + i * 25, 458 }, 3) end
    for i = 0, 15 do d.line({ 22, 42 + i * 26, 22, 56 + i * 26 }, 3); d.line({ 338, 42 + i * 26, 338, 56 + i * 26 }, 3) end
  end },
  { 'Lace', function(d)
    local p = {}
    local function edge(x1, y1, x2, y2, n)
      local dx, dy = (x2 - x1) / n, (y2 - y1) / n
      for i = 0, n - 1 do for k = 0, 5 do local t = k / 6; local b = math.sin(t * math.pi) * 12; p[#p + 1] = x1 + dx * (i + t) + (dy > 0 and b or dy < 0 and -b or 0); p[#p + 1] = y1 + dy * (i + t) + (dx > 0 and -b or dx < 0 and b or 0) end end
    end
    edge(18, 18, 342, 18, 12); edge(342, 18, 342, 462, 16); edge(342, 462, 18, 462, 16 * 324 // 444 + 1); edge(18, 462, 18, 18, 16)
    p[#p + 1] = p[1]; p[#p + 1] = p[2]; d.line(p, 3); d.box(26, 26, 308, 428, 1.5)
  end },
  { 'Night sky', function(d)
    d.box(6, 6, 348, 468, 2, 4)
    local function star(x, y, r) local p = {}; for i = 0, 7 do local t, q = i * math.pi / 4, i % 2 == 0 and r or r * 0.3; p[#p + 1] = x + math.sin(t) * q; p[#p + 1] = y - math.cos(t) * q end; d.poly(p) end
    mirror(d, function(m) for _, q in ipairs({ { 28, 28, 18 }, { 66, 20, 7 }, { 20, 68, 7 }, { 100, 26, 4 }, { 26, 108, 4 }, { 132, 18, 7 }, { 18, 150, 7 }, { 158, 27, 3 }, { 27, 184, 3 }, { 19, 214, 6 } }) do local c = m({ q[1], q[2] }); star(c[1], c[2], q[3]) end end)
  end },
  { 'Bookshelf', function(d)
    d.box(6, 6, 348, 468, 4, 4)
    for r, base in ipairs({ 40, 470 }) do
      local x = 12
      for i = 1, 18 do
        local w, h = 12 + (i * 7 + r * 5) % 10, 18 + (i * 11 + r * 3) % 13
        if x + w > 346 then break end
        if (i + r) % 3 == 0 then d.fill(x, base - h, w, h) else d.box(x, base - h, w, h, 2); d.line({ x + 2, base - h + 5, x + w - 3, base - h + 5 }, 1.5) end
        x = x + w + 1
      end
    end
    d.line({ 8, 41, 352, 41 }, 3)
  end },
}

------------------------------------------------------------------ motifs, 100 x 100

local MOTIFS = {
  { 'Book', function(d)
    d.white({ 50, 84, 28, 74, 6, 80, 6, 34, 28, 27, 50, 36 }, 3); d.white({ 50, 84, 72, 74, 94, 80, 94, 34, 72, 27, 50, 36 }, 3)
    for i = 0, 3 do d.line({ 14, 43 + i * 9, 28, 38 + i * 9, 42, 44 + i * 9 }, 1.5); d.line({ 58, 44 + i * 9, 72, 38 + i * 9, 86, 43 + i * 9 }, 1.5) end
    d.poly({ 47, 6, 50, 0, 53, 6, 59, 9, 53, 12, 50, 18, 47, 12, 41, 9 })
  end },
  { 'Owl', function(d)
    d.white({ 26, 22, 24, 6, 38, 14, 62, 14, 76, 6, 74, 22, 78, 46, 72, 74, 60, 86, 40, 86, 28, 74, 22, 46 }, 3)
    d.disc(38, 32, 11, 3); d.disc(62, 32, 11, 3); d.dot(39, 32, 5); d.dot(61, 32, 5); d.poly({ 46, 40, 54, 40, 50, 50 })
    for r = 0, 2 do for c = 0, 3 - r do local x, y = 38 + c * 8 + r * 4, 58 + r * 8; d.line({ x - 3, y, x, y + 4, x + 3, y }, 1.5) end end
    d.line({ 27, 46, 34, 60, 34, 76 }, 2); d.line({ 73, 46, 66, 60, 66, 76 }, 2)
    d.fill(8, 88, 84, 5, 2); for _, x in ipairs({ 40, 60 }) do d.line({ x - 5, 86, x - 5, 92 }, 2); d.line({ x, 86, x, 92 }, 2); d.line({ x + 5, 86, x + 5, 92 }, 2) end
  end },
  { 'Cat', function(d)
    d.box(10, 76, 80, 12, 3, 2); d.box(18, 64, 66, 12, 3, 2); d.line({ 20, 82, 40, 82 }, 2); d.line({ 28, 70, 48, 70 }, 2)
    d.poly({ 34, 64, 32, 46, 38, 32, 34, 22, 34, 8, 41, 14, 50, 14, 57, 8, 57, 22, 53, 32, 62, 44, 66, 64 }); d.line({ 64, 62, 78, 60, 80, 46, 72, 40 }, 5)
    d.hollow(41, 21, 2); d.hollow(50, 21, 2)
  end },
  { 'Moon', function(d)
    d.poly(moon(46, 52, 38))
    for _, q in ipairs({ { 66, 46, 10 }, { 88, 30, 6 }, { 86, 66, 5 }, { 8, 14, 5 } }) do local p = {}; for i = 0, 7 do local t, r = i * math.pi / 4, i % 2 == 0 and q[3] or q[3] * 0.35; p[#p + 1] = q[1] + math.sin(t) * r; p[#p + 1] = q[2] - math.cos(t) * r end; d.poly(p) end
  end },
  { 'Tree', function(d)
    d.poly({ 45, 90, 47, 60, 34, 46, 38, 44, 48, 54, 49, 36, 53, 36, 53, 52, 63, 42, 67, 45, 54, 60, 56, 90 }); d.line({ 20, 90, 82, 90 }, 3)
    for _, q in ipairs({ { 50, 20, 15 }, { 28, 34, 13 }, { 72, 34, 13 } }) do d.ring(q[1], q[2], q[3], 3) end
    for _, q in ipairs({ { 44, 18 }, { 54, 14 }, { 53, 25 }, { 24, 32 }, { 32, 37 }, { 69, 31 }, { 76, 37 } }) do leaf(d, q[1], q[2], 0.7, -0.7, 8) end
  end },
  { 'Teacup', function(d)
    d.white({ 18, 44, 74, 44, 70, 64, 60, 78, 32, 78, 22, 64 }, 3); d.line({ 73, 48, 86, 48, 88, 58, 80, 66, 70, 65 }, 4); d.white({ 10, 82, 82, 82, 74, 90, 18, 90 }, 3)
    d.line({ 22, 52, 71, 52 }, 1.5); for i = 0, 2 do local x = 32 + i * 14; d.line({ x, 36, x + 4, 29, x - 1, 22, x + 3, 14 }, 2.5) end
    leaf(d, 46, 72, 0, -1, 14); leaf(d, 46, 72, 0.8, -0.6, 12); leaf(d, 46, 72, -0.8, -0.6, 12)
  end },
  { 'Key', function(d)
    d.ring(50, 24, 17, 5); d.ring(50, 24, 7, 2); d.fill(47, 41, 6, 50); d.fill(53, 72, 14, 6); d.fill(53, 83, 18, 6); d.fill(42, 44, 16, 5, 1); d.dot(50, 4, 4); d.dot(30, 24, 4); d.dot(70, 24, 4)
  end },
  { 'Ship', function(d)
    d.poly({ 10, 66, 90, 66, 78, 82, 22, 82 }); d.line({ 48, 8, 48, 66 }, 3); d.white({ 52, 14, 82, 58, 52, 58 }, 3); d.white({ 44, 22, 44, 58, 18, 58 }, 3); d.poly({ 48, 4, 62, 8, 48, 12 })
    local p = {}; for i = 0, 16 do p[#p + 1] = 4 + i * 5.75; p[#p + 1] = 90 + (i % 2) * 4 end; d.line(p, 2.5)
  end },
  { 'Lamp', function(d)
    d.white({ 34, 12, 66, 12, 80, 44, 20, 44 }, 3); d.fill(47, 44, 6, 32); d.poly({ 30, 84, 36, 76, 64, 76, 70, 84 }); d.line({ 66, 44, 66, 56 }, 2); d.dot(66, 58, 3)
    for _, q in ipairs({ { 14, 52, 6, 62 }, { 28, 52, 24, 64 }, { 78, 52, 82, 64 }, { 88, 50, 96, 58 } }) do d.line(q, 2) end; d.line({ 10, 85, 90, 85 }, 3)
  end },
  { 'Fern', function(d)
    d.line({ 50, 94, 49, 60, 52, 30, 60, 8 }, 3)
    for i = 0, 7 do local y, s = 80 - i * 9.5, 40 - i * 4; local x = i < 3 and 50 or 50 + (i - 3) * 1.7; leaf(d, x, y, -0.86, -0.5, s, 0.09 + i * 0.012); leaf(d, x, y, 0.86, -0.5, s, 0.09 + i * 0.012) end
  end },
  { 'Bird', function(d)
    d.poly({ 14, 40, 26, 30, 38, 30, 46, 42, 70, 48, 96, 40, 76, 60, 58, 70, 40, 70, 28, 60, 24, 44 }); d.hollow(32, 38, 2.5)
    d.white({ 42, 48, 62, 52, 78, 52, 62, 62, 48, 62 }, 2); d.line({ 44, 70, 42, 82 }, 2.5); d.line({ 52, 70, 52, 82 }, 2.5)
    d.line({ 6, 84, 94, 82 }, 4); leaf(d, 74, 82, 0.6, -0.8, 16); leaf(d, 20, 83, -0.5, -0.86, 14); leaf(d, 84, 83, 0.7, 0.7, 13)
  end },
  { 'Mushrooms', function(d)
    d.box(36, 46, 16, 42, 3, 5); d.white(dome(44, 50, 34, 34), 3); d.dot(34, 32, 5); d.dot(54, 28, 4); d.dot(60, 42, 4); d.dot(24, 43, 3)
    d.box(72, 70, 9, 18, 3, 3); d.white(dome(76, 71, 17, 16), 3); d.dot(76, 64, 2.5)
    d.line({ 6, 88, 96, 88 }, 3); d.line({ 18, 88, 14, 76 }, 2); d.line({ 22, 88, 23, 74 }, 2); d.line({ 60, 88, 58, 78 }, 2)
  end },
}
local WORDS = { 'Ex Libris', 'From the library of', 'This book belongs to', 'Please return me to', 'Read and loved by', 'A gift from' }

------------------------------------------------------------------ the plate

local function plate(g, p, x, y)
  FRAMES[FRAMES[p.frame] and p.frame or 1][2](U.pen(g, x, y, 1))
  if p.words ~= '' then U.center(g, x, PW, y + 62, U.fit(p.words, 250, 'large'), 'large') end
  local f = #kit.wrap(p.name, 'large', 262) > 2 and 'medium' or 'large'
  for _, r in ipairs(kit.wrap(p.name, 'large', 262)) do if kit.width(kit.font('large'), r) > 262 then f = 'medium' end end
  local rows = p.name ~= '' and kit.wrap(p.name, f, 262) or {}
  local my = y + (#rows > 1 and 100 or 108)
  if p.motif == 0 then U.draw_strokes(g, mine(p), x + 70, my, 0.5) else MOTIFS[MOTIFS[p.motif] and p.motif or 1][2](U.pen(g, x + 75, my, 2.1)) end
  local ny = y + (#rows > 1 and 326 or 344)
  for i = 1, math.min(2, #rows) do U.center(g, x, PW, ny + (i - 1) * 34, U.fit(i == 2 and table.concat(rows, ' ', 2) or rows[i], 270, f), f) end
  if p.line ~= '' then U.center(g, x, PW, y + 402, U.fit(p.line, 270)) end
end
local FACE = 'font-family="Georgia,\'Times New Roman\',serif"'
local function placed(g, p, x, y, s) g:raw(('<g %s transform="translate(%.1f %.1f) scale(%.4f)">'):format(FACE, x, y, s)); plate(g, p, 0, 0); g:raw('</g>') end
local function name_of(p, what) return 'Bookplate ' .. p.id .. ' ' .. (p.name ~= '' and U.safe(p.name) .. ' ' or '') .. what .. '.html' end
local function print_sheet(p)
  local g = U.svg()
  local s, w, h = 0.7, 252, 336
  for i = 0, 7 do
    local x, y = 25 + (i % 4) * 266, 75 + (i // 4) * 364
    placed(g, p, x, y, s)
  end
  local cut = ''                                     -- thin lines to cut along, halfway between the plates
  for i = 0, 4 do local x = 18 + i * 266; cut = cut .. ('M%d 40V%d'):format(x, 810) end
  for i = 0, 2 do cut = cut .. ('M6 %dH1094'):format(61 + i * 364) end
  g:raw('<path d="' .. cut .. '" stroke="#999" stroke-dasharray="2 6" fill="none"/>')
  local html = U.page_html('Bookplates', g:done(), 1100, 850, 'landscape'):gsub('<svg id="s"', '<p class="no">Print on one sheet, landscape. Sticker paper is easiest; plain paper and a little glue work too. Cut along the dotted lines.</p>%0', 1)
  U.export('bookplate', name_of(p, 'sheet'), html)
end
local function print_one(p)
  local g = U.svg()
  placed(g, p, 60, 60, 3)
  U.export('bookplate', name_of(p, 'picture'), U.page_html('Bookplate', g:done(), 1200, 1560))
end

------------------------------------------------------------------ screens

local S = {}
local function new(from)
  local id = 0
  for _, p in ipairs(plates) do id = math.max(id, p.id) end
  local p = { id = id + 1, frame = 1, motif = 1, words = 'Ex Libris', name = '', line = '' }
  if from then for _, k in ipairs({ 'frame', 'motif', 'words', 'name', 'line' }) do p[k] = from[k] end; kit.write('d' .. p.id .. '.txt', U.strokes_text(mine(from))) else p.frame, p.motif = id % #FRAMES + 1, id % #MOTIFS + 1; if plates[1] then p.name = plates[1].name end end
  table.insert(plates, 1, p); at = 1; save()
end
function S.home(gg)
  if #plates == 0 then
    U.head(gg, 'Bookplate Maker', 'A label for the inside of your books')
    plate(gg, { frame = 3, motif = 2, words = 'Ex Libris', name = 'Your name', line = '' }, PX, 80)
    U.para(gg, 40, 580, W - 80, 'Choose a frame, a picture and your words. Print eight to a sheet, cut them out and paste them in.', 'medium')
    U.bar(gg, { { 'Make a bookplate', function() new(); U.go('edit') end, { on = true } } })
    return
  end
  at = math.max(1, math.min(#plates, at))
  local p = plates[at]
  U.center(gg, 0, W, 20, #plates == 1 and 'Your bookplate' or 'Bookplate ' .. at .. ' of ' .. #plates, 'medium')
  plate(gg, p, PX, PY)
  U.hit(PX, PY, PW, PH, function() U.go('edit') end)
  if #plates > 1 then U.btn(gg, 6, 270, 48, 80, '<', function() at = (at - 2) % #plates + 1 end); U.btn(gg, W - 54, 270, 48, 80, '>', function() at = at % #plates + 1 end) end
  U.btn(gg, 12, 562, W - 24, 58, 'Print a sheet of eight', function() print_sheet(p) end); U.btn(gg, 12, 628, W - 24, 58, 'Save as one picture', function() print_one(p) end)
  U.center(gg, 0, W, 700, 'Both are pages to open on a computer.')
  U.bar(gg, { { '+ New', function() new(); U.go('edit') end }, { 'Change', function() U.go('edit') end, { on = true } }, { 'More', function() U.menu('This bookplate', { { 'Make a copy to change', function() new(p); U.go('edit') end },
    { 'Delete it', function() U.sure('Delete this bookplate?', 'This cannot be undone.', 'Delete', function() U.remove('d' .. p.id .. '.txt'); table.remove(plates, at); save() end) end } }) end } })
end
function S.edit(gg)
  local p = plates[at]
  plate(gg, p, PX, 12)
  U.hit(PX, 12, PW, 90, function() U.go('words') end); U.hit(PX, 102, PW, 230, function() U.page.motif = 1; U.go('motif') end)
  local function name() U.ask('Name', p.name, function(s) p.name = s; save() end, 50) end
  local function line() U.ask('A small line below, like a town or a year', p.line, function(s) p.line = s; save() end, 50) end
  U.hit(PX, 332, PW, 60, name); U.hit(PX, 392, PW, 90, line)
  local bw = 224
  U.btn(gg, 12, 506, bw, 54, 'Frame', function() U.go('frame') end); U.btn(gg, 244, 506, bw, 54, 'Picture', function() U.go('motif') end)
  U.btn(gg, 12, 568, bw, 54, 'Words', function() U.go('words') end); U.btn(gg, 244, 568, bw, 54, 'Name', name, { on = p.name == '' })
  U.btn(gg, 12, 630, bw, 54, 'Small line', line); U.btn(gg, 244, 630, bw, 54, 'Surprise me', function()
    local f, m = p.frame, p.motif
    p.frame = (f - 1 + math.random(1, #FRAMES - 1)) % #FRAMES + 1
    if m > 0 then p.motif = (m - 1 + math.random(1, #MOTIFS - 1)) % #MOTIFS + 1 end
    save()
  end)
  U.center(gg, 0, W, 700, 'Every change is kept.')
  U.bar(gg, { { 'Done', U.back, { on = p.name ~= '' } } })
end
function S.frame(gg)
  U.head(gg, 'Frame')
  for i, f in ipairs(FRAMES) do
    local x, y = 14 + ((i - 1) % 3) * 152, 64 + ((i - 1) // 3) * 222
    f[2](U.pen(gg, x + 7, y, 0.366)); U.center(gg, x, 146, y + 184, f[1])
    if i == plates[at].frame then gg:rect(x, y - 7, 146, 218, { line_width = 4, radius = 8 }) end
    U.hit(x, y - 7, 146, 218, function() plates[at].frame = i; save(); U.back() end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.motif(gg)
  local p = plates[at]
  U.head(gg, 'Picture')
  for i, f in ipairs(MOTIFS) do
    local x, y = 14 + ((i - 1) % 3) * 152, 64 + ((i - 1) // 3) * 144
    gg:rect(x, y, 146, 136, { line_width = p.motif == i and 5 or 1, radius = 10 }); f[2](U.pen(gg, x + 23, y + 6, 1)); U.center(gg, x, 146, y + 111, f[1])
    U.hit(x, y, 146, 136, function() p.motif = i; save(); U.back() end)
  end
  U.btn(gg, 12, 650, W - 24, 62, p.motif == 0 and 'Draw on' or #mine(p) > 0 and 'My own drawing' or 'Draw my own', function()
    p.motif = 0; save(); pad = U.pad({ x = 20, y = 74, w = 440, h = 440, pen = 9, strokes = mine(p) })
    pad.changed = function() p.strokes = pad.strokes; kit.write('d' .. p.id .. '.txt', U.strokes_text(pad.strokes)) end
    U.go('draw')
  end)
  U.bar(gg, { { 'Back', U.back } })
end
function S.draw(gg)
  U.text(gg, 20, 14, 'Draw your own picture', 'medium'); U.text(gg, 20, 44, 'It is printed at half this size, so big shapes work best.')
  U.draw_pad(gg, pad)
  for i, b in ipairs({ { 'Fine', 4 }, { 'Pen', 9 }, { 'Brush', 18 }, { 'Eraser', 0 } }) do U.btn(gg, 12 + (i - 1) * 116, 532, 108, 52, b[1], function() pad.pen = b[2] end, { on = pad.pen == b[2], font = 'small' }) end
  U.btn(gg, 12, 594, 224, 52, 'Undo', function() U.pad_undo(pad) end, { font = 'small', off = not pad.before })
  U.btn(gg, 244, 594, 224, 52, 'Start again', function() U.sure('Wipe the drawing away?', 'Undo brings it back while you are on this page.', 'Wipe', function() pad.before = pad.strokes; pad.strokes = {}; pad.changed() end) end, { font = 'small', off = #pad.strokes == 0 })
  U.bar(gg, { { 'Done', function() U.back(); if U.cur == 'motif' then U.back() end end, { on = true } } })
end
function S.words(gg)
  local p = plates[at]
  local function set(s) p.words = s; save(); U.back() end
  U.head(gg, 'Words above the picture')
  for i, w in ipairs(WORDS) do U.btn(gg, 40, 84 + (i - 1) * 72, W - 80, 62, w, function() set(w) end, { on = p.words == w }) end
  local y = 84 + #WORDS * 72
  U.btn(gg, 40, y, W - 80, 62, 'My own words', function() U.ask('Words', p.words, function(s) set(s) end, 30) end); U.btn(gg, 40, y + 72, W - 80, 62, 'No words', function() set('') end)
  U.bar(gg, { { 'Back', U.back } })
end

U.run(S, { load = function()
    plates = {}
    for _, f in ipairs(U.rows('plates.txt')) do plates[#plates + 1] = { id = tonumber(f[1]) or 0, frame = tonumber(f[2]) or 1, motif = tonumber(f[3]) or 1, words = f[4] or '', name = f[5] or '', line = f[6] or '' } end
  end,
  pointer = function(ev) return U.cur == 'draw' and pad ~= nil and U.pad_input(pad, ev) end,
  turn = function(d) if U.cur == 'home' and #plates > 1 then at = (at - 1 + d) % #plates + 1; return true end end })
if rawget(_G, '__TEST') then __TEST.api.plates = function() return plates end; __TEST.api.set = function(f, m) plates[at].frame, plates[at].motif = f, m end end
