-- Comic Maker (MIT): comics of four panels and folded zines of eight pages, drawn with a finger, with
-- speech bubbles and stamps; saved as a page that prints. works.txt lists them; a panel is w<id>p<n>.txt.
local U = require('ui')
local W, H = kit.W, kit.H
local works = {}                      -- { id, kind = 'comic' | 'zine', name, day }
local work, panels, p, pad = nil, {}, 1, nil
local tool, stamp, moving = 'pen', 'star', nil
local SIZE = { comic = { 440, 440 }, zine = { 396, 612 } }

local function save_list()
  local r = {}
  for i, w in ipairs(works) do r[i] = { w.id, w.kind, w.name, w.day } end
  U.save('works.txt', r)
end
local function file(w, n) return 'w' .. w.id .. 'p' .. n .. '.txt' end
local function count(w) return w.kind == 'zine' and 8 or 4 end
-- a panel: strokes and things = { { 'say' | 'think' | 'shout' | 'box', x, y, text } | { stamp, x, y } }
local function load_panel(w, n)
  local q = { strokes = {}, things = {} }
  for _, f in ipairs(U.rows(file(w, n))) do
    if f[1] == 'S' then q.strokes = U.text_strokes(f[2])
    elseif f[1] == 'T' then q.things[#q.things + 1] = { f[2], tonumber(f[3]) or 0, tonumber(f[4]) or 0, f[5] ~= '' and f[5] or nil } end
  end
  return q
end
local function save_panel(n)
  local q = panels[n]
  local r = { { 'S', U.strokes_text(q.strokes) } }
  for _, t in ipairs(q.things) do r[#r + 1] = { 'T', t[1], t[2], t[3], t[4] or '' } end
  U.save(file(work, n), r)
end
local function open_work(w) work, panels = w, {}; for n = 1, count(w) do panels[n] = load_panel(w, n) end end

------------------------------------------------------------------ stamps, 80 x 80, and bubbles

local function star_pts(cx, cy, r1, r2, n) local o = {}; for i = 0, n * 2 - 1 do local t, r = i * math.pi / n, i % 2 == 0 and r1 or r2; o[#o + 1] = cx + math.sin(t) * r; o[#o + 1] = cy - math.cos(t) * r end return o end
local STAMPS = {
  { 'happy', function(d) d.disc(40, 40, 32, 3); d.dot(29, 32, 4); d.dot(51, 32, 4); d.line({ 24, 47, 31, 56, 40, 59, 49, 56, 56, 47 }, 3) end },
  { 'sad', function(d) d.disc(40, 40, 32, 3); d.dot(29, 34, 4); d.dot(51, 34, 4); d.line({ 26, 59, 33, 52, 40, 50, 47, 52, 54, 59 }, 3); d.line({ 22, 26, 33, 22 }, 3); d.line({ 58, 26, 47, 22 }, 3) end },
  { 'angry', function(d) d.disc(40, 40, 32, 3); d.dot(29, 36, 4); d.dot(51, 36, 4); d.line({ 20, 24, 35, 31 }, 4); d.line({ 60, 24, 45, 31 }, 4); d.line({ 27, 56, 53, 56 }, 4) end },
  { 'shocked', function(d) d.disc(40, 40, 32, 3); d.disc(28, 33, 7, 2); d.disc(52, 33, 7, 2); d.dot(28, 33, 2); d.dot(52, 33, 2); d.disc(40, 56, 7, 3) end },
  { 'star', function(d) d.white(star_pts(40, 42, 36, 15, 5), 3) end },
  { 'heart', function(d) d.poly({ 40, 70, 10, 38, 10, 22, 22, 12, 34, 16, 40, 26, 46, 16, 58, 12, 70, 22, 70, 38 }) end },
  { 'burst', function(d) d.white(star_pts(40, 40, 39, 22, 11), 3) end },
  { 'bolt', function(d) d.poly({ 46, 4, 14, 44, 36, 44, 26, 76, 64, 32, 42, 32 }) end },
  { 'sun', function(d) d.disc(40, 40, 17, 3); for i = 0, 9 do local t = i * math.pi / 5; d.line({ 40 + math.cos(t) * 23, 40 + math.sin(t) * 23, 40 + math.cos(t) * 35, 40 + math.sin(t) * 35 }, 3) end end },
  { 'moon', function(d) d.poly({ 48, 6, 28, 12, 16, 28, 16, 50, 28, 67, 50, 73, 64, 66, 46, 58, 37, 42, 38, 22 }) end },
  { 'cloud', function(d) d.disc(22, 48, 15, 3); d.disc(58, 48, 15, 3); d.disc(40, 35, 20, 3); d.hollow(40, 47, 16); d.line({ 20, 63, 60, 63 }, 3) end },
  { 'rain', function(d) for _, q in ipairs({ { 14, 6 }, { 38, 14 }, { 62, 4 }, { 24, 38 }, { 50, 44 }, { 72, 34 } }) do d.line({ q[1] + 6, q[2], q[1], q[2] + 24 }, 3) end end },
  { 'speed', function(d) for i = 0, 5 do d.line({ 4 + (i % 2) * 14, 10 + i * 12, 76, 10 + i * 12 }, i % 2 + 2) end end },
  { 'cat', function(d) d.white({ 14, 32, 14, 6, 30, 18, 50, 18, 66, 6, 66, 32, 70, 48, 58, 68, 22, 68, 10, 48 }, 3); d.dot(29, 40, 4); d.dot(51, 40, 4); d.poly({ 36, 49, 44, 49, 40, 54 }); d.line({ 6, 46, 22, 49 }, 2); d.line({ 74, 46, 58, 49 }, 2); d.line({ 33, 60, 40, 56, 47, 60 }, 2) end },
  { 'tree', function(d) d.fill(35, 52, 10, 24); d.disc(26, 42, 17, 3); d.disc(54, 42, 17, 3); d.disc(40, 24, 20, 3); d.hollow(40, 42, 17) end },
  { 'house', function(d) d.box(16, 36, 48, 38, 3); d.white({ 8, 38, 40, 8, 72, 38 }, 3); d.fill(33, 52, 14, 22); d.box(22, 44, 9, 9, 2) end },
}
local STAMP = {}
for _, s in ipairs(STAMPS) do STAMP[s[1]] = s[2] end
local WORDS = { say = 'Speech', think = 'Thought', shout = 'Shout', box = 'Caption' }

local function bubble_box(t)
  local rows = kit.wrap(t[4] or '', 'medium', 190)
  local w = 40
  for _, l in ipairs(rows) do w = math.max(w, kit.width(kit.font('medium'), l)) end
  return rows, w + 28, #rows * 26 + 20
end
local function bubble(g, t, ox, oy, s, full)
  local rows, w, h = bubble_box(t)
  local x, y = ox + math.floor(t[2] * s), oy + math.floor(t[3] * s)
  local sw, sh = math.floor(w * s), math.floor(h * s)
  local lw = s < 0.6 and 1 or 2
  local function n(v) return math.floor(v * s) end
  if t[1] == 'shout' then
    local pts, k = {}, 9
    local function edge(x1, y1, x2, y2, m) for i = 0, m - 1 do local a, b = i / m, (i + 0.5) / m; local nx, ny = (y2 - y1), -(x2 - x1); local l = math.sqrt(nx * nx + ny * ny); pts[#pts + 1] = math.floor(x1 + (x2 - x1) * a); pts[#pts + 1] = math.floor(y1 + (y2 - y1) * a); pts[#pts + 1] = math.floor(x1 + (x2 - x1) * b + nx / l * n(k)); pts[#pts + 1] = math.floor(y1 + (y2 - y1) * b + ny / l * n(k)) end end
    edge(x, y, x + sw, y, 6); edge(x + sw, y, x + sw, y + sh, 3); edge(x + sw, y + sh, x, y + sh, 6); edge(x, y + sh, x, y, 3)
    g:polygon(pts, { fill = true, color = 0 }); pts[#pts + 1] = pts[1]; pts[#pts + 1] = pts[2]; g:polyline(pts, { line_width = lw })
  else
    local r = t[1] == 'box' and 0 or n(14)
    g:rect(x, y, sw, sh, { fill = true, color = 0, radius = r }); g:rect(x, y, sw, sh, { line_width = lw, radius = math.max(1, r) })
    if t[1] == 'say' then
      g:polygon({ x + n(20), y + sh - lw - 1, x + n(40), y + sh - lw - 1, x + n(16), y + sh + n(20) }, { fill = true, color = 0 })
      g:line(x + n(20), y + sh - 1, x + n(16), y + sh + n(20), { line_width = lw }); g:line(x + n(40), y + sh - 1, x + n(16), y + sh + n(20), { line_width = lw })
    elseif t[1] == 'think' then
      g:circle(x + n(26), y + sh + n(9), math.max(1, n(6)), { line_width = lw }); g:circle(x + n(16), y + sh + n(22), math.max(1, n(4)), { line_width = lw })
    end
  end
  for i, l in ipairs(rows) do
    if full then g:text(x + 14, y + 8 + (i - 1) * 26, l, { font = kit.font('medium') })
    else g:line(x + n(14), y + n(20 + (i - 1) * 26), x + n(14) + math.max(2, math.floor(kit.width(kit.font('medium'), l) * s)), y + n(20 + (i - 1) * 26), { line_width = 1 }) end
  end
end
local function draw_panel(g, q, x, y, s, full)
  U.draw_strokes(g, q.strokes, x, y, s)
  for _, t in ipairs(q.things) do
    if STAMP[t[1]] then STAMP[t[1]](U.pen(g, x + math.floor(t[2] * s), y + math.floor(t[3] * s), s)) elseif WORDS[t[1]] then bubble(g, t, x, y, s, full) end
  end
end

------------------------------------------------------------------ the page to print

local function cell(g, n, x, y, s, turned, title)
  local k = SIZE[work.kind]
  local w, h = k[1] * s, k[2] * s
  g:raw(('<g transform="translate(%.2f %.2f)%s scale(%.4f)">'):format(turned and x + w or x, turned and y + h or y, turned and ' rotate(180)' or '', s))
  draw_panel(g, panels[n], 0, 0, 1, true)
  if title then g:text(k[1] // 2 - kit.width(kit.font('small'), title) // 2, k[2] - 24, title, { font = kit.font('small') }) end
  g:raw('</g>')
end
local function export()
  local g, html = U.svg(), nil
  if work.kind == 'comic' then
    g:text(40, 26, work.name, { font = kit.font('large') })
    for n = 1, 4 do
      local x, y = 40 + ((n - 1) % 2) * 460, 80 + ((n - 1) // 2) * 460
      cell(g, n, x, y, 1); g:rect(x, y, 440, 440, { line_width = 4 })
    end
    html = U.page_html(work.name, g:done(), 980, 1020)
  else
    -- one sheet of paper, landscape: 7 6 5 4 upside down above 8 1 2 3; cut the middle line, fold, push
    local s = 275 / 396
    for i, n in ipairs({ 7, 6, 5, 4 }) do cell(g, n, (i - 1) * 275, 0, s, true) end
    for i, n in ipairs({ 8, 1, 2, 3 }) do cell(g, n, (i - 1) * 275, 425, s) end
    local fold = '<path d="M275 0V850M550 0V850M825 0V850M0 425H275M825 425H1100" stroke="#bbb" stroke-dasharray="3 7" fill="none"/><path d="M275 425H825" stroke="#000" stroke-width="1.5" stroke-dasharray="12 6" fill="none"/>'
    html = U.page_html(work.name, g:done() .. fold, 1100, 850, 'landscape')
    html = html:gsub('<svg id="s"', '<p class="no">Print on one sheet, landscape, one side, no margins if you can. Fold it into eight. Cut along the thick dashed line in the middle. Fold the long way, push the ends together and wrap the pages round.</p>%0', 1)
  end
  U.export('comicmaker', U.safe(work.name) .. '.html', html)
end

------------------------------------------------------------------ screens

local S = {}
function S.home(gg)
  U.head(gg, 'Comic Maker', #works == 0 and 'Draw a comic, or a little book to fold' or U.n(#works, 'thing') .. ' made')
  if #works == 0 then U.mid(gg, function(gg)
    for i, k in ipairs({ { 'happy', 'Hello!' }, { 'cat', 'No.' }, { 'shocked', 'Oh.' }, { 'cat', 'Dinner?' } }) do
      local x, y = 52 + ((i - 1) % 2) * 192, 100 + ((i - 1) // 2) * 192
      gg:rect(x, y, 184, 184, { line_width = 4, radius = 1 })
      STAMP[k[1]](U.pen(gg, x + (i % 2 == 1 and 18 or 68), y + 72, 1.2))
      local tw = kit.width(kit.font('medium'), k[2]) + 26
      local bx = i % 2 == 1 and x + 170 - tw or x + 14
      gg:rect(bx, y + 14, tw, 40, { line_width = 3, radius = 18 }); U.text(gg, bx + 13, y + 22, k[2], 'medium')
      local tx = i % 2 == 1 and bx + 22 or bx + tw - 22
      gg:polygon({ tx - 7, y + 52, tx + 7, y + 52, tx + (i % 2 == 1 and -8 or 8), y + 68 }, { fill = true })
    end
    U.para(gg, 40, 508, W - 80, 'Draw with your finger. Add speech bubbles and stamps. Then print it from a computer, or share it as a picture.', 'medium')
  end) end
  local a, b = U.pager(gg, 'home', #works, 5, 660)
  for i = a, b do
    local w, y = works[i], 78 + (i - a) * 114
    gg:rect(12, y, W - 24, 104, { line_width = 2, radius = 10 })
    local k = SIZE[w.kind]
    local s = 84 / k[2]
    gg:rect(22, y + 10, math.floor(k[1] * s), 84, { line_width = 1, radius = 1 })
    w.first = w.first or load_panel(w, 1)
    draw_panel(gg, w.first, 22, y + 10, s)
    U.text(gg, 124, y + 22, U.fit(w.name, W - 150, 'medium'), 'medium')
    U.text(gg, 124, y + 54, (w.kind == 'zine' and 'Zine, 8 pages' or 'Comic, 4 panels') .. (w.day and (', ' .. U.date(w.day)) or ''))
    U.hit(12, y, W - 24, 104, function() open_work(w); U.go('work') end)
  end
  local function new(kind)
    U.ask(kind == 'zine' and 'Name your zine' or 'Name your comic', '', function(s)
      local id = 0
      for _, w in ipairs(works) do id = math.max(id, w.id) end
      local w = { id = id + 1, kind = kind, name = s ~= '' and s or 'Untitled', day = U.today() }
      table.insert(works, 1, w); save_list(); open_work(w); U.go('work')
    end, 40)
  end
  U.bar(gg, { { '+ Comic', function() new('comic') end, { on = true } }, { '+ Zine', function() new('zine') end, { on = true } } })
end

function S.work(gg)
  U.head(gg, work.name, work.kind == 'zine' and 'Tap a page to draw it' or 'Tap a panel to draw it')
  local k, zine = SIZE[work.kind], work.kind == 'zine'
  for n = 1, count(work) do
    local s = zine and 108 / k[1] or 222 / k[1]
    local w, h = math.floor(k[1] * s), math.floor(k[2] * s)
    local x, y = 12, 84
    if zine then x, y = 12 + ((n - 1) % 4) * 116, 100 + ((n - 1) // 4) * 230 else x, y = 12 + ((n - 1) % 2) * 234, 100 + ((n - 1) // 2) * 256 end
    gg:rect(x, y, w, h, { line_width = 3, radius = 1 })
    local q = panels[n]
    if #q.strokes == 0 and #q.things == 0 then U.center(gg, x, w, y + h // 2 - 14, '+', 'large') else draw_panel(gg, q, x, y, s) end
    if zine then U.center(gg, x, w, y + h + 6, n == 1 and 'Cover' or n == 8 and 'Back' or tostring(n)) end
    U.hit(x, y, w, h + 20, function() p, tool, moving = n, 'pen', nil; U.go('draw') end)
  end
  U.btn(gg, 12, 664, W - 24, 56, 'Print or share', export)
  U.bar(gg, { { 'Back', U.back }, { 'Read', function() U.page.read = 1; U.go('read') end }, { 'More', function()
    U.menu(work.name, { { 'Rename', function() U.ask('New name', work.name, function(s) if s ~= '' then work.name = s; save_list() end end, 40) end },
      { 'Delete', function() U.sure('Delete ' .. work.name .. '?', 'Its drawings go too. This cannot be undone.', 'Delete', function()
        for n = 1, count(work) do U.remove(file(work, n)) end
        for i, w in ipairs(works) do if w == work then table.remove(works, i) break end end
        save_list(); U.home() end) end } }) end } })
end

function S.read(gg)
  local n = count(work)
  U.pager(gg, 'read', n, 1)
  local i, k = U.page.read, SIZE[work.kind]
  local x, y = (W - k[1]) // 2, work.kind == 'zine' and 60 or 150
  gg:rect(x, y, k[1], k[2], { line_width = 3, radius = 1 })
  draw_panel(gg, panels[i], x, y, 1, true)
  U.center(gg, 0, W, y + k[2] + 14, i .. ' of ' .. n)
  U.hit(0, 0, W // 2, U.BAR_Y - 6, function() U.page.read = math.max(1, i - 1) end)
  U.hit(W // 2, 0, W // 2, U.BAR_Y - 6, function() U.page.read = math.min(n, i + 1) end)
  U.bar(gg, { { 'Back', U.back } })
end

local PENS = { { 'Fine', 2 }, { 'Pen', 4 }, { 'Brush', 9 }, { 'Eraser', 0 } }
local function setup()
  local k = SIZE[work.kind]
  local q = panels[p]
  pad = U.pad({ x = (W - k[1]) // 2, y = 12, w = k[1], h = k[2], strokes = q.strokes, pen = pad and pad.pen or 4 })
  pad.changed = function() q.strokes = pad.strokes; save_panel(p) end
end
local function thing_at(x, y)
  local q = panels[p]
  for i = #q.things, 1, -1 do
    local t = q.things[i]
    local w, h = 80, 80
    if t[4] then local _; _, w, h = bubble_box(t) end
    if x >= t[2] and x < t[2] + w and y >= t[3] and y < t[3] + h then return i, t end
  end
end
local function place(x, y)
  local q = panels[p]
  if moving then moving[2], moving[3] = math.max(0, math.min(pad.w - 60, x - 40)), math.max(0, math.min(pad.h - 50, y - 20)); moving = nil; save_panel(p); return end
  local i, t = thing_at(x, y)
  if t then
    local m = { { 'Move', function() moving = t end } }
    if t[4] then m[#m + 1] = { 'Change the words', function() U.ask('Words', t[4], function(s) if s ~= '' then t[4] = s; save_panel(p) end end, 160) end } end
    m[#m + 1] = { 'Take away', function() table.remove(q.things, i); save_panel(p) end }
    U.menu(t[4] and U.fit(t[4], 300) or 'Stamp', m)
    return
  end
  if tool == 'stamp' then
    q.things[#q.things + 1] = { stamp, math.max(0, math.min(pad.w - 80, x - 40)), math.max(0, math.min(pad.h - 80, y - 40)) }; save_panel(p)
  else
    local kind = tool
    U.ask(WORDS[kind], '', function(s)
      if s == '' then return end
      local b = { kind, x, y, s }
      local _, w, h = bubble_box(b)
      b[2], b[3] = math.max(4, math.min(pad.w - w - 6, x - w // 2)), math.max(4, math.min(pad.h - h - 28, y - h // 2))
      q.things[#q.things + 1] = b; save_panel(p)
    end, 160)
  end
end
function S.draw(gg)
  if not pad or pad.strokes ~= panels[p].strokes then setup() end
  local q = panels[p]
  U.draw_pad(gg, { x = pad.x, y = pad.y, w = pad.w, h = pad.h, strokes = {} })
  draw_panel(gg, q, pad.x, pad.y, 1, true)
  if type(pad.live) == 'table' then U.draw_strokes(gg, { pad.live }, pad.x, pad.y) end
  local y = pad.y + pad.h + 12
  if work.kind == 'comic' then
    U.center(gg, 0, W, y, moving and 'Tap where it should go' or tool == 'pen' and ('Panel ' .. p .. ' of 4') or tool == 'stamp' and 'Tap the panel to stamp, or tap a stamp to move it' or 'Tap the panel where the words go')
    y = y + 28
    for i, b in ipairs(PENS) do U.btn(gg, 12 + (i - 1) * 116, y, 108, 48, b[1], function() tool, pad.pen, moving = 'pen', b[2], nil end, { on = tool == 'pen' and pad.pen == b[2], font = 'small' }) end
    y = y + 56
    for i, b in ipairs({ 'say', 'think', 'shout', 'box' }) do U.btn(gg, 12 + (i - 1) * 116, y, 108, 48, WORDS[b], function() tool, moving = b, nil end, { on = tool == b, font = 'small' }) end
    y = y + 56
    U.btn(gg, 12, y, 224, 48, 'Stamp: ' .. stamp, function() U.go('stamps') end, { on = tool == 'stamp', font = 'small' })
    U.btn(gg, 244, y, 108, 48, 'Undo', function() U.pad_undo(pad) end, { font = 'small', off = not pad.before })
    U.btn(gg, 360, y, 108, 48, 'Clear', function() U.sure('Clear this panel?', nil, 'Clear', function() panels[p] = { strokes = {}, things = {} }; save_panel(p); pad = nil end) end, { font = 'small' })
    U.bar(gg, { { 'Done', U.back }, { '<', function() p = math.max(1, p - 1) end, { off = p == 1 } }, { '>', function() p = math.min(4, p + 1) end, { off = p == 4 } } })
  else
    y = y - 2
    local pens = { 'Fine', 'Pen', 'Brush', 'Erase' }
    for i, b in ipairs(PENS) do U.btn(gg, 6 + (i - 1) * 78, y, 74, 44, pens[i], function() tool, pad.pen, moving = 'pen', b[2], nil end, { on = tool == 'pen' and pad.pen == b[2], font = 'small' }) end
    U.btn(gg, 318, y, 78, 44, 'Words', function()
      local m = {}
      for _, b in ipairs({ 'say', 'think', 'shout', 'box' }) do m[#m + 1] = { WORDS[b], function() tool, moving = b, nil end } end
      U.menu('Which kind?', m)
    end, { on = WORDS[tool] ~= nil, font = 'small' })
    U.btn(gg, 400, y, 74, 44, 'Stamp', function() U.go('stamps') end, { on = tool == 'stamp', font = 'small' })
    U.center(gg, 0, W, y + 52, moving and 'Tap where it should go' or tool ~= 'pen' and 'Tap the page to put it there' or p == 1 and 'The cover' or p == 8 and 'The back' or 'Page ' .. p)
    U.bar(gg, { { 'Done', U.back, { font = 'small' } }, { 'Undo', function() U.pad_undo(pad) end, { font = 'small', off = not pad.before } }, { '<', function() p = math.max(1, p - 1) end, { off = p == 1 } }, { '>', function() p = math.min(8, p + 1) end, { off = p == 8 } } })
  end
  if tool ~= 'pen' or moving then U.hit(pad.x, pad.y, pad.w, pad.h, function() end) end
end
function S.stamps(gg)
  U.head(gg, 'Stamps', 'Pick one, then tap the drawing')
  for i, s in ipairs(STAMPS) do
    local x, y = 12 + ((i - 1) % 4) * 116, 90 + ((i - 1) // 4) * 140
    gg:rect(x, y, 108, 128, { line_width = s[1] == stamp and 4 or 1, radius = 10 })
    s[2](U.pen(gg, x + 14, y + 10, 1)); U.center(gg, x, 108, y + 98, s[1])
    U.hit(x, y, 108, 128, function() stamp, tool = s[1], 'stamp'; U.back() end)
  end
  U.bar(gg, { { 'Back', U.back } })
end

U.run(S, {
  load = function()
    works = {}
    for _, f in ipairs(U.rows('works.txt')) do works[#works + 1] = { id = tonumber(f[1]) or 0, kind = f[2], name = f[3], day = tonumber(f[4]) } end
  end,
  pointer = function(ev)
    if U.cur ~= 'draw' or not pad then return false end
    if tool == 'pen' and not moving then
      for _, w in ipairs(works) do if w == work then w.first = nil end end
      return U.pad_input(pad, ev)
    end
    local x, y = (ev.x or 0) - pad.x, (ev.y or 0) - pad.y
    if x < 0 or y < 0 or x >= pad.w or y >= pad.h then return false end
    if ev.phase == 'up' then place(math.floor(x), math.floor(y)) end
    return true
  end,
  turn = function(d) if U.cur == 'draw' then p = math.max(1, math.min(count(work), p + d)); return true end end,
})
if rawget(_G, '__TEST') then __TEST.api.panels = function() return panels end; __TEST.api.works = function() return works end end
