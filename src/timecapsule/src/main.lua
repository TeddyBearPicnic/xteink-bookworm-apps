-- Time Capsule Post (MIT): a letter with a date on it. Your own stay on this reader; a friend's go through the mailbox.
local U = require('ui')
local T = require('story')
local M = require('mailbox')
local W, H = kit.W, kit.H
local caps, draft, got = {}, nil, 0       -- caps: { written, opens, text, opened, from, id }
local function save() U.save('capsules.txt', caps); U.save('draft.txt', draft and { { draft.id or '', draft.name or '', draft.text, draft.opens } } or {}) end
local function load()
  T.load_size(); M.load(); caps = U.rows('capsules.txt'); table.sort(caps, function(a, b) return (tonumber(a[2]) or 0) < (tonumber(b[2]) or 0) end)
  local d = U.rows('draft.txt')[1]; draft = d and { id = d[1] ~= '' and d[1] or nil, name = d[2] ~= '' and d[2] or nil, text = d[3] or '', opens = tonumber(d[4]) or U.today() + 365 } or nil
end
local function left(c) return tonumber(c[2]) - U.today() end
local function tin(gg, x, y, s)
  local d = U.pen(gg, x, y, s)
  d.box(0, 24, 120, 70, 3, 6); d.box(-6, 10, 132, 22, 3, 5); d.fill(50, 26, 20, 22, 2); d.dot(60, 34, 3); d.line({ 14, 78, 106, 78 }, 1); d.line({ 14, 66, 40, 66 }, 1); d.line({ 80, 66, 106, 66 }, 1)
end
local function collect()
  M.ask('collect', { kind = 'capsule' }, 'Asking the post office...', function(r, why)
    if not r then U.say('Not now', why); return end
    local ids, had = {}, {}
    for _, c in ipairs(caps) do had[c[6] or ''] = true end
    for i = 2, #r do ids[#ids + 1] = r[i][1]; if not had[r[i][1]] then table.insert(caps, 1, { U.today() - (tonumber(r[i][3]) or 0), U.today(), r[i][4] or '', '', r[i][2], r[i][1] }) end end
    if #ids > 0 then save(); if #U.rows('capsules.txt') == #caps then M.ask('done', { ids = table.concat(ids, ',') }, 'Signing for it...', function() end) end; U.say('For you', U.n(#ids, 'capsule has', 'capsules have') .. ' come to the end of the wait.')
    else local n = tonumber(r[1][2]) or 0; U.say('Not yet', n > 0 and U.n(n, 'capsule is', 'capsules are') .. ' waiting for you. The first may be opened in ' .. U.n(tonumber(r[1][3]) or 1, 'day') .. '.' or 'Nobody has buried anything for you. As far as you know.') end
  end)
