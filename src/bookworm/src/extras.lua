-- Keepsakes, postcards and visits: what is kept (extras.txt, tab-separated), with no drawing but
-- the small pictures: C.icon (a keepsake, 64 x 64) and C.scene (a postcard, 440 x 270), both from
-- lines and shapes, so they need no files and the sleep screen can draw them too.
local T = require('taste')
local E = {}
local FILE = 'extras.txt'

------------------------------------------------------------------ keepsakes

-- key, name; two for each kind of book, three for a book whose kind is not known
E.THINGS = {
  { 'lantern', 'A storm lantern', 'horror' }, { 'candle', 'A dripping candle', 'horror' },
  { 'glass', 'A magnifying glass', 'mystery' }, { 'key', 'An old key', 'mystery' },
  { 'letter', 'A sealed letter', 'romance' }, { 'rose', 'A pressed rose', 'romance' },
  { 'potion', 'A corked potion', 'fantasy' }, { 'ball', 'A crystal ball', 'fantasy' },
  { 'rocket', 'A tin rocket', 'scifi' }, { 'planet', 'A pocket planet', 'scifi' },
  { 'compass', 'A brass compass', 'adventure' }, { 'boat', 'A little sailing boat', 'adventure' },
  { 'quill', 'A quill and ink', 'classic' }, { 'hourglass', 'An hourglass', 'classic' },
  { 'bulb', 'A bright idea', 'nonfiction' }, { 'specs', 'Reading glasses', 'nonfiction' },
  { 'leaf', 'A perfect leaf', 'other' }, { 'shell', 'A sea shell', 'other' }, { 'star', 'A paper star', 'other' },
}
E.THING, E.OF = {}, {}
for i, t in ipairs(E.THINGS) do E.THING[t[1]] = t; t.n = i; E.OF[t[3]] = E.OF[t[3]] or {}; table.insert(E.OF[t[3]], t[1]) end

