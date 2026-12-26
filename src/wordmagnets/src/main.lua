-- Word Magnets (MIT): word tiles on a fridge door, dragged into poems. board.txt holds the door, the drawer and the
-- set in use; own.txt your own words; poems.txt lists the kept poems and p<id>.txt has the tiles of one.
local U = require('ui')
local SETS = require('words')
local W, H = kit.W, kit.H
local BX, BY, BW, BH = 8, 8, 464, 540                    -- the door
local TY, TH, ROW = 560, 38, 42                          -- the drawer: four rows of tiles
local MAX = 60
local board, drawer, own, poems = {}, {}, {}, {}         -- tiles: { w, x, y }; drawer: { w }
local from, held, poem, as_text = 0, nil, nil, false     -- from: the set to deal from, 0 for a mixture, 11 for your own
local MINE = #SETS + 1

local function say(w) return w:sub(1, 1) == '-' and #w > 1 and w:sub(2) or w end
local function width(w) return kit.width(kit.font('medium'), say(w)) + 22 end
local function save()
  local r = { { 'F', from } }
  for _, t in ipairs(board) do r[#r + 1] = { 'B', t.w, t.x, t.y } end
  for _, t in ipairs(drawer) do r[#r + 1] = { 'D', t.w } end
  U.save('board.txt', r)
end
local function save_own() local r = {}; for i, w in ipairs(own) do r[i] = { w } end; U.save('own.txt', r) end
local function save_poems() local r = {}; for i, p in ipairs(poems) do r[i] = { p.id, p.day, p.title } end; U.save('poems.txt', r) end
local function pfile(p) return 'p' .. p.id .. '.txt' end
local function tiles(p)
  if not p.tiles then p.tiles = {}; for _, f in ipairs(U.rows(pfile(p))) do p.tiles[#p.tiles + 1] = { w = f[1], x = tonumber(f[2]) or BX, y = tonumber(f[3]) or BY } end end
  return p.tiles
end

------------------------------------------------------------------ the tiles as lines of words

local function rows_of(list)
  local o, out = {}, {}
  for i, t in ipairs(list) do o[i] = t end
  table.sort(o, function(a, b) if a.y ~= b.y then return a.y < b.y end; return a.x < b.x end)
  for _, t in ipairs(o) do
    local r = out[#out]
    if r and t.y - r.y < 24 then r[#r + 1] = t; r.y = (r.y * (#r - 1) + t.y) / #r else out[#out + 1] = { t, y = t.y } end
  end
  for _, r in ipairs(out) do table.sort(r, function(a, b) return a.x < b.x end) end
  return out
end
local function line_text(r)
  local s = ''
  for _, t in ipairs(r) do
    if t.w:sub(1, 1) == '-' and #t.w > 1 and s ~= '' then
      local e = t.w:sub(2)
      if e:match('^[aeiouy]') and s:match('%a[^aeiou%W]e$') then s = s:sub(1, -2) end        -- shine, ing: shining
      s = s .. e
    else s = s .. (s ~= '' and ' ' or '') .. say(t.w) end
  end
  return s
end
local function lines(list) local o = {}; for i, r in ipairs(rows_of(list)) do o[i] = line_text(r) end return o end

local function tidy()
  local rows = rows_of(board)
  local n = 0
  for _, r in ipairs(rows) do                             -- how many lines it takes when the long ones are broken
    local x = 0
    n = n + 1
    for _, t in ipairs(r) do if x > 0 and x + width(t.w) > BW - 48 then n, x = n + 1, 0 end; x = x + width(t.w) + 6 end
  end
  local step = math.min(54, (BH - 40) // math.max(1, n))
  local y = BY + math.max(20, (BH - n * step) // 2 - 20)
  for _, r in ipairs(rows) do
    local x = 0
    for _, t in ipairs(r) do if x > 0 and x + width(t.w) > BW - 48 then x = 0; y = y + step end; t.x, t.y = BX + 26 + x, y; x = x + width(t.w) + 6 end
    y = y + step
  end
end

------------------------------------------------------------------ dealing

local function lay_drawer()                               -- puts the tiles of the drawer in their places; says how many fit
  local x, row = 12, 0
  for i, t in ipairs(drawer) do
    local w = width(t.w)
    if x + w > W - 12 then x, row = 12, row + 1 end
    if row > 3 then return i - 1 end
    t.x, t.y = x, TY + row * ROW
    x = x + w + 6
  end
  return #drawer
end
local function deal()
  local used = {}
  for _, t in ipairs(board) do used[t.w] = true end
  local before = {}
  for _, t in ipairs(drawer) do before[t.w] = true end
  drawer = {}
  local main, small, ends = {}, {}, {}
  local function pool(out, list) for _, w in ipairs(list) do out[#out + 1] = w end end
  if from == 0 then for i = 1, #SETS - 2 do pool(main, SETS[i][2]) end; pool(main, own)
  elseif from == MINE then pool(main, own)
  else pool(main, SETS[from][2]) end
  if from ~= #SETS - 1 then pool(small, SETS[#SETS - 1][2]) end
  if from ~= #SETS then pool(ends, SETS[#SETS][2]) end
  local function take(p, strict)
    for _ = 1, 30 do
      if #p == 0 then return nil end
      local i = math.random(#p)
      local w = table.remove(p, i)
      if not (strict and before[w]) and not (used[w] and #w > 3) then used[w] = true; return w end
    end
  end
  for k = 1, 40 do
    local w = (k % 8 == 5 and take(ends)) or (k % 3 == 0 and take(small)) or take(main, #main > 24) or take(small)
    if not w then break end
    drawer[#drawer + 1] = { w = w }
    if lay_drawer() < #drawer then drawer[#drawer] = nil; break end
  end
  lay_drawer(); save()
end

------------------------------------------------------------------ drawing

local function tile(g, w, x, y)
  local tw = width(w)
  g:rect(x, y, tw, TH, { fill = true, color = 0, radius = 3 }); g:rect(x, y, tw, TH, { line_width = 1, radius = 3 })
  g:line(x + 3, y + TH, x + tw - 1, y + TH, { line_width = 3 }); g:line(x + tw, y + 3, x + tw, y + TH, { line_width = 2 })
  g:text(x + 11, y + 7, say(w), { font = kit.font('medium') })
end
local function door(g)
  g:rect(BX, BY, BW, BH, { line_width = 3, radius = 22 })
  g:rect(BX + 10, BY + 190, 12, 150, { line_width = 2, radius = 6 })
  g:circle(BX + 16, BY + 206, 3, { fill = true }); g:circle(BX + 16, BY + 324, 3, { fill = true })
end
local function blank(g)                                   -- nothing on the door yet: a child's drawing under a magnet
  local d = U.pen(g, 150, 84, 1)
  d.white({ 6, 14, 176, 4, 186, 142, 16, 152 }, 2)
  d.ring(148, 38, 13, 2); for i = 0, 7 do local t = i * math.pi / 4; d.line({ 148 + math.cos(t) * 18, 38 + math.sin(t) * 18, 148 + math.cos(t) * 25, 38 + math.sin(t) * 25 }, 2) end
  d.white({ 44, 82, 98, 78, 101, 128, 48, 132 }, 3); d.white({ 36, 84, 70, 46, 106, 78 }, 3); d.fill(66, 104, 14, 25); d.box(84, 90, 11, 11, 2)
  d.line({ 22, 136, 60, 131, 110, 129, 172, 126 }, 2); for i = 0, 2 do d.line({ 122 + i * 16, 128, 122 + i * 16, 112 }, 2); d.disc(122 + i * 16, 107, 5, 2) end
  d.dot(92, 10, 11); d.hollow(89, 7, 3)
  U.center(g, 0, W, 262, 'Drag a word up here', 'large'); U.center(g, 0, W, 304, 'or just tap one in the drawer below')
end

local S = {}
function S.home(gg)
  door(gg)
  if #board == 0 and not held then blank(gg) end
  for _, t in ipairs(board) do if not (held and held.t == t and held.moved) then tile(gg, t.w, t.x, t.y) end end
  if #drawer == 0 then U.center(gg, 0, W, 620, from == MINE and #own == 0 and 'You have no words of your own yet' or 'The drawer is empty. Deal some more.') end
  for _, t in ipairs(drawer) do if not (held and held.t == t and held.moved) then tile(gg, t.w, t.x, t.y) end end
  if held and held.moved then gg:rect(held.x, held.y, width(held.t.w), TH, { line_width = 2, radius = 3 }); gg:text(held.x + 11, held.y + 7, say(held.t.w), { font = kit.font('medium') }) end
  U.bar(gg, { { 'Deal', deal, { on = true } }, { 'Words', function() U.go('words') end }, { 'Tidy', function() tidy(); save() end, { off = #board == 0 } }, { 'Poems', function() U.go('poems') end }, { 'More', function()
    U.menu('The door', {
      { 'Add a word', function() U.go('own') end },
      { 'Clear the door', function() if #board == 0 then U.say('It is clear already') else U.sure('Clear the door?', 'Kept poems stay in Poems. This one goes unless you kept it.', 'Clear it', function() board = {}; save() end) end end },
      { 'How it works', function() U.say('Word magnets', 'Drag words onto the door, or tap them. Drag one off the bottom to put it away. Words side by side make a line. Endings such as ing and ly join the word before them. Tidy straightens the lines.') end },
    }) end } })
end
function S.words(gg)
  U.head(gg, 'Which words?', 'The next deal comes from here, with small words mixed in')
  local function pick(i) from = i; U.back(); deal() end
  local all = { { 0, 'A bit of everything', 'words from every set' } }
  for i, s in ipairs(SETS) do local e = {}; for k = 1, 3 do e[k] = say(s[2][k]) end; all[#all + 1] = { i, s[1], table.concat(e, ', ') } end
  all[#all + 1] = { MINE, 'My own', #own == 0 and 'add some first' or U.n(#own, 'word') }
  for k, s in ipairs(all) do
    local x, y = 12 + ((k - 1) % 2) * 232, 84 + ((k - 1) // 2) * 92
    gg:rect(x, y, 224, 84, { line_width = from == s[1] and 4 or 2, radius = 10 })
    U.text(gg, x + 14, y + 14, U.fit(s[2], 200, 'medium'), 'medium'); U.text(gg, x + 14, y + 46, U.fit(s[3], 200))
    U.hit(x, y, 224, 84, function() if s[1] == MINE and #own == 0 then U.go('own') else pick(s[1]) end end)
  end
  U.btn(gg, 12, 650, W - 24, 56, 'My own words', function() U.go('own') end)
  U.bar(gg, { { 'Back', U.back } })
end
function S.own(gg)
  U.head(gg, 'My own words', #own == 0 and 'Names, places, words only you use' or 'Tap one to take it out of the box')
  if #own == 0 then
    for i, w in ipairs({ 'grandma', 'Tuesday', 'marmalade', 'the', 'attic' }) do tile(gg, w, ({ 60, 230, 90, 250, 310 })[i], ({ 150, 170, 220, 236, 236 })[i]) end
    U.para(gg, 40, 320, W - 80, 'Add as many as you like. Several at once is fine: leave a space between them. Start with a dash for an ending, like -ment.', 'medium')
  end
  local x, y, page, pages = 14, 84, U.page.own or 1, 1
  local places = {}
  for i, w in ipairs(own) do
    local tw = width(w)
    if x + tw > W - 14 then x, y = 14, y + 52 end
    if y > 610 then pages, x, y = pages + 1, 14, 84 end
    places[#places + 1] = { i, x, y, pages }; x = x + tw + 8
  end
  U.pager(gg, 'own', pages, 1, 676); page = U.page.own
  for _, q in ipairs(places) do if q[4] == page then
    local w = own[q[1]]
    tile(gg, w, q[2], q[3])
    U.hit(q[2], q[3] - 4, width(w), 48, function() U.sure('Take out ' .. say(w) .. '?', 'It stays on the door and in your poems.', 'Take it out', function() table.remove(own, q[1]); save_own() end) end)
  end end
  U.bar(gg, { { 'Back', U.back }, { '+ Add words', function() U.ask('New words, with spaces between', '', function(s)
    local n = 0
    for word in s:gmatch('[^ \t]+') do
      local w = word
      while kit.width(kit.font('medium'), w) > 300 do w = kit.drop_last(w) end
      local have = false
      for _, o in ipairs(own) do if o == w then have = true end end
      if not have and w ~= '-' and #own < 200 then own[#own + 1] = w; n = n + 1
        table.insert(drawer, 1, { w = w }); while lay_drawer() < #drawer do table.remove(drawer) end end
    end
    if n > 0 then save_own(); save() end
  end, 120) end, { on = true } } })
end
function S.poems(gg)
  U.head(gg, 'Poems', #poems == 0 and 'The ones you keep stay here' or U.n(#poems, 'poem') .. ' kept')
  U.btn(gg, 12, 78, W - 24, 56, 'Keep what is on the door', function()
    local l = lines(board)
    local id = 0
    for _, p in ipairs(poems) do id = math.max(id, p.id) end
    local p, r = { id = id + 1, day = U.today(), title = kit.short(l[1], 60) }, {}
    for i, t in ipairs(board) do r[i] = { t.w, t.x, t.y } end
    U.save(pfile(p), r); table.insert(poems, 1, p); save_poems(); poem, as_text = p, false; U.page.poems = 1; U.go('poem')
  end, { off = #board == 0 })
  if #poems == 0 then
    local x = 70
    for _, w in ipairs({ 'the', 'kettle', 'sing', '-s' }) do tile(gg, w, x, 230); x = x + width(w) + 6 end
    x = 110
    for _, w in ipairs({ 'and', 'the', 'rain' }) do tile(gg, w, x, 284); x = x + width(w) + 6 end
    x = 90
    for _, w in ipairs({ 'listen', '-s', 'too' }) do tile(gg, w, x, 338); x = x + width(w) + 6 end
    U.para(gg, 40, 430, W - 80, 'A line or two is plenty. Keep it here and clear the door for the next one.', 'medium')
  end
  local a, b = U.pager(gg, 'poems', #poems, 5, 676)
  for i = a, b do
    local p, y = poems[i], 146 + (i - a) * 104
    local l = lines(tiles(p))
    U.text(gg, 20, y + 10, U.fit(p.title, W - 120, 'medium'), 'medium'); U.right(gg, W - 20, y + 13, U.date(p.day))
    for k = 2, 3 do if l[k] then U.text(gg, 20, y + 14 + (k - 1) * 26, U.fit(l[k], W - 40)) end end
    gg:line(14, y + 100, W - 14, y + 100)
    U.hit(0, y, W, 100, function() poem, as_text = p, false; U.go('poem') end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
local function print_poem(p)
  local g, list, low, high = U.svg(), tiles(p), 9999, 0
  for _, t in ipairs(list) do low, high = math.min(low, t.y), math.max(high, t.y + TH) end
  g:raw('<g transform="translate(0 ' .. 40 - low .. ')">')
  for _, t in ipairs(list) do tile(g, t.w, t.x, t.y) end
  g:raw('</g>')
  local y = high - low + 90
  g:line(200, y, 280, y, { line_width = 1 }); y = y + 26
  for _, l in ipairs(lines(list)) do for _, s in ipairs(kit.wrap(l, 'small', W - 60)) do U.center(g, 0, W, y, s); y = y + 26 end end
  U.right(g, W - 24, y + 14, U.date(p.day, true))
  U.export('wordmagnets', U.safe(p.title) .. ' ' .. p.id .. '.html', U.page_html(p.title, g:done(), W, math.max(680, y + 50)))
end
function S.poem(gg)
  local p = poem
  local list = tiles(p)
  if as_text then
    local rows = {}
    for _, l in ipairs(lines(list)) do for _, s in ipairs(kit.wrap(l, 'large', W - 60)) do rows[#rows + 1] = s end end
    local f, step = 'large', 46
    if #rows > 13 then f, step = 'medium', 34 end
    local y = math.max(24, 300 - #rows * step // 2)
    for i, s in ipairs(rows) do if y + i * step < 650 then U.center(gg, 0, W, y + (i - 1) * step, s, f) end end
    gg:line(200, math.min(630, y + #rows * step + 12), 280, math.min(630, y + #rows * step + 12), { line_width = 2 })
    U.center(gg, 0, W, math.min(636, y + #rows * step + 24), U.date(p.day, true))
  else door(gg); for _, t in ipairs(list) do tile(gg, t.w, t.x, t.y) end; U.center(gg, 0, W, 570, U.date(p.day, true)) end
  U.btn(gg, 12, 674, 224, 52, 'As magnets', function() as_text = false end, { on = not as_text }); U.btn(gg, 244, 674, 224, 52, 'As words', function() as_text = true end, { on = as_text })
  U.bar(gg, { { 'Back', U.back }, { 'Print', function() print_poem(p) end }, { 'More', function()
    U.menu(U.fit(p.title, 380, 'medium'), {
      { 'Give it a title', function() U.ask('Title', p.title, function(s) if s ~= '' then p.title = s; save_poems() end end, 60) end },
      { 'Put it on the door', function()
        local function go() board = {}; for i, t in ipairs(list) do board[i] = { w = t.w, x = t.x, y = t.y } end; save(); U.home() end
        if #board > 0 then U.sure('The door is not empty', 'What is on it now goes, unless you kept it.', 'Go on', go) else go() end end },
      { 'Throw it away', function() U.sure('Throw this poem away?', 'This cannot be undone.', 'Throw away', function()
        U.remove(pfile(p)); for i, o in ipairs(poems) do if o == p then table.remove(poems, i) break end end; save_poems(); U.back() end) end },
    }) end } })
end

------------------------------------------------------------------ the finger

local function at(list, x, y)
  for i = #list, 1, -1 do local t = list[i]; if x >= t.x - 3 and x < t.x + width(t.w) + 3 and y >= t.y - 2 and y < t.y + TH + 3 then return i, t end end
end
local function next_place(w)                              -- a tapped word goes after the last line, or on a new one
  local rows = rows_of(board)
  local r = rows[#rows]
  if not r then return BX + 30, BY + 60 end
  local l = r[#r]
  local x, y = l.x + width(l.w) + 6, l.y
  if x + width(w) > BX + BW - 10 then x, y = BX + 30, l.y + 50 end
  return x, math.min(BY + BH - TH - 8, y)
end
local function put(w, x, y) board[#board + 1] = { w = w, x = math.max(BX + 4, math.min(BX + BW - width(w) - 5, x)), y = math.max(BY + 4, math.min(BY + BH - TH - 5, y)) } end
local function drop()
  local t = held.t
  local x, y = held.x, held.y
  if not held.moved then
    if held.drawer then x, y = next_place(t.w) else held = nil; return end
  end
  if held.drawer and #board >= MAX and (y + TH // 2 < BY + BH) then held = nil; U.say('The door is full', 'Put some words away first, or keep this poem and clear the door.'); return end
  local away = y + TH // 2 >= BY + BH
  held = nil
  for _, list in ipairs({ board, drawer }) do for i, o in ipairs(list) do if o == t then table.remove(list, i) break end end end
  if away then table.insert(drawer, 1, { w = t.w }); while lay_drawer() < #drawer do table.remove(drawer) end
  else put(t.w, x, y) end
  lay_drawer(); save()
end
U.run(S, {
  load = function()
    math.randomseed((kit.now_ms() or 1) % 100000 + U.today())
    board, drawer, own, poems, from = {}, {}, {}, {}, 0
    for _, f in ipairs(U.rows('own.txt')) do own[#own + 1] = f[1] end
    for _, f in ipairs(U.rows('board.txt')) do
      if f[1] == 'F' then from = tonumber(f[2]) or 0
      elseif f[1] == 'B' then board[#board + 1] = { w = f[2], x = tonumber(f[3]) or BX + 20, y = tonumber(f[4]) or BY + 20 }
      elseif f[1] == 'D' then drawer[#drawer + 1] = { w = f[2] } end
    end
    for _, f in ipairs(U.rows('poems.txt')) do poems[#poems + 1] = { id = tonumber(f[1]) or 0, day = tonumber(f[2]) or 0, title = f[3] or '' } end
    if #drawer == 0 and #board == 0 then deal() else lay_drawer() end
  end,
  pointer = function(ev)
    if U.cur ~= 'home' then return false end
    local x, y = math.floor(ev.x or 0), math.floor(ev.y or 0)
    if ev.phase == 'down' then
      held = nil
      local _, t = at(board, x, y)
      local d = false
      if not t then _, t = at(drawer, x, y); d = true end
      if not t then return y < TY + 4 * ROW - 4 end
      held = { t = t, drawer = d, dx = x - t.x, dy = y - t.y, sx = x, sy = y, x = t.x, y = t.y }
      return true
    end
    if not held then return false end
    if ev.phase == 'move' or ev.phase == 'hold' or ev.phase == 'up' then
      if math.abs(x - held.sx) + math.abs(y - held.sy) > 10 then held.moved = true end
      held.x, held.y = math.max(2, math.min(W - width(held.t.w) - 4, x - held.dx)), math.max(2, math.min(700, y - held.dy))
    end
    if ev.phase == 'up' then drop() elseif ev.phase == 'cancel' then held = nil end
    return true
  end,
  leave = function() held = nil end,
})
if rawget(_G, '__TEST') then __TEST.api.board = function() return board end; __TEST.api.drawer = function() return drawer end; __TEST.api.lines = lines; __TEST.api.sets = SETS end
