-- Pocket Phrasebook (MIT): phrases to say, or to show in big letters, with no Wi-Fi.
local U = require('ui')
local W, H = kit.W, kit.H
local D = require('phrases')
local lang, group, sel, mine, stars = 'fr', 1, nil, {}, {}

local function save()
  local r = { { 'L', lang } }
  for k in pairs(stars) do r[#r + 1] = { 'S', k } end
  table.sort(r, function(a, b) return a[1] .. a[2] < b[1] .. b[2] end)
  for _, m in ipairs(mine) do r[#r + 1] = { 'M', m[1], m[2], m[3] } end
  U.save('phrases.txt', r)
end
local function name(k) for _, l in ipairs(D.LANGS) do if l[1] == k then return l[2] end end end
local function items(g)
  if g == 'mine' then local o = {}; for i, m in ipairs(mine) do if m[1] == lang then o[#o + 1] = { m[2], m[3], own = i } end end return o end
  if g == 'stars' then
    local o = {}
    for _, gr in ipairs(D.GROUPS) do for _, p in ipairs(gr) do if type(p) == 'table' and stars[p.en] then o[#o + 1] = { p.en, p[lang], key = p.en } end end end
    return o
  end
  local o = {}
  for _, p in ipairs(D.GROUPS[g]) do o[#o + 1] = { p.en, p[lang], key = p.en } end
  return o
end

-- one small picture for each group, 52 x 48
local PIC = {
  function(d) d.box(0, 2, 52, 32, 3, 10); d.poly({ 10, 32, 24, 32, 10, 46 }); for k = 0, 2 do d.dot(14 + k * 12, 18, 3) end end,
  function(d) d.fill(23, 0, 5, 48); d.box(4, 4, 38, 14, 3); d.poly({ 42, 3, 52, 11, 42, 19 }); d.box(12, 23, 34, 13, 3); d.poly({ 12, 22, 2, 29, 12, 37 }) end,
  function(d) for k = 0, 2 do d.line({ 6 + k * 7, 2, 6 + k * 7, 16 }, 3) end; d.line({ 6, 16, 20, 16 }, 3); d.line({ 13, 16, 13, 46 }, 5); d.poly({ 34, 2, 44, 10, 44, 28, 34, 28 }); d.line({ 36, 28, 36, 46 }, 5) end,
  function(d) d.disc(17, 14, 12, 3); d.disc(31, 33, 14, 3); d.hollow(23, 23, 9); d.dot(14, 12, 2); d.dot(21, 19, 2); d.dot(30, 31, 2); d.dot(35, 38, 2); d.line({ 6, 46, 48, 2 }, 5) end,
  function(d) d.line({ 2, 6, 2, 46 }, 5); d.line({ 50, 28, 50, 46 }, 5); d.fill(2, 32, 48, 7); d.box(7, 18, 15, 12, 3, 4); d.box(24, 20, 25, 12, 3, 4) end,
  function(d) d.line({ 15, 18, 15, 10, 20, 3, 31, 3, 36, 10, 36, 18 }, 3); d.box(4, 15, 44, 32, 3, 3); d.dot(16, 23, 2.5); d.dot(36, 23, 2.5) end,
  function(d) d.box(2, 2, 46, 46, 3, 8); d.fill(20, 10, 10, 30); d.fill(10, 20, 30, 10) end,
  function(d) d.white({ 26, 2, 51, 46, 1, 46 }, 4); d.fill(23, 17, 6, 15); d.dot(26, 38, 3.5) end,
}
local S = {}
function S.home(gg)
  U.head(gg, 'Pocket Phrasebook', 'Works without Wi-Fi')
  local n = #D.LANGS
  local w = (W - 24 - (n - 1) * 6) // n
  for i, l in ipairs(D.LANGS) do U.btn(gg, 12 + (i - 1) * (w + 6), 78, w, 48, l[2], function() lang = l[1]; save() end, { on = lang == l[1], font = 'small' }) end
  for i, g in ipairs(D.GROUPS) do
    local x, y = 12 + ((i - 1) % 2) * 232, 140 + ((i - 1) // 2) * 147
    gg:rect(x, y, 224, 138, { line_width = 2, radius = 12 })
    if PIC[i] then PIC[i](U.pen(gg, x + 18, y + 16, 1)) end
    U.text(gg, x + 18, y + 76, g.name, 'medium'); U.text(gg, x + 18, y + 106, #g .. ' phrases')
    U.hit(x, y, 224, 138, function() group = i; U.page.list = 1; U.go('list') end)
  end
  U.bar(gg, { { 'Starred', function() group = 'stars'; U.page.list = 1; U.go('list') end }, { 'My own', function() group = 'mine'; U.page.list = 1; U.go('list') end } })
end
function S.list(gg)
  local l = items(group)
  U.head(gg, group == 'mine' and 'My own' or group == 'stars' and 'Starred' or D.GROUPS[group].name, name(lang) .. '. Tap one to show it big.')
  if #l == 0 then U.para(gg, 24, 100, W - 48, group == 'mine' and 'Add phrases a friend taught you, your hotel\'s address, or what you cannot eat.' or 'Open a phrase and tap Star to keep it here.', 'medium') end
  local a, b = U.pager(gg, 'list', #l, 7, 676)
  for i = a, b do
    local y = 80 + (i - a) * 84
    U.text(gg, 18, y + 6, U.fit(l[i][2], W - 36, 'medium'), 'medium'); U.text(gg, 18, y + 40, U.fit(l[i][1], W - 36))
    gg:line(12, y + 76, W - 12, y + 76); U.hit(0, y, W, 80, function() sel = l[i]; U.go('show') end)
  end
  if group == 'mine' then
    U.bar(gg, { { 'Back', U.back }, { '+ Add', function()
      U.ask('In English', '', function(e) if e ~= '' then U.ask('In ' .. name(lang), '', function(t) if t ~= '' then mine[#mine + 1] = { lang, e, t }; save() end end, 160) end end, 160)
    end, { on = true } } })
  else U.bar(gg, { { 'Back', U.back } }) end
end
function S.show(gg)
  gg:rect(12, 14, W - 24, 640, { line_width = 4, radius = 18 })
  -- as big as fits: the reader's largest letters, or its own scalable font when it has one
  local s, size, rows = sel[2], 'large', nil
  for _, px in ipairs({ 64, 54, 46, 38 }) do
    local f = U.try(function() return ctx.fonts:size(px) end)
    local lh = f and tonumber(f.line_height) or 0
    if lh > 32 then
      local r = kit.wrap(s, px, W - 72)
      local ok = #r * (lh + 8) <= 470
      for _, l in ipairs(r) do if kit.width(kit.font(px), l) > W - 60 then ok = false end end
      if ok then size, rows = px, r break end
    end
  end
  rows = rows or kit.wrap(s, 'large', W - 72)
  local lh = kit.line_h(size) + 8
  local y = 300 - #rows * lh // 2
  for _, l in ipairs(rows) do U.center(gg, 0, W, y, l, size); y = y + lh end
  gg:line(60, 560, W - 60, 560)
  local e = kit.wrap(sel[1], 'small', W - 80)
  for i, l in ipairs(e) do if i <= 3 then U.center(gg, 0, W, 572 + (i - 1) * 24, l) end end
  U.center(gg, 0, W, 672, name(lang))
  if sel.own then U.bar(gg, { { 'Back', U.back }, { 'Delete', function() U.sure('Delete this phrase?', nil, 'Delete', function() table.remove(mine, sel.own); save(); U.back() end) end } })
  else U.bar(gg, { { 'Back', U.back }, { stars[sel.key] and 'Starred' or 'Star', function() stars[sel.key] = not stars[sel.key] or nil; save() end, { on = stars[sel.key] } } }) end
end
U.run(S, { load = function() mine, stars = {}, {}; for _, f in ipairs(U.rows('phrases.txt')) do if f[1] == 'L' then lang = f[2] elseif f[1] == 'S' then stars[f[2]] = true elseif f[1] == 'M' then mine[#mine + 1] = { f[2], f[3], f[4] } end end end })
if rawget(_G, '__TEST') then __TEST.api.D = D end
