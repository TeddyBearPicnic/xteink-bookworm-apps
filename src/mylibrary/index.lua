-- My Library 2 for XTOS Licorice (API 2.39): the books on this reader.
-- Shelf with covers, progress from the reader, search / sort / tags, book pages (rating, review,
-- notes, chapter guide, up next, more like this, author), Pick for me by mood and length,
-- reading stats with a streak calendar and month wrap-up, a yearly goal, Year in Books, badges,
-- wishlist, quote jar, to-buy list, reading order, a lock screen and a desk widget.
-- Data the reader can't give lives in the app's folder (XTApps\mylibrary\files, made on the PC by
-- tools/make_library.py): books.tsv, blurbs.tsv or (for a big library) a bl_NN.txt for each book,
-- authors.tsv, buy.tsv, ch_NN.txt, cs_/cl_NN.jpg.
-- What you enter is kept there too: user.txt, notes.txt, wish.txt, quotes.txt, set.txt.
-- Every ctx.* function is a method: colon calls. Nothing large is filled black (e-ink ghosting).

local W, H = 480, 800
local WPM = 250
local ERR = nil

------------------------------------------------------------------ small helpers

local function try(f) local ok, v = pcall(f); if ok then return v end return nil end
local function rd(name)
  local parts, off = {}, 0
  for _ = 1, 64 do
    local s = try(function() return ctx.storage:read(name, off, 65536) end)
    if type(s) ~= 'string' or s == '' then break end
    parts[#parts + 1] = s; off = off + #s
    if #s < 65536 then break end
  end
  if #parts == 0 then return nil end
  return table.concat(parts)
end
local function wr(name, s) return try(function() return ctx.storage:write(name, s) end) end
local function lines(s)
  local out = {}
  if not s then return out end
  for raw in (s .. '\n'):gmatch('([^\n]*)\n') do
    local l = raw:gsub('\r$', '')
    if l ~= '' then out[#out + 1] = l end
  end
  return out
end
local function split(l, sep)
  local out = {}
  for f in ((l or '') .. sep):gmatch('(.-)' .. sep) do out[#out + 1] = f end
  return out
end
local function esc(s) return (tostring(s or ''):gsub('\\', '\\\\'):gsub('\t', '\\t'):gsub('\n', '\\n')) end
local function unesc(s) return (tostring(s or ''):gsub('\\(.)', { t = '\t', n = '\n', ['\\'] = '\\' })) end
local function norm(s) return (tostring(s or ''):lower():gsub("[^%w]", '')) end
local function trim(s) return (tostring(s or ''):gsub('^%s+', ''):gsub('%s+$', '')) end

local function font(n) local F = ctx.fonts; return F and F[n] end
local function width(f, s) local ok, w = pcall(function() return f:measure(s) end); return (ok and type(w) == 'number') and w or #s * 11 end
local function drop_last(s) return (s:gsub('[%z\1-\127\192-\255][\128-\191]*$', '')) end
local function fit(fname, s, w)
  local f = font(fname); s = tostring(s or '')
  if width(f, s) <= w then return s end
  while #s > 1 and width(f, s .. '...') > w do s = drop_last(s) end
  return s .. '...'
end
local function wrap(fname, s, w, max_lines)
  local f, out, cur = font(fname), {}, ''
  for word in tostring(s or ''):gmatch('[^ \t\n]+') do
    local t = cur == '' and word or (cur .. ' ' .. word)
    if width(f, t) > w and cur ~= '' then
      out[#out + 1] = cur; cur = word
      if max_lines and #out >= max_lines then cur = ''; out[#out] = fit(fname, out[#out] .. ' ...', w); break end
    else cur = t end
  end
  if cur ~= '' then out[#out + 1] = cur end
  return out
end
local function text(gg, x, y, s, fname) gg:text(x, y, s, { font = font(fname or 'small') }) end
local function ctext(gg, x, w, y, s, fname) local f = fname or 'small'; text(gg, x + math.floor((w - width(font(f), s)) / 2), y, s, f) end
local function button(gg, x, y, w, h, label, on, fname)
  gg:rect(x, y, w, h, { line_width = on and 3 or 1 })
  ctext(gg, x, w, y + math.floor((h - 22) / 2), fit(fname or 'small', label, w - 8), fname or 'small')
end
local function bar(gg, x, y, w, h, frac)
  gg:rect(x, y, w, h)
  local fw = math.floor((w - 4) * math.max(0, math.min(1, frac or 0)))
  if fw > 0 then gg:rect(x + 2, y + 2, fw, h - 4, { fill = true }) end
end
local function hours(words)
  if (tonumber(words) or 0) <= 0 then return '-' end
  local m = math.floor(tonumber(words) / WPM + 0.5)
  if m < 60 then return m .. ' min' end
  local h = m / 60
  if h < 10 then return (string.format('%.1f h', h):gsub('%.0 h', ' h')) end
  return math.floor(h + 0.5) .. ' h'
end
local function plural(n, a, b) return n .. ' ' .. (n == 1 and a or b) end

------------------------------------------------------------------ dates (day numbers since 1970, local)

local function from_civil(y, m, d)
  if m <= 2 then y = y - 1 end
  local era = y // 400
  local yoe = y - era * 400
  local doy = (153 * (m + (m > 2 and -3 or 9)) + 2) // 5 + d - 1
  return era * 146097 + yoe * 365 + yoe // 4 - yoe // 100 + doy - 719468
end
local function civil(z)
  z = z + 719468
  local era = z // 146097
  local doe = z - era * 146097
  local yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
  local y = yoe + era * 400
  local doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
  local mp = (5 * doy + 2) // 153
  local d = doy - (153 * mp + 2) // 5 + 1
  local m = mp + (mp < 10 and 3 or -9)
  if m <= 2 then y = y + 1 end
  return y, m, d
end
local MON = { 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec' }
local MONTH = { 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December' }
local function ymd(day) local y, m, d = civil(day); return string.format('%04d-%02d-%02d', y, m, d) end
local function parse_day(s)
  local y, m, d = tostring(s or ''):match('^(%d%d%d%d)-(%d%d)-(%d%d)')
  if y then return from_civil(tonumber(y), tonumber(m), tonumber(d)) end
  return nil
end
local function short_date(day) if not day then return '-' end local _, m, d = civil(day); return MON[m] .. ' ' .. d end
local function today()
  local now = try(function() return ctx.clock:now() end)
  if type(now) == 'table' and tonumber(now.local_sec) and now.valid ~= false then return tonumber(now.local_sec) // 86400 end
  return from_civil(2026, 12, 18)
end

------------------------------------------------------------------ data

local BOOKS, BY_TITLE, BY_NORM, AUTHORS, BIO, BUY = {}, {}, {}, {}, {}, {}
local U = {}            -- title -> { st, r, s0, s1, rev }
local NOTES = {}        -- title -> { note, ... }
local WISH, QUOTES = {}, {}
local SET = { goal = 24, lock = 0, best = 0 }
local R = {}            -- book index -> { pct, sec, fin, first, last, id }
local SUM = nil         -- ctx.reader:summary()
local TODAY = 0
local AUTO = false       -- the books come from the reader itself

local MOODS = { 'cozy', 'funny', 'sad', 'mind-bending', 'tense', 'learn' }
local MOOD_LABEL = { cozy = 'Cozy', funny = 'Funny', sad = 'Sad', ['mind-bending'] = 'Mind-bend', tense = 'Tense', learn = 'Learn' }

local function load_books()
  BOOKS, BY_TITLE, BY_NORM, AUTHORS = {}, {}, {}, {}
  local blurbs = {}
  for _, l in ipairs(lines(rd('blurbs.tsv'))) do local f = split(l, '\t'); blurbs[f[1]] = f[2] end
  for _, l in ipairs(lines(rd('books.tsv'))) do
    local f = split(l, '\t')
    if #f >= 9 then
      local b = { id = f[1], t = f[2], a = f[3], s = f[4], n = tonumber(f[5]), g = {}, m = {},
                  w = tonumber(f[8]) or 0, ch = tonumber(f[9]) or 0, b = blurbs[f[2]] or '' }
      for x in (f[6] .. ','):gmatch('([^,]*),') do if x ~= '' then b.g[#b.g + 1] = x end end
      for x in (f[7] .. ','):gmatch('([^,]*),') do if x ~= '' then b.m[x] = true end end
      BOOKS[#BOOKS + 1] = b
      BY_TITLE[b.t] = #BOOKS
      BY_NORM[norm(b.t)] = #BOOKS
      AUTHORS[b.a] = (AUTHORS[b.a] or 0) + 1
    end
  end
  -- no list made on a computer: the books this reader has opened
  AUTO = #BOOKS == 0
  if AUTO and ctx.reader then
    pcall(function() ctx.budget:extend() end)
    local seen = try(function() return ctx.reader:all_books() end) or {}
    if type(seen) ~= 'table' or #seen == 0 then seen = try(function() return ctx.reader:books() end) or {} end
    for _, x in ipairs(seen) do
      local t = type(x) == 'table' and tostring(x.title or ''):gsub('[\t\n]', ' ') or ''
      if t ~= '' and not BY_TITLE[t] and #BOOKS < 300 then
        local a = tostring(x.author or ''):gsub('[\t\n]', ' ')
        if a == '' then a = 'Unknown author' end
        BOOKS[#BOOKS + 1] = { id = tostring(x.id or #BOOKS + 1), t = t, a = a, s = '', g = {}, m = {}, w = 0, ch = 0, b = '', auto = true }
        BY_TITLE[t] = #BOOKS
        BY_NORM[norm(t)] = #BOOKS
        AUTHORS[a] = (AUTHORS[a] or 0) + 1
      end
    end
  end
  for _, l in ipairs(lines(rd('authors.tsv'))) do local f = split(l, '\t'); BIO[f[1]] = f[2] end
  BUY = {}
  for _, l in ipairs(lines(rd('buy.tsv'))) do local f = split(l, '\t'); BUY[#BUY + 1] = { s = f[1], n = tonumber(f[2]), t = f[3] } end
end

local function load_user()
  U, NOTES, WISH, QUOTES = {}, {}, {}, {}
  for _, l in ipairs(lines(rd('user.txt'))) do
    local f = split(l, '\t')
    local t = unesc(f[1])
    if BY_TITLE[t] then
      U[t] = { st = f[2] ~= '' and f[2] or nil, r = tonumber(f[3]) or 0, s0 = tonumber(f[4]), s1 = tonumber(f[5]), rev = unesc(f[6] or '') }
    end
  end
  -- My Library 1's statuses
  if not rd('user.txt') then
    for _, l in ipairs(lines(rd('status.txt'))) do
      local s, t = l:match('^(%a+)\t(.+)$')
      if s and BY_TITLE[t] then U[t] = { st = s, r = 0, rev = '' } end
    end
  end
  for _, l in ipairs(lines(rd('notes.txt'))) do
    local f = split(l, '\t')
    local t = unesc(f[1])
    if BY_TITLE[t] then NOTES[t] = NOTES[t] or {}; table.insert(NOTES[t], unesc(f[2] or '')) end
  end
  for _, l in ipairs(lines(rd('wish.txt'))) do WISH[#WISH + 1] = unesc(l) end
  for _, l in ipairs(lines(rd('quotes.txt'))) do QUOTES[#QUOTES + 1] = unesc(l) end
  for k, v in (rd('set.txt') or ''):gmatch('([%w_]+)=([^\n]*)') do SET[k] = tonumber(v) or v end
end

local function save_user()
  local out = {}
  for t, u in pairs(U) do
    if u.st or (u.r or 0) > 0 or (u.rev or '') ~= '' or u.s0 or u.s1 then
      out[#out + 1] = table.concat({ esc(t), u.st or '', tostring(u.r or 0), u.s0 and tostring(u.s0) or '', u.s1 and tostring(u.s1) or '', esc(u.rev or '') }, '\t')
    end
  end
  table.sort(out)
  wr('user.txt', table.concat(out, '\n'))
end
local function save_notes()
  local out = {}
  for t, list in pairs(NOTES) do for _, n in ipairs(list) do out[#out + 1] = esc(t) .. '\t' .. esc(n) end end
  wr('notes.txt', table.concat(out, '\n'))
end
local function save_list(name, list) local out = {}; for _, x in ipairs(list) do out[#out + 1] = esc(x) end; wr(name, table.concat(out, '\n')) end
local function save_set() local out = {}; for k, v in pairs(SET) do out[#out + 1] = k .. '=' .. tostring(v) end; table.sort(out); wr('set.txt', table.concat(out, '\n')) end

-- a book's description: read only when its page is open, so a big library does not fill the memory
local BLURB = {}
local function blurb_of(b)
  if b.b ~= '' then return b.b end
  if BLURB.id ~= b.id then BLURB = { id = b.id, t = b.auto and '' or (rd('bl_' .. b.id .. '.txt') or ''):gsub('%s+$', '') } end
  return BLURB.t
end

local function user(b) local u = U[b.t]; if not u then u = { r = 0, rev = '' }; U[b.t] = u end; return u end
local function status(b) local u = U[b.t]; return u and u.st or nil end
local function set_status(b, st)
  local u = user(b)
  if u.st == st then u.st = nil; save_user(); return end
  u.st = st
  if st == 'reading' and not u.s0 then u.s0 = TODAY end
  if st == 'read' then u.s0 = u.s0 or (R[BY_TITLE[b.t]] and R[BY_TITLE[b.t]].first) or TODAY; u.s1 = TODAY end
  if st == 'want' then u.s1 = nil end
  save_user()
end

-- the reader's own records, matched to our books by title
local function load_reader()
  R = {}
  local RD = ctx.reader
  if not RD then return end
  pcall(function() ctx.budget:extend() end)
  local function match(title)
    local k = norm(title)
    if BY_NORM[k] then return BY_NORM[k] end
    for nk, i in pairs(BY_NORM) do if #nk >= 6 and (k:sub(1, #nk) == nk or nk:sub(1, #k) == k) and #k >= 6 then return i end end
    return nil
  end
  for _, b in ipairs(try(function() return RD:all_books() end) or {}) do
    if type(b) == 'table' then
      local i = match(b.title)
      if i then R[i] = { id = b.id, sec = tonumber(b.sec) or 0, fin = b.finished == true, first = parse_day(b.first_date), last = parse_day(b.last_date) } end
    end
  end
  for _, b in ipairs(try(function() return RD:books() end) or {}) do
    if type(b) == 'table' then
      local i = match(b.title)
      if i then
        local r = R[i] or {}
        R[i] = r
        r.id = r.id or b.id
        r.pct = tonumber(b.percent)
        r.sec = tonumber(b.read_sec) or r.sec or 0
        if b.finished ~= nil then r.fin = b.finished == true end
      end
    end
  end
  -- a book's length from how long its read part took (about: at 250 words a minute)
  if AUTO then
    for i, r in pairs(R) do
      local p = r.fin and 100 or r.pct or 0
      if p >= 5 and (r.sec or 0) >= 600 then BOOKS[i].w = math.floor(r.sec / 60 * WPM * 100 / p) end
    end
  end
  SUM = try(function() return RD:summary() end)
  -- the reader fills in what you haven't set: started books are reading, finished ones read
  local changed = false
  for i, r in pairs(R) do
    local b, u = BOOKS[i], user(BOOKS[i])
    if r.fin then
      r.pct = 100
      if u.st ~= 'read' then u.st = 'read'; u.s1 = r.last or TODAY; changed = true end
      if not u.s0 and r.first then u.s0 = r.first; changed = true end
    elseif (r.pct or 0) > 0 and not u.st then
      u.st = 'reading'; u.s0 = r.first or TODAY; changed = true
    end
    if b and u.st == 'reading' and not u.s0 and r.first then u.s0 = r.first; changed = true end
  end
  if changed then save_user() end
  if SUM and tonumber(SUM.streak_days) and tonumber(SUM.streak_days) > (tonumber(SET.best) or 0) then SET.best = tonumber(SUM.streak_days); save_set() end
end

local function pct(i) local r = R[i]; if r and r.fin then return 100 end; return r and r.pct or nil end
local function left_words(i) local p = pct(i) or 0; return math.floor(BOOKS[i].w * (100 - p) / 100) end

------------------------------------------------------------------ covers (at most 8 decoded at once)

local IMG, IMG_N = {}, 0
local function release_all()
  for _, im in pairs(IMG) do if im then pcall(function() im:release() end) end end
  IMG, IMG_N = {}, 0
end
local function cover(name)
  if IMG[name] ~= nil then return IMG[name] or nil end
  if IMG_N >= 8 then release_all() end
  local data = rd(name)
  local im = data and ctx.image and try(function() return ctx.image:decode(data) end) or nil
  IMG[name] = im or false
  if im then IMG_N = IMG_N + 1 end
  return im
end
-- without a picture: a plain cover with the title on it
local function plain_cover(gg, b, x, y, w, h)
  gg:rect(x, y, w, h, { line_width = 2, radius = 4 })
  if w < 100 then
    local c = b.t:gsub('^The ', ''):match('[%z\1-\127\194-\244][\128-\191]*') or '?'
    text(gg, x + (w - width(font('large'), c)) // 2, y + h // 2 - 18, c, 'large')
    return
  end
  gg:rect(x + 8, y + 8, w - 16, h - 16, { line_width = 1 })
  local ty = y + 26
  for _, l in ipairs(wrap('small', b.t, w - 32, 5)) do text(gg, x + (w - width(font('small'), l)) // 2, ty, l); ty = ty + 24 end
  gg:line(x + w // 2 - 20, ty + 8, x + w // 2 + 20, ty + 8, { line_width = 2 })
  local a = fit('small', b.a, w - 28)
  text(gg, x + (w - width(font('small'), a)) // 2, y + h - 40, a)
end
-- the reader's own cover of a book: slow (0.7 s), so only for one book on a page
local function reader_cover(b)
  local name = 'r:' .. b.id
  if IMG[name] ~= nil then return IMG[name] or nil end
  if IMG_N >= 8 then release_all() end
  local im = ctx.reader and try(function() return ctx.reader:cover(b.id) end) or nil
  IMG[name] = im or false
  if im then IMG_N = IMG_N + 1 end
  return im
end
local function draw_cover(gg, b, x, y, small, one)
  if b.auto then
    local im = one and reader_cover(b)
    local iw, ih = im and tonumber(im.width) or 150, im and tonumber(im.height) or 225
    local k = math.min(150 / iw, 225 / ih)
    if not (im and pcall(function() gg:image(im, x, y, { w = math.floor(iw * k), h = math.floor(ih * k) }) end)) then plain_cover(gg, b, x, y, small and 48 or 150, small and 72 or 225) end
    return
  end
  local im = cover((small and 'cs_' or 'cl_') .. b.id .. '.jpg')
  if im then pcall(function() gg:image(im, x, y) end) else plain_cover(gg, b, x, y, small and 48 or 150, small and 72 or 225) end
end

------------------------------------------------------------------ state

local view, back = 'shelf', {}
local page = { shelf = 1, list = 1, chapters = 1, year = 1, badges = 1, similar = 1, author = 1, notes = 1, tags = 1, authors = 1 }
local show, sort, tag, query = 'all', 'title', nil, ''
local sel = nil            -- book index on the book page
local author_sel = nil
local list_kind = nil      -- 'wish' | 'quotes' | 'buy' | 'order'
local cal_off = 0          -- months back from this one on the stats page
local pick_mood, pick_len, picked = 'any', 'any', nil
local seed = 7
local hits = {}            -- this frame's tappable boxes: { x, y, w, h, fn }

local function hit(x, y, w, h, fn) hits[#hits + 1] = { x, y, w, h, fn } end
local function go(v) back[#back + 1] = { view = view, sel = sel, author = author_sel, kind = list_kind }; view = v; release_all() end
local function go_back()
  local b = table.remove(back)
  if not b then return false end
  view, sel, author_sel, list_kind = b.view, b.sel, b.author, b.kind
  release_all()
  return true
end
local function open_book(i) go('book'); sel = i end
local function ask(title, initial, fn)
  pcall(function() ctx.input:text({ title = title, text = initial or '' }, function(_, s) if s then fn(trim(s)) end; pcall(function() ctx:invalidate() end) end) end)
end
local function confirm(title, msg, fn)
  local ok = pcall(function() ctx.dialog:confirm({ title = title, text = msg }, function(_, yes) if yes then fn() end; pcall(function() ctx:invalidate() end) end) end)
  if not ok then fn() end
end

------------------------------------------------------------------ frame: tabs and footer

local TABS = { { 'Shelf', 'shelf' }, { 'Pick', 'pick' }, { 'Stats', 'stats' }, { 'More', 'more' } }
local ROOT = { shelf = 'shelf', book = 'shelf', chapters = 'shelf', similar = 'shelf', notes = 'shelf', tags = 'shelf',
               pick = 'pick', stats = 'stats', year = 'stats', badges = 'stats',
               more = 'more', list = 'more', author = 'more', authors = 'more' }
local function draw_tabs(gg)
  local tw = (W - 8) // #TABS
  for k, t in ipairs(TABS) do
    local x = 4 + (k - 1) * tw
    button(gg, x, 6, tw - 4, 44, t[1], ROOT[view] == t[2], 'medium')
    hit(x, 0, tw - 4, 54, function() back = {}; view = t[2]; release_all(); if t[2] == 'pick' then picked = nil end end)
  end
end
local function count(st) local n = 0; for _, b in ipairs(BOOKS) do if status(b) == st then n = n + 1 end end; return n end
local function draw_footer(gg, msg)
  gg:line(0, H - 40, W, H - 40)
  text(gg, 10, H - 30, msg or (#BOOKS .. ' books   read ' .. count('read') .. '   reading ' .. count('reading') .. '   want ' .. count('want')))
end
local function pager(gg, y, n, per, key, short)
  local pages = math.max(1, math.ceil(n / per))
  if page[key] > pages then page[key] = pages end
  if pages > 1 then
    button(gg, 10, y, 90, 40, '< Prev', false)
    if short then text(gg, 106, y + 9, page[key] .. '/' .. pages) else ctext(gg, 100, W - 200, y + 9, page[key] .. ' / ' .. pages) end
    button(gg, W - 100, y, 90, 40, 'Next >', false)
    hit(10, y, 90, 40, function() page[key] = math.max(1, page[key] - 1); release_all() end)
    hit(W - 100, y, 90, 40, function() page[key] = math.min(pages, page[key] + 1); release_all() end)
  end
  return pages
end

------------------------------------------------------------------ shelf

local SHOWS = { 'all', 'want', 'reading', 'read', 'unread' }
local SHOW_LABEL = { all = 'All books', want = 'Want', reading = 'Reading', read = 'Read', unread = 'Not started' }
local SORTS = { 'title', 'author', 'length', 'recent', 'rating' }
local SORT_LABEL = { title = 'Title', author = 'Author', length = 'Length', recent = 'Recent', rating = 'Rating' }
local function cycle(list, v) for k, x in ipairs(list) do if x == v then return list[k % #list + 1] end end; return list[1] end
local function sortkey(t) return (t:lower():gsub('^the ', ''):gsub('^a ', ''):gsub('^an ', '')) end
local function has_tag(b, t) for _, g in ipairs(b.g) do if g == t then return true end end; return false end

local function shelf_list()
  local out, q = {}, query:lower()
  for i, b in ipairs(BOOKS) do
    local st = status(b)
    local ok = show == 'all' or st == show or (show == 'unread' and not st)
    if ok and tag and not has_tag(b, tag) then ok = false end
    if ok and q ~= '' then
      ok = (b.t .. ' ' .. b.a .. ' ' .. b.s .. ' ' .. table.concat(b.g, ' ')):lower():find(q, 1, true) ~= nil
    end
    if ok then out[#out + 1] = i end
  end
  local function recent(i) local u, r = U[BOOKS[i].t], R[i]; return math.max(u and (u.s1 or u.s0) or 0, r and r.last or 0) end
  table.sort(out, function(a, c)
    local A, C = BOOKS[a], BOOKS[c]
    if sort == 'author' then
      local x, y = A.a:match('(%S+)$') .. A.a, C.a:match('(%S+)$') .. C.a
      if x ~= y then return x < y end
      if A.s ~= '' and A.s == C.s then return (A.n or 0) < (C.n or 0) end
    elseif sort == 'length' then if A.w ~= C.w then return A.w < C.w end
    elseif sort == 'recent' then local x, y = recent(a), recent(c); if x ~= y then return x > y end
    elseif sort == 'rating' then local x, y = (U[A.t] and U[A.t].r or 0), (U[C.t] and U[C.t].r or 0); if x ~= y then return x > y end end
    return sortkey(A.t) < sortkey(C.t)
  end)
  return out
end

local ROW, LIST_TOP, PER = 82, 110, 7
local MARK = { want = 'Want', reading = 'Reading', read = 'Read' }
local function stars(r) r = r or 0; if r <= 0 then return '' end; return string.rep('*', r) end

local function book_line2(i)
  local b = BOOKS[i]
  local p, st = pct(i), status(b)
  local parts = { b.a }
  if b.s ~= '' then parts[#parts + 1] = b.s .. ' ' .. (b.n or '') end
  if st == 'read' then if U[b.t] and (U[b.t].r or 0) > 0 then parts[#parts + 1] = stars(U[b.t].r) end
  elseif b.w <= 0 then
  elseif p and p > 0 then parts[#parts + 1] = hours(left_words(i)) .. ' left'
  else parts[#parts + 1] = hours(b.w) end
  return table.concat(parts, ' · ')
end

local function draw_shelf(gg)
  local cw = (W - 8) // 4
  local chips = {
    { SHOW_LABEL[show], function() show = cycle(SHOWS, show); page.shelf = 1 end },
    { 'By ' .. SORT_LABEL[sort]:lower(), function() sort = cycle(SORTS, sort); page.shelf = 1 end },
    { tag or 'Any tag', function() if tag then tag = nil; page.shelf = 1 else go('tags') end end },
    { query ~= '' and ('"' .. query .. '"') or 'Search', function()
        if query ~= '' then query = ''; page.shelf = 1 else ask('Search title, author, series or tag', '', function(s) query = s; page.shelf = 1 end) end
      end },
  }
  for k, c in ipairs(chips) do
    local x = 4 + (k - 1) * cw
    local on = (k == 1 and show ~= 'all') or (k == 3 and tag ~= nil) or (k == 4 and query ~= '')
    button(gg, x, 58, cw - 4, 42, c[1], on)
    hit(x, 58, cw - 4, 42, c[2])
  end
  local list = shelf_list()
  if #BOOKS == 0 then
    local y = LIST_TOP + 20
    text(gg, 20, y, 'No books yet', 'medium'); y = y + 40
    for _, l in ipairs(wrap('small', 'Open a book on this reader and it appears here, with its cover and how far you are. To see every book at once, with moods and chapters, make a list on a computer: github.com/TeddyBearPicnic/xteink-bookworm-apps', W - 40, 9)) do text(gg, 20, y, l); y = y + 24 end
    return
  end
  if #list == 0 then text(gg, 20, LIST_TOP + 20, 'Nothing here. Tap a framed chip to clear it.', 'medium'); return end
  local wall = SET.shelf ~= 'list'                  -- a wall of six covers, or the list
  local bx = (W - 150) // 2
  button(gg, bx, H - 92, 150, 40, wall and 'See as list' or 'See covers', false)
  hit(bx, H - 92, 150, 40, function() SET.shelf = wall and 'list' or 'wall'; page.shelf = 1; save_set(); release_all() end)
  if wall then
    pager(gg, H - 92, #list, 6, 'shelf', true)
    for r = 1, 6 do
      local i = list[(page.shelf - 1) * 6 + r]
      if not i then break end
      local b = BOOKS[i]
      local x, y = 8 + ((r - 1) % 3) * 157, 112 + ((r - 1) // 3) * 292
      draw_cover(gg, b, x, y, false)
      gg:rect(x - 1, y - 1, 152, 227, { line_width = 2, radius = 1 })
      local p, st = pct(i), status(b)
      if st == 'reading' or (p and p > 0 and p < 100) then bar(gg, x, y + 230, 150, 10, (p or 0) / 100)
      elseif st then
        local m = MARK[st]
        local mw = width(font('small'), m) + 16
        gg:rect(x + 150 - mw, y, mw, 26, { fill = true, color = 0 }); gg:rect(x + 150 - mw, y, mw, 26, { line_width = 2, radius = 1 })
        text(gg, x + 158 - mw, y + 3, m)
      end
      text(gg, x, y + 242, fit('small', b.t, 150))
      text(gg, x, y + 262, fit('small', st == 'read' and stars(U[b.t] and U[b.t].r) ~= '' and stars(U[b.t].r) or b.a, 150))
      hit(x - 4, y, 157, 288, function() open_book(i) end)
    end
    return
  end
  pager(gg, H - 92, #list, PER, 'shelf', true)
  for r = 1, PER do
    local i = list[(page.shelf - 1) * PER + r]
    if not i then break end
    local b, y = BOOKS[i], LIST_TOP + (r - 1) * ROW
    draw_cover(gg, b, 8, y + 2, true)
    text(gg, 66, y + 4, fit('medium', b.t, W - 76), 'medium')
    text(gg, 66, y + 32, fit('small', book_line2(i), W - 76))
    local p, st = pct(i), status(b)
    if st == 'reading' or (p and p > 0 and p < 100) then
      bar(gg, 66, y + 56, 260, 12, (p or 0) / 100)
      text(gg, 334, y + 52, (p and (p .. '%') or 'no progress yet'))
    elseif st then text(gg, 66, y + 52, MARK[st]) end
    gg:line(66, y + ROW - 2, W - 10, y + ROW - 2)
    hit(0, y, W, ROW, function() open_book(i) end)
  end
end

local function draw_tags(gg)
  local counts, names = {}, {}
  for _, b in ipairs(BOOKS) do for _, g in ipairs(b.g) do if not counts[g] then names[#names + 1] = g end; counts[g] = (counts[g] or 0) + 1 end end
  table.sort(names)
  text(gg, 14, 62, 'Show books tagged', 'medium')
  local cw = (W - 12) // 3
  for k, g in ipairs(names) do
    local x, y = 6 + ((k - 1) % 3) * cw, 100 + ((k - 1) // 3) * 56
    button(gg, x, y, cw - 6, 48, g .. ' (' .. counts[g] .. ')', tag == g)
    hit(x, y, cw - 6, 48, function() tag = g; page.shelf = 1; go_back() end)
  end
end

------------------------------------------------------------------ book page

local function series_books(b)
  local out = {}
  if b.s == '' then return out end
  for i, x in ipairs(BOOKS) do if x.s == b.s then out[#out + 1] = i end end
  table.sort(out, function(a, c) return (BOOKS[a].n or 0) < (BOOKS[c].n or 0) end)
  return out
end
local function up_next(b)
  for _, i in ipairs(series_books(b)) do
    if (BOOKS[i].n or 0) > (b.n or 0) and status(BOOKS[i]) ~= 'read' then return i end
  end
  return nil
end

-- minutes a day over the last two weeks (days without reading count too), and what a book has left at it
local PACE
local month_data, fmt_min
local function pace()
  if PACE then return PACE end
  local sum = 0
  for k = 0, 13 do
    local y, m = civil(TODAY - k)
    sum = sum + (month_data(y, m).mins[TODAY - k] or 0)
  end
  PACE = sum / 14
  return PACE
end
local function days_for(words)
  local p = pace()
  if (words or 0) <= 0 then return nil end
  if p < 2 then return nil end
  return math.max(1, math.ceil(words / WPM / p))
end
-- four numbers under the cover: where you are in it, or what it would take
local function reading_cells(b, u)
  local r, p = R[sel], pct(sel)
  local sec = r and r.sec or 0
  if u.st == 'read' or p == 100 then
    local took = u.s0 and u.s1 and u.s1 >= u.s0 and (u.s1 - u.s0 + 1) or nil
    return { { u.s1 and short_date(u.s1) or '-', 'finished' }, took and { took, took == 1 and 'day' or 'days' } or { b.ch > 0 and b.ch or '-', b.ch == 1 and 'chapter' or 'chapters' },
             { sec >= 60 and fmt_min(sec / 60) or hours(b.w), 'reading' }, { b.w > 0 and math.floor(b.w / 275) or '-', b.auto and 'pages, about' or 'pages' } }
  elseif p and p > 0 or u.st == 'reading' then
    local left = left_words(sel)
    local d = days_for(left)
    return { { (p or 0) .. '%', 'read' }, { hours(left), 'left' }, { u.s0 and short_date(u.s0) or '-', 'started' }, { d and short_date(TODAY + d) or '-', 'done by about' } }
  end
  local d = days_for(b.w)
  return { { hours(b.w), 'to read' }, { b.w > 0 and math.floor(b.w / 275) or '-', b.auto and 'pages, about' or 'pages' }, { b.ch > 0 and b.ch or '-', b.ch == 1 and 'chapter' or 'chapters' }, { d and plural(d, 'day', 'days') or '-', 'at your pace' } }
end

local function draw_book(gg)
  local b = BOOKS[sel]
  if not b then go_back(); return end
  local u = U[b.t] or { r = 0, rev = '' }
  draw_cover(gg, b, 12, 62, false, true)
  local x, w, y = 176, W - 186, 62
  for _, l in ipairs(wrap('medium', b.t, w, 3)) do text(gg, x, y, l, 'medium'); y = y + 28 end
  y = y + 4
  text(gg, x, y, fit('small', 'by ' .. b.a .. '  >', w)); gg:line(x, y + 22, x + math.min(w, width(font('small'), 'by ' .. b.a .. '  >')), y + 22)
  local ay = y
  hit(x, ay - 4, w, 30, function() go('author'); author_sel = b.a end)
  y = y + 28
  if b.s ~= '' then
    local n = #series_books(b)
    text(gg, x, y, fit('small', b.s .. ': book ' .. (b.n or '?') .. ' of ' .. n .. ' here', w)); y = y + 24
  end
  local tags = {}
  for _, t in ipairs(b.g) do tags[#tags + 1] = t end
  for _, m in ipairs(MOODS) do if b.m[m] then tags[#tags + 1] = MOOD_LABEL[m] end end
  text(gg, x, y, fit('small', #tags > 0 and table.concat(tags, ' · ') or b.w > 0 and ('about ' .. hours(b.w)) or '', w)); y = y + 26
  local p = pct(sel)
  if p then
    bar(gg, x, y + 4, w - 70, 14, p / 100); text(gg, x + w - 62, y, p .. '%'); y = y + 24
  end
  -- stars
  local function star(cx, cy, full)
    local pts = {}
    for i = 0, 9 do
      local t, q = i * math.pi / 5, i % 2 == 0 and 15 or 6.5
      pts[#pts + 1] = math.floor(cx + math.sin(t) * q + 0.5); pts[#pts + 1] = math.floor(cy - math.cos(t) * q + 0.5)
    end
    if full then gg:polygon(pts, { fill = true }) else gg:polygon(pts, { line_width = 2 }) end
  end
  local sy = math.max(y + 4, 250)
  for k = 1, 5 do
    local sx = x + (k - 1) * 44
    star(sx + 19, sy + 18, (u.r or 0) >= k)
    hit(sx, sy - 4, 42, 42, function() local uu = user(b); uu.r = (uu.r == k) and 0 or k; save_user() end)
  end
  -- blurb and review
  local by = math.max(296, sy + 46)
  local rev_lines = (u.rev or '') ~= '' and wrap('small', 'Your review: ' .. u.rev, W - 28, 3) or {}
  local blurb = blurb_of(b)
  if blurb == '' then blurb = 'No description for this one.' end
  local room = math.max(2, (446 - by) // 24 - #rev_lines)
  for _, l in ipairs(wrap('small', blurb, W - 28, room)) do text(gg, 14, by, l); by = by + 24 end
  for _, l in ipairs(rev_lines) do text(gg, 14, by, l); by = by + 24 end
  for k, c in ipairs(reading_cells(b, u)) do
    local cw, cx = (W - 12) // 4, 4 + (k - 1) * ((W - 12) // 4)
    gg:rect(cx, 456, cw - 6, 72, { line_width = 1, radius = 12 })
    ctext(gg, cx, cw - 6, 468, fit('medium', c[1], cw - 14), 'medium')
    ctext(gg, cx, cw - 6, 500, fit('small', c[2], cw - 10))
  end
  -- buttons
  local bw = (W - 12) // 3
  local rows = {
    { { 'Want to read', function() set_status(b, 'want') end, u.st == 'want' },
      { 'Reading now', function() set_status(b, 'reading') end, u.st == 'reading' },
      { 'Read', function() set_status(b, 'read') end, u.st == 'read' } },
    { { (u.rev or '') ~= '' and 'Edit review' or 'Review', function() ask('One-line review of ' .. b.t, u.rev, function(s) user(b).rev = s; save_user() end) end },
      { 'Notes (' .. #(NOTES[b.t] or {}) .. ')', function() go('notes') end },
      { 'Chapters', function() page.chapters = 1; go('chapters') end } },
    { { 'More like this', function() go('similar') end },
      { up_next(b) and 'Up next >' or 'Up next: -', function() local n = up_next(b); if n then sel = n; release_all() end end, false, up_next(b) ~= nil },
      { 'Back', function() go_back() end } },
  }
  for rr, row in ipairs(rows) do
    local yy = 540 + (rr - 1) * 62
    for k, c in ipairs(row) do
      local xx = 4 + (k - 1) * bw
      button(gg, xx, yy, bw - 6, 54, c[1], c[3])
      if c[4] ~= false then hit(xx, yy, bw - 6, 54, c[2]) end
    end
  end
end

local function draw_chapters(gg)
  local b = BOOKS[sel]
  if not b then go_back(); return end
  local ch = {}
  for _, l in ipairs(lines(rd('ch_' .. b.id .. '.txt'))) do local f = split(l, '\t'); ch[#ch + 1] = { f[1], tonumber(f[2]) or 0 } end
  text(gg, 14, 60, fit('medium', b.t, W - 28), 'medium')
  if #ch == 0 then
    for k, l in ipairs(wrap('small', 'The chapters of this book are not known here. The list made on a computer adds them.', W - 28, 3)) do text(gg, 14, 96 + (k - 1) * 24, l) end
    return
  end
  text(gg, 14, 90, 'Minutes per chapter. * = under 15 min, good for bedtime.')
  local per = 15
  pager(gg, H - 92, #ch, per, 'chapters')
  for r = 1, per do
    local k = (page.chapters - 1) * per + r
    local c = ch[k]
    if not c then break end
    local y = 120 + (r - 1) * 36
    local m = math.max(1, math.floor(c[2] / WPM + 0.5))
    text(gg, 14, y, (m < 15 and '* ' or '  ') .. fit('small', c[1], W - 120))
    local s = m .. ' min'
    text(gg, W - 14 - width(font('small'), s), y, s)
  end
  if #ch == 0 then text(gg, 14, 130, 'No chapter list in this book.', 'medium') end
end

local function similar(i)
  local b, out = BOOKS[i], {}
  for j, x in ipairs(BOOKS) do
    if j ~= i then
      local sc, why = 0, {}
      if x.a == b.a then sc = sc + 3; why[#why + 1] = 'same author' end
      local sg = 0
      for _, g in ipairs(x.g) do if has_tag(b, g) then sg = sg + 1; why[#why + 1] = g end end
      sc = sc + sg * 2
      for m in pairs(x.m) do if b.m[m] then sc = sc + 1; why[#why + 1] = MOOD_LABEL[m] end end
      if x.s ~= '' and x.s == b.s then sc = sc - 2 end      -- the series has its own button
      if status(x) == 'read' then sc = sc - 1 end
      if sc >= 3 then out[#out + 1] = { j, sc, table.concat(why, ', ') } end
    end
  end
  table.sort(out, function(p, q) if p[2] ~= q[2] then return p[2] > q[2] end; return p[1] < q[1] end)
  return out
end
local function draw_similar(gg)
  local b = BOOKS[sel]
  if not b then go_back(); return end
  text(gg, 14, 60, 'If you liked', 'small')
  text(gg, 14, 82, fit('medium', b.t, W - 28), 'medium')
  local list = similar(sel)
  for r = 1, math.min(#list, 9) do
    local j, why = list[r][1], list[r][3]
    local y = 124 + (r - 1) * 66
    text(gg, 14, y, fit('medium', BOOKS[j].t, W - 28), 'medium')
    text(gg, 14, y + 28, fit('small', BOOKS[j].a .. ' · ' .. why, W - 28))
    gg:line(14, y + 58, W - 14, y + 58)
    hit(0, y, W, 62, function() sel = j; view = 'book'; release_all() end)
  end
  if #list == 0 then text(gg, 14, 130, 'Nothing close on this reader.', 'medium') end
end

local function draw_notes(gg)
  local b = BOOKS[sel]
  if not b then go_back(); return end
  NOTES[b.t] = NOTES[b.t] or {}
  local list = NOTES[b.t]
  text(gg, 14, 60, fit('medium', 'Notes: ' .. b.t, W - 28), 'medium')
  button(gg, 14, 96, W - 28, 50, '+ Add a note', false, 'medium')
  hit(14, 96, W - 28, 50, function() ask('Note on ' .. b.t, '', function(s) if s ~= '' then table.insert(list, s); save_notes() end end) end)
  local y = 160
  for k, n in ipairs(list) do
    local ls = wrap('small', n, W - 40, 3)
    if y + #ls * 24 > H - 100 then break end
    local y0 = y
    for _, l in ipairs(ls) do text(gg, 20, y, l); y = y + 24 end
    gg:line(14, y + 4, W - 14, y + 4)
    hit(0, y0, W, y - y0 + 8, function() confirm('Delete note?', n, function() table.remove(list, k); save_notes() end) end)
    y = y + 12
  end
  text(gg, 14, H - 70, 'Tap a note to delete it.')
end

------------------------------------------------------------------ authors

local function draw_authors(gg)
  local names = {}
  for a in pairs(AUTHORS) do names[#names + 1] = a end
  table.sort(names, function(p, q) return (p:match('(%S+)$') .. p) < (q:match('(%S+)$') .. q) end)
  text(gg, 14, 60, 'Authors', 'medium')
  local per = 13
  pager(gg, H - 92, #names, per, 'authors')
  for r = 1, per do
    local a = names[(page.authors - 1) * per + r]
    if not a then break end
    local y = 96 + (r - 1) * 46
    text(gg, 14, y, a, 'medium')
    local c = plural(AUTHORS[a], 'book', 'books')
    text(gg, W - 14 - width(font('small'), c), y + 4, c)
    gg:line(14, y + 38, W - 14, y + 38)
    hit(0, y, W, 44, function() go('author'); author_sel = a end)
  end
end

local function draw_author(gg)
  local a = author_sel or ''
  text(gg, 14, 60, a, 'large')
  local y = 100
  for _, l in ipairs(wrap('small', BIO[a] or 'No bio on file for this author yet.', W - 28, 5)) do text(gg, 14, y, l); y = y + 24 end
  y = y + 12
  text(gg, 14, y, 'On this reader:', 'medium'); y = y + 34
  local mine = {}
  for i, b in ipairs(BOOKS) do if b.a == a then mine[#mine + 1] = i end end
  for _, i in ipairs(mine) do
    if y > H - 110 then break end
    local b = BOOKS[i]
    text(gg, 14, y, fit('medium', b.t, W - 120), 'medium')
    local st = status(b)
    if st then text(gg, W - 14 - width(font('small'), MARK[st]), y + 4, MARK[st]) end
    hit(0, y, W, 40, function() open_book(i) end)
    y = y + 42
  end
end

------------------------------------------------------------------ pick for me

local LENS = { 'any', 'short', 'medium', 'long' }
local LEN_LABEL = { any = 'Any length', short = 'Under 5 h', medium = '5-9 h', long = 'Over 9 h' }
local function len_ok(b)
  local h = b.w / WPM / 60
  return pick_len == 'any' or (pick_len == 'short' and h < 5) or (pick_len == 'medium' and h >= 5 and h <= 9) or (pick_len == 'long' and h > 9)
end
local function pick_candidates()
  local want, unread = {}, {}
  for i, b in ipairs(BOOKS) do
    if (pick_mood == 'any' or b.m[pick_mood]) and len_ok(b) then
      if status(b) == 'want' then want[#want + 1] = i end
      if not status(b) then unread[#unread + 1] = i end
    end
  end
  if #want > 0 then return want, true end
  return unread, false
end
local function new_pick()
  local list = pick_candidates()
  if #list == 0 then picked = nil; return end
  local t = try(function() return ctx.clock:millis() end)
  seed = (seed * 31 + (tonumber(t) or 7) + 17) % 1000003
  local i = list[seed % #list + 1]
  if i == picked and #list > 1 then i = list[(seed + 1) % #list + 1] end
  picked = i
  release_all()
end
local function draw_pick(gg)
  local moods = { 'any', 'cozy', 'funny', 'sad', 'mind-bending', 'tense', 'learn' }
  local cw = (W - 8) // 4
  for k, m in ipairs(moods) do
    local x, y = 4 + ((k - 1) % 4) * cw, 58 + ((k - 1) // 4) * 46
    button(gg, x, y, cw - 4, 40, m == 'any' and 'Any mood' or MOOD_LABEL[m], pick_mood == m)
    hit(x, y, cw - 4, 40, function() pick_mood = m; picked = nil end)
  end
  for k, l in ipairs(LENS) do
    local x = 4 + (k - 1) * cw
    button(gg, x, 150, cw - 4, 40, LEN_LABEL[l], pick_len == l)
    hit(x, 150, cw - 4, 40, function() pick_len = l; picked = nil end)
  end
  if not picked then new_pick() end
  local _, from_want = pick_candidates()
  if not picked then
    text(gg, 20, 220, AUTO and 'Nothing to pick from yet.' or 'Nothing unread matches. Try another mood.', 'medium')
    if AUTO then for k, l in ipairs(wrap('small', 'Mark books on your shelf Want to read, and this page chooses one for you.', W - 40, 3)) do text(gg, 20, 224 + k * 28, l) end end
    return
  end
  local b = BOOKS[picked]
  text(gg, 14, 202, from_want and 'From your want-to-read list:' or 'Something you have not started:')
  draw_cover(gg, b, 14, 232, false, true)
  local y = 232
  for _, l in ipairs(wrap('medium', b.t, W - 190, 4)) do text(gg, 178, y, l, 'medium'); y = y + 28 end
  text(gg, 178, y + 4, fit('small', b.a, W - 190)); y = y + 30
  text(gg, 178, y, b.w > 0 and 'about ' .. hours(b.w) or ''); y = y + 26
  local ms = {}
  for _, m in ipairs(MOODS) do if b.m[m] then ms[#ms + 1] = MOOD_LABEL[m] end end
  text(gg, 178, y, fit('small', table.concat(ms, ', '), W - 190))
  local by = 470
  for _, l in ipairs(wrap('small', blurb_of(b), W - 28, 8)) do text(gg, 14, by, l); by = by + 24 end
  local hw = (W - 18) // 2
  button(gg, 6, H - 104, hw, 56, 'Another one', false, 'medium'); hit(6, H - 104, hw, 56, new_pick)
  button(gg, 12 + hw, H - 104, hw, 56, 'Open it', false, 'medium'); hit(12 + hw, H - 104, hw, 56, function() open_book(picked) end)
end

------------------------------------------------------------------ stats

local function finished_in(year)
  local out = {}
  for i, b in ipairs(BOOKS) do
    local u = U[b.t]
    if u and u.st == 'read' and u.s1 and civil(u.s1) == year then out[#out + 1] = i end
  end
  table.sort(out, function(a, c) return U[BOOKS[a].t].s1 < U[BOOKS[c].t].s1 end)
  return out
end

local function ring(gg, cx, cy, r, frac)
  gg:circle(cx, cy, r, { line_width = 1 })
  gg:circle(cx, cy, r - 11, { line_width = 1 })
  frac = math.max(0, math.min(1, frac))
  if frac <= 0 then return end
  -- one solid band from the top, clockwise
  local pts, n = {}, math.max(2, math.floor(48 * frac))
  for k = 0, n do
    local a = -math.pi / 2 + 2 * math.pi * frac * k / n
    pts[#pts + 1] = math.floor(cx + (r - 5.5) * math.cos(a) + 0.5); pts[#pts + 1] = math.floor(cy + (r - 5.5) * math.sin(a) + 0.5)
  end
  gg:polyline(pts, { line_width = 9 })
end

local cal_cache = { key = nil, mins = {}, titles = {} }
function month_data(y, m)
  local key = y * 100 + m
  if cal_cache.key == key then return cal_cache end
  local a = from_civil(y, m, 1)
  local nm_y, nm_m = (m == 12) and y + 1 or y, (m == 12) and 1 or m + 1
  local last = math.min(from_civil(nm_y, nm_m, 1) - 1, TODAY)
  local d = { key = key, mins = {}, per = {} }
  if ctx.reader and last >= a then
    for _, r in ipairs(try(function() return ctx.reader:days(ymd(a), ymd(last)) end) or {}) do
      local n = parse_day(r.date); if n then d.mins[n] = (tonumber(r.sec) or 0) / 60 end
    end
    for _, r in ipairs(try(function() return ctx.reader:book_days(ymd(a), ymd(last)) end) or {}) do
      local k = r.title or '?'
      d.per[k] = (d.per[k] or 0) + (tonumber(r.sec) or 0) / 60
    end
  end
  cal_cache = d
  return d
end
function fmt_min(m) m = math.floor(m + 0.5); if m < 60 then return m .. ' min' end; return (m // 60) .. ' h ' .. (m % 60) .. ' min' end

local function draw_stats(gg)
  local y0 = civil(TODAY)
  local done = finished_in(y0)
  local goal = tonumber(SET.goal) or 24
  ring(gg, 74, 124, 56, #done / goal)
  ctext(gg, 18, 112, 110, #done .. '/' .. goal, 'medium')
  text(gg, 150, 66, y0 .. ' reading goal', 'medium')
  text(gg, 150, 96, plural(#done, 'book', 'books') .. ' finished of ' .. goal)
  local s = SUM or {}
  local streak = tonumber(s.streak_days) or 0
  text(gg, 150, 120, 'Streak: ' .. plural(streak, 'day', 'days') .. '   best ' .. math.max(streak, tonumber(SET.best) or 0))
  if tonumber(s.today_sec) then text(gg, 150, 144, 'Today: ' .. fmt_min(tonumber(s.today_sec) / 60)) end
  button(gg, 150, 170, 150, 36, 'Goal: ' .. goal, false)
  hit(150, 170, 150, 36, function() SET.goal = cycle({ 6, 12, 18, 24, 36, 52, 75, 100 }, goal); save_set() end)
  -- month calendar
  local ty, tm = civil(TODAY)
  local mm = tm - cal_off
  local yy = ty
  while mm < 1 do mm = mm + 12; yy = yy - 1 end
  local d = month_data(yy, mm)
  button(gg, 10, 216, 50, 36, '<', false); hit(10, 216, 50, 36, function() cal_off = cal_off + 1 end)
  ctext(gg, 60, W - 120, 220, MONTH[mm] .. ' ' .. yy, 'medium')
  if cal_off > 0 then button(gg, W - 60, 216, 50, 36, '>', false); hit(W - 60, 216, 50, 36, function() cal_off = cal_off - 1 end) end
  local cw, chh, gx, gy = 66, 46, 9, 282
  for k, n in ipairs({ 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun' }) do ctext(gg, gx + (k - 1) * cw, cw, 258, n) end
  local first = from_civil(yy, mm, 1)
  local wd = (first + 3) % 7            -- 1970-01-01 was a Thursday; 0 = Monday
  local nm_y, nm_m = (mm == 12) and yy + 1 or yy, (mm == 12) and 1 or mm + 1
  local days_in = from_civil(nm_y, nm_m, 1) - first
  local total, read_days, best, best_day = 0, 0, 0, nil
  for k = 0, days_in - 1 do
    local day = first + k
    local slot = wd + k
    local x, y = gx + (slot % 7) * cw, gy + (slot // 7) * chh
    local m = d.mins[day] or 0
    total = total + m
    if m >= 1 then read_days = read_days + 1 end
    if m > best then best, best_day = m, day end
    gg:rect(x + 2, y + 2, cw - 4, chh - 4, { line_width = m >= 30 and 4 or (m >= 1 and 2 or 1) })
    text(gg, x + 8, y + 10, tostring(k + 1))
    if day == TODAY then gg:line(x + 6, y + chh - 8, x + cw - 6, y + chh - 8) end
  end
  -- month wrap-up
  local wy = gy + 6 * chh + 6
  local top, topm = nil, 0
  for t, m in pairs(d.per) do if m > topm then top, topm = t, m end end
  text(gg, 14, wy, 'Black: 30 minutes or more. Bold: some reading.')
  text(gg, 14, wy + 26, fit('small', MONTH[mm] .. ': ' .. fmt_min(total) .. ' on ' .. plural(read_days, 'day', 'days') .. (best_day and ('; best ' .. short_date(best_day) .. ', ' .. fmt_min(best)) or ''), W - 28))
  if top then text(gg, 14, wy + 50, fit('small', 'Most read: ' .. top .. ' (' .. fmt_min(topm) .. ')', W - 28)) end
  local fin = 0
  for _, i in ipairs(done) do local _, m2 = civil(U[BOOKS[i].t].s1); if m2 == mm and civil(U[BOOKS[i].t].s1) == yy then fin = fin + 1 end end
  text(gg, 14, wy + 74, 'Finished this month: ' .. fin)
  local hw = (W - 18) // 2
  button(gg, 6, H - 98, hw, 52, 'Year in Books', false, 'medium'); hit(6, H - 98, hw, 52, function() go('year') end)
  button(gg, 12 + hw, H - 98, hw, 52, 'Badges', false, 'medium'); hit(12 + hw, H - 98, hw, 52, function() go('badges') end)
end

local function draw_year(gg)
  local y0 = civil(TODAY)
  local done = finished_in(y0)
  text(gg, 14, 60, y0 .. ' in books', 'large')
  local words, top, sec = 0, nil, 0
  for _, i in ipairs(done) do
    words = words + BOOKS[i].w
    sec = sec + ((R[i] and R[i].sec) or 0)
    local r = U[BOOKS[i].t].r or 0
    if r > 0 and (not top or r > (U[BOOKS[top].t].r or 0)) then top = i end
  end
  text(gg, 14, 100, plural(#done, 'book', 'books') .. ' · about ' .. math.floor(words / 275) .. ' pages' .. (sec > 0 and (' · ' .. fmt_min(sec / 60) .. ' on this reader') or ''))
  if top then text(gg, 14, 124, fit('small', 'Favourite: ' .. BOOKS[top].t .. ' ' .. stars(U[BOOKS[top].t].r), W - 28)) end
  local per = 11
  pager(gg, H - 92, #done, per, 'year')
  for r = 1, per do
    local i = done[(page.year - 1) * per + r]
    if not i then break end
    local y = 158 + (r - 1) * 50
    local b = BOOKS[i]
    text(gg, 14, y, fit('medium', b.t, W - 120), 'medium')
    text(gg, W - 14 - width(font('small'), short_date(U[b.t].s1)), y + 4, short_date(U[b.t].s1))
    text(gg, 14, y + 26, fit('small', b.a .. '  ' .. stars(U[b.t].r), W - 28))
    hit(0, y, W, 48, function() open_book(i) end)
  end
  if #done == 0 then text(gg, 14, 170, 'Finished books show up here.', 'medium') end
  text(gg, 14, H - 130, fit('small', 'It fills in as you finish books and rate them.', W - 28))
end

local function badges()
  local read, pages, rev, series_done, fan, long = 0, 0, 0, {}, 0, false
  local fav                                          -- the author with the most books here, 5 or more
  for a, n in pairs(AUTHORS) do if n >= 5 and (not fav or n > AUTHORS[fav] or n == AUTHORS[fav] and a < fav) then fav = a end end
  local series_n, series_r = {}, {}
  for _, b in ipairs(BOOKS) do
    local u = U[b.t]
    if b.s ~= '' then series_n[b.s] = (series_n[b.s] or 0) + 1 end
    if u and u.st == 'read' then
      read = read + 1; pages = pages + b.w / 275
      if b.a == fav then fan = fan + 1 end
      if b.w >= 200000 then long = true end
      if b.s ~= '' then series_r[b.s] = (series_r[b.s] or 0) + 1 end
    end
    if u and (u.rev or '') ~= '' then rev = rev + 1 end
  end
  for s, n in pairs(series_n) do if n >= 2 and series_r[s] == n then series_done[#series_done + 1] = s end end
  local streak = math.max(tonumber(SET.best) or 0, tonumber(SUM and SUM.streak_days) or 0)
  local goal_met = #finished_in(civil(TODAY)) >= (tonumber(SET.goal) or 24)
  local list = {                                    -- name, how, earned, done so far, needed
    { 'First finish', 'Finish a book', read >= 1, read, 1 },
    { 'High five', 'Finish 5 books', read >= 5, read, 5 },
    { 'Double digits', 'Finish 10 books', read >= 10, read, 10 },
    { 'Shelf clearer', 'Finish 25 books', read >= 25, read, 25 },
    { 'First 1,000 pages', 'Read 1,000 pages', pages >= 1000, pages, 1000 },
    { 'Ten thousand', 'Read 10,000 pages', pages >= 10000, pages, 10000 },
    { 'Long haul', 'A 200k-word book', long },
    fav and { (fav:match('(%S+)$') or fav) .. ' binge', '5 of their books', fan >= 5, fan, 5 } or { 'All kinds', 'Finish books by 5 authors', false },
    { 'Week streak', '7 days in a row', streak >= 7, streak, 7 },
    { 'Month streak', '30 days in a row', streak >= 30, streak, 30 },
    { 'Critic', 'Write 5 reviews', rev >= 5, rev, 5 },
    { 'Goal getter', 'Reach the yearly goal', goal_met, #finished_in(civil(TODAY)), tonumber(SET.goal) or 24 },
  }
  if not fav then
    local seen, k = {}, 0
    for _, b in ipairs(BOOKS) do local u = U[b.t]; if u and u.st == 'read' and not seen[b.a] then seen[b.a] = true; k = k + 1 end end
    list[8][3] = k >= 5
  end
  local all = {}
  for s, n in pairs(series_n) do if n >= 2 then all[#all + 1] = s end end
  table.sort(all)
  for _, s in ipairs(all) do
    local got = false
    for _, x in ipairs(series_done) do if x == s then got = true end end
    list[#list + 1] = { 'Series done: ' .. s, 'Finish the whole series', got }
  end
  return list
end
local function draw_badges(gg)
  local list = badges()
  local got = 0
  for _, b in ipairs(list) do if b[3] then got = got + 1 end end
  text(gg, 14, 60, 'Trophy shelf', 'large')
  text(gg, 14, 98, got .. ' of ' .. #list .. ' earned')
  local per, cw = 12, (W - 12) // 2
  pager(gg, H - 92, #list, per, 'badges')
  for r = 1, per do
    local b = list[(page.badges - 1) * per + r]
    if not b then break end
    local x, y = 6 + ((r - 1) % 2) * cw, 128 + ((r - 1) // 2) * 92
    gg:rect(x, y, cw - 6, 84, { line_width = b[3] and 3 or 1, radius = 12 })
    -- a medal: solid with a star once earned
    local mx, my = x + 28, y + 28
    gg:polygon({ mx - 12, my + 10, mx - 15, my + 32, mx - 7, my + 26, mx, my + 32, mx, my + 12 }, b[3] and { fill = true } or { line_width = 1 })
    gg:polygon({ mx + 12, my + 10, mx + 15, my + 32, mx + 7, my + 26, mx, my + 32, mx, my + 12 }, b[3] and { fill = true } or { line_width = 1 })
    gg:circle(mx, my, 18, { fill = true, color = 0 }); gg:circle(mx, my, 17, b[3] and { fill = true } or { line_width = 2 })
    if b[3] then
      local pts = {}
      for i = 0, 9 do local t, q = i * math.pi / 5, i % 2 == 0 and 11 or 4.6; pts[#pts + 1] = math.floor(mx + math.sin(t) * q + 0.5); pts[#pts + 1] = math.floor(my - math.cos(t) * q + 0.5) end
      gg:polygon(pts, { fill = true, color = 0 })
    end
    text(gg, x + 56, y + 9, fit('medium', b[1], cw - 72), 'medium')
    text(gg, x + 56, y + 36, fit('small', b[2], cw - 70))
    if b[3] then text(gg, x + 56, y + 58, 'Earned')
    elseif b[5] then
      gg:rect(x + 56, y + 64, cw - 78, 10, { line_width = 1, radius = 5 })
      local f = math.floor((cw - 82) * math.min(1, b[4] / b[5]))
      if f > 0 then gg:rect(x + 58, y + 66, math.max(6, f), 6, { fill = true, radius = 3 }) end
    end
  end
end

------------------------------------------------------------------ more

-- order.tsv, if there is one: a list on each line, its name and then the titles. Without it, the
-- series on the reader in their order.
local ORDER
local function orders()
  if ORDER then return ORDER end
  ORDER = {}
  for _, l in ipairs(lines(rd('order.tsv'))) do
    local f = split(l, '\t')
    if #f > 1 then ORDER[#ORDER + 1] = { name = table.remove(f, 1), list = f } end
  end
  if #ORDER > 0 then return ORDER end
  local by, names = {}, {}
  for _, b in ipairs(BOOKS) do
    if b.s ~= '' then
      if not by[b.s] then by[b.s] = {}; names[#names + 1] = b.s end
      by[b.s][#by[b.s] + 1] = b
    end
  end
  table.sort(names)
  for _, n in ipairs(names) do
    table.sort(by[n], function(x, y) return (x.n or 999) < (y.n or 999) end)
    local t = {}
    for k, b in ipairs(by[n]) do t[k] = b.t end
    if #t > 1 then ORDER[#ORDER + 1] = { name = n, list = t } end
  end
  return ORDER
end

local function lock_on() local v = try(function() return ctx.lockscreen:is_default() end); return v == true end
local function draw_more(gg)
  local rows = {
    { 'Reading order', function() list_kind = 'order'; page.list = 1; go('list') end },
    { 'Authors', function() page.authors = 1; go('authors') end },
    { 'Wishlist (' .. #WISH .. ')', function() list_kind = 'wish'; page.list = 1; go('list') end },
    { 'To buy: series gaps (' .. #BUY .. ')', function() list_kind = 'buy'; page.list = 1; go('list') end },
    { 'Quote jar (' .. #QUOTES .. ')', function() list_kind = 'quotes'; page.list = 1; go('list') end },
    { 'Yearly goal: ' .. (tonumber(SET.goal) or 24) .. ' books', function() SET.goal = cycle({ 6, 12, 18, 24, 36, 52, 75, 100 }, tonumber(SET.goal) or 24); save_set() end },
  }
  if ctx.lockscreen then
    rows[#rows + 1] = { 'Lock screen: ' .. (lock_on() and 'My Library' or 'off (your sleep pictures)'), function()
      if lock_on() then pcall(function() ctx.lockscreen:clear_default() end)
      else pcall(function() ctx.lockscreen:set_default() end) end
    end }
  end
  for k, r in ipairs(rows) do
    local y = 62 + (k - 1) * 64
    button(gg, 10, y, W - 20, 56, r[1], false, 'medium')
    hit(10, y, W - 20, 56, r[2])
  end
  local y = 62 + #rows * 64 + 10
  for _, l in ipairs(wrap('small', 'The lock screen shows the book you are reading, its progress, the time and a line from your quote jar, in place of the sleep pictures. The desk widget shows the current book.', W - 28, 5)) do text(gg, 14, y, l); y = y + 24 end
end

local function list_items()
  if list_kind == 'wish' then return WISH, 'Wishlist', 'Books you want but do not have yet.'
  elseif list_kind == 'quotes' then return QUOTES, 'Quote jar', 'Lines you love. One shows on the lock screen each day.'
  elseif list_kind == 'buy' then
    local out = {}
    for _, x in ipairs(BUY) do out[#out + 1] = x.s .. ' ' .. x.n .. ': ' .. x.t end
    return out, 'To buy', 'Series books not on this reader. Tap one to add it to the wishlist.'
  end
  local out = {}
  for _, grp in ipairs(orders()) do
    out[#out + 1] = { head = grp.name }
    for n, t in ipairs(grp.list) do out[#out + 1] = { t = t, n = n } end
  end
  return out, 'Reading order', #out > 0 and 'Tap a title to open it.' or 'Series with two or more books here show up in order.'
end

local function draw_list(gg)
  local items, title, sub = list_items()
  text(gg, 14, 60, title, 'large')
  text(gg, 14, 96, fit('small', sub, W - 28))
  local top = 128
  if list_kind == 'wish' or list_kind == 'quotes' then
    button(gg, 14, top, W - 28, 50, '+ Add', false, 'medium')
    hit(14, top, W - 28, 50, function()
      ask(list_kind == 'wish' and 'Book title (and author)' or 'A line you love (and where from)', '', function(s)
        if s ~= '' then table.insert(items, s); save_list(list_kind == 'wish' and 'wish.txt' or 'quotes.txt', items) end
      end)
    end)
    top = top + 62
  end
  local rh = (list_kind == 'quotes') and 74 or 44
  local per = (H - 100 - top) // rh
  pager(gg, H - 92, #items, per, 'list')
  for r = 1, per do
    local k = (page.list - 1) * per + r
    local it = items[k]
    if not it then break end
    local y = top + (r - 1) * rh
    if list_kind == 'order' then
      if it.head then text(gg, 14, y + 6, fit('medium', it.head, W - 28), 'medium'); gg:line(14, y + 36, W - 14, y + 36)
      else
        local i = BY_TITLE[it.t]
        local st = i and status(BOOKS[i])
        text(gg, 20, y + 8, (st == 'read' and '[v] ' or st == 'reading' and '[>] ' or '[  ] ') .. it.n .. '. ' .. fit('small', it.t, W - 110))
        if i then hit(0, y, W, rh, function() open_book(i) end) end
      end
    else
      local ls = wrap(list_kind == 'quotes' and 'small' or 'medium', it, W - 40, list_kind == 'quotes' and 3 or 1)
      for n, l in ipairs(ls) do text(gg, 20, y + 4 + (n - 1) * (list_kind == 'quotes' and 22 or 26), l, list_kind == 'quotes' and 'small' or 'medium') end
      gg:line(14, y + rh - 4, W - 14, y + rh - 4)
      if list_kind == 'buy' then
        hit(0, y, W, rh, function() local t = BUY[k].t .. ' (' .. BUY[k].s .. ' ' .. BUY[k].n .. ')'; for _, w in ipairs(WISH) do if w == t then return end end; WISH[#WISH + 1] = t; save_list('wish.txt', WISH); pcall(function() ctx.dialog:toast('Added to wishlist') end) end)
      else
        hit(0, y, W, rh, function() confirm('Remove?', it, function() table.remove(items, k); save_list(list_kind == 'wish' and 'wish.txt' or 'quotes.txt', items) end) end)
      end
    end
  end
  if #items == 0 then text(gg, 14, top + 10, 'Empty for now.', 'medium') end
end

------------------------------------------------------------------ outside the app: lock screen file and widget

local function current_index()
  local cur = try(function() return ctx.reader:current() end)
  if type(cur) == 'table' and cur.title then
    local k = norm(cur.title)
    if BY_NORM[k] then return BY_NORM[k], cur end
  end
  -- else the reading book with the latest reading day
  local best, bd = nil, -1
  for i, b in ipairs(BOOKS) do
    if status(b) == 'reading' then local d = (R[i] and R[i].last) or (U[b.t] and U[b.t].s0) or 0; if d > bd then best, bd = i, d end end
  end
  return best, nil
end

local function write_outside()
  -- lock.txt: the books' words (time left) and the quote jar; the lock screen reads it alone
  local out = { '#lock1' }
  for _, b in ipairs(BOOKS) do out[#out + 1] = 'B\t' .. b.t .. '\t' .. b.a .. '\t' .. b.w end
  for i, b in ipairs(BOOKS) do
    local p = pct(i)
    if p and p >= 80 and p < 100 and status(b) ~= 'read' then out[#out + 1] = 'N\t' .. b.t .. '\t' .. p end
  end
  for _, q in ipairs(QUOTES) do out[#out + 1] = 'Q\t' .. esc(q) end
  wr('lock.txt', table.concat(out, '\n'))
  if ctx.widget then
    local i, cur = current_index()
    local snap
    if i then
      local p = (cur and tonumber(cur.percent)) or pct(i) or 0
      local n = math.floor(p / 10 + 0.5)
      snap = { title = { text = BOOKS[i].t:sub(1, 80) },
               info = { text = (BOOKS[i].a .. ' · ' .. hours(math.floor(BOOKS[i].w * (100 - p) / 100)) .. ' left'):sub(1, 80) },
               bar = { text = '[' .. string.rep('#', n) .. string.rep('-', 10 - n) .. '] ' .. math.floor(p) .. '%' },
               open = { page = 'book', id = BOOKS[i].id } }
    else
      snap = { title = { text = 'My Library' }, info = { text = 'Nothing being read right now' }, bar = { text = '' }, open = { page = 'pick' } }
    end
    pcall(function() ctx.widget:publish('current', snap) end)
  end
end

------------------------------------------------------------------ host callbacks

local DRAW = { shelf = draw_shelf, tags = draw_tags, book = draw_book, chapters = draw_chapters, similar = draw_similar,
               notes = draw_notes, pick = draw_pick, stats = draw_stats, year = draw_year, badges = draw_badges,
               more = draw_more, list = draw_list, authors = draw_authors, author = draw_author }

local function draw_impl(gg)
  hits = {}
  gg:clear(0)
  draw_tabs(gg)
  local f = DRAW[view] or draw_shelf
  local ok, e = pcall(f, gg)
  if not ok then ERR = tostring(e) end
  draw_footer(gg)
  if ERR then text(gg, 6, H - 64, fit('small', 'ERR ' .. ERR, W - 12)) end
end

function on_draw(c, gg)
  if not gg then return end
  local ok, e = pcall(draw_impl, gg)
  if not ok then pcall(function() gg:text(6, H - 60, 'draw ERR ' .. tostring(e):sub(1, 40)) end) end
end

local function refresh() if not rawget(_G, '__QUIET') then pcall(function() ctx:invalidate() end) end end

local function turn(d)
  local key = ({ shelf = 'shelf', list = 'list', chapters = 'chapters', year = 'year', badges = 'badges', authors = 'authors' })[view]
  if key then page[key] = math.max(1, page[key] + d); release_all()
  elseif view == 'pick' then new_pick()
  elseif view == 'stats' then cal_off = math.max(0, cal_off - d)
  elseif view == 'book' then
    -- side buttons on a book page: the next / previous book of the shelf as listed
    local list = shelf_list()
    for k, i in ipairs(list) do if i == sel then local j = list[k + d]; if j then sel = j; release_all() end; break end end
  end
end

local KEY_GAP_MS = 250
local last_key, last_key_ms = nil, nil
local function key_accepted(ev)
  local ph = ev.phase or ev.action or ev.state
  if ph == 'up' or ph == 'release' or ph == 'released' or ev.pressed == false or ev.down == false then return false end
  local t = tonumber(ev.time_ms) or try(function() return ctx.clock:millis() end)
  if t and last_key == ev.key and last_key_ms and t - last_key_ms >= 0 and t - last_key_ms < KEY_GAP_MS then return false end
  last_key, last_key_ms = ev.key, t
  return true
end

local down_x, down_y = nil, nil
function on_input(c, ev)
  ERR = nil
  local handled = true
  local ok, e = pcall(function()
    if type(ev) ~= 'table' then return end
    if ev.type == 'key' then
      if not key_accepted(ev) then return end
      if ev.key == 'back' then
        if not go_back() then
          if view ~= 'shelf' then view = 'shelf'; release_all() else handled = false end
        end
      elseif ev.key == 'down' or ev.key == 'right' then turn(1)
      elseif ev.key == 'up' or ev.key == 'left' then turn(-1) end
      hits = {}            -- the screen changes: no tap may land on the old one's buttons
      return
    end
    if ev.type ~= 'pointer' then return end
    local x, y, ph = ev.x or 0, ev.y or 0, ev.phase
    if ph == 'down' then down_x, down_y = x, y; return end
    if ph ~= 'up' then return end
    local dx, dy = x - (ev.down_x or down_x or x), y - (ev.down_y or down_y or y)
    down_x, down_y = nil, nil
    if math.abs(dx) > 80 and math.abs(dx) > math.abs(dy) then turn(dx < 0 and 1 or -1); return end
    if math.abs(dy) > 140 and math.abs(dy) > math.abs(dx) then turn(dy < 0 and 1 or -1); return end
    for k = #hits, 1, -1 do
      local h = hits[k]
      if x >= h[1] and x < h[1] + h[3] and y >= h[2] and y < h[2] + h[4] then h[5](); return end
    end
  end)
  if not ok then ERR = tostring(e) end
  refresh()
  return handled
end

function on_load(c)
  local ok, e = pcall(function()
    TODAY = today()
    load_books()
    load_user()
    load_reader()
    local st = ctx.state or {}
    if st.show then show = st.show end
    if st.sort then sort = st.sort end
    write_outside()
    -- opened from the desk widget: the current book
    local l = try(function() return ctx.launch end)
    if type(l) == 'table' and type(l.open) == 'table' then
      if l.open.page == 'book' then for i, b in ipairs(BOOKS) do if b.id == l.open.id then view = 'book'; sel = i end end
      elseif l.open.page == 'pick' then view = 'pick' end
    end
  end)
  if not ok then ERR = tostring(e) end
end

function on_leave()
  pcall(save_user)
  pcall(write_outside)
  release_all()
  pcall(function() ctx.state = ctx.state or {}; ctx.state.show = show; ctx.state.sort = sort end)
end
