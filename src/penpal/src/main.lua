-- Pen Pal (MIT): letters between real people that take as long to arrive as the writer chooses.
local U = require('ui')
local T = require('story')
local M = require('mailbox')
local W, H = kit.W, kit.H
local inbox, sent, draft = {}, {}, nil      -- inbox: { from, day it came, days on the way, text, read, their id }   sent: { to, day, days, text }
local SPEED = { { 0, 'At once', 'It is there the next time they look.' }, { 1, 'By tomorrow', 'One day on the way.' }, { 3, 'By coach', 'Three days on the way.' }, { 7, 'By ship', 'A week on the way.' }, { 14, 'On foot', 'Two weeks on the way.' } }
local function save() U.save('inbox.txt', inbox); U.save('sent.txt', sent); U.save('draft.txt', draft and { { draft.id, draft.name, draft.text } } or {}) end
local function load()
  T.load_size(); M.load(); inbox, sent = U.rows('inbox.txt'), U.rows('sent.txt')
  local d = U.rows('draft.txt')[1]; draft = d and { id = d[1], name = d[2], text = d[3] or '' } or nil
end
local later = nil
local function collect()
  M.ask('collect', { kind = 'letter' }, 'Looking in the letterbox...', function(r, why)
    if not r then U.say('Not now', why); return end
    later = { tonumber(r[1][2]) or 0, tonumber(r[1][3]) }
    local ids, had = {}, {}
    for _, l in ipairs(inbox) do had[l[6] or ''] = true end
    for i = 2, #r do ids[#ids + 1] = r[i][1]; if not had[r[i][1]] then table.insert(inbox, 1, { r[i][2], U.today(), r[i][3], r[i][4] or '', '', r[i][1] }) end end
    if #ids > 0 then save(); local kept = U.rows('inbox.txt'); if #kept == #inbox then M.ask('done', { ids = table.concat(ids, ',') }, 'Putting them away...', function() if #ids >= 5 then collect() end end) end      -- thrown away there only once they are safe here
    else U.say('Nothing today', later[1] > 0 and (U.n(later[1], 'letter is', 'letters are') .. ' on the way. The first comes in ' .. U.n(later[2] or 1, 'day') .. '.') or 'And nothing on the way yet. You could write first.') end
  end)
