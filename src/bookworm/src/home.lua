-- The room and the crumb jar (ctx.state.home, shared by the whole brood), with no drawing:
-- a minute of reading is a crumb, a finished book fifty, wishes pay a little; crumbs buy treats,
-- hats and things for the room. Nothing is ever taken away.
local T = require('taste')
local R = {}

-- slot: what can stand there: key, name, price
R.SLOTS = {
  { key = 'hat', name = 'Hats', items = {
    { 'none', 'No hat', 0 }, { 'party', 'Party hat', 0 }, { 'headphones', 'Headphones', 15 }, { 'beret', 'Beret', 20 }, { 'flowers', 'Flowers', 25 },
    { 'top', 'Top hat', 30 }, { 'sleuth', 'Sleuth hat', 40 }, { 'santa', 'Santa hat', 40 }, { 'wizard', 'Wizard hat', 50 },
    { 'space', 'Space hat', 60 }, { 'cap', 'Scholar cap', 80 }, { 'crown', 'Crown', 200 } } },
  { key = 'seat', name = 'Seat', items = {
    { 'books', 'Big books', 0 }, { 'cushion', 'Cushion', 25 }, { 'cup', 'Teacup', 45 }, { 'pumpkin', 'Pumpkin', 60 }, { 'toad', 'Toadstool', 90 } } },
  { key = 'wall', name = 'Wall', items = {
    { 'none', 'Nothing', 0 }, { 'lights', 'Fairy lights', 20 }, { 'bunting', 'Bunting', 30 }, { 'moon', 'Moon picture', 45 },
    { 'clock', 'Cuckoo clock', 70 }, { 'map', 'Treasure map', 90 } } },
  { key = 'left', name = 'Left', items = {
    { 'none', 'Nothing', 0 }, { 'plant', 'Plant', 20 }, { 'stack', 'Book pile', 35 }, { 'lamp', 'Reading lamp', 50 },
    { 'telescope', 'Telescope', 100 }, { 'cat', 'Sleepy cat', 150 } } },
  { key = 'right', name = 'Right', items = {
    { 'none', 'Nothing', 0 }, { 'tea', 'Tea table', 25 }, { 'fish', 'Fish bowl', 40 }, { 'globe', 'Globe', 60 },
    { 'gram', 'Gramophone', 100 }, { 'stove', 'Little stove', 150 } } },
}
R.SLOT = {}
for _, s in ipairs(R.SLOTS) do R.SLOT[s.key] = s end
function R.item(slot, key)
  for _, i in ipairs(R.SLOT[slot].items) do if i[1] == key then return i end end
end

R.TREATS = { { 'Biscuit', 5 }, { 'Honey cake', 12 }, { 'Midnight feast', 30 } }

-- a kind of book, read for half an hour, brings something to wear
R.GIFTS = { fantasy = 'wizard', mystery = 'sleuth', classic = 'top', scifi = 'space', romance = 'flowers', nonfiction = 'cap',
            adventure = 'beret', horror = 'headphones' }

function R.new(data)
  local h = { v = 1, crumbs = 60, last_total = data.total, own = { hat_party = true },
           on = { hat = 'none', seat = 'books', wall = 'none', left = 'none', right = 'none' }, wish = nil, books = nil, gifts = {} }
  R.welcome(h)
  return h
end
-- a housewarming, once for every home: something for each bare place. Says whether anything was brought.
local FIRST = { wall = 'lights', left = 'plant', right = 'tea' }
function R.welcome(h)
  if h.welcomed then return false end
  h.welcomed = true
  local n = 0
  for slot, key in pairs(FIRST) do
    h.own[slot .. '_' .. key] = true
    if h.on[slot] == 'none' then h.on[slot] = key; n = n + 1 end
  end
  return n > 0
end

function R.owns(h, slot, key)
  local i = R.item(slot, key)
  return i and (i[3] == 0 or h.own[slot .. '_' .. key] == true) or false
end
function R.put(h, slot, key) h.on[slot] = key; h.moved = true end
function R.buy(h, slot, key)
  local i = R.item(slot, key)
  if not i then return false end
  if R.owns(h, slot, key) then R.put(h, slot, key); return true end
  if h.crumbs < i[3] then return false end
  h.crumbs = h.crumbs - i[3]
  h.own[slot .. '_' .. key] = true
  R.put(h, slot, key)
  return true
end

-- three wishes a day, the same all day: one of reading, one of variety, one of care
local READ = { 10, 15, 20, 25 }
local function yesterday(data)
  if not data.today then return 0 end
  local P = require('pet')
  local y = P.date(data.today - 1)
  for _, d in ipairs(data.days) do if d.date == y then return tonumber(d.sec) or 0 end end
  return 0
