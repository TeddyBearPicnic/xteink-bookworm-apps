-- Mending Basket (MIT): things waiting to be mended, what they need, and how each was fixed last time.
-- items.txt: one row per thing; s<id>.txt: its sketch. Lists inside a row are split by new lines.
local U = require('ui')
local W, H = kit.W, kit.H
local items, sel, pad, field = {}, nil, nil, nil
local shown, shown_n = {}, 0                  -- sketches read so far
local PW, PH = 440, 440

------------------------------------------------------------------ the kinds: a drawing (80 x 80) and what is often said of them

local KINDS = {
  { 'clothes', 'Clothes', 'Jumper', { 'a hole', 'a ripped seam', 'a lost button', 'a stuck zip', 'a loose hem', 'worn thin' }, { 'thread', 'a button', 'a patch', 'a zip', 'darning wool', 'elastic' },
    { 'sewed it by hand', 'sewed it by machine', 'darned it', 'put a patch on', 'new button', 'new zip' }, function(d)
      d.white({ 27, 10, 53, 10, 66, 16, 78, 46, 66, 52, 60, 40, 60, 74, 20, 74, 20, 40, 14, 52, 2, 46, 14, 16 }, 3)
      d.line({ 27, 10, 33, 18, 47, 18, 53, 10 }, 3); d.line({ 20, 67, 60, 67 }, 2); for i = 0, 6 do d.line({ 24 + i * 5.4, 68, 24 + i * 5.4, 73 }, 1) end
      d.box(35, 36, 16, 16, 2); for i = 0, 2 do d.line({ 38 + i * 5, 33, 38 + i * 5, 39 }, 2); d.line({ 38 + i * 5, 49, 38 + i * 5, 55 }, 2) end end },
  { 'shoe', 'Shoe', 'Shoe', { 'the sole is coming off', 'a broken lace', 'a worn heel', 'a hole', 'a broken buckle' }, { 'shoe glue', 'laces', 'new heels', 'insoles', 'waxed thread' },
    { 'glued the sole', 'new laces', 'new heels', 'stitched it', 'took it to a cobbler' }, function(d)
      d.white({ 8, 20, 34, 20, 40, 34, 58, 44, 72, 48, 76, 58, 76, 62, 8, 62 }, 3); d.fill(6, 62, 72, 7, 2); d.fill(6, 66, 20, 9, 1)
      d.line({ 8, 27, 34, 27 }, 2); for i = 0, 2 do d.line({ 34 + i * 7, 38 + i * 4, 43 + i * 7, 31 + i * 5 }, 3) end; d.line({ 58, 45, 58, 61 }, 2) end },
  { 'furniture', 'Furniture', 'Chair', { 'wobbly', 'a loose screw', 'a broken leg', 'scratched', 'a drawer sticks', 'a torn cover' }, { 'wood glue', 'screws', 'sandpaper', 'a hinge', 'wood oil', 'clamps' },
    { 'glued and clamped it', 'tightened the screws', 'new screws', 'sanded it', 'new hinge', 'a new cover' }, function(d)
      d.box(20, 4, 5, 72, 2); d.box(52, 4, 5, 40, 2); d.box(22, 8, 33, 7, 2); d.box(24, 22, 29, 6, 2); d.white({ 18, 42, 58, 42, 68, 52, 12, 52 }, 3); d.box(12, 52, 5, 25, 2); d.box(63, 52, 5, 25, 2); d.line({ 52, 53, 52, 70 }, 3); d.line({ 17, 66, 63, 66 }, 2) end },
  { 'lamp', 'Lamp or gadget', 'Lamp', { 'does not turn on', 'flickers', 'a broken switch', 'a flat battery', 'a loose cable', 'a cracked case' }, { 'a bulb', 'batteries', 'a fuse', 'a small screwdriver', 'a spare part' },
    { 'new bulb', 'new batteries', 'new fuse', 'cleaned it', 'took it to a repairer' }, function(d)
      d.box(37, 38, 6, 30, 2); d.white({ 26, 8, 54, 8, 68, 40, 12, 40 }, 3); d.line({ 32, 14, 25, 34 }, 2); d.line({ 40, 14, 40, 34 }, 2); d.line({ 48, 14, 55, 34 }, 2); d.white({ 24, 66, 56, 66, 60, 75, 20, 75 }, 3); d.line({ 60, 72, 70, 74, 76, 66, 72, 58 }, 2); d.line({ 52, 41, 52, 52 }, 2); d.dot(52, 54, 2.5) end },
  { 'toy', 'Toy', 'Bear', { 'a ripped seam', 'lost its stuffing', 'a piece came off', 'a missing eye', 'a flat battery', 'a wheel is off' }, { 'thread', 'stuffing', 'glue', 'batteries', 'felt', 'paint' },
    { 'sewed it up', 'stuffed it again', 'glued it', 'new batteries', 'painted it' }, function(d)
      d.disc(22, 14, 8, 3); d.disc(58, 14, 8, 3); d.disc(20, 48, 9, 3); d.disc(60, 48, 9, 3); d.disc(25, 70, 9, 3); d.disc(55, 70, 9, 3); d.disc(40, 56, 20, 3); d.disc(40, 24, 20, 3)
      d.dot(33, 20, 3); d.line({ 44, 17, 50, 23 }, 2); d.line({ 50, 17, 44, 23 }, 2); d.disc(40, 31, 7, 2); d.dot(40, 28, 2.5); d.line({ 40, 48, 40, 68 }, 2); for i = 0, 2 do d.line({ 36, 51 + i * 6, 44, 51 + i * 6 }, 2) end end },
  { 'bag', 'Bag', 'Bag', { 'a ripped seam', 'a broken strap', 'a stuck zip', 'a torn lining', 'a loose buckle' }, { 'strong thread', 'a strap', 'a zip', 'a buckle', 'a patch' },
    { 'sewed it by hand', 'sewed it by machine', 'new strap', 'new zip', 'took it to a repairer' }, function(d)
      d.line({ 24, 32, 26, 14, 34, 6, 46, 6, 54, 14, 56, 32 }, 4); d.white({ 12, 30, 68, 30, 74, 74, 6, 74 }, 3); d.white({ 11, 30, 69, 30, 66, 50, 40, 56, 14, 50 }, 3); d.box(35, 48, 10, 14, 2, 2); d.dot(40, 57, 2) end },
  { 'dish', 'Dish', 'Cup', { 'chipped', 'cracked', 'the handle came off', 'in pieces' }, { 'food-safe glue', 'fine sandpaper', 'tape to hold it' },
    { 'glued it', 'smoothed the chip', 'keep it for show only', 'made it a plant pot' }, function(d)
      d.line({ 60, 30, 74, 30, 74, 48, 57, 54 }, 5); d.white({ 12, 20, 62, 20, 58, 56, 48, 66, 26, 66, 16, 56 }, 3); d.line({ 40, 20, 34, 30, 42, 38, 35, 48 }, 2); d.white({ 6, 68, 68, 68, 58, 76, 16, 76 }, 3); d.line({ 15, 27, 34, 27 }, 1); d.line({ 40, 27, 60, 27 }, 1) end },
  { 'book', 'Book', 'Book', { 'a loose page', 'a torn page', 'a broken spine', 'a loose cover' }, { 'bookbinding glue', 'repair tissue', 'book tape', 'linen thread' },
    { 'glued the spine', 'mended the page', 'sewed the pages', 'new cover' }, function(d)
      d.white({ 40, 20, 24, 13, 4, 16, 4, 64, 24, 61, 40, 68, 56, 61, 76, 64, 76, 16, 56, 13 }, 3); d.line({ 40, 20, 40, 68 }, 3); for i = 0, 3 do d.line({ 11, 26 + i * 9, 24, 24 + i * 9, 34, 28 + i * 9 }, 2) end; d.line({ 46, 28, 56, 24, 69, 26 }, 2); d.line({ 46, 37, 56, 33, 69, 35 }, 2); d.white({ 54, 44, 70, 40, 74, 58, 59, 62 }, 2) end },
  { 'other', 'Something else', 'Thing', { 'broken', 'loose', 'stuck', 'leaking', 'a missing piece' }, { 'glue', 'screws', 'tape', 'string', 'a spare part' },
    { 'glued it', 'tightened it', 'cleaned it', 'new part', 'took it to a repairer' }, function(d)
      d.disc(40, 40, 33, 3); d.ring(40, 40, 25, 2); for _, q in ipairs({ { 32, 32 }, { 48, 32 }, { 32, 48 }, { 48, 48 } }) do d.disc(q[1], q[2], 4, 3) end; d.line({ 32, 32, 48, 48 }, 2); d.line({ 48, 32, 32, 48 }, 2) end },
}
local KIND = {}
for _, k in ipairs(KINDS) do KIND[k[1]] = k end
local PLACES = { 'in the basket', 'on the shelf', 'in the cupboard', 'by the door', 'in the workshop', 'under the bed' }
local PLUG = {}
for w in ('lamp kettle toaster plug cable cord fan heater iron radio charger blender mixer oven fridge freezer washer dryer hairdryer vacuum hoover television tv monitor computer laptop printer microwave drill extension socket switch'):gmatch('%a+') do PLUG[w] = true end

