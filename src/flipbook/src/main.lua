-- Flipbook (MIT): up to 24 drawings, one after another, with a faint trace of the drawing before. Flip them with
-- the side buttons, let them turn slowly, or print them as cards to cut out and staple.
-- books.txt lists the books and the order of their frames; a frame is b<book>f<frame>.txt.
local U = require('ui')
local K = require('ink')
local W, H = kit.W, kit.H
local floor, max, min = math.floor, math.max, math.min
local FW, FH, MOST, LINES = 456, 342, 24, 90
local books, book, at, pad = {}, nil, 1, nil
local ghost, playing, pick = true, false, 1
local loaded, thumbs = {}, {}                                   -- a few frames in full; small copies of the rest
local SPEEDS = { { 1000, 'About one a second' }, { 2000, 'One every 2 seconds' }, { 3000, 'One every 3 seconds' } }

local function save_list()
  local r = {}
  for i, b in ipairs(books) do r[i] = { b.id, b.name, b.day, table.concat(b.frames, ' '), b.speed } end
  U.save('books.txt', r)
end
local function file(b, f) return 'b' .. b.id .. 'f' .. f .. '.txt' end
local function strokes(b, f)
  local n = file(b, f)
  for i, l in ipairs(loaded) do if l[1] == n then if i < #loaded then table.remove(loaded, i); loaded[#loaded + 1] = l end return l[2] end end
  local s = U.text_strokes(kit.read(n))
  loaded[#loaded + 1] = { n, s }
  if #loaded > 4 then table.remove(loaded, 1) end
  return s
end
local function keep(b, f, s)
  local n = file(b, f)
  for i = #loaded, 1, -1 do if loaded[i][1] == n then table.remove(loaded, i) end end
  loaded[#loaded + 1] = { n, s }
  if #loaded > 4 then table.remove(loaded, 1) end
  thumbs[n] = nil
  kit.write(n, U.strokes_text(s))
end
local function thumb(gg, b, f, x, y, w, most, thick)
  local n, s = file(b, f), w / FW
  local t = thumbs[n]
  if not t or t.w ~= w then
    t = { w = w }
    for i, st in ipairs(strokes(b, f)) do t[i] = K.simplify(st, 0.8 / s) end
    thumbs[n] = t
  end
  local h = floor(FH * s)
  for i, st in ipairs(t) do
    if i > most then break end
    local q = {}
    for k = 1, #st, 2 do q[k], q[k + 1] = x + st[k] * s, y + st[k + 1] * s end
    K.draw(gg, q, max(1, floor(st.w * s + 0.5)))
  end
  gg:rect(x - 2, y - 2, w + 4, h + 4, { line_width = thick and 5 or 2, radius = 2 })
  return h
end
local function new_id(b) local m = 0; for _, f in ipairs(b.frames) do m = max(m, f) end return m + 1 end
local function add_frame(b, pos, s)
  if #b.frames >= MOST then U.say('The book is full', 'A flipbook holds ' .. MOST .. ' frames. Start a second book to go on.'); return false end
  local f = new_id(b)
  local own = {}                                                 -- a copy must not share its list of lines
  for i, st in ipairs(s or {}) do own[i] = st end
  table.insert(b.frames, pos, f); keep(b, f, own); save_list()
  return true
end

------------------------------------------------------------------ the example: a ball that bounces

local function example()
  local fr = {}
  for i = 0, 9 do
    local t = (i % 5) / 5
    local x, y = 40 + i * 42, 262 - floor((i < 5 and 190 or 110) * 4 * t * (1 - t))
    local rx, ry = 24, 24
    if t == 0 then rx, ry = 31, 16; y = 270 end
    local ball, shade = { w = 4 }, { w = 2 }
    for k = 0, 20 do local a = k * math.pi / 10; ball[#ball + 1] = floor(x + rx * math.cos(a) + 0.5); ball[#ball + 1] = floor(y + ry * math.sin(a) + 0.5) end
    local r = i * 0.7
    for k = -4, 4 do local a, b = k * rx / 5, 5 * math.sin(k * 0.8); shade[#shade + 1] = floor(x + a * math.cos(r) - b * math.sin(r)); shade[#shade + 1] = floor(y + (a * math.sin(r) + b * math.cos(r)) * ry / rx) end
    local wide = 34 - floor((286 - y) / 9)
    fr[#fr + 1] = { { w = 4, 0, 290, 455, 290 }, ball, shade, { w = 2, x - max(6, wide), 302, x + max(6, wide), 302 }, { w = 2, 30, 316, 70, 316 }, { w = 2, 330, 322, 400, 322 } }
  end
  return fr
end

------------------------------------------------------------------ cards for the printer

local function cards()
  if #book.frames < 2 then U.say('Two frames at least', 'Draw another frame, then the book can be printed.'); return end
  local PW, PH, CW, CH, X, Y = 1000, 1360, 456, 308, 40, 50
  local cover = #book.frames % 8 ~= 0 and 1 or 0                 -- no cover when it would cost a sheet of its own
  local pages, n = {}, #book.frames + cover
  local g
  for i = 1, n do
    local k = (i - 1) % 8
    if k == 0 then g = U.svg() end
    local x, y = X + (k % 2) * (CW + 8), Y + (k // 2) * (CH + 8)
    g:raw(('<rect x="%d" y="%d" width="%d" height="%d" fill="none" stroke="#777" stroke-dasharray="6 5"/>'):format(x, y, CW, CH))
    g:raw(('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#aaa" stroke-dasharray="2 5"/>'):format(x + 84, y + 8, x + 84, y + CH - 8))
    g:raw(('<rect x="%d" y="%d" width="5" height="34" rx="2" fill="none" stroke="#777"/><rect x="%d" y="%d" width="5" height="34" rx="2" fill="none" stroke="#777"/>'):format(x + 38, y + 62, x + 38, y + CH - 96))
    g:raw(('<text x="%d" y="%d" font-size="22" text-anchor="middle" fill="#444">%s</text>'):format(x + 40, y + CH // 2 + 8, i == cover and 'cover' or tostring(i - cover)))
    if i == cover then
      g:raw(('<text x="%d" y="%d" font-size="28" text-anchor="middle"%s>%s</text>'):format(x + 270, y + 60, kit.width(kit.font('large'), book.name) > 310 and ' textLength="340" lengthAdjust="spacingAndGlyphs"' or '', g.q(book.name)))
      g:raw(('<g transform="translate(%d %d) scale(0.5)">'):format(x + 156, y + 88)); U.draw_strokes(g, strokes(book, book.frames[1]), 0, 0, 1); g:raw('</g>')
    else
      g:raw(('<g transform="translate(%d %d) scale(0.79)">'):format(x + 90, y + 19)); U.draw_strokes(g, strokes(book, book.frames[i - cover]), 0, 0, 1); g:raw('</g>')
    end
    if k == 7 or i == n then
      g:raw(('<text x="40" y="1338" font-size="17" fill="#444">%s, sheet %d of %d</text>'):format(g.q(book.name), #pages + 1, (n + 7) // 8))
      pages[#pages + 1] = g:done()
    end
  end
  local html = U.page_html(book.name .. ', cards', pages[1], PW, PH)
  local more = {}
  for i = 2, #pages do more[#more + 1] = '<svg class="more" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' .. PW .. ' ' .. PH .. '" width="' .. PW .. '" height="' .. PH .. '" font-family="Verdana,Arial,sans-serif">' .. pages[i] .. '</svg>' end
  local cut = html:find('<script>', 1, true)
  html = html:sub(1, cut - 1) .. table.concat(more) .. html:sub(cut)
  html = html:gsub('<svg id="s"', '<p class="no">Print on one side of thick paper. Cut along the dashed frames. Stack the cards by number, number 1 on top (and the cover on it), knock the right edges level, and staple through the left margin. Bend the right edge with your thumb and let the cards go.</p>%0', 1)
  html = html:gsub('<button onclick="p%(%)">Save as a picture</button>', '', 1):gsub('</style>', '@media print{svg.more{break-before:page}}</style>', 1)
  local name = U.safe(book.name) .. ', cards.html'
  if U.fwrite(name, html) then U.say('Saved', 'Connect the reader to a computer and open ' .. U.folder('flipbook') .. '/' .. name .. '. It prints on ' .. U.n(#pages, 'sheet') .. ', to cut out and staple.')
  else U.say('Not saved', 'The reader did not let the app write the file.') end
end

------------------------------------------------------------------ playing

local function tick(on)
  playing = on
  pcall(function() ctx:set_tick(on and SPEEDS[book and book.speed or 1][1] or 0) end)
  pcall(function() ctx.device:keep_awake(on and 600000 or 0) end)
end
local function step(d) at = (at - 1 + d) % #book.frames + 1 end

------------------------------------------------------------------ screens

local function setup()
  local f = book.frames[at]
  pad = K.pad({ x = 12, y = 44, w = FW, h = FH, strokes = strokes(book, f), pen = pad and pad.pen or 4, frame = f, book = book })
  pad.changed = function() keep(pad.book, pad.frame, pad.strokes) end
  pad.erase = function(x, y) return K.rub(pad, x, y, 12) end
  pad.full = function(quiet) if #pad.strokes < LINES then return false end; if quiet then return true end; U.say('This frame is full', 'It holds ' .. LINES .. ' lines. Rub something out, or go on in the next frame.'); return true end
end
local function open(b) book, at, pick, pad, thumbs = b, 1, 1, nil, {}; U.go('frames') end
local function new(frames, name)
  local id = 0
  for _, b in ipairs(books) do id = max(id, b.id) end
  local b = { id = id + 1, name = name, day = U.today(), frames = {}, speed = 1 }
  for i, s in ipairs(frames) do b.frames[i] = i; kit.write(file(b, i), U.strokes_text(s)) end
  table.insert(books, 1, b); save_list(); open(b)
  return b
end
local function fresh() U.ask('Name your flipbook', '', function(s) new({ {} }, s ~= '' and s or 'Flipbook'); pad = nil; U.go('draw') end, 40) end

local S = {}
function S.home(gg)
  if book then book, pad, thumbs, loaded = nil, nil, {}, {} end
  U.head(gg, 'Flipbook', #books == 0 and 'Drawings that move' or U.n(#books, 'book'))
  if #books == 0 then
    local e = example()
    for i, k in ipairs({ 2, 3, 5, 6, 8, 9 }) do                 -- a fan of frames
      local s, x, y = 210 / FW, 26 + ((i - 1) % 2) * 226, 86 + ((i - 1) // 2) * 172
      gg:rect(x - 2, y - 2, 214, 161, { line_width = 2, radius = 2 })
      for _, st in ipairs(e[k]) do local q = {}; for j = 1, #st, 2 do q[j], q[j + 1] = x + st[j] * s, y + st[j + 1] * s end; K.draw(gg, q, max(1, floor(st.w * s + 0.5))) end
    end
    U.para(gg, 30, 610, W - 60, 'Draw a little, trace it, change it a little. Flip the frames with the side buttons, or print and staple a real flipbook.', 'medium')
    U.bar(gg, { { 'Look at an example', function() new(example(), 'Bouncing ball') end }, { '+ New book', fresh, { on = true } } })
    return
  end
  local a, b = U.pager(gg, 'home', #books, 4, 684)
  for i = a, b do
    local q, y = books[i], 78 + (i - a) * 150
    gg:rect(12, y, W - 24, 140, { line_width = 2, radius = 10 })
    for k = 0, 2 do local n = 1 + floor(k * (#q.frames - 1) / 2 + 0.5); if k < #q.frames then thumb(gg, q, q.frames[n], 26 + k * 146, y + 12, 118, 60) end end
    U.text(gg, 26, y + 110, U.fit(q.name, 270, 'medium'), 'medium'); U.right(gg, W - 28, y + 112, U.n(#q.frames, 'frame'))
    U.hit(12, y, W - 24, 140, function() open(q) end)
  end
  U.bar(gg, { { '+ New book', fresh, { on = true } } })
end

function S.frames(gg)
  if not book then U.home(); return end
  pad = nil
  local n = #book.frames
  pick = max(1, min(pick, n))
  U.head(gg, book.name, U.n(n, 'frame') .. (n < MOST and '' or ', the book is full'))
  local cells = min(MOST, n + 1)
  if not U.page.frames then U.page.frames = 1 end
  local a, b = U.pager(gg, 'frames', cells, 12, 556)
  local row = cells <= 4 and 2 or cells <= 9 and 3 or 4
  local w = (W - 32 - (row - 1) * 10) // row
  local h = floor(FH * w / FW)
  for i = a, b do
    local x, y = 16 + ((i - a) % row) * (w + 10), 82 + ((i - a) // row) * (h + 38) + (cells <= 12 and 10 or 0)
    if i <= n then
      thumb(gg, book, book.frames[i], x, y, w, 62, i == pick)
      U.center(gg, x, w, y + h + 6, tostring(i))
      U.hit(x - 4, y - 4, w + 8, h + 34, function() if pick == i then at = i; pad = nil; U.go('draw') else pick = i end end)
    else
      U.btn(gg, x - 2, y - 2, w + 4, h + 4, '+', function() if add_frame(book, n + 1) then pick, at = n + 1, n + 1; pad = nil; U.go('draw') end end)
      U.center(gg, x, w, y + h + 6, 'new')
    end
  end
  local function move(d) local f = table.remove(book.frames, pick); pick = pick + d; table.insert(book.frames, pick, f); save_list(); U.page.frames = (pick - 1) // 12 + 1 end
  if cells <= 12 then U.center(gg, 0, W, 530, 'Tap a frame to choose it, twice to draw it.') end
  U.center(gg, 0, W, cells <= 12 and 566 or 526, 'Frame ' .. pick, cells <= 12 and 'medium' or 'small')
  U.btn(gg, 12, 606, 108, 52, 'Earlier', function() move(-1) end, { font = 'small', off = pick == 1 })
  U.btn(gg, 128, 606, 108, 52, 'Later', function() move(1) end, { font = 'small', off = pick == n })
  U.btn(gg, 244, 606, 108, 52, 'Copy', function() if add_frame(book, pick + 1, strokes(book, book.frames[pick])) then pick = pick + 1; U.page.frames = (pick - 1) // 12 + 1 end end, { font = 'small', off = n >= MOST })
  U.btn(gg, 360, 606, 108, 52, 'Delete', function()
    U.sure('Delete frame ' .. pick .. '?', 'This cannot be undone.', 'Delete', function() local f = table.remove(book.frames, pick); U.remove(file(book, f)); thumbs[file(book, f)] = nil
      for i = #loaded, 1, -1 do if loaded[i][1] == file(book, f) then table.remove(loaded, i) end end
      save_list(); pick = max(1, min(pick, #book.frames)) end)
  end, { font = 'small', off = n < 2 })
  U.btn(gg, 12, 668, W - 24, 56, 'Draw frame ' .. pick, function() at = pick; pad = nil; U.go('draw') end)
  U.bar(gg, { { 'Back', U.back }, { 'Play', function() at = 1; U.go('play') end, { on = true, off = n < 2 } }, { 'More', function()
    U.menu(book.name, { { 'Print the cards', cards }, { 'Rename', function() U.ask('New name', book.name, function(s) if s ~= '' then book.name = s; save_list() end end, 40) end },
      { 'Delete this book', function() U.sure('Delete ' .. book.name .. '?', 'All its frames go too. This cannot be undone.', 'Delete', function()
        for _, f in ipairs(book.frames) do U.remove(file(book, f)) end
        for i, q in ipairs(books) do if q == book then table.remove(books, i) break end end
        save_list(); U.home() end) end } }) end } })
end

local PENS = { { 'Fine', 2 }, { 'Pen', 4 }, { 'Brush', 9 }, { 'Eraser', 0 } }
-- the frame before, in little dashes; thin whole lines when there are too many for dashes
local function trace(gg, list)
  local len = 0
  for _, st in ipairs(list) do for i = 1, #st - 3, 2 do len = len + math.sqrt((st[i + 2] - st[i]) ^ 2 + (st[i + 3] - st[i + 1]) ^ 2) end end
  local on, off = 5, 9
  if len / 14 > 330 then off = len / 330 - 5 end
  for _, st in ipairs(list) do
    if #st == 2 or off > 16 then K.draw(gg, (function() local q = {}; for i = 1, #st, 2 do q[i], q[i + 1] = pad.x + st[i], pad.y + st[i + 1] end return q end)(), 1)
    else
      local left, down, run = on, true, { pad.x + st[1], pad.y + st[2] }
      for i = 1, #st - 3, 2 do
        local x, y, x2, y2 = st[i], st[i + 1], st[i + 2], st[i + 3]
        local l = math.sqrt((x2 - x) ^ 2 + (y2 - y) ^ 2)
        local done = 0
        while l - done > left do
          done = done + left
          local px, py = pad.x + x + (x2 - x) * done / l, pad.y + y + (y2 - y) * done / l
          if down then run[#run + 1] = px; run[#run + 1] = py; K.draw(gg, run, 1); down, left = false, off
          else run = { px, py }; down, left = true, on end
        end
        left = left - (l - done)
        if down then run[#run + 1] = pad.x + x2; run[#run + 1] = pad.y + y2 end
      end
      if down and #run >= 4 then K.draw(gg, run, 1) end
    end
  end
end
local function go(i) at = max(1, min(#book.frames, i)); pick = at; pad = nil end
function S.draw(gg)
  if not book then U.home(); return end
  if not pad then setup() end
  local n = #book.frames
  U.text(gg, 14, 10, 'Frame ' .. at .. ' of ' .. n, 'medium')
  U.right(gg, W - 14, 13, at == 1 and 'the first drawing' or ghost and 'dashes: the frame before' or 'the frame before is hidden')
  if ghost and at > 1 then trace(gg, strokes(book, book.frames[at - 1])) end
  U.draw_strokes(gg, pad.strokes, pad.x, pad.y)
  if pad.live then U.draw_strokes(gg, { pad.live }, pad.x, pad.y) end
  gg:rect(pad.x - 2, pad.y - 2, FW + 4, FH + 4, { line_width = 2, radius = 2 })
  if #pad.strokes == 0 and not pad.live then U.center(gg, 0, W, pad.y + 156, at == 1 and 'Draw here with your finger' or 'Trace it, and change it a little') end
  for i, b in ipairs(PENS) do U.btn(gg, 12 + (i - 1) * 92, 400, 86, 48, b[1], function() pad.pen = b[2] end, { on = pad.pen == b[2], font = 'small' }) end
  U.btn(gg, 380, 400, 88, 48, 'Undo', function() K.undo(pad) end, { font = 'small', off = #pad.past == 0 })
  U.btn(gg, 12, 458, 224, 48, ghost and 'Hide the frame before' or 'Show the frame before', function() ghost = not ghost end, { font = 'small', off = at == 1 })
  U.btn(gg, 244, 458, 224, 48, 'Clear this frame', function() U.sure('Clear this frame?', nil, 'Clear', function() K.remember(pad); pad.strokes = {}; pad.changed() end) end, { font = 'small', off = #pad.strokes == 0 })
  for k = -1, 1 do                                               -- the frames around this one
    local i, x = at + k, 172 + k * 154
    if i >= 1 and i <= n then
      thumb(gg, book, book.frames[i], x, 524, 136, 90, k == 0); U.center(gg, x, 136, 632, tostring(i))
      if k ~= 0 then U.hit(x, 520, 136, 130, function() go(i) end) end
    elseif i == n + 1 and n < MOST then
      U.btn(gg, x, 524, 136, 102, '+', function() if add_frame(book, n + 1) then go(n + 1) end end); U.center(gg, x, 136, 632, 'new frame')
    end
  end
  U.btn(gg, 12, 664, W - 24, 54, 'Copy this frame, and draw on the copy', function() if add_frame(book, at + 1, pad.strokes) then go(at + 1) end end, { font = 'small', off = n >= MOST or #pad.strokes == 0 })
  U.bar(gg, { { 'Done', U.back }, { '<', function() go(at - 1) end, { off = at == 1 } }, { '>', function() go(at + 1) end, { off = at == n } }, { 'Play', function() at = 1; U.go('play') end, { off = n < 2 } } })
end

function S.play(gg)
  if not book then U.home(); return end
  local n = #book.frames
  at = max(1, min(at, n))
  U.center(gg, 0, W, 24, U.fit(book.name, W - 40, 'large'), 'large')
  U.draw_strokes(gg, strokes(book, book.frames[at]), 12, 120)
  gg:rect(10, 118, FW + 4, FH + 4, { line_width = 2, radius = 2 })
  for i = 1, n do local x = W // 2 + floor((i - (n + 1) / 2) * 17); gg:circle(x, 484, i == at and 6 or 4, i == at and { fill = true } or { line_width = 1 }) end
  U.hit(0, 100, W // 2, 390, function() tick(false); step(-1) end); U.hit(W // 2, 100, W // 2, 390, function() tick(false); step(1) end)
  U.center(gg, 0, W, 514, playing and SPEEDS[book.speed][2] or 'Flip with the side buttons', 'medium')
  U.para(gg, 40, 552, W - 80, playing and 'The screen of a reader is slow, so this is a slow show.' or 'Go at your own pace. A reader\'s screen cannot run like a film: for real movement, print the cards.')
  U.btn(gg, 12, 664, W - 24, 54, 'Speed: ' .. SPEEDS[book.speed][2], function() book.speed = book.speed % #SPEEDS + 1; save_list(); if playing then tick(true) end end)
  U.bar(gg, { { 'Back', function() tick(false); pad = nil; U.back() end }, { playing and 'Stop' or 'Turn by itself', function() tick(not playing) end, { on = true } } })
end

U.leave = function(name) if name == 'play' then tick(false); pad = nil; at = max(1, min(pick, book and #book.frames or 1)) end end
U.run(S, {
  load = function()
    books = {}
    for _, f in ipairs(U.rows('books.txt')) do
      local b = { id = tonumber(f[1]) or 0, name = f[2] or 'Flipbook', day = tonumber(f[3]) or 0, frames = {}, speed = max(1, min(#SPEEDS, tonumber(f[5]) or 1)) }
      for n in (f[4] or ''):gmatch('%d+') do b.frames[#b.frames + 1] = tonumber(n) end
      if #b.frames == 0 then b.frames[1] = 1 end
      books[#books + 1] = b
    end
  end,
  pointer = function(ev) return U.cur == 'draw' and pad ~= nil and K.input(pad, ev) end,
  turn = function(d)
    if U.cur == 'play' then if playing then tick(false) end; step(d); return true end
    if U.cur == 'draw' then go(at + d); return true end
  end,
  tick = function() if playing and U.cur == 'play' then step(1); kit.refresh() elseif playing then tick(false) end end,
  leave = function() tick(false) end,
})
if rawget(_G, '__TEST') then __TEST.api.books = function() return books end; __TEST.api.pad = function() return pad end; __TEST.api.at = function() return at end end
