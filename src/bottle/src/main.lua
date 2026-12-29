-- Message in a Bottle (MIT): a sea that you share with the friends in your circle. Nobody signs anything.
local U = require('ui')
local T = require('story')
local M = require('mailbox')
local W, H = kit.W, kit.H
local shelf, text, walked, thrown = {}, '', nil, 0        -- shelf: { day found, days at sea, text, id }
local function save() U.save('shelf.txt', shelf); U.save('beach.txt', { { text, walked or '', thrown } }) end
local function load()
  T.load_size(); M.load(); shelf = U.rows('shelf.txt'); local r = U.rows('beach.txt')[1]
  text, walked, thrown = r and r[1] or '', r and tonumber(r[2]) or nil, r and tonumber(r[3]) or 0
end
local EMPTY = { 'Seaweed, and a very small crab.', 'One glove.', 'The tide has only just gone out. Nothing yet.', 'A bottle! But it is only lemonade, and somebody has drunk it.', 'A gull, who has already looked.', 'Footprints. They are yours.' }
local function bottle(gg, x, y, s)
  local d = U.pen(gg, x, y, s)
  d.line({ 0, 50, 0, 14, 60, 14, 74, 24, 100, 24, 100, 40, 74, 40, 60, 50, 0, 50 }, 3); d.fill(100, 22, 10, 20); d.box(10, 20, 40, 24, 2); d.line({ 16, 28, 44, 28 }, 1); d.line({ 16, 36, 38, 36 }, 1)
end
local function sea(gg, y, n) for r = 0, n - 1 do local p = {}; for i = 0, 24 do p[#p + 1] = i * 20; p[#p + 1] = y + r * 22 + (((i + r) % 2 == 0) and 0 or 8) end; gg:polyline(p, { line_width = r == 0 and 3 or 1 }) end end
local function walk()
  M.ask('collect', { kind = 'bottle', look = 1 }, 'Walking...', function(r, why)
    if not r then U.say('Not today', why); return end
    walked = U.today()
    if #r < 2 then save(); U.say('Along the tide line', EMPTY[(U.today() + #shelf) % #EMPTY + 1]); return end
    local l = r[2]; local had = false; for _, s in ipairs(shelf) do if s[4] == l[1] then had = true end end
    if not had then table.insert(shelf, 1, { U.today(), l[3], l[4] or '', l[1] }) end
    save(); if #U.rows('shelf.txt') == #shelf then M.ask('done', { ids = l[1] }, 'Pulling the cork...', function() end) end
    U.page.one = 1; U.go('one', 1)
  end)
end
local S = {}
S.join = M.join_screen('bottle')
function S.home(gg)
  U.head(gg, 'Message in a Bottle', M.busy or M.joined() and (thrown == 0 and 'The tide is right' or U.n(thrown, 'bottle') .. ' thrown') or nil)
  sea(gg, 210, 5); bottle(gg, 180, 130, 1.1)
  gg:circle(400, 110, 26, { line_width = 3 })
  if not M.joined() then
    U.para(gg, 40, 350, W - 80, 'Write something, put a cork in it, and throw it in. One of your friends will find it, some day, and will not know whose it is.\n\nYou need an invitation to a mailbox that your friends are in.', 'medium')
    U.btn(gg, 40, 600, W - 80, 66, 'I have an invitation', function() U.go('join') end, { on = true }); return
  end
  local been = walked == U.today()
  U.para(gg, 40, 344, W - 80, been and 'You have walked the beach today. The sea needs a night to think.' or 'You could walk along and see whether anything has come in.', 'medium', 3)
  U.btn(gg, 40, 450, W - 80, 66, 'Walk along the beach', walk, { on = not been, off = been or M.busy ~= nil })
  U.btn(gg, 40, 530, W - 80, 62, text ~= '' and 'The note you began' or 'Write a note', function() U.go('note') end)
  U.btn(gg, 40, 606, W - 80, 62, 'Bottles on the shelf' .. (#shelf > 0 and ': ' .. #shelf or ''), function() U.page.shelf = 1; U.go('shelf') end, { off = #shelf == 0 })
  U.bar(gg, { { 'Aa', T.bigger }, { 'Leave the sea', M.leave, { off = M.busy ~= nil } } })
end
function S.note(gg)
  U.head(gg, 'Your note', M.busy or 'To whoever finds it')
  T.page(gg, 'note', text ~= '' and text or 'Something true, or something kind, or a question. Do not sign it.', { y = 94, bottom = 664, frame = true })
  U.btn(gg, 16, 672, W - 32, 54, text ~= '' and 'Go on writing' or 'Write', function() U.write('A note', text, function(t) text = t; save() end, 1000) end, { on = text == '' })
  U.bar(gg, { { 'Back', U.back }, { 'Throw it in', function()
    M.ask('send', { kind = 'bottle', body = text, days = 0.25 }, 'Throwing...', function(r, why)
      if not r then U.say('The wind threw it back', why .. ' Your note is safe.'); return end
      text, thrown = '', thrown + 1; save(); U.home(); U.say('In it goes', 'It bobs twice, turns round, and sets off. It will be some hours before it can come ashore.')
    end) end, { on = text ~= '', off = text == '' or M.busy ~= nil } } })
end
function S.shelf(gg)
  U.head(gg, 'The shelf', U.n(#shelf, 'bottle'))
  local a, b = U.pager(gg, 'shelf', #shelf, 7, 678)
  for i = a, b do
    local s, y = shelf[i], 84 + (i - a) * 82
    gg:rect(16, y, W - 32, 72, { line_width = 2 }); bottle(gg, 28, y + 14, 0.75); U.text(gg, 124, y + 9, U.fit((s[3]:gsub('\n', ' ')), W - 160, 'medium'), 'medium'); U.text(gg, 124, y + 43, 'Found ' .. U.date(tonumber(s[1]), true))
    U.hit(16, y, W - 32, 72, function() U.page.one = 1; U.go('one', i) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.one(gg, i)
  local s = shelf[i]; if not s then U.home(); return S.home(gg) end
  local n = tonumber(s[2]) or 0
  U.head(gg, 'From a bottle', 'Found ' .. U.date(tonumber(s[1]), true) .. (n > 0 and ', ' .. U.n(n, 'day') .. ' at sea' or ''))
  T.page(gg, 'one', s[3], { y = 94, frame = true })
  U.bar(gg, { { 'To the shelf', U.back }, { 'Smash it', function() U.sure('Smash the bottle?', 'The note goes with it.', 'Smash it', function() table.remove(shelf, i); save(); U.back() end) end } })
end
U.run(S, { load = load, leave = M.done })
if rawget(_G, '__TEST') then __TEST.api.M = M; __TEST.api.count = function() return #shelf, thrown end end
