-- Dream Log (MIT): write a dream down half asleep, add who and where in the morning, and see what keeps
-- coming back as stars. It counts words and says nothing about what they mean.
-- dreams.txt: one row per dream; d<id>.txt: its words; hidden.txt: words left out of the sky.
local U = require('ui')
local W, H = kit.W, kit.H
local dreams, hidden = {}, {}                 -- dreams: { id, day, first, people, places, things, feeling }, the newest first
local sel, tab, month, stars, star, held = nil, 'people', nil, nil, nil, {}
local TABS = {
  { 'people', 'People', 'Who was there?', { 'myself', 'mother', 'father', 'sister', 'brother', 'grandmother', 'grandfather', 'a friend', 'my partner', 'a child', 'a stranger', 'a crowd', 'somebody from work', 'somebody from long ago' } },
  { 'places', 'Places', 'Where was it?', { 'home', 'my old home', 'a strange house', 'school', 'work', 'a street', 'a town', 'a shop', 'a forest', 'the sea', 'a river', 'a mountain', 'a train', 'nowhere I know' } },
  { 'things', 'Things', 'What was in it?', { 'water', 'an animal', 'a door', 'stairs', 'a car', 'a phone', 'a letter', 'a book', 'food', 'clothes', 'a bag', 'a key', 'music', 'snow' } },
  { 'feeling', 'Feeling', 'How did it feel?', { 'calm', 'happy', 'curious', 'excited', 'loved', 'free', 'strange', 'lost', 'in a hurry', 'afraid', 'sad', 'angry', 'ashamed', 'nothing much' } },
}