local function hash(s) local h = 7; for i = 1, #s do h = (h * 31 + s:byte(i)) % 1000003 end return h end
function E.thing_for(title, author)
  local list = E.OF[T.guess(title, author) or 'other'] or E.OF.other
  return list[hash(tostring(title or '')) % #list + 1]
end

------------------------------------------------------------------ postcards

-- twelve places; what the traveller writes ({name} signs, {title} is the book it travelled in)
E.PLACES = {
  { 'light', 'the Lighthouse', 'Climbed 214 stairs. The keeper reads by the big lamp. I may never leave.' },
  { 'peaks', 'the Paper Peaks', 'Every mountain here is a page someone folded. Mind the creases.' },
  { 'city', 'Lamplight City', 'The library here is open all night. So was I.' },
  { 'beach', 'Comma Cove', 'A lovely place to pause. The waves turn over like pages.' },
  { 'wood', 'the Whispering Wood', 'The trees know how your book ends. I put my fingers in my ears.' },
  { 'desert', 'the Hourglass Desert', 'Sand in everything. Even between my chapters.' },
  { 'moon', 'the Moon', 'Very quiet. Good light. One earthrise, no neighbours. Ten out of ten.' },
  { 'castle', 'Castle Footnote', 'Small print on every wall. I read all of it. Twice.' },
  { 'snow', 'Inkwell in winter', 'They gave me cocoa and a blanket and nobody asked me anything.' },
  { 'island', 'Bookmark Island', 'You always find your way back to where you left off.' },
  { 'balloon', 'somewhere above the clouds', 'We are throwing the boring bits overboard. Up we go!' },
  { 'train', 'the Sleeper Train', 'One more chapter, said everybody, all night long.' },
}
E.PLACE = {}
for i, p in ipairs(E.PLACES) do E.PLACE[p[1]] = p; p.n = i end
E.FIRST_CARD, E.NEXT_CARD = 30 * 60, 2 * 3600        -- seconds of reading
function E.cards_due(sec) return sec < E.FIRST_CARD and 0 or (sec - E.FIRST_CARD) // E.NEXT_CARD + 1 end
function E.to_card(e, data)
  local sec = math.max(0, data.total - (e.base or data.total))
  return E.FIRST_CARD + (e.sent or 0) * E.NEXT_CARD - sec
end

------------------------------------------------------------------ the file

local function clean(s) return (tostring(s or ''):gsub('[\t\r\n]', ' ')) end
function E.load()
  local e = { keep = {}, cards = {}, friends = {}, has = {}, sent = 0 }
  local ok, s = pcall(function() return ctx.storage:read(FILE) end)
  if not ok or type(s) ~= 'string' or s == '' then e.fresh = true; return e end
  for l in s:gmatch('[^\n]+') do
    local f = {}
    for x in (l .. '\t'):gmatch('([^\t]*)\t') do f[#f + 1] = x end
    if f[1] == 'M' then e.base, e.sent = tonumber(f[2]), tonumber(f[3]) or 0
    elseif f[1] == 'K' and E.THING[f[3]] then e.keep[#e.keep + 1] = { day = tonumber(f[2]), key = f[3], title = f[4] or '', author = f[5] or '', id = f[6] or '' }; e.has[f[6] or ''] = true
    elseif f[1] == 'C' and E.PLACE[f[3]] then e.cards[#e.cards + 1] = { day = tonumber(f[2]), place = f[3], title = f[4] or '', from = f[5] or '', kind = f[6] or 'worm' }
    elseif f[1] == 'F' then e.friends[#e.friends + 1] = { code = f[2] or '', day = tonumber(f[3]) } end
  end
  return e
end
function E.save(e)
  local o = { 'M\t' .. (e.base or 0) .. '\t' .. (e.sent or 0) }
  for _, k in ipairs(e.keep) do o[#o + 1] = table.concat({ 'K', tostring(k.day or ''), k.key, clean(k.title), clean(k.author), clean(k.id) }, '\t') end
  for _, c in ipairs(e.cards) do o[#o + 1] = table.concat({ 'C', tostring(c.day or ''), c.place, clean(c.title), clean(c.from), c.kind or 'worm' }, '\t') end
  for _, f in ipairs(e.friends) do o[#o + 1] = 'F\t' .. f.code .. '\t' .. tostring(f.day or '') end
  pcall(function() ctx.storage:write(FILE, table.concat(o, '\n')) end)
end

-- what the reading since last time brings; news: { { kind = 'keep' | 'card', ... } }
local function add_keep(e, b, day, news)
  local id = tostring(b.id or b.title or '')
  if id == '' or e.has[id] then return false end
  e.has[id] = true
  local k = { day = day, key = E.thing_for(b.title, b.author), title = clean(b.title), author = clean(b.author), id = id }
  e.keep[#e.keep + 1] = k
  if news then news[#news + 1] = { kind = 'keep', key = k.key, title = k.title } end
  return true
end
function E.update(e, data, name, kind, day_of, reader)
  local news, changed = {}, false
  if not data.ok then return news end
  if not e.base then e.base = data.total; changed = true end
  if data.total < e.base then e.base = data.total; e.sent = 0; changed = true end
  if e.fresh then                                            -- the books finished before this app knew of keepsakes
    e.fresh = nil
    local old = {}
    local ok, all = pcall(function() return reader:all_books() end)
    for _, b in ipairs(ok and type(all) == 'table' and all or {}) do
      if type(b) == 'table' and b.finished then old[#old + 1] = { b = b, day = b.last_date and day_of(tostring(b.last_date)) or nil } end
    end
    table.sort(old, function(p, q) return (p.day or 0) < (q.day or 0) end)
    for _, o in ipairs(old) do add_keep(e, o.b, o.day) end
    for _, b in ipairs(data.books) do if b.finished then add_keep(e, b, data.today) end end
    changed = true
  end
  for _, b in ipairs(data.books) do if b.finished and add_keep(e, b, data.today, news) then changed = true end end
  local due = E.cards_due(data.total - e.base)
  if due > (e.sent or 0) then
    -- a long gap brings one card, not ten
    e.sent = due
    local n = #e.cards
    local p = E.PLACES[(n * 5 + (e.base // 60)) % #E.PLACES + 1]      -- 5 and 12 share nothing: all twelve before any twice
    e.cards[n + 1] = { day = data.today, place = p[1], title = data.current and clean(data.current.title) or '', from = name, kind = kind }
    while #e.cards > 60 do table.remove(e.cards, 1) end
    news[#news + 1] = { kind = 'card', place = p[2] }
    changed = true
  end
  if changed then E.save(e) end
  return news
end

------------------------------------------------------------------ visits: a creature in a short code

local ABC = '0123456789ABCDEFGHJKMNPQRSTVWXYZ'
local SPECIES = { 'worm', 'ink', 'dragon' }
local TRAITS = { 'owl', 'lark', 'marathon', 'nibbler', 'steady', 'butterfly', 'loyal', 'finisher', 'curious' }
local function index(list, v, get) for i, x in ipairs(list) do if (get and get(x) or x) == v then return i end end return 0 end
local BITS = { 2, 2, 4, 4, 4, 10, 12, 5 }                   -- species, stage, hat, taste, trait, books, hours, keepsake: 43
local function check(name, body)
  local s = 0
  for i = 1, #name do s = (s * 7 + name:byte(i)) % 32 end
  for i = 1, #body do s = (s * 7 + ABC:find(body:sub(i, i), 1, true)) % 32 end
  return ABC:sub(s + 1, s + 1)
end
local function plain_name(s)
  s = tostring(s or ''):upper():gsub('[^A-Z]', ''):sub(1, 10)
  return s ~= '' and s or 'FRIEND'
end
function E.encode(v, hats)
  local f = { index(SPECIES, v.species) - 1, v.stage - 1, index(hats, v.hat, function(x) return x[1] end), index(T.KINDS, v.taste), index(TRAITS, v.trait),
              math.min(1023, v.books), math.min(4095, v.hours), v.keep and E.THING[v.keep] and E.THING[v.keep].n or 0 }
  local n = 0
  for i, b in ipairs(BITS) do n = (n << b) | (math.max(0, f[i]) & ((1 << b) - 1)) end
  local s = ''
  for _ = 1, 9 do local d = n & 31; s = ABC:sub(d + 1, d + 1) .. s; n = n >> 5 end
  local name = plain_name(v.name)
  s = s .. check(name, s)
  return name .. '-' .. s:sub(1, 5) .. '-' .. s:sub(6)
end
function E.decode(text, hats)
  local w = {}
  for x in tostring(text or ''):upper():gmatch('[^%s%-_.]+') do w[#w + 1] = x end
  local body = table.remove(w) or ''
  if #body == 5 then body = (table.remove(w) or '') .. body end
  body = body:gsub('O', '0'):gsub('[IL]', '1')
  local name = plain_name(table.concat(w))
  if #body ~= 10 or #w == 0 then return nil end
  for i = 1, 10 do if not ABC:find(body:sub(i, i), 1, true) then return nil end end
  if check(name, body:sub(1, 9)) ~= body:sub(10) then return nil end
  local n = 0
  for i = 1, 9 do n = (n << 5) | (ABC:find(body:sub(i, i), 1, true) - 1) end
  local f = {}
  for i = #BITS, 1, -1 do f[i] = n & ((1 << BITS[i]) - 1); n = n >> BITS[i] end
  if not SPECIES[f[1] + 1] then return nil end
  return { name = name:sub(1, 1) .. name:sub(2):lower(), code = name .. '-' .. body:sub(1, 5) .. '-' .. body:sub(6), species = SPECIES[f[1] + 1], stage = f[2] + 1,
           hat = hats[f[3]] and hats[f[3]][1] or 'none', taste = T.KINDS[f[4]], trait = TRAITS[f[5]], books = f[6], hours = f[7],
           keep = E.THINGS[f[8]] and E.THINGS[f[8]][1] or nil }
end
-- the friend comes in; returns the friend, whether it is new, and whether this is the first visit today
function E.visit(e, text, today, hats)
  local v = E.decode(text, hats)
  if not v then return nil end
  local at
  for i, f in ipairs(e.friends) do
    local o = E.decode(f.code, hats)
    if o and o.name == v.name and o.species == v.species then at = i end
  end
  local paid = at and e.friends[at].day == today
  local new = not at
  if new then
    table.insert(e.friends, 1, { code = v.code, day = today })
    while #e.friends > 12 do table.remove(e.friends) end
    if v.keep then e.keep[#e.keep + 1] = { day = today, key = v.keep, title = 'a visit from ' .. v.name, author = '', id = 'visit:' .. v.name .. v.species }; e.has['visit:' .. v.name .. v.species] = true end
  else e.friends[at] = { code = v.code, day = today } end
  E.save(e)
  return v, new, not paid
end

E.TALK = {
  horror = 'I only read with one eye open. The other one is braver.', mystery = 'I knew who did it on page nine. I was wrong.',
  romance = 'They held hands on page 200. I had to lie down.', fantasy = 'My book has a map in the front. I have been lost since.',
  scifi = 'In mine, the ship is the clever one.', adventure = 'We were shipwrecked twice before lunch.',
  classic = 'Four hundred pages and nobody has said how they feel.', nonfiction = 'Did you know? No? Good, sit down.',
  none = 'I will read anything. I read the cereal box today.',
}

------------------------------------------------------------------ the small pictures

-- a pen that scales: positions in the picture's own units
local function pen(g, x, y, s)
  local function n(v) return math.floor(v * s + 0.5) end
  local function lw(v) return math.max(1, math.floor((v or 2) * math.max(s, 0.6) + 0.5)) end
  local function pts(p) local o = {}; for i = 1, #p, 2 do o[i] = x + n(p[i]); o[i + 1] = y + n(p[i + 1]) end return o end
  local d = {}
  function d.poly(p) g:polygon(pts(p), { fill = true }) end                                       -- black
  function d.white(p, w) g:polygon(pts(p), { fill = true, color = 0 }); p[#p + 1] = p[1]; p[#p + 1] = p[2]; g:polyline(pts(p), { line_width = lw(w) }) end
  function d.line(p, w) g:polyline(pts(p), { line_width = lw(w) }) end
  function d.dot(cx, cy, r) g:circle(x + n(cx), y + n(cy), math.max(1, n(r)), { fill = true }) end
  function d.disc(cx, cy, r, w) g:circle(x + n(cx), y + n(cy), math.max(1, n(r)), { fill = true, color = 0 }); g:circle(x + n(cx), y + n(cy), math.max(1, n(r)), { line_width = lw(w) }) end
  function d.box(bx, by, w, h, l, r) g:rect(x + n(bx), y + n(by), n(w), n(h), { fill = true, color = 0, radius = r and n(r) }); g:rect(x + n(bx), y + n(by), n(w), n(h), { line_width = lw(l), radius = r and n(r) }) end
  function d.fill(bx, by, w, h, r) g:rect(x + n(bx), y + n(by), math.max(1, n(w)), math.max(1, n(h)), { fill = true, radius = r and n(r) }) end
  function d.hole(bx, by, w, h) g:rect(x + n(bx), y + n(by), math.max(1, n(w)), math.max(1, n(h)), { fill = true, color = 0 }) end
  return d
end

local ICON = {
  lantern = function(d) d.line({ 22, 16, 32, 6, 42, 16 }, 3); d.fill(20, 15, 24, 6); d.box(18, 21, 28, 30, 3); d.poly({ 32, 26, 39, 39, 32, 46, 25, 39 }); d.fill(15, 51, 34, 7) end,
  candle = function(d) d.box(24, 24, 16, 28, 3); d.line({ 24, 32, 28, 32, 28, 40, 32, 40, 32, 30, 40, 30 }, 2); d.poly({ 32, 4, 38, 14, 32, 21, 26, 14 }); d.fill(14, 52, 36, 6, 3) end,
  glass = function(d) d.line({ 40, 40, 57, 57 }, 8); d.disc(26, 26, 19, 5); d.line({ 16, 24, 20, 17, 26, 14 }, 3) end,
  key = function(d) d.disc(18, 20, 13, 5); d.line({ 27, 29, 54, 56 }, 5); d.line({ 44, 46, 51, 39 }, 5); d.line({ 52, 54, 58, 48 }, 5) end,
  letter = function(d) d.box(6, 14, 52, 38, 3); d.line({ 6, 14, 32, 36, 58, 14 }, 3); d.poly({ 32, 46, 23, 36, 25, 30, 32, 33, 39, 30, 41, 36 }) end,
  rose = function(d) d.line({ 32, 30, 30, 60 }, 3); d.poly({ 30, 48, 16, 38, 14, 48, 24, 53 }); d.poly({ 31, 44, 46, 36, 47, 46, 38, 50 }); d.disc(32, 20, 15, 3); d.line({ 22, 18, 32, 28, 42, 17 }, 3); d.line({ 27, 15, 32, 20, 38, 14 }, 3) end,
  potion = function(d) d.fill(25, 5, 14, 8); d.white({ 26, 13, 38, 13, 38, 26, 54, 54, 48, 59, 16, 59, 10, 54, 26, 26 }, 3); d.poly({ 18, 42, 46, 42, 52, 54, 47, 57, 17, 57, 12, 54 }); d.disc(27, 50, 3, 1); d.disc(37, 48, 2, 1); d.dot(33, 34, 2) end,
  ball = function(d) d.poly({ 14, 58, 20, 46, 44, 46, 50, 58 }); d.disc(32, 28, 22, 3); d.line({ 19, 27, 22, 18, 30, 13 }, 3); d.poly({ 36, 26, 38, 32, 44, 34, 38, 36, 36, 42, 34, 36, 28, 34, 34, 32 }) end,
  rocket = function(d) d.poly({ 20, 36, 10, 52, 22, 48 }); d.poly({ 44, 36, 54, 52, 42, 48 }); d.white({ 32, 4, 42, 18, 44, 46, 20, 46, 22, 18 }, 3); d.disc(32, 24, 6, 3); d.poly({ 26, 49, 38, 49, 32, 62 }) end,
  planet = function(d) d.disc(32, 32, 17, 3); d.line({ 20, 24, 42, 22 }, 2); d.line({ 18, 40, 45, 41 }, 2); d.line({ 16, 38, 5, 45, 8, 49, 30, 42, 52, 28, 59, 19, 54, 17, 47, 21 }, 3); d.dot(10, 12, 2); d.dot(54, 54, 2) end,
  compass = function(d) d.fill(28, 3, 8, 8); d.disc(32, 35, 24, 4); d.poly({ 42, 21, 36, 38, 28, 32 }); d.white({ 22, 49, 28, 32, 36, 38 }, 2); d.dot(32, 35, 2) end,
  boat = function(d) d.line({ 32, 6, 32, 46 }, 3); d.white({ 35, 10, 54, 40, 35, 40 }, 3); d.poly({ 28, 16, 28, 40, 12, 40 }); d.poly({ 6, 45, 58, 45, 48, 57, 16, 57 }); d.line({ 4, 61, 14, 59, 24, 62, 34, 59, 44, 62, 58, 59 }, 2) end,
  quill = function(d) d.white({ 54, 4, 56, 20, 44, 36, 30, 42, 34, 24, 42, 12 }, 3); d.line({ 52, 8, 24, 48 }, 2); d.poly({ 12, 46, 34, 46, 38, 60, 8, 60 }); d.fill(16, 41, 14, 5) end,
  hourglass = function(d) d.fill(12, 4, 40, 6); d.fill(12, 54, 40, 6); d.white({ 17, 10, 47, 10, 45, 22, 34, 32, 45, 42, 47, 54, 17, 54, 19, 42, 30, 32, 19, 22 }, 3); d.poly({ 23, 21, 41, 21, 32, 30 }); d.poly({ 21, 52, 43, 52, 32, 41 }) end,
  bulb = function(d) d.disc(32, 24, 16, 3); d.box(25, 40, 14, 12, 3); d.line({ 25, 46, 39, 46 }, 2); d.fill(28, 53, 8, 5); d.line({ 27, 26, 30, 32, 32, 26, 34, 32, 37, 26 }, 2); d.line({ 6, 24, 11, 24 }, 3); d.line({ 53, 24, 58, 24 }, 3); d.line({ 13, 6, 17, 10 }, 3); d.line({ 51, 6, 47, 10 }, 3) end,
  specs = function(d) d.disc(18, 36, 12, 4); d.disc(46, 36, 12, 4); d.line({ 30, 34, 34, 34 }, 4); d.line({ 6, 34, 10, 16, 16, 14 }, 3); d.line({ 58, 34, 54, 16, 48, 14 }, 3); d.line({ 13, 35, 18, 29 }, 2); d.line({ 41, 35, 46, 29 }, 2) end,
  leaf = function(d) d.white({ 52, 6, 56, 26, 44, 46, 22, 50, 12, 42, 14, 24, 30, 10 }, 3); d.line({ 48, 12, 22, 40, 8, 58 }, 3); d.line({ 36, 25, 34, 14 }, 2); d.line({ 37, 25, 50, 28 }, 2); d.line({ 26, 36, 20, 24 }, 2); d.line({ 27, 36, 42, 42 }, 2) end,
  shell = function(d) d.white({ 32, 56, 8, 34, 8, 22, 18, 12, 32, 8, 46, 12, 56, 22, 56, 34 }, 3); for _, x in ipairs({ 17, 27, 37, 47 }) do d.line({ 32, 55, x, x == 17 and 15 or x == 47 and 15 or 10 }, 2) end; d.fill(24, 54, 16, 5) end,
  star = function(d) local p = {}; for i = 0, 9 do local t, r = i * math.pi / 5, i % 2 == 0 and 28 or 12; p[#p + 1] = 32 + math.sin(t) * r; p[#p + 1] = 33 - math.cos(t) * r end; d.white(p, 3); d.line({ 32, 33, 32, 8 }, 2); d.line({ 32, 33, 56, 25 }, 2); d.line({ 32, 33, 47, 53 }, 2); d.line({ 32, 33, 17, 53 }, 2); d.line({ 32, 33, 8, 25 }, 2) end,
}
function E.icon(g, key, x, y, size) local f = ICON[key]; if f then f(pen(g, x, y, (size or 64) / 64)) end end

-- the scenes: 440 x 270, land mostly white with black accents (large black areas ghost on e-ink)
local function waves(d, y, x0, x1) for k = 0, 2 do local p = {}; for x = x0 + k * 14, x1 - k * 10, 20 do p[#p + 1] = x; p[#p + 1] = y + k * 18 + ((x // 20) % 2) * 5 end; d.line(p, 2) end end
local function sun(d, x, y, r) d.disc(x, y, r, 3); for i = 0, 11 do local t = i * math.pi / 6; d.line({ x + math.cos(t) * (r + 7), y + math.sin(t) * (r + 7), x + math.cos(t) * (r + 17), y + math.sin(t) * (r + 17) }, 3) end end
local function cloud(d, x, y) d.disc(x, y, 14, 2); d.disc(x + 38, y, 12, 2); d.disc(x + 19, y - 9, 18, 2); d.hole(x - 2, y - 6, 42, 16); d.line({ x - 6, y + 13, x + 44, y + 12 }, 2) end
local function pine(d, x, y, s) d.fill(x - 3 * s, y - 8 * s, 6 * s, 8 * s); d.poly({ x, y - 62 * s, x + 15 * s, y - 38 * s, x - 15 * s, y - 38 * s }); d.poly({ x, y - 48 * s, x + 21 * s, y - 22 * s, x - 21 * s, y - 22 * s }); d.poly({ x, y - 34 * s, x + 26 * s, y - 7 * s, x - 26 * s, y - 7 * s }) end
local function stars(d) for _, p in ipairs({ { 40, 40 }, { 96, 24 }, { 150, 62 }, { 214, 30 }, { 268, 58 }, { 330, 22 }, { 400, 60 }, { 60, 92 }, { 360, 96 } }) do d.poly({ p[1], p[2] - 6, p[1] + 2, p[2] - 2, p[1] + 6, p[2], p[1] + 2, p[2] + 2, p[1], p[2] + 6, p[1] - 2, p[2] + 2, p[1] - 6, p[2], p[1] - 2, p[2] - 2 }) end end
-- the traveller, seen from behind, with its little bag
local who = 'worm'
local function me(d, x, y)
  d.line({ x - 11, y - 23, x - 15, y - 31 }, 2); d.line({ x - 4, y - 23, x - 1, y - 31 }, 2); d.dot(x - 15, y - 32, 2); d.dot(x - 1, y - 32, 2)
  if who == 'ink' then for k = -1, 2 do d.line({ x - 7 + k * 6, y - 4, x - 9 + k * 8, y + 8 }, 4) end; d.disc(x - 6, y - 12, 13, 2)
  elseif who == 'dragon' then d.poly({ x + 2, y - 10, x + 24, y - 26, x + 16, y + 2 }); d.line({ x + 8, y + 6, x + 24, y + 8 }, 4); d.disc(x, y, 10, 2); d.disc(x - 7, y - 13, 11, 2)
  else d.disc(x + 13, y + 3, 8, 2); d.disc(x, y, 9, 2); d.disc(x - 7, y - 13, 11, 2) end
  d.dot(x - 11, y - 14, 1.5); d.dot(x - 4, y - 14, 1.5); d.fill(x + 6, y - 12, 13, 10, 2)
end
local SCENE = {
  light = function(d) sun(d, 80, 66, 20); cloud(d, 170, 50); d.white({ 250, 214, 290, 180, 350, 176, 440, 196, 440, 270, 250, 270 }, 3); d.white({ 316, 178, 326, 74, 358, 74, 368, 178 }, 3); d.poly({ 323, 104, 361, 104, 363, 126, 321, 126 }); d.poly({ 319, 148, 365, 148, 367, 168, 317, 168 }); d.box(324, 50, 36, 24, 3); d.fill(334, 56, 16, 14); d.poly({ 318, 50, 342, 28, 366, 50 }); d.line({ 318, 58, 230, 40 }, 2); d.line({ 318, 66, 226, 84 }, 2); waves(d, 214, 10, 246); me(d, 280, 196) end,
  peaks = function(d) sun(d, 360, 54, 18); d.white({ 0, 220, 90, 70, 170, 200, 170, 230, 0, 230 }, 3); d.poly({ 90, 70, 118, 116, 100, 108, 88, 122, 74, 104, 66, 110 }); d.white({ 250, 230, 340, 92, 440, 220, 440, 240, 250, 240 }, 3); d.poly({ 340, 92, 368, 128, 350, 122, 338, 136, 326, 120, 317, 127 }); d.white({ 110, 240, 220, 40, 330, 240 }, 3); d.poly({ 220, 40, 252, 98, 234, 90, 218, 108, 202, 88, 189, 97 }); d.line({ 220, 40, 220, 14 }, 3); d.poly({ 221, 14, 246, 21, 221, 28 }); d.line({ 0, 240, 440, 240 }, 3); pine(d, 40, 262, 0.7); pine(d, 400, 264, 0.8); me(d, 210, 256) end,
  city = function(d) stars(d); d.disc(376, 52, 20, 3); for _, b in ipairs({ { 10, 130, 60 }, { 76, 96, 50 }, { 132, 146, 66 }, { 250, 110, 54 }, { 310, 138, 62 }, { 378, 116, 52 } }) do d.box(b[1], b[2], b[3], 236 - b[2], 3); for y = b[2] + 14, 212, 26 do for x = b[1] + 10, b[1] + b[3] - 16, 20 do if (x + y) % 3 > 0 then d.fill(x, y, 9, 13) end end end end; d.white({ 196, 236, 196, 80, 218, 44, 240, 80, 240, 236 }, 3); d.disc(218, 96, 13, 3); d.line({ 218, 96, 218, 88 }, 2); d.line({ 218, 96, 225, 98 }, 2); d.line({ 0, 236, 440, 236 }, 3); d.line({ 160, 262, 160, 206 }, 4); d.box(152, 190, 16, 18, 3); d.dot(160, 199, 4); me(d, 190, 258) end,
  beach = function(d) sun(d, 220, 84, 24); d.line({ 0, 118, 440, 118 }, 3); waves(d, 134, 10, 430); d.line({ 0, 204, 90, 192, 210, 200, 330, 190, 440, 200 }, 3); d.line({ 330, 262, 330, 164 }, 4); d.white({ 268, 172, 296, 146, 330, 136, 364, 146, 392, 172 }, 3); d.poly({ 296, 172, 312, 140, 330, 136, 330, 172 }); d.poly({ 350, 172, 350, 141, 364, 146, 392, 172 }); d.white({ 60, 118, 84, 60, 84, 118 }, 3); d.poly({ 44, 118, 98, 118, 88, 130, 54, 130 }); me(d, 286, 246); d.disc(120, 240, 8, 2); d.dot(168, 250, 2); d.dot(190, 232, 2); d.dot(60, 252, 2) end,
  wood = function(d) d.disc(220, 60, 24, 3); for _, t in ipairs({ { 46, 224, 1.6 }, { 104, 212, 1.2 }, { 150, 222, 1.8 }, { 296, 220, 1.7 }, { 350, 210, 1.3 }, { 396, 226, 1.6 } }) do pine(d, t[1], t[2], t[3]) end; d.line({ 0, 226, 440, 226 }, 2); d.line({ 200, 226, 176, 270 }, 3); d.line({ 244, 226, 276, 270 }, 3); me(d, 222, 252); d.dot(258, 160, 2); d.dot(266, 160, 2); d.dot(190, 150, 2); d.dot(198, 150, 2) end,
  desert = function(d) sun(d, 90, 60, 24); d.line({ 0, 190, 80, 160, 170, 186, 260, 150, 350, 182, 440, 160 }, 3); d.line({ 0, 232, 110, 200, 230, 236, 330, 206, 440, 232 }, 3); d.fill(330, 60, 74, 8); d.white({ 338, 68, 396, 68, 392, 96, 372, 116, 392, 138, 396, 164, 338, 164, 342, 138, 362, 116, 342, 96 }, 3); d.fill(330, 164, 74, 8); d.poly({ 346, 92, 388, 92, 367, 112 }); d.poly({ 344, 162, 390, 162, 367, 138 }); d.line({ 200, 226, 200, 166 }, 8); d.line({ 200, 206, 180, 206, 180, 186 }, 6); d.line({ 200, 196, 220, 196, 220, 178 }, 6); me(d, 120, 240) end,
  moon = function(d) stars(d); d.disc(120, 90, 34, 3); d.poly({ 104, 66, 124, 62, 134, 78, 118, 88, 100, 82 }); d.poly({ 128, 98, 144, 94, 142, 112, 126, 116 }); d.white({ 0, 226, 90, 196, 220, 186, 350, 196, 440, 224, 440, 270, 0, 270 }, 3); d.line({ 60, 240, 74, 246, 96, 246, 108, 240 }, 2); d.line({ 330, 228, 342, 234, 362, 234, 374, 228 }, 2); d.white({ 300, 200, 304, 150, 320, 122, 336, 150, 340, 200 }, 3); d.disc(320, 156, 8, 3); d.poly({ 300, 180, 284, 208, 302, 200 }); d.poly({ 340, 180, 356, 208, 338, 200 }); me(d, 220, 220); d.line({ 180, 224, 180, 176 }, 3); d.poly({ 181, 176, 210, 184, 181, 194 }) end,
  castle = function(d) cloud(d, 50, 60); cloud(d, 350, 44); d.white({ 60, 240, 140, 190, 310, 190, 390, 240 }, 3); d.box(150, 116, 140, 90, 3); for x = 150, 270, 30 do d.box(x, 102, 18, 16, 3) end; for _, x in ipairs({ 126, 276 }) do d.box(x, 86, 40, 120, 3); d.poly({ x - 6, 86, x + 20, 44, x + 46, 86 }); d.fill(x + 14, 112, 12, 20, 5); d.line({ x + 20, 44, x + 20, 24 }, 2); d.poly({ x + 21, 24, x + 40, 30, x + 21, 36 }) end; d.fill(200, 160, 40, 46, 16); d.line({ 200, 206, 180, 268 }, 3); d.line({ 240, 206, 262, 268 }, 3); me(d, 224, 246); pine(d, 40, 262, 0.8); pine(d, 406, 262, 0.8) end,
  snow = function(d) for _, p in ipairs({ { 30, 40 }, { 80, 90 }, { 130, 30 }, { 190, 70 }, { 250, 34 }, { 310, 80 }, { 360, 40 }, { 410, 96 }, { 50, 140 }, { 226, 110 } }) do d.dot(p[1], p[2], 3) end; for _, h in ipairs({ { 60, 150, 90 }, { 180, 134, 100 }, { 314, 152, 84 } }) do local x, y, w = h[1], h[2], h[3]; d.box(x, y, w, 236 - y, 3); d.white({ x - 14, y + 4, x + w / 2, y - 44, x + w + 14, y + 4 }, 4); d.fill(x + w / 2 - 9, 236 - 34, 18, 34); d.box(x + 10, y + 16, 18, 18, 3); d.box(x + w - 28, y + 16, 18, 18, 3); d.line({ x + 19, y + 16, x + 19, y + 34 }, 2); d.line({ x + w - 19, y + 16, x + w - 19, y + 34 }, 2); d.box(x + w - 26, y - 44, 14, 26, 3) end; d.line({ 0, 236, 440, 236 }, 3); me(d, 164, 256); d.disc(296, 244, 12, 2); d.disc(296, 224, 9, 2); d.dot(293, 222, 1.5); d.dot(299, 222, 1.5) end,
  island = function(d) sun(d, 370, 58, 20); cloud(d, 60, 56); d.line({ 0, 176, 440, 176 }, 2); d.white({ 110, 204, 160, 180, 280, 178, 336, 204 }, 3); d.line({ 226, 182, 216, 130, 224, 86 }, 6); for _, l in ipairs({ { 224, 86, 180, 66, 150, 90 }, { 224, 86, 190, 88, 172, 118 }, { 224, 86, 262, 62, 298, 86 }, { 224, 86, 256, 88, 274, 116 }, { 224, 86, 224, 56, 204, 40 } }) do d.line(l, 6) end; d.dot(220, 94, 5); d.dot(231, 95, 5); waves(d, 216, 10, 430); me(d, 270, 176); d.poly({ 148, 190, 148, 148, 162, 148, 162, 190, 155, 181 }) end,
  balloon = function(d) cloud(d, 40, 200); cloud(d, 330, 220); cloud(d, 350, 70); cloud(d, 60, 70); d.disc(214, 96, 70, 3); d.line({ 214, 26, 186, 60, 182, 120, 200, 164 }, 2); d.line({ 214, 26, 242, 60, 246, 120, 228, 164 }, 2); d.poly({ 146, 84, 184, 78, 183, 112, 148, 116 }); d.poly({ 245, 78, 282, 84, 280, 116, 246, 112 }); d.poly({ 187, 78, 242, 78, 244, 112, 184, 112 }); d.line({ 174, 154, 194, 202 }, 2); d.line({ 254, 154, 234, 202 }, 2); me(d, 212, 206); d.box(190, 206, 48, 34, 3); d.line({ 190, 217, 238, 217 }, 2); d.line({ 190, 228, 238, 228 }, 2) end,
  train = function(d) stars(d); d.disc(60, 60, 18, 3); d.line({ 0, 170, 70, 130, 150, 168, 240, 120, 330, 166, 440, 130 }, 2); d.box(20, 172, 120, 56, 3, 6); d.box(152, 172, 120, 56, 3, 6); for _, x in ipairs({ 32, 68, 104, 164, 200, 236 }) do d.box(x, 184, 24, 20, 3) end; d.dot(212, 194, 6); d.fill(284, 164, 40, 64); d.hole(292, 174, 24, 20); d.box(324, 186, 82, 42, 3); d.fill(384, 160, 14, 26); d.poly({ 406, 228, 426, 240, 406, 240 }); d.disc(398, 142, 8, 2); d.disc(380, 124, 12, 2); d.disc(352, 106, 15, 2); for _, x in ipairs({ 44, 116, 176, 248, 304, 348, 386 }) do d.disc(x, 234, 10, 4) end; d.line({ 0, 246, 440, 246 }, 3); for x = 10, 430, 30 do d.line({ x, 248, x - 6, 258 }, 3) end; me(d, 82, 164) end,
}
-- a postcard at x, y, w wide (its height is w * 270 / 440), with its frame
function E.scene(g, key, x, y, w, kind)
  who = kind or 'worm'
  local s = w / 440
  local h = math.floor(270 * s)
  g:rect(x, y, w, h, { fill = true, color = 0 })
  if SCENE[key] then SCENE[key](pen(g, x, y, s)) end
  g:rect(x - 6, y - 6, w + 12, h + 12, { line_width = 2, radius = 4 })
  return h
end

return E
