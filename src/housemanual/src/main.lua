-- House Manual (MIT): how this house works, for guests, sitters and yourself: the Wi-Fi as a code to scan,
-- and a page for everything else. Guest view hides the buttons that change things.
local U = require('ui')
local W, H = kit.W, kit.H
local title, wifi, pages, guest, qr, qr_of = 'Our house', { '', '', 'WPA' }, {}, false, nil, nil
local START = { { 'Bins', 'bin' }, { 'Heating', 'fire' }, { 'If something breaks', 'tool' }, { 'Useful numbers', 'phone' }, { 'Pets and plants', 'paw' }, { 'When you leave', 'key' } }
local ICON = {
  bin = function(d) d.fill(12, 16, 40, 5); d.fill(26, 10, 12, 6); d.white({ 16, 23, 48, 23, 45, 56, 19, 56 }, 3); for _, x in ipairs({ 26, 32, 38 }) do d.line({ x, 30, x, 50 }, 3) end end,
  fire = function(d) d.poly({ 32, 4, 46, 22, 52, 40, 44, 56, 20, 56, 12, 40, 20, 26, 26, 32 }); d.white({ 32, 34, 40, 46, 36, 55, 28, 55, 24, 46 }, 0) end,
  tool = function(d) d.line({ 18, 48, 44, 22 }, 9); d.poly({ 38, 8, 50, 6, 44, 16, 50, 22, 60, 16, 58, 28, 46, 32, 34, 20 }); d.dot(17, 49, 7) end,
  phone = function(d) d.box(18, 4, 28, 56, 3, 5); d.fill(24, 12, 16, 32); d.dot(32, 52, 3) end,
  paw = function(d) d.poly({ 32, 32, 46, 44, 44, 56, 32, 52, 20, 56, 18, 44 }); for _, q in ipairs({ { 14, 30 }, { 25, 18 }, { 39, 18 }, { 50, 30 } }) do d.dot(q[1], q[2], 6) end end,
  key = function(d) d.disc(18, 20, 12, 5); d.line({ 27, 29, 54, 56 }, 5); d.line({ 44, 46, 51, 39 }, 5) end,
  note = function(d) d.box(14, 6, 36, 52, 3, 3); for y = 18, 46, 9 do d.line({ 21, y, 43, y }, 3) end end,
  wifi = function(d) for i, r in ipairs({ 30, 20, 10 }) do local p = {}; for a = -45, 45, 9 do p[#p + 1] = 32 + math.sin(math.rad(a)) * r; p[#p + 1] = 48 - math.cos(math.rad(a)) * r end; d.line(p, 5) end; d.dot(32, 49, 4) end,
}
local function save()
  local r = { { 'T', title, guest and 1 or 0 }, { 'W', wifi[1], wifi[2], wifi[3] } }
  for _, p in ipairs(pages) do r[#r + 1] = { 'P', p[1], p[2], p[3] or '' } end
  U.save('house.txt', r)
end
local function free() if qr then pcall(function() qr:release() end) end; qr, qr_of = nil, nil end
local function esc(s) return (s:gsub('([\\;,:"])', '\\%1')) end
local function wifi_text() return 'WIFI:T:' .. (wifi[2] == '' and 'nopass' or wifi[3]) .. ';S:' .. esc(wifi[1]) .. ';' .. (wifi[2] ~= '' and ('P:' .. esc(wifi[2]) .. ';') or '') .. ';' end

local S = {}
function S.home(gg)
  U.head(gg, title, guest and 'Welcome! Tap anything you need.' or 'Fill it in once, then turn on guest view')
  gg:rect(12, 80, W - 24, 104, { line_width = 4, radius = 14 }); ICON.wifi(U.pen(gg, 34, 98, 1.1))
  U.text(gg, 126, 100, 'Wi-Fi', 'large'); U.text(gg, 126, 142, wifi[1] ~= '' and U.fit(wifi[1], W - 150) or 'tap to set it up')
  U.hit(12, 80, W - 24, 104, function() U.go('wifi') end)
  local a, b = U.pager(gg, 'home', #pages, 6, 676)
  for i = a, b do
    local p, k = pages[i], i - a
    local x, y = 12 + (k % 2) * 232, 200 + (k // 2) * 156
    gg:rect(x, y, 224, 146, { line_width = 2, radius = 14 }); (ICON[p[2]] or ICON.note)(U.pen(gg, x + 80, y + 14, 1))
    U.center(gg, x, 224, y + 88, U.fit(p[1], 204, 'medium'), 'medium')
    if not guest and (p[3] or '') == '' then U.center(gg, x, 224, y + 118, 'empty') end
    U.hit(x, y, 224, 146, function() U.page.text = 1; U.go('page', p) end)
  end
  if guest then U.bar(gg, { { 'For the hosts', function() U.sure('Leave guest view?', 'Then the pages can be changed.', 'Yes', function() guest = false; save() end) end } })
  else U.bar(gg, { { '+ Page', function() U.ask('What is it about?', '', function(s) if s ~= '' then pages[#pages + 1] = { s, 'note', '' }; save(); U.page.home = 99 end end, 30) end },
    { 'Name', function() U.ask('What is this place called?', title, function(s) if s ~= '' then title = s; save() end end, 40) end }, { 'Guest view', function() guest = true; save() end, { on = true, font = 'small' } } }) end
end
function S.wifi(gg)
  U.head(gg, 'Wi-Fi', wifi[1] ~= '' and 'Point your phone\'s camera at this' or nil)
  if wifi[1] ~= '' then
    local t = wifi_text()
    if qr_of ~= t then free(); qr = U.try(function() return ctx.qr:encode(t) end); qr_of = t end
    if qr then local m = tonumber(qr.width) or 33; local s = math.max(1, 330 // m) * m; pcall(function() gg:image(qr, (W - s) // 2, 96 + (330 - s) // 2, { w = s, h = s }) end)
    else U.center(gg, 0, W, 240, 'The code could not be made.') end
    U.center(gg, 0, W, 456, 'Network'); U.center(gg, 0, W, 482, U.fit(wifi[1], W - 40, 'large'), 'large')
    U.center(gg, 0, W, 544, wifi[2] ~= '' and 'Password' or 'No password'); if wifi[2] ~= '' then U.center(gg, 0, W, 570, U.fit(wifi[2], W - 30, 'large'), 'large') end
  else U.para(gg, 40, 160, W - 80, 'Write the name of your network and its password. Phones join by looking at the code, with nothing to type.', 'medium') end
  local function set()
    U.ask('Name of the network', wifi[1], function(n) if n ~= '' then U.ask('Password (empty if there is none)', wifi[2], function(p) wifi[1], wifi[2] = n, p; save() end, 64) end end, 40)
  end
  U.bar(gg, guest and { { 'Back', U.back } } or { { 'Back', U.back }, { wifi[1] ~= '' and 'Change' or 'Set it up', set, { on = wifi[1] == '' } } })
end
function S.page(gg, p)
  ICON[ICON[p[2]] and p[2] or 'note'](U.pen(gg, 16, 12, 0.9)); U.para(gg, 90, 22, W - 104, p[1], 'large', 1); gg:line(14, 80, W - 14, 80, { line_width = 2 })
  local rows = {}
  for l in ((p[3] or '') .. '\n'):gmatch('([^\n]*)\n') do
    if l == '' then rows[#rows + 1] = '' else for _, r in ipairs(kit.wrap(l, 'medium', W - 48)) do rows[#rows + 1] = r end end
  end
  while rows[#rows] == '' do rows[#rows] = nil end
  if #rows == 0 then U.para(gg, 24, 110, W - 48, guest and 'Nothing here yet. Ask your hosts!' or 'Nothing here yet. Tap Write.', 'medium') end
  local a, b = U.pager(gg, 'text', #rows, 19, 676)
  for i = a, b do U.text(gg, 24, 96 + (i - a) * 30, rows[i], 'medium') end
  if guest then U.bar(gg, { { 'Back', U.back } })
  else U.bar(gg, { { 'Back', U.back }, { 'Write', function() U.write(p[1], p[3] or '', function(t) p[3] = t; save() end, 3000) end, { on = #rows == 0 } }, { 'More', function()
    local m = { { 'Rename', function() U.ask('Title', p[1], function(s) if s ~= '' then p[1] = s; save() end end, 30) end } }
    m[#m + 1] = { 'Picture', function() U.go('icon', p) end }
    m[#m + 1] = { 'Delete', function() U.sure('Delete ' .. p[1] .. '?', nil, 'Delete', function() for i, q in ipairs(pages) do if q == p then table.remove(pages, i) break end end; save(); U.home() end) end }
    U.menu(p[1], m) end } }) end
end
function S.icon(gg, p)
  U.head(gg, 'Pick a picture')
  for i, k in ipairs({ 'bin', 'fire', 'tool', 'phone', 'paw', 'key', 'note', 'wifi' }) do
    local x, y = 12 + ((i - 1) % 3) * 154, 90 + ((i - 1) // 3) * 160
    gg:rect(x, y, 146, 150, { line_width = p[2] == k and 4 or 1, radius = 12 }); ICON[k](U.pen(gg, x + 25, y + 26, 1.5)); U.hit(x, y, 146, 150, function() p[2] = k; save(); U.back() end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
U.enter = function(n) if n ~= 'wifi' then free() end end
U.leave = free
U.run(S, { load = function()
    pages = {}
    local r = U.rows('house.txt')
    for _, f in ipairs(r) do if f[1] == 'T' then title, guest = f[2], f[3] == '1' elseif f[1] == 'W' then wifi = { f[2], f[3], f[4] } else pages[#pages + 1] = { f[2], f[3], f[4] } end end
    if #r == 0 then for _, p in ipairs(START) do pages[#pages + 1] = { p[1], p[2], '' } end end
  end, leave = free })
if rawget(_G, '__TEST') then __TEST.api.wifi_text = wifi_text; __TEST.api.pages = function() return pages end end