local function list(s) local o = {}; for l in (s or ''):gmatch('[^\n]+') do o[#o + 1] = l end return o end
local function save()
  local r = {}
  for i, d in ipairs(dreams) do r[i] = { d.id, d.day, d.first, table.concat(d.people, '\n'), table.concat(d.places, '\n'), table.concat(d.things, '\n'), table.concat(d.feeling, '\n') } end
  U.save('dreams.txt', r); stars = nil
end
local function text(d) if held.id ~= d.id then held = { id = d.id, t = kit.read('d' .. d.id .. '.txt') or '' } end return held.t end
local function put(d, t)
  held = { id = d.id, t = t }; kit.write('d' .. d.id .. '.txt', t)
  local f = t:gsub('%s+', ' '):gsub('^ ', '')
  while #f > 90 do f = f:sub(1, 90):gsub('[%z\1-\127\192-\255][\128-\191]*$', '') end
  d.first = f; save()
end
local function tags(d) local o = {}; for _, t in ipairs(TABS) do for _, s in ipairs(d[t[1]]) do o[#o + 1] = s end end return o end
local function open(d) sel = d; U.page.text = 1; U.go('dream') end
local function write()
  U.write('Last night', '', function(t)
    if not t:match('%S') then return end
    local id = 0
    for _, d in ipairs(dreams) do id = math.max(id, d.id) end
    local d = { id = id + 1, day = U.today(), first = '', people = {}, places = {}, things = {}, feeling = {} }
    table.insert(dreams, 1, d); put(d, t); sel = d; U.home(); U.go('kept')
  end, 6000)
end

------------------------------------------------------------------ what keeps coming back

local STOP = {}
for w in ([[a about above across after again against ago all almost along already also although always am an and another any anything are around as ask asked at away back be became because become been before
began behind being below beside besides between both but by call called came can cannot can't come comes coming could couldn't day days did didn't do does doesn't doing done don't down dream dreamed dreaming dreams dreamt during each
either else end ended enough even ever every everybody everyone everything felt feel feeling few finally find first for found from full gave get getting give go goes going gone good got had hadn't happened hard has have haven't having he he'd he'll he's
hello her here hers herself him himself his how however i i'd i'll i'm i've if in inside instead into is isn't it it's its itself just keep kept kind knew know known last later least left less let like little long look looked looking lot
made make making many may maybe me mean might mine more morning most much must my myself near need needed never new next night no nobody none nor not nothing now of off often oh ok okay old on once one only onto or other others our ours
out outside over own part people perhaps place put quite rather really remember right said same saw say see seem seemed seen several she she's should shouldn't since so some somebody somehow someone something sometimes somewhere soon still
stood stop stopped such suddenly take taken talk talked tell than that that's the their theirs them themselves then there there's these they they're thing things think this those though thought three through till time times to together told too
took toward towards tried try trying turn turned two under until up upon us use used very want wanted was wasn't way we we'd we're well went were weren't what whatever when where which while who whole whom whose why will with within without woke wake
wasnt didnt dont cant im ive one's won't would wouldn't yes yet you you're your yours yourself bit lots start started everywhere big small]]):gmatch("[%a']+") do STOP[w] = true end
local ODD = { children = 'child', men = 'man', women = 'woman', teeth = 'tooth', feet = 'foot', mice = 'mouse', geese = 'goose', knives = 'knife', wolves = 'wolf', leaves = 'leaf', shelves = 'shelf', buses = 'bus', people = 'person' }
local function lower(s) return (s:lower():gsub('\195([\128-\158])', function(c) return '\195' .. string.char(c:byte() + 32) end)) end
local function single(w)
  if ODD[w] then return ODD[w] end
  if #w < 4 or w:match('[sui]s$') then return w end
  if w:match('%a%aies$') then return w:sub(1, -4) .. 'y' end
  if w:match('ches$') or w:match('shes$') or w:match('xes$') or w:match('sses$') then return w:sub(1, -3) end
  return (w:gsub('s$', ''))
end
-- every different word and tag of a dream, once: fn(key, as it was written)
local function each(d, body, fn)
  local seen = {}
  local function one(k, shown) if k ~= '' and not seen[k] then seen[k] = true; fn(k, shown) end end
  for _, t in ipairs(tags(d)) do
    local s = lower(t):gsub('^an? ', ''):gsub('^the ', ''):gsub('^my ', '')
    one(s:find(' ') and s or single(s), s)
  end
  for v in lower(body):gsub('\226\128\153', "'"):gmatch("[%a\128-\255'][%a\128-\255']*") do
    local w = v:gsub("^'+", ''):gsub("'+$", '')
    if not STOP[w] then w = w:gsub("'s$", ''); if #w > 2 and not STOP[w] then one(single(w), w) end end
  end
end
local function read_body(d) return held.id == d.id and held.t or kit.read('d' .. d.id .. '.txt') or '' end
local function sky()
  if stars then return stars end
  local n = {}
  for _, d in ipairs(dreams) do each(d, read_body(d), function(k) n[k] = (n[k] or 0) + 1 end) end
  local out = {}
  for k, c in pairs(n) do if c >= 2 and not hidden[k] then out[#out + 1] = { key = k, n = c, ids = {}, names = {} } end end
  n = nil
  table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.key < b.key end)
  for i = #out, 61, -1 do out[i] = nil end
  local at = {}
  for _, s in ipairs(out) do at[s.key] = s end
  for _, d in ipairs(dreams) do each(d, read_body(d), function(k, shown) local s = at[k]; if s then s.ids[#s.ids + 1] = d.id; s.names[shown] = (s.names[shown] or 0) + 1 end end) end
  for _, s in ipairs(out) do                          -- shown the way it was written most often
    local best = 0
    for w, c in pairs(s.names) do if c > best or c == best and #w < #s.name then s.name, best = w, c end end
    s.names = nil
  end
  stars = out
  return out
end

------------------------------------------------------------------ drawings

local function spark(g, x, y, r, n, w)                 -- a star of light: long and short points
  local p = {}
  for i = 0, n * 4 - 1 do local a = i * math.pi / (n * 2); local q = i % 4 == 0 and r or i % 2 == 0 and r * 0.62 or r * 0.3; p[#p + 1] = x + math.floor(math.sin(a) * q + 0.5); p[#p + 1] = y - math.floor(math.cos(a) * q + 0.5) end
  g:polygon(p, { fill = true, color = w and 0 or nil })
  if w then p[#p + 1] = p[1]; p[#p + 1] = p[2]; g:polyline(p, { line_width = w }) end
end
local function crescent(g, x, y, r, w)
  local p = {}
  for i = 0, 24 do local a = math.rad(40 + i * 280 / 24); p[#p + 1] = x + math.floor(math.cos(a) * r + 0.5); p[#p + 1] = y + math.floor(math.sin(a) * r + 0.5) end
  local ex, ey = math.cos(math.rad(40)) * r, math.sin(math.rad(40)) * r           -- the tips; the inner curve is a circle through them
  local cx = r * 0.62; local q = math.sqrt((ex - cx) ^ 2 + ey ^ 2)
  local a0 = math.deg(math.atan(-ey, ex - cx)); if a0 > 0 then a0 = a0 - 360 end
  local a1 = -360 - a0
  for i = 1, 17 do local a = math.rad(a0 + (a1 - a0) * i / 18); p[#p + 1] = x + math.floor(cx + math.cos(a) * q + 0.5); p[#p + 1] = y + math.floor(math.sin(a) * q + 0.5) end
  g:polygon(p, { fill = true, color = 0 }); p[#p + 1] = p[1]; p[#p + 1] = p[2]; g:polyline(p, { line_width = w or 3 })
end
local function hills(g, y, night)                      -- a sleeping house under the sky
  g:polyline({ 0, y + 30, 70, y + 12, 150, y + 6, 240, y + 22, 330, y + 34, 410, y + 18, W, y + 8 }, { line_width = 3 })
  local d = U.pen(g, 330, y - 38, 1)
  d.box(8, 26, 52, 44, 3); d.white({ 0, 28, 34, 0, 68, 28 }, 3); d.box(46, -4, 8, 16, 2); d.box(26, 40, 16, 16, 2); d.line({ 34, 40, 34, 56 }, 2); d.line({ 26, 48, 42, 48 }, 2)
  g:polyline({ 312, y + 33, 330, y + 34, 410, y + 18 }, { line_width = 3 })
  local e = U.pen(g, 60, y - 50, 1)
  e.fill(18, 40, 5, 24); e.white({ 20, 0, 38, 46, 3, 46 }, 3); for i = 0, 2 do e.line({ 14 - i * 3, 20 + i * 10, 24 - i * 3, 24 + i * 9 }, 2) end
end

------------------------------------------------------------------ screens

local S = {}
function S.home(gg)
  crescent(gg, 92, 90, 54, 4)
  for _, s in ipairs({ { 190, 48, 12 }, { 262, 104, 8 }, { 338, 40, 9 }, { 412, 92, 14 }, { 186, 128, 7 }, { 346, 138, 6 } }) do spark(gg, s[1], s[2], s[3], 2) end
  gg:rect(20, 176, W - 40, 236, { line_width = 5, radius = 28 }); gg:rect(30, 186, W - 60, 216, { line_width = 1, radius = 20 })
  U.center(gg, 0, W, 262, 'Write it down', 'large')
  U.center(gg, 0, W, 306, 'A few words are enough', 'medium')
  U.hit(0, 0, W, 430, write)
  local d = dreams[1]
  if d then
    local n = U.today() - d.day
    U.text(gg, 24, 432, n <= 0 and 'This morning' or 'The last one, ' .. U.ago(n))
    gg:rect(20, 460, W - 40, 128, { line_width = 2, radius = 12 }); U.para(gg, 36, 474, W - 76, d.first, 'medium', 2)
    local t = tags(d)
    U.text(gg, 36, 546, U.fit(#t == 0 and 'Awake now? Tap to add who and where.' or table.concat(t, ', '), W - 80))
    U.hit(20, 460, W - 40, 128, function() open(d) end)
  else U.para(gg, 44, 470, W - 88, 'Dreams fade in minutes. Put the reader by the bed, tap anywhere up there, and type what is left. The rest can wait until morning.', 'medium') end
  hills(gg, 676)
  U.bar(gg, { { 'By month', function() month = nil; U.go('month') end }, { 'The sky', function() U.page.sky = 1; U.go('sky') end } })
end
function S.kept(gg)
  crescent(gg, 240, 200, 100, 5); for _, s in ipairs({ { 90, 110, 14 }, { 400, 130, 18 }, { 380, 290, 9 }, { 96, 270, 10 } }) do spark(gg, s[1], s[2], s[3], 2) end
  U.center(gg, 0, W, 350, 'It is safe here.', 'large'); U.center(gg, 0, W, 396, 'Go back to sleep, or stay a moment.', 'medium')
  U.btn(gg, 20, 450, W - 40, 130, 'Good night', U.back, { font = 'large' })
  U.btn(gg, 20, 600, W - 40, 110, 'Add who and where', function() local d = sel; U.home(); open(d); tab = 'people'; U.page.opt = 1; U.go('tags') end, { font = 'large' })
end
local function rows_of(d, w)
  local rows = {}
  for p in (text(d) .. '\n'):gmatch('([^\n]*)\n') do if p == '' then rows[#rows + 1] = '' else for _, r in ipairs(kit.wrap(p, 'medium', w)) do rows[#rows + 1] = r end end end
  while rows[#rows] == '' and #rows > 1 do rows[#rows] = nil end
  return rows
end
local function print_page(d)
  local g = U.svg()
  local rows = rows_of(d, 440)
  crescent(g, 84, 84, 36, 3); spark(g, 150, 60, 8, 2); spark(g, 440, 56, 12, 2); spark(g, 486, 104, 7, 2)
  U.text(g, 170, 72, U.date(d.day, true), 'large')
  g:line(40, 140, 500, 140, { line_width = 2 })
  local y = 170
  for _, r in ipairs(rows) do U.text(g, 50, y, r, 'medium'); y = y + 31 end
  y = y + 20
  for _, t in ipairs(TABS) do if #d[t[1]] > 0 then y = U.para(g, 50, y, 440, t[2] .. ': ' .. table.concat(d[t[1]], ', ')) + 6 end end
  local h = math.max(764, y + 50)
  g:rect(16, 16, 508, h - 32, { line_width = 2, radius = 18 }); g:rect(23, 23, 494, h - 46, { line_width = 1, radius = 14 })
  U.export('dreamlog', 'Dream ' .. U.safe(U.date(d.day, true)) .. ' ' .. d.id .. '.html', U.page_html('A dream, ' .. U.date(d.day, true), g:done(), 540, h))
end
function S.dream(gg)
  local d = sel
  crescent(gg, 38, 36, 22, 3); U.text(gg, 76, 12, U.date(d.day, true), 'large'); U.text(gg, 76, 46, U.ago(U.today() - d.day):gsub('^%l', string.upper) .. '. Tap the words to change them.')
  gg:rect(12, 80, W - 24, 380, { line_width = 2, radius = 12 })
  local rows = rows_of(d, W - 64)
  local per = #rows > 11 and 10 or 11
  local a, b = U.pager(gg, 'text', #rows, per)
  for i = a, b do U.text(gg, 30, 96 + (i - a) * 31, rows[i], 'medium') end
  if #rows > 11 then U.center(gg, 0, W, 434, U.page.text .. ' / ' .. (#rows + per - 1) // per) end
  U.hit(12, 80, W - 24, 380, function() U.write('The dream', text(d), function(t) if t:match('%S') then put(d, t) end end, 6000) end)
  if #rows > 11 then
    U.btn(gg, 20, 412, 80, 44, '<', function() U.page.text = math.max(1, U.page.text - 1) end); U.btn(gg, W - 100, 412, 80, 44, '>', function() U.page.text = math.min((#rows + per - 1) // per, U.page.text + 1) end)
  end
  for i, t in ipairs(TABS) do
    local y = 472 + (i - 1) * 64
    gg:rect(12, y, W - 24, 58, { line_width = 1, radius = 10 }); U.text(gg, 26, y + 18, t[2])
    U.text(gg, 126, y + 16, U.fit(#d[t[1]] > 0 and table.concat(d[t[1]], ', ') or '-', W - 180, 'medium'), 'medium')
    gg:polyline({ W - 34, y + 21, W - 27, y + 29, W - 34, y + 37 }, { line_width = 2 })
    U.hit(12, y, W - 24, 58, function() tab = t[1]; U.page.opt = 1; U.go('tags') end)
  end
  U.bar(gg, { { 'Back', U.back }, { 'Print', function() print_page(d) end }, { 'Delete', function() U.sure('Forget this dream?', 'This cannot be undone.', 'Delete', function()
    U.remove('d' .. d.id .. '.txt'); held = {}; for i, q in ipairs(dreams) do if q == d then table.remove(dreams, i) break end end; save(); U.home() end) end } })
end
function S.tags(gg)
  local d, t, k = sel, nil, 1
  for i, q in ipairs(TABS) do if q[1] == tab then t, k = q, i end end
  U.head(gg, t[3], 'Tap all that fit')
  for i, q in ipairs(TABS) do U.btn(gg, 12 + (i - 1) * 116, 76, 108, 50, q[2], function() tab = q[1]; U.page.opt = 1 end, { on = q[1] == tab, font = 'small' }) end
  local opts, has, on = {}, {}, {}
  local function add(s) if not has[lower(s)] then has[lower(s)] = true; opts[#opts + 1] = s end end
  for _, s in ipairs(t[4]) do add(s) end
  for _, s in ipairs(d[tab]) do on[lower(s)] = true; add(s) end
  for _, q in ipairs(dreams) do for _, s in ipairs(q[tab]) do add(s) end end        -- and all that were typed before
  local function toggle(s)
    local l = d[tab]
    for i, v in ipairs(l) do if lower(v) == lower(s) then table.remove(l, i); save(); return end end
    l[#l + 1] = s; save()
  end
  local a, b = U.pager(gg, 'opt', #opts, 14, 684)
  for i = a, b do U.btn(gg, 12 + (i - a) % 2 * 232, 142 + (i - a) // 2 * 66, 224, 56, U.fit(opts[i]:gsub('^%l', string.upper), 206), function() toggle(opts[i]) end, { on = on[lower(opts[i])] }) end
  U.btn(gg, 12, 612, W - 24, 58, 'Something else', function() U.ask(t[3], '', function(s) if s ~= '' and not on[lower(s)] then toggle(s) end end, 50) end)
  U.bar(gg, { { 'Done', U.back, { on = true } }, k < 4 and { TABS[k + 1][2] .. ' next', function() tab = TABS[k + 1][1]; U.page.opt = 1 end } or nil })
end
local function dream_row(gg, d, y)
  gg:rect(12, y, W - 24, 78, { line_width = 1, radius = 10 }); U.text(gg, 26, y + 10, U.fit(d.first, W - 60, 'medium'), 'medium')
  local t = tags(d)
  U.text(gg, 26, y + 46, U.fit(U.date(d.day, true) .. (#t > 0 and ': ' .. table.concat(t, ', ') or ''), W - 60)); U.hit(12, y, W - 24, 78, function() open(d) end)
end
function S.month(gg)
  local y, m = U.civil(U.today())
  if not month then month = y * 12 + m - 1; if dreams[1] then local yy, mm = U.civil(dreams[1].day); month = yy * 12 + mm - 1 end end
  y, m = month // 12, month % 12 + 1
  local first = U.days(y, m, 1)
  local days = U.days(m == 12 and y + 1 or y, m % 12 + 1, 1) - first
  local at, all = {}, {}
  for _, d in ipairs(dreams) do if d.day >= first and d.day < first + days then all[#all + 1] = d; at[d.day - first + 1] = d end end
  local FULL = { 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December' }
  U.btn(gg, 12, 12, 80, 50, '<', function() month = month - 1; U.page.list = 1 end); U.btn(gg, W - 92, 12, 80, 50, '>', function() month = month + 1; U.page.list = 1 end)
  U.center(gg, 0, W, 10, FULL[m] .. ' ' .. y, 'large'); U.center(gg, 0, W, 44, #all == 0 and 'No dreams kept' or U.n(#all, 'dream'))
  for i, w in ipairs({ 'M', 'T', 'W', 'T', 'F', 'S', 'S' }) do U.center(gg, 16 + (i - 1) * 64, 64, 78, w) end
  local s = (first + 3) % 7
  for i = 1, days do
    local c = s + i - 1
    local x, yy = 16 + c % 7 * 64, 102 + c // 7 * 54
    if at[i] then crescent(gg, x + 30, yy + 26, 23, 3); U.text(gg, x + 34, yy + 17, tostring(i)); U.hit(x, yy, 64, 54, function() open(at[i]) end)
    else U.center(gg, x, 64, yy + 16, tostring(i)) end
  end
  local a, b = U.pager(gg, 'list', #all, 3, 688)
  for i = a, b do dream_row(gg, all[i], 432 + (i - a) * 84) end
  if #all == 0 then U.center(gg, 0, W, 520, 'A month of quiet nights,'); U.center(gg, 0, W, 546, 'or of dreams that got away.') end
  U.bar(gg, { { 'Back', U.back } })
end
local SLOT = { { 1, 2 }, { 0, 1 }, { 2, 3 }, { 2, 1 }, { 0, 3 }, { 1, 0 }, { 1, 4 }, { 0, 2 }, { 2, 2 }, { 1, 1 }, { 1, 3 }, { 2, 0 }, { 0, 4 } }
local JIT = { { 6, -4 }, { -12, 10 }, { 14, 8 }, { 8, -14 }, { -4, -8 }, { -22, 6 }, { 10, -2 }, { 16, -10 }, { -14, 12 }, { 24, 14 }, { -26, 4 }, { 12, 4 }, { 6, 8 } }
function S.sky(gg)
  local all = sky()
  U.head(gg, 'What keeps coming back', #all == 0 and 'Words that are in more than one dream' or 'The bigger the star, the more dreams')
  hills(gg, 690)
  local left = 0
  for _ in pairs(hidden) do left = left + 1 end
  if #all == 0 then
    for i = 1, 8 do local s, j = SLOT[i], JIT[i]; gg:circle(84 + s[1] * 156 + j[1], 130 + s[2] * 80 + j[2], 3, { fill = true }) end
    gg:rect(30, 240, W - 60, 150, { fill = true, color = 0, radius = 10 })
    U.para(gg, 44, 250, W - 88, #dreams < 2 and 'After a few dreams the first stars come out here: a word, a person or a place that you have dreamed of more than once.' or 'No stars yet. As soon as a word or a person is in two dreams, it lights up here.', 'medium')
  end
  local a, b = U.pager(gg, 'sky', #all, #SLOT)
  local at = {}
  for i = a, b do local s, j = SLOT[i - a + 1], JIT[i - a + 1]; at[i] = { 84 + s[1] * 156 + j[1], 112 + s[2] * 112 + j[2] } end
  for i = a + 1, b do                                  -- a line to the star it shares the most dreams with
    local best, to = 0, nil
    local mine = {}
    for _, id in ipairs(all[i].ids) do mine[id] = true end
    for k = a, i - 1 do local c = 0; for _, id in ipairs(all[k].ids) do if mine[id] then c = c + 1 end end; if c > best then best, to = c, k end end
    if to then gg:line(at[i][1], at[i][2], at[to][1], at[to][2], { line_width = 1 }) end
  end
  for i = a, b do
    local s, p = all[i], at[i]
    local r = math.min(34, 8 + s.n * 4)
    gg:circle(p[1], p[2], r + 2, { fill = true, color = 0 }); spark(gg, p[1], p[2], r, 2); if r > 18 then gg:circle(p[1], p[2], r // 6, { fill = true, color = 0 }) end
    local l = U.fit(s.name, 142, 'medium')
    local w = kit.width(kit.font('medium'), l)
    local x = math.max(8, math.min(W - 8 - w, p[1] - w // 2))
    gg:rect(x - 3, p[2] + r + 3, w + 6, 25, { fill = true, color = 0, radius = 3 }); U.text(gg, x, p[2] + r + 4, l, 'medium')
    U.hit(p[1] - 72, p[2] - 50, 144, 108, function() star = s; U.page.star = 1; U.go('star') end)
  end
  if #all > #SLOT then U.btn(gg, 160, 684, 76, 44, '<', function() U.page.sky = math.max(1, U.page.sky - 1) end); U.btn(gg, 244, 684, 76, 44, '>', function() U.page.sky = U.page.sky + 1 end) end
  U.bar(gg, { { 'Back', U.back }, left > 0 and { 'Left out: ' .. left, function()
    local names, m = {}, {}
    for w in pairs(hidden) do names[#names + 1] = w end
    table.sort(names)
    for i = 1, math.min(7, #names) do m[i] = { 'Show ' .. U.fit(names[i], 260) .. ' again', function() hidden[names[i]] = nil; stars = nil; local r = {}; for w in pairs(hidden) do r[#r + 1] = { w } end; U.save('hidden.txt', r) end } end
    U.menu('Left out of the sky', m)
  end } or nil })
end
function S.star(gg)
  local s = star
  spark(gg, 70, 70, 46, 2); gg:circle(70, 70, 8, { fill = true, color = 0 })
  U.text(gg, 136, 40, U.fit(s.name, W - 150, 'large'), 'large'); U.text(gg, 136, 78, 'In ' .. U.n(#s.ids, 'dream'), 'medium')
  local at = {}
  for _, id in ipairs(s.ids) do at[id] = true end
  local l = {}
  for _, d in ipairs(dreams) do if at[d.id] then l[#l + 1] = d end end
  local a, b = U.pager(gg, 'star', #l, 6, 668)
  for i = a, b do dream_row(gg, l[i], 150 + (i - a) * 86) end
  U.bar(gg, { { 'Back', U.back }, { 'Leave it out', function() U.sure('Leave ' .. s.name .. ' out of the sky?', 'The dreams stay as they are. You can bring it back.', 'Leave it out', function()
    hidden[s.key] = true; stars = nil; local r = {}; for w in pairs(hidden) do r[#r + 1] = { w } end; U.save('hidden.txt', r); U.back() end) end } })
end
U.run(S, { load = function()
  dreams, hidden, stars = {}, {}, nil
  for _, f in ipairs(U.rows('dreams.txt')) do dreams[#dreams + 1] = { id = tonumber(f[1]) or 0, day = tonumber(f[2]) or 0, first = f[3] or '', people = list(f[4]), places = list(f[5]), things = list(f[6]), feeling = list(f[7]) } end
  for _, f in ipairs(U.rows('hidden.txt')) do hidden[f[1]] = true end
end })
if rawget(_G, '__TEST') then __TEST.api.dreams = function() return dreams end; __TEST.api.sky = sky; __TEST.api.single = single end
