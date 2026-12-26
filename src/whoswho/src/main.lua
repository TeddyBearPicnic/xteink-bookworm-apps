-- Who's Who (MIT): the people in a book, how they belong together, and pictures of that: everybody at once,
-- the ones around a person, and a family tree. books.txt lists the books; b<id>.txt holds one book's people and links.
local U = require('ui')
local W, H = kit.W, kit.H
local books, book, people, links = {}, nil, {}, {}      -- person: { id, name, note, group, look }; link: { a, b, kind, word }: a is the ... of b
local who, other, view = nil, nil, 'all'
local shift = {}

-- key, what a is to b, what b is to a
local KINDS = {
  { 'parent', 'parent', 'child' }, { 'child', 'child', 'parent' }, { 'sibling', 'brother or sister', 'brother or sister' }, { 'partner', 'husband, wife or partner', 'husband, wife or partner' },
  { 'friend', 'friend', 'friend' }, { 'rival', 'rival or enemy', 'rival or enemy' }, { 'boss', 'boss', 'worker' }, { 'servant', 'worker', 'boss' },
}
local SHORT = { sibling = 'sibling', partner = 'partner', friend = 'friend', rival = 'rival' }

local function save_books() local r = {}; for i, b in ipairs(books) do r[i] = { b.id, b.title, b.count } end; U.save('books.txt', r) end
local function save()
  local r = {}
  for _, p in ipairs(people) do r[#r + 1] = { 'P', p.id, p.name, p.note, p.group, p.look } end
  for _, l in ipairs(links) do r[#r + 1] = { 'L', l.a, l.b, l.kind, l.word } end
  U.save('b' .. book.id .. '.txt', r)
  if book.count ~= #people then book.count = #people; save_books() end
end
local function person(id) for _, p in ipairs(people) do if p.id == id then return p end end end
local function open_book(b)
  book, people, links = b, {}, {}
  for _, f in ipairs(U.rows('b' .. b.id .. '.txt')) do
    if f[1] == 'P' then people[#people + 1] = { id = tonumber(f[2]), name = f[3] or '', note = f[4] or '', group = f[5] or '', look = tonumber(f[6]) or 1 }
    elseif f[1] == 'L' then links[#links + 1] = { a = tonumber(f[2]), b = tonumber(f[3]), kind = f[4], word = f[5] or '' } end
  end
end
local function sort() table.sort(people, function(a, b) local x, y = a.name:lower(), b.name:lower(); if x ~= y then return x < y end return a.id < b.id end) end
-- everyone linked to p: { other person, what they are to p, link }
local function near(p)
  local o = {}
  for _, l in ipairs(links) do
    local q = l.a == p.id and person(l.b) or l.b == p.id and person(l.a)
    if q then
      local is = l.kind == 'other' and (l.a == p.id and l.word .. ' to them' or l.word) or SHORT[l.kind] or l.kind == 'parent' and (l.a == p.id and 'child' or 'parent') or l.kind == 'boss' and (l.a == p.id and 'worker' or 'boss') or l.kind
      o[#o + 1] = { p = q, is = is, link = l }
    end
  end
  return o
end
local function add_link(a, b, kind, word)
  if kind == 'child' then a, b, kind = b, a, 'parent' elseif kind == 'servant' then a, b, kind = b, a, 'boss' end
  for _, l in ipairs(links) do if l.kind == kind and l.word == word and (l.a == a and l.b == b or l.a == b and l.b == a and (kind ~= 'parent' and kind ~= 'boss')) then return end end
  links[#links + 1] = { a = a, b = b, kind = kind, word = word or '' }; save()
end

------------------------------------------------------------------ faces, 60 x 60

local function cap(d) d.poly({ 15, 28, 15, 18, 22, 10, 38, 10, 45, 18, 45, 28, 39, 20, 21, 20 }) end
local LOOKS = {
  function(d) cap(d) end,
  function(d) d.poly({ 15, 22, 24, 10, 38, 10, 45, 22, 50, 46, 41, 46, 42, 26, 36, 19, 24, 19, 18, 26, 19, 46, 10, 46 }) end,
  function(d) cap(d); d.dot(30, 6, 6) end,
  function(d) for _, q in ipairs({ { 15, 25 }, { 17, 16 }, { 25, 10 }, { 35, 10 }, { 43, 16 }, { 45, 25 } }) do d.dot(q[1], q[2], 5) end end,
  function(d) cap(d); d.poly({ 15, 30, 18, 42, 30, 51, 42, 42, 45, 30, 37, 35, 23, 35 }); d.hollow(30, 39, 2) end,
  function(d) d.fill(20, 2, 20, 14, 2); d.fill(10, 15, 40, 4, 1) end,
  function(d) d.line({ 30, 14, 27, 7, 32, 4 }, 3); d.line({ 31, 14, 37, 8 }, 2) end,
  function(d) cap(d); d.ring(24, 28, 5, 2); d.ring(36, 28, 5, 2); d.line({ 29, 28, 31, 28 }, 2) end,
  function(d) d.poly({ 15, 24, 15, 5, 25, 14 }); d.poly({ 45, 24, 45, 5, 35, 14 }); d.line({ 8, 32, 19, 34 }, 1); d.line({ 52, 32, 41, 34 }, 1); d.poly({ 27, 32, 33, 32, 30, 35 }) end,
}
local function face(g, p, x, y, s)
  local d = U.pen(g, x, y, s)
  d.white({ 6, 60, 10, 50, 22, 44, 38, 44, 50, 50, 54, 60 }, 2)
  d.disc(30, 28, 15, 2); d.dot(25, 28, 1.6); d.dot(35, 28, 1.6)
  if p.look ~= 5 then d.line({ 26, 36, 30, 38, 34, 36 }, 1.5) end
  LOOKS[LOOKS[p.look] and p.look or 1](d)
end

------------------------------------------------------------------ lines that say what kind of link it is

local function curve(x1, y1, x2, y2, bulge)          -- points about 7 apart, bent sideways by bulge
  local n = math.max(4, math.floor((math.abs(x2 - x1) + math.abs(y2 - y1)) / 9))
  local o = {}
  for i = 0, n do local t = i / n; o[#o + 1] = math.floor(x1 + (x2 - x1) * t + bulge * 4 * t * (1 - t) + 0.5); o[#o + 1] = math.floor(y1 + (y2 - y1) * t + 0.5) end
  return o
end
local function beside(p, k, zig)
  local o = {}
  for i = 1, #p, 2 do
    local a, b = math.max(1, i - 2), math.min(#p - 1, i + 2)
    local dx, dy = p[b] - p[a], p[b + 1] - p[a + 1]
    local l = math.max(0.01, math.sqrt(dx * dx + dy * dy))
    local m = zig and ((i // 2) % 2 == 0 and k or -k) or k
    o[#o + 1] = math.floor(p[i] - dy / l * m + 0.5); o[#o + 1] = math.floor(p[i + 1] + dx / l * m + 0.5)
  end
  return o
end
local function path(g, p, kind)
  if kind == 'partner' then g:polyline(beside(p, 2.5), { line_width = 2 }); g:polyline(beside(p, -2.5), { line_width = 2 })
  elseif kind == 'rival' then g:polyline(beside(p, 4, true), { line_width = 2 })
  elseif kind == 'friend' then for i = 1, #p, 4 do g:circle(p[i], p[i + 1], 2, { fill = true }) end
  elseif kind == 'other' then for i = 1, #p - 3, 4 do g:line(p[i], p[i + 1], p[i + 2], p[i + 3], { line_width = 2 }) end
  else
    g:polyline(p, { line_width = kind == 'boss' and 1 or 3 })
    if kind == 'boss' then                             -- the arrow points at the one who takes the orders
      local i = #p // 4 * 2 + 1
      local dx, dy = p[i] - p[i - 2], p[i + 1] - p[i - 1]
      local l = math.max(0.01, math.sqrt(dx * dx + dy * dy))
      dx, dy = dx / l, dy / l
      g:polygon({ math.floor(p[i] + dx * 9), math.floor(p[i + 1] + dy * 9), math.floor(p[i] - dx * 6 - dy * 7), math.floor(p[i + 1] - dy * 6 + dx * 7), math.floor(p[i] - dx * 6 + dy * 7), math.floor(p[i + 1] - dy * 6 - dx * 7) }, { fill = true })
    end
  end
end
local LEGEND = { { 'parent', 'family' }, { 'partner', 'partners' }, { 'friend', 'friends' }, { 'rival', 'rivals' }, { 'boss', 'boss' }, { 'other', 'other' } }
local function legend(g, x, y)
  for i, q in ipairs(LEGEND) do
    local lx, ly = x + ((i - 1) % 3) * 152, y + ((i - 1) // 3) * 28
    path(g, curve(lx, ly + 11, lx + 48, ly + 11, 0), q[1]); U.text(g, lx + 58, ly, q[2])
  end
end

------------------------------------------------------------------ the picture of everybody: two columns, the links between them

local PER = 20
local function seats()                               -- who sits where: linked people across from each other where that works
  local left, right, side, todo = {}, {}, {}, {}
  local order = {}
  for _, p in ipairs(people) do order[#order + 1] = p end
  local deg = {}
  for _, p in ipairs(order) do deg[p.id] = #near(p) end
  table.sort(order, function(a, b) if deg[a.id] ~= deg[b.id] then return deg[a.id] > deg[b.id] end return a.id < b.id end)
  local half = (#people + 1) // 2
  local function sit(p, s)
    if side[p.id] then return end
    if s == 1 and #left >= half then s = 2 elseif s == 2 and #right >= half then s = 1 end
    side[p.id] = s; local t = s == 1 and left or right; t[#t + 1] = p; todo[#todo + 1] = p
  end
  for _, p in ipairs(order) do
    sit(p, #left <= #right and 1 or 2)
    while #todo > 0 do local q = table.remove(todo, 1); for _, n in ipairs(near(q)) do sit(n.p, 3 - side[q.id]) end end
  end
  return left, right
end
local function draw_all(g, left, right, from, x, y, h, hit)      -- ten on each side, from the from-th
  local at, rows = {}, math.max(1, math.min(10, math.max(#left, #right) - from + 1))
  local step = math.min(76, h // rows)
  local top = y + (h - step * rows) // 2
  for nth, col in ipairs({ left, right }) do
    for i = from, math.min(#col, from + 9) do at[col[i].id] = { s = nth, y = top + (i - from) * step + step // 2, p = col[i] } end
  end
  for _, l in ipairs(links) do
    local a, b = at[l.a], at[l.b]
    if a and b then
      local xa, xb = a.s == 1 and x + 138 or x + 318, b.s == 1 and x + 138 or x + 318
      local bulge = a.s == b.s and (a.s == 1 and 1 or -1) * (14 + math.abs(a.y - b.y) // 6) or 0
      path(g, curve(xa, a.y, xb, b.y, bulge), l.kind)
    end
  end
  for _, q in pairs(at) do
    local bx = q.s == 1 and x or x + 318
    g:rect(bx, q.y - 21, 138, 42, { fill = true, color = 0, radius = 10 }); g:rect(bx, q.y - 21, 138, 42, { line_width = 2, radius = 10 })
    U.center(g, bx, 138, q.y - 10, U.fit(q.p.name, 124))
    if hit then U.hit(bx, q.y - step // 2, 138, step, function() hit(q.p) end) end
  end
end

------------------------------------------------------------------ the family tree around one person

local function tree(p)
  local par, kid, sib, mate = {}, {}, {}, {}
  local function put(t, a, b) t[a] = t[a] or {}; for _, v in ipairs(t[a]) do if v == b then return end end; t[a][#t[a] + 1] = b end
  for _, l in ipairs(links) do
    if person(l.a) and person(l.b) then
      if l.kind == 'parent' then put(par, l.b, l.a); put(kid, l.a, l.b) elseif l.kind == 'sibling' then put(sib, l.a, l.b); put(sib, l.b, l.a) elseif l.kind == 'partner' then put(mate, l.a, l.b); put(mate, l.b, l.a) end
    end
  end
  local seen = { [p.id] = true }
  local function gather(from, t) local o = {}; for _, a in ipairs(from) do for _, b in ipairs(t[a] or {}) do if not seen[b] then seen[b] = true; o[#o + 1] = b end end end return o end
  local parents = gather({ p.id }, par)
  local mates = gather({ p.id }, mate)
  local sibs = gather({ p.id }, sib); for _, b in ipairs(gather(parents, kid)) do sibs[#sibs + 1] = b end
  local grand = gather(parents, par)
  local both = { p.id }; for _, m in ipairs(mates) do both[#both + 1] = m end
  local kids = gather(both, kid)
  return { grand, parents, { sibs, mates }, kids, gather(kids, kid) }, par, sib, mate
end
local function draw_tree(gg, p, y0, h)
  local rows, par, sib, mate = tree(p)
  local bw, bh, gap = 106, 66, 10
  local shown, at = {}, {}
  local function cut(list, room, key)                -- at most room of them, the last place says how many more
    if #list <= room then return list end
    local o, s = {}, (shift[key] or 0) % #list
    for i = 1, room - 1 do o[i] = list[(s + i - 1) % #list + 1] end
    o[room] = { more = #list - room + 1, key = key, step = room - 1 }
    return o
  end
  for r, t in ipairs(rows) do
    local line = {}
    if r == 3 then
      local m = cut(t[2], 2, 'm')
      for _, b in ipairs(cut(t[1], 3 - #m, 's')) do line[#line + 1] = b end
      line[#line + 1] = p.id; for _, b in ipairs(m) do line[#line + 1] = b end
    else line = cut(t, 4, r) end
    if #line > 0 then shown[#shown + 1] = line end
  end
  local step = math.min(150, h // #shown)
  local top = y0 + (h - step * #shown) // 2 + (step - bh) // 2
  for r, line in ipairs(shown) do
    local x = (W - (#line * (bw + gap) - gap)) // 2
    for i, id in ipairs(line) do if type(id) == 'number' then at[id] = { x = x + (i - 1) * (bw + gap), y = top + (r - 1) * step, r = r } end end
  end
  local bus = {}                                     -- children of the same parents share one bar
  for id, q in pairs(at) do
    local ps = {}
    for _, a in ipairs(par[id] or {}) do if at[a] and at[a].r == q.r - 1 then ps[#ps + 1] = a end end
    table.sort(ps)
    if #ps > 0 then local k = q.r .. ':' .. table.concat(ps, ','); bus[k] = bus[k] or { ps = ps, r = q.r, kids = {} }; bus[k].kids[#bus[k].kids + 1] = id end
  end
  local keys, used = {}, {}
  for k in pairs(bus) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local b = bus[k]
    used[b.r] = (used[b.r] or 0) + 1
    local by = at[b.kids[1]].y - 8 - (used[b.r] - 1) * 9 % 45
    local lo, hi = W, 0
    for _, id in ipairs(b.ps) do local x = at[id].x + bw // 2 + (used[b.r] - 1) * 6; lo, hi = math.min(lo, x), math.max(hi, x); gg:line(x, at[id].y + bh, x, by, { line_width = 2 }) end
    for _, id in ipairs(b.kids) do local x = at[id].x + bw // 2; lo, hi = math.min(lo, x), math.max(hi, x); gg:line(x, by, x, at[id].y, { line_width = 2 }) end
    gg:line(lo, by, hi, by, { line_width = 2 })
  end
  for id, q in pairs(at) do
    for _, m in ipairs(mate[id] or {}) do local z = at[m]; if z and z.r == q.r and z.x > q.x then
      if z.x - q.x == bw + gap then for _, k in ipairs({ 28, 34 }) do gg:line(q.x + bw, q.y + k, z.x, q.y + k, { line_width = 2 }) end
      else for _, k in ipairs({ 6, 11 }) do gg:polyline({ q.x + bw // 2 + 20, q.y + bh, q.x + bw // 2 + 20, q.y + bh + k, z.x + bw // 2 - 20, q.y + bh + k, z.x + bw // 2 - 20, q.y + bh }, { line_width = 2 }) end end
    end end
    for _, m in ipairs(sib[id] or {}) do local z = at[m]; if z and z.r == q.r and z.x > q.x and #(par[id] or {}) == 0 then
      gg:polyline({ q.x + bw // 2, q.y, q.x + bw // 2, q.y - 8, z.x + bw // 2, q.y - 8, z.x + bw // 2, q.y }, { line_width = 2 })
    end end
  end
  for r, line in ipairs(shown) do
    local x = (W - (#line * (bw + gap) - gap)) // 2
    local y = top + (r - 1) * step
    for i, id in ipairs(line) do
      local bx = x + (i - 1) * (bw + gap)
      if type(id) == 'table' then
        gg:rect(bx, y, bw, bh, { line_width = 1, radius = 10 }); U.center(gg, bx, bw, y + 14, id.more .. ' more'); U.center(gg, bx, bw, y + 36, 'tap')
        U.hit(bx, y, bw, bh, function() shift[id.key] = (shift[id.key] or 0) + id.step end)
      else
        local q = person(id)
        gg:rect(bx, y, bw, bh, { fill = true, color = 0, radius = 10 }); gg:rect(bx, y, bw, bh, { line_width = q == p and 5 or 2, radius = 10 })
        local l = kit.wrap(q.name, 'small', bw - 14)
        if #l == 1 then U.center(gg, bx, bw, y + 24, U.fit(q.name, bw - 14)) else U.center(gg, bx, bw, y + 11, U.fit(l[1], bw - 14)); U.center(gg, bx, bw, y + 34, U.fit(table.concat(l, ' ', 2), bw - 14)) end
        U.hit(bx, y, bw, bh, function() if q == p then U.go('person') else who = q; shift = {} end end)
      end
    end
  end
  return #shown > 1 or #shown[1] > 1
end

------------------------------------------------------------------ screens

local S = {}
local function new_person(then_do)
  U.ask('Name', '', function(s)
    if s == '' then return end
    local id = 0
    for _, p in ipairs(people) do id = math.max(id, p.id) end
    local p = { id = id + 1, name = s, note = '', group = '', look = id % #LOOKS + 1 }
    people[#people + 1] = p; sort(); save(); then_do(p)
  end, 40)
end
local function trio(gg, y)
  local a, b, c = { look = 2 }, { look = 5 }, { look = 7 }
  path(gg, curve(150, y + 50, 330, y + 50, 0), 'partner'); path(gg, curve(150, y + 70, 240, y + 180, 0), 'parent'); path(gg, curve(330, y + 70, 240, y + 180, 0), 'parent')
  for _, q in ipairs({ { a, 130, y }, { b, 350, y }, { c, 240, y + 140 } }) do gg:circle(q[2], q[3] + 50, 54, { fill = true, color = 0 }); gg:circle(q[2], q[3] + 50, 54, { line_width = 3 }); face(gg, q[1], q[2] - 36, q[3] + 8, 1.2) end
end
function S.home(gg)
  U.head(gg, "Who's Who", #books == 0 and 'Never lose track of a cousin again' or 'The people in your books')
  if #books == 0 then U.mid(gg, function(gg) trio(gg, 110); U.para(gg, 40, 400, W - 80, 'Some books have forty people and three of them are called Anna. Write them down as you meet them, link them up, and see who belongs to whom.', 'medium') end) end
  local a, b = U.pager(gg, 'home', #books, 6, 680)
  for i = a, b do
    local q, y = books[i], 84 + (i - a) * 98
    gg:rect(12, y, W - 24, 88, { line_width = 2, radius = 10 })
    face(gg, { look = q.id % #LOOKS + 1 }, 26, y + 13, 1); U.text(gg, 106, y + 18, U.fit(q.title, W - 130, 'medium'), 'medium'); U.text(gg, 106, y + 50, U.n(q.count, 'person', 'people'))
    U.hit(12, y, W - 24, 88, function() open_book(q); U.page.list = 1; view = 'all'; U.go('book') end)
  end
  U.bar(gg, { { '+ A book', function()
    U.ask('Which book?', '', function(s)
      if s == '' then return end
      local id = 0
      for _, q in ipairs(books) do id = math.max(id, q.id) end
      local q = { id = id + 1, title = s, count = 0 }
      table.insert(books, 1, q); save_books(); open_book(q); U.page.list = 1; view = 'all'; U.go('book')
    end, 80)
  end, { on = true } } })
end
local function print_book()
  local g = U.svg()
  local left, right = seats()
  local y = 30
  g:raw('<g transform="translate(40 34)">'); U.text(g, 0, 0, book.title, 'large'); g:raw('</g>'); y = 100
  local rows = math.max(#left, #right)
  for from = 1, rows, 10 do
    local h = math.min(10, rows - from + 1) * 64
    draw_all(g, left, right, from, 192, y, h); y = y + h + 20
  end
  if #links > 0 then legend(g, 192, y); y = y + 76 end
  local col, top, low = 0, y, y                       -- the list in two columns
  local function entry(gr, p, x, yy)
    face(gr or U.svg(), p, x, yy, 0.9); U.text(gr or U.svg(), x + 68, yy, U.fit(p.name, 300, 'medium'), 'medium')
    local e = yy + 30
    if p.group ~= '' then U.text(gr or U.svg(), x + 68, e, U.fit(p.group, 300)); e = e + 24 end
    if p.note ~= '' then e = U.para(gr, x + 68, e, 300, p.note) end
    for _, n in ipairs(near(p)) do e = U.para(gr, x + 68, e, 300, n.is .. ': ' .. n.p.name) end
    return math.max(e, yy + 64) + 16
  end
  local total = 0
  for _, p in ipairs(people) do total = total + entry(nil, p, 0, 0) end
  local yy = top
  for _, p in ipairs(people) do
    if col == 0 and yy > top and yy - top >= total / 2 then col, yy = 1, top end
    yy = entry(g, p, 40 + col * 400, yy); low = math.max(low, yy)
  end
  U.export('whoswho', 'Whos who in ' .. U.safe(book.title) .. '.html', U.page_html(book.title, g:done(), 840, math.max(1180, low + 30)))
end
function S.book(gg)
  U.head(gg, book.title, #people > 0 and U.n(#people, 'person', 'people') or nil)
  if #people == 0 then trio(gg, 110); U.para(gg, 40, 400, W - 80, 'Nobody here yet. Add the first person you meet in the book, with a few words about them.', 'medium') end
  local a, b = U.pager(gg, 'list', #people, 7, 684)
  for i = a, b do
    local p, y = people[i], 78 + (i - a) * 86
    face(gg, p, 20, y + 8, 1)
    local g = p.group ~= '' and U.fit(p.group, 130) or ''
    U.text(gg, 96, y + 14, U.fit(p.name, W - 130 - kit.width(kit.font('small'), g), 'medium'), 'medium'); U.right(gg, W - 18, y + 16, g)
    local n = near(p)
    U.text(gg, 96, y + 46, U.fit(p.note ~= '' and p.note or n[1] and n[1].is .. ': ' .. n[1].p.name or 'tap to say who this is', W - 116))
    gg:line(20, y + 82, W - 20, y + 82)
    U.hit(0, y, W, 84, function() who = p; U.go('person') end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ Person', function() new_person(function(p) who = p; U.go('person') end) end, { on = true } }, { 'Picture', function() shift = {}; if view ~= 'all' and not (who and person(who.id) == who) then who = people[1] end; U.page.all = 1; U.go('map') end, { off = #people < 2 } }, { 'More', function()
    U.menu(U.fit(book.title, 360, 'medium'), { { 'Print', function() if #people == 0 then U.say('There is nobody to print yet') else print_book() end end },
      { 'Change the title', function() U.ask('Title', book.title, function(s) if s ~= '' then book.title = s; save_books() end end, 80) end },
      { 'Delete this book', function() U.sure('Delete ' .. U.fit(book.title, 300, 'medium') .. '?', 'All its people and links go too. This cannot be undone.', 'Delete', function()
        U.remove('b' .. book.id .. '.txt'); for i, q in ipairs(books) do if q == book then table.remove(books, i) break end end; save_books(); U.home() end) end } })
  end } })
end
local function groups() local o, s = {}, {}; for _, p in ipairs(people) do if p.group ~= '' and not s[p.group] then s[p.group] = true; o[#o + 1] = p.group end end; table.sort(o); return o end
function S.person(gg)
  local p = who
  gg:circle(74, 80, 60, { line_width = 3 }); face(gg, p, 34, 34, 1.35)
  U.hit(14, 20, 120, 130, function() U.go('looks') end)
  local rows = kit.wrap(p.name, 'large', W - 170)
  U.para(gg, 152, 24, W - 170, p.name, 'large', 2)
  U.hit(146, 14, W - 160, 74, function() U.ask('Name', p.name, function(s) if s ~= '' then p.name = s; sort(); save() end end, 40) end)
  U.btn(gg, 150, 100, W - 164, 46, p.group ~= '' and U.fit(p.group, W - 190) or 'Put in a group', function()
    local m = {}
    for i, g in ipairs(groups()) do if i <= 6 then m[#m + 1] = { U.fit(g, 340), function() p.group = g; save() end } end end
    m[#m + 1] = { 'Another group', function() U.ask('Group, like a family, a town, a ship', p.group, function(s) p.group = s; save() end, 30) end }
    if p.group ~= '' then m[#m + 1] = { 'No group', function() p.group = ''; save() end } end
    U.menu('Which group?', m)
  end, { font = 'small' })
  gg:rect(12, 164, W - 24, 112, { line_width = 2, radius = 10 })
  if p.note ~= '' then U.para(gg, 26, 176, W - 52, p.note, 'medium', 3) else U.para(gg, 26, 176, W - 52, 'Who is this? One line: "keeps the inn, knew the captain before the war".', 'medium', 3) end
  U.hit(12, 164, W - 24, 112, function() U.ask('Who is this?', p.note, function(s) p.note = s; save() end, 110) end)
  local n = near(p)
  U.text(gg, 14, 292, 'Belongs with', 'medium')
  if #n == 0 then U.para(gg, 26, 340, W - 52, #people < 2 and 'Add a second person and you can link them: parent, friend, rival, anything.' or 'No links yet. Tap Link to say how ' .. p.name .. ' belongs with somebody.', 'medium') end
  local a, b = U.pager(gg, 'near', #n, 6, 684)
  for i = a, b do
    local q, y = n[i], 324 + (i - a) * 59
    face(gg, q.p, 18, y + 4, 0.8); U.text(gg, 80, y + 6, U.fit(q.p.name, W - 160, 'medium'), 'medium'); U.text(gg, 80, y + 32, U.fit(q.is, W - 160))
    U.hit(0, y, W - 80, 58, function() who = q.p; U.page.near = 1 end)
    U.btn(gg, W - 72, y + 5, 58, 46, 'Cut', function() U.sure('Take this link away?', p.name .. ' and ' .. q.p.name .. ', ' .. q.is .. '.', 'Take away', function() for k, l in ipairs(links) do if l == q.link then table.remove(links, k) break end end; save() end) end, { font = 'small' })
  end
  U.bar(gg, { { 'Back', U.back }, { '+ Link', function() U.page.pick = 1; U.go('pick') end, { on = #n == 0 and #people > 1, off = #people < 2 } }, { 'Picture', function() view = 'near'; shift = {}; U.page.ring = 1; U.go('map') end, { off = #n == 0 } }, { 'Delete', function()
    U.sure('Delete ' .. p.name .. '?', 'The links go too. This cannot be undone.', 'Delete', function()
      for k = #links, 1, -1 do if links[k].a == p.id or links[k].b == p.id then table.remove(links, k) end end
      for k, q in ipairs(people) do if q == p then table.remove(people, k) break end end
      save(); who = nil
      local b2 = book; U.home(); open_book(b2); U.go('book') end) end } })
end
function S.looks(gg)
  U.head(gg, 'A face for ' .. who.name, 'So you know them at a glance')
  for i = 1, #LOOKS do
    local x, y = 22 + ((i - 1) % 3) * 150, 96 + ((i - 1) // 3) * 170
    gg:rect(x, y, 136, 156, { line_width = i == who.look and 5 or 1, radius = 14 }); face(gg, { look = i }, x + 14, y + 24, 1.8)
    U.hit(x, y, 136, 156, function() who.look = i; save(); U.back() end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.pick(gg)
  U.head(gg, 'Link ' .. who.name .. ' with', 'Who is the other one?')
  local o = {}
  for _, p in ipairs(people) do if p ~= who then o[#o + 1] = p end end
  local a, b = U.pager(gg, 'pick', #o, 16, 684)
  for i = a, b do
    local x, y = 12 + ((i - a) % 2) * 232, 84 + ((i - a) // 2) * 74
    gg:rect(x, y, 224, 66, { line_width = 2, radius = 10 }); face(gg, o[i], x + 8, y + 9, 0.8); U.text(gg, x + 64, y + 21, U.fit(o[i].name, 150, 'medium'), 'medium')
    U.hit(x, y, 224, 66, function() other = o[i]; U.go('kind') end)
  end
  U.bar(gg, { { 'Back', U.back }, { '+ New person', function() new_person(function(p) other = p; U.go('kind') end) end } })
end
function S.kind(gg)
  face(gg, who, 70, 16, 1.2); face(gg, other, W - 142, 16, 1.2); path(gg, curve(164, 60, W - 164, 60, 0), 'other')
  U.center(gg, 0, W, 104, U.fit(who.name .. ' is ' .. other.name .. "'s ...", W - 30, 'medium'), 'medium')
  local function done(kind, word) add_link(who.id, other.id, kind, word or ''); U.back(); U.back() end
  for i, k in ipairs(KINDS) do U.btn(gg, 40, 142 + (i - 1) * 64, W - 80, 56, k[2], function() done(k[1]) end) end
  U.btn(gg, 40, 142 + #KINDS * 64, W - 80, 56, 'Something else', function() U.ask(U.fit(who.name, 120) .. ' is to ' .. U.fit(other.name, 120), '', function(s) if s ~= '' then done('other', s) end end, 30) end)
  U.bar(gg, { { 'Back', U.back } })
end
function S.map(gg)
  for i, v in ipairs({ { 'all', 'Everybody' }, { 'near', 'Around one' }, { 'tree', 'Family' } }) do
    U.btn(gg, 12 + (i - 1) * 154, 10, 148, 48, v[2], function() view = v[1]; shift = {}; if not who then who = people[1]; for _, p in ipairs(people) do if #near(p) > #near(who) then who = p end end end end, { on = view == v[1], font = 'small' })
  end
  if view == 'all' then
    local left, right = seats()
    local a = U.pager(gg, 'all', math.max(#left, #right), 10, #people > PER and 684 or nil)
    draw_all(gg, left, right, a, 12, 72, #people > PER and 540 or 580, function(p) who = p; view = 'near'; U.page.ring = 1 end)
    if #links > 0 then legend(gg, 20, #people > PER and 620 or 666) else U.center(gg, 0, W, 680, 'No links yet. Open a person and tap Link.') end
  elseif view == 'near' then
    local n = near(who)
    local a, b = U.pager(gg, 'ring', #n, 8, 684)
    local cx, cy, k = 240, 360, b - a + 1
    local spot = {}
    for i = a, b do
      local t = -math.pi / 2 + (i - a) * 2 * math.pi / k
      spot[i] = { math.floor(cx + math.cos(t) * 164), math.floor(cy + math.sin(t) * 236) }
      local l = n[i].link
      if l.a == who.id then path(gg, curve(cx, cy, spot[i][1], spot[i][2], 0), l.kind) else path(gg, curve(spot[i][1], spot[i][2], cx, cy, 0), l.kind) end
    end
    gg:circle(cx, cy, 66, { fill = true, color = 0 }); gg:circle(cx, cy, 66, { line_width = 4 }); face(gg, who, cx - 30, cy - 52, 1); U.center(gg, cx - 60, 120, cy + 18, U.fit(who.name, 112))
    U.hit(cx - 66, cy - 66, 132, 132, function() U.go('person') end)
    for i = a, b do
      local x, y = spot[i][1] - 68, spot[i][2] - 44
      gg:rect(x, y, 136, 92, { fill = true, color = 0, radius = 12 }); gg:rect(x, y, 136, 92, { line_width = 2, radius = 12 })
      face(gg, n[i].p, x + 48, y + 4, 0.65); U.center(gg, x, 136, y + 46, U.fit(n[i].p.name, 124)); U.center(gg, x, 136, y + 67, U.fit(n[i].is, 124))
      U.hit(x, y, 136, 92, function() who = n[i].p; U.page.ring = 1 end)
    end
    if #n == 0 then U.center(gg, 0, W, 460, 'No links here yet.', 'medium') end
    if #n <= 8 then U.center(gg, 0, W, 692, 'Tap anyone to put them in the middle.') end
  else
    local some = draw_tree(gg, who, 70, 600)
    U.center(gg, 0, W, 692, some and 'Tap anyone to see their side of the family.' or 'No family links here. Try somebody else.')
  end
  U.bar(gg, { { 'Back', U.back }, view ~= 'all' and { 'About ' .. U.fit(who.name, 130, 'medium'), function() U.go('person') end } or { 'Print', print_book } })
end

U.run(S, { load = function() books = {}; for _, f in ipairs(U.rows('books.txt')) do books[#books + 1] = { id = tonumber(f[1]), title = f[2], count = tonumber(f[3]) or 0 } end end })
if rawget(_G, '__TEST') then __TEST.api.people = function() return people end; __TEST.api.links = function() return links end; __TEST.api.near = near end