end
local function start(id, name) draft = { id = id, name = name, text = '', opens = U.today() + 365 }; save(); U.go('desk') end
local S = {}
S.join = M.join_screen('timecapsule')
S.who = M.pick_screen('A capsule for', function(p) U.back(); start(p[1], p[2]) end)
function S.home(gg)
  local ready = 0; for _, c in ipairs(caps) do if left(c) <= 0 and c[4] ~= '1' then ready = ready + 1 end end
  U.head(gg, 'Time Capsule Post', M.busy or ready > 0 and U.n(ready, 'capsule') .. ' may be opened' or #caps > 0 and U.n(#caps, 'capsule') or nil)
  if #caps == 0 then
    tin(gg, 180, 120, 1); U.para(gg, 40, 260, W - 80, 'Write to the person you will be in a year, or in ten. Choose the day, close the lid, and forget about it.\n\nUntil then it will not open, not even for you.', 'medium', 8)
  else
    local a, b = U.pager(gg, 'caps', #caps, 4, 424)
    for i = a, b do
      local c, y = caps[i], 82 + (i - a) * 82; local n = left(c)
      gg:rect(16, y, W - 32, 74, { line_width = n <= 0 and c[4] ~= '1' and 4 or 1 }); tin(gg, 30, y + 10, 0.55)
      U.text(gg, 118, y + 9, U.fit(c[5] ~= '' and 'From ' .. c[5] or 'From you, ' .. U.date(tonumber(c[1]), true), W - 150, 'medium'), 'medium'); U.text(gg, 118, y + 43, c[4] == '1' and 'Opened' or n <= 0 and 'Open it' or 'Opens ' .. U.date(tonumber(c[2]), true) .. ', in ' .. U.n(n, 'day'))
      U.hit(16, y, W - 32, 74, function() if n > 0 then U.say('Not yet', U.n(n, 'more day') .. '. You were very firm about it.') else c[4] = '1'; save(); U.page.cap = 1; U.go('cap', i) end end)
    end
  end
  U.btn(gg, 40, 484, W - 80, 62, draft and 'The one you began' or 'Write to yourself', function() if draft then U.go('desk') else start(nil, nil) end end, { on = true })
  if M.joined() then
    U.btn(gg, 40, 558, W - 80, 62, 'Write to a friend', function() if draft then U.go('desk') else U.go('who'); if #M.people < 2 then M.refresh_people() end end end)
    U.btn(gg, 40, 632, W - 80, 62, 'Has anything come for me?', collect, { off = M.busy ~= nil })
  else U.btn(gg, 40, 558, W - 80, 62, 'Send them to friends', function() U.go('join') end); U.para(gg, 40, 632, W - 80, 'That needs an invitation to a mailbox. Your own capsules never leave this reader.', 'small', 3) end
  U.bar(gg, { { 'Aa', T.bigger }, { 'Leave the mailbox', M.leave, { off = not M.joined() or M.busy ~= nil } } })
end
function S.cap(gg, i)
  local c = caps[i]; if not c then U.home(); return S.home(gg) end
  U.head(gg, c[5] ~= '' and 'From ' .. c[5] or 'From you', 'Written ' .. U.date(tonumber(c[1]), true)); T.page(gg, 'cap', c[3], { y = 94, frame = true })
  U.bar(gg, { { 'Back', U.back }, { 'Throw away', function() U.sure('Throw it away?', nil, 'Throw it away', function() table.remove(caps, i); save(); U.back() end) end }, { 'Answer it', function() if draft then U.go('desk') else start(nil, nil) end end, { off = c[5] ~= '' } } })
end
function S.desk(gg)
  if not draft then U.home(); return S.home(gg) end
  U.head(gg, draft.name and 'To ' .. draft.name or 'To me, later', M.busy or 'To be opened on ' .. U.date(draft.opens, true))
  T.page(gg, 'desk', draft.text ~= '' and draft.text or 'What is it like, today? What are you hoping for? What should they not forget?', { y = 94, bottom = 604, frame = true })
  U.btn(gg, 16, 612, W - 32, 52, draft.text ~= '' and 'Go on writing' or 'Write', function() U.write('For ' .. U.date(draft.opens, true), draft.text, function(t) draft.text = t; save() end, 3000) end, { on = draft.text == '' })
  U.btn(gg, 16, 672, W - 32, 52, 'Choose the day', function() U.go('day') end)
  U.bar(gg, { { 'Back', U.back }, { 'Tear up', function() U.sure('Tear it up?', nil, 'Tear it up', function() draft = nil; save(); U.home() end) end }, { 'Close the lid', function()
    local d = draft
    if not d.id then U.sure('Close the lid?', 'It stays shut until ' .. U.date(d.opens, true) .. '.', 'Close it', function() caps[#caps + 1] = { U.today(), d.opens, d.text, '', '', 'me' .. (kit.now_ms() or 0) .. #caps }; draft = nil; save(); load(); U.home() end)
    else M.ask('send', { kind = 'capsule', to = d.id, days = math.max(0, d.opens - U.today()), body = d.text }, 'Posting...', function(r, why)
      if not r then U.say('Not posted', why .. ' It is safe on the desk.') else draft = nil; save(); U.home(); U.say('Buried', d.name .. ' may open it on ' .. U.date(d.opens, true) .. '.') end end) end
  end, { on = draft.text ~= '', off = draft.text == '' or M.busy ~= nil } } })
end
function S.day(gg)
  U.head(gg, 'When may it be opened?', U.date(draft.opens, true) .. ', in ' .. U.n(draft.opens - U.today(), 'day'))
  local y, m, d = U.civil(U.today())
  local function on(yy, mm, dd) local last = U.civil and ({ 31, yy % 4 == 0 and (yy % 100 ~= 0 or yy % 400 == 0) and 29 or 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 })[mm]; return U.days(yy, mm, math.min(dd, last)) end
  local function months(n) local t = y * 12 + m - 1 + n; return on(t // 12, t % 12 + 1, d) end
  local o = { { 'In a month', months(1) }, { 'In six months', months(6) }, { 'In a year', months(12) }, { 'In five years', months(60) }, { 'In ten years', months(120) }, { 'Next New Year\'s Day', on(y + 1, 1, 1) } }
  for i, v in ipairs(o) do U.btn(gg, 24, 84 + (i - 1) * 66, W - 48, 56, v[1], function() draft.opens = v[2]; save() end, { on = draft.opens == v[2] }) end
  U.text(gg, 24, 492, 'Or exactly', 'medium')
  local w = (W - 72) // 4
  for i, v in ipairs({ { '- 1 day', -1 }, { '+ 1 day', 1 }, { '- 1 week', -7 }, { '+ 1 week', 7 } }) do U.btn(gg, 24 + (i - 1) * (w + 8), 526, w, 56, v[1], function() draft.opens = math.max(U.today() + 1, draft.opens + v[2]); save() end, { font = 'small' }) end
  for i, v in ipairs({ { '- 1 month', -30 }, { '+ 1 month', 30 }, { '- 1 year', -365 }, { '+ 1 year', 365 } }) do U.btn(gg, 24 + (i - 1) * (w + 8), 592, w, 56, v[1], function() draft.opens = math.min(U.today() + 7300, math.max(U.today() + 1, draft.opens + v[2])); save() end, { font = 'small' }) end
  U.bar(gg, { { 'That day', U.back, { on = true } } })
end
U.run(S, { load = load, leave = M.done })
if rawget(_G, '__TEST') then __TEST.api.M = M; __TEST.api.count = function() return #caps end end
