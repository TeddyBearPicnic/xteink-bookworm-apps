-- Guest Book (MIT): visitors draw, sign and leave a line; the pages are kept, and can be printed.
local U = require('ui')
local W, H = kit.W, kit.H
local pages, title, pad, name, line = {}, 'Our guests', nil, '', ''      -- pages: { id, name, day, line }
local shown = {}                         -- strokes of the page on the screen
local PW, PH = 440, 430
local THANKS = { 'Thank you for coming!', 'Come back soon!', 'It was lovely to have you.', 'The door is always open.' }

local function save() local r = { { 'T', title } }; for _, p in ipairs(pages) do r[#r + 1] = { 'P', p.id, p.name, p.day, p.line } end; U.save('guests.txt', r) end
local function strokes(p) if shown.id ~= p.id then shown = { id = p.id, list = U.text_strokes(kit.read('g' .. p.id .. '.txt')) } end return shown.list end
local function sign()
  name, line = '', ''
  pad = U.pad({ x = 20, y = 74, w = PW, h = PH, pen = 4 })
  U.go('sign')
end
local function finish()
  if #pad.strokes == 0 and name == '' and line == '' then U.say('The page is still empty', 'Draw something, or write your name.'); return end
  local id = 0
  for _, p in ipairs(pages) do id = math.max(id, p.id) end
  local p = { id = id + 1, name = name ~= '' and name or 'Somebody', day = U.today(), line = line }
  kit.write('g' .. p.id .. '.txt', U.strokes_text(pad.strokes))
  table.insert(pages, 1, p); save(); pad = nil; U.home(); U.go('thanks', p)
end
local function draw_page(g, p, x, y)
  g:rect(x, y, PW + 20, PH + 140, { line_width = 3, radius = 10 })
  U.draw_strokes(g, strokes(p), x + 10, y + 10)
  g:line(x + 20, y + PH + 20, x + PW, y + PH + 20)
  U.para(g, x + 24, y + PH + 32, PW - 20, p.line ~= '' and p.line or ' ', 'medium', 2)
  U.text(g, x + 24, y + PH + 100, p.name, 'medium'); U.right(g, x + PW, y + PH + 104, U.date(p.day, true))
end

local S = {}
function S.home(gg)
  gg:rect(20, 20, W - 40, 560, { line_width = 4, radius = 18 }); gg:rect(30, 30, W - 60, 540, { line_width = 1, radius = 12 })
  local d = U.pen(gg, 176, 70, 1)
  d.white({ 64, 30, 6, 20, 6, 96, 64, 108 }, 3); d.white({ 64, 30, 122, 20, 122, 96, 64, 108 }, 3); for i = 0, 3 do d.line({ 16, 38 + i * 14, 54, 44 + i * 14 }, 2) end
  d.line({ 74, 66, 82, 50, 90, 70, 98, 52, 104, 66, 112, 60 }, 3); d.poly({ 118, 4, 126, 10, 104, 48, 98, 50, 98, 43 })
  local y = U.para(nil, 0, 0, W - 110, title, 'large', 3)
  local rows = kit.wrap(title, 'large', W - 110)
  for i, l in ipairs(rows) do if i <= 3 then U.center(gg, 0, W, 220 + (i - 1) * 38, l, 'large') end end
  U.center(gg, 0, W, 238 + y, #pages == 0 and 'Be the first to sign' or U.n(#pages, 'visitor') .. ' so far', 'medium')
  U.btn(gg, 80, 400, W - 160, 84, 'Sign the book', sign, { on = true })
  U.center(gg, 0, W, 506, 'Draw, sign, leave a line')
  U.btn(gg, 20, 600, W - 40, 60, 'Read the pages', function() U.page.read = 1; U.go('read') end, { off = #pages == 0 })
  U.btn(gg, 20, 670, W - 40, 56, 'Name of the book', function() U.ask('What is on the cover?', title, function(s) if s ~= '' then title = s; save() end end, 60) end)
end
function S.sign(gg)
  U.text(gg, 20, 12, 'Draw something, or just sign', 'medium'); U.text(gg, 20, 42, 'Use your finger.')
  if pad then U.draw_pad(gg, pad) end
  for i, b in ipairs({ { 'Fine', 2 }, { 'Pen', 4 }, { 'Brush', 9 }, { 'Eraser', 0 } }) do U.btn(gg, 12 + (i - 1) * 93, 516, 87, 46, b[1], function() pad.pen = b[2] end, { on = pad.pen == b[2], font = 'small' }) end
  U.btn(gg, 384, 516, 84, 46, 'Undo', function() U.pad_undo(pad) end, { font = 'small', off = not pad.before })
  for i, f in ipairs({ { 'Your name', name, function(s) name = s end, 40 }, { 'A line for the hosts', line, function(s) line = s end, 100 } }) do
    local y = 574 + (i - 1) * 76
    gg:rect(12, y, W - 24, 68, { line_width = 2, radius = 10 }); U.text(gg, 24, y + 6, f[1]); U.text(gg, 24, y + 32, f[2] ~= '' and U.fit(f[2], W - 50, 'medium') or 'tap to write', f[2] ~= '' and 'medium' or 'small')
    U.hit(12, y, W - 24, 68, function() U.ask(f[1], f[2], f[3], f[4]) end)
  end
  U.bar(gg, { { 'Cancel', function() if #pad.strokes > 0 then U.sure('Throw this page away?', nil, 'Yes', function() pad = nil; U.back() end) else pad = nil; U.back() end end }, { 'Done', finish, { on = true } } })
end
function S.thanks(gg, p)
  U.center(gg, 0, W, 60, THANKS[p.id % #THANKS + 1], 'large'); U.center(gg, 0, W, 100, 'Page ' .. #pages .. ' is yours, ' .. U.fit(p.name, 200) .. '.')
  draw_page(gg, p, 10, 140)
  U.bar(gg, { { 'Close the book', U.back } })
end
function S.read(gg)
  local n = #pages
  U.pager(gg, 'read', n, 1)
  local i = U.page.read
  local p = pages[i]
  if not p then U.back(); return end
  U.center(gg, 0, W, 20, 'Page ' .. (n - i + 1) .. ' of ' .. n, 'medium')
  draw_page(gg, p, 10, 60)
  U.btn(gg, 12, 654, 110, 62, '<', function() U.page.read = i - 1 end, { off = i == 1 }); U.btn(gg, W - 122, 654, 110, 62, '>', function() U.page.read = i + 1 end, { off = i == n })
  U.bar(gg, { { 'Back', U.back }, { 'More', function() U.menu('Page of ' .. p.name, {
    { 'Print this page', function() local g = U.svg(); draw_page(g, p, 10, 10); U.export('guestbook', 'Guest book, ' .. U.safe(p.name) .. ' ' .. U.date(p.day, true) .. '.html', U.page_html(title .. ', ' .. p.name, g:done(), 480, 590)) end },
    { 'Tear it out', function() U.sure('Tear out this page?', 'This cannot be undone.', 'Tear out', function() U.remove('g' .. p.id .. '.txt'); table.remove(pages, i); save(); if #pages == 0 then U.home() end end) end } }) end } })
end
U.run(S, { load = function()
    pages = {}
    for _, f in ipairs(U.rows('guests.txt')) do if f[1] == 'T' then title = f[2] else pages[#pages + 1] = { id = tonumber(f[2]), name = f[3], day = tonumber(f[4]) or 0, line = f[5] or '' } end end
  end,
  pointer = function(ev) return U.cur == 'sign' and pad ~= nil and U.pad_input(pad, ev) end })
if rawget(_G, '__TEST') then __TEST.api.pages = function() return pages end; __TEST.api.pad = function() return pad end end