end
local function books_today(data)
  if not data.today then return 0 end
  local d, seen, n = require('pet').date(data.today), {}, 0
  for _, r in ipairs(data.book_days) do
    local id = r.id or r.title
    if r.date == d and id and not seen[id] and (tonumber(r.sec) or 0) >= 60 then seen[id] = true; n = n + 1 end
  end
  return n
end
function R.wishes(h, data)
  local day = data.today or 0
  if not h.wish or h.wish.day ~= day then
    h.wish = { day = day, done = {}, y = yesterday(data) }
    h.pats, h.treats, h.moved = 0, 0, false
  end
  local m = READ[day % 4 + 1]
  local min = (data.today_sec or 0) // 60
  local list = { { text = 'Read ' .. m .. ' minutes', pay = 15, ok = min >= m } }
  local b = (day // 4 + day) % 3
  if b == 1 then list[2] = { text = 'Dip into two different books', pay = 20, ok = books_today(data) >= 2 }
  elseif b == 2 and h.wish.y >= 300 then
    local t = h.wish.y // 60 + 1
    list[2] = { text = 'Beat yesterday: ' .. t .. ' minutes', pay = 25, ok = min >= t }
  else list[2] = { text = 'A long read: 40 minutes', pay = 25, ok = min >= 40 } end
  local c = day % 3
  if c == 0 then list[3] = { text = 'Pat me five times', pay = 5, ok = (h.pats or 0) >= 5 }
  elseif c == 1 then list[3] = { text = 'Bring me a treat', pay = 10, ok = (h.treats or 0) >= 1 }
  else list[3] = { text = 'Change something in the room', pay = 5, ok = h.moved == true } end
  for k, w in ipairs(list) do w.done = h.wish.done[k] == true end
  return list
end

-- what the reading since last time brings; returns the news: { { kind, n or name, title } .. }
function R.update(h, data, taste)
  local news = {}
  if R.welcome(h) then news[1] = { kind = 'text', text = 'A housewarming: new things for the room.' } end
  local new = math.max(0, data.total - (h.last_total or data.total))
  local n = new // 60
  if n > 0 then h.crumbs = h.crumbs + n; h.last_total = h.last_total + n * 60; news[#news + 1] = { kind = 'crumbs', n = n } end
  if data.total < (h.last_total or 0) then h.last_total = data.total end
  local fin = 0
  for _, b in ipairs(data.books) do if b.finished then fin = fin + 1 end end
  if h.books and fin > h.books then
    h.crumbs = h.crumbs + 50 * (fin - h.books)
    news[#news + 1] = { kind = 'book', n = 50 * (fin - h.books) }
  end
  h.books = math.max(fin, h.books or 0)
  -- a gift for a kind of book: guessed from the last two weeks
  local sec, authors, title = {}, {}, {}
  for _, b in ipairs(data.books) do if b.id then authors[b.id] = b.author end end
  if data.current and data.current.id then authors[data.current.id] = data.current.author or authors[data.current.id] end
  for _, r in ipairs(data.book_days) do
    local k = T.guess(r.title, authors[r.id])
    if k then sec[k] = (sec[k] or 0) + (tonumber(r.sec) or 0); title[k] = r.title end
  end
  for k, g in pairs(R.GIFTS) do
    if (sec[k] or 0) >= 1800 and not h.gifts[k] then
      h.gifts[k] = true
      if not R.owns(h, 'hat', g) then
        h.own['hat_' .. g] = true
        h.on.hat = g
        news[#news + 1] = { kind = 'gift', name = R.item('hat', g)[2], title = title[k] }
      end
    end
  end
  return news
end

-- the wishes just come true: paid once; returns how many, and whether that made all three
function R.grant(h, data)
  local list, n, all = R.wishes(h, data), 0, true
  for k, w in ipairs(list) do
    if w.ok and not w.done then h.wish.done[k] = true; w.done = true; h.crumbs = h.crumbs + w.pay; n = n + 1 end
    if not w.done then all = false end
  end
  if n > 0 and all then h.crumbs = h.crumbs + 20 end
  return n, n > 0 and all, list
end

-- the bookcase: how full, from the books finished on this reader
function R.shelf(h)
  local n = h.books or 0
  return n >= 20 and 5 or n >= 10 and 4 or n >= 5 and 3 or n >= 2 and 2 or n >= 1 and 1 or 0
end

-- the window: day, evening or night; snow from December to February
function R.window(now)
  local h, m = now and now.hour or 12, now and now.month or 6
  local t = (h >= 21 or h < 6) and 'n' or (h >= 17 or h < 8) and 'e' or 'd'
  return 'w_' .. t .. ((m == 12 or m <= 2) and 'w' or 'n')
end

return R