end
local function write(p) if not draft or draft.id ~= p[1] then draft = { id = p[1], name = p[2], text = '' } end; save(); U.go('desk') end
local S = {}
S.join = M.join_screen('penpal')
S.who = M.pick_screen('Write to', function(p) U.back(); write(p) end)
function S.home(gg)
  if not M.joined() then
    U.head(gg, 'Pen Pal'); T.envelope(gg, 70, 110, W - 140, 200, 'To a friend', 'Post')
    U.para(gg, 40, 350, W - 80, 'Letters between real people, reader to reader. You choose how long each one takes to arrive: a day by post, a week by ship, two weeks on foot.\n\nYou both need an invitation to the same mailbox.', 'medium')
    U.btn(gg, 40, 600, W - 80, 66, 'I have an invitation', function() U.go('join') end, { on = true }); return
  end
  local new = 0; for _, l in ipairs(inbox) do if l[5] ~= '1' then new = new + 1 end end
  U.head(gg, 'Pen Pal', M.busy or new > 0 and U.n(new, 'letter') .. ' to open' or 'Hello, ' .. M.me)
  local a, b = U.pager(gg, 'in', #inbox, 5, 520)
  if #inbox == 0 then T.envelope(gg, 110, 130, W - 220, 160, nil, nil, true); U.para(gg, 40, 330, W - 80, 'No letters yet. Look in the letterbox, or write the first one.', 'medium') end
  for i = a, b do
    local l, y = inbox[i], 82 + (i - a) * 86
    gg:rect(16, y, W - 32, 76, { line_width = l[5] == '1' and 1 or 3 })
    U.text(gg, 30, y + 9, U.fit(l[1], W - 70, 'medium'), 'medium'); U.text(gg, 30, y + 43, U.fit(l[5] == '1' and U.date(tonumber(l[2]), true) or 'Sealed. Came ' .. U.ago(U.today() - tonumber(l[2])), W - 70))
    U.hit(16, y, W - 32, 76, function() l[5] = '1'; save(); U.page.letter = 1; U.go('letter', i) end)
  end
  U.btn(gg, 16, 576, W - 32, 62, 'Look in the letterbox', collect, { on = new == 0, off = M.busy ~= nil })
  U.btn(gg, 16, 650, W - 32, 62, draft and draft.text ~= '' and U.fit('Go on writing to ' .. draft.name, W - 60, 'medium') or 'Write a letter', function() if draft and draft.text ~= '' then U.go('desk') else U.go('who'); if #M.people < 2 then M.refresh_people() end end end)
  U.bar(gg, { { 'Sent', function() U.page.sent = 1; U.go('sent') end, { off = #sent == 0 } }, { 'Aa', T.bigger }, { 'Leave', M.leave, { off = M.busy ~= nil } } })
end
function S.letter(gg, i)
  local l = inbox[i]; if not l then U.home(); return S.home(gg) end
  local n = tonumber(l[3]) or 0
  U.head(gg, l[1], n > 0 and 'Written ' .. U.date(tonumber(l[2]) - n, true) .. ', ' .. U.n(n, 'day') .. ' on the way' or U.date(tonumber(l[2]), true))
  T.page(gg, 'letter', l[4], { y = 94, frame = true })
  U.bar(gg, { { 'Back', U.back }, { 'Burn it', function() U.sure('Burn this letter?', 'It cannot be brought back.', 'Burn it', function() table.remove(inbox, i); save(); U.back() end) end }, { 'Answer', function()
    for _, p in ipairs(M.people) do if p[2] == l[1] then write(p); return end end
    U.go('who'); M.refresh_people() end, { on = true } } })
end
function S.desk(gg)
  if not draft then U.home(); return S.home(gg) end
  U.head(gg, 'To ' .. draft.name, 'From ' .. (M.me or 'you'))
  T.page(gg, 'desk', draft.text ~= '' and draft.text or 'Tap "Write" to begin.', { y = 94, bottom = 664, frame = true })
  U.btn(gg, 16, 672, W - 32, 54, draft.text ~= '' and 'Go on writing' or 'Write', function() U.write('To ' .. draft.name, draft.text, function(t) draft.text = t; save() end, 3000) end, { on = draft.text == '' })
  U.bar(gg, { { 'Back', U.back }, { 'Tear up', function() U.sure('Tear it up?', nil, 'Tear it up', function() draft = nil; save(); U.home() end) end }, { 'Seal it', function() U.go('post') end, { on = draft.text ~= '', off = draft.text == '' } } })
end
function S.post(gg)
  if not draft then U.home(); return S.home(gg) end
  U.head(gg, 'How should it travel?', M.busy or 'To ' .. draft.name)
  for i, s in ipairs(SPEED) do
    local y = 90 + (i - 1) * 108
    gg:rect(16, y, W - 32, 96, { line_width = 2 }); U.text(gg, 34, y + 14, s[2], 'large'); U.text(gg, 34, y + 58, s[3])
    U.hit(16, y, W - 32, 96, function()
      if M.busy then return end
      local d = draft
      M.ask('send', { kind = 'letter', to = d.id, days = s[1], body = d.text }, 'Posting...', function(r, why)
        if not r then U.say('Not posted', why .. ' Your letter is safe on the desk.'); return end
        table.insert(sent, 1, { d.name, U.today(), s[1], d.text }); draft = nil; save(); U.home(); U.say('Posted', 'To ' .. d.name .. '. ' .. s[3])
      end)
    end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.sent(gg)
  U.head(gg, 'Letters you sent', U.n(#sent, 'letter'))
  local a, b = U.pager(gg, 'sent', #sent, 7, 678)
  for i = a, b do
    local l, y = sent[i], 84 + (i - a) * 82; local left = tonumber(l[2]) + tonumber(l[3]) - U.today()
    gg:rect(16, y, W - 32, 72, { line_width = 2 }); U.text(gg, 30, y + 8, U.fit(l[1], W - 70, 'medium'), 'medium'); U.text(gg, 30, y + 42, U.date(tonumber(l[2]), true) .. (left > 0 and ', still on the way: ' .. U.n(left, 'day') or ''))
    U.hit(16, y, W - 32, 72, function() U.page.one = 1; U.go('one', i) end)
  end
  U.bar(gg, { { 'Back', U.back } })
end
function S.one(gg, i) U.head(gg, 'To ' .. sent[i][1], U.date(tonumber(sent[i][2]), true)); T.page(gg, 'one', sent[i][4], { y = 94, frame = true }); U.bar(gg, { { 'Back', U.back } }) end
U.run(S, { load = load, leave = M.done })
if rawget(_G, '__TEST') then __TEST.api.M = M; __TEST.api.count = function() return #inbox, #sent end end
