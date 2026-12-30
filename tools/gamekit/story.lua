-- What the story apps share (MIT): a text shown page by page, files that come with the app, and post that
-- arrives day by day. Used with kit and ui.lua.
local U = require('ui')
local W, H = kit.W, kit.H
local T = { size = 'medium' }
local LH = { small = 24, medium = 29, large = 37 }

-- the lines of a file in the app's own package
function T.lines(name)
  local out = {}
  local r = U.try(function() return ctx.package:open_text(name, { max_line_bytes = 2048 }) end)
  if type(r) == 'nil' or type(r) == 'string' then return out end
  pcall(function() for _ = 1, 6000 do local l = r:read_line(); if l == nil then break end; out[#out + 1] = l end end)
  pcall(function() r:close() end)
  return out
end
function T.fields(l) local f = {}; for x in (l .. '\t'):gmatch('([^\t]*)\t') do f[#f + 1] = x end return f end
-- a text file: one paragraph a line; a line that starts with a backslash goes on with the one before
-- part: only that part of a file whose parts are divided by a line with "="
function T.file(name, part)
  local o, n = {}, 1
  for _, l in ipairs(T.lines(name)) do if l == '=' then n = n + 1 elseif part and n ~= part then elseif l:sub(1, 1) == '\\' and #o > 0 then o[#o] = o[#o] .. l:sub(2) else o[#o + 1] = l end end
  return table.concat(o, '\n\n')
end

local laid = {}
local function lay(id, text, w)
  local k = id .. '/' .. T.size .. '/' .. w
  if laid.k ~= k or laid.t ~= text then
    local out = {}
    for p in (text .. '\n'):gmatch('([^\n]*)\n') do
      if p == '' then if #out > 0 and out[#out] ~= '' then out[#out + 1] = '' end
      else for _, l in ipairs(kit.wrap(p, T.size, w)) do out[#out + 1] = l end end
    end
    laid = { k = k, t = text, l = out }
  end
  return laid.l
end
-- text in pages under the title; o: y, bottom, frame, small (letter size that cannot change). Says whether this is the last page.
function T.page(gg, id, text, o)
  o = o or {}
  local y, bottom = o.y or 84, o.bottom or 724
  local keep = T.size; if o.small then T.size = 'small' end
  local pad = o.frame and 36 or 24
  local list, lh = lay(id, text, W - 2 * pad), LH[T.size]
  local fits = (bottom - y) // lh
  local per = #list <= fits and fits or (bottom - 50 - y) // lh
  if o.frame then gg:rect(14, y - 12, W - 28, bottom - y + 6 - (#list <= fits and 0 or 44), { line_width = 2 }) end
  local pages = math.max(1, (#list + per - 1) // per)
  local a, b = U.pager(gg, id, #list, per, bottom - 38)
  for k = a, b do if list[k] ~= '' then U.text(gg, pad, y + (k - a) * lh, list[k], T.size) end end
  if pages > 1 then
    U.hit(0, y, W // 3, bottom - 54 - y, function() U.page[id] = math.max(1, (U.page[id] or 1) - 1) end)
    U.hit(W // 3, y, W - W // 3, bottom - 54 - y, function() U.page[id] = math.min(pages, (U.page[id] or 1) + 1) end)
  end
  local font = T.size; T.size = keep
  return (U.page[id] or 1) >= pages, y + (b - a + 1) * LH[font]
end
function T.bigger() T.size = T.size == 'large' and 'medium' or 'large'; kit.write('size.txt', T.size); laid = {} end
function T.load_size() local s = kit.read('size.txt'); if s == 'large' or s == 'medium' then T.size = s end end

-- an envelope with a stamp and a postmark
function T.envelope(gg, x, y, w, h, to, mark, open)
  gg:rect(x, y, w, h, { line_width = 3, radius = 6 })
  if open then gg:polyline({ x + 3, y + 3, x + w // 2, y + h // 2, x + w - 3, y + 3 }, { line_width = 2 })
  else
    gg:rect(x + w - 74, y + 16, 56, 66, { line_width = 2 }); gg:rect(x + w - 68, y + 22, 44, 54, { line_width = 1 })
    gg:circle(x + w - 46, y + 44, 12, { fill = true }); gg:rect(x + w - 58, y + 60, 24, 8, { fill = true })
    gg:circle(x + w - 104, y + 52, 30, { line_width = 2 }); gg:circle(x + w - 104, y + 52, 24, { line_width = 1 })
    if mark then U.center(gg, x + w - 134, 60, y + 41, mark) end
    for i = 0, 2 do gg:line(x + w - 74, y + 40 + i * 10, x + w - 20, y + 36 + i * 10, { line_width = 2 }) end
  end
  if to then
    local ls = kit.wrap(to, 'medium', w - 60)
    for i = 1, math.min(3, #ls) do U.text(gg, x + 28, y + h - 24 - (math.min(3, #ls) - i + 1) * 30, ls[i], 'medium') end
  end
end

------------------------------------------------------------------ post that arrives by the day

-- o: title, intro, items { { at = days after the start, title, sub, mark, text = function() } }, one / many (what arrives),
-- starts { { label, function() return first day, step end, on } }, waiting(days), finished
function T.serial(o)
  local start, step, ahead, read, chose = nil, 1, false, {}, nil
  local S = {}
  local function save()
    local r = { { 'S', start or '', step, ahead and 1 or 0 } }
    for i in pairs(read) do r[#r + 1] = { 'R', i } end
    if chose then r[#r + 1] = { 'C', chose } end
    U.save('post.txt', r)
  end
  local function load()
    T.load_size(); start, step, ahead, read, chose = nil, 1, false, {}, nil
    for _, r in ipairs(U.rows('post.txt')) do
      if r[1] == 'S' then start, step, ahead = tonumber(r[2]), tonumber(r[3]) or 1, r[4] == '1'
      elseif r[1] == 'R' then read[tonumber(r[2]) or 0] = true
      elseif r[1] == 'C' then chose = tonumber(r[2]) end
    end
  end
  local function due(i) return start + o.items[i].at * step end
  local function here() local n, t = 0, U.today(); if not start then return 0 end
    if ahead then return #o.items end
    for i = 1, #o.items do if due(i) <= t then n = i else break end end return n end
  local function unread() for i = 1, here() do if not read[i] then return i end end end
  local function open(i) return function() U.page.item = 1; U.go('item', i) end end
  function S.home(gg)
    if not start then
      U.head(gg, o.title, o.sub)
      if o.scene then o.scene(U.pen(gg, 0, 82, 1)) end
      local y = U.para(gg, 24, o.scene and 250 or 100, W - 48, o.intro, 'medium') + (o.scene and 8 or 26)
      for _, s in ipairs(o.starts) do
        U.btn(gg, 40, y, W - 80, 58, s[1], function() start, step = s[2](); ahead, read = false, {}; save() end, { on = s[3] }); y = y + 70
      end
      return
    end
    local n, i, t = here(), unread(), U.today()
    local count = 0; for k = 1, n do if not read[k] then count = count + 1 end end
    U.head(gg, o.title, n == 0 and 'Nothing yet' or count == 0 and 'You are up to date' or U.n(count, o.one, o.many) .. ' to ' .. (o.verb or 'read'))
    if i then
      local it = o.items[i]
      if o.picture then o.picture(gg, it, i) else T.envelope(gg, 40, 130, W - 80, 230, it.title, it.mark) end
      U.hit(40, 130, W - 80, 230, open(i))
      U.para(gg, 40, 380, W - 80, it.sub or '', 'medium', 2)
      U.btn(gg, 40, 470, W - 80, 66, o.open or 'Open it', open(i), { on = true })
    elseif o.choice and n >= #o.items then
      if chose then U.para(gg, 24, 100, W - 48, o.choice.options[chose][2], 'medium', 18)
      else
        local y = U.para(gg, 24, 100, W - 48, o.choice.ask, 'medium') + 20
        for k, c in ipairs(o.choice.options) do U.btn(gg, 40, y, W - 80, 60, c[1], function() chose = k; save() end); y = y + 74 end
      end
    else
      if o.picture then o.picture(gg) else T.envelope(gg, 100, 160, W - 200, 170, nil, nil, true) end
      local text = n >= #o.items and o.finished or o.waiting(due(n + 1) - t, U.date(due(n + 1)))
      U.para(gg, 40, 370, W - 80, text, 'medium', 7)
    end
    if i and n < #o.items then U.para(gg, 40, 560, W - 80, 'The next ' .. o.one .. ' comes ' .. (due(n + 1) - t <= 1 and 'tomorrow' or 'on ' .. U.date(due(n + 1))) .. '.', 'small', 2) end
    gg:rect(40, 650, W - 80, 16, { line_width = 2 }); local done = 0; for _ in pairs(read) do done = done + 1 end
    if done > 0 then gg:rect(40, 650, math.max(6, (W - 80) * done // #o.items), 16, { fill = true }) end
    U.text(gg, 40, 674, done .. ' of ' .. #o.items .. (o.verb and '' or ' read'))
    U.bar(gg, { { 'Options', function() U.go('options') end }, { o.all or 'All so far', function() U.page.all = math.max(1, (math.max(1, (i or n)) + 7) // 8); U.go('all') end, { off = n == 0 } } })
  end
  function S.item(gg, i)
    local it = o.items[i]
    U.head(gg, it.title, it.sub)
    if S.text_of ~= i then S.text_of, S.text = i, it.text() end
    local last = T.page(gg, 'item', S.text)
    if last and not read[i] then read[i] = true; save() end
    local nx = last and i < here() and i + 1 or nil
    U.bar(gg, { { 'Put away', U.back }, { 'Aa', T.bigger }, { nx and 'Next' or 'To the end', function()
      if nx then U.page.item = 1; U.arg = nx else U.page.item = 999 end end, { on = nx ~= nil, off = last and not nx } } })
  end
  function S.all(gg)
    local n = here()
    U.head(gg, o.all or 'All so far', U.n(n, o.one, o.many))
    local a, b = U.pager(gg, 'all', n, 8, 678)
    for k = a, b do
      local y, it = 80 + (k - a) * 73, o.items[k]
      gg:rect(16, y, W - 32, 64, { line_width = read[k] and 1 or 3 })
      U.text(gg, 28, y + 7, U.fit(it.title, W - 60, 'medium'), 'medium'); U.text(gg, 28, y + 36, U.fit(it.sub or '', W - 60))
      U.hit(16, y, W - 32, 64, open(k))
    end
    U.bar(gg, { { 'Back', U.back } })
  end
  function S.options(gg)
    U.head(gg, 'Options')
    U.btn(gg, 24, 90, W - 48, 60, 'Letters: ' .. T.size, T.bigger)
    U.btn(gg, 24, 164, W - 48, 60, ahead and 'Back to one day at a time' or 'Read ahead', function()
      if ahead then ahead = false; save() else U.sure('Read ahead?', 'Everything that has not arrived yet opens now. You can go back to waiting at any time.', 'Open everything', function() ahead = true; save() end) end end)
    U.btn(gg, 24, 238, W - 48, 60, 'Start again', function() U.sure('Start again?', 'What you have read is forgotten, and you choose a new first day.', 'Start again', function() start, read, ahead, chose = nil, {}, false, nil; save(); U.home() end) end)
    if o.about then U.para(gg, 24, 330, W - 48, o.about, 'small') end
    U.bar(gg, { { 'Back', U.back } })
  end
  U.run(S, { load = load })
  if rawget(_G, '__TEST') then __TEST.api.here = here; __TEST.api.unread = unread; __TEST.api.items = function() return o.items end end
end
return T
