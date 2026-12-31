-- What the maker and home apps share (MIT): screens with Back, buttons, lists, typing, saving as
-- plain files, drawing with a finger, and pages to print. Used with kit (gamekit.lua).
local U = { page = {}, cur = 'home', arg = nil }
local W, H = kit.W, kit.H
U.W, U.H = W, H
U.BAR_Y = 736
local stack, hits, ERR = {}, {}, nil

function U.try(f, ...) local r = table.pack(pcall(f, ...)); if r[1] then return table.unpack(r, 2, r.n) end return nil end

------------------------------------------------------------------ days

local function civil(z)
  z = z + 719468
  local era = z // 146097
  local doe = z - era * 146097
  local yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
  local doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
  local mp = (5 * doy + 2) // 153
  local m = mp < 10 and mp + 3 or mp - 9
  return m <= 2 and yoe + era * 400 + 1 or yoe + era * 400, m, doy - (153 * mp + 2) // 5 + 1
end
local function days(y, m, d)
  y = m <= 2 and y - 1 or y
  local era = y // 400
  local yoe = y - era * 400
  local doy = (153 * ((m + 9) % 12) + 2) // 5 + d - 1
  return era * 146097 + yoe * 365 + yoe // 4 - yoe // 100 + doy - 719468
end
U.civil, U.days = civil, days
U.MON = { 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec' }
function U.now() return U.try(function() return ctx.clock:now() end) or {} end
function U.today() local n = U.now(); if n.year then return days(n.year, n.month, n.day) end; return n.local_sec and tonumber(n.local_sec) // 86400 or 20800 end
function U.date(day, year) local y, m, d = civil(day); return d .. ' ' .. U.MON[m] .. (year and (' ' .. y) or '') end
function U.ago(n) return n <= 0 and 'today' or n == 1 and 'yesterday' or n < 14 and (n .. ' days ago') or n < 60 and (n // 7 .. ' weeks ago') or (n // 30 .. ' months ago') end
function U.n(n, one, many) return n .. ' ' .. (n == 1 and one or many or (one .. 's')) end

------------------------------------------------------------------ files: rows of fields, tab-separated

local function esc(s) return (tostring(s == nil and '' or s):gsub('\\', '\\\\'):gsub('\t', '\\t'):gsub('\r', ''):gsub('\n', '\\n')) end
local function unesc(s) return (s:gsub('\\(.)', function(c) return c == 'n' and '\n' or c == 't' and '\t' or c end)) end
function U.rows(name)
  local out = {}
  for l in (kit.read(name) or ''):gmatch('[^\n]+') do
    local f = {}
    for x in (l .. '\t'):gmatch('([^\t]*)\t') do f[#f + 1] = unesc(x) end
    out[#out + 1] = f
  end
  return out
end
function U.save(name, rows)
  local o = {}
  for i, r in ipairs(rows) do
    local f = {}
    for k = 1, r.n or #r do f[k] = esc(r[k]) end
    o[i] = table.concat(f, '\t')
  end
  kit.write(name, table.concat(o, '\n'))
end
function U.remove(name) pcall(function() ctx.storage:remove(name) end) end
-- the folder that shows on a computer: AppFiles/<app>
function U.files(ext)
  local out = {}
  for _, f in ipairs(U.try(function() return ctx.files:list() end) or {}) do
    local n = type(f) == 'table' and f.name or f
    if type(n) == 'string' then for _, e in ipairs(ext) do if n:lower():sub(-#e - 1) == '.' .. e then out[#out + 1] = n end end end
  end
  table.sort(out)
  return out
end
function U.fread(name)
  local parts, off = {}, 0
  for _ = 1, 16 do
    local s = U.try(function() return ctx.files:read(name, off, 65536) end)
    if type(s) ~= 'string' or s == '' then break end
    parts[#parts + 1] = s; off = off + #s
    if #s ~= 65536 then break end
  end
  return (table.concat(parts):gsub('^\239\187\191', ''):gsub('\r', ''))
end
function U.fwrite(name, s) local ok, r = pcall(function() return ctx.files:write(name, s) end); return ok and r and true or false end
function U.safe(s) s = tostring(s):gsub('[^%w %-_]', ''):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', ''); return s ~= '' and s:sub(1, 40) or 'Untitled' end
function U.folder(app) return (kit.files_dir('AppFiles/' .. app)) end

------------------------------------------------------------------ screens

function U.refresh() kit.refresh() end
function U.go(name, arg) stack[#stack + 1] = { U.cur, U.arg }; U.cur, U.arg = name, arg; if U.enter then U.enter(name) end end
function U.back()
  local s = table.remove(stack)
  if U.leave then U.leave(U.cur) end
  if not s then return false end
  U.cur, U.arg = s[1], s[2]
  if U.inked then U.inked = nil; pcall(function() ctx:invalidate('full') end) end      -- clears what a drawing left in the e-ink
  return true
end
function U.home() stack = {}; U.cur, U.arg = 'home', nil end
function U.hit(x, y, w, h, fn) hits[#hits + 1] = { x, y, w, h, fn } end
function U.text(gg, x, y, s, f) gg:text(x, y, s, { font = kit.font(f or 'small') }) end
function U.right(gg, x, y, s, f) gg:text(x - kit.width(kit.font(f or 'small'), s), y, s, { font = kit.font(f or 'small') }) end
function U.center(gg, x, w, y, s, f) gg:text(x + (w - kit.width(kit.font(f or 'small'), s)) // 2, y, s, { font = kit.font(f or 'small') }) end
function U.fit(s, w, f)
  s = tostring(s)
  if kit.width(kit.font(f or 'small'), s) <= w then return s end
  while #s > 1 and kit.width(kit.font(f or 'small'), s .. '...') > w do s = kit.drop_last(s) end
  return s .. '...'
end
function U.para(gg, x, y, w, s, f, max)
  local n = 0
  local lh = ({ small = 24, medium = 29, large = 37 })[f or 'small']
  for p in (tostring(s) .. '\n'):gmatch('([^\n]*)\n') do
    local ls = p == '' and { '' } or kit.wrap(p, f or 'small', w)
    for _, l in ipairs(ls) do
      n = n + 1
      if max and n > max then return y end
      if gg then U.text(gg, x, y, l, f) end
      y = y + lh
    end
  end
  return y
end
-- the biggest letters that fit a box: the reader's own font when it can be any size, else its largest letters
function U.big(s, w, h, sizes)
  for _, px in ipairs(sizes) do
    local f = U.try(function() return ctx.fonts:size(px) end)
    local lh = f and tonumber(f.line_height) or 0
    if lh > 32 then
      local r = kit.wrap(s, px, w)
      local ok = #r * (lh + 6) <= h
      for _, l in ipairs(r) do if kit.width(kit.font(px), l) > w then ok = false end end
      if ok then return px, r, lh + 6 end
    end
  end
  return 'large', kit.wrap(s, 'large', w), 37
end
function U.head(gg, title, sub)
  U.chrome = true
  local first = title == rawget(_G, '__ICON')                      -- on the first screen the app's icon stands beside both lines
  local inner = not first and #stack > 0
  local x = (first or inner) and 60 or 14
  local room = W - 14 - x - ((first or not inner) and 48 or 0)
  local f = kit.width(kit.font('large'), title) <= room and 'large' or 'medium'
  U.text(gg, first and 14 or x, f == 'large' and 10 or 14, U.fit(title, room, f), f)
  if sub then U.text(gg, x, 44, U.fit(sub, room)) end
  if inner then                                                    -- the way back is always in the same corner
    gg:circle(32, 36, 20, { line_width = 2 }); gg:polyline({ 36, 27, 27, 36, 36, 45 }, { line_width = 4 })
    U.hit(0, 0, 58, 70, U.back)
  end
  gg:line(12, 68, W - 13, 68, { line_width = 2 })
  U.headed = first or U.cur == 'home' and #stack == 0; U.chrome = false
end
-- the question mark on the first page: what the app does, in three lines
local function help_mark(gg)
  local lines = rawget(_G, '__HELP')
  if not lines or U.cur ~= 'home' or not U.headed then return end
  for _, h in ipairs(hits) do if h[1] + h[3] > 424 and h[2] < 58 and h[1] < 472 then return end end
  gg:circle(447, 34, 17, { line_width = 2 }); U.center(gg, 430, 35, 24, '?')
  U.hit(420, 0, 60, 66, function()
    local l = {}
    for i, s in ipairs(lines) do l[i] = i .. '.  ' .. s end
    kit.show({ title = 'How it works', lines = l, rows = { { { 'Got it', kit.close } } }, cancel = kit.close })
  end)
end
-- opts: font, on (chosen), off (cannot be used now)
function U.btn(gg, x, y, w, h, label, fn, o)
  o = o or {}
  local was = U.chrome; U.chrome = true
  local lw = o.on and 4 or 2
  gg:rect(x, y, w, h, { line_width = lw })
  local f = o.font or 'medium'
  if f == 'medium' and kit.width(kit.font(f), label) > w - 12 then f = 'small' end
  local s = o.off and ('(' .. label .. ')') or label
  U.center(gg, x, w, y + (h - kit.line_h(f)) // 2, s, f)
  U.chrome = was
  if fn and not o.off then U.hit(x, y, w, h, fn) end
end
function U.bar(gg, list)
  local n, gap = #list, 8
  local w = (W - 24 - (n - 1) * gap) // n
  for i, b in ipairs(list) do U.btn(gg, 12 + (i - 1) * (w + gap), U.BAR_Y, w, 54, b[1], b[2], b[3]) end
end
-- a page of a list; draws "1 / 3" with arrows at y; returns the first and the last index
function U.pager(gg, key, n, per, y)
  local pages = math.max(1, (n + per - 1) // per)
  local p = math.max(1, math.min(pages, U.page[key] or 1))
  U.page[key], U.turning = p, pages > 1 and { key, pages } or nil
  if pages > 1 and y then
    U.btn(gg, 12, y, 90, 42, '<', function() U.page[key] = math.max(1, p - 1) end)
    U.center(gg, 110, W - 220, y + 11, p .. ' / ' .. pages)
    U.btn(gg, W - 102, y, 90, 42, '>', function() U.page[key] = math.min(pages, p + 1) end)
  end
  return (p - 1) * per + 1, math.min(n, p * per)
end
function U.say(title, text) kit.show({ title = title, lines = text and { text } or nil, rows = { { { 'Close', kit.close } } }, cancel = kit.close }) end
function U.sure(title, text, yes, fn)
  kit.show({ title = title, lines = text and { text } or nil, rows = { { { yes, function() kit.close(); fn() end }, { 'Cancel', kit.close } } }, cancel = kit.close })
end
function U.menu(title, items)
  local rows = {}
  for _, i in ipairs(items) do rows[#rows + 1] = { { i[1], function() kit.close(); i[2]() end } } end
  rows[#rows + 1] = { { 'Close', kit.close } }
  kit.show({ title = title, rows = rows, cancel = kit.close })
end

-- a first page (a picture, a few words, a button) set in the middle of the room it has, whatever its height
function U.mid(gg, fn, top, bottom)
  local rec, lo, hi = {}, 9999, 0
  local function seen(a, b) if a < lo then lo = a end; if b > hi then hi = b end end
  local P = {}
  function P:clear() end
  function P:rect(x, y, w, h, o) rec[#rec + 1] = { 'rect', x, y, w, h, o }; seen(y, y + h) end
  function P:circle(x, y, r, o) rec[#rec + 1] = { 'circle', x, y, r, o }; seen(y - r, y + r) end
  function P:text(x, y, t, o) rec[#rec + 1] = { 'text', x, y, t, o }; seen(y, y + 26) end
  function P:image(i, x, y, o) rec[#rec + 1] = { 'image', i, x, y, o }; seen(y, y + (o and o.h or 40)) end
  function P:line(x, y, x2, y2, o) rec[#rec + 1] = { 'line', x, y, x2, y2, o }; seen(math.min(y, y2), math.max(y, y2)) end
  local function many(k) return function(_, p, o) rec[#rec + 1] = { k, p, o }; for i = 2, #p, 2 do seen(p[i], p[i]) end end end
  P.polyline, P.polygon = many('polyline'), many('polygon')
  local n = #hits
  for k, f in pairs(P) do P[k] = function(...) f(...); if rec[#rec] then rec[#rec].ui = U.chrome end end end
  fn(P)
  top, bottom = top or 74, bottom or U.BAR_Y - 12
  local d = math.floor(top + math.max(0, bottom - top - (hi - lo)) * 0.42 - lo)
  for i = n + 1, #hits do hits[i][2] = hits[i][2] + d end
  local was = U.chrome
  for _, c in ipairs(rec) do
    local k = c[1]
    U.chrome = c.ui
    if k == 'line' then gg:line(c[2], c[3] + d, c[4], c[5] + d, c[6] or {})
    elseif k == 'image' then gg:image(c[2], c[3], c[4] + d, c[5])
    elseif k == 'polyline' or k == 'polygon' then local q = {}; for i = 1, #c[2], 2 do q[i] = c[2][i]; q[i + 1] = c[2][i + 1] + d end; gg[k](gg, q, c[3] or {})
    elseif k == 'rect' then gg:rect(c[2], c[3] + d, c[4], c[5], c[6] or {})
    else gg[k](gg, c[2], c[3] + d, c[4], c[5] or {}) end
  end
  U.chrome = was
end

------------------------------------------------------------------ typing

function U.ask(title, text, fn, max)
  local ok = pcall(function()
    ctx.input:text({ title = title, text = text or '', max_bytes = max or 120 }, function(_, s)
      if s then fn((s:gsub('^%s+', ''):gsub('%s+$', ''))) end
      kit.refresh()
    end)
  end)
  if not ok then U.say('The keyboard could not open') end
end
-- several lines: the reader's keyboard below, the text above it
local ed = nil
function U.write(title, text, fn, max)
  ed = { title = title, text = text or '', fn = fn }
  local e = ed
  local ok, k = pcall(function()
    return ctx.input:edit({ rect = { x = 12, y = 104, w = W - 24, h = 250 }, text = e.text, max_chars = max or 1500, multiline = true, enter = 'newline', placeholder = 'Write here',
      on_change = function(_, t) e.text = t; kit.refresh() end,
      on_end = function(_, t) if ed == e then e.kb = nil; e.text = t or e.text; ed = nil; e.fn(e.text); kit.refresh() end end })
  end)
  if ok and k then e.kb = k else ed = nil; U.ask(title, text, fn, max) end
end
local function done_edit(keep)                                  -- Back keeps the words too: only Cancel drops them
  local e = ed; ed = nil
  if e.kb then local t = U.try(function() return e.kb:close() end); if type(t) == 'string' then e.text = t end end
  if keep then e.fn(e.text) end
end
local function draw_edit(gg)
  U.text(gg, 14, 14, U.fit(ed.title, 220, 'medium'), 'medium')
  U.btn(gg, W - 212, 10, 96, 48, 'Cancel', function() done_edit(false) end); U.btn(gg, W - 108, 10, 96, 48, 'Save', function() done_edit(true) end, { on = true })
  U.text(gg, 14, 70, 'Enter starts a new line.')
end

------------------------------------------------------------------ drawing with a finger

-- strokes: { w = 3, k = nil, x1, y1, x2, y2, ... } in the pad's own units; k: 'h' shading, 'o' white (paints over)
function U.pad(o) o.strokes = o.strokes or {}; o.pen = o.pen or 3; o.past, o.future = {}, {}; return o end          -- x, y, w, h, strokes, pen (0: eraser), kind, shape, changed
-- shading: slanted lines, close together, as wide as the pen
local function hatch(gg, st, x, y, s)
  local r, p, side, left = st.w * s / 2, {}, 1, 0
  local gap = math.max(3, 5 * s)
  local function put(px, py)
    p[#p + 1] = x + math.floor(px * s + side * r + 0.5); p[#p + 1] = y + math.floor(py * s - side * r + 0.5); side = -side
    if #p >= 120 then gg:polyline(p, { line_width = math.max(1, math.floor(1.6 * s + 0.5)) }); p = { p[#p - 1], p[#p] } end
  end
  put(st[1], st[2]); put(st[1], st[2])
  for i = 1, #st - 3, 2 do
    local dx, dy = st[i + 2] - st[i], st[i + 3] - st[i + 1]
    local d = math.sqrt(dx * dx + dy * dy) * s
    local at = gap - left
    while at <= d and d > 0 do put(st[i] + dx * at / d, st[i + 1] + dy * at / d); at = at + gap end
    left = d - (at - gap)
  end
  if #p >= 4 then gg:polyline(p, { line_width = math.max(1, math.floor(1.6 * s + 0.5)) }) end
end
-- about how many draw commands a stroke takes
function U.cost(st)
  if st.k ~= 'h' then return 1 + #st // 120 end
  local d = 0
  for i = 1, #st - 3, 2 do d = d + math.max(math.abs(st[i + 2] - st[i]), math.abs(st[i + 3] - st[i + 1])) end
  return 1 + d // 200
end
function U.draw_strokes(gg, list, x, y, s)
  s = s or 1
  for _, st in ipairs(list) do
    local lw = math.max(1, math.floor(st.w * s + 0.5))
    local white = st.k == 'o' and 0 or nil
    if st == U.skip then                                       -- the line under the finger is drawn by itself
    elseif st.k == 'h' then hatch(gg, st, x, y, s)
    elseif #st == 2 then gg:circle(x + math.floor(st[1] * s), y + math.floor(st[2] * s), math.max(1, math.ceil(lw / 2)), { fill = true, color = white })
    else
      local skip = s < 0.4 and #st > 160 and 4 or 2
      local p = {}
      for i = 1, #st, skip do
        p[#p + 1] = x + math.floor(st[i] * s); p[#p + 1] = y + math.floor(st[i + 1] * s)
        if #p >= 120 then gg:polyline(p, { line_width = lw, color = white }); p = { p[#p - 1], p[#p] } end
      end
      if #p == 2 or skip == 4 then p[#p + 1] = x + math.floor(st[#st - 1] * s); p[#p + 1] = y + math.floor(st[#st] * s) end
      if #p >= 4 then gg:polyline(p, { line_width = lw, color = white }) end
    end
  end
end
-- leave out the points that lie within tol of the line between their neighbours
function U.simplify(p, tol)
  local n = #p // 2
  if n < 3 then return p end
  local keep, todo = { [1] = true, [n] = true }, { 1, n }
  while #todo > 0 do
    local b, a = table.remove(todo), table.remove(todo)
    local ax, ay = p[a * 2 - 1], p[a * 2]
    local dx, dy = p[b * 2 - 1] - ax, p[b * 2] - ay
    local l = dx * dx + dy * dy
    local far, at = tol * tol, nil
    for i = a + 1, b - 1 do
      local ux, uy = p[i * 2 - 1] - ax, p[i * 2] - ay
      local t = l > 0 and math.max(0, math.min(1, (ux * dx + uy * dy) / l)) or 0
      ux, uy = ux - t * dx, uy - t * dy
      local d = ux * ux + uy * uy
      if d > far then far, at = d, i end
    end
    if at then keep[at] = true; todo[#todo + 1] = a; todo[#todo + 1] = at; todo[#todo + 1] = at; todo[#todo + 1] = b end
  end
  local o = { w = p.w, k = p.k }
  for i = 1, n do if keep[i] then o[#o + 1] = p[i * 2 - 1]; o[#o + 1] = p[i * 2] end end
  return o
end
-- A finger's line comes as a few points, sometimes far apart: a curve goes through all of them. Only a sharp turn that
-- was seen closely (short steps on both sides), or a turn right back, stays a corner.
function U.smooth(p, tol)
  local n = #p // 2
  if n < 3 then return p end
  local function at(i) return p[i * 2 - 1], p[i * 2] end
  local len, d = {}, {}                                          -- how far apart the points are (square root: even curves whatever the gaps)
  for i = 1, n - 1 do local x1, y1 = at(i); local x2, y2 = at(i + 1); len[i] = math.max(1, math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)); d[i] = math.sqrt(len[i]) end
  -- a hole: the reader looked away between i and i + 1, while it saw the points before (or after) it closely
  local function hole(i, near) return len[i] > 24 and near >= 1 and near < n and len[i] > 2.5 * len[near] end
  local function corner(i)
    if i <= 1 or i >= n then return true end
    if hole(i, i - 1) or hole(i - 1, i) then return false end
    local ax, ay = at(i - 1); local bx, by = at(i); local cx, cy = at(i + 1)
    local c = ((bx - ax) * (cx - bx) + (by - ay) * (cy - by)) / (len[i - 1] * len[i])
    return c < -0.6 or c < 0.25 and len[i - 1] < 40 and len[i] < 40
  end
  -- across a hole the line goes on the way it was going, and comes back the way it is seen again: an arc
  local function arc(i, ax, ay, bx, by)
    local ux, uy, x1, y1 = bx - ax, by - ay, at(i)
    local x2, y2 = at(i + 1)
    local l = math.max(1, math.sqrt(ux * ux + uy * uy))
    local c = (ux * (x2 - x1) + uy * (y2 - y1)) / (l * len[i])
    local m = len[i] * math.min(2, 2 / (1 + math.max(0, c)))
    return ux / l * m, uy / l * m
  end
  local o = { w = p.w, k = p.k, p[1], p[2] }
  for i = 1, n - 1 do
    local x1, y1 = at(i); local x2, y2 = at(i + 1)
    local mx1, my1, mx2, my2 = x2 - x1, y2 - y1, x2 - x1, y2 - y1   -- the direction at both ends
    local c1, c2 = corner(i), corner(i + 1)
    if hole(i, i - 1) then local a = math.max(1, i - 2); local ax, ay = at(a); mx1, my1 = arc(i, ax, ay, x1, y1)
    elseif not c1 then
      local x0, y0 = at(i - 1); local a, b = d[i - 1], d[i]
      if hole(i - 1, i) then mx1, my1 = x2 - x1, y2 - y1
      else mx1 = ((x1 - x0) / a - (x2 - x0) / (a + b) + (x2 - x1) / b) * b; my1 = ((y1 - y0) / a - (y2 - y0) / (a + b) + (y2 - y1) / b) * b end
    end
    if hole(i, i + 1) then local b = math.min(n, i + 3); local bx, by = at(b); mx2, my2 = arc(i, x2, y2, bx, by)
    elseif not c2 then
      local x3, y3 = at(i + 2); local b, c = d[i], d[i + 1]
      if not hole(i + 1, i) then mx2 = ((x2 - x1) / b - (x3 - x1) / (b + c) + (x3 - x2) / c) * b; my2 = ((y2 - y1) / b - (y3 - y1) / (b + c) + (y3 - y2) / c) * b end
    end
    if c1 and not c2 then mx1, my1 = (3 * (x2 - x1) - mx2) / 2, (3 * (y2 - y1) - my2) / 2      -- the first and last pieces bend too
    elseif c2 and not c1 then mx2, my2 = (3 * (x2 - x1) - mx1) / 2, (3 * (y2 - y1) - my1) / 2 end
    local k = math.max(1, math.min(24, math.max(math.abs(x2 - x1), math.abs(y2 - y1)) // 6))
    for j = 1, k do
      local t = j / k; local t2, t3 = t * t, t * t * t
      local h1, h2, h3, h4 = 2 * t3 - 3 * t2 + 1, t3 - 2 * t2 + t, -2 * t3 + 3 * t2, t3 - t2
      o[#o + 1] = math.floor(h1 * x1 + h2 * mx1 + h3 * x2 + h4 * mx2 + 0.5); o[#o + 1] = math.floor(h1 * y1 + h2 * my1 + h3 * y2 + h4 * my2 + 0.5)
    end
  end
  return U.simplify(o, tol or 0.8)
end
-- How often the screen is drawn while a finger moves. The reader does not look at the finger while it draws: every screen
-- costs points of the line. So the first one waits a little, and when the finger's points come with a hole after a screen,
-- the next screens come further apart (about five times as long as the hole). The line itself loses nothing: it is a curve.
local pace = { wait = 120, at = 0, asked = nil }
function U.pace_start() pace.at, pace.asked, pace.t = kit.now_ms() or 0, nil, nil end
function U.pace(ev)                                              -- true: draw now
  local now = kit.now_ms()
  if not now then return true end
  local t = tonumber(ev and ev.time_ms) or now
  if pace.asked then
    local hole = t - pace.asked
    if hole >= 0 and hole < 1500 then pace.wait = math.max(120, math.min(1500, (pace.wait + math.max(0, hole - 30) * 5) // 2)) end
    pace.asked = nil
    pace.at = now
  end
  local x, y, slow = ev and ev.x or 0, ev and ev.y or 0, false     -- a finger that hardly moves misses nothing
  if pace.t and t - pace.t >= 60 then slow = math.abs(x - pace.x) + math.abs(y - pace.y) < 5; pace.x, pace.y, pace.t = x, y, t
  elseif not pace.t then pace.x, pace.y, pace.t = x, y, t end
  if now - pace.at >= 0 and now - pace.at < (slow and math.min(200, pace.wait) or pace.wait) then return false end
  pace.at, pace.asked = now, t
  return true
end
-- rub out near (x, y): same(px, py) gives where a point of a line shows; r: how wide the eraser is
function U.rub(pad, x, y, r, same)
  local out, hit = {}, false
  for _, st in ipairs(pad.strokes) do
    local rr = (r + st.w / 2) ^ 2
    local function near(px, py) if same then px, py = same(px, py) end; return (px - x) ^ 2 + (py - y) ^ 2 <= rr end
    if #st == 2 then if near(st[1], st[2]) then hit = true else out[#out + 1] = st end
    else
      local piece, cut = { w = st.w, k = st.k, st[1], st[2] }, false
      local parts = {}
      for i = 1, #st - 3, 2 do
        local ax, ay, bx, by = st[i], st[i + 1], st[i + 2], st[i + 3]
        local n = math.max(1, math.floor(math.max(math.abs(bx - ax), math.abs(by - ay)) / 7 + 0.5))
        for k = 0, n - 1 do
          local x1, y1 = math.floor(ax + (bx - ax) * k / n + 0.5), math.floor(ay + (by - ay) * k / n + 0.5)
          local x2, y2 = math.floor(ax + (bx - ax) * (k + 1) / n + 0.5), math.floor(ay + (by - ay) * (k + 1) / n + 0.5)
          if near((x1 + x2) / 2, (y1 + y2) / 2) then
            cut = true
            if #piece >= 4 then parts[#parts + 1] = piece end
            piece = { w = st.w, k = st.k, x2, y2 }
          else piece[#piece + 1] = x2; piece[#piece + 1] = y2 end
        end
      end
      if #piece >= 4 then parts[#parts + 1] = piece end
      if cut then hit = true; for _, q in ipairs(parts) do out[#out + 1] = U.simplify(q, 0.6) end else out[#out + 1] = st end
    end
  end
  if hit then pad.strokes = out end
  return hit
end
local function erase(pad, x, y) if U.rub(pad, x, y, 14) then pad.dirty = true end end
local function step(pad, from, to)
  local t = table.remove(pad[from]); if not t then return end
  pad[to][#pad[to] + 1] = pad.strokes; pad.strokes = t; pad.before = pad.past[#pad.past]
  if pad.changed then pad.changed() end
end
function U.pad_undo(pad) step(pad, 'past', 'future') end
function U.pad_redo(pad) step(pad, 'future', 'past') end
local function remember(pad, old)
  pad.past[#pad.past + 1] = old; if #pad.past > 20 then table.remove(pad.past, 1) end
  pad.before, pad.future = old, {}
end
function U.pad_clear(pad) if #pad.strokes > 0 then remember(pad, pad.strokes); pad.strokes = {}; if pad.changed then pad.changed() end end end
-- a line, a box or a circle from where the finger went down to where it is
function U.shape(kind, s, x, y)
  s.x0, s.y0 = s.x0 or s[1], s.y0 or s[2]
  local x0, y0 = s.x0, s.y0
  for i = #s, 3, -1 do s[i] = nil end
  s[1], s[2] = x0, y0
  if math.abs(x - x0) + math.abs(y - y0) < 6 then return end      -- a tap leaves a dot
  if kind == 'line' then s[3], s[4] = x, y
  elseif kind == 'box' then s[3], s[4], s[5], s[6], s[7], s[8], s[9], s[10] = x, y0, x, y, x0, y, x0, y0
  else
    local cx, cy, rx, ry = x0 + x, y0 + y, x - x0, y - y0
    local n = math.max(12, math.min(48, (math.abs(rx) + math.abs(ry)) // 8))
    for i = 0, n do local a = i * 2 * math.pi / n; s[i * 2 + 1], s[i * 2 + 2] = math.floor((cx + rx * math.cos(a)) / 2 + 0.5), math.floor((cy + ry * math.sin(a)) / 2 + 0.5) end
  end
end
local function copy(t) local o = {}; for i, v in ipairs(t) do o[i] = v end return o end
-- true when the finger is drawing
function U.pad_input(pad, ev)
  local x, y, ph = math.floor((ev.x or 0) - pad.x), math.floor((ev.y or 0) - pad.y), ev.phase
  local inside = x >= 0 and y >= 0 and x < pad.w and y < pad.h
  if ph == 'down' then
    if not inside then return false end
    pad.live, pad.old, pad.dirty = pad.pen == 0 and 'erase' or { w = pad.pen, k = pad.kind, x, y }, copy(pad.strokes), false
    if pad.live == 'erase' then erase(pad, x, y)
    else U.quick(pad.live, function(gg)                          -- the line as it will stay: a curve, not the raw points
      local raw = pad.live; if type(raw) ~= 'table' then return end
      if not pad.shape then pad.live = U.smooth(raw) end
      pcall(pad.show or function(g) U.draw_strokes(g, { pad.live }, pad.x, pad.y) end, gg)
      pad.live = raw end) end
    return true
  end
  if not pad.live then return false end
  x, y = math.max(0, math.min(pad.w - 1, x)), math.max(0, math.min(pad.h - 1, y))
  if ph == 'move' or ph == 'hold' or ph == 'up' then
    if pad.live == 'erase' then erase(pad, x, y)
    else
      local s = pad.live
      if pad.shape then U.shape(pad.shape, s, x, y)
      elseif math.abs(x - s[#s - 1]) + math.abs(y - s[#s]) >= 3 then s[#s + 1] = x; s[#s + 1] = y end
    end
  end
  if ph == 'up' then
    U.inked = true
    if pad.live ~= 'erase' then
      local s = pad.shape and pad.live or U.smooth(pad.live); s.x0, s.y0 = nil, nil
      for i = 1, #s, 2 do s[i] = math.max(0, math.min(pad.w - 1, s[i])); s[i + 1] = math.max(0, math.min(pad.h - 1, s[i + 1])) end
      pad.strokes[#pad.strokes + 1] = s; pad.dirty = true end
    if type(pad.live) == 'table' then U.commit() end
    pad.live = nil; U.quick(nil)
    if pad.dirty then remember(pad, pad.old); if pad.changed then U.soon(pad.changed) end end
  end
  return true
end
function U.draw_pad(gg, pad)
  gg:rect(pad.x - 3, pad.y - 3, pad.w + 6, pad.h + 6, { line_width = 2, radius = 2 })
  U.draw_strokes(gg, pad.strokes, pad.x, pad.y)
  if type(pad.live) == 'table' then U.draw_strokes(gg, { pad.live }, pad.x, pad.y) end
end
function U.strokes_text(list) local o = {}; for i, s in ipairs(list) do o[i] = s.w .. (s.k or '') .. ':' .. table.concat(s, ' ') end return table.concat(o, ';') end
function U.text_strokes(t)
  local out = {}
  for w, k, p in (t or ''):gmatch('([%d.]+)(%a?):([%d%- ]+)') do
    local s = { w = tonumber(w), k = k ~= '' and k or nil }
    for n in p:gmatch('%-?%d+') do s[#s + 1] = tonumber(n) end
    if #s >= 2 and #s % 2 == 0 then out[#out + 1] = s end
  end
  return out
end

-- one row of pens: three sizes, the eraser, Tools and Undo. o: y, h, sizes, on (false: another tool is in use), pick (called when a
-- pen is chosen), plain (no shading or white), rub = false (no eraser), undo, redo, clear, can_undo, can_redo
local NAMES = { line = 'Line', box = 'Box', circle = 'Circle' }
function U.pen_row(gg, pad, o)
  local sz, on = o.sizes or { 2, 4, 9 }, o.on ~= false
  local function choose(pen, kind) pad.pen, pad.kind = pen, kind; if o.pick then o.pick(pen) end end
  local usual = not pad.kind and (pad.pen == sz[1] or pad.pen == sz[2] or pad.pen == sz[3])
  local undo, can = o.undo or function() U.pad_undo(pad) end, o.can_undo; if can == nil then can = pad.before ~= nil end
  local list = { { 'Fine', sz[1] }, { 'Pen', sz[2] }, { 'Brush', sz[3] } }
  if o.rub ~= false then list[4] = { 'Eraser', 0 } end
  local w = (W - 24 - (#list + 1) * 5) // (#list + 2)
  local x = 12
  for _, b in ipairs(list) do U.btn(gg, x, o.y, w, o.h, b[1], function() choose(b[2]) end, { on = on and not pad.kind and pad.pen == b[2], font = 'small' }); x = x + w + 5 end
  local now = pad.kind == 'h' and 'Shade' or pad.kind == 'o' and 'White' or pad.pen ~= 0 and not usual and 'Marker' or pad.pen ~= 0 and NAMES[pad.shape] or 'Tools'
  U.btn(gg, x, o.y, w, o.h, now, function()
    local function row(...) local r = {}; for _, b in ipairs({ ... }) do r[#r + 1] = { b[1], function() kit.close(); b[2]() end, b[3] } end return r end
    local function kind(name, pen, k) return { name, function() choose(pen, k) end } end
    local function shape(name, v) return { name, function() pad.shape = v; if pad.pen == 0 then choose(sz[2]) elseif o.pick then o.pick(pad.pen) end end } end
    local can_redo = o.can_redo; if can_redo == nil then can_redo = pad.future ~= nil and #pad.future > 0 end
    local rows = { o.plain and row(kind('Marker', 18)) or row(kind('Marker', 18), kind('Shade', 22, 'h'), kind('White', 14, 'o')), row(shape('Freehand', nil), shape('Straight line', 'line')), row(shape('Box', 'box'), shape('Circle', 'circle')) }
    local last = {}
    if o.redo or pad.future then last[1] = { 'Redo', o.redo or function() U.pad_redo(pad) end, can_redo } end
    if o.clear then last[#last + 1] = { 'Clear all', o.clear, #pad.strokes > 0 } end
    if #last > 0 then rows[#rows + 1] = row(table.unpack(last)) end
    rows[#rows + 1] = { { 'Close', kit.close } }
    kit.show({ title = 'Pens and shapes', lines = { 'Now: ' .. (pad.kind == 'h' and 'shade' or pad.kind == 'o' and 'white' or pad.pen == 0 and 'eraser' or pad.pen == sz[1] and 'fine' or pad.pen == sz[2] and 'pen' or pad.pen == sz[3] and 'brush' or 'marker') .. ', ' .. (pad.shape and NAMES[pad.shape]:lower() or 'freehand') }, rows = rows, cancel = kit.close })
  end, { on = on and (now ~= 'Tools'), font = 'small' }); x = x + w + 5
  U.btn(gg, x, o.y, w, o.h, 'Undo', undo, { off = not can, font = 'small' })
end

------------------------------------------------------------------ shapes that scale (small pictures)

function U.pen(g, x, y, s)
  local function n(v) return math.floor(v * s + 0.5) end
  local function lw(v) return math.max(1, math.floor((v or 2) * math.max(s, 0.5) + 0.5)) end
  local function pts(p) local o = {}; for i = 1, #p, 2 do o[i] = x + n(p[i]); o[i + 1] = y + n(p[i + 1]) end return o end
  local d = {}
  function d.poly(p) g:polygon(pts(p), { fill = true }) end
  function d.white(p, w) g:polygon(pts(p), { fill = true, color = 0 }); local q = copy(p); q[#q + 1] = p[1]; q[#q + 1] = p[2]; g:polyline(pts(q), { line_width = lw(w) }) end
  function d.line(p, w) g:polyline(pts(p), { line_width = lw(w) }) end
  function d.dot(cx, cy, r) g:circle(x + n(cx), y + n(cy), math.max(1, n(r)), { fill = true }) end
  function d.hollow(cx, cy, r) g:circle(x + n(cx), y + n(cy), math.max(1, n(r)), { fill = true, color = 0 }) end
  function d.disc(cx, cy, r, w) d.hollow(cx, cy, r); g:circle(x + n(cx), y + n(cy), math.max(1, n(r)), { line_width = lw(w) }) end
  function d.ring(cx, cy, r, w) g:circle(x + n(cx), y + n(cy), math.max(1, n(r)), { line_width = lw(w) }) end
  function d.box(bx, by, w, h, l, r) g:rect(x + n(bx), y + n(by), n(w), n(h), { fill = true, color = 0, radius = n(r or 0) }); g:rect(x + n(bx), y + n(by), n(w), n(h), { line_width = lw(l), radius = math.max(1, n(r or 0)) }) end
  function d.fill(bx, by, w, h, r) g:rect(x + n(bx), y + n(by), math.max(1, n(w)), math.max(1, n(h)), { fill = true, radius = n(r or 0) }) end
  return d
end

------------------------------------------------------------------ the same drawing for a computer (SVG in a web page)

function U.svg()
  local o, g = {}, {}
  local function q(s) return (tostring(s):gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;')) end
  local function paint(t)
    t = t or {}
    if t.fill then return t.color == 0 and 'fill="#fff"' or 'fill="#000"' end
    return 'fill="none" stroke="' .. (t.color == 0 and '#fff' or '#000') .. '" stroke-width="' .. (t.line_width or 1) .. '" stroke-linejoin="round" stroke-linecap="round"'
  end
  local function join(p) local s = {}; for i = 1, #p, 2 do s[#s + 1] = p[i] .. ',' .. p[i + 1] end return table.concat(s, ' ') end
  function g:raw(s) o[#o + 1] = s end
  function g:rect(x, y, w, h, t) o[#o + 1] = ('<rect x="%d" y="%d" width="%d" height="%d" rx="%d" %s/>'):format(x, y, w, h, t and t.radius or 0, paint(t)) end
  function g:circle(x, y, r, t) o[#o + 1] = ('<circle cx="%d" cy="%d" r="%d" %s/>'):format(x, y, r, paint(t)) end
  function g:line(x, y, x2, y2, t) o[#o + 1] = ('<line x1="%d" y1="%d" x2="%d" y2="%d" %s/>'):format(x, y, x2, y2, paint(t)) end
  function g:polygon(p, t) o[#o + 1] = '<polygon points="' .. join(p) .. '" ' .. paint(t) .. '/>' end
  function g:polyline(p, t) o[#o + 1] = '<polyline points="' .. join(p) .. '" ' .. paint(t) .. '/>' end
  function g:text(x, y, s, t)
    local f = t and t.font or kit.font('small')
    local size = f == kit.font('large') and 26 or f == kit.font('medium') and 21 or 17
    o[#o + 1] = ('<text x="%d" y="%d" font-size="%d" textLength="%d" lengthAdjust="spacingAndGlyphs">%s</text>'):format(x, y + math.floor(size * 0.95), size, kit.width(f, s), q(s))
  end
  function g:done() return table.concat(o) end
  g.q = q
  return g
end
-- a page with the picture, a button that saves it as a PNG, and one that prints; pw: the paper ('portrait' ...)
function U.page_html(title, svg, w, h, paper)
  title = title:gsub('[&<>"\']', '')
  return '<!doctype html><meta charset="utf-8"><title>' .. title .. '</title><style>@page{size:' .. (paper or 'portrait') .. ';margin:0}body{margin:0;background:#ddd;text-align:center;font-family:Verdana,Arial,sans-serif}svg{background:#fff;max-width:96vw;height:auto;margin:16px}button{font-size:17px;padding:10px 18px;margin:14px 6px 0}p.no{max-width:640px;margin:14px auto 0;line-height:1.5}@media print{.no{display:none}body{background:#fff}svg{display:block;margin:0;width:100vw;max-width:100vw;height:99vh}}</style>'
    .. '<div class="no"><button onclick="print()">Print</button><button onclick="p()">Save as a picture</button></div>'
    .. '<svg id="s" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' .. w .. ' ' .. h .. '" width="' .. w .. '" height="' .. h .. '" font-family="Verdana,Arial,sans-serif"><rect width="' .. w .. '" height="' .. h .. '" fill="#fff"/>' .. svg .. '</svg>'
    .. '<script>function p(){var i=new Image;i.onload=function(){var c=document.createElement("canvas");c.width=' .. w * 2 .. ';c.height=' .. h * 2 .. ';c.getContext("2d").drawImage(i,0,0,c.width,c.height);var l=document.createElement("a");l.download=document.title+".png";l.href=c.toDataURL();l.click()};i.src="data:image/svg+xml;charset=utf-8,"+encodeURIComponent(new XMLSerializer().serializeToString(document.getElementById("s")))}</script>'
end
function U.export(app, name, html)
  if U.fwrite(name, html) then U.say('Saved', 'Connect the reader to a computer and open ' .. U.folder(app) .. '/' .. name .. '. That page prints it, or saves it as a picture to share.')
  else U.say('Not saved', 'The reader did not let the app write the file.') end
end

------------------------------------------------------------------ the host's side

-- While a finger draws, the page is kept as one picture (a layer) and only the new line is put on it. When the finger
-- lifts, the line is added to that picture for good, so the next line can start at once. The whole page is drawn again,
-- and the drawing is written to the card, when the finger has rested for a moment.
local fast, sheet, fresh, held, turn_no = nil, nil, false, false, 0
local paint_page = nil                                           -- draws the page of the moment (set by U.run)
local pad_page = {}                                              -- the pages a finger has drawn on
local later = nil                                                -- something to write when the finger rests
local function after(ms, fn) local ok, t = pcall(function() return ctx:after(ms, fn) end); return ok and t ~= nil and t ~= false end
function U.settle() local f = later; later = nil; if f then f() end end
function U.soon(fn)
  if later and later ~= fn then U.settle() end
  later = fn
  if not held then U.settle() end                                -- without a page picture the page is drawn now, and needs it
end
local function build_sheet()
  if sheet == nil then sheet = U.try(function() return ctx.layers:create(W, H) end) or false end
  if not sheet or not paint_page then return false end
  local s = fast; U.skip = s and s.s
  local ok = pcall(function() sheet:draw(function(lg) local wrap = rawget(_G, '__PAINT'); if wrap then wrap(lg, paint_page) else paint_page(lg) end end) end)
  U.skip = nil
  if not ok then pcall(function() sheet:release() end); sheet = false end
  fresh = ok
  return ok
end
function U.quick(stroke, show)
  fast = stroke and { s = stroke, show = show } or nil
  if fast then pad_page[U.cur or ''] = true; held = false; turn_no = turn_no + 1; if not fresh then build_sheet() end end
end
-- the finger has lifted: the line stays on the picture
function U.commit()
  if not (fast and fresh and sheet) then return end
  local show = fast.show
  local ok = pcall(function() sheet:draw(function(lg) local wrap = rawget(_G, '__PAINT'); if wrap then wrap(lg, show) else show(lg) end end) end)
  if not ok then fresh = false; return end
  turn_no = turn_no + 1
  local mine = turn_no
  held = after(1500, function()
    if mine ~= turn_no or fast then return end
    held, fresh = false, false; U.settle(); kit.refresh()
  end)
end
-- The first page's picture: when the look has the same picture with light and shadow, that one is shown instead of
-- the plain lines. A picture is known by its lines (their numbers, whatever the height it stands at).
local YS = { rect = { 2 }, circle = { 2 }, arc = { 2 }, line = { 2, 4 } }
local function first_page(g, draw)
  local rec, lo, hi = {}, 9999, 0
  local P = setmetatable({}, { __index = function(_, k) return function(_, ...)
    local c = table.pack(k, ...); c.ui = U.chrome or k == 'text' or k == 'image' and not U.hero or k == 'clear'; rec[#rec + 1] = c
    if not c.ui then
      local function see(a, b) if a < lo then lo = a end; if b > hi then hi = b end end
      if k == 'rect' then see(c[3], c[3] + c[5]) elseif k == 'circle' or k == 'arc' then see(c[3] - c[4], c[3] + c[4]) elseif k == 'line' then see(math.min(c[3], c[5]), math.max(c[3], c[5]))
      elseif k == 'polyline' or k == 'polygon' then for i = 2, #c[2], 2 do see(c[2][i], c[2][i]) end end
    end
  end end })
  U.hero = nil
  draw(P)
  lo = math.floor(lo)
  local key, n = 7, 0
  for _, c in ipairs(rec) do
    if not c.ui then
      n = n + 1; key = (key * 31 + #c[1]) % 1000003
      if type(c[2]) == 'table' then for i, v in ipairs(c[2]) do key = (key * 31 + math.floor(i % 2 == 0 and v - lo or v)) % 1000003 end
      else for i = 2, c.n do local v = c[i]; if type(v) == 'number' then for _, q in ipairs(YS[c[1]] or {}) do if i == q + 1 then v = v - lo end end; key = (key * 31 + math.floor(v)) % 1000003 end end end
    end
  end
  key = U.hero or key                                            -- a page whose lines follow the letters' width says which picture it is
  if n > 0 and rawget(_G, '__HERO_LOG') then __HERO_LOG(key, lo, hi, rec) end
  local pic = n > 0 and rawget(_G, '__HERO') and __HERO(key)
  pic = pic and pic(g, lo)
  for _, c in ipairs(rec) do if c.ui or not pic then g[c[1]](g, table.unpack(c, 2, c.n)) end end
end
local function quick_draw(gg)
  if not (fresh and sheet and (fast or held)) then return false end
  gg:image(sheet, 0, 0)
  if fast then fast.show(gg) end
  return true
end

function U.run(screens, o)
  o = o or {}
  local function paint(g)
      g:clear(0)
      hits, U.turning, U.chrome, U.headed = {}, nil, false, false
      if ed then draw_edit(g); return end
      if U.cur == 'home' and (rawget(_G, '__HERO') or rawget(_G, '__HERO_LOG')) then first_page(g, function(p) screens.home(p, U.arg) end) else screens[U.cur](g, U.arg) end
      help_mark(g)
      if kit.modal() then kit.draw_modal(g) end
    end
  paint_page = paint
  function on_draw(_, gg)
    if not gg then return end
    local ok, e = pcall(function()
      if not ed and not kit.modal() and quick_draw(gg) then return end
      held, fresh = false, false; U.settle()
      paint(gg)
      if pad_page[U.cur or ''] and not ed and not kit.modal() then             -- the picture for the next line, made while nothing happens
        turn_no = turn_no + 1
        local mine = turn_no
        after(150, function() if mine == turn_no and not fast and not fresh then build_sheet() end end)
      end
    end)
    if not ok then ERR = tostring(e) end
    if ERR then pcall(function() gg:text(10, H - 24, kit.short('ERR ' .. ERR, 56), { font = kit.font('small') }) end) end
  end
  local function turn(d)                                           -- says whether anything changed
    if o.turn and o.turn(d) then return true end
    local t = U.turning
    if not t then return false end
    local was = U.page[t[1]] or 1
    U.page[t[1]] = math.max(1, math.min(t[2], was + d))
    return U.page[t[1]] ~= was
  end
  -- the button under the finger, or the nearest one when it lands just beside it
  local function find(x, y)
    for k = #hits, 1, -1 do
      local h = hits[k]
      if x >= h[1] and x < h[1] + h[3] and y >= h[2] and y < h[2] + h[4] then return h end
    end
    local best, far = nil, 14
    for k = #hits, 1, -1 do
      local h = hits[k]
      local d = math.max(h[1] - x, x - h[1] - h[3] + 1, h[2] - y, y - h[2] - h[4] + 1)
      if d < far and h[3] < 470 then best, far = h, d end
    end
    return best
  end
  local dx, dy = nil, nil
  function on_input(_, ev)
    ERR = nil
    local handled, redraw = true, false                          -- e-ink: a screen is drawn again only when something changed
    local ok, e = pcall(function()
      if type(ev) ~= 'table' then return end
      if ev.type == 'key' then
        if not kit.key_accepted(ev) then return end
        held = false; U.settle()
        if ev.key == 'back' then
          redraw = true
          if ed then done_edit(true)
          elseif kit.modal() then if kit.modal().cancel then kit.modal().cancel() end
          else handled = U.back() end
        elseif kit.modal() or ed then return
        elseif ev.key == 'down' or ev.key == 'right' then redraw = turn(1)
        elseif ev.key == 'up' or ev.key == 'left' then redraw = turn(-1) end
        return
      end
      if ev.type ~= 'pointer' then return end
      local x, y, ph = ev.x or 0, ev.y or 0, ev.phase
      if ph == 'down' then dx, dy = x, y end
      if not kit.modal() and not ed and o.pointer then
        local was = kit.modal()
        if ph == 'down' then U.pace_start() end
        if o.pointer(ev) then
          redraw = true
          if ph == 'down' and not fast then held, fresh = false, false; U.settle() end          -- something else than a line
          if ph == 'down' and fast and fresh then redraw = false          -- the first points of a line matter more than its first dot
          elseif ph == 'move' or ph == 'hold' then redraw = U.pace(ev) end          -- as often as the screen can follow
          return
        end
        redraw = kit.modal() ~= was
      end
      if held and ph == 'down' then held = false; U.settle(); pcall(build_sheet); fresh = false end          -- the buttons of the page as it is now
      if ph ~= 'up' then return end
      local ges = tostring(ev.gesture or 'tap')
      if not ed and kit.modal() then redraw = true; kit.tap_modal(x, y); return end
      if ges:sub(1, 5) == 'swipe' and not (dx and math.abs(x - dx) <= 20 and math.abs(y - dy) <= 20) then      -- a swipe that hardly moved is a tap
        if not ed then if ges:match('left') or ges:match('up') then redraw = turn(1) elseif ges:match('right') or ges:match('down') then redraw = turn(-1) end end
        return
      end
      local h = find(x, y)
      if h then redraw = true; hits = {}; h[5](ges == 'long') end
    end)
    if not ok then ERR, redraw = tostring(e), true end
    if redraw then kit.refresh() end
    return handled
  end
  function on_load() local ok, e = pcall(function() if o.load then o.load() end end); if not ok then ERR = tostring(e) end end
  function on_resume() pcall(function() if o.resume then o.resume() end end); kit.refresh() end
  function on_leave() U.quick(nil); held, fresh = false, false; turn_no = turn_no + 1; pcall(U.settle); if sheet then pcall(function() sheet:release() end) end; sheet = nil; pcall(function() if ed then done_edit(true) end; if o.leave then o.leave() end end) end
  if o.tick then function on_tick() pcall(o.tick) end end
  if rawget(_G, '__TEST') then __TEST.api = { U = U, screen = function() return U.cur end, editing = function() return ed end } end
end

return U