------------------------------------------------------------------ keeping

local function list(s) local o = {}; for l in (s or ''):gmatch('[^\n]+') do o[#o + 1] = l end return o end
local function save()
  local r = {}
  for i, t in ipairs(items) do
    local p = {}
    for k, q in ipairs(t.parts) do p[k] = (q.have and '+' or '-') .. q.name end
    r[i] = { t.id, t.kind, t.name, table.concat(t.wrong, '\n'), table.concat(p, '\n'), t.place, t.day, t.mended or '', table.concat(t.how, '\n'), t.sketch and 1 or 0 }
  end
  U.save('items.txt', r)
end
local function load()
  items = {}
  for _, f in ipairs(U.rows('items.txt')) do
    local p = {}
    for _, q in ipairs(list(f[5])) do p[#p + 1] = { have = q:sub(1, 1) == '+', name = q:sub(2) } end
    items[#items + 1] = { id = tonumber(f[1]) or 0, kind = KIND[f[2]] and f[2] or 'other', name = f[3] or '', wrong = list(f[4]), parts = p, place = f[6] or '', day = tonumber(f[7]) or 0, mended = tonumber(f[8]), how = list(f[9]), sketch = f[10] == '1' }
  end
end
local function strokes(t)
  if not shown[t.id] then
    if shown_n > 12 then shown, shown_n = {}, 0 end
    shown[t.id] = U.text_strokes(kit.read('s' .. t.id .. '.txt')); shown_n = shown_n + 1
  end
  return shown[t.id]
end
local function picture(g, t, x, y, size)
  if t.sketch then U.draw_strokes(g, strokes(t), x, y, size / PW) else KIND[t.kind][7](U.pen(g, x, y, size / 80)) end
end
local function waiting() local o = {}; for _, t in ipairs(items) do if not t.mended then o[#o + 1] = t end end return o end
local function mended() local o = {}; for _, t in ipairs(items) do if t.mended then o[#o + 1] = t end end; table.sort(o, function(a, b) if a.mended ~= b.mended then return a.mended > b.mended end return a.id > b.id end); return o end
local function add(kind, name)
  local id = 0
  for _, t in ipairs(items) do id = math.max(id, t.id) end
  local t = { id = id + 1, kind = kind, name = name, wrong = {}, parts = {}, place = '', day = U.today(), how = {} }
  table.insert(items, 1, t)
  return t
end
-- the same thing: the same words in its name, whatever their order (my, the, old ... do not count)
local SKIP = { my = 1, the = 1, a = 1, an = 1, old = 1, of = 1, ['s'] = 1, his = 1, her = 1, our = 1 }
local function words(s) local o, n = {}, 0; for v in s:lower():gmatch('[%w\128-\255]+') do if not SKIP[v] then local w = #v > 3 and not v:match('ss$') and v:gsub('s$', '') or v; if not o[w] then o[w] = true; n = n + 1 end end end return o, n end
local function same(a, b)
  if a.kind ~= b.kind then return false end
  local x, nx = words(a.name); local y, ny = words(b.name)
  if nx == 0 or ny == 0 then return a.name:lower() == b.name:lower() end
  if nx > ny then x, y = y, x end
  for w in pairs(x) do if not y[w] then return false end end
  return true
end
local function before(t) local o = {}; for _, m in ipairs(mended()) do if m ~= t and same(m, t) then o[#o + 1] = m end end return o end
local function electric(t) if t.kind == 'lamp' then return true end; for w in t.name:lower():gmatch('%a+') do if PLUG[w] then return true end end return false end
local function ready(t) if #t.parts == 0 then return false end; for _, p in ipairs(t.parts) do if not p.have then return false end end return true end
local function cap(s) return (s:gsub('^%l', string.upper)) end

------------------------------------------------------------------ the basket

local SPOT = { { 118, 92 }, { 294, 90 }, { 206, 74 }, { 92, 136 }, { 172, 138 }, { 246, 134 }, { 322, 140 } }
local function basket(g, y0, some)
  g:polyline({ 78, y0 + 214, 88, y0 + 120, 130, y0 + 54, 190, y0 + 22, 240, y0 + 14, 290, y0 + 22, 350, y0 + 54, 392, y0 + 120, 402, y0 + 214 }, { line_width = 10 })
  g:polyline({ 78, y0 + 214, 88, y0 + 120, 130, y0 + 54, 190, y0 + 22, 240, y0 + 14, 290, y0 + 22, 350, y0 + 54, 392, y0 + 120, 402, y0 + 214 }, { line_width = 5, color = 0 })
  for i = math.min(#some, #SPOT), 1, -1 do local s = SPOT[#some < 4 and i + 3 - (#some == 1 and -1 or 0) or i]; picture(g, some[i], s[1] - 4, y0 + s[2] - 16, 88) end
  g:polygon({ 62, y0 + 214, 418, y0 + 214, 386, y0 + 306, 94, y0 + 306 }, { fill = true, color = 0 })
  for r = 0, 3 do
    local y = y0 + 230 + r * 19
    local l, w = 66 + r * 7, 348 - r * 14
    for c = 0, 11 do
      local x, x2 = l + w * c // 12, l + w * (c + 1) // 12
      for k = 0, 2 do
        if (r + c) % 2 == 0 then g:line(x + 2, y + 3 + k * 6, x2 - 2, y + 3 + k * 6, { line_width = 2 }) else local q = x + 5 + k * ((x2 - x - 8) // 2); g:line(q, y + 1, q, y + 16, { line_width = 2 }) end
      end
    end
  end
  g:polyline({ 64, y0 + 228, 94, y0 + 308, 386, y0 + 308, 416, y0 + 228 }, { line_width = 4 })
  g:rect(54, y0 + 210, 372, 18, { fill = true, color = 0, radius = 8 }); g:rect(54, y0 + 210, 372, 18, { line_width = 3, radius = 8 })
  for i = 0, 16 do g:line(66 + i * 21, y0 + 225, 76 + i * 21, y0 + 213, { line_width = 2 }) end
end
local function needle(g, x, y)                        -- a needle, its thread and a reel: the empty basket's picture
  local d = U.pen(g, x, y, 1)
  d.box(0, 0, 54, 10, 3, 3); d.box(0, 58, 54, 10, 3, 3); d.box(6, 10, 42, 48, 3); for i = 0, 6 do d.line({ 7, 17 + i * 6, 47, 14 + i * 6 }, 2) end
  d.line({ 48, 50, 70, 60, 92, 44, 112, 22, 128, 24, 126, 40, 112, 42 }, 2); d.white({ 108, 46, 116, 38, 170, 78 }, 2); d.dot(114, 43, 2)
end

------------------------------------------------------------------ screens

local S = {}
local function open(t) sel = t; U.go('item') end
function S.home(gg)
  local w = waiting()
  local n = #w
  U.head(gg, 'Mending Basket', n == 0 and (#items > 0 and 'The basket is empty. Everything is mended.' or 'For the things worth keeping') or U.n(n, 'thing') .. ' waiting')
  basket(gg, n == 0 and 90 or 40, w)
  if n == 0 then
    needle(gg, 156, 190)
    U.para(gg, 44, 440, W - 88, #items == 0 and 'The jumper with the hole. The chair that wobbles. Put them in, and note what they need, so that one quiet evening you can just begin.' or 'Nothing is waiting. Sit back with a cup of something warm, in your mended jumper.', 'medium')
    U.btn(gg, 60, 610, W - 120, 70, #items == 0 and 'Put the first thing in' or 'Put something in', function() U.go('kind') end, { on = true })
  end
  local a, b = U.pager(gg, 'home', n, 4, n > 0 and 680 or nil)
  for i = a, b do
    local t, y = w[i], 362 + (i - a) * 78
    gg:rect(12, y, W - 24, 72, { line_width = 1, radius = 10 })
    picture(gg, t, 22, y + 6, 60)
    U.text(gg, 98, y + 11, U.fit(t.name, W - 216, 'medium'), 'medium')
    U.text(gg, 98, y + 40, U.fit(cap(#t.wrong > 0 and table.concat(t.wrong, ', ') or 'tap to say what is wrong'), W - 220))
    if ready(t) then U.right(gg, W - 26, y + 25, 'Ready') ; gg:polyline({ W - 106, y + 36, W - 100, y + 42, W - 88, y + 27 }, { line_width = 3 }) elseif #t.parts > 0 then U.right(gg, W - 26, y + 25, 'Needs ' .. #t.parts) end
    U.hit(12, y, W - 24, 72, function() open(t) end)
  end
  U.bar(gg, { { '+ Mend', function() U.go('kind') end, { on = n > 0 } }, { 'To buy', function() U.page.buy = 1; U.go('buy') end }, { 'Mended', function() U.page.done = 1; U.go('done') end } })
end
function S.kind(gg)
  U.head(gg, 'What is it?', 'Tap the nearest one')
  for i, k in ipairs(KINDS) do
    local x, y = 12 + (i - 1) % 3 * 154, 84 + (i - 1) // 3 * 208
    gg:rect(x, y, 148, 196, { line_width = 2, radius = 12 }); k[7](U.pen(gg, x + 22, y + 24, 1.3)); U.center(gg, x, 148, y + 154, k[2])
    U.hit(x, y, 148, 196, function()
      U.ask('Which one? Like: blue jumper', '', function(s) local t = add(k[1], s ~= '' and s or k[3]); save(); U.back(); open(t) end, 60)
    end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
local function row(gg, y, h, label, value, hint, fn)
  gg:rect(12, y, W - 24, h, { line_width = 1, radius = 10 }); U.text(gg, 24, y + 8, label)
  U.para(gg, 24, y + 33, W - 80, value ~= '' and cap(value) or hint, value ~= '' and 'medium' or 'small', (h - 34) // 29)
  gg:polyline({ W - 34, y + h // 2 - 8, W - 27, y + h // 2, W - 34, y + h // 2 + 8 }, { line_width = 2 })
  U.hit(12, y, W - 24, h, fn)
end
local function choose(f) return function() field = f; U.page.opt = 1; U.go('choose') end end
local function sketch()
  pad = U.pad({ x = 20, y = 84, w = PW, h = PH, pen = 4, strokes = sel.sketch and strokes(sel) or {} })
  pad.changed = function() shown[sel.id] = pad.strokes; sel.sketch = #pad.strokes > 0; kit.write('s' .. sel.id .. '.txt', U.strokes_text(pad.strokes)); save() end
  U.go('sketch')
end
local function again(t)
  local n = add(t.kind, t.name)
  n.place, n.sketch = t.place, t.sketch
  if t.sketch then kit.write('s' .. n.id .. '.txt', kit.read('s' .. t.id .. '.txt') or '') end
  save(); U.home(); open(n)
end
local function drop(t) U.remove('s' .. t.id .. '.txt'); shown[t.id] = nil; for i, q in ipairs(items) do if q == t then table.remove(items, i) break end end; save(); U.home() end
function S.item(gg)
  local t = sel
  gg:rect(12, 12, 150, 150, { line_width = 3, radius = 8 }); picture(gg, t, 22, 22, 130); U.hit(12, 12, 150, 150, sketch)
  local ty = U.para(gg, 178, 14, W - 190, t.name, 'large', 2)
  U.text(gg, 178, ty + 6, t.mended and 'Mended ' .. U.date(t.mended, true) or 'In the basket since ' .. U.date(t.day))
  U.btn(gg, 178, 114, 140, 48, t.sketch and 'Sketch' or 'Sketch it', sketch, { font = 'small' }); U.btn(gg, 326, 114, 142, 48, 'Rename', function() U.ask('What is it?', t.name, function(s) if s ~= '' then t.name = s; save() end end, 60) end, { font = 'small' })
  local y = 176
  if electric(t) then U.center(gg, 0, W, y, 'Unplug it first. Leave mains wiring to somebody'); U.center(gg, 0, W, y + 23, 'qualified.'); y = y + 54 end
  if t.mended then
    row(gg, y, 96, 'What was wrong', table.concat(t.wrong, ', '), 'Not written down', choose('wrong')); y = y + 106
    row(gg, y, 154, 'How it was mended', table.concat(t.how, ', '), 'Tap to write it down for next time', choose('how')); y = y + 164
    local p = {}; for _, q in ipairs(t.parts) do p[#p + 1] = q.name end
    if #p > 0 then U.para(gg, 24, y, W - 48, 'It took: ' .. table.concat(p, ', '), 'small', 2); y = y + 56 end
    U.btn(gg, 12, 664, W - 24, 60, 'It broke again', function() again(t) end)
    U.bar(gg, { { 'Back', U.back }, { 'Delete', function() U.sure('Delete ' .. t.name .. '?', 'How it was mended goes too. This cannot be undone.', 'Delete', function() drop(t) end) end } })
    return
  end
  local old = before(t)
  if #old > 0 then
    local o = old[1]
    gg:rect(12, y, W - 24, 108, { line_width = 4, radius = 10 })
    U.text(gg, 28, y + 12, 'Last time, ' .. U.date(o.mended, true) .. (#old > 1 and ' (and ' .. #old - 1 .. ' before)' or ''))
    U.para(gg, 28, y + 40, W - 64, #o.how > 0 and cap(table.concat(o.how, ', ')) or 'Mended, but how was not written down', 'medium', 2)
    U.hit(12, y, W - 24, 108, function() open(o) end); y = y + 120
  end
  local room = (728 - y - 16) // 3
  local h = math.min(130, room)
  row(gg, y, h, 'What is wrong', table.concat(t.wrong, ', '), 'Tap to choose', choose('wrong')); y = y + h + 8
  local p = {}; for _, q in ipairs(t.parts) do p[#p + 1] = q.name .. (q.have and ' (have it)' or '') end
  row(gg, y, h, ready(t) and 'What it needs: all here' or 'What it needs', table.concat(p, ', '), 'A part, thread, glue', choose('parts')); y = y + h + 8
  row(gg, y, h, 'Where it is', t.place, 'So that you find it again', choose('place'))
  U.bar(gg, { { 'Back', U.back }, { 'Delete', function() U.sure('Take ' .. t.name .. ' out?', 'It goes without being mended. This cannot be undone.', 'Take it out', function() drop(t) end) end }, { 'Mended', function()
    field = 'how'; U.page.opt = 1; U.go('choose', 'finish') end, { on = true } } })
end
local ASK = { wrong = { 'What is wrong?', 4 }, parts = { 'What does it need?', 5 }, how = { 'How did you mend it?', 6 }, place = { 'Where is it?' } }
function S.choose(gg, finish)
  local t, q = sel, ASK[field]
  U.head(gg, q[1], field == 'place' and t.name or t.name .. '. Tap all that fit.')
  local opts, has, on = {}, {}, {}
  local function put(s) if s ~= '' and not has[s:lower()] then has[s:lower()] = true; opts[#opts + 1] = s end end
  if field == 'parts' then for _, p in ipairs(t.parts) do on[p.name:lower()] = true; put(p.name) end
  elseif field == 'place' then if t.place ~= '' then on[t.place:lower()] = true; put(t.place) end
  else for _, s in ipairs(t[field]) do on[s:lower()] = true; put(s) end end
  if field == 'place' then for _, o in ipairs(items) do put(o.place) end; for _, s in ipairs(PLACES) do put(s) end else for _, s in ipairs(KIND[t.kind][q[2]]) do put(s) end end
  local base = {}                                      -- a steady order: the usual ones keep their place
  if field ~= 'place' then for i, s in ipairs(KIND[t.kind][q[2]]) do base[s:lower()] = i end; table.sort(opts, function(a, b) return (base[a:lower()] or 99) == (base[b:lower()] or 99) and a < b or (base[a:lower()] or 99) < (base[b:lower()] or 99) end) end
  local function toggle(s)
    local l = field == 'parts' and t.parts or t[field]
    if field == 'place' then t.place = on[s:lower()] and '' or s; save(); return end
    for i, v in ipairs(l) do if (v.name or v):lower() == s:lower() then table.remove(l, i); save(); return end end
    l[#l + 1] = field == 'parts' and { name = s, have = false } or s; save()
  end
  local a, b = U.pager(gg, 'opt', #opts, 14, 660)
  for i = a, b do
    local s = opts[i]
    local x, y = 12 + (i - a) % 2 * 232, 88 + (i - a) // 2 * 66
    U.btn(gg, x, y, 224, 56, U.fit(cap(s), 206), function() toggle(s) end, { on = on[s:lower()] })
  end
  if #opts <= 14 then
    local y = 88 + (#opts + 1) // 2 * 66 + 6
    U.btn(gg, 12, y, W - 24, 58, 'In my own words', function() U.ask(q[1], '', function(s) if s ~= '' and not on[s:lower()] then toggle(s) end end, 160) end)
  else U.btn(gg, 12, 556, W - 24, 58, 'In my own words', function() U.ask(q[1], '', function(s) if s ~= '' and not on[s:lower()] then toggle(s) end end, 160) end) end
  if finish then
    if #opts <= 10 then U.para(gg, 24, 600, W - 48, 'When the same thing breaks again, this is shown first.', 'medium', 2) end
    U.bar(gg, { { 'Not yet', U.back }, { 'Mended', function() t.mended = U.today(); for _, p in ipairs(t.parts) do p.have = true end; save(); U.home(); U.go('hooray') end, { on = true } } })
  else U.bar(gg, { { 'Done', U.back, { on = true } } }) end
end
function S.hooray(gg)
  local t = sel
  gg:circle(240, 230, 150, { line_width = 3 }); for i = 0, 35 do local a = i * math.pi / 18; gg:line(240 + math.floor(math.cos(a) * 160), 230 + math.floor(math.sin(a) * 160), 240 + math.floor(math.cos(a + 0.09) * 160), 230 + math.floor(math.sin(a + 0.09) * 160), { line_width = 3 }) end
  picture(gg, t, 150, 140, 180)
  U.center(gg, 0, W, 430, U.fit(t.name, W - 40, 'large'), 'large'); U.center(gg, 0, W, 474, 'Mended, and good for a while longer.', 'medium')
  U.para(gg, 50, 530, W - 100, #t.how > 0 and cap(table.concat(t.how, ', ')) .. '.' or '', 'medium', 4)
  U.bar(gg, { { 'Back to the basket', U.back, { on = true } } })
end
function S.sketch(gg)
  U.text(gg, 20, 14, 'A quick sketch', 'medium'); U.text(gg, 20, 46, 'Mark the spot that needs mending.')
  U.draw_pad(gg, pad)
  for i, b in ipairs({ { 'Fine', 2 }, { 'Pen', 4 }, { 'Brush', 9 }, { 'Eraser', 0 } }) do U.btn(gg, 12 + (i - 1) * 116, 542, 108, 50, b[1], function() pad.pen = b[2] end, { on = pad.pen == b[2], font = 'small' }) end
  U.btn(gg, 12, 604, 224, 54, 'Undo', function() U.pad_undo(pad) end, { off = not pad.before })
  U.btn(gg, 244, 604, 224, 54, 'Clear', function() U.sure('Clear the sketch?', 'The drawing of its kind comes back.', 'Clear', function() pad.before, pad.strokes = pad.strokes, {}; pad.changed() end) end, { off = #pad.strokes == 0 })
  U.bar(gg, { { 'Done', U.back, { on = true } } })
end
-- parts of all the things that wait; the same part is one line
function S.buy(gg)
  local rows, at = {}, {}
  for _, t in ipairs(waiting()) do
    for _, p in ipairs(t.parts) do
      local k = p.name:lower()
      if not at[k] then at[k] = { name = p.name, parts = {}, who = {}, have = true }; rows[#rows + 1] = at[k] end
      local r = at[k]
      r.parts[#r.parts + 1] = p; r.who[#r.who + 1] = t.name; r.have = r.have and p.have
    end
  end
  local left = 0
  for i, r in ipairs(rows) do r.i = i; if not r.have then left = left + 1 end end
  table.sort(rows, function(a, b) if a.have ~= b.have then return b.have end return a.i < b.i end)
  U.head(gg, 'To buy', #rows == 0 and 'Nothing on the list' or left == 0 and 'You have all of it' or U.n(left, 'thing') .. ' to get. Tap when you have it.')
  if #rows == 0 then needle(gg, 150, 200); U.para(gg, 44, 350, W - 88, 'When something in the basket needs thread, glue or a part, it is listed here, so that one trip to the shop is enough.', 'medium') end
  local a, b = U.pager(gg, 'buy', #rows, 8, 680)
  for i = a, b do
    local r, y = rows[i], 84 + (i - a) * 74
    gg:rect(20, y + 14, 32, 32, { line_width = 3, radius = 6 }); if r.have then gg:polyline({ 26, y + 30, 34, y + 38, 48, y + 18 }, { line_width = 5 }) end
    U.text(gg, 70, y + 6, U.fit(cap(r.name), W - 90, 'medium'), 'medium'); U.text(gg, 70, y + 36, U.fit('for ' .. table.concat(r.who, ', '), W - 90))
    gg:line(20, y + 67, W - 20, y + 67)
    U.hit(0, y, W, 72, function() local v = not r.have; for _, p in ipairs(r.parts) do p.have = v end; save() end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.done(gg)
  local m = mended()
  U.head(gg, 'Mended', #m == 0 and 'Nothing yet' or U.n(#m, 'thing') .. ' saved, and how')
  if #m == 0 then basket(gg, 90, {}); U.para(gg, 44, 440, W - 88, 'When you mend something, how you did it is kept here. If it breaks again you will see it first.', 'medium') end
  local a, b = U.pager(gg, 'done', #m, 5, 680)
  for i = a, b do
    local t, y = m[i], 84 + (i - a) * 118
    gg:rect(12, y, W - 24, 108, { line_width = 1, radius = 10 }); picture(gg, t, 24, y + 14, 80)
    U.text(gg, 122, y + 12, U.fit(t.name, W - 250, 'medium'), 'medium'); U.right(gg, W - 26, y + 14, U.date(t.mended))
    U.para(gg, 122, y + 44, W - 150, #t.how > 0 and cap(table.concat(t.how, ', ')) or 'Tap to write down how', 'small', 2)
    U.hit(12, y, W - 24, 108, function() open(t) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
U.run(S, { load = load, pointer = function(ev) return U.cur == 'sketch' and pad ~= nil and U.pad_input(pad, ev) end })
if rawget(_G, '__TEST') then __TEST.api.items = function() return items end end
