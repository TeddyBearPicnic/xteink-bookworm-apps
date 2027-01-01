-- Anki flashcards for XTOS Licorice, API 2.9 (uses tools/gamekit).
--
-- Decks: the built-in English deck (this package's data section: en_info.txt, en_c000.txt ...),
-- "My cards", and every deck converted on a computer with apkg2cards.py and copied into the
-- app's user folder (ctx.files, API 2.9) or XTApps/anki/files/ (<prefix>_info.txt, <prefix>_c000.txt ...); a plain "front<TAB>back" .tsv
-- list copied there is a deck too. A card file line is "id<TAB>front<TAB>back" ("\n" for a line
-- break); every card file of a deck holds `per` cards, so a card is known by its place:
-- shard s, line l.
--
-- The device reads whole files only and has about 1 MB for Lua, so nothing big is held: a study
-- session reads the card file of the card it shows, and the progress of the cards of one card
-- file lives in a small file of its own (<key>_p000.txt: "line due interval ease reps lapses"),
-- so a rating rewrites a few kilobytes. <key>_st.txt keeps the next new card, today's new-card
-- count and the earliest due time of every progress file, so only the files with cards due are
-- read. Own cards: <key>_own.txt and <key>_pown.txt (by id); deleted cards: <key>_del.txt.
--
-- Scheduling is FSRS-6 (see "scheduling"): Again / Hard / Good / Easy, steps of minutes for
-- new and forgotten cards (they come back in the same session), then intervals from each card's
-- stability and difficulty. Progress saved by the SM-2 scheduler before v0.11 is read as FSRS.
--
-- Lock screen: long-press a deck, Lock screen. lockscreen.lua then shows its next cards from
-- lock_cards.txt, which this app rewrites when the deck list shows and when it is left.
--
-- Reading Home: Public/Reading Home/anki.dat (tools/gamekit/today.lua) holds the cards due on each
-- of the next days over all decks and today's new cards, rewritten when the deck list shows.

local TD = require('today')            -- what is due, for Reading Home (tools/gamekit/today.lua)

local W, H = kit.W, kit.H
local BTN_Y, BTN_H = 704, 72
local TOP = 100
local LEARN_S = 20 * 60                -- due again within this: shown again in this session
local MAX_REVIEWS = 300                -- reviews taken into one session
local MAX_TSV = 300000                 -- a plain .tsv list is read whole
local MAX_IVL = 1000                   -- the longest interval, in days
local NEW_CHOICES = { 5, 10, 15, 20, 30, 50 }
local ROW_H, ROWS = 84, 7

local settings = { new_per_day = 15 }
local decks = {}                       -- { key, name, source = 'package' | 'storage' | 'tsv' | 'own', file, cards, per, shards }
local screen = 'decks'                 -- decks | study | done
local deck, st = nil, nil              -- the open deck and its state
local own, own_prog = {}, {}           -- own cards { id, f, b } and their progress by id
local dels = {}                        -- "s:l" -> true
local queue = {}                       -- { s, l, new } (s = 'own', l = id for own cards)
local shown, scroll, max_scroll = false, 0, 0
local last = nil                       -- the last rating, for Undo
local page = 0
local folder = nil                     -- the folder open in the deck list: decks named "Folder::Deck"
local function short_name(d) return (d.name:gsub('^.-::', '')) end
local function folder_of(d) return d.name:match('^(.-)::') end
local function commas(n) return (tostring(n):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')) end
local suppress_up = false
local long_done = false
local msg, ERR = nil, nil
local session = { done = 0 }

------------------------------------------------------------------ files

local function sread(name)
  local ok, s = pcall(function() return ctx.storage:read(name) end)
  return (ok and type(s) == 'string') and s or nil
end
local known = nil                      -- the private files there are, so that a missing one costs no read
local save_err = nil                   -- why the last write of progress failed, for the message
local function swrite(name, s)
  local ok, done, err = pcall(function() return ctx.storage:write(name, s) end)
  if not ok then save_err = 'error' elseif not done then save_err = tostring(err or 'error') elseif known then known[name] = true end
end
local function sremove(name) pcall(function() ctx.storage:remove(name) end) end
local function slist()
  local ok, t = pcall(function() return ctx.storage:list() end)
  return (ok and type(t) == 'table') and t or {}
end
-- a file from the app's user folder (ctx.files, API 2.9: AppFiles/<app_id>, where the user
-- copies decks), read 64 KB at a time; a host that hands back the whole file is fine too
local function files_read(name)
  local F = ctx.files
  if not F then return nil end
  local ok, t = pcall(function()
    if not F:exists(name) then return nil end
    local parts, off = {}, 0
    for _i = 1, 64 do
      local piece = F:read(name, off, 65536)
      if type(piece) ~= 'string' or piece == '' then break end
      parts[#parts + 1] = piece
      off = off + #piece
      if #piece ~= 65536 then break end
    end
    return table.concat(parts)
  end)
  return (ok and type(t) == 'string' and t ~= '') and t or nil
end
-- names in the user folder and in the private files (decks copied the older way)
local function copied_names()
  local seen, out = {}, {}
  local okf, files = pcall(function() return ctx.files:list() end)
  for _, f in ipairs((okf and type(files) == 'table') and files or {}) do
    local n = type(f) == 'table' and f.name or f
    if type(n) == 'string' and not seen[n] then seen[n] = true; out[#out + 1] = n end
  end
  local oks, names = pcall(function() return ctx.storage:list() end)
  for _, n in ipairs((oks and type(names) == 'table') and names or {}) do
    if type(n) == 'string' and not seen[n] then seen[n] = true; out[#out + 1] = n end
  end
  return out
end
-- A deck's private files (progress, own cards ...). The firmware takes names of a-z 0-9 . _ - only,
-- 64 characters at most, and a deck's key comes from its file's name, so it goes in lower case;
-- a long one is cut, with a number of its own at the end. Until 1.2.1 the key was used as it is,
-- which saved nothing for a deck with capital letters; what a host did keep is still read.
local function sname(d, rest)
  local k = d.key:gsub('%u', function(c) return string.char(c:byte() + 32) end)
  if #k > 40 then
    local h = 0
    for i = 1, #k do h = (h * 31 + k:byte(i)) % 1000003 end
    k = k:sub(1, 40) .. h
  end
  return k .. rest
end
local function dread(d, rest)
  local name = sname(d, rest)
  if known and rest == '_st.txt' and not known[name] and not known[d.key .. rest] then return nil end
  return sread(name) or (name ~= d.key .. rest and sread(d.key .. rest) or nil)
end
local function dwrite(d, rest, s) swrite(sname(d, rest), s) end
local function dremove(d, rest)
  local name = sname(d, rest)
  sremove(name)
  if name ~= d.key .. rest then sremove(d.key .. rest) end
end
-- a copied deck file: the user folder first, then the private files
local function uread(name) return files_read(name) or sread(name) end
-- where copied decks go, for the help text
local function deck_folder()
  local F = ctx.files
  return (F and type(F.path) == 'string' and F.path ~= '') and F.path or 'XTApps/anki/files/'
end

-- a data-section file as one string (the package reader goes line by line)
local function pread(name)
  local P = ctx.package
  if not P then return nil end
  local ok, r = pcall(function() return P:open_text(name, { max_bytes = 2000000, max_line_bytes = 16384 }) end)
  if not ok or r == nil or type(r) == 'string' then return nil end
  local parts = {}
  while true do
    local okl, line = pcall(function() return r:read_line() end)
    if not okl or line == nil then break end
    parts[#parts + 1] = line
  end
  pcall(function() r:close() end)
  if #parts == 0 then return nil end
  return table.concat(parts, '\n') .. '\n'
end

local function kv(s) return kit.kv(s) end
local function unesc(s)
  return (s:gsub('\\(.)', function(ch) if ch == 'n' then return '\n' elseif ch == 't' then return '\t' end return ch end))
end
local function lines(text)
  if text:sub(-1) ~= '\n' then text = text .. '\n' end
  return text:gmatch('([^\n]*)\n')
end

------------------------------------------------------------------ time

local function now_sec()
  local ok, t = pcall(function() return ctx.clock:now() end)
  if ok and type(t) == 'table' and tonumber(t.epoch_sec) then return math.floor(tonumber(t.epoch_sec)) end
  local okm, ms = pcall(function() return ctx.clock:millis() end)
  return (okm and tonumber(ms)) and math.floor(tonumber(ms) / 1000) or 0
end

-- the local time's offset from UTC in seconds: from the wall clock, rounded to a quarter hour
local function local_off()
  local ok, t = pcall(function() return ctx.clock:now() end)
  if ok and type(t) == 'table' and tonumber(t.hour) then
    local wall = tonumber(t.hour) * 3600 + (tonumber(t.minute) or 0) * 60 + (tonumber(t.second) or 0)
    local off = (wall - now_sec() % 86400) % 86400
    if off > 14 * 3600 then off = off - 86400 end
    return math.floor(off / 900 + 0.5) * 900
  end
  return 0
end

-- today's number in local time
local function today() return (now_sec() + local_off()) // 86400 end

------------------------------------------------------------------ decks

local function load_settings()
  local t = kv(sread('settings.txt'))
  settings.new_per_day = tonumber(t.new_per_day) or 15
  settings.lock_deck = (t.lock_deck and t.lock_deck ~= '') and t.lock_deck or nil
  settings.last = (t.last and t.last ~= '') and t.last or nil
  settings.today = {}                            -- decks put into Study today (true) or left out (false) by hand
  for k, v in (t.today or ''):gmatch('([%w]+)([+-])') do settings.today[k] = v == '+' end
end
local function save_settings()
  swrite('settings.txt', 'new_per_day=' .. settings.new_per_day .. '\nlock_deck=' .. (settings.lock_deck or '') .. '\nlast=' .. (settings.last or '') .. '\ntoday=' .. (function()
    local o = {}
    for k, v in pairs(settings.today or {}) do o[#o + 1] = k .. (v and '+' or '-') end
    table.sort(o)
    return table.concat(o)
  end)())
end

local function discover()
  decks = {}
  known = nil
  local list = slist()
  if #list > 0 and #list < 400 then                         -- 512 files at most; near that, ask for each
    known = {}
    for _, n in ipairs(list) do known[type(n) == 'table' and n.name or n] = true end
  end
  local info = pread('en_info.txt')
  if info then
    local t = kv(info)
    decks[#decks + 1] = { key = 'en', name = t.name or 'English', source = 'package',
                          cards = tonumber(t.cards) or 0, per = tonumber(t.per) or 200, shards = tonumber(t.shards) or 0 }
  end
  decks[#decks + 1] = { key = 'my', name = 'My cards', source = 'own', cards = 0, per = 1, shards = 0 }
  local names = copied_names()
  table.sort(names)
  for _k, n in ipairs(names) do
    if _k % 8 == 0 then pcall(function() ctx.budget:extend() end) end
    local pre = n:match('^([%w]+)_info%.txt$')
    if pre and not pre:find('^[Ee][Nn]$') and not pre:find('^[Mm][Yy]$') then
      local t = kv(uread(n))
      decks[#decks + 1] = { key = pre, name = t.name or pre, source = 'storage',
                            cards = tonumber(t.cards) or 0, per = tonumber(t.per) or 100, shards = tonumber(t.shards) or 0 }
    end
    local tsv = n:match('^([%w%-]+)%.tsv$')
    if tsv then
      local text, count = uread(n) or '', 0
      for l in lines(text) do if l ~= '' and l:sub(1, 1) ~= '#' then count = count + 1 end end
      decks[#decks + 1] = { key = 't' .. tsv:gsub('%-', ''), name = tsv, source = 'tsv', file = n, cards = count, per = 1000000, shards = 1 }
    end
  end
end

-- the cards of shard s: { { id, f, b } ... } (one shard cached)
local cache = { key = nil, rows = nil }
local function shard(d, s)
  local ck = d.key .. ':' .. s
  if cache.key == ck then return cache.rows end
  cache.key, cache.rows = nil, nil
  local text
  if d.source == 'package' then text = pread(string.format('%s_c%03d.txt', d.key, s))
  elseif d.source == 'storage' then text = uread(string.format('%s_c%03d.txt', d.key, s))
  elseif d.source == 'tsv' then
    text = uread(d.file)
    if text and #text > MAX_TSV then msg = d.file .. ' is too big: convert it with apkg2cards.py.'; text = nil end
  end
  local rows = {}
  for line in lines(text or '') do
    if d.source == 'tsv' then
      local f, b = line:match('^([^\t]*)\t?(.*)$')
      if f:sub(1, 1) == '#' then f = '' end
      rows[#rows + 1] = { id = 'L' .. (#rows + 1), f = unesc(f), b = unesc(b) }
    else
      -- "id<TAB>front<TAB>back", then the pictures of a card with pictures (see "pictures")
      local id, f, b, fs, bs = line:match('^([^\t]*)\t([^\t]*)\t?([^\t]*)\t?([^\t]*)\t?([^\t]*)')
      rows[#rows + 1] = { id = id or '', f = f and unesc(f) or '', b = b and unesc(b) or '', fs = fs, bs = bs }
      local same = fs and fs:match('^=(%d+)$')
      if same and rows[tonumber(same)] then rows[#rows].fs = rows[tonumber(same)].fs end
    end
  end
  cache.key, cache.rows = ck, rows
  if d.source == 'tsv' then d.cards = #rows end
  return rows
end

local function slots(d)
  if d.source == 'tsv' then return #shard(d, 0) end
  if d.source == 'own' then return 0 end
  return d.shards * d.per
end

------------------------------------------------------------------ progress

-- A deck with pictures has few cards in a file; its progress goes for several of them into one, as an
-- app may keep 512 files. grp: how many; at(d, s, l): the progress file and the key of a card in it
local function grp(d) return d.source == 'storage' and d.per < 100 and (199 + d.per) // d.per or 1 end
local function at(d, s, l)
  if s == 'own' then return 'own', l end
  local g = grp(d)
  if g == 1 then return s, l end
  return s // g, s % g * d.per + l
end
local function from(d, f, k)                    -- and back
  if f == 'own' then return 'own', k end
  local g = grp(d)
  if g == 1 then return f, k end
  return f * g + k // d.per, k % d.per
end
local function pname(s) return s == 'own' and '_pown.txt' or string.format('_p%03d.txt', s) end

-- a progress line: "key due S D reps lapses last state"; the 6-field lines of the SM-2 scheduler
-- before v0.11 ("key due interval ease reps lapses") are read as FSRS records
local function load_prog(d, s)
  local t = {}
  for line in lines(dread(d, pname(s)) or '') do
    local k, due, a, b, reps, lapses, last, state = line:match('^(%S+) (%-?%d+) ([%d%.]+) ([%d%.]+) (%d+) (%d+) ?(%-?%d*) ?([lr]?)$')
    if k then
      if s ~= 'own' then k = tonumber(k) end
      due, a, b = tonumber(due), tonumber(a), tonumber(b)
      if state ~= '' then
        t[k] = { due = due, s = a, d = b, reps = tonumber(reps), lapses = tonumber(lapses), last = tonumber(last) or due, state = state }
      else
        -- SM-2: the interval is the stability, an ease of 1.3 .. 3.5 a difficulty of 10 .. 1
        local ivl, ease = a, b
        t[k] = { due = due, s = math.max(ivl, 1), d = math.max(1, math.min(10, 10 - (ease - 1.3) * 4)),
                 reps = tonumber(reps), lapses = tonumber(lapses),
                 last = due - math.floor(ivl * 86400), state = ivl >= 1 and 'r' or 'l' }
      end
    end
  end
  return t
end

local function fmt(x) return (string.format('%.2f', x):gsub('%.?0+$', '')) end

local function save_prog(d, s, t)
  local out, min = {}, nil
  for k, r in pairs(t) do
    out[#out + 1] = k .. ' ' .. r.due .. ' ' .. fmt(r.s) .. ' ' .. fmt(r.d) .. ' ' .. r.reps .. ' ' .. r.lapses .. ' ' .. r.last .. ' ' .. r.state
    if not min or r.due < min then min = r.due end
  end
  if #out == 0 then dremove(d, pname(s)) else dwrite(d, pname(s), table.concat(out, '\n') .. '\n') end
  st.mins[s] = min
end

local function load_state(d)
  local t = kv(dread(d, '_st.txt'))
  local s = { next = tonumber(t.next) or 0, day = tonumber(t.day) or 0, new = tonumber(t.new) or 0, mins = {} }
  for k, m in (t.mins or ''):gmatch('([%w]+):(%-?%d+)') do s.mins[k == 'own' and 'own' or tonumber(k)] = tonumber(m) end
  local td = today()
  if s.day ~= td then s.day, s.new = td, 0 end
  return s
end

local function save_state(d)
  local m = {}
  for k, v in pairs(st.mins) do m[#m + 1] = k .. ':' .. v end
  table.sort(m)
  dwrite(d, '_st.txt', 'next=' .. st.next .. '\nday=' .. st.day .. '\nnew=' .. st.new .. '\nmins=' .. table.concat(m, ','))
end

local function load_own(d)
  own = {}
  for line in lines(dread(d, '_own.txt') or '') do
    local id, f, b = line:match('^([^\t]+)\t([^\t]*)\t?(.*)$')
    if id then own[#own + 1] = { id = id, f = unesc(f), b = unesc(b) } end
  end
  own_prog = load_prog(d, 'own')
end

local function esc(s) return (s:gsub('\\', '\\\\'):gsub('\t', ' '):gsub('\r', ''):gsub('\n', '\\n')) end
local function save_own(d)
  local out = {}
  for _k, c in ipairs(own) do out[#out + 1] = c.id .. '\t' .. esc(c.f) .. '\t' .. esc(c.b) end
  if #out == 0 then dremove(d, '_own.txt') else dwrite(d, '_own.txt', table.concat(out, '\n') .. '\n') end
end

local function load_dels(d)
  dels = {}
  for line in lines(dread(d, '_del.txt') or '') do if line ~= '' then dels[line] = true end end
end
local function save_dels(d)
  local out = {}
  for k in pairs(dels) do out[#out + 1] = k end
  table.sort(out)
  if #out == 0 then dremove(d, '_del.txt') else dwrite(d, '_del.txt', table.concat(out, '\n') .. '\n') end
end

------------------------------------------------------------------ scheduling

-- FSRS-6 (the open spaced-repetition scheduler Anki uses), with its default parameters. A card
-- has a stability S (days until recall drops to 90 %) and a difficulty D (1..10). Recall after
-- t days: R = (1 + FACTOR * t / S) ^ DECAY, and at 90 % retention the next interval is S days. New
-- and forgotten cards first go through steps of minutes in the same session (as in Anki). Progress
-- of the FSRS 4.5 scheduler (before 1.2.1) has the same S and D and goes on from there.
local FW = { 0.212, 1.2931, 2.3065, 8.2956, 6.4133, 0.8334, 3.0194, 0.001, 1.8722, 0.1666, 0.796,
             1.4835, 0.0614, 0.2629, 1.6483, 0.6014, 1.8729, 0.5425, 0.0912, 0.0658, 0.1542 }
local function w(i) return FW[i + 1] end
local DECAY = -w(20)
local FACTOR = 0.9 ^ (1 / DECAY) - 1
local MIN_S = 0.01                     -- the progress file keeps two decimals

local function clamp_d(x) return math.max(1, math.min(10, x)) end
local function init_d(g) return w(4) - math.exp(w(5) * (g - 1)) + 1 end
local function next_d(d, g)
  return clamp_d(w(7) * init_d(4) + (1 - w(7)) * (d - w(6) * (g - 3) * (10 - d) / 9))
end
local function recall(days, s) return (1 + FACTOR * days / s) ^ DECAY end
-- at most MAX_IVL so that now + days * 86400 stays a 32-bit number, which the reader's Lua may use
local function interval(s) return math.max(1, math.min(MAX_IVL, math.floor(s + 0.5))) end
-- the stability after rating g, days after the last review
local function next_s(d, s, days, g)
  s = math.max(s, MIN_S)
  local out
  if days < 1 then                              -- again on the same day
    local k = math.exp(w(17) * (g - 3 + w(18))) * s ^ (-w(19))
    out = s * (g > 1 and math.max(1, k) or k)
  elseif g == 1 then
    out = math.min(w(11) * d ^ (-w(12)) * ((s + 1) ^ w(13) - 1) * math.exp(w(14) * (1 - recall(days, s))),
                   s / math.exp(w(17) * w(18)))
  else
    local hard = g == 2 and w(15) or 1
    local easy = g == 4 and w(16) or 1
    out = s * (1 + math.exp(w(8)) * (11 - d) * s ^ (-w(9)) * (math.exp(w(10) * (1 - recall(days, s))) - 1) * hard * easy)
  end
  return math.max(MIN_S, out)
end

-- a card's record after rating g (1 Again, 2 Hard, 3 Good, 4 Easy) at time now:
-- { due, s, d, reps, lapses, last (time of this review), state 'l' (learning steps) or 'r' }
local function schedule(rec, g, now)
  local s, d, state = rec.s, rec.d, rec.state
  local reps, lapses = (rec.reps or 0) + 1, rec.lapses or 0
  local due
  if not s then                                 -- a new card
    s, d = w(g - 1), clamp_d(init_d(g))
    if g == 4 then state = 'r' else state, due = 'l', now + ({ 60, 6 * 60, 10 * 60 })[g] end
  else
    s, d = next_s(d, s, math.max(0, now - (rec.last or now)) / 86400, g), next_d(d, g)
    if state == 'l' then                        -- in the steps; Good and Easy graduate
      if g == 1 then due = now + (lapses > 0 and 10 * 60 or 60)
      elseif g == 2 then due = now + 6 * 60
      else state = 'r' end
    elseif g == 1 then                          -- a review forgotten
      lapses = lapses + 1
      state, due = 'l', now + 10 * 60
    end
  end
  due = due or now + interval(s) * 86400
  return { due = due, s = s, d = d, reps = reps, lapses = lapses, last = now, state = state }
end

local function span(sec)
  if sec < 3600 then return math.max(1, sec // 60) .. 'm' end
  local d = sec / 86400
  if d < 1 then return (sec // 3600) .. 'h' end
  if d < 31 then return math.floor(d + 0.5) .. 'd' end
  if d < 365 then return math.floor(d / 30 + 0.5) .. 'mo' end
  return fmt(math.floor(d / 36.5 + 0.5) / 10) .. 'y'
end

------------------------------------------------------------------ the queue

local function card_of(e)
  if e.s == 'own' then
    for _k, c in ipairs(own) do if c.id == e.l then return c end end
    return nil
  end
  local rows = shard(deck, e.s)
  local c = rows[e.l + 1]
  if c and c.f ~= '' then return c end
  return nil
end

local function rec_of(e)
  if e.s == 'own' then return own_prog[e.l] end
  local f, k = at(deck, e.s, e.l)
  return load_prog(deck, f)[k]
end

-- cards due now (reviews and learning), then new cards up to today's limit
local function build_queue(most, fresh)
  queue = {}
  local now = now_sec()
  local due = {}
  for s, m in pairs(st.mins) do
    if m <= now then
      local t = s == 'own' and own_prog or load_prog(deck, s)
      for k, r in pairs(t) do if r.due <= now then local sh, l = from(deck, s, k); due[#due + 1] = { s = sh, l = l, due = r.due } end end
    end
  end
  table.sort(due, function(a, b) return a.due < b.due end)
  for k = 1, math.min(#due, most or MAX_REVIEWS) do queue[#queue + 1] = due[k] end
  -- own cards not studied yet first, then the deck's next cards
  local want = fresh or settings.new_per_day - st.new
  for _k, c in ipairs(own) do
    if not own_prog[c.id] then queue[#queue + 1] = { s = 'own', l = c.id, new = true }; want = want - 1 end
  end
  if deck.source ~= 'own' then
    local k, total = st.next, slots(deck)
    while want > 0 and k < total do
      local s, l = k // deck.per, k % deck.per
      if not dels[s .. ':' .. l] then
        local rows = shard(deck, s)
        if #rows == 0 or l >= #rows then break end
        if rows[l + 1].f ~= '' then queue[#queue + 1] = { s = s, l = l, new = true, k = k }; want = want - 1 end
      end
      k = k + 1
    end
  end
end

local T = { log = {}, dirty = 0, ahead = {} }  -- T: Study today and the progress page
function T.load()
  T.log, T.dirty = {}, 0
  for line in lines(sread('stats.txt') or '') do
    local d, n, new, seen, good, sec = line:match('^(%d+) (%d+) (%d+) (%d+) (%d+) (%d+)$')
    if d then T.log[tonumber(d)] = { n = tonumber(n), new = tonumber(new), seen = tonumber(seen), good = tonumber(good), sec = tonumber(sec) } end
  end
end
function T.save()
  if T.dirty == 0 then return end
  local out, from_day = {}, today() - 400
  for d, v in pairs(T.log) do if d >= from_day then out[#out + 1] = d .. ' ' .. v.n .. ' ' .. v.new .. ' ' .. v.seen .. ' ' .. v.good .. ' ' .. v.sec end end
  table.sort(out)
  swrite('stats.txt', table.concat(out, '\n') .. '\n')
  T.dirty = 0
end
-- a card rated: how many a day, how many of the reviews were known, how long they took
function T.count(review, g, now)
  local d = today()
  local v = T.log[d]
  if not v then v = { n = 0, new = 0, seen = 0, good = 0, sec = 0 }; T.log[d] = v end
  v.n = v.n + 1
  if review then v.seen = v.seen + 1; if g > 1 then v.good = v.good + 1 end else v.new = v.new + 1 end
  v.sec = v.sec + math.max(1, math.min(60, now - (T.at or now)))
  T.at = now
  T.dirty = T.dirty + 1
  if T.dirty >= 10 then T.save() end
end
function T.streak()
  local d, n = today(), 0
  if not T.log[d] then d = d - 1 end
  while T.log[d] do n = n + 1; d = d - 1 end
  return n
end

-- Study today: the due cards of every deck that has been started (or put in by hand), ten of a deck
-- at a time, and the day's new cards shared out among them
function T.has(d)
  local v = settings.today[d.key]
  if v ~= nil then return v end
  return d.source == 'own' and d.cards > 0 or (d.seen or 0) > 0
end
T.MOST, T.BLOCK = 150, 10
function T.keep() local c = T.cur; if c then c.st, c.own, c.own_prog, c.dels, c.queue = st, own, own_prog, dels, queue end end
function T.use(c) T.cur = c; deck, st, own, own_prog, dels, queue = c.deck, c.st, c.own, c.own_prog, c.dels, c.queue; T.n = 0 end
function T.totals()                              -- due and new cards the session would have
  local due, new, k = 0, 0, 0
  for _, d in ipairs(decks) do if T.has(d) then due = due + (d.due or 0); new = new + (d.new or 0); k = k + 1 end end
  local v = T.log[today()]
  return math.min(due, T.MOST), math.min(new, math.max(0, settings.new_per_day - (v and v.new or 0))), k
end
-- after a card: the next deck when this one is through or has had its ten
function T.settle()
  if not T.list then return #queue > 0 end
  T.keep()
  if #queue == 0 then
    for k, c in ipairs(T.list) do if c == T.cur then table.remove(T.list, k); T.k = k; break end end
    if #T.list == 0 then return false end
    if T.k > #T.list then T.k = 1 end
    T.use(T.list[T.k])
  elseif T.n >= T.BLOCK and #T.list > 1 then
    for k, c in ipairs(T.list) do if c == T.cur then T.k = k % #T.list + 1; break end end
    T.use(T.list[T.k])
  end
  return true
end

local function counts()
  if T.list then
    local n, r = 0, 0
    for _, c in ipairs(T.list) do for _, e in ipairs(c == T.cur and queue or c.queue) do if e.new then n = n + 1 else r = r + 1 end end end
    return n, r
  end
  local n, r = 0, 0
  for _k, e in ipairs(queue) do if e.new then n = n + 1 else r = r + 1 end end
  return n, r
end

------------------------------------------------------------------ opening a deck

local function open_deck(d)
  T.list, T.cur = nil, nil
  T.at = now_sec()
  deck = d
  st = load_state(d)
  load_own(d); load_dels(d)
  if settings.last ~= d.key then settings.last = d.key; save_settings() end
  build_queue()
  screen, shown, scroll, last, session.done, msg = 'study', false, 0, nil, 0, nil
  if #queue == 0 then screen = 'done' end
  save_state(d)
end

function T.start()
  local due, fresh = T.totals()
  local with = 0
  for _, d in ipairs(decks) do if T.has(d) and (d.new or 0) > 0 then with = with + 1 end end
  T.list, T.cur = {}, nil
  for _, d in ipairs(decks) do
    if T.has(d) and ((d.due or 0) > 0 or (d.new or 0) > 0 and fresh > 0 or d.source == 'own') then
      pcall(function() ctx.budget:extend() end)
      deck = d
      st = load_state(d)
      load_own(d); load_dels(d)
      local share = (d.new or 0) > 0 and math.min(d.new, (fresh + with - 1) // math.max(1, with)) or 0
      if (d.new or 0) > 0 then with = with - 1 end
      build_queue(math.min(due, 60), share)
      local n = 0
      for _, e in ipairs(queue) do if not e.new then n = n + 1 end end
      due, fresh = due - n, math.max(0, fresh - (#queue - n))
      if #queue > 0 then T.list[#T.list + 1] = { deck = d, st = st, own = own, own_prog = own_prog, dels = dels, queue = queue } end
    end
  end
  shown, scroll, last, session.done, msg = false, 0, nil, 0, nil
  T.at = now_sec()
  if #T.list == 0 then T.list, screen, deck = nil, 'decks', nil; return false end
  T.use(T.list[1])
  screen = 'study'
  return true
end

-- due and new counts for the deck list, without opening the deck. It also adds the cards due on
-- each local day from today (td, offset off) to today + AHEAD into days[0 .. AHEAD] (overdue ones
-- on today): every progress file whose earliest due falls in those days is read once, only the
-- due times taken from it (no records kept)
local AHEAD = 30
local function summary(d, days, td, off)
  local s = load_state(d)
  local now, due = now_sec(), 0
  local stop = (td + AHEAD + 1) * 86400 - off    -- the end of the last day, in epoch seconds
  for k, m in pairs(s.mins) do
    if m < stop then
      pcall(function() ctx.budget:extend() end)
      for line in lines(dread(d, pname(k)) or '') do
        local u = tonumber(line:match('^%S+ (%-?%d+) '))
        if u then
          if u <= now then due = due + 1 end
          if u < stop then
            local i = math.max(0, (u + off) // 86400 - td)
            days[i] = days[i] + 1
          end
        end
      end
    end
  end
  local left = d.source == 'own' and 0 or math.max(0, d.cards - s.next)
  d.seen = math.min(s.next, d.cards)
  return due, math.min(math.max(0, settings.new_per_day - s.new), left)
end

-- Reading Home's "From your apps" (Public/Reading Home/anki.dat): the review cards due on each
-- day ahead over all decks, so its count stays right while Anki is not opened, and the new cards
-- still allowed today. Days without cards are left out
local function write_today(days, td, new)
  local rows = {}
  for i = 0, AHEAD do
    if days[i] > 0 then rows[#rows + 1] = 'due\t' .. TD.ymd(td + i) .. '\t' .. days[i] end
  end
  rows[#rows + 1] = 'new\t' .. new
  TD.write('anki', 'Anki', rows)
end

-- the deck list's numbers, worked out when the list is shown, not on every redraw; then the
-- file for Reading Home
local function refresh_summaries()
  local off = local_off()
  local td = (now_sec() + off) // 86400
  local days, new = {}, 0
  for i = 0, AHEAD do days[i] = 0 end
  T.ahead = days
  for _k, d in ipairs(decks) do
    if _k % 4 == 0 then pcall(function() ctx.budget:extend() end) end
    d.due, d.new = summary(d, days, td, off)
    new = new + d.new
    if d.source == 'own' then
      d.cards = 0
      for l in lines(sread('my_own.txt') or '') do if l ~= '' then d.cards = d.cards + 1 end end
    end
  end
  write_today(days, td, new)
end
------------------------------------------------------------------ lock screen

-- lock_cards.txt for lockscreen.lua: the lock deck's name, then up to LOCK_CARDS cards as
-- "front<TAB>back" (then the pictures of a card with pictures): those due within a day, then the
-- next new ones. Written when the deck list
-- shows and when the app is left, so the lock screen follows the studying.
local LOCK_CARDS = 30
local function write_lock_cards()
  local d
  for _k, x in ipairs(decks) do if x.key == settings.lock_deck then d = x end end
  if not d then return end
  local s, now, out = load_state(d), now_sec(), {}
  local mine = {}
  for line in lines(dread(d, '_own.txt') or '') do
    local id, f, b = line:match('^([^\t]+)\t([^\t]*)\t?(.*)$')
    if id then mine[id] = { f = f, b = b } end
  end
  local deleted = {}
  for line in lines(dread(d, '_del.txt') or '') do deleted[line] = true end
  local function add(f, b, fs, bs)
    if f and f ~= '' and #out < LOCK_CARDS then
      local pic = (fs or '') ~= '' or (bs or '') ~= ''
      out[#out + 1] = f .. '\t' .. b:gsub('^\2', '') .. (pic and ('\t' .. fs .. '\t' .. bs) or '')
    end
  end
  local function base(sh, l)
    local c = shard(d, sh)[l + 1]
    if c then add(esc(c.f), esc(c.b), c.fs, c.bs) end
  end
  local due = {}
  for k, m in pairs(s.mins) do
    if m <= now + 86400 then
      for l, r in pairs(load_prog(d, k)) do if r.due <= now + 86400 then local sh, n = from(d, k, l); due[#due + 1] = { s = sh, l = n, due = r.due } end end
    end
  end
  table.sort(due, function(a, b) return a.due < b.due end)
  for _k, e in ipairs(due) do
    if e.s == 'own' then local c = mine[e.l]; if c then add(c.f, c.b) end else base(e.s, e.l) end
  end
  local k, total = s.next, slots(d)
  while #out < LOCK_CARDS and k < total and d.source ~= 'own' do
    local sh, l = k // d.per, k % d.per
    if not deleted[sh .. ':' .. l] then
      if l >= #shard(d, sh) then break end
      base(sh, l)
    end
    k = k + 1
  end
  for _id, c in pairs(mine) do add(c.f, c.b) end
  swrite('lock_cards.txt', short_name(d) .. '\n' .. table.concat(out, '\n') .. '\n')
end

-- this deck on the lock screen, or (when it is already) off again
local function toggle_lock(d)
  local L = ctx.lockscreen
  if settings.lock_deck == d.key then
    settings.lock_deck = nil
    save_settings()
    sremove('lock_cards.txt')
    local okd, isdef = pcall(function() return L:is_default() end)
    if L and okd and isdef == true then pcall(function() L:clear_default() end) end
    msg = 'Lock screen: off.'
    return
  end
  settings.lock_deck = d.key
  save_settings()
  write_lock_cards()
  if not L then msg = 'This firmware has no app lock screen.'; return end
  -- the firmware asks "Set as lock screen" itself (Settings > Display > Off wallpaper: Default)
  local okd, isdef = pcall(function() return L:is_default() end)
  if not (okd and isdef == true) then pcall(function() L:set_default() end) end
  msg = 'Lock screen: cards from ' .. short_name(d) .. '.'
end

local function show_decks()
  T.save()
  T.list, T.cur = nil, nil
  screen, deck = 'decks', nil
  refresh_summaries()
  pcall(write_lock_cards)
end

------------------------------------------------------------------ actions

local function rate(r)
  local e = queue[1]
  if not e then return end
  local now = now_sec()
  local before = rec_of(e)
  local rec = schedule(before or {}, r, now)
  save_err = nil
  T.count(not e.new and before ~= nil and before.state == 'r', r, now)
  last = { e = e, before = before, next = st.next, new = st.new, queue = { table.unpack(queue) }, ctx = T.cur, had = T.list and { table.unpack(T.list) } }
  if e.s == 'own' then
    own_prog[e.l] = rec
    save_prog(deck, 'own', own_prog)
  else
    local f, k = at(deck, e.s, e.l)
    local t = load_prog(deck, f)
    t[k] = rec
    save_prog(deck, f, t)
  end
  if e.new then
    st.new = st.new + 1
    if e.k then st.next = math.max(st.next, e.k + 1) end
  end
  save_state(deck)
  table.remove(queue, 1)
  if rec.due < now + LEARN_S then table.insert(queue, math.min(#queue + 1, 4), { s = e.s, l = e.l }) end
  session.done = session.done + 1
  shown, scroll, msg = false, 0, save_err and ('Progress not saved: ' .. save_err) or nil
  kit.moved()
  T.n = (T.n or 0) + 1
  if not T.settle() then screen = 'done'; T.save() end
end

local function undo()
  if not last then msg = 'Nothing to undo.'; return end
  local e = last.e
  if last.had then
    if T.cur then T.keep() end
    T.list = last.had
    T.use(last.ctx)
  end
  local log = T.log[today()]
  if log and log.n > 0 then log.n = log.n - 1; if e.new then log.new = math.max(0, log.new - 1) end end
  if e.s == 'own' then
    own_prog[e.l] = last.before
    save_prog(deck, 'own', own_prog)
  else
    local f, k = at(deck, e.s, e.l)
    local t = load_prog(deck, f)
    t[k] = last.before
    save_prog(deck, f, t)
  end
  st.next, st.new, queue = last.next, last.new, last.queue
  save_state(deck)
  session.done = math.max(0, session.done - 1)
  last, shown, scroll, screen, msg = nil, false, 0, 'study', nil
end

local function delete_current()
  local e = queue[1]
  if not e then return end
  if e.s == 'own' then
    for k, c in ipairs(own) do if c.id == e.l then table.remove(own, k); break end end
    save_own(deck)
    own_prog[e.l] = nil
    save_prog(deck, 'own', own_prog)
  else
    dels[e.s .. ':' .. e.l] = true
    save_dels(deck)
    local f, k = at(deck, e.s, e.l)
    local t = load_prog(deck, f)
    if t[k] then t[k] = nil; save_prog(deck, f, t) end
    if e.new and e.k then st.next = math.max(st.next, e.k + 1) end
  end
  save_state(deck)
  for k = #queue, 1, -1 do
    if queue[k].s == e.s and queue[k].l == e.l then table.remove(queue, k) end
  end
  last, shown, scroll, msg = nil, false, 0, 'Card deleted.'
  if not T.settle() then screen = 'done' end
end

local function add_card(d)
  local function ask(title, value, fn)
    ctx.input:text({ title = title, text = value or '', max_bytes = 256 }, function(c, s) pcall(fn, s) ; kit.refresh() end)
  end
  ask('New card: front', '', function(front)
    if not front or front == '' then return end
    ask('New card: back', '', function(back)
      if not back or back == '' then return end
      if deck ~= d then deck = d; st = load_state(d); load_own(d); load_dels(d) end
      local id = 'o' .. now_sec() .. math.random(10, 99)
      own[#own + 1] = { id = id, f = front, b = back }
      save_err = nil
      save_own(d)
      if screen == 'study' or screen == 'done' then
        queue[#queue + 1] = { s = 'own', l = id, new = true }
        if screen == 'done' then screen = 'study'; shown = false end
      end
      msg = save_err and ('Card not saved: ' .. save_err) or 'Card added.'
      if screen == 'decks' then refresh_summaries() end
    end)
  end)
end

------------------------------------------------------------------ from the reader (API 2.39)

-- The reader's "Add to Anki" button on its word panel (manifest reader_actions) stores the word,
-- the dictionary's headword and definition and the sentence it is in, in ctx.inbox. Each becomes
-- a card in My cards: the headword (or the word) on the front; the definition, the sentence and
-- the book's title on the back. A word already on the front of a card in My cards is skipped.
local function take_inbox()
  local box = ctx.inbox
  if not box then return end
  local my
  for _i, d in ipairs(decks) do if d.key == 'my' then my = d end end
  if not my then return end
  local function trim(s) return (tostring(s or ''):gsub('^%s+', ''):gsub('%s+$', '')) end
  local function low(s) return (trim(s):gsub('[A-Z]', function(c) return string.char(c:byte() + 32) end)) end
  local added = 0
  for _round = 1, 20 do
    local ok, list = pcall(function() return box:list(50) end)
    if not ok or type(list) ~= 'table' or #list == 0 then break end
    if added == 0 then load_own(my) end
    local have = {}
    for _k, c in ipairs(own) do have[low(c.f)] = true end
    local last, changed = 0, false
    for _k, r in ipairs(list) do
      pcall(function() ctx.budget:extend() end)
      if r.kind == 'word' then
        local front = trim(r.headword) ~= '' and trim(r.headword) or trim(r.text)
        if front ~= '' and not have[low(front)] then
          local back = {}
          if trim(r.definition) ~= '' then back[#back + 1] = trim(r.definition) .. '\n' end
          if trim(r.context) ~= '' then back[#back + 1] = trim(r.context) end
          if trim(r.book_title) ~= '' then back[#back + 1] = '(' .. trim(r.book_title) .. ')' end
          own[#own + 1] = { id = 'o' .. now_sec() .. 'r' .. tostring(r.seq), f = front, b = table.concat(back, '\n') }
          have[low(front)] = true
          added, changed = added + 1, true
        end
      end
      last = math.max(last, math.tointeger(tonumber(r.seq) or 0) or 0)
    end
    if changed then save_own(my) end
    if last > 0 then pcall(function() box:ack(last) end) end
    if #list < 50 then break end
  end
  if added > 0 then
    own, own_prog = {}, {}
    msg = added .. (added == 1 and ' card' or ' cards') .. ' added to My cards from your books.'
  end
end

------------------------------------------------------------------ drawing

-- pictures: the reader draws text left to right only and refuses right-to-left text (Arabic,
-- Hebrew ...), so the converter on the tools site draws it. A drawn line of a side is "\1k,h,w,a"
-- (the side's k-th picture, its height and width; a = r / l: right or left aligned), and the
-- card's line carries two more fields, the front's and the back's pictures: 1-bit PNGs in base64,
-- comma separated. One picture per line, drawn whole (the reader refuses g:image's src on a
-- decoded picture). The host keeps 8 decoded pictures at most: only those of the shown card's
-- visible lines are kept, and when the 8 are taken the ones not on screen are let go.
local pics = { card = nil, img = {} }    -- img['f' .. k] / img['b' .. k] = picture or false
local function pics_release(keep)
  for key, im in pairs(pics.img) do
    if not (keep and keep[key]) then
      if im then pcall(function() im:release() end) end
      pics.img[key] = nil
    end
  end
end
-- the card on screen: the pictures of the one before are let go
local function pics_for(c)
  if pics.card ~= c then pics_release(nil); pics.card = c end
end
local function nth(list, k)
  local i = 0
  for b64 in (list or ''):gmatch('[^,]+') do
    i = i + 1
    if i == k then return b64 end
  end
end
local function decode(b64)
  local ok, im, err = pcall(function()
    local bytes = ctx.base64:decode(b64)
    if not bytes then return nil, 'invalid_argument' end
    return ctx.image:decode(bytes, { max_w = 480, max_h = 1024 })
  end)
  if ok then return im, err end
  return nil, 'error'
end
-- the k-th picture of a side of card c; frame: the pictures drawn in this frame
local function picture(c, side, k, frame)
  pics_for(c)
  local key = side .. k
  local v = pics.img[key]
  if v == nil then
    v = false
    local b64 = nth(side == 'f' and c.fs or c.bs, k)
    if b64 and ctx.image and ctx.base64 then
      local im, err = decode(b64)
      if not im and err == 'limit_exceeded' then pics_release(frame); im = decode(b64) end
      v = im or false
    end
    pics.img[key] = v
  end
  frame[key] = true
  return v or nil
end
local function pic_mark(l)
  local k, h, w, a = l:match('^\1(%d+),(%d+),(%d+),([lr])$')
  if k then return { k = tonumber(k), h = tonumber(h), w = tonumber(w), a = a } end
end

-- the card as rows of text: { text, font name, centred } (with pic and side for a drawn line)
-- and a divider (false) before the back
-- an answer that starts with \2 holds the question too (a filled-in sentence): it stands alone
local function card_rows(c, with_back)
  local rows, maxw = {}, W - 60
  local alone = with_back and c.b:sub(1, 1) == '\2'
  if alone then c = { f = c.f, b = c.b:sub(2) } end
  local first = true
  local function large(t) for h in t:gmatch('\1%d+,(%d+)') do if tonumber(h) >= 160 then return true end end return false end
  local swap = with_back and large(c.f) and large(c.b)                   -- two large pictures: the answer's takes the place
  local big = (utf8.len(c.f) or #c.f) <= 90 and 'large' or 'medium'      -- a long question in the smaller type
  for para in (alone and '' or c.f .. '\n'):gmatch('([^\n]*)\n') do
    local fname = first and big or 'medium'
    local m = pic_mark(para)
    if m then if not (swap and large(para)) then rows[#rows + 1] = { '', fname, true, pic = m, side = 'f' } end
    else
      for _k, l in ipairs(kit.wrap(para, fname, maxw)) do rows[#rows + 1] = { l, fname, true } end
    end
    first = false
  end
  if with_back then
    if not alone then rows[#rows + 1] = false end
    first = true
    for para in (c.b .. '\n'):gmatch('([^\n]*)\n') do
      local m = pic_mark(para)
      if m then rows[#rows + 1] = { '', 'medium', false, pic = m, side = 'b' }
      else
        local ans = first and (utf8.len(para) or #para) <= 60               -- a short answer stands out
        for _k, l in ipairs(kit.wrap(para, ans and 'large' or 'medium', maxw)) do rows[#rows + 1] = { l, ans and 'large' or 'medium', ans } end
        if ans and c.b:find('\n') then rows[#rows + 1] = { '', 'small' } end
        first = false
      end
    end
  end
  return rows
end

local function row_h(r)
  if not r then return 22 end
  return r.pic and r.pic.h or (kit.line_h(r[2]) + 4)
end

local function draw_study(gg)
  local e = queue[1]
  local c = e and card_of(e)
  if not c then
    -- a card that went missing (its file changed): skip it
    table.remove(queue, 1)
    if not T.settle() then screen = 'done' end
    kit.refresh()
    return
  end
  pics_for(c)
  local frame = {}
  local rows = card_rows(c, shown)
  local area = BTN_Y - 16 - TOP
  local total = 0
  for _k, r in ipairs(rows) do total = total + row_h(r) end
  max_scroll = 0
  -- skip whole rows from the top while scrolled
  local first, skipped, npics = 1, 0, 0
  for _k, r in ipairs(rows) do if r and r.pic then npics = npics + 1 end end
  while first <= #rows and skipped < scroll and (total - skipped > area or npics > 8) do
    local r = rows[first]
    if r and r.pic then npics = npics - 1 end
    skipped = skipped + row_h(r); first = first + 1
  end
  -- the rows that fit, with at most 8 pictures (the host's limit; the rest come with a swipe), and
  -- the pictures of the rows before let go first, so the new ones can be decoded
  local vis, n = {}, 0
  local y = TOP + 14
  if total < area - 30 and scroll == 0 then y = TOP + math.max(14, (area - total) // (shown and 4 or 2)) end
  gg:rect(10, TOP, W - 20, BTN_Y - 14 - TOP, { line_width = 2, radius = 16 })
  for k = first, #rows do
    local r = rows[k]
    if y + row_h(r) > TOP + area or (r and r.pic and n == 8) then max_scroll = scroll + 1; break end
    if r and r.pic then n = n + 1; frame[r.side .. r.pic.k] = true end
    vis[#vis + 1] = { r, y }
    y = y + row_h(r)
  end
  pics_release(frame)
  for _k, v in ipairs(vis) do
    local r, y = v[1], v[2]
    if r and r.pic then
      local p = r.pic
      local im = picture(c, r.side, p.k, frame)
      local x = r[3] and (W - p.w) // 2 or (p.a == 'r' and W - 24 - p.w or (W - p.w) // 2)
      if im then gg:image(im, x, y)
      else gg:text(20, y, '(a picture this reader cannot show)', { font = kit.font('small') }) end
    elseif r then
      local f = kit.font(r[2])
      local x = r[3] and (W - kit.width(f, r[1])) // 2 or 30
      gg:text(x, y, r[1], { font = f })
    else
      gg:line(30, y + 10, W - 30, y + 10, { line_width = 2 })
    end
  end
  if max_scroll > scroll then gg:text(W - 150, BTN_Y - 42, 'more: swipe up', { font = kit.font('small') }) end
  if scroll > 0 then gg:text(W - 150, TOP + 6, 'swipe down: top', { font = kit.font('small') }) end
  if not shown then
    kit.button(gg, 12, BTN_Y, W - 24, BTN_H, 'Show answer', { font = 'large' })
  else
    local now = now_sec()
    local rec = rec_of(e) or {}
    local bw = math.floor((W - 24 - 3 * 8) / 4)
    for k, label in ipairs({ 'Again', 'Hard', 'Good', 'Easy' }) do
      local x = 12 + (k - 1) * (bw + 8)
      gg:rect(x, BTN_Y, bw, BTN_H, { line_width = 2 })
      local f, s = kit.font('medium'), kit.font('small')
      gg:text(x + (bw - kit.width(f, label)) // 2, BTN_Y + 10, label, { font = f })
      local t = span(schedule(rec, k, now).due - now)
      gg:text(x + (bw - kit.width(s, t)) // 2, BTN_Y + 40, t, { font = s })
    end
  end
end

-- what the list shows: at the top the deck studied last, the folders and the decks in none; in a
-- folder its decks. { kind = 'last' | 'folder' | 'deck', d, name, ... }
local function entries()
  local out, seen = {}, {}
  if folder then
    for _, d in ipairs(decks) do if folder_of(d) == folder then out[#out + 1] = { kind = 'deck', d = d } end end
    table.sort(out, function(a, b) return short_name(a.d) < short_name(b.d) end)
    return out
  end
  local tdue, tnew, tn = T.totals()
  if tn > 1 then out[1] = { kind = 'today', due = tdue, new = tnew, n = tn } end
  for _, d in ipairs(decks) do if d.key == settings.last then out[#out + 1] = { kind = 'last', d = d } end end
  local rest = {}
  for _, d in ipairs(decks) do
    local f = folder_of(d)
    if f then
      local e = seen[f]
      if not e then e = { kind = 'folder', name = f, n = 0, cards = 0, due = 0, seen = 0 }; seen[f] = e; out[#out + 1] = e end
      e.n, e.cards, e.due, e.seen = e.n + 1, e.cards + d.cards, e.due + (d.due or 0), e.seen + (d.seen or 0)
    else rest[#rest + 1] = { kind = 'deck', d = d } end
  end
  for _, e in ipairs(rest) do out[#out + 1] = e end
  return out
end
local function pages() return math.max(1, math.ceil(#entries() / ROWS)) end

local function draw_decks(gg)
  local small, medium = kit.font('small'), kit.font('medium')
  local list = entries()
  if page >= pages() then page = 0 end
  for k = page * ROWS + 1, math.min(#list, page * ROWS + ROWS) do
    local e = list[k]
    local d = e.d
    local y = TOP + (k - page * ROWS - 1) * ROW_H
    local x = 24
    gg:rect(12, y + 3, W - 24, ROW_H - 8, { line_width = e.kind == 'last' and 4 or 2, radius = 14 })
    if e.kind == 'today' then                        -- a page of the calendar with a tick
      gg:rect(28, y + 24, 38, 36, { line_width = 3, radius = 5 }); gg:rect(28, y + 24, 38, 10, { fill = true, radius = 3 })
      gg:rect(36, y + 18, 5, 9, { fill = true, radius = 2 }); gg:rect(53, y + 18, 5, 9, { fill = true, radius = 2 })
      gg:polyline({ 38, y + 47, 45, y + 53, 57, y + 40 }, { line_width = 4 })
    elseif e.kind == 'folder' then                   -- an open folder: the back with its tab, a sheet, the front
      gg:polyline({ 27, y + 58, 27, y + 25, 30, y + 22, 41, y + 22, 46, y + 28, 63, y + 28, 66, y + 31, 66, y + 36 }, { line_width = 3 })
      gg:polyline({ 34, y + 38, 34, y + 33, 60, y + 33, 60, y + 38 }, { line_width = 1 })
      gg:polygon({ 27, y + 61, 36, y + 39, 76, y + 39, 67, y + 61 }, { fill = true })
    else                                             -- two cards, one behind the other
      gg:rect(36, y + 20, 34, 40, { line_width = 2, radius = 4 })
      gg:rect(28, y + 26, 34, 40, { fill = true, color = 0 }); gg:rect(28, y + 26, 34, 40, { line_width = 2, radius = 4 })
      gg:line(35, y + 38, 55, y + 38, { line_width = 2 }); gg:line(35, y + 46, 49, y + 46, { line_width = 2 })
    end
    x = 86
    local due, cards, seen = e.due or d and d.due or 0, e.cards or d and d.cards or 0, e.seen or d and d.seen or 0
    if e.kind == 'today' then cards, seen = 0, 0 end
    local right = due > 0 and (due .. ' due') or (e.new or d and d.new or 0) > 0 and ((e.new or d.new) .. ' new') or ''
    local rw = right == '' and 0 or kit.width(small, right) + 22
    local name = e.kind == 'last' and ('Continue: ' .. short_name(d)) or e.kind == 'today' and 'Study today' or e.name or short_name(d)
    if kit.width(medium, name) > W - 34 - x - rw then
      while #name > 1 and kit.width(medium, name .. '…') > W - 34 - x - rw do name = kit.drop_last(name) end
      name = name .. '…'
    end
    gg:text(x, y + 12, name, { font = medium })
    if rw > 0 then
      gg:rect(W - 24 - rw, y + 12, rw, 26, { line_width = due > 0 and 3 or 1, radius = 13 })
      gg:text(W - 24 - rw + 11, y + 15, right, { font = small })
    end
    local info = e.kind == 'today' and (due + e.new == 0 and 'All done, see you tomorrow' or (e.n .. ' decks, one after another'))
      or e.kind == 'folder' and (e.n .. (e.n == 1 and ' deck, ' or ' decks, ') .. commas(cards) .. ' cards')
      or (cards == 0 and d.source == 'own') and 'Long-press to add a card' or (commas(cards) .. (cards == 1 and ' card' or ' cards'))
    gg:text(x, y + 42, info, { font = small })
    if cards > 0 and not (d and d.source == 'own') then  -- how much of it has been seen
      gg:rect(W - 184, y + 49, 150, 10, { line_width = 1, radius = 5 })
      local f = 146 * seen // cards
      if seen > 0 then gg:rect(W - 182, y + 51, math.max(6, f), 6, { fill = true, radius = 3 }) end
    end
  end
end

-- the progress page: the streak, the last four weeks, what is coming, the decks that wait
function T.draw(gg)
  local small, medium, large = kit.font('small'), kit.font('medium'), kit.font('large')
  local td = today()
  local function right(x, y, s, f) gg:text(x - kit.width(f, s), y, s, { font = f }) end
  local function mid(x, w, y, s, f) gg:text(x + (w - kit.width(f, s)) // 2, y, s, { font = f }) end
  gg:text(12, 12, 'Progress', { font = large })
  -- four numbers
  local v = T.log[td] or { n = 0, new = 0, seen = 0, good = 0, sec = 0 }
  local seen, good, week = 0, 0, 0
  for i = 0, 29 do local x = T.log[td - i]; if x then seen, good = seen + x.seen, good + x.good; if i < 7 then week = week + x.n end end end
  local st4 = { { T.streak(), 'day streak' }, { v.n, 'today' }, { week, 'this week' }, { seen > 0 and (100 * good // seen .. '%') or '-', 'remembered' } }
  for k, c in ipairs(st4) do
    local x = 12 + (k - 1) * 115
    gg:rect(x, 66, 109, 78, { line_width = k == 1 and 3 or 1, radius = 12 })
    mid(x, 109, 78, tostring(c[1]), large)
    mid(x, 109, 114, c[2], small)
  end
  -- cards a day
  gg:text(12, 164, 'Cards a day, four weeks', { font = medium })
  local top = 10
  for i = 0, 27 do local x = T.log[td - i]; if x then top = math.max(top, x.n) end end
  right(W - 12, 168, 'most ' .. top, small)
  for i = 0, 27 do
    local x = 14 + (27 - i) * 16
    local n = T.log[td - i] and T.log[td - i].n or 0
    local h = n > 0 and math.max(4, 90 * n // top) or 0
    if h > 0 then gg:rect(x, 292 - h, 12, h, { fill = true, radius = 2 }) end
    if (td - i) % 7 == 4 then gg:line(x + 5, 296, x + 5, 302) end              -- Mondays
  end
  gg:line(12, 293, W - 12, 293)
  gg:text(14, 304, 'four weeks ago', { font = small }); right(W - 12, 304, 'today', small)
  -- the week ahead
  gg:text(12, 340, 'Coming up', { font = medium })
  local names = { [0] = 'Thu', 'Fri', 'Sat', 'Sun', 'Mon', 'Tue', 'Wed' }       -- day 0 was a Thursday
  local most = 1
  for i = 0, 6 do most = math.max(most, T.ahead[i] or 0) end
  for i = 0, 6 do
    local x, n = 14 + i * 65, T.ahead[i] or 0
    local h = n > 0 and math.max(3, 44 * n // most) or 0
    if h > 0 then gg:rect(x + 8, 442 - h, 46, h, { fill = i == 0, line_width = 2, radius = 3 }) end
    if n > 0 then mid(x, 62, 420 - h, tostring(n), small) end
    mid(x, 62, 448, i == 0 and 'Today' or names[(td + i) % 7], small)
  end
  gg:line(12, 443, W - 12, 443)
  -- the decks with the most cards waiting
  gg:text(12, 484, 'Waiting for you', { font = medium })
  local wait = {}
  for _, d in ipairs(decks) do if (d.due or 0) > 0 then wait[#wait + 1] = d end end
  table.sort(wait, function(a, b) return a.due > b.due or a.due == b.due and a.name < b.name end)
  for k = 1, math.min(5, #wait) do
    local y = 516 + (k - 1) * 34
    local f = folder_of(wait[k])
    gg:text(20, y, kit.short((f and f .. ': ' or '') .. short_name(wait[k]), 38), { font = small })
    right(W - 20, y, wait[k].due .. ' due', small)
    gg:line(20, y + 27, W - 20, y + 27)
  end
  if #wait == 0 then gg:text(20, 520, 'Nothing. You are up to date.', { font = small }) end
  local started, cards = 0, 0
  for _, d in ipairs(decks) do started, cards = started + (d.seen or 0), cards + d.cards end
  gg:text(12, BTN_Y - 24, commas(started) .. ' of ' .. commas(cards) .. ' cards started' .. (v.sec >= 60 and (', ' .. v.sec // 60 .. ' min today') or ''), { font = small })
  kit.button(gg, 12, BTN_Y, W - 24, BTN_H, 'Decks', { font = 'large' })
end

local DECK_BUTTONS = {
  { function() return 'New/day ' .. settings.new_per_day end, function()
      local k = 1
      for i, v in ipairs(NEW_CHOICES) do if v == settings.new_per_day then k = i end end
      settings.new_per_day = NEW_CHOICES[k % #NEW_CHOICES + 1]
      save_settings()
      refresh_summaries()
    end },
  { function() return 'Help' end, function()
      kit.show({ title = 'Anki',
                 lines = { 'Tap a deck to study it; long-press it to add a card.',
                           'More decks: convert an Anki .apkg (e.g. from ankiweb.net/shared/decks) on a computer with apkg2cards.py and copy the files into ' .. deck_folder() .. ' on the SD card in USB mode. A "front<TAB>back" .tsv list there works too.',
                           'While studying, Menu has Undo, Add card and Delete card.' },
                 rows = { { { 'Close', kit.close } } }, cancel = kit.close })
    end },
  { function() return folder and pages() == 1 and 'Back' or ('Page ' .. (page + 1) .. '/' .. pages()) end, function()
      if folder and pages() == 1 then folder, page = nil, 0 else page = (page + 1) % pages() end
    end },
}

local function menu()
  kit.show({ title = short_name(deck), lines = { session.done .. ' cards studied in this session.' },
             rows = { { { 'Undo', function() kit.close(); undo() end, last ~= nil },
                        { 'Add card', function() kit.close(); add_card(deck) end } },
                      { { 'Delete card', function()
                            kit.show({ title = 'Delete this card?', lines = { 'It will not come back in this deck.' },
                                       rows = { { { 'Delete', function() kit.close(); delete_current() end }, { 'Cancel', kit.close } } },
                                       cancel = kit.close })
                          end, screen == 'study' },
                        { 'Decks', function() kit.close(); show_decks() end } } },
             cancel = kit.close })
end

local function deck_buttons_rect(k)
  local bw = math.floor((W - 24 - 2 * 8) / 3)
  return 12 + (k - 1) * (bw + 8), BTN_Y, bw, BTN_H
end

function on_draw(c, gg)
  if not gg then return end
  local ok, e = pcall(function()
    gg:clear(0)
    if screen == 'decks' then
      gg:text(12, 12, folder or 'Anki', { font = kit.font('large') })
      local due, cards = 0, 0
      for _, d in ipairs(decks) do if not folder or folder_of(d) == folder then due, cards = due + (d.due or 0), cards + d.cards end end
      gg:text(folder and 12 or 58, 52, (due > 0 and (due .. ' due now, ') or 'Nothing due, ') .. commas(cards) .. ' cards in all', { font = kit.font('small') })
      if not folder and not kit.modal() then kit.button(gg, W - 124, 10, 112, 44, 'Progress', { font = 'small' }) end
    elseif screen == 'stats' then T.draw(gg)
    else
      -- the deck name, shortened to end before the Menu button
      local f, name = kit.font('large'), T.list and ('Today: ' .. short_name(deck)) or short_name(deck)
      if kit.width(f, name) > W - 136 then
        while #name > 1 and kit.width(f, name .. '~') > W - 136 do name = kit.drop_last(name) end
        name = name .. '~'
      end
      gg:text(12, 12, name, { font = f })
      local n, r = counts()
      gg:text(12, 52, 'New ' .. n .. '    Review ' .. r .. '    Done ' .. session.done, { font = kit.font('small') })
      kit.button(gg, W - 112, 10, 100, 44, 'Menu', { font = 'medium' })
      local all = session.done + n + r                -- how far through this session
      gg:rect(12, 80, W - 24, 10, { line_width = 1, radius = 5 })
      if all > 0 and session.done > 0 then gg:rect(14, 82, math.max(6, (W - 28) * session.done // all), 6, { fill = true, radius = 3 }) end
    end
    if kit.modal() then kit.draw_modal(gg); return end
    if screen == 'decks' then
      draw_decks(gg)
      for k, b in ipairs(DECK_BUTTONS) do
        local x, y, bw, bh = deck_buttons_rect(k)
        kit.button(gg, x, y, bw, bh, b[1](), { font = 'small' })
      end
    elseif screen == 'stats' then return
    elseif screen == 'study' then
      draw_study(gg)
    else
      gg:text(24, TOP + 40, 'Done for now!', { font = kit.font('large') })
      local lines_ = { session.done .. ' cards studied in this session.',
                       'New cards come back tomorrow; reviews when they are due.',
                       'Menu: Undo, Add card, back to the decks.' }
      local y = TOP + 90
      for _k, s in ipairs(lines_) do
        for _j, l in ipairs(kit.wrap(s, 'small', W - 48)) do gg:text(24, y, l, { font = kit.font('small') }); y = y + 26 end
        y = y + 6
      end
      kit.button(gg, 12, BTN_Y, W - 24, BTN_H, 'Decks', { font = 'large' })
    end
    if msg then gg:text(12, BTN_Y - 30, kit.short(msg, 46), { font = kit.font('small') }) end
    if ERR then gg:text(12, H - 24, kit.short('ERR ' .. ERR, 48), { font = kit.font('small') }) end
  end)
  if not ok then pcall(function() gg:text(8, H - 60, kit.short('draw ERR ' .. tostring(e), 46)) end) end
end

local function in_rect(x, y, rx, ry, rw, rh) return x >= rx and x < rx + rw and y >= ry and y < ry + rh end

local function entry_at(x, y)
  if y < TOP or y >= TOP + ROWS * ROW_H then return nil end
  return entries()[page * ROWS + (y - TOP) // ROW_H + 1]
end
local function deck_at(x, y) local e = entry_at(x, y); return e and e.d end

local function deck_menu(d)
  local on_lock = settings.lock_deck == d.key
  kit.show({ title = short_name(d),
             lines = { on_lock and 'Its cards are on the lock screen.' or 'Lock screen: shows its next cards, a new one every 30 minutes.' },
             rows = { { { T.has(d) and 'Leave out of today' or 'Put in Study today', function() kit.close(); settings.today[d.key] = not T.has(d); save_settings(); refresh_summaries() end } },
                      { { 'Study', function() kit.close(); open_deck(d) end },
                        { 'Add card', function() kit.close(); add_card(d) end } },
                      { { on_lock and 'Lock screen off' or 'Lock screen', function() kit.close(); toggle_lock(d) end },
                        { 'Close', kit.close } } },
             cancel = kit.close })
end

local function tap(x, y)
  if kit.tap_modal(x, y) then return end
  if screen == 'decks' then
    for k, b in ipairs(DECK_BUTTONS) do
      if in_rect(x, y, deck_buttons_rect(k)) then b[2](); return end
    end
    local e = entry_at(x, y)
    local d = e and e.d
    if not folder and in_rect(x, y, W - 124, 10, 112, 44) then screen, T.page = 'stats', 1; return end
    if e and e.kind == 'today' then
      if not T.start() then msg = 'Nothing due today. Tap a deck for more.' end
    elseif e and e.kind == 'folder' then folder, page = e.name, 0
    elseif d then
      if d.source == 'own' and not sread('my_own.txt') then deck_menu(d) else open_deck(d) end
    end
    return
  end
  if screen == 'stats' then if y >= BTN_Y or y < TOP and x > W - 130 then show_decks() end; return end
  if in_rect(x, y, W - 112, 10, 100, 44) then menu(); return end
  if screen == 'done' then
    if y >= BTN_Y then show_decks() end
    return
  end
  if not shown then
    if y >= TOP then shown, scroll = true, 0 end
    return
  end
  if y >= BTN_Y then
    local bw = math.floor((W - 24 - 3 * 8) / 4)
    local k = (x - 12) // (bw + 8) + 1
    if k >= 1 and k <= 4 then rate(k) end
  end
end

function on_input(c, ev)
  ERR = nil
  local handled = true
  local ok, e = pcall(function()
    if type(ev) ~= 'table' then return end
    if ev.type == 'key' and ev.key == 'back' then
      -- Back acts on its release: closes a box, leaves a study session for the deck list, and on
      -- the deck list is left to the host (which offers to exit)
      if ev.phase ~= 'up' and ev.phase ~= nil then return end
      if kit.modal() then
        if kit.modal().cancel then kit.modal().cancel() end
      elseif screen ~= 'decks' then show_decks()
      elseif folder then folder, page = nil, 0
      else handled = false end
      return
    end
    if ev.type == 'pointer' then
      local x, y = ev.x or 0, ev.y or 0
      if ev.phase == 'down' then long_done = false end
      if (ev.gesture == 'long' or ev.phase == 'hold') and not kit.modal() then
        if not long_done and screen == 'decks' then
          local d = deck_at(x, y)
          if d then deck_menu(d) end
        end
        long_done = true
        suppress_up = ev.phase ~= 'up'
        if ev.phase == 'up' then long_done = false end
        return
      end
      if ev.phase ~= 'up' then return end
      long_done = false
      if suppress_up then suppress_up = false; return end
      if ev.gesture == 'swipe_up' and screen == 'study' and not kit.modal() then
        if max_scroll > scroll then scroll = scroll + 200 end
        return
      elseif ev.gesture == 'swipe_down' and screen == 'study' and not kit.modal() then
        scroll = 0
        return
      end
      tap(x, y)
    elseif ev.type == 'key' and kit.key_accepted(ev) then
      if kit.modal() then
        return
      elseif screen == 'study' then
        if ev.key == 'down' or ev.key == 'right' then
          if not shown then shown = true elseif max_scroll > scroll then scroll = scroll + 200 end
        elseif ev.key == 'up' or ev.key == 'left' then scroll = 0 end
      elseif screen == 'decks' and (ev.key == 'down' or ev.key == 'right') then
        page = (page + 1) % pages()
      end
    end
  end)
  if not ok then ERR = tostring(e) end
  kit.refresh()
  return handled
end

function on_load(c)
  math.randomseed(kit.now_ms() or 1)
  local ok, e = pcall(function() load_settings(); T.load(); discover(); take_inbox(); refresh_summaries() end)
  if not ok then ERR = tostring(e) end
end
function on_leave() pcall(T.save); pcall(write_lock_cards) end

if rawget(_G, '__TEST') then
  __TEST.api = {
    screen = function() return screen end, decks = function() return decks end, deck = function() return deck end,
    queue = function() return queue end, state = function() return st end, shown = function() return shown end,
    schedule = schedule, span = span, prog = function(key, s) for _i, d in ipairs(decks) do if d.key == key then return load_prog(d, s) end end end, open = function(k) for _i, d in ipairs(decks) do if d.key == k then open_deck(d) end end end,
    card = function() return queue[1] and card_of(queue[1]) end, today = today, t = T, at = at, from = from, own = function() return own end,
  }
end
